# XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:050d96a642a8a02a - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
# Generates the Dart <-> Rust bindings (app/lib/src/rust and app/rust/src/frb_generated.rs).
# Needs: Flutter, Rust (rustup) and flutter_rust_bridge_codegen 2.11.1.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not (Get-Command flutter_rust_bridge_codegen -ErrorAction SilentlyContinue)) {
    cargo install flutter_rust_bridge_codegen --version 2.11.1 --locked
}
Push-Location (Join-Path $root 'app')
try {
    flutter pub get
    flutter_rust_bridge_codegen generate
} finally {
    Pop-Location
}
