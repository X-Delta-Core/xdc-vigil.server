// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:26e3fb0a2cc24e80 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';

import 'account/account_service.dart';
import 'account/auto_delegate.dart';
import 'core/models.dart';
import 'core/vigil_core.dart';
import 'platform/native_bridge.dart';
import 'update/updater.dart';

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
  AppState(this.core) : updater = Updater(core);

  final VigilCore core;
  final Updater updater;

  /// The optional Vigil account (null in demo mode). The app works fully without it.
  AccountService? account;
  List<PairedServer> servers = [];

  /// Phone only: hands servers to the account's computers (docs/account.md section 8.2).
  AutoDelegator? delegator;
  Timer? _accountTimer;

  void attachAccount(AccountService service, AccountStore store) {
    account = service;
    service.addListener(notifyListeners);
    if (isPhone) {
      final d = AutoDelegator(core: core, account: service, servers: () => servers, store: store);
      d.addListener(notifyListeners);
      delegator = d;
      service.afterSync = d.run;
      // While the app is open: sync now and then, which also delegates to newly approved computers.
      _accountTimer = Timer.periodic(const Duration(minutes: 1), (_) => service.syncNow());
    } else {
      // Computers receive servers from the phone through the mailbox, with no network in common and no QR code.
      service.boxReceiver = (data) async {
        final secret = service.boxSecret;
        if (secret == null) return false;
        try {
          final received = await core.openHandoffBox(secret, data);
          if (received.isEmpty) return false;
          await addServers(received);
          return true;
        } catch (_) {
          return false;
        }
      };
      _accountTimer = Timer.periodic(const Duration(seconds: 10), (_) => service.pollMailbox());
    }
  }

  @override
  void dispose() {
    _accountTimer?.cancel();
    super.dispose();
  }
  final Map<String, Summary> summaries = {};
  final Map<String, String> errors = {};

  Future<void> load() async {
    servers = await core.loadServers();
    notifyListeners();
    await refresh();
  }

  Future<void> refresh() async {
    var hardwareChanged = false;
    await Future.wait([
      for (final s in servers)
        core.summary(s).then((v) {
          summaries[s.id] = v;
          errors.remove(s.id);
          unreachable.remove(s.id);
          // Keel reports the machine type with every summary; keep the latest so the photo is right offline.
          if (!v.hardware.isUnknown && v.hardware.toJson().toString() != s.hardware.toJson().toString()) {
            s.hardware = v.hardware;
            hardwareChanged = true;
          }
        }).catchError((Object e) {
          errors[s.id] = e.toString();
          if (e is VigilException && e.unreachable) {
            unreachable.add(s.id);
          } else {
            unreachable.remove(s.id);
          }
        }),
    ]);
    notifyListeners();
    if (hardwareChanged) await core.saveServers(servers);
    if (!isPhone && !core.isDemo) {
      await NativeBridge.update([for (final s in servers) (name: s.name, health: healthOf(s), kind: s.kind)], fleetSentence());
    }
  }

  /// Adds or replaces servers (by id) and persists them.
  Future<void> addServers(List<PairedServer> added) async {
    final ids = {for (final s in added) s.id};
    servers = [...servers.where((s) => !ids.contains(s.id)), ...added];
    await core.saveServers(servers);
    notifyListeners();
    account?.syncSoon();
    await refresh();
  }

  Future<void> remove(PairedServer server) async {
    servers = servers.where((s) => s.id != server.id).toList();
    summaries.remove(server.id);
    await core.saveServers(servers);
    notifyListeners();
    account?.syncSoon();
  }

  /// Servers whose last refresh did not reach them at all (no connection), as opposed to an error answer.
  final Set<String> unreachable = {};

  /// Unreachable and on a private network (Tailscale, LAN, VPN): this device is probably not on that network.
  bool offPrivateNetwork(PairedServer s) => unreachable.contains(s.id) && core.networkKind(s.url) != NetworkKind.public;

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
