#!/bin/bash
# The RPM of official/fedora/PKG or official/opensuse/PKG in a fedora:rawhide or an
# opensuse/tumbleweed container: official/ci/rpm.sh fedora|opensuse PKG deps|build|lint|smoke
# Builds as an unprivileged user. Output: ~builder/rpmbuild.
set -euo pipefail
DISTRO="${1:?fedora|opensuse}"
PKG="${2:?package}"
STAGE="${3:?stage}"
. "$(dirname "$0")/common.sh"
DIR="$REPO/official/$DISTRO/$PKG"
TOP=/home/$BUILDER/rpmbuild
SPEC=$TOP/SPECS/$PKG.spec
RPMB="rpmbuild --define '_topdir $TOP'"

install_pkgs() {
    if [ "$DISTRO" = fedora ]; then
        dnf -y -q --setopt=install_weak_deps=False install "$@"
    else
        zypper -n -q install --no-recommends "$@"
    fi
}

case "$STAGE" in
deps)
    if [ "$DISTRO" = fedora ]; then
        dnf -y -q upgrade --refresh
        install_pkgs rpm-build rpmlint rpmdevtools python3-devel pyproject-rpm-macros curl shadow-utils \
            dnf5-plugins util-linux
    else
        zypper -n -q refresh
        zypper -n -q dup --no-recommends
        install_pkgs rpm-build rpmlint python-rpm-macros curl shadow util-linux tar gzip
    fi
    ;;
build)
    ensure_builder
    rm -rf "$TOP"
    mkdir -p "$TOP"/{SOURCES,SPECS,BUILD,RPMS,SRPMS}
    for f in "$DIR"/*.patch "$DIR"/*.1 "$DIR/$PKG.changes"; do
        [ ! -f "$f" ] || cp "$f" "$TOP/SOURCES/"
    done
    cp "$DIR/$PKG.spec" "$SPEC"
    unplaceholder "$SPEC"
    fetch_sdist "$TOP/SOURCES/$SDIST"
    chown -R "$BUILDER" "$TOP"
    if [ "$DISTRO" = fedora ]; then
        dnf -y -q builddep "$SPEC"
        # %generate_buildrequires: rpmbuild -br says what else is needed (exit 11) until nothing is
        for _ in 1 2 3 4 5; do
            if as_builder "$RPMB -br '$SPEC'"; then break; fi
            dnf -y -q builddep "$(ls -t "$TOP"/SRPMS/*.buildreqs.nosrc.rpm | head -n 1)"
        done
    else
        # OBS writes the .changes into %changelog (changelog2spec): the same here
        awk '/^-+$/ {next}
             /^[A-Z][a-z][a-z] [A-Z][a-z][a-z] +[0-9]+ [0-9:]+ [A-Z]+ [0-9]+ - / {
                 split($0, h, " - "); split(h[1], d, " +"); printf "* %s %s %s %s %s\n", d[1], d[2], d[3], d[6], h[2]; head = 1; next }
             head && /^$/ {next}
             {head = 0; print}' "$TOP/SOURCES/$PKG.changes" >> "$SPEC"
        unplaceholder "$SPEC"
        mapfile -t brs < <(rpmspec -q --buildrequires "$SPEC" | sed -E 's/ +//g')
        install_pkgs "${brs[@]}"
    fi
    sde=""
    if [ "$DISTRO" = opensuse ]; then
        # OBS sets SOURCE_DATE_EPOCH from the newest .changes entry: Python then writes hash-based
        # byte code, whose check does not depend on the mtimes fdupes changes when it links files
        sde="SOURCE_DATE_EPOCH=$(date -u -d "$(sed -n '2s/ - .*//p' "$DIR/$PKG.changes")" +%s) "
        echo "$sde"
    fi
    as_builder "${sde}$RPMB -ba '$SPEC'"
    find "$TOP/RPMS" "$TOP/SRPMS" -name '*.rpm' -print
    ;;
lint)
    cd "$TOP"
    rc=0
    files=("SPECS/$PKG.spec" SRPMS/*.src.rpm RPMS/noarch/*.rpm)
    rcfile=()
    [ ! -f "$DIR/$PKG.rpmlintrc" ] || rcfile=(-r "$DIR/$PKG.rpmlintrc")
    rpmlint "${rcfile[@]}" "${files[@]}" > rpmlint.txt 2>&1 || rc=$?
    cat rpmlint.txt
    grep -E ': [EW]: ' rpmlint.txt > rpmlint-tags.txt || true
    annotate rpmlint rpmlint-tags.txt
    exit $rc
    ;;
smoke)
    if [ "$DISTRO" = fedora ]; then
        dnf -y -q install "$TOP"/RPMS/noarch/*.rpm
    else
        zypper -n -q install --no-recommends --allow-unsigned-rpm "$TOP"/RPMS/noarch/*.rpm
    fi
    tmp="$(mktemp -d)"; chown "$BUILDER" "$tmp"
    # the smoke test of the Debian package: the same installed files
    as_builder "AUTOPKGTEST_TMP='$tmp' sh '$REPO/official/debian/$PKG/debian/tests/smoke'"
    ;;
*)
    echo "unknown stage $STAGE" >&2; exit 2 ;;
esac
