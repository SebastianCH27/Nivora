# Transporte simulado; no usa Windows, un canal real ni credenciales del usuario.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\ComprobarConfiguracionWindows.ps1')
. (Join-Path $PSScriptRoot '..\ProbarRecepcionWindows.ps1')
$script:casos = 0
function Comprobar([bool]$Condicion, [string]$Caso) {
    if (-not $Condicion) { throw ('Fallo: ' + $Caso) }
    $script:casos++
}
function Rechaza([scriptblock]$Accion, [string]$Caso) {
    $rechazado = $false
    try { $null = & $Accion } catch { $rechazado = $true }
    Comprobar $rechazado $Caso
}
foreach ($uri in @(
    '', 'http://equipo.notify.windows.com/?token=falso', 'https://notify.windows.com/',
    'https://equipo.notify.windows.com.ejemplo.com/', 'https://equipo.notify.windows.com:8443/',
    'https://usuario:clave@equipo.notify.windows.com/', 'https://127.0.0.1/',
    'https://equipo.notify.windows.com/#secreto', 'file:///tmp/canal', ('https://' + ('a' * 8200))
)) { Rechaza { Validar-CanalPruebaWindows $uri } 'canal externo o mal formado rechazado' }
$canal = 'https://equipo.notify.windows.com/?token=CANAL_FICTICIO'
Comprobar ((Validar-CanalPruebaWindows $canal).DnsSafeHost -eq 'equipo.notify.windows.com') 'canal WNS aceptado'

Add-Type -AssemblyName System.Net.Http
Add-Type -TypeDefinition @'
using System;
using System.Net;
using System.Net.Http;
using System.Threading;
using System.Threading.Tasks;
using System.Collections.Generic;
namespace NivoraWnsEnvioPruebas {
 public sealed class Transporte : HttpMessageHandler {
  public static List<string> Uris = new List<string>();
  public static List<string> Cuerpos = new List<string>();
  public static List<string> Autorizaciones = new List<string>();
  public static string Tipo, Ttl, TipoContenido;
  public static int HttpOauth = 200, HttpWns = 200;
  public static bool Fallar;
  protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage r, CancellationToken c) {
   Uris.Add(r.RequestUri.AbsoluteUri);
   Cuerpos.Add(await r.Content.ReadAsStringAsync());
   Autorizaciones.Add(r.Headers.Authorization == null ? "" : r.Headers.Authorization.ToString());
   if (Fallar) throw new HttpRequestException("EXCEPCION_FICTICIA_PRIVADA");
   if (r.RequestUri.Host == "login.microsoftonline.com")
    return new HttpResponseMessage((HttpStatusCode)HttpOauth) {Content = new StringContent(HttpOauth == 200 ?
      "{\"access_token\":\"BEARER_FICTICIO_PRIVADO\",\"token_type\":\"Bearer\",\"expires_in\":3600}" :
      "{\"error_codes\":[7000215],\"error_description\":\"DESCRIPCION_FICTICIA_PRIVADA\"}")};
   Tipo = String.Join("", r.Headers.GetValues("X-WNS-Type"));
   Ttl = String.Join("", r.Headers.GetValues("X-WNS-TTL"));
   TipoContenido = r.Content.Headers.ContentType.MediaType;
   return new HttpResponseMessage((HttpStatusCode)HttpWns) {Content = new StringContent("RESPUESTA_FICTICIA_PRIVADA")};
  }
 }
}
'@
function New-Object {
    param([Parameter(Position=0)][string]$TypeName, [Parameter(Position=1)][object[]]$ArgumentList)
    if ($TypeName -eq 'Net.Http.HttpClient') {
        Comprobar (-not $ArgumentList[0].AllowAutoRedirect) 'redirecciones deshabilitadas'
        return [Net.Http.HttpClient]::new([NivoraWnsEnvioPruebas.Transporte]::new())
    }
    Microsoft.PowerShell.Utility\New-Object -TypeName $TypeName -ArgumentList $ArgumentList
}
$script:procesoPresente = $false
function Get-Process {
    param([object]$Name, [object]$ErrorAction)
    if ($script:procesoPresente) { return [pscustomobject]@{ ProcessName = 'nivora_frontend' } }
}
function Reiniciar {
    [NivoraWnsEnvioPruebas.Transporte]::Uris.Clear()
    [NivoraWnsEnvioPruebas.Transporte]::Cuerpos.Clear()
    [NivoraWnsEnvioPruebas.Transporte]::Autorizaciones.Clear()
    [NivoraWnsEnvioPruebas.Transporte]::HttpOauth = 200
    [NivoraWnsEnvioPruebas.Transporte]::HttpWns = 200
    [NivoraWnsEnvioPruebas.Transporte]::Fallar = $false
    $script:procesoPresente = $false
}
$argumentos = @{
    Direccion = $canal
    Prueba = [guid]'ef1c2423-3884-4301-bb63-a9e3ba9be038'
    Aplicacion = [guid]'11111111-1111-4111-8111-111111111111'
    Inquilino = [guid]'22222222-2222-4222-8222-222222222222'
    Secreto = 'SECRETO_FICTICIO~A+B&C=D'
}
Reiniciar
$tlsAntes = [Net.ServicePointManager]::SecurityProtocol
$resultado = Enviar-PruebaWindows @argumentos
Comprobar $resultado.Aceptado 'envio simulado aceptado'
Comprobar ($resultado.HttpMicrosoft -eq 200 -and $resultado.HttpWns -eq 200) 'estados HTTP independientes'
Comprobar ([NivoraWnsEnvioPruebas.Transporte]::Uris.Count -eq 2) 'solo OAuth y canal WNS'
Comprobar ([NivoraWnsEnvioPruebas.Transporte]::Uris[0] -eq 'https://login.microsoftonline.com/22222222-2222-4222-8222-222222222222/oauth2/v2.0/token') 'OAuth fijo por inquilino'
Comprobar ([NivoraWnsEnvioPruebas.Transporte]::Cuerpos[0].Contains('SECRETO_FICTICIO~A%2BB%26C%3DD')) 'secreto codificado'
Comprobar ([NivoraWnsEnvioPruebas.Transporte]::Autorizaciones[0] -eq '') 'OAuth no recibe el Bearer del canal'
Comprobar ([NivoraWnsEnvioPruebas.Transporte]::Autorizaciones[1] -eq 'Bearer BEARER_FICTICIO_PRIVADO') 'Bearer solo para canal validado'
Comprobar ([NivoraWnsEnvioPruebas.Transporte]::Tipo -eq 'wns/raw') 'mensaje raw'
Comprobar ([NivoraWnsEnvioPruebas.Transporte]::Ttl -eq '120') 'vigencia acotada'
Comprobar ([NivoraWnsEnvioPruebas.Transporte]::TipoContenido -eq 'application/octet-stream') 'contenido raw'
$payload = ConvertFrom-Json -InputObject ([NivoraWnsEnvioPruebas.Transporte]::Cuerpos[1])
Comprobar ($payload.tipo -eq 'PRUEBA_WINDOWS' -and $payload.id -eq $argumentos.Prueba.ToString()) 'tipo e identificador fijo'
Comprobar ([NivoraWnsEnvioPruebas.Transporte]::Cuerpos[1] -notmatch 'SECRETO|BEARER') 'aviso sin credenciales'
Comprobar (($resultado | ConvertTo-Json -Compress) -notmatch 'FICTICIO|CANAL|DESCRIPCION|RESPUESTA') 'resultado no expone credenciales o cuerpos'
Comprobar ([Net.ServicePointManager]::SecurityProtocol -eq $tlsAntes) 'TLS restaurado'

