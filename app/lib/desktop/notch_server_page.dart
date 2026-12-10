// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:3e1033ba6c514c5e - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../core/keel_access.dart';
import '../core/models.dart';
import '../core/vigil_core.dart' show NetworkKind;
import '../theme.dart';
import '../widgets/device_image.dart';
import '../widgets/private_network.dart';
import '../widgets/rings.dart';
import '../widgets/server_insights.dart';
import 'notch_shell.dart' show reasonFor;
import 'notch_style.dart';

/// Server page inside the notch (canvas §1.6): back to the fleet, rings and picture, state, "Abrir Keel" and
/// the tunnel, then tabs. Only what the Keel device API reports today is shown (summary, alerts, tunnel).
class NotchServerPage extends StatefulWidget {
  const NotchServerPage({super.key, required this.server, required this.onBack});
  final PairedServer server;
  final VoidCallback onBack;

  @override
  State<NotchServerPage> createState() => _NotchServerPageState();
}

class _NotchServerPageState extends State<NotchServerPage> {
  int _tab = 0;
  List<Alert>? _alerts;
  bool _alertsFailed = false;
  TunnelStatus _tunnel = const TunnelStatus(TunnelPhase.closed);
  int _tunnelRevision = 0;
  Timer? _toastTimer;
  bool _busy = false;
  String? _toast;
  bool _toastError = false;
  bool _confirmRemove = false;

  PairedServer get s => widget.server;

