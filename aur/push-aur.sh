#!/bin/bash
# Publish the ten AUR packages. NOT RUN YET: the AUR account must exist and its profile must hold the public key
# (the public key of AUR_SSH_KEY  ->  https://aur.archlinux.org/account  ->  "SSH Public Key").
#
#   aur/push-aur.sh [--dry-run] [PACKAGE...]      default: all ten
#
# For each package this clones ssh://aur@aur.archlinux.org/<pkg>.git (the first push creates it; the clone of a
# package that does not exist yet warns about an empty repository, that is expected), copies PKGBUILD, .SRCINFO,
# LICENSE and the local sources, commits as c0decave and pushes to master (the AUR accepts only master).
set -euo pipefail
cd "$(dirname "$0")/.."
KEY="${AUR_SSH_KEY:?set AUR_SSH_KEY to the AUR private key file (its public half is in the AUR profile)}"
DRY=0
if [ "${1:-}" = "--dry-run" ]; then DRY=1; shift; fi
declare -A DIR=(
  [axross]=axross/aur/axross [axross-bin]=axross/aur/axross-bin
  [axross-markdown]=axross-markdown/aur/axross-markdown [axross-markdown-bin]=axross-markdown/aur/axross-markdown-bin
  [axross-amp]=axross-amp/aur/axross-amp [axross-amp-bin]=axross-amp/aur/axross-amp-bin
  [axross-notepad]=axross-notepad/aur/axross-notepad [axross-notepad-bin]=axross-notepad/aur/axross-notepad-bin
  [axross-printer]=axross-printer/aur/axross-printer [axross-printer-bin]=axross-printer/aur/axross-printer-bin)
PKGS=("$@"); [ ${#PKGS[@]} -gt 0 ] || PKGS=(axross axross-bin axross-markdown axross-markdown-bin axross-amp axross-amp-bin
                                    axross-notepad axross-notepad-bin axross-printer axross-printer-bin)

python3 tools/aur-sync.py --check || { echo "the AUR directories are out of date: run tools/aur-sync.py and commit" >&2; exit 1; }
work="$(mktemp -d)"
# The host key must be the one https://aur.archlinux.org/ publishes (Ed25519 SHA256:RFzBCUItH9LZS0cKB5UE6ceAYhBD5C8GeOBip8Z11+4).
ssh-keyscan -t ed25519 aur.archlinux.org > "$work/known_hosts" 2>/dev/null
fp="$(ssh-keygen -lf "$work/known_hosts" | awk '{print $2}')"
[ "$fp" = "SHA256:RFzBCUItH9LZS0cKB5UE6ceAYhBD5C8GeOBip8Z11+4" ] || { echo "unexpected host key of aur.archlinux.org: $fp" >&2; exit 1; }
export GIT_SSH_COMMAND="ssh -i $KEY -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=$work/known_hosts"
for pkg in "${PKGS[@]}"; do
    src="${DIR[$pkg]:?unknown package $pkg}"
    echo "== $pkg"
    git -c init.defaultBranch=master clone "ssh://aur@aur.archlinux.org/$pkg.git" "$work/$pkg"
    cp "$src"/PKGBUILD "$src"/.SRCINFO "$src"/LICENSE "$work/$pkg/"
    for f in "$src"/*.desktop "$src"/*.metainfo.xml "$src"/*.svg; do [ -f "$f" ] && cp "$f" "$work/$pkg/"; done
    (
        cd "$work/$pkg"
        git config user.name c0decave
        git config user.email c0decave@users.noreply.github.com
        git add -A
        if git diff --cached --quiet; then echo "nothing to commit"; exit 0; fi
        ver="$(sed -n 's/^\tpkgver = //p' .SRCINFO)-$(sed -n 's/^\tpkgrel = //p' .SRCINFO)"
        git commit -q -m "Initial import: $pkg $ver"
        if [ "$DRY" = 1 ]; then git show --stat HEAD; else git push origin HEAD:master; fi
    )
done
echo "done; work directory: $work"
