// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:66ff96f933b4ca25 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/models.dart';
import '../theme.dart';

class ServerProcesses extends StatelessWidget {
  const ServerProcesses(this.processes, {super.key});
  final List<ProcessSummary> processes;

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      leading: const Icon(Icons.memory_rounded),
      title: const Text('Processos em execução'),
      subtitle: Text('${processes.length} processos com maior uso de recursos'),
      children: [
        for (final process in processes)
          ListTile(
            dense: true,
            title: Text(process.name, overflow: TextOverflow.ellipsis),
            subtitle: Text('PID ${process.pid} · ${(process.memory / 1048576).toStringAsFixed(1)} MB'),
            trailing: Text('${process.cpu.toStringAsFixed(1)}% CPU'),
          ),
      ],
    ),
  );
}

/// Shared telemetry and diagnostics for the phone and the desktop drawer.
class ServerInsights extends StatefulWidget {
  const ServerInsights({super.key, required this.summary, required this.stale});

  final Summary summary;
  final bool stale;

  @override
  State<ServerInsights> createState() => _ServerInsightsState();
}

class _ServerInsightsState extends State<ServerInsights> {
  String _copyLabel = 'Copiar resumo';
  bool _showAllSites = false;
  MetricPoint? _selected;

  static const _series = [
    (label: 'CPU', colour: VigilColors.gold),
    (label: 'Memória', colour: Color(0xFFA8B9EF)),
    (label: 'Disco', colour: VigilColors.ok),
  ];

  Future<void> _copy() async {
    final s = widget.summary;
    final report = [
      s.name,
      if (widget.stale) 'Últimos dados disponíveis · servidor sem contacto',
      if (s.os.isNotEmpty) s.os,
      if (s.version.isNotEmpty) 'Keel ${s.version}',
      'CPU ${s.cpu.round()}% · Memória ${s.memory.percent.round()}% · Disco ${s.diskPercent.round()}%',
      'Rede · Receção ${_rate(s.rx)} · Envio ${_rate(s.tx)}',
      '${s.sitesPublished}/${s.sitesTotal} sites publicados · ${s.alerts} alertas',
    ].join('\n');
    try {
      await Clipboard.setData(ClipboardData(text: report));
      if (mounted) setState(() => _copyLabel = 'Resumo copiado');
    } on PlatformException {
      if (mounted) {
        setState(() => _copyLabel = 'Falha ao copiar · tentar de novo');
      }
    }
  }

  static String _rate(double value) =>
      value >= 1e6
          ? '${(value / 1e6).toStringAsFixed(1)} MB/s'
          : '${(value / 1000).round()} kB/s';

