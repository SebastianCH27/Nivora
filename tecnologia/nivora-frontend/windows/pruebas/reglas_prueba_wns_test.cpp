#include "../wns_prueba/reglas_prueba.h"
#include <cassert>
#include <iostream>

int main() {
  using namespace nivora::prueba_wns;
  constexpr auto id = "ef1c2423-3884-4301-bb63-a9e3ba9be038";
  constexpr auto otro = "79a0155b-09bb-4571-8071-f1f2b9035615";
  assert(EsUuid(id));
  assert(!EsUuid(""));
  assert(!EsUuid("00000000-0000-0000-0000-000000000000"));
  assert(!EsUuid("ef1c2423-3884-4301-bb63-a9e3ba9be03<"));
  assert(!EsUuid("EF1C2423-3884-4301-bb63-a9e3ba9be038"));
  assert(!EsUuid("ef1c2423-3884-4301-bb63-a9e3ba9be038-extra"));
  assert(!EsUuid("ef1c2423_3884-4301-bb63-a9e3ba9be038"));
  assert(CoincidePrueba(id, id, ""));
  assert(!CoincidePrueba(id, otro, ""));
  assert(!CoincidePrueba(id, id, id));
  assert(!CoincidePrueba("<toast/>", "<toast/>", ""));
  std::cout << "Reglas WNS: 11 casos correctos\n";
}