  @override
  void initState() {
    super.initState();
    _loadAlerts();
    _refreshTunnel();
    // The tunnel opens and expires on the server's clock: keep its state (and "Abrir Keel") current.
    _tunnelWatch = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!_busy) _refreshTunnel();
    });
  }

  Timer? _tunnelWatch;

  @override
  void dispose() {
    _tunnelWatch?.cancel();
    _toastTimer?.cancel();
    super.dispose();
  }

  void _say(String text, {bool error = false}) {
    _toastTimer?.cancel();
    setState(() {
      _toast = text;
      _toastError = error;
    });
    _toastTimer = Timer(const Duration(seconds: 5), () => mounted ? setState(() => _toast = null) : null);
  }

  Future<void> _loadAlerts() async {
    try {
      final a = await AppScope.read(context).core.alerts(s);
      if (mounted) {
        setState(() {
          _alerts = a;
          _alertsFailed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _alertsFailed = true);
    }
  }

  Future<void> _refreshTunnel() async {
    final revision = ++_tunnelRevision;
    try {
      final t = await AppScope.read(context).core.tunnelStatus(s);
      if (mounted && revision == _tunnelRevision) setState(() => _tunnel = t);
    } catch (_) {
      // Informative only.
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) _say(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The dashboard of exactly this server, always through this server's tunnel (opened first if needed).
  Future<void> _openKeel() => _run(() async {
        final core = AppScope.read(context).core;
        _tunnelRevision++;
        final link = await keelLinkThroughTunnel(core, s, onTunnel: (t) {
          if (mounted) setState(() => _tunnel = t);
        });
        if (!mounted) return;
        if (!await launchUrl(link, mode: LaunchMode.externalApplication)) {
          throw Exception('Não foi possível abrir o navegador.');
        }
        if (mounted) {
          _say('Keel de ${s.name} a abrir no navegador pelo túnel.');
        }
      });

  /// After POST /v1/tunnel Keel answers `starting`; poll every 2 s for up to 90 s (contract section 6).
  Future<void> _toggleTunnel() => _run(() async {
        final core = AppScope.read(context).core;
        _tunnelRevision++;
        if (_tunnel.phase != TunnelPhase.closed) {
          await core.closeTunnel(s);
          if (mounted) {
            setState(() => _tunnel = const TunnelStatus(TunnelPhase.closed));
            _say('Túnel fechado.');
          }
          return;
        }
        final t = await core.startTunnel(s, keelTunnelMinutes);
        await waitForKeelTunnel(core, s, t, onTunnel: (status) {
          if (mounted) setState(() => _tunnel = status);
        });
        if (mounted) _say('Túnel de ${s.name} aberto.');
      });

  Future<void> _remove() => _run(() async {
        final state = AppScope.read(context);
        await state.core.unpair(s);
        await state.remove(s);
        widget.onBack();
      });

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final sum = state.summaries[s.id];
    if (!state.canView(s)) {
      return SizedBox(height: NotchSizes.serverPageHeight - NotchSizes.notchHeight, child: Padding(
        padding: const EdgeInsets.all(24),
        child: ListView(children: [
          Align(alignment: Alignment.centerLeft, child: TextButton.icon(
            onPressed: widget.onBack, icon: const Icon(Icons.arrow_back), label: const Text('Frota'),
          )),
          const SizedBox(height: 22),
          PrivateNetworkNotice(state.core.networkKind(s.url)),
          TextButton(onPressed: state.refreshing ? null : state.refresh, child: const Text('Voltar a verificar')),
        ]),
      ));
    }
    final health = state.healthOf(s);
    final (pillText, pillColour) = switch (health) {
      Health.ok => ('Operacional', VigilColors.ok),
      Health.warn => ('Aviso · ${reasonFor(state, s)}', VigilColors.warn),
      Health.critical => ('Crítico · ${reasonFor(state, s)}', VigilColors.critical),
      Health.unknown => (state.offPrivateNetwork(s) ? 'Fora da rede privada' : 'Sem contacto', VigilColors.muted),
    };
    return SizedBox(
      height: NotchSizes.serverPageHeight - NotchSizes.notchHeight,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(30, 16, 30, 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: widget.onBack,
              style: TextButton.styleFrom(foregroundColor: NotchColors.soft, padding: const EdgeInsets.symmetric(vertical: 2)),
              icon: const Icon(Icons.chevron_left_rounded, size: 18),
              label: const Text('Frota', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 6),
          Row(children: [
            ServerRings(kind: s.kind, cpu: sum?.cpu, memory: sum?.memory.percent, disk: sum?.diskPercent, size: 132),
            const SizedBox(width: 20),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(s.name, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
                  Container(
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: pillColour.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                    child: Text(pillText, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: pillColour)),
                  ),
                ]),
                const SizedBox(height: 5),
                Text([hardwareLine(s.hardware), if (sum != null && sum.os.isNotEmpty) sum.os].join(' · '),
                    style: const TextStyle(fontSize: 13, color: NotchColors.soft)),
                const SizedBox(height: 5),
                Text(
                  [
                    if (sum != null && sum.version.isNotEmpty) 'Keel ${sum.version}',
                    Uri.parse(s.url).host,
                    if (sum != null && sum.uptime.inMinutes > 0) 'ligado há ${_ago(sum.uptime)}',
                    s.isAdmin ? 'Administrador' : 'Operador',
                  ].join(' · '),
                  style: const TextStyle(fontSize: 12, color: VigilColors.muted),
                ),
              ]),
            ),
            SizedBox(
              width: 270,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: _busy || (!s.isAdmin && _tunnel.phase != TunnelPhase.open) ? null : _openKeel,
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                    icon: _busy && _tunnel.phase == TunnelPhase.starting
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: VigilColors.background))
                        : const Icon(Icons.lock_outline, size: 16),
                    label: Text(_busy && _tunnel.phase == TunnelPhase.starting ? 'A abrir o túnel…' : 'Abrir Keel',
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  switch (_tunnel.phase) {
                    TunnelPhase.open => 'pelo túnel · aberto${_tunnel.expires == null ? '' : ' até ${_hm(_tunnel.expires!)}'}',
                    TunnelPhase.starting => 'túnel a abrir…',
                    TunnelPhase.closed => s.isAdmin ? 'abre o túnel deste servidor ($keelTunnelMinutes min)' : 'túnel fechado · só um administrador o abre',
                  },
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: monoFamily, fontSize: 11, color: _tunnel.phase == TunnelPhase.open ? VigilColors.gold : VigilColors.muted),
                ),
                const SizedBox(height: 6),
                Row(children: [
                  if (s.isAdmin)
                    Expanded(
                      child: _SmallButton(
                        label: switch (_tunnel.phase) {
                          TunnelPhase.closed => 'Túnel 15 min',
                          TunnelPhase.starting => 'A abrir túnel…',
                          TunnelPhase.open => 'Fechar túnel',
                        },
                        onTap: _busy || _tunnel.phase == TunnelPhase.starting ? null : _toggleTunnel,
                      ),
                    ),
                  if (s.isAdmin) const SizedBox(width: 8),
                  Expanded(child: _SmallButton(label: 'Remover', destructive: true, onTap: _busy ? null : () => setState(() => _confirmRemove = true))),
                ]),
              ]),
            ),
          ]),
          const SizedBox(height: 14),
          if (state.offPrivateNetwork(s)) ...[PrivateNetworkNotice(state.core.networkKind(s.url)), const SizedBox(height: 12)],
          _Tabs(
            tabs: ['Desempenho', 'Diagnóstico', 'Alertas${_alerts == null || _alerts!.isEmpty ? '' : ' (${_alerts!.length})'}', 'Acesso'],
            selected: _tab,
            onSelect: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              child: switch (_tab) {
                0 => _Performance(summary: sum),
                1 => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: _busy ? null : () => _run(() async {
                          await state.refresh();
                          await _loadAlerts();
                          await _refreshTunnel();
                        }),
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Atualizar dados'),
                      ),
                    ),
                    if (sum != null)
                      ...[
                        ServerInsights(summary: sum, stale: health == Health.unknown),
                        if (sum.processes.isNotEmpty) ServerProcesses(sum.processes),
                      ]
                    else
                      const Muted('Dados do servidor indisponíveis.'),
                  ]),
                2 => _alertsFailed
                    ? const Muted('Não foi possível obter os alertas. Atualize os dados em Diagnóstico.')
                    : _Alerts(alerts: _alerts),
                _ => _Access(server: s, tunnel: _tunnel),
              },
            ),
          ),
          if (_confirmRemove) ...[
            const SizedBox(height: 10),
            _ConfirmBar(
              text: 'Remover ${s.name} deste computador? Deixa de ter acesso; para voltar é preciso emparelhar de novo.',
              onCancel: () => setState(() => _confirmRemove = false),
              onConfirm: () {
                setState(() => _confirmRemove = false);
                _remove();
              },
            ),
          ],
          if (_toast != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: VigilColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: (_toastError ? VigilColors.critical : VigilColors.ok).withValues(alpha: 0.4)),
              ),
              child: Row(children: [
                Icon(_toastError ? Icons.error_outline : Icons.check_rounded, size: 16, color: _toastError ? VigilColors.critical : VigilColors.ok),
                const SizedBox(width: 10),
                Expanded(child: Text(_toast!, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700))),
              ]),
            ),
          ],
        ]),
      ),
    );
  }

  static String _hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  static String _ago(Duration d) => d.inDays > 0 ? '${d.inDays} d' : (d.inHours > 0 ? '${d.inHours} h' : '${d.inMinutes} min');
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({required this.label, required this.onTap, this.destructive = false});
  final String label;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 36,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(36),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            backgroundColor: NotchColors.card,
            foregroundColor: destructive ? VigilColors.critical : VigilColors.text,
            side: const BorderSide(color: NotchColors.strong),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
          ),
          child: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
        ),
      );
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.tabs, required this.selected, required this.onSelect});
  final List<String> tabs;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => VigilGlass(radius: 22,
        child: Row(children: [
          for (var i = 0; i < tabs.length; i++)
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => onSelect(i),
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == selected ? VigilColors.gold.withValues(alpha: .13) : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(tabs[i],
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: i == selected ? VigilColors.text : VigilColors.muted)),
              ),
            ),
        ]),
      );
}

