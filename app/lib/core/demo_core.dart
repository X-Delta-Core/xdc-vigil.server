// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:7cf56f2e6e7c624c - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'models.dart';
import 'vigil_core.dart';

/// Demo mode for presentations and public screenshots. All data is fake, names end in `.example`,
/// and nothing touches the network or the keystore.
class DemoCore implements VigilCore {
  @override
  Future<void> restartSite(PairedServer server, String id) async {
    throw const VigilException('O modo de demonstração não reinicia projetos.');
  }
  DemoCore();

  @override
  bool get isDemo => true;

  /// Same shape the Rust core stores; `hardware` as Keel sends it with the approval.
  static String _binding(String id, String name, String role, [Map<String, Object?>? hardware]) => jsonEncode({
        'url': 'https://$name.example',
        'keel_key': 'DEMO-KEY-NOT-REAL-${id.toUpperCase()}',
        'server': {'id': id, 'name': name, 'url': 'https://$name.example', if (hardware != null) 'hardware': hardware},
        'device_id': 'demo-device',
        'role': role,
      });

  final List<PairedServer> _servers = [
    PairedServer(bindingJson: _binding('s-demo-1', 'demo-web-01', 'admin', {'kind': 'unknown'})),
    PairedServer(bindingJson: _binding('s-demo-2', 'demo-api-eu', 'operator', {'kind': 'vps', 'provider': 'hetzner'})),
    PairedServer(bindingJson: _binding('s-demo-3', 'demo-studio-mini', 'admin', {'kind': 'mac-mini', 'vendor': 'Apple', 'model': 'Mac mini'})),
    PairedServer(bindingJson: _binding('s-demo-4', 'demo-lab-board', 'operator', {'kind': 'raspberry-pi', 'model': 'Raspberry Pi 4 Model B'})),
  ];

  static const _summaries = {
    's-demo-1': (cpu: 23.0, mem: 41.0, disk: 58.0, up: 6, down: 0, alerts: 0, days: 41),
    's-demo-2': (cpu: 64.0, mem: 72.0, disk: 86.0, up: 3, down: 0, alerts: 1, days: 12),
    's-demo-3': (cpu: 12.0, mem: 33.0, disk: 22.0, up: 0, down: 0, alerts: 0, days: 3),
    's-demo-4': (cpu: 91.0, mem: 88.0, disk: 47.0, up: 1, down: 1, alerts: 2, days: 77),
  };

  Future<void> _delay([int ms = 350]) => Future<void>.delayed(Duration(milliseconds: ms));

  @override
  Future<String> devicePublicKey() async => 'DEMO-DEVICE-KEY';

  @override
  Future<List<PairedServer>> loadServers() async => List.of(_servers);

  @override
  Future<void> saveServers(List<PairedServer> servers) async {
    _servers
      ..clear()
      ..addAll(servers);
  }

  @override
  Future<OfferInfo> inspectPairUri(String uri) async =>
      const OfferInfo(url: 'https://demo-new.example', fingerprint: 'DEMO 0000 0000 0000 0000', plainHttp: false);

  @override
  Future<ClaimInfo> claim(String uri, {required String deviceName, required String platform}) async {
    await _delay();
    return const ClaimInfo(requestId: 'demo-request', sas: '482071', url: 'https://demo-new.example', keelKey: 'DEMO');
  }

  int _polls = 0;

  @override
  Future<PairPoll> pollStatus(ClaimInfo claim) async {
    await _delay();
    if (++_polls < 3) return const PairPoll(PairPhase.pending);
    _polls = 0;
    final server = PairedServer(bindingJson: _binding('s-demo-${_servers.length + 1}', 'demo-new', 'operator'));
    return PairPoll(PairPhase.approved, server);
  }

  @override
  Future<Summary> summary(PairedServer server) async {
    await _delay(200);
    final s = _summaries[server.id] ?? (cpu: 8.0, mem: 20.0, disk: 15.0, up: 0, down: 0, alerts: 0, days: 0);
    final now = DateTime.now();
    return Summary(
      name: server.name,
      version: '1.0 (demo)',
      os: 'Linux (demo)',
      uptime: Duration(days: s.days, hours: 5),
      cpu: s.cpu,
      memory: Usage(s.mem * 0.16e9, 16e9),
      disk: Usage(s.disk * 5e9, 500e9),
      load: [s.cpu / 40, s.cpu / 45, s.cpu / 50],
      rx: 1.2e6,
      tx: 0.4e6,
      sitesTotal: s.up + s.down,
      sitesPublished: s.up,
      alertsDanger: s.down,
      alertsWarning: s.alerts - s.down,
      hardware: server.hardware,
      host: HostInfo(
        kernel: '6.8.0-demo',
        arch: 'x86_64',
        cpuName: 'Demo CPU (fictício)',
        cores: 8,
        disks: [
          (mount: '/', device: '/dev/demo1', filesystem: 'ext4', used: s.disk * 5e9, total: 500e9, percent: s.disk),
          (mount: '/data', device: '/dev/demo2', filesystem: 'xfs', used: 120e9, total: 1000e9, percent: 12),
        ],
      ),
      perCpu: [for (var c = 0; c < 8; c++) (s.cpu + (c % 3 - 1) * 9 + (c * 7 % 11)).clamp(1, 100).toDouble()],
      swap: const Usage(0.3e9, 2e9),
      diskRead: 1.8e6,
      diskWrite: 0.9e6,
      processCount: 187,
      processes: const [
        (name: 'xdc-panel', pid: 1189, cpu: 3.2, memory: 102760448),
        (name: 'cloudflared', pid: 1264, cpu: 1.4, memory: 85983232),
        (name: 'postgres', pid: 912, cpu: 1.1, memory: 268435456),
        (name: 'tailscaled', pid: 606, cpu: .8, memory: 41943040),
        (name: 'nginx', pid: 733, cpu: .4, memory: 31457280),
      ],
      history: [
        for (var i = 60; i >= 0; i -= 2)
          (
            at: now.subtract(Duration(minutes: i)),
            cpu: (s.cpu + 8 * math.sin(i / 7) - (i % 5)).clamp(1, 100).toDouble(),
            memory: (s.mem + 3 * math.sin(i / 11)).clamp(1, 100).toDouble(),
            disk: s.disk - i * .02,
          ),
      ],
      sites: [
        for (var i = 1; i <= s.up + s.down; i++)
          (id: 'demo-$i', name: 'site-$i.${server.name}.example', published: i <= s.up, restartable: false,
           deployedAt: null, restartStatus: null),
      ],
    );
  }

