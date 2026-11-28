#!/bin/sh
# Build the private Python environment of a package: a venv with every dependency installed from a
# hash-pinned lock (pip --require-hashes, wheels only, plus the three pure-Python sdist-only
# packages), the application built from its source release on top, then made relocatable.
#
# Used by deb/build-deb.sh and rpm/build-rpm.sh. Runs at BUILD time as root in a container; the
# installed package needs nothing but the system python3 (same minor version as at build time).
#
# Environment (all required unless marked):
#   DESTDIR      staging root of the package
#   VENV         where the venv lives on the installed system, e.g. /usr/lib/axross/venv
#   SRC          directory of the unpacked application source (sdist)
#   LOCK         hash-pinned requirements of the dependencies (tools/derive-lock.py output)
#   OVERRIDES    (optional) lock of packages replacing/extending LOCK for Python < 3.12
#   BUILD_LOCK   hash-pinned setuptools used to build the sdist-only dependencies and the app
#   APP_NAME     the distribution name of the application (axross, axross-markdown)
#   KEEP_SCRIPTS console scripts of the application that stay in $VENV/bin (space separated)
#   SOURCE_DATE_EPOCH (optional) for the byte-compiled files' timestamps
set -eu

: "${DESTDIR:?}" "${VENV:?}" "${SRC:?}" "${LOCK:?}" "${BUILD_LOCK:?}" "${APP_NAME:?}" "${KEEP_SCRIPTS:?}"
PYTHON="${PYTHON:-python3}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="$DESTDIR$VENV"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/build-venv.XXXXXX")"
trap 'rm -rf -- "$WORK"' EXIT

pyver="$("$PYTHON" -c 'import sys; print("%d.%d" % sys.version_info[:2])')"
echo "build-venv: system Python $pyver, venv at $VENV (staged in $TARGET)"

lock="$LOCK"
if [ -n "${OVERRIDES:-}" ] && "$PYTHON" -c 'import sys; sys.exit(0 if sys.version_info < (3, 12) else 1)'; then
    lock="$WORK/merged.lock"
    "$PYTHON" "$HERE/tools/apply-overrides.py" "$LOCK" "$OVERRIDES" > "$lock"
    echo "build-venv: Python < 3.12, using the overrides of $(basename "$OVERRIDES")"
fi

rm -rf "$TARGET"
mkdir -p "$(dirname "$TARGET")"
"$PYTHON" -m venv --without-pip "$TARGET"
pip() { "${PIP_RUNNER:-$PYTHON}" -m pip --disable-pip-version-check --python "$TARGET/bin/python" "$@"; }

# 1. the build backend, hash-checked, because the sdist-only packages and the application build with it
pip install --quiet --require-hashes --only-binary :all: --no-deps --no-compile -r "$BUILD_LOCK"
# 2. every dependency, hash-checked; wheels only, except the pure-Python packages PyPI has no wheel for
NO_BINARY="${SDIST_ONLY:-adb-shell,fusepy,manuf}"
pip install --quiet --require-hashes --only-binary :all: --no-binary "$NO_BINARY" \
    --no-build-isolation --no-deps --no-compile -r "$lock"
# 3. the application, built from its source release (the sdist) with the pinned setuptools
mkdir -p "$WORK/wheels"
pip wheel --quiet --no-deps --no-build-isolation -w "$WORK/wheels" "$SRC"
pip install --quiet --no-deps --no-compile --no-index --find-links "$WORK/wheels" "$APP_NAME"
# 4. nothing is missing, nothing conflicts
pip check
# 5. the build tools do not ship
pip uninstall --quiet --yes setuptools
rm -rf "$TARGET"/lib/python*/site-packages/pkg_resources "$TARGET"/lib/python*/site-packages/_distutils_hack

# 6. relocatable and reproducible: no staging path inside the package
#    console scripts: keep the application's, point their shebang at the installed interpreter
for f in "$TARGET"/bin/*; do
    b="$(basename "$f")"
    case "$b" in python|python3|python3.*) continue;; esac
    keep=0
    for k in $KEEP_SCRIPTS; do [ "$b" = "$k" ] && keep=1; done
    if [ "$keep" = 1 ]; then
        sed -i "1s|^#!.*python.*|#!$VENV/bin/python|" "$f"
    else
        rm -rf "$f"
    fi
done
rm -rf "$TARGET/bin/__pycache__"
sed -i '/^command = /d' "$TARGET/pyvenv.cfg"
find "$TARGET" -name direct_url.json -delete
# RECORD files list the files, INSTALLER/REQUESTED are noise: keep RECORD, drop what names this build
# (compile after pruning; paths are recorded as they will be on the installed system)
# (drop every .pyc first: some installs compile at their own path, and a valid .pyc is not recompiled)
find "$TARGET" -name __pycache__ -type d -prune -exec rm -rf {} +
"$PYTHON" -m compileall -q -j 0 -s "$DESTDIR" -p / "$TARGET/lib" >/dev/null || true
if grep -rlF -- "$DESTDIR" "$TARGET" 2>/dev/null | head -3 | grep .; then
    echo "build-venv: the staging path leaked into the files above" >&2
    exit 1
fi
echo "build-venv: done, $(du -sh "$TARGET" | cut -f1)"
