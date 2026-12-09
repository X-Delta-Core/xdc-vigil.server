// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:cf114843ffde7108 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

/// LAN transport for the desktop delegation hand-off. The payload is sealed by the Rust core
/// (ChaCha20-Poly1305, key from the secret in the desktop's QR code), so plain HTTP on the LAN reveals
/// nothing and a forged payload is rejected. See core/src/handoff.rs.
const handoffPath = '/vigil/handoff';

/// Linked phone to computer: sealed sync request (removals), sealed reply (what the computer holds).
const linkPath = '/vigil/link';
const maxHandoffBytes = 64 * 1024;

bool isPrivateIPv4(InternetAddress a) {
  if (a.type != InternetAddressType.IPv4) return false;
  final b = a.rawAddress;
  return b[0] == 10 || (b[0] == 172 && b[1] >= 16 && b[1] <= 31) || (b[0] == 192 && b[1] == 168);
}

/// Tailscale's IPv4 range (100.64.0.0/10, carrier-grade NAT space).
bool isTailscaleIPv4(InternetAddress a) {
  if (a.type != InternetAddressType.IPv4) return false;
  final b = a.rawAddress;
  return b[0] == 100 && (b[1] & 0xc0) == 64;
}

/// A peer allowed to deliver to this computer: LAN, Tailscale or this machine.
bool isPrivatePeer(InternetAddress a) {
  if (a.isLoopback || a.isLinkLocal) return true;
  if (a.type == InternetAddressType.IPv4) return isPrivateIPv4(a) || isTailscaleIPv4(a);
  final b = a.rawAddress;
  return (b[0] & 0xfe) == 0xfc; // Unique local (includes Tailscale fd7a:115c:a1e0::/48).
}

/// First private IPv4 address of this machine, or null when not on a LAN.
Future<InternetAddress?> lanAddress() async {
  final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4, includeLoopback: false);
  for (final i in interfaces) {
    for (final a in i.addresses) {
      if (isPrivateIPv4(a)) return a;
    }
  }
  return null;
}

/// Addresses a phone can reach this computer on: its Tailscale address first (it does not change and works
/// from anywhere on the tailnet), then its LAN addresses. At most four (core/src/handoff.rs MAX_HOSTS).
Future<List<InternetAddress>> linkAddresses() async {
  final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4, includeLoopback: false);
  final tailscale = <InternetAddress>[];
  final lan = <InternetAddress>[];
  for (final i in interfaces) {
    for (final a in i.addresses) {
      if (isTailscaleIPv4(a)) {
        tailscale.add(a);
      } else if (isPrivateIPv4(a)) {
        lan.add(a);
      }
    }
  }
  return [...tailscale, ...lan].take(4).toList();
}

/// Desktop side: a one-shot listener. [onPayload] returns true when the payload was accepted;
/// the listener then closes. It also closes after [maxFailures] bad payloads, after [listenFor]
/// (5 minutes, contract 6.1) or when [close] is called.
class HandoffListener {
  HandoffListener._(this._server, this.onPayload, this.maxFailures);

  static const listenFor = Duration(minutes: 5);

  final HttpServer _server;
  final Future<bool> Function(Uint8List) onPayload;
  final int maxFailures;
  int _failures = 0;

  String get host => '${_server.address.address}:${_server.port}';

  static Future<HandoffListener> start(InternetAddress address, Future<bool> Function(Uint8List) onPayload, {int maxFailures = 5}) async {
    final server = await HttpServer.bind(address, 0);
    final listener = HandoffListener._(server, onPayload, maxFailures);
    server.listen(listener._handle);
    Timer(listenFor, () => server.close(force: true));
    return listener;
  }

  Future<void> _handle(HttpRequest req) async {
    var closeAfter = false;
    try {
      if (req.method != 'POST' || req.uri.path != handoffPath || (req.contentLength > maxHandoffBytes)) {
        req.response.statusCode = HttpStatus.notFound;
        return;
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in req.timeout(const Duration(seconds: 10))) {
        builder.add(chunk);
        if (builder.length > maxHandoffBytes) throw const FormatException('too large');
      }
      final ok = await onPayload(builder.takeBytes());
      req.response.statusCode = ok ? HttpStatus.noContent : HttpStatus.badRequest;
      closeAfter = ok || ++_failures >= maxFailures;
    } catch (_) {
      req.response.statusCode = HttpStatus.badRequest;
      closeAfter = ++_failures >= maxFailures;
    } finally {
      await req.response.close();
      if (closeAfter) await close();
    }
  }

  Future<void> close() => _server.close(force: true);
}

/// Phone side: the first of [hosts] (`host:port`) that accepts a connection within [timeout], or null.
Future<String?> firstReachable(List<String> hosts, {Duration timeout = const Duration(seconds: 3)}) async {
  final attempts = <Future<String?>>[
    for (final h in hosts)
      () async {
        final i = h.lastIndexOf(':');
        if (i <= 0) return null;
        try {
          final s = await Socket.connect(h.substring(0, i).replaceAll('[', '').replaceAll(']', ''), int.parse(h.substring(i + 1)), timeout: timeout);
          s.destroy();
          return h;
        } catch (_) {
          return null;
        }
      }(),
  ];
  final results = await Future.wait(attempts);
  // Keep the computer's own order (Tailscale first) among those that answered.
  return results.whereType<String>().firstOrNull;
}

/// Phone side: posts a sealed sync request to a linked computer and returns its sealed reply.
Future<Uint8List> postLink(String host, Uint8List payload) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final req = await client.postUrl(Uri.parse('http://$host$linkPath'));
    req.headers.contentType = ContentType.binary;
    req.contentLength = payload.length;
    req.add(payload);
    final res = await req.close().timeout(const Duration(seconds: 15));
    final builder = BytesBuilder(copy: false);
    await for (final chunk in res) {
      builder.add(chunk);
      if (builder.length > maxHandoffBytes) throw const HttpException('Resposta demasiado grande');
    }
    if (res.statusCode != HttpStatus.ok) throw HttpException('O computador recusou (${res.statusCode})');
    return builder.takeBytes();
  } finally {
    client.close(force: true);
  }
}

/// Phone side: delivers the sealed payload to the desktop.
Future<void> sendHandoff(String host, Uint8List payload) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final req = await client.postUrl(Uri.parse('http://$host$handoffPath'));
    req.headers.contentType = ContentType.binary;
    req.contentLength = payload.length;
    req.add(payload);
    final res = await req.close().timeout(const Duration(seconds: 15));
    await res.drain<void>();
    if (res.statusCode != HttpStatus.noContent) {
      throw HttpException('O computador recusou a entrega (${res.statusCode})');
    }
  } finally {
    client.close(force: true);
  }
}
