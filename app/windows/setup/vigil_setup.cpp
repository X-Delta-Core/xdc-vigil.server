// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:61b63794825716a8 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
// Vigil's own Windows installer and uninstaller: one small program drawn with Direct2D in the app's look (no
// Windows wizard). Per user, no administrator rights, everything in %LOCALAPPDATA%\Programs.
//
//   vigil_setup.exe --pack <Release folder> <version> <out.exe>   CI: writes the installer (payload as a resource)
//   Vigil-Setup-x64.exe [--silent] [--autostart] [--desktop-icon]   install (or update over an installed copy)
//   "Uninstall Vigil.exe" [--silent]                                uninstall (the copy kept by the installer)
//   vigil_setup.exe --render <folder>                               every screen as PNG, for design review
//
// The payload is the Flutter Release folder in a simple archive (path, size, bytes per file), LZMS-compressed with
// the Windows Compression API. The installer keeps the registry key Inno Setup used before
// ({1BEE10F7-...}_is1), so the in-app updater and existing installations keep working.
#ifndef UNICODE
#define UNICODE
#endif
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <windowsx.h>

#include <compressapi.h>
#include <d2d1.h>
#include <dwmapi.h>
#include <dwrite.h>
#include <objbase.h>
#include <shellapi.h>
#include <shlobj.h>
#include <shobjidl.h>
#include <tlhelp32.h>
#include <wincodec.h>
#include <wrl/client.h>

#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <functional>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

#include "resource.h"

using Microsoft::WRL::ComPtr;
namespace fs = std::filesystem;

namespace {

// ---- Identity -----------------------------------------------------------------------------------------------

constexpr wchar_t kUninstallKey[] =
    L"Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\{1BEE10F7-C397-43C8-AD7F-888F2AD9D4A2}_is1";
constexpr wchar_t kRunKey[] = L"Software\\Microsoft\\Windows\\CurrentVersion\\Run";
constexpr wchar_t kRunValue[] = L"XDC Vigil";  // Same value the app writes (native/windows/vigil_notch_window.cpp).
constexpr wchar_t kPayload[] = L"VIGILPAYLOAD";
constexpr wchar_t kVersionRes[] = L"VIGILVERSION";
constexpr WORD kLang = MAKELANGID(LANG_NEUTRAL, SUBLANG_NEUTRAL);
constexpr char kMagic[4] = {'V', 'G', 'P', 'K'};

bool g_pt = true;
const wchar_t* tr(const wchar_t* pt, const wchar_t* en) { return g_pt ? pt : en; }

std::string Utf8(const std::wstring& w) {
  if (w.empty()) return {};
  int n = WideCharToMultiByte(CP_UTF8, 0, w.data(), static_cast<int>(w.size()), nullptr, 0, nullptr, nullptr);
  std::string s(n, '\0');
  WideCharToMultiByte(CP_UTF8, 0, w.data(), static_cast<int>(w.size()), s.data(), n, nullptr, nullptr);
  return s;
}

std::wstring Wide(const std::string& s) {
  if (s.empty()) return {};
  int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), static_cast<int>(s.size()), nullptr, 0);
  std::wstring w(n, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, s.data(), static_cast<int>(s.size()), w.data(), n);
  return w;
}

void Log(const std::wstring& m) {
  static std::mutex mu;
  std::lock_guard<std::mutex> lock(mu);
  std::error_code ec;
  std::ofstream f(fs::temp_directory_path(ec) / L"vigil-setup.log", std::ios::app | std::ios::binary);
  SYSTEMTIME t;
  GetLocalTime(&t);
  char stamp[32];
  sprintf_s(stamp, "%04d-%02d-%02d %02d:%02d:%02d ", t.wYear, t.wMonth, t.wDay, t.wHour, t.wMinute, t.wSecond);
  f << stamp << Utf8(m) << "\n";
}

std::wstring KnownFolder(REFKNOWNFOLDERID id) {
  PWSTR p = nullptr;
  std::wstring s;
  if (SUCCEEDED(SHGetKnownFolderPath(id, 0, nullptr, &p)) && p) s = p;
  CoTaskMemFree(p);
  return s;
}

struct Paths {
  fs::path app, uninstallDir, uninstallExe, data, dataParent, startMenu, desktop;
};

Paths GetPaths() {
  Paths p;
  const fs::path local = KnownFolder(FOLDERID_LocalAppData);
  p.app = local / L"Programs" / L"Vigil";
  p.uninstallDir = local / L"Programs" / L"Vigil Uninstall";
  p.uninstallExe = p.uninstallDir / L"Uninstall Vigil.exe";
  p.dataParent = fs::path(KnownFolder(FOLDERID_RoamingAppData)) / L"X Delta Core";
  p.data = p.dataParent / L"XDC Vigil";
  p.startMenu = fs::path(KnownFolder(FOLDERID_Programs)) / L"XDC Vigil.lnk";
  p.desktop = fs::path(KnownFolder(FOLDERID_Desktop)) / L"XDC Vigil.lnk";
  return p;
}

fs::path SelfPath() {
  wchar_t buf[MAX_PATH * 4];
  DWORD n = GetModuleFileNameW(nullptr, buf, ARRAYSIZE(buf));
  return fs::path(std::wstring(buf, n));
}

bool Retry(const std::function<bool()>& op, int tries = 40) {
  for (int i = 0; i < tries; ++i) {
    if (op()) return true;
    Sleep(250);
  }
  return false;
}

bool RemoveTree(const fs::path& p) {
  return Retry([&] {
    std::error_code ec;
    if (!fs::exists(p, ec)) return true;
    fs::remove_all(p, ec);
    return !fs::exists(p, ec);
  });
}

// ---- Registry ---------------------------------------------------------------------------------------------

std::wstring RegString(HKEY root, const wchar_t* key, const wchar_t* name) {
  wchar_t buf[1024];
  DWORD size = sizeof(buf);
  if (RegGetValueW(root, key, name, RRF_RT_REG_SZ, nullptr, buf, &size) != ERROR_SUCCESS) return {};
  return buf;
}

void RegSetString(HKEY key, const wchar_t* name, const std::wstring& value) {
  RegSetValueExW(key, name, 0, REG_SZ, reinterpret_cast<const BYTE*>(value.c_str()),
                 static_cast<DWORD>((value.size() + 1) * sizeof(wchar_t)));
}

void RegSetDword(HKEY key, const wchar_t* name, DWORD value) {
  RegSetValueExW(key, name, 0, REG_DWORD, reinterpret_cast<const BYTE*>(&value), sizeof(value));
}

bool AutostartSet() { return !RegString(HKEY_CURRENT_USER, kRunKey, kRunValue).empty(); }

void SetAutostart(bool on, const fs::path& exe) {
  HKEY key;
  if (RegCreateKeyExW(HKEY_CURRENT_USER, kRunKey, 0, nullptr, 0, KEY_SET_VALUE, nullptr, &key, nullptr) != ERROR_SUCCESS) return;
  if (on) {
    RegSetString(key, kRunValue, L"\"" + exe.wstring() + L"\"");
  } else {
    RegDeleteValueW(key, kRunValue);
  }
  RegCloseKey(key);
}

// ---- Versions and payload ---------------------------------------------------------------------------------

std::vector<int> ParseVersion(const std::wstring& v) {
  std::vector<int> out;
  int n = 0;
  bool any = false;
  for (wchar_t c : v) {
    if (c >= L'0' && c <= L'9') {
      n = n * 10 + (c - L'0');
      any = true;
    } else if (c == L'.') {
      out.push_back(n);
      n = 0;
    } else {
      break;
    }
  }
  if (any) out.push_back(n);
  return out;
}

int CompareVersions(const std::wstring& a, const std::wstring& b) {
  auto x = ParseVersion(a), y = ParseVersion(b);
  for (size_t i = 0; i < std::max(x.size(), y.size()); ++i) {
    int p = i < x.size() ? x[i] : 0, q = i < y.size() ? y[i] : 0;
    if (p != q) return p < q ? -1 : 1;
  }
  return 0;
}

bool Resource(const wchar_t* name, const uint8_t** data, DWORD* size) {
  HRSRC r = FindResourceW(nullptr, name, RT_RCDATA);
  if (!r) return false;
  HGLOBAL g = LoadResource(nullptr, r);
  if (!g) return false;
  *data = static_cast<const uint8_t*>(LockResource(g));
  *size = SizeofResource(nullptr, r);
  return *data != nullptr && *size > 0;
}

std::wstring PayloadVersion() {
  const uint8_t* d;
  DWORD n;
  if (!Resource(kVersionRes, &d, &n)) return {};
  return Wide(std::string(reinterpret_cast<const char*>(d), n));
}

bool HasPayload() {
  const uint8_t* d;
  DWORD n;
  return Resource(kPayload, &d, &n);
}

template <typename T>
void Put(std::vector<uint8_t>& v, T value) {
  const auto* p = reinterpret_cast<const uint8_t*>(&value);
  v.insert(v.end(), p, p + sizeof(T));
}

template <typename T>
bool Get(const std::vector<uint8_t>& v, size_t& at, T& out) {
  if (at + sizeof(T) > v.size()) return false;
  std::memcpy(&out, v.data() + at, sizeof(T));
  at += sizeof(T);
  return true;
}

// ---- Pack (CI) --------------------------------------------------------------------------------------------

void Say(const std::string& s) {
  // Console output for the CI step (the program is a GUI program).
  if (AttachConsole(ATTACH_PARENT_PROCESS) || GetConsoleWindow()) {
    DWORD w;
    std::string line = s + "\r\n";
    WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), line.data(), static_cast<DWORD>(line.size()), &w, nullptr);
  }
}

