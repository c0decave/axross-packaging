# axross-packaging

Linux packages for the axross apps: **axross** (file manager), **axross-markdown** (Markdown viewer), **axross-amp**
(music player), **axross-notepad** (text editor) and **axross-printer** (direct printing; not yet tested on a real
printer). This repository builds them in CI and publishes signed package repositories on GitHub Pages.

## Install (users)

| Suite | Release (and derivatives) | amd64 | arm64 |
|---|---|---|---|
| `bookworm` | Debian 12, LMDE 6 | axross, axross-markdown, axross-amp, axross-notepad, axross-printer | – |
| `trixie` | Debian 13, LMDE 7 | axross, axross-markdown, axross-amp, axross-notepad, axross-printer | axross, axross-markdown |
| `jammy` | Ubuntu 22.04 LTS, Mint 21, Pop!_OS 22.04, Zorin 17 | axross-amp, axross-notepad, axross-printer | – |
| `noble` | Ubuntu 24.04 LTS, Mint 22, Pop!_OS 24.04, elementary 8, Zorin 18 | axross, axross-markdown, axross-amp, axross-notepad, axross-printer | axross, axross-markdown |
| `resolute` | Ubuntu 26.04 LTS | axross, axross-markdown, axross-amp, axross-notepad, axross-printer | axross, axross-markdown |

Why the gaps: axross and axross-markdown need Python >= 3.11 (Ubuntu 22.04 has 3.10); their arm64 builds need PyQt6's
aarch64 wheel, which needs glibc >= 2.39 (Debian 12 has 2.36); the Rust tools (amp, notepad, printer) have no released Linux arm64 binary. Ubuntu
25.10 reached its end of life in July 2026 and gets no suite.


```sh
sudo install -d -m 0755 /usr/share/keyrings
curl -fsSL https://c0decave.github.io/axross-packaging/axross-archive-keyring.gpg \
  | sudo tee /usr/share/keyrings/axross-archive-keyring.gpg >/dev/null
echo "deb [signed-by=/usr/share/keyrings/axross-archive-keyring.gpg] https://c0decave.github.io/axross-packaging/apt $(. /etc/os-release; echo ${UBUNTU_CODENAME:-${DEBIAN_CODENAME:-$VERSION_CODENAME}}) main" \
  | sudo tee /etc/apt/sources.list.d/axross.list
sudo apt update
sudo apt install axross axross-markdown axross-amp axross-notepad axross-printer      # any of them your suite has (table above)
```

The one line that matters is the `deb [signed-by=...]` line: it trusts the key **only for this repository**. The same
as a DEB822 file, `/etc/apt/sources.list.d/axross.sources`:

```
Types: deb
URIs: https://c0decave.github.io/axross-packaging/apt
Suites: bookworm
Components: main
Signed-By: /usr/share/keyrings/axross-archive-keyring.gpg
```

(use `trixie`, `jammy`, `noble` or `resolute` as the suite on those systems; on Mint and other Ubuntu derivatives
the Ubuntu suite, which `UBUNTU_CODENAME` in `/etc/os-release` names). The signing key's fingerprint is
`A09C D52E B034 1CCF D623  D314 5758 B110 388C 9B57`; check it with
`gpg --show-keys /usr/share/keyrings/axross-archive-keyring.gpg`.

Fedora (44 and 45):

```sh
sudo curl -fsSL -o /etc/yum.repos.d/axross.repo https://c0decave.github.io/axross-packaging/rpm/axross.repo
sudo dnf install axross axross-markdown axross-amp axross-notepad axross-printer
```

Arch Linux: the ten PKGBUILDs are in `*/aur/` (to be published on the AUR; until then `makepkg -si` in the directory).
Flatpak: single-file bundles on the releases of this repository, see [`flatpak/README.md`](flatpak/README.md) (not on Flathub;
for a hand-written Flathub submission see `flathub/USER-GUIDE.md`).

If the repository is renamed, replace `axross-packaging` in the URLs above (GitHub Pages path = repository name).

