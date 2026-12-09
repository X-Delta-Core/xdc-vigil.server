// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:509933138ac7cfe5 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/models.dart';
import '../sync/device_link.dart';
import '../theme.dart';
import '../widgets/pair_chrome.dart' show VigilBackButton;
import 'scanner_screen.dart';

/// Scans a computer's QR code and links it to this phone. Returns the computer, or null when cancelled.
Future<LinkedComputer?> linkComputer(BuildContext context) async {
  final state = AppScope.read(context);
  final messenger = ScaffoldMessenger.of(context);
  final link = state.phoneLink;
  final code = await Navigator.of(context).push<String>(MaterialPageRoute(
    builder: (_) => const ScannerScreen(
      prefix: 'vigil://delegate?',
      step: 'Ligar computador',
      title: 'Leia o QR code do computador',
      hint: 'No computador: Vigil › Definições › Ligar telemóvel.',
    ),
  ));
  if (code == null) return null;
  if (link == null) {
    messenger.showSnackBar(const SnackBar(content: Text('Em modo demonstração não se ligam computadores.')));
    return null;
  }
  try {
    return await link.link(code);
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Este QR code não é um código Vigil de computador. $e')));
    return null;
  }
}

/// Definições › Computadores: the computers linked to this phone and, for each, where every server stands.
class ComputersScreen extends StatelessWidget {
  const ComputersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final link = state.phoneLink;
    final computers = link?.computers ?? const <LinkedComputer>[];
    return Scaffold(
      backgroundColor: VigilColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: VigilColors.gold,
          onRefresh: () async => link?.sync(),
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 28), children: [
            Row(children: [
              VigilBackButton(onTap: () => Navigator.of(context).maybePop()),
              const SizedBox(width: 12),
              const Expanded(child: Text('Computadores', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.6))),
              if (link != null && computers.isNotEmpty)
                IconButton(
                  tooltip: 'Sincronizar agora',
                  onPressed: link.syncing ? null : link.sync,
                  icon: link.syncing
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: VigilColors.gold))
                      : const Icon(Icons.sync_rounded, color: VigilColors.gold),
                ),
            ]),
            const SizedBox(height: 14),
            const InfoPanel(
              icon: Icons.shield_outlined,
              text: 'Ligação direta, sem conta: este telemóvel entrega os servidores ao computador pelo Tailscale ou pela rede local. '
                  'Nada passa por servidores da X Delta Core. Cada servidor regista a chave própria do computador, revogável no Keel.',
            ),
            const SizedBox(height: 18),
            if (computers.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: VigilColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: VigilColors.line)),
                child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Nenhum computador ligado', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  SizedBox(height: 6),
                  Text(
                    'Ligue o seu computador uma vez: os servidores em que este telemóvel é Administrador, e os que emparelhar depois, '
                    'passam a aparecer lá sozinhos.',
                    style: TextStyle(fontSize: 13, color: Color(0xFFC6CCC8), height: 1.45),
                  ),
                ]),
              ),
            for (final c in computers) ...[_ComputerCard(computer: c), const SizedBox(height: 12)],
            const SizedBox(height: 6),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: () => linkComputer(context),
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                label: const Text('Ligar computador', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              ),
            ),
            if (link?.lastSync != null) ...[
              const SizedBox(height: 10),
              Center(
                child: Text('Última sincronização às ${TimeOfDay.fromDateTime(link!.lastSync!).format(context)}',
                    style: const TextStyle(fontSize: 12, color: VigilColors.muted)),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

class _ComputerCard extends StatelessWidget {
  const _ComputerCard({required this.computer});
  final LinkedComputer computer;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final link = state.phoneLink!;
    final c = computer;
    final colour = c.reachable ? VigilColors.ok : VigilColors.muted;
    return Container(
      decoration: BoxDecoration(color: VigilColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: VigilColors.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
          child: Row(children: [
            Icon(c.platform == 'macos' ? Icons.laptop_mac_rounded : Icons.desktop_windows_rounded, color: VigilColors.gold),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Row(children: [
                  Container(width: 7, height: 7, decoration: BoxDecoration(color: colour, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Flexible(child: Text(link.summaryOf(c), overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: colour))),
                ]),
              ]),
            ),
            PopupMenuButton<String>(
              tooltip: 'Mais',
              color: VigilColors.surface2,
              onSelected: (v) async {
                if (v == 'relink') await linkComputer(context);
                if (v == 'unlink' && context.mounted) {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (d) => AlertDialog(
                      backgroundColor: VigilColors.surface,
                      title: Text('Desligar ${c.name}?'),
                      content: const Text('Deixam de ser entregues servidores novos. O que o computador já recebeu continua lá; '
                          'para lhe tirar o acesso, revogue-o no Keel (Definições › Vigil).'),
                      actions: [
                        TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Cancelar')),
                        TextButton(
                          style: TextButton.styleFrom(foregroundColor: VigilColors.critical),
                          onPressed: () => Navigator.of(d).pop(true),
                          child: const Text('Desligar'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) await link.unlink(c);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'relink', child: Text('Ler o código de novo (mudou de rede)')),
                PopupMenuItem(value: 'unlink', child: Text('Desligar este computador')),
              ],
            ),
          ]),
        ),
        if (c.lastError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(c.lastError!, style: const TextStyle(fontSize: 12.5, color: VigilColors.warn)),
          ),
        if (!c.reachable && c.lastSeen != null)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Fora de alcance: o computador tem de ter o Vigil aberto e estar no mesmo Tailscale ou rede local. Entrega assim que o encontrar.',
                style: TextStyle(fontSize: 12.5, color: VigilColors.muted, height: 1.4)),
          ),
        const Divider(height: 1, color: Color(0xFF12171A)),
        for (final s in state.servers) _ServerLine(computer: c, server: s),
        if (state.servers.isEmpty)
          const Padding(padding: EdgeInsets.all(16), child: Muted('Ainda sem servidores neste telemóvel.', size: 13)),
      ]),
    );
  }
}

class _ServerLine extends StatelessWidget {
  const _ServerLine({required this.computer, required this.server});
  final LinkedComputer computer;
  final PairedServer server;

  @override
  Widget build(BuildContext context) {
    final st = computer.stateOf(server);
    final (text, colour, icon) = switch (st) {
      ShareState.delivered => ('No computador', VigilColors.ok, Icons.check_circle_outline_rounded),
      ShareState.alreadyKnown => ('O Keel já conhecia este computador', VigilColors.ok, Icons.check_circle_outline_rounded),
      ShareState.pending => ('Por entregar', VigilColors.gold, Icons.schedule_rounded),
      ShareState.operatorOnly => ('Só um Administrador pode partilhar', VigilColors.maintenance, Icons.lock_outline_rounded),
      ShareState.failed => ('O Keel recusou', VigilColors.critical, Icons.error_outline_rounded),
      ShareState.removedThere => ('Removido no computador', VigilColors.muted, Icons.remove_circle_outline_rounded),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      child: Row(children: [
        Icon(icon, size: 18, color: colour),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(server.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
            Text(st == ShareState.failed ? computer.refused[_key(server)] ?? text : text,
                maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: colour)),
          ]),
        ),
        if (st == ShareState.failed || st == ShareState.alreadyKnown || st == ShareState.removedThere)
          TextButton(
            onPressed: () => AppScope.read(context).phoneLink?.retry(computer, server),
            style: TextButton.styleFrom(minimumSize: const Size(48, 40)),
            child: const Text('Tentar'),
          ),
      ]),
    );
  }

  static String _key(PairedServer s) => '${s.id}|${s.url}';
}
