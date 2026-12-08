<p align="right">
<a href="../design-system.md"><img src="../assets/v1/lang-en.svg" height="30" alt="English"/></a>
<a href="../pt-PT/design-system.md"><img src="../assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="../pt-BR/design-system.md"><img src="../assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="../es/design-system.md"><img src="../assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<img src="../assets/v1/lang-fr-on.svg" height="30" alt="Français (cette page)"/>
<a href="../de/design-system.md"><img src="../assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="../assets/v1/page-design-fr.svg" width="100%" alt="XDC Vigil · Design system — jetons et composants. Couleur, typo, espacement, mouvement, encoche, anneaux, photos des machines."/>

# Vigil · Design system

Vigil partage l'identité de [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) et de xdeltacore.com : un graphite presque noir, un texte ivoire et l'or comme unique accent. Il y ajoute ce dont une app de surveillance a besoin : un ensemble d'états calme, l'encoche, l'anneau du serveur et une photo pour chaque machine. Ce document est la référence pour le thème Flutter (`app/lib/theme.dart`) et les coques natives (`native/`). Les [exigences produit](prd.md) disent ce que fait chaque écran.

**Le calme est la règle.** Gris quand tout va bien. La couleur n'apparaît que quand quelque chose a besoin de l'utilisateur, et rien ne bouge ni ne clignote sans raison.

Là où l'app ne suit pas encore une partie de ce document, la section [Dans l'app aujourd'hui](#in-the-app-today) le signale.

## Couleur

<img src="../assets/v1/ds-palette-fr.svg" width="100%" alt="Jetons de couleur de Vigil : surfaces, texte et accent or, et les cinq états."/>

### Sombre (par défaut)

La deuxième colonne est la constante de `VigilColors` (`app/lib/theme.dart`) ; un tiret signifie que l'app n'utilise pas encore le jeton.

| Jeton | `VigilColors` | Valeur | Usage |
|---|---|---|---|
| `bg` | `background` | `#07090A` | Fond de la fenêtre et de l'app |
| `surface` | `surface` | `#0D1113` | Cartes, feuilles, boutons secondaires, panneaux d'information |
| `surface-2` | `surface2` | `#12171A` | Cartes surélevées, champs de saisie, l'écran derrière l'encoche dans les illustrations |
| `line` | `line` | `#1E2529` | Bordures, séparateurs, grille des graphiques, pistes des anneaux dans l'app |
| `line-strong` | `line2` | `#2B3338` | Bordures des boutons secondaires, cases du code d'appairage |
| `notch` | `notch` | `#000000` | La bande de l'encoche, la capsule et le tiroir. Toujours noir pur, dans tous les thèmes, pour se fondre avec l'encoche matérielle |
| `text` | `text` | `#ECEFEC` | Texte principal |
| `ivory` | `ivory` | `#C9CED0` | L'anneau de la mémoire |
| `text-soft` | (littéral dans `InfoPanel`) | `#C6CCC8` | Texte courant sur les cartes et les panneaux d'information |
| `text-2` | `muted` | `#8C9699` | Texte secondaire, symboles au repos |
| `gold` | `gold` | `#DFBD72` | Accent : bouton principal, libellés d'étape, anneau du CPU, liens, progression, anneau de focus |
| `gold-light` | - | `#F0D69F` | Texte or sur surfaces sombres, mises en valeur (visuels de la documentation) |
| `gold-deep` | - | `#A58D62` | Extrémités de dégradés, libellés or discrets (visuels de la documentation) |
| `on-gold` | `goldInk` | `#14110A` | Texte sur un fond or |

### États

| Jeton | `VigilColors` | Sombre | Clair (prévu) | Signification |
|---|---|---|---|---|
| `ok` | `ok` | `#9DC9B2` sauge | `#087A52` | Opérationnel ; l'anneau du disque |
| `warn` | `warn` | `#E7B75F` ambre | `#8F5F00` | Avertissement : disque, mémoire, certificat qui expire. Remplace toute couleur d'anneau à partir de 85 % |
| `crit` | `critical` | `#F4AFA3` corail | `#B3412F` | Critique : service arrêté, site hors ligne, serveur injoignable |
| `maint` | `maintenance` | `#8FA8C8` bleu ardoise | `#3F6390` | Maintenance, alertes en sourdine |
| `idle` | `muted` | `#8C9699` | `#5D6678` | Tout va bien sur l'encoche : les symboles sont gris, pas verts. Aussi « pas de contact » (creux) |

