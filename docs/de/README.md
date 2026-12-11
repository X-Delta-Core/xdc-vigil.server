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

> **Status: Version 0.2.0, ein Prototyp in Entwicklung.** Windows ist gebaut und läuft; die Android-App ist gebaut, wartet aber noch auf einen Test auf einem physischen Smartphone; macOS ist geschrieben, wurde aber nie auf einem Mac ausgeführt; iOS kommt später. Jede Änderung an `main` veröffentlicht automatisch einen unsignierten Prototyp, und die Tags `v0.1.5` und `v0.2.0` existieren im Repository. Was sich in jeder Version ändert, steht im [CHANGELOG](CHANGELOG.md). Die animierten Bilder unten sind **echte App-Ansichten, aus dem Code der App mit Demodaten gerendert** (Server `demo-*.example`), keine Bildschirmaufnahmen und keine echte Flotte; die SVG-Karten sind frühe Konzeptillustrationen.

<a name="download"></a>
<img src="../assets/v1/download-de.svg" width="100%" alt="Den Prototyp von XDC Vigil herunterladen: Installer für Windows 10 und 11, Disk-Image für macOS und APK für Android; die iPhone-App folgt später über den App Store."/>

**Diese Links zeigen immer auf die neueste Version.** Öffnet sich einer nicht, zeigt die [Releases-Seite](https://github.com/X-Delta-Core/xdc-vigil.server/releases), was veröffentlicht ist. Das macOS-Disk-Image wurde nie auf einem Mac getestet.

| Plattform | Download | Erste Installation |
|---|---|---|
| **Windows 10 / 11** | [`Vigil-Setup-x64.exe`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-Setup-x64.exe) | Installiert nur für dein Benutzerkonto, ohne Administratorrechte, mit Eintrag im Startmenü und Deinstallationsprogramm. Zeigt SmartScreen „Der Computer wurde durch Windows geschützt“, klicke auf **Weitere Informationen** und dann auf **Trotzdem ausführen** |
| **macOS** | Notch-Leiste mit Hover-Legende und Flotten-Schublade (eine Kapsel auf Bildschirmen ohne Notch); Eintrag in der Menüleiste; kein Dock-Symbol und kein App-Fenster | Geschrieben (Leiste, Schublade, Eintrag in der Menüleiste, ⌃⌥V, Start bei der Anmeldung) und von der CI auf einem macOS-Runner gebaut, aber nie auf einem Mac ausgeführt oder getestet; Disk-Image aus dem Release-Workflow |
| **Android** | App mit den Tabs Frota (Flotte), Alertas (Warnungen) und Definições (Einstellungen); scannt den QR-Code von Keel | App gebaut; noch auf einem physischen Smartphone zu testen: Kopplung per QR-Code, Flotte und Serverseite, Tunnel, ein Projekt neu starten, Sperre mit PIN und Biometrie, Verbindung zu einem Computer, signierte Updates |
| **iPhone** | Noch nicht | Phase 2, über den App Store |

- **Am einfachsten** geht es über [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Öffne **Einstellungen → Vigil** und klicke auf **Instalar a aplicação** (App installieren; die Oberfläche von Keel ist auf Portugiesisch). Keel zeigt einen QR-Code, der die APK direkt aufs Smartphone lädt, und die Links für den Computer.
- **Prototyp, noch ohne Code-Signatur.** Deshalb warnen Windows, macOS und Android bei der ersten Installation. Der SHA-256 jeder Datei steht in `vigil-update.json`, das mit jeder Version veröffentlicht und von X Delta Core signiert wird.
- **Updates kommen in der App an, signiert.** Windows installiert sie selbst (und kehrt zur vorherigen Version zurück, wenn die neue nicht innerhalb von 60 s startet), Android übergibt sie dem Installer des Systems. Automatisch zu installieren ist optional. Unter macOS öffnet Vigil die Seite der Version, weil die App in Apples Sandbox läuft. Die iPhone-App wird sich über den App Store aktualisieren. Details stehen in der [Architektur](architecture.md#updates).
- **Die App ist vorerst auf Portugiesisch.** Die Dokumente sind übersetzt; die Ansichten der App selbst noch nicht.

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

<sub>Die fünf SVG-Karten unten sind frühe Konzeptillustrationen, aus der Spezifikation mit Demodaten erzeugt (Maschinennamen wie <code>prod-web-01</code> sind Beispiele). Die App wurde inzwischen neu gestaltet (goldene Identität, Tab-Leiste aus Glas, ein Bild für jeden Maschinentyp); die animierten Bilder danach zeigen die echten Ansichten.</sub>

<img src="../assets/v1/screen-notch-de.svg" width="100%" alt="Die Notch: ein Symbol pro Maschine. Grau heißt alles gut, Bernstein ist eine Warnung, Koralle ist kritisch. Beim Darüberfahren zeigt eine Legende Name und Zustand jeder Maschine in einer Zeile."/>

<img src="../assets/v1/screen-ring-de.svg" width="100%" alt="Die Flotten-Schublade: Jede Maschine ist als drei konzentrische Ringe (Festplatte, Speicher, CPU) um ihr eigenes Bild gezeichnet. Die Maschine, die Aufmerksamkeit braucht, ist größer und in der Mitte. Ein gestrichelter Platz koppelt eine weitere Maschine."/>

<img src="../assets/v1/screen-server-de.svg" width="100%" alt="Die Serverseite: Ringe und Maschinenbild, Zustand, System und Laufzeit; die Aktionen Keel öffnen, Tunnel und Terminal; die Tabs Leistung, Platten, Zugriff, Dienste und Aktionen; eine Bestätigung, die sagt, dass die Aktion ins Audit-Log von Keel kommt."/>

<img src="../assets/v1/screen-fleet-de.svg" width="100%" alt="Flottenanalyse, aus der Schublade geöffnet: Kennzahlen, eine Vergleichstabelle aller Maschinen mit Balken für CPU, Speicher und Festplatte, eine Festplatten-Prognose und ein CPU-Verlauf, über 24 Stunden, 7 oder 30 Tage (die Zeiträume sind geplant)."/>

<img src="../assets/v1/screen-mobile-de.svg" width="100%" alt="Die Smartphone-App: der Tab Flotte mit der Maschine, die Aufmerksamkeit braucht, in großen Ringen, und der Kopplungsbildschirm mit dem sechsstelligen Code, der mit dem in Keel verglichen wird."/>

#### So sieht es aus und so funktioniert es

<sub>Echte App-Ansichten, aus dem Code der App mit Demodaten gerendert, keine Bildschirmaufnahmen. Was in Keel geschieht (den Code erstellen, genehmigen), ist im Text beschrieben, nicht gezeichnet. Der Text der App ist auf Portugiesisch.</sub>

<table>
<tr>
<td align="center" valign="top"><img src="../assets/v1/flows/pairing-phone.gif" width="300" alt="Ein Smartphone koppeln, mit Demodaten: der Willkommensbildschirm, der aus dem QR-Code von Keel gefundene Server mit dem Gerätenamen, der sechsstellige Code, der in Keel auf Genehmigung wartet, und der hinzugefügte Server."/><br/><sub><b>Ein Smartphone koppeln</b>: QR-Code aus Keel, sechsstelliger Code, Genehmigung in Keel.</sub></td>
<td align="center" valign="top"><img src="../assets/v1/flows/fleet-alerts-phone.gif" width="300" alt="Flotte und Warnungen auf dem Smartphone, mit Demodaten: der Satz zur Flotte und die Ringe, der Tab Warnungen, eine Serverseite mit CPU, Speicher, Festplatte und Netzwerk, das Leistungsdiagramm, die Sites und ihre Warnungen."/><br/><sub><b>Flotte und Warnungen</b>: was zuerst Aufmerksamkeit braucht, dann die Serverseite.</sub></td>
<td align="center" valign="top"><img src="../assets/v1/flows/update-phone.gif" width="300" alt="Signiertes Update auf dem Smartphone, mit Demodaten: Ein Update ist verfügbar, es wird mit Fortschrittsanzeige geladen, dann zeigt die App, dass sie aktualisiert wurde."/><br/><sub><b>Signiertes Update</b>: prüfen, laden, verifizieren, installieren.</sub></td>
</tr>
</table>

<img src="../assets/v1/flows/desktop-fleet.gif" width="100%" alt="Die Desktop-App, mit Demodaten: die Kapsel oben am Bildschirm, die Flotten-Schublade mit Ringen und Zahlen der Flotte, eine Serverseite mit ihren Tabs, die Diagnose und die Analysetabelle der Flotte."/>

<sub><b>Der Computer</b> (Windows; die macOS-Version ist geschrieben, aber nicht auf einem Mac getestet): die Kapsel, die mit einem Klick oder Ctrl+Alt+V geöffnete Schublade, eine Serverseite und die Analyse der Flotte.</sub>

<img src="../assets/v1/flows/desktop-add-code.gif" width="100%" alt="Einen Server auf einem Computer mit einem Code hinzufügen, mit Demodaten: eine leere Schublade, das Blatt zum Hinzufügen eines Servers, die Ansicht Mit Code hinzufügen, der eingefügte Code, der sechsstellige Code, der in Keel auf Genehmigung wartet, und der hinzugefügte Server."/>

<sub><b>Einen Computer mit einem Code hinzufügen</b>: kein Smartphone nötig. Der Code wird in Keel erstellt (5 Minuten gültig, einmalig) und hier eingefügt; dann wird der sechsstellige Code in Keel genehmigt.</sub>

Das Design (Farben, Schrift, die Notch-Glyphen, die Ringe und die Maschinenbilder) ist im [Design-System](design-system.md) beschrieben. Jede Maschine wird mit einem Bild ihres Typs gezeigt (Mac mini, VPS, Raspberry Pi und andere), ausgewählt nach dem, was XDC Keel auf dem Server erkennt.

<a name="pairing"></a>
<img src="../assets/v1/sec-03-de.svg" width="100%" alt="03 — Koppeln, per Smartphone oder per Code, in Keel bestätigt"/>

**Ein Server lässt sich nur mit einem Code hinzufügen, den das XDC Keel genau dieses Servers anzeigt:** mit einem Smartphone als QR-Code gescannt oder, auf einem Computer ohne Smartphone, als Text eingefügt. Es gibt kein Feld, um eine Adresse, ein Token oder ein gemeinsames Passwort einzugeben. Ohne einen Code aus Keel gibt es keine Kopplung.

<img src="../assets/v1/flow-pairing-de.svg" width="100%" alt="Kopplungsablauf: Angebot in Keel, Scannen und Anfrage auf dem Smartphone, Prüfung der Signatur von Keel, Freigabe durch einen Menschen in Keel, Delegation an den Computer oder ein dort eingefügter Code."/>

1. **Angebot, in Keel.** Sobald das private Netzwerk eingerichtet ist (siehe [Bevor du anfängst](#before-you-start)), gibt unter **Einstellungen → Vigil** ein Administrator erneut sein Passwort und seinen 2FA-Code ein (Keel verlangt dafür, dass 2FA aktiv ist) und wählt die Rolle des Geräts (Operator oder Administrator). Keel zeigt einen QR-Code, der **120 Sekunden** gilt und **einmal** verwendet werden kann.
2. **Scannen und anfragen, auf dem Smartphone.** Der QR-Code enthält die Adresse des Panels, das Einmal-Token und **den öffentlichen Identitätsschlüssel von Keel**. Das Smartphone pinnt diesen Schlüssel vor jedem Netzwerkverkehr, sodass sich ein Proxy dazwischen nicht als Keel ausgeben kann. Es sendet seinen eigenen öffentlichen Ed25519-Schlüssel, der auf dem Smartphone erzeugt wird; der private Schlüssel verlässt das Gerät nie.
3. **Prüfen.** Keel antwortet mit einem 6-stelligen Code und einer Signatur über den gesamten Austausch. Das Smartphone prüft die Signatur gegen den Schlüssel aus dem QR-Code und bricht ab, wenn sie nicht passt.
4. **Freigabe durch einen Menschen, in Keel.** Der Administrator vergleicht den Code auf dem Smartphone mit dem in Keel und klickt auf **Genehmigen**. Eine Anfrage, die niemand genehmigt, verfällt nach 5 Minuten.
5. **Computer, per Verbindung mit einem Smartphone oder per Code.** Der Computer hat keinen eigenen Kamera-Schritt. Entweder wird er **einmal mit einem Smartphone verbunden**: Vigil am Computer (Einstellungen, „Ligar telemóvel“) zeigt einen QR-Code, und das Smartphone scannt ihn (Einstellungen, „Computadores“); von da an wird jeder Server, auf dem dieses Smartphone **Administrator** ist, versiegelt und von Keel signiert über Tailscale an den Computer übergeben, ohne Konto und ohne Relay. Oder der Computer nutzt, ganz ohne Smartphone, **Adicionar com código** („mit Code hinzufügen“): In Keel erstellt der Administrator einen Code für einen Computer (gültig **5 Minuten**, einmalig) und fügt ihn in Vigil ein, das dann die Schritte 3 und 4 selbst durchläuft. Ein so gekoppelter Computer kann keine anderen Geräte autorisieren. Wird ein Smartphone in Keel widerrufen, werden auch die Computer widerrufen, an die es Server übergeben hat.

Das genaue Protokoll, gemeinsam mit XDC Keel, steht in [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (auf Englisch). Beide Repositories implementieren genau dieses Dokument.

<a name="account"></a>
## 04 · Smartphone und Computer, direkt verbunden

**In Version 0.2.0 gibt es kein Vigil-Konto.** Ein Online-Konto (Anmeldung mit Google oder X Delta Core, verschlüsselte Serverliste) wurde serverseitig entworfen und gebaut und am 9. Dezember 2026 aus der App und aus dem Rust-Kern entfernt; die App meldet sich nirgends an, und nichts über dich oder deine Server wird auf den Servern von X Delta Core gespeichert. Das Design bleibt als Spezifikation in [account.md](account.md) erhalten. Was die App heute tut:

<img src="../assets/v1/flows/phone-computer-link.gif" width="100%" alt="Einen Computer und ein Smartphone verbinden, mit Demodaten: Der Computer zeigt einen QR-Code auf der Seite Ligar telemóvel, und das Smartphone zeigt seine Seite Computadores mit der Schaltfläche Ligar computador."/>

<sub>Echte App-Ansichten, aus dem Code der App mit Demodaten gerendert, keine Bildschirmaufnahme. In dieser Demo steht auf der Seite des Computers „Indisponível“, weil es keinen echten Listener gibt.</sub>

- **Einmal verbinden.** Der Computer zeigt einen QR-Code (Einstellungen, „Ligar telemóvel“); das Smartphone scannt ihn (Einstellungen, „Computadores“, „Ligar computador“). Der Computer lauscht auf TCP-Port 47390 (oder den nächsten neun), solange Vigil läuft, und beide müssen im selben Tailscale-Netzwerk sein.
- **Server folgen dem Smartphone.** Sobald das Smartphone einen Server hält, auf dem es **Administrator** ist, und der Computer ihn noch nicht hat, bittet das Smartphone das Keel dieses Servers, den eigenen Schlüssel des Computers zu registrieren, versiegelt, was Keel signiert hat, und liefert es an den Computer, der jede Signatur von Keel prüft. Das läuft nach jeder Kopplung, wenn die App in den Vordergrund zurückkehrt, und alle 2 Minuten, solange sie offen ist. Server, auf denen das Smartphone nur Operator ist, können nicht übergeben werden: Füge sie am Computer mit einem Code aus Keel hinzu.
- **Entfernen folgt ebenfalls.** Ein auf dem Smartphone entfernter Server wird vom Computer in Keel widerrufen und dort vergessen.
- **Windows-Firewall.** Die Seite der Verbindung bietet „Permitir na firewall“: Eine Administrator-Abfrage fügt eine eingehende Regel für Vigil auf den Ports 47390-47399 hinzu, nur für private und Tailscale-Quellen.
- **Jedes Gerät behält seinen eigenen Schlüssel und seinen eigenen Zugriff**, widerrufbar in Keel. Die Verbindung gewährt nie von sich aus Zugriff.

<a name="security-model"></a>
<img src="../assets/v1/sec-05-de.svg" width="100%" alt="05 — Sicherheitsmodell, Sicherheit ist die Architektur"/>

Sicherheit ist keine Funktion von Vigil; sie ist die Art, wie Vigil gebaut ist.

**Keine neue Tür auf dem Server und keine im Internet.** Vigil spricht mit dem Keel-Panel, das du schon betreibst, nur über dein privates Netzwerk (Tailscale empfohlen). Es verlangt vom Server nicht, irgendetwas zum Internet hin zu öffnen, und Keel lehnt Anfragen von Vigil aus dem öffentlichen Internet ab.

**Vertrauen beginnt in Keel, vor einem Menschen.** Um einen Server hinzuzufügen, braucht es einen Code, den Keel anzeigt (als QR-Code oder auf einem Computer eingefügt), das Passwort des Kontos, den 2FA-Code und einen Administrator, der das Gerät nach dem Vergleich eines Codes genehmigt. Eine Verbindung zwischen Smartphone und Computer ersetzt das nie: Jedes Gerät braucht weiterhin seinen eigenen, in Keel genehmigten Schlüssel.

**Schlüssel bleiben auf dem Gerät.** Jedes Gerät hat sein eigenes Schlüsselpaar. Der private Schlüssel wird durch den Schlüsselspeicher der Plattform geschützt (Keychain auf Apple-Geräten, Android Keystore, DPAPI unter Windows) und verlässt das Gerät nie. Keel speichert nur öffentliche Schlüssel.

**Keine Bearer-Tokens, die man stehlen könnte.** Nach dem Koppeln ist jede Anfrage mit dem Geräteschlüssel signiert, trägt die Uhrzeit und eine einmalige Nonce und wird von Keel geprüft.

**Nichts läuft hinter dem Rücken von Keel.** Aktionen werden von Keel ausgeführt und in das Audit-Log von Keel geschrieben. Aktionen, die etwas ändern (ein Projekt neu starten, einen Tunnel öffnen), fragen auf dem Gerät nach einer Bestätigung. Jede Aktion per Biometrie zu bestätigen ist geplant, nicht gebaut.

| Ebene | Was sie schützt |
|---|---|
| Kopplung | Code nur aus Keel (QR-Code für ein Smartphone, 120 s; eingefügter Code für einen Computer, 5 min), einmalig; Schlüssel von Keel aus dem Code gepinnt; Passwort und 2FA; 6-stelliger Code, von einem Menschen in Keel verglichen und genehmigt |
| Verbindung | Nur privates Netzwerk (Tailscale empfohlen; NetBird, ZeroTier, das lokale Netzwerk oder ein anderes VPN): Keel antwortet Vigil nur aus privaten Adressbereichen. HTTPS im Tailnet mit Tailscale Serve; sonst einfaches HTTP im privaten Netzwerk, mit einer Warnung in der App, und die Anfragen bleiben signiert |
| Anfragen | Ed25519-Signatur über Methode, Pfad, Zeit, Nonce und Hash des Bodys; Keel lehnt eine Uhr ab, die mehr als 60 s abweicht, eine Nonce, die in den letzten 10 Minuten gesehen wurde, ein widerrufenes Gerät oder eine falsche Signatur |
| Rollen | In Keel gewählt, wenn der QR-Code erstellt wird: **Operator** (Zustand, Warnungen, Dashboard öffnen) oder **Administrator** (zusätzlich Tunnel, ein Projekt neu starten und Server an einen Computer übergeben) |
| Gerät | Privater Schlüssel durch den Schlüsselspeicher der Plattform versiegelt; Bildschirme unter Android vor Screenshots verborgen; Passwörter und 2FA-Codes werden nie gespeichert. Auf Smartphones eine App-Sperre mit einer PIN (Keel legt die Mindestlänge fest) und optionaler Biometrie; die App am Computer hat keine Sperre |
| Verlust eines Geräts | In Keel unter **Einstellungen → Vigil** widerrufen; sein Schlüssel wird sofort nicht mehr akzeptiert |
| Updates | Nur ein Release, das mit dem Release-Schlüssel von X Delta Core signiert ist, dessen öffentliche Hälfte in die App eingebaut ist; nie eine ältere Version; jede Datei wird vor der Installation gegen die signierte Liste geprüft. Unter Android fragt zuerst der Installer des Systems; unter iOS installiert der App Store die Updates |
| Verbindung Smartphone-Computer | Direkt über Tailscale, ohne Konto und ohne Relay; die Freigabe ist von Keel signiert und mit einem Geheimnis versiegelt, das nur auf dem Computer angezeigt wird; Keel wird nur von einem Administrator-Smartphone gefragt |
| Audit | Kopplung, Widerruf und jede Aktion werden im Audit-Log von Keel festgehalten |

Das Bedrohungsmodell und das Format der signierten Anfragen stehen in der [Architektur](architecture.md). Eine Sicherheitslücke gefunden? Bitte öffne kein öffentliches Issue; siehe [SECURITY.md](SECURITY.md).

<a name="platforms"></a>
<img src="../assets/v1/sec-06-de.svg" width="100%" alt="06 — Plattformen, Status"/>

| Plattform | Geplante Form | Status |
|---|---|---|
| **macOS** | Notch-Leiste mit Hover-Legende und Flotten-Schublade (eine Kapsel auf Bildschirmen ohne Notch); Eintrag in der Menüleiste; kein Dock-Symbol und kein App-Fenster | In Entwicklung: geschrieben (Leiste, Schublade, Eintrag in der Menüleiste, ⌃⌥V, Start bei der Anmeldung), noch nicht auf einem Mac kompiliert und getestet; Disk-Image |
| **Windows** | Schwarze Kapsel oben in der Mitte des Bildschirms mit Hover-Legende und Flotten-Schublade; Symbol und Menü im Infobereich; kein Fenster in der Taskleiste | Gebaut und lauffähig: Kapsel, Schublade, Infobereich, Ctrl+Alt+V, optionaler Start mit Windows, Installer, Kopplung mit einem Code aus Keel, Server von einem verbundenen Smartphone, Analyse der Flotte, signierte Updates mit Rollback |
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
| [Vigil-Konto](account.md) | Spezifikation des Kontomoduls auf der Serverseite (seit 0.2.0 von der App nicht genutzt): Schlüssel, Verschlüsselung, Postfach, Grenzen |
| [Design-System](design-system.md) | Tokens für Farbe, Schrift, Abstände, Radien und Bewegung; die Notch, Ringe, Maschinenbilder, Karten, Schaltflächen und Zustände |
| [Kopplungsprotokoll v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) | Der Vertrag zwischen Vigil und XDC Keel (im Keel-Repository, auf Englisch) |
| [Mitwirken](CONTRIBUTING.md) | Einrichtung von Flutter und Rust, Dateisignaturen, das CLA und Reviews |
| [Changelog](CHANGELOG.md) · [Sicherheit](SECURITY.md) | Versionen, und wie du eine Sicherheitslücke vertraulich meldest |

<a name="licence"></a>
<img src="../assets/v1/sec-08-de.svg" width="100%" alt="08 — Lizenz, source-available"/>

Der Code ist **öffentlich, für alle kostenlos zu lesen und zu nutzen**, auch in einem Unternehmen, unter der [XDC Source-Available License 1.0](../../LICENSE). Er ist kein Open Source: Er **darf nicht verändert, weiterverkauft, weiterverbreitet oder als Dienst angeboten werden**, und die Signaturen des Autors dürfen nicht entfernt werden.

- Jede Quelldatei trägt eine `XDC-SIG`-Signaturzeile, hinzugefügt mit `python scripts/sign.py` und automatisch geprüft.
- Du willst eine Verbesserung vorschlagen? Öffne einen Pull Request: Unterschreibe einmal das [CLA](CLA.md), die Prüfungen laufen automatisch, und der PR bleibt offen, bis der Autor ihn prüft und annimmt. Siehe [CONTRIBUTING](CONTRIBUTING.md).
- «X Delta Core», «XDC», «Vigil», «XDC Vigil» und «XDC Keel» sowie das Logo kennzeichnen diese Produkte und dürfen nicht für ein anderes verwendet werden.
- Die 15 Maschinenbilder wurden für Vigil mit einem Bildmodell erzeugt; siehe [`app/assets/servers/CREDITS.md`](../../app/assets/servers/CREDITS.md), das auch den früheren Unsplash-Satz nennt.

<br/>

<img src="../assets/v1/footer-de.svg" width="100%" alt="XDC Vigil von X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>

<p align="center"><sub>© 2026 X Delta Core · Autor <a href="https://github.com/Leonwardo">@Leonwardo</a> · Grafiken erzeugt mit <code>docs/assets/tools/build_docs_assets.py</code></sub></p>
