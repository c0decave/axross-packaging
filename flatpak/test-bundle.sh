#!/bin/sh
# Install a bundle for the user and smoke-test it (no display: Qt runs offscreen).
#   flatpak/test-bundle.sh APP BUNDLE
set -eu
APP="${1:?usage: test-bundle.sh APP BUNDLE}"
BUNDLE="${2:?usage: test-bundle.sh APP BUNDLE}"
ROOTDIR="$(cd "$(dirname "$0")/.." && pwd)"
. "$ROOTDIR/$APP/pkg/app.env"
fail() { echo "test-bundle: FAIL: $*" >&2; exit 1; }
ok() { echo "test-bundle: ok: $*"; }
run() { flatpak run --user --env=QT_QPA_PLATFORM=offscreen "$@"; }

flatpak install --user -y --noninteractive "$BUNDLE"
flatpak info --user "$APP_ID"
ver="$(run "$APP_ID" --version 2>&1)" || fail "--version: $ver"
echo "$ver" | grep -q "$VERSION" || fail "--version says '$ver', expected $VERSION"
ok "--version: $ver"
exported="$HOME/.local/share/flatpak/exports/share"
[ -f "$exported/applications/$APP_ID.desktop" ] || fail "desktop file not exported"
ls "$exported"/icons/hicolor/*/apps/"$APP_ID".* >/dev/null 2>&1 || fail "icon not exported"
ok "desktop file and icon exported"

# libraries the program loads: a missing one is reported (an error for the linked ones)
case "$KIND" in
binary) bin="/app/lib/$APP/$APP"
        missing="$(run --command=sh "$APP_ID" -c "ldd $bin | grep 'not found' || true")"
        [ -z "$missing" ] || fail "linked libraries missing: $missing"
        for l in libxkbcommon.so.0 libxkbcommon-x11.so.0 libwayland-client.so.0 libvulkan.so.1 libEGL.so.1 libX11.so.6 libXcursor.so.1 libfontconfig.so.1; do
            run --command=sh "$APP_ID" -c "ldconfig -p | grep -q '$l'" || echo "::warning title=$APP flatpak::$l (loaded at run time) is not in the runtime"
        done;;
venv)   py="/app/lib/$APP/venv/bin/python"
        run --command="$py" "$APP_ID" -c 'import PyQt6.QtWidgets as w; w.QApplication([]); print("Qt ok")' || fail "PyQt6 does not start"
        xcb="$(run --command=sh "$APP_ID" -c "ldd /app/lib/$APP/venv/lib/python3*/site-packages/PyQt6/Qt6/plugins/platforms/libqxcb.so | grep 'not found' || true")"
        [ -z "$xcb" ] || echo "::warning title=$APP flatpak::the X11 (xcb) platform plugin misses: $(echo "$xcb" | tr '\n' ' ')";;
esac
case "$APP" in
axross)
    run --command="$py" "$APP_ID" -c 'import paramiko, cryptography, PIL, keyring, smbprotocol, boto3, py7zr, dulwich, requests, numpy, axross; print("imports ok")' \
        || fail "the bundled modules do not import"
    run "$APP_ID" --mcp-list-tools | python3 -c 'import json,sys; assert json.load(sys.stdin)' || fail "--mcp-list-tools";;
axross-notepad)
    run "$APP_ID" --self-test || fail "--self-test";;
axross-printer)
    run "$APP_ID" --self-test || fail "axross-printer-gui --self-test"
    run --command=axross-printer "$APP_ID" --version | grep -q "$VERSION" || fail "axross-printer --version";;
axross-markdown)
    printf '# Title\n\n* one\n' > "$HOME/flatpak-test.md"
    run --command=axross-mdcat "$APP_ID" "$HOME/flatpak-test.md" | grep -q Title || fail "axross-mdcat"
    rm -f "$HOME/flatpak-test.md";;
esac
ok "$APP_ID works"