int Pack(const fs::path& dir, const std::wstring& version, const fs::path& out) {
  if (!fs::exists(dir / L"vigil.exe")) {
    Say("pack: vigil.exe not found in the folder");
    return 2;
  }
  if (ParseVersion(version).size() < 3) {
    Say("pack: version must be MAJOR.MINOR.PATCH");
    return 2;
  }
  std::vector<uint8_t> raw;
  size_t files = 0;
  for (const auto& e : fs::recursive_directory_iterator(dir)) {
    if (!e.is_regular_file()) continue;
    const std::string rel = Utf8(fs::relative(e.path(), dir).wstring());
    std::ifstream f(e.path(), std::ios::binary);
    std::vector<uint8_t> bytes((std::istreambuf_iterator<char>(f)), std::istreambuf_iterator<char>());
    Put<uint32_t>(raw, static_cast<uint32_t>(rel.size()));
    raw.insert(raw.end(), rel.begin(), rel.end());
    Put<uint64_t>(raw, bytes.size());
    raw.insert(raw.end(), bytes.begin(), bytes.end());
    ++files;
  }
  Put<uint32_t>(raw, 0);
  COMPRESSOR_HANDLE c;
  if (!CreateCompressor(COMPRESS_ALGORITHM_LZMS, nullptr, &c)) return 3;
  SIZE_T needed = 0;
  Compress(c, raw.data(), raw.size(), nullptr, 0, &needed);
  std::vector<uint8_t> payload(kMagic, kMagic + 4);
  Put<uint32_t>(payload, 1);
  Put<uint64_t>(payload, raw.size());
  const size_t head = payload.size();
  payload.resize(head + needed);
  SIZE_T got = 0;
  const BOOL ok = Compress(c, raw.data(), raw.size(), payload.data() + head, needed, &got);
  CloseCompressor(c);
  if (!ok) {
    Say("pack: compression failed");
    return 3;
  }
  payload.resize(head + got);
  std::error_code ec;
  fs::create_directories(out.parent_path(), ec);
  if (!CopyFileW(SelfPath().c_str(), out.c_str(), FALSE)) return 4;
  HANDLE h = BeginUpdateResourceW(out.c_str(), FALSE);
  if (!h) return 4;
  const std::string v = Utf8(version);
  bool w = UpdateResourceW(h, RT_RCDATA, kPayload, kLang, payload.data(), static_cast<DWORD>(payload.size())) &&
           UpdateResourceW(h, RT_RCDATA, kVersionRes, kLang, const_cast<char*>(v.data()), static_cast<DWORD>(v.size()));
  if (!EndUpdateResourceW(h, FALSE) || !w) {
    Say("pack: could not write the payload resource");
    return 4;
  }
  Say("pack: " + std::to_string(files) + " files, " + std::to_string(raw.size() / 1024) + " KB -> " +
      std::to_string(payload.size() / 1024) + " KB, version " + v);
  return 0;
}

// ---- Install / uninstall work --------------------------------------------------------------------------------

struct Progress {
  std::atomic<float> value{0};
  std::mutex mu;
  std::wstring step;
  void Set(float v, const std::wstring& s) {
    value = v;
    std::lock_guard<std::mutex> lock(mu);
    step = s;
  }
  std::wstring Step() {
    std::lock_guard<std::mutex> lock(mu);
    return step;
  }
};

std::wstring Lower(std::wstring s) {
  std::transform(s.begin(), s.end(), s.begin(), [](wchar_t c) { return static_cast<wchar_t>(towlower(c)); });
  return s;
}

/// Closes every running vigil.exe that lives under %LOCALAPPDATA%\Programs\Vigil* (the app, an update in
/// progress, a previous version).
void StopVigil(const Paths& p) {
  const std::wstring prefix = Lower(p.app.wstring());
  HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
  if (snap == INVALID_HANDLE_VALUE) return;
  PROCESSENTRY32W pe{};
  pe.dwSize = sizeof(pe);
  for (BOOL ok = Process32FirstW(snap, &pe); ok; ok = Process32NextW(snap, &pe)) {
    if (_wcsicmp(pe.szExeFile, L"vigil.exe") != 0) continue;
    HANDLE h = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION | PROCESS_TERMINATE | SYNCHRONIZE, FALSE, pe.th32ProcessID);
    if (!h) continue;
    wchar_t path[MAX_PATH * 2];
    DWORD n = ARRAYSIZE(path);
    if (QueryFullProcessImageNameW(h, 0, path, &n) && Lower(std::wstring(path, n)).rfind(prefix, 0) == 0) {
      Log(L"closing Vigil (pid " + std::to_wstring(pe.th32ProcessID) + L")");
      TerminateProcess(h, 0);
      WaitForSingleObject(h, 5000);
    }
    CloseHandle(h);
  }
  CloseHandle(snap);
}

bool MakeShortcut(const fs::path& lnk, const fs::path& target) {
  ComPtr<IShellLinkW> link;
  if (FAILED(CoCreateInstance(CLSID_ShellLink, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&link)))) return false;
  link->SetPath(target.c_str());
  link->SetWorkingDirectory(target.parent_path().c_str());
  link->SetIconLocation(target.c_str(), 0);
  link->SetDescription(L"XDC Vigil");
  ComPtr<IPersistFile> file;
  if (FAILED(link.As(&file))) return false;
  std::error_code ec;
  fs::create_directories(lnk.parent_path(), ec);
  return SUCCEEDED(file->Save(lnk.c_str(), TRUE));
}

uint64_t FolderSize(const fs::path& dir) {
  uint64_t total = 0;
  std::error_code ec;
  for (const auto& e : fs::recursive_directory_iterator(dir, ec)) {
    if (e.is_regular_file(ec)) total += e.file_size(ec);
  }
  return total;
}

struct Options {
  bool autostart = false;
  bool desktopIcon = false;
  bool removeData = false;
  // Update mode (started by the app: `--update --from X --wait-pid N --relaunch --notes file`).
  bool update = false;
  bool relaunch = false;
  DWORD waitPid = 0;
  std::wstring from;
};

/// Waits for the app that started the update to exit by itself (it saves its state), up to `ms`.
void WaitForPid(DWORD pid, DWORD ms) {
  if (!pid) return;
  if (HANDLE h = OpenProcess(SYNCHRONIZE, FALSE, pid)) {
    WaitForSingleObject(h, ms);
    CloseHandle(h);
  }
}

/// After an update the new Vigil writes `started-<version>` in its data folder; no marker means it did not start.
bool WaitForStartMarker(const Paths& p, const std::wstring& version, DWORD ms) {
  const fs::path marker = p.data / L"updates" / (L"started-" + version);
  for (DWORD waited = 0; waited < ms; waited += 500) {
    std::error_code ec;
    if (fs::exists(marker, ec)) return true;
    Sleep(500);
  }
  return false;
}

void LaunchVigil();

