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
    @{ Id = 'fortnite'; Name = 'Fortnite'; Mapped = $true
        Exe = 'FortniteClient-Win64-Shipping.exe'
    }
    @{ Id = 'cs2'; Name = 'Counter-Strike 2'; Mapped = $true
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

    # Only when there is something to say. A card that opens needs no line
    # under it announcing that it opens.
    $status = if (-not $Game.Found) { 'Not installed' }
    elseif (-not $Game.Mapped) { 'Not mapped yet' }
    else { $null }
    if ($status) {
        $col = if (-not $Game.Found) { $script:GTC.Dim } else { $script:GTC.Sub }
        [void]$sp.Children.Add((New-GTText $status 'Desc' $col))
    }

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
            switch ($g.Id) {
                'apex' { Show-GTApex }
                'fortnite' { Show-GTFortnite }
                'cs2' { Show-GTCs2 }
            }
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

# ========================================================== fortnite page ==
<#
    One surface, so no tab strip. Fortnite has no console and no autoexec;
    GameUserSettings.ini carries everything, and the layout follows the Apex
    video tab: Display and GPU primaries, the lock and optimize pair under
    Preset, then Fine tuning as collapsible groups.
#>

function Test-GTFortniteWritable {
    <# Blocks writes while the game is running; it would lose them on exit. #>
    if (Test-GTFortniteRunning) {
        Set-GTStatus 'Fortnite is running. Close it before changing settings.' warn
        return $false
    }
    return $true
}

function Save-GTFortnite {
    <# Writes the config, stepping around a read-only lock we may have set. #>
    $fs = $script:S.Fn
    Invoke-GTSafe {
        $wasRo = Test-GTReadOnly -Path $fs.Path
        if ($wasRo) { [void](Set-GTReadOnly -Path $fs.Path -ReadOnly $false) }
        Save-GTFileWithBackup -Key 'fortnite.gus' -Path $fs.Path -Text $script:S.Fn.Text
        if ($wasRo) { [void](Set-GTReadOnly -Path $fs.Path -ReadOnly $true) }
    } 'GameUserSettings.ini saved.'
}

function Set-GTFortniteKey {
    param([string]$Key, [string]$Value)
    if (-not (Test-GTFortniteWritable)) { return }

    $before = $script:S.Fn.Text
    $after = Set-GTFnValue -Text $before -Key $Key -Value $Value
    if ($after -ceq $before) {
        Set-GTStatus "GameUserSettings.ini has no key $Key on this PC." warn
        return
    }
    $script:S.Fn.Text = $after
    Save-GTFortnite
    $script:S.Fn.Differs = Get-GTFortnitePresetDiff -Text $after
    Request-GTFortniteRefresh
}

function Get-GTFnWholePart {
    <# The digits left of the decimal point, which is all the UI edits. #>
    param([AllowEmptyString()][string]$Value)
    if ($Value -match '^\s*(-?\d+)') { return $matches[1] }
    return $Value
}

function Set-GTFortniteFpsCap {
    <#
        Only the whole number is ours to change. Fortnite writes this key
        with a fractional part, so that part is carried over untouched
        rather than rewritten to something of our own choosing.
    #>
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Entered)

    $whole = Get-GTFnWholePart $Entered
    if ($whole -notmatch '^-?\d+$') { return }

    $current = [string](Get-GTFnValue -Text $script:S.Fn.Text -Key 'FrameRateLimit')
    $fraction = ''
    if ($current -match '(\.\d+)\s*$') { $fraction = $matches[1] }

    Set-GTFortniteKey 'FrameRateLimit' ($whole + $fraction)
}

function Set-GTFortnitePerfMode {
    <#
        Performance mode is es31, Fortnite's own low spec renderer. It runs
        on top of a DirectX backend rather than replacing the choice: on its
        own it falls back to DX12, and only the launch argument makes it
        DX11 performance mode. So this writes the key and leaves the
        DirectX version card to say which backend is used.

        Turning it off has to land on something, so it falls back to
        whichever version the launch argument says was last chosen.
    #>
    param([Parameter(Mandatory)][bool]$On)

    if ($On) {
        Set-GTFortniteKey 'PreferredFeatureLevel' 'es31'
        return
    }
    $level = if (Test-GTFnDx11 -Fortnite $script:S.Fortnite) { 'SM5' } else { 'SM6' }
    Set-GTFortniteKey 'PreferredFeatureLevel' $level
}

function Set-GTFortniteDxFlag {
    <#
        Adds or removes the launcher argument. Epic rewrites its config when
        it closes, so a change made while it is open would be thrown away;
        say that instead of writing and letting it vanish.
    #>
    param([Parameter(Mandatory)][bool]$On)

    if (Test-GTEpicRunning) {
        Set-GTStatus "Config set. Close the Epic Games Launcher to update $($script:GTFnDx11Flag) too." warn
        return
    }
    Invoke-GTSafe {
        [void](Set-GTFnDx11 -Fortnite $script:S.Fortnite -On $On)
    } $(if ($On) { "$($script:GTFnDx11Flag) added." } else { "$($script:GTFnDx11Flag) removed." })
}

function Set-GTFortniteDxVersion {
    <#
        Writes the config key and keeps the launch argument in step with it.
        The argument beats the key, so leaving it behind would silently undo
        the choice made here.
    #>
    param([Parameter(Mandatory)][ValidateSet('SM5', 'SM6')][string]$Level)

    if (-not (Test-GTFortniteWritable)) { return }

    # While performance mode is on the key has to stay es31, so the launch
    # argument is the only thing that decides the backend. Overwriting the
    # key here would silently switch performance mode off.
    $perfOn = ((Get-GTFnValue -Text $script:S.Fn.Text -Key 'PreferredFeatureLevel') -eq 'es31')
    if (-not $perfOn) { Set-GTFortniteKey 'PreferredFeatureLevel' $Level }
    Set-GTFortniteDxFlag -On ($Level -eq 'SM5')

    # Redraw explicitly. In performance mode the branch above does not run,
    # so nothing else would refresh the page and the card would keep showing
    # the old launch argument state after it had already changed on disk.
    Request-GTFortniteRefresh
}

function Request-GTFortniteRefresh {
    <#
        Redraws after the current event finishes. A dropdown that rebuilt the
        page from inside its own SelectionChanged would be destroying the
        control mid-event while its popup is still closing.
    #>
    $script:U.Win.Dispatcher.BeginInvoke(
        [System.Windows.Threading.DispatcherPriority]::Background,
        [action] { Show-GTFortnitePage }) | Out-Null
}

function Show-GTFortnite {
    $script:S.Page = 'fortnite'
    $fn = $script:S.Fortnite
    Set-GTHeader -Title 'Fortnite' -Sub (Get-GTRealPath $fn.Exe) -Icon $script:S.FortniteIcon -Back $true
    $script:U.TabBar.Visibility = 'Collapsed'
    $script:S.LastTab = 'fortnite'
    Show-GTFortnitePage
}

function Show-GTFortnitePage {
    <# Scroll survives a redraw, the same reason Show-GTApexTab preserves it. #>
    $script:S.PendingScroll = $script:U.PageScroll.VerticalOffset

    Clear-GTPage
    Clear-GTStatus
    Add-GTFortniteCards

    $script:U.PageScroll.Dispatcher.BeginInvoke(
        [System.Windows.Threading.DispatcherPriority]::Loaded,
        [action] { $script:U.PageScroll.ScrollToVerticalOffset([double]$script:S.PendingScroll) }) | Out-Null
}

function New-GTFnControl {
    <# The right hand control for one key, from its meta. #>
    param([Parameter(Mandatory)][string]$Key)

    $meta = $script:GTFnMeta[$Key]
    $cur = [string](Get-GTFnValue -Text $script:S.Fn.Text -Key $Key)
    $vkey = $Key

    if ($meta -and $meta.ContainsKey('Opts') -and $meta.Opts) {
        $opts = @()
        foreach ($o in $meta.Opts) { $opts += @{ V = $o.V; L = $o.L } }
        # A value the game wrote that is not in our list still has to be
        # selectable, or opening the dropdown would silently change it.
        if (-not ($meta.Opts | Where-Object { $_.V -eq $cur })) { $opts += @{ V = $cur; L = $cur } }
        return (New-GTDropdown -Options $opts -Selected $cur -OnChange {
                param($v) Set-GTFortniteKey $vkey $v
            }.GetNewClosure())
    }
    return (New-GTField -Value $cur -Width 190 -OnCommit {
            param($v) Set-GTFortniteKey $vkey $v
        }.GetNewClosure())
}

