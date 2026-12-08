<p align="right">
<img src="assets/v1/lang-en-on.svg" height="30" alt="English (this page)"/>
<a href="pt-PT/README.md"><img src="assets/v1/lang-pt-PT.svg" height="30" alt="Português (summary)"/></a>
<a href="pt-BR/README.md"><img src="assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil) (summary)"/></a>
<a href="es/README.md"><img src="assets/v1/lang-es.svg" height="30" alt="Español (summary)"/></a>
<a href="fr/README.md"><img src="assets/v1/lang-fr.svg" height="30" alt="Français (summary)"/></a>
<a href="de/README.md"><img src="assets/v1/lang-de.svg" height="30" alt="Deutsch (summary)"/></a>
</p>

<img src="assets/v1/page-prd-en.svg" width="100%" alt="XDC Vigil · Product requirements — what Vigil must do. Problem, users, goals, features per platform and milestones."/>

# Vigil · Product requirements

| | |
|---|---|
| **Product** | Vigil (XDC Vigil), by X Delta Core |
| **Companion of** | XDC Keel, the management panel installed on each Linux server |
| **Status** | In development · version 0.1.0, unreleased |
| **Sources** | Vigil functional and technical specification v2.2 (internal); [pairing protocol v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (authoritative for pairing and the device API) |
| **Related** | [Architecture](architecture.md) · [Design system](design-system.md) |

When this document and the pairing protocol disagree, the protocol wins: it is the contract both repositories implement. Items marked **v1** are covered by that contract today; items marked **needs protocol v2** are product requirements that the contract does not support yet.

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
4. **Make adding a server impossible to do by mistake or by an attacker**: only by scanning the QR code shown in that server's own Keel, with password, 2FA and a human approval.

### Non-goals
- **Not a web dashboard or a cloud service.** Server data goes from the server to the user's devices. X Delta Core does not store it.
- **Not a replacement for Keel.** Keel stays the full panel; Vigil opens it when needed.
- **No manual way to add a server.** No address field, no token entry, no shared password, ever.
- **No configuration of the server from Vigil.** Settings, deploys, domains and backups stay in Keel.

## 4. Principles

1. **Security first.** Security is the architecture, not a feature. When a requirement conflicts with security, security wins and the requirement changes.
2. **No new door on the server.** Vigil never asks the server to open a port for it.
3. **Trust only from Keel, in front of a person.** QR code inside Keel, password, 2FA, and an administrator who approves the device.
4. **Keys stay on the device.** Each device has its own key pair, protected by the platform keystore. Keel stores public keys only.
5. **Nothing changes without confirmation.** Every action is confirmed on the device, run by Keel and recorded in Keel's audit log.
6. **Calm by default.** Grey when all is well. Nothing blinks without a reason.

## 5. Features per platform

### 5.1 Desktop: macOS and Windows

The desktop answers the main question from the camera notch, in three levels of detail.

| Level | What the user sees |
|---|---|
| **1 · Closed notch** | A black strip extends the notch to both sides. Left: one symbol per watched thing (dot = server, small square = published site, hollow dot = no contact, very small dot = maintenance). Right: open tunnels with the time left, and the fleet's availability ring. Grey when all is well, amber for a warning, coral for critical |
| **2 · Hover** | A legend comes down with each symbol, its name and its state in one line ("admin.example.com · certificate expires in 6 d"). Footer: "Click to open · right-click for Settings" |
| **3 · Click: the fleet drawer** | Header with a one-line summary and a Full / Light switch; every machine as three concentric rings (disk, memory, CPU) around its own image, the one needing attention larger and in the middle; a dashed slot to pair another; in Full mode, an indicator strip, cards for the top alert, the active tunnel and the latest activity; a search and command bar (`Ctrl+Alt+V` / `⌃⌥V`); the ring legend |

Behaviour of states on the strip:

| State | Behaviour |
|---|---|
| All good | Grey symbols only |
| Warning (disk, memory, certificate expiring) | The symbol turns amber and the strip shows the reason for 4 s |
| Critical (service stopped, site down) | Coral, pulsing, and a message that stays until seen; also sent to the phone |
| No contact | Hollow symbol and the time since the last contact |

**Machine images.** Each machine has an image so it can be recognised at a glance: one of the library illustrations (laptop, Mac mini, desktop, rack server, VPS, board) or the user's own photo, cropped automatically. Vigil suggests an illustration from the detected hardware. Photos stay only on the user's devices, encrypted like the rest of the data.

**Server page** (inside the drawer, with "‹ Fleet" to go back): rings and image, name, state, model and system, link type, uptime and temperature; primary actions **Open Keel**, **Tunnel…** and **Terminal** (admin); tabs:

| Tab | Content |
|---|---|
| Performance | CPU, memory and network charts (24 h) and a system table |
| Disks | Each volume with used and free space, a forecast of when it fills at the current rate, read and write rates, SMART health |
| Access | Today's summary and the latest accesses: Keel sessions, actions made from Vigil, SSH by key, refused attempts with source IP and the block applied |
| Services | systemd services and Docker containers with state, memory, uptime and *Restart* |
| Actions | Grid of quick actions (section 8) |

Confirmations appear in the drawer itself ("Restart nginx on prod-web-01? It goes into Keel's audit log."), then the result.

**Main window** for longer tasks, opening on **Analysis** with a 24 h, 7 d or 30 d period: indicators (availability, CPU average and peak, traffic, blocked access, open alerts), a comparison table of every machine, CPU trends of the busiest machines, a disk forecast sorted by the one that fills first, access per day and the IPs with the most attempts, open alerts and tunnels in use, and a PDF report of the period. History is kept encrypted on the device; no X Delta Core server stores it.

**Other desktop surfaces:**
- **Menu bar panel (macOS):** the fleet in one sentence, a small ring per server, a "Needs you" list and shortcuts.
- **Windows and Macs without a notch:** the same row of symbols in a black capsule centred at the top of the screen, with the same legend and drawer. On Windows, also a tray icon and flyout. Shortcut `Ctrl+Alt+V`.
- **Settings:** servers, alerts and thresholds, appearance (accent, density, ring metrics, what the closed notch shows: all signals, alerts only, or nothing), open on hover, sound and global shortcut, always with "restore defaults".
- **First run:** explains pairing by QR code, asks for the permissions needed (notifications; the camera only where a camera is used) and lets the user pick Full or Light.
- **Demo mode** with fictitious data, for presentations and public screenshots without exposing real servers.

### 5.2 Mobile: Android first, iOS later

| Tab | Content |
|---|---|
| **Fleet** | The fleet in one sentence, the server that needs attention in large rings, the others in small rings, the main indicators. Pull to refresh |
| **Alerts** | Chronological list with *Acknowledge*, *Silence* and *Open server* |
| **Tunnels** | Active tunnels and a shortcut to open Keel |
| **Account** | Devices, security, notifications, appearance |

**Server detail:** live CPU, memory, disk, network and load with 1 h, 24 h and 7 d charts; systemd services and Docker containers; published sites, HTTPS certificates and days until they expire; last backup; quick actions; **Open Keel**.

**Platform extras:** home-screen widgets (read-only: state and number of alerts); app lock with biometrics or a PIN; push notifications without sensitive data in the text by default (**needs protocol v2**).

The phone is the **only device that pairs with Keel directly**: it scans Keel's QR code, and it is the device that delegates servers to the user's desktops (section 6.3).

### 5.3 Vigil agent: Macs and PCs without Keel (planned)

A light, signed and notarised agent (`.pkg` on macOS, `.msi` on Windows) for work computers. It pairs the same way (the agent shows a single-use QR code), sends metrics only (CPU, GPU, memory, temperature, disks, connected devices, top apps) and allows a short, fixed list of safe actions with preview and confirmation (clear caches that rebuild themselves, empty the bin, eject a disk, restart an app). No tunnels, no terminal, no file access. Its protocol is not defined yet.

## 6. Pairing

### 6.1 Requirements (v1)

| # | Requirement |
|---|---|
| P1 | A server is added **only from a phone**, by scanning the QR code shown in that server's own Keel. There is no field for an address, IP, token or password, and no other path |
| P2 | Keel shows the QR code only to a signed-in administrator who has just re-entered their password and, when enabled, their 2FA code, and who chose the device role |
| P3 | The QR code is **single use** and valid for **120 seconds**. It carries the panel address, the token and **Keel's public identity key** |
| P4 | The phone **pins Keel's key from the QR code** before any network traffic and verifies Keel's signature over the pairing transcript. A mismatch stops pairing, with no way to continue |
| P5 | The phone creates its own **Ed25519** key pair; the private key is protected by the platform keystore and never leaves the device |
| P6 | Both screens show the same **6-digit code**. Pairing completes only after the administrator compares it and clicks **Approve** in Keel. Unapproved requests expire after **5 minutes** |
| P7 | Keel stores only the device's public key, name, platform and role |
| P8 | Every later request is **signed**, time-bound and single-use (section 10) |

### 6.2 What the user does

1. In Keel: **Settings → Vigil → Pair**, password and 2FA, choose the role. A QR code appears.
2. On the phone: **Fleet → Pair**, scan the code.
3. The phone shows a 6-digit code. In Keel, the administrator checks it matches and approves.
4. The server appears in the fleet on the phone.

Target: from QR code to the first chart in **less than 60 seconds** (section 12).

### 6.3 Desktop by delegation

The desktop app never pairs with Keel directly. It shows its own QR code with its public key; the paired phone scans it and registers the desktop with Keel (`POST /api/vigil/v1/devices`, admin role). The desktop then receives the server binding from the phone over the local network, sealed with a secret shown only on the desktop screen, and proves Keel accepted it with a signed request. Keel signs each delegation, so the desktop only accepts servers that Keel itself authorised for its key (contract section 6.1). Phone and desktop must be on the same local network in v1.

Revoking a phone in Keel also revokes every desktop it delegated.

### 6.4 Losing a device

The user revokes it in **Settings → Vigil** in Keel (or from another paired device, **needs protocol v2**). Its key stops being accepted at once. A device can also unpair itself (`DELETE /api/vigil/v1/devices/self`), after which it deletes its keys.

## 7. Tunnels

| Requirement | Status |
|---|---|
| **Open Keel** gets a one-time link from Keel that signs the user into the dashboard (valid 60 s, single use). On the desktop it opens in the browser | v1 (`POST /api/vigil/v1/dashboard`, operator) |
| **Temporary Keel access tunnel** for servers only reachable through Keel's own tunnel: 5 to 120 minutes, address and expiry returned by Keel, closable early | v1 (`POST` / `DELETE /api/vigil/v1/tunnel`, admin) |
| Every open tunnel is visible on the notch strip and in the drawer, with its countdown and a *Close* button | v1 (client side) |
| On the desktop, local ports only on `127.0.0.1`, never another interface | Requirement for any local forwarding |
| Tunnels to other allowed destinations (staging site, database, cache), with the allowed list kept in Keel per server and a minimum role per destination | Needs protocol v2 |
| On the phone, Keel opens in a secure in-app view, not the system browser | Needs protocol v2 (the v1 link is meant for a browser) |

## 8. Quick actions

All actions are **run by Keel**; Vigil only asks. Keel shows and records the result.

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

The role is chosen in Keel when the device is approved, and can be changed or revoked there at any time.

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
- HTTPS only; no redirects followed; responses capped in size.
- Passwords and 2FA codes travel to Keel and are never stored by Vigil.
- Stored on the device, encrypted at rest: paired servers (address, pinned Keel key, device id, role), preferences, a cache of recent metrics. Never stored: passwords, 2FA codes, file contents, environment variables, database credentials.
- App lock with biometrics or PIN; automatic lock after a period in the background (default 2 minutes, configurable).
- Sensitive screens hidden from the app switcher; screenshots blocked on Android (`FLAG_SECURE`).
- A rooted or jailbroken device gets a warning and, by default, cannot run admin actions.
- Every trust decision lives in the shared Rust core and is covered by tests and cross-check vectors with Keel.

### Privacy
- No analytics or tracking of server data. Server data goes only to the user's devices.
- Demo mode for any public screenshot or presentation.

### Performance and calm
- Near-zero cost at rest on the desktop: redraw only when new data arrives.
- Metrics every 2 s while a drawer or server page is open, every 60 s in the background (target; the v1 API is polled).

### Accessibility
- Every state is told by shape as well as colour (dot, square, hollow, small dot; text in the legend).
- "Reduce motion" turns the drawer's transformation into a quick fade and stops non-essential animation.
- Keyboard access to the drawer and command bar on the desktop.

### Integrity of the code
- Every source file carries an `XDC-SIG` signature line (`python scripts/sign.py`), checked in CI. Release builds are signed (and notarised on macOS).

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

Adapted from the specification's delivery plan to the chosen stack (Flutter and a shared Rust core). Each milestone ends with a check that can be demonstrated.

| Milestone | Delivers | Done when |
|---|---|---|
| **0 · Core and protocol** | `vigil-core` (QR, pairing, keys, signed requests, Keel client), cross-check vectors, Keel's Vigil module | A device pairs with a Keel test server and reads its summary, and Keel's audit log shows it |
| **1 · Android** | Phone app: pairing by QR code, Fleet, Alerts, Tunnels, Account, keystore, biometrics | Pair a server from the phone and open Keel from it |
| **2 · macOS** | Notch strip, legend, drawer with rings, server page, menu bar panel, delegation from the phone | Open Keel of a remote server in 2 clicks, with no port opened on it |
| **3 · Windows** | Capsule, tray and flyout, Windows Hello | Parity with macOS |
| **4 · Security review** | External security review and penetration test of the protocol and the apps | No critical or high finding open |
| **5 · Protocol v2** | Relay for servers without a public address, encrypted push, quick actions beyond v1, read-only role, signed responses | Agreed and implemented in Vigil and Keel together |
| **6 · iOS** | iOS app and widgets | Parity with Android |
| **7 · Vigil agent** | Agent for Macs and PCs without Keel | Pair a work computer and see its metrics |

## 14. Risks and open decisions

| Topic | Risk or question | Current answer |
|---|---|---|
| Notch on macOS | Apple has no official API for the notch | A borderless `NSPanel` above the menu bar, placed with the screen's auxiliary top areas; a capsule on screens without a notch |
| Ed25519 and hardware keystores | The Secure Enclave signs with P-256 only; Ed25519 in Android Keystore depends on the device | The Ed25519 seed is sealed by the platform keystore and used only inside the Rust core to sign (see [architecture](architecture.md#keys-and-keystores)) |
| Desktop delegation without a shared network | The hand-off needs phone and desktop on the same local network | Contract 6.1 covers the local case; a different network uses the v2 relay |
| Response authenticity after pairing | v1 signs requests, not responses; responses rely on TLS | Proposed for v2: Keel signs responses with its identity key |
| Self-signed panels | A panel with a self-signed certificate cannot be reached | Option for v2: carry a TLS key hash in the QR code |
| App store review | Apps with a terminal and tunnels may be questioned | Terminal on the desktop only; on iOS, tunnels only for the in-app Keel view |
| Losing access | The user loses the only paired device and the password | Keel stays reachable in the browser; recovery happens there |

<img src="assets/v1/footer-en.svg" width="100%" alt="XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
