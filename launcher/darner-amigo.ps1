# Darner-Amigo: Darner (GPL-3.0) para GTA VI de Xbox Series, con unos ajustes ya hechos para una RTX 4080 a 1440p.
# Primera vez: descarga Darner de su pagina oficial (comprobando su huella) y los archivos de DLSS de NVIDIA, encuentra la
# carpeta del juego, ofrece traer la partida, pone los ajustes y el perfil de NVIDIA, y abre el juego.
# Las siguientes veces solo abre el juego. Lo que se cambie con F1 se conserva.
param(
    [string]$ImportFrom = '',  # traer la partida de esa instalacion, sin preguntar
    [switch]$Import,           # abrir la ventana de traer partida
    [switch]$Restore,          # volver a poner los ajustes del paquete
    [switch]$NoPlay,           # preparar sin abrir el juego
    [switch]$NoShortcut,       # sin acceso directo
    [switch]$NoProfile,        # sin tocar el perfil de NVIDIA
    [switch]$ChangeGame,       # volver a elegir la carpeta del juego
    [string]$GameDir = ''      # carpeta del juego sin preguntar
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Version = 'v2026.12.30.01'
$ExeUrl = "https://git.gtahub.st/TrustNo1/Darner/releases/download/$Version/darner.exe"
$ExeSha256 = '10e2be88d255610645ba0de22007c2ef467d7689828574c399b92e1bae2d0713'
$TitleId = '7952987A'
$HeapMb = 2048   # memoria de shaders del driver que pide Darner (el driver trae 512)

$root = Split-Path $PSScriptRoot -Parent
$app = Join-Path $root 'Darner'
$exe = Join-Path $app 'darner.exe'
$darnerHome = Join-Path $app 'home'
$state = Join-Path $app 'amigo'
$ownSave = Join-Path $darnerHome "data\$TitleId"
$desktop = [Environment]::GetFolderPath('Desktop')

function Write-Step([string]$text) { Write-Host ''; Write-Host "==> $text" -ForegroundColor Cyan }
function Write-Note([string]$text) { Write-Host "    $text" -ForegroundColor DarkGray }
function Write-Warn([string]$text) { Write-Host "    AVISO: $text" -ForegroundColor Yellow }
function Get-Sha([string]$file) { (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant() }
function Read-State([string]$name) {
    $f = Join-Path $state $name
    if (Test-Path -LiteralPath $f) { [IO.File]::ReadAllText($f).Trim() } else { $null }
}
function Write-State([string]$name, [string]$value) { [IO.File]::WriteAllText((Join-Path $state $name), $value) }
function Test-GameFolder([string]$dir) { [bool]($dir -and (Test-Path -LiteralPath (Join-Path $dir 'game_scarlett_master.exe'))) }
function Test-GameRunning { [bool](Get-Process -Name 'darner', 'darner-native', 'larp', 'larp-znver5' -ErrorAction SilentlyContinue) }

# Los ajustes del paquete. Los que hubiera se guardan al lado, con ".antes".
function Reset-Settings {
    New-Item -ItemType Directory -Force $ownSave | Out-Null
    foreach ($n in 'settings.ini', 'menu_style.ini') {
        $to = Join-Path $ownSave $n
        if (Test-Path -LiteralPath $to) { Copy-Item -LiteralPath $to "$to.antes" -Force }
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $n) $to -Force
    }
}

# --- perfil de NVIDIA: lo lee y lo escribe el propio Darner (darner.exe nv-profile) ---
function Get-HeapMb {
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { $text = (& $exe nv-profile --lang en 2>$null | Out-String) } finally { $ErrorActionPreference = $old }
    $all = @([regex]::Matches($text, 'shader heap (\d+) MiB') | ForEach-Object { [int]$_.Groups[1].Value })
    if ($all.Count) { ($all | Measure-Object -Minimum).Minimum } elseif ($text.Trim()) { 512 } else { $null }
}
function Set-NvidiaProfile {
    $now = Get-HeapMb
    if ($null -eq $now) { Write-Warn 'no he podido leer el perfil de NVIDIA. Darner lo comprobara al abrir el juego.'; return }
    if ($now -ge $HeapMb) { Write-Note "Perfil de NVIDIA correcto (memoria de shaders: $now MB)."; return }
    Write-Step "Perfil de NVIDIA: subiendo la memoria de shaders a $HeapMb MB"
    Write-Host '    Windows va a pedir permiso de administrador. Pulsa Si: sin esto el juego puede cerrarse.'
    try { [void](Start-Process -FilePath $exe -ArgumentList "nv-profile --mb $HeapMb" -WorkingDirectory $app -Verb RunAs -Wait -PassThru -WindowStyle Hidden) }
    catch { Write-Warn 'no se dio el permiso de administrador.' }
    $now = Get-HeapMb
    if ($now -ge $HeapMb) { Write-Note "Perfil de NVIDIA aplicado y comprobado ($now MB)." }
    else { Write-Warn 'el perfil no ha cambiado. Darner volvera a ofrecerlo al abrir el juego: acepta entonces.' }
}

try { $host.UI.RawUI.WindowTitle = "Darner-Amigo - Darner $Version - GTA VI" } catch { }
Write-Host "Darner-Amigo RTX 4080: Darner $Version para GTA VI" -ForegroundColor Green
if (Test-GameRunning) { throw 'GTA VI ya esta abierto. Cierralo antes de seguir.' }
New-Item -ItemType Directory -Force $app, $darnerHome, $state | Out-Null
Get-ChildItem -LiteralPath $PSScriptRoot -File | Unblock-File -ErrorAction SilentlyContinue

# Todo dentro de esta carpeta: partida, ajustes, shaders y registros. Nada en la del juego ni en AppData.
Get-ChildItem env:DARNER_* -ErrorAction SilentlyContinue | ForEach-Object { Remove-Item "env:$($_.Name)" }
$env:DARNER_HOME = $darnerHome
$env:DARNER_UPDATE_CHECK = '0'

# 1. El equipo.
$gpu = Get-CimInstance Win32_VideoController | Where-Object Name -match 'NVIDIA' | Select-Object -First 1
$vram = $null; $driver = $null
$smi = Get-Command nvidia-smi.exe -ErrorAction SilentlyContinue
if ($smi) {
    $out = "$(& $smi.Source --query-gpu=memory.total,driver_version --format=csv,noheader,nounits 2>$null | Select-Object -First 1)" -split ','
    if ($out.Count -ge 2 -and $out[0].Trim() -match '^\d+$') { $vram = [int]$out[0].Trim(); $driver = $out[1].Trim() }
}
if ($gpu) { Write-Note "Grafica: $($gpu.Name)$(if ($vram) { ", $vram MB de VRAM, driver $driver" })" }
else { Write-Warn 'no veo una grafica NVIDIA. Este paquete esta pensado para una RTX 4080.' }
if ($vram -and $vram -lt 15000) { Write-Warn 'estos ajustes estan pensados para 16 GB de VRAM. Con menos puede ir a tirones o cerrarse.' }
if ($driver -match '^(\d+)' -and [int]$Matches[1] -lt 580) { Write-Warn 'tu driver de NVIDIA es anterior al 580: actualizalo, o Ray Reconstruction usara un modelo mas viejo (E en vez de F).' }
$hags = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -ErrorAction SilentlyContinue).HwSchMode
if ($hags -eq 1) { Write-Warn 'tienes apagada la "Programacion de GPU acelerada por hardware", y el FG de DLSS la necesita. Activala en Configuracion > Sistema > Pantalla > Graficos y reinicia el PC.' }

