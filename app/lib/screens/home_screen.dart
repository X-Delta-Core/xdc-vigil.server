// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:115912c07a60441a - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/models.dart';
import '../desktop/notch_shell.dart' show reasonFor;
import '../theme.dart';
import '../ui/charts.dart';
import '../ui/glass.dart';
import '../update/update_banner.dart';
import '../widgets/device_image.dart';
import '../widgets/private_network.dart';
import '../widgets/rings.dart';
import 'alerts_screen.dart';
import 'computers_screen.dart';
import 'desktop_code_screen.dart';
import 'pair_screen.dart';
import 'scanner_screen.dart';
import 'server_screen.dart';
import 'settings_screen.dart';

/// Home (Liquid Glass): Frota, Alertas and Definições. A floating glass tab bar on phones, a glass side rail on
/// tablets and wide windows. With no server yet it is the first-run welcome instead.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (!state.loaded) return const _Loading();
    if (state.servers.isEmpty) return const Scaffold(body: GlassBackdrop(child: _Welcome()));
    final alerts = state.summaries.values.fold<int>(0, (n, s) => n + s.alerts);
    final items = [
      (Icons.adjust_rounded, 'Frota', 0),
      (Icons.notifications_none_rounded, 'Alertas', alerts),
      (Icons.settings_outlined, 'Definições', 0),
    ];
    final wide = VigilWidth.of(context) != VigilWidth.phone;
    final pages = IndexedStack(index: _tab, children: const [_FleetTab(), AlertsTab(), SettingsScreen()]);
    return Scaffold(
      extendBody: true,
      backgroundColor: VigilTone.of(context).bgBottom,
      body: GlassBackdrop(
        child: wide
            ? Row(children: [
                SafeArea(right: false, child: Padding(padding: const EdgeInsets.fromLTRB(16, 16, 0, 16), child: _Rail(selected: _tab, onSelect: (i) => setState(() => _tab = i), items: items))),
                Expanded(child: pages),
              ])
            : pages,
      ),
      bottomNavigationBar: wide ? null : _TabBar(selected: _tab, onSelect: (i) => setState(() => _tab = i), items: items),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: GlassBackdrop(
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const VigilMark(size: 64),
              const SizedBox(height: 22),
              SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: VigilTone.of(context).accent)),
            ]),
          ),
        ),
      );
}

