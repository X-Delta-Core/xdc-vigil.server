// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:c895c0ebc1c5b902 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';

class AiServices extends StatelessWidget {
  const AiServices({super.key});

  static const _services = [
    (name: 'Claude', chat: 'https://claude.ai/', usage: 'https://claude.ai/settings/usage'),
    (name: 'ChatGPT', chat: 'https://chatgpt.com/', usage: 'https://chatgpt.com/codex/settings/usage'),
    (name: 'Gemini', chat: 'https://gemini.google.com/', usage: 'https://support.google.com/gemini/answer/16275805'),
    (name: 'Grok', chat: 'https://grok.com/', usage: 'https://grok.com/dashboard'),
  ];

  Future<void> _open(BuildContext context, String address) async {
    try {
      if (await launchUrl(Uri.parse(address), mode: LaunchMode.externalApplication)) return;
    } on Exception {
      // The provider stays in the system browser and owns the account session.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o fornecedor de IA.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const Muted('A conta, as conversas e os limites são geridos no site oficial de cada fornecedor.', size: 13),
    const SizedBox(height: 8),
    for (final service in _services)
      Card(child: ListTile(
        title: Text(service.name),
        onTap: () => _open(context, service.chat),
        trailing: TextButton(
          onPressed: () => _open(context, service.usage),
          child: Text(service.name == 'Gemini' ? 'Consultar limites' : service.name == 'ChatGPT' ? 'Utilização Codex' : 'Utilização'),
        ),
      )),
  ]);
}
