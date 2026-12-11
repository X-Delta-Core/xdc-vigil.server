// Frame capture for the README GIFs (docs/assets/tools/build_flow_gifs.py stitches the frames into GIFs).
//
// This is NOT part of the app or of its test suite. It renders the real Vigil widgets, with the demo core and
// demo data, through `flutter test` and saves PNG frames. Run it from the `app/` folder:
//
//   $env:VIGIL_FRAMES = 'C:\path\to\frames'
//   flutter test ../docs/assets/tools/vigil_flows_test.dart
//
// Frame names are <flow>-<NN>.png (phone frames at 780 x 1688, desktop frames at 1500 x 1320, transparent
// outside the notch, capsule and drawer).
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigil/app_state.dart';
import 'package:vigil/core/demo_core.dart';
import 'package:vigil/core/models.dart';
import 'package:vigil/core/vigil_core.dart';
import 'package:vigil/desktop/desktop_window.dart';
import 'package:vigil/desktop/notch_shell.dart';
import 'package:vigil/main.dart';
import 'package:vigil/screens/pair_screen.dart';
import 'package:vigil/theme.dart';
import 'package:vigil/update/updater.dart';

final _out = Platform.environment['VIGIL_FRAMES'];

/// The demo fleet shown without the demo banner (the GIFs are captioned as demo data instead).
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
    '${Platform.environment['FLUTTER_ROOT'] ?? ''}/bin/cache/artifacts/material_fonts',
  ].firstWhere((d) => Directory(d).existsSync(), orElse: () => '');
  final roboto = [for (final w in ['regular', 'medium', 'bold', 'black', 'italic', 'bolditalic']) '$fonts/roboto-$w.ttf'];
  await _font('Roboto', roboto);
  await _font('FlutterTest', roboto);
  await _font('MaterialIcons', ['$fonts/materialicons-regular.otf']);
  await _font(monoFamily, ['C:/Windows/Fonts/consola.ttf', 'C:/Windows/Fonts/consolab.ttf']);
  await _font('serif', ['C:/Windows/Fonts/georgiai.ttf', 'C:/Windows/Fonts/georgia.ttf']);
}

int _n = 0;

Future<void> _shot(WidgetTester tester, GlobalKey key, String flow, {double ratio = 2}) async {
  await tester.pump();
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: ratio);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    final name = '$flow-${(_n++).toString().padLeft(2, '0')}';
    await File('$_out${Platform.pathSeparator}$name.png').writeAsBytes(png!.buffer.asUint8List());
    // ignore: avoid_print
    print('frame $name');
  });
}

Future<void> _images(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
  await tester.pump(const Duration(milliseconds: 100));
}

Future<GlobalKey> _phone(WidgetTester tester, DemoCore core, {bool light = false}) async {
  tester.platformDispatcher.platformBrightnessTestValue = light ? Brightness.light : Brightness.dark;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final key = GlobalKey();
  await tester.pumpWidget(RepaintBoundary(key: key, child: VigilApp(state: AppState(core))));
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
  await _images(tester);
  await tester.pumpAndSettle();
  return key;
}

