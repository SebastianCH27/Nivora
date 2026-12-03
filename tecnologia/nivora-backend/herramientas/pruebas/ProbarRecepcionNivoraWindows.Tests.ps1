# Comprobaciones locales sin Windows, DNI real, claves ni red.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\ProbarRecepcionNivoraWindows.ps1')
$script:casos = 0
function Comprobar([bool]$Condicion, [string]$Caso) {
    if (-not $Condicion) { throw ('Fallo: ' + $Caso) }
    $script:casos++
}
$script:presente = $false
function Get-Process { param($Name, $ErrorAction); if ($script:presente) { return [pscustomobject]@{ ProcessName = 'nivora_frontend' } } }
Comprobar-ProcesosWindows
$script:presente = $true
$rechaza = $false
try { Comprobar-ProcesosWindows } catch { $rechaza = $_.Exception.Message.Contains('Cierra la ventana') }
Comprobar $rechaza 'bloquea el envio con la app abierta'
function Invoke-WebRequest {
    param($Uri,$Method,$Headers,$UseBasicParsing,$MaximumRedirection,$TimeoutSec,$ErrorAction,$ContentType,$Body)
    Comprobar ($Uri -eq 'http://127.0.0.1:8082/api/v1/acceso/consulta/receptor') 'destino local fijo'
    Comprobar ($MaximumRedirection -eq 0) 'sin redirecciones'
    if ($Method -in @('GET','DELETE')) { Comprobar (-not $PSBoundParameters.ContainsKey('Body')) 'GET y DELETE sin cuerpo' }
    else { Comprobar ([Text.Encoding]::UTF8.GetString($Body) -eq '{}') 'POST con objeto vacio' }
    return [pscustomobject]@{StatusCode=204;Content=''}
}
foreach ($m in @('GET','DELETE','POST')) {
    if ($m -eq 'POST') { $null = Invocar-ApiNivora $m '/receptor' @{} '{}' }
    else { $null = Invocar-ApiNivora $m '/receptor' }
}
Comprobar ((Mensaje-HttpNivora 429 '17').Contains('17 segundos')) 'respeta Retry-After'
Comprobar ((Mensaje-HttpNivora 410).Contains('Windows')) 'caducidad identificada'
$archivo = [IO.Path]::GetTempFileName()
$desde = [datetimeoffset]::UtcNow.AddSeconds(-2)
$registro = @{id='PRUEBA:11111111-2222-4333-8444-555555555555';tipo='PRUEBA';idNotificacion=123;registradaEn=[datetimeoffset]::UtcNow.ToString('o');instanteUtc=[datetimeoffset]::UtcNow.ToString('o')}
function Guardar { $registro | ConvertTo-Json -Compress | Set-Content -LiteralPath $archivo -Encoding UTF8 }
try {
    Guardar
    $r = Leer-RecepcionNuevaWindows $archivo $desde
    Comprobar ($r.Codigo -eq '11111111' -and $r.IdNotificacion -eq 123) 'correlacion nueva valida'
    $registro.registradaEn = $desde.AddMinutes(-1).ToString('o'); Guardar
    Comprobar ($null -eq (Leer-RecepcionNuevaWindows $archivo $desde)) 'descarta recepcion antigua'
    $registro.registradaEn = [datetimeoffset]::UtcNow.ToString('o');$registro.idNotificacion=0; Guardar
    Comprobar ($null -eq (Leer-RecepcionNuevaWindows $archivo $desde)) 'no confirma Show con id cero'
    $registro.idNotificacion=123;$registro.tipo='RECIBO_DISPONIBLE'; Guardar
    Comprobar ($null -eq (Leer-RecepcionNuevaWindows $archivo $desde)) 'no confunde recibo con prueba'
    $registro.tipo='PRUEBA';$registro.id='CANAL_PRIVADO_FICTICIO'; Guardar
    Comprobar ($null -eq (Leer-RecepcionNuevaWindows $archivo $desde)) 'no publica id no reconocido'
    Set-Content -LiteralPath $archivo -Value 'JSON_PRIVADO_INVALIDO'
    Comprobar ($null -eq (Leer-RecepcionNuevaWindows $archivo $desde)) 'archivo invalido no expone datos'
} finally { Remove-Item -LiteralPath $archivo -Force }
Write-Host ('Comprobaciones correctas de prueba integrada Windows: ' + $script:casos)
