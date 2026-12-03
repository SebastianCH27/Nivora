# Windows PowerShell 5.1. No imprime el contenido de las credenciales.
param([string]$Credenciales = (Join-Path $env:USERPROFILE 'nivora-firebase-admin.json'))
$ErrorActionPreference = 'Stop'
$previaRuta = $env:NIVORA_FCM_CREDENCIALES
$previoEstado = $env:NIVORA_FCM_HABILITADO
try {
    $ruta = [IO.Path]::GetFullPath($Credenciales)
    $repositorio = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\..'))
    if ($ruta.StartsWith($repositorio.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Conserva la cuenta de servicio fuera del repositorio.'
    }
    if (-not (Test-Path -LiteralPath $ruta -PathType Leaf)) {
        throw 'Guarda primero la cuenta de servicio en tu carpeta de usuario como nivora-firebase-admin.json.'
    }
    $env:NIVORA_FCM_CREDENCIALES = $ruta
    $env:NIVORA_FCM_HABILITADO = 'true'
    Write-Host 'Se habilitara la recepcion Android. Continua con la comprobacion de identidad y el arranque habitual.'
    & (Join-Path $PSScriptRoot 'IniciarConIdentidad.ps1')
} finally {
    if ($null -eq $previaRuta) { Remove-Item Env:NIVORA_FCM_CREDENCIALES -ErrorAction SilentlyContinue }
    else { $env:NIVORA_FCM_CREDENCIALES = $previaRuta }
    if ($null -eq $previoEstado) { Remove-Item Env:NIVORA_FCM_HABILITADO -ErrorAction SilentlyContinue }
    else { $env:NIVORA_FCM_HABILITADO = $previoEstado }
}
