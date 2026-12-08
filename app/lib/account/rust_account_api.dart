// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:858a093644ba836f - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kDebugMode;

import '../src/rust/api/account.dart' as rs;
import 'account_api.dart';

/// Production account server. Debug builds may point elsewhere with --dart-define=VIGIL_ACCOUNT_URL=...
const String defaultAccountUrl = 'https://api.xdeltacore.com';
const String _overrideUrl = String.fromEnvironment('VIGIL_ACCOUNT_URL');

/// [AccountApi] backed by the Rust core. Call [create] after `RustLib.init()`.
class RustAccountApi implements AccountApi {
  RustAccountApi._();

  static Future<RustAccountApi> create() async {
    final base = kDebugMode && _overrideUrl.isNotEmpty ? _overrideUrl : defaultAccountUrl;
    // Plain http only to this machine, and only in debug builds.
    await rs.accountInit(base: base, allowLoopbackHttp: kDebugMode);
    return RustAccountApi._();
  }

  static rs.AccountCreds _c(AccountCreds c) =>
      rs.AccountCreds(account: c.account, device: c.device, signSeed: c.keys.signSeed, boxSecret: c.keys.boxSecret);

  static rs.VaultSnapshot _snap(VaultData v) =>
      rs.VaultSnapshot(key: v.key, vaultJson: v.vaultJson, version: BigInt.from(v.version), epoch: v.epoch);

  static VaultData _vault(rs.VaultSnapshot s) => VaultData(key: s.key, vaultJson: s.vaultJson, version: s.version.toInt(), epoch: s.epoch);

  @override
  Future<AccountKeys> newKeys() async {
    final k = await rs.accountNewKeys();
    return AccountKeys(signPublic: k.signPublic, signSeed: k.signSeed, boxPublic: k.boxPublic, boxSecret: k.boxSecret);
  }

  @override
  Future<({String verifier, String challenge})> pkce() async {
    final p = await rs.accountPkce();
    return (verifier: p.verifier, challenge: p.challenge);
  }

  @override
  Future<List<String>> providers() => rs.accountProviders();

  @override
  Future<String> signInUrl(String provider, String challenge, String returnUrl) =>
      rs.accountSignInUrl(provider: provider, challenge: challenge, returnUrl: returnUrl);

  @override
  Future<String> parseCallback(String url) => rs.accountParseCallback(url: url);

  @override
  Future<Exchanged> exchange(String code, String verifier, AccountKeys keys, {required String name, required String platform}) async {
    final o = await rs.accountExchange(code: code, verifier: verifier, signSeed: keys.signSeed, boxSecret: keys.boxSecret, name: name, platform: platform);
    return Exchanged(account: o.account, device: o.device, state: o.state, version: o.version.toInt(), epoch: o.epoch);
  }

  @override
  Future<Exchanged> exchangePassword(String email, String password, String? totp, AccountKeys keys, {required String name, required String platform}) async {
    final o = await rs.accountExchangePassword(
        email: email, password: password, totp: totp, signSeed: keys.signSeed, boxSecret: keys.boxSecret, name: name, platform: platform);
    return Exchanged(account: o.account, device: o.device, state: o.state, version: o.version.toInt(), epoch: o.epoch);
  }

  @override
  Future<AccountInfo> info(AccountCreds creds) async => AccountInfo.parse(await rs.accountInfoJson(creds: _c(creds)));

  @override
  Future<VaultData> sync(AccountCreds creds, VaultData? known, String? approverJson, String ownJson, String serversJson) async => _vault(
      await rs.accountSync(creds: _c(creds), known: known == null ? null : _snap(known), approverJson: approverJson, ownJson: ownJson, serversJson: serversJson));

  @override
  Future<({String link, Uint8List secret})> linkStart(AccountCreds creds) async {
    final s = await rs.accountLinkStart(creds: _c(creds));
    return (link: s.link, secret: s.secret);
  }

  @override
  Future<LinkProgress> linkProgress(AccountCreds creds, Uint8List secret) async {
    final p = await rs.accountLinkProgress(creds: _c(creds), secret: secret);
    return LinkProgress(state: p.state, sas: p.sas, approverJson: p.approverJson);
  }

  @override
  Future<List<LinkRequest>> links(AccountCreds creds) async => LinkRequest.parseList(await rs.accountLinksJson(creds: _c(creds)));

  @override
  Future<Uint8List> linkAnswer(AccountCreds creds, String link) => rs.accountLinkAnswer(creds: _c(creds), link: link);

  @override
  Future<({String state, String? sas})> linkCode(AccountCreds creds, String link, Uint8List secret) async {
    final c = await rs.accountLinkCode(creds: _c(creds), link: link, secret: secret);
    return (state: c.state, sas: c.sas);
  }

  @override
  Future<VaultData> linkApprove(AccountCreds creds, VaultData known, String link, Uint8List secret) async =>
      _vault(await rs.accountLinkApprove(creds: _c(creds), known: _snap(known), link: link, secret: secret));

  @override
  Future<void> linkReject(AccountCreds creds, String link) => rs.accountLinkReject(creds: _c(creds), link: link);

  @override
  Future<VaultData> revoke(AccountCreds creds, VaultData known, String device) async =>
      _vault(await rs.accountRevoke(creds: _c(creds), known: _snap(known), device: device));

  @override
  Future<void> leave(AccountCreds creds) => rs.accountLeave(creds: _c(creds));

  @override
  Future<void> deleteAccount(AccountCreds creds) => rs.accountDelete(creds: _c(creds));

  @override
  Future<({int version, int epoch})> reset(AccountCreds creds) async {
    final v = await rs.accountReset(creds: _c(creds));
    return (version: v.version.toInt(), epoch: v.epoch);
  }

  @override
  Future<String?> mailboxTarget(String vaultJson, String desktopKey, String ownDevice) =>
      rs.accountMailboxTarget(vaultJson: vaultJson, desktopKey: desktopKey, ownDevice: ownDevice);

  @override
  Future<void> mailboxPost(AccountCreds creds, String device, Uint8List data) => rs.accountMailboxPost(creds: _c(creds), device: device, data: data);

  @override
  Future<List<Uint8List>> mailboxFetch(AccountCreds creds) => rs.accountMailboxFetch(creds: _c(creds));
}
