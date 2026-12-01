# Upstream patches: what must land first

The workflow `distro-native` (`.github/workflows/distro-native.yml`) applies the axross and axross-markdown patches to the
public `main` of both repositories (a patch that `main` already has is skipped) and installs the result into Debian 13 and
Fedora 44/45 containers with only the distribution's Python packages: it is what shows that the floors, the marker and the
metadata work before a release has them.

The packages work **today** without them (the `/usr/bin` wrapper sets the environment variable that switches the update check
off), but the intended mechanism is the marker file `/etc/<app>/no-update-check`, which the packages install as a config file.
A release honours it only once the patch is in. The apps' repositories are read-only for the packager: apply the patches there.

| Patch | Applies to | What it does | Lands in |
|---|---|---|---|
| `axross-0001-distribution-packaging.patch` | `c0decave/axross` (private tree) | **Distribution packages without bundled venvs:** `pyproject.toml` declares the oldest tested releases (paramiko 3.5, Pillow 11.1, cryptography 43, Pygments 2.18, PyQt6 without a cap, `setuptools>=78.1.1`) that Debian 13 and Fedora 44/45 ship; `core/dep_floors.py` keeps the former floors as advisory floors for pip installs (named in the log, never for the distribution's own libraries); the start check is off when `/etc/axross/no-update-check` exists (`core/self_update.py`; the same in `core/markdown_update.py` for the markdown export, `/etc/axross-markdown/no-update-check`; "Check Now" still works and says the package manager updates it); a missing optional library is named with the distribution's package (`core/distro_packages.py`); `packaging/linux/` has the desktop file, AppStream metainfo and icon (included in the sdist); `core/arcade` was missing from the wheel; `tools/distro-test.sh` is the test of all this | first release after 0.15.185 |
| `axross-0002-distro-native-fixes.patch` | `c0decave/axross` (private tree, branch `distro-native-fixes`), on top of 0001 | **What the distro-native jobs found** (run 46601466193, 12-18 failures per job): `tools/distro-test.sh` runs the tests as an unprivileged user (`--test-user`, default `axross-test`; as root a mode-000 folder is readable and rsyncd serves as nobody); product fixes: ZIP names in DOS code pages with chardet 6 (Fedora), PDF cleaning with pypdf 5.0-6.6 (Debian 13), a PDF named like a picture without Qt's pdf image plugin (Debian), SCP's SHA-1 host key signature with paramiko 3.5 (refused by Fedora's crypto policy); test fixes for impacket 0.12, a telnet test's sleep counter, NTLM without pyspnego, a stale rsync root test | first release after 0.15.185 |
| `axross-markdown-0001-distribution-packaging.patch` | `c0decave/axross-markdown` | the same for the markdown program: PyQt6 without a cap, the marker in the exported copy of `markdown_update.py` (the real source is axross's `core/markdown_update.py`: export again instead of patching the copy once axross has it), `packaging/linux/` metadata | first release after 0.17.5 |
| `axross-amp-0001-distribution-packaging.patch` | `c0decave/axross-amp` | new `Kind::Packaged` in `src/update.rs`, detected when `/etc/axross-amp/no-update-check` exists: the update check and in-place replacement are off, the "why not" text says to use the package manager; `packaging/linux/` metadata | first release after 0.17.1 |

Order for the packages: axross patch (covers the markdown export too) -> axross release -> bump `axross/pkg/app.env`.

Caveats

- The axross and markdown hunks were checked (they apply to the 0.15.185 sdist and the 0.17.5 sdist; the new marker functions
  behave as intended when run against the patched source). The **Rust patch has not been compiled** (no cargo where it was
  written): it is small and follows the existing `Kind` variants (`Kind::Cargo`, `Kind::Source`); run `cargo test` before the release.
- The metainfo and desktop files in the patches are AI-generated: say so when you submit to Flathub (see `flathub/USER-GUIDE.md`).
- After the releases exist, the wrapper environment variable can stay (harmless); the marker is then the documented switch.

Changes that would help packaging and are **not** in the patches (decisions for upstream)

- amp and axross keep their state in `~/.config/axross` without looking at `XDG_CONFIG_HOME` (axross-markdown does); needed for a
  Flatpak without `--filesystem=home`.
- amp's MPRIS name is `org.mpris.MediaPlayer2.axross_amp`; Flatpak grants only `org.mpris.MediaPlayer2.<FLATPAK_ID>` automatically.
- amp sets the Wayland `app_id` to `axross-amp`, not to the desktop file's ID.
- The pyproject floors (paramiko, Pillow, cryptography, PyQt6) were the reason the packages bundle their dependencies. With patch 0001
  they are the oldest tested versions, so the system's libraries can be used (`distro-native` proves it); what stays missing in
  Debian 13 and Fedora 44/45 (smbprotocol on Debian, manuf, ipwhois, bumble, sift-summarizer, vodozemac, backports.zstd on Python
  3.13, the voice packages ...) is optional in axross and named in its messages.
