<#  ============================================================================
    PlatCam NVG  -  Installer

    Adds a night-vision (light-amplification) mode to the DCS Supercarrier LSO
    PLAT camera. Works on flat screen AND in VR, confined to the PLAT picture.

    How it works: it patches one stock shader (Bazar\shaders\MissionEditor\
    gui.fx, DCS's master UI shader) with a small branch that amplifies only the
    PLAT camera widget (gated by that widget's unique stock color). Nothing else
    in the UI is touched.

    - Zero dependencies (pure PowerShell + WinForms). Self-elevates (UAC).
    - Update-resilient: patches whatever gui.fx is present; after a DCS update
      that resets the shader, just run this and click Install again.
    - Fully reversible (Uninstall restores the original shader).

    Not affiliated with Eagle Dynamics. Single-player / personal use - it
    modifies a core shader, so it will not pass multiplayer integrity check.
============================================================================ #>

param([switch]$Uninstall)   # -Uninstall = headless removal (used by the Uninstall .bat)

# ---- self-elevate ----------------------------------------------------------
$principal = New-Object Security.Principal.WindowsPrincipal(
    [Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltinRole]::Administrator)) {
    $fwd = @('-NoProfile','-ExecutionPolicy','Bypass','-File',('"{0}"' -f $PSCommandPath))
    if ($Uninstall) { $fwd += '-Uninstall' }
    Start-Process powershell.exe -Verb RunAs -ArgumentList $fwd
    exit
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$TARGET = 'return correctGammaAndBrightness(diffuse * IN.Color);'
$MARKER = 'IN.Color.b > 0.70 && IN.Color.b < 0.80'   # unique to our patch

# ---- core logic ------------------------------------------------------------
function Find-DcsRoots {
    $roots = @(
        'C:\Program Files\Eagle Dynamics\DCS World',
        'C:\Program Files\Eagle Dynamics\DCS World OpenBeta',
        'D:\Eagle Dynamics\DCS World',
        'D:\DCS World',
        'E:\Eagle Dynamics\DCS World'
    )
    $found = @()
    foreach ($r in $roots) {
        if (Test-Path (Join-Path $r 'Bazar\shaders\MissionEditor\gui.fx')) { $found += $r }
    }
    return $found
}

function Build-Replace([double]$Gain, [double]$Lift, [double]$Bright) {
    $inv = [Globalization.CultureInfo]::InvariantCulture
    $gv = $Gain.ToString('0.0###',$inv); $lv = $Lift.ToString('0.0###',$inv); $bv = $Bright.ToString('0.0###',$inv)
    return "{ float3 _amp = diffuse.rgb * IN.Color.rgb; if (IN.Color.r < 0.05 && IN.Color.g > 0.95 && $MARKER) { float _l = dot(diffuse.rgb, float3(0.2126, 0.7152, 0.0722)); _l = pow(saturate(_l * $gv), 1.0 / $lv); _amp = float3(0.23, 0.78, 0.26) * _l * $bv; } return correctGammaAndBrightness(float4(_amp, diffuse.a * IN.Color.a)); }"
}

function Clear-ShaderCaches([System.Action[string]]$Log) {
    Get-ChildItem "$env:USERPROFILE\Saved Games" -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like 'DCS*' } | ForEach-Object {
            foreach ($c in @('metashaders2','fxo','fxo2')) {
                $p = Join-Path $_.FullName $c
                if (Test-Path $p) { Remove-Item $p -Recurse -Force -ErrorAction SilentlyContinue; $Log.Invoke("  cleared cache: $($_.Name)\$c") }
            }
        }
}

function Is-Installed([string]$Root) {
    $gui = Join-Path $Root 'Bazar\shaders\MissionEditor\gui.fx'
    return (Test-Path $gui) -and ([IO.File]::ReadAllText($gui).Contains($MARKER))
}

function Install-One([string]$Root, [double]$Gain, [double]$Lift, [double]$Bright, [System.Action[string]]$Log) {
    $gui = Join-Path $Root 'Bazar\shaders\MissionEditor\gui.fx'
    $bak = "$gui.platcamnvg.bak"
    $cur = [IO.File]::ReadAllText($gui)

    # establish/refresh the pristine source (so DCS updates aren't clobbered)
    if ($cur.Contains($MARKER)) {
        if (-not (Test-Path $bak)) { $Log.Invoke("  WARN: patched but no backup; cannot refresh from pristine."); return }
        $pristine = [IO.File]::ReadAllText($bak)
    } else {
        Copy-Item $gui $bak -Force          # current is stock -> snapshot it
        $pristine = $cur
    }

    if (-not $pristine.Contains($TARGET)) {
        $Log.Invoke("  ERROR: shader line not found (DCS changed gui.fx?). Skipped: $Root")
        return
    }
    $patched = $pristine.Replace($TARGET, (Build-Replace $Gain $Lift $Bright))
    [IO.File]::WriteAllText($gui, $patched)
    $Log.Invoke("  patched gui.fx (Gain=$Gain Lift=$Lift Bright=$Bright)")
}

function Uninstall-One([string]$Root, [System.Action[string]]$Log) {
    $gui = Join-Path $Root 'Bazar\shaders\MissionEditor\gui.fx'
    $bak = "$gui.platcamnvg.bak"
    $cur = [IO.File]::ReadAllText($gui)
    if ($cur.Contains($MARKER)) {
        # Surgically remove just our injected branch. Works even with no backup,
        # and preserves any DCS updates made to the rest of the shader.
        $pat = '\{ float3 _amp = diffuse\.rgb \* IN\.Color\.rgb;.*?return correctGammaAndBrightness\(float4\(_amp, diffuse\.a \* IN\.Color\.a\)\); \}'
        $new = [regex]::Replace($cur, $pat, 'return correctGammaAndBrightness(diffuse * IN.Color);', [Text.RegularExpressions.RegexOptions]::Singleline)
        [IO.File]::WriteAllText($gui, $new)
        if (Test-Path $bak) { Remove-Item $bak -Force }
        $Log.Invoke("  removed NVG patch (shader restored)")
    } elseif (Test-Path $bak) {
        Copy-Item $bak $gui -Force; Remove-Item $bak -Force
        $Log.Invoke("  restored original gui.fx from backup")
    } else {
        $Log.Invoke("  not installed (nothing to remove)")
    }
}

# ---- headless uninstall (invoked by "Uninstall PlatCam NVG.bat") -----------
if ($Uninstall) {
    $consoleLog = [System.Action[string]]{ param($m) Write-Host $m }
    $rts = Find-DcsRoots
    if ($rts.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show("No DCS install found.","PlatCam NVG",'OK','Information') | Out-Null
        exit
    }
    $ans = [System.Windows.Forms.MessageBox]::Show(
        "Remove PlatCam NVG from $($rts.Count) DCS install(s)?","PlatCam NVG - Uninstall",'YesNo','Question')
    if ($ans -ne 'Yes') { exit }
    foreach ($r in $rts) { $consoleLog.Invoke("Uninstalling -> $r"); Uninstall-One $r $consoleLog }
    Clear-ShaderCaches $consoleLog
    [System.Windows.Forms.MessageBox]::Show(
        "PlatCam NVG removed. The next DCS launch rebuilds shaders (slow once).","PlatCam NVG",'OK','Information') | Out-Null
    exit
}

# ---- GUI -------------------------------------------------------------------
$form               = New-Object System.Windows.Forms.Form
$form.Text          = 'PlatCam NVG - Installer'
$form.Size          = New-Object System.Drawing.Size(620, 560)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox   = $false
$form.BackColor     = [System.Drawing.Color]::FromArgb(24,28,26)
$form.ForeColor     = [System.Drawing.Color]::Gainsboro
$form.Font          = New-Object System.Drawing.Font('Segoe UI', 9)

function Add-Lbl([string]$t,[int]$x,[int]$y,[int]$w,[int]$h,[int]$size,[System.Drawing.Color]$col){
    $l = New-Object System.Windows.Forms.Label
    $l.Text=$t; $l.Location=New-Object System.Drawing.Point($x,$y); $l.Size=New-Object System.Drawing.Size($w,$h)
    $l.Font = New-Object System.Drawing.Font('Segoe UI', $size); $l.ForeColor=$col
    $form.Controls.Add($l); return $l
}

Add-Lbl 'PlatCam NVG' 16 10 300 26 13 ([System.Drawing.Color]::FromArgb(120,230,140)) | Out-Null
Add-Lbl 'Night vision for the DCS Supercarrier PLAT camera (flat + VR).' 16 38 560 18 9 ([System.Drawing.Color]::Gainsboro) | Out-Null

Add-Lbl 'DCS installs detected:' 16 66 560 16 9 ([System.Drawing.Color]::Gainsboro) | Out-Null
$clb = New-Object System.Windows.Forms.CheckedListBox
$clb.Location = New-Object System.Drawing.Point(16,86)
$clb.Size = New-Object System.Drawing.Size(572,86)
$clb.BackColor = [System.Drawing.Color]::FromArgb(18,20,19)
$clb.ForeColor = [System.Drawing.Color]::Gainsboro
$clb.CheckOnClick = $true
$script:roots = Find-DcsRoots
foreach ($r in $script:roots) { [void]$clb.Items.Add($r, $true) }
$form.Controls.Add($clb)

Add-Lbl 'Brightness (amplification):' 16 182 250 16 9 ([System.Drawing.Color]::Gainsboro) | Out-Null
$valLbl = Add-Lbl 'Gain 12' 470 182 110 16 9 ([System.Drawing.Color]::FromArgb(120,230,140))
$bar = New-Object System.Windows.Forms.TrackBar
$bar.Location = New-Object System.Drawing.Point(14,200)
$bar.Size = New-Object System.Drawing.Size(574,45)
$bar.Minimum = 4; $bar.Maximum = 20; $bar.TickFrequency = 2; $bar.Value = 12
$bar.Add_Scroll({ $valLbl.Text = "Gain $($bar.Value)" })
$form.Controls.Add($bar)

$log = New-Object System.Windows.Forms.TextBox
$log.Multiline=$true; $log.ScrollBars='Vertical'; $log.ReadOnly=$true
$log.Location=New-Object System.Drawing.Point(16,250)
$log.Size=New-Object System.Drawing.Size(572,210)
$log.BackColor=[System.Drawing.Color]::FromArgb(14,16,15)
$log.ForeColor=[System.Drawing.Color]::FromArgb(120,230,140)
$log.Font = New-Object System.Drawing.Font('Consolas', 9)
$form.Controls.Add($log)
$logAction = [System.Action[string]]{ param($m) $log.AppendText($m + "`r`n"); $log.SelectionStart=$log.Text.Length; $log.ScrollToCaret(); [System.Windows.Forms.Application]::DoEvents() }

function Selected-Roots { @($clb.CheckedItems) }

$btnInstall = New-Object System.Windows.Forms.Button
$btnInstall.Text='Install / Update'; $btnInstall.Location=New-Object System.Drawing.Point(16,470)
$btnInstall.Size=New-Object System.Drawing.Size(170,34)
$btnInstall.BackColor=[System.Drawing.Color]::FromArgb(38,110,60); $btnInstall.ForeColor=[System.Drawing.Color]::White; $btnInstall.FlatStyle='Flat'
$btnInstall.Add_Click({
    $log.Clear()
    $sel = Selected-Roots
    if ($sel.Count -eq 0) { $logAction.Invoke('Tick at least one DCS install above.'); return }
    $gain = [double]$bar.Value
    foreach ($r in $sel) { $logAction.Invoke("Installing -> $r"); Install-One $r $gain 2.6 1.8 $logAction }
    $logAction.Invoke('Clearing shader caches...'); Clear-ShaderCaches $logAction
    $logAction.Invoke(''); $logAction.Invoke('DONE. Launch DCS (first load is SLOW - rebuilding shaders).')
    $logAction.Invoke('Then LAlt+F9 at the carrier -> the PLAT picture is amplified green.')
    [System.Windows.Forms.MessageBox]::Show("Installed. Next DCS launch rebuilds shaders (slow once), then the PLAT cam has night vision.","PlatCam NVG",'OK','Information') | Out-Null
})
$form.Controls.Add($btnInstall)

$btnUninstall = New-Object System.Windows.Forms.Button
$btnUninstall.Text='Uninstall'; $btnUninstall.Location=New-Object System.Drawing.Point(196,470)
$btnUninstall.Size=New-Object System.Drawing.Size(140,34)
$btnUninstall.BackColor=[System.Drawing.Color]::FromArgb(120,50,50); $btnUninstall.ForeColor=[System.Drawing.Color]::White; $btnUninstall.FlatStyle='Flat'
$btnUninstall.Add_Click({
    $log.Clear()
    $sel = Selected-Roots
    if ($sel.Count -eq 0) { $logAction.Invoke('Tick the DCS install(s) to uninstall from.'); return }
    foreach ($r in $sel) { $logAction.Invoke("Uninstalling -> $r"); Uninstall-One $r $logAction }
    $logAction.Invoke('Clearing shader caches...'); Clear-ShaderCaches $logAction
    $logAction.Invoke(''); $logAction.Invoke('DONE. Original shader restored.')
})
$form.Controls.Add($btnUninstall)

$btnClose = New-Object System.Windows.Forms.Button
$btnClose.Text='Close'; $btnClose.Location=New-Object System.Drawing.Point(508,470)
$btnClose.Size=New-Object System.Drawing.Size(80,34)
$btnClose.FlatStyle='Flat'; $btnClose.ForeColor=[System.Drawing.Color]::Gainsboro
$btnClose.Add_Click({ $form.Close() })
$form.Controls.Add($btnClose)

# initial status
if ($script:roots.Count -eq 0) {
    $logAction.Invoke('No DCS install auto-detected.')
    $logAction.Invoke('Expected e.g. C:\Program Files\Eagle Dynamics\DCS World')
} else {
    foreach ($r in $script:roots) {
        $state = if (Is-Installed $r) { 'INSTALLED' } else { 'not installed' }
        $logAction.Invoke("$state : $r")
    }
    $logAction.Invoke('')
    $logAction.Invoke('Pick brightness, then Install / Update. Re-run after any DCS update.')
}

[void]$form.ShowDialog()
