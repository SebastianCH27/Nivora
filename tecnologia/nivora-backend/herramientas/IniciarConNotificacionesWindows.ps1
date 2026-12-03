# Windows PowerShell 5.1. Conserva Android y habilita tambien el emisor WNS.
param([string]$SecretoWindows = (Join-Path $env:USERPROFILE 'nivora-wns-secret.txt'))
$ErrorActionPreference = 'Stop'
$previoSecreto = $env:NIVORA_WNS_SECRETO
$previoEstado = $env:NIVORA_WNS_HABILITADO
try {
    $ruta = [IO.Path]::GetFullPath($SecretoWindows)
    $repositorio = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\..'))
    if ($ruta.StartsWith($repositorio.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { throw 'Guarda el secreto Windows fuera del repositorio.' }
    if (-not (Test-Path -LiteralPath $ruta -PathType Leaf)) { throw 'Guarda el Valor del secreto WNS en tu carpeta de usuario como nivora-wns-secret.txt.' }
    $env:NIVORA_WNS_SECRETO = $ruta
    $env:NIVORA_WNS_HABILITADO = 'true'
    Write-Host 'Se habilitaran las recepciones Windows y Android. Continua con identidad y el arranque habitual.'
    & (Join-Path $PSScriptRoot 'IniciarConNotificacionesAndroid.ps1')
} finally {
    if ($null -eq $previoSecreto) { Remove-Item Env:NIVORA_WNS_SECRETO -ErrorAction SilentlyContinue }
    else { $env:NIVORA_WNS_SECRETO = $previoSecreto }
    if ($null -eq $previoEstado) { Remove-Item Env:NIVORA_WNS_HABILITADO -ErrorAction SilentlyContinue }
    else { $env:NIVORA_WNS_HABILITADO = $previoEstado }
}
