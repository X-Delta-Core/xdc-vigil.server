// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:2e709c1f80d4b4c4 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
#include "vigil_notch_window.h"

#include <dwmapi.h>
#include <shellscalingapi.h>

#include <cmath>
#include <string>
#include <variant>
#include <vector>

#pragma comment(lib, "Shcore.lib")

namespace {

constexpr wchar_t kRunKey[] = L"Software\\Microsoft\\Windows\\CurrentVersion\\Run";
constexpr wchar_t kRunValue[] = L"XDC Vigil";

double Number(const flutter::EncodableValue& v) {
  if (const auto* d = std::get_if<double>(&v)) return *d;
  if (const auto* i = std::get_if<int32_t>(&v)) return *i;
  if (const auto* l = std::get_if<int64_t>(&v)) return static_cast<double>(*l);
  return 0;
}

double Arg(const flutter::EncodableMap& args, const char* key) {
  auto it = args.find(flutter::EncodableValue(key));
  return it == args.end() ? 0 : Number(it->second);
}

// Primary display: its full rectangle (physical pixels) and scale factor.
void PrimaryDisplay(RECT* rect, double* scale) {
  HMONITOR monitor = MonitorFromPoint(POINT{0, 0}, MONITOR_DEFAULTTOPRIMARY);
  MONITORINFO info{sizeof(info)};
  GetMonitorInfo(monitor, &info);
  *rect = info.rcMonitor;
  UINT dpi_x = 96, dpi_y = 96;
  if (FAILED(GetDpiForMonitor(monitor, MDT_EFFECTIVE_DPI, &dpi_x, &dpi_y))) dpi_x = 96;
  *scale = dpi_x / 96.0;
}

// Lets the transparent parts of the Flutter surface show the desktop (anti-aliased rounded corners). The
// window region (SetWindowRgn) still decides what is clickable, so this is cosmetic if a system ignores it.
void EnableTransparency(HWND window) {
  MARGINS margins = {-1, -1, -1, -1};
  DwmExtendFrameIntoClientArea(window, &margins);
  // Undocumented but long-standing: accent "transparent gradient" with a fully transparent colour.
  struct AccentPolicy { int state; int flags; DWORD gradient; int animation; };
  struct CompositionData { int attribute; void* data; SIZE_T size; };
  using SetComposition = BOOL(WINAPI*)(HWND, CompositionData*);
  if (auto set = reinterpret_cast<SetComposition>(GetProcAddress(GetModuleHandleW(L"user32.dll"), "SetWindowCompositionAttribute"))) {
    AccentPolicy accent{2 /* ACCENT_ENABLE_TRANSPARENTGRADIENT */, 2, 0x00000000, 0};
    CompositionData data{19 /* WCA_ACCENT_POLICY */, &accent, sizeof(accent)};
    set(window, &data);
  }
}

std::wstring ExecutablePath() {
  wchar_t path[MAX_PATH * 2];
  DWORD n = GetModuleFileNameW(nullptr, path, ARRAYSIZE(path));
  return std::wstring(path, n);
}

bool AutostartEnabled() {
  wchar_t value[MAX_PATH * 2];
  DWORD size = sizeof(value);
  return RegGetValueW(HKEY_CURRENT_USER, kRunKey, kRunValue, RRF_RT_REG_SZ, nullptr, value, &size) == ERROR_SUCCESS;
}

bool SetAutostart(bool enabled) {
  HKEY key;
  if (RegOpenKeyExW(HKEY_CURRENT_USER, kRunKey, 0, KEY_SET_VALUE, &key) != ERROR_SUCCESS) return false;
  LONG rc;
  if (enabled) {
    std::wstring command = L"\"" + ExecutablePath() + L"\"";
    rc = RegSetValueExW(key, kRunValue, 0, REG_SZ, reinterpret_cast<const BYTE*>(command.c_str()),
                        static_cast<DWORD>((command.size() + 1) * sizeof(wchar_t)));
  } else {
    rc = RegDeleteValueW(key, kRunValue);
    if (rc == ERROR_FILE_NOT_FOUND) rc = ERROR_SUCCESS;
  }
  RegCloseKey(key);
  return rc == ERROR_SUCCESS;
}

}  // namespace

