// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:5a014aa5e759012a - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import Carbon.HIToolbox
import Cocoa
import FlutterMacOS
import ServiceManagement

/// Vigil on macOS is not a normal window: this window is the notch strip and its drawer (drawn by Flutter,
/// lib/desktop). It is borderless, transparent, above the menu bar on every Space, has no Dock icon
/// (LSUIElement in Info.plist) and lets clicks outside the drawn shapes through to the apps below.
///
/// Channel `xdc.vigil/window` (same contract as native/windows/vigil_notch_window.cpp):
///   layout {"width", "height", "top", "shapes": [[x, y, w, h, radius], ...]}  points, window coordinates
///   display -> {"notchWidth", "notchHeight"}   hardware notch of the main display (0 without one)
///   focus, quit, autostart {"enabled"} -> Bool
/// Native -> Flutter: `hotkey` (Control-Option-V) on that channel; `open` / `menu` on `xdc.vigil/tray`
/// from the menu-bar item.
class MainFlutterWindow: NSWindow {
  private var channel: FlutterMethodChannel?
  private var tray: FlutterMethodChannel?
  private var shapes: [NSRect] = []
  private var monitors: [Any] = []
  private var statusItem: NSStatusItem?
  private var hotKey: EventHotKeyRef?

  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { false }

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    flutterViewController.backgroundColor = .clear
    self.contentViewController = flutterViewController

    styleMask = [.borderless]
    isOpaque = false
    backgroundColor = .clear
    hasShadow = false
    level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
    collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
    isMovable = false
    ignoresMouseEvents = true  // until Flutter sends the first layout

    RegisterGeneratedPlugins(registry: flutterViewController)
    let messenger = flutterViewController.engine.binaryMessenger
    channel = FlutterMethodChannel(name: "xdc.vigil/window", binaryMessenger: messenger)
    tray = FlutterMethodChannel(name: "xdc.vigil/tray", binaryMessenger: messenger)
    channel?.setMethodCallHandler { [weak self] call, result in self?.handle(call, result) }

    installMouseTracking()
    installStatusItem()
    installHotKey()
    NotificationCenter.default.addObserver(self, selector: #selector(screensChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)

    super.awakeFromNib()
  }

  // MARK: Flutter calls

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "layout":
      layout(args ?? [:])
      result(nil)
    case "display":
      let (w, h) = notchSize()
      result(["notchWidth": w, "notchHeight": h])
    case "focus":
      NSApp.activate(ignoringOtherApps: true)
      makeKeyAndOrderFront(nil)
      result(nil)
    case "quit":
      result(nil)
      NSApp.terminate(nil)
    case "autostart":
      result(autostart(args?["enabled"] as? Bool))
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private var lastLayout: [String: Any] = [:]

  /// The window sits centred at the top of the main display; only the shapes are visible and clickable.
  private func layout(_ args: [String: Any]) {
    lastLayout = args
    guard let screen = NSScreen.screens.first else { return }
    let w = (args["width"] as? NSNumber)?.doubleValue ?? 1000
    let h = (args["height"] as? NSNumber)?.doubleValue ?? 880
    let top = (args["top"] as? NSNumber)?.doubleValue ?? 0
    let f = screen.frame
    setFrame(NSRect(x: f.midX - w / 2, y: f.maxY - top - h, width: w, height: h), display: true)
    // Flutter's coordinates have the origin at the top left; the window's at the bottom left.
    shapes = ((args["shapes"] as? [[NSNumber]]) ?? []).compactMap { s in
      guard s.count >= 4 else { return nil }
      return NSRect(x: s[0].doubleValue, y: h - s[1].doubleValue - s[3].doubleValue, width: s[2].doubleValue, height: s[3].doubleValue)
    }
    orderFrontRegardless()
    updateMouseThrough()
  }

  @objc private func screensChanged() {
    if !lastLayout.isEmpty { layout(lastLayout) }
  }

