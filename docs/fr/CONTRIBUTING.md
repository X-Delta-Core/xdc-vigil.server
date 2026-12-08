<p align="right">
<a href="../../CONTRIBUTING.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/CONTRIBUTING.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<img src="../assets/v1/lang-fr-on.svg" height="30" alt="Français (cette page)"/>
<a href="../de/CONTRIBUTING.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-contributing-en.svg" width="100%" alt="XDC Vigil · Contributing"/>

# Contribuer à Vigil

Le code est public pour être lu et utilisé, mais **rien n'est fusionné sans l'accord de l'auteur**.

1. Faites un **fork**, créez votre branche et ouvrez une **pull request** vers `main`.
2. **Signez le [CLA](../../CLA.md)** une fois : un bot commente la PR et vous répondez avec la phrase indiquée.
3. Les vérifications automatiques doivent passer : tests Rust (`cargo test --manifest-path core/Cargo.toml`), vecteurs (`python tools/gen_vectors.py --check`) et signatures (`python scripts/sign.py --check`).
4. Les nouveaux fichiers reçoivent la ligne `XDC-SIG` avec `python scripts/sign.py`. Ne supprimez ni ne modifiez ces lignes.
5. L'auteur (`@Leonwardo`) relit et est le seul à accepter ou refuser.

Le protocole d'appairage est un contrat avec XDC Keel : il ne change jamais ici seul. Vulnérabilités : voir [SECURITY.md](../../SECURITY.md), jamais d'issue publique.

Le guide complet (Flutter, Rust, dossiers, images de la documentation) est en [anglais](../../CONTRIBUTING.md).

<img src="../assets/v1/footer-en.svg" width="100%" alt="XDC Vigil, X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
