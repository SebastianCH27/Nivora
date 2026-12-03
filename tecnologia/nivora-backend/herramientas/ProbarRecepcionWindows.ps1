# Prueba aislada WNS con el receptor terminado antes del envio. Windows PowerShell 5.1.
param(
    [switch]$SoloCompilar,
    [string]$ArchivoSecreto = '',
    [guid]$IdAplicacion = 'd5dc9335-89d3-415c-95af-83eb505893d3',
    [guid]$IdInquilino = 'f95774ac-9a23-433b-9872-2515910da8a3'
)
$ErrorActionPreference = 'Stop'

function Validar-CanalPruebaWindows {
    param([string]$Direccion)
    $uri = $null
    if ([string]::IsNullOrWhiteSpace($Direccion) -or $Direccion.Length -gt 8192 -or
        -not [Uri]::TryCreate($Direccion, [UriKind]::Absolute, [ref]$uri) -or
        $uri.Scheme -ne 'https' -or -not $uri.IsDefaultPort -or $uri.UserInfo.Length -ne 0 -or
        $uri.Fragment.Length -ne 0 -or $uri.DnsSafeHost -notmatch '^[a-zA-Z0-9.-]+\.notify\.windows\.com$') {
        throw 'El archivo local no contiene un canal HTTPS valido de WNS.'
    }
    return $uri
}

