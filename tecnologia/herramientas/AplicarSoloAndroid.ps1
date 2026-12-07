# Compatible con Windows PowerShell 5.1. No usa credenciales ni ejecuta SQL.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$Proyecto,
    [string]$Paquete = $PSScriptRoot,
    [string]$Respaldos = (Join-Path $env:USERPROFILE 'Nivora-respaldos')
)
$ErrorActionPreference = 'Stop'

function Get-RutaSeguraAndroid {
    param([string]$Raiz, [string]$Relativa)
    if ([string]::IsNullOrWhiteSpace($Relativa) -or
        $Relativa -notmatch '^(docs|tecnologia)/[\p{L}\p{N}._/-]+$' -and $Relativa -notin @('README.md','Jenkinsfile') -or
        @($Relativa.Split('/') | Where-Object { $_ -in @('', '.', '..', '.git') }).Count -gt 0) {
        throw "Ruta no permitida: $Relativa"
    }
    $ruta = [IO.Path]::GetFullPath((Join-Path $Raiz $Relativa))
    if (-not $ruta.StartsWith($Raiz.TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Ruta fuera del proyecto: $Relativa"
    }
    $parte = $ruta
    while ($parte -and $parte.Length -ge $Raiz.Length) {
        if (Test-Path -LiteralPath $parte) {
            if ((Get-Item -LiteralPath $parte -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw "No se admiten enlaces en: $Relativa"
            }
        }
        $parte = [IO.Path]::GetDirectoryName($parte)
    }
    return $ruta
}

function Get-HuellaTextoAndroid {
    param([string]$Ruta)
    $bytes = [IO.File]::ReadAllBytes($Ruta)
    $texto = [Text.Encoding]::UTF8.GetString($bytes).TrimStart([char]0xFEFF).Replace("`r`n", "`n")
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($texto)))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}

