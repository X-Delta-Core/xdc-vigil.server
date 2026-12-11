// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:abc416d3f98e783f - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart' show Center, Key, MaterialApp, Offset, Scaffold, Size, Text, TextField, Widget;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigil/app_state.dart';
import 'package:vigil/core/demo_core.dart';
import 'package:vigil/core/handoff_transport.dart';
import 'package:vigil/core/models.dart';
import 'package:vigil/main.dart';
import 'package:vigil/widgets/device_image.dart';
import 'package:vigil/widgets/device_lock.dart';
import 'package:vigil/widgets/rings.dart';

void main() {
  testWidgets('a stored PIN hides the mobile interface until it is verified', (tester) async {
    FlutterSecureStorage.setMockInitialValues({'xdc.vigil.applock.pin': '123456'});
    addTearDown(() => FlutterSecureStorage.setMockInitialValues({}));
    final state = AppState(DemoCore());
    addTearDown(state.dispose);
    await tester.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        builder: (_, child) => DeviceLock(child: child!),
        home: const Scaffold(body: Text('Frota protegida')),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Frota protegida'), findsNothing);
    await tester.enterText(find.byType(TextField), '654321');
    await tester.ensureVisible(find.text('Desbloquear'));
    await tester.tap(find.text('Desbloquear'));
    await tester.pumpAndSettle();
    expect(find.text('Código incorreto.'), findsOneWidget);
    expect(find.text('Frota protegida'), findsNothing);
    await tester.enterText(find.byType(TextField), '123456');
    await tester.ensureVisible(find.text('Desbloquear'));
    await tester.tap(find.text('Desbloquear'));
    await tester.pumpAndSettle();
    expect(find.text('Frota protegida'), findsOneWidget);
  });

  group('models', () {
    test('summary parsing is tolerant and computes health', () {
      // Keel's GET /api/vigil/v1/summary shape (server/vigil.py).
      final s = Summary.parse(jsonEncode({
        'server': {'id': 'ks_1', 'name': 'demo', 'keel': '1.4.0', 'host': {'os': 'Ubuntu 24.04'}},
        'metrics': {
          'cpu': 12,
          'memory': {'used': 2, 'total': 8, 'percent': 25.0},
          'disk': {'used': 90, 'total': 100, 'percent': 90.0},
          'network': {'rx': 10, 'tx': 20},
          'load': null,
          'uptime': 3600.5,
        },
        'sites': {'total': 3, 'published': 2},
        'alerts': {'danger': 0, 'warning': 0},
        'unknown': true,
      }));
      expect(s.memory.percent, 25);
      expect(s.diskPercent, 90);
      expect(s.load, isEmpty);
      expect(s.version, '1.4.0');
      expect(s.health, Health.warn);
      expect(Summary.parse('{}').health, Health.ok);
      expect(Summary.parse(jsonEncode({'alerts': {'danger': 1}})).health, Health.critical);
    });

    test('paired server reads the binding written by the Rust core', () {
      final binding = jsonEncode({
        'url': 'https://panel.example.test',
        'keel_key': 'k',
        'server': {'id': 's-1', 'name': 'demo-web-01', 'url': 'https://panel.example.test'},
        'device_id': 'd-1',
        'role': 'admin',
      });
      final p = PairedServer(bindingJson: binding);
      expect(p.name, 'demo-web-01');
      expect(p.isAdmin, isTrue);
      // Older Keel: no hardware in the binding.
      expect(p.kind, HardwareKind.unknown);
      p.hardware = const Hardware(kind: HardwareKind.vps, provider: 'hetzner');
      final restored = PairedServer.fromStorage(p.toStorage());
      expect(restored.kind, HardwareKind.vps);
      expect(restored.hardware.provider, 'hetzner');
      expect(restored.bindingJson, binding);
      // Storage written before hardware existed (`kind` of the old illustrations) still loads.
      expect(PairedServer.fromStorage({'binding': binding, 'kind': 'rack'}).kind, HardwareKind.unknown);
    });

    test('hardware from the binding and the summary', () {
      final binding = jsonEncode({
        'url': 'https://panel.example.test',
        'keel_key': 'k',
        'server': {
          'id': 's-1',
          'name': 'studio',
          'url': 'https://panel.example.test',
          'hardware': {'kind': 'mac-studio', 'vendor': 'Apple', 'model': null, 'provider': null},
        },
        'device_id': 'd-1',
        'role': 'operator',
      });
      expect(PairedServer(bindingJson: binding).kind, HardwareKind.macStudio);
      final s = Summary.parse(jsonEncode({
        'server': {'hardware': {'kind': 'raspberry-pi', 'model': 'Raspberry Pi 4 Model B'}},
      }));
      expect(s.hardware.kind, HardwareKind.raspberryPi);
      expect(hardwareLine(s.hardware), 'Raspberry Pi · Raspberry Pi 4 Model B');
      expect(hardwareLine(const Hardware(kind: HardwareKind.vps, provider: 'hetzner')), 'VPS · Hetzner');
      expect(Summary.parse('{"server":{"hardware":"x"}}').hardware.kind, HardwareKind.unknown);
      expect(HardwareKind.parse('toaster'), HardwareKind.unknown);
      expect(HardwareKind.parse(7), HardwareKind.unknown);
    });

    test('every machine type has a photo', () {
      for (final k in HardwareKind.values) {
        final f = File(serverPhotoAsset(k));
        expect(f.existsSync(), isTrue, reason: k.wire);
        // Resized: about 1200 px wide, well under 300 KiB.
        expect(f.lengthSync(), lessThan(300 * 1024), reason: k.wire);
      }
      expect(File('assets/servers/CREDITS.md').readAsStringSync(), contains('Unsplash License'));
    });

    test('alert list', () {
      final list = Alert.parseList(jsonEncode({
        'alerts': [
          {'id': 'a', 'level': 'danger', 'title': 'Site em baixo', 'detail': 'x'},
        ],
      }));
      expect(list.single.health, Health.critical);
    });

    test('tunnel status', () {
      expect(TunnelStatus.parse('{"state":"starting","job":"j"}').phase, TunnelPhase.starting);
      final open = TunnelStatus.parse('{"state":"open","url":"https://a.trycloudflare.com","expires":1765139900.5}');
      expect(open.phase, TunnelPhase.open);
      expect(open.url, 'https://a.trycloudflare.com');
      expect(TunnelStatus.parse('{"state":"weird"}').phase, TunnelPhase.closed);
    });
  });

  test('hand-off only binds to private IPv4 addresses', () {
    expect(isPrivateIPv4(InternetAddress('192.168.1.2')), isTrue);
    expect(isPrivateIPv4(InternetAddress('10.0.0.1')), isTrue);
    expect(isPrivateIPv4(InternetAddress('172.20.0.1')), isTrue);
    expect(isPrivateIPv4(InternetAddress('172.32.0.1')), isFalse);
    expect(isPrivateIPv4(InternetAddress('8.8.8.8')), isFalse);
  });

  testWidgets('critical pulses, other states do not, and reduced motion stops it', (tester) async {
    Widget dot(Health h) => MaterialApp(home: Center(child: StatusDot(h)));
    await tester.pumpWidget(dot(Health.ok));
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(dot(Health.critical));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(dot(Health.warn));
    await tester.pumpWidget(dot(Health.critical));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.bySemanticsLabel('Crítico'), findsOneWidget);
  });

  testWidgets('demo mode shows the banner and the fake fleet', (tester) async {
    // The demo fleet has a critical server whose mark pulses forever; reduced motion lets pumpAndSettle settle.
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    // A phone screen (390 x 844), as the app is laid out for.
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final state = AppState(DemoCore());
    await tester.pumpWidget(VigilApp(state: state));
    await tester.pumpAndSettle();
    expect(find.textContaining('MODO DEMONSTRAÇÃO'), findsOneWidget);
    // The machine that needs attention is the large ring; the others are in the grid; the tab bar is there.
    expect(find.text('demo-lab-board'), findsWidgets);
    expect(find.text('demo-web-01'), findsWidgets);
    expect(find.text('Frota'), findsWidgets);
    expect(find.text('Alertas'), findsOneWidget);
    expect(find.text('Definições'), findsOneWidget);
    await tester.drag(find.byKey(const Key('fleet-list')), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Emparelhar servidor'), findsOneWidget);
  });
}
