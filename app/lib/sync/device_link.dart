// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:787cfa53ae9f4b82 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
// Direct phone -> computer link: servers paired on the phone reach the computer with nothing stored on any
// X Delta Core server (there is no account and no relay).
//
// 1. The computer shows a QR code once: `vigil://delegate?v=1&k=<its key>&n&p&h=<addresses>&s=<secret>`
//    (core/src/handoff.rs). `h` lists its Tailscale addresses on a fixed port; it listens there
//    permanently while Vigil runs (the notch app always runs).
// 2. The phone keeps that code (in the system keystore). Whenever it holds an Administrator pairing the computer
//    does not have yet, and the computer is reachable, it asks that server's Keel to register the computer's
//    own key (`POST /api/vigil/v1/devices`, contract 6.1). Keel decides, and signs the grant.
// 3. The phone seals the grants with the secret (ChaCha20-Poly1305) and posts them to the computer, which opens
//    them, checks every Keel signature and adds the servers. Grants not yet delivered are kept and resent; Keel is
//    never asked twice for the same computer and server.
//
// Each device keeps its own key and its own access, revocable in Keel. The computer never holds the phone's key.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../core/handoff_transport.dart';
import '../core/models.dart';
import '../core/secure_store.dart';
import '../core/vigil_core.dart';

/// Port the computer listens on for linked phones (the next nine are tried if it is taken).
const int linkPort = 47390;

String _serverKey(PairedServer s) => '${s.id}|${s.url}';

/// Short stable id of a link code (the code itself holds the secret and is never shown or logged).
String linkCodeId(String code) {
  var h = 0xcbf29ce484222325;
  for (final unit in code.codeUnits) {
    h = ((h ^ unit) * 0x100000001b3) & 0x7fffffffffffffff;
  }
  return h.toRadixString(16).padLeft(15, '0');
}

/// A phone linked to this computer, as far as the computer knows it: what the phone told it when it synced,
/// and what the computer saw (when and from which address). No location is ever read: [address] is the phone's
/// private network (Tailscale or LAN) address.
class LinkedPhone {
  const LinkedPhone({required this.id, required this.name, required this.platform, required this.address, required this.linkedAt, required this.lastSeen, required this.servers});
  final String id;

  /// Null for a phone older than this feature (it does not send a name).
  final String? name;
  final String? platform;
  final String? address;
  final DateTime? linkedAt;
  final DateTime? lastSeen;

  /// Servers this phone delivered that are still on this computer.
  final int servers;
}

// ---- Computer side --------------------------------------------------------------------------------------

/// Computer: permanent listener for linked phones. Every code it has shown stays valid (a phone keeps the code
/// it scanned), up to [maxCodes]; "Desligar telemóveis" forgets them all.
class LinkReceiver extends ChangeNotifier {
  LinkReceiver({
    required this.core,
    required this.store,
    required this.addServers,
    required this.servers,
    required this.removeServer,
    required this.computerName,
    required this.platform,
    InternetAddress? bindAddress,
    Future<List<InternetAddress>> Function()? addresses,
  })  : _bindAddress = bindAddress,
        _addresses = addresses ?? linkAddresses;

  final VigilCore core;
  final SecureStore store;
  final Future<void> Function(List<PairedServer>) addServers;
  final List<PairedServer> Function() servers;

  /// Revokes this computer's own access in Keel (best effort) and forgets the server.
  final Future<void> Function(PairedServer) removeServer;
  final String computerName;
  final String platform;
  final InternetAddress? _bindAddress;
  final Future<List<InternetAddress>> Function() _addresses;

  static const maxCodes = 8;
  static const _codesKey = 'xdc.vigil.link.codes.v1';
  static const _portKey = 'xdc.vigil.link.port.v1';
  static const _logKey = 'xdc.vigil.link.log.v1';
  static const _receivedKey = 'xdc.vigil.link.received.v1';
  static const _usedKey = 'xdc.vigil.link.used.v1';
  static const _phonesKey = 'xdc.vigil.link.phones.v1';

