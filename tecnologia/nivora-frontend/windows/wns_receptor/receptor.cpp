// Recepcion Windows de Nivora. El proceso se activa por WNS; no contiene credenciales de servidor.
#include <windows.h>
#include <shlobj.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Data.Json.h>
#include <winrt/Windows.ApplicationModel.Background.h>
#include <winrt/Microsoft.Windows.AppLifecycle.h>
#include <winrt/Microsoft.Windows.AppNotifications.h>
#include <winrt/Microsoft.Windows.PushNotifications.h>
#include <chrono>
#include <cstdint>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <functional>
#include <iterator>
#include <string>
#include "../wns_prueba/identidad_shell.h"
#include "aviso_windows.h"
#include <shellapi.h>
#include <atomic>


using namespace winrt;
using namespace winrt::Windows::Data::Json;
using namespace winrt::Windows::Foundation;
using namespace winrt::Microsoft::Windows::PushNotifications;
using namespace winrt::Microsoft::Windows::AppNotifications;
using namespace winrt::Microsoft::Windows::AppLifecycle;

namespace {
constexpr wchar_t kObjetoRemoto[] = L"6299d068-1204-43be-b70c-cb232584f704";
class BloqueoRecepcion {
 public:
  BloqueoRecepcion() {
    mutex_ = CreateMutexW(nullptr, FALSE, L"Local\\Nivora.RecepcionWindows.Recepcion");
    if (mutex_ == nullptr) throw_last_error();
    const DWORD resultado = WaitForSingleObject(mutex_, 5000);
    if (resultado != WAIT_OBJECT_0 && resultado != WAIT_ABANDONED) {
      const DWORD codigo = resultado == WAIT_FAILED ? GetLastError() : ERROR_TIMEOUT;
      CloseHandle(mutex_);
      throw_hresult(HRESULT_FROM_WIN32(codigo));
    }
  }
  ~BloqueoRecepcion() { ReleaseMutex(mutex_); CloseHandle(mutex_); }
  BloqueoRecepcion(const BloqueoRecepcion&) = delete;
  BloqueoRecepcion& operator=(const BloqueoRecepcion&) = delete;
 private:
  HANDLE mutex_ = nullptr;
};

std::filesystem::path Carpeta() {
  PWSTR local = nullptr;
  check_hresult(SHGetKnownFolderPath(FOLDERID_LocalAppData, 0, nullptr, &local));
  std::filesystem::path ruta(local);
  CoTaskMemFree(local);
  ruta /= L"Nivora";
  ruta /= L"RecepcionWindows";
  std::filesystem::create_directories(ruta);
  return ruta;
}

std::wstring Ejecutable() {
  wchar_t ruta[32768] = {};
  const DWORD n = GetModuleFileNameW(nullptr, ruta, 32768);
  if (n == 0 || n >= 32768) throw_hresult(HRESULT_FROM_WIN32(ERROR_INSUFFICIENT_BUFFER));
  return std::wstring(ruta, n);
}

std::wstring Ahora() {
  SYSTEMTIME t{};
  GetSystemTime(&t);
  wchar_t texto[40] = {};
  swprintf_s(texto, L"%04u-%02u-%02uT%02u:%02u:%02u.%03uZ",
             t.wYear, t.wMonth, t.wDay, t.wHour, t.wMinute, t.wSecond, t.wMilliseconds);
  return texto;
}

JsonObject Leer(const wchar_t* nombre) {
  const auto ruta = Carpeta() / nombre;
  std::error_code error;
  const auto longitud = std::filesystem::file_size(ruta, error);
  if (error || longitud == 0 || longitud > 16384) throw_hresult(E_INVALIDARG);
  std::ifstream entrada(ruta, std::ios::binary);
  const std::string datos((std::istreambuf_iterator<char>(entrada)), std::istreambuf_iterator<char>());
  if (entrada.bad()) throw_hresult(E_FAIL);
  JsonObject documento;
  if (!JsonObject::TryParse(to_hstring(datos), documento)) throw_hresult(E_INVALIDARG);
  return documento;
}

void Guardar(const wchar_t* nombre, const JsonObject& datos) {
  const auto destino = Carpeta() / nombre;
  const auto temporal = destino.wstring() + L"." + std::to_wstring(GetCurrentProcessId()) + L".tmp";
  const std::string texto = to_string(datos.Stringify());
  {
    std::ofstream archivo(std::filesystem::path(temporal), std::ios::binary | std::ios::trunc);
    archivo.write(texto.data(), static_cast<std::streamsize>(texto.size()));
    archivo.close();
    if (!archivo) throw_hresult(E_FAIL);
  }
  if (!MoveFileExW(temporal.c_str(), destino.c_str(), MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH)) {
    const DWORD codigo = GetLastError();
    DeleteFileW(temporal.c_str());
    throw_hresult(HRESULT_FROM_WIN32(codigo));
  }
}


std::string Instalacion() {
  wchar_t dato[64]={};DWORD bytes=sizeof(dato);
  const auto estado=RegGetValueW(HKEY_CURRENT_USER,L"Software\\Nivora\\Consulta",L"IdInstalacion",RRF_RT_REG_SZ,nullptr,dato,&bytes);
  if(estado!=ERROR_SUCCESS)throw_hresult(HRESULT_FROM_WIN32(estado));
  auto id=to_string(dato);if(!nivora::prueba_wns::EsUuid(id))throw_hresult(E_INVALIDARG);return id;
}
JsonObject Configuracion() {
  if(!std::filesystem::exists(Carpeta()/L"configuracion.json")) {
    JsonObject d;d.Insert(L"instalacion",JsonValue::CreateStringValue(to_hstring(Instalacion())));
    d.Insert(L"suministros",JsonObject());return d;
  }
  auto d=Leer(L"configuracion.json");
  if(to_string(d.GetNamedString(L"instalacion"))!=Instalacion())throw_hresult(E_ACCESSDENIED);
  return d;
}
void Responder(const JsonObject& datos) {
  const auto texto=to_string(datos.Stringify());
  const HANDLE salida=GetStdHandle(STD_OUTPUT_HANDLE);
  if(salida!=nullptr&&salida!=INVALID_HANDLE_VALUE){DWORD escritos=0;WriteFile(salida,texto.data(),static_cast<DWORD>(texto.size()),&escritos,nullptr);}
}
void Correcto(){JsonObject d;d.Insert(L"ok",JsonValue::CreateBooleanValue(true));Responder(d);}
std::atomic<bool> interfazAbierta=false;
void AbrirNivora() noexcept {
  if(interfazAbierta.exchange(true))return;
  if(HWND ventana=FindWindowW(L"FLUTTER_RUNNER_WIN32_WINDOW",L"Nivora")){ShowWindow(ventana,SW_RESTORE);SetForegroundWindow(ventana);return;}
  try{
    const auto exe=std::filesystem::path(Ejecutable()).parent_path()/L"nivora_frontend.exe";
    if(std::filesystem::is_regular_file(exe))ShellExecuteW(nullptr,L"open",exe.c_str(),nullptr,exe.parent_path().c_str(),SW_SHOWNORMAL);
  }catch(...){}
}
void RecibirAviso(const PushNotificationReceivedEventArgs& args) noexcept {
  try{
    BloqueoRecepcion bloqueo;
    const auto bytes=args.Payload();if(bytes.empty()||bytes.size()>2048)return;
    JsonObject d;if(!JsonObject::TryParse(to_hstring(std::string(bytes.begin(),bytes.end())),d))return;
    auto aviso=nivora::wns::Analizar(to_string(d.GetNamedString(L"v",L"")),to_string(d.GetNamedString(L"suministro",L"")),
      to_string(d.GetNamedString(L"tipo",L"")),to_string(d.GetNamedString(L"periodo",L"")),
      to_string(d.GetNamedString(L"id",L"")),to_string(d.GetNamedString(L"registradaEn",L"")));
    if(!aviso)return;
    const auto config=Configuracion();const auto suministros=config.GetNamedObject(L"suministros");
    const auto codigo=to_hstring(aviso->suministro);if(!suministros.HasKey(codigo))return;
    const auto preferencia=suministros.GetNamedObject(codigo);if(!preferencia.GetNamedBoolean(L"habilitada",false))return;
    if(aviso->registrada<std::stoll(preferencia.GetNamedString(L"desde").c_str()))return;
    if(aviso->registrada>winrt::clock::now().time_since_epoch().count()+1200000000LL)return;
    JsonObject vistas;
    if(std::filesystem::exists(Carpeta()/L"recibidas.json"))vistas=Leer(L"recibidas.json");
    const auto clave=to_hstring(aviso->suministro+"/"+aviso->id);if(vistas.HasKey(clave))return;
    const auto notificador=AppNotificationManager::Default();if(notificador.Setting()!=AppNotificationSetting::Enabled)return;
    const bool prueba=aviso->id.rfind("PRUEBA:",0)==0;
    const auto texto=aviso->texto+(prueba?" Prueba "+aviso->id.substr(7,8):"");
    std::wstring xml=L"<toast><visual><binding template=\"ToastGeneric\"><text>";
    xml+=to_hstring(aviso->titulo).c_str();xml+=L"</text><text>";
    xml+=to_hstring(texto).c_str();xml+=L"</text></binding></visual></toast>";
    AppNotification notificacion(xml);
    notificacion.Tag(to_hstring(std::to_string(std::hash<std::string>{}(aviso->suministro+"/"+aviso->id)).substr(0,16)));
    notificacion.Group(L"nivora");notificador.Show(notificacion);if(notificacion.Id()==0)return;
    if(vistas.Size()>=128)vistas.Clear();
    vistas.Insert(clave,JsonValue::CreateBooleanValue(true));Guardar(L"recibidas.json",vistas);
    JsonObject recibida;recibida.Insert(L"id",JsonValue::CreateStringValue(to_hstring(aviso->id)));
    recibida.Insert(L"tipo",JsonValue::CreateStringValue(d.GetNamedString(L"tipo")));
    recibida.Insert(L"registradaEn",JsonValue::CreateStringValue(d.GetNamedString(L"registradaEn")));
    recibida.Insert(L"instanteUtc",JsonValue::CreateStringValue(Ahora()));
    recibida.Insert(L"idNotificacion",JsonValue::CreateNumberValue(notificacion.Id()));Guardar(L"ultima-recepcion.json",recibida);
  }catch(...){} // Fallar cerrado: no mostrar payloads o datos de una instalacion no valida.
}
} // namespace

