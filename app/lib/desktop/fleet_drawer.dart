// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:5076a690cc5f6749 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/models.dart';
import '../theme.dart';
import '../update/update_banner.dart';
import '../update/updater.dart';
import '../version.dart';
import '../widgets/device_image.dart';
import '../widgets/rings.dart';
import 'notch_sheets.dart';
import 'notch_shell.dart' show reasonFor;
import 'notch_style.dart';

/// The fleet drawer under the strip (canvas §1.5): header, machines in rings (the one that needs attention
/// in the middle, larger), the fleet numbers, search, and the ring key.
class FleetDrawer extends StatefulWidget {
  const FleetDrawer({
    super.key,
    required this.full,
    required this.onFull,
    required this.onServer,
    required this.onSheet,
    required this.searchFocus,
    this.startupError,
  });
  final bool full;
  final ValueChanged<bool> onFull;
  final ValueChanged<PairedServer> onServer;
  final ValueChanged<NotchSheetKind> onSheet;
  final FocusNode searchFocus;
  final String? startupError;

  @override
  State<FleetDrawer> createState() => _FleetDrawerState();
}

class _FleetDrawerState extends State<FleetDrawer> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  static int _severity(Health h) => switch (h) {
        Health.critical => 3,
        Health.warn => 2,
        Health.unknown => 1,
        Health.ok => 0,
      };

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final servers = state.visibleServers;
    final warnings = servers.where((s) => state.healthOf(s) == Health.warn || state.healthOf(s) == Health.critical).length;
    final sites = state.summaries.values.fold<int>(0, (n, s) => n + s.sitesTotal);
    final q = _query.text.trim().toLowerCase();

    // Up to five machines: the one that most needs attention in the middle (canvas: the hero tile).
    final ranked = [...servers]..sort((a, b) => _severity(state.healthOf(b)).compareTo(_severity(state.healthOf(a))));
    final shown = ranked.take(5).toList();
    final hero = shown.isEmpty ? null : shown.first;
    final others = shown.skip(1).toList();
    final ordered = <PairedServer>[...others.take(others.length ~/ 2), if (hero != null) hero, ...others.skip(others.length ~/ 2)];

    return Padding(
      padding: const EdgeInsets.fromLTRB(30, 18, 30, 22),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (state.core.isDemo) ...[
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(color: VigilColors.gold, borderRadius: BorderRadius.circular(8)),
            child: Text(
              widget.startupError == null ? 'MODO DEMONSTRAÇÃO · dados fictícios' : 'MODO DEMONSTRAÇÃO · ${widget.startupError}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: VigilColors.goldInk, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2),
            ),
          ),
          const SizedBox(height: 14),
        ],
        // A new version (or one just installed): one click updates.
        UpdateBanner(updater: state.updater),
        // Header
        Row(children: [
          const VigilMark(size: 35),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Frota', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
              const SizedBox(height: 2),
              Text.rich(TextSpan(style: const TextStyle(fontSize: 12.5, color: VigilColors.muted), children: [
                TextSpan(text: '${servers.length} ${servers.length == 1 ? 'máquina' : 'máquinas'} · $sites ${sites == 1 ? 'site' : 'sites'}'),
                if (warnings > 0) ...[
                  const TextSpan(text: ' · ', style: TextStyle(color: NotchColors.strong)),
                  TextSpan(text: '$warnings ${warnings == 1 ? 'aviso' : 'avisos'}', style: const TextStyle(color: VigilColors.warn)),
                ],
              ])),
            ]),
          ),
          VigilGlass(radius: 16, child: Segmented(options: const ['Completo', 'Leve'],
            selected: widget.full ? 0 : 1, onSelect: (i) => widget.onFull(i == 0))),
          const SizedBox(width: 10),
          _HeaderButton(icon: Icons.bar_chart_rounded, label: 'Análise', onTap: () => widget.onSheet(NotchSheetKind.analysis)),
          const SizedBox(width: 10),
          _HeaderButton(icon: Icons.tune_rounded, label: 'Definições', onTap: () => widget.onSheet(NotchSheetKind.settings)),
        ]),
        const SizedBox(height: 16),
        if (servers.length < state.servers.length)
          Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(
            'Só são mostrados servidores com ligação privada confirmada.',
            style: const TextStyle(color: VigilColors.muted),
          )),
        // Machines, or search results while typing
        if (q.isNotEmpty)
          _SearchResults(
            servers: [for (final s in servers) if (s.name.toLowerCase().contains(q) || Uri.parse(s.url).host.contains(q)) s],
            onServer: widget.onServer,
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: servers.isEmpty ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween,
              children: [
                for (final s in ordered) _Tile(server: s, hero: identical(s, hero) && servers.length > 1, full: widget.full, onTap: () => widget.onServer(s)),
                _PairTile(onTap: () => widget.onSheet(NotchSheetKind.add)),
              ],
            ),
          ),
        if (servers.length > 5 && q.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('+ ${servers.length - 5} na pesquisa e na Análise', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: NotchColors.dim)),
          ),
        if (widget.full && servers.isNotEmpty) ...[const SizedBox(height: 16), _Stats(state: state)],
        const SizedBox(height: 16),
        _SearchField(controller: _query, focus: widget.searchFocus, onChanged: () => setState(() {}), onSubmit: () {
          final match = servers.where((s) => s.name.toLowerCase().contains(q)).toList();
          if (match.isNotEmpty) widget.onServer(match.first);
        }),
        const SizedBox(height: 12),
        _StatusLine(state: state, onPhone: () => widget.onSheet(NotchSheetKind.phone), onSettings: () => widget.onSheet(NotchSheetKind.settings)),
        const SizedBox(height: 12),
        const _Footer(),
      ]),
    );
  }
}

