// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:c3a63d522dd15861 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../core/models.dart';
import '../theme.dart';
import '../ui/glass.dart';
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
        // "Pausar alertas": the capsule stays quiet (Keel keeps recording; the numbers stay on screen).
        if (s.alertsPaused) continue;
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

  bool _stripFocused = false;

  Widget _closedStrip(AppState state) => Column(mainAxisSize: MainAxisSize.min, children: [
        // Keyboard: Tab reaches the capsule (the island opens), Enter or Space opens the panel, Esc closes.
        Focus(
          onFocusChange: (focused) {
            setState(() => _stripFocused = focused);
            if (focused && _view == NotchView.closed) _setView(NotchView.legend);
          },
          onKeyEvent: (node, event) {
            if (event is KeyDownEvent && (event.logicalKey == LogicalKeyboardKey.enter || event.logicalKey == LogicalKeyboardKey.space)) {
              _toggle();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: Semantics(
            button: true,
            focusable: true,
            label: 'Vigil: ${state.fleetSentence()}. ${state.alertsPaused ? 'Alertas em pausa. ' : ''}Abrir o painel',
            child: GestureDetector(
              key: _stripKey,
              behavior: HitTestBehavior.opaque,
              onTap: _toggle,
              onSecondaryTap: () => _openSheet(NotchSheetKind.settings),
              child: _hasNotch ? _notchBar(state, width: NotchSizes.notchWidth, open: false) : _capsule(state),
            ),
          ),
        ),
        if (_view == NotchView.legend) ...[
          const SizedBox(height: 10),
          _Pop(
            key: _legendKey,
            child: _Island(
              state: state,
              onOpen: _open,
              onRefresh: state.refresh,
              onPause: () => state.alertsPaused ? state.resumeAlerts() : state.pauseAlerts(),
            ),
          ),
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
              child: state.servers.isEmpty
                  ? _empty()
                  : Row(mainAxisSize: MainAxisSize.min, children: [const VigilMark(size: 18), const SizedBox(width: 10), ..._glyphs(state)]),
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

  /// Capsule (Windows, Macs without a notch): a glass pill 10 px below the top edge. Left to right: the Vigil
  /// logo, the status ring (coloured by the fleet's worst state), the summary, then one glyph per server.
  Widget _capsule(AppState state) {
    final worst = worstHealth(state);
    final ringColour = state.servers.isEmpty ? VigilColors.muted : glyphColorFor(worst);
    final alert = _messageHealth == Health.critical && _message != null;
    final hovered = _view == NotchView.legend;
    return AnimatedContainer(
      duration: reducedMotion(context) ? Duration.zero : const Duration(milliseconds: 360),
      curve: const SpringCurve(damping: 24),
      height: NotchSizes.capsuleHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(NotchSizes.capsuleHeight / 2),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: hovered ? .5 : .35), blurRadius: hovered ? 26 : 16, offset: const Offset(0, 6)),
          if (alert) const BoxShadow(color: Color(0x40F4AFA3), blurRadius: 14),
        ],
      ),
      child: GlassSurface(
        radius: NotchSizes.capsuleHeight / 2,
        shadow: false,
        blur: 0,
        base: const Color(0xEB0B0E10),
        child: Container(
          height: NotchSizes.capsuleHeight,
          padding: const EdgeInsets.fromLTRB(12, 0, 16, 0),
          decoration: _stripFocused ? BoxDecoration(borderRadius: BorderRadius.circular(NotchSizes.capsuleHeight / 2), border: Border.all(color: VigilColors.gold, width: 2)) : null,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const VigilMark(size: 22),
            const SizedBox(width: 10),
            FleetRing(_inContact(state), size: 16, colour: ringColour),
            const SizedBox(width: 8),
            if (state.servers.isEmpty)
              const Text('Sem servidores', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: VigilColors.muted))
            else
              Text(
                _message ?? capsuleSummary(state),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _message != null ? (_messageHealth == Health.critical ? VigilColors.critical : VigilColors.warn) : NotchColors.soft,
                ),
              ),
            if (state.alertsPaused) ...[
              const SizedBox(width: 8),
              const Icon(Icons.notifications_paused_rounded, size: 14, color: VigilColors.muted),
            ],
            if (state.servers.isNotEmpty) ...[
              Container(width: 1, height: 14, margin: const EdgeInsets.symmetric(horizontal: 10), color: NotchColors.strong),
              ..._glyphs(state),
            ],
          ]),
        ),
      ),
    );
  }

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
        // Dark glass: a near-opaque graphite base (the window floats over any wallpaper), a soft sheen from the
        // top-left and a specular edge.
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment(.2, -.3), colors: [Color(0x14FFFFFF), Color(0x00FFFFFF)]),
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xF5221F19), Color(0xF5141718), Color(0xF50A0D0E)]),
          borderRadius: radius,
          boxShadow: _hasNotch ? null : const [BoxShadow(color: Color(0x80000000), blurRadius: 30, offset: Offset(0, 10))],
          border: _hasNotch
              ? const Border(left: BorderSide(color: NotchColors.border), right: BorderSide(color: NotchColors.border), bottom: BorderSide(color: NotchColors.border))
              : Border.all(color: const Color(0x33FFFFFF)),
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
                      const VigilMark(size: 24),
                      const SizedBox(width: 12),
                      ..._glyphs(state),
                      const Spacer(),
                      if (state.alertsPaused) ...[
                        const Icon(Icons.notifications_paused_rounded, size: 15, color: VigilColors.muted),
                        const SizedBox(width: 10),
                      ],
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

