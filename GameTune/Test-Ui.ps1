<#
    Builds the window and every page in memory without showing it, so a
    broken template or handler surfaces here rather than as a blank app.
    Nothing is written to disk.
#>

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Drawing, System.Xaml

foreach ($f in (Get-ChildItem (Join-Path $here 'src') -Filter '*.ps1' | Sort-Object Name)) {
    . $f.FullName
}

$pass = 0; $fail = 0
function Assert($name, $cond, $detail) {
    if ($cond) { $script:pass++; Write-Host "  PASS  $name" -ForegroundColor Green }
    else { $script:fail++; Write-Host "  FAIL  $name  $detail" -ForegroundColor Red }
}

Write-Host "`n== window ==" -ForegroundColor Cyan
try {
    $reader = New-Object System.Xml.XmlNodeReader ([xml]$script:GTXaml)
    $win = [System.Windows.Markup.XamlReader]::Load($reader)
    $script:U.Win = $win
    Assert 'XAML parses' ($null -ne $win) ''
} catch {
    Write-Host "  FAIL  XAML parses: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

$names = @('BrandLogo', 'NavGames', 'NavApps', 'HeaderBar', 'BackBtn', 'HeadIcon',
    'HeadTitle', 'HeadSub', 'MinBtn', 'CloseBtn', 'TabBar', 'PageScroll', 'PageHost',
    'StatusGlyph', 'StatusText', 'RevertBtn')
$missing = @()
foreach ($n in $names) {
    $script:U[$n] = $win.FindName($n)
    if ($null -eq $script:U[$n]) { $missing += $n }
}
Assert 'all named controls resolve' ($missing.Count -eq 0) ($missing -join ', ')

foreach ($r in 'Card', 'Ttl', 'Desc', 'Hint', 'SecLabel', 'Accent', 'Ghost', 'Pill', 'Switch', 'Field', 'Drop', 'Tab', 'NavBtn', 'WinBtn', 'CloseBtn') {
    try { $null = $win.FindResource($r) } catch { Assert "resource $r" $false $_.Exception.Message }
}
Assert 'all styles resolve' $true ''

Write-Host "`n== discovery ==" -ForegroundColor Cyan
$script:S.Machine = Get-GTMachine
Assert 'machine detected' ($null -ne $script:S.Machine) ''
Initialize-GTGames -Machine $script:S.Machine
$found = @($script:GTGames | Where-Object { $_.Found })
Write-Host "  found: $(($found | ForEach-Object { $_.Name }) -join ', ')" -ForegroundColor DarkGray
foreach ($g in $found) {
    Assert "icon for $($g.Name)" ($null -ne $g.Icon) 'no icon'
}
Initialize-GTApexState
Initialize-GTFortniteState
Initialize-GTCs2State
Assert 'apex located' ($null -ne $script:S.Apex) ''
Assert 'fortnite located' ($null -ne $script:S.Fortnite) ''
Assert 'cs2 located' ($null -ne $script:S.Cs2) ''
Assert 'cs2_video.txt loaded' ($null -ne $script:S.Cs2Video) ''
Assert 'gameusersettings loaded' ($null -ne $script:S.Fn) ''
Assert 'autoexec loaded' ($script:S.CfgText.Length -gt 100) "$($script:S.CfgText.Length) chars"
Assert 'settings.cfg loaded' ($null -ne $script:S.SettingsText) ''
Assert 'videoconfig loaded' ($null -ne $script:S.Video) ''

Write-Host "`n== pages ==" -ForegroundColor Cyan
$script:S.Ready = $true
$script:S.Remote = @{ Latest = $null; Status = 'idle'; Text = $null }

function Try-Page($name, $block) {
    try {
        & $block
        $n = $script:U.PageHost.Children.Count
        Assert "$name renders" ($n -gt 0) 'no children'
        Write-Host "    $n cards" -ForegroundColor DarkGray
    } catch {
        Assert "$name renders" $false $_.Exception.Message
    }
}

Try-Page 'games grid' { Show-GTGames }
Try-Page 'apps' { Show-GTApps }

$script:S.Tab = 'video'; Try-Page 'apex video' { Show-GTApex }
$script:S.Tab = 'autoexec'; Try-Page 'apex autoexec' { Show-GTApexTab }
$script:S.Tab = 'gameplay'; Try-Page 'apex gameplay' { Show-GTApexTab }
$script:S.Tab = 'launch'; Try-Page 'apex launch' { Show-GTApexTab }

Try-Page 'fortnite' { Show-GTFortnite }

# Open every group: the dropdowns and fields only get built once a group is
# expanded, so a collapsed page would render clean while hiding a broken one.
$script:S.FnOpen = @{}
foreach ($g in $script:GTFnGroups) { $script:S.FnOpen[$g.Name] = $true }
Try-Page 'fortnite, all groups open' { Show-GTFortnitePage }

$script:S.Cs2Tab = 'video'; Try-Page 'cs2 video' { Show-GTCs2 }
$script:S.Cs2Open = @{}
foreach ($g in $script:GTCs2VideoGroups) { $script:S.Cs2Open[$g.Name] = $true }
Try-Page 'cs2 video, all groups open' { Show-GTCs2Tab }

$script:S.Cs2Tab = 'autoexec'; Try-Page 'cs2 autoexec' { Show-GTCs2Tab }
$script:S.Cs2Tab = 'launch'; Try-Page 'cs2 launch options' { Show-GTCs2Tab }

# The tab has to render for an account Steam has never seen CS2 on, where
# the whole page is switches that cannot be written.
$cs2LaunchWas = $script:S.Cs2Launch
$script:S.Cs2Launch = $null
Try-Page 'cs2 launch options, no steam block' { Show-GTCs2Tab }
$script:S.Cs2Launch = $cs2LaunchWas

$script:S.Cs2Tab = 'crosshair'; Try-Page 'cs2 crosshair workshop' { Show-GTCs2Tab }

# A crosshair in the list exercises the bars, the mini previews and the
# emitted block, none of which the empty page reaches.
$script:S.Cs2Xh.Draft.Code = 'CSGO-Cn37R-YE7vo-pLCAL-aURmZ-z6zkG'
[void](Set-GTCs2XhFromCode -Crosshair $script:S.Cs2Xh.Draft.C -Code $script:S.Cs2Xh.Draft.Code)
[void]$script:S.Cs2Xh.List.Add(@{ Name = 'test'; Key = 'kp_end'
        Code = $script:S.Cs2Xh.Draft.Code; C = $script:S.Cs2Xh.Draft.C
    })
Try-Page 'cs2 crosshair workshop, one added' { Show-GTCs2Tab }
$script:S.Cs2Xh.List.Clear()
$script:S.Cs2Tab = 'video'

# Every key a group offers has to have a label, or the card renders blank.
$cs2Missing = @()
foreach ($g in $script:GTCs2VideoGroups) {
    foreach ($k in $g.Keys) { if (-not $script:GTCs2VideoMeta.ContainsKey($k)) { $cs2Missing += $k } }
}
Assert 'every cs2 grouped key has meta' ($cs2Missing.Count -eq 0) ($cs2Missing -join ', ')

<#
    The workshop's controls talk to each other without a redraw, so a dead
    handler leaves a page that renders perfectly and does nothing. Render it
    once more and drive it.
#>
Write-Host "`n== crosshair workshop handlers ==" -ForegroundColor Cyan
$script:S.Cs2Tab = 'crosshair'
Show-GTCs2Tab

$pops = @($script:U.Cs2XhPops)
Assert 'every numeric value has a panel to open' ($pops.Count -eq 12) "$($pops.Count) panels"

function Invoke-Click($b) {
    $b.RaiseEvent((New-Object System.Windows.RoutedEventArgs(
                [System.Windows.Controls.Primitives.ButtonBase]::ClickEvent)))
}

$p0 = $pops[0]
$p1 = $pops[1]
Assert 'panels start closed' (-not $p0.Pop.IsOpen) ''
Invoke-Click $p0.Btn
Assert 'clicking a value opens its panel' ($p0.Pop.IsOpen) ''
Invoke-Click $p1.Btn
Assert 'opening another closes the first' ($p1.Pop.IsOpen -and -not $p0.Pop.IsOpen) ''
Invoke-Click $p1.Btn
Assert 'clicking it again closes it' (-not $p1.Pop.IsOpen) ''

# The panel is a Popup so the row never grows: opening one must not change
# what the page under it measures to.
Invoke-Click $p0.Btn
$script:U.PageHost.Measure((New-Object System.Windows.Size(1030, [double]::PositiveInfinity)))
$openH = $script:U.PageHost.DesiredSize.Height
Close-GTCs2XhPanels
$script:U.PageHost.Measure((New-Object System.Windows.Size(1030, [double]::PositiveInfinity)))
Assert 'an open panel does not move the page' (
    [math]::Abs($openH - $script:U.PageHost.DesiredSize.Height) -lt 0.5) `
    "$openH open, $($script:U.PageHost.DesiredSize.Height) closed"

# Clicking elsewhere closes it; clicking the button itself is left alone so
# its own handler can toggle.
Invoke-Click $p0.Btn
Close-GTCs2XhPanelsUnlessOwned $p0.Btn
Assert 'the value button is exempt from the outside close' ($p0.Pop.IsOpen) ''
Close-GTCs2XhPanelsUnlessOwned $script:U.PageHost
Assert 'a click anywhere else closes it' (-not $p0.Pop.IsOpen) ''

# The bar inside a panel has to drive the value, the button label and the
# picture, none of which a redraw would be doing for it.
$slider = $p0.Pop.Child.Child.Children[0].Children[0]
$before = $script:U.Cs2XhCanvas.Children.Count
$slider.Value = 3.5
Assert 'the bar writes the draft' ($script:S.Cs2Xh.Draft.C.size -eq 3.5) "size is $($script:S.Cs2Xh.Draft.C.size)"
Assert 'the collapsed button shows the new number' ($p0.Btn.Content -eq '3.5') "shows $($p0.Btn.Content)"
Assert 'the preview redrew' ($script:U.Cs2XhCanvas.Children.Count -gt 0) "$before then $($script:U.Cs2XhCanvas.Children.Count)"

# A pasted code has to drive all twenty controls at once.
[void](Set-GTCs2XhFromCode -Crosshair $script:S.Cs2Xh.Draft.C -Code 'CSGO-Cn37R-YE7vo-pLCAL-aURmZ-z6zkG')
Sync-GTCs2XhEditor
Assert 'a decoded code pushes back into the controls' ($p0.Btn.Content -eq '4.6') "shows $($p0.Btn.Content)"
$script:S.Cs2Tab = 'video'

Write-Host "`n== bind names ==" -ForegroundColor Cyan
<#
    Source names the numpad keys by what they do with num lock off, so the 1
    key binds as kp_end. A bind written the obvious way silently does
    nothing, which is the worst kind of wrong for a keybind.
#>
function Fake-Key($k) { return [pscustomobject]@{ Key = $k; SystemKey = [System.Windows.Input.Key]::None } }
$keyCases = @(
    @([System.Windows.Input.Key]::D5, '5'), @([System.Windows.Input.Key]::F, 'f')
    @([System.Windows.Input.Key]::F11, 'f11'), @([System.Windows.Input.Key]::NumPad1, 'kp_end')
    @([System.Windows.Input.Key]::NumPad5, 'kp_5'), @([System.Windows.Input.Key]::Decimal, 'kp_del')
    @([System.Windows.Input.Key]::OemOpenBrackets, 'lbracket'), @([System.Windows.Input.Key]::Escape, 'escape')
    @([System.Windows.Input.Key]::Space, 'space'), @([System.Windows.Input.Key]::OemQuestion, 'slash')
    # These two are the reason the map is keyed on ToString and not on the
    # spelling: the enum answers Next and Oem6.
    @([System.Windows.Input.Key]::PageDown, 'pgdn'), @([System.Windows.Input.Key]::OemCloseBrackets, 'rbracket')
)
$keyBad = @()
foreach ($case in $keyCases) {
    $got = Get-GTCs2KeyName (Fake-Key $case[0])
    if ($got -ne $case[1]) { $keyBad += "$($case[0]) want=$($case[1]) got=$got" }
}
Assert 'keys map to the names CS2 binds' ($keyBad.Count -eq 0) ($keyBad -join '; ')

Write-Host "`n== cpu cores usage preference ==" -ForegroundColor Cyan
<#
    boot.vcfg is a third file for CS2, and the only reason it needs no engine
    of its own is that it is the same KeyValues shape as cs2_video.txt with a
    different root. If that ever stops being true this is where it shows.
#>
Write-Host "  cores: $($script:S.Machine.PCores)P + $($script:S.Machine.ECores)E, hybrid $($script:S.Machine.Hybrid)" -ForegroundColor DarkGray
Assert 'core types add up to the physical core count' (
    -not $script:S.Machine.Hybrid -or
    ($script:S.Machine.PCores + $script:S.Machine.ECores) -eq $script:S.Machine.Cores) `
    "$($script:S.Machine.PCores)+$($script:S.Machine.ECores) vs $($script:S.Machine.Cores)"

if ($script:S.Cs2Boot) {
    Write-Host "  $($script:S.Cs2Boot.Path)" -ForegroundColor DarkGray
    Assert 'boot.vcfg parses through the video config engine' (
        $script:S.Cs2Boot.Table.Count -gt 0) '0 keys'
    Assert 'its root is read from the file, not assumed' ($script:S.Cs2Boot.Shape.Root -eq 'boot') `
        $script:S.Cs2Boot.Shape.Root
    Assert 'it carries the thread pool key' (
        $script:S.Cs2Boot.Table.Contains($script:GTCs2ThreadPoolKey)) `
        ($script:S.Cs2Boot.Table.Keys -join ', ')
    Assert 'a no-op write is byte identical' (
        (ConvertTo-GTVideoConfig $script:S.Cs2Boot.Table $script:S.Cs2Boot.Shape) -ceq $script:S.Cs2Boot.Text) ''

    # Changing the value must move one value and nothing else.
    $bootWas = [string]$script:S.Cs2Boot.Table[$script:GTCs2ThreadPoolKey]
    $script:S.Cs2Boot.Table[$script:GTCs2ThreadPoolKey] = 'performance'
    $bootNew = ConvertTo-GTVideoConfig $script:S.Cs2Boot.Table $script:S.Cs2Boot.Shape
    $script:S.Cs2Boot.Table[$script:GTCs2ThreadPoolKey] = $bootWas
    Assert 'setting it changes exactly one line' (
        (@(Compare-Object ($script:S.Cs2Boot.Text -split "\r?\n") ($bootNew -split "\r?\n")).Count) -eq 2) ''
    Assert 'and puts it back byte identical' (
        (ConvertTo-GTVideoConfig $script:S.Cs2Boot.Table $script:S.Cs2Boot.Shape) -ceq $script:S.Cs2Boot.Text) ''

    # @() around the filter: without it .Count on a single hashtable is the
    # number of keys in that hashtable, not the number of matches.
    Assert 'the current value is one the engine names' (
        @($script:GTCs2ThreadPool | Where-Object { $_.V -eq $bootWas }).Count -eq 1) "file says '$bootWas'"
} else {
    Write-Host '  SKIP (CS2 has not written a boot.vcfg on this PC)' -ForegroundColor Yellow
}

Write-Host "`n== launch options ==" -ForegroundColor Cyan
<#
    The string belongs to the player and the renderer card writes to it from
    the other tab, so every edit has to be surgical. Rebuilding it from our
    own list would delete whatever else is in there.
#>
$loStart = '-novid -vulkan +fps_max 400 -nofullscreen -high'

$loAdd = Set-GTCs2LaunchToken -Options $loStart -Pattern '(?<!\S)-allow_third_party_software\b' `
    -Flag '-allow_third_party_software' -On $true
Assert 'a flag is appended' ($loAdd -eq ($loStart + ' -allow_third_party_software')) $loAdd

# A "+cvar value" pair is two tokens; removing one would leave a bare number.
$loFps = Set-GTCs2LaunchToken -Options $loStart -Pattern '(?<!\S)\+fps_max\s+\S+' -Flag '+fps_max 0' -On $true
Assert 'a cvar flag replaces its old value' ($loFps -eq '-novid -vulkan -nofullscreen -high +fps_max 0') $loFps
Assert 'turning a cvar flag off takes its value with it' (
    (Set-GTCs2LaunchToken -Options $loStart -Pattern '(?<!\S)\+fps_max\s+\S+' -Flag '+fps_max 0' -On $false) -eq
    '-novid -vulkan -nofullscreen -high') ''

# -fullscreen must not match inside -nofullscreen.
$loFs = Set-GTCs2LaunchToken -Options $loStart -Pattern '(?<!\S)-fullscreen\b' -Flag '-fullscreen' -On $true
Assert 'a flag does not match inside a longer one' ($loFs -eq ($loStart + ' -fullscreen')) $loFs
Assert 'removing it leaves the longer one alone' (
    (Set-GTCs2LaunchToken -Options $loFs -Pattern '(?<!\S)-fullscreen\b' -Flag '-fullscreen' -On $false) -eq $loStart) ''

# The renderer lives on another tab and writes the same string.
Assert 'an unrelated flag survives every edit' (
    $loAdd -match '\-vulkan' -and $loFps -match '\-vulkan' -and $loFs -match '\-vulkan') ''
Assert 'setting a flag that is already there is a no-op' (
    (Set-GTCs2LaunchToken -Options $loStart -Pattern $script:GTCs2VulkanRx -Flag '-vulkan' -On $true) -eq
    '-novid +fps_max 400 -nofullscreen -high -vulkan') ''

$loBad = @()
foreach ($l in $script:GTCs2Launch) {
    if (-not (Test-GTCs2LaunchFlag -Options ("-novid " + $l.Flag + " -high") -Pattern $l.Rx)) {
        $loBad += "$($l.Id) does not detect its own flag"
    }
    if (Test-GTCs2LaunchFlag -Options '-novid -high' -Pattern $l.Rx) { $loBad += "$($l.Id) matches nothing" }
    $round = Set-GTCs2LaunchToken -Options '-novid -high' -Pattern $l.Rx -Flag $l.Flag -On $true
    if ((Set-GTCs2LaunchToken -Options $round -Pattern $l.Rx -Flag $l.Flag -On $false) -ne '-novid -high') {
        $loBad += "$($l.Id) does not round trip"
    }
}
Assert 'every option detects and round trips its own flag' ($loBad.Count -eq 0) ($loBad -join '; ')

# -noreflex is derived from the video config, not a switch of its own.
Assert '-noreflex is wanted only when Reflex is off' (
    (Set-GTCs2LaunchToken -Options '-novid' -Pattern $script:GTCs2NoReflex.Rx -Flag '-noreflex' -On $true) -eq '-novid -noreflex' -and
    (Set-GTCs2LaunchToken -Options '-novid -noreflex' -Pattern $script:GTCs2NoReflex.Rx -Flag '-noreflex' -On $false) -eq '-novid') ''

Write-Host "`n== crosshair engine ==" -ForegroundColor Cyan
<#
    The six code-to-settings pairs published in akiver/csgo-sharecode's own
    test suite. They are what proves the byte layout rather than a reading
    that merely happens to satisfy the checksum.
#>
$xhCases = @(
    @{ C = 'CSGO-Cn37R-YE7vo-pLCAL-aURmZ-z6zkG'
        E = @{ gap = -1.3; outlinethickness = 2; r = 175; g = 81; b = 213; alpha = 137; splitdist = 6
            fixedgap = 3; color = '5'; innermod = 0.6; outline = $true; outermod = 0.4; splitratio = 0.5
            thickness = 1.2; dot = $true; usealpha = $true; t = $true; style = '2'; size = 4.6
            weapongap = $true; recoil = $false
        }
    }
    @{ C = 'CSGO-LibdP-VCVEd-ESayK-rSivi-2UBtG'
        E = @{ gap = 1; outlinethickness = 1; r = 50; g = 250; b = 50; alpha = 200; splitdist = 7
            fixedgap = 3; color = '1'; innermod = 1; outline = $false; outermod = 0.5; splitratio = 0.3
            thickness = 0.5; dot = $false; usealpha = $false; t = $false; style = '3'; size = 5
            weapongap = $false; recoil = $false
        }
    }
    @{ C = 'CSGO-9JzcN-4dZtA-DdXis-8qz5T-rCnkP'
        E = @{ gap = 1; fixedgap = 4.3; color = '5'; dot = $true; usealpha = $true; style = '1'
            size = 5; weapongap = $true; recoil = $false
        }
    }
    @{ C = 'CSGO-fCUBz-CBHss-a74RP-SEdO8-mvZpG'; E = @{ style = '2'; recoil = $true; fixedgap = 4.3 } }
    @{ C = 'CSGO-WsnnD-eHaMw-QNDf9-oxuDh-ydOUD'
        E = @{ gap = -2.2; splitdist = 3; color = '1'; innermod = 0; outline = $true; outermod = 1
            splitratio = 1; thickness = 0.6; size = 10; recoil = $true
        }
    }
    @{ C = 'CSGO-ZrEjo-yASEP-OAdce-Sf44w-rhK5O'
        E = @{ gap = -1.2; r = 232; g = 88; b = 227; alpha = 136; t = $true; usealpha = $false
            thickness = 1.5; size = 7.2; recoil = $true
        }
    }
)
$xhBad = @()
foreach ($case in $xhCases) {
    $d = ConvertFrom-GTCs2ShareCode -Code $case.C
    if (-not $d -or -not $d.Ok) { $xhBad += "$($case.C) did not decode"; continue }
    foreach ($k in $case.E.Keys) {
        if ("$($case.E[$k])" -ne "$($d.C[$k])") { $xhBad += "$($case.C) $k want=$($case.E[$k]) got=$($d.C[$k])" }
    }
}
Assert 'share codes decode to their published settings' ($xhBad.Count -eq 0) ($xhBad -join '; ')
Assert 'a mistyped code fails its checksum' `
(-not (ConvertFrom-GTCs2ShareCode -Code 'CSGO-Cn37R-YE7vo-pLCAL-aURmZ-z6zkH').Ok) ''
Assert 'a code outside the alphabet is refused' `
    ($null -eq (ConvertFrom-GTCs2ShareCode -Code 'CSGO-AAAAA-AAAAA-AAAAA-AAAAA-AAAA1')) ''

# Numbers are written invariant, or a comma decimal separator makes a cvar
# line CS2 cannot parse.
$xhNum = New-GTCs2Crosshair
$xhNum.size = 1.5
$xhNum.gap = -3.5
Assert 'cvar line writes invariant numbers' `
    ((Get-GTCs2XhCvarLine -C $xhNum) -match 'cl_crosshairsize 1\.5;' -and
    (Get-GTCs2XhCvarLine -C $xhNum) -match 'cl_crosshairgap -3\.5;') ''

# The block has to survive a round trip, or the list would go empty every
# time the app is reopened.
$xhOne = @{ Name = 'long range'; Key = 'kp_end'; Code = 'CSGO-Cn37R-YE7vo-pLCAL-aURmZ-z6zkG'; C = (New-GTCs2Crosshair) }
$xhTwo = @{ Name = 'close'; Key = 'mouse4'; Code = ''; C = $xhNum }
$xhCfg = Set-GTCs2XhBlock -Text "// mine`r`nfps_max 400`r`n" -Crosshairs @($xhOne, $xhTwo)
$xhBack = @(Get-GTCs2XhFromCfg $xhCfg)
Assert 'block round trips both crosshairs' ($xhBack.Count -eq 2) "$($xhBack.Count) read back"
Assert 'block keeps names, keys and codes' (
    $xhBack[0].Name -eq 'long range' -and $xhBack[0].Key -eq 'kp_end' -and
    $xhBack[0].Code -eq 'CSGO-Cn37R-YE7vo-pLCAL-aURmZ-z6zkG' -and
    $xhBack[1].Key -eq 'mouse4' -and $xhBack[1].C.size -eq 1.5) ''
Assert 'the rest of the file is untouched' ($xhCfg -match '(?m)^fps_max 400') ''
Assert 'rewriting the block does not stack them' (
    (Set-GTCs2XhBlock -Text $xhCfg -Crosshairs @($xhOne, $xhTwo)) -eq $xhCfg) ''
Assert 'deleting the last one removes the block' (
    (Set-GTCs2XhBlock -Text $xhCfg -Crosshairs @()) -notmatch 'Crosshairs \(GameTune\)') ''

Write-Host "`n== derived values ==" -ForegroundColor Cyan
Write-Host "  fortnite differs: $(Get-GTFortnitePresetDiff -Text $script:S.Fn.Text)" -ForegroundColor DarkGray
Write-Host "  epic app id:      $($script:S.Fortnite.AppId)" -ForegroundColor DarkGray
Write-Host "  dx11 flag on:     $(Test-GTFnDx11 -Fortnite $script:S.Fortnite)" -ForegroundColor DarkGray
Write-Host "  launch string: $($script:S.LaunchString)" -ForegroundColor DarkGray
Write-Host "  video differs: $($script:S.Video.Differs)" -ForegroundColor DarkGray
Write-Host "  latency mode:  $(Get-GTApexLatencyMode -SettingsText $script:S.SettingsText -Vendor $script:S.Machine.GpuVendor)" -ForegroundColor DarkGray

Write-Host "`n== frame rate cap ==" -ForegroundColor Cyan
# Only the whole number is editable; the fraction Fortnite wrote is carried over.
Assert 'field shows the whole number only' ((Get-GTFnWholePart '160.000000') -eq '160') ''
Assert 'integer key is left alone' ((Get-GTFnWholePart '120') -eq '120') ''
Assert 'junk is rejected' ((Get-GTFnWholePart 'abc') -notmatch '^\d+$') ''
Assert 'a typed decimal is ignored' ((Get-GTFnWholePart '240.5') -eq '240') ''

Write-Host "`n== backups untouched ==" -ForegroundColor Cyan
Assert 'no files written during render' ((Get-GTBackupCount) -eq 0) "$(Get-GTBackupCount) backups"

Write-Host "`n$pass passed, $fail failed" -ForegroundColor $(if ($fail) { 'Red' } else { 'Green' })
if ($fail) { exit 1 }
