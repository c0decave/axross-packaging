#
# spec file for package axross-markdown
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
%define appid io.github.c0decave.axross-markdown
# %%check: the functional tests of the renderer, the terminal view, the update
# check, the images and the start of the program (the whole suite takes an hour)
%define tests tests/test_smoke.py tests/test_markdown_update.py tests/test_markdown_full.py tests/test_markdown_golden.py tests/test_markdown_corpus.py tests/test_markdown_raw_html.py tests/test_markdown_about.py tests/test_markdown_mdcat_bugs29.py tests/test_markdown_image_safety.py tests/test_markdown_regex_audit.py tests/test_markdown_themes.py tests/test_markdown_settings.py
Name:           axross-markdown
Version:        0.17.5
Release:        0
Summary:        GitHub Markdown viewer with an outline and themes
License:        Apache-2.0
URL:            https://github.com/c0decave/axross-markdown
Source0:        https://files.pythonhosted.org/packages/source/a/axross_markdown/axross_markdown-%{version}.tar.gz
# Man pages: upstream ships them after 0.17.5
Source1:        axross-markdown.1
Source2:        axross-mdcat.1
# PATCH-FIX-UPSTREAM axross-markdown-0.17.5-no-upper-bound-on-pyqt6.patch -- PyQt6 6.12 only drops QtPdf, which the viewer does not use
Patch0:         axross-markdown-0.17.5-no-upper-bound-on-pyqt6.patch
# PATCH-FIX-UPSTREAM axross-markdown-0.17.5-distribution-package-keeps-update-checks-off.patch -- no update checks against GitHub in a distribution package
Patch1:         axross-markdown-0.17.5-distribution-package-keeps-update-checks-off.patch
# PATCH-FEATURE-UPSTREAM axross-markdown-0.17.5-desktop-entry-and-appstream-metadata.patch -- desktop entry and AppStream metainfo
Patch2:         axross-markdown-0.17.5-desktop-entry-and-appstream-metadata.patch
# PATCH-FIX-UPSTREAM axross-markdown-0.17.5-release-the-image-reader-before-its-buffer.patch -- a TIFF picture's reader closed a deleted QBuffer (SIGSEGV)
Patch3:         axross-markdown-0.17.5-release-the-image-reader-before-its-buffer.patch
BuildRequires:  %{python_module base >= 3.11}
BuildRequires:  %{python_module pip}
BuildRequires:  %{python_module setuptools >= 77}
BuildRequires:  %{python_module wheel}
BuildRequires:  fdupes
BuildRequires:  hicolor-icon-theme
BuildRequires:  python-rpm-macros
# SECTION test requirements
BuildRequires:  %{python_module PyQt6}
BuildRequires:  %{python_module Pygments >= 2.17}
BuildRequires:  %{python_module cryptography}
BuildRequires:  %{python_module linkify-it-py}
BuildRequires:  %{python_module markdown-it-py >= 3.0}
BuildRequires:  %{python_module mdit-py-plugins >= 0.4}
BuildRequires:  %{python_module numpy}
BuildRequires:  %{python_module Pillow >= 10.0}
BuildRequires:  %{python_module pytest}
BuildRequires:  dejavu-fonts
BuildRequires:  qt6-imageformats
# /SECTION
Requires:       hicolor-icon-theme
Requires:       python3-PyQt6
Requires:       python3-Pygments >= 2.17
Requires:       python3-markdown-it-py >= 3.0
Requires:       python3-mdit-py-plugins >= 0.4
Requires:       python3-Pillow >= 10.0
Recommends:     qt6-imageformats
BuildArch:      noarch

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

%build
%pyproject_wheel

%install
%pyproject_install
# fdupes links equal files, which changes the mtime the byte code of a link
# was made for: link, make the byte code anew, link the equal byte code
%python_expand %fdupes %{buildroot}%{$python_sitelib}
find %{buildroot}%{python_sitelib} -name __pycache__ -type d -prune -exec rm -rf {} +
%python_compileall
%python_expand %fdupes %{buildroot}%{$python_sitelib}
install -D -m 0644 -t %{buildroot}%{_mandir}/man1 %{SOURCE1} %{SOURCE2}
echo ".so man1/axross-markdown.1" > %{buildroot}%{_mandir}/man1/axross-markdown-gui.1
install -D -m 0644 -t %{buildroot}%{_datadir}/applications packaging/linux/%{appid}.desktop
install -D -m 0644 -t %{buildroot}%{_datadir}/metainfo packaging/linux/%{appid}.metainfo.xml
for size in 16 32 64 128 256 512; do
    install -D -m 0644 packaging/icons/axross-logo-${size}.png     %{buildroot}%{_datadir}/icons/hicolor/${size}x${size}/apps/%{appid}.png
done
# Its existence keeps the program from asking GitHub for new releases.
install -d %{buildroot}%{_sysconfdir}/axross-markdown
cat > %{buildroot}%{_sysconfdir}/axross-markdown/no-update-check <<'EOF'
# Installed by the axross-markdown package: while this file exists, the program
# does not ask GitHub for new releases on its own. The package manager updates it.
EOF

%check
# The tests import the installed package (conftest.py: AXROSS_MARKDOWN_TEST_INSTALLED);
# "timing" marks the tests that pass or fail by elapsed time only.
export QT_QPA_PLATFORM=offscreen AXROSS_MARKDOWN_TEST_INSTALLED=1
%pytest -p no:cacheprovider -m 'not timing' %{tests}

%files
%license LICENSE NOTICE
%doc README.md CHANGELOG.md docs/README-extended.md
%{_bindir}/axross-markdown
%{_bindir}/axross-markdown-gui
%{_bindir}/axross-mdcat
%{python_sitelib}/axross_markdown
%{python_sitelib}/axross_markdown-%{version}.dist-info
%{_mandir}/man1/axross-markdown.1%{?ext_man}
%{_mandir}/man1/axross-markdown-gui.1%{?ext_man}
%{_mandir}/man1/axross-mdcat.1%{?ext_man}
%{_datadir}/applications/%{appid}.desktop
%{_datadir}/metainfo/%{appid}.metainfo.xml
%{_datadir}/icons/hicolor/*/apps/%{appid}.png
%dir %{_sysconfdir}/axross-markdown
%config(noreplace) %{_sysconfdir}/axross-markdown/no-update-check

%changelog
