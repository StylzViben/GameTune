#requires -Version 5.1
<#
    GameTune - Source-engine cvar config engine.

    Handles Apex's autoexec.cfg and the game-written local\settings.cfg.

    Design rule: the file text is the single source of truth. Values are
    read from and written back into the original text, so comments, blank
    lines, section banners, ordering, and every key this app does not know
    about survive untouched. A user's hand-annotated autoexec is treated
    as the authority on its own layout; we only ever swap a value inside
    a line we can already see.

    Line shapes handled:
        fps_max "0"                          // comment
        chroma_enable "0"
        bind_US_standard "e" "+use" 0
#>

$script:GTCommentColumn = 63   # default; re-detected per file

function Get-GTCvarRegex {
    <#
        Matches one cvar assignment. The value captured is the LAST quoted
        argument on the line, which is what a bind's action is and what a
        plain cvar's value is.
    #>
    param([Parameter(Mandatory)][string]$Key)
    $k = [regex]::Escape($Key)
    # The trailing \r? matters: .NET's multiline $ anchors before \n only,
    # so without it every CRLF-terminated config on earth fails to match.
    return [regex]::new(
        '(?m)^(?<pre>[ \t]*' + $k + '(?<args>(?:[ \t]+"[^"]*")*?)[ \t]+")(?<val>[^"]*)(?<post>"[ \t]*(?:[-\d.]+)?)(?<cmt>[ \t]*//[^\r\n]*)?(?=\r?$)'
    )
}

function Get-GTCommentColumn {
    <#
        Finds the column this file aligns its trailing comments to, so a
        rewritten line keeps the file's existing look instead of imposing
        ours. Falls back to 63 when the file has no aligned comments.
    #>
    param([string]$Text)
    if (-not $Text) { return 63 }

    $cols = @{}
    foreach ($m in [regex]::Matches($Text, '(?m)^(?<code>[^\r\n/]*\S)[ \t]{2,}//[^\r\n]*(?=\r?$)')) {
        $c = $m.Groups[0].Value.IndexOf('//')
        if ($c -gt 8) {
            if (-not $cols.ContainsKey($c)) { $cols[$c] = 0 }
            $cols[$c]++
        }
    }
    if ($cols.Count -eq 0) { return 63 }
    $best = ($cols.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1)
    return [int]$best.Key
}

function Get-GTCvar {
    <# Value of a cvar, or $null when the key is not in the text. #>
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [Parameter(Mandatory)][string]$Key
    )
    if (-not $Text) { return $null }
    $m = (Get-GTCvarRegex $Key).Match($Text)
    if (-not $m.Success) { return $null }
    return $m.Groups['val'].Value
}

function Test-GTCvar {
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [Parameter(Mandatory)][string]$Key
    )
    return $null -ne (Get-GTCvar -Text $Text -Key $Key)
}

function Set-GTCvar {
    <#
        Returns the text with $Key set to $Value.

        When the key already exists the value is swapped in place and any
        trailing comment is re-aligned to the file's own comment column.
        When it does not exist and -AddUnder names a section banner, the
        line is appended to that section. Without -AddUnder a missing key
        is a no-op and the original text comes back unchanged.
    #>
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Value,
        [string]$AddUnder,
        [string]$Comment
    )

    $col = Get-GTCommentColumn $Text
    $rx = Get-GTCvarRegex $Key

    if ($rx.IsMatch($Text)) {
        $evaluator = {
            param($m)
            $base = $m.Groups['pre'].Value + $Value + '"'
            $trail = $m.Groups['post'].Value
            # Keep a trailing numeric flag such as the "0" on bind lines.
            $flag = [regex]::Match($trail, '"[ \t]*([-\d.]+)$')
            if ($flag.Success) { $base += ' ' + $flag.Groups[1].Value }

            $cmt = $m.Groups['cmt'].Value
            if ($cmt) {
                $c = $cmt.TrimStart(" `t")
                $pad = $col - $base.Length
                if ($pad -lt 1) { $pad = 1 }
                return $base + (' ' * $pad) + $c
            }
            return $base
        }
        return $rx.Replace($Text, $evaluator, 1)
    }

    if (-not $AddUnder) { return $Text }

    # Build the new line with the same alignment as its neighbours.
    $line = '{0} "{1}"' -f $Key, $Value
    if ($Comment) {
        $pad = $col - $line.Length
        if ($pad -lt 1) { $pad = 1 }
        $line += (' ' * $pad) + '// ' + $Comment
    }

    $nl = Get-GTNewline $Text
    $anchor = [regex]::new('(?m)^([ \t]*/{4}[ \t]*' + [regex]::Escape($AddUnder) + '[^\r\n]*\r?\n)')
    $am = $anchor.Match($Text)
    if ($am.Success) {
        # Insert after the banner and the blank line that follows it.
        $insertAt = $am.Index + $am.Length
        $rest = $Text.Substring($insertAt)
        $blank = [regex]::Match($rest, '^(\s*?\r?\n)')
        if ($blank.Success) { $insertAt += $blank.Length }
        return $Text.Substring(0, $insertAt) + $line + $nl + $Text.Substring($insertAt)
    }

    # No such section: append at the end rather than lose the setting.
    $sep = $nl
    if ($Text.Length -gt 0 -and $Text[$Text.Length - 1] -eq "`n") { $sep = '' }
    return $Text + $sep + $line + $nl
}

