#pragma once
#include <string_view>

namespace nivora::prueba_wns {
// El identificador se incorpora al XML de una notificacion: solo acepta UUID canonico.
inline bool EsUuid(std::string_view valor) noexcept {
  if (valor.size() != 36) return false;
  for (size_t i = 0; i < valor.size(); ++i) {
    const char c = valor[i];
    if (i == 8 || i == 13 || i == 18 || i == 23) {
      if (c != '-') return false;
    } else if (!((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))) {
      return false;
    }
  }
  return valor != "00000000-0000-0000-0000-000000000000";
}
inline bool CoincidePrueba(std::string_view recibido, std::string_view esperado,
                          std::string_view anterior) noexcept {
  return EsUuid(recibido) && recibido == esperado && recibido != anterior;
}
}  // namespace nivora::prueba_wns
