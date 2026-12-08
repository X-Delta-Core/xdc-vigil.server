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

## Marque

<img src="../assets/v1/ds-brand-fr.svg" width="100%" alt="L'emblème de XDC Vigil, un œil dont la pupille est une pile de serveurs à deux unités : or sur presque noir, or foncé sur ivoire, sa zone de protection, et l'emblème à 64, 32, 24 et 16 px."/>

**L'emblème** est un œil dont la pupille est une pile de serveurs à deux unités, chaque unité avec son voyant d'état : veiller sur les serveurs. Il est dessiné dans le dégradé or de X Delta Core (`#F3DFA9` → `#CFA95F` → `#9A7532`). La source est `docs/assets/brand/vigil-mark.svg` : des tracés faits uniquement de lignes droites et d'arcs de cercle, de sorte qu'il peut être rendu sans bibliothèque SVG.

| Fichier | Usage |
|---|---|
| `vigil-mark.svg` | L'emblème sur fond transparent (maître) |
| `vigil-mark-dark.svg` | Sur `#07090A`, dégradé or |
| `vigil-mark-light.svg` | Sur ivoire `#F4F1EA`, or foncé uni `#8A6420` (4.74:1) |
| `vigil-logo.svg`, `vigil-logo-dark.svg`, `vigil-logo-light.svg` | L'emblème et le mot « Vigil » en Fraunces italique 500 |