Reiniciar
[NivoraWnsEnvioPruebas.Transporte]::HttpOauth = 401
$rechazo = Enviar-PruebaWindows @argumentos
Comprobar (-not $rechazo.Aceptado -and $rechazo.Codigo -eq 'AADSTS7000215') 'rechazo OAuth seguro'
Comprobar ([NivoraWnsEnvioPruebas.Transporte]::Uris.Count -eq 1) 'sin envio WNS tras OAuth fallido'
Comprobar (($rechazo | ConvertTo-Json -Compress) -notmatch 'DESCRIPCION_FICTICIA') 'descripcion OAuth oculta'

foreach ($http in @(302,401,403,404,410,429,500,503)) {
    Reiniciar
    [NivoraWnsEnvioPruebas.Transporte]::HttpWns = $http
    $fallo = Enviar-PruebaWindows @argumentos
    Comprobar (-not $fallo.Aceptado -and $fallo.HttpWns -eq $http) 'WNS no aceptado se diferencia de exito'
    Comprobar (($fallo | ConvertTo-Json -Compress) -notmatch 'RESPUESTA_FICTICIA|BEARER_FICTICIO') 'rechazo WNS sin cuerpo privado'
}
Reiniciar
$script:procesoPresente = $true
$abierta = Enviar-PruebaWindows @argumentos
Comprobar (-not $abierta.Aceptado) 'no envia con proceso activo'
Comprobar ([NivoraWnsEnvioPruebas.Transporte]::Uris.Count -eq 1) 'comprobacion de procesos inmediata antes de WNS'

Reiniciar
[NivoraWnsEnvioPruebas.Transporte]::Fallar = $true
$sinRed = Enviar-PruebaWindows @argumentos
Comprobar (-not $sinRed.Aceptado) 'fallo de conexion'
Comprobar (($sinRed | ConvertTo-Json -Compress) -notmatch 'EXCEPCION_FICTICIA_PRIVADA') 'excepcion oculta'

Reiniciar
$invalido = $argumentos.Clone(); $invalido.Direccion = 'https://ejemplo.com/?token=privado'
Rechaza { Enviar-PruebaWindows @invalido } 'canal externo bloqueado antes de OAuth'
Comprobar ([NivoraWnsEnvioPruebas.Transporte]::Uris.Count -eq 0) 'cero peticiones con canal externo'
$vacio = $argumentos.Clone(); $vacio.Prueba = [guid]::Empty
Rechaza { Enviar-PruebaWindows @vacio } 'UUID vacio bloqueado'
Write-Host ('Casos correctos de envio WNS: ' + $script:casos)
