<p align="right">
<a href="../architecture.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/architecture.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/architecture.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/architecture.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<img src="../assets/v1/lang-fr-on.svg" height="30" alt="Français (cette page)"/>
<a href="../de/architecture.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-architecture-fr.svg" width="100%" alt="XDC Vigil · Architecture — comment c'est construit. Interface Flutter, cœur Rust partagé, coques natives et menaces."/>

# Vigil · Architecture

Ce document décrit comment Vigil est construit et pourquoi. Ce que Vigil doit faire se trouve dans les [exigences produit](prd.md) ; le langage visuel est dans le [design system](design-system.md). Le contrat d'échange avec [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) est [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (protocole v1, en anglais) et fait référence : là où ce document et le contrat diffèrent, le contrat l'emporte.

## Vue d'ensemble

<img src="../assets/v1/arch-overview-fr.svg" width="100%" alt="Architecture de Vigil : sur chaque appareil, des coques natives hébergent une interface Flutter qui appelle un cœur Rust partagé (cryptographie, appairage, requêtes signées, transfert) via flutter_rust_bridge, avec les clés scellées par le coffre de clés de la plateforme ; sur le serveur, le module Vigil de XDC Keel répond aux requêtes signées."/>

Trois couches sur chaque appareil :

1. **Une interface Flutter (Dart)** dessine chaque écran une seule fois pour toutes les plateformes. Aujourd'hui (0.2.0), elle comprend, sur le téléphone, trois onglets (Frota, Alertas, Definições) avec la liste des serveurs, les anneaux et les photos des machines, la page du serveur, le lecteur de code QR et l'assistant d'appairage, **Computadores** (le lien avec les ordinateurs de l'utilisateur), le verrouillage de l'app et la bannière de mise à jour. Le bureau a l'écran **Adicionar com código** et la page **Ligar telemóvel**, et dessine la bande de l'encoche, la légende au survol et le tiroir de la flotte, avec la page du serveur, Análise, Definições et l'appairage à l'intérieur. Il n'y a pas de compte en ligne dans l'app.
2. **Un cœur Rust partagé, `vigil-core`,** contient tout ce qui décide si Vigil fait confiance à un serveur ou à une mise à jour : la lecture du code QR, la transcription et le code d'appairage, la vérification de la signature de Keel, les clés de l'appareil, les requêtes signées, le transfert du téléphone vers l'ordinateur et les messages de liaison, la vérification des mises à jour et le client HTTP. L'interface l'appelle via **flutter_rust_bridge**. L'interface ne prend jamais de décision de confiance.
3. **De fines coques natives** font ce que Flutter ne peut pas faire : faire que la seule fenêtre de bureau de l'app se comporte comme la bande de l'encoche (sans bordure, toujours au premier plan, laissant passer les clics en dehors de ce qui est dessiné), les icônes de la zone de notification et de la barre des menus, le raccourci global et le démarrage avec le système. Sous Windows, ce sont `native/windows/`, relié au lanceur ; sous macOS, `app/macos/Runner/MainFlutterWindow.swift`. Le coffre de clés est atteint via le plugin `flutter_secure_storage` ; l'invite biométrique du verrouillage de l'app sur téléphone passe par le plugin `local_auth` (confirmer chaque action par biométrie est prévu).

Sur le serveur, le **module Vigil de XDC Keel** répond à l'appairage et à l'API des appareils sous `/api/vigil/`, tient la liste des appareils et de leurs rôles, vérifie chaque signature et écrit le journal d'audit. Dans le protocole v1, l'appareil parle directement à l'URL du panneau, **uniquement par un réseau privé** (voir Réseau privé) ; il n'y a pas encore de relais ni de push.

## Organisation du dépôt

