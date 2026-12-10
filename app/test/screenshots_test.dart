// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:83e7415e202ae9de - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
// Phone screenshots for design review: PNGs of the main screens at 390 x 844 (and the fleet at 360 x 740).
// Runs only when VIGIL_SCREENSHOTS names an output folder:
//   $env:VIGIL_SCREENSHOTS = 'C:\path\to\folder'; flutter test test/screenshots_test.dart
// Real fonts are loaded (Roboto and Material Icons from the Flutter SDK; a monospace and an italic serif from
// the system) so the text is readable. The data is the demo fleet, shown as in real mode (no demo banner).
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigil/app_state.dart';
import 'package:vigil/core/demo_core.dart';
import 'package:vigil/core/models.dart';
import 'package:vigil/main.dart';
import 'package:vigil/screens/pair_screen.dart';
import 'package:vigil/core/vigil_core.dart';
import 'package:vigil/theme.dart';
import 'package:vigil/update/updater.dart';

final _out = Platform.environment['VIGIL_SCREENSHOTS'];

/// The demo fleet, presented as a real one (no banner), for screenshots only.
class _Fleet extends DemoCore {
  @override
  bool get isDemo => false;
}

class _Empty extends _Fleet {
  @override
  Future<List<PairedServer>> loadServers() async => [];
}

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final file = File(f);
    if (file.existsSync()) loader.addFont(Future.value(ByteData.view(file.readAsBytesSync().buffer)));
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  final flutter = File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
  final fonts = [
    '$flutter/bin/cache/artifacts/material_fonts',
    // flutter_tester lives in bin/cache/artifacts/engine/<platform>/; walk up if the layout differs.
    '${Platform.environment['FLUTTER_ROOT'] ?? ''}/bin/cache/artifacts/material_fonts',
  ].firstWhere((d) => Directory(d).existsSync(), orElse: () => '');
  final roboto = [for (final w in ['regular', 'medium', 'bold', 'black', 'italic', 'bolditalic']) '$fonts/roboto-$w.ttf'];
  await _font('Roboto', roboto);
  // Text without a family (button labels) uses the test's fallback font; on a phone it is the system font.
  await _font('FlutterTest', roboto);
  await _font('MaterialIcons', ['$fonts/materialicons-regular.otf']);
  await _font(monoFamily, ['C:/Windows/Fonts/consola.ttf', 'C:/Windows/Fonts/consolab.ttf', '/System/Library/Fonts/Menlo.ttc']);
  await _font('serif', ['C:/Windows/Fonts/georgiai.ttf', 'C:/Windows/Fonts/georgia.ttf']);
}

Future<void> _shot(WidgetTester tester, GlobalKey key, String name) async {
  await tester.pump();
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_out${Platform.pathSeparator}$name.png');
    await file.writeAsBytes(png!.buffer.asUint8List());
    // ignore: avoid_print
    print('screenshot ${file.path}');
  });
}

Future<GlobalKey> _app(WidgetTester tester, DemoCore core, {Size size = const Size(390, 844)}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final key = GlobalKey();
  await tester.pumpWidget(RepaintBoundary(key: key, child: VigilApp(state: AppState(core))));
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
  // Images (server cut-outs) decode outside the fake clock.
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
  await tester.pumpAndSettle();
  return key;
}

Future<void> _settleImages(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
  await tester.pumpAndSettle();
}

void main() {
  final skip = _out == null;
  setUpAll(() async {
    if (!skip) {
      FlutterSecureStorage.setMockInitialValues({});
      await Directory(_out!).create(recursive: true);
      await _loadFonts();
    }
  });

  testWidgets('welcome (first run)', (tester) async {
    final key = await _app(tester, _Empty());
    await _shot(tester, key, '01-welcome');
  }, skip: skip);

  testWidgets('fleet, alerts, settings, server page', (tester) async {
    final key = await _app(tester, _Fleet());
    await _shot(tester, key, '02-fleet');
    await tester.tap(find.text('Alertas'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await _shot(tester, key, '04-alerts');
    await tester.tap(find.text('Definições'));
    await tester.pumpAndSettle();
    await _shot(tester, key, '05-settings');
    await tester.tap(find.text('Frota').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('demo-lab-board').first);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await _settleImages(tester);
    await _shot(tester, key, '06-server');
    await tester.ensureVisible(find.text('Desempenho'));
    await tester.pumpAndSettle();
    await _shot(tester, key, '14-server-diagnostics');
  }, skip: skip);

  testWidgets('fleet on a small phone (360 x 740)', (tester) async {
    final key = await _app(tester, _Fleet(), size: const Size(360, 740));
    await _shot(tester, key, '03-fleet-360');
  }, skip: skip);

  testWidgets('updates: available, downloading, just updated', (tester) async {
    final core = _Fleet();
    final state = AppState(core);
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: VigilApp(state: state)));
    await tester.pump(const Duration(seconds: 2));
    await settle();
    await tester.tap(find.text('Definições'));
    await settle();
    final u = state.updater
      ..offer = UpdateInfo(
        version: '0.1.57',
        assetName: 'vigil-android.apk',
        assetSize: 41200000,
        downloadUrl: '${releaseDownloadPrefix}v0.1.57-proto.57/vigil-android.apk',
        storeUrl: null,
        manifest: Uint8List(0),
        signature: '',
      )
      ..phase = UpdatePhase.available
      ..lastChecked = DateTime(2026, 12, 9, 11, 30);
    u.notifyListeners();
    await tester.drag(find.byType(ListView).last, const Offset(0, -420));
    await settle();
    await _shot(tester, key, '10-update-available');
    u
      ..phase = UpdatePhase.downloading
      ..progress = 0.42
      ..received = 17300000;
    u.notifyListeners();
    await tester.pump(const Duration(milliseconds: 300));
    await _shot(tester, key, '11-update-downloading');
    u
      ..offer = null
      ..phase = UpdatePhase.upToDate
      ..updatedFrom = '0.1.56';
    u.notifyListeners();
    await tester.pump(const Duration(milliseconds: 300));
    await _shot(tester, key, '12-update-done');
    await tester.tap(find.text('Frota').last);
    await settle();
    await _shot(tester, key, '13-fleet-updated-banner');
  }, skip: skip);

  testWidgets('pairing: server found, 6-digit code, done', (tester) async {
    final key = await _app(tester, _Fleet());
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => const PairScreen(uri: 'vigil://pair?demo=1'))));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await _shot(tester, key, '07-pair-found');
    await tester.tap(find.text('Continuar'));
    // The waiting spinner never settles: pump a fixed time.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 400));
    await _shot(tester, key, '08-pair-code');
    // The demo core approves after three polls (every 2 s).
    // The demo core approves after three polls (every 2 s, each answered after 350 ms). Fixed pumps: after the
    // approval the fleet refresh keeps timers running, so pumpAndSettle would not return.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    // Images (server cut-outs) decode outside the fake clock.
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await _shot(tester, key, '09-pair-done');
  }, skip: skip);
}
