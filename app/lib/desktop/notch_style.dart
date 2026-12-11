// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:83a6de17c3fd8099 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../theme.dart';

/// Values from the Vigil design canvas (Main, Desktop-States): the notch, legend, drawer and server page.
abstract final class NotchColors {
  static const black = Color(0xFF000000);
  static const border = Color(0xFF1A2024);
  static const card = Color(0xFF0B0E10);
  static const divider = Color(0xFF14191C);
  static const rowLine = Color(0xFF12171A);
  static const track = Color(0xFF141A1D);
  static const soft = Color(0xFFC6CCC8);
  static const dim = Color(0xFF5E686C);
  static const strong = Color(0xFF2B3338);
  static const uptimeTrack = Color(0xFF1F262A);
}

abstract final class NotchSizes {
  /// Hardware notch (Macs with a notch): 440 x 34 with the camera gap; the drawer is 960 wide under it.
  static const notchWidth = 440.0;
  static const notchHeight = 34.0;
  static const cameraGap = 190.0;

  /// Capsule (Windows, Macs without a notch): 30 tall, 10 below the top edge.
  static const capsuleHeight = 38.0;
  static const capsuleTop = 10.0;

  /// Hover island (rich summary with quick actions) under the capsule.
  static const legendWidth = 460.0;
  static const drawerWidth = 960.0;
  static const serverPageHeight = 820.0;
  static const sheetHeight = 660.0;
}

const notchAnimation = Duration(milliseconds: 260);
const notchCurve = Curves.easeOutCubic;

/// Glyph colour for the strip: grey when all is well (the canvas: "colour only when it needs you").
Color glyphColor(Health h) => switch (h) {
      Health.ok => VigilColors.muted,
      Health.warn => VigilColors.warn,
      Health.critical => VigilColors.critical,
      Health.unknown => VigilColors.muted,
    };

/// One machine in the strip. Shape and colour both carry the state, so it never depends on colour alone:
/// ok = grey dot, warn = amber triangle with a halo, critical = coral diamond with a halo (pulsing unless
/// reduced motion), no contact = hollow dot.
class NotchGlyph extends StatefulWidget {
  const NotchGlyph(this.health, {super.key, this.size = 7});
  final Health health;
  final double size;

  @override
  State<NotchGlyph> createState() => _NotchGlyphState();
}

class _NotchGlyphState extends State<NotchGlyph> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(NotchGlyph old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final on = widget.health == Health.critical && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (on && !_pulse.isAnimating) _pulse.repeat(reverse: true);
    if (!on && _pulse.isAnimating) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = switch (widget.health) {
      Health.ok => 'Tudo bem',
      Health.warn => 'Aviso',
      Health.critical => 'Crítico',
      Health.unknown => 'Sem contacto',
    };
    final box = widget.size + 6; // room for the halo
    return Semantics(
      label: label,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) => CustomPaint(size: Size.square(box), painter: _GlyphPainter(widget.health, widget.size, _pulse.value)),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.health, this.size, this.pulse);
  final Health health;
  final double size;
  final double pulse;

  @override
  void paint(Canvas canvas, Size box) {
    final c = box.center(Offset.zero);
    final r = size / 2;
    final colour = glyphColor(health);
    Path shape() => switch (health) {
          Health.warn => Path()
            ..moveTo(c.dx, c.dy - r * 1.15)
            ..lineTo(c.dx + r * 1.1, c.dy + r * 0.85)
            ..lineTo(c.dx - r * 1.1, c.dy + r * 0.85)
            ..close(),
          Health.critical => Path()
            ..moveTo(c.dx, c.dy - r * 1.2)
            ..lineTo(c.dx + r * 1.2, c.dy)
            ..lineTo(c.dx, c.dy + r * 1.2)
            ..lineTo(c.dx - r * 1.2, c.dy)
            ..close(),
          _ => Path()..addOval(Rect.fromCircle(center: c, radius: r)),
        };
    if (health == Health.warn || health == Health.critical) {
      // Halo: 3 px ring at 22 % (canvas), breathing out on critical.
      final halo = Paint()..color = colour.withValues(alpha: 0.22 * (1 - pulse * 0.6));
      canvas.drawCircle(c, r + 3 + pulse * 1.5, halo);
    }
    if (health == Health.unknown) {
      canvas.drawCircle(c, r - 0.75, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = colour);
    } else {
      canvas.drawPath(shape(), Paint()..color = colour.withValues(alpha: 1 - pulse * 0.45));
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.health != health || old.pulse != pulse || old.size != size;
}

/// A published site: 6 px square, radius 1.5.
class SiteGlyph extends StatelessWidget {
  const SiteGlyph({super.key, this.colour = VigilColors.muted});
  final Color colour;

  @override
  Widget build(BuildContext context) => Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(color: colour, borderRadius: BorderRadius.circular(1.5)),
      );
}

/// Small ring at the right of the strip: share of the fleet in contact right now.
class FleetRing extends StatelessWidget {
  const FleetRing(this.fraction, {super.key, this.size = 14, this.colour});
  final double fraction;
  final double size;

  /// Overrides the colour that otherwise follows [fraction] (the capsule colours it by the fleet's worst state).
  final Color? colour;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _FleetRingPainter(fraction, colour));
}

class _FleetRingPainter extends CustomPainter {
  _FleetRingPainter(this.fraction, this.colourOverride);
  final double fraction;
  final Color? colourOverride;

  @override
  void paint(Canvas canvas, Size s) {
    final stroke = s.width * 0.186; // 2.6 of 14
    final rect = Rect.fromCircle(center: s.center(Offset.zero), radius: s.width / 2 - stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = NotchColors.uptimeTrack);
    if (fraction > 0) {
      final colour = colourOverride ?? (fraction >= 1 ? VigilColors.ok : (fraction >= 0.5 ? VigilColors.warn : VigilColors.critical));
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * fraction.clamp(0, 1), false, paint..color = colour);
    }
  }

  @override
  bool shouldRepaint(_FleetRingPainter old) => old.fraction != fraction || old.colourOverride != colourOverride;
}

/// Segmented control (drawer: 28 tall).
class Segmented extends StatelessWidget {
  const Segmented({super.key, required this.options, required this.selected, required this.onSelect});
  final List<String> options;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: VigilColors.surface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: VigilColors.line),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < options.length; i++)
            GestureDetector(
              onTap: () => onSelect(i),
              child: Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: i == selected ? VigilColors.line : Colors.transparent, borderRadius: BorderRadius.circular(8)),
                child: Text(options[i],
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: i == selected ? VigilColors.text : VigilColors.muted)),
              ),
            ),
        ]),
      );
}