/// The worst state in the fleet (critical > warning > no contact > ok).
Health worstHealth(AppState s) {
  if (s.servers.any((x) => s.healthOf(x) == Health.critical)) return Health.critical;
  if (s.servers.any((x) => s.healthOf(x) == Health.warn)) return Health.warn;
  if (s.servers.any((x) => s.healthOf(x) == Health.unknown)) return Health.unknown;
  return Health.ok;
}

/// Colour of the capsule's status ring: green when all is well, then amber, coral, grey.
Color glyphColorFor(Health h) => switch (h) {
      Health.ok => VigilColors.ok,
      Health.warn => VigilColors.warn,
      Health.critical => VigilColors.critical,
      Health.unknown => VigilColors.muted,
    };

/// A few words for the capsule ("4 máquinas OK", "api precisa de si", "2 precisam de si").
String capsuleSummary(AppState s) {
  final attention = s.servers.where((x) => s.healthOf(x) == Health.critical || s.healthOf(x) == Health.warn).toList();
  final silent = s.servers.where((x) => s.healthOf(x) == Health.unknown).length;
  if (attention.length == 1) return '${attention.first.name} precisa de si';
  if (attention.length > 1) return '${attention.length} precisam de si';
  if (silent > 0) return '$silent sem contacto';
  final n = s.servers.length;
  return '$n ${n == 1 ? 'máquina' : 'máquinas'} OK';
}

/// Springs a child in from the capsule (scale from the top centre, fade). No motion with reduced motion.
class _Pop extends StatelessWidget {
  const _Pop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reducedMotion(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: const SpringCurve(damping: 22),
      child: child,
      builder: (context, v, child) => Opacity(
        opacity: v.clamp(0, 1),
        child: Transform.scale(scale: .86 + .14 * v, alignment: Alignment.topCenter, child: child),
      ),
    );
  }
}

