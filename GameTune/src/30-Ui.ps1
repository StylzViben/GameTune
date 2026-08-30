#requires -Version 5.1
<#
    GameTune - UI construction and wiring.

    Cards are built in code rather than with data templates: the pages are
    heterogeneous enough that templates would cost more than they save,
    and building them directly keeps every control's handler close to the
    setting it edits.

    Writes happen as soon as a control changes, after a one-time backup of
    the file. Text fields commit on Enter or focus loss, never per key.
#>

# ---------------------------------------------------------------- state --
$script:U = @{}      # named controls
$script:S = @{}      # app state

function Get-GTBrush {
    param([Parameter(Mandatory)][string]$Hex)
    return (New-Object System.Windows.Media.SolidColorBrush(
            [System.Windows.Media.ColorConverter]::ConvertFromString($Hex)))
}

$script:GTC = @{
    Text     = '#FFF5F5F5'; Sub = '#FF9C9C9C'; Accent = '#FFE81123'
    Good     = '#FF3DDC84'; Warn = '#FFFFB02E'; Border = '#FF2A2A2A'
    Card     = '#FF161616'; Hover = '#FF1D1D1D'; Field = '#FF0D0D0D'
    Dim      = '#FF6E6E6E'; Disabled = '#FF7A7A7A'
}

# --------------------------------------------------------------- helpers --
function New-GTText {
    param([string]$Text, [string]$Style = 'Ttl', [string]$Color, [int]$Size = 0, [string]$Family)
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $Text
    $t.Style = $script:U.Win.FindResource($Style)
    if ($Color) { $t.Foreground = Get-GTBrush $Color }
    if ($Size -gt 0) { $t.FontSize = $Size }
    if ($Family) { $t.FontFamily = New-Object System.Windows.Media.FontFamily($Family) }
    return $t
}

function New-GTMessage {
    <# The small inline warn/info row used under a card title. #>
    param([string]$Text, [ValidateSet('info', 'warn', 'good')][string]$Kind = 'info')

    $map = @{ info = @{ G = [char]0xE946; C = $script:GTC.Sub }
        warn        = @{ G = [char]0xE7BA; C = $script:GTC.Warn }
        good        = @{ G = [char]0xE73E; C = $script:GTC.Good }
    }
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.Orientation = 'Horizontal'
    $sp.Margin = '0,9,0,0'

    $g = New-Object System.Windows.Controls.TextBlock
    $g.Text = [string]$map[$Kind].G
    $g.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $g.FontSize = 12
    $g.Foreground = Get-GTBrush $map[$Kind].C
    $g.VerticalAlignment = 'Top'
    $g.Margin = '0,2,8,0'
    [void]$sp.Children.Add($g)

    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $Text
    $t.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
    $t.FontSize = 12
    $t.Foreground = Get-GTBrush $map[$Kind].C
    $t.TextWrapping = 'Wrap'
    $t.MaxWidth = 520
    [void]$sp.Children.Add($t)

    return $sp
}

function New-GTCard {
    <#
        One setting row: information on the left, control on the right.
        Returns the Border so callers can keep a handle for later updates.
    #>
    param(
        [string]$Title,
        [string]$Desc,
        [string]$Hint,
        $Control,
        $Message,
        [array]$Chips,        # status pills shown beside the title
        [switch]$Stack        # put the control under the text, full width
    )

    $b = New-Object System.Windows.Controls.Border
    $b.Style = $script:U.Win.FindResource('Card')

    $info = New-Object System.Windows.Controls.StackPanel
    if ($Title) {
        if ($Chips -and $Chips.Count) {
            $tr = New-Object System.Windows.Controls.StackPanel
            $tr.Orientation = 'Horizontal'
            [void]$tr.Children.Add((New-GTText $Title 'Ttl'))
            foreach ($c in $Chips) { if ($c) { [void]$tr.Children.Add($c) } }
            [void]$info.Children.Add($tr)
        } else {
            [void]$info.Children.Add((New-GTText $Title 'Ttl'))
        }
    }
    if ($Desc) { [void]$info.Children.Add((New-GTText $Desc 'Desc')) }
    if ($Hint) { [void]$info.Children.Add((New-GTText $Hint 'Hint')) }
    if ($Message) { [void]$info.Children.Add($Message) }

    if ($Stack) {
        $sp = New-Object System.Windows.Controls.StackPanel
        [void]$sp.Children.Add($info)
        if ($Control) {
            $Control.Margin = '0,12,0,0'
            # Under the text a control spans the card, so editors and search
            # boxes get the full width instead of shrinking to their content.
            $Control.HorizontalAlignment = 'Stretch'
            [void]$sp.Children.Add($Control)
        }
        $b.Child = $sp
        return $b
    }

    $g = New-Object System.Windows.Controls.Grid
    $c1 = New-Object System.Windows.Controls.ColumnDefinition
    $c1.Width = 'Auto'
    $c0 = New-Object System.Windows.Controls.ColumnDefinition
    $c0.Width = New-Object System.Windows.GridLength(1, 'Star')
    [void]$g.ColumnDefinitions.Add($c0)
    [void]$g.ColumnDefinitions.Add($c1)

    $info.Margin = '0,0,20,0'
    [System.Windows.Controls.Grid]::SetColumn($info, 0)
    [void]$g.Children.Add($info)

    if ($Control) {
        $Control.VerticalAlignment = 'Center'
        [System.Windows.Controls.Grid]::SetColumn($Control, 1)
        [void]$g.Children.Add($Control)
    }
    $b.Child = $g
    return $b
}

