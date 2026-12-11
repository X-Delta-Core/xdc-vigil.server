<p align="right">
<img src="docs/assets/v1/lang-en-on.svg" height="30" alt="English (this page)"/>
<a href="docs/pt-PT/CONTRIBUTING.md"><img src="docs/assets/v1/lang-pt-PT.svg" height="30" alt="Português"/></a>
<a href="docs/pt-BR/CONTRIBUTING.md"><img src="docs/assets/v1/lang-pt-BR.svg" height="30" alt="Português (Brasil)"/></a>
<a href="docs/es/CONTRIBUTING.md"><img src="docs/assets/v1/lang-es.svg" height="30" alt="Español"/></a>
<a href="docs/fr/CONTRIBUTING.md"><img src="docs/assets/v1/lang-fr.svg" height="30" alt="Français"/></a>
<a href="docs/de/CONTRIBUTING.md"><img src="docs/assets/v1/lang-de.svg" height="30" alt="Deutsch"/></a>
</p>

<img src="docs/assets/v1/page-contributing-en.svg" width="100%" alt="XDC Vigil · Contributing — propose an improvement. Flutter and Rust setup, signatures, the CLA and the author's review."/>

# Contributing to Vigil

The code is public for anyone to read and use, but **nothing is merged without the author's approval**. Thank you for wanting to help.

## How it works

1. **Fork** the repository and create your branch.
2. Open a **pull request** to `main` with a clear description of what changes and why.
3. **Sign the CLA** (once): in your first pull request, add a comment saying that you have read and agree to the [CLA](CLA.md).
4. The checks run automatically on GitHub and must pass: the Rust core (clippy and tests), the Flutter app (bindings, `flutter analyze`, `flutter test`, and debug builds for Windows, Android, iOS and macOS), the cross-check vectors (pairing and updates) and the file signatures.
5. The PR stays **pending**: the author (`@Leonwardo`) reviews it, may ask for changes and is the only one who accepts or declines it.

## Terms

- You confirm the code is yours and you accept the [CLA](CLA.md) and **section 4 of the [licence](LICENSE)**: X Delta Core may use, modify and relicense your contribution as part of Vigil. You keep authorship.
- Do not remove or change the `XDC-SIG` lines at the top of the files. New files get theirs with `python scripts/sign.py`.
- Security: never open a public issue for a vulnerability. See [SECURITY.md](SECURITY.md).
- The pairing protocol is a contract with [XDC Keel](https://github.com/X-Delta-Core/xdc-keel.server) ([`docs/vigil-pairing.md`](https://github.com/X-Delta-Core/xdc-keel.server/blob/main/docs/vigil-pairing.md) in the Keel repository). A change to it is never made here alone: it bumps the protocol version and lands in both repositories together.
- Anything that touches trust (keys, pairing, signatures, storage) belongs in `core/`, in Rust, with tests. The UI never decides whether a server is trusted.
- No new dependencies without prior discussion, above all in `core/`.
- Documentation: the English files are the reference; translations go in `docs/<language>/`.

## Development

You need **Rust** (stable, 1.75 or newer), **Python 3.11+** with the `cryptography` package (for the signature script and the test vectors) and, for the apps, the **Flutter SDK 3.29 or newer** (Dart 3.7), `flutter_rust_bridge_codegen` **2.11.1** (`cargo install flutter_rust_bridge_codegen --version 2.11.1 --locked`) and the toolchain of each platform you build for: Xcode and CocoaPods on macOS (the iOS app needs iOS 15.5 or newer), Visual Studio with the C++ workload on Windows, Android Studio and the NDK for Android. On Windows, turn on **Developer Mode** (`start ms-settings:developers`): Flutter plugins need symbolic links.

```bash
git clone https://github.com/X-Delta-Core/xdc-vigil.server.git && cd xdc-vigil.server

# Shared core
cargo test --manifest-path core/Cargo.toml                          # with the HTTPS transport
cargo test --manifest-path core/Cargo.toml --no-default-features    # pure logic, mock transport

# Cross-check vectors (reference implementation in Python)
pip install cryptography
python tools/gen_vectors.py --check
python tools/gen_update_vector.py --check                           # update signature, same as scripts/release.py
python tools/gen_account_vectors.py --check                         # Vigil account (specification only; neither the core tests nor CI use them since 0.2.0)

# Signatures
python scripts/sign.py            # adds the XDC-SIG line to new files
python scripts/sign.py --check    # only verifies, as the CI does
```

The Flutter app lives in `app/` and reaches the core through `flutter_rust_bridge` (the bridge crate is `app/rust`, pinned to the same bridge version as the code generator). The generated bindings are not committed; the Rust build hook (`app/rust_builder`, Cargokit) is. On a fresh clone:

1. From the repository root, run `scripts/codegen.ps1` (Windows) or `sh scripts/codegen.sh` (macOS, Linux) to generate the bindings.
2. From `app/`: `flutter run -d macos`, `-d windows` or an Android device.

After changing the Rust API in `app/rust/src/api/`, run the codegen script again. The app has no Vigil account since 0.2.0; `--dart-define=VIGIL_DEMO=true` starts it with demo data (fake `demo-*.example` servers, no network). More detail, including how releases are built and signed, is in `app/README.md`.

### Releases (author only)

A release is published by pushing a tag `vX.Y.Z` equal to `version:` in `app/pubspec.yaml` and `appVersion` in `app/lib/version.dart`. The `Release` workflow builds the Windows, macOS and Android assets, signs the update manifest with the release key (`python scripts/release.py sign`), checks the signature against the key built into the app and publishes the GitHub Release. It stops if no release key is pinned in `core/src/update.rs`. Separately, every push to `main` that touches `app/`, `core/` or the workflows publishes an automatic prototype release (`v<version>-proto.<run>`), signed with the release key when the secret exists; only the newest five are kept. See [SECURITY.md](SECURITY.md#release-key) for the key.

| Folder | What it holds |
|---|---|
| `core/` | `vigil-core`, the Rust security core: QR parsing, pairing, keys, signed requests, the Keel client, update verification, tests and vectors |
| `app/` | The Flutter app (Dart), its Rust bridge crate (`app/rust`), the Cargokit build hook (`app/rust_builder`) and the machine photos (`app/assets/servers`) |
| `native/` | Platform code that Flutter does not cover: the Windows notch window and tray icon, compiled into the Windows runner (see `native/README.md`). On macOS the notch window is `app/macos/Runner/MainFlutterWindow.swift`; the desktop surface itself is Flutter, in `app/lib/desktop/` |
| `tools/` | The Python reference implementation and the vector generators |
| `scripts/` | `sign.py`, `release.py` (release key and update manifest) and the codegen scripts |
| `docs/` | PRD, architecture, design system, translations and the README visuals |
| `.github/` | The automatic checks and the release workflow (`workflows/`) |

### Documentation visuals

The README images are generated, not drawn by hand:

| Tool | What it does |
|---|---|
| `python docs/assets/tools/build_docs_assets.py` | Writes the animated SVG cards (header, buttons, language switch, section titles, concept screens, pairing and architecture diagrams, design-system boards, footer) to `docs/assets/v1/`, in every documentation language, and validates each one as XML. English and European Portuguese strings are in the script; the other languages are in `docs/assets/tools/i18n/` |

When the visuals change, raise `VERSION` in the generator (`v1` → `v2`) and update the paths in the `.md` files, so no browser or GitHub's image cache shows the old version.

The author is not obliged to accept any contribution.

<img src="docs/assets/v1/footer-en.svg" width="100%" alt="XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
