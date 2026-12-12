#!/bin/bash
# Which shared libraries do the bundled binaries need that the system does not have? Run after the package
# is installed (in a fresh container with --no-install-recommends). Fails for the libraries Qt cannot start
# without; prints the rest as warnings (optional backends, Wayland, X11 extras).
#   common/check-libs.sh /usr/lib/axross
set -eu
dir="${1:?usage: check-libs.sh DIR}"
report="$(mktemp)"
while IFS= read -r -d '' f; do
    out="$(ldd "$f" 2>/dev/null | grep 'not found' || true)"
    if [ -n "$out" ]; then printf '%s\n%s\n' "$f" "$out" >> "$report"; fi
done < <(find "$dir" -type f \( -name '*.so' -o -name '*.so.*' \) -print0 | sort -z)
if [ ! -s "$report" ]; then
    echo "check-libs: every bundled library resolves"
    rm -f "$report"
    exit 0
fi
echo "check-libs: libraries that are not found:"
cat "$report"
# must-have: Qt core, the xcb platform plugin, the PyQt6 modules the programs import first
must="$(awk '/^\//{f=$0; next} f ~ /(libQt6(Core|Gui|Widgets|DBus|Svg|Network)\.so|platforms\/libqxcb\.so|PyQt6\/(QtCore|QtGui|QtWidgets)\.abi3\.so)/ {print f ": " $1}' "$report")"
if [ -n "$must" ]; then
    # (last, so that the CI annotation, which keeps the tail of the output, shows them)
    echo "check-libs: needed to start, not found:"
    echo "$must"
    echo "check-libs: FAIL - a library Qt needs to start is missing (see above): add its package to Depends" >&2
    rm -f "$report"
    exit 1
fi
echo "check-libs: only optional libraries are missing (warnings)"
rm -f "$report"
