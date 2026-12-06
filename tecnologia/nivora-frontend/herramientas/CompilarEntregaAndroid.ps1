# Compatible con Windows PowerShell 5.1. Genera y comprueba el APK de entrega.
param(
    [Parameter(Mandatory = $true)]
    [string]$ApiUrl,
    [string]$Almacen = (Join-Path ([Environment]::GetFolderPath('UserProfile')) 'Nivora-firmas/nivora-android.p12'),
    [ValidatePattern('^[A-Za-z0-9_.-]+$')]
    [string]$Alias = 'nivora',
    [string]$SdkAndroid
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$uri = $null
if (-not [Uri]::TryCreate($ApiUrl, [UriKind]::Absolute, [ref]$uri) -or
    $uri.Scheme -ne 'https' -or [string]::IsNullOrWhiteSpace($uri.Host) -or
    $uri.UserInfo -ne '' -or $uri.Query -ne '' -or $uri.Fragment -ne '' -or
    $uri.AbsolutePath -ne '/' -or $ApiUrl -match '[\s\\?#]') {
    throw 'ApiUrl debe ser el origen HTTPS, sin usuario, ruta, consulta ni fragmento.'
}
$api = $uri.GetLeftPart([UriPartial]::Authority)
$frontend = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$repositorio = [IO.Path]::GetFullPath((Join-Path $frontend '../..'))
$almacenCompleto = [IO.Path]::GetFullPath($Almacen)
if ($almacenCompleto.StartsWith($repositorio + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'El almacen de firma debe estar fuera del repositorio.'
}
if (-not (Test-Path -LiteralPath $almacenCompleto -PathType Leaf)) {
    throw 'Falta el almacen de firma. Ejecuta primero herramientas/CrearFirmaAndroid.ps1.'
}
if (-not (Test-Path -LiteralPath (Join-Path $frontend 'android/app/google-services.json') -PathType Leaf)) {
    throw 'Falta android/app/google-services.json. Conserva la configuracion Firebase local para la recepcion de avisos.'
}
$flutter = (Get-Command flutter -ErrorAction Stop).Source
$keytool = (Get-Command keytool -ErrorAction Stop).Source
if ([string]::IsNullOrWhiteSpace($SdkAndroid)) {
    $SdkAndroid = $env:ANDROID_HOME
    if ([string]::IsNullOrWhiteSpace($SdkAndroid)) { $SdkAndroid = $env:ANDROID_SDK_ROOT }
    if ([string]::IsNullOrWhiteSpace($SdkAndroid) -and $env:LOCALAPPDATA) {
        $SdkAndroid = Join-Path $env:LOCALAPPDATA 'Android/Sdk'
    }
}
if ([string]::IsNullOrWhiteSpace($SdkAndroid) -or -not (Test-Path -LiteralPath (Join-Path $SdkAndroid 'build-tools') -PathType Container)) {
    throw 'No se encontro Android SDK. Indica su carpeta mediante -SdkAndroid.'
}
$nombreFirmador = if ($env:OS -eq 'Windows_NT') { 'apksigner.bat' } else { 'apksigner' }
$firmador = Get-ChildItem -LiteralPath (Join-Path $SdkAndroid 'build-tools') -Directory |
    Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } |
    Sort-Object { [version]$_.Name } -Descending |
    ForEach-Object { Join-Path $_.FullName $nombreFirmador } |
    Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (-not $firmador) { throw 'Falta apksigner en Android SDK Build-Tools.' }
$variables = @('NIVORA_ANDROID_ALMACEN', 'NIVORA_ANDROID_ALIAS', 'NIVORA_ANDROID_CLAVE', 'GRADLE_OPTS')
$anteriores = @{}
foreach ($nombre in $variables) { $anteriores[$nombre] = [Environment]::GetEnvironmentVariable($nombre, 'Process') }
$temporal = Join-Path ([IO.Path]::GetTempPath()) ('nivora-cert-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temporal | Out-Null
$certificado = Join-Path $temporal 'firma.der'
$clave = $null
$ubicacionCambiada = $false
try {
    $clave = Read-Host 'Clave del almacen de firma Android (no se muestra)' -AsSecureString
    if ($clave.Length -eq 0) { throw 'La clave no puede estar vacia.' }
    $env:NIVORA_ANDROID_ALMACEN = $almacenCompleto
    $env:NIVORA_ANDROID_ALIAS = $Alias
    $env:NIVORA_ANDROID_CLAVE = [System.Net.NetworkCredential]::new('', $clave).Password
    # Evita guardar los valores de la firma en la cache de configuracion de Gradle.
    $env:GRADLE_OPTS = ($anteriores['GRADLE_OPTS'] + ' -Dorg.gradle.configuration-cache=false').Trim()
    & $keytool -exportcert -keystore $almacenCompleto -storetype PKCS12 -alias $Alias -storepass:env NIVORA_ANDROID_CLAVE -file $certificado | Out-Host
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $certificado -PathType Leaf)) {
        throw 'No se pudo abrir la firma. Revisa la clave, el alias y el almacen.'
    }
    $huellaFirma = (Get-FileHash -LiteralPath $certificado -Algorithm SHA256).Hash.ToLowerInvariant()
    Push-Location $frontend
    $ubicacionCambiada = $true
    Write-Host ('API de la entrega: ' + $api)
    & $flutter pub get --enforce-lockfile | Out-Host
    if ($LASTEXITCODE -ne 0) { throw 'No se pudieron preparar las dependencias bloqueadas.' }
    $apkOrigen = Join-Path $frontend 'build/app/outputs/flutter-apk/app-release.apk'
    if (Test-Path -LiteralPath $apkOrigen) { Remove-Item -LiteralPath $apkOrigen -Force }
    & $flutter build apk --release --no-pub ('--dart-define=NIVORA_API_URL=' + $api) | Out-Host
    if ($LASTEXITCODE -ne 0) { throw 'Fallo la compilacion release. No se genero una nueva entrega.' }
    if (-not (Test-Path -LiteralPath $apkOrigen -PathType Leaf)) { throw 'Flutter no genero app-release.apk.' }
    $verificacion = @(& $firmador verify --verbose --print-certs $apkOrigen)
    $codigoFirma = $LASTEXITCODE
    $verificacion | Out-Host
    if ($codigoFirma -ne 0) { throw 'El APK no supero la comprobacion de firma de apksigner.' }
    $firmas = [regex]::Matches(($verificacion -join "`n"), '(?im)^Signer #\d+ certificate SHA-256 digest:\s*([0-9a-f]{64})\s*$')
    if ($firmas.Count -ne 1 -or $firmas[0].Groups[1].Value.ToLowerInvariant() -ne $huellaFirma) {
        throw 'El APK no tiene el certificado esperado del almacen de entrega.'
    }
    $salida = Join-Path $repositorio ('tecnologia/resultados/distribucion/android-' + [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Path $salida | Out-Null
    $apk = Join-Path $salida 'Nivora-android.apk'
    Copy-Item -LiteralPath $apkOrigen -Destination $apk
    $resumen = [ordered]@{
        esquema = 1
        estado = 'COMPILADO_Y_FIRMA_VERIFICADA'
        fecha_utc = [DateTime]::UtcNow.ToString('o')
        api_url = $api
        archivo = 'Nivora-android.apk'
        sha256 = (Get-FileHash -LiteralPath $apk -Algorithm SHA256).Hash.ToLowerInvariant()
        certificado_sha256 = $huellaFirma
        alcance = 'Compilacion release y firma; pendiente instalar y comprobar acceso y avisos en Android fisico.'
    }
    $resumen | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $salida 'resumen.json') -Encoding UTF8
    Write-Host 'APK DE ENTREGA COMPILADO Y FIRMA VERIFICADA'
    Write-Host ('APK: ' + $apk)
    Write-Host ('Resumen: ' + (Join-Path $salida 'resumen.json'))
    Write-Host 'Copia solo el APK al celular. La firma privada permanece en tu PC.'
} finally {
    if ($ubicacionCambiada) { Pop-Location }
    foreach ($nombre in $variables) { [Environment]::SetEnvironmentVariable($nombre, $anteriores[$nombre], 'Process') }
    if ($null -ne $clave) { $clave.Dispose() }
    if (Test-Path -LiteralPath $temporal) { Remove-Item -LiteralPath $temporal -Recurse -Force }
}
