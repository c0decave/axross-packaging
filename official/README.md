# Official distribution packages

Packages for the distributions' own archives. They are built from the released source and use only
the distribution's own Python libraries: no bundled environment, unlike `deb/` and `rpm/`.

| Package | Debian (→ Ubuntu) | Fedora | openSUSE |
|---|---|---|---|
| **axross-markdown 0.17.5** | `debian/axross-markdown/` + `ITP.txt` (#1157532), `RFS.txt` | `fedora/axross-markdown/` + `review-request.txt` | `opensuse/axross-markdown/` |
| **axross 0.15.189** | `debian/axross/` + `ITP.txt`, `RFS.txt` | `fedora/axross/` + `review-request.txt` | `opensuse/axross/` |
| **python-smbprotocol 1.17.0** (axross's SMB library) | `debian/python-smbprotocol/` + `ITP.txt` (to the existing #1072561), `RFS.txt` | in Fedora already | in Tumbleweed already |

CI (`.github/workflows/official.yml`, logic in `ci/`) builds and lints every package in the
distribution's development branch:

- `debian:sid`: dpkg-buildpackage (with the tests), lintian --pedantic, desktop entry and AppStream
  checks, uscan, autopkgtest.
- `fedora:rawhide`: rpmbuild (with `%check`), rpmlint, install + smoke test; fedora-review in mock.
- `opensuse/tumbleweed`: rpmbuild (with `%check`), rpmlint, install + smoke test. Like OBS, CI sets
  `SOURCE_DATE_EPOCH` from the `.changes`.

The CI scripts replace the maintainer placeholder, if a file still has one, with a CI-only name.

## Order of submission

1. **nixpkgs**: the PR of the `axross-series` branch (axross and axross-markdown are in it).
2. **openSUSE**: OBS home project → devel project → Factory. axross-markdown and axross;
   smbprotocol is in Tumbleweed already.
3. **Fedora**: axross-markdown first (it brings the sponsor), then axross. smbprotocol is in Fedora.
4. **Debian**: axross-markdown (ITP #1157532), then python-smbprotocol, then axross. axross only
   suggests python3-smbprotocol, so its upload does not wait for it; SMB works once both are in.

## Lint status

From CI run 49261288626 (and the run after it for axross's autopkgtest). lintian runs with
`--pedantic -I -E --fail-on error,warning`; CI leaves out `initial-upload-closes-no-bugs` and
`wrong-bug-number-in-closes` until the ITP numbers replace `#NNNNNNN`.

- **axross-markdown**: unchanged; Debian, Fedora, openSUSE green; fedora-review 0 `[!]`, 0 `[?]`.
  autopkgtest: the whole suite, 2095 passed.
- **axross, Debian**: no error, warning or info tag. Left: P `package-uses-old-debhelper-compat-version 13`,
  P `redundant-rules-requires-root-no-field`, P `maintainer-manual-page` (upstream's page, shipped
  from 0.15.190), P `package-does-not-install-examples` (`examples/` is installed as a module: the
  scripting examples the program offers), X `debian-watch-does-not-check-openpgp-signature`
  (upstream signs `SHA256SUMS` with Ed25519), X `very-long-line-length-in-source-file` (docs).
  Two overrides with reasons (`debian/axross.lintian-overrides`). Build-time tests: about 700
  passed. autopkgtest: smoke passes; upstream-tests about 6,800 passed.
- **axross, Fedora**: rpmlint nothing; fedora-review 0 `[!]`, 0 `[?]`, 41 `[x]`. **openSUSE**: rpmlint
  nothing (`axross.rpmlintrc` filters the spelling of `mcp` and `rsync`).
- **python-smbprotocol, Debian**: P/X only (debhelper compat 13, Rules-Requires-Root, the watch file
  without a signature). Tests: 556 passed per Python version at build time and in autopkgtest
  (`autopkgtest-pkg-pybuild`); the integration tests skip without an SMB server.

## Before you submit (all trees)

- Maintainer: `Marco Lux <marco.lux101@gmail.com>` everywhere (`debian/control`, `debian/changelog`,
  `debian/copyright`, the Fedora `%changelog`, the openSUSE `.changes`, the ITPs). Copyright holder
  in `debian/copyright`: `2026 Marco Lux`, as upstream `NOTICE` states it.
- Disclose AI assistance. The drafts already contain the sentence. Commits get an
  `Assisted-by:` trailer.
- Build it once yourself (see each tree below), because you sign or submit what you built.
- Check the `[MAINTAINER: ...]` places in the drafts: your own use case, the bug numbers, the lint
  output of your own build.

## openSUSE

Accounts: an openSUSE account (idp-portal.suse.com) and `osc` (`zypper in osc`).
Your home project on build.opensuse.org is `home:USER`. Per package (`PKG` = `axross-markdown`, then
`axross`):

```sh
osc checkout home:USER && cd home:USER
osc mkpac PKG && cd PKG
cp …/official/opensuse/PKG/* .
osc service manualrun download_files    # or: curl -LO the Source0 URL of the spec
osc add *
osc build openSUSE_Tumbleweed x86_64        # local build, needs the repository set up in the project
osc commit -m "PKG VERSION"
```

1. Enable the `openSUSE_Tumbleweed` repository in the project's meta (`osc meta prj -e home:USER`) and
   let OBS build it.
2. Submit it to a devel project that fits. axross-markdown: `devel:languages:python` or
   `X11:Utilities`; axross: `X11:Utilities` or `filesystems`. Ask that project's maintainers first.
   Run `osc submitrequest home:USER/PKG DEVEL:PROJECT PKG -m "new package; packaging prepared with AI assistance (Claude Code), reviewed by me"`.
3. The devel project forwards it to `openSUSE:Factory`, where staging, the legal review and the review
   team look at it. Later changes go through `osc vc` (the `.changes`) and the same request chain.

## Fedora

Accounts: a FAS account (accounts.fedoraproject.org; sign the FPCA if it is still shown) and a
Red Hat Bugzilla account with the same address. Also make a COPR account (log in with FAS).

1. Build the SRPM. Put the spec, its `*.patch` and `*.1` files and the sdist into
   `~/rpmbuild/SOURCES`, then run (`PKG` = `axross-markdown`, then `axross`):

   ```sh
   spectool -g -C ~/rpmbuild/SOURCES PKG.spec
   rpmbuild -bs PKG.spec
   copr-cli create PKG --chroot fedora-rawhide-x86_64   # once
   copr-cli build PKG ~/rpmbuild/SRPMS/PKG-VERSION-1.*.src.rpm
   fedora-review -n PKG                                  # optional, in mock
   ```
2. File the review at bugzilla.redhat.com (Product **Fedora**, Component **Package Review**). Paste
   `review-request.txt`, fill in the SRPM URL (from the COPR build results), the COPR link, your FAS
   name and the rpmlint output, and set **Blocks: FE-NEEDSPONSOR** (only the first package needs it).
3. Find a sponsor. Review one or two other packages (informal reviews count) and ask on the
   packager-sponsors tracker or on devel@. The sponsor adds you to `packager`.
4. After approval: `fedpkg request-repo PKG BUGNUMBER`, then `fedpkg clone`, `fedpkg import`
   with the SRPM, `fedpkg build`, `fedpkg request-branch` for the stable releases, and Bodhi updates.

## Debian

Accounts: Debian SSO (salsa) and mentors.debian.net (upload with your OpenPGP key). Ask to join the
Debian Python Team (accept its policy on debian-python@, request salsa access): the ITPs say the
packages are meant to be maintained there.

1. The ITP:
   - axross-markdown: filed, #1157532.
   - python-smbprotocol: there is an ITP already, #1072561 (an RFP by Yegor Yefremov, retitled ITP by
     Alexandre Detiste in 2024, no owner; Yegor has `yegorich/python3-smbprotocol` on salsa from
     February 2024). Check https://tracker.debian.org/pkg/python-smbprotocol and the NEW queue
     first; then send `python-smbprotocol/ITP.txt`, which takes ownership and asks both. Its
     changelog already closes #1072561.
   - axross: `reportbug -B debian wnpp`, or mail `axross/ITP.txt` to `submit@bugs.debian.org`. Put the
     bug number into `debian/changelog` (`Closes: #NNNNNNN`) and `RFS.txt`.
2. Build in a clean sid chroot. Download the orig tarball first (`PKG` = the source package):

   ```sh
   cd PKG-VERSION                # the unpacked source + this debian/
   uscan --download-current-version
   sbuild -d unstable --source-only-changes
   lintian --pedantic -I ../PKG_VERSION-1_amd64.changes
   ```
   python-smbprotocol's orig tarball is the tag's tarball from GitHub (`debian/watch`), not the sdist:
   the sdist lacks `tests/conftest.py`.
3. Upload: `debsign -k YOURKEY ../PKG_VERSION-1_source.changes`, then
   `dput mentors ../PKG_VERSION-1_source.changes`. Set up `~/.dput.cf` as described on
   mentors.debian.net.
4. File the RFS: mentors shows a ready template, or mail `RFS.txt` to `submit@bugs.debian.org`.
   Mention it on debian-python@ (team route) or on #debian-mentors.
5. Answer the sponsor and push the packaging to salsa (`python-team/packages/PKG`, then add
   `Vcs-Git`/`Vcs-Browser`; for team maintenance, `Maintainer: Debian Python Team
   <team+python@tracker.debian.org>` and you in `Uploaders:`). After the sponsor uploads it, it waits
   in NEW (ftp-master), then enters unstable and testing. Ubuntu syncs it automatically.
6. When python3-smbprotocol is in unstable, move it in axross's `debian/control` from `Suggests` to
   `Recommends` (Fedora and openSUSE recommend it already).

## axross: how it is packaged

- **Private module directory.** axross's wheel installs the top-level packages `core`, `ui`, `models`,
  `security`, `examples`, `resources` and the module `main`. In `dist-packages`, `core` and
  `examples` are lintian's `python-module-has-overly-generic-name`, an ftp-master auto-reject tag,
  and the names could clash with other packages. All three trees install them into
  `/usr/share/axross` and replace the entry point with a launcher that puts that directory on
  `sys.path` (`debian/axross.launcher`; inline in the specs). The worker processes axross starts
  pass the directory on themselves. The RPM specs byte-compile it themselves and name the core
  libraries as `Requires` (the dependency generator does not see a private directory).
- **Update check off**: `/etc/axross/no-update-check` (a config file) for 0.15.189. From 0.15.190 the
  build switch `DISTRIBUTION_BUILD` replaces it (see the version bump below): 0.15.190's tests switch
  the build switch off for their run, but not the marker.
- **Third-party licences**: `THIRD_PARTY_LICENSES.md` is installed beside the modules (Debian links it
  into `/usr/share/doc/axross`): the Markdown viewer's Help > About reads it from there, and the wheel
  does not carry it.
- **Optional backends**: `Recommends`/`Suggests` where the distribution has the library. Not available,
  and switched off with a message: Debian sid: tftpy, manuf, ipwhois, fusepy (and smbprotocol until
  python3-smbprotocol is in); Fedora: py7zr, manuf, ipwhois, exchangelib; Tumbleweed: adb-shell,
  tftpy, manuf, exchangelib. Debian's `python3-azure-storage` brings `azure.storage.blob` and
  `.fileshare`, so Azure works there.
- **Tests**: at build time a functional, offline subset (28 files, about 700 tests, 1–2 minutes);
  Debian's autopkgtest `upstream-tests` runs upstream's list for distribution libraries
  (`tools/distro-tests.txt`) against the installed files, and `smoke` (also run by the RPM jobs)
  starts the window offscreen and checks the update check and the optional backends.
- **No patches.** The man page `axross.1` is upstream's from 0.15.190 (`debian/axross.1`, RPM
  `Source1`); the options are the same in 0.15.189.

### axross 0.15.190: the version bump

1. `ci/common.sh`: `VERSION` and `SDIST_SHA256` of `axross` (from the release's `SHA256SUMS`).
2. Debian: a new `debian/changelog` entry (or change the version of the unreleased one); remove
   `debian/axross.1` and put `packaging/linux/axross.1` into `debian/manpages`.
3. Fedora and openSUSE: `Version`, the `%changelog` / `.changes` entry; remove `Source1` and
   `axross.1`, install `packaging/linux/axross.1`.
4. The update check: drop `/etc/axross/no-update-check` (Debian: `debian/no-update-check` and its
   `debian/install` line; RPM: the `cat > ...no-update-check` lines and the `%dir`/`%config` lines)
   and switch the build: Debian a one-line patch of `core/build_config.py`
   (`DISTRIBUTION_BUILD = True`), RPM `sed -i 's/^DISTRIBUTION_BUILD = False$/DISTRIBUTION_BUILD = True/' core/build_config.py`
   in `%prep`. Remove the `debian_no_marker` plugin from `debian/tests/upstream-tests` (conftest.py
   resets the switch itself). The smoke test's check of `start_check_allowed` then reads "distribution
   package" from the build switch.
5. Tests in all three: `export AXROSS_TEST_OFFLINE=1` and `-m 'not network and not timing'`
   (0.15.190 refuses every connection that would leave the machine and skips the tests marked
   `network`). Keep the `--deselect` of `test_happy_the_bundle_records_its_flavor` until upstream
   skips it in an sdist.

## axross-markdown: workarounds that go away with the next upstream release

These come from upstream's `distro-ready` work. After that release, drop the items that release
covers, in all three trees:

- **3 patches** (Debian `debian/patches/`, RPM `Patch:` lines):
  - `no-upper-bound-on-pyqt6`: 0.17.5 declares `PyQt6<6.12`, while sid and rawhide have 6.12.
  - `distribution-package-keeps-update-checks-off`: the `/etc/axross-markdown/no-update-check`
    marker. If upstream switches to a build-time switch instead, set that switch and remove the
    `/etc` file.
  - `desktop-entry-and-appstream-metadata`: adds `packaging/linux/`.
- **Patch 0004** `release-the-image-reader-before-its-buffer` (RPM `Patch3`/the fourth `Patch:`)
  also goes away with the next axross-markdown release. `markdown_view.decode()` freed its `QBuffer`
  before its `QImageReader`. With Qt's image format plugins installed, the TIFF plugin then closed
  a deleted device, and every TIFF picture crashed the viewer (SIGSEGV seen on sid with Python 3.14
  and on rawhide with 3.15). Upstream fixed it on `main` (the reader owns its buffer and lets go of
  it first; a regression test decodes a TIFF). Keep the patch for 0.17.5.
- **Man pages** `axross-markdown.1` and `axross-mdcat.1`: kept in `debian/` and as RPM `Source1`/`Source2`
  until upstream ships them.
- **Icons**: renamed at install time from `packaging/icons/axross-logo-*.png`. Use upstream's
  installed names once it has them.
- **Test selection**: at build time, 12 functional test files run with `-m 'not timing'`. The
  whole suite takes 45 to 60 minutes per Python version on a CI runner. Debian's autopkgtest
  `upstream-tests` runs the whole suite, except for three groups that upstream should mark:
  - the `never_holds_up_the_window` tests of `test_markdown_reader_bugs2.py`, which measure elapsed
    time but are not marked `timing`;
  - `test_markdown_timing_marks.py::test_sad_the_blocking_job_runs_the_security_tests_and_makes_budgets_warnings`,
    which starts pytest itself and fails under `AXROSS_MARKDOWN_TEST_INSTALLED`;
  - `test_markdown_settings_bugs29.py::test_sad_the_scheduler_and_the_controller_do_nothing_for_a_file_in_doubt`,
    which expects the update checks to be on, while the installed `/etc/axross-markdown/no-update-check`
    turns them off. Upstream's tests should point `DISTRIBUTION_MARKER` at a missing file in
    `conftest.py`, not only in `test_markdown_update.py`.

  Upstream's `main` has all three now (the first marked `timing`, the second skipped when installed,
  the marker pointed at a missing file in `conftest.py`): drop the `-k` and both `--deselect` with the
  next release.

  When upstream adds the offline markers, use them (for example `-m 'not timing and not network'`).
