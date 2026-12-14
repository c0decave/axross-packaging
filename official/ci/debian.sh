#!/bin/bash
# The Debian source package of official/debian/PKG in a debian:sid container:
# official/ci/debian.sh PKG deps|build|lint|watch|autopkgtest
# Builds as an unprivileged user, like a buildd. Output: /build.
set -euo pipefail
PKG="${1:?package}"
STAGE="${2:?stage}"
. "$(dirname "$0")/common.sh"
OUT=/build
SRC=$OUT/$PKG-$VERSION
export DEBIAN_FRONTEND=noninteractive

case "$STAGE" in
deps)
    apt-get update -qq
    apt-get -y -qq full-upgrade
    apt-get install -y -qq --no-install-recommends build-essential devscripts lintian autopkgtest \
        autodep8 ca-certificates curl appstream desktop-file-utils python3
    ;;
build)
    ensure_builder
    rm -rf "$OUT"; mkdir -p "$OUT"
    fetch_sdist "$OUT/${PKG}_$VERSION.orig.tar.gz"
    tar -C "$OUT" -xzf "$OUT/${PKG}_$VERSION.orig.tar.gz"
    [ "$OUT/$TOPDIR" = "$SRC" ] || mv "$OUT/$TOPDIR" "$SRC"
    cp -a "$REPO/official/debian/$PKG/debian" "$SRC/"
    unplaceholder "$SRC/debian/control" "$SRC/debian/changelog" "$SRC/debian/copyright"
    apt-get build-dep -y -qq "$SRC"
    chown -R "$BUILDER" "$OUT"
    as_builder "cd '$SRC' && dpkg-buildpackage -us -uc -sa"
    ls -l "$OUT"
    ;;
lint)
    cd "$OUT"
    rc=0
    # the ITP bug number comes when the ITP is filed: until then debian/changelog says #NNNNNNN
    lintian --pedantic --display-info --display-experimental --fail-on error,warning \
        --suppress-tags initial-upload-closes-no-bugs,wrong-bug-number-in-closes \
        ./*.changes > lintian.txt 2>&1 || rc=$?
    cat lintian.txt
    grep -E '^[EWIPX]: ' lintian.txt > lintian-tags.txt || true
    annotate lintian lintian-tags.txt
    # the relations as built, and the installed files
    for deb in ./*.deb; do
        dpkg-deb -f "$deb" Package Version Depends Recommends Suggests | tee -a relations.txt
        echo "::notice title=$(basename "$deb")::$(dpkg-deb -f "$deb" Depends | tr '\n' ' ')"
    done
    rm -rf root; mkdir root
    for deb in ./*.deb; do dpkg-deb -x "$deb" root; done
    if ls root/usr/share/applications/*.desktop >/dev/null 2>&1; then
        desktop-file-validate root/usr/share/applications/*.desktop
    fi
    if ls root/usr/share/metainfo/*.metainfo.xml >/dev/null 2>&1; then
        appstreamcli validate --pedantic --no-net root/usr/share/metainfo/*.metainfo.xml
    fi
    exit $rc
    ;;
watch)
    cd "$SRC"
    # (uscan exits 1 when there is nothing newer: the report says what it found)
    { uscan --report --verbose 2>&1 || true; } | tee "$OUT/uscan.txt"
    grep -qE "Newest version of $PKG on remote site is [0-9.]+, (local version is|specified download version is) $VERSION" \
        "$OUT/uscan.txt"
    ;;
autopkgtest)
    cd "$OUT"
    ensure_builder
    rc=0
    autopkgtest --user="$BUILDER" --output-dir "$OUT/autopkgtest" ./*.changes -- null || rc=$?
    grep -hE '^(FAILED|ERROR) |^=+ .*(passed|failed|error).* in |^[0-9]+ (passed|failed)' \
        "$OUT"/autopkgtest/*-stdout > "$OUT/autopkgtest-summary.txt" 2>/dev/null || true
    grep -hE '^[a-z0-9-]+ +(PASS|FAIL|SKIP|FLAKY)' "$OUT/autopkgtest/summary" >> "$OUT/autopkgtest-summary.txt" 2>/dev/null || true
    cat "$OUT/autopkgtest-summary.txt"
    annotate autopkgtest "$OUT/autopkgtest-summary.txt"
    # 2: a test was skipped, 8: no tests; anything else is a failure
    [ "$rc" -eq 0 ] || [ "$rc" -eq 2 ] || exit $rc
    ;;
*)
    echo "unknown stage $STAGE" >&2; exit 2 ;;
esac
