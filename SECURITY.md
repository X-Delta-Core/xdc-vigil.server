<p align="right">
<img src="docs/assets/v1/lang-en-on.svg" height="30" alt="English (this page)"/>
<a href="docs/pt-PT/SECURITY.md"><img src="docs/assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="docs/pt-BR/SECURITY.md"><img src="docs/assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="docs/es/SECURITY.md"><img src="docs/assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="docs/fr/SECURITY.md"><img src="docs/assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="docs/de/SECURITY.md"><img src="docs/assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="docs/assets/v1/page-security-en.svg" width="100%" alt="XDC Vigil · Security — report it privately. How to disclose a vulnerability and what happens next."/>

# Security policy

Vigil holds keys that can act on servers. A flaw in it can matter more than a flaw in most apps, so reports are welcome and taken seriously.

## Reporting a vulnerability

**Do not open a public issue, discussion or pull request for a vulnerability.**

Send an e-mail to **operations@xdeltacore.com** with:

- what is affected (app and platform, `vigil-core`, the pairing protocol, or the Keel side of it) and the version or commit;
- the steps to reproduce it, or a proof of concept;
- what an attacker gains, and what they need first (network position, a paired device, physical access…);
- whether you want to be credited, and under which name.

Please use test servers and test devices only. Do not access data that is not yours, do not degrade other people's servers, and give us a reasonable time to fix the problem before you talk about it publicly.

## What happens next

1. You receive an acknowledgement.
2. The report is reproduced and its severity assessed.
3. The fix is prepared privately. When the problem is in the pairing protocol, it is fixed in Vigil and in [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) together, because both implement the same contract.
4. A release is published and the [CHANGELOG](CHANGELOG.md) says what was fixed. You are credited if you wish.

## Scope

In scope: the apps in this repository, the shared Rust core, the pairing protocol and signed requests as implemented here, the updater and the release signing, the direct phone-to-computer link (the QR code, the sealed hand-off and its listener on the computer), the account module of the X Delta Core API (`Xdc.Modules.Vigil`, which the current app does not use), local storage of keys and cached data, and anything that would let a device be added, act or stay paired without the confirmations described in the [architecture](docs/architecture.md).

Problems in XDC Keel itself can be sent to the same address.

<a name="private-network"></a>
## Private network

Vigil talks to Keel only over a private network shared by the server and the user's devices (Tailscale recommended; NetBird, ZeroTier, the local network or another VPN). Keel refuses every Vigil request from outside private address ranges, even a correctly signed one, so the device API is not reachable from the public internet. A report that reaches a Vigil route on Keel from the public internet, or that makes the app send a device key or signed request to a public address it did not get from Keel's code, is in scope.

<a name="vigil-account"></a>
## Vigil account

The app has had no Vigil account since 0.2.0: phones and computers are linked directly by QR code, with no account and no relay (see [Flows](app/README.md#flows)). The account design and its server module (`Xdc.Modules.Vigil` in xdc-api) are kept as a specification and for a possible return. The design is meant so that a compromised account server does not compromise servers or the server list. What it is meant to guarantee, and what a report against it would break:

- **It never grants access to a server.** Server access still needs Keel's code, the Keel password and 2FA, and an administrator approving the 6-digit code in Keel. Keel device keys are never synced.
- **Zero knowledge.** The server list is encrypted on the devices under a vault key the account server never receives; it sees only ciphertext, public keys, device names and platforms, and message sizes and times.
- **No silent device.** A new device stays pending until a trusted device approves it after the user compares the same 6-digit code on both screens. The comparison is commit-then-reveal, so the server cannot pick keys that make the codes match.
- **No replay.** The app refuses a vault older than the newest it has seen (version and epoch), and every wrap of the vault key is signed by the device that made it.
- **No bearer tokens.** Every account request is signed by the device's account key, with a 60-second window and a single-use nonce.

The limits are stated plainly: the account server can refuse service or delete the vault, and losing every device loses the vault. The full design is in [docs/account.md](docs/account.md).

<a name="release-key"></a>
## Release key

Vigil installs an update only if its manifest is signed with the X Delta Core **release key** (Ed25519). How that key is handled:

- It is created with `python scripts/release.py keygen <file>`, which refuses to write inside the repository. The private seed lives only in that file, kept offline, and in the GitHub secret `VIGIL_RELEASE_KEY` used by the release workflow. It is never committed.
- Its public half is pinned in `RELEASE_KEYS` in `core/src/update.rs` (release key 1, 2026-12-08), so it is part of every build. If that list were empty, every build would refuse every update, and a tagged release would stop before building.
- Changing the key means shipping a version that pins the new public key (and, during the change, the old one too), signed with the old key, before releases are signed with the new one.
- If the private seed may have leaked, tell us at the address above. A build that still trusts a leaked key should be replaced by hand, from a release signed with a new key.
- Android release builds are also signed with one fixed keystore (`ANDROID_KEYSTORE_*` secrets); Android refuses an update signed with another one.

## Supported versions

Vigil is in development (0.x, current version 0.2.0). Security fixes go to the latest release and reach installed apps through the signed updater. Installers are not code-signed with an Authenticode or Apple Developer certificate, so Windows SmartScreen and macOS Gatekeeper warn; update manifests are signed with the release key.

<img src="docs/assets/v1/footer-en.svg" width="100%" alt="XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