/// Unpacks the payload into <app>.new, swaps it with the installed folder, writes the uninstaller, the
/// registry entry and the shortcuts. Returns an empty string on success, otherwise what went wrong.
std::wstring Install(const Options& o, Progress& pr) {
  const Paths p = GetPaths();
  const std::wstring version = PayloadVersion();
  Log(L"install " + version + L" into " + p.app.wstring());
  pr.Set(0.03f, tr(L"A fechar o Vigil…", L"Closing Vigil…"));
  // Update mode: the app that started us is closing by itself; give it time to save before anything is forced.
  if (o.update) WaitForPid(o.waitPid, 30000);
  StopVigil(p);

  pr.Set(0.08f, tr(L"A preparar os ficheiros…", L"Preparing files…"));
  const uint8_t* res;
  DWORD resSize;
  if (!Resource(kPayload, &res, &resSize) || resSize < 16 || std::memcmp(res, kMagic, 4) != 0) {
    return tr(L"Este instalador está incompleto. Transfira-o de novo.", L"This installer is incomplete. Download it again.");
  }
  uint64_t rawSize;
  std::memcpy(&rawSize, res + 8, sizeof(rawSize));
  std::vector<uint8_t> raw(static_cast<size_t>(rawSize));
  DECOMPRESSOR_HANDLE d;
  SIZE_T got = 0;
  if (!CreateDecompressor(COMPRESS_ALGORITHM_LZMS, nullptr, &d)) return L"decompressor";
  const BOOL ok = Decompress(d, res + 16, resSize - 16, raw.data(), raw.size(), &got);
  CloseDecompressor(d);
  if (!ok || got != rawSize) {
    return tr(L"Os ficheiros do instalador estão danificados. Transfira-o de novo.", L"The installer's files are damaged. Download it again.");
  }

  const fs::path staging = p.app.wstring() + L".new";
  // An update keeps the replaced version as <app>.previous (the app's "Voltar à versão anterior" uses it).
  const fs::path old = p.app.wstring() + (o.update ? L".previous" : L".old");
  RemoveTree(staging);
  std::error_code ec;
  fs::create_directories(staging, ec);
  size_t at = 0;
  uint64_t written = 0;
  for (;;) {
    uint32_t len;
    if (!Get(raw, at, len)) return L"archive";
    if (len == 0) break;
    if (at + len > raw.size()) return L"archive";
    const std::string rel(reinterpret_cast<const char*>(raw.data() + at), len);
    at += len;
    uint64_t size;
    if (!Get(raw, at, size) || at + size > raw.size()) return L"archive";
    const fs::path rp = fs::path(Wide(rel)).lexically_normal();
    if (rp.is_absolute() || rp.empty() || rp.wstring().rfind(L"..", 0) == 0) return L"archive path";
    const fs::path dest = staging / rp;
    fs::create_directories(dest.parent_path(), ec);
    std::ofstream f(dest, std::ios::binary | std::ios::trunc);
    f.write(reinterpret_cast<const char*>(raw.data() + at), static_cast<std::streamsize>(size));
    if (!f) return tr(L"Não foi possível escrever os ficheiros. Há espaço em disco?", L"Could not write the files. Is there disk space?");
    at += size;
    written += size;
    pr.Set(0.12f + 0.70f * static_cast<float>(written) / static_cast<float>(std::max<uint64_t>(rawSize, 1)),
           tr(L"A copiar os ficheiros…", L"Copying files…"));
  }

  pr.Set(0.84f, tr(L"A instalar…", L"Installing…"));
  StopVigil(p);
  RemoveTree(old);
  if (fs::exists(p.app, ec)) {
    if (!Retry([&] { return MoveFileExW(p.app.c_str(), old.c_str(), 0) != 0; })) {
      RemoveTree(staging);
      return tr(L"O Vigil está a ser usado por outro programa. Feche-o e tente de novo.", L"Vigil is in use by another program. Close it and try again.");
    }
  }
  if (!Retry([&] { return MoveFileExW(staging.c_str(), p.app.c_str(), 0) != 0; })) {
    MoveFileExW(old.c_str(), p.app.c_str(), 0);
    return tr(L"Não foi possível colocar a nova versão no lugar.", L"Could not put the new version in place.");
  }
  if (!o.update) RemoveTree(old);
  RemoveTree(p.app.wstring() + L".failed");

  pr.Set(0.90f, tr(L"A registar a aplicação…", L"Registering the app…"));
  fs::create_directories(p.uninstallDir, ec);
  // Leftovers of the Inno Setup installer used before.
  for (const auto& e : fs::directory_iterator(p.uninstallDir, ec)) {
    if (Lower(e.path().filename().wstring()).rfind(L"unins", 0) == 0) fs::remove(e.path(), ec);
  }
  const fs::path self = SelfPath();
  if (Lower(self.wstring()) != Lower(p.uninstallExe.wstring())) {
    if (CopyFileW(self.c_str(), p.uninstallExe.c_str(), FALSE)) {
      // The uninstaller does not need the payload: removing it keeps the copy small.
      if (HANDLE h = BeginUpdateResourceW(p.uninstallExe.c_str(), FALSE)) {
        UpdateResourceW(h, RT_RCDATA, kPayload, kLang, nullptr, 0);
        EndUpdateResourceW(h, FALSE);
      }
    }
  }
  const fs::path exe = p.app / L"vigil.exe";
  HKEY key;
  if (RegCreateKeyExW(HKEY_CURRENT_USER, kUninstallKey, 0, nullptr, 0, KEY_SET_VALUE, nullptr, &key, nullptr) == ERROR_SUCCESS) {
    RegSetString(key, L"DisplayName", L"XDC Vigil");
    RegSetString(key, L"DisplayVersion", version);
    RegSetString(key, L"Publisher", L"X Delta Core");
    RegSetString(key, L"DisplayIcon", exe.wstring());
    RegSetString(key, L"InstallLocation", p.app.wstring());
    RegSetString(key, L"UninstallString", L"\"" + p.uninstallExe.wstring() + L"\"");
    RegSetString(key, L"QuietUninstallString", L"\"" + p.uninstallExe.wstring() + L"\" --silent");
    RegSetString(key, L"URLInfoAbout", L"https://github.com/X-Delta-Core/xdc-vigil.server");
    RegSetString(key, L"HelpLink", L"https://github.com/X-Delta-Core/xdc-vigil.server/issues");
    RegSetDword(key, L"EstimatedSize", static_cast<DWORD>(FolderSize(p.app) / 1024));
    RegSetDword(key, L"NoModify", 1);
    RegSetDword(key, L"NoRepair", 1);
    RegCloseKey(key);
  }

  pr.Set(0.95f, tr(L"A criar os atalhos…", L"Creating shortcuts…"));
  MakeShortcut(p.startMenu, exe);
  if (o.desktopIcon) {
    MakeShortcut(p.desktop, exe);
  } else {
    fs::remove(p.desktop, ec);
  }
  SetAutostart(o.autostart, exe);

  if (o.update && o.relaunch) {
    pr.Set(0.97f, tr(L"A abrir a nova versão…", L"Starting the new version…"));
    std::error_code mec;
    fs::remove(p.data / L"updates" / (L"started-" + version), mec);
    LaunchVigil();
    if (!WaitForStartMarker(p, version, 45000)) {
      // The new version never reported it started: put the previous one back, nothing of the user's data was touched.
      Log(L"new version did not start, rolling back");
      pr.Set(0.97f, tr(L"A repor a versão anterior…", L"Restoring the previous version…"));
      StopVigil(p);
      const fs::path failed = p.app.wstring() + L".failed";
      RemoveTree(failed);
      if (Retry([&] { return MoveFileExW(p.app.c_str(), failed.c_str(), 0) != 0; }) &&
          Retry([&] { return MoveFileExW(old.c_str(), p.app.c_str(), 0) != 0; })) {
        if (!o.from.empty() && RegCreateKeyExW(HKEY_CURRENT_USER, kUninstallKey, 0, nullptr, 0, KEY_SET_VALUE, nullptr, &key, nullptr) == ERROR_SUCCESS) {
          RegSetString(key, L"DisplayVersion", o.from);
          RegCloseKey(key);
        }
        LaunchVigil();
        return tr(L"A nova versão não arrancou. Foi reposta a versão anterior e os seus dados não foram alterados.",
                  L"The new version did not start. The previous version was restored and your data was not changed.");
      }
      return tr(L"A nova versão não arrancou e não foi possível repor a anterior. Instale de novo com o ficheiro Vigil-Setup-x64.exe; os seus dados estão intactos.",
                L"The new version did not start and the previous one could not be restored. Run Vigil-Setup-x64.exe again; your data is intact.");
    }
  }
  pr.Set(1.0f, tr(L"Concluído.", L"Done."));
  Log(L"install done");
  return {};
}

std::wstring Uninstall(const Options& o, Progress& pr) {
  const Paths p = GetPaths();
  Log(L"uninstall (remove data: " + std::wstring(o.removeData ? L"yes" : L"no") + L")");
  pr.Set(0.05f, tr(L"A fechar o Vigil…", L"Closing Vigil…"));
  StopVigil(p);
  pr.Set(0.25f, tr(L"A remover os ficheiros…", L"Removing files…"));
  bool clean = RemoveTree(p.app);
  for (const wchar_t* suffix : {L".previous", L".failed", L".new", L".old"}) RemoveTree(p.app.wstring() + suffix);
  pr.Set(0.70f, tr(L"A remover os atalhos…", L"Removing shortcuts…"));
  std::error_code ec;
  fs::remove(p.startMenu, ec);
  fs::remove(p.desktop, ec);
  SetAutostart(false, {});
  RegDeleteTreeW(HKEY_CURRENT_USER, kUninstallKey);
  if (o.removeData) {
    pr.Set(0.85f, tr(L"A apagar os dados…", L"Deleting data…"));
    RemoveTree(p.data);
    fs::remove(p.dataParent, ec);  // Only when empty.
  }
  pr.Set(1.0f, tr(L"Concluído.", L"Done."));
  if (!clean) return tr(L"Alguns ficheiros estavam em uso e não foram apagados. Reinicie e apague a pasta Programs\\Vigil.",
                        L"Some files were in use and were not deleted. Restart and delete the Programs\\Vigil folder.");
  return {};
}

/// The uninstaller cannot delete itself while it runs: a hidden command removes its folder a moment later.
void ScheduleSelfDelete(const Paths& p) {
  const std::wstring cmd = L"/c ping 127.0.0.1 -n 3 > nul & rmdir /s /q \"" + p.uninstallDir.wstring() + L"\"";
  wchar_t sys[MAX_PATH];
  GetSystemDirectoryW(sys, MAX_PATH);
  ShellExecuteW(nullptr, L"open", (std::wstring(sys) + L"\\cmd.exe").c_str(), cmd.c_str(), nullptr, SW_HIDE);
}

void LaunchVigil() {
  const Paths p = GetPaths();
  const fs::path exe = p.app / L"vigil.exe";
  ShellExecuteW(nullptr, L"open", exe.c_str(), nullptr, p.app.c_str(), SW_SHOWNORMAL);
}

// ---- Look -------------------------------------------------------------------------------------------------------

constexpr float kW = 820, kH = 500, kHero = 300;

D2D1_COLOR_F Rgb(uint32_t rgb, float a = 1.f) {
  return D2D1::ColorF(((rgb >> 16) & 0xff) / 255.f, ((rgb >> 8) & 0xff) / 255.f, (rgb & 0xff) / 255.f, a);
}

namespace col {
constexpr uint32_t bg = 0x0B0E10, hero = 0x050607, line = 0x1E2529, line2 = 0x2B3338, text = 0xECEFEC, soft = 0xC6CCC8,
                   muted = 0x8C9699, gold = 0xDFBD72, goldHover = 0xEACB88, goldInk = 0x14110A, ok = 0x9DC9B2,
                   critical = 0xF4AFA3, criticalHover = 0xF8C3BA, criticalInk = 0x1A0E0B, surface = 0x12171A,
                   track = 0x1A2024;
}

