<p align="right">
<a href="../../CONTRIBUTING.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/CONTRIBUTING.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/CONTRIBUTING.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<img src="../assets/v1/lang-fr-on.svg" height="30" alt="Français (cette page)"/>
<a href="../de/CONTRIBUTING.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-contributing-fr.svg" width="100%" alt="XDC Vigil · Contribuer — proposer une amélioration. Flutter et Rust, signatures, le CLA et la relecture de l'auteur."/>

# Contribuer à Vigil

Le code est public pour être lu et utilisé par tous, mais **rien n'est fusionné sans l'accord de l'auteur**. Merci de vouloir aider.

## Comment ça marche

1. Faites un **fork** du dépôt et créez votre branche.
2. Ouvrez une **pull request** vers `main` avec une description claire de ce qui change et pourquoi.
3. **Signez le CLA** (une fois) : dans votre première pull request, ajoutez un commentaire indiquant que vous avez lu le [CLA](CLA.md) et que vous l'acceptez.
4. Les vérifications s'exécutent automatiquement sur GitHub et doivent passer : le cœur Rust (clippy et tests), l'app Flutter (bindings, `flutter analyze`, `flutter test`, et des builds de débogage pour Windows, Android, iOS et macOS), les vecteurs de vérification croisée (appairage et mises à jour) et les signatures des fichiers.
5. La PR reste **en attente** : l'auteur (`@Leonwardo`) la relit, peut demander des modifications et est le seul à l'accepter ou la refuser.

## Conditions

- Vous confirmez que le code est le vôtre et vous acceptez le [CLA](CLA.md) et la **section 4 de la [licence](../../LICENSE)** : X Delta Core peut utiliser, modifier et relicencier votre contribution dans le cadre de Vigil. Vous restez l'auteur.
- Ne supprimez ni ne modifiez les lignes `XDC-SIG` en tête des fichiers. Les nouveaux fichiers reçoivent la leur avec `python scripts/sign.py`.
- Sécurité : n'ouvrez jamais d'issue publique pour une vulnérabilité. Voir [SECURITY.md](SECURITY.md).
- Le protocole d'appairage est un contrat avec [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) ([`docs/vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) dans le dépôt de Keel, en anglais). Il ne change jamais ici seul : toute modification augmente la version du protocole et arrive dans les deux dépôts en même temps.
- Tout ce qui touche à la confiance (clés, appairage, signatures, stockage) va dans `core/`, en Rust, avec des tests. L'interface ne décide jamais si un serveur est digne de confiance.
- Aucune nouvelle dépendance sans discussion préalable, surtout dans `core/`.
- Documentation : les fichiers en anglais font référence ; les traductions vont dans `docs/<langue>/`.

## Développement

Il vous faut **Rust** (stable, 1.75 ou plus récent), **Python 3.11+** avec le paquet `cryptography` (pour le script de signature et les vecteurs de test) et, pour les apps, le **Flutter SDK 3.29 ou plus récent** (Dart 3.7), `flutter_rust_bridge_codegen` **2.11.1** (`cargo install flutter_rust_bridge_codegen --version 2.11.1 --locked`) et la chaîne d'outils de chaque plateforme que vous compilez : Xcode et CocoaPods sur macOS (l'app iOS nécessite iOS 15.5 ou plus récent), Visual Studio avec la charge de travail C++ sous Windows, Android Studio et le NDK pour Android. Sous Windows, activez le **mode développeur** (`start ms-settings:developers`) : les plugins Flutter ont besoin de liens symboliques.

```bash
git clone https://github.com/X-Delta-Core/xdc-vigil.server.git && cd xdc-vigil.server

# Shared core
cargo test --manifest-path core/Cargo.toml                          # with the HTTPS transport
cargo test --manifest-path core/Cargo.toml --no-default-features    # pure logic, mock transport

# Cross-check vectors (reference implementation in Python)
pip install cryptography
python tools/gen_vectors.py --check
python tools/gen_update_vector.py --check                           # update signature, same as scripts/release.py
python tools/gen_account_vectors.py --check                         # Vigil account (spécification uniquement ; ni les tests du cœur ni la CI ne les utilisent depuis la 0.2.0)

# Signatures
python scripts/sign.py            # adds the XDC-SIG line to new files
python scripts/sign.py --check    # only verifies, as the CI does
```

