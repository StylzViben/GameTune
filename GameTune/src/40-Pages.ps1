#requires -Version 5.1
<#
    GameTune - pages.

    The games grid, the Apps placeholder, and the four Apex tabs.
#>

# ------------------------------------------------------------- registry --
# Everything except Apex is listed but not yet mapped. The grid still
# shows a real extracted icon for them so the shape of the app is honest.
$script:GTGames = @(
    @{ Id = 'apex'; Name = 'Apex Legends'; Mapped = $true
        Exe = 'r5apex_dx12.exe'
    }
    @{ Id = 'fortnite'; Name = 'Fortnite'; Mapped = $false
        Exe = 'FortniteClient-Win64-Shipping.exe'
    }
    @{ Id = 'cs2'; Name = 'Counter-Strike 2'; Mapped = $false
        Exe = 'cs2.exe'
    }
)

function Clear-GTPage {
    $script:U.PageHost.Children.Clear()
}

function Add-GTPage {
    param($Element)
    if ($null -ne $Element) { [void]$script:U.PageHost.Children.Add($Element) }
}

function Set-GTHeader {
    param([string]$Title, [string]$Sub, $Icon, [bool]$Back = $false)
    $script:U.HeadTitle.Text = $Title
    $script:U.HeadSub.Text = [string]$Sub
    $script:U.HeadSub.Visibility = $(if ($Sub) { 'Visible' } else { 'Collapsed' })
    if ($Icon) {
        $script:U.HeadIcon.Source = $Icon
        $script:U.HeadIcon.Visibility = 'Visible'
    } else {
        $script:U.HeadIcon.Visibility = 'Collapsed'
    }
    $script:U.BackBtn.Visibility = $(if ($Back) { 'Visible' } else { 'Collapsed' })
}

# ---------------------------------------------------------- games grid --
function New-GTGameCard {
    param($Game)

    $b = New-Object System.Windows.Controls.Border
    $b.Background = Get-GTBrush $script:GTC.Card
    $b.BorderBrush = Get-GTBrush $script:GTC.Border
    $b.BorderThickness = New-Object System.Windows.Thickness(1)
    $b.CornerRadius = New-Object System.Windows.CornerRadius(10)
    $b.Padding = New-Object System.Windows.Thickness(18)
    $b.Margin = New-Object System.Windows.Thickness(0, 0, 12, 12)
    $b.Width = 210
    $b.Cursor = 'Hand'

    $sp = New-Object System.Windows.Controls.StackPanel

    if ($Game.Icon) {
        $img = New-Object System.Windows.Controls.Image
        $img.Source = $Game.Icon
        $img.Width = 64; $img.Height = 64
        $img.HorizontalAlignment = 'Left'
        [System.Windows.Media.RenderOptions]::SetBitmapScalingMode($img, 'HighQuality')
        [void]$sp.Children.Add($img)
    } else {
        $ph = New-Object System.Windows.Controls.Border
        $ph.Width = 64; $ph.Height = 64
        $ph.CornerRadius = New-Object System.Windows.CornerRadius(9)
        $ph.Background = Get-GTBrush '#FF1F1F1F'
        $ph.HorizontalAlignment = 'Left'
        $letter = New-Object System.Windows.Controls.TextBlock
        $letter.Text = $Game.Name.Substring(0, 1)
        $letter.FontSize = 26
        $letter.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
        $letter.Foreground = Get-GTBrush $script:GTC.Dim
        $letter.HorizontalAlignment = 'Center'
        $letter.VerticalAlignment = 'Center'
        $ph.Child = $letter
        [void]$sp.Children.Add($ph)
    }

    $n = New-GTText $Game.Name 'Ttl'
    $n.Margin = '0,14,0,0'
    $n.FontSize = 15
    [void]$sp.Children.Add($n)

    $status = if (-not $Game.Found) { 'Not installed' }
    elseif (-not $Game.Mapped) { 'Not mapped yet' }
    else { 'Ready' }
    $col = if (-not $Game.Found) { $script:GTC.Dim }
    elseif (-not $Game.Mapped) { $script:GTC.Sub }
    else { $script:GTC.Good }

    $s = New-GTText $status 'Desc' $col
    [void]$sp.Children.Add($s)

    $b.Child = $sp

    # Brushes are resolved here and captured as locals; a closure cannot
    # read $script: variables.
    $hoverBrush = Get-GTBrush $script:GTC.Hover
    $restBrush = Get-GTBrush $script:GTC.Card
    $b.Add_MouseEnter({ param($sn, $e) $sn.Background = $hoverBrush }.GetNewClosure())
    $b.Add_MouseLeave({ param($sn, $e) $sn.Background = $restBrush }.GetNewClosure())

    $g = $Game
    $b.Add_MouseLeftButtonUp({
            param($sn, $e)
            if (-not $g.Found) {
                Set-GTStatus "$($g.Name) is not installed on this PC." warn
                return
            }
            if (-not $g.Mapped) {
                Set-GTStatus "$($g.Name) has no tweaks mapped yet." info
                return
            }
            Show-GTApex
        }.GetNewClosure())

    return $b
}

function Show-GTGames {
    $script:S.Page = 'games'
    Clear-GTStatus
    $script:U.TabBar.Visibility = 'Collapsed'
    Set-GTHeader -Title 'Games' -Sub '' -Icon $null -Back $false
    Clear-GTPage

    $wp = New-Object System.Windows.Controls.WrapPanel
    $wp.Margin = '0,4,0,0'
    foreach ($g in $script:GTGames) {
        [void]$wp.Children.Add((New-GTGameCard $g))
    }
    Add-GTPage $wp
}

function Show-GTApps {
    $script:S.Page = 'apps'
    Clear-GTStatus
    $script:U.TabBar.Visibility = 'Collapsed'
    Set-GTHeader -Title 'Apps' -Sub '' -Icon $null -Back $false
    Clear-GTPage

    $b = New-Object System.Windows.Controls.Border
    $b.Style = $script:U.Win.FindResource('Card')
    $sp = New-Object System.Windows.Controls.StackPanel
    [void]$sp.Children.Add((New-GTText 'Nothing here yet' 'Ttl'))
    [void]$sp.Children.Add((New-GTText 'Debloating and settings for individual apps. Coming after the games.' 'Desc'))
    $b.Child = $sp
    Add-GTPage $b
}

# ------------------------------------------------------------ apex page --
function Show-GTApex {
    $script:S.Page = 'apex'
    $apex = $script:S.Apex
    Set-GTHeader -Title 'Apex Legends' -Sub (Get-GTRealPath $apex.Exe) -Icon $script:S.ApexIcon -Back $true

    # Build the tab strip once.
    $script:U.TabBar.Children.Clear()
    $script:U.TabBar.Visibility = 'Visible'
    $tabs = @(
        @{ Id = 'video'; L = 'Video settings' }
        @{ Id = 'autoexec'; L = 'Autoexec' }
        @{ Id = 'gameplay'; L = 'Gameplay' }
        @{ Id = 'launch'; L = 'Launch options' }
    )
    if (-not $script:S.Tab) { $script:S.Tab = 'video' }

    foreach ($t in $tabs) {
        $rb = New-Object System.Windows.Controls.RadioButton
        $rb.Style = $script:U.Win.FindResource('Tab')
        $rb.GroupName = 'apextabs'
        $rb.Content = $t.L
        $rb.Tag = $t.Id
        if ($t.Id -eq $script:S.Tab) { $rb.IsChecked = $true }
        # No closure: this handler needs $script: scope and only reads the
        # tab id off the sender, so it captures nothing.
        $rb.Add_Checked({
                param($sn, $e)
                $script:S.Tab = $sn.Tag
                Show-GTApexTab
            })
        [void]$script:U.TabBar.Children.Add($rb)
    }

    Show-GTApexTab
}

function Show-GTApexTab {
    <#
        Rebuilds the current tab.

        Almost every control redraws the page after it writes, so the
        scroll position has to survive: jumping to the top on each change
        would throw you back to the start of the list every time you set a
        value. Only an actual tab change starts at the top.
    #>
    $sameTab = ($script:S.LastTab -eq $script:S.Tab)
    $script:S.PendingScroll = if ($sameTab) { $script:U.PageScroll.VerticalOffset } else { 0.0 }

    Clear-GTPage
    Clear-GTStatus
    switch ($script:S.Tab) {
        'video' { Show-GTApexVideo }
        'autoexec' { Show-GTApexAutoexec }
        'gameplay' { Show-GTApexGameplay }
        'launch' { Show-GTApexLaunch }
    }
    $script:S.LastTab = $script:S.Tab

    # Restore once the new content has been laid out; before that the
    # scrollable height is still zero and the offset would be clamped away.
    $script:U.PageScroll.Dispatcher.BeginInvoke(
        [System.Windows.Threading.DispatcherPriority]::Loaded,
        [action] { $script:U.PageScroll.ScrollToVerticalOffset([double]$script:S.PendingScroll) }) | Out-Null
}

function Test-GTApexWritable {
    <# Blocks writes while the game is running; it would lose them on exit. #>
    if (Test-GTApexRunning) {
        Set-GTStatus 'Apex is running. Close it before changing settings.' warn
        return $false
    }
    return $true
}

