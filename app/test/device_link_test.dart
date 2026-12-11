// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:feccbe9efc3d3359 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
// Direct phone -> computer link (lib/sync/device_link.dart) end to end over loopback HTTP. The crypto is the
// Rust core's (tested in core/src/handoff.rs); here a fake core stands in so the sync logic is what is tested:
// a server paired on the phone reaches the computer, Keel is asked once per computer and server, an undelivered
// grant is kept and resent, operator pairings are not shared.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vigil/core/demo_core.dart';
import 'package:vigil/core/models.dart';
import 'package:vigil/core/secure_store.dart';
import 'package:vigil/sync/device_link.dart';

class _MemoryStore extends SecureStore {
  final Map<String, String> values = {};
  @override
  Future<String?> readText(String key) async => values[key];
  @override
  Future<void> writeText(String key, String value) async => values[key] = value;
  @override
  Future<void> deleteText(String key) async => values.remove(key);
}

PairedServer _server(String id, {bool admin = true}) => PairedServer(
      bindingJson: jsonEncode({
        'url': 'https://$id.example.test',
        'keel_key': 'K',
        'device_id': 'vd_phone',
        'role': admin ? 'admin' : 'operator',
        'server': {'id': id, 'name': id, 'url': 'https://$id.example.test'},
      }),
    );

/// Seals as "code, newline, entries json" so the computer can only open what was sealed for one of its codes.
class _FakeCore extends DemoCore {
  // Match the real core's distinct hand-off secrets even when calls occur in one clock tick.
  int _nextCode = 0;
  int delegations = 0;
  bool refuseNext409 = false;

  @override
  bool get isDemo => false;

  @override
  Future<String> delegateOfferUri({required String name, required String platform, required String host}) async =>
      'vigil://delegate?v=1&n=$name&h=$host&s=${++_nextCode}';

  @override
  Future<DelegateTarget> inspectDelegateUri(String uri) async {
    final q = Uri.parse(uri.replaceFirst('vigil://delegate?', 'x://d/?')).queryParameters;
    return DelegateTarget(name: q['n']!, platform: 'windows', host: q['h']!, desktopKey: 'DESK');
  }

  @override
  Future<String> delegateToDesktop(PairedServer server, String delegateUri) async {
    delegations++;
    if (refuseNext409) {
      refuseNext409 = false;
      throw Exception('Already registered (HTTP 409)');
    }
    return jsonEncode({'server': server.id});
  }

  @override
  Future<Uint8List> sealHandoff(String delegateUri, List<String> desktopBindings) async =>
      Uint8List.fromList(utf8.encode('$delegateUri\n${jsonEncode(desktopBindings)}'));

  @override
  Future<List<PairedServer>> openHandoff(String delegateUri, Uint8List data) async {
    final text = utf8.decode(data);
    if (!text.startsWith('$delegateUri\n')) throw Exception('seal');
    final entries = jsonDecode(text.substring(delegateUri.length + 1)) as List<dynamic>;
    return [for (final e in entries) _server((jsonDecode(e as String) as Map<String, dynamic>)['server'] as String)];
  }

  final List<String> unpaired = [];

  @override
  Future<void> unpair(PairedServer server) async => unpaired.add(server.id);
}

/// The computer side: its own server list, as AppState keeps it.
class _Computer {
  _Computer(this.core);
  final _FakeCore core;
  final List<PairedServer> servers = [];
  late final LinkReceiver receiver = LinkReceiver(
    core: core,
    store: _MemoryStore(),
    addServers: (added) async {
      final ids = {for (final s in added) s.id};
      servers
        ..removeWhere((s) => ids.contains(s.id))
        ..addAll(added);
    },
    servers: () => servers,
    removeServer: (s) async {
      await core.unpair(s);
      servers.removeWhere((x) => x.id == s.id);
    },
    computerName: 'PC-estudio',
    platform: 'windows',
    bindAddress: InternetAddress.loopbackIPv4,
    addresses: () async => [InternetAddress.loopbackIPv4],
  );

  List<String> get ids => [for (final s in servers) s.id];

  Future<String> start() async {
    await receiver.start();
    addTearDown(receiver.stop);
    return receiver.newCode();
  }
}

