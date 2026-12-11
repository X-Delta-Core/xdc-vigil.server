// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:1e6f22de6c8ab1c9 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigil/app_state.dart';
import 'package:vigil/core/demo_core.dart';
import 'package:vigil/core/keel_access.dart';
import 'package:vigil/core/models.dart';
import 'package:vigil/core/vigil_core.dart';
import 'package:vigil/desktop/desktop_window.dart';
import 'package:vigil/desktop/notch_shell.dart';
import 'package:vigil/desktop/notch_style.dart' show FleetRing;
import 'package:vigil/theme.dart';

class _NetworkDemoCore extends DemoCore {
  bool online = true;

  @override
  Future<TunnelStatus> tunnelStatus(PairedServer server) async {
    if (!online) throw const VigilException('Sem ligação', unreachable: true);
    return const TunnelStatus(TunnelPhase.closed);
  }
}

/// The desktop shell with the demo fleet. The native window channel is faked: it records the shapes the
/// shell asks the window to show (the visible and clickable area).
void main() {
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    DesktopWindow.debugSupported = true;   // the CI runs these tests on Linux too
    addTearDown(() => DesktopWindow.debugSupported = null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('xdc.vigil/window'),
      (call) async {
        calls.add(call);
        return call.method == 'display' ? {'width': 2560.0, 'height': 1080.0, 'scale': 1.0} : null;
      },
    );
  });

  Future<AppState> pump(WidgetTester tester, {DemoCore? core}) async {
    tester.view.physicalSize = const Size(1000, 880);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final state = AppState(core ?? DemoCore());
    await tester.pumpWidget(DesktopNotchApp(state: state));
    // The demo core answers after short delays: let the test clock run them.
    unawaited(state.load());
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    return state;
  }

  List<List<Object?>> lastShapes() =>
      ((calls.lastWhere((c) => c.method == 'layout').arguments as Map)['shapes'] as List).cast<List<Object?>>();

  testWidgets('closed: only the capsule is visible, then the drawer opens and closes with Esc', (tester) async {
    await pump(tester);
    // Closed: one capsule shape, 30 tall, centred near the top.
    final closed = lastShapes();
    expect(closed, hasLength(1));
    expect(closed.single[3], 38.0);
    expect(find.text('Frota'), findsNothing);

    // A click on the strip opens the drawer: one 960-wide shape.
    await tester.tapAt(Offset(500, 10 + 15));
    await tester.pumpAndSettle();
    expect(find.text('Frota'), findsOneWidget);
    expect(find.text('demo-web-01'), findsOneWidget);
    expect(lastShapes().single[2], 960.0);

    // Leve hides the fleet numbers.
    expect(find.text('sites publicados'), findsOneWidget);
    await tester.tap(find.text('Leve'));
    await tester.pumpAndSettle();
    expect(find.text('sites publicados'), findsNothing);

    // Esc collapses it back to the capsule.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Frota'), findsNothing);
    expect(lastShapes().single[3], 38.0);
  });

  testWidgets('a server opens its page inside the notch, and back returns to the fleet', (tester) async {
    await pump(tester);
    await tester.tapAt(Offset(500, 10 + 15));
    await tester.pumpAndSettle();
    await tester.tap(find.text('demo-web-01'));
    await tester.pumpAndSettle();
    expect(find.text('Abrir Keel'), findsOneWidget);
    expect(find.text('Resumo'), findsOneWidget);
    expect(find.text('Desempenho'), findsOneWidget);
    await tester.tap(find.text('Sites'));
    await tester.pumpAndSettle();
    expect(find.text('Visitas não reportadas'), findsOneWidget);
    await tester.tap(find.text('Sistema'));
    await tester.pumpAndSettle();
    expect(find.text('Copiar resumo'), findsOneWidget);
    await tester.tap(find.text('Frota'));
    await tester.pumpAndSettle();
    expect(find.text('Emparelhar'), findsOneWidget);
  });

  testWidgets('keyboard: Tab shows the island, Enter opens the panel, Esc closes it', (tester) async {
    await pump(tester);
    expect(find.text('Pausar alertas'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(find.text('Pausar alertas'), findsOneWidget);
    expect(find.text('Atualizar'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Frota'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Frota'), findsNothing);
  });

  testWidgets('the island pauses and resumes the capsule alerts', (tester) async {
    final state = await pump(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pausar alertas'));
    await tester.pumpAndSettle();
    expect(state.alertsPaused, isTrue);
    expect(find.text('Retomar'), findsOneWidget);
    await tester.tap(find.text('Retomar'));
    await tester.pumpAndSettle();
    expect(state.alertsPaused, isFalse);
  });

  testWidgets('the capsule says what the fleet needs in a few words, logo first', (tester) async {
    final state = await pump(tester);
    expect(capsuleSummary(state), '2 precisam de si');
    expect(find.byType(VigilMark), findsOneWidget);
    // Logo on the left: it starts before the status ring.
    expect(tester.getTopLeft(find.byType(VigilMark)).dx, lessThan(tester.getTopLeft(find.byType(FleetRing)).dx));
  });
  testWidgets('losing private proof hides the open server and its fleet entry', (tester) async {
    final core = _NetworkDemoCore();
    final state = await pump(tester, core: core);
    await tester.tapAt(const Offset(500, 25));
    await tester.pumpAndSettle();
    await tester.tap(find.text('demo-web-01'));
    await tester.pumpAndSettle();
    expect(find.text('Abrir Keel'), findsOneWidget);
    core.online = false;
    await state.poll();
    await tester.pumpAndSettle();
    expect(find.text('Abrir Keel'), findsNothing);
    expect(find.text('demo-web-01'), findsNothing);
    await tester.tap(find.text('Frota'));
    await tester.pumpAndSettle();
    expect(find.text('demo-web-01'), findsNothing);
    core.online = true;
    final renewed = state.poll();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await renewed;
    await tester.pumpAndSettle();
    expect(find.text('demo-web-01'), findsOneWidget);
  });

  test('two demo servers keep independent tunnels and addresses', () async {
    final core = DemoCore();
    final servers = (await core.loadServers()).where((server) => server.isAdmin).take(2).toList();
    final results = await Future.wait([
      for (final server in servers)
        core.startTunnel(server, keelTunnelMinutes).then(
            (status) => waitForKeelTunnel(core, server, status, poll: Duration.zero)),
    ]);

    expect(results.map((result) => result.url).toSet(), hasLength(2));
    await core.closeTunnel(servers.first);
    expect((await core.tunnelStatus(servers.first)).phase, TunnelPhase.closed);
    expect((await core.tunnelStatus(servers.last)).phase, TunnelPhase.open);
  });
}