Future<GlobalKey> _desktop(WidgetTester tester, DemoCore core) async {
  tester.view.physicalSize = const Size(1000, 880);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final state = AppState(core);
  final key = GlobalKey();
  await tester.pumpWidget(RepaintBoundary(key: key, child: DesktopNotchApp(state: state)));
  unawaited(state.load());
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
  await _images(tester);
  return key;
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

  setUp(() {
    DesktopWindow.debugSupported = true;
    addTearDown(() => DesktopWindow.debugSupported = null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('xdc.vigil/window'),
      (call) async => call.method == 'display' ? {'width': 2560.0, 'height': 1080.0, 'scale': 1.0} : null,
    );
  });

  // ---- 1. Phone pairing: welcome, server found, 6-digit code, approved in Keel, fleet ------------------------
  testWidgets('phone pairing', (tester) async {
    _n = 0;
    final key = await _phone(tester, _Empty());
    await _shot(tester, key, 'pair'); // 00 welcome
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => const PairScreen(uri: 'vigil://pair?demo=1'))));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await _shot(tester, key, 'pair'); // 01 server found
    await tester.tap(find.text('Continuar'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 400));
    await _shot(tester, key, 'pair'); // 02 code, waiting for Keel
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await _shot(tester, key, 'pair'); // 03 added
  }, skip: skip);

  // ---- 2. Phone fleet: fleet, alerts, server page, diagnostics -----------------------------------------------
  testWidgets('phone fleet and alerts', (tester) async {
    _n = 0;
    final key = await _phone(tester, _Fleet());
    await _shot(tester, key, 'fleet'); // 00 fleet
    await tester.tap(find.text('Alertas'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await _shot(tester, key, 'fleet'); // 01 alerts
    await tester.tap(find.text('Site em baixo'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    await _shot(tester, key, 'fleet'); // 02 alert details
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Frota').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('demo-lab-board').first);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await _images(tester);
    await _shot(tester, key, 'fleet'); // 03 server page
    final list = find.byType(Scrollable).last;
    for (var i = 0; i < 2; i++) {
      await tester.drag(list, const Offset(0, -560));
      await tester.pumpAndSettle();
      await _images(tester);
      await _shot(tester, key, 'fleet'); // 04, 05 scrolled
    }
  }, skip: skip);

  // ---- 2b. Phone in light mode ---------------------------------------------------------------------------------
  testWidgets('phone light', (tester) async {
    _n = 0;
    final key = await _phone(tester, _Fleet(), light: true);
    await _shot(tester, key, 'light'); // 00 fleet
    await tester.tap(find.text('Alertas'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await _shot(tester, key, 'light'); // 01 alerts
    await tester.tap(find.text('Frota').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('demo-api-eu').first);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await _images(tester);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -520));
    await tester.pumpAndSettle();
    await _images(tester);
    await _shot(tester, key, 'light'); // 02 server, performance
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -700));
    await tester.pumpAndSettle();
    await _shot(tester, key, 'light'); // 03 server, more
  }, skip: skip);

  // ---- 3. Updates -------------------------------------------------------------------------------------------
  testWidgets('phone update', (tester) async {
    _n = 0;
    final state = AppState(_Fleet());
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
        version: '0.2.1',
        assetName: 'vigil-android.apk',
        assetSize: 41200000,
        downloadUrl: '${releaseDownloadPrefix}v0.2.1/vigil-android.apk',
        storeUrl: null,
        manifest: Uint8List(0),
        signature: '',
      )
      ..phase = UpdatePhase.available
      ..lastChecked = DateTime(2026, 12, 11, 9, 30);
    u.notifyListeners();
    await tester.drag(find.byType(ListView).last, const Offset(0, -420));
    await settle();
    await _shot(tester, key, 'update'); // 00
    u
      ..phase = UpdatePhase.downloading
      ..progress = 0.42
      ..received = 17300000;
    u.notifyListeners();
    await tester.pump(const Duration(milliseconds: 300));
    await _shot(tester, key, 'update'); // 01
    u
      ..offer = null
      ..phase = UpdatePhase.upToDate
      ..updatedFrom = '0.2.0';
    u.notifyListeners();
    await tester.pump(const Duration(milliseconds: 300));
    await _shot(tester, key, 'update'); // 02
  }, skip: skip);

  // ---- 4. Desktop: capsule, drawer, server page, diagnostics, analysis ---------------------------------------
  testWidgets('desktop fleet', (tester) async {
    _n = 0;
    final key = await _desktop(tester, _Fleet());
    await _shot(tester, key, 'desk', ratio: 1.5); // 00 capsule
    // Keyboard focus (same as hover): the island opens under the capsule.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await _images(tester);
    await _shot(tester, key, 'desk', ratio: 1.5); // 01 island
    await tester.tapAt(const Offset(500, 29));
    await tester.pumpAndSettle();
    await _images(tester);
    await _shot(tester, key, 'desk', ratio: 1.5); // 02 drawer
    await tester.tap(find.text('demo-lab-board').first);
    await tester.pumpAndSettle();
    await _images(tester);
    await _shot(tester, key, 'desk', ratio: 1.5); // 03 server page
    await tester.tap(find.text('Sites'));
    await tester.pumpAndSettle();
    await _images(tester);
    await _shot(tester, key, 'desk', ratio: 1.5); // 04 sites and traffic (honest empty state)
    await tester.tap(find.text('Sistema'));
    await tester.pumpAndSettle();
    await _images(tester);
    await _shot(tester, key, 'desk', ratio: 1.5); // 05 system and updates
    await tester.tap(find.text('Frota').first);
    await tester.pumpAndSettle();
    if (find.text('Análise').evaluate().isNotEmpty) {
      await tester.tap(find.text('Análise'));
      await tester.pumpAndSettle();
      await _images(tester);
      await _shot(tester, key, 'desk', ratio: 1.5); // 06 analysis
    }
  }, skip: skip);

  // ---- 5. Desktop: add a server with a code -------------------------------------------------------------------
  testWidgets('desktop add with code', (tester) async {
    _n = 0;
    final key = await _desktop(tester, _Empty());
    await tester.tapAt(const Offset(500, 29));
    await tester.pumpAndSettle();
    await _shot(tester, key, 'code', ratio: 1.5); // 00 drawer, no servers
    await tester.tap(find.text('Emparelhar'));
    await tester.pumpAndSettle();
    await _shot(tester, key, 'code', ratio: 1.5); // 01 add sheet
    await tester.tap(find.text('Adicionar com código'));
    await tester.pumpAndSettle();
    await _shot(tester, key, 'code', ratio: 1.5); // 02 paste screen
    await tester.enterText(find.byType(TextField).first, 'vigil://pair?v=1&u=https%3A%2F%2Fdemo-new.example&t=DEMO&k=DEMO');
    await tester.pump(const Duration(milliseconds: 300));
    await _shot(tester, key, 'code', ratio: 1.5); // 03 code pasted
    await tester.tap(find.text('Continuar'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 400));
    await _shot(tester, key, 'code', ratio: 1.5); // 04 6-digit code
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await _shot(tester, key, 'code', ratio: 1.5); // 05 added
  }, skip: skip);

  // ---- 6. Phone <-> computer link ----------------------------------------------------------------------------
  testWidgets('desktop phone link page', (tester) async {
    _n = 0;
    final key = await _desktop(tester, DemoCore());
    await tester.tapAt(const Offset(500, 29));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Definições'));
    await tester.pumpAndSettle();
    await _shot(tester, key, 'link-desk', ratio: 1.5); // 00 settings
    await tester.tap(find.text('Ligar telemóvel'));
    await tester.pumpAndSettle();
    await _images(tester);
    await _shot(tester, key, 'link-desk', ratio: 1.5); // 01 QR
  }, skip: skip);

  testWidgets('phone computers screen', (tester) async {
    _n = 0;
    final key = await _phone(tester, _Fleet());
    await tester.tap(find.text('Definições'));
    await tester.pumpAndSettle();
    await _shot(tester, key, 'link-phone'); // 00 settings
    await tester.tap(find.text('Ligar o computador'));
    await tester.pumpAndSettle();
    await _shot(tester, key, 'link-phone'); // 01 computers
  }, skip: skip);
}
