#include "identidad_shell.h"
#include <windows.h>
#include <shellapi.h>
#include <shlobj.h>
#include <shobjidl.h>
#include <propkey.h>
#include <propvarutil.h>
#include <wrl/client.h>
#include <winrt/base.h>
#include <filesystem>
#include <cwchar>

namespace nivora::prueba_wns {
namespace {
using Microsoft::WRL::ComPtr;
class Propiedad {
 public:
  Propiedad() { PropVariantInit(&valor); }
  ~Propiedad() { PropVariantClear(&valor); }
  Propiedad(const Propiedad&) = delete;
  Propiedad& operator=(const Propiedad&) = delete;
  PROPVARIANT valor;
};

std::wstring Ejecutable() {
  wchar_t nombre[32768] = {};
  const DWORD longitud = GetModuleFileNameW(nullptr, nombre, 32768);
  if (longitud == 0) winrt::throw_last_error();
  if (longitud >= 32768) winrt::throw_hresult(HRESULT_FROM_WIN32(ERROR_INSUFFICIENT_BUFFER));
  std::filesystem::path destino(std::wstring(nombre, longitud));
#ifdef NIVORA_WNS_INTEGRADO
  destino = destino.parent_path() / L"nivora_frontend.exe";
#endif
  return destino.wstring();
}

std::filesystem::path RutaAcceso() {
  PWSTR programas = nullptr;
  winrt::check_hresult(SHGetKnownFolderPath(FOLDERID_Programs, 0, nullptr, &programas));
  std::filesystem::path carpeta(programas);
  CoTaskMemFree(programas);
#ifdef NIVORA_WNS_INTEGRADO
  return carpeta / L"Nivora - Consulta.lnk";
#else
  return carpeta / L"Nivora - prueba WNS.lnk";
#endif
}

GUID ActivadorRegistrado() {
  const std::wstring clave = std::wstring(L"Software\\Classes\\AppUserModelId\\") + kIdentidadShell;
  wchar_t valor[64] = {};
  DWORD bytes = sizeof(valor);
  // Se lee el activador que el SDK acaba de registrar para NUESTRA identidad.
  const LSTATUS estado = RegGetValueW(HKEY_CURRENT_USER, clave.c_str(), L"CustomActivator",
      RRF_RT_REG_SZ | RRF_ZEROONFAILURE, nullptr, valor, &bytes);
  if (estado != ERROR_SUCCESS) winrt::throw_hresult(HRESULT_FROM_WIN32(estado));
  GUID activador{};
  winrt::check_hresult(CLSIDFromString(valor, &activador));
  return activador;
}

bool CoincideAcceso(const std::filesystem::path& ruta, const GUID& activador) {
  if (GetFileAttributesW(ruta.c_str()) == INVALID_FILE_ATTRIBUTES) return false;
  ComPtr<IShellLinkW> enlace;
  winrt::check_hresult(CoCreateInstance(CLSID_ShellLink, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&enlace)));
  ComPtr<IPersistFile> archivo;
  winrt::check_hresult(enlace.As(&archivo));
  winrt::check_hresult(archivo->Load(ruta.c_str(), STGM_READ));
  wchar_t destino[32768] = {};
  winrt::check_hresult(enlace->GetPath(destino, 32768, nullptr, SLGP_RAWPATH));
  if (_wcsicmp(destino, Ejecutable().c_str()) != 0) return false;
  ComPtr<IPropertyStore> propiedades;
  winrt::check_hresult(enlace.As(&propiedades));
  Propiedad id;
  Propiedad clsid;
  winrt::check_hresult(propiedades->GetValue(PKEY_AppUserModel_ID, &id.valor));
  winrt::check_hresult(propiedades->GetValue(PKEY_AppUserModel_ToastActivatorCLSID, &clsid.valor));
  return id.valor.vt == VT_LPWSTR && id.valor.pwszVal != nullptr &&
      wcscmp(id.valor.pwszVal, kIdentidadShell) == 0 && clsid.valor.vt == VT_CLSID &&
      clsid.valor.puuid != nullptr && IsEqualGUID(*clsid.valor.puuid, activador);
}
}  // namespace

