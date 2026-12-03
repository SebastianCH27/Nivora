# Windows PowerShell 5.1. Compila el receptor aislado con MSBuild y NuGet.
param([switch]$SoloCompilar)
$ErrorActionPreference = 'Stop'
if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) { throw 'Ejecuta esta herramienta en Windows.' }
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Abre CMD normalmente, sin Ejecutar como administrador. WNS no se prueba en un proceso elevado.'
}
$frontend = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$proyecto = Join-Path $frontend 'windows\wns_prueba\prueba_wns.vcxproj'
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
if (-not (Test-Path -LiteralPath $vswhere -PathType Leaf)) { throw 'No se encontro vswhere de Visual Studio.' }
$msbuild = @(& $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -find 'MSBuild\**\Bin\MSBuild.exe') | Select-Object -First 1
if ([string]::IsNullOrWhiteSpace($msbuild)) { throw 'No se encontro MSBuild con herramientas C++.' }
$versionVs = @(& $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationVersion) | Select-Object -First 1
$mayorVs = ([version]$versionVs).Major
$toolset = switch ($mayorVs) { 18 { 'v145' }; 17 { 'v143' }; default { throw 'Se necesita Visual Studio 2022 o posterior para esta prueba.' } }
$includes = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\Include'
$sdk = Get-ChildItem -LiteralPath $includes -Directory | Where-Object { $_.Name -match '^10\.0\.\d+\.\d+$' -and [version]$_.Name -ge [version]'10.0.22000.0' } | Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
if ($null -eq $sdk) { throw 'Se necesita Windows SDK 10.0.22000.0 o posterior.' }
Write-Host ('Compilando prueba WNS x64 con ' + $toolset + ', Windows SDK ' + $sdk.Name + '.')
Write-Host 'La primera compilacion descarga paquetes oficiales de NuGet. No instala un servicio ni cambia las preferencias de Nivora.'
& $msbuild $proyecto /restore /m /nologo /verbosity:minimal '/p:Configuration=Release' '/p:Platform=x64' ('/p:PlatformToolset=' + $toolset) ('/p:WindowsTargetPlatformVersion=' + $sdk.Name) '/p:RestoreSources=https://api.nuget.org/v3/index.json' | Out-Host
if ($LASTEXITCODE -ne 0) { throw 'La compilacion de la prueba WNS no termino correctamente. Comparte los errores de MSBuild.' }
$exe = Join-Path $frontend 'build\wns-prueba\bin\nivora_wns_prueba.exe'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'MSBuild no genero el receptor esperado.' }
Write-Host 'Receptor aislado Windows: COMPILADO'
if (-not $SoloCompilar) {
    & $exe --registrar | Out-Host
    if ($LASTEXITCODE -ne 0) { throw 'El receptor no pudo registrar el canal. Comparte la etapa y el HRESULT que aparecen arriba.' }
}
