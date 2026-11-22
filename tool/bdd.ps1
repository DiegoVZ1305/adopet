<#
.SYNOPSIS
    Ejecuta los escenarios BDD y los imprime al estilo de Cucumber.

.DESCRIPTION
    Hace lo mismo que la etapa "Pruebas BDD (Cucumber)" del Jenkinsfile, pero
    para la terminal: regenera las pruebas desde los *.feature, las ejecuta y
    muestra cada escenario con sus pasos en verde, rojo o gris.

    La salida de flutter test se guarda en un log en vez de imprimirse. No es
    por esconderla: imprime la ruta absoluta del archivo en cada linea,
    entremezcla las suites (corren en paralelo) y, cuando algo falla, vuelca
    una traza de 20 lineas justo antes del reporte. Lo que se lee aqui es el
    formateador pretty, que dice lo mismo y senala el paso exacto. El log se
    imprime solo si la ejecucion no llego a producir resultados.

    Sale con codigo 1 si algun escenario falla.

.EXAMPLE
    .\tool\bdd.ps1

.EXAMPLE
    # Sin regenerar, cuando no se han tocado los .feature (va mas rapido)
    .\tool\bdd.ps1 -SinGenerar
#>
[CmdletBinding()]
param(
    [switch] $SinGenerar
)

# A proposito NO se usa $ErrorActionPreference = 'Stop'. Este script casi solo
# invoca ejecutables externos y, en PowerShell 5.1, redirigir el stderr de uno
# de ellos genera un NativeCommandError que con 'Stop' aborta el script aunque
# el programa haya terminado bien. Los fallos se detectan con $LASTEXITCODE,
# que es la senal fiable aqui.
$ErrorActionPreference = 'Continue'

# El script vive en tool/, pero los comandos corren desde la raiz: flutter y
# build_runner necesitan el pubspec.yaml al lado.
$raiz = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
Push-Location $raiz
try {
    # Rutas relativas a proposito: Push-Location ya dejo la raiz como
    # directorio actual, y son las que acaban dentro del reporte como el
    # `uri` de cada feature. Con rutas absolutas el reporte saldria lleno de
    # "C:/Users/..." en vez de "test/bdd/donaciones.feature".
    $reportes = 'build/reports'
    $json     = "$reportes/bdd-report.json"
    $cucumber = "$reportes/cucumber.json"
    $log      = "$reportes/bdd-salida.log"

    if (-not (Test-Path $reportes)) {
        New-Item -ItemType Directory -Force $reportes | Out-Null
    }
    # Si una ejecucion anterior dejo resultados, borrarlos evita leer los de
    # antes cuando esta no llega a producir ninguno.
    Remove-Item $json, $cucumber -Force -ErrorAction SilentlyContinue

    if (-not $SinGenerar) {
        Write-Host '==> Generando las pruebas desde test/bdd/*.feature' -ForegroundColor Cyan
        dart run build_runner build
        if ($LASTEXITCODE -ne 0) {
            Write-Host 'Fallo build_runner: revisa el Gherkin de los .feature.' -ForegroundColor Red
            exit 1
        }
    }

    Write-Host '==> Ejecutando los escenarios' -ForegroundColor Cyan
    flutter test --tags bdd --reporter failures-only `
        --file-reporter "json:$json" | Out-File -FilePath $log -Encoding utf8
    $pruebas = $LASTEXITCODE

    if (-not (Test-Path $json)) {
        Write-Host 'La ejecucion no produjo resultados. Salida de flutter test:' -ForegroundColor Red
        Get-Content $log -Tail 40
        exit 1
    }

    # El reporte se arma pase lo que pase: cuando hay escenarios en rojo es
    # justo cuando hace falta leerlo.
    #
    # 2>$null descarta el "Running build hooks..." que `dart run` escribe por
    # stderr en cada invocacion y que, si no, ensucia la cabecera del reporte.
    dart run tool/cucumber_report.dart $json 'test/bdd' $cucumber 2>$null | Out-Null
    if (-not (Test-Path $cucumber)) {
        Write-Host 'Fallo la conversion a Cucumber JSON.' -ForegroundColor Red
        exit 1
    }

    Write-Host ''
    dart run tool/cucumber_pretty.dart $cucumber 2>$null

    Write-Host ''
    Write-Host "Salida completa de flutter test: $log" -ForegroundColor DarkGray

    exit $pruebas
}
finally {
    Pop-Location
}