BoxDecoration _card() => BoxDecoration(color: NotchColors.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: NotchColors.border));

class _Performance extends StatelessWidget {
  const _Performance({required this.summary});
  final Summary? summary;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    if (s == null) {
      return const Padding(padding: EdgeInsets.all(18), child: Text('A obter o estado do servidor…', style: TextStyle(color: VigilColors.muted)));
    }
    String mb(double bytesPerSecond) => bytesPerSecond >= 1e6 ? '${(bytesPerSecond / 1e6).toStringAsFixed(1)} MB/s' : '${(bytesPerSecond / 1e3).round()} kB/s';
    String gb(double bytes) => bytes >= 1e12 ? '${(bytes / 1e12).toStringAsFixed(1)} TB' : '${(bytes / 1e9).round()} GB';
    Widget metric(String label, String value, String detail, double? pct, Color colour) => Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: _card(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.6, color: VigilColors.muted)),
              const SizedBox(height: 6),
              Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
              const SizedBox(height: 2),
              Text(detail, style: const TextStyle(fontSize: 12, color: VigilColors.muted)),
              if (pct != null) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: (pct / 100).clamp(0, 1),
                    minHeight: 6,
                    backgroundColor: NotchColors.border,
                    color: pct >= 85 ? VigilColors.warn : colour,
                  ),
                ),
              ],
            ]),
          ),
        );
    Widget row(String k, String v) => Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: NotchColors.rowLine))),
          child: Row(children: [
            Text(k, style: const TextStyle(fontSize: 13, color: VigilColors.muted)),
            const Spacer(),
            Text(v, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ]),
        );
    return Column(children: [
      Row(children: [
        metric('CPU', '${s.cpu.round()} %', s.load.isEmpty ? 'carga n/d' : 'carga ${s.load.map((x) => x.toStringAsFixed(2)).join(' · ')}', s.cpu, VigilColors.gold),
        const SizedBox(width: 10),
        metric('MEMÓRIA', '${s.memory.percent.round()} %', '${gb(s.memory.used)} de ${gb(s.memory.total)}', s.memory.percent, VigilColors.text),
        const SizedBox(width: 10),
        metric('DISCO', '${s.diskPercent.round()} %', '${gb(s.disk.used)} de ${gb(s.disk.total)}', s.diskPercent, VigilColors.ok),
        const SizedBox(width: 10),
        metric('REDE', mb(s.rx + s.tx), '↓ ${mb(s.rx)} · ↑ ${mb(s.tx)}', null, VigilColors.ok),
      ]),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        decoration: _card(),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(children: [row('Sistema', s.os.isEmpty ? 'n/d' : s.os), row('Keel', s.version.isEmpty ? 'n/d' : s.version)])),
          const SizedBox(width: 28),
          Expanded(
            child: Column(children: [
              row('Ligado há', s.uptime.inDays > 0 ? '${s.uptime.inDays} dias' : '${s.uptime.inHours} h'),
              row('Sites', '${s.sitesPublished} publicados de ${s.sitesTotal}'),
            ]),
          ),
        ]),
      ),
    ]);
  }
}

