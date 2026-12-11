// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:bd4c2faee406fd69 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';

import 'ui/glass.dart';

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

/// Translucent material for floating navigation and controls (the Liquid Glass surface, see lib/ui/glass.dart).
class VigilGlass extends StatelessWidget {
  const VigilGlass({super.key, required this.child, this.radius = 24});
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) => GlassSurface(radius: radius, shadow: false, child: child);
}

class VigilBackdrop extends StatelessWidget {
  const VigilBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => GlassBackdrop(child: child);
}

/// Keeps a screen in the dark theme whatever the system theme is. Used for the pairing, scanner and
/// computer-link flows and the update panel, which are drawn with the fixed dark brand palette.
class DarkScope extends StatelessWidget {
  const DarkScope({super.key, required this.child, this.backdrop = true});
  final Widget child;
  final bool backdrop;

  @override
  Widget build(BuildContext context) => Theme(
        data: vigilTheme(),
        child: backdrop ? ColoredBox(color: VigilColors.background, child: GlassBackdrop(child: child)) : child,
      );
}

/// Route whose page always uses the dark theme.
Route<T> darkRoute<T>(Widget page) => MaterialPageRoute<T>(builder: (_) => DarkScope(child: page));

/// Theme for the app: [Brightness.dark] is the brand graphite and gold, [Brightness.light] the frosted ivory.
ThemeData vigilTheme([Brightness brightness = Brightness.dark]) {
  final tone = brightness == Brightness.dark ? VigilTone.dark : VigilTone.light;
  if (brightness == Brightness.light) {
    final scheme = ColorScheme.light(
      primary: tone.accent,
      onPrimary: tone.onAccent,
      secondary: tone.ok,
      surface: const Color(0xFFF4F1EA),
      onSurface: tone.text,
      error: tone.crit,
      outline: tone.muted,
    );
    final base = ThemeData(colorScheme: scheme, useMaterial3: true, brightness: Brightness.light);
    return base.copyWith(
      scaffoldBackgroundColor: tone.bgBottom,
      extensions: [tone],
      textTheme: base.textTheme.apply(bodyColor: tone.text, displayColor: tone.text),
      dividerColor: tone.track,
      appBarTheme: AppBarTheme(backgroundColor: Colors.transparent, foregroundColor: tone.text, elevation: 0),
      snackBarTheme: SnackBarThemeData(backgroundColor: const Color(0xFF1F2628), contentTextStyle: const TextStyle(color: Colors.white), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      dialogTheme: DialogThemeData(backgroundColor: const Color(0xFFF7F4EE), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Color(0xFFF7F4EE), shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28)))),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tone.accent,
          foregroundColor: tone.onAccent,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tone.text,
          minimumSize: const Size.fromHeight(54),
          side: BorderSide(color: tone.muted.withValues(alpha: .5)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
        ),
      ),
    );
  }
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
    extensions: [tone],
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
  const Eyebrow(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: TextStyle(fontSize: 11.5, letterSpacing: 2.6, fontWeight: FontWeight.w700, color: color ?? VigilTone.of(context).accent));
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
  Widget build(BuildContext context) => Text(text, style: TextStyle(fontSize: size, color: VigilTone.of(context).muted, height: 1.5));
}

/// Glass information panel with an icon.
class InfoPanel extends StatelessWidget {
  const InfoPanel({super.key, required this.icon, required this.text, this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = VigilTone.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(14),
      radius: 18,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: color ?? t.ok),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(fontSize: 13, color: t.textSoft, height: 1.5))),
      ]),
    );
  }
}