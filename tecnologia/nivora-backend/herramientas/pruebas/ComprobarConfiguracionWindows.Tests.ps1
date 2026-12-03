# Casos locales con credenciales ficticias. No contacta Microsoft. Sin dependencia Pester.
$ErrorActionPreference = 'Stop'
$rutaScript = Join-Path $PSScriptRoot '..\ComprobarConfiguracionWindows.ps1'
$tokens = $null; $errores = $null
$null = [Management.Automation.Language.Parser]::ParseFile($rutaScript, [ref]$tokens, [ref]$errores)
if ($errores.Count -gt 0) { throw 'El script contiene errores de sintaxis.' }
. $rutaScript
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

$temporal = Join-Path ([IO.Path]::GetTempPath()) ('nivora-wns-pruebas-' + [guid]::NewGuid().ToString())
$null = New-Item -ItemType Directory -Path $temporal
$repositorioPrueba = Join-Path $temporal 'repositorio'
$null = New-Item -ItemType Directory -Path $repositorioPrueba
$fichero = Join-Path $temporal 'credencial.txt'
$falsoSecreto = 'FICTICIO~abc+def&ghi=123'
$falsoToken = 'TOKEN_FICTICIO_NO_COMPARTIR'
try {
    [IO.File]::WriteAllText($fichero, $falsoSecreto, (New-Object Text.UTF8Encoding($true)))
    Comprobar ((Leer-SecretoWns $fichero $repositorioPrueba) -ceq $falsoSecreto) 'UTF-8 con BOM'
    [IO.File]::WriteAllText($fichero, $falsoSecreto + "`r`n")
    Comprobar ((Leer-SecretoWns $fichero $repositorioPrueba) -ceq $falsoSecreto) 'salto final de Bloc de notas'
    $interno = Join-Path $repositorioPrueba 'credencial.txt'
    [IO.File]::WriteAllText($interno, $falsoSecreto)
    Rechaza { Leer-SecretoWns $interno $repositorioPrueba } 'archivo dentro del repositorio'
    $hermano = Join-Path $temporal 'repositorio-externo.txt'
    [IO.File]::WriteAllText($hermano, $falsoSecreto)
    Comprobar ((Leer-SecretoWns $hermano $repositorioPrueba) -ceq $falsoSecreto) 'prefijo de nombre distinto no se confunde con repositorio'
    foreach ($invalido in @('', '   ', "dos`nlineas", 'con espacio', ('x' * 5000), '"concomillas"', "'concomillas'")) {
        [IO.File]::WriteAllText($fichero, $invalido)
        Rechaza { Leer-SecretoWns $fichero $repositorioPrueba } 'formato de archivo invalido'
    }
    Rechaza { Leer-SecretoWns (Join-Path $temporal 'ausente') $repositorioPrueba } 'archivo ausente'
    Rechaza { Leer-SecretoWns $temporal $repositorioPrueba } 'directorio en lugar de archivo'

    $exitoJson = '{"access_token":"' + $falsoToken + '","token_type":"Bearer","expires_in":3600}'
    $exito = Interpretar-RespuestaWns 200 $exitoJson
    Comprobar $exito.Valido 'respuesta valida'
    Comprobar (($exito | ConvertTo-Json -Compress) -notmatch $falsoToken) 'token no sale de la interpretacion'
    foreach ($invalida in @('{}', '<html>error</html>', 'null', '[]', '{"access_token":"","token_type":"Bearer","expires_in":3600}', '{"access_token":"falso","token_type":"Basic","expires_in":3600}', '{"access_token":"falso","token_type":"Bearer","expires_in":0}', '{"access_token":"falso","token_type":"Bearer","expires_in":-1}', '{"access_token":"falso","token_type":"Bearer","expires_in":"abc"}')) {
        Comprobar (-not (Interpretar-RespuestaWns 200 $invalida).Valido) 'respuesta de exito invalida no se acepta'
    }
    $fallo = Interpretar-RespuestaWns 401 ('{"error_codes":[7000215],"error_description":"' + $falsoSecreto + '"}')
    Comprobar ($fallo.Codigo -eq 'AADSTS7000215') 'codigo seguro de Microsoft'
    Comprobar (($fallo | ConvertTo-Json -Compress) -notmatch [regex]::Escape($falsoSecreto)) 'descripcion cruda nunca se muestra'
    Comprobar ([string]::IsNullOrEmpty((Interpretar-RespuestaWns 400 '{"error_codes":["abc&secreto"]}').Codigo)) 'codigo no numerico se descarta'
    Comprobar (-not (Interpretar-RespuestaWns 302 $exitoJson).Valido) 'redireccion no equivale a autenticacion'

    Add-Type -AssemblyName System.Net.Http
    if ($null -eq ('NivoraWnsPruebas.Transporte' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.Net;
using System.Net.Http;
using System.Threading;
using System.Threading.Tasks;
namespace NivoraWnsPruebas {
    public sealed class Transporte : HttpMessageHandler {
        public static string Uri, Cuerpo, Tipo, Metodo, Respuesta;
        public static int Estado;
        public static bool Fallar;
        protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage r, CancellationToken c) {
            Uri = r.RequestUri.AbsoluteUri; Metodo = r.Method.Method;
            Tipo = r.Content.Headers.ContentType.MediaType;
            Cuerpo = await r.Content.ReadAsStringAsync();
            if (Fallar) throw new HttpRequestException("ERROR_FICTICIO_SENSIBLE");
            return new HttpResponseMessage((HttpStatusCode)Estado) { Content = new StringContent(Respuesta) };
        }
    }
}
'@
    }
    # Sustituir solo la construccion del cliente HTTP; se ejecuta el transporte productivo completo.
    function New-Object {
        param([Parameter(Position=0)][string]$TypeName, [Parameter(Position=1)][object[]]$ArgumentList)
        if ($TypeName -eq 'Net.Http.HttpClient') {
            Comprobar (-not $ArgumentList[0].AllowAutoRedirect) 'redirecciones deshabilitadas en handler'
            return [Net.Http.HttpClient]::new([NivoraWnsPruebas.Transporte]::new())
        }
        Microsoft.PowerShell.Utility\New-Object -TypeName $TypeName -ArgumentList $ArgumentList
    }
    [NivoraWnsPruebas.Transporte]::Estado = 200
    [NivoraWnsPruebas.Transporte]::Respuesta = $exitoJson
    $tlsAntes = [Net.ServicePointManager]::SecurityProtocol
    $real = Solicitar-ComprobacionWns -Aplicacion '11111111-1111-4111-8111-111111111111' -Inquilino '22222222-2222-4222-8222-222222222222' -Secreto $falsoSecreto
    Comprobar $real.Valido 'cliente HTTP procesa respuesta simulada'
    Comprobar ([NivoraWnsPruebas.Transporte]::Uri -eq 'https://login.microsoftonline.com/22222222-2222-4222-8222-222222222222/oauth2/v2.0/token') 'destino HTTPS fijo por inquilino'
    Comprobar ([NivoraWnsPruebas.Transporte]::Metodo -eq 'POST') 'metodo POST'
    Comprobar ([NivoraWnsPruebas.Transporte]::Tipo -eq 'application/x-www-form-urlencoded') 'tipo formulario'
    Comprobar ([NivoraWnsPruebas.Transporte]::Cuerpo.Contains('client_secret=FICTICIO~abc%2Bdef%26ghi%3D123')) 'caracteres especiales del secreto codificados'
    Comprobar ([NivoraWnsPruebas.Transporte]::Cuerpo.Contains('scope=https%3A%2F%2Fwns.windows.com%2F.default')) 'ambito WNS exacto'
    Comprobar ([Net.ServicePointManager]::SecurityProtocol -eq $tlsAntes) 'configuracion TLS restaurada'
    Comprobar (($real | ConvertTo-Json -Compress) -notmatch ($falsoToken + '|' + [regex]::Escape($falsoSecreto))) 'resultado del transporte sin credenciales'
    [NivoraWnsPruebas.Transporte]::Fallar = $true
    $sinRed = Solicitar-ComprobacionWns -Aplicacion '11111111-1111-4111-8111-111111111111' -Inquilino '22222222-2222-4222-8222-222222222222' -Secreto $falsoSecreto
    Comprobar ($sinRed.Estado -eq 0 -and -not $sinRed.Valido) 'fallo de conexion se informa sin exito'
    Comprobar (($sinRed | ConvertTo-Json -Compress) -notmatch 'ERROR_FICTICIO_SENSIBLE') 'excepcion del transporte no se imprime'
    Write-Host ('Casos correctos: ' + $script:casos)
} finally {
    Remove-Item -LiteralPath $temporal -Recurse -Force -ErrorAction SilentlyContinue
}
