<#
    Renders the app's pages to PNG files using WPF's own compositor.
    Nothing is shown on screen and nothing is written to game configs.

    Usage:  .\Test-Render.ps1 [-OutDir <path>]
#>

param([string]$OutDir)

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $OutDir) { $OutDir = Join-Path $here 'render' }
[void](New-Item -ItemType Directory -Path $OutDir -Force)

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Drawing, System.Xaml
foreach ($f in (Get-ChildItem (Join-Path $here 'src') -Filter '*.ps1' | Sort-Object Name)) { . $f.FullName }

$W = 1180; $H = 820

$reader = New-Object System.Xml.XmlNodeReader ([xml]$script:GTXaml)
$win = [System.Windows.Markup.XamlReader]::Load($reader)
$script:U.Win = $win
foreach ($n in @('BrandLogo', 'NavGames', 'NavApps', 'HeaderBar', 'BackBtn', 'HeadIcon', 'HeadTitle',
        'HeadSub', 'MinBtn', 'CloseBtn', 'TabBar', 'PageScroll', 'PageHost',
        'StatusGlyph', 'StatusText', 'RevertBtn')) {
    $script:U[$n] = $win.FindName($n)
}
$logo = Get-GTBrandLogo
if ($logo) { $script:U.BrandLogo.Source = $logo }

$script:S.Machine = Get-GTMachine
Initialize-GTGames -Machine $script:S.Machine
Initialize-GTApexState
Initialize-GTFortniteState
Initialize-GTCs2State
$script:S.Ready = $true

# Render the window's content off screen at a fixed size.
$root = $win.Content
$win.Content = $null
$host_ = New-Object System.Windows.Controls.Border
$host_.Width = $W
$host_.Height = $H
$host_.Background = (Get-GTBrush '#FF0A0A0A')
$host_.Child = $root

function Save-Page {
    param([string]$Name, [scriptblock]$Build, [int]$Tall = 0)

    & $Build
    $height = if ($Tall -gt 0) { $Tall } else { $H }
    $host_.Height = $height

    $host_.Measure((New-Object System.Windows.Size($W, $height)))
    $host_.Arrange((New-Object System.Windows.Rect(0, 0, $W, $height)))
    $host_.UpdateLayout()
    # Let bindings and the scroll viewer settle.
    $host_.Dispatcher.Invoke([Action] {}, [System.Windows.Threading.DispatcherPriority]::Loaded)
    $host_.UpdateLayout()

    $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap(
        $W, $height, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
    $rtb.Render($host_)

    $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
    $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
    $path = Join-Path $OutDir "$Name.png"
    $fs = [System.IO.File]::Open($path, 'Create')
    try { $enc.Save($fs) } finally { $fs.Close(); $fs.Dispose() }
    Write-Host "  $Name.png  ($W x $height)" -ForegroundColor DarkGray
}

Write-Host 'rendering:' -ForegroundColor Cyan
Save-Page 'games' { Show-GTGames }
Save-Page 'apps' { Show-GTApps }
$script:S.Tab = 'video'; Save-Page 'apex-video' { Show-GTApex } 1500
$script:S.Tab = 'autoexec'; Save-Page 'apex-autoexec' { Show-GTApexTab } 1100
$script:S.Tab = 'gameplay'; Save-Page 'apex-gameplay' { Show-GTApexTab } 1700
$script:S.Tab = 'launch'; Save-Page 'apex-launch' { Show-GTApexTab } 1700
Save-Page 'fortnite' { Show-GTFortnite } 1500
$script:S.FnOpen = @{ 'Quality' = $true; 'Audio' = $true }
Save-Page 'fortnite-open' { Show-GTFortnitePage } 2100
$script:S.Cs2Tab = 'video'; Save-Page 'cs2-video' { Show-GTCs2 } 1500
$script:S.Cs2Open = @{}
foreach ($g in $script:GTCs2VideoGroups) { $script:S.Cs2Open[$g.Name] = $true }
Save-Page 'cs2-video-open' { Show-GTCs2Tab } 2400
$script:S.Cs2Tab = 'autoexec'; Save-Page 'cs2-autoexec' { Show-GTCs2 } 1400

# One in the list, so the bars and the emitted block are in the picture.
$script:S.Cs2Tab = 'crosshair'
$script:S.Cs2Xh.Draft.Code = 'CSGO-Cn37R-YE7vo-pLCAL-aURmZ-z6zkG'
[void](Set-GTCs2XhFromCode -Crosshair $script:S.Cs2Xh.Draft.C -Code $script:S.Cs2Xh.Draft.Code)
$script:S.Cs2Xh.Draft.Name = 'long range'
$script:S.Cs2Xh.Draft.Key = 'kp_end'
if ($script:S.Cs2Xh.List.Count -eq 0) {
    $seed = New-GTCs2Crosshair
    [void](Set-GTCs2XhFromCode -Crosshair $seed -Code 'CSGO-ZrEjo-yASEP-OAdce-Sf44w-rhK5O')
    [void]$script:S.Cs2Xh.List.Add(@{ Name = 'spray'; Key = 'mouse4'
            Code = 'CSGO-ZrEjo-yASEP-OAdce-Sf44w-rhK5O'; C = $seed
        })
}
Save-Page 'cs2-crosshair' { Show-GTCs2 } 1700
$script:S.Cs2Tab = 'launch'; Save-Page 'cs2-launch' { Show-GTCs2 } 1500
Write-Host "done -> $OutDir" -ForegroundColor Green