/// What a professional console shows at a glance: when the data is from, whether the phone link is up, and the
/// app version (with a pending update). Each part opens where it is managed.
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.state, required this.onPhone, required this.onSettings});
  final AppState state;
  final VoidCallback onPhone;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    String hms(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';
    final r = state.linkReceiver;
    final phone = switch (r) {
      null => 'Telemóvel: indisponível',
      final r when !r.listening => 'Telemóvel: ligação parada',
      final r when r.linkedPhones == 0 => 'Ligar telemóvel',
      final r when r.log.isNotEmpty => 'Telemóvel ligado · última entrega ${r.log.first.at.hour.toString().padLeft(2, '0')}:${r.log.first.at.minute.toString().padLeft(2, '0')}',
      _ => 'Telemóvel ligado',
    };
    final u = state.updater;
    Widget part(IconData icon, String text, {Color colour = VigilColors.muted, VoidCallback? onTap}) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 14, color: colour),
              const SizedBox(width: 6),
              Text(text, style: TextStyle(fontSize: 12, color: colour, fontWeight: FontWeight.w600)),
            ]),
          ),
        );
    return Row(children: [
      part(
        state.refreshing ? Icons.sync_rounded : Icons.schedule_rounded,
        state.refreshing ? 'A atualizar…' : (state.lastRefresh == null ? 'Ainda sem dados' : 'Atualizado às ${hms(state.lastRefresh!)}'),
        onTap: state.refreshing ? null : state.refresh,
      ),
      const SizedBox(width: 6),
      part(Icons.phone_iphone_rounded, phone, colour: r != null && r.linkedPhones > 0 ? VigilColors.ok : NotchColors.soft, onTap: onPhone),
      const Spacer(),
      ListenableBuilder(
        listenable: u,
        builder: (context, _) => part(
          u.phase == UpdatePhase.available ? Icons.system_update_alt_rounded : Icons.verified_outlined,
          u.phase == UpdatePhase.available ? 'Nova versão ${u.offer?.version}' : 'Vigil $appVersion',
          colour: u.phase == UpdatePhase.available ? VigilColors.gold : VigilColors.muted,
          onTap: onSettings,
        ),
      ),
    ]);
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => VigilGlass(radius: 12, child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 15, color: VigilColors.gold),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: NotchColors.soft)),
          ]),
        ),
      ));
}

