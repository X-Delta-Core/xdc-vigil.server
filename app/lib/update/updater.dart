// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:8f7d05ae38848e56 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';
import 'dart:convert';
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

enum UpdatePhase {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  verifying,
  installing,

  /// Android: Vigil may not install apps yet; the system setting was opened.
  needsPermission,

  /// Android: the system installer is open and waits for the user.
  waitingInstaller,
  failed,
}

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

  /// Bytes received while downloading (for "12,3 de 40,1 MB").
  int received = 0;

  /// When the last check finished.
  DateTime? lastChecked;

  /// Why the last check failed (null after a good one). Quiet checks never show a failure on their own.
  String? lastError;

  /// The version this copy replaced, when it started for the first time after an update (shown once).
  String? updatedFrom;
  String? installationNotice;

  /// Release notes of [offer] (plain text), when GitHub answered.
  String? notes;

  /// A download already verified for [offer] (Android retries after the permission without downloading again).
  File? _verified;
  Timer? _periodic;
  bool automatic = false;
  bool _checking = false;
  String? _autoAttempt;

  bool get supportsAutomatic => canSelfInstall() && !core.isDemo;
  bool get updateReady => _verified != null;

  File _attemptFile(Directory dir) => File('${dir.path}${Platform.pathSeparator}automatic-attempt');

  Future<void> setAutomatic(bool value) async {
    final dir = await _dir();
    await File('${dir.path}${Platform.pathSeparator}automatic').writeAsString(value ? 'on' : 'off');
    automatic = value;
    _autoAttempt = null;
    final attempt = _attemptFile(dir);
    if (await attempt.exists()) await attempt.delete();
    notifyListeners();
    if (value) unawaited(check());
  }

  static const _channel = MethodChannel('xdc.vigil/update');

  /// How often an open app checks again (desktop runs all day; a phone checks on start and on resume too).
  static const checkEvery = Duration(hours: 6);

  bool get busy => phase == UpdatePhase.downloading || phase == UpdatePhase.verifying || phase == UpdatePhase.installing;

  void _set(UpdatePhase p, {String? msg, double? prog}) {
    phase = p;
    message = msg;
    progress = prog;
    notifyListeners();
  }

  /// Start-up: remembers the running version, notices that an update just happened, checks now and every
  /// [checkEvery] while the app is open.
  Future<void> start() async {
    if (core.isDemo) return;
    try {
      final d = await _dir();
      // The installer of the last update has done its job (it could not delete itself while running).
      for (final leftover in ['Vigil-Setup-x64.exe', 'release-notes.txt']) {
        try {
          final f = File('${d.path}${Platform.pathSeparator}$leftover');
          if (await f.exists() && !(updateReady && leftover.endsWith('.exe'))) await f.delete();
        } catch (_) {}
      }
      final preference = File('${d.path}${Platform.pathSeparator}automatic');
      automatic = await preference.exists() && (await preference.readAsString()).trim() == 'on';
      final attempt = _attemptFile(d);
      if (await attempt.exists()) _autoAttempt = (await attempt.readAsString()).trim();
      final f = File('${d.path}${Platform.pathSeparator}installed-version');
      final pending = File('${d.path}${Platform.pathSeparator}pending-version');
      if (await pending.exists()) {
        final expected = (await pending.readAsString()).trim();
        await pending.delete();
        if (expected != appVersion) {
          installationNotice = 'A instalação da versão $expected não terminou. A versão $appVersion continua disponível.';
        }
        notifyListeners();
      }
      final before = await f.exists() ? (await f.readAsString()).trim() : null;
      if (before != null && before.isNotEmpty && before != appVersion) {
        updatedFrom = before;
        notifyListeners();
      }
      await f.writeAsString(appVersion);
    } catch (_) {
      // Only the "updated" notice depends on it.
    }
    unawaited(check());
    _periodic?.cancel();
    _periodic = Timer.periodic(checkEvery, (_) {
      if (!busy) check();
    });
  }

  /// Stops the periodic check (the app is closing).
  void stop() {
    _periodic?.cancel();
    _periodic = null;
  }

  void dismissUpdated() {
    updatedFrom = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _periodic?.cancel();
    super.dispose();
  }

  /// What went wrong, in words for the user (the technical detail stays in the log of the Rust error).
  static String friendly(Object e) {
    final t = e.toString();
    if (t.contains('network error') || t.contains('SocketException') || t.contains('Failed host lookup') || t.contains('timed out')) {
      return 'Sem ligação ao GitHub. Verifique a internet e tente de novo.';
    }
    if (t.contains('HTTP 403') || t.contains('HTTP 429')) return 'O GitHub limitou os pedidos. Tente de novo dentro de alguns minutos.';
    if (t.contains('update refused')) {
      return 'A atualização foi recusada por segurança (assinatura, versão ou ficheiro não conferem). Nada foi instalado.';
    }
    if (t.contains('maior do que o anunciado')) return 'O ficheiro transferido não corresponde ao anunciado. Nada foi instalado.';
    if (t.contains('No space') || t.contains('errno = 28')) return 'Sem espaço em disco para a transferência.';
    return t.split('\n').first;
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
    if (core.isDemo || platform == null || busy || _checking) return;
    _checking = true;
    // A quiet check never hides an offer or a pending Android install behind a spinner.
    final before = phase;
    if (!quiet || before == UpdatePhase.idle || before == UpdatePhase.upToDate) _set(UpdatePhase.checking);
    try {
      enabled = await core.updatesEnabled();
      if (!enabled) {
        _set(quiet ? before : UpdatePhase.failed, msg: quiet ? message : 'Esta versão não tem chave de atualização configurada.');
        return;
      }
      final found = await core.checkUpdate(currentVersion: appVersion, platform: platform);
      lastChecked = DateTime.now();
      lastError = null;
      if (found?.version != offer?.version) {
        _verified = null;
        notes = null;
      }
      offer = found;
      if (found != null && notes == null && !Platform.isIOS) unawaited(_loadNotes(found.version));
      if (found == null) {
        _set(UpdatePhase.upToDate);
      } else if (before == UpdatePhase.needsPermission || before == UpdatePhase.waitingInstaller) {
        _set(before, msg: message);
      } else {
        _set(UpdatePhase.available);
        if (automatic && supportsAutomatic && _autoAttempt != found.version) {
          _autoAttempt = found.version;
          if (!Platform.isAndroid) await _attemptFile(await _dir()).writeAsString(found.version);
          await install(prepareOnly: Platform.isAndroid, automaticRun: true);
        }
      }
    } catch (e) {
      // A quiet check that fails (offline, rate limit) keeps what was shown before, but the reason is not lost.
      lastError = friendly(e);
      if (quiet) {
        _set(before == UpdatePhase.checking ? UpdatePhase.idle : before, msg: message);
      } else {
        _set(UpdatePhase.failed, msg: friendly(e));
      }
    } finally {
      _checking = false;
    }
  }

  /// iOS: the App Store or TestFlight installs updates; Vigil only links to them.
  Future<void> openStore() async {
    // An unsigned prototype opens its own file for this platform (the browser downloads it); otherwise the release page.
    final o = offer;
    final url = (Platform.isIOS ? o?.storeUrl : null) ?? ((o != null && !o.signed) ? o.downloadUrl : null) ?? releasesPage;
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> install({bool prepareOnly = false, bool automaticRun = false}) async {
    if (busy) return;
    final info = offer;
    final platform = updatePlatform();
    if (info == null || platform == null) return;
    if (!info.signed || !canSelfInstall() || info.downloadUrl == null || info.assetName == null) return openStore();
    final url = info.downloadUrl!;
    if (!url.startsWith(releaseDownloadPrefix)) {
      _set(UpdatePhase.failed, msg: 'Endereço de transferência inesperado.');
      return;
    }
    try {
      final dir = Platform.isAndroid ? await getTemporaryDirectory() : await _dir();
      final file = File('${dir.path}${Platform.pathSeparator}${info.assetName}');
      Future<void> verify() => core.verifyUpdate(info, currentVersion: appVersion, platform: platform, path: file.path);
      var alreadyVerified = false;
      if (await file.exists()) {
        _set(UpdatePhase.verifying);
        try {
          await verify();
          alreadyVerified = true;
        } on Exception {
          _verified = null;
          await file.delete();
        }
      }
      if (!alreadyVerified) {
        await _download(Uri.parse(url), file, info.assetSize);
        _set(UpdatePhase.verifying);
        await verify();
      }
      _verified = file;
      if (prepareOnly || (automaticRun && !automatic)) {
        _set(UpdatePhase.available, msg: 'Atualização verificada e pronta a instalar.');
        return;
      }

      _set(UpdatePhase.installing);
      if (Platform.isAndroid) {
        // The system installer shows its own confirmation and checks the APK signing certificate.
        try {
          await _channel.invokeMethod<void>('installApk', {'path': file.path});
        } on PlatformException catch (e) {
          if (e.code == 'needs_permission') {
            _set(UpdatePhase.needsPermission,
                msg: 'Abriu-se a definição «Instalar apps desconhecidas». Permita o Vigil, volte e carregue em Instalar.');
            return;
          }
          rethrow;
        }
        _set(UpdatePhase.waitingInstaller, msg: 'Confirme a atualização no Android. Os dados e emparelhamentos são preservados.');
        return;
      }
      // Desktop: the window closes and the new version opens by itself; let the "a reiniciar" state show first.
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      if (automaticRun && !automatic) {
        _set(UpdatePhase.available, msg: 'Atualização verificada e pronta a instalar.');
        return;
      }
      await _installDesktop(file, info.version);
    } catch (e) {
      _set(UpdatePhase.failed, msg: friendly(e));
    }
  }

  Future<void> _download(Uri url, File dest, int expected) async {
    received = 0;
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
          received = got;
          final p = expected > 0 ? got / expected : null;
          // Repaint at most every 0.5 % (a chunk is ~64 KB).
          if (p == null || progress == null || p - progress! >= 0.005 || p >= 1) {
            progress = p;
            notifyListeners();
          }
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
    if (Platform.isWindows && archive.path.toLowerCase().endsWith('.exe')) return _installWindowsSetup(archive, version, dir);
    final target = installTarget();
    final marker = '${dir.path}${Platform.pathSeparator}started-$version';
    final script = await writeInstallScript(
      dir: dir,
      archive: archive.path,
      target: target.path,
      executable: target.executable,
      marker: marker,
      pid: pid,
      version: version,
    );
    final pending = File('${dir.path}${Platform.pathSeparator}pending-version');
    await pending.writeAsString(version);
    try {
      await Process.start(script.command, script.args, workingDirectory: dir.path, mode: ProcessStartMode.detached);
    } catch (_) {
      await pending.delete();
      rethrow;
    }
    exit(0);
  }

  /// Windows: hands the verified Vigil-Setup-x64.exe (its SHA-256 is in the signed manifest) to the installer in
  /// update mode. The installer is a separate, detached process with its own window (progress, release notes,
  /// «Tentar de novo»); this app only quits once that process exists. The installer waits for this process,
  /// swaps the folder keeping `<folder>.previous`, starts the new version and rolls back if it does not start.
  Future<void> _installWindowsSetup(File setup, String version, Directory dir) async {
    final sep = Platform.pathSeparator;
    // The installer always works on %LOCALAPPDATA%\Programs\Vigil; a copy run from anywhere else (a build folder,
    // a portable copy) would stay as it is while another one got installed.
    final local = Platform.environment['LOCALAPPDATA'];
    if (local == null || installTarget().path.toLowerCase() != '$local\\Programs\\Vigil'.toLowerCase()) {
      throw const VigilException('Esta cópia do Vigil não foi instalada pelo instalador. Execute o Vigil-Setup-x64.exe da página de versões.');
    }
    final notesFile = File('${dir.path}${sep}release-notes.txt');
    try {
      await notesFile.writeAsString(notes ?? '');
    } catch (_) {
      // Notes are only shown; the update does not depend on them.
    }
    final pending = File('${dir.path}${sep}pending-version');
    await pending.writeAsString(version);
    try {
      await Process.start(
        setup.path,
        ['--update', '--from', appVersion, '--wait-pid', '$pid', '--relaunch', '--notes', notesFile.path],
        workingDirectory: dir.path,
        mode: ProcessStartMode.detached,
      );
    } catch (_) {
      await pending.delete();
      rethrow;
    }
    // Give the installer a moment to open its window before this one closes.
    await Future<void>.delayed(const Duration(milliseconds: 800));
    exit(0);
  }

  /// "Novidades" of the offered version: the release description on GitHub, best effort, shown as plain text.
  Future<void> _loadNotes(String version) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(Uri.parse('https://api.github.com/repos/X-Delta-Core/xdc-vigil.server/releases/tags/v$version'));
      req.headers.set(HttpHeaders.userAgentHeader, 'XDC-Vigil-Updater/$appVersion');
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final resp = await req.close().timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) return;
      final body = await resp.transform(utf8.decoder).join().timeout(const Duration(seconds: 10));
      final text = (jsonDecode(body) as Map<String, dynamic>)['body'];
      if (text is String && offer?.version == version) {
        notes = cleanNotes(text);
        notifyListeners();
      }
    } catch (_) {
      // No notes: the panel and the installer simply do not show the section.
    } finally {
      client.close(force: true);
    }
  }

  /// Release description as short plain text: no markdown marks, no links, at most [max] characters.
  @visibleForTesting
  static String cleanNotes(String md, {int max = 500}) {
    final lines = <String>[];
    for (var l in md.replaceAll('\r', '').split('\n')) {
      l = l.replaceFirst(RegExp(r'^\s*[-*+]\s+'), '• ').replaceFirst(RegExp(r'^\s*#+\s*'), '');
      l = l.replaceAllMapped(RegExp(r'\[([^\]]*)\]\([^)]*\)'), (m) => m[1]!).replaceAll(RegExp(r'[*_`>]'), '').trim();
      if (l.isNotEmpty) lines.add(l);
    }
    final t = lines.join('\n');
    return t.length <= max ? t : '${t.substring(0, max - 1).trimRight()}…';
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
    await Process.start(script.command, script.args, workingDirectory: dir.path, mode: ProcessStartMode.detached);
    exit(0);
  }
}
