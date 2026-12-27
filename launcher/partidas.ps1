# Partidas: encontrar las de instalaciones anteriores y traer una a LMB 0.8.1. Lo carga lmb-amigo.ps1.
$desktop = [Environment]::GetFolderPath('Desktop')

# Donde puede estar la instalacion anterior: a donde apunten los accesos directos del Escritorio que hablen de LMB, larp o
# GTA, y las carpetas que esten al lado, en Descargas, en Documentos, en el Escritorio, en la raiz de cada disco o en sus
# carpetas de juegos.
function Get-OldInstalls {
    $places = [Collections.Generic.List[string]]::new()
    $places.Add((Join-Path $root 'LMB'))
    $shell = New-Object -ComObject WScript.Shell
    foreach ($k in Get-ChildItem -LiteralPath $desktop -Filter '*.lnk' -File -ErrorAction SilentlyContinue) {
        $c = $shell.CreateShortcut($k.FullName)
        if ("$($k.Name) $($c.TargetPath)" -notmatch 'lmb|larp|gta' -or -not $c.TargetPath) { continue }
        $t = Split-Path $c.TargetPath
        if (-not $t) { continue }
        $places.Add((Join-Path $t 'LMB')); $places.Add($t)
        $up = Split-Path $t
        if ($up) { $places.Add($up) }   # el acceso directo puede apuntar a bin\
    }
    $bases = @((Split-Path $root), (Join-Path $env:USERPROFILE 'Downloads'), $desktop, [Environment]::GetFolderPath('MyDocuments'))
    foreach ($v in [IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady }) {
        foreach ($d in Get-ChildItem -LiteralPath $v.Name -Directory -ErrorAction SilentlyContinue) {
            if ($d.Name -match 'lmb|larp') { $places.Add($d.FullName); $places.Add((Join-Path $d.FullName 'LMB')) }
            if ($d.Name -match '^(juegos|games|gta.*|lmb.*|larp.*)$') { $bases += $d.FullName }
        }
    }
    $bases = $bases | Where-Object { $_ } | Select-Object -Unique
    foreach ($b in $bases) {
        if (-not $b -or -not (Test-Path -LiteralPath $b)) { continue }
        foreach ($d in Get-ChildItem -LiteralPath $b -Directory -ErrorAction SilentlyContinue) {
            $places.Add($d.FullName); $places.Add((Join-Path $d.FullName 'LMB'))
            foreach ($e in Get-ChildItem -LiteralPath $d.FullName -Directory -ErrorAction SilentlyContinue | Where-Object Name -match 'lmb|larp') {
                $places.Add($e.FullName); $places.Add((Join-Path $e.FullName 'LMB'))
            }
        }
    }
    $places | Where-Object { $_ -and $_.TrimEnd('\') -ne $app -and (Test-Path -LiteralPath $_) } | Sort-Object -Unique
}

# La carpeta 7952987A (la que tiene "saves") dentro de lo que se haya elegido.
function Find-SaveFolder([string]$sel) {
    $sel = $sel.TrimEnd('\')
    if ((Split-Path $sel -Leaf) -eq 'saves') { $sel = Split-Path $sel }
    foreach ($c in "data\$TitleId", "LMB\data\$TitleId", "VODKA\data\$TitleId", $TitleId) {
        $p = Join-Path $sel $c
        if (Test-Path -LiteralPath (Join-Path $p 'saves')) { return $p }
    }
    if ((Split-Path $sel -Leaf) -eq $TitleId -and (Test-Path -LiteralPath (Join-Path $sel 'saves'))) { return $sel }
    return $null
}

function Get-SaveInfo([string]$dir) {
    $files = @(Get-ChildItem -LiteralPath (Join-Path $dir 'saves') -Recurse -File -ErrorAction SilentlyContinue)
    if (-not $files.Count) { return $null }
    [pscustomobject]@{ Path = $dir; When = ($files | Sort-Object LastWriteTime | Select-Object -Last 1).LastWriteTime }
}

# Traer una partida: guarda antes la que haya en esta version, copia "saves" y "storage" y comprueba cada archivo.
# La original solo se lee.
function Import-Save([string]$src) {
    if ((Test-GameRunning $app) -or (Test-GameRunning (Split-Path (Split-Path $src)))) { throw 'Cierra el juego antes de traer la partida.' }
    if ([IO.Path]::GetFullPath($src).TrimEnd('\') -eq [IO.Path]::GetFullPath($ownSave).TrimEnd('\')) { throw 'Esa ya es la partida de esta version.' }
    if (-not (Get-SaveInfo $src)) { throw 'En esa carpeta no hay ningun guardado.' }
    if ((Test-Path -LiteralPath (Join-Path $ownSave 'saves')) -or (Test-Path -LiteralPath (Join-Path $ownSave 'storage'))) {
        $bk = Join-Path $app ('copias-partida\antes-de-traer-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + "\$TitleId")
        New-Item -ItemType Directory -Force $bk | Out-Null
        foreach ($d in 'saves', 'storage') {
            $from = Join-Path $ownSave $d
            if (Test-Path -LiteralPath $from) { Copy-Item -LiteralPath $from (Join-Path $bk $d) -Recurse }
        }
        Write-Note "Copia de la partida que habia: $bk"
    }
    $n = 0
    foreach ($d in 'saves', 'storage') {
        $from = Join-Path $src $d; $to = Join-Path $ownSave $d
        if (-not (Test-Path -LiteralPath $from)) { continue }
        $from = (Get-Item -LiteralPath $from).FullName
        & robocopy.exe $from $to /MIR /R:2 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "No se pudo copiar $d (robocopy $LASTEXITCODE)." }
        foreach ($f in Get-ChildItem -LiteralPath $from -Recurse -File) {
            $copy = Join-Path $to $f.FullName.Substring($from.Length).TrimStart('\')
            if (-not (Test-Path -LiteralPath $copy) -or (Get-Sha $copy) -ne (Get-Sha $f.FullName)) { throw "La copia de $($f.Name) no es identica." }
            $n++
        }
    }
    Write-Note "Partida traida de $src ($n archivos, copia comprobada)."
    return $n
}

# La ventana para elegir la partida. Devuelve si se ha traido.
function Show-Import {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    [System.Windows.Forms.Application]::EnableVisualStyles()
    $found = @(Get-OldInstalls | ForEach-Object { Find-SaveFolder $_ } | Where-Object { $_ } | Sort-Object -Unique |
        ForEach-Object { Get-SaveInfo $_ } | Where-Object { $_ } | Sort-Object When -Descending)
    $script:pick = $null
    $w = New-Object System.Windows.Forms.Form
    $w.Text = 'Traer partida de LMB 0.6.3'; $w.StartPosition = 'CenterScreen'; $w.FormBorderStyle = 'FixedDialog'
    $w.MaximizeBox = $false; $w.MinimizeBox = $false
    $w.Font = New-Object System.Drawing.Font('Segoe UI', 9)
    $w.ClientSize = New-Object System.Drawing.Size(700, 250)
    $l = New-Object System.Windows.Forms.Label
    $l.Text = if ($found.Count) { 'Estas son las partidas que he encontrado (la mas reciente, arriba). Elige la tuya:' }
              else { 'No he encontrado ninguna. Pulsa "Otra carpeta..." y elige la carpeta de tu LMB 0.6.3.' }
    $l.SetBounds(12, 10, 676, 20); $w.Controls.Add($l)
    $list = New-Object System.Windows.Forms.ListBox
    $list.SetBounds(12, 34, 676, 160); $list.HorizontalScrollbar = $true
    foreach ($s in $found) { [void]$list.Items.Add("Ultimo guardado $($s.When.ToString('dd/MM/yyyy HH:mm'))   -   $($s.Path)") }
    if ($found.Count) { $list.SelectedIndex = 0 }
    $w.Controls.Add($list)
    $ok = New-Object System.Windows.Forms.Button
    $ok.Text = 'Traer esta partida'; $ok.SetBounds(12, 206, 160, 32); $ok.Enabled = [bool]$found.Count
    $ok.Add_Click({ if ($list.SelectedIndex -ge 0) { $script:pick = $found[$list.SelectedIndex].Path; $w.Close() } })
    $w.Controls.Add($ok)
    $other = New-Object System.Windows.Forms.Button
    $other.Text = 'Otra carpeta...'; $other.SetBounds(180, 206, 130, 32)
    $other.Add_Click({
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        $dlg.Description = 'Elige la carpeta de tu LMB 0.6.3 (o su carpeta "data")'
        $dlg.ShowNewFolderButton = $false
        if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $p = Find-SaveFolder $dlg.SelectedPath
            if ($p) { $script:pick = $p; $w.Close() }
            else { [void][System.Windows.Forms.MessageBox]::Show("En '$($dlg.SelectedPath)' no encuentro una partida.", 'LMB-Amigo') }
        }
    })
    $w.Controls.Add($other)
    $no = New-Object System.Windows.Forms.Button
    $no.Text = 'Ahora no'; $no.SetBounds(588, 206, 100, 32); $no.Add_Click({ $w.Close() })
    $w.Controls.Add($no)
    [void]$w.ShowDialog()
    if (-not $script:pick) { return $false }
    $msg = "Se copiara la partida de:`r`n$($script:pick)`r`n`r`nLa original no se toca. Si ya tenias partida en esta version, se guarda antes en copias-partida.`r`n`r`nSeguir?"
    if ([System.Windows.Forms.MessageBox]::Show($msg, 'LMB-Amigo', 'YesNo') -ne 'Yes') { return $false }
    try {
        $n = Import-Save $script:pick
        [void][System.Windows.Forms.MessageBox]::Show("Partida traida: $n archivos, copia comprobada.", 'LMB-Amigo')
        return $true
    } catch {
        [void][System.Windows.Forms.MessageBox]::Show("No se pudo traer la partida: $($_.Exception.Message)", 'LMB-Amigo')
        return $false
    }
}
