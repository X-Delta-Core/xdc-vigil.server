<p align="right">
<img src="assets/v1/lang-en-on.svg" height="30" alt="English (this page)"/>
<a href="pt-PT/design-system.md"><img src="assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="pt-BR/design-system.md"><img src="assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="es/design-system.md"><img src="assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="fr/design-system.md"><img src="assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="de/design-system.md"><img src="assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="assets/v1/page-design-en.svg" width="100%" alt="XDC Vigil · Design system — tokens and components. Colour, type, spacing, motion, the notch, rings and machine photos."/>

# Vigil · Design system

Vigil shares the identity of [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) and xdeltacore.com: graphite almost black, ivory text and gold as the one accent. It adds what a watching app needs: a calm set of states, the notch, the server ring and a photo for every machine. This document is the reference for the Flutter theme (`app/lib/theme.dart`) and the native shells (`native/`). The [product requirements](prd.md) say what each screen does.

**Calm is the rule.** Grey when all is well. Colour appears only when something needs the user, and nothing moves or blinks without a reason.

Where the app does not yet follow a part of this document, the section [In the app today](#in-the-app-today) says so.

## Brand

<img src="assets/v1/ds-brand.svg" width="100%" alt="The XDC Vigil mark, an eye whose pupil is a two-unit server stack: gold on near-black, dark gold on ivory, its clear space, and the mark at 64, 32, 24 and 16 px."/>

**The mark** is an eye whose pupil is a two-unit server stack, each unit with its status light: watching over servers. It is drawn in the X Delta Core gold gradient (`#F3DFA9` → `#CFA95F` → `#9A7532`). The source is `docs/assets/brand/vigil-mark.svg`: paths made only of straight lines and circular arcs, so it can be rendered without an SVG library.

| File | Use |
|---|---|
| `vigil-mark.svg` | The mark on a transparent background (master) |
| `vigil-mark-dark.svg` | On `#07090A`, gold gradient |
| `vigil-mark-light.svg` | On ivory `#F4F1EA`, solid dark gold `#8A6420` (4.74:1) |
| `vigil-logo.svg`, `vigil-logo-dark.svg`, `vigil-logo-light.svg` | Mark and the wordmark "Vigil" in Fraunces italic 500 |

- **Clear space:** the master file's own margin, 152 of 1024 units (about 15 %) on each side of the eye. Keep it free of text and other shapes; on an app icon tile the mark sits inside that margin.
- **Minimum size:** 16 px (the smallest Windows icon). At 24 px and below the icon script draws the eye 18 % larger so the pupil stays visible.
- **Colour:** the gold gradient on dark backgrounds (its darkest stop is 4.72:1 on `bg`); solid `#8A6420` on light ones. Do not recolour it in a state colour, and do not draw it on a photo.
- **Where it is generated:** `python tools/app_icons.py` renders every variant from `vigil-mark.svg`: the dark and light SVGs, the in-app header PNGs, the Windows `.ico` (16 to 256 px, also used by the tray and the installer), the macOS and iOS app icons, the DMG volume icon, the iOS launch image and the Android launcher and splash. Edit the master SVG, then run the script. The documentation cards draw the same paths (`docs/assets/tools/build_docs_assets.py`).
- **XDC Vigil and X Delta Core:** the Vigil mark identifies the app; the X Delta Core mark stays on X Delta Core's own pages.

## Colour

<img src="assets/v1/ds-palette.svg" width="100%" alt="Vigil colour tokens: surfaces, text and gold accent, and the five states."/>

### Dark (default)

The second column is the constant in `VigilColors` (`app/lib/theme.dart`); a dash means the app does not use the token yet.

| Token | `VigilColors` | Value | Use |
|---|---|---|---|
| `bg` | `background` | `#07090A` | Window and app background |
| `surface` | `surface` | `#0D1113` | Cards, sheets, secondary buttons, info panels |
| `surface-2` | `surface2` | `#12171A` | Raised cards, inputs, the screen behind the notch in illustrations |
| `line` | `line` | `#1E2529` | Borders, dividers, chart grid, ring tracks in the app |
| `line-strong` | `line2` | `#2B3338` | Secondary button borders, pairing-code boxes |
| `notch` | `notch` | `#000000` | The notch strip, the capsule and the drawer. Always pure black, in every theme, so they merge with the hardware notch |
| `text` | `text` | `#ECEFEC` | Main text |
| `ivory` | `ivory` | `#C9CED0` | The memory ring |
| `text-soft` | (literal in `InfoPanel`) | `#C6CCC8` | Body text on cards and info panels |
| `text-2` | `muted` | `#8C9699` | Secondary text, idle symbols |
| `gold` | `gold` | `#E2C385` | Accent: primary button, step labels, CPU ring, links, progress, active tab, glass borders |
| `gold-light` | - | `#F0D69F` | Gold text on dark surfaces, highlights (documentation visuals) |
| `gold-deep` | - | `#A58D62` | Gradient ends, quiet gold labels (documentation visuals) |
| `on-gold` | `goldInk` | `#141008` | Text on a gold fill |

The phone also draws two effects defined in `theme.dart`, not tokens of their own: `VigilGlass`, the translucent "Liquid Glass" material (22 px backdrop blur, a graphite-to-gold gradient fill at about 87 % opacity and a 1 px border in `gold` at about 33 %), and `VigilBackdrop`, a radial warm-graphite gradient (`#2C2418`, `#141718`, then `bg`) behind the phone screens.

### States

| Token | `VigilColors` | Dark | Light (planned) | Meaning |
|---|---|---|---|---|
| `ok` | `ok` | `#9DC9B2` sage | `#087A52` | Operational; the disk ring |
| `warn` | `warn` | `#E7B75F` amber | `#8F5F00` | Warning: disk, memory, certificate expiring. Replaces any ring colour from 85 % |
| `crit` | `critical` | `#F4AFA3` coral | `#B3412F` | Critical: service stopped, site down, server unreachable |
| `maint` | `maintenance` | `#8FA8C8` slate blue | `#3F6390` | Maintenance, alerts silenced |
| `idle` | `muted` | `#8C9699` | `#5D6678` | All good on the notch: symbols are grey, not green. Also "no contact" (hollow) |

The desktop strip and drawer (`app/lib/desktop/notch_style.dart`) use the same state values and add a few dark surfaces of their own:

| Token | `NotchColors` | Value | Use |
|---|---|---|---|
| `notch-border` | `border` | `#1A2024` | Border of the legend, the drawer and the capsule's drawer |
| `notch-card` | `card` | `#0B0E10` | Cards inside the drawer and the server page |
| `notch-divider` | `divider` | `#14191C` | Dividers inside the drawer |
| `notch-row` | `rowLine` | `#12171A` | Lines between table rows (Análise) |
| `notch-dim` | `dim` | `#5E686C` | Hints and keycaps: the legend footer, "Ctrl Alt V" |
| `notch-ring-track` | `uptimeTrack` | `#1F262A` | Track of the fleet ring in the strip |

`notch-dim` on black is 3.67:1: it is used only for hints at 11 px or more that repeat something said elsewhere, never for information the user needs.

On the notch, **all good is grey**. Green is used for "operational" on pages and chips, never as a constant signal on the strip.

### Light (planned)

The app ships the dark theme only today (`vigilTheme()` is built with `Brightness.dark`). These are the values for the light theme when it is added: on the phone as an option, and on the desktop following the system. The notch strip, the capsule and the drawer stay black in every theme.

| Token | Value | Source |
|---|---|---|
| `bg` | `#F2F4F7` | Keel's light theme |
| `surface` | `#FFFFFF` | |
| `surface-2` | `#F7F8FA` | |
| `line` | `#DDE2E7` | |
| `text` | `#12171A` | |
| `text-2` | `#5D6678` | Keel's light secondary text |
| `gold` | `#8A6A2C` | Keel's X Delta Core accent in light mode |
| `on-gold` | `#FFFFFF` | |

### Contrast

Checked with the WCAG 2.1 formula against every background the colour is drawn on. Every text, icon and state colour above reaches at least **4.5:1** (WCAG AA for normal text; 3:1 is the bar for large text and icons).

| Pair (dark) | Ratio |
|---|---|
| `text` on `bg` / `surface` / `surface-2` | 17.22 / 16.38 / 15.58 |
| `text-soft` on `surface` | 11.63 |
| `text-2` on `bg` / `surface` / `surface-2` / `notch` | 6.59 / 6.27 / 5.96 / 6.94 |
| `gold` on `bg` / `surface` / `notch` | 11.76 / 11.19 / 12.38 |
| `gold-deep` on `surface` / `surface-2` | 5.95 / 5.66 |
| `on-gold` on `gold` | 11.18 |
| `ok` / `warn` / `crit` / `maint` on `surface` | 10.33 / 10.24 / 10.40 / 7.77 |
| `ok` / `warn` / `crit` on `notch` | 11.43 / 11.34 / 11.51 |
| Status chip text on its own 10 % fill (`ok` / `warn` / `crit` / `maint`) | 8.72 / 8.61 / 8.75 / 6.74 |

| Pair (light, planned) | Ratio |
|---|---|
| `text` on `bg` / `surface` | 16.38 / 18.05 |
| `text-2` on `bg` / `surface` / `surface-2` | 5.24 / 5.77 / 5.43 |
| `gold` on `bg` / `surface` (lowest of the light theme) | 4.56 / 5.03 |
| `on-gold` (`#FFFFFF`) on `gold` | 5.03 |
| `ok` / `warn` / `crit` / `maint` on `bg` | 4.87 / 5.01 / 5.13 / 5.61 |

`line` and `line-strong` are decorative (1.2:1 to 1.6:1): no information may depend on them alone. A ring's value is carried by its coloured arc and the number under it, not by the track; a button is identified by its label, not by its border.

Disabled button text uses `text-2` (`disabledForegroundColor` in the app's `OutlinedButton` theme), 6.59:1 on `bg`. Flutter's default, 38 % of `text`, is only about 3.2:1 and is not used.

## Type

<img src="assets/v1/ds-type.svg" width="100%" alt="Vigil type: Manrope for the interface, Fraunces italic for highlight words, JetBrains Mono for technical values, and the size scale."/>

| Family | Use | Weights |
|---|---|---|
| **Manrope** | Everything in the interface | 800 titles, 700 labels and buttons, 600 secondary, 400 body |
| **Fraunces italic** | One highlight word in a title, in gold ("Every machine, *a ring*"). Never for body text | 500 |
| **JetBrains Mono** | Technical values: percentages, IPs, versions, ports, the pairing code, countdowns | 600, 400 |

| Step | Size / line height | Use |
|---|---|---|
| Display | 34 / 40 | Window titles, the fleet sentence on the phone |
| Title | 28 / 34 | Page titles |
| Heading | 20 / 26 | Machine name on its page, card titles |
| Body | 15 / 22 | Text |
| Caption | 13 / 18 | Legends, table cells, notch legend rows |
| Kicker | 11.5 / 14, uppercase, tracking 2.6 px, 700 | Section and step labels above titles (`Eyebrow` in the app) |

Nothing smaller than **11 px**. Numbers in tables and rings use tabular figures.

The three families are used in the documentation visuals today. The app does not bundle them yet: it uses the platform's default font and the generic `monospace` family, with the weights and sizes above.

## Spacing, radius, size

| Token | Values |
|---|---|
| Space (4 px base) | `4` `8` `12` `16` `20` `24` `32` `48` |
| Radius | `6` chips inside rows · `10` drawer header buttons · `12` controls, tiles · `14` info panels, list rows, cards in the drawer, pairing-code boxes · `16` buttons on the phone · `18` the notch bar's bottom corners · `20` large cards on the phone (the app's `Card`) · `22` the hover legend · `24` the drawer in capsule mode · `36` the drawer's bottom corners under a notch · `pill` the capsule, toggles, status pills |
| Control height | `28` compact · `36` default · `44` touch (minimum touch target on the phone and on touch screens) · `54` full-width buttons on the phone |
| Desktop strip | Under a notch: as tall as the hardware notch and at least 440 px wide, with the camera's width left empty in the middle (fallback 34 px tall, 190 px gap). Capsule (Windows, Macs without a notch): 30 px tall, 10 px below the top edge. One 7 px glyph per server, about 6 px apart; 6 px site squares; a 14 px fleet ring |
| Desktop panels | Legend 420 px wide; drawer 960 px wide; server page up to 786 px tall; sheets 660 px tall |
| Icons | 16 px on a 1.6 px stroke, round caps and joins |

## Motion

| Token | Value | Use |
|---|---|---|
| `ease` | `cubic-bezier(.2, .7, .2, 1)` | Default for every transition |
| `notch-resize` | 260 ms, ease out (cubic) | The panel changing size between drawer, server page and sheets (in the app, the drawer itself appears without a transition from the strip) |
| `notch-switch` | 180 ms cross-fade | Changing what the panel shows |
| `hover-delay` | 250 ms | Before the legend opens under the strip |
| `leave-collapse` | 450 ms | After the pointer leaves, the drawer or server page folds back into the strip (not while the search field has focus; sheets stay open) |
| `fast` | 150 ms | Hover, press, tab change |
| `ring-draw` | 1.2 to 1.6 s, `ease` | Rings drawing in on first show; later updates animate to the new value in 700 ms |
| `warn-hold` | 4 s | How long the strip shows the reason of a new warning or a lost contact; a critical reason stays until the drawer opens |
| `crit-pulse` | 1.2 s each way in the strip (1.1 s in the phone's `StatusDot`) | A critical glyph fades to 55 % and its halo grows by 1.5 px, until it is seen |

With **reduce motion** on, the critical glyph stops pulsing and stays fully coral (the strip and the phone read the system setting). Planned for the same setting: the drawer opening as a 150 ms fade and rings appearing at their value.

## Components

<img src="assets/v1/ds-components.svg" width="100%" alt="Vigil components: notch glyphs, the server ring, the notch strip, buttons and status chips."/>

### Notch glyphs

| Glyph | Means | In the desktop strip today |
|---|---|---|
| Dot, 7 px, `idle` | A server, all good | Yes |
| Triangle, 7 px, `warn`, with a 22 % halo | A server with a warning | Yes |
| Diamond, 7 px, `crit`, with a halo, pulsing | A critical server | Yes |
| Hollow dot, 7 px, 1.5 px stroke, `idle` | A server out of contact | Yes |
| Rounded square, 6 px, radius 1.5, `idle` | A published site (at most 12) | Yes, always grey: per-site health is planned |
| Small ring, 14 px, 2.6 px stroke | Share of the servers in contact now: `ok` at 100 %, `warn` from 50 %, `crit` below | Yes |
| Small dot, 3.6 px | In maintenance, alerts silenced | Planned |
| Gold lock + countdown (mono) | An open tunnel and the time left | Planned |

The glyph's **shape** says what it is and its **colour** says how it is, so a state is never told by colour alone: each state has its own shape (`NotchGlyph` in `app/lib/desktop/notch_style.dart`; the phone's `StatusDot` in `app/lib/widgets/rings.dart` uses the same shapes). Screen readers get the state in words ("Tudo bem", "Aviso", "Crítico", "Sem contacto"). The hover legend repeats each server with its name and reason in words. The strip shows no photos; the photos are in the drawer.

### Desktop strip, legend and drawer

On the desktop, Vigil has no ordinary window: it is this strip, always on top at the top centre of the screen, and everything opens from it.

- **Strip under a notch (macOS):** `notch` black, around the hardware notch, as tall as the notch, at least 440 px wide, with 18 px rounded bottom corners. Server glyphs and site squares on the left of the camera, the fleet ring on the right.
- **Capsule (Windows, Macs without a notch):** a black pill 30 px tall, 10 px below the top edge, centred, with a 1 px `line` border and 16 px padding; server glyphs, a thin divider, site squares, and the fleet ring. With no servers: the Vigil mark and "Vigil · sem servidores".
- **Reason message:** when a server changes to warning, critical or out of contact, its name and reason appear in the strip ("api-eu-01 · disco 86 %") in 11.5 px 700, in `warn`, `crit` (800) or `text-soft`. It clears after 4 s; a critical one stays, with a coral outline on the strip, until the drawer opens.
- **Legend:** after 250 ms of hover, a black panel 420 px wide, 10 px under the strip, radius 22, `notch-border` border, no shadow. One row per server: glyph, name (13 px 700), reason (in `warn` or `crit` when it needs attention). Footer in `notch-dim`: "Clique para abrir · clique direito para Definições". Clicking it opens the drawer.
- **Opening:** a click on the strip, the tray or menu-bar icon, or **Ctrl+Alt+V** (**⌃⌥V** on macOS) opens the drawer; the shortcut also puts the cursor in the search field. A right-click opens Definições. **Esc**, a click on the strip, or the pointer leaving for 450 ms folds it back.
- **Drawer:** 960 px wide, black, `notch-border` border, no shadow; bottom corners 36 under a notch, 24 all round in capsule mode (the capsule's glyphs, the "Ctrl Alt V" keycap and the ring stay on its top row). Contents, top to bottom:
  - header: "Frota", "N máquinas · N sites" and the number of warnings in `warn`; a segmented **Completo / Leve** toggle (Completo by default, not remembered); **Análise** and **Definições** buttons (34 px, radius 10, `gold` icon);
  - up to five servers as rings around their photos, the most urgent one larger (196 px ring) in the middle and the others at 120 px; in Completo each tile adds the three values, a line with uptime, sites and machine type, and a reason pill; a dashed **Emparelhar** tile (84 px circle) opens "Adicionar servidor";
  - in Completo, four live figures: sites published, active alerts, servers in contact, average CPU;
  - a search field (44 px, radius 15) for a server's name or address, with the "Ctrl Alt V" keycap; Enter opens the first result;
  - footer: the ring key (Disco, Memória, CPU, from outside in) and "Pedidos assinados · rede privada".
- **Server page (in the drawer):** "‹ Frota", a 132 px ring, the name (28 px), a status pill, hardware and system, Keel version, host, uptime and role; **Abrir Keel**, **Túnel 15 min** (Administrator only) and **Remover** (with a confirm bar); tabs **Desempenho**, **Alertas** and **Acesso**.
- **Sheets (in the drawer, 660 px tall, "‹ Frota" to go back):** **Adicionar servidor** (the private-network check and two cards, "Receber de um telemóvel" and "Adicionar com código"), **Ligar telemóvel** (the QR code of the direct phone-to-computer link), **Definições** and **Análise da frota**.
- **Definições:** sections Arranque ("Iniciar com o Windows" / "Abrir o Vigil ao iniciar sessão", off by default), Telemóvel (**Ligar telemóvel**), **Atualizações** and **Serviços de IA**, and **Sair do Vigil** in `crit`.
- **Análise da frota:** one table of the current values of every server (state, CPU, memory, disk, sites) and the fleet sentence. Periods, charts, history and a PDF report are planned.
- **Tray and menu bar:** Windows shows the app icon in the notification area (a click opens the drawer; the tooltip is the fleet sentence; a generic balloon on a new critical alert). macOS shows the Vigil mark in the menu bar. Both menus: **Abrir a frota**, **Adicionar servidor (código)**, **Ligar telemóvel**, **Definições**, **Sair do Vigil**.

### Server ring

<img src="assets/v1/screen-ring-en.svg" width="100%" alt="The fleet drawer with server rings (concept illustration with demo data)."/>

- Three concentric rings, from outside in: **disk** (`ok` sage), **memory** (`ivory`), **CPU** (`gold`). Each starts at 12 o'clock and runs clockwise.
- Any ring at **85 % or more turns `warn` amber**. A machine that is critical or out of contact shows a `crit` or hollow treatment on its photo and in its label; the rings keep showing the last known values.
- Track: `line` in the app (the documentation illustrations draw it in `line-strong` at 55 % opacity). Round caps on the value arc.
- Sizes in the app (`ServerRings`): a square box, 132 px by default; stroke 4.5 % of the box; each ring 1.7 strokes inside the previous one; the machine photo, cropped to a circle, 56 % of the box wide. The illustrations use radius 46 with a 4.6 px stroke for small rings and radius 70 with 6 px for the machine needing attention.
- The **machine photo** sits in the centre, cut out on a transparent background with a soft contact shadow. Under the ring: name (700), system (`text-2`), the three values in mono, and the reason of a warning in `warn`.

### Machine photos

Each machine is shown with a **photo of its kind**, the `server.hardware.kind` that Keel reports: `mac-mini`, `mac-studio`, `mac-pro`, `imac`, `macbook`, `laptop`, `desktop`, `mini-pc`, `raspberry-pi`, `nas`, `vps`, `cloud`, `container`, `phone`, and `unknown` for anything else. Keel detects the kind and an administrator can correct it in Keel; Vigil has no picker of its own. The images are transparent PNG cut-outs in `app/assets/servers/<kind>.png`, generated for Vigil with OpenAI ImageGen (how they were made, and the credits for the Unsplash photos of the previous set, are in `app/assets/servers/CREDITS.md`). `tools/server_photos.py` documents how that previous photo set was prepared.

- The photo is the same for every state; the state is carried by the ring and the label around it.
- It sits inside the rings and on the server page, on any background, and is decoded at the size it is shown. The desktop strip shows glyphs, not photos.
- Next to it, one line names the machine: the kind and the provider or vendor and model ("VPS · Hetzner", "Mac mini · Macmini9,1").
- If a photo cannot be loaded, an empty shape of the same size takes its place.

<img src="assets/v1/ds-devices.svg" width="100%" alt="Machine image library: laptop, Mac mini, desktop, rack server, VPS and board."/>

The documentation visuals do not embed the photos: they use six single-colour line drawings as stand-ins (laptop, Mac mini, desktop, rack server, VPS, board), 1.4 px stroke, round caps and joins, `gold`, or `warn` when the machine has a warning.

### Cards and tiles

- **Card:** `surface`, 1 px `line`, radius 20 (the app's `CardTheme`), no elevation. Padding 18 to 24.
- **Info panel:** `surface`, 1 px `line`, radius 14, padding 14; an 18 px icon in a state colour and 12.5 px `text-soft` text (`InfoPanel`).
- **Indicator tile:** `surface`, radius 12; label in caption 700 `text-2`, qualifier ("30 d", "today") in `gold-deep`, value in heading 800. A value in a state colour only when it needs attention.
- **Concept and demo tag:** a gold pill "CONCEPT · DEMO DATA" on every illustration and in demo mode.

### Buttons

| Kind | Look | Use |
|---|---|---|
| Primary | `gold` fill, `on-gold` text 15 px 800, radius 16, 54 px tall and full width on the phone (`FilledButton`) | One per view: **Open Keel**, **Continue**, **Pair** |
| Secondary | `surface` fill, `line-strong` border, `text` 15 px 700, same shape (`OutlinedButton`) | Tunnel…, Terminal, Cancel |
| Quiet | Text only, `gold` (or `text-2` for "‹ Fleet") | "‹ Fleet", links |
| Destructive | Secondary look with `crit` text; never the default focus. In dialogs, a text button in `crit` (10.40:1 on `surface`) | Restart server, Revoke, Remove (unpair) |

On the desktop, compact buttons are pills 36 px tall, as in the illustrations.

In a destructive confirmation the focus starts on **Cancel**, so a stray Enter does not confirm.

### Status chips

Pill, 20 px tall, 10.5 px 700 text with 0.8 px tracking, state colour at 10 % fill and 35 % border: **Operational**, **Warning**, **Critical**, **Maintenance**.

### Tabs and toggles

Pill tabs: the active one in `gold` text on a 14 % gold fill with a 40 % gold border; inactive tabs in `text-2`. The Full / Light and period (24 h · 7 d · 30 d) toggles use the same segmented look.

### Pairing code

The 6-digit code is shown in two groups of three. In the app (`pair_screen.dart`) each digit has its own box: 46 by 62 px, `surface` fill, `line-strong` border, radius 14, the digit in mono 28 px 500 in `text`, with a 14 px gap between the groups and the instruction above it: compare the code with the one shown in Keel, then approve there. The illustrations show the planned look: `042 917` in JetBrains Mono 600, `gold`, in one card with a gold border.

### Computer link and desktop code

The app has no Vigil account since 0.2.0, so the sign-in, sync and device-approval screens described in the earlier design (see [account.md](account.md)) are not in the app. Two flows use the same tokens and components as the rest of the app (`computers_screen.dart` and `phone_link_page.dart` for the direct phone-to-computer link, `desktop_code_screen.dart` for the desktop code); what is specific to them:

- **Phone-to-computer link.** On the computer, **Ligar telemóvel** shows a QR code in the drawer; on the phone, **Definições › Computadores** scans it once and lists the linked computers. No code is compared between the two Vigil devices; Keel decides and signs what is delegated.
- **Desktop code screen:** eyebrow, headline, the steps to create the code in Keel, a text field for the code (`vigil://pair?...`) with a **Colar** (paste) button, the device name, and **Continuar**; then the Keel pairing code above while Keel's approval is awaited; then "Servidor adicionado." with a note that this computer cannot authorise other devices.

### Private network

- **Checklist before pairing:** before scanning Keel's QR code or pasting its code, a bottom sheet with the eyebrow "Antes de começar", the title "Mesma rede privada que o servidor", four check rows (Keel answers only over a private network; Tailscale recommended, on with the same account; NetBird, ZeroTier, another VPN or the same local network also work; the address in Keel's code is the server's private address), the primary **Está ligado, continuar** and the secondary **Abrir o Tailscale**.
- **Off the network:** on the server page, an info panel in `warn` with a VPN-lock icon and "Fora da rede privada. Ligue o Tailscale…", followed by **Abrir o Tailscale** (it opens the Tailscale app when it is installed, otherwise its download page). In the server list the row shows the same message in one line, in `warn`.

### Confirmation

Planned: an inline sheet in the drawer or a bottom sheet on the phone: what will happen ("Restart nginx on prod-web-01?"), where it is recorded ("It goes into Keel's audit log"), then the biometric prompt. Critical actions add the 2FA code and, to reboot a server, typing its name. Today the app asks for a plain confirmation dialog before unpairing a server and before restarting a project. On phones, an optional PIN and biometrics lock the whole app (`device_lock.dart`), but they are not asked per action.

## Iconography

16 px icons on a 1.6 px stroke with round caps, centred, in `gold` or the current text colour: QR, phone, laptop, shield, lock, key, grid, check, server, document, eye. No filled icons except the Vigil mark and the X Delta Core mark.

## Writing

- Short, plain sentences. Say what happened and what to do: "api-eu-01 · disk 86 %", not "Disk usage threshold exceeded".
- The fleet in one sentence: "All good, except api-eu-01 with disk at 86 %."
- Name the place an action is recorded: "It goes into Keel's audit log."
- No exclamation marks, no emojis.

## In the app today

Version 0.2.0 follows the colour tokens (`app/lib/theme.dart` and `app/lib/desktop/notch_style.dart` hold the values in the tables above). It has the gold identity, a floating "Liquid Glass" tab bar on the phone (Frota, Alertas, Definições, built on `VigilGlass`), the server rings around a machine photo, and the notch strip and capsule on the desktop. These parts of this document are not built yet:

- the light theme (the app is dark only);
- the Manrope, Fraunces and JetBrains Mono fonts (the app uses the platform font and `monospace`);
- on the phone: status chips, indicator tiles (the fleet counters are a simpler form) and the confirmation sheet;
- in the desktop strip: the maintenance and tunnel glyphs and per-site health; the animated opening from the strip and shadows on the legend and drawer; the menu-bar panel with mini rings;
- in the drawer: analysis periods, charts and a PDF report; the Discos, Serviços and Ações tabs and the Terminal; more settings (thresholds, appearance, sound, shortcut);
- the `maint` state, which is defined but not yet shown anywhere.

Accessibility fixes already in the app: disabled button text in `text-2` (6.59:1 instead of about 3.2:1), the destructive button of the unpair dialog in `crit`, and a shape for each state (dot, triangle, diamond, hollow dot) in the notch strip and the app's status marks, so no state is told by colour alone.

## Source of the visuals

The boards on this page and every README image are generated by `docs/assets/tools/build_docs_assets.py` from the same values listed here (see `docs/assets/tools/xdc_style.py`), in every documentation language. When a token changes, change it in `xdc_style.py`, in `app/lib/theme.dart` and in `app/lib/desktop/notch_style.dart` together.

<img src="assets/v1/footer-en.svg" width="100%" alt="XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
## Identidade Keel e Vigil

O olho do Vigil enquadra dois módulos de servidor. O Keel usa a mesma pilha dourada dentro de uma quilha aberta. Grafite, dourado e cores de estado têm a mesma função nos dois produtos. O símbolo canónico do Vigil está em `assets/brand/vigil-mark.svg` e alimenta os ícones, a abertura da app e as variantes clara e escura.

No telemóvel a frota pode ser pesquisada por nome ou endereço. A página do servidor mostra tendências, sites e diagnósticos. No desktop, o separador Diagnóstico agrupa as mesmas informações, a atualização manual e a cópia do resumo. A entrada móvel respeita a preferência de movimento reduzido.


## Liquid Glass layer (app/lib/ui)

The surfaces of the phone, tablet and desktop-window screens are built from `app/lib/ui/glass.dart`; the desktop capsule and its panels use the same pieces on a dark base.

- **Tokens**: `VigilTone` (a `ThemeExtension`) has a dark and a light set: backdrop gradient and glow, glass fill, specular edge (bright top-left, soft bottom-right), text / soft / muted, accent (gold; a darker gold in light mode for 4.5:1 contrast), ok / warn / critical / info and the chart track. A unit test checks the 4.5:1 contrast of text colours on the composed glass in both sets.
- **Surfaces**: `GlassSurface` (blur 22, translucent gradient fill, 1 px gradient edge, short specular highlight, soft shadow), `GlassCard`, `GlassButton` (52 dp; primary is a filled gold gradient), `GlassIconButton` (48 dp), `GlassChip`, `GlassSegmented`, `StatusBadge` (icon plus colour), `EmptyNote` (honest empty state).
- **Motion**: one spring (`vigilSpring`, mass 1, stiffness 320, damping 26) for press feedback (`Pressable`, scale .96) and entrances (`SpringIn`); `SpringCurve` for the capsule and island. Every animation is skipped when the system asks to reduce motion.
- **Haptics**: `Haptics.tap / confirm / warn`, phones only.
- **Type scale** (`VigilType`): large title 32, title 22, headline 17, body 15, callout 13.5, caption 12, overline 11. Layouts wrap; text scaling up to 1.6 is covered by a test.
- **Responsive**: `VigilWidth` (phone < 700, tablet < 1100, desktop): bottom glass tab bar vs side rail, one to three card columns, two-column server page.
- **Charts** (`ui/charts.dart`): history chart with ranges that fit the data Keel sent (never extrapolated), metric toggles, scrub cursor, min/avg/max and trend; sparkline; usage bar.
- **Dark-only screens**: pairing, scanner, computer link and the update panel are drawn with the fixed dark palette (`DarkScope`) and stay dark in light mode.