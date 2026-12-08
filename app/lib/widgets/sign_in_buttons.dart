// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:774df33542d27eb7 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// "Iniciar sessão com o Google", following Google's branding guidelines for a dark theme: fill #131314,
/// 1 px stroke #8E918F, text #E3E3E3, the standard four-colour "G" on the left. Before a store release,
/// replace the painted mark with Google's official asset (developers.google.com/identity/branding-guidelines);
/// see VIGIL-ACCOUNT.md.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key, required this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => _BrandButton(
        onPressed: onPressed,
        background: const Color(0xFF131314),
        foreground: const Color(0xFFE3E3E3),
        border: const Color(0xFF8E918F),
        logo: const SizedBox(width: 20, height: 20, child: CustomPaint(painter: _GoogleMark())),
        label: 'Iniciar sessão com o Google',
        semantics: 'Iniciar sessão com o Google',
      );
}

class _BrandButton extends StatelessWidget {
  const _BrandButton({
    required this.onPressed,
    required this.background,
    required this.foreground,
    required this.border,
    required this.logo,
    required this.label,
    required this.semantics,
  });

  final VoidCallback? onPressed;
  final Color background;
  final Color foreground;
  final Color border;
  final Widget logo;
  final String label;
  final String semantics;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: semantics,
        excludeSemantics: true,
        child: Opacity(
          opacity: onPressed == null ? 0.6 : 1,
          child: Material(
            color: background,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: border)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: SizedBox(
                height: 54,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  logo,
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: foreground, fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0.1)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// The four-colour "G" (blue #4285F4, green #34A853, yellow #FBBC05, red #EA4335).
class _GoogleMark extends CustomPainter {
  const _GoogleMark();

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final stroke = s * 0.2;
    final rect = Rect.fromCircle(center: Offset(size.width / 2, size.height / 2), radius: (s - stroke) / 2);
    double rad(double deg) => deg * math.pi / 180;
    Paint p(int color) => Paint()
      ..color = Color(color)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, rad(-135), rad(95), false, p(0xFFEA4335));
    canvas.drawArc(rect, rad(140), rad(85), false, p(0xFFFBBC05));
    canvas.drawArc(rect, rad(40), rad(100), false, p(0xFF34A853));
    canvas.drawArc(rect, rad(0), rad(40), false, p(0xFF4285F4));
    canvas.drawRect(Rect.fromLTRB(rect.center.dx, rect.center.dy - stroke / 2, rect.right + stroke / 2, rect.center.dy + stroke / 2), Paint()..color = const Color(0xFF4285F4));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
