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

Vigil ist in der Phase **0.x** (vor 1.0) und in Entwicklung: Es wurde noch nichts veröffentlicht. Die Nummern folgen [SemVer](https://semver.org/): `0.MINOR.PATCH`. MINOR steigt bei neuen Funktionen oder Änderungen, die deine Aufmerksamkeit verdienen, PATCH bei Korrekturen. Die neueste Version steht zuerst.

Das Kopplungsprotokoll hat eine eigene Version (`v` im QR-Code), gemeinsam mit [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Eine Änderung am Protokoll wird in beiden Repositories gemeinsam gemacht und hier vermerkt.

## 0.1.0 · unveröffentlicht

**Die Grundlagen: ein gemeinsamer Sicherheitskern, das Kopplungsprotokoll v1 und die Dokumentation**
- **`vigil-core` (Rust).** Ein Kern für alle Plattformen mit allem, was entscheidet, ob Vigil einem Server vertraut: das Lesen des QR-Codes von Keel, das Kopplungstranskript und der 6-stellige Code, die Prüfung der Identitätssignatur von Keel, die Ed25519-Schlüssel des Geräts, signierte Anfragen und ein typisierter Client für die Geräte-API von Keel (Übersicht, Warnungen, Dashboard-Link, Tunnel, Delegation, Entkoppeln). HTTPS (einfaches HTTP nur für ein Panel in einem privaten Netzwerk, mit einer Warnung in der App), keine Weiterleitungen, Antworten in der Größe begrenzt. Jede fehlgeschlagene Prüfung ist ein Fehler; es gibt keinen Weg „trotzdem fortfahren“.
- **Kopplungsprotokoll v1**, wie in `docs/vigil-pairing.md` von XDC Keel festgelegt: QR-Code nur per Smartphone, Passwort und 2FA in Keel, Freigabe durch einen Menschen mit einem 6-stelligen Code, danach signierte und einmalige Anfragen.
- **Vektoren zur Gegenprüfung.** `core/tests/vectors/vigil-v1.json`, erzeugt von einer unabhängigen Referenzimplementierung, damit Keel und Vigil nachweisen können, dass sie dasselbe Transkript, denselben Code und dieselben Signaturen berechnen.
- **Übergabe an den Computer per Delegation.** Das gekoppelte Smartphone übergibt einen Server im lokalen Netzwerk an den Computer, versiegelt mit einem Geheimnis, das nur auf dem Bildschirm des Computers angezeigt wird. Keel signiert jede Delegation, und der Computer prüft diese Signatur (Abschnitt 6.1 des Kopplungsvertrags).
- **Flutter-Bridge.** Das Crate `flutter_rust_bridge`, das den Kern für die Flutter-App bereitstellt.
- **Flutter-App, erste Ansichten.** Kopplung durch Scannen des QR-Codes von Keel, die Prüfung des 6-stelligen Codes, die Serverliste mit Ringen, die Serverseite (Keel öffnen, Tunnel, Warnungen, Entkoppeln) und die beiden Ansichten der Übergabe an den Computer. Geräte-Seed durch den Schlüsselspeicher der Plattform versiegelt; unter Android Bildschirme vor Screenshots verborgen. Nur dunkles Theme.
- **Vigil-Konto (optional).** Anmeldung mit Google oder dem X-Delta-Core-Konto (E-Mail, Passwort und Code der Zwei-Schritt-Bestätigung). Die Serverliste wird zwischen den Geräten des Nutzers synchronisiert, auf den Geräten verschlüsselt, sodass der Kontoserver sie nicht lesen kann. Ein neues Gerät kommt erst hinzu, nachdem der Nutzer denselben 6-stelligen Code auf beiden Bildschirmen verglichen und es auf einem vertrauenswürdigen Gerät genehmigt hat. Ein Smartphone, das auf einem Server Administrator ist, übergibt ihn über das Postfach des Kontos an die Computer des Kontos, ohne gemeinsames Netzwerk; Server, auf denen es nur Operator ist, erscheinen auf dem Computer als „abrir no telemóvel para autorizar“. Das Konto gewährt nie Zugriff auf einen Server. Siehe [account.md](account.md).
- **„Adicionar com código“ am Computer.** Ein Computer ohne Smartphone koppelt einen Server, indem er einen in Keel für einen Computer erstellten Code einfügt (gültig 5 Minuten, einmalig) und der Administrator den 6-stelligen Code in Keel genehmigt (Abschnitt 1.1 des Kopplungsvertrags). Ein solcher Computer kann keine anderen Geräte autorisieren.
- **Installer.** `Vigil-Setup-x64.exe` (pro Benutzer, ohne Administratorrechte, Eintrag im Startmenü, optionales Desktopsymbol, Deinstallationsprogramm), `Vigil-macOS.dmg` und `vigil-android.apk`, mit festen Download-Links und einem Abschnitt Download im README.
- **Maschinenfotos.** Jeder Server wird mit einem Foto seines Typs gezeigt (15 Typen, von Unsplash), nach dem `server.hardware.kind`, das Keel meldet. Die gezeichneten Maschinenbilder und die manuelle Auswahl sind entfallen.
- **Signierte Updates.** Die App prüft beim Start die GitHub Releases und installiert nur eine Version, die neuer ist als ihre eigene und in einem Manifest steht, das mit dem in die App eingebauten Release-Schlüssel signiert ist; Größe und SHA-256 jeder Datei werden geprüft. Windows und Linux ersetzen sich selbst und kehren zur vorherigen Version zurück, wenn die neue nicht innerhalb von 60 s startet; Android übergibt die geprüfte APK an den Installer des Systems; iOS und Builds für macOS in der Sandbox verlinken auf den Store oder die Release-Seite. Updates bleiben aus, bis ein Release-Schlüssel gepinnt ist.
- **Release-Workflow.** Ein Tag `vX.Y.Z` baut die Assets für Windows, macOS und Android, signiert das Update-Manifest und veröffentlicht das GitHub Release. Die CI baut die App außerdem bei jeder Änderung für Windows, Android, iOS und macOS.
- **iOS 15.5 oder neuer**, vom QR-Scanner verlangt.
- **Barrierefreiheit.** Deaktivierte Schaltflächen nutzen `text-2` (6.59:1) statt Text mit 38 %, und destruktive Schaltflächen in Dialogen nutzen die kritische Farbe.
- **Native Shells, noch nicht eingebunden.** Die Notch-Leiste für macOS (`NSPanel`) und das Symbol im Infobereich von Windows, in `native/`.
- **Dokumentation.** README, [Produktanforderungen](prd.md), [Architektur](architecture.md), [Design-System](design-system.md), Anleitung zum Mitwirken, Sicherheitsrichtlinie, Lizenz, CLA und Übersetzungen, mit den Grafiken, die `docs/assets/tools/build_docs_assets.py` erzeugt.

<img src="../assets/v1/footer-de.svg" width="100%" alt="XDC Vigil von X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
