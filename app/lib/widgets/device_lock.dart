// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:a8f376488e2a20a6 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../app_state.dart';
import '../core/secure_store.dart';
import '../theme.dart';

/// Local protection for the mobile UI. The Keel only supplies the minimum PIN length.
class DeviceLock extends StatefulWidget {
  const DeviceLock({super.key, required this.child});
  final Widget child;

  static VoidCallback configure(BuildContext context) => context.findAncestorStateOfType<_DeviceLockState>()!.configure;

  @override
  State<DeviceLock> createState() => _DeviceLockState();
}

class _DeviceLockState extends State<DeviceLock> with WidgetsBindingObserver {
  static const _prefix = 'xdc.vigil.applock.';
  final _store = SecureStore();
  final _bio = LocalAuthentication();
  final _input = TextEditingController();
  String? _pin, _first, _message;
  int _policy = 0, _digits = 6, _tries = 0, _retryAt = 0;
  bool _ready = false, _unlocked = false, _editing = false, _useBio = false, _hasBio = false, _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_read());
  }

  Future<void> _read() async {
    try {
      _pin = await _store.readText('${_prefix}pin');
      _policy = int.tryParse(await _store.readText('${_prefix}policy') ?? '') ?? 0;
      _useBio = await _store.readText('${_prefix}bio') == 'true';
      _tries = int.tryParse(await _store.readText('${_prefix}tries') ?? '') ?? 0;
      _retryAt = int.tryParse(await _store.readText('${_prefix}retry') ?? '') ?? 0;
      try {
        _hasBio = (Platform.isAndroid || Platform.isIOS) && (await _bio.getAvailableBiometrics()).isNotEmpty;
      } on PlatformException {
        _hasBio = false;
      }
      if (mounted) {
        setState(() {
          _message = null;
          _ready = true;
          _unlocked = _pin == null;
        });
      }
    } on PlatformException {
      if (mounted) setState(() => _message = 'O cofre do dispositivo está indisponível.');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && !_busy && _pin != null) {
      _input.clear();
      setState(() {
        _first = null;
        _unlocked = false;
      });
    }
  }

  void configure() => setState(() {
    _digits = max(_policy, _pin?.length ?? 6);
    _first = null;
    _editing = true;
  });

  Future<void> _submit(bool setup) async {
    if (_busy) return;
    final value = _input.text;
    final required = setup ? _digits : _pin?.length;
    if (value.length != required) {
      setState(() => _message = 'Introduz ${required ?? 6} dígitos.');
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_retryAt > now) {
      setState(() => _message = 'Tenta novamente daqui a ${((_retryAt - now) / 1000).ceil()} s.');
      return;
    }
    _input.clear();
    if (setup && _first != value) {
      setState(() {
        _message = _first == null ? null : 'Os códigos são diferentes. Começa novamente.';
        _first = _first == null ? value : null;
      });
      return;
    }
    setState(() => _busy = true);
    try {
      if (!setup && value != _pin) {
        _tries++;
        _retryAt = now + min(300000, _tries < 3 ? 0 : 5000 * (1 << min(_tries - 3, 6)));
        await _store.writeText('${_prefix}tries', '$_tries');
        await _store.writeText('${_prefix}retry', '$_retryAt');
        if (mounted) setState(() => _message = 'Código incorreto.');
        return;
      }
      if (setup) {
        await _store.writeText('${_prefix}pin', value);
        await _store.writeText('${_prefix}bio', '$_useBio');
        _pin = value;
      }
      await _unlock();
    } on PlatformException {
      if (mounted) setState(() => _message = 'Não foi possível guardar no cofre do dispositivo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlock() async {
    await _store.deleteText('${_prefix}tries');
    await _store.deleteText('${_prefix}retry');
    if (mounted) {
      setState(() {
        _tries = _retryAt = 0;
        _unlocked = true;
        _editing = false;
        _first = _message = null;
      });
    }
  }

  Future<void> _biometrics() async {
    setState(() => _busy = true);
    try {
      if (await _bio.authenticate(localizedReason: 'Desbloquear a Vigil',
          options: const AuthenticationOptions(biometricOnly: true))) {
        await _unlock();
      }
    } on PlatformException {
      if (mounted) setState(() => _message = 'Biometria indisponível. Introduz o código.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final policy = state.summaries.values.fold(0, (n, s) => max(n, s.pinDigits));
    final allChecked = state.loaded && state.servers.every((server) => state.summaries.containsKey(server.id));
    if (_ready && (policy > _policy || (allChecked && policy != _policy))) {
      _policy = policy;
      unawaited(_writePolicy());
    }
    final required = _policy > (_pin?.length ?? 0);
    final setup = _unlocked && (_editing || required);
    if (_ready && _unlocked && !setup) return widget.child;
    if (required && _digits < _policy) _digits = _policy;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: vigilTheme(),
      home: Scaffold(body: VigilBackdrop(child: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const VigilMark(size: 66),
            const SizedBox(height: 24),
            Headline(setup ? 'Proteger a Vigil' : 'Vigil bloqueada'),
            const SizedBox(height: 20),
            if (!_ready)
              if (_message == null) const CircularProgressIndicator() else OutlinedButton(onPressed: _read, child: const Text('Voltar a tentar'))
            else ...[
              if (setup && _policy < 6 && _first == null)
                SegmentedButton<int>(
                  segments: const [ButtonSegment(value: 4, label: Text('4 dígitos')), ButtonSegment(value: 6, label: Text('6 dígitos'))],
                  selected: {_digits}, onSelectionChanged: _busy ? null : (values) => setState(() {
                    _digits = values.single;
                    _input.clear();
                  }),
                ),
              const SizedBox(height: 16),
              _CodePad(
                controller: _input,
                digits: setup ? _digits : _pin?.length ?? 6,
                label: setup && _first != null ? 'Confirmar código' : 'Código',
                enabled: !_busy,
                onSubmit: () => _submit(setup),
              ),
              if (setup && _hasBio)
                SwitchListTile(title: const Text('Rosto ou impressão digital'), value: _useBio,
                    onChanged: _busy ? null : (value) => setState(() => _useBio = value)),
              const SizedBox(height: 16),
              FilledButton(onPressed: _busy ? null : () => _submit(setup), child: Text(setup ? 'Continuar' : 'Desbloquear')),
              if (!setup && _useBio && _hasBio)
                TextButton(onPressed: _busy ? null : _biometrics, child: const Text('Usar biometria')),
              if (_editing && !required && setup)
                TextButton(onPressed: _busy ? null : () => setState(() {
                  _editing = false;
                  _first = _message = null;
                  _input.clear();
                }), child: const Text('Cancelar')),
            ],
            if (_message != null) Padding(padding: const EdgeInsets.only(top: 14), child: Text(_message!, textAlign: TextAlign.center)),
          ]),
        ),
      ))))),
    );
  }

  Future<void> _writePolicy() async {
    try {
      await _store.writeText('${_prefix}policy', '$_policy');
    } on PlatformException {
      if (mounted) setState(() => _message = 'Não foi possível guardar a política no cofre.');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _input.dispose();
    super.dispose();
  }
}

