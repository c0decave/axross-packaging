#!/bin/sh
# Build the single-file Flatpak bundle of one app from flatpak/io.github.c0decave.APP.yml.
#
#   flatpak/build-bundle.sh APP [ARCH]     APP: axross | axross-markdown | axross-amp | axross-notepad | axross-printer
#   writes dist/flatpak/APP-VERSION-ARCH.flatpak
#
# Needs flatpak, flatpak-builder and the runtime + SDK of flatpak/runtime.env installed for the user
# (flatpak.yml does that, with the pinned commits). The bundle names Flathub as its runtime repository:
# `flatpak install ./x.flatpak` fetches the runtime from there.
set -eu
APP="${1:?usage: build-bundle.sh APP [ARCH]}"
ARCH="${2:-$(flatpak --default-arch)}"
ROOTDIR="$(cd "$(dirname "$0")/.." && pwd)"
. "$ROOTDIR/flatpak/runtime.env"
. "$ROOTDIR/$APP/pkg/app.env"
OUT="${OUT:-$ROOTDIR/dist/flatpak}"
mkdir -p "$OUT"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/flatpak-$APP.XXXXXX")"
# the manifest's sources are relative to it: the filled-in copy lives next to the template
MANIFEST="$ROOTDIR/flatpak/.build-$APP_ID.yml"
trap 'rm -rf -- "$WORK" "$MANIFEST"' EXIT
sed "s/@RUNTIME_BRANCH@/$RUNTIME_BRANCH/" "$ROOTDIR/flatpak/$APP_ID.yml" > "$MANIFEST"
flatpak-builder --user --arch="$ARCH" --disable-rofiles-fuse --force-clean --default-branch=stable \
    --state-dir="$WORK/state" --repo="$WORK/repo" "$WORK/build" "$MANIFEST"
BUNDLE="$OUT/$APP-$VERSION-$ARCH.flatpak"
flatpak build-bundle --arch="$ARCH" --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo \
    "$WORK/repo" "$BUNDLE" "$APP_ID" stable
echo "build-bundle: $BUNDLE ($(du -h "$BUNDLE" | cut -f1))"
