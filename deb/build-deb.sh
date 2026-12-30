#!/bin/sh
# Build the .deb of one app for one suite. Run from the root of this repository, in the suite's container
# (debian:bookworm, debian:trixie, ubuntu:22.04, ubuntu:24.04, ubuntu:26.04) or on a machine of that release.
#
#   deb/build-deb.sh APP SUITE [REVISION]       APP: axross | axross-markdown | axross-amp | axross-notepad | axross-printer
#                                               SUITE: bookworm | trixie | jammy | noble | resolute | local
#   writes dist/APP_VERSION-REVISION~TAG_ARCH.deb
#
# Build needs: python3 python3-venv python3-pip (python apps), curl, ca-certificates, dpkg-dev, gzip.
# No debhelper: the package is assembled by hand (common/stage.sh) so the same script runs the same way
# on every release.
set -eu

APP="${1:?usage: build-deb.sh APP SUITE [REVISION]}"
SUITE="${2:?usage: build-deb.sh APP SUITE [REVISION]}"
REVISION="${3:-}"
ROOTDIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${OUT:-$ROOTDIR/dist}"
CACHE="${CACHE:-$ROOTDIR/.cache}"
MAINTAINER="c0decave <c0decave@users.noreply.github.com>"

case "$SUITE" in
    bookworm) TAG=deb12;;
    trixie)   TAG=deb13;;
    jammy)    TAG=ubuntu22.04;;
    noble)    TAG=ubuntu24.04;;
    resolute) TAG=ubuntu26.04;;
    local)    TAG=local;;
    *) echo "build-deb: unknown suite $SUITE" >&2; exit 2;;
esac

. "$ROOTDIR/$APP/pkg/app.env"
# the licences in a prebuilt binary (app.env: DEB_LICENSES); the default is axross-amp's list
BINARY_LICENSES="${DEB_LICENSES:-Apache-2.0 MIT MPL-2.0 Unicode-3.0 OFL-1.1 Ubuntu-font-1.0}"
REVISION="${REVISION:-$PKG_REVISION}"
ARCH="$(dpkg --print-architecture)"
if [ "${ARCHES:-}" ] && ! echo " $ARCHES " | grep -q " $ARCH "; then
    echo "build-deb: $APP is built for: $ARCHES (this is $ARCH)" >&2
    exit 3
fi
DEBVER="$VERSION-$REVISION~$TAG"
PKG="${APP}_${DEBVER}_${ARCH}.deb"
SDE="${SOURCE_DATE_EPOCH:-$(git -C "$ROOTDIR" log -1 --format=%ct 2>/dev/null || date +%s)}"
export SOURCE_DATE_EPOCH="$SDE"
umask 022

WORK="$(mktemp -d "${TMPDIR:-/tmp}/build-deb.XXXXXX")"
trap 'rm -rf -- "$WORK"' EXIT
ROOT="$WORK/root"
mkdir -p "$ROOT/DEBIAN" "$OUT" "$CACHE"

APP="$APP" ROOT="$ROOT" CACHE="$CACHE" WORK="$WORK" sh "$ROOTDIR/common/stage.sh"

PYDEP=""
if [ "$KIND" = venv ]; then
    PYMINOR="$(python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])')"
    PYNEXT="$(python3 -c 'import sys; print("%d.%d" % (sys.version_info[0], sys.version_info[1] + 1))')"
    PYDEP="python3 (>= $PYMINOR~), python3 (<< $PYNEXT)"
fi
echo "/etc/$MARKER_DIR/no-update-check" > "$ROOT/DEBIAN/conffiles"

