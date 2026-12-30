#!/bin/sh
# Stage the files of a package into ROOT: the program (a private venv built from hash-pinned locks, or the
# upstream release binary), the /usr/bin commands, the update-check marker, menu entry, AppStream data,
# icons and manual pages. The result is the same for .deb and .rpm; the callers add their own metadata.
#
#   APP=axross ROOT=/tmp/root CACHE=.cache WORK=/tmp/w common/stage.sh
#   STAGE_USR=/app ...   (Flatpak: the prefix /app instead of /usr; flatpak/build-bundle.sh)
#
# Writes $WORK/src (the unpacked upstream release, for the licence files) and leaves the facts of
# APP/pkg/app.env in the environment of the caller when sourced with STAGE_SOURCE_ONLY=1 (not needed:
# callers source app.env themselves).
set -eu
: "${APP:?}" "${ROOT:?}" "${CACHE:?}" "${WORK:?}"
ROOTDIR="$(cd "$(dirname "$0")/.." && pwd)"
. "$ROOTDIR/$APP/pkg/app.env"
USR="${STAGE_USR:-/usr}"
PREFIX="$USR/lib/$APP"
umask 022
mkdir -p "$ROOT" "$CACHE" "$WORK"

# --- 1. the upstream release, checked against the pinned sha256 -------------------------------------------
TARBALL="$CACHE/$(basename "$SOURCE_URL")"
if [ ! -f "$TARBALL" ]; then
    curl -fsSL --retry 3 -o "$TARBALL.part" "$SOURCE_URL"
    mv "$TARBALL.part" "$TARBALL"
fi
echo "$SOURCE_SHA256  $TARBALL" | sha256sum -c - >/dev/null || { echo "stage: sha256 of $TARBALL does not match $APP/pkg/app.env" >&2; exit 1; }
rm -rf "$WORK/src"; mkdir "$WORK/src"
tar --no-same-owner -xzf "$TARBALL" -C "$WORK/src" --strip-components=1

# --- 2. the program ------------------------------------------------------------------------------------
case "$KIND" in
venv)
    OVERRIDES=""
    [ -f "$ROOTDIR/$APP/pkg/requirements-py311-overrides.lock" ] && OVERRIDES="$ROOTDIR/$APP/pkg/requirements-py311-overrides.lock"
    DESTDIR="$ROOT" VENV="$PREFIX/venv" SRC="$WORK/src" LOCK="$ROOTDIR/$APP/pkg/requirements.lock" OVERRIDES="$OVERRIDES" \
        BUILD_LOCK="$ROOTDIR/$APP/pkg/build-requirements.lock" APP_NAME="$DIST_NAME" KEEP_SCRIPTS="$KEEP_SCRIPTS" \
        sh "$ROOTDIR/common/build-venv.sh"
    ;;
binary)
    for cmd in $COMMANDS; do install -Dm755 "$WORK/src/$cmd" "$ROOT$PREFIX/$cmd"; done
    ;;
*) echo "stage: unknown KIND $KIND" >&2; exit 2;;
esac

# --- 3. commands: $USR/bin wrappers (the update check is switched off for versions without the marker) -----
install -d "$ROOT$USR/bin"
for cmd in $COMMANDS; do
    if [ "$KIND" = venv ]; then target="$PREFIX/venv/bin/$cmd"; else target="$PREFIX/$cmd"; fi
    cat > "$ROOT$USR/bin/$cmd" <<EOT
#!/bin/sh
# Installed by the $APP package. $UPDATE_ENV keeps releases that do not read
# /etc/$MARKER_DIR/no-update-check yet from asking GitHub for updates: the package manager updates this program.
$UPDATE_ENV=1
export $UPDATE_ENV
exec $target "\$@"
EOT
    chmod 755 "$ROOT$USR/bin/$cmd"
done

# the marker file the patched releases read (a config file, so an administrator's edits survive upgrades)
install -d "$ROOT/etc/$MARKER_DIR"
cat > "$ROOT/etc/$MARKER_DIR/no-update-check" <<EOT
# The existence of this file keeps $APP from checking GitHub for new releases at start.
# The package manager updates $APP. Remove the file to switch the check back on.
EOT
chmod 644 "$ROOT/etc/$MARKER_DIR/no-update-check"

# --- 4. menu entry, AppStream data, icons, manual pages --------------------------------------------------
META="$ROOTDIR/$APP/metadata"
install -Dm644 "$META/$APP_ID.desktop" "$ROOT$USR/share/applications/$APP_ID.desktop"
install -Dm644 "$META/$APP_ID.metainfo.xml" "$ROOT$USR/share/metainfo/$APP_ID.metainfo.xml"
[ -f "$META/$APP_ID.svg" ] && install -Dm644 "$META/$APP_ID.svg" "$ROOT$USR/share/icons/hicolor/scalable/apps/$APP_ID.svg"
for png in "$META"/icons/"$APP_ID"-*.png; do
    [ -f "$png" ] || continue
    size="${png##*-}"; size="${size%.png}"
    install -Dm644 "$png" "$ROOT$USR/share/icons/hicolor/${size}x${size}/apps/$APP_ID.png"
done
for page in $MAN_PAGES; do
    install -d "$ROOT$USR/share/man/man1"
    gzip -9n -c "$ROOTDIR/$APP/pkg/$page" > "$ROOT$USR/share/man/man1/$page.gz"
done

# --- 5. the upstream's licence texts and documents ----------------------------------------------------------
DOC="$ROOT$USR/share/doc/$APP"
install -d "$DOC"
for f in $DOCS $LICENSE_FILE; do
    [ -f "$WORK/src/$f" ] && install -Dm644 "$WORK/src/$f" "$DOC/$f"
done
if [ -f "$DOC/CHANGELOG.md" ]; then gzip -9n "$DOC/CHANGELOG.md"; mv "$DOC/CHANGELOG.md.gz" "$DOC/changelog.gz"; fi
exit 0
