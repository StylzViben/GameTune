#requires -Version 5.1
<#
    GameTune - entry point.
#>

function Initialize-GTGames {
    <#
        Finds each supported game and extracts its real icon.
        Every game is optional; a missing one is shown as not installed.
    #>
    param($Machine)

    $steam = Get-GTSteamRoot
    $libs = @()
    if ($steam) { $libs = Get-GTSteamLibraries -SteamRoot $steam }

    foreach ($g in $script:GTGames) {
        $g.Found = $false
        $g.Icon = $null
        $g.Path = $null
    }

    # Apex
    $apex = Get-GTApex -Machine $Machine
    $script:S.Apex = $apex
    if ($apex) {
        $g = $script:GTGames | Where-Object { $_.Id -eq 'apex' }
        $g.Found = $true
        $g.Path = $apex.Exe
        $g.Icon = Get-GTExeIcon -Path $apex.Exe
        $script:S.ApexIcon = $g.Icon
    }

    # CS2
    $cs = @(Get-GTSteamApp -AppId '730' -ExeRelative 'game\bin\win64\cs2.exe' -Libraries $libs)
    if ($cs.Count) {
        $g = $script:GTGames | Where-Object { $_.Id -eq 'cs2' }
        $g.Found = $true
        $g.Path = $cs[0].Exe
        $g.Icon = Get-GTExeIcon -Path $cs[0].Exe
    }

    # Fortnite, through Epic
    $fnRel = 'FortniteGame\Binaries\Win64\FortniteClient-Win64-Shipping.exe'
    foreach ($e in (Get-GTEpicApps)) {
        if ($e.DisplayName -notmatch 'Fortnite') { continue }
        $exe = Join-Path $e.Root $fnRel
        if (-not (Test-Path -LiteralPath $exe)) { continue }
        $g = $script:GTGames | Where-Object { $_.Id -eq 'fortnite' }
        $g.Found = $true
        $g.Path = $exe
        $g.Icon = Get-GTExeIcon -Path $exe
        break
    }
}

function Initialize-GTApexState {
    $apex = $script:S.Apex
    if (-not $apex) { return }

    $script:S.CfgText = Read-GTText $apex.AutoexecPath
    if ($null -eq $script:S.CfgText) { $script:S.CfgText = '' }

    $script:S.SettingsText = $null
    if ($apex.SettingsPath) { $script:S.SettingsText = Read-GTText $apex.SettingsPath }

    $script:S.ProfileText = $null
    if ($apex.ProfilePath) { $script:S.ProfileText = Read-GTText $apex.ProfilePath }

    # Snapshots of what was on disk when the app opened. The gameplay tab
    # compares against these to show what a value used to be.
    $script:S.CfgText0 = $script:S.CfgText
    $script:S.SettingsText0 = $script:S.SettingsText
    $script:S.ProfileText0 = $script:S.ProfileText
    $script:S.CfgInstalled = (Test-Path -LiteralPath $apex.AutoexecPath)

    $script:S.Video = Get-GTApexVideoState -Apex $apex

    $script:S.Launch = @{}
    foreach ($l in $script:GTApexLaunch) { $script:S.Launch[$l.Id] = $l.On }
    $script:S.VsyncOff = $true
    $script:S.ThreadFlag = Get-GTApexThreadFlag $script:S.Machine.Cores

    $script:S.Remote = @{ Latest = $null; Status = 'idle'; Text = $null }
}

function Get-GTBrandLogo {
    <#
        The compiler inlines the logo as base64. When running from source
        it falls back to the file on disk, and to nothing if neither is
        available, since the logo is decoration rather than function.
    #>
    if ($script:GTLogoB64) {
        try {
            $bytes = [Convert]::FromBase64String($script:GTLogoB64)
            $bmp = New-Object System.Windows.Media.Imaging.BitmapImage
            $bmp.BeginInit()
            $bmp.StreamSource = New-Object System.IO.MemoryStream(, $bytes)
            $bmp.CacheOption = 'OnLoad'
            $bmp.EndInit()
            $bmp.Freeze()
            return $bmp
        } catch {
            Write-GTLog "Logo decode failed: $($_.Exception.Message)" warn
        }
    }
    return $null
}

function Start-GameTune {
    <#
        WPF can only run on a single-threaded apartment. Windows PowerShell
        is STA already, but PowerShell 7 starts MTA, where creating the
        window throws something unreadable. Say so plainly instead.
    #>
    if ([System.Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') {
        Write-Host ''
        Write-Host '  GameTune needs a single-threaded apartment to show its window.' -ForegroundColor Yellow
        Write-Host '  This session is MTA, which PowerShell 7 uses by default.' -ForegroundColor Yellow
        Write-Host ''
        Write-Host '  Run it from Windows PowerShell, or start PowerShell 7 with -STA:' -ForegroundColor Gray
        Write-Host '    pwsh -STA' -ForegroundColor White
        Write-Host ''
        return
    }

    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Drawing, System.Xaml

    # --- window ---
    $reader = New-Object System.Xml.XmlNodeReader ([xml]$script:GTXaml)
    $win = [System.Windows.Markup.XamlReader]::Load($reader)
    $script:U.Win = $win

    foreach ($n in @('BrandLogo', 'NavGames', 'NavApps', 'HeaderBar', 'BackBtn',
            'HeadIcon', 'HeadTitle', 'HeadSub', 'MinBtn', 'CloseBtn', 'TabBar', 'PageScroll',
            'PageHost', 'StatusGlyph', 'StatusText', 'RevertBtn')) {
        $script:U[$n] = $win.FindName($n)
    }

    $logo = Get-GTBrandLogo
    if ($logo) { $script:U.BrandLogo.Source = $logo }

    # --- chrome ---
    $script:U.HeaderBar.Add_MouseLeftButtonDown({
            param($s, $e)
            if ($e.ButtonState -eq 'Pressed') { $script:U.Win.DragMove() }
        })
    $script:U.MinBtn.Add_Click({ $script:U.Win.WindowState = 'Minimized' })
    $script:U.CloseBtn.Add_Click({ $script:U.Win.Close() })

    # Navigating home cannot go through IsChecked: NavGames is still the
    # checked item while a game page is open, so setting it true again
    # raises no event. Show the page directly instead.
    $script:U.BackBtn.Add_Click({
            $script:U.NavGames.IsChecked = $true
            Show-GTGames
        })
    $script:U.NavGames.Add_Click({ if ($script:S.Ready) { Show-GTGames } })
    $script:U.NavApps.Add_Click({ if ($script:S.Ready) { Show-GTApps } })

    $script:U.RevertBtn.Add_Click({
            $n = Restore-GTAll
            if ($n -gt 0) {
                Initialize-GTApexState
                Set-GTStatus "Reverted $n file$(if($n -ne 1){'s'}) from backup." good
                if ($script:S.Page -eq 'apex') { Show-GTApexTab } else { Show-GTGames }
            }
            Update-GTRevertButton
        })

    # --- discovery ---
    Set-GTStatus 'Looking for installed games...' info
    $script:S.Machine = Get-GTMachine
    $script:GT.Machine = $script:S.Machine
    Initialize-GTGames -Machine $script:S.Machine
    Initialize-GTApexState

    $script:S.Ready = $true
    Show-GTGames
    Update-GTRevertButton

    # The config update check runs when the Autoexec tab is first opened,
    # not at launch: it is only relevant once someone is looking at the cfg.
    $win.Add_Closed({ Stop-GTUpdateCheck })

    [void]$win.ShowDialog()
}
