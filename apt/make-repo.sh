#!/bin/bash
# Assemble the signed APT repository from built .deb files.
#
#   apt/make-repo.sh DEB_DIR SITE_DIR
#
# DEB_DIR  holds the .deb files of all suites and architectures (the suite is read from the version suffix
#          ~deb12, ~deb13, ~ubuntu22.04, ~ubuntu24.04, ~ubuntu26.04; the architecture from the package)
# SITE_DIR receives apt/dists, apt/pool, axross-archive-keyring.gpg and .asc
#
# Needs: reprepro, gnupg, dpkg-dev. The private key must already be in the GnuPG home ($GNUPGHOME), no passphrase;
# APT_KEY_FPR is its full fingerprint. Stateless: the repository is rebuilt from the .debs of the current versions.
set -euo pipefail

DEBS="${1:?usage: make-repo.sh DEB_DIR SITE_DIR}"
SITE="${2:?usage: make-repo.sh DEB_DIR SITE_DIR}"
: "${APT_KEY_FPR:?set APT_KEY_FPR to the full fingerprint of the signing key}"

repo="$SITE/apt"
mkdir -p "$repo/conf"
rm -rf "$repo/db" "$repo/dists" "$repo/pool"

suite_of() {   # suite from the Debian version of a package file
    case "$(dpkg-deb -f "$1" Version)" in
        *~deb12)        echo bookworm;;
        *~deb13)        echo trixie;;
        *~ubuntu22.04)  echo jammy;;
        *~ubuntu24.04)  echo noble;;
        *~ubuntu26.04)  echo resolute;;
        *) echo "make-repo: $1 has no suite suffix in its version" >&2; return 1;;
    esac
}

: > "$repo/conf/distributions"
while read -r codename description; do
    cat >> "$repo/conf/distributions" <<EOT
Origin: axross
Label: axross
Codename: $codename
Suite: $codename
Architectures: amd64 arm64
Components: main
Description: $description
SignWith: $APT_KEY_FPR

EOT
done <<'EOT'
bookworm axross apps for Debian 12 (bookworm)
trixie axross apps for Debian 13 (trixie)
jammy axross apps for Ubuntu 22.04 LTS (jammy; axross-amp only: axross and axross-markdown need Python 3.11)
noble axross apps for Ubuntu 24.04 LTS (noble)
resolute axross apps for Ubuntu 26.04 LTS (resolute)
EOT

count=0
for deb in "$DEBS"/*.deb; do
    [ -f "$deb" ] || { echo "make-repo: no .deb files in $DEBS" >&2; exit 1; }
    suite="$(suite_of "$deb")"
    echo "make-repo: $(basename "$deb") -> $suite"
    reprepro -b "$repo" --ignore=wrongdistribution includedeb "$suite" "$deb"
    count=$((count + 1))
done
echo "make-repo: $count packages"
reprepro -b "$repo" export
for suite in bookworm trixie jammy noble resolute; do reprepro -b "$repo" list "$suite"; done
rm -rf "$repo/db" "$repo/conf" "$repo/lists" 2>/dev/null || true

# the keyring users put in /usr/share/keyrings (binary) and the armoured copy
gpg --batch --export "$APT_KEY_FPR" > "$SITE/axross-archive-keyring.gpg"
gpg --batch --armor --export "$APT_KEY_FPR" > "$SITE/axross-archive-keyring.asc"
[ -s "$SITE/axross-archive-keyring.gpg" ] || { echo "make-repo: the key export is empty" >&2; exit 1; }

# verify what a client will verify, with a keyring that holds only the public key
verify_home="$(mktemp -d)"
trap 'rm -rf "$verify_home"' EXIT
for suite in bookworm trixie jammy noble resolute; do
    gpgv --keyring "$SITE/axross-archive-keyring.gpg" "$repo/dists/$suite/InRelease" >/dev/null 2>"$verify_home/err" \
        || { cat "$verify_home/err" >&2; echo "make-repo: InRelease of $suite does not verify with the exported keyring" >&2; exit 1; }
    gpgv --keyring "$SITE/axross-archive-keyring.gpg" "$repo/dists/$suite/Release.gpg" "$repo/dists/$suite/Release" >/dev/null 2>&1 \
        || { echo "make-repo: Release.gpg of $suite does not verify" >&2; exit 1; }
    echo "make-repo: $suite signed and verified"
done
