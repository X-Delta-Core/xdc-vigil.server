// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:01356805aec6c2d8 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../app_state.dart';
import '../theme.dart';

/// Camera QR scanner. Returns the first code that starts with [prefix] and ignores everything else,
/// so a random QR code in view can never start a flow. There is no manual entry on purpose.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key, required this.prefix, required this.step, required this.title, required this.hint});
  final String prefix;
  final String step;
  final String title;
  final String hint;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final _controller = MobileScannerController(formats: const [BarcodeFormat.qrCode], detectionSpeed: DetectionSpeed.noDuplicates);
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final code in capture.barcodes) {
      final value = code.rawValue;
      if (value != null && value.startsWith(widget.prefix) && value.length < 2048) {
        _done = true;
        Navigator.of(context).pop(value);
        return;
      }
    }
  }

  /// Demo mode cannot use the camera for anything real, so it offers a simulated scan instead.
  void _simulate() => Navigator.of(context).pop('${widget.prefix}demo=1');

  @override
  Widget build(BuildContext context) {
    final demo = AppScope.read(context).core.isDemo;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 34),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Eyebrow(widget.step),
            const SizedBox(height: 8),
            Headline(widget.title),
            const SizedBox(height: 8),
            Muted(widget.hint),
            const SizedBox(height: 22),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: DecoratedBox(
                  decoration: BoxDecoration(color: const Color(0xFF0A0C0D), border: Border.all(color: VigilColors.line)),
                  child: Stack(fit: StackFit.expand, children: [
                    if (!demo) MobileScanner(controller: _controller, onDetect: _onDetect),
                    const Center(child: _Frame()),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const InfoPanel(
              icon: Icons.shield_outlined,
              text: 'Por segurança, não é possível adicionar um servidor escrevendo um endereço. O código é de uso único e expira em 2 minutos.',
            ),
            if (demo) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: _simulate, child: const Text('Simular leitura')),
            ],
          ]),
        ),
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame();

  @override
  Widget build(BuildContext context) => const SizedBox.square(dimension: 220, child: CustomPaint(painter: _FramePainter()));
}

/// Four gold corner brackets with rounded outer corners.
class _FramePainter extends CustomPainter {
  const _FramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const arm = 44.0;
    const r = 14.0;
    final paint = Paint()
      ..color = VigilColors.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    final corners = [
      (Offset.zero, 1.0, 1.0),
      (Offset(w, 0), -1.0, 1.0),
      (Offset(0, h), 1.0, -1.0),
      (Offset(w, h), -1.0, -1.0),
    ];
    for (final (o, dx, dy) in corners) {
      final path = Path()
        ..moveTo(o.dx, o.dy + dy * arm)
        ..lineTo(o.dx, o.dy + dy * r)
        ..quadraticBezierTo(o.dx, o.dy, o.dx + dx * r, o.dy)
        ..lineTo(o.dx + dx * arm, o.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) => false;
}
