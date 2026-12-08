// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:863f5a903c8d9a87 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:io';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../screens/account_screen.dart';
import '../screens/desktop_add_screen.dart';
import '../screens/desktop_code_screen.dart';
import '../theme.dart';
import '../update/update_banner.dart';
import '../update/updater.dart';
import '../version.dart';
import '../widgets/private_network.dart';
import 'desktop_window.dart';
import 'notch_shell.dart' show reasonFor;
import 'notch_style.dart';

enum NotchSheetKind { add, account, settings, analysis }

/// A compact sheet inside the drawer (no separate window): pairing, account, settings, fleet analysis.
/// Pages pushed inside it (the pairing steps) stay inside it.
class NotchSheet extends StatelessWidget {
  const NotchSheet({super.key, required this.kind, required this.onClose, required this.onQuit});
  final NotchSheetKind kind;
  final VoidCallback onClose;
  final VoidCallback onQuit;

  String get _title => switch (kind) {
        NotchSheetKind.add => 'Adicionar servidor',
        NotchSheetKind.account => 'Conta Vigil',
        NotchSheetKind.settings => 'Definições',
        NotchSheetKind.analysis => 'Análise da frota',
      };

  @override
  Widget build(BuildContext context) => SizedBox(
        height: NotchSizes.sheetHeight,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 18, 4),
            child: Row(children: [
              TextButton.icon(
                onPressed: onClose,
                style: TextButton.styleFrom(foregroundColor: NotchColors.soft),
                icon: const Icon(Icons.chevron_left_rounded, size: 18),
                label: const Text('Frota', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 8),
              Text(_title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
            ]),
          ),
          const Divider(height: 1, color: NotchColors.divider),
          Expanded(
            child: ClipRect(
              child: Navigator(
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (context) => switch (kind) {
                    NotchSheetKind.add => const _AddStart(),
                    NotchSheetKind.account => const _AccountPage(),
                    NotchSheetKind.settings => _SettingsPage(onQuit: onQuit),
                    NotchSheetKind.analysis => const _AnalysisPage(),
                  },
                ),
              ),
            ),
          ),
        ]),
      );
}

/// Pages inside a sheet: transparent Scaffold so the drawer's black shows through.
class _SheetPage extends StatelessWidget {
  const _SheetPage({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: NotchColors.black,
        body: ListView(padding: const EdgeInsets.fromLTRB(30, 18, 30, 24), children: children),
      );
}

/// Add a server: private-network checklist first, then the two ways a computer gets servers.
class _AddStart extends StatelessWidget {
  const _AddStart();

  @override
  Widget build(BuildContext context) => _SheetPage(children: [
        const Text('Este computador tem de estar na mesma rede privada que o servidor.',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const Muted('O Keel só responde ao Vigil através de uma rede privada: Tailscale (recomendado), NetBird, ZeroTier, outra VPN ou a mesma rede local.'),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(onPressed: openTailscale, icon: const Icon(Icons.open_in_new, size: 16), label: const Text('Abrir o Tailscale')),
        ),
        const SizedBox(height: 22),
        Row(children: [
          Expanded(
            child: _Choice(
              icon: Icons.phone_iphone_rounded,
              title: 'Receber de um telemóvel',
              text: 'Este computador mostra um QR code; um telemóvel já emparelhado (Administrador) autoriza-o.',
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DesktopAddScreen())),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: _Choice(
              icon: Icons.content_paste_rounded,
              title: 'Adicionar com código',
              text: 'Cole o código vigil://pair copiado do Keel (Definições › Vigil › Emparelhar dispositivo › Computador).',
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DesktopCodeScreen())),
            ),
          ),
        ]),
      ]);
}

class _Choice extends StatelessWidget {
  const _Choice({required this.icon, required this.title, required this.text, required this.onTap});
  final IconData icon;
  final String title;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: NotchColors.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: VigilColors.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: VigilColors.gold),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(text, style: const TextStyle(fontSize: 12.5, color: VigilColors.muted, height: 1.45)),
          ]),
        ),
      );
}

class _AccountPage extends StatelessWidget {
  const _AccountPage();

  @override
  Widget build(BuildContext context) {
    final account = AppScope.of(context).account;
    if (account == null) {
      return const _SheetPage(children: [Muted('A conta Vigil não está disponível neste modo.')]);
    }
    return AccountScreen(account: account);
  }
}

class _SettingsPage extends StatefulWidget {
  const _SettingsPage({required this.onQuit});
  final VoidCallback onQuit;

