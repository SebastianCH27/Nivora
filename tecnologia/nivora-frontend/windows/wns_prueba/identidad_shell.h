#pragma once
#include <string>

namespace nivora::prueba_wns {
#ifdef NIVORA_WNS_INTEGRADO
inline constexpr wchar_t kIdentidadShell[] = L"pe.nivora.Consulta";
#else
inline constexpr wchar_t kIdentidadShell[] = L"pe.nivora.PruebaWns";
#endif
void PrepararIdentidadProceso();
void PrepararAccesoInicio();
void RetirarAccesoInicio();
std::string ConsultarEstadoShell();
}  // namespace nivora::prueba_wns
