# Compatible con Windows PowerShell 5.1. Solo usa la API local y la app debug propia.
[CmdletBinding()]
param(
    [ValidateSet('SegundoPlano', 'ProcesoCerrado')]
    [string]$EstadoApp = 'SegundoPlano',
    [ValidatePattern('^[0-9]{1,20}$')]
    [string]$CodigoSuministro = '13100390',
    [ValidatePattern('^[A-Za-z0-9_.:-]{1,150}$')]
    [string]$DispositivoAdb = '192.168.18.42:43739',
    [string]$RutaAdb = ''
)
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

class FalloPruebaNivora : System.Exception {
    FalloPruebaNivora([string]$mensaje) : base($mensaje) {}
}

function Detener-PruebaNivora([string]$Mensaje) {
    throw [FalloPruebaNivora]::new($Mensaje)
}

function Invocar-AdbNivora {
    param([string]$Ruta, [string]$Serie, [string[]]$Comandos)
    # Recoge la salida sin imprimir datos internos de la aplicacion.
    $ErrorActionPreference = 'Continue'
    $nivoraSalida = & $Ruta -s $Serie @Comandos 2>&1
    $nivoraCodigo = $LASTEXITCODE
    return @{ Codigo = $nivoraCodigo; Texto = ($nivoraSalida | Out-String).Trim() }
}

function Leer-ProcesoNivora {
    param([string]$Ruta, [string]$Serie)
    $nivoraResultado = Invocar-AdbNivora $Ruta $Serie @('shell', 'pidof', 'pe.nivora.nivora_frontend')
    if ($nivoraResultado.Codigo -eq 1 -and [string]::IsNullOrWhiteSpace($nivoraResultado.Texto)) { return $false }
    if ($nivoraResultado.Codigo -eq 0 -and $nivoraResultado.Texto -match '^\d+(\s+\d+)*$') { return $true }
    Detener-PruebaNivora 'No se pudo comprobar el proceso Android. Revisa la conexion ADB y vuelve a intentarlo.'
}

