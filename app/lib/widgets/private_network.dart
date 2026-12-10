// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:44dbb551a79f1ffe - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/vigil_core.dart';
import '../theme.dart';

/// Keel answers Vigil only over a private network: Tailscale (recommended), NetBird, ZeroTier, the same LAN or
/// another VPN. These widgets tell the user to join it before pairing and when a server cannot be reached.

const _tailscaleDownload = 'https://tailscale.com/download';
const _apps = MethodChannel('xdc.vigil/apps');

/// Opens the Tailscale app when it is installed here, otherwise its download page.
Future<void> openTailscale() async {
  try {
    if (Platform.isAndroid) {
      // MainActivity: launch intent of the package, false when it is not installed.
      if (await _apps.invokeMethod<bool>('open', {'package': 'com.tailscale.ipn'}) ?? false) return;
    } else if (Platform.isWindows) {
      for (final base in [Platform.environment['ProgramFiles'], Platform.environment['ProgramFiles(x86)']]) {
        final exe = File('$base\\Tailscale\\tailscale-ipn.exe');
        if (base != null && exe.existsSync()) {
          await Process.start(exe.path, const [], mode: ProcessStartMode.detached);
          return;
        }
      }
    } else if (Platform.isMacOS) {
      for (final app in ['/Applications/Tailscale.app', '${Platform.environment['HOME']}/Applications/Tailscale.app']) {
        if (Directory(app).existsSync() && await launchUrl(Uri.file(app))) return;
      }
    }
  } catch (_) {
    // Fall through to the download page.
  }
  await launchUrl(Uri.parse(_tailscaleDownload), mode: LaunchMode.externalApplication);
}

String offNetworkText(NetworkKind kind) => kind == NetworkKind.tailscale
    ? 'Não foi possível confirmar a ligação ao Keel. Se o Tailscale já estiver ligado, confirme que a Vigil está incluída na VPN e que o servidor responde na mesma tailnet.'
    : 'Não foi possível confirmar a ligação privada ao Keel. Confirme a VPN ou a rede local configurada neste servidor.';

/// Shown instead of "Sem contacto" when a private-network server cannot be reached.
class PrivateNetworkNotice extends StatelessWidget {
  const PrivateNetworkNotice(this.kind, {super.key});
  final NetworkKind kind;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InfoPanel(icon: Icons.vpn_lock_outlined, color: VigilColors.warn, text: offNetworkText(kind)),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: openTailscale, icon: const Icon(Icons.open_in_new, size: 18), label: const Text('Abrir o Tailscale')),
      ]);
}

/// Short checklist before scanning Keel's QR code or pasting its code. Returns false if the user backs out.
Future<bool> confirmPrivateNetwork(BuildContext context) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: VigilColors.surface,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Eyebrow('Antes de começar'),
          const SizedBox(height: 8),
          const Text('Mesma rede privada que o servidor', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          const _Check('O Keel só responde ao Vigil através de uma rede privada.'),
          const _Check('Recomendado: Tailscale, ligado neste aparelho e no servidor com a mesma conta.'),
          const _Check('Também serve: NetBird, ZeroTier, outra VPN ou a mesma rede local.'),
          const _Check('O endereço no QR code do Keel é o endereço privado do servidor (por exemplo, …ts.net).'),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('Está ligado, continuar')),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: openTailscale, icon: const Icon(Icons.open_in_new, size: 18), label: const Text('Abrir o Tailscale')),
        ]),
      ),
    ),
  );
  return ok ?? false;
}

class _Check extends StatelessWidget {
  const _Check(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.check_circle_outline, size: 18, color: VigilColors.ok)),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, height: 1.45))),
        ]),
      );
}