  /// Most codes kept that a phone has used (one per linked phone); unused codes beyond [maxCodes] are dropped first.
  static const maxUsedCodes = 32;

  /// Per code: the servers (id|url) that arrived with it. A phone may only remove what it delivered itself.
  /// Key `*`: servers received before origins were recorded (any linked phone may remove those).
  final Map<String, Set<String>> _received = {};

  /// Codes a phone has used (delivered or synced with): never dropped to make room for a new code.
  final Set<String> _used = {};

  HttpServer? _server;
  List<String> _codes = [];
  int _failures = 0;
  DateTime _failureWindow = DateTime.now();

  /// Why the listener is not running (shown in the link screen), or null.
  String? error;
  int get port => _server?.port ?? 0;
  bool get listening => _server != null;

  /// Phones linked to this computer (codes that a phone has used).
  int get linkedPhones => _codes.where(_used.contains).length;

  /// True once a phone has used [code]: it belongs to that phone, so the next phone needs a fresh one.
  bool isUsed(String code) => _used.contains(code);

  /// What each used code's phone told us: code id -> {name, platform, address, linked, seen} (all optional).
  final Map<String, Map<String, dynamic>> _meta = {};

  /// The linked phones, most recently seen first.
  List<LinkedPhone> get phones {
    final list = <LinkedPhone>[];
    for (final code in _codes) {
      if (!_used.contains(code)) continue;
      final id = linkCodeId(code);
      final m = _meta[id] ?? const <String, dynamic>{};
      DateTime? at(Object? ms) => ms is int ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
      final mine = _received[code]?.where((k) => servers().any((s) => _serverKey(s) == k)).length ?? 0;
      list.add(LinkedPhone(
        id: id,
        name: m['name'] as String?,
        platform: m['platform'] as String?,
        address: m['address'] as String?,
        linkedAt: at(m['linked']),
        lastSeen: at(m['seen']),
        servers: mine,
      ));
    }
    list.sort((a, b) => (b.lastSeen ?? DateTime.fromMillisecondsSinceEpoch(0)).compareTo(a.lastSeen ?? DateTime.fromMillisecondsSinceEpoch(0)));
    return list;
  }

