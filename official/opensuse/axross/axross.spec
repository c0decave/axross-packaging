#
# spec file for package axross
#
# Copyright (c) 2026 SUSE LLC and contributors
#
# All modifications and additions to the file contributed by third parties
# remain the property of their copyright owners, unless otherwise agreed
# upon. The license for this file, and modifications and additions to the
# file, is the same license as for the pristine package itself (unless the
# license for the pristine package is not an Open Source License, in which
# case the license is the MIT License). An "Open Source License" is a
# license that conforms to the Open Source Definition (Version 1.9)
# published by the Open Source Initiative.

# Please submit bugfixes or comments via https://bugs.opensuse.org/
#


# An application, not a library: built for the distribution's main Python only.
%define pythons python3
%define appid io.github.c0decave.axross
# %%check: a functional subset that needs no network and no window timing
# (start-up imports, the optional features, the update check, archives,
# bookmarks, undo, the trash, local files, metadata, pictures, the editors)
%define tests tests/test_startup_imports.py tests/test_features_overview.py tests/test_distro_packages.py tests/test_dep_floors.py tests/test_self_update.py tests/test_handbook.py tests/test_i18n.py tests/test_third_party_credits.py tests/test_archive_listing.py tests/test_archive_nested.py tests/test_archive_member_count_bomb.py tests/test_archive_rar_safety.py tests/test_archive_zip_name_encoding.py tests/test_bookmark_groups.py tests/test_bookmark_sort.py tests/test_undo_batch.py tests/test_undo_folder_move.py tests/test_trash_journal_backend.py tests/test_trash_malformed_sidecar.py tests/test_local_name_cache.py tests/test_local_copy_special_sources.py tests/test_metadata_formats.py tests/test_image_exif_orientation.py tests/test_image_worker.py tests/test_code_editor.py tests/test_text_editor_save_fidelity.py tests/test_hex_editor_read_only.py tests/test_sqlite_fs_memory.py
Name:           axross
Version:        0.15.189
Release:        0
Summary:        Multi-protocol file manager with scripting and an MCP server
License:        Apache-2.0 AND CC0-1.0
URL:            https://github.com/c0decave/axross
Source0:        https://files.pythonhosted.org/packages/source/a/axross/axross-%{version}.tar.gz
# Upstream's man page, in the sdist from 0.15.190 on (packaging/linux/axross.1)
Source1:        axross.1
BuildRequires:  %{python_module base >= 3.11}
BuildRequires:  %{python_module pip}
BuildRequires:  %{python_module setuptools >= 77}
BuildRequires:  %{python_module wheel}
BuildRequires:  fdupes
BuildRequires:  hicolor-icon-theme
BuildRequires:  python-rpm-macros
# SECTION test requirements
BuildRequires:  %{python_module Pillow}
BuildRequires:  %{python_module PyQt6}
BuildRequires:  %{python_module PySocks}
BuildRequires:  %{python_module PyYAML}
BuildRequires:  %{python_module Pygments}
BuildRequires:  %{python_module cryptography}
BuildRequires:  %{python_module keyring}
BuildRequires:  %{python_module packaging}
BuildRequires:  %{python_module paramiko}
BuildRequires:  %{python_module pytest}
BuildRequires:  %{python_module watchdog}
BuildRequires:  dejavu-fonts
# /SECTION
# The modules live in %%{_datadir}/%%{name} (see %%install): the core
# libraries by name.
Requires:       python3-Pillow
Requires:       python3-PyQt6
Requires:       python3-PySocks
Requires:       python3-Pygments
Requires:       python3-cryptography
Requires:       python3-keyring
Requires:       python3-paramiko
Requires:       python3-watchdog
# Every other backend is optional: without its library it is shown as
# unavailable. Tumbleweed lacks adb-shell, tftpy, manuf and exchangelib.
Recommends:     python3dist(chardet)
Recommends:     python3dist(defusedxml)
# the Markdown viewer (without it: Qt's own, simpler parser)
Recommends:     python3dist(markdown-it-py)
Recommends:     python3dist(mdit-py-plugins)
Recommends:     python3dist(puremagic)
Recommends:     python3dist(py7zr)
Recommends:     python3dist(rarfile)
Recommends:     python3dist(requests)
Recommends:     python3dist(smbprotocol)
Recommends:     rsync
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
Suggests:       python3dist(ipwhois)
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
Suggests:       python3dist(urllib3)
BuildArch:      noarch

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
is not installed is shown as unavailable.

