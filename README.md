<div align="center">

<img src="docs/assets/v1/header-en.svg" width="100%" alt="XDC Vigil — companion app for XDC Keel. Your servers always in view on the desktop and the phone, added only by scanning a QR code. In development."/>

<br/><br/>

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

> **Status: in development (0.1.0, unreleased).** Nothing has been released yet and there are no builds to download. The screens below are **concept illustrations with demo data**, drawn from the product specification, not screenshots of a finished app. What changes in each version is in the [CHANGELOG](CHANGELOG.md).

<a name="what-it-is"></a>
<img src="docs/assets/v1/sec-01-en.svg" width="100%" alt="01 — What it is"/>

**Vigil is the companion app of [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server).** On the computer (macOS and Windows) it lives in the camera notch, or in a small black capsule at the top of the screen, as one symbol per server. On the phone (Android first, iOS later) it is an app with the fleet, alerts, tunnels and quick actions. Both answer one question, many times a day: *is everything I have in production all right?*

It is meant for people who run one or more servers with XDC Keel, such as developers, agencies and IT teams, and who today have to open a browser, reach the panel and sign in just to see whether a server is fine.

**What Vigil is not.** It is not a web dashboard and not a cloud service holding your servers' data: data goes from the server to your device and nowhere else. It does not replace XDC Keel either. Keel stays the full panel; Vigil is its remote control and opens Keel when you need it.

<a name="screens"></a>
<img src="docs/assets/v1/sec-02-en.svg" width="100%" alt="02 — Screens, designed, not yet built"/>

<sub>Concept illustrations generated from the specification with demo data (machine names such as <code>prod-web-01</code> are examples). They show the intended design, not measured results.</sub>

<img src="docs/assets/v1/screen-notch-en.svg" width="100%" alt="The notch: one symbol per machine. Grey means all good, amber is a warning, coral is critical. Hovering shows a legend with each machine's name and state in one line."/>

<img src="docs/assets/v1/screen-ring-en.svg" width="100%" alt="The fleet drawer: each machine is drawn as three concentric rings (disk, memory, CPU) around its own image. The machine that needs attention is larger and in the middle. A dashed slot pairs another machine."/>

<img src="docs/assets/v1/screen-server-en.svg" width="100%" alt="The server page: rings and machine image, state, system and uptime; Open Keel, Tunnel and Terminal actions; Performance, Disks, Access, Services and Actions tabs; a confirmation that says the action goes into Keel's audit log."/>

<img src="docs/assets/v1/screen-fleet-en.svg" width="100%" alt="Fleet analysis in the main window: indicators, a comparison table of every machine with CPU, memory and disk bars, a disk forecast and a CPU trend, over 24 hours, 7 or 30 days."/>

<img src="docs/assets/v1/screen-mobile-en.svg" width="100%" alt="The phone app: the Fleet tab with the machine that needs attention in large rings, and the pairing screen showing the six-digit code to compare with the one in Keel."/>

The design (colours, type, the notch glyphs, the rings and the machine images) is described in the [design system](docs/design-system.md).

<a name="pairing"></a>
<img src="docs/assets/v1/sec-03-en.svg" width="100%" alt="03 — Pairing by QR code, phone only, confirmed in Keel"/>

**A server can only be added by scanning, with a phone, the QR code shown in that server's own XDC Keel.** There is no field to type an address, a token or a shared password. Without the QR code there is no pairing.

<img src="docs/assets/v1/flow-pairing-en.svg" width="100%" alt="Pairing flow: offer in Keel, scan and claim on the phone, verify Keel's signature, human approval in Keel, delegation to the desktop."/>

1. **Offer, in Keel.** In **Settings → Vigil**, an administrator re-enters their password and, when enabled, their 2FA code, and picks the device role (operator or admin). Keel shows a QR code that is valid for **120 seconds** and can be used **once**.
2. **Scan and claim, on the phone.** The QR code carries the panel address, the one-time token and **Keel's public identity key**. The phone pins that key before any network traffic, so a proxy in the middle cannot pretend to be Keel. It sends its own Ed25519 public key, created on the phone; the private key never leaves the device.
3. **Verify.** Keel answers with a 6-digit code and a signature over the whole exchange. The phone checks the signature against the key from the QR code and stops if it does not match.
4. **Human approval, in Keel.** The administrator compares the code on the phone with the one in Keel and clicks **Approve**. A request nobody approves expires after 5 minutes.
5. **Desktop, by delegation.** The desktop app has no camera step of its own: it shows a QR code with its own key, the paired phone scans it and registers the desktop with Keel. Revoking a phone in Keel also revokes the desktops it delegated.

The exact protocol, shared with XDC Keel, is in [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md). Both repositories implement exactly that document.

<a name="security-model"></a>
<img src="docs/assets/v1/sec-04-en.svg" width="100%" alt="04 — Security model, security is the architecture"/>

