<p align="right">
<a href="../../README.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/README.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/README.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/README.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<img src="../assets/v1/lang-fr-on.svg" height="30" alt="Français (cette page)"/>
<a href="../de/README.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-translation-en.svg" width="100%" alt="XDC Vigil — des serveurs toujours en vue. Notch sur l'ordinateur et app sur le téléphone pour XDC Keel. En développement."/>

# XDC Vigil

**L'app compagnon de [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) : vos serveurs toujours en vue, sur l'ordinateur et sur le téléphone.** Sur macOS et Windows, elle vit dans l'encoche de la caméra (ou dans une petite capsule noire en haut de l'écran), avec un symbole par serveur. Sur le téléphone (Android d'abord, iOS ensuite), elle montre la flotte, les alertes, les tunnels et les actions rapides.

> **État : en développement (0.1.0, non publiée).** Aucune version n'est encore disponible au téléchargement. Les images sont des illustrations de concept avec des données de démonstration, pas des captures d'une app terminée.

> Ceci est un résumé. La documentation complète, qui fait référence, est en [anglais](../../README.md).

<img src="../assets/v1/screen-ring-en.svg" width="100%" alt="Le tiroir de la flotte : chaque machine est dessinée comme trois anneaux (disque, mémoire, CPU) autour de sa propre image (illustration de concept avec données de démonstration)."/>

## Ce qu'elle fait

- **Encoche :** un symbole par machine. Gris quand tout va bien, ambre pour un avertissement, corail pour un problème critique. Survolez pour lire l'état de chacune ; cliquez pour ouvrir le tiroir de la flotte.
- **Anneaux par serveur :** disque, mémoire et CPU autour de l'image de la machine ; celle qui demande de l'attention apparaît plus grande, au centre.
- **Page de la machine, analyse de la flotte et app mobile**, avec des actions confirmées sur l'appareil, puis exécutées et journalisées par Keel.

## Appairage par code QR

Un serveur ne peut être ajouté **qu'en scannant, avec le téléphone, le code QR affiché par le XDC Keel de ce serveur**. Il n'existe aucun champ pour saisir une adresse, un jeton ou un mot de passe.

1. Dans Keel, sous **Paramètres → Vigil**, un administrateur saisit à nouveau son mot de passe et son code 2FA, et choisit le rôle (opérateur ou administrateur). Le code QR est valable **120 secondes** et à **usage unique**.
2. Le téléphone lit le code, épingle la clé publique de Keel et envoie sa propre clé Ed25519 (la clé privée ne quitte jamais l'appareil).
3. Le téléphone vérifie la signature de Keel et affiche un code à 6 chiffres.
4. L'administrateur compare le code sur les deux écrans et clique sur **Approuver** dans Keel.
5. L'ordinateur reçoit ses serveurs par **délégation** : il affiche son propre code QR, que le téléphone appairé scanne pour l'enregistrer auprès de Keel.

Le protocole exact se trouve dans [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (en anglais).

## Sécurité

- Vigil n'ouvre aucun nouveau port sur le serveur.
- Clés privées protégées par le coffre de clés de chaque plateforme ; Keel ne conserve que des clés publiques.
- Chaque requête est signée, de courte validité et porte un nonce à usage unique : aucun jeton à voler.
- Rien ne change sans confirmation sur l'appareil et une trace dans le journal d'audit de Keel. Un appareil perdu se révoque dans Keel, immédiatement.

Vulnérabilités : n'ouvrez pas d'issue publique, voir [SECURITY.md](../../SECURITY.md).

## Plateformes

| Plateforme | État |
|---|---|
| macOS (encoche) · Windows (capsule et zone de notification) · Android | En développement |
| iOS | Plus tard |
| Agent Vigil (Mac ou PC sans Keel) · relais et notifications push | Prévu |

## Documents (en anglais)

[Exigences produit](../prd.md) · [Architecture](../architecture.md) · [Design system](../design-system.md) · [Changelog](../../CHANGELOG.md) · [Contribuer](CONTRIBUTING.md)

## Licence

Code public, libre de lecture et d'utilisation gratuite, y compris en entreprise, sous la [XDC Source-Available License 1.0](../../LICENSE). Ce n'est pas de l'open source : il ne peut être ni modifié, ni revendu, ni redistribué, ni proposé comme service.

<img src="../assets/v1/footer-en.svg" width="100%" alt="XDC Vigil, par X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
