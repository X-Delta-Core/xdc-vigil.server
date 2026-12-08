// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:02f4eabc0ff80056 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:io';

import 'package:flutter/material.dart';

import '../theme.dart';
import '../version.dart';
import 'updater.dart';

/// Shown at the top of the server list while an update is available or being installed.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key, required this.updater});
  final Updater updater;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: updater,
        builder: (context, _) {
          final u = updater;
          final offer = u.offer;
          final busy = u.phase == UpdatePhase.downloading || u.phase == UpdatePhase.verifying || u.phase == UpdatePhase.installing;
          if (offer == null || !(u.phase == UpdatePhase.available || busy || (u.phase == UpdatePhase.failed))) {
            return const SizedBox.shrink();
          }
          final ios = !canSelfInstall() || offer.downloadUrl == null;
          final status = switch (u.phase) {
            UpdatePhase.downloading => 'A transferir… ${u.progress == null ? '' : '${(u.progress! * 100).round()} %'}',
            UpdatePhase.verifying => 'A verificar a assinatura…',
            UpdatePhase.installing => Platform.isAndroid ? 'A abrir o instalador…' : 'A instalar e a reiniciar…',
            UpdatePhase.failed => 'Atualização recusada: ${u.message ?? ''}',
            _ => !ios
                ? 'Assinada pela X Delta Core e verificada antes de instalar.'
                : Platform.isIOS
                    ? 'Disponível na App Store / TestFlight.'
                    : 'Transfira a nova versão na página de versões.',
          };
          return Card(
            margin: const EdgeInsets.fromLTRB(0, 0, 0, 14),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  const Icon(Icons.system_update_alt, color: VigilColors.gold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Nova versão ${offer.version}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  ),
                  if (!busy)
                    FilledButton(
                      onPressed: ios ? u.openStore : u.install,
                      child: Text(ios ? 'Abrir' : (u.phase == UpdatePhase.failed ? 'Tentar de novo' : 'Instalar')),
                    ),
                ]),
                const SizedBox(height: 8),
                Text(status, style: TextStyle(fontSize: 12, color: u.phase == UpdatePhase.failed ? VigilColors.critical : VigilColors.muted)),
                if (busy) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: u.phase == UpdatePhase.downloading ? u.progress : null, color: VigilColors.gold),
                ],
              ]),
            ),
          );
        },
      );
}

/// Version, manual check and rollback.
Future<void> showAboutUpdates(BuildContext context, Updater updater) => showModalBottomSheet<void>(
      context: context,
      backgroundColor: VigilColors.surface,
      builder: (c) => _AboutSheet(updater: updater),
    );

class _AboutSheet extends StatefulWidget {
  const _AboutSheet({required this.updater});
  final Updater updater;

  @override
  State<_AboutSheet> createState() => _AboutSheetState();
}

class _AboutSheetState extends State<_AboutSheet> {
  bool _canRollback = false;

  @override
  void initState() {
    super.initState();
    widget.updater.canRollback().then((v) {
      if (mounted) setState(() => _canRollback = v);
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.updater,
        builder: (context, _) {
          final u = widget.updater;
          final line = switch (u.phase) {
            UpdatePhase.checking => 'A procurar…',
            UpdatePhase.upToDate => 'Tem a versão mais recente.',
            UpdatePhase.available => 'Nova versão ${u.offer?.version} disponível.',
            UpdatePhase.failed => u.message ?? 'Não foi possível verificar.',
            _ => '',
          };
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('XDC Vigil', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Versão $appVersion', style: TextStyle(fontFamily: monoFamily, fontSize: 12, color: VigilColors.muted)),
                if (line.isNotEmpty) ...[const SizedBox(height: 12), Text(line, style: const TextStyle(fontSize: 13))],
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: u.phase == UpdatePhase.checking ? null : () => u.check(quiet: false),
                  child: const Text('Procurar atualizações'),
                ),
                if (_canRollback) ...[
                  const SizedBox(height: 8),
                  TextButton(onPressed: u.rollback, child: const Text('Voltar à versão anterior')),
                ],
              ]),
            ),
          );
        },
      );
}
