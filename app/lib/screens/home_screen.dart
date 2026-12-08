// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:115912c07a60441a - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';

import '../account/account_service.dart';
import '../app_state.dart';
import '../core/models.dart';
import '../theme.dart';
import '../update/update_banner.dart';
import '../widgets/device_image.dart';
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
        title: const Text('Frota'),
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
  if (!isPhone) {
    await nav.push(MaterialPageRoute<void>(builder: (_) => const DesktopAddScreen()));
    return;
  }
  final uri = await nav.push<String>(MaterialPageRoute(
    builder: (_) => const ScannerScreen(
      prefix: 'vigil://pair?',
      step: 'PASSO 1 DE 4',
      title: 'Leia o QR code do Keel',
      hint: 'No servidor, abra o Keel em Definições › Vigil › Emparelhar dispositivo.',
    ),
  ));
  if (uri != null) await nav.push(MaterialPageRoute<void>(builder: (_) => PairScreen(uri: uri)));
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 34),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DesktopCodeScreen())),
                child: const Text('Adicionar com código'),
              ),
            ],
          ]),
        ),
      );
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
          for (final s in sorted) ...[ServerCard(server: s), const SizedBox(height: 12)],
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
                if (summary != null)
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
