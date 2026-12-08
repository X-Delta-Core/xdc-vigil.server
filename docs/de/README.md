<p align="right">
<a href="../../README.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/README.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/README.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/README.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/README.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<img src="../assets/v1/lang-de-on.svg" height="30" alt="Deutsch (diese Seite)"/>
</p>

<img src="../assets/v1/page-translation-en.svg" width="100%" alt="XDC Vigil — Server immer im Blick. Notch am Computer und App auf dem Smartphone für XDC Keel. In Entwicklung."/>

# XDC Vigil

**Die Begleit-App zu [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server): deine Server immer im Blick, am Computer und auf dem Smartphone.** Unter macOS und Windows sitzt sie in der Kamera-Notch (oder in einer kleinen schwarzen Kapsel oben am Bildschirm), mit einem Symbol pro Server. Auf dem Smartphone (zuerst Android, später iOS) zeigt sie die Flotte, Warnungen, Tunnel und Schnellaktionen.

> **Status: in Entwicklung (0.1.0, unveröffentlicht).** Es gibt noch keine Version zum Herunterladen. Die Bilder sind Konzeptillustrationen mit Demodaten, keine Screenshots einer fertigen App.

> Dies ist eine Kurzfassung. Die vollständige, maßgebliche Dokumentation ist auf [Englisch](../../README.md).

<img src="../assets/v1/screen-ring-en.svg" width="100%" alt="Die Flotten-Schublade: jede Maschine als drei Ringe (Festplatte, Speicher, CPU) um ihr eigenes Bild (Konzeptillustration mit Demodaten)."/>

## Was sie tut

- **Notch:** ein Symbol pro Maschine. Grau, wenn alles in Ordnung ist, Bernstein für eine Warnung, Koralle für Kritisches. Mit der Maus darüberfahren zeigt den Zustand jeder Maschine; ein Klick öffnet die Flotten-Schublade.
- **Ringe pro Server:** Festplatte, Speicher und CPU um das Bild der Maschine; die Maschine, die Aufmerksamkeit braucht, erscheint größer und in der Mitte.
- **Maschinenseite, Flottenanalyse und Smartphone-App**, mit Aktionen, die auf dem Gerät bestätigt und von Keel ausgeführt und protokolliert werden.

## Koppeln per QR-Code

Ein Server lässt sich **nur hinzufügen, indem man mit dem Smartphone den QR-Code scannt, den das XDC Keel genau dieses Servers anzeigt**. Es gibt kein Feld für eine Adresse, ein Token oder ein Passwort.

1. In Keel unter **Einstellungen → Vigil** gibt ein Administrator erneut sein Passwort und den 2FA-Code ein und wählt die Rolle (Operator oder Administrator). Der QR-Code gilt **120 Sekunden** und ist **einmalig** verwendbar.
2. Das Smartphone liest den Code, pinnt den öffentlichen Schlüssel von Keel und sendet seinen eigenen Ed25519-Schlüssel (der private Schlüssel verlässt das Gerät nie).
3. Das Smartphone prüft die Signatur von Keel und zeigt einen 6-stelligen Code.
4. Der Administrator vergleicht den Code auf beiden Bildschirmen und klickt in Keel auf **Genehmigen**.
5. Der Computer erhält Server per **Delegation**: Er zeigt seinen eigenen QR-Code, das gekoppelte Smartphone scannt ihn und registriert den Computer bei Keel.

Das genaue Protokoll steht in [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (auf Englisch).

## Sicherheit

- Vigil öffnet keinen neuen Port auf dem Server.
- Private Schlüssel geschützt durch den Schlüsselspeicher der jeweiligen Plattform; Keel speichert nur öffentliche Schlüssel.
- Jede Anfrage ist signiert, kurz gültig und trägt eine einmalige Nonce: Es gibt keine Tokens, die man stehlen könnte.
- Nichts ändert sich ohne Bestätigung auf dem Gerät und einen Eintrag im Audit-Log von Keel. Ein verlorenes Gerät wird in Keel sofort widerrufen.

Sicherheitslücken: bitte kein öffentliches Issue, siehe [SECURITY.md](../../SECURITY.md).

## Plattformen

| Plattform | Status |
|---|---|
| macOS (Notch) · Windows (Kapsel und Infobereich) · Android | In Entwicklung |
| iOS | Später |
| Vigil-Agent (Mac oder PC ohne Keel) · Relay und Push-Benachrichtigungen | Geplant |

## Dokumente (auf Englisch)

[Produktanforderungen](../prd.md) · [Architektur](../architecture.md) · [Design-System](../design-system.md) · [Changelog](../../CHANGELOG.md) · [Mitwirken](CONTRIBUTING.md)

## Lizenz

Öffentlicher Code, kostenlos zu lesen und zu nutzen, auch im Unternehmen, unter der [XDC Source-Available License 1.0](../../LICENSE). Es ist kein Open Source: Der Code darf nicht verändert, weiterverkauft, weiterverbreitet oder als Dienst angeboten werden.

<img src="../assets/v1/footer-en.svg" width="100%" alt="XDC Vigil von X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
