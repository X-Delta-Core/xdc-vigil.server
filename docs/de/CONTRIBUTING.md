<p align="right">
<a href="../../CONTRIBUTING.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/CONTRIBUTING.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="../fr/CONTRIBUTING.md"><img src="../assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<img src="../assets/v1/lang-de-on.svg" height="30" alt="Deutsch (diese Seite)"/>
</p>

<img src="../assets/v1/page-contributing-en.svg" width="100%" alt="XDC Vigil · Contributing"/>

# Zu Vigil beitragen

Der Code ist öffentlich lesbar und nutzbar, aber **nichts wird ohne Zustimmung des Autors übernommen**.

1. **Forke** das Repository, lege einen Branch an und öffne einen **Pull Request** nach `main`.
2. **Unterschreibe das [CLA](../../CLA.md)** einmal: Ein Bot kommentiert den PR, und du antwortest mit dem angezeigten Satz.
3. Die automatischen Prüfungen müssen bestehen: Rust-Tests (`cargo test --manifest-path core/Cargo.toml`), Vektoren (`python tools/gen_vectors.py --check`) und Signaturen (`python scripts/sign.py --check`).
4. Neue Dateien erhalten die `XDC-SIG`-Zeile mit `python scripts/sign.py`. Diese Zeilen nicht entfernen oder ändern.
5. Der Autor (`@Leonwardo`) prüft und entscheidet als Einziger über Annahme oder Ablehnung.

Das Kopplungsprotokoll ist ein Vertrag mit XDC Keel und ändert sich nie nur hier. Sicherheitslücken: siehe [SECURITY.md](../../SECURITY.md), niemals ein öffentliches Issue.

Die vollständige Anleitung (Flutter, Rust, Ordner, Bilder der Dokumentation) ist auf [Englisch](../../CONTRIBUTING.md).

<img src="../assets/v1/footer-en.svg" width="100%" alt="XDC Vigil, X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
