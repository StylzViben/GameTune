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
Write-Host "done -> $OutDir" -ForegroundColor Green
