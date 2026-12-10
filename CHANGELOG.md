<p align="right">
<img src="docs/assets/v1/lang-en-on.svg" height="30" alt="English (this page)"/>
<a href="docs/pt-PT/CHANGELOG.md"><img src="docs/assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="docs/pt-BR/CHANGELOG.md"><img src="docs/assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="docs/es/CHANGELOG.md"><img src="docs/assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="docs/fr/CHANGELOG.md"><img src="docs/assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="docs/de/CHANGELOG.md"><img src="docs/assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="docs/assets/v1/page-changelog-en.svg" width="100%" alt="XDC Vigil · Changelog — what changed, version by version. Latest first."/>

# Changelog

Vigil is in the **0.x** phase (pre-1.0) and in development: nothing has been released yet. Numbers follow [SemVer](https://semver.org/): `0.MINOR.PATCH`. MINOR goes up for new features or changes worth your attention, PATCH for fixes. The latest is first.

The pairing protocol has its own version (`v` in the QR code), shared with [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server). A change to the protocol is made in both repositories together and noted here.

## 0.2.0

- Verify the private connection separately from telemetry and hide server data when the verification fails.
- Show the latest deployment and restart status for projects reported by Keel 0.9.2.
- Add optional automatic app updates, Android package-installer feedback and Windows recovery when the new build fails to start.

## 0.1.0 · unreleased

**The foundations: a shared security core, the pairing protocol v1 and the documentation**
- **`vigil-core` (Rust).** One core for every platform with everything that decides whether Vigil trusts a server: reading Keel's QR code, the pairing transcript and the 6-digit code, the check of Keel's identity signature, the device's Ed25519 keys, signed requests and a typed client for the Keel device API (summary, alerts, dashboard link, tunnel, delegation, unpairing). HTTPS (plain HTTP only for a panel on a private network, with a warning in the app), no redirects, responses capped in size. Any failed check is an error; there is no "continue anyway" path.
- **Pairing protocol v1**, as fixed in XDC Keel's `docs/vigil-pairing.md`: phone-only QR code, password and 2FA in Keel, human approval with a 6-digit code, signed and single-use requests afterwards.
- **Cross-check vectors.** `core/tests/vectors/vigil-v1.json`, produced by an independent reference implementation, so Keel and Vigil can prove they compute the same transcript, code and signatures.
- **Desktop delegation hand-off.** The paired phone hands a server over to the desktop on the local network, sealed with a secret shown only on the desktop screen. Keel signs each delegation and the desktop checks that signature (pairing contract section 6.1).
- **Flutter bridge.** The `flutter_rust_bridge` crate that exposes the core to the Flutter app.
- **Flutter app, first screens.** Pairing by scanning Keel's QR code, the 6-digit code check, the server list with rings, the server page (open Keel, tunnel, alerts, unpair) and the two desktop hand-off screens. Device seed sealed by the platform keystore; on Android, screens hidden from screenshots. Dark theme only.
- **Private network only.** Vigil reaches Keel only over a private network shared by the server, the phone and the computer: Tailscale (recommended), NetBird, ZeroTier, the local network or another VPN. Keel refuses Vigil requests from the public internet (pairing contract section 1.2). The app shows a checklist before pairing and, when a device is off the network, "Fora da rede privada" with a button to open or download Tailscale.
- **New mark.** An eye whose pupil is a two-unit server stack, in `docs/assets/brand/` (mark and logo, dark and light). `tools/app_icons.py` renders every app icon from it (Windows, macOS, iOS, Android, the DMG and the in-app header), and the documentation cards carry it.
- **Vigil account (optional).** Sign in with Google or the X Delta Core account (e-mail, password and two-step code). The server list syncs between the user's devices, encrypted on the devices so the account server cannot read it. A new device joins only after the user compares the same 6-digit code on both screens and approves it on a trusted device. A phone that is Administrator on a server hands it to the account's computers through the account mailbox, with no shared network; servers where it is only Operator show on the computer as "abrir no telemóvel para autorizar". The account never grants access to a server. See [docs/account.md](docs/account.md).
- **"Adicionar com código" on the desktop.** A computer without a phone pairs a server by pasting a code created in Keel for a computer (valid 5 minutes, single use) and having the administrator approve the 6-digit code in Keel (pairing contract section 1.1). Such a computer cannot authorise other devices.
- **Installers.** `Vigil-Setup-x64.exe` (per user, no administrator rights, Start menu entry, optional desktop icon, uninstaller), `Vigil-macOS.dmg` and `vigil-android.apk`, with stable download links and a Download section in the README.
- **Machine photos.** Each server is shown with a photo of its type (15 types, from Unsplash, now cut out on a transparent background), following the `server.hardware.kind` that Keel reports. The drawn machine images and the manual picker are gone.
- **Signed updates.** The app checks GitHub Releases at start-up and installs only a version newer than its own, listed in a manifest signed with the release key built into the app, with every file's size and SHA-256 checked. Windows and Linux replace themselves and go back to the previous version if the new one does not start within 60 s; Android hands the verified APK to the system installer; iOS and sandboxed macOS builds link to the store or the release page. Updates stay off until a release key is pinned.
- **Release workflow.** A `vX.Y.Z` tag builds the Windows, macOS and Android assets, signs the update manifest and publishes the GitHub Release. CI also builds the app for Windows, Android, iOS and macOS on every change.
- **iOS 15.5 or newer**, required by the QR scanner.
- **Accessibility.** Disabled buttons use `text-2` (6.59:1) instead of 38 % text, and destructive dialog buttons use the critical colour.
- **The desktop app is a notch strip, not a window.** An always-on-top strip at the top centre of the screen (on the camera notch on macOS, a capsule on Windows and on Macs without a notch) shows one glyph per server and site and a fleet ring. Hover shows a legend; a click, Ctrl+Alt+V (⌃⌥V on macOS) or the tray / menu-bar icon opens the drawer with the fleet rings, Completo / Leve, Análise, Definições, the server page, pairing and the account. The tray / menu-bar menu has Abrir a frota, Adicionar servidor (código), Conta Vigil, Definições and Sair. "Iniciar com o sistema" is opt-in. Windows is built and running; macOS is written and not yet compiled on a Mac.
- **Transparent machine photos.** The server photos are now PNG cut-outs on a transparent background (`app/assets/servers/<kind>.png`, made by `tools/server_photos.py`).
- **Documentation.** README, [product requirements](docs/prd.md), [architecture](docs/architecture.md), [design system](docs/design-system.md), contributing guide, security policy, licence, CLA and translations, with the visuals generated by `docs/assets/tools/build_docs_assets.py`.

<img src="docs/assets/v1/footer-en.svg" width="100%" alt="XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
