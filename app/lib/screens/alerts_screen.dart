// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:139832bab8d005a1 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/models.dart';
import '../ui/glass.dart';
import 'server_screen.dart';

/// Alerts of every server: filter by severity, search, tap one for its details. Pull down to ask Keel again.
class AlertsTab extends StatefulWidget {
  const AlertsTab({super.key});

  @override
  State<AlertsTab> createState() => _AlertsTabState();
}

enum _Level { all, danger, warning, info }

class _AlertsTabState extends State<AlertsTab> {
  final Map<String, List<Alert>> _alerts = {};
  final Set<String> _failed = {};
  bool _loading = true;
  _Level _level = _Level.all;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final state = AppScope.read(context);
    setState(() => _loading = true);
    await Future.wait([
      for (final s in state.servers)
        state.core.alerts(s).then((a) {
          _alerts[s.id] = a;
          _failed.remove(s.id);
        }).catchError((Object _) {
          _alerts.remove(s.id);
          _failed.add(s.id);
        }),
    ]);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _refresh() async {
    await AppScope.read(context).refresh();
    await _load();
  }

  static _Level _levelOf(Alert a) => switch (a.level) {
        'danger' => _Level.danger,
        'warning' => _Level.warning,
        _ => _Level.info,
      };

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final state = AppScope.of(context);
    final entries = <(PairedServer, Alert)>[
      for (final s in state.visibleServers) for (final a in _alerts[s.id] ?? const <Alert>[]) (s, a),
    ];
    int count(_Level l) => entries.where((e) => _levelOf(e.$2) == l).length;
    final shown = [
      for (final e in entries)
        if ((_level == _Level.all || _levelOf(e.$2) == _level) &&
            ('${e.$2.title} ${e.$2.detail} ${e.$1.name}').toLowerCase().contains(_query))
          e,
    ];
    // Critical first, then warnings, then information.
    shown.sort((a, b) => _rank(b.$2).compareTo(_rank(a.$2)));
    final active = count(_Level.danger) + count(_Level.warning);
    final unreachable = state.servers.where((server) => !state.canView(server) || _failed.contains(server.id)).length;
    final pad = VigilWidth.of(context) == VigilWidth.phone ? 18.0 : 28.0;
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: t.accent,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(pad, 14, pad, 120),
          children: [
            Row(children: [
              Expanded(child: Semantics(header: true, child: Text('Alertas', style: VigilType.largeTitle.copyWith(color: t.text)))),
              if (!_loading) Text('Ativos · $active', style: VigilType.callout.copyWith(color: t.muted, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 14),
            if (entries.length > 3 || _query.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassSurface(
                  radius: 26,
                  shadow: false,
                  child: SizedBox(
                    height: 52,
                    child: Row(children: [
                      const SizedBox(width: 18),
                      Icon(Icons.search_rounded, size: 20, color: t.muted),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                          style: VigilType.body.copyWith(color: t.text),
                          cursorColor: t.accent,
                          decoration: InputDecoration(isCollapsed: true, border: InputBorder.none, hintText: 'Procurar alertas', hintStyle: VigilType.body.copyWith(color: t.muted)),
                        ),
                      ),
                      const SizedBox(width: 16),
                    ]),
                  ),
                ),
              ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                GlassChip(label: 'Todos', count: entries.length, selected: _level == _Level.all, onTap: () => setState(() => _level = _Level.all)),
                const SizedBox(width: 8),
                GlassChip(label: 'Críticos', count: count(_Level.danger), selected: _level == _Level.danger, onTap: () => setState(() => _level = _Level.danger)),
                const SizedBox(width: 8),
                GlassChip(label: 'Avisos', count: count(_Level.warning), selected: _level == _Level.warning, onTap: () => setState(() => _level = _Level.warning)),
                const SizedBox(width: 8),
                GlassChip(label: 'Informação', count: count(_Level.info), selected: _level == _Level.info, onTap: () => setState(() => _level = _Level.info)),
              ]),
            ),
            const SizedBox(height: 14),
            if (_loading && entries.isEmpty)
              Padding(padding: const EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator(color: t.accent)))
            else if (entries.isEmpty && unreachable == 0)
              const EmptyNote(icon: Icons.check_circle_outline_rounded, title: 'Sem alertas ativos', text: 'Quando um servidor precisar de si, aparece aqui e no topo da Frota.')
            else if (shown.isEmpty && entries.isNotEmpty)
              const EmptyNote(icon: Icons.search_off_rounded, title: 'Nenhum alerta corresponde', text: 'Mude a pesquisa ou o filtro.')
            else
              LayoutBuilder(builder: (context, box) {
                final cols = box.maxWidth >= 900 ? 2 : 1;
                final w = (box.maxWidth - 12 * (cols - 1)) / cols;
                return Wrap(spacing: 12, runSpacing: 12, children: [
                  for (var i = 0; i < shown.length; i++) SizedBox(width: w, child: SpringIn(index: i, child: _AlertCard(server: shown[i].$1, alert: shown[i].$2))),
                ]);
              }),
            if (unreachable > 0) ...[
              const SizedBox(height: 12),
              Text(
                'Os alertas de $unreachable ${unreachable == 1 ? 'servidor estão' : 'servidores estão'} ocultos até a ligação privada ser confirmada.',
                style: VigilType.callout.copyWith(color: t.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static int _rank(Alert a) => switch (a.level) { 'danger' => 2, 'warning' => 1, _ => 0 };
}

String levelLabel(Alert a) => switch (a.level) { 'danger' => 'Crítico', 'warning' => 'Aviso', _ => 'Informação' };

/// Opens the alert's details: what Keel said, the server's numbers now, and a way to the server.
Future<void> showAlertDetails(BuildContext context, PairedServer server, Alert alert) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black54,
    builder: (_) => _AlertSheet(server: server, alert: alert),
  );
}

