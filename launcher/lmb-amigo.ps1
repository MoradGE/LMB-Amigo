# LMB-Amigo: larp-more-better (GPL-3.0) para GTA VI de Xbox Series, en un clic.
# Primera vez: descarga larp-more-better 0.8.1 de su GitHub oficial (comprobando la huella SHA-256 del zip y de cada
# archivo), pide la carpeta del juego y deja un acceso directo en el Escritorio. Se instala en la carpeta LMB-0.8.1:
# una instalacion anterior (LMB 0.6.3) no se toca y sirve de vuelta atras.
# El menu tiene cuatro modos (los presets del creador, copiados en modos.json), el Ray Reconstruction (Beer RR si/no y
# su calidad), conducir con teclado y el boton para traer la partida de LMB 0.6.3.
# En todos los modos: LARP_VRAM_PRESSURE = 0 (LMB no baja la calidad de las texturas) y RR con preset F.
# Los ajustes estan en LMB-0.8.1\lmb.toml, el mismo archivo que usan F10 y el launcher del creador. Los de un modo se
# escriben solo al elegir un modo distinto del ultimo; lo que cambies en F10 se conserva.
param(
    [ValidateSet('', 'high_end_pc', 'ps5_pro', 'series_x', 'series_s')][string]$Mode = '',        # abrir directo, sin menu
    [ValidateSet('', 'si', 'no')][string]$Beer = '',                                              # Beer RR
    [ValidateSet('', 'native', 'quality', 'balanced', 'perf', 'ultra-perf')][string]$Rr = '',     # calidad del RR
    [string]$ImportFrom = '',  # traer la partida de esa instalacion, sin preguntar
    [switch]$NoPlay,           # preparar sin abrir el juego
    [switch]$NoShortcut,       # sin acceso directo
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
# MFG Unlocker 1.7.3 (github.com/dashdogy/MFG-Unlocker): solo para RTX 20/30, que no tienen el FG de DLSS de serie.
$MfgUrl = 'https://github.com/dashdogy/MFG-Unlocker/releases/download/v1.7.3/MFGUnlocker-v1.7.3.zip'
$MfgZipSha256 = '004a22747fd00aa0ea906b5d9a6f2f7ef35578631b7f3849da73cba811cd1222'
$MfgDllSha256 = 'ae31d1d40ad47c017e7a61c94b40ee828475ebc544bf4a84711c70b7fa46db7c'
$TitleId = '7952987A'

$root = Split-Path $PSScriptRoot -Parent
$app = Join-Path $root "LMB-$Version"
$state = Join-Path $app 'amigo'
$toml = Join-Path $app 'lmb.toml'
$ownSave = Join-Path $app "data\$TitleId"
$Presets = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'modos.json')) | ConvertFrom-Json

$Modes = [ordered]@{
    'high_end_pc' = @{ Title = 'MAXIMA CALIDAD  (High End PC)'
        Info = 'Lo mas alto de LMB, por encima de PS5 Pro: texturas, sombras, reflejos y agua en ultra. Resolucion del monitor, FG 2x.' }
    'ps5_pro'     = @{ Title = 'PS5 Pro'
        Info = 'Un escalon menos: casi todo en alto y mas fps. Resolucion del monitor, FG 2x.' }
    'series_x'    = @{ Title = 'Series X'
        Info = 'Los graficos de Xbox Series X. Resolucion del monitor, FG 2x.' }
    'series_s'    = @{ Title = 'Series S  (graficas de 8 GB)'
        Info = 'La mas ligera, para 8 GB de VRAM. Mejor con Beer RR quitado y RR en rendimiento. FG 2x.' }
}
$RrChoices = [ordered]@{
    'native' = 'Nativa / DLAA (lo mas nitido, lo mas pesado)'
    'quality' = 'Calidad'
    'balanced' = 'Equilibrado'
    'perf' = 'Rendimiento'
    'ultra-perf' = 'Ultra rendimiento'
}

function Write-Step([string]$text) { Write-Host ''; Write-Host "==> $text" -ForegroundColor Cyan }
function Write-Note([string]$text) { Write-Host "    $text" -ForegroundColor DarkGray }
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