function Add-GTFortniteCards {
    $fn = $script:S.Fortnite
    $fs = $script:S.Fn

    if (-not $fs) {
        Add-GTPage (New-GTCard -Title 'GameUserSettings.ini not found' `
                -Desc 'Launch Fortnite once so it writes its config, then reopen GameTune.')
        Set-GTStatus 'No GameUserSettings.ini yet.' warn
        return
    }

    $txt = $fs.Text

    # --- Display ---------------------------------------------------------
    Add-GTPage (New-GTSection 'Display')

    $resPanel = New-Object System.Windows.Controls.StackPanel
    $resPanel.Orientation = 'Horizontal'
    $resPanel.HorizontalAlignment = 'Right'
    $rw = New-GTField -Value (Get-GTFnValue -Text $txt -Key 'ResolutionSizeX') -Width 90 -OnCommit {
        param($v) Set-GTFortniteKey 'ResolutionSizeX' $v
    }
    $rx = New-GTText 'x' 'Desc'
    $rx.Margin = '8,0,8,0'
    $rx.VerticalAlignment = 'Center'
    $rh = New-GTField -Value (Get-GTFnValue -Text $txt -Key 'ResolutionSizeY') -Width 90 -OnCommit {
        param($v) Set-GTFortniteKey 'ResolutionSizeY' $v
    }
    [void]$resPanel.Children.Add($rw)
    [void]$resPanel.Children.Add($rx)
    [void]$resPanel.Children.Add($rh)

    $lastW = Get-GTFnValue -Text $txt -Key 'LastUserConfirmedResolutionSizeX'
    $lastH = Get-GTFnValue -Text $txt -Key 'LastUserConfirmedResolutionSizeY'
    $resHint = 'ResolutionSizeX'
    if ($lastW -and $lastH) { $resHint += $script:GTSep + "last confirmed ${lastW}x${lastH}" }
    Add-GTPage (New-GTCard -Title 'Resolution' -Hint $resHint -Control $resPanel)

    $modeOpts = @()
    foreach ($o in $script:GTFnMeta['FullscreenMode'].Opts) { $modeOpts += @{ V = $o.V; L = $o.L } }
    Add-GTPage (New-GTCard -Title 'Display mode' `
            -Hint ('FullscreenMode' + $script:GTSep + 'also writes PreferredFullscreenMode and LastConfirmedFullscreenMode') `
            -Control (New-GTPills -Selected (Get-GTFnValue -Text $txt -Key 'FullscreenMode') -Options $modeOpts -OnChange {
                param($v) Set-GTFortniteKey 'FullscreenMode' $v
            }))

    Add-GTPage (New-GTCard -Title 'Frame rate cap' -Hint 'FrameRateLimit' `
            -Control (New-GTField -Value (Get-GTFnWholePart (Get-GTFnValue -Text $txt -Key 'FrameRateLimit')) -Width 130 -OnCommit {
                param($v) Set-GTFortniteFpsCap -Entered $v
            }) `
            -Message (New-GTMessage 'Cap at your refresh rate, or 3 below it if you run G-Sync.' warn))

    Add-GTPage (New-GTCard -Title 'Show frame rate' -Hint 'bShowFPS' `
            -Control (New-GTSwitch -Checked ((Get-GTFnValue -Text $txt -Key 'bShowFPS') -eq 'True') -OnChange {
                param($on) Set-GTFortniteKey 'bShowFPS' $(if ($on) { 'True' } else { 'False' })
            }))

    # --- GPU -------------------------------------------------------------
    Add-GTPage (New-GTSection 'GPU')

    $reflexOpts = @()
    foreach ($o in $script:GTFnMeta['LatencyTweak2'].Opts) { $reflexOpts += @{ V = $o.V; L = $o.L } }
    Add-GTPage (New-GTCard -Title 'NVIDIA Reflex' -Hint 'LatencyTweak2' `
            -Desc ('On: reduces latency' + $script:GTSep + 'On + Boost: improves a GPU bottleneck') `
            -Control (New-GTPills -Selected (Get-GTFnValue -Text $txt -Key 'LatencyTweak2') -Options $reflexOpts -OnChange {
                param($v) Set-GTFortniteKey 'LatencyTweak2' $v
            }))

    <#
        Performance mode and the DirectX version are two separate choices
        that share one key. es31 is Fortnite's own low spec renderer;
        SM5 and SM6 are DX11 and DX12. Splitting them into two controls
        keeps "Performance mode" meaning what it means in the game.
    #>
    $level = [string](Get-GTFnValue -Text $txt -Key 'PreferredFeatureLevel')
    $perfOn = ($level -eq 'es31')
    $dxFlag = Test-GTFnDx11 -Fortnite $fn
    # While performance mode is on the key cannot also say SM5 or SM6, so
    # the launch argument is what remembers which version was picked.
    $dxSel = if ($perfOn) { if ($dxFlag) { 'SM5' } else { 'SM6' } }
    elseif ($level -eq 'SM5') { 'SM5' } else { 'SM6' }

    Add-GTPage (New-GTCard -Title 'Performance mode' `
            -Hint ('PreferredFeatureLevel=es31' + $script:GTSep + 'pick the backend below') `
            -Control (New-GTSwitch -Checked $perfOn -OnChange {
                param($on) Set-GTFortnitePerfMode -On $on
            }))

    $dxOpts = @(@{ V = 'SM5'; L = 'DirectX 11' }, @{ V = 'SM6'; L = 'DirectX 12' })
    # Only DX11 performance mode is worth calling out: it is the one that
    # needs a launch argument rather than the config key alone. DX12 is what
    # performance mode does on its own, so it needs no explaining.
    $dxMsg = $null
    if ($perfOn -and $dxFlag) {
        $dxMsg = New-GTMessage ('DirectX 11 performance mode is active. ' +
            $script:GTFnDx11Flag + ' is set in the Epic Games Launcher.') good
    }
    # The launch argument only exists on the DirectX 11 side, so it is only
    # named there. DirectX 12 is the config key on its own.
    $dxHint = if ($dxSel -eq 'SM5') { $script:GTFnDx11Flag + $script:GTSep + 'Epic Games Launcher launch arguments' }
    else { 'PreferredFeatureLevel' }
    Add-GTPage (New-GTCard -Title 'DirectX version' -Message $dxMsg `
            -Desc 'DirectX 12 gives higher average frame rates. DirectX 11 gives better 1% lows.' `
            -Hint $dxHint `
            -Control (New-GTPills -Selected $dxSel -Options $dxOpts -OnChange {
                param($v) Set-GTFortniteDxVersion -Level $v
            }))

    # --- Preset ----------------------------------------------------------
    Add-GTPage (New-GTSection 'Preset')

    $lockSwitch = New-GTSwitch -Checked $fs.ReadOnly -OnChange {
        param($on)
        Invoke-GTSafe {
            [void](Set-GTReadOnly -Path $script:S.Fn.Path -ReadOnly $on)
            $script:S.Fn.ReadOnly = $on
        } $(if ($on) { 'GameUserSettings.ini locked read-only.' } else { 'GameUserSettings.ini unlocked.' })
        Request-GTFortniteRefresh
    }
    Add-GTPage (New-GTCard -Title 'Lock GameUserSettings.ini' -Control $lockSwitch `
            -Desc 'Fortnite rewrites this file every time it exits. Locking it makes the settings stick.' `
            -Message (New-GTMessage 'While locked the in-game menu cannot save video settings or other miscellaneous settings.' warn))

    $applyBtn = New-GTButton -Text 'Optimize GameUserSettings.ini' -Style 'Accent' -OnClick {
        if (-not (Test-GTFortniteWritable)) { return }
        $res = Set-GTFortnitePreset -Text $script:S.Fn.Text
        if ($res.Count -eq 0) {
            Set-GTStatus 'Already matches the preset.' good
            return
        }
        $script:S.Fn.Text = $res.Text
        Save-GTFortnite
        $script:S.Fn.Differs = Get-GTFortnitePresetDiff -Text $res.Text
        Set-GTStatus "$($res.Count) setting$(if($res.Count -ne 1){'s'}) changed in GameUserSettings.ini." good
        Show-GTFortnitePage
    }
    $differs = Get-GTFortnitePresetDiff -Text $txt
    $presetMsg = if ($differs -gt 0) {
        New-GTMessage "$differs setting$(if($differs -ne 1){'s differ'}else{' differs'}) from the preset." warn
    } else {
        New-GTMessage 'Matches the preset.' good
    }
    Add-GTPage (New-GTCard -Title 'Optimize GameUserSettings.ini' -Control $applyBtn -Message $presetMsg `
            -Hint 'Resolution, display mode and the frame rate cap are left as you set them.')

    # --- Fine tuning -----------------------------------------------------
    Add-GTPage (New-GTSection 'Fine tuning')
    if (-not $script:S.FnOpen) { $script:S.FnOpen = @{} }

    foreach ($grp in $script:GTFnGroups) {
        $gname = $grp.Name
        $present = @($grp.Keys | Where-Object { $null -ne (Get-GTFnValue -Text $txt -Key $_) })
        if ($present.Count -eq 0) { continue }

        $isOpen = [bool]$script:S.FnOpen[$gname]
        $openMap = $script:S.FnOpen
        Add-GTPage (New-GTGroupHeader -Text $gname -Note "$($present.Count) settings" -Open $isOpen -OnClick {
                $openMap[$gname] = -not $openMap[$gname]
                Show-GTFortnitePage
            }.GetNewClosure())

        if (-not $isOpen) { continue }

        foreach ($k in $present) {
            $meta = $script:GTFnMeta[$k]
            $hint = '[' + (Get-GTFnSection $k) + ']' + $script:GTSep + $k
            Add-GTPage (New-GTCard -Title $meta.L -Desc $meta.D -Hint $hint `
                    -Control (New-GTFnControl -Key $k))
        }
    }

    if (Test-GTFortniteRunning) {
        Set-GTStatus 'Fortnite is running. Close it before changing settings.' warn
    }
}

# ------------------------------------------------------------- cs2 page --
<#
    Three tabs, because CS2 has a console and a hand-written cfg. That is
    the same thing that put Apex on four.

        Video settings      cs2_video.txt, through 05-VideoConfig.ps1
        Autoexec            game\csgo\cfg\autoexec.cfg, through 04-Cfg.ps1
        Crosshair workshop  crosshairs, written into that same autoexec

    Unlike Apex there is no mirroring between the two files. Apex's autoexec
    re-runs every videoconfig value at load, so a change there has to be
    carried across or it does nothing. CS2's video keys are the video
    panel's own storage and are not known to be settable from the console at
    runtime, so the lock switch is the mechanism, not a cfg copy.
#>

function Test-GTCs2Writable {
    <# Blocks writes while the game is running; it would lose them on exit. #>
    if (Test-GTCs2Running) {
        Set-GTStatus 'CS2 is running. Close it before changing settings.' warn
        return $false
    }
    return $true
}

# --- writes ---------------------------------------------------------------
function Save-GTCs2Video {
    <# Writes the config, stepping around a read-only lock we may have set. #>
    $vs = $script:S.Cs2Video
    $text = ConvertTo-GTVideoConfig $vs.Table $vs.Shape
    Invoke-GTSafe {
        $wasRo = Test-GTReadOnly -Path $vs.Path
        if ($wasRo) { [void](Set-GTReadOnly -Path $vs.Path -ReadOnly $false) }
        Save-GTFileWithBackup -Key 'cs2.video' -Path $vs.Path -Text $text
        if ($wasRo) { [void](Set-GTReadOnly -Path $vs.Path -ReadOnly $true) }
        $script:S.Cs2Video.Text = $text
    } 'cs2_video.txt saved.'
}

function Save-GTCs2Boot {
    <# boot.vcfg, the CPU cores usage preference. Same engine as the video config. #>
    $b = $script:S.Cs2Boot
    $text = ConvertTo-GTVideoConfig $b.Table $b.Shape
    Invoke-GTSafe {
        Save-GTFileWithBackup -Key 'cs2.boot' -Path $b.Path -Text $text
        $script:S.Cs2Boot.Text = $text
    } 'boot.vcfg saved.'
}

function Set-GTCs2ThreadPool {
    param([Parameter(Mandatory)][string]$Value)
    if (-not (Test-GTCs2Writable)) { return }
    if (-not $script:S.Cs2Boot) { return }
    $script:S.Cs2Boot.Table[$script:GTCs2ThreadPoolKey] = $Value
    Save-GTCs2Boot
    Request-GTCs2Refresh
}

function Save-GTCs2Cfg {
    Invoke-GTSafe {
        Save-GTFileWithBackup -Key 'cs2.autoexec' -Path $script:S.Cs2.AutoexecPath -Text $script:S.Cs2CfgText
        $script:S.Cs2CfgText0 = $script:S.Cs2CfgText
    } 'autoexec.cfg saved.'
}

function Set-GTCs2VideoKey {
    param([string]$Key, [string]$Value)
    if (-not (Test-GTCs2Writable)) { return }
    if (-not $script:S.Cs2Video.Table.Contains($Key)) {
        Set-GTStatus "cs2_video.txt has no key $Key on this PC." warn
        return
    }
    $script:S.Cs2Video.Table[$Key] = $Value
    Save-GTCs2Video
    $script:S.Cs2Video.Differs = Get-GTCs2PresetDiff -Table $script:S.Cs2Video.Table

    # Turning Reflex off means the launch options need -noreflex, so that is
    # carried across here rather than left for the player to remember.
    if ($Key -eq 'setting.r_low_latency') { [void](Sync-GTCs2NoReflex) }

    Request-GTCs2Refresh
}

function Set-GTCs2CfgKey {
    param([string]$Key, [string]$Value, [string]$Section, [string]$Comment)
    if (-not (Test-GTCs2Writable)) { return }
    $script:S.Cs2CfgText = Set-GTCvar -Text $script:S.Cs2CfgText -Key $Key -Value $Value `
        -AddUnder $Section -Comment $Comment
    Save-GTCs2Cfg
}

function Set-GTCs2Aa {
    <#
        Anti-aliasing is one choice and two keys. Both are written in one
        pass so the file is saved once and the pair can never disagree.
    #>
    param([Parameter(Mandatory)][string]$Choice)

    if (-not (Test-GTCs2Writable)) { return }
    $opt = $script:GTCs2AaOpts | Where-Object { $_.V -eq $Choice } | Select-Object -First 1
    if (-not $opt) { return }

    $t = $script:S.Cs2Video.Table
    if ($t.Contains($script:GTCs2AaKey)) { $t[$script:GTCs2AaKey] = $opt.Msaa }
    if ($t.Contains($script:GTCs2CmaaKey)) { $t[$script:GTCs2CmaaKey] = $opt.Cmaa }
    Save-GTCs2Video
    $script:S.Cs2Video.Differs = Get-GTCs2PresetDiff -Table $t
    Request-GTCs2Refresh
}

function Save-GTCs2Launch {
    <#
        Writes one launch option flag into localconfig.vdf.

        Steam has to be closed: it holds that file in memory and rewrites it
        wholesale on exit, so a change made underneath it is undone the next
        time it quits. Checked here rather than by disabling every switch,
        so clicking one always gives an answer and closing Steam while this
        page is open is picked up without a refresh.

        Returns $true when the write happened. -Quiet suppresses the status
        line for a sync the player did not ask for by hand.
    #>
    param(
        [Parameter(Mandatory)][string]$Pattern,
        [AllowEmptyString()][string]$Flag,
        [bool]$On,
        [string]$Success,
        [switch]$Quiet
    )

    if ($null -eq $script:S.Cs2Launch) {
        if (-not $Quiet) { Set-GTStatus 'Steam has no saved settings for CS2 yet. Launch it once from Steam first.' warn }
        return $false
    }
    if (Test-GTSteamRunning) {
        if (-not $Quiet) { Set-GTStatus 'Steam is open. Close it completely, then set this again.' warn }
        return $false
    }
    $user = $script:S.Cs2LaunchUser
    if (-not $user) {
        if (-not $Quiet) { Set-GTStatus 'Steam has no saved settings for CS2 yet. Launch it once from Steam first.' warn }
        return $false
    }

    $text = Read-GTText $user.LocalConfig
    if (-not $text) {
        if (-not $Quiet) { Set-GTStatus 'Could not read localconfig.vdf.' error }
        return $false
    }

    $opts = Set-GTCs2LaunchToken -Options $script:S.Cs2Launch -Pattern $Pattern -Flag $Flag -On $On
    if ($opts -ceq [string]$script:S.Cs2Launch) { return $true }

    $new = Set-GTSteamLaunchOptions -Text $text -AppId $script:GTCs2AppId -Value $opts
    if ($null -eq $new) {
        if (-not $Quiet) { Set-GTStatus 'Could not find CS2 inside localconfig.vdf.' error }
        return $false
    }

    $ok = Invoke-GTSafe {
        Save-GTFileWithBackup -Key 'steam.localconfig' -Path $user.LocalConfig -Text $new
    } $(if ($Quiet) { $null } else { $Success })
    if ($ok) { $script:S.Cs2Launch = $opts }
    return $ok
}

function Set-GTCs2LaunchFlag {
    param([Parameter(Mandatory)][string]$Id, [bool]$On)

    $opt = $script:GTCs2Launch | Where-Object { $_.Id -eq $Id } | Select-Object -First 1
    if (-not $opt) { return }
    [void](Save-GTCs2Launch -Pattern $opt.Rx -Flag $opt.Flag -On $On `
            -Success $("$($opt.Flag) " + $(if ($On) { 'added to' } else { 'removed from' }) + ' the Steam launch options.'))
    Request-GTCs2Refresh
}

function Set-GTCs2Renderer {
    <# The renderer is the -vulkan launch option, not anything on disk. #>
    param([Parameter(Mandatory)][string]$Choice)

    [void](Save-GTCs2Launch -Pattern $script:GTCs2VulkanRx -Flag $script:GTCs2VulkanFlag `
            -On ($Choice -eq 'vk') `
            -Success $(if ($Choice -eq 'vk') { 'Vulkan set in Steam launch options.' } else { 'DirectX 11 set in Steam launch options.' }))
    Request-GTCs2Refresh
}

function Sync-GTCs2NoReflex {
    <#
        -noreflex belongs in the launch options exactly when Reflex is off in
        cs2_video.txt, so it follows that card instead of being a second
        switch that can disagree with it.

        Quiet, because this rides along with a change the player made on the
        other tab. When Steam is open the write cannot happen and the Launch
        options tab says so rather than this one interrupting.
    #>
    $off = ([string]$script:S.Cs2Video.Table['setting.r_low_latency'] -eq '0')
    return (Save-GTCs2Launch -Pattern $script:GTCs2NoReflex.Rx -Flag $script:GTCs2NoReflex.Flag -On $off -Quiet)
}

function Test-GTCs2NoReflexInStep {
    <# Whether the launch options currently agree with the Reflex card. #>
    if ($null -eq $script:S.Cs2Launch -or -not $script:S.Cs2Video) { return $true }
    $off = ([string]$script:S.Cs2Video.Table['setting.r_low_latency'] -eq '0')
    return ((Test-GTCs2LaunchFlag -Options $script:S.Cs2Launch -Pattern $script:GTCs2NoReflex.Rx) -eq $off)
}

function Request-GTCs2Refresh {
    <#
        Redraws the tab after the current event finishes. A dropdown that
        rebuilt the page from inside its own SelectionChanged would be
        destroying the control mid-event while its popup is still closing.
    #>
    $script:U.Win.Dispatcher.BeginInvoke(
        [System.Windows.Threading.DispatcherPriority]::Background,
        [action] { Show-GTCs2Tab }) | Out-Null
}

# --- shell ----------------------------------------------------------------
function Show-GTCs2 {
    $script:S.Page = 'cs2'
    $cs2 = $script:S.Cs2
    Set-GTHeader -Title 'Counter-Strike 2' -Sub (Get-GTRealPath $cs2.Exe) -Icon $script:S.Cs2Icon -Back $true

    $script:U.TabBar.Children.Clear()
    $script:U.TabBar.Visibility = 'Visible'
    $tabs = @(
        @{ Id = 'video'; L = 'Video settings' }
        @{ Id = 'autoexec'; L = 'Autoexec' }
        @{ Id = 'crosshair'; L = 'Crosshair workshop' }
        @{ Id = 'launch'; L = 'Launch options' }
    )
    if (-not $script:S.Cs2Tab) { $script:S.Cs2Tab = 'video' }
    # Apex reads this to decide whether to keep its scroll, so arriving from
    # another game's page has to invalidate it.
    $script:S.LastTab = 'cs2'

    foreach ($t in $tabs) {
        $rb = New-Object System.Windows.Controls.RadioButton
        $rb.Style = $script:U.Win.FindResource('Tab')
        $rb.GroupName = 'cs2tabs'
        $rb.Content = $t.L
        $rb.Tag = $t.Id
        if ($t.Id -eq $script:S.Cs2Tab) { $rb.IsChecked = $true }
        # No closure: this handler needs $script: scope and only reads the
        # tab id off the sender, so it captures nothing.
        $rb.Add_Checked({
                param($sn, $e)
                $script:S.Cs2Tab = $sn.Tag
                Show-GTCs2Tab
            })
        [void]$script:U.TabBar.Children.Add($rb)
    }

    Show-GTCs2Tab
}

function Show-GTCs2Tab {
    <#
        Rebuilds the current tab. Scroll survives a redraw for the same
        reason it does on Apex: almost every control redraws after it
        writes, and jumping to the top each time would throw you back to
        the start of the list. Only an actual tab change starts at the top.
    #>
    $sameTab = ($script:S.Cs2LastTab -eq $script:S.Cs2Tab)
    $script:S.PendingScroll = if ($sameTab) { $script:U.PageScroll.VerticalOffset } else { 0.0 }

    # A value panel is a Popup with its own window, so it does not go away
    # with the controls under it. Shut it before the page is torn down.
    Close-GTCs2XhPanels

    Clear-GTPage
    Clear-GTStatus
    switch ($script:S.Cs2Tab) {
        'autoexec' { Show-GTCs2Autoexec }
        'crosshair' { Show-GTCs2Crosshair }
        'launch' { Show-GTCs2Launch }
        default { Show-GTCs2Video }
    }
    $script:S.Cs2LastTab = $script:S.Cs2Tab

    $script:U.PageScroll.Dispatcher.BeginInvoke(
        [System.Windows.Threading.DispatcherPriority]::Loaded,
        [action] { $script:U.PageScroll.ScrollToVerticalOffset([double]$script:S.PendingScroll) }) | Out-Null
}

# --- tab 1: video ---------------------------------------------------------
function New-GTCs2Control {
    <# The right hand control for one video key, from its meta. #>
    param([Parameter(Mandatory)][string]$Key)

    $meta = $script:GTCs2VideoMeta[$Key]
    $cur = [string]$script:S.Cs2Video.Table[$Key]
    $vkey = $Key

    if ($meta -and $meta.ContainsKey('Opts') -and $meta.Opts) {
        $opts = @()
        foreach ($o in $meta.Opts) {
            $lbl = $o
            if ($meta.ContainsKey('Names') -and $meta.Names -and $meta.Names.ContainsKey($o)) { $lbl = $meta.Names[$o] }
            $opts += @{ V = $o; L = "$lbl" }
        }
        # A value the game wrote that is not in our list still has to be
        # selectable, or opening the dropdown would silently change it.
        if ($meta.Opts -notcontains $cur) { $opts += @{ V = $cur; L = "$cur" } }

        return (New-GTDropdown -Options $opts -Selected $cur -OnChange {
                param($v) Set-GTCs2VideoKey $vkey $v
            }.GetNewClosure())
    }
    return (New-GTField -Value $cur -Width 130 -OnCommit {
            param($v) Set-GTCs2VideoKey $vkey $v
        }.GetNewClosure())
}

function Show-GTCs2Video {
    $vs = $script:S.Cs2Video
    $m = $script:S.Machine

    if (-not $vs) {
        Add-GTPage (New-GTCard -Title 'cs2_video.txt not found' `
                -Desc 'Launch CS2 once so it writes its video config, then reopen GameTune.')
        Set-GTStatus 'No cs2_video.txt yet.' warn
        return
    }

    $t = $vs.Table

    # --- Display ---------------------------------------------------------
    Add-GTPage (New-GTSection 'Display')

    $resPanel = New-Object System.Windows.Controls.StackPanel
    $resPanel.Orientation = 'Horizontal'
    $resPanel.HorizontalAlignment = 'Right'
    $rw = New-GTField -Value $t['setting.defaultres'] -Width 90 -OnCommit {
        param($v) Set-GTCs2VideoKey 'setting.defaultres' $v
    }
    $rx = New-GTText 'x' 'Desc'
    $rx.Margin = '8,0,8,0'
    $rx.VerticalAlignment = 'Center'
    $rh = New-GTField -Value $t['setting.defaultresheight'] -Width 90 -OnCommit {
        param($v) Set-GTCs2VideoKey 'setting.defaultresheight' $v
    }
    [void]$resPanel.Children.Add($rw)
    [void]$resPanel.Children.Add($rx)
    [void]$resPanel.Children.Add($rh)

    # CS2 stores refresh rate as a fraction, which is how a 500 Hz panel and
    # a 59.94 Hz one both come out exact.
    $num = $t['setting.refreshrate_numerator']
    $den = $t['setting.refreshrate_denominator']
    $hz = 0
    $resHint = 'setting.defaultres'
    if ($num -and $den -and $den -ne '0') {
        $hz = [int][math]::Round(([double]$num / [double]$den), 0)
        $resHint += $script:GTSep + "game reports $hz Hz"
    }
    Add-GTPage (New-GTCard -Title 'Resolution' -Hint $resHint -Control $resPanel)

    # Display mode is two keys. Fullscreen has no border either, so
    # nowindowborder alone does not separate the three.
    $mode = if ($t['setting.fullscreen'] -eq '1') { 'fs' }
    elseif ($t['setting.nowindowborder'] -eq '1') { 'bl' } else { 'win' }
    $modePills = New-GTPills -Selected $mode -Options @(
        @{ V = 'fs'; L = 'Fullscreen' }, @{ V = 'bl'; L = 'Fullscreen windowed' }, @{ V = 'win'; L = 'Windowed' }
    ) -OnChange {
        param($v)
        if (-not (Test-GTCs2Writable)) { return }
        switch ($v) {
            'fs' { $script:S.Cs2Video.Table['setting.fullscreen'] = '1'; $script:S.Cs2Video.Table['setting.nowindowborder'] = '1' }
            'bl' { $script:S.Cs2Video.Table['setting.fullscreen'] = '0'; $script:S.Cs2Video.Table['setting.nowindowborder'] = '1' }
            'win' { $script:S.Cs2Video.Table['setting.fullscreen'] = '0'; $script:S.Cs2Video.Table['setting.nowindowborder'] = '0' }
        }
        Save-GTCs2Video
        Request-GTCs2Refresh
    }
    Add-GTPage (New-GTCard -Title 'Display mode' `
            -Hint ('setting.fullscreen' + $script:GTSep + 'also writes setting.nowindowborder') `
            -Control $modePills)

    <#
        The frame rate cap. Not a video key: fps_max, in autoexec.cfg.

        No recommended default, in this game as in every other one here. The
        driver panel is named because a cap set there holds under load and
        an in-game one does not, and because a +fps_max in the launch options
        runs after autoexec.cfg and wins, which is worth saying before
        someone spends an evening on it.
    #>
    $panel = 'your GPU control panel'
    if ($m.GpuVendor -and $script:GTCs2FpsPanel.ContainsKey($m.GpuVendor)) { $panel = $script:GTCs2FpsPanel[$m.GpuVendor] }

    $capMsgs = New-Object System.Windows.Controls.StackPanel
    $capWarn = if ($hz -gt 0) { "Cap at $hz to match your refresh rate, or $($hz - 3) if you run G-Sync." }
    else { 'Cap at your refresh rate, or 3 below it if you run G-Sync.' }
    [void]$capMsgs.Children.Add((New-GTMessage $capWarn warn))
    $lo = [string]$script:S.Cs2Launch
    $loFps = [regex]::Match($lo, '(?i)\+fps_max\s+\S+')
    if ($loFps.Success) {
        [void]$capMsgs.Children.Add((New-GTMessage (
                    'Your Steam launch options set ' + $loFps.Value +
                    ', which runs after autoexec.cfg and wins.') warn))
    }

    $capNow = Get-GTCvar -Text $script:S.Cs2CfgText -Key $script:GTCs2FpsKey
    Add-GTPage (New-GTCard -Title 'Frame rate cap' `
            -Desc "Cap in $panel instead. A driver cap holds under load." `
            -Hint ($script:GTCs2FpsKey + $script:GTSep + 'lives in autoexec.cfg') `
            -Message $capMsgs `
            -Control (New-GTField -Value $capNow -Width 130 -OnCommit {
                param($v)
                $v = ([string]$v).Trim()
                if ($v -and $v -notmatch '^\d+$') {
                    Set-GTStatus 'A frame rate cap has to be a whole number. 0 means uncapped.' warn
                    return
                }
                if (-not $v) { return }
                Set-GTCs2CfgKey $script:GTCs2FpsKey $v 'FPS'
                Request-GTCs2Refresh
            }))

    # --- GPU -------------------------------------------------------------
    Add-GTPage (New-GTSection 'GPU')

    $spec = Get-GTCs2Latency -Vendor $m.GpuVendor
    $curLat = [string]$t['setting.r_low_latency']
    $latOpts = @()
    $latHints = @()
    foreach ($o in $spec.Options) {
        $latOpts += @{ V = $o.V; L = $o.L }
        $latHints += ($o.L + ': ' + $o.H)
    }
    if (-not ($spec.Options | Where-Object { $_.V -eq $curLat })) { $latOpts += @{ V = $curLat; L = $curLat } }
    Add-GTPage (New-GTCard -Title $spec.Label `
            -Desc ($latHints -join $script:GTSep) `
            -Hint ('setting.r_low_latency' + $script:GTSep + $m.GpuName) `
            -Control (New-GTPills -Selected $curLat -Options $latOpts -OnChange {
                param($v) Set-GTCs2VideoKey 'setting.r_low_latency' $v
            }))

    <#
        Renderer. CS2 ships both backends and picks DirectX 11 unless the
        launch options say otherwise, so this card writes localconfig.vdf.
        $null means Steam has no block for CS2 yet, which is different from
        a block with no launch options in it.
    #>
    $renderer = if ($lo -match [regex]::Escape($script:GTCs2VulkanFlag)) { 'vk' } else { 'dx11' }
    $steamUp = Test-GTSteamRunning
    $rendMsg = if ($null -eq $script:S.Cs2Launch) {
        New-GTMessage 'Steam has no saved settings for CS2 yet. Launch it once from Steam first.' warn
    } elseif ($steamUp) {
        New-GTMessage 'Steam is open. Close it before changing this, or it will undo the change when it exits.' warn
    } else {
        $null
    }
    Add-GTPage (New-GTCard -Title 'Renderer' `
            -Desc 'CS2 ships rendersystemdx11.dll and rendersystemvulkan.dll.' `
            -Hint ($script:GTCs2VulkanFlag + $script:GTSep + 'Steam launch options') `
            -Message $rendMsg `
            -Control (New-GTPills -Selected $renderer -Enabled ($null -ne $script:S.Cs2Launch) -Options @(
                @{ V = 'dx11'; L = 'DirectX 11' }, @{ V = 'vk'; L = 'Vulkan' }
            ) -OnChange {
                param($v) Set-GTCs2Renderer -Choice $v
            }))

    <#
        --- CPU ---

        Its own block rather than a line in GPU, because it is neither the
        graphics card nor the same file. Only shown when CS2 has actually
        written boot.vcfg; on a CPU with one kind of core the setting has
        nothing to choose between, and the card says so instead of being
        hidden, because the game still offers it.
    #>
    $boot = $script:S.Cs2Boot
    if ($boot -and $boot.Table.Contains($script:GTCs2ThreadPoolKey)) {
        Add-GTPage (New-GTSection 'CPU')

        $tpOpts = @()
        foreach ($o in $script:GTCs2ThreadPool) { $tpOpts += @{ V = $o.V; L = $o.L } }
        $tpCur = [string]$boot.Table[$script:GTCs2ThreadPoolKey]
        if (-not ($script:GTCs2ThreadPool | Where-Object { $_.V -eq $tpCur })) {
            $tpOpts += @{ V = $tpCur; L = $tpCur }
        }

        $tpDesc = $null
        $tpMsg = $null
        if ($m.Hybrid) {
            $tpDesc = "This PC reports $($m.PCores) performance cores and $($m.ECores) efficiency cores."
            # The game's own info string says so, and it is the whole reason
            # a value that looks applied can appear to do nothing.
            $tpMsg = New-GTMessage 'Takes effect the next time CS2 starts.' info
        } else {
            $tpMsg = New-GTMessage 'This CPU reports one kind of core, so there is nothing here to choose between.' warn
        }

        Add-GTPage (New-GTCard -Title 'CPU cores usage preference' -Desc $tpDesc -Message $tpMsg `
                -Hint ($script:GTCs2ThreadPoolKey + $script:GTSep + 'game\csgo\cfg\boot.vcfg') `
                -Control (New-GTDropdown -Options $tpOpts -Selected $tpCur -Width 220 -Enabled $m.Hybrid -OnChange {
                        param($v) Set-GTCs2ThreadPool -Value $v
                    }))
    }

    # --- Preset ----------------------------------------------------------
    Add-GTPage (New-GTSection 'Preset')

    $lockSwitch = New-GTSwitch -Checked $vs.ReadOnly -OnChange {
        param($on)
        Invoke-GTSafe {
            [void](Set-GTReadOnly -Path $script:S.Cs2Video.Path -ReadOnly $on)
            $script:S.Cs2Video.ReadOnly = $on
        } $(if ($on) { 'cs2_video.txt locked read-only.' } else { 'cs2_video.txt unlocked.' })
        Request-GTCs2Refresh
    }
    Add-GTPage (New-GTCard -Title 'Lock cs2_video.txt' -Control $lockSwitch `
            -Desc 'CS2 rewrites this file every time it exits. Locking it makes the settings stick.' `
            -Message (New-GTMessage 'While locked the in-game video menu cannot save anything, including resolution and display mode.' warn))

    $applyBtn = New-GTButton -Text 'Optimize cs2_video.txt' -Style 'Accent' -OnClick {
        if (-not (Test-GTCs2Writable)) { return }
        $n = Set-GTCs2Preset -Table $script:S.Cs2Video.Table
        if ($n -eq 0) {
            Set-GTStatus 'Already matches the preset.' good
            return
        }
        Save-GTCs2Video
        $script:S.Cs2Video.Differs = Get-GTCs2PresetDiff -Table $script:S.Cs2Video.Table
        Set-GTStatus "$n setting$(if($n -ne 1){'s'}) changed in cs2_video.txt." good
        Show-GTCs2Tab
    }
    # Recomputed per render: editing anything in Fine tuning changes it.
    $differs = Get-GTCs2PresetDiff -Table $t
    $presetMsg = if ($differs -gt 0) {
        New-GTMessage "$differs setting$(if($differs -ne 1){'s differ'}else{' differs'}) from the preset." warn
    } else {
        New-GTMessage 'Matches the preset.' good
    }
    Add-GTPage (New-GTCard -Title 'Optimize cs2_video.txt' -Control $applyBtn -Message $presetMsg `
            -Hint 'Resolution, refresh rate, display mode and monitor are left as you set them.')

    # --- Fine tuning -----------------------------------------------------
    Add-GTPage (New-GTSection 'Fine tuning')
    if (-not $script:S.Cs2Open) { $script:S.Cs2Open = @{} }

    foreach ($grp in $script:GTCs2VideoGroups) {
        $gname = $grp.Name
        $present = @($grp.Keys | Where-Object { $t.Contains($_) })
        if ($present.Count -eq 0) { continue }

        $isOpen = [bool]$script:S.Cs2Open[$gname]
        $openMap = $script:S.Cs2Open
        Add-GTPage (New-GTGroupHeader -Text $gname -Note "$($present.Count) settings" -Open $isOpen -OnClick {
                $openMap[$gname] = -not $openMap[$gname]
                Show-GTCs2Tab
            }.GetNewClosure())

        if (-not $isOpen) { continue }

        foreach ($k in $present) {
            $meta = $script:GTCs2VideoMeta[$k]

            # Anti-aliasing is the one card that is not one key.
            if ($k -eq $script:GTCs2AaKey) {
                $aaOpts = @()
                foreach ($o in $script:GTCs2AaOpts) { $aaOpts += @{ V = $o.V; L = $o.L } }
                Add-GTPage (New-GTCard -Title $meta.L `
                        -Hint ($script:GTCs2AaKey + $script:GTSep + 'also writes ' + $script:GTCs2CmaaKey) `
                        -Control (New-GTDropdown -Options $aaOpts -Selected (Get-GTCs2Aa -Table $t) -OnChange {
                            param($v) Set-GTCs2Aa -Choice $v
                        }))
                continue
            }

            Add-GTPage (New-GTCard -Title $meta.L -Desc $meta.D -Hint $k `
                    -Control (New-GTCs2Control -Key $k))
        }
    }

    if (Test-GTCs2Running) {
        Set-GTStatus 'CS2 is running. Close it before changing settings.' warn
    }
}

# --- tab 2: autoexec ------------------------------------------------------
function Show-GTCs2Autoexec {
    $cs2 = $script:S.Cs2

    $installed = Test-Path -LiteralPath $cs2.AutoexecPath
    $dirty = ($script:S.Cs2CfgText -cne $script:S.Cs2CfgText0)
    $lineCount = ($script:S.Cs2CfgText -split "\r?\n").Count
    $cvarCount = (Get-GTCvarAll $script:S.Cs2CfgText).Count

    $chips = @()
    $chips += (New-GTChip $(if ($installed) { 'Installed' } else { 'Not installed' }) $(if ($installed) { 'on' } else { 'ghost' }))
    if ($dirty) { $chips += (New-GTChip 'Unsaved' 'pend') }

    $discardBtn = New-GTButton -Text 'Discard edits' -Enabled $dirty -OnClick {
        $script:S.Cs2CfgText = $script:S.Cs2CfgText0
        Show-GTCs2Tab
        Set-GTStatus 'Edits discarded.' info
    }
    $saveBtn = New-GTButton -Text $(if ($installed) { 'Save' } else { 'Write to cfg folder' }) -Style 'Accent' -OnClick {
        if (-not (Test-GTCs2Writable)) { return }
        Save-GTCs2Cfg
        Show-GTCs2Tab
    }

    <#
        CS2 runs autoexec.cfg at startup without a +exec in the launch
        options. Proved rather than assumed: values that only this file sets
        turn up in the game-written machine and user convars.
    #>
    Add-GTPage (New-GTSection 'Config')
    Add-GTPage (New-GTCard -Title 'autoexec.cfg' -Chips $chips `
            -Desc "$cvarCount settings$($script:GTSep)$lineCount lines. Saving backs up the existing file first." `
            -Hint (Get-GTRealPath $cs2.AutoexecPath) `
            -Control (New-GTRow @($discardBtn, $saveBtn)))

    Add-GTPage (New-GTSection 'Editor')
    Add-GTPage (New-GTCs2Workbench)
}

function New-GTCs2Workbench {
    <#
        The editor pane and the library beside it, the same shape the Apex
        tab uses. The text is authoritative: clicking a value in the library
        rewrites that one line, so hand-written comments and ordering are
        never disturbed.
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

    $lines = $script:S.Cs2CfgText -split "\r?\n"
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
    $ed.Text = $script:S.Cs2CfgText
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
            $script:S.Cs2CfgText = $ctl.Text
        })
    $script:U.Cs2Editor = $ed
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

    if (-not $script:U.Cs2Search) {
        $sb = New-Object System.Windows.Controls.TextBox
        $sb.Style = $script:U.Win.FindResource('Field')
        $sb.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
        $sb.Add_TextChanged({
                Update-GTCs2Library
                if ($script:U.Cs2SearchHint) {
                    $script:U.Cs2SearchHint.Visibility =
                    $(if ($script:U.Cs2Search.Text) { 'Collapsed' } else { 'Visible' })
                }
            })
        $script:U.Cs2Search = $sb
    }
    # The box outlives the page it sits on, so detach it from the panel the
    # last render built or WPF refuses to re-parent it.
    if ($script:U.Cs2Search.Parent -is [System.Windows.Controls.Decorator]) {
        $script:U.Cs2Search.Parent.Child = $null
    } elseif ($script:U.Cs2Search.Parent -is [System.Windows.Controls.Panel]) {
        [void]$script:U.Cs2Search.Parent.Children.Remove($script:U.Cs2Search)
    }

    # WPF has no placeholder, so a label sits behind the empty box.
    $searchStack = New-Object System.Windows.Controls.Grid
    [void]$searchStack.Children.Add($script:U.Cs2Search)
    $ph = New-Object System.Windows.Controls.TextBlock
    $ph.Text = 'Search settings...'
    $ph.FontFamily = $script:U.Cs2Search.FontFamily
    $ph.FontSize = $script:U.Cs2Search.FontSize
    $ph.Foreground = Get-GTBrush $script:GTC.Dim
    $ph.Margin = New-Object System.Windows.Thickness(10, 0, 0, 0)
    $ph.VerticalAlignment = 'Center'
    $ph.HorizontalAlignment = 'Left'
    $ph.IsHitTestVisible = $false
    $ph.Visibility = $(if ($script:U.Cs2Search.Text) { 'Collapsed' } else { 'Visible' })
    $script:U.Cs2SearchHint = $ph
    [void]$searchStack.Children.Add($ph)

    $searchWrap.Child = $searchStack
    [void]$libStack.Children.Add($searchWrap)

    $libBody = New-Object System.Windows.Controls.StackPanel
    $libBody.Margin = New-Object System.Windows.Thickness(8)
    $script:U.Cs2Lib = $libBody
    [void]$libStack.Children.Add($libBody)

    $libBorder.Child = $libStack
    [System.Windows.Controls.Grid]::SetColumn($libBorder, 1)
    [void]$grid.Children.Add($libBorder)

    Update-GTCs2Library
    return $grid
}

function Update-GTCs2Library {
    <#
        Refills the library against the search box. Only this panel is
        rebuilt, so the search box keeps focus while typing.

        Sections come from the file's own banners. A CS2 autoexec writes
        them as "// ---------- FPS ----------" rather than Apex's four
        slashes, which is why 04-Cfg.ps1 knows both shapes.
    #>
    if (-not $script:U.Cs2Lib) { return }
    $script:U.Cs2Lib.Children.Clear()

    $q = ''
    if ($script:U.Cs2Search) { $q = $script:U.Cs2Search.Text }
    $q = $q.Trim()
    if (-not $script:S.Cs2LibOpen) { $script:S.Cs2LibOpen = @{} }

    $any = $false
    foreach ($sec in (Get-GTCfgSections $script:S.Cs2CfgText)) {
        $hits = @($sec.Keys | Where-Object { -not $q -or $_ -like "*$q*" })
        if ($hits.Count -eq 0) { continue }
        $any = $true

        # A search shows everything it matched; otherwise honour the fold.
        $open = if ($q) { $true } else { [bool]$script:S.Cs2LibOpen[$sec.Name] }
        $sname = $sec.Name
        $openMap = $script:S.Cs2LibOpen

        [void]$script:U.Cs2Lib.Children.Add(
            (New-GTGroupHeader -Text $sname -Note "$($hits.Count)" -Open $open -OnClick {
                    $openMap[$sname] = -not $openMap[$sname]
                    Update-GTCs2Library
                }.GetNewClosure()))

        if (-not $open) { continue }

        foreach ($k in $hits) {
            $bare = ($k -split '\s+')[0]
            $isBind = $bare -like 'bind*'
            $label = if ($isBind) { 'Bind ' + (($k -replace '^bind\S*\s*', '') -replace '"', '') } else { $bare }
            $cur = Get-GTCvar -Text $script:S.Cs2CfgText -Key $k

            $item = New-Object System.Windows.Controls.StackPanel
            $item.Margin = New-Object System.Windows.Thickness(6, 2, 6, 10)

            $nm = New-Object System.Windows.Controls.TextBlock
            $nm.Text = $label
            $nm.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
            $nm.FontSize = 12
            $nm.Foreground = Get-GTBrush $script:GTC.Text
            $nm.TextWrapping = 'Wrap'
            [void]$item.Children.Add($nm)

            $free = New-Object System.Windows.Controls.TextBlock
            $free.Text = if ($null -ne $cur) { "now `"$cur`"" } else { 'any value' }
            $free.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
            $free.FontSize = 11
            $free.Foreground = Get-GTBrush $script:GTC.Sub
            $free.Margin = New-Object System.Windows.Thickness(0, 3, 0, 0)
            $free.TextWrapping = 'Wrap'
            [void]$item.Children.Add($free)

            [void]$script:U.Cs2Lib.Children.Add($item)
        }
    }

    if (-not $any) {
        $empty = New-Object System.Windows.Controls.TextBlock
        $empty.Text = if ($q) { "Nothing matches `"$q`"." } else { 'No settings in this file yet.' }
        $empty.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
        $empty.FontSize = 12
        $empty.Foreground = Get-GTBrush $script:GTC.Sub
        $empty.Margin = New-Object System.Windows.Thickness(8)
        [void]$script:U.Cs2Lib.Children.Add($empty)
    }
}

# --- tab 3: crosshair workshop --------------------------------------------
<#
    One workshop builds a crosshair; everything already added collapses to a
    bar you can rebind or delete. One crosshair, one key, no toggling.

    Nothing here writes a file until "Add to autoexec.cfg" is pressed. The
    sliders, the code box and the preview are all in memory, which is what
    lets a drag redraw the picture on every tick without touching the disk.

    Every numeric value collapses to a button showing its number and opens
    into its own panel with the bar to drag, so twenty settings still read
    as a list rather than a wall of sliders. One panel is open at a time.
#>

function Get-GTCs2ChipStyle {
    <# Called from inside closures, where $script: is not reachable. #>
    param([bool]$On)
    return $script:U.Win.FindResource($(if ($On) { 'ChipOn' } else { 'ChipOff' }))
}

function Close-GTCs2XhPanels {
    <# Only one value panel is open at a time, so opening closes the rest. #>
    if (-not $script:U.Cs2XhPops) { return }
    foreach ($p in $script:U.Cs2XhPops) {
        $p.Pop.IsOpen = $false
        $p.Btn.Style = Get-GTCs2ChipStyle $false
    }
}

function Close-GTCs2XhPanelsUnlessOwned {
    <#
        Anything outside an open panel closes it. The value button itself is
        exempt: closing here would land before its own Click, which would
        then see a shut panel and open it straight back up.

        A click inside the panel never arrives here at all, because a Popup
        hosts its content in its own window rather than in this one.
    #>
    param($Source)
    if (-not $script:U.Cs2XhPops) { return }

    $node = $Source
    while ($node) {
        foreach ($p in $script:U.Cs2XhPops) { if ($p.Btn -eq $node) { return } }
        $node = if ($node -is [System.Windows.Media.Visual]) {
            [System.Windows.Media.VisualTreeHelper]::GetParent($node)
        } else { $null }
    }
    Close-GTCs2XhPanels
}

function Register-GTCs2XhDismiss {
    <#
        Wired to the window once for the life of the session, not per
        render: these are the only two handlers on this page that outlive
        the controls they close, and re-adding them every redraw would stack
        up a new one each time the tab is opened.
    #>
    if ($script:U.Cs2XhDismiss) { return }
    $script:U.Cs2XhDismiss = $true

    $script:U.Win.Add_PreviewMouseDown({
            param($sn, $e)
            Close-GTCs2XhPanelsUnlessOwned $e.OriginalSource
        })
    $script:U.Win.Add_PreviewKeyDown({
            param($sn, $e)
            if ($e.Key -eq 'Escape') { Close-GTCs2XhPanels }
        })
    # A Popup does not move with its target, so a scroll would leave one
    # floating over the wrong row.
    $script:U.PageScroll.Add_ScrollChanged({ Close-GTCs2XhPanels })
}

function Update-GTCs2XhDraft {
    <#
        Repaints the preview in place. Dragging a slider must not tear the
        tab down and rebuild it: that would drop the pointer mid-drag.
    #>
    if ($script:U.Cs2XhCanvas) {
        Update-GTCs2XhPreview -Canvas $script:U.Cs2XhCanvas -C $script:S.Cs2Xh.Draft.C
    }
}

function Sync-GTCs2XhEditor {
    <#
        Pushes the draft back out to every control. Used when a share code
        decodes: the code is then driving all twenty settings at once, and
        the alternative would be rebuilding the tab and taking the caret out
        of the box being typed into.
    #>
    if (-not $script:U.Cs2XhSync) { return }
    foreach ($fn in $script:U.Cs2XhSync) { & $fn }
}

function Update-GTCs2XhWrites {
    if (-not $script:U.Cs2XhWrites) { return }
    $lines = @(Get-GTCs2XhCfgLines -Crosshairs @($script:S.Cs2Xh.List))
    $script:U.Cs2XhWrites.Text = $(if ($lines.Count) { $lines -join "`n" } else { '// nothing added yet' })
}

function New-GTCs2XhCanvas {
    param([int]$Size = 150)
    $cv = New-Object System.Windows.Controls.Canvas
    $cv.Width = $Size
    $cv.Height = $Size
    $cv.ClipToBounds = $true
    # One flat grey. Nothing to read the crosshair against but the crosshair.
    $cv.Background = Get-GTBrush '#FF2E3236'
    return $cv
}

function Update-GTCs2XhPreview {
    <#
        Proportional, not pixel exact: the size CS2 actually draws depends on
        the resolution it is rendering at. Shape, gap, thickness, dot, T,
        outline and colour are all faithful, which is what you are checking
        before you bind a code to a key.
    #>
    param([Parameter(Mandatory)]$Canvas, [Parameter(Mandatory)][hashtable]$C)

    $Canvas.Children.Clear()
    $W = [double]$Canvas.Width
    $H = [double]$Canvas.Height
    $S = $W / 29.0                       # px per crosshair unit
    $cx = [math]::Round($W / 2)
    $cy = [math]::Round($H / 2)

    $th = [math]::Max(1, [math]::Round([double]$C.thickness * $S))
    $len = [math]::Max(1, [math]::Round([double]$C.size * $S * 2))
    $gap = [math]::Max(0, [math]::Round(([double]$C.gap + 5) * $S * 0.7))
    $half = [math]::Floor($th / 2)

    <#
        x, y, w, h per arm. Two things about this list are load bearing.

        A list rather than @( @(..) @(..) ): an array literal written over
        several lines is a statement list, and the pipeline unrolls each
        inner array into the outer one, so four arms arrive as sixteen
        loose numbers.

        Every element parenthesised: the comma operator binds tighter than
        arithmetic, so `$cx - $gap - $len, $cy - $half` is read as
        `$cx - $gap - ($len, $cy) - $half` and fails on an array.
    #>
    $rects = New-Object System.Collections.ArrayList
    [void]$rects.Add(@(($cx - $gap - $len), ($cy - $half), $len, $th))   # left
    [void]$rects.Add(@(($cx + $gap), ($cy - $half), $len, $th))          # right
    [void]$rects.Add(@(($cx - $half), ($cy + $gap), $th, $len))          # bottom
    if (-not $C.t) { [void]$rects.Add(@(($cx - $half), ($cy - $gap - $len), $th, $len)) }
    if ($C.dot) { [void]$rects.Add(@(($cx - $half), ($cy - $half), $th, $th)) }

    $add = {
        param($x, $y, $w, $h, $brush)
        if ($w -le 0 -or $h -le 0) { return }
        $r = New-Object System.Windows.Shapes.Rectangle
        $r.Width = $w
        $r.Height = $h
        $r.Fill = $brush
        [System.Windows.Controls.Canvas]::SetLeft($r, [double]$x)
        [System.Windows.Controls.Canvas]::SetTop($r, [double]$y)
        [void]$Canvas.Children.Add($r)
    }

    if ($C.outline) {
        $ol = [math]::Max(1, [math]::Round([double]$C.outlinethickness * $S * 0.4))
        $black = New-Object System.Windows.Media.SolidColorBrush(
            [System.Windows.Media.Color]::FromArgb(217, 0, 0, 0))
        foreach ($r in $rects) { & $add ($r[0] - $ol) ($r[1] - $ol) ($r[2] + $ol * 2) ($r[3] + $ol * 2) $black }
    }

    $rgb = Get-GTCs2XhColor -Crosshair $C
    $a = 255
    if ($C.usealpha) { $a = [math]::Max(0, [math]::Min(255, [int]$C.alpha)) }
    $fill = New-Object System.Windows.Media.SolidColorBrush(
        [System.Windows.Media.Color]::FromArgb($a, $rgb[0], $rgb[1], $rgb[2]))
    foreach ($r in $rects) { & $add $r[0] $r[1] $r[2] $r[3] $fill }
}

function New-GTCs2XhRow {
    <#
        One cvar: its name on the left, its value on the right as a button
        that opens the bar to drag. Booleans and the two short lists are
        chips instead, because a slider for three options is worse than
        three chips.
    #>
    param([Parameter(Mandatory)]$Field, [Parameter(Mandatory)][hashtable]$C)

    $f = $Field
    $fk = $f.K

    $root = New-Object System.Windows.Controls.StackPanel
    $root.Margin = New-Object System.Windows.Thickness(0, 0, 18, 0)

    $row = New-Object System.Windows.Controls.Grid
    $row.MinHeight = 32
    $cA = New-Object System.Windows.Controls.ColumnDefinition
    $cA.Width = New-Object System.Windows.GridLength(1, 'Star')
    $cB = New-Object System.Windows.Controls.ColumnDefinition
    $cB.Width = 'Auto'
    [void]$row.ColumnDefinitions.Add($cA)
    [void]$row.ColumnDefinitions.Add($cB)

    $lab = New-Object System.Windows.Controls.StackPanel
    $lab.Orientation = 'Horizontal'
    $lab.VerticalAlignment = 'Center'
    $ln = New-Object System.Windows.Controls.TextBlock
    $ln.Text = $f.L
    $ln.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
    $ln.FontSize = 12
    $ln.Foreground = Get-GTBrush $script:GTC.Sub
    $ln.ToolTip = $f.Cvar
    [void]$lab.Children.Add($ln)
    if ($f.ContainsKey('Only') -and $f.Only) {
        $lo = New-Object System.Windows.Controls.TextBlock
        $lo.Text = $f.Only
        $lo.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
        $lo.FontSize = 10
        $lo.Foreground = Get-GTBrush $script:GTC.Dim
        $lo.Margin = New-Object System.Windows.Thickness(8, 0, 0, 0)
        $lo.VerticalAlignment = 'Center'
        [void]$lab.Children.Add($lo)
    }
    [System.Windows.Controls.Grid]::SetColumn($lab, 0)
    [void]$row.Children.Add($lab)

    $slot = New-Object System.Windows.Controls.StackPanel
    $slot.Orientation = 'Horizontal'
    $slot.HorizontalAlignment = 'Right'
    $slot.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($slot, 1)
    [void]$row.Children.Add($slot)
    [void]$root.Children.Add($row)

    # ---- booleans ----
    if ($f.T -eq 'bool') {
        $btn = New-Object System.Windows.Controls.Button
        $btn.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
        $btn.FontSize = 11
        $btn.MinWidth = 54
        $btn.Cursor = 'Hand'
        $btn.Padding = New-Object System.Windows.Thickness(9, 4, 9, 4)
        $btn.Style = Get-GTCs2ChipStyle ([bool]$C[$fk])
        $btn.Content = $(if ($C[$fk]) { 'on' } else { 'off' })
        $btn.Add_Click({
                param($sn, $e)
                $C[$fk] = -not [bool]$C[$fk]
                $sn.Content = $(if ($C[$fk]) { 'on' } else { 'off' })
                $sn.Style = Get-GTCs2ChipStyle ([bool]$C[$fk])
                Update-GTCs2XhDraft
            }.GetNewClosure())
        [void]$slot.Children.Add($btn)

        [void]$script:U.Cs2XhSync.Add({
                $btn.Content = $(if ($C[$fk]) { 'on' } else { 'off' })
                $btn.Style = Get-GTCs2ChipStyle ([bool]$C[$fk])
            }.GetNewClosure())
        return $root
    }

    # ---- short lists ----
    if ($f.T -eq 'seg') {
        $wp = New-Object System.Windows.Controls.StackPanel
        $wp.Orientation = 'Horizontal'
        foreach ($o in $f.Opts) {
            $b = New-Object System.Windows.Controls.Button
            $b.Tag = $o
            $b.Content = $(if ($f.ContainsKey('Names') -and $f.Names.ContainsKey($o)) { $f.Names[$o] } else { $o })
            $b.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
            $b.FontSize = 11
            $b.MinWidth = 30
            $b.Cursor = 'Hand'
            $b.Margin = New-Object System.Windows.Thickness(0, 0, 4, 0)
            $b.Padding = New-Object System.Windows.Thickness(8, 4, 8, 4)
            $b.Style = Get-GTCs2ChipStyle ([string]$C[$fk] -eq [string]$o)
            $b.Add_Click({
                    param($sn, $e)
                    $C[$fk] = [string]$sn.Tag
                    foreach ($sib in $wp.Children) { $sib.Style = Get-GTCs2ChipStyle ([string]$sib.Tag -eq [string]$C[$fk]) }
                    Update-GTCs2XhDraft
                }.GetNewClosure())
            [void]$wp.Children.Add($b)
        }
        [void]$slot.Children.Add($wp)

        [void]$script:U.Cs2XhSync.Add({
                foreach ($sib in $wp.Children) { $sib.Style = Get-GTCs2ChipStyle ([string]$sib.Tag -eq [string]$C[$fk]) }
            }.GetNewClosure())
        return $root
    }

    <#
        The panel every numeric value opens into.

        A Popup, not a Border in the row. Inline it was part of the layout:
        opening one grew its grid row and pushed everything under it down,
        so the list moved while you were reaching for it. A Popup is drawn
        over the card instead and the settings behind it never move.

        A Popup does not follow its target when the page scrolls, so
        Show-GTCs2Crosshair closes them all on a scroll rather than leaving
        one hanging over the wrong row.
    #>
    $panel = New-Object System.Windows.Controls.Border
    $panel.Background = Get-GTBrush '#FF101010'
    $panel.BorderBrush = Get-GTBrush $script:GTC.Border
    $panel.BorderThickness = New-Object System.Windows.Thickness(1)
    $panel.CornerRadius = New-Object System.Windows.CornerRadius(6)
    $panel.Padding = New-Object System.Windows.Thickness(13, 10, 13, 12)
    $panel.Width = 250
    $body = New-Object System.Windows.Controls.StackPanel
    $panel.Child = $body

    $pop = New-Object System.Windows.Controls.Primitives.Popup
    $pop.Child = $panel
    $pop.Placement = 'Bottom'
    $pop.VerticalOffset = 7
    $pop.AllowsTransparency = $true
    # Closed by this page, not by WPF: with StaysOpen off the outside click
    # that closes it lands before the button's own Click, so clicking the
    # open button would close and immediately reopen it.
    $pop.StaysOpen = $true

    $btn = New-Object System.Windows.Controls.Button
    $btn.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
    $btn.FontSize = 11
    $btn.MinWidth = 62
    $btn.Cursor = 'Hand'
    $btn.Padding = New-Object System.Windows.Thickness(9, 4, 9, 4)
    $btn.Style = Get-GTCs2ChipStyle $false
    [void]$slot.Children.Add($btn)

    $pop.PlacementTarget = $btn
    $btn.Add_Click({
            param($sn, $e)
            $wasOpen = $pop.IsOpen
            Close-GTCs2XhPanels
            if (-not $wasOpen) {
                # Right edge to right edge, so the panel opens under the
                # number it belongs to instead of running off toward the
                # label. Read at open time: before layout the width is zero.
                $pop.HorizontalOffset = $sn.ActualWidth - $panel.Width
                $pop.IsOpen = $true
                $sn.Style = Get-GTCs2ChipStyle $true
            }
        }.GetNewClosure())
    [void]$script:U.Cs2XhPops.Add(@{ Btn = $btn; Pop = $pop })

    # ---- colour: three bars, one per channel ----
    if ($f.T -eq 'rgb') {
        $swatch = New-Object System.Windows.Controls.Border
        $swatch.Width = 12
        $swatch.Height = 12
        $swatch.CornerRadius = New-Object System.Windows.CornerRadius(3)
        $swatch.BorderBrush = Get-GTBrush '#FF000000'
        $swatch.BorderThickness = New-Object System.Windows.Thickness(1)
        $swatch.VerticalAlignment = 'Center'
        $swatch.Margin = New-Object System.Windows.Thickness(0, 0, 7, 0)
        $vt = New-Object System.Windows.Controls.TextBlock
        $vt.VerticalAlignment = 'Center'
        $content = New-Object System.Windows.Controls.StackPanel
        $content.Orientation = 'Horizontal'
        [void]$content.Children.Add($swatch)
        [void]$content.Children.Add($vt)
        $btn.Content = $content
        $btn.MinWidth = 112

        $bars = @{}
        $guard = @{ On = $false }

        $paint = {
            $eff = Get-GTCs2XhColor -Crosshair $C
            $vt.Text = ($eff -join ' ')
            $swatch.Background = New-Object System.Windows.Media.SolidColorBrush(
                [System.Windows.Media.Color]::FromRgb($eff[0], $eff[1], $eff[2]))
        }.GetNewClosure()

        foreach ($ch in @(@('r', 'R'), @('g', 'G'), @('b', 'B'))) {
            $cid = $ch[0]
            $line = New-Object System.Windows.Controls.Grid
            $q1 = New-Object System.Windows.Controls.ColumnDefinition
            $q1.Width = 'Auto'
            $q2 = New-Object System.Windows.Controls.ColumnDefinition
            $q2.Width = New-Object System.Windows.GridLength(1, 'Star')
            $q3 = New-Object System.Windows.Controls.ColumnDefinition
            $q3.Width = New-Object System.Windows.GridLength(38)
            [void]$line.ColumnDefinitions.Add($q1)
            [void]$line.ColumnDefinitions.Add($q2)
            [void]$line.ColumnDefinitions.Add($q3)

            $tag = New-Object System.Windows.Controls.TextBlock
            $tag.Text = $ch[1]
            $tag.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
            $tag.FontSize = 11
            $tag.Width = 16
            $tag.Foreground = Get-GTBrush $script:GTC.Dim
            $tag.VerticalAlignment = 'Center'
            [System.Windows.Controls.Grid]::SetColumn($tag, 0)
            [void]$line.Children.Add($tag)

            $sl = New-Object System.Windows.Controls.Slider
            $sl.Style = $script:U.Win.FindResource('Slide')
            $sl.Minimum = 0
            $sl.Maximum = 255
            $sl.TickFrequency = 1
            $sl.SmallChange = 1
            $sl.LargeChange = 16
            $sl.Margin = New-Object System.Windows.Thickness(6, 0, 8, 0)
            [System.Windows.Controls.Grid]::SetColumn($sl, 1)
            [void]$line.Children.Add($sl)

            $ro = New-Object System.Windows.Controls.TextBlock
            $ro.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
            $ro.FontSize = 11
            $ro.Foreground = Get-GTBrush $script:GTC.Text
            $ro.TextAlignment = 'Right'
            $ro.VerticalAlignment = 'Center'
            [System.Windows.Controls.Grid]::SetColumn($ro, 2)
            [void]$line.Children.Add($ro)

            $sl.Add_ValueChanged({
                    param($sn, $e)
                    $v = [int][math]::Round($sn.Value)
                    $ro.Text = [string]$v
                    if (-not $guard.On) {
                        <#
                            Dragging any channel means a custom colour, so
                            cl_crosshaircolor is pinned to 5 and the other two
                            channels are carried over from whichever fixed
                            colour was in force. Without this a code that
                            picked green would keep drawing green.
                        #>
                        if ([string]$C.color -ne '5') {
                            $was = Get-GTCs2XhColor -Crosshair $C
                            $C.r = $was[0]; $C.g = $was[1]; $C.b = $was[2]
                            $C.color = '5'
                        }
                        $C[$cid] = $v
                        & $paint
                        Update-GTCs2XhDraft
                    }
                }.GetNewClosure())

            $bars[$cid] = $sl
            [void]$body.Children.Add($line)
        }

        $push = {
            # Guarded: setting three bars from a decoded code must not read
            # back as three drags and overwrite the colour it just set.
            $guard.On = $true
            $eff = Get-GTCs2XhColor -Crosshair $C
            $bars['r'].Value = [double]$eff[0]
            $bars['g'].Value = [double]$eff[1]
            $bars['b'].Value = [double]$eff[2]
            $guard.On = $false
            & $paint
        }.GetNewClosure()

        & $push
        [void]$script:U.Cs2XhSync.Add($push)
        return $root
    }

    # ---- one number, one bar ----
    $line = New-Object System.Windows.Controls.Grid
    $q2 = New-Object System.Windows.Controls.ColumnDefinition
    $q2.Width = New-Object System.Windows.GridLength(1, 'Star')
    $q3 = New-Object System.Windows.Controls.ColumnDefinition
    $q3.Width = New-Object System.Windows.GridLength(44)
    [void]$line.ColumnDefinitions.Add($q2)
    [void]$line.ColumnDefinitions.Add($q3)

    $sl = New-Object System.Windows.Controls.Slider
    $sl.Style = $script:U.Win.FindResource('Slide')
    $sl.Minimum = [double]$f.Min
    $sl.Maximum = [double]$f.Max
    $sl.TickFrequency = [double]$f.Step
    $sl.SmallChange = [double]$f.Step
    $sl.LargeChange = [double]$f.Step * 10
    $sl.Margin = New-Object System.Windows.Thickness(0, 0, 8, 0)
    [System.Windows.Controls.Grid]::SetColumn($sl, 0)
    [void]$line.Children.Add($sl)

    $ro = New-Object System.Windows.Controls.TextBlock
    $ro.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
    $ro.FontSize = 11
    $ro.Foreground = Get-GTBrush $script:GTC.Text
    $ro.TextAlignment = 'Right'
    $ro.VerticalAlignment = 'Center'
    [System.Windows.Controls.Grid]::SetColumn($ro, 1)
    [void]$line.Children.Add($ro)
    [void]$body.Children.Add($line)

    $ends = New-Object System.Windows.Controls.TextBlock
    $ends.Text = (Format-GTCs2Num $f.Min) + ' to ' + (Format-GTCs2Num $f.Max)
    $ends.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
    $ends.FontSize = 10
    $ends.Foreground = Get-GTBrush $script:GTC.Dim
    $ends.Margin = New-Object System.Windows.Thickness(0, 6, 0, 0)
    [void]$body.Children.Add($ends)

    $sl.Add_ValueChanged({
            param($sn, $e)
            # Snapped to the step so the readout never shows 0.30000000000004.
            $v = [math]::Round($sn.Value, 3)
            $C[$fk] = $v
            $txt = Format-GTCs2Num $v
            $ro.Text = $txt
            $btn.Content = $txt
            Update-GTCs2XhDraft
        }.GetNewClosure())

    $push = {
        # Clamped into the bar's own range, and written back, so the number
        # on the button is always the number that would be written out.
        $v = [double](Format-GTCs2Num $C[$fk])
        $v = [math]::Max([double]$f.Min, [math]::Min([double]$f.Max, $v))
        $C[$fk] = $v
        $sl.Value = $v
        $txt = Format-GTCs2Num $v
        $ro.Text = $txt
        $btn.Content = $txt
    }.GetNewClosure()

    & $push
    [void]$script:U.Cs2XhSync.Add($push)
    return $root
}

function New-GTCs2XhEditor {
    <# The whole cvar list, grouped, two to a line. #>
    param([Parameter(Mandatory)][hashtable]$C)

    $script:U.Cs2XhSync = New-Object System.Collections.ArrayList
    $stack = New-Object System.Windows.Controls.StackPanel

    foreach ($g in $script:GTCs2XhGroups) {
        $rows = @($script:GTCs2XhFields | Where-Object { $_.G -eq $g })
        if ($rows.Count -eq 0) { continue }

        $h = New-Object System.Windows.Controls.TextBlock
        $h.Text = $g.ToUpperInvariant()
        $h.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
        $h.FontSize = 10
        $h.FontWeight = 'SemiBold'
        $h.Foreground = Get-GTBrush $script:GTC.Dim
        $h.Margin = New-Object System.Windows.Thickness(0, 14, 0, 6)
        [void]$stack.Children.Add($h)

        $grid = New-Object System.Windows.Controls.Grid
        foreach ($i in 0, 1) {
            $col = New-Object System.Windows.Controls.ColumnDefinition
            $col.Width = New-Object System.Windows.GridLength(1, 'Star')
            [void]$grid.ColumnDefinitions.Add($col)
        }
        for ($i = 0; $i -lt [math]::Ceiling($rows.Count / 2); $i++) {
            $rd = New-Object System.Windows.Controls.RowDefinition
            $rd.Height = 'Auto'
            [void]$grid.RowDefinitions.Add($rd)
        }
        for ($i = 0; $i -lt $rows.Count; $i++) {
            $cell = New-GTCs2XhRow -Field $rows[$i] -C $C
            [System.Windows.Controls.Grid]::SetRow($cell, [int][math]::Floor($i / 2))
            [System.Windows.Controls.Grid]::SetColumn($cell, $i % 2)
            [void]$grid.Children.Add($cell)
        }
        [void]$stack.Children.Add($grid)
    }
    return $stack
}

function Get-GTCs2KeyName {
    <#
        A WPF key event to the name CS2 binds. Alt arrives as Key.System
        with the real key in SystemKey, which is why that is unwrapped
        first. Numpad names are Source's own, not the digit: kp_end, not
        kp_1.
    #>
    param([Parameter(Mandatory)]$E)

    $k = $E.Key
    if ($k -eq [System.Windows.Input.Key]::System) { $k = $E.SystemKey }
    $n = [string]$k
    if ($n -match '^D([0-9])$') { return $Matches[1] }
    if ($n -match '^[A-Z]$') { return $n.ToLowerInvariant() }
    if ($n -match '^F[0-9]{1,2}$') { return $n.ToLowerInvariant() }
    if ($script:GTCs2KeyMap.ContainsKey($n)) { return $script:GTCs2KeyMap[$n] }
    return $null
}

function New-GTCs2KeyButton {
    <#
        A key field you press rather than pick, so anything CS2 binds is
        reachable and not just whatever a dropdown happened to list. Click
        again, click away, or press Escape to cancel.
    #>
    param([AllowEmptyString()][string]$Key, [Parameter(Mandatory)][scriptblock]$OnKey)

    $b = New-Object System.Windows.Controls.Button
    $b.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
    $b.FontSize = 11
    $b.MinWidth = 104
    $b.Cursor = 'Hand'
    $b.Padding = New-Object System.Windows.Thickness(10, 5, 10, 5)
    $b.Style = Get-GTCs2ChipStyle $false
    $b.Content = $(if ($Key) { $Key } else { 'set a key' })

    $st = @{ On = $false; Key = $Key }
    $h = $OnKey

    $stop = {
        $st.On = $false
        $b.Style = Get-GTCs2ChipStyle $false
        $b.Content = $(if ($st.Key) { $st.Key } else { 'set a key' })
    }.GetNewClosure()

    $take = {
        param($name)
        $st.Key = $name
        & $stop
        & $h $name
    }.GetNewClosure()

    $b.Add_Click({
            param($sn, $e)
            if ($st.On) { & $stop; return }
            $st.On = $true
            $sn.Style = Get-GTCs2ChipStyle $true
            $sn.Content = 'press a key'
            [void]$sn.Focus()
        }.GetNewClosure())

    $b.Add_PreviewKeyDown({
            param($sn, $e)
            if (-not $st.On) { return }
            $e.Handled = $true
            $name = Get-GTCs2KeyName $e
            if (-not $name) { return }
            if ($name -eq 'escape') { & $stop; return }
            & $take $name
        }.GetNewClosure())

    # Mouse 4 and 5 while the button has focus, which is where the pointer
    # already is after the click that started the capture.
    $b.Add_PreviewMouseDown({
            param($sn, $e)
            if (-not $st.On) { return }
            if ($e.ChangedButton -eq 'XButton1') { $e.Handled = $true; & $take 'mouse4' }
            elseif ($e.ChangedButton -eq 'XButton2') { $e.Handled = $true; & $take 'mouse5' }
        }.GetNewClosure())

    $b.Add_LostKeyboardFocus({
            param($sn, $e)
            if ($st.On) { & $stop }
        }.GetNewClosure())

    return $b
}

function Reset-GTCs2XhDraft {
    <# Called rather than inlined: a closure cannot reach $script:. #>
    $script:S.Cs2Xh.Draft = @{ Name = ''; Key = ''; Code = ''; C = (New-GTCs2Crosshair) }
}

function Add-GTCs2XhToCfg {
    <#
        Writes the block into autoexec.cfg. Everything outside the two
        banners comes back byte identical, so a hand-written config keeps
        its own lines, its comments and its order.
    #>
    if (-not (Test-GTCs2Writable)) { return }
    $script:S.Cs2CfgText = Set-GTCs2XhBlock -Text $script:S.Cs2CfgText -Crosshairs @($script:S.Cs2Xh.List)
    Save-GTCs2Cfg
    Show-GTCs2Tab
}

function Show-GTCs2Crosshair {
    $xh = $script:S.Cs2Xh
    $draft = $xh.Draft
    $c = $draft.C
    $list = $xh.List
    $script:U.Cs2XhPops = New-Object System.Collections.ArrayList
    Register-GTCs2XhDismiss

    # --- the workshop ----------------------------------------------------
    Add-GTPage (New-GTSection 'Workshop')

    $top = New-Object System.Windows.Controls.Grid
    $pc = New-Object System.Windows.Controls.ColumnDefinition
    $pc.Width = 'Auto'
    $bc = New-Object System.Windows.Controls.ColumnDefinition
    $bc.Width = New-Object System.Windows.GridLength(1, 'Star')
    [void]$top.ColumnDefinitions.Add($pc)
    [void]$top.ColumnDefinitions.Add($bc)

    $frame = New-Object System.Windows.Controls.Border
    $frame.BorderBrush = Get-GTBrush $script:GTC.Border
    $frame.BorderThickness = New-Object System.Windows.Thickness(1)
    $frame.CornerRadius = New-Object System.Windows.CornerRadius(8)
    $frame.VerticalAlignment = 'Top'
    $frame.Margin = New-Object System.Windows.Thickness(0, 0, 20, 0)
    $frame.ClipToBounds = $true
    $canvas = New-GTCs2XhCanvas -Size 150
    $frame.Child = $canvas
    $script:U.Cs2XhCanvas = $canvas
    [System.Windows.Controls.Grid]::SetColumn($frame, 0)
    [void]$top.Children.Add($frame)

    # --- share code, name, key -------------------------------------------
    $build = New-Object System.Windows.Controls.Grid
    $lc = New-Object System.Windows.Controls.ColumnDefinition
    $lc.Width = New-Object System.Windows.GridLength(84)
    $fc = New-Object System.Windows.Controls.ColumnDefinition
    $fc.Width = New-Object System.Windows.GridLength(1, 'Star')
    [void]$build.ColumnDefinitions.Add($lc)
    [void]$build.ColumnDefinitions.Add($fc)
    foreach ($i in 0, 1, 2, 3) {
        $rd = New-Object System.Windows.Controls.RowDefinition
        $rd.Height = 'Auto'
        [void]$build.RowDefinitions.Add($rd)
    }

    $addLabel = {
        param($text, $rowIndex)
        $t = New-Object System.Windows.Controls.TextBlock
        $t.Text = $text
        $t.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
        $t.FontSize = 12
        $t.Foreground = Get-GTBrush $script:GTC.Sub
        $t.VerticalAlignment = 'Center'
        $t.Margin = New-Object System.Windows.Thickness(0, 0, 0, 10)
        [System.Windows.Controls.Grid]::SetRow($t, $rowIndex)
        [System.Windows.Controls.Grid]::SetColumn($t, 0)
        [void]$build.Children.Add($t)
    }

    & $addLabel 'Share code' 0
    $codeCell = New-Object System.Windows.Controls.StackPanel
    $codeCell.Margin = New-Object System.Windows.Thickness(0, 0, 0, 10)
    $codeBox = New-Object System.Windows.Controls.TextBox
    $codeBox.Style = $script:U.Win.FindResource('Field')
    $codeBox.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
    $codeBox.Text = $draft.Code
    $codeState = New-Object System.Windows.Controls.TextBlock
    $codeState.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
    $codeState.FontSize = 11
    $codeState.TextWrapping = 'Wrap'
    $codeState.Margin = New-Object System.Windows.Thickness(2, 5, 0, 0)
    [void]$codeCell.Children.Add($codeBox)
    [void]$codeCell.Children.Add($codeState)
    [System.Windows.Controls.Grid]::SetRow($codeCell, 0)
    [System.Windows.Controls.Grid]::SetColumn($codeCell, 1)
    [void]$build.Children.Add($codeCell)

    & $addLabel 'Name' 1
    $nameBox = New-Object System.Windows.Controls.TextBox
    $nameBox.Style = $script:U.Win.FindResource('Field')
    $nameBox.Text = $draft.Name
    $nameBox.Margin = New-Object System.Windows.Thickness(0, 0, 0, 10)
    [System.Windows.Controls.Grid]::SetRow($nameBox, 1)
    [System.Windows.Controls.Grid]::SetColumn($nameBox, 1)
    [void]$build.Children.Add($nameBox)
    $nameBox.Add_TextChanged({ param($sn, $e) $draft.Name = $sn.Text }.GetNewClosure())

    & $addLabel 'Key' 2
    $keyBtn = New-GTCs2KeyButton -Key $draft.Key -OnKey {
        param($k) $draft.Key = $k
    }.GetNewClosure()
    $keyBtn.HorizontalAlignment = 'Left'
    $keyBtn.Margin = New-Object System.Windows.Thickness(0, 0, 0, 10)
    [System.Windows.Controls.Grid]::SetRow($keyBtn, 2)
    [System.Windows.Controls.Grid]::SetColumn($keyBtn, 1)
    [void]$build.Children.Add($keyBtn)

    # Brushes as locals: this handler is a closure, and $script: does not
    # survive GetNewClosure.
    $brOk = Get-GTBrush $script:GTC.Good
    $brIdle = Get-GTBrush $script:GTC.Dim
    $brBad = Get-GTBrush $script:GTC.Warn

    # A code that decodes drives every control, so the picture is the code.
    $codeBox.Add_TextChanged({
            param($sn, $e)
            $draft.Code = $sn.Text
            $st = Test-GTCs2ShareCode $sn.Text
            $codeState.Text = $st.Message
            $codeState.Foreground = $(if ($st.Ok) { $brOk } elseif ($st.Empty) { $brIdle } else { $brBad })
            if ($st.Ok) {
                [void](Set-GTCs2XhFromCode -Crosshair $c -Code $sn.Text)
                Sync-GTCs2XhEditor
                Update-GTCs2XhDraft
            }
        }.GetNewClosure())

    $foot = New-Object System.Windows.Controls.StackPanel
    $foot.Orientation = 'Horizontal'
    $addBtn = New-GTButton -Text 'Add crosshair' -OnClick {
        if (-not $draft.Key) {
            Set-GTStatus 'Press a key for this crosshair first.' warn
            return
        }
        if (-not $draft.Name) { $draft.Name = 'crosshair ' + ($list.Count + 1) }
        $copy = @{}
        foreach ($k in $c.Keys) { $copy[$k] = $c[$k] }
        [void]$list.Add(@{ Name = $draft.Name; Key = $draft.Key; Code = $draft.Code.Trim(); C = $copy })
        Reset-GTCs2XhDraft
        Show-GTCs2Tab
        Set-GTStatus 'Added. "Add to autoexec.cfg" writes the file.' info
    }.GetNewClosure()
    $clearBtn = New-GTButton -Text 'Clear' -OnClick {
        Reset-GTCs2XhDraft
        Show-GTCs2Tab
    }
    $clearBtn.Margin = New-Object System.Windows.Thickness(8, 0, 0, 0)
    [void]$foot.Children.Add($addBtn)
    [void]$foot.Children.Add($clearBtn)
    [System.Windows.Controls.Grid]::SetRow($foot, 3)
    [System.Windows.Controls.Grid]::SetColumn($foot, 1)
    [void]$build.Children.Add($foot)

    [System.Windows.Controls.Grid]::SetColumn($build, 1)
    [void]$top.Children.Add($build)

    $wsStack = New-Object System.Windows.Controls.StackPanel
    [void]$wsStack.Children.Add($top)

    $rule = New-Object System.Windows.Controls.Border
    $rule.Height = 1
    $rule.Background = Get-GTBrush $script:GTC.Border
    $rule.Margin = New-Object System.Windows.Thickness(0, 18, 0, 0)
    [void]$wsStack.Children.Add($rule)
    [void]$wsStack.Children.Add((New-GTCs2XhEditor -C $c))

    Add-GTPage (New-GTCard -Stack -Control $wsStack)

    # The state line only has something to say once there is a code.
    $st0 = Test-GTCs2ShareCode $draft.Code
    $codeState.Text = $st0.Message
    $codeState.Foreground = $(if ($st0.Ok) { $brOk } elseif ($st0.Empty) { $brIdle } else { $brBad })
    Update-GTCs2XhPreview -Canvas $canvas -C $c

    # --- what has been added ---------------------------------------------
    Add-GTPage (New-GTSection 'Your crosshairs')

    if ($list.Count -eq 0) {
        Add-GTPage (New-GTCard -Desc 'Nothing added yet. Build one above and it lands here.')
    } else {
        for ($i = 0; $i -lt $list.Count; $i++) {
            $x = $list[$i]
            $idx = $i

            $bar = New-Object System.Windows.Controls.Grid
            foreach ($w in @('Auto', 'Star', 'Auto', 'Auto')) {
                $cd = New-Object System.Windows.Controls.ColumnDefinition
                $cd.Width = $(if ($w -eq 'Star') { New-Object System.Windows.GridLength(1, 'Star') } else { 'Auto' })
                [void]$bar.ColumnDefinitions.Add($cd)
            }

            $mini = New-Object System.Windows.Controls.Border
            $mini.BorderBrush = Get-GTBrush $script:GTC.Border
            $mini.BorderThickness = New-Object System.Windows.Thickness(1)
            $mini.CornerRadius = New-Object System.Windows.CornerRadius(5)
            $mini.ClipToBounds = $true
            $mini.VerticalAlignment = 'Center'
            $mini.Margin = New-Object System.Windows.Thickness(0, 0, 14, 0)
            $mc = New-GTCs2XhCanvas -Size 46
            $mini.Child = $mc
            Update-GTCs2XhPreview -Canvas $mc -C $x.C
            [System.Windows.Controls.Grid]::SetColumn($mini, 0)
            [void]$bar.Children.Add($mini)

            $meta = New-Object System.Windows.Controls.StackPanel
            $meta.VerticalAlignment = 'Center'
            [void]$meta.Children.Add((New-GTText $(if ($x.Name) { $x.Name } else { 'Untitled' }) 'Ttl'))
            $sub = New-Object System.Windows.Controls.TextBlock
            $cvline = Get-GTCs2XhCvarLine -C $x.C
            $sub.Text = $(if ($x.Code) { $x.Code } elseif ($cvline.Length -gt 56) { $cvline.Substring(0, 56) + '...' } else { $cvline })
            $sub.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
            $sub.FontSize = 11
            $sub.Foreground = Get-GTBrush $script:GTC.Dim
            $sub.TextTrimming = 'CharacterEllipsis'
            $sub.Margin = New-Object System.Windows.Thickness(0, 2, 12, 0)
            [void]$meta.Children.Add($sub)
            [System.Windows.Controls.Grid]::SetColumn($meta, 1)
            [void]$bar.Children.Add($meta)

            $rebind = New-GTCs2KeyButton -Key $x.Key -OnKey {
                param($k)
                $x.Key = $k
                Update-GTCs2XhWrites
            }.GetNewClosure()
            $rebind.VerticalAlignment = 'Center'
            [System.Windows.Controls.Grid]::SetColumn($rebind, 2)
            [void]$bar.Children.Add($rebind)

            $del = New-GTButton -Text 'Delete' -OnClick {
                $list.RemoveAt($idx)
                Show-GTCs2Tab
            }.GetNewClosure()
            $del.Margin = New-Object System.Windows.Thickness(8, 0, 0, 0)
            $del.VerticalAlignment = 'Center'
            [System.Windows.Controls.Grid]::SetColumn($del, 3)
            [void]$bar.Children.Add($del)

            Add-GTPage (New-GTCard -Stack -Control $bar)
        }
    }

    # --- what it writes ---------------------------------------------------
    Add-GTPage (New-GTSection 'Writes')

    $out = New-Object System.Windows.Controls.StackPanel

    $emitWrap = New-Object System.Windows.Controls.Border
    $emitWrap.Background = Get-GTBrush $script:GTC.Field
    $emitWrap.BorderBrush = Get-GTBrush $script:GTC.Border
    $emitWrap.BorderThickness = New-Object System.Windows.Thickness(1)
    $emitWrap.CornerRadius = New-Object System.Windows.CornerRadius(8)
    $emitWrap.Padding = New-Object System.Windows.Thickness(14)
    $emit = New-Object System.Windows.Controls.TextBlock
    $emit.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
    $emit.FontSize = 11.5
    $emit.LineHeight = 17
    $emit.LineStackingStrategy = 'BlockLineHeight'
    $emit.Foreground = Get-GTBrush $script:GTC.Sub
    $emitWrap.Child = $emit
    $script:U.Cs2XhWrites = $emit
    Update-GTCs2XhWrites
    [void]$out.Children.Add($emitWrap)

    $writeBtn = New-GTButton -Text 'Add to autoexec.cfg' -Style 'Accent' -OnClick { Add-GTCs2XhToCfg }
    $writeRow = New-GTRow @($writeBtn) 'Left'
    $writeRow.Margin = New-Object System.Windows.Thickness(0, 12, 0, 0)
    [void]$out.Children.Add($writeRow)

    Add-GTPage (New-GTCard -Title 'What goes into autoexec.cfg' -Stack -Control $out `
            -Desc 'One alias and one bind per crosshair. A crosshair with a code writes the code; one built here writes its cvars.' `
            -Hint ('apply_crosshair_code' + $script:GTSep + 'registered in client.dll') `
            -Message (New-GTMessage 'Whether apply_crosshair_code is allowed mid-match still needs one game to confirm. A hand-built crosshair writes plain cvars and does not depend on it.' info))

    if (Test-GTCs2Running) {
        Set-GTStatus 'CS2 is running. Close it before writing the config.' warn
    }
}
# --- tab 4: launch options ------------------------------------------------
<#
    Every switch here writes localconfig.vdf as soon as it moves, the same
    way the renderer card on the Video tab does, and each one edits only its
    own flag. The string belongs to the player: it can carry anything Steam
    accepts, and rebuilding it from this list would delete whatever else is
    in there, the renderer included.
#>
function Show-GTCs2Launch {
    $steamUp = Test-GTSteamRunning
    $opts = [string]$script:S.Cs2Launch
    $known = ($null -ne $script:S.Cs2Launch)

    # --- what Steam actually has right now --------------------------------
    Add-GTPage (New-GTSection 'Steam')

    $cur = New-Object System.Windows.Controls.Border
    $cur.Background = Get-GTBrush $script:GTC.Field
    $cur.BorderBrush = Get-GTBrush $script:GTC.Border
    $cur.BorderThickness = New-Object System.Windows.Thickness(1)
    $cur.CornerRadius = New-Object System.Windows.CornerRadius(8)
    $cur.Padding = New-Object System.Windows.Thickness(14)
    $curText = New-Object System.Windows.Controls.TextBlock
    $curText.Text = $(if (-not $known) { 'CS2 has never been launched from Steam on this account.' }
        elseif ($opts) { $opts } else { 'None set.' })
    $curText.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
    $curText.FontSize = 12
    $curText.TextWrapping = 'Wrap'
    $curText.Foreground = Get-GTBrush $(if ($opts) { $script:GTC.Text } else { $script:GTC.Dim })
    $cur.Child = $curText

    $who = $(if ($script:S.Cs2LaunchUser) {
            if ($script:S.Cs2LaunchUser.PersonaName) { $script:S.Cs2LaunchUser.PersonaName } else { $script:S.Cs2LaunchUser.Id }
        } else { 'no account' })

    $steamMsg = if ($steamUp) {
        New-GTMessage 'Steam is open. Close it completely before changing anything here, or it will undo the change when it exits.' warn
    } elseif ($known) {
        New-GTMessage 'Steam is closed, so these can be written.' good
    } else { $null }

    Add-GTPage (New-GTCard -Title 'Launch options' -Stack -Control $cur -Message $steamMsg `
            -Hint ('localconfig.vdf' + $script:GTSep + $who) `
            -Desc 'Everything below writes into this line. Anything already in it that this page does not know about is left alone.')

    # --- the switches -----------------------------------------------------
    Add-GTPage (New-GTSection 'Options')

    foreach ($l in $script:GTCs2Launch) {
        $id = $l.Id
        $on = Test-GTCs2LaunchFlag -Options $opts -Pattern $l.Rx

        # The frame rate cap card on the Video tab warns about this from the
        # other side; it is the one flag here that overrides a file.
        $msg = $null
        if ($id -eq 'fpsmax' -and $on -and (Get-GTCvar -Text $script:S.Cs2CfgText -Key $script:GTCs2FpsKey)) {
            $msg = New-GTMessage 'This runs after autoexec.cfg, so it wins over the fps_max in there.' warn
        }

        Add-GTPage (New-GTCard -Title $l.L -Desc $l.D -Hint $l.Flag -Message $msg `
                -Control (New-GTSwitch -Checked $on -Enabled $known -OnChange {
                    param($state) Set-GTCs2LaunchFlag -Id $id -On $state
                }.GetNewClosure()))
    }

    # --- the one that is not a switch -------------------------------------
    Add-GTPage (New-GTSection 'Reflex')

    $latOff = $known -and $script:S.Cs2Video -and
    ([string]$script:S.Cs2Video.Table['setting.r_low_latency'] -eq '0')
    $noReflexOn = Test-GTCs2LaunchFlag -Options $opts -Pattern $script:GTCs2NoReflex.Rx

    $reflexMsg = if (-not (Test-GTCs2NoReflexInStep)) {
        New-GTMessage $(if ($latOff) {
                'Reflex is off but -noreflex is not set. Close Steam and set Reflex again on the Video settings tab.'
            } else {
                'Reflex is on but -noreflex is still set. Close Steam and set Reflex again on the Video settings tab.'
            }) warn
    } else { $null }

    # Deliberately not settable here: two switches for one decision is how
    # the launch options and the video config end up disagreeing.
    Add-GTPage (New-GTCard -Title 'Disable Reflex at launch' `
            -Desc 'Set from the low latency card on the Video settings tab.' `
            -Hint ($script:GTCs2NoReflex.Flag + $script:GTSep + 'follows setting.r_low_latency') `
            -Message $reflexMsg `
            -Control (New-GTSwitch -Checked $noReflexOn -Enabled $false -OnChange { param($state) }))
}

