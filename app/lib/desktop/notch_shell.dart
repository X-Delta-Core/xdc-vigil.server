// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:c3a63d522dd15861 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../core/models.dart';
import '../theme.dart';
import 'desktop_window.dart';
import 'fleet_drawer.dart';
import 'notch_server_page.dart';
import 'notch_sheets.dart';
import 'notch_style.dart';

/// Desktop Vigil (Windows and macOS): no app window. A strip lives at the top centre of the screen (in the
/// hardware notch on Macs that have one, a floating capsule elsewhere), always on top. Hover shows the legend,
/// a click (or Ctrl+Alt+V, or the tray icon) expands it into the fleet drawer; it collapses when the pointer
/// leaves or on Esc. Pairing, account and settings open as sheets inside the drawer. Design: the Vigil canvas
/// (Main, Desktop-States).
class DesktopNotchApp extends StatelessWidget {
  const DesktopNotchApp({super.key, required this.state, this.startupError});
  final AppState state;
  final String? startupError;

  @override
  Widget build(BuildContext context) => AppScope(
        state: state,
        child: MaterialApp(
          title: 'XDC Vigil',
          debugShowCheckedModeBanner: false,
          // The window is transparent outside the strip and the drawer.
          color: Colors.transparent,
          theme: vigilTheme().copyWith(scaffoldBackgroundColor: Colors.transparent, canvasColor: Colors.transparent),
          home: NotchShell(startupError: startupError),
        ),
      );
}

enum NotchView { closed, legend, drawer, server, sheet }

/// Short reason for a server's state, as the canvas writes it ("disco 86 %").
String reasonFor(AppState state, PairedServer s) {
  final h = state.healthOf(s);
  final sum = state.summaries[s.id];
  if (h == Health.unknown) {
    return state.offPrivateNetwork(s) ? 'fora da rede privada' : (state.errors.containsKey(s.id) ? 'sem contacto' : 'a ligar…');
  }
  if (sum == null) return 'sem dados';
  if (sum.alertsDanger > 0) return sum.alertsDanger == 1 ? '1 alerta crítico' : '${sum.alertsDanger} alertas críticos';
  if (sum.diskPercent >= 85) return 'disco ${sum.diskPercent.round()} %';
  if (sum.memory.percent >= 85) return 'memória ${sum.memory.percent.round()} %';
  if (sum.cpu >= 85) return 'CPU ${sum.cpu.round()} %';
  if (sum.alertsWarning > 0) return sum.alertsWarning == 1 ? '1 aviso' : '${sum.alertsWarning} avisos';
  return 'OK · ${sum.cpu.round()} % CPU';
}

class NotchShell extends StatefulWidget {
  const NotchShell({super.key, this.startupError});
  final String? startupError;

  @override
  State<NotchShell> createState() => _NotchShellState();
}

class _NotchShellState extends State<NotchShell> {
  NotchView _view = NotchView.closed;
  PairedServer? _selected;
  NotchSheetKind _sheet = NotchSheetKind.settings;
  bool _full = true;

  /// Hardware notch (macOS) or null: the capsule.
  Size? _notch;
  bool _notchKnown = false;

  final _stripKey = GlobalKey();
  final _legendKey = GlobalKey();
  final _panelKey = GlobalKey();
  final _searchFocus = FocusNode();
  final _shellFocus = FocusNode();
  List<RRect> _sentShapes = const [];

  Timer? _hoverTimer;
  Timer? _leaveTimer;
  Timer? _messageTimer;
  String? _message;
  String? _messageServer;
  Health _messageHealth = Health.ok;
  final Map<String, Health> _lastHealth = {};
  AppState? _state;

  bool get _hasNotch => _notch != null;

