# Pruebas de copia, respaldo, rechazo previo y restauracion, con repositorios temporales.
$ErrorActionPreference = 'Stop'
$temporal = Join-Path ([IO.Path]::GetTempPath()) ('nivora ajuste ' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temporal | Out-Null
. (Join-Path $PSScriptRoot '../AplicarSoloAndroid.ps1') -Proyecto $temporal -Respaldos $temporal
$script:casos = 0
function Assert-Nivora([bool]$Condicion, [string]$Mensaje) {
    if (-not $Condicion) { throw $Mensaje }
}
function New-CasoAndroid {
    $dir = Join-Path $temporal ([Guid]::NewGuid().ToString('N'))
    $repo = Join-Path $dir 'proyecto'
    $paq = Join-Path $dir 'paquete'
    foreach ($base in @($repo,$paq)) { New-Item -ItemType Directory -Path (Join-Path $base 'tecnologia/nivora-frontend') -Force | Out-Null }
    [IO.File]::WriteAllText((Join-Path $repo 'tecnologia/nivora-frontend/pubspec.yaml'), 'name: nivora')
    [IO.File]::WriteAllText((Join-Path $repo 'README.md'), "anterior`n")
    New-Item -ItemType Directory -Path (Join-Path $repo 'tecnologia/nivora-frontend/windows') | Out-Null
    [IO.File]::WriteAllText((Join-Path $repo 'tecnologia/nivora-frontend/windows/viejo.txt'), 'retirar con respaldo')
    & git -C $repo init -q
    & git -C $repo add .
    & git -C $repo -c user.name=Prueba -c user.email=prueba@example.invalid commit -q -m base
    $revision = & git -C $repo rev-parse HEAD
    [IO.File]::WriteAllText((Join-Path $paq 'README.md'), "Android`n")
    New-Item -ItemType Directory -Path (Join-Path $paq 'docs') | Out-Null
    [IO.File]::WriteAllText((Join-Path $paq 'docs/nuevo.md'), 'nuevo')
    $m = [ordered]@{
        esquema=1; revision_base=$revision
        archivos=@(
            [ordered]@{ruta='README.md';sha256=(Get-FileHash (Join-Path $paq 'README.md')).Hash.ToLowerInvariant();huellas_anteriores=@((Get-HuellaTextoAndroid (Join-Path $repo 'README.md')))},
            [ordered]@{ruta='docs/nuevo.md';sha256=(Get-FileHash (Join-Path $paq 'docs/nuevo.md')).Hash.ToLowerInvariant();huellas_anteriores=@()}
        )
        retirar=@('tecnologia/nivora-frontend/windows')
    }
    return @{repo=$repo;paq=$paq;resp=(Join-Path $dir 'respaldos');m=$m}
}
function Save-ManifiestoAndroid($c) {
    $c.m | ConvertTo-Json -Depth 8 | Set-Content (Join-Path $c.paq 'manifiesto-solo-android.json') -Encoding UTF8
}
function Assert-RechazoAndroid($c,[string]$Nombre) {
    Save-ManifiestoAndroid $c
    $fallo=$false
    try { $null=Invoke-AjusteSoloAndroid $c.repo $c.paq $c.resp } catch { $fallo=$true }
    Assert-Nivora $fallo "No rechazo $Nombre"
    Assert-Nivora ((Get-Content (Join-Path $c.repo 'README.md') -Raw) -ne "Android`n") "Modifico antes del rechazo: $Nombre"
    Assert-Nivora (Test-Path (Join-Path $c.repo 'tecnologia/nivora-frontend/windows/viejo.txt')) "Elimino antes del rechazo: $Nombre"
    $script:casos++
}
try {
    $c=New-CasoAndroid
    Save-ManifiestoAndroid $c
    $backup=Invoke-AjusteSoloAndroid $c.repo $c.paq $c.resp
    Assert-Nivora ((Get-Content (Join-Path $c.repo 'README.md') -Raw) -eq "Android`n") 'No copio el ajuste.'
    Assert-Nivora (Test-Path (Join-Path $c.repo 'docs/nuevo.md')) 'No creo el archivo nuevo.'
    Assert-Nivora (-not (Test-Path (Join-Path $c.repo 'tecnologia/nivora-frontend/windows'))) 'No retiro Windows.'
    Assert-Nivora ((Get-Content (Join-Path $backup 'README.md') -Raw) -eq "anterior`n") 'Respaldo incorrecto.'
    Assert-Nivora (Test-Path (Join-Path $backup 'tecnologia/nivora-frontend/windows/viejo.txt')) 'No respaldo la carpeta retirada.'
    Assert-Nivora (Test-Path (Join-Path $backup 'restauracion.json')) 'No guardo el registro de restauracion.'
    $script:casos++

    $c=New-CasoAndroid;[IO.File]::WriteAllText((Join-Path $c.repo 'README.md'),"anterior`r`n")
    Save-ManifiestoAndroid $c
    $null=Invoke-AjusteSoloAndroid $c.repo $c.paq $c.resp
    $script:casos++

    $c=New-CasoAndroid;$c.m.revision_base='incorrecta';Assert-RechazoAndroid $c 'revision distinta'
    $c=New-CasoAndroid;$c.m.archivos[0].sha256='0'*64;Assert-RechazoAndroid $c 'paquete alterado'
    $c=New-CasoAndroid;[IO.File]::WriteAllText((Join-Path $c.repo 'README.md'),'cambio del usuario');Assert-RechazoAndroid $c 'cambios locales'
    foreach ($ruta in @('docs/../../fuera','docs//vacio','docs/.git/config','/tmp/fuera','tecnologia/../README.md')) {
        $c=New-CasoAndroid;$c.m.retirar=@($ruta);Assert-RechazoAndroid $c $ruta
    }
    $c=New-CasoAndroid;$c.m.retirar=@('README.md');Assert-RechazoAndroid $c 'copia y eliminacion de la misma ruta'
    $c=New-CasoAndroid
    Save-ManifiestoAndroid $c
    $fallo=$false
    try { $null=Invoke-AjusteSoloAndroid $c.repo $c.paq (Join-Path $c.repo 'respaldo') } catch { $fallo=$true }
    Assert-Nivora $fallo 'Acepto respaldo dentro del proyecto.';$script:casos++

    # Inyectar un fallo al crear el segundo archivo; la primera copia ya debe revertirse.
    $c=New-CasoAndroid;Save-ManifiestoAndroid $c
    $script:destinoFallo=Join-Path $c.repo 'docs/nuevo.md';$script:falloInyectado=$false
    function Copy-Item {
        param([string]$LiteralPath,[string]$Destination,[switch]$Recurse,[switch]$Force)
        if ($Destination -eq $script:destinoFallo -and -not $script:falloInyectado) {
            $script:falloInyectado=$true;throw 'Fallo de copia inyectado'
        }
        Microsoft.PowerShell.Management\Copy-Item @PSBoundParameters
    }
    $fallo=$false
    try { $null=Invoke-AjusteSoloAndroid $c.repo $c.paq $c.resp } catch { $fallo=$true }
    Remove-Item Function:\Copy-Item
    Assert-Nivora ($fallo -and $script:falloInyectado) 'No se ejercito el fallo de copia.'
    Assert-Nivora ((Get-Content (Join-Path $c.repo 'README.md') -Raw) -eq "anterior`n") 'No restauro el original.'
    Assert-Nivora (-not (Test-Path (Join-Path $c.repo 'docs/nuevo.md'))) 'Quedo archivo nuevo tras restaurar.'
    Assert-Nivora (Test-Path (Join-Path $c.repo 'tecnologia/nivora-frontend/windows/viejo.txt')) 'No conservo la carpeta Windows tras restaurar.'
    $script:casos++
    Write-Host "RESULTADO: $script:casos casos de aplicacion correctos."
} finally {
    Remove-Item -LiteralPath $temporal -Recurse -Force -ErrorAction SilentlyContinue
}
