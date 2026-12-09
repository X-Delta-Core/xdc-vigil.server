// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:115912c07a60441a - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../desktop/notch_shell.dart' show reasonFor;
import '../core/models.dart';
import '../theme.dart';
import '../update/update_banner.dart';
import '../widgets/device_image.dart';
import '../widgets/private_network.dart';
import '../widgets/rings.dart';
import 'computers_screen.dart';
import 'desktop_code_screen.dart';
import 'pair_screen.dart';
import 'scanner_screen.dart';
import 'alerts_screen.dart';
import 'server_screen.dart';
import 'settings_screen.dart';

/// Phone home (canvas Mobile-Servers): Frota, Alertas and Definições in a bottom tab bar. With no server yet
/// it is the first-run welcome instead (logo, private network, add a server).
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
    final empty = state.servers.isEmpty;
    if (empty) return const Scaffold(backgroundColor: VigilColors.background, body: _Welcome());
    final alerts = state.summaries.values.fold<int>(0, (n, s) => n + s.alerts);
    return Scaffold(
      backgroundColor: _tab == 0 ? NotchBlack.colour : VigilColors.background,
      body: IndexedStack(index: _tab, children: const [_FleetTab(), AlertsTab(), SettingsScreen()]),
      bottomNavigationBar: _TabBar(
        selected: _tab,
        onSelect: (i) => setState(() => _tab = i),
        items: [
          (Icons.adjust_rounded, 'Frota', 0),
          (Icons.notifications_none_rounded, 'Alertas', alerts),
          (Icons.settings_outlined, 'Definições', 0),
        ],
      ),
    );
  }
}

/// The fleet screen's black (canvas: the phone fleet sits on #000, the other screens on #07090A).
abstract final class NotchBlack {
  static const colour = Color(0xFF000000);
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: VigilColors.background,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            VigilMark(size: 64),
            SizedBox(height: 22),
            SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: VigilColors.gold)),
          ]),
        ),
      );
}