enum class Page { Welcome, Progress, Done, Error, UConfirm, UProgress, UDone };
enum Id { kNone = 0, kPrimary, kSecondary, kToggle1, kToggle2, kClose, kMinimize };

struct View {
  Page page = Page::Welcome;
  std::wstring version, installed, step, error, location, notes;
  bool updateMode = false;  // Started by the app (`--update`): no Welcome page, notes, auto-restart.
  float progress = 0;
  bool autostart = false, desktopIcon = false, removeData = false;
  int hover = kNone;
};

struct Control {
  int id;
  D2D1_RECT_F r;
};

struct Gfx {
  ComPtr<ID2D1Factory> d2d;
  ComPtr<IDWriteFactory> dw;
  std::wstring font = L"Segoe UI";
  std::wstring display = L"Segoe UI";
};

Gfx g_gfx;
std::vector<Control> g_controls;

bool FontExists(const wchar_t* name) {
  ComPtr<IDWriteFontCollection> fc;
  if (FAILED(g_gfx.dw->GetSystemFontCollection(&fc))) return false;
  UINT32 i;
  BOOL exists = FALSE;
  fc->FindFamilyName(name, &i, &exists);
  return exists != FALSE;
}

void InitGfx() {
  D2D1CreateFactory(D2D1_FACTORY_TYPE_SINGLE_THREADED, g_gfx.d2d.GetAddressOf());
  DWriteCreateFactory(DWRITE_FACTORY_TYPE_SHARED, __uuidof(IDWriteFactory), reinterpret_cast<IUnknown**>(g_gfx.dw.GetAddressOf()));
  if (FontExists(L"Segoe UI Variable Text")) g_gfx.font = L"Segoe UI Variable Text";
  if (FontExists(L"Segoe UI Variable Display")) g_gfx.display = L"Segoe UI Variable Display";
}

ComPtr<IDWriteTextLayout> Layout(const std::wstring& s, float width, float size, DWRITE_FONT_WEIGHT w, bool display = false,
                                 DWRITE_TEXT_ALIGNMENT align = DWRITE_TEXT_ALIGNMENT_LEADING) {
  ComPtr<IDWriteTextFormat> f;
  g_gfx.dw->CreateTextFormat((display ? g_gfx.display : g_gfx.font).c_str(), nullptr, w, DWRITE_FONT_STYLE_NORMAL,
                             DWRITE_FONT_STRETCH_NORMAL, size, g_pt ? L"pt-PT" : L"en-US", &f);
  f->SetTextAlignment(align);
  f->SetWordWrapping(DWRITE_WORD_WRAPPING_WRAP);
  ComPtr<IDWriteTextLayout> l;
  g_gfx.dw->CreateTextLayout(s.c_str(), static_cast<UINT32>(s.size()), f.Get(), width, 1000.f, &l);
  return l;
}

/// Draws text at (x, y) wrapped to `width`; returns its height.
float Text(ID2D1RenderTarget* rt, const std::wstring& s, float x, float y, float width, float size, DWRITE_FONT_WEIGHT w,
           uint32_t colour, bool display = false, DWRITE_TEXT_ALIGNMENT align = DWRITE_TEXT_ALIGNMENT_LEADING, float lineGap = 1.0f) {
  auto l = Layout(s, width, size, w, display, align);
  if (lineGap != 1.0f) l->SetLineSpacing(DWRITE_LINE_SPACING_METHOD_UNIFORM, size * 1.32f * lineGap, size * lineGap);
  ComPtr<ID2D1SolidColorBrush> b;
  rt->CreateSolidColorBrush(Rgb(colour), &b);
  rt->DrawTextLayout(D2D1::Point2F(x, y), l.Get(), b.Get());
  DWRITE_TEXT_METRICS m;
  l->GetMetrics(&m);
  return m.height;
}

void Fill(ID2D1RenderTarget* rt, const D2D1_RECT_F& r, uint32_t c, float radius = 0, float a = 1.f) {
  ComPtr<ID2D1SolidColorBrush> b;
  rt->CreateSolidColorBrush(Rgb(c, a), &b);
  if (radius > 0) {
    rt->FillRoundedRectangle(D2D1::RoundedRect(r, radius, radius), b.Get());
  } else {
    rt->FillRectangle(r, b.Get());
  }
}

void Stroke(ID2D1RenderTarget* rt, const D2D1_RECT_F& r, uint32_t c, float radius, float width = 1.f) {
  ComPtr<ID2D1SolidColorBrush> b;
  rt->CreateSolidColorBrush(Rgb(c), &b);
  rt->DrawRoundedRectangle(D2D1::RoundedRect(r, radius, radius), b.Get(), width);
}

// The Vigil mark, from docs/assets/brand/vigil-mark.svg (1024 x 1024): an eye (outer almond minus inner almond)
// whose pupil is two server units with status lights. Even-odd fill, gold gradient.
void AddAlmond(ID2D1GeometrySink* s, float x0, float x1, float r) {
  s->BeginFigure(D2D1::Point2F(x0, 512), D2D1_FIGURE_BEGIN_FILLED);
  s->AddArc(D2D1::ArcSegment(D2D1::Point2F(x1, 512), D2D1::SizeF(r, r), 0, D2D1_SWEEP_DIRECTION_CLOCKWISE, D2D1_ARC_SIZE_SMALL));
  s->AddArc(D2D1::ArcSegment(D2D1::Point2F(x0, 512), D2D1::SizeF(r, r), 0, D2D1_SWEEP_DIRECTION_CLOCKWISE, D2D1_ARC_SIZE_SMALL));
  s->EndFigure(D2D1_FIGURE_END_CLOSED);
}

void AddUnit(ID2D1GeometrySink* s, float top) {
  const float l = 392, r = 632, b = top + 82, k = 20;
  s->BeginFigure(D2D1::Point2F(l + k, top), D2D1_FIGURE_BEGIN_FILLED);
  s->AddLine(D2D1::Point2F(r - k, top));
  s->AddArc(D2D1::ArcSegment(D2D1::Point2F(r, top + k), D2D1::SizeF(k, k), 0, D2D1_SWEEP_DIRECTION_CLOCKWISE, D2D1_ARC_SIZE_SMALL));
  s->AddLine(D2D1::Point2F(r, b - k));
  s->AddArc(D2D1::ArcSegment(D2D1::Point2F(r - k, b), D2D1::SizeF(k, k), 0, D2D1_SWEEP_DIRECTION_CLOCKWISE, D2D1_ARC_SIZE_SMALL));
  s->AddLine(D2D1::Point2F(l + k, b));
  s->AddArc(D2D1::ArcSegment(D2D1::Point2F(l, b - k), D2D1::SizeF(k, k), 0, D2D1_SWEEP_DIRECTION_CLOCKWISE, D2D1_ARC_SIZE_SMALL));
  s->AddLine(D2D1::Point2F(l, top + k));
  s->AddArc(D2D1::ArcSegment(D2D1::Point2F(l + k, top), D2D1::SizeF(k, k), 0, D2D1_SWEEP_DIRECTION_CLOCKWISE, D2D1_ARC_SIZE_SMALL));
  s->EndFigure(D2D1_FIGURE_END_CLOSED);
  // Status light: a hole in the unit.
  const float cx = 594, cy = top + 41, rr = 13;
  s->BeginFigure(D2D1::Point2F(cx - rr, cy), D2D1_FIGURE_BEGIN_FILLED);
  s->AddArc(D2D1::ArcSegment(D2D1::Point2F(cx + rr, cy), D2D1::SizeF(rr, rr), 0, D2D1_SWEEP_DIRECTION_CLOCKWISE, D2D1_ARC_SIZE_SMALL));
  s->AddArc(D2D1::ArcSegment(D2D1::Point2F(cx - rr, cy), D2D1::SizeF(rr, rr), 0, D2D1_SWEEP_DIRECTION_CLOCKWISE, D2D1_ARC_SIZE_SMALL));
  s->EndFigure(D2D1_FIGURE_END_CLOSED);
}

void DrawMark(ID2D1RenderTarget* rt, float cx, float cy, float size) {
  ComPtr<ID2D1PathGeometry> geo;
  g_gfx.d2d->CreatePathGeometry(&geo);
  ComPtr<ID2D1GeometrySink> s;
  geo->Open(&s);
  s->SetFillMode(D2D1_FILL_MODE_ALTERNATE);
  AddAlmond(s.Get(), 152, 872, 384.2f);
  AddAlmond(s.Get(), 240, 784, 311.2f);
  AddUnit(s.Get(), 420);
  AddUnit(s.Get(), 522);
  s->Close();
  const D2D1_GRADIENT_STOP stops[] = {{0.f, Rgb(0xF3DFA9)}, {0.5f, Rgb(0xCFA95F)}, {1.f, Rgb(0x9A7532)}};
  ComPtr<ID2D1GradientStopCollection> sc;
  rt->CreateGradientStopCollection(stops, 3, &sc);
  ComPtr<ID2D1LinearGradientBrush> brush;
  rt->CreateLinearGradientBrush(D2D1::LinearGradientBrushProperties(D2D1::Point2F(0, 0), D2D1::Point2F(1024, 1024)), sc.Get(), &brush);
  D2D1_MATRIX_3X2_F old;
  rt->GetTransform(&old);
  const float k = size / 1024.f;
  rt->SetTransform(D2D1::Matrix3x2F::Scale(k, k) * D2D1::Matrix3x2F::Translation(cx - size / 2, cy - size / 2) * old);
  rt->FillGeometry(geo.Get(), brush.Get());
  rt->SetTransform(old);
}