  @override
  Future<List<Alert>> alerts(PairedServer server) async {
    await _delay(200);
    return switch (server.id) {
      's-demo-2' => const [Alert(id: 'a1', level: 'warning', title: 'Disco a 86 %', detail: '/ em demo-api-eu')],
      's-demo-4' => const [
          Alert(id: 'a2', level: 'danger', title: 'Site em baixo', detail: 'lab.example não responde'),
          Alert(id: 'a3', level: 'warning', title: 'CPU sob pressão', detail: '91 % há 15 min'),
        ],
      _ => const [],
    };
  }

  @override
  Future<Uri> dashboardLink(PairedServer server) async => Uri.parse('${server.url}/?demo=1');

  final _tunnels = <String, ({DateTime until, int polls})>{};

  @override
  Future<TunnelStatus> tunnelStatus(PairedServer server) async {
    await _delay(200);
    final tunnel = _tunnels[server.id];
    if (tunnel == null || !tunnel.until.isAfter(DateTime.now())) {
      _tunnels.remove(server.id);
      return const TunnelStatus(TunnelPhase.closed);
    }
    if (tunnel.polls < 2) {
      _tunnels[server.id] = (until: tunnel.until, polls: tunnel.polls + 1);
      return const TunnelStatus(TunnelPhase.starting);
    }
    return TunnelStatus(TunnelPhase.open, 'https://${server.id}.example', tunnel.until);
  }

  @override
  Future<TunnelStatus> startTunnel(PairedServer server, int minutes) async {
    await _delay();
    _tunnels[server.id] = (until: DateTime.now().add(Duration(minutes: minutes)), polls: 0);
    return const TunnelStatus(TunnelPhase.starting);
  }

  @override
  Future<void> closeTunnel(PairedServer server) async {
    await _delay();
    _tunnels.remove(server.id);
  }

  @override
  Future<void> unpair(PairedServer server) async {
    _servers.removeWhere((s) => s.id == server.id);
  }

  @override
  Future<String> delegateOfferUri({required String name, required String platform, required String host}) async =>
      'vigil://delegate?v=1&demo=1';

  @override
  Future<DelegateTarget> inspectDelegateUri(String uri) async =>
      const DelegateTarget(name: 'Demo PC', platform: 'windows', host: '192.168.0.10:40000');

  @override
  Future<String> delegateToDesktop(PairedServer server, String delegateUri) async => server.bindingJson;

  @override
  Future<Uint8List> sealHandoff(String delegateUri, List<String> desktopBindings) async => Uint8List(0);

  @override
  Future<List<PairedServer>> openHandoff(String delegateUri, Uint8List data) async => const [];

  /// Demo only: not sealed (the demo never talks to a real computer).
  @override
  Future<Uint8List> sealLinkMessage(String code, String json, {required bool reply}) async =>
      Uint8List.fromList(utf8.encode('${reply ? 'R' : 'Q'}$code\n$json'));

  @override
  Future<String> openLinkMessage(String code, Uint8List data, {required bool reply}) async {
    final text = utf8.decode(data);
    final head = '${reply ? 'R' : 'Q'}$code\n';
    if (!text.startsWith(head)) throw const VigilException('sealed data could not be opened');
    return text.substring(head.length);
  }

  @override
  Future<ClaimInfo> claimDesktop(String code, {required String deviceName, required String platform}) async {
    await _delay();
    return const ClaimInfo(requestId: 'demo-request', sas: '482071', url: 'https://demo-new.example', keelKey: 'DEMO');
  }

  // Demo servers live on `*.example` (public names): never shown as "out of the private network".
  @override
  NetworkKind networkKind(String url) => NetworkKind.public;

  // Demo mode never downloads or installs anything.
  @override
  Future<bool> updatesEnabled() async => false;

  @override
  Future<UpdateInfo?> checkUpdate({required String currentVersion, required String platform}) async => null;

  @override
  Future<String> verifyUpdate(UpdateInfo info, {required String currentVersion, required String platform, required String path}) =>
      throw const VigilException('Atualizações indisponíveis no modo demonstração');
}
