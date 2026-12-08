// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:eb3be18e2a07acb9 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../account/account_api.dart';
import '../account/account_service.dart';
import '../account/auto_delegate.dart';
import '../app_state.dart';
import '../theme.dart';
import '../widgets/sign_in_buttons.dart';

/// The optional Vigil account: sign in, approve new devices, see the devices and the sync status.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key, required this.account});
  final AccountService account;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: account,
        builder: (context, _) => Scaffold(
          appBar: AppBar(title: const Text('Conta Vigil')),
          body: SafeArea(
            child: switch (account.phase) {
              AccountPhase.signedOut => _SignedOut(account: account),
              AccountPhase.pending => _Pending(account: account),
              AccountPhase.trusted => _Trusted(account: account),
            },
          ),
        ),
      );
}

String defaultDeviceName() {
  if (Platform.isAndroid) return 'Telemóvel Android';
  if (Platform.isIOS) return 'iPhone';
  final raw = Platform.localHostname.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '').trim();
  final name = raw.isEmpty ? 'Computador' : raw;
  return name.length > 60 ? name.substring(0, 60) : name;
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.text);
  final String? text;

  @override
  Widget build(BuildContext context) => text == null
      ? const SizedBox.shrink()
      : Padding(padding: const EdgeInsets.only(bottom: 12), child: InfoPanel(icon: Icons.error_outline, color: VigilColors.critical, text: text!));
}

// ---- Signed out --------------------------------------------------------------------------------------

class _SignedOut extends StatefulWidget {
  const _SignedOut({required this.account});
  final AccountService account;

  @override
  State<_SignedOut> createState() => _SignedOutState();
}

class _SignedOutState extends State<_SignedOut> {
  late final TextEditingController _name = TextEditingController(text: defaultDeviceName());
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _totp = TextEditingController();
  bool _usePassword = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _totp.dispose();
    super.dispose();
  }

  String? get _deviceName {
    final name = _name.text.trim();
    return name.isEmpty || name.length > 60 ? null : name;
  }

  Future<void> _google() async {
    final name = _deviceName;
    if (name != null) await widget.account.signIn('google', name: name);
  }

  Future<void> _xdc() async {
    final name = _deviceName;
    if (name == null || _email.text.trim().isEmpty || _password.text.isEmpty) return;
    final ok = await widget.account.signInPassword(_email.text.trim(), _password.text, totp: _totp.text.trim().isEmpty ? null : _totp.text.trim(), name: name);
    if (ok) {
      _password.clear();
      _totp.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.account;
    return ListView(padding: const EdgeInsets.fromLTRB(22, 8, 22, 34), children: [
      const Eyebrow('Opcional'),
      const SizedBox(height: 8),
      const Headline('A mesma frota em todos os seus dispositivos'),
      const SizedBox(height: 10),
      const Muted('A conta sincroniza a lista de servidores entre os seus dispositivos e deixa o telemóvel entregar um servidor ao computador sem estarem na mesma rede. O Vigil funciona sem conta.'),
      const SizedBox(height: 16),
      const InfoPanel(
        icon: Icons.lock_outline,
        text: 'A conta nunca dá acesso a um servidor. Cada dispositivo continua a ser emparelhado no Keel, com a sua própria chave. O servidor da conta só guarda a lista cifrada, com uma chave que nunca sai dos seus dispositivos.',
      ),
      const SizedBox(height: 18),
      TextField(
        controller: _name,
        maxLength: 60,
        decoration: const InputDecoration(labelText: 'Nome deste dispositivo', border: OutlineInputBorder()),
      ),
      const SizedBox(height: 8),
      _ErrorLine(a.error),
      if (_usePassword) ...[
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(labelText: 'E-mail da conta X Delta Core', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          obscureText: true,
          autofillHints: const [AutofillHints.password],
          decoration: const InputDecoration(labelText: 'Palavra-passe', border: OutlineInputBorder()),
        ),
        if (a.needsTotp || _totp.text.isNotEmpty) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _totp,
            keyboardType: TextInputType.number,
            maxLength: 6,
            autofillHints: const [AutofillHints.oneTimeCode],
            decoration: const InputDecoration(labelText: 'Código de verificação em dois passos', border: OutlineInputBorder()),
          ),
        ],
        const SizedBox(height: 12),
      ],
      if (a.busy) ...[
        const Center(child: CircularProgressIndicator(color: VigilColors.gold)),
        const SizedBox(height: 10),
        if (!_usePassword) const Muted('Conclua o início de sessão no navegador e volte a esta app.', size: 13),
      ] else if (_usePassword) ...[
        FilledButton(onPressed: _xdc, child: const Text('Iniciar sessão')),
        const SizedBox(height: 10),
        TextButton(onPressed: () => setState(() => _usePassword = false), child: const Text('Voltar')),
      ] else ...[
        GoogleSignInButton(onPressed: _google),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => setState(() => _usePassword = true),
          child: const Text('Iniciar sessão com a conta X Delta Core'),
        ),
      ],
      const SizedBox(height: 18),
      const InfoPanel(
        icon: Icons.info_outline,
        color: VigilColors.warn,
        text: 'Se perder todos os dispositivos ligados à conta, a lista sincronizada não pode ser recuperada por ninguém, nem pela X Delta Core: a conta recomeça com uma lista vazia. Os servidores voltam a ser emparelhados no Keel.',
      ),
    ]);
  }
}

