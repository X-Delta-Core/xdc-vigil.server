// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:115912c07a60441a - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';

import '../account/account_service.dart';
import '../app_state.dart';
import '../core/models.dart';
import '../theme.dart';
import '../update/update_banner.dart';
import '../widgets/device_image.dart';
import '../widgets/private_network.dart';
import '../widgets/rings.dart';
import 'account_screen.dart';
import 'delegate_screen.dart';
import 'desktop_code_screen.dart';
import 'desktop_add_screen.dart';
import 'pair_screen.dart';
import 'scanner_screen.dart';
import 'server_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Row(mainAxisSize: MainAxisSize.min, children: [VigilMark(size: 26), SizedBox(width: 10), Text('Frota')]),
        actions: [
          if (state.servers.isNotEmpty)
            IconButton(tooltip: 'Atualizar', onPressed: state.refresh, icon: const Icon(Icons.refresh)),
          IconButton(
            tooltip: 'Acerca e atualizações',
            icon: const Icon(Icons.info_outline),
            onPressed: () => showAboutUpdates(context, state.updater),
          ),
          if (state.account != null)
            IconButton(
              tooltip: state.account!.requests.isEmpty ? 'Conta Vigil' : 'Conta Vigil: pedido de um novo dispositivo',
              onPressed: () => openAccount(context),
              icon: Badge(
                isLabelVisible: state.account!.requests.isNotEmpty,
                backgroundColor: VigilColors.gold,
                child: Icon(state.account!.phase == AccountPhase.signedOut ? Icons.account_circle_outlined : Icons.cloud_sync_outlined),
              ),
            ),
          if (isPhone && state.servers.any((s) => s.isAdmin))
            IconButton(
              tooltip: 'Adicionar computador',
              icon: const Icon(Icons.laptop_mac_outlined),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DelegateScreen())),
            ),
        ],
      ),
      body: state.servers.isEmpty && (state.account?.otherServers.isEmpty ?? true) ? const _Welcome() : const _ServerList(),
    );
  }
}

/// Starts the right add flow: phones scan Keel's QR code, desktops show their own QR code for a phone.
Future<void> startAddServer(BuildContext context) async {
  final nav = Navigator.of(context);
  // Keel only answers over a private network: check that first, before any QR code or code is used.
  if (!await confirmPrivateNetwork(context)) return;
  if (!isPhone) {
    await nav.push(MaterialPageRoute<void>(builder: (_) => const DesktopAddScreen()));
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

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  // Fills the screen with the buttons at the bottom, and scrolls instead of overflowing in short windows.
  Widget build(BuildContext context) => SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 34),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: (box.maxHeight - 46).clamp(0, double.infinity)),
              child: IntrinsicHeight(child: _content(context)),
            ),
          ),
        ),
      );

  Widget _content(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Align(alignment: Alignment.centerLeft, child: VigilMark(size: 56)),
            const SizedBox(height: 14),
            const Eyebrow('XDC Vigil'),
            const SizedBox(height: 8),
            const Headline('Os seus servidores, sempre à vista.'),
            const SizedBox(height: 10),
            Muted(isPhone
                ? 'Para adicionar um servidor, leia o QR code mostrado no Keel. Não há forma de escrever um endereço à mão.'
                : 'Neste computador, os servidores chegam de um telemóvel já emparelhado (pela rede local, ou sozinhos se os dois estiverem na mesma conta Vigil), ou com um código copiado do Keel.'),
            const Spacer(),
            const InfoPanel(
              icon: Icons.shield_outlined,
              text: 'A chave deste dispositivo é criada aqui e guardada no cofre do sistema. O emparelhamento só termina depois de confirmado no próprio Keel.',
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => startAddServer(context), child: Text(isPhone ? 'Emparelhar servidor' : 'Receber servidores de um telemóvel')),
            if (!isPhone) ...[
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () async {
                  final nav = Navigator.of(context);
                  // The same private-network check as before scanning a QR code.
                  if (await confirmPrivateNetwork(context)) {
                    await nav.push(MaterialPageRoute<void>(builder: (_) => const DesktopCodeScreen()));
                  }
                },
                child: const Text('Adicionar com código'),
              ),
            ],
          ]);
}

class _ServerList extends StatelessWidget {
  const _ServerList();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final sorted = [...state.servers]..sort((a, b) => state.healthOf(b).index.compareTo(state.healthOf(a).index));
    return RefreshIndicator(
      color: VigilColors.gold,
      onRefresh: state.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          UpdateBanner(updater: state.updater),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 16),
            child: Text(state.fleetSentence(), style: const TextStyle(fontSize: 15, color: VigilColors.muted)),
          ),
          // Canvas "Frota em anéis": the machine that needs attention large, the others in a grid of rings.
          _FleetRings(sorted: sorted),
          const SizedBox(height: 16),
          _AddTile(onTap: () => startAddServer(context)),
          if (state.account != null && state.account!.otherServers.isNotEmpty) ...[
            const Padding(padding: EdgeInsets.fromLTRB(6, 24, 6, 6), child: Eyebrow('Noutros dispositivos')),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
              child: Muted(
                  isPhone
                      ? 'Sincronizados pela conta. Este telemóvel não tem acesso a estes servidores: para os ver aqui, leia o QR code no Keel de cada um.'
                      : 'Sincronizados pela conta. Este computador ainda não tem acesso a estes servidores: chegam sozinhos do telemóvel com o Vigil aberto quando ele é Administrador, ou use «Adicionar com código».',
                  size: 13),
            ),
            for (final o in state.account!.otherServers) _OtherServerTile(other: o),
          ],
        ],
      ),
    );
  }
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
          childAspectRatio: 0.82,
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

/// A server known from another device. It shows no status: this device cannot reach it.
class _OtherServerTile extends StatelessWidget {
  const _OtherServerTile({required this.other});
  final OtherServer other;

  @override
  Widget build(BuildContext context) {
    final host = Uri.tryParse(other.server.url)?.host ?? '';
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
      leading: const Icon(Icons.dns_outlined, color: VigilColors.muted),
      title: Text(other.server.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
        [
          if (host.isNotEmpty) host,
          if (other.heldBy.isNotEmpty) 'em ${other.heldBy.join(', ')}',
          if (!isPhone) other.byAdmin ? 'a chegar do telemóvel' : 'abrir no telemóvel para autorizar',
        ].join(' · '),
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, color: VigilColors.muted),
      ),
      trailing: const Icon(Icons.lock_outline, size: 18, color: VigilColors.muted),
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
          height: 72,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: VigilColors.line2),
          ),
          child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.add, color: VigilColors.gold),
            SizedBox(width: 8),
            Text('Emparelhar', style: TextStyle(fontWeight: FontWeight.w700, color: VigilColors.gold)),
          ]),
        ),
      );
}
