#include "../wns_receptor/aviso_windows.h"
#include <cassert>
#include <iostream>
int main(){
  using namespace nivora::wns;
  assert(Instante("1970-01-01T00:00:00Z")==116444736000000000LL);
  assert(Instante("1601-01-01T00:00:00Z")==0LL);
  assert(Instante("2026-12-03T06:41:34.709Z"));
  assert(Instante("2024-02-29T23:59:59.123456789Z"));
  assert(!Instante("2026-02-29T00:00:00Z"));assert(!Instante("2026-12-03T24:00:00Z"));
  assert(!Instante("2026-12-03T00:00:00+00:00"));assert(!Instante("2026-12-03T00:00:00.Z"));
  assert(Instante("2026-12-03T00:00:00.0000001Z")==*Instante("2026-12-03T00:00:00Z")+1);
  auto aviso=Analizar("1","13100390","RECIBO_DISPONIBLE","2026-12","RECIBO_DISPONIBLE:2026-12","2026-12-03T00:00:00Z");
  assert(aviso&&aviso->titulo=="Tu recibo esta disponible");
  assert(!Analizar("1","13<10","RECIBO_DISPONIBLE","2026-12","RECIBO_DISPONIBLE:2026-12","2026-12-03T00:00:00Z"));
  assert(!Analizar("1","13100390","RECIBO_DISPONIBLE","2026-13","RECIBO_DISPONIBLE:2026-13","2026-12-03T00:00:00Z"));
  assert(!Analizar("1","13100390","RECIBO_DISPONIBLE","2026-12","ALERTA_CONSUMO:2026-12","2026-12-03T00:00:00Z"));
  assert(!Analizar("2","13100390","RECIBO_DISPONIBLE","2026-12","RECIBO_DISPONIBLE:2026-12","2026-12-03T00:00:00Z"));
  assert(Analizar("1","1","PRUEBA","2026-12","PRUEBA:373b3018-62dd-49e1-8374-e23b74b85d1a","2026-12-03T00:00:00Z"));
  assert(!Analizar("1","1","PRUEBA","2026-12","PRUEBA:<toast/>","2026-12-03T00:00:00Z"));
  std::cout<<"Avisos Windows: 16 casos correctos\n";
}
