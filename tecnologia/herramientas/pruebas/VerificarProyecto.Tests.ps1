# Prueba el orquestador con herramientas falsas, sin MySQL, SDK ni proyectos Java reales.
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$motor = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
$windows = $env:OS -eq 'Windows_NT'
$temporal = Join-Path ([IO.Path]::GetTempPath()) ('Nivora prueba ' + [Guid]::NewGuid().ToString('N'))
$bin = Join-Path $temporal 'bin'
$raiz = Join-Path $temporal 'proyecto con espacios'
$script = Join-Path $raiz 'tecnologia/herramientas/VerificarProyecto.ps1'
$resumen = Join-Path $raiz 'tecnologia/resultados/verificacion/resumen.json'
$log = Join-Path $temporal 'comandos.log'
$pathPrevio = $env:PATH
$logPrevio = $env:NIVORA_PRUEBA_LOG
$escenarioPrevio = $env:NIVORA_PRUEBA_ESCENARIO
$casos = 0
function Afirmar([bool]$Condicion, [string]$Mensaje) { if (-not $Condicion) { throw $Mensaje } }
try {
    foreach ($d in @($bin, (Split-Path $script -Parent), (Join-Path $raiz 'tecnologia/empresa-agua'), (Join-Path $raiz 'tecnologia/nivora-backend'), (Join-Path $raiz 'tecnologia/nivora-frontend'))) {
        New-Item -ItemType Directory -Force -Path $d | Out-Null
    }
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot '../VerificarProyecto.ps1') -Destination $script
    Set-Content -LiteralPath (Join-Path $raiz 'tecnologia/nivora-frontend/pubspec.lock') -Value '# fixture' -Encoding UTF8
    $falso = Join-Path $temporal 'herramienta.ps1'
    @'
