# DRAFT for COPR. Not built. Packager placeholder: c0decave <c0decave@users.noreply.github.com>
%global forgeurl https://github.com/c0decave/axross-markdown
%global appid io.github.c0decave.axross-markdown

Name:           axross-markdown
Version:        0.17.5
Release:        1%{?dist}
Summary:        GitHub Markdown viewer with an outline and themes - shown, never run
License:        Apache-2.0
URL:            %{forgeurl}
Source0:        %{forgeurl}/archive/refs/tags/v%{version}/axross-markdown-%{version}.tar.gz
Source1:        %{appid}.desktop
Source2:        %{appid}.metainfo.xml
BuildArch:      noarch

BuildRequires:  python3-devel >= 3.11
BuildRequires:  desktop-file-utils
BuildRequires:  appstream
Requires:       python3-pyqt6
Requires:       python3-markdown-it-py
Requires:       python3-mdit-py-plugins
Requires:       python3-pygments
Requires:       python3-pillow
Requires:       hicolor-icon-theme
Recommends:     python3-linkify-it-py

%description
axross Markdown shows GitHub-flavoured Markdown in a window of its own, with an outline,
twelve themes and highlighted code; axross-mdcat prints it in the terminal. Documents are
shown, never run, and nothing is loaded from the network.

%prep
%autosetup -n axross-markdown-%{version}
sed -i 's/"setuptools>=[0-9.]*"/"setuptools"/' pyproject.toml

%generate_buildrequires
%pyproject_buildrequires -R

%build
%pyproject_wheel

%install
%pyproject_install
%pyproject_save_files -l axross_markdown
install -Dpm 0644 %{SOURCE1} %{buildroot}%{_datadir}/applications/%{appid}.desktop
sed -i 's|^Exec=axross-markdown|Exec=env AXROSS_MARKDOWN_NO_UPDATE_CHECK=1 axross-markdown|' \
  %{buildroot}%{_datadir}/applications/%{appid}.desktop
install -Dpm 0644 %{SOURCE2} %{buildroot}%{_metainfodir}/%{appid}.metainfo.xml
for s in 16 32 64 128 256 512; do
  install -Dpm 0644 packaging/icons/axross-logo-$s.png \
    %{buildroot}%{_datadir}/icons/hicolor/${s}x${s}/apps/%{appid}.png
done

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/%{appid}.desktop
appstreamcli validate --no-net %{buildroot}%{_metainfodir}/%{appid}.metainfo.xml

%files -f %{pyproject_files}
%license LICENSE NOTICE THIRD_PARTY_LICENSES.txt
%doc README.md
%{_bindir}/axross-markdown
%{_bindir}/axross-mdcat
%{_bindir}/axross-markdown-gui
%{_datadir}/applications/%{appid}.desktop
%{_metainfodir}/%{appid}.metainfo.xml
%{_datadir}/icons/hicolor/*/apps/%{appid}.png

%changelog
* Sat Nov 28 2026 c0decave <c0decave@users.noreply.github.com> - 0.17.5-1
- Initial package (draft)
