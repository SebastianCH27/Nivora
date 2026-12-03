#pragma once
#include <cstdint>
#include <string>
#include <string_view>
#include <optional>
#include "../wns_prueba/reglas_prueba.h"

namespace nivora::wns {
inline bool SuministroValido(std::string_view s) {
  if(s.empty() || s.size()>20) return false;
  for(char c:s) if(c<'0'||c>'9') return false;
  return true;
}
inline int Numero(std::string_view s) {
  int r=0;for(char c:s){if(c<'0'||c>'9')return -1;r=r*10+c-'0';}return r;
}
inline bool PeriodoValido(std::string_view s) {
  return s.size()==7 && s[4]=='-' && Numero(s.substr(0,4))>=1601 && Numero(s.substr(5,2))>=1 && Numero(s.substr(5,2))<=12;
}
inline std::optional<std::int64_t> Instante(std::string_view s) {
  if(s.size()<20 || s.size()>30 || s[4]!='-'||s[7]!='-'||s[10]!='T'||s[13]!=':'||s[16]!=':'||s.back()!='Z')return {};
  int y=Numero(s.substr(0,4)),m=Numero(s.substr(5,2)),d=Numero(s.substr(8,2));
  int h=Numero(s.substr(11,2)),min=Numero(s.substr(14,2)),sec=Numero(s.substr(17,2));
  if(y<1601||m<1||m>12||d<1||h<0||h>23||min<0||min>59||sec<0||sec>59)return {};
  const int dias[]={31,28,31,30,31,30,31,31,30,31,30,31};
  const bool bisiesto=y%4==0&&(y%100!=0||y%400==0);
  if(d>dias[m-1]+(m==2&&bisiesto?1:0))return {};
  std::int64_t fraccion=0;
  if(s.size()!=20){
    if(s[19]!='.'||s.size()<22)return {};
    auto f=s.substr(20,s.size()-21);if(f.size()>9||Numero(f)<0)return {};
    f=f.substr(0,7);fraccion=Numero(f);for(std::size_t i=f.size();i<7;i++)fraccion*=10;
  }
  // Dias civiles desde Unix, desplazados a FILETIME (1601), unidades de 100 ns.
  y-=m<=2;const int era=y/400;const unsigned ano=static_cast<unsigned>(y-era*400);
  const unsigned diaAno=static_cast<unsigned>((153*(m+(m>2?-3:9))+2)/5+d-1);
  const unsigned diaEra=ano*365+ano/4-ano/100+diaAno;
  const std::int64_t totalDias=static_cast<std::int64_t>(era)*146097+diaEra-719468;
  return (totalDias*86400+h*3600+min*60+sec)*10000000+116444736000000000LL+fraccion;
}
struct Aviso {
  std::string suministro,id,titulo,texto;
  std::int64_t registrada;
};
inline std::optional<Aviso> Analizar(std::string_view version,std::string suministro,
    std::string tipo,std::string periodo,std::string id,std::string fecha) {
  if(version!="1"||!SuministroValido(suministro)||!PeriodoValido(periodo))return {};
  if(tipo=="PRUEBA"){
    if(id.rfind("PRUEBA:",0)!=0 || !nivora::prueba_wns::EsUuid(std::string_view(id).substr(7)))return {};
  }else if((tipo!="ALERTA_CONSUMO"&&tipo!="RECIBO_DISPONIBLE")||id!=tipo+":"+periodo)return {};
  auto instante=Instante(fecha);if(!instante)return {};
  return Aviso{suministro,id,tipo=="PRUEBA"?"Nivora: aviso de prueba":tipo=="ALERTA_CONSUMO"?"Nuevo aviso de consumo":"Tu recibo esta disponible",
    tipo=="PRUEBA"?"Este aviso comprueba la recepcion en este equipo. No es un recibo ni una alerta de consumo.":"Abre Nivora para consultar el detalle.",*instante};
}
}  // namespace nivora::wns
