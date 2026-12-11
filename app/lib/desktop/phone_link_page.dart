// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:448872760282358f - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../app_state.dart';
import '../theme.dart';
import '../sync/device_link.dart';
import 'firewall.dart';
import 'notch_style.dart';

/// Computer: link a phone once (QR code), then every server paired on that phone arrives here by itself.
/// The phone delivers straight to this computer over Tailscale, without a relay.
class PhoneLinkPage extends StatefulWidget {
  const PhoneLinkPage({super.key});

  @override
  State<PhoneLinkPage> createState() => _PhoneLinkPageState();
}

class _PhoneLinkPageState extends State<PhoneLinkPage> {
  String? _code;
  String? _error;
  bool _confirmForget = false;

  /// The phone whose "Remover" is waiting for its confirmation.
  String? _confirmPhone;

  /// Windows Firewall rule for linked phones: null while unknown or not Windows.
  bool? _firewall;
  bool _firewallBusy = false;

  LinkReceiver? _receiver;

  /// A code belongs to the first phone that uses it: show a fresh one for the next phone.
  void _renewIfUsed() {
    final code = _code;
    if (code != null && (_receiver?.isUsed(code) ?? false)) {
      _code = null;
      _makeCode();
    }
  }

  @override
  void dispose() {
    _receiver?.removeListener(_renewIfUsed);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _receiver = AppScope.read(context).linkReceiver?..addListener(_renewIfUsed);
    _makeCode();
    if (LinkFirewall.supported && !AppScope.read(context).core.isDemo) {
      LinkFirewall.present().then((v) => mounted ? setState(() => _firewall = v) : null);
    }
  }

  Future<void> _allowFirewall() async {
    setState(() => _firewallBusy = true);
    final ok = await LinkFirewall.add();
    if (mounted) {
      setState(() {
        _firewall = ok;
        _firewallBusy = false;
      });
    }
  }

