// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:2d92ffd610fb6593 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:convert';

/// Illustrations available for a machine (canvas: Device).
enum DeviceKind { laptop, mini, desktop, rack, vps, board }

DeviceKind deviceKindFrom(String? name) =>
    DeviceKind.values.firstWhere((k) => k.name == name, orElse: () => DeviceKind.rack);

enum Role { operator, admin }

enum Health { ok, warn, critical, unknown }

/// A server this device is paired with. `bindingJson` is the exact record from the Rust core and is the
/// only thing passed back to it; the other fields are read from it for display.
class PairedServer {
  PairedServer({required this.bindingJson, this.kind = DeviceKind.rack}) {
    final map = jsonDecode(bindingJson) as Map<String, dynamic>;
    final server = map['server'] as Map<String, dynamic>;
    id = server['id'] as String;
    name = server['name'] as String;
    url = map['url'] as String;
    keelKey = map['keel_key'] as String;
    role = (map['role'] as String) == 'admin' ? Role.admin : Role.operator;
  }

  final String bindingJson;
  DeviceKind kind;
  late final String id;
  late final String name;
  late final String url;
  late final String keelKey;
  late final Role role;

  bool get isAdmin => role == Role.admin;

  /// Reached without TLS on a private network (allowed by the contract when the admin chose it).
  bool get plainHttp => url.startsWith('http://');

  Map<String, dynamic> toStorage() => {'binding': bindingJson, 'kind': kind.name};

  static PairedServer fromStorage(Map<String, dynamic> m) =>
      PairedServer(bindingJson: m['binding'] as String, kind: deviceKindFrom(m['kind'] as String?));
}

double _num(Object? v) => v is num ? v.toDouble() : 0;
Map<String, dynamic> _map(Object? v) => v is Map<String, dynamic> ? v : const <String, dynamic>{};
String _str(Object? v) => v is String ? v : '';

class Usage {
  const Usage(this.used, this.total, [this._percent]);
  final double used;
  final double total;
  final double? _percent;
  double get percent => (_percent ?? (total > 0 ? used / total * 100 : 0)).clamp(0, 100).toDouble();

  static Usage parse(Object? v) {
    final m = _map(v);
    return Usage(_num(m['used']), _num(m['total']), m['percent'] is num ? _num(m['percent']) : null);
  }
}

/// `GET /api/vigil/v1/summary` (Keel shape: server, metrics, sites, alerts).
class Summary {
  const Summary({
    required this.name,
    required this.version,
    required this.os,
    required this.uptime,
    required this.cpu,
    required this.memory,
    required this.disk,
    required this.load,
    required this.rx,
    required this.tx,
    required this.sitesTotal,
    required this.sitesPublished,
    required this.alertsDanger,
    required this.alertsWarning,
  });

  final String name;
  final String version;
  final String os;
  final Duration uptime;
  final double cpu;
  final Usage memory;
  final Usage disk;
  final List<double> load;
  final double rx;
  final double tx;
  final int sitesTotal;
  final int sitesPublished;
  final int alertsDanger;
  final int alertsWarning;

  int get alerts => alertsDanger + alertsWarning;
  double get diskPercent => disk.percent;

  Health get health {
    if (alertsDanger > 0) return Health.critical;
    if (cpu >= 85 || memory.percent >= 85 || disk.percent >= 85 || alertsWarning > 0) return Health.warn;
    return Health.ok;
  }

  static Summary parse(String json) {
    final m = jsonDecode(json) as Map<String, dynamic>;
    final server = _map(m['server']);
    final metrics = _map(m['metrics']);
    final network = _map(metrics['network']);
    final sites = _map(m['sites']);
    final alerts = _map(m['alerts']);
    return Summary(
      name: _str(server['name']),
      version: _str(server['keel']),
      os: _str(_map(server['host'])['os']),
      uptime: Duration(seconds: _num(metrics['uptime']).toInt()),
      cpu: _num(metrics['cpu']),
      memory: Usage.parse(metrics['memory']),
      disk: Usage.parse(metrics['disk']),
      load: [for (final x in (metrics['load'] is List ? metrics['load'] as List<dynamic> : const <dynamic>[])) _num(x)],
      rx: _num(network['rx']),
      tx: _num(network['tx']),
      sitesTotal: _num(sites['total']).toInt(),
      sitesPublished: _num(sites['published']).toInt(),
      alertsDanger: _num(alerts['danger']).toInt(),
      alertsWarning: _num(alerts['warning']).toInt(),
    );
  }
}

/// One entry of `GET /api/vigil/v1/alerts`. `level` is `danger`, `warning` or `info`.
class Alert {
  const Alert({required this.id, required this.level, required this.title, required this.detail});
  final String id;
  final String level;
  final String title;
  final String detail;

  Health get health => switch (level) {
        'danger' => Health.critical,
        'warning' => Health.warn,
        _ => Health.ok,
      };

  static List<Alert> parseList(String json) {
    final m = jsonDecode(json) as Map<String, dynamic>;
    return [
      for (final a in (m['alerts'] is List ? m['alerts'] as List<dynamic> : const <dynamic>[]))
        if (a is Map<String, dynamic>)
          Alert(id: _str(a['id']), level: _str(a['level']), title: _str(a['title']), detail: _str(a['detail'])),
    ];
  }
}

enum TunnelPhase { open, starting, closed }

/// `GET /api/vigil/v1/tunnel`.
class TunnelStatus {
  const TunnelStatus(this.phase, [this.url, this.expires]);
  final TunnelPhase phase;
  final String? url;
  final DateTime? expires;

  static TunnelStatus parse(String json) {
    final m = jsonDecode(json) as Map<String, dynamic>;
    return switch (m['state']) {
      'open' => TunnelStatus(TunnelPhase.open, _str(m['url']),
          DateTime.fromMillisecondsSinceEpoch((_num(m['expires']) * 1000).toInt())),
      'starting' => const TunnelStatus(TunnelPhase.starting),
      _ => const TunnelStatus(TunnelPhase.closed),
    };
  }
}

/// What the QR code says, after validation and before any network traffic.
/// The server name is not in the QR code; it arrives with the approval.
class OfferInfo {
  const OfferInfo({required this.url, required this.fingerprint, required this.plainHttp});
  final String url;
  final String fingerprint;
  final bool plainHttp;
}

class ClaimInfo {
  const ClaimInfo({required this.requestId, required this.sas, required this.url, required this.keelKey});
  final String requestId;
  final String sas;
  final String url;
  final String keelKey;
}

enum PairPhase { pending, rejected, expired, approved }

class PairPoll {
  const PairPoll(this.phase, [this.server]);
  final PairPhase phase;
  final PairedServer? server;
}

class DelegateTarget {
  const DelegateTarget({required this.name, required this.platform, required this.host});
  final String name;
  final String platform;
  final String host;
}
