# Vigil app (Flutter)

One Flutter app for Android, iOS, Windows and macOS. Every security decision (QR parsing, Keel signature,
SAS, request signing, HTTPS client) runs in the Rust core (`../core`) through `rust/` (flutter_rust_bridge).
The UI only talks to `lib/core/vigil_core.dart`.

| Path | What |
|---|---|
| `lib/core/` | `VigilCore` interface, `RustCore` (real), `DemoCore` (fake data), keystore wrapper, LAN hand-off |
| `lib/screens/` | Server list, server page, phone pairing, desktop add flow, phone delegation |
| `lib/widgets/` | Machine illustrations and server rings |
| `lib/platform/` | Bridge to the native notch panel (macOS) and tray (Windows) in `../native` |
| `rust/` | Bridge crate exposing `vigil-core` to Dart |

## Requirements

- Flutter 3.29 or later (Dart 3.7)
- Rust (stable) and `flutter_rust_bridge_codegen` 2.11.1
- Windows: Developer Mode on (Flutter plugins need symlinks): `start ms-settings:developers`
- Android Studio / Xcode / Visual Studio for the respective targets

## First build

```bash
# from the repository root
pwsh scripts/codegen.ps1        # or: sh scripts/codegen.sh
cd app
flutter_rust_bridge_codegen integrate --no-enable-integration-test   # once: adds rust_builder (Cargokit)
flutter run
```

`codegen` writes `lib/src/rust/` and `rust/src/frb_generated.rs` (both ignored by git). `integrate` adds the
`rust_builder/` plugin that compiles `rust/` for each platform; review the `pubspec.yaml` change it makes.

## Demo mode

```bash
flutter run --dart-define=VIGIL_DEMO=true
```

Fake fleet (`demo-*.example`), no network, no keystore, and a permanent gold banner
"MODO DEMONSTRAÇÃO · dados fictícios" so screenshots can never be mistaken for real servers. Demo mode does
not need the Rust bindings at run time. If the security core fails to load, the app also starts in demo mode
and the banner says why.

## Flows

- **Phone pairing:** scan Keel's QR code (`vigil://pair?v=1&u&t&k`) → code checked in Rust → claim → Keel's
  signature verified against the key in the QR code → 6-digit code shown → polls `pair/status` every 2 s for up
  to 5 min until the administrator approves in Keel. There is no way to type an address.
- **Desktop add:** the desktop shows `vigil://delegate?...` with its own key and a one-time secret; an admin
  phone scans it, calls `POST /api/vigil/v1/devices` on the chosen servers and hands the result to the desktop
  over the LAN, sealed with the secret, with Keel's signature on each server (see `core/src/handoff.rs` and
  contract section 6.1).
- **Server page:** summary, alerts, *Abrir Keel* (one-time link opened in the system browser; only accepted on the
  panel address or the currently open Keel tunnel) and, for administrators, a 15-minute tunnel: `POST` answers
  `starting` and the app polls `GET /v1/tunnel` every 2 s for up to 90 s.

## Tests

```bash
flutter analyze
flutter test
```

`flutter analyze` reports the missing `lib/src/rust/*` files until `codegen` has run.

## Security notes

- Android: `FLAG_SECURE`, backups and device transfer disabled. iOS/macOS: Keychain items are this-device-only.
- The device seed lives in the platform keystore and is passed to Rust only for the duration of a call.
- Plain `http` is accepted only for private-network panels (RFC 1918, link-local, CGNAT, `.local`/`.lan`/`.internal`/`.home.arpa`),
  as the contract allows when the administrator chose such an address; the app warns. Loopback only in debug builds.
