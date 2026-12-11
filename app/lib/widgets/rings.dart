// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:d02e533659d18e55 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../theme.dart';
import '../ui/glass.dart';
import 'device_image.dart';

Color healthColor(Health h) => switch (h) {
      Health.ok => VigilColors.ok,
      Health.warn => VigilColors.warn,
      Health.critical => VigilColors.critical,
      Health.unknown => VigilColors.muted,
    };

/// Three concentric rings (outside in: disk, memory, CPU) around the machine's photo.
/// Gold for CPU, ivory for memory, sage for disk; amber from 85 %.
class ServerRings extends StatelessWidget {
  const ServerRings({super.key, required this.kind, this.cpu, this.memory, this.disk, this.size = 132});
  final HardwareKind kind;
  final double? cpu;
  final double? memory;
  final double? disk;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        // The rings in words, for screen readers.
        label: cpu == null
            ? '${hardwareKindLabel(kind)}, sem valores'
            : '${hardwareKindLabel(kind)}: CPU ${cpu!.round()} %, memória ${memory?.round() ?? 0} %, disco ${disk?.round() ?? 0} %',
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _RingsPainter(cpu: cpu, memory: memory, disk: disk, tone: VigilTone.of(context)),
            // The innermost ring's inner edge is at 0.30 * size from the centre; leave a small gap.
            child: Center(child: ExcludeSemantics(child: ServerPhoto(kind, size: size * 0.56))),
          ),
        ),
      );
}

class _RingsPainter extends CustomPainter {
  _RingsPainter({this.cpu, this.memory, this.disk, required this.tone});
  final VigilTone tone;
  final double? cpu;
  final double? memory;
  final double? disk;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.045;
    final center = size.center(Offset.zero);
    final rings = [(disk, tone.ok), (memory, tone.info), (cpu, tone.accent)];
    for (var i = 0; i < rings.length; i++) {
      final radius = size.width / 2 - stroke / 2 - i * stroke * 1.7;
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(rect, 0, math.pi * 2, false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..color = tone.track);
      final value = rings[i].$1;
      if (value == null) continue;
      final color = value >= 85 ? tone.warn : rings[i].$2;
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * (value.clamp(0, 100) / 100), false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..strokeCap = StrokeCap.round
            ..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.cpu != cpu || old.memory != memory || old.disk != disk || old.tone != tone;
}

/// Health mark. Each state has its own shape as well as its colour, so it never depends on colour alone:
/// ok = filled dot, warn = triangle, critical = diamond (pulsing unless reduced motion), no contact = hollow dot.
class StatusDot extends StatefulWidget {
  const StatusDot(this.health, {super.key, this.size = 8});
  final Health health;
  final double size;

  @override
  State<StatusDot> createState() => _StatusDotState();
}

class _StatusDotState extends State<StatusDot> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(StatusDot old) {
    super.didUpdateWidget(old);
    _syncPulse();
  }

  void _syncPulse() {
    final animate = widget.health == Health.critical && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (animate && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!animate && _pulse.isAnimating) {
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
      Health.warn => 'Atenção',
      Health.critical => 'Crítico',
      Health.unknown => 'Sem contacto',
    };
    // Shapes are drawn a little larger than the old dot so the triangle and diamond stay legible.
    final side = widget.size * 1.35;
    return Semantics(
      label: label,
      child: FadeTransition(
        opacity: Tween<double>(begin: 1, end: 0.45).animate(_pulse),
        child: CustomPaint(size: Size.square(side), painter: _StatusPainter(widget.health, VigilTone.of(context))),
      ),
    );
  }
}

class _StatusPainter extends CustomPainter {
  _StatusPainter(this.health, this.tone);
  final Health health;
  final VigilTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final fill = Paint()..color = tone.health(health);
    switch (health) {
      case Health.ok:
        canvas.drawCircle(c, r * 0.72, fill);
      case Health.warn:
        canvas.drawPath(
            Path()
              ..moveTo(c.dx, c.dy - r)
              ..lineTo(c.dx + r * 0.95, c.dy + r * 0.8)
              ..lineTo(c.dx - r * 0.95, c.dy + r * 0.8)
              ..close(),
            fill);
      case Health.critical:
        canvas.drawPath(
            Path()
              ..moveTo(c.dx, c.dy - r)
              ..lineTo(c.dx + r, c.dy)
              ..lineTo(c.dx, c.dy + r)
              ..lineTo(c.dx - r, c.dy)
              ..close(),
            fill);
      case Health.unknown:
        canvas.drawCircle(
            c,
            r * 0.62,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4
              ..color = tone.muted);
    }
  }

  @override
  bool shouldRepaint(_StatusPainter old) => old.health != health || old.tone != tone;
}