La bande de l'encoche macOS (`native/macos/NotchPanel.swift`) reprend ces valeurs en Swift : `idle` `#8C9699` pour « ok » et « inconnu », `warn` `#E7B75F`, `crit` `#F4AFA3`, et `gold` `#DFBD72` pour l'anneau de la flotte.

Sur l'encoche, **tout va bien, c'est gris**. Le vert sert pour « opérationnel » sur les pages et les pastilles, jamais comme signal permanent sur la bande.

### Clair (prévu)

L'app ne livre aujourd'hui que le thème sombre (`vigilTheme()` est construit avec `Brightness.dark`). Voici les valeurs du thème clair quand il sera ajouté : en option sur le téléphone, et sur l'ordinateur selon le système. La bande de l'encoche, la capsule et le tiroir restent noirs dans tous les thèmes.

| Jeton | Valeur | Origine |
|---|---|---|
| `bg` | `#F2F4F7` | Thème clair de Keel |
| `surface` | `#FFFFFF` | |
| `surface-2` | `#F7F8FA` | |
| `line` | `#DDE2E7` | |
| `text` | `#12171A` | |
| `text-2` | `#5D6678` | Texte secondaire clair de Keel |
| `gold` | `#8A6A2C` | Accent X Delta Core de Keel en mode clair |
| `on-gold` | `#FFFFFF` | |

### Contraste

Vérifié avec la formule WCAG 2.1 sur chaque fond où la couleur est dessinée. Chaque couleur de texte, d'icône et d'état ci-dessus atteint au moins **4.5:1** (WCAG AA pour le texte normal ; 3:1 est le seuil pour le grand texte et les icônes).

| Paire (sombre) | Rapport |
|---|---|
| `text` sur `bg` / `surface` / `surface-2` | 17.22 / 16.38 / 15.58 |
| `text-soft` sur `surface` | 11.63 |
| `text-2` sur `bg` / `surface` / `surface-2` / `notch` | 6.59 / 6.27 / 5.96 / 6.94 |
| `gold` sur `bg` / `surface` / `notch` | 11.08 / 10.54 / 11.66 |
| `gold-deep` sur `surface` / `surface-2` | 5.95 / 5.66 |
| `on-gold` sur `gold` | 10.46 |
| `ok` / `warn` / `crit` / `maint` sur `surface` | 10.33 / 10.24 / 10.40 / 7.77 |
| `ok` / `warn` / `crit` sur `notch` | 11.43 / 11.34 / 11.51 |
| Texte d'une pastille d'état sur son propre fond à 10 % (`ok` / `warn` / `crit` / `maint`) | 8.72 / 8.61 / 8.75 / 6.74 |

| Paire (clair, prévu) | Rapport |
|---|---|
| `text` sur `bg` / `surface` | 16.38 / 18.05 |
| `text-2` sur `bg` / `surface` / `surface-2` | 5.24 / 5.77 / 5.43 |
| `gold` sur `bg` / `surface` (le plus bas du thème clair) | 4.56 / 5.03 |
| `on-gold` (`#FFFFFF`) sur `gold` | 5.03 |
| `ok` / `warn` / `crit` / `maint` sur `bg` | 4.87 / 5.01 / 5.13 / 5.61 |

`line` et `line-strong` sont décoratifs (1.2:1 à 1.6:1) : aucune information ne doit dépendre d'eux seuls. La valeur d'un anneau est portée par son arc coloré et le nombre en dessous, pas par la piste ; un bouton est identifié par son libellé, pas par sa bordure.

