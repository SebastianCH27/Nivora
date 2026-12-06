# Prueba el flujo de entrega con herramientas falsas. No necesita Android SDK,
# Firebase ni claves reales y no compila una aplicacion Android.
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$motor = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
$windows = $env:OS -eq 'Windows_NT'
$temporal = Join-Path ([IO.Path]::GetTempPath()) ('Nivora entrega ' + [Guid]::NewGuid().ToString('N'))
$raiz = Join-Path $temporal 'repositorio con espacios'
$frontend = Join-Path $raiz 'tecnologia/nivora-frontend'
$herramientas = Join-Path $frontend 'herramientas'
$privado = Join-Path $temporal 'firma privada'
$almacen = Join-Path $privado 'nivora.p12'
$sdk = Join-Path $temporal 'Android SDK'
$bin = Join-Path $temporal 'bin'
$log = Join-Path $temporal 'comandos.txt'
$estado = Join-Path $temporal 'estado.json'
$resultados = Join-Path $raiz 'tecnologia/resultados/distribucion'
$casos = 0
function Afirmar([bool]$Condicion, [string]$Mensaje) { if (-not $Condicion) { throw $Mensaje } }
try {
    foreach ($d in @($herramientas,$privado,$bin,(Join-Path $frontend 'android/app'),(Join-Path $sdk 'build-tools/36.0.0'))) {
        New-Item -ItemType Directory -Path $d -Force | Out-Null
    }
    foreach ($nombre in @('CrearFirmaAndroid.ps1','CompilarEntregaAndroid.ps1')) {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot ('../' + $nombre)) -Destination (Join-Path $herramientas $nombre)
    }
    $falso = Join-Path $temporal 'herramienta.ps1'
    @'
$ErrorActionPreference = 'Stop'
$h = $args[0]
$resto = @(for ($i = 0; $i -lt [int]$env:NIVORA_TEST_ARG_COUNT; $i++) { [Environment]::GetEnvironmentVariable('NIVORA_TEST_ARG_' + $i) })
Add-Content -LiteralPath $env:NIVORA_TEST_LOG -Value ($h + '|' + ($resto -join '|'))
$escenario = $env:NIVORA_TEST_ESCENARIO
if ($h -eq 'keytool') {
    if ($resto -contains '-genkeypair') {
        $destino = $resto[[Array]::IndexOf($resto, '-keystore') + 1]
        [IO.File]::WriteAllText($destino, 'firma-falsa')
        if ($escenario -eq 'crear-falla') { exit 11 }
        exit 0
    }
    if ($escenario -eq 'clave-falla') { exit 12 }
    $destino = $resto[[Array]::IndexOf($resto, '-file') + 1]
    [IO.File]::WriteAllText($destino, 'certificado-publico-falso')
    if ($env:NIVORA_ANDROID_CLAVE -ne 'clave-solo-de-prueba') { exit 13 }
    exit 0
}
if ($h -eq 'flutter') {
    if ($resto[0] -eq 'pub') {
        if ($escenario -eq 'pub-falla') { exit 21 }
        exit 0
    }
    if ($escenario -eq 'build-falla') { exit 22 }
    if ($escenario -ne 'sin-apk') {
        New-Item -ItemType Directory -Path 'build/app/outputs/flutter-apk' -Force | Out-Null
        [IO.File]::WriteAllText((Join-Path (Get-Location).Path 'build/app/outputs/flutter-apk/app-release.apk'), 'apk-nuevo-falso')
    }
    exit 0
}
if ($h -eq 'apksigner') {
    if ($escenario -eq 'firma-falla') { exit 31 }
    $algoritmo = [Security.Cryptography.SHA256]::Create()
    try { $digest = $algoritmo.ComputeHash([Text.Encoding]::UTF8.GetBytes('certificado-publico-falso')) } finally { $algoritmo.Dispose() }
    $huella = ([BitConverter]::ToString($digest)).Replace('-', '').ToLowerInvariant()
    if ($escenario -eq 'otra-firma') { $huella = 'a' * 64 }
    if ($escenario -ne 'sin-certificado') { Write-Output ('Signer #1 certificate SHA-256 digest: ' + $huella) }
    exit 0
}
exit 99
'@ | Set-Content -LiteralPath $falso -Encoding UTF8
    function Crear-Lanzador([string]$Ruta, [string]$Nombre) {
        if ($windows) {
            # Transferir por entorno conserva los dos puntos de los argumentos
            # nativos: powershell -File los interpretaria como parametros propios.
            @('@echo off', 'setlocal', 'set NIVORA_TEST_ARG_COUNT=0', ':siguiente',
                'if "%~1"=="" goto ejecutar', 'set "NIVORA_TEST_ARG_%NIVORA_TEST_ARG_COUNT%=%~1"',
                'set /a NIVORA_TEST_ARG_COUNT+=1 >nul', 'shift', 'goto siguiente', ':ejecutar',
                ('"' + $motor + '" -NoProfile -File "' + $falso + '" ' + $Nombre),
                'exit /b %errorlevel%') | Set-Content -LiteralPath $Ruta -Encoding ASCII
        } else {
            $escape = "'" + [char]34 + "'" + [char]34 + "'"
            $lanzador = "#!/bin/sh`n" + 'i=0' + "`n" + 'for arg in "$@"; do export "NIVORA_TEST_ARG_$i=$arg"; i=$((i+1)); done' + "`n" + 'export NIVORA_TEST_ARG_COUNT=$i' + "`nexec '" + $motor.Replace("'", $escape) + "' -NoProfile -File '" + $falso.Replace("'", $escape) + "' " + $Nombre + "`n"
            [IO.File]::WriteAllText($Ruta, $lanzador, [Text.UTF8Encoding]::new($false))
            & chmod +x $Ruta
            if ($LASTEXITCODE -ne 0) { throw 'No se pudo preparar la herramienta falsa.' }
        }
    }
    foreach ($h in @('flutter','keytool')) {
        $nombre = if ($windows) { $h + '.cmd' } else { $h }
        Crear-Lanzador (Join-Path $bin $nombre) $h
    }
    $nombre = if ($windows) { 'apksigner.bat' } else { 'apksigner' }
    Crear-Lanzador (Join-Path $sdk ('build-tools/36.0.0/' + $nombre)) 'apksigner'
    $ejecutor = Join-Path $temporal 'ejecutar.ps1'
    @'
