// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:efc3beaa04ffae88 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../app_state.dart';
import '../core/handoff_transport.dart';
import '../theme.dart';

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

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _expiry?.cancel();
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
      final address = await lanAddress();
      if (address == null) {
        setState(() => _error = 'Este computador não está numa rede local. Ligue-o à mesma rede do telemóvel.');
        return;
      }
      late final String uri;
      final listener = await HandoffListener.start(address, (Uint8List data) async {
        try {
          final servers = await state.core.openHandoff(uri, data);
          await state.addServers(servers);
          if (mounted) setState(() => _added = servers.length);
          return true;
        } catch (_) {
          return false;
        }
      });
      uri = await state.core.delegateOfferUri(name: _computerName(), platform: platformName, host: listener.host);
      _listener = listener;
      _expiry = Timer(const Duration(minutes: 5), () {
        listener.close();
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
        const Muted('No Vigil do telemóvel, abra Frota › Adicionar computador e escolha os servidores. O telemóvel tem de ser Administrador nesses servidores e estar na mesma rede.'),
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
          text: 'O código é de uso único, expira em 5 minutos e só funciona nesta rede. A chave deste computador fica no cofre do sistema.',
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
