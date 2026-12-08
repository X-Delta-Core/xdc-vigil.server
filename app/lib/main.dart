// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:59a94e99004ef1f5 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'account/account_service.dart';
import 'account/rust_account_api.dart';
import 'app_state.dart';
import 'core/core_factory.dart';
import 'core/secure_store.dart';
import 'core/vigil_core.dart';
import 'desktop/desktop_window.dart';
import 'desktop/notch_shell.dart';
import 'screens/home_screen.dart';
import 'theme.dart';
import 'update/updater.dart';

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
  final state = AppState(core);
  if (!core.isDemo) {
    try {
      final store = SecureAccountStore(SecureStore());
      final account = AccountService(
        api: await RustAccountApi.create(),
        store: store,
        localServers: () => state.servers,
        handoffKey: core.devicePublicKey,
        openBrowser: (uri) => launchUrl(uri, mode: LaunchMode.externalApplication).then((_) {}),
        platform: platformName,
      );
      await account.load();
      state.attachAccount(account, store);
    } catch (_) {
      // The account is optional: without it everything else keeps working.
    }
  }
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
  state.load().then((_) => state.account?.syncSoon());
  if (!state.core.isDemo) {
    unawaited(Updater.markStarted());
    unawaited(state.updater.check());
  }
  // Keep the strip current: Keel is asked again every 60 s.
  Timer.periodic(const Duration(seconds: 60), (_) => state.refresh());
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
    widget.state.load().then((_) => widget.state.account?.syncSoon());
    if (!widget.state.core.isDemo) {
      // Tells a pending install script that this version started; then a quiet check for a newer release.
      unawaited(Updater.markStarted());
      unawaited(widget.state.updater.check());
    }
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
