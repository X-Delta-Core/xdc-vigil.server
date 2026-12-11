// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:b4dbc7cc6d4d0bc1 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/models.dart';
import 'glass.dart';

/// One metric of the history chart.
enum HistoryMetric {
  cpu('CPU'),
  memory('Memória'),
  disk('Disco');

  const HistoryMetric(this.label);
  final String label;

  double of(MetricPoint p) => switch (this) {
        HistoryMetric.cpu => p.cpu,
        HistoryMetric.memory => p.memory,
        HistoryMetric.disk => p.disk,
      };

  Color colour(VigilTone t) => switch (this) {
        HistoryMetric.cpu => t.accent,
        HistoryMetric.memory => t.info,
        HistoryMetric.disk => t.ok,
      };
}

/// Direction of a metric over the shown window, in words ("a subir", "estável", "a descer").
enum Trend {
  up('a subir', Icons.trending_up_rounded),
  flat('estável', Icons.trending_flat_rounded),
  down('a descer', Icons.trending_down_rounded);

  const Trend(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Average of the second half minus average of the first half; under 3 points counts as stable.
Trend trendOf(List<double> values) {
  if (values.length < 4) return Trend.flat;
  final mid = values.length ~/ 2;
  double avg(Iterable<double> v) => v.reduce((a, b) => a + b) / v.length;
  final delta = avg(values.skip(mid)) - avg(values.take(mid));
  return delta > 3 ? Trend.up : (delta < -3 ? Trend.down : Trend.flat);
}

/// Ranges offered by the chart. Keel sends the last hour of samples, so only ranges that fit in the data are
/// offered (nothing is extrapolated).
List<({String label, Duration span})> availableRanges(List<MetricPoint> history) {
  if (history.length < 2) return const [];
  final data = history.last.at.difference(history.first.at);
  const all = [
    (label: '15 min', span: Duration(minutes: 15)),
    (label: '30 min', span: Duration(minutes: 30)),
    (label: '1 h', span: Duration(hours: 1)),
  ];
  final out = [for (final r in all) if (data >= r.span * .8 || r == all.first) r];
  return out.isEmpty ? [all.first] : out;
}

/// Sentence about a server in plain words, from real numbers only ("Saudável: CPU 23 %, memória 41 %…").
String healthSentence(Summary s) {
  final issues = <String>[];
  if (s.alertsDanger > 0) issues.add(s.alertsDanger == 1 ? '1 alerta crítico' : '${s.alertsDanger} alertas críticos');
  if (s.cpu >= 85) issues.add('CPU a ${s.cpu.round()} %');
  if (s.memory.percent >= 85) issues.add('memória a ${s.memory.percent.round()} %');
  if (s.disk.percent >= 85) issues.add('disco a ${s.disk.percent.round()} %');
  if (s.alertsWarning > 0) issues.add(s.alertsWarning == 1 ? '1 aviso' : '${s.alertsWarning} avisos');
  if (issues.isEmpty) {
    final t = trendOf([for (final p in s.history) p.cpu]);
    final trend = s.history.length >= 4 ? ' CPU ${t.label}.' : '';
    return 'Tudo em ordem: CPU ${s.cpu.round()} %, memória ${s.memory.percent.round()} %, disco ${s.disk.percent.round()} %.$trend';
  }
  return 'Precisa de atenção: ${issues.join(', ')}.';
}

/// Line/area chart of the history with range chips, metric toggles, a scrub cursor (touch, mouse, arrow keys)
/// and min/avg/max per metric. Empty state when Keel sent no history.
class HistoryChart extends StatefulWidget {
  const HistoryChart({super.key, required this.history, this.height = 150});
  final List<MetricPoint> history;
  final double height;

  @override
  State<HistoryChart> createState() => _HistoryChartState();
}

class _HistoryChartState extends State<HistoryChart> {
  int _range = -1;
  final Set<HistoryMetric> _on = {HistoryMetric.cpu, HistoryMetric.memory};
  double? _cursor; // 0..1 across the plot

  List<MetricPoint> _windowed(List<({String label, Duration span})> ranges) {
    final h = widget.history;
    if (h.isEmpty) return h;
    final r = ranges[(_range < 0 ? ranges.length - 1 : _range).clamp(0, ranges.length - 1)];
    final from = h.last.at.subtract(r.span);
    final w = h.where((p) => !p.at.isBefore(from)).toList();
    return w.length >= 2 ? w : h;
  }

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final ranges = availableRanges(widget.history);
    if (ranges.isEmpty) {
      return const EmptyNote(
        icon: Icons.show_chart_rounded,
        title: 'Histórico indisponível',
        text: 'O Keel deste servidor ainda não enviou amostras. O gráfico aparece assim que houver pelo menos duas.',
      );
    }
    final data = _windowed(ranges);
    final first = data.first.at, last = data.last.at;
    final span = (last.millisecondsSinceEpoch - first.millisecondsSinceEpoch).clamp(1, 1 << 40);
    final idx = _cursor == null
        ? data.length - 1
        : data.indexWhere((p) => (p.at.millisecondsSinceEpoch - first.millisecondsSinceEpoch) / span >= _cursor!).clamp(0, data.length - 1);
    final focus = data[idx];
    String time(DateTime v) => TimeOfDay.fromDateTime(v).format(context);
    final active = HistoryMetric.values.where(_on.contains).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
        for (var i = 0; i < ranges.length; i++)
          GlassChip(label: ranges[i].label, selected: (_range < 0 ? ranges.length - 1 : _range) == i, onTap: () => setState(() => _range = i)),
        const SizedBox(width: 4),
        for (final m in HistoryMetric.values)
          GlassChip(
            label: m.label,
            icon: _on.contains(m) ? Icons.check_rounded : null,
            selected: _on.contains(m),
            onTap: () => setState(() {
              if (_on.contains(m) && _on.length > 1) {
                _on.remove(m);
              } else {
                _on.add(m);
              }
            }),
          ),
      ]),
      const SizedBox(height: 10),
      Semantics(
        label: 'Histórico de ${active.map((m) => m.label).join(', ')} de ${time(first)} a ${time(last)}. '
            'Às ${time(focus.at)}: ${active.map((m) => '${m.label} ${m.of(focus).round()} %').join(', ')}.',
        child: SizedBox(
          height: widget.height,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(30),
              child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final l in const ['100%', '50%', '0%']) Text(l, maxLines: 1, softWrap: false, style: VigilType.caption.copyWith(fontSize: 10.5, color: t.muted)),
              ]),
            ),
            Expanded(
              child: LayoutBuilder(builder: (context, box) {
                void scrub(double x) => setState(() => _cursor = (x / box.maxWidth).clamp(0, 1));
                return Focus(
                  onKeyEvent: (node, event) {
                    if (event is! KeyUpEvent) {
                      final step = 1 / (data.length - 1).clamp(1, 1000);
                      final now = _cursor ?? 1;
                      if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
                        setState(() => _cursor = (now - step).clamp(0, 1));
                        return KeyEventResult.handled;
                      }
                      if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
                        setState(() => _cursor = (now + step).clamp(0, 1));
                        return KeyEventResult.handled;
                      }
                    }
                    return KeyEventResult.ignored;
                  },
                  child: MouseRegion(
                    onHover: (e) => scrub(e.localPosition.dx),
                    onExit: (_) => setState(() => _cursor = null),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (d) => scrub(d.localPosition.dx),
                      onHorizontalDragUpdate: (d) => scrub(d.localPosition.dx),
                      onHorizontalDragEnd: (_) => setState(() => _cursor = null),
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: _ChartPainter(data: data, metrics: active, tone: t, cursor: _cursor == null ? null : (focus.at.millisecondsSinceEpoch - first.millisecondsSinceEpoch) / span),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ]),
        ),
      ),
      Padding(
        padding: EdgeInsets.only(left: MediaQuery.textScalerOf(context).scale(30), top: 4),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(time(first), style: VigilType.caption.copyWith(color: t.muted)),
          Text(time(last), style: VigilType.caption.copyWith(color: t.muted)),
        ]),
      ),
      const SizedBox(height: 10),
      Row(children: [
        for (final m in active)
          Expanded(
            child: _Stat(
              label: m.label,
              colour: m.colour(t),
              now: m.of(focus),
              values: [for (final p in data) m.of(p)],
            ),
          ),
      ]),
      const SizedBox(height: 4),
      Text('${_cursor == null ? 'Última amostra' : 'Amostra'} às ${time(focus.at)}. O Keel envia a última hora; nada é extrapolado.',
          style: VigilType.caption.copyWith(color: t.muted)),
    ]);
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.colour, required this.now, required this.values});
  final String label;
  final Color colour;
  final double now;
  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final min = values.reduce((a, b) => a < b ? a : b), max = values.reduce((a, b) => a > b ? a : b);
    final avg = values.reduce((a, b) => a + b) / values.length;
    final trend = trendOf(values);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: colour, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Flexible(child: Text(label, style: VigilType.caption.copyWith(color: t.muted, fontWeight: FontWeight.w700))),
      ]),
      Text('${now.round()} %', style: VigilType.headline.copyWith(color: t.text)),
      Row(children: [
        Icon(trend.icon, size: 14, color: t.muted),
        const SizedBox(width: 3),
        Flexible(child: Text(trend.label, style: VigilType.caption.copyWith(color: t.muted))),
      ]),
      Text('mín ${min.round()} · méd ${avg.round()} · máx ${max.round()}', style: VigilType.caption.copyWith(fontSize: 10.5, color: t.muted)),
    ]);
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({required this.data, required this.metrics, required this.tone, required this.cursor});
  final List<MetricPoint> data;
  final List<HistoryMetric> metrics;
  final VigilTone tone;
  final double? cursor;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = tone.track
      ..strokeWidth = 1;
    for (final y in [0.0, size.height / 2, size.height]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final start = data.first.at.millisecondsSinceEpoch;
    final span = (data.last.at.millisecondsSinceEpoch - start).clamp(1, 1 << 40);
    Offset pt(MetricPoint p, HistoryMetric m) => Offset(
          size.width * (p.at.millisecondsSinceEpoch - start) / span,
          size.height * (1 - m.of(p).clamp(0, 100) / 100),
        );
    for (final m in metrics) {
      final line = Path()..moveTo(pt(data.first, m).dx, pt(data.first, m).dy);
      for (var i = 1; i < data.length; i++) {
        final a = pt(data[i - 1], m), b = pt(data[i], m);
        final mx = (a.dx + b.dx) / 2;
        line.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
      }
      final area = Path.from(line)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      final c = m.colour(tone);
      canvas.drawPath(
        area,
        Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c.withValues(alpha: .28), c.withValues(alpha: 0)]).createShader(Offset.zero & size),
      );
      canvas.drawPath(
        line,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    final x = cursor == null ? null : size.width * cursor!;
    if (x != null) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), Paint()..color = tone.muted..strokeWidth = 1);
      for (final m in metrics) {
        final p = data.reduce((a, b) => (a.at.millisecondsSinceEpoch - start - span * cursor!).abs() <= (b.at.millisecondsSinceEpoch - start - span * cursor!).abs() ? a : b);
        final o = pt(p, m);
        canvas.drawCircle(o, 4.5, Paint()..color = tone.isDark ? Colors.black : Colors.white);
        canvas.drawCircle(o, 3.2, Paint()..color = m.colour(tone));
      }
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) => old.data != data || old.metrics.length != metrics.length || old.cursor != cursor || old.tone != tone;
}