void PrepararIdentidadProceso() {
  winrt::check_hresult(SetCurrentProcessExplicitAppUserModelID(kIdentidadShell));
}

void PrepararAccesoInicio() {
  const GUID activador = ActivadorRegistrado();
  const auto ruta = RutaAcceso();
  if (CoincideAcceso(ruta, activador)) return;
  const bool existia = GetFileAttributesW(ruta.c_str()) != INVALID_FILE_ATTRIBUTES;
  const auto exe = Ejecutable();
  const auto directorio = std::filesystem::path(exe).parent_path();
  ComPtr<IShellLinkW> enlace;
  winrt::check_hresult(CoCreateInstance(CLSID_ShellLink, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&enlace)));
  winrt::check_hresult(enlace->SetPath(exe.c_str()));
#ifdef NIVORA_WNS_INTEGRADO
  winrt::check_hresult(enlace->SetArguments(L""));
#else
  winrt::check_hresult(enlace->SetArguments(L"--registrar"));
#endif
  winrt::check_hresult(enlace->SetWorkingDirectory(directorio.c_str()));
#ifdef NIVORA_WNS_INTEGRADO
  winrt::check_hresult(enlace->SetDescription(L"Nivora - Consulta de suministro"));
#else
  winrt::check_hresult(enlace->SetDescription(L"Prueba aislada de recepcion Windows de Nivora"));
#endif
  winrt::check_hresult(enlace->SetIconLocation(exe.c_str(), 0));
  ComPtr<IPropertyStore> propiedades;
  winrt::check_hresult(enlace.As(&propiedades));
  Propiedad id;
  Propiedad clsid;
  winrt::check_hresult(InitPropVariantFromString(kIdentidadShell, &id.valor));
  winrt::check_hresult(InitPropVariantFromCLSID(activador, &clsid.valor));
  winrt::check_hresult(propiedades->SetValue(PKEY_AppUserModel_ID, id.valor));
  winrt::check_hresult(propiedades->SetValue(PKEY_AppUserModel_ToastActivatorCLSID, clsid.valor));
  winrt::check_hresult(propiedades->Commit());
  ComPtr<IPersistFile> archivo;
  winrt::check_hresult(enlace.As(&archivo));
  winrt::check_hresult(archivo->Save(ruta.c_str(), TRUE));
  if (!CoincideAcceso(ruta, activador)) winrt::throw_hresult(E_UNEXPECTED);
  SHChangeNotify(existia ? SHCNE_UPDATEITEM : SHCNE_CREATE,
      SHCNF_PATHW | SHCNF_FLUSH, ruta.c_str(), nullptr);
}

void RetirarAccesoInicio() {
  const auto ruta = RutaAcceso();
  const GUID activador = ActivadorRegistrado();
  if (!CoincideAcceso(ruta, activador)) return;
  if (!DeleteFileW(ruta.c_str())) winrt::throw_last_error();
  SHChangeNotify(SHCNE_DELETE, SHCNF_PATHW, ruta.c_str(), nullptr);
}

std::string ConsultarEstadoShell() {
  QUERY_USER_NOTIFICATION_STATE estado{};
  if (FAILED(SHQueryUserNotificationState(&estado))) return "NO_CONSULTADO";
  switch (estado) {
    case QUNS_ACCEPTS_NOTIFICATIONS: return "ACEPTA_NOTIFICACIONES";
    case QUNS_NOT_PRESENT: return "USUARIO_AUSENTE";
    case QUNS_BUSY: return "OCUPADO";
    case QUNS_RUNNING_D3D_FULL_SCREEN: return "PANTALLA_COMPLETA";
    case QUNS_PRESENTATION_MODE: return "MODO_PRESENTACION";
    case QUNS_QUIET_TIME: return "PERIODO_SILENCIOSO";
    default: return "OTRO";
  }
}
}  // namespace nivora::prueba_wns