function Invoke-AjusteSoloAndroid {
    param([string]$Raiz, [string]$Origen, [string]$DirectorioRespaldos)
    $Raiz = [IO.Path]::GetFullPath($Raiz).TrimEnd([IO.Path]::DirectorySeparatorChar)
    $Origen = [IO.Path]::GetFullPath($Origen).TrimEnd([IO.Path]::DirectorySeparatorChar)
    $DirectorioRespaldos = [IO.Path]::GetFullPath($DirectorioRespaldos)
    if ($Origen -eq $Raiz -or $Origen.StartsWith($Raiz + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Extrae el paquete fuera del repositorio antes de aplicarlo.'
    }
    if ($DirectorioRespaldos -eq $Raiz -or $DirectorioRespaldos.StartsWith($Raiz + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'El respaldo debe quedar fuera del repositorio.'
    }
    $manifiesto = Get-Content -LiteralPath (Join-Path $Origen 'manifiesto-solo-android.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($manifiesto.esquema -ne 1) { throw 'Esquema de paquete no admitido.' }
    $marcador = Get-RutaSeguraAndroid $Raiz 'tecnologia/nivora-frontend/pubspec.yaml'
    if (-not (Test-Path -LiteralPath $marcador -PathType Leaf)) { throw 'No se encontro el proyecto Nivora.' }
    $revision = & git -C $Raiz rev-parse HEAD
    if ($LASTEXITCODE -ne 0 -or $revision -ne $manifiesto.revision_base) {
        throw 'La revision Git no coincide con la base del paquete. No se modificaron archivos.'
    }
    if ($env:OS -eq 'Windows_NT') {
        if (Get-Process -Name nivora_frontend,nivora_wns_receptor -ErrorAction SilentlyContinue) {
            throw 'Cierra Nivora de Windows antes de aplicar el ajuste.'
        }
    }
    $rutas = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($archivo in $manifiesto.archivos) {
        if (-not $rutas.Add($archivo.ruta)) { throw 'El paquete contiene rutas repetidas.' }
        $fuente = Get-RutaSeguraAndroid $Origen $archivo.ruta
        $destino = Get-RutaSeguraAndroid $Raiz $archivo.ruta
        if (-not (Test-Path -LiteralPath $fuente -PathType Leaf) -or (Get-FileHash -LiteralPath $fuente -Algorithm SHA256).Hash -ine $archivo.sha256) {
            throw "Archivo incompleto o alterado: $($archivo.ruta)"
        }
        if (Test-Path -LiteralPath $destino) {
            if (-not (Test-Path -LiteralPath $destino -PathType Leaf)) { throw "Se esperaba un archivo: $($archivo.ruta)" }
            $huella = (Get-FileHash -LiteralPath $destino -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($huella -ne $archivo.sha256 -and $huella -notin @($archivo.huellas_anteriores) -and
                (Get-HuellaTextoAndroid $destino) -notin @($archivo.huellas_anteriores)) {
                throw "Hay cambios locales no previstos en $($archivo.ruta). No se modificaron archivos."
            }
        }
    }
    foreach ($relativa in $manifiesto.retirar) {
        if (-not $rutas.Add($relativa)) { throw 'Una ruta figura como copia y eliminacion.' }
        $destino = Get-RutaSeguraAndroid $Raiz $relativa
        if (Test-Path -LiteralPath $destino -PathType Container) {
            foreach ($hijo in Get-ChildItem -LiteralPath $destino -Force -Recurse) {
                if ($hijo.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Enlace dentro de $relativa" }
            }
        }
    }
    foreach ($primera in $rutas) {
        foreach ($segunda in $rutas) {
            if ($segunda.StartsWith($primera + '/', [StringComparison]::OrdinalIgnoreCase)) {
                throw 'El paquete contiene rutas que se superponen.'
            }
        }
    }
    # Todo el contenido se verifica y respalda antes de la primera modificacion.
    $respaldo = Join-Path $DirectorioRespaldos ('solo-android-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N').Substring(0,8))
    New-Item -ItemType Directory -Path $respaldo -Force | Out-Null
    $entradas = @()
    foreach ($relativa in $rutas) {
        $destino = Get-RutaSeguraAndroid $Raiz $relativa
        $existe = Test-Path -LiteralPath $destino
        $entradas += [ordered]@{ ruta=$relativa; existia=[bool]$existe }
        if ($existe) {
            $copia = Get-RutaSeguraAndroid $respaldo $relativa
            New-Item -ItemType Directory -Path ([IO.Path]::GetDirectoryName($copia)) -Force | Out-Null
            Copy-Item -LiteralPath $destino -Destination $copia -Recurse -Force
        }
    }
    [ordered]@{ proyecto=$Raiz; revision_base=$revision; entradas=$entradas } | ConvertTo-Json -Depth 8 |
        Set-Content -LiteralPath (Join-Path $respaldo 'restauracion.json') -Encoding UTF8
    try {
        foreach ($archivo in $manifiesto.archivos) {
            $destino = Get-RutaSeguraAndroid $Raiz $archivo.ruta
            New-Item -ItemType Directory -Path ([IO.Path]::GetDirectoryName($destino)) -Force | Out-Null
            Copy-Item -LiteralPath (Get-RutaSeguraAndroid $Origen $archivo.ruta) -Destination $destino -Force
            if ((Get-FileHash -LiteralPath $destino -Algorithm SHA256).Hash -ine $archivo.sha256) { throw 'La copia no coincide con el paquete.' }
        }
        foreach ($relativa in $manifiesto.retirar) {
            $destino = Get-RutaSeguraAndroid $Raiz $relativa
            if (Test-Path -LiteralPath $destino) { Remove-Item -LiteralPath $destino -Recurse -Force }
        }
    } catch {
        $errorOriginal = $_
        try {
            foreach ($entrada in $entradas) {
                $destino = Get-RutaSeguraAndroid $Raiz $entrada.ruta
                if (Test-Path -LiteralPath $destino) { Remove-Item -LiteralPath $destino -Recurse -Force }
                if ($entrada.existia) {
                    New-Item -ItemType Directory -Path ([IO.Path]::GetDirectoryName($destino)) -Force | Out-Null
                    Copy-Item -LiteralPath (Get-RutaSeguraAndroid $respaldo $entrada.ruta) -Destination $destino -Recurse -Force
                }
            }
        } catch { throw "No se pudo completar la restauracion. Conserva el respaldo: $respaldo" }
        throw "Aplicacion interrumpida; archivos restaurados. Respaldo: $respaldo. $($errorOriginal.Exception.Message)"
    }
    Write-Host 'AJUSTE SOLO ANDROID APLICADO'
    Write-Host "Respaldo: $respaldo"
    Write-Host 'Siguiente paso: ejecutar VerificarProyecto.ps1 desde la raiz de Nivora.'
    return $respaldo
}

if ($MyInvocation.InvocationName -ne '.') {
    try { $null = Invoke-AjusteSoloAndroid $Proyecto $Paquete $Respaldos; exit 0 }
    catch { Write-Host $_.Exception.Message; exit 1 }
}