class _Alerts extends StatelessWidget {
  const _Alerts({required this.alerts});
  final List<Alert>? alerts;

  @override
  Widget build(BuildContext context) {
    final list = alerts;
    if (list == null) return const Padding(padding: EdgeInsets.all(18), child: Text('A carregar…', style: TextStyle(color: VigilColors.muted)));
    if (list.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: _card(),
        child: const Row(children: [
          Icon(Icons.check_circle_outline, size: 18, color: VigilColors.ok),
          SizedBox(width: 10),
          Text('Sem alertas ativos.', style: TextStyle(fontSize: 13.5)),
        ]),
      );
    }
    return Container(
      decoration: _card(),
      child: Column(children: [
        for (final a in list)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: NotchColors.rowLine))),
            child: Row(children: [
              NotchGlyph(a.health == Health.ok ? Health.ok : a.health),
              const SizedBox(width: 12),
              SizedBox(width: 220, child: Text(a.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
              Expanded(child: Text(a.detail, style: const TextStyle(fontSize: 13, color: NotchColors.soft))),
            ]),
          ),
      ]),
    );
  }
}

class _Access extends StatelessWidget {
  const _Access({required this.server, required this.tunnel});
  final PairedServer server;
  final TunnelStatus tunnel;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final kind = state.core.networkKind(server.url);
    String hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    Widget row(String k, String v, {Color? colour, bool mono = false}) => Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: NotchColors.rowLine))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 150, child: Text(k, style: const TextStyle(fontSize: 13, color: VigilColors.muted))),
            Expanded(
              child: Text(v,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: colour, fontFamily: mono ? monoFamily : null)),
            ),
          ]),
        );
    final tunnelText = switch (tunnel.phase) {
      TunnelPhase.open => 'Aberto${tunnel.expires == null ? '' : ' até ${hm(tunnel.expires!)}'}',
      TunnelPhase.starting => 'A abrir…',
      TunnelPhase.closed => 'Fechado',
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
      decoration: _card(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        row('Papel deste computador', server.isAdmin ? 'Administrador' : 'Operador'),
        row('Endereço do painel', Uri.parse(server.url).host, mono: true),
        row(
          'Rede',
          switch (kind) {
            NetworkKind.tailscale => 'Tailscale (rede privada)',
            NetworkKind.private => 'Rede local privada',
            NetworkKind.public => 'Internet (HTTPS)',
          },
        ),
        row('Túnel', tunnelText, colour: tunnel.phase == TunnelPhase.open ? VigilColors.gold : null),
        if (tunnel.phase == TunnelPhase.open && tunnel.url != null) row('Endereço do túnel', Uri.parse(tunnel.url!).host, mono: true),
        row('Ligação ao servidor', 'Assinada por dispositivo (Ed25519); a chave fica só neste computador'),
        const SizedBox(height: 10),
        Text(
          server.isAdmin
              ? 'O dashboard Keel abre sempre pelo túnel deste servidor, nunca pelo endereço privado. «Abrir Keel» abre o túnel '
                  'por $keelTunnelMinutes min quando está fechado e entra com uma ligação de uso único.'
              : 'O dashboard Keel abre sempre pelo túnel deste servidor, nunca pelo endereço privado. Como operador, este '
                  'computador não abre túneis: quando um administrador o abrir, «Abrir Keel» fica disponível.',
          style: const TextStyle(fontSize: 12.5, color: NotchColors.soft, height: 1.4),
        ),
      ]),
    );
  }
}

class _ConfirmBar extends StatelessWidget {
  const _ConfirmBar({required this.text, required this.onCancel, required this.onConfirm});
  final String text;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
        decoration: BoxDecoration(
          color: VigilColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: VigilColors.critical.withValues(alpha: 0.45)),
        ),
        child: Row(children: [
          const Icon(Icons.warning_amber_rounded, size: 20, color: VigilColors.critical),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5))),
          const SizedBox(width: 10),
          OutlinedButton(
            onPressed: onCancel,
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 34), side: const BorderSide(color: NotchColors.strong)),
            child: const Text('Cancelar'),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: onConfirm,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 34), backgroundColor: VigilColors.critical, foregroundColor: const Color(0xFF1A0E0B)),
            child: const Text('Remover'),
          ),
        ]),
      );
}