function Remove-GTCvar {
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [Parameter(Mandatory)][string]$Key
    )
    $rx = [regex]::new('(?m)^[ \t]*' + [regex]::Escape($Key) + '[ \t]+"[^"]*"[^\r\n]*\r?\n?')
    return $rx.Replace($Text, '', 1)
}

function Get-GTCvarAll {
    <#
        Every cvar assignment in the text, in file order, with the line
        number and trailing comment. Powers the built-in editor's library.
    #>
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Text)

    $out = New-Object System.Collections.ArrayList
    if (-not $Text) { return $out }

    $lines = $Text -split "\r?\n"
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $m = [regex]::Match($lines[$i],
            '^[ \t]*(?<key>[A-Za-z_][A-Za-z0-9_.]*)(?<args>(?:[ \t]+"[^"]*")*?)[ \t]+"(?<val>[^"]*)"[ \t]*(?:[-\d.]+)?[ \t]*(?://(?<cmt>[^\r\n]*))?$')
        if (-not $m.Success) { continue }
        [void]$out.Add([pscustomobject]@{
                Key     = $m.Groups['key'].Value
                Value   = $m.Groups['val'].Value
                Args    = $m.Groups['args'].Value.Trim()
                Comment = $m.Groups['cmt'].Value.Trim()
                Line    = $i + 1
            })
    }
    return $out
}

function Get-GTCfgSections {
    <#
        Splits a cfg into its own "//// Name" sections, in file order, so
        the editor's library mirrors how the config is actually laid out
        rather than imposing a grouping of ours.
    #>
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Text)

    $out = New-Object System.Collections.ArrayList
    if (-not $Text) { return $out }

    $current = $null
    foreach ($line in ($Text -split "\r?\n")) {
        $sec = [regex]::Match($line, '^[ \t]*/{4}[ \t]*(.+?)[ \t]*$')
        if ($sec.Success) {
            $current = [pscustomobject]@{ Name = $sec.Groups[1].Value; Keys = (New-Object System.Collections.ArrayList) }
            [void]$out.Add($current)
            continue
        }
        $m = [regex]::Match($line,
            '^[ \t]*(?<key>[A-Za-z_][A-Za-z0-9_.]*)(?<args>(?:[ \t]+"[^"]*")*?)[ \t]+"(?<val>[^"]*)"')
        if (-not $m.Success) { continue }
        if (-not $current) {
            $current = [pscustomobject]@{ Name = 'Settings'; Keys = (New-Object System.Collections.ArrayList) }
            [void]$out.Add($current)
        }
        $k = $m.Groups['key'].Value
        # Binds repeat the same cvar for each key, so identify them by the
        # key they bind rather than collapsing them all into one entry.
        if ($m.Groups['args'].Value) { $k = $k + $m.Groups['args'].Value.Trim() }
        if (-not $current.Keys.Contains($k)) { [void]$current.Keys.Add($k) }
    }
    return $out
}

function Get-GTCfgVersion {
    <# Reads the "CFG version X.Y.Z" marker a config may carry. #>
    param([AllowEmptyString()][string]$Text)
    if (-not $Text) { return $null }
    $m = [regex]::Match($Text, '(?im)^\s*(?://\s*)?CFG\s+version\s+v?([0-9]+(?:\.[0-9]+)*)')
    if ($m.Success) { return 'V' + $m.Groups[1].Value }
    return $null
}