/// One machine: rings around its picture, name, system; in Completo also the numbers and the reason.
class _Tile extends StatelessWidget {
  const _Tile({required this.server, required this.hero, required this.full, required this.onTap});
  final PairedServer server;
  final bool hero;
  final bool full;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final sum = state.summaries[server.id];
    final health = state.healthOf(server);
    final attention = health == Health.warn || health == Health.critical;
    final colour = health == Health.critical ? VigilColors.critical : VigilColors.warn;
    final ring = hero ? 196.0 : 120.0;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: hero ? 216 : 132,
          child: Padding(
            padding: EdgeInsets.only(top: hero ? 0 : 38),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ServerRings(kind: server.kind, cpu: sum?.cpu, memory: sum?.memory.percent, disk: sum?.diskPercent, size: ring),
              const SizedBox(height: 9),
              Text(server.name,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: hero ? 17 : 13, fontWeight: FontWeight.w800, color: attention ? colour : VigilColors.text)),
              const SizedBox(height: 2),
              Text(sum?.os.isNotEmpty == true ? sum!.os : hardwareKindLabel(server.kind),
                  overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: VigilColors.muted)),
              if (full) ...[
                const SizedBox(height: 4),
                if (sum != null)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    _metric(VigilColors.ok, sum.diskPercent),
                    const SizedBox(width: 8),
                    _metric(VigilColors.text, sum.memory.percent),
                    const SizedBox(width: 8),
                    _metric(VigilColors.gold, sum.cpu),
                  ]),
                const SizedBox(height: 4),
                Text(_meta(state, server, sum), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: VigilColors.muted)),
                if (attention || health == Health.unknown) ...[
                  const SizedBox(height: 4),
                  Container(
                    height: 22,
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: (health == Health.unknown ? VigilColors.muted : colour).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Text(_capitalised(reasonFor(state, server)),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: health == Health.unknown ? NotchColors.soft : colour)),
                  ),
                ],
              ],
            ]),
          ),
        ),
      ),
    );
  }

  static String _capitalised(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  /// "18 d · 1 site · VPS" (uptime · sites · machine type).
  static String _meta(AppState state, PairedServer s, Summary? sum) {
    final parts = <String>[];
    if (sum != null && sum.uptime.inDays > 0) parts.add('${sum.uptime.inDays} d');
    if (sum != null) parts.add(sum.sitesTotal == 0 ? 'sem sites' : '${sum.sitesTotal} ${sum.sitesTotal == 1 ? 'site' : 'sites'}');
    parts.add(hardwareKindLabel(s.kind));
    return parts.join(' · ');
  }

  static Widget _metric(Color c, double v) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(color: v >= 85 ? VigilColors.warn : c, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text('${v.round()}', style: const TextStyle(fontFamily: monoFamily, fontSize: 11, color: NotchColors.soft)),
      ]);
}

/// "Emparelhar": dashed circle with a QR icon (opens the add-server sheet).
class _PairTile extends StatelessWidget {
  const _PairTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: SizedBox(
            width: 96,
            child: Padding(
              padding: const EdgeInsets.only(top: 20 + 38),
              child: Column(children: [
                CustomPaint(
                  size: const Size.square(84),
                  painter: _DashedCircle(),
                  child: const SizedBox.square(dimension: 84, child: Icon(Icons.qr_code_2_rounded, size: 22, color: VigilColors.muted)),
                ),
                const SizedBox(height: 8),
                const Text('Emparelhar', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: VigilColors.muted)),
              ]),
            ),
          ),
        ),
      );
}

class _DashedCircle extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = NotchColors.strong;
    final r = size.width / 2 - 1;
    const dashes = 40;
    for (var i = 0; i < dashes; i++) {
      final a = i * 2 * 3.141592653589793 / dashes;
      canvas.drawArc(Rect.fromCircle(center: size.center(Offset.zero), radius: r), a, 3.141592653589793 / dashes, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCircle old) => false;
}

