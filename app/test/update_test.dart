// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:8b7412b24adcbbbf - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vigil/update/install_scripts.dart';
import 'package:vigil/update/updater.dart';
import 'package:vigil/version.dart';

/// Runs the generated Windows install script for real against a fake install folder. The "app" is a .cmd
/// file that writes the start-up marker (success) or does nothing (the script must roll back).
Future<({Directory root, Directory target, File archive, String marker, Directory dir})> _fixture(bool writesMarker) async {
  // Resolved to the long path: on CI runners the temp folder is often an 8.3 name (C:\Users\RUNNER~1\...).
  final root = Directory((await Directory.systemTemp.createTemp('vigil-install-')).resolveSymbolicLinksSync());
  final dir = Directory('${root.path}\\updates')..createSync();
  final target = Directory('${root.path}\\Vigil')..createSync();
  final marker = '${dir.path}\\started-9.9.9';
  File('${target.path}\\vigil.cmd').writeAsStringSync('@echo old\r\n');
  File('${target.path}\\version.txt').writeAsStringSync('old');
  final staging = Directory('${root.path}\\src')..createSync();
  File('${staging.path}\\vigil.cmd').writeAsStringSync(writesMarker ? '@echo ok> "$marker"\r\n' : '@echo broken\r\n');
  File('${staging.path}\\version.txt').writeAsStringSync('new');
  final archive = File('${dir.path}\\vigil-windows-x64.zip');
  final zip = await Process.run('powershell.exe', [
    '-NoProfile',
    '-Command',
    "Compress-Archive -Path '${staging.path}\\*' -DestinationPath '${archive.path}'",
  ]);
  expect(zip.exitCode, 0, reason: '${zip.stdout}${zip.stderr}');
  return (root: root, target: target, archive: archive, marker: marker, dir: dir);
}

/// PID of a process that has already exited, so the script's "wait for Vigil to exit" returns at once
/// (a made-up PID could belong to a real process on a busy runner).
Future<int> _exitedPid() async {
  final p = await Process.start('cmd.exe', ['/c', 'exit']);
  await p.exitCode;
  return p.pid;
}

/// Best-effort: the started .cmd or a scanner may still hold a file in the temp folder for a moment.
Future<void> _cleanup(Directory root) async {
  for (var i = 0; i < 10; i++) {
    try {
      await root.delete(recursive: true);
      return;
    } on FileSystemException {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
  }
}

/// Everything needed to diagnose a failure on a CI runner without its logs: script output and update.log.
String _diag(ProcessResult r, Directory dir) {
  final log = File('${dir.path}\\update.log');
  return 'exit ${r.exitCode}\nstdout: ${r.stdout}\nstderr: ${r.stderr}\nupdate.log:\n${log.existsSync() ? log.readAsStringSync() : '(none)'}';
}

void main() {
  test('version.dart matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final m = RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)', multiLine: true).firstMatch(pubspec);
    expect(m?.group(1), baseVersion);
    // Without --dart-define the build is the base version.
    expect(appVersion, baseVersion);
  });

  test('update platform ids match the Rust core', () {
    expect(['windows-x64', 'macos-universal', 'linux-x64', 'android', 'ios'], contains(updatePlatform()));
    expect(releaseDownloadPrefix, startsWith('https://github.com/X-Delta-Core/xdc-vigil.server/releases/download/'));
  });

  test('release notes become short plain text', () {
    final t = Updater.cleanNotes('## Novidades\r\n- **Atualização** [melhor](https://x.test)\n\n* `Nada` perdido\n${'a' * 600}');
    expect(t.split('\n').take(3), ['Novidades', '• Atualização melhor', '• Nada perdido']);
    expect(t.length, lessThanOrEqualTo(500));
    expect(t, endsWith('…'));
  });

  test('Windows install script swaps the folder, keeps the previous version and starts the new one', () async {
    final f = await _fixture(true);
    final script = await writeInstallScript(
      dir: f.dir,
      archive: f.archive.path,
      target: f.target.path,
      executable: '${f.target.path}\\vigil.cmd',
      marker: f.marker,
      pid: await _exitedPid(),
      // With a version the script also updates the uninstall entry; that block once broke the script's syntax
      // (glued to the previous line), so the real app, which always passes a version, never installed anything.
      version: '9.9.9',
    );
    expect(File(script.args.last).readAsStringSync(), matches(RegExp(r"new version started'\r?\n")));
    final r = await Process.run(script.command, script.args);
    final why = _diag(r, f.dir);
    expect(r.exitCode, 0, reason: why);
    expect(File('${f.target.path}\\version.txt').readAsStringSync(), 'new', reason: why);
    expect(File('${f.target.path}.previous\\version.txt').readAsStringSync(), 'old', reason: why);
    expect(File(f.marker).existsSync(), isTrue, reason: why);
    // The archive is removed, unless a scanner still held it (then the script logs that it kept it).
    final log = File('${f.dir.path}\\update.log').readAsStringSync();
    expect(log, contains('new version started'), reason: why);
    expect(!f.archive.existsSync() || log.contains('archive kept'), isTrue, reason: why);
    await _cleanup(f.root);
  }, skip: !Platform.isWindows, timeout: const Timeout(Duration(minutes: 2)));

  test('Windows install script rolls back when the new version does not start', () async {
    final f = await _fixture(false);
    final script = await writeInstallScript(
      dir: f.dir,
      archive: f.archive.path,
      target: f.target.path,
      executable: '${f.target.path}\\vigil.cmd',
      marker: f.marker,
      pid: await _exitedPid(),
    );
    final r = await Process.run(script.command, script.args);
    final why = _diag(r, f.dir);
    expect(r.exitCode, 0, reason: why);
    expect(File('${f.target.path}\\version.txt').readAsStringSync(), 'old', reason: why);
    expect(File('${f.target.path}.failed\\version.txt').readAsStringSync(), 'new', reason: why);
    expect(File('${f.dir.path}\\update.log').readAsStringSync(), contains('previous version restored'), reason: why);
    await _cleanup(f.root);
  }, skip: !Platform.isWindows || Platform.environment['VIGIL_SLOW_TESTS'] == null, timeout: const Timeout(Duration(minutes: 3)));
}