# --- lmb.toml: leer y cambiar claves sueltas sin tocar el resto del archivo ---
function Get-TomlLines {
    $l = [Collections.Generic.List[string]]::new()
    if (Test-Path -LiteralPath $toml) { foreach ($x in [IO.File]::ReadAllLines($toml)) { $l.Add($x) } }
    , $l
}
function Find-TomlSection($lines, [string]$section) {
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match "^\s*\[\s*$([regex]::Escape($section))\s*\]\s*(#.*)?$") {
            $e = $i + 1
            while ($e -lt $lines.Count -and $lines[$e] -notmatch '^\s*\[[^\[\],="'']+\]\s*(#.*)?$') { $e++ }
            return @($i, $e)
        }
    }
    return $null
}
function Get-Toml($lines, [string]$section, [string]$key) {
    $s = Find-TomlSection $lines $section
    if (-not $s) { return $null }
    for ($i = $s[0] + 1; $i -lt $s[1]; $i++) {
        if ($lines[$i] -match "^\s*$([regex]::Escape($key))\s*=\s*(.*?)\s*$") {
            $v = $Matches[1]
            if ($v -match "^'([^']*)'") { return $Matches[1] }
            if ($v -match '^"((?:[^"\\]|\\.)*)"') { return [regex]::Replace($Matches[1], '\\(.)', '$1') }
            return ($v -replace '\s*#.*$', '')
        }
    }
    return $null
}
function ConvertTo-Toml($value) {
    if ($value -is [bool]) { return "$value".ToLowerInvariant() }
    if ($value -is [int] -or $value -is [long]) { return "$value" }
    '"' + ([string]$value).Replace('\', '\\').Replace('"', '\"') + '"'
}
function Set-Toml($lines, [string]$section, [string]$key, $value) {
    $text = "$key = $(ConvertTo-Toml $value)"
    $s = Find-TomlSection $lines $section
    if (-not $s) {
        if ($lines.Count -and $lines[$lines.Count - 1].Trim()) { $lines.Add('') }
        $lines.Add("[$section]"); $lines.Add($text); return
    }
    for ($i = $s[0] + 1; $i -lt $s[1]; $i++) {
        if ($lines[$i] -match "^\s*$([regex]::Escape($key))\s*=") { $lines[$i] = $text; return }
    }
    $at = $s[1]
    while ($at -gt $s[0] + 1 -and -not $lines[$at - 1].Trim()) { $at-- }
    $lines.Insert($at, $text)
}
function Remove-TomlSection($lines, [string]$section, [string[]]$keep) {
    $s = Find-TomlSection $lines $section
    if (-not $s) { return }
    $pattern = if ($keep) { '^\s*(' + (($keep | ForEach-Object { [regex]::Escape($_) }) -join '|') + ')\s*=' } else { $null }
    for ($i = $s[1] - 1; $i -gt $s[0]; $i--) {
        if (-not ($pattern -and $lines[$i] -match $pattern)) { $lines.RemoveAt($i) }
    }
    if (-not $keep) { $lines.RemoveAt($s[0]) }
}
function Save-Toml($lines) {
    if (Test-Path -LiteralPath $toml) { Copy-Item -LiteralPath $toml "$toml.antes" -Force }
    [IO.File]::WriteAllLines("$toml.nuevo", $lines)
    Move-Item -LiteralPath "$toml.nuevo" $toml -Force
}

# Los ajustes de un modo: el preset del creador (modos.json) tal cual, y encima lo nuestro.
function Set-Mode($lines, [string]$name) {
    $p = $Presets.$name
    Remove-TomlSection $lines 'graphics' ([string[]]$Presets._personales)
    Remove-TomlSection $lines 'raw_block' @()
    Remove-TomlSection $lines 'graphics.game' @()
    Set-Toml $lines 'meta' 'console' $p.console
    Set-Toml $lines 'meta' 'profile' $name
    foreach ($x in $p.graphics.PSObject.Properties) { Set-Toml $lines 'graphics' $x.Name $x.Value }
    foreach ($x in $p.raw_block.PSObject.Properties) { Set-Toml $lines 'raw_block' $x.Name $x.Value }
    # Texturas completas: LMB no las rebaja al llenarse la VRAM. En 8 GB, ademas, el almacen de texturas de la 0.6.3
    # (4000 MB; la 0.8 lo recorta a 3200). En las demas graficas, 0 = el tamano que elige LMB.
    Set-Toml $lines 'overrides' 'LARP_VRAM_PRESSURE' '0'
    Set-Toml $lines 'overrides' 'LARP_DLSS_RR_PRESET' 'f'
    if ($vram -and $vram -lt 9000) { Set-Toml $lines 'graphics' 'stream_budget' 4000 }
}
# Lo mismo que hace el interruptor "Beer RR" del launcher del creador.
function Set-Rr($lines, [bool]$beerOn, [string]$quality) {
    Set-Toml $lines 'graphics' 'upscaler' 'dlss'
    Set-Toml $lines 'graphics' 'ray_reconstruction' $true
    Set-Toml $lines 'graphics' 'rr_mode' $quality
    Set-Toml $lines 'graphics' 'rr_raw' $beerOn
    if ($beerOn) {
        Set-Toml $lines 'graphics' 'rr_rt_blend' 'off'
        $rt = Get-Toml $lines 'graphics' 'rt_ultra'
        if (-not $rt -or $rt -eq 'off') { Set-Toml $lines 'graphics' 'rt_ultra' 'crisp' }
    }
}

try { $host.UI.RawUI.WindowTitle = "LMB-Amigo - larp-more-better $Version - GTA VI" } catch { }
Write-Host "LMB-Amigo: larp-more-better $Version para GTA VI" -ForegroundColor Green
New-Item -ItemType Directory -Force $app, $state | Out-Null
Get-ChildItem -LiteralPath $PSScriptRoot -File | Unblock-File -ErrorAction SilentlyContinue

# 1. Grafica y memoria de video.
$gpu = Get-CimInstance Win32_VideoController | Where-Object Name -match 'NVIDIA' | Select-Object -First 1
$vram = $null
$smi = Get-Command nvidia-smi.exe -ErrorAction SilentlyContinue
if ($smi) {
    $out = & $smi.Source --query-gpu=memory.total --format=csv,noheader,nounits 2>$null | Select-Object -First 1
    if ("$out".Trim() -match '^\d+$') { $vram = [int]"$out".Trim() }
}
if ($gpu) { Write-Note "Grafica: $($gpu.Name)$(if ($vram) { ", $vram MB de VRAM" })" }
else { Write-Host '    No veo una grafica NVIDIA: este paquete esta pensado para una NVIDIA RTX (DLSS y RR).' -ForegroundColor Yellow }
$lowVram = [bool]($vram -and $vram -lt 12000)

# 2. larp-more-better: el zip oficial, una vez. Si ya esta descargado y su huella es la buena, se usa ese.
if ((Read-State 'version') -ne $Version -or -not (Test-Path -LiteralPath (Join-Path $app 'larp-launcher.exe'))) {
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

# 2b. RTX 20/30: el FG de DLSS necesita el MFG Unlocker (las RTX 40/50 lo traen de serie).
$mfgDll = Join-Path $app 'bin\mfg\MFGUnlocker.dll'
if ($gpu -and $gpu.Name -match 'RTX\s*(20|30)\d\d|TITAN RTX' -and -not ((Test-Path -LiteralPath $mfgDll) -and (Get-Sha $mfgDll) -eq $MfgDllSha256)) {
    $mz = Join-Path $env:USERPROFILE 'Downloads\MFGUnlocker-v1.7.3.zip'
    $mine = $false
    if (-not ((Test-Path -LiteralPath $mz) -and (Get-Sha $mz) -eq $MfgZipSha256)) {
        Write-Step 'RTX 20/30: descargando el MFG Unlocker 1.7.3 para el FG de DLSS (github.com/dashdogy/MFG-Unlocker)'
        $mz = Join-Path $env:TEMP 'MFGUnlocker-v1.7.3.zip'; $mine = $true
        & curl.exe -L --fail --retry 3 --progress-bar -o $mz $MfgUrl
        if ($LASTEXITCODE -ne 0) { throw "No se pudo descargar el MFG Unlocker ($MfgUrl)." }
        if ((Get-Sha $mz) -ne $MfgZipSha256) { Remove-Item -LiteralPath $mz; throw 'La descarga del MFG Unlocker no coincide con la oficial.' }
    }
    $mt = Join-Path $root 'MFG-descomprimiendo'
    if (Test-Path -LiteralPath $mt) { Remove-Item -LiteralPath $mt -Recurse -Force }
    Expand-Archive -LiteralPath $mz -DestinationPath $mt
    $found = Get-ChildItem -LiteralPath $mt -Recurse -File -Filter 'MFGUnlocker.dll' | Select-Object -First 1
    if (-not $found -or (Get-Sha $found.FullName) -ne $MfgDllSha256) { throw 'El MFGUnlocker.dll del zip no es el esperado.' }
    New-Item -ItemType Directory -Force (Split-Path $mfgDll) | Out-Null
    Copy-Item -LiteralPath $found.FullName $mfgDll -Force
    Remove-Item -LiteralPath $mt -Recurse -Force
    if ($mine) { Remove-Item -LiteralPath $mz }
    Write-Note 'MFG Unlocker listo (huella correcta).'
}

. (Join-Path $PSScriptRoot 'partidas.ps1')

# 3. Carpeta del juego: la de lmb.toml; si no, la de la instalacion anterior; si no, se pregunta.
$lines = Get-TomlLines
$game = Get-Toml $lines 'meta' 'game_dir'
if ($GameDir) { $game = $GameDir }
if (-not (Test-GameFolder $game) -and -not $GameDir -and -not $ChangeGame) {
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

# 4. Acceso directo en el Escritorio (el de la version anterior se deja como esta).
$lnk = Join-Path $desktop "LMB $Version GTA VI.lnk"
if (-not $NoShortcut -and -not (Test-Path -LiteralPath $lnk)) {
    $s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
    $s.TargetPath = Join-Path $root 'Jugar LMB.cmd'
    $s.WorkingDirectory = $root
    $s.IconLocation = "$(Join-Path $app 'larp-launcher.exe'),0"
    $s.Save()
    Write-Note "Acceso directo `"LMB $Version GTA VI`" creado en el Escritorio."
}

if ($ImportFrom) {
    $src = Find-SaveFolder $ImportFrom
    if (-not $src) { throw "En '$ImportFrom' no encuentro una partida (carpeta $TitleId con saves)." }
    [void](Import-Save $src)
}

# 5. Lo que se muestra en el menu sale de lmb.toml, asi que tambien refleja lo cambiado con F10.
$rrNow = Get-Toml $lines 'graphics' 'rr_mode'
if (-not $rrNow -or -not $RrChoices.Contains($rrNow)) { $rrNow = if ($vram -and $vram -lt 9000) { 'perf' } else { 'balanced' } }
$beerRaw = Get-Toml $lines 'graphics' 'rr_raw'
$beerNow = if ($null -ne $beerRaw) { $beerRaw -eq 'true' } else { -not ($vram -and $vram -lt 9000) }
$keysRaw = Get-Toml $lines 'controls' 'keyboard_driving'
$keysNow = if ($null -ne $keysRaw) { $keysRaw -eq 'true' } else { $true }
if ($Rr) { $rrNow = $Rr }
if ($Beer) { $beerNow = $Beer -eq 'si' }

. (Join-Path $PSScriptRoot 'menu.ps1')

$chosen = if ($Mode) { $Mode } elseif ($NoPlay) { '' } else { Show-Menu }
if (-not $chosen -and -not $NoPlay) { return }
if ($(if ($NoPlay) { Test-GameRunning $app } else { Test-GameRunning })) { throw 'GTA VI ya esta abierto. Cierralo antes de seguir.' }

# 6. Ajustes en lmb.toml. Los del modo, solo si es otro que el de la ultima vez.
$lines = Get-TomlLines
if (-not (Test-Path -LiteralPath $toml)) {
    Set-Toml $lines 'meta' 'schema_version' 1
    Set-Toml $lines 'meta' 'setup_done' $true
    Set-Toml $lines 'display' 'resolution' 'match_monitor'
    Set-Toml $lines 'updates' 'check_on_startup' $false
    # Ultimate Edition y Vice City Pack, como en la version anterior de este paquete.
    Set-Toml $lines 'addons' 'ultimate_edition' $true
    Set-Toml $lines 'addons' 'vice_city_pack' $true
}
Set-Toml $lines 'meta' 'game_dir' $game
Set-Toml $lines 'controls' 'keyboard_driving' $keysNow
if ($chosen -and $chosen -ne 'original') {
    if ((Read-State 'ultimo-modo') -ne $chosen -or -not (Find-TomlSection $lines 'graphics')) { Set-Mode $lines $chosen }
    Set-Rr $lines $beerNow $rrNow
}
Save-Toml $lines
if ($chosen -and $chosen -ne 'original') { Write-State 'ultimo-modo' $chosen }

if ($NoPlay) { Write-Step 'Todo listo.'; return }
$exe = Join-Path $app 'larp-launcher.exe'
if ($chosen -eq 'original') { Start-Process -FilePath $exe -WorkingDirectory $app; return }

# 7. Jugar con el launcher de LMB (--play): su cache de shaders y su aviso del perfil de NVIDIA, como quiere el creador.
Get-ChildItem env:LARP_* -ErrorAction SilentlyContinue | ForEach-Object { Remove-Item "env:$($_.Name)" }
Write-Step "Abriendo GTA VI: $($Modes[$chosen].Title), RR $($RrChoices[$rrNow])$(if ($beerNow) { ' + Beer RR' })."
Write-Host '    No cierres esta ventana mientras juegas (F10: ajustes; F9: rendimiento).'
$p = Start-Process -FilePath $exe -ArgumentList '--play' -WorkingDirectory $app -PassThru -Wait
if ($p.ExitCode -ne 0) { throw "El juego se cerro con codigo $($p.ExitCode). Registros en $(Join-Path $app 'logs')." }
