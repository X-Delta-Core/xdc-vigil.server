// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:139832bab8d005a1 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/models.dart';
import '../theme.dart';
import '../widgets/rings.dart';
import 'server_screen.dart';

/// Alerts of every server (canvas Mobile-Alerts): critical cards in coral, warnings in amber, the rest in a
/// list. Pull down to ask Keel again.
class AlertsTab extends StatefulWidget {
  const AlertsTab({super.key});

  @override
  State<AlertsTab> createState() => _AlertsTabState();
}

class _AlertsTabState extends State<AlertsTab> {
  final Map<String, List<Alert>> _alerts = {};
  final Set<String> _failed = {};
  bool _loading = true;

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

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final entries = <(PairedServer, Alert)>[
      for (final s in state.visibleServers) for (final a in _alerts[s.id] ?? const <Alert>[]) (s, a),
    ];
    final critical = entries.where((e) => e.$2.level == 'danger').toList();
    final warning = entries.where((e) => e.$2.level == 'warning').toList();
    final info = entries.where((e) => e.$2.level != 'danger' && e.$2.level != 'warning').toList();
    final unreachable = state.servers.where((server) => !state.canView(server) || _failed.contains(server.id)).length;
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: VigilColors.gold,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
          children: [
            Row(children: [
              const Expanded(child: Text('Alertas', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1))),
              if (!_loading)
                Text('Ativos · ${critical.length + warning.length}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: VigilColors.muted)),
            ]),
            const SizedBox(height: 16),
            if (_loading && entries.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator(color: VigilColors.gold)),
              )
            else if (entries.isEmpty && unreachable == 0)
              const _Empty()
            else ...[
              for (final (s, a) in critical) ...[_AlertCard(server: s, alert: a, critical: true), const SizedBox(height: 12)],
              for (final (s, a) in warning) ...[_AlertCard(server: s, alert: a, critical: false), const SizedBox(height: 12)],
              if (info.isNotEmpty) ...[
                const SizedBox(height: 6),
                const Text('INFORMAÇÃO', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2.2, color: VigilColors.muted)),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(color: VigilColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: VigilColors.line)),
                  child: Column(children: [
                    for (final (s, a) in info)
                      ListTile(
                        minVerticalPadding: 12,
                        leading: const StatusDot(Health.ok),
                        title: Text(a.title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                        subtitle: Text('${s.name}${a.detail.isEmpty ? '' : ' · ${a.detail}'}', style: const TextStyle(fontSize: 12, color: VigilColors.muted)),
                      ),
                  ]),
                ),
              ],
              if (unreachable > 0) ...[
                const SizedBox(height: 12),
                Text(
                  'Os alertas de $unreachable ${unreachable == 1 ? 'servidor estão' : 'servidores estão'} ocultos até a ligação privada ser confirmada.',
                  style: const TextStyle(fontSize: 12.5, color: VigilColors.muted, height: 1.45),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: VigilColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: VigilColors.line)),
        child: const Column(children: [
          Icon(Icons.check_circle_outline_rounded, size: 40, color: VigilColors.ok),
          SizedBox(height: 12),
          Text('Sem alertas ativos', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          SizedBox(height: 4),
          Text('Quando um servidor precisar de si, aparece aqui e no topo da Frota.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: VigilColors.muted)),
        ]),
      );
}

/// Critical: coral tint and border; warning: amber border (canvas).
class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.server, required this.alert, required this.critical});
  final PairedServer server;
  final Alert alert;
  final bool critical;

  @override
  Widget build(BuildContext context) {
    final c = critical ? VigilColors.critical : VigilColors.warn;
    return Semantics(
      container: true,
      label: '${critical ? 'Crítico' : 'Aviso'} em ${server.name}',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: critical ? const Color(0x0FF4AFA3) : VigilColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.withValues(alpha: critical ? 0.35 : 0.3)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            StatusDot(critical ? Health.critical : Health.warn, size: 9),
            const SizedBox(width: 8),
            Text(critical ? 'CRÍTICO' : 'AVISO', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.8, color: c)),
            const SizedBox(width: 8),
            Expanded(child: Text(server.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: VigilColors.muted))),
          ]),
          const SizedBox(height: 10),
          Text(alert.title, style: TextStyle(fontSize: critical ? 16.5 : 15.5, fontWeight: FontWeight.w800)),
          if (alert.detail.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(alert.detail, style: const TextStyle(fontSize: 13, color: Color(0xFFC6CCC8), height: 1.45)),
          ],
          const SizedBox(height: 12),
          SizedBox(
            height: 44,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ServerScreen(server: server))),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
              ),
              child: const Text('Ver servidor'),
            ),
          ),
        ]),
      ),
    );
  }
}