/// Bottom tab bar (canvas: 1 px top border, icons 22, labels 11, the active tab in gold). Each tab is at
/// least 56 dp tall and a third of the width.
class _TabBar extends StatelessWidget {
  const _TabBar({required this.selected, required this.onSelect, required this.items});
  final int selected;
  final ValueChanged<int> onSelect;
  final List<(IconData, String, int)> items;

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: Color(0xF50A0D0F),
          border: Border(top: BorderSide(color: Color(0xFF14191C))),
        ),
        child: SafeArea(
          top: false,
          child: Row(children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == selected,
                  label: items[i].$3 > 0 ? '${items[i].$2}, ${items[i].$3} ativos' : items[i].$2,
                  child: InkWell(
                    onTap: () => onSelect(i),
                    child: SizedBox(
                      height: 60,
                      child: ExcludeSemantics(
                        child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                          Badge(
                            isLabelVisible: items[i].$3 > 0,
                            backgroundColor: VigilColors.warn,
                            textColor: VigilColors.goldInk,
                            label: Text('${items[i].$3}'),
                            child: Icon(items[i].$1, size: 22, color: i == selected ? VigilColors.gold : VigilColors.muted),
                          ),
                          const SizedBox(height: 4),
                          Text(items[i].$2,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: i == selected ? FontWeight.w700 : FontWeight.w600,
                                color: i == selected ? VigilColors.gold : VigilColors.muted,
                              )),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      );
}

/// Starts the right add flow: phones scan Keel's QR code, computers paste the code copied from Keel.
/// [networkChecked]: the private-network checklist was already shown (the welcome screen has it as a step).
Future<void> startAddServer(BuildContext context, {bool networkChecked = false}) async {
  final nav = Navigator.of(context);
  // Keel only answers over a private network: check that first, before any QR code or code is used.
  if (!networkChecked && !await confirmPrivateNetwork(context)) return;
  if (!isPhone) {
    await nav.push(MaterialPageRoute<void>(builder: (_) => const DesktopCodeScreen()));
    return;
  }
  final uri = await nav.push<String>(MaterialPageRoute(
    builder: (_) => const ScannerScreen(
      prefix: 'vigil://pair?',
      step: 'Passo 1 de 3',
      title: 'Leia o QR code do Keel',
      hint: 'No servidor, abra o Keel em Definições › Vigil › Emparelhar dispositivo.',
    ),
  ));
  if (uri != null) await nav.push(MaterialPageRoute<void>(builder: (_) => PairScreen(uri: uri)));
}

/// First run: what Vigil is, then two steps (private network, add a server).
class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: (box.maxHeight - 52).clamp(0, double.infinity)),
            child: IntrinsicHeight(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Align(alignment: Alignment.centerLeft, child: VigilMark(size: 64)),
                const SizedBox(height: 18),
                const Eyebrow('XDC Vigil'),
                const SizedBox(height: 8),
                Text.rich(
                  const TextSpan(children: [
                    TextSpan(text: 'Os seus servidores, '),
                    TextSpan(
                      text: 'sempre à vista.',
                      style: TextStyle(fontFamily: 'serif', fontStyle: FontStyle.italic, fontWeight: FontWeight.w500, color: VigilColors.gold),
                    ),
                  ]),
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.9, height: 1.15),
                ),
                const SizedBox(height: 10),
                const Muted('Os anéis mostram disco, memória e CPU de cada máquina; o Vigil avisa quando alguma precisa de si.'),
                const SizedBox(height: 26),
                _WelcomeStep(
                  number: 1,
                  title: 'Ligue a rede privada',
                  text: 'O Keel só responde ao Vigil pela rede privada do servidor. Recomendado: Tailscale neste telemóvel e no servidor, com a mesma conta. Também serve outra VPN ou a mesma rede local.',
                  action: OutlinedButton.icon(
                    onPressed: openTailscale,
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('Abrir ou instalar o Tailscale'),
                  ),
                ),
                const SizedBox(height: 12),
                const _WelcomeStep(
                  number: 2,
                  title: 'Adicione um servidor',
                  text: 'No Keel, abra Definições › Vigil › Emparelhar dispositivo e leia o QR code com este telemóvel. Por segurança, não é possível escrever um endereço à mão.',
                ),
                const Spacer(),
                const SizedBox(height: 22),
                const InfoPanel(
                  icon: Icons.shield_outlined,
                  text: 'A chave deste telemóvel é criada aqui e guardada no cofre do sistema. O emparelhamento só termina depois de confirmado no próprio Keel.',
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => startAddServer(context, networkChecked: true),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: const Text('Adicionar servidor'),
                ),
              ]),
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
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: VigilColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: VigilColors.line)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: VigilColors.gold, width: 1.4)),
            child: Text('$number', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: VigilColors.gold)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(text, style: const TextStyle(fontSize: 13, color: Color(0xFFC6CCC8), height: 1.45)),
              if (action != null) ...[const SizedBox(height: 12), Align(alignment: Alignment.centerLeft, child: action!)],
            ]),
          ),
        ]),
      );
}

/// 48 dp square icon button (canvas: 44 px, radius 12, surface fill, 1 px border; raised to 48 for touch).
class _SquareButton extends StatelessWidget {
  const _SquareButton({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          label: tooltip,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: VigilColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: VigilColors.line)),
              child: Icon(icon, size: 20, color: VigilColors.gold),
            ),
          ),
        ),
      );
}

/// Fleet tab: greeting, "Frota", the sentence, the rings, then servers known from other devices.
class _FleetTab extends StatefulWidget {
  const _FleetTab();

  @override
  State<_FleetTab> createState() => _FleetTabState();
}

