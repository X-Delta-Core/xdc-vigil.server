// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:10fd7cd578f1947e - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:typed_data';

import 'models.dart';

/// Everything the UI asks of the security core. The real implementation calls the Rust core; the demo
/// implementation returns clearly fake data and never touches the network or the keystore.
abstract class VigilCore {
  bool get isDemo;

  /// Device public key (base64url), creating and sealing the key on first use.
  Future<String> devicePublicKey();

  Future<List<PairedServer>> loadServers();
  Future<void> saveServers(List<PairedServer> servers);

  // Phone pairing (contract sections 2 to 4).
  Future<OfferInfo> inspectPairUri(String uri);
  Future<ClaimInfo> claim(String uri, {required String deviceName, required String platform});
  Future<PairPoll> pollStatus(ClaimInfo claim);

  // Device API v1.
  Future<Summary> summary(PairedServer server);
  Future<List<Alert>> alerts(PairedServer server);
  /// One-time sign-in link, opened in the system browser (contract section 6).
  Future<Uri> dashboardLink(PairedServer server);

  /// Tunnel: `startTunnel` answers `starting`; poll `tunnelStatus` every 2 s (up to 90 s).
  Future<TunnelStatus> tunnelStatus(PairedServer server);
  Future<TunnelStatus> startTunnel(PairedServer server, int minutes);
  Future<void> closeTunnel(PairedServer server);
  Future<void> restartSite(PairedServer server, String id);
  Future<void> unpair(PairedServer server);

  // Desktop delegation.
  Future<String> delegateOfferUri({required String name, required String platform, required String host});
  Future<DelegateTarget> inspectDelegateUri(String uri);
  Future<String> delegateToDesktop(PairedServer server, String delegateUri);
  Future<Uint8List> sealHandoff(String delegateUri, List<String> desktopBindings);
  Future<List<PairedServer>> openHandoff(String delegateUri, Uint8List data);

  /// Linked phone and computer (lib/sync/device_link.dart): a small JSON object sealed with the secret of the
  /// computer's code. `reply` is the computer-to-phone direction.
  Future<Uint8List> sealLinkMessage(String code, String json, {required bool reply});
  Future<String> openLinkMessage(String code, Uint8List data, {required bool reply});

  /// Computer without a phone (contract section 1.1): claims the code pasted from Keel. Then [pollStatus].
  Future<ClaimInfo> claimDesktop(String code, {required String deviceName, required String platform});

  /// Which network a panel address is on (core/src/qr.rs `network_kind`), to explain an unreachable server.
  NetworkKind networkKind(String url);

  // Application updates (core/src/update.rs). The demo core never offers one.
  /// False when this build pins no release key: every update would be refused, so the app does not check.
  Future<bool> updatesEnabled();
  /// Latest signed release, or null when this version is current. Throws when the release is not trusted.
  Future<UpdateInfo?> checkUpdate({required String currentVersion, required String platform});
  /// Re-verifies the signed manifest and the downloaded file; returns the asset name.
  Future<String> verifyUpdate(UpdateInfo info, {required String currentVersion, required String platform, required String path});
}

/// A verified newer release. `manifest`/`signature` are the raw signed bytes, re-verified before install.
class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.assetName,
    required this.assetSize,
    required this.downloadUrl,
    required this.storeUrl,
    required this.manifest,
    required this.signature,
    this.signed = true,
  });

  /// False: a prototype published without a release signature. It is announced and downloaded by hand; the app
  /// never installs it by itself.
  final bool signed;
  final String version;
  final String? assetName;
  final int assetSize;
  final String? downloadUrl;
  final String? storeUrl;
  final Uint8List manifest;
  final String signature;
}

/// Keel answers Vigil only over a private network: Tailscale (`*.ts.net`, 100.64.0.0/10, fd7a:115c:a1e0::/48),
/// another private network (LAN, VPN), or, for older setups, a public address.
enum NetworkKind {
  tailscale,
  private,
  public;

  static NetworkKind parse(String s) => values.firstWhere((k) => k.name == s, orElse: () => public);
}

/// Error shown to the user. Never contains keys, tokens or signatures.
class VigilException implements Exception {
  const VigilException(this.message, {this.unreachable = false});
  final String message;

  /// The server could not be reached at all (no connection, DNS, timeout), as opposed to an answer from it.
  final bool unreachable;
  @override
  String toString() => message;
}