  String? _clean(Object? v, int max) {
    if (v is! String) return null;
    final t = v.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '').trim();
    return t.isEmpty ? null : (t.length > max ? t.substring(0, max) : t);
  }

  /// Remembers what we know of the phone behind [code] (name and platform when it sent them, the address it came from).
  Future<void> _remember(String code, {Object? device, String? address}) async {
    final id = linkCodeId(code);
    final m = _meta.putIfAbsent(id, () => {'linked': DateTime.now().millisecondsSinceEpoch});
    m['seen'] = DateTime.now().millisecondsSinceEpoch;
    if (address != null) m['address'] = address;
    if (device is Map<String, dynamic>) {
      final name = _clean(device['name'], 64);
      final platform = _clean(device['platform'], 24);
      if (name != null) m['name'] = name;
      if (platform != null) m['platform'] = platform;
    }
    await store.writeText(_phonesKey, jsonEncode(_meta));
  }

  /// Unlinks one phone: its code stops working, so it can no longer deliver, sync or remove servers here. The servers
  /// it already delivered stay on this computer (remove them from the list if they are not wanted).
  Future<void> forgetPhone(String id) async {
    final code = _codes.where((c) => linkCodeId(c) == id).firstOrNull;
    if (code == null) return;
    _codes = _codes.where((c) => c != code).toList();
    _used.remove(code);
    _received.remove(code);
    _meta.remove(id);
    await _saveCodes();
    await _saveReceived();
    await store.writeText(_phonesKey, jsonEncode(_meta));
    notifyListeners();
  }

  Future<void> _saveCodes() async {
    await store.writeText(_codesKey, jsonEncode(_codes));
    await store.writeText(_usedKey, jsonEncode(_used.where(_codes.contains).toList()));
  }

  Future<void> _saveReceived() =>
      store.writeText(_receivedKey, jsonEncode({for (final e in _received.entries) e.key: e.value.toList()}));

  Future<void> _markUsed(String code) async {
    if (_used.add(code)) {
      await _saveCodes();
      notifyListeners();
    }
  }

  /// Last deliveries, newest first: (when, how many servers).
  List<({DateTime at, int count})> log = [];

  Future<void> start() async {
    try {
      final raw = await store.readText(_codesKey);
      _codes = raw == null ? [] : [for (final c in jsonDecode(raw) as List<dynamic>) c as String];
      final used = await store.readText(_usedKey);
      if (used != null) _used.addAll([for (final c in jsonDecode(used) as List<dynamic>) c as String]);
      final got = await store.readText(_receivedKey);
      if (got != null) {
        final v = jsonDecode(got);
        if (v is List) {
          // Before origins were recorded.
          _received['*'] = {for (final k in v) k as String};
        } else if (v is Map<String, dynamic>) {
          v.forEach((code, keys) => _received[code] = {for (final k in keys as List<dynamic>) k as String});
        }
      }
      final phonesRaw = await store.readText(_phonesKey);
      if (phonesRaw != null) {
        (jsonDecode(phonesRaw) as Map<String, dynamic>).forEach((id, m) => _meta[id] = Map<String, dynamic>.from(m as Map));
      }
      final logRaw = await store.readText(_logKey);
      if (logRaw != null) {
        log = [
          for (final e in jsonDecode(logRaw) as List<dynamic>)
            (at: DateTime.fromMillisecondsSinceEpoch((e as Map<String, dynamic>)['at'] as int), count: e['count'] as int),
        ];
      }
    } catch (_) {
      _codes = [];
    }
    final saved = int.tryParse(await store.readText(_portKey) ?? '');
    for (final p in [if (saved != null) saved, for (var i = 0; i < 10; i++) linkPort + i]) {
      try {
        // All interfaces: the Tailscale and LAN addresses can change while Vigil runs. Peers outside private
        // networks are refused in [_handle], and nothing is accepted unless it opens with a shown secret.
        _server = await HttpServer.bind(_bindAddress ?? InternetAddress.anyIPv4, p);
        break;
      } on SocketException {
        continue;
      }
    }
    if (_server == null) {
      error = 'Não foi possível escutar nas portas $linkPort a ${linkPort + 9}.';
    } else {
      error = null;
      if (saved != _server!.port) await store.writeText(_portKey, '${_server!.port}');
      _server!.listen(_handle, onError: (_) {});
    }
    notifyListeners();
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  /// The code to show as a QR. The last one is shown again while no phone has used it and the addresses are the
  /// same (opening the page many times creates nothing); otherwise a fresh one (new secret). Codes a phone has
  /// used are kept until [forgetAll]; when room is needed, unused codes go first.
  Future<String> newCode() async {
    if (_server == null) throw VigilException(error ?? 'O Vigil não está a escutar o telemóvel.');
    final addresses = await _addresses();
    if (addresses.isEmpty) {
      throw const VigilException('Ligue o Tailscale no computador e no telemóvel, na mesma tailnet, para criar a ligação.');
    }
    final hosts = addresses.map((a) => '${a.address}:${_server!.port}').join(',');
    final last = _codes.isEmpty ? null : _codes.last;
    if (last != null && !_used.contains(last)) {
      try {
        if ((await core.inspectDelegateUri(last)).host == hosts) return last;
      } catch (_) {
        // Not readable any more: make a new one.
      }
    }
    final code = await core.delegateOfferUri(name: computerName, platform: platform, host: hosts);
    final codes = [..._codes, code];
    // Drop unused codes first (oldest first), never the one just made; then, past the hard limit, the oldest.
    while (codes.where((c) => !_used.contains(c)).length > maxCodes) {
      codes.remove(codes.firstWhere((c) => !_used.contains(c)));
    }
    while (codes.length > maxCodes + maxUsedCodes) {
      codes.removeAt(0);
    }
    _codes = codes;
    _used.retainAll(_codes);
    await _saveCodes();
    notifyListeners();
    return code;
  }

  /// A sync request from a linked phone: `{"v":1,"t":<unix s>,"remove":[{"id","url"}]}`. Removals apply only to
  /// servers that arrived from a phone (never to one paired here with a Keel code); this computer then revokes
  /// its own access in Keel and forgets the server. The reply, sealed for the same code, lists every server this
  /// computer holds, so the phone shows what is really here. Null when nothing opens it.
  Future<Uint8List?> _sync(Uint8List data, [String? peer]) async {
    for (final code in _codes.reversed) {
      Map<String, dynamic> request;
      try {
        request = jsonDecode(await core.openLinkMessage(code, data, reply: false)) as Map<String, dynamic>;
      } catch (_) {
        continue;
      }
      final t = request['t'];
      final age = t is int ? DateTime.now().millisecondsSinceEpoch ~/ 1000 - t : null;
      // Old requests are not replayed (removals are idempotent anyway, but a stale list is not trusted).
      if (request['v'] != 1 || age == null || age.abs() > 600) return null;
      await _markUsed(code);
      await _remember(code, device: request['device'], address: peer);
      notifyListeners();
      var changed = false;
      for (final r in (request['remove'] as List<dynamic>? ?? const []).take(64)) {
        final m = r as Map<String, dynamic>;
        final key = '${m['id']}|${m['url']}';
        // Only what this phone delivered (or what arrived before origins were recorded).
        if (!(_received[code]?.contains(key) ?? false) && !(_received['*']?.contains(key) ?? false)) continue;
        final target = servers().where((s) => _serverKey(s) == key).firstOrNull;
        if (target != null) await removeServer(target);
        for (final set in _received.values) {
          set.remove(key);
        }
        changed = true;
      }
      if (changed) {
        await _saveReceived();
        notifyListeners();
      }
      final reply = jsonEncode({
        'v': 1,
        'servers': [for (final s in servers()) {'id': s.id, 'url': s.url}],
      });
      return core.sealLinkMessage(code, reply, reply: true);
    }
    return null;
  }

  /// Stops accepting deliveries from every phone linked so far (servers already received stay).
  Future<void> forgetAll() async {
    _codes = [];
    _used.clear();
    await store.deleteText(_codesKey);
    await store.deleteText(_usedKey);
    // What phones delivered stays here, but no phone can remove it any more.
    _received.clear();
    _meta.clear();
    await store.deleteText(_receivedKey);
    await store.deleteText(_phonesKey);
    notifyListeners();
  }

  Future<void> _handle(HttpRequest req) async {
    try {
      final peer = req.connectionInfo?.remoteAddress;
      if (peer == null ||
          !isPrivatePeer(peer) ||
          req.method != 'POST' ||
          (req.uri.path != handoffPath && req.uri.path != linkPath) ||
          req.contentLength > maxHandoffBytes) {
        req.response.statusCode = HttpStatus.notFound;
        return;
      }
      // Brute force is pointless (256-bit secret), but a flood is cut short anyway.
      final now = DateTime.now();
      if (now.difference(_failureWindow) > const Duration(minutes: 1)) {
        _failureWindow = now;
        _failures = 0;
      }
      if (_failures >= 20) {
        req.response.statusCode = HttpStatus.tooManyRequests;
        return;
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in req.timeout(const Duration(seconds: 10))) {
        builder.add(chunk);
        if (builder.length > maxHandoffBytes) throw const FormatException('too large');
      }
      final data = builder.takeBytes();
      if (req.uri.path == linkPath) {
        final reply = await _sync(data, peer.address);
        if (reply == null) {
          _failures++;
          req.response.statusCode = HttpStatus.badRequest;
        } else {
          req.response.statusCode = HttpStatus.ok;
          req.response.headers.contentType = ContentType.binary;
          req.response.add(reply);
        }
        return;
      }
      for (final code in _codes.reversed) {
        try {
          final servers = await core.openHandoff(code, data);
          await addServers(servers);
          _received.putIfAbsent(code, () => {}).addAll(servers.map(_serverKey));
          await _saveReceived();
          await _markUsed(code);
          await _remember(code, address: peer.address);
          log = [(at: DateTime.now(), count: servers.length), ...log.take(19)];
          await store.writeText(_logKey, jsonEncode([for (final e in log) {'at': e.at.millisecondsSinceEpoch, 'count': e.count}]));
          notifyListeners();
          req.response.statusCode = HttpStatus.noContent;
          return;
        } catch (_) {
          // Another code, or not ours.
        }
      }
      _failures++;
      req.response.statusCode = HttpStatus.badRequest;
    } catch (_) {
      _failures++;
      req.response.statusCode = HttpStatus.badRequest;
    } finally {
      try {
        await req.response.close();
      } catch (_) {}
    }
  }
}

