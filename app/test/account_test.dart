// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:48df5406541a868e - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigil/account/account_api.dart';
import 'package:vigil/account/account_service.dart';
import 'package:vigil/account/auto_delegate.dart';
import 'package:vigil/app_state.dart';
import 'package:vigil/core/demo_core.dart';
import 'package:vigil/screens/desktop_code_screen.dart';
import 'package:vigil/account/loopback.dart';
import 'package:vigil/core/models.dart';
import 'package:vigil/screens/account_screen.dart';
import 'package:vigil/theme.dart';

/// Stand-in for the Rust core + xdc-api. The crypto itself is tested in core/tests/account.rs.
class FakeApi implements AccountApi {
  String state = 'trusted';
  String? lastReturnUrl;
  String? lastServersJson;
  String? lastApprover;
  Object? syncError;
  int leaves = 0;
  String linkState = 'waiting';
  Map<String, dynamic> vault = {'v': 1, 'devices': [], 'servers': []};

  @override
  Future<AccountKeys> newKeys() async => AccountKeys(signPublic: 'S', signSeed: Uint8List(32), boxPublic: 'B', boxSecret: Uint8List(32));
  @override
  Future<({String verifier, String challenge})> pkce() async => (verifier: 'v' * 43, challenge: 'c' * 43);
  @override
  Future<List<String>> providers() async => ['google', 'apple'];
  @override
  Future<String> signInUrl(String provider, String challenge, String returnUrl) async {
    lastReturnUrl = returnUrl;
    return 'https://api.example.test/api/vigil/auth/$provider/start?challenge=$challenge';
  }

  @override
  Future<String> parseCallback(String url) async {
    final code = Uri.parse(url).queryParameters['code'];
    if (code == null) throw Exception('invalid encoding: callback');
    return code;
  }

  @override
  Future<Exchanged> exchange(String code, String verifier, AccountKeys keys, {required String name, required String platform}) async =>
      Exchanged(account: '00000000-0000-4000-8000-000000000001', device: 'ad_000000000000000000000001', state: state, version: 0, epoch: 1);

  @override
  Future<Exchanged> exchangePassword(String email, String password, String? totp, AccountKeys keys, {required String name, required String platform}) async {
    if (password != 'correct horse') throw Exception('invalid_credentials (HTTP 401)');
    if (totp == null) throw Exception('totp_required (HTTP 401)');
    return Exchanged(account: '00000000-0000-4000-8000-000000000001', device: 'ad_000000000000000000000001', state: state, version: 0, epoch: 1);
  }

  @override
  Future<AccountInfo> info(AccountCreds creds) async => AccountInfo(state: state, version: 1, devices: const [
        AccountDevice(id: 'ad_000000000000000000000001', name: 'Este', platform: 'android', state: 'trusted'),
        AccountDevice(id: 'ad_000000000000000000000002', name: 'PC do escritório', platform: 'windows', state: 'trusted'),
      ]);

  @override
  Future<VaultData> sync(AccountCreds creds, VaultData? known, String? approverJson, String ownJson, String serversJson) async {
    if (syncError != null) throw syncError!;
    lastServersJson = serversJson;
    lastApprover = approverJson;
    return VaultData(key: Uint8List(32), vaultJson: jsonEncode(vault), version: (known?.version ?? 0) + 1, epoch: 1);
  }

  @override
  Future<({String link, Uint8List secret})> linkStart(AccountCreds creds) async => (link: 'al_000000000000000000000001', secret: Uint8List(16));
  @override
  Future<LinkProgress> linkProgress(AccountCreds creds, Uint8List secret) async =>
      LinkProgress(state: linkState, sas: linkState == 'waiting' ? null : '123456', approverJson: linkState == 'waiting' ? null : '{"id":"ad_000000000000000000000002","name":"PC"}');
  @override
  Future<List<LinkRequest>> links(AccountCreds creds) async =>
      const [LinkRequest(link: 'al_000000000000000000000009', deviceId: 'ad_000000000000000000000003', name: 'iPad', platform: 'ios', state: 'waiting')];
  @override
  Future<Uint8List> linkAnswer(AccountCreds creds, String link) async => Uint8List(16);
  @override
  Future<({String state, String? sas})> linkCode(AccountCreds creds, String link, Uint8List secret) async => (state: 'revealed', sas: '654321');
  @override
  Future<VaultData> linkApprove(AccountCreds creds, VaultData known, String link, Uint8List secret) async => known;
  @override
  Future<void> linkReject(AccountCreds creds, String link) async {}
  @override
  Future<VaultData> revoke(AccountCreds creds, VaultData known, String device) async => known;
  @override
  Future<void> leave(AccountCreds creds) async {
    leaves++;
    throw const SocketException('offline');
  }

