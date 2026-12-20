#pragma once
#include "../windows/runner/flutter_window.h"
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

// Keep the same Flutter view and session while switching window styles.
class FocusWindow {
 public:
  FocusWindow(FlutterWindow& host, bool mini)
      : hwnd_(host.GetHandle()),
        channel_(host.messenger(), "studydeck/fullscreen",
                 &flutter::StandardMethodCodec::GetInstance()) {
    if (mini) return;
    channel_.SetMethodCallHandler([this](const auto& call, auto result) {
      if (call.method_name() == "enter") {
        if (!Enter()) {
          result->Error("fullscreen", "Cannot enter fullscreen");
          return;
        }
      } else if (call.method_name() == "leave") {
        Leave();
      } else {
        result->NotImplemented();
        return;
      }
      result->Success();
    });
  }
 private:
  bool Enter() {
    if (active_) return true;
    MONITORINFO info{};
    info.cbSize = sizeof(info);
    placement_.length = sizeof(placement_);
    if (!GetWindowPlacement(hwnd_, &placement_) ||
        !GetMonitorInfoW(MonitorFromWindow(hwnd_, MONITOR_DEFAULTTONEAREST), &info))
      return false;
    style_ = GetWindowLongPtrW(hwnd_, GWL_STYLE);
    if (IsZoomed(hwnd_)) ShowWindow(hwnd_, SW_RESTORE);
    active_ = true;
    SetWindowLongPtrW(hwnd_, GWL_STYLE,
        (style_ & ~(WS_OVERLAPPEDWINDOW | WS_MAXIMIZE)) | WS_POPUP);
    const RECT& r = info.rcMonitor;
    if (SetWindowPos(hwnd_, HWND_TOP, r.left, r.top, r.right-r.left,
                     r.bottom-r.top, SWP_FRAMECHANGED | SWP_NOOWNERZORDER))
      return true;
    Leave();
    return false;
  }
  void Leave() {
    if (!active_) return;
    active_ = false;
    SetWindowLongPtrW(hwnd_, GWL_STYLE, style_ & ~WS_MAXIMIZE);
    SetWindowPlacement(hwnd_, &placement_);
    SetWindowPos(hwnd_, nullptr, 0, 0, 0, 0,
        SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE);
  }
  HWND hwnd_;
  flutter::MethodChannel<flutter::EncodableValue> channel_;
  WINDOWPLACEMENT placement_{};
  LONG_PTR style_ = 0;
  bool active_ = false;
};
