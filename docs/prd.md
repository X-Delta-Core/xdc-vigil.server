<p align="right">
<img src="assets/v1/lang-en-on.svg" height="30" alt="English (this page)"/>
<a href="pt-PT/prd.md"><img src="assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="pt-BR/prd.md"><img src="assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="es/prd.md"><img src="assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="fr/prd.md"><img src="assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="de/prd.md"><img src="assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="assets/v1/page-prd-en.svg" width="100%" alt="XDC Vigil · Product requirements — what Vigil must do. Problem, users, goals, features per platform and milestones."/>

# Vigil · Product requirements

| | |
|---|---|
| **Product** | Vigil (XDC Vigil), by X Delta Core |
| **Companion of** | [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server), the management panel installed on each Linux server |
| **Status** | In development · version 0.2.0 (pre-1.0). Prototypes are published automatically on GitHub Releases (unsigned installers for Windows, macOS and Android); tags `v0.1.5` and `v0.2.0` exist. Windows and Android are the platforms in use; macOS is written but not yet run on a Mac; iOS comes later |
| **Sources** | Vigil functional and technical specification v2.2 (internal); [pairing protocol v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (authoritative for pairing and the device API) |
| **Related** | [Architecture](architecture.md) · [Vigil account](account.md) (design, not in the app) · [Design system](design-system.md) |

When this document and the pairing protocol disagree, the protocol wins: it is the contract both repositories implement. Items marked **v1** are covered by that contract today; items marked **needs protocol v2** are product requirements that the contract does not support yet. Sections describe the product as specified; where the app of version 0.2.0 does not yet do something, the text says **planned** or gives the current state.

## 1. Problem

To know whether a server is all right, its owner has to open a browser, reach the Keel panel (often through an SSH tunnel) and sign in. Nothing tells them right away when something fails, and there is no safe way to act on a server when they are away from their computer.

## 2. Users

| Who | What they need from Vigil |
|---|---|
| Developers with one or a few servers | See at a glance that production is fine; open Keel quickly when it is not |
| Agencies managing servers for clients | Many servers in one view, grouped by client; know which one needs attention first |
| IT teams | Alerts that reach the right person, and actions that stay audited in Keel |
| X Delta Core clients on a maintenance contract | A simple, trustworthy view of the servers X Delta Core runs for them |

Every user already runs **XDC Keel** on the servers they want to watch. Computers without Keel are covered later by the Vigil agent (section 5.3).

## 3. Goals and non-goals

### Goals
1. **Answer "is everything all right?" in one glance**, on the desktop and on the phone.
2. **Tell the user when something fails**, without them having to look.
3. **Let them act fast and safely**: open Keel, open a tunnel, restart a service, always confirmed on the device and audited in Keel.
4. **Make adding a server impossible to do by mistake or by an attacker**: only with a code shown in that server's own Keel (a QR code for a phone, or pasted text for a computer), with password, 2FA and a human approval.

### Non-goals
- **Not a web dashboard or a cloud service.** Server data goes from the server to the user's devices. X Delta Core does not store it.
- **Not a replacement for Keel.** Keel stays the full panel; Vigil opens it when needed.
- **No manual way to add a server.** No address field, no token entry, no shared password, ever.
- **No configuration of the server from Vigil.** Settings, deploys, domains and backups stay in Keel.

## 4. Principles

1. **Security first.** Security is the architecture, not a feature. When a requirement conflicts with security, security wins and the requirement changes.
2. **No new door on the server.** Vigil never asks the server to open a port for it, and talks to it only over a private network (Tailscale recommended), never over the public internet.
3. **Trust only from Keel, in front of a person.** A code shown inside Keel, password, 2FA, and an administrator who approves the device. Nothing outside Keel, such as the phone-to-computer link, ever grants access to a server by itself.
4. **Keys stay on the device.** Each device has its own key pair, protected by the platform keystore. Keel stores public keys only.
5. **Nothing changes without confirmation.** Every action is confirmed on the device, run by Keel and recorded in Keel's audit log. Today the confirmation is a plain dialog; confirming each action with biometrics is planned.
6. **Calm by default.** Grey when all is well. Nothing blinks without a reason.

## 5. Features per platform

### 5.1 Desktop: macOS and Windows

Windows 10 and 11 are compiled, running and tested. The macOS code is written and built by CI on macOS runners, but it has never been run on a real Mac. There is no Linux desktop build.

The desktop answers the main question from the camera notch, in three levels of detail. **There is no ordinary app window**: the strip is the app, and everything opens from it.

| Level | What the user sees |
|---|---|
| **1 · Closed notch** | A black strip extends the notch to both sides. Left: one symbol per watched thing (dot = server, small square = published site, hollow dot = no contact, very small dot = maintenance). Right: open tunnels with the time left, and the fleet's availability ring. Grey when all is well, amber for a warning, coral for critical |
| **2 · Hover** | A legend comes down with each symbol, its name and its state in one line ("admin.example.com · certificate expires in 6 d"). Footer: "Click to open · right-click for Settings" |
| **3 · Click: the fleet drawer** | A click, the tray or menu-bar icon, or `Ctrl+Alt+V` / `⌃⌥V` opens it. Header with a one-line summary, a Completo / Leve switch, **Análise** and **Definições**; every machine as three concentric rings (disk, memory, CPU) around its photo, the one needing attention larger and in the middle; a dashed slot to pair another; in Completo, an indicator strip (target: cards for the top alert, the active tunnel and the latest activity); a search bar; the ring legend. The server page, pairing, the phone link, settings and analysis open inside the drawer. Under the fleet numbers, a status line shows when the data was last refreshed, whether a phone is linked, and the version or a pending update |

Behaviour of states on the strip:

| State | Behaviour |
|---|---|
| All good | Grey symbols only |
| Warning (disk, memory, certificate expiring) | The symbol turns amber and the strip shows the reason for 4 s |
| Critical (service stopped, site down) | Coral, pulsing, and a message that stays until seen; sending it to the phone is planned (needs push, protocol v2) |
| No contact | Hollow symbol and the time since the last contact |

**Machine photos.** Each machine has a photo of its type so it can be recognised at a glance: Mac mini, Mac Studio, Mac Pro, iMac, MacBook, laptop, desktop, mini PC, Raspberry Pi, NAS, VPS, cloud, container, phone, or a generic server when the type is unknown. Keel detects the type (`server.hardware.kind`) and an administrator can correct it in Keel; Vigil follows what Keel reports and has no picker of its own. The photos ship with the app; no photo of the user's own machines is taken or sent.

**Server page** (inside the drawer, with "‹ Fleet" to go back): rings and photo, name, state, model and system, link type, uptime and temperature; primary actions **Open Keel** and **Tunnel…** (the 15-minute tunnel, admin); **Terminal** (admin) is planned.

Today the server page has four tabs: Desempenho, Diagnóstico, Alertas and Acesso. The table below is the target design, not what the app shows yet:

| Tab | Content |
|---|---|
| Performance | CPU, memory and network charts (24 h) and a system table |
| Disks | Each volume with used and free space, a forecast of when it fills at the current rate, read and write rates, SMART health |
| Access | Today's summary and the latest accesses: Keel sessions, actions made from Vigil, SSH by key, refused attempts with source IP and the block applied |
| Services | systemd services and Docker containers with state, memory, uptime and *Restart* |
| Actions | Grid of quick actions (section 8) |

Confirmations appear in the drawer itself ("Restart nginx on prod-web-01? It goes into Keel's audit log."), then the result. Service-level actions need protocol v2; see section 8.

**Análise**, opened from the drawer (today: a table of every server's current values), with the target of a 24 h, 7 d or 30 d period: indicators (availability, CPU average and peak, traffic, blocked access, open alerts), a comparison table of every machine, CPU trends of the busiest machines, a disk forecast sorted by the one that fills first, access per day and the IPs with the most attempts, open alerts and tunnels in use, and a PDF report of the period. History is kept encrypted on the device; no X Delta Core server stores it.

**Other desktop surfaces:**
- **Tray and menu bar:** an icon in the Windows notification area and the macOS menu bar, with Abrir a frota, Adicionar servidor (código), Ligar telemóvel, Definições and Sair do Vigil. Planned on macOS: a menu-bar panel with the fleet in one sentence, a small ring per server, a "Needs you" list and shortcuts.
- **Windows and Macs without a notch:** the same row of symbols in a black capsule centred at the top of the screen, always on top, with the same legend and drawer. Shortcut `Ctrl+Alt+V` (`⌃⌥V` on macOS).
- **Start with the system:** opt-in in Definições, off by default.
- **Settings (today):** start with the system, the phone link, updates and the licence. Planned: alerts and thresholds, appearance (accent, density, ring metrics, what the closed notch shows: all signals, alerts only, or nothing), open on hover, sound and global shortcut, always with "restore defaults".
- **First run (planned):** explains pairing by QR code, asks for the permissions needed (notifications; the camera only where a camera is used) and lets the user pick Full or Light.
- **Demo mode** with fictitious data, for presentations and public screenshots without exposing real servers.

### 5.2 Mobile: Android first, iOS later

The Android app is built and used; a test on a physical Android phone is still pending. iOS comes later (needs version 15.5 or newer, TestFlight or the App Store; CI builds it unsigned).

The phone has three tabs (Frota, Alertas, Definições) in a floating bar, gold accent, dark theme only:

| Tab | Content |
|---|---|
| **Fleet** (Frota) | A search field, the fleet in one sentence, the server that needs attention in large rings, the others in small cards, and counters (sites published, active alerts, servers in contact) |
| **Alerts** (Alertas) | Chronological list of alerts from Keel. *Acknowledge* and *Silence* are planned (need protocol v2) |
| **Settings** (Definições) | Computadores (link a computer), Código e biometria (app lock), this device (key fingerprint), Rede privada (Tailscale shortcut), Atualizações, Serviços de IA (shortcuts that open Claude, ChatGPT, Gemini and Grok in the system browser; Vigil handles no login or data for them) and Sobre |

**Server detail:** rings and photo; CPU, memory, disk and network; running processes; **Open Keel** (only through the server's own tunnel); quick actions: *Túnel 15 min* (Administrador), *Atualizar*, *Reiniciar projeto* (queues a restart in Keel, after a confirmation) and *Copiar resumo*; a CPU, memory and disk history chart where Keel provides one; the sites list; alerts; the latest deployment and restart status of projects (Keel 0.9.2 or newer); *Remover deste dispositivo*. Planned: 1 h, 24 h and 7 d charts, systemd services and Docker containers, HTTPS certificate days and last backup.

**Platform extras:** app lock with a PIN and, optionally, biometrics (implemented on phones; section 10). Planned: home-screen widgets (read-only: state and number of alerts); push notifications without sensitive data in the text by default (**needs protocol v2**).

The phone is the device that scans Keel's QR code and that shares servers with the user's computers (section 6.3). A desktop without a phone can pair directly with a code pasted from Keel (section 6.3).

### 5.3 Vigil agent: Macs and PCs without Keel (planned)

A light, signed and notarised agent (`.pkg` on macOS, `.msi` on Windows) for work computers. It pairs the same way (the agent shows a single-use QR code), sends metrics only (CPU, GPU, memory, temperature, disks, connected devices, top apps) and allows a short, fixed list of safe actions with preview and confirmation (clear caches that rebuild themselves, empty the bin, eject a disk, restart an app). No tunnels, no terminal, no file access. Its protocol is not defined yet.

## 6. Pairing

### 6.1 Requirements (v1)

| # | Requirement |
|---|---|
| P1 | A server is added **only with a code shown in that server's own Keel**: scanned as a QR code by a phone, or pasted as text on a computer without a phone (contract section 1.1). There is no field for an address, IP, token or password, and no other path |
| P2 | Keel shows the code only to a signed-in administrator who has just re-entered their password and their 2FA code, and who chose the device role. Keel refuses to create an offer while 2FA is off on that account |
| P3 | The code is **single use** and valid for **120 seconds** (a code for a computer: **5 minutes**). It carries the panel address, the token and **Keel's public identity key** |
| P4 | The device **pins Keel's key from the code** before any network traffic and verifies Keel's signature over the pairing transcript. A mismatch stops pairing, with no way to continue |
| P5 | The device creates its own **Ed25519** key pair; the private key is protected by the platform keystore and never leaves the device |
| P6 | Both screens show the same **6-digit code**. Pairing completes only after the administrator compares it and clicks **Approve** in Keel. Unapproved requests expire after **5 minutes** |
| P7 | Keel stores the device's public key, name, platform and role, the account that paired it, the phone that delegated it (for a desktop), the panel address and when and from which IP it was last seen. Never a private key |
| P8 | Every later request is **signed**, time-bound and single-use (section 10) |
| P9 | **Private network only.** Vigil reaches Keel only over a private network shared by the server and the user's devices: Tailscale (recommended), NetBird, ZeroTier, the local network or another VPN. The address in Keel's code is the server's private address; Keel refuses to create a code until the network is ready and refuses Vigil requests from outside private ranges. The app shows a checklist before pairing and, when a device is off the network, says so and offers to open or install Tailscale |

### 6.2 What the user does

1. Once: in Keel, **Settings → Vigil → Rede privada da aplicação**, set up Tailscale (or another private network); install Tailscale on the phone and sign in with the same account.
2. In Keel: **Settings → Vigil → Pair**, password and 2FA, choose the role. A QR code appears.
3. On the phone: in **Frota**, add a server, confirm the private-network checklist, scan the code.
4. The phone shows a 6-digit code. In Keel, the administrator checks it matches and approves.
5. The server appears in the fleet on the phone.

Target: from QR code to the first chart in **less than 60 seconds** (section 12).

### 6.3 Desktop: by phone link or by code

**By direct phone link (implemented).** There is no relay and no online account: nothing is stored on X Delta Core servers. On the computer, **Ligar telemóvel** shows once a QR code with its public key, its Tailscale addresses and a secret; the computer then listens permanently while Vigil runs (TCP port 47390, or one of the next nine). The phone scans it once (**Definições › Computadores**) and keeps it in the system keystore. Whenever the phone holds an Administrator pairing that the computer lacks and the computer is reachable (same Tailscale network), the phone asks that server's Keel to register the computer's key (`POST /api/vigil/v1/devices`, admin role); Keel decides and signs the grant. The phone seals the grants with the secret and posts them to the computer, which checks every Keel signature (contract section 6.1) and adds the servers, then makes its first signed request to each. This runs after each pairing, when the app returns to the foreground and every 2 minutes while it is open. Operator pairings cannot be shared. Removing a server on the phone removes it, and revokes the computer's own access in Keel, on the computer too; the computer reports what it holds. On Windows the link page offers **Permitir na firewall** (one administrator prompt). Keel accepts at most 5 desktops per phone.

**By code ("Adicionar com código").** For someone without a phone. In Keel, the administrator chooses a code for a computer (password and 2FA as always) and copies it; it is valid for **5 minutes** and single use, and it is a secret for that time. The desktop pastes it, pins Keel's key from it, claims as a computer and shows the 6-digit code; the administrator approves it in Keel. A desktop paired this way is a top-level device: it cannot delegate servers to other devices.

Revoking a phone in Keel also revokes every desktop it delegated.

### 6.4 Losing a device

The user revokes it in **Settings → Vigil** in Keel (or from another paired device, **needs protocol v2**). Its key stops being accepted at once. A device can also unpair itself from a server (`DELETE /api/vigil/v1/devices/self`), after which it removes that server's binding. The device key is shared by every server the device is paired with, so it stays until the app's data is erased.

### 6.5 Vigil account (optional)

**Status: not in the app.** The online Vigil account was removed from the app and the Rust core in 0.2.0; nothing in the app signs in or syncs, and the direct phone link (section 6.3) replaced the account mailbox. What remains is the server-side module (`Xdc.Modules.Vigil` in xdc-api) and the design in [account.md](account.md), kept as the specification and for a possible return. The requirements below describe that design.

The Vigil account would keep the same server list on all of a user's devices and carry the phone-to-computer hand-off without a shared network. The full design is in [account.md](account.md).

| # | Requirement |
|---|---|
| A1 | The account is **optional**; every feature of Vigil works without it |
| A2 | Sign-in with **Google** (system browser) or the **X Delta Core account** (e-mail, password and the two-step code when enabled). No other provider |
| A3 | **Zero knowledge:** the server list is encrypted on the devices with a vault key the account server never sees |
| A4 | A new device is **pending** until a trusted device approves it after the user compares the same **6-digit code** on both screens |
| A5 | The account **never grants access to a server**: each device keeps its own Keel pairing and key, and Keel keys are never synced |
| A6 | With the app open, a phone that is **Administrator** on a server delegates it to the account's computers and sends it through the account mailbox; servers where it is only Operator show on the computer as "abrir no telemóvel para autorizar" |
| A7 | Revoking a device from the account rotates the vault key; losing every device loses the vault, and the app warns before starting a new, empty one |

## 7. Tunnels

| Requirement | Status |
|---|---|
| **Open Keel** gets a one-time link from Keel that signs the user into the dashboard (valid 60 s, single use). In 0.2.0 it opens only through the server's own tunnel (needs Keel 0.9.2 or newer): an administrator device opens the 15-minute tunnel first; an operator device cannot open it. The link opens in the system browser | v1 (`POST /api/vigil/v1/dashboard`, operator; tunnel: admin) |
| **Temporary Keel access tunnel** for servers only reachable through Keel's own tunnel: 5 to 120 minutes, address and expiry returned by Keel, closable early | v1 (`POST` / `DELETE /api/vigil/v1/tunnel`, admin) |
| Every open tunnel is visible on the notch strip and in the drawer, with its countdown and a *Close* button | v1 (client side) |
| On the desktop, local ports only on `127.0.0.1`, never another interface | Requirement for any local forwarding |
| Tunnels to other allowed destinations (staging site, database, cache), with the allowed list kept in Keel per server and a minimum role per destination | Needs protocol v2 |
| On the phone, Keel opens in a secure in-app view, not the system browser | Needs protocol v2 (the v1 link is meant for a browser) |

## 8. Quick actions

All actions are **run by Keel**; Vigil only asks. Keel shows and records the result. In the *Confirmation* column, "Biometrics" is the target: today the actions that exist ask for a plain confirmation dialog, and per-action biometrics are planned. The phone also has *Reiniciar projeto*, which queues a restart of a project in Keel (Keel 0.9.2) after a confirmation.

| Action | Desktop | Mobile | Role | Confirmation | Status |
|---|:-:|:-:|---|---|---|
| Open Keel (full panel) | Yes | Yes | Operator | Biometrics | v1 |
| Open Keel access tunnel | Yes | Limited | Admin | Biometrics + 2FA | v1 |
| Restart a systemd service | Yes | Yes | Operator | Biometrics | Needs protocol v2 |
| Restart or stop a Docker container | Yes | Yes | Operator | Biometrics | Needs protocol v2 |
| Recent logs (200 lines) | Yes | Yes | Operator | None | Needs protocol v2 |
| Backup now | Yes | Yes | Operator | Biometrics | Needs protocol v2 |
| Renew an HTTPS certificate | Yes | Yes | Operator | Biometrics | Needs protocol v2 |
| Maintenance mode | Yes | Yes | Admin | Biometrics + 2FA | Needs protocol v2 |
| Terminal | Yes | No | Admin | Biometrics + 2FA | Needs protocol v2 |
| Restart the server | Yes | Yes | Admin | Biometrics + 2FA + typing the server name | Needs protocol v2 |

## 9. Roles

The role is chosen in Keel when the pairing offer is made, and the device can be revoked there at any time. Keel has no way to change the role of a paired device: to change it, revoke the device and pair it again.

| Capability | Operator | Admin |
|---|:-:|:-:|
| See state, metrics and alerts | Yes | Yes |
| Open the Keel dashboard (one-time link) | Yes | Yes |
| Open and close the Keel access tunnel | No | Yes |
| Delegate a desktop | No | Yes |
| Unpair itself | Yes | Yes |

The specification also describes a **read-only** role (state and alerts only). Protocol v1 has operator and admin only; a read-only role needs protocol v2.

## 10. Non-functional requirements

### Security (first)
- Pairing exactly as in section 6. Any failed check stops the flow; there is no "continue anyway".
- Every request after pairing carries `X-Vigil-Device`, `X-Vigil-Time`, `X-Vigil-Nonce` and an Ed25519 `X-Vigil-Signature` over method, path, time, nonce and body hash. No bearer tokens.
- Private network only (P9): Keel answers Vigil only from private address ranges. HTTPS where the network provides it (Tailscale Serve), otherwise plain HTTP on the private network with a visible warning; no redirects followed; responses capped in size.
- Passwords and 2FA codes travel to Keel and are never stored by Vigil.
- Stored on the device, sealed by the platform keystore: the device key and the paired servers (address, pinned Keel key, device id, role). Planned: preferences and a cache of recent metrics. Never stored: passwords, 2FA codes, file contents, environment variables, database credentials.
- App lock (implemented on phones only, not on the desktop): a PIN whose minimum length Keel supplies and, optionally, biometrics; the app locks when it goes to the background, with a back-off after wrong attempts. Planned: biometric confirmation of each action and a configurable lock delay.
- Screens hidden from the app switcher and screenshots blocked on Android (`FLAG_SECURE`); backups disabled.
- Planned: a rooted or jailbroken device gets a warning and, by default, cannot run admin actions.
- Every trust decision lives in the shared Rust core and is covered by tests and cross-check vectors with Keel.

### Privacy
- No analytics or tracking of server data. Server data goes only to the user's devices.
- Demo mode for any public screenshot or presentation.

### Performance and calm
- Near-zero cost at rest on the desktop: redraw only when new data arrives.
- Metrics every 2 s while a drawer or server page is open, every 60 s in the background (target; the v1 API is polled, and there is no background sync yet).

### Accessibility
- Every state is told by shape as well as colour (dot, square, hollow, small dot; text in the legend).
- "Reduce motion" turns the drawer's transformation into a quick fade and stops non-essential animation.
- Keyboard access to the drawer and command bar on the desktop.

### Integrity of the code
- Every source file carries an `XDC-SIG` signature line (`python scripts/sign.py`), checked in CI. The installers are **not** code-signed yet (no Windows certificate and no Apple Developer account), so SmartScreen and Gatekeeper warn on first install; Android builds use the signing key from the CI secrets.
- **Updates** are installed only when signed with the X Delta Core release key pinned in the app (pinned since 2026-12-08, so in-app updates are on), never to an older version, and only after every file is checked against the signed manifest. The user chooses when to install, or turns on automatic installation where the platform can do it; a desktop update that does not start goes back to the previous version on its own. Android uses the system installer; iOS updates will come from the App Store ([architecture](architecture.md#updates)).

## 11. Alerts

Alert rules are **evaluated by Keel**, so they do not depend on Vigil being open. Defaults from the specification:

| Rule | Condition | Severity |
|---|---|---|
| Server out of contact | No contact for 90 s | Critical |
| Service stopped | A monitored service is inactive | Critical |
| Site down | A published site fails to answer 3 times in a row | Critical |
| Disk almost full | Above 90 % for 10 min | High |
| Memory exhausted | Above 95 % for 5 min | High |
| Certificate expiring | Less than 7 days | High |
| Backup failed | Last backup failed or is older than 26 h | Medium |
| High CPU | Above 90 % for 15 min | Medium |
| Keel out of date | More than 2 versions behind | Low |

In v1 Vigil reads recent alerts with `GET /api/vigil/v1/alerts`. Push delivery (encrypted end to end, through a relay) and acknowledging or silencing an alert from Vigil **need protocol v2**. A "do not disturb" schedule with an exception for critical alerts is a client-side setting.

## 12. Success metrics

Targets from the specification. They are goals to measure against once the app runs, not results.

| Metric | Target |
|---|---|
| From QR code to the first chart | Less than 60 s |
| Critical alert on the device after Keel detects it | Less than 10 s (needs push, v2) |
| Opening Keel from the desktop | Less than 3 s |
| Ports opened on servers because of Vigil | Zero |
| Actions run without confirmation and an audit record | Zero |

## 13. Milestones

Adapted from the specification's delivery plan to the chosen stack (Flutter and a shared Rust core). Each milestone ends with a check that can be demonstrated. State in 0.2.0: milestone 0 is done; milestones 1 and 3 are largely built (Windows runs; the Android app is built and awaits a test on a physical phone); milestone 2 is written but never run on a Mac; milestones 4 to 7 are not started.

| Milestone | Delivers | Done when |
|---|---|---|
| **0 · Core and protocol** | `vigil-core` (QR, pairing, keys, signed requests, Keel client), cross-check vectors, Keel's Vigil module | A device pairs with a Keel test server and reads its summary, and Keel's audit log shows it |
| **1 · Android** | Phone app: pairing by QR code, Fleet, Alerts, Settings, keystore, app lock with PIN and biometrics, link to the user's computers | Pair a server from the phone and open Keel from it |
| **2 · macOS** | Notch strip, legend, drawer with rings, server page, menu-bar item and panel, link with the phone | Open Keel of a remote server in 2 clicks, with no port opened on it |
| **3 · Windows** | Capsule, legend, drawer, tray menu, Windows Hello | Parity with macOS |
| **4 · Security review** | External security review and penetration test of the protocol and the apps | No critical or high finding open |
| **5 · Protocol v2** | Relay for servers without a public address, encrypted push, quick actions beyond v1, read-only role, signed responses | Agreed and implemented in Vigil and Keel together |
| **6 · iOS** | iOS app and widgets | Parity with Android |
| **7 · Vigil agent** | Agent for Macs and PCs without Keel | Pair a work computer and see its metrics |

## 14. Risks and open decisions

| Topic | Risk or question | Current answer |
|---|---|---|
| Notch on macOS | Apple has no official API for the notch | The app's own borderless window above the menu bar, placed with the screen's auxiliary top areas, letting clicks through outside the strip; a capsule on screens without a notch |
| Ed25519 and hardware keystores | The Secure Enclave signs with P-256 only; Ed25519 in Android Keystore depends on the device | The Ed25519 seed is sealed by the platform keystore and used only inside the Rust core to sign (see [architecture](architecture.md#keys-and-keystores)) |
| Desktop link without a shared network | The phone-to-computer link needs both devices to reach each other, in practice on the same Tailscale network | Contract 6.1 covers the delegation; the account mailbox that would carry it elsewhere is not in the app; a computer without a phone can pair with a code from Keel |
| Response authenticity after pairing | v1 signs requests, not responses; responses rely on TLS | Proposed for v2: Keel signs responses with its identity key |
| Self-signed panels | A panel with a self-signed certificate cannot be reached | Option for v2: carry a TLS key hash in the QR code |
| App store review | Apps with a terminal and tunnels may be questioned | Terminal on the desktop only; on iOS, tunnels only for the in-app Keel view |
| Losing access | The user loses the only paired device and the password | Keel stays reachable in the browser; recovery happens there |

<img src="assets/v1/footer-en.svg" width="100%" alt="XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