/// Floating glass tab bar: icons 22, labels 11, the selected tab on a lit glass pill. Each tab is at least
/// 56 dp tall.
class _TabBar extends StatelessWidget {
  const _TabBar({required this.selected, required this.onSelect, required this.items});
  final int selected;
  final ValueChanged<int> onSelect;
  final List<(IconData, String, int)> items;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: GlassSurface(
        radius: 32,
        strong: true,
        padding: const EdgeInsets.all(5),
        child: Row(children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: Pressable(
                onTap: () => onSelect(i),
                selected: i == selected,
                label: items[i].$3 > 0 ? '${items[i].$2}, ${items[i].$3} ativos' : items[i].$2,
                radius: 26,
                minSize: 56,
                child: AnimatedContainer(
                  duration: reducedMotion(context) ? Duration.zero : const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    color: i == selected ? t.accent.withValues(alpha: t.isDark ? .2 : .16) : Colors.transparent,
                    border: i == selected ? Border.all(color: t.accent.withValues(alpha: .45)) : null,
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                    Badge(
                      isLabelVisible: items[i].$3 > 0,
                      backgroundColor: t.warn,
                      textColor: t.isDark ? Colors.black : Colors.white,
                      label: Text('${items[i].$3}'),
                      child: Icon(items[i].$1, size: 22, color: i == selected ? t.accent : t.muted),
                    ),
                    const SizedBox(height: 3),
                    Text(items[i].$2, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: i == selected ? t.accent : t.muted)),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Side rail for tablets and desktop windows.
class _Rail extends StatelessWidget {
  const _Rail({required this.selected, required this.onSelect, required this.items});
  final int selected;
  final ValueChanged<int> onSelect;
  final List<(IconData, String, int)> items;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    return GlassSurface(
      radius: 30,
      strong: true,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      child: SizedBox(
        width: 84,
        child: Column(children: [
          const VigilMark(size: 40),
          const SizedBox(height: 18),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Pressable(
                onTap: () => onSelect(i),
                selected: i == selected,
                label: items[i].$3 > 0 ? '${items[i].$2}, ${items[i].$3} ativos' : items[i].$2,
                radius: 20,
                minSize: 64,
                child: Container(
                  height: 64,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: i == selected ? t.accent.withValues(alpha: .18) : Colors.transparent),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Badge(
                      isLabelVisible: items[i].$3 > 0,
                      backgroundColor: t.warn,
                      textColor: t.isDark ? Colors.black : Colors.white,
                      label: Text('${items[i].$3}'),
                      child: Icon(items[i].$1, size: 22, color: i == selected ? t.accent : t.muted),
                    ),
                    const SizedBox(height: 3),
                    Text(items[i].$2, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: i == selected ? t.accent : t.muted)),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Starts the right add flow: phones scan Keel's QR code, computers paste the code copied from Keel.
/// [networkChecked]: the private-network checklist was already shown (the welcome screen has it as a step).
Future<void> startAddServer(BuildContext context, {bool networkChecked = false}) async {
  final nav = Navigator.of(context);
  // Keel only answers over a private network: check that first, before any QR code or code is used.
  if (!networkChecked && !await confirmPrivateNetwork(context)) return;
  if (!isPhone) {
    await nav.push(darkRoute<void>(const DesktopCodeScreen()));
    return;
  }
  final uri = await nav.push<String>(darkRoute<String>(
    const ScannerScreen(
      prefix: 'vigil://pair?',
      step: 'Passo 1 de 3',
      title: 'Leia o QR code do Keel',
      hint: 'No servidor, abra o Keel em Definições › Vigil › Emparelhar dispositivo.',
    ),
  ));
  if (uri != null) await nav.push(darkRoute<void>(PairScreen(uri: uri)));
}

/// First run: what Vigil is, then two steps (private network, add a server).
class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, box) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: (box.maxHeight - 52).clamp(0, double.infinity)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Align(alignment: Alignment.centerLeft, child: VigilMark(size: 64)),
                  const SizedBox(height: 18),
                  const Eyebrow('XDC Vigil'),
                  const SizedBox(height: 8),
                  Text.rich(
                    TextSpan(children: [
                      const TextSpan(text: 'Os seus servidores, '),
                      TextSpan(text: 'sempre à vista.', style: TextStyle(fontFamily: 'serif', fontStyle: FontStyle.italic, fontWeight: FontWeight.w500, color: t.accent)),
                    ]),
                    style: VigilType.largeTitle.copyWith(fontSize: 30, color: t.text),
                  ),
                  const SizedBox(height: 10),
                  const Muted('Os anéis mostram disco, memória e CPU de cada máquina; o Vigil avisa quando alguma precisa de si.'),
                  const SizedBox(height: 24),
                  SpringIn(
                    child: _WelcomeStep(
                      number: 1,
                      title: 'Ligue a rede privada',
                      text: 'O Keel só responde ao Vigil pela rede privada do servidor. Recomendado: Tailscale neste telemóvel e no servidor, com a mesma conta. Também serve outra VPN ou a mesma rede local.',
                      action: GlassButton(label: 'Abrir ou instalar o Tailscale', icon: Icons.open_in_new_rounded, compact: true, onTap: openTailscale),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const SpringIn(
                    index: 1,
                    child: _WelcomeStep(
                      number: 2,
                      title: 'Adicione um servidor',
                      text: 'No Keel, abra Definições › Vigil › Emparelhar dispositivo e leia o QR code com este telemóvel. Por segurança, não é possível escrever um endereço à mão.',
                    ),
                  ),
                  const SizedBox(height: 18),
                  const InfoPanel(
                    icon: Icons.shield_outlined,
                    text: 'A chave deste telemóvel é criada aqui e guardada no cofre do sistema. O emparelhamento só termina depois de confirmado no próprio Keel.',
                  ),
                  const SizedBox(height: 16),
                  GlassButton(label: 'Adicionar servidor', icon: Icons.qr_code_scanner_rounded, primary: true, onTap: () => startAddServer(context, networkChecked: true)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep({required this.number, required this.title, required this.text, this.action});
  final int number;
  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    return GlassCard(
      label: 'Passo $number: $title. $text',
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: t.accent, width: 1.6)),
          child: Text('$number', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: t.accent)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: VigilType.headline.copyWith(color: t.text)),
            const SizedBox(height: 4),
            Text(text, style: VigilType.callout.copyWith(color: t.textSoft)),
            if (action != null) ...[const SizedBox(height: 12), Align(alignment: Alignment.centerLeft, child: action!)],
          ]),
        ),
      ]),
    );
  }
}

enum _Filter { all, attention, offline }

/// Fleet tab: header, the fleet in one sentence, search and filters, then one glass card per server.
class _FleetTab extends StatefulWidget {
  const _FleetTab();

