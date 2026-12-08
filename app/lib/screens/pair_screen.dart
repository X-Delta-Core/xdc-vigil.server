// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:015c2338980e6a13 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/models.dart';
import '../theme.dart';

/// Phone pairing after the scan: verify the code, claim, show the 6-digit code, wait for approval in Keel.
class PairScreen extends StatefulWidget {
  const PairScreen({super.key, required this.uri});
  final String uri;

  @override
  State<PairScreen> createState() => _PairScreenState();
}

enum _Step { checking, found, claiming, confirm, done, failed }

class _PairScreenState extends State<PairScreen> {
  _Step _step = _Step.checking;
  OfferInfo? _offer;
  ClaimInfo? _claim;
  PairedServer? _server;
  String _error = '';
  Timer? _timer;
  DateTime? _deadline;
  final _name = TextEditingController();

  @override
  void initState() {
    super.initState();
    _name.text = switch (platformName) { 'android' => 'Telemóvel Android', 'ios' => 'iPhone', _ => 'Computador' };
    _inspect();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _name.dispose();
    super.dispose();
  }

  void _fail(String message) {
    _timer?.cancel();
    if (!mounted) return;
    setState(() {
      _step = _Step.failed;
      _error = message;
    });
  }

  Future<void> _inspect() async {
    try {
      final offer = await AppScope.read(context).core.inspectPairUri(widget.uri);
      if (!mounted) return;
      setState(() {
        _offer = offer;
        _step = _Step.found;
      });
    } catch (e) {
      _fail('Este QR code não é um código Vigil válido. $e');
    }
  }

  Future<void> _claimNow() async {
    final core = AppScope.read(context).core;
    setState(() => _step = _Step.claiming);
    try {
      final claim = await core.claim(widget.uri, deviceName: _name.text.trim(), platform: platformName);
      if (!mounted) return;
      setState(() {
        _claim = claim;
        _step = _Step.confirm;
      });
      _deadline = DateTime.now().add(const Duration(minutes: 5));
      _timer = Timer.periodic(const Duration(seconds: 2), (_) => _poll());
    } catch (e) {
      _fail('Não foi possível verificar o servidor. Nada foi guardado. $e');
    }
  }

  bool _polling = false;

  Future<void> _poll() async {
    if (_polling || _claim == null) return;
    if (DateTime.now().isAfter(_deadline!)) return _fail('O pedido expirou. Gere um novo QR code no Keel.');
    _polling = true;
    final state = AppScope.read(context);
    try {
      final result = await state.core.pollStatus(_claim!);
      switch (result.phase) {
        case PairPhase.pending:
          break;
        case PairPhase.rejected:
          _fail('O pedido foi recusado no Keel.');
        case PairPhase.expired:
          _fail('O pedido expirou. Gere um novo QR code no Keel.');
        case PairPhase.approved:
          _timer?.cancel();
          await state.addServers([result.server!]);
          if (mounted) {
            setState(() {
              _server = result.server;
              _step = _Step.done;
            });
          }
      }
    } catch (e) {
      _fail('A ligação ao servidor falhou. $e');
    } finally {
      _polling = false;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 34),
            child: switch (_step) {
              _Step.checking || _Step.claiming => const Center(child: CircularProgressIndicator(color: VigilColors.gold)),
              _Step.found => _found(),
              _Step.confirm => _confirm(),
              _Step.done => _done(),
              _Step.failed => _failed(),
            },
          ),
        ),
      );

  Widget _found() {
    final o = _offer!;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Eyebrow('Passo 2 de 4'),
      const SizedBox(height: 8),
      const Headline('Servidor encontrado'),
      const SizedBox(height: 22),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(Uri.parse(o.url).host, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(o.url, style: const TextStyle(fontFamily: monoFamily, fontSize: 11.5, color: VigilColors.muted)),
            const SizedBox(height: 14),
            const Text('A chave do servidor vem no QR code e será verificada na resposta.', style: TextStyle(fontSize: 12.5, color: VigilColors.ok)),
            const SizedBox(height: 6),
            Text('Chave ${o.fingerprint}', style: const TextStyle(fontFamily: monoFamily, fontSize: 11, color: VigilColors.muted)),
          ]),
        ),
      ),
      if (o.plainHttp) ...[
        const SizedBox(height: 12),
        const InfoPanel(
          icon: Icons.warning_amber_rounded,
          color: VigilColors.warn,
          text: 'Ligação sem HTTPS numa rede privada. Os pedidos continuam assinados por este dispositivo, mas as respostas não são cifradas. Use só em redes que controla.',
        ),
      ],
      const SizedBox(height: 22),
      TextField(
        controller: _name,
        maxLength: 60,
        decoration: const InputDecoration(labelText: 'Nome deste dispositivo no Keel', border: OutlineInputBorder()),
      ),
      const Spacer(),
      FilledButton(onPressed: _claimNow, child: const Text('Continuar')),
    ]);
  }

  Widget _confirm() {
    final sas = _claim!.sas;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Eyebrow('Passo 3 de 4'),
      const SizedBox(height: 8),
      const Headline('Confirme no Keel'),
      const SizedBox(height: 8),
      const Muted('No Keel, confirme que o código abaixo é igual ao mostrado no painel e clique em Autorizar.'),
      const Spacer(),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < sas.length; i++) ...[
          if (i == 3) const SizedBox(width: 14),
          Container(
            width: 46,
            height: 62,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: VigilColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: VigilColors.line2),
            ),
            child: Text(sas[i], style: const TextStyle(fontFamily: monoFamily, fontSize: 28, fontWeight: FontWeight.w500)),
          ),
        ],
      ]),
      const SizedBox(height: 26),
      const Muted('Um QR fotografado por outra pessoa não basta: o emparelhamento só termina com a confirmação no painel do servidor.', size: 13),
      const Spacer(),
      // Waiting state, not an action: muted text (6.59:1) with a progress indicator.
      const OutlinedButton(
        onPressed: null,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: VigilColors.muted)),
          SizedBox(width: 12),
          Text('A aguardar confirmação…'),
        ]),
      ),
    ]);
  }

  Widget _done() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Spacer(),
        const Icon(Icons.check_circle_outline, size: 72, color: VigilColors.ok),
        const SizedBox(height: 22),
        Text('${_server!.name} emparelhado.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Muted(
          'Permissão ${_server!.isAdmin ? 'Administrador' : 'Operador'}. A chave deste dispositivo foi criada aqui e fica no cofre do sistema.',
        ),
        const Spacer(),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Ver servidores')),
      ]);

  Widget _failed() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Spacer(),
        const Icon(Icons.gpp_bad_outlined, size: 64, color: VigilColors.critical),
        const SizedBox(height: 18),
        const Text('Emparelhamento interrompido', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Muted(_error),
        const Spacer(),
        OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Fechar')),
      ]);
}