class _FleetTabState extends State<_FleetTab> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final rank = {Health.critical: 3, Health.warn: 2, Health.unknown: 1, Health.ok: 0};
    final sorted = [...state.servers]..sort((a, b) => rank[state.healthOf(b)]!.compareTo(rank[state.healthOf(a)]!));
    final matches = sorted.where((s) =>
        s.name.toLowerCase().contains(_query) || (Uri.tryParse(s.url)?.host.toLowerCase().contains(_query) ?? false));
    final waiting = state.servers.isNotEmpty && state.summaries.isEmpty && state.errors.isEmpty;
    final allDown = state.servers.isNotEmpty && state.servers.every((s) => state.errors.containsKey(s.id));
    final anyOffNetwork = state.servers.any(state.offPrivateNetwork);
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: VigilColors.gold,
        onRefresh: state.refresh,
        child: ListView(
          key: const Key('fleet-list'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            Row(children: [
              const VigilMark(size: 41),
              const SizedBox(width: 9),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Frota', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1, height: 1.1)),
                  Muted('${sorted.length} ${sorted.length == 1 ? 'servidor' : 'servidores'}', size: 12),
                ]),
              ),
              _SquareButton(icon: Icons.qr_code_scanner_rounded, tooltip: 'Adicionar servidor', onTap: () => startAddServer(context)),
            ]),
            const SizedBox(height: 18),
            UpdateBanner(updater: state.updater),
            if (state.servers.isNotEmpty) ...[
              _Sentence(state: state),
              const SizedBox(height: 18),
            ],
            if (waiting)
              const Padding(
                padding: EdgeInsets.only(bottom: 18),
                child: Row(children: [
                  SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: VigilColors.gold)),
                  SizedBox(width: 12),
                  Text('A ligar aos servidores…', style: TextStyle(fontSize: 13.5, color: VigilColors.muted)),
                ]),
              )
            else if (allDown) ...[
              if (anyOffNetwork)
                PrivateNetworkNotice(state.core.networkKind(state.servers.first.url))
              else
                const InfoPanel(
                  icon: Icons.cloud_off_outlined,
                  color: VigilColors.warn,
                  text: 'Nenhum servidor respondeu. Confirme a ligação à rede privada e puxe para baixo para tentar de novo.',
                ),
              const SizedBox(height: 18),
            ],
            if (sorted.length > 1 || _query.isNotEmpty) ...[
              TextField(
                onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  labelText: 'Procurar servidores',
                  prefixIcon: Icon(Icons.search_rounded, size: 20),
                  filled: true,
                  fillColor: VigilColors.surface,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(15)),
                    borderSide: BorderSide(color: VigilColors.line2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(15)),
                    borderSide: BorderSide(color: VigilColors.gold),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (_query.isEmpty)
              _FleetRings(sorted: sorted)
            else if (matches.isEmpty)
              const Muted('Nenhum servidor corresponde à pesquisa.')
            else
              for (final s in matches)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: StatusDot(state.healthOf(s), size: 9),
                  title: Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(Uri.tryParse(s.url)?.host ?? ''),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ServerScreen(server: s))),
                ),
            const SizedBox(height: 14),
            _AddTile(onTap: () => startAddServer(context)),
            if (isPhone) ...[
              const SizedBox(height: 14),
              _RowLink(
                icon: Icons.laptop_mac_outlined,
                title: switch (state.phoneLink?.computers.length ?? 0) {
                  0 => 'Ver também no computador',
                  1 => 'Computador ligado',
                  final n => '$n computadores ligados',
                },
                subtitle: (state.phoneLink?.computers.isEmpty ?? true)
                    ? 'Ligue-o uma vez: estes servidores aparecem lá sozinhos'
                    : state.phoneLink!.summaryOf(state.phoneLink!.computers.first),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ComputersScreen())),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Tudo bem, exceto api-eu-01 com disco 86 %." (canvas: 17/700, the names in their state colour).
