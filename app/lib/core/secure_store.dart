// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:747958f1493ce2c2 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'models.dart';

/// Platform keystore wrapper.
///
/// - iOS/macOS: Keychain, this-device-only (never synced to iCloud, not restored to another device).
/// - Android: values encrypted with an Android Keystore AES key (StrongBox/TEE where available).
/// - Windows: DPAPI, bound to the signed-in user.
///
/// The Ed25519 seed is stored here sealed and is read only right before a call into the Rust core.
class SecureStore {
  SecureStore([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true, resetOnError: false),
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device, synchronizable: false),
              mOptions: MacOsOptions(accessibility: KeychainAccessibility.first_unlock_this_device, synchronizable: false),
            );

  final FlutterSecureStorage _storage;

  static const _seedKey = 'xdc.vigil.device.seed.v1';
  static const _publicKey = 'xdc.vigil.device.public.v1';
  static const _serversKey = 'xdc.vigil.servers.v1';

  Future<Uint8List?> readSeed() async {
    final text = await _storage.read(key: _seedKey);
    return text == null ? null : base64Decode(text);
  }

  Future<String?> readPublicKey() => _storage.read(key: _publicKey);

  Future<void> writeKey(Uint8List seed, String publicKey) async {
    await _storage.write(key: _seedKey, value: base64Encode(seed));
    await _storage.write(key: _publicKey, value: publicKey);
  }

  Future<List<PairedServer>> readServers() async {
    final text = await _storage.read(key: _serversKey);
    if (text == null) return [];
    final list = jsonDecode(text) as List<dynamic>;
    return [for (final m in list) PairedServer.fromStorage(m as Map<String, dynamic>)];
  }

  Future<void> writeServers(List<PairedServer> servers) =>
      _storage.write(key: _serversKey, value: jsonEncode([for (final s in servers) s.toStorage()]));

  /// Raw access for the phone/computer link (lib/sync/device_link.dart), which keeps its codes here.
  Future<String?> readText(String key) => _storage.read(key: key);
  Future<void> writeText(String key, String value) => _storage.write(key: key, value: value);
  Future<void> deleteText(String key) => _storage.delete(key: key);

  /// Removes the device key and every server (used after a revoke or a full reset).
  Future<void> wipe() => _storage.deleteAll();
}
