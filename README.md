<div align="center">

<img src="docs/assets/v1/header-en.svg" width="100%" alt="XDC Vigil — companion app for XDC Keel. Your servers always in view on the desktop and the phone, added only with a code shown in Keel. In development."/>

<br/><br/>

<a href="#download"><img src="docs/assets/v1/btn-download-en.svg" height="46" alt="Download"/></a>&nbsp;
<a href="#pairing"><img src="docs/assets/v1/btn-pairing-en.svg" height="46" alt="Pairing"/></a>&nbsp;
<a href="#screens"><img src="docs/assets/v1/btn-screens-en.svg" height="46" alt="Screens"/></a>&nbsp;
<a href="#security-model"><img src="docs/assets/v1/btn-security-en.svg" height="46" alt="Security"/></a>

<p>
<img src="docs/assets/v1/lang-en-on.svg" height="30" alt="English (this page)"/>
<a href="docs/pt-PT/README.md"><img src="docs/assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="docs/pt-BR/README.md"><img src="docs/assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="docs/es/README.md"><img src="docs/assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="docs/fr/README.md"><img src="docs/assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="docs/de/README.md"><img src="docs/assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

</div>

> **Status: version 0.2.0, a prototype in development.** Windows is built and running; the Android app is built but still waits for a test on a physical phone; macOS is written but has never been run on a Mac; iOS comes later. Every change to `main` publishes an unsigned prototype automatically, and the tags `v0.1.5` and `v0.2.0` exist in the repository. What changes in each version is in the [CHANGELOG](CHANGELOG.md). The animated pictures below are **real app screens rendered from the app's code with demo data** (`demo-*.example` servers), not screen recordings and not a real fleet; the SVG cards are early concept art.

<a name="download"></a>
<img src="docs/assets/v1/download-en.svg" width="100%" alt="Download the prototype of XDC Vigil: an installer for Windows 10 and 11, a disk image for macOS and an APK for Android; the iPhone app comes later through the App Store."/>