param([string]$Script,[string]$Almacen,[string]$Sdk,[string]$Api,[string]$Bin,[string]$Log,[string]$Estado,[string]$Escenario)
$ErrorActionPreference = 'Stop'
$env:PATH = $Bin + [IO.Path]::PathSeparator + $env:PATH
$env:NIVORA_TEST_LOG = $Log
$env:NIVORA_TEST_ESCENARIO = $Escenario
$env:NIVORA_ANDROID_ALMACEN = 'almacen-anterior'
$env:NIVORA_ANDROID_ALIAS = 'alias-anterior'
$env:NIVORA_ANDROID_CLAVE = 'clave-anterior-falsa'
$env:GRADLE_OPTS = '-Dprueba=true'
$inicio = (Get-Location).Path
function Read-Host { param([string]$Prompt,[switch]$AsSecureString); ConvertTo-SecureString 'clave-solo-de-prueba' -AsPlainText -Force }
$fallo = $false
$mensaje = ''
try {
    if ((Split-Path $Script -Leaf) -eq 'CrearFirmaAndroid.ps1') { & $Script -Almacen $Almacen }
    else { & $Script -Almacen $Almacen -SdkAndroid $Sdk -ApiUrl $Api }
} catch { $fallo = $true; $mensaje = $_.Exception.Message; Write-Host $mensaje }
[ordered]@{
    fallo = $fallo; mensaje = $mensaje
    almacen = $env:NIVORA_ANDROID_ALMACEN; alias = $env:NIVORA_ANDROID_ALIAS
    clave = $env:NIVORA_ANDROID_CLAVE; gradle = $env:GRADLE_OPTS
    ubicacion_restaurada = ((Get-Location).Path -eq $inicio)
} | ConvertTo-Json | Set-Content -LiteralPath $Estado -Encoding UTF8
if ($fallo) { exit 1 }; exit 0
'@ | Set-Content -LiteralPath $ejecutor -Encoding UTF8
    function Probar-Caso([string]$Nombre, [string]$Escenario = '', [string]$Api = 'https://ejemplo.ngrok-free.dev/', [string]$Script = 'CompilarEntregaAndroid.ps1', [bool]$Falla = $true, [string]$RutaAlmacen = $almacen) {
        if (Test-Path -LiteralPath $resultados) { Remove-Item -LiteralPath $resultados -Recurse -Force }
        Set-Content -LiteralPath $log -Value ''
        & $motor -NoProfile -File $ejecutor -Script (Join-Path $herramientas $Script) -Almacen $RutaAlmacen -Sdk $sdk -Api $Api -Bin $bin -Log $log -Estado $estado -Escenario $Escenario | Out-Host
        $codigo = $LASTEXITCODE
        $script:datos = Get-Content -LiteralPath $estado -Raw | ConvertFrom-Json
        Afirmar ($codigo -eq $(if ($Falla) { 1 } else { 0 }) -and $datos.fallo -eq $Falla) ($Nombre + ': resultado inesperado.')
        Afirmar ($datos.almacen -eq 'almacen-anterior' -and $datos.alias -eq 'alias-anterior' -and $datos.clave -eq 'clave-anterior-falsa' -and $datos.gradle -eq '-Dprueba=true') ($Nombre + ': no restauro las variables.')
        Afirmar $datos.ubicacion_restaurada ($Nombre + ': no restauro la ubicacion.')
        $script:llamadas = Get-Content -LiteralPath $log -Raw
        Afirmar ($llamadas -notmatch 'clave-solo-de-prueba') 'Se incluyo una clave en los argumentos.'
        if ($Falla) { Afirmar (-not (Test-Path -LiteralPath $resultados)) ($Nombre + ': publico una entrega fallida.') }
        $script:casos++
        Write-Host ('OK ' + $Nombre)
    }
    foreach ($api in @('http://ejemplo.test', 'https://u:p@ejemplo.test', 'https://ejemplo.test/api', 'https://ejemplo.test/?a=1', 'https://ejemplo.test/#x', 'https://ejemplo.test/?', 'https://ejemplo.test/#', 'https://ejemplo.test\api')) {
        Probar-Caso ('Rechaza URL ' + $api) -Api $api
        Afirmar ([string]::IsNullOrWhiteSpace($llamadas)) 'La URL invalida llego a las herramientas.'
    }
    Probar-Caso 'No compila sin firma'
    Probar-Caso 'Crea una firma fuera del repositorio' -Script 'CrearFirmaAndroid.ps1' -Falla $false
    $huellaAlmacen = (Get-FileHash -LiteralPath $almacen).Hash
    Probar-Caso 'No sobrescribe una firma existente' -Script 'CrearFirmaAndroid.ps1'
    Afirmar ((Get-FileHash -LiteralPath $almacen).Hash -eq $huellaAlmacen) 'Se modifico la firma anterior.'
    Probar-Caso 'Impide guardar firma dentro del repositorio' -Script 'CrearFirmaAndroid.ps1' -RutaAlmacen (Join-Path $raiz 'firma.p12')
    Probar-Caso 'Limpia firma parcial al fallar keytool' -Script 'CrearFirmaAndroid.ps1' -Escenario 'crear-falla' -RutaAlmacen (Join-Path $privado 'parcial.p12')
    Afirmar (@(Get-ChildItem -LiteralPath $privado -Force -Filter '.firma-*').Count -eq 0) 'Dejo una firma parcial.'
    Probar-Caso 'Exige Firebase local para avisos'
    [IO.File]::WriteAllText((Join-Path $frontend 'android/app/google-services.json'), '{}')
    Probar-Caso 'Clave incorrecta corta antes de Flutter' -Escenario 'clave-falla'
    Afirmar ($llamadas -notmatch 'flutter') 'Continuo tras fallar la clave.'
    Probar-Caso 'Fallo de dependencias corta compilacion' -Escenario 'pub-falla'
    Afirmar ($llamadas -notmatch 'build\|apk') 'Continuo tras fallar pub.'
    Probar-Caso 'Fallo de compilacion corta verificacion' -Escenario 'build-falla'
    Afirmar ($llamadas -notmatch 'apksigner') 'Verifico tras fallar build.'
    $apkAnterior = Join-Path $frontend 'build/app/outputs/flutter-apk/app-release.apk'
    New-Item -ItemType Directory -Path (Split-Path $apkAnterior -Parent) -Force | Out-Null
    [IO.File]::WriteAllText($apkAnterior, 'apk-anterior')
    Probar-Caso 'Rechaza APK antiguo si Flutter no genera otro' -Escenario 'sin-apk'
    Afirmar (-not (Test-Path -LiteralPath $apkAnterior)) 'Acepto el APK anterior.'
    Probar-Caso 'Rechaza APK con firma invalida' -Escenario 'firma-falla'
    Probar-Caso 'Rechaza APK con otro certificado' -Escenario 'otra-firma'
    Probar-Caso 'Rechaza salida sin certificado' -Escenario 'sin-certificado'
    Probar-Caso 'Entrega release HTTPS con firma y huellas' -Falla $false
    Afirmar ($llamadas -match 'pub\|get\|--enforce-lockfile' -and $llamadas -match 'build\|apk\|--release\|--no-pub\|--dart-define=NIVORA_API_URL=https://ejemplo.ngrok-free.dev') ('No compilo release con API HTTPS y lockfile. Llamadas: ' + $llamadas)
    $resumen = Get-ChildItem -LiteralPath $resultados -Recurse -Filter 'resumen.json' | Select-Object -First 1
    $entrega = Get-Content -LiteralPath $resumen.FullName -Raw | ConvertFrom-Json
    $apk = Join-Path $resumen.DirectoryName $entrega.archivo
    Afirmar ($entrega.estado -eq 'COMPILADO_Y_FIRMA_VERIFICADA' -and $entrega.api_url -eq 'https://ejemplo.ngrok-free.dev') 'Resumen incorrecto.'
    Afirmar ($entrega.sha256 -eq (Get-FileHash -LiteralPath $apk -Algorithm SHA256).Hash.ToLowerInvariant()) 'Huella del APK incorrecta.'
    Afirmar ((Get-Content -LiteralPath $resumen.FullName -Raw) -notmatch 'clave-solo-de-prueba|clave-anterior-falsa') 'El resumen contiene una clave.'
    Write-Host ('RESULTADO: ' + $casos + ' casos correctos con herramientas falsas; compilacion nativa pendiente.')
} finally {
    if (Test-Path -LiteralPath $temporal) { Remove-Item -LiteralPath $temporal -Recurse -Force }
}
