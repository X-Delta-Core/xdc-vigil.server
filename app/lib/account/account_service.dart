// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:c1b22c689c669b72 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/models.dart';
import '../core/secure_store.dart';
import 'account_api.dart';
import 'loopback.dart';

/// Where the account keeps its keys, identity and vault: the platform keystore in the app, memory in tests.
abstract class AccountStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureAccountStore implements AccountStore {
  SecureAccountStore(this._store);
  final SecureStore _store;
  @override
  Future<String?> read(String key) => _store.readText(key);
  @override
  Future<void> write(String key, String value) => _store.writeText(key, value);
  @override
  Future<void> delete(String key) => _store.deleteText(key);
}

class MemoryAccountStore implements AccountStore {
  final Map<String, String> values = {};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

enum AccountPhase { signedOut, pending, trusted }

/// A server the account knows from another device, not paired on this one. It carries no access.
class OtherServer {
  const OtherServer({required this.server, required this.heldBy, this.byAdmin = false});
  final VaultServer server;
  final List<String> heldBy;

  /// Another device is Administrator there, so it can hand the server to this computer.
  final bool byAdmin;
}

/// The optional Vigil account (docs/account.md). The app works fully without it; nothing here can add a
/// server or reach one. It only syncs the encrypted list and carries desktop hand-offs.
class AccountService extends ChangeNotifier {
  AccountService({
    required this.api,
    required this.store,
    required this.localServers,
    required this.handoffKey,
    required this.openBrowser,
    required this.platform,
    Future<LoopbackReceiver> Function()? receiver,
  }) : _receiver = receiver ?? LoopbackReceiver.start;

  final AccountApi api;
  final AccountStore store;
  final List<PairedServer> Function() localServers;
  /// This device's Keel device public key (the `k` of its hand-off QR code).
  final Future<String> Function() handoffKey;
  final Future<void> Function(Uri) openBrowser;
  final String platform;
  final Future<LoopbackReceiver> Function() _receiver;

  static const _identityKey = 'xdc.vigil.account.identity.v1';
  static const _keysKey = 'xdc.vigil.account.keys.v1';
  static const _vaultKey = 'xdc.vigil.account.vault.v1';

  Map<String, dynamic>? _identity;
  AccountKeys? _keys;
  VaultData? _vault;
  Uint8List? _linkSecret;
  final Map<String, Uint8List> _answers = {};
  Timer? _debounce;

  bool busy = false;
  String? error;
  DateTime? lastSync;
  List<AccountDevice> devices = const [];
  List<LinkRequest> requests = const [];

  AccountPhase get phase => _identity == null || _keys == null
      ? AccountPhase.signedOut
      : _identity!['state'] == 'trusted'
          ? AccountPhase.trusted
          : AccountPhase.pending;

  String? get deviceId => _identity?['device'] as String?;
  String? get provider => _identity?['provider'] as String?;
  String get deviceName => (_identity?['name'] as String?) ?? '';

  AccountCreds get _creds => AccountCreds(account: _identity!['account'] as String, device: deviceId!, keys: _keys!);

  Future<void> load() async {
    final id = await store.read(_identityKey);
    final keys = await store.read(_keysKey);
    final vault = await store.read(_vaultKey);
    try {
      _identity = id == null ? null : jsonDecode(id) as Map<String, dynamic>;
      _keys = keys == null ? null : AccountKeys.fromStorage(keys);
      _vault = vault == null ? null : VaultData.fromStorage(vault);
    } catch (_) {
      _identity = null;
    }
    notifyListeners();
  }

  Future<void> _saveIdentity() => store.write(_identityKey, jsonEncode(_identity));

  Future<void> _saveVault(VaultData v) async {
    _vault = v;
    await store.write(_vaultKey, v.toStorage());
  }

