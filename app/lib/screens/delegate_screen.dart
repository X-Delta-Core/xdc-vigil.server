// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:3ad9235e65c7f404 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/handoff_transport.dart';
import '../core/models.dart';
import '../theme.dart';
import 'scanner_screen.dart';

/// Phone side of the desktop add flow: scan the desktop's QR code, choose servers where this phone is
/// Administrator, register the desktop key on each, then hand the sealed result to the desktop.
class DelegateScreen extends StatefulWidget {
  const DelegateScreen({super.key});

  @override
  State<DelegateScreen> createState() => _DelegateScreenState();
}

class _DelegateScreenState extends State<DelegateScreen> {
  String? _uri;
  DelegateTarget? _target;
  final Set<String> _chosen = {};
  bool _busy = false;
  String? _error;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scan());
  }

  Future<void> _scan() async {
    final nav = Navigator.of(context);
    final core = AppScope.read(context).core;
    final uri = await nav.push<String>(MaterialPageRoute(
      builder: (_) => const ScannerScreen(
        prefix: 'vigil://delegate?',
        step: 'Adicionar computador',
        title: 'Leia o QR code do computador',
        hint: 'No computador, abra o Vigil e escolha Receber servidores de um telemóvel.',
      ),
    ));
    if (uri == null) {
      nav.pop();
      return;
    }
    try {
      final target = await core.inspectDelegateUri(uri);
      if (!mounted) return;
      setState(() {
        _uri = uri;
        _target = target;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Este QR code não é um código Vigil de computador. $e');
    }
  }

  Future<void> _delegate(List<PairedServer> admins) async {
    final core = AppScope.read(context).core;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bindings = <String>[];
      for (final s in admins.where((s) => _chosen.contains(s.id))) {
        bindings.add(await core.delegateToDesktop(s, _uri!));
      }
      if (!core.isDemo) {
        final sealed = await core.sealHandoff(_uri!, bindings);
        await _deliver(sealed);
      }
      if (mounted) setState(() => _done = true);
    } catch (e) {
      if (mounted) setState(() => _error = 'A entrega falhou. $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Same sealed bytes either way (contract 6.1): through the account mailbox when the desktop is a device
  /// of this account (no shared network needed), otherwise, or if that fails, over the local network.
  Future<void> _deliver(Uint8List sealed) async {
    final account = AppScope.read(context).account;
    final mailbox = await account?.mailboxFor(_target!.desktopKey);
    if (account != null && mailbox != null) {
      try {
        await account.sendHandoff(mailbox, sealed);
        _viaAccount = true;
        return;
      } catch (_) {
        // Fall back to the local network below.
      }
    }
    await sendHandoff(_target!.host, sealed);
  }

  bool _viaAccount = false;

  @override
  Widget build(BuildContext context) {
    final admins = AppScope.of(context).servers.where((s) => s.isAdmin).toList();
    final t = _target;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 34),
          child: _done
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Spacer(),
                  const Icon(Icons.check_circle_outline, size: 72, color: VigilColors.ok),
                  const SizedBox(height: 18),
                  Text('${t?.name ?? 'Computador'} recebeu ${_chosen.length} ${_chosen.length == 1 ? 'servidor' : 'servidores'}.',
                      textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  if (_viaAccount) ...[
                    const Muted('Entregue cifrado através da sua conta Vigil.', size: 13),
                    const SizedBox(height: 6),
                  ],
                  const Muted('Pode revogar este computador a qualquer momento no Keel, em Definições › Vigil. Revogar este telemóvel revoga também os computadores que ele autorizou.'),
                  const Spacer(),
                  FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Concluir')),
                ])
              : t == null
                  ? Center(
                      child: _error == null
                          ? const CircularProgressIndicator(color: VigilColors.gold)
                          : InfoPanel(icon: Icons.error_outline, color: VigilColors.critical, text: _error!),
                    )
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const Eyebrow('Adicionar computador'),
                      const SizedBox(height: 8),
                      Headline('Autorizar «${t.name}»?'),
                      const SizedBox(height: 8),
                      Muted('${t.platform == 'macos' ? 'Mac' : 'PC ${t.platform}'} (${t.host}). Escolha os servidores a partilhar. '
                          'Se o computador estiver na sua conta Vigil, a entrega passa pela conta; senão, pela rede local.'),
                      const SizedBox(height: 16),
                      Expanded(
                        child: admins.isEmpty
                            ? const Muted('Este telemóvel não é Administrador em nenhum servidor.')
                            : ListView(children: [
                                for (final s in admins)
                                  CheckboxListTile(
                                    value: _chosen.contains(s.id),
                                    activeColor: VigilColors.gold,
                                    title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                    subtitle: Text(Uri.parse(s.url).host, style: const TextStyle(fontFamily: monoFamily, fontSize: 11.5)),
                                    onChanged: (v) => setState(() => v == true ? _chosen.add(s.id) : _chosen.remove(s.id)),
                                  ),
                              ]),
                      ),
                      if (_error != null) ...[InfoPanel(icon: Icons.error_outline, color: VigilColors.critical, text: _error!), const SizedBox(height: 12)],
                      FilledButton(
                        onPressed: _busy || _chosen.isEmpty ? null : () => _delegate(admins),
                        child: Text(_busy ? 'A autorizar…' : 'Autorizar computador'),
                      ),
                    ]),
        ),
      ),
    );
  }
}
