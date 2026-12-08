// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:68619658a4c7711f - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:convert';
import 'dart:typed_data';

/// The optional Vigil account (docs/account.md). Every protocol and crypto step runs in the Rust core
/// (core/src/account.rs, vault.rs, link.rs); this interface only moves values across, so the service and
/// its screens can be tested with a fake.
///
/// The account never grants access to a server: nothing here touches Keel keys or Keel device ids.
abstract class AccountApi {
  Future<AccountKeys> newKeys();
  Future<({String verifier, String challenge})> pkce();
  Future<List<String>> providers();
  Future<String> signInUrl(String provider, String challenge, String returnUrl);
  Future<String> parseCallback(String url);
  Future<Exchanged> exchange(String code, String verifier, AccountKeys keys, {required String name, required String platform});
  /// The X Delta Core account: e-mail, password and, with two-step verification, the 6-digit code.
  Future<Exchanged> exchangePassword(String email, String password, String? totp, AccountKeys keys, {required String name, required String platform});
  Future<AccountInfo> info(AccountCreds creds);
  Future<VaultData> sync(AccountCreds creds, VaultData? known, String? approverJson, String ownJson, String serversJson);
  Future<({String link, Uint8List secret})> linkStart(AccountCreds creds);
  Future<LinkProgress> linkProgress(AccountCreds creds, Uint8List secret);
  Future<List<LinkRequest>> links(AccountCreds creds);
  Future<Uint8List> linkAnswer(AccountCreds creds, String link);
  Future<({String state, String? sas})> linkCode(AccountCreds creds, String link, Uint8List secret);
  Future<VaultData> linkApprove(AccountCreds creds, VaultData known, String link, Uint8List secret);
  Future<void> linkReject(AccountCreds creds, String link);
  Future<VaultData> revoke(AccountCreds creds, VaultData known, String device);
  Future<void> leave(AccountCreds creds);
  Future<void> deleteAccount(AccountCreds creds);
  Future<({int version, int epoch})> reset(AccountCreds creds);
  Future<String?> mailboxTarget(String vaultJson, String desktopKey, String ownDevice);
  Future<void> mailboxPost(AccountCreds creds, String device, Uint8List data);
  Future<List<Uint8List>> mailboxFetch(AccountCreds creds);
}

/// Account key (Ed25519) and box key (X25519) of this device. The secrets live in the keystore.
class AccountKeys {
  const AccountKeys({required this.signPublic, required this.signSeed, required this.boxPublic, required this.boxSecret});
  final String signPublic;
  final Uint8List signSeed;
  final String boxPublic;
  final Uint8List boxSecret;

  String toStorage() => jsonEncode({'sign_public': signPublic, 'sign_seed': base64Encode(signSeed), 'box_public': boxPublic, 'box_secret': base64Encode(boxSecret)});

  static AccountKeys fromStorage(String text) {
    final m = jsonDecode(text) as Map<String, dynamic>;
    return AccountKeys(
      signPublic: m['sign_public'] as String,
      signSeed: base64Decode(m['sign_seed'] as String),
      boxPublic: m['box_public'] as String,
      boxSecret: base64Decode(m['box_secret'] as String),
    );
  }
}

/// This device inside the account, for one call.
class AccountCreds {
  const AccountCreds({required this.account, required this.device, required this.keys});
  final String account;
  final String device;
  final AccountKeys keys;
}

class Exchanged {
  const Exchanged({required this.account, required this.device, required this.state, required this.version, required this.epoch});
  final String account;
  final String device;
  final String state;
  final int version;
  final int epoch;
}

/// The decrypted vault on a trusted device: its key (keystore), the JSON and the highest version accepted.
class VaultData {
  const VaultData({required this.key, required this.vaultJson, required this.version, required this.epoch});
  final Uint8List key;
  final String vaultJson;
  final int version;
  final int epoch;

  Map<String, dynamic> get vault => jsonDecode(vaultJson) as Map<String, dynamic>;

  List<VaultServer> get servers => [
        for (final s in (vault['servers'] is List ? vault['servers'] as List<dynamic> : const <dynamic>[]))
          if (s is Map<String, dynamic>) VaultServer.fromJson(s),
      ];

  /// Trusted devices as the devices recorded them inside the authenticated vault.
  List<VaultDevice> get devices => [
        for (final d in (vault['devices'] is List ? vault['devices'] as List<dynamic> : const <dynamic>[]))
          if (d is Map<String, dynamic>) VaultDevice.fromJson(d),
      ];

  Map<String, String> get deviceNames => {
        for (final d in (vault['devices'] is List ? vault['devices'] as List<dynamic> : const <dynamic>[]))
          if (d is Map<String, dynamic> && d['id'] is String) d['id'] as String: (d['name'] as String?) ?? '',
      };

  String toStorage() => jsonEncode({'key': base64Encode(key), 'vault': vaultJson, 'version': version, 'epoch': epoch});

