// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:abc416d3f98e783f - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:vigil/app_state.dart';
import 'package:vigil/core/demo_core.dart';
import 'package:vigil/core/handoff_transport.dart';
import 'package:vigil/core/models.dart';
import 'package:vigil/main.dart';

void main() {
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
      final p = PairedServer(bindingJson: binding, kind: DeviceKind.vps);
      expect(p.name, 'demo-web-01');
      expect(p.isAdmin, isTrue);
      final restored = PairedServer.fromStorage(p.toStorage());
      expect(restored.kind, DeviceKind.vps);
      expect(restored.bindingJson, binding);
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

  testWidgets('demo mode shows the banner and the fake fleet', (tester) async {
    final state = AppState(DemoCore());
    await tester.pumpWidget(VigilApp(state: state));
    await tester.pumpAndSettle();
    expect(find.textContaining('MODO DEMONSTRAÇÃO'), findsOneWidget);
    expect(find.text('demo-web-01'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Emparelhar'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Emparelhar'), findsOneWidget);
  });
}