enum class Kind { Primary, Ghost, Danger };

void Button(ID2D1RenderTarget* rt, const View& v, int id, const D2D1_RECT_F& r, const std::wstring& label, Kind kind) {
  const bool hover = v.hover == id;
  switch (kind) {
    case Kind::Primary:
      Fill(rt, r, hover ? col::goldHover : col::gold, 12);
      break;
    case Kind::Danger:
      Fill(rt, r, hover ? col::criticalHover : col::critical, 12);
      break;
    case Kind::Ghost:
      if (hover) Fill(rt, r, col::surface, 12);
      Stroke(rt, D2D1::RectF(r.left + 0.5f, r.top + 0.5f, r.right - 0.5f, r.bottom - 0.5f), col::line2, 12);
      break;
  }
  const uint32_t ink = kind == Kind::Primary ? col::goldInk : kind == Kind::Danger ? col::criticalInk : col::soft;
  auto l = Layout(label, r.right - r.left, 14.5f, DWRITE_FONT_WEIGHT_SEMI_BOLD, false, DWRITE_TEXT_ALIGNMENT_CENTER);
  DWRITE_TEXT_METRICS m;
  l->GetMetrics(&m);
  ComPtr<ID2D1SolidColorBrush> b;
  rt->CreateSolidColorBrush(Rgb(ink), &b);
  rt->DrawTextLayout(D2D1::Point2F(r.left, r.top + (r.bottom - r.top - m.height) / 2), l.Get(), b.Get());
  g_controls.push_back({id, r});
}

/// A switch with its label (and an optional second, muted line). Returns the row height.
float Toggle(ID2D1RenderTarget* rt, const View& v, int id, float x, float y, float width, bool on, const std::wstring& label,
             const std::wstring& sub = {}) {
  const D2D1_RECT_F track = D2D1::RectF(x, y + 1, x + 40, y + 23);
  Fill(rt, track, on ? col::gold : (v.hover == id ? col::line2 : col::track), 11);
  const float kx = on ? track.right - 11 : track.left + 11;
  ComPtr<ID2D1SolidColorBrush> knob;
  rt->CreateSolidColorBrush(Rgb(on ? col::goldInk : col::muted), &knob);
  rt->FillEllipse(D2D1::Ellipse(D2D1::Point2F(kx, y + 12), 8, 8), knob.Get());
  float h = Text(rt, label, x + 54, y + 2, width - 54, 14, DWRITE_FONT_WEIGHT_NORMAL, v.hover == id ? col::text : col::soft);
  if (!sub.empty()) h += 3 + Text(rt, sub, x + 54, y + 4 + h, width - 54, 12.5f, DWRITE_FONT_WEIGHT_NORMAL, col::muted);
  const float rowH = std::max(24.f, h + 2);
  g_controls.push_back({id, D2D1::RectF(x - 6, y - 6, x + width, y + rowH + 6)});
  return rowH;
}

void Bar(ID2D1RenderTarget* rt, float x, float y, float width, float value) {
  Fill(rt, D2D1::RectF(x, y, x + width, y + 8), col::track, 4);
  const float w = std::clamp(value, 0.f, 1.f) * width;
  if (w < 1) return;
  const D2D1_GRADIENT_STOP stops[] = {{0.f, Rgb(0xCFA95F)}, {1.f, Rgb(0xF3DFA9)}};
  ComPtr<ID2D1GradientStopCollection> sc;
  rt->CreateGradientStopCollection(stops, 2, &sc);
  ComPtr<ID2D1LinearGradientBrush> b;
  rt->CreateLinearGradientBrush(D2D1::LinearGradientBrushProperties(D2D1::Point2F(x, 0), D2D1::Point2F(x + width, 0)), sc.Get(), &b);
  rt->FillRoundedRectangle(D2D1::RoundedRect(D2D1::RectF(x, y, x + std::max(w, 8.f), y + 8), 4, 4), b.Get());
}

void StateIcon(ID2D1RenderTarget* rt, float cx, float cy, bool good) {
  const uint32_t c = good ? col::ok : col::critical;
  ComPtr<ID2D1SolidColorBrush> soft, b;
  rt->CreateSolidColorBrush(Rgb(c, 0.12f), &soft);
  rt->CreateSolidColorBrush(Rgb(c), &b);
  rt->FillEllipse(D2D1::Ellipse(D2D1::Point2F(cx, cy), 28, 28), soft.Get());
  rt->DrawEllipse(D2D1::Ellipse(D2D1::Point2F(cx, cy), 27, 27), b.Get(), 1.6f);
  ComPtr<ID2D1StrokeStyle> round;
  g_gfx.d2d->CreateStrokeStyle(D2D1::StrokeStyleProperties(D2D1_CAP_STYLE_ROUND, D2D1_CAP_STYLE_ROUND, D2D1_CAP_STYLE_ROUND,
                                                           D2D1_LINE_JOIN_ROUND), nullptr, 0, &round);
  if (good) {
    rt->DrawLine(D2D1::Point2F(cx - 10, cy + 1), D2D1::Point2F(cx - 3, cy + 8), b.Get(), 2.6f, round.Get());
    rt->DrawLine(D2D1::Point2F(cx - 3, cy + 8), D2D1::Point2F(cx + 11, cy - 7), b.Get(), 2.6f, round.Get());
  } else {
    rt->DrawLine(D2D1::Point2F(cx, cy - 11), D2D1::Point2F(cx, cy + 3), b.Get(), 2.6f, round.Get());
    rt->FillEllipse(D2D1::Ellipse(D2D1::Point2F(cx, cy + 10), 1.8f, 1.8f), b.Get());
  }
}

void WindowButtons(ID2D1RenderTarget* rt, const View& v, bool canClose) {
  const D2D1_RECT_F mini = D2D1::RectF(kW - 92, 10, kW - 54, 42), close = D2D1::RectF(kW - 50, 10, kW - 12, 42);
  if (v.hover == kMinimize) Fill(rt, mini, col::surface, 8);
  if (canClose && v.hover == kClose) Fill(rt, close, 0x3A1F1C, 8);
  ComPtr<ID2D1SolidColorBrush> b;
  rt->CreateSolidColorBrush(Rgb(col::muted), &b);
  rt->DrawLine(D2D1::Point2F(mini.left + 14, 26.5f), D2D1::Point2F(mini.right - 14, 26.5f), b.Get(), 1.3f);
  if (canClose) {
    if (v.hover == kClose) b->SetColor(Rgb(col::critical));
    rt->DrawLine(D2D1::Point2F(close.left + 14, 21), D2D1::Point2F(close.right - 14, 32), b.Get(), 1.3f);
    rt->DrawLine(D2D1::Point2F(close.right - 14, 21), D2D1::Point2F(close.left + 14, 32), b.Get(), 1.3f);
    g_controls.push_back({kClose, close});
  }
  g_controls.push_back({kMinimize, mini});
}

void Hero(ID2D1RenderTarget* rt, const View& v) {
  Fill(rt, D2D1::RectF(0, 0, kHero, kH), col::hero);
  const D2D1_GRADIENT_STOP stops[] = {{0.f, Rgb(0xDFBD72, 0.20f)}, {0.55f, Rgb(0xDFBD72, 0.05f)}, {1.f, Rgb(0xDFBD72, 0.f)}};
  ComPtr<ID2D1GradientStopCollection> sc;
  rt->CreateGradientStopCollection(stops, 3, &sc);
  ComPtr<ID2D1RadialGradientBrush> glow;
  rt->CreateRadialGradientBrush(D2D1::RadialGradientBrushProperties(D2D1::Point2F(kHero / 2, 196), D2D1::Point2F(0, 0), 230, 230),
                                sc.Get(), &glow);
  rt->FillRectangle(D2D1::RectF(0, 0, kHero, kH), glow.Get());
  DrawMark(rt, kHero / 2, 196, 176);
  Text(rt, L"XDC Vigil", 0, 282, kHero, 25, DWRITE_FONT_WEIGHT_BOLD, col::text, true, DWRITE_TEXT_ALIGNMENT_CENTER);
  Text(rt, L"X Delta Core", 0, 318, kHero, 13, DWRITE_FONT_WEIGHT_NORMAL, col::muted, false, DWRITE_TEXT_ALIGNMENT_CENTER);
  Fill(rt, D2D1::RectF(kHero / 2 - 22, kH - 62, kHero / 2 + 22, kH - 61), col::gold, 0, 0.8f);
  if (!v.version.empty()) {
    Text(rt, std::wstring(tr(L"Versão ", L"Version ")) + v.version, 0, kH - 48, kHero, 12, DWRITE_FONT_WEIGHT_NORMAL, col::muted, false,
         DWRITE_TEXT_ALIGNMENT_CENTER);
  }
  Fill(rt, D2D1::RectF(kHero, 0, kHero + 1, kH), 0x161B1E);
}