// ---- Phone side -----------------------------------------------------------------------------------------

enum ShareState { delivered, pending, operatorOnly, alreadyKnown, failed, removedThere }

/// One computer this phone is linked to.
class LinkedComputer {
  LinkedComputer({
    required this.code,
    required this.name,
    required this.platform,
    required this.hosts,
    required this.key,
    required this.linkedAt,
    Map<String, int>? delivered,
    Map<String, String>? pending,
    Map<String, String>? refused,
    Set<String>? toRemove,
    this.has,
    this.lastSeen,
  })  : delivered = delivered ?? {},
        pending = pending ?? {},
        refused = refused ?? {},
        toRemove = toRemove ?? {};

  /// The scanned `vigil://delegate` code (holds the secret: kept only in the keystore).
  final String code;
  final String name;
  final String platform;
  final List<String> hosts;
  final String key;
  final DateTime linkedAt;

  /// Server key -> when it was delivered.
  final Map<String, int> delivered;

  /// Server key -> Keel's signed grant, not yet delivered (resent until the computer takes it).
  final Map<String, String> pending;

  /// Server key -> why Keel refused (not retried automatically).
  final Map<String, String> refused;

  /// Servers removed on this phone that the computer still has to forget (sent with the next sync).
  final Set<String> toRemove;