/// Fleet numbers (Completo). Only what Keel reports today: sites, warnings, contact, average CPU.
class _Stats extends StatelessWidget {
  const _Stats({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final sums = state.summaries.values.toList();
    final published = sums.fold<int>(0, (n, s) => n + s.sitesPublished);
    final total = sums.fold<int>(0, (n, s) => n + s.sitesTotal);
    final alerts = sums.fold<int>(0, (n, s) => n + s.alerts);
    final contact = state.servers.where((s) => state.healthOf(s) != Health.unknown).length;
    final cpu = sums.isEmpty ? 0 : sums.fold<double>(0, (n, s) => n + s.cpu) / sums.length;
    final ram = sums.isEmpty ? 0 : sums.fold<double>(0, (n, s) => n + s.memory.percent) / sums.length;
    final net = sums.fold<double>(0, (n, s) => n + s.rx + s.tx);
    final fullest = sums.isEmpty ? null : sums.reduce((a, b) => a.diskPercent >= b.diskPercent ? a : b);
    String rate(double b) => b >= 1e6 ? '${(b / 1e6).toStringAsFixed(1)} MB/s' : '${(b / 1e3).round()} kB/s';
    Widget cell(String value, String label, [Color? colour]) => Expanded(
          child: Column(children: [
            Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: colour ?? VigilColors.text)),
            const SizedBox(height: 3),
            Text(label, style: const TextStyle(fontSize: 11, color: VigilColors.muted)),
          ]),
        );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: const BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: NotchColors.divider))),
      child: Row(children: [
        cell('$published/$total', 'sites publicados'),
        cell('$alerts', 'alertas ativos', alerts > 0 ? VigilColors.warn : null),
        cell('$contact/${state.servers.length}', 'servidores em contacto', contact < state.servers.length ? VigilColors.warn : VigilColors.ok),
        cell('${cpu.round()} %', 'CPU média', cpu >= 85 ? VigilColors.warn : null),
        cell('${ram.round()} %', 'memória média', ram >= 85 ? VigilColors.warn : null),
        cell(fullest == null ? '—' : '${fullest.diskPercent.round()} %', fullest == null || fullest.name.isEmpty ? 'disco mais cheio' : 'disco · ${fullest.name}',
            (fullest?.diskPercent ?? 0) >= 85 ? VigilColors.warn : null),
        cell(rate(net), 'tráfego total'),
      ]),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.focus, required this.onChanged, required this.onSubmit});
  final TextEditingController controller;
  final FocusNode focus;
  final VoidCallback onChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => Container(
        height: 44,
        padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
        decoration: BoxDecoration(color: NotchColors.card, borderRadius: BorderRadius.circular(15), border: Border.all(color: NotchColors.border)),
        child: Row(children: [
          const Icon(Icons.search_rounded, size: 18, color: VigilColors.muted),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focus,
              onChanged: (_) => onChanged(),
              onSubmitted: (_) => onSubmit(),
              style: const TextStyle(fontSize: 13.5),
              decoration: const InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: 'Procurar servidor pelo nome ou endereço',
                hintStyle: TextStyle(fontSize: 13.5, color: NotchColors.dim),
              ),
            ),
          ),
          Container(
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: VigilColors.surface2, borderRadius: BorderRadius.circular(8), border: Border.all(color: VigilColors.line)),
            child: Text(Theme.of(context).platform == TargetPlatform.macOS ? '⌃⌥ V' : 'Ctrl Alt V',
                style: const TextStyle(fontFamily: monoFamily, fontSize: 11.5, color: NotchColors.soft)),
          ),
        ]),
      );
}

class _SearchResults extends StatelessWidget {
  const _SearchResults({required this.servers, required this.onServer});
  final List<PairedServer> servers;
  final ValueChanged<PairedServer> onServer;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (servers.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Text('Nenhum servidor com esse nome.', textAlign: TextAlign.center, style: TextStyle(color: VigilColors.muted)),
      );
    }
    return Column(children: [
      for (final s in servers.take(6))
        InkWell(
          onTap: () => onServer(s),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            child: Row(children: [
              ServerPhoto(s.kind, size: 34, shadow: false),
              const SizedBox(width: 12),
              Expanded(child: Text(s.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
              NotchGlyph(state.healthOf(s)),
              const SizedBox(width: 10),
              Text(reasonFor(state, s), style: const TextStyle(fontSize: 12.5, color: VigilColors.muted)),
            ]),
          ),
        ),
    ]);
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    Widget key(Color c, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(label),
        ]);
    return DefaultTextStyle(
      style: const TextStyle(fontSize: 11.5, color: VigilColors.muted),
      child: Row(children: [
        key(VigilColors.ok, 'Disco'),
        const SizedBox(width: 14),
        key(VigilColors.text, 'Memória'),
        const SizedBox(width: 14),
        key(VigilColors.gold, 'CPU'),
        const SizedBox(width: 14),
        const Expanded(
          child: Text('anéis de fora para dentro', overflow: TextOverflow.ellipsis, maxLines: 1, style: TextStyle(color: NotchColors.dim)),
        ),
        const SizedBox(width: 12),
        const Icon(Icons.shield_outlined, size: 13, color: VigilColors.ok),
        const SizedBox(width: 6),
        // Right-aligned: the key text on the left gives way (ellipsis) when space is short.
        const Text('Pedidos assinados · rede privada', maxLines: 1),
      ]),
    );
  }
}