function Enviar-PruebaWindows {
    param([string]$Direccion, [guid]$Prueba, [guid]$Aplicacion, [guid]$Inquilino, [string]$Secreto)
    # Toda validacion se hace ANTES de construir o enviar credenciales.
    $uri = Validar-CanalPruebaWindows $Direccion
    if ($Prueba -eq [guid]::Empty) { throw 'El identificador de prueba no puede estar vacio.' }
    Add-Type -AssemblyName System.Net.Http
    $resultado = [ordered]@{ HttpMicrosoft = 0; HttpWns = 0; Aceptado = $false; Codigo = ''; Diagnostico = '' }
    $handler = $null; $cliente = $null; $formulario = $null; $tokenRespuesta = $null; $peticion = $null; $avisoRespuesta = $null
    $tlsAnterior = [Net.ServicePointManager]::SecurityProtocol
    $etapa = 'AUTENTICACION'
    try {
        [Net.ServicePointManager]::SecurityProtocol = $tlsAnterior -bor [Net.SecurityProtocolType]::Tls12
        $handler = New-Object Net.Http.HttpClientHandler
        $handler.AllowAutoRedirect = $false
        $cliente = New-Object Net.Http.HttpClient($handler)
        $cliente.Timeout = [TimeSpan]::FromSeconds(25)
        $cliente.MaxResponseContentBufferSize = 65536
        $campos = New-Object 'System.Collections.Generic.Dictionary[string,string]'
        $campos.Add('client_id', $Aplicacion.ToString())
        $campos.Add('client_secret', $Secreto)
        $campos.Add('grant_type', 'client_credentials')
        $campos.Add('scope', 'https://wns.windows.com/.default')
        $formulario = New-Object Net.Http.FormUrlEncodedContent($campos)
        $destino = 'https://login.microsoftonline.com/' + $Inquilino.ToString() + '/oauth2/v2.0/token'
        $tokenRespuesta = $cliente.PostAsync($destino, $formulario).GetAwaiter().GetResult()
        $resultado.HttpMicrosoft = [int]$tokenRespuesta.StatusCode
        $textoToken = $tokenRespuesta.Content.ReadAsStringAsync().GetAwaiter().GetResult()
        $validacion = Interpretar-RespuestaWns -Estado $resultado.HttpMicrosoft -Contenido $textoToken
        if (-not $validacion.Valido) {
            $resultado.Codigo = $validacion.Codigo
            $resultado.Diagnostico = $validacion.Diagnostico
            return [pscustomobject]$resultado
        }
        $datosToken = ConvertFrom-Json -InputObject $textoToken
        $etapa = 'ENVIO_WNS'
        $peticion = New-Object Net.Http.HttpRequestMessage([Net.Http.HttpMethod]::Post, $uri)
        $peticion.Headers.Authorization = New-Object Net.Http.Headers.AuthenticationHeaderValue('Bearer', $datosToken.access_token)
        $peticion.Headers.Add('X-WNS-Type', 'wns/raw')
        $peticion.Headers.Add('X-WNS-TTL', '120')
        $payload = @{ tipo = 'PRUEBA_WINDOWS'; id = $Prueba.ToString() } | ConvertTo-Json -Compress
        $peticion.Content = New-Object Net.Http.ByteArrayContent(,[Text.Encoding]::UTF8.GetBytes($payload))
        $peticion.Content.Headers.ContentType = New-Object Net.Http.Headers.MediaTypeHeaderValue('application/octet-stream')
        # El llamador comprueba de nuevo la ausencia justo antes de este envio.
        Confirmar-AusenciaProcesosWindows
        $avisoRespuesta = $cliente.SendAsync($peticion).GetAwaiter().GetResult()
        $resultado.HttpWns = [int]$avisoRespuesta.StatusCode
        if ($resultado.HttpWns -eq 200) { $resultado.Aceptado = $true }
        elseif ($resultado.HttpWns -eq 410 -or $resultado.HttpWns -eq 404) { $resultado.Diagnostico = 'El canal ya no esta disponible. Registralo otra vez.' }
        elseif ($resultado.HttpWns -eq 401 -or $resultado.HttpWns -eq 403) { $resultado.Diagnostico = 'WNS rechazo el envio para este canal. Falta revisar la identidad y autorizacion del receptor.' }
        elseif ($resultado.HttpWns -eq 429) { $resultado.Diagnostico = 'WNS limito los envios. Espera antes de repetir la prueba.' }
        else { $resultado.Diagnostico = 'WNS no acepto el aviso. Comparte solo el estado HTTP mostrado.' }
        return [pscustomobject]$resultado
    } catch {
        $resultado.Diagnostico = 'No se completo la etapa ' + $etapa + '. Comprueba la conexion y que Nivora Windows y el receptor esten cerrados.'
        return [pscustomobject]$resultado
    } finally {
        if ($null -ne $avisoRespuesta) { $avisoRespuesta.Dispose() }
        if ($null -ne $peticion) { $peticion.Dispose() }
        if ($null -ne $tokenRespuesta) { $tokenRespuesta.Dispose() }
        if ($null -ne $formulario) { $formulario.Dispose() }
        if ($null -ne $cliente) { $cliente.Dispose() }
        if ($null -ne $handler) { $handler.Dispose() }
        [Net.ServicePointManager]::SecurityProtocol = $tlsAnterior
        $Secreto = $null; $datosToken = $null; $textoToken = $null; $campos = $null
    }
}

function Confirmar-AusenciaProcesosWindows {
    $activos = @(Get-Process -Name 'nivora_frontend','nivora_wns_prueba' -ErrorAction SilentlyContinue)
    if ($activos.Count -gt 0) { throw 'Cierra Nivora Windows y el receptor de prueba antes del envio.' }
}

function Leer-JsonPruebaWindows {
    param([string]$Ruta)
    $item = Get-Item -LiteralPath $Ruta -ErrorAction Stop
    if ($item.PSIsContainer -or $item.Length -gt 16384) { throw 'Archivo de prueba invalido.' }
    return (ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($item.FullName)) -ErrorAction Stop)
}

function Escribir-JsonPruebaWindows {
    param([string]$Ruta, [object]$Datos)
    $temporal = $Ruta + '.' + $PID + '.tmp'
    try {
        [IO.File]::WriteAllText($temporal, ($Datos | ConvertTo-Json -Compress), (New-Object Text.UTF8Encoding($false)))
        Move-Item -LiteralPath $temporal -Destination $Ruta -Force
    } finally {
        if (Test-Path -LiteralPath $temporal) { Remove-Item -LiteralPath $temporal -Force }
    }
}

