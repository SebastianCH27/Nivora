# Compatible con Windows PowerShell 5.1. Nunca imprime secretos ni tokens.
param(
    [string]$ArchivoSecreto = '',
    [guid]$IdAplicacion = 'd5dc9335-89d3-415c-95af-83eb505893d3',
    [guid]$IdInquilino = 'f95774ac-9a23-433b-9872-2515910da8a3'
)
$ErrorActionPreference = 'Stop'

function Leer-SecretoWns {
    param([string]$Ruta, [string]$Repositorio)
    try {
        $archivo = [IO.Path]::GetFullPath($Ruta)
        $raiz = [IO.Path]::GetFullPath($Repositorio).TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)
        if ($archivo.StartsWith($raiz + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
            throw 'ruta interna'
        }
        $item = Get-Item -LiteralPath $archivo -ErrorAction Stop
        if ($item.PSIsContainer -or $item.Length -gt 4096) { throw 'archivo no valido' }
        $valor = [IO.File]::ReadAllText($archivo).Trim()
    } catch {
        throw 'No se pudo leer el secreto. Guardalo en tu carpeta de usuario como nivora-wns-secret.txt, fuera del repositorio.'
    }
    if ([string]::IsNullOrWhiteSpace($valor) -or $valor.Length -gt 2048 -or $valor -match '\s' -or $valor -match '^["'']|["'']$') {
        throw 'El archivo debe contener solo el Valor del secreto en una linea, sin comillas ni texto adicional.'
    }
    return $valor
}

function Interpretar-RespuestaWns {
    param([int]$Estado, [string]$Contenido)
    $resultado = [ordered]@{ Estado = $Estado; Valido = $false; Codigo = ''; Diagnostico = '' }
    try { $datos = ConvertFrom-Json -InputObject $Contenido -ErrorAction Stop }
    catch { $resultado.Diagnostico = 'Microsoft no devolvio una respuesta JSON valida.'; return [pscustomobject]$resultado }
    if ($Estado -eq 200) {
        $segundos = 0L
        if ($datos.access_token -is [string] -and $datos.access_token.Length -gt 0 -and
            $datos.token_type -ieq 'Bearer' -and [long]::TryParse([string]$datos.expires_in, [ref]$segundos) -and $segundos -gt 0) {
            $resultado.Valido = $true
        } else { $resultado.Diagnostico = 'La respuesta no contiene una credencial temporal valida.' }
    } else {
        # Nunca mostrar error_description: podria contener datos enviados al proveedor.
        foreach ($codigo in @($datos.error_codes)) {
            if ([string]$codigo -match '^\d{3,9}$') { $resultado.Codigo = 'AADSTS' + [string]$codigo; break }
        }
        switch ($resultado.Codigo) {
            'AADSTS7000215' { $resultado.Diagnostico = 'Secreto rechazado: comprueba que guardaste el Valor y que corresponde a Nivora Windows.' }
            'AADSTS7000222' { $resultado.Diagnostico = 'El secreto ha caducado.' }
            'AADSTS700016' { $resultado.Diagnostico = 'La aplicacion no se encontro en el directorio indicado.' }
            'AADSTS90002' { $resultado.Diagnostico = 'El directorio indicado no se encontro.' }
            'AADSTS500011' { $resultado.Diagnostico = 'El recurso WNS no esta disponible en este directorio.' }
            default { $resultado.Diagnostico = 'Microsoft rechazo la autenticacion. Comparte solo el estado HTTP y el codigo AADSTS que aparecen aqui.' }
        }
    }
    return [pscustomobject]$resultado
}

function Solicitar-ComprobacionWns {
    param([guid]$Aplicacion, [guid]$Inquilino, [string]$Secreto)
    Add-Type -AssemblyName System.Net.Http
    $handler = $null; $cliente = $null; $formulario = $null; $respuesta = $null
    $tlsAnterior = [Net.ServicePointManager]::SecurityProtocol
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
        # Destino fijo HTTPS. No se admite un servidor alternativo ni se siguen redirecciones.
        $destino = 'https://login.microsoftonline.com/' + $Inquilino.ToString() + '/oauth2/v2.0/token'
        $respuesta = $cliente.PostAsync($destino, $formulario).GetAwaiter().GetResult()
        $contenido = $respuesta.Content.ReadAsStringAsync().GetAwaiter().GetResult()
        return (Interpretar-RespuestaWns -Estado ([int]$respuesta.StatusCode) -Contenido $contenido)
    } catch {
        return [pscustomobject]@{ Estado = 0; Valido = $false; Codigo = ''; Diagnostico = 'No se pudo completar la conexion HTTPS con Microsoft. Revisa Internet, fecha y hora del equipo.' }
    } finally {
        if ($null -ne $respuesta) { $respuesta.Dispose() }
        if ($null -ne $formulario) { $formulario.Dispose() }
        if ($null -ne $cliente) { $cliente.Dispose() }
        if ($null -ne $handler) { $handler.Dispose() }
        [Net.ServicePointManager]::SecurityProtocol = $tlsAnterior
        $Secreto = $null; $contenido = $null; $campos = $null
    }
}

