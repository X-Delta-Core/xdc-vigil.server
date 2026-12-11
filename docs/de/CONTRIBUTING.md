<p align="right">
<a href="../../CONTRIBUTING.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/CONTRIBUTING.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/CONTRIBUTING.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<img src="../assets/v1/lang-de-on.svg" height="30" alt="Deutsch (diese Seite)"/>
</p>

<img src="../assets/v1/page-contributing-de.svg" width="100%" alt="XDC Vigil · Mitwirken — eine Verbesserung vorschlagen. Flutter und Rust, Signaturen, das CLA und die Prüfung durch den Autor."/>

# Zu Vigil beitragen

Der Code ist für alle öffentlich lesbar und nutzbar, aber **nichts wird ohne Zustimmung des Autors übernommen**. Danke, dass du helfen willst.

## So funktioniert es

1. **Forke** das Repository und lege deinen Branch an.
2. Öffne einen **Pull Request** nach `main`, mit einer klaren Beschreibung, was sich ändert und warum.
3. **Unterschreibe das CLA** (einmal): Schreibe in deinem ersten Pull Request einen Kommentar, dass du das [CLA](CLA.md) gelesen hast und ihm zustimmst.
4. Die Prüfungen laufen automatisch auf GitHub und müssen bestehen: der Rust-Kern (clippy und Tests), die Flutter-App (Bindings, `flutter analyze`, `flutter test` und Debug-Builds für Windows, Android, iOS und macOS), die Vektoren zur Gegenprüfung (Kopplung und Updates) und die Dateisignaturen.
5. Der PR bleibt **offen**: Der Autor (`@Leonwardo`) prüft ihn, kann Änderungen verlangen und entscheidet als Einziger über Annahme oder Ablehnung.

## Bedingungen

