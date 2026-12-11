// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:27c4de74fdec2cb1 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigil/app_state.dart';
import 'package:vigil/core/demo_core.dart';
import 'package:vigil/core/models.dart';
import 'package:vigil/theme.dart';
import 'package:vigil/ui/charts.dart';
import 'package:vigil/ui/glass.dart';
import 'package:vigil/widgets/server_insights.dart';

Future<Summary> _demoSummary() async {
  final core = DemoCore();
  final servers = await core.loadServers();
  return core.summary(servers[1]);
}

Widget _app(AppState state, Widget child, {Brightness brightness = Brightness.dark}) => AppScope(
      state: state,
      child: MaterialApp(
        theme: vigilTheme(brightness),
        home: Scaffold(body: GlassBackdrop(child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: child))),
      ),
    );

void main() {
  group('Summary: the extra fields Keel sends', () {
    test('are read when present', () {
      final s = Summary.parse(jsonEncode({
        'server': {
          'name': 'web',
          'host': {
            'os': 'Linux',
            'kernel': '6.8',
            'arch': 'x86_64',
            'cpu': 'Xeon',
            'cores': 4,
            'disks': [
              {'mount': '/', 'device': '/dev/sda1', 'filesystem': 'ext4', 'used': 5, 'total': 10, 'percent': 50},
            ],
          },
        },
        'metrics': {
          'cpu': 10,
          'per_cpu': [1, 2, 3, 4],
          'memory': {'used': 1, 'total': 2, 'percent': 50, 'available': 1},
          'swap': {'used': 0, 'total': 4, 'percent': 0},
          'io': {'read': 100, 'write': 50},
          'process_count': 90,
        },
      }));
      expect(s.host.kernel, '6.8');
      expect(s.host.cores, 4);
      expect(s.host.disks.single.percent, 50);
      expect(s.perCpu, [1, 2, 3, 4]);
      expect(s.swap!.total, 4);
      expect(s.diskRead, 100);
      expect(s.processCount, 90);
      expect(s.memoryAvailable, 1);
    });

    test('are simply absent for an older Keel (no invented values)', () {
      final s = Summary.parse(jsonEncode({'server': {'name': 'old'}, 'metrics': {'cpu': 5}}));
      expect(s.host.isEmpty, isTrue);
      expect(s.perCpu, isEmpty);
      expect(s.swap, isNull);
      expect(s.diskRead, isNull);
      expect(s.processCount, isNull);
    });
  });

  group('history helpers', () {
    List<MetricPoint> series(int minutes, double step) {
      final now = DateTime(2026, 1, 1, 12);
      return [for (var i = 0; i <= minutes; i += 2) (at: now.subtract(Duration(minutes: minutes - i)), cpu: i * step, memory: 40, disk: 50)];
    }

    test('trendOf looks at the second half against the first', () {
      expect(trendOf([10, 10, 10, 10, 40, 40, 40, 40]), Trend.up);
      expect(trendOf([40, 40, 40, 40, 10, 10, 10, 10]), Trend.down);
      expect(trendOf([20, 21, 20, 21]), Trend.flat);
      expect(trendOf([1, 2]), Trend.flat);
    });

    test('ranges only offer what the data covers', () {
      expect(availableRanges(const []), isEmpty);
      expect(availableRanges(series(20, 1)).map((r) => r.label), ['15 min']);
      expect(availableRanges(series(60, 1)).map((r) => r.label), ['15 min', '30 min', '1 h']);
    });

    test('health sentence names real numbers and what is wrong', () async {
      final calm = await DemoCore().summary((await DemoCore().loadServers())[0]);
      expect(healthSentence(calm), startsWith('Tudo em ordem: CPU 23 %'));
      final hot = await _demoSummary();
      expect(healthSentence(hot), allOf(startsWith('Precisa de atenção'), contains('disco a 86 %')));
    });

    test('formatters', () {
      expect(formatBytes(1.5e9), '1.5 GB');
      expect(formatRate(2e6), '2 MB/s');
      expect(formatUptime(const Duration(days: 3, hours: 5)), '3 d 5 h');
      expect(formatUptime(const Duration(minutes: 7)), '7 min');
    });
  });

  for (final brightness in Brightness.values) {
    group('ServerInsights (${brightness.name})', () {
      testWidgets('shows data and honest empty states, with large text and no overflow', (tester) async {
        tester.view.physicalSize = const Size(390, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final state = AppState(DemoCore());
        final summary = (await tester.runAsync(_demoSummary))!;
        await tester.pumpWidget(MediaQuery(
          data: const MediaQueryData(size: Size(390, 900), textScaler: TextScaler.linear(1.6), disableAnimations: true),
          child: _app(state, ServerInsights(summary: summary, stale: false), brightness: brightness),
        ));
        await tester.pumpAndSettle();
        expect(find.text('Temperaturas não reportadas'), findsOneWidget);
        expect(find.text('Núcleos'.toUpperCase()), findsOneWidget);

        await tester.ensureVisible(find.text('Sites'));
        await tester.tap(find.text('Sites'));
        await tester.pumpAndSettle();
        expect(find.text('Visitas não reportadas'), findsOneWidget);
        // Search and filter.
        await tester.enterText(find.byType(TextField), 'site-9');
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Nenhum site corresponde'), findsOneWidget);

        await tester.ensureVisible(find.text('Processos'));
        await tester.tap(find.text('Processos'));
        await tester.pumpAndSettle();
        expect(find.text('Contentores não reportados'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'nginx');
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.descendant(of: find.byType(GlassCard), matching: find.text('nginx')), findsOneWidget);
        expect(find.text('cloudflared'), findsNothing);

        await tester.ensureVisible(find.text('Sistema'));
        await tester.tap(find.text('Sistema'));
        await tester.pumpAndSettle();
        expect(find.text('Atualizações do servidor não reportadas'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('glass controls meet the 48 dp target, expose button semantics and react to taps', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      theme: vigilTheme(),
      home: Scaffold(body: Center(child: GlassIconButton(icon: Icons.refresh_rounded, tooltip: 'Atualizar', onTap: () => taps++))),
    ));
    final size = tester.getSize(find.byType(GlassIconButton));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(find.bySemanticsLabel('Atualizar'), findsWidgets);
    await tester.tap(find.byType(GlassIconButton));
    await tester.pumpAndSettle();
    expect(taps, 1);
    handle.dispose();
  });

  testWidgets('reduced motion: SpringIn shows its child at once', (tester) async {
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: MaterialApp(theme: vigilTheme(), home: const Scaffold(body: SpringIn(child: Text('pronto')))),
    ));
    final opacity = tester.widget<Opacity>(find.ancestor(of: find.text('pronto'), matching: find.byType(Opacity)).first);
    expect(opacity.opacity, 1);
  });

  test('light and dark tones both keep text readable on their surfaces (WCAG AA 4.5:1)', () {
    double lum(Color c) => c.computeLuminance();
    double ratio(Color a, Color b) {
      final l1 = lum(a), l2 = lum(b);
      return (l1 > l2 ? l1 + .05 : l2 + .05) / (l1 > l2 ? l2 + .05 : l1 + .05);
    }

    for (final t in [VigilTone.light, VigilTone.dark]) {
      // Glass sits on the backdrop: compose the translucent fill over the backdrop's bottom colour.
      final surface = Color.alphaBlend(t.glass, t.bgBottom);
      for (final fg in [t.text, t.textSoft, t.muted, t.accent, t.ok, t.warn, t.crit]) {
        expect(ratio(fg, surface), greaterThanOrEqualTo(4.5), reason: '${t.isDark ? 'dark' : 'light'} $fg on $surface');
      }
    }
  });
}
