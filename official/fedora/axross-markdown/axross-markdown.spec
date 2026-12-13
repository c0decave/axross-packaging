%global appid io.github.c0decave.axross-markdown
# %%check: the functional tests of the renderer, the terminal view, the update
# check, the images and the start of the program (the whole suite takes an hour)
%global tests tests/test_smoke.py tests/test_markdown_update.py tests/test_markdown_full.py tests/test_markdown_golden.py tests/test_markdown_corpus.py tests/test_markdown_raw_html.py tests/test_markdown_about.py tests/test_markdown_mdcat_bugs29.py tests/test_markdown_image_safety.py tests/test_markdown_regex_audit.py tests/test_markdown_themes.py tests/test_markdown_settings.py

Name:           axross-markdown
Version:        0.17.5
Release:        1%{?dist}
Summary:        GitHub Markdown viewer with an outline and themes

License:        Apache-2.0
URL:            https://github.com/c0decave/axross-markdown
Source0:        %{pypi_source axross_markdown}
# Man pages: upstream ships them after 0.17.5
Source1:        axross-markdown.1
Source2:        axross-mdcat.1

# 0.17.5 declares PyQt6<6.12 for its one-file programs; 6.12 only drops QtPdf,
# which the viewer does not use. Upstream drops the bound after 0.17.5.
Patch:          axross-markdown-0.17.5-no-upper-bound-on-pyqt6.patch
# /etc/axross-markdown/no-update-check turns off the automatic checks for new
# releases on GitHub (the package manager updates the program). Upstream after 0.17.5.
Patch:          axross-markdown-0.17.5-distribution-package-keeps-update-checks-off.patch
# Desktop entry and AppStream metainfo (packaging/linux/). Upstream after 0.17.5.
Patch:          axross-markdown-0.17.5-desktop-entry-and-appstream-metadata.patch
# A picture's QImageReader is deleted before its QBuffer: Qt's TIFF plugin
# closes the device then (SIGSEGV on rawhide otherwise). Not upstream yet.
Patch:          axross-markdown-0.17.5-release-the-image-reader-before-its-buffer.patch

BuildArch:      noarch

BuildRequires:  python3-devel
BuildRequires:  desktop-file-utils
BuildRequires:  libappstream-glib
# python3dist(pyqt6) is also provided by python3-pyqt6-base, which lacks QtSvg
BuildRequires:  python3-pyqt6
# the tests
BuildRequires:  dejavu-sans-fonts
BuildRequires:  dejavu-sans-mono-fonts
BuildRequires:  python3dist(cryptography)
BuildRequires:  python3dist(numpy)
BuildRequires:  python3dist(pytest)
BuildRequires:  qt6-qtimageformats

Requires:       hicolor-icon-theme
Requires:       python3-pyqt6
Recommends:     qt6-qtimageformats

%description
axross-markdown shows GitHub-flavoured Markdown in a window of its own:
CommonMark, tables, task lists, footnotes, alerts, front matter and math
drawn as text. An outline sits beside the text, code is highlighted by
Pygments, and there are twelve themes. The page can be exported as HTML
or PDF.

Documents are shown, never run: no scripts, styles, frames or forms, and
nothing is loaded from the network. A web link opens only after a question
that shows its real address.

The package also contains axross-mdcat, which prints Markdown in the
terminal with colors, tables and highlighted code.


%prep
%autosetup -p1 -n axross_markdown-%{version}


%generate_buildrequires
%pyproject_buildrequires -x linkify


%build
%pyproject_wheel


%install
%pyproject_install
%pyproject_save_files -l axross_markdown

install -D -m 0644 -t %{buildroot}%{_mandir}/man1 %{SOURCE1} %{SOURCE2}
echo ".so man1/axross-markdown.1" > %{buildroot}%{_mandir}/man1/axross-markdown-gui.1
install -D -m 0644 -t %{buildroot}%{_datadir}/applications packaging/linux/%{appid}.desktop
install -D -m 0644 -t %{buildroot}%{_metainfodir} packaging/linux/%{appid}.metainfo.xml
for size in 16 32 64 128 256 512; do
    install -D -m 0644 packaging/icons/axross-logo-${size}.png \
        %{buildroot}%{_datadir}/icons/hicolor/${size}x${size}/apps/%{appid}.png
done
# Its existence keeps the program from asking GitHub for new releases.
install -d %{buildroot}%{_sysconfdir}/axross-markdown
cat > %{buildroot}%{_sysconfdir}/axross-markdown/no-update-check <<'EOF'
# Installed by the axross-markdown package: while this file exists, the program
# does not ask GitHub for new releases on its own. The package manager updates it.
EOF


%check
desktop-file-validate %{buildroot}%{_datadir}/applications/%{appid}.desktop
appstream-util validate-relax --nonet %{buildroot}%{_metainfodir}/%{appid}.metainfo.xml
export QT_QPA_PLATFORM=offscreen
%pyproject_check_import
# The tests import the installed package (conftest.py: AXROSS_MARKDOWN_TEST_INSTALLED);
# "timing" marks the tests that pass or fail by elapsed time only.
export AXROSS_MARKDOWN_TEST_INSTALLED=1
%pytest -p no:cacheprovider -m 'not timing' %{tests}


%files -f %{pyproject_files}
%doc README.md CHANGELOG.md docs/README-extended.md
%{_bindir}/axross-markdown
%{_bindir}/axross-markdown-gui
%{_bindir}/axross-mdcat
%{_mandir}/man1/axross-markdown.1*
%{_mandir}/man1/axross-markdown-gui.1*
%{_mandir}/man1/axross-mdcat.1*
%{_datadir}/applications/%{appid}.desktop
%{_metainfodir}/%{appid}.metainfo.xml
%{_datadir}/icons/hicolor/*/apps/%{appid}.png
%dir %{_sysconfdir}/axross-markdown
%config(noreplace) %{_sysconfdir}/axross-markdown/no-update-check


%changelog
* Sun Dec 13 2026 Marco Lux <marco.lux101@gmail.com> - 0.17.5-1
- Initial package
