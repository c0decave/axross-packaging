%global appid io.github.c0decave.axross
# %%check: a functional subset that needs no network and no window timing
# (start-up imports, the optional features and their distribution packages,
# the update check, archives, bookmarks, undo, the trash, local files,
# metadata, pictures, the editors)
%global tests startup_imports features_overview distro_packages dep_floors self_update handbook i18n third_party_credits archive_listing archive_nested archive_member_count_bomb archive_rar_safety archive_zip_name_encoding bookmark_groups bookmark_sort undo_batch undo_folder_move trash_journal_backend trash_malformed_sidecar local_name_cache local_copy_special_sources metadata_formats image_exif_orientation image_worker code_editor text_editor_save_fidelity hex_editor_read_only sqlite_fs_memory

Name:           axross
Version:        0.15.189
Release:        1%{?dist}
Summary:        Multi-protocol file manager with scripting and an MCP server

# Apache-2.0: the program; CC0-1.0: the AppStream metadata
License:        Apache-2.0 AND CC0-1.0
URL:            https://github.com/c0decave/axross
Source0:        %{pypi_source axross}
# Upstream's man page, shipped in the sdist from 0.15.190 on (packaging/linux/axross.1)
Source1:        axross.1

BuildArch:      noarch

BuildRequires:  python3-devel
BuildRequires:  desktop-file-utils
BuildRequires:  libappstream-glib
# python3dist(pyqt6) is also provided by python3-pyqt6-base, which lacks QtSvg
BuildRequires:  python3-pyqt6
# the tests
BuildRequires:  dejavu-sans-fonts
BuildRequires:  dejavu-sans-mono-fonts
BuildRequires:  python3dist(packaging)
BuildRequires:  python3dist(pytest)
BuildRequires:  python3dist(pyyaml)

# The modules live in %%{_datadir}/%%{name} (see %%install), so the Python
# dependency generator does not see them: the core libraries by name.
Requires:       hicolor-icon-theme
Requires:       python3-pyqt6
Requires:       python3dist(cryptography)
Requires:       python3dist(keyring)
Requires:       python3dist(paramiko)
Requires:       python3dist(pillow)
Requires:       python3dist(pygments)
Requires:       python3dist(pysocks)
Requires:       python3dist(watchdog)
# Every other backend is optional: without its library it is shown as
# unavailable, with the package to install. Fedora lacks py7zr, manuf, ipwhois and
# exchangelib: 7z archives, MAC vendors, WHOIS and Exchange stay off.
Recommends:     python3dist(chardet)
Recommends:     python3dist(defusedxml)
# the Markdown viewer (without it: Qt's own, simpler parser)
Recommends:     python3dist(markdown-it-py)
Recommends:     python3dist(mdit-py-plugins)
Recommends:     python3dist(puremagic)
Recommends:     python3dist(rarfile)
Recommends:     python3dist(requests)
Recommends:     python3dist(smbprotocol)
Recommends:     rsync
Suggests:       python3dist(adb-shell)
Suggests:       python3dist(azure-storage-blob)
Suggests:       python3dist(azure-storage-file-share)
Suggests:       python3dist(boto3)
Suggests:       python3dist(dnspython)
Suggests:       python3dist(dropbox)
Suggests:       python3dist(dulwich)
Suggests:       python3dist(fusepy)
Suggests:       python3dist(google-api-python-client)
Suggests:       python3dist(google-auth-httplib2)
Suggests:       python3dist(google-auth-oauthlib)
Suggests:       python3dist(impacket)
Suggests:       python3dist(ldap3)
Suggests:       python3dist(msal)
Suggests:       python3dist(ntplib)
Suggests:       python3dist(numpy)
Suggests:       python3dist(psycopg)
Suggests:       python3dist(pymongo)
Suggests:       python3dist(pypdf)
Suggests:       python3dist(pysnmp)
Suggests:       python3dist(pywinrm)
Suggests:       python3dist(redis)
Suggests:       python3dist(tftpy)
Suggests:       python3dist(urllib3)
Suggests:       iscsi-initiator-utils
Suggests:       nfs-utils
Suggests:       ripgrep

%description
axross opens local folders and remote systems side by side in one window:
SFTP, SCP, FTP, SMB, WebDAV, S3-compatible storage, rsync, NFS, Android
phones over ADB or MTP, Git repositories, databases and more. Files are
copied, moved and compared between any two panes, whatever protocol each
one speaks. It has an editor and viewers for text, pictures, archives and
media, an operation journal with undo, and bookmarks.