  @override
  Future<void> deleteAccount(AccountCreds creds) async {}
  @override
  Future<({int version, int epoch})> reset(AccountCreds creds) async => (version: 0, epoch: 2);
  @override
  Future<String?> mailboxTarget(String vaultJson, String desktopKey, String ownDevice) async => desktopKey == 'K' ? 'ad_000000000000000000000002' : null;
  @override
  Future<void> mailboxPost(AccountCreds creds, String device, Uint8List data) async {}
  @override
  Future<List<Uint8List>> mailboxFetch(AccountCreds creds) async => [Uint8List.fromList([1, 2, 3])];
}

class _RecordingCore extends DemoCore {
  final delegated = <String>[];
  final sealedFor = <String>[];

  @override
  Future<String> delegateToKey(PairedServer server, {required String desktopKey, required String name, required String platform}) async {
    delegated.add('${server.id}→$desktopKey→$name→$platform');
    return '{}';
  }

  @override
  Future<Uint8List> sealHandoffBox({required String desktopKey, required String boxKey, required List<String> desktopBindings}) async {
    sealedFor.add('$desktopKey/$boxKey');
    return Uint8List.fromList([9]);
  }
}

/// Records mailbox posts instead of calling the API.
class _Posting extends AccountService {
  _Posting(AccountService inner, this.posts)
      : _inner = inner,
        super(api: inner.api, store: inner.store, localServers: inner.localServers, handoffKey: inner.handoffKey, openBrowser: inner.openBrowser, platform: inner.platform);
  final AccountService _inner;
  final List<String> posts;

  @override
  VaultData? get vaultData => _inner.vaultData;
  @override
  AccountPhase get phase => _inner.phase;
  @override
  String? get deviceId => _inner.deviceId;
  @override
  Future<void> sendHandoff(String device, Uint8List sealed) async => posts.add(device);
}

PairedServer _server(String id) => PairedServer(
    bindingJson: jsonEncode({
      'url': 'https://$id.example.test',
      'keel_key': 'KEY-$id',
      'server': {'id': id, 'name': 'srv-$id', 'url': 'https://$id.example.test'},
      'device_id': 'vd_1',
      'role': 'admin',
    }));

/// Plays the browser: follows the sign-in to the loopback return URL with a code.
Future<void> _browser(FakeApi api, Uri _) async {
  final client = HttpClient();
  try {
    final req = await client.getUrl(Uri.parse('${api.lastReturnUrl!}?code=${'ab' * 32}'));
    final res = await req.close();
    expect(res.statusCode, 200);
    expect(await res.transform(utf8.decoder).join(), contains('voltar à app Vigil'));
  } finally {
    client.close(force: true);
  }
}

AccountService _service(FakeApi api, MemoryAccountStore store, List<PairedServer> servers) => AccountService(
      api: api,
      store: store,
      localServers: () => servers,
      handoffKey: () async => 'K',
      openBrowser: (uri) => _browser(api, uri),
      platform: 'android',
    );

/// flutter_test answers every HttpClient request with 400; these tests talk to a real loopback listener.
class _RealHttp extends HttpOverrides {}

