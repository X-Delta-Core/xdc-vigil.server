<p align="right">
<a href="../../CHANGELOG.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/CHANGELOG.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/CHANGELOG.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/CHANGELOG.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/CHANGELOG.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<img src="../assets/v1/lang-de-on.svg" height="30" alt="Deutsch (diese Seite)"/>
</p>

<img src="../assets/v1/page-changelog-de.svg" width="100%" alt="XDC Vigil · Changelog — Änderungen, Version für Version. Neueste zuerst."/>

# Changelog

Vigil ist in der Phase **0.x** (vor 1.0) und in Entwicklung. Jede Änderung an `main` veröffentlicht automatisch ein unsigniertes Prototyp-Release (`v<version>-proto.<run>`); die Tags `v0.1.5` und `v0.2.0` existieren im Repository. Die Nummern folgen [SemVer](https://semver.org/): `0.MINOR.PATCH`. MINOR steigt bei neuen Funktionen oder Änderungen, die deine Aufmerksamkeit verdienen, PATCH bei Korrekturen. Die neueste Version steht zuerst.

Das Kopplungsprotokoll hat eine eigene Version (`v` im QR-Code), gemeinsam mit [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Eine Änderung am Protokoll wird in beiden Repositories gemeinsam gemacht und hier vermerkt.

## 0.2.0 · als `v0.2.0` getaggt am 10. Dezember 2026

- Die private Verbindung getrennt von der Telemetrie prüfen und die Serverdaten ausblenden, wenn die Prüfung fehlschlägt.
- Den letzten Deploy und den Neustartstatus der Projekte anzeigen, die Keel 0.9.2 meldet.
- Optionale automatische App-Updates, Rückmeldung des Paketinstallers unter Android und Wiederherstellung unter Windows, wenn der neue Build nicht startet.

## 0.1.5 und die Prototypen zwischen 0.1.0 und 0.2.0 (Tags `v0.1.0-proto.2` bis `v0.1.9-proto.9`, `v0.1.5`)

Aus dem Verlauf des Repositorys zusammengefasst; damals wurden keine eigenen Einträge geführt.
- **Kein Online-Konto.** Das unter 0.1.0 weiter unten beschriebene Vigil-Konto wurde am 9. Dezember 2026 aus der App und aus dem Rust-Kern entfernt. Smartphones und Computer werden jetzt direkt über Tailscale verbunden, ohne dass etwas auf den Servern von X Delta Core gespeichert wird: Der Computer zeigt einmal einen QR-Code, das Smartphone scannt ihn, und die Server, auf denen das Smartphone Administrator ist, folgen zum Computer (siehe das [README](README.md#account)). Das serverseitige Kontomodul und seine Spezifikation ([account.md](account.md)) bleiben bestehen, werden von der App aber nicht genutzt.
- **Keel öffnet sich nur durch den Tunnel.** „Abrir Keel“ verlangt, dass der eigene Tunnel des Servers offen ist, den ein Administrator-Gerät für 15 Minuten öffnet.
- **Neugestaltung.** Goldene Identität wie bei Keel, eine schwebende Tab-Leiste aus Glas, Suche, ein Flottensatz, eine Diagnose-Ansicht (Prozesse, Verlauf von CPU, Speicher und Festplatte, Sites, eine kopierbare Zusammenfassung) auf Smartphone und Computer sowie die Analysetabelle der Flotte am Computer.
- **App-Sperre auf Smartphones.** Eine PIN (die Mindestlänge kommt von Keel) mit optionaler Biometrie; sie sperrt, sobald die App in den Hintergrund wechselt.
- **Ein Projekt neu starten** von der Serverseite aus, nach einer Bestätigung in Keel eingereiht.
- **Maschinenbilder** durch 15 generierte transparente Illustrationen ersetzt.
- **Releases.** Prototyp-Releases werden automatisch aus `main` veröffentlicht; der Release-Schlüssel ist gepinnt, sodass signierte Updates in der App funktionieren.

## 0.1.0 · erste Grundlagen (Kontoteil überholt, siehe oben)

**Die Grundlagen: ein gemeinsamer Sicherheitskern, das Kopplungsprotokoll v1 und die Dokumentation**
- **`vigil-core` (Rust).** Ein Kern für alle Plattformen mit allem, was entscheidet, ob Vigil einem Server vertraut: das Lesen des QR-Codes von Keel, das Kopplungstranskript und der 6-stellige Code, die Prüfung der Identitätssignatur von Keel, die Ed25519-Schlüssel des Geräts, signierte Anfragen und ein typisierter Client für die Geräte-API von Keel (Übersicht, Warnungen, Dashboard-Link, Tunnel, Delegation, Entkoppeln). HTTPS (einfaches HTTP nur für ein Panel in einem privaten Netzwerk, mit einer Warnung in der App), keine Weiterleitungen, Antworten in der Größe begrenzt. Jede fehlgeschlagene Prüfung ist ein Fehler; es gibt keinen Weg „trotzdem fortfahren“.
- **Kopplungsprotokoll v1**, wie in `docs/vigil-pairing.md` von XDC Keel festgelegt: QR-Code nur per Smartphone, Passwort und 2FA in Keel, Freigabe durch einen Menschen mit einem 6-stelligen Code, danach signierte und einmalige Anfragen.
- **Vektoren zur Gegenprüfung.** `core/tests/vectors/vigil-v1.json`, erzeugt von einer unabhängigen Referenzimplementierung, damit Keel und Vigil nachweisen können, dass sie dasselbe Transkript, denselben Code und dieselben Signaturen berechnen.
- **Übergabe an den Computer per Delegation.** Das gekoppelte Smartphone übergibt einen Server im lokalen Netzwerk an den Computer, versiegelt mit einem Geheimnis, das nur auf dem Bildschirm des Computers angezeigt wird. Keel signiert jede Delegation, und der Computer prüft diese Signatur (Abschnitt 6.1 des Kopplungsvertrags).
- **Flutter-Bridge.** Das Crate `flutter_rust_bridge`, das den Kern für die Flutter-App bereitstellt.
- **Flutter-App, erste Ansichten.** Kopplung durch Scannen des QR-Codes von Keel, die Prüfung des 6-stelligen Codes, die Serverliste mit Ringen, die Serverseite (Keel öffnen, Tunnel, Warnungen, Entkoppeln) und die beiden Ansichten der Übergabe an den Computer. Geräte-Seed durch den Schlüsselspeicher der Plattform versiegelt; unter Android Bildschirme vor Screenshots verborgen. Nur dunkles Theme.
- **Nur privates Netzwerk.** Vigil erreicht Keel nur über ein privates Netzwerk, das sich Server, Smartphone und Computer teilen: Tailscale (empfohlen), NetBird, ZeroTier, das lokale Netzwerk oder ein anderes VPN. Keel lehnt Anfragen von Vigil aus dem öffentlichen Internet ab (Abschnitt 1.2 des Kopplungsvertrags). Die App zeigt vor dem Koppeln eine Checkliste und, wenn ein Gerät nicht im Netzwerk ist, „Fora da rede privada“ mit einer Schaltfläche, um Tailscale zu öffnen oder herunterzuladen.
- **Neues Zeichen.** Ein Auge, dessen Pupille ein Server-Stapel aus zwei Einheiten ist, in `docs/assets/brand/` (Zeichen und Logo, dunkel und hell). `tools/app_icons.py` erzeugt daraus jedes App-Symbol (Windows, macOS, iOS, Android, das DMG und die Kopfzeile in der App), und die Karten der Dokumentation tragen es.
- **Vigil-Konto (optional), in 0.1.5 wieder aus der App entfernt.** Anmeldung mit Google oder dem X-Delta-Core-Konto (E-Mail, Passwort und Code der Zwei-Schritt-Bestätigung). Die Serverliste wird zwischen den Geräten des Nutzers synchronisiert, auf den Geräten verschlüsselt, sodass der Kontoserver sie nicht lesen kann. Ein neues Gerät kommt erst hinzu, nachdem der Nutzer denselben 6-stelligen Code auf beiden Bildschirmen verglichen und es auf einem vertrauenswürdigen Gerät genehmigt hat. Ein Smartphone, das auf einem Server Administrator ist, übergibt ihn über das Postfach des Kontos an die Computer des Kontos, ohne gemeinsames Netzwerk; Server, auf denen es nur Operator ist, erscheinen auf dem Computer als „abrir no telemóvel para autorizar“. Das Konto gewährt nie Zugriff auf einen Server. Siehe [account.md](account.md).
- **„Adicionar com código“ am Computer.** Ein Computer ohne Smartphone koppelt einen Server, indem er einen in Keel für einen Computer erstellten Code einfügt (gültig 5 Minuten, einmalig) und der Administrator den 6-stelligen Code in Keel genehmigt (Abschnitt 1.1 des Kopplungsvertrags). Ein solcher Computer kann keine anderen Geräte autorisieren.
- **Installer.** `Vigil-Setup-x64.exe` (pro Benutzer, ohne Administratorrechte, Eintrag im Startmenü, optionales Desktopsymbol, Deinstallationsprogramm), `Vigil-macOS.dmg` und `vigil-android.apk`, mit festen Download-Links und einem Abschnitt Download im README.
- **Maschinenfotos.** Jeder Server wird mit einem Foto seines Typs gezeigt (15 Typen, von Unsplash, jetzt auf transparentem Hintergrund freigestellt), nach dem `server.hardware.kind`, das Keel meldet. Die gezeichneten Maschinenbilder und die manuelle Auswahl sind entfallen.
- **Signierte Updates.** Die App prüft beim Start die GitHub Releases und installiert nur eine Version, die neuer ist als ihre eigene und in einem Manifest steht, das mit dem in die App eingebauten Release-Schlüssel signiert ist; Größe und SHA-256 jeder Datei werden geprüft. Windows und Linux ersetzen sich selbst und kehren zur vorherigen Version zurück, wenn die neue nicht innerhalb von 60 s startet; Android übergibt die geprüfte APK an den Installer des Systems; iOS und Builds für macOS in der Sandbox verlinken auf den Store oder die Release-Seite. Seit dem 8. Dezember 2026 ist ein Release-Schlüssel gepinnt.
- **Release-Workflow.** Ein Tag `vX.Y.Z` baut die Assets für Windows, macOS und Android, signiert das Update-Manifest und veröffentlicht das GitHub Release. Die CI baut die App außerdem bei jeder Änderung für Windows, Android, iOS und macOS.
- **iOS 15.5 oder neuer**, vom QR-Scanner verlangt.
- **Barrierefreiheit.** Deaktivierte Schaltflächen nutzen `text-2` (6.59:1) statt Text mit 38 %, und destruktive Schaltflächen in Dialogen nutzen die kritische Farbe.
- **Die App am Computer ist eine Notch-Leiste, kein Fenster.** Eine immer oben liegende Leiste oben in der Mitte des Bildschirms (auf der Kamera-Notch unter macOS, eine Kapsel unter Windows und auf Macs ohne Notch) zeigt ein Glyph pro Server und Site sowie einen Flottenring. Beim Darüberfahren erscheint eine Legende; ein Klick, Ctrl+Alt+V (⌃⌥V unter macOS) oder das Symbol im Infobereich bzw. in der Menüleiste öffnet die Schublade mit den Ringen der Flotte, Completo / Leve, Análise, Definições, der Serverseite, der Kopplung und dem Konto. Das Menü im Infobereich bzw. in der Menüleiste hat Abrir a frota, Adicionar servidor (código), Conta Vigil, Definições und Sair. „Iniciar com o sistema“ ist optional. Windows ist gebaut und läuft; macOS ist geschrieben und noch nicht auf einem Mac kompiliert.
- **Transparente Maschinenfotos.** Die Serverfotos sind jetzt freigestellte PNGs auf transparentem Hintergrund (`app/assets/servers/<kind>.png`, erzeugt von `tools/server_photos.py`).
- **Dokumentation.** README, [Produktanforderungen](prd.md), [Architektur](architecture.md), [Design-System](design-system.md), Anleitung zum Mitwirken, Sicherheitsrichtlinie, Lizenz, CLA und Übersetzungen, mit den Grafiken, die `docs/assets/tools/build_docs_assets.py` erzeugt.

<img src="../assets/v1/footer-de.svg" width="100%" alt="XDC Vigil von X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
