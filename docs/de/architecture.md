<p align="right">
<a href="../architecture.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/architecture.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/architecture.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/architecture.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/architecture.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<img src="../assets/v1/lang-de-on.svg" height="30" alt="Deutsch (diese Seite)"/>
</p>

<img src="../assets/v1/page-architecture-de.svg" width="100%" alt="XDC Vigil · Architektur — wie es gebaut ist. Flutter-UI, gemeinsamer Rust-Kern, native Shells und Bedrohungsmodell."/>

# Vigil · Architektur

Dieses Dokument beschreibt, wie Vigil gebaut ist und warum. Was Vigil leisten muss, steht in den [Produktanforderungen](prd.md); die visuelle Sprache steht im [Design-System](design-system.md). Der Vertrag auf Protokollebene mit [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) ist [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (Protokoll v1, auf Englisch) und ist maßgeblich: Wo dieses Dokument und der Vertrag sich unterscheiden, gilt der Vertrag.

## Überblick

<img src="../assets/v1/arch-overview-de.svg" width="100%" alt="Architektur von Vigil: Auf jedem Gerät hosten native Shells eine Flutter-UI, die über flutter_rust_bridge einen gemeinsamen Rust-Kern aufruft (Krypto, Kopplung, signierte Anfragen, Übergabe), mit Schlüsseln, die der Schlüsselspeicher der Plattform versiegelt; auf dem Server beantwortet das Vigil-Modul von XDC Keel signierte Anfragen."/>

Drei Schichten auf jedem Gerät:

1. **Eine Flutter-UI (Dart)** zeichnet jede Ansicht einmal für alle Plattformen. Heute (0.2.0) hat sie auf dem Smartphone drei Tabs (Frota, Alertas, Definições) mit der Serverliste, Ringen und Maschinenfotos, die Serverseite, den QR-Scanner und den Kopplungsassistenten, **Computadores** (die Verbindung zu den Computern des Nutzers), die App-Sperre und das Update-Banner. Der Computer hat die Ansicht **Adicionar com código** und die Seite **Ligar telemóvel** und zeichnet die Notch-Leiste, die Hover-Legende und die Flotten-Schublade, mit Serverseite, Análise, Definições und Kopplung darin. Die App hat kein Online-Konto.
2. **Ein gemeinsamer Rust-Kern, `vigil-core`,** enthält alles, was entscheidet, ob Vigil einem Server oder einem Update vertraut: QR-Parsing, das Kopplungstranskript und den Code, die Prüfung der Signatur von Keel, Geräteschlüssel, signierte Anfragen, die Übergabe von Smartphone an Computer samt Nachrichten der Verbindung, die Prüfung von Updates und den HTTP-Client. Die UI ruft ihn über **flutter_rust_bridge** auf. Die UI trifft nie eine Vertrauensentscheidung.
3. **Dünne native Shells** tun, was Flutter nicht kann: Sie lassen das einzige Fenster der App am Computer sich wie die Notch-Leiste verhalten (randlos, immer oben, klickdurchlässig außerhalb des Gezeichneten), dazu die Symbole im Infobereich und in der Menüleiste, das globale Tastenkürzel und den Start mit dem System. Unter Windows sind sie `native/windows/`, in den Runner eingebunden; unter macOS `app/macos/Runner/MainFlutterWindow.swift`. Der Schlüsselspeicher wird über das Plugin `flutter_secure_storage` erreicht; die biometrische Abfrage der App-Sperre auf dem Smartphone läuft über das Plugin `local_auth` (jede Aktion mit Biometrie zu bestätigen ist geplant).

Auf dem Server beantwortet das **Vigil-Modul von XDC Keel** die Kopplung und die Geräte-API unter `/api/vigil/`, führt die Liste der Geräte und ihrer Rollen, prüft jede Signatur und schreibt das Audit-Log. Im Protokoll v1 spricht das Gerät direkt mit der URL des Panels, **nur über ein privates Netzwerk** (siehe Privates Netzwerk); es gibt noch kein Relay und keinen Push.

## Aufbau des Repositorys

| Pfad | Was es ist |
|---|---|
| `core/` | `vigil-core` (Rust, `#![forbid(unsafe_code)]`). Module: `qr` (striktes Parsing von `vigil://pair`), `pairing` (Transkript, 6-stelliger Code, Anfrage und Status), `keys` (Ed25519-Schlüssel des Geräts und von Keel), `signing` (Nachricht der signierten Anfrage), `nonce` (einmalige Nonces), `time` (Uhr und Abweichung), `client` (Keel-Client über einen `Transport`-Trait), `handoff` (Übergabe von Smartphone an Computer und Nachrichten der Verbindung), `update` (signiertes Update-Manifest), `model` (API-Typen, einschließlich `server.hardware`), `b64`, `error` |
| `core/tests/` | `vectors.rs`, das den Kern gegen `vectors/vigil-v1.json` und `update-v1.json` prüft, die mit Keel geteilten Vektoren zur Gegenprüfung. `vectors/account-v1.json` ist ein Überrest des entfernten Kontos. Unit-Tests liegen neben dem Code in `core/src` |
| `app/` | Die Flutter-App (Dart); `app/lib/sync/device_link.dart` ist die Verbindung von Smartphone zu Computer; `app/lib/widgets/device_lock.dart` ist die App-Sperre (Smartphones); `app/lib/update/` ist der Updater; `app/assets/servers/` enthält die Maschinenfotos und ihre Credits |
| `app/rust/` | `vigil_bridge`, das flutter_rust_bridge-Crate: dünne Wrapper, jede Prüfung bleibt in `vigil-core` |
| `app/rust_builder/` | Cargokit, erzeugt von flutter_rust_bridge 2.11.1: baut das Rust-Crate innerhalb des Flutter-Builds jeder Plattform |
| `app/lib/desktop/` | Die Oberfläche am Computer in Flutter: die Leiste, die Hover-Legende, die Flotten-Schublade, die Serverseite und die Blätter |
| `native/` | Windows: das Notch-Fenster und das Symbol im Infobereich (`native/windows/`, in `app/windows/runner` kompiliert). `native/macos/NotchPanel.swift` ist ein früherer Prototyp, als Referenz aufbewahrt; das Fenster unter macOS ist `app/macos/Runner/MainFlutterWindow.swift` |
| `tools/` | `vigil_ref.py`, eine unabhängige Referenzimplementierung des Protokolls in Python; `gen_vectors.py`, `gen_update_vector.py`, die die Vektoren zur Gegenprüfung erzeugen (`gen_account_vectors.py` ist ein Überrest des entfernten Kontos); `server_photos.py`, das die Maschinenfotos aufbereitet; `app_icons.py`, das die App-Symbole rendert |
| `scripts/` | `sign.py` (Dateisignaturen), `release.py` (Release-Schlüssel, Update-Manifest) und die Codegen-Skripte |
| `.github/` | `workflows/`: Rust-Kern, Flutter-App (Tests und Debug-Builds für Windows, Android, iOS und macOS), Dateisignaturen und Vektoren zur Gegenprüfung sowie der Release-Workflow (ein Tag `vX.Y.Z` veröffentlicht das signierte Release; jeder Push auf `main`, der `app/`, `core/` oder die Workflows berührt, veröffentlicht automatisch ein Prototyp-Release) |

### Warum Flutter und ein Rust-Kern

- **Eine UI** für macOS, Windows, Android und iOS hält die vier Apps in Verhalten und Aussehen identisch, was für ein Produkt zählt, dessen Hauptversprechen „überall dieselbe Ansicht“ ist.
- **Ein Sicherheitskern.** Vertrauenslogik einmal geschrieben, in einer speichersicheren Sprache ohne `unsafe`, einmal getestet und gegen eine unabhängige Implementierung gegengeprüft. Vier getrennte Implementierungen des Kopplungsprotokolls wären vier Gelegenheiten, es falsch zu machen.
- **Nativ, wo es zählt.** Die Leiste muss genau auf dem Kameragehäuse sitzen, über der Menüleiste, überall sonst Klicks durchlassen und ein globales Tastenkürzel besitzen. Das Zeichnen ist Flutter; das Verhalten des Fensters ist AppKit unter macOS und Win32 unter Windows.

## Shells am Computer

Am Computer hat Vigil **kein gewöhnliches Fenster**. Das einzige Fenster der App ist die Notch-Leiste oben in der Mitte des Bildschirms, immer oben: auf der Kamera-Notch bei Macs, die eine haben, eine schwebende Kapsel unter Windows und auf Macs ohne Notch. Flutter zeichnet die Leiste, die Legende, die Schublade, die Serverseite und die Blätter (`app/lib/desktop/`); der Plattformcode sorgt dafür, dass sich das Fenster so verhält. Kopplung, die Verbindung zum Smartphone, Einstellungen und Analyse öffnen sich alle in der Schublade. Es gibt keinen Desktop-Build für Linux (der Updater hat einen Linux-Pfad, aber es wird keiner angeboten).

### Windows

- **Fenster** (`native/windows/vigil_notch_window.*`, erstellt von `app/windows/runner`): ein randloses Tool-Fenster `WS_POPUP`, `WS_EX_TOPMOST`, ohne Schaltfläche in der Taskleiste, oben in der Mitte des Hauptbildschirms. Flutter schickt die Formen, die es zeichnet, über `xdc.vigil/window`; die Fensterregion wird auf ihre Vereinigung gesetzt, sodass nur die Kapsel, die Legende oder die Schublade sichtbar und klickbar ist und jeder andere Klick die Apps darunter erreicht. Die Ecken werden mit DWM-Transparenz geglättet.
- **Tastenkürzel:** `RegisterHotKey` für Ctrl+Alt+V; es öffnet die Schublade mit dem Cursor im Suchfeld.
- **Start mit Windows:** optional aus Definições, standardmäßig aus; ein Wert im `Run`-Schlüssel des Benutzers (HKCU). Der Installer schaltet ihn nie ein.
- **Symbol im Infobereich** (`native/windows/vigil_tray.*`): ein Klick öffnet die Schublade; das Rechtsklick-Menü hat Abrir a frota, Adicionar servidor (código), Ligar telemóvel, Definições und Sair do Vigil. Der Tooltip ist der Satz zur Flotte; wenn eine kritische Warnung beginnt, eine allgemeine Benachrichtigung („Alerta num servidor“) ohne Servernamen oder Details.
- **Status:** kompiliert, lauffähig und getestet unter Windows (die CI baut auf `windows-2022`). Der Installer ist `Vigil-Setup-x64.exe`, der eigene Installer von Vigil pro Benutzer, ohne Administratorrechte.

### macOS

- **Fenster** (`app/macos/Runner/MainFlutterWindow.swift`): das Flutter-Fenster selbst, randlos und transparent, eine Ebene über der Statusleiste, auf jedem Space und in Vollbild-Spaces, ohne Dock-Symbol (`LSUIElement`). Es misst die Hardware-Notch (`NSScreen.auxiliaryTopLeftArea` / `auxiliaryTopRightArea` und den oberen Safe-Area-Einzug), und Flutter zeichnet die Leiste darum herum; ohne Notch zeichnet es die Kapsel. Klicks außerhalb der gezeichneten Formen gehen hindurch (`ignoresMouseEvents` folgt dem Zeiger).
- **Tastenkürzel:** ⌃⌥V über Carbon `RegisterEventHotKey`.
- **Start bei der Anmeldung:** „Abrir o Vigil ao iniciar sessão“, optional, über `SMAppService` (macOS 13 oder neuer).
- **Eintrag in der Menüleiste:** das Vigil-Zeichen; sein Menü hat dieselben Einträge wie der Infobereich unter Windows.
- **Status:** geschrieben; die CI baut es auf GitHub-macOS-Runnern (und der Release-Workflow erzeugt das DMG), aber es wurde nie auf einem echten Mac ausgeführt oder getestet. `native/macos/NotchPanel.swift` ist der frühere eigenständige Prototyp, nicht mehr verwendet.

### Android und iOS

Die Flutter-App ist die ganze App. Android ist eine App, mit gebauten Debug- und Release-APKs; ein Test auf einem physischen Android-Smartphone steht noch aus. iOS kommt später: Es wird in der CI unsigniert gebaut, noch ohne Distribution, und braucht 15.5 oder neuer (vom QR-Scanner verlangt). Unter Android ist `FLAG_SECURE` für das gesamte App-Fenster gesetzt, sodass keine Ansicht aufgenommen oder im App-Umschalter gezeigt werden kann, und Backups sind deaktiviert. Die App-Sperre des Smartphones (PIN und optionale Biometrie über `local_auth`, sperrt, sobald die App in den Hintergrund wechselt) ist in `app/lib/widgets/device_lock.dart` umgesetzt. Geplant: die biometrische Bestätigung jeder Aktion und nur lesende Widgets für den Startbildschirm.

## Kopplung und Delegation

```
 Keel (server)                                   Phone (vigil-core)
 ─────────────                                   ──────────────────
 admin: password + 2FA, role
 POST /api/vigil/pair/offer
 QR  vigil://pair?v=1&u&t&k    ───────────────►  parse QR strictly, pin k (Keel key)
                                                 generate Ed25519 device key
                               ◄───────────────  POST {u}/api/vigil/pair/claim
                                                 {v, token, device_key, name, platform, nonce}
 mark token used
 transcript = SHA-256("XDC-VIGIL-PAIR-v1" ‖ t ‖ k ‖ device_key ‖ nonce)
 sas = first 4 bytes mod 1 000 000
 {request, sas, keel_sig}      ───────────────►  recompute transcript and sas
                                                 verify keel_sig with k (strict), else abort
 admin compares sas, Approve                     show sas
                               ◄───────────────  POST pair/status (signed), every 2 s, up to 5 min
 {state: approved, device, server, role} ─────►  store binding: u, k, device id, role
```

Details, die der Kern durchsetzt (auch in den mit Keel geteilten Hinweisen zur Interoperabilität aufgeführt):

- base64url ist in beide Richtungen ohne Padding; Padding und jede andere nicht kanonische Eingabe werden abgelehnt.
- Das Transkript nutzt die rohen dekodierten Bytes (16 + 32 + 32 + 16), mit dem ASCII-Label und ohne Trennzeichen.
- Der `sas` von Keel muss dem neu berechneten entsprechen (Vergleich in konstanter Zeit), und `keel_sig` wird mit strikter Ed25519-Verifikation geprüft; schwache Schlüssel werden abgelehnt.
- Der QR-Parser akzeptiert jeden Parameter genau einmal, nichts Unbekanntes, exakte Längen und eine Panel-URL ohne Zugangsdaten, Query oder Fragment. Die URL muss `https` sein, außer in einem privaten Netzwerk: Einfaches `http` wird für private IP-Adressen (RFC 1918, link-local, `100.64.0.0/10`, `fc00::/7`) und für Namen unter `.local`, `.lan`, `.internal` und `.home.arpa` akzeptiert, und die App zeigt eine Warnung. Loopback wird nur in Debug-Builds akzeptiert.
- Jede spätere Anfrage geht an `u` aus dem QR-Code. Die bei der Genehmigung zurückgegebene `server.url` wird nur zur Anzeige aufbewahrt.
- Die genehmigte `role` muss `operator` oder `admin` sein; alles andere wird abgelehnt.

**Delegation an den Computer (die direkte Verbindung von Smartphone zu Computer).** Es gibt kein Konto und kein Relay: Der Computer lauscht dauerhaft auf TCP-Port 47390 (die nächsten neun Ports, falls belegt), solange Vigil läuft, und zeigt einmal `vigil://delegate?v=1&k=<desktop key>&n=<name>&p=<platform>&h=<Liste Tailscale host:port>&s=<secret>` (`n` und `h` base64url-kodiert; neue Codes nennen Tailscale-Adressen, alte behalten die Adressen, die sie genannt haben). Das Smartphone scannt ihn einmal und hält ihn im Schlüsselspeicher des Systems. Sobald es eine Administrator-Kopplung hält, die dem Computer fehlt, und der Computer erreichbar ist, ruft es auf diesem Server `POST /api/vigil/v1/devices` auf (Administrator-Rolle) und behält die signierte Freigabe von Keel, bis sie zugestellt ist. Dann schickt es ein versiegeltes Paket an den Computer: ChaCha20-Poly1305 mit einem Schlüssel, der per HKDF-SHA256 aus dem Geheimnis `s` abgeleitet wird (info `XDC-VIGIL-HANDOFF-v1`, gefolgt vom Schlüssel des Computers), und dem Schlüssel des Computers als zugeordneten Daten. Nur wer den Bildschirm des Computers gesehen hat, kennt `s`, sodass das Netzwerk das Paket weder lesen noch fälschen kann. Jeder Server im Paket trägt `keel_sig`, die Ed25519-Signatur von Keel über `SHA256("XDC-VIGIL-DELEGATE-v1" || desktop key || "\n" || device id || "\n" || server id || "\n" || url)`. Das Smartphone prüft sie vor dem Senden gegen seinen eigenen gepinnten Schlüssel, und der Computer prüft sie beim Öffnen erneut, sodass weder das Netzwerk noch eine manipulierte Smartphone-App den Computer auf einen anderen Server lenken kann. Der Computer speichert die Bindungen und macht dann seine erste signierte Anfrage (`GET /api/vigil/v1/summary`) an jeden Server; eine Antwort bestätigt, dass Keel seinen Schlüssel akzeptiert hat. Keel akzeptiert höchstens 5 Computer pro Smartphone, und Operator-Kopplungen können nicht geteilt werden. Das ist Abschnitt 6.1 des Kopplungsvertrags. Der Abgleich läuft nach jeder Kopplung, wenn die App in den Vordergrund zurückkehrt, und alle 2 Minuten, solange sie offen ist. Jeder Abgleich trägt außerdem versiegelte *Nachrichten der Verbindung* (`XDC-VIGIL-LINK-MSG-v1`, ein eigener Schlüssel und eine eigene Richtung, getrennt vom Paket, höchstens 16 KiB): Das Smartphone listet die auf dem Smartphone entfernten Server, die der Computer in Keel widerruft und vergisst (nur Server, die von einem Smartphone kamen), und der Computer antwortet mit der Liste, die er hält, sodass das Smartphone zeigt, was wirklich dort ist („Removido no computador“). Unter Windows bietet die Seite der Verbindung **Permitir na firewall**: Eine Administrator-Abfrage fügt eine eingehende Regel für `vigil.exe`, TCP 47390-47399, nur für private und Tailscale-Quellen hinzu. Smartphone und Computer müssen sich im selben Tailscale-Netzwerk erreichen.

**Computer per Code („Adicionar com código“, Abschnitt 1.1 des Vertrags).** Für einen Computer ohne Smartphone erstellt der Administrator in Keel ein Angebot für einen Computer: 300 Sekunden gültig, einmalig, ohne QR-Bild, nur derselbe Text `vigil://pair?v=1&u&t&k`. Die Desktop-App (macOS, Windows, Linux) akzeptiert nur diesen Text, parst ihn mit demselben strikten Parser, pinnt `k` und stellt die Anfrage mit der Plattform `windows`, `macos` oder `linux`; Keel lehnt eine Desktop-Plattform bei einem Smartphone-Angebot ab und umgekehrt. Transkript, `keel_sig`, der 6-stellige Code und die Genehmigung sind dieselben wie bei einem Smartphone. Die App löscht den eingefügten Code nach der Anfrage. Ein so gekoppelter Computer kann nicht delegieren (`POST /api/vigil/v1/devices` bleibt dem Smartphone vorbehalten).

## Vigil-Konto

**Status: nicht in der App.** Das optionale Konto wurde in 0.2.0 aus der App und aus dem Rust-Kern entfernt (die oben beschriebene direkte Verbindung von Smartphone zu Computer hat es ersetzt): Nichts in 0.2.0 meldet an, synchronisiert oder ruft den Kontoserver auf, und der Kern hat die Module `account`, `vault` und `link` nicht mehr. Geblieben sind das serverseitige Modul in xdc-api und die Spezifikation in [account.md](account.md), für eine mögliche Rückkehr aufbewahrt. Der Rest dieses Abschnitts beschreibt dieses Design, nicht die App.

Das Konto ist vollständig in [account.md](account.md) beschrieben. Kurz:

- **Server:** das Modul `vigil` von xdc-api unter `https://api.xdeltacore.com/api/vigil` (ein Debug-Build kann mit `--dart-define=VIGIL_ACCOUNT_URL=...` woandershin zeigen; einfaches HTTP nur zu Loopback).
- **Anmeldung:** Google im Browser des Systems mit PKCE und einer einmaligen Loopback-Weiterleitung, oder das X-Delta-Core-Konto (E-Mail, Passwort, Code der Zwei-Schritt-Bestätigung, wenn aktiviert). Kein anderer Anbieter.
- **Schlüssel:** Jedes Gerät fügt einen Ed25519-Kontoschlüssel und einen X25519-Box-Schlüssel hinzu, getrennt von seinem Keel-Schlüssel, sodass der Kontoserver ein Gerät nicht mit seinen Keel-Servern verknüpfen kann. Jede Kontoanfrage ist signiert (`XDC-VIGIL-ACCOUNT-v1`), ohne Bearer-Token.
- **Tresor:** Die Serverliste (ID, Name, URL, Keel-Schlüssel, Maschinenart, welche Geräte des Kontos sie halten und welche Administrator sind) wird mit ChaCha20-Poly1305 unter einem Tresorschlüssel verschlüsselt, den nur die Geräte halten, für jedes vertrauenswürdige Gerät verpackt und von dem Gerät signiert, das ihn verpackt hat. Die App lehnt eine Version oder Epoche ab, die niedriger ist als die höchste, die sie gesehen hat. Geräteschlüssel für Keel, Geräte-IDs und Rollen sind nie im Tresor.
- **Ein Gerät hinzufügen:** Commit-then-Reveal; beide Bildschirme zeigen einen 6-stelligen Code; der Nutzer genehmigt auf einem vertrauenswürdigen Gerät.
- **Automatische Übergabe:** Ein Smartphone delegiert nach jeder Synchronisierung (mindestens jede Minute, solange es offen ist) jeden Server, auf dem es Administrator ist, an jeden Computer des Kontos, der noch nicht darauf ist, und versiegelt das Paket für den Box-Schlüssel dieses Computers über das Postfach des Kontos. Der Computer prüft jede `keel_sig` wie in Vertrag 6.1. Server, auf denen das Smartphone nur Operator ist, werden auf dem Computer als „abrir no telemóvel para autorizar“ angezeigt.

## Signierte Anfragen

<img src="../assets/v1/arch-request-de.svg" width="100%" alt="Signierte Anfrage: die Nachricht XDC-VIGIL-REQ-v1, Methode, Pfad, Zeit, Nonce und der SHA-256 des Bodys, signiert mit dem Ed25519-Schlüssel des Geräts und in vier X-Vigil-Headern gesendet."/>

Jeder Aufruf unter `/api/vigil/v1/` (und `pair/status`) trägt vier Header:

| Header | Wert |
|---|---|
| `X-Vigil-Device` | Geräte-ID (für `pair/status`: der öffentliche Schlüssel des Geräts, base64url) |
| `X-Vigil-Time` | Unix-Sekunden, dezimal |
| `X-Vigil-Nonce` | 16 Zufallsbytes, base64url, nie wiederverwendet |
| `X-Vigil-Signature` | Ed25519-Signatur, base64url |

Die signierte Nachricht ist:

```
"XDC-VIGIL-REQ-v1\n" + METHOD + "\n" + PATH (with query) + "\n" + time + "\n" + nonce + "\n" + hex(SHA-256(body))
```

- `PATH` ist der tatsächlich angefragte Pfad, einschließlich eines etwaigen Präfixes aus der Panel-URL im QR-Code, plus `?query`, falls vorhanden. Ein leerer Body wird als SHA-256 von null Bytes gehasht.
- Keel lehnt eine Anfrage ab, deren Uhr um mehr als **60 s** abweicht, deren Nonce in den letzten **10 Minuten** gesehen wurde, die von einem widerrufenen Gerät kommt oder eine falsche Signatur hat, und protokolliert den Fehler.
- **Uhr.** Der Kern führt einen Versatz, den er aus dem `Date`-Header des Servers lernt, angewandt nur, wenn die lokale Uhr deutlich falsch geht (mehr als 20 s), und nie um mehr als einen Tag. Ein gefälschtes `Date` kann nur die eigenen Anfragen des Geräts scheitern lassen; es kann Keel nicht dazu bringen, etwas zu akzeptieren.
- **Nonces** kommen aus dem Zufallsgenerator des Betriebssystems, und ein Schutz pro Prozess weigert sich, dieselbe Nonce zweimal auszugeben, sodass ein defekter Generator sicher scheitert, statt wiederholbare Anfragen zu erzeugen.

### Privates Netzwerk

Abschnitt 1.2 des Vertrags: Vigil und Keel sprechen nur über ein privates Netzwerk miteinander, das sich der Server, das Smartphone und der Computer teilen. Tailscale wird empfohlen; NetBird, ZeroTier, das lokale Netzwerk oder ein anderes VPN (WireGuard, Headscale) funktionieren auch.

- **Keel** richtet es unter **Einstellungen → Vigil → Rede privada da aplicação** ein. Mit Tailscale installiert es Tailscale mit dem offiziellen Skript, tritt dem Tailnet mit einem Auth-Key bei (über eine Datei übergeben, die nur ihr Eigentümer lesen kann, nie auf der Kommandozeile) und schaltet HTTPS im Tailnet ein (Tailscale Serve); der Installer des Servers tut dasselbe, wenn er einen Key bekommt.
- **Die Adresse im Code** (`u`) ist immer die private Adresse des Servers: `https://<host>.<tailnet>.ts.net` mit Tailscale Serve, sonst `http://<100.x>:8095` oder eine private IP. Keel weigert sich, ein Angebot zu erstellen, solange das private Netzwerk nicht bereit ist, und lehnt ein `u` außerhalb privater Bereiche ab.
- **Keel setzt es durch:** Jede Geräteroute von Vigil (`/api/vigil/pair/claim`, `/pair/status`, `/v1/*`, `/open/*`) antwortet `403` mit `"private_network_required": true`, außer die Adresse des Clients liegt für das gewählte Netzwerk in `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, `100.64.0.0/10` oder `fc00::/7`. Eine korrekt signierte Anfrage aus dem öffentlichen Internet wird trotzdem abgelehnt.
- **Die App** ordnet jede Panel-Adresse ein (`core/src/qr.rs`, `network_kind`): Tailscale (`*.ts.net`, `100.64.0.0/10`, `fd7a:115c:a1e0::/48`), ein anderes privates Netzwerk oder öffentlich. Bevor ein Code gescannt oder eingefügt wird, zeigt sie eine kurze Checkliste. Wenn ein Server in einem privaten Netzwerk nicht erreichbar ist, zeigen die Serverliste und die Serverseite „Fora da rede privada“ und bieten an, Tailscale zu öffnen, oder seine Download-Seite, wenn es nicht installiert ist. Die App lehnt eine `https`-Adresse nicht von sich aus ab; die Regel des privaten Netzwerks setzt Keel durch.
- **Keel öffnen** (0.2.0, braucht Keel 0.9.2 oder neuer) öffnet das Dashboard nur über den eigenen Tunnel des Servers, nie über die private Adresse: Der Kern liest zuerst `GET /v1/tunnel` und lehnt ab, bevor er einen Link anfordert; ein Administrator-Gerät öffnet den 15-Minuten-Tunnel (`POST` antwortet `starting`, alle 2 s abgefragt, bis zu 90 s) und öffnet dann den einmaligen Link im Browser des Systems. Ein Operator-Gerät kann keine Tunnel öffnen und wird darauf hingewiesen. Anmeldung und Zwei-Schritt-Bestätigung von Keel gelten weiterhin.
- **Prüfung.** Vigil prüft die private Verbindung getrennt von der Telemetrie und blendet die Daten eines Servers aus, wenn die Prüfung fehlschlägt.

### Transport

Über das private Netzwerk: HTTPS, wo es verfügbar ist (Tailscale Serve), einfaches HTTP nur für Adressen in privaten Netzwerken wie oben beschrieben (Loopback nur in Debug-Builds). Zertifikate werden von rustls gegen seinen mitgelieferten WebPKI-Stammzertifikatssatz (Mozilla) geprüft, nicht gegen den Speicher des Betriebssystems. **Weiterleitungen werden nicht verfolgt**, Antworten sind auf 1 MiB begrenzt. Ohne das Feature `net` baut der Kern als reine Logik, und die Tests laufen über einen Mock-Transport.

### Genutzte Geräte-API (v1)

| Aufruf | Rolle | Wofür |
|---|---|---|
| `GET /api/vigil/v1/summary` | operator | Ringe, Notch-Symbole, Serverseite |
| `GET /api/vigil/v1/alerts` | operator | Liste der Warnungen und Farben der Notch |
| `POST /api/vigil/v1/dashboard` | operator | **Keel öffnen**: einmaliger Anmeldelink, 60 s |
| `GET /api/vigil/v1/tunnel` | operator | Zustand und Adresse des Tunnels |
| `POST` / `DELETE /api/vigil/v1/tunnel` | admin | Temporärer Zugangstunnel zu Keel, `{"minutes": 5..120}` (Vigil fragt 15 an) |
| `POST /api/vigil/v1/devices` | admin | Delegation an einen Computer (die Verbindung von Smartphone zu Computer) |
| `DELETE /api/vigil/v1/devices/self` | any | Entkoppeln |

<a name="keys-and-keystores"></a>
## Schlüssel und Schlüsselspeicher

Jedes Gerät hat einen Ed25519-Identitätsschlüssel. Protokoll v1 verlangt Ed25519, und nicht jeder Hardware-Schlüsselspeicher kann einen Ed25519-Schlüssel direkt halten (die Secure Enclave signiert nur mit P-256; der Android Keystore unterstützt Ed25519 nur auf neueren Geräten). Daher:

- Der **32-Byte-Ed25519-Seed wird von `vigil-core`** aus dem Zufallsgenerator des Betriebssystems **erzeugt**.
- Er wird **durch den Schlüsselspeicher der Plattform versiegelt** und nur in dieser versiegelten Form gespeichert (im `SecureStore` der App, auf Basis von `flutter_secure_storage`).
- Er wird unmittelbar vor einem Aufruf in den Kern gelesen, dort zum Signieren verwendet und **im Kern genullt, wenn der Aufruf zurückkehrt**. Er wird nie protokolliert, gesendet oder im Klartext geschrieben.

| Plattform | Heute (0.2.0) | Ziel vor 1.0 |
|---|---|---|
| macOS, iOS | Keychain-Eintrag, *nur dieses Gerät*: nie mit iCloud synchronisiert, nie auf einem anderen Gerät wiederhergestellt | Zusätzlich durch eine Zugriffskontrolle mit Secure Enclave geschützt (Biometrie oder Gerätecode) |
| Android | Verschlüsselt mit einem AES-Schlüssel aus dem Android Keystore (verschlüsselte Shared Preferences von `flutter_secure_storage`; hardwaregestützt, wo das Gerät es bietet) | Verlangt zusätzlich eine Nutzerauthentifizierung für den Keystore-Schlüssel und fordert StrongBox an, wo verfügbar |
| Windows | DPAPI, an den angemeldeten Nutzer gebunden | Zusätzlich hinter Windows Hello |

„Der private Schlüssel verlässt das Gerät nie“ gilt streng: Der Seed existiert im Klartext nur im Speicher, kurz, auf dem Gerät. „Nie aus der Hardware exportiert“ gilt für den Versiegelungsschlüssel, nicht für den Ed25519-Seed selbst. Der Seed passiert auf seinem Weg vom Schlüsselspeicher zum Kern die Dart-Schicht; ihn nur in nativem und Rust-Code zu halten, ist ein Härtungsschritt vor dem Release. Erlaubt Protokoll v2 P-256-Geräteschlüssel, können die Secure Enclave und StrongBox den Signaturschlüssel direkt halten.

Der eigene Identitätsschlüssel von Keel (Ed25519) wird aus dem QR-Code gepinnt und neben der Serverbindung gespeichert.

## Daten auf dem Gerät

| Heute gespeichert (im Ruhezustand verschlüsselt) | Nie gespeichert |
|---|---|
| Serverbindungen: Panel-URL, gepinnter Keel-Schlüssel, Geräte-ID, Rolle, Servername, die Hardware der Maschine, wie Keel sie meldet (`kind`, Hersteller, Modell, Anbieter) | Passwörter und 2FA-Codes |
| Die von einem Smartphone verbundenen Computer (ihr Schlüssel, Tailscale-Adressen und Geheimnis) und, auf einem Computer, die von einem Smartphone erhaltenen Server | Jede Google- oder Kontozugangsdaten (die App hat kein Konto) |
| Der versiegelte Geräte-Seed und der öffentliche Schlüssel des Geräts | Sitzungscookies von Keel oder Dashboard-Links nach der Nutzung |
| | Dateiinhalte, Umgebungsvariablen, Zugangsdaten zu Datenbanken |

Die Maschinenfotos sind Teil der App (eines pro `kind`); kein Foto der eigenen Maschinen des Nutzers wird aufgenommen oder gespeichert. Geplant, und auf dem Gerät auf dieselbe Weise verschlüsselt: Einstellungen, ein Cache aktueller Metriken, um ohne Netzwerk etwas anzeigen zu können, und der Verlauf der Flotte für das Analysefenster. An X Delta Core wird nichts geschickt: Die App hat kein Konto und kein Relay, und Serverdaten gehen nur zwischen den Geräten des Nutzers und seinen Servern. (Das Konto-Design in [account.md](account.md) würde nur öffentliche Schlüssel, Namen und Plattformen der Geräte, den verschlüsselten Tresor und verschlüsselte Nachrichten im Postfach senden.)

## Bedrohungsmodell

**Schutzgüter:** der Geräteschlüssel (er kann auf Servern handeln), die Serverbindungen, die Metriken und der Zugriffsverlauf und vor allem die Server selbst.

**Netzwerk:** Keel antwortet Vigil nur über das private Netzwerk, sodass ein Angreifer im öffentlichen Internet die Geräte-API überhaupt nicht erreichen kann, auch nicht mit einem gestohlenen Geräteschlüssel.

**Vertrauensanker:** eine Person, die in Keel als Administrator angemeldet ist, der Code, den Keel anzeigt (QR-Code oder eingefügter Text), der Identitätsschlüssel von Keel, der Schlüsselspeicher des Geräts und der Release-Schlüssel von X Delta Core für Updates. Der Kontoserver von Vigil ist **kein** Vertrauensanker für den Zugriff auf Server.

| Bedrohung | Gegenmaßnahme |
|---|---|
| Jemand fügt einen Server hinzu, den er nicht kontrolliert, oder fügt einem fremden Server ein Gerät hinzu | Nur durch Scannen des eigenen QR-Codes von Keel; Passwort und 2FA in Keel; Freigabe durch einen Menschen nach Vergleich eines 6-stelligen Codes; kein manueller Weg |
| Ein fotografierter oder durchgesickerter QR-Code wird später benutzt | Einmalig, 120 s gültig; das Token wird bei der ersten Anfrage als benutzt markiert, egal was danach passiert; eine nicht genehmigte Anfrage verfällt nach 5 min |
| Man-in-the-Middle während der Kopplung (fremdes WLAN, TLS-abfangender Proxy) | Der Schlüssel von Keel wird vor jedem Verkehr aus dem QR-Code gepinnt; die Antwort auf die Anfrage muss mit diesem Schlüssel über das Transkript signiert sein; der 6-stellige Code bindet beide Bildschirme an denselben Austausch |
| Wiederholung einer mitgeschnittenen Anfrage | Einmalige Nonce, Zeitfenster von 60 s, Signatur über Methode, Pfad, Zeit, Nonce und Body |
| Ein gestohlenes Bearer-Token | Es gibt keine: Jede Anfrage ist mit einem Schlüssel signiert, der auf dem Gerät bleibt |
| Verlorenes oder gestohlenes Gerät | Schlüssel durch den Schlüsselspeicher versiegelt; Widerruf in Keel, sofort wirksam; der Widerruf eines Smartphones widerruft die Computer, an die es delegiert hat. Auf Smartphones liegt die App hinter einer PIN und optionaler Biometrie (App-Sperre); der Computer hat keine App-Sperre |
| Eine bösartige App oder ein Prozess liest den Schlüssel | Seed durch den Schlüsselspeicher versiegelt und nur während eines Signaturaufrufs im Klartext vorhanden; Rust-Kern ohne `unsafe`; Nullung |
| Delegationspaket im lokalen Netzwerk gelesen oder gefälscht | AEAD mit einem Schlüssel, abgeleitet aus einem Geheimnis, das nur auf dem Bildschirm des Computers angezeigt wird, gebunden an den Schlüssel des Computers |
| Ein Angreifer im öffentlichen Internet (Scans, ein gestohlener Geräteschlüssel oder eine wiederholte Anfrage) | Die Vigil-Routen von Keel antworten nur privaten Adressbereichen (sonst `403 private_network_required`); das Panel öffnet für Vigil keinen Port ins Internet; der Angreifer müsste zuerst dem Tailnet oder Netzwerk des Nutzers beitreten |
| Ein Gerät im privaten Netzwerk, das nicht gekoppelt ist | Braucht weiterhin einen Code aus Keel, das Passwort von Keel und 2FA sowie die Genehmigung des Administrators; jede Anfrage bleibt signiert |
| Ein eingefügter Computer-Code ist durchgesickert (Chat, E-Mail, Screenshot) | Einmalig, 5 Minuten gültig; niemand kommt hinein, ohne dass der Administrator den 6-stelligen Code in Keel genehmigt; die App löscht ihn nach der Anfrage |
| Ein kompromittierter oder bösartiger Kontoserver (nur Design; die App hat in 0.2.0 kein Konto) | Sieht nur Chiffretext und öffentliche Schlüssel; kann den Tresor nicht lesen, kein eigenes Gerät hinzufügen, ohne dass eine Person 6 Ziffern auf zwei Bildschirmen vergleicht (Commit-then-Reveal), keinen älteren Tresor wieder einspielen (Version und Epoche geprüft) und keinem Gerät Zugriff auf einen Server geben. Er kann den Dienst verweigern oder den Tresor löschen |
| Jemand meldet sich im Vigil-Konto des Nutzers an (nur Design) | Sein Gerät bleibt ausstehend und sieht nichts, bis ein vertrauenswürdiges Gerät es nach dem Vergleich des 6-stelligen Codes genehmigt; selbst dann hat es ohne Keel keinen Zugriff auf Server |
| Jemand im privaten Netzwerk schickt etwas an den Verbindungsport des Computers (47390) | Das Paket ist mit dem Geheimnis versiegelt, das nur auf dem Bildschirm des Computers steht, und jede `keel_sig` wird beim Öffnen geprüft; ohne das Geheimnis wird nichts akzeptiert. Unter Windows gilt die Firewall-Regel nur für private und Tailscale-Quellen |
| Eine manipulierte oder neu gebaute App | Quelldateien signiert (`XDC-SIG`, in der CI geprüft); Release-Builds für Android mit einem festen Schlüssel signiert. Der Release-Workflow kann außerdem die Windows-Dateien signieren (Authenticode) und die macOS-App signieren und notarisieren (Developer ID), sobald diese Zertifikate hinterlegt sind; heute sind die Installer nicht code-signiert (kein Zertifikat und kein Apple-Developer-Konto), daher warnen SmartScreen und Gatekeeper bei der ersten Installation |
| Ein bösartiges oder wiederholtes Update (kompromittierter Download, Mirror oder Netzwerk) | Manifest mit dem in der App gepinnten Release-Schlüssel signiert, mit einem eigenen Domain-Label; nur eine echt neuere Version; Downloads nur von den GitHub-Release-URLs dieses Repositorys; Größe und SHA-256 jeder Datei gegen das signierte Manifest geprüft, erneut unmittelbar vor der Installation; der Installer von Android prüft außerdem den Signaturschlüssel der APK |
| Eine versehentlich ausgeführte Aktion | Von Keel ausgeführt und in seinem Audit-Log festgehalten; nur ein Administrator-Gerät kann einen Tunnel öffnen. Geplant: biometrische Bestätigung jeder Aktion (2FA für kritische Aktionen). Heute fragen die Aktionen mit einem einfachen Bestätigungsdialog nach |

**Außerhalb des Umfangs von v1, mit Plan:**
- *Echtheit der Antworten über TLS hinaus.* v1 signiert nur Anfragen; Antworten (Übersicht, Dashboard-Link, Tunneladresse) verlassen sich auf TLS und seine Stammzertifikate, und ein Panel mit einfachem HTTP in einem privaten Netzwerk hat nicht einmal das. Eine kompromittierte Zertifizierungsstelle könnte eine Antwort fälschen, sich aber nicht als das Gerät ausgeben. Vorgeschlagen für v2: Keel signiert Antworten mit seinem Identitätsschlüssel.
- *Selbstsignierte Panels.* Nur mit dem Vertrauen der Plattform ist ein Panel mit selbstsigniertem Zertifikat nicht erreichbar. Option für v2: ein Hash des TLS-Schlüssels im QR-Code.
- *Ein vollständig kompromittiertes Gerät.* Schadsoftware mit den Rechten des Nutzers kann im Moment eines Signaturaufrufs als dieses Gerät handeln, bis es widerrufen wird. Nutzerauthentifizierung im Schlüsselspeicher und kurze Sitzungen begrenzen das Zeitfenster.

## Code-Integrität, Updates und Releases

- **Dateisignaturen.** Jede Quelldatei trägt in ihrem Kopf eine `XDC-SIG`-Zeile, die X Delta Core als Autor ausweist, dasselbe Schema, das XDC Keel nutzt. `python scripts/sign.py` fügt sie hinzu oder korrigiert sie; `python scripts/sign.py --check` schlägt fehl, wenn sie in einer Datei fehlt, und läuft in der CI bei jedem Pull Request. Ein Pull Request mit einer nicht signierten Datei kommt nicht durch.
- **Vektoren zur Gegenprüfung.** Die CI führt die Tests des Kerns, `python tools/gen_vectors.py --check` und `python tools/gen_update_vector.py --check` aus, sodass die committeten Vektoren immer der Referenzimplementierung und `scripts/release.py` entsprechen, und Keel kann dieselbe Datei in seinen eigenen Tests laden. Der Flutter-Workflow führt `flutter analyze`, die App-Tests und Debug-Builds für Windows, Android, iOS (nicht signiert) und macOS aus.
- **Review.** Nur der Autor merged nach `main`; jeder Pull Request wartet auf das Review des Autors.
- **Releases.** Das Pushen eines Tags `vX.Y.Z` (gleich der Version in `app/pubspec.yaml` und `app/lib/version.dart`) startet den Release-Workflow: Er baut die Dateien für die Erstinstallation (`Vigil-Setup-x64.exe`, ein Inno-Setup-Installer pro Benutzer; `Vigil-macOS.dmg`; `vigil-android.apk`) und die Update-Archive (`vigil-windows-x64.zip`, `vigil-macos-universal.zip`), signiert das Update-Manifest mit dem Release-Schlüssel, prüft diese Signatur gegen einen in der App gepinnten Schlüssel und veröffentlicht das GitHub Release. Die Dateinamen sind stabil, daher zeigt `releases/latest/download/<Name>` immer auf die neueste Version; XDC Keel verlinkt darauf. Er startet nicht, solange kein Release-Schlüssel gepinnt ist; seit 2026-12-08 ist einer gepinnt (`RELEASE_KEYS` in `core/src/update.rs`). Code-Signatur für Windows und macOS (und die Notarisierung für macOS) läuft nur, wenn ihre Zertifikate als Secrets hinterlegt sind; bis dahin warnen Windows SmartScreen und macOS Gatekeeper beim ersten Öffnen. Außerdem veröffentlicht jeder Push auf `main`, der `app/`, `core/` oder die Workflows berührt, automatisch ein **Prototyp**-Release, `v<Version>-proto.<Laufnummer>`, mit unsignierten Installern für Windows, macOS und Android; die neuesten fünf bleiben erhalten. Die vorhandenen Tags sind `v0.1.5` und `v0.2.0` (plus Prototyp-Tags); die GitHub-Releases-Seite listet, was tatsächlich verfügbar ist. Der Release-Schlüssel selbst ist in [SECURITY.md](SECURITY.md#release-key) beschrieben.

<a name="updates"></a>
### Updates

Jedes GitHub Release enthält `vigil-update.json` (App-ID, Version und für jedes Plattform-Asset Dateiname, Größe und SHA-256, dazu optional ein Link zum App Store oder zu TestFlight) und `vigil-update.json.sig`, eine Ed25519-Signatur über `XDC-VIGIL-UPDATE-v1\n`, gefolgt von den Bytes des Manifests. Der Kern (`core/src/update.rs`) akzeptiert ein Update nur, wenn, in dieser Reihenfolge:

1. die Signatur gegen einen in `RELEASE_KEYS` gepinnten Release-Schlüssel gültig ist (solange diese Liste leer ist, wird jedes Update abgelehnt);
2. das Manifest diese App und eine Version nennt, die echt neuer ist als die laufende (kein Downgrade);
3. es ein Asset für diese Plattform aufführt;
4. die heruntergeladene Datei, nur von der Release-Download-URL dieses Repositorys geholt und nie größer als angekündigt, genau die Größe und den SHA-256 aus dem Manifest hat.

Manifest und Signatur werden unmittelbar vor der Installation erneut aus den rohen Bytes geprüft.

Die App prüft beim Start, still, alle 6 Stunden, solange sie offen ist, und (auf Smartphones), wenn sie in den Vordergrund zurückkehrt, und zeigt ein Banner, wenn es eine neuere Version gibt; ob installiert wird, entscheidet der Nutzer, oder es geschieht automatisch, wo die Plattform sich selbst installieren kann und der Nutzer das eingeschaltet hat. Dann:

| Plattform | Wie das Update installiert wird |
|---|---|
| Windows, Linux | Ein kleines Skript wartet, bis Vigil beendet ist, behält den aktuellen Ordner als `<folder>.previous`, setzt die neue Version an ihre Stelle und startet sie. Schreibt die neue Version ihre Startmarkierung nicht innerhalb von 60 s, stellt das Skript die vorherige Version wieder her. Der Nutzer kann auch von Hand zur vorherigen Version zurückkehren |
| macOS | Wie unter Windows für einen Build außerhalb der App Sandbox. Die heutigen Release-Builds nutzen die App Sandbox, die ihr eigenes Bundle nicht ersetzen kann, daher öffnet Vigil stattdessen die Release-Seite |
| Android | Die geprüfte APK geht an den Installer des Systems, der den Nutzer fragt und prüft, dass die APK mit demselben Schlüssel signiert ist wie die installierte App |
| iOS | Es wird nichts heruntergeladen: Vigil verlinkt auf die Seite im App Store oder in TestFlight aus dem signierten Manifest oder auf die Release-Seite |

## Offene Fragen mit Keel

Vereinbarte Punkte stehen im Vertrag; diese brauchen eine Entscheidung in beiden Repositories.

| # | Thema | Vigil heute |
|---|---|---|
| A | **Rückweg der Delegation an den Computer** | Gelöst: Abschnitt 6.1 des Vertrags. Keel signiert jede Delegation (`keel_sig`), und die Übergabe ist das oben beschriebene lokale versiegelte Paket |
| B | **Echtheit der Antworten nach der Kopplung** | Anfragen signiert, Antworten über TLS vertraut. Vorgeschlagen für v2: `X-Keel-Signature` über ein Label, die Nonce der Anfrage und den Hash des Bodys |
| C | **Selbstsignierte Panels** | Nicht erreichbar. Option für v2: Hash des TLS-Schlüssels im QR-Code |
| D | **Ed25519 und Hardware-Schlüsselspeicher** | Seed durch den Schlüsselspeicher versiegelt (Abschnitt oben) |
| E | **Feldnamen von `summary` und `alerts`** | Nicht im Vertrag; Vigil parst tolerant, bis Keel die Strukturen veröffentlicht |
| F | **Pfadpräfix** | Der signierte Pfad enthält ein etwaiges Präfix der Panel-URL; ein Proxy vor Keel, der das Präfix entfernt, würde Signaturen brechen |

## Geplant für Protokoll v2

Ein Zero-Knowledge-Relay (Noise über QUIC) für Server ohne öffentliche Adresse, Ende-zu-Ende-verschlüsselte Push-Benachrichtigungen über das Relay, Schnellaktionen über die API von v1 hinaus (einen Dienst oder Container neu starten, Logs, Backup jetzt, HTTPS erneuern, Wartungsmodus, Terminal, Neustart), Tunnel zu anderen erlaubten Zielen, eine Rolle nur lesen und signierte Antworten. Jedes davon landet in Vigil und Keel gemeinsam, mit einer neuen Protokollversion.

<img src="../assets/v1/footer-de.svg" width="100%" alt="XDC Vigil von X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
