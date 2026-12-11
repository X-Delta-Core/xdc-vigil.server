// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:5c68664f9903be1b - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../core/keel_access.dart';
import '../core/models.dart';
import '../theme.dart';
import '../ui/charts.dart';
import '../ui/glass.dart';
import '../widgets/device_image.dart';
import '../widgets/pair_chrome.dart' show VigilBackButton;
import '../widgets/private_network.dart';
import '../widgets/rings.dart';
import '../widgets/server_insights.dart';
import 'alerts_screen.dart' show levelLabel, showAlertDetails;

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
    final t = VigilTone.of(context);
    final state = AppScope.of(context);
    final summary = state.summaries[s.id];
    final pad = VigilWidth.of(context) == VigilWidth.phone ? 18.0 : 28.0;
    if (!state.canView(s)) {
      return Scaffold(
        body: GlassBackdrop(
          child: SafeArea(
            child: ListView(
              padding: EdgeInsets.all(pad),
              children: [
                Align(alignment: Alignment.centerLeft, child: VigilBackButton(onTap: () => Navigator.of(context).maybePop())),
                const SizedBox(height: 32),
                PrivateNetworkNotice(state.core.networkKind(s.url)),
                const SizedBox(height: 12),
                GlassButton(label: 'Voltar a verificar', icon: Icons.refresh_rounded, onTap: state.refreshing ? null : state.refresh),
              ],
            ),
          ),
        ),
      );
    }
    final health = state.healthOf(s);
    final off = state.offPrivateNetwork(s);
    final statusText = switch (health) {
      Health.ok => 'Operacional${summary != null && summary.uptime.inDays > 0 ? ' · uptime ${summary.uptime.inDays} d' : ''}',
      Health.warn => 'Aviso · ${summary?.alerts ?? 0} ${summary?.alerts == 1 ? 'alerta' : 'alertas'}',
      Health.critical => 'Crítico · ${summary?.alertsDanger ?? 0} ${summary?.alertsDanger == 1 ? 'alerta crítico' : 'alertas críticos'}',
      Health.unknown => off ? 'Fora da rede privada' : (state.errors.containsKey(s.id) ? 'Sem contacto' : 'A ligar…'),
    };
    final wide = VigilWidth.of(context) != VigilWidth.phone;
    final header = Row(children: [
      VigilBackButton(onTap: () => Navigator.of(context).maybePop()),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(header: true, child: Text(s.name, overflow: TextOverflow.ellipsis, style: VigilType.title.copyWith(color: t.text))),
          const SizedBox(height: 2),
          Row(children: [
            StatusDot(health, size: 7),
            const SizedBox(width: 6),
            Flexible(child: Text(statusText, overflow: TextOverflow.ellipsis, style: VigilType.caption.copyWith(color: t.health(health), fontWeight: FontWeight.w700))),
          ]),
        ]),
      ),
      const SizedBox(width: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: t.glass, borderRadius: BorderRadius.circular(16), border: Border.all(color: t.edgeLo.withValues(alpha: .6))),
        child: Text(s.isAdmin ? 'Administrador' : 'Operador', style: VigilType.caption.copyWith(color: t.textSoft, fontWeight: FontWeight.w800)),
      ),
    ]);
    final keel = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (off) ...[PrivateNetworkNotice(state.core.networkKind(s.url)), const SizedBox(height: 16)],
      if (summary == null && !off) ...[_Unavailable(state.errors[s.id]), const SizedBox(height: 16)],
      GlassButton(
        primary: true,
        icon: Icons.lock_outline,
        busy: _busy && _tunnel.phase == TunnelPhase.starting,
        label: _busy && _tunnel.phase == TunnelPhase.starting ? 'A abrir o túnel…' : 'Abrir Keel',
        onTap: off || _busy || (!s.isAdmin && _tunnel.phase != TunnelPhase.open) ? null : _openDashboard,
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
          style: VigilType.mono.copyWith(fontSize: 11.5, color: _tunnel.phase == TunnelPhase.open ? t.accent : t.muted),
        ),
      ),
      if (s.plainHttp)
        const Padding(padding: EdgeInsets.only(top: 12), child: InfoPanel(icon: Icons.warning_amber_rounded, text: 'Servidor numa rede privada sem HTTPS.')),
    ]);
    final actions = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const GlassOverline('Ações rápidas'),
      LayoutBuilder(builder: (context, box) {
        final w = (box.maxWidth - 10) / 2;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          SizedBox(
            width: w,
            child: _ActionTile(
              label: switch (_tunnel.phase) { TunnelPhase.closed => 'Túnel 15 min', TunnelPhase.starting => 'A abrir túnel…', TunnelPhase.open => 'Fechar túnel' },
              sub: s.isAdmin ? 'acesso temporário ao Keel' : 'Administrador',
              onTap: s.isAdmin && !_busy && !off ? _toggleTunnel : null,
            ),
          ),
          SizedBox(
            width: w,
            child: _ActionTile(
              label: 'Atualizar',
              sub: 'pedir o estado agora',
              onTap: _busy
                  ? null
                  : () => _run(() async {
                        await state.refresh();
                        await _loadAlerts();
                        await _refreshTunnel();
                      }),
            ),
          ),
          if (s.isAdmin && summary != null && summary.sites.any((site) => site.restartable))
            SizedBox(width: w, child: _ActionTile(label: 'Reiniciar projeto', sub: 'sem voltar a publicar', onTap: _busy || off ? null : () => _restartProject(summary.sites))),
        ]);
      }),
    ]);
    final alerts = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GlassOverline('Alertas', trailing: _alerts == null ? null : Text('${_alerts!.length}', style: VigilType.caption.copyWith(color: t.muted))),
      if (off)
        const EmptyNote(icon: Icons.vpn_lock_outlined, title: 'Alertas indisponíveis', text: 'Fora da rede privada não é possível pedir os alertas.')
      else if (_alertsFailed)
        const EmptyNote(icon: Icons.error_outline_rounded, title: 'Alertas não obtidos', text: 'Use Atualizar para tentar de novo.')
      else if (_alerts == null)
        Center(child: Padding(padding: const EdgeInsets.all(16), child: CircularProgressIndicator(color: t.accent)))
      else if (_alerts!.isEmpty)
        const EmptyNote(icon: Icons.check_circle_outline_rounded, title: 'Sem alertas abertos', text: 'Este servidor não tem nada a pedir a sua atenção.')
      else
        for (final a in _alerts!) Padding(padding: const EdgeInsets.only(bottom: 8), child: _AlertTile(server: s, alert: a)),
    ]);
    final insights = summary == null ? null : ServerInsights(summary: summary, stale: health == Health.unknown);
    final remove = Align(
      alignment: AlignmentDirectional.centerStart,
      child: GlassButton(label: 'Remover deste dispositivo', icon: Icons.link_off_rounded, danger: true, compact: true, onTap: _busy ? null : _unpair),
    );
    return Scaffold(
      body: GlassBackdrop(
        child: SafeArea(
          child: RefreshIndicator(
            color: t.accent,
            onRefresh: () async {
              await state.refresh();
              await _loadAlerts();
            },
            child: LayoutBuilder(builder: (context, box) {
              final twoCols = box.maxWidth >= 900;
              final left = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SpringIn(child: _MachineCard(server: s, summary: summary)),
                const SizedBox(height: 16),
                keel,
                const SizedBox(height: 8),
                actions,
                alerts,
                const SizedBox(height: 12),
                remove,
              ]);
              return ListView(
                padding: EdgeInsets.fromLTRB(pad, 14, pad, 28),
                children: [
                  header,
                  const SizedBox(height: 16),
                  if (twoCols && wide)
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(width: 360, child: left),
                      const SizedBox(width: 24),
                      Expanded(child: insights ?? const SizedBox.shrink()),
                    ])
                  else ...[
                    left,
                    if (insights != null) ...[const SizedBox(height: 20), insights],
                  ],
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Future<void> _restartProject(List<SiteSummary> sites) async {
    final chosen = await showModalBottomSheet<SiteSummary>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const ListTile(title: Text('Escolher projeto para reiniciar')),
          for (final site in sites.where((site) => site.restartable)) ListTile(title: Text(site.name), onTap: () => Navigator.pop(context, site)),
        ]),
      ),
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

/// The machine in its rings (cut-out picture) with the four numbers.
class _MachineCard extends StatelessWidget {
  const _MachineCard({required this.server, required this.summary});
  final PairedServer server;
  final Summary? summary;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final m = summary;
    Widget stat(String label, String value, {bool hot = false}) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: VigilType.overline.copyWith(fontSize: 10, color: t.muted)),
            const SizedBox(height: 4),
            Text(value, style: VigilType.headline.copyWith(fontWeight: FontWeight.w800, color: hot ? t.warn : t.text)),
          ]),
        );
    return GlassCard(
      strong: true,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          ServerRings(kind: server.kind, cpu: m?.cpu, memory: m?.memory.percent, disk: m?.diskPercent, size: 128),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Agora', style: VigilType.callout.copyWith(color: t.text, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(hardwareLine(server.hardware), style: VigilType.callout.copyWith(color: t.textSoft)),
              if (m != null && m.os.isNotEmpty) Text(m.os, style: VigilType.caption.copyWith(color: t.muted)),
              const SizedBox(height: 4),
              Text([Uri.parse(server.url).host, if (m != null && m.version.isNotEmpty) 'Keel ${m.version}'].join(' · '), style: VigilType.mono.copyWith(fontSize: 11, color: t.muted)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          stat('CPU', m == null ? '—' : '${m.cpu.round()}%', hot: (m?.cpu ?? 0) >= 85),
          stat('RAM', m == null ? '—' : '${m.memory.percent.round()}%', hot: (m?.memory.percent ?? 0) >= 85),
          stat('DISCO', m == null ? '—' : '${m.diskPercent.round()}%', hot: (m?.diskPercent ?? 0) >= 85),
          stat('REDE', m == null ? '—' : formatRate(m.rx + m.tx)),
        ]),
      ]),
    );
  }
}

