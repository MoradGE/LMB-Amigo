# LMB-Amigo 4060 Ti: larp-more-better 0.8.1 (GPL-3.0) para GTA VI de Xbox Series, con unos ajustes ya hechos.
# Primera vez: descarga LMB de su GitHub oficial (comprobando huellas), encuentra la carpeta del juego, ofrece traer la
# partida de LMB 0.6.3, pone los ajustes de ajustes.toml y el perfil de NVIDIA, y abre el juego.
# Las siguientes veces solo abre el juego. Lo que se cambie con F10 se conserva.
param(
    [string]$ImportFrom = '',  # traer la partida de esa instalacion, sin preguntar
    [switch]$Import,           # abrir la ventana de traer partida
    [switch]$Restore,          # volver a poner los ajustes de ajustes.toml
    [switch]$NoPlay,           # preparar sin abrir el juego
    [switch]$NoShortcut,       # sin acceso directo
    [switch]$NoProfile,        # sin tocar el perfil de NVIDIA
    [switch]$ChangeGame,       # volver a elegir la carpeta del juego
    [string]$GameDir = ''      # carpeta del juego sin preguntar
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Version = '0.8.1'
$ZipName = "LarpMoreBetter-$Version.zip"
$ZipUrl = "https://github.com/larp-more-better/larp-more-better/releases/download/v$Version/$ZipName"
$ZipSha256 = '4366518eda1362ad040477a591da75699098dbb70355e000490974cc29d7c724'
$TitleId = '7952987A'
$HeapMb = 2048   # memoria de shaders del driver que exige LMB (el driver trae 512)

$root = Split-Path $PSScriptRoot -Parent
$app = Join-Path $root "LMB-$Version"
$state = Join-Path $app 'amigo'
$toml = Join-Path $app 'lmb.toml'
$ownSave = Join-Path $app "data\$TitleId"

function Write-Step([string]$text) { Write-Host ''; Write-Host "==> $text" -ForegroundColor Cyan }
function Write-Note([string]$text) { Write-Host "    $text" -ForegroundColor DarkGray }
function Write-Warn([string]$text) { Write-Host "    AVISO: $text" -ForegroundColor Yellow }
function Get-Sha([string]$file) { (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant() }
function Read-State([string]$name) {
    $f = Join-Path $state $name
    if (Test-Path -LiteralPath $f) { [IO.File]::ReadAllText($f).Trim() } else { $null }
}
function Write-State([string]$name, [string]$value) { [IO.File]::WriteAllText((Join-Path $state $name), $value) }
function Test-GameFolder([string]$dir) {
    [bool]($dir -and ((Test-Path -LiteralPath (Join-Path $dir 'game_scarlett_master.exe')) -or
        (Test-Path -LiteralPath (Join-Path $dir 'MicrosoftGame.config'))))
}
# Con -In, solo cuenta un juego abierto desde esa carpeta (si no se puede leer su ruta, cuenta igual).
function Test-GameRunning([string]$In = '') {
    foreach ($q in Get-Process -Name 'larp', 'larp-znver5' -ErrorAction SilentlyContinue) {
        if (-not $In -or -not $q.Path -or $q.Path.StartsWith($In.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}

# --- lmb.toml: una clave suelta, sin tocar el resto del archivo ---
function Get-GameDirSetting {
    if (-not (Test-Path -LiteralPath $toml)) { return $null }
    foreach ($l in [IO.File]::ReadAllLines($toml)) {
        if ($l -match "^\s*game_dir\s*=\s*'([^']*)'") { return $Matches[1] }
        if ($l -match '^\s*game_dir\s*=\s*"((?:[^"\\]|\\.)*)"') { return [regex]::Replace($Matches[1], '\\(.)', '$1') }
    }
    return $null
}
function Save-Toml([string[]]$lines) {
    if (Test-Path -LiteralPath $toml) { Copy-Item -LiteralPath $toml "$toml.antes" -Force }
    [IO.File]::WriteAllLines("$toml.nuevo", $lines)
    Move-Item -LiteralPath "$toml.nuevo" $toml -Force
}
function Set-GameDirSetting([string]$dir) {
    $text = 'game_dir = "' + $dir.Replace('\', '\\').Replace('"', '\"') + '"'
    $out = [Collections.Generic.List[string]]::new(); $done = $false
    foreach ($l in [IO.File]::ReadAllLines($toml)) { if ($l -notmatch '^\s*game_dir\s*=') { $out.Add($l) } }
    for ($i = 0; $i -lt $out.Count; $i++) { if ($out[$i] -match '^\s*\[meta\]') { $out.Insert($i + 1, $text); $done = $true; break } }
    if (-not $done) { $out.Insert(0, '[meta]'); $out.Insert(1, $text) }
    Save-Toml $out.ToArray()
}
# Los ajustes del paquete. Lo unico que depende de la grafica es el almacen de texturas: 4000 MB en las de 8 GB;
# con mas memoria, 0 = el tamano que elige LMB, que ahi es mayor.
function Reset-Settings {
    $lines = [IO.File]::ReadAllLines((Join-Path $PSScriptRoot 'ajustes.toml'))
    if ($vram -and $vram -ge 10000) { $lines = $lines -replace '^stream_budget = .*$', 'stream_budget = 0' }
    Save-Toml $lines
}

# --- perfil de NVIDIA: lo lee y lo escribe el propio LMB (larp.exe nv-profile) ---
function ConvertFrom-HeapText([string]$text) {
    # Lo menos que tenga cualquiera de los ejecutables; 512 es lo del driver sin perfil; nada si no se pudo leer.
    $min = $null
    foreach ($l in $text -split "`r?`n") {
        if ($l -match '^\s*larp\S*\.exe:.*shader heap\s+(?:(\d+) MiB|not set)') {
            $v = if ($Matches[1]) { [int]$Matches[1] } else { 512 }
            if ($null -eq $min -or $v -lt $min) { $min = $v }
        }
    }
    return $min
}
function Get-HeapMb {
    $exe = Join-Path $app 'bin\larp.exe'
    $a = @('nv-profile')
    if (Test-Path -LiteralPath (Join-Path $app 'bin\larp-znver5.exe')) { $a += '--exe', 'larp-znver5.exe' }
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { $text = (& $exe @a 2>$null | Out-String) } finally { $ErrorActionPreference = $old }
    ConvertFrom-HeapText $text
}
function Set-NvidiaProfile {
    $now = Get-HeapMb
    if ($null -eq $now) { Write-Warn 'no he podido leer el perfil de NVIDIA. LMB lo comprobara al abrir el juego.'; return }
    if ($now -ge $HeapMb) { Write-Note "Perfil de NVIDIA correcto (memoria de shaders: $now MB)."; return }
    Write-Step "Perfil de NVIDIA: subiendo la memoria de shaders de $now a $HeapMb MB"
    Write-Host '    Windows va a pedir permiso de administrador. Pulsa Si: sin esto el juego puede cerrarse.'
    $list = "nv-profile --mb $HeapMb --heap-only --exe larp-znver5.exe"
    try {
        [void](Start-Process -FilePath (Join-Path $app 'bin\larp.exe') -ArgumentList $list -WorkingDirectory (Join-Path $app 'bin') -Verb RunAs -Wait -PassThru -WindowStyle Hidden)
    } catch { Write-Warn 'no se dio el permiso de administrador.' }
    $now = Get-HeapMb
    if ($now -ge $HeapMb) { Write-Note "Perfil de NVIDIA aplicado y comprobado ($now MB)." }
    else { Write-Warn "el perfil sigue en $now MB. LMB volvera a ofrecerlo al abrir el juego: acepta entonces." }
}

try { $host.UI.RawUI.WindowTitle = "LMB-Amigo - larp-more-better $Version - GTA VI" } catch { }
Write-Host "LMB-Amigo 4060 Ti: larp-more-better $Version para GTA VI" -ForegroundColor Green
if (Test-GameRunning $(if ($NoPlay) { $app } else { '' })) { throw 'GTA VI ya esta abierto. Cierralo antes de seguir.' }
New-Item -ItemType Directory -Force $app, $state | Out-Null
Get-ChildItem -LiteralPath $PSScriptRoot -File | Unblock-File -ErrorAction SilentlyContinue

# 1. El equipo.
$gpu = Get-CimInstance Win32_VideoController | Where-Object Name -match 'NVIDIA' | Select-Object -First 1
$vram = $null
$smi = Get-Command nvidia-smi.exe -ErrorAction SilentlyContinue
if ($smi) {
    $out = & $smi.Source --query-gpu=memory.total --format=csv,noheader,nounits 2>$null | Select-Object -First 1
    if ("$out".Trim() -match '^\d+$') { $vram = [int]"$out".Trim() }
}
if ($gpu) { Write-Note "Grafica: $($gpu.Name)$(if ($vram) { ", $vram MB de VRAM" })" }
else { Write-Warn 'no veo una grafica NVIDIA. Este paquete esta pensado para una RTX 4060 Ti.' }
if ($gpu -and $gpu.Name -match 'RTX\s*(20|30)\d\d') { Write-Warn 'en RTX 20/30 el FG de DLSS necesita ademas el MFG Unlocker, que este paquete no instala.' }
$hags = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -ErrorAction SilentlyContinue).HwSchMode
if ($hags -eq 1) { Write-Warn 'tienes apagada la "Programacion de GPU acelerada por hardware", y el FG de DLSS la necesita. Activala en Configuracion > Sistema > Pantalla > Graficos y reinicia el PC.' }

# 2. larp-more-better: el zip oficial, una vez. Si ya esta descargado y su huella es la buena, se usa ese.
if ((Read-State 'version') -ne $Version -or -not (Test-Path -LiteralPath (Join-Path $app 'larp-launcher.exe'))) {
    $free = (New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($root))).AvailableFreeSpace / 1GB
    if ($free -lt 15) { Write-Warn ('quedan {0:n0} GB libres en este disco y conviene tener 15.' -f $free) }
    $zip = $null
    foreach ($c in (Join-Path $env:USERPROFILE "Downloads\$ZipName"), (Join-Path $env:TEMP $ZipName)) {
        if ((Test-Path -LiteralPath $c) -and (Get-Sha $c) -eq $ZipSha256) { $zip = $c; Write-Note "Uso el zip que ya tenias: $c"; break }
    }
    $downloaded = $false
    if (-not $zip) {
        Write-Step "Descargando larp-more-better $Version (github.com/larp-more-better, unos 220 MB)"
        $zip = Join-Path $env:TEMP $ZipName
        & curl.exe -L --fail --retry 3 --progress-bar -o $zip $ZipUrl
        if ($LASTEXITCODE -ne 0) { throw "No se pudo descargar larp-more-better ($ZipUrl)." }
        $sha = Get-Sha $zip
        if ($sha -ne $ZipSha256) { Remove-Item -LiteralPath $zip; throw "La descarga no coincide con la oficial (SHA-256 $sha)." }
        Write-Note 'Huella SHA-256 del zip correcta.'
        $downloaded = $true
    }
    Write-Step 'Descomprimiendo'
    $tmp = Join-Path $root 'LMB-descomprimiendo'
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($zip, $tmp)
    $inner = Get-ChildItem -LiteralPath $tmp -Directory | Select-Object -First 1
    if (-not $inner -or -not (Test-Path -LiteralPath (Join-Path $inner.FullName 'larp-launcher.exe'))) { throw 'El zip no tiene la forma esperada.' }
    $n = 0
    foreach ($l in [IO.File]::ReadAllLines((Join-Path $inner.FullName 'bin\SHA256SUMS.txt'))) {
        if ($l -notmatch '^([0-9a-fA-F]{64})\s+\*?(.+)$') { continue }
        $rel = $Matches[2].Trim(); $want = $Matches[1].ToLowerInvariant()
        $p = Join-Path $inner.FullName $rel
        if (-not (Test-Path -LiteralPath $p) -or (Get-Sha $p) -ne $want) { throw "El archivo $rel de LMB no coincide con su SHA256SUMS.txt." }
        $n++
    }
    if (-not $n) { throw 'No se pudieron comprobar los archivos de LMB.' }
    Write-Note "$n archivos comprobados contra SHA256SUMS.txt."
    # Partidas (data\) y ajustes (lmb.toml) no vienen en el zip, asi que no se pisan.
    & robocopy.exe $inner.FullName $app /E /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "No se pudo copiar LMB (robocopy $LASTEXITCODE)." }
    Remove-Item -LiteralPath $tmp -Recurse -Force
    if ($downloaded) { Remove-Item -LiteralPath $zip }
    Write-State 'version' $Version
}

. (Join-Path $PSScriptRoot 'partidas.ps1')

# 3. Carpeta del juego: la de lmb.toml; si no, la de la instalacion anterior; si no, se pregunta.
$game = if ($GameDir) { $GameDir } else { Get-GameDirSetting }
if (-not $GameDir -and -not $ChangeGame -and -not (Test-GameFolder $game)) {
    foreach ($o in Get-OldInstalls) {
        $f = Join-Path $o 'game-dir.txt'
        if (Test-Path -LiteralPath $f) {
            $g = [IO.File]::ReadAllText($f).Trim()
            if (Test-GameFolder $g) { $game = $g; Write-Note "Carpeta del juego tomada de $f"; break }
        }
    }
}
function Select-GameFolder {
    Add-Type -AssemblyName System.Windows.Forms
    while ($true) {
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        $dlg.Description = 'Carpeta de GTA VI (Xbox Series), la que contiene game_scarlett_master.exe'
        $dlg.ShowNewFolderButton = $false
        if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
        if (Test-GameFolder $dlg.SelectedPath) { return $dlg.SelectedPath }
        [void][System.Windows.Forms.MessageBox]::Show("En '$($dlg.SelectedPath)' no esta game_scarlett_master.exe. Elige la carpeta del juego.", 'LMB-Amigo')
    }
}
if ($ChangeGame -or -not (Test-GameFolder $game)) {
    if ($GameDir) { throw "En '$GameDir' no esta el juego." }
    Write-Step 'Elige la carpeta del juego (la que tiene game_scarlett_master.exe)'
    $game = Select-GameFolder
    if (-not $game) { throw 'No se eligio la carpeta del juego.' }
}
$game = [IO.Path]::GetFullPath($game)
Write-Note "Juego: $game"

# 4. Ajustes: la primera vez, o si se piden otra vez.
if ($Restore -or (Read-State 'ajustes') -ne 'puestos' -or -not (Test-Path -LiteralPath $toml)) {
    Reset-Settings
    Write-State 'ajustes' 'puestos'
    Write-Note 'Ajustes puestos.'
}
if ((Get-GameDirSetting) -ne $game) { Set-GameDirSetting $game }

# 5. Partida: la primera vez se ofrece traerla; despues, solo si se pide.
if ($ImportFrom) {
    $src = Find-SaveFolder $ImportFrom
    if (-not $src) { throw "En '$ImportFrom' no encuentro una partida (carpeta $TitleId con saves)." }
    [void](Import-Save $src)
    Write-State 'partida' 'traida'
} elseif ($Import -or (-not $NoPlay -and -not (Read-State 'partida') -and -not (Get-SaveInfo $ownSave))) {
    Write-Step 'Tu partida de LMB 0.6.3'
    if (Show-Import) { Write-State 'partida' 'traida' }
    elseif (-not $Import) { Write-State 'partida' 'sin traer'; Write-Note 'Sin traer. Puedes hacerlo cuando quieras con "Traer partida.cmd".' }
}

# 6. Perfil de NVIDIA.
if (-not $NoProfile -and $gpu) { Set-NvidiaProfile }

# 7. Acceso directo en el Escritorio.
$lnk = Join-Path $desktop "GTA VI (LMB $Version).lnk"
if (-not $NoShortcut -and -not (Test-Path -LiteralPath $lnk)) {
    $s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
    $s.TargetPath = Join-Path $root 'Jugar GTA VI.cmd'
    $s.WorkingDirectory = $root
    $s.IconLocation = "$(Join-Path $app 'larp-launcher.exe'),0"
    $s.Save()
    Write-Note "Acceso directo `"GTA VI (LMB $Version)`" creado en el Escritorio."
}

if ($NoPlay) { Write-Step 'Todo listo.'; return }

# 8. Jugar con el launcher de LMB (--play).
Get-ChildItem env:LARP_* -ErrorAction SilentlyContinue | ForEach-Object { Remove-Item "env:$($_.Name)" }
Write-Step 'Abriendo GTA VI.'
if (-not (Read-State 'jugado')) { Write-Host '    La primera vez prepara los shaders y tarda media hora o mas. Dejalo terminar: solo pasa una vez.' -ForegroundColor Yellow }
Write-Host '    No cierres esta ventana mientras juegas (F10: ajustes; F9: rendimiento).'
$p = Start-Process -FilePath (Join-Path $app 'larp-launcher.exe') -ArgumentList '--play' -WorkingDirectory $app -PassThru -Wait
if ($p.ExitCode -ne 0) { throw "El juego se cerro con codigo $($p.ExitCode). Registros en $(Join-Path $app 'logs')." }
Write-State 'jugado' 'si'