class _CodePad extends StatelessWidget {
  const _CodePad({required this.controller, required this.digits, required this.label,
    required this.enabled, required this.onSubmit});

  final TextEditingController controller;
  final int digits;
  final String label;
  final bool enabled;
  final VoidCallback onSubmit;

  void _key(int digit) {
    final old = controller.text;
    if (digit < 0) {
      if (old.isNotEmpty) controller.text = old.substring(0, old.length - 1);
      return;
    }
    if (old.length == digits) return;
    unawaited(HapticFeedback.selectionClick());
    controller.text = '$old$digit';
    if (controller.text.length == digits) onSubmit();
  }

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 160);
    return Column(children: [
      Text(label, style: const TextStyle(color: VigilColors.muted)),
      SizedBox(height: 52, child: Stack(alignment: Alignment.center, children: [
        Opacity(
          opacity: 0,
          alwaysIncludeSemantics: true,
          child: TextField(
            enabled: enabled, controller: controller, obscureText: true,
            keyboardType: TextInputType.none, enableInteractiveSelection: false,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(digits)],
            textInputAction: TextInputAction.done, onSubmitted: (_) => onSubmit(),
            decoration: InputDecoration(labelText: label),
          ),
        ),
        IgnorePointer(child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (_, value, __) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (int i = 0; i < digits; i++)
              AnimatedContainer(
                duration: duration, width: 14, height: 14,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: VigilColors.gold),
                  color: i < value.text.length ? VigilColors.gold : Colors.transparent),
              ),
          ]),
        )),
      ])),
      for (final row in const [[1, 2, 3], [4, 5, 6], [7, 8, 9], [-2, 0, -1]])
        Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final digit in row)
            SizedBox(width: 76, height: 55, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
              child: digit == -2 ? null : VigilGlass(radius: 27, child: TextButton(
                onPressed: enabled ? () => _key(digit) : null,
                child: digit < 0
                    ? const Icon(Icons.backspace_outlined, semanticLabel: 'Apagar dígito', size: 20)
                    : Text('$digit', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w500)),
              )),
            )),
        ])),
    ]);
  }
}