Security is not a feature of Vigil; it is how Vigil is built.

**No new door on the server.** Vigil talks to the Keel panel you already run. It asks the server to open nothing for it.

**Trust starts in Keel, in front of a person.** Adding a server needs the QR code shown inside Keel, the account password, the 2FA code when enabled, and an administrator approving the device by comparing a code.

**Keys stay on the device.** Each device has its own key pair. The private key is protected by the platform keystore (Keychain on Apple devices, Android Keystore, DPAPI on Windows) and never leaves the device. Keel stores only public keys.

**No bearer tokens to steal.** After pairing, every request is signed by the device key, carries the time and a single-use nonce, and is checked by Keel.

**Nothing changes without confirmation.** Actions are confirmed on the device with biometrics, run by Keel and written to Keel's audit log.

| Layer | What protects it |
|---|---|
| Pairing | QR code from Keel only, single use, 120 s; Keel's key pinned from the QR code; password and 2FA; 6-digit code compared and approved by a person in Keel |
| Requests | Ed25519 signature over method, path, time, nonce and body hash; Keel refuses a clock more than 60 s off, a nonce seen in the last 10 minutes, a revoked device or a bad signature |
| Roles | Chosen in Keel when the device is approved: **operator** (state, alerts, open the dashboard) or **admin** (also tunnels and delegating a desktop) |
| Device | Private key in the platform keystore; app lock with biometrics or a PIN; passwords and 2FA codes are never stored |
| Losing a device | Revoke it in **Settings → Vigil** in Keel; its key stops being accepted at once |
| Audit | Pairing, revocation and every action are recorded in Keel's audit log |

The threat model and the signed request format are in the [architecture](docs/architecture.md). Found a vulnerability? Please do not open a public issue; see [SECURITY.md](SECURITY.md).

<a name="platforms"></a>
<img src="docs/assets/v1/sec-05-en.svg" width="100%" alt="05 — Platforms, status"/>

| Platform | Form | Status |
|---|---|---|
| **macOS** | Notch strip, hover legend and fleet drawer; a capsule on screens without a notch; menu bar panel; main window | In development |
| **Windows** | Black capsule at the top of the screen, tray icon and flyout; main window | In development |
| **Android** | App with Fleet, Alerts, Tunnels and Account tabs; scans Keel's QR code | In development |
| **iOS** | Same as Android | Later |
| **Vigil agent** (Mac or PC without Keel) | Metrics only, a short list of safe actions | Planned |
| **Relay and push notifications** | For servers with no public address; encrypted push | Planned for pairing protocol v2 |

Vigil needs a server running **XDC Keel with the Vigil module** (**Settings → Vigil**), which is being added to Keel alongside this app.

<a name="documents"></a>
<img src="docs/assets/v1/sec-06-en.svg" width="100%" alt="06 — Documents, where to read more"/>

| Document | What it covers |
|---|---|
| [Product requirements](docs/prd.md) | Problem, users, goals and non-goals, features per platform, pairing, tunnels, quick actions, roles, success metrics, milestones |
| [Architecture](docs/architecture.md) | Flutter UI, shared Rust core, native notch and tray shells, keystores, threat model, signed requests, signatures and releases |
| [Design system](docs/design-system.md) | Colour, type, spacing, radius and motion tokens; the notch, rings, machine images, cards, buttons and states |
| [Pairing protocol v1](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) | The contract between Vigil and XDC Keel (in the Keel repository) |
| [Contributing](CONTRIBUTING.md) | Flutter and Rust setup, file signatures, the CLA and reviews |
| [Changelog](CHANGELOG.md) · [Security](SECURITY.md) | Versions, and how to report a vulnerability privately |

<a name="licence"></a>
<img src="docs/assets/v1/sec-07-en.svg" width="100%" alt="07 — Licence, source-available"/>

The code is **public for anyone to read and use for free**, including inside a company, under the [XDC Source-Available License 1.0](LICENSE). It is not open source: it **may not be modified, resold, redistributed or offered as a service**, and the author's signatures may not be removed.

- Every source file carries an `XDC-SIG` signature line, added with `python scripts/sign.py` and checked automatically.
- Want to propose an improvement? Open a pull request: sign the [CLA](CLA.md) once, the checks run automatically and the PR stays pending until the author reviews and accepts it. See [CONTRIBUTING](CONTRIBUTING.md).
- «X Delta Core», «XDC», «Vigil», «XDC Vigil» and «XDC Keel» and the logo identify these products and may not be used for another.

<br/>

<img src="docs/assets/v1/footer-en.svg" width="100%" alt="XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>

<p align="center"><sub>© 2026 X Delta Core · author <a href="https://github.com/Leonwardo">@Leonwardo</a> · visuals generated by <code>docs/assets/tools/build_docs_assets.py</code></sub></p>
