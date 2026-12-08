// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:8f7d05ae38848e56 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/vigil_core.dart';
import '../version.dart';
import 'install_scripts.dart';

/// Updater platform id, as listed in the signed manifest (core/src/update.rs `Platform`).
String? updatePlatform() {
  if (Platform.isWindows) return 'windows-x64';
  if (Platform.isMacOS) return 'macos-universal';
  if (Platform.isLinux) return 'linux-x64';
  if (Platform.isAndroid) return 'android';
  if (Platform.isIOS) return 'ios';
  return null;
}

/// Whether this build can replace itself. iOS never can; a sandboxed macOS build (App Sandbox, as in
/// app/macos/Runner/*.entitlements) cannot move its own bundle either, so both only link to the release.
bool canSelfInstall() {
  if (Platform.isIOS) return false;
  if (Platform.isMacOS) return !Platform.environment.containsKey('APP_SANDBOX_CONTAINER_ID');
  return true;
}

/// Only these GitHub URLs are ever downloaded (the Rust core already filtered the release listing).
const String releaseDownloadPrefix = 'https://github.com/X-Delta-Core/xdc-vigil.server/releases/download/';
const String releasesPage = 'https://github.com/X-Delta-Core/xdc-vigil.server/releases';

enum UpdatePhase { idle, checking, upToDate, available, downloading, verifying, installing, failed }

/// Check, download, verify, install. Every byte that gets installed is verified in Rust against the release
/// key pinned in the core; see core/src/update.rs and app/README.md ("Updates").
class Updater extends ChangeNotifier {
  Updater(this.core);

  final VigilCore core;
  UpdatePhase phase = UpdatePhase.idle;
  UpdateInfo? offer;
  double? progress;
  String? message;
  bool enabled = false;

  static const _channel = MethodChannel('xdc.vigil/update');

  void _set(UpdatePhase p, {String? msg, double? prog}) {
    phase = p;
    message = msg;
    progress = prog;
    notifyListeners();
  }

  /// Folder for downloads, backups bookkeeping and the start-up marker.
  static Future<Directory> _dir() async {
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}${Platform.pathSeparator}updates');
    await d.create(recursive: true);
    return d;
  }

  /// Called once after start-up. The install script waits for this marker before deleting nothing and
  /// keeping the new version; without it, it puts the previous version back.
  static Future<void> markStarted() async {
    if (kIsWeb || Platform.isAndroid || Platform.isIOS) return;
    try {
      final d = await _dir();
      await File('${d.path}${Platform.pathSeparator}started-$appVersion').writeAsString(DateTime.now().toIso8601String());
    } catch (_) {
      // Best effort: without the marker the script rolls back, which is the safe side.
    }
  }

  Future<void> check({bool quiet = true}) async {
    final platform = updatePlatform();
    if (core.isDemo || platform == null) return;
    enabled = await core.updatesEnabled();
    if (!enabled) {
      if (!quiet) _set(UpdatePhase.failed, msg: 'Esta versão não tem chave de atualização configurada.');
      return;
    }
    _set(UpdatePhase.checking);
    try {
      offer = await core.checkUpdate(currentVersion: appVersion, platform: platform);
      _set(offer == null ? UpdatePhase.upToDate : UpdatePhase.available);
    } catch (e) {
      // A quiet start-up check that fails (offline, rate limit) stays silent.
      _set(quiet ? UpdatePhase.idle : UpdatePhase.failed, msg: e.toString());
    }
  }

  /// iOS: the App Store or TestFlight installs updates; Vigil only links to them.
  Future<void> openStore() async {
    final url = (Platform.isIOS ? offer?.storeUrl : null) ?? releasesPage;
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> install() async {
    final info = offer;
    final platform = updatePlatform();
    if (info == null || platform == null) return;
    if (!canSelfInstall() || info.downloadUrl == null || info.assetName == null) return openStore();
    final url = info.downloadUrl!;
    if (!url.startsWith(releaseDownloadPrefix)) {
      _set(UpdatePhase.failed, msg: 'Endereço de transferência inesperado.');
      return;
    }
    try {
      final dir = Platform.isAndroid ? await getTemporaryDirectory() : await _dir();
      final file = File('${dir.path}${Platform.pathSeparator}${info.assetName}');
      await _download(Uri.parse(url), file, info.assetSize);

      _set(UpdatePhase.verifying);
      // Signature, newer version, platform and SHA-256 of the file, all re-checked in Rust.
      await core.verifyUpdate(info, currentVersion: appVersion, platform: platform, path: file.path);

      _set(UpdatePhase.installing);
      if (Platform.isAndroid) {
        // The system installer shows its own confirmation and checks the APK signing certificate.
        await _channel.invokeMethod<void>('installApk', {'path': file.path});
        _set(UpdatePhase.available);
        return;
      }
      await _installDesktop(file, info.version);
    } catch (e) {
      _set(UpdatePhase.failed, msg: e.toString());
    }
  }

  Future<void> _download(Uri url, File dest, int expected) async {
    _set(UpdatePhase.downloading, prog: 0);
    final part = File('${dest.path}.part');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(url);
      req.headers.set(HttpHeaders.userAgentHeader, 'XDC-Vigil-Updater/$appVersion');
      final resp = await req.close();
      if (resp.statusCode != 200) throw VigilException('Transferência falhou (HTTP ${resp.statusCode})');
      final sink = part.openWrite();
      var got = 0;
      try {
        await for (final chunk in resp) {
          got += chunk.length;
          // Never write more than the signed manifest says the file has.
          if (got > expected) throw const VigilException('O ficheiro transferido é maior do que o anunciado.');
          sink.add(chunk);
          progress = expected > 0 ? got / expected : null;
          notifyListeners();
        }
      } finally {
        await sink.close();
      }
      if (await dest.exists()) await dest.delete();
      await part.rename(dest.path);
    } catch (_) {
      if (await part.exists()) await part.delete();
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  /// Hands the verified archive to a small script that waits for this process to exit, swaps the install
  /// folder (keeping the current one as `<folder>.previous`), starts the new version and puts the previous
  /// one back if the new version does not write its start-up marker within 60 s.
  Future<void> _installDesktop(File archive, String version) async {
    final dir = await _dir();
    final target = installTarget();
    final marker = '${dir.path}${Platform.pathSeparator}started-$version';
    final script = await writeInstallScript(
      dir: dir,
      archive: archive.path,
      target: target.path,
      executable: target.executable,
      marker: marker,
      pid: pid,
    );
    await Process.start(script.command, script.args, mode: ProcessStartMode.detached);
    exit(0);
  }

  /// Rollback to the copy kept by the last update, when there is one.
  Future<bool> canRollback() async {
    if (!canSelfInstall() || !(Platform.isWindows || Platform.isMacOS || Platform.isLinux)) return false;
    return Directory(installTarget().previous).exists();
  }

  Future<void> rollback() async {
    final dir = await _dir();
    final target = installTarget();
    final script = await writeRollbackScript(dir: dir, target: target.path, executable: target.executable, pid: pid);
    await Process.start(script.command, script.args, mode: ProcessStartMode.detached);
    exit(0);
  }
}
