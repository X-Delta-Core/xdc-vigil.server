// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:7a8293ce75f73a61 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
// Notification-area icon for Vigil on Windows. Owned by the runner's FlutterWindow.
//
// Channel `xdc.vigil/tray`:
//   update {"tooltip": String, "alert": bool}  -> refreshes the tooltip (and a balloon when alert flips on)
// Clicking the icon sends `open` to Flutter, which expands the strip into the fleet drawer. Right-click shows
// a menu: Abrir a frota, Adicionar servidor (código), Ligar telemóvel, Definições (sent as `menu` with "add",
// "account" or "settings") and Sair do Vigil (closes the window).
#ifndef VIGIL_TRAY_H_
#define VIGIL_TRAY_H_

// windows.h must come before shellapi.h.
#include <windows.h>
#include <shellapi.h>

#include <flutter/binary_messenger.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <memory>
#include <string>

class VigilTray {
 public:
  static constexpr UINT kCallbackMessage = WM_APP + 0x5647;  // 'VG'

  VigilTray(HWND window, flutter::BinaryMessenger* messenger);
  ~VigilTray();

  VigilTray(const VigilTray&) = delete;
  VigilTray& operator=(const VigilTray&) = delete;

  // Call from the window procedure; returns true when the message was handled.
  bool HandleMessage(UINT message, WPARAM wparam, LPARAM lparam);

 private:
  void SetTooltip(const std::wstring& text);
  void ShowMenu();

  HWND window_;
  NOTIFYICONDATAW data_{};
  bool alert_ = false;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
};

#endif  // VIGIL_TRAY_H_