- **Zone de protection :** la marge propre du fichier maître, 152 unités sur 1024 (environ 15 %) de chaque côté de l'œil. Gardez-la libre de texte et d'autres formes ; sur une tuile d'icône d'app, l'emblème se place à l'intérieur de cette marge.
- **Taille minimale :** 16 px (la plus petite icône Windows). À 24 px et en dessous, le script d'icônes dessine l'œil 18 % plus grand pour que la pupille reste visible.
- **Couleur :** le dégradé or sur fond sombre (son arrêt le plus foncé est à 4.72:1 sur `bg`) ; `#8A6420` uni sur fond clair. Ne le recolorez pas dans une couleur d'état, et ne le dessinez pas sur une photo.
- **Où il est généré :** `python tools/app_icons.py` produit toutes les variantes à partir de `vigil-mark.svg` : les SVG sombre et clair, les PNG de l'en-tête dans l'app, le `.ico` Windows (de 16 à 256 px, utilisé aussi par la zone de notification et l'installeur), les icônes d'app macOS et iOS, l'icône du volume DMG, l'image de lancement iOS et le lanceur et l'écran de démarrage Android. Modifiez le SVG maître, puis exécutez le script. Les cartes de la documentation dessinent les mêmes tracés (`docs/assets/tools/build_docs_assets.py`).
- **XDC Vigil et X Delta Core :** l'emblème de Vigil identifie l'app ; le logo X Delta Core reste sur les pages propres à X Delta Core.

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

La bande et le tiroir de bureau (`app/lib/desktop/notch_style.dart`) utilisent les mêmes valeurs d'état et ajoutent quelques surfaces sombres qui leur sont propres :

| Jeton | `NotchColors` | Valeur | Usage |
|---|---|---|---|
| `notch-border` | `border` | `#1A2024` | Bordure de la légende, du tiroir et du tiroir de la capsule |
| `notch-card` | `card` | `#0B0E10` | Cartes dans le tiroir et la page du serveur |
| `notch-divider` | `divider` | `#14191C` | Séparateurs dans le tiroir |
| `notch-row` | `rowLine` | `#12171A` | Lignes entre les rangées de tableau (Análise) |
| `notch-dim` | `dim` | `#5E686C` | Indications et touches : le pied de la légende, « Ctrl Alt V » |
| `notch-ring-track` | `uptimeTrack` | `#1F262A` | Piste de l'anneau de la flotte dans la bande |

`notch-dim` sur noir donne 3.67:1 : il ne sert qu'aux indications de 11 px ou plus qui répètent une information donnée ailleurs, jamais à une information dont l'utilisateur a besoin.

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
| Rayon | `6` pastilles dans les lignes · `10` boutons de l'en-tête du tiroir · `12` contrôles, tuiles · `14` panneaux d'information, lignes de liste, cartes dans le tiroir, cases du code d'appairage · `16` boutons sur le téléphone · `18` coins inférieurs de la barre de l'encoche · `20` grandes cartes sur le téléphone (la `Card` de l'app) · `22` la légende au survol · `24` le tiroir en mode capsule · `36` coins inférieurs du tiroir sous une encoche · `pill` la capsule, interrupteurs, pastilles d'état |
| Hauteur des contrôles | `28` compact · `36` par défaut · `44` tactile (cible tactile minimale sur le téléphone et sur les écrans tactiles) · `54` boutons pleine largeur sur le téléphone |
| Bande de bureau | Sous une encoche : aussi haute que l'encoche matérielle et large d'au moins 440 px, avec la largeur de la caméra laissée vide au milieu (valeurs de repli : 34 px de haut, écart de 190 px). Capsule (Windows, Mac sans encoche) : 30 px de haut, à 10 px sous le bord supérieur. Un glyphe de 7 px par serveur, espacés d'environ 6 px ; des carrés de site de 6 px ; un anneau de la flotte de 14 px |
| Panneaux de bureau | Légende de 420 px de large ; tiroir de 960 px de large ; page du serveur jusqu'à 786 px de haut ; feuilles de 660 px de haut |
| Icônes | 16 px avec un trait de 1.6 px, extrémités et jonctions arrondies |

## Mouvement

| Jeton | Valeur | Usage |
|---|---|---|
| `ease` | `cubic-bezier(.2, .7, .2, 1)` | Par défaut pour chaque transition |
| `notch-resize` | 260 ms, décélération (cubique) | Le panneau qui change de taille entre le tiroir, la page du serveur et les feuilles (dans l'app, le tiroir lui-même apparaît sans transition depuis la bande) |
| `notch-switch` | fondu enchaîné de 180 ms | Changement de ce qu'affiche le panneau |
| `hover-delay` | 250 ms | Avant que la légende s'ouvre sous la bande |
| `leave-collapse` | 450 ms | Après que le pointeur est sorti, le tiroir ou la page du serveur se replie dans la bande (pas tant que le champ de recherche a le focus ; les feuilles restent ouvertes) |
| `fast` | 150 ms | Survol, appui, changement d'onglet |
| `ring-draw` | 1.2 à 1.6 s, `ease` | Les anneaux se dessinent au premier affichage ; les mises à jour suivantes s'animent vers la nouvelle valeur en 700 ms |
| `warn-hold` | 4 s | Durée pendant laquelle la bande affiche la raison d'un nouvel avertissement ou d'une perte de contact ; une raison critique reste jusqu'à l'ouverture du tiroir |
| `crit-pulse` | 1.2 s dans chaque sens dans la bande (1.1 s dans le `StatusDot` du téléphone) | Un glyphe critique passe en fondu jusqu'à 55 % et son halo grandit de 1.5 px, jusqu'à ce qu'il soit vu |

Avec **réduire les animations** activé, le glyphe critique cesse de pulser et reste entièrement corail (la bande et le téléphone lisent le réglage du système). Prévu pour le même réglage : l'ouverture du tiroir en fondu de 150 ms et les anneaux qui apparaissent directement à leur valeur.

## Composants

<img src="../assets/v1/ds-components-fr.svg" width="100%" alt="Composants de Vigil : glyphes de l'encoche, l'anneau du serveur, la bande de l'encoche, les boutons et les pastilles d'état."/>

### Glyphes de l'encoche

| Glyphe | Signifie | Dans la bande de bureau aujourd'hui |
|---|---|---|
| Point, 7 px, `idle` | Un serveur, tout va bien | Oui |
| Triangle, 7 px, `warn`, avec un halo à 22 % | Un serveur avec un avertissement | Oui |
| Losange, 7 px, `crit`, avec un halo, pulsant | Un serveur critique | Oui |
| Point creux, 7 px, trait de 1.5 px, `idle` | Un serveur sans contact | Oui |
| Carré arrondi, 6 px, rayon 1.5, `idle` | Un site publié (12 au plus) | Oui, toujours gris : l'état de santé par site est prévu |
| Petit anneau, 14 px, trait de 2.6 px | Part des serveurs en contact maintenant : `ok` à 100 %, `warn` à partir de 50 %, `crit` en dessous | Oui |
| Petit point, 3.6 px | En maintenance, alertes en sourdine | Prévu |
| Cadenas or + compte à rebours (mono) | Un tunnel ouvert et le temps restant | Prévu |

La **forme** du glyphe dit ce qu'il est et sa **couleur** dit comment il va, de sorte qu'un état n'est jamais indiqué par la couleur seule : chaque état a sa propre forme (`NotchGlyph` dans `app/lib/desktop/notch_style.dart` ; le `StatusDot` du téléphone dans `app/lib/widgets/rings.dart` utilise les mêmes formes). Les lecteurs d'écran reçoivent l'état en toutes lettres (« Tudo bem », « Aviso », « Crítico », « Sem contacto »). La légende au survol reprend chaque serveur avec son nom et sa raison en toutes lettres. La bande n'affiche aucune photo ; les photos sont dans le tiroir.

### Bande de bureau, légende et tiroir

Sur l'ordinateur, Vigil n'a pas de fenêtre ordinaire : c'est cette bande, toujours au premier plan en haut au centre de l'écran, et tout s'ouvre depuis elle.

- **Bande sous une encoche (macOS) :** noir `notch`, autour de l'encoche matérielle, aussi haute que l'encoche, large d'au moins 440 px, avec des coins inférieurs arrondis de 18 px. Glyphes des serveurs et carrés des sites à gauche de la caméra, l'anneau de la flotte à droite.
- **Capsule (Windows, Mac sans encoche) :** une pilule noire de 30 px de haut, à 10 px sous le bord supérieur, centrée, avec une bordure `line` de 1 px et une marge intérieure de 16 px ; glyphes des serveurs, un fin séparateur, carrés des sites et l'anneau de la flotte. Sans serveur : la marque Vigil et « Vigil · sem servidores ».
- **Message de raison :** quand un serveur passe en avertissement, en critique ou sans contact, son nom et sa raison apparaissent dans la bande (« api-eu-01 · disco 86 % ») en 11.5 px 700, en `warn`, `crit` (800) ou `text-soft`. Il s'efface après 4 s ; un message critique reste, avec un contour corail sur la bande, jusqu'à l'ouverture du tiroir.
- **Légende :** après 250 ms de survol, un panneau noir de 420 px de large, à 10 px sous la bande, rayon 22, bordure `notch-border`, sans ombre. Une ligne par serveur : glyphe, nom (13 px 700), raison (en `warn` ou `crit` quand elle demande de l'attention). Pied en `notch-dim` : « Clique para abrir · clique direito para Definições ». Un clic dessus ouvre le tiroir.
- **Ouverture :** un clic sur la bande, l'icône de la zone de notification ou de la barre des menus, ou **Ctrl+Alt+V** (**⌃⌥V** sous macOS) ouvre le tiroir ; le raccourci place aussi le curseur dans le champ de recherche. Un clic droit ouvre Definições. **Échap**, un clic sur la bande ou le pointeur sorti pendant 450 ms le replie.
- **Tiroir :** 960 px de large, noir, bordure `notch-border`, sans ombre ; coins inférieurs de 36 sous une encoche, 24 tout autour en mode capsule (les glyphes de la capsule, la touche « Ctrl Alt V » et l'anneau restent sur sa rangée du haut). Contenu, de haut en bas :
  - en-tête : « Frota », « N máquinas · N sites » et le nombre d'avertissements en `warn` ; un sélecteur segmenté **Completo / Leve** (Completo par défaut, non mémorisé) ; les boutons **Análise** et **Definições** (34 px, rayon 10, icône `gold`) ;
  - jusqu'à cinq serveurs sous forme d'anneaux autour de leurs photos, le plus urgent plus grand (anneau de 196 px) au milieu et les autres à 120 px ; en Completo, chaque tuile ajoute les trois valeurs, une ligne avec la durée de fonctionnement, les sites et le type de machine, et une pastille de raison ; une tuile **Emparelhar** en pointillés (cercle de 84 px) ouvre « Adicionar servidor » ;
  - en Completo, quatre chiffres en direct : sites publiés, alertes actives, serveurs en contact, CPU moyen ;
  - un champ de recherche (44 px, rayon 15) pour le nom ou l'adresse d'un serveur, avec la touche « Ctrl Alt V » ; Entrée ouvre le premier résultat ;
  - pied : la clé des anneaux (Disco, Memória, CPU, de l'extérieur vers l'intérieur) et « Pedidos assinados · rede privada ».
- **Page du serveur (dans le tiroir) :** « ‹ Frota », un anneau de 132 px, le nom (28 px), une pastille d'état, le matériel et le système, la version de Keel, l'hôte, la durée de fonctionnement et le rôle ; **Abrir Keel**, **Túnel 15 min** (administrateur uniquement) et **Remover** (avec une barre de confirmation) ; onglets **Desempenho**, **Alertas** et **Acesso**.
- **Feuilles (dans le tiroir, 660 px de haut, « ‹ Frota » pour revenir) :** **Adicionar servidor** (la vérification du réseau privé et deux cartes, « Receber de um telemóvel » et « Adicionar com código »), **Conta Vigil**, **Definições** et **Análise da frota**.
- **Definições :** « Iniciar com o Windows » / « Abrir o Vigil ao iniciar sessão » (désactivé par défaut), Conta Vigil, la version et **Atualizações**, et **Sair do Vigil** en `crit`.
- **Análise da frota :** un seul tableau des valeurs actuelles de chaque serveur (état, CPU, mémoire, disque, sites) et la phrase de la flotte. Les périodes, les graphiques, l'historique et un rapport PDF sont prévus.
- **Zone de notification et barre des menus :** Windows affiche l'icône de l'app dans la zone de notification (un clic ouvre le tiroir ; l'infobulle est la phrase de la flotte ; une bulle générique lors d'une nouvelle alerte critique). macOS affiche la marque Vigil dans la barre des menus. Les deux menus : **Abrir a frota**, **Adicionar servidor (código)**, **Conta Vigil**, **Definições**, **Sair do Vigil**.

### Anneau du serveur

<img src="../assets/v1/screen-ring-fr.svg" width="100%" alt="Le tiroir de la flotte avec les anneaux des serveurs (illustration de concept avec des données de démonstration)."/>

- Trois anneaux concentriques, de l'extérieur vers l'intérieur : **disque** (`ok` sauge), **mémoire** (`ivory`), **CPU** (`gold`). Chacun commence à midi et tourne dans le sens des aiguilles d'une montre.
- Tout anneau à **85 % ou plus devient `warn` ambre**. Une machine critique ou sans contact affiche un traitement `crit` ou creux sur sa photo et dans son libellé ; les anneaux continuent d'afficher les dernières valeurs connues.
- Piste : `line` dans l'app (les illustrations de la documentation la dessinent en `line-strong` à 55 % d'opacité). Extrémités arrondies sur l'arc de valeur.
- Tailles dans l'app (`ServerRings`) : une boîte carrée, 132 px par défaut ; trait de 4.5 % de la boîte ; chaque anneau 1.7 trait à l'intérieur du précédent ; la photo de la machine, recadrée en cercle, fait 56 % de la largeur de la boîte. Les illustrations utilisent un rayon de 46 avec un trait de 4.6 px pour les petits anneaux et un rayon de 70 avec 6 px pour la machine qui demande de l'attention.
- La **photo de la machine** est au centre, détourée sur un fond transparent avec une légère ombre de contact. Sous l'anneau : nom (700), système (`text-2`), les trois valeurs en mono, et la raison d'un avertissement en `warn`.

### Photos des machines

Chaque machine est affichée avec une **photo de son type**, le `server.hardware.kind` que Keel transmet : `mac-mini`, `mac-studio`, `mac-pro`, `imac`, `macbook`, `laptop`, `desktop`, `mini-pc`, `raspberry-pi`, `nas`, `vps`, `cloud`, `container`, `phone`, et `unknown` pour tout le reste. Keel détecte le type et un administrateur peut le corriger dans Keel ; Vigil n'a pas de sélecteur propre. Les photos sont des PNG détourés sur fond transparent dans `app/assets/servers/<kind>.png`, 1024 px, produits par `tools/server_photos.py` à partir de photos d'Unsplash (licence Unsplash, crédits dans `app/assets/servers/CREDITS.md`) : le fond est retiré avec rembg, les trous sont comblés et l'image est recadrée. `vps`, `cloud` et `unknown` sont des recadrages arrondis et adoucis d'une photo de centre de données, puisque la vraie machine ne peut pas être vue, et `container` utilise l'image de `vps`.

- La photo est la même pour tous les états ; l'état est porté par l'anneau et le libellé qui l'entourent.
- Elle se place dans les anneaux et sur la page du serveur, sur n'importe quel fond, et est décodée à la taille à laquelle elle est affichée. La bande de bureau affiche des glyphes, pas des photos.
- À côté, une ligne nomme la machine : le type et le fournisseur, ou le fabricant et le modèle (« VPS · Hetzner », « Mac mini · Macmini9,1 »).
- Si une photo ne peut pas être chargée, une forme vide de la même taille prend sa place.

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

### Réseau privé

- **Liste de vérification avant l'appairage :** avant de scanner le code QR de Keel ou de coller son code, une feuille en bas de l'écran avec le kicker « Antes de começar » (avant de commencer), le titre « Mesma rede privada que o servidor » (même réseau privé que le serveur), quatre lignes de vérification (Keel ne répond que par un réseau privé ; Tailscale recommandé, activé avec le même compte ; NetBird, ZeroTier, un autre VPN ou le même réseau local fonctionnent aussi ; l'adresse contenue dans le code de Keel est l'adresse privée du serveur), le bouton principal **Está ligado, continuar** (c'est activé, continuer) et le bouton secondaire **Abrir o Tailscale** (ouvrir Tailscale).
- **Hors du réseau :** sur la page du serveur, un panneau d'information en `warn` avec une icône de VPN verrouillé et « Fora da rede privada. Ligue o Tailscale… », suivi de **Abrir o Tailscale** (il ouvre l'app Tailscale lorsqu'elle est installée, sinon sa page de téléchargement). Dans la liste des serveurs, la ligne affiche le même message sur une ligne, en `warn`.

### Confirmation

Prévu : une feuille intégrée dans le tiroir ou une feuille en bas de l'écran sur le téléphone : ce qui va se passer (« Redémarrer nginx sur prod-web-01 ? »), où c'est enregistré (« C'est inscrit au journal d'audit de Keel »), puis l'invite biométrique. Les actions critiques ajoutent le code 2FA et, pour redémarrer un serveur, la saisie de son nom. Aujourd'hui, l'app demande une boîte de dialogue de confirmation avant de désappairer un serveur et avant les actions destructives du compte.

## Iconographie

Icônes de 16 px avec un trait de 1.6 px aux extrémités arrondies, centrées, en `gold` ou dans la couleur du texte courant : QR, téléphone, portable, bouclier, cadenas, clé, grille, coche, serveur, document, œil. Aucune icône pleine, sauf l'emblème de Vigil et le logo X Delta Core.

## Rédaction

- Des phrases courtes et simples. Dire ce qui s'est passé et quoi faire : « api-eu-01 · disque 86 % », pas « Seuil d'utilisation du disque dépassé ».
- La flotte en une phrase : « Tout va bien, sauf api-eu-01 avec le disque à 86 %. »
- Nommer l'endroit où une action est enregistrée : « C'est inscrit au journal d'audit de Keel. »
- Pas de points d'exclamation, pas d'emojis.

<a name="in-the-app-today"></a>
## Dans l'app aujourd'hui

La version 0.1.0 suit exactement les jetons de couleur (`app/lib/theme.dart` et `app/lib/desktop/notch_style.dart` contiennent les valeurs des tableaux ci-dessus). Ces parties de ce document ne sont pas encore construites :

- le thème clair (l'app est uniquement sombre) ;
- les polices Manrope, Fraunces et JetBrains Mono (l'app utilise la police de la plateforme et `monospace`) ;
- sur le téléphone : les onglets, les pastilles d'état, les tuiles d'indicateur et la feuille de confirmation ;
- dans la bande de bureau : les glyphes de maintenance et de tunnel et l'état de santé par site ; l'ouverture animée depuis la bande et les ombres de la légende et du tiroir ; le panneau de la barre des menus avec les mini-anneaux ;
- dans le tiroir : les périodes d'analyse, les graphiques et un rapport PDF ; les onglets Discos, Serviços et Ações et le Terminal ; davantage de paramètres (seuils, apparence, son, raccourci) ;
- l'état `maint`, qui est défini mais pas encore affiché nulle part.

Corrections d'accessibilité déjà présentes dans l'app : le texte des boutons désactivés en `text-2` (6.59:1 au lieu d'environ 3.2:1), le bouton destructif de la boîte de dialogue de désappairage en `crit`, et une forme pour chaque état (point, triangle, losange, point creux) dans la bande de l'encoche et les marques d'état de l'app, pour qu'aucun état ne soit indiqué par la couleur seule.

## Origine des visuels

Les planches de cette page et chaque image du README sont générées par `docs/assets/tools/build_docs_assets.py` à partir des mêmes valeurs que celles listées ici (voir `docs/assets/tools/xdc_style.py`), dans chaque langue de la documentation. Quand un jeton change, modifiez-le dans `xdc_style.py`, dans `app/lib/theme.dart` et dans `app/lib/desktop/notch_style.dart` en même temps.

<img src="../assets/v1/footer-fr.svg" width="100%" alt="XDC Vigil, par X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
