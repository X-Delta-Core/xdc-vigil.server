// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:2d92ffd610fb6593 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:convert';

/// Machine type Keel reports in `server.hardware.kind`. The Rust core (core/src/model.rs) has already
/// normalised it: anything it does not know arrives as `unknown`. Each kind has a photo in assets/servers/.
enum HardwareKind {
  macMini('mac-mini'),
  macStudio('mac-studio'),
  macPro('mac-pro'),
  imac('imac'),
  macbook('macbook'),
  laptop('laptop'),
  desktop('desktop'),
  miniPc('mini-pc'),
  raspberryPi('raspberry-pi'),
  nas('nas'),
  vps('vps'),
  cloud('cloud'),
  container('container'),
  phone('phone'),
  unknown('unknown');

  const HardwareKind(this.wire);
  final String wire;

  static HardwareKind parse(Object? v) =>
      v is String ? values.firstWhere((k) => k.wire == v, orElse: () => unknown) : unknown;
}

/// `server.hardware` (display only). Older Keel versions omit it: [Hardware.unknown].
class Hardware {
  const Hardware({this.kind = HardwareKind.unknown, this.vendor, this.model, this.provider});
  static const unknown = Hardware();

  final HardwareKind kind;
  final String? vendor;
  final String? model;
  final String? provider;

  bool get isUnknown => kind == HardwareKind.unknown && vendor == null && model == null && provider == null;

  static Hardware parse(Object? v) {
    final m = _map(v);
    String? s(Object? x) => x is String && x.isNotEmpty ? x : null;
    return Hardware(kind: HardwareKind.parse(m['kind']), vendor: s(m['vendor']), model: s(m['model']), provider: s(m['provider']));
  }

  Map<String, dynamic> toJson() => {'kind': kind.wire, 'vendor': vendor, 'model': model, 'provider': provider};
}

enum Role { operator, admin }

enum Health { ok, warn, critical, unknown }

/// A server this device is paired with. `bindingJson` is the exact record from the Rust core and is the
/// only thing passed back to it; the other fields are read from it for display.
class PairedServer {
  PairedServer({required this.bindingJson, Hardware? hardware}) {
    final map = jsonDecode(bindingJson) as Map<String, dynamic>;
    final server = map['server'] as Map<String, dynamic>;
    id = server['id'] as String;
    name = server['name'] as String;
    url = map['url'] as String;
    keelKey = map['keel_key'] as String;
    role = (map['role'] as String) == 'admin' ? Role.admin : Role.operator;
    // Latest known value: from the last summary when stored, otherwise what Keel sent with the approval.
    this.hardware = hardware ?? Hardware.parse(server['hardware']);
  }

  final String bindingJson;
  late Hardware hardware;
  late final String id;
  late final String name;
  late final String url;
  late final String keelKey;
  late final Role role;

  HardwareKind get kind => hardware.kind;

  bool get isAdmin => role == Role.admin;

  /// Reached without TLS on a private network (allowed by the contract when the admin chose it).
  bool get plainHttp => url.startsWith('http://');

  Map<String, dynamic> toStorage() => {'binding': bindingJson, 'hardware': hardware.toJson()};

  static PairedServer fromStorage(Map<String, dynamic> m) => PairedServer(
        bindingJson: m['binding'] as String,
        hardware: m['hardware'] is Map<String, dynamic> ? Hardware.parse(m['hardware']) : null,
      );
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

typedef MetricPoint = ({DateTime at, double cpu, double memory, double disk});
typedef SiteSummary = ({String id, String name, bool published, bool restartable, double? deployedAt, String? restartStatus});
typedef ProcessSummary = ({String name, int pid, double cpu, double memory});

/// One mounted volume from `server.host.disks` (Keel reads it with psutil).
typedef DiskVolume = ({String mount, String device, String filesystem, double used, double total, double percent});

/// What Keel reports about the machine itself (`server.host`): kernel, architecture, processor and volumes.
class HostInfo {
  const HostInfo({this.kernel = '', this.arch = '', this.cpuName = '', this.cores = 0, this.disks = const []});
  static const unknown = HostInfo();
  final String kernel;
  final String arch;
  final String cpuName;
  final int cores;
  final List<DiskVolume> disks;

