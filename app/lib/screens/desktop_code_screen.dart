// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:f5f8a190cfd691cd - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../core/models.dart';
import '../theme.dart';
import '../widgets/pair_chrome.dart';
import '../widgets/rings.dart';
import 'account_screen.dart' show defaultDeviceName;

/// "Adicionar com código": pairs this computer with a server without a phone (contract section 1.1).
///
/// The administrator creates a desktop offer in Keel and copies the `vigil://pair` code. The code carries
/// Keel's key, so this computer pins it exactly as a phone does from the QR code; the claim, the signature
/// check, the 6-digit code and the approval in Keel are the same. The code is a secret for its 5 minutes.
class DesktopCodeScreen extends StatefulWidget {
  const DesktopCodeScreen({super.key});

  @override
  State<DesktopCodeScreen> createState() => _DesktopCodeScreenState();
}

enum _Step { paste, claiming, waiting, done, failed }

class _DesktopCodeScreenState extends State<DesktopCodeScreen> {
  final _code = TextEditingController();
  late final _name = TextEditingController(text: defaultDeviceName());
  _Step _step = _Step.paste;
  String? _error;
  String? _host;
  ClaimInfo? _claim;
  PairedServer? _server;
  Timer? _poll;
  DateTime? _until;

  @override
  void dispose() {
    _poll?.cancel();
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) setState(() => _code.text = data!.text!.trim());
  }

  Future<void> _start() async {
    final core = AppScope.read(context).core;
    final code = _code.text.trim();
    final name = _name.text.trim();
    if (!code.startsWith('vigil://pair?')) {
      setState(() => _error = 'Isto não é um código Vigil. No Keel, copie o código completo, que começa por vigil://pair.');
      return;
    }
    if (name.isEmpty || name.length > 60) {
      setState(() => _error = 'Dê um nome a este computador (até 60 caracteres).');
      return;
    }
    setState(() {
      _step = _Step.claiming;
      _error = null;
    });
    try {
      final offer = await core.inspectPairUri(code);
      _host = Uri.tryParse(offer.url)?.host;
      final claim = await core.claimDesktop(code, deviceName: name, platform: platformName);
      if (!mounted) return;
      _code.clear(); // The code is single use and secret; do not keep it on screen.
      setState(() {
        _claim = claim;
        _step = _Step.waiting;
        _until = DateTime.now().add(const Duration(minutes: 5));
      });
      _poll = Timer.periodic(const Duration(seconds: 2), (_) => _check());
    } catch (e) {
      if (mounted) {
        setState(() {
          _step = _Step.paste;
          _error = 'O Keel não aceitou o código. Confirme que é um código para computador e que não passou de 5 minutos. $e';
        });
      }
    }
  }

  Future<void> _check() async {
    final state = AppScope.read(context);
    final claim = _claim;
    if (claim == null) return;
    if (_until != null && DateTime.now().isAfter(_until!)) {
      _poll?.cancel();
      setState(() {
        _step = _Step.failed;
        _error = 'O pedido expirou sem aprovação no Keel.';
      });
      return;
    }
    try {
      final r = await state.core.pollStatus(claim);
      switch (r.phase) {
        case PairPhase.pending:
          return;
        case PairPhase.approved:
          _poll?.cancel();
          await state.addServers([r.server!]);
          if (mounted) {
            setState(() {
              _server = r.server;
              _step = _Step.done;
            });
          }
        case PairPhase.rejected || PairPhase.expired:
          _poll?.cancel();
          if (mounted) {
            setState(() {
              _step = _Step.failed;
              _error = r.phase == PairPhase.rejected ? 'O administrador recusou este computador no Keel.' : 'O pedido expirou.';
            });
          }
      }
    } catch (_) {
      // Keep polling: a dropped request does not end the pairing.
    }
  }

  // Canvas pairing chrome (Mobile-Pair): paste the code (step 0), confirm the 6-digit code in Keel (1), done (2).
  @override
  Widget build(BuildContext context) => switch (_step) {
        _Step.paste || _Step.claiming => PairStepScaffold(
            step: 0,
            steps: 3,
            scroll: true,
            content: _pasteView(),
            bottom: [
              FilledButton(onPressed: _step == _Step.claiming ? null : _start, child: Text(_step == _Step.claiming ? 'A verificar…' : 'Continuar')),
            ],
          ),
        _Step.waiting => PairStepScaffold(step: 1, steps: 3, content: _waitingView(), bottom: const [
            OutlinedButton(
              onPressed: null,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: VigilColors.muted)),
                SizedBox(width: 12),
                Text('A aguardar confirmação…'),
              ]),
            ),
          ]),
        _Step.done => PairStepScaffold(
            step: 2,
            steps: 3,
            content: _doneView(),
            bottom: [FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Ver servidores'))],
          ),
        _Step.failed => PairStepScaffold(step: 0, steps: 3, content: _failedView(), bottom: [
            FilledButton(
              onPressed: () => setState(() {
                _step = _Step.paste;
                _error = null;
                _claim = null;
              }),
              child: const Text('Tentar com outro código'),
            ),
          ]),
      };

  List<Widget> _pasteView() => [
        const PairHeading(
          eyebrow: 'Adicionar com código',
          title: 'Emparelhar este computador sem telemóvel',
          body: 'No Keel, em Definições › Vigil › Emparelhar dispositivo, escolha «Computador», confirme a palavra-passe e o código de dois passos, e copie o código. É válido durante 5 minutos.',
        ),
        const SizedBox(height: 22),
        TextField(
          controller: _code,
          minLines: 2,
          maxLines: 4,
          style: const TextStyle(fontFamily: monoFamily, fontSize: 12.5),
          decoration: pairInput('Código do Keel (vigil://pair?...)').copyWith(
            suffixIcon: IconButton(tooltip: 'Colar', icon: const Icon(Icons.content_paste), onPressed: _paste),
          ),
        ),
        const SizedBox(height: 12),
        TextField(controller: _name, maxLength: 60, decoration: pairInput('Nome deste computador')),
        if (_error != null) ...[const SizedBox(height: 12), InfoPanel(icon: Icons.error_outline, color: VigilColors.critical, text: _error!)],
        const SizedBox(height: 16),
        const InfoPanel(
          icon: Icons.shield_outlined,
          text: 'O código traz a chave do Keel, por isso este computador confirma a identidade do servidor como um telemóvel faria com o QR code. Não envie o código por mensagem ou e-mail. Nada fica emparelhado sem aprovação no Keel.',
        ),
      ];

  List<Widget> _waitingView() => [
        PairHeading(
          eyebrow: 'Confirmar no Keel',
          title: 'Código de verificação',
          body: 'No Keel${_host == null ? '' : ' ($_host)'}, confirme que aparece exatamente este código e carregue em Aprovar.',
        ),
        const Spacer(),
        CodeBoxes(_claim!.sas),
        const SizedBox(height: 14),
        const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.check_rounded, size: 16, color: VigilColors.ok),
          SizedBox(width: 6),
          Text('Chave do servidor verificada', style: TextStyle(fontSize: 12.5, color: VigilColors.ok)),
        ]),
        const Spacer(),
      ];

  List<Widget> _doneView() => [
        const Spacer(),
        Center(
          child: SizedBox.square(
            dimension: 170,
            child: Stack(children: [
              Center(child: ServerRings(kind: _server?.kind ?? HardwareKind.unknown, size: 160)),
              const Positioned(right: 0, bottom: 4, child: PairSuccessMark(size: 46)),
            ]),
          ),
        ),
        const SizedBox(height: 22),
        PairedTitle(_server?.name ?? 'Servidor', word: 'adicionado.'),
        const SizedBox(height: 10),
        const Muted('Este computador tem o seu próprio acesso. Não pode autorizar outros dispositivos: isso continua a ser feito a partir de um telemóvel.'),
        const Spacer(),
      ];

  List<Widget> _failedView() => [
        const Spacer(),
        const Icon(Icons.error_outline, size: 64, color: VigilColors.critical),
        const SizedBox(height: 18),
        Text(_error ?? 'O emparelhamento não terminou.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const Spacer(),
      ];
}