class _AlertSheet extends StatelessWidget {
  const _AlertSheet({required this.server, required this.alert});
  final PairedServer server;
  final Alert alert;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final state = AppScope.of(context);
    final sum = state.summaries[server.id];
    final health = alert.health;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: GlassSurface(
            radius: 32,
            strong: true,
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 22),
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: t.muted.withValues(alpha: .5), borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 16),
                Row(children: [
                  StatusBadge(health: health, label: levelLabel(alert)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(server.name, overflow: TextOverflow.ellipsis, style: VigilType.callout.copyWith(color: t.muted))),
                ]),
                const SizedBox(height: 14),
                Semantics(header: true, child: Text(alert.title, style: VigilType.title.copyWith(color: t.text))),
                if (alert.detail.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(alert.detail, style: VigilType.body.copyWith(color: t.textSoft)),
                ],
                const SizedBox(height: 16),
                GlassOverline('${server.name} agora'),
                if (sum == null)
                  const EmptyNote(icon: Icons.cloud_off_outlined, title: 'Sem dados do servidor', text: 'Não há contacto com este servidor neste momento.')
                else
                  GlassCard(
                    child: Column(children: [
                      _Num('CPU', sum.cpu, t),
                      const SizedBox(height: 10),
                      _Num('Memória', sum.memory.percent, t),
                      const SizedBox(height: 10),
                      _Num('Disco', sum.diskPercent, t),
                    ]),
                  ),
                const SizedBox(height: 6),
                Text('Identificador do alerta: ${alert.id.isEmpty ? 'não reportado' : alert.id}. O Keel só envia o título e o detalhe; o histórico de alertas anteriores não é usado pelo Vigil.',
                    style: VigilType.caption.copyWith(color: t.muted)),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: GlassButton(label: 'Fechar', onTap: () => Navigator.of(context).pop())),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlassButton(
                      label: 'Ver servidor',
                      icon: Icons.arrow_forward_rounded,
                      primary: true,
                      onTap: () {
                        final nav = Navigator.of(context);
                        nav.pop();
                        nav.push(MaterialPageRoute<void>(builder: (_) => ServerScreen(server: server)));
                      },
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Num extends StatelessWidget {
  const _Num(this.label, this.v, this.t);
  final String label;
  final double v;
  final VigilTone t;

  @override
  Widget build(BuildContext context) => Row(children: [
        SizedBox(width: 72, child: Text(label, style: VigilType.callout.copyWith(color: t.muted))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Stack(children: [
              Container(height: 8, color: t.track),
              FractionallySizedBox(widthFactor: (v / 100).clamp(0, 1), child: Container(height: 8, color: v >= 85 ? t.warn : t.accent)),
            ]),
          ),
        ),
        SizedBox(width: 52, child: Text('${v.round()} %', textAlign: TextAlign.end, style: VigilType.callout.copyWith(color: t.text, fontWeight: FontWeight.w800))),
      ]);
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.server, required this.alert});
  final PairedServer server;
  final Alert alert;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final critical = alert.level == 'danger';
    final warning = alert.level == 'warning';
    return GlassCard(
      onTap: () => showAlertDetails(context, server, alert),
      tint: critical || warning ? t.health(alert.health) : null,
      label: '${levelLabel(alert)} em ${server.name}: ${alert.title}. ${alert.detail}. Toque para ver detalhes.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          StatusBadge(health: alert.health, label: levelLabel(alert)),
          const SizedBox(width: 10),
          Expanded(child: Text(server.name, overflow: TextOverflow.ellipsis, style: VigilType.caption.copyWith(color: t.muted))),
          Icon(Icons.chevron_right_rounded, color: t.muted),
        ]),
        const SizedBox(height: 10),
        Text(alert.title, style: VigilType.headline.copyWith(color: t.text, fontWeight: FontWeight.w800)),
        if (alert.detail.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(alert.detail, style: VigilType.callout.copyWith(color: t.textSoft)),
        ],
      ]),
    );
  }
}