  static VaultData fromStorage(String text) {
    final m = jsonDecode(text) as Map<String, dynamic>;
    return VaultData(key: base64Decode(m['key'] as String), vaultJson: m['vault'] as String, version: m['version'] as int, epoch: m['epoch'] as int);
  }
}

class VaultDevice {
  const VaultDevice({required this.id, required this.name, required this.platform, required this.boxKey, this.handoffKey});
  final String id;
  final String name;
  final String platform;
  final String boxKey;
  /// The device's Keel device public key (for delegation on Keel). Null until that device has synced once.
  final String? handoffKey;

  bool get isComputer => platform == 'windows' || platform == 'macos' || platform == 'linux';

  static VaultDevice fromJson(Map<String, dynamic> m) => VaultDevice(
        id: m['id'] as String? ?? '',
        name: m['name'] as String? ?? '',
        platform: m['platform'] as String? ?? '',
        boxKey: m['box_key'] as String? ?? '',
        handoffKey: m['handoff_key'] as String?,
      );
}

/// A server known to the account (no credentials: what the user sees and Keel's public key).
class VaultServer {
  const VaultServer({required this.id, required this.name, required this.url, required this.keelKey, required this.kind, this.devices = const [], this.admins = const []});
  final String id;
  final String name;
  final String url;
  final String keelKey;
  final String kind;
  final List<String> devices;
  /// Devices whose own pairing is Administrator: only those can delegate this server to a computer.
  final List<String> admins;

  static VaultServer fromJson(Map<String, dynamic> m) => VaultServer(
        admins: [for (final d in (m['admins'] is List ? m['admins'] as List<dynamic> : const <dynamic>[])) if (d is String) d],
        id: m['id'] as String? ?? '',
        name: m['name'] as String? ?? '',
        url: m['url'] as String? ?? '',
        keelKey: m['keel_key'] as String? ?? '',
        kind: m['kind'] as String? ?? 'unknown',
        devices: [for (final d in (m['devices'] is List ? m['devices'] as List<dynamic> : const <dynamic>[])) if (d is String) d],
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'url': url, 'keel_key': keelKey, 'kind': kind, 'devices': devices};
}

class AccountDevice {
  const AccountDevice({required this.id, required this.name, required this.platform, required this.state, this.lastSeen});
  final String id;
  final String name;
  final String platform;
  final String state;
  final DateTime? lastSeen;

  bool get trusted => state == 'trusted';
}

class AccountInfo {
  const AccountInfo({required this.state, required this.devices, required this.version});
  final String state;
  final List<AccountDevice> devices;
  final int version;

  static AccountInfo parse(String json) {
    final m = jsonDecode(json) as Map<String, dynamic>;
    final me = m['device'] as Map<String, dynamic>;
    return AccountInfo(
      state: me['state'] as String,
      version: ((m['vault'] as Map<String, dynamic>?)?['version'] as num?)?.toInt() ?? 0,
      devices: [
        for (final d in m['devices'] as List<dynamic>)
          if (d is Map<String, dynamic>)
            AccountDevice(
              id: d['id'] as String,
              name: d['name'] as String? ?? '',
              platform: d['platform'] as String? ?? '',
              state: d['state'] as String? ?? 'pending',
              lastSeen: d['last_seen'] is num ? DateTime.fromMillisecondsSinceEpoch((d['last_seen'] as num).toInt() * 1000) : null,
            ),
      ],
    );
  }
}

/// A device asking to join, as a trusted device sees it.
class LinkRequest {
  const LinkRequest({required this.link, required this.deviceId, required this.name, required this.platform, required this.state});
  final String link;
  final String deviceId;
  final String name;
  final String platform;
  final String state;

  static List<LinkRequest> parseList(String json) => [
        for (final l in jsonDecode(json) as List<dynamic>)
          if (l is Map<String, dynamic>)
            LinkRequest(
              link: l['link'] as String,
              deviceId: (l['device'] as Map<String, dynamic>)['id'] as String,
              name: (l['device'] as Map<String, dynamic>)['name'] as String? ?? '',
              platform: (l['device'] as Map<String, dynamic>)['platform'] as String? ?? '',
              state: l['state'] as String? ?? 'waiting',
            ),
      ];
}

/// The new device's view of its own request.
class LinkProgress {
  const LinkProgress({required this.state, this.sas, this.approverJson});
  final String state;
  final String? sas;
  final String? approverJson;

  String? get approverName => approverJson == null ? null : (jsonDecode(approverJson!) as Map<String, dynamic>)['name'] as String?;
}

/// Error codes xdc-api returns, as the Rust core reports them ("device_pending (HTTP 403)").
bool isAccountError(Object e, String code) => e.toString().contains(code);
bool isHttpStatus(Object e, int status) => e.toString().contains('(HTTP $status)');