# --- writes ---------------------------------------------------------------
function Save-GTApexCfg {
    Invoke-GTSafe {
        Save-GTFileWithBackup -Key 'apex.autoexec' -Path $script:S.Apex.AutoexecPath -Text $script:S.CfgText
    } 'autoexec.cfg saved.'
}

function Save-GTApexSettings {
    Invoke-GTSafe {
        Save-GTFileWithBackup -Key 'apex.settings' -Path $script:S.Apex.SettingsPath -Text $script:S.SettingsText
    } 'settings.cfg saved.'
}

function Save-GTApexProfile {
    Invoke-GTSafe {
        Save-GTFileWithBackup -Key 'apex.profile' -Path $script:S.Apex.ProfilePath -Text $script:S.ProfileText
    } 'profile.cfg saved.'
}

function Save-GTApexVideo {
    $vs = $script:S.Video
    $text = ConvertTo-GTVideoConfig $vs.Table $vs.Shape
    Invoke-GTSafe {
        $wasRo = Test-GTReadOnly -Path $vs.Path
        if ($wasRo) { [void](Set-GTReadOnly -Path $vs.Path -ReadOnly $false) }
        Save-GTFileWithBackup -Key 'apex.video' -Path $vs.Path -Text $text
        if ($wasRo) { [void](Set-GTReadOnly -Path $vs.Path -ReadOnly $true) }
        $script:S.Video.Text = $text
    } 'videoconfig.txt saved.'
}

function Sync-GTApexCfgValue {
    <#
        autoexec.cfg is the last thing Apex reads, so whatever it sets wins
        over videoconfig.txt and settings.cfg. Any value we change in one
        of those files therefore has to be carried into the cfg as well, or
        the change looks applied and does nothing.

        Only keys the cfg already carries are updated. Adding every setting
        to someone's hand-written config would be a bigger change than they
        asked for; -Add is passed where persistence demands it.
    #>
    param(
        [Parameter(Mandatory)][string]$Key,      # bare cvar, no "setting." prefix
        [Parameter(Mandatory)][string]$Value,
        [string]$Section = 'Performance',
        [string]$Comment,
        [switch]$Add
    )

    $present = Test-GTCvar -Text $script:S.CfgText -Key $Key
    if (-not $present -and -not $Add) { return $false }
    if ((Get-GTCvar -Text $script:S.CfgText -Key $Key) -eq $Value) { return $false }

    $script:S.CfgText = Set-GTCvar -Text $script:S.CfgText -Key $Key -Value $Value `
        -AddUnder $Section -Comment $Comment
    Save-GTApexCfg
    $script:S.CfgText0 = $script:S.CfgText
    return $true
}

function Set-GTApexVideoKey {
    param([string]$Key, [string]$Value)
    if (-not (Test-GTApexWritable)) { return }
    if (-not $script:S.Video.Table.Contains($Key)) {
        Set-GTStatus "videoconfig.txt has no key $Key on this PC." warn
        return
    }
    $script:S.Video.Table[$Key] = $Value
    Save-GTApexVideo

    # Carry it into the cfg, which overrides videoconfig at load.
    $bare = $Key -replace '^setting\.', ''
    $label = if ($script:GTApexVideoMeta.ContainsKey($Key)) { $script:GTApexVideoMeta[$Key].L } else { $null }
    $alsoCfg = Sync-GTApexCfgValue -Key $bare -Value $Value -Comment $label

    Request-GTApexRefresh
    if ($alsoCfg) { Set-GTStatus 'Set in videoconfig.txt and autoexec.cfg.' good }
}

function Request-GTApexRefresh {
    <#
        Redraws the tab after the current event finishes. A dropdown that
        rebuilt the page from inside its own SelectionChanged would be
        destroying the control mid-event while its popup is still closing.
    #>
    $script:U.Win.Dispatcher.BeginInvoke(
        [System.Windows.Threading.DispatcherPriority]::Background,
        [action] { Show-GTApexTab }) | Out-Null
}

function Set-GTApexCfgKey {
    param([string]$Key, [string]$Value, [string]$Section = 'Performance', [string]$Comment)
    if (-not (Test-GTApexWritable)) { return }
    $script:S.CfgText = Set-GTCvar -Text $script:S.CfgText -Key $Key -Value $Value -AddUnder $Section -Comment $Comment
    Save-GTApexCfg
}

# --- tab 1: video ---------------------------------------------------------
function Show-GTApexVideo {
    $vs = $script:S.Video
    $m = $script:S.Machine

    if (-not $vs) {
        Add-GTPage (New-GTCard -Title 'videoconfig.txt not found' `
                -Desc 'Launch Apex once so it writes its video config, then reopen GameTune.')
        Set-GTStatus 'No videoconfig.txt yet.' warn
        return
    }

    Add-GTPage (New-GTSection 'Display')

    # resolution
    $resPanel = New-Object System.Windows.Controls.StackPanel
    $resPanel.Orientation = 'Horizontal'
    $resPanel.HorizontalAlignment = 'Right'
    $w = New-GTField -Value $vs.Table['setting.defaultres'] -Width 90 -OnCommit {
        param($v) Set-GTApexVideoKey 'setting.defaultres' $v
    }
    $x = New-GTText 'x' 'Desc'
    $x.Margin = '8,0,8,0'
    $x.VerticalAlignment = 'Center'
    $h = New-GTField -Value $vs.Table['setting.defaultresheight'] -Width 90 -OnCommit {
        param($v) Set-GTApexVideoKey 'setting.defaultresheight' $v
    }
    [void]$resPanel.Children.Add($w)
    [void]$resPanel.Children.Add($x)
    [void]$resPanel.Children.Add($h)

    $detected = "$($vs.Table['setting.last_display_width'])x$($vs.Table['setting.last_display_height'])"
    Add-GTPage (New-GTCard -Title 'Resolution' -Hint "setting.defaultres$($script:GTSep)monitor reports $detected" -Control $resPanel)

    # display mode
    $mode = if ($vs.Table['setting.fullscreen'] -eq '1') { 'fs' }
    elseif ($vs.Table['setting.nowindowborder'] -eq '1') { 'bl' } else { 'win' }
    $modePills = New-GTPills -Selected $mode -Options @(
        @{ V = 'fs'; L = 'Fullscreen' }, @{ V = 'bl'; L = 'Borderless' }, @{ V = 'win'; L = 'Windowed' }
    ) -OnChange {
        param($v)
        if (-not (Test-GTApexWritable)) { return }
        switch ($v) {
            'fs' { $script:S.Video.Table['setting.fullscreen'] = '1'; $script:S.Video.Table['setting.nowindowborder'] = '1' }
            'bl' { $script:S.Video.Table['setting.fullscreen'] = '0'; $script:S.Video.Table['setting.nowindowborder'] = '1' }
            'win' { $script:S.Video.Table['setting.fullscreen'] = '0'; $script:S.Video.Table['setting.nowindowborder'] = '0' }
        }
        Save-GTApexVideo
    }
    Add-GTPage (New-GTCard -Title 'Display mode' -Hint 'setting.fullscreen' -Control $modePills)

    # frame cap, lives in autoexec
    $fps = Get-GTCvar -Text $script:S.CfgText -Key 'fps_max'
    $fpsField = New-GTField -Value $fps -Width 110 -OnCommit {
        param($v) Set-GTApexCfgKey 'fps_max' $v 'Performance' 'Frame Cap'
    }
    Add-GTPage (New-GTCard -Title 'Frame rate cap' -Hint "fps_max$($script:GTSep)lives in autoexec.cfg" -Control $fpsField `
            -Message (New-GTMessage 'Cap at your refresh rate, or 3 below it if you run G-Sync. Higher caps also make movement harder on mouse and keyboard.' warn))

    Add-GTPage (New-GTSection 'GPU')

    $vramOpts = @()
    foreach ($v in $script:GTApexVram) { $vramOpts += @{ V = $v.V; L = $v.L; S = $v.V } }
    $vramPills = New-GTPills -Selected $vs.Table['setting.stream_memory'] -Options $vramOpts -OnChange {
        param($v) Set-GTApexVideoKey 'setting.stream_memory' $v
    }
    Add-GTPage (New-GTCard -Title 'VRAM budget' `
            -Desc '0 is potato graphics. Higher is lower input delay on mid and high end systems.' `
            -Hint "setting.stream_memory$($script:GTSep)detected $($m.VramGB) GB" -Control $vramPills)

    $picOpts = @()
    foreach ($p in 0..4) { $picOpts += @{ V = "$p"; L = "$p" } }
    $picPills = New-GTPills -Selected $vs.Table['setting.mat_picmip'] -Options $picOpts -OnChange {
        param($v) Set-GTApexVideoKey 'setting.mat_picmip' $v
    }
    Add-GTPage (New-GTCard -Title 'Texture detail' -Desc '0 is sharpest. Higher numbers blur textures to save VRAM.' `
            -Hint 'setting.mat_picmip' -Control $picPills)

    # latency: Reflex or Anti-Lag depending on the card that is fitted
    if ($script:GTApexLatency.ContainsKey($m.GpuVendor) -and $script:S.SettingsText) {
        $spec = $script:GTApexLatency[$m.GpuVendor]
        $cur = Get-GTApexLatencyMode -SettingsText $script:S.SettingsText -Vendor $m.GpuVendor
        if ($null -ne $cur) {
            $opts = @()
            foreach ($o in $spec.Options) { $opts += @{ V = $o.V; L = $o.L } }
            $pills = New-GTPills -Selected $cur -Options $opts -OnChange {
                param($v)
                if (-not (Test-GTApexWritable)) { return }
                $vendor = $script:S.Machine.GpuVendor
                $script:S.SettingsText = Set-GTApexLatencyMode -SettingsText $script:S.SettingsText `
                    -Vendor $vendor -Mode $v
                Save-GTApexSettings

                # settings.cfg is rewritten by Apex on exit, so these are
                # added to the cfg to survive it.
                $spec = $script:GTApexLatency[$vendor]
                $opt = $spec.Options | Where-Object { $_.V -eq $v } | Select-Object -First 1
                if ($opt) {
                    for ($i = 0; $i -lt $spec.Keys.Count; $i++) {
                        [void](Sync-GTApexCfgValue -Key $spec.Keys[$i] -Value $opt.Set[$i] `
                                -Comment $spec.Label -Add)
                    }
                }
            }
            $hints = @()
            foreach ($o in $spec.Options) { if ($o.Hint) { $hints += "$($o.L): $($o.Hint)" } }
            Add-GTPage (New-GTCard -Title $spec.Label -Desc ($hints -join $script:GTSep) `
                    -Hint (($spec.Keys -join $script:GTSep) + $script:GTSep + 'lives in settings.cfg') -Control $pills)
        }
    }

    # the optimiser
    Add-GTPage (New-GTSection 'Preset')

    $lockSwitch = New-GTSwitch -Checked $vs.ReadOnly -OnChange {
        param($on)
        Invoke-GTSafe {
            [void](Set-GTReadOnly -Path $script:S.Video.Path -ReadOnly $on)
            $script:S.Video.ReadOnly = $on
        } $(if ($on) { 'videoconfig.txt locked read-only.' } else { 'videoconfig.txt unlocked.' })
    }
    Add-GTPage (New-GTCard -Title 'Lock videoconfig.txt' `
            -Desc 'Apex rewrites this file every time it exits. Locking it makes the settings stick.' `
            -Control $lockSwitch)

    $applyBtn = New-GTButton -Text 'Optimize videoconfig.txt' -Style 'Accent' -OnClick {
        if (-not (Test-GTApexWritable)) { return }
        $n = Set-GTApexPreset -Table $script:S.Video.Table
        if ($n -eq 0) {
            Set-GTStatus 'Already matches the preset.' good
            return
        }
        Save-GTApexVideo

        # Anything the cfg also sets has to move with it, or the cfg would
        # put the old value straight back at load.
        $synced = 0
        foreach ($p in $script:GTApexPreset) {
            if ($p.ContainsKey('Keep') -and $p.Keep) { continue }
            if (-not $script:S.Video.Table.Contains($p.K)) { continue }
            $bare = $p.K -replace '^setting\.', ''
            if (Sync-GTApexCfgValue -Key $bare -Value $p.V) { $synced++ }
        }

        $msg = "$n setting$(if($n -ne 1){'s'}) changed in videoconfig.txt."
        if ($synced) { $msg += " $synced also updated in autoexec.cfg." }
        Set-GTStatus $msg good
        Show-GTApexTab
    }
    # Recomputed per render: editing anything in Fine tuning changes it.
    $differs = Get-GTApexPresetDiff -Table $vs.Table
    $msg = if ($differs -gt 0) {
        New-GTMessage "$differs setting$(if($differs -ne 1){'s differ'}else{' differs'}) from the preset." warn
    } else {
        New-GTMessage 'Matches the preset.' good
    }
    Add-GTPage (New-GTCard -Title 'Optimize videoconfig.txt' -Control $applyBtn -Message $msg `
            -Hint 'Resolution, VRAM, texture detail, display mode and gamma are left as you set them.')

    # --- conflicts -------------------------------------------------------
    # autoexec.cfg executes after videoconfig.txt is read, so where the two
    # disagree the cfg wins and the video value shown here is a fiction.
    $conflicts = @(Get-GTApexConflicts -Table $vs.Table -CfgText $script:S.CfgText)
    if ($conflicts.Count) {
        Add-GTPage (New-GTSection 'Conflicts')
        foreach ($c in $conflicts) {
            $key = $c.Bare
            $winner = $c.Cfg
            $useCfg = New-GTButton -Text 'Match the cfg' -OnClick {
                Set-GTApexVideoKey ('setting.' + $key) $winner
            }.GetNewClosure()
            Add-GTPage (New-GTCard -Title $c.Label `
                    -Desc "autoexec.cfg sets $($c.Cfg), videoconfig.txt has $($c.Video). The cfg wins." `
                    -Hint $c.Bare -Control $useCfg)
        }
    }

    # --- fine tuning -----------------------------------------------------
    Add-GTPage (New-GTSection 'Fine tuning')
    if (-not $script:S.VidOpen) { $script:S.VidOpen = @{} }

    foreach ($grp in $script:GTApexVideoGroups) {
        $gname = $grp.Name
        $present = @($grp.Keys | Where-Object { $vs.Table.Contains($_) })
        if ($present.Count -eq 0) { continue }

        $isOpen = [bool]$script:S.VidOpen[$gname]
        $openMap = $script:S.VidOpen
        Add-GTPage (New-GTGroupHeader -Text $gname -Note "$($present.Count) settings" -Open $isOpen -OnClick {
                $openMap[$gname] = -not $openMap[$gname]
                Show-GTApexTab
            }.GetNewClosure())

        if (-not $isOpen) { continue }

        foreach ($k in $present) {
            $meta = $script:GTApexVideoMeta[$k]
            $cur = [string]$vs.Table[$k]
            $vkey = $k

            if ($meta.ContainsKey('Opts') -and $meta.Opts) {
                $opts = @()
                foreach ($o in $meta.Opts) {
                    $lbl = $o
                    if ($meta.ContainsKey('Names') -and $meta.Names -and $meta.Names.ContainsKey($o)) { $lbl = $meta.Names[$o] }
                    $opts += @{ V = $o; L = "$lbl" }
                }
                # A value the game wrote that is not in our list still has to
                # be selectable, or opening the dropdown would silently change it.
                if ($meta.Opts -notcontains $cur) { $opts += @{ V = $cur; L = "$cur" } }

                $ctl = New-GTDropdown -Options $opts -Selected $cur -OnChange {
                    param($v) Set-GTApexVideoKey $vkey $v
                }.GetNewClosure()
            } else {
                $ctl = New-GTField -Value $cur -Width 130 -OnCommit {
                    param($v) Set-GTApexVideoKey $vkey $v
                }.GetNewClosure()
            }

            Add-GTPage (New-GTCard -Title $meta.L -Desc $meta.D -Hint $k -Control $ctl)
        }
    }

    if (Test-GTApexRunning) {
        Set-GTStatus 'Apex is running. Close it before changing settings.' warn
    } else {
        Clear-GTStatus
    }
}

