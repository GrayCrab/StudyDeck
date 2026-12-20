#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>
#include <mmsystem.h>
#pragma comment(lib, "winmm.lib")

#include "flutter_window.h"
#include "utils.h"
#include "../../native/companion.h"
#include "../../native/fullscreen.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  bool mini = !command_line_arguments.empty() && command_line_arguments[0] == "--companion";
  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  DeskWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(mini ? L"StudyDeck Mini" : L"StudyDeck", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);
  if (mini) window.Attach();
  FocusWindow focus(window, mini);
  std::vector<uint8_t> chime;
  DeskWindow::Channel sound(window.messenger(), "studydeck/sound",
      &flutter::StandardMethodCodec::GetInstance());
  sound.SetMethodCallHandler([&chime](const auto& call, auto result) {
    const auto* wav = std::get_if<std::vector<uint8_t>>(call.arguments());
    if (wav && wav->size() == 44144) {
      PlaySoundW(nullptr, nullptr, 0);
      chime = *wav;
      PlaySoundW(reinterpret_cast<LPCWSTR>(chime.data()), nullptr,
                 SND_MEMORY | SND_ASYNC | SND_NODEFAULT);
    }
    result->Success();
  });

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  PlaySoundW(nullptr, nullptr, 0);
  ::CoUninitialize();
  return EXIT_SUCCESS;
}
