# New upstream release -> new packages

1. **Facts:** edit `<app>/pkg/app.env`: `VERSION`, `SOURCE_URL`, `SOURCE_SHA256` (the Rust tools: also `BINARY_DIR`), reset `PKG_REVISION=1`.
   The sha256 of a release asset is on the GitHub release page (`gh api repos/c0decave/<app>/releases/latest`).
2. **Locks (axross, axross-markdown):**
   - axross: `python3 tools/derive-lock.py <upstream build/requirements-bundle.txt at the tag> axross/pkg/roots.txt > axross/pkg/requirements.lock`
     then put back the two comment lines at the top, and the setuptools block into `build-requirements.lock` (roots file with the single line `setuptools`).
   - markdown: copy upstream's `requirements.lock.txt` without the setuptools block.
   - `tools/check-locks.sh` verifies both and that every pin has a wheel for Python 3.11 to 3.14 (needs network and the Python package `packaging`);
     for Python 3.11 (Debian 12) pins that need 3.12 are replaced by `requirements-py311-overrides.lock`: regenerate its entries with
     `tools/pypi-pin.py NAME VERSION` when the check says a pin lost its 3.11 wheel.
3. **Metadata:** update the `<release>` entries and screenshot tags in `<app>/metadata/*.metainfo.xml` (single source), then
   `python3 tools/aur-sync.py` (copies metadata to the AUR directories, rewrites sha256sums and `.SRCINFO`; bump `pkgver` in the PKGBUILDs first).
4. **Flathub facts:** `python3 tools/flathub-facts.py` regenerates the dependency tables.
5. Commit and push to `main`. `packages.yml` builds all suites, lints, install-tests in fresh containers, signs and publishes; on
   failure nothing is published (the previous Pages site stays).

Packaging-only change (same upstream version): raise `PKG_REVISION` (deb `0.15.191-2~deb12`, rpm release 2).
Debian version scheme: `<upstream>-<revision>~deb12 | ~deb13 | ~ubuntu24.04`, so an upgrade from one release to the next gets the newer build.
The repository keeps only the current version of each package (it is rebuilt from the sources in git on every publish).
