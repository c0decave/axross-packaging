#!/bin/sh
# Smoke test of an installed package, run in a fresh container after `apt-get install ./pkg.deb`.
#   deb/test-install.sh APP                    (from the root of this repository)
# No display is needed: Qt runs with the "offscreen" platform.
set -eu
APP="${1:?usage: test-install.sh APP}"
ROOTDIR="$(cd "$(dirname "$0")/.." && pwd)"
. "$ROOTDIR/$APP/pkg/app.env"
HOME="$(mktemp -d)"
XDG_RUNTIME_DIR="$(mktemp -d)"
export QT_QPA_PLATFORM=offscreen HOME XDG_RUNTIME_DIR
chmod 700 "$XDG_RUNTIME_DIR"
fail() { echo "test-install: FAIL: $*" >&2; exit 1; }
ok() { echo "test-install: ok: $*"; }

if command -v dpkg >/dev/null; then PM=deb; else PM=rpm; fi
if [ "$PM" = deb ]; then
    dpkg -s "$APP" | grep -q '^Status: install ok installed' || fail "$APP is not installed"
else
    rpm -q "$APP" >/dev/null || fail "$APP is not installed"
fi
[ -f "/etc/$MARKER_DIR/no-update-check" ] || fail "the update marker /etc/$MARKER_DIR/no-update-check is missing"
ok "installed, marker present"

for cmd in $COMMANDS; do command -v "$cmd" >/dev/null || fail "/usr/bin/$cmd is missing"; done
ver="$("${COMMANDS%% *}" --version 2>&1)" || fail "--version failed: $ver"
echo "$ver" | grep -q "$VERSION" || fail "--version says '$ver', expected $VERSION"
ok "--version: $ver"

# the desktop file, the AppStream data and the icon are in place and valid
[ -f "/usr/share/applications/$APP_ID.desktop" ] || fail "desktop file missing"
[ -f "/usr/share/metainfo/$APP_ID.metainfo.xml" ] || fail "metainfo missing"
if command -v desktop-file-validate >/dev/null; then
    # (desktop-file-utils before 0.27, Debian 12, does not know the key SingleMainWindow of the 1.5 specification)
    dfv="$(desktop-file-validate "/usr/share/applications/$APP_ID.desktop" 2>&1)" || true
    echo "$dfv"
    if echo "$dfv" | grep ': error:' | grep -qv 'SingleMainWindow'; then fail "desktop-file-validate"; fi
fi
if command -v appstreamcli >/dev/null; then
    # (appstream before 0.16, Ubuntu 22.04, fails on warnings, e.g. url type vcs-browser of a newer specification:
    # only errors fail the test)
    asv="$(appstreamcli validate --no-net "/usr/share/metainfo/$APP_ID.metainfo.xml" 2>&1)" || true
    echo "$asv"
    if echo "$asv" | grep -q '^E: '; then fail "appstreamcli validate"; fi
fi
ls /usr/share/icons/hicolor/*/apps/"$APP_ID".* >/dev/null 2>&1 || fail "icon missing"
ok "desktop file, metainfo, icon"

case "$APP" in
axross)
    python="/usr/lib/axross/venv/bin/python"
    "$python" -c '
import PyQt6.QtWidgets as w, PyQt6.QtSvg, PyQt6.QtPdf
app = w.QApplication([])
import paramiko, cryptography, PIL, keyring, watchdog, smbprotocol, boto3, py7zr, dulwich, requests, numpy, ldap3, pymongo, redis, psycopg, adb_shell, manuf, puremagic, chardet
import axross
print("imports ok, Qt", w.QApplication.instance().applicationName() == "" and "running")' || fail "the bundled modules do not import"
    axross --mcp-list-tools | "$python" -c 'import json,sys; d=json.load(sys.stdin); assert d' || fail "--mcp-list-tools"
    ok "modules import, headless tool listing works"
    ;;
axross-markdown)
    python="/usr/lib/axross-markdown/venv/bin/python"
    "$python" -c 'import PyQt6.QtWidgets as w, markdown_it, mdit_py_plugins, pygments, PIL; w.QApplication([])' || fail "the bundled modules do not import"
    printf '# Title\n\n* one\n* two\n\n```python\nprint(1)\n```\n' > "$HOME/t.md"
    axross-mdcat "$HOME/t.md" | grep -q Title || fail "axross-mdcat output"
    axross-markdown --html "$HOME/t.md" | grep -qi '<html' || fail "axross-markdown --html"
    ok "mdcat and html output"
    ;;
axross-amp)
    [ -x /usr/lib/axross-amp/axross-amp ] || fail "binary missing"
    ok "binary present"
    ;;
axross-notepad)
    out="$(axross-notepad --self-test 2>&1)" || fail "--self-test: $out"
    ok "$out"
    ;;
axross-printer)
    out="$(axross-printer-gui --self-test 2>&1)" || fail "axross-printer-gui --self-test: $out"
    ver="$(axross-printer-gui --version 2>&1)" || fail "axross-printer-gui --version: $ver"
    echo "$ver" | grep -q "$VERSION" || fail "axross-printer-gui --version says '$ver', expected $VERSION"
    ok "$out"
    ;;
esac

# the program starts its window: offscreen, it must stay up (timeout ends it with 124), not crash
start_window() {
    set +e
    timeout 15 "$@" >/dev/null 2>&1
    rc=$?
    set -e
    [ "$rc" = 124 ] || fail "the window did not stay up for 15 s (exit $rc)"
    ok "the GUI starts (offscreen) and keeps running"
}
case "$APP" in
axross) start_window axross --foreground ;;
axross-markdown) printf '# x\n' > "$HOME/w.md"; start_window axross-markdown "$HOME/w.md" ;;
axross-amp|axross-notepad|axross-printer) : ;;   # need a graphics device; the checks above ran the binaries
esac

# libraries
"$ROOTDIR/common/check-libs.sh" "/usr/lib/$APP" || fail "missing libraries"

# remove (and purge) leave nothing behind
if [ "$PM" = deb ]; then
    apt-get remove -y "$APP" >/dev/null
    [ ! -e "/usr/lib/$APP" ] && [ ! -e "/usr/bin/${COMMANDS%% *}" ] || fail "remove left files behind"
    [ -f "/etc/$MARKER_DIR/no-update-check" ] || fail "remove deleted the conffile (it belongs to purge)"
    apt-get purge -y "$APP" >/dev/null
else
    dnf -y remove "$APP" >/dev/null
    [ ! -e "/usr/lib/$APP" ] && [ ! -e "/usr/bin/${COMMANDS%% *}" ] || fail "remove left files behind"
fi
[ ! -e "/etc/$MARKER_DIR" ] || fail "remove/purge left /etc/$MARKER_DIR"
ok "remove is clean"
echo "test-install: all passed for $APP"