# 2. Darner: un solo ejecutable, de su pagina oficial. Solo vale el que tiene la huella publicada por su creador.
if (-not (Test-Path -LiteralPath $exe) -or (Get-Sha $exe) -ne $ExeSha256) {
    $free = (New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($root))).AvailableFreeSpace / 1GB
    if ($free -lt 15) { Write-Warn ('quedan {0:n0} GB libres en este disco y conviene tener 15.' -f $free) }
    $have = $null
    foreach ($c in (Join-Path $root 'darner.exe'), (Join-Path $env:USERPROFILE 'Downloads\darner.exe')) {
        if ((Test-Path -LiteralPath $c) -and (Get-Sha $c) -eq $ExeSha256) { $have = $c; break }
    }
    if ($have) {
        Write-Note "Uso el que ya tenias: $have"
        Copy-Item -LiteralPath $have $exe -Force
    } else {
        Write-Step "Descargando Darner $Version (git.gtahub.st, unos 40 MB)"
        # Si se corta, la siguiente vez sigue por donde iba.
        $new = "$exe.descargando"
        & curl.exe -L --fail --retry 5 --retry-delay 2 -C - --progress-bar -o $new $ExeUrl
        if ($LASTEXITCODE -ne 0 -and -not ((Test-Path -LiteralPath $new) -and (Get-Sha $new) -eq $ExeSha256)) {
            throw "La descarga de Darner se ha cortado. Vuelve a abrir esto y seguira por donde iba. Tambien puedes bajarlo con el navegador y dejarlo junto a este archivo: $ExeUrl"
        }
        $sha = Get-Sha $new
        if ($sha -ne $ExeSha256) { Remove-Item -LiteralPath $new; throw "La descarga no coincide con la oficial (SHA-256 $sha). La he borrado." }
        Move-Item -LiteralPath $new $exe -Force
    }
    Unblock-File -LiteralPath $exe -ErrorAction SilentlyContinue
    Write-Note 'Huella SHA-256 de Darner correcta.'
}