// ---- Pending: this device waits for approval on another one ------------------------------------------

class _Pending extends StatefulWidget {
  const _Pending({required this.account});
  final AccountService account;

  @override
  State<_Pending> createState() => _PendingState();
}

class _PendingState extends State<_Pending> {
  Timer? _timer;
  LinkProgress? _progress;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
  }

  Future<void> _begin() async {
    if (!widget.account.linkStarted) await widget.account.startLink();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _poll());
  }

  Future<void> _poll() async {
    final p = await widget.account.pollLink();
    if (!mounted || p == null) return;
    setState(() => _progress = p);
    if (p.state != 'waiting' && p.state != 'answered' && p.state != 'revealed') _timer?.cancel();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _reset() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Começar com uma lista vazia?'),
        content: const Text(
            'Sem outro dispositivo ligado, a lista sincronizada não pode ser aberta: a chave só existia nesses dispositivos. '
            'Se continuar, a lista guardada é apagada e os outros dispositivos saem da conta. '
            'Os servidores emparelhados em cada dispositivo continuam a funcionar.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Começar do zero')),
        ],
      ),
    );
    if (yes == true) await widget.account.resetVault();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.account;
    final p = _progress;
    final rejected = p?.state == 'rejected' || p?.state == 'expired';
    return ListView(padding: const EdgeInsets.fromLTRB(22, 8, 22, 34), children: [
      const Eyebrow('Adicionar este dispositivo'),
      const SizedBox(height: 8),
      Headline(rejected ? 'Pedido recusado ou expirado' : 'Aprove este dispositivo noutro'),
      const SizedBox(height: 10),
      Muted(rejected
          ? 'Termine a sessão e volte a tentar, ou comece com uma lista vazia.'
          : 'Abra o Vigil num dispositivo já ligado à conta, em Conta Vigil, e aceite o pedido de «${a.deviceName}».'),
      const SizedBox(height: 22),
      if (p?.sas != null) ...[
        Center(child: SasCode(p!.sas!)),
        const SizedBox(height: 12),
        Muted('Confirme que «${p.approverName ?? 'o outro dispositivo'}» mostra exatamente o mesmo código antes de aprovar lá.', size: 13.5),
      ] else if (!rejected)
        const Center(child: CircularProgressIndicator(color: VigilColors.gold)),
      const SizedBox(height: 22),
      _ErrorLine(a.error),
      OutlinedButton(onPressed: a.busy ? null : _reset, child: const Text('Não tenho outro dispositivo')),
      const SizedBox(height: 10),
      TextButton(onPressed: a.busy ? null : a.signOut, child: const Text('Cancelar e terminar sessão')),
    ]);
  }
}

/// Six digits, large and spaced, as on the pairing screen.
class SasCode extends StatelessWidget {
  const SasCode(this.code, {super.key});
  final String code;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Código ${code.split('').join(' ')}',
        excludeSemantics: true,
        child: Text('${code.substring(0, 3)} ${code.substring(3)}',
            style: const TextStyle(fontFamily: monoFamily, fontSize: 44, fontWeight: FontWeight.w800, letterSpacing: 6, color: VigilColors.gold)),
      );
}