Le texte des boutons désactivés utilise `text-2` (`disabledForegroundColor` dans le thème `OutlinedButton` de l'app), 6.59:1 sur `bg`. La valeur par défaut de Flutter, 38 % de `text`, n'atteint qu'environ 3.2:1 et n'est pas utilisée.

## Typographie

<img src="../assets/v1/ds-type-fr.svg" width="100%" alt="Typographie de Vigil : Manrope pour l'interface, Fraunces italique pour les mots mis en valeur, JetBrains Mono pour les valeurs techniques, et l'échelle des tailles."/>

| Famille | Usage | Graisses |
|---|---|---|
| **Manrope** | Tout dans l'interface | 800 titres, 700 libellés et boutons, 600 secondaire, 400 texte courant |
| **Fraunces italique** | Un mot mis en valeur dans un titre, en or (« Chaque machine, *un anneau* »). Jamais pour le texte courant | 500 |
| **JetBrains Mono** | Valeurs techniques : pourcentages, IP, versions, ports, le code d'appairage, comptes à rebours | 600, 400 |

| Niveau | Taille / interligne | Usage |
|---|---|---|
| Display | 34 / 40 | Titres de fenêtre, la phrase de la flotte sur le téléphone |
| Title | 28 / 34 | Titres de page |
| Heading | 20 / 26 | Nom de la machine sur sa page, titres de carte |
| Body | 15 / 22 | Texte |
| Caption | 13 / 18 | Légendes, cellules de tableau, lignes de la légende de l'encoche |
| Kicker | 11.5 / 14, majuscules, interlettrage 2.6 px, 700 | Libellés de section et d'étape au-dessus des titres (`Eyebrow` dans l'app) |

Rien de plus petit que **11 px**. Les nombres dans les tableaux et les anneaux utilisent des chiffres tabulaires.

Les trois familles sont utilisées aujourd'hui dans les visuels de la documentation. L'app ne les embarque pas encore : elle utilise la police par défaut de la plateforme et la famille générique `monospace`, avec les graisses et les tailles ci-dessus.

## Espacement, rayon, taille

