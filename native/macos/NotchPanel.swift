// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:6327d2f8dc99768d - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
import AppKit
import FlutterMacOS
import SwiftUI

/// Notch strip for macOS: a borderless, non-activating NSPanel above the menu bar, centred on the camera
/// housing, showing one glyph per machine. On screens without a notch it becomes a black capsule.
///
/// Fed by the Flutter app through the `xdc.vigil/notch` channel:
///   update  -> [{"name": String, "health": "ok|warn|critical|unknown"}]
///   hide / show
/// Clicking the strip sends `open` back so Flutter can show the fleet drawer.
final class NotchController: NSObject {
    static let shared = NotchController()

    private var panel: NSPanel?
    private var channel: FlutterMethodChannel?
    private let model = NotchModel()

    func attach(to messenger: FlutterBinaryMessenger) {
        let channel = FlutterMethodChannel(name: "xdc.vigil/notch", binaryMessenger: messenger)
        channel.setMethodCallHandler { [weak self] call, result in
            guard let self else { return result(nil) }
            switch call.method {
            case "update":
                let items = (call.arguments as? [[String: Any]]) ?? []
                self.model.glyphs = items.prefix(24).map {
                    NotchGlyph(name: ($0["name"] as? String) ?? "", health: NotchHealth(rawValue: ($0["health"] as? String) ?? "") ?? .unknown)
                }
                self.show()
                result(nil)
            case "hide":
                self.panel?.orderOut(nil)
                result(nil)
            case "show":
                self.show()
                result(nil)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
        self.channel = channel
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    @objc private func screensChanged() {
        if let panel, panel.isVisible { position(panel) }
    }

    private func show() {
        let panel = self.panel ?? makePanel()
        self.panel = panel
        position(panel)
        panel.orderFrontRegardless()
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isFloatingPanel = true
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        let view = NotchStrip(model: model) { [weak self] in self?.channel?.invokeMethod("open", arguments: nil) }
        panel.contentView = NSHostingView(rootView: view)
        return panel
    }

    /// Wraps the notch: the strip extends to both sides of the camera housing.
    private func position(_ panel: NSPanel) {
        guard let screen = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) ?? NSScreen.main else { return }
        let frame = screen.frame
        let notchHeight = screen.safeAreaInsets.top
        let hasNotch = notchHeight > 0
        var notchWidth: CGFloat = 0
        if hasNotch, let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            notchWidth = frame.width - left.width - right.width
        }
        let height = hasNotch ? notchHeight : 32
        let width = hasNotch ? notchWidth + 220 : 260
        let y = hasNotch ? frame.maxY - height : frame.maxY - height - 6
        model.hasNotch = hasNotch
        model.notchWidth = notchWidth
        panel.setFrame(NSRect(x: frame.midX - width / 2, y: y, width: width, height: height), display: true)
    }
}

enum NotchHealth: String {
    case ok, warn, critical, unknown
    var color: Color {
        switch self {
        case .ok: return Color(red: 0x8C / 255, green: 0x96 / 255, blue: 0x99 / 255) // all fine stays grey
        case .warn: return Color(red: 0xE7 / 255, green: 0xB7 / 255, blue: 0x5F / 255)
        case .critical: return Color(red: 0xF4 / 255, green: 0xAF / 255, blue: 0xA3 / 255)
        case .unknown: return Color(red: 0x8C / 255, green: 0x96 / 255, blue: 0x99 / 255)
        }
    }
}

struct NotchGlyph: Identifiable {
    let id = UUID()
    let name: String
    let health: NotchHealth
}

final class NotchModel: ObservableObject {
    @Published var glyphs: [NotchGlyph] = []
    @Published var hasNotch = false
    @Published var notchWidth: CGFloat = 0
}

struct NotchStrip: View {
    @ObservedObject var model: NotchModel
    let onOpen: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        HStack(spacing: 0) {
            HStack(spacing: 6) {
                ForEach(model.glyphs) { g in
                    Group {
                        if g.health == .unknown {
                            Circle().stroke(g.health.color, lineWidth: 1.2)
                        } else {
                            Circle().fill(g.health.color)
                        }
                    }
                    .frame(width: 7, height: 7)
                    .opacity(g.health == .critical && pulse && !reduceMotion ? 0.45 : 1)
                    .help(g.name)
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.trailing, 10)
            Color.clear.frame(width: model.hasNotch ? model.notchWidth : 0)
            HStack {
                Circle()
                    .trim(from: 0, to: 0.97)
                    .stroke(Color(red: 0xDF / 255, green: 0xBD / 255, blue: 0x72 / 255), lineWidth: 1.6)
                    .frame(width: 11, height: 11)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 10)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 12, bottomTrailingRadius: 12))
        .contentShape(Rectangle())
        .onTapGesture(perform: onOpen)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}