function New-GTPills {
    <#
        A segmented choice. $Options is an array of hashtables with
        V (value), L (label) and optional S (small sub-label).
        $OnChange receives the chosen value.
    #>
    param(
        [Parameter(Mandatory)][array]$Options,
        [string]$Selected,
        [Parameter(Mandatory)][scriptblock]$OnChange,
        [bool]$Enabled = $true
    )

    $wp = New-Object System.Windows.Controls.WrapPanel
    $wp.HorizontalAlignment = 'Right'
    $wp.MaxWidth = 460
    $group = 'g' + [guid]::NewGuid().ToString('N')

    foreach ($o in $Options) {
        $rb = New-Object System.Windows.Controls.RadioButton
        $rb.Style = $script:U.Win.FindResource('Pill')
        $rb.GroupName = $group
        $rb.IsEnabled = $Enabled
        $rb.Tag = $o.V

        if ($o.ContainsKey('S') -and $o.S) {
            $sp = New-Object System.Windows.Controls.StackPanel
            $l = New-Object System.Windows.Controls.TextBlock
            $l.Text = $o.L
            $l.HorizontalAlignment = 'Center'
            [void]$sp.Children.Add($l)
            $s = New-Object System.Windows.Controls.TextBlock
            $s.Text = $o.S
            $s.FontSize = 10
            $s.FontFamily = New-Object System.Windows.Media.FontFamily('Consolas')
            $s.Foreground = Get-GTBrush $script:GTC.Dim
            $s.HorizontalAlignment = 'Center'
            $s.Margin = '0,2,0,0'
            [void]$sp.Children.Add($s)
            $rb.Content = $sp
        } else {
            $rb.Content = $o.L
        }

        if ($o.V -eq $Selected) { $rb.IsChecked = $true }

        # Only locals may be captured here: GetNewClosure rebinds $script:
        # to a fresh scope, so an inline $script:X inside a closure reads
        # as empty. Calls to our own functions are unaffected.
        $cb = $OnChange
        $rb.Add_Checked({
                param($ctl, $e)
                & $cb $ctl.Tag
            }.GetNewClosure())

        [void]$wp.Children.Add($rb)
    }
    return $wp
}

function New-GTField {
    <#
        A text input that commits on Enter or focus loss, so the file is
        not rewritten on every keystroke.
    #>
    param(
        [string]$Value,
        [Parameter(Mandatory)][scriptblock]$OnCommit,
        [int]$Width = 120,
        [bool]$Enabled = $true
    )
    $tb = New-Object System.Windows.Controls.TextBox
    $tb.Style = $script:U.Win.FindResource('Field')
    $tb.Text = [string]$Value
    $tb.Width = $Width
    $tb.IsEnabled = $Enabled
    $tb.HorizontalAlignment = 'Right'

    $cb = $OnCommit
    $commit = {
        param($ctl, $e)
        & $cb $ctl.Text
    }.GetNewClosure()

    $tb.Add_LostKeyboardFocus($commit)
    $tb.Add_KeyDown({
            param($ctl, $e)
            if ($e.Key -eq 'Return') {
                & $cb $ctl.Text
                $e.Handled = $true
            }
        }.GetNewClosure())
    return $tb
}