- Du bestätigst, dass der Code von dir ist, und akzeptierst das [CLA](CLA.md) und **Abschnitt 4 der [Lizenz](../../LICENSE)**: X Delta Core darf deinen Beitrag als Teil von Vigil nutzen, verändern und neu lizenzieren. Die Urheberschaft bleibt bei dir.
- Entferne oder ändere die `XDC-SIG`-Zeilen am Anfang der Dateien nicht. Neue Dateien erhalten ihre mit `python scripts/sign.py`.
- Sicherheit: Öffne für eine Sicherheitslücke nie ein öffentliches Issue. Siehe [SECURITY.md](SECURITY.md).
- Das Kopplungsprotokoll ist ein Vertrag mit [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) ([`docs/vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) im Keel-Repository, auf Englisch). Eine Änderung daran wird nie nur hier gemacht: Sie erhöht die Protokollversion und landet in beiden Repositories gemeinsam.
- Alles, was Vertrauen berührt (Schlüssel, Kopplung, Signaturen, Speicherung), gehört nach `core/`, in Rust, mit Tests. Die UI entscheidet nie, ob einem Server vertraut wird.
- Keine neuen Abhängigkeiten ohne vorherige Diskussion, vor allem nicht in `core/`.
- Dokumentation: Die englischen Dateien sind die Referenz; Übersetzungen kommen nach `docs/<language>/`.

## Entwicklung

Du brauchst **Rust** (stable, 1.75 oder neuer), **Python 3.11+** mit dem Paket `cryptography` (für das Signaturskript und die Testvektoren) und, für die Apps, das **Flutter SDK 3.29 oder neuer** (Dart 3.7), `flutter_rust_bridge_codegen` **2.11.1** (`cargo install flutter_rust_bridge_codegen --version 2.11.1 --locked`) sowie die Toolchain jeder Plattform, für die du baust: Xcode und CocoaPods unter macOS (die iOS-App braucht iOS 15.5 oder neuer), Visual Studio mit dem C++-Workload unter Windows, Android Studio und das NDK für Android. Aktiviere unter Windows den **Entwicklermodus** (`start ms-settings:developers`): Flutter-Plugins brauchen symbolische Links.

```bash
git clone https://github.com/X-Delta-Core/xdc-vigil.server.git && cd xdc-vigil.server

# Shared core
cargo test --manifest-path core/Cargo.toml                          # with the HTTPS transport
cargo test --manifest-path core/Cargo.toml --no-default-features    # pure logic, mock transport

# Cross-check vectors (reference implementation in Python)
pip install cryptography
python tools/gen_vectors.py --check
python tools/gen_update_vector.py --check                           # update signature, same as scripts/release.py
python tools/gen_account_vectors.py --check                         # Vigil-Konto (nur Spezifikation; seit 0.2.0 nutzen weder die Kerntests noch die CI sie)

# Signatures
python scripts/sign.py            # adds the XDC-SIG line to new files
python scripts/sign.py --check    # only verifies, as the CI does
```

Die Flutter-App liegt in `app/` und erreicht den Kern über `flutter_rust_bridge` (das Bridge-Crate ist `app/rust`, auf dieselbe Bridge-Version festgelegt wie der Codegenerator). Die generierten Bindings werden nicht committet; der Rust-Build-Hook (`app/rust_builder`, Cargokit) schon. Nach einem frischen Klon:

1. Führe im Wurzelverzeichnis des Repositorys `scripts/codegen.ps1` (Windows) oder `sh scripts/codegen.sh` (macOS, Linux) aus, um die Bindings zu erzeugen.
2. In `app/`: `flutter run -d macos`, `-d windows` oder ein Android-Gerät.

Nach einer Änderung an der Rust-API in `app/rust/src/api/` führe das Codegen-Skript erneut aus. Die App hat seit 0.2.0 kein Vigil-Konto; `--dart-define=VIGIL_DEMO=true` startet sie mit Demodaten (falsche `demo-*.example`-Server, kein Netzwerk). Mehr Details, auch dazu, wie Releases gebaut und signiert werden, stehen in `app/README.md`.

### Releases (nur der Autor)

Ein Release wird veröffentlicht, indem ein Tag `vX.Y.Z` gepusht wird, der gleich `version:` in `app/pubspec.yaml` und `appVersion` in `app/lib/version.dart` ist. Der Workflow `Release` baut die Assets für Windows, macOS und Android, signiert das Update-Manifest mit dem Release-Schlüssel (`python scripts/release.py sign`), prüft die Signatur gegen den in die App eingebauten Schlüssel und veröffentlicht das GitHub Release. Er bricht ab, wenn in `core/src/update.rs` kein Release-Schlüssel gepinnt ist. Unabhängig davon veröffentlicht jeder Push auf `main`, der `app/`, `core/` oder die Workflows berührt, automatisch ein Prototyp-Release (`v<version>-proto.<run>`), mit dem Release-Schlüssel signiert, wenn das Secret existiert; nur die neuesten fünf bleiben erhalten. Zum Schlüssel siehe [SECURITY.md](SECURITY.md#release-key).

| Ordner | Was er enthält |
|---|---|
| `core/` | `vigil-core`, der Sicherheitskern in Rust: QR-Parsing, Kopplung, Schlüssel, signierte Anfragen, der Keel-Client, Prüfung von Updates, Tests und Vektoren |
| `app/` | Die Flutter-App (Dart), ihr Rust-Bridge-Crate (`app/rust`), der Cargokit-Build-Hook (`app/rust_builder`) und die Maschinenfotos (`app/assets/servers`) |
| `native/` | Plattformcode, den Flutter nicht abdeckt: das Notch-Fenster und das Symbol im Infobereich von Windows, in den Windows-Runner kompiliert (siehe `native/README.md`). Unter macOS ist das Notch-Fenster `app/macos/Runner/MainFlutterWindow.swift`; die Oberfläche am Computer selbst ist Flutter, in `app/lib/desktop/` |
| `tools/` | Die Referenzimplementierung in Python und die Vektorgeneratoren |
| `scripts/` | `sign.py`, `release.py` (Release-Schlüssel und Update-Manifest) und die Codegen-Skripte |
| `docs/` | PRD, Architektur, Design-System, Übersetzungen und die Grafiken des README |
| `.github/` | Die automatischen Prüfungen und der Release-Workflow (`workflows/`) |

### Grafiken der Dokumentation

Die Bilder des README werden erzeugt, nicht von Hand gezeichnet:

| Werkzeug | Was es tut |
|---|---|
| `python docs/assets/tools/build_docs_assets.py` | Schreibt die animierten SVG-Karten (Header, Buttons, Sprachumschalter, Abschnittstitel, Konzeptansichten, Kopplungs- und Architekturdiagramme, Tafeln des Design-Systems, Footer) nach `docs/assets/v1/`, in jeder Sprache der Dokumentation, und validiert jede als XML. Die englischen und europäisch-portugiesischen Texte stehen im Skript; die anderen Sprachen stehen in `docs/assets/tools/i18n/` |

Wenn sich die Grafiken ändern, erhöhe `VERSION` im Generator (`v1` → `v2`) und passe die Pfade in den `.md`-Dateien an, damit kein Browser und kein Bild-Cache von GitHub die alte Version zeigt.

Der Autor ist nicht verpflichtet, einen Beitrag anzunehmen.

<img src="../assets/v1/footer-de.svg" width="100%" alt="XDC Vigil von X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
