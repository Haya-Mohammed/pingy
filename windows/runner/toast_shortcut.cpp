#include "toast_shortcut.h"

#include <windows.h>
#include <appmodel.h>
#include <atlbase.h>
#include <propkey.h>
#include <propvarutil.h>
#include <shlobj.h>
#include <shobjidl.h>

#include <string>

namespace {
constexpr wchar_t kAppUserModelId[] = L"RemindMe.App";
constexpr wchar_t kShortcutName[] = L"Pingy.lnk";
}  // namespace

bool EnsureToastShortcut() {
  UINT32 package_name_length = 0;
  if (GetCurrentPackageFullName(&package_name_length, nullptr) !=
      APPMODEL_ERROR_NO_PACKAGE) {
    return true;
  }

  if (FAILED(SetCurrentProcessExplicitAppUserModelID(kAppUserModelId))) {
    return false;
  }

  PWSTR programs_directory = nullptr;
  const HRESULT directory_result = SHGetKnownFolderPath(
      FOLDERID_Programs, KF_FLAG_CREATE, nullptr, &programs_directory);
  if (FAILED(directory_result)) {
    return false;
  }
  const std::wstring shortcut_path =
      std::wstring(programs_directory) + L"\\" + kShortcutName;
  CoTaskMemFree(programs_directory);

  wchar_t executable_path[MAX_PATH];
  if (GetModuleFileNameW(nullptr, executable_path, MAX_PATH) == 0) {
    return false;
  }

  CComPtr<IShellLinkW> shortcut;
  HRESULT result = shortcut.CoCreateInstance(CLSID_ShellLink);
  if (FAILED(result)) return false;
  result = shortcut->SetPath(executable_path);
  if (FAILED(result)) return false;
  result = shortcut->SetDescription(L"Pingy reminders");
  if (FAILED(result)) return false;

  CComPtr<IPropertyStore> properties;
  result = shortcut.QueryInterface(&properties);
  if (FAILED(result)) return false;
  PROPVARIANT app_id;
  result = InitPropVariantFromString(kAppUserModelId, &app_id);
  if (FAILED(result)) return false;
  result = properties->SetValue(PKEY_AppUserModel_ID, app_id);
  PropVariantClear(&app_id);
  if (FAILED(result)) return false;
  result = properties->Commit();
  if (FAILED(result)) return false;

  CComPtr<IPersistFile> persistence;
  result = shortcut.QueryInterface(&persistence);
  if (FAILED(result)) return false;
  return SUCCEEDED(persistence->Save(shortcut_path.c_str(), TRUE));
}