void main() {
  test('servers paired on the phone reach the linked computer, once, and keep coming', () async {
    final core = _FakeCore();
    final pc = _Computer(core);
    final code = await pc.start();
    expect(pc.receiver.listening, isTrue);
    expect(code, contains('127.0.0.1:${pc.receiver.port}'));

    final servers = [_server('web-01'), _server('db-01', admin: false)];
    final phone = PhoneLink(core: core, store: _MemoryStore(), servers: () => servers);
    final c = await phone.link(code);

    expect(pc.ids, ['web-01']);
    expect(c.reachable, isTrue);
    expect(c.has, {'web-01|https://web-01.example.test'});
    expect(c.stateOf(servers[0]), ShareState.delivered);
    expect(c.stateOf(servers[1]), ShareState.operatorOnly);
    expect(core.delegations, 1);
    expect(pc.receiver.log.first.count, 1);

    // Nothing new: Keel is not asked again and nothing is sent.
    await phone.sync();
    expect(core.delegations, 1);
    expect(pc.ids, ['web-01']);

    // A server paired later arrives by itself.
    servers.add(_server('api-01'));
    await phone.sync();
    expect(pc.ids, ['web-01', 'api-01']);
    expect(core.delegations, 2);
  });

  test('a server removed on the phone is removed (and revoked) on the computer', () async {
    final core = _FakeCore();
    final pc = _Computer(core);
    // Paired on the computer itself with a Keel code: a phone may never remove it.
    pc.servers.add(_server('own-01'));
    final code = await pc.start();
    final servers = [_server('web-01'), _server('api-01')];
    final phone = PhoneLink(core: core, store: _MemoryStore(), servers: () => servers);
    await phone.link(code);
    expect(pc.ids, ['own-01', 'web-01', 'api-01']);

    final gone = servers.removeAt(0);
    await phone.serverRemoved(gone);
    await phone.sync();
    expect(pc.ids, ['own-01', 'api-01']);
    expect(core.unpaired, ['web-01']);
    expect(phone.computers.single.toRemove, isEmpty);

    // A forged removal of the computer's own server is ignored.
    await phone.serverRemoved(_server('own-01'));
    phone.computers.single.toRemove.add('own-01|https://own-01.example.test');
    await phone.sync();
    expect(pc.ids, ['own-01', 'api-01']);
  });

  test('opening the link page again shows the same code; linked phones are never dropped', () async {
    final core = _FakeCore();
    final pc = _Computer(core);
    final first = await pc.start();
    expect(await pc.receiver.newCode(), first);
    expect(await pc.receiver.newCode(), first);
    // Ten phones, each linking with the code shown at the time: all ten stay linked (more than maxCodes).
    final phones = <PhoneLink>[];
    for (var i = 0; i < 10; i++) {
      final servers = [_server('srv-$i')];
      final phone = PhoneLink(core: core, store: _MemoryStore(), servers: () => servers);
      await phone.link(await pc.receiver.newCode());
      phones.add(phone);
    }
    expect(pc.receiver.linkedPhones, 10);
    // Many more openings of the page never push a linked phone out.
    for (var i = 0; i < 20; i++) {
      await pc.receiver.newCode();
    }
    expect(pc.receiver.linkedPhones, 10);
    await phones.first.sync();
    expect(phones.first.computers.single.lastError, isNull);
    expect(phones.first.computers.single.has, contains('srv-0|https://srv-0.example.test'));
  });

  test('a phone cannot remove servers another phone delivered', () async {
    final core = _FakeCore();
    final pc = _Computer(core);
    final aServers = [_server('web-01')];
    final a = PhoneLink(core: core, store: _MemoryStore(), servers: () => aServers);
    await a.link(await pc.start());
    final bServers = [_server('api-01')];
    final b = PhoneLink(core: core, store: _MemoryStore(), servers: () => bServers);
    await b.link(await pc.receiver.newCode());
    expect(pc.ids, ['web-01', 'api-01']);

    // Phone B asks to remove web-01, which phone A delivered: ignored.
    b.computers.single.toRemove.add('web-01|https://web-01.example.test');
    await b.sync();
    expect(pc.ids, ['web-01', 'api-01']);

    // Phone A removes it: done.
    await a.serverRemoved(aServers.removeAt(0));
    await a.sync();
    expect(pc.ids, ['api-01']);
  });

  test('a server removed on the computer is shown as such and not delivered again', () async {
    final core = _FakeCore();
    final pc = _Computer(core);
    final code = await pc.start();
    final servers = [_server('web-01')];
    final phone = PhoneLink(core: core, store: _MemoryStore(), servers: () => servers);
    final c = await phone.link(code);
    pc.servers.clear();
    await phone.sync();
    expect(c.stateOf(servers[0]), ShareState.removedThere);
    expect(core.delegations, 1);
    // "Tentar" asks Keel again and delivers.
    await phone.retry(c, servers[0]);
    expect(pc.ids, ['web-01']);
    expect(c.stateOf(servers[0]), ShareState.delivered);
  });

  test('an undelivered grant is kept and resent, never requested twice', () async {
    final core = _FakeCore();
    final pc = _Computer(core);
    final code = await pc.start();
    final servers = [_server('web-01')];
    final store = _MemoryStore();
    final phone = PhoneLink(core: core, store: store, servers: () => servers);
    await phone.link(code);
    expect(pc.ids, ['web-01']);

    // The computer forgets its codes: the next delivery is refused, the grant stays pending.
    await pc.receiver.forgetAll();
    servers.add(_server('api-01'));
    await phone.sync();
    final c = phone.computers.single;
    expect(c.stateOf(servers[1]), ShareState.pending);
    expect(c.lastError, isNotNull);
    expect(core.delegations, 2);

    // Persisted: a fresh PhoneLink (app restart) still has the pending grant.
    final again = PhoneLink(core: core, store: store, servers: () => servers);
    await again.load();
    expect(again.computers.single.pending.keys, ['api-01|https://api-01.example.test']);
  });

  test('Keel 409 (computer already registered) is recorded, not retried in a loop', () async {
    final core = _FakeCore()..refuseNext409 = true;
    final pc = _Computer(core);
    final servers = [_server('web-01')];
    final phone = PhoneLink(core: core, store: _MemoryStore(), servers: () => servers);
    final c = await phone.link(await pc.start());
    expect(c.stateOf(servers[0]), ShareState.alreadyKnown);
    await phone.sync();
    expect(core.delegations, 1);
  });

  test('a server the computer already has (Keel code) is not requested from Keel', () async {
    final core = _FakeCore();
    final pc = _Computer(core);
    pc.servers.add(_server('web-01'));
    final servers = [_server('web-01')];
    final phone = PhoneLink(core: core, store: _MemoryStore(), servers: () => servers);
    final c = await phone.link(await pc.start());
    expect(core.delegations, 0);
    expect(c.stateOf(servers[0]), ShareState.delivered);
  });

  test('an unreachable computer is reported, not an error', () async {
    final core = _FakeCore();
    final servers = [_server('web-01')];
    final phone = PhoneLink(core: core, store: _MemoryStore(), servers: () => servers);
    // A port nothing listens on.
    final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = probe.port;
    await probe.close();
    final c = await phone.link('vigil://delegate?v=1&n=PC&h=127.0.0.1:$port&s=1');
    expect(c.reachable, isFalse);
    expect(core.delegations, 0);
    expect(phone.summaryOf(c), contains('ainda não visto'));
  });

  test('several phones: each is listed with its name and address, and one can be removed', () async {
    final core = _FakeCore();
    final pc = _Computer(core);
    final codeA = await pc.start();
    final a = PhoneLink(core: core, store: _MemoryStore(), servers: () => [_server('web-01')], deviceName: 'Pixel da Ana', platform: 'Android');
    await a.link(codeA);
    expect(pc.receiver.isUsed(codeA), isTrue);

    // The second phone needs its own code (the first one now belongs to the first phone).
    final codeB = await pc.receiver.newCode();
    expect(codeB, isNot(codeA));
    final b = PhoneLink(core: core, store: _MemoryStore(), servers: () => [_server('db-01')], deviceName: 'iPhone do Rui', platform: 'iPhone');
    await b.link(codeB);

    final phones = pc.receiver.phones;
    expect(pc.receiver.linkedPhones, 2);
    expect(phones.map((p) => p.name), unorderedEquals(['Pixel da Ana', 'iPhone do Rui']));
    final pixel = phones.firstWhere((p) => p.name == 'Pixel da Ana');
    expect(pixel.platform, 'Android');
    expect(pixel.address, '127.0.0.1');
    expect(pixel.servers, 1);
    expect(pixel.lastSeen, isNotNull);
    // The id is not the code (the code holds the secret).
    expect(codeA, isNot(contains(pixel.id)));

    await pc.receiver.forgetPhone(pixel.id);
    expect(pc.receiver.phones.map((p) => p.name), ['iPhone do Rui']);
    // Servers it already delivered stay; the removed phone can no longer sync, the other still can.
    expect(pc.ids, containsAll(['web-01', 'db-01']));
    await a.sync();
    expect(pc.receiver.phones.map((p) => p.name), ['iPhone do Rui'], reason: 'the removed phone is not accepted again');
    await b.sync();
    expect(pc.receiver.phones.single.name, 'iPhone do Rui');
  });
}
