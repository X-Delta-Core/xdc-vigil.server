// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:fa8a6934435fa9e4 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:io';

/// Where this copy of Vigil is installed and how to start it again.
/// Windows/Linux: the folder holding the executable. macOS: the `.app` bundle.
class InstallTarget {
  const InstallTarget(this.path, this.executable);
  final String path;
  final String executable;
  String get previous => '$path.previous';
}

InstallTarget installTarget() {
  final exe = File(Platform.resolvedExecutable);
  if (Platform.isMacOS) {
    // <bundle>.app/Contents/MacOS/<exe>
    return InstallTarget(exe.parent.parent.parent.path, exe.path);
  }
  return InstallTarget(exe.parent.path, exe.path);
}

class InstallScript {
  const InstallScript(this.command, this.args);
  final String command;
  final List<String> args;
}

/// PowerShell single-quoted literal.
String _ps(String s) => "'${s.replaceAll("'", "''")}'";

/// POSIX sh single-quoted literal.
String _sh(String s) => "'${s.replaceAll("'", "'\\''")}'";

/// Writes the script that installs a verified archive. The archive was checked against the signed release
/// manifest (size and SHA-256) right before this is called; the script only unpacks, swaps and restarts.
Future<InstallScript> writeInstallScript({
  required Directory dir,
  required String archive,
  required String target,
  required String executable,
  required String marker,
  required int pid,
  String? version,
}) async {
  final log = '${dir.path}${Platform.pathSeparator}update.log';
  if (Platform.isWindows) {
    // Both Windows installers use the same per-user entry in Settings › Apps.
    // Only digits and dots from the version ever reach the script.
    final safeVersion = version != null && RegExp(r'^[0-9]+(\.[0-9]+){1,3}$').hasMatch(version) ? version : null;
    final registry = safeVersion == null
        ? ''
        // The leading "\n" matters: Dart drops the first line break of a ''' string, which glued this block to the
        // `Log '...'` line before it, a PowerShell syntax error that stopped the whole script from running (the
        // app had already quit, so the update "closed Vigil and did nothing").
        : '''\n      try {
        \$key = 'HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\{1BEE10F7-C397-43C8-AD7F-888F2AD9D4A2}_is1'
        if (Test-Path -LiteralPath \$key) {
          Set-ItemProperty -LiteralPath \$key -Name DisplayVersion -Value '$safeVersion'
          Set-ItemProperty -LiteralPath \$key -Name DisplayName -Value 'XDC Vigil'
        }
      } catch { Log ('uninstall entry not updated: ' + \$_.Exception.Message) }''';
    final exeName = executable.split(r'\').last;
    final f = File('${dir.path}\\install.ps1');
    await f.writeAsString('''
\$ErrorActionPreference = 'Stop'
\$archive = ${_ps(archive)}
\$target = ${_ps(target)}
\$previous = "\$target.previous"
\$staging = "\$target.new"
\$failed = "\$target.failed"
\$exe = ${_ps(executable)}
\$marker = ${_ps(marker)}
\$log = ${_ps(log)}
\$movedCurrent = \$false
function Log(\$m) { Add-Content -LiteralPath \$log -Value ("{0} {1}" -f (Get-Date -Format o), \$m) }
# Antivirus scanners and the search indexer briefly lock freshly unpacked files: file operations are retried
# for up to 10 s before they count as failures.
function Retry([scriptblock]\$op, [string]\$what) {
  for (\$n = 1; ; \$n++) {
    try { & \$op; return } catch {
      if (\$n -ge 20) { throw }
      Log ("retry {0} ({1}): {2}" -f \$what, \$n, \$_.Exception.Message)
      Start-Sleep -Milliseconds 500
    }
  }
}
function Remove-Tree(\$p) { if (Test-Path -LiteralPath \$p) { Retry { Remove-Item -LiteralPath \$p -Recurse -Force } "remove \$p" } }
function Restore {
  if (Test-Path -LiteralPath \$previous) {
    if (Test-Path -LiteralPath \$target) {
      Remove-Tree \$failed
      Retry { Move-Item -LiteralPath \$target -Destination \$failed } 'move failed version aside'
    }
    Retry { Move-Item -LiteralPath \$previous -Destination \$target } 'restore previous version'
    Log 'previous version restored'
  }
  Start-Process -FilePath \$exe -WorkingDirectory \$target
}
try {
  Log 'install: waiting for Vigil to exit'
  Wait-Process -Id $pid -Timeout 60 -ErrorAction SilentlyContinue
  if (Get-Process -Id $pid -ErrorAction SilentlyContinue) { throw 'Vigil did not exit before the update timeout' }
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  Retry {
    Remove-Tree \$staging
    [System.IO.Compression.ZipFile]::ExtractToDirectory(\$archive, \$staging)
  } 'unpack'
  if (-not (Test-Path -LiteralPath (Join-Path \$staging ${_ps(exeName)}))) { throw 'archive does not contain ${exeName.replaceAll("'", '')}' }
  Remove-Tree \$previous
  Retry { Move-Item -LiteralPath \$target -Destination \$previous } 'move current version aside'
  \$movedCurrent = \$true
  Retry { Move-Item -LiteralPath \$staging -Destination \$target } 'move new version in place'
  if (Test-Path -LiteralPath \$marker) { Remove-Item -LiteralPath \$marker -Force }
  Log 'install: new version in place, starting it'
  Start-Process -FilePath \$exe -WorkingDirectory \$target
  for (\$i = 0; \$i -lt 60; \$i++) {
    if (Test-Path -LiteralPath \$marker) {
      Log 'install: new version started'$registry
      # Cleanup only: a locked archive is left for the next update to overwrite.
      try { Retry { Remove-Item -LiteralPath \$archive -Force } 'remove archive' } catch { Log ('archive kept: ' + \$_.Exception.Message) }
      exit 0
    }
    Start-Sleep -Seconds 1
  }
  Log 'install: new version did not start, rolling back'
  Get-Process | Where-Object { \$_.Path -eq \$exe } | Stop-Process -Force
  Start-Sleep -Seconds 1
  Restore
} catch {
  Log ("install failed: " + \$_.Exception.Message)
  if (\$movedCurrent) { Restore } elseif (-not (Get-Process -Id $pid -ErrorAction SilentlyContinue)) {
    Start-Process -FilePath \$exe -WorkingDirectory \$target
  }
  exit 1
}
''');
    return InstallScript('powershell.exe', ['-NoProfile', '-NonInteractive', '-WindowStyle', 'Hidden', '-ExecutionPolicy', 'Bypass', '-File', f.path]);
  }

  final isMac = Platform.isMacOS;
  final unpack = isMac ? r'ditto -x -k "$archive" "$staging"' : r'tar -xzf "$archive" -C "$staging"';
  // macOS: the zip holds the .app bundle; Linux: the tarball holds the bundle folder's contents.
  final newTree = isMac ? r'"$staging"/*.app' : r'"$staging"';
  final start = isMac ? r'open -n "$target"' : r'nohup "$exe" >/dev/null 2>&1 &';
  final stop = isMac ? r'pkill -f "$target/Contents/MacOS/" || true' : r'pkill -f "$exe" || true';
  final f = File('${dir.path}/install.sh');
  await f.writeAsString('''#!/bin/sh
archive=${_sh(archive)}
target=${_sh(target)}
exe=${_sh(executable)}
marker=${_sh(marker)}
log=${_sh(log)}
previous="\$target.previous"
staging="\$target.new"
failed="\$target.failed"
say() { echo "\$(date -u +%Y-%m-%dT%H:%M:%SZ) \$*" >> "\$log"; }
restore() {
  if [ -d "\$previous" ]; then
    if [ -e "\$target" ]; then rm -rf "\$failed"; mv "\$target" "\$failed"; fi
    mv "\$previous" "\$target" && say 'previous version restored'
  fi
  $start
}
say 'install: waiting for Vigil to exit'
i=0; while kill -0 $pid 2>/dev/null && [ \$i -lt 120 ]; do sleep 0.5; i=\$((i+1)); done
rm -rf "\$staging"; mkdir -p "\$staging"
if ! $unpack; then say 'install: archive could not be unpacked'; $start; exit 1; fi
set -- $newTree
if [ ! -e "\$1" ]; then say 'install: archive has no app'; rm -rf "\$staging"; $start; exit 1; fi
rm -rf "\$previous"
mv "\$target" "\$previous" || { say 'install: cannot move the current version'; $start; exit 1; }
if ! mv "\$1" "\$target"; then say 'install: cannot move the new version'; restore; exit 1; fi
rm -rf "\$staging" "\$marker"
say 'install: new version in place, starting it'
$start
i=0; while [ \$i -lt 60 ]; do
  if [ -f "\$marker" ]; then say 'install: new version started'; rm -f "\$archive"; exit 0; fi
  sleep 1; i=\$((i+1))
done
say 'install: new version did not start, rolling back'
$stop
sleep 1
restore
''');
  return InstallScript('/bin/sh', [f.path]);
}

/// Puts back the copy kept by the last update (`<target>.previous`) and starts it.
Future<InstallScript> writeRollbackScript({required Directory dir, required String target, required String executable, required int pid}) async {
  final log = '${dir.path}${Platform.pathSeparator}update.log';
  if (Platform.isWindows) {
    final f = File('${dir.path}\\rollback.ps1');
    await f.writeAsString('''
\$ErrorActionPreference = 'Stop'
\$target = ${_ps(target)}
\$previous = "\$target.previous"
\$failed = "\$target.failed"
\$log = ${_ps(log)}
Wait-Process -Id $pid -Timeout 60 -ErrorAction SilentlyContinue
try {
  if (Test-Path -LiteralPath \$failed) { Remove-Item -LiteralPath \$failed -Recurse -Force }
  Move-Item -LiteralPath \$target -Destination \$failed
  Move-Item -LiteralPath \$previous -Destination \$target
  Add-Content -LiteralPath \$log -Value ("{0} rollback done" -f (Get-Date -Format o))
} catch {
  Add-Content -LiteralPath \$log -Value ("{0} rollback failed: {1}" -f (Get-Date -Format o), \$_.Exception.Message)
  if (-not (Test-Path -LiteralPath \$target) -and (Test-Path -LiteralPath \$failed)) { Move-Item -LiteralPath \$failed -Destination \$target }
}
Start-Process -FilePath ${_ps(executable)}
''');
    return InstallScript('powershell.exe', ['-NoProfile', '-NonInteractive', '-WindowStyle', 'Hidden', '-ExecutionPolicy', 'Bypass', '-File', f.path]);
  }
  final start = Platform.isMacOS ? r'open -n "$target"' : 'nohup ${_sh(executable)} >/dev/null 2>&1 &';
  final f = File('${dir.path}/rollback.sh');
  await f.writeAsString('''#!/bin/sh
target=${_sh(target)}
log=${_sh(log)}
i=0; while kill -0 $pid 2>/dev/null && [ \$i -lt 120 ]; do sleep 0.5; i=\$((i+1)); done
rm -rf "\$target.failed"
if mv "\$target" "\$target.failed" && mv "\$target.previous" "\$target"; then
  echo "\$(date -u +%Y-%m-%dT%H:%M:%SZ) rollback done" >> "\$log"
else
  echo "\$(date -u +%Y-%m-%dT%H:%M:%SZ) rollback failed" >> "\$log"
  [ -e "\$target" ] || mv "\$target.failed" "\$target"
fi
$start
''');
  return InstallScript('/bin/sh', [f.path]);
}