%prep
%autosetup -p1 -n axross-%{version}

%build
%pyproject_wheel

%install
%pyproject_install
# An application: its top-level packages (core, ui, models, security,
# examples, resources) and the module main are too generic for
# site-packages, so they go to a private directory, with a launcher in
# place of the entry point.
install -d %{buildroot}%{_datadir}/%{name}
mv %{buildroot}%{python3_sitelib}/* %{buildroot}%{_datadir}/%{name}/
find %{buildroot}%{_datadir}/%{name} -name __pycache__ -type d -prune -exec rm -rf {} +
# (the licence files are in %%license)
rm -r %{buildroot}%{_datadir}/%{name}/axross-%{version}.dist-info/licenses
find %{buildroot}%{_datadir}/%{name} -name '*.py' -exec sed -i '1{/^#!/d}' {} +
cat > %{buildroot}%{_bindir}/axross <<'EOF'
#!%{_bindir}/python3
import os
import sys

if sys.path and sys.path[0] == os.path.dirname(os.path.abspath(__file__)):
    del sys.path[0]
sys.path.insert(0, "%{_datadir}/%{name}")

from axross.cli import main  # noqa: E402

sys.exit(main())
EOF
chmod 0755 %{buildroot}%{_bindir}/axross
%py3_compile %{buildroot}%{_datadir}/%{name}
# Help > About of the Markdown viewer reads it beside the modules
install -m 0644 THIRD_PARTY_LICENSES.md %{buildroot}%{_datadir}/%{name}/
install -D -m 0644 -t %{buildroot}%{_mandir}/man1 %{SOURCE1}
install -D -m 0644 -t %{buildroot}%{_datadir}/applications packaging/linux/%{appid}.desktop
install -D -m 0644 -t %{buildroot}%{_datadir}/metainfo packaging/linux/%{appid}.metainfo.xml
install -D -m 0644 -t %{buildroot}%{_datadir}/icons/hicolor/scalable/apps packaging/linux/%{appid}.svg
%fdupes %{buildroot}%{_datadir}
# Its existence keeps axross from asking GitHub for new releases at start.
install -d %{buildroot}%{_sysconfdir}/axross
cat > %{buildroot}%{_sysconfdir}/axross/no-update-check <<'EOF'
# Installed by the axross package: while this file exists, axross does not ask
# GitHub for new releases at start. The package manager updates it.
EOF

%check
export QT_QPA_PLATFORM=offscreen PYTHON_KEYRING_BACKEND=keyring.backends.null.Keyring
PYTHONPATH=%{buildroot}%{_datadir}/%{name} python3 -c 'import axross.cli, core.features, ui.main_window'
# "timing" marks the tests that pass or fail by elapsed time only
# (the test deselected reads build/axross.spec, which the sdist does not have)
%pytest -p no:cacheprovider -m 'not timing' %{tests} --deselect tests/test_self_update.py::test_happy_the_bundle_records_its_flavor

%files
%license LICENSE NOTICE
%doc README.md CHANGELOG.md docs/README-extended.md
%{_bindir}/axross
%{_datadir}/%{name}
%{_mandir}/man1/axross.1%{?ext_man}
%{_datadir}/applications/%{appid}.desktop
%{_datadir}/metainfo/%{appid}.metainfo.xml
%{_datadir}/icons/hicolor/scalable/apps/%{appid}.svg
%dir %{_sysconfdir}/axross
%config(noreplace) %{_sysconfdir}/axross/no-update-check

%changelog
