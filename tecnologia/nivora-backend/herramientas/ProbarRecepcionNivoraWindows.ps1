# Windows PowerShell 5.1. Prueba la aplicacion integrada, sin claves del servidor.
[CmdletBinding()]
param([ValidatePattern('^[0-9]{1,20}$')][string]$CodigoSuministro = '13100390')
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

class FalloPruebaNivora : System.Exception {
    FalloPruebaNivora([string]$mensaje) : base($mensaje) {}
}

function Detener-PruebaNivora([string]$Mensaje) {
    throw [FalloPruebaNivora]::new($Mensaje)
}

function Mensaje-HttpNivora {
    param([int]$Estado, [string]$Reintentar = '')
    switch ($Estado) {
        400 { return 'La API no acepto los datos. Comprueba suministro e instalacion.' }
        401 { return 'No se pudo validar la sesion. Comprueba localmente el suministro y DNI.' }
        403 { return 'La sesion no tiene permiso para realizar esta comprobacion.' }
        409 { return 'Activa las notificaciones y comprueba el receptor en Nivora antes de probar.' }
        410 { return 'El receptor caduco. Abre Nivora y registra de nuevo la recepcion Windows.' }
        429 {
            $nivoraSegundos = 60
            $nivoraValor = 0
            if ([int]::TryParse($Reintentar, [ref]$nivoraValor) -and $nivoraValor -gt 0 -and $nivoraValor -le 86400) { $nivoraSegundos = $nivoraValor }
            return ('Espera {0} segundos antes de repetir la prueba.' -f $nivoraSegundos)
        }
        502 { return 'Microsoft WNS rechazo el aviso. Comprueba la identidad Windows y las credenciales del servidor.' }
        503 { return 'El servicio no esta disponible. Comprueba los servicios, Microsoft WNS y la conexion a Internet.' }
        default { return 'La API local no respondio como se esperaba. Comprueba que Nivora este activo en el puerto 8082.' }
    }
}

function Invocar-ApiNivora {
    param([string]$Metodo, [string]$Ruta, [hashtable]$Cabeceras = @{}, [AllowNull()][string]$Cuerpo = $null)
    # Destino fijo para no enviar el DNI ni la sesion a otro equipo.
    $nivoraParametros = @{
        Uri = ('http://127.0.0.1:8082/api/v1/acceso/consulta' + $Ruta)
        Method = $Metodo; Headers = $Cabeceras; UseBasicParsing = $true
        MaximumRedirection = 0; TimeoutSec = 25; ErrorAction = 'Stop'
    }
    # PowerShell convierte un [string] nulo en cadena vacia. Comprobar solo
    # $null agregaba Body incluso a GET/DELETE; Windows PowerShell lo rechaza.
    $nivoraTieneCuerpo = $PSBoundParameters.ContainsKey('Cuerpo') -and -not [string]::IsNullOrEmpty($Cuerpo)
    if ($nivoraTieneCuerpo) {
        if ($Metodo -notin @('POST', 'PUT', 'PATCH')) { Detener-PruebaNivora 'La herramienta intento agregar un cuerpo a una consulta que no lo admite.' }
        $nivoraParametros.ContentType = 'application/json; charset=utf-8'
        $nivoraParametros.Body = [System.Text.Encoding]::UTF8.GetBytes($Cuerpo)
    }
    try { return Invoke-WebRequest @nivoraParametros }
    catch {
        $nivoraEstado = 0; $nivoraEspera = ''
        try {
            $nivoraRespuestaError = $_.Exception.Response
            if ($null -ne $nivoraRespuestaError) {
                $nivoraEstado = [int]$nivoraRespuestaError.StatusCode
                if ($nivoraRespuestaError.Headers -is [System.Collections.Specialized.NameValueCollection]) {
                    $nivoraEspera = [string]$nivoraRespuestaError.Headers.Get('Retry-After')
                } else {
                    try { $nivoraEspera = [string]($nivoraRespuestaError.Headers.GetValues('Retry-After') | Select-Object -First 1) } catch {}
                }
            }
        } catch { # Una excepcion sin respuesta HTTP no incluye detalles en la salida.
        }
        $nivoraPaso = if ($Ruta -eq '/sesiones') { 'Inicio de sesion temporal' }
            elseif ($Ruta -eq '/sesion') { 'Cierre de sesion temporal' }
            elseif ($Ruta.EndsWith('/prueba')) { 'Envio del aviso' }
            else { 'Consulta del receptor' }
        $nivoraDetalleHttp = if ($nivoraEstado -gt 0) { ' (HTTP ' + $nivoraEstado + ')' } else { ' (sin respuesta HTTP)' }
        Detener-PruebaNivora ($nivoraPaso + $nivoraDetalleHttp + ': ' + (Mensaje-HttpNivora $nivoraEstado $nivoraEspera))
    }
}