  /// Hardware notch of the main display, or (0, 0).
  private func notchSize() -> (Double, Double) {
    // safeAreaInsets and the auxiliary top areas exist from macOS 12 (the first Macs with a notch); older systems
    // have no notch, so they get the capsule.
    guard #available(macOS 12.0, *) else { return (0, 0) }
    guard let screen = NSScreen.screens.first, screen.safeAreaInsets.top > 0,
          let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea else { return (0, 0) }
    return (Double(screen.frame.width - left.width - right.width), Double(screen.safeAreaInsets.top))
  }

  // MARK: Click-through outside the drawn shapes

  private func installMouseTracking() {
    let update: (NSEvent) -> Void = { [weak self] _ in self?.updateMouseThrough() }
    if let g = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged], handler: update) { monitors.append(g) }
    if let l = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged], handler: { [weak self] e in
      self?.updateMouseThrough()
      return e
    }) { monitors.append(l) }
    acceptsMouseMovedEvents = true
  }

  private func updateMouseThrough() {
    let p = mouseLocationOutsideOfEventStream
    ignoresMouseEvents = !shapes.contains { $0.contains(p) }
  }

  // MARK: Menu bar item (Settings, Add server, account, Quit)

  private func installStatusItem() {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    if let button = item.button {
      // Flutter assets live inside App.framework in the app bundle.
      let mark = NSImage(contentsOf: Bundle.main.bundleURL.appendingPathComponent(
        "Contents/Frameworks/App.framework/Resources/flutter_assets/assets/brand/vigil-mark.png"))
      mark?.size = NSSize(width: 18, height: 18)
      button.image = mark
      button.toolTip = "Vigil"
    }
    let menu = NSMenu()
    func add(_ title: String, _ action: Selector, _ key: String = "") {
      let i = NSMenuItem(title: title, action: action, keyEquivalent: key)
      i.target = self
      menu.addItem(i)
    }
    add("Abrir a frota", #selector(menuOpen), "o")
    add("Adicionar servidor (código)", #selector(menuAdd))
    add("Conta Vigil", #selector(menuAccount))
    add("Definições…", #selector(menuSettings), ",")
    menu.addItem(.separator())
    add("Sair do Vigil", #selector(menuQuit), "q")
    item.menu = menu
    statusItem = item
  }

  @objc private func menuOpen() { activateAndSend("open", nil) }
  @objc private func menuAdd() { activateAndSend("menu", "add") }
  @objc private func menuAccount() { activateAndSend("menu", "account") }
  @objc private func menuSettings() { activateAndSend("menu", "settings") }
  @objc private func menuQuit() { NSApp.terminate(nil) }

  private func activateAndSend(_ method: String, _ arg: String?) {
    NSApp.activate(ignoringOtherApps: true)
    makeKeyAndOrderFront(nil)
    tray?.invokeMethod(method, arguments: arg)
  }

  // MARK: Control-Option-V

  private func installHotKey() {
    var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    let me = Unmanaged.passUnretained(self).toOpaque()
    InstallEventHandler(GetApplicationEventTarget(), { _, _, user in
      guard let user else { return noErr }
      let window = Unmanaged<MainFlutterWindow>.fromOpaque(user).takeUnretainedValue()
      DispatchQueue.main.async {
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        window.channel?.invokeMethod("hotkey", arguments: nil)
      }
      return noErr
    }, 1, &spec, me, nil)
    let id = EventHotKeyID(signature: OSType(0x5647_4C00), id: 1)  // 'VGL'
    RegisterEventHotKey(UInt32(kVK_ANSI_V), UInt32(controlKey | optionKey), id, GetApplicationEventTarget(), 0, &hotKey)
  }

  // MARK: Open at login (opt-in)

  private func autostart(_ enabled: Bool?) -> Bool {
    guard #available(macOS 13.0, *) else { return false }
    let service = SMAppService.mainApp
    if let enabled {
      do {
        if enabled { try service.register() } else { try service.unregister() }
      } catch {
        // Reported back as the current state below.
      }
    }
    return service.status == .enabled
  }
}
