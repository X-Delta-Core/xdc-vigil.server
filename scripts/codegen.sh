#!/usr/bin/env sh
# XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:5a29c66efad676d0 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
# Generates the Dart <-> Rust bindings (app/lib/src/rust and app/rust/src/frb_generated.rs).
# Needs: Flutter, Rust (rustup) and flutter_rust_bridge_codegen 2.11.1.
set -eu
root="$(cd "$(dirname "$0")/.." && pwd)"
command -v flutter_rust_bridge_codegen >/dev/null 2>&1 || cargo install flutter_rust_bridge_codegen --version 2.11.1 --locked
cd "$root/app"
flutter pub get
flutter_rust_bridge_codegen generate
