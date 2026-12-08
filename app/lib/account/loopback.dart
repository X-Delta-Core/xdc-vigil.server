// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:8f53372866022525 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';
import 'dart:io';

/// One-shot loopback redirect receiver for the system-browser sign-in (RFC 8252 section 7.3).
///
/// Listens on 127.0.0.1 on a random port, accepts exactly one `GET /vigil-account?...`, answers with a
/// short page and closes. The code it receives is useless without the PKCE verifier kept in this app.
class LoopbackReceiver {
  LoopbackReceiver._(this._server) {
    _server.listen(_handle, onError: (Object _) {});
  }

  static const path = '/vigil-account';

  final HttpServer _server;
  final Completer<String> _result = Completer<String>();

  static Future<LoopbackReceiver> start() async => LoopbackReceiver._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  String get returnUrl => 'http://127.0.0.1:${_server.port}$path';

  /// The full URL the browser came back to (with `code` or `error`).
  Future<String> wait({Duration timeout = const Duration(minutes: 5)}) => _result.future.timeout(timeout).whenComplete(close);

  Future<void> _handle(HttpRequest req) async {
    final ok = req.method == 'GET' && req.uri.path == path && !_result.isCompleted;
    req.response
      ..statusCode = ok ? HttpStatus.ok : HttpStatus.notFound
      ..headers.contentType = ContentType.html
      ..headers.set('Cache-Control', 'no-store')
      ..headers.set('Content-Security-Policy', "default-src 'none'; style-src 'unsafe-inline'")
      ..headers.set('Referrer-Policy', 'no-referrer')
      ..write(ok ? _page : '');
    await req.response.close();
    if (ok) _result.complete('http://127.0.0.1:${_server.port}${req.uri}');
  }

  Future<void> close() => _server.close(force: true);

  static const _page = '<!doctype html><html lang="pt-PT"><head><meta charset="utf-8">'
      '<meta name="viewport" content="width=device-width,initial-scale=1"><title>XDC Vigil</title>'
      '<style>body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;background:#07090A;'
      'color:#ECEFEC;font:16px/1.5 system-ui,sans-serif;text-align:center;padding:24px}b{color:#DFBD72}</style></head>'
      '<body><div><p><b>XDC Vigil</b></p><p>Pode fechar esta página e voltar à app Vigil.</p></div></body></html>';
}
