#!/bin/bash
# Assemble the signed RPM repository (run in a fedora container with rpm-sign, createrepo_c, gnupg2).
#
#   rpm/make-repo.sh RPM_DIR SITE_DIR
#
# RPM_DIR holds one subdirectory per Fedora release (fc44/, fc45/, ...) with the built .rpm files.
# SITE_DIR/rpm/fedora/NN/x86_64 receives the signed packages and the signed repodata.
# The private key must already be in $GNUPGHOME (no passphrase); APT_KEY_FPR is its full fingerprint
# (the same key as the APT repository's: one signing key for the whole site).
set -euo pipefail
RPMS="${1:?usage: make-repo.sh RPM_DIR SITE_DIR}"
SITE="${2:?usage: make-repo.sh RPM_DIR SITE_DIR}"
: "${APT_KEY_FPR:?set APT_KEY_FPR to the full fingerprint of the signing key}"

gpg --batch --armor --export "$APT_KEY_FPR" > "$SITE/axross-archive-keyring.asc"
verify_db="$(mktemp -d)"
rpm --dbpath "$verify_db" --import "$SITE/axross-archive-keyring.asc"

for dir in "$RPMS"/fc*; do
    [ -d "$dir" ] || continue
    rel="${dir##*/fc}"
    dest="$SITE/rpm/fedora/$rel/x86_64"
    mkdir -p "$dest"
    cp "$dir"/*.rpm "$dest/"
    rpmsign --addsign --define "_gpg_name $APT_KEY_FPR" "$dest"/*.rpm
    # a client checks this: the package signature against the public key only
    rpm --dbpath "$verify_db" -K "$dest"/*.rpm
    createrepo_c --quiet "$dest"
    gpg --batch --yes --armor --detach-sign -u "$APT_KEY_FPR" -o "$dest/repodata/repomd.xml.asc" "$dest/repodata/repomd.xml"
    gpg --batch --verify "$dest/repodata/repomd.xml.asc" "$dest/repodata/repomd.xml"
    echo "make-repo: Fedora $rel signed ($(ls "$dest"/*.rpm | wc -l) packages)"
done
rm -rf "$verify_db"
