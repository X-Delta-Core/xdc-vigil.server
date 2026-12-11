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

Vigil est en phase **0.x** (avant la 1.0) et en développement. Chaque modification de `main` publie automatiquement une version prototype non signée (`v<version>-proto.<run>`) ; les tags `v0.1.5` et `v0.2.0` existent dans le dépôt. Les numéros suivent [SemVer](https://semver.org/) : `0.MINOR.PATCH`. MINOR augmente pour les nouvelles fonctionnalités ou les changements qui méritent votre attention, PATCH pour les corrections. La plus récente vient en premier.

Le protocole d'appairage a sa propre version (`v` dans le code QR), partagée avec [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Une modification du protocole est faite dans les deux dépôts en même temps et notée ici.

## 0.2.0 · taguée `v0.2.0` le 10 décembre 2026

- Vérifier la connexion privée séparément de la télémétrie et masquer les données du serveur lorsque la vérification échoue.
- Afficher le dernier déploiement et l'état de redémarrage des projets signalés par Keel 0.9.2.
- Ajouter les mises à jour automatiques facultatives de l'app, le retour de l'installateur de paquets d'Android et la récupération sous Windows lorsque la nouvelle version ne démarre pas.

## 0.1.5 et les prototypes entre 0.1.0 et 0.2.0 (tags `v0.1.0-proto.2` à `v0.1.9-proto.9`, `v0.1.5`)

Résumé à partir de l'historique du dépôt ; aucune entrée séparée n'avait été tenue à l'époque.
- **Plus de compte en ligne.** Le compte Vigil décrit sous 0.1.0 ci-dessous a été retiré de l'app et du cœur Rust le 9 décembre 2026. Téléphones et ordinateurs sont désormais reliés directement par Tailscale, sans rien stocker sur les serveurs de X Delta Core : l'ordinateur affiche une fois un code QR, le téléphone le scanne, et les serveurs où le téléphone est administrateur suivent vers l'ordinateur (voir le [README](README.md#account)). Le module de compte côté serveur et sa spécification ([account.md](account.md)) subsistent, inutilisés par l'app.
- **Keel s'ouvre uniquement par le tunnel.** « Abrir Keel » exige que le tunnel propre au serveur soit ouvert, ce qu'un appareil administrateur fait pour 15 minutes.
- **Refonte.** Identité dorée partagée avec Keel, une barre d'onglets flottante en verre, la recherche, une phrase de synthèse de la flotte, une vue Diagnostic (processus, historique du CPU, de la mémoire et du disque, sites, un résumé copiable) sur le téléphone et sur l'ordinateur, et le tableau d'analyse de la flotte sur l'ordinateur.
- **Verrouillage de l'app sur les téléphones.** Un code PIN (la longueur minimale vient de Keel) avec biométrie facultative ; l'app se verrouille lorsqu'elle passe en arrière-plan.
- **Redémarrer un projet** depuis la page du serveur, mis en file d'attente dans Keel après une confirmation.
- **Images des machines** remplacées par 15 illustrations générées sur fond transparent.
- **Publications.** Des versions prototypes sont publiées automatiquement depuis `main` ; la clé de publication est épinglée, si bien que les mises à jour signées fonctionnent dans l'app.

## 0.1.0 · premières fondations (partie compte remplacée, voir ci-dessus)

**Les fondations : un cœur de sécurité partagé, le protocole d'appairage v1 et la documentation**
- **`vigil-core` (Rust).** Un seul cœur pour toutes les plateformes, avec tout ce qui décide si Vigil fait confiance à un serveur : la lecture du code QR de Keel, la transcription d'appairage et le code à 6 chiffres, la vérification de la signature d'identité de Keel, les clés Ed25519 de l'appareil, les requêtes signées et un client typé pour l'API des appareils de Keel (résumé, alertes, lien du tableau de bord, tunnel, délégation, désappairage). HTTPS (HTTP simple uniquement pour un panneau sur un réseau privé, avec un avertissement dans l'app), aucune redirection, taille des réponses plafonnée. Toute vérification qui échoue est une erreur ; il n'existe aucun chemin « continuer quand même ».
- **Protocole d'appairage v1**, tel que fixé dans `docs/vigil-pairing.md` de XDC Keel : code QR lu par le téléphone uniquement, mot de passe et 2FA dans Keel, approbation humaine avec un code à 6 chiffres, puis requêtes signées et à usage unique.
- **Vecteurs de vérification croisée.** `core/tests/vectors/vigil-v1.json`, produit par une implémentation de référence indépendante, pour que Keel et Vigil puissent prouver qu'ils calculent la même transcription, le même code et les mêmes signatures.
- **Transfert par délégation à l'ordinateur.** Le téléphone appairé transmet un serveur à l'ordinateur sur le réseau local, scellé avec un secret affiché uniquement sur l'écran de l'ordinateur. Keel signe chaque délégation et l'ordinateur vérifie cette signature (section 6.1 du contrat d'appairage).
- **Pont Flutter.** La crate `flutter_rust_bridge` qui expose le cœur à l'app Flutter.
- **App Flutter, premiers écrans.** Appairage en scannant le code QR de Keel, la vérification du code à 6 chiffres, la liste des serveurs avec anneaux, la page du serveur (ouvrir Keel, tunnel, alertes, désappairer) et les deux écrans de transfert vers l'ordinateur. Graine de l'appareil scellée par le coffre de clés de la plateforme ; sous Android, écrans masqués aux captures d'écran. Thème sombre uniquement.
- **Réseau privé uniquement.** Vigil n'atteint Keel que par un réseau privé partagé par le serveur, le téléphone et l'ordinateur : Tailscale (recommandé), NetBird, ZeroTier, le réseau local ou un autre VPN. Keel refuse les requêtes Vigil venant de l'internet public (section 1.2 du contrat d'appairage). L'app affiche une liste de vérification avant l'appairage et, lorsqu'un appareil est hors du réseau, « Fora da rede privada » avec un bouton pour ouvrir ou télécharger Tailscale.
- **Nouvel emblème.** Un œil dont la pupille est une pile de serveurs à deux unités, dans `docs/assets/brand/` (emblème et logo, sombre et clair). `tools/app_icons.py` produit à partir de lui toutes les icônes de l'app (Windows, macOS, iOS, Android, le DMG et l'en-tête dans l'app), et les cartes de la documentation le portent.
- **Compte Vigil (facultatif), retiré de l'app ensuite, en 0.1.5.** Connexion avec Google ou le compte X Delta Core (e-mail, mot de passe et code de validation en deux étapes). La liste des serveurs se synchronise entre les appareils de l'utilisateur, chiffrée sur les appareils pour que le serveur du compte ne puisse pas la lire. Un nouvel appareil ne rejoint le compte qu'après que l'utilisateur a comparé le même code à 6 chiffres sur les deux écrans et l'a approuvé sur un appareil de confiance. Un téléphone administrateur sur un serveur le transmet aux ordinateurs du compte par la boîte aux lettres du compte, sans réseau partagé ; les serveurs sur lesquels il n'est qu'opérateur apparaissent sur l'ordinateur comme « abrir no telemóvel para autorizar ». Le compte ne donne jamais accès à un serveur. Voir [account.md](account.md).
- **« Adicionar com código » sur l'ordinateur.** Un ordinateur sans téléphone appaire un serveur en collant un code créé dans Keel pour un ordinateur (valable 5 minutes, à usage unique), puis l'administrateur approuve le code à 6 chiffres dans Keel (section 1.1 du contrat d'appairage). Un tel ordinateur ne peut pas autoriser d'autres appareils.
- **Installeurs.** `Vigil-Setup-x64.exe` (par utilisateur, sans droits d'administrateur, entrée dans le menu Démarrer, icône facultative sur le bureau, désinstalleur), `Vigil-macOS.dmg` et `vigil-android.apk`, avec des liens de téléchargement stables et une section Télécharger dans le README.
- **Photos des machines.** Chaque serveur est affiché avec une photo de son type (15 types, issues d'Unsplash, désormais détourées sur un fond transparent), selon le `server.hardware.kind` que Keel transmet. Les images de machines dessinées et le sélecteur manuel ont disparu.
- **Mises à jour signées.** Au démarrage, l'app consulte les GitHub Releases et n'installe qu'une version plus récente que la sienne, listée dans un manifeste signé avec la clé de publication intégrée à l'app, avec la taille et le SHA-256 de chaque fichier vérifiés. Sous Windows et Linux, l'app se remplace elle-même et revient à la version précédente si la nouvelle ne démarre pas dans les 60 s ; sous Android, elle confie l'APK vérifié à l'installateur du système ; sur iOS et pour les builds macOS en sandbox, elle renvoie vers le store ou la page de la version. Une clé de publication est épinglée depuis le 8 décembre 2026.
- **Workflow de publication.** Un tag `vX.Y.Z` compile les fichiers pour Windows, macOS et Android, signe le manifeste de mise à jour et publie la GitHub Release. La CI compile aussi l'app pour Windows, Android, iOS et macOS à chaque modification.
- **iOS 15.5 ou plus récent**, exigé par le lecteur de code QR.
- **Accessibilité.** Les boutons désactivés utilisent `text-2` (6.59:1) au lieu d'un texte à 38 %, et les boutons destructifs des boîtes de dialogue utilisent la couleur critique.
- **L'app de bureau est une bande d'encoche, pas une fenêtre.** Une bande toujours au premier plan, en haut au centre de l'écran (sur l'encoche de la caméra sous macOS, une capsule sous Windows et sur les Mac sans encoche), affiche un glyphe par serveur et par site et un anneau de la flotte. Le survol affiche une légende ; un clic, Ctrl+Alt+V (⌃⌥V sous macOS) ou l'icône de la zone de notification / de la barre des menus ouvre le tiroir avec les anneaux de la flotte, Completo / Leve, Análise, Definições, la page du serveur, l'appairage et le compte. Le menu de la zone de notification / de la barre des menus contient Abrir a frota, Adicionar servidor (código), Conta Vigil, Definições et Sair. « Iniciar com o sistema » est en option. Windows est compilé et fonctionne ; macOS est écrit et pas encore compilé sur un Mac.
- **Photos des machines transparentes.** Les photos des serveurs sont désormais des PNG détourés sur un fond transparent (`app/assets/servers/<kind>.png`, produits par `tools/server_photos.py`).
- **Documentation.** README, [exigences produit](prd.md), [architecture](architecture.md), [design system](design-system.md), guide de contribution, politique de sécurité, licence, CLA et traductions, avec les visuels générés par `docs/assets/tools/build_docs_assets.py`.

<img src="../assets/v1/footer-fr.svg" width="100%" alt="XDC Vigil, par X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