void Draw(ID2D1RenderTarget* rt, const View& v) {
  g_controls.clear();
  rt->Clear(Rgb(col::bg));
  Hero(rt, v);
  const float x = kHero + 48, w = kW - x - 48;
  const bool busy = v.page == Page::Progress || v.page == Page::UProgress;
  WindowButtons(rt, v, !busy);
  const bool update = !v.installed.empty();
  const float by = kH - 48 - 46;  // Buttons row.
  auto eyebrow = [&](const wchar_t* s) { Text(rt, s, x, 62, w, 11.5f, DWRITE_FONT_WEIGHT_SEMI_BOLD, col::gold); };
  auto title = [&](const std::wstring& s, float y) { return Text(rt, s, x, y, w, 27, DWRITE_FONT_WEIGHT_BOLD, col::text, true); };
  auto body = [&](const std::wstring& s, float y, uint32_t c = col::soft) {
    return Text(rt, s, x, y, w, 14.5f, DWRITE_FONT_WEIGHT_NORMAL, c, false, DWRITE_TEXT_ALIGNMENT_LEADING, 1.08f);
  };
  auto buttons = [&](const std::wstring& ghost, const std::wstring& main, Kind kind) {
    const float mw = 150, gw = 120;
    Button(rt, v, kPrimary, D2D1::RectF(kW - 48 - mw, by, kW - 48, by + 46), main, kind);
    if (!ghost.empty()) Button(rt, v, kSecondary, D2D1::RectF(kW - 48 - mw - 12 - gw, by, kW - 48 - mw - 12, by + 46), ghost, Kind::Ghost);
  };

  // "Novidades": the release notes the app passed with --notes (plain text, a few lines).
  auto notesBlock = [&](float y) {
    if (v.notes.empty()) return;
    Text(rt, tr(L"NOVIDADES", L"WHAT'S NEW"), x, y, w, 11, DWRITE_FONT_WEIGHT_SEMI_BOLD, col::gold);
    Text(rt, v.notes, x, y + 20, w, 13, DWRITE_FONT_WEIGHT_NORMAL, col::soft, false, DWRITE_TEXT_ALIGNMENT_LEADING, 1.1f);
  };
  switch (v.page) {
    case Page::Welcome: {
      eyebrow(update ? tr(L"ATUALIZAÇÃO", L"UPDATE") : tr(L"INSTALAÇÃO", L"SETUP"));
      float y = 84 + title(update ? tr(L"Atualizar o XDC Vigil", L"Update XDC Vigil") : tr(L"Instalar o XDC Vigil", L"Install XDC Vigil"), 82);
      y += 10;
      std::wstring intro = update
          ? std::wstring(tr(L"Tem a versão ", L"You have version ")) + v.installed + tr(L". Esta instala a ", L". This installs ") + v.version +
                tr(L" e mantém os seus servidores, a chave deste computador e as ligações a telemóveis.",
                   L" and keeps your servers, this computer's key and its phone links.")
          : tr(L"O Vigil vigia os seus servidores Keel a partir de uma barra discreta no topo do ecrã. Instala-se só para "
               L"este utilizador, sem administrador, e atualiza-se sozinho com versões assinadas pela X Delta Core.",
               L"Vigil watches your Keel servers from a discreet strip at the top of the screen. It installs for this user "
               L"only, without administrator rights, and updates itself with releases signed by X Delta Core.");
      y += body(intro, y) + 28;
      y += Toggle(rt, v, kToggle1, x, y, w, v.autostart, tr(L"Iniciar com o Windows", L"Start with Windows")) + 18;
      y += Toggle(rt, v, kToggle2, x, y, w, v.desktopIcon, tr(L"Atalho no ambiente de trabalho", L"Desktop shortcut")) + 26;
      Text(rt, std::wstring(tr(L"Pasta  ", L"Folder  ")) + v.location, x, y, w, 12, DWRITE_FONT_WEIGHT_NORMAL, col::muted);
      buttons(tr(L"Cancelar", L"Cancel"), update ? tr(L"Atualizar", L"Update") : tr(L"Instalar", L"Install"), Kind::Primary);
      break;
    }
    case Page::Progress:
    case Page::UProgress: {
      const bool un = v.page == Page::UProgress;
      eyebrow(un ? tr(L"DESINSTALAÇÃO", L"UNINSTALL") : update ? tr(L"ATUALIZAÇÃO", L"UPDATE") : tr(L"INSTALAÇÃO", L"SETUP"));
      title(un ? tr(L"A remover o XDC Vigil", L"Removing XDC Vigil")
               : v.updateMode ? std::wstring(tr(L"Atualizar de ", L"Update from ")) + v.installed + tr(L" para ", L" to ") + v.version
               : update ? tr(L"A atualizar o XDC Vigil", L"Updating XDC Vigil") : tr(L"A instalar o XDC Vigil", L"Installing XDC Vigil"),
            82);
      const int pct = static_cast<int>(std::lround(v.progress * 100));
      Text(rt, std::to_wstring(pct), x, 176, w, 64, DWRITE_FONT_WEIGHT_SEMI_LIGHT, col::gold, true);
      auto l = Layout(std::to_wstring(pct), w, 64, DWRITE_FONT_WEIGHT_SEMI_LIGHT, true);
      DWRITE_TEXT_METRICS m;
      l->GetMetrics(&m);
      Text(rt, L"%", x + m.width + 6, 208, 40, 24, DWRITE_FONT_WEIGHT_NORMAL, col::muted, true);
      Bar(rt, x, 276, w, v.progress);
      Text(rt, v.step, x, 298, w, 13.5f, DWRITE_FONT_WEIGHT_NORMAL, col::muted);
      if (v.updateMode) notesBlock(330);
      break;
    }
    case Page::Done: {
      StateIcon(rt, x + 28, 112, true);
      float y = 168;
      y += title(update ? tr(L"O XDC Vigil foi atualizado", L"XDC Vigil was updated") : tr(L"O XDC Vigil está pronto", L"XDC Vigil is ready"), y) + 10;
      if (v.updateMode) {
        y += body(std::wstring(tr(L"Versão ", L"Version ")) + v.version + tr(L" instalada e a funcionar. Os seus servidores e ligações foram mantidos.",
                                                                              L" installed and running. Your servers and links were kept.")),
                  y) + 6;
        notesBlock(y);
        buttons(L"", tr(L"Concluir", L"Finish"), Kind::Primary);
        break;
      }
      body(tr(L"O Vigil fica no topo do ecrã. Clique na barra, ou carregue em Ctrl⁠+⁠Alt⁠+⁠V, para abrir a frota. "
              L"Atualiza-se sozinho a partir das Definições.",
              L"Vigil sits at the top of the screen. Click the strip, or press Ctrl⁠+⁠Alt⁠+⁠V, to open the fleet. "
              L"It updates itself from Settings."),
           y);
      buttons(tr(L"Fechar", L"Close"), tr(L"Abrir o Vigil", L"Open Vigil"), Kind::Primary);
      break;
    }
    case Page::Error: {
      StateIcon(rt, x + 28, 112, false);
      float y = 168;
      y += title(v.updateMode ? tr(L"A atualização não terminou", L"The update did not finish")
                              : tr(L"A instalação não terminou", L"Setup did not finish"),
                 y) + 10;
      y += body(v.error, y) + 10;
      body(tr(L"Nada foi alterado na versão instalada. O registo está em %TEMP%\\vigil-setup.log.",
              L"The installed version was not changed. The log is in %TEMP%\\vigil-setup.log."),
           y, col::muted);
      buttons(tr(L"Fechar", L"Close"), tr(L"Tentar de novo", L"Try again"), Kind::Primary);
      break;
    }
    case Page::UConfirm: {
      eyebrow(tr(L"DESINSTALAÇÃO", L"UNINSTALL"));
      float y = 84 + title(tr(L"Remover o XDC Vigil?", L"Remove XDC Vigil?"), 82);
      y += 10;
      y += body(tr(L"O Vigil é removido deste computador. O acesso deste computador aos servidores continua registado no Keel "
                   L"até o revogar lá (Definições › Vigil).",
                   L"Vigil is removed from this computer. This computer's access to your servers stays registered in Keel "
                   L"until you revoke it there (Settings › Vigil)."),
                y) + 28;
      Toggle(rt, v, kToggle1, x, y, w, v.removeData, tr(L"Apagar também os dados do Vigil", L"Also delete Vigil's data"),
             tr(L"Chave do dispositivo, servidores emparelhados e ligações a telemóveis. Para voltar a usar o Vigil aqui é "
                L"preciso emparelhar de novo.",
                L"Device key, paired servers and phone links. To use Vigil here again you will need to pair again."));
      buttons(tr(L"Cancelar", L"Cancel"), tr(L"Remover", L"Remove"), Kind::Danger);
      break;
    }
    case Page::UDone: {
      StateIcon(rt, x + 28, 112, v.error.empty());
      float y = 168;
      y += title(tr(L"O XDC Vigil foi removido", L"XDC Vigil was removed"), y) + 10;
      body(v.error.empty() ? std::wstring(v.removeData ? tr(L"Os dados do Vigil também foram apagados.", L"Vigil's data was deleted too.")
                                                       : tr(L"Os dados ficaram guardados: se voltar a instalar, os servidores continuam lá.",
                                                            L"Your data was kept: if you install again, your servers are still there."))
                           : v.error,
           y);
      buttons(L"", tr(L"Fechar", L"Close"), Kind::Primary);
      break;
    }
  }
  // Hairline frame (Windows 10 has no rounded, bordered popups).
  Stroke(rt, D2D1::RectF(0.5f, 0.5f, kW - 0.5f, kH - 0.5f), 0x1A2024, 0);
}

// ---- Window -------------------------------------------------------------------------------------------------------

constexpr UINT kMsgProgress = WM_APP + 1, kMsgFinished = WM_APP + 2;