class _Sentence extends StatelessWidget {
  const _Sentence({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final attention = state.servers.where((s) => state.healthOf(s) == Health.warn || state.healthOf(s) == Health.critical).toList();
    final silent = state.servers.where((s) => state.healthOf(s) == Health.unknown && state.errors.containsKey(s.id)).toList();
    const style = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.4);
    if (attention.isEmpty && silent.isEmpty) {
      final n = state.servers.length;
      return Text('Tudo bem em $n ${n == 1 ? 'máquina' : 'máquinas'}.', style: style);
    }
    final spans = <InlineSpan>[TextSpan(text: attention.isEmpty ? 'Sem contacto com ' : 'Tudo bem, exceto ')];
    final list = attention.isEmpty ? silent : attention;
    for (var i = 0; i < list.length && i < 2; i++) {
      final s = list[i];
      if (i > 0) spans.add(const TextSpan(text: ' e '));
      spans.add(TextSpan(text: s.name, style: TextStyle(color: state.healthOf(s) == Health.critical ? VigilColors.critical : (attention.isEmpty ? VigilColors.muted : VigilColors.warn))));
      if (attention.isNotEmpty) spans.add(TextSpan(text: ' com ${reasonFor(state, s)}'));
    }
    if (list.length > 2) spans.add(TextSpan(text: ' e mais ${list.length - 2}'));
    spans.add(const TextSpan(text: '.'));
    return Text.rich(TextSpan(children: spans), style: style);
  }
}

class _RowLink extends StatelessWidget {
  const _RowLink({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: const Color(0xFF0B0E10), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF1A2024))),
          child: Row(children: [
            Icon(icon, color: VigilColors.gold),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: VigilColors.muted)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: VigilColors.muted),
          ]),
        ),
      );
}

/// Phone fleet (canvas Mobile-Servers): hero ring for the machine needing attention, the rest in a 3-column
/// grid of rings, then the fleet numbers.
class _FleetRings extends StatelessWidget {
  const _FleetRings({required this.sorted});
  final List<PairedServer> sorted;

  void _open(BuildContext context, PairedServer s) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ServerScreen(server: s)));

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (sorted.isEmpty) return const SizedBox.shrink();
    final hero = sorted.first;
    final rest = sorted.skip(1).toList();
    final sum = state.summaries[hero.id];
    final h = state.healthOf(hero);
    final attention = h == Health.warn || h == Health.critical;
    Widget metric(Color c, String label, double v) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: v >= 85 ? VigilColors.warn : c, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text('$label ${v.round()}', style: const TextStyle(fontFamily: monoFamily, fontSize: 12, color: Color(0xFFC6CCC8))),
        ]);
    final sums = state.summaries.values;
    final published = sums.fold<int>(0, (n, s) => n + s.sitesPublished);
    final total = sums.fold<int>(0, (n, s) => n + s.sitesTotal);
    final contact = state.servers.where((s) => state.healthOf(s) != Health.unknown).length;
    final alerts = sums.fold<int>(0, (n, s) => n + s.alerts);
    Widget stat(String v, String label, [Color? c]) => Expanded(
          child: Column(children: [
            Text(v, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c ?? VigilColors.text)),
            const SizedBox(height: 2),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: VigilColors.muted)),
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GestureDetector(
        onTap: () => _open(context, hero),
        child: Column(children: [
          ServerRings(kind: hero.kind, cpu: sum?.cpu, memory: sum?.memory.percent, disk: sum?.diskPercent, size: 196),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            StatusDot(h),
            const SizedBox(width: 8),
            Flexible(
              child: Text(hero.name,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: attention ? healthColor(h) : VigilColors.text)),
            ),
          ]),
          const SizedBox(height: 6),
          if (state.offPrivateNetwork(hero))
            const Text('Fora da rede privada: ligue o Tailscale ou a VPN', style: TextStyle(fontSize: 12, color: VigilColors.warn))
          else if (sum != null)
            Wrap(spacing: 12, alignment: WrapAlignment.center, children: [
              metric(VigilColors.ok, 'Disco', sum.diskPercent),
              metric(VigilColors.text, 'RAM', sum.memory.percent),
              metric(VigilColors.gold, 'CPU', sum.cpu),
            ])
          else
            Text(state.errors.containsKey(hero.id) ? 'Sem contacto' : 'A ligar…', style: const TextStyle(fontSize: 12, color: VigilColors.muted)),
        ]),
      ),
      if (rest.isNotEmpty) ...[
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          // Taller cells on narrow phones (360 dp): the ring, the gap and the name must fit.
          childAspectRatio: MediaQuery.sizeOf(context).width < 380 ? 0.74 : 0.82,
          children: [
            for (final s in rest)
              InkWell(
                onTap: () => _open(context, s),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(6, 14, 6, 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B0E10),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF1A2024)),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    ServerRings(
                      kind: s.kind,
                      cpu: state.summaries[s.id]?.cpu,
                      memory: state.summaries[s.id]?.memory.percent,
                      disk: state.summaries[s.id]?.diskPercent,
                      size: 74,
                    ),
                    const SizedBox(height: 8),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      StatusDot(state.healthOf(s), size: 6),
                      const SizedBox(width: 6),
                      Flexible(child: Text(s.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700))),
                    ]),
                  ]),
                ),
              ),
          ],
        ),
      ],
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        decoration: const BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: Color(0xFF14191C)))),
        child: Row(children: [
          stat('$published/$total', 'sites publicados'),
          stat('$alerts', 'alertas ativos', alerts > 0 ? VigilColors.warn : null),
          stat('$contact/${state.servers.length}', 'em contacto', contact < state.servers.length ? VigilColors.warn : VigilColors.ok),
        ]),
      ),
    ]);
  }
}