VigilNotchWindow::VigilNotchWindow(HWND window, flutter::BinaryMessenger* messenger) : window_(window) {
  EnableTransparency(window_);
  // Nothing visible until Flutter sends the first layout (the runner creates a 1280 x 720 window; Flutter
  // re-measures its shapes after the resize, see lib/desktop/notch_shell.dart).
  SetWindowRgn(window_, CreateRectRgn(0, 0, 0, 0), FALSE);
  RegisterHotKey(window_, kHotkeyId, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, 'V');

  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "xdc.vigil/window", &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    const auto& name = call.method_name();
    const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
    if (name == "layout" && args != nullptr) {
      Layout(*args);
      result->Success();
    } else if (name == "display") {
      RECT r;
      double scale;
      PrimaryDisplay(&r, &scale);
      result->Success(flutter::EncodableValue(flutter::EncodableMap{
          {flutter::EncodableValue("width"), flutter::EncodableValue((r.right - r.left) / scale)},
          {flutter::EncodableValue("height"), flutter::EncodableValue((r.bottom - r.top) / scale)},
          {flutter::EncodableValue("scale"), flutter::EncodableValue(scale)},
      }));
    } else if (name == "focus") {
      SetForegroundWindow(window_);
      result->Success();
    } else if (name == "autostart") {
      if (args != nullptr) {
        auto it = args->find(flutter::EncodableValue("enabled"));
        const bool* on = it == args->end() ? nullptr : std::get_if<bool>(&it->second);
        if (on != nullptr && !SetAutostart(*on)) {
          result->Error("autostart", "could not change the Run key");
          return;
        }
      }
      result->Success(flutter::EncodableValue(AutostartEnabled()));
    } else if (name == "quit") {
      result->Success();
      PostMessage(window_, WM_CLOSE, 0, 0);
    } else {
      result->NotImplemented();
    }
  });
}

VigilNotchWindow::~VigilNotchWindow() {
  UnregisterHotKey(window_, kHotkeyId);
}

void VigilNotchWindow::Layout(const flutter::EncodableMap& args) {
  if (&args != &last_layout_) last_layout_ = args;
  RECT display;
  double scale;
  PrimaryDisplay(&display, &scale);
  const int width = static_cast<int>(std::ceil(Arg(args, "width") * scale));
  const int height = static_cast<int>(std::ceil(Arg(args, "height") * scale));
  const int x = display.left + ((display.right - display.left) - width) / 2;
  const int y = display.top + static_cast<int>(std::lround(Arg(args, "top") * scale));
  SetWindowPos(window_, HWND_TOPMOST, x, y, width, height, SWP_NOACTIVATE | SWP_SHOWWINDOW);

  // Visible and clickable area: the union of the rounded shapes.
  HRGN region = CreateRectRgn(0, 0, 0, 0);
  auto shapes = args.find(flutter::EncodableValue("shapes"));
  if (shapes != args.end()) {
    if (const auto* list = std::get_if<flutter::EncodableList>(&shapes->second)) {
      for (const auto& item : *list) {
        const auto* s = std::get_if<flutter::EncodableList>(&item);
        if (s == nullptr || s->size() < 5) continue;
        auto px = [&](size_t i) { return static_cast<int>(std::lround(Number((*s)[i]) * scale)); };
        const int r = px(4) * 2;
        HRGN part = r > 0 ? CreateRoundRectRgn(px(0), px(1), px(0) + px(2) + 1, px(1) + px(3) + 1, r, r)
                          : CreateRectRgn(px(0), px(1), px(0) + px(2), px(1) + px(3));
        CombineRgn(region, region, part, RGN_OR);
        DeleteObject(part);
      }
    }
  }
  SetWindowRgn(window_, region, TRUE);  // the system owns `region` from here on
}

bool VigilNotchWindow::HandleMessage(UINT message, WPARAM wparam, LPARAM lparam) {
  // A display was added, removed or resized, or the primary display changed: back to the top centre of the
  // primary display. Not consumed, so the runner still handles the message (WM_DPICHANGED resizes it).
  if ((message == WM_DISPLAYCHANGE || message == WM_DPICHANGED ||
       (message == WM_SETTINGCHANGE && wparam == SPI_SETWORKAREA)) && !last_layout_.empty()) {
    PostMessage(window_, kRelayoutMessage, 0, 0);
    return false;
  }
  if (message == kRelayoutMessage) {
    Layout(last_layout_);
    return true;
  }
  if (message == WM_HOTKEY && wparam == kHotkeyId) {
    SetForegroundWindow(window_);
    channel_->InvokeMethod("hotkey", nullptr);
    return true;
  }
  return false;
}
