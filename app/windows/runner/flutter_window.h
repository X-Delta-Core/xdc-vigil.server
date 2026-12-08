// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:abe81ebcab7cb3b6 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>

#include <memory>

#include "vigil_notch_window.h"
#include "vigil_tray.h"
#include "win32_window.h"

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  // native/windows: the strip at the top of the screen and the notification-area icon.
  std::unique_ptr<VigilNotchWindow> notch_;
  std::unique_ptr<VigilTray> tray_;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