**These links always point to the latest release.** If one does not open, the [Releases page](https://github.com/X-Delta-Core/xdc-vigil.server/releases) shows what is published. The macOS disk image has never been tested on a Mac.

| Platform | Download | First install |
|---|---|---|
| **Windows 10 / 11** | [`Vigil-Setup-x64.exe`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-Setup-x64.exe) | Installs for your user only, without administrator rights, with a Start menu entry and an uninstaller. If SmartScreen shows "Windows protected your PC", click **More info**, then **Run anyway** |
| **macOS** | [`Vigil-macOS.dmg`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-macOS.dmg) | Open it and drag **Vigil** to **Applications**. The first time, on macOS 14 or earlier: right-click Vigil, choose **Open** and confirm. On macOS 15: try to open it once, then go to **System Settings → Privacy & Security** and click **Open Anyway** |
| **Android** | [`vigil-android.apk`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/vigil-android.apk) | Download it on the phone and open it. If Android asks, allow installing apps from the browser (or from Files), then tap **Install** |
| **iPhone** | Not yet | Phase 2, through the App Store |

- **The easiest way** is from [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Open **Settings → Vigil** and click **Instalar a aplicação** (install the app; Keel's interface is in Portuguese). Keel shows a QR code that downloads the APK straight to the phone, and the links for the computer.
- **Prototype, not code-signed yet.** That is why Windows, macOS and Android warn on the first install. The SHA-256 of every file is listed in `vigil-update.json`, published with each release and signed by X Delta Core.
- **Updates arrive inside the app, signed.** Windows installs them itself (and goes back to the previous version if the new one does not start within 60 s) and Android hands them to the system installer. Installing automatically is optional. On macOS, Vigil opens the release page, because the app runs in Apple's sandbox. The iPhone app will update through the App Store. Details are in the [architecture](docs/architecture.md#updates).
- **The app is in Portuguese for now.** The documents are translated; the app's own screens are not yet.

<a name="before-you-start"></a>
### Before you start: Tailscale

Vigil talks to your servers **only over a private network**, never over the public internet: Keel refuses Vigil requests that do not come from one, even when they are correctly signed. Your phone and your computer must be on the same private network as the server. **Tailscale** is the recommended one:

1. **On the server**, in Keel: open **Settings → Vigil**, then **Rede privada da aplicação** (the app's private network), choose **Tailscale** and paste an auth key from your Tailscale account. Keel installs Tailscale, joins your tailnet and turns on HTTPS inside it. The Keel server installer can do the same when it is given a key.
2. **On the phone and the computer**: install [Tailscale](https://tailscale.com/download) and sign in with the **same account** (the same tailnet).
3. **Pair as usual.** The address in Keel's code is now the server's private address (for example `https://server.your-tailnet.ts.net`).

NetBird, ZeroTier, the same local network or another VPN (WireGuard, Headscale) also work; choose it in the same Keel setting. Before you scan or paste a code, Vigil shows a short checklist. If a device is off the network, the app says "Fora da rede privada. Ligue o Tailscale…" (off the private network, turn on Tailscale) and offers a button to open Tailscale, or to download it.

<a name="what-it-is"></a>
<img src="docs/assets/v1/sec-01-en.svg" width="100%" alt="01 — What it is"/>

**Vigil is the companion app of [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server).** On the computer (macOS and Windows) it has no ordinary window: it lives in the camera notch, or in a glass capsule at the top of the screen (Vigil logo on the left, a status ring, a few words about the fleet and one symbol per server); hover it, or Tab to it, for an island with the fleet sentence, the key numbers, what needs attention and quick actions (open, pause alerts, refresh); click or press Ctrl+Alt+V for the fleet drawer. On the phone and tablet (Android first, iOS later) it is a Liquid Glass app, light or dark, with the fleet, alerts, per-server details, tunnels and quick actions. Both answer one question, many times a day: *is everything I have in production all right?*

It is meant for people who run one or more servers with XDC Keel, such as developers, agencies and IT teams, and who today have to open a browser, reach the panel and sign in just to see whether a server is fine.

**What Vigil is not.** It is not a web dashboard and not a cloud service holding your servers' data: data goes from the server to your device and nowhere else. It does not replace XDC Keel either. Keel stays the full panel; Vigil is its remote control and opens Keel when you need it.

<a name="screens"></a>
<img src="docs/assets/v1/sec-02-en.svg" width="100%" alt="02 — Screens, designed, not yet built"/>

<sub>The five SVG cards below are early concept art generated from the specification, with demo data (machine names such as <code>prod-web-01</code> are examples). The app has since been redesigned (gold identity, glass tab bar, a picture for each machine type); the animated pictures after them show the real screens.</sub>

<img src="docs/assets/v1/screen-notch-en.svg" width="100%" alt="The notch: one symbol per machine. Grey means all good, amber is a warning, coral is critical. Hovering shows a legend with each machine's name and state in one line."/>

<img src="docs/assets/v1/screen-ring-en.svg" width="100%" alt="The fleet drawer: each machine is drawn as three concentric rings (disk, memory, CPU) around its own image. The machine that needs attention is larger and in the middle. A dashed slot pairs another machine."/>

<img src="docs/assets/v1/screen-server-en.svg" width="100%" alt="The server page: rings and machine image, state, system and uptime; Open Keel, Tunnel and Terminal actions; Performance, Disks, Access, Services and Actions tabs; a confirmation that says the action goes into Keel's audit log."/>

<img src="docs/assets/v1/screen-fleet-en.svg" width="100%" alt="Fleet analysis, opened from the drawer: indicators, a comparison table of every machine with CPU, memory and disk bars, a disk forecast and a CPU trend, over 24 hours, 7 or 30 days (the periods are planned)."/>

<img src="docs/assets/v1/screen-mobile-en.svg" width="100%" alt="The phone app: the Fleet tab with the machine that needs attention in large rings, and the pairing screen showing the six-digit code to compare with the one in Keel."/>

#### How it looks and works

<sub>Real app screens rendered from the app's code with demo data (the Liquid Glass redesign), not screen recordings. The parts that happen in Keel (creating the code, approving) are described in the text, not drawn. The app's text is in Portuguese.</sub>

<table>
<tr>
<td align="center" valign="top"><img src="docs/assets/v1/flows/pairing-phone.gif" width="300" alt="Pairing a phone, with demo data: the welcome screen, the server found from Keel's QR code with the device name, the six-digit code waiting for approval in Keel, and the server added."/><br/><sub><b>Pairing a phone</b>: QR code from Keel, six-digit code, approval in Keel.</sub></td>
<td align="center" valign="top"><img src="docs/assets/v1/flows/fleet-alerts-phone.gif" width="300" alt="Fleet and alerts on the phone, with demo data: the fleet sentence and rings, the Alerts tab, a server page with CPU, memory, disk and network, the performance chart, the sites and its alerts."/><br/><sub><b>Fleet and alerts</b>: what needs attention first, then the server page.</sub></td>
<td align="center" valign="top"><img src="docs/assets/v1/flows/glass-light-phone.gif" width="300" alt="The phone app in light mode, with demo data: the fleet, the alerts and a server page with the performance chart."/><br/><sub><b>Light and dark</b>: the app follows the system theme.</sub></td>
<td align="center" valign="top"><img src="docs/assets/v1/flows/update-phone.gif" width="300" alt="Signed update on the phone, with demo data: an update is available, it downloads with progress, then the app shows it has been updated."/><br/><sub><b>Signed update</b>: check, download, verify, install.</sub></td>
</tr>
</table>

<img src="docs/assets/v1/flows/desktop-fleet.gif" width="100%" alt="The desktop app, with demo data: the glass capsule at the top of the screen, the island that opens on hover or keyboard focus, the fleet drawer with rings and fleet numbers, a server page with its performance, sites and system tabs, and the fleet analysis table."/>

<sub><b>The desktop</b> (Windows; the macOS version is written but untested on a Mac): the capsule, its island (hover or Tab), the drawer opened with a click or Ctrl+Alt+V, a server page and the fleet analysis.</sub>

#### What the app shows about each server

Only what the Keel device API sends today (GET /api/vigil/v1/summary and /alerts); nothing is estimated or made up, and what is missing is said so on screen.

| Area | Shown | Not available (shown as an empty state) |
|---|---|---|
| **Performance** | A health sentence; CPU, memory, disk, network, load average, swap, disk I/O and per-core use when Keel reports them; volumes; a history chart of the last hour that Keel sends (15 min / 30 min / 1 h ranges, scrub with touch, mouse or arrow keys, min/avg/max and trend per metric) | Temperatures |
| **Sites** | Each project with its published state, last deploy and restart status; search and filter | Requests, unique visitors, status codes, top pages, response time and uptime: the Keel device API does not carry them, so they stay in Keel (Abrir Keel) |
| **Processes** | The busiest processes with CPU and memory; search and sort | Containers |
| **System and updates** | OS, kernel, architecture, processor, Keel version, uptime; this app's version and signed-update status | Pending OS or package updates of the server |
| **Alerts** | Fleet-wide list with severity filter and search; a detail view with the server's numbers now | Alert history (sent by Keel but not used yet) |


<img src="docs/assets/v1/flows/desktop-add-code.gif" width="100%" alt="Adding a server on a computer with a code, with demo data: an empty drawer, the add-server sheet, the Add with code screen, the pasted code, the six-digit code waiting for approval in Keel, and the server added."/>

<sub><b>Adding a computer with a code</b>: no phone needed. The code is created in Keel (valid 5 minutes, single use) and pasted here; then the six-digit code is approved in Keel.</sub>

The design (colours, type, the notch glyphs, the rings and the machine pictures) is described in the [design system](docs/design-system.md). Each machine is shown with a picture of its type (Mac mini, VPS, Raspberry Pi and others), chosen from what XDC Keel detects on the server.

<a name="pairing"></a>
<img src="docs/assets/v1/sec-03-en.svg" width="100%" alt="03 — Pairing, by phone or by code, confirmed in Keel"/>

**A server can only be added with a code shown in that server's own XDC Keel:** scanned as a QR code with a phone or, on a computer without a phone, pasted as text. There is no field to type an address, a token or a shared password. Without a code from Keel there is no pairing.

<img src="docs/assets/v1/flow-pairing-en.svg" width="100%" alt="Pairing flow: offer in Keel, scan and claim on the phone, verify Keel's signature, human approval in Keel, delegation to the desktop or a code pasted on it."/>

1. **Offer, in Keel.** Once the private network is set up (see [Before you start](#before-you-start)), in **Settings → Vigil** an administrator re-enters their password and their 2FA code (Keel requires 2FA to be on for this), and picks the device role (operator or admin). Keel shows a QR code that is valid for **120 seconds** and can be used **once**.
2. **Scan and claim, on the phone.** The QR code carries the panel address, the one-time token and **Keel's public identity key**. The phone pins that key before any network traffic, so a proxy in the middle cannot pretend to be Keel. It sends its own Ed25519 public key, created on the phone; the private key never leaves the device.
3. **Verify.** Keel answers with a 6-digit code and a signature over the whole exchange. The phone checks the signature against the key from the QR code and stops if it does not match.
4. **Human approval, in Keel.** The administrator compares the code on the phone with the one in Keel and clicks **Approve**. A request nobody approves expires after 5 minutes.
5. **Computer, by link with a phone or by code.** The computer has no camera step of its own. Either it is **linked once to a phone**: Vigil on the computer (Settings, "Ligar telemóvel") shows a QR code and the phone scans it (Settings, "Computadores"); from then on, every server where that phone is **admin** is handed to the computer, sealed and signed by Keel, over Tailscale, with no account and no relay. Or, with no phone at all, the computer uses **Adicionar com código** ("add with code"): in Keel the administrator creates a code for a computer (valid **5 minutes**, single use) and pastes it into Vigil, which then follows steps 3 and 4 itself. A computer paired this way cannot authorise other devices. Revoking a phone in Keel also revokes the computers it handed servers to.
The exact protocol, shared with XDC Keel, is in [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md). Both repositories implement exactly that document.

<a name="account"></a>
## 04 · Phone and computer, linked directly

**There is no Vigil account in version 0.2.0.** An online account (Google or X Delta Core sign-in, encrypted list of servers) was designed and built on the server side, and was taken out of the app and the Rust core on 9 December 2026; the app does not sign in anywhere and nothing about you or your servers is stored on X Delta Core servers. The design is kept in [docs/account.md](docs/account.md) as a specification. What the app does today:

<img src="docs/assets/v1/flows/phone-computer-link.gif" width="100%" alt="Linking a computer and a phone, with demo data: the computer shows a QR code in the Ligar telemóvel page and the phone shows its Computadores page with the Ligar computador button."/>

<sub>Real app screens rendered from the app's code with demo data, not a screen recording. In this demo the computer page reads "Indisponível" because there is no real listener.</sub>

- **Link once.** The computer shows a QR code (Settings, "Ligar telemóvel"); the phone scans it (Settings, "Computadores", "Ligar computador"). The computer listens on TCP port 47390 (or the next nine) while Vigil runs, and both must be on the same Tailscale network.
- **Servers follow the phone.** Whenever the phone holds a server where it is **Administrator** and the computer does not have it yet, the phone asks that server's Keel to register the computer's own key, seals what Keel signed and delivers it to the computer, which checks every Keel signature. It runs after each pairing, when the app comes back to the foreground and every 2 minutes while it is open. Servers where the phone is only Operator cannot be handed over: add them on the computer with a code from Keel.
- **Removing follows too.** A server removed on the phone is revoked by the computer in Keel and forgotten there.
- **Windows firewall.** The link page offers "Permitir na firewall": one administrator prompt adds an inbound rule for Vigil on ports 47390-47399, private and Tailscale sources only.
- **Each device keeps its own key and its own access**, revocable in Keel. The link never grants access by itself.
<a name="security-model"></a>
<img src="docs/assets/v1/sec-05-en.svg" width="100%" alt="05 — Security model, security is the architecture"/>

Security is not a feature of Vigil; it is how Vigil is built.

**No new door on the server, and none on the internet.** Vigil talks to the Keel panel you already run, only over your private network (Tailscale recommended). It asks the server to open nothing to the internet, and Keel refuses Vigil requests from the public internet.

**Trust starts in Keel, in front of a person.** Adding a server needs a code shown inside Keel (as a QR code, or pasted on a computer), the account password, the 2FA code, and an administrator approving the device by comparing a code. A link between a phone and a computer never replaces this: each device still needs its own key approved in Keel.

**Keys stay on the device.** Each device has its own key pair. The private key is protected by the platform keystore (Keychain on Apple devices, Android Keystore, DPAPI on Windows) and never leaves the device. Keel stores only public keys.

**No bearer tokens to steal.** After pairing, every request is signed by the device key, carries the time and a single-use nonce, and is checked by Keel.

**Nothing runs behind Keel's back.** Actions are run by Keel and written to Keel's audit log. Actions that change something (restart a project, open a tunnel) ask for a confirmation on the device. Confirming each action with biometrics is planned, not built.

| Layer | What protects it |
|---|---|
| Pairing | Code from Keel only (QR code for a phone, 120 s; pasted code for a computer, 5 min), single use; Keel's key pinned from the code; password and 2FA; 6-digit code compared and approved by a person in Keel |
| Connection | Private network only (Tailscale recommended; NetBird, ZeroTier, the local network or another VPN): Keel answers Vigil only from private address ranges. HTTPS inside the tailnet with Tailscale Serve; otherwise plain HTTP on the private network, with a warning in the app, and requests stay signed |
| Requests | Ed25519 signature over method, path, time, nonce and body hash; Keel refuses a clock more than 60 s off, a nonce seen in the last 10 minutes, a revoked device or a bad signature |
| Roles | Chosen in Keel when the QR code is created: **operator** (state, alerts, open the dashboard) or **admin** (also tunnels, restarting a project and handing servers to a computer) |
| Device | Private key sealed by the platform keystore; screens hidden from screenshots on Android; passwords and 2FA codes are never stored. On phones, an app lock with a PIN (Keel sets the minimum length) and optional biometrics; the computer app has no lock |
| Losing a device | Revoke it in **Settings → Vigil** in Keel; its key stops being accepted at once |
| Updates | Only a release signed with the X Delta Core release key, whose public half is built into the app; never an older version; every file checked against the signed list before it is installed. On Android the system installer asks first; on iOS the App Store installs updates |
| Phone to computer link | Direct over Tailscale, no account and no relay; the grant is signed by Keel and sealed with a secret shown only on the computer; Keel is asked only by an Administrator phone |
| Audit | Pairing, revocation and every action are recorded in Keel's audit log |

The threat model and the signed request format are in the [architecture](docs/architecture.md). Found a vulnerability? Please do not open a public issue; see [SECURITY.md](SECURITY.md).

<a name="platforms"></a>
<img src="docs/assets/v1/sec-06-en.svg" width="100%" alt="06 — Platforms, status"/>

| Platform | Planned form | Status |
|---|---|---|
| **macOS** | Notch strip with hover legend and fleet drawer (a capsule on screens without a notch); menu-bar item; no Dock icon or app window | Written (strip, drawer, menu-bar item, ⌃⌥V, start at login) and built by CI on a macOS runner, but never run or tested on a Mac; disk image from the release workflow |
| **Windows** | Glass capsule at the top centre of the screen (logo on the left) with a hover/keyboard island and the fleet drawer; tray icon and menu; no taskbar window | Built and running: capsule, drawer, tray, Ctrl+Alt+V, optional start with Windows, installer, pairing with a code from Keel, servers from a linked phone, fleet analysis, signed updates with rollback |
| **Android** | App with Frota (fleet), Alertas (alerts) and Definições (settings) tabs; scans Keel's QR code | App built; still to be tested on a physical phone: pairing by QR code, fleet and server page, tunnel, restart a project, PIN and biometric lock, link to a computer, signed updates |
| **iOS** | Same as Android; iOS 15.5 or newer | Later |
| **Vigil agent** (Mac or PC without Keel) | Metrics only, a short list of safe actions | Planned |
| **Relay and push notifications** | For servers with no public address; encrypted push | Planned for pairing protocol v2 |

Vigil needs a server running **[XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) with its Vigil module** (**Settings → Vigil**), and a private network shared by the server and your devices ([Before you start](#before-you-start)).

<a name="documents"></a>
<img src="docs/assets/v1/sec-07-en.svg" width="100%" alt="07 — Documents, where to read more"/>

| Document | What it covers |
|---|---|
| [Product requirements](docs/prd.md) | Problem, users, goals and non-goals, features per platform, pairing, tunnels, quick actions, roles, success metrics, milestones |
| [Architecture](docs/architecture.md) | Flutter UI, shared Rust core, native notch and tray shells, keystores, threat model, signed requests, signatures and releases |
| [Vigil account](docs/account.md) | Specification of the account module on the server side (not used by the app since 0.2.0): keys, encryption, mailbox, limits |
| [Design system](docs/design-system.md) | Colour, type, spacing, radius and motion tokens; the notch, rings, machine pictures, cards, buttons and states |
| [Pairing protocol v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) | The contract between Vigil and XDC Keel (in the Keel repository) |
| [Contributing](CONTRIBUTING.md) | Flutter and Rust setup, file signatures, the CLA and reviews |
| [Changelog](CHANGELOG.md) · [Security](SECURITY.md) | Versions, and how to report a vulnerability privately |

<a name="licence"></a>
<img src="docs/assets/v1/sec-08-en.svg" width="100%" alt="08 — Licence, source-available"/>

The code is **public for anyone to read and use for free**, including inside a company, under the [XDC Source-Available License 1.0](LICENSE). It is not open source: it **may not be modified, resold, redistributed or offered as a service**, and the author's signatures may not be removed.

- Every source file carries an `XDC-SIG` signature line, added with `python scripts/sign.py` and checked automatically.
- Want to propose an improvement? Open a pull request: sign the [CLA](CLA.md) once, the checks run automatically and the PR stays pending until the author reviews and accepts it. See [CONTRIBUTING](CONTRIBUTING.md).
- «X Delta Core», «XDC», «Vigil», «XDC Vigil» and «XDC Keel» and the logo identify these products and may not be used for another.
- The 15 machine pictures were generated for Vigil with an image model; see [`app/assets/servers/CREDITS.md`](app/assets/servers/CREDITS.md), which also credits the earlier Unsplash set.

<br/>

<img src="docs/assets/v1/footer-en.svg" width="100%" alt="XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>

<p align="center"><sub>© 2026 X Delta Core · author <a href="https://github.com/Leonwardo">@Leonwardo</a> · visuals generated by <code>docs/assets/tools/build_docs_assets.py</code></sub></p>