  bool get isEmpty => kernel.isEmpty && arch.isEmpty && cpuName.isEmpty && cores == 0 && disks.isEmpty;

  static HostInfo parse(Object? v) {
    final m = _map(v);
    final disks = m['disks'];
    return HostInfo(
      kernel: _str(m['kernel']),
      arch: _str(m['arch']),
      cpuName: _str(m['cpu']),
      cores: _num(m['cores']).toInt(),
      disks: [
        if (disks is List)
          for (final d in disks)
            if (d is Map && _num(d['total']) > 0)
              (
                mount: _str(d['mount']),
                device: _str(d['device']),
                filesystem: _str(d['filesystem']),
                used: _num(d['used']),
                total: _num(d['total']),
                percent: d['percent'] is num ? _num(d['percent']) : _num(d['used']) / _num(d['total']) * 100,
              ),
      ],
    );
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
    this.hardware = Hardware.unknown,
    this.history = const [],
    this.sites = const [],
    this.processes = const [],
    this.pinDigits = 0,
    this.host = HostInfo.unknown,
    this.perCpu = const [],
    this.swap,
    this.diskRead,
    this.diskWrite,
    this.processCount,
    this.memoryAvailable,
  });

  /// Optional fields below are `null`/empty when this Keel version does not send them (shown as "not reported").
  final HostInfo host;
  final List<double> perCpu;
  final Usage? swap;
  final double? diskRead;
  final double? diskWrite;
  final int? processCount;
  final double? memoryAvailable;

  final Hardware hardware;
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
  final List<MetricPoint> history;
  final List<SiteSummary> sites;
  final List<ProcessSummary> processes;
  final int pinDigits;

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
    final points = m['history'];
    final items = sites['items'];
    final processes = m['processes'];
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
      pinDigits: m['pin_digits'] == 6 ? 6 : (m['pin_digits'] == 4 ? 4 : 0),
      processes: [
        if (processes is List)
          for (final p in processes)
            if (p is Map && p['name'] is String)
              (name: p['name'] as String, pid: _num(p['pid']).toInt(), cpu: _num(p['cpu']), memory: _num(p['memory'])),
      ],
      history: [
        if (points is List)
          for (final p in points)
            if (p is List && p.length == 4 && p.every((value) => value is num && value.isFinite) &&
                _num(p[0]) > 0 && _num(p[0]) < 4102444800)
              (at: DateTime.fromMillisecondsSinceEpoch((_num(p[0]) * 1000).round()),
               cpu: _num(p[1]), memory: _num(p[2]), disk: _num(p[3])),
      ],
      sites: [
        if (items is List)
          for (final item in items)
            if (item is Map && item['name'] is String)
              (id: _str(item['id']), name: item['name'] as String, published: item['published'] == true,
               restartable: item['restartable'] == true,
               deployedAt: item['deployed_at'] is num ? _num(item['deployed_at']) : null,
               restartStatus: item['restart_status'] as String?),
      ],
      hardware: Hardware.parse(server['hardware']),
      host: HostInfo.parse(server['host']),
      perCpu: [for (final x in (metrics['per_cpu'] is List ? metrics['per_cpu'] as List<dynamic> : const <dynamic>[])) if (x is num) x.toDouble()],
      swap: metrics['swap'] is Map && _num(_map(metrics['swap'])['total']) > 0 ? Usage.parse(metrics['swap']) : null,
      diskRead: _map(metrics['io'])['read'] is num ? _num(_map(metrics['io'])['read']) : null,
      diskWrite: _map(metrics['io'])['write'] is num ? _num(_map(metrics['io'])['write']) : null,
      processCount: metrics['process_count'] is num ? _num(metrics['process_count']).toInt() : null,
      memoryAvailable: _map(metrics['memory'])['available'] is num ? _num(_map(metrics['memory'])['available']) : null,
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
  const DelegateTarget({required this.name, required this.platform, required this.host, this.desktopKey = ''});
  final String name;
  final String platform;
  final String host;

  /// The desktop's Keel device key from the QR code (`k`): identifies the same computer when its code is
  /// scanned again (lib/sync/device_link.dart).
  final String desktopKey;
}
