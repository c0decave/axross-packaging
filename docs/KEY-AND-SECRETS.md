# Signing key, secrets and repository settings

One OpenPGP key signs both repositories (APT `InRelease`/`Release.gpg`, RPM packages and `repomd.xml`).

| Item | Value |
|---|---|
| Key | Ed25519, no passphrase, created outside CI |
| Fingerprint | `A09CD52EB0341CCFD623D3145758B110388C9B57` (hard-coded as `APT_KEY_FPR` in `.github/workflows/packages.yml`: the publish jobs refuse any other key) |
| Secret | `APT_SIGNING_KEY` in the **environment `packaging`** of this repository: the ASCII-armoured private key block (the whole text of the exported file) |
| Variables | none |
| Pages | Settings > Pages > Source: **GitHub Actions** (already set); the deploy job runs in the environment `github-pages` |
| Who sees the secret | only the jobs `publish` and `publish-rpm` (environment `packaging`), on pushes to `main` and manual runs, never on pull requests |

The workflow never prints the key; it imports it into a temporary `GNUPGHOME`, checks the fingerprint, signs, and deletes it.
Users receive the **public** key as `axross-archive-keyring.gpg` (binary, for `signed-by=`) and `axross-archive-keyring.asc`
(armoured, for dnf), both exported by CI from the imported secret key.

## Commands

Check the fingerprint of the key a user installed:

```sh
gpg --show-keys --with-fingerprint /usr/share/keyrings/axross-archive-keyring.gpg
```

Check a published repository by hand:

```sh
curl -fsSL https://c0decave.github.io/axross-packaging/apt/dists/bookworm/InRelease | gpg --verify
```

Rotate the key (a new key means every user must replace the keyring file; announce it, and publish the new keyring under the
old one's signature first if you can). With GnuPG on the maintainer machine:

```sh
export GNUPGHOME="$(mktemp -d)"
gpg --batch --passphrase '' --quick-generate-key 'axross packages <c0decave@users.noreply.github.com>' ed25519 sign never
gpg --list-keys --with-colons | awk -F: '/^fpr:/ {print $10; exit}'      # the new fingerprint: put it in APT_KEY_FPR
gpg --armor --export-secret-keys <FINGERPRINT>                            # paste as the secret APT_SIGNING_KEY
gpg --armor --export <FINGERPRINT> > public.asc                           # keep a copy
```

Then change `APT_KEY_FPR` in `.github/workflows/packages.yml` (a workflow change: needs the Approvals click) and the fingerprint
in `README.md` and `apt/index.html.in`.

## First run

The first run on `main` is also the first test of: the key (is it usable for signing by reprepro/gpgv, by rpmsign), Pages, and
the `verify-published` jobs that add the live repository in fresh containers exactly as the README says. If `publish` fails at
"Import the signing key", the secret is missing in the environment `packaging` or is not the expected key.
