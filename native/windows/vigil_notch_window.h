// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:47fe4452db13a2dd - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
// The Vigil desktop surface on Windows: the runner's window becomes a borderless, always-on-top strip at the top
// centre of the primary display (the capsule from the design canvas), which expands into the fleet drawer.
//
// Channel `xdc.vigil/window` (Flutter -> native):
//   layout {"width", "height", "top", "shapes": [[x, y, w, h, radius], ...]}   logical pixels
//       Places the window (width x height) centred at the top of the primary display, `top` below its edge, and
//       limits what is drawn and clickable to the union of the rounded `shapes` (clicks elsewhere go through).
//   display -> {"width", "height", "scale"}     primary display, logical pixels
//   focus                                        brings the strip to the foreground (keyboard input)
//   autostart {"enabled": bool} / autostart -> bool    "Iniciar com o Windows" (HKCU Run key)
//   quit
// Native -> Flutter on the same channel: `hotkey` (Ctrl+Alt+V).
#ifndef VIGIL_NOTCH_WINDOW_H_
#define VIGIL_NOTCH_WINDOW_H_

#include <flutter/binary_messenger.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <windows.h>

#include <memory>

class VigilNotchWindow {
 public:
  static constexpr int kHotkeyId = 0x5647;  // 'VG'
  static constexpr UINT kRelayoutMessage = WM_APP + 0x5648;

  VigilNotchWindow(HWND window, flutter::BinaryMessenger* messenger);
  ~VigilNotchWindow();

  VigilNotchWindow(const VigilNotchWindow&) = delete;
  VigilNotchWindow& operator=(const VigilNotchWindow&) = delete;

  // Call from the window procedure; returns true when the message was handled.
  bool HandleMessage(UINT message, WPARAM wparam, LPARAM lparam);

 private:
  void Layout(const flutter::EncodableMap& args);

  HWND window_;
  // Last layout from Flutter, re-applied when displays change (resolution, scaling, primary display).
  flutter::EncodableMap last_layout_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
};

#endif  // VIGIL_NOTCH_WINDOW_H_