| Jeton | Valeurs |
|---|---|
| Espace (base 4 px) | `4` `8` `12` `16` `20` `24` `32` `48` |
| Rayon | `6` pastilles dans les lignes · `12` contrôles, tuiles, coins inférieurs de la bande de l'encoche · `14` panneaux d'information, lignes de liste, cases du code d'appairage · `16` boutons dans l'app, cartes · `20` fenêtres et grandes cartes (la `Card` de l'app) · `28` coins inférieurs du tiroir · `pill` interrupteurs, pastilles d'état |
| Hauteur des contrôles | `28` compact · `36` par défaut · `44` tactile (cible tactile minimale sur le téléphone et sur les écrans tactiles) · `54` boutons pleine largeur sur le téléphone |
| Bande de l'encoche | Aussi haute que l'encoche matérielle (32 px pour la capsule sur les écrans qui n'en ont pas) ; chaque machine, une photo de 18 px et une marque d'état de 9 px, espacées de 6 px |
| Icônes | 16 px avec un trait de 1.6 px, extrémités et jonctions arrondies |

## Mouvement

| Jeton | Valeur | Usage |
|---|---|---|
| `ease` | `cubic-bezier(.2, .7, .2, 1)` | Par défaut pour chaque transition |
| `spring-open` | environ 320 ms, léger dépassement | Le tiroir qui s'ouvre depuis l'encoche ; Complet et Léger qui se transforment l'un en l'autre |
| `fast` | 150 ms | Survol, appui, changement d'onglet |
| `ring-draw` | 1.2 à 1.6 s, `ease` | Les anneaux se dessinent au premier affichage ; les mises à jour suivantes s'animent vers la nouvelle valeur en 700 ms |
| `warn-hold` | 4 s | Durée pendant laquelle la bande affiche la raison d'un nouvel avertissement |
| `crit-pulse` | 1.1 s dans chaque sens, accélération et décélération | Un glyphe critique passe en fondu entre l'opacité pleine et 45 % jusqu'à ce qu'il soit vu (`NotchPanel.swift`, `StatusDot`) |

Avec **réduire les animations** activé : le tiroir et le sélecteur Complet / Léger deviennent un fondu de 150 ms, les anneaux apparaissent directement à leur valeur, et le glyphe critique cesse de pulser et reste entièrement corail (la bande de l'encoche lit déjà le réglage du système). Les graphiques se mettent à jour sans glisser.

## Composants

<img src="../assets/v1/ds-components-fr.svg" width="100%" alt="Composants de Vigil : glyphes de l'encoche, l'anneau du serveur, la bande de l'encoche, les boutons et les pastilles d'état."/>

### Glyphes de l'encoche

| Glyphe | Signifie | Dans la bande de l'encoche aujourd'hui |
|---|---|---|
| Photo ronde du type de la machine, 18 px, avec un anneau de 1.2 px dans la couleur de l'état, suivie, 3 px plus loin, de sa marque d'état | Un serveur | Oui ; la photo passe à 55 % d'opacité quand il est sans contact |
| Marque d'état, boîte de 9 px : point plein (7 px) | Tout va bien, en `idle` | Oui |
| Marque d'état : triangle | Avertissement, en `warn` | Oui |
| Marque d'état : losange, pulsant | Critique, en `crit` | Oui |
| Marque d'état : point creux (7 px, trait de 1.2 px) | Sans contact, en `idle` | Oui |
| Carré arrondi, 6 px | Un site publié (réponse HTTP et certificat) | Prévu |
| Petit point, 3.6 px | En maintenance, alertes en sourdine | Prévu |
| Cadenas or + compte à rebours (mono) | Un tunnel ouvert et le temps restant | Prévu |
| Petit anneau, 11 px, trait de 1.6 px | Disponibilité de la flotte sur 30 jours | Dessiné en `gold` à une valeur fixe ; pas encore alimenté par des données |

La **forme** du glyphe dit ce qu'il est et sa **couleur** dit comment il va (`idle`, `warn`, `crit`, `maint`), de sorte qu'un état n'est jamais indiqué par la couleur seule. La légende au survol reprend chaque glyphe avec le nom et l'état en toutes lettres. Les marques d'état respectent cette règle : chaque état a sa propre forme en plus de sa couleur (`StateMark` dans `native/macos/NotchPanel.swift` ; les mêmes formes sont le `StatusDot` de l'app dans `app/lib/widgets/rings.dart`, dessiné dans une boîte 1.35 fois sa taille, qui donne aussi l'état en toutes lettres aux lecteurs d'écran). Si une photo manque dans le build, la marque d'état s'affiche seule. La bande macOS avec ces marques n'a pas encore été compilée ; il faut un Mac.

### Bande de l'encoche, légende et tiroir

- **Bande :** noir `notch`, qui prolonge l'encoche matérielle des deux côtés (110 px de chaque côté) avec des coins inférieurs arrondis de 12 px ; glyphes à gauche, tunnels et anneau de la flotte à droite. Sur les écrans sans encoche, le même contenu dans une capsule noire de 260 sur 32 px, centrée en haut. Sous Windows, la capsule est prévue ; aujourd'hui, il y a une icône dans la zone de notification.
- **Légende (prévue) :** descend au survol ; une ligne par glyphe (glyphe, nom en 700, « · état » dans la couleur de l'état) ; pied « Clic pour ouvrir · clic droit pour les Paramètres ».
- **Tiroir (prévu) :** noir `notch`, bordure `line` de 1 px, coins inférieurs de 28 px. En-tête avec le résumé de la flotte et le sélecteur Complet / Léger ; anneaux ; en mode Complet, indicateurs et cartes ; barre de commandes ; légende des anneaux.

### Anneau du serveur

<img src="../assets/v1/screen-ring-fr.svg" width="100%" alt="Le tiroir de la flotte avec les anneaux des serveurs (illustration de concept avec des données de démonstration)."/>

- Trois anneaux concentriques, de l'extérieur vers l'intérieur : **disque** (`ok` sauge), **mémoire** (`ivory`), **CPU** (`gold`). Chacun commence à midi et tourne dans le sens des aiguilles d'une montre.
- Tout anneau à **85 % ou plus devient `warn` ambre**. Une machine critique ou sans contact affiche un traitement `crit` ou creux sur sa photo et dans son libellé ; les anneaux continuent d'afficher les dernières valeurs connues.
- Piste : `line` dans l'app (les illustrations de la documentation la dessinent en `line-strong` à 55 % d'opacité). Extrémités arrondies sur l'arc de valeur.
- Tailles dans l'app (`ServerRings`) : une boîte carrée, 132 px par défaut ; trait de 4.5 % de la boîte ; chaque anneau 1.7 trait à l'intérieur du précédent ; la photo de la machine, recadrée en cercle, fait 56 % de la largeur de la boîte. Les illustrations utilisent un rayon de 46 avec un trait de 4.6 px pour les petits anneaux et un rayon de 70 avec 6 px pour la machine qui demande de l'attention.
- La **photo de la machine** est au centre. Sous l'anneau : nom (700), système (`text-2`), les trois valeurs en mono, et la raison d'un avertissement en `warn`.

### Photos des machines

Chaque machine est affichée avec une **photo de son type**, le `server.hardware.kind` que Keel transmet : `mac-mini`, `mac-studio`, `mac-pro`, `imac`, `macbook`, `laptop`, `desktop`, `mini-pc`, `raspberry-pi`, `nas`, `vps`, `cloud`, `container`, `phone`, et `unknown` pour tout le reste. Keel détecte le type et un administrateur peut le corriger dans Keel ; Vigil n'a pas de sélecteur propre. Les photos se trouvent dans `app/assets/servers/<kind>.jpg`, 1200 px de large, sans métadonnées, issues d'Unsplash sous la licence Unsplash (crédits dans `app/assets/servers/CREDITS.md`). `vps`, `container` et `cloud` montrent un centre de données, puisque la vraie machine ne peut pas être vue.

- La photo est la même pour tous les états ; l'état est porté par l'anneau et le libellé qui l'entourent.
- Elle est recadrée en cercle dans les anneaux et dans la bande de l'encoche, ou en rectangle de rayon 14 ailleurs, et décodée à la taille à laquelle elle est affichée.
- À côté, une ligne nomme la machine : le type et le fournisseur, ou le fabricant et le modèle (« VPS · Hetzner », « Mac mini · Macmini9,1 »).
- Si une photo ne peut pas être chargée, une forme de couleur `line` de la même taille prend sa place.

<img src="../assets/v1/ds-devices-fr.svg" width="100%" alt="Bibliothèque d'images des machines : portable, Mac mini, ordinateur de bureau, serveur en rack, VPS et carte."/>

Les visuels de la documentation n'intègrent pas les photos : ils utilisent à la place six dessins au trait d'une seule couleur (portable, Mac mini, ordinateur de bureau, serveur en rack, VPS, carte), trait de 1.4 px, extrémités et jonctions arrondies, `gold`, ou `warn` quand la machine a un avertissement.

### Cartes et tuiles

- **Carte :** `surface`, `line` de 1 px, rayon 20 (le `CardTheme` de l'app), sans élévation. Marge intérieure de 18 à 24.
- **Panneau d'information :** `surface`, `line` de 1 px, rayon 14, marge intérieure 14 ; une icône de 18 px dans une couleur d'état et un texte `text-soft` de 12.5 px (`InfoPanel`).
- **Tuile d'indicateur :** `surface`, rayon 12 ; libellé en caption 700 `text-2`, qualificatif (« 30 j », « aujourd'hui ») en `gold-deep`, valeur en heading 800. Une valeur dans une couleur d'état uniquement quand elle demande de l'attention.
- **Étiquette concept et démo :** une pilule or « CONCEPT · DONNÉES DE DÉMO » sur chaque illustration et en mode démo.

### Boutons

| Type | Apparence | Usage |
|---|---|---|
| Principal | Fond `gold`, texte `on-gold` 15 px 800, rayon 16, 54 px de haut et pleine largeur sur le téléphone (`FilledButton`) | Un par vue : **Ouvrir Keel**, **Continuer**, **Appairer** |
| Secondaire | Fond `surface`, bordure `line-strong`, `text` 15 px 700, même forme (`OutlinedButton`) | Tunnel…, Terminal, Annuler |
| Discret | Texte seul, `gold` (ou `text-2` pour « ‹ Flotte ») | « ‹ Flotte », liens |
| Destructif | Apparence secondaire avec texte `crit` ; jamais le focus par défaut. Dans les boîtes de dialogue, un bouton texte en `crit` (10.40:1 sur `surface`) | Redémarrer le serveur, Révoquer, Retirer (désappairer) |

Sur l'ordinateur, les boutons compacts sont des pilules de 36 px de haut, comme dans les illustrations.

Dans une confirmation destructive, le focus commence sur **Annuler**, pour qu'un appui involontaire sur Entrée ne confirme pas.

### Pastilles d'état

Pilule de 20 px de haut, texte 10.5 px 700 avec un interlettrage de 0.8 px, couleur de l'état à 10 % en fond et 35 % en bordure : **Opérationnel**, **Avertissement**, **Critique**, **Maintenance**.

### Onglets et interrupteurs

Onglets en pilule : l'onglet actif en texte `gold` sur un fond or à 14 % avec une bordure or à 40 % ; les onglets inactifs en `text-2`. Les sélecteurs Complet / Léger et de période (24 h · 7 j · 30 j) utilisent le même aspect segmenté.

### Code d'appairage

Le code à 6 chiffres est affiché en deux groupes de trois. Dans l'app (`pair_screen.dart`), chaque chiffre a sa propre case : 46 sur 62 px, fond `surface`, bordure `line-strong`, rayon 14, le chiffre en mono 28 px 500 en `text`, avec un écart de 14 px entre les groupes et la consigne au-dessus : comparer le code avec celui affiché dans Keel, puis approuver là-bas. Les illustrations montrent l'aspect prévu : `042 917` en JetBrains Mono 600, `gold`, dans une seule carte avec une bordure or.

### Compte Vigil, approbation des appareils et code de l'ordinateur

Trois écrans ajoutés avec le compte facultatif et le code de l'ordinateur (`account_screen.dart`, `desktop_code_screen.dart`). Ils utilisent les mêmes jetons et composants que le reste de l'app ; ce qui leur est propre :

- **Code du compte (`SasCode`).** Le code à 6 chiffres que le nouvel appareil et l'appareil qui approuve affichent tous deux, sur une ligne en deux groupes (`123 456`), mono 44 px 800, `gold`, interlettrage 6 (10.54:1 sur `surface`). En dessous, une seule consigne : vérifier que l'autre appareil affiche exactement le même code avant d'approuver là-bas. L'appareil qui approuve propose **Os códigos são iguais · Aprovar** (les codes sont identiques · approuver ; principal) et **Recusar** (refuser ; secondaire). Le code d'appairage Keel garde les chiffres en cases décrits plus haut, car l'utilisateur le compare avec l'écran de Keel, pas avec un autre appareil Vigil.
- **Boutons de connexion.** Le bouton Google suit le bouton sombre de Google lui-même : fond `#131314`, bordure `#8E918F`, texte `#E3E3E3` 16 px 600 (14.47:1), le logo Google en quatre couleurs, la hauteur de 54 px et le rayon 16 de l'app. Le bouton X Delta Core est un bouton secondaire. Il n'y a pas d'autre fournisseur.
- **Icône du compte** dans la barre d'app de la liste des serveurs, avec une pastille `gold` quand un nouvel appareil attend d'être approuvé.
- **État de la synchronisation :** une carte avec une icône de nuage en `ok` (synchronisé, avec l'heure) ou `warn` (pas encore synchronisé).
- **Sur d'autres appareils :** sous les serveurs appairés, un kicker « Noutros dispositivos » (sur d'autres appareils) et une ligne par serveur détenu uniquement par d'autres appareils du compte : une icône de serveur en `text-2`, le nom, « host · em <devices> » et un cadenas. Sur un ordinateur, la ligne ajoute « a chegar do telemóvel » (en route depuis le téléphone) quand le téléphone est administrateur, ou « abrir no telemóvel para autorizar » (ouvrir sur le téléphone pour autoriser) quand il ne l'est pas. Ces lignes n'ont pas d'état et ne font rien quand on les touche.
- **Livraisons aux ordinateurs** (téléphone) : une ligne par serveur et par ordinateur, avec une icône d'état : coche en `ok` (livré), horloge en `gold` (en attente), blocage en `text-2` (opérateur uniquement), erreur en `crit` (échec), et la raison en toutes lettres.
- **Écran du code de l'ordinateur :** kicker, titre, les étapes pour créer le code dans Keel, un champ de texte pour le code (`vigil://pair?...`) avec un bouton **Colar** (coller), le nom de l'appareil, et **Continuar** (continuer) ; puis le code d'appairage Keel décrit plus haut pendant l'attente de l'approbation de Keel ; puis « Servidor adicionado. » (serveur ajouté) avec une note indiquant que cet ordinateur ne peut pas autoriser d'autres appareils.
- **Avertissements :** un panneau d'information en `warn` (perdre tous les appareils fait perdre la liste chiffrée) ; les actions destructives du compte (retirer un appareil, supprimer le compte, repartir de zéro) utilisent un texte `crit` et une boîte de dialogue de confirmation.

### Confirmation

Prévu : une feuille intégrée dans le tiroir ou une feuille en bas de l'écran sur le téléphone : ce qui va se passer (« Redémarrer nginx sur prod-web-01 ? »), où c'est enregistré (« C'est inscrit au journal d'audit de Keel »), puis l'invite biométrique. Les actions critiques ajoutent le code 2FA et, pour redémarrer un serveur, la saisie de son nom. Aujourd'hui, l'app demande une boîte de dialogue de confirmation avant de désappairer un serveur et avant les actions destructives du compte.

## Iconographie

Icônes de 16 px avec un trait de 1.6 px aux extrémités arrondies, centrées, en `gold` ou dans la couleur du texte courant : QR, téléphone, portable, bouclier, cadenas, clé, grille, coche, serveur, document, œil. Aucune icône pleine, sauf le logo X Delta Core.

## Rédaction

- Des phrases courtes et simples. Dire ce qui s'est passé et quoi faire : « api-eu-01 · disque 86 % », pas « Seuil d'utilisation du disque dépassé ».
- La flotte en une phrase : « Tout va bien, sauf api-eu-01 avec le disque à 86 %. »
- Nommer l'endroit où une action est enregistrée : « C'est inscrit au journal d'audit de Keel. »
- Pas de points d'exclamation, pas d'emojis.

<a name="in-the-app-today"></a>
## Dans l'app aujourd'hui

La version 0.1.0 suit exactement les jetons de couleur (`app/lib/theme.dart` et `native/macos/NotchPanel.swift` contiennent les valeurs des tableaux ci-dessus). Ces parties de ce document ne sont pas encore construites :

- le thème clair (l'app est uniquement sombre) ;
- les polices Manrope, Fraunces et JetBrains Mono (l'app utilise la police de la plateforme et `monospace`) ;
- le tiroir de la flotte, les onglets et interrupteurs, les pastilles d'état, les tuiles d'indicateur et la feuille de confirmation ;
- dans la bande de l'encoche : la légende au survol, les glyphes de site, de maintenance et de tunnel, et les données en direct pour l'anneau de la flotte ;
- la capsule Windows (Windows a une icône dans la zone de notification) ;
- l'état `maint`, qui est défini mais pas encore affiché nulle part.

Corrections d'accessibilité déjà présentes dans l'app : le texte des boutons désactivés en `text-2` (6.59:1 au lieu d'environ 3.2:1), le bouton destructif de la boîte de dialogue de désappairage en `crit`, et une forme pour chaque état (point, triangle, losange, point creux) dans la bande de l'encoche et les marques d'état de l'app, pour qu'aucun état ne soit indiqué par la couleur seule.

## Origine des visuels

Les planches de cette page et chaque image du README sont générées par `docs/assets/tools/build_docs_assets.py` à partir des mêmes valeurs que celles listées ici (voir `docs/assets/tools/xdc_style.py`), dans chaque langue de la documentation. Quand un jeton change, modifiez-le dans `xdc_style.py`, dans `app/lib/theme.dart` et dans `native/macos/NotchPanel.swift` en même temps.

<img src="../assets/v1/footer-fr.svg" width="100%" alt="XDC Vigil, par X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
