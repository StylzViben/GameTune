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
Assert 'apex located' ($null -ne $script:S.Apex) ''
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

Write-Host "`n== derived values ==" -ForegroundColor Cyan
Write-Host "  launch string: $($script:S.LaunchString)" -ForegroundColor DarkGray
Write-Host "  video differs: $($script:S.Video.Differs)" -ForegroundColor DarkGray
Write-Host "  latency mode:  $(Get-GTApexLatencyMode -SettingsText $script:S.SettingsText -Vendor $script:S.Machine.GpuVendor)" -ForegroundColor DarkGray

Write-Host "`n== backups untouched ==" -ForegroundColor Cyan
Assert 'no files written during render' ((Get-GTBackupCount) -eq 0) "$(Get-GTBackupCount) backups"

Write-Host "`n$pass passed, $fail failed" -ForegroundColor $(if ($fail) { 'Red' } else { 'Green' })
if ($fail) { exit 1 }
