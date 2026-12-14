# Flathub: Anleitung zum selbst Einreichen (axross, axross-markdown, axross-amp)

Stand: 2026-11-28. Diese Anleitung ist für **dich** geschrieben, nicht für einen Agenten. Flathub verbietet KI-erzeugte
oder KI-unterstützte Manifeste und KI-geöffnete oder KI-formulierte Einreichungs-PRs (Quelle:
<https://docs.flathub.org/docs/for-app-authors/requirements#generative-ai-policy> und `AGENTS.md` im Repo
`flathub/flathub`). Deshalb liegt hier **kein** einreichbares Manifest, sondern:

- ein Faktenblatt (App-IDs, Runtimes, Berechtigungen mit Begründung, alle Quellen mit URL und sha256),
- die Anforderungen an Metainfo und Screenshots und die Review-Checkliste von Flathub,
- die genauen Schritte bis zum Pull Request.

Die Dateien in `flathub/reference-only-write-your-own/` sind **nur zur Orientierung** (Entwürfe eines früheren Agenten,
KI-erzeugt, teils veraltet: amp steht dort noch auf 0.17.0). Sie dürfen nicht in den PR kopiert werden. Schreib das
Manifest selbst, mit eigenen Worten und eigener Struktur, und lass es von `flatpak-builder-lint` prüfen.

---

## 0. Befunde, die du vor dem Start kennen musst

1. **App-ID mit Bindestrich, nicht Unterstrich.** Die Regel (Requirements, "Application ID"): Bindestriche sind nur in der
   *letzten* Komponente erlaubt; bei `io.github.<user>.<repo>` wird die Repo-URL aus der letzten Komponente **unverändert**
   gebildet und muss erreichbar sein. Die richtigen IDs sind deshalb
   `io.github.c0decave.axross`, `io.github.c0decave.axross-amp` und `io.github.c0decave.axross-markdown`.
   (Die älteren Entwürfe hatten `axross_amp` / `axross_markdown`: falsch, die Repo-URL würde nicht stimmen.) Die ID ist
   dauerhaft; eine Umbenennung heißt neu einreichen. Alle Metadaten in diesem Repo sind schon auf diese IDs umgestellt.
2. **Alter der Projekte.** Flathub lehnt "Applications that have only existed for a very short period of time" in der Regel ab
   (Abschnitt "Insufficient development history": nachhaltige Commit-Historie, getaggte Releases, belegte Nutzung).
   `c0decave/axross` besteht seit 2026-06-10 (20 Releases). `c0decave/axross-amp` und `c0decave/axross-markdown` wurden am
   **2026-11-19** angelegt, sind also neun Tage alt. Realistisch: **axross zuerst**, die beiden anderen später, oder gleich
   mit der Begründung im PR (Programme sind Abspaltungen aus axross, dessen Historie älter ist). Das ist eine Ermessens-
   entscheidung der Reviewer.
3. **Dateimanager.** "Development tools, file managers, terminals, IDEs with a broad scope" werden nur angenommen, wenn
   sie **von den Upstream-Entwicklern** eingereicht werden und Upstream Flatpak ausdrücklich unterstützt. Du bist
   Upstream: im PR-Template die Zeile "I am an author/developer/upstream contributor" stehen lassen, und im PR sagen, dass du
   Flatpak-Support zusagst. Rechne bei axross mit Rückfragen zu `--filesystem=home` (siehe 2.1).
4. **KI-Offenlegung.** Das PR-Template verlangt: "I have disclosed any AI-generated material included in the application or
   its Flathub packaging ... Affected parts and approximate extent". Betroffen und zu nennen (nach bestem Wissen, prüfe das
   selbst gegen deine Git-Historie): die Metainfo- und Desktop-Dateien unter `packaging/linux/` (aus dem Upstream-Patch
   `*-0001-distribution-packaging.patch`, vom Agenten geschrieben; für axross seit 0.15.186 im Repo) sowie jede weitere KI-erzeugte
   Datei oder Code in den Anwendungs-Repos, die du kennst. Manifest und PR-Text müssen frei von KI-Material sein, auch
   wenn du es offenlegst.
