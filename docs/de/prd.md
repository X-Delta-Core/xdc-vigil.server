<p align="right">
<a href="../prd.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/prd.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/prd.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/prd.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/prd.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<img src="../assets/v1/lang-de-on.svg" height="30" alt="Deutsch (diese Seite)"/>
</p>

<img src="../assets/v1/page-prd-de.svg" width="100%" alt="XDC Vigil · Produktanforderungen — was Vigil leisten muss. Problem, Nutzer, Ziele, Funktionen pro Plattform und Meilensteine."/>

# Vigil · Produktanforderungen

| | |
|---|---|
| **Produkt** | Vigil (XDC Vigil), von X Delta Core |
| **Begleiter von** | [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server), dem Verwaltungspanel, das auf jedem Linux-Server installiert ist |
| **Status** | In Entwicklung · Version 0.2.0 (vor 1.0). Prototypen werden automatisch in den GitHub Releases veröffentlicht (unsignierte Installer für Windows, macOS und Android); die Tags `v0.1.5` und `v0.2.0` existieren. Windows und Android sind die Plattformen im Einsatz; macOS ist geschrieben, aber noch nicht auf einem Mac ausgeführt; iOS kommt später |
| **Quellen** | Funktionale und technische Spezifikation von Vigil v2.2 (intern); [Kopplungsprotokoll v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (auf Englisch; maßgeblich für die Kopplung und die Geräte-API) |
| **Verwandt** | [Architektur](architecture.md) · [Vigil-Konto](account.md) (Design, nicht in der App) · [Design-System](design-system.md) |

Wenn dieses Dokument und das Kopplungsprotokoll sich widersprechen, gilt das Protokoll: Es ist der Vertrag, den beide Repositories implementieren. Punkte mit **v1** sind heute von diesem Vertrag abgedeckt; Punkte mit **braucht Protokoll v2** sind Produktanforderungen, die der Vertrag noch nicht unterstützt. Die Abschnitte beschreiben das Produkt wie spezifiziert; wo die App der Version 0.2.0 etwas noch nicht tut, steht im Text **geplant** oder der aktuelle Stand.

## 1. Problem

Um zu wissen, ob ein Server in Ordnung ist, muss sein Besitzer einen Browser öffnen, das Keel-Panel aufrufen (oft über einen SSH-Tunnel) und sich anmelden. Nichts sagt ihm sofort, wenn etwas ausfällt, und es gibt keinen sicheren Weg, auf einem Server zu handeln, wenn er nicht am Computer ist.

## 2. Nutzer

| Wer | Was sie von Vigil brauchen |
|---|---|
| Entwickler mit einem oder wenigen Servern | Auf einen Blick sehen, dass die Produktion läuft; Keel schnell öffnen, wenn nicht |
| Agenturen, die Server für Kunden verwalten | Viele Server in einer Ansicht, nach Kunde gruppiert; wissen, welcher zuerst Aufmerksamkeit braucht |
| IT-Teams | Warnungen, die die richtige Person erreichen, und Aktionen, die in Keel auditiert bleiben |
| Kunden von X Delta Core mit Wartungsvertrag | Eine einfache, vertrauenswürdige Sicht auf die Server, die X Delta Core für sie betreibt |

Jeder Nutzer betreibt bereits **XDC Keel** auf den Servern, die er beobachten will. Computer ohne Keel deckt später der Vigil-Agent ab (Abschnitt 5.3).

## 3. Ziele und Nicht-Ziele

### Ziele
1. **„Ist alles in Ordnung?“ mit einem Blick beantworten**, am Computer und auf dem Smartphone.
2. **Dem Nutzer sagen, wenn etwas ausfällt**, ohne dass er nachsehen muss.
3. **Schnelles und sicheres Handeln ermöglichen**: Keel öffnen, einen Tunnel öffnen, einen Dienst neu starten, immer auf dem Gerät bestätigt und in Keel auditiert.
4. **Das Hinzufügen eines Servers aus Versehen oder durch einen Angreifer unmöglich machen**: nur mit einem Code, den das Keel genau dieses Servers anzeigt (ein QR-Code für ein Smartphone oder eingefügter Text für einen Computer), mit Passwort, 2FA und Freigabe durch einen Menschen.

### Nicht-Ziele
- **Kein Web-Dashboard und kein Cloud-Dienst.** Die Serverdaten gehen vom Server zu den Geräten des Nutzers. X Delta Core speichert sie nicht.
- **Kein Ersatz für Keel.** Keel bleibt das vollständige Panel; Vigil öffnet es bei Bedarf.
- **Kein manueller Weg, einen Server hinzuzufügen.** Kein Adressfeld, keine Token-Eingabe, kein gemeinsames Passwort, niemals.
- **Keine Konfiguration des Servers aus Vigil.** Einstellungen, Deployments, Domains und Backups bleiben in Keel.

## 4. Prinzipien

1. **Sicherheit zuerst.** Sicherheit ist die Architektur, keine Funktion. Steht eine Anforderung im Konflikt mit der Sicherheit, gewinnt die Sicherheit, und die Anforderung ändert sich.
2. **Keine neue Tür auf dem Server.** Vigil verlangt vom Server nie, einen Port dafür zu öffnen, und spricht mit ihm nur über ein privates Netzwerk (Tailscale empfohlen), nie über das öffentliche Internet.
3. **Vertrauen nur aus Keel, vor einem Menschen.** Ein Code, den Keel anzeigt, Passwort, 2FA und ein Administrator, der das Gerät genehmigt. Nichts außerhalb von Keel, etwa die Verbindung von Smartphone zu Computer, gewährt je von sich aus Zugriff auf einen Server.
4. **Schlüssel bleiben auf dem Gerät.** Jedes Gerät hat sein eigenes Schlüsselpaar, geschützt durch den Schlüsselspeicher der Plattform. Keel speichert nur öffentliche Schlüssel.
5. **Nichts ändert sich ohne Bestätigung.** Jede Aktion wird auf dem Gerät bestätigt, von Keel ausgeführt und im Audit-Log von Keel festgehalten. Heute ist die Bestätigung ein einfacher Dialog; jede Aktion mit Biometrie zu bestätigen ist geplant.
6. **Standardmäßig ruhig.** Grau, wenn alles gut ist. Nichts blinkt ohne Grund.

## 5. Funktionen pro Plattform

### 5.1 Computer: macOS und Windows

Am Computer beantwortet die Kamera-Notch die Hauptfrage, in drei Detailstufen. **Es gibt kein gewöhnliches App-Fenster**: Die Leiste ist die App, und alles öffnet sich aus ihr. Windows 10 und 11 sind kompiliert, laufen und sind getestet. Der macOS-Code ist geschrieben und wird von der CI auf macOS-Runnern gebaut, wurde aber nie auf einem echten Mac ausgeführt. Es gibt keinen Desktop-Build für Linux.

| Stufe | Was der Nutzer sieht |
|---|---|
| **1 · Geschlossene Notch** | Eine schwarze Leiste verlängert die Notch zu beiden Seiten. Links: ein Symbol pro beobachtetem Objekt (Punkt = Server, kleines Quadrat = veröffentlichte Site, hohler Punkt = kein Kontakt, sehr kleiner Punkt = Wartung). Rechts: offene Tunnel mit der Restzeit und der Verfügbarkeitsring der Flotte. Grau, wenn alles gut ist, Bernstein für eine Warnung, Koralle für Kritisches |
| **2 · Hover** | Eine Legende klappt herunter mit jedem Symbol, seinem Namen und seinem Zustand in einer Zeile („admin.example.com · Zertifikat läuft in 6 d ab“). Fußzeile: „Klick zum Öffnen · Rechtsklick für Einstellungen“ |
| **3 · Klick: die Flotten-Schublade** | Ein Klick, das Symbol im Infobereich oder in der Menüleiste oder `Ctrl+Alt+V` / `⌃⌥V` öffnet sie. Kopfzeile mit einer Zusammenfassung in einer Zeile, einem Umschalter Completo / Leve, **Análise** und **Definições**; jede Maschine als drei konzentrische Ringe (Festplatte, Speicher, CPU) um ihr Foto, die Maschine, die Aufmerksamkeit braucht, größer und in der Mitte; ein gestrichelter Platz, um eine weitere zu koppeln; in Completo eine Leiste mit Kennzahlen (Ziel: Karten für die wichtigste Warnung, den aktiven Tunnel und die letzte Aktivität); eine Suchleiste; die Legende der Ringe. Die Serverseite, die Kopplung, die Verbindung zum Smartphone, die Einstellungen und die Analyse öffnen sich in der Schublade. Unter den Zahlen der Flotte zeigt eine Statuszeile, wann die Daten zuletzt aktualisiert wurden, ob ein Smartphone verbunden ist und die Version oder ein ausstehendes Update |

Verhalten der Zustände auf der Leiste:

| Zustand | Verhalten |
|---|---|
| Alles gut | Nur graue Symbole |
| Warnung (Festplatte, Speicher, Zertifikat läuft ab) | Das Symbol wird bernsteinfarben, und die Leiste zeigt 4 s lang den Grund |
| Kritisch (Dienst gestoppt, Site nicht erreichbar) | Koralle, pulsierend, und eine Meldung, die bleibt, bis sie gesehen wurde; sie an das Smartphone zu schicken ist geplant (braucht Push, Protokoll v2) |
| Kein Kontakt | Hohles Symbol und die Zeit seit dem letzten Kontakt |

**Maschinenfotos.** Jede Maschine hat ein Foto ihres Typs, damit man sie auf einen Blick erkennt: Mac mini, Mac Studio, Mac Pro, iMac, MacBook, Laptop, Desktop, Mini-PC, Raspberry Pi, NAS, VPS, Cloud, Container, Smartphone oder ein allgemeiner Server, wenn der Typ unbekannt ist. Keel erkennt den Typ (`server.hardware.kind`), und ein Administrator kann ihn in Keel korrigieren; Vigil folgt dem, was Keel meldet, und hat keine eigene Auswahl. Die Fotos werden mit der App ausgeliefert; kein Foto der eigenen Maschinen des Nutzers wird aufgenommen oder gesendet.

**Serverseite** (in der Schublade, mit „‹ Flotte“ zurück): Ringe und Foto, Name, Zustand, Modell und System, Art der Verbindung, Laufzeit und Temperatur; die Hauptaktionen **Keel öffnen** und **Tunnel…** (der 15-Minuten-Tunnel, Administrator); **Terminal** (Administrator) ist geplant.

Heute hat die Serverseite vier Tabs: Desempenho, Diagnóstico, Alertas und Acesso. Die Tabelle unten ist das Zieldesign, nicht das, was die App heute zeigt:

| Tab | Inhalt |
|---|---|
| Leistung | Diagramme für CPU, Speicher und Netzwerk (24 h) und eine Systemtabelle |
| Platten | Jedes Volume mit belegtem und freiem Platz, einer Prognose, wann es beim aktuellen Tempo voll ist, Lese- und Schreibraten, SMART-Zustand |
| Zugriff | Zusammenfassung von heute und die letzten Zugriffe: Keel-Sitzungen, Aktionen aus Vigil, SSH per Schlüssel, abgewiesene Versuche mit Quell-IP und der angewandten Sperre |
| Dienste | systemd-Dienste und Docker-Container mit Zustand, Speicher, Laufzeit und *Neu starten* |
| Aktionen | Raster der Schnellaktionen (Abschnitt 8) |

Bestätigungen erscheinen in der Schublade selbst („nginx auf prod-web-01 neu starten? Das kommt ins Audit-Log von Keel.“), danach das Ergebnis. Aktionen auf Dienstebene brauchen Protokoll v2; siehe Abschnitt 8.

**Análise**, aus der Schublade geöffnet (heute: eine Tabelle mit den aktuellen Werten jedes Servers), mit dem Ziel eines Zeitraums von 24 h, 7 d oder 30 d: Kennzahlen (Verfügbarkeit, CPU-Mittel und -Spitze, Datenverkehr, gesperrte Zugriffe, offene Warnungen), eine Vergleichstabelle aller Maschinen, CPU-Verläufe der am stärksten ausgelasteten Maschinen, eine Festplatten-Prognose, sortiert nach der, die zuerst voll ist, Zugriffe pro Tag und die IPs mit den meisten Versuchen, offene Warnungen und genutzte Tunnel sowie ein PDF-Bericht über den Zeitraum. Der Verlauf wird verschlüsselt auf dem Gerät gehalten; kein Server von X Delta Core speichert ihn.

**Weitere Flächen am Computer:**
- **Infobereich und Menüleiste:** ein Symbol im Infobereich von Windows und in der Menüleiste von macOS, mit Abrir a frota, Adicionar servidor (código), Ligar telemóvel, Definições und Sair do Vigil. Geplant unter macOS: ein Panel in der Menüleiste mit der Flotte in einem Satz, einem kleinen Ring pro Server, einer Liste „Braucht dich“ und Verknüpfungen.
- **Windows und Macs ohne Notch:** dieselbe Reihe von Symbolen in einer schwarzen Kapsel, oben in der Mitte des Bildschirms, immer oben, mit derselben Legende und Schublade. Tastenkürzel `Ctrl+Alt+V` (`⌃⌥V` unter macOS).
- **Mit dem System starten:** optional in Definições, standardmäßig aus.
- **Einstellungen (heute):** Start mit dem System, die Verbindung zum Smartphone, Updates und die Lizenz. Geplant: Warnungen und Schwellwerte, Darstellung (Akzent, Dichte, Metriken der Ringe, was die geschlossene Notch zeigt: alle Signale, nur Warnungen oder nichts), Öffnen beim Darüberfahren, Ton und globales Tastenkürzel, immer mit „Standard wiederherstellen“.
- **Erster Start (geplant):** erklärt die Kopplung per QR-Code, fragt nach den nötigen Berechtigungen (Benachrichtigungen; die Kamera nur dort, wo eine Kamera genutzt wird) und lässt den Nutzer Voll oder Leicht wählen.
- **Demo-Modus** mit fiktiven Daten, für Präsentationen und öffentliche Screenshots, ohne echte Server zu zeigen.

### 5.2 Mobil: zuerst Android, später iOS

Die Android-App ist gebaut und im Einsatz; ein Test auf einem physischen Android-Smartphone steht noch aus. iOS kommt später (braucht Version 15.5 oder neuer, TestFlight oder den App Store; die CI baut es unsigniert).

Das Smartphone hat drei Tabs (Frota, Alertas, Definições) in einer schwebenden Leiste, goldener Akzent, nur dunkles Theme:

| Tab | Inhalt |
|---|---|
| **Flotte** (Frota) | Ein Suchfeld, die Flotte in einem Satz, der Server, der Aufmerksamkeit braucht, in großen Ringen, die anderen in kleinen Karten, und Zähler (veröffentlichte Sites, aktive Warnungen, Server in Kontakt) |
| **Warnungen** (Alertas) | Chronologische Liste der Warnungen von Keel. *Bestätigen* und *Stummschalten* sind geplant (brauchen Protokoll v2) |
| **Einstellungen** (Definições) | Computadores (einen Computer verbinden), Código e biometria (App-Sperre), dieses Gerät (Fingerabdruck des Schlüssels), Rede privada (Verknüpfung zu Tailscale), Atualizações, Serviços de IA (Verknüpfungen, die Claude, ChatGPT, Gemini und Grok im Browser des Systems öffnen; Vigil verarbeitet dafür keine Anmeldung und keine Daten) und Sobre |

**Serverdetail:** Ringe und Foto; CPU, Speicher, Festplatte und Netzwerk; laufende Prozesse; **Keel öffnen** (nur über den eigenen Tunnel des Servers); Schnellaktionen: *Túnel 15 min* (Administrador), *Atualizar*, *Reiniciar projeto* (reiht einen Neustart in Keel ein, nach einer Bestätigung) und *Copiar resumo*; ein Diagramm mit dem Verlauf von CPU, Speicher und Festplatte, wo Keel ihn liefert; die Liste der Sites; Warnungen; der letzte Deploy und der Neustartstatus der Projekte (Keel 0.9.2 oder neuer); *Remover deste dispositivo*. Geplant: Diagramme für 1 h, 24 h und 7 d, systemd-Dienste und Docker-Container, Tage der HTTPS-Zertifikate und letztes Backup.

**Extras der Plattform:** App-Sperre mit einer PIN und optional Biometrie (auf Smartphones umgesetzt; Abschnitt 10). Geplant: Widgets für den Startbildschirm (nur lesend: Zustand und Anzahl der Warnungen); Push-Benachrichtigungen standardmäßig ohne sensible Daten im Text (**braucht Protokoll v2**).

Das Smartphone ist das Gerät, das den QR-Code von Keel scannt und Server mit den Computern des Nutzers teilt (Abschnitt 6.3). Ein Computer ohne Smartphone kann sich direkt mit einem aus Keel eingefügten Code koppeln (Abschnitt 6.3).

### 5.3 Vigil-Agent: Macs und PCs ohne Keel (geplant)

Ein leichter, signierter und notarisierter Agent (`.pkg` unter macOS, `.msi` unter Windows) für Arbeitsrechner. Er koppelt sich auf dieselbe Weise (der Agent zeigt einen einmaligen QR-Code), sendet nur Metriken (CPU, GPU, Speicher, Temperatur, Festplatten, angeschlossene Geräte, meistgenutzte Apps) und erlaubt eine kurze, feste Liste sicherer Aktionen mit Vorschau und Bestätigung (Caches leeren, die sich selbst neu aufbauen, den Papierkorb leeren, eine Festplatte auswerfen, eine App neu starten). Keine Tunnel, kein Terminal, kein Dateizugriff. Sein Protokoll ist noch nicht definiert.

## 6. Kopplung

### 6.1 Anforderungen (v1)

| # | Anforderung |
|---|---|
| P1 | Ein Server wird **nur mit einem Code hinzugefügt, den das Keel genau dieses Servers anzeigt**: von einem Smartphone als QR-Code gescannt oder auf einem Computer ohne Smartphone als Text eingefügt (Abschnitt 1.1 des Vertrags). Es gibt kein Feld für eine Adresse, IP, ein Token oder ein Passwort, und keinen anderen Weg |
| P2 | Keel zeigt den Code nur einem angemeldeten Administrator, der gerade sein Passwort und seinen 2FA-Code erneut eingegeben und die Rolle des Geräts gewählt hat. Keel weigert sich, ein Angebot zu erstellen, solange 2FA für dieses Konto aus ist |
| P3 | Der Code ist **einmalig** und **120 Sekunden** gültig (ein Code für einen Computer: **5 Minuten**). Er enthält die Adresse des Panels, das Token und **den öffentlichen Identitätsschlüssel von Keel** |
| P4 | Das Gerät **pinnt den Schlüssel von Keel aus dem Code** vor jedem Netzwerkverkehr und prüft die Signatur von Keel über das Kopplungstranskript. Bei einer Abweichung stoppt die Kopplung, ohne Möglichkeit fortzufahren |
| P5 | Das Gerät erzeugt sein eigenes **Ed25519**-Schlüsselpaar; der private Schlüssel ist durch den Schlüsselspeicher der Plattform geschützt und verlässt das Gerät nie |
| P6 | Beide Bildschirme zeigen denselben **6-stelligen Code**. Die Kopplung wird erst abgeschlossen, nachdem der Administrator ihn verglichen und in Keel auf **Genehmigen** geklickt hat. Nicht genehmigte Anfragen verfallen nach **5 Minuten** |
| P7 | Keel speichert den öffentlichen Schlüssel des Geräts, Name, Plattform und Rolle, das Konto, das es gekoppelt hat, das Smartphone, das es delegiert hat (für einen Computer), die Adresse des Panels und wann und von welcher IP es zuletzt gesehen wurde. Nie einen privaten Schlüssel |
| P8 | Jede spätere Anfrage ist **signiert**, zeitlich begrenzt und einmalig (Abschnitt 10) |
| P9 | **Nur privates Netzwerk.** Vigil erreicht Keel nur über ein privates Netzwerk, das sich der Server und die Geräte des Nutzers teilen: Tailscale (empfohlen), NetBird, ZeroTier, das lokale Netzwerk oder ein anderes VPN. Die Adresse im Code von Keel ist die private Adresse des Servers; Keel weigert sich, einen Code zu erstellen, bevor das Netzwerk bereit ist, und lehnt Anfragen von Vigil von außerhalb privater Bereiche ab. Die App zeigt vor dem Koppeln eine Checkliste und, wenn ein Gerät nicht im Netzwerk ist, sagt sie das und bietet an, Tailscale zu öffnen oder zu installieren |

### 6.2 Was der Nutzer tut

1. Einmalig: in Keel unter **Einstellungen → Vigil → Rede privada da aplicação** Tailscale (oder ein anderes privates Netzwerk) einrichten; Tailscale auf dem Smartphone installieren und mit demselben Konto anmelden.
2. In Keel: **Einstellungen → Vigil → Koppeln**, Passwort und 2FA, Rolle wählen. Ein QR-Code erscheint.
3. Auf dem Smartphone: in **Frota** einen Server hinzufügen, die Checkliste zum privaten Netzwerk bestätigen, den Code scannen.
4. Das Smartphone zeigt einen 6-stelligen Code. In Keel prüft der Administrator, dass er übereinstimmt, und genehmigt.
5. Der Server erscheint in der Flotte auf dem Smartphone.

Ziel: vom QR-Code bis zum ersten Diagramm in **weniger als 60 Sekunden** (Abschnitt 12).

### 6.3 Computer: per Verbindung zum Smartphone oder per Code

**Per direkter Verbindung zum Smartphone (umgesetzt).** Es gibt kein Relay und kein Online-Konto: Nichts wird auf den Servern von X Delta Core gespeichert. Am Computer zeigt **Ligar telemóvel** einmal einen QR-Code mit seinem öffentlichen Schlüssel, seinen Tailscale-Adressen und einem Geheimnis; der Computer lauscht danach dauerhaft, solange Vigil läuft (TCP-Port 47390 oder einer der nächsten neun). Das Smartphone scannt ihn einmal (**Definições › Computadores**) und hält ihn im Schlüsselspeicher des Systems. Sobald das Smartphone eine Administrator-Kopplung hält, die dem Computer fehlt, und der Computer erreichbar ist (dasselbe Tailscale-Netzwerk), bittet das Smartphone das Keel dieses Servers, den Schlüssel des Computers zu registrieren (`POST /api/vigil/v1/devices`, Administrator-Rolle); Keel entscheidet und signiert die Freigabe. Das Smartphone versiegelt die Freigaben mit dem Geheimnis und schickt sie an den Computer, der jede Signatur von Keel prüft (Abschnitt 6.1 des Vertrags), die Server hinzufügt und dann an jeden seine erste signierte Anfrage macht. Das läuft nach jeder Kopplung, wenn die App in den Vordergrund zurückkehrt, und alle 2 Minuten, solange sie offen ist. Operator-Kopplungen können nicht geteilt werden. Wird ein Server auf dem Smartphone entfernt, wird er auch auf dem Computer entfernt, und der eigene Zugriff des Computers in Keel wird widerrufen; der Computer meldet, was er hält. Unter Windows bietet die Seite der Verbindung **Permitir na firewall** (eine Administrator-Abfrage). Keel akzeptiert höchstens 5 Computer pro Smartphone.

**Per Code („Adicionar com código“).** Für alle ohne Smartphone. In Keel wählt der Administrator einen Code für einen Computer (Passwort und 2FA wie immer) und kopiert ihn; er ist **5 Minuten** gültig und einmalig, und er ist für diese Zeit ein Geheimnis. Der Computer fügt ihn ein, pinnt daraus den Schlüssel von Keel, stellt die Anfrage als Computer und zeigt den 6-stelligen Code; der Administrator genehmigt ihn in Keel. Ein so gekoppelter Computer ist ein Gerät der obersten Ebene: Er kann keine Server an andere Geräte delegieren.

Wird ein Smartphone in Keel widerrufen, werden auch alle Computer widerrufen, an die es delegiert hat.

### 6.4 Verlust eines Geräts

Der Nutzer widerruft es in Keel unter **Einstellungen → Vigil** (oder von einem anderen gekoppelten Gerät aus, **braucht Protokoll v2**). Sein Schlüssel wird sofort nicht mehr akzeptiert. Ein Gerät kann sich auch selbst von einem Server entkoppeln (`DELETE /api/vigil/v1/devices/self`) und entfernt danach die Bindung an diesen Server. Der Geräteschlüssel wird von allen Servern geteilt, mit denen das Gerät gekoppelt ist, daher bleibt er, bis die Daten der App gelöscht werden.

### 6.5 Vigil-Konto (optional)

**Status: nicht in der App.** Das Online-Vigil-Konto wurde in 0.2.0 aus der App und aus dem Rust-Kern entfernt; nichts in der App meldet an oder synchronisiert, und die direkte Verbindung zum Smartphone (Abschnitt 6.3) hat das Postfach des Kontos ersetzt. Geblieben sind das serverseitige Modul (`Xdc.Modules.Vigil` in xdc-api) und das Design in [account.md](account.md), als Spezifikation und für eine mögliche Rückkehr aufbewahrt. Die folgenden Anforderungen beschreiben dieses Design.

Das Vigil-Konto würde dieselbe Serverliste auf allen Geräten eines Nutzers halten und die Übergabe vom Smartphone an den Computer ohne gemeinsames Netzwerk tragen. Das vollständige Design steht in [account.md](account.md).

| # | Anforderung |
|---|---|
| A1 | Das Konto ist **optional**; jede Funktion von Vigil funktioniert ohne es |
| A2 | Anmeldung mit **Google** (Browser des Systems) oder dem **X-Delta-Core-Konto** (E-Mail, Passwort und der Code der Zwei-Schritt-Bestätigung, wenn aktiviert). Kein anderer Anbieter |
| A3 | **Zero Knowledge:** Die Serverliste wird auf den Geräten mit einem Tresorschlüssel verschlüsselt, den der Kontoserver nie sieht |
| A4 | Ein neues Gerät ist **ausstehend**, bis ein vertrauenswürdiges Gerät es genehmigt, nachdem der Nutzer denselben **6-stelligen Code** auf beiden Bildschirmen verglichen hat |
| A5 | Das Konto **gewährt nie Zugriff auf einen Server**: Jedes Gerät behält seine eigene Kopplung mit Keel und seinen eigenen Schlüssel, und Keel-Schlüssel werden nie synchronisiert |
| A6 | Bei geöffneter App delegiert ein Smartphone, das auf einem Server **Administrator** ist, diesen an die Computer des Kontos und schickt ihn über das Postfach des Kontos; Server, auf denen es nur Operator ist, erscheinen auf dem Computer als „abrir no telemóvel para autorizar“ |
| A7 | Ein Gerät aus dem Konto zu widerrufen, wechselt den Tresorschlüssel; gehen alle Geräte verloren, ist der Tresor verloren, und die App warnt, bevor sie einen neuen, leeren anlegt |

## 7. Tunnel

| Anforderung | Status |
|---|---|
| **Keel öffnen** holt von Keel einen Einmal-Link, der den Nutzer im Dashboard anmeldet (60 s gültig, einmalig). In 0.2.0 öffnet es sich nur über den eigenen Tunnel des Servers (braucht Keel 0.9.2 oder neuer): Ein Administrator-Gerät öffnet zuerst den 15-Minuten-Tunnel; ein Operator-Gerät kann ihn nicht öffnen. Der Link öffnet sich im Browser des Systems | v1 (`POST /api/vigil/v1/dashboard`, Operator; Tunnel: Administrator) |
| **Temporärer Zugangstunnel zu Keel** für Server, die nur über den eigenen Tunnel von Keel erreichbar sind: 5 bis 120 Minuten, Adresse und Ablauf von Keel zurückgegeben, vorzeitig schließbar | v1 (`POST` / `DELETE /api/vigil/v1/tunnel`, Administrator) |
| Jeder offene Tunnel ist auf der Notch-Leiste und in der Schublade sichtbar, mit seinem Countdown und einer Schaltfläche *Schließen* | v1 (Client-Seite) |
| Am Computer lokale Ports nur auf `127.0.0.1`, nie auf einer anderen Schnittstelle | Anforderung für jede lokale Weiterleitung |
| Tunnel zu anderen erlaubten Zielen (Staging-Site, Datenbank, Cache), mit der Liste erlaubter Ziele in Keel pro Server und einer Mindestrolle pro Ziel | Braucht Protokoll v2 |
| Auf dem Smartphone öffnet sich Keel in einer sicheren Ansicht in der App, nicht im Systembrowser | Braucht Protokoll v2 (der Link von v1 ist für einen Browser gedacht) |

## 8. Schnellaktionen

Alle Aktionen werden **von Keel ausgeführt**; Vigil fragt nur an. Keel zeigt das Ergebnis und hält es fest. In der Spalte *Bestätigung* ist „Biometrie“ das Ziel: Heute fragen die vorhandenen Aktionen mit einem einfachen Bestätigungsdialog nach, und Biometrie pro Aktion ist geplant. Das Smartphone hat außerdem *Reiniciar projeto*, das nach einer Bestätigung einen Neustart eines Projekts in Keel einreiht (Keel 0.9.2).

| Aktion | Computer | Mobil | Rolle | Bestätigung | Status |
|---|:-:|:-:|---|---|---|
| Keel öffnen (vollständiges Panel) | Ja | Ja | Operator | Biometrie | v1 |
| Zugangstunnel zu Keel öffnen | Ja | Eingeschränkt | Administrator | Biometrie + 2FA | v1 |
| Einen systemd-Dienst neu starten | Ja | Ja | Operator | Biometrie | Braucht Protokoll v2 |
| Einen Docker-Container neu starten oder stoppen | Ja | Ja | Operator | Biometrie | Braucht Protokoll v2 |
| Aktuelle Logs (200 Zeilen) | Ja | Ja | Operator | Keine | Braucht Protokoll v2 |
| Backup jetzt | Ja | Ja | Operator | Biometrie | Braucht Protokoll v2 |
| Ein HTTPS-Zertifikat erneuern | Ja | Ja | Operator | Biometrie | Braucht Protokoll v2 |
| Wartungsmodus | Ja | Ja | Administrator | Biometrie + 2FA | Braucht Protokoll v2 |
| Terminal | Ja | Nein | Administrator | Biometrie + 2FA | Braucht Protokoll v2 |
| Den Server neu starten | Ja | Ja | Administrator | Biometrie + 2FA + Eingabe des Servernamens | Braucht Protokoll v2 |

## 9. Rollen

Die Rolle wird in Keel gewählt, wenn das Kopplungsangebot erstellt wird, und das Gerät kann dort jederzeit widerrufen werden. Keel kann die Rolle eines gekoppelten Geräts nicht ändern: Um sie zu ändern, widerrufe das Gerät und kopple es erneut.

| Fähigkeit | Operator | Administrator |
|---|:-:|:-:|
| Zustand, Metriken und Warnungen sehen | Ja | Ja |
| Das Keel-Dashboard öffnen (Einmal-Link) | Ja | Ja |
| Den Zugangstunnel zu Keel öffnen und schließen | Nein | Ja |
| Einen Computer delegieren | Nein | Ja |
| Sich selbst entkoppeln | Ja | Ja |

Die Spezifikation beschreibt außerdem eine Rolle **nur lesen** (nur Zustand und Warnungen). Protokoll v1 hat nur Operator und Administrator; eine Rolle nur lesen braucht Protokoll v2.

## 10. Nicht-funktionale Anforderungen

### Sicherheit (zuerst)
- Kopplung genau wie in Abschnitt 6. Jede fehlgeschlagene Prüfung stoppt den Ablauf; es gibt kein „trotzdem fortfahren“.
- Jede Anfrage nach der Kopplung trägt `X-Vigil-Device`, `X-Vigil-Time`, `X-Vigil-Nonce` und eine Ed25519-`X-Vigil-Signature` über Methode, Pfad, Zeit, Nonce und Hash des Bodys. Keine Bearer-Tokens.
- Nur privates Netzwerk (P9): Keel antwortet Vigil nur aus privaten Adressbereichen. HTTPS, wo das Netzwerk es bietet (Tailscale Serve), sonst einfaches HTTP im privaten Netzwerk mit einer sichtbaren Warnung; Weiterleitungen werden nicht verfolgt; Antworten sind in der Größe begrenzt.
- Passwörter und 2FA-Codes gehen an Keel und werden von Vigil nie gespeichert.
- Auf dem Gerät gespeichert, durch den Schlüsselspeicher der Plattform versiegelt: der Geräteschlüssel und die gekoppelten Server (Adresse, gepinnter Keel-Schlüssel, Geräte-ID, Rolle). Geplant: Einstellungen und ein Cache aktueller Metriken. Nie gespeichert: Passwörter, 2FA-Codes, Dateiinhalte, Umgebungsvariablen, Zugangsdaten zu Datenbanken.
- App-Sperre (nur auf Smartphones umgesetzt, nicht am Computer): eine PIN, deren Mindestlänge Keel vorgibt, und optional Biometrie; die App sperrt, sobald sie in den Hintergrund wechselt, mit einer Verzögerung nach Fehlversuchen. Geplant: biometrische Bestätigung jeder Aktion und eine einstellbare Sperrzeit.
- Bildschirme im App-Umschalter verborgen und Screenshots unter Android blockiert (`FLAG_SECURE`); Backups deaktiviert.
- Geplant: Ein gerootetes oder gejailbreaktes Gerät erhält eine Warnung und kann standardmäßig keine Administrator-Aktionen ausführen.
- Jede Vertrauensentscheidung liegt im gemeinsamen Rust-Kern und ist durch Tests und Vektoren zur Gegenprüfung mit Keel abgedeckt.

### Datenschutz
- Keine Analyse und kein Tracking von Serverdaten. Serverdaten gehen nur an die Geräte des Nutzers.
- Demo-Modus für jeden öffentlichen Screenshot und jede Präsentation.

### Leistung und Ruhe
- Nahezu keine Kosten im Ruhezustand am Computer: nur neu zeichnen, wenn neue Daten ankommen.
- Metriken alle 2 s, solange eine Schublade oder Serverseite offen ist, alle 60 s im Hintergrund (Ziel; die API von v1 wird abgefragt, und es gibt noch keine Synchronisierung im Hintergrund).

### Barrierefreiheit
- Jeder Zustand wird durch Form wie durch Farbe ausgedrückt (Punkt, Quadrat, hohl, kleiner Punkt; Text in der Legende).
- „Bewegung reduzieren“ macht aus der Verwandlung der Schublade ein schnelles Überblenden und stoppt nicht notwendige Animationen.
- Tastaturzugriff auf die Schublade und die Befehlsleiste am Computer.

### Integrität des Codes
- Jede Quelldatei trägt eine `XDC-SIG`-Signaturzeile (`python scripts/sign.py`), in der CI geprüft. Die Installer sind noch **nicht** code-signiert (kein Windows-Zertifikat und kein Apple-Developer-Konto), daher warnen SmartScreen und Gatekeeper bei der ersten Installation; die Android-Builds nutzen den Signaturschlüssel aus den Secrets der CI.
- **Updates** werden nur installiert, wenn sie mit dem in der App gepinnten Release-Schlüssel von X Delta Core signiert sind (seit 2026-12-08 gepinnt, daher sind Updates in der App an), nie auf eine ältere Version und erst nachdem jede Datei gegen das signierte Manifest geprüft wurde. Der Nutzer entscheidet, wann installiert wird, oder schaltet die automatische Installation ein, wo die Plattform sie kann; ein Desktop-Update, das nicht startet, kehrt von selbst zur vorherigen Version zurück. Android nutzt den Installer des Systems; iOS-Updates kommen künftig aus dem App Store ([Architektur](architecture.md#updates)).

## 11. Warnungen

Die Regeln für Warnungen werden **von Keel ausgewertet**, hängen also nicht davon ab, dass Vigil offen ist. Standardwerte aus der Spezifikation:

| Regel | Bedingung | Schweregrad |
|---|---|---|
| Server ohne Kontakt | Kein Kontakt seit 90 s | Kritisch |
| Dienst gestoppt | Ein überwachter Dienst ist inaktiv | Kritisch |
| Site nicht erreichbar | Eine veröffentlichte Site antwortet 3-mal in Folge nicht | Kritisch |
| Festplatte fast voll | Über 90 % für 10 min | Hoch |
| Speicher erschöpft | Über 95 % für 5 min | Hoch |
| Zertifikat läuft ab | Weniger als 7 Tage | Hoch |
| Backup fehlgeschlagen | Letztes Backup fehlgeschlagen oder älter als 26 h | Mittel |
| Hohe CPU | Über 90 % für 15 min | Mittel |
| Keel veraltet | Mehr als 2 Versionen zurück | Niedrig |

In v1 liest Vigil aktuelle Warnungen mit `GET /api/vigil/v1/alerts`. Die Zustellung per Push (Ende-zu-Ende-verschlüsselt, über ein Relay) und das Bestätigen oder Stummschalten einer Warnung aus Vigil **brauchen Protokoll v2**. Ein Zeitplan „Nicht stören“ mit einer Ausnahme für kritische Warnungen ist eine Einstellung auf der Client-Seite.

## 12. Erfolgsmetriken

Ziele aus der Spezifikation. Es sind Ziele, an denen gemessen wird, sobald die App läuft, keine Ergebnisse.

| Metrik | Ziel |
|---|---|
| Vom QR-Code bis zum ersten Diagramm | Weniger als 60 s |
| Kritische Warnung auf dem Gerät, nachdem Keel sie erkannt hat | Weniger als 10 s (braucht Push, v2) |
| Keel vom Computer aus öffnen | Weniger als 3 s |
| Wegen Vigil auf Servern geöffnete Ports | Null |
| Ohne Bestätigung und Audit-Eintrag ausgeführte Aktionen | Null |

## 13. Meilensteine

Aus dem Lieferplan der Spezifikation an den gewählten Stack (Flutter und ein gemeinsamer Rust-Kern) angepasst. Jeder Meilenstein endet mit einer Prüfung, die sich vorführen lässt. Stand in 0.2.0: Meilenstein 0 ist erledigt; die Meilensteine 1 und 3 sind weitgehend gebaut (Windows läuft; die Android-App ist gebaut und wartet auf einen Test auf einem physischen Smartphone); Meilenstein 2 ist geschrieben, aber nie auf einem Mac ausgeführt; die Meilensteine 4 bis 7 sind nicht begonnen.

| Meilenstein | Liefert | Fertig, wenn |
|---|---|---|
| **0 · Kern und Protokoll** | `vigil-core` (QR, Kopplung, Schlüssel, signierte Anfragen, Keel-Client), Vektoren zur Gegenprüfung, das Vigil-Modul von Keel | Ein Gerät koppelt sich mit einem Keel-Testserver und liest dessen Übersicht, und das Audit-Log von Keel zeigt es |
| **1 · Android** | Smartphone-App: Kopplung per QR-Code, Flotte, Warnungen, Einstellungen, Schlüsselspeicher, App-Sperre mit PIN und Biometrie, Verbindung zu den Computern des Nutzers | Einen Server vom Smartphone aus koppeln und Keel von dort öffnen |
| **2 · macOS** | Notch-Leiste, Legende, Schublade mit Ringen, Serverseite, Eintrag und Panel in der Menüleiste, Verbindung mit dem Smartphone | Keel eines entfernten Servers mit 2 Klicks öffnen, ohne dass dort ein Port geöffnet ist |
| **3 · Windows** | Kapsel, Legende, Schublade, Menü im Infobereich, Windows Hello | Gleichstand mit macOS |
| **4 · Sicherheitsprüfung** | Externe Sicherheitsprüfung und Penetrationstest des Protokolls und der Apps | Kein kritischer oder hoher Befund offen |
| **5 · Protokoll v2** | Relay für Server ohne öffentliche Adresse, verschlüsselter Push, Schnellaktionen über v1 hinaus, Rolle nur lesen, signierte Antworten | In Vigil und Keel gemeinsam vereinbart und implementiert |
| **6 · iOS** | iOS-App und Widgets | Gleichstand mit Android |
| **7 · Vigil-Agent** | Agent für Macs und PCs ohne Keel | Einen Arbeitsrechner koppeln und seine Metriken sehen |

## 14. Risiken und offene Entscheidungen

| Thema | Risiko oder Frage | Aktuelle Antwort |
|---|---|---|
| Notch unter macOS | Apple hat keine offizielle API für die Notch | Das eigene randlose Fenster der App über der Menüleiste, platziert mit den oberen Hilfsbereichen des Bildschirms, das Klicks außerhalb der Leiste durchlässt; eine Kapsel auf Bildschirmen ohne Notch |
| Ed25519 und Hardware-Schlüsselspeicher | Die Secure Enclave signiert nur mit P-256; Ed25519 im Android Keystore hängt vom Gerät ab | Der Ed25519-Seed wird durch den Schlüsselspeicher der Plattform versiegelt und nur im Rust-Kern zum Signieren verwendet (siehe [Architektur](architecture.md#keys-and-keystores)) |
| Verbindung zum Computer ohne gemeinsames Netzwerk | Die Verbindung von Smartphone zu Computer braucht beide Geräte so, dass sie sich erreichen, in der Praxis im selben Tailscale-Netzwerk | Vertrag 6.1 deckt die Delegation ab; das Postfach des Kontos, das sie anderswohin tragen würde, ist nicht in der App; ein Computer ohne Smartphone kann sich mit einem Code aus Keel koppeln |
| Echtheit der Antworten nach der Kopplung | v1 signiert Anfragen, nicht Antworten; Antworten verlassen sich auf TLS | Vorgeschlagen für v2: Keel signiert Antworten mit seinem Identitätsschlüssel |
| Selbstsignierte Panels | Ein Panel mit selbstsigniertem Zertifikat ist nicht erreichbar | Option für v2: einen Hash des TLS-Schlüssels im QR-Code mitgeben |
| Prüfung durch die App-Stores | Apps mit Terminal und Tunneln könnten beanstandet werden | Terminal nur am Computer; unter iOS Tunnel nur für die Keel-Ansicht in der App |
| Verlust des Zugangs | Der Nutzer verliert das einzige gekoppelte Gerät und das Passwort | Keel bleibt im Browser erreichbar; die Wiederherstellung geschieht dort |

<img src="../assets/v1/footer-de.svg" width="100%" alt="XDC Vigil von X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