// ---- Trusted: status, requests, devices --------------------------------------------------------------

String _platformLabel(String p) => switch (p) {
      'android' => 'Android',
      'ios' => 'iPhone',
      'macos' => 'Mac',
      'windows' => 'Windows',
      'linux' => 'Linux',
      _ => p,
    };

IconData _platformIcon(String p) => switch (p) {
      'android' || 'ios' => Icons.smartphone,
      _ => Icons.laptop_outlined,
    };

String _time(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class _Trusted extends StatefulWidget {
  const _Trusted({required this.account});
  final AccountService account;

  @override
  State<_Trusted> createState() => _TrustedState();
}

class _TrustedState extends State<_Trusted> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.account.syncNow());
    // New devices ask while this screen is open; there are no push notifications in v1.
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => widget.account.refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<bool> _confirm(String title, String text, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
          ],
        ),
      ) ==
      true;

  @override
  Widget build(BuildContext context) {
    final a = widget.account;
    final nav = Navigator.of(context);
    return RefreshIndicator(
      color: VigilColors.gold,
      onRefresh: a.syncNow,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 34), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Icon(a.error == null ? Icons.cloud_done_outlined : Icons.cloud_off_outlined, color: a.error == null ? VigilColors.ok : VigilColors.warn),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    a.busy
                        ? 'A sincronizar…'
                        : a.lastSync == null
                            ? 'Ainda não sincronizado'
                            : 'Sincronizado às ${_time(a.lastSync!)}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text('Sessão iniciada com ${a.provider == 'xdc' ? 'a conta X Delta Core' : 'o Google'} · ${a.deviceName}',
                      style: const TextStyle(fontSize: 12.5, color: VigilColors.muted)),
                ]),
              ),
              IconButton(tooltip: 'Sincronizar agora', onPressed: a.busy ? null : a.syncNow, icon: const Icon(Icons.sync)),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        _ErrorLine(a.error),
        for (final r in a.requests) ...[
          Card(
            child: ListTile(
              leading: Icon(_platformIcon(r.platform), color: VigilColors.gold),
              title: Text('«${r.name}» quer entrar na conta', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(_platformLabel(r.platform)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => nav.push(MaterialPageRoute<void>(builder: (_) => LinkApproveScreen(account: a, request: r))),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (context.getInheritedWidgetOfExactType<AppScope>()?.notifier?.delegator case final d?)
          ListenableBuilder(listenable: d, builder: (context, _) => DeliveryList(deliveries: d.deliveries)),
        const Padding(padding: EdgeInsets.fromLTRB(6, 10, 6, 8), child: Eyebrow('Dispositivos')),
        for (final d in a.devices)
          ListTile(
            leading: Icon(_platformIcon(d.platform), color: d.trusted ? VigilColors.ok : VigilColors.muted),
            title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text([
              _platformLabel(d.platform),
              if (d.id == a.deviceId) 'este dispositivo',
              if (!d.trusted) 'a aguardar aprovação',
              if (d.lastSeen != null && d.id != a.deviceId) 'visto às ${_time(d.lastSeen!)} de ${d.lastSeen!.day}/${d.lastSeen!.month}',
            ].join(' · ')),
            trailing: d.id == a.deviceId || !d.trusted
                ? null
                : IconButton(
                    tooltip: 'Remover',
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () async {
                      if (await _confirm(
                          'Remover «${d.name}»?',
                          'O dispositivo sai da conta e a chave da lista é trocada, para que não consiga ler o que for sincronizado depois. '
                              'Para lhe retirar o acesso a um servidor, revogue-o também no Keel, em Definições › Vigil.',
                          'Remover')) {
                        await a.revoke(d.id);
                      }
                    },
                  ),
          ),
        const SizedBox(height: 22),
        OutlinedButton(
          onPressed: a.busy
              ? null
              : () async {
                  if (await _confirm('Terminar sessão neste dispositivo?', 'Os servidores emparelhados aqui continuam a funcionar. A lista deixa de sincronizar neste dispositivo.', 'Terminar sessão')) {
                    await a.signOut();
                  }
                },
          child: const Text('Terminar sessão neste dispositivo'),
        ),
        const SizedBox(height: 10),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: VigilColors.critical),
          onPressed: a.busy
              ? null
              : () async {
                  if (await _confirm('Apagar a conta?', 'A lista sincronizada e todos os dispositivos da conta são apagados do servidor. Os servidores emparelhados em cada dispositivo continuam a funcionar.', 'Apagar conta')) {
                    await a.deleteAccount();
                  }
                },
          child: const Text('Apagar a conta'),
        ),
      ]),
    );
  }
}