5. **Metainfo und Desktop-Datei gehören in das Upstream-Repo, nicht in den PR.** Flathub: "These metadata files must be
   integrated in the upstream project. Please do not include a copy in the submission pull request". Der Upstream-Patch
   (`upstream-patches/`) muss also **zuerst** in den App-Repos gelandet und getaggt sein; das Manifest baut dann aus dem
   getaggten Quellbaum und installiert `packaging/linux/<ID>.metainfo.xml` und `.desktop` von dort.
6. **Video im PR.** Das Template verlangt "Please attach a video showcasing the application on Linux using the Flatpak".
   Nimm ein kurzes Bildschirmvideo von der gebauten Flatpak-Version auf.
7. **Konfigurationspfade der Programme (echter Befund, kein Flathub-Thema allein):**
   - `axross` und `axross-amp` legen ihren Zustand unter `Path.home()/.config/axross/` ab (amp: `dirs::home_dir()`), sie
     beachten `XDG_CONFIG_HOME` **nicht**. In einem Flatpak ohne `--filesystem=home` geht das ins Leere (die Daten
     landen nicht in `~/.var/app/<ID>/config`). Für axross ist `--filesystem=home` ohnehin nötig. Für amp: entweder upstream
     auf `XDG_CONFIG_HOME` umstellen (empfohlen, wie axross-markdown es schon tut: `markdown_settings.py`) oder
     `--filesystem=xdg-config/axross:create` verlangen (die Reviewer werden fragen).
   - amp meldet sich bei MPRIS als `org.mpris.MediaPlayer2.axross_amp` (`src/mpris.rs`). Flatpak vergibt automatisch nur
     `org.mpris.MediaPlayer2.<Flatpak-ID>`; ein anderer Name braucht `--own-name=...` mit Begründung. Sauberer:
     upstream den Namen aus `FLATPAK_ID` bilden, wenn gesetzt.
8. **Runtimes sind EOL-sensibel.** Es muss die *neueste* Runtime zum Zeitpunkt der Einreichung sein. Stand heute (GitHub-Repos
   von Flathub geprüft): `org.freedesktop.Sdk.Extension.rust-stable` hat Branches bis **26.08**; die PyQt-BaseApp
   (`com.riverbankcomputing.PyQt.BaseApp`) hat Branches bis **6.11** (baut PyQt6 6.11.0, passend zu `PyQt6<6.12` im
   Projekt). Prüfe am Einreichungstag auf <https://flathub.org> (von der Sandbox aus nicht erreichbar) die jeweils
   aktuelle Version.

---

## 1. Faktenblatt

### 1.1 Gemeinsam

| | |
|---|---|
| Entwickler / Vendor | c0decave (`<developer id="io.github.c0decave">`) |
| ID-Verifizierung | `io.github.*`: über den GitHub-Login im Flathub-Entwicklerportal nach der Annahme |
| Metainfo-Lizenz | CC0-1.0 |
| Update-Prüfung | in Flatpak abschalten: `--env=AXROSS_NO_UPDATE_CHECK=1`, `--env=AXROSS_MARKDOWN_NO_UPDATE_CHECK=1`, `--env=AXROSS_AMP_NO_UPDATE_CHECK=1` (Flathub aktualisiert; Selbst-Update gibt es in der Sandbox ohnehin nicht). Die Marker-Datei aus dem Upstream-Patch (`/etc/<app>/no-update-check`) gilt im Flatpak nicht (kein `/etc` des Pakets), die Umgebungsvariable schon. |
| Screenshots | siehe Abschnitt 3 |
| Architekturen | Flathub baut x86_64 und aarch64; ist ein Programm nur auf einer lauffähig, `flathub.json` neben das Manifest legen |
| Lizenztexte | müssen nach `$FLATPAK_DEST/share/licenses/$FLATPAK_ID/` installiert werden (LICENSE, NOTICE, THIRD_PARTY_LICENSES) |

### 1.2 axross  `io.github.c0decave.axross`

