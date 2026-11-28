# DRAFT for COPR / OBS. Not built. Packager placeholder: c0decave <c0decave@users.noreply.github.com>
# Crates are VENDORED (Source1, made by make-vendor.sh): fine for COPR and OBS, NOT accepted by
# Fedora proper (it wants rust-*-devel packages and rust2rpm) - see the report.
%global forgeurl https://github.com/c0decave/axross-amp
%global appid io.github.c0decave.axross-amp

Name:           axross-amp
Version:        0.17.0
Release:        1%{?dist}
Summary:        Music player with gapless playback, equalizer and visualizations
# Own code Apache-2.0. Vendored crates (352 for the Linux target, see THIRD_PARTY_LICENSES.md);
# distinct licences found there. Regenerate with %%{cargo_license_summary} / cargo-license on version bumps.
License:        Apache-2.0 AND MIT AND MPL-2.0 AND Unicode-3.0 AND BSD-2-Clause AND BSD-3-Clause AND ISC AND Zlib AND 0BSD AND Unlicense AND CC0-1.0 AND MIT-0 AND CDLA-Permissive-2.0 AND OFL-1.1 AND Ubuntu-font-1.0
URL:            %{forgeurl}
Source0:        %{forgeurl}/archive/refs/tags/v%{version}/axross-amp-%{version}.tar.gz
Source1:        axross-amp-%{version}-vendor.tar.xz
Source2:        %{appid}.desktop
Source3:        %{appid}.metainfo.xml
ExclusiveArch:  x86_64 aarch64

BuildRequires:  cargo
BuildRequires:  rust >= 1.95
# (egui 0.37 and eframe 0.37 declare rust-version 1.95: older distro toolchains cannot build it)
BuildRequires:  cmake
BuildRequires:  gcc
BuildRequires:  gcc-c++
BuildRequires:  pkgconfig(alsa)
BuildRequires:  desktop-file-utils
BuildRequires:  appstream
# loaded at run time by winit / wgpu (dlopen), so not found by rpm's automatic dependency scan:
Requires:       libxkbcommon
Requires:       libxkbcommon-x11
Requires:       vulkan-loader
Requires:       libglvnd-egl
Requires:       hicolor-icon-theme
Recommends:     pipewire-pulseaudio
Recommends:     mesa-vulkan-drivers
Recommends:     bluez
Recommends:     pulseaudio-utils

%description
axross-amp plays MP3, FLAC, Ogg Vorbis, Opus, AAC, ALAC, WAV and AIFF, folders, playlists
and internet radio, gapless, with ReplayGain, a ten-band equalizer and 69 visualizations.
It has a mixer, a Bluetooth tab and MPRIS media keys.

%prep
%autosetup -n axross-amp-%{version} -a 1
mkdir -p .cargo
cat > .cargo/config.toml <<'EOF'
[source.crates-io]
replace-with = "vendored-sources"
[source.vendored-sources]
directory = "vendor"
EOF

%build
export AXROSS_AMP_NO_UPDATE_CHECK=1
# upstream-patches/axross-amp: export AXROSS_AMP_PACKAGED=1  (compile-time updater off)
cargo build --release --frozen --offline

%install
install -Dpm 0755 target/release/axross-amp %{buildroot}%{_libexecdir}/axross-amp/axross-amp
install -d %{buildroot}%{_bindir}
cat > %{buildroot}%{_bindir}/axross-amp <<'EOF'
#!/bin/sh
AXROSS_AMP_NO_UPDATE_CHECK=1 exec /usr/libexec/axross-amp/axross-amp "$@"
EOF
chmod 0755 %{buildroot}%{_bindir}/axross-amp
install -Dpm 0644 %{SOURCE2} %{buildroot}%{_datadir}/applications/%{appid}.desktop
install -Dpm 0644 %{SOURCE3} %{buildroot}%{_metainfodir}/%{appid}.metainfo.xml
install -Dpm 0644 packaging/axross-amp.svg %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/%{appid}.svg

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/%{appid}.desktop
appstreamcli validate --no-net %{buildroot}%{_metainfodir}/%{appid}.metainfo.xml
# cargo test needs a Vulkan device (lavapipe): not run in the build root.

%files
%license LICENSE THIRD_PARTY_LICENSES.md
%doc README.md
%{_bindir}/axross-amp
%{_libexecdir}/axross-amp/
%{_datadir}/applications/%{appid}.desktop
%{_metainfodir}/%{appid}.metainfo.xml
%{_datadir}/icons/hicolor/scalable/apps/%{appid}.svg

%changelog
* Sat Nov 28 2026 c0decave <c0decave@users.noreply.github.com> - 0.17.0-1
- Initial package (draft)
