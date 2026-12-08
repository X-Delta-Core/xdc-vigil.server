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
| `gold` | `gold` | `#DFBD72` | Accent: primary button, step labels, CPU ring, links, progress, focus ring |
| `gold-light` | - | `#F0D69F` | Gold text on dark surfaces, highlights (documentation visuals) |
| `gold-deep` | - | `#A58D62` | Gradient ends, quiet gold labels (documentation visuals) |
| `on-gold` | `goldInk` | `#14110A` | Text on a gold fill |

### States

| Token | `VigilColors` | Dark | Light (planned) | Meaning |
|---|---|---|---|---|
| `ok` | `ok` | `#9DC9B2` sage | `#087A52` | Operational; the disk ring |
| `warn` | `warn` | `#E7B75F` amber | `#8F5F00` | Warning: disk, memory, certificate expiring. Replaces any ring colour from 85 % |
| `crit` | `critical` | `#F4AFA3` coral | `#B3412F` | Critical: service stopped, site down, server unreachable |
| `maint` | `maintenance` | `#8FA8C8` slate blue | `#3F6390` | Maintenance, alerts silenced |
| `idle` | `muted` | `#8C9699` | `#5D6678` | All good on the notch: symbols are grey, not green. Also "no contact" (hollow) |

The macOS notch strip (`native/macos/NotchPanel.swift`) repeats these values in Swift: `idle` `#8C9699` for "ok" and "unknown", `warn` `#E7B75F`, `crit` `#F4AFA3`, and `gold` `#DFBD72` for the fleet ring.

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
| `gold` on `bg` / `surface` / `notch` | 11.08 / 10.54 / 11.66 |
| `gold-deep` on `surface` / `surface-2` | 5.95 / 5.66 |
| `on-gold` on `gold` | 10.46 |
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
| Radius | `6` chips inside rows · `12` controls, tiles, the notch strip's bottom corners · `14` info panels, list rows, pairing-code boxes · `16` buttons in the app, cards · `20` windows and large cards (the app's `Card`) · `28` drawer bottom corners · `pill` toggles, status chips |
| Control height | `28` compact · `36` default · `44` touch (minimum touch target on the phone and on touch screens) · `54` full-width buttons on the phone |
| Notch strip | As tall as the hardware notch (32 px for the capsule on screens without one); each machine an 18 px photo plus a 9 px state mark, 6 px apart |
| Icons | 16 px on a 1.6 px stroke, round caps and joins |

## Motion

| Token | Value | Use |
|---|---|---|
| `ease` | `cubic-bezier(.2, .7, .2, 1)` | Default for every transition |
| `spring-open` | about 320 ms, slight overshoot | The drawer opening from the notch; Full and Light transforming into each other |
| `fast` | 150 ms | Hover, press, tab change |
| `ring-draw` | 1.2 to 1.6 s, `ease` | Rings drawing in on first show; later updates animate to the new value in 700 ms |
| `warn-hold` | 4 s | How long the strip shows the reason of a new warning |
| `crit-pulse` | 1.1 s each way, ease in and out | A critical glyph fades between full and 45 % opacity until it is seen (`NotchPanel.swift`, `StatusDot`) |

With **reduce motion** on: the drawer and the Full / Light switch become a 150 ms fade, rings appear at their value, and the critical glyph stops pulsing and stays fully coral (the notch strip already reads the system setting). Charts update without sliding.

## Components

<img src="assets/v1/ds-components.svg" width="100%" alt="Vigil components: notch glyphs, the server ring, the notch strip, buttons and status chips."/>

### Notch glyphs

| Glyph | Means | In the notch strip today |
|---|---|---|
| Round photo of the machine's kind, 18 px, with a 1.2 px ring in the state colour, followed 3 px later by its state mark | A server | Yes; the photo fades to 55 % when out of contact |
| State mark, 9 px box: filled dot (7 px) | All good, in `idle` | Yes |
| State mark: triangle | Warning, in `warn` | Yes |
| State mark: diamond, pulsing | Critical, in `crit` | Yes |
| State mark: hollow dot (7 px, 1.2 px stroke) | Out of contact, in `idle` | Yes |
| Rounded square, 6 px | A published site (HTTP answer and certificate) | Planned |
| Small dot, 3.6 px | In maintenance, alerts silenced | Planned |
| Gold lock + countdown (mono) | An open tunnel and the time left | Planned |
| Small ring, 11 px, 1.6 px stroke | Fleet availability over 30 days | Drawn in `gold` at a fixed value; not yet fed with data |

