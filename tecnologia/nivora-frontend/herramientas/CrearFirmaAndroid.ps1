# Compatible con Windows PowerShell 5.1. La clave la solicita keytool sin mostrarla.
param(
    [string]$Almacen = (Join-Path ([Environment]::GetFolderPath('UserProfile')) 'Nivora-firmas/nivora-android.p12'),
    [ValidatePattern('^[A-Za-z0-9_.-]+$')]
    [string]$Alias = 'nivora'
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$frontend = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$repositorio = [IO.Path]::GetFullPath((Join-Path $frontend '../..'))
$destino = [IO.Path]::GetFullPath($Almacen)
if ($destino.Equals($repositorio, [StringComparison]::OrdinalIgnoreCase) -or
    $destino.StartsWith($repositorio + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Guarda la firma fuera de la carpeta Nivora del repositorio.'
}
if (Test-Path -LiteralPath $destino) {
    throw 'Ese almacen ya existe. Conservalo y usa CompilarEntregaAndroid.ps1; no hace falta crear otra firma.'
}
$keytool = (Get-Command keytool -ErrorAction Stop).Source
$carpeta = Split-Path $destino -Parent
New-Item -ItemType Directory -Path $carpeta -Force | Out-Null
$temporal = Join-Path $carpeta ('.firma-' + [Guid]::NewGuid().ToString('N') + '.p12')
try {
    Write-Host 'Crear firma de Nivora: escribe una clave de al menos 6 caracteres y repitela.'
    Write-Host 'Al escribirla no apareceran caracteres. Guardala para futuras compilaciones.'
    & $keytool -genkeypair -v -keystore $temporal -storetype PKCS12 -alias $Alias -keyalg RSA -keysize 2048 -validity 10000 -dname 'CN=Nivora'
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $temporal -PathType Leaf)) {
        throw 'No se creo la firma. Revisa el mensaje de keytool y vuelve a intentarlo.'
    }
    # File.Move falla si aparecio un archivo de destino; nunca se sobrescribe.
    [IO.File]::Move($temporal, $destino)
    Write-Host 'FIRMA CREADA'
    Write-Host ('Almacen: ' + $destino)
    Write-Host ('Alias: ' + $Alias)
    Write-Host 'Conserva una copia privada del archivo y su clave. No los envies ni los subas a Git.'
} finally {
    if (Test-Path -LiteralPath $temporal) { Remove-Item -LiteralPath $temporal -Force }
}
