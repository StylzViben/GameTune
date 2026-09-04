#requires -Version 5.1
<#
    GameTune - Unreal INI engine, for Fortnite's GameUserSettings.ini.

    Design rule, the same one 04-Cfg.ps1 follows: the file text is the
    single source of truth. A value is swapped inside a line we can already
    see, and everything else in the file is returned untouched.

    That rule is not stylistic here, it is required. A real
    GameUserSettings.ini holds 217 keys in its main section of which this
    app understands about 25. Parsing to a dictionary and serialising back,
    the way 05-VideoConfig.ps1 can safely do with Apex's small flat
    videoconfig.txt, would put the other 192 at risk. Three properties of
    the file would not survive it:

      * Duplicate keys are load bearing. "RecentSelections" appears 4 times
        and "UserMixCurrentValues" 9 times; in Engine.ini "Paths" appears
        956 times. A hashtable collapses all of them into one.
      * One line is roughly 4000 characters ("RowIdToOfferSeenLevel").
        It must never be wrapped or reflowed.
      * The leading ";METADATA=(Diff=true, UseCommands=true)" comment sits
        above the first section and has to stay there.

    Line shapes handled:
        FrameRateLimit=160.000000
        sg.ShadowQuality=0
        +Paths=../../../Engine/Content
#>

function Get-GTIniSectionRange {
    <#
        Character offsets of one section's body: Start is just past the
        header line, End is the index of the next section header or the end
        of the text. Returns $null when the section is not present.

        Section names are matched literally. Fortnite's are full of
        characters a regex would otherwise read as syntax, such as
        "[/Script/FortniteGame.FortGameUserSettings]", and Engine.ini has
        one with a space in it.
    #>
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [Parameter(Mandatory)][string]$Section
    )
    if (-not $Text) { return $null }

    # The trailing \r? matters: .NET's multiline $ anchors before \n only,
    # and every file this engine touches is CRLF.
    $head = [regex]::new('(?m)^\[' + [regex]::Escape($Section) + '\][ \t]*(?=\r?$)')
    $m = $head.Match($Text)
    if (-not $m.Success) { return $null }

    # Body starts after the header line's own newline.
    $start = $m.Index + $m.Length
    $nlEnd = [regex]::Match($Text.Substring($start), '^\r?\n')
    if ($nlEnd.Success) { $start += $nlEnd.Length }

    $next = [regex]::Match($Text.Substring($start), '(?m)^\[[^\r\n\]]*\][ \t]*(?=\r?$)')
    $end = if ($next.Success) { $start + $next.Index } else { $Text.Length }

    return [pscustomobject]@{ Start = $start; End = $end; HeaderIndex = $m.Index }
}

function Test-GTIniSection {
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [Parameter(Mandatory)][string]$Section
    )
    return $null -ne (Get-GTIniSectionRange -Text $Text -Section $Section)
}

function Get-GTIniKeyRegex {
    <#
        Matches one assignment. The optional leading + is Unreal's
        array-append form; it is captured into <pre> so a rewrite puts back
        whatever the file already had.
    #>
    param([Parameter(Mandatory)][string]$Key)
    return [regex]::new(
        '(?m)^(?<pre>[ \t]*\+?' + [regex]::Escape($Key) + '[ \t]*=)(?<val>[^\r\n]*)(?=\r?$)'
    )
}

function Get-GTIniValue {
    <#
        Value of a key inside a section, or $null when either is absent.
        Returns the first occurrence only; see Get-GTIniValues for the
        keys that legitimately repeat.
    #>
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [Parameter(Mandatory)][string]$Section,
        [Parameter(Mandatory)][string]$Key
    )
    $r = Get-GTIniSectionRange -Text $Text -Section $Section
    if (-not $r) { return $null }

    $body = $Text.Substring($r.Start, $r.End - $r.Start)
    $m = (Get-GTIniKeyRegex $Key).Match($body)
    if (-not $m.Success) { return $null }
    return $m.Groups['val'].Value
}

function Get-GTIniValues {
    <#
        Every value for a repeating key, in file order. Nothing in the app
        writes these, but reading them is how a test proves a write left
        them alone.
    #>
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [Parameter(Mandatory)][string]$Section,
        [Parameter(Mandatory)][string]$Key
    )
    $out = New-Object System.Collections.ArrayList
    $r = Get-GTIniSectionRange -Text $Text -Section $Section
    if (-not $r) { return $out }

    $body = $Text.Substring($r.Start, $r.End - $r.Start)
    foreach ($m in (Get-GTIniKeyRegex $Key).Matches($body)) {
        [void]$out.Add($m.Groups['val'].Value)
    }
    return $out
}

function Set-GTIniValue {
    <#
        Returns the text with $Key set to $Value inside $Section.

        Only the first occurrence in that section is rewritten. That is
        deliberate: the keys which repeat are lists the game owns, and
        rewriting all of them would flatten a list into a single repeated
        entry.

        A missing key, or a missing section, is a no-op unless -Add is
        given, in which case the key is appended to the section and the
        section to the file. Without -Add the original text comes back
        unchanged, so a caller cannot silently invent settings.
    #>
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [Parameter(Mandatory)][string]$Section,
        [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Value,
        [switch]$Add
    )

    $nl = Get-GTNewline $Text
    $r = Get-GTIniSectionRange -Text $Text -Section $Section

    if (-not $r) {
        if (-not $Add) { return $Text }
        $lead = if ($Text) { $Text.TrimEnd() + $nl + $nl } else { '' }
        return $lead + '[' + $Section + ']' + $nl + $Key + '=' + $Value + $nl
    }

    $before = $Text.Substring(0, $r.Start)
    $body = $Text.Substring($r.Start, $r.End - $r.Start)
    $after = $Text.Substring($r.End)

    $rx = Get-GTIniKeyRegex $Key
    if ($rx.IsMatch($body)) {
        # Replace the value only. $pre carries the indent, any + prefix and
        # the spacing around =, so the line keeps its exact shape.
        $v = $Value
        $newBody = $rx.Replace($body, { param($m) $m.Groups['pre'].Value + $v }, 1)
        return $before + $newBody + $after
    }

    if (-not $Add) { return $Text }

    # Append inside the section, above the blank line that separates it from
    # the next one, so the file's own spacing is preserved. $trail already
    # carries the newline that ended the last line plus that blank line, so
    # the new key must not add another one of its own.
    $trail = [regex]::Match($body, '(?s)((?:\r?\n)*)$')
    $keep = $body.Substring(0, $body.Length - $trail.Length)
    $sep = if ($keep -and -not $keep.EndsWith("`n")) { $nl } else { '' }
    return $before + $keep + $sep + $Key + '=' + $Value + $trail.Value + $after
}

function Get-GTIniSections {
    <# Section names in file order. Used by tests and diagnostics. #>
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Text)

    $out = New-Object System.Collections.ArrayList
    if (-not $Text) { return $out }
    foreach ($m in [regex]::Matches($Text, '(?m)^\[([^\r\n\]]*)\][ \t]*(?=\r?$)')) {
        [void]$out.Add($m.Groups[1].Value)
    }
    return $out
}
