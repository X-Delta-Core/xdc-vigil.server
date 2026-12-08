// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:8b7412b24adcbbbf - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vigil/update/install_scripts.dart';
import 'package:vigil/update/updater.dart';
import 'package:vigil/version.dart';

/// Runs the generated Windows install script for real against a fake install folder. The "app" is a .cmd
/// file that writes the start-up marker (success) or does nothing (the script must roll back).
Future<({Directory root, Directory target, File archive, String marker, Directory dir})> _fixture(bool writesMarker) async {
  final root = await Directory.systemTemp.createTemp('vigil-install-');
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
  expect(zip.exitCode, 0, reason: '${zip.stderr}');
  return (root: root, target: target, archive: archive, marker: marker, dir: dir);
}

void main() {
  test('version.dart matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final m = RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)', multiLine: true).firstMatch(pubspec);
    expect(m?.group(1), appVersion);
  });

  test('update platform ids match the Rust core', () {
    expect(['windows-x64', 'macos-universal', 'linux-x64', 'android', 'ios'], contains(updatePlatform()));
    expect(releaseDownloadPrefix, startsWith('https://github.com/X-Delta-Core/xdc-vigil.server/releases/download/'));
  });

  test('Windows install script swaps the folder, keeps the previous version and starts the new one', () async {
    final f = await _fixture(true);
    final script = await writeInstallScript(
      dir: f.dir,
      archive: f.archive.path,
      target: f.target.path,
      executable: '${f.target.path}\\vigil.cmd',
      marker: f.marker,
      pid: 999999, // no such process: the script does not wait
    );
    final r = await Process.run(script.command, script.args);
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    expect(File('${f.target.path}\\version.txt').readAsStringSync(), 'new');
    expect(File('${f.target.path}.previous\\version.txt').readAsStringSync(), 'old');
    expect(File(f.marker).existsSync(), isTrue);
    expect(f.archive.existsSync(), isFalse);
    expect(File('${f.dir.path}\\update.log').readAsStringSync(), contains('new version started'));
    await f.root.delete(recursive: true);
  }, skip: !Platform.isWindows, timeout: const Timeout(Duration(minutes: 2)));

  test('Windows install script rolls back when the new version does not start', () async {
    final f = await _fixture(false);
    final script = await writeInstallScript(
      dir: f.dir,
      archive: f.archive.path,
      target: f.target.path,
      executable: '${f.target.path}\\vigil.cmd',
      marker: f.marker,
      pid: 999999,
    );
    final r = await Process.run(script.command, script.args);
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    expect(File('${f.target.path}\\version.txt').readAsStringSync(), 'old');
    expect(File('${f.target.path}.failed\\version.txt').readAsStringSync(), 'new');
    expect(File('${f.dir.path}\\update.log').readAsStringSync(), contains('previous version restored'));
    await f.root.delete(recursive: true);
  }, skip: !Platform.isWindows || Platform.environment['VIGIL_SLOW_TESTS'] == null, timeout: const Timeout(Duration(minutes: 3)));
}