  @override
  void initState() {
    super.initState();
    // Re-measure after every rendered frame (window resize, animations, images): sent only when changed.
    WidgetsBinding.instance.addPersistentFrameCallback((_) {
      if (mounted) WidgetsBinding.instance.addPostFrameCallback((_) => _sendLayout());
    });
    DesktopWindow.notch().then((n) {
      if (!mounted) return;
      setState(() {
        _notch = n;
        _notchKnown = true;
      });
    });
    DesktopWindow.listen(onOpen: () => _open(focusSearch: true), onMenu: (item) {
      _openSheet(switch (item) {
        'add' => NotchSheetKind.add,
        'account' => NotchSheetKind.phone,
        _ => NotchSheetKind.settings,
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.read(context);
    if (!identical(s, _state)) {
      _state?.removeListener(_onFleet);
      _state = s..addListener(_onFleet);
    }
  }

  @override
  void dispose() {
    _state?.removeListener(_onFleet);
    _hoverTimer?.cancel();
    _leaveTimer?.cancel();
    _messageTimer?.cancel();
    _searchFocus.dispose();
    _shellFocus.dispose();
    super.dispose();
  }

  /// A server changed state: say why in the strip (canvas: warning for 4 s, critical until it is seen).
  void _onFleet() {
    final s = _state!;
    final online = s.visibleServers;
    if (_message != null && !online.any((server) => server.id == _messageServer)) {
      setState(() => _message = null);
    }
    for (final server in online) {
      final now = s.healthOf(server);
      final before = _lastHealth[server.id];
      _lastHealth[server.id] = now;
      final worse = before != null && now != before && now != Health.ok;
      if (worse || (before == null && now == Health.critical)) {
        _messageTimer?.cancel();
        setState(() {
          _message = '${server.name} · ${reasonFor(s, server)}';
          _messageServer = server.id;
          _messageHealth = now;
        });
        if (now != Health.critical) {
          _messageTimer = Timer(const Duration(seconds: 4), () => mounted ? setState(() => _message = null) : null);
        }
      }
    }
  }

  void _setView(NotchView v) {
    _leaveTimer?.cancel();
    _hoverTimer?.cancel();
    if (v == NotchView.drawer || v == NotchView.server) {
      // Opening the drawer counts as having seen a critical message.
      _message = null;
    }
    setState(() => _view = v);
  }

  void _open({bool focusSearch = false}) {
    _setView(NotchView.drawer);
    DesktopWindow.focus();
    if (focusSearch) WidgetsBinding.instance.addPostFrameCallback((_) => _searchFocus.requestFocus());
  }

  void _openSheet(NotchSheetKind kind) {
    _sheet = kind;
    _setView(NotchView.sheet);
    DesktopWindow.focus();
  }

  void _close() {
    _searchFocus.unfocus();
    _setView(NotchView.closed);
  }

  void _onEnter() {
    _leaveTimer?.cancel();
    if (_view == NotchView.closed) {
      _hoverTimer?.cancel();
      _hoverTimer = Timer(const Duration(milliseconds: 250), () {
        if (mounted && _view == NotchView.closed) _setView(NotchView.legend);
      });
    }
  }

  void _onExit() {
    _hoverTimer?.cancel();
    switch (_view) {
      case NotchView.legend:
        // The legend hangs 10 px under the strip: give the pointer time to cross the gap (re-entering cancels).
        _leaveTimer?.cancel();
        _leaveTimer = Timer(const Duration(milliseconds: 300), () {
          if (mounted && _view == NotchView.legend) _setView(NotchView.closed);
        });
      case NotchView.drawer || NotchView.server:
        // Collapse shortly after the pointer leaves, unless the user is typing in the search field.
        if (_searchFocus.hasFocus) return;
        _leaveTimer?.cancel();
        _leaveTimer = Timer(const Duration(milliseconds: 450), () => mounted ? _close() : null);
      case NotchView.sheet || NotchView.closed:
        // Sheets (pairing, account, settings) stay open until closed on purpose.
        break;
    }
  }

  void _toggle() => _view == NotchView.drawer || _view == NotchView.server || _view == NotchView.sheet ? _close() : _open();

  // ── window shape ────────────────────────────────────────────────────────────────────────────────────────

  RRect? _rectOf(GlobalKey key, double radius) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    final o = box.localToGlobal(Offset.zero);
    return RRect.fromRectAndRadius(o & box.size, Radius.circular(radius));
  }

  /// Keeps the native window's visible/clickable area equal to what is drawn (clicks elsewhere go through).
  void _sendLayout() {
    if (!mounted) return;
    final shapes = <RRect>[];
    void add(GlobalKey key, double radius, {bool squareTop = false}) {
      final r = _rectOf(key, radius);
      if (r == null) return;
      shapes.add(r);
      // A shape hanging from the top edge has square top corners: add its upper half as a plain rectangle.
      if (squareTop) shapes.add(RRect.fromRectAndRadius(Rect.fromLTWH(r.left, r.top, r.width, r.height / 2), Radius.zero));
    }

    if (_view == NotchView.closed || _view == NotchView.legend) {
      add(_stripKey, _hasNotch ? 18 : NotchSizes.capsuleHeight / 2, squareTop: _hasNotch);
      if (_view == NotchView.legend) add(_legendKey, 22);
    } else {
      add(_panelKey, _hasNotch ? 36 : 24, squareTop: _hasNotch);
    }
    if (_sameShapes(shapes, _sentShapes)) return;
    _sentShapes = shapes;
    DesktopWindow.layout(shapes);
  }

  static bool _sameShapes(List<RRect> a, List<RRect> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      final x = a[i], y = b[i];
      if ((x.left - y.left).abs() > 0.5 || (x.top - y.top).abs() > 0.5 || (x.width - y.width).abs() > 0.5 || (x.height - y.height).abs() > 0.5) {
        return false;
      }
    }
    return true;
  }

  // ── build ───────────────────────────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (!_notchKnown && DesktopWindow.supported) return const SizedBox.shrink();
    final open = _view == NotchView.drawer || _view == NotchView.server || _view == NotchView.sheet;
    return Focus(
      focusNode: _shellFocus,
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape && _view != NotchView.closed) {
          _close();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Material(
        type: MaterialType.transparency,
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: EdgeInsets.only(top: _hasNotch ? 0 : NotchSizes.capsuleTop),
            child: MouseRegion(
              onEnter: (_) => _onEnter(),
              onExit: (_) => _onExit(),
              child: open ? _panel(state) : _closedStrip(state),
            ),
          ),
        ),
      ),
    );
  }

  Widget _closedStrip(AppState state) => Column(mainAxisSize: MainAxisSize.min, children: [
        GestureDetector(
          key: _stripKey,
          behavior: HitTestBehavior.opaque,
          onTap: _toggle,
          onSecondaryTap: () => _openSheet(NotchSheetKind.settings),
          child: _hasNotch ? _notchBar(state, width: NotchSizes.notchWidth, open: false) : _capsule(state),
        ),
        if (_view == NotchView.legend) ...[
          const SizedBox(height: 10),
          GestureDetector(key: _legendKey, onTap: _open, child: _Legend(state: state)),
        ],
      ]);

  /// Glyphs: one per server, then one square per published site (canvas order).
  List<Widget> _glyphs(AppState state) {
    final sites = state.summaries.values.fold<int>(0, (n, s) => n + s.sitesPublished).clamp(0, 12);
    return [
      for (final s in state.visibleServers) NotchGlyph(state.healthOf(s)),
      if (sites > 0 && !_hasNotch) Container(width: 1, height: 14, margin: const EdgeInsets.symmetric(horizontal: 4), color: NotchColors.strong),
      for (var i = 0; i < sites; i++) const Padding(padding: EdgeInsets.symmetric(horizontal: 3), child: SiteGlyph()),
    ];
  }

  double _inContact(AppState s) =>
      s.servers.isEmpty ? 0 : s.servers.where((x) => s.healthOf(x) != Health.unknown).length / s.servers.length;

  Widget _messageText() => Text(
        _message!,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: _messageHealth == Health.critical ? FontWeight.w800 : FontWeight.w700,
          color: switch (_messageHealth) {
            Health.critical => VigilColors.critical,
            Health.warn => VigilColors.warn,
            _ => NotchColors.soft,
          },
        ),
      );

  Widget _empty() => const Row(mainAxisSize: MainAxisSize.min, children: [
        VigilMark(size: 16),
        SizedBox(width: 8),
        Text('Vigil · sem servidores', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: VigilColors.muted)),
      ]);

  /// Hardware notch (Macs with a notch): black bar from the top edge, the camera gap in the middle.
  Widget _notchBar(AppState state, {required double width, required bool open}) => Container(
        constraints: BoxConstraints(minWidth: width),
        height: _notch?.height ?? NotchSizes.notchHeight,
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF2C2418), Color(0xFF141718), VigilColors.background]),
          borderRadius: open ? null : const BorderRadius.vertical(bottom: Radius.circular(18)),
          boxShadow: _messageHealth == Health.critical && _message != null && !open
              ? const [BoxShadow(color: Color(0x4DF4AFA3), spreadRadius: 1)]
              : null,
        ),
        child: IntrinsicWidth(
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Padding(
              padding: const EdgeInsets.only(left: 18),
              child: state.servers.isEmpty ? _empty() : Row(mainAxisSize: MainAxisSize.min, children: _glyphs(state)),
            ),
            SizedBox(width: _notch?.width ?? NotchSizes.cameraGap),
            Padding(
              padding: const EdgeInsets.only(right: 18),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (_message != null && !open) ...[_messageText(), const SizedBox(width: 9)],
                FleetRing(_inContact(state)),
              ]),
            ),
          ]),
        ),
      );

  /// Capsule (Windows, Macs without a notch): floats 10 px below the top edge.
  Widget _capsule(AppState state) => Container(
        height: NotchSizes.capsuleHeight,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: NotchColors.black,
          borderRadius: BorderRadius.circular(NotchSizes.capsuleHeight / 2),
          border: Border.all(color: _messageHealth == Health.critical && _message != null ? const Color(0x80F4AFA3) : VigilColors.line),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (state.servers.isEmpty) _empty() else ..._glyphs(state),
          if (_message != null) ...[
            Container(width: 1, height: 14, margin: const EdgeInsets.symmetric(horizontal: 10), color: NotchColors.strong),
            _messageText(),
          ],
          const SizedBox(width: 10),
          FleetRing(_inContact(state)),
        ]),
      );

  Widget _panel(AppState state) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final radius = _hasNotch ? const BorderRadius.vertical(bottom: Radius.circular(36)) : BorderRadius.circular(24);
    final content = switch (_view) {
      NotchView.server when _selected != null => NotchServerPage(
          key: ValueKey(_selected!.id),
          server: _selected!,
          onBack: () => _setView(NotchView.drawer),
        ),
      NotchView.sheet => NotchSheet(kind: _sheet, onClose: () => _setView(NotchView.drawer), onQuit: DesktopWindow.quit),
      _ => FleetDrawer(
          full: _full,
          onFull: (v) => setState(() => _full = v),
          searchFocus: _searchFocus,
          startupError: widget.startupError,
          onServer: (s) {
            _selected = s;
            _setView(NotchView.server);
          },
          onSheet: _openSheet,
        ),
    };
    final panel = Container(
        key: _panelKey,
        width: NotchSizes.drawerWidth,
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF211E18), Color(0xFF141718), VigilColors.background]),
          borderRadius: radius,
          border: _hasNotch
              ? const Border(left: BorderSide(color: NotchColors.border), right: BorderSide(color: NotchColors.border), bottom: BorderSide(color: NotchColors.border))
              : Border.all(color: NotchColors.border),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // The strip stays at the top of the open drawer (square corners under a hardware notch).
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _close,
            onSecondaryTap: () => _openSheet(NotchSheetKind.settings),
            child: _hasNotch
                ? _notchBar(state, width: NotchSizes.drawerWidth, open: true)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Row(children: [
                      ..._glyphs(state),
                      const Spacer(),
                      Text(Platform.isWindows ? 'Ctrl Alt V' : '⌃⌥ V', style: const TextStyle(fontFamily: monoFamily, fontSize: 11, color: NotchColors.dim)),
                      const SizedBox(width: 10),
                      FleetRing(_inContact(state)),
                    ]),
                  ),
          ),
          AnimatedSwitcher(
            duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
            child: KeyedSubtree(key: ValueKey(_view), child: content),
          ),
        ]),
    );
    if (reduceMotion) return panel;
    return AnimatedSize(
      duration: notchAnimation,
      curve: notchCurve,
      alignment: Alignment.topCenter,
      child: panel,
    );
  }
}

/// Hover legend: every machine with its state (canvas §1.4).
class _Legend extends StatelessWidget {
  const _Legend({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) => Container(
        width: NotchSizes.legendWidth,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
        decoration: BoxDecoration(
          color: NotchColors.black,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: NotchColors.border),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (state.servers.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 9),
              child: Text('Ainda sem servidores. Clique para emparelhar o primeiro.', style: TextStyle(fontSize: 13, color: VigilColors.muted)),
            ),
          for (final s in state.visibleServers)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(children: [
                SizedBox(width: 16, child: Center(child: NotchGlyph(state.healthOf(s)))),
                const SizedBox(width: 12),
                SizedBox(
                  width: 140,
                  child: Text(s.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    reasonFor(state, s),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: state.healthOf(s) == Health.ok || state.healthOf(s) == Health.unknown ? VigilColors.muted : glyphColor(state.healthOf(s))),
                  ),
                ),
              ]),
            ),
          Container(
            padding: const EdgeInsets.only(top: 6),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: NotchColors.divider))),
            child: const Text('Clique para abrir · clique direito para Definições', style: TextStyle(fontSize: 11.5, color: NotchColors.dim)),
          ),
        ]),
      );
}
