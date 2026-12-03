// Receptor aislado de diagnostico. No contiene claves ni realiza llamadas a Nivora.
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
#include <string>
#include "identidad_shell.h"
#include "reglas_prueba.h"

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
    mutex_ = CreateMutexW(nullptr, FALSE, L"Local\\Nivora.WnsPrueba.Recepcion");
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
  ruta /= L"WnsPrueba";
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

std::string IdAnterior() {
  try { return to_string(Leer(L"recepcion.json").GetNamedString(L"id")); }
  catch (...) { return {}; }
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

void RegistrarError(const char* etapa, HRESULT codigo) noexcept {
  // Solo etapa fija y HRESULT. Nunca payload, canal o excepcion con contenido externo.
  std::fprintf(stderr, "Prueba Windows detenida: %s (HRESULT 0x%08lX).\n", etapa, static_cast<unsigned long>(codigo));
  try {
    JsonObject error;
    error.Insert(L"etapa", JsonValue::CreateStringValue(to_hstring(etapa)));
    error.Insert(L"hresult", JsonValue::CreateStringValue(to_hstring(static_cast<std::uint32_t>(codigo))));
    error.Insert(L"instanteUtc", JsonValue::CreateStringValue(Ahora()));
    Guardar(L"error.json", error);
  } catch (...) {}
}

void Recibir(const PushNotificationReceivedEventArgs& args, const wchar_t* activacion) noexcept {
  const char* etapa = "VALIDAR_AVISO";
  try {
    BloqueoRecepcion bloqueo;
    const auto bytes = args.Payload();
    if (bytes.empty() || bytes.size() > 1024) return;
    JsonObject aviso;
    const std::string texto(bytes.begin(), bytes.end());
    if (!JsonObject::TryParse(to_hstring(texto), aviso)) return;
    if (aviso.GetNamedString(L"tipo", L"") != L"PRUEBA_WINDOWS") return;
    const std::string id = to_string(aviso.GetNamedString(L"id", L""));
    const auto esperada = Leer(L"esperada.json");
    const std::string esperado = to_string(esperada.GetNamedString(L"id", L""));
    if (!nivora::prueba_wns::CoincidePrueba(id, esperado, IdAnterior())) return;
    const auto vence = esperada.GetNamedString(L"venceWindows100ns", L"0");
    if (std::stoll(vence.c_str()) < winrt::clock::now().time_since_epoch().count()) return;
    etapa = "CONSULTAR_PERMISO";
    const auto notificador = AppNotificationManager::Default();
    if (notificador.Setting() != AppNotificationSetting::Enabled) throw_hresult(E_ACCESSDENIED);
    const auto identificador = to_hstring(id);
    const std::wstring xml = L"<toast><visual><binding template=\"ToastGeneric\"><text>Nivora: aviso de prueba Windows</text>"
        L"<text>Este aviso comprueba la recepcion en este equipo. No es una alerta de consumo ni un recibo.</text><text>Prueba " +
        std::wstring(identificador.c_str(), 8) + L"</text></binding></visual></toast>";
    etapa = "SOLICITAR_NOTIFICACION";
    AppNotification notificacion(xml);
    notificacion.Tag(to_hstring("prueba-" + id.substr(0, 8)));
    notificacion.Group(L"wns-prueba");
    const auto estadoShell = nivora::prueba_wns::ConsultarEstadoShell();
    notificador.Show(notificacion);
    if (notificacion.Id() == 0) throw_hresult(E_UNEXPECTED);
    std::string historial = "NO_CONSULTADO";
    try {
      auto consulta = notificador.GetAllAsync();
      if (consulta.wait_for(std::chrono::seconds(3)) == AsyncStatus::Completed) {
        historial = "NO_ENCONTRADA";
        for (const auto& existente : consulta.GetResults()) {
          if (existente.Id() == notificacion.Id()) { historial = "ENCONTRADA"; break; }
        }
      } else { consulta.Cancel(); }
    } catch (...) { /* El historial es diagnostico; no sustituye la comprobacion visual. */ }
    JsonObject recibida;
    recibida.Insert(L"id", JsonValue::CreateStringValue(identificador));
    recibida.Insert(L"instanteUtc", JsonValue::CreateStringValue(Ahora()));
    recibida.Insert(L"activacion", JsonValue::CreateStringValue(activacion));
    recibida.Insert(L"estado", JsonValue::CreateStringValue(L"SOLICITADA_AL_SISTEMA"));
    recibida.Insert(L"pid", JsonValue::CreateNumberValue(GetCurrentProcessId()));
    recibida.Insert(L"idNotificacion", JsonValue::CreateNumberValue(notificacion.Id()));
    recibida.Insert(L"estadoShell", JsonValue::CreateStringValue(to_hstring(estadoShell)));
    recibida.Insert(L"historial", JsonValue::CreateStringValue(to_hstring(historial)));
    recibida.Insert(L"identidadShell", JsonValue::CreateStringValue(nivora::prueba_wns::kIdentidadShell));
    Guardar(L"recepcion.json", recibida);
  } catch (const hresult_error& e) { RegistrarError(etapa, e.code()); }
  catch (...) { RegistrarError(etapa, E_FAIL); }
}
}  // namespace

