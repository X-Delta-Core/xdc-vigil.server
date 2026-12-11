// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:59a94e99004ef1f5 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';

import 'package:flutter/material.dart';

import 'app_state.dart';
import 'core/core_factory.dart';
import 'core/vigil_core.dart';
import 'desktop/desktop_window.dart';
import 'desktop/notch_shell.dart';
import 'screens/home_screen.dart';
import 'theme.dart';
import 'update/updater.dart';
import 'widgets/device_lock.dart';

/// `flutter run --dart-define=VIGIL_DEMO=true` starts in demo mode (fake data, no network, no keystore).
const bool demoFromBuild = bool.fromEnvironment('VIGIL_DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  VigilCore core;
  String? startupError;
  try {
    core = await createCore(demo: demoFromBuild);
  } catch (e) {
    // Without the security core nothing real can run. A published app never pretends with fake data:
    // it shows what is wrong. Demo mode only exists when it was asked for at build time (VIGIL_DEMO).
    runApp(_CoreMissingApp(error: '$e'));
    return;
  }
  final state = AppState(core);
  // No online account: nothing about the user or their servers is stored on X Delta Core servers. Phones and
  // computers are linked directly (lib/sync/device_link.dart).
  await state.startLink();
  // Desktop: no app window, the notch strip and its drawer (lib/desktop). Phones: the app screens.
  if (DesktopWindow.supported) {
    runApp(DesktopNotchApp(state: state, startupError: startupError));
    _startBackground(state);
  } else {
    runApp(VigilApp(state: state, startupError: startupError));
  }
}

/// What `_VigilAppState.initState` does on phones, for the desktop shell.
void _startBackground(AppState state) {
  state.load();
  if (!state.core.isDemo) {
    unawaited(Updater.markStarted());
    unawaited(state.updater.start());
  }
  Timer.periodic(const Duration(seconds: 8), (_) => state.poll());
}

class VigilApp extends StatefulWidget {
  const VigilApp({super.key, required this.state, this.startupError});
  final AppState state;
  final String? startupError;

  @override
  State<VigilApp> createState() => _VigilAppState();
}

class _VigilAppState extends State<VigilApp> with WidgetsBindingObserver {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.state.load().then((_) => widget.state.phoneLink?.syncSoon());
    if (!widget.state.core.isDemo) {
      // Tells a pending install script that this version started; then a quiet check for a newer release.
      unawaited(Updater.markStarted());
      unawaited(widget.state.updater.start());
      _refreshTimer = Timer.periodic(const Duration(seconds: 8), (_) {
        if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
          unawaited(widget.state.poll());
        }
      });
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    widget.state.updater.stop();
    super.dispose();
  }

  /// Back in the foreground: fresh state, linked computers brought up to date, and a quiet update check.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (widget.state.core.isDemo) return;
    if (s == AppLifecycleState.paused) widget.state.invalidateSummaries();
    if (s != AppLifecycleState.resumed) return;
    unawaited(widget.state.refresh());
    widget.state.phoneLink?.syncSoon();
    unawaited(widget.state.updater.check());
  }

  @override
  Widget build(BuildContext context) => AppScope(
        state: widget.state,
        child: MaterialApp(
          title: 'XDC Vigil',
          debugShowCheckedModeBanner: false,
          // Liquid Glass in light and dark: follows the system setting.
          theme: vigilTheme(Brightness.light),
          darkTheme: vigilTheme(),
          themeMode: ThemeMode.system,
          builder: (context, child) => Column(children: [
            if (widget.state.core.isDemo) _DemoBanner(error: widget.startupError),
            Expanded(child: widget.state.core.isDemo
                ? (child ?? const SizedBox())
                : _PhoneEntrance(child: DeviceLock(child: child ?? const SizedBox()))),
          ]),
          home: const HomeScreen(),
        ),
      );
}

class _PhoneEntrance extends StatelessWidget {
  const _PhoneEntrance({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1150),
      curve: Curves.easeInOutCubic,
      child: child,
      builder: (context, progress, content) => Stack(fit: StackFit.expand, children: [
        IgnorePointer(ignoring: progress < 1, child: Opacity(opacity: const Interval(.46, 1).transform(progress), child: content)),
        if (progress < 1)
          IgnorePointer(child: Opacity(opacity: 1 - progress, child: DecoratedBox(
            decoration: const BoxDecoration(gradient: RadialGradient(
              radius: .9, colors: [Color(0xFF4A3820), VigilColors.background])),
            child: Center(child: Transform.scale(scale: .72 + .42 * progress, child: const VigilMark(size: 92))),
          ))),
      ]),
    );
  }
}

/// The security core (Rust) did not load: nothing can be paired or trusted, so say it plainly.
class _CoreMissingApp extends StatelessWidget {
  const _CoreMissingApp({required this.error});
  final String error;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'XDC Vigil',
        debugShowCheckedModeBanner: false,
        theme: vigilTheme(),
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.gpp_bad_outlined, size: 40),
                    const SizedBox(height: 16),
                    Text('O núcleo de segurança não carregou', style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 12),
                    const Text('Sem ele a Vigil não consegue emparelhar nem confiar em nenhum servidor, por isso não abre. '
                        'Instala a versão mais recente (no painel: Definições › Aplicação Vigil › Descarregar a aplicação).'),
                    const SizedBox(height: 16),
                    SelectableText(error, style: Theme.of(context).textTheme.bodySmall),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Always visible in demo mode so screenshots can never be mistaken for real servers.
class _DemoBanner extends StatelessWidget {
  const _DemoBanner({this.error});
  final String? error;

  @override
  Widget build(BuildContext context) => Material(
        color: VigilColors.gold,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Text(
              error == null ? 'MODO DEMONSTRAÇÃO · dados fictícios' : 'MODO DEMONSTRAÇÃO · $error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: VigilColors.goldInk, fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 1.4),
            ),
          ),
        ),
      );
}