  @override
  State<_FleetTab> createState() => _FleetTabState();
}

class _FleetTabState extends State<_FleetTab> {
  String _query = '';
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final state = AppScope.of(context);
    const rank = {Health.critical: 3, Health.warn: 2, Health.unknown: 1, Health.ok: 0};
    final all = [...state.servers]..sort((a, b) => rank[state.healthOf(b)]!.compareTo(rank[state.healthOf(a)]!));
    bool attention(PairedServer s) => state.healthOf(s) == Health.critical || state.healthOf(s) == Health.warn;
    bool offline(PairedServer s) => state.healthOf(s) == Health.unknown;
    final matches = [
      for (final s in all)
        if ((s.name.toLowerCase().contains(_query) || (Uri.tryParse(s.url)?.host.toLowerCase().contains(_query) ?? false)) &&
            switch (_filter) { _Filter.all => true, _Filter.attention => attention(s), _Filter.offline => offline(s) })
          s,
    ];
    final waiting = state.servers.isNotEmpty && state.summaries.isEmpty && state.errors.isEmpty;
    final allDown = state.servers.isNotEmpty && state.visibleServers.isEmpty && !waiting;
    final anyOffNetwork = state.servers.any(state.offPrivateNetwork);
    final width = VigilWidth.of(context);
    final cols = width == VigilWidth.desktop ? 3 : (width == VigilWidth.tablet ? 2 : 1);
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: t.accent,
        onRefresh: state.refresh,
        child: LayoutBuilder(builder: (context, box) {
          const gap = 12.0;
          final pad = box.maxWidth >= 700 ? 28.0 : 18.0;
          final cardW = (box.maxWidth - pad * 2 - gap * (cols - 1)) / cols;
          return ListView(
            key: const Key('fleet-list'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(pad, 14, pad, 120),
            children: [
              Row(children: [
                if (width == VigilWidth.phone) ...[const VigilMark(size: 40), const SizedBox(width: 10)],
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Semantics(header: true, child: Text('Frota', style: VigilType.largeTitle.copyWith(color: t.text))),
                    Text('${state.visibleServers.length} ${state.visibleServers.length == 1 ? 'servidor' : 'servidores'}${state.lastRefresh == null ? '' : ' · atualizado às ${TimeOfDay.fromDateTime(state.lastRefresh!).format(context)}'}',
                        style: VigilType.caption.copyWith(color: t.muted)),
                  ]),
                ),
                GlassIconButton(icon: state.refreshing ? Icons.sync_rounded : Icons.refresh_rounded, tooltip: 'Atualizar agora', onTap: state.refreshing ? null : state.refresh),
                const SizedBox(width: 8),
                GlassIconButton(icon: Icons.qr_code_scanner_rounded, tooltip: 'Adicionar servidor', accent: true, onTap: () => startAddServer(context)),
              ]),
              const SizedBox(height: 16),
              UpdateBanner(updater: state.updater),
              if (state.visibleServers.isNotEmpty) ...[
                SpringIn(child: _Overview(state: state)),
                const SizedBox(height: 16),
              ],
              if (waiting)
                Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Row(children: [
                    SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: t.accent)),
                    const SizedBox(width: 12),
                    Text('A ligar aos servidores…', style: VigilType.callout.copyWith(color: t.muted)),
                  ]),
                )
              else if (allDown) ...[
                if (anyOffNetwork)
                  PrivateNetworkNotice(state.core.networkKind(state.servers.first.url))
                else
                  const InfoPanel(icon: Icons.cloud_off_outlined, text: 'Nenhum servidor respondeu. Confirme a ligação à rede privada e puxe para baixo para tentar de novo.'),
                const SizedBox(height: 16),
              ],
              if (state.servers.length > 1 || _query.isNotEmpty) ...[
                _Search(onChanged: (v) => setState(() => _query = v.trim().toLowerCase())),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    GlassChip(label: 'Todos', count: all.length, selected: _filter == _Filter.all, onTap: () => setState(() => _filter = _Filter.all)),
                    const SizedBox(width: 8),
                    GlassChip(label: 'Atenção', count: all.where(attention).length, selected: _filter == _Filter.attention, onTap: () => setState(() => _filter = _Filter.attention)),
                    const SizedBox(width: 8),
                    GlassChip(label: 'Sem contacto', count: all.where(offline).length, selected: _filter == _Filter.offline, onTap: () => setState(() => _filter = _Filter.offline)),
                  ]),
                ),
                const SizedBox(height: 14),
              ],
              if (matches.isEmpty && (_query.isNotEmpty || _filter != _Filter.all))
                const EmptyNote(icon: Icons.search_off_rounded, title: 'Nenhum servidor corresponde', text: 'Mude a pesquisa ou o filtro.')
              else
                Wrap(spacing: gap, runSpacing: gap, children: [
                  for (var i = 0; i < matches.length; i++) SizedBox(width: cardW, child: SpringIn(index: i, child: ServerCard(server: matches[i]))),
                ]),
              const SizedBox(height: 14),
              GlassButton(label: 'Emparelhar servidor', icon: Icons.qr_code_scanner_rounded, onTap: () => startAddServer(context)),
              if (isPhone) ...[
                const SizedBox(height: 14),
                _RowLink(
                  icon: Icons.laptop_mac_outlined,
                  title: switch (state.phoneLink?.computers.length ?? 0) {
                    0 => 'Ver também no computador',
                    1 => 'Computador ligado',
                    final n => '$n computadores ligados',
                  },
                  subtitle: (state.phoneLink?.computers.isEmpty ?? true) ? 'Ligue-o uma vez: estes servidores aparecem lá sozinhos' : state.phoneLink!.summaryOf(state.phoneLink!.computers.first),
                  onTap: () => Navigator.of(context).push(darkRoute<void>(const ComputersScreen())),
                ),
              ],
            ],
          );
        }),
      ),
    );
  }
}

