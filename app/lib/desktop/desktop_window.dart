// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:bb754999b4498ed2 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';

/// The desktop window is the notch strip itself (native/windows/vigil_notch_window.cpp,
/// app/macos/Runner/MainFlutterWindow.swift). Everything here is a no-op when the native side is missing
/// (tests, other platforms).
class DesktopWindow {
  static const _channel = MethodChannel('xdc.vigil/window');
  static const _tray = MethodChannel('xdc.vigil/tray');

  /// Fixed logical size of the window: the largest thing it shows (the 960 x 820 server page under the strip).
  static const Size size = Size(1000, 880);

  /// Tests set this to exercise the shell on any OS (the CI runs them on Linux); null = the real platform.
  static bool? debugSupported;

  static bool get supported => debugSupported ?? (Platform.isWindows || Platform.isMacOS);

  /// Places the window at the top centre of the primary display and limits what is drawn and clickable to
  /// [shapes] (window coordinates, logical pixels).
  static Future<void> layout(List<RRect> shapes, {double top = 0}) => _call('layout', {
        'width': size.width,
        'height': size.height,
        'top': top,
        'shapes': [
          for (final s in shapes) [s.left, s.top, s.width, s.height, s.tlRadiusX],
        ],
      });

  /// Hardware notch of the primary display (macOS), or null (Windows, Macs without a notch): then Vigil shows
  /// the floating capsule.
  static Future<Size?> notch() async {
    final m = await _call<Map<Object?, Object?>>('display');
    final w = m?['notchWidth'], h = m?['notchHeight'];
    return w is num && h is num && w > 0 ? Size(w.toDouble(), h.toDouble()) : null;
  }

  static Future<void> focus() => _call('focus');
  static Future<void> quit() => _call('quit');

  static Future<bool> autostart([bool? enabled]) async =>
      await _call<bool>('autostart', enabled == null ? null : {'enabled': enabled}) ?? false;

  /// Native events: `hotkey` (Ctrl+Alt+V), tray `open`, tray `menu` with "add" / "account" / "settings".
  static void listen({required VoidCallback onOpen, required void Function(String item) onMenu}) {
    Future<Object?> handler(MethodCall call) async {
      switch (call.method) {
        case 'hotkey' || 'open':
          onOpen();
        case 'menu':
          if (call.arguments is String) onMenu(call.arguments as String);
      }
      return null;
    }

    _channel.setMethodCallHandler(handler);
    _tray.setMethodCallHandler(handler);
  }

  static Future<T?> _call<T>(String method, [Object? args]) async {
    if (!supported) return null;
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