struct App {
  HWND hwnd = nullptr;
  ComPtr<ID2D1HwndRenderTarget> rt;
  View view;
  Options options;
  Progress progress;
  bool uninstall = false;
  float dpi = 96;
  std::thread worker;
} g_app;

float Scale() { return g_app.dpi / 96.f; }

void CreateTarget() {
  if (g_app.rt) return;
  RECT rc;
  GetClientRect(g_app.hwnd, &rc);
  g_gfx.d2d->CreateHwndRenderTarget(
      D2D1::RenderTargetProperties(D2D1_RENDER_TARGET_TYPE_DEFAULT, D2D1::PixelFormat(), g_app.dpi, g_app.dpi),
      D2D1::HwndRenderTargetProperties(g_app.hwnd, D2D1::SizeU(rc.right, rc.bottom)), &g_app.rt);
  if (g_app.rt) g_app.rt->SetTextAntialiasMode(D2D1_TEXT_ANTIALIAS_MODE_GRAYSCALE);
}

void Paint() {
  CreateTarget();
  if (!g_app.rt) return;
  g_app.view.progress = g_app.progress.value;
  g_app.view.step = g_app.progress.Step();
  g_app.rt->BeginDraw();
  Draw(g_app.rt.Get(), g_app.view);
  if (g_app.rt->EndDraw() == D2DERR_RECREATE_TARGET) g_app.rt.Reset();
}

int HitControl(LPARAM lp, bool screen) {
  POINT pt{GET_X_LPARAM(lp), GET_Y_LPARAM(lp)};
  if (screen) ScreenToClient(g_app.hwnd, &pt);
  const float x = pt.x / Scale(), y = pt.y / Scale();
  for (auto it = g_controls.rbegin(); it != g_controls.rend(); ++it) {
    if (x >= it->r.left && x <= it->r.right && y >= it->r.top && y <= it->r.bottom) return it->id;
  }
  return kNone;
}

void StartWork() {
  if (g_app.worker.joinable()) g_app.worker.join();
  g_app.progress.Set(0, L"");
  g_app.view.page = g_app.uninstall ? Page::UProgress : Page::Progress;
  InvalidateRect(g_app.hwnd, nullptr, FALSE);
  g_app.worker = std::thread([] {
    CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    std::thread ticker([] {
      while (g_app.progress.value < 1.0f) {
        PostMessageW(g_app.hwnd, kMsgProgress, 0, 0);
        Sleep(60);
      }
    });
    std::wstring err;
    try {
      err = g_app.uninstall ? Uninstall(g_app.options, g_app.progress) : Install(g_app.options, g_app.progress);
    } catch (const std::exception& e) {
      err = Wide(e.what());
    }
    if (!err.empty()) Log(L"failed: " + err);
    g_app.progress.value = 1.0f;
    ticker.join();
    auto* copy = new std::wstring(err);
    PostMessageW(g_app.hwnd, kMsgFinished, 0, reinterpret_cast<LPARAM>(copy));
    CoUninitialize();
  });
}

void Click(int id) {
  View& v = g_app.view;
  switch (v.page) {
    case Page::Welcome:
      if (id == kToggle1) v.autostart = !v.autostart;
      if (id == kToggle2) v.desktopIcon = !v.desktopIcon;
      if (id == kSecondary) DestroyWindow(g_app.hwnd);
      if (id == kPrimary) {
        g_app.options.autostart = v.autostart;
        g_app.options.desktopIcon = v.desktopIcon;
        StartWork();
      }
      break;
    case Page::Done:
      if (id == kPrimary && !v.updateMode) LaunchVigil();
      if (id == kPrimary || id == kSecondary) DestroyWindow(g_app.hwnd);
      break;
    case Page::Error:
      if (id == kPrimary) StartWork();
      if (id == kSecondary) DestroyWindow(g_app.hwnd);
      break;
    case Page::UConfirm:
      if (id == kToggle1) v.removeData = !v.removeData;
      if (id == kSecondary) DestroyWindow(g_app.hwnd);
      if (id == kPrimary) {
        g_app.options.removeData = v.removeData;
        StartWork();
      }
      break;
    case Page::UDone:
      if (id == kPrimary) DestroyWindow(g_app.hwnd);
      break;
    default:
      break;
  }
  if (id == kClose && v.page != Page::Progress && v.page != Page::UProgress) DestroyWindow(g_app.hwnd);
  if (id == kMinimize) ShowWindow(g_app.hwnd, SW_MINIMIZE);
  InvalidateRect(g_app.hwnd, nullptr, FALSE);
}

LRESULT CALLBACK WndProc(HWND hwnd, UINT msg, WPARAM wp, LPARAM lp) {
  switch (msg) {
    case WM_NCHITTEST: {
      const LRESULT hit = DefWindowProcW(hwnd, msg, wp, lp);
      if (hit != HTCLIENT) return hit;
      // Anything that is not a control drags the window.
      return HitControl(lp, true) == kNone ? HTCAPTION : HTCLIENT;
    }
    case WM_NCLBUTTONDBLCLK:
      return 0;  // No maximise.
    case WM_MOUSEMOVE: {
      const int h = HitControl(lp, false);
      if (h != g_app.view.hover) {
        g_app.view.hover = h;
        InvalidateRect(hwnd, nullptr, FALSE);
      }
      SetCursor(LoadCursor(nullptr, h ? IDC_HAND : IDC_ARROW));
      TRACKMOUSEEVENT t{sizeof(t), TME_LEAVE, hwnd, 0};
      TrackMouseEvent(&t);
      return 0;
    }
    case WM_NCMOUSEMOVE:
    case WM_MOUSELEAVE:
      if (g_app.view.hover != kNone) {
        g_app.view.hover = kNone;
        InvalidateRect(hwnd, nullptr, FALSE);
      }
      return 0;
    case WM_SETCURSOR:
      if (LOWORD(lp) == HTCLIENT) return TRUE;
      break;
    case WM_LBUTTONUP: {
      const int id = HitControl(lp, false);
      if (id) Click(id);
      return 0;
    }
    case WM_KEYDOWN:
      if (wp == VK_RETURN) Click(kPrimary);
      if (wp == VK_ESCAPE && g_app.view.page != Page::Progress && g_app.view.page != Page::UProgress) Click(kSecondary);
      return 0;
    case WM_PAINT: {
      PAINTSTRUCT ps;
      BeginPaint(hwnd, &ps);
      Paint();
      EndPaint(hwnd, &ps);
      return 0;
    }
    case WM_SIZE:
      if (g_app.rt) g_app.rt->Resize(D2D1::SizeU(LOWORD(lp), HIWORD(lp)));
      return 0;
    case WM_DPICHANGED: {
      g_app.dpi = static_cast<float>(HIWORD(wp));
      const RECT* r = reinterpret_cast<const RECT*>(lp);
      SetWindowPos(hwnd, nullptr, r->left, r->top, r->right - r->left, r->bottom - r->top, SWP_NOZORDER | SWP_NOACTIVATE);
      g_app.rt.Reset();
      InvalidateRect(hwnd, nullptr, FALSE);
      return 0;
    }
    case kMsgProgress:
      InvalidateRect(hwnd, nullptr, FALSE);
      return 0;
    case kMsgFinished: {
      std::unique_ptr<std::wstring> err(reinterpret_cast<std::wstring*>(lp));
      g_app.view.error = *err;
      if (g_app.uninstall) {
        g_app.view.page = Page::UDone;
      } else {
        g_app.view.page = err->empty() ? Page::Done : Page::Error;
      }
      InvalidateRect(hwnd, nullptr, FALSE);
      return 0;
    }
    case WM_CLOSE:
      if (g_app.view.page == Page::Progress || g_app.view.page == Page::UProgress) return 0;
      DestroyWindow(hwnd);
      return 0;
    case WM_DESTROY:
      PostQuitMessage(0);
      return 0;
    default:
      break;
  }
  return DefWindowProcW(hwnd, msg, wp, lp);
}

int RunWindow(HINSTANCE inst) {
  WNDCLASSEXW wc{sizeof(wc)};
  wc.style = CS_DROPSHADOW;
  wc.lpfnWndProc = WndProc;
  wc.hInstance = inst;
  wc.hIcon = LoadIconW(inst, MAKEINTRESOURCEW(IDI_APP_ICON));
  wc.hIconSm = wc.hIcon;
  wc.hCursor = LoadCursor(nullptr, IDC_ARROW);
  wc.lpszClassName = L"XdcVigilSetup";
  RegisterClassExW(&wc);
  // Centre on the monitor under the cursor, at its scale.
  POINT cur;
  GetCursorPos(&cur);
  HMONITOR mon = MonitorFromPoint(cur, MONITOR_DEFAULTTOPRIMARY);
  MONITORINFO mi{sizeof(mi)};
  GetMonitorInfoW(mon, &mi);
  UINT dx = 96, dy = 96;
  using GetDpiForMonitorFn = HRESULT(WINAPI*)(HMONITOR, int, UINT*, UINT*);
  if (HMODULE shcore = LoadLibraryW(L"shcore.dll")) {
    if (auto fn = reinterpret_cast<GetDpiForMonitorFn>(GetProcAddress(shcore, "GetDpiForMonitor"))) fn(mon, 0, &dx, &dy);
  }
  g_app.dpi = static_cast<float>(dx);
  const int w = static_cast<int>(kW * Scale()), h = static_cast<int>(kH * Scale());
  const RECT& wa = mi.rcWork;
  const std::wstring caption = g_app.uninstall ? tr(L"Desinstalar o XDC Vigil", L"Uninstall XDC Vigil")
                               : g_app.options.update ? tr(L"Atualizar o XDC Vigil", L"Update XDC Vigil")
                                                      : tr(L"Instalar o XDC Vigil", L"Install XDC Vigil");
  g_app.hwnd = CreateWindowExW(WS_EX_APPWINDOW, wc.lpszClassName, caption.c_str(), WS_POPUP | WS_MINIMIZEBOX | WS_SYSMENU,
                               wa.left + (wa.right - wa.left - w) / 2, wa.top + (wa.bottom - wa.top - h) / 2, w, h, nullptr,
                               nullptr, inst, nullptr);
  // Windows 11: rounded corners and the system border; Windows 10 keeps the square frame drawn in Draw().
  const DWORD round = 2;  // DWMWCP_ROUND
  DwmSetWindowAttribute(g_app.hwnd, 33 /* DWMWA_WINDOW_CORNER_PREFERENCE */, &round, sizeof(round));
  const BOOL dark = TRUE;
  DwmSetWindowAttribute(g_app.hwnd, 20 /* DWMWA_USE_IMMERSIVE_DARK_MODE */, &dark, sizeof(dark));
  ShowWindow(g_app.hwnd, SW_SHOW);
  UpdateWindow(g_app.hwnd);
  SetForegroundWindow(g_app.hwnd);
  if (g_app.options.update) StartWork();  // The app already asked the user: go straight to the progress page.
  MSG m;
  while (GetMessageW(&m, nullptr, 0, 0) > 0) {
    TranslateMessage(&m);
    DispatchMessageW(&m);
  }
  if (g_app.worker.joinable()) g_app.worker.join();
  return g_app.view.page == Page::Error ? 1 : 0;
}

