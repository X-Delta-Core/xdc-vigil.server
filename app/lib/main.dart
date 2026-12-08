// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:59a94e99004ef1f5 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'package:flutter/material.dart';

import 'app_state.dart';
import 'core/core_factory.dart';
import 'core/vigil_core.dart';
import 'screens/home_screen.dart';
import 'theme.dart';

/// `flutter run --dart-define=VIGIL_DEMO=true` starts in demo mode (fake data, no network, no keystore).
const bool demoFromBuild = bool.fromEnvironment('VIGIL_DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  VigilCore core;
  String? startupError;
  try {
    core = await createCore(demo: demoFromBuild);
  } catch (e) {
    // Without the security core nothing real can run: fall back to demo mode and say so.
    core = await createCore(demo: true);
    startupError = 'Núcleo de segurança indisponível: $e';
  }
  runApp(VigilApp(state: AppState(core), startupError: startupError));
}

class VigilApp extends StatefulWidget {
  const VigilApp({super.key, required this.state, this.startupError});
  final AppState state;
  final String? startupError;

  @override
  State<VigilApp> createState() => _VigilAppState();
}

class _VigilAppState extends State<VigilApp> {
  @override
  void initState() {
    super.initState();
    widget.state.load();
  }

  @override
  Widget build(BuildContext context) => AppScope(
        state: widget.state,
        child: MaterialApp(
          title: 'XDC Vigil',
          debugShowCheckedModeBanner: false,
          theme: vigilTheme(),
          builder: (context, child) => Column(children: [
            if (widget.state.core.isDemo) _DemoBanner(error: widget.startupError),
            Expanded(child: child ?? const SizedBox()),
          ]),
          home: const HomeScreen(),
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