L'app Flutter se trouve dans `app/` et accède au cœur par `flutter_rust_bridge` (la crate du pont est `app/rust`, épinglée sur la même version du pont que le générateur de code). Les bindings générés ne sont pas commités ; le hook de compilation Rust (`app/rust_builder`, Cargokit) l'est. Sur un clone neuf :

1. Depuis la racine du dépôt, lancez `scripts/codegen.ps1` (Windows) ou `sh scripts/codegen.sh` (macOS, Linux) pour générer les bindings.
2. Depuis `app/` : `flutter run -d macos`, `-d windows` ou un appareil Android.

Après avoir modifié l'API Rust dans `app/rust/src/api/`, relancez le script de génération de code. L'app n'a plus de compte Vigil depuis la 0.2.0 ; `--dart-define=VIGIL_DEMO=true` la démarre avec des données de démonstration (faux serveurs `demo-*.example`, sans réseau). Plus de détails, y compris sur la façon dont les versions sont compilées et signées, se trouvent dans `app/README.md`.

### Versions (auteur uniquement)

Une version est publiée en poussant un tag `vX.Y.Z` égal à `version:` dans `app/pubspec.yaml` et à `appVersion` dans `app/lib/version.dart`. Le workflow `Release` compile les fichiers pour Windows, macOS et Android, signe le manifeste de mise à jour avec la clé de publication (`python scripts/release.py sign`), vérifie la signature avec la clé intégrée à l'app et publie la GitHub Release. Il s'arrête si aucune clé de publication n'est épinglée dans `core/src/update.rs`. Par ailleurs, chaque push sur `main` qui touche `app/`, `core/` ou les workflows publie une version prototype automatique (`v<version>-proto.<run>`), signée avec la clé de publication lorsque le secret existe ; seules les cinq plus récentes sont conservées. Voir [SECURITY.md](SECURITY.md#release-key) pour la clé.

| Dossier | Contenu |
|---|---|
| `core/` | `vigil-core`, le cœur de sécurité en Rust : lecture du code QR, appairage, clés, requêtes signées, le client Keel, vérification des mises à jour, tests et vecteurs |
| `app/` | L'app Flutter (Dart), sa crate de pont Rust (`app/rust`), le hook de compilation Cargokit (`app/rust_builder`) et les photos des machines (`app/assets/servers`) |
| `native/` | Le code de plateforme que Flutter ne couvre pas : la fenêtre de l'encoche et l'icône de la zone de notification Windows, compilées dans le lanceur Windows (voir `native/README.md`). Sous macOS, la fenêtre de l'encoche est `app/macos/Runner/MainFlutterWindow.swift` ; la surface de bureau elle-même est en Flutter, dans `app/lib/desktop/` |
| `tools/` | L'implémentation de référence en Python et les générateurs de vecteurs |
| `scripts/` | `sign.py`, `release.py` (clé de publication et manifeste de mise à jour) et les scripts de génération de code |
| `docs/` | PRD, architecture, design system, traductions et les visuels du README |
| `.github/` | Les vérifications automatiques et le workflow de publication (`workflows/`) |

### Visuels de la documentation

Les images du README sont générées, pas dessinées à la main :

| Outil | Ce qu'il fait |
|---|---|
| `python docs/assets/tools/build_docs_assets.py` | Écrit les cartes SVG animées (en-tête, boutons, sélecteur de langue, titres de section, écrans de concept, diagrammes d'appairage et d'architecture, planches du design system, pied de page) dans `docs/assets/v1/`, dans chaque langue de la documentation, et valide chacune comme XML. Les textes en anglais et en portugais européen sont dans le script ; les autres langues sont dans `docs/assets/tools/i18n/` |

Quand les visuels changent, augmentez `VERSION` dans le générateur (`v1` → `v2`) et mettez à jour les chemins dans les fichiers `.md`, afin qu'aucun navigateur ni le cache d'images de GitHub n'affiche l'ancienne version.

L'auteur n'est pas tenu d'accepter une contribution.

<img src="../assets/v1/footer-fr.svg" width="100%" alt="XDC Vigil, par X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