  /// Servers the computer reported holding at the last sync (null before the first answer).
  Set<String>? has;
  DateTime? lastSeen;

  /// Not persisted: reachable at the last sync, and the last delivery error.
  bool reachable = false;
  String? lastError;

  Map<String, dynamic> toJson() => {
        'code': code,
        'name': name,
        'platform': platform,
        'hosts': hosts,
        'key': key,
        'linked': linkedAt.millisecondsSinceEpoch,
        'delivered': delivered,
        'pending': pending,
        'refused': refused,
        'remove': toRemove.toList(),
        'has': has?.toList(),
        'seen': lastSeen?.millisecondsSinceEpoch,
      };

  static LinkedComputer fromJson(Map<String, dynamic> m) => LinkedComputer(
        code: m['code'] as String,
        name: m['name'] as String,
        platform: m['platform'] as String,
        hosts: [for (final h in m['hosts'] as List<dynamic>) h as String],
        key: m['key'] as String? ?? '',
        linkedAt: DateTime.fromMillisecondsSinceEpoch(m['linked'] as int),
        delivered: (m['delivered'] as Map<String, dynamic>? ?? {}).map((k, v) => MapEntry(k, v as int)),
        pending: (m['pending'] as Map<String, dynamic>? ?? {}).map((k, v) => MapEntry(k, v as String)),
        refused: (m['refused'] as Map<String, dynamic>? ?? {}).map((k, v) => MapEntry(k, v as String)),
        toRemove: {for (final k in m['remove'] as List<dynamic>? ?? const []) k as String},
        has: m['has'] == null ? null : {for (final k in m['has'] as List<dynamic>) k as String},
        lastSeen: m['seen'] == null ? null : DateTime.fromMillisecondsSinceEpoch(m['seen'] as int),
      );

