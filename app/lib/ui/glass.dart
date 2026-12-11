// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:74747ca3a52d2dfa - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:io' show Platform;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../core/models.dart';

/// Colour tokens of the Liquid Glass look, for light and dark. Read with [VigilTone.of].
///
/// Dark keeps the brand graphite and gold. Light uses a darker gold (the brand's own light variant, #8A6420) so
/// text and icons keep at least 4.5:1 on the frosted surfaces.
@immutable
class VigilTone extends ThemeExtension<VigilTone> {
  const VigilTone({
    required this.isDark,
    required this.bgTop,
    required this.bgBottom,
    required this.glow,
    required this.glass,
    required this.glassStrong,
    required this.edgeHi,
    required this.edgeLo,
    required this.shadow,
    required this.text,
    required this.textSoft,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.ok,
    required this.warn,
    required this.crit,
    required this.info,
    required this.track,
  });

  final bool isDark;
  final Color bgTop, bgBottom, glow;
  final Color glass, glassStrong, edgeHi, edgeLo, shadow;
  final Color text, textSoft, muted;
  final Color accent, onAccent;
  final Color ok, warn, crit, info;
  final Color track;

  static const dark = VigilTone(
    isDark: true,
    bgTop: Color(0xFF14110C),
    bgBottom: Color(0xFF07090A),
    glow: Color(0xFFE2C385),
    glass: Color(0x1FFFFFFF),
    glassStrong: Color(0x33FFFFFF),
    edgeHi: Color(0x8CFFFFFF),
    edgeLo: Color(0x14FFFFFF),
    shadow: Color(0x66000000),
    text: Color(0xFFF2F4F2),
    textSoft: Color(0xFFC6CCC8),
    muted: Color(0xFF9AA4A7),
    accent: Color(0xFFE2C385),
    onAccent: Color(0xFF141008),
    ok: Color(0xFF9DC9B2),
    warn: Color(0xFFE7B75F),
    crit: Color(0xFFF4AFA3),
    info: Color(0xFF8FA8C8),
    track: Color(0x24FFFFFF),
  );

  static const light = VigilTone(
    isDark: false,
    bgTop: Color(0xFFF7F3EA),
    bgBottom: Color(0xFFE6EBEA),
    glow: Color(0xFFD9B26A),
    glass: Color(0xA3FFFFFF),
    glassStrong: Color(0xC7FFFFFF),
    edgeHi: Color(0xE6FFFFFF),
    edgeLo: Color(0x40FFFFFF),
    shadow: Color(0x1F1B2A2C),
    text: Color(0xFF101516),
    textSoft: Color(0xFF2E383B),
    muted: Color(0xFF55626A),
    accent: Color(0xFF7A5718),
    onAccent: Color(0xFFFFFFFF),
    ok: Color(0xFF2B7A55),
    warn: Color(0xFF8F5B00),
    crit: Color(0xFFB3261E),
    info: Color(0xFF3A5F94),
    track: Color(0x1F101516),
  );

  static VigilTone of(BuildContext context) => Theme.of(context).extension<VigilTone>() ?? dark;

  Color health(Health h) => switch (h) {
        Health.ok => ok,
        Health.warn => warn,
        Health.critical => crit,
        Health.unknown => muted,
      };

  @override
  VigilTone copyWith() => this;

  @override
  VigilTone lerp(ThemeExtension<VigilTone>? other, double t) => t < .5 ? this : (other as VigilTone? ?? this);
}

/// Type scale used by the glass screens (sizes are scaled by the system text scale; layouts must wrap).
abstract final class VigilType {
  static const largeTitle = TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1, height: 1.1);
  static const title = TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.5, height: 1.2);
  static const headline = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.3);
  static const body = TextStyle(fontSize: 15, height: 1.4);
  static const callout = TextStyle(fontSize: 13.5, height: 1.4);
  static const caption = TextStyle(fontSize: 12, height: 1.35);
  static const overline = TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.8);
  static const mono = TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.35);
}

/// Haptics on phones only (desktop and tests: nothing).
abstract final class Haptics {
  static bool get _phone {
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (_) {
      return false;
    }
  }

  static void tap() {
    if (_phone) HapticFeedback.selectionClick();
  }

  static void confirm() {
    if (_phone) HapticFeedback.lightImpact();
  }

