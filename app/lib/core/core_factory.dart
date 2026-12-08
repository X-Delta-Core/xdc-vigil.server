// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:f979bc8f91fead93 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'demo_core.dart';
import 'rust_core.dart';
import 'vigil_core.dart';

/// Single place that knows about the Rust bindings, so the rest of the app depends only on [VigilCore].
Future<VigilCore> createCore({required bool demo}) async => demo ? DemoCore() : await RustCore.create();
