<div align="center">

<img src="../assets/v1/header-de.svg" width="100%" alt="XDC Vigil — Begleit-App für XDC Keel. Deine Server immer im Blick, am Computer und auf dem Smartphone, hinzugefügt nur mit einem Code, den Keel anzeigt. In Entwicklung."/>

<br/><br/>

<a href="#download"><img src="../assets/v1/btn-download-de.svg" height="46" alt="Herunterladen"/></a>&nbsp;
<a href="#pairing"><img src="../assets/v1/btn-pairing-de.svg" height="46" alt="Koppeln"/></a>&nbsp;
<a href="#screens"><img src="../assets/v1/btn-screens-de.svg" height="46" alt="Ansichten"/></a>&nbsp;
<a href="#security-model"><img src="../assets/v1/btn-security-de.svg" height="46" alt="Sicherheit"/></a>

<p>
<a href="../../README.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/README.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/README.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/README.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/README.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<img src="../assets/v1/lang-de-on.svg" height="30" alt="Deutsch (diese Seite)"/>
</p>

</div>

> **Status: erster Prototyp (0.1.0), in Entwicklung.** Es wurde noch keine Version veröffentlicht; die Download-Links unten funktionieren ab der ersten. Die Ansichten weiter unten sind **Konzeptillustrationen mit Demodaten**, gezeichnet nach der Produktspezifikation, keine Screenshots einer fertigen App. Was sich in jeder Version ändert, steht im [CHANGELOG](CHANGELOG.md).

<a name="download"></a>
<img src="../assets/v1/download-de.svg" width="100%" alt="Den ersten Prototyp von XDC Vigil herunterladen: Installer für Windows 10 und 11, Disk-Image für macOS und APK für Android; die iPhone-App folgt später über den App Store."/>