  Future<void> _makeCode() async {
    final state = AppScope.read(context);
    final r = state.linkReceiver;
    if (state.core.isDemo) {
      setState(() => _code = 'vigil://delegate?v=1&demo=1');
      return;
    }
    if (r == null) {
      setState(() => _error = 'A ligação ao telemóvel não arrancou neste computador.');
      return;
    }
    try {
      final code = await r.newCode();
      if (mounted) setState(() => _code = code);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final r = state.linkReceiver;
    String hm(DateTime t) =>
        '${t.day.toString().padLeft(2, '0')}/${t.month.toString().padLeft(2, '0')} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    return Scaffold(
      backgroundColor: NotchColors.black,
      body: ListView(padding: const EdgeInsets.fromLTRB(30, 18, 30, 24), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: VigilColors.text, borderRadius: BorderRadius.circular(16)),
            child: SizedBox(
              width: 196,
              height: 196,
              child: _code == null
                  ? Center(
                      child: _error == null
                          ? const CircularProgressIndicator(color: VigilColors.background)
                          : const Icon(Icons.portable_wifi_off_rounded, color: VigilColors.background, size: 40),
                    )
                  : QrImageView(
                      data: _code!,
                      size: 196,
                      padding: EdgeInsets.zero,
                      backgroundColor: VigilColors.text,
                      eyeStyle: const QrEyeStyle(color: VigilColors.background, eyeShape: QrEyeShape.square),
                      dataModuleStyle: const QrDataModuleStyle(color: VigilColors.background, dataModuleShape: QrDataModuleShape.square),
                    ),
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r != null && r.linkedPhones > 0 ? 'Ligar outro telemóvel' : 'Ligue o telemóvel uma vez',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
              const SizedBox(height: 8),
              const Text(
                'No Vigil do telemóvel: Definições › Computadores › Ligar computador, e leia este código. '
                'A partir daí, cada servidor em que o telemóvel é Administrador chega aqui sozinho, incluindo os que emparelhar depois.',
                style: TextStyle(fontSize: 13, color: NotchColors.soft, height: 1.45),
              ),
              const SizedBox(height: 10),
              const Text(
                'Sem conta e sem servidores da X Delta Core: o telemóvel entrega diretamente a este computador, cifrado, pelo '
                'Tailscale, na mesma tailnet. Cada servidor regista a chave própria deste computador, revogável no Keel.',
                style: TextStyle(fontSize: 12.5, color: VigilColors.muted, height: 1.45),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(fontSize: 13, color: VigilColors.critical, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () {
                    setState(() => _error = null);
                    _makeCode();
                  },
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36)),
                  child: const Text('Tentar de novo'),
                ),
              ],
            ]),
          ),
        ]),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
          decoration: BoxDecoration(color: NotchColors.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: NotchColors.border)),
          child: Column(children: [
            _row('Estado', r == null ? 'Indisponível' : (r.listening ? 'À escuta na porta ${r.port}' : (r.error ?? 'Parado')),
                colour: r != null && r.listening ? VigilColors.ok : VigilColors.warn),
            _row('Telemóveis ligados', r == null || r.linkedPhones == 0 ? 'Nenhum ainda' : '${r.linkedPhones}'),
            _row('Última entrega', r == null || r.log.isEmpty ? 'Ainda nenhuma' : '${hm(r.log.first.at)} · ${r.log.first.count} ${r.log.first.count == 1 ? 'servidor' : 'servidores'}'),
            if (_firewall != null)
              _row('Firewall do Windows', _firewall! ? 'Telemóveis autorizados (só redes privadas e Tailscale)' : 'Ainda não autorizado',
                  colour: _firewall! ? VigilColors.ok : VigilColors.warn),
            _row('Servidores neste computador', '${state.servers.length}', last: true),
          ]),
        ),
        if (r != null && r.phones.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text('Telemóveis ligados', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final phone in r.phones) _phoneTile(r, phone, hm),
        ],
        if (_firewall == false) ...[
          const SizedBox(height: 12),
          Row(children: [
            const Expanded(
              child: Text(
                'Para o telemóvel conseguir entregar, o Windows tem de deixar o Vigil receber ligações das redes privadas e do '
                'Tailscale (portas 47390 a 47399). O Windows pede confirmação de administrador uma vez.',
                style: TextStyle(fontSize: 12.5, color: NotchColors.soft, height: 1.45),
              ),
            ),
            const SizedBox(width: 14),
            FilledButton.icon(
              onPressed: _firewallBusy ? null : _allowFirewall,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
              icon: const Icon(Icons.shield_outlined, size: 18),
              label: Text(_firewallBusy ? 'A aguardar o Windows…' : 'Permitir na firewall'),
            ),
          ]),
        ],
        const SizedBox(height: 14),
        if (r != null && r.linkedPhones > 1)
          _confirmForget
              ? Row(children: [
                  const Expanded(
                    child: Text('Desligar todos os telemóveis? Os servidores que já estão aqui ficam; deixam só de chegar novos.',
                        style: TextStyle(fontSize: 13)),
                  ),
                  TextButton(onPressed: () => setState(() => _confirmForget = false), child: const Text('Cancelar')),
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 36), backgroundColor: VigilColors.critical, foregroundColor: const Color(0xFF1A0E0B)),
                    onPressed: () async {
                      await r.forgetAll();
                      if (mounted) {
                        setState(() {
                          _confirmForget = false;
                          _code = null;
                        });
                        await _makeCode();
                      }
                    },
                    child: const Text('Desligar'),
                  ),
                ])
              : Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _confirmForget = true),
                    style: TextButton.styleFrom(foregroundColor: VigilColors.critical),
                    icon: const Icon(Icons.link_off_rounded, size: 18),
                    label: const Text('Desligar todos os telemóveis'),
                  ),
                ),
      ]),
    );
  }

  /// One linked phone: its name, platform, network address (never a location), last contact, servers it brought, Remover.
  Widget _phoneTile(LinkReceiver r, LinkedPhone p, String Function(DateTime) hm) {
    final confirming = _confirmPhone == p.id;
    final label = p.name ?? 'Telemóvel ligado';
    final details = [
      if (p.platform != null) p.platform!,
      if (p.address != null) 'rede ${p.address}',
      p.lastSeen == null ? 'ainda sem contacto' : 'visto ${hm(p.lastSeen!)}',
      '${p.servers} ${p.servers == 1 ? 'servidor' : 'servidores'} aqui',
    ].join(' · ');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
      decoration: BoxDecoration(color: NotchColors.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: NotchColors.border)),
      child: Row(children: [
        const Icon(Icons.smartphone_rounded, size: 22, color: VigilColors.muted),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(confirming ? 'Remover este telemóvel? Deixa de poder entregar servidores aqui; os que já chegaram ficam.' : details,
                style: const TextStyle(fontSize: 12, color: VigilColors.muted, height: 1.35)),
          ]),
        ),
        const SizedBox(width: 8),
        if (confirming) ...[
          TextButton(onPressed: () => setState(() => _confirmPhone = null), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 36), backgroundColor: VigilColors.critical, foregroundColor: const Color(0xFF1A0E0B)),
            onPressed: () async {
              await r.forgetPhone(p.id);
              if (mounted) setState(() => _confirmPhone = null);
            },
            child: const Text('Remover'),
          ),
        ] else
          TextButton.icon(
            onPressed: () => setState(() => _confirmPhone = p.id),
            style: TextButton.styleFrom(foregroundColor: VigilColors.critical),
            icon: const Icon(Icons.link_off_rounded, size: 18),
            label: const Text('Remover'),
          ),
      ]),
    );
  }

  Widget _row(String k, String v, {Color? colour, bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: NotchColors.rowLine))),
        child: Row(children: [
          SizedBox(width: 220, child: Text(k, style: const TextStyle(fontSize: 13, color: VigilColors.muted))),
          Expanded(child: Text(v, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: colour))),
        ]),
      );
}
