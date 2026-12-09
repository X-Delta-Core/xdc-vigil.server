// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:01356805aec6c2d8 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/pair_chrome.dart';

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
    return PairStepScaffold(
      step: 0,
      steps: 4,
      content: [
            PairHeading(eyebrow: widget.step, title: widget.title, body: widget.hint),
            const SizedBox(height: 22),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: DecoratedBox(
                  decoration: BoxDecoration(color: const Color(0xFF0A0C0D), border: Border.all(color: VigilColors.line)),
                  child: Stack(fit: StackFit.expand, children: [
                    if (!demo)
                      MobileScanner(
                        controller: _controller,
                        onDetect: _onDetect,
                        errorBuilder: (context, error, _) => _CameraError(
                          denied: error.errorCode == MobileScannerErrorCode.permissionDenied,
                          onRetry: () => _controller.start(),
                        ),
                      ),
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
      ],
      bottom: [if (demo) FilledButton(onPressed: _simulate, child: const Text('Simular leitura'))],
    );
  }
}

/// The camera was refused (or did not start): say why and how to fix it, instead of a black square.
class _CameraError extends StatelessWidget {
  const _CameraError({required this.denied, required this.onRetry});
  final bool denied;
  final VoidCallback onRetry;

  static const _apps = MethodChannel('xdc.vigil/apps');

  /// The app's page in the system settings (Android: app details; iOS: Settings › Vigil).
  static Future<void> _openSettings() async {
    try {
      if (Platform.isAndroid) {
        await _apps.invokeMethod<void>('settings');
      } else if (Platform.isIOS) {
        await launchUrl(Uri.parse('app-settings:'));
      }
    } catch (_) {
      // Nothing else to try; the text says where the setting is.
    }
  }

  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFF0A0C0D),
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(denied ? Icons.no_photography_outlined : Icons.videocam_off_outlined, size: 40, color: VigilColors.warn),
          const SizedBox(height: 14),
          Text(denied ? 'Sem acesso à câmara' : 'A câmara não arrancou',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(
            denied
                ? 'O Vigil só usa a câmara para ler o QR code do Keel. Permita o acesso nas definições do sistema e volte aqui.'
                : 'Feche outras aplicações que estejam a usar a câmara e tente de novo.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Color(0xFFC6CCC8), height: 1.45),
          ),
          const SizedBox(height: 18),
          Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
            if (denied)
              FilledButton(
                onPressed: _openSettings,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: 18)),
                child: const Text('Abrir definições'),
              ),
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: 18)),
              child: const Text('Tentar de novo'),
            ),
          ]),
        ]),
      );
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