| Chemin | Ce que c'est |
|---|---|
| `core/` | `vigil-core` (Rust, `#![forbid(unsafe_code)]`). Modules : `qr` (lecture stricte de `vigil://pair`), `pairing` (transcription, code à 6 chiffres, demande et statut), `keys` (clés Ed25519 de l'appareil et de Keel), `signing` (message de requête signée), `nonce` (nonces à usage unique), `time` (horloge et décalage), `client` (client Keel sur un trait `Transport`), `handoff` (transfert du téléphone vers l'ordinateur et messages de liaison), `update` (manifeste de mise à jour signé), `model` (types de l'API, y compris `server.hardware`), `b64`, `error` |
| `core/tests/` | `vectors.rs`, qui vérifie le cœur avec `vectors/vigil-v1.json` et `update-v1.json`, les vecteurs de vérification croisée partagés avec Keel. `vectors/account-v1.json` est un reste du compte supprimé. Les tests unitaires se trouvent à côté du code dans `core/src` |
| `app/` | L'app Flutter (Dart) ; `app/lib/sync/device_link.dart` est le lien téléphone-ordinateur ; `app/lib/widgets/device_lock.dart` est le verrouillage de l'app (téléphones) ; `app/lib/update/` est le système de mise à jour ; `app/assets/servers/` contient les photos des machines et leurs crédits |
| `app/rust/` | `vigil_bridge`, la crate flutter_rust_bridge : de fines enveloppes, toutes les vérifications restent dans `vigil-core` |
| `app/rust_builder/` | Cargokit, généré par flutter_rust_bridge 2.11.1 : compile la crate Rust dans le build Flutter de chaque plateforme |
| `app/lib/desktop/` | La surface de bureau en Flutter : la bande, la légende au survol, le tiroir de la flotte, la page du serveur et les feuilles |
| `native/` | Windows : la fenêtre de l'encoche et l'icône de la zone de notification (`native/windows/`, compilé dans `app/windows/runner`). `native/macos/NotchPanel.swift` est un prototype antérieur conservé pour référence ; la fenêtre macOS est `app/macos/Runner/MainFlutterWindow.swift` |
| `tools/` | `vigil_ref.py`, une implémentation de référence indépendante du protocole en Python ; `gen_vectors.py` et `gen_update_vector.py`, qui produisent les vecteurs de vérification croisée (`gen_account_vectors.py` est un reste du compte supprimé) ; `server_photos.py`, qui prépare les photos des machines ; `app_icons.py`, qui produit les icônes de l'app |
| `scripts/` | `sign.py` (signatures des fichiers), `release.py` (clé de publication, manifeste de mise à jour) et les scripts de génération de code |
| `.github/` | `workflows/` : cœur Rust, app Flutter (tests et builds de débogage pour Windows, Android, iOS et macOS), signatures des fichiers et vecteurs de vérification croisée, et le workflow de publication (un tag `vX.Y.Z` publie la version signée ; chaque push sur `main` qui touche `app/`, `core/` ou les workflows publie une version prototype automatique) |

### Pourquoi Flutter et un cœur Rust

- **Une seule interface** pour macOS, Windows, Android et iOS garde les quatre apps identiques en comportement et en apparence, ce qui compte pour un produit dont la promesse principale est « la même vue partout ».
- **Un seul cœur de sécurité.** La logique de confiance est écrite une fois, dans un langage sûr pour la mémoire sans `unsafe`, testée une fois, et vérifiée par croisement avec une implémentation indépendante. Quatre implémentations séparées du protocole d'appairage seraient quatre occasions de se tromper.
- **Natif là où ça compte.** La bande doit se placer exactement sur le logement de la caméra, au-dessus de la barre des menus, laisser passer les clics partout ailleurs et posséder un raccourci global. Le dessin est en Flutter ; le comportement de la fenêtre est en AppKit sous macOS et en Win32 sous Windows.

## Coques de bureau

Sur l'ordinateur, Vigil n'a **pas de fenêtre ordinaire**. La seule fenêtre de l'app est la bande de l'encoche en haut au centre de l'écran, toujours au premier plan : sur l'encoche de la caméra des Mac qui en ont une, une capsule flottante sous Windows et sur les Mac sans encoche. Flutter dessine la bande, la légende, le tiroir, la page du serveur et les feuilles (`app/lib/desktop/`) ; le code de plateforme fait que la fenêtre se comporte ainsi. L'appairage, le lien avec le téléphone, les paramètres et l'analyse s'ouvrent tous dans le tiroir. Il n'y a pas de build de bureau pour Linux (le système de mise à jour a un chemin de code pour Linux, mais aucun n'est proposé).

### Windows

- **Fenêtre** (`native/windows/vigil_notch_window.*`, créée par `app/windows/runner`) : une fenêtre d'outil `WS_POPUP` sans bordure, `WS_EX_TOPMOST`, sans bouton dans la barre des tâches, en haut au centre de l'écran principal. Flutter envoie les formes qu'il dessine sur `xdc.vigil/window` ; la région de la fenêtre est définie comme leur union, de sorte que seuls la capsule, la légende ou le tiroir sont visibles et cliquables et que tous les autres clics atteignent les apps en dessous. Les coins sont lissés grâce à la transparence DWM.
- **Raccourci :** `RegisterHotKey` pour Ctrl+Alt+V ; il ouvre le tiroir avec le curseur dans le champ de recherche.
- **Démarrage avec Windows :** en option depuis Definições, désactivé par défaut ; une valeur dans la clé `Run` de l'utilisateur (HKCU). L'installeur ne l'active jamais.
- **Icône de la zone de notification** (`native/windows/vigil_tray.*`) : un clic ouvre le tiroir ; le menu du clic droit contient Abrir a frota, Adicionar servidor (código), Ligar telemóvel, Definições et Sair do Vigil. L'infobulle est la phrase de la flotte ; quand une alerte critique commence, une notification générique (« Alerta num servidor ») sans nom de serveur ni détail.
- **État :** compilé, fonctionnel et testé sous Windows (la CI compile sur `windows-2022`). L'installeur est `Vigil-Setup-x64.exe`, l'installeur propre à Vigil, par utilisateur, sans droits d'administrateur.

### macOS

- **Fenêtre** (`app/macos/Runner/MainFlutterWindow.swift`) : la fenêtre Flutter elle-même, sans bordure et transparente, un niveau au-dessus de la barre d'état, sur chaque Space et dans les espaces plein écran, sans icône dans le Dock (`LSUIElement`). Elle mesure l'encoche matérielle (`NSScreen.auxiliaryTopLeftArea` / `auxiliaryTopRightArea` et la marge supérieure de la zone sûre), et Flutter dessine la bande autour ; sans encoche, il dessine la capsule. Les clics en dehors des formes dessinées passent au travers (`ignoresMouseEvents` suit le pointeur).
- **Raccourci :** ⌃⌥V via `RegisterEventHotKey` de Carbon.
- **Démarrage à l'ouverture de session :** « Abrir o Vigil ao iniciar sessão », en option, via `SMAppService` (macOS 13 ou plus récent).
- **Élément de la barre des menus :** la marque Vigil ; son menu contient les mêmes éléments que la zone de notification de Windows.
- **État :** écrit ; la CI le compile sur des runners macOS de GitHub (et le workflow de publication produit le DMG), mais il n'a jamais été lancé ni testé sur un vrai Mac. `native/macos/NotchPanel.swift` est le prototype autonome antérieur, plus utilisé.

### Android et iOS

L'app Flutter est l'app tout entière. Android est une app, avec des APK de débogage et de publication compilés ; un test sur un vrai téléphone Android reste à faire. iOS viendra plus tard : il se compile sans signature en CI, sans distribution pour l'instant, et doit être en version 15.5 ou plus récente (exigé par le lecteur de code QR). Sous Android, `FLAG_SECURE` est appliqué à toute la fenêtre de l'app, de sorte qu'aucun écran ne peut être capturé ni montré dans le sélecteur d'apps, et les sauvegardes sont désactivées. Le verrouillage de l'app sur téléphone (code PIN et biométrie facultative via `local_auth`, verrouillage quand l'app passe en arrière-plan) est implémenté dans `app/lib/widgets/device_lock.dart`. Prévu : la confirmation biométrique de chaque action et des widgets d'écran d'accueil en lecture seule.

## Appairage et délégation

```
 Keel (server)                                   Phone (vigil-core)
 ─────────────                                   ──────────────────
 admin: password + 2FA, role
 POST /api/vigil/pair/offer
 QR  vigil://pair?v=1&u&t&k    ───────────────►  parse QR strictly, pin k (Keel key)
                                                 generate Ed25519 device key
                               ◄───────────────  POST {u}/api/vigil/pair/claim
                                                 {v, token, device_key, name, platform, nonce}
 mark token used
 transcript = SHA-256("XDC-VIGIL-PAIR-v1" ‖ t ‖ k ‖ device_key ‖ nonce)
 sas = first 4 bytes mod 1 000 000
 {request, sas, keel_sig}      ───────────────►  recompute transcript and sas
                                                 verify keel_sig with k (strict), else abort
 admin compares sas, Approve                     show sas
                               ◄───────────────  POST pair/status (signed), every 2 s, up to 5 min
 {state: approved, device, server, role} ─────►  store binding: u, k, device id, role
```

Détails imposés par le cœur (également listés dans les notes d'interopérabilité partagées avec Keel) :

- Le base64url est sans remplissage dans les deux sens ; le remplissage et toute autre entrée non canonique sont rejetés.
- La transcription utilise les octets bruts décodés (16 + 32 + 32 + 16), avec l'étiquette ASCII et sans séparateur.
- Le `sas` de Keel doit être égal à celui recalculé (comparaison en temps constant) et `keel_sig` est vérifiée avec une vérification Ed25519 stricte ; les clés faibles sont rejetées.
- Le lecteur de code QR accepte chaque paramètre exactement une fois, rien d'inconnu, des longueurs exactes, et une URL de panneau sans identifiants, requête ni fragment. L'URL doit être en `https`, sauf sur un réseau privé : le `http` simple est accepté pour les adresses IP privées (RFC 1918, lien local, `100.64.0.0/10`, `fc00::/7`) et pour les noms en `.local`, `.lan`, `.internal` et `.home.arpa`, et l'app affiche un avertissement. Le loopback n'est accepté que dans les builds de débogage.
- Chaque requête ultérieure va vers `u` du code QR. Le `server.url` renvoyé à l'approbation n'est conservé que pour l'affichage.
- Le `role` approuvé doit être `operator` ou `admin` ; toute autre valeur est refusée.

**Délégation à l'ordinateur (le lien direct téléphone-ordinateur).** Il n'y a ni compte ni relais : l'ordinateur écoute en permanence sur le port TCP 47390 (les neuf ports suivants s'il est pris) tant que Vigil tourne, et affiche une fois `vigil://delegate?v=1&k=<desktop key>&n=<name>&p=<platform>&h=<liste d'hôtes:ports Tailscale>&s=<secret>` (`n` et `h` encodés en base64url ; les nouveaux codes annoncent des adresses Tailscale, les anciens gardent les adresses qu'ils annonçaient). Le téléphone le scanne une seule fois et le conserve dans le coffre de clés du système. Chaque fois qu'il détient un appairage administrateur qui manque à l'ordinateur et que l'ordinateur est joignable, il appelle `POST /api/vigil/v1/devices` sur ce serveur (rôle administrateur) et garde l'autorisation signée de Keel jusqu'à sa livraison. Il envoie ensuite un paquet scellé à l'ordinateur : ChaCha20-Poly1305 avec une clé dérivée par HKDF-SHA256 du secret `s` (info `XDC-VIGIL-HANDOFF-v1` suivie de la clé de l'ordinateur) et la clé de l'ordinateur comme données associées. Seul quelqu'un qui a vu l'écran de l'ordinateur connaît `s`, donc le réseau ne peut ni lire ni falsifier le paquet. Chaque serveur du paquet porte `keel_sig`, la signature Ed25519 de Keel sur `SHA256("XDC-VIGIL-DELEGATE-v1" || desktop key || "\n" || device id || "\n" || server id || "\n" || url)`. Le téléphone la vérifie avec sa propre clé épinglée avant l'envoi, et l'ordinateur la vérifie à nouveau à l'ouverture, de sorte que ni le réseau ni une app de téléphone altérée ne peuvent diriger l'ordinateur vers un autre serveur. L'ordinateur conserve les liens, puis fait sa première requête signée (`GET /api/vigil/v1/summary`) à chaque serveur ; une réponse confirme que Keel a accepté sa clé. Keel accepte au plus 5 ordinateurs par téléphone, et les appairages opérateur ne peuvent pas être partagés. C'est la section 6.1 du contrat d'appairage. La synchronisation s'exécute après chaque appairage, quand l'app revient au premier plan et toutes les 2 minutes tant qu'elle est ouverte. Chaque synchronisation porte aussi des *messages de liaison* scellés (`XDC-VIGIL-LINK-MSG-v1`, une clé et un sens distincts de ceux du paquet, 16 Kio au plus) : le téléphone liste les serveurs supprimés sur le téléphone, que l'ordinateur révoque dans Keel et oublie (uniquement ceux venus d'un téléphone), et l'ordinateur répond avec la liste qu'il détient, de sorte que le téléphone montre ce qui s'y trouve réellement (« Removido no computador »). Sous Windows, la page de liaison propose **Permitir na firewall** : une invite administrateur ajoute une règle entrante pour `vigil.exe`, TCP 47390-47399, sources privées et Tailscale uniquement. Le téléphone et l'ordinateur doivent se joindre sur le même réseau Tailscale.

