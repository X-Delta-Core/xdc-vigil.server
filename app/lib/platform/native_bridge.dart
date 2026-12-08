// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:86db9615344a8ae8 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:io';

import 'package:flutter/services.dart';

import '../core/models.dart';

/// Pushes the fleet state to the native desktop surfaces (native/macos notch panel, native/windows tray).
/// Silently does nothing until those are wired into the runner (see native/README.md).
class NativeBridge {
  static const _notch = MethodChannel('xdc.vigil/notch');
  static const _tray = MethodChannel('xdc.vigil/tray');

  /// `kind` selects the photo the notch drawer shows (the Flutter asset `assets/servers/<kind>.png`).
  static Future<void> update(List<({String name, Health health, HardwareKind kind})> fleet, String sentence) async {
    try {
      if (Platform.isMacOS) {
        await _notch.invokeMethod<void>('update', [
          for (final f in fleet) {'name': f.name, 'health': f.health.name, 'kind': f.kind.wire},
        ]);
      } else if (Platform.isWindows) {
        await _tray.invokeMethod<void>('update', {
          'tooltip': sentence.length > 120 ? sentence.substring(0, 120) : sentence,
          'alert': fleet.any((f) => f.health == Health.critical),
        });
      }
    } on MissingPluginException {
      // Native side not installed in this runner yet.
    }
  }
}