# --- documentation: copyright (DEP-5) and changelog -------------------------------------------------------
DOC="$ROOT/usr/share/doc/$APP"
RFC_DATE="$(date -u -R -d "@$SDE")"
{
    echo "$APP ($DEBVER) $SUITE; urgency=medium"
    echo
    echo "  * Packaged from the upstream release $VERSION ($(basename "$SOURCE_URL"), sha256 $SOURCE_SHA256)."
    if [ "$KIND" = venv ]; then echo "  * Python dependencies bundled in /usr/lib/$APP/venv from hash-pinned lock files."; fi
    echo "  * The check for new releases is switched off: APT updates this package."
    echo
    echo " -- $MAINTAINER  $RFC_DATE"
} | gzip -9n > "$DOC/changelog.Debian.gz"
{
    echo "Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/"
    echo "Upstream-Name: $APP"
    echo "Source: $HOMEPAGE"
    echo
    echo "Files: *"
    echo "Copyright: $(date -u -d "@$SDE" +%Y) The $APP authors"
    echo "License: Apache-2.0"
    echo
    if [ "$KIND" = venv ]; then
        echo "Files: usr/lib/$APP/venv/*"
        echo "Copyright: the authors of the bundled packages"
        echo "License: GPL-3"
        echo "Comment: Python packages installed from PyPI by hash-pinned lock files (PyQt6 is GPL-3 or commercial,"
        echo " so the combined work is distributed under GPL-3). The licence file of each package is in its"
        echo " *.dist-info directory under usr/lib/$APP/venv/lib/; THIRD_PARTY_LICENSES* in this directory lists them."
    else
        echo "Files: usr/lib/$APP/*"
        echo "Copyright: the authors of the linked Rust crates and fonts"
        echo "License: $(echo "$BINARY_LICENSES" | sed 's/ / and /g')"
        echo "Comment: The release binary links its crates statically; THIRD_PARTY_LICENSES.md in this directory"
        echo " lists every crate with its licence."
    fi
    echo
    echo "License: Apache-2.0"
    echo " On Debian systems, the complete text of the Apache License 2.0 can be found in"
    echo " /usr/share/common-licenses/Apache-2.0."
    if [ "$KIND" = venv ]; then
        echo
        echo "License: GPL-3"
        echo " On Debian systems, the complete text of the GNU General Public License version 3 can be found in"
        echo " /usr/share/common-licenses/GPL-3."
    else
        for lic in $BINARY_LICENSES; do
            [ "$lic" = Apache-2.0 ] && continue
            echo
            echo "License: $lic"
            if [ "$lic" = MPL-2.0 ]; then
                echo " On Debian systems, the complete text can be found in /usr/share/common-licenses/MPL-2.0."
            elif [ "$lic" = MIT ]; then
                echo " See THIRD_PARTY_LICENSES.md for the text and the copyright holders of each crate."
            else
                echo " See THIRD_PARTY_LICENSES.md."
            fi
        done
    fi
} > "$DOC/copyright"
chmod 644 "$DOC"/*

# --- control file, md5sums, build ------------------------------------------------------------------------------
DEPENDS_ALL="$DEPENDS"
[ -n "$PYDEP" ] && DEPENDS_ALL="$PYDEP, $DEPENDS_ALL"
INSTALLED_SIZE="$(du -sk --exclude=DEBIAN "$ROOT" | cut -f1)"
{
    echo "Package: $APP"
    echo "Version: $DEBVER"
    echo "Architecture: $ARCH"
    echo "Maintainer: $MAINTAINER"
    echo "Installed-Size: $INSTALLED_SIZE"
    echo "Depends: $DEPENDS_ALL"
    [ -n "${RECOMMENDS:-}" ] && echo "Recommends: $RECOMMENDS"
    [ -n "${SUGGESTS:-}" ] && echo "Suggests: $SUGGESTS"
    echo "Section: $SECTION"
    echo "Priority: optional"
    echo "Homepage: $HOMEPAGE"
    echo "Description: $(cat "$ROOTDIR/$APP/pkg/description.txt")"
} > "$ROOT/DEBIAN/control"
(cd "$ROOT" && find . -type f ! -path './DEBIAN/*' -printf '%P\0' | sort -z | xargs -0 md5sum) > "$ROOT/DEBIAN/md5sums"
chmod 644 "$ROOT/DEBIAN/control" "$ROOT/DEBIAN/md5sums" "$ROOT/DEBIAN/conffiles"
find "$ROOT" -type d -empty -delete
find "$ROOT" -exec touch -h -d "@$SDE" {} +
dpkg-deb --root-owner-group -Zxz -z6 --build "$ROOT" "$OUT/$PKG" >/dev/null
echo "build-deb: $OUT/$PKG ($(du -h "$OUT/$PKG" | cut -f1), $INSTALLED_SIZE KiB installed)"
