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
3. **Sign the CLA** (once): a bot comments on the PR and you reply with the sentence it shows. The text is in [CLA.md](CLA.md).
4. The checks run automatically on GitHub and must pass: Rust tests, the cross-check vectors and the file signatures.
5. The PR stays **pending**: the author (`@Leonwardo`) reviews it, may ask for changes and is the only one who accepts or declines it. Nobody can push directly to `main`.

## Terms

- You confirm the code is yours and you accept the [CLA](CLA.md) and **section 4 of the [licence](LICENSE)**: X Delta Core may use, modify and relicense your contribution as part of Vigil. You keep authorship.
- Do not remove or change the `XDC-SIG` lines at the top of the files. New files get theirs with `python scripts/sign.py`.
- Security: never open a public issue for a vulnerability. See [SECURITY.md](SECURITY.md).
- The pairing protocol is a contract with XDC Keel (`docs/vigil-pairing.md` in the Keel repository). A change to it is never made here alone: it bumps the protocol version and lands in both repositories together.
- Anything that touches trust (keys, pairing, signatures, storage) belongs in `core/`, in Rust, with tests. The UI never decides whether a server is trusted.
- No new dependencies without prior discussion, above all in `core/`.
- Documentation: the English files are the reference; translations go in `docs/<language>/`.

## Development

You need **Rust** (stable, 1.75 or newer), **Python 3.11+** (for the signature script and the test vectors) and, for the apps, the **Flutter SDK** with the toolchain of each platform you build for: Xcode on macOS, Visual Studio with the C++ workload on Windows, Android Studio and the NDK for Android.

```bash
git clone https://github.com/X-Delta-Core/xdc-vigil.server.git && cd xdc-vigil.server

# Shared core
cargo test --manifest-path core/Cargo.toml                          # with the HTTPS transport
cargo test --manifest-path core/Cargo.toml --no-default-features    # pure logic, mock transport

# Cross-check vectors (reference implementation in Python)
pip install cryptography
python tools/gen_vectors.py --check

# Signatures
python scripts/sign.py            # adds the XDC-SIG line to new files
python scripts/sign.py --check    # only verifies, as the CI does
```

The Flutter app lives in `app/` and reaches the core through `flutter_rust_bridge` (the bridge crate is `app/rust`, pinned to the same bridge version as the code generator). From `app/`: `flutter pub get`, then `flutter run -d macos`, `-d windows` or an Android device. After changing the Rust API in `app/rust/src/api/`, regenerate the bindings with `flutter_rust_bridge_codegen generate`.

| Folder | What it holds |
|---|---|
| `core/` | `vigil-core`, the Rust security core: QR parsing, pairing, keys, signed requests, the Keel client, tests and vectors |
| `app/` | The Flutter app (Dart) and its Rust bridge crate (`app/rust`) |
| `native/` | Platform code that Flutter does not cover: the macOS notch panel (Swift, `NSPanel`) and the Windows tray and flyout |
| `tools/` | The Python reference implementation and the vector generator |
| `scripts/` | `sign.py` and other repository scripts |
| `docs/` | PRD, architecture, design system, translations and the README visuals |
| `.github/` | CODEOWNERS and the automatic checks |

### Documentation visuals

The README images are generated, not drawn by hand:

| Tool | What it does |
|---|---|
| `python docs/assets/tools/build_docs_assets.py` | Writes the animated SVG cards (header, buttons, language switch, section titles, concept screens, pairing and architecture diagrams, design-system boards, footer) to `docs/assets/v1/`, in English and Portuguese, and validates each one as XML |

When the visuals change, raise `VERSION` in the generator (`v1` → `v2`) and update the paths in the `.md` files, so no browser or GitHub's image cache shows the old version.

The author is not obliged to accept any contribution.

<img src="docs/assets/v1/footer-en.svg" width="100%" alt="XDC Vigil by X Delta Core. Faro, Portugal. XDC Source-Available License 1.0."/>
