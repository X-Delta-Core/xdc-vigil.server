<div align="center">

<img src="../assets/v1/header-fr.svg" width="100%" alt="XDC Vigil — l'app compagnon de XDC Keel. Vos serveurs toujours en vue sur l'ordinateur et sur le téléphone, ajoutés uniquement avec un code affiché dans Keel. En développement."/>

<br/><br/>

<a href="#download"><img src="../assets/v1/btn-download-fr.svg" height="46" alt="Télécharger"/></a>&nbsp;
<a href="#pairing"><img src="../assets/v1/btn-pairing-fr.svg" height="46" alt="Appairage"/></a>&nbsp;
<a href="#screens"><img src="../assets/v1/btn-screens-fr.svg" height="46" alt="Écrans"/></a>&nbsp;
<a href="#security-model"><img src="../assets/v1/btn-security-fr.svg" height="46" alt="Sécurité"/></a>

<p>
<a href="../../README.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/README.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/README.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/README.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<img src="../assets/v1/lang-fr-on.svg" height="30" alt="Français (cette page)"/>
<a href="../de/README.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

</div>

> **État : version 0.2.0, un prototype en développement.** Windows est compilé et fonctionne ; l'app Android est compilée mais attend encore un test sur un vrai téléphone ; macOS est écrit mais n'a jamais été lancé sur un Mac ; iOS viendra plus tard. Chaque modification de `main` publie automatiquement un prototype non signé, et les tags `v0.1.5` et `v0.2.0` existent dans le dépôt. Ce qui change à chaque version se trouve dans le [CHANGELOG](CHANGELOG.md). Les images animées plus bas sont de **vrais écrans de l'app, rendus à partir de son code avec des données de démonstration** (serveurs `demo-*.example`), pas des enregistrements d'écran ni une vraie flotte ; les cartes SVG sont des illustrations de concept anciennes.

<a name="download"></a>
<img src="../assets/v1/download-fr.svg" width="100%" alt="Télécharger le prototype de XDC Vigil : installeur pour Windows 10 et 11, image disque pour macOS et APK pour Android ; l'app iPhone viendra plus tard par l'App Store."/>

**Ces liens pointent toujours vers la dernière version.** Si l'un d'eux ne s'ouvre pas, la [page des versions](https://github.com/X-Delta-Core/xdc-vigil.server/releases) indique ce qui est publié. L'image disque macOS n'a jamais été testée sur un Mac.

| Plateforme | Télécharger | Première installation |
|---|---|---|
| **Windows 10 / 11** | [`Vigil-Setup-x64.exe`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-Setup-x64.exe) | S'installe pour votre seul compte, sans droits d'administrateur, avec une entrée dans le menu Démarrer et un désinstalleur. Si SmartScreen affiche « Windows a protégé votre ordinateur », cliquez sur **Informations complémentaires**, puis sur **Exécuter quand même** |
| **macOS** | [`Vigil-macOS.dmg`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-macOS.dmg) | Ouvrez-le et glissez **Vigil** dans **Applications**. La première fois, sur macOS 14 ou antérieur : clic droit sur Vigil, choisissez **Ouvrir** et confirmez. Sur macOS 15 : essayez de l'ouvrir une fois, puis allez dans **Réglages Système → Confidentialité et sécurité** et cliquez sur **Ouvrir quand même** |
| **Android** | [`vigil-android.apk`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/vigil-android.apk) | Téléchargez-le sur le téléphone et ouvrez-le. Si Android le demande, autorisez l'installation d'apps depuis le navigateur (ou depuis Fichiers), puis touchez **Installer** |
| **iPhone** | Pas encore | Phase 2, par l'App Store |