  static void warn() {
    if (_phone) HapticFeedback.mediumImpact();
  }
}

/// The spring used for every transition: quick, slightly bouncy, never longer than ~450 ms.
const vigilSpring = SpringDescription(mass: 1, stiffness: 320, damping: 26);

bool reducedMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Ambient background: a soft glow behind frosted panels (it is what the glass refracts).
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [t.bgTop, t.bgBottom])),
      child: Stack(fit: StackFit.expand, children: [
        Positioned(
          top: -140,
          right: -90,
          child: IgnorePointer(child: _Orb(colour: t.glow.withValues(alpha: t.isDark ? .20 : .34), size: 380)),
        ),
        Positioned(
          bottom: -160,
          left: -120,
          child: IgnorePointer(child: _Orb(colour: t.info.withValues(alpha: t.isDark ? .14 : .22), size: 420)),
        ),
        child,
      ]),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({required this.colour, required this.size});
  final Color colour;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [colour, colour.withValues(alpha: 0)]))),
      );
}

/// A frosted pane: blurred backdrop, translucent fill, a specular edge (bright at the top-left, soft at the
/// bottom-right) and a soft shadow. [strong] raises the fill for text-heavy panes.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = 24,
    this.padding,
    this.strong = false,
    this.tint,
    this.blur = 22,
    this.shadow = true,
    this.base,
  });
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final bool strong;
  final Color? tint;
  final double blur;
  final bool shadow;

  /// Solid colour under the glass. The desktop capsule floats over any wallpaper, so it needs a dark base to keep
  /// its text readable; phone surfaces over the app backdrop need none.
  final Color? base;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final r = BorderRadius.circular(radius);
    final fill = tint != null ? Color.alphaBlend(tint!.withValues(alpha: t.isDark ? .16 : .14), strong ? t.glassStrong : t.glass) : (strong ? t.glassStrong : t.glass);
    final body = CustomPaint(
      foregroundPainter: _EdgePainter(radius: radius, hi: t.edgeHi, lo: t.edgeLo),
      // A BoxDecoration paints either its colour or its gradient, so the base is its own layer.
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: r, color: base),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: r,
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [fill, fill.withValues(alpha: fill.a * .62)]),
          ),
          child: padding == null ? child : Padding(padding: padding!, child: child),
        ),
      ),
    );
    return CustomPaint(
      painter: shadow ? _ShadowPainter(radius: radius, colour: t.shadow) : null,
      child: ClipRRect(
        borderRadius: r,
        child: blur > 0 ? BackdropFilter(filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: body) : body,
      ),
    );
  }
}

/// Soft shadow drawn only outside the shape, so it never darkens the translucent glass itself.
class _ShadowPainter extends CustomPainter {
  const _ShadowPainter({required this.radius, required this.colour});
  final double radius;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    canvas.save();
    canvas.clipPath(Path.combine(PathOperation.difference, Path()..addRect((Offset.zero & size).inflate(80)), Path()..addRRect(rr)));
    canvas.drawRRect(rr.shift(const Offset(0, 10)), Paint()
      ..color = colour
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShadowPainter old) => old.radius != radius || old.colour != colour;
}
class _EdgePainter extends CustomPainter {
  const _EdgePainter({required this.radius, required this.hi, required this.lo});
  final double radius;
  final Color hi, lo;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(.5);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [hi, lo, lo, hi.withValues(alpha: hi.a * .45)], stops: const [0, .38, .7, 1]).createShader(rect),
    );
    // Specular highlight: a short bright arc just under the top edge.
    final top = Rect.fromLTWH(radius * .6, 1.5, size.width - radius * 1.2, 1.2);
    if (top.width > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(top, const Radius.circular(1)),
        Paint()..shader = LinearGradient(colors: [hi.withValues(alpha: 0), hi.withValues(alpha: hi.a * .5), hi.withValues(alpha: 0)]).createShader(top),
      );
    }
  }

  @override
  bool shouldRepaint(_EdgePainter old) => old.radius != radius || old.hi != hi || old.lo != lo;
}

/// Ease-out curve of a damped spring (a little overshoot, settles quickly): the motion of the capsule and panels.
class SpringCurve extends Curve {
  const SpringCurve({this.damping = 22});
  final double damping;

