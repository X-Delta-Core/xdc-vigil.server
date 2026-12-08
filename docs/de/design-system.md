<p align="right">
<a href="../design-system.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/design-system.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/design-system.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/design-system.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/design-system.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<img src="../assets/v1/lang-de-on.svg" height="30" alt="Deutsch (diese Seite)"/>
</p>

<img src="../assets/v1/page-design-de.svg" width="100%" alt="XDC Vigil · Design-System — Tokens und Komponenten. Farbe, Schrift, Abstände, Bewegung, Notch, Ringe und Maschinenfotos."/>

# Vigil · Design-System

Vigil teilt die Identität von [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) und xdeltacore.com: Graphit fast schwarz, elfenbeinfarbener Text und Gold als einziger Akzent. Es ergänzt, was eine App zum Beobachten braucht: eine ruhige Reihe von Zuständen, die Notch, den Server-Ring und ein Foto für jede Maschine. Dieses Dokument ist die Referenz für das Flutter-Theme (`app/lib/theme.dart`) und die nativen Shells (`native/`). Die [Produktanforderungen](prd.md) sagen, was jede Ansicht tut.

**Ruhe ist die Regel.** Grau, wenn alles gut ist. Farbe erscheint nur, wenn etwas den Nutzer braucht, und nichts bewegt sich oder blinkt ohne Grund.