The glyph's **shape** says what it is and its **colour** says how it is (`idle`, `warn`, `crit`, `maint`), so a state is never told by colour alone. The hover legend repeats each glyph with the name and the state in words. The state marks follow this rule: each state has its own shape as well as its colour (`StateMark` in `native/macos/NotchPanel.swift`; the same shapes are the app's `StatusDot` in `app/lib/widgets/rings.dart`, drawn in a box 1.35 times its size, which also gives screen readers the state in words). If a photo is missing from the build, the state mark is shown alone. The macOS strip with these marks has not been compiled yet; it needs a Mac.

### Notch strip, legend and drawer

- **Strip:** `notch` black, extending the hardware notch to both sides (110 px on each side) with 12 px rounded bottom corners; glyphs on the left, tunnels and the fleet ring on the right. On screens without a notch, the same content in a black capsule, 260 by 32 px, centred at the top. On Windows the capsule is planned; today there is a tray icon.
- **Legend (planned):** comes down on hover; one row per glyph (glyph, name in 700, "· state" in the state colour); footer "Click to open · right-click for Settings".
- **Drawer (planned):** `notch` black, 1 px `line` border, 28 px bottom corners. Header with the fleet summary and the Full / Light toggle; rings; in Full mode, indicators and cards; command bar; ring legend.

### Server ring

<img src="assets/v1/screen-ring-en.svg" width="100%" alt="The fleet drawer with server rings (concept illustration with demo data)."/>

- Three concentric rings, from outside in: **disk** (`ok` sage), **memory** (`ivory`), **CPU** (`gold`). Each starts at 12 o'clock and runs clockwise.
- Any ring at **85 % or more turns `warn` amber**. A machine that is critical or out of contact shows a `crit` or hollow treatment on its photo and in its label; the rings keep showing the last known values.
- Track: `line` in the app (the documentation illustrations draw it in `line-strong` at 55 % opacity). Round caps on the value arc.
- Sizes in the app (`ServerRings`): a square box, 132 px by default; stroke 4.5 % of the box; each ring 1.7 strokes inside the previous one; the machine photo, cropped to a circle, 56 % of the box wide. The illustrations use radius 46 with a 4.6 px stroke for small rings and radius 70 with 6 px for the machine needing attention.
- The **machine photo** sits in the centre. Under the ring: name (700), system (`text-2`), the three values in mono, and the reason of a warning in `warn`.

### Machine photos

Each machine is shown with a **photo of its kind**, the `server.hardware.kind` that Keel reports: `mac-mini`, `mac-studio`, `mac-pro`, `imac`, `macbook`, `laptop`, `desktop`, `mini-pc`, `raspberry-pi`, `nas`, `vps`, `cloud`, `container`, `phone`, and `unknown` for anything else. Keel detects the kind and an administrator can correct it in Keel; Vigil has no picker of its own. The photos are in `app/assets/servers/<kind>.jpg`, 1200 px wide, without metadata, from Unsplash under the Unsplash License (credits in `app/assets/servers/CREDITS.md`). `vps`, `container` and `cloud` show a data centre, since the real machine cannot be seen.

- The photo is the same for every state; the state is carried by the ring and the label around it.
- It is cropped to a circle inside rings and in the notch strip, or to a rectangle with radius 14 elsewhere, and decoded at the size it is shown.
- Next to it, one line names the machine: the kind and the provider or vendor and model ("VPS · Hetzner", "Mac mini · Macmini9,1").
- If a photo cannot be loaded, a `line`-coloured shape of the same size takes its place.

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

### Vigil account, device approval and desktop code

Three screens added with the optional account and the desktop code (`account_screen.dart`, `desktop_code_screen.dart`). They use the same tokens and components as the rest of the app; what is specific to them:

