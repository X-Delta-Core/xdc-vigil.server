<p align="right">
<img src="assets/v1/lang-en-on.svg" height="30" alt="English (this page)"/>
<a href="pt-PT/README.md"><img src="assets/v1/lang-pt-PT.svg" height="30" alt="Português (summary)"/></a>
<a href="pt-BR/README.md"><img src="assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil) (summary)"/></a>
<a href="es/README.md"><img src="assets/v1/lang-es.svg" height="30" alt="Español (summary)"/></a>
<a href="fr/README.md"><img src="assets/v1/lang-fr.svg" height="30" alt="Français (summary)"/></a>
<a href="de/README.md"><img src="assets/v1/lang-de.svg" height="30" alt="Deutsch (summary)"/></a>
</p>

<img src="assets/v1/page-design-en.svg" width="100%" alt="XDC Vigil · Design system — tokens and components. Colour, type, spacing, motion, the notch, rings and machine images."/>

# Vigil · Design system

Vigil shares the identity of XDC Keel and xdeltacore.com: graphite almost black, ivory text and gold as the one accent. It adds what a watching app needs: a calm set of states, the notch, the server ring and an image for every machine. This document is the reference for the Flutter theme and the native shells. The [product requirements](prd.md) say what each screen does.

**Calm is the rule.** Grey when all is well. Colour appears only when something needs the user, and nothing moves or blinks without a reason.

## Colour

<img src="assets/v1/ds-palette.svg" width="100%" alt="Vigil colour tokens: surfaces, text and gold accent, and the five states."/>

### Dark (default)

| Token | Value | Use |
|---|---|---|
| `bg` | `#07090A` | Window and app background |
| `surface` | `#0D1113` | Cards, sheets |
| `surface-2` | `#12171A` | Raised cards, inputs, the screen behind the notch in illustrations |
| `line` | `#1E2529` | Borders, dividers, chart grid |
| `line-strong` | `#2B3338` | Secondary button borders, ring tracks |
| `notch` | `#000000` | The notch strip, the capsule and the drawer. Always pure black, in every theme, so they merge with the hardware notch |
| `text` | `#ECEFEC` | Main text |
| `ivory` | `#C9CED0` | The memory ring |
| `text-soft` | `#C6CCC8` | Body text on cards |
| `text-2` | `#8C9699` | Secondary text, idle symbols |
| `gold` | `#DFBD72` | Accent: primary button, active tab, CPU ring, links, focus ring |
| `gold-light` | `#F0D69F` | Gold text on dark surfaces, highlights |
| `gold-deep` | `#A58D62` | Gradient ends, quiet gold labels |
| `on-gold` | `#14110A` | Text on a gold fill |

### States

| Token | Dark | Light | Meaning |
|---|---|---|---|
| `ok` | `#9DC9B2` sage | `#087A52` | Operational; the disk ring |
| `warn` | `#E7B75F` amber | `#8F5F00` | Warning: disk, memory, certificate expiring. Replaces any ring colour from 85 % |
| `crit` | `#F4AFA3` coral | `#B3412F` | Critical: service stopped, site down, server unreachable |
| `maint` | `#8FA8C8` slate blue | `#3F6390` | Maintenance, alerts silenced |
| `idle` | `#8C9699` | `#5D6678` | All good on the notch: symbols are grey, not green |

On the notch, **all good is grey**. Green is used for "operational" on pages and chips, never as a constant signal on the strip.

### Light

Light mode is available on the phone. The desktop windows follow the system; the notch strip, the capsule and the drawer stay black.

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

Every text and state colour above reaches at least **4.5:1** against both its background and its surface (WCAG AA for normal text). In dark mode the lowest is `text-2` on `surface-2` (5.96:1); in light mode, `gold` on `bg` (4.56:1).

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
| Kicker | 11 / 14, uppercase, tracking 0.24 em, 700 | Section labels above titles |

Nothing smaller than **11 px**. Numbers in tables and rings use tabular figures.

## Spacing, radius, size

| Token | Values |
|---|---|
| Space (4 px base) | `4` `8` `12` `16` `20` `24` `32` `48` |
| Radius | `6` chips inside rows · `12` controls, tiles · `16` cards · `20` windows and large cards · `28` drawer bottom corners · `pill` buttons, toggles, status chips |
| Control height | `28` compact · `36` default · `44` touch (minimum touch target on the phone and on touch screens) |
| Notch strip | 30 to 34 px tall, matching the hardware notch; symbols every 15 px |
| Icons | 16 px on a 1.6 px stroke, round caps and joins |

## Motion

| Token | Value | Use |
|---|---|---|
| `ease` | `cubic-bezier(.2, .7, .2, 1)` | Default for every transition |
| `spring-open` | about 320 ms, slight overshoot | The drawer opening from the notch; Full and Light transforming into each other |
| `fast` | 150 ms | Hover, press, tab change |
| `ring-draw` | 1.2 to 1.6 s, `ease` | Rings drawing in on first show; later updates animate to the new value in 700 ms |
| `warn-hold` | 4 s | How long the strip shows the reason of a new warning |
| `crit-pulse` | 1.8 s loop | Coral pulse on a critical symbol until it is seen |

With **reduce motion** on: the drawer and the Full / Light switch become a 150 ms fade, rings appear at their value, and the critical pulse becomes a steady coral ring. Charts update without sliding.

## Components

<img src="assets/v1/ds-components.svg" width="100%" alt="Vigil components: notch glyphs, the server ring, the notch strip, buttons and status chips."/>

