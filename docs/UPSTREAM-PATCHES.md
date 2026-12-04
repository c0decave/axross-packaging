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
| `axross-0001-distribution-packaging.patch` (retired) | - | landed: in axross 0.15.186 (the security floors for pip, the start warning for a library below its floor, the `/etc/axross/no-update-check` marker, `core/distro_packages.py`, `packaging/linux/` metadata, `tools/distro-test.sh`); removed from this directory, see git history | 0.15.186 |
| `axross-0002-distro-native-fixes.patch` (retired) | - | landed: in axross 0.15.186 (tests as an unprivileged user, and the product and test fixes for what the distro-native run 46601466193 found); removed from this directory, see git history | 0.15.186 |
| `axross-0003-distro-floors.patch` | `c0decave/axross` 0.15.186 or later (main; checked against v0.15.187) | **The distribution builds' floors - distro-native only, never lands upstream.** The maintainer's decision for 0.15.186 (final review, finding A1): the PyPI / wheel metadata keeps the security floors (Pillow 13.0.0, pypdf 6.21.4, urllib3 2.8.0, cryptography 50.0.0, paramiko 5.0, Pygments 2.20.0, requests 2.33.0, dulwich 1.2.9, pymongo 4.18.3, dnspython 2.9.2; setuptools 84.1.0, wheel 0.46.2), whose lowering in 7df2d786 had made about 150 fixed advisories installable for pip users again. The distributions backport security fixes into the versions they ship (Debian's `python3-pil 11.1.0-5+deb13u3` is not Pillow 11.1.0), so for their packages this patch lowers the floors of `pyproject.toml` and `core/features.py` to what Debian 13 and Fedora 44/45 ship (paramiko 3.5, Pillow 11.1, cryptography 43, Pygments 2.18, pypdf 5.0, urllib3 2.3, requests 2.32.3, dulwich 0.22.7, pymongo 4.10, dnspython 2.7; setuptools 78.1.1, wheel 0.45) and adapts `tests/test_dep_floors.py` / `tests/test_pypi_packaging.py` (declared floors at most the advisory ones and at least what the distributions meet). `tools/distro_check.py requirements` needs it. | never: a package built for Debian or Fedora applies it in its own build |
| `axross-0004-distro-native-fixes-2.patch` (retired) | - | landed: in axross 0.15.187 (what distro-native runs 47069218656, 47080323813 and 47085849916 found in 0.15.186: the axross-markdown lock the public repository never had, the setlocale warning that made a Telnet/SCP refusal "not there", and the test fixes); removed from this directory, see git history | 0.15.187 |
| `axross-0005-markdown-cursor-release.patch` | `c0decave/axross` 0.15.187 (main; applies after 0003) | the Markdown viewer's crash that distro-native run 47294641885 found on Debian 13 (PyQt6 6.8.1): after a jump within a page, a link and Back, a cursor of the page was freed while Qt emptied the page (`QTextDocument::clear()` puts its cursors aside) - heap corruption, SIGSEGV/abort in `setMarkdown` or `endEditBlock`. `ui/markdown_view.py` lets go of a cursor a turn later (`_let_go_later`), drops the place held with its page, closes every edit block in a `finally`; `ui/markdown_viewer.py` sets no Find marks while the page is replaced and drops a stale link look-up; edit blocks of four editors closed in a `finally`; `tests/test_markdown_view_cursor_release.py` (in `tools/distro-tests.txt`) | 0.15.188 |
| `axross-markdown-0001-distribution-packaging.patch` | `c0decave/axross-markdown` | the same for the markdown program: PyQt6 without a cap, the marker in the exported copy of `markdown_update.py` (the real source is axross's `core/markdown_update.py`: export again instead of patching the copy once axross has it), `packaging/linux/` metadata | first release after 0.17.5 |
| `axross-amp-0001-distribution-packaging.patch` | `c0decave/axross-amp` | new `Kind::Packaged` in `src/update.rs`, detected when `/etc/axross-amp/no-update-check` exists: the update check and in-place replacement are off, the "why not" text says to use the package manager; `packaging/linux/` metadata | first release after 0.17.1 |

Order for the packages: axross patch (covers the markdown export too) -> axross release -> bump `axross/pkg/app.env`.

0001 and 0002 landed in axross 0.15.186 (released 2026-12-03) and are retired: against the v0.15.186 tree they neither applied nor reverse-applied any more (main had moved on past them). 0003 stays: it applies to v0.15.186 (`git apply --check` against the tag's tree) and is applied by `distro-native` and by any distribution build. 0004 landed in axross 0.15.187 (released 2026-12-04) and is retired: it reverse-applies cleanly to the v0.15.187 tree. 0003 applies to v0.15.187 as well. 0005 (2026-12-04) applies to public main (v0.15.187) after 0003; retire it once 0.15.188 is released and it reverse-applies.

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
- The pyproject floors (paramiko, Pillow, cryptography, PyQt6) were the reason the packages bundle their dependencies. With patch 0003
  (on axross 0.15.186 or later) they are the oldest tested versions, so the system's libraries can be used (`distro-native` proves it); a package for the
  distributions' archives must apply 0003 in its build; what stays missing in
  Debian 13 and Fedora 44/45 (smbprotocol on Debian, manuf, ipwhois, bumble, sift-summarizer, vodozemac, backports.zstd on Python
  3.13, the voice packages ...) is optional in axross and named in its messages.