**Diese Links zeigen immer auf die neueste Version und funktionieren, sobald die erste veröffentlicht ist.** Bis dahin zeigt die [Releases-Seite](https://github.com/X-Delta-Core/xdc-vigil.server/releases), wann es so weit ist.

| Plattform | Download | Erste Installation |
|---|---|---|
| **Windows 10 / 11** | [`Vigil-Setup-x64.exe`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-Setup-x64.exe) | Installiert nur für dein Benutzerkonto, ohne Administratorrechte, mit Eintrag im Startmenü und Deinstallationsprogramm. Zeigt SmartScreen „Der Computer wurde durch Windows geschützt“, klicke auf **Weitere Informationen** und dann auf **Trotzdem ausführen** |
| **macOS** | [`Vigil-macOS.dmg`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-macOS.dmg) | Öffne es und ziehe **Vigil** in **Programme**. Beim ersten Mal unter macOS 14 oder älter: Vigil mit der rechten Maustaste anklicken, **Öffnen** wählen und bestätigen. Unter macOS 15: einmal versuchen, es zu öffnen, dann **Systemeinstellungen → Datenschutz & Sicherheit** öffnen und auf **Dennoch öffnen** klicken |
| **Android** | [`vigil-android.apk`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/vigil-android.apk) | Auf dem Smartphone herunterladen und öffnen. Fragt Android nach, erlaube die Installation von Apps aus dem Browser (oder aus Dateien) und tippe auf **Installieren** |
| **iPhone** | Noch nicht | Phase 2, über den App Store |

- **Am einfachsten** geht es über [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Öffne **Einstellungen → Vigil** und klicke auf **Instalar a aplicação** (App installieren; die Oberfläche von Keel ist auf Portugiesisch). Keel zeigt einen QR-Code, der die APK direkt aufs Smartphone lädt, und die Links für den Computer.
- **Prototyp, noch ohne Code-Signatur.** Deshalb warnen Windows, macOS und Android bei der ersten Installation. Der SHA-256 jeder Datei steht in `vigil-update.json`, das mit jeder Version veröffentlicht und von X Delta Core signiert wird.
- **Updates kommen in der App an, signiert.** Windows installiert sie selbst, Android übergibt sie dem Installer des Systems. Unter macOS öffnet Vigil die Seite der Version, weil die App in Apples Sandbox läuft. Die iPhone-App wird sich über den App Store aktualisieren. Details stehen in der [Architektur](architecture.md#updates).

<a name="before-you-start"></a>
### Bevor du anfängst: Tailscale

Vigil spricht mit deinen Servern **nur über ein privates Netzwerk**, nie über das öffentliche Internet: Keel lehnt Anfragen von Vigil ab, die nicht aus einem solchen kommen, auch wenn sie korrekt signiert sind. Dein Smartphone und dein Computer müssen im selben privaten Netzwerk sein wie der Server. Empfohlen ist **Tailscale**:

1. **Auf dem Server**, in Keel: Öffne **Einstellungen → Vigil**, dann **Rede privada da aplicação** (das private Netzwerk der App), wähle **Tailscale** und füge einen Auth-Key aus deinem Tailscale-Konto ein. Keel installiert Tailscale, tritt deinem Tailnet bei und schaltet darin HTTPS ein. Der Installer des Keel-Servers kann dasselbe tun, wenn er einen Key bekommt.
2. **Auf dem Smartphone und dem Computer**: Installiere [Tailscale](https://tailscale.com/download) und melde dich mit **demselben Konto** an (demselben Tailnet).
3. **Koppeln wie gewohnt.** Die Adresse im Code von Keel ist jetzt die private Adresse des Servers (zum Beispiel `https://server.your-tailnet.ts.net`).

NetBird, ZeroTier, dasselbe lokale Netzwerk oder ein anderes VPN (WireGuard, Headscale) funktionieren auch; wähle es in derselben Einstellung von Keel. Bevor du einen Code scannst oder einfügst, zeigt Vigil eine kurze Checkliste. Ist ein Gerät nicht im Netzwerk, sagt die App „Fora da rede privada. Ligue o Tailscale…“ (nicht im privaten Netzwerk, schalte Tailscale ein) und bietet eine Schaltfläche an, um Tailscale zu öffnen oder herunterzuladen.

<a name="what-it-is"></a>
<img src="../assets/v1/sec-01-de.svg" width="100%" alt="01 — Was es ist"/>

**Vigil ist die Begleit-App zu [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server).** Am Computer (macOS und Windows) hat sie kein gewöhnliches Fenster: Sie sitzt in der Kamera-Notch oder in einer kleinen schwarzen Kapsel oben am Bildschirm, mit einem Symbol pro Server; fahre mit der Maus darüber für eine Legende, klicke oder drücke Ctrl+Alt+V für die Flotten-Schublade. Auf dem Smartphone (zuerst Android, später iOS) ist sie eine App mit Flotte, Warnungen, Tunneln und Schnellaktionen. Beide beantworten eine Frage, viele Male am Tag: *Ist alles in Ordnung, was ich in Produktion habe?*

Sie ist für Menschen gedacht, die einen oder mehrere Server mit XDC Keel betreiben, etwa Entwickler, Agenturen und IT-Teams, und die heute einen Browser öffnen, das Panel aufrufen und sich anmelden müssen, nur um zu sehen, ob ein Server in Ordnung ist.

**Was Vigil nicht ist.** Vigil ist kein Web-Dashboard und kein Cloud-Dienst, der die Daten deiner Server hält: Die Daten gehen vom Server zu deinem Gerät und nirgendwo sonst hin. Vigil ersetzt auch XDC Keel nicht. Keel bleibt das vollständige Panel; Vigil ist seine Fernbedienung und öffnet Keel, wenn du es brauchst.

<a name="screens"></a>
<img src="../assets/v1/sec-02-de.svg" width="100%" alt="02 — Ansichten, entworfen, noch nicht gebaut"/>

<sub>Konzeptillustrationen, aus der Spezifikation mit Demodaten erzeugt (Maschinennamen wie <code>prod-web-01</code> sind Beispiele). Sie zeigen das geplante Design, keine gemessenen Ergebnisse. Maschinen sind hier als Liniensymbole gezeichnet; die App zeigt stattdessen ein Foto jedes Maschinentyps.</sub>

<img src="../assets/v1/screen-notch-de.svg" width="100%" alt="Die Notch: ein Symbol pro Maschine. Grau heißt alles gut, Bernstein ist eine Warnung, Koralle ist kritisch. Beim Darüberfahren zeigt eine Legende Name und Zustand jeder Maschine in einer Zeile."/>

<img src="../assets/v1/screen-ring-de.svg" width="100%" alt="Die Flotten-Schublade: Jede Maschine ist als drei konzentrische Ringe (Festplatte, Speicher, CPU) um ihr eigenes Bild gezeichnet. Die Maschine, die Aufmerksamkeit braucht, ist größer und in der Mitte. Ein gestrichelter Platz koppelt eine weitere Maschine."/>

<img src="../assets/v1/screen-server-de.svg" width="100%" alt="Die Serverseite: Ringe und Maschinenbild, Zustand, System und Laufzeit; die Aktionen Keel öffnen, Tunnel und Terminal; die Tabs Leistung, Platten, Zugriff, Dienste und Aktionen; eine Bestätigung, die sagt, dass die Aktion ins Audit-Log von Keel kommt."/>

<img src="../assets/v1/screen-fleet-de.svg" width="100%" alt="Flottenanalyse, aus der Schublade geöffnet: Kennzahlen, eine Vergleichstabelle aller Maschinen mit Balken für CPU, Speicher und Festplatte, eine Festplatten-Prognose und ein CPU-Verlauf, über 24 Stunden, 7 oder 30 Tage (die Zeiträume sind geplant)."/>

<img src="../assets/v1/screen-mobile-de.svg" width="100%" alt="Die Smartphone-App: der Tab Flotte mit der Maschine, die Aufmerksamkeit braucht, in großen Ringen, und der Kopplungsbildschirm mit dem sechsstelligen Code, der mit dem in Keel verglichen wird."/>

Das Design (Farben, Schrift, die Notch-Glyphen, die Ringe und die Maschinenfotos) ist im [Design-System](design-system.md) beschrieben. Jede Maschine wird mit einem Foto ihres Typs gezeigt (Mac mini, VPS, Raspberry Pi und andere), ausgewählt nach dem, was XDC Keel auf dem Server erkennt.

<a name="pairing"></a>
<img src="../assets/v1/sec-03-de.svg" width="100%" alt="03 — Koppeln, per Smartphone oder per Code, in Keel bestätigt"/>

**Ein Server lässt sich nur mit einem Code hinzufügen, den das XDC Keel genau dieses Servers anzeigt:** mit einem Smartphone als QR-Code gescannt oder, auf einem Computer ohne Smartphone, als Text eingefügt. Es gibt kein Feld, um eine Adresse, ein Token oder ein gemeinsames Passwort einzugeben. Ohne einen Code aus Keel gibt es keine Kopplung.

<img src="../assets/v1/flow-pairing-de.svg" width="100%" alt="Kopplungsablauf: Angebot in Keel, Scannen und Anfrage auf dem Smartphone, Prüfung der Signatur von Keel, Freigabe durch einen Menschen in Keel, Delegation an den Computer oder ein dort eingefügter Code."/>

1. **Angebot, in Keel.** Sobald das private Netzwerk eingerichtet ist (siehe [Bevor du anfängst](#before-you-start)), gibt unter **Einstellungen → Vigil** ein Administrator erneut sein Passwort und seinen 2FA-Code ein (Keel verlangt dafür, dass 2FA aktiv ist) und wählt die Rolle des Geräts (Operator oder Administrator). Keel zeigt einen QR-Code, der **120 Sekunden** gilt und **einmal** verwendet werden kann.
2. **Scannen und anfragen, auf dem Smartphone.** Der QR-Code enthält die Adresse des Panels, das Einmal-Token und **den öffentlichen Identitätsschlüssel von Keel**. Das Smartphone pinnt diesen Schlüssel vor jedem Netzwerkverkehr, sodass sich ein Proxy dazwischen nicht als Keel ausgeben kann. Es sendet seinen eigenen öffentlichen Ed25519-Schlüssel, der auf dem Smartphone erzeugt wird; der private Schlüssel verlässt das Gerät nie.
3. **Prüfen.** Keel antwortet mit einem 6-stelligen Code und einer Signatur über den gesamten Austausch. Das Smartphone prüft die Signatur gegen den Schlüssel aus dem QR-Code und bricht ab, wenn sie nicht passt.
4. **Freigabe durch einen Menschen, in Keel.** Der Administrator vergleicht den Code auf dem Smartphone mit dem in Keel und klickt auf **Genehmigen**. Eine Anfrage, die niemand genehmigt, verfällt nach 5 Minuten.
5. **Computer, per Delegation oder per Code.** Der Computer hat keinen eigenen Kamera-Schritt. Entweder delegiert ihn ein Smartphone, das auf diesem Server **Administrator** ist: indem es den QR-Code des Computers scannt, oder automatisch über das Vigil-Konto (nächster Abschnitt). Der Server wird dann versiegelt und von Keel signiert übergeben. Oder der Computer nutzt, ganz ohne Smartphone, **Adicionar com código** („mit Code hinzufügen“): In Keel erstellt der Administrator einen Code für einen Computer (gültig **5 Minuten**, einmalig) und fügt ihn am Computer ein, der dann die Schritte 3 und 4 selbst durchläuft. Ein so gekoppelter Computer kann keine anderen Geräte autorisieren. Wird ein Smartphone in Keel widerrufen, werden auch die Computer widerrufen, an die es delegiert hat.

Das genaue Protokoll, gemeinsam mit XDC Keel, steht in [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (auf Englisch). Beide Repositories implementieren genau dieses Dokument.

<a name="account"></a>
<img src="../assets/v1/sec-04-de.svg" width="100%" alt="04 — Vigil-Konto, optional, Ende-zu-Ende-verschlüsselt"/>

**Das Vigil-Konto ist optional.** Es hält dieselbe Serverliste auf allen deinen Geräten und lässt das Smartphone Server an den Computer übergeben, ohne im selben Netzwerk zu sein. Vigil funktioniert auch ohne Konto vollständig.

<img src="../assets/v1/flow-account-de.svg" width="100%" alt="Vigil-Konto: Anmeldung mit Google oder dem X-Delta-Core-Konto, das neue Gerät wartet, beide Bildschirme zeigen dieselben 6 Ziffern und ein vertrauenswürdiges Gerät genehmigt es, die Serverliste bleibt verschlüsselt, und das Smartphone übergibt Server über das Postfach des Kontos an den Computer."/>

- **Anmelden** mit Google (im Browser des Systems) oder mit dem X-Delta-Core-Konto (E-Mail, Passwort und, wenn aktiviert, der Code der Zwei-Schritt-Bestätigung). Einen anderen Anbieter gibt es nicht.
- **Ein Gerät hinzufügen:** Ein neues Gerät wartet, bis ein Gerät, das schon im Konto ist, es genehmigt. Beide Bildschirme zeigen denselben **6-stelligen Code**; du prüfst ihn und tippst auf dem vertrauenswürdigen Gerät auf **Genehmigen**.
- **Zero Knowledge:** Die Serverliste wird auf deinen Geräten mit einem Schlüssel verschlüsselt, den der Kontoserver nie sieht. Er hält keine Servernamen, Adressen oder Schlüssel im Klartext.
- **Automatische Übergabe:** Bei geöffneter App delegiert ein Smartphone, das auf einem Server **Administrator** ist, diesen an die Computer des Kontos und schickt ihn über das Postfach des Kontos, versiegelt für diesen Computer. Server, auf denen das Smartphone nur Operator ist, erscheinen auf dem Computer als „abrir no telemóvel para autorizar“ (zum Autorisieren auf dem Smartphone öffnen); der Computer kann sie auch mit einem Code aus Keel hinzufügen.
- **Das Konto gewährt nie Zugriff auf einen Server.** Jedes Gerät braucht weiterhin seine eigene Kopplung mit Keel, seinen eigenen Schlüssel und die Genehmigung in Keel. Gehen alle Geräte verloren, ist die verschlüsselte Liste verloren; die App warnt, bevor sie eine neue, leere anlegt.

Das vollständige Design (Schlüssel, Verschlüsselung, der Vergleich der 6 Ziffern, das Postfach und was der Kontoserver sehen kann und was nicht) steht in [account.md](account.md).

<a name="security-model"></a>
<img src="../assets/v1/sec-05-de.svg" width="100%" alt="05 — Sicherheitsmodell, Sicherheit ist die Architektur"/>

Sicherheit ist keine Funktion von Vigil; sie ist die Art, wie Vigil gebaut ist.

**Keine neue Tür auf dem Server und keine im Internet.** Vigil spricht mit dem Keel-Panel, das du schon betreibst, nur über dein privates Netzwerk (Tailscale empfohlen). Es verlangt vom Server nicht, irgendetwas zum Internet hin zu öffnen, und Keel lehnt Anfragen von Vigil aus dem öffentlichen Internet ab.

**Vertrauen beginnt in Keel, vor einem Menschen.** Um einen Server hinzuzufügen, braucht es einen Code, den Keel anzeigt (als QR-Code oder auf einem Computer eingefügt), das Passwort des Kontos, den 2FA-Code und einen Administrator, der das Gerät nach dem Vergleich eines Codes genehmigt. Das Vigil-Konto ersetzt das nie.

**Schlüssel bleiben auf dem Gerät.** Jedes Gerät hat sein eigenes Schlüsselpaar. Der private Schlüssel wird durch den Schlüsselspeicher der Plattform geschützt (Keychain auf Apple-Geräten, Android Keystore, DPAPI unter Windows) und verlässt das Gerät nie. Keel speichert nur öffentliche Schlüssel.

**Keine Bearer-Tokens, die man stehlen könnte.** Nach dem Koppeln ist jede Anfrage mit dem Geräteschlüssel signiert, trägt die Uhrzeit und eine einmalige Nonce und wird von Keel geprüft.

**Nichts läuft hinter dem Rücken von Keel.** Aktionen werden von Keel ausgeführt und in das Audit-Log von Keel geschrieben. Die Bestätigung jeder Aktion auf dem Gerät per Biometrie ist für den ersten Android-Meilenstein geplant.

| Ebene | Was sie schützt |
|---|---|
| Kopplung | Code nur aus Keel (QR-Code für ein Smartphone, 120 s; eingefügter Code für einen Computer, 5 min), einmalig; Schlüssel von Keel aus dem Code gepinnt; Passwort und 2FA; 6-stelliger Code, von einem Menschen in Keel verglichen und genehmigt |
| Verbindung | Nur privates Netzwerk (Tailscale empfohlen; NetBird, ZeroTier, das lokale Netzwerk oder ein anderes VPN): Keel antwortet Vigil nur aus privaten Adressbereichen. HTTPS im Tailnet mit Tailscale Serve; sonst einfaches HTTP im privaten Netzwerk, mit einer Warnung in der App, und die Anfragen bleiben signiert |
| Anfragen | Ed25519-Signatur über Methode, Pfad, Zeit, Nonce und Hash des Bodys; Keel lehnt eine Uhr ab, die mehr als 60 s abweicht, eine Nonce, die in den letzten 10 Minuten gesehen wurde, ein widerrufenes Gerät oder eine falsche Signatur |
| Rollen | In Keel gewählt, wenn der QR-Code erstellt wird: **Operator** (Zustand, Warnungen, Dashboard öffnen) oder **Administrator** (zusätzlich Tunnel und Delegation an einen Computer) |
| Gerät | Privater Schlüssel durch den Schlüsselspeicher der Plattform versiegelt; Bildschirme unter Android vor Screenshots verborgen; Passwörter und 2FA-Codes werden nie gespeichert. Eine App-Sperre per Biometrie oder PIN ist geplant |
| Verlust eines Geräts | In Keel unter **Einstellungen → Vigil** widerrufen; sein Schlüssel wird sofort nicht mehr akzeptiert |
| Updates | Nur ein Release, das mit dem Release-Schlüssel von X Delta Core signiert ist, dessen öffentliche Hälfte in die App eingebaut ist; nie eine ältere Version; jede Datei wird vor der Installation gegen die signierte Liste geprüft. Unter Android fragt zuerst der Installer des Systems; unter iOS installiert der App Store die Updates |
| Vigil-Konto | Optional; Serverliste auf den Geräten verschlüsselt (Zero Knowledge); ein neues Gerät braucht einen 6-stelligen Code, der auf zwei Bildschirmen verglichen wird; jede Kontoanfrage mit einem Geräteschlüssel signiert; gewährt nie Zugriff auf einen Server |
| Audit | Kopplung, Widerruf und jede Aktion werden im Audit-Log von Keel festgehalten |

Das Bedrohungsmodell und das Format der signierten Anfragen stehen in der [Architektur](architecture.md). Eine Sicherheitslücke gefunden? Bitte öffne kein öffentliches Issue; siehe [SECURITY.md](SECURITY.md).

<a name="platforms"></a>
<img src="../assets/v1/sec-06-de.svg" width="100%" alt="06 — Plattformen, Status"/>

| Plattform | Geplante Form | Status |
|---|---|---|
| **macOS** | Notch-Leiste mit Hover-Legende und Flotten-Schublade (eine Kapsel auf Bildschirmen ohne Notch); Eintrag in der Menüleiste; kein Dock-Symbol und kein App-Fenster | In Entwicklung: geschrieben (Leiste, Schublade, Eintrag in der Menüleiste, ⌃⌥V, Start bei der Anmeldung), noch nicht auf einem Mac kompiliert und getestet; Disk-Image |
| **Windows** | Schwarze Kapsel oben in der Mitte des Bildschirms mit Hover-Legende und Flotten-Schublade; Symbol und Menü im Infobereich; kein Fenster in der Taskleiste | In Entwicklung: Kapsel, Schublade, Infobereich, Ctrl+Alt+V, optionaler Start mit Windows, Installer, Kopplung mit einem Code aus Keel, Server vom Smartphone oder aus dem Konto, signierte Updates |
| **Android** | App mit den Tabs Flotte, Warnungen, Tunnel und Konto; scannt den QR-Code von Keel | In Entwicklung: Kopplung per QR-Code, Serverliste und Serverseite, Tunnel, Delegation an den Computer, Vigil-Konto, signierte Updates |
| **iOS** | Wie Android; iOS 15.5 oder neuer | Später |
| **Vigil-Agent** (Mac oder PC ohne Keel) | Nur Metriken, eine kurze Liste sicherer Aktionen | Geplant |
| **Relay und Push-Benachrichtigungen** | Für Server ohne öffentliche Adresse; verschlüsselter Push | Geplant für Kopplungsprotokoll v2 |

Vigil braucht einen Server mit **[XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) und dessen Vigil-Modul** (**Einstellungen → Vigil**) sowie ein privates Netzwerk, das sich der Server und deine Geräte teilen ([Bevor du anfängst](#before-you-start)).

<a name="documents"></a>
<img src="../assets/v1/sec-07-de.svg" width="100%" alt="07 — Dokumente, wo du mehr liest"/>

| Dokument | Was es behandelt |
|---|---|
| [Produktanforderungen](prd.md) | Problem, Nutzer, Ziele und Nicht-Ziele, Funktionen pro Plattform, Kopplung, Tunnel, Schnellaktionen, Rollen, Erfolgsmetriken, Meilensteine |
| [Architektur](architecture.md) | Flutter-UI, gemeinsamer Rust-Kern, native Shells für Notch und Infobereich, Schlüsselspeicher, Bedrohungsmodell, signierte Anfragen, Signaturen und Releases |
| [Vigil-Konto](account.md) | Das optionale Konto: Anmeldung, Schlüssel, die verschlüsselte Serverliste, ein Gerät hinzufügen, das Postfach für die Übergabe, Grenzen |
| [Design-System](design-system.md) | Tokens für Farbe, Schrift, Abstände, Radien und Bewegung; die Notch, Ringe, Maschinenfotos, Karten, Schaltflächen und Zustände |
| [Kopplungsprotokoll v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) | Der Vertrag zwischen Vigil und XDC Keel (im Keel-Repository, auf Englisch) |
| [Mitwirken](CONTRIBUTING.md) | Einrichtung von Flutter und Rust, Dateisignaturen, das CLA und Reviews |
| [Changelog](CHANGELOG.md) · [Sicherheit](SECURITY.md) | Versionen, und wie du eine Sicherheitslücke vertraulich meldest |

<a name="licence"></a>
<img src="../assets/v1/sec-08-de.svg" width="100%" alt="08 — Lizenz, source-available"/>

Der Code ist **öffentlich, für alle kostenlos zu lesen und zu nutzen**, auch in einem Unternehmen, unter der [XDC Source-Available License 1.0](../../LICENSE). Er ist kein Open Source: Er **darf nicht verändert, weiterverkauft, weiterverbreitet oder als Dienst angeboten werden**, und die Signaturen des Autors dürfen nicht entfernt werden.

- Jede Quelldatei trägt eine `XDC-SIG`-Signaturzeile, hinzugefügt mit `python scripts/sign.py` und automatisch geprüft.
- Du willst eine Verbesserung vorschlagen? Öffne einen Pull Request: Unterschreibe einmal das [CLA](CLA.md), die Prüfungen laufen automatisch, und der PR bleibt offen, bis der Autor ihn prüft und annimmt. Siehe [CONTRIBUTING](CONTRIBUTING.md).
- «X Delta Core», «XDC», «Vigil», «XDC Vigil» und «XDC Keel» sowie das Logo kennzeichnen diese Produkte und dürfen nicht für ein anderes verwendet werden.
- Die Maschinenfotos stammen von [Unsplash](https://unsplash.com) unter der Unsplash License; die Fotografen sind in [`app/assets/servers/CREDITS.md`](../../app/assets/servers/CREDITS.md) genannt.

<br/>

<img src="../assets/v1/footer-de.svg" width="100%" alt="XDC Vigil von X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>

<p align="center"><sub>© 2026 X Delta Core · Autor <a href="https://github.com/Leonwardo">@Leonwardo</a> · Grafiken erzeugt mit <code>docs/assets/tools/build_docs_assets.py</code></sub></p>
