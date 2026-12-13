#!/bin/bash
# The Debian source package of official/debian/axross-markdown in a debian:sid
# container: official/ci/debian.sh deps|build|lint|watch|autopkgtest
# Builds as an unprivileged user, like a buildd. Output: /build.
set -euo pipefail
. "$(dirname "$0")/common.sh"
OUT=/build
SRC=$OUT/axross-markdown-$VERSION
export DEBIAN_FRONTEND=noninteractive

case "${1:?stage}" in
deps)
    apt-get update -qq
    apt-get -y -qq full-upgrade
    apt-get install -y -qq --no-install-recommends build-essential devscripts lintian autopkgtest \
        ca-certificates curl appstream desktop-file-utils python3
    ;;
build)
    ensure_builder
    rm -rf "$OUT"; mkdir -p "$OUT"
    fetch_sdist "$OUT/axross-markdown_$VERSION.orig.tar.gz"
    tar -C "$OUT" -xzf "$OUT/axross-markdown_$VERSION.orig.tar.gz"
    mv "$OUT/axross_markdown-$VERSION" "$SRC"
    cp -a "$REPO/official/debian/axross-markdown/debian" "$SRC/"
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
    # the installed files
    rm -rf root; mkdir root; dpkg-deb -x ./*.deb root
    desktop-file-validate root/usr/share/applications/*.desktop
    appstreamcli validate --pedantic --no-net root/usr/share/metainfo/*.metainfo.xml
    exit $rc
    ;;
watch)
    cd "$SRC"
    # (uscan exits 1 when there is nothing newer: the report says what it found)
    { uscan --report --verbose 2>&1 || true; } | tee "$OUT/uscan.txt"
    grep -qE "Newest version of axross-markdown on remote site is [0-9.]+, (local version is|specified download version is) $VERSION" \
        "$OUT/uscan.txt"
    ;;
autopkgtest)
    cd "$OUT"
    ensure_builder
    rc=0
    autopkgtest --user="$BUILDER" --output-dir "$OUT/autopkgtest" ./*.changes -- null || rc=$?
    grep -hE '^(FAILED|ERROR) |^=+ .*(passed|failed|error).* in ' "$OUT"/autopkgtest/*-stdout \
        > "$OUT/autopkgtest-summary.txt" 2>/dev/null || true
    cat "$OUT/autopkgtest-summary.txt"
    annotate autopkgtest "$OUT/autopkgtest-summary.txt"
    # 2: a test was skipped, 8: no tests; anything else is a failure
    [ "$rc" -eq 0 ] || [ "$rc" -eq 2 ] || exit $rc
    ;;
*)
    echo "unknown stage $1" >&2; exit 2 ;;
esac
