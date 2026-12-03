# Iniciar-Colibri.ps1 — Arranque de Colibrí portable (todo incluido en la carpeta).
#
# Lo invoca ABRIR-COLIBRI.bat. No requiere instalar Java ni PostgreSQL:
#   - runtime\   contiene un Java recortado (bin\javaw.exe)
#   - pgsql\      contiene PostgreSQL portable (bin, lib, share)
# La primera ejecución crea la base de datos local en
#   %LOCALAPPDATA%\Colibri\pgsql\data  (initdb + migraciones Flyway)
# Las siguientes reutilizan esa base. Nada se instala en el sistema.
#
# Variables opcionales:
#   COLIBRI_PG_PORT  puerto alterno (por defecto 5434)

[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot   # el script vive en la raíz del paquete
$puertoPg = if ($env:COLIBRI_PG_PORT) { [int]$env:COLIBRI_PG_PORT } else { 5434 }

$baseLocal = Join-Path $env:LOCALAPPDATA "Colibri"
$pgData    = Join-Path $baseLocal "pgsql\data"
$pgLog     = Join-Path $baseLocal "pgsql\postgres.log"
$logDir    = Join-Path $baseLocal "logs"
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
New-Item -ItemType Directory -Force -Path (Split-Path $pgData) | Out-Null
$logFile = Join-Path $logDir ("colibri-" + (Get-Date -Format "yyyyMMdd") + ".log")

function Log([string]$msg, [string]$nivel = "INFO") {
    $linea = "{0} [{1}] {2}" -f (Get-Date -Format "HH:mm:ss"), $nivel, $msg
    Add-Content -Path $logFile -Value $linea -Encoding UTF8
    Write-Host $linea
}

function Fallar([string]$msg) {
    Log $msg "ERROR"
    try {
        Add-Type -AssemblyName PresentationFramework -ErrorAction Stop
        [System.Windows.MessageBox]::Show($msg, "Colibrí — no se pudo iniciar",
            "OK", "Error") | Out-Null
    } catch { Write-Host $msg }
    exit 1
}

Log "=== Colibrí portable ==="
Log "Carpeta del paquete: $root"

# ------------------------------------------------------------- Java -------
$javaw = Join-Path $root "runtime\bin\javaw.exe"
$java  = Join-Path $root "runtime\bin\java.exe"
if (-not (Test-Path $javaw)) {
    $enPath = Get-Command javaw.exe -ErrorAction SilentlyContinue
    if ($enPath) { $javaw = $enPath.Source }
}
if (-not (Test-Path $javaw)) {
    Fallar "Falta el motor Java del paquete (carpeta 'runtime'). Vuelva a descomprimir el zip completo."
}
Log "Java: $javaw"

# ------------------------------------------------------- PostgreSQL -------
$pgBin = Join-Path $root "pgsql\bin"
if (-not (Test-Path (Join-Path $pgBin "pg_ctl.exe"))) {
    Fallar "Falta el motor de base de datos del paquete (carpeta 'pgsql'). Vuelva a descomprimir el zip completo."
}

function Test-PuertoPostgres([int]$puerto) {
    try {
        $tcp = New-Object System.Net.Sockets.TcpClient
        $con = $tcp.BeginConnect("127.0.0.1", $puerto, $null, $null)
        $ok = $con.AsyncWaitHandle.WaitOne(1500) -and $tcp.Connected
        $tcp.Close()
        return [bool]$ok
    } catch { return $false }
}

function Invoke-PsqlProbe([string]$consulta) {
    $out = & (Join-Path $pgBin "psql.exe") -h 127.0.0.1 -p $puertoPg -U colibri `
        -d postgres -tAc $consulta 2>$null
    return @{ Codigo = $LASTEXITCODE; Texto = "$out" }
}

$servidorArriba = Test-PuertoPostgres $puertoPg
if (-not $servidorArriba) {
    if (-not (Test-Path (Join-Path $pgData "PG_VERSION"))) {
        Log "Primera ejecución: preparando la base de datos local (puede tardar medio minuto)..."
        & (Join-Path $pgBin "initdb.exe") -D $pgData -U colibri -A trust -E UTF8 `
            --no-sync --no-instructions | Out-Null
        if ($LASTEXITCODE -ne 0) {
            Fallar "No se pudo preparar la base de datos local. Detalle en $logFile"
        }
        Log "Base de datos local preparada."
    }
    Log "Iniciando el motor de base de datos interno (puerto $puertoPg)..."
    # pg_ctl se invoca vía cmd /c con salida a archivo: si se usa una canalización
    # de PowerShell, postgres.exe hereda el pipe y el script queda esperando un
    # EOF que nunca llega (el servidor sigue corriendo).
    $pgCtl = Join-Path $pgBin "pg_ctl.exe"
    $pgCtlLog = Join-Path (Split-Path $pgData) "pg_ctl.log"
    & cmd /c "`"$pgCtl`" -D `"$pgData`" -l `"$pgLog`" -o `"-p $puertoPg`" -w -t 60 start >> `"$pgCtlLog`" 2>&1"
    if ($LASTEXITCODE -ne 0) {
        Fallar ("No se pudo iniciar la base de datos interna.`nLogs: $pgLog y $pgCtlLog`n`n" +
            "Si el puerto $puertoPg está ocupado por otro programa, ciérrelo y reintente.")
    }
    Log "Motor de base de datos activo."
} else {
    Log "Motor de base de datos ya está en ejecución (puerto $puertoPg)."
}