function Mensaje-HttpNivora {
    param([int]$Estado, [string]$Reintentar = '')
    switch ($Estado) {
        400 { return 'La API no acepto los datos. Comprueba suministro e instalacion.' }
        401 { return 'No se pudo validar la sesion. Comprueba localmente el suministro y DNI.' }
        403 { return 'La sesion no tiene permiso para realizar esta comprobacion.' }
        409 { return 'Activa las notificaciones y comprueba el receptor en Nivora antes de probar.' }
        410 { return 'El receptor caduco. Abre Nivora y registra de nuevo la recepcion Android.' }
        429 {
            $nivoraSegundos = 60
            $nivoraValor = 0
            if ([int]::TryParse($Reintentar, [ref]$nivoraValor) -and $nivoraValor -gt 0 -and $nivoraValor -le 86400) { $nivoraSegundos = $nivoraValor }
            return ('Espera {0} segundos antes de repetir la prueba.' -f $nivoraSegundos)
        }
        502 { return 'Firebase rechazo el aviso. Comprueba el proyecto configurado en Android y el servidor.' }
        503 { return 'El servicio no esta disponible. Comprueba los servicios, Firebase y la conexion a Internet.' }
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

function Ejecutar-PruebaRecepcionNivora {
    param([string]$Modo, [string]$Suministro, [string]$Serie, [string]$Adb)
    if ([string]::IsNullOrWhiteSpace($Adb)) {
        if ([string]::IsNullOrWhiteSpace($env:LOCALAPPDATA)) { Detener-PruebaNivora 'No se encontro LOCALAPPDATA. Ejecuta esta herramienta desde Windows.' }
        $Adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
    }
    if (-not (Test-Path -LiteralPath $Adb -PathType Leaf)) { Detener-PruebaNivora 'No se encontro adb.exe. Revisa la ruta del SDK Android.' }
    $nivoraConexion = Invocar-AdbNivora $Adb $Serie @('get-state')
    if ($nivoraConexion.Codigo -ne 0 -or $nivoraConexion.Texto -ne 'device') { Detener-PruebaNivora 'El Samsung no esta conectado por ADB. Comprueba la IP y el puerto actuales.' }
    # Archivo exacto del UUID creado por MainActivity, sin preferencias ni tokens.
    $nivoraInstalacion = Invocar-AdbNivora $Adb $Serie @('shell', 'run-as', 'pe.nivora.nivora_frontend', 'cat', 'no_backup/notificaciones-instalacion')
    if ($nivoraInstalacion.Codigo -ne 0 -or $nivoraInstalacion.Texto -cnotmatch '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') {
        Detener-PruebaNivora 'No se pudo identificar la instalacion debug. Abre Nivora una vez y comprueba su configuracion de notificaciones.'
    }
    $nivoraId = $nivoraInstalacion.Texto
    $nivoraToken = $null; $nivoraCabeceras = @{}; $nivoraCuerpo = $null
    $nivoraDni = $null; $nivoraSeguro = $null; $nivoraInicio = $null; $nivoraRespuesta = $null
    try {
        Write-Host 'Prueba de recepcion Android desde la laptop.'
        Write-Host ('Estado que se comprobara: {0}' -f $Modo)
        Write-Host 'Mantiene la preferencia y la sesion del celular. No utiliza claves Firebase.'
        $nivoraSeguro = Read-Host 'DNI del titular (se escribe oculto; no lo envies al chat)' -AsSecureString
        $nivoraDni = [System.Net.NetworkCredential]::new('', $nivoraSeguro).Password
        if ($nivoraDni -notmatch '^[0-9]{8}$') { Detener-PruebaNivora 'El DNI debe tener exactamente ocho digitos.' }
        $nivoraCuerpo = @{ codigoSuministro = $Suministro; dni = $nivoraDni } | ConvertTo-Json -Compress
        Write-Host 'Validando el acceso y creando una sesion temporal...'
        $nivoraRespuesta = Invocar-ApiNivora 'POST' '/sesiones' @{} $nivoraCuerpo
        if ([int]$nivoraRespuesta.StatusCode -ne 201) { Detener-PruebaNivora 'El servidor no confirmo la creacion de la sesion de prueba.' }
        $nivoraInicio = Leer-JsonNivora ([string]$nivoraRespuesta.Content)
        if ([string]$nivoraInicio.token -cnotmatch '^nc_[A-Za-z0-9_-]{43}$') { Detener-PruebaNivora 'La API no devolvio una sesion de consulta valida.' }
        $nivoraToken = [string]$nivoraInicio.token
        $nivoraCabeceras = @{ Authorization = ('Bearer ' + $nivoraToken) }
        if ($nivoraInicio.tipoToken -ne 'Bearer' -or $nivoraInicio.sesion.codigoSuministro -cne $Suministro) { Detener-PruebaNivora 'La sesion no corresponde al suministro solicitado.' }
        $nivoraDni = $nivoraCuerpo = $nivoraInicio = $nivoraRespuesta = $null
        if ($null -ne $nivoraSeguro) { $nivoraSeguro.Dispose(); $nivoraSeguro = $null }
        $nivoraRuta = '/notificaciones/dispositivos/' + $nivoraId + '/recepcion-android'
        Write-Host 'Consultando el receptor Android registrado...'
        $nivoraRespuesta = Invocar-ApiNivora 'GET' $nivoraRuta $nivoraCabeceras
        if ([int]$nivoraRespuesta.StatusCode -ne 200) { Detener-PruebaNivora 'El servidor no confirmo el estado del receptor.' }
        $nivoraRegistro = Leer-JsonNivora ([string]$nivoraRespuesta.Content)
        if ($nivoraRegistro.idDispositivo -cne $nivoraId -or $nivoraRegistro.registrada -isnot [bool] -or $nivoraRegistro.registrada -ne $true -or
            $nivoraRegistro.servicioDisponible -isnot [bool] -or $nivoraRegistro.servicioDisponible -ne $true) {
            Detener-PruebaNivora 'Abre Nivora y comprueba que su receptor Android este registrado y disponible.'
        }
        Write-Host 'En el celular, elimina SOLO el aviso de prueba anterior del panel de notificaciones.'
        Write-Host 'Abre Nivora y deja activadas las notificaciones. El programa pulsara Inicio para dejarla en segundo plano.'
        if ($Modo -eq 'ProcesoCerrado') { Write-Host 'En esta prueba se terminara unicamente el proceso de Nivora que quede en segundo plano.' }
        [void](Read-Host 'Cuando estes listo, pulsa Enter aqui')
        $nivoraInicioAndroid = Invocar-AdbNivora $Adb $Serie @('shell', 'input', 'keyevent', 'KEYCODE_HOME')
        if ($nivoraInicioAndroid.Codigo -ne 0) { Detener-PruebaNivora 'No se pudo dejar Nivora en segundo plano.' }
        Start-Sleep -Seconds 2
        if ($Modo -eq 'ProcesoCerrado') {
            $nivoraCierre = Invocar-AdbNivora $Adb $Serie @('shell', 'am', 'kill', '--user', 'current', 'pe.nivora.nivora_frontend')
            if ($nivoraCierre.Codigo -ne 0) { Detener-PruebaNivora 'Android no permitio cerrar el proceso de Nivora.' }
            Start-Sleep -Seconds 2
        }
        $nivoraEnEjecucion = Leer-ProcesoNivora $Adb $Serie
        if ($Modo -eq 'SegundoPlano' -and -not $nivoraEnEjecucion) { Detener-PruebaNivora 'Nivora ya no tiene proceso activo. Abrela antes de repetir la prueba de segundo plano.' }
        if ($Modo -eq 'ProcesoCerrado' -and $nivoraEnEjecucion) { Detener-PruebaNivora 'Nivora sigue en ejecucion. No se enviara un aviso que pueda confundirse con una prueba de proceso cerrado.' }
        Write-Host ('Proceso de Nivora antes del envio: {0}' -f $(if ($nivoraEnEjecucion) { 'ACTIVO EN SEGUNDO PLANO' } else { 'NO PRESENTE' }))
        Write-Host ('Hora local del envio: {0}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
        $nivoraEnvio = Invocar-ApiNivora 'POST' ($nivoraRuta + '/prueba') $nivoraCabeceras '{}'
        if ([int]$nivoraEnvio.StatusCode -ne 204) { Detener-PruebaNivora 'El servidor no confirmo la aceptacion del aviso de prueba.' }
        Write-Host 'Firebase acepto el aviso de prueba (HTTP 204).'
        Write-Host 'Revisa el panel del Samsung sin abrir Nivora. Busca un aviso NUEVO: Nivora: aviso de prueba.'
        Write-Host 'Resultado visual: PENDIENTE de tu comprobacion. La aceptacion por Firebase no confirma la aparicion.'
        return [pscustomobject]@{ EstadoProbado = $Modo; ProcesoAntesDelEnvio = $nivoraEnEjecucion; AceptadoPorFirebase = $true; ResultadoVisual = 'PENDIENTE' }
    }
    finally {
        if ($null -ne $nivoraToken) {
            try {
                $nivoraBaja = Invocar-ApiNivora 'DELETE' '/sesion' $nivoraCabeceras
                if ([int]$nivoraBaja.StatusCode -ne 204) { Write-Host 'No se confirmo el cierre de la sesion temporal; expirara segun el plazo del servidor.' }
            } catch { Write-Host 'No se pudo confirmar el cierre de la sesion temporal; expirara segun el plazo del servidor.' }
        }
        if ($null -ne $nivoraSeguro) { $nivoraSeguro.Dispose() }
        $nivoraToken = $nivoraCuerpo = $nivoraDni = $nivoraInicio = $nivoraRespuesta = $nivoraSeguro = $null
        $nivoraCabeceras.Clear()
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    try { [void](Ejecutar-PruebaRecepcionNivora $EstadoApp $CodigoSuministro $DispositivoAdb $RutaAdb) }
    catch {
        if ($_.Exception -is [FalloPruebaNivora]) { Write-Host ('Prueba detenida: ' + $_.Exception.Message) }
        else { Write-Host 'La prueba se detuvo por un error inesperado. No se han mostrado datos de la sesion ni del DNI.' }
        exit 1
    }
}