### What the packages are

- **axross, axross-markdown:** the upstream release (sdist, sha256-pinned) installed into a private Python environment
  under `/usr/lib/<app>/venv` with every dependency from a **hash-pinned lock file** (`pip --require-hashes`, wheels only,
  except three pure-Python packages PyPI has no wheel for). The distributions' own Python packages are older than the
  floors the apps require (paramiko >= 5, Pillow >= 13, cryptography >= 50, PyQt6 < 6.12), so they are not used. The
  system `python3` is used (Debian 12: 3.11, Ubuntu 24.04: 3.12, Debian 13: 3.13, Ubuntu 26.04 and Fedora: 3.14). Debian 12 has Python 3.11:
  numpy and puremagic are the newest versions that still support it (`axross/pkg/requirements-py311-overrides.lock`).
- **axross-amp, axross-notepad, axross-printer:** the signed upstream release binary (Rust, crates linked in), sha256-pinned.
- No package checks GitHub for new releases: `/etc/<app>/no-update-check` (a config file) and the `/usr/bin` command switch
  it off. Updates come from the package manager. See `docs/UPSTREAM-PATCHES.md` for what upstream must still release.

## Layout

| Path | Purpose |
|---|---|
| `<app>/pkg/` | facts (`app.env`), lock files, description and man pages of a package, shared by deb and rpm |
| `<app>/metadata/` | desktop file, AppStream metainfo, icons: the one copy; `tools/aur-sync.py` spreads it to the AUR directories |
| `<app>/aur/<pkg>/` | PKGBUILD, `.SRCINFO`, sources: the ten Arch packages |
| `common/` | `stage.sh` (what goes into a package), `build-venv.sh` (the private environment), `test-install.sh`, `check-libs.sh` |
| `deb/` | `build-deb.sh`, `lintian-check.sh`, `lintian-allowed.txt` |
| `rpm/` | `build-rpm.sh`, spec template, repository assembly and signing |
| `apt/` | repository assembly (reprepro) and signing, landing page |
| `tools/` | lock derivation and checks, AUR sync, Flathub fact tables |
| `upstream-patches/` | patches for the three app repositories (update marker, metainfo): see `docs/UPSTREAM-PATCHES.md` |
| `flatpak/` | own-channel Flatpak bundles (manifests, build/test/publish scripts), see `flatpak/README.md` |
| `flathub/` | the German guide for submitting to Flathub yourself, fact tables, reference drafts (do not submit) |
| `aur/` | the AUR push script (not run yet) and the 0BSD licence for the packaging |
| `.github/workflows/` | `packages.yml` (build, lint, install test, sign, publish), `validate-packaging.yml`, `distro-native.yml` (axross and axross-markdown against the distributions' own Python libraries) |
| `attic/` | superseded drafts (PPA-style debian/ directories, OBS, Snap, old specs) |

## Packages for the distributions themselves

The packages here carry a private environment (the PyPI lock files). Debian and Fedora refuse that for their own archives,
so `distro-native.yml` checks the other way: it installs axross and axross-markdown from source into Debian 13 and Fedora
44/45 containers with **only** the distribution's Python packages (`tools/distro-test.sh` of the axross repository), runs a part of
the test suite and a headless smoke test, and reports what a package for those archives would depend on. It needs the
upstream changes of `upstream-patches/` (update marker, metadata) and applies them to the current `main` of both
repositories first, together with the distribution builds' floors (`axross-0003-distro-floors.patch`: axross's PyPI metadata keeps
the security floors, the distributions backport security fixes into the older versions they ship). Run it with *Actions > distro-native > Run workflow*; it also runs weekly.

## Building locally

On a Debian 12/13 or Ubuntu 24.04/26.04 machine (`python3 python3-venv python3-pip curl dpkg-dev`):

```sh
deb/build-deb.sh axross local        # writes dist/axross_<version>-1~local_<arch>.deb
```

See `docs/RELEASING.md` for a new upstream release, `docs/KEY-AND-SECRETS.md` for the signing key and secrets.
