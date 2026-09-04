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

    # CS2. The library sweep is already paid for above, so it is handed in
    # rather than run a second time.
    $cs2 = Get-GTCs2 -Machine $Machine -SteamRoot $steam -Libraries $libs
    $script:S.Cs2 = $cs2
    if ($cs2) {
        $g = $script:GTGames | Where-Object { $_.Id -eq 'cs2' }
        $g.Found = $true
        $g.Path = $cs2.Exe
        $g.Icon = Get-GTExeIcon -Path $cs2.Exe
        $script:S.Cs2Icon = $g.Icon
    }

    # Fortnite, through Epic
    $fort = Get-GTFortnite
    $script:S.Fortnite = $fort
    if ($fort) {
        $g = $script:GTGames | Where-Object { $_.Id -eq 'fortnite' }
        $g.Found = $true
        $g.Path = $fort.Exe
        $g.Icon = Get-GTExeIcon -Path $fort.Exe
        $script:S.FortniteIcon = $g.Icon
    }
}

function Initialize-GTFortniteState {
    $fort = $script:S.Fortnite
    $script:S.Fn = $null
    if (-not $fort) { return }

    $script:S.Fn = Get-GTFortniteState -Fortnite $fort
    # Snapshot of what was on disk when the app opened, so a revert has
    # something to compare against.
    if ($script:S.Fn) { $script:S.FnText0 = $script:S.Fn.Text }
}

function Initialize-GTCs2State {
    $cs2 = $script:S.Cs2
    $script:S.Cs2Video = $null
    $script:S.Cs2Boot = $null
    $script:S.Cs2CfgText = ''
    $script:S.Cs2CfgText0 = ''
    $script:S.Cs2Launch = $null
    $script:S.Cs2LaunchUser = $null
    if (-not $cs2) { return }

    $script:S.Cs2Video = Get-GTCs2VideoState -Cs2 $cs2

    <#
        boot.vcfg carries the CPU cores usage preference. It is the same
        KeyValues shape as cs2_video.txt with a different root, so the same
        engine reads it. $null when CS2 has never written one, which is how
        the page knows not to show a card for it.
    #>
    $script:S.Cs2Boot = $null
    if ($cs2.BootPath -and (Test-Path -LiteralPath $cs2.BootPath -PathType Leaf)) {
        $script:S.Cs2Boot = Read-GTVideoConfig -Path $cs2.BootPath
    }

    $script:S.Cs2CfgText = Read-GTText $cs2.AutoexecPath
    if ($null -eq $script:S.Cs2CfgText) { $script:S.Cs2CfgText = '' }
    # Snapshot of what was on disk when the app opened, so the editor can
    # say whether it has unsaved edits and offer to discard them.
    $script:S.Cs2CfgText0 = $script:S.Cs2CfgText

    <#
        The crosshair list is read back out of the autoexec rather than kept
        somewhere of our own, so the page and the file can never disagree
        about what is bound.
    #>
    $script:S.Cs2Xh = @{
        Draft = @{ Name = ''; Key = ''; Code = ''; C = (New-GTCs2Crosshair) }
        List  = (New-Object System.Collections.ArrayList)
    }
    foreach ($x in (Get-GTCs2XhFromCfg $script:S.Cs2CfgText)) { [void]$script:S.Cs2Xh.List.Add($x) }

    <#
        Launch options, for the renderer card and for the fps_max warning.
        $null means Steam has no block for CS2 yet, which is a different
        thing from a block with nothing in it.
    #>
    if ($cs2.Users -and $cs2.Users.Count) {
        $u = Get-GTSteamUserForApp -Users @($cs2.Users) -AppId $script:GTCs2AppId
        if ($u) {
            $script:S.Cs2LaunchUser = $u
            $t = Read-GTText $u.LocalConfig
            if ($t) { $script:S.Cs2Launch = Get-GTSteamLaunchOptions -Text $t -AppId $script:GTCs2AppId }
        }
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
                Initialize-GTFortniteState
                Initialize-GTCs2State
                Set-GTStatus "Reverted $n file$(if($n -ne 1){'s'}) from backup." good
                switch ($script:S.Page) {
                    'apex' { Show-GTApexTab }
                    'fortnite' { Show-GTFortnitePage }
                    'cs2' { Show-GTCs2Tab }
                    default { Show-GTGames }
                }
            }
            Update-GTRevertButton
        })

    # --- discovery ---
    Set-GTStatus 'Looking for installed games...' info
    $script:S.Machine = Get-GTMachine
    $script:GT.Machine = $script:S.Machine
    Initialize-GTGames -Machine $script:S.Machine
    Initialize-GTApexState
    Initialize-GTFortniteState
    Initialize-GTCs2State

    $script:S.Ready = $true
    Show-GTGames
    Update-GTRevertButton

    # The config update check runs when the Autoexec tab is first opened,
    # not at launch: it is only relevant once someone is looking at the cfg.
    $win.Add_Closed({ Stop-GTUpdateCheck })

    [void]$win.ShowDialog()
}
