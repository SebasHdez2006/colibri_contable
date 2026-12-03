# Crear-Paquete-Portable.ps1 — Construye el paquete portable de Colibrí.
#
# Genera dist\Colibri\ autocontenido (Java recortado + PostgreSQL portable +
# aplicación compilada + lanzador de un clic) listo para comprimir en zip.
#
# Requisitos en la máquina de construcción:
#   - JDK 25+ (JAVA_HOME o java en PATH)
#   - PostgreSQL instalado (por defecto el de mayor versión en
#     C:\Program Files\PostgreSQL; se puede indicar con -PostgresHome)
#   - El proyecto compilado (se hace solo salvo -OmitirCompilar)
#
# Uso:
#   .\scripts\Crear-Paquete-Portable.ps1                 # compila + empaqueta
#   .\scripts\Crear-Paquete-Portable.ps1 -OmitirCompilar # reutiliza el build
#   .\scripts\Crear-Paquete-Portable.ps1 -ConZip         # además genera el .zip

[CmdletBinding()]
param(
    [switch]$OmitirCompilar,
    [switch]$ConZip,
    [string]$PostgresHome = "",
    [string]$JavaHome = ""
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$dest = Join-Path $root "dist\Colibri"
$stagingScripts = Join-Path $root "scripts\portable"

function Log([string]$msg) { Write-Host "[paquete] $msg" }
function Fallar([string]$msg) { Write-Error "[paquete] $msg" }

# ------------------------------------------------------------- Java JDK ----
if (-not $JavaHome) { $JavaHome = $env:JAVA_HOME }
if (-not $JavaHome) {
    $candidato = Get-Command java.exe -ErrorAction SilentlyContinue
    if ($candidato) { $JavaHome = Split-Path (Split-Path $candidato.Source) }
}
if (-not $JavaHome -or -not (Test-Path (Join-Path $JavaHome "bin\jlink.exe"))) {
    Fallar "No se encontró un JDK (se requiere bin\jlink.exe). Defina JAVA_HOME."
}
Log "JDK: $JavaHome"

# ---------------------------------------------------------- PostgreSQL -----
if (-not $PostgresHome) {
    $PostgresHome = Get-ChildItem "C:\Program Files\PostgreSQL" -Directory -ErrorAction SilentlyContinue |
        Sort-Object { [version]($_.Name + ".0") } -Descending |
        Select-Object -First 1 -ExpandProperty FullName
}
if (-not $PostgresHome -or -not (Test-Path (Join-Path $PostgresHome "bin\initdb.exe"))) {
    Fallar "No se encontró una instalación de PostgreSQL. Indique -PostgresHome."
}
Log "PostgreSQL: $PostgresHome"

# ------------------------------------------------------------- Compilar ----
$cpFile = Join-Path $root "colibri-desktop\target\cp-runtime.txt"
if (-not $OmitirCompilar) {
    Log "Compilando Colibrí (puede tardar)..."
    Push-Location $root
    try {
        & (Join-Path $root "mvnw.cmd") -q -pl colibri-desktop -am install "-Dmaven.test.skip=true"
        if ($LASTEXITCODE -ne 0) { Fallar "La compilación falló (código $LASTEXITCODE)." }
        & (Join-Path $root "mvnw.cmd") -q -pl colibri-desktop dependency:build-classpath `
            "-Dmdep.outputFile=target\cp-runtime.txt"
        if ($LASTEXITCODE -ne 0) { Fallar "No se pudo generar el classpath." }
    } finally { Pop-Location }
}
if (-not (Test-Path $cpFile)) { Fallar "Falta $cpFile; compile el proyecto primero." }

# ------------------------------------------------------------- Staging -----
Log "Preparando $dest ..."
if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
New-Item -ItemType Directory -Force -Path "$dest\app\lib", "$dest\app\lib-jfx" | Out-Null

# Jars de la aplicación: javafx-* va a lib-jfx (module-path), el resto a lib (classpath).
$cp = (Get-Content $cpFile -Raw).Trim() -split ';' | Where-Object { $_ }
foreach ($jar in $cp) {
    $nombre = Split-Path $jar -Leaf
    if ($nombre -match '^javafx-') {
        Copy-Item $jar (Join-Path $dest "app\lib-jfx\$nombre")
    } else {
        Copy-Item $jar (Join-Path $dest "app\lib\$nombre")
    }
}
$desktopJar = Get-ChildItem (Join-Path $root "colibri-desktop\target\colibri-desktop-*.jar") |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $desktopJar) { Fallar "No existe el JAR de colibri-desktop; compile primero." }
Copy-Item $desktopJar.FullName (Join-Path $dest "app\lib\$($desktopJar.Name)")
Log ("Jars: {0} en lib, {1} en lib-jfx" -f
    (Get-ChildItem "$dest\app\lib\*.jar").Count,
    (Get-ChildItem "$dest\app\lib-jfx\*.jar").Count)

# Runtime Java recortado con jlink.
$runtime = Join-Path $dest "runtime"
Log "Creando runtime Java recortado con jlink..."
& (Join-Path $JavaHome "bin\jlink.exe") `
    --add-modules java.se,jdk.crypto.ec,jdk.localedata,jdk.zipfs,jdk.unsupported `
    --output $runtime --no-man-pages --no-header-files --strip-debug --compress=zip-6
if ($LASTEXITCODE -ne 0) { Fallar "jlink falló (código $LASTEXITCODE)." }
if (-not (Test-Path (Join-Path $runtime "bin\javaw.exe"))) {
    Fallar "El runtime generado no contiene bin\javaw.exe."
}

# PostgreSQL portable: solo bin/lib/share (sin datos ni herramientas de escritorio).
$pg = Join-Path $dest "pgsql"
foreach ($sub in @("bin", "lib", "share")) {
    Copy-Item (Join-Path $PostgresHome $sub) (Join-Path $pg $sub) -Recurse -Force
}
Remove-Item (Join-Path $pg "bin\wxmsw*.dll") -Force -ErrorAction SilentlyContinue

# Lanzadores y leeme.
Copy-Item (Join-Path $stagingScripts "*") $dest -Force

$tam = [math]::Round(((Get-ChildItem $dest -Recurse -File | Measure-Object Length -Sum).Sum / 1MB))
Log "Paquete listo en $dest ($tam MB)"

# ------------------------------------------------------------- Zip --------
if ($ConZip) {
    $zip = Join-Path $root "dist\Colibri-Portable.zip"
    Log "Comprimiendo en $zip (puede tardar varios minutos)..."
    if (Test-Path $zip) { Remove-Item $zip -Force }
    Compress-Archive -Path "$dest\*" -DestinationPath $zip -CompressionLevel Optimal
    $tamZip = [math]::Round((Get-Item $zip).Length / 1MB)
    Log "Zip generado: $zip ($tamZip MB)"
}
