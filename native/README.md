# Native desktop surfaces

On the desktop Vigil is not an app window. It is a strip at the top centre of the screen (in the camera notch
on Macs that have one, a floating capsule on Windows and on Macs without a notch), always on top and always
present while Vigil runs. Hover shows the legend, a click, Ctrl+Alt+V (⌃⌥V on macOS) or the tray / menu-bar icon
expands it into the fleet drawer, and it collapses when the pointer leaves or on Esc. The strip, legend, drawer,
server page and sheets are Flutter (`app/lib/desktop`); this folder and the runners make the window behave
like that. Design: the Vigil canvas (boards Main and Desktop-States).

## Windows (`windows/`, wired into `app/windows/runner`)

- `vigil_notch_window.{h,cpp}`: the runner's window is a borderless `WS_POPUP` tool window (no taskbar
  button) that stays topmost at the top centre of the primary display.
  - Flutter sends `layout` on `xdc.vigil/window` with the shapes it draws. The window region is set to their
    union, so only the capsule, legend or drawer is visible and clickable; clicks anywhere else go to the apps
    underneath.
  - DPI comes from the primary monitor (`GetDpiForMonitor`). Transparency (anti-aliased corners) uses DWM.
  - It registers Ctrl+Alt+V and keeps the opt-in "Iniciar com o Windows" entry in the HKCU `Run` key.
- `vigil_tray.{h,cpp}`: notification-area icon. A click opens the drawer. The right-click menu has Abrir a
  frota, Adicionar servidor (código), Ligar telemóvel, Definições and Sair do Vigil. The tooltip carries the fleet
  sentence, and a generic balloon appears on a critical alert (no server names).
- Wiring: `app/windows/runner/CMakeLists.txt` compiles both files; `flutter_window.cpp` creates them after the
  plugins are registered and gives them the window messages first; `win32_window.cpp` creates the window with
  `WS_POPUP`, `WS_EX_TOOLWINDOW | WS_EX_TOPMOST`.

## macOS (`app/macos/Runner/MainFlutterWindow.swift`)

The Flutter window itself is the notch panel, with the same window settings as the reference notch apps:
borderless, transparent, level above the menu bar, on every Space and in full-screen spaces, no Dock icon
(`LSUIElement` in `Info.plist`).

- `display` reports the hardware notch (`auxiliaryTopLeftArea` / `auxiliaryTopRightArea`), so Flutter draws the
  440 x 34 notch bar with the camera gap; without a notch it draws the capsule.
- Clicks outside the drawn shapes pass through: `ignoresMouseEvents` follows the pointer.
- Also: a menu-bar item with the same menu as the Windows tray, ⌃⌥V through Carbon `RegisterEventHotKey`, and
  "Abrir o Vigil ao iniciar sessão" through `SMAppService` (macOS 13+).

`macos/NotchPanel.swift` is the earlier standalone NSPanel prototype (glyph strip only). It is no longer wired in:
the Flutter window replaces it so the strip and the drawer are one surface. It is kept for its `StateMark`
reference shapes, which the Flutter glyphs (`app/lib/desktop/notch_style.dart`) follow.

**Status:** the Windows side is built and running on Windows 10 and 11 (CI on `windows-2022`). The macOS side is
built by CI on GitHub macOS runners but has not been run or tested on a real Mac.