# 3. DLSS, Ray Reconstruction y Frame Generation: los baja el propio Darner del GitHub de NVIDIA, comprobando su firma.
function Test-Dlss {
    foreach ($n in 'nvngx_dlss.dll', 'nvngx_dlssd.dll', 'nvngx_dlssg.dll', 'sl.interposer.dll') {
        if (-not (Get-ChildItem -LiteralPath (Join-Path $darnerHome 'nvidia-sdk') -Recurse -File -Filter $n -ErrorAction SilentlyContinue)) { return $false }
    }
    return $true
}
if (-not (Test-Dlss)) {
    Write-Step 'Descargando los archivos de DLSS de NVIDIA (unos 120 MB)'
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try {
        foreach ($try in 1..3) {
            & $exe get-dlss
            if (Test-Dlss) { break }
            if ($try -lt 3) { Write-Warn 'la descarga ha fallado (suele ser la conexion). Lo intento otra vez.' }
        }
    } finally { $ErrorActionPreference = $old }
    if (-not (Test-Dlss)) { throw 'Faltan archivos de DLSS. Comprueba tu conexion y vuelve a abrir esto: lo demas ya esta hecho.' }
    Write-Note 'DLSS, Ray Reconstruction y Frame Generation listos.'
}

. (Join-Path $PSScriptRoot 'partidas.ps1')

# 4. Carpeta del juego: la ya elegida; si no, la que use otra version; si no, se pregunta.
function Select-GameFolder {
    Add-Type -AssemblyName System.Windows.Forms
    while ($true) {
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        $dlg.Description = 'Carpeta de GTA VI (Xbox Series), la que contiene game_scarlett_master.exe'
        $dlg.ShowNewFolderButton = $false
        if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
        if (Test-GameFolder $dlg.SelectedPath) { return $dlg.SelectedPath }
        [void][System.Windows.Forms.MessageBox]::Show("En '$($dlg.SelectedPath)' no esta game_scarlett_master.exe. Elige la carpeta del juego.", 'Darner-Amigo')
    }
}
$game = if ($GameDir) { $GameDir } else { Read-State 'juego' }
if (-not $GameDir -and -not $ChangeGame -and -not (Test-GameFolder $game)) { $game = Find-OldGameDir }
if ($ChangeGame -or -not (Test-GameFolder $game)) {
    if ($GameDir) { throw "En '$GameDir' no esta el juego." }
    Write-Step 'Elige la carpeta del juego (la que tiene game_scarlett_master.exe)'
    $game = Select-GameFolder
    if (-not $game) { throw 'No se eligio la carpeta del juego.' }
}
$game = [IO.Path]::GetFullPath($game)
Write-State 'juego' $game
$env:DARNER_GAME_DIR = $game
Write-Note "Juego: $game"

# 5. Ajustes: la primera vez, o si se piden otra vez.
if ($Restore -or (Read-State 'ajustes') -ne 'puestos' -or -not (Test-Path -LiteralPath (Join-Path $ownSave 'settings.ini'))) {
    Reset-Settings
    Write-State 'ajustes' 'puestos'
    Write-Note 'Ajustes puestos.'
}

# 6. Partida: la primera vez se ofrece traerla; despues, solo si se pide.
if ($ImportFrom) {
    $src = Find-SaveFolder $ImportFrom
    if (-not $src) { throw "En '$ImportFrom' no encuentro una partida (carpeta $TitleId con saves)." }
    [void](Import-Save $src)
    Write-State 'partida' 'traida'
} elseif ($Import -or (-not $NoPlay -and -not (Read-State 'partida') -and -not (Get-SaveInfo $ownSave))) {
    Write-Step 'Tu partida'
    if (Show-Import) { Write-State 'partida' 'traida' }
    elseif (-not $Import) { Write-State 'partida' 'sin traer'; Write-Note 'Sin traer. Puedes hacerlo cuando quieras con "Traer partida.cmd".' }
}

# 7. Perfil de NVIDIA.
if (-not $NoProfile -and $gpu) { Set-NvidiaProfile }

# 8. Acceso directo en el Escritorio.
$lnk = Join-Path $desktop 'GTA VI (Darner).lnk'
if (-not $NoShortcut -and -not (Test-Path -LiteralPath $lnk)) {
    $s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
    $s.TargetPath = Join-Path $root 'Jugar GTA VI.cmd'
    $s.WorkingDirectory = $root
    $s.IconLocation = "$exe,0"
    $s.Save()
    Write-Note 'Acceso directo "GTA VI (Darner)" creado en el Escritorio.'
}

if ($NoPlay) { Write-Step 'Todo listo.'; return }

# 9. Jugar.
Write-Step 'Abriendo GTA VI.'
if (-not (Read-State 'jugado')) { Write-Host '    La primera vez prepara los shaders y puede tardar media hora. No pulses "Play now": dejalo terminar. Solo pasa una vez.' -ForegroundColor Yellow }
Write-Host '    No cierres esta ventana mientras juegas (F1: ajustes; F3: fps).'
Push-Location $app
$old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
try { & $exe; $code = $LASTEXITCODE } finally { $ErrorActionPreference = $old; Pop-Location }
if ($code -ne 0) { throw "El juego se cerro con codigo $code. Registros en $(Join-Path $darnerHome 'logs')." }
Write-State 'jugado' 'si'
