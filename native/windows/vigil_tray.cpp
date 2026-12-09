// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:ac0175782a79561e - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
#include "vigil_tray.h"

#include <strsafe.h>

#include "resource.h"

namespace {

std::wstring Utf16(const std::string& utf8) {
  if (utf8.empty()) return std::wstring();
  int size = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, utf8.data(), static_cast<int>(utf8.size()), nullptr, 0);
  if (size <= 0) return std::wstring();
  std::wstring out(size, L'\0');
  MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, utf8.data(), static_cast<int>(utf8.size()), out.data(), size);
  return out;
}

}  // namespace

VigilTray::VigilTray(HWND window, flutter::BinaryMessenger* messenger) : window_(window) {
  data_.cbSize = sizeof(data_);
  data_.hWnd = window_;
  data_.uID = 1;
  data_.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP | NIF_SHOWTIP;
  data_.uCallbackMessage = kCallbackMessage;
  data_.hIcon = LoadIcon(GetModuleHandle(nullptr), MAKEINTRESOURCE(IDI_APP_ICON));
  StringCchCopyW(data_.szTip, ARRAYSIZE(data_.szTip), L"Vigil");
  Shell_NotifyIconW(NIM_ADD, &data_);
  data_.uVersion = NOTIFYICON_VERSION_4;
  Shell_NotifyIconW(NIM_SETVERSION, &data_);

  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "xdc.vigil/tray", &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    if (call.method_name() != "update") {
      result->NotImplemented();
      return;
    }
    const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
    if (args == nullptr) {
      result->Error("bad_args", "expected a map");
      return;
    }
    auto tooltip = args->find(flutter::EncodableValue("tooltip"));
    auto alert = args->find(flutter::EncodableValue("alert"));
    if (tooltip != args->end()) {
      if (const auto* text = std::get_if<std::string>(&tooltip->second)) SetTooltip(Utf16(*text));
    }
    bool now_alert = false;
    if (alert != args->end()) {
      if (const auto* flag = std::get_if<bool>(&alert->second)) now_alert = *flag;
    }
    if (now_alert && !alert_) {
      // Generic text only: no server names or details in system notifications by default.
      data_.uFlags = NIF_INFO;
      StringCchCopyW(data_.szInfoTitle, ARRAYSIZE(data_.szInfoTitle), L"Vigil");
      StringCchCopyW(data_.szInfo, ARRAYSIZE(data_.szInfo), L"Alerta num servidor");
      data_.dwInfoFlags = NIIF_WARNING;
      Shell_NotifyIconW(NIM_MODIFY, &data_);
      data_.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP | NIF_SHOWTIP;
    }
    alert_ = now_alert;
    result->Success();
  });
}

VigilTray::~VigilTray() {
  Shell_NotifyIconW(NIM_DELETE, &data_);
}

void VigilTray::SetTooltip(const std::wstring& text) {
  StringCchCopyW(data_.szTip, ARRAYSIZE(data_.szTip), text.empty() ? L"Vigil" : text.c_str());
  Shell_NotifyIconW(NIM_MODIFY, &data_);
}

void VigilTray::ShowMenu() {
  enum : UINT { kOpen = 1, kAdd, kAccount, kSettings, kQuit };
  HMENU menu = CreatePopupMenu();
  AppendMenuW(menu, MF_STRING, kOpen, L"Abrir a frota\tCtrl+Alt+V");
  AppendMenuW(menu, MF_STRING, kAdd, L"Adicionar servidor (código)");
  AppendMenuW(menu, MF_STRING, kAccount, L"Ligar telemóvel");
  AppendMenuW(menu, MF_STRING, kSettings, L"Definições");
  AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  AppendMenuW(menu, MF_STRING, kQuit, L"Sair do Vigil");
  SetMenuDefaultItem(menu, kOpen, FALSE);
  POINT at;
  GetCursorPos(&at);
  // Required so the menu closes when the user clicks elsewhere.
  SetForegroundWindow(window_);
  const UINT picked = TrackPopupMenu(menu, TPM_RETURNCMD | TPM_RIGHTBUTTON | TPM_BOTTOMALIGN, at.x, at.y, 0, window_, nullptr);
  DestroyMenu(menu);
  switch (picked) {
    case kOpen:
      channel_->InvokeMethod("open", nullptr);
      break;
    case kAdd:
      channel_->InvokeMethod("menu", std::make_unique<flutter::EncodableValue>("add"));
      break;
    case kAccount:
      channel_->InvokeMethod("menu", std::make_unique<flutter::EncodableValue>("account"));
      break;
    case kSettings:
      channel_->InvokeMethod("menu", std::make_unique<flutter::EncodableValue>("settings"));
      break;
    case kQuit:
      PostMessage(window_, WM_CLOSE, 0, 0);
      break;
    default:
      break;
  }
}

bool VigilTray::HandleMessage(UINT message, WPARAM wparam, LPARAM lparam) {
  if (message != kCallbackMessage) return false;
  switch (LOWORD(lparam)) {
    case NIN_SELECT:
    case NIN_KEYSELECT:
    case NIN_BALLOONUSERCLICK:  // The "Alerta num servidor" notification: open the fleet to see which one.
    case WM_LBUTTONUP:
      // The strip is always on screen; a click on the icon opens the fleet drawer.
      SetForegroundWindow(window_);
      channel_->InvokeMethod("open", nullptr);
      return true;
    case WM_CONTEXTMENU:
    case WM_RBUTTONUP:
      ShowMenu();
      return true;
    default:
      return false;
  }
}
