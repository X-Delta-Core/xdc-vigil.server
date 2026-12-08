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
  Future<void> unpair(PairedServer server);

  // Desktop delegation.
  Future<String> delegateOfferUri({required String name, required String platform, required String host});
  Future<DelegateTarget> inspectDelegateUri(String uri);
  Future<String> delegateToDesktop(PairedServer server, String delegateUri);
  Future<Uint8List> sealHandoff(String delegateUri, List<String> desktopBindings);
  Future<List<PairedServer>> openHandoff(String delegateUri, Uint8List data);
}

/// Error shown to the user. Never contains keys, tokens or signatures.
class VigilException implements Exception {
  const VigilException(this.message);
  final String message;
  @override
  String toString() => message;
}
