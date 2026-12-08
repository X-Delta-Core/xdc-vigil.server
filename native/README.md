# Native desktop surfaces

Platform code hosted by the Flutter runners in `app/macos` and `app/windows`. The Flutter side
(`app/lib/platform/native_bridge.dart`) already sends updates and ignores the channels until they exist.

## macOS notch panel (`macos/NotchPanel.swift`)

Borderless non-activating `NSPanel` above the menu bar, wrapped around the camera housing
(`NSScreen.auxiliaryTopLeftArea` / `auxiliaryTopRightArea`); a black capsule on screens without a notch.
Requires macOS 14 (`UnevenRoundedRectangle`).

To wire it in (Xcode):

1. Open `app/macos/Runner.xcworkspace`, drag `native/macos/NotchPanel.swift` into the Runner group
   (Create folder references off, "Add to target: Runner" on, do not copy).
2. In `app/macos/Runner/MainFlutterWindow.swift`, after `RegisterGeneratedPlugins(...)`:
   ```swift
   NotchController.shared.attach(to: flutterViewController.engine.binaryMessenger)
   ```

Channel `xdc.vigil/notch`: `update` with `[{"name", "health", "kind"}]`, `show`, `hide`; native sends `open` on click.
Each machine is drawn as an 18 pt round photo (`kind` selects the Flutter asset `assets/servers/<kind>.jpg`,
read from `App.framework/Resources/flutter_assets`) with a ring in its health colour.

## Windows tray (`windows/vigil_tray.h`, `windows/vigil_tray.cpp`)

Notification-area icon with the fleet sentence as tooltip and a generic balloon on critical alerts
(no server names by default). To wire it in:

1. Add `"../../../native/windows/vigil_tray.cpp"` to `add_executable` in `app/windows/runner/CMakeLists.txt`
   and `"../../../native/windows"` to its include directories.
2. In `app/windows/runner/flutter_window.h` add a `std::unique_ptr<VigilTray> tray_;` member; create it in
   `FlutterWindow::OnCreate()` after the plugins are registered:
   ```cpp
   tray_ = std::make_unique<VigilTray>(GetHandle(), flutter_controller_->engine()->messenger());
   ```
3. At the top of `FlutterWindow::MessageHandler`: `if (tray_ && tray_->HandleMessage(message, wparam, lparam)) return 0;`

Channel `xdc.vigil/tray`: `update` with `{"tooltip", "alert"}`; native sends `open` on click.

## Status

Written against the AppKit/SwiftUI and Win32/Flutter Windows embedding APIs but **not compiled yet**:
neither is wired into the runners and this repository has not been built on macOS or with Visual Studio.
