# LMB-Amigo: larp-more-better (GPL-3.0) para GTA VI de Xbox Series, en un clic.
# Primera vez: descarga larp-more-better de su GitHub oficial (comprobando la huella SHA-256 del zip y de cada
# archivo), pide la carpeta del juego y deja un acceso directo en el Escritorio. Luego muestra el menu:
#   PS5 Pro  - ajustes de LMB         el preset "PS5 Pro" del creador, tal cual
#   PS5 Pro  - con nuestro RR         el mismo preset + Ray Reconstruction con preset F en calidad
#   Series X - ajustes de LMB         el preset "XSX" del creador, tal cual
#   Series X - con nuestro RR         el mismo preset + Ray Reconstruction con preset F en calidad
# El juego se abre con bin\launch.ps1 de LMB (el mismo que usan sus series-x.cmd y ps5-pro.cmd): su cache de shaders,
# su perfil de NVIDIA y sus ajustes, como los quiere el creador. "Nuestro RR" solo anade tres lineas a env.ini, el
# archivo que LMB deja para estos cambios; en los modos "ajustes de LMB" esas lineas se quitan.
param(
    [ValidateSet('', 'ps5pro', 'ps5pro-rr', 'seriesx', 'seriesx-rr')][string]$Mode = '',  # abrir directo, sin menu
    [switch]$NoPlay,       # instalar y preparar sin abrir el juego
    [switch]$ChangeGame,   # volver a elegir la carpeta del juego
    [string]$GameDir = ''  # carpeta del juego sin preguntar
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Version = 'v0.6.3'
$ZipName = "larp-more-better-$Version-universal.zip"
$ZipUrl = "https://github.com/larp-more-better/larp-more-better/releases/download/$Version/$ZipName"
$ZipSha256 = 'eee480e0a40017ea2a8523c6638ce36a11c5576791c55975e8ad9da1ddc24048'
# Ultimate Edition y Vice City Pack (los mismos add-ons que VODKA-Amigo).
$Owned = '9PN4LLBR8RCH,9PLVSSH8849X'

$root = Split-Path $PSScriptRoot -Parent
$app = Join-Path $root 'LMB'
$state = Join-Path $app 'amigo'

$Modes = [ordered]@{
    'ps5pro'     = @{ Profile = 'PS5 Pro'; RR = $false; Title = 'PS5 Pro  -  ajustes de LMB'
        Info = 'El preset PS5 Pro del creador tal cual: Series X, resolucion del monitor, todo alto, RR en equilibrado, FG DLSS 2x.' }
    'ps5pro-rr'  = @{ Profile = 'PS5 Pro'; RR = $true; Title = 'PS5 Pro  -  con nuestro RR'
        Info = 'El mismo preset PS5 Pro, con Ray Reconstruction preset F (DLSS 4.5) en calidad: la imagen mas limpia.' }
    'seriesx'    = @{ Profile = 'XSX'; RR = $false; Title = 'Series X  -  ajustes de LMB'
        Info = 'El preset Series X del creador tal cual: 1440p, DLSS calidad (preset K), sin RR, FG DLSS 2x.' }
    'seriesx-rr' = @{ Profile = 'XSX'; RR = $true; Title = 'Series X  -  con nuestro RR'
        Info = 'El mismo preset Series X, con Ray Reconstruction preset F (DLSS 4.5) en calidad.' }
}
$EnvBegin = '# --- LMB-Amigo: nuestro RR (lo pone y lo quita Jugar LMB.cmd) ---'
$EnvEnd = '# --- fin LMB-Amigo ---'
$EnvRr = @('LARP_UPSCALER = dlss-rr', 'LARP_DLSS_RR_PRESET = f', 'LARP_DLSS_RR_SCALE = quality')

function Write-Step([string]$text) { Write-Host ''; Write-Host "==> $text" -ForegroundColor Cyan }
function Write-Note([string]$text) { Write-Host "    $text" -ForegroundColor DarkGray }
function Read-State([string]$name) {
    $f = Join-Path $state $name
    if (Test-Path -LiteralPath $f) { (Get-Content -LiteralPath $f -Raw).Trim() } else { $null }
}
function Write-State([string]$name, [string]$value) { [IO.File]::WriteAllText((Join-Path $state $name), $value) }
function Test-GameFolder([string]$dir) {
    $dir -and ((Test-Path -LiteralPath (Join-Path $dir 'game_scarlett_master.exe')) -or
        (Test-Path -LiteralPath (Join-Path $dir 'MicrosoftGame.config')))
}
function Set-OptionLine([string]$file, [string]$key, [string]$value) {
    $lines = [Collections.Generic.List[string]]::new()
    $done = $false
    foreach ($l in [IO.File]::ReadAllLines($file)) {
        if (-not $done -and $l -match "^\s*$([regex]::Escape($key))\s*=") { $lines.Add("$key = $value"); $done = $true }
        else { $lines.Add($l) }
    }
    if (-not $done) { $lines.Add("$key = $value") }
    [IO.File]::WriteAllLines($file, $lines)
}

$host.UI.RawUI.WindowTitle = "LMB-Amigo - larp-more-better $Version - GTA VI"
Write-Host "LMB-Amigo: larp-more-better $Version para GTA VI (PS5 Pro / Series X)" -ForegroundColor Green
New-Item -ItemType Directory -Force $app | Out-Null
Get-ChildItem -LiteralPath $root -Recurse -File -Include *.ps1, *.cmd -ErrorAction SilentlyContinue |
    Unblock-File -ErrorAction SilentlyContinue

# 1. Grafica y memoria de video (PS5 Pro y Series X piden 12 GB o mas).
$gpu = Get-CimInstance Win32_VideoController | Where-Object Name -match 'NVIDIA' | Select-Object -First 1
$vram = $null
$smi = Get-Command nvidia-smi.exe -ErrorAction SilentlyContinue
if ($smi) {
    $out = & $smi.Source --query-gpu=memory.total --format=csv,noheader,nounits 2>$null | Select-Object -First 1
    if ("$out".Trim() -match '^\d+$') { $vram = [int]"$out".Trim() }
}
if ($gpu) { Write-Note "Grafica: $($gpu.Name)$(if ($vram) { ", $vram MB de VRAM" })" }
else { Write-Host '    No veo una grafica NVIDIA: este paquete esta pensado para una NVIDIA RTX (DLSS y RR).' -ForegroundColor Yellow }
if ($vram -and $vram -lt 12000) {
    Write-Host '    Aviso: PS5 Pro y Series X piden 12 GB de VRAM o mas; con esta grafica pueden ir a tirones.' -ForegroundColor Yellow
}

# 2. larp-more-better: el zip oficial, una vez por version. Si ya esta descargado (Descargas o TEMP) y su
#    huella es la buena, se usa ese. Las partidas, la carpeta del juego y los ajustes no se tocan al actualizar.
New-Item -ItemType Directory -Force $state | Out-Null
if ((Read-State 'version') -ne $Version -or -not (Test-Path -LiteralPath (Join-Path $app 'bin\launch.ps1'))) {
    $zip = $null
    foreach ($c in (Join-Path $env:USERPROFILE "Downloads\$ZipName"), (Join-Path $env:TEMP $ZipName)) {
        if ((Test-Path -LiteralPath $c) -and (Get-FileHash -LiteralPath $c -Algorithm SHA256).Hash.ToLowerInvariant() -eq $ZipSha256) {
            $zip = $c; Write-Note "Uso el zip que ya tenias: $c"; break
        }
    }
    $downloaded = $false
    if (-not $zip) {
        Write-Step "Descargando larp-more-better $Version (github.com/larp-more-better, unos 190 MB)"
        $zip = Join-Path $env:TEMP $ZipName
        & curl.exe -L --fail --retry 3 -o $zip $ZipUrl
        if ($LASTEXITCODE -ne 0) { throw "No se pudo descargar larp-more-better ($ZipUrl)." }
        $sha = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($sha -ne $ZipSha256) { Remove-Item -LiteralPath $zip; throw "La descarga no coincide con la oficial (SHA-256 $sha)." }
        Write-Note 'Huella SHA-256 del zip correcta.'
        $downloaded = $true
    }
    Write-Step 'Descomprimiendo'
    $tmp = Join-Path $root 'LMB-descomprimiendo'
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
    Expand-Archive -LiteralPath $zip -DestinationPath $tmp
    $inner = Get-ChildItem -LiteralPath $tmp -Directory | Select-Object -First 1
    if (-not $inner -or -not (Test-Path -LiteralPath (Join-Path $inner.FullName 'bin\launch.ps1'))) { throw 'El zip no tiene la forma esperada.' }
    # Lo del jugador no se pisa: sus ajustes, controles, env.ini, carpeta del juego y partidas (data\).
    & robocopy.exe $inner.FullName $app /E /XF options.ini bindings.ini env.ini game-dir.txt /XD data /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "No se pudo copiar LMB (robocopy $LASTEXITCODE)." }
    foreach ($f in 'options.ini', 'bindings.ini') {
        if (-not (Test-Path -LiteralPath (Join-Path $app $f))) { Copy-Item -LiteralPath (Join-Path $inner.FullName $f) (Join-Path $app $f) }
    }
    # Como pide el creador al actualizar: sin un bin\shader-replace viejo si la version nueva no lo trae.
    if (-not (Test-Path -LiteralPath (Join-Path $inner.FullName 'bin\shader-replace')) -and (Test-Path -LiteralPath (Join-Path $app 'bin\shader-replace'))) {
        Remove-Item -LiteralPath (Join-Path $app 'bin\shader-replace') -Recurse -Force
    }
    Remove-Item -LiteralPath $tmp -Recurse -Force
    if ($downloaded) { Remove-Item -LiteralPath $zip }
    # Cada archivo contra el SHA256SUMS.txt del paquete.
    $bad = 0; $n = 0
    foreach ($l in [IO.File]::ReadAllLines((Join-Path $app 'SHA256SUMS.txt'))) {
        if ($l -notmatch '^([0-9a-fA-F]{64})\s+\*?(.+)$') { continue }
        $rel = $Matches[2].Trim()
        if ($rel -in 'options.ini', 'bindings.ini') { continue }
        $n++
        $p = Join-Path $app $rel
        if (-not (Test-Path -LiteralPath $p) -or (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -ne $Matches[1].ToUpperInvariant()) { $bad++; Write-Host "    MAL: $rel" -ForegroundColor Red }
    }
    if ($bad) { throw "$bad archivos de LMB no coinciden con su SHA256SUMS.txt." }
    Write-Note "$n archivos comprobados contra SHA256SUMS.txt."
    Write-State 'version' $Version
}

# 3. Add-ons (Ultimate Edition y Vice City Pack).
$opts = Join-Path $app 'options.ini'
if ((Read-State 'addons') -ne $Owned) { Set-OptionLine $opts 'owned_addons' $Owned; Write-State 'addons' $Owned }

# 4. Carpeta del juego (LMB la lee de game-dir.txt).
$gameFile = Join-Path $app 'game-dir.txt'
$game = if (Test-Path -LiteralPath $gameFile) { (Get-Content -LiteralPath $gameFile -Raw).Trim() } else { '' }
if ($GameDir) { $game = $GameDir }
function Select-GameFolder {
    Add-Type -AssemblyName System.Windows.Forms
    while ($true) {
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        $dlg.Description = 'Carpeta de GTA VI (Xbox Series), la que contiene game_scarlett_master.exe'
        $dlg.ShowNewFolderButton = $false
        if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
        if (Test-GameFolder $dlg.SelectedPath) { return $dlg.SelectedPath }
        [System.Windows.Forms.MessageBox]::Show("En '$($dlg.SelectedPath)' no esta game_scarlett_master.exe. Elige la carpeta del juego.", 'LMB-Amigo') | Out-Null
    }
}
if ($ChangeGame -or -not (Test-GameFolder $game)) {
    Write-Step 'Elige la carpeta del juego (la que tiene game_scarlett_master.exe)'
    $game = Select-GameFolder
    if (-not $game) { throw 'No se eligio la carpeta del juego.' }
}
[IO.File]::WriteAllText($gameFile, $game)
Write-Note "Juego: $game"

# 5. Acceso directo en el Escritorio.
$lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'LMB GTA VI.lnk'
if (-not (Test-Path -LiteralPath $lnk)) {
    $s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
    $s.TargetPath = Join-Path $root 'Jugar LMB.cmd'
    $s.WorkingDirectory = $root
    $s.IconLocation = "$(Join-Path $app 'larp-launcher.exe'),0"
    $s.Save()
    Write-Note 'Acceso directo "LMB GTA VI" creado en el Escritorio.'
}

# "Nuestro RR": tres lineas en env.ini de LMB, entre marcas, para poder quitarlas sin tocar nada mas.
function Set-OurRr([bool]$on) {
    $f = Join-Path $app 'env.ini'
    $had = Test-Path -LiteralPath $f
    $lines = [Collections.Generic.List[string]]::new()
    if ($had) {
        $skip = $false
        foreach ($l in [IO.File]::ReadAllLines($f)) {
            if ($l -eq $EnvBegin) { $skip = $true; continue }
            if ($skip) { if ($l -eq $EnvEnd) { $skip = $false }; continue }
            $lines.Add($l)
        }
    }
    if ($on) { $lines.Add($EnvBegin); foreach ($l in $EnvRr) { $lines.Add($l) }; $lines.Add($EnvEnd) }
    if ($had -or $on) { [IO.File]::WriteAllLines($f, $lines) }
}

# Traer la partida de VODKA-Amigo (u otra instalacion de larp/VODKA): solo cuando se pide en el menu.
function Import-OtherSave {
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = 'Elige la carpeta de VODKA-Amigo (o la carpeta "data" de otra instalacion) de donde traer la partida'
    $dlg.ShowNewFolderButton = $false
    if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return }
    $sel = $dlg.SelectedPath
    $src = @((Join-Path $sel 'VODKA\data\7952987A'), (Join-Path $sel 'data\7952987A'), (Join-Path $sel '7952987A'), $sel) |
        Where-Object { Test-Path -LiteralPath (Join-Path $_ 'saves') } | Select-Object -First 1
    if (-not $src) { [System.Windows.Forms.MessageBox]::Show("En '$sel' no encuentro una partida (carpeta 7952987A con saves).", 'LMB-Amigo') | Out-Null; return }
    $dst = Join-Path $app 'data\7952987A'
    $msg = "Se copiara la partida de:`r`n$src`r`n`r`na LMB. La partida que tenga LMB ahora se guarda antes en LMB\copias-partida. La original no se toca.`r`n`r`nSeguir?"
    if ([System.Windows.Forms.MessageBox]::Show($msg, 'LMB-Amigo', 'YesNo') -ne 'Yes') { return }
    if (Test-Path -LiteralPath $dst) {
        $bk = Join-Path $app ("copias-partida\antes-de-traer-" + (Get-Date -Format 'yyyyMMdd-HHmm'))
        New-Item -ItemType Directory -Force $bk | Out-Null
        Copy-Item -LiteralPath $dst $bk -Recurse
    }
    foreach ($d in 'saves', 'storage') {
        if (Test-Path -LiteralPath (Join-Path $src $d)) {
            & robocopy.exe (Join-Path $src $d) (Join-Path $dst $d) /MIR /NFL /NDL /NJH /NJS /NP | Out-Null
            if ($LASTEXITCODE -ge 8) { throw "No se pudo copiar $d (robocopy $LASTEXITCODE)." }
        }
    }
    [System.Windows.Forms.MessageBox]::Show('Partida copiada a LMB.', 'LMB-Amigo') | Out-Null
}

