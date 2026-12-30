#!/bin/sh
# Attach the built bundles to releases (flatpak.yml, job publish).
#   flatpak/publish.sh DIR     DIR holds APP-VERSION-ARCH.flatpak files
# For each app: release flatpak-APP-VERSION of this repository (created when missing) with the bundle and a
# SHA256SUMS; with APP_TOKEN also the app's own release vVERSION (bundle + APP-VERSION-flatpak.sha256). A version
# whose release already has its bundle is skipped.
set -eu
DIR="${1:?usage: publish.sh DIR}"
ROOTDIR="$(cd "$(dirname "$0")/.." && pwd)"
REPO="${GITHUB_REPOSITORY:?}"
for app in axross-amp axross-markdown axross axross-notepad axross-printer; do
    . "$ROOTDIR/$app/pkg/app.env"
    set -- "$DIR/$app-$VERSION"-*.flatpak
    [ -f "$1" ] || { echo "publish: no bundle of $app $VERSION"; continue; }
    tag="flatpak-$app-$VERSION"
    # A bundle once published is never replaced (a rebuild is not bit-identical; its sha256 would change under the
    # users who checked it): a version that already has its release with a bundle is skipped.
    if gh release view "$tag" -R "$REPO" --json assets -q '.assets[].name' 2>/dev/null | grep -q '\.flatpak$'; then
        echo "publish: $tag already has its bundle, left as it is"; continue
    fi
    sums="$DIR/$tag.SHA256SUMS"
    (cd "$DIR" && sha256sum "$app-$VERSION"-*.flatpak) > "$sums"
    cat "$sums"
    if ! gh release view "$tag" -R "$REPO" >/dev/null 2>&1; then
        sed -e "s/@APP@/$app/g" -e "s/@VERSION@/$VERSION/g" -e "s/@APP_ID@/$APP_ID/g" "$ROOTDIR/flatpak/release-notes.md.in" > "$DIR/notes.md"
        gh release create "$tag" -R "$REPO" --target "$GITHUB_SHA" --title "$app $VERSION (Flatpak bundle)" --notes-file "$DIR/notes.md" --latest=false
    fi
    cp "$sums" "$DIR/SHA256SUMS"
    gh release upload "$tag" -R "$REPO" --clobber "$@" "$DIR/SHA256SUMS"
    if [ -n "${APP_TOKEN:-}" ]; then
        cp "$sums" "$DIR/$app-$VERSION-flatpak.sha256"
        GH_TOKEN="$APP_TOKEN" gh release upload "v$VERSION" -R "c0decave/$app" --clobber "$@" "$DIR/$app-$VERSION-flatpak.sha256"
    fi
done
