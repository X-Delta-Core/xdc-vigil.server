// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:bd4c2faee406fd69 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// X Delta Core tokens (product spec, section 7).
abstract final class VigilColors {
  static const background = Color(0xFF07090A);
  static const surface = Color(0xFF0D1113);
  static const surface2 = Color(0xFF12171A);
  static const line = Color(0xFF1E2529);
  static const line2 = Color(0xFF2B3338);
  static const text = Color(0xFFECEFEC);
  static const muted = Color(0xFF8C9699);
  static const gold = Color(0xFFE2C385);
  static const goldInk = Color(0xFF141008);
  static const ivory = Color(0xFFC9CED0);
  static const ok = Color(0xFF9DC9B2);
  static const warn = Color(0xFFE7B75F);
  static const critical = Color(0xFFF4AFA3);
  static const maintenance = Color(0xFF8FA8C8);
  static const notch = Color(0xFF000000);
}

const monoFamily = 'monospace';

/// Translucent material for floating navigation and controls.
class VigilGlass extends StatelessWidget {
  const VigilGlass({super.key, required this.child, this.radius = 24});
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: const Color(0x55E2C385)),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xDE373126), Color(0xE215191A)]),
        ),
        child: child,
      ),
    ),
  );
}

class VigilBackdrop extends StatelessWidget {
  const VigilBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(gradient: RadialGradient(
      center: Alignment(.65, -1), radius: 1.15,
      colors: [Color(0xFF2C2418), Color(0xFF141718), VigilColors.background],
      stops: [0, .54, 1],
    )),
    child: child,
  );
}

ThemeData vigilTheme() {
  const scheme = ColorScheme.dark(
    primary: VigilColors.gold,
    onPrimary: VigilColors.goldInk,
    secondary: VigilColors.ok,
    surface: VigilColors.surface,
    onSurface: VigilColors.text,
    error: VigilColors.critical,
    outline: VigilColors.line2,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, brightness: Brightness.dark);
  return base.copyWith(
    scaffoldBackgroundColor: VigilColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: VigilColors.background,
      foregroundColor: VigilColors.text,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: VigilColors.text, letterSpacing: -0.3),
    ),
    cardTheme: CardThemeData(
      color: VigilColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: VigilColors.line)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: VigilColors.gold,
        foregroundColor: VigilColors.goldInk,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: base.textTheme.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: VigilColors.text,
        // Flutter's default disabled colour (38 % of text) is about 3.2:1 on the background; muted is 6.59:1.
        disabledForegroundColor: VigilColors.muted,
        minimumSize: const Size.fromHeight(54),
        side: const BorderSide(color: VigilColors.line2),
        backgroundColor: VigilColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: base.textTheme.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    dividerColor: VigilColors.line,
    textTheme: base.textTheme.apply(bodyColor: VigilColors.text, displayColor: VigilColors.text),
  );
}

/// The Vigil mark (eye with a server pupil). Generated from docs/assets/brand/vigil-mark.svg by
/// tools/app_icons.py; decorative, so screen readers skip it (the app name is always written next to it).
class VigilMark extends StatelessWidget {
  const VigilMark({super.key, this.size = 32});
  final double size;

  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/brand/vigil-mark.png', width: size, height: size, excludeFromSemantics: true, filterQuality: FilterQuality.medium);
}

/// Small caps label used above titles ("PASSO 1 DE 4").
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color = VigilColors.gold});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: TextStyle(fontSize: 11.5, letterSpacing: 2.6, fontWeight: FontWeight.w700, color: color));
}

class Headline extends StatelessWidget {
  const Headline(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.8, height: 1.15));
}

class Muted extends StatelessWidget {
  const Muted(this.text, {super.key, this.size = 14.5});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(text, style: TextStyle(fontSize: size, color: VigilColors.muted, height: 1.5));
}

/// Bordered information panel with an icon.
class InfoPanel extends StatelessWidget {
  const InfoPanel({super.key, required this.icon, required this.text, this.color = VigilColors.ok});
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: VigilColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: VigilColors.line),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5, color: Color(0xFFC6CCC8), height: 1.5))),
        ]),
      );
}