/// Tiny trend line for tiles.
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, required this.colour, this.height = 28});
  final List<double> values;
  final Color colour;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: values.length < 2 ? const SizedBox.shrink() : CustomPaint(size: Size.infinite, painter: _SparkPainter(values, colour)),
      );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.colour);
  final List<double> values;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final o = Offset(size.width * i / (values.length - 1), size.height * (1 - values[i].clamp(0, 100) / 100) * .9 + size.height * .05);
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(path, Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.values != values || old.colour != colour;
}

/// Horizontal usage bar with label and value; amber from 85 %.
class UsageBar extends StatelessWidget {
  const UsageBar({super.key, required this.label, required this.percent, this.detail, this.colour});
  final String label;
  final double percent;
  final String? detail;
  final Color? colour;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final c = percent >= 85 ? t.warn : (colour ?? t.accent);
    return Semantics(
      label: '$label ${percent.round()} %${detail == null ? '' : ', $detail'}',
      child: ExcludeSemantics(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(label, style: VigilType.callout.copyWith(color: t.textSoft, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
            Text('${percent.round()} %', style: VigilType.callout.copyWith(color: t.text, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: Stack(children: [
              Container(height: 8, color: t.track),
              FractionallySizedBox(widthFactor: (percent / 100).clamp(0, 1), child: Container(height: 8, color: c)),
            ]),
          ),
          if (detail != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(detail!, style: VigilType.caption.copyWith(color: t.muted))),
        ]),
      ),
    );
  }
}

String formatBytes(double b) {
  if (b >= 1e12) return '${(b / 1e12).toStringAsFixed(1)} TB';
  if (b >= 1e9) return '${(b / 1e9).toStringAsFixed(1)} GB';
  if (b >= 1e6) return '${(b / 1e6).toStringAsFixed(0)} MB';
  if (b >= 1e3) return '${(b / 1e3).toStringAsFixed(0)} kB';
  return '${b.round()} B';
}

String formatRate(double b) => '${formatBytes(b)}/s';

String formatUptime(Duration d) {
  if (d.inDays > 0) return '${d.inDays} d ${d.inHours % 24} h';
  if (d.inHours > 0) return '${d.inHours} h ${d.inMinutes % 60} min';
  return '${d.inMinutes} min';
}
