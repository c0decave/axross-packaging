# DRAFT for COPR (Fedora 42/43/rawhide, EPEL 10 later). Not built: no rpmbuild in the drafting sandbox.
# Packager placeholder: c0decave <c0decave@users.noreply.github.com>
%global forgeurl https://github.com/c0decave/axross
%global appid io.github.c0decave.axross

Name:           axross
Version:        0.15.185
Release:        1%{?dist}
Summary:        Multi-protocol file manager with scripting surface and MCP server
# Source is Apache-2.0. The PyQt6 it imports is GPL-3.0-only (or commercial): the installed
# program as a whole is distributable under GPL-3.0-only terms, the source stays Apache-2.0.
License:        Apache-2.0
URL:            %{forgeurl}
Source0:        %{forgeurl}/releases/download/v%{version}/axross-%{version}.tar.gz
Source1:        %{appid}.desktop
Source2:        %{appid}.metainfo.xml
BuildArch:      noarch

BuildRequires:  python3-devel >= 3.11
BuildRequires:  desktop-file-utils
BuildRequires:  libappstream-glib
BuildRequires:  appstream
# -R: the pyproject floors (paramiko>=5.0, Pillow>=13, cryptography>=50, PyQt6<6.12, ...) are
# upstream's security pins for pip users; a distribution tracks fixes itself. Runtime deps below.
# Build floor setuptools>=84.1.0 is relaxed in %%prep.

Requires:       python3-pyqt6
Requires:       python3-paramiko
Requires:       python3-pysocks
Requires:       python3-keyring
Requires:       python3-pillow
Requires:       python3-pygments
Requires:       python3-cryptography
Requires:       python3-watchdog
Requires:       hicolor-icon-theme
# Backends: every one is optional, the Connection Manager greys out a missing one.
Recommends:     python3-smbprotocol
Recommends:     python3-requests
Recommends:     python3-defusedxml
Recommends:     python3-boto3
Recommends:     python3-py7zr
Recommends:     python3-dulwich
Recommends:     python3-chardet
Recommends:     rsync
Suggests:       nfs-utils
Suggests:       iscsi-initiator-utils
Suggests:       polkit
Suggests:       python3-adb-shell
Suggests:       python3-rarfile
Suggests:       python3-numpy

%description
Axross is a file manager that opens local folders and remote systems side by side in one
window: SFTP, SCP, FTP, SMB, WebDAV, S3, rsync, NFS, Android over ADB or MTP and more.
It has a built-in editor and viewers, a scripting API and an MCP server.

Distribution build: the check for new GitHub releases at start is switched off in the menu
entry; update with the package manager.

%prep
%autosetup -n axross-%{version}
sed -i 's/"setuptools>=[0-9.]*"/"setuptools"/; s/"wheel>=[0-9.]*"/"wheel"/' pyproject.toml

%generate_buildrequires
%pyproject_buildrequires -R

%build
%pyproject_wheel

%install
%pyproject_install
%pyproject_save_files -l axross core security ui models examples resources main
install -Dpm 0644 %{SOURCE1} %{buildroot}%{_datadir}/applications/%{appid}.desktop
sed -i 's|^Exec=axross|Exec=env AXROSS_NO_UPDATE_CHECK=1 axross|' \
  %{buildroot}%{_datadir}/applications/%{appid}.desktop
install -Dpm 0644 %{SOURCE2} %{buildroot}%{_metainfodir}/%{appid}.metainfo.xml
install -Dpm 0644 resources/logo/axross-logo.svg \
  %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/%{appid}.svg

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/%{appid}.desktop
appstreamcli validate --no-net %{buildroot}%{_metainfodir}/%{appid}.metainfo.xml
# The upstream test suite needs a display and network labs: not run in the package build.

%files -f %{pyproject_files}
%license LICENSE NOTICE THIRD_PARTY_LICENSES.md
%doc README.md
%{_bindir}/axross
%{_datadir}/applications/%{appid}.desktop
%{_metainfodir}/%{appid}.metainfo.xml
%{_datadir}/icons/hicolor/scalable/apps/%{appid}.svg

%changelog
* Sat Nov 28 2026 c0decave <c0decave@users.noreply.github.com> - 0.15.185-1
- Initial package (draft)
