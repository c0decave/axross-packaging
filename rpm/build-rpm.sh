#!/bin/sh
# Build the .rpm of one app on Fedora. Run from the root of this repository in a fedora:NN container.
#
#   rpm/build-rpm.sh APP [RELEASE]          writes dist/rpm/APP-VERSION-RELEASE.fcNN.x86_64.rpm
#
# Needs: rpm-build python3 python3-pip curl tar gzip (dnf install).
set -eu
APP="${1:?usage: build-rpm.sh APP [RELEASE]}"
RELEASE="${2:-}"
ROOTDIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${OUT:-$ROOTDIR/dist/rpm}"
CACHE="${CACHE:-$ROOTDIR/.cache}"
. "$ROOTDIR/$APP/pkg/app.env"
RELEASE="${RELEASE:-$PKG_REVISION}"
SDE="${SOURCE_DATE_EPOCH:-$(git -C "$ROOTDIR" log -1 --format=%ct 2>/dev/null || date +%s)}"
export SOURCE_DATE_EPOCH="$SDE"
umask 022

WORK="$(mktemp -d "${TMPDIR:-/tmp}/build-rpm.XXXXXX")"
trap 'rm -rf -- "$WORK"' EXIT
ROOT="$WORK/root"
mkdir -p "$ROOT" "$OUT"
APP="$APP" ROOT="$ROOT" CACHE="$CACHE" WORK="$WORK" sh "$ROOTDIR/common/stage.sh"

REQUIRES=""
if [ "$KIND" = venv ]; then
    PYMINOR="$(python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])')"
    REQUIRES="Requires:       python(abi) = $PYMINOR"
fi
for r in $RPM_REQUIRES; do REQUIRES="$REQUIRES
Requires:       $r"; done
for r in $RPM_RECOMMENDS; do REQUIRES="$REQUIRES
Recommends:     $r"; done
for r in $RPM_SUGGESTS; do REQUIRES="$REQUIRES
Suggests:       $r"; done
REQUIRES="$REQUIRES
"

top="$WORK/rpmbuild"
mkdir -p "$top/SOURCES" "$top/SPECS"
tar --sort=name --owner=0 --group=0 --numeric-owner --mtime="@$SDE" -C "$ROOT" -czf "$top/SOURCES/root.tar.gz" .
DESCRIPTION="$(sed -n '2,$p' "$ROOTDIR/$APP/pkg/description.txt" | sed 's/^ //; s/^\.$//')"
SPEC="$top/SPECS/$APP.spec"
REQ_FILE="$WORK/requires.txt"; printf '%s' "$REQUIRES" > "$REQ_FILE"
DESC_FILE="$WORK/desc.txt"; printf '%s\n' "$DESCRIPTION" > "$DESC_FILE"
sed -e "s|@APP@|$APP|g; s|@VERSION@|$VERSION|g; s|@RELEASE@|$RELEASE|g; s|@SUMMARY@|$RPM_SUMMARY|g" \
    -e "s|@LICENSE@|$RPM_GROUP_LICENSE|g; s|@HOMEPAGE@|$HOMEPAGE|g; s|@MARKER@|$MARKER_DIR|g; s|@APPID@|$APP_ID|g" \
    -e "s|@SOURCE_FILE@|$(basename "$SOURCE_URL")|g; s|@SHA256@|$SOURCE_SHA256|g" \
    -e "s|@CHANGELOG_DATE@|$(date -u -d "@$SDE" '+%a %b %d %Y')|g" \
    -e "/@REQUIRES@/{r $REQ_FILE
d}" -e "/@DESCRIPTION@/{r $DESC_FILE
d}" "$ROOTDIR/rpm/app.spec.in" > "$SPEC"
rpmbuild -bb --define "_topdir $top" --define "_binary_payload w9.xzdio" --define "source_date_epoch_from_changelog 0" "$SPEC" >/dev/null
find "$top/RPMS" -name '*.rpm' -exec cp {} "$OUT/" \;
ls -la "$OUT"