/// Hover island under the capsule: the fleet in one sentence, the key numbers, what needs attention, and the
/// quick actions (open the app, pause alerts, refresh).
class _Island extends StatelessWidget {
  const _Island({required this.state, required this.onOpen, required this.onRefresh, required this.onPause});
  final AppState state;
  final VoidCallback onOpen;
  final VoidCallback onRefresh;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final sums = state.summaries.values.toList();
    final attention = [for (final s in state.visibleServers) if (state.healthOf(s) == Health.critical || state.healthOf(s) == Health.warn) s];
    final cpu = sums.isEmpty ? null : sums.fold<double>(0, (n, s) => n + s.cpu) / sums.length;
    final ram = sums.isEmpty ? null : sums.fold<double>(0, (n, s) => n + s.memory.percent) / sums.length;
    final fullest = sums.isEmpty ? null : sums.reduce((a, b) => a.diskPercent >= b.diskPercent ? a : b);
    final alerts = sums.fold<int>(0, (n, s) => n + s.alerts);
    final worst = worstHealth(state);
    Widget metric(String label, String value, {bool hot = false}) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(color: const Color(0x14FFFFFF), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0x1AFFFFFF))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(fontSize: 10.5, letterSpacing: 1, fontWeight: FontWeight.w700, color: VigilColors.muted)),
              const SizedBox(height: 3),
              Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: hot ? VigilColors.warn : VigilColors.text)),
            ]),
          ),
        );
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onOpen,
      child: Container(
        width: NotchSizes.legendWidth,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 30, offset: Offset(0, 10))],
        ),
        child: GlassSurface(
          radius: 28,
          shadow: false,
          blur: 0,
          base: const Color(0xF2090C0E),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const VigilMark(size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  state.servers.isEmpty ? 'Ainda sem servidores. Clique para emparelhar o primeiro.' : state.fleetSentence(),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, height: 1.25),
                ),
              ),
              if (state.servers.isNotEmpty) FleetRing(1, size: 18, colour: glyphColorFor(worst)),
            ]),
            if (state.servers.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(children: [
                metric('CPU MÉDIA', cpu == null ? '—' : '${cpu.round()} %', hot: (cpu ?? 0) >= 85),
                const SizedBox(width: 8),
                metric('MEMÓRIA', ram == null ? '—' : '${ram.round()} %', hot: (ram ?? 0) >= 85),
                const SizedBox(width: 8),
                metric('DISCO MÁX.', fullest == null ? '—' : '${fullest.diskPercent.round()} %', hot: (fullest?.diskPercent ?? 0) >= 85),
                const SizedBox(width: 8),
                metric('ALERTAS', '$alerts', hot: alerts > 0),
              ]),
            ],
            if (attention.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final s in attention.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [
                    SizedBox(width: 16, child: Center(child: NotchGlyph(state.healthOf(s)))),
                    const SizedBox(width: 10),
                    Flexible(flex: 2, child: Text(s.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 3,
                      child: Text(reasonFor(state, s), overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: glyphColor(state.healthOf(s)))),
                    ),
                  ]),
                ),
              if (attention.length > 3) Text('+ ${attention.length - 3} no painel', style: const TextStyle(fontSize: 12, color: NotchColors.dim)),
            ],
            const SizedBox(height: 12),
            Row(children: [
              Expanded(flex: 3, child: GlassButton(label: 'Abrir', icon: Icons.open_in_full_rounded, compact: true, primary: true, onTap: onOpen)),
              const SizedBox(width: 8),
              Expanded(flex: 4, child: GlassButton(label: state.alertsPaused ? 'Retomar' : 'Pausar alertas', icon: state.alertsPaused ? Icons.notifications_active_outlined : Icons.notifications_paused_outlined, compact: true, onTap: onPause)),
              const SizedBox(width: 8),
              Expanded(flex: 3, child: GlassButton(label: 'Atualizar', icon: Icons.refresh_rounded, compact: true, busy: state.refreshing, onTap: onRefresh)),
            ]),
            const SizedBox(height: 8),
            ListenableBuilder(
              listenable: state.updater,
              builder: (context, _) {
                final offer = state.updater.offer;
                final update = offer != null;
                return Text(
                  update
                      ? 'Vigil ${offer.version} disponível${offer.signed ? '' : ' (sem assinatura)'} · Definições › Atualizações'
                      : state.alertsPaused
                          ? 'Alertas em pausa na cápsula até ${TimeOfDay.fromDateTime(state.alertsPausedUntil!).format(context)} · o Keel continua a registar'
                          : 'Clique para abrir · clique direito para Definições',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: update ? VigilColors.gold : NotchColors.dim, fontWeight: update ? FontWeight.w700 : FontWeight.w400),
                );
              },
            ),
          ]),
        ),
      ),
    );
  }
}