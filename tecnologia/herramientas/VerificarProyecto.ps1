# Windows PowerShell 5.1; tambien permite verificar Java/Dart con PowerShell 7 en Linux.
[CmdletBinding()]
param(
    [ValidateSet('Todo', 'Empresa', 'Backend', 'Frontend')]
    [string]$Componente = 'Todo',
    [switch]$SoloComprobar,
    [switch]$GenerarApk,
    [switch]$GenerarWindows
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

function Invoke-PasoNivora {
    param([hashtable]$Contexto, [string]$Nombre, [string]$Carpeta,
          [string]$Ejecutable, [string[]]$Argumentos)
    $paso = [ordered]@{ nombre = $Nombre; estado = 'EN_CURSO'; codigo = $null }
    $Contexto.pasos.Add($paso)
    Write-Host ('--- ' + $Nombre)
    Push-Location -LiteralPath $Carpeta
    try {
        $global:LASTEXITCODE = 0
        & $Ejecutable @Argumentos | ForEach-Object { Write-Host $_ }
        $paso.codigo = $LASTEXITCODE
        if ($LASTEXITCODE -ne 0) { throw ('El comando termino con codigo ' + $LASTEXITCODE + '.') }
        $paso.estado = 'APROBADO'
    } catch {
        $paso.estado = 'FALLIDO'
        throw
    } finally { Pop-Location }
}

function Get-PruebasJavaNivora {
    param([string]$Carpeta)
    $archivos = @(Get-ChildItem -LiteralPath $Carpeta -Filter 'TEST-*.xml' -File -ErrorAction SilentlyContinue)
    if ($archivos.Count -eq 0) { throw 'Maven no genero informes TEST-*.xml de esta ejecucion.' }
    $total = [ordered]@{ pruebas = 0; fallos = 0; errores = 0; omitidas = 0; clases = $archivos.Count }
    foreach ($archivo in $archivos) {
        [xml]$xml = Get-Content -LiteralPath $archivo.FullName -Raw
        $suite = $xml.testsuite
        if ($null -eq $suite) { throw 'Informe Surefire sin testsuite.' }
        $total.pruebas += [int]$suite.tests
        $total.fallos += [int]$suite.failures
        $total.errores += [int]$suite.errors
        $total.omitidas += [int]$suite.skipped
    }
    if ($total.pruebas -le 0 -or $total.fallos -gt 0 -or $total.errores -gt 0) {
        throw 'Los informes Java no acreditan una verificacion correcta.'
    }
    return $total
}

function Get-CoberturaNivora {
    param([string]$Archivo)
    if (-not (Test-Path -LiteralPath $Archivo -PathType Leaf)) { throw 'Flutter no genero coverage/lcov.info.' }
    $medida = [ordered]@{ archivos = 0; lineas = 0; cubiertas = 0; porcentaje = $null }
    foreach ($linea in Get-Content -LiteralPath $Archivo) {
        if ($linea -match '^SF:') { $medida.archivos++ }
        elseif ($linea -match '^LF:(\d+)$') { $medida.lineas += [int]$Matches[1] }
        elseif ($linea -match '^LH:(\d+)$') { $medida.cubiertas += [int]$Matches[1] }
    }
    if ($medida.archivos -eq 0 -or $medida.lineas -le 0 -or $medida.cubiertas -gt $medida.lineas) {
        throw 'LCOV no contiene una medida de lineas valida.'
    }
    $medida.porcentaje = [Math]::Round(100.0 * $medida.cubiertas / $medida.lineas, 2)
    return $medida
}

function Get-CoberturaJavaNivora {
    param([string]$Archivo)
    if (-not (Test-Path -LiteralPath $Archivo -PathType Leaf)) {
        throw 'Maven no genero target/site/jacoco/jacoco.xml de esta ejecucion.'
    }
    # JaCoCo declara una DTD; no se necesita descargarla para leer sus contadores.
    $ajustes = [System.Xml.XmlReaderSettings]::new()
    $ajustes.DtdProcessing = [System.Xml.DtdProcessing]::Ignore
    $ajustes.XmlResolver = $null
    $lector = [System.Xml.XmlReader]::Create($Archivo, $ajustes)
    $xml = [System.Xml.XmlDocument]::new()
    $xml.XmlResolver = $null
    try { $xml.Load($lector) } finally { $lector.Dispose() }
    if ($xml.DocumentElement.LocalName -ne 'report') { throw 'Informe JaCoCo sin report.' }
    $medida = [ordered]@{ clases = @($xml.SelectNodes('/report/package/class')).Count }
    foreach ($par in @(@('LINE','lineas'), @('BRANCH','ramas'), @('INSTRUCTION','instrucciones'))) {
        $contadores = @($xml.SelectNodes('/report/counter') | Where-Object { $_.type -eq $par[0] })
        if ($contadores.Count -ne 1) { throw ('Contador JaCoCo ausente o repetido: ' + $par[0]) }
        [long]$cubiertas = 0
        [long]$faltantes = 0
        if (-not [long]::TryParse($contadores[0].GetAttribute('covered'), [ref]$cubiertas) -or
            -not [long]::TryParse($contadores[0].GetAttribute('missed'), [ref]$faltantes) -or
            $cubiertas -lt 0 -or $faltantes -lt 0 -or $cubiertas -gt ([long]::MaxValue - $faltantes)) {
            throw 'Contadores JaCoCo invalidos.'
        }
        $total = $cubiertas + $faltantes
        $porcentaje = if ($total -gt 0) { [Math]::Round(100.0 * $cubiertas / $total, 2) } else { $null }
        $medida[$par[1]] = [ordered]@{ total = $total; cubiertas = $cubiertas; sin_cubrir = $faltantes; porcentaje = $porcentaje }
    }
    if ($medida.clases -le 0 -or $medida.lineas.total -le 0 -or $medida.instrucciones.total -le 0) {
        throw 'JaCoCo no contiene clases y lineas de produccion medibles.'
    }
    return $medida
}

function Start-VerificacionNivora {
    param([string]$Raiz, [string]$Seleccion, [bool]$Comprobar, [bool]$Apk, [bool]$Windows)
    $salida = Join-Path $Raiz 'tecnologia/resultados/verificacion'
    New-Item -ItemType Directory -Force -Path $salida | Out-Null
    $informe = Join-Path $salida 'resumen.json'
    $contexto = @{ pasos = [System.Collections.Generic.List[object]]::new() }
    $resultado = [ordered]@{
        esquema = 2; inicio_utc = [DateTime]::UtcNow.ToString('o'); fin_utc = $null
        componente = $Seleccion; solo_comprobar = $Comprobar; estado = 'EN_CURSO'
        revision_git = $null; pasos = @(); pruebas_java = [ordered]@{}
        cobertura_java = [ordered]@{}; cobertura_dart = $null
        alcance = 'Verificacion tecnica; no inicia servicios ni prueba recepcion fisica o distribucion.'
    }
    try {
        if (($Apk -or $Windows) -and $Seleccion -notin @('Todo', 'Frontend')) {
            throw 'Las opciones de compilacion requieren Todo o Frontend.'
        }
        if ($Windows -and $env:OS -ne 'Windows_NT') { throw 'El bundle Windows requiere un agente Windows.' }
        $javaIncluido = $Seleccion -in @('Todo', 'Empresa', 'Backend')
        $flutterIncluido = $Seleccion -in @('Todo', 'Frontend')
        $git = (Get-Command git -ErrorAction Stop).Source
        $revision = & $git -C $Raiz rev-parse HEAD 2>$null
        if ($LASTEXITCODE -eq 0) { $resultado.revision_git = "$revision".Trim() }
        if ($javaIncluido) {
            $java = (Get-Command java -ErrorAction Stop).Source
            $javac = (Get-Command javac -ErrorAction Stop).Source
            Invoke-PasoNivora $contexto 'Java disponible (usar JDK 21)' $Raiz $java @('--version')
            Invoke-PasoNivora $contexto 'Compilador Java disponible' $Raiz $javac @('-version')
            foreach ($m in @('empresa-agua', 'nivora-backend')) {
                if ($Seleccion -eq 'Empresa' -and $m -ne 'empresa-agua') { continue }
                if ($Seleccion -eq 'Backend' -and $m -ne 'nivora-backend') { continue }
                $wrapper = if ($env:OS -eq 'Windows_NT') { 'mvnw.cmd' } else { 'mvnw' }
                if (-not (Test-Path -LiteralPath (Join-Path $Raiz "tecnologia/$m/$wrapper"))) {
                    throw ('Falta Maven Wrapper en ' + $m + '.')
                }
            }
        }
        if ($flutterIncluido) {
            $flutter = (Get-Command flutter -ErrorAction Stop).Source
            Invoke-PasoNivora $contexto 'Flutter disponible (Dart 3.14)' $Raiz $flutter @('--version')
            if (-not (Test-Path -LiteralPath (Join-Path $Raiz 'tecnologia/nivora-frontend/pubspec.lock'))) {
                throw 'Falta el lockfile de Flutter.'
            }
        }
        if ($Comprobar) {
            $resultado.estado = 'PREPARACION_COMPROBADA'
            Write-Host 'Preparacion comprobada. No se ejecutaron pruebas ni compilaciones.'
            return
        }
        if ($javaIncluido) {
            foreach ($m in @('empresa-agua', 'nivora-backend')) {
                if ($Seleccion -eq 'Empresa' -and $m -ne 'empresa-agua') { continue }
                if ($Seleccion -eq 'Backend' -and $m -ne 'nivora-backend') { continue }
                $carpeta = Join-Path $Raiz "tecnologia/$m"
                $reportes = Join-Path $carpeta 'target/surefire-reports'
                # Solo resultados regenerables del componente elegido; evita leer informes antiguos.
                if (Test-Path -LiteralPath $reportes) { Remove-Item -LiteralPath $reportes -Recurse -Force }
                foreach ($relativa in @('target/site/jacoco', 'target/jacoco.exec')) {
                    $anterior = Join-Path $carpeta $relativa
                    if (Test-Path -LiteralPath $anterior) { Remove-Item -LiteralPath $anterior -Recurse -Force }
                }
                if ($env:OS -eq 'Windows_NT') {
                    Invoke-PasoNivora $contexto "$m clean verify" $carpeta (Join-Path $carpeta 'mvnw.cmd') @('-B', '-ntp', 'clean', 'verify')
                } else {
                    $bash = (Get-Command bash -ErrorAction Stop).Source
                    Invoke-PasoNivora $contexto "$m clean verify" $carpeta $bash @('./mvnw', '-B', '-ntp', 'clean', 'verify')
                }
                $resultado.pruebas_java[$m] = Get-PruebasJavaNivora $reportes
                $resultado.cobertura_java[$m] = Get-CoberturaJavaNivora (Join-Path $carpeta 'target/site/jacoco/jacoco.xml')
            }
        }
        if ($flutterIncluido) {
            $carpeta = Join-Path $Raiz 'tecnologia/nivora-frontend'
            $lcov = Join-Path $carpeta 'coverage/lcov.info'
            if (Test-Path -LiteralPath $lcov) { Remove-Item -LiteralPath $lcov -Force }
            Invoke-PasoNivora $contexto 'Flutter dependencias bloqueadas' $carpeta $flutter @('pub', 'get', '--enforce-lockfile')
            Invoke-PasoNivora $contexto 'Flutter analyze' $carpeta $flutter @('analyze', '--no-pub')
            Invoke-PasoNivora $contexto 'Flutter test con cobertura' $carpeta $flutter @('test', '--no-pub', '--coverage')
            $resultado.cobertura_dart = Get-CoberturaNivora $lcov
            if ($Apk) { Invoke-PasoNivora $contexto 'APK debug' $carpeta $flutter @('build', 'apk', '--debug', '--no-pub') }
            if ($Windows) { Invoke-PasoNivora $contexto 'Windows debug' $carpeta $flutter @('build', 'windows', '--debug', '--no-pub') }
        }
        $resultado.estado = 'APROBADO'
        Write-Host 'Verificacion terminada correctamente.'
    } catch {
        $resultado.estado = 'FALLIDO'
        # No volcar excepciones ni variables de entorno al resumen compartible.
        Write-Host ('Verificacion detenida: ' + $_.Exception.Message)
        throw
    } finally {
        $resultado.fin_utc = [DateTime]::UtcNow.ToString('o')
        $resultado.pasos = @($contexto.pasos.ToArray())
        $resultado | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $informe -Encoding UTF8
        Write-Host ('Resumen: ' + $informe)
    }
}

# Dot-source permite probar las funciones sin iniciar la verificacion.
if ($MyInvocation.InvocationName -ne '.') {
    $raizProyecto = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
    try {
        Start-VerificacionNivora $raizProyecto $Componente ([bool]$SoloComprobar) ([bool]$GenerarApk) ([bool]$GenerarWindows)
        exit 0
    } catch { exit 1 }
}
