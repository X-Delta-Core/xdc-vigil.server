// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:015c2338980e6a13 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/models.dart';
import '../theme.dart';
import '../widgets/pair_chrome.dart';
import '../widgets/rings.dart';
import 'server_screen.dart';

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

  // Canvas Mobile-Pair: scan (step 0, ScannerScreen), server found (1), 6-digit code and confirmation in Keel
  // (2), paired (3).
  @override
  Widget build(BuildContext context) => switch (_step) {
        _Step.checking || _Step.claiming => PairStepScaffold(
            step: _step == _Step.checking ? 1 : 2,
            steps: 4,
            content: const [Expanded(child: Center(child: CircularProgressIndicator(color: VigilColors.gold)))],
          ),
        _Step.found => _found(),
        _Step.confirm => _confirm(),
        _Step.done => _done(),
        _Step.failed => _failed(),
      };

  Widget _found() {
    final o = _offer!;
    return PairStepScaffold(
      step: 1,
      steps: 4,
      scroll: true,
      content: [
        const PairHeading(eyebrow: 'Passo 2 de 3', title: 'Servidor encontrado'),
        const SizedBox(height: 22),
        ServerFoundCard(host: Uri.parse(o.url).host, url: o.url, fingerprint: o.fingerprint, verified: false),
        if (o.plainHttp) ...[
          const SizedBox(height: 12),
          const InfoPanel(
            icon: Icons.warning_amber_rounded,
            color: VigilColors.warn,
            text: 'Ligação sem HTTPS numa rede privada. Os pedidos continuam assinados por este dispositivo, mas as respostas não são cifradas. Use só em redes que controla.',
          ),
        ],
        const SizedBox(height: 22),
        TextField(controller: _name, maxLength: 60, decoration: pairInput('Nome deste dispositivo no Keel')),
        const SizedBox(height: 10),
        const Muted('É o nome que o administrador vê no Keel ao aprovar este dispositivo.', size: 12.5),
      ],
      bottom: [FilledButton(onPressed: _claimNow, child: const Text('Continuar'))],
    );
  }

  Widget _confirm() => PairStepScaffold(
        step: 2,
        steps: 4,
        content: [
          const PairHeading(
            eyebrow: 'Passo 3 de 3',
            title: 'Código de verificação',
            body: 'No Keel, confirme que aparece exatamente este código e carregue em Autorizar.',
          ),
          const Spacer(),
          CodeBoxes(_claim!.sas),
          const SizedBox(height: 14),
          const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.check_rounded, size: 16, color: VigilColors.ok),
            SizedBox(width: 6),
            Text('Chave do servidor verificada', style: TextStyle(fontSize: 12.5, color: VigilColors.ok)),
          ]),
          const SizedBox(height: 26),
          const Muted('Um QR fotografado por outra pessoa não basta: o emparelhamento só termina com a sua confirmação no painel do servidor.', size: 14),
          const Spacer(),
        ],
        bottom: const [
          // Waiting state, not an action: muted text (6.59:1) with a progress indicator.
          OutlinedButton(
            onPressed: null,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: VigilColors.muted)),
              SizedBox(width: 12),
              Flexible(child: Text('A aguardar confirmação…', overflow: TextOverflow.ellipsis)),
            ]),
          ),
        ],
      );

  Widget _done() {
    final s = _server!;
    return PairStepScaffold(
      step: 3,
      steps: 4,
      content: [
        const Spacer(),
        // The machine Keel reported, in its rings (the same picture as the fleet), with the sage check.
        Center(
          child: SizedBox.square(
            dimension: 170,
            child: Stack(children: [
              Center(child: ServerRings(kind: s.kind, size: 160)),
              const Positioned(right: 0, bottom: 4, child: PairSuccessMark(size: 46)),
            ]),
          ),
        ),
        const SizedBox(height: 22),
        PairedTitle(s.name),
        const SizedBox(height: 10),
        Muted(
          'Permissão ${s.isAdmin ? 'Administrador' : 'Operador'}. A chave deste dispositivo foi criada aqui e fica no cofre do sistema.',
        ),
        const Spacer(),
      ],
      bottom: [
        FilledButton(
          onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => ServerScreen(server: s))),
          child: const Text('Ver servidor'),
        ),
      ],
    );
  }

  Widget _failed() => PairStepScaffold(
        step: 1,
        steps: 4,
        content: [
          const Spacer(),
          const Icon(Icons.gpp_bad_outlined, size: 64, color: VigilColors.critical),
          const SizedBox(height: 18),
          const Text('Emparelhamento interrompido', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Muted(_error),
          const Spacer(),
        ],
        bottom: [OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Fechar'))],
      );
}
