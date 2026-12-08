// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:5c68664f9903be1b - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../core/models.dart';
import '../theme.dart';
import '../widgets/device_image.dart';
import '../widgets/rings.dart';

/// Server page: summary, alerts, open the Keel dashboard and (admins) the access tunnel.
class ServerScreen extends StatefulWidget {
  const ServerScreen({super.key, required this.server});
  final PairedServer server;

  @override
  State<ServerScreen> createState() => _ServerScreenState();
}

class _ServerScreenState extends State<ServerScreen> {
  List<Alert>? _alerts;
  TunnelStatus _tunnel = const TunnelStatus(TunnelPhase.closed);
  Timer? _tunnelPoll;
  bool _busy = false;

  PairedServer get s => widget.server;

  @override
  void initState() {
    super.initState();
    _loadAlerts();
    _refreshTunnel();
  }

  @override
  void dispose() {
    _tunnelPoll?.cancel();
    super.dispose();
  }

  Future<void> _refreshTunnel() async {
    try {
      final t = await AppScope.read(context).core.tunnelStatus(s);
      if (mounted) setState(() => _tunnel = t);
    } catch (_) {
      // Tunnel state is informative only.
    }
  }

  /// After `POST /v1/tunnel` Keel answers `starting`; poll every 2 s for up to 90 s (contract section 6).
  void _pollTunnel() {
    _tunnelPoll?.cancel();
    final deadline = DateTime.now().add(const Duration(seconds: 90));
    _tunnelPoll = Timer.periodic(const Duration(seconds: 2), (timer) async {
      if (!mounted || DateTime.now().isAfter(deadline)) {
        timer.cancel();
        if (mounted && _tunnel.phase == TunnelPhase.starting) {
          setState(() => _tunnel = const TunnelStatus(TunnelPhase.closed));
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('O túnel não abriu a tempo. Tente de novo.')));
        }
        return;
      }
      await _refreshTunnel();
      if (_tunnel.phase != TunnelPhase.starting) timer.cancel();
    });
  }

  Future<void> _loadAlerts() async {
    try {
      final a = await AppScope.read(context).core.alerts(s);
      if (mounted) setState(() => _alerts = a);
    } catch (_) {
      if (mounted) setState(() => _alerts = const []);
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

  Future<void> _openDashboard() => _run(() async {
        final core = AppScope.read(context).core;
        if (core.isDemo) throw Exception('Em modo demonstração o Keel não é aberto.');
        final link = await core.dashboardLink(s);
        // The contract opens the one-time link in the system browser, where the Keel session cookie must live.
        await launchUrl(link, mode: LaunchMode.externalApplication);
      });

  Future<void> _toggleTunnel() => _run(() async {
        final core = AppScope.read(context).core;
        if (_tunnel.phase != TunnelPhase.closed) {
          _tunnelPoll?.cancel();
          await core.closeTunnel(s);
          if (mounted) setState(() => _tunnel = const TunnelStatus(TunnelPhase.closed));
        } else {
          final t = await core.startTunnel(s, 15);
          if (!mounted) return;
          setState(() => _tunnel = t);
          if (t.phase == TunnelPhase.starting) _pollTunnel();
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
        content: const Text('Este dispositivo deixa de ter acesso. Para voltar a adicioná-lo é preciso um novo QR code do Keel.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('Remover')),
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

  Future<void> _pickKind() async {
    final state = AppScope.read(context);
    final kind = await showModalBottomSheet<DeviceKind>(
      context: context,
      backgroundColor: VigilColors.surface,
      builder: (c) => GridView.count(
        crossAxisCount: 3,
        padding: const EdgeInsets.all(16),
        shrinkWrap: true,
        children: [
          for (final k in DeviceKind.values)
            InkWell(
              onTap: () => Navigator.of(c).pop(k),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                DeviceImage(k, width: 72),
                const SizedBox(height: 6),
                Text(deviceKindLabel(k), style: const TextStyle(fontSize: 11.5)),
              ]),
            ),
        ],
      ),
    );
    if (kind != null) await state.setKind(s, kind);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final summary = state.summaries[s.id];
    final health = state.healthOf(s);
    return Scaffold(
      appBar: AppBar(
        title: const Text('‹ Frota', style: TextStyle(fontSize: 14, color: VigilColors.muted)),
        actions: [
          PopupMenuButton<String>(
            color: VigilColors.surface,
            onSelected: (v) => v == 'kind' ? _pickKind() : _unpair(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'kind', child: Text('Imagem da máquina')),
              PopupMenuItem(value: 'unpair', child: Text('Remover deste dispositivo')),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        color: VigilColors.gold,
        onRefresh: () async {
          await state.refresh();
          await _loadAlerts();
        },
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
          Center(
            child: GestureDetector(
              onTap: _pickKind,
              child: ServerRings(kind: s.kind, cpu: summary?.cpu, memory: summary?.memory.percent, disk: summary?.diskPercent, size: 180),
            ),
          ),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            StatusDot(health, size: 10),
            const SizedBox(width: 8),
            Text(s.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 4),
          Text(
            [Uri.parse(s.url).host, if (summary != null && summary.version.isNotEmpty) 'Keel ${summary.version}', s.isAdmin ? 'Administrador' : 'Operador'].join(' · '),
            textAlign: TextAlign.center,
            style: const TextStyle(fontFamily: monoFamily, fontSize: 11.5, color: VigilColors.muted),
          ),
          const SizedBox(height: 20),
          if (summary != null) _Metrics(summary) else _Unavailable(state.errors[s.id]),
          const SizedBox(height: 20),
          FilledButton.icon(onPressed: _busy ? null : _openDashboard, icon: const Icon(Icons.open_in_new), label: const Text('Abrir Keel')),
          if (s.isAdmin) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _busy ? null : _toggleTunnel,
              icon: Icon(_tunnel.phase == TunnelPhase.closed ? Icons.lock_open_outlined : Icons.lock_outline, color: VigilColors.gold),
              label: Text(switch (_tunnel.phase) {
                TunnelPhase.closed => 'Abrir túnel (15 min)',
                TunnelPhase.starting => 'A abrir o túnel… (cancelar)',
                TunnelPhase.open => 'Fechar túnel',
              }),
            ),
          ],
          if (_tunnel.phase == TunnelPhase.open && _tunnel.expires != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Túnel aberto até ${TimeOfDay.fromDateTime(_tunnel.expires!).format(context)} · Abrir Keel usa o túnel',
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: monoFamily, fontSize: 12, color: VigilColors.gold),
              ),
            ),
          if (s.plainHttp)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: InfoPanel(icon: Icons.warning_amber_rounded, color: VigilColors.warn, text: 'Servidor numa rede privada sem HTTPS.'),
            ),
          const SizedBox(height: 26),
          const Eyebrow('Alertas', color: VigilColors.muted),
          const SizedBox(height: 10),
          if (_alerts == null)
            const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(color: VigilColors.gold)))
          else if (_alerts!.isEmpty)
            const Muted('Sem alertas abertos.', size: 13)
          else
            for (final a in _alerts!) _AlertTile(a),
        ]),
      ),
    );
  }
}

class _Metrics extends StatelessWidget {
  const _Metrics(this.m);
  final Summary m;

  String _uptime(Duration d) => d.inDays > 0 ? '${d.inDays} d ${d.inHours % 24} h' : '${d.inHours} h ${d.inMinutes % 60} min';

  @override
  Widget build(BuildContext context) {
    final tiles = [
      ('CPU', '${m.cpu.round()} %'),
      ('Memória', '${m.memory.percent.round()} %'),
      ('Disco', '${m.diskPercent.round()} %'),
      ('Carga', m.load.isEmpty ? '-' : m.load.map((x) => x.toStringAsFixed(2)).join(' ')),
      ('Ligado', _uptime(m.uptime)),
      ('Sites', '${m.sitesPublished} de ${m.sitesTotal}'),
    ];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.5,
      children: [
        for (final (label, value) in tiles)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: VigilColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: VigilColors.line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(label, style: const TextStyle(fontSize: 11, color: VigilColors.muted)),
              const SizedBox(height: 4),
              Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: monoFamily, fontSize: 14, fontWeight: FontWeight.w600)),
            ]),
          ),
      ],
    );
  }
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