class _Search extends StatelessWidget {
  const _Search({required this.onChanged});
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    return GlassSurface(
      radius: 26,
      shadow: false,
      child: SizedBox(
        height: 52,
        child: Row(children: [
          const SizedBox(width: 18),
          Icon(Icons.search_rounded, size: 20, color: t.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              textField: true,
              label: 'Procurar servidores',
              child: TextField(
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: VigilType.body.copyWith(color: t.text),
                cursorColor: t.accent,
                decoration: InputDecoration(isCollapsed: true, border: InputBorder.none, hintText: 'Procurar servidores', hintStyle: VigilType.body.copyWith(color: t.muted)),
              ),
            ),
          ),
          const SizedBox(width: 16),
        ]),
      ),
    );
  }
}

/// "Tudo bem em 4 máquinas." / "Tudo bem, exceto api com disco 86 %." plus the fleet numbers.
class _Overview extends StatelessWidget {
  const _Overview({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final attention = state.servers.where((s) => state.healthOf(s) == Health.warn || state.healthOf(s) == Health.critical).toList();
    final silent = state.servers.where((s) => state.healthOf(s) == Health.unknown && state.errors.containsKey(s.id)).toList();
    final sums = state.summaries.values;
    final published = sums.fold<int>(0, (n, s) => n + s.sitesPublished);
    final total = sums.fold<int>(0, (n, s) => n + s.sitesTotal);
    final contact = state.servers.where((s) => state.healthOf(s) != Health.unknown).length;
    final alerts = sums.fold<int>(0, (n, s) => n + s.alerts);
    final worst = state.servers.any((s) => state.healthOf(s) == Health.critical) ? Health.critical : (attention.isNotEmpty ? Health.warn : (silent.isNotEmpty ? Health.unknown : Health.ok));
    final style = VigilType.headline.copyWith(fontSize: 18, color: t.text);
    Widget sentence;
    if (attention.isEmpty && silent.isEmpty) {
      final n = state.servers.length;
      sentence = Text('Tudo bem em $n ${n == 1 ? 'máquina' : 'máquinas'}.', style: style);
    } else {
      final list = attention.isEmpty ? silent : attention;
      final spans = <InlineSpan>[TextSpan(text: attention.isEmpty ? 'Sem contacto com ' : 'Tudo bem, exceto ')];
      for (var i = 0; i < list.length && i < 2; i++) {
        final s = list[i];
        if (i > 0) spans.add(const TextSpan(text: ' e '));
        spans.add(TextSpan(text: s.name, style: TextStyle(color: t.health(state.healthOf(s)), fontWeight: FontWeight.w900)));
        if (attention.isNotEmpty) spans.add(TextSpan(text: ' com ${reasonFor(state, s)}'));
      }
      if (list.length > 2) spans.add(TextSpan(text: ' e mais ${list.length - 2}'));
      spans.add(const TextSpan(text: '.'));
      sentence = Text.rich(TextSpan(children: spans), style: style);
    }
    Widget stat(String v, String label, [Color? c]) => Expanded(
          child: Column(children: [
            Text(v, style: VigilType.title.copyWith(fontSize: 20, color: c ?? t.text)),
            const SizedBox(height: 2),
            Text(label, textAlign: TextAlign.center, style: VigilType.caption.copyWith(color: t.muted)),
          ]),
        );
    return GlassCard(
      strong: true,
      tint: worst == Health.ok ? null : t.health(worst),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          StatusBadge(health: worst, label: switch (worst) { Health.ok => 'Tudo em ordem', Health.warn => 'Atenção', Health.critical => 'Crítico', Health.unknown => 'Sem contacto' }),
        ]),
        const SizedBox(height: 10),
        sentence,
        const SizedBox(height: 14),
        Row(children: [
          stat('$published/$total', 'sites publicados'),
          stat('$alerts', 'alertas ativos', alerts > 0 ? t.warn : null),
          stat('$contact/${state.servers.length}', 'em contacto', contact < state.servers.length ? t.warn : t.ok),
        ]),
      ]),
    );
  }
}