**Ordinateur par code (« Adicionar com código », section 1.1 du contrat).** Pour un ordinateur sans téléphone, l'administrateur crée une offre pour ordinateur dans Keel : valable 300 secondes, à usage unique, sans image QR, uniquement le même texte `vigil://pair?v=1&u&t&k`. L'app de bureau (macOS, Windows, Linux) n'accepte que ce texte, le lit avec le même lecteur strict, épingle `k` et fait sa demande avec la plateforme `windows`, `macos` ou `linux` ; Keel refuse une plateforme de bureau sur une offre pour téléphone, et inversement. La transcription, `keel_sig`, le code à 6 chiffres et l'approbation sont les mêmes que pour un téléphone. L'app efface le code collé après la demande. Un ordinateur appairé ainsi ne peut pas déléguer (`POST /api/vigil/v1/devices` reste réservé aux téléphones).

## Compte Vigil

**État : absent de l'app.** Le compte facultatif a été retiré de l'app et du cœur Rust en 0.2.0 (le lien direct téléphone-ordinateur ci-dessus l'a remplacé) : rien dans la 0.2.0 ne se connecte, ne synchronise ni n'appelle le serveur du compte, et le cœur n'a plus les modules `account`, `vault` et `link`. Il reste le module côté serveur dans xdc-api et la spécification dans [account.md](account.md), conservés pour un éventuel retour. Le reste de cette section décrit ce design, pas l'app.

Le compte est décrit en entier dans [account.md](account.md). En bref :

- **Serveur :** le module `vigil` de xdc-api à `https://api.xdeltacore.com/api/vigil` (une build de débogage peut pointer ailleurs avec `--dart-define=VIGIL_ACCOUNT_URL=...` ; HTTP simple uniquement vers le loopback).
- **Connexion :** Google dans le navigateur du système avec PKCE et une redirection de loopback à usage unique, ou le compte X Delta Core (e-mail, mot de passe, code de validation en deux étapes s'il est activé). Aucun autre fournisseur.
- **Clés :** chaque appareil ajoute une clé de compte Ed25519 et une clé de boîte X25519, distinctes de sa clé Keel, pour que le serveur du compte ne puisse pas relier un appareil à ses serveurs Keel. Chaque requête du compte est signée (`XDC-VIGIL-ACCOUNT-v1`), sans jeton porteur.
- **Coffre-fort :** la liste des serveurs (identifiant, nom, URL, clé de Keel, type de machine, quels appareils du compte la détiennent et lesquels sont administrateurs) est chiffrée avec ChaCha20-Poly1305 sous une clé de coffre-fort que seuls les appareils détiennent, enveloppée pour chaque appareil de confiance et signée par l'appareil qui l'a enveloppée. L'app refuse une version ou une époque inférieure à la plus élevée qu'elle a vue. Les clés d'appareil Keel, les identifiants d'appareil et les rôles ne sont jamais dans le coffre-fort.
- **Ajout d'un appareil :** engagement puis révélation ; les deux écrans affichent un code à 6 chiffres ; l'utilisateur approuve sur un appareil de confiance.
- **Transmission automatique :** un téléphone, après chaque synchronisation (au moins toutes les minutes tant qu'il est ouvert), délègue chaque serveur sur lequel il est administrateur à chaque ordinateur du compte qui ne l'a pas encore, et scelle le paquet pour la clé de boîte de cet ordinateur via la boîte aux lettres du compte. L'ordinateur vérifie chaque `keel_sig` comme dans le contrat 6.1. Les serveurs sur lesquels le téléphone n'est qu'opérateur apparaissent sur l'ordinateur comme « abrir no telemóvel para autorizar ».


## Requêtes signées

<img src="../assets/v1/arch-request-fr.svg" width="100%" alt="Requête signée : le message XDC-VIGIL-REQ-v1, la méthode, le chemin, l'heure, le nonce et le SHA-256 du corps, signé avec la clé Ed25519 de l'appareil et envoyé dans quatre en-têtes X-Vigil."/>

Chaque appel sous `/api/vigil/v1/` (et `pair/status`) porte quatre en-têtes :

| En-tête | Valeur |
|---|---|
| `X-Vigil-Device` | Identifiant de l'appareil (pour `pair/status` : la clé publique de l'appareil, en base64url) |
| `X-Vigil-Time` | Secondes Unix, en décimal |
| `X-Vigil-Nonce` | 16 octets aléatoires, en base64url, jamais réutilisés |
| `X-Vigil-Signature` | Signature Ed25519, en base64url |

Le message signé est :

```
"XDC-VIGIL-REQ-v1\n" + METHOD + "\n" + PATH (with query) + "\n" + time + "\n" + nonce + "\n" + hex(SHA-256(body))
```

- `PATH` est le chemin réellement demandé, y compris tout préfixe de l'URL du panneau dans le code QR, plus `?query` le cas échéant. Un corps vide se hache comme le SHA-256 de zéro octet.
- Keel refuse une requête dont l'horloge diffère de plus de **60 s**, dont le nonce a été vu au cours des **10 dernières minutes**, venant d'un appareil révoqué, ou avec une signature invalide, et journalise l'échec.
- **Horloge.** Le cœur conserve un décalage appris à partir de l'en-tête `Date` du serveur, appliqué uniquement quand l'horloge locale est clairement fausse (plus de 20 s) et jamais de plus d'un jour. Un `Date` falsifié peut seulement faire échouer les propres requêtes de l'appareil ; il ne peut pas faire accepter quoi que ce soit à Keel.
- Les **nonces** viennent du générateur aléatoire du système, et une garde par processus refuse d'émettre deux fois le même nonce, de sorte qu'un générateur défaillant échoue en mode fermé au lieu de produire des requêtes rejouables.

### Réseau privé

Section 1.2 du contrat : Vigil et Keel ne communiquent que par un réseau privé que partagent le serveur, le téléphone et l'ordinateur. Tailscale est recommandé ; NetBird, ZeroTier, le réseau local ou un autre VPN (WireGuard, Headscale) fonctionnent aussi.

- **Keel** le configure dans **Paramètres → Vigil → Rede privada da aplicação**. Avec Tailscale, il installe Tailscale avec le script officiel, rejoint le tailnet avec une clé d'authentification (transmise par un fichier lisible uniquement par son propriétaire, jamais sur la ligne de commande) et active HTTPS à l'intérieur du tailnet (Tailscale Serve) ; l'installeur du serveur fait de même lorsqu'on lui fournit une clé.
- **L'adresse contenue dans le code** (`u`) est toujours l'adresse privée du serveur : `https://<host>.<tailnet>.ts.net` avec Tailscale Serve, sinon `http://<100.x>:8095` ou une IP privée. Keel refuse de créer une offre tant que le réseau privé n'est pas prêt, et refuse un `u` en dehors des plages privées.
- **Keel l'impose :** chaque route Vigil des appareils (`/api/vigil/pair/claim`, `/pair/status`, `/v1/*`, `/open/*`) répond `403` avec `"private_network_required": true` sauf si l'adresse du client se trouve dans `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, `100.64.0.0/10` ou `fc00::/7` pour le réseau choisi. Une requête correctement signée venant de l'internet public est quand même refusée.
- **L'app** classe chaque adresse de panneau (`core/src/qr.rs`, `network_kind`) : Tailscale (`*.ts.net`, `100.64.0.0/10`, `fd7a:115c:a1e0::/48`), un autre réseau privé, ou publique. Avant de scanner ou de coller un code, elle affiche une courte liste de vérification. Quand un serveur sur un réseau privé est injoignable, la liste des serveurs et la page du serveur affichent « Fora da rede privada » et proposent d'ouvrir Tailscale, ou sa page de téléchargement s'il n'est pas installé. L'app ne refuse pas d'elle-même une adresse `https` ; la règle du réseau privé est imposée par Keel.
- **Ouvrir Keel** (0.2.0, exige Keel 0.9.2 ou plus récent) n'ouvre le tableau de bord que par le tunnel propre au serveur, jamais sur l'adresse privée : le cœur lit d'abord `GET /v1/tunnel` et refuse avant de demander un lien ; un appareil administrateur ouvre le tunnel de 15 minutes (le `POST` répond `starting`, interrogé toutes les 2 s pendant 90 s au plus) puis ouvre le lien à usage unique dans le navigateur du système. Un appareil opérateur ne peut pas ouvrir de tunnels et en est informé. La connexion et la validation en deux étapes de Keel s'appliquent toujours.
- **Vérification.** Vigil vérifie la connexion privée séparément de la télémétrie et masque les données d'un serveur lorsque la vérification échoue.

### Transport

Par le réseau privé : HTTPS là où il est disponible (Tailscale Serve), HTTP simple uniquement pour les adresses de réseau privé décrites plus haut (loopback uniquement dans les builds de débogage). Les certificats sont validés par rustls avec son ensemble de racines WebPKI (Mozilla) intégré, et non le magasin du système d'exploitation. **Aucune redirection suivie**, réponses plafonnées à 1 MiB. Sans la fonctionnalité `net`, le cœur se compile en logique pure et les tests s'exécutent sur un transport simulé.

### API des appareils utilisée (v1)

| Appel | Rôle | Utilisé pour |
|---|---|---|
| `GET /api/vigil/v1/summary` | operator | Anneaux, symboles de l'encoche, page du serveur |
| `GET /api/vigil/v1/alerts` | operator | Liste des alertes et couleurs de l'encoche |
| `POST /api/vigil/v1/dashboard` | operator | **Ouvrir Keel** : lien de connexion à usage unique, 60 s |
| `GET /api/vigil/v1/tunnel` | operator | État et adresse du tunnel |
| `POST` / `DELETE /api/vigil/v1/tunnel` | admin | Tunnel d'accès temporaire à Keel, `{"minutes": 5..120}` (Vigil demande 15) |
| `POST /api/vigil/v1/devices` | admin | Délégation d'un ordinateur (le lien téléphone-ordinateur) |
| `DELETE /api/vigil/v1/devices/self` | tous | Désappairage |

<a name="keys-and-keystores"></a>
## Clés et coffres de clés

Chaque appareil a une clé d'identité Ed25519. Le protocole v1 exige Ed25519, et tous les coffres de clés matériels ne peuvent pas contenir directement une clé Ed25519 (la Secure Enclave ne signe qu'en P-256 ; Android Keystore ne prend en charge Ed25519 que sur les appareils récents). Donc :

- La **graine Ed25519 de 32 octets est générée par `vigil-core`** à partir du générateur aléatoire du système.
- Elle est **scellée par le coffre de clés de la plateforme** et conservée uniquement sous cette forme scellée (le `SecureStore` de l'app, au-dessus de `flutter_secure_storage`).
- Elle est lue juste avant un appel au cœur, y est utilisée pour signer, et **effacée (zeroized) dans le cœur au retour de l'appel**. Elle n'est jamais journalisée, envoyée ni écrite en clair.

| Plateforme | Aujourd'hui (0.2.0) | Cible avant la 1.0 |
|---|---|---|
| macOS, iOS | Élément du Keychain, *cet appareil uniquement* : jamais synchronisé avec iCloud, jamais restauré sur un autre appareil | Également protégé par un contrôle d'accès adossé à la Secure Enclave (biométrie ou code de l'appareil) |
| Android | Chiffrée avec une clé AES d'Android Keystore (préférences partagées chiffrées de `flutter_secure_storage` ; adossée au matériel quand l'appareil le permet) | Exige aussi l'authentification de l'utilisateur sur la clé du Keystore, et demande StrongBox quand il est disponible |
| Windows | DPAPI, liée à l'utilisateur connecté | Également derrière Windows Hello |

« La clé privée ne quitte jamais l'appareil » est strictement vrai : la graine n'existe en clair qu'en mémoire, brièvement, sur l'appareil. « Jamais exportée du matériel » est vrai pour la clé de scellement, pas pour la graine Ed25519 elle-même. La graine passe par la couche Dart sur son chemin du coffre de clés au cœur ; la garder uniquement dans du code natif et Rust est une étape de durcissement à réaliser avant la publication. Si le protocole v2 autorise des clés d'appareil P-256, la Secure Enclave et StrongBox pourront contenir directement la clé de signature.

La clé d'identité de Keel (Ed25519) est épinglée depuis le code QR et conservée à côté du lien avec le serveur.

## Données sur l'appareil

| Conservé aujourd'hui (chiffré au repos) | Jamais conservé |
|---|---|
| Liens avec les serveurs : URL du panneau, clé de Keel épinglée, identifiant de l'appareil, rôle, nom du serveur, le matériel de la machine tel que Keel le transmet (`kind`, fabricant, modèle, fournisseur) | Mots de passe et codes 2FA |
| Les ordinateurs reliés depuis un téléphone (leur clé, leurs adresses Tailscale et le secret), et sur un ordinateur les serveurs reçus d'un téléphone | Tout identifiant Google ou de compte (il n'y a pas de compte dans l'app) |
| La graine scellée de l'appareil et la clé publique de l'appareil | Cookies de session de Keel ou liens du tableau de bord après usage |
| | Contenu de fichiers, variables d'environnement, identifiants de bases de données |

Les photos des machines font partie de l'app (une par `kind`) ; aucune photo des machines de l'utilisateur n'est prise ni conservée. Prévu, et chiffré sur l'appareil de la même façon : les préférences, un cache des métriques récentes pour afficher quelque chose sans réseau, et l'historique de la flotte pour la fenêtre d'analyse. Rien n'est envoyé à X Delta Core : l'app n'a ni compte ni relais, et les données des serveurs ne circulent qu'entre les appareils de l'utilisateur et leurs serveurs. (Le design du compte dans [account.md](account.md) n'enverrait que les clés publiques, noms et plateformes des appareils, le coffre-fort chiffré et les messages chiffrés de la boîte aux lettres.)

## Modèle de menaces

**Actifs :** la clé de l'appareil (elle peut agir sur des serveurs), les liens avec les serveurs, les métriques et l'historique des accès, et surtout les serveurs eux-mêmes.

**Réseau :** Keel ne répond à Vigil que par le réseau privé, de sorte qu'un attaquant sur l'internet public ne peut pas du tout atteindre l'API des appareils, même avec une clé d'appareil volée.

**Ancres de confiance :** une personne connectée à Keel en tant qu'administrateur, le code affiché dans Keel (code QR ou texte collé), la clé d'identité de Keel, le coffre de clés de l'appareil, et la clé de publication de X Delta Core pour les mises à jour. Le serveur du compte Vigil n'est **pas** une ancre de confiance pour l'accès aux serveurs.

| Menace | Atténuation |
|---|---|
| Quelqu'un ajoute un serveur qu'il ne contrôle pas, ou ajoute un appareil au serveur de quelqu'un d'autre | Uniquement en scannant le code QR de Keel lui-même ; mot de passe et 2FA dans Keel ; approbation humaine après comparaison d'un code à 6 chiffres ; aucun chemin manuel |
| Un code QR photographié ou divulgué est utilisé plus tard | Usage unique, valable 120 s ; le jeton est marqué comme utilisé dès la première demande, quoi qu'il arrive ensuite ; une demande non approuvée expire au bout de 5 min |
| Homme du milieu pendant l'appairage (Wi-Fi malveillant, proxy qui intercepte TLS) | La clé de Keel est épinglée depuis le code QR avant tout trafic ; la réponse à la demande doit être signée par cette clé sur la transcription ; le code à 6 chiffres lie les deux écrans au même échange |
| Rejeu d'une requête capturée | Nonce à usage unique, fenêtre de temps de 60 s, signature sur la méthode, le chemin, l'heure, le nonce et le corps |
| Un jeton porteur volé | Il n'y en a pas : chaque requête est signée par une clé qui reste sur l'appareil |
| Appareil perdu ou volé | Clé scellée par le coffre de clés ; révocation dans Keel, effective immédiatement ; révoquer un téléphone révoque les ordinateurs qu'il a délégués. Sur les téléphones, l'app est derrière un code PIN et une biométrie facultative (verrouillage de l'app) ; l'ordinateur n'a pas de verrouillage de l'app |
| Une app ou un processus malveillant qui lit la clé | Graine scellée par le coffre de clés et présente en clair uniquement pendant un appel de signature ; cœur Rust sans `unsafe` ; effacement (zeroization) |
| Paquet de délégation lu ou falsifié sur le réseau local | AEAD avec une clé dérivée d'un secret affiché uniquement sur l'écran de l'ordinateur, liée à la clé de l'ordinateur |
| Un attaquant sur l'internet public (balayage, clé d'appareil volée ou requête rejouée) | Les routes Vigil de Keel ne répondent qu'aux plages d'adresses privées (`403 private_network_required` sinon) ; le panneau n'ouvre aucun port pour Vigil sur internet ; l'attaquant devrait d'abord rejoindre le tailnet ou le réseau de l'utilisateur |
| Un appareil sur le réseau privé qui n'est pas appairé | Il lui faut toujours un code de Keel, le mot de passe de Keel et la 2FA, et l'approbation de l'administrateur ; chaque requête reste signée |
| Un code d'ordinateur collé qui fuit (chat, e-mail, capture d'écran) | Usage unique, valable 5 minutes ; personne n'entre sans que l'administrateur approuve le code à 6 chiffres dans Keel ; l'app l'efface après la demande |
| Un serveur de compte compromis ou malveillant (design uniquement ; l'app n'a pas de compte en 0.2.0) | Ne voit que du texte chiffré et des clés publiques ; ne peut pas lire le coffre-fort, ajouter son propre appareil sans qu'une personne compare 6 chiffres sur deux écrans (engagement puis révélation), rejouer un ancien coffre-fort (version et époque vérifiées), ni donner à un appareil l'accès à un serveur. Il peut refuser le service ou supprimer le coffre-fort |
| Quelqu'un se connecte au compte Vigil de l'utilisateur (design uniquement) | Son appareil reste en attente et ne voit rien tant qu'un appareil de confiance ne l'a pas approuvé après comparaison du code à 6 chiffres ; même alors, il n'a aucun accès aux serveurs sans Keel |
| Quelqu'un sur le réseau privé envoie des données au port de liaison de l'ordinateur (47390) | Le paquet est scellé avec le secret affiché uniquement sur l'écran de l'ordinateur et chaque `keel_sig` est vérifiée à l'ouverture ; sans le secret, rien n'est accepté. Sous Windows, la règle du pare-feu ne couvre que les sources privées et Tailscale |
| Une app altérée ou recompilée | Fichiers source signés (`XDC-SIG`, vérifiés en CI) ; builds de publication Android signés avec une clé fixe unique. Le workflow de publication peut aussi signer les fichiers Windows (Authenticode) et signer et notarier l'app macOS (Developer ID) une fois ces certificats ajoutés ; aujourd'hui les installeurs ne sont pas signés (ni certificat ni compte Apple Developer), si bien que SmartScreen et Gatekeeper affichent un avertissement à la première installation |
| Une mise à jour malveillante ou rejouée (téléchargement, miroir ou réseau compromis) | Manifeste signé avec la clé de publication épinglée dans l'app, avec sa propre étiquette de domaine ; uniquement une version strictement plus récente ; téléchargements uniquement depuis les URL des GitHub Releases de ce dépôt ; taille et SHA-256 de chaque fichier vérifiés par rapport au manifeste signé, à nouveau juste avant l'installation ; l'installateur d'Android vérifie aussi la clé de signature de l'APK |
| Une action exécutée par erreur | Exécutée par Keel et enregistrée dans son journal d'audit ; seul un appareil administrateur peut ouvrir un tunnel. Prévu : confirmation biométrique de chaque action (2FA pour les actions critiques). Aujourd'hui, les actions demandent une simple boîte de dialogue de confirmation |

**Hors périmètre pour la v1, avec un plan :**
- *Authenticité des réponses au-delà de TLS.* La v1 ne signe que les requêtes ; les réponses (résumé, lien du tableau de bord, adresse du tunnel) reposent sur TLS et ses certificats racines, et un panneau en HTTP simple sur un réseau privé n'a même pas cela. Une autorité de certification compromise pourrait falsifier une réponse, mais pas agir en tant qu'appareil. Proposé pour la v2 : Keel signe les réponses avec sa clé d'identité.
- *Panneaux auto-signés.* Avec la seule confiance de la plateforme, un panneau avec un certificat auto-signé ne peut pas être joint. Option pour la v2 : un hash de la clé TLS dans le code QR.
- *Un appareil entièrement compromis.* Un logiciel malveillant disposant des privilèges de l'utilisateur au moment d'un appel de signature peut agir en tant que cet appareil jusqu'à sa révocation. L'authentification de l'utilisateur sur le coffre de clés et des sessions courtes limitent la fenêtre.

## Intégrité du code, mises à jour et versions

- **Signatures des fichiers.** Chaque fichier source porte dans son en-tête une ligne `XDC-SIG` qui identifie X Delta Core comme auteur, le même schéma qu'utilise XDC Keel. `python scripts/sign.py` l'ajoute ou la corrige ; `python scripts/sign.py --check` échoue si un fichier en est dépourvu, et s'exécute en CI sur chaque pull request. Une pull request avec un fichier non signé ne passe pas.
- **Vecteurs de vérification croisée.** La CI exécute les tests du cœur, `python tools/gen_vectors.py --check` et `python tools/gen_update_vector.py --check`, de sorte que les vecteurs commités correspondent toujours à l'implémentation de référence et à `scripts/release.py`, et Keel peut charger le même fichier dans ses propres tests. Le workflow Flutter exécute `flutter analyze`, les tests de l'app et des builds de débogage pour Windows, Android, iOS (non signé) et macOS.
- **Relecture.** Seul l'auteur fusionne dans `main` ; chaque pull request attend la relecture de l'auteur.
- **Versions publiées.** Pousser un tag `vX.Y.Z` (égal à la version dans `app/pubspec.yaml` et `app/lib/version.dart`) lance le workflow de publication : il compile les fichiers de première installation (`Vigil-Setup-x64.exe`, un installeur Inno Setup par utilisateur ; `Vigil-macOS.dmg` ; `vigil-android.apk`) et les archives de mise à jour (`vigil-windows-x64.zip`, `vigil-macos-universal.zip`), signe le manifeste de mise à jour avec la clé de publication, vérifie cette signature avec une clé épinglée dans l'app et publie la GitHub Release. Les noms de fichier sont stables, donc `releases/latest/download/<nom>` pointe toujours vers la dernière version ; XDC Keel renvoie vers eux. Il refuse de démarrer tant qu'aucune clé de publication n'est épinglée ; une clé est épinglée depuis le 2026-12-08 (`RELEASE_KEYS` dans `core/src/update.rs`). La signature de code Windows et macOS (et la notarisation macOS) ne s'exécute que lorsque leurs certificats sont définis comme secrets ; d'ici là, SmartScreen sous Windows et Gatekeeper sous macOS affichent un avertissement à la première ouverture. Chaque push sur `main` qui touche `app/`, `core/` ou les workflows publie aussi automatiquement une version **prototype**, `v<version>-proto.<numéro d'exécution>`, avec des installeurs non signés pour Windows, macOS et Android ; les cinq plus récentes sont conservées. Les tags qui existent sont `v0.1.5` et `v0.2.0` (plus des tags de prototypes) ; la page des GitHub Releases liste ce qui est réellement disponible. La clé de publication elle-même est décrite dans [SECURITY.md](SECURITY.md#release-key).

<a name="updates"></a>
### Mises à jour

Chaque GitHub Release contient `vigil-update.json` (identifiant de l'app, version et, pour chaque fichier de plateforme, son nom de fichier, sa taille et son SHA-256, plus un lien App Store ou TestFlight facultatif) et `vigil-update.json.sig`, une signature Ed25519 sur `XDC-VIGIL-UPDATE-v1\n` suivi des octets du manifeste. Le cœur (`core/src/update.rs`) n'accepte une mise à jour que si, dans cet ordre :

1. la signature est vérifiée avec une clé de publication épinglée dans `RELEASE_KEYS` (tant que cette liste est vide, toute mise à jour est refusée) ;
2. le manifeste nomme cette app et une version strictement plus récente que celle en cours d'exécution (aucun retour à une version antérieure) ;
3. il liste un fichier pour cette plateforme ;
4. le fichier téléchargé, récupéré uniquement depuis l'URL de téléchargement des versions de ce dépôt et jamais plus grand qu'annoncé, a exactement la taille et le SHA-256 du manifeste.

Le manifeste et la signature sont vérifiés à nouveau à partir des octets bruts juste avant l'installation.

L'app vérifie au démarrage, discrètement, toutes les 6 heures tant qu'elle est ouverte et (sur téléphone) quand elle revient au premier plan, et affiche une bannière quand une version plus récente existe ; l'installation est le choix de l'utilisateur, ou automatique là où la plateforme peut s'installer elle-même et que l'utilisateur l'a activé. Ensuite :

| Plateforme | Comment la mise à jour est installée |
|---|---|
| Windows, Linux | Un petit script attend que Vigil se ferme, conserve le dossier actuel sous `<folder>.previous`, met la nouvelle version en place et la lance. Si la nouvelle version n'écrit pas son marqueur de démarrage dans les 60 s, le script remet la version précédente. L'utilisateur peut aussi revenir à la version précédente à la main |
| macOS | Comme sous Windows pour un build hors de l'App Sandbox. Les builds de publication actuels utilisent l'App Sandbox, qui ne peut pas remplacer son propre bundle, donc Vigil ouvre la page de la version à la place |
| Android | L'APK vérifié est confié à l'installateur du système, qui demande à l'utilisateur et vérifie que l'APK est signé avec la même clé que l'app installée |
| iOS | Rien n'est téléchargé : Vigil renvoie vers la page App Store ou TestFlight indiquée dans le manifeste signé, ou vers la page de la version |

## Questions ouvertes avec Keel

Les points convenus sont dans le contrat ; ceux-ci demandent une décision dans les deux dépôts.

| # | Sujet | Vigil aujourd'hui |
|---|---|---|
| A | **Chemin de retour de la délégation à l'ordinateur** | Résolu : section 6.1 du contrat. Keel signe chaque délégation (`keel_sig`) et le transfert est le paquet scellé local décrit plus haut |
| B | **Authenticité des réponses après l'appairage** | Requêtes signées, réponses considérées fiables via TLS. Proposé pour la v2 : `X-Keel-Signature` sur une étiquette, le nonce de la requête et le hash du corps |
| C | **Panneaux auto-signés** | Injoignables. Option pour la v2 : hash de la clé TLS dans le code QR |
| D | **Ed25519 et coffres de clés matériels** | Graine scellée par le coffre de clés (section ci-dessus) |
| E | **Noms des champs de `summary` et `alerts`** | Absents du contrat ; Vigil les lit de façon tolérante jusqu'à ce que Keel publie leurs formats |
| F | **Préfixe de chemin** | Le chemin signé inclut tout préfixe de l'URL du panneau ; un proxy qui retire le préfixe devant Keel casserait les signatures |

## Prévu pour le protocole v2

Un relais à connaissance nulle (Noise sur QUIC) pour les serveurs sans adresse publique, des notifications push chiffrées de bout en bout via le relais, des actions rapides au-delà de l'API v1 (redémarrer un service ou un conteneur, journaux, sauvegarder maintenant, renouveler HTTPS, mode maintenance, terminal, redémarrage), des tunnels vers d'autres destinations autorisées, un rôle lecture seule et des réponses signées. Chacun arrive dans Vigil et Keel ensemble, avec une nouvelle version du protocole.

<img src="../assets/v1/footer-fr.svg" width="100%" alt="XDC Vigil, par X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
