<p align="right">
<a href="../../SECURITY.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/SECURITY.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/SECURITY.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/SECURITY.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/SECURITY.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<img src="../assets/v1/lang-de-on.svg" height="30" alt="Deutsch (diese Seite)"/>
</p>

<img src="../assets/v1/page-security-de.svg" width="100%" alt="XDC Vigil · Sicherheit — vertraulich melden. Wie du eine Sicherheitslücke meldest und was danach passiert."/>

# Sicherheitsrichtlinie

Vigil hält Schlüssel, die auf Servern handeln können. Ein Fehler darin kann schwerer wiegen als ein Fehler in den meisten Apps, deshalb sind Meldungen willkommen und werden ernst genommen.

## Eine Sicherheitslücke melden

**Öffne für eine Sicherheitslücke kein öffentliches Issue, keine Diskussion und keinen Pull Request.**

Schicke eine E-Mail an **operations@xdeltacore.com** mit:

- was betroffen ist (App und Plattform, `vigil-core`, das Kopplungsprotokoll oder dessen Seite in Keel) und die Version oder der Commit;
- den Schritten, um es nachzustellen, oder einem Proof of Concept;
- was ein Angreifer gewinnt und was er vorher braucht (Position im Netzwerk, ein gekoppeltes Gerät, physischen Zugriff…);
- ob du genannt werden möchtest, und unter welchem Namen.

Bitte nutze nur Testserver und Testgeräte. Greife nicht auf Daten zu, die nicht dir gehören, beeinträchtige nicht die Server anderer Leute, und gib uns eine angemessene Zeit, das Problem zu beheben, bevor du öffentlich darüber sprichst.

## Was danach passiert

1. Du erhältst eine Eingangsbestätigung.
2. Die Meldung wird nachgestellt und ihr Schweregrad bewertet.
3. Die Korrektur wird vertraulich vorbereitet. Liegt das Problem im Kopplungsprotokoll, wird es in Vigil und in [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) gemeinsam behoben, weil beide denselben Vertrag implementieren.
4. Eine Version wird veröffentlicht, und der [CHANGELOG](CHANGELOG.md) sagt, was behoben wurde. Wenn du möchtest, wirst du genannt.

## Geltungsbereich

Im Geltungsbereich: die Apps in diesem Repository, der gemeinsame Rust-Kern, das Kopplungsprotokoll und die signierten Anfragen, wie sie hier implementiert sind, der Updater und die Signierung der Releases, die direkte Verbindung von Smartphone zu Computer (der QR-Code, die versiegelte Übergabe und ihr Listener auf dem Computer), das Kontomodul der X-Delta-Core-API (`Xdc.Modules.Vigil`, das die aktuelle App nicht nutzt), die lokale Speicherung von Schlüsseln und zwischengespeicherten Daten sowie alles, was es erlauben würde, dass ein Gerät hinzugefügt wird, handelt oder gekoppelt bleibt, ohne die in der [Architektur](architecture.md) beschriebenen Bestätigungen.

Probleme in XDC Keel selbst können an dieselbe Adresse geschickt werden.

<a name="private-network"></a>
## Privates Netzwerk

Vigil spricht mit Keel nur über ein privates Netzwerk, das sich der Server und die Geräte des Benutzers teilen (Tailscale empfohlen; NetBird, ZeroTier, das lokale Netzwerk oder ein anderes VPN). Keel lehnt jede Anfrage von Vigil von außerhalb privater Adressbereiche ab, auch eine korrekt signierte, sodass die Geräte-API aus dem öffentlichen Internet nicht erreichbar ist. Eine Meldung, die aus dem öffentlichen Internet eine Vigil-Route in Keel erreicht oder die App dazu bringt, einen Geräteschlüssel oder eine signierte Anfrage an eine öffentliche Adresse zu senden, die sie nicht aus dem Code von Keel bekommen hat, liegt im Geltungsbereich.

<a name="vigil-account"></a>
## Vigil-Konto