A Python scripting API (--script) and an MCP server (--mcp-server) give
scripts and language-model agents the same view of the files; the MCP
server is read-only unless writing is switched on.

Every protocol except the built-in ones is optional: one whose library
is not installed is shown as unavailable, together with the package
that brings it.


%prep
%autosetup -p1 -n axross-%{version}


%generate_buildrequires
%pyproject_buildrequires


%build
%pyproject_wheel


%install
%pyproject_install
# An application: its top-level packages (core, ui, models, security,
# examples, resources) and the module main are too generic for
# site-packages, so they go to a private directory, with a launcher in
# place of the entry point. The worker processes axross starts pass the
# directory on themselves.
install -d %{buildroot}%{_datadir}/%{name}
mv %{buildroot}%{python3_sitelib}/* %{buildroot}%{_datadir}/%{name}/
find %{buildroot}%{_datadir}/%{name} -name __pycache__ -type d -prune -exec rm -rf {} +
# (the licence files are in %%license)
rm -r %{buildroot}%{_datadir}/%{name}/axross-%{version}.dist-info/licenses
# (modules, not scripts: the shebang of main.py and of security/*.py goes)
find %{buildroot}%{_datadir}/%{name} -name '*.py' -exec sed -i '1{/^#!/d}' {} +
cat > %{buildroot}%{_bindir}/axross <<'EOF'
#!%{python3}
import os
import sys

if sys.path and sys.path[0] == os.path.dirname(os.path.abspath(__file__)):
    del sys.path[0]
sys.path.insert(0, "%{_datadir}/%{name}")

from axross.cli import main  # noqa: E402

sys.exit(main())
EOF
chmod 0755 %{buildroot}%{_bindir}/axross
%py_byte_compile %{python3} %{buildroot}%{_datadir}/%{name}

# Help > About of the Markdown viewer reads it beside the modules
install -m 0644 THIRD_PARTY_LICENSES.md %{buildroot}%{_datadir}/%{name}/
install -D -m 0644 -t %{buildroot}%{_mandir}/man1 %{SOURCE1}
install -D -m 0644 -t %{buildroot}%{_datadir}/applications packaging/linux/%{appid}.desktop
install -D -m 0644 -t %{buildroot}%{_metainfodir} packaging/linux/%{appid}.metainfo.xml
install -D -m 0644 -t %{buildroot}%{_datadir}/icons/hicolor/scalable/apps packaging/linux/%{appid}.svg
# Its existence keeps axross from asking GitHub for new releases at start.
install -d %{buildroot}%{_sysconfdir}/axross
cat > %{buildroot}%{_sysconfdir}/axross/no-update-check <<'EOF'
# Installed by the axross package: while this file exists, axross does not ask
# GitHub for new releases at start. The package manager updates it.
EOF


%check
desktop-file-validate %{buildroot}%{_datadir}/applications/%{appid}.desktop
appstream-util validate-relax --nonet %{buildroot}%{_metainfodir}/%{appid}.metainfo.xml
export QT_QPA_PLATFORM=offscreen PYTHON_KEYRING_BACKEND=keyring.backends.null.Keyring
# the installed modules import
PYTHONPATH=%{buildroot}%{_datadir}/%{name} %{python3} -c 'import axross.cli, core.features, ui.main_window'
# the tests run in the source tree; "timing" marks the tests that pass or
# fail by elapsed time only
# (the test deselected reads build/axross.spec, which the sdist does not have)
%pytest -p no:cacheprovider -m 'not timing' $(for t in %{tests}; do echo tests/test_$t.py; done) \
    --deselect tests/test_self_update.py::test_happy_the_bundle_records_its_flavor


%files
%license LICENSE NOTICE
%doc README.md CHANGELOG.md docs/README-extended.md
%{_bindir}/axross
%{_datadir}/%{name}/
%{_mandir}/man1/axross.1*
%{_datadir}/applications/%{appid}.desktop
%{_metainfodir}/%{appid}.metainfo.xml
%{_datadir}/icons/hicolor/scalable/apps/%{appid}.svg
%dir %{_sysconfdir}/axross
%config(noreplace) %{_sysconfdir}/axross/no-update-check


%changelog
* Mon Dec 14 2026 Marco Lux <marco.lux101@gmail.com> - 0.15.189-1
- Initial package