### Notch glyphs

| Glyph | Means |
|---|---|
| Dot, 6.8 px | A server |
| Rounded square, 6 px | A published site (HTTP answer and certificate) |
| Hollow dot, 1.4 px stroke | Out of contact |
| Small dot, 3.6 px | In maintenance, alerts silenced |
| Gold lock + countdown (mono) | An open tunnel and the time left |
| Small ring | Fleet availability over 30 days |

The glyph's **shape** says what it is and its **colour** says how it is (`idle`, `warn`, `crit`, `maint`), so a state is never told by colour alone. The hover legend repeats each glyph with the name and the state in words.

### Notch strip, legend and drawer

- **Strip:** `notch` black, extending the hardware notch to both sides with rounded outer shoulders; glyphs on the left, tunnels and the fleet ring on the right. On screens without a notch, and on Windows, the same content in a black capsule centred at the top.
- **Legend:** comes down on hover; one row per glyph (glyph, name in 700, "· state" in the state colour); footer "Click to open · right-click for Settings".
- **Drawer:** `notch` black, 1 px `line` border, 28 px bottom corners. Header with the fleet summary and the Full / Light toggle; rings; in Full mode, indicators and cards; command bar; ring legend.

### Server ring

<img src="assets/v1/screen-ring-en.svg" width="100%" alt="The fleet drawer with server rings (concept illustration with demo data)."/>

- Three concentric rings, from outside in: **disk** (`ok` sage), **memory** (`ivory`), **CPU** (`gold`). Each starts at 12 o'clock and runs clockwise.
- Any ring at **85 % or more turns `warn` amber**. A machine that is critical or out of contact shows a `crit` or hollow treatment on its image and in its label; the rings keep showing the last known values.
- Track: `line-strong` at 55 % opacity. Round caps.
- Sizes: small ring radius 46 with 4.6 px stroke; large (the machine needing attention) radius 70 with 6 px; gap between rings 3.4 px. On the phone's Fleet tab the large ring is radius 62.
- The **machine image** sits in the centre. Under the ring: name (700), system (`text-2`), the three values in mono, and the reason of a warning in `warn`.

### Machine images

<img src="assets/v1/ds-devices.svg" width="100%" alt="Machine image library: laptop, Mac mini, desktop, rack server, VPS and board."/>

Six line illustrations: **laptop, Mac mini, desktop, rack server, VPS, board**. 1.4 px stroke at their drawn size, round caps and joins, `gold` by default, `warn` when the machine has a warning. Vigil suggests one from the detected hardware. A user photo replaces the illustration, cropped to a circle; it stays on the user's devices, encrypted.

### Cards and tiles

- **Card:** `surface`, 1 px `line`, radius 16 (20 for large cards). Padding 20 to 24.
- **Indicator tile:** `surface`, radius 12; label in caption 700 `text-2`, qualifier ("30 d", "today") in `gold-deep`, value in heading 800. A value in a state colour only when it needs attention.
- **Concept and demo tag:** a gold pill "CONCEPT · DEMO DATA" on every illustration and in demo mode.

### Buttons

| Kind | Look | Use |
|---|---|---|
| Primary | `gold` fill, `on-gold` text, pill | One per view: **Open Keel**, **Approve**, **Pair** |
| Secondary | `surface-2` fill, `line-strong` border, `text` | Tunnel…, Terminal, Cancel |
| Quiet | Text only, `gold` | "‹ Fleet", links |
| Destructive | Secondary look with `crit` text; never the default focus | Restart server, Revoke |

In a destructive confirmation the focus starts on **Cancel**, so a stray Enter does not confirm.

### Status chips

Pill, 20 px tall, 10.5 px 700 text with 0.8 px tracking, state colour at 10 % fill and 35 % border: **Operational**, **Warning**, **Critical**, **Maintenance**.

### Tabs and toggles

Pill tabs: the active one in `gold` text on a 14 % gold fill with a 40 % gold border; inactive tabs in `text-2`. The Full / Light and period (24 h · 7 d · 30 d) toggles use the same segmented look.

### Pairing code

The 6-digit code is shown in **JetBrains Mono 600**, in two groups of three (`042 917`), in `gold` inside a card with a gold border, with one instruction below: "Compare this code with the one shown in Keel, then approve there." It is the same component in Keel and in Vigil.

### Confirmation

An inline sheet in the drawer or a bottom sheet on the phone: what will happen ("Restart nginx on prod-web-01?"), where it is recorded ("It goes into Keel's audit log"), then the biometric prompt. Critical actions add the 2FA code and, to reboot a server, typing its name.

## Iconography

16 px icons on a 1.6 px stroke with round caps, centred, in `gold` or the current text colour: QR, phone, laptop, shield, lock, key, grid, check, server, document, eye. No filled icons except the X Delta Core mark.

## Writing

- Short, plain sentences. Say what happened and what to do: "api-eu-01 · disk 86 %", not "Disk usage threshold exceeded".
- The fleet in one sentence: "All good, except api-eu-01 with disk at 86 %."
- Name the place an action is recorded: "It goes into Keel's audit log."
- No exclamation marks, no emojis.

## Source of the visuals

The boards on this page and every README image are generated by `docs/assets/tools/build_docs_assets.py` from the same values listed here (see `docs/assets/tools/xdc_style.py`). When a token changes, change it there and in the Flutter theme together.

<img src="assets/v1/footer-en.svg" width="100%" alt="XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