# La base 'colibri' debe existir; se crea solo si falta (en nuestra instalación
# el usuario 'colibri' siempre existe porque initdb lo definió como superusuario
# y la autenticación es 'trust' en 127.0.0.1).
$existeDb = Invoke-PsqlProbe "SELECT 1 FROM pg_database WHERE datname='colibri'"
if ($existeDb.Codigo -eq 0 -and $existeDb.Texto.Trim() -ne "1") {
    Log "Creando la base de datos 'colibri'..."
    & (Join-Path $pgBin "createdb.exe") -h 127.0.0.1 -p $puertoPg -U colibri colibri | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Fallar "No se pudo crear la base de datos 'colibri'."
    }
}
$sondeo = Invoke-PsqlProbe "SELECT 1"
if ($sondeo.Codigo -ne 0) {
    Fallar ("El puerto $puertoPg responde, pero no es la base de datos de Colibrí.`n`n" +
        "Probablemente otro PostgreSQL usa ese puerto. Cierre ese programa y reintente.")
}
Log "Base de datos 'colibri' disponible."

# ------------------------------------------------- Configuración app ------
$env:COLIBRI_DB_URL           = "jdbc:postgresql://127.0.0.1:$puertoPg/colibri"
$env:COLIBRI_DB_USER          = "colibri"
$env:COLIBRI_DB_PASSWORD      = "colibri"
$env:COLIBRI_DB_MIGRATE_USER  = "colibri"
$env:COLIBRI_DB_MIGRATE_PASSWORD = "colibri"
$env:COLIBRI_SEED_DEMO        = "true"

# ------------------------------------------------- Migraciones (consola) --
$cpLib = Join-Path $root "app\lib\*"
Log "Preparando el esquema de la base de datos (la primera vez tarda más)..."
& $java -cp $cpLib sv.edu.ues.colibri.persistence.config.FlywayMigrator
if ($LASTEXITCODE -ne 0) {
    Fallar "Falló la preparación de la base de datos. Detalle en $logFile"
}
Log "Esquema listo."

# ------------------------------------------------------------- Lanzar ----
$jfx = (Get-ChildItem (Join-Path $root "app\lib-jfx\*.jar") |
        ForEach-Object { $_.FullName }) -join ';'
if (-not $jfx) {
    Fallar "Faltan las librerías de interfaz (carpeta 'app\lib-jfx'). Vuelva a descomprimir el zip completo."
}
$argumentos = "--module-path `"$jfx`" " +
    "--add-modules javafx.base,javafx.graphics,javafx.controls,javafx.fxml " +
    "-cp `"$cpLib`" sv.edu.ues.colibri.desktop.ColibriApp"

Log "Abriendo Colibrí..."
$proc = Start-Process -FilePath $javaw -ArgumentList $argumentos `
    -WorkingDirectory $root -PassThru
$proc.WaitForExit()
Log "Colibrí cerrado."

# Detiene el motor de base de datos embebido: si quedara corriendo, postgres.exe
# seguiría usando archivos dentro de la carpeta del programa y Windows impediría
# borrarla (la "desinstalación" del paquete portable es eliminar carpetas).
# Se invoca por cmd /c con salida a archivo por la misma razón que el arranque:
# una canalización de PowerShell dejaría un pipe abierto heredado por postgres.
if (Test-Path (Join-Path $pgData "PG_VERSION")) {
    Log "Deteniendo el motor de base de datos interno..."
    $pgCtlExe = Join-Path $pgBin "pg_ctl.exe"
    $stopLog = Join-Path (Split-Path $pgData) "pg_ctl_stop.log"
    & cmd /c "`"$pgCtlExe`" -D `"$pgData`" -m fast -w -t 30 stop >> `"$stopLog`" 2>&1"
    if ($LASTEXITCODE -eq 0) {
        Log "Motor de base de datos detenido."
    } else {
        Log "Aviso: no se pudo detener el motor de base de datos (código $LASTEXITCODE). Detalle en $stopLog" "WARN"
    }
}