$ErrorActionPreference = 'Stop'
$h = $args[0]
$resto = @($args | Select-Object -Skip 1)
$nombre = Split-Path (Get-Location).Path -Leaf
Add-Content -LiteralPath $env:NIVORA_PRUEBA_LOG -Value ($h + '|' + $nombre + '|' + ($resto -join ' '))
if ($h -eq 'git') { Write-Output ('a' * 40); exit 0 }
if ($h -in @('java','javac')) { Write-Output 'Herramienta falsa 21'; exit 0 }
$escenario = $env:NIVORA_PRUEBA_ESCENARIO
if ($h -eq 'maven') {
    if (($escenario -eq 'empresa-falla' -and $nombre -eq 'empresa-agua') -or ($escenario -eq 'backend-falla' -and $nombre -eq 'nivora-backend')) { exit 23 }
    if ($escenario -ne 'sin-xml') {
        New-Item -ItemType Directory -Path 'target/surefire-reports' -Force | Out-Null
        Set-Content -LiteralPath 'target/surefire-reports/TEST-falso.xml' -Value '<testsuite tests="2" failures="0" errors="0" skipped="0" />'
    }
    if ($escenario -ne 'sin-jacoco') {
        New-Item -ItemType Directory -Path 'target/site/jacoco' -Force | Out-Null
        $missed = if ($escenario -eq 'jacoco-negativo') { '-1' } else { '1' }
        $lineas = if ($escenario -eq 'jacoco-sin-lineas') { '' } else { '<counter type="LINE" missed="' + $missed + '" covered="3" />' }
        $clases = if ($escenario -eq 'jacoco-sin-clases') { '' } else { '<package name="falso"><class name="falso/Ejemplo" /></package>' }
        $informe = '<!DOCTYPE report SYSTEM "https://invalid.example/jacoco.dtd"><report name="prueba">' + $clases + $lineas + '<counter type="BRANCH" missed="0" covered="0" /><counter type="INSTRUCTION" missed="2" covered="8" /></report>'
        if ($escenario -eq 'jacoco-roto') { $informe = '<report>' }
        Set-Content -LiteralPath 'target/site/jacoco/jacoco.xml' -Value $informe
    }
    exit 0
}
if ($h -eq 'flutter') {
    if ($resto[0] -eq '--version') { Write-Output 'Flutter falso Dart 3.14'; exit 0 }
    if (($escenario -eq 'pub-falla' -and $resto[0] -eq 'pub') -or ($escenario -eq 'analyze-falla' -and $resto[0] -eq 'analyze')) { exit 31 }
    if ($resto[0] -eq 'test' -and $escenario -ne 'sin-lcov') {
        New-Item -ItemType Directory -Path 'coverage' -Force | Out-Null
        $hit = if ($escenario -eq 'lcov-invalido') { 3 } else { 1 }
        Set-Content -LiteralPath 'coverage/lcov.info' -Value @('SF:lib/falso.dart','LF:2',('LH:' + $hit),'end_of_record')
    }
    exit 0
}
exit 99
'@ | Set-Content -LiteralPath $falso -Encoding UTF8
    function Crear-Lanzador([string]$Ruta, [string]$Herramienta) {
        if ($windows) {
            ('@echo off' + "`r`n" + '"' + $motor + '" -NoProfile -File "' + $falso + '" ' + $Herramienta + ' %*' + "`r`n" + 'exit /b %errorlevel%') | Set-Content -LiteralPath $Ruta -Encoding ASCII
        } else {
            $escapeComilla = "'" + [char]34 + "'" + [char]34 + "'"
            $texto = "#!/bin/sh`nexec '" + $motor.Replace("'", $escapeComilla) + "' -NoProfile -File '" + $falso.Replace("'", $escapeComilla) + "' " + $Herramienta + ' "$@"' + "`n"
            [IO.File]::WriteAllText($Ruta, $texto, [Text.UTF8Encoding]::new($false))
            & chmod +x $Ruta
            if ($LASTEXITCODE -ne 0) { throw 'No se pudo preparar un lanzador de prueba.' }
        }
    }
    foreach ($h in @('git','java','javac','flutter')) {
        $nombre = if ($windows) { $h + '.cmd' } else { $h }
        Crear-Lanzador (Join-Path $bin $nombre) $h
    }
    foreach ($m in @('empresa-agua','nivora-backend')) {
        $nombre = if ($windows) { 'mvnw.cmd' } else { 'mvnw' }
        Crear-Lanzador (Join-Path $raiz ('tecnologia/' + $m + '/' + $nombre)) 'maven'
    }
    $env:PATH = $bin + [IO.Path]::PathSeparator + $pathPrevio
    $env:NIVORA_PRUEBA_LOG = $log
    function Probar-Caso([string]$Nombre, [string]$Escenario, [string[]]$Opciones, [int]$Codigo, [string]$Estado) {
        $env:NIVORA_PRUEBA_ESCENARIO = $Escenario
        Set-Content -LiteralPath $log -Value ''
        & $motor -NoProfile -File $script @Opciones | Out-Host
        Afirmar ($LASTEXITCODE -eq $Codigo) ($Nombre + ': codigo de salida inesperado.')
        $script:datos = Get-Content -LiteralPath $resumen -Raw | ConvertFrom-Json
        Afirmar ($script:datos.estado -eq $Estado) ($Nombre + ': estado incorrecto.')
        $script:llamadas = Get-Content -LiteralPath $log -Raw
        $script:casos++
        Write-Host ('OK ' + $Nombre)
    }
    Probar-Caso 'Preparacion sin ejecutar suites' '' @('-SoloComprobar') 0 'PREPARACION_COMPROBADA'
    Afirmar ($llamadas -notmatch 'maven|\|pub |\|test ') 'La preparacion ejecuto pruebas.'
    Probar-Caso 'Flujo completo y rutas con espacios' '' @() 0 'APROBADO'
    Afirmar ($datos.pruebas_java.'empresa-agua'.pruebas -eq 2 -and $datos.pruebas_java.'nivora-backend'.pruebas -eq 2) 'Totales Surefire incorrectos.'
    Afirmar ($datos.cobertura_dart.porcentaje -eq 50) 'Cobertura incorrecta.'
    Probar-Caso 'Seleccion Empresa' '' @('-Componente','Empresa') 0 'APROBADO'
    Afirmar ($llamadas -notmatch 'flutter|maven\|nivora-backend') 'Se ejecutaron componentes ajenos.'
    Probar-Caso 'Seleccion Backend' '' @('-Componente','Backend') 0 'APROBADO'
    Afirmar ($llamadas -notmatch 'flutter|maven\|empresa-agua') 'Se ejecutaron componentes ajenos.'
    Probar-Caso 'Seleccion Frontend' '' @('-Componente','Frontend') 0 'APROBADO'
    Afirmar ($llamadas -notmatch 'maven|javac') 'Frontend ejecuto Java.'
    Probar-Caso 'Fallo Empresa corta el flujo' 'empresa-falla' @() 1 'FALLIDO'
    Afirmar ($llamadas -notmatch 'maven\|nivora-backend|\|pub ') 'Continuo tras el fallo de Empresa.'
    Afirmar (($datos.pasos | Where-Object { $_.codigo -eq 23 }).Count -eq 1) 'No conservo el codigo nativo.'
    Probar-Caso 'Fallo Backend corta Flutter' 'backend-falla' @() 1 'FALLIDO'
    Afirmar ($llamadas -notmatch '\|pub |\|test ') 'Continuo tras el fallo de Backend.'
    Probar-Caso 'Fallo pub corta analyze' 'pub-falla' @('-Componente','Frontend') 1 'FALLIDO'
    Afirmar ($llamadas -notmatch '\|analyze|\|test ') 'Continuo tras el fallo de pub.'
    Probar-Caso 'Fallo analyze corta test' 'analyze-falla' @('-Componente','Frontend') 1 'FALLIDO'
    Afirmar ($llamadas -notmatch '\|test ') 'Continuo tras el fallo de analyze.'
    Probar-Caso 'Crear informe anterior' '' @('-Componente','Empresa') 0 'APROBADO'
    Probar-Caso 'Rechaza informe Java ausente o antiguo' 'sin-xml' @('-Componente','Empresa') 1 'FALLIDO'
    Probar-Caso 'Crear JaCoCo anterior' '' @('-Componente','Backend') 0 'APROBADO'
    Afirmar ($datos.cobertura_java.'nivora-backend'.lineas.porcentaje -eq 75) 'Porcentaje de lineas Java incorrecto.'
    Afirmar ($datos.cobertura_java.'nivora-backend'.ramas.total -eq 0 -and $null -eq $datos.cobertura_java.'nivora-backend'.ramas.porcentaje) 'Las ramas inexistentes no deben ser 100%.'
    Probar-Caso 'Rechaza JaCoCo ausente o antiguo' 'sin-jacoco' @('-Componente','Backend') 1 'FALLIDO'
    Probar-Caso 'Rechaza JaCoCo sin lineas' 'jacoco-sin-lineas' @('-Componente','Backend') 1 'FALLIDO'
    Probar-Caso 'Rechaza JaCoCo sin clases' 'jacoco-sin-clases' @('-Componente','Backend') 1 'FALLIDO'
    Probar-Caso 'Rechaza JaCoCo negativo' 'jacoco-negativo' @('-Componente','Backend') 1 'FALLIDO'
    Probar-Caso 'Rechaza JaCoCo roto' 'jacoco-roto' @('-Componente','Backend') 1 'FALLIDO'
    Probar-Caso 'Crear LCOV anterior' '' @('-Componente','Frontend') 0 'APROBADO'
    Probar-Caso 'Rechaza LCOV ausente o antiguo' 'sin-lcov' @('-Componente','Frontend') 1 'FALLIDO'
    Probar-Caso 'Rechaza LCOV incoherente' 'lcov-invalido' @('-Componente','Frontend') 1 'FALLIDO'
    Probar-Caso 'Compilacion APK explicita' '' @('-Componente','Frontend','-GenerarApk') 0 'APROBADO'
    Afirmar ($llamadas -match 'build apk --debug --no-pub') 'No ejecuto la compilacion elegida.'
    Probar-Caso 'Rechaza compilacion en componente ajeno' '' @('-Componente','Empresa','-GenerarApk') 1 'FALLIDO'
    if (-not $windows) {
        Probar-Caso 'Rechaza bundle Windows en Linux' '' @('-Componente','Frontend','-GenerarWindows') 1 'FALLIDO'
    }
    Write-Host ('RESULTADO: ' + $casos + ' casos correctos con herramientas falsas.')
} finally {
    $env:PATH = $pathPrevio
    foreach ($par in @(@('NIVORA_PRUEBA_LOG',$logPrevio), @('NIVORA_PRUEBA_ESCENARIO',$escenarioPrevio))) {
        if ($null -eq $par[1]) { Remove-Item ('Env:' + $par[0]) -ErrorAction SilentlyContinue }
        else { Set-Item ('Env:' + $par[0]) $par[1] }
    }
    if (Test-Path -LiteralPath $temporal) { Remove-Item -LiteralPath $temporal -Recurse -Force }
}
