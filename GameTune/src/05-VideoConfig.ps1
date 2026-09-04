#requires -Version 5.1
<#
    GameTune - Valve KeyValues engine.

    Handles Apex's videoconfig.txt and CS2's cs2_video.txt. Both are a flat
    block of "key" "value" pairs wrapped in a named root, and both games
    rewrite the file wholesale every time they exit, so this engine keeps
    key order and the file's exact whitespace style, which makes our writes
    indistinguishable from the game's own.

    Apex writes LF, CS2 writes CRLF. Every line-anchored regex here has to
    say (?=\r?$) rather than $, because .NET anchors $ before \n only.
#>

function ConvertFrom-GTVideoConfig {
    <#
        Parses videoconfig.txt into an ordered dictionary.
        Key order is preserved so the file can be written back unchanged.
    #>
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Text)

    $kv = [ordered]@{}
    if (-not $Text) { return $kv }

    # The (?=\r?$) is load bearing: with a plain $ this returns nothing at
    # all from CS2's CRLF file, and a zero-key parse looks like a missing
    # file rather than a broken regex.
    foreach ($m in [regex]::Matches($Text, '(?m)^[ \t]*"([^"]+)"[ \t]+"([^"]*)"[ \t]*(?=\r?$)')) {
        $kv[$m.Groups[1].Value] = $m.Groups[2].Value
    }
    return $kv
}

function Get-GTVideoConfigShape {
    <#
        Learns the file's formatting so a rewrite matches it: the root
        block name, the indent, the gap between key and value, and the
        line ending. Defaults match a stock Apex file.
    #>
    param([AllowEmptyString()][string]$Text)

    $shape = [pscustomobject]@{
        Root    = 'VideoConfig'
        Indent  = "`t"
        Gap     = "`t`t"
        Gaps    = @{}
        Newline = "`n"
        Trailer = ''
    }
    if (-not $Text) { return $shape }

    $shape.Newline = Get-GTNewline $Text

    $r = [regex]::Match($Text, '(?m)^[ \t]*"([^"]+)"[ \t]*\r?\n[ \t]*\{')
    if ($r.Success) { $shape.Root = $r.Groups[1].Value }

    # Valve tab-aligns values, so the gap varies with key length. Record
    # each key's own gap; without this a rewrite silently reflows the file.
    $first = $true
    foreach ($m in [regex]::Matches($Text, '(?m)^([ \t]*)"([^"]+)"([ \t]+)"[^"]*"[ \t]*(?=\r?$)')) {
        if ($first) { $shape.Indent = $m.Groups[1].Value; $shape.Gap = $m.Groups[3].Value; $first = $false }
        $shape.Gaps[$m.Groups[2].Value] = $m.Groups[3].Value
    }

    # Apex leaves a trailing space after the closing brace. Keep whatever
    # is there so a no-op write is byte identical.
    $t = [regex]::Match($Text, '(?s)\}([^\}]*)$')
    if ($t.Success) { $shape.Trailer = $t.Groups[1].Value }

    return $shape
}

function ConvertTo-GTVideoConfig {
    <# Serialises the dictionary back to KeyValues text. #>
    param(
        [Parameter(Mandatory)]$Table,
        $Shape
    )
    if (-not $Shape) { $Shape = Get-GTVideoConfigShape '' }

    $nl = $Shape.Newline
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('"').Append($Shape.Root).Append('"').Append($nl)
    [void]$sb.Append('{').Append($nl)
    foreach ($k in $Table.Keys) {
        $gap = $Shape.Gap
        if ($Shape.Gaps -and $Shape.Gaps.ContainsKey($k)) { $gap = $Shape.Gaps[$k] }
        [void]$sb.Append($Shape.Indent).Append('"').Append($k).Append('"')
        [void]$sb.Append($gap).Append('"').Append($Table[$k]).Append('"').Append($nl)
    }
    [void]$sb.Append('}').Append($Shape.Trailer)
    return $sb.ToString()
}

function Read-GTVideoConfig {
    <# Convenience: parse a file and return both table and shape. #>
    param([Parameter(Mandatory)][string]$Path)
    $text = Read-GTText $Path
    if ($null -eq $text) { return $null }
    return [pscustomobject]@{
        Path  = $Path
        Text  = $text
        Table = ConvertFrom-GTVideoConfig $text
        Shape = Get-GTVideoConfigShape $text
    }
}
