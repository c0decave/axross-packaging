# Official distribution packages

Packages for the distributions' own archives. They are built from the released sdist and use only
the distribution's own Python libraries: no bundled environment, unlike `deb/` and `rpm/`.
First package: **axross-markdown 0.17.5**.

| Tree | Files | Built and linted in CI (`.github/workflows/official.yml`) |
|---|---|---|
| Debian (→ Ubuntu) | `debian/axross-markdown/debian/`, `ITP.txt`, `RFS.txt` | `debian:sid`: dpkg-buildpackage, lintian --pedantic, uscan, autopkgtest |
| Fedora | `fedora/axross-markdown/axross-markdown.spec`, `review-request.txt` | `fedora:rawhide`: rpmbuild, rpmlint, install + smoke test, fedora-review |
| openSUSE | `opensuse/axross-markdown/axross-markdown.spec`, `.changes` | `opensuse/tumbleweed`: rpmbuild, rpmlint, install + smoke test |

The CI scripts are in `ci/`. They replace the maintainer placeholder with a CI-only name.

## Lint status (CI run 49106781316, all jobs green)

- **Debian**: lintian --pedantic -I -E reports no errors or warnings. CI leaves out
  `initial-upload-closes-no-bugs` and `wrong-bug-number-in-closes` until the ITP number replaces
  `#NNNNNNN`. What remains, and why it stays:
  - I `patch-not-forwarded-upstream`: patch 0004, fixed upstream; it goes with the next release.
  - P `maintainer-manual-page` (2): the man pages are in `debian/` until upstream ships them.
  - P `package-uses-old-debhelper-compat-version 13`: compat 13 was chosen; 14 is now available.
  - P `redundant-rules-requires-root-no-field`: `no` is the default now; the field is kept on purpose.
  - X `debian-watch-does-not-check-openpgp-signature`: upstream signs `SHA256SUMS` with Ed25519,
    not OpenPGP.
  - X `very-long-line-length-in-source-file` (3): a long line in the upstream README.
  - One override: `THIRD_PARTY_LICENSES.txt` stays in the module directory because the About dialog
    reads it from there.
  - autopkgtest: smoke and import pass, and the whole suite passes (2095 passed, about 40 minutes).
- **Fedora**: rpmlint reports nothing. `axross-markdown.rpmlintrc` filters the spelling warning
  about `mdcat`, which is a program name. fedora-review in mock: 0 `[!]`, 0 `[?]`.
- **openSUSE**: rpmlint reports nothing, with the same rpmlintrc. Like OBS, CI sets
  `SOURCE_DATE_EPOCH` from the `.changes`.

## Before you submit (all trees)

- Replace `MAINTAINER NAME <email>` with your name and address. It appears in `debian/control`,
  `debian/changelog`, `debian/copyright` (the `debian/*` stanza), the Fedora `%changelog` and the
  openSUSE `.changes`. Use the same identity everywhere.
- Copyright holder: `debian/copyright` says `2026 c0decave`, while upstream `NOTICE` names the
  holder in full. Write it the way `NOTICE` does if you want the two to match.
- Disclose AI assistance. The drafts already contain the sentence. Commits get an
  `Assisted-by:` trailer.
- Build it once yourself (see each tree below), because you sign or submit what you built.

## Debian

Accounts: Debian SSO (salsa) and mentors.debian.net (upload with your OpenPGP key). Optionally ask
to join the Debian Python Team (accept its policy on debian-python@, request salsa access).

1. File the ITP: `reportbug -B debian wnpp`, or mail `ITP.txt` to `submit@bugs.debian.org`. Put the
   bug number into `debian/changelog` (`Closes: #NNNNNNN`).
2. Build in a clean sid chroot. Download the orig tarball first:

   ```sh
   cd axross-markdown-0.17.5      # the unpacked sdist + this debian/
   uscan --download-current-version
   sbuild -d unstable --source-only-changes
   lintian --pedantic -I ../axross-markdown_0.17.5-1_amd64.changes
   ```
3. Upload: `debsign -k YOURKEY ../axross-markdown_0.17.5-1_source.changes`, then
   `dput mentors ../axross-markdown_0.17.5-1_source.changes`. Set up `~/.dput.cf` as described on
   mentors.debian.net.
4. File the RFS: mentors shows a ready template, or mail `RFS.txt` to `submit@bugs.debian.org`.
   Mention it on debian-python@ (team route) or on #debian-mentors.
5. Answer the sponsor and push the packaging to salsa (`python-team/packages/axross-markdown`,
   then add `Vcs-Git`/`Vcs-Browser`). After the sponsor uploads it, it waits in NEW
   (ftp-master), then enters unstable and testing. Ubuntu syncs it automatically.

## Fedora

Accounts: a FAS account (accounts.fedoraproject.org; sign the FPCA if it is still shown) and a
Red Hat Bugzilla account with the same address. Also make a COPR account (log in with FAS).

1. Build the SRPM. Put the spec, the `*.patch` and `*.1` files and the sdist into `~/rpmbuild/SOURCES`,
   then run:

   ```sh
   spectool -g -C ~/rpmbuild/SOURCES axross-markdown.spec
   rpmbuild -bs axross-markdown.spec
   copr-cli create axross-markdown --chroot fedora-rawhide-x86_64   # once
   copr-cli build axross-markdown ~/rpmbuild/SRPMS/axross-markdown-0.17.5-1.*.src.rpm
   fedora-review -n axross-markdown                                  # optional, in mock
   ```
2. File the review at bugzilla.redhat.com (Product **Fedora**, Component **Package Review**). Paste
   `review-request.txt`, fill in the SRPM URL (from the COPR build results), the COPR link, your FAS
   name and the rpmlint output, and set **Blocks: FE-NEEDSPONSOR**.
3. Find a sponsor. Review one or two other packages (informal reviews count) and ask on the
   packager-sponsors tracker or on devel@. The sponsor adds you to `packager`.
4. After approval: `fedpkg request-repo axross-markdown BUGNUMBER`, then `fedpkg clone`, `fedpkg import`
   with the SRPM, `fedpkg build`, `fedpkg request-branch` for the stable releases, and Bodhi updates.

## openSUSE

Accounts: an openSUSE account (idp-portal.suse.com) and `osc` (`zypper in osc`).
Your home project on build.opensuse.org is `home:USER`.

```sh
osc checkout home:USER && cd home:USER
osc mkpac axross-markdown && cd axross-markdown
cp …/official/opensuse/axross-markdown/* .
curl -LO https://files.pythonhosted.org/packages/source/a/axross_markdown/axross_markdown-0.17.5.tar.gz
osc add *
osc build openSUSE_Tumbleweed x86_64        # local build, needs the repository set up in the project
osc commit -m "axross-markdown 0.17.5"
```

1. Enable the `openSUSE_Tumbleweed` repository in the project's meta (`osc meta prj -e home:USER`) and
   let OBS build it.
2. Submit it to a devel project that fits a Python desktop application. Candidates are
   `devel:languages:python` or `X11:Utilities`; ask that project's maintainers first. Run
   `osc submitrequest home:USER/axross-markdown DEVEL:PROJECT axross-markdown -m "new package; packaging prepared with AI assistance (Claude Code), reviewed by me"`.
3. The devel project forwards it to `openSUSE:Factory`, where staging, the legal review and the review
   team look at it. Later changes go through `osc vc` (the `.changes`) and the same request chain.

## Workarounds that go away with the next upstream release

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
  `upstream-tests` runs the whole suite, except for two groups that upstream should mark:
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