  @override
  State<_SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<_SettingsPage> {
  bool? _autostart;

  @override
  void initState() {
    super.initState();
    DesktopWindow.autostart().then((v) => mounted ? setState(() => _autostart = v) : null);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final u = state.updater;
    return _SheetPage(children: [
      _Section('Arranque', [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _autostart ?? false,
          onChanged: _autostart == null
              ? null
              : (v) async {
                  final now = await DesktopWindow.autostart(v);
                  if (mounted) setState(() => _autostart = now);
                },
          title: Text(Platform.isMacOS ? 'Abrir o Vigil ao iniciar sessão' : 'Iniciar com o Windows'),
          subtitle: const Text('Desligado por omissão.', style: TextStyle(color: VigilColors.muted)),
        ),
      ]),
      _Section('Conta', [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.person_outline),
          title: const Text('Conta Vigil'),
          subtitle: Text(state.account == null ? 'Indisponível' : 'Sincronizar servidores entre os seus dispositivos',
              style: const TextStyle(color: VigilColors.muted)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const _AccountPage())),
        ),
      ]),
      _Section('Versão', [
        ListenableBuilder(
          listenable: u,
          builder: (context, _) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const VigilMark(size: 28),
            title: const Text('XDC Vigil $appVersion'),
            subtitle: Text(
              switch (u.phase) {
                UpdatePhase.checking => 'A procurar atualizações…',
                UpdatePhase.upToDate => 'Tem a versão mais recente.',
                UpdatePhase.available => 'Nova versão ${u.offer?.version} disponível.',
                UpdatePhase.failed => u.message ?? 'Não foi possível verificar.',
                _ => 'Atualizações assinadas pela X Delta Core.',
              },
              style: const TextStyle(color: VigilColors.muted),
            ),
            // The app theme makes outlined buttons full width; a trailing button needs its own size.
            trailing: OutlinedButton(
              onPressed: () => showAboutUpdates(context, u),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 16)),
              child: const Text('Atualizações'),
            ),
          ),
        ),
        UpdateBanner(updater: u),
      ]),
      const SizedBox(height: 6),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: widget.onQuit,
          style: TextButton.styleFrom(foregroundColor: VigilColors.critical),
          icon: const Icon(Icons.power_settings_new_rounded, size: 18),
          label: const Text('Sair do Vigil'),
        ),
      ),
    ]);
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
          Text(title.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2.2, color: VigilColors.muted)),
          const SizedBox(height: 6),
          ...children,
        ]),
      );
}

/// Every server in one table (canvas: "Análise da frota"), with what Keel reports today.
class _AnalysisPage extends StatelessWidget {
  const _AnalysisPage();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    TextStyle head() => const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.4, color: VigilColors.muted);
    Widget num(double? v) => SizedBox(
          width: 70,
          child: Text(v == null ? '—' : '${v.round()} %',
              textAlign: TextAlign.right,
              style: TextStyle(fontFamily: monoFamily, fontSize: 12.5, color: v != null && v >= 85 ? VigilColors.warn : NotchColors.soft)),
        );
    return _SheetPage(children: [
      Row(children: [
        Expanded(child: Text('SERVIDOR', style: head())),
        SizedBox(width: 200, child: Text('ESTADO', style: head())),
        SizedBox(width: 70, child: Text('CPU', textAlign: TextAlign.right, style: head())),
        SizedBox(width: 70, child: Text('MEMÓRIA', textAlign: TextAlign.right, style: head())),
        SizedBox(width: 70, child: Text('DISCO', textAlign: TextAlign.right, style: head())),
        SizedBox(width: 70, child: Text('SITES', textAlign: TextAlign.right, style: head())),
      ]),
      const SizedBox(height: 6),
      for (final s in state.servers)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: NotchColors.rowLine))),
          child: Row(children: [
            Expanded(
              child: Row(children: [
                NotchGlyph(state.healthOf(s)),
                const SizedBox(width: 10),
                Flexible(child: Text(s.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700))),
              ]),
            ),
            SizedBox(width: 200, child: Text(reasonFor(state, s), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: VigilColors.muted))),
            num(state.summaries[s.id]?.cpu),
            num(state.summaries[s.id]?.memory.percent),
            num(state.summaries[s.id]?.diskPercent),
            SizedBox(
              width: 70,
              child: Text(
                state.summaries[s.id] == null ? '—' : '${state.summaries[s.id]!.sitesPublished}/${state.summaries[s.id]!.sitesTotal}',
                textAlign: TextAlign.right,
                style: const TextStyle(fontFamily: monoFamily, fontSize: 12.5, color: NotchColors.soft),
              ),
            ),
          ]),
        ),
      if (state.servers.isEmpty) const Muted('Ainda sem servidores.'),
      const SizedBox(height: 12),
      Text('${state.fleetSentence()}.', style: const TextStyle(fontSize: 13, color: NotchColors.soft)),
    ]);
  }
}
