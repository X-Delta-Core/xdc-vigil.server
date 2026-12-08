// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:5e706b8092270d32 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/models.dart';
import '../core/vigil_core.dart';
import 'account_service.dart';

enum DeliveryState { waiting, delivered, operatorOnly, failed }

/// One server on its way to one computer of the account, as the phone shows it.
class Delivery {
  const Delivery({required this.computer, required this.server, required this.state, this.detail});
  final String computer;
  final String server;
  final DeliveryState state;
  final String? detail;
}

/// Phone side of the automatic hand-off (docs/account.md section 8.2).
///
/// For every computer in the account vault (approved on a phone with the 6-digit code) and every server
/// this phone holds an Administrator pairing for, the phone asks Keel to register the computer's own key
/// (`POST /api/vigil/v1/devices`, contract 6.1) and posts the result, sealed to the computer's box key, to
/// its account mailbox. Keel decides; the account only carries ciphertext. Runs while the app is open.
class AutoDelegator extends ChangeNotifier {
  AutoDelegator({required this.core, required this.account, required this.servers, required this.store});

  final VigilCore core;
  final AccountService account;
  final List<PairedServer> Function() servers;
  final AccountStore store;

  static const _sentKey = 'xdc.vigil.account.delegated.v1';
  /// A delegation already sent is not repeated while the computer has not had time to pick it up.
  static const retryAfter = Duration(minutes: 15);

  final Map<String, Delivery> _deliveries = {};
  Map<String, int>? _sent;
  bool _running = false;

  List<Delivery> get deliveries => _deliveries.values.toList();

  Future<Map<String, int>> _loadSent() async {
    if (_sent != null) return _sent!;
    final text = await store.read(_sentKey);
    try {
      _sent = text == null ? {} : (jsonDecode(text) as Map<String, dynamic>).map((k, v) => MapEntry(k, v as int));
    } catch (_) {
      _sent = {};
    }
    return _sent!;
  }

  Future<void> run() async {
    final vault = account.vaultData;
    if (_running || vault == null || account.phase != AccountPhase.trusted) return;
    _running = true;
    try {
      final sent = await _loadSent();
      final now = DateTime.now().millisecondsSinceEpoch;
      final known = vault.servers;
      for (final desk in vault.devices.where((d) => d.isComputer && d.id != account.deviceId && d.handoffKey != null)) {
        final entries = <String>[];
        final keys = <String>[];
        for (final s in servers()) {
          final key = '${desk.id}|${s.id}|${s.url}';
          void mark(DeliveryState state, [String? detail]) =>
              _deliveries[key] = Delivery(computer: desk.name, server: s.name, state: state, detail: detail);
          final entry = known.where((v) => v.id == s.id && v.url == s.url).firstOrNull;
          if (entry != null && entry.devices.contains(desk.id)) {
            mark(DeliveryState.delivered);
            continue;
          }
          if (!s.isAdmin) {
            mark(DeliveryState.operatorOnly, 'Só Operador neste telemóvel: o Keel não deixa delegar. No computador, use «Adicionar com código».');
            continue;
          }
          final at = sent[key];
          if (at != null && now - at < retryAfter.inMilliseconds) {
            mark(DeliveryState.waiting, 'Enviado. A aguardar que o computador abra o Vigil.');
            continue;
          }
          try {
            entries.add(await core.delegateToKey(s, desktopKey: desk.handoffKey!, name: desk.name, platform: desk.platform));
            keys.add(key);
            mark(DeliveryState.waiting, 'Enviado. A aguardar que o computador abra o Vigil.');
          } catch (e) {
            final text = e.toString();
            mark(DeliveryState.failed, text.contains('(HTTP 409)')
                ? 'O Keel já conhece este computador. Para voltar a entregar, revogue-o primeiro no Keel.'
                : text.split('\n').first);
            // Do not retry a refused delegation in a loop.
            sent[key] = now;
          }
        }
        if (entries.isEmpty) continue;
        try {
          final sealed = await core.sealHandoffBox(desktopKey: desk.handoffKey!, boxKey: desk.boxKey, desktopBindings: entries);
          await account.sendHandoff(desk.id, sealed);
          for (final k in keys) {
            sent[k] = now;
          }
        } catch (e) {
          for (final k in keys) {
            final d = _deliveries[k]!;
            _deliveries[k] = Delivery(computer: d.computer, server: d.server, state: DeliveryState.failed, detail: 'A conta não aceitou a entrega. Volta a tentar na próxima sincronização.');
          }
        }
      }
      await store.write(_sentKey, jsonEncode(sent));
    } finally {
      _running = false;
      notifyListeners();
    }
  }
}
