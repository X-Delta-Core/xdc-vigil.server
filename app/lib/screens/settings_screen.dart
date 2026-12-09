// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:81d55f131ee169ca - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../theme.dart';
import '../update/update_banner.dart';
import '../update/updater.dart';
import '../version.dart';
import '../widgets/private_network.dart';
import 'computers_screen.dart';

const _repository = 'https://github.com/X-Delta-Core/xdc-vigil.server';

/// Definições (phone tab): linked computers, this device, private network, updates, about.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _key;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final k = await AppScope.read(context).core.devicePublicKey();
        if (mounted) setState(() => _key = k);
      } catch (_) {
        // Shown as "—".
      }
    });
  }

  String get _platform => Platform.isAndroid ? 'Android' : (Platform.isIOS ? 'iPhone' : Platform.operatingSystem);

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final link = state.phoneLink;
    final u = state.updater;
    final key = _key;
    final shortKey = key == null || key.length < 12 ? '—' : '${key.substring(0, 6)}…${key.substring(key.length - 6)}';
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        children: [
          const Text('Definições', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1)),
          const SizedBox(height: 18),
          _Section('Computadores', [
            _Row(
              icon: Icons.laptop_mac_outlined,
              title: link == null || link.computers.isEmpty
                  ? 'Ligar o computador'
                  : '${link.computers.length} ${link.computers.length == 1 ? 'computador ligado' : 'computadores ligados'}',
              subtitle: switch (link) {
                null => 'Indisponível neste modo',
                final l when l.computers.isEmpty => 'Sem conta: os servidores deste telemóvel aparecem no computador sozinhos',
                final l => l.computers.map(l.summaryOf).first,
              },
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ComputersScreen())),
            ),
          ]),
          _Section('Este dispositivo', [
            _Row(
              icon: Platform.isIOS || Platform.isAndroid ? Icons.smartphone_rounded : Icons.computer_rounded,
              title: _platform,
              subtitle: 'Chave $shortKey · no cofre do sistema',
              mono: true,
            ),
          ]),
          _Section('Rede privada', [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Text(
                'O Keel só responde ao Vigil pela rede privada do servidor: Tailscale (recomendado), NetBird, ZeroTier, outra VPN ou a mesma rede local.',
                style: TextStyle(fontSize: 13, color: Color(0xFFC6CCC8), height: 1.45),
              ),
            ),
            _Row(icon: Icons.vpn_lock_outlined, title: 'Abrir ou instalar o Tailscale', onTap: openTailscale),
          ]),
          _Section('Atualizações', [
            ListenableBuilder(
              listenable: u,
              builder: (context, _) => _Row(
                icon: Icons.system_update_alt_rounded,
                title: 'XDC Vigil $appVersion',
                subtitle: switch (u.phase) {
                  UpdatePhase.checking => 'A procurar…',
                  UpdatePhase.upToDate => 'Tem a versão mais recente.',
                  UpdatePhase.available => 'Nova versão ${u.offer?.version} disponível.',
                  UpdatePhase.failed => u.message ?? 'Não foi possível verificar.',
                  _ => Platform.isIOS ? 'Atualizações pela App Store ou TestFlight.' : 'Atualizações assinadas pela X Delta Core.',
                },
                trailing: TextButton(
                  onPressed: u.phase == UpdatePhase.checking ? null : () => u.check(quiet: false),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  child: const Text('Verificar'),
                ),
              ),
            ),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: UpdateBanner(updater: u)),
          ]),
          _Section('Sobre', [
            _Row(
              icon: Icons.description_outlined,
              title: 'Licença',
              subtitle: 'XDC Source-Available License 1.0 · uso livre, sem modificação nem revenda',
            ),
            _Row(
              icon: Icons.photo_library_outlined,
              title: 'Fotografias dos servidores',
              subtitle: 'Unsplash · autores e licença',
              onTap: () => _credits(context),
            ),
            _Row(
              icon: Icons.code_rounded,
              title: 'Código-fonte',
              subtitle: 'github.com/X-Delta-Core/xdc-vigil.server',
              onTap: () => launchUrl(Uri.parse(_repository), mode: LaunchMode.externalApplication),
            ),
          ]),
          const SizedBox(height: 4),
          const Center(child: VigilMark(size: 36)),
          const SizedBox(height: 8),
          const Center(child: Text('XDC Vigil · X Delta Core', style: TextStyle(fontSize: 12, color: VigilColors.muted))),
        ],
      ),
    );
  }

  Future<void> _credits(BuildContext context) async {
    final text = await rootBundle.loadString('assets/servers/CREDITS.md');
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: VigilColors.surface,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(c).height * 0.75,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
            child: SelectableText(text.replaceAll('`', ''), style: const TextStyle(fontSize: 12.5, height: 1.5)),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(title.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2.2, color: VigilColors.muted)),
          ),
          Container(
            decoration: BoxDecoration(color: VigilColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: VigilColors.line)),
            child: Column(children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16, color: Color(0xFF12171A)),
                children[i],
              ],
            ]),
          ),
        ]),
      );
}

/// A settings row: at least 56 dp tall, the whole row tappable when it does something.
class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, this.subtitle, this.onTap, this.trailing, this.mono = false});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool mono;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              Icon(icon, size: 22, color: VigilColors.gold),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!,
                        style: TextStyle(fontSize: 12.5, color: VigilColors.muted, fontFamily: mono ? monoFamily : null)),
                  ],
                ]),
              ),
              if (trailing != null) trailing! else if (onTap != null) const Icon(Icons.chevron_right_rounded, color: VigilColors.muted),
            ]),
          ),
        ),
      );
}