class _RowLink extends StatelessWidget {
  const _RowLink({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    return GlassCard(
      onTap: onTap,
      label: '$title. $subtitle',
      child: Row(children: [
        Icon(icon, color: t.accent),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: VigilType.callout.copyWith(color: t.text, fontWeight: FontWeight.w800)),
            Text(subtitle, style: VigilType.caption.copyWith(color: t.muted)),
          ]),
        ),
        Icon(Icons.chevron_right_rounded, color: t.muted),
      ]),
    );
  }
}

/// One server: rings around its picture, name, health, reason and the three numbers with a CPU trend.
class ServerCard extends StatelessWidget {
  const ServerCard({super.key, required this.server});
  final PairedServer server;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final state = AppScope.of(context);
    final summary = state.summaries[server.id];
    final health = state.healthOf(server);
    final error = state.errors[server.id];
    final off = state.offPrivateNetwork(server);
    final reason = reasonFor(state, server);
    return GlassCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ServerScreen(server: server))),
      label: '${server.name}, ${switch (health) { Health.ok => 'tudo bem', Health.warn => 'atenção', Health.critical => 'crítico', Health.unknown => 'sem contacto' }}, $reason',
      tint: health == Health.critical || health == Health.warn ? t.health(health) : null,
      child: Row(children: [
        ServerRings(kind: server.kind, cpu: summary?.cpu, memory: summary?.memory.percent, disk: summary?.diskPercent, size: 96),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              StatusDot(health),
              const SizedBox(width: 8),
              Expanded(child: Text(server.name, overflow: TextOverflow.ellipsis, style: VigilType.headline.copyWith(color: t.text, fontWeight: FontWeight.w800))),
              Icon(Icons.chevron_right_rounded, color: t.muted),
            ]),
            const SizedBox(height: 2),
            Text(hardwareLine(server.hardware), maxLines: 1, overflow: TextOverflow.ellipsis, style: VigilType.caption.copyWith(color: t.muted)),
            const SizedBox(height: 8),
            if (off)
              Row(children: [
                Icon(Icons.vpn_lock_outlined, size: 14, color: t.warn),
                const SizedBox(width: 6),
                Flexible(child: Text('Fora da rede privada: ligue o Tailscale ou a VPN', style: VigilType.caption.copyWith(color: t.warn))),
              ])
            else if (summary != null) ...[
              Wrap(spacing: 12, runSpacing: 2, children: [
                _mini(t, 'CPU', summary.cpu, t.accent),
                _mini(t, 'RAM', summary.memory.percent, t.info),
                _mini(t, 'Disco', summary.diskPercent, t.ok),
              ]),
              if (summary.history.length > 1) ...[const SizedBox(height: 6), Sparkline(values: [for (final p in summary.history) p.cpu], colour: t.accent, height: 22)],
              if (health != Health.ok) Padding(padding: const EdgeInsets.only(top: 6), child: Text(reason[0].toUpperCase() + reason.substring(1), style: VigilType.caption.copyWith(color: t.health(health), fontWeight: FontWeight.w800))),
            ] else
              Text(error == null ? 'A ligar…' : 'Sem contacto', style: VigilType.caption.copyWith(color: t.muted)),
          ]),
        ),
      ]),
    );
  }

  static Widget _mini(VigilTone t, String label, double v, Color c) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: v >= 85 ? t.warn : c, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text('$label ${v.round()}', style: VigilType.mono.copyWith(color: t.textSoft)),
      ]);
}