function Invoke-PruebaRecepcionWindows {
    param([switch]$Compilar, [string]$RutaSecreto, [guid]$Aplicacion, [guid]$Inquilino)
    if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) { Write-Host 'Ejecuta la prueba en Windows.'; return 1 }
    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    if ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { Write-Host 'Ejecuta desde CMD sin privilegios de administrador.'; return 1 }
    $bloqueo = New-Object Threading.Mutex($false, 'Local\Nivora.WnsPrueba.Envio')
    $adquirido = $false
    $secreto = $null
    $etapa = 'COMPILAR_Y_REGISTRAR'
    try {
        try { $adquirido = $bloqueo.WaitOne(0) } catch [Threading.AbandonedMutexException] { $adquirido = $true }
        if (-not $adquirido) { Write-Host 'Ya hay otra prueba Windows en curso.'; return 1 }
        $frontend = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\nivora-frontend'))
        & (Join-Path $frontend 'herramientas\PrepararPruebaWnsWindows.ps1') -SoloCompilar:$Compilar
        if ($Compilar) { return 0 }
        $etapa = 'COMPROBAR_PROCESOS_CERRADOS'
        Confirmar-AusenciaProcesosWindows
        $carpeta = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Nivora\WnsPrueba'
        $etapa = 'LEER_CANAL_LOCAL'
        $canal = Leer-JsonPruebaWindows (Join-Path $carpeta 'canal.json')
        $null = Validar-CanalPruebaWindows $canal.uri
        if ($canal.objetoRemoto -ne '6299d068-1204-43be-b70c-cb232584f704' -or
            [DateTime]::FromFileTimeUtc([long]$canal.expiraWindows100ns) -le [DateTime]::UtcNow) {
            throw 'El canal no corresponde a esta prueba o ya caduco.'
        }
        $exeEsperado = Join-Path $frontend 'build\wns-prueba\bin\nivora_wns_prueba.exe'
        if (-not [string]::Equals([IO.Path]::GetFullPath($canal.ejecutable), $exeEsperado, [StringComparison]::OrdinalIgnoreCase)) { throw 'El canal pertenece a otra ubicacion del receptor. Vuelve a compilar y registrar.' }
        if ([string]::IsNullOrWhiteSpace($RutaSecreto)) { $RutaSecreto = Join-Path $env:USERPROFILE 'nivora-wns-secret.txt' }
        $etapa = 'LEER_SECRETO_LOCAL'
        $secreto = Leer-SecretoWns -Ruta $RutaSecreto -Repositorio (Join-Path $PSScriptRoot '..\..\..')
        $etapa = 'COMPROBAR_LIMITE_DE_ENVIO'
        $rutaIntento = Join-Path $carpeta 'intento.json'
        if (Test-Path -LiteralPath $rutaIntento -PathType Leaf) {
            $ultimo = Leer-JsonPruebaWindows $rutaIntento
            $ultimaFecha = [DateTime]::FromFileTimeUtc([long]$ultimo.instanteWindows100ns)
            if (([DateTime]::UtcNow - $ultimaFecha).TotalSeconds -lt 60) { Write-Host 'Espera un minuto desde el ultimo intento antes de repetir.'; return 1 }
        }
        $etapa = 'PREPARAR_AVISO_NUEVO'
        $id = [guid]::NewGuid()
        $antes = [DateTime]::UtcNow
        Escribir-JsonPruebaWindows (Join-Path $carpeta 'esperada.json') @{ id = $id.ToString(); venceWindows100ns = $antes.AddMinutes(2).ToFileTimeUtc().ToString() }
        Escribir-JsonPruebaWindows $rutaIntento @{ instanteWindows100ns = $antes.ToFileTimeUtc().ToString() }
        Write-Host 'Proceso de Nivora Windows antes del envio: NO PRESENTE'
        Write-Host 'Proceso del receptor antes del envio: NO PRESENTE'
        Write-Host ('Prueba nueva: ' + $id.ToString().Substring(0,8))
        Write-Host ('Hora local del intento: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
        $etapa = 'ENVIAR_AVISO_NUEVO'
        $resultado = Enviar-PruebaWindows -Direccion $canal.uri -Prueba $id -Aplicacion $Aplicacion -Inquilino $Inquilino -Secreto $secreto
        if ($resultado.HttpMicrosoft -gt 0) { Write-Host ('HTTP de Microsoft: ' + $resultado.HttpMicrosoft) }
        if ($resultado.Codigo) { Write-Host ('Codigo de Microsoft: ' + $resultado.Codigo) }
        if ($resultado.HttpWns -gt 0) { Write-Host ('HTTP de WNS: ' + $resultado.HttpWns) }
        if (-not $resultado.Aceptado) { Write-Host ('Prueba detenida: ' + $resultado.Diagnostico); return 1 }
        Write-Host 'WNS acepto el aviso. Esperando hasta 30 segundos una activacion nueva del receptor...'
        $limite = [DateTime]::UtcNow.AddSeconds(30)
        $recepcion = $null
        do {
            try {
                $candidata = Leer-JsonPruebaWindows (Join-Path $carpeta 'recepcion.json')
                if ($candidata.id -eq $id.ToString()) { $recepcion = $candidata; break }
            } catch {}
            Start-Sleep -Milliseconds 500
        } while ([DateTime]::UtcNow -lt $limite)
        if ($null -eq $recepcion) {
            Write-Host 'Activacion del receptor: NO OBSERVADA en esta prueba.'
            try {
                $errorNativo = Leer-JsonPruebaWindows (Join-Path $carpeta 'error.json')
                if ([DateTimeOffset]::Parse($errorNativo.instanteUtc).UtcDateTime -ge $antes -and $errorNativo.etapa -match '^[A-Z_]{1,40}$') {
                    Write-Host ('Etapa nativa: ' + $errorNativo.etapa + ', HRESULT 0x' + ([uint32]$errorNativo.hresult).ToString('X8'))
                }
            } catch {}
            Write-Host 'No se confirma la recepcion con proceso cerrado. Comparte este resultado para revisar identidad y runtime.'
            return 1
        }
        Write-Host ('Activacion del receptor: ' + $recepcion.activacion)
        Write-Host ('Identificador asignado por Windows: ' + [uint32]$recepcion.idNotificacion)
        if ($recepcion.estadoShell -match '^[A-Z_]{1,40}$') { Write-Host ('Estado de presentacion del Shell: ' + $recepcion.estadoShell) }
        if ($recepcion.historial -match '^[A-Z_]{1,40}$') { Write-Host ('Aviso en historial propio: ' + $recepcion.historial) }
        Write-Host 'Aviso nuevo recibido por el receptor; se solicito su presentacion al sistema.'
        Write-Host 'Resultado visual: PENDIENTE. Pulsa Win+A y busca Nivora: aviso de prueba Windows con el codigo nuevo.'
        Write-Host 'Esto valida un receptor aislado; la integracion con la aplicacion Nivora y sus avisos reales sigue pendiente.'
        return 0
    } catch {
        # No imprimir excepciones crudas: un archivo podria contener un canal privado.
        Write-Host ('Prueba detenida en ' + $etapa + '. Revisa los mensajes anteriores; cierra Nivora Windows y comprueba los archivos locales de la prueba.')
        return 1
    } finally {
        $secreto = $null
        if ($adquirido) { $bloqueo.ReleaseMutex() }
        $bloqueo.Dispose()
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    # Las funciones de lectura y validacion no ejecutan la comprobacion al importarse.
    . (Join-Path $PSScriptRoot 'ComprobarConfiguracionWindows.ps1') -ArchivoSecreto $ArchivoSecreto -IdAplicacion $IdAplicacion -IdInquilino $IdInquilino
    $codigo = Invoke-PruebaRecepcionWindows -Compilar:$SoloCompilar -RutaSecreto $ArchivoSecreto -Aplicacion $IdAplicacion -Inquilino $IdInquilino
    exit $codigo
}