// ---- Render (design review) -------------------------------------------------------------------------------------

int Render(const fs::path& dir) {
  std::error_code ec;
  fs::create_directories(dir, ec);
  ComPtr<IWICImagingFactory> wic;
  if (FAILED(CoCreateInstance(CLSID_WICImagingFactory, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&wic)))) return 5;
  struct Shot {
    const wchar_t* name;
    View v;
  };
  View base;
  base.version = L"0.1.57";
  base.location = L"%LOCALAPPDATA%\\Programs\\Vigil";
  std::vector<Shot> shots;
  shots.push_back({L"1-welcome", base});
  View upd = base;
  upd.installed = L"0.1.56";
  upd.autostart = true;
  shots.push_back({L"2-welcome-update", upd});
  View hov = base;
  hov.hover = kPrimary;
  hov.desktopIcon = true;
  shots.push_back({L"3-welcome-hover", hov});
  View prog = base;
  prog.page = Page::Progress;
  prog.progress = 0.46f;
  prog.step = tr(L"A copiar os ficheiros…", L"Copying files…");
  shots.push_back({L"4-progress", prog});
  View done = base;
  done.page = Page::Done;
  shots.push_back({L"5-done", done});
  View err = base;
  err.page = Page::Error;
  err.error = tr(L"O Vigil está a ser usado por outro programa. Feche-o e tente de novo.", L"Vigil is in use by another program. Close it and try again.");
  shots.push_back({L"6-error", err});
  View uc = base;
  uc.page = Page::UConfirm;
  shots.push_back({L"7-uninstall", uc});
  View ud = base;
  ud.page = Page::UDone;
  shots.push_back({L"8-uninstalled", ud});
  for (auto& s : shots) {
    const UINT pw = static_cast<UINT>(kW * 2), ph = static_cast<UINT>(kH * 2);
    ComPtr<IWICBitmap> bmp;
    wic->CreateBitmap(pw, ph, GUID_WICPixelFormat32bppPBGRA, WICBitmapCacheOnLoad, &bmp);
    ComPtr<ID2D1RenderTarget> rt;
    g_gfx.d2d->CreateWicBitmapRenderTarget(
        bmp.Get(), D2D1::RenderTargetProperties(D2D1_RENDER_TARGET_TYPE_DEFAULT, D2D1::PixelFormat(DXGI_FORMAT_B8G8R8A8_UNORM, D2D1_ALPHA_MODE_PREMULTIPLIED), 192, 192),
        &rt);
    if (!rt) return 5;
    rt->BeginDraw();
    Draw(rt.Get(), s.v);
    rt->EndDraw();
    ComPtr<IWICStream> stream;
    wic->CreateStream(&stream);
    const fs::path out = dir / (std::wstring(s.name) + L".png");
    stream->InitializeFromFilename(out.c_str(), GENERIC_WRITE);
    ComPtr<IWICBitmapEncoder> enc;
    wic->CreateEncoder(GUID_ContainerFormatPng, nullptr, &enc);
    enc->Initialize(stream.Get(), WICBitmapEncoderNoCache);
    ComPtr<IWICBitmapFrameEncode> frame;
    enc->CreateNewFrame(&frame, nullptr);
    frame->Initialize(nullptr);
    frame->SetSize(pw, ph);
    WICPixelFormatGUID pf = GUID_WICPixelFormat32bppBGRA;
    frame->SetPixelFormat(&pf);
    frame->WriteSource(bmp.Get(), nullptr);
    frame->Commit();
    enc->Commit();
  }
  return 0;
}

}  // namespace

int WINAPI wWinMain(HINSTANCE inst, HINSTANCE, PWSTR, int) {
  CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
  g_pt = PRIMARYLANGID(GetUserDefaultUILanguage()) == LANG_PORTUGUESE;
  int argc = 0;
  LPWSTR* argv = CommandLineToArgvW(GetCommandLineW(), &argc);
  std::vector<std::wstring> args(argv + 1, argv + argc);
  LocalFree(argv);
  auto has = [&](const wchar_t* a) { return std::find(args.begin(), args.end(), a) != args.end(); };
  for (const auto& a : args) {
    if (a == L"--lang=en") g_pt = false;
    if (a == L"--lang=pt") g_pt = true;
  }
  InitGfx();

  if (args.size() >= 4 && args[0] == L"--pack") return Pack(args[1], args[2], args[3]);
  if (args.size() >= 2 && args[0] == L"--render") return Render(args[1]);

  const bool silent = has(L"--silent") || has(L"/S") || has(L"/VERYSILENT") || has(L"/SILENT");
  g_app.uninstall = has(L"--uninstall") || !HasPayload();
  // Update mode: `--update [--from X] [--wait-pid N] [--relaunch] [--notes file]`; keeps the user's autostart / desktop shortcut.
  Options& uo = g_app.options;
  uo.update = has(L"--update") && !g_app.uninstall;
  if (uo.update) {
    uo.relaunch = has(L"--relaunch");
    std::wstring notesFile;
    for (size_t i = 0; i + 1 < args.size(); ++i) {
      if (args[i] == L"--from") uo.from = args[i + 1];
      if (args[i] == L"--wait-pid") uo.waitPid = static_cast<DWORD>(_wtoi(args[i + 1].c_str()));
      if (args[i] == L"--notes") notesFile = args[i + 1];
    }
    const Paths up = GetPaths();
    uo.autostart = AutostartSet();
    uo.desktopIcon = fs::exists(up.desktop);
    if (!notesFile.empty()) {
      std::ifstream nf(fs::path(notesFile), std::ios::binary);
      std::string raw((std::istreambuf_iterator<char>(nf)), std::istreambuf_iterator<char>());
      if (raw.size() > 600) raw.resize(600);
      g_app.view.notes = Wide(raw);
    }
  }
  const Paths p = GetPaths();
  if (g_app.uninstall && !fs::exists(p.app) && RegString(HKEY_CURRENT_USER, kUninstallKey, L"DisplayVersion").empty() && !silent) {
    // Nothing installed and no payload: still offer the uninstall screen (it cleans leftovers).
    Log(L"uninstall: nothing installed");
  }

  if (silent) {
    Options o;
    o.autostart = has(L"--autostart");
    o.desktopIcon = has(L"--desktop-icon");
    o.removeData = has(L"--remove-data");
    Progress pr;
    const std::wstring err = g_app.uninstall ? Uninstall(o, pr) : Install(o, pr);
    if (g_app.uninstall && Lower(SelfPath().wstring()) == Lower(p.uninstallExe.wstring())) ScheduleSelfDelete(p);
    if (!err.empty()) Log(L"failed: " + err);
    return err.empty() ? 0 : 1;
  }

  View& v = g_app.view;
  v.version = g_app.uninstall ? RegString(HKEY_CURRENT_USER, kUninstallKey, L"DisplayVersion") : PayloadVersion();
  v.location = L"%LOCALAPPDATA%\\Programs\\Vigil";
  if (g_app.uninstall) {
    v.page = Page::UConfirm;
  } else {
    const std::wstring installed = RegString(HKEY_CURRENT_USER, kUninstallKey, L"DisplayVersion");
    if (!installed.empty() && fs::exists(p.app / L"vigil.exe")) v.installed = installed;
    v.autostart = AutostartSet();
    v.desktopIcon = fs::exists(p.desktop);
    v.page = Page::Welcome;
    if (g_app.options.update) {
      v.updateMode = true;
      if (!g_app.options.from.empty()) v.installed = g_app.options.from;
      if (v.installed.empty()) v.installed = L"?";  // Only so the screens read as an update.
      v.page = Page::Progress;
    }
  }
  const int rc = RunWindow(inst);
  if (g_app.uninstall && v.page == Page::UDone && Lower(SelfPath().wstring()) == Lower(p.uninstallExe.wstring())) ScheduleSelfDelete(p);
  CoUninitialize();
  return rc;
}