  @override
  double transformInternal(double t) {
    final sim = SpringSimulation(SpringDescription(mass: 1, stiffness: 260, damping: damping), 0, 1, 0);
    return sim.x(t * .55);
  }
}

/// Press feedback with a spring (scale down on touch, bounce back) plus a haptic tick on phones. Meets the
/// 48 dp minimum target and exposes button semantics.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.label, this.radius = 18, this.minSize = 48, this.haptic = true, this.selected});
  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final double radius;
  final double minSize;
  final bool haptic;
  final bool? selected;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController.unbounded(vsync: this, value: 1);
  bool _focus = false;

  void _to(double v) {
    if (reducedMotion(context)) {
      _c.value = 1;
      return;
    }
    _c.animateWith(SpringSimulation(vigilSpring, _c.value, v, _c.velocity));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: widget.selected,
      label: widget.label,
      container: widget.label != null,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          widget.onTap?.call();
          return null;
        })},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => _to(.96) : null,
          onTapCancel: enabled ? () => _to(1) : null,
          onTapUp: enabled ? (_) => _to(1) : null,
          onTap: enabled
              ? () {
                  if (widget.haptic) Haptics.tap();
                  widget.onTap!();
                }
              : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: widget.minSize, minWidth: widget.minSize),
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, child) => Transform.scale(scale: _c.value.clamp(.9, 1.04), child: child),
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.radius),
                  border: _focus ? Border.all(color: t.accent, width: 2) : null,
                ),
                child: ExcludeSemantics(excluding: widget.label != null, child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A frosted tappable card.
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(16), this.radius = 22, this.tint, this.label, this.strong = false});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? tint;
  final String? label;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final card = GlassSurface(radius: radius, padding: padding, tint: tint, strong: strong, child: child);
    if (onTap == null) return label == null ? card : Semantics(container: true, label: label, child: card);
    return Pressable(onTap: onTap, label: label, radius: radius, minSize: 0, child: card);
  }
}

/// Primary (filled accent) or glass button, 52 dp tall.
class GlassButton extends StatelessWidget {
  const GlassButton({super.key, required this.label, this.icon, this.onTap, this.primary = false, this.danger = false, this.busy = false, this.compact = false});
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool primary;
  final bool danger;
  final bool busy;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final fg = primary ? t.onAccent : (danger ? t.crit : t.text);
    final h = compact ? 44.0 : 52.0;
    final content = Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
      if (busy)
        SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
      else if (icon != null)
        Icon(icon, size: 18, color: onTap == null ? t.muted : fg),
      if (busy || icon != null) const SizedBox(width: 8),
      Flexible(child: Text(label, maxLines: 2, textAlign: TextAlign.center, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: onTap == null ? t.muted : fg))),
    ]);
    final body = primary && onTap != null
        ? DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(h / 2),
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [t.accent, Color.alphaBlend(Colors.black.withValues(alpha: t.isDark ? .18 : .12), t.accent)]),
              boxShadow: [BoxShadow(color: t.accent.withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 6))],
            ),
            child: Container(constraints: BoxConstraints(minHeight: h), padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8), alignment: Alignment.center, child: content),
          )
        : GlassSurface(
            radius: h / 2,
            shadow: false,
            tint: danger ? t.crit : null,
            child: Container(constraints: BoxConstraints(minHeight: h), padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 20, vertical: 8), alignment: Alignment.center, child: content),
          );
    return Pressable(onTap: busy ? null : onTap, label: label, radius: h / 2, minSize: 0, child: body);
  }
}

/// Round glass icon button (48 dp).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({super.key, required this.icon, required this.tooltip, required this.onTap, this.accent = false});
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    return Tooltip(
      message: tooltip,
      child: Pressable(
        onTap: onTap,
        label: tooltip,
        radius: 24,
        child: GlassSurface(radius: 24, shadow: false, child: SizedBox.square(dimension: 48, child: Icon(icon, size: 21, color: onTap == null ? t.muted : (accent ? t.accent : t.text)))),
      ),
    );
  }
}