| | |
|---|---|
| Name / Summary | Axross / (Metainfo hat 70 Zeichen; Flathub-Qualitätsrichtlinie wünscht 10 bis 25, maximal 35) |
| Version | 0.15.189, Tag `v0.15.189`, Commit `210b34235423e7ab784a16d3c5565f861570d311` |
| Quelle (Release-Tarball) | <https://github.com/c0decave/axross/releases/download/v0.15.189/axross-0.15.189.tar.gz>, sha256 `dac1ee2fa549cbd69a5028fc008725e07d0f5e25f51eff640f8acce7a6a75842` |
| Lizenz | Quelle Apache-2.0; PyQt6 ist GPL-3.0 oder kommerziell, das Flatpak als Ganzes also unter GPL-3.0-Bedingungen: im Metainfo `Apache-2.0 AND GPL-3.0-only` erwägen und im PR erwähnen |
| Runtime | `org.kde.Platform` 6.11, `org.kde.Sdk` 6.11, Base-App `com.riverbankcomputing.PyQt.BaseApp` 6.11 (liefert PyQt6 6.11.0 mit QtPdf; PyQt6, PyQt6-Qt6, PyQt6-sip **nicht** als Pip-Abhängigkeit aufführen) |
| Python in der Runtime | vermutlich 3.13 (KDE 6.11 baut auf Freedesktop 25.08) **prüfen**; entscheidend für die Wheels |
| Start | Befehl `axross` (Entry-Point `axross.cli:main`); Konsolenskript wird vom pip-Install erzeugt |
| Desktop / Metainfo / Icon | aus dem getaggten Quellbaum (nach dem Upstream-Patch): `packaging/linux/io.github.c0decave.axross.desktop`, `.metainfo.xml`; Icon `resources/logo/axross-logo.svg` nach `share/icons/hicolor/scalable/apps/io.github.c0decave.axross.svg` |
| Build | `pip install --no-index --no-deps --no-build-isolation .` mit vorab bereitgestellten Quellen; der Build-Backend-Floor (`setuptools>=84.1.0`) steht in `pyproject.toml`, Flathub baut offline: setuptools muss als Quelle im Manifest stehen |
| Python-Abhängigkeiten | Tabelle `facts/axross-python-sources.tsv` (75 Pakete, sdist- und Wheel-URL mit sha256), Eingabedatei `facts/axross-requirements-without-pyqt.txt`. Reine Quell-Builds von cryptography, pillow, pynacl, bcrypt, cffi, numpy, psycopg-binary, pymongo, rpds-py, py7zr-Abhängigkeiten usw. verlangen Rust/C-Toolchains; Reviewer akzeptieren oft Wheels von PyPI nur mit Begründung (Regel "Building from source"): mit Reibung rechnen, ggf. die schweren optionalen Backends weglassen |
| Weglassbar (wie bei axross-slim) | Google/Dropbox/Azure/OneDrive, WinRM, WMI, Exchange, SNMP, Chat, Sprache, sift |

Berechtigungen (`finish-args`) und die Begründung für den PR-Text, den du selbst formulierst:

| Berechtigung | Grund |
|---|---|
| `--share=network` | Der Produktkern: SFTP, SCP, FTP, SMB, WebDAV, S3 usw. |
| `--share=ipc`, `--socket=wayland`, `--socket=fallback-x11` | Qt-Fenster (Linter: X11 braucht `--share=ipc`; nicht `x11` und `fallback-x11` zugleich) |
| `--device=dri` | OpenGL für Qt und Medien-Wiedergabe |
| `--socket=pulseaudio` | Medien-Player und Viewer mit Ton |
| `--socket=ssh-auth` | SFTP mit dem SSH-Agenten des Nutzers |
| `--talk-name=org.freedesktop.secrets` | gespeicherte Passwörter im Schlüsselbund (korrekt klein geschrieben, der Linter prüft das) |
| `--filesystem=home` | Es ist ein Dateimanager: die Dateien des Nutzers sind der Zweck. Zusätzlich `--filesystem=/run/media` (Linter-Hinweis zu `/media` prüfen) und `/mnt`. Portale reichen nicht: Dateimanager arbeiten mit ganzen Verzeichnisbäumen und Zustand unter `~/.config/axross` |
| nicht verlangt | `host`, `device=all`, `flatpak-spawn`, System-Bus |