class ServerCard extends StatelessWidget {
  const ServerCard({super.key, required this.server});
  final PairedServer server;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final summary = state.summaries[server.id];
    final health = state.healthOf(server);
    final error = state.errors[server.id];
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ServerScreen(server: server))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            ServerRings(kind: server.kind, cpu: summary?.cpu, memory: summary?.memory.percent, disk: summary?.diskPercent, size: 104),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  StatusDot(health),
                  const SizedBox(width: 8),
                  Expanded(child: Text(server.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                ]),
                const SizedBox(height: 4),
                Text(hardwareLine(server.hardware), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: VigilColors.muted)),
                Text(Uri.parse(server.url).host, style: const TextStyle(fontFamily: monoFamily, fontSize: 11.5, color: VigilColors.muted)),
                const SizedBox(height: 8),
                if (state.offPrivateNetwork(server))
                  // Shape (icon) as well as colour, as for every state.
                  const Row(children: [
                    Icon(Icons.vpn_lock_outlined, size: 14, color: VigilColors.warn),
                    SizedBox(width: 6),
                    Flexible(child: Text('Fora da rede privada: ligue o Tailscale ou a VPN', style: TextStyle(fontSize: 12, color: VigilColors.warn))),
                  ])
                else if (summary != null)
                  Text(
                    'CPU ${summary.cpu.round()} %  ·  MEM ${summary.memory.percent.round()} %  ·  DISCO ${summary.diskPercent.round()} %',
                    style: const TextStyle(fontFamily: monoFamily, fontSize: 11.5),
                  )
                else
                  Text(error == null ? 'A ligar…' : 'Sem contacto', style: const TextStyle(fontSize: 12, color: VigilColors.muted)),
                if (summary != null && summary.alerts > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('${summary.alerts} ${summary.alerts == 1 ? 'alerta' : 'alertas'}',
                        style: TextStyle(fontSize: 12, color: healthColor(health), fontWeight: FontWeight.w700)),
                  ),
              ]),
            ),
            const Icon(Icons.chevron_right, color: VigilColors.muted),
          ]),
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: VigilColors.line2),
          ),
          child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.qr_code_scanner_rounded, color: VigilColors.gold),
            SizedBox(width: 10),
            Text('Emparelhar', style: TextStyle(fontWeight: FontWeight.w700, color: VigilColors.gold)),
          ]),
        ),
      );
}