int APIENTRY wWinMain(HINSTANCE,HINSTANCE,PWSTR,int) {
  PushNotificationManager push{nullptr};AppNotificationManager avisos{nullptr};bool registrado=false,notificador=false;
  int argc=0;LPWSTR* argv=CommandLineToArgvW(GetCommandLineW(),&argc);int salida=1;
  const char* fase="INICIALIZAR";
  try{
    init_apartment(apartment_type::multi_threaded);
    const std::wstring comando=argc>1?argv[1]:L"";
    if(comando==L"--activar"||comando==L"--desactivar"||comando==L"--estado-local"){
      if(argc!=3||!nivora::wns::SuministroValido(to_string(argv[2])))throw_hresult(E_INVALIDARG);
      BloqueoRecepcion bloqueo;auto config=Configuracion();auto suministros=config.GetNamedObject(L"suministros");
      const hstring codigo(argv[2]);JsonObject p;if(suministros.HasKey(codigo))p=suministros.GetNamedObject(codigo);
      if(comando==L"--estado-local"){
        JsonObject d;d.Insert(L"ok",JsonValue::CreateBooleanValue(true));d.Insert(L"habilitada",JsonValue::CreateBooleanValue(p.GetNamedBoolean(L"habilitada",false)));Responder(d);
      }else{
        const bool activar=comando==L"--activar";
        if(activar&&!p.GetNamedBoolean(L"habilitada",false))p.Insert(L"desde",JsonValue::CreateStringValue(to_hstring(winrt::clock::now().time_since_epoch().count())));
        p.Insert(L"habilitada",JsonValue::CreateBooleanValue(activar));suministros.Insert(codigo,p);
        config.Insert(L"suministros",suministros);Guardar(L"configuracion.json",config);Correcto();
      }
      salida=0;
    }else{
      fase="REGISTRAR";nivora::prueba_wns::PrepararIdentidadProceso();
      if(!PushNotificationManager::IsSupported())throw_hresult(HRESULT_FROM_WIN32(ERROR_NOT_SUPPORTED));
      avisos=AppNotificationManager::Default();avisos.NotificationInvoked([](auto const&,auto const&){AbrirNivora();});avisos.Register();notificador=true;
      nivora::prueba_wns::PrepararAccesoInicio();
      push=PushNotificationManager::Default();push.PushReceived([](auto const&,auto const& args){RecibirAviso(args);});push.Register();registrado=true;
      const auto activacion=AppInstance::GetCurrent().GetActivatedEventArgs();
      if(activacion.Kind()==ExtendedActivationKind::Push){
        const auto args=activacion.Data().as<PushNotificationReceivedEventArgs>();const auto def=args.GetDeferral();RecibirAviso(args);def.Complete();salida=0;
      }else if(activacion.Kind()==ExtendedActivationKind::AppNotification){AbrirNivora();salida=0;}
      else if(comando==L"--canal"){
        fase="CANAL";auto solicitud=push.CreateChannelAsync(guid(kObjetoRemoto));
        if(solicitud.wait_for(std::chrono::seconds(90))!=AsyncStatus::Completed){solicitud.Cancel();throw_hresult(HRESULT_FROM_WIN32(ERROR_TIMEOUT));}
        const auto resultado=solicitud.GetResults();if(resultado.Status()!=PushNotificationChannelStatus::CompletedSuccess)throw_hresult(resultado.ExtendedError());
        const auto canal=resultado.Channel();if(canal.ExpirationTime()<=winrt::clock::now())throw_hresult(E_UNEXPECTED);
        JsonObject d;d.Insert(L"ok",JsonValue::CreateBooleanValue(true));d.Insert(L"canal",JsonValue::CreateStringValue(canal.Uri().ToString()));Responder(d);salida=0;
      }else throw_hresult(E_INVALIDARG);
    }
  }catch(const hresult_error& e){JsonObject d;d.Insert(L"ok",JsonValue::CreateBooleanValue(false));d.Insert(L"fase",JsonValue::CreateStringValue(to_hstring(fase)));d.Insert(L"codigo",JsonValue::CreateNumberValue(static_cast<std::uint32_t>(e.code())));Responder(d);}
  catch(...){JsonObject d;d.Insert(L"ok",JsonValue::CreateBooleanValue(false));Responder(d);}
  try{if(registrado)push.Unregister();}catch(...){}
  try{if(notificador)avisos.Unregister();}catch(...){}
  if(argv!=nullptr)LocalFree(argv);return salida;
}
