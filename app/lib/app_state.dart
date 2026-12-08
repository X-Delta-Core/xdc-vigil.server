// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:26e3fb0a2cc24e80 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:io';

import 'package:flutter/widgets.dart';

import 'core/models.dart';
import 'core/vigil_core.dart';
import 'platform/native_bridge.dart';

bool get isPhone => Platform.isAndroid || Platform.isIOS;

String get platformName => Platform.isAndroid
    ? 'android'
    : Platform.isIOS
        ? 'ios'
        : Platform.isMacOS
            ? 'macos'
            : Platform.isWindows
                ? 'windows'
                : 'linux';

/// App-wide state: the core in use and the paired servers.
class AppState extends ChangeNotifier {
  AppState(this.core);

  final VigilCore core;
  List<PairedServer> servers = [];
  final Map<String, Summary> summaries = {};
  final Map<String, String> errors = {};

  Future<void> load() async {
    servers = await core.loadServers();
    notifyListeners();
    await refresh();
  }

  Future<void> refresh() async {
    await Future.wait([
      for (final s in servers)
        core.summary(s).then((v) {
          summaries[s.id] = v;
          errors.remove(s.id);
        }).catchError((Object e) {
          errors[s.id] = e.toString();
        }),
    ]);
    notifyListeners();
    if (!isPhone && !core.isDemo) {
      await NativeBridge.update([for (final s in servers) (name: s.name, health: healthOf(s))], fleetSentence());
    }
  }

  /// Adds or replaces servers (by id) and persists them.
  Future<void> addServers(List<PairedServer> added) async {
    final ids = {for (final s in added) s.id};
    servers = [...servers.where((s) => !ids.contains(s.id)), ...added];
    await core.saveServers(servers);
    notifyListeners();
    await refresh();
  }

  Future<void> setKind(PairedServer server, DeviceKind kind) async {
    server.kind = kind;
    await core.saveServers(servers);
    notifyListeners();
  }

  Future<void> remove(PairedServer server) async {
    servers = servers.where((s) => s.id != server.id).toList();
    summaries.remove(server.id);
    await core.saveServers(servers);
    notifyListeners();
  }

  Health healthOf(PairedServer s) =>
      errors.containsKey(s.id) ? Health.unknown : summaries[s.id]?.health ?? Health.unknown;

  /// The fleet in one sentence ("Tudo bem, exceto ...").
  String fleetSentence() {
    if (servers.isEmpty) return 'Nenhum servidor emparelhado';
    final attention = servers.where((s) => healthOf(s) == Health.critical || healthOf(s) == Health.warn).toList();
    final silent = servers.where((s) => healthOf(s) == Health.unknown).length;
    if (attention.isEmpty && silent == 0) return 'Tudo bem em ${servers.length} ${servers.length == 1 ? 'máquina' : 'máquinas'}';
    if (attention.isEmpty) return '$silent sem contacto';
    final names = attention.map((s) => s.name).take(2).join(', ');
    return 'Tudo bem, exceto $names';
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
