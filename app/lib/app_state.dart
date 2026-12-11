// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:26e3fb0a2cc24e80 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';

import 'core/models.dart';
import 'core/secure_store.dart';
import 'core/vigil_core.dart';
import 'platform/native_bridge.dart';
import 'sync/device_link.dart';
import 'update/updater.dart';

bool get isPhone => Platform.isAndroid || Platform.isIOS;

/// Name this device suggests for itself when it pairs (editable before the claim).
String defaultDeviceName() {
  if (Platform.isAndroid) return 'Telemóvel Android';
  if (Platform.isIOS) return 'iPhone';
  final raw = Platform.localHostname.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '').trim();
  final name = raw.isEmpty ? 'Computador' : raw;
  return name.length > 60 ? name.substring(0, 60) : name;
}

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

  /// There is no online account (no user data on X Delta Core servers): phones and computers are linked
  /// directly ([phoneLink], [linkReceiver]).
  List<PairedServer> servers = [];

  /// Phone only (not demo): the computers linked to this phone, kept in step automatically.
  PhoneLink? phoneLink;

  /// Computer only (not demo): receives servers from linked phones.
  LinkReceiver? linkReceiver;
  Timer? _linkTimer;

  /// Starts the direct phone/computer link for this platform. Never throws: without it the rest works.
  Future<void> startLink() async {
    if (core.isDemo) return;
    final store = SecureStore();
    try {
      if (isPhone) {
        final link = PhoneLink(core: core, store: store, servers: () => servers, deviceName: phoneName(), platform: platformName);
        await link.load();
        link.addListener(notifyListeners);
        phoneLink = link;
        // While the app is open: deliver anything new every 2 minutes (and right after a pairing or a resume).
        _linkTimer = Timer.periodic(const Duration(minutes: 2), (_) => link.sync());
      } else {
        final receiver = LinkReceiver(
          core: core,
          store: store,
          addServers: addServers,
          servers: () => servers,
          // Removed on the phone that delivered it: this computer revokes its own access in Keel, then forgets it.
          removeServer: (s) async {
            try {
              await core.unpair(s);
            } catch (_) {
              // Unreachable or already revoked: forget it here anyway.
            }
            await remove(s);
          },
          computerName: computerName(),
          platform: platformName,
        );
        await receiver.start();
        receiver.addListener(notifyListeners);
        linkReceiver = receiver;
      }
    } catch (_) {
      // Optional feature.
    }
  }

  /// This phone's name as shown on the computer: the device's host name when it has a real one, else the platform.
  static String phoneName() {
    final raw = Platform.localHostname.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '').trim();
    final name = (raw.isEmpty || raw.toLowerCase() == 'localhost') ? platformName : raw;
    return name.length > 64 ? name.substring(0, 64) : name;
  }

  /// This computer's name as shown on the phone.
  static String computerName() {
    final raw = Platform.localHostname.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '').trim();
    final name = raw.isEmpty ? 'Computador' : raw;
    return name.length > 64 ? name.substring(0, 64) : name;
  }

  @override
  void dispose() {
    _linkTimer?.cancel();
    linkReceiver?.stop();
    super.dispose();
  }
  final Map<String, Summary> summaries = {};
  final Map<String, String> errors = {};
  int _visibilityRevision = 0;

  List<PairedServer> get visibleServers => [for (final server in servers) if (canView(server)) server];

  bool canView(PairedServer server) => summaries.containsKey(server.id);

  void invalidateSummaries() {
    _visibilityRevision++;
    summaries.clear();
    notifyListeners();
  }

  /// True once the stored servers have been read (before that, screens show a short loading state).
  bool loaded = false;

  Future<void> load() async {
    servers = await core.loadServers();
    loaded = true;
    notifyListeners();
    await refresh();
  }

  /// When the last round of summaries finished (shown as "Atualizado às ...").
  DateTime? lastRefresh;
  bool refreshing = false;
  bool _probing = false;

  /// Verify the signed private route between telemetry refreshes.
  Future<void> poll() async {
    if (_probing || refreshing || servers.isEmpty) return;
    _probing = true;
    final revision = _visibilityRevision;
    var changed = false;
    var needsRefresh = false;
    var hasProof = false;
    try {
      await Future.wait([
        for (final s in servers)
          core.tunnelStatus(s).timeout(const Duration(seconds: 6)).then((_) {
            if (revision != _visibilityRevision || !servers.contains(s)) return;
            hasProof = true;
            needsRefresh |= !canView(s) || (summaries[s.id]?.sites.any(
              (site) => site.restartStatus == 'queued' || site.restartStatus == 'running',
            ) ?? false);
          }).catchError((Object error) {
            if (revision != _visibilityRevision || !servers.contains(s)) return;
            changed |= summaries.remove(s.id) != null || !errors.containsKey(s.id);
            errors[s.id] = error.toString();
            if (error is TimeoutException || error is VigilException && error.unreachable) {
              changed |= unreachable.add(s.id);
            } else {
              changed |= unreachable.remove(s.id);
            }
          }),
      ]);
      if (revision != _visibilityRevision) return;
      if (changed) {
        notifyListeners();
        await _updateDesktop();
      }
      if (hasProof && (needsRefresh || lastRefresh == null ||
          DateTime.now().difference(lastRefresh!) >= const Duration(seconds: 24))) {
        await refresh();
      }
    } finally {
      _probing = false;
    }
  }

  Future<void> refresh() async {
    if (refreshing) return;
    refreshing = true;
    notifyListeners();
    try {
      await _refresh();
    } finally {
      refreshing = false;
      lastRefresh = DateTime.now();
      notifyListeners();
    }
  }

  Future<void> _refresh() async {
    final revision = _visibilityRevision;
    var hardwareChanged = false;
    await Future.wait([
      for (final s in servers)
        core.summary(s).timeout(const Duration(seconds: 20)).then((v) {
          if (revision != _visibilityRevision || !servers.contains(s)) return;
          summaries[s.id] = v;
          errors.remove(s.id);
          unreachable.remove(s.id);
          // Keel reports the machine type with every summary; keep the latest so the photo is right offline.
          if (!v.hardware.isUnknown && v.hardware.toJson().toString() != s.hardware.toJson().toString()) {
            s.hardware = v.hardware;
            hardwareChanged = true;
          }
        }).catchError((Object e) {
          if (revision != _visibilityRevision || !servers.contains(s)) return;
          errors[s.id] = e.toString();
          summaries.remove(s.id);
          if (e is VigilException && e.unreachable) {
            unreachable.add(s.id);
          } else {
            unreachable.remove(s.id);
          }
        }),
    ]);
    notifyListeners();
    if (hardwareChanged) await core.saveServers(servers);
    await _updateDesktop();
  }

  Future<void> _updateDesktop() async {
    if (!isPhone && !core.isDemo) {
      await NativeBridge.update([for (final s in visibleServers) (name: s.name, health: healthOf(s), kind: s.kind)], fleetSentence());
    }
  }

  /// Adds or replaces servers (by id) and persists them.
  Future<void> addServers(List<PairedServer> added) async {
    final ids = {for (final s in added) s.id};
    servers = [...servers.where((s) => !ids.contains(s.id)), ...added];
    await core.saveServers(servers);
    notifyListeners();
    // A server paired on the phone goes to its linked computers straight away.
    phoneLink?.syncSoon();
    await refresh();
  }

  Future<void> remove(PairedServer server) async {
    servers = servers.where((s) => s.id != server.id).toList();
    summaries.remove(server.id);
    await core.saveServers(servers);
    notifyListeners();
    // Removed on the phone: its linked computers forget it too.
    await phoneLink?.serverRemoved(server);
  }

  /// "Pausar alertas": until this moment the desktop capsule stays quiet (no message in the strip). Local only:
  /// Keel keeps recording alerts and the numbers stay on screen.
  DateTime? alertsPausedUntil;

  bool get alertsPaused => alertsPausedUntil?.isAfter(DateTime.now()) ?? false;

  void pauseAlerts([Duration duration = const Duration(hours: 1)]) {
    alertsPausedUntil = DateTime.now().add(duration);
    notifyListeners();
  }

  void resumeAlerts() {
    alertsPausedUntil = null;
    notifyListeners();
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
