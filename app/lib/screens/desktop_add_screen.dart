// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:efc3beaa04ffae88 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../account/account_service.dart';
import '../app_state.dart';
import '../core/handoff_transport.dart';
import '../theme.dart';
import 'desktop_code_screen.dart';

/// Desktop add flow: this computer shows a QR code with its own device key; a paired phone scans it,
/// registers the key on the chosen servers (`POST /api/vigil/v1/devices`) and hands the result back here.
class DesktopAddScreen extends StatefulWidget {
  const DesktopAddScreen({super.key});

  @override
  State<DesktopAddScreen> createState() => _DesktopAddScreenState();
}

class _DesktopAddScreenState extends State<DesktopAddScreen> {
  String? _uri;
  String? _error;
  int _added = 0;
  HandoffListener? _listener;
  Timer? _expiry;
  Timer? _mailbox;
  Future<bool> Function(Uint8List)? _handler;
  AccountService? _account;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _expiry?.cancel();
    _mailbox?.cancel();
    if (_handler != null) _account?.removeMailHandler(_handler!);
    _listener?.close();
    super.dispose();
  }

  static String _computerName() {
    final raw = Platform.localHostname.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '').trim();
    final name = raw.isEmpty ? 'Computador' : raw;
    return name.length > 64 ? name.substring(0, 64) : name;
  }

  Future<void> _start() async {
    final state = AppScope.read(context);
    if (state.core.isDemo) {
      setState(() => _uri = 'vigil://delegate?v=1&demo=1');
      return;
    }
    try {
      final account = state.account;
      _account = account;
      final viaAccount = account != null && account.phase == AccountPhase.trusted;
      // Without a LAN the hand-off can still arrive through the account mailbox; the QR code then names a
      // loopback listener that nobody else can reach (contract 6.1 allows loopback).
      final address = await lanAddress() ?? (viaAccount ? InternetAddress.loopbackIPv4 : null);
      if (address == null) {
        setState(() => _error = 'Este computador não está numa rede local. Ligue-o à mesma rede do telemóvel, ou inicie sessão na conta Vigil nos dois.');
        return;
      }
      late final String uri;
      Future<bool> accept(Uint8List data) async {
        if (_added > 0) return false;
        try {
          final servers = await state.core.openHandoff(uri, data);
          await state.addServers(servers);
          if (mounted) setState(() => _added = servers.length);
          return true;
        } catch (_) {
          return false;
        }
      }

      final listener = await HandoffListener.start(address, accept);
      uri = await state.core.delegateOfferUri(name: _computerName(), platform: platformName, host: listener.host);
      _listener = listener;
      if (viaAccount) {
        // Contract 6.1 crypto is unchanged: the mailbox only carries the sealed bytes, which only the phone
        // that read this screen can produce. Anything that does not open is passed on or dropped.
        _handler = (data) async {
          final ok = await accept(data);
          if (ok) {
            _mailbox?.cancel();
            await listener.close();
          }
          return ok;
        };
        account.addMailHandler(_handler!);
        _mailbox = Timer.periodic(const Duration(seconds: 3), (_) => account.pollMailbox());
      }
      _expiry = Timer(const Duration(minutes: 5), () {
        listener.close();
        _mailbox?.cancel();
        if (mounted && _added == 0) setState(() => _error = 'O código expirou. Volte a abrir este ecrã para gerar outro.');
      });
      if (mounted) setState(() => _uri = uri);
    } catch (e) {
      if (mounted) setState(() => _error = 'Não foi possível preparar o código. $e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 34),
                child: _added > 0 ? _done() : _waiting(),
              ),
            ),
          ),
        ),
      );

  Widget _waiting() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Eyebrow('Adicionar a este computador'),
        const SizedBox(height: 8),
        const Headline('Leia este código com o telemóvel'),
        const SizedBox(height: 8),
        const Muted('No Vigil do telemóvel, abra Frota › Adicionar computador e escolha os servidores. O telemóvel tem de ser Administrador nesses servidores e estar na mesma rede, ou os dois dispositivos na mesma conta Vigil.'),
        const SizedBox(height: 22),
        Expanded(
          child: Center(
            child: _error != null
                ? InfoPanel(icon: Icons.error_outline, color: VigilColors.critical, text: _error!)
                : _uri == null
                    ? const CircularProgressIndicator(color: VigilColors.gold)
                    : Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: VigilColors.text, borderRadius: BorderRadius.circular(18)),
                        child: QrImageView(data: _uri!, size: 260, backgroundColor: VigilColors.text, eyeStyle: const QrEyeStyle(color: VigilColors.background, eyeShape: QrEyeShape.square), dataModuleStyle: const QrDataModuleStyle(color: VigilColors.background, dataModuleShape: QrDataModuleShape.square)),
                      ),
          ),
        ),
        const InfoPanel(
          icon: Icons.shield_outlined,
          text: 'O código é de uso único e expira em 5 minutos. Só o telemóvel que o ler consegue cifrar a entrega, mesmo quando passa pela conta. A chave deste computador fica no cofre do sistema.',
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const DesktopCodeScreen())),
          child: const Text('Sem telemóvel? Adicionar com código do Keel'),
        ),
        if (AppScope.read(context).core.isDemo) ...[
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              final state = AppScope.read(context);
              await state.load();
              if (mounted) setState(() => _added = state.servers.length);
            },
            child: const Text('Simular entrega'),
          ),
        ],
      ]);

  Widget _done() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Spacer(),
        const Icon(Icons.check_circle_outline, size: 72, color: VigilColors.ok),
        const SizedBox(height: 18),
        Text('$_added ${_added == 1 ? 'servidor adicionado' : 'servidores adicionados'}.',
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        const Muted('Cada servidor passa a mostrar o estado assim que responder ao primeiro pedido assinado por este computador.'),
        const Spacer(),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Ver servidores')),
      ]);
}
