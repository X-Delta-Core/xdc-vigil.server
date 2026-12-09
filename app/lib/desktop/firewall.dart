// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:8606f4d6a844e67c - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:io';

import '../sync/device_link.dart' show linkPort;

/// Windows Firewall rule that lets linked phones reach this computer (lib/sync/device_link.dart). Limited to
/// Vigil's own program, TCP ports 47390-47399 and private sources (LAN ranges and Tailscale 100.64.0.0/10), on
/// every network profile (Windows often files the Tailscale adapter as "public"). The installer is per-user and
/// cannot add it; this asks Windows once, with its own administrator prompt.
abstract final class LinkFirewall {
  static const ruleName = 'XDC Vigil - telemovel ligado';

  static bool get supported => Platform.isWindows;

  /// True when the rule exists (reading rules needs no administrator rights).
  static Future<bool> present() async {
    if (!supported) return true;
    try {
      final r = await Process.run('netsh', ['advfirewall', 'firewall', 'show', 'rule', 'name=$ruleName']);
      return r.exitCode == 0 && '${r.stdout}'.contains(ruleName);
    } catch (_) {
      return false;
    }
  }

  /// Opens Windows' administrator prompt to add the rule. Returns whether it exists afterwards.
  static Future<bool> add() async {
    if (!supported) return true;
    final exe = Platform.resolvedExecutable;
    final args = [
      'advfirewall', 'firewall', 'add', 'rule',
      'name="$ruleName"',
      'dir=in', 'action=allow', 'protocol=TCP',
      'localport=$linkPort-${linkPort + 9}',
      'remoteip=LocalSubnet,10.0.0.0/8,172.16.0.0/12,192.168.0.0/16,100.64.0.0/10,fc00::/7,fe80::/10',
      'profile=any',
      'program="$exe"',
    ].join(' ');
    // Start-Process -Verb RunAs shows the UAC prompt; single quotes keep the arguments as one string.
    final ps = "Start-Process -FilePath netsh -Verb RunAs -Wait -WindowStyle Hidden -ArgumentList '${args.replaceAll("'", "''")}'";
    try {
      await Process.run('powershell.exe', ['-NoProfile', '-NonInteractive', '-Command', ps]);
    } catch (_) {
      // Declined or not available: reported by present() below.
    }
    return present();
  }
}
