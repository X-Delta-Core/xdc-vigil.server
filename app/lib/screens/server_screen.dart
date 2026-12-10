// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:5c68664f9903be1b - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../core/keel_access.dart';
import '../core/models.dart';
import '../theme.dart';
import '../widgets/device_image.dart';
import '../widgets/pair_chrome.dart' show VigilBackButton;
import '../widgets/private_network.dart';
import '../widgets/rings.dart';
import '../widgets/server_insights.dart';

/// Server page: summary, alerts, open the Keel dashboard and (admins) the access tunnel.
class ServerScreen extends StatefulWidget {
  const ServerScreen({super.key, required this.server});
  final PairedServer server;

  @override
  State<ServerScreen> createState() => _ServerScreenState();
}

class _ServerScreenState extends State<ServerScreen> {
  List<Alert>? _alerts;
  bool _alertsFailed = false;
  TunnelStatus _tunnel = const TunnelStatus(TunnelPhase.closed);
  int _tunnelRevision = 0;
  bool _busy = false;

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
    super.dispose();
  }

  Future<void> _refreshTunnel() async {
    final revision = ++_tunnelRevision;
    try {
      final t = await AppScope.read(context).core.tunnelStatus(s);
      if (mounted && revision == _tunnelRevision) setState(() => _tunnel = t);
    } catch (_) {
      // Tunnel state is informative only.
    }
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

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Keel opens only through this server's tunnel: opened here first when needed (admins).
  Future<void> _openDashboard() => _run(() async {
        final core = AppScope.read(context).core;
        _tunnelRevision++;
        final link = await keelLinkThroughTunnel(core, s, onTunnel: (t) {
          if (mounted) setState(() => _tunnel = t);
        });
        // Keep Vigil available to renew the private-network proof while the dashboard is open.
        if (!mounted) return;
        if (!await launchUrl(link, mode: LaunchMode.inAppWebView)) {
          throw Exception('Não foi possível abrir o navegador.');
        }
      });

  Future<void> _toggleTunnel() => _run(() async {
        final core = AppScope.read(context).core;
        _tunnelRevision++;
        if (_tunnel.phase != TunnelPhase.closed) {
          await core.closeTunnel(s);
          if (mounted) setState(() => _tunnel = const TunnelStatus(TunnelPhase.closed));
        } else {
          final t = await core.startTunnel(s, keelTunnelMinutes);
          await waitForKeelTunnel(core, s, t, onTunnel: (status) {
            if (mounted) setState(() => _tunnel = status);
          });
        }
      });

  Future<void> _unpair() async {
    final state = AppScope.read(context);
    final nav = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: VigilColors.surface,
        title: Text('Remover ${s.name}?'),
        content: Text('Este dispositivo deixa de ter acesso. Para voltar a adicioná-lo é preciso um novo QR code do Keel.'
            '${(state.phoneLink?.computers.isNotEmpty ?? false) ? ' Os computadores ligados que o receberam deste telemóvel também o removem.' : ''}'),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Cancelar')),
          // Destructive: crit colour, never gold.
          TextButton(
            style: TextButton.styleFrom(foregroundColor: VigilColors.critical),
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() async {
      await state.core.unpair(s);
      await state.remove(s);
      nav.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final summary = state.summaries[s.id];
    if (!state.canView(s)) {
      return Scaffold(
        body: VigilBackdrop(child: SafeArea(child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Align(alignment: Alignment.centerLeft, child: VigilBackButton(onTap: () => Navigator.of(context).maybePop())),
            const SizedBox(height: 32),
            PrivateNetworkNotice(state.core.networkKind(s.url)),
            TextButton(onPressed: state.refreshing ? null : state.refresh, child: const Text('Voltar a verificar')),
          ],
        ))),
      );
    }
    final health = state.healthOf(s);
    final off = state.offPrivateNetwork(s);
    final statusColour = switch (health) {
      Health.ok => VigilColors.ok,
      Health.warn => VigilColors.warn,
      Health.critical => VigilColors.critical,
      Health.unknown => VigilColors.muted,
    };
    final statusText = switch (health) {
      Health.ok => 'Operacional${summary != null && summary.uptime.inDays > 0 ? ' · uptime ${summary.uptime.inDays} d' : ''}',
      Health.warn => 'Aviso · ${summary?.alerts ?? 0} ${summary?.alerts == 1 ? 'alerta' : 'alertas'}',
      Health.critical => 'Crítico · ${summary?.alertsDanger ?? 0} ${summary?.alertsDanger == 1 ? 'alerta crítico' : 'alertas críticos'}',
      Health.unknown => off ? 'Fora da rede privada' : (state.errors.containsKey(s.id) ? 'Sem contacto' : 'A ligar…'),
    };
    // Canvas Mobile-Server: header, the machine in its rings with the numbers, "Abrir Keel", quick actions.
    return Scaffold(
      backgroundColor: VigilColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: VigilColors.gold,
          onRefresh: () async {
            await state.refresh();
            await _loadAlerts();
          },
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 24), children: [
            Row(children: [
              VigilBackButton(onTap: () => Navigator.of(context).maybePop()),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                  const SizedBox(height: 2),
                  Row(children: [
                    StatusDot(health, size: 7),
                    const SizedBox(width: 6),
                    Flexible(child: Text(statusText, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: statusColour))),
                  ]),
                ]),
              ),
              const SizedBox(width: 8),
              Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: VigilColors.surface2, borderRadius: BorderRadius.circular(14), border: Border.all(color: VigilColors.line2)),
                child: Text(s.isAdmin ? 'Administrador' : 'Operador',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFC6CCC8))),
              ),
            ]),
            const SizedBox(height: 16),
            _MachineCard(server: s, summary: summary),
            if (summary != null && summary.processes.isNotEmpty) ...[
              const SizedBox(height: 16),
              ServerProcesses(summary.processes),
            ],
            const SizedBox(height: 16),
            if (off) ...[PrivateNetworkNotice(state.core.networkKind(s.url)), const SizedBox(height: 16)],
            if (summary == null && !off) ...[_Unavailable(state.errors[s.id]), const SizedBox(height: 16)],
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                onPressed: off || _busy || (!s.isAdmin && _tunnel.phase != TunnelPhase.open) ? null : _openDashboard,
                icon: _busy && _tunnel.phase == TunnelPhase.starting
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: VigilColors.background))
                    : const Icon(Icons.lock_outline, size: 18),
                label: Text(_busy && _tunnel.phase == TunnelPhase.starting ? 'A abrir o túnel…' : 'Abrir Keel',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                switch (_tunnel.phase) {
                  TunnelPhase.open => _tunnel.expires != null
                      ? 'Pelo túnel deste servidor · aberto até ${TimeOfDay.fromDateTime(_tunnel.expires!).format(context)}'
                      : 'Pelo túnel deste servidor · aberto',
                  TunnelPhase.starting => 'O túnel deste servidor está a abrir…',
                  TunnelPhase.closed => s.isAdmin
                      ? 'Abre sempre pelo túnel deste servidor (abre-o por $keelTunnelMinutes min se estiver fechado)'
                      : 'Abre só pelo túnel, e o túnel está fechado. Peça a um administrador para o abrir.',
                },
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: monoFamily,
                    fontSize: 11.5,
                    color: _tunnel.phase == TunnelPhase.open ? VigilColors.gold : VigilColors.muted),
              ),
            ),
            if (s.plainHttp)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: InfoPanel(icon: Icons.warning_amber_rounded, color: VigilColors.warn, text: 'Servidor numa rede privada sem HTTPS.'),
              ),
            const SizedBox(height: 20),
            const Text('AÇÕES RÁPIDAS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2.2, color: VigilColors.muted)),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.2,
              children: [
                _ActionTile(
                  label: switch (_tunnel.phase) {
                    TunnelPhase.closed => 'Túnel 15 min',
                    TunnelPhase.starting => 'A abrir túnel…',
                    TunnelPhase.open => 'Fechar túnel',
                  },
                  sub: s.isAdmin ? 'acesso temporário ao Keel' : 'Administrador',
                  subColour: s.isAdmin ? null : VigilColors.maintenance,
                  onTap: s.isAdmin && !_busy && !off ? _toggleTunnel : null,
                ),
                _ActionTile(
                  label: 'Atualizar',
                  sub: 'pedir o estado agora',
                  onTap: _busy ? null : () => _run(() async {
                          await state.refresh();
                          await _loadAlerts();
                          await _refreshTunnel();
                        }),
                ),
                if (s.isAdmin && summary != null && summary.sites.any((site) => site.restartable))
                  _ActionTile(
                    label: 'Reiniciar projeto',
                    sub: 'sem voltar a publicar',
                    onTap: _busy || off ? null : () => _restartProject(summary.sites),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            if (summary != null) ...[
              ServerInsights(summary: summary, stale: health == Health.unknown),
              const SizedBox(height: 20),
            ],
            const Text('ALERTAS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2.2, color: VigilColors.muted)),
            const SizedBox(height: 10),
            if (off)
              const Muted('Alertas indisponíveis fora da rede privada.', size: 13)
            else if (_alertsFailed)
              const Muted('Não foi possível obter os alertas. Use Atualizar para tentar de novo.', size: 13)
            else if (_alerts == null)
              const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(color: VigilColors.gold)))
            else if (_alerts!.isEmpty)
              const Muted('Sem alertas abertos.', size: 13)
            else
              for (final a in _alerts!) _AlertTile(a),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: VigilColors.critical),
                onPressed: _busy ? null : _unpair,
                icon: const Icon(Icons.link_off_rounded, size: 18),
                label: const Text('Remover deste dispositivo'),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _restartProject(List<SiteSummary> sites) async {
    final chosen = await showModalBottomSheet<SiteSummary>(
      context: context,
      builder: (context) => SafeArea(child: ListView(shrinkWrap: true, children: [
        const ListTile(title: Text('Escolher projeto para reiniciar')),
        for (final site in sites.where((site) => site.restartable))
          ListTile(title: Text(site.name), onTap: () => Navigator.pop(context, site)),
      ])),
    );
    if (!mounted || chosen == null) return;
    final approve = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Reiniciar ${chosen.name}?'),
        content: const Text('O projeto pode ficar indisponível durante o reinício.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reiniciar')),
        ],
      ),
    );
    if (!mounted || approve != true) return;
    await _run(() async {
      await AppScope.read(context).core.restartSite(s, chosen.id);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reinício colocado na fila do Keel.')));
    });
  }
}

