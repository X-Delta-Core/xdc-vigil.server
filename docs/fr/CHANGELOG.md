<p align="right">
<a href="../../CHANGELOG.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/CHANGELOG.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/CHANGELOG.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/CHANGELOG.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<img src="../assets/v1/lang-fr-on.svg" height="30" alt="Français (cette page)"/>
<a href="../de/CHANGELOG.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-changelog-fr.svg" width="100%" alt="XDC Vigil · Changelog — ce qui a changé, version par version. La plus récente d'abord."/>

# Changelog

Vigil est en phase **0.x** (avant la 1.0) et en développement : rien n'a encore été publié. Les numéros suivent [SemVer](https://semver.org/) : `0.MINOR.PATCH`. MINOR augmente pour les nouvelles fonctionnalités ou les changements qui méritent votre attention, PATCH pour les corrections. La plus récente vient en premier.

Le protocole d'appairage a sa propre version (`v` dans le code QR), partagée avec [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Une modification du protocole est faite dans les deux dépôts en même temps et notée ici.

## 0.1.0 · non publiée

**Les fondations : un cœur de sécurité partagé, le protocole d'appairage v1 et la documentation**
- **`vigil-core` (Rust).** Un seul cœur pour toutes les plateformes, avec tout ce qui décide si Vigil fait confiance à un serveur : la lecture du code QR de Keel, la transcription d'appairage et le code à 6 chiffres, la vérification de la signature d'identité de Keel, les clés Ed25519 de l'appareil, les requêtes signées et un client typé pour l'API des appareils de Keel (résumé, alertes, lien du tableau de bord, tunnel, délégation, désappairage). HTTPS (HTTP simple uniquement pour un panneau sur un réseau privé, avec un avertissement dans l'app), aucune redirection, taille des réponses plafonnée. Toute vérification qui échoue est une erreur ; il n'existe aucun chemin « continuer quand même ».
- **Protocole d'appairage v1**, tel que fixé dans `docs/vigil-pairing.md` de XDC Keel : code QR lu par le téléphone uniquement, mot de passe et 2FA dans Keel, approbation humaine avec un code à 6 chiffres, puis requêtes signées et à usage unique.
- **Vecteurs de vérification croisée.** `core/tests/vectors/vigil-v1.json`, produit par une implémentation de référence indépendante, pour que Keel et Vigil puissent prouver qu'ils calculent la même transcription, le même code et les mêmes signatures.
- **Transfert par délégation à l'ordinateur.** Le téléphone appairé transmet un serveur à l'ordinateur sur le réseau local, scellé avec un secret affiché uniquement sur l'écran de l'ordinateur. Keel signe chaque délégation et l'ordinateur vérifie cette signature (section 6.1 du contrat d'appairage).
- **Pont Flutter.** La crate `flutter_rust_bridge` qui expose le cœur à l'app Flutter.
- **App Flutter, premiers écrans.** Appairage en scannant le code QR de Keel, la vérification du code à 6 chiffres, la liste des serveurs avec anneaux, la page du serveur (ouvrir Keel, tunnel, alertes, désappairer) et les deux écrans de transfert vers l'ordinateur. Graine de l'appareil scellée par le coffre de clés de la plateforme ; sous Android, écrans masqués aux captures d'écran. Thème sombre uniquement.
- **Compte Vigil (facultatif).** Connexion avec Google ou le compte X Delta Core (e-mail, mot de passe et code de validation en deux étapes). La liste des serveurs se synchronise entre les appareils de l'utilisateur, chiffrée sur les appareils pour que le serveur du compte ne puisse pas la lire. Un nouvel appareil ne rejoint le compte qu'après que l'utilisateur a comparé le même code à 6 chiffres sur les deux écrans et l'a approuvé sur un appareil de confiance. Un téléphone administrateur sur un serveur le transmet aux ordinateurs du compte par la boîte aux lettres du compte, sans réseau partagé ; les serveurs sur lesquels il n'est qu'opérateur apparaissent sur l'ordinateur comme « abrir no telemóvel para autorizar ». Le compte ne donne jamais accès à un serveur. Voir [account.md](account.md).
- **« Adicionar com código » sur l'ordinateur.** Un ordinateur sans téléphone appaire un serveur en collant un code créé dans Keel pour un ordinateur (valable 5 minutes, à usage unique), puis l'administrateur approuve le code à 6 chiffres dans Keel (section 1.1 du contrat d'appairage). Un tel ordinateur ne peut pas autoriser d'autres appareils.
- **Installeurs.** `Vigil-Setup-x64.exe` (par utilisateur, sans droits d'administrateur, entrée dans le menu Démarrer, icône facultative sur le bureau, désinstalleur), `Vigil-macOS.dmg` et `vigil-android.apk`, avec des liens de téléchargement stables et une section Télécharger dans le README.
- **Photos des machines.** Chaque serveur est affiché avec une photo de son type (15 types, issues d'Unsplash), selon le `server.hardware.kind` que Keel transmet. Les images de machines dessinées et le sélecteur manuel ont disparu.
- **Mises à jour signées.** Au démarrage, l'app consulte les GitHub Releases et n'installe qu'une version plus récente que la sienne, listée dans un manifeste signé avec la clé de publication intégrée à l'app, avec la taille et le SHA-256 de chaque fichier vérifiés. Sous Windows et Linux, l'app se remplace elle-même et revient à la version précédente si la nouvelle ne démarre pas dans les 60 s ; sous Android, elle confie l'APK vérifié à l'installateur du système ; sur iOS et pour les builds macOS en sandbox, elle renvoie vers le store ou la page de la version. Les mises à jour restent désactivées tant qu'aucune clé de publication n'est épinglée.
- **Workflow de publication.** Un tag `vX.Y.Z` compile les fichiers pour Windows, macOS et Android, signe le manifeste de mise à jour et publie la GitHub Release. La CI compile aussi l'app pour Windows, Android, iOS et macOS à chaque modification.
- **iOS 15.5 ou plus récent**, exigé par le lecteur de code QR.
- **Accessibilité.** Les boutons désactivés utilisent `text-2` (6.59:1) au lieu d'un texte à 38 %, et les boutons destructifs des boîtes de dialogue utilisent la couleur critique.
- **Coques natives, pas encore reliées.** La bande de l'encoche macOS (`NSPanel`) et l'icône de la zone de notification Windows, dans `native/`.
- **Documentation.** README, [exigences produit](prd.md), [architecture](architecture.md), [design system](design-system.md), guide de contribution, politique de sécurité, licence, CLA et traductions, avec les visuels générés par `docs/assets/tools/build_docs_assets.py`.

<img src="../assets/v1/footer-fr.svg" width="100%" alt="XDC Vigil, par X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