# --- tab 2: autoexec ------------------------------------------------------
function Show-GTApexAutoexec {
    $apex = $script:S.Apex

    if (-not (Test-Path -LiteralPath $apex.AutoexecPath)) {
        $install = New-GTButton -Text 'Install autoexec.cfg' -Style 'Accent' -OnClick {
            Invoke-GTSafe {
                Save-GTFileWithBackup -Key 'apex.autoexec' -Path $script:S.Apex.AutoexecPath -Text $script:S.CfgText
            } 'autoexec.cfg installed.'
            $script:S.ShowBindsNotice = $true
            Show-GTApexTab
        }
        Add-GTPage (New-GTCard -Title 'No autoexec.cfg yet' `
                -Desc "It will be written to $($apex.AutoexecPath)" -Control $install)
    }

    # Shown once, after the config is first written, because it rebinds
    # keys and finding that out mid match is not the way to learn it.
    if ($script:S.ShowBindsNotice -and -not (Get-GTState 'bindsNoticeDismissed' $false)) {
        Add-GTPage (New-GTApexBindsNotice)
    }

    # Check GitHub the first time this tab is opened. It runs on its own
    # runspace and says nothing unless there is actually a newer config,
    # so an up to date or offline machine sees no notice at all.
    $r = $script:S.Remote
    if ($r.Status -eq 'idle') { Start-GTApexUpdateCheck }

    if ($r.Status -eq 'update' -and $r.Text) {
        $local = Get-GTCfgVersion $script:S.CfgText
        $updateBtn = New-GTButton -Text "Update to $($r.Latest)" -Style 'Accent' -OnClick {
            if (-not (Test-GTApexWritable)) { return }
            $script:S.CfgText = $script:S.Remote.Text
            Save-GTApexCfg
            $script:S.CfgText0 = $script:S.CfgText
            $script:S.Remote.Status = 'current'
            $script:S.ShowBindsNotice = $true
            Show-GTApexTab
        }
        Add-GTPage (New-GTCard -Title 'A newer config is available' `
                -Desc "You have $local. $($r.Latest) is published on GitHub." `
                -Hint "github.com/$($script:GTApexRepo)" -Control $updateBtn)
    }

    # --- the file itself -------------------------------------------------
    $lineCount = ($script:S.CfgText -split "\r?\n").Count
    $cvarCount = (Get-GTCvarAll $script:S.CfgText).Count
    $installed = Test-Path -LiteralPath $apex.AutoexecPath
    $dirty = ($script:S.CfgText -cne $script:S.CfgText0)

    $chips = @()
    $chips += (New-GTChip $(if ($installed) { 'Installed' } else { 'Not installed' }) $(if ($installed) { 'on' } else { 'ghost' }))
    if ($dirty) { $chips += (New-GTChip 'Unsaved' 'pend') }

    $importBtn = New-GTButton -Text 'Import file...' -OnClick { Import-GTApexCfgFile }
    $discardBtn = New-GTButton -Text 'Discard edits' -Enabled $dirty -OnClick {
        $script:S.CfgText = $script:S.CfgText0
        Show-GTApexTab
        Set-GTStatus 'Edits discarded.' info
    }
    $installBtn = New-GTButton -Text $(if ($installed) { 'Reinstall' } else { 'Install to cfg folder' }) -Style 'Accent' -OnClick {
        if (-not (Test-GTApexWritable)) { return }
        Save-GTApexCfg
        $script:S.CfgText0 = $script:S.CfgText
        $script:S.ShowBindsNotice = $true
        Show-GTApexTab
    }

    Add-GTPage (New-GTCard -Title 'autoexec.cfg' -Chips $chips `
            -Desc "$cvarCount settings$($script:GTSep)$lineCount lines. Installing backs up any existing file first." `
            -Hint (Get-GTRealPath (Join-Path $apex.Root 'cfg')) `
            -Control (New-GTRow @($importBtn, $discardBtn, $installBtn)))

    # --- editor and library ----------------------------------------------
    Add-GTPage (New-GTSection 'Editor')
    Add-GTPage (New-GTCfgWorkbench)
}

function New-GTChip {
    <# A small status pill shown next to a card title. #>
    param(
        [Parameter(Mandatory)][string]$Text,
        [ValidateSet('on', 'pend', 'ghost', 'warn')][string]$Kind = 'ghost'
    )
    $map = @{
        on    = @{ F = '#FF3DDC84'; B = '#233DDC84' }
        pend  = @{ F = '#FFFFB02E'; B = '#23FFB02E' }
        warn  = @{ F = '#FFE81123'; B = '#29E81123' }
        ghost = @{ F = '#FF9C9C9C'; B = '#1AFFFFFF' }
    }
    $b = New-Object System.Windows.Controls.Border
    $b.Background = Get-GTBrush $map[$Kind].B
    $b.CornerRadius = New-Object System.Windows.CornerRadius(4)
    $b.Padding = New-Object System.Windows.Thickness(7, 2, 7, 2)
    $b.Margin = New-Object System.Windows.Thickness(8, 0, 0, 0)
    $b.VerticalAlignment = 'Center'
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $Text
    $t.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
    $t.FontSize = 10
    $t.Foreground = Get-GTBrush $map[$Kind].F
    $b.Child = $t
    return $b
}

function New-GTValueChip {
    <# One clickable value in the library. Highlighted when it is current. #>
    param(
        [Parameter(Mandatory)][string]$Text,
        [string]$Tip,
        [bool]$Current,
        [Parameter(Mandatory)][scriptblock]$OnClick
    )
    $b = New-Object System.Windows.Controls.Button
    $b.Content = $Text
    $b.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
    $b.FontSize = 11
    $b.Cursor = 'Hand'
    $b.Margin = New-Object System.Windows.Thickness(0, 4, 5, 0)
    $b.Padding = New-Object System.Windows.Thickness(8, 3, 8, 3)
    if ($Tip) { $b.ToolTip = $Tip }
    $b.Style = $script:U.Win.FindResource($(if ($Current) { 'ChipOn' } else { 'ChipOff' }))
    $h = $OnClick
    $b.Add_Click({ param($s, $e) & $h }.GetNewClosure())
    return $b
}

function New-GTCfgWorkbench {
    <#
        The editor pane and the library beside it. The text is authoritative:
        clicking a value in the library rewrites that one line in the file,
        so hand-written comments and ordering are never disturbed.
    #>
    $grid = New-Object System.Windows.Controls.Grid
    $cEd = New-Object System.Windows.Controls.ColumnDefinition
    $cEd.Width = New-Object System.Windows.GridLength(1, 'Star')
    $cLib = New-Object System.Windows.Controls.ColumnDefinition
    $cLib.Width = New-Object System.Windows.GridLength(340)
    [void]$grid.ColumnDefinitions.Add($cEd)
    [void]$grid.ColumnDefinitions.Add($cLib)

    # ---- editor with a line-number gutter ----
    $edBorder = New-Object System.Windows.Controls.Border
    $edBorder.Background = Get-GTBrush $script:GTC.Field
    $edBorder.BorderBrush = Get-GTBrush $script:GTC.Border
    $edBorder.BorderThickness = New-Object System.Windows.Thickness(1)
    $edBorder.CornerRadius = New-Object System.Windows.CornerRadius(8)
    $edBorder.Margin = New-Object System.Windows.Thickness(0, 0, 12, 0)

    $edGrid = New-Object System.Windows.Controls.Grid
    $gc = New-Object System.Windows.Controls.ColumnDefinition
    $gc.Width = 'Auto'
    $tc = New-Object System.Windows.Controls.ColumnDefinition
    $tc.Width = New-Object System.Windows.GridLength(1, 'Star')
    [void]$edGrid.ColumnDefinitions.Add($gc)
    [void]$edGrid.ColumnDefinitions.Add($tc)

    $lines = $script:S.CfgText -split "\r?\n"
    $gut = New-Object System.Windows.Controls.TextBlock
    $gut.Text = (1..([Math]::Max(1, $lines.Count)) -join "`n")
    $gut.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
    $gut.FontSize = 12
    $gut.LineHeight = 16
    $gut.LineStackingStrategy = 'BlockLineHeight'
    $gut.Foreground = Get-GTBrush '#FF4A4A4A'
    $gut.TextAlignment = 'Right'
    $gut.Margin = New-Object System.Windows.Thickness(12, 12, 10, 12)
    [System.Windows.Controls.Grid]::SetColumn($gut, 0)
    [void]$edGrid.Children.Add($gut)

    # No internal scrollbar: the box grows to fit so the page scrolls both
    # the gutter and the text together and the numbers stay in step.
    $ed = New-Object System.Windows.Controls.TextBox
    $ed.Text = $script:S.CfgText
    $ed.AcceptsReturn = $true
    $ed.AcceptsTab = $true
    $ed.TextWrapping = 'NoWrap'
    $ed.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
    $ed.FontSize = 12
    $ed.Background = New-Object System.Windows.Media.SolidColorBrush([System.Windows.Media.Colors]::Transparent)
    $ed.Foreground = Get-GTBrush $script:GTC.Text
    $ed.CaretBrush = Get-GTBrush $script:GTC.Accent
    $ed.SelectionBrush = Get-GTBrush $script:GTC.Accent
    $ed.BorderThickness = New-Object System.Windows.Thickness(0)
    $ed.Padding = New-Object System.Windows.Thickness(0, 12, 12, 12)
    $ed.VerticalScrollBarVisibility = 'Disabled'
    $ed.HorizontalScrollBarVisibility = 'Auto'
    $ed.SetValue([System.Windows.Controls.TextBlock]::LineHeightProperty, [double]16)
    $ed.SetValue([System.Windows.Controls.TextBlock]::LineStackingStrategyProperty, [System.Windows.LineStackingStrategy]::BlockLineHeight)
    $ed.Add_TextChanged({
            param($ctl, $e)
            $script:S.CfgText = $ctl.Text
        })
    $script:U.CfgEditor = $ed
    [System.Windows.Controls.Grid]::SetColumn($ed, 1)
    [void]$edGrid.Children.Add($ed)

    $edBorder.Child = $edGrid
    [System.Windows.Controls.Grid]::SetColumn($edBorder, 0)
    [void]$grid.Children.Add($edBorder)

    # ---- library ----
    $libBorder = New-Object System.Windows.Controls.Border
    $libBorder.Background = Get-GTBrush $script:GTC.Card
    $libBorder.BorderBrush = Get-GTBrush $script:GTC.Border
    $libBorder.BorderThickness = New-Object System.Windows.Thickness(1)
    $libBorder.CornerRadius = New-Object System.Windows.CornerRadius(8)

    $libStack = New-Object System.Windows.Controls.StackPanel

    $searchWrap = New-Object System.Windows.Controls.Border
    $searchWrap.Padding = New-Object System.Windows.Thickness(12)
    $searchWrap.BorderBrush = Get-GTBrush $script:GTC.Border
    $searchWrap.BorderThickness = New-Object System.Windows.Thickness(0, 0, 0, 1)

    if (-not $script:U.CfgSearch) {
        $sb = New-Object System.Windows.Controls.TextBox
        $sb.Style = $script:U.Win.FindResource('Field')
        $sb.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
        $sb.Add_TextChanged({
                Update-GTCfgLibrary
                if ($script:U.CfgSearchHint) {
                    $script:U.CfgSearchHint.Visibility =
                    $(if ($script:U.CfgSearch.Text) { 'Collapsed' } else { 'Visible' })
                }
            })
        $script:U.CfgSearch = $sb
    }
    # The box outlives the page it sits on, so detach it from the panel the
    # last render built or WPF refuses to re-parent it.
    if ($script:U.CfgSearch.Parent -is [System.Windows.Controls.Decorator]) {
        $script:U.CfgSearch.Parent.Child = $null
    } elseif ($script:U.CfgSearch.Parent -is [System.Windows.Controls.Panel]) {
        [void]$script:U.CfgSearch.Parent.Children.Remove($script:U.CfgSearch)
    }

    # WPF has no placeholder, so a label sits behind the empty box.
    $searchStack = New-Object System.Windows.Controls.Grid
    [void]$searchStack.Children.Add($script:U.CfgSearch)
    # Font and offset have to match the box exactly or the placeholder sits
    # off the line the real text will appear on. 10 = 1px border + 9 padding.
    $ph = New-Object System.Windows.Controls.TextBlock
    $ph.Text = 'Search settings...'
    $ph.FontFamily = $script:U.CfgSearch.FontFamily
    $ph.FontSize = $script:U.CfgSearch.FontSize
    $ph.Foreground = Get-GTBrush $script:GTC.Dim
    $ph.Margin = New-Object System.Windows.Thickness(10, 0, 0, 0)
    $ph.VerticalAlignment = 'Center'
    $ph.HorizontalAlignment = 'Left'
    $ph.IsHitTestVisible = $false
    $ph.Visibility = $(if ($script:U.CfgSearch.Text) { 'Collapsed' } else { 'Visible' })
    $script:U.CfgSearchHint = $ph
    [void]$searchStack.Children.Add($ph)

    $searchWrap.Child = $searchStack
    [void]$libStack.Children.Add($searchWrap)

    $libBody = New-Object System.Windows.Controls.StackPanel
    $libBody.Margin = New-Object System.Windows.Thickness(8)
    $script:U.CfgLib = $libBody
    [void]$libStack.Children.Add($libBody)

    $foot = New-Object System.Windows.Controls.TextBlock
    $foot.Text = 'Click a value to set it in the file.'
    $foot.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
    $foot.FontSize = 11
    $foot.Foreground = Get-GTBrush $script:GTC.Dim
    $foot.Margin = New-Object System.Windows.Thickness(12, 4, 12, 10)
    [void]$libStack.Children.Add($foot)

    [void]$libStack.Children.Add((New-GTCustomCvarBox))

    $libBorder.Child = $libStack
    [System.Windows.Controls.Grid]::SetColumn($libBorder, 1)
    [void]$grid.Children.Add($libBorder)

    Update-GTCfgLibrary
    return $grid
}

function New-GTApexBindsNotice {
    <#
        A dismissible card listing exactly which keys the installed config
        takes over. Dismissal is remembered between sessions, so it is
        genuinely a one-time notice rather than a recurring nag.
    #>
    $binds = @(Get-GTApexBinds -CfgText $script:S.CfgText)

    $b = New-Object System.Windows.Controls.Border
    $b.Background = Get-GTBrush '#1FFFB02E'
    $b.BorderBrush = Get-GTBrush $script:GTC.Warn
    $b.BorderThickness = New-Object System.Windows.Thickness(1)
    $b.CornerRadius = New-Object System.Windows.CornerRadius(10)
    $b.Padding = New-Object System.Windows.Thickness(18)
    $b.Margin = New-Object System.Windows.Thickness(0, 0, 0, 10)

    $g = New-Object System.Windows.Controls.Grid
    $cL = New-Object System.Windows.Controls.ColumnDefinition
    $cL.Width = New-Object System.Windows.GridLength(1, 'Star')
    $cR = New-Object System.Windows.Controls.ColumnDefinition
    $cR.Width = 'Auto'
    [void]$g.ColumnDefinitions.Add($cL)
    [void]$g.ColumnDefinitions.Add($cR)

    $info = New-Object System.Windows.Controls.StackPanel
    $info.Margin = New-Object System.Windows.Thickness(0, 0, 20, 0)

    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = 'This config rebinds keys'
    $t.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
    $t.FontSize = 14
    $t.Foreground = Get-GTBrush $script:GTC.Text
    [void]$info.Children.Add($t)

    $d = New-Object System.Windows.Controls.TextBlock
    $d.Text = if ($binds.Count) {
        "It takes over $($binds.Count) key$(if($binds.Count -ne 1){'s'}). Rebind or delete these lines in the editor below if they clash with yours."
    } else {
        'It sets no key bindings.'
    }
    $d.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
    $d.FontSize = 12
    $d.Foreground = Get-GTBrush $script:GTC.Sub
    $d.TextWrapping = 'Wrap'
    $d.Margin = New-Object System.Windows.Thickness(0, 3, 0, 0)
    [void]$info.Children.Add($d)

    foreach ($bd in $binds) {
        $row = New-Object System.Windows.Controls.TextBlock
        $label = if ($bd.Note) { $bd.Note } else { $bd.Action }
        $row.Text = "$($bd.Key)$($script:GTSep)$label"
        $row.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
        $row.FontSize = 11
        $row.Foreground = Get-GTBrush $script:GTC.Warn
        $row.Margin = New-Object System.Windows.Thickness(0, 5, 0, 0)
        $row.TextWrapping = 'Wrap'
        [void]$info.Children.Add($row)
    }

    [System.Windows.Controls.Grid]::SetColumn($info, 0)
    [void]$g.Children.Add($info)

    $ok = New-GTButton -Text 'Got it' -Style 'Accent' -OnClick {
        [void](Set-GTState 'bindsNoticeDismissed' $true)
        $script:S.ShowBindsNotice = $false
        Show-GTApexTab
    }
    $ok.VerticalAlignment = 'Top'
    [System.Windows.Controls.Grid]::SetColumn($ok, 1)
    [void]$g.Children.Add($ok)

    $b.Child = $g
    return $b
}

function New-GTCustomCvarBox {
    <#
        Adds any cvar the library does not know about. Apex has far more
        console variables than this app carries metadata for, so there has
        to be a way in for one we have never heard of.

        An existing key is updated in place rather than duplicated, since
        a cfg with the same cvar twice just runs the last one.
    #>
    $wrap = New-Object System.Windows.Controls.Border
    $wrap.BorderBrush = Get-GTBrush $script:GTC.Border
    $wrap.BorderThickness = New-Object System.Windows.Thickness(0, 1, 0, 0)
    $wrap.Padding = New-Object System.Windows.Thickness(12)

    $sp = New-Object System.Windows.Controls.StackPanel

    $ttl = New-Object System.Windows.Controls.TextBlock
    $ttl.Text = 'Add your own cvar'
    $ttl.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
    $ttl.FontSize = 12
    $ttl.Foreground = Get-GTBrush $script:GTC.Text
    [void]$sp.Children.Add($ttl)

    $keyBox = New-Object System.Windows.Controls.TextBox
    $keyBox.Style = $script:U.Win.FindResource('Field')
    $keyBox.Margin = New-Object System.Windows.Thickness(0, 8, 0, 0)
    $keyBox.ToolTip = 'Console variable name, for example r_lod_switch_scale'
    [void]$sp.Children.Add($keyBox)

    $row = New-Object System.Windows.Controls.Grid
    $c1 = New-Object System.Windows.Controls.ColumnDefinition
    $c1.Width = New-Object System.Windows.GridLength(1, 'Star')
    $c2 = New-Object System.Windows.Controls.ColumnDefinition
    $c2.Width = 'Auto'
    [void]$row.ColumnDefinitions.Add($c1)
    [void]$row.ColumnDefinitions.Add($c2)
    $row.Margin = New-Object System.Windows.Thickness(0, 6, 0, 0)

    $valBox = New-Object System.Windows.Controls.TextBox
    $valBox.Style = $script:U.Win.FindResource('Field')
    $valBox.ToolTip = 'Value to set'
    $valBox.Margin = New-Object System.Windows.Thickness(0, 0, 8, 0)
    [System.Windows.Controls.Grid]::SetColumn($valBox, 0)
    [void]$row.Children.Add($valBox)

    $add = New-Object System.Windows.Controls.Button
    $add.Style = $script:U.Win.FindResource('Accent')
    $add.Content = 'Add'
    $add.Padding = New-Object System.Windows.Thickness(14, 7, 14, 7)
    [System.Windows.Controls.Grid]::SetColumn($add, 1)
    [void]$row.Children.Add($add)
    [void]$sp.Children.Add($row)

    # Placeholders, same trick as the search box.
    foreach ($pair in @(@($keyBox, 'cvar name'), @($valBox, 'value'))) {
        $box = $pair[0]
        # Mirror the box's own font so the placeholder sits on the same line
        # the typed text will use. 10 = 1px border + 9px padding.
        $hint = New-Object System.Windows.Controls.TextBlock
        $hint.Text = $pair[1]
        $hint.FontFamily = $box.FontFamily
        $hint.FontSize = $box.FontSize
        $hint.Foreground = Get-GTBrush $script:GTC.Dim
        $hint.Margin = New-Object System.Windows.Thickness(10, 0, 0, 0)
        $hint.VerticalAlignment = 'Center'
        $hint.HorizontalAlignment = 'Left'
        $hint.IsHitTestVisible = $false
        $g = New-Object System.Windows.Controls.Grid
        $parent = $box.Parent
        if ($parent -is [System.Windows.Controls.Panel]) {
            $idx = $parent.Children.IndexOf($box)
            $parent.Children.RemoveAt($idx)
            $g.Margin = $box.Margin
            $box.Margin = New-Object System.Windows.Thickness(0)
            [void]$g.Children.Add($box)
            [void]$g.Children.Add($hint)
            $parent.Children.Insert($idx, $g)
            if ($parent -eq $row) { [System.Windows.Controls.Grid]::SetColumn($g, 0) }
        }
        $box.Add_TextChanged({
                param($ctl, $e)
                $hint.Visibility = $(if ($ctl.Text) { 'Collapsed' } else { 'Visible' })
            }.GetNewClosure())
    }

    $doAdd = {
        $k = $keyBox.Text.Trim()
        $v = $valBox.Text.Trim()
        if (-not $k) { Set-GTStatus 'Enter a cvar name.' warn; return }
        if ($k -notmatch '^[A-Za-z_][A-Za-z0-9_.]*$') {
            Set-GTStatus "'$k' is not a valid cvar name." warn
            return
        }
        if (-not (Test-GTApexWritable)) { return }

        $existed = Test-GTCvar -Text $script:S.CfgText -Key $k
        # No matching section means Set-GTCvar appends at the end, which is
        # where a cvar of the user's own belongs.
        $script:S.CfgText = Set-GTCvar -Text $script:S.CfgText -Key $k -Value $v `
            -AddUnder 'Custom' -Comment 'added by you'
        Save-GTApexCfg
        $script:S.CfgText0 = $script:S.CfgText
        $keyBox.Text = ''
        $valBox.Text = ''
        Set-GTStatus $(if ($existed) { "Updated $k to `"$v`"." } else { "Added $k `"$v`" to autoexec.cfg." }) good
        Request-GTApexRefresh
    }.GetNewClosure()

    $add.Add_Click({ param($s, $e) & $doAdd }.GetNewClosure())
    $valBox.Add_KeyDown({
            param($ctl, $e)
            if ($e.Key -eq 'Return') { & $doAdd; $e.Handled = $true }
        }.GetNewClosure())

    $wrap.Child = $sp
    return $wrap
}