/// Quick action: a glass tile, at least 72 dp tall.
class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.label, required this.sub, required this.onTap});
  final String label;
  final String sub;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    return Pressable(
      onTap: onTap,
      label: '$label, $sub',
      radius: 20,
      minSize: 72,
      child: GlassSurface(
        radius: 20,
        shadow: false,
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          alignment: Alignment.centerLeft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(label, style: VigilType.callout.copyWith(fontWeight: FontWeight.w800, color: onTap == null ? t.muted : t.text)),
            const SizedBox(height: 3),
            Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: VigilType.caption.copyWith(color: t.muted)),
          ]),
        ),
      ),
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable(this.error);
  final String? error;

  @override
  Widget build(BuildContext context) => InfoPanel(
        icon: Icons.cloud_off_outlined,
        color: VigilTone.of(context).muted,
        text: error == null ? 'A obter o estado do servidor…' : 'Sem contacto com o servidor. $error',
      );
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({required this.server, required this.alert});
  final PairedServer server;
  final Alert alert;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(12),
      onTap: () => showAlertDetails(context, server, alert),
      label: '${levelLabel(alert)}: ${alert.title}. ${alert.detail}. Toque para ver detalhes.',
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 4), child: StatusDot(alert.health)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(alert.title, style: VigilType.callout.copyWith(color: t.text, fontWeight: FontWeight.w800)),
            if (alert.detail.isNotEmpty) Text(alert.detail, style: VigilType.caption.copyWith(color: t.muted)),
          ]),
        ),
        Icon(Icons.chevron_right_rounded, color: t.muted),
      ]),
    );
  }
}
