# XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:21149edc881ea5f3 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
# Vigil's own Windows installer and uninstaller (vigil_setup.cpp). Standalone: no Flutter, static C runtime,
# so the installer runs on a clean Windows 10/11 without any redistributable.
#
#   cmake -S app/windows/setup -B build/setup -A x64
#   cmake --build build/setup --config Release
#   build/setup/Release/vigil_setup.exe --pack app/build/windows/x64/runner/Release <version> Vigil-Setup-x64.exe
cmake_minimum_required(VERSION 3.20)
project(vigil_setup LANGUAGES CXX RC)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")

add_executable(vigil_setup WIN32 vigil_setup.cpp vigil_setup.rc)
target_compile_definitions(vigil_setup PRIVATE UNICODE _UNICODE)
target_compile_options(vigil_setup PRIVATE /W4 /utf-8 /permissive- /EHsc)
# The manifest is in vigil_setup.rc (asInvoker, per-monitor DPI).
target_link_options(vigil_setup PRIVATE /MANIFEST:NO)
target_link_libraries(vigil_setup PRIVATE d2d1 dwrite windowscodecs cabinet dwmapi shell32 ole32 uuid advapi32 user32 gdi32)