/// Pill used for filters and ranges.
class GlassChip extends StatelessWidget {
  const GlassChip({super.key, required this.label, this.selected = false, this.onTap, this.icon, this.count});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final fg = selected ? t.onAccent : t.textSoft;
    return Pressable(
      onTap: onTap,
      label: count == null ? label : '$label, $count',
      selected: selected,
      radius: 20,
      minSize: 44,
      child: Center(
        widthFactor: 1,
        child: AnimatedContainer(
          duration: reducedMotion(context) ? Duration.zero : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: selected ? t.accent : t.glass,
            border: Border.all(color: selected ? t.accent : t.edgeLo.withValues(alpha: .5)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 15, color: fg), const SizedBox(width: 6)],
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: fg)),
            if (count != null) ...[const SizedBox(width: 6), Text('$count', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: fg.withValues(alpha: .8)))],
          ]),
        ),
      ),
    );
  }
}

/// Segmented glass control with a sliding thumb (spring).
class GlassSegmented extends StatelessWidget {
  const GlassSegmented({super.key, required this.options, required this.selected, required this.onSelect});
  final List<String> options;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final reduce = reducedMotion(context);
    return GlassSurface(
      radius: 22,
      shadow: false,
      padding: const EdgeInsets.all(4),
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth / options.length;
        return Stack(children: [
          AnimatedPositioned(
            duration: reduce ? Duration.zero : const Duration(milliseconds: 320),
            curve: Curves.easeOutBack,
            left: w * selected,
            width: w,
            top: 0,
            bottom: 0,
            child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), color: t.glassStrong, border: Border.all(color: t.edgeHi.withValues(alpha: .5)))),
          ),
          Row(children: [
            for (var i = 0; i < options.length; i++)
              Expanded(
                child: Pressable(
                  onTap: () => onSelect(i),
                  label: options[i],
                  selected: i == selected,
                  radius: 18,
                  minSize: 40,
                  child: Center(child: Text(options[i], style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: i == selected ? t.text : t.muted))),
                ),
              ),
          ]),
        ]);
      }),
    );
  }
}

/// Section label ("DESEMPENHO").
class GlassOverline extends StatelessWidget {
  const GlassOverline(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 6),
      child: Row(children: [
        Expanded(child: Semantics(header: true, child: Text(text.toUpperCase(), style: VigilType.overline.copyWith(color: t.muted)))),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

/// Honest empty state: says what is missing and why, never a made-up number.
class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key, required this.icon, required this.title, required this.text});
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    return GlassCard(
      label: '$title. $text',
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 22, color: t.muted),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: VigilType.headline.copyWith(color: t.text, fontSize: 15)),
            const SizedBox(height: 4),
            Text(text, style: VigilType.callout.copyWith(color: t.muted)),
          ]),
        ),
      ]),
    );
  }
}

/// Fades and slides a child in with a spring, [index] staggers siblings. No motion with reduced motion.
class SpringIn extends StatefulWidget {
  const SpringIn({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;

  @override
  State<SpringIn> createState() => _SpringInState();
}

class _SpringInState extends State<SpringIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController.unbounded(vsync: this, value: 0);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reducedMotion(context)) {
      _c.value = 1;
      return;
    }
    Future<void>.delayed(Duration(milliseconds: 40 * widget.index.clamp(0, 8)), () {
      if (mounted) _c.animateWith(SpringSimulation(vigilSpring, 0, 1, 0));
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) => Opacity(
          opacity: _c.value.clamp(0, 1),
          child: Transform.translate(offset: Offset(0, 14 * (1 - _c.value)), child: child),
        ),
      );
}

/// Small coloured status badge with an icon (shape as well as colour).
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.health, required this.label});
  final Health health;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    final c = t.health(health);
    final icon = switch (health) {
      Health.ok => Icons.check_circle_rounded,
      Health.warn => Icons.warning_amber_rounded,
      Health.critical => Icons.error_rounded,
      Health.unknown => Icons.radio_button_unchecked_rounded,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: c.withValues(alpha: .16), borderRadius: BorderRadius.circular(14), border: Border.all(color: c.withValues(alpha: .45))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: c),
        const SizedBox(width: 5),
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c))),
      ]),
    );
  }
}

/// Width classes for the responsive layouts.
enum VigilWidth {
  phone,
  tablet,
  desktop;

  static VigilWidth of(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w >= 1100 ? desktop : (w >= 700 ? tablet : phone);
  }
}