function Update-GTCfgLibrary {
    <#
        Refills the library against the search box. Only this panel is
        rebuilt, so the search box keeps focus while typing.
    #>
    if (-not $script:U.CfgLib) { return }
    $script:U.CfgLib.Children.Clear()

    $q = ''
    if ($script:U.CfgSearch) { $q = $script:U.CfgSearch.Text }
    $q = $q.Trim()
    if (-not $script:S.LibOpen) { $script:S.LibOpen = @{} }

    $any = $false
    foreach ($sec in (Get-GTCfgSections $script:S.CfgText)) {
        $hits = @()
        foreach ($k in $sec.Keys) {
            $label = Get-GTApexCfgLabel ($k -split '\s+')[0]
            if ($q -and ($k -notlike "*$q*") -and ($label -notlike "*$q*")) { continue }
            $hits += $k
        }
        if ($hits.Count -eq 0) { continue }
        $any = $true

        # A search shows everything it matched; otherwise honour the fold.
        $open = if ($q) { $true } else { [bool]$script:S.LibOpen[$sec.Name] }
        $sname = $sec.Name
        $openMap = $script:S.LibOpen

        [void]$script:U.CfgLib.Children.Add(
            (New-GTGroupHeader -Text $sname -Note "$($hits.Count)" -Open $open -OnClick {
                    $openMap[$sname] = -not $openMap[$sname]
                    Update-GTCfgLibrary
                }.GetNewClosure()))

        if (-not $open) { continue }

        foreach ($k in $hits) {
            $bare = ($k -split '\s+')[0]
            $isBind = $bare -like 'bind*'
            $meta = $null
            if ($script:GTApexCfgMeta.ContainsKey($bare)) { $meta = $script:GTApexCfgMeta[$bare] }

            $label = if ($isBind) { 'Bind ' + (($k -replace '^bind\S*\s*', '') -replace '"', '') }
            elseif ($meta) { $meta.L } else { $bare }

            $cur = Get-GTCvar -Text $script:S.CfgText -Key $k

            $item = New-Object System.Windows.Controls.StackPanel
            $item.Margin = New-Object System.Windows.Thickness(6, 2, 6, 10)

            $nm = New-Object System.Windows.Controls.TextBlock
            $nm.Text = $label
            $nm.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
            $nm.FontSize = 12
            $nm.Foreground = Get-GTBrush $script:GTC.Text
            $nm.TextWrapping = 'Wrap'
            [void]$item.Children.Add($nm)

            $kk = New-Object System.Windows.Controls.TextBlock
            $kk.Text = $k
            $kk.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
            $kk.FontSize = 10
            $kk.Foreground = Get-GTBrush $script:GTC.Dim
            $kk.TextWrapping = 'Wrap'
            $kk.Margin = New-Object System.Windows.Thickness(0, 1, 0, 0)
            [void]$item.Children.Add($kk)

            if ($meta -and $meta.ContainsKey('Opts') -and $meta.Opts -and -not $isBind) {
                $wp = New-Object System.Windows.Controls.WrapPanel
                foreach ($o in $meta.Opts) {
                    $tip = $o
                    if ($meta.ContainsKey('Names') -and $meta.Names -and $meta.Names.ContainsKey($o)) { $tip = $meta.Names[$o] }
                    $ck = $bare
                    $cv = $o
                    [void]$wp.Children.Add(
                        (New-GTValueChip -Text $o -Tip $tip -Current ($o -eq $cur) -OnClick {
                                Set-GTApexCfgKey $ck $cv
                                Show-GTApexTab
                            }.GetNewClosure()))
                }
                [void]$item.Children.Add($wp)
            } else {
                $free = New-Object System.Windows.Controls.TextBlock
                $free.Text = if ($null -ne $cur) { "any value$($script:GTSep)now `"$cur`"" } else { 'any value' }
                $free.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
                $free.FontSize = 11
                $free.Foreground = Get-GTBrush $script:GTC.Sub
                $free.Margin = New-Object System.Windows.Thickness(0, 5, 0, 0)
                $free.TextWrapping = 'Wrap'
                [void]$item.Children.Add($free)
            }

            [void]$script:U.CfgLib.Children.Add($item)
        }
    }

    if (-not $any) {
        $empty = New-Object System.Windows.Controls.TextBlock
        $empty.Text = "Nothing matches `"$q`"."
        $empty.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
        $empty.FontSize = 12
        $empty.Foreground = Get-GTBrush $script:GTC.Sub
        $empty.Margin = New-Object System.Windows.Thickness(8)
        [void]$script:U.CfgLib.Children.Add($empty)
    }
}

function Import-GTApexCfgFile {
    <# Loads a cfg from anywhere on disk into the editor. #>
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Title = 'Import a cfg'
    $dlg.Filter = 'Config files (*.cfg;*.txt)|*.cfg;*.txt|All files (*.*)|*.*'
    if ($dlg.ShowDialog() -ne $true) { return }

    $text = Read-GTText $dlg.FileName
    if ($null -eq $text) {
        Set-GTStatus 'Could not read that file.' error
        return
    }
    $script:S.CfgText = $text
    $script:S.ShowBindsNotice = $true
    Show-GTApexTab
    Set-GTStatus "Loaded $(Split-Path $dlg.FileName -Leaf). Install to write it to the cfg folder." info
}

# --- tab 3: gameplay ------------------------------------------------------
function Set-GTApexGameplayKey {
    <#
        Gameplay values can live in autoexec.cfg, in the game's own
        settings.cfg, or both. settings.cfg is rewritten by Apex on exit,
        so anything held there is also mirrored into autoexec, which runs
        afterwards and therefore wins.
    #>
    param([Parameter(Mandatory)][string]$Key, [Parameter(Mandatory)][string]$Value)

    if (-not (Test-GTApexWritable)) { return }

    # Update the game's own files wherever the key already lives, then
    # mirror into autoexec regardless, since autoexec executes last.
    if ($script:S.ProfileText -and (Test-GTCvar -Text $script:S.ProfileText -Key $Key)) {
        $script:S.ProfileText = Set-GTCvar -Text $script:S.ProfileText -Key $Key -Value $Value
        Save-GTApexProfile
    }
    if ($script:S.SettingsText -and (Test-GTCvar -Text $script:S.SettingsText -Key $Key)) {
        $script:S.SettingsText = Set-GTCvar -Text $script:S.SettingsText -Key $Key -Value $Value
        Save-GTApexSettings
    }

    $card = $script:GTApexGameplayCards | Where-Object { $_.Key -eq $Key } | Select-Object -First 1
    $comment = if ($card) { $card.L } else { $null }
    $script:S.CfgText = Set-GTCvar -Text $script:S.CfgText -Key $Key -Value $Value -AddUnder 'Gameplay' -Comment $comment
    Save-GTApexCfg
    $script:S.CfgText0 = $script:S.CfgText
}

function Get-GTApexGameplayValue {
    <#
        The value that actually applies. autoexec runs after the game has
        loaded profile.cfg and settings.cfg, so it wins where it sets the
        key at all; otherwise fall back to the game's own files.
    #>
    param([Parameter(Mandatory)][string]$Key)
    $v = Get-GTCvar -Text $script:S.CfgText -Key $Key
    if ($null -ne $v) { return $v }
    if ($script:S.ProfileText) {
        $v = Get-GTCvar -Text $script:S.ProfileText -Key $Key
        if ($null -ne $v) { return $v }
    }
    if ($script:S.SettingsText) { return (Get-GTCvar -Text $script:S.SettingsText -Key $Key) }
    return $null
}

function Get-GTApexGameplayOriginal {
    <# The same value as it was when GameTune opened. #>
    param([Parameter(Mandatory)][string]$Key)
    $v = Get-GTCvar -Text $script:S.CfgText0 -Key $Key
    if ($null -ne $v) { return $v }
    if ($script:S.ProfileText0) {
        $v = Get-GTCvar -Text $script:S.ProfileText0 -Key $Key
        if ($null -ne $v) { return $v }
    }
    if ($script:S.SettingsText0) { return (Get-GTCvar -Text $script:S.SettingsText0 -Key $Key) }
    return $null
}

function Show-GTApexGameplay {
    $apex = $script:S.Apex

    # Which of the game's own files exist varies by machine: profile.cfg
    # only appears once Apex has saved a profile.
    $files = @()
    if ($script:S.ProfileText) { $files += 'profile.cfg' }
    if ($script:S.SettingsText) { $files += 'settings.cfg' }

    $changed = (($script:S.SettingsText -and $script:S.SettingsText0 -and
            ($script:S.SettingsText -cne $script:S.SettingsText0)) -or
        ($script:S.ProfileText -and $script:S.ProfileText0 -and
            ($script:S.ProfileText -cne $script:S.ProfileText0)))

    $head = @()
    if ($changed) { $head += (New-GTChip 'Changed' 'pend') }

    $title = if ($files.Count) { $files -join ' + ' } else { 'Game settings' }
    $desc = if ($files.Count) {
        'Apex owns these files and rewrites them on exit, so every change here is also written into autoexec.cfg to make it stick.'
    } else {
        'Apex has not written its settings files yet. Everything here goes into autoexec.cfg.'
    }
    Add-GTPage (New-GTCard -Title $title -Chips $head -Desc $desc `
            -Hint $(if ($apex.SettingsPath) { Split-Path $apex.SettingsPath -Parent } else { '' }))

    $section = $null
    foreach ($c in $script:GTApexGameplayCards) {
        $raw = Get-GTApexGameplayValue $c.Key
        $val = if ($null -eq $raw) { $c.Def } else { $raw }
        $orig = Get-GTApexGameplayOriginal $c.Key
        $staged = ($null -ne $orig) -and ($val -ne $orig)

        if ($c.Sec -ne $section) {
            $section = $c.Sec
            Add-GTPage (New-GTSection $section)
        }

        $chips = @()
        if ($staged) { $chips += (New-GTChip "was `"$orig`"" 'pend') }
        if ($null -eq $raw) { $chips += (New-GTChip 'Not set' 'ghost') }

        $gkey = $c.Key
        switch ($c.Type) {
            'toggle' {
                $onVal = $c.On
                $offVal = if ($onVal -eq '1') { '0' } else { '1' }
                $ctl = New-GTSwitch -Checked ($val -eq $onVal) -OnChange {
                    param($on)
                    Set-GTApexGameplayKey $gkey $(if ($on) { $onVal } else { $offVal })
                    Show-GTApexTab
                }.GetNewClosure()
            }
            'fov' {
                $ctl = New-GTFovControl -Value $val -Key $gkey
            }
            default {
                $opts = @()
                foreach ($o in $c.Opts) {
                    $l = $o
                    if ($c.ContainsKey('Names') -and $c.Names -and $c.Names.ContainsKey($o)) { $l = $c.Names[$o] }
                    $opts += @{ V = $o; L = "$l" }
                }
                $ctl = New-GTPills -Options $opts -Selected $val -OnChange {
                    param($v)
                    Set-GTApexGameplayKey $gkey $v
                    Show-GTApexTab
                }.GetNewClosure()
            }
        }

        Add-GTPage (New-GTCard -Title $c.L -Chips $chips -Desc $c.D `
                -Hint "$($c.Key)$($script:GTSep)Default: $($c.Def)" -Control $ctl)
    }
}

function New-GTFovControl {
    <#
        A FOV slider that writes cl_fovScale.

        The slider is in FOV, because that is the number Apex's own menu
        shows and the one players talk in; the scale the cvar actually
        takes is derived from it and shown alongside. The value is written
        when the drag ends rather than on every tick, so dragging across
        the bar does not rewrite the file fifty times.
    #>
    param([Parameter(Mandatory)][string]$Value, [Parameter(Mandatory)][string]$Key)

    $k = $Key
    $fov = Get-GTFovFromScale $Value
    if ($null -eq $fov) { $fov = 70 }

    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.HorizontalAlignment = 'Right'
    $sp.Width = 330

    # readout: the scale on the left, the FOV it means on the right
    $row = New-Object System.Windows.Controls.Grid
    $ca = New-Object System.Windows.Controls.ColumnDefinition
    $ca.Width = 'Auto'
    $cb = New-Object System.Windows.Controls.ColumnDefinition
    $cb.Width = New-Object System.Windows.GridLength(1, 'Star')
    [void]$row.ColumnDefinitions.Add($ca)
    [void]$row.ColumnDefinitions.Add($cb)

    $field = New-GTField -Value $Value -Width 90 -OnCommit {
        param($v)
        if ($null -eq (Get-GTFovFromScale $v)) {
            Set-GTStatus 'FOV scale must be a number.' warn
            return
        }
        Set-GTApexGameplayKey $k $v
        Show-GTApexTab
    }.GetNewClosure()
    $field.HorizontalAlignment = 'Left'
    [System.Windows.Controls.Grid]::SetColumn($field, 0)
    [void]$row.Children.Add($field)

    $out = New-Object System.Windows.Controls.TextBlock
    $out.Text = "= $fov FOV"
    $out.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
    $out.FontSize = 13
    $out.Foreground = Get-GTBrush $script:GTC.Text
    $out.VerticalAlignment = 'Center'
    $out.HorizontalAlignment = 'Right'
    [System.Windows.Controls.Grid]::SetColumn($out, 1)
    [void]$row.Children.Add($out)
    [void]$sp.Children.Add($row)

    # the bar
    $slider = New-Object System.Windows.Controls.Slider
    $slider.Style = $script:U.Win.FindResource('Slide')
    $slider.Minimum = 70
    $slider.Maximum = 120
    $slider.Value = [double]$fov
    $slider.SmallChange = 1
    $slider.LargeChange = 5
    $slider.Margin = New-Object System.Windows.Thickness(0, 10, 0, 0)
    $slider.IsEnabled = -not (Test-GTApexRunning)

    # Live feedback while dragging, without touching the file.
    $slider.Add_ValueChanged({
            param($ctl, $e)
            $n = [int][Math]::Round($ctl.Value)
            $out.Text = "= $n FOV"
            $field.Text = Get-GTScaleFromFov $n
        }.GetNewClosure())

    $commit = {
        param($ctl, $e)
        $n = [int][Math]::Round($ctl.Value)
        $sc = Get-GTScaleFromFov $n
        if ($sc -eq (Get-GTCvar -Text $script:S.CfgText -Key $k)) { return }
        Set-GTApexGameplayKey $k $sc
        Show-GTApexTab
    }.GetNewClosure()

    # LostMouseCapture is the end of a drag; KeyUp covers the arrow keys.
    $slider.Add_LostMouseCapture($commit)
    $slider.Add_KeyUp($commit)
    [void]$sp.Children.Add($slider)

    # end labels
    $ends = New-Object System.Windows.Controls.Grid
    $e1 = New-Object System.Windows.Controls.ColumnDefinition
    $e1.Width = New-Object System.Windows.GridLength(1, 'Star')
    $e2 = New-Object System.Windows.Controls.ColumnDefinition
    $e2.Width = 'Auto'
    [void]$ends.ColumnDefinitions.Add($e1)
    [void]$ends.ColumnDefinitions.Add($e2)

    $lo = New-Object System.Windows.Controls.TextBlock
    $lo.Text = '70'
    $lo.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
    $lo.FontSize = 10
    $lo.Foreground = Get-GTBrush $script:GTC.Dim
    [System.Windows.Controls.Grid]::SetColumn($lo, 0)
    [void]$ends.Children.Add($lo)

    $hi = New-Object System.Windows.Controls.TextBlock
    $hi.Text = '120'
    $hi.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
    $hi.FontSize = 10
    $hi.Foreground = Get-GTBrush $script:GTC.Dim
    [System.Windows.Controls.Grid]::SetColumn($hi, 1)
    [void]$ends.Children.Add($hi)

    $ends.Margin = New-Object System.Windows.Thickness(0, 2, 0, 0)
    [void]$sp.Children.Add($ends)

    return $sp
}

# --- tab 4: launch options ------------------------------------------------
function Import-GTApexLaunchOptions {
    <# Writes the launch options into the right account's localconfig.vdf. #>

    # Checked here rather than by disabling the button, so clicking always
    # gives an answer, and so closing Steam while this page is open is
    # picked up without a refresh.
    if (Test-GTSteamRunning) {
        Set-GTStatus 'Steam is open. Close it completely, then click Import again.' warn
        Show-GTApexTab
        return
    }

    $users = $script:S.Apex.Users
    if (-not $users -or $users.Count -eq 0) {
        Set-GTStatus 'No Steam account found on this PC.' warn
        return
    }

    $user = Get-GTSteamUserForApp -Users $users -AppId $script:GTApexAppId
    if (-not $user) {
        Set-GTStatus 'Steam has no saved settings for Apex yet. Launch it once from Steam first.' warn
        return
    }

    $text = Read-GTText $user.LocalConfig
    if (-not $text) {
        Set-GTStatus 'Could not read localconfig.vdf.' error
        return
    }

    $new = Set-GTSteamLaunchOptions -Text $text -AppId $script:GTApexAppId -Value $script:S.LaunchString
    if ($null -eq $new) {
        Set-GTStatus 'Could not find Apex inside localconfig.vdf.' error
        return
    }

    $who = if ($user.PersonaName) { $user.PersonaName } else { $user.Id }
    Invoke-GTSafe {
        Save-GTFileWithBackup -Key 'steam.localconfig' -Path $user.LocalConfig -Text $new
    } "Launch options written to Steam for $who."
    Show-GTApexTab
}

function Show-GTApexLaunch {
    $m = $script:S.Machine

    $str = Get-GTApexLaunchString -State $script:S.Launch -ThreadFlag $script:S.ThreadFlag -VsyncOff $script:S.VsyncOff
    $script:S.LaunchString = $str

    $copy = New-GTButton -Text 'Copy' -OnClick {
        try {
            [System.Windows.Clipboard]::SetText($script:S.LaunchString)
            Set-GTStatus 'Launch options copied. Paste them into Steam properties.' good
        } catch {
            Set-GTStatus 'Could not access the clipboard.' error
        }
    }

    # Writing into Steam is only safe with Steam closed: it holds
    # localconfig.vdf in memory and rewrites it wholesale on exit.
    $steamUp = Test-GTSteamRunning
    $import = New-GTButton -Text 'Import into Steam' -Style 'Accent' -OnClick {
        Import-GTApexLaunchOptions
    }

    $msg = if ($steamUp) {
        New-GTMessage 'Steam is open. Close it before importing, or it will undo the change when it exits.' warn
    } else {
        New-GTMessage 'Steam is closed, so importing is safe.' good
    }

    Add-GTPage (New-GTCard -Title 'Launch options' `
            -Control (New-GTRow @($copy, $import)) -Message $msg)

    Add-GTPage (New-GTSection 'Depends on your setup')

    $threadPills = New-GTPills -Selected $script:S.ThreadFlag -Options @(
        @{ V = '-no_render_on_input_thread'; L = '6 or more cores' }
        @{ V = '-render_on_input_thread'; L = '5 or fewer' }
    ) -OnChange {
        param($v)
        $script:S.ThreadFlag = $v
        Show-GTApexTab
    }
    Add-GTPage (New-GTCard -Title 'Input thread' -Desc "This PC reports $($m.Cores) physical cores." `
            -Control $threadPills)

    $vs = New-GTSwitch -Checked $script:S.VsyncOff -OnChange {
        param($on) $script:S.VsyncOff = $on; Show-GTApexTab
    }
    Add-GTPage (New-GTCard -Title $script:GTApexLaunchVsync.Label -Desc $script:GTApexLaunchVsync.Desc `
            -Hint $script:GTApexLaunchVsync.Flag -Control $vs)

    Add-GTPage (New-GTSection 'Recommended for everyone')

    # The state hashtable is captured by reference, so writing through the
    # local still mutates the real state.
    $launchState = $script:S.Launch
    foreach ($l in $script:GTApexLaunch) {
        $id = $l.Id
        $sw = New-GTSwitch -Checked $script:S.Launch[$id] -OnChange {
            param($on)
            $launchState[$id] = $on
            Show-GTApexTab
        }.GetNewClosure()
        Add-GTPage (New-GTCard -Title $l.Label -Desc $l.Desc -Hint $l.Flag -Control $sw)
    }
}

# --- updates --------------------------------------------------------------
<#
    The update check talks to GitHub, so it must never run on the UI
    thread: an unreachable host would freeze the window for the length of
    the timeout. The request runs on its own runspace and a dispatcher
    timer picks the result up.
#>

function Stop-GTUpdateCheck {
    if ($script:S.UpdTimer) { $script:S.UpdTimer.Stop(); $script:S.UpdTimer = $null }
    if ($script:S.UpdPs) {
        try { $script:S.UpdPs.Dispose() } catch { }
        $script:S.UpdPs = $null
    }
    if ($script:S.UpdRs) {
        try { $script:S.UpdRs.Close(); $script:S.UpdRs.Dispose() } catch { }
        $script:S.UpdRs = $null
    }
}

function Start-GTApexUpdateCheck {
    if ($script:S.Remote.Status -eq 'checking') { return }
    Stop-GTUpdateCheck

    # Deliberately silent: no status line and no redraw. This is called
    # from inside the tab's own render, so redrawing here would recurse.
    $script:S.Remote.Status = 'checking'

    # Self-contained: the runspace has none of our functions loaded.
    $work = {
        param($Repo, $AssetName, $Version)
        $out = @{ Ok = $false; Tag = $null; Text = $null; Error = $null }
        try {
            [Net.ServicePointManager]::SecurityProtocol =
            [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        } catch { }
        $ua = @{ 'User-Agent' = "GameTune/$Version" }
        try {
            $r = Invoke-WebRequest -Uri "https://api.github.com/repos/$Repo/releases/latest" `
                -Headers $ua -TimeoutSec 12 -UseBasicParsing -ErrorAction Stop
            $j = $r.Content | ConvertFrom-Json
            $out.Tag = $j.tag_name

            $asset = $null
            if ($j.assets) {
                $asset = $j.assets | Where-Object { $_.name -eq $AssetName } | Select-Object -First 1
                if (-not $asset) { $asset = $j.assets | Select-Object -First 1 }
            }
            if ($asset) {
                $a = Invoke-WebRequest -Uri $asset.browser_download_url -Headers $ua `
                    -TimeoutSec 30 -UseBasicParsing -ErrorAction Stop
                if ($a.RawContentStream) {
                    $bytes = New-Object byte[] $a.RawContentStream.Length
                    [void]$a.RawContentStream.Seek(0, 'Begin')
                    [void]$a.RawContentStream.Read($bytes, 0, $bytes.Length)
                    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
                        $out.Text = [Text.Encoding]::UTF8.GetString($bytes, 3, $bytes.Length - 3)
                    } else {
                        $out.Text = (New-Object Text.UTF8Encoding($false)).GetString($bytes)
                    }
                } else {
                    $out.Text = $a.Content
                }
            }
            $out.Ok = $true
        } catch {
            $out.Error = $_.Exception.Message
        }
        return $out
    }

    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = 'MTA'
    $rs.ThreadOptions = 'ReuseThread'
    $rs.Open()

    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($work).AddArgument($script:GTApexRepo).AddArgument($script:GTApexAsset).AddArgument($script:GT.Version)
    $handle = $ps.BeginInvoke()

    $script:S.UpdRs = $rs
    $script:S.UpdPs = $ps

    $timer = New-Object System.Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(250)
    $script:S.UpdTimer = $timer

    # $ps and $handle are locals so the closure can see them.
    $timer.Add_Tick({
            if (-not $handle.IsCompleted) { return }
            $timer.Stop()

            $res = $null
            try { $res = $ps.EndInvoke($handle) | Select-Object -First 1 } catch { }
            Stop-GTUpdateCheck
            Complete-GTApexUpdateCheck $res
        }.GetNewClosure())
    $timer.Start()
}

function Complete-GTApexUpdateCheck {
    param($Result)

    <#
        Nothing is announced unless there is a newer config: being up to
        date or offline is not news, and the check runs unprompted.
    #>
    if (-not $Result -or -not $Result.Ok) {
        $script:S.Remote.Status = 'offline'
        Write-GTLog 'Update check failed, working offline' warn
        return
    }

    $script:S.Remote.Latest = $Result.Tag
    $local = Get-GTCfgVersion $script:S.CfgText

    if ((Compare-GTVersion $local $Result.Tag) -ge 0) {
        $script:S.Remote.Status = 'current'
        Write-GTLog "Config up to date ($local)" ok
        return
    }

    $script:S.Remote.Status = 'update'
    $script:S.Remote.Text = $Result.Text
    Set-GTStatus "Config $($Result.Tag) is available." warn
    if ($script:S.Page -eq 'apex' -and $script:S.Tab -eq 'autoexec') { Show-GTApexTab }
}