function Leer-JsonNivora([string]$Texto) {
    try { return ConvertFrom-Json -InputObject $Texto -ErrorAction Stop }
    catch { Detener-PruebaNivora 'La API devolvio una respuesta que no se pudo interpretar.' }
}


function Comprobar-ProcesosWindows {
    $presentes = @(Get-Process -Name 'nivora_frontend', 'nivora_wns_receptor' -ErrorAction SilentlyContinue)
    if ($presentes.Count -gt 0) { Detener-PruebaNivora 'Cierra la ventana de Nivora y espera a que termine su receptor. No se enviara la prueba mientras alguno siga activo.' }
}

function Leer-RecepcionNuevaWindows {
    param([string]$Ruta, [datetimeoffset]$Desde)
    if (-not (Test-Path -LiteralPath $Ruta -PathType Leaf)) { return $null }
    try {
        if ((Get-Item -LiteralPath $Ruta).Length -gt 4096) { return $null }
        $dato = Get-Content -LiteralPath $Ruta -Raw | ConvertFrom-Json
        if ($dato.id -cnotmatch '^PRUEBA:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' -or
            $dato.tipo -cne 'PRUEBA' -or $dato.idNotificacion -le 0) { return $null }
        $servidor = [datetimeoffset]::Parse([string]$dato.registradaEn, [Globalization.CultureInfo]::InvariantCulture)
        $local = [datetimeoffset]::Parse([string]$dato.instanteUtc, [Globalization.CultureInfo]::InvariantCulture)
        if ($servidor -lt $Desde -or $local -lt $Desde -or $local -gt [datetimeoffset]::UtcNow.AddSeconds(120)) { return $null }
        # Solo se devuelven campos tecnicos; nunca el canal, DNI o token de sesion.
        return [pscustomobject]@{ Codigo = ([string]$dato.id).Substring(7, 8); IdNotificacion = [long]$dato.idNotificacion }
    } catch { return $null }
}