/// The machine in its rings (cut-out picture, same as the fleet) with the four numbers (canvas chart card).
class _MachineCard extends StatelessWidget {
  const _MachineCard({required this.server, required this.summary});
  final PairedServer server;
  final Summary? summary;

  @override
  Widget build(BuildContext context) {
    final m = summary;
    String mb(double v) => (v / 1e6).toStringAsFixed(1).replaceAll('.', ',');
    Widget stat(String label, String value, [String unit = '', bool hot = false]) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.4, color: VigilColors.muted)),
            const SizedBox(height: 4),
            Text.rich(TextSpan(children: [
              TextSpan(text: value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: hot ? VigilColors.warn : VigilColors.text)),
              if (unit.isNotEmpty) TextSpan(text: unit, style: const TextStyle(fontSize: 11, color: VigilColors.muted)),
            ])),
          ]),
        );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: VigilColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: VigilColors.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          ServerRings(kind: server.kind, cpu: m?.cpu, memory: m?.memory.percent, disk: m?.diskPercent, size: 128),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Agora', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(hardwareLine(server.hardware), style: const TextStyle(fontSize: 12.5, color: Color(0xFFC6CCC8))),
              if (m != null && m.os.isNotEmpty) Text(m.os, style: const TextStyle(fontSize: 12, color: VigilColors.muted)),
              const SizedBox(height: 4),
              Text(
                [Uri.parse(server.url).host, if (m != null && m.version.isNotEmpty) 'Keel ${m.version}'].join(' · '),
                style: const TextStyle(fontFamily: monoFamily, fontSize: 11, color: VigilColors.muted),
              ),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          stat('CPU', m == null ? '—' : '${m.cpu.round()}%', '', (m?.cpu ?? 0) >= 85),
          stat('RAM', m == null ? '—' : '${m.memory.percent.round()}%', '', (m?.memory.percent ?? 0) >= 85),
          stat('DISCO', m == null ? '—' : '${m.diskPercent.round()}%', '', (m?.diskPercent ?? 0) >= 85),
          stat('REDE', m == null ? '—' : mb(m.rx + m.tx), m == null ? '' : ' MB/s'),
        ]),
      ]),
    );
  }
}

/// Quick action (canvas: min 72 tall, radius 16; critical in coral).
class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.label, required this.sub, required this.onTap, this.subColour});
  final String label;
  final String sub;
  final VoidCallback? onTap;
  final Color? subColour;

  @override
  Widget build(BuildContext context) => VigilGlass(radius: 18, child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: onTap == null ? VigilColors.muted : VigilColors.text)),
            const SizedBox(height: 3),
            Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: subColour ?? VigilColors.muted)),
          ]),
        ),
      ));
}

class _Unavailable extends StatelessWidget {
  const _Unavailable(this.error);
  final String? error;

  @override
  Widget build(BuildContext context) => InfoPanel(
        icon: Icons.cloud_off_outlined,
        color: VigilColors.muted,
        text: error == null ? 'A obter o estado do servidor…' : 'Sem contacto com o servidor. $error',
      );
}

class _AlertTile extends StatelessWidget {
  const _AlertTile(this.a);
  final Alert a;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: VigilColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: VigilColors.line)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 5), child: StatusDot(a.health)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (a.detail.isNotEmpty) Text(a.detail, style: const TextStyle(fontSize: 12.5, color: VigilColors.muted)),
            ]),
          ),
        ]),
      );
}