Die App hat seit 0.2.0 kein Vigil-Konto mehr: Smartphones und Computer werden direkt per QR-Code verbunden, ohne Konto und ohne Relay (siehe [Abläufe](../../app/README.md#flows)). Das Konto-Design und sein Servermodul (`Xdc.Modules.Vigil` in xdc-api) bleiben als Spezifikation und für eine mögliche Rückkehr erhalten. Das Design soll sicherstellen, dass ein kompromittierter Kontoserver weder Server noch die Serverliste kompromittiert. Was es garantieren soll, und was eine Meldung dagegen brechen würde:

- **Es gewährt nie Zugriff auf einen Server.** Der Zugriff auf einen Server braucht weiterhin den Code von Keel, das Keel-Passwort und 2FA sowie einen Administrator, der den 6-stelligen Code in Keel genehmigt. Die Geräteschlüssel für Keel werden nie synchronisiert.
- **Zero Knowledge.** Die Serverliste wird auf den Geräten mit einem Tresorschlüssel verschlüsselt, den der Kontoserver nie erhält; er sieht nur Chiffretext, öffentliche Schlüssel, Gerätenamen und Plattformen sowie Größe und Zeitpunkt der Nachrichten.
- **Kein stilles Gerät.** Ein neues Gerät bleibt ausstehend, bis ein vertrauenswürdiges Gerät es genehmigt, nachdem der Nutzer denselben 6-stelligen Code auf beiden Bildschirmen verglichen hat. Der Vergleich ist Commit-then-Reveal, sodass der Server keine Schlüssel wählen kann, mit denen die Codes übereinstimmen.
- **Keine Wiederholung.** Die App lehnt einen Tresor ab, der älter ist als der neueste, den sie gesehen hat (Version und Epoche), und jede Verpackung des Tresorschlüssels ist von dem Gerät signiert, das sie erstellt hat.
- **Keine Bearer-Tokens.** Jede Kontoanfrage ist mit dem Kontoschlüssel des Geräts signiert, mit einem Zeitfenster von 60 Sekunden und einer einmaligen Nonce.

Die Grenzen werden offen genannt: Der Kontoserver kann den Dienst verweigern oder den Tresor löschen, und gehen alle Geräte verloren, ist der Tresor verloren. Das vollständige Design steht in [account.md](account.md).

<a name="release-key"></a>
## Release-Schlüssel

Vigil installiert ein Update nur, wenn sein Manifest mit dem **Release-Schlüssel** von X Delta Core (Ed25519) signiert ist. So wird dieser Schlüssel behandelt:

- Er wird mit `python scripts/release.py keygen <file>` erzeugt, das sich weigert, innerhalb des Repositorys zu schreiben. Der private Seed liegt nur in dieser Datei, die offline aufbewahrt wird, und im GitHub-Secret `VIGIL_RELEASE_KEY`, das der Release-Workflow nutzt. Er wird nie committet.
- Seine öffentliche Hälfte ist in `RELEASE_KEYS` in `core/src/update.rs` gepinnt (Release-Schlüssel 1, 2026-12-08) und damit Teil jedes Builds. Wäre diese Liste leer, würde jeder Build jedes Update ablehnen, und ein getaggtes Release würde vor dem Bauen abbrechen.
- Den Schlüssel zu wechseln heißt, zuerst eine Version auszuliefern, die den neuen öffentlichen Schlüssel pinnt (und während des Wechsels auch den alten) und mit dem alten Schlüssel signiert ist, bevor Releases mit dem neuen signiert werden.
- Wenn der private Seed geleakt sein könnte, sag uns unter der Adresse oben Bescheid. Ein Build, der einem geleakten Schlüssel noch vertraut, sollte von Hand ersetzt werden, durch ein Release, das mit einem neuen Schlüssel signiert ist.
- Release-Builds für Android werden außerdem mit einem festen Keystore signiert (Secrets `ANDROID_KEYSTORE_*`); Android lehnt ein Update ab, das mit einem anderen signiert ist.

## Unterstützte Versionen

Vigil ist in Entwicklung (0.x, aktuelle Version 0.2.0). Sicherheitskorrekturen gehen in das neueste Release und erreichen installierte Apps über den signierten Updater. Die Installer sind nicht mit einem Authenticode- oder Apple-Developer-Zertifikat signiert, daher warnen Windows SmartScreen und macOS Gatekeeper; die Update-Manifeste sind mit dem Release-Schlüssel signiert.

<img src="../assets/v1/footer-de.svg" width="100%" alt="XDC Vigil von X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