  ShareState stateOf(PairedServer s) {
    final k = _serverKey(s);
    final known = has;
    if (known != null && known.contains(k)) return ShareState.delivered;
    // Delivered before, gone now: removed on the computer. Not delivered again unless asked ("Tentar").
    if (known != null && delivered.containsKey(k) && !pending.containsKey(k)) return ShareState.removedThere;
    if (delivered.containsKey(k)) return ShareState.delivered;
    if (pending.containsKey(k)) return ShareState.pending;
    if (refused.containsKey(k)) return refused[k] == 'known' ? ShareState.alreadyKnown : ShareState.failed;
    if (!s.isAdmin) return ShareState.operatorOnly;
    return ShareState.pending;
  }
}

/// Phone: the computers linked to it, kept in step with its servers automatically.
class PhoneLink extends ChangeNotifier {
  PhoneLink({required this.core, required this.store, required this.servers, this.deviceName, this.platform});

  final VigilCore core;
  final SecureStore store;
  final List<PairedServer> Function() servers;

  /// Sent to the computer with each sync, so its list of linked phones can say which phone is which.
  final String? deviceName;
  final String? platform;

  static const _key = 'xdc.vigil.link.computers.v1';

  List<LinkedComputer> computers = [];
  bool syncing = false;
  DateTime? lastSync;
  Timer? _soon;

  Future<void> load() async {
    try {
      final raw = await store.readText(_key);
      computers = raw == null ? [] : [for (final m in jsonDecode(raw) as List<dynamic>) LinkedComputer.fromJson(m as Map<String, dynamic>)];
    } catch (_) {
      computers = [];
    }
    notifyListeners();
  }

  Future<void> _save() => store.writeText(_key, jsonEncode([for (final c in computers) c.toJson()]));

  /// Adds the computer from its QR code (or replaces the same computer's older code) and syncs at once.
  Future<LinkedComputer> link(String code) async {
    final t = await core.inspectDelegateUri(code);
    final old = computers.where((c) => c.key.isNotEmpty && c.key == t.desktopKey).firstOrNull;
    final c = LinkedComputer(
      code: code,
      name: t.name,
      platform: t.platform,
      hosts: t.host.split(','),
      key: t.desktopKey,
      linkedAt: DateTime.now(),
      // The same computer again (new address or a new code): what it already has stays delivered.
      delivered: old?.delivered,
      pending: old?.pending,
      refused: old?.refused,
      toRemove: old?.toRemove,
      has: old?.has,
    );
    computers = [...computers.where((x) => x != old), c];
    await _save();
    notifyListeners();
    await sync();
    return c;
  }

  Future<void> unlink(LinkedComputer c) async {
    computers = computers.where((x) => x != c).toList();
    await _save();
    notifyListeners();
  }

  /// Retry a server Keel refused before (after it was revoked in Keel, say), or one removed on the computer.
  Future<void> retry(LinkedComputer c, PairedServer s) async {
    final k = _serverKey(s);
    c.refused.remove(k);
    c.delivered.remove(k);
    await _save();
    await sync();
  }

  /// This phone removed a server: every linked computer that got it from here forgets it too (it revokes its own
  /// access in Keel). Sent with the next sync, kept until the computer answers.
  Future<void> serverRemoved(PairedServer s) async {
    final k = _serverKey(s);
    for (final c in computers) {
      if (c.delivered.containsKey(k) || (c.has?.contains(k) ?? false) || c.pending.containsKey(k)) c.toRemove.add(k);
      c.delivered.remove(k);
      c.pending.remove(k);
      c.refused.remove(k);
    }
    await _save();
    notifyListeners();
    syncSoon();
  }