  Future<T?> _run<T>(Future<T> Function() body) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      return await body();
    } catch (e) {
      if (phase != AccountPhase.signedOut && isHttpStatus(e, 401)) {
        // The account no longer knows this device (revoked elsewhere, or the account was reset or deleted).
        await _forget();
        error = 'Este dispositivo já não pertence à conta. Os servidores emparelhados aqui continuam a funcionar.';
      } else if (isAccountError(e, 'totp_required')) {
        error = _totpMessage;
      } else {
        error = friendlyAccountError(e);
      }
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  // ---- Sign-in ------------------------------------------------------------------------------------

  /// System browser sign-in with PKCE and a loopback redirect. Returns true when signed in.
  Future<bool> signIn(String provider, {required String name}) async {
    final ok = await _run(() async {
      final keys = await api.newKeys();
      final pkce = await api.pkce();
      final receiver = await _receiver();
      try {
        final url = await api.signInUrl(provider, pkce.challenge, receiver.returnUrl);
        await openBrowser(Uri.parse(url));
        final back = await receiver.wait();
        final code = await api.parseCallback(back);
        final ex = await api.exchange(code, pkce.verifier, keys, name: name, platform: platform);
        await _signedIn(ex, keys, provider, name);
      } finally {
        await receiver.close();
      }
      return true;
    });
    if (ok == true && phase == AccountPhase.trusted) await syncNow();
    return ok == true;
  }

  /// Signs in with the X Delta Core account (e-mail and password, as on the site). [totp] is the 6-digit
  /// code when the account has two-step verification. Returns true when signed in.
  Future<bool> signInPassword(String email, String password, {String? totp, required String name}) async {
    final ok = await _run(() async {
      final keys = await api.newKeys();
      final ex = await api.exchangePassword(email, password, totp, keys, name: name, platform: platform);
      await _signedIn(ex, keys, 'xdc', name);
      return true;
    });
    if (ok == true && phase == AccountPhase.trusted) await syncNow();
    return ok == true;
  }

  Future<void> _signedIn(Exchanged ex, AccountKeys keys, String provider, String name) async {
    await store.write(_keysKey, keys.toStorage());
    _keys = keys;
    _identity = {'account': ex.account, 'device': ex.device, 'state': ex.state, 'provider': provider, 'name': name};
    await _saveIdentity();
    await store.delete(_vaultKey);
    _vault = null;
  }

  /// True after the last attempt failed because two-step verification needs the 6-digit code.
  bool get needsTotp => error == _totpMessage;
  static const _totpMessage = 'Introduza o código de 6 dígitos da verificação em dois passos.';

  // ---- Sync ---------------------------------------------------------------------------------------

  Future<String> _ownJson() async => jsonEncode({
        'id': deviceId,
        'name': deviceName,
        'platform': platform,
        'sign_key': _keys!.signPublic,
        'box_key': _keys!.boxPublic,
        'handoff_key': await handoffKey(),
      });

  String _serversJson() => jsonEncode([
        for (final s in localServers())
          {
            'id': s.id,
            'name': s.name,
            'url': s.url,
            'keel_key': s.keelKey,
            'kind': s.kind.wire,
            // Only whether this device is Administrator there (it can delegate); never the role's credentials.
            if (s.isAdmin) 'admins': [deviceId],
          },
      ]);

  /// Pushes this device's servers and reads the others'. Then refreshes the device list and requests.
  Future<void> syncNow() async {
    if (phase != AccountPhase.trusted) return refresh();
    await _run(() async {
      final v = await api.sync(_creds, _vault, _identity!['approver'] as String?, await _ownJson(), _serversJson());
      await _saveVault(v);
      lastSync = DateTime.now();
      await _loadLists();
      return true;
    }).then((ok) async {
      if (ok == true && afterSync != null) await afterSync!();
    });
  }

  /// Runs after every successful sync (the phone delegates new servers to the account's computers).
  Future<void> Function()? afterSync;

  /// The decrypted vault on this trusted device (null otherwise).
  VaultData? get vaultData => phase == AccountPhase.trusted ? _vault : null;

  /// Debounced sync after the local server list changed.
  void syncSoon() {
    if (phase != AccountPhase.trusted) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 1), syncNow);
  }

  Future<void> _loadLists() async {
    final info = await api.info(_creds);
    devices = info.devices;
    requests = phase == AccountPhase.trusted ? await api.links(_creds) : const [];
  }

  Future<void> refresh() async {
    if (phase == AccountPhase.signedOut) return;
    await _run(_loadLists);
  }

  /// Servers the account knows from other devices and this device has not paired itself.
  List<OtherServer> get otherServers {
    final v = _vault;
    if (v == null || phase != AccountPhase.trusted) return const [];
    final local = {for (final s in localServers()) '${s.id}|${s.url}'};
    final names = v.deviceNames;
    return [
      for (final s in v.servers)
        if (!local.contains('${s.id}|${s.url}'))
          OtherServer(
            server: s,
            heldBy: [for (final d in s.devices) if (d != deviceId) names[d] ?? 'outro dispositivo'],
            byAdmin: s.admins.any((d) => d != deviceId),
          ),
    ];
  }

  // ---- Adding this device (pending) ----------------------------------------------------------------

  Future<void> startLink() async {
    await _run(() async {
      final s = await api.linkStart(_creds);
      _linkSecret = s.secret;
    });
  }

  bool get linkStarted => _linkSecret != null;

  /// Polls the request. When approved, this device becomes trusted and reads the vault.
  Future<LinkProgress?> pollLink() async {
    final secret = _linkSecret;
    if (secret == null || phase != AccountPhase.pending) return null;
    final p = await _run(() => api.linkProgress(_creds, secret));
    if (p == null) return null;
    if (p.approverJson != null) _identity!['approver'] = p.approverJson;
    if (p.state == 'approved') {
      _identity!['state'] = 'trusted';
      _linkSecret = null;
      await _saveIdentity();
      await syncNow();
    } else if (p.state == 'rejected' || p.state == 'expired') {
      _linkSecret = null;
    }
    notifyListeners();
    return p;
  }

  // ---- Approving another device (trusted) ---------------------------------------------------------

  Future<bool> answer(String link) async {
    final secret = await _run(() => api.linkAnswer(_creds, link));
    if (secret == null) return false;
    _answers[link] = secret;
    return true;
  }

  /// The 6-digit code for a request this device answered, once the other device revealed.
  Future<String?> codeFor(String link) async {
    final secret = _answers[link];
    if (secret == null) return null;
    try {
      return (await api.linkCode(_creds, link, secret)).sas;
    } catch (e) {
      error = friendlyAccountError(e);
      notifyListeners();
      return null;
    }
  }

  Future<bool> approve(String link) async {
    final secret = _answers[link];
    final vault = _vault;
    if (secret == null || vault == null) return false;
    final ok = await _run(() async {
      await _saveVault(await api.linkApprove(_creds, vault, link, secret));
      _answers.remove(link);
      await _loadLists();
      return true;
    });
    // The new device writes its own entry once it reads the vault; sync again shortly to see it (a phone then
    // hands its servers to a new computer).
    if (ok == true) _debounce = Timer(const Duration(seconds: 20), syncNow);
    return ok == true;
  }

  Future<void> reject(String link) async {
    await _run(() async {
      await api.linkReject(_creds, link);
      _answers.remove(link);
      await _loadLists();
    });
  }

  // ---- Devices and the account --------------------------------------------------------------------

  /// Removes another device and rotates the vault key so it cannot read anything written afterwards.
  Future<bool> revoke(String device) async {
    final vault = _vault;
    if (vault == null) return false;
    final ok = await _run(() async {
      await _saveVault(await api.revoke(_creds, vault, device));
      await _loadLists();
      return true;
    });
    return ok == true;
  }

  /// Recovery when no other device is left: a new, empty vault. The old synced list is gone for good.
  Future<bool> resetVault() async {
    final ok = await _run(() async {
      await api.reset(_creds);
      _identity!['state'] = 'trusted';
      _identity!.remove('approver');
      _linkSecret = null;
      await _saveIdentity();
      await store.delete(_vaultKey);
      _vault = null;
      return true;
    });
    if (ok == true) await syncNow();
    return ok == true;
  }

  /// This device leaves the account. Local servers stay paired.
  Future<void> signOut() async {
    if (phase == AccountPhase.signedOut) return;
    await _run(() async {
      try {
        await api.leave(_creds);
      } catch (_) {
        // Signing out must always work locally, even offline.
      }
      await _forget();
    });
  }

  Future<bool> deleteAccount() async {
    final ok = await _run(() async {
      await api.deleteAccount(_creds);
      await _forget();
      return true;
    });
    return ok == true;
  }

  Future<void> _forget() async {
    await store.delete(_identityKey);
    await store.delete(_keysKey);
    await store.delete(_vaultKey);
    _identity = null;
    _keys = null;
    _vault = null;
    _linkSecret = null;
    _answers.clear();
    devices = const [];
    requests = const [];
    lastSync = null;
  }

  // ---- Hand-off mailbox ---------------------------------------------------------------------------

  /// Phone: the desktop's account device for a hand-off QR key, when both are in this account.
  Future<String?> mailboxFor(String desktopKey) async {
    final v = _vault;
    if (phase != AccountPhase.trusted || v == null || desktopKey.isEmpty) return null;
    try {
      return await api.mailboxTarget(v.vaultJson, desktopKey, deviceId!);
    } catch (_) {
      return null;
    }
  }

  Future<void> sendHandoff(String device, Uint8List sealed) => api.mailboxPost(_creds, device, sealed);

  /// Desktop: waiting hand-offs (fetched and deleted on the server).
  Future<List<Uint8List>> fetchHandoffs() async => phase == AccountPhase.trusted ? api.mailboxFetch(_creds) : const [];

  /// This device's box secret, for opening hand-offs sealed to it (handoff::open_from_box). Null when signed out.
  Uint8List? get boxSecret => _keys?.boxSecret;

  /// Who gets the mailbox messages. Fetching deletes them on the server, so one poller hands each message to
  /// every handler until one accepts it: the open "receive from a phone" screen (QR seal), then the
  /// automatic receiver (box seal).
  final List<Future<bool> Function(Uint8List)> _mailHandlers = [];
  Future<bool> Function(Uint8List)? boxReceiver;
  bool _polling = false;

  void addMailHandler(Future<bool> Function(Uint8List) h) => _mailHandlers.add(h);
  void removeMailHandler(Future<bool> Function(Uint8List) h) => _mailHandlers.remove(h);

  /// Fetches waiting messages and dispatches them. Anything nobody can open is dropped.
  Future<int> pollMailbox() async {
    if (_polling || phase != AccountPhase.trusted) return 0;
    _polling = true;
    var accepted = 0;
    try {
      for (final data in await fetchHandoffs()) {
        for (final h in [..._mailHandlers, if (boxReceiver != null) boxReceiver!]) {
          if (await h(data)) {
            accepted++;
            break;
          }
        }
      }
    } catch (e) {
      if (isHttpStatus(e, 401)) await _run(() => Future<void>.error(e));
    } finally {
      _polling = false;
    }
    return accepted;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

/// Short Portuguese message for an account error. Never includes keys or tokens (the core never puts them in errors).
String friendlyAccountError(Object e) {
  final text = e.toString();
  if (text.contains('network error') || text.contains('TimeoutException') || text.contains('SocketException')) {
    return 'Sem ligação ao servidor da conta. Tente outra vez.';
  }
  if (text.contains('device_pending')) return 'Este dispositivo ainda aguarda aprovação noutro dispositivo.';
  if (text.contains('sign-in refused') || text.contains('callback')) return 'O início de sessão foi cancelado ou recusado.';
  if (text.contains('rate_limit') || text.contains('(HTTP 429)')) return 'Demasiados pedidos. Aguarde um minuto.';
  if (text.contains('vault rollback')) return 'O servidor devolveu uma versão antiga da lista. Nada foi alterado.';
  if (text.contains('verification code mismatch')) return 'Os códigos não conferem. Recuse o pedido.';
  if (text.contains('server identity could not be verified')) return 'A chave da conta não foi assinada por um dispositivo conhecido.';
  final first = text.split('\n').first;
  return 'A conta não respondeu como esperado: ${first.length > 120 ? first.substring(0, 120) : first}';
}
