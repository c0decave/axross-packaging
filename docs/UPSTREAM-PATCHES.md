# Upstream patches: what must land first

The packages work **today** without them (the `/usr/bin` wrapper sets the environment variable that switches the update check
off), but the intended mechanism is the marker file `/etc/<app>/no-update-check`, which the packages install as a config file.
A release honours it only once the patch is in. The apps' repositories are read-only for the packager: apply the patches there.

| Patch | Applies to | What it does | Lands in |
|---|---|---|---|
| `axross-0001-distribution-packaging.patch` | `c0decave/axross` (private tree: `core/self_update.py`, `core/markdown_update.py`, `MANIFEST.in`, `tests/test_self_update.py`, `packaging/linux/`) | start check off when `/etc/axross/no-update-check` exists (`start_check_allowed`; "Check Now" still works); the same for the markdown export (`core/markdown_update.py`, marker `/etc/axross-markdown/no-update-check`); `packaging/linux/` with desktop file, AppStream metainfo and icon, included in the sdist; one new test | first release after 0.15.185 |
| `axross-markdown-0001-distribution-packaging.patch` | `c0decave/axross-markdown` | the exported copy of `markdown_update.py` carries the same marker check (the real source is axross's `core/markdown_update.py`: export again instead of patching the copy once axross has it); `packaging/linux/` metadata | first release after 0.17.5 |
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
- The pyproject floors (paramiko, Pillow, cryptography, PyQt6) are the reason the packages bundle their dependencies; a statement of
  the oldest tested versions would let distribution packages use system libraries later.