Im Sandkasten **nicht** möglich: NFS-/iSCSI-Mounts, FUSE, `pkexec` ("Open as root"), ADB über USB (dafür gäbe es
`--device=usb` ab Flatpak 1.16 mit `--require-version`; die Reviewer fragen nach). Das gehört in die Beschreibung
(Metainfo) und in den PR.

### 1.3 axross-markdown  `io.github.c0decave.axross-markdown`

| | |
|---|---|
| Name / Summary | axross Markdown / "A Markdown viewer with an outline and themes - shown, never run" (zu lang, siehe oben) |
| Version | 0.17.5, Tag `v0.17.5`, Commit `dcc3f0e904749c13d371acddbbd2a5bd07038eb4` |
| Quelle | <https://github.com/c0decave/axross-markdown/releases/download/v0.17.5/axross_markdown-0.17.5.tar.gz>, sha256 `dcbbce8d60178855229f4f41dc99abe0b2e6f5c5657f0056bda41363aa5a3f80` |
| Lizenz | wie axross (Apache-2.0 Quelle, PyQt6 GPL-3.0) |
| Runtime | wie axross: KDE 6.11 + PyQt BaseApp 6.11 |
| Start | `axross-markdown` (GUI), `axross-mdcat` (Terminal; ein Konsolenprogramm als zweiter Befehl ist unproblematisch, solange die App ein GUI ist) |
| Abhängigkeiten | `facts/axross-markdown-python-sources.tsv` (6 Pakete ohne PyQt: linkify-it-py, markdown-it-py, mdit-py-plugins, mdurl, pillow, pygments) |
| Besonderheit | enthält eine Kopie der axross-Kernmodule (`src/axross_markdown/_ax/`), ist aber eigenständig |
| Icons | PNG 16 bis 512 in `packaging/icons/` (kein SVG); Flathub wünscht SVG oder PNG mindestens 256x256: vorhanden |

Berechtigungen: `--socket=wayland`, `--socket=fallback-x11`, `--share=ipc`, `--device=dri` (falls Qt es braucht; erst ohne testen).
**Kein Netz, kein Dateisystem**: Dateien kommen über das Datei-Auswahl-Portal oder als Argument. Das Programm lädt nichts aus
dem Netz (eigene Aussage der Metainfo).

### 1.4 axross-amp  `io.github.c0decave.axross-amp`

| | |
|---|---|
| Name / Summary | axross-amp (Qualitätsrichtlinie: keine Kleinschreibung/Bindestrich im Namen; "Axross Amp" wäre konform, ist aber eine Namensentscheidung) |
| Version | 0.17.5, Tag `v0.17.5`, Commit `d5b022cb9229f5e638a242417fd981413ec77c6e` |
| Quelle | Git-Tag (kein Quell-Release-Asset); Archiv <https://github.com/c0decave/axross-amp/archive/refs/tags/v0.17.5.tar.gz>, sha256 `4346543e49f71160a8a5ae9ba3304504694c3fc4b95474f5e18d7c47803ce036` (von GitHub erzeugt, kann sich ändern: besser `type: git` mit `tag` und `commit`) |
| Lizenz | Apache-2.0; Crates u. a. MIT, MPL-2.0, Unicode-3.0, OFL-1.1, Ubuntu-font-1.0 (eingebettete Schriften), Details `THIRD_PARTY_LICENSES.md` |
| Runtime | `org.freedesktop.Platform` / `org.freedesktop.Sdk` (neueste, 26.08 laut Extension-Branches) plus `org.freedesktop.Sdk.Extension.rust-stable`; **rustc >= 1.95** nötig (egui/eframe 0.37), das ist bei der Extension zu prüfen (`rustc --version` im Build-Log) |
| Crates | `facts/axross-amp-crates-v0.17.5.tsv` (516 Crates mit crates.io-URL und sha256 aus `Cargo.lock`) |
| Quellgenerator | `flatpak-cargo-generator.py` aus <https://github.com/flatpak/flatpak-builder-tools> (siehe 2) |
| Build | `cargo build --release --offline --no-default-features --features system-certs` (Distributions-Build laut upstream `PACKAGING.md`: ohne Update-Prüfung, System-libopus der Runtime, System-Zertifikate), wgpu/egui/cpal/symphonia |
| Laufzeit-Bibliotheken per dlopen | Vulkan, Wayland, X11, xkbcommon: die Runtime stellt sie (`--device=dri`) |
| Desktop / Metainfo / Icon | `packaging/linux/io.github.c0decave.axross-amp.{desktop,metainfo.xml}` (Upstream-Patch), `packaging/axross-amp.svg` |
| Wayland-`app_id` | amp setzt `axross-amp`, nicht die ID: `StartupWMClass=axross-amp` ist gesetzt; sauberer upstream auf die Flatpak-ID umstellen |

