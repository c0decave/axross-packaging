#!/bin/sh
# Regenerate cargo-sources.json from the Cargo.lock of the release tag.
# flatpak-cargo-generator.py: https://github.com/flatpak/flatpak-builder-tools (cargo/). Needs aiohttp, tomlkit.
set -eu
v="${1:?version, e.g. 0.17.0}"
w="$(mktemp -d)"
curl -fsSL "https://raw.githubusercontent.com/c0decave/axross-amp/v$v/Cargo.lock" -o "$w/Cargo.lock"
python3 flatpak-cargo-generator.py "$w/Cargo.lock" -o cargo-sources.json
