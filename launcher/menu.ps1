# El menu de LMB-Amigo. Lo carga lmb-amigo.ps1. Devuelve el modo elegido, 'original' o nada.
function Show-Menu {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    [System.Windows.Forms.Application]::EnableVisualStyles()
    $last = Read-State 'ultimo-modo'
    $script:choice = $null
    $bold = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
    $small = New-Object System.Drawing.Font('Segoe UI', 9)
    $f = New-Object System.Windows.Forms.Form
    $f.Text = "LMB-Amigo - GTA VI (larp-more-better $Version)"
    $f.StartPosition = 'CenterScreen'; $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 10)

    $head = New-Object System.Windows.Forms.Label
    $head.Text = 'La primera partida prepara los shaders y tarda (media hora o mas). Solo pasa una vez.'
    $head.SetBounds(20, 10, 600, 22); $f.Controls.Add($head)
    $gb = if ($vram) { [math]::Round($vram / 1024) } else { 0 }
    $tip = New-Object System.Windows.Forms.Label
    $tip.Text = if (-not $vram) { 'Maxima calidad pide 16 GB de VRAM; con 8 GB, Series S.' }
                elseif ($vram -lt 9000) { "Tu grafica tiene $gb GB: usa Series S." }
                elseif ($lowVram) { "Tu grafica tiene $gb GB: mejor Series X o Series S." }
                elseif ($vram -lt 15000) { "Tu grafica tiene $gb GB: PS5 Pro va bien; Maxima calidad puede ir justa." }
                else { "Tu grafica tiene $gb GB: puedes con todas." }
    $tip.Font = $bold
    $tip.ForeColor = if ($lowVram) { [System.Drawing.Color]::DarkOrange } else { [System.Drawing.Color]::SeaGreen }
    $tip.SetBounds(20, 32, 600, 22); $f.Controls.Add($tip)

    $box = New-Object System.Windows.Forms.GroupBox
    $box.Text = 'Ray Reconstruction (RR)'; $box.SetBounds(20, 60, 600, 92)
    $bc = New-Object System.Windows.Forms.CheckBox
    $bc.Text = 'Beer RR: reflejos mas nitidos (gasta mas VRAM)'; $bc.Font = $bold
    $bc.Checked = $script:beerNow; $bc.SetBounds(14, 24, 570, 26)
    $bc.Add_CheckedChanged({ $script:beerNow = $this.Checked }); $box.Controls.Add($bc)
    $rl = New-Object System.Windows.Forms.Label
    $rl.Text = 'Calidad del RR:'; $rl.SetBounds(14, 58, 110, 22); $box.Controls.Add($rl)
    $cb = New-Object System.Windows.Forms.ComboBox
    $cb.DropDownStyle = 'DropDownList'; $cb.SetBounds(128, 54, 400, 26)
    foreach ($k in $RrChoices.Keys) { [void]$cb.Items.Add($RrChoices[$k]) }
    $cb.SelectedIndex = [array]::IndexOf(@($RrChoices.Keys), $script:rrNow)
    $cb.Add_SelectedIndexChanged({ $script:rrNow = @($RrChoices.Keys)[$this.SelectedIndex] }); $box.Controls.Add($cb)
    $f.Controls.Add($box)

    $y = 164
    foreach ($k in $Modes.Keys) {
        $b = New-Object System.Windows.Forms.Button
        $b.Text = 'Jugar:  ' + $Modes[$k].Title + $(if ($k -eq $last) { '   (la ultima vez)' } else { '' })
        $b.Font = New-Object System.Drawing.Font('Segoe UI', 11, [System.Drawing.FontStyle]::Bold)
        $b.SetBounds(20, $y, 600, 38); $b.Tag = $k
        $b.Add_Click({ $script:choice = $this.Tag; $f.Close() }); $f.Controls.Add($b)
        $i = New-Object System.Windows.Forms.Label
        $i.Text = $Modes[$k].Info; $i.ForeColor = [System.Drawing.Color]::DimGray; $i.Font = $small
        $i.SetBounds(24, $y + 40, 596, 34); $f.Controls.Add($i)
        if ($k -eq $last -or (-not $last -and $k -eq 'high_end_pc')) { $f.AcceptButton = $b }
        $y += 78
    }

    $kb = New-Object System.Windows.Forms.CheckBox
    $kb.Text = 'Conducir con teclado (W acelera, S frena). Quitalo si conduces con mando.'
    $kb.Checked = $script:keysNow; $kb.SetBounds(22, $y, 600, 26)
    $kb.Add_CheckedChanged({ $script:keysNow = $this.Checked }); $f.Controls.Add($kb)
    $y += 32
    $sv = New-Object System.Windows.Forms.Label
    $sv.SetBounds(22, $y, 600, 20); $sv.Font = $small
    $status = {
        $own = Get-SaveInfo $ownSave
        $sv.Text = if ($own) { "Partida de esta version: ultimo guardado $($own.When.ToString('dd/MM/yyyy HH:mm'))." }
                   else { 'Aqui aun no hay partida. Si vienes de LMB 0.6.3, traela ANTES de jugar.' }
        $sv.ForeColor = if ($own) { [System.Drawing.Color]::DimGray } else { [System.Drawing.Color]::DarkOrange }
    }
    & $status; $f.Controls.Add($sv)
    $y += 24

    $x = 20
    $tools = @(
        @('Traer partida de LMB 0.6.3...', { Show-Import; & $status }),
        @('Cambiar carpeta del juego...', { $g = Select-GameFolder; if ($g) { $script:game = $g } }),
        @('Launcher original de LMB', { $script:choice = 'original'; $f.Close() })
    )
    foreach ($t in $tools) {
        $b = New-Object System.Windows.Forms.Button
        $b.Text = $t[0]; $b.SetBounds($x, $y, 194, 34); $b.Font = $small
        $b.Add_Click($t[1]); $f.Controls.Add($b); $x += 203
    }
    $f.ClientSize = New-Object System.Drawing.Size(640, ($y + 46))
    [void]$f.ShowDialog()
    return $script:choice
}