- **Account code (`SasCode`).** The 6-digit code that a new device and the approving device both show, in one line in two groups (`123 456`), mono 44 px 800, `gold`, letter spacing 6 (10.54:1 on `surface`). Under it, one instruction: check that the other device shows exactly the same code before approving there. The approving device offers **Os códigos são iguais · Aprovar** (primary) and **Recusar** (secondary). The Keel pairing code keeps the boxed digits above, because the user compares it with Keel's screen, not with another Vigil device.
- **Sign-in buttons.** The Google button follows Google's own dark button: `#131314` fill, `#8E918F` border, `#E3E3E3` text 16 px 600 (14.47:1), the four-colour Google mark, the app's 54 px height and radius 16. The X Delta Core button is a secondary button. There is no other provider.
- **Account icon** in the server list's app bar, with a `gold` badge when a new device is waiting for approval.
- **Sync state:** a card with a cloud icon in `ok` (synced, with the time) or `warn` (not synced yet).
- **On other devices:** under the paired servers, an eyebrow "Noutros dispositivos" and one row per server held only by other account devices: a `text-2` server icon, the name, "host · em <devices>", and a lock. On a computer the row adds "a chegar do telemóvel" when the phone is Administrator, or "abrir no telemóvel para autorizar" when it is not. These rows have no state and do nothing when tapped.
- **Deliveries to computers** (phone): one row per server and computer, with a state icon: check in `ok` (delivered), clock in `gold` (waiting), block in `text-2` (only Operator), error in `crit` (failed), and the reason in words.
- **Desktop code screen:** eyebrow, headline, the steps to create the code in Keel, a text field for the code (`vigil://pair?...`) with a **Colar** (paste) button, the device name, and **Continuar**; then the Keel pairing code above while Keel's approval is awaited; then "Servidor adicionado." with a note that this computer cannot authorise other devices.
- **Warnings** use an info panel in `warn` (losing every device loses the encrypted list); destructive account actions (remove a device, delete the account, start from zero) use `crit` text and a confirmation dialog.

### Confirmation

Planned: an inline sheet in the drawer or a bottom sheet on the phone: what will happen ("Restart nginx on prod-web-01?"), where it is recorded ("It goes into Keel's audit log"), then the biometric prompt. Critical actions add the 2FA code and, to reboot a server, typing its name. Today the app asks for a confirmation dialog before unpairing a server and before the destructive account actions.

## Iconography

16 px icons on a 1.6 px stroke with round caps, centred, in `gold` or the current text colour: QR, phone, laptop, shield, lock, key, grid, check, server, document, eye. No filled icons except the X Delta Core mark.

## Writing

- Short, plain sentences. Say what happened and what to do: "api-eu-01 · disk 86 %", not "Disk usage threshold exceeded".
- The fleet in one sentence: "All good, except api-eu-01 with disk at 86 %."
- Name the place an action is recorded: "It goes into Keel's audit log."
- No exclamation marks, no emojis.

## In the app today

Version 0.1.0 follows the colour tokens exactly (`app/lib/theme.dart` and `native/macos/NotchPanel.swift` hold the values in the tables above). These parts of this document are not built yet:

- the light theme (the app is dark only);
- the Manrope, Fraunces and JetBrains Mono fonts (the app uses the platform font and `monospace`);
- the fleet drawer, tabs and toggles, status chips, indicator tiles and the confirmation sheet;
- in the notch strip: the hover legend, the site, maintenance and tunnel glyphs, and live data for the fleet ring;
- the Windows capsule (Windows has a tray icon);
- the `maint` state, which is defined but not yet shown anywhere.

Accessibility fixes already in the app: disabled button text in `text-2` (6.59:1 instead of about 3.2:1), the destructive button of the unpair dialog in `crit`, and a shape for each state (dot, triangle, diamond, hollow dot) in the notch strip and the app's status marks, so no state is told by colour alone.

## Source of the visuals

The boards on this page and every README image are generated by `docs/assets/tools/build_docs_assets.py` from the same values listed here (see `docs/assets/tools/xdc_style.py`), in every documentation language. When a token changes, change it in `xdc_style.py`, in `app/lib/theme.dart` and in `native/macos/NotchPanel.swift` together.

<img src="assets/v1/footer-en.svg" width="100%" alt="XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
