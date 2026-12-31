# Flatpak bundles (own channel)

Single-file `.flatpak` bundles of **axross-amp**, **axross-markdown**, **axross**, **axross-notepad** and
**axross-printer** (not yet tested on a real printer), built by
`.github/workflows/flatpak.yml` and attached to the releases `flatpak-<app>-<version>` of this repository
(and, where a bundle is small enough to be copied, to the app's own release). They are **not** on Flathub:
Flathub does not accept AI-assisted manifests, so these manifests are for our own bundles only.

## Install

```sh
# once: Flathub as the source of the runtime (org.freedesktop.Platform)
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo

sha256sum -c SHA256SUMS                                   # next to the bundle in the release
flatpak install --user ./axross-amp-0.18.0-x86_64.flatpak
flatpak run io.github.c0decave.axross-amp
```

| App | ID | Release |
|---|---|---|
| axross-amp | `io.github.c0decave.axross-amp` | [flatpak-axross-amp-*](https://github.com/c0decave/axross-packaging/releases?q=flatpak-axross-amp) |
| axross-markdown | `io.github.c0decave.axross-markdown` | [flatpak-axross-markdown-*](https://github.com/c0decave/axross-packaging/releases?q=flatpak-axross-markdown) |
| axross | `io.github.c0decave.axross` | [flatpak-axross-*](https://github.com/c0decave/axross-packaging/releases?q=flatpak-axross-0) |
| axross-notepad | `io.github.c0decave.axross-notepad` | [flatpak-axross-notepad-*](https://github.com/c0decave/axross-packaging/releases?q=flatpak-axross-notepad) |
| axross-printer | `io.github.c0decave.axross-printer` | [flatpak-axross-printer-*](https://github.com/c0decave/axross-packaging/releases?q=flatpak-axross-printer) |

- **No automatic updates:** install the next bundle the same way (`flatpak install` replaces the old version).
  Remove with `flatpak uninstall io.github.c0decave.<app>`.
- **Permissions** (`flatpak info --show-permissions <id>`): axross-amp: network, sound, Bluetooth (BlueZ), Music and
  Downloads read-only; axross-markdown: no network, home read-only; axross-notepad: home, no network (its update check cannot work there); axross-printer: network,
  home and devices (USB printers); axross: network, home, `/media`, `/mnt`, the SSH
  agent and the keyring. Widen or narrow them with `flatpak override --user`.
- **Limits of the sandbox:** axross cannot mount NFS/iSCSI/FUSE, use `pkexec` or reach USB devices (ADB);
  axross-amp's Mixer tab needs `pactl`, which the runtime does not have. Use the .deb/.rpm for those.

## How they are built

`flatpak/io.github.c0decave.<app>.yml` runs `common/stage.sh` with the prefix `/app`: the same sha256-pinned upstream
release and hash-pinned Python lock as the .deb/.rpm. The runtime is `org.freedesktop.Platform` of `runtime.env`
(branch and commits pinned). Local build: `flatpak/build-bundle.sh <app>`, test: `flatpak/test-bundle.sh <app> <bundle>`.
The bundles' `SHA256SUMS` are plain sha256 lists; they are not signed with the release keys of the apps.