/// Phone: servers handed to the account's computers, so the user sees what went where.
class DeliveryList extends StatelessWidget {
  const DeliveryList({super.key, required this.deliveries});
  final List<Delivery> deliveries;

  @override
  Widget build(BuildContext context) {
    if (deliveries.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Padding(padding: EdgeInsets.fromLTRB(6, 10, 6, 4), child: Eyebrow('Entregas aos computadores')),
      const Padding(
        padding: EdgeInsets.fromLTRB(6, 0, 6, 6),
        child: Muted('Com o Vigil aberto, este telemóvel autoriza no Keel cada computador aprovado na conta e entrega-lhe os servidores onde é Administrador.', size: 13),
      ),
      for (final d in deliveries)
        ListTile(
          dense: true,
          leading: Icon(
            switch (d.state) {
              DeliveryState.delivered => Icons.check_circle_outline,
              DeliveryState.waiting => Icons.schedule,
              DeliveryState.operatorOnly => Icons.block,
              DeliveryState.failed => Icons.error_outline,
            },
            color: switch (d.state) {
              DeliveryState.delivered => VigilColors.ok,
              DeliveryState.waiting => VigilColors.gold,
              DeliveryState.operatorOnly => VigilColors.muted,
              DeliveryState.failed => VigilColors.critical,
            },
          ),
          title: Text('${d.server} → ${d.computer}', style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(d.detail ?? (d.state == DeliveryState.delivered ? 'No computador.' : '')),
        ),
    ]);
  }
}

// ---- Approving a new device --------------------------------------------------------------------------

class LinkApproveScreen extends StatefulWidget {
  const LinkApproveScreen({super.key, required this.account, required this.request});
  final AccountService account;
  final LinkRequest request;

  @override
  State<LinkApproveScreen> createState() => _LinkApproveScreenState();
}

class _LinkApproveScreenState extends State<LinkApproveScreen> {
  String? _code;
  Timer? _timer;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    if (!await widget.account.answer(widget.request.link)) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 2), (_) async {
      final code = await widget.account.codeFor(widget.request.link);
      if (code != null) {
        _timer?.cancel();
        if (mounted) setState(() => _code = code);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.account;
    final r = widget.request;
    final nav = Navigator.of(context);
    return ListenableBuilder(
      listenable: a,
      builder: (context, _) => Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(22, 0, 22, 34), children: [
            const Eyebrow('Novo dispositivo'),
            const SizedBox(height: 8),
            Headline('Aprovar «${r.name}»?'),
            const SizedBox(height: 10),
            const Muted('Só aprove se pediu isto agora e se o código abaixo for igual ao que aparece no outro dispositivo. Aprovar dá-lhe a lista de servidores, nunca acesso a um servidor.'),
            const SizedBox(height: 26),
            if (_code != null)
              Center(child: SasCode(_code!))
            else if (!_failed)
              const Center(child: CircularProgressIndicator(color: VigilColors.gold)),
            const SizedBox(height: 26),
            _ErrorLine(a.error),
            FilledButton(
              onPressed: _code == null || a.busy
                  ? null
                  : () async {
                      if (await a.approve(r.link)) nav.pop();
                    },
              child: const Text('Os códigos são iguais · Aprovar'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: a.busy
                  ? null
                  : () async {
                      await a.reject(r.link);
                      nav.pop();
                    },
              child: const Text('Recusar'),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Opens the account screen (signed in or not).
void openAccount(BuildContext context) {
  final account = AppScope.read(context).account;
  if (account == null) return;
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AccountScreen(account: account)));
}
