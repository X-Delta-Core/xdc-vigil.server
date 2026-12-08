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

> **Status: first prototype (0.1.0), in development.** No release has been published yet; the download links below work from the first release on. The screens further down are **concept illustrations with demo data**, drawn from the product specification, not screenshots of a finished app. What changes in each version is in the [CHANGELOG](CHANGELOG.md).

<a name="download"></a>
<img src="docs/assets/v1/download-en.svg" width="100%" alt="Download the first prototype of XDC Vigil: an installer for Windows 10 and 11, a disk image for macOS and an APK for Android; the iPhone app comes later through the App Store."/>

**These links always point to the latest release, and work once the first one is published.** Until then, the [Releases page](https://github.com/X-Delta-Core/xdc-vigil.server/releases) shows when it is out.

| Platform | Download | First install |
|---|---|---|
| **Windows 10 / 11** | [`Vigil-Setup-x64.exe`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-Setup-x64.exe) | Installs for your user only, without administrator rights, with a Start menu entry and an uninstaller. If SmartScreen shows "Windows protected your PC", click **More info**, then **Run anyway** |
| **macOS** | [`Vigil-macOS.dmg`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/Vigil-macOS.dmg) | Open it and drag **Vigil** to **Applications**. The first time, on macOS 14 or earlier: right-click Vigil, choose **Open** and confirm. On macOS 15: try to open it once, then go to **System Settings → Privacy & Security** and click **Open Anyway** |
| **Android** | [`vigil-android.apk`](https://github.com/X-Delta-Core/xdc-vigil.server/releases/latest/download/vigil-android.apk) | Download it on the phone and open it. If Android asks, allow installing apps from the browser (or from Files), then tap **Install** |
| **iPhone** | Not yet | Phase 2, through the App Store |

- **The easiest way** is from [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). Open **Settings → Vigil** and click **Instalar a aplicação** (install the app; Keel's interface is in Portuguese). Keel shows a QR code that downloads the APK straight to the phone, and the links for the computer.
- **Prototype, not code-signed yet.** That is why Windows, macOS and Android warn on the first install. The SHA-256 of every file is listed in `vigil-update.json`, published with each release and signed by X Delta Core.
- **Updates arrive inside the app, signed.** Windows installs them itself and Android hands them to the system installer. On macOS, Vigil opens the release page, because the app runs in Apple's sandbox. The iPhone app will update through the App Store. Details are in the [architecture](docs/architecture.md#updates).

<a name="before-you-start"></a>
### Before you start: Tailscale

Vigil talks to your servers **only over a private network**, never over the public internet: Keel refuses Vigil requests that do not come from one, even when they are correctly signed. Your phone and your computer must be on the same private network as the server. **Tailscale** is the recommended one:

1. **On the server**, in Keel: open **Settings → Vigil**, then **Rede privada da aplicação** (the app's private network), choose **Tailscale** and paste an auth key from your Tailscale account. Keel installs Tailscale, joins your tailnet and turns on HTTPS inside it. The Keel server installer can do the same when it is given a key.
2. **On the phone and the computer**: install [Tailscale](https://tailscale.com/download) and sign in with the **same account** (the same tailnet).
3. **Pair as usual.** The address in Keel's code is now the server's private address (for example `https://server.your-tailnet.ts.net`).

NetBird, ZeroTier, the same local network or another VPN (WireGuard, Headscale) also work; choose it in the same Keel setting. Before you scan or paste a code, Vigil shows a short checklist. If a device is off the network, the app says "Fora da rede privada. Ligue o Tailscale…" (off the private network, turn on Tailscale) and offers a button to open Tailscale, or to download it.

<a name="what-it-is"></a>
<img src="docs/assets/v1/sec-01-en.svg" width="100%" alt="01 — What it is"/>

**Vigil is the companion app of [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server).** On the computer (macOS and Windows) it has no ordinary window: it lives in the camera notch, or in a small black capsule at the top of the screen, as one symbol per server; hover for a legend, click or press Ctrl+Alt+V for the fleet drawer. On the phone (Android first, iOS later) it is an app with the fleet, alerts, tunnels and quick actions. Both answer one question, many times a day: *is everything I have in production all right?*

It is meant for people who run one or more servers with XDC Keel, such as developers, agencies and IT teams, and who today have to open a browser, reach the panel and sign in just to see whether a server is fine.

**What Vigil is not.** It is not a web dashboard and not a cloud service holding your servers' data: data goes from the server to your device and nowhere else. It does not replace XDC Keel either. Keel stays the full panel; Vigil is its remote control and opens Keel when you need it.

<a name="screens"></a>
<img src="docs/assets/v1/sec-02-en.svg" width="100%" alt="02 — Screens, designed, not yet built"/>

<sub>Concept illustrations generated from the specification with demo data (machine names such as <code>prod-web-01</code> are examples). They show the intended design, not measured results. Machines are drawn here as line icons; the app shows a photo of each machine type instead.</sub>

<img src="docs/assets/v1/screen-notch-en.svg" width="100%" alt="The notch: one symbol per machine. Grey means all good, amber is a warning, coral is critical. Hovering shows a legend with each machine's name and state in one line."/>

<img src="docs/assets/v1/screen-ring-en.svg" width="100%" alt="The fleet drawer: each machine is drawn as three concentric rings (disk, memory, CPU) around its own image. The machine that needs attention is larger and in the middle. A dashed slot pairs another machine."/>

<img src="docs/assets/v1/screen-server-en.svg" width="100%" alt="The server page: rings and machine image, state, system and uptime; Open Keel, Tunnel and Terminal actions; Performance, Disks, Access, Services and Actions tabs; a confirmation that says the action goes into Keel's audit log."/>

<img src="docs/assets/v1/screen-fleet-en.svg" width="100%" alt="Fleet analysis, opened from the drawer: indicators, a comparison table of every machine with CPU, memory and disk bars, a disk forecast and a CPU trend, over 24 hours, 7 or 30 days (the periods are planned)."/>

<img src="docs/assets/v1/screen-mobile-en.svg" width="100%" alt="The phone app: the Fleet tab with the machine that needs attention in large rings, and the pairing screen showing the six-digit code to compare with the one in Keel."/>

The design (colours, type, the notch glyphs, the rings and the machine photos) is described in the [design system](docs/design-system.md). Each machine is shown with a photo of its type (Mac mini, VPS, Raspberry Pi and others), chosen from what XDC Keel detects on the server.

<a name="pairing"></a>
<img src="docs/assets/v1/sec-03-en.svg" width="100%" alt="03 — Pairing, by phone or by code, confirmed in Keel"/>

**A server can only be added with a code shown in that server's own XDC Keel:** scanned as a QR code with a phone or, on a computer without a phone, pasted as text. There is no field to type an address, a token or a shared password. Without a code from Keel there is no pairing.

<img src="docs/assets/v1/flow-pairing-en.svg" width="100%" alt="Pairing flow: offer in Keel, scan and claim on the phone, verify Keel's signature, human approval in Keel, delegation to the desktop or a code pasted on it."/>

1. **Offer, in Keel.** Once the private network is set up (see [Before you start](#before-you-start)), in **Settings → Vigil** an administrator re-enters their password and their 2FA code (Keel requires 2FA to be on for this), and picks the device role (operator or admin). Keel shows a QR code that is valid for **120 seconds** and can be used **once**.
2. **Scan and claim, on the phone.** The QR code carries the panel address, the one-time token and **Keel's public identity key**. The phone pins that key before any network traffic, so a proxy in the middle cannot pretend to be Keel. It sends its own Ed25519 public key, created on the phone; the private key never leaves the device.
3. **Verify.** Keel answers with a 6-digit code and a signature over the whole exchange. The phone checks the signature against the key from the QR code and stops if it does not match.
4. **Human approval, in Keel.** The administrator compares the code on the phone with the one in Keel and clicks **Approve**. A request nobody approves expires after 5 minutes.
5. **Desktop, by delegation or by code.** The desktop has no camera step of its own. Either a phone that is **admin** on that server delegates it: by scanning the desktop's QR code, or automatically through the Vigil account (next section). The server is then handed over sealed and signed by Keel. Or, with no phone at all, the desktop uses **Adicionar com código** ("add with code"): in Keel the administrator creates a code for a computer (valid **5 minutes**, single use) and pastes it into the desktop, which then follows steps 3 and 4 itself. A desktop paired this way cannot authorise other devices. Revoking a phone in Keel also revokes the desktops it delegated.

The exact protocol, shared with XDC Keel, is in [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md). Both repositories implement exactly that document.

<a name="account"></a>
<img src="docs/assets/v1/sec-04-en.svg" width="100%" alt="04 — Vigil account, optional, end-to-end encrypted"/>

**The Vigil account is optional.** It keeps the same list of servers on all your devices, and lets the phone hand servers to the computer without being on the same network. Vigil works fully without it.

<img src="docs/assets/v1/flow-account-en.svg" width="100%" alt="Vigil account: sign in with Google or the X Delta Core account, the new device waits, both screens show the same 6 digits and a trusted device approves it, the server list stays encrypted, and the phone hands servers to the computer through the account mailbox."/>

- **Sign in** with Google (in the system browser) or with the X Delta Core account (e-mail, password and, when it is on, the two-step code). There is no other provider.
- **Adding a device:** a new device waits until a device already in the account approves it. Both screens show the same **6-digit code**; the user checks it and taps **Approve** on the trusted device.
- **Zero knowledge:** the server list is encrypted on your devices with a key the account server never sees. It holds no server names, addresses or keys in clear.
- **Automatic hand-off:** with the app open, a phone that is **Administrator** on a server delegates it to the account's computers and sends it through the account mailbox, sealed for that computer. Servers where the phone is only Operator show on the computer as "abrir no telemóvel para autorizar" (open on the phone to authorise); the computer can also add them with a code from Keel.
- **The account never grants access to a server.** Each device still needs its own pairing with Keel, its own key and Keel's approval. Losing every device loses the encrypted list; the app warns before it starts a new, empty one.

The full design (keys, encryption, the 6-digit comparison, the mailbox and what the account server can and cannot see) is in [docs/account.md](docs/account.md).

<a name="security-model"></a>
<img src="docs/assets/v1/sec-05-en.svg" width="100%" alt="05 — Security model, security is the architecture"/>

Security is not a feature of Vigil; it is how Vigil is built.

**No new door on the server, and none on the internet.** Vigil talks to the Keel panel you already run, only over your private network (Tailscale recommended). It asks the server to open nothing to the internet, and Keel refuses Vigil requests from the public internet.

**Trust starts in Keel, in front of a person.** Adding a server needs a code shown inside Keel (as a QR code, or pasted on a computer), the account password, the 2FA code, and an administrator approving the device by comparing a code. The Vigil account never replaces this.

**Keys stay on the device.** Each device has its own key pair. The private key is protected by the platform keystore (Keychain on Apple devices, Android Keystore, DPAPI on Windows) and never leaves the device. Keel stores only public keys.

**No bearer tokens to steal.** After pairing, every request is signed by the device key, carries the time and a single-use nonce, and is checked by Keel.

**Nothing runs behind Keel's back.** Actions are run by Keel and written to Keel's audit log. Confirming each action on the device with biometrics is planned for the first Android milestone.

| Layer | What protects it |
|---|---|
| Pairing | Code from Keel only (QR code for a phone, 120 s; pasted code for a computer, 5 min), single use; Keel's key pinned from the code; password and 2FA; 6-digit code compared and approved by a person in Keel |
| Connection | Private network only (Tailscale recommended; NetBird, ZeroTier, the local network or another VPN): Keel answers Vigil only from private address ranges. HTTPS inside the tailnet with Tailscale Serve; otherwise plain HTTP on the private network, with a warning in the app, and requests stay signed |
| Requests | Ed25519 signature over method, path, time, nonce and body hash; Keel refuses a clock more than 60 s off, a nonce seen in the last 10 minutes, a revoked device or a bad signature |
| Roles | Chosen in Keel when the QR code is created: **operator** (state, alerts, open the dashboard) or **admin** (also tunnels and delegating a desktop) |
| Device | Private key sealed by the platform keystore; screens hidden from screenshots on Android; passwords and 2FA codes are never stored. App lock with biometrics or a PIN is planned |
| Losing a device | Revoke it in **Settings → Vigil** in Keel; its key stops being accepted at once |
| Updates | Only a release signed with the X Delta Core release key, whose public half is built into the app; never an older version; every file checked against the signed list before it is installed. On Android the system installer asks first; on iOS the App Store installs updates |
| Vigil account | Optional; server list encrypted on the devices (zero knowledge); a new device needs a 6-digit code compared on two screens; every account request signed by a device key; never grants server access |
| Audit | Pairing, revocation and every action are recorded in Keel's audit log |

The threat model and the signed request format are in the [architecture](docs/architecture.md). Found a vulnerability? Please do not open a public issue; see [SECURITY.md](SECURITY.md).

<a name="platforms"></a>
<img src="docs/assets/v1/sec-06-en.svg" width="100%" alt="06 — Platforms, status"/>

| Platform | Planned form | Status |
|---|---|---|
| **macOS** | Notch strip with hover legend and fleet drawer (a capsule on screens without a notch); menu-bar item; no Dock icon or app window | In development: written (strip, drawer, menu-bar item, ⌃⌥V, start at login), not yet compiled and tested on a Mac; disk image |
| **Windows** | Black capsule at the top centre of the screen with hover legend and fleet drawer; tray icon and menu; no taskbar window | In development: capsule, drawer, tray, Ctrl+Alt+V, optional start with Windows, installer, pairing with a code from Keel, servers from the phone or the account, signed updates |
| **Android** | App with Fleet, Alerts, Tunnels and Account tabs; scans Keel's QR code | In development: pairing by QR code, server list and server page, tunnel, desktop delegation, Vigil account, signed updates |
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
| [Vigil account](docs/account.md) | The optional account: sign-in, keys, the encrypted server list, adding a device, the hand-off mailbox, limits |
| [Design system](docs/design-system.md) | Colour, type, spacing, radius and motion tokens; the notch, rings, machine photos, cards, buttons and states |
| [Pairing protocol v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) | The contract between Vigil and XDC Keel (in the Keel repository) |
| [Contributing](CONTRIBUTING.md) | Flutter and Rust setup, file signatures, the CLA and reviews |
| [Changelog](CHANGELOG.md) · [Security](SECURITY.md) | Versions, and how to report a vulnerability privately |

<a name="licence"></a>
<img src="docs/assets/v1/sec-08-en.svg" width="100%" alt="08 — Licence, source-available"/>

The code is **public for anyone to read and use for free**, including inside a company, under the [XDC Source-Available License 1.0](LICENSE). It is not open source: it **may not be modified, resold, redistributed or offered as a service**, and the author's signatures may not be removed.

- Every source file carries an `XDC-SIG` signature line, added with `python scripts/sign.py` and checked automatically.
- Want to propose an improvement? Open a pull request: sign the [CLA](CLA.md) once, the checks run automatically and the PR stays pending until the author reviews and accepts it. See [CONTRIBUTING](CONTRIBUTING.md).
- «X Delta Core», «XDC», «Vigil», «XDC Vigil» and «XDC Keel» and the logo identify these products and may not be used for another.
- The machine photos come from [Unsplash](https://unsplash.com) under the Unsplash License; photographers are credited in [`app/assets/servers/CREDITS.md`](app/assets/servers/CREDITS.md).

<br/>

<img src="docs/assets/v1/footer-en.svg" width="100%" alt="XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>

<p align="center"><sub>© 2026 X Delta Core · author <a href="https://github.com/Leonwardo">@Leonwardo</a> · visuals generated by <code>docs/assets/tools/build_docs_assets.py</code></sub></p>
