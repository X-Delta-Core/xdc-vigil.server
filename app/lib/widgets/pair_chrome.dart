// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:46d51a3ff0e370b8 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';

import '../theme.dart';

/// Pairing screens as the canvas draws them (Mobile-Pair): a 44 px back button, step dots, a gold step label,
/// a 28 px title, muted body text, then the content and a 54 px primary button at the bottom.
class PairStepScaffold extends StatelessWidget {
  const PairStepScaffold({
    super.key,
    required this.step,
    required this.steps,
    required this.content,
    this.bottom = const [],
    this.onBack,
    this.scroll = false,
  });

  /// 0-based: the dots up to [step] are gold.
  final int step;
  final int steps;
  final List<Widget> content;
  final List<Widget> bottom;
  final VoidCallback? onBack;

  /// Scroll the content (screens with a form); otherwise it fills the height.
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final top = Row(children: [
      VigilBackButton(onTap: onBack ?? () => Navigator.of(context).maybePop()),
      Expanded(child: Center(child: StepDots(step: step, steps: steps))),
      const SizedBox(width: 48),
    ]);
    final body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: scroll ? MainAxisSize.min : MainAxisSize.max, children: content);
    return Scaffold(
      backgroundColor: VigilColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 34),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            top,
            const SizedBox(height: 22),
            Expanded(child: scroll ? SingleChildScrollView(child: body) : body),
            if (bottom.isNotEmpty) ...[const SizedBox(height: 16), ...bottom],
          ]),
        ),
      ),
    );
  }
}

/// Back button: canvas 44 px, raised to the 48 dp touch minimum (radius 12, surface fill, 1 px border).
class VigilBackButton extends StatelessWidget {
  const VigilBackButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Voltar',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: VigilColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: VigilColors.line)),
            child: const Icon(Icons.chevron_left_rounded, size: 22, color: VigilColors.text),
          ),
        ),
      );
}

/// Progress dots: 6 px, the current one 22 px wide; gold up to the current step.
class StepDots extends StatelessWidget {
  const StepDots({super.key, required this.step, required this.steps});
  final int step;
  final int steps;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Passo ${step + 1} de $steps',
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < steps; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: i == step ? 22 : 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(color: i <= step ? VigilColors.gold : VigilColors.line2, borderRadius: BorderRadius.circular(3)),
            ),
        ]),
      );
}

/// "PASSO n DE m" + title + body text.
class PairHeading extends StatelessWidget {
  const PairHeading({super.key, this.eyebrow, required this.title, this.body});
  final String? eyebrow;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (eyebrow != null) ...[Eyebrow(eyebrow!), const SizedBox(height: 8)],
        Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.8, height: 1.15)),
        if (body != null) ...[const SizedBox(height: 8), Muted(body!)],
      ]);
}

/// The 6-digit verification code in six boxes (60 tall, radius 14), split 3 + 3.
class CodeBoxes extends StatelessWidget {
  const CodeBoxes(this.code, {super.key});
  final String code;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Código ${code.split('').join(' ')}',
        excludeSemantics: true,
        child: LayoutBuilder(builder: (context, box) {
          final w = ((box.maxWidth - 14 - 6 * 6) / 6).clamp(30.0, 52.0);
          return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < code.length; i++) ...[
              if (i == 3) const SizedBox(width: 14),
              Container(
                width: w,
                height: 60,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: VigilColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: VigilColors.line2)),
                child: Text(code[i], style: const TextStyle(fontFamily: monoFamily, fontSize: 24, fontWeight: FontWeight.w500, color: VigilColors.gold)),
              ),
            ],
          ]);
        }),
      );
}

/// Success mark: circle in sage with a soft halo and a check (canvas step 4: 96 px).
class PairSuccessMark extends StatelessWidget {
  const PairSuccessMark({super.key, this.size = 96});
  final double size;

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: VigilColors.background,
            border: Border.all(color: VigilColors.ok, width: 1.5),
            boxShadow: [BoxShadow(color: const Color(0x0F9DC9B2), spreadRadius: size / 8)],
          ),
          child: Icon(Icons.check_rounded, size: size * 0.42, color: VigilColors.ok),
        ),
      );
}

/// "{name} emparelhado." with the second word in the gold italic serif (canvas typography).
class PairedTitle extends StatelessWidget {
  const PairedTitle(this.name, {super.key, this.word = 'emparelhado.'});
  final String name;
  final String word;

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(children: [
          TextSpan(text: '$name '),
          TextSpan(text: word, style: const TextStyle(fontFamily: 'serif', fontStyle: FontStyle.italic, fontWeight: FontWeight.w500, color: VigilColors.gold)),
        ]),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.8),
      );
}

/// The card describing the server read from the QR code (canvas step 1).
class ServerFoundCard extends StatelessWidget {
  const ServerFoundCard({super.key, required this.host, required this.url, required this.fingerprint, required this.verified});
  final String host;
  final String url;
  final String fingerprint;

  /// True once Keel's signature has been checked against the key in the QR code.
  final bool verified;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: VigilColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: VigilColors.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: VigilColors.surface2, borderRadius: BorderRadius.circular(12), border: Border.all(color: VigilColors.line2)),
              child: const Icon(Icons.dns_outlined, size: 20, color: VigilColors.gold),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(host, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(url, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: monoFamily, fontSize: 11.5, color: VigilColors.muted)),
              ]),
            ),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Icon(verified ? Icons.check_rounded : Icons.key_outlined, size: 16, color: VigilColors.ok),
            const SizedBox(width: 8),
            Expanded(
              child: Text(verified ? 'Chave do servidor verificada' : 'Chave do servidor lida do QR code; é verificada na resposta do Keel',
                  style: const TextStyle(fontSize: 12.5, color: VigilColors.ok)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(fingerprint, style: const TextStyle(fontFamily: monoFamily, fontSize: 11, color: VigilColors.muted)),
        ]),
      );
}

/// Canvas input: 54 tall, radius 14, surface fill.
InputDecoration pairInput(String label) => InputDecoration(
      labelText: label,
      filled: true,
      fillColor: VigilColors.surface,
      counterText: '',
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: VigilColors.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: VigilColors.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: VigilColors.gold)),
    );
