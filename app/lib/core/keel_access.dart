// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:dd6c786430c59b60 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';

import 'models.dart';
import 'vigil_core.dart';

/// Minutes a tunnel opened by "Abrir Keel" stays up (contract: 5 to 120).
const int keelTunnelMinutes = 15;
final _keelHeartbeats = <String, Timer>{};

void _maintainKeelAccess(VigilCore core, PairedServer server) {
  _keelHeartbeats.remove(server.id)?.cancel();
  var pending = false;
  _keelHeartbeats[server.id] = Timer.periodic(const Duration(seconds: 8), (timer) async {
    if (pending) return;
    pending = true;
    var keep = false;
    try {
      keep = (await core.tunnelStatus(server).timeout(const Duration(seconds: 6))).phase == TunnelPhase.open;
    } on Exception {
      // The server expires the browser session when private connectivity stops.
    } finally {
      pending = false;
      if (!keep && identical(_keelHeartbeats[server.id], timer)) {
        _keelHeartbeats.remove(server.id);
        timer.cancel();
      }
    }
  });
}

/// Wait for this server's current start, with one request in flight at a time.
Future<TunnelStatus> waitForKeelTunnel(
  VigilCore core,
  PairedServer server,
  TunnelStatus status, {
  void Function(TunnelStatus)? onTunnel,
  Duration poll = const Duration(seconds: 2),
  Duration timeout = const Duration(seconds: 90),
}) async {
  onTunnel?.call(status);
  final elapsed = Stopwatch()..start();
  while (status.phase == TunnelPhase.starting && elapsed.elapsed < timeout) {
    final left = timeout - elapsed.elapsed;
    await Future<void>.delayed(left < poll ? left : poll);
    final remaining = timeout - elapsed.elapsed;
    if (remaining <= Duration.zero) break;
    try {
      status = await core.tunnelStatus(server).timeout(remaining);
    } on TimeoutException {
      break;
    }
    onTunnel?.call(status);
  }
  if (status.phase == TunnelPhase.closed) {
    throw const VigilException('O servidor não conseguiu abrir o túnel. Tente de novo dentro de momentos.');
  }
  if (status.phase != TunnelPhase.open) {
    throw const VigilException('O túnel não abriu a tempo. Verifique a ligação do servidor e tente de novo.');
  }
  return status;
}

/// One-time link to this server's own Keel dashboard, always through this server's tunnel.
///
/// The dashboard is never opened on the panel address (a private or Tailscale IP). When the tunnel is closed an
/// administrator device opens it (15 min) and waits until Keel reports it open (poll every 2 s, up to 90 s, as
/// the contract says); an operator device cannot open tunnels and gets a clear message instead. [onTunnel]
/// sees every tunnel state on the way, so the page can show "A abrir túnel…".
Future<Uri> keelLinkThroughTunnel(
  VigilCore core,
  PairedServer server, {
  void Function(TunnelStatus)? onTunnel,
  Duration poll = const Duration(seconds: 2),
  Duration timeout = const Duration(seconds: 90),
}) async {
  if (core.isDemo) throw const VigilException('Em modo demonstração o Keel não é aberto.');
  var t = await core.tunnelStatus(server);
  onTunnel?.call(t);
  if (t.phase != TunnelPhase.open) {
    if (!server.isAdmin) {
      throw VigilException('O Keel de ${server.name} só abre pelo túnel, e o túnel está fechado. '
          'Este dispositivo é operador: peça a um administrador para abrir o túnel.');
    }
    if (t.phase == TunnelPhase.closed) t = await core.startTunnel(server, keelTunnelMinutes);
    await waitForKeelTunnel(core, server, t, onTunnel: onTunnel, poll: poll, timeout: timeout);
  }
  try {
    final link = await core.dashboardLink(server);
    _maintainKeelAccess(core, server);
    return link;
  } on VigilException catch (e) {
    // The tunnel closed between the two calls (expired).
    if (e.message.contains('tunnel closed')) {
      onTunnel?.call(const TunnelStatus(TunnelPhase.closed));
      throw const VigilException('O túnel fechou entretanto. Carregue em Abrir Keel outra vez.');
    }
    rethrow;
  }
}