function New-GTSwitch {
    param(
        [bool]$Checked,
        [Parameter(Mandatory)][scriptblock]$OnChange,
        [bool]$Enabled = $true
    )
    $cb = New-Object System.Windows.Controls.CheckBox
    $cb.Style = $script:U.Win.FindResource('Switch')
    $cb.IsChecked = $Checked
    $cb.IsEnabled = $Enabled
    $cb.HorizontalAlignment = 'Right'
    $h = $OnChange
    $handler = {
        param($ctl, $e)
        & $h ([bool]$ctl.IsChecked)
    }.GetNewClosure()
    $cb.Add_Checked($handler)
    $cb.Add_Unchecked($handler)
    return $cb
}

function New-GTDropdown {
    param(
        [Parameter(Mandatory)][array]$Options,   # @{V;L}
        [string]$Selected,
        [Parameter(Mandatory)][scriptblock]$OnChange,
        [int]$Width = 190,
        [bool]$Enabled = $true
    )
    $cb = New-Object System.Windows.Controls.ComboBox
    $cb.Style = $script:U.Win.FindResource('Drop')
    $cb.Width = $Width
    $cb.IsEnabled = $Enabled
    $cb.HorizontalAlignment = 'Right'

    foreach ($o in $Options) {
        $it = New-Object System.Windows.Controls.ComboBoxItem
        $it.Content = $o.L
        $it.Tag = $o.V
        [void]$cb.Items.Add($it)
        if ($o.V -eq $Selected) { $cb.SelectedItem = $it }
    }
    if ($null -eq $cb.SelectedItem -and $cb.Items.Count) { $cb.SelectedIndex = 0 }

    $h = $OnChange
    $cb.Add_SelectionChanged({
            param($ctl, $e)
            if ($ctl.SelectedItem) { & $h $ctl.SelectedItem.Tag }
        }.GetNewClosure())
    return $cb
}

function New-GTButton {
    param(
        [string]$Text,
        [Parameter(Mandatory)][scriptblock]$OnClick,
        [string]$Style = 'Ghost',
        [bool]$Enabled = $true
    )
    $b = New-Object System.Windows.Controls.Button
    $b.Style = $script:U.Win.FindResource($Style)
    $b.Content = $Text
    $b.IsEnabled = $Enabled
    $h = $OnClick
    $b.Add_Click({ param($s, $e) & $h }.GetNewClosure())
    return $b
}

function New-GTSection {
    param([string]$Text)
    return (New-GTText $Text 'SecLabel')
}

