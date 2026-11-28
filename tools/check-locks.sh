#!/bin/sh
# Are the committed lock files what they claim to be? Fetches the upstream lock of the tagged release, re-derives the
# subset and compares; then checks that every pin has a wheel for each system Python (3.11 Debian 12, 3.12 Ubuntu 24.04,
# 3.13 Debian 13, 3.14 Fedora) on x86_64 and aarch64. Needs network and the python package "packaging".
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
body() { grep -v '^#' "$1" | sed -e '/^$/d'; }

# axross: the subset of the upstream bundle lock
. "$ROOT/axross/pkg/app.env"
curl -fsSL "$LOCK_SOURCE_URL" -o "$tmp/ax-upstream.txt"
python3 "$ROOT/tools/derive-lock.py" "$tmp/ax-upstream.txt" "$ROOT/axross/pkg/roots.txt" > "$tmp/ax-derived.txt"
echo setuptools > "$tmp/st-roots.txt"
python3 "$ROOT/tools/derive-lock.py" "$tmp/ax-upstream.txt" "$tmp/st-roots.txt" > "$tmp/st-derived.txt"
body "$tmp/ax-derived.txt" | diff - "$(body "$ROOT/axross/pkg/requirements.lock" > "$tmp/c1"; echo "$tmp/c1")" >/dev/null \
    || { echo "axross/pkg/requirements.lock differs from the subset of $LOCK_SOURCE_URL" >&2; exit 1; }
body "$tmp/st-derived.txt" | diff - "$(body "$ROOT/axross/pkg/build-requirements.lock" > "$tmp/c2"; echo "$tmp/c2")" >/dev/null \
    || { echo "axross/pkg/build-requirements.lock differs from upstream's setuptools pin" >&2; exit 1; }

# axross-markdown: upstream's lock minus setuptools
. "$ROOT/axross-markdown/pkg/app.env"
curl -fsSL "$LOCK_SOURCE_URL" -o "$tmp/md-upstream.txt"
python3 - "$tmp/md-upstream.txt" "$ROOT/axross-markdown/pkg/requirements.lock" <<'PY'
import re, sys
def blocks(path):
    t = open(path).read()
    return {m.group(1): m.group(0) for m in re.finditer(r"^([A-Za-z0-9._-]+)==.*?(?=^[A-Za-z]|\Z)", t, re.S | re.M)}
def hashes(b):
    return sorted(re.findall(r"sha256:[0-9a-f]{64}", b))
up, mine = blocks(sys.argv[1]), blocks(sys.argv[2])
up.pop("setuptools", None)
if {k: hashes(v) for k, v in up.items()} != {k: hashes(v) for k, v in mine.items()}:
    sys.exit("axross-markdown/pkg/requirements.lock differs from upstream's requirements.lock.txt")
PY
echo "check-locks: the committed locks match upstream"

# wheels for every system Python
python3 "$ROOT/tools/check-wheels.py" "$ROOT/axross/pkg/requirements.lock" 3.12 3.13 3.14 | grep -v -E '^(adb-shell|fusepy|manuf)==' | tee "$tmp/w1"
python3 "$ROOT/tools/apply-overrides.py" "$ROOT/axross/pkg/requirements.lock" "$ROOT/axross/pkg/requirements-py311-overrides.lock" > "$tmp/ax311.lock"
python3 "$ROOT/tools/check-wheels.py" "$tmp/ax311.lock" 3.11 | grep -v -E '^(adb-shell|fusepy|manuf)==' | tee "$tmp/w2"
python3 "$ROOT/tools/check-wheels.py" "$ROOT/axross-markdown/pkg/requirements.lock" 3.11 3.12 3.13 3.14 | tee "$tmp/w3"
if grep -h 'no wheel' "$tmp/w1" "$tmp/w2" "$tmp/w3" | grep -v 'backports-zstd.*3.14' | grep .; then
    echo "check-locks: a pin without a wheel for a target Python" >&2
    exit 1
fi
echo "check-locks: every pin has a wheel for every target Python"
