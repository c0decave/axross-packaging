#!/bin/sh
# Make Source1 for axross-amp.spec: the vendored crates of the tagged Cargo.lock.
# Needs network + cargo. Usage: make-vendor.sh 0.17.0
set -eu
v="${1:?version}"
work="$(mktemp -d)"
curl -fsSL -o "$work/src.tar.gz" "https://github.com/c0decave/axross-amp/archive/refs/tags/v$v.tar.gz"
tar -C "$work" -xzf "$work/src.tar.gz"
cd "$work/axross-amp-$v"
cargo vendor --locked vendor >/dev/null
tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner -cJf "$OLDPWD/axross-amp-$v-vendor.tar.xz" vendor
echo "wrote axross-amp-$v-vendor.tar.xz"
