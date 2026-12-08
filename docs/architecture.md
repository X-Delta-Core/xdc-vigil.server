<p align="right">
<img src="assets/v1/lang-en-on.svg" height="30" alt="English (this page)"/>
<a href="pt-PT/README.md"><img src="assets/v1/lang-pt-PT.svg" height="30" alt="Português (summary)"/></a>
<a href="pt-BR/README.md"><img src="assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil) (summary)"/></a>
<a href="es/README.md"><img src="assets/v1/lang-es.svg" height="30" alt="Español (summary)"/></a>
<a href="fr/README.md"><img src="assets/v1/lang-fr.svg" height="30" alt="Français (summary)"/></a>
<a href="de/README.md"><img src="assets/v1/lang-de.svg" height="30" alt="Deutsch (summary)"/></a>
</p>

<img src="assets/v1/page-architecture-en.svg" width="100%" alt="XDC Vigil · Architecture — how it is built. Flutter UI, a shared Rust core, native shells and the threat model."/>

# Vigil · Architecture

This document describes how Vigil is built and why. What Vigil must do is in the [product requirements](prd.md); the visual language is in the [design system](design-system.md). The wire contract with XDC Keel is [`vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) (protocol v1) and is authoritative: where this document and the contract differ, the contract wins.

## Overview

<img src="assets/v1/arch-overview.svg" width="100%" alt="Vigil architecture: on each device, native shells host a Flutter UI that calls a shared Rust core (crypto, pairing, signed requests, storage) through flutter_rust_bridge, with keys wrapped by the platform keystore; on the server, the Vigil module of XDC Keel answers signed HTTPS requests."/>

Three layers on every device:

1. **A Flutter UI (Dart)** draws every screen once for all platforms: the fleet drawer, rings, server page, analysis, the phone tabs and the pairing wizard.
2. **A shared Rust core, `vigil-core`,** holds everything that decides whether Vigil trusts a server: QR parsing, the pairing transcript and code, verification of Keel's signature, device keys, signed requests and the HTTPS client. The UI calls it through **flutter_rust_bridge**. The UI never makes a trust decision.
3. **Thin native shells** do what Flutter cannot: the macOS notch panel (Swift, `NSPanel`), the Windows tray icon and flyout, and access to each platform's keystore and biometric prompt.

On the server, the **Vigil module of XDC Keel** answers pairing and the device API under `/api/vigil/`, keeps the list of devices and their roles, checks every signature and writes the audit log. In protocol v1 the device talks to the panel URL directly over HTTPS; there is no relay and no push yet.

## Repository layout

| Path | What it is |
|---|---|
| `core/` | `vigil-core` (Rust, `#![forbid(unsafe_code)]`). Modules: `qr` (strict parsing of `vigil://pair`), `pairing` (transcript, 6-digit code, claim and status), `keys` (device and Keel Ed25519 keys), `signing` (signed request message), `nonce` (single-use nonces), `time` (clock and skew), `client` (Keel client over a `Transport` trait), `handoff` (desktop delegation hand-off), `model` (API types), `b64`, `error` |
| `core/tests/` | Unit and integration tests, and `vectors/vigil-v1.json`, cross-check vectors shared with Keel |
| `app/` | The Flutter app (Dart) |
| `app/rust/` | `vigil_bridge`, the flutter_rust_bridge crate: thin wrappers, every check stays in `vigil-core` |
| `native/` | Platform code outside Flutter: the macOS notch panel and the Windows tray and flyout |
| `tools/` | `vigil_ref.py`, an independent Python reference implementation of the protocol, and `gen_vectors.py`, which produces the vectors from it |
| `scripts/` | `sign.py` (file signatures) and repository scripts |
| `.github/` | CODEOWNERS and the automatic checks |

### Why Flutter and a Rust core

- **One UI** for macOS, Windows, Android and iOS keeps the four apps identical in behaviour and look, which matters for a product whose main promise is "the same view everywhere".
- **One security core.** Trust logic written once, in a memory-safe language without `unsafe`, tested once, and cross-checked against an independent implementation. Four separate implementations of the pairing protocol would be four chances to get it wrong.
- **Native where it counts.** The notch strip has to sit exactly on the camera housing, above the menu bar, and cost almost nothing at rest. That needs AppKit, so it is native.

## Desktop shells

### macOS: the notch panel

- A borderless, non-activating `NSPanel` at a window level above the menu bar, on every Space, that never takes focus from the app in front.
- Placed from the screen's notch geometry (`NSScreen.auxiliaryTopLeftArea` and `auxiliaryTopRightArea`) so the black strip extends the hardware notch to both sides. On screens without a notch it becomes a capsule centred at the top.
- Redraws only when new data arrives, so its cost at rest stays near zero.
- Hover shows the legend; a click opens the fleet drawer; a right-click opens Settings. The menu bar item opens the same panel design.

### Windows: tray, flyout and capsule

- A borderless, always-on-top capsule centred at the top of the screen with the same symbols, legend and drawer.
- A tray icon with a flyout, and the global shortcut `Ctrl+Alt+V`.
- Confirmations through Windows Hello.

### Android and iOS

The Flutter app is the whole app. Platform code covers the keystore, the biometric prompt (`BiometricPrompt`, LocalAuthentication), home-screen widgets (read-only) and, on Android, `FLAG_SECURE` on sensitive screens.

## Pairing and delegation

```
 Keel (server)                                   Phone (vigil-core)
 ─────────────                                   ──────────────────
 admin: password + 2FA, role
 POST /api/vigil/pair/offer
 QR  vigil://pair?v=1&u&t&k&n  ───────────────►  parse QR strictly, pin k (Keel key)
                                                 generate Ed25519 device key
                               ◄───────────────  POST {u}/api/vigil/pair/claim
                                                 {v, token, device_key, name, platform, nonce}
 mark token used
 transcript = SHA-256("XDC-VIGIL-PAIR-v1" ‖ t ‖ k ‖ device_key ‖ nonce)
 sas = first 4 bytes mod 1 000 000
 {request, sas, keel_sig}      ───────────────►  recompute transcript and sas
                                                 verify keel_sig with k (strict), else abort
 admin compares sas, Approve                     show sas
                               ◄───────────────  POST pair/status (signed), every 2 s, up to 5 min
 {state: approved, device, server, role} ─────►  store binding: u, k, device id, role
```

Details the core enforces (also listed in the interop notes shared with Keel):

- base64url is unpadded on output and tolerated with padding on input.
- The transcript uses the raw decoded bytes (32 + 32 + 32 + 16), with the ASCII label and no separator.
- Keel's `sas` must equal the recomputed one (constant-time comparison) and `keel_sig` is checked with strict Ed25519 verification; weak keys are rejected.
- The QR parser accepts every parameter exactly once, nothing unknown, exact lengths, and an `https` panel URL without credentials, query or fragment.
- Every later request goes to `u` from the QR code. The `server.url` returned on approval is kept for display only.
- The approved `role` must be `operator` or `admin`; anything else is refused.

**Desktop delegation.** The desktop shows `vigil://delegate?v=1&k=<desktop key>&n=<name>&p=<platform>&h=<LAN host:port>&s=<secret>`. The phone scans it and calls `POST /api/vigil/v1/devices` on each chosen server (admin role). It then posts a sealed bundle to the desktop on the local network: ChaCha20-Poly1305 with a key derived by HKDF-SHA256 from the secret `s` (info `XDC-VIGIL-HANDOFF-v1` followed by the desktop key) and the desktop key as associated data. Only someone who saw the desktop screen knows `s`, so the network can neither read nor forge the bundle. Each server in the bundle carries `keel_sig`, Keel's Ed25519 signature over `SHA256("XDC-VIGIL-DELEGATE-v1" || desktop key || "\n" || device id || "\n" || server id || "\n" || url)`. The phone checks it against its own pinned key before sending, and the desktop checks it again on opening, so neither the network nor a tampered phone app can point the desktop at another server. The desktop listens for at most 5 minutes, then proves Keel accepted it with a signed request. This is section 6.1 of the pairing contract.

## Signed requests

<img src="assets/v1/arch-request.svg" width="100%" alt="Signed request: the message XDC-VIGIL-REQ-v1, method, path, time, nonce and the SHA-256 of the body, signed with the device's Ed25519 key and sent in four X-Vigil headers."/>

Every call under `/api/vigil/v1/` (and `pair/status`) carries four headers:

| Header | Value |
|---|---|
| `X-Vigil-Device` | Device id (for `pair/status`: the device public key, base64url) |
| `X-Vigil-Time` | Unix seconds, decimal |
| `X-Vigil-Nonce` | 16 random bytes, base64url, never reused |
| `X-Vigil-Signature` | Ed25519 signature, base64url |

The signed message is:

```
"XDC-VIGIL-REQ-v1\n" + METHOD + "\n" + PATH (with query) + "\n" + time + "\n" + nonce + "\n" + hex(SHA-256(body))
```

- `PATH` is the path actually requested, including any prefix from the panel URL in the QR code, plus `?query` when present. An empty body hashes as SHA-256 of zero bytes.
- Keel refuses a request whose clock differs by more than **60 s**, whose nonce was seen in the last **10 minutes**, from a revoked device, or with a bad signature, and logs the failure.
- **Clock.** The core keeps an offset learned from the server's `Date` header, applied only when the local clock is clearly wrong (more than 20 s) and never by more than a day. A forged `Date` can only make the device's own requests fail; it cannot make Keel accept anything.
- **Nonces** come from the OS random generator, and a per-process guard refuses to emit the same nonce twice, so a broken generator fails closed instead of producing replayable requests.

### Transport

HTTPS only (plain HTTP to `127.0.0.1` or `localhost` in debug builds only), certificate validation by the platform's trusted roots through rustls, **no redirects followed**, responses capped at 1 MiB. Without the `net` feature, the core builds as pure logic and the tests run over a mock transport.

### Device API used (v1)

| Call | Role | Used for |
|---|---|---|
| `GET /api/vigil/v1/summary` | operator | Rings, notch symbols, server page |
| `GET /api/vigil/v1/alerts` | operator | Alerts list and notch colours |
| `POST /api/vigil/v1/dashboard` | operator | **Open Keel**: one-time sign-in link, 60 s |
| `POST` / `DELETE /api/vigil/v1/tunnel` | admin | Temporary Keel access tunnel, 5 to 120 min |
| `POST /api/vigil/v1/devices` | admin | Delegating a desktop |
| `DELETE /api/vigil/v1/devices/self` | any | Unpairing |

## Keys and keystores

Each device has one Ed25519 identity key. Protocol v1 requires Ed25519, and not every hardware keystore can hold an Ed25519 key directly (the Secure Enclave signs with P-256 only; Android Keystore supports Ed25519 only on recent devices). So:

- The **32-byte Ed25519 seed is generated by `vigil-core`** from the OS random generator.
- It is **sealed by the platform keystore** and stored only in that sealed form (the app's `SecureStore`, on top of `flutter_secure_storage`).
- It is read right before a call into the core, used there to sign, and **zeroized in the core when the call returns**. It is never logged, sent or written in clear.

| Platform | Today (0.1.0) | Target before release |
|---|---|---|
| macOS, iOS | Keychain item, *this device only*: never synced to iCloud, never restored to another device | Also gated by Secure Enclave-backed access control (biometrics or device passcode) |
| Android | Encrypted with an Android Keystore AES key (StrongBox or TEE where available) | Also requires user authentication on the Keystore key |
| Windows | DPAPI, bound to the signed-in user | Also behind Windows Hello |

"The private key never leaves the device" holds strictly: the seed exists in clear only in memory, briefly, on the device. "Never exported from hardware" holds for the sealing key, not for the Ed25519 seed itself. The seed passes through the Dart layer on its way from the keystore to the core; keeping it inside native and Rust code only is a hardening step to take before release. If protocol v2 allows P-256 device keys, the Secure Enclave and StrongBox can hold the signing key directly.

Keel's own identity key (Ed25519) is pinned from the QR code and stored next to the server binding.

## Data on the device

| Kept (encrypted at rest) | Never kept |
|---|---|
| Server bindings: panel URL, pinned Keel key, device id, role, server name | Passwords and 2FA codes |
| The sealed device seed | Keel session cookies or dashboard links after use |
| Preferences and machine images (including user photos) | File contents, environment variables, database credentials |
| A cache of recent metrics, to show something without a network | |

Fleet history for the analysis window stays on the device, encrypted. Nothing is sent to X Delta Core.

## Threat model

**Assets:** the device key (it can act on servers), the server bindings, the metrics and access history, and above all the servers themselves.

**Trust anchors:** a person signed in to Keel as an administrator, the QR code on Keel's screen, Keel's identity key, and the device's keystore.

| Threat | Mitigation |
|---|---|
| Someone adds a server they do not control, or adds a device to someone else's server | Only by scanning Keel's own QR code; password and 2FA in Keel; human approval after comparing a 6-digit code; no manual path |
| A photographed or leaked QR code is used later | Single use, valid 120 s; the token is marked used on the first claim whatever happens next; an unapproved request expires after 5 min |
| Man in the middle during pairing (rogue Wi-Fi, TLS-intercepting proxy) | Keel's key is pinned from the QR code before any traffic; the claim response must be signed by that key over the transcript; the 6-digit code ties both screens to the same exchange |
| Replay of a captured request | Single-use nonce, 60 s time window, signature over method, path, time, nonce and body |
| A stolen bearer token | There are none: every request is signed by a key that stays on the device |
| Lost or stolen device | App lock with biometrics or PIN; key sealed by the keystore; revoke in Keel, effective at once; revoking a phone revokes the desktops it delegated |
| A malicious app or process reading the key | Seed sealed by the keystore and present in clear only during a signing call; Rust core without `unsafe`; zeroization |
| Delegation bundle read or forged on the local network | AEAD with a key derived from a secret shown only on the desktop screen, bound to the desktop key |
| A tampered or rebuilt app | Source files signed (`XDC-SIG`, checked in CI); release builds signed and, on macOS, notarised |
| An action run by mistake | Confirmation on the device (biometrics; 2FA for critical actions), executed by Keel, recorded in its audit log |

**Out of scope for v1, with a plan:**
- *Response authenticity beyond TLS.* v1 signs requests only; responses (summary, dashboard link, tunnel address) rely on TLS and the platform's trusted roots. A compromised certificate authority could forge a response, though not act as the device. Proposed for v2: Keel signs responses with its identity key.
- *Self-signed panels.* With platform trust only, a panel with a self-signed certificate cannot be reached. Option for v2: a TLS key hash in the QR code.
- *A fully compromised device.* Malware with the user's privileges at the moment of a signing call can act as that device until it is revoked. Keystore user-authentication and short sessions limit the window.

## Code integrity, updates and releases

- **File signatures.** Every source file carries an `XDC-SIG` line in its header that identifies X Delta Core as the author, the same scheme XDC Keel uses. `python scripts/sign.py` adds or fixes it; `python scripts/sign.py --check` fails if any file lacks it, and runs in CI on every pull request. A pull request with an unsigned file does not pass.
- **Cross-check vectors.** CI runs the core tests and `python tools/gen_vectors.py --check`, so the committed vectors always match the reference implementation, and Keel can load the same file in its own tests.
- **Review.** CODEOWNERS makes the author's review mandatory; nothing reaches `main` without it.
- **Releases (planned).** macOS builds signed with a Developer ID and notarised; Windows builds signed; Android through Play App Signing; iOS through the App Store. Updates come from those channels or from signed installers published by X Delta Core, never from an unsigned download.

## Open questions with Keel

Agreed points are in the contract; these need a decision in both repositories.

| # | Topic | Vigil today |
|---|---|---|
| A | **Desktop delegation return path** | Resolved: contract section 6.1. Keel signs each delegation (`keel_sig`) and the hand-off is the local sealed bundle above |
| B | **Response authenticity after pairing** | Requests signed, responses trusted through TLS. Proposed v2: `X-Keel-Signature` over a label, the request nonce and the body hash |
| C | **Self-signed panels** | Not reachable. Option for v2: TLS key hash in the QR code |
| D | **Ed25519 and hardware keystores** | Seed sealed by the keystore (section above) |
| E | **Field names of `summary` and `alerts`** | Not in the contract; Vigil parses tolerantly until Keel publishes the shapes |
| F | **Path prefix** | The signed path includes any prefix in the panel URL; a prefix-stripping proxy in front of Keel would break signatures |

## Planned for protocol v2

A zero-knowledge relay (Noise over QUIC) for servers without a public address, end-to-end encrypted push notifications through the relay, quick actions beyond the v1 API (restart a service or container, logs, backup now, renew HTTPS, maintenance mode, terminal, reboot), tunnels to other allowed destinations, a read-only role, and signed responses. Each lands in Vigil and Keel together, with a new protocol version.

<img src="assets/v1/footer-en.svg" width="100%" alt="XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
