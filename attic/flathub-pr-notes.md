# Flathub submission notes (facts for the PR text - the PR text itself must be written by the human)

Flathub's policy (from knowledge, verify at docs.flathub.org/docs/for-app-authors/requirements): no
AI-generated or AI-assisted manifests, PR descriptions, commit messages or review replies; AI agents must
not open or automate submission PRs. The drafts in this folder are therefore a *checklist and a starting
point*; the person submitting should retype / rewrite the manifest and write the PR text themselves.

Submission: fork github.com/flathub/flathub, branch from `new-pr`, add the files of ONE app in a
folder-less PR (manifest `<app-id>.yaml`, the generated sources, `flathub.json` if needed), open a PR
against `new-pr` titled `Add <app-id>`, fill in the template. Review is by Flathub volunteers; the bot
builds it. After acceptance flathub/<app-id> is created and you get write access there.

Facts for the permissions justification
- axross: network = the product (remote protocols). filesystem=home (+ /media, /run/media, /mnt) = a file
  manager. secrets talk-name = stored passwords through the keyring. ssh-auth = SFTP with the agent.
  Not requested: host, device=all, system bus, flatpak-spawn.
- axross-amp: network = internet radio; own-name MPRIS = media keys; system-talk-name org.bluez = the
  Bluetooth tab; xdg-music/download read-only = the library; pulseaudio = playback; dri = wgpu.
- axross-markdown: no network, no filesystem (portal only).
- All three: update checks are switched off by the manifest (env var); the updater cannot replace
  files anyway (read-only /app, and not a frozen binary).
- Licences: sources Apache-2.0. axross and axross-markdown use PyQt6 (GPL-3.0-only or commercial) from the
  PyQt BaseApp: the Flatpak as a whole is then GPL-3.0 terms; say so in the metainfo/PR.
- App IDs: io.github.c0decave.axross, io.github.c0decave.axross-amp, io.github.c0decave.axross-markdown
  (hyphen -> underscore is a guess to be checked with flatpak-builder-lint; the ID is permanent).
- Screenshots must be reachable at the tag URLs used in the metainfo; Flathub wants a verified
  developer/app-id (io.github.* is verified through the GitHub login).