  /// Sends the removals and reads what the computer holds. False when it did not answer (older Vigil).
  Future<bool> _exchange(LinkedComputer c, String host) async {
    final remove = [
      for (final k in c.toRemove)
        if (k.contains('|')) {'id': k.substring(0, k.indexOf('|')), 'url': k.substring(k.indexOf('|') + 1)},
    ];
    try {
      final request = jsonEncode({
        'v': 1,
        't': DateTime.now().millisecondsSinceEpoch ~/ 1000,
        'remove': remove,
        if (deviceName != null) 'device': {'name': deviceName, if (platform != null) 'platform': platform},
      });
      final answer = await postLink(host, await core.sealLinkMessage(c.code, request, reply: false));
      final reply = jsonDecode(await core.openLinkMessage(c.code, answer, reply: true)) as Map<String, dynamic>;
      c.has = {
        for (final s in reply['servers'] as List<dynamic>) '${(s as Map<String, dynamic>)['id']}|${s['url']}',
      };
      c.toRemove.clear();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Sync shortly (coalesces bursts: a pairing, a resume, a timer).
  void syncSoon([Duration delay = const Duration(seconds: 2)]) {
    _soon?.cancel();
    _soon = Timer(delay, sync);
  }

  /// For every linked computer that answers: register it on each Administrator server it lacks, then deliver.
  Future<void> sync() async {
    if (syncing || computers.isEmpty || core.isDemo) return;
    syncing = true;
    notifyListeners();
    try {
      for (final c in computers) {
        final host = await firstReachable(c.hosts);
        c.reachable = host != null;
        if (host == null) {
          c.lastError = null;
          continue;
        }
        c.lastSeen = DateTime.now();
        await _exchange(c, host);
        await _save();
        for (final s in servers()) {
          final k = _serverKey(s);
          // Already there (delivered, or added on the computer with a Keel code): Keel is not asked.
          if (c.has?.contains(k) ?? false) continue;
          if (!s.isAdmin || c.delivered.containsKey(k) || c.pending.containsKey(k) || c.refused.containsKey(k)) continue;
          try {
            c.pending[k] = await core.delegateToDesktop(s, c.code);
          } catch (e) {
            final text = e.toString();
            // 409: Keel already knows this computer's key on that server (linked before, by QR or code).
            c.refused[k] = text.contains('(HTTP 409)') ? 'known' : text.split('\n').first;
          }
          // Saved at once: a grant is never requested twice.
          await _save();
        }
        if (c.pending.isEmpty) continue;
        try {
          final sealed = await core.sealHandoff(c.code, c.pending.values.toList());
          await sendHandoff(host, sealed);
          final now = DateTime.now().millisecondsSinceEpoch;
          final sent = c.pending.keys.toList();
          for (final k in sent) {
            c.delivered[k] = now;
          }
          c.pending.clear();
          c.lastError = null;
          // Confirm with the computer's own list (an older computer does not answer: trust the delivery).
          if (!await _exchange(c, host)) c.has?.addAll(sent);
        } catch (e) {
          c.lastError = e is HttpException ? e.message : 'A entrega não chegou ao computador. Volta a tentar sozinho.';
        }
        await _save();
      }
    } finally {
      syncing = false;
      lastSync = DateTime.now();
      notifyListeners();
    }
  }

  /// One line for the settings list.
  String summaryOf(LinkedComputer c) {
    final all = servers();
    final done = all.where((s) => c.stateOf(s) == ShareState.delivered || c.stateOf(s) == ShareState.alreadyKnown).length;
    final waiting = all.where((s) => s.isAdmin && c.stateOf(s) == ShareState.pending).length;
    final parts = <String>[
      '$done de ${all.length} ${all.length == 1 ? 'servidor' : 'servidores'}',
      if (waiting > 0) '$waiting por entregar',
      c.reachable ? 'ligado' : (c.lastSeen == null ? 'ainda não visto' : 'fora de alcance'),
    ];
    return parts.join(' · ');
  }
}
