#pragma once
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <memory>
#include "../windows/runner/flutter_window.h"

// This runner is used only by the read-only desktop companion process.
class DeskWindow : public FlutterWindow {
 public:
  explicit DeskWindow(const flutter::DartProject& project) : FlutterWindow(project) {}
  using Channel = flutter::MethodChannel<flutter::EncodableValue>;
  std::unique_ptr<Channel> channel;
  void Attach() {
    auto hwnd = GetHandle();
    SetWindowLongPtr(hwnd, GWL_STYLE, WS_POPUP | WS_CLIPCHILDREN);
    SetWindowLongPtr(hwnd, GWL_EXSTYLE, WS_EX_TOOLWINDOW);
    RECT work{};
    SystemParametersInfo(SPI_GETWORKAREA, 0, &work, 0);
    int x = work.right - 344, y = work.bottom - 224;
    DWORD bytes = sizeof(RECT);
    RECT saved{};
    if (RegGetValueW(HKEY_CURRENT_USER, L"Software\\StudyDeck", L"Desk",
        RRF_RT_REG_BINARY, nullptr, &saved, &bytes) == ERROR_SUCCESS &&
        MonitorFromRect(&saved, MONITOR_DEFAULTTONULL)) {
      x = saved.left; y = saved.top;
    }
    SetWindowPos(hwnd, HWND_TOPMOST, x, y, MulDiv(320, GetDpiForWindow(hwnd), 96),
      MulDiv(200, GetDpiForWindow(hwnd), 96), SWP_FRAMECHANGED | SWP_NOACTIVATE);
    channel = std::make_unique<Channel>(messenger(), "studydeck/companion",
      &flutter::StandardMethodCodec::GetInstance());
    channel->SetMethodCallHandler([hwnd](const auto& call, auto result) {
      const auto& name = call.method_name();
      if (name == "pin") {
        SetWindowPos(hwnd, std::get<bool>(*call.arguments()) ? HWND_TOPMOST : HWND_NOTOPMOST,
          0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
      } else if (name == "drag" || name == "resize") {
        ReleaseCapture();
        PostMessage(hwnd, WM_NCLBUTTONDOWN, name == "drag" ? HTCAPTION : HTBOTTOMRIGHT, 0);
      } else if (name == "close") {
        PostMessage(hwnd, WM_CLOSE, 0, 0);
      }
      result->Success();
    });
  }
 protected:
  LRESULT MessageHandler(HWND hwnd, UINT message, WPARAM w, LPARAM l) noexcept override {
    if (channel && message == WM_GETMINMAXINFO) {
      auto info = reinterpret_cast<MINMAXINFO*>(l);
      info->ptMinTrackSize = {MulDiv(240, GetDpiForWindow(hwnd), 96),
                              MulDiv(150, GetDpiForWindow(hwnd), 96)};
      return 0;
    }
    if (channel && message == WM_EXITSIZEMOVE) {
      RECT rect{};
      GetWindowRect(hwnd, &rect);
      RegSetKeyValueW(HKEY_CURRENT_USER, L"Software\\StudyDeck", L"Desk",
        REG_BINARY, &rect, sizeof(rect));
    }
    return FlutterWindow::MessageHandler(hwnd, message, w, l);
  }
};