  void _select(List<MetricPoint> history, double x, double width) {
    if (width <= 0) return;
    final start = history.first.at.millisecondsSinceEpoch;
    final end = history.last.at.millisecondsSinceEpoch;
    final target = start + (end - start) * (x / width).clamp(0, 1);
    final point = history.reduce(
      (a, b) =>
          (a.at.millisecondsSinceEpoch - target).abs() <=
                  (b.at.millisecondsSinceEpoch - target).abs()
              ? a
              : b,
    );
    if (_selected != point) setState(() => _selected = point);
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.summary;
    final history = summary.history;
    final point =
        history.isEmpty
            ? null
            : (history.contains(_selected) ? _selected : history.last);
    String time(DateTime value) =>
        TimeOfDay.fromDateTime(value).format(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: VigilColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: VigilColors.line2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Desempenho',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (widget.stale) const Muted('Últimos dados disponíveis'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                Chip(label: Text('CPU ${summary.cpu.toStringAsFixed(1)}%')),
                Chip(label: Text('RAM ${summary.memory.percent.toStringAsFixed(1)}%')),
                Chip(label: Text('Disco ${summary.diskPercent.toStringAsFixed(1)}%')),
                Chip(label: Text('Ligado há ${summary.uptime.inDays} d ${summary.uptime.inHours % 24} h')),
              ]),
              const SizedBox(height: 8),
              Muted(
                'Receção ${_rate(summary.rx)} · Envio ${_rate(summary.tx)}',
                size: 12,
              ),
              if (summary.load.isNotEmpty)
                Muted('Carga média · ${summary.load.map((value) => value.toStringAsFixed(2)).join(' / ')}', size: 12),
              if (history.length > 1) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    for (final series in _series)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.circle, size: 7, color: series.colour),
                        const SizedBox(width: 5),
                        Text(series.label, style: TextStyle(color: series.colour, fontSize: 12)),
                      ]),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const SizedBox(
                      height: 96,
                      width: 35,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Muted('100%', size: 10),
                          Muted('50%', size: 10),
                          Muted('0%', size: 10),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Semantics(
                        label:
                            'Histórico de CPU, memória e disco de ${time(history.first.at)} a ${time(history.last.at)}',
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            void select(double x) =>
                                _select(history, x, constraints.maxWidth);
                            return MouseRegion(
                              onHover:
                                  (event) => select(event.localPosition.dx),
                              onExit: (_) => setState(() => _selected = null),
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTapDown:
                                    (event) => select(event.localPosition.dx),
                                child: CustomPaint(
                                  size: const Size.fromHeight(78),
                                  painter: _TelemetryLines(history, point!),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 35),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Muted(time(history.first.at), size: 11),
                      Muted(time(history.last.at), size: 11),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Muted(
                  '${time(point!.at)} · CPU ${point.cpu.round()}% · Memória ${point.memory.round()}% · Disco ${point.disk.round()}%',
                  size: 12,
                ),
              ] else ...[
                const SizedBox(height: 10),
                const Muted(
                  'Histórico ainda indisponível neste servidor.',
                  size: 12,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '${summary.sitesPublished} de ${summary.sitesTotal} sites publicados',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        if (summary.sites.isNotEmpty) const SizedBox(height: 4),
        for (final site in summary.sites.take(
          _showAllSites ? summary.sites.length : 5,
        ))
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              site.published ? Icons.public_rounded : Icons.language_outlined,
              size: 18,
              color: site.published ? VigilColors.ok : VigilColors.muted,
            ),
            title: Text(
              site.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Muted(
              switch (site.restartStatus) {
                'queued' => 'Reinício em fila',
                'running' => 'A reiniciar',
                'success' => 'Reinício concluído',
                'failed' => 'Reinício falhou',
                _ => site.published ? 'Publicado' : 'Por publicar',
              },
              size: 11,
            ),
            subtitle: site.deployedAt == null ? null : Muted(
              'Último deploy · ${MaterialLocalizations.of(context).formatShortDate(DateTime.fromMillisecondsSinceEpoch((site.deployedAt! * 1000).round()))}',
              size: 11,
            ),
          ),
        if (summary.sites.length > 5)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => setState(() => _showAllSites = !_showAllSites),
              child: Text(
                _showAllSites
                    ? 'Mostrar menos'
                    : 'Ver os ${summary.sites.length} sites da lista',
              ),
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: _copy,
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: Text(_copyLabel),
          ),
        ),
      ],
    );
  }
}

class _TelemetryLines extends CustomPainter {
  const _TelemetryLines(this.history, this.focus);
  final List<MetricPoint> history;
  final MetricPoint focus;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = VigilColors.line2;
    for (final y in [0.0, size.height / 2, size.height]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final start = history.first.at.millisecondsSinceEpoch;
    final span = (history.last.at.millisecondsSinceEpoch - start).clamp(
      1,
      double.infinity,
    );
    final cursor =
        (size.width - 1) * (focus.at.millisecondsSinceEpoch - start) / span;
    canvas.drawLine(
      Offset(cursor, 0),
      Offset(cursor, size.height),
      Paint()..color = VigilColors.muted,
    );
    for (
      var series = 0;
      series < _ServerInsightsState._series.length;
      series++
    ) {
      final path = Path();
      for (var i = 0; i < history.length; i++) {
        final point = history[i];
        final value = switch (series) {
          0 => point.cpu,
          1 => point.memory,
          _ => point.disk,
        };
        final x = size.width * (point.at.millisecondsSinceEpoch - start) / span;
        final y = size.height * (1 - value.clamp(0, 100) / 100);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = _ServerInsightsState._series[series].colour
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_TelemetryLines oldDelegate) =>
      oldDelegate.history != history || focus != oldDelegate.focus;
}