function Mostrar-EntornoWindows {
    $version = [Environment]::OSVersion.Version
    Write-Host ('Windows: ' + $version.ToString())
    Write-Host ('Proceso de 64 bits: ' + [Environment]::Is64BitProcess)
    try {
        $rutaVswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
        $msbuild = @()
        if (Test-Path -LiteralPath $rutaVswhere -PathType Leaf) {
            $msbuild = @(& $rutaVswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -find 'MSBuild\**\Bin\MSBuild.exe' 2>$null)
        }
        if ($msbuild.Count -gt 0) { Write-Host 'Herramientas C++ y MSBuild: DISPONIBLES' }
        else { Write-Host 'Herramientas C++ y MSBuild: NO DETECTADAS' }
    } catch { Write-Host 'Herramientas C++ y MSBuild: NO SE PUDO CONSULTAR' }
    try {
        $incluir = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\Include'
        $versiones = @(Get-ChildItem -LiteralPath $incluir -Directory -ErrorAction Stop | Where-Object { $_.Name -match '^10\.0\.\d+\.\d+$' } | Sort-Object { [version]$_.Name } -Descending)
        if ($versiones.Count -gt 0) { Write-Host ('Windows SDK: ' + $versiones[0].Name) }
        else { Write-Host 'Windows SDK: NO DETECTADO' }
    } catch { Write-Host 'Windows SDK: NO DETECTADO' }
    try {
        $paquetes = @(Get-AppxPackage -ErrorAction Stop | Where-Object { $_.Name -match 'Win(dows)?AppRuntime' } | Sort-Object Name, Version)
        if ($paquetes.Count -eq 0) { Write-Host 'Windows App Runtime: NO DETECTADO' }
        foreach ($paquete in $paquetes) { Write-Host ('Runtime: ' + $paquete.Name + ' ' + $paquete.Version + ' ' + $paquete.Architecture) }
    } catch { Write-Host 'Windows App Runtime: NO SE PUDO CONSULTAR' }
    if ($null -ne (Get-Command dotnet -ErrorAction SilentlyContinue)) { Write-Host 'Comando dotnet: DISPONIBLE' }
    else { Write-Host 'Comando dotnet: NO DETECTADO' }
}

function Invoke-ComprobacionWindows {
    param([string]$RutaSecreto, [guid]$Aplicacion, [guid]$Inquilino)
    if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) {
        Write-Host 'Esta comprobacion debe ejecutarse en tu PC Windows.'
        return 1
    }
    Write-Host 'Comprobacion previa de notificaciones Windows.'
    Write-Host 'Lee el archivo local y consulta Microsoft. No instala componentes ni inicia los servicios.'
    Mostrar-EntornoWindows
    $secreto = $null
    try {
        if ([string]::IsNullOrWhiteSpace($RutaSecreto)) { $RutaSecreto = Join-Path $env:USERPROFILE 'nivora-wns-secret.txt' }
        $repositorio = Join-Path $PSScriptRoot '..\..\..'
        $secreto = Leer-SecretoWns -Ruta $RutaSecreto -Repositorio $repositorio
        Write-Host 'Archivo del secreto: LEIDO (contenido oculto)'
        Write-Host 'Comprobando autenticacion para WNS...'
        $resultado = Solicitar-ComprobacionWns -Aplicacion $Aplicacion -Inquilino $Inquilino -Secreto $secreto
        if ($resultado.Estado -gt 0) { Write-Host ('HTTP de Microsoft: ' + $resultado.Estado) }
        if ($resultado.Valido) {
            Write-Host 'Autenticacion WNS: CONFIRMADA'
            Write-Host 'El token temporal se descarta; no se escribe en archivos ni se muestra.'
            Write-Host 'Recepcion con Nivora cerrada: TODAVIA NO COMPROBADA. Falta integrar y probar el receptor nativo.'
            return 0
        }
        if ($resultado.Codigo) { Write-Host ('Codigo de Microsoft: ' + $resultado.Codigo) }
        Write-Host ('Comprobacion detenida: ' + $resultado.Diagnostico)
        return 1
    } catch {
        Write-Host 'Comprobacion detenida: no se pudo leer un archivo de secreto valido fuera del repositorio. Revisa la ruta, el nombre y que contenga solo el Valor.'
        return 1
    } finally { $secreto = $null }
}

if ($MyInvocation.InvocationName -ne '.') {
    $codigoSalida = Invoke-ComprobacionWindows -RutaSecreto $ArchivoSecreto -Aplicacion $IdAplicacion -Inquilino $IdInquilino
    exit $codigoSalida
}
