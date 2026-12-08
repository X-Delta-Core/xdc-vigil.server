// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:d02e533659d18e55 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../theme.dart';
import 'device_image.dart';

Color healthColor(Health h) => switch (h) {
      Health.ok => VigilColors.ok,
      Health.warn => VigilColors.warn,
      Health.critical => VigilColors.critical,
      Health.unknown => VigilColors.muted,
    };

/// Three concentric rings (outside in: disk, memory, CPU) around the machine image.
/// Gold for CPU, ivory for memory, sage for disk; amber from 85 %.
class ServerRings extends StatelessWidget {
  const ServerRings({super.key, required this.kind, this.cpu, this.memory, this.disk, this.size = 132});
  final DeviceKind kind;
  final double? cpu;
  final double? memory;
  final double? disk;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingsPainter(cpu: cpu, memory: memory, disk: disk),
          child: Center(child: DeviceImage(kind, width: size * 0.5)),
        ),
      );
}

class _RingsPainter extends CustomPainter {
  _RingsPainter({this.cpu, this.memory, this.disk});
  final double? cpu;
  final double? memory;
  final double? disk;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.045;
    final center = size.center(Offset.zero);
    final rings = [(disk, VigilColors.ok), (memory, VigilColors.ivory), (cpu, VigilColors.gold)];
    for (var i = 0; i < rings.length; i++) {
      final radius = size.width / 2 - stroke / 2 - i * stroke * 1.7;
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(rect, 0, math.pi * 2, false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..color = VigilColors.line);
      final value = rings[i].$1;
      if (value == null) continue;
      final color = value >= 85 ? VigilColors.warn : rings[i].$2;
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * (value.clamp(0, 100) / 100), false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..strokeCap = StrokeCap.round
            ..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.cpu != cpu || old.memory != memory || old.disk != disk;
}

class StatusDot extends StatelessWidget {
  const StatusDot(this.health, {super.key, this.size = 8});
  final Health health;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: health == Health.unknown
            ? BoxDecoration(shape: BoxShape.circle, border: Border.all(color: VigilColors.muted, width: 1.4))
            : BoxDecoration(shape: BoxShape.circle, color: healthColor(health)),
      );
}
