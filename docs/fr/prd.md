<p align="right">
<a href="../prd.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/prd.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/prd.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/prd.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<img src="../assets/v1/lang-fr-on.svg" height="30" alt="Français (cette page)"/>
<a href="../de/prd.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-prd-fr.svg" width="100%" alt="XDC Vigil · Exigences produit — ce que Vigil doit faire. Problème, utilisateurs, objectifs, fonctionnalités et étapes."/>

# Vigil · Exigences produit

| | |
|---|---|
| **Produit** | Vigil (XDC Vigil), par X Delta Core |
| **Compagnon de** | [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server), le panneau de gestion installé sur chaque serveur Linux |
| **État** | En développement · version 0.2.0 (avant la 1.0). Des prototypes sont publiés automatiquement sur GitHub Releases (installeurs non signés pour Windows, macOS et Android) ; les tags `v0.1.5` et `v0.2.0` existent. Windows et Android sont les plateformes utilisées ; macOS est écrit mais n'a pas encore été lancé sur un Mac ; iOS viendra plus tard |
| **Sources** | Spécification fonctionnelle et technique de Vigil v2.2 (interne) ; [protocole d'appairage v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (en anglais ; fait référence pour l'appairage et l'API des appareils) |
| **Voir aussi** | [Architecture](architecture.md) · [Compte Vigil](account.md) (design, absent de l'app) · [Design system](design-system.md) |

Quand ce document et le protocole d'appairage divergent, le protocole l'emporte : c'est le contrat que les deux dépôts implémentent. Les éléments marqués **v1** sont couverts par ce contrat aujourd'hui ; les éléments marqués **nécessite le protocole v2** sont des exigences produit que le contrat ne prend pas encore en charge. Les sections décrivent le produit tel que spécifié ; là où l'app de la version 0.2.0 ne fait pas encore quelque chose, le texte dit **prévu** ou donne l'état actuel.

## 1. Problème

Pour savoir si un serveur va bien, son propriétaire doit ouvrir un navigateur, atteindre le panneau Keel (souvent par un tunnel SSH) et se connecter. Rien ne le prévient tout de suite quand quelque chose tombe en panne, et il n'existe aucun moyen sûr d'agir sur un serveur lorsqu'il est loin de son ordinateur.

## 2. Utilisateurs

| Qui | Ce qu'ils attendent de Vigil |
|---|---|
| Développeurs avec un ou quelques serveurs | Voir d'un coup d'œil que la production va bien ; ouvrir Keel rapidement quand ce n'est pas le cas |
| Agences qui gèrent des serveurs pour des clients | Beaucoup de serveurs dans une seule vue, regroupés par client ; savoir lequel demande de l'attention en premier |
| Équipes informatiques | Des alertes qui atteignent la bonne personne, et des actions qui restent auditées dans Keel |
| Clients de X Delta Core sous contrat de maintenance | Une vue simple et fiable des serveurs que X Delta Core gère pour eux |

Chaque utilisateur exécute déjà **XDC Keel** sur les serveurs qu'il veut surveiller. Les ordinateurs sans Keel seront couverts plus tard par l'agent Vigil (section 5.3).

## 3. Objectifs et non-objectifs

### Objectifs
1. **Répondre à « tout va bien ? » d'un seul coup d'œil**, sur l'ordinateur et sur le téléphone.
2. **Prévenir l'utilisateur quand quelque chose tombe en panne**, sans qu'il ait à regarder.
3. **Lui permettre d'agir vite et en sécurité** : ouvrir Keel, ouvrir un tunnel, redémarrer un service, toujours avec confirmation sur l'appareil et audit dans Keel.
4. **Rendre impossible l'ajout d'un serveur par erreur ou par un attaquant** : uniquement avec un code affiché par le Keel de ce serveur (un code QR pour un téléphone, ou du texte collé pour un ordinateur), avec mot de passe, 2FA et approbation humaine.

### Non-objectifs
- **Ni tableau de bord web ni service cloud.** Les données des serveurs vont du serveur aux appareils de l'utilisateur. X Delta Core ne les conserve pas.
- **Pas un remplaçant de Keel.** Keel reste le panneau complet ; Vigil l'ouvre quand c'est nécessaire.
- **Aucun moyen manuel d'ajouter un serveur.** Pas de champ d'adresse, pas de saisie de jeton, pas de mot de passe partagé, jamais.
- **Aucune configuration du serveur depuis Vigil.** Les paramètres, déploiements, domaines et sauvegardes restent dans Keel.

## 4. Principes

1. **La sécurité d'abord.** La sécurité est l'architecture, pas une fonctionnalité. Quand une exigence entre en conflit avec la sécurité, la sécurité l'emporte et l'exigence change.
2. **Aucune nouvelle porte sur le serveur.** Vigil ne demande jamais au serveur d'ouvrir un port pour lui, et ne lui parle que par un réseau privé (Tailscale recommandé), jamais par l'internet public.
3. **La confiance vient uniquement de Keel, devant une personne.** Un code affiché dans Keel, mot de passe, 2FA, et un administrateur qui approuve l'appareil. Rien en dehors de Keel, comme le lien téléphone-ordinateur, ne donne jamais à lui seul accès à un serveur.
4. **Les clés restent sur l'appareil.** Chaque appareil a sa propre paire de clés, protégée par le coffre de clés de la plateforme. Keel ne conserve que des clés publiques.
5. **Rien ne change sans confirmation.** Chaque action est confirmée sur l'appareil, exécutée par Keel et enregistrée dans le journal d'audit de Keel. Aujourd'hui, la confirmation est une simple boîte de dialogue ; confirmer chaque action par biométrie est prévu.
6. **Calme par défaut.** Gris quand tout va bien. Rien ne clignote sans raison.

## 5. Fonctionnalités par plateforme

### 5.1 Ordinateur : macOS et Windows

L'ordinateur répond à la question principale depuis l'encoche de la caméra, en trois niveaux de détail. **Il n'y a pas de fenêtre d'app ordinaire** : la bande est l'app, et tout s'ouvre depuis elle.

Windows 10 et 11 sont compilés, fonctionnels et testés. Le code macOS est écrit et compilé par la CI sur des runners macOS, mais n'a jamais été lancé sur un vrai Mac. Il n'y a pas de build de bureau pour Linux.

| Niveau | Ce que voit l'utilisateur |
|---|---|
| **1 · Encoche fermée** | Une bande noire prolonge l'encoche des deux côtés. À gauche : un symbole par élément surveillé (point = serveur, petit carré = site publié, point creux = pas de contact, très petit point = maintenance). À droite : les tunnels ouverts avec le temps restant, et l'anneau de disponibilité de la flotte. Gris quand tout va bien, ambre pour un avertissement, corail pour un problème critique |
| **2 · Survol** | Une légende descend avec chaque symbole, son nom et son état sur une ligne (« admin.example.com · certificat expire dans 6 j »). Pied : « Clic pour ouvrir · clic droit pour les Paramètres » |
| **3 · Clic : le tiroir de la flotte** | Un clic, l'icône de la zone de notification ou de la barre des menus, ou `Ctrl+Alt+V` / `⌃⌥V` l'ouvre. En-tête avec un résumé d'une ligne, un sélecteur Completo / Leve, **Análise** et **Definições** ; chaque machine sous forme de trois anneaux concentriques (disque, mémoire, CPU) autour de sa photo, celle qui demande de l'attention plus grande et au centre ; un emplacement en pointillés pour en appairer une autre ; en Completo, une bande d'indicateurs (cible : des cartes pour l'alerte principale, le tunnel actif et la dernière activité) ; une barre de recherche ; la légende des anneaux. La page du serveur, l'appairage, le lien avec le téléphone, les paramètres et l'analyse s'ouvrent dans le tiroir. Sous les chiffres de la flotte, une ligne d'état indique quand les données ont été actualisées pour la dernière fois, si un téléphone est relié, et la version ou une mise à jour en attente |

Comportement des états sur la bande :

| État | Comportement |
|---|---|
| Tout va bien | Symboles gris uniquement |
| Avertissement (disque, mémoire, certificat qui expire) | Le symbole devient ambre et la bande affiche la raison pendant 4 s |
| Critique (service arrêté, site hors ligne) | Corail, pulsant, et un message qui reste jusqu'à ce qu'il soit vu ; l'envoyer au téléphone est prévu (nécessite les notifications push, protocole v2) |
| Pas de contact | Symbole creux et le temps écoulé depuis le dernier contact |

**Photos des machines.** Chaque machine a une photo de son type pour être reconnue d'un coup d'œil : Mac mini, Mac Studio, Mac Pro, iMac, MacBook, portable, ordinateur de bureau, mini PC, Raspberry Pi, NAS, VPS, cloud, conteneur, téléphone, ou un serveur générique quand le type est inconnu. Keel détecte le type (`server.hardware.kind`) et un administrateur peut le corriger dans Keel ; Vigil suit ce que Keel transmet et n'a pas de sélecteur propre. Les photos sont livrées avec l'app ; aucune photo des machines de l'utilisateur n'est prise ni envoyée.

**Page du serveur** (dans le tiroir, avec « ‹ Flotte » pour revenir) : anneaux et photo, nom, état, modèle et système, type de liaison, durée de fonctionnement et température ; actions principales **Ouvrir Keel** et **Tunnel…** (le tunnel de 15 minutes, administrateur) ; **Terminal** (administrateur) est prévu.

Aujourd'hui, la page du serveur a quatre onglets : Desempenho, Diagnóstico, Alertas et Acesso. Le tableau ci-dessous est le design cible, pas ce que l'app affiche déjà :

| Onglet | Contenu |
|---|---|
| Performances | Graphiques CPU, mémoire et réseau (24 h) et un tableau du système |
| Disques | Chaque volume avec l'espace utilisé et libre, une prévision de la date à laquelle il sera plein au rythme actuel, les débits de lecture et d'écriture, l'état SMART |
| Accès | Le résumé du jour et les derniers accès : sessions Keel, actions faites depuis Vigil, SSH par clé, tentatives refusées avec l'IP d'origine et le blocage appliqué |
| Services | Services systemd et conteneurs Docker avec état, mémoire, durée de fonctionnement et *Redémarrer* |
| Actions | Grille d'actions rapides (section 8) |

Les confirmations apparaissent dans le tiroir lui-même (« Redémarrer nginx sur prod-web-01 ? C'est inscrit au journal d'audit de Keel. »), puis le résultat. Les actions au niveau des services nécessitent le protocole v2 ; voir la section 8.

**Análise**, ouverte depuis le tiroir (aujourd'hui : un tableau des valeurs actuelles de chaque serveur), avec pour cible une période de 24 h, 7 j ou 30 j : indicateurs (disponibilité, CPU moyen et pic, trafic, accès bloqués, alertes ouvertes), un tableau comparatif de toutes les machines, les tendances CPU des machines les plus chargées, une prévision de disque triée par celle qui se remplit en premier, les accès par jour et les IP avec le plus de tentatives, les alertes ouvertes et les tunnels en cours, et un rapport PDF de la période. L'historique est conservé chiffré sur l'appareil ; aucun serveur de X Delta Core ne le stocke.

**Autres surfaces de bureau :**
- **Zone de notification et barre des menus :** une icône dans la zone de notification de Windows et dans la barre des menus de macOS, avec Abrir a frota, Adicionar servidor (código), Ligar telemóvel, Definições et Sair do Vigil. Prévu sous macOS : un panneau dans la barre des menus avec la flotte en une phrase, un petit anneau par serveur, une liste « Vous attend » et des raccourcis.
- **Windows et Mac sans encoche :** la même rangée de symboles dans une capsule noire centrée en haut de l'écran, toujours au premier plan, avec la même légende et le même tiroir. Raccourci `Ctrl+Alt+V` (`⌃⌥V` sous macOS).
- **Démarrage avec le système :** en option dans Definições, désactivé par défaut.
- **Paramètres (aujourd'hui) :** démarrage avec le système, le lien avec le téléphone, les mises à jour et la licence. Prévu : serveurs, alertes et seuils, apparence (accent, densité, métriques des anneaux, ce qu'affiche l'encoche fermée : tous les signaux, les alertes seulement, ou rien), ouverture au survol, son et raccourci global, toujours avec « restaurer les valeurs par défaut ».
- **Premier lancement (prévu) :** explique l'appairage par code QR, demande les autorisations nécessaires (notifications ; la caméra uniquement là où une caméra est utilisée) et laisse l'utilisateur choisir Complet ou Léger.
- **Mode démo** avec des données fictives, pour les présentations et les captures d'écran publiques sans exposer de vrais serveurs.

### 5.2 Mobile : Android d'abord, iOS ensuite

L'app Android est compilée et utilisée ; un test sur un vrai téléphone Android reste à faire. iOS viendra plus tard (nécessite la version 15.5 ou plus récente, TestFlight ou l'App Store ; la CI le compile sans signature).

Le téléphone a trois onglets (Frota, Alertas, Definições) dans une barre flottante, accent or, thème sombre uniquement :

| Onglet | Contenu |
|---|---|
| **Flotte** (Frota) | Un champ de recherche, la flotte en une phrase, le serveur qui demande de l'attention en grands anneaux, les autres en petites cartes, et des compteurs (sites publiés, alertes actives, serveurs en contact) |
| **Alertes** (Alertas) | Liste chronologique des alertes de Keel. *Acquitter* et *Mettre en sourdine* sont prévus (nécessitent le protocole v2) |
| **Paramètres** (Definições) | Computadores (relier un ordinateur), Código e biometria (verrouillage de l'app), cet appareil (empreinte de la clé), Rede privada (raccourci Tailscale), Atualizações, Serviços de IA (raccourcis qui ouvrent Claude, ChatGPT, Gemini et Grok dans le navigateur du système ; Vigil ne gère ni identifiant ni données pour eux) et Sobre |

**Détail du serveur :** anneaux et photo ; CPU, mémoire, disque et réseau ; processus en cours ; **Ouvrir Keel** (uniquement par le tunnel propre au serveur) ; actions rapides : *Túnel 15 min* (Administrador), *Atualizar*, *Reiniciar projeto* (met un redémarrage en file d'attente dans Keel, après une confirmation) et *Copiar resumo* ; un graphique d'historique du CPU, de la mémoire et du disque là où Keel en fournit un ; la liste des sites ; les alertes ; le dernier déploiement et l'état de redémarrage des projets (Keel 0.9.2 ou plus récent) ; *Remover deste dispositivo*. Prévu : graphiques sur 1 h, 24 h et 7 j, services systemd et conteneurs Docker, jours restants des certificats HTTPS et dernière sauvegarde.

**Spécificités de la plateforme :** verrouillage de l'app par code PIN et, en option, biométrie (implémenté sur les téléphones ; section 10). Prévu : widgets d'écran d'accueil (lecture seule : état et nombre d'alertes) ; notifications push sans données sensibles dans le texte par défaut (**nécessite le protocole v2**).
Le téléphone est l'appareil qui scanne le code QR de Keel et qui partage les serveurs avec les ordinateurs de l'utilisateur (section 6.3). Un ordinateur sans téléphone peut s'appairer directement avec un code collé depuis Keel (section 6.3).

### 5.3 Agent Vigil : Mac et PC sans Keel (prévu)

Un agent léger, signé et notarié (`.pkg` sur macOS, `.msi` sous Windows) pour les ordinateurs de travail. Il s'appaire de la même façon (l'agent affiche un code QR à usage unique), envoie uniquement des métriques (CPU, GPU, mémoire, température, disques, périphériques connectés, apps les plus actives) et permet une liste courte et fixe d'actions sûres avec aperçu et confirmation (vider les caches qui se reconstruisent d'eux-mêmes, vider la corbeille, éjecter un disque, redémarrer une app). Pas de tunnels, pas de terminal, pas d'accès aux fichiers. Son protocole n'est pas encore défini.

## 6. Appairage

### 6.1 Exigences (v1)

| # | Exigence |
|---|---|
| P1 | Un serveur est ajouté **uniquement avec un code affiché par le Keel de ce serveur** : scanné comme code QR par un téléphone, ou collé sous forme de texte sur un ordinateur sans téléphone (section 1.1 du contrat). Il n'existe aucun champ pour une adresse, une IP, un jeton ou un mot de passe, et aucun autre chemin |
| P2 | Keel n'affiche le code qu'à un administrateur connecté qui vient de saisir à nouveau son mot de passe et son code 2FA, et qui a choisi le rôle de l'appareil. Keel refuse de créer une offre tant que la 2FA est désactivée sur ce compte |
| P3 | Le code est **à usage unique** et valable **120 secondes** (un code pour un ordinateur : **5 minutes**). Il contient l'adresse du panneau, le jeton et la **clé publique d'identité de Keel** |
| P4 | L'appareil **épingle la clé de Keel depuis le code** avant tout trafic réseau et vérifie la signature de Keel sur la transcription d'appairage. Une non-concordance arrête l'appairage, sans possibilité de continuer |
| P5 | L'appareil crée sa propre paire de clés **Ed25519** ; la clé privée est protégée par le coffre de clés de la plateforme et ne quitte jamais l'appareil |
| P6 | Les deux écrans affichent le même **code à 6 chiffres**. L'appairage n'aboutit qu'après que l'administrateur l'a comparé et a cliqué sur **Approuver** dans Keel. Les demandes non approuvées expirent au bout de **5 minutes** |
| P7 | Keel conserve la clé publique de l'appareil, son nom, sa plateforme et son rôle, le compte qui l'a appairé, le téléphone qui l'a délégué (pour un ordinateur), l'adresse du panneau, et quand et depuis quelle IP il a été vu pour la dernière fois. Jamais une clé privée |
| P8 | Chaque requête ultérieure est **signée**, limitée dans le temps et à usage unique (section 10) |
| P9 | **Réseau privé uniquement.** Vigil n'atteint Keel que par un réseau privé partagé par le serveur et les appareils de l'utilisateur : Tailscale (recommandé), NetBird, ZeroTier, le réseau local ou un autre VPN. L'adresse contenue dans le code de Keel est l'adresse privée du serveur ; Keel refuse de créer un code tant que le réseau n'est pas prêt et refuse les requêtes Vigil venant de l'extérieur des plages privées. L'app affiche une liste de vérification avant l'appairage et, lorsqu'un appareil est hors du réseau, le signale et propose d'ouvrir ou d'installer Tailscale |

### 6.2 Ce que fait l'utilisateur

1. Une fois : dans Keel, **Paramètres → Vigil → Rede privada da aplicação**, configurer Tailscale (ou un autre réseau privé) ; installer Tailscale sur le téléphone et se connecter avec le même compte.
2. Dans Keel : **Paramètres → Vigil → Appairer**, mot de passe et 2FA, choix du rôle. Un code QR apparaît.
3. Sur le téléphone : dans **Frota**, ajouter un serveur, confirmer la liste de vérification du réseau privé, scanner le code.
4. Le téléphone affiche un code à 6 chiffres. Dans Keel, l'administrateur vérifie qu'il correspond et approuve.
5. Le serveur apparaît dans la flotte sur le téléphone.

Cible : du code QR au premier graphique en **moins de 60 secondes** (section 12).

### 6.3 Ordinateur : par lien avec le téléphone ou par code

**Par lien direct avec le téléphone (implémenté).** Il n'y a ni relais ni compte en ligne : rien n'est stocké sur les serveurs de X Delta Core. Sur l'ordinateur, **Ligar telemóvel** affiche une fois un code QR avec sa clé publique, ses adresses Tailscale et un secret ; l'ordinateur écoute ensuite en permanence tant que Vigil tourne (port TCP 47390, ou l'un des neuf suivants). Le téléphone le scanne une seule fois (**Definições › Computadores**) et le conserve dans le coffre de clés du système. Chaque fois que le téléphone détient un appairage administrateur qui manque à l'ordinateur et que l'ordinateur est joignable (même réseau Tailscale), le téléphone demande au Keel de ce serveur d'enregistrer la clé de l'ordinateur (`POST /api/vigil/v1/devices`, rôle administrateur) ; Keel décide et signe l'autorisation. Le téléphone scelle les autorisations avec le secret et les envoie à l'ordinateur, qui vérifie chaque signature de Keel (section 6.1 du contrat) et ajoute les serveurs, puis fait sa première requête signée à chacun. Cela s'exécute après chaque appairage, quand l'app revient au premier plan et toutes les 2 minutes tant qu'elle est ouverte. Les appairages opérateur ne peuvent pas être partagés. Supprimer un serveur sur le téléphone le supprime aussi sur l'ordinateur, et révoque dans Keel l'accès propre de l'ordinateur ; l'ordinateur indique ce qu'il détient. Sous Windows, la page de liaison propose **Permitir na firewall** (une invite administrateur). Keel accepte au plus 5 ordinateurs par téléphone.
**Par code (« Adicionar com código »).** Pour qui n'a pas de téléphone. Dans Keel, l'administrateur choisit un code pour un ordinateur (mot de passe et 2FA comme toujours) et le copie ; il est valable **5 minutes** et à usage unique, et c'est un secret pendant ce temps. L'ordinateur le colle, en épingle la clé de Keel, fait sa demande en tant qu'ordinateur et affiche le code à 6 chiffres ; l'administrateur l'approuve dans Keel. Un ordinateur appairé ainsi est un appareil de premier niveau : il ne peut pas déléguer de serveurs à d'autres appareils.

Révoquer un téléphone dans Keel révoque aussi tous les ordinateurs qu'il a délégués.

### 6.4 Perte d'un appareil

L'utilisateur le révoque sous **Paramètres → Vigil** dans Keel (ou depuis un autre appareil appairé, **nécessite le protocole v2**). Sa clé cesse immédiatement d'être acceptée. Un appareil peut aussi se désappairer lui-même d'un serveur (`DELETE /api/vigil/v1/devices/self`), après quoi il supprime le lien avec ce serveur. La clé de l'appareil est partagée par tous les serveurs auxquels l'appareil est appairé : elle reste donc jusqu'à l'effacement des données de l'app.

### 6.5 Compte Vigil (facultatif)

**État : absent de l'app.** Le compte Vigil en ligne a été retiré de l'app et du cœur Rust en 0.2.0 ; rien dans l'app ne se connecte ni ne synchronise, et le lien direct avec le téléphone (section 6.3) a remplacé la boîte aux lettres du compte. Il reste le module côté serveur (`Xdc.Modules.Vigil` dans xdc-api) et le design dans [account.md](account.md), conservés comme spécification et pour un éventuel retour. Les exigences ci-dessous décrivent ce design.

Le compte Vigil conserverait la même liste de serveurs sur tous les appareils d'un utilisateur et porterait la transmission du téléphone vers l'ordinateur sans réseau partagé. Le design complet se trouve dans [account.md](account.md).

| # | Exigence |
|---|---|
| A1 | Le compte est **facultatif** ; chaque fonctionnalité de Vigil fonctionne sans lui |
| A2 | Connexion avec **Google** (navigateur du système) ou le **compte X Delta Core** (e-mail, mot de passe et le code de validation en deux étapes s'il est activé). Aucun autre fournisseur |
| A3 | **Zéro connaissance :** la liste des serveurs est chiffrée sur les appareils avec une clé de coffre-fort que le serveur du compte ne voit jamais |
| A4 | Un nouvel appareil est **en attente** jusqu'à ce qu'un appareil de confiance l'approuve, après que l'utilisateur a comparé le même **code à 6 chiffres** sur les deux écrans |
| A5 | Le compte **ne donne jamais accès à un serveur** : chaque appareil garde son propre appairage Keel et sa propre clé, et les clés de Keel ne sont jamais synchronisées |
| A6 | Avec l'app ouverte, un téléphone **administrateur** sur un serveur le délègue aux ordinateurs du compte et l'envoie par la boîte aux lettres du compte ; les serveurs sur lesquels il n'est qu'opérateur apparaissent sur l'ordinateur comme « abrir no telemóvel para autorizar » |
| A7 | Révoquer un appareil du compte fait tourner la clé du coffre-fort ; perdre tous les appareils fait perdre le coffre-fort, et l'app avertit avant d'en commencer un nouveau, vide |

## 7. Tunnels

| Exigence | État |
|---|---|
| **Ouvrir Keel** obtient de Keel un lien à usage unique qui connecte l'utilisateur au tableau de bord (valable 60 s, usage unique). En 0.2.0, il ne s'ouvre que par le tunnel propre au serveur (nécessite Keel 0.9.2 ou plus récent) : un appareil administrateur ouvre d'abord le tunnel de 15 minutes ; un appareil opérateur ne peut pas l'ouvrir. Le lien s'ouvre dans le navigateur du système | v1 (`POST /api/vigil/v1/dashboard`, opérateur ; tunnel : administrateur) |
| **Tunnel d'accès temporaire à Keel** pour les serveurs joignables uniquement par le tunnel de Keel lui-même : 5 à 120 minutes, adresse et expiration renvoyées par Keel, fermeture anticipée possible | v1 (`POST` / `DELETE /api/vigil/v1/tunnel`, administrateur) |
| Chaque tunnel ouvert est visible sur la bande de l'encoche et dans le tiroir, avec son compte à rebours et un bouton *Fermer* | v1 (côté client) |
| Sur l'ordinateur, ports locaux uniquement sur `127.0.0.1`, jamais une autre interface | Exigence pour toute redirection locale |
| Tunnels vers d'autres destinations autorisées (site de préproduction, base de données, cache), avec la liste autorisée tenue dans Keel par serveur et un rôle minimal par destination | Nécessite le protocole v2 |
| Sur le téléphone, Keel s'ouvre dans une vue sécurisée intégrée à l'app, pas dans le navigateur du système | Nécessite le protocole v2 (le lien v1 est prévu pour un navigateur) |

## 8. Actions rapides

Toutes les actions sont **exécutées par Keel** ; Vigil ne fait que demander. Keel affiche et enregistre le résultat. Dans la colonne *Confirmation*, « Biométrie » est la cible : aujourd'hui, les actions qui existent demandent une simple boîte de dialogue de confirmation, et la biométrie par action est prévue. Le téléphone a aussi *Reiniciar projeto*, qui met en file d'attente dans Keel le redémarrage d'un projet (Keel 0.9.2) après une confirmation.

| Action | Ordinateur | Mobile | Rôle | Confirmation | État |
|---|:-:|:-:|---|---|---|
| Ouvrir Keel (panneau complet) | Oui | Oui | Opérateur | Biométrie | v1 |
| Ouvrir le tunnel d'accès à Keel | Oui | Limité | Administrateur | Biométrie + 2FA | v1 |
| Redémarrer un service systemd | Oui | Oui | Opérateur | Biométrie | Nécessite le protocole v2 |
| Redémarrer ou arrêter un conteneur Docker | Oui | Oui | Opérateur | Biométrie | Nécessite le protocole v2 |
| Journaux récents (200 lignes) | Oui | Oui | Opérateur | Aucune | Nécessite le protocole v2 |
| Sauvegarder maintenant | Oui | Oui | Opérateur | Biométrie | Nécessite le protocole v2 |
| Renouveler un certificat HTTPS | Oui | Oui | Opérateur | Biométrie | Nécessite le protocole v2 |
| Mode maintenance | Oui | Oui | Administrateur | Biométrie + 2FA | Nécessite le protocole v2 |
| Terminal | Oui | Non | Administrateur | Biométrie + 2FA | Nécessite le protocole v2 |
| Redémarrer le serveur | Oui | Oui | Administrateur | Biométrie + 2FA + saisie du nom du serveur | Nécessite le protocole v2 |

## 9. Rôles

Le rôle est choisi dans Keel au moment de l'offre d'appairage, et l'appareil peut y être révoqué à tout moment. Keel ne permet pas de changer le rôle d'un appareil appairé : pour le changer, révoquez l'appareil et appairez-le à nouveau.

| Capacité | Opérateur | Administrateur |
|---|:-:|:-:|
| Voir l'état, les métriques et les alertes | Oui | Oui |
| Ouvrir le tableau de bord de Keel (lien à usage unique) | Oui | Oui |
| Ouvrir et fermer le tunnel d'accès à Keel | Non | Oui |
| Déléguer un ordinateur | Non | Oui |
| Se désappairer | Oui | Oui |

La spécification décrit aussi un rôle **lecture seule** (état et alertes uniquement). Le protocole v1 n'a que opérateur et administrateur ; un rôle lecture seule nécessite le protocole v2.

## 10. Exigences non fonctionnelles

### Sécurité (d'abord)
- Appairage exactement comme à la section 6. Toute vérification qui échoue arrête le flux ; il n'existe pas de « continuer quand même ».
- Chaque requête après l'appairage porte `X-Vigil-Device`, `X-Vigil-Time`, `X-Vigil-Nonce` et une `X-Vigil-Signature` Ed25519 sur la méthode, le chemin, l'heure, le nonce et le hash du corps. Aucun jeton porteur.
- Réseau privé uniquement (P9) : Keel ne répond à Vigil que depuis des plages d'adresses privées. HTTPS lorsque le réseau le fournit (Tailscale Serve), sinon HTTP simple sur le réseau privé avec un avertissement visible ; aucune redirection suivie ; taille des réponses plafonnée.
- Les mots de passe et les codes 2FA transitent vers Keel et ne sont jamais conservés par Vigil.
- Conservé sur l'appareil, scellé par le coffre de clés de la plateforme : la clé de l'appareil et les serveurs appairés (adresse, clé de Keel épinglée, identifiant de l'appareil, rôle). Prévu : les préférences et un cache des métriques récentes. Jamais conservé : mots de passe, codes 2FA, contenu de fichiers, variables d'environnement, identifiants de bases de données.
- Verrouillage de l'app (implémenté sur les téléphones uniquement, pas sur l'ordinateur) : un code PIN dont la longueur minimale vient de Keel et, en option, la biométrie ; l'app se verrouille quand elle passe en arrière-plan, avec un délai croissant après des tentatives erronées. Prévu : la confirmation biométrique de chaque action et un délai de verrouillage configurable.
- Écrans masqués dans le sélecteur d'apps et captures d'écran bloquées sous Android (`FLAG_SECURE`) ; sauvegardes désactivées.
- Prévu : un appareil rooté ou jailbreaké reçoit un avertissement et, par défaut, ne peut pas exécuter d'actions d'administrateur.
- Chaque décision de confiance se trouve dans le cœur Rust partagé et est couverte par des tests et des vecteurs de vérification croisée avec Keel.

### Confidentialité
- Aucune mesure d'audience ni aucun suivi des données des serveurs. Les données des serveurs vont uniquement aux appareils de l'utilisateur.
- Mode démo pour toute capture d'écran ou présentation publique.

### Performance et calme
- Coût quasi nul au repos sur l'ordinateur : redessiner uniquement quand de nouvelles données arrivent.
- Métriques toutes les 2 s quand un tiroir ou une page de serveur est ouvert, toutes les 60 s en arrière-plan (cible ; l'API v1 est interrogée périodiquement, et il n'y a pas encore de synchronisation en arrière-plan).

### Accessibilité
- Chaque état est indiqué par la forme autant que par la couleur (point, carré, creux, petit point ; texte dans la légende).
- « Réduire les animations » transforme la transformation du tiroir en un fondu rapide et arrête les animations non essentielles.
- Accès au clavier au tiroir et à la barre de commandes sur l'ordinateur.

### Intégrité du code
- Chaque fichier source porte une ligne de signature `XDC-SIG` (`python scripts/sign.py`), vérifiée en CI. Les installeurs ne sont **pas** encore signés (ni certificat Windows ni compte Apple Developer), si bien que SmartScreen et Gatekeeper affichent un avertissement à la première installation ; les builds Android utilisent la clé de signature des secrets de la CI.
- Les **mises à jour** ne sont installées que si elles sont signées avec la clé de publication de X Delta Core épinglée dans l'app (épinglée depuis le 2026-12-08, donc les mises à jour dans l'app sont actives), jamais vers une version plus ancienne, et seulement après que chaque fichier a été vérifié par rapport au manifeste signé. L'utilisateur choisit quand installer, ou active l'installation automatique là où la plateforme le permet ; une mise à jour sur ordinateur qui ne démarre pas revient d'elle-même à la version précédente. Android utilise l'installateur du système ; les mises à jour iOS viendront de l'App Store ([architecture](architecture.md#updates)).

## 11. Alertes

Les règles d'alerte sont **évaluées par Keel**, elles ne dépendent donc pas de l'ouverture de Vigil. Valeurs par défaut de la spécification :

| Règle | Condition | Gravité |
|---|---|---|
| Serveur sans contact | Aucun contact pendant 90 s | Critique |
| Service arrêté | Un service surveillé est inactif | Critique |
| Site hors ligne | Un site publié ne répond pas 3 fois de suite | Critique |
| Disque presque plein | Au-dessus de 90 % pendant 10 min | Haute |
| Mémoire épuisée | Au-dessus de 95 % pendant 5 min | Haute |
| Certificat qui expire | Moins de 7 jours | Haute |
| Sauvegarde échouée | La dernière sauvegarde a échoué ou date de plus de 26 h | Moyenne |
| CPU élevé | Au-dessus de 90 % pendant 15 min | Moyenne |
| Keel pas à jour | Plus de 2 versions de retard | Basse |

En v1, Vigil lit les alertes récentes avec `GET /api/vigil/v1/alerts`. La livraison push (chiffrée de bout en bout, via un relais) ainsi que l'acquittement ou la mise en sourdine d'une alerte depuis Vigil **nécessitent le protocole v2**. Un horaire « ne pas déranger » avec une exception pour les alertes critiques est un réglage côté client.

## 12. Indicateurs de réussite

Cibles tirées de la spécification. Ce sont des objectifs à mesurer une fois l'app en fonctionnement, pas des résultats.

| Indicateur | Cible |
|---|---|
| Du code QR au premier graphique | Moins de 60 s |
| Alerte critique sur l'appareil après sa détection par Keel | Moins de 10 s (nécessite le push, v2) |
| Ouverture de Keel depuis l'ordinateur | Moins de 3 s |
| Ports ouverts sur les serveurs à cause de Vigil | Zéro |
| Actions exécutées sans confirmation ni trace d'audit | Zéro |

## 13. Étapes

Adaptées du plan de livraison de la spécification à la pile choisie (Flutter et un cœur Rust partagé). Chaque étape se termine par une vérification qui peut être démontrée. État en 0.2.0 : l'étape 0 est terminée ; les étapes 1 et 3 sont en grande partie construites (Windows fonctionne ; l'app Android est compilée et attend un test sur un vrai téléphone) ; l'étape 2 est écrite mais n'a jamais été lancée sur un Mac ; les étapes 4 à 7 ne sont pas commencées.

| Étape | Livre | Terminée quand |
|---|---|---|
| **0 · Cœur et protocole** | `vigil-core` (QR, appairage, clés, requêtes signées, client Keel), vecteurs de vérification croisée, module Vigil de Keel | Un appareil s'appaire avec un serveur Keel de test et lit son résumé, et le journal d'audit de Keel le montre |
| **1 · Android** | App pour téléphone : appairage par code QR, Flotte, Alertes, Paramètres, coffre de clés, verrouillage de l'app par code PIN et biométrie, lien avec les ordinateurs de l'utilisateur | Appairer un serveur depuis le téléphone et ouvrir Keel depuis celui-ci |
| **2 · macOS** | Bande de l'encoche, légende, tiroir avec anneaux, page du serveur, élément et panneau de la barre des menus, lien avec le téléphone | Ouvrir le Keel d'un serveur distant en 2 clics, sans aucun port ouvert sur celui-ci |
| **3 · Windows** | Capsule, légende, tiroir, menu de la zone de notification, Windows Hello | Parité avec macOS |
| **4 · Revue de sécurité** | Revue de sécurité externe et test d'intrusion du protocole et des apps | Aucun constat critique ou élevé ouvert |
| **5 · Protocole v2** | Relais pour les serveurs sans adresse publique, push chiffré, actions rapides au-delà de la v1, rôle lecture seule, réponses signées | Convenu et implémenté dans Vigil et Keel ensemble |
| **6 · iOS** | App iOS et widgets | Parité avec Android |
| **7 · Agent Vigil** | Agent pour les Mac et PC sans Keel | Appairer un ordinateur de travail et voir ses métriques |

## 14. Risques et décisions ouvertes

| Sujet | Risque ou question | Réponse actuelle |
|---|---|---|
| Encoche sur macOS | Apple n'a pas d'API officielle pour l'encoche | La propre fenêtre sans bordure de l'app au-dessus de la barre des menus, placée à l'aide des zones supérieures auxiliaires de l'écran, qui laisse passer les clics en dehors de la bande ; une capsule sur les écrans sans encoche |
| Ed25519 et coffres de clés matériels | La Secure Enclave ne signe qu'en P-256 ; Ed25519 dans Android Keystore dépend de l'appareil | La graine Ed25519 est scellée par le coffre de clés de la plateforme et utilisée uniquement dans le cœur Rust pour signer (voir l'[architecture](architecture.md#keys-and-keystores)) |
| Lien avec l'ordinateur sans réseau partagé | Le lien téléphone-ordinateur exige que les deux appareils se joignent, en pratique sur le même réseau Tailscale | Le contrat 6.1 couvre la délégation ; la boîte aux lettres du compte qui la porterait ailleurs n'est pas dans l'app ; un ordinateur sans téléphone peut s'appairer avec un code de Keel |
| Authenticité des réponses après l'appairage | La v1 signe les requêtes, pas les réponses ; les réponses reposent sur TLS | Proposé pour la v2 : Keel signe les réponses avec sa clé d'identité |
| Panneaux auto-signés | Un panneau avec un certificat auto-signé ne peut pas être joint | Option pour la v2 : inclure un hash de la clé TLS dans le code QR |
| Validation par les magasins d'apps | Les apps avec un terminal et des tunnels peuvent être contestées | Terminal sur l'ordinateur uniquement ; sur iOS, tunnels uniquement pour la vue Keel intégrée à l'app |
| Perte d'accès | L'utilisateur perd le seul appareil appairé et le mot de passe | Keel reste accessible dans le navigateur ; la récupération se fait là |

<img src="../assets/v1/footer-fr.svg" width="100%" alt="XDC Vigil, par X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