function Ejecutar-PruebaNivoraWindows {
    param([string]$Suministro)
    if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) { Detener-PruebaNivora 'Ejecuta esta herramienta en Windows.' }
    try { $id = [string](Get-ItemPropertyValue -LiteralPath 'HKCU:\Software\Nivora\Consulta' -Name 'IdInstalacion') }
    catch { Detener-PruebaNivora 'Abre Nivora para Windows y registra su recepcion antes de probar.' }
    if ($id -cnotmatch '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') { Detener-PruebaNivora 'No se pudo identificar esta instalacion Windows.' }
    $nivoraToken = $null; $nivoraCabeceras = @{}; $nivoraSeguro = $null
    $nivoraDni = $nivoraCuerpo = $nivoraRespuesta = $nivoraInicio = $null
    try {
        Write-Host 'Prueba de Nivora Windows integrada con el proceso cerrado.'
        Write-Host 'Conserva las preferencias y la sesion de la app. No utiliza claves WNS ni Firebase.'
        $nivoraSeguro = Read-Host 'DNI del titular (se escribe oculto; no lo envies al chat)' -AsSecureString
        $nivoraDni = [System.Net.NetworkCredential]::new('', $nivoraSeguro).Password
        if ($nivoraDni -notmatch '^[0-9]{8}$') { Detener-PruebaNivora 'El DNI debe tener exactamente ocho digitos.' }
        $nivoraCuerpo = @{ codigoSuministro = $Suministro; dni = $nivoraDni } | ConvertTo-Json -Compress
        Write-Host 'Validando el acceso y creando una sesion temporal...'
        $nivoraRespuesta = Invocar-ApiNivora 'POST' '/sesiones' @{} $nivoraCuerpo
        if ([int]$nivoraRespuesta.StatusCode -ne 201) { Detener-PruebaNivora 'El servidor no confirmo la sesion de prueba.' }
        $nivoraInicio = Leer-JsonNivora ([string]$nivoraRespuesta.Content)
        if ([string]$nivoraInicio.token -cnotmatch '^nc_[A-Za-z0-9_-]{43}$') { Detener-PruebaNivora 'La API no devolvio una sesion valida.' }
        $nivoraToken = [string]$nivoraInicio.token
        $nivoraCabeceras = @{ Authorization = ('Bearer ' + $nivoraToken) }
        if ($nivoraInicio.tipoToken -ne 'Bearer' -or $nivoraInicio.sesion.codigoSuministro -cne $Suministro) { Detener-PruebaNivora 'La sesion no corresponde al suministro solicitado.' }
        $nivoraDni = $nivoraCuerpo = $nivoraInicio = $nivoraRespuesta = $null
        $nivoraSeguro.Dispose(); $nivoraSeguro = $null
        $ruta = '/notificaciones/dispositivos/' + $id + '/recepcion-windows'
        $nivoraRespuesta = Invocar-ApiNivora 'GET' $ruta $nivoraCabeceras
        if ([int]$nivoraRespuesta.StatusCode -ne 200) { Detener-PruebaNivora 'No se pudo comprobar el receptor.' }
        $registro = Leer-JsonNivora ([string]$nivoraRespuesta.Content)
        if ($registro.idDispositivo -cne $id -or $registro.registrada -isnot [bool] -or -not $registro.registrada -or
            $registro.servicioDisponible -isnot [bool] -or -not $registro.servicioDisponible) {
            Detener-PruebaNivora 'Abre Nivora, activa las notificaciones y registra/comprueba su recepcion Windows.'
        }
        Write-Host 'Borra SOLO el aviso de prueba anterior de Nivora del panel Win+A.'
        Write-Host 'Cierra Nivora con la X de su ventana. Mantenla cerrada durante el envio.'
        [void](Read-Host 'Cuando estes listo, pulsa Enter aqui')
        Comprobar-ProcesosWindows
        $desde = [datetimeoffset]::UtcNow
        Write-Host 'Proceso de Nivora Windows antes del envio: NO PRESENTE'
        Write-Host 'Proceso del receptor integrado antes del envio: NO PRESENTE'
        Write-Host ('Hora local del envio: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
        Comprobar-ProcesosWindows
        $envio = Invocar-ApiNivora 'POST' ($ruta + '/prueba') $nivoraCabeceras '{}'
        if ([int]$envio.StatusCode -ne 204) { Detener-PruebaNivora 'El servidor no confirmo la aceptacion de la prueba.' }
        Write-Host 'Microsoft WNS acepto el aviso de prueba a traves de Nivora (HTTP 204).'
        $archivo = Join-Path $env:LOCALAPPDATA 'Nivora\RecepcionWindows\ultima-recepcion.json'
        $limite = [datetimeoffset]::UtcNow.AddSeconds(30); $nueva = $null
        do {
            $nueva = Leer-RecepcionNuevaWindows $archivo $desde
            if ($null -ne $nueva) { break }
            Start-Sleep -Milliseconds 500
        } while ([datetimeoffset]::UtcNow -lt $limite)
        if ($null -ne $nueva) {
            Write-Host ('Recepcion nueva del receptor integrado: ' + $nueva.Codigo)
            Write-Host ('Identificador asignado por Windows: ' + $nueva.IdNotificacion)
            Write-Host ('Pulsa Win+A y busca Nivora: aviso de prueba, codigo ' + $nueva.Codigo + '.')
        } else { Write-Host 'No se encontro una recepcion nueva en 30 segundos. Comparte esta salida para revisarlo.' }
        Write-Host 'Resultado visual: PENDIENTE de tu comprobacion. HTTP 204 no confirma que haya aparecido en pantalla.'
    } finally {
        if ($null -ne $nivoraToken) {
            try { $baja = Invocar-ApiNivora 'DELETE' '/sesion' $nivoraCabeceras; if ([int]$baja.StatusCode -ne 204) { throw 'sin confirmacion' } }
            catch { Write-Host 'No se confirmo el cierre de la sesion temporal; expirara segun el plazo del servidor.' }
        }
        if ($null -ne $nivoraSeguro) { $nivoraSeguro.Dispose() }
        $nivoraToken = $nivoraDni = $nivoraCuerpo = $nivoraInicio = $nivoraRespuesta = $nivoraSeguro = $null
        $nivoraCabeceras.Clear()
    }
}
if ($MyInvocation.InvocationName -ne '.') {
    try { Ejecutar-PruebaNivoraWindows $CodigoSuministro }
    catch {
        if ($_.Exception -is [FalloPruebaNivora]) { Write-Host ('Prueba detenida: ' + $_.Exception.Message) }
        else { Write-Host 'La prueba se detuvo por un error inesperado. No se han mostrado datos de sesion ni del DNI.' }
        exit 1
    }
}