void main() {
  setUp(() => HttpOverrides.global = _RealHttp());

  test('first device signs in through the loopback, syncs its servers and sees the others', () async {
    final api = FakeApi()
      ..vault = {
        'v': 1,
        'devices': [
          {'id': 'ad_000000000000000000000002', 'name': 'PC do escritório'},
        ],
        'servers': [
          {'id': 'a', 'name': 'srv-a', 'url': 'https://a.example.test', 'keel_key': 'KEY-a', 'kind': 'vps', 'devices': ['ad_000000000000000000000001']},
          {'id': 'z', 'name': 'srv-z', 'url': 'https://z.example.test', 'keel_key': 'KEY-z', 'kind': 'nas', 'devices': ['ad_000000000000000000000002']},
        ],
      };
    final store = MemoryAccountStore();
    final account = _service(api, store, [_server('a')]);
    await account.load();
    expect(account.phase, AccountPhase.signedOut);
    expect(await account.signIn('google', name: 'Pixel'), isTrue);
    expect(api.lastReturnUrl, matches(r'^http://127\.0\.0\.1:\d+/vigil-account$'));
    expect(account.phase, AccountPhase.trusted);
    expect(account.lastSync, isNotNull);
    expect(jsonDecode(api.lastServersJson!), [
      {'id': 'a', 'name': 'srv-a', 'url': 'https://a.example.test', 'keel_key': 'KEY-a', 'kind': 'unknown', 'admins': ['ad_000000000000000000000001']},
    ]);
    // Only what this device holds goes up: no Keel device id, role or signature.
    expect(api.lastServersJson, isNot(contains('vd_1')));
    final others = account.otherServers;
    expect(others.single.server.id, 'z');
    expect(others.single.heldBy, ['PC do escritório']);
    expect(account.requests.single.name, 'iPad');
    // Keys and vault are in the store; a restart loads them.
    final again = _service(api, store, [_server('a')]);
    await again.load();
    expect(again.phase, AccountPhase.trusted);
    expect(await again.mailboxFor('K'), 'ad_000000000000000000000002');
    expect(await again.mailboxFor('other'), isNull);
  });

  test('a second device waits, shows the code and becomes trusted with the approver', () async {
    final api = FakeApi()..state = 'pending';
    final account = _service(api, MemoryAccountStore(), []);
    await account.load();
    expect(await account.signIn('apple', name: 'iPad'), isTrue);
    expect(account.phase, AccountPhase.pending);
    expect(await account.mailboxFor('K'), isNull);
    await account.startLink();
    expect((await account.pollLink())!.sas, isNull);
    api.linkState = 'revealed';
    expect((await account.pollLink())!.sas, '123456');
    api.linkState = 'approved';
    await account.pollLink();
    expect(account.phase, AccountPhase.trusted);
    expect(api.lastApprover, contains('ad_000000000000000000000002'));
  });

  test('a 401 means this device left the account; local servers are untouched', () async {
    final api = FakeApi();
    final servers = [_server('a')];
    final account = _service(api, MemoryAccountStore(), servers);
    await account.load();
    await account.signIn('google', name: 'Pixel');
    api.syncError = Exception('unauthorized (HTTP 401)');
    await account.syncNow();
    expect(account.phase, AccountPhase.signedOut);
    expect(account.error, contains('já não pertence'));
    expect(servers, hasLength(1));
  });

  test('signing out works offline', () async {
    final api = FakeApi();
    final store = MemoryAccountStore();
    final account = _service(api, store, []);
    await account.load();
    await account.signIn('google', name: 'Pixel');
    await account.signOut();
    expect(api.leaves, 1);
    expect(account.phase, AccountPhase.signedOut);
    expect(store.values, isEmpty);
  });

  test('loopback receiver accepts one callback on its path only', () async {
    final r = await LoopbackReceiver.start();
    final client = HttpClient();
    try {
      final wrong = await (await client.getUrl(Uri.parse(r.returnUrl.replaceAll('/vigil-account', '/other')))).close();
      expect(wrong.statusCode, 404);
      await wrong.drain<void>();
      final ok = await (await client.getUrl(Uri.parse('${r.returnUrl}?code=x'))).close();
      await ok.drain<void>();
      expect(await r.wait(), endsWith('/vigil-account?code=x'));
    } finally {
      client.close(force: true);
      await r.close();
    }
  });

  test('X Delta Core account: wrong password, then the two-step code, then signed in', () async {
    final api = FakeApi();
    final account = _service(api, MemoryAccountStore(), [_server('a')]);
    await account.load();
    expect(await account.signInPassword('ana@example.test', 'nope', name: 'PC'), isFalse);
    expect(account.needsTotp, isFalse);
    expect(await account.signInPassword('ana@example.test', 'correct horse', name: 'PC'), isFalse);
    expect(account.needsTotp, isTrue);
    expect(await account.signInPassword('ana@example.test', 'correct horse', totp: '123456', name: 'PC'), isTrue);
    expect(account.phase, AccountPhase.trusted);
    expect(account.provider, 'xdc');
    // Admin pairings are flagged so a computer knows the phone can hand them over.
    expect(jsonDecode(api.lastServersJson!).single['admins'], ['ad_000000000000000000000001']);
  });

  test('the phone hands admin servers to approved computers, once, and lists operator-only ones', () async {
    final api = FakeApi()
      ..vault = {
        'v': 1,
        'devices': [
          {'id': 'ad_000000000000000000000001', 'name': 'Pixel', 'platform': 'android', 'box_key': 'B1'},
          {'id': 'ad_000000000000000000000002', 'name': 'PC do escritório', 'platform': 'windows', 'box_key': 'B2', 'handoff_key': 'DESK'},
          {'id': 'ad_000000000000000000000003', 'name': 'PC novo', 'platform': 'linux', 'box_key': 'B3'},
        ],
        'servers': [],
      };
    final store = MemoryAccountStore();
    final operator = PairedServer(
        bindingJson: jsonEncode({
          'url': 'https://op.example.test',
          'keel_key': 'KEY-op',
          'server': {'id': 'op', 'name': 'srv-op', 'url': 'https://op.example.test'},
          'device_id': 'vd_2',
          'role': 'operator',
        }));
    final servers = [_server('a'), operator];
    final account = _service(api, store, servers);
    await account.load();
    await account.signIn('google', name: 'Pixel');
    final core = _RecordingCore();
    final posts = <String>[];
    final d = AutoDelegator(core: core, account: _Posting(account, posts), servers: () => servers, store: store);
    await d.run();
    // Only the computer that already wrote its Keel key gets anything; only the admin server is delegated.
    expect(core.delegated, ['a→DESK→PC do escritório→windows']);
    expect(core.sealedFor, ['DESK/B2']);
    expect(posts, ['ad_000000000000000000000002']);
    expect(d.deliveries.map((x) => x.state).toSet(), {DeliveryState.waiting, DeliveryState.operatorOnly});
    // Not again while the computer has not picked it up.
    await d.run();
    expect(core.delegated, hasLength(1));
  });

  testWidgets('sign-in screen offers Google and the X Delta Core account, and says the account grants no access', (tester) async {
    final account = _service(FakeApi(), MemoryAccountStore(), []);
    await tester.pumpWidget(MaterialApp(theme: vigilTheme(), home: AccountScreen(account: account)));
    expect(find.textContaining('Apple'), findsNothing);
    expect(find.text('Iniciar sessão com o Google'), findsOneWidget);
    expect(find.text('Iniciar sessão com a conta X Delta Core'), findsOneWidget);
    expect(find.textContaining('nunca dá acesso a um servidor'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('não pode ser recuperada'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('não pode ser recuperada'), findsOneWidget);
  });

  testWidgets('Adicionar com código: refuses other text, claims a pasted code with a trailing newline and shows the 6 digits', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState(DemoCore());
    await tester.pumpWidget(AppScope(state: state, child: MaterialApp(theme: vigilTheme(), home: const DesktopCodeScreen())));
    await tester.enterText(find.byType(TextField).first, 'https://panel.example.test');
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    expect(find.textContaining('não é um código Vigil'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'vigil://pair?v=1&u=https%3A%2F%2Fpanel.example.test&t=AAECAwQFBgcICQoLDA0ODw&k=x\n');
    await tester.tap(find.text('Continuar'));
    await tester.pump(const Duration(seconds: 1));
    // The 6 digits, one per box (canvas), read out as one code.
    expect(find.bySemanticsLabel('Código 4 8 2 0 7 1'), findsOneWidget);
    for (final d in ['4', '8', '2', '0', '7', '1']) {
      expect(find.text(d), findsOneWidget);
    }
    expect(find.text('Código de verificação'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('approval screen shows the code before approving', (tester) async {
    final api = FakeApi();
    final account = _service(api, MemoryAccountStore(), []);
    await tester.runAsync(() async {
      await account.load();
      await account.signIn('google', name: 'Pixel');
    });
    const request = LinkRequest(link: 'al_000000000000000000000009', deviceId: 'ad_000000000000000000000003', name: 'iPad', platform: 'ios', state: 'waiting');
    await tester.pumpWidget(MaterialApp(theme: vigilTheme(), home: LinkApproveScreen(account: account, request: request)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('654 321'), findsOneWidget);
    expect(find.text('Os códigos são iguais · Aprovar'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