# 6. Menu.
function Show-Menu {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    [System.Windows.Forms.Application]::EnableVisualStyles()
    $last = Read-State 'ultimo-modo'
    $script:choice = $null
    $f = New-Object System.Windows.Forms.Form
    $f.Text = "LMB-Amigo - GTA VI (larp-more-better $Version)"
    $f.StartPosition = 'CenterScreen'; $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false
    $f.ClientSize = New-Object System.Drawing.Size(620, 520)
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 10)
    $head = New-Object System.Windows.Forms.Label
    $head.Text = "Elige como jugar. La primera partida tarda un rato preparando shaders; despues ya no.`r`nCambiar entre estas opciones no repite esa preparacion."
    $head.SetBounds(20, 12, 580, 44)
    $f.Controls.Add($head)
    $y = 64
    foreach ($k in $Modes.Keys) {
        $m = $Modes[$k]
        $b = New-Object System.Windows.Forms.Button
        $b.Text = $m.Title + $(if ($k -eq $last) { '   (la ultima vez)' } else { '' })
        $b.Font = New-Object System.Drawing.Font('Segoe UI', 12, [System.Drawing.FontStyle]::Bold)
        $b.SetBounds(20, $y, 580, 44)
        $b.Tag = $k
        $b.Add_Click({ $script:choice = $this.Tag; $f.Close() })
        $f.Controls.Add($b)
        $i = New-Object System.Windows.Forms.Label
        $i.Text = $m.Info; $i.ForeColor = [System.Drawing.Color]::DimGray
        $i.SetBounds(24, $y + 46, 576, 36)
        $f.Controls.Add($i)
        if ($k -eq $last) { $f.AcceptButton = $b }
        $y += 92
    }
    $tools = @(
        @('Traer partida de VODKA...', { Import-OtherSave }),
        @('Cambiar carpeta del juego...', { $g = Select-GameFolder; if ($g) { [IO.File]::WriteAllText($gameFile, $g) } }),
        @('Launcher original de LMB', { Start-Process -FilePath (Join-Path $app 'larp-launcher.exe') -WorkingDirectory $app; $f.Close() })
    )
    $x = 20
    foreach ($t in $tools) {
        $b = New-Object System.Windows.Forms.Button
        $b.Text = $t[0]; $b.SetBounds($x, $y + 4, 188, 34)
        $b.Font = New-Object System.Drawing.Font('Segoe UI', 9)
        $b.Add_Click($t[1])
        $f.Controls.Add($b)
        $x += 196
    }
    [void]$f.ShowDialog()
    return $script:choice
}

if ($NoPlay) {
    if ($Mode) { Set-OurRr $Modes[$Mode].RR; Write-Note "env.ini preparado para: $($Modes[$Mode].Title)" }
    Write-Step 'Todo listo.'; return
}
$chosen = if ($Mode) { $Mode } else { Show-Menu }
if (-not $chosen) { return }
$m = $Modes[$chosen]

# 7. Jugar con el launch.ps1 de LMB y su preset. LMB elige su cache de shaders (una sola para las dos consolas),
#    pide una vez permiso de administrador para el perfil de NVIDIA de larp.exe y aplica el preset.
Set-OurRr $m.RR
Write-State 'ultimo-modo' $chosen
Get-ChildItem env:LARP_* -ErrorAction SilentlyContinue | ForEach-Object { Remove-Item "env:$($_.Name)" }
Write-Step "Abriendo GTA VI: $($m.Title). No cierres esta ventana mientras juegas (F10: ajustes; F9: rendimiento)."
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $app 'bin\launch.ps1') -Profile $m.Profile
if ($LASTEXITCODE -ne 0) { throw "El juego se cerro con codigo $LASTEXITCODE. Logs en $(Join-Path $app 'logs')." }