Wo die App einem Teil dieses Dokuments noch nicht folgt, sagt es der Abschnitt [In der App heute](#in-the-app-today).

## Marke

<img src="../assets/v1/ds-brand-de.svg" width="100%" alt="Das Zeichen von XDC Vigil, ein Auge, dessen Pupille ein Server-Stapel aus zwei Einheiten ist: Gold auf fast Schwarz, dunkles Gold auf Elfenbein, sein Schutzraum und das Zeichen in 64, 32, 24 und 16 px."/>

**Das Zeichen** ist ein Auge, dessen Pupille ein Server-Stapel aus zwei Einheiten ist, jede Einheit mit ihrer Statusleuchte: Es wacht über Server. Es ist im Goldverlauf von X Delta Core gezeichnet (`#F3DFA9` → `#CFA95F` → `#9A7532`). Die Quelle ist `docs/assets/brand/vigil-mark.svg`: Pfade nur aus geraden Linien und Kreisbögen, sodass es ohne SVG-Bibliothek gerendert werden kann.

| Datei | Verwendung |
|---|---|
| `vigil-mark.svg` | Das Zeichen auf transparentem Hintergrund (Master) |
| `vigil-mark-dark.svg` | Auf `#07090A`, Goldverlauf |
| `vigil-mark-light.svg` | Auf Elfenbein `#F4F1EA`, einfarbiges dunkles Gold `#8A6420` (4.74:1) |
| `vigil-logo.svg`, `vigil-logo-dark.svg`, `vigil-logo-light.svg` | Zeichen und der Schriftzug „Vigil“ in Fraunces kursiv 500 |

- **Schutzraum:** der eigene Rand der Master-Datei, 152 von 1024 Einheiten (etwa 15 %) auf jeder Seite des Auges. Halte ihn frei von Text und anderen Formen; auf einer App-Symbol-Kachel sitzt das Zeichen innerhalb dieses Rands.
- **Mindestgröße:** 16 px (das kleinste Windows-Symbol). Bei 24 px und darunter zeichnet das Symbol-Skript das Auge 18 % größer, damit die Pupille sichtbar bleibt.
- **Farbe:** der Goldverlauf auf dunklen Hintergründen (sein dunkelster Punkt hat 4.72:1 auf `bg`); einfarbig `#8A6420` auf hellen. Färbe es nicht in einer Zustandsfarbe um und zeichne es nicht auf ein Foto.
- **Wo es erzeugt wird:** `python tools/app_icons.py` rendert jede Variante aus `vigil-mark.svg`: die dunklen und hellen SVGs, die PNGs für die Kopfzeile in der App, das Windows-`.ico` (16 bis 256 px, auch vom Infobereich und vom Installer genutzt), die App-Symbole für macOS und iOS, das Volume-Symbol des DMG, das Startbild für iOS sowie Launcher und Splash für Android. Bearbeite die Master-SVG und führe dann das Skript aus. Die Karten der Dokumentation zeichnen dieselben Pfade (`docs/assets/tools/build_docs_assets.py`).
- **XDC Vigil und X Delta Core:** Das Zeichen von Vigil kennzeichnet die App; das Zeichen von X Delta Core bleibt auf den eigenen Seiten von X Delta Core.

## Farbe

<img src="../assets/v1/ds-palette-de.svg" width="100%" alt="Farb-Tokens von Vigil: Flächen, Text und goldener Akzent sowie die fünf Zustände."/>

### Dunkel (Standard)

Die zweite Spalte ist die Konstante in `VigilColors` (`app/lib/theme.dart`); ein Strich bedeutet, dass die App das Token noch nicht nutzt.

| Token | `VigilColors` | Wert | Verwendung |
|---|---|---|---|
| `bg` | `background` | `#07090A` | Hintergrund von Fenster und App |
| `surface` | `surface` | `#0D1113` | Karten, Sheets, sekundäre Schaltflächen, Infopanels |
| `surface-2` | `surface2` | `#12171A` | Erhöhte Karten, Eingabefelder, der Bildschirm hinter der Notch in Illustrationen |
| `line` | `line` | `#1E2529` | Rahmen, Trennlinien, Diagrammraster, Spuren der Ringe in der App |
| `line-strong` | `line2` | `#2B3338` | Rahmen sekundärer Schaltflächen, Felder des Kopplungscodes |
| `notch` | `notch` | `#000000` | Die Notch-Leiste, die Kapsel und die Schublade. Immer reines Schwarz, in jedem Theme, damit sie mit der Hardware-Notch verschmelzen |
| `text` | `text` | `#ECEFEC` | Haupttext |
| `ivory` | `ivory` | `#C9CED0` | Der Ring für den Speicher |
| `text-soft` | (Literal in `InfoPanel`) | `#C6CCC8` | Fließtext auf Karten und Infopanels |
| `text-2` | `muted` | `#8C9699` | Sekundärer Text, Symbole im Ruhezustand |
| `gold` | `gold` | `#DFBD72` | Akzent: primäre Schaltfläche, Schrittbeschriftungen, CPU-Ring, Links, Fortschritt, Fokusring |
| `gold-light` | - | `#F0D69F` | Goldener Text auf dunklen Flächen, Hervorhebungen (Grafiken der Dokumentation) |
| `gold-deep` | - | `#A58D62` | Enden von Verläufen, dezente goldene Beschriftungen (Grafiken der Dokumentation) |
| `on-gold` | `goldInk` | `#14110A` | Text auf goldener Füllung |

### Zustände

| Token | `VigilColors` | Dunkel | Hell (geplant) | Bedeutung |
|---|---|---|---|---|
| `ok` | `ok` | `#9DC9B2` Salbei | `#087A52` | In Betrieb; der Ring für die Festplatte |
| `warn` | `warn` | `#E7B75F` Bernstein | `#8F5F00` | Warnung: Festplatte, Speicher, Zertifikat läuft ab. Ersetzt ab 85 % jede Ringfarbe |
| `crit` | `critical` | `#F4AFA3` Koralle | `#B3412F` | Kritisch: Dienst gestoppt, Site nicht erreichbar, Server nicht erreichbar |
| `maint` | `maintenance` | `#8FA8C8` Schieferblau | `#3F6390` | Wartung, Warnungen stummgeschaltet |
| `idle` | `muted` | `#8C9699` | `#5D6678` | Alles gut auf der Notch: Symbole sind grau, nicht grün. Auch „kein Kontakt“ (hohl) |

Die Leiste und die Schublade am Computer (`app/lib/desktop/notch_style.dart`) nutzen dieselben Zustandswerte und fügen einige eigene dunkle Flächen hinzu:

| Token | `NotchColors` | Wert | Verwendung |
|---|---|---|---|
| `notch-border` | `border` | `#1A2024` | Rahmen der Legende, der Schublade und der Schublade der Kapsel |
| `notch-card` | `card` | `#0B0E10` | Karten in der Schublade und auf der Serverseite |
| `notch-divider` | `divider` | `#14191C` | Trennlinien in der Schublade |
| `notch-row` | `rowLine` | `#12171A` | Linien zwischen Tabellenzeilen (Análise) |
| `notch-dim` | `dim` | `#5E686C` | Hinweise und Tastenkappen: die Fußzeile der Legende, „Ctrl Alt V“ |
| `notch-ring-track` | `uptimeTrack` | `#1F262A` | Spur des Flottenrings in der Leiste |

`notch-dim` auf Schwarz hat 3.67:1: Es wird nur für Hinweise ab 11 px genutzt, die etwas wiederholen, das anderswo gesagt wird, nie für Informationen, die der Nutzer braucht.

Auf der Notch ist **alles gut grau**. Grün steht auf Seiten und Chips für „in Betrieb“, nie als dauerhaftes Signal auf der Leiste.

### Hell (geplant)

Die App liefert heute nur das dunkle Theme (`vigilTheme()` wird mit `Brightness.dark` gebaut). Dies sind die Werte für das helle Theme, wenn es hinzukommt: auf dem Smartphone als Option, am Computer dem System folgend. Die Notch-Leiste, die Kapsel und die Schublade bleiben in jedem Theme schwarz.

| Token | Wert | Quelle |
|---|---|---|
| `bg` | `#F2F4F7` | Helles Theme von Keel |
| `surface` | `#FFFFFF` | |
| `surface-2` | `#F7F8FA` | |
| `line` | `#DDE2E7` | |
| `text` | `#12171A` | |
| `text-2` | `#5D6678` | Heller sekundärer Text von Keel |
| `gold` | `#8A6A2C` | X-Delta-Core-Akzent von Keel im hellen Modus |
| `on-gold` | `#FFFFFF` | |

### Kontrast

Geprüft mit der Formel aus WCAG 2.1 gegen jeden Hintergrund, auf dem die Farbe gezeichnet wird. Jede Text-, Symbol- und Zustandsfarbe oben erreicht mindestens **4.5:1** (WCAG AA für normalen Text; 3:1 ist die Grenze für großen Text und Symbole).

| Paar (dunkel) | Verhältnis |
|---|---|
| `text` auf `bg` / `surface` / `surface-2` | 17.22 / 16.38 / 15.58 |
| `text-soft` auf `surface` | 11.63 |
| `text-2` auf `bg` / `surface` / `surface-2` / `notch` | 6.59 / 6.27 / 5.96 / 6.94 |
| `gold` auf `bg` / `surface` / `notch` | 11.08 / 10.54 / 11.66 |
| `gold-deep` auf `surface` / `surface-2` | 5.95 / 5.66 |
| `on-gold` auf `gold` | 10.46 |
| `ok` / `warn` / `crit` / `maint` auf `surface` | 10.33 / 10.24 / 10.40 / 7.77 |
| `ok` / `warn` / `crit` auf `notch` | 11.43 / 11.34 / 11.51 |
| Text eines Status-Chips auf seiner eigenen 10-%-Füllung (`ok` / `warn` / `crit` / `maint`) | 8.72 / 8.61 / 8.75 / 6.74 |

| Paar (hell, geplant) | Verhältnis |
|---|---|
| `text` auf `bg` / `surface` | 16.38 / 18.05 |
| `text-2` auf `bg` / `surface` / `surface-2` | 5.24 / 5.77 / 5.43 |
| `gold` auf `bg` / `surface` (niedrigster Wert des hellen Themes) | 4.56 / 5.03 |
| `on-gold` (`#FFFFFF`) auf `gold` | 5.03 |
| `ok` / `warn` / `crit` / `maint` auf `bg` | 4.87 / 5.01 / 5.13 / 5.61 |

`line` und `line-strong` sind dekorativ (1.2:1 bis 1.6:1): Keine Information darf allein von ihnen abhängen. Der Wert eines Rings wird durch seinen farbigen Bogen und die Zahl darunter getragen, nicht durch die Spur; eine Schaltfläche erkennt man an ihrer Beschriftung, nicht an ihrem Rahmen.

Der Text deaktivierter Schaltflächen nutzt `text-2` (`disabledForegroundColor` im `OutlinedButton`-Theme der App), 6.59:1 auf `bg`. Der Standard von Flutter, 38 % von `text`, erreicht nur etwa 3.2:1 und wird nicht genutzt.

## Schrift

<img src="../assets/v1/ds-type-de.svg" width="100%" alt="Schrift von Vigil: Manrope für die Oberfläche, Fraunces kursiv für hervorgehobene Wörter, JetBrains Mono für technische Werte, und die Größenskala."/>

| Familie | Verwendung | Schnitte |
|---|---|---|
| **Manrope** | Alles in der Oberfläche | 800 Titel, 700 Beschriftungen und Schaltflächen, 600 sekundär, 400 Fließtext |
| **Fraunces kursiv** | Ein hervorgehobenes Wort in einem Titel, in Gold („Jede Maschine, *ein Ring*“). Nie für Fließtext | 500 |
| **JetBrains Mono** | Technische Werte: Prozente, IPs, Versionen, Ports, der Kopplungscode, Countdowns | 600, 400 |

| Stufe | Größe / Zeilenhöhe | Verwendung |
|---|---|---|
| Display | 34 / 40 | Fenstertitel, der Flottensatz auf dem Smartphone |
| Titel | 28 / 34 | Seitentitel |
| Überschrift | 20 / 26 | Maschinenname auf ihrer Seite, Kartentitel |
| Text | 15 / 22 | Text |
| Legende | 13 / 18 | Legenden, Tabellenzellen, Zeilen der Notch-Legende |
| Kicker | 11.5 / 14, Großbuchstaben, Laufweite 2.6 px, 700 | Abschnitts- und Schrittbeschriftungen über Titeln (`Eyebrow` in der App) |

Nichts kleiner als **11 px**. Zahlen in Tabellen und Ringen nutzen tabellarische Ziffern.

Die drei Familien werden heute in den Grafiken der Dokumentation genutzt. Die App bündelt sie noch nicht: Sie nutzt die Standardschrift der Plattform und die generische Familie `monospace`, mit den Schnitten und Größen oben.

## Abstände, Radien, Größen

| Token | Werte |
|---|---|
| Abstand (Basis 4 px) | `4` `8` `12` `16` `20` `24` `32` `48` |
| Radius | `6` Chips in Zeilen · `10` Schaltflächen in der Kopfzeile der Schublade · `12` Bedienelemente, Kacheln · `14` Infopanels, Listenzeilen, Karten in der Schublade, Felder des Kopplungscodes · `16` Schaltflächen auf dem Smartphone · `18` die unteren Ecken der Notch-Leiste · `20` große Karten auf dem Smartphone (die `Card` der App) · `22` die Hover-Legende · `24` die Schublade im Kapselmodus · `36` die unteren Ecken der Schublade unter einer Notch · `pill` die Kapsel, Umschalter, Status-Pillen |
| Höhe von Bedienelementen | `28` kompakt · `36` Standard · `44` Touch (minimales Touch-Ziel auf dem Smartphone und auf Touchscreens) · `54` Schaltflächen in voller Breite auf dem Smartphone |
| Leiste am Computer | Unter einer Notch: so hoch wie die Hardware-Notch und mindestens 440 px breit, mit der Breite der Kamera in der Mitte frei (Ersatzwert 34 px hoch, 190 px Lücke). Kapsel (Windows, Macs ohne Notch): 30 px hoch, 10 px unter dem oberen Rand. Eine Glyphe von 7 px pro Server, etwa 6 px Abstand; Site-Quadrate von 6 px; ein Flottenring von 14 px |
| Panels am Computer | Legende 420 px breit; Schublade 960 px breit; Serverseite bis 786 px hoch; Blätter 660 px hoch |
| Symbole | 16 px mit 1.6 px Strich, runde Enden und Ecken |

## Bewegung

| Token | Wert | Verwendung |
|---|---|---|
| `ease` | `cubic-bezier(.2, .7, .2, 1)` | Standard für jeden Übergang |
| `notch-resize` | 260 ms, ease out (kubisch) | Das Panel ändert seine Größe zwischen Schublade, Serverseite und Blättern (in der App erscheint die Schublade selbst ohne Übergang aus der Leiste) |
| `notch-switch` | 180 ms Überblenden | Wechsel dessen, was das Panel zeigt |
| `hover-delay` | 250 ms | Bevor sich die Legende unter der Leiste öffnet |
| `leave-collapse` | 450 ms | Nachdem der Zeiger sie verlassen hat, klappen die Schublade oder die Serverseite in die Leiste zurück (nicht, solange das Suchfeld den Fokus hat; Blätter bleiben offen) |
| `fast` | 150 ms | Hover, Drücken, Tabwechsel |
| `ring-draw` | 1.2 bis 1.6 s, `ease` | Ringe zeichnen sich beim ersten Anzeigen ein; spätere Updates animieren in 700 ms zum neuen Wert |
| `warn-hold` | 4 s | Wie lange die Leiste den Grund einer neuen Warnung oder eines verlorenen Kontakts zeigt; ein kritischer Grund bleibt, bis die Schublade geöffnet wird |
| `crit-pulse` | 1.2 s in jede Richtung in der Leiste (1.1 s im `StatusDot` des Smartphones) | Eine kritische Glyphe blendet auf 55 % ab und ihr Halo wächst um 1.5 px, bis sie gesehen wurde |

Mit **Bewegung reduzieren** hört die kritische Glyphe auf zu pulsieren und bleibt voll korallenfarben (die Leiste und das Smartphone lesen die Systemeinstellung). Für dieselbe Einstellung geplant: die Schublade öffnet sich als Überblenden von 150 ms, und Ringe erscheinen direkt mit ihrem Wert.

## Komponenten

<img src="../assets/v1/ds-components-de.svg" width="100%" alt="Komponenten von Vigil: Notch-Glyphen, der Server-Ring, die Notch-Leiste, Schaltflächen und Status-Chips."/>

### Notch-Glyphen

| Glyphe | Bedeutet | Heute in der Leiste am Computer |
|---|---|---|
| Punkt, 7 px, `idle` | Ein Server, alles gut | Ja |
| Dreieck, 7 px, `warn`, mit einem Halo von 22 % | Ein Server mit einer Warnung | Ja |
| Raute, 7 px, `crit`, mit einem Halo, pulsierend | Ein kritischer Server | Ja |
| Hohler Punkt, 7 px, 1.5 px Strich, `idle` | Ein Server ohne Kontakt | Ja |
| Abgerundetes Quadrat, 6 px, Radius 1.5, `idle` | Eine veröffentlichte Site (höchstens 12) | Ja, immer grau: der Zustand pro Site ist geplant |
| Kleiner Ring, 14 px, 2.6 px Strich | Anteil der Server, die gerade Kontakt haben: `ok` bei 100 %, `warn` ab 50 %, `crit` darunter | Ja |
| Kleiner Punkt, 3.6 px | In Wartung, Warnungen stummgeschaltet | Geplant |
| Goldenes Schloss + Countdown (mono) | Ein offener Tunnel und die Restzeit | Geplant |

Die **Form** der Glyphe sagt, was sie ist, und ihre **Farbe**, wie es ihr geht, sodass ein Zustand nie allein durch Farbe ausgedrückt wird: Jeder Zustand hat seine eigene Form (`NotchGlyph` in `app/lib/desktop/notch_style.dart`; der `StatusDot` des Smartphones in `app/lib/widgets/rings.dart` nutzt dieselben Formen). Screenreader bekommen den Zustand in Worten („Tudo bem“, „Aviso“, „Crítico“, „Sem contacto“). Die Hover-Legende wiederholt jeden Server mit seinem Namen und dem Grund in Worten. Die Leiste zeigt keine Fotos; die Fotos sind in der Schublade.

### Leiste, Legende und Schublade am Computer

Am Computer hat Vigil kein gewöhnliches Fenster: Es ist diese Leiste, immer oben in der Mitte des Bildschirms, und alles öffnet sich aus ihr.

- **Leiste unter einer Notch (macOS):** `notch`-Schwarz, um die Hardware-Notch herum, so hoch wie die Notch, mindestens 440 px breit, mit unteren Ecken von 18 px Radius. Server-Glyphen und Site-Quadrate links von der Kamera, der Flottenring rechts.
- **Kapsel (Windows, Macs ohne Notch):** eine schwarze Pille, 30 px hoch, 10 px unter dem oberen Rand, zentriert, mit 1 px Rahmen in `line` und 16 px Innenabstand; Server-Glyphen, eine dünne Trennlinie, Site-Quadrate und der Flottenring. Ohne Server: das Vigil-Zeichen und „Vigil · sem servidores“.
- **Meldung mit Grund:** Wenn ein Server zu Warnung, kritisch oder ohne Kontakt wechselt, erscheinen sein Name und der Grund in der Leiste („api-eu-01 · disco 86 %“) in 11.5 px 700, in `warn`, `crit` (800) oder `text-soft`. Sie verschwindet nach 4 s; eine kritische bleibt, mit einer korallenfarbenen Kontur um die Leiste, bis die Schublade geöffnet wird.
- **Legende:** nach 250 ms Hover ein schwarzes Panel, 420 px breit, 10 px unter der Leiste, Radius 22, Rahmen in `notch-border`, ohne Schatten. Eine Zeile pro Server: Glyphe, Name (13 px 700), Grund (in `warn` oder `crit`, wenn er Aufmerksamkeit braucht). Fußzeile in `notch-dim`: „Clique para abrir · clique direito para Definições“. Ein Klick darauf öffnet die Schublade.
- **Öffnen:** Ein Klick auf die Leiste, das Symbol im Infobereich oder in der Menüleiste oder **Ctrl+Alt+V** (**⌃⌥V** unter macOS) öffnet die Schublade; das Tastenkürzel setzt außerdem den Cursor ins Suchfeld. Ein Rechtsklick öffnet Definições. **Esc**, ein Klick auf die Leiste oder ein Verlassen mit dem Zeiger für 450 ms klappt sie zurück.
- **Schublade:** 960 px breit, schwarz, Rahmen in `notch-border`, ohne Schatten; untere Ecken 36 unter einer Notch, 24 ringsum im Kapselmodus (die Glyphen der Kapsel, die Tastenkappe „Ctrl Alt V“ und der Ring bleiben in ihrer obersten Zeile). Inhalt, von oben nach unten:
  - Kopfzeile: „Frota“, „N máquinas · N sites“ und die Zahl der Warnungen in `warn`; ein segmentierter Umschalter **Completo / Leve** (standardmäßig Completo, nicht gespeichert); die Schaltflächen **Análise** und **Definições** (34 px, Radius 10, Symbol in `gold`);
  - bis zu fünf Server als Ringe um ihre Fotos, der dringendste größer (Ring von 196 px) in der Mitte und die anderen mit 120 px; in Completo ergänzt jede Kachel die drei Werte, eine Zeile mit Laufzeit, Sites und Maschinentyp sowie eine Pille mit dem Grund; eine gestrichelte Kachel **Emparelhar** (Kreis von 84 px) öffnet „Adicionar servidor“;
  - in Completo vier Live-Zahlen: veröffentlichte Sites, aktive Warnungen, Server mit Kontakt, durchschnittliche CPU;
  - ein Suchfeld (44 px, Radius 15) für den Namen oder die Adresse eines Servers, mit der Tastenkappe „Ctrl Alt V“; Enter öffnet das erste Ergebnis;
  - Fußzeile: die Legende der Ringe (Disco, Memória, CPU, von außen nach innen) und „Pedidos assinados · rede privada“.
- **Serverseite (in der Schublade):** „‹ Frota“, ein Ring von 132 px, der Name (28 px), eine Status-Pille, Hardware und System, Keel-Version, Host, Laufzeit und Rolle; **Abrir Keel**, **Túnel 15 min** (nur Administrator) und **Remover** (mit einer Bestätigungsleiste); Tabs **Desempenho**, **Alertas** und **Acesso**.
- **Blätter (in der Schublade, 660 px hoch, „‹ Frota“ zum Zurückgehen):** **Adicionar servidor** (die Prüfung des privaten Netzwerks und zwei Karten, „Receber de um telemóvel“ und „Adicionar com código“), **Conta Vigil**, **Definições** und **Análise da frota**.
- **Definições:** „Iniciar com o Windows“ / „Abrir o Vigil ao iniciar sessão“ (standardmäßig aus), Conta Vigil, die Version und **Atualizações** sowie **Sair do Vigil** in `crit`.
- **Análise da frota:** eine Tabelle mit den aktuellen Werten jedes Servers (Zustand, CPU, Speicher, Festplatte, Sites) und der Satz zur Flotte. Zeiträume, Diagramme, Verlauf und ein PDF-Bericht sind geplant.
- **Infobereich und Menüleiste:** Windows zeigt das App-Symbol im Infobereich (ein Klick öffnet die Schublade; der Tooltip ist der Satz zur Flotte; eine allgemeine Sprechblase bei einer neuen kritischen Warnung). macOS zeigt das Vigil-Zeichen in der Menüleiste. Beide Menüs: **Abrir a frota**, **Adicionar servidor (código)**, **Conta Vigil**, **Definições**, **Sair do Vigil**.

### Server-Ring

<img src="../assets/v1/screen-ring-de.svg" width="100%" alt="Die Flotten-Schublade mit Server-Ringen (Konzeptillustration mit Demodaten)."/>

- Drei konzentrische Ringe, von außen nach innen: **Festplatte** (`ok` Salbei), **Speicher** (`ivory`), **CPU** (`gold`). Jeder beginnt bei 12 Uhr und läuft im Uhrzeigersinn.
- Jeder Ring bei **85 % oder mehr wird `warn` bernsteinfarben**. Eine Maschine, die kritisch oder ohne Kontakt ist, zeigt eine Darstellung in `crit` oder hohl auf ihrem Foto und in ihrer Beschriftung; die Ringe zeigen weiter die letzten bekannten Werte.
- Spur: `line` in der App (die Illustrationen der Dokumentation zeichnen sie in `line-strong` mit 55 % Deckkraft). Runde Enden am Wertebogen.
- Größen in der App (`ServerRings`): ein quadratischer Rahmen, standardmäßig 132 px; Strich 4.5 % des Rahmens; jeder Ring 1.7 Strichbreiten innerhalb des vorigen; das Maschinenfoto, kreisförmig zugeschnitten, 56 % so breit wie der Rahmen. Die Illustrationen nutzen Radius 46 mit 4.6 px Strich für kleine Ringe und Radius 70 mit 6 px für die Maschine, die Aufmerksamkeit braucht.
- Das **Maschinenfoto** sitzt in der Mitte, auf transparentem Hintergrund freigestellt, mit einem weichen Kontaktschatten. Unter dem Ring: Name (700), System (`text-2`), die drei Werte in mono und der Grund einer Warnung in `warn`.

### Maschinenfotos

Jede Maschine wird mit einem **Foto ihrer Art** gezeigt, dem `server.hardware.kind`, das Keel meldet: `mac-mini`, `mac-studio`, `mac-pro`, `imac`, `macbook`, `laptop`, `desktop`, `mini-pc`, `raspberry-pi`, `nas`, `vps`, `cloud`, `container`, `phone` und `unknown` für alles andere. Keel erkennt die Art, und ein Administrator kann sie in Keel korrigieren; Vigil hat keine eigene Auswahl. Die Fotos sind transparente, freigestellte PNGs in `app/assets/servers/<kind>.png`, 1024 px, erzeugt von `tools/server_photos.py` aus Fotos von Unsplash (Unsplash License, Credits in `app/assets/servers/CREDITS.md`): Der Hintergrund wird mit rembg entfernt, Löcher werden gefüllt, und das Bild wird zugeschnitten. `vps`, `cloud` und `unknown` sind abgerundete, weich auslaufende Ausschnitte eines Fotos aus einem Rechenzentrum, weil die echte Maschine nicht zu sehen ist, und `container` nutzt das Bild von `vps`.

- Das Foto ist für jeden Zustand gleich; der Zustand wird durch den Ring und die Beschriftung um es herum getragen.
- Es sitzt in den Ringen und auf der Serverseite, auf jedem Hintergrund, und wird in der Größe dekodiert, in der es angezeigt wird. Die Leiste am Computer zeigt Glyphen, keine Fotos.
- Daneben nennt eine Zeile die Maschine: die Art und den Anbieter oder Hersteller und das Modell („VPS · Hetzner“, „Mac mini · Macmini9,1“).
- Kann ein Foto nicht geladen werden, nimmt eine leere Form in derselben Größe seinen Platz ein.

<img src="../assets/v1/ds-devices-de.svg" width="100%" alt="Bibliothek der Maschinenbilder: Laptop, Mac mini, Desktop, Rack-Server, VPS und Platine."/>

Die Grafiken der Dokumentation enthalten die Fotos nicht: Sie nutzen sechs einfarbige Linienzeichnungen als Platzhalter (Laptop, Mac mini, Desktop, Rack-Server, VPS, Platine), 1.4 px Strich, runde Enden und Ecken, `gold`, oder `warn`, wenn die Maschine eine Warnung hat.

### Karten und Kacheln

- **Karte:** `surface`, 1 px `line`, Radius 20 (das `CardTheme` der App), ohne Erhebung. Innenabstand 18 bis 24.
- **Infopanel:** `surface`, 1 px `line`, Radius 14, Innenabstand 14; ein Symbol von 18 px in einer Zustandsfarbe und Text in `text-soft` mit 12.5 px (`InfoPanel`).
- **Kennzahl-Kachel:** `surface`, Radius 12; Beschriftung in Legende 700 `text-2`, Zusatz („30 d“, „heute“) in `gold-deep`, Wert in Überschrift 800. Ein Wert in einer Zustandsfarbe nur, wenn er Aufmerksamkeit braucht.
- **Konzept- und Demo-Etikett:** eine goldene Pille „KONZEPT · DEMODATEN“ auf jeder Illustration und im Demo-Modus.

### Schaltflächen

| Art | Aussehen | Verwendung |
|---|---|---|
| Primär | Füllung `gold`, Text `on-gold` 15 px 800, Radius 16, 54 px hoch und in voller Breite auf dem Smartphone (`FilledButton`) | Eine pro Ansicht: **Keel öffnen**, **Weiter**, **Koppeln** |
| Sekundär | Füllung `surface`, Rahmen `line-strong`, `text` 15 px 700, gleiche Form (`OutlinedButton`) | Tunnel…, Terminal, Abbrechen |
| Dezent | Nur Text, `gold` (oder `text-2` für „‹ Flotte“) | „‹ Flotte“, Links |
| Destruktiv | Sekundäres Aussehen mit Text in `crit`; nie der Standardfokus. In Dialogen eine Textschaltfläche in `crit` (10.40:1 auf `surface`) | Server neu starten, Widerrufen, Entfernen (entkoppeln) |

Am Computer sind kompakte Schaltflächen Pillen von 36 px Höhe, wie in den Illustrationen.

In einer destruktiven Bestätigung liegt der Fokus zuerst auf **Abbrechen**, damit ein versehentliches Enter nicht bestätigt.

### Status-Chips

Pille, 20 px hoch, Text 10.5 px 700 mit 0.8 px Laufweite, Zustandsfarbe mit 10 % Füllung und 35 % Rahmen: **In Betrieb**, **Warnung**, **Kritisch**, **Wartung**.

### Tabs und Umschalter

Pillen-Tabs: der aktive mit Text in `gold` auf einer goldenen Füllung von 14 % mit goldenem Rahmen von 40 %; inaktive Tabs in `text-2`. Die Umschalter Voll / Leicht und Zeitraum (24 h · 7 d · 30 d) nutzen dasselbe segmentierte Aussehen.

### Kopplungscode

Der 6-stellige Code wird in zwei Gruppen zu drei gezeigt. In der App (`pair_screen.dart`) hat jede Ziffer ihr eigenes Feld: 46 mal 62 px, Füllung `surface`, Rahmen `line-strong`, Radius 14, die Ziffer in mono 28 px 500 in `text`, mit einem Abstand von 14 px zwischen den Gruppen und der Anweisung darüber: den Code mit dem in Keel angezeigten vergleichen und dann dort genehmigen. Die Illustrationen zeigen das geplante Aussehen: `042 917` in JetBrains Mono 600, `gold`, in einer Karte mit goldenem Rahmen.

### Vigil-Konto, Genehmigung von Geräten und Computer-Code

Drei Ansichten, die mit dem optionalen Konto und dem Computer-Code hinzugekommen sind (`account_screen.dart`, `desktop_code_screen.dart`). Sie nutzen dieselben Tokens und Komponenten wie der Rest der App; was für sie spezifisch ist:

- **Kontocode (`SasCode`).** Der 6-stellige Code, den ein neues Gerät und das genehmigende Gerät beide zeigen, in einer Zeile in zwei Gruppen (`123 456`), mono 44 px 800, `gold`, Laufweite 6 (10.54:1 auf `surface`). Darunter eine Anweisung: prüfen, dass das andere Gerät genau denselben Code zeigt, bevor dort genehmigt wird. Das genehmigende Gerät bietet **Os códigos são iguais · Aprovar** (primär) und **Recusar** (sekundär). Der Kopplungscode von Keel behält die Ziffernfelder von oben, weil der Nutzer ihn mit dem Bildschirm von Keel vergleicht, nicht mit einem anderen Vigil-Gerät.
- **Anmeldeschaltflächen.** Die Google-Schaltfläche folgt Googles eigener dunkler Schaltfläche: Füllung `#131314`, Rahmen `#8E918F`, Text `#E3E3E3` 16 px 600 (14.47:1), das vierfarbige Google-Zeichen, die 54 px Höhe der App und Radius 16. Die Schaltfläche für X Delta Core ist eine sekundäre Schaltfläche. Einen anderen Anbieter gibt es nicht.
- **Kontosymbol** in der App-Leiste der Serverliste, mit einem Abzeichen in `gold`, wenn ein neues Gerät auf Genehmigung wartet.
- **Synchronisierungszustand:** eine Karte mit einem Wolkensymbol in `ok` (synchronisiert, mit der Uhrzeit) oder `warn` (noch nicht synchronisiert).
- **Auf anderen Geräten:** unter den gekoppelten Servern eine Überzeile „Noutros dispositivos“ und eine Zeile pro Server, den nur andere Geräte des Kontos halten: ein Serversymbol in `text-2`, der Name, „host · em <devices>“ und ein Schloss. Auf einem Computer ergänzt die Zeile „a chegar do telemóvel“, wenn das Smartphone Administrator ist, oder „abrir no telemóvel para autorizar“, wenn nicht. Diese Zeilen haben keinen Zustand und tun beim Antippen nichts.
- **Zustellungen an Computer** (Smartphone): eine Zeile pro Server und Computer, mit einem Zustandssymbol: Häkchen in `ok` (zugestellt), Uhr in `gold` (wartet), Sperre in `text-2` (nur Operator), Fehler in `crit` (fehlgeschlagen), und der Grund in Worten.
- **Ansicht für den Computer-Code:** Überzeile, Überschrift, die Schritte, um den Code in Keel zu erstellen, ein Textfeld für den Code (`vigil://pair?...`) mit einer Schaltfläche **Colar** (einfügen), der Gerätename und **Continuar**; dann der Kopplungscode von Keel von oben, während auf die Genehmigung in Keel gewartet wird; dann „Servidor adicionado.“ mit einem Hinweis, dass dieser Computer keine anderen Geräte autorisieren kann.
- **Warnungen** nutzen ein Infopanel in `warn` (gehen alle Geräte verloren, ist die verschlüsselte Liste verloren); destruktive Kontoaktionen (ein Gerät entfernen, das Konto löschen, bei null anfangen) nutzen Text in `crit` und einen Bestätigungsdialog.

### Privates Netzwerk

- **Checkliste vor dem Koppeln:** Bevor der QR-Code von Keel gescannt oder sein Code eingefügt wird, ein Bottom Sheet mit der Überzeile „Antes de começar“, der Überschrift „Mesma rede privada que o servidor“, vier Prüfzeilen (Keel antwortet nur über ein privates Netzwerk; Tailscale empfohlen, eingeschaltet mit demselben Konto; NetBird, ZeroTier, ein anderes VPN oder dasselbe lokale Netzwerk funktionieren auch; die Adresse im Code von Keel ist die private Adresse des Servers), der primären Schaltfläche **Está ligado, continuar** und der sekundären **Abrir o Tailscale**.
- **Nicht im Netzwerk:** auf der Serverseite ein Infopanel in `warn` mit einem VPN-Schloss-Symbol und „Fora da rede privada. Ligue o Tailscale…“, gefolgt von **Abrir o Tailscale** (öffnet die Tailscale-App, wenn sie installiert ist, sonst ihre Download-Seite). In der Serverliste zeigt die Zeile dieselbe Meldung in einer Zeile, in `warn`.

### Bestätigung

Geplant: ein Sheet in der Schublade oder ein Bottom Sheet auf dem Smartphone: was passieren wird („nginx auf prod-web-01 neu starten?“), wo es festgehalten wird („Das kommt ins Audit-Log von Keel“), dann die biometrische Abfrage. Kritische Aktionen verlangen zusätzlich den 2FA-Code und, für den Neustart eines Servers, die Eingabe seines Namens. Heute fragt die App mit einem Bestätigungsdialog vor dem Entkoppeln eines Servers und vor den destruktiven Kontoaktionen nach.

## Symbole

Symbole von 16 px mit 1.6 px Strich und runden Enden, zentriert, in `gold` oder der aktuellen Textfarbe: QR, Smartphone, Laptop, Schild, Schloss, Schlüssel, Raster, Häkchen, Server, Dokument, Auge. Keine gefüllten Symbole außer dem Zeichen von Vigil und dem Zeichen von X Delta Core.

## Texte

- Kurze, einfache Sätze. Sag, was passiert ist und was zu tun ist: „api-eu-01 · Festplatte 86 %“, nicht „Schwellwert der Festplattennutzung überschritten“.
- Die Flotte in einem Satz: „Alles gut, außer api-eu-01 mit Festplatte bei 86 %.“
- Nenne den Ort, an dem eine Aktion festgehalten wird: „Das kommt ins Audit-Log von Keel.“
- Keine Ausrufezeichen, keine Emojis.

<a name="in-the-app-today"></a>
## In der App heute

Version 0.1.0 folgt den Farb-Tokens genau (`app/lib/theme.dart` und `app/lib/desktop/notch_style.dart` enthalten die Werte aus den Tabellen oben). Diese Teile dieses Dokuments sind noch nicht gebaut:

- das helle Theme (die App ist nur dunkel);
- die Schriften Manrope, Fraunces und JetBrains Mono (die App nutzt die Schrift der Plattform und `monospace`);
- auf dem Smartphone: die Tabs, Status-Chips, Kennzahl-Kacheln und das Bestätigungs-Sheet;
- in der Leiste am Computer: die Glyphen für Wartung und Tunnel und der Zustand pro Site; das animierte Öffnen aus der Leiste und Schatten an Legende und Schublade; das Panel in der Menüleiste mit Mini-Ringen;
- in der Schublade: Zeiträume der Analyse, Diagramme und ein PDF-Bericht; die Tabs Discos, Serviços und Ações und das Terminal; weitere Einstellungen (Schwellwerte, Darstellung, Ton, Tastenkürzel);
- der Zustand `maint`, der definiert ist, aber noch nirgends angezeigt wird.

Barrierefreiheits-Korrekturen, die schon in der App sind: Text deaktivierter Schaltflächen in `text-2` (6.59:1 statt etwa 3.2:1), die destruktive Schaltfläche des Entkoppeln-Dialogs in `crit` und eine eigene Form für jeden Zustand (Punkt, Dreieck, Raute, hohler Punkt) in der Notch-Leiste und in den Zustandsmarken der App, sodass kein Zustand allein durch Farbe ausgedrückt wird.

## Quelle der Grafiken

Die Tafeln auf dieser Seite und jedes Bild des README werden von `docs/assets/tools/build_docs_assets.py` aus denselben hier aufgeführten Werten erzeugt (siehe `docs/assets/tools/xdc_style.py`), in jeder Sprache der Dokumentation. Wenn sich ein Token ändert, ändere es gemeinsam in `xdc_style.py`, in `app/lib/theme.dart` und in `app/lib/desktop/notch_style.dart`.

<img src="../assets/v1/footer-de.svg" width="100%" alt="XDC Vigil von X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
