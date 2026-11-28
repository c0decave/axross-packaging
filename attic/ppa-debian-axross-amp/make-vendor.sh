#!/bin/sh
# Component tarball for a multi-tarball orig: axross-amp_VERSION.orig.tar.gz (the GitHub tag archive,
# renamed) plus axross-amp_VERSION.orig-vendor.tar.xz, which dpkg-source unpacks into vendor/.
# Needs network + cargo. Usage: make-vendor.sh 0.17.0
set -eu
v="${1:?version}"
work="$(mktemp -d)"
curl -fsSL -o "$work/src.tar.gz" "https://github.com/c0decave/axross-amp/archive/refs/tags/v$v.tar.gz"
tar -C "$work" -xzf "$work/src.tar.gz"
cp "$work/src.tar.gz" "axross-amp_$v.orig.tar.gz"
cd "$work/axross-amp-$v"
cargo vendor --locked vendor >/dev/null
tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner -C vendor -cJf "$OLDPWD/axross-amp_$v.orig-vendor.tar.xz" .