int wmain(int argc, wchar_t* argv[]) {
  const char* etapa = "INICIALIZAR";
  PushNotificationManager push{nullptr};
  AppNotificationManager notificaciones{nullptr};
  bool registroPush = false;
  bool registroAvisos = false;
  int salida = 1;
  try {
    init_apartment(apartment_type::multi_threaded);
    etapa = "FIJAR_IDENTIDAD_SHELL";
    nivora::prueba_wns::PrepararIdentidadProceso();
    etapa = "COMPROBAR_SOPORTE";
    if (!PushNotificationManager::IsSupported()) throw_hresult(HRESULT_FROM_WIN32(ERROR_NOT_SUPPORTED));
    std::puts("API WNS nativa: COMPATIBLE SEGUN IsSupported");
    notificaciones = AppNotificationManager::Default();
    notificaciones.NotificationInvoked([](auto const&, auto const&) {});
    etapa = "REGISTRAR_NOTIFICADOR";
    notificaciones.Register();
    registroAvisos = true;
    if (!(argc == 2 && std::wstring(argv[1]) == L"--retirar")) {
      etapa = "PREPARAR_ACCESO_INICIO";
      nivora::prueba_wns::PrepararAccesoInicio();
    }
    push = PushNotificationManager::Default();
    push.PushReceived([](auto const&, const PushNotificationReceivedEventArgs& args) {
      Recibir(args, L"Evento");
    });
    etapa = "REGISTRAR_RECEPTOR";
    push.Register();
    registroPush = true;
    etapa = "LEER_ACTIVACION";
    const auto activacion = AppInstance::GetCurrent().GetActivatedEventArgs();
    if (activacion.Kind() == ExtendedActivationKind::Push) {
      const auto args = activacion.Data().as<PushNotificationReceivedEventArgs>();
      const auto diferido = args.GetDeferral();
      Recibir(args, L"Push");
      diferido.Complete();
      salida = 0;
    } else if (activacion.Kind() == ExtendedActivationKind::AppNotification) {
      // Pulsar el aviso de prueba no registra otro canal ni ejecuta un envio.
      salida = 0;
    } else if (argc == 2 && std::wstring(argv[1]) == L"--retirar") {
      etapa = "RETIRAR_RECEPTOR";
      push.UnregisterAll();
      registroPush = false;
      std::error_code error;
      std::filesystem::remove(Carpeta() / L"canal.json", error);
      std::filesystem::remove(Carpeta() / L"esperada.json", error);
      nivora::prueba_wns::RetirarAccesoInicio();
      notificaciones.UnregisterAll();
      registroAvisos = false;
      std::puts("Registro aislado WNS retirado. La configuracion de Nivora y Android se conserva.");
      salida = 0;
    } else if (argc == 2 && std::wstring(argv[1]) == L"--registrar") {
      etapa = "SOLICITAR_CANAL";
      auto solicitud = push.CreateChannelAsync(guid(kObjetoRemoto));
      if (solicitud.wait_for(std::chrono::seconds(90)) != AsyncStatus::Completed) {
        solicitud.Cancel();
        throw_hresult(HRESULT_FROM_WIN32(ERROR_TIMEOUT));
      }
      const auto resultado = solicitud.GetResults();
      if (resultado.Status() != PushNotificationChannelStatus::CompletedSuccess) throw_hresult(resultado.ExtendedError());
      const auto canal = resultado.Channel();
      JsonObject registro;
      registro.Insert(L"uri", JsonValue::CreateStringValue(canal.Uri().ToString()));
      registro.Insert(L"objetoRemoto", JsonValue::CreateStringValue(kObjetoRemoto));
      registro.Insert(L"ejecutable", JsonValue::CreateStringValue(Ejecutable()));
      registro.Insert(L"expiraWindows100ns", JsonValue::CreateStringValue(to_hstring(canal.ExpirationTime().time_since_epoch().count())));
      etapa = "GUARDAR_CANAL_LOCAL";
      Guardar(L"canal.json", registro);
      std::puts("Identidad del emisor y acceso en Inicio: VERIFICADOS (pe.nivora.PruebaWns).");
      std::puts("Canal WNS: REGISTRADO (direccion oculta, guardada fuera del repositorio).");
      std::puts("El receptor terminara ahora. No queda un proceso Nivora esperando avisos.");
      salida = 0;
      // No llamar canal.Close(): se conserva el canal para la activacion posterior.
    } else {
      std::puts("Usa --registrar o --retirar. Este ejecutable es una prueba aislada.");
      salida = 2;
    }
  } catch (const hresult_error& e) { RegistrarError(etapa, e.code()); }
  catch (...) { RegistrarError(etapa, E_FAIL); }
  // Unregister elimina la conexion del proceso, no el receptor persistente.
  try { if (registroPush) push.Unregister(); } catch (...) {}
  try { if (registroAvisos) notificaciones.Unregister(); } catch (...) {}
  return salida;
}