- **Le plus simple** est de passer par [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Ouvrez **Paramètres → Vigil** et cliquez sur **Instalar a aplicação** (installer l'app ; l'interface de Keel est en portugais). Keel affiche un code QR qui télécharge l'APK directement sur le téléphone, et les liens pour l'ordinateur.
- **Prototype, pas encore signé.** C'est pourquoi Windows, macOS et Android avertissent à la première installation. Le SHA-256 de chaque fichier figure dans `vigil-update.json`, publié avec chaque version et signé par X Delta Core.
- **Les mises à jour arrivent dans l'app, signées.** Windows les installe lui-même (et revient à la version précédente si la nouvelle ne démarre pas dans les 60 s) et Android les confie à l'installeur du système. L'installation automatique est facultative. Sur macOS, Vigil ouvre la page de la version, car l'app tourne dans le bac à sable d'Apple. L'app iPhone se mettra à jour par l'App Store. Les détails sont dans l'[architecture](architecture.md#updates).
- **L'app est en portugais pour l'instant.** Les documents sont traduits ; les écrans de l'app eux-mêmes ne le sont pas encore.

<a name="before-you-start"></a>
### Avant de commencer : Tailscale

Vigil parle à vos serveurs **uniquement par un réseau privé**, jamais par l'internet public : Keel refuse les requêtes Vigil qui n'en proviennent pas, même lorsqu'elles sont correctement signées. Votre téléphone et votre ordinateur doivent être sur le même réseau privé que le serveur. **Tailscale** est celui qui est recommandé :

1. **Sur le serveur**, dans Keel : ouvrez **Paramètres → Vigil**, puis **Rede privada da aplicação** (le réseau privé de l'app), choisissez **Tailscale** et collez une clé d'authentification (auth key) de votre compte Tailscale. Keel installe Tailscale, rejoint votre tailnet et active HTTPS à l'intérieur de celui-ci. L'installeur du serveur Keel peut faire de même lorsqu'on lui fournit une clé.
2. **Sur le téléphone et l'ordinateur** : installez [Tailscale](https://tailscale.com/download) et connectez-vous avec le **même compte** (le même tailnet).
3. **Appairez comme d'habitude.** L'adresse contenue dans le code de Keel est désormais l'adresse privée du serveur (par exemple `https://server.your-tailnet.ts.net`).

NetBird, ZeroTier, le même réseau local ou un autre VPN (WireGuard, Headscale) fonctionnent aussi ; choisissez-le dans le même réglage de Keel. Avant que vous ne scanniez ou colliez un code, Vigil affiche une courte liste de vérification. Si un appareil est hors du réseau, l'app affiche « Fora da rede privada. Ligue o Tailscale… » (hors du réseau privé, activez Tailscale) et propose un bouton pour ouvrir Tailscale, ou pour le télécharger.

<a name="what-it-is"></a>
<img src="../assets/v1/sec-01-fr.svg" width="100%" alt="01 — Ce que c'est"/>

**Vigil est l'app compagnon de [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server).** Sur l'ordinateur (macOS et Windows), elle n'a pas de fenêtre ordinaire : elle vit dans l'encoche de la caméra, ou dans une petite capsule noire en haut de l'écran, avec un symbole par serveur ; survolez-la pour une légende, cliquez ou appuyez sur Ctrl+Alt+V pour le tiroir de la flotte. Sur le téléphone (Android d'abord, iOS ensuite), c'est une app avec la flotte, les alertes, les tunnels et les actions rapides. Les deux répondent à une seule question, plusieurs fois par jour : *tout ce que j'ai en production va-t-il bien ?*

Elle s'adresse à celles et ceux qui gèrent un ou plusieurs serveurs avec XDC Keel, comme les développeurs, les agences et les équipes informatiques, et qui doivent aujourd'hui ouvrir un navigateur, atteindre le panneau et se connecter juste pour savoir si un serveur va bien.

**Ce que Vigil n'est pas.** Ce n'est ni un tableau de bord web ni un service cloud qui conserve les données de vos serveurs : les données vont du serveur à votre appareil, et nulle part ailleurs. Vigil ne remplace pas non plus XDC Keel. Keel reste le panneau complet ; Vigil est sa télécommande et ouvre Keel quand vous en avez besoin.

<a name="screens"></a>
<img src="../assets/v1/sec-02-fr.svg" width="100%" alt="02 — Écrans, conçus, pas encore construits"/>

<sub>Les cinq cartes SVG ci-dessous sont des illustrations de concept anciennes, générées à partir de la spécification avec des données de démonstration (les noms de machines comme <code>prod-web-01</code> sont des exemples). L'app a été refondue depuis (identité dorée, barre d'onglets en verre, une image pour chaque type de machine) ; les images animées qui suivent montrent les vrais écrans.</sub>

<img src="../assets/v1/screen-notch-fr.svg" width="100%" alt="L'encoche : un symbole par machine. Gris signifie que tout va bien, ambre est un avertissement, corail est critique. Au survol, une légende affiche le nom et l'état de chaque machine sur une ligne."/>

<img src="../assets/v1/screen-ring-fr.svg" width="100%" alt="Le tiroir de la flotte : chaque machine est dessinée comme trois anneaux concentriques (disque, mémoire, CPU) autour de sa propre image. La machine qui demande de l'attention est plus grande et au centre. Un emplacement en pointillés permet d'appairer une autre machine."/>

<img src="../assets/v1/screen-server-fr.svg" width="100%" alt="La page du serveur : anneaux et image de la machine, état, système et durée de fonctionnement ; actions Ouvrir Keel, Tunnel et Terminal ; onglets Performances, Disques, Accès, Services et Actions ; une confirmation qui indique que l'action est inscrite au journal d'audit de Keel."/>

<img src="../assets/v1/screen-fleet-fr.svg" width="100%" alt="L'analyse de la flotte, ouverte depuis le tiroir : indicateurs, tableau comparatif de toutes les machines avec des barres CPU, mémoire et disque, une prévision de disque et une tendance CPU, sur 24 heures, 7 ou 30 jours (les périodes sont prévues)."/>

<img src="../assets/v1/screen-mobile-fr.svg" width="100%" alt="L'app sur le téléphone : l'onglet Flotte avec la machine qui demande de l'attention en grands anneaux, et l'écran d'appairage qui affiche le code à six chiffres à comparer avec celui de Keel."/>

#### Comment ça se présente et fonctionne

<sub>Vrais écrans de l'app, rendus à partir de son code avec des données de démonstration, pas des enregistrements d'écran. Ce qui se passe dans Keel (créer le code, approuver) est décrit dans le texte, pas dessiné. Le texte de l'app est en portugais.</sub>

<table>
<tr>
<td align="center" valign="top"><img src="../assets/v1/flows/pairing-phone.gif" width="300" alt="Appairage d'un téléphone, avec des données de démonstration : l'écran de bienvenue, le serveur trouvé à partir du code QR de Keel avec le nom de l'appareil, le code à six chiffres en attente d'approbation dans Keel, et le serveur ajouté."/><br/><sub><b>Appairer un téléphone</b> : code QR de Keel, code à six chiffres, approbation dans Keel.</sub></td>
<td align="center" valign="top"><img src="../assets/v1/flows/fleet-alerts-phone.gif" width="300" alt="Flotte et alertes sur le téléphone, avec des données de démonstration : la phrase de la flotte et les anneaux, l'onglet Alertes, une page de serveur avec CPU, mémoire, disque et réseau, le graphique de performances, les sites et ses alertes."/><br/><sub><b>Flotte et alertes</b> : ce qui demande de l'attention d'abord, puis la page du serveur.</sub></td>
<td align="center" valign="top"><img src="../assets/v1/flows/update-phone.gif" width="300" alt="Mise à jour signée sur le téléphone, avec des données de démonstration : une mise à jour est disponible, elle se télécharge avec une progression, puis l'app indique qu'elle a été mise à jour."/><br/><sub><b>Mise à jour signée</b> : vérifier, télécharger, contrôler, installer.</sub></td>
</tr>
</table>

<img src="../assets/v1/flows/desktop-fleet.gif" width="100%" alt="L'app de bureau, avec des données de démonstration : la capsule en haut de l'écran, le tiroir de la flotte avec les anneaux et les chiffres de la flotte, une page de serveur avec ses onglets, les diagnostics et le tableau d'analyse de la flotte."/>

<sub><b>Le bureau</b> (Windows ; la version macOS est écrite mais pas testée sur un Mac) : la capsule, le tiroir ouvert par un clic ou Ctrl+Alt+V, une page de serveur et l'analyse de la flotte.</sub>

<img src="../assets/v1/flows/desktop-add-code.gif" width="100%" alt="Ajout d'un serveur sur un ordinateur avec un code, avec des données de démonstration : un tiroir vide, la feuille d'ajout de serveur, l'écran Adicionar com código, le code collé, le code à six chiffres en attente d'approbation dans Keel, et le serveur ajouté."/>

<sub><b>Ajouter un ordinateur avec un code</b> : aucun téléphone nécessaire. Le code est créé dans Keel (valable 5 minutes, à usage unique) et collé ici ; ensuite, le code à six chiffres est approuvé dans Keel.</sub>

Le design (couleurs, typographie, les glyphes de l'encoche, les anneaux et les images des machines) est décrit dans le [design system](design-system.md). Chaque machine est affichée avec une image de son type (Mac mini, VPS, Raspberry Pi et d'autres), choisie d'après ce que XDC Keel détecte sur le serveur.

<a name="pairing"></a>
<img src="../assets/v1/sec-03-fr.svg" width="100%" alt="03 — Appairage, par téléphone ou par code, confirmé dans Keel"/>

**Un serveur ne peut être ajouté qu'avec un code affiché par le XDC Keel de ce serveur :** scanné comme code QR avec un téléphone ou, sur un ordinateur sans téléphone, collé sous forme de texte. Il n'existe aucun champ pour saisir une adresse, un jeton ou un mot de passe partagé. Sans un code de Keel, pas d'appairage.

<img src="../assets/v1/flow-pairing-fr.svg" width="100%" alt="Flux d'appairage : offre dans Keel, lecture et demande sur le téléphone, vérification de la signature de Keel, approbation humaine dans Keel, délégation à l'ordinateur ou code collé sur celui-ci."/>

1. **Offre, dans Keel.** Une fois le réseau privé configuré (voir [Avant de commencer](#before-you-start)), sous **Paramètres → Vigil**, un administrateur saisit à nouveau son mot de passe et son code 2FA (Keel exige que la 2FA soit activée pour cela), et choisit le rôle de l'appareil (opérateur ou administrateur). Keel affiche un code QR valable **120 secondes** et utilisable **une seule fois**.
2. **Lecture et demande, sur le téléphone.** Le code QR contient l'adresse du panneau, le jeton à usage unique et la **clé publique d'identité de Keel**. Le téléphone épingle cette clé avant tout trafic réseau, de sorte qu'un proxy placé au milieu ne peut pas se faire passer pour Keel. Il envoie sa propre clé publique Ed25519, créée sur le téléphone ; la clé privée ne quitte jamais l'appareil.
3. **Vérification.** Keel répond avec un code à 6 chiffres et une signature sur l'ensemble de l'échange. Le téléphone vérifie la signature avec la clé du code QR et s'arrête si elle ne correspond pas.
4. **Approbation humaine, dans Keel.** L'administrateur compare le code du téléphone avec celui de Keel et clique sur **Approuver**. Une demande que personne n'approuve expire au bout de 5 minutes.
5. **Ordinateur, par lien avec un téléphone ou par code.** L'ordinateur n'a pas d'étape caméra à lui. Soit il est **relié une fois à un téléphone** : Vigil sur l'ordinateur (Paramètres, « Ligar telemóvel ») affiche un code QR et le téléphone le scanne (Paramètres, « Computadores ») ; dès lors, chaque serveur sur lequel ce téléphone est **administrateur** est transmis à l'ordinateur, scellé et signé par Keel, par Tailscale, sans compte et sans relais. Soit, sans aucun téléphone, l'ordinateur utilise **Adicionar com código** (« ajouter avec un code ») : dans Keel, l'administrateur crée un code pour un ordinateur (valable **5 minutes**, à usage unique) et le colle dans Vigil, qui suit alors lui-même les étapes 3 et 4. Un ordinateur appairé ainsi ne peut pas autoriser d'autres appareils. Révoquer un téléphone dans Keel révoque aussi les ordinateurs auxquels il a transmis des serveurs.

Le protocole exact, partagé avec XDC Keel, se trouve dans [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (en anglais). Les deux dépôts implémentent exactement ce document.

<a name="account"></a>
## 04 · Téléphone et ordinateur, reliés directement

**Il n'y a pas de compte Vigil dans la version 0.2.0.** Un compte en ligne (connexion Google ou X Delta Core, liste de serveurs chiffrée) a été conçu et construit côté serveur, puis retiré de l'app et du cœur Rust le 9 décembre 2026 ; l'app ne se connecte nulle part et rien sur vous ou vos serveurs n'est conservé sur les serveurs de X Delta Core. Le design est conservé dans [account.md](account.md) comme spécification. Voici ce que fait l'app aujourd'hui :

<img src="../assets/v1/flows/phone-computer-link.gif" width="100%" alt="Liaison d'un ordinateur et d'un téléphone, avec des données de démonstration : l'ordinateur affiche un code QR dans la page Ligar telemóvel et le téléphone affiche sa page Computadores avec le bouton Ligar computador."/>

<sub>Vrais écrans de l'app, rendus à partir de son code avec des données de démonstration, pas un enregistrement d'écran. Dans cette démonstration, la page de l'ordinateur indique « Indisponível » parce qu'il n'y a pas de véritable écoute.</sub>

- **Relier une fois.** L'ordinateur affiche un code QR (Paramètres, « Ligar telemóvel ») ; le téléphone le scanne (Paramètres, « Computadores », « Ligar computador »). L'ordinateur écoute sur le port TCP 47390 (ou les neuf suivants) tant que Vigil tourne, et les deux doivent être sur le même réseau Tailscale.
- **Les serveurs suivent le téléphone.** Chaque fois que le téléphone détient un serveur sur lequel il est **administrateur** et que l'ordinateur ne l'a pas encore, le téléphone demande au Keel de ce serveur d'enregistrer la clé propre de l'ordinateur, scelle ce que Keel a signé et le remet à l'ordinateur, qui vérifie chaque signature de Keel. Cela s'exécute après chaque appairage, quand l'app revient au premier plan et toutes les 2 minutes tant qu'elle est ouverte. Les serveurs sur lesquels le téléphone n'est qu'opérateur ne peuvent pas être transmis : ajoutez-les sur l'ordinateur avec un code de Keel.
- **La suppression suit aussi.** Un serveur supprimé sur le téléphone est révoqué par l'ordinateur dans Keel et oublié là-bas.
- **Pare-feu Windows.** La page de liaison propose « Permitir na firewall » : une invite administrateur ajoute une règle entrante pour Vigil sur les ports 47390-47399, sources privées et Tailscale uniquement.
- **Chaque appareil garde sa propre clé et son propre accès**, révocables dans Keel. La liaison ne donne jamais accès à elle seule.
<a name="security-model"></a>
<img src="../assets/v1/sec-05-fr.svg" width="100%" alt="05 — Modèle de sécurité, la sécurité est l'architecture"/>

La sécurité n'est pas une fonctionnalité de Vigil ; c'est la façon dont Vigil est construit.

**Aucune nouvelle porte sur le serveur, et aucune sur internet.** Vigil parle au panneau Keel que vous utilisez déjà, uniquement par votre réseau privé (Tailscale recommandé). Il ne demande au serveur de rien ouvrir sur internet, et Keel refuse les requêtes Vigil venant de l'internet public.

**La confiance commence dans Keel, devant une personne.** Ajouter un serveur exige un code affiché dans Keel (sous forme de code QR, ou collé sur un ordinateur), le mot de passe du compte, le code 2FA, et un administrateur qui approuve l'appareil en comparant un code. Un lien entre un téléphone et un ordinateur ne remplace jamais cela : chaque appareil a toujours besoin de sa propre clé approuvée dans Keel.

**Les clés restent sur l'appareil.** Chaque appareil a sa propre paire de clés. La clé privée est protégée par le coffre de clés de la plateforme (Keychain sur les appareils Apple, Android Keystore, DPAPI sous Windows) et ne quitte jamais l'appareil. Keel ne conserve que des clés publiques.

**Aucun jeton porteur à voler.** Après l'appairage, chaque requête est signée par la clé de l'appareil, porte l'heure et un nonce à usage unique, et est vérifiée par Keel.

**Rien ne s'exécute dans le dos de Keel.** Les actions sont exécutées par Keel et inscrites dans le journal d'audit de Keel. Les actions qui changent quelque chose (redémarrer un projet, ouvrir un tunnel) demandent une confirmation sur l'appareil. La confirmation de chaque action par biométrie est prévue, pas construite.

| Couche | Ce qui la protège |
|---|---|
| Appairage | Code de Keel uniquement (code QR pour un téléphone, 120 s ; code collé pour un ordinateur, 5 min), à usage unique ; clé de Keel épinglée depuis le code ; mot de passe et 2FA ; code à 6 chiffres comparé et approuvé par une personne dans Keel |
| Connexion | Réseau privé uniquement (Tailscale recommandé ; NetBird, ZeroTier, le réseau local ou un autre VPN) : Keel ne répond à Vigil que depuis des plages d'adresses privées. HTTPS à l'intérieur du tailnet avec Tailscale Serve ; sinon HTTP simple sur le réseau privé, avec un avertissement dans l'app, et les requêtes restent signées |
| Requêtes | Signature Ed25519 sur la méthode, le chemin, l'heure, le nonce et le hash du corps ; Keel refuse une horloge décalée de plus de 60 s, un nonce vu au cours des 10 dernières minutes, un appareil révoqué ou une signature invalide |
| Rôles | Choisis dans Keel à la création du code QR : **opérateur** (état, alertes, ouvrir le tableau de bord) ou **administrateur** (en plus, tunnels, redémarrage d'un projet et transmission de serveurs à un ordinateur) |
| Appareil | Clé privée scellée par le coffre de clés de la plateforme ; écrans masqués aux captures d'écran sous Android ; les mots de passe et les codes 2FA ne sont jamais conservés. Sur les téléphones, un verrouillage de l'app par code PIN (Keel fixe la longueur minimale) et biométrie facultative ; l'app de l'ordinateur n'a pas de verrouillage |
| Perte d'un appareil | Révoquez-le sous **Paramètres → Vigil** dans Keel ; sa clé cesse immédiatement d'être acceptée |
| Mises à jour | Uniquement une version signée avec la clé de publication de X Delta Core, dont la moitié publique est intégrée à l'app ; jamais une version plus ancienne ; chaque fichier est vérifié par rapport à la liste signée avant d'être installé. Sous Android, l'installateur du système demande d'abord ; sur iOS, l'App Store installe les mises à jour |
| Lien téléphone-ordinateur | Direct par Tailscale, sans compte et sans relais ; l'autorisation est signée par Keel et scellée avec un secret affiché uniquement sur l'ordinateur ; Keel n'est sollicité que par un téléphone administrateur |
| Audit | L'appairage, la révocation et chaque action sont enregistrés dans le journal d'audit de Keel |

Le modèle de menaces et le format des requêtes signées sont décrits dans l'[architecture](architecture.md). Vous avez trouvé une vulnérabilité ? N'ouvrez pas d'issue publique ; voir [SECURITY.md](SECURITY.md).

<a name="platforms"></a>
<img src="../assets/v1/sec-06-fr.svg" width="100%" alt="06 — Plateformes, état"/>

| Plateforme | Forme prévue | État |
|---|---|---|
| **macOS** | Bande de l'encoche avec légende au survol et tiroir de la flotte (une capsule sur les écrans sans encoche) ; élément dans la barre des menus ; ni icône dans le Dock ni fenêtre d'app | Écrit (bande, tiroir, élément de la barre des menus, ⌃⌥V, démarrage à l'ouverture de session) et compilé par la CI sur un runner macOS, mais jamais lancé ni testé sur un Mac ; image disque produite par le workflow de publication |
| **Windows** | Capsule noire en haut au centre de l'écran avec légende au survol et tiroir de la flotte ; icône et menu dans la zone de notification ; aucune fenêtre dans la barre des tâches | Compilé et fonctionnel : capsule, tiroir, zone de notification, Ctrl+Alt+V, démarrage avec Windows en option, installeur, appairage avec un code de Keel, serveurs depuis un téléphone relié, analyse de la flotte, mises à jour signées avec retour en arrière |
| **Android** | App avec les onglets Frota (flotte), Alertas (alertes) et Definições (paramètres) ; scanne le code QR de Keel | App compilée ; reste à tester sur un vrai téléphone : appairage par code QR, flotte et page du serveur, tunnel, redémarrage d'un projet, verrouillage par code PIN et biométrie, lien avec un ordinateur, mises à jour signées |
| **iOS** | Comme Android ; iOS 15.5 ou plus récent | Plus tard |
| **Agent Vigil** (Mac ou PC sans Keel) | Métriques uniquement, une courte liste d'actions sûres | Prévu |
| **Relais et notifications push** | Pour les serveurs sans adresse publique ; push chiffré | Prévu pour le protocole d'appairage v2 |

Vigil nécessite un serveur qui exécute **[XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) avec son module Vigil** (**Paramètres → Vigil**), et un réseau privé partagé par le serveur et vos appareils ([Avant de commencer](#before-you-start)).

<a name="documents"></a>
<img src="../assets/v1/sec-07-fr.svg" width="100%" alt="07 — Documents, où en lire plus"/>

| Document | Ce qu'il couvre |
|---|---|
| [Exigences produit](prd.md) | Problème, utilisateurs, objectifs et non-objectifs, fonctionnalités par plateforme, appairage, tunnels, actions rapides, rôles, indicateurs de réussite, étapes |
| [Architecture](architecture.md) | Interface Flutter, cœur Rust partagé, coques natives de l'encoche et de la zone de notification, coffres de clés, modèle de menaces, requêtes signées, signatures et versions |
| [Compte Vigil](account.md) | Spécification du module de compte côté serveur (non utilisé par l'app depuis la 0.2.0) : clés, chiffrement, boîte aux lettres, limites |
| [Design system](design-system.md) | Jetons de couleur, typographie, espacement, rayon et mouvement ; l'encoche, les anneaux, les images des machines, les cartes, les boutons et les états |
| [Protocole d'appairage v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) | Le contrat entre Vigil et XDC Keel (dans le dépôt de Keel, en anglais) |
| [Contribuer](CONTRIBUTING.md) | Environnement Flutter et Rust, signatures des fichiers, le CLA et les relectures |
| [Changelog](CHANGELOG.md) · [Sécurité](SECURITY.md) | Les versions, et comment signaler une vulnérabilité en privé |

<a name="licence"></a>
<img src="../assets/v1/sec-08-fr.svg" width="100%" alt="08 — Licence, source-available"/>

Le code est **public, libre de lecture et d'utilisation gratuite pour tous**, y compris en entreprise, sous la [XDC Source-Available License 1.0](../../LICENSE). Ce n'est pas de l'open source : il **ne peut être ni modifié, ni revendu, ni redistribué, ni proposé comme service**, et les signatures de l'auteur ne peuvent pas être retirées.

- Chaque fichier source porte une ligne de signature `XDC-SIG`, ajoutée avec `python scripts/sign.py` et vérifiée automatiquement.
- Vous voulez proposer une amélioration ? Ouvrez une pull request : signez le [CLA](CLA.md) une fois, les vérifications s'exécutent automatiquement et la PR reste en attente jusqu'à ce que l'auteur la relise et l'accepte. Voir [CONTRIBUTING](CONTRIBUTING.md).
- «X Delta Core», «XDC», «Vigil», «XDC Vigil» et «XDC Keel» ainsi que le logo identifient ces produits et ne peuvent pas être utilisés pour un autre.
- Les 15 images des machines ont été générées pour Vigil avec un modèle d'images ; voir [`app/assets/servers/CREDITS.md`](../../app/assets/servers/CREDITS.md), qui crédite aussi l'ensemble Unsplash précédent.

<br/>

<img src="../assets/v1/footer-fr.svg" width="100%" alt="XDC Vigil, par X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>

<p align="center"><sub>© 2026 X Delta Core · auteur <a href="https://github.com/Leonwardo">@Leonwardo</a> · visuels générés par <code>docs/assets/tools/build_docs_assets.py</code></sub></p>