Berechtigungen:

| Berechtigung | Grund |
|---|---|
| `--share=network` | Internetradio, Dateien von Webservern |
| `--socket=pulseaudio` | Wiedergabe und Mixer-Tab (PipeWire spricht das PulseAudio-Protokoll) |
| `--device=dri` | wgpu (Vulkan/GL) für die Visualisierungen |
| `--socket=wayland`, `--socket=fallback-x11`, `--share=ipc` | Fenster |
| `--own-name=org.mpris.MediaPlayer2.axross_amp` | Medientasten (MPRIS), siehe Befund 7: besser den Namen aus der Flatpak-ID bilden, dann entfällt die Berechtigung |
| `--system-talk-name=org.bluez` | Bluetooth-Tab (Kopplungs-Agent im Sandkasten **testen**) |
| `--filesystem=xdg-music:ro`, `xdg-download:ro` | die Bibliothek; andere Dateien über das Datei-Portal |
| Zustandsverzeichnis | Befund 7: `~/.config/axross` |
| Mixer-Tab | braucht `pactl` (in der Runtime vielleicht nicht vorhanden: testen) |

---

## 2. Quellen-Dateien selbst erzeugen (mit den offiziellen Werkzeugen)

Die vorhandenen `cargo-sources.json` und `python3-requirements.json` in `reference-only-write-your-own/` sind **veraltet**
(amp 0.17.0, Python-Pins aus einem ungeprüften `uv pip compile`). Erzeuge sie neu, am Tag der Einreichung, mit den
offiziellen Generatoren (<https://github.com/flatpak/flatpak-builder-tools>) und prüfe sie gegen die Tabellen in `facts/`:

```sh
git clone https://github.com/flatpak/flatpak-builder-tools && cd flatpak-builder-tools

# axross-amp (Rust): Cargo.lock des Tags
curl -fsSLO https://raw.githubusercontent.com/c0decave/axross-amp/v0.17.5/Cargo.lock
python3 cargo/flatpak-cargo-generator.py Cargo.lock -o cargo-sources.json
#   Vergleich: jede URL und sha256 muss in facts/axross-amp-crates-v0.17.5.tsv stehen (516 Crates)

# axross / axross-markdown (Python): exakte Pins, ohne PyQt6
#   Eingabe: facts/axross-requirements-without-pyqt.txt (bzw. ...markdown...)
python3 pip/flatpak-pip-generator --help        # Aufruf und Runtime-Angabe der aktuellen Version prüfen
```

Hinweise:

- Das Python-Modul muss zur **Python-Version der Runtime** passen (vermutlich 3.13). Reine Python-Pakete aus der sdist, native
  Pakete wenn möglich aus der sdist bauen (Flathub verlangt Quell-Builds, Wheels nur mit Begründung).
- Die Pins stammen aus dem von Upstream geprüften, gehashten `build/requirements-bundle.txt` (axross) und
  `requirements.lock.txt` (markdown), nicht aus einer neuen Auflösung. Neu auflösen erzeugt ungeprüfte Versionen.
- `adb-shell`, `fusepy`, `manuf` gibt es auf PyPI nur als sdist (reines Python); sie brauchen `setuptools` als
  Build-Quelle im Manifest.
- `backports-zstd` ist nur für Python < 3.14 nötig (Marker im Lock); mit Python 3.13 in der Runtime wird es gebraucht.
- Generierte Quelldateien sind laut Flathub-Regeln erlaubt (Sub-Manifeste "only when generated using an external tooling").

---

## 3. Metainfo und Screenshots

Die Metainfo-Dateien liegen als Upstream-Quelle in `<app>/metadata/` (und im Patch `upstream-patches/`). Prüfen:

```sh
flatpak install -y flathub org.flatpak.Builder
flatpak run --command=flatpak-builder-lint org.flatpak.Builder appstream <ID>.metainfo.xml
```

Anforderungen (MetaInfo guidelines, "Quality guidelines") und der Stand der Dateien:

| Anforderung | Stand |
|---|---|
| Dateiname `<ID>.metainfo.xml`, `<id>` identisch mit Flatpak-ID, Typ `desktop-application` | ja |
| `metadata_license` (CC0-1.0), `project_license` als SPDX-Ausdruck | ja; Lizenz-Ausdruck für das Flatpak (GPL-3.0 durch PyQt6) entscheiden |
| `developer` mit `id` und `name` | ja (`io.github.c0decave`) |
| `launchable type="desktop-id"`, Desktop-Datei mit `Exec`, `Icon`, `Terminal=false` | ja |
| `url type="homepage"` mindestens, besser Bugtracker, vcs-browser | ja |
| `content_rating type="oars-1.1"` mit passenden Angaben (<https://hughsie.github.io/oars/>) | leeres Element = "alle Altersstufen"; amp: Blitz-Hinweis der Visualisierungen bedenken; selbst durchgehen |
| Screenshots: mindestens einer, `type="default"` zuerst, Links auf **Tag oder Commit**, nicht auf Branch | ja (Tags `v0.15.189`, `v0.17.5`, `v0.17.5`); alle URLs liefern HTTP 200 |
| Screenshot-Qualität | Nur Fensterbild mit nativer Dekoration, Schatten und runden Ecken, unter Linux, Standard-Einstellungen, Fenster nicht maximiert, **höchstens 1000x700 (HiDPI 2000x1400)**, jeder mit einem Satz Beschriftung ohne Punkt. Aktuelle Größen: axross 1600x1000, 1437x900, 1180x760; markdown 1180x760 (2x); amp 620x834, 620x1074, **1316x2072** (zu groß, ist ein Sammelbild). Neu aufnehmen oder verkleinern; Reviewer sehen die Dateien |
| `releases` mit Datum (nicht in der Zukunft), Reihenfolge neu nach alt, Beschreibung, `url type="details"` | ja |
| `branding` mit Hell-/Dunkel-Primärfarbe (Qualitätsrichtlinie, nicht Pflicht) | **fehlt**: `<branding><color type="primary" scheme_preference="light">…</color>…` (Vorschau: <https://docs.flathub.org/banner-preview>) |
| Name kurz (< 15 Zeichen ideal), ohne Zusatz, ohne Sonderformatierung | "axross-amp" in Kleinschreibung mit Bindestrich widerspricht der Richtlinie; "axross Markdown" ok |
| Summary 10 bis 25 Zeichen (max. 35), ohne Artikel, ohne Fachbegriffe, ohne Punkt | alle drei zu lang und zu technisch: kürzen, z. B. Verben im Imperativ |
| Description ausführlicher als die Summary, kein Wiederholen | ja |
| Icon: SVG oder PNG >= 256x256, quadratisch, ohne eingebackene Schatten | axross und amp SVG, markdown PNG 256/512 |
| Übersetzungen | nur Englisch nötig; "complete English localisation" |

Hinweis der Flathub-Doku: Screenshots erscheinen **nicht** in Test-Builds, erst nach dem Merge.

---

## 4. Die Review-Anforderungen von Flathub als Checkliste

Gelesen aus <https://docs.flathub.org/docs/for-app-authors/requirements> (Stand heute). Jede Zeile vor dem PR abhaken.

- [ ] Funktionsfähig, kein Konsolenprogramm, mehr als ein dünner Wrapper, kein reines Tray-Programm.
- [ ] Datei-Manager-Regel erfüllt: von Upstream selbst eingereicht, Flatpak-Support zugesagt.
- [ ] Kein bereits von Upstream außerhalb von Flathub angebotenes Flatpak (sonst Ablehnung).
- [ ] Keine EOL-Runtime, EOL-Extension oder EOL-Base-App; **neueste** Runtime-Version.
- [ ] Entwicklungshistorie: getaggte Releases, laufende Pflege, Nachweis der Nutzung (siehe Befund 2).
- [ ] App-ID nach Regel (3 bis 5 Komponenten, nur `[A-Za-z0-9_]`, Bindestrich nur in der letzten, `io.github.` mit mindestens 4 Komponenten, Repo-URL erreichbar, ID = Metainfo-`id`, endet nicht auf `.desktop`).
- [ ] Lizenz im Metainfo korrekt; Lizenzdateien jedes Moduls nach `$FLATPAK_DEST/share/licenses/$FLATPAK_ID` installiert.
- [ ] Berechtigungen auf das Nötigste; wo ein Portal geht, Portal statt statischer Berechtigung; jede Berechtigung im PR begründet.
- [ ] Build ohne Netz: alle Quellen mit öffentlicher URL und Prüfsumme/Commit im Manifest; keine Binärdateien im PR; **Quell-Build** aller Komponenten (Ausnahmen nur begründet).
- [ ] Vollständige englische Lokalisierung von Oberfläche, Desktop-Datei, Metainfo.
- [ ] Keine Patches oder nur minimale, dann im PR enthalten.
- [ ] Nur stabile Releases (kein Nightly).
- [ ] Manifest auf oberster Ebene, `<ID>.yaml` (oder `.json`/`.yml`), Stil: YAML mit 2 Leerzeichen Einrückung, LF, UTF-8, abschließende Zeilenschaltung, Schlüsselreihenfolge logisch (id, runtime, runtime-version, sdk, base, command, finish-args, modules, ...). Nicht ausrichten.
- [ ] `flathub.json` nur wenn eine Architektur ausfällt.
- [ ] Abhängigkeits-Manifeste nur, wenn mit Werkzeug erzeugt (Abschnitt 2).
- [ ] Metainfo und Desktop-Datei kommen aus dem Upstream (nicht als Kopie im PR).
- [ ] Marken: Name und Icon verletzen keine Marken.
- [ ] Linter: `flatpak-builder-lint manifest <Manifest>` und `... repo repo` ohne Fehler (Ausnahmen beantragen, nur wo "granted on sufficient explanation").
- [ ] Du hast die App mit `flatpak-builder` gebaut, installiert und gestartet; Video aufgenommen.
- [ ] KI-Offenlegung ausgefüllt; weder Manifest noch PR-Text noch Antworten im Review stammen von einem KI-Werkzeug; keine KI-Reviews angefordert.

---

## 5. Schritte bis zum PR

Voraussetzungen: ein eigenes GitHub-Konto mit 2FA (nach der Annahme wird eine Einladung mit Schreibrecht für das neue Repo
verschickt, innerhalb einer Woche annehmen); `flatpak`, `flatpak-builder` bzw. `org.flatpak.Builder`; bei amp zusätzlich die
Rust-Extension.

1. **Upstream vorbereiten:** Patch `upstream-patches/<app>-0001-distribution-packaging.patch` in das App-Repo bringen (axross: erledigt, seit 0.15.186 enthalten),
   Release taggen (Metainfo-Screenshots verweisen auf den Tag).
2. **Manifest selbst schreiben** (`<ID>.yaml`), Quell-Dateien aus Abschnitt 2 daneben legen.
3. **Bauen und installieren:**

   ```sh
   flatpak install -y flathub org.flatpak.Builder
   flatpak remote-add --if-not-exists --user flathub https://dl.flathub.org/repo/flathub.flatpakrepo
   flatpak run --command=flathub-build org.flatpak.Builder --install <ID>.yaml
   flatpak run <ID>
   ```

4. **Linter:**

   ```sh
   flatpak run --command=flatpak-builder-lint org.flatpak.Builder manifest <ID>.yaml
   flatpak run --command=flatpak-builder-lint org.flatpak.Builder repo repo
   flatpak run --command=flatpak-builder-lint org.flatpak.Builder appstream <ID>.metainfo.xml
   ```

5. **Fork und Branch** (nicht den `master`-Zweig als Basis!):

   ```sh
   gh repo fork --clone flathub/flathub && cd flathub && git checkout --track origin/new-pr
   git checkout -b add-<ID> new-pr
   ```

   Oder im Browser: <https://github.com/flathub/flathub> forken und **"Copy the master branch only" abwählen**; dann
   `git clone --branch=new-pr git@github.com:<dein-name>/flathub.git && cd flathub && git checkout -b add-<ID> new-pr`.
6. **Dateien hinzufügen** (alle auf oberster Ebene, ein Programm pro PR): `<ID>.yaml`, die generierten Quell-Dateien,
   optional `flathub.json`. Commit und Push:

   ```sh
   git add <ID>.yaml cargo-sources.json   # bzw. die Python-Quelldatei
   git commit -m "Add <ID>"
   git push -u origin add-<ID>
   ```

7. **Pull Request** im Browser öffnen, **Basis `flathub/flathub`, Branch `new-pr`**, Titel exakt `Add <ID>`. Das Template nicht
   entfernen; die Punkte der Checkliste selbst ausfüllen (Kurzbeschreibung, Video, ID-Regeln, KI-Offenlegung, Upstream-Rolle).
   Den Text selbst schreiben. Die Berechtigungen einzeln begründen (Tabellen in Abschnitt 1 als Gedächtnisstütze, nicht als Text).
8. **Review:** Fragen der Freiwilligen beantworten, nicht den PR schließen, keinen `master` mergen. Wenn alles geklärt ist,
   `bot, build` als Kommentar startet einen Test-Build.
9. **Nach der Annahme:** Einladung zum neuen Repo `flathub/<ID>` annehmen (innerhalb einer Woche), Verifizierung des Entwicklers
   im Flathub-Portal (GitHub-Login), danach Updates über die App-Maintenance-Anleitung
   (<https://docs.flathub.org/docs/for-app-authors/maintenance>). Neue Releases laufen über PRs in `flathub/<ID>`, die du
   ebenfalls selbst schreibst; `x-checker-data` in den Quellen lässt den Bot Update-PRs vorschlagen (diese Bot-PRs sind von
   der KI-Regel nicht gemeint, die Einreichungen und deine eigenen Beiträge schon).

Empfohlene Reihenfolge: **axross** (Historie reicht, schwierigster Berechtigungs-Teil) oder, wenn du erst einmal eine
einfache Erfahrung willst, **axross-markdown** (keine Berechtigungen) sobald das Repo alt genug wirkt; **axross-amp** zuletzt
wegen Rust-Quellen (516 Crates), Bluetooth/MPRIS-Fragen und Alter.

---

## 6. Dateien in diesem Ordner

| Datei | Inhalt |
|---|---|
| `USER-GUIDE.md` | diese Anleitung |
| `facts/axross-amp-crates-v0.17.5.tsv` | alle Crates: Name, Version, crates.io-URL, sha256 (aus `Cargo.lock` des Tags) |
| `facts/axross-python-sources.tsv`, `facts/axross-markdown-python-sources.tsv` | je Python-Paket: sdist-URL und sha256, Wheel-URLs (cp313, x86_64 und aarch64) mit sha256 |
| `facts/*-requirements-without-pyqt.txt` | exakte Pins ohne PyQt6 als Eingabe für den Generator |
| `reference-only-write-your-own/` | veraltete KI-Entwürfe früherer Arbeit: **nur Orientierung, nicht einreichen, selbst schreiben** |
| `../tools/flathub-facts.py` | erzeugt die Tabellen in `facts/` neu |