function New-GTGroupHeader {
    <#
        A clickable group header with a chevron and a count. Used to fold
        the videoconfig groups away so the page opens short.
    #>
    param(
        [Parameter(Mandatory)][string]$Text,
        [string]$Note,
        [bool]$Open,
        [Parameter(Mandatory)][scriptblock]$OnClick
    )

    $b = New-Object System.Windows.Controls.Border
    $b.Background = Get-GTBrush '#FF121212'
    $b.BorderBrush = Get-GTBrush $script:GTC.Border
    $b.BorderThickness = New-Object System.Windows.Thickness(1)
    $b.CornerRadius = New-Object System.Windows.CornerRadius(8)
    $b.Padding = New-Object System.Windows.Thickness(14, 10, 14, 10)
    $b.Margin = New-Object System.Windows.Thickness(0, 0, 0, 10)
    $b.Cursor = 'Hand'

    $g = New-Object System.Windows.Controls.Grid
    $cA = New-Object System.Windows.Controls.ColumnDefinition
    $cA.Width = New-Object System.Windows.GridLength(1, 'Star')
    $cB = New-Object System.Windows.Controls.ColumnDefinition
    $cB.Width = 'Auto'
    [void]$g.ColumnDefinitions.Add($cA)
    [void]$g.ColumnDefinitions.Add($cB)

    $left = New-Object System.Windows.Controls.StackPanel
    $left.Orientation = 'Horizontal'

    $chev = New-Object System.Windows.Controls.TextBlock
    $chev.Text = [string][char]$(if ($Open) { 0xE70D } else { 0xE70E })
    $chev.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $chev.FontSize = 10
    $chev.Foreground = Get-GTBrush $script:GTC.Sub
    $chev.VerticalAlignment = 'Center'
    $chev.Margin = '0,0,10,0'
    [void]$left.Children.Add($chev)

    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $Text
    $t.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
    $t.FontSize = 13
    $t.Foreground = Get-GTBrush $script:GTC.Text
    $t.VerticalAlignment = 'Center'
    [void]$left.Children.Add($t)

    [System.Windows.Controls.Grid]::SetColumn($left, 0)
    [void]$g.Children.Add($left)

    if ($Note) {
        $n = New-Object System.Windows.Controls.TextBlock
        $n.Text = $Note
        $n.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe UI')
        $n.FontSize = 11
        $n.Foreground = Get-GTBrush $script:GTC.Dim
        $n.VerticalAlignment = 'Center'
        [System.Windows.Controls.Grid]::SetColumn($n, 1)
        [void]$g.Children.Add($n)
    }

    $b.Child = $g

    $hoverBrush = Get-GTBrush '#FF1A1A1A'
    $restBrush = Get-GTBrush '#FF121212'
    $b.Add_MouseEnter({ param($sn, $e) $sn.Background = $hoverBrush }.GetNewClosure())
    $b.Add_MouseLeave({ param($sn, $e) $sn.Background = $restBrush }.GetNewClosure())
    $h = $OnClick
    $b.Add_MouseLeftButtonUp({ param($sn, $e) & $h }.GetNewClosure())

    return $b
}

function New-GTRow {
    <# Horizontal stack, right aligned, for button clusters. #>
    param([array]$Children, [string]$Align = 'Right')
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.Orientation = 'Horizontal'
    $sp.HorizontalAlignment = $Align
    foreach ($c in $Children) {
        if ($null -eq $c) { continue }
        $c.Margin = '8,0,0,0'
        [void]$sp.Children.Add($c)
    }
    return $sp
}

# --------------------------------------------------------------- status --
function Set-GTStatus {
    param(
        [string]$Text,
        [ValidateSet('info', 'warn', 'good', 'error')][string]$Kind = 'info'
    )
    $map = @{
        info  = @{ G = [char]0xE946; C = $script:GTC.Sub }
        good  = @{ G = [char]0xE73E; C = $script:GTC.Good }
        warn  = @{ G = [char]0xE7BA; C = $script:GTC.Warn }
        error = @{ G = [char]0xEA39; C = $script:GTC.Accent }
    }
    $script:U.StatusGlyph.Visibility = 'Visible'
    $script:U.StatusGlyph.Text = [string]$map[$Kind].G
    $script:U.StatusGlyph.Foreground = Get-GTBrush $map[$Kind].C
    $script:U.StatusText.Text = $Text
    $script:U.StatusText.Foreground = Get-GTBrush $(if ($Kind -eq 'info') { $script:GTC.Sub } else { $map[$Kind].C })
}

function Clear-GTStatus {
    <#
        The status bar is for the result of an action, not a running
        commentary. Pages clear it rather than describing themselves.
    #>
    $script:U.StatusGlyph.Visibility = 'Collapsed'
    $script:U.StatusText.Text = ''
}

function Update-GTRevertButton {
    <#
        Hidden entirely until there is something to revert, rather than
        sitting there greyed out saying nothing useful.
    #>
    $n = Get-GTBackupCount
    if ($n -gt 0) {
        $script:U.RevertBtn.Visibility = 'Visible'
        $script:U.RevertBtn.IsEnabled = $true
        $script:U.RevertBtn.Content = "Revert $n file$(if($n -ne 1){'s'})"
    } else {
        $script:U.RevertBtn.Visibility = 'Collapsed'
    }
}

function Invoke-GTSafe {
    <#
        Runs a write and reports failure in the status bar rather than
        throwing into the dispatcher, which would kill the window.
    #>
    param([Parameter(Mandatory)][scriptblock]$Action, [string]$Success)
    try {
        & $Action
        if ($Success) { Set-GTStatus $Success good }
        Update-GTRevertButton
        return $true
    } catch {
        Write-GTLog $_.Exception.Message error
        Set-GTStatus $_.Exception.Message error
        return $false
    }
}
