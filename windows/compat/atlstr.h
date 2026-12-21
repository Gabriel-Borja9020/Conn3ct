#pragma once

// Minimal compatibility fallback for Windows builds where the Visual Studio
// C++ ATL component is not installed. flutter_secure_storage_windows only uses
// CA2W/CW2A and their public m_psz member.
//
// windows/CMakeLists.txt adds this directory to the include path only when the
// real <atlstr.h> header is not available.

#include <windows.h>

#include <string>

namespace seraph_atl_compat {

inline std::wstring utf8ToWide(const char* value) {
  if (value == nullptr) {
    return std::wstring(1, L'\0');
  }
  const int length = MultiByteToWideChar(CP_UTF8, 0, value, -1, nullptr, 0);
  if (length <= 0) {
    return std::wstring(1, L'\0');
  }
  std::wstring result(static_cast<size_t>(length), L'\0');
  MultiByteToWideChar(CP_UTF8, 0, value, -1, result.data(), length);
  return result;
}

inline std::string wideToUtf8(const wchar_t* value) {
  if (value == nullptr) {
    return std::string();
  }
  const int length = WideCharToMultiByte(
      CP_UTF8,
      0,
      value,
      -1,
      nullptr,
      0,
      nullptr,
      nullptr);
  if (length <= 0) {
    return std::string();
  }
  std::string result(static_cast<size_t>(length), '\0');
  WideCharToMultiByte(
      CP_UTF8,
      0,
      value,
      -1,
      result.data(),
      length,
      nullptr,
      nullptr);
  // Drop the trailing null terminator to mirror ATL string semantics.
  if (!result.empty() && result.back() == '\0') {
    result.pop_back();
  }
  return result;
}

}  // namespace seraph_atl_compat

class CA2W {
 private:
  std::wstring storage_;

 public:
  explicit CA2W(const char* value)
      : storage_(seraph_atl_compat::utf8ToWide(value)),
        m_psz(storage_.data()) {}

  CA2W(const CA2W&) = delete;
  CA2W& operator=(const CA2W&) = delete;

  operator wchar_t*() { return m_psz; }
  operator const wchar_t*() const { return m_psz; }

  wchar_t* m_psz;
};

class CW2A {
 private:
  std::string storage_;

 public:
  explicit CW2A(const wchar_t* value)
      : storage_(seraph_atl_compat::wideToUtf8(value)),
        m_psz(storage_.data()) {}

  CW2A(const CW2A&) = delete;
  CW2A& operator=(const CW2A&) = delete;

  operator char*() { return m_psz; }
  operator const char*() const { return m_psz; }

  char* m_psz;
};
