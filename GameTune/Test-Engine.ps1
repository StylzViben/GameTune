<#
    Engine tests. Reads the real configs but never writes to them:
    all mutations happen on in-memory strings.
#>

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'src\01-Core.ps1')
. (Join-Path $here 'src\02-Discovery.ps1')
. (Join-Path $here 'src\04-Cfg.ps1')
. (Join-Path $here 'src\05-VideoConfig.ps1')
. (Join-Path $here 'src\06-Backup.ps1')
. (Join-Path $here 'src\08-Ini.ps1')
. (Join-Path $here 'src\11-Fortnite.ps1')

$pass = 0; $fail = 0
function Assert($name, $cond, $detail) {
    if ($cond) { $script:pass++; Write-Host "  PASS  $name" -ForegroundColor Green }
    else { $script:fail++; Write-Host "  FAIL  $name  $detail" -ForegroundColor Red }
}

# --- locate a real autoexec on this machine -------------------------------
$root = Get-GTSteamRoot
$libs = Get-GTSteamLibraries -SteamRoot $root
$apex = @(Get-GTSteamApp -AppId '1172470' -ExeRelative 'r5apex_dx12.exe' -Libraries $libs)

$cfgPath = $null
foreach ($a in $apex) {
    $p = Join-Path $a.Root 'cfg\autoexec.cfg'
    if ((Test-Path -LiteralPath $p) -and (Get-Item -LiteralPath $p).Length -gt 1024) { $cfgPath = $p; break }
}

Write-Host "`n== cvar engine ==" -ForegroundColor Cyan
if (-not $cfgPath) {
    Write-Host '  SKIP  no autoexec.cfg with content found on this machine' -ForegroundColor Yellow
} else {
    Write-Host "  using $cfgPath" -ForegroundColor DarkGray
    $orig = Read-GTText $cfgPath

    Assert 'reads file' ($orig.Length -gt 0) ''
    Assert 'detects LF endings' ((Get-GTNewline $orig) -eq "`n") 'expected LF'

    $col = Get-GTCommentColumn $orig
    Assert 'detects comment column' ($col -gt 20) "got $col"
    Write-Host "  comment column: $col" -ForegroundColor DarkGray

    $ver = Get-GTCfgVersion $orig
    Write-Host "  cfg version: $ver" -ForegroundColor DarkGray

    # read
    $fps = Get-GTCvar -Text $orig -Key 'fps_max'
    Assert 'reads fps_max' ($null -ne $fps) 'null'
    Write-Host "  fps_max = '$fps'" -ForegroundColor DarkGray

    Assert 'missing key returns null' ($null -eq (Get-GTCvar -Text $orig -Key 'gt_not_a_real_cvar')) ''

    # no-op write must be byte identical
    $same = Set-GTCvar -Text $orig -Key 'fps_max' -Value $fps
    Assert 'no-op set is byte identical' ($same -ceq $orig) "len $($same.Length) vs $($orig.Length)"

    # real change touches exactly one line
    $changed = Set-GTCvar -Text $orig -Key 'fps_max' -Value '237'
    Assert 'value changed' ((Get-GTCvar -Text $changed -Key 'fps_max') -eq '237') ''
    $a = $orig -split "`n"; $b = $changed -split "`n"
    $diff = 0
    for ($i = 0; $i -lt [Math]::Max($a.Count, $b.Count); $i++) {
        $x = if ($i -lt $a.Count) { $a[$i] } else { '' }
        $y = if ($i -lt $b.Count) { $b[$i] } else { '' }
        if ($x -cne $y) { $diff++ }
    }
    Assert 'exactly one line differs' ($diff -eq 1) "$diff lines differ"
    Assert 'line count unchanged' ($a.Count -eq $b.Count) "$($a.Count) vs $($b.Count)"

    # comment alignment preserved
    $line = @($b | Where-Object { $_ -match '^fps_max' })[0]
    if ($line -match '//') {
        Assert 'comment stays aligned' ($line.IndexOf('//') -eq $col) "at $($line.IndexOf('//')) want $col"
    }

    # round trip through a longer value keeps alignment
    $wide = Set-GTCvar -Text $orig -Key 'fps_max' -Value '123456'
    $wl = @(($wide -split "`n") | Where-Object { $_ -match '^fps_max' })[0]
    if ($wl -match '//') {
        Assert 'longer value keeps alignment' ($wl.IndexOf('//') -eq $col) "at $($wl.IndexOf('//'))"
    }

    # comments and unrelated keys survive
    $before = ([regex]::Matches($orig, '//')).Count
    $after = ([regex]::Matches($changed, '//')).Count
    Assert 'comment count unchanged' ($before -eq $after) "$before vs $after"

    $allBefore = Get-GTCvarAll $orig
    $allAfter = Get-GTCvarAll $changed
    Assert 'cvar count unchanged' ($allBefore.Count -eq $allAfter.Count) "$($allBefore.Count) vs $($allAfter.Count)"
    Write-Host "  cvars parsed: $($allBefore.Count)" -ForegroundColor DarkGray

    # binds keep their trailing action and any flag
    $bind = Get-GTCvar -Text $orig -Key 'bind_US_standard'
    Write-Host "  first bind action: '$bind'" -ForegroundColor DarkGray

    # adding a new key under a section
    $added = Set-GTCvar -Text $orig -Key 'gt_test_key' -Value '1' -AddUnder 'Performance' -Comment 'added by test'
    Assert 'adds missing key' ((Get-GTCvar -Text $added -Key 'gt_test_key') -eq '1') ''
    Assert 'add grows by one line' ((($added -split "`n").Count) -eq ($a.Count + 1)) ''
    $addedLine = @(($added -split "`n") | Where-Object { $_ -match '^gt_test_key' })[0]
    Assert 'added line is aligned' ($addedLine.IndexOf('//') -eq $col) "at $($addedLine.IndexOf('//'))"

    # removing it again returns the original
    $removed = Remove-GTCvar -Text $added -Key 'gt_test_key'
    Assert 'remove restores original' ($removed -ceq $orig) 'not identical'

    # missing key without -AddUnder is a no-op
    $noop = Set-GTCvar -Text $orig -Key 'gt_absent' -Value '1'
    Assert 'missing key without AddUnder is no-op' ($noop -ceq $orig) ''
}

# --- settings.cfg ---------------------------------------------------------
Write-Host "`n== settings.cfg (game-written) ==" -ForegroundColor Cyan
$sg = Get-GTSavedGames
$setPath = if ($sg) { Join-Path $sg 'Respawn\Apex\local\settings.cfg' } else { $null }
if (-not $setPath -or -not (Test-Path -LiteralPath $setPath)) {
    Write-Host '  SKIP  no settings.cfg on this machine' -ForegroundColor Yellow
} else {
    $st = Read-GTText $setPath
    $all = Get-GTCvarAll $st
    Assert 'parses settings.cfg' ($all.Count -gt 20) "$($all.Count)"
    Write-Host "  entries: $($all.Count)" -ForegroundColor DarkGray
    foreach ($k in 'gfx_nvnUseLowLatency', 'gfx_nvnUseLowLatencyBoost', 'gfx_amdUseLowLatency', 'mouse_sensitivity') {
        $v = Get-GTCvar -Text $st -Key $k
        Write-Host ("  {0,-28} = {1}" -f $k, $v) -ForegroundColor DarkGray
    }
    Assert 'reads reflex cvar' ($null -ne (Get-GTCvar -Text $st -Key 'gfx_nvnUseLowLatency')) ''
    $t2 = Set-GTCvar -Text $st -Key 'gfx_nvnUseLowLatency' -Value '1'
    Assert 'sets reflex cvar' ((Get-GTCvar -Text $t2 -Key 'gfx_nvnUseLowLatency') -eq '1') ''
    Assert 'settings.cfg no-op identical' ((Set-GTCvar -Text $st -Key 'mouse_sensitivity' -Value (Get-GTCvar -Text $st -Key 'mouse_sensitivity')) -ceq $st) ''
    # a bind line must keep its trailing flag
    $bindLine = @(($st -split "\r?\n") | Where-Object { $_ -match '^bind_US_standard\s+"e"' })[0]
    if ($bindLine) {
        Write-Host "  bind line: $bindLine" -ForegroundColor DarkGray
        $bindEdit = Set-GTCvar -Text $st -Key 'bind_US_standard' -Value '+walk'
        $editedLine = @(($bindEdit -split "\r?\n") | Where-Object { $_ -match '^bind_US_standard' })[0]
        Assert 'bind keeps its trailing flag' ($editedLine -match '"\s+[-\d.]+\s*$') "got: $editedLine"
    }
}

# --- videoconfig.txt ------------------------------------------------------
Write-Host "`n== videoconfig.txt ==" -ForegroundColor Cyan
$vidPath = if ($sg) { Join-Path $sg 'Respawn\Apex\local\videoconfig.txt' } else { $null }
if (-not $vidPath -or -not (Test-Path -LiteralPath $vidPath)) {
    Write-Host '  SKIP  no videoconfig.txt on this machine' -ForegroundColor Yellow
} else {
    $vt = Read-GTText $vidPath
    $kv = ConvertFrom-GTVideoConfig $vt
    $shape = Get-GTVideoConfigShape $vt
    Assert 'parses videoconfig' ($kv.Count -gt 30) "$($kv.Count)"
    Write-Host "  keys: $($kv.Count)  root: $($shape.Root)" -ForegroundColor DarkGray

    $rt = ConvertTo-GTVideoConfig $kv $shape
    Assert 'videoconfig round trips byte for byte' ($rt -ceq $vt) "len $($rt.Length) vs $($vt.Length)"

    $kv2 = ConvertFrom-GTVideoConfig $vt
    $kv2['setting.mat_picmip'] = '2'
    $rt2 = ConvertTo-GTVideoConfig $kv2 $shape
    $back = ConvertFrom-GTVideoConfig $rt2
    Assert 'videoconfig edit survives' ($back['setting.mat_picmip'] -eq '2') ''
    Assert 'videoconfig key count stable' ($back.Count -eq $kv.Count) ''
    Assert 'videoconfig order stable' (@($back.Keys)[0] -eq @($kv.Keys)[0]) ''
}

# --- Unreal INI engine ----------------------------------------------------
<#
    Note for anyone extending this: a positional line-by-line diff reports
    every line after an insert as changed, so an added key looks like ~40
    changes. Count the lines that are genuinely absent from the other side
    instead. And do not name a helper "Diff": that is a built-in alias for
    Compare-Object, and aliases outrank functions in PowerShell's command
    resolution, so the function is shadowed without any error.
#>
function Get-LineDelta($a, $b) {
    $x = $a -split "`r`n"; $y = $b -split "`r`n"
    $n = 0
    for ($i = 0; $i -lt [Math]::Max($x.Count, $y.Count); $i++) { if ($x[$i] -ne $y[$i]) { $n++ } }
    return $n
}

Write-Host "`n== unreal ini engine ==" -ForegroundColor Cyan
$fort = Get-GTFortnite
if (-not $fort -or -not (Test-Path -LiteralPath $fort.Path)) {
    Write-Host '  SKIP  no Fortnite GameUserSettings.ini on this machine' -ForegroundColor Yellow
} else {
    Write-Host "  using $($fort.Path)" -ForegroundColor DarkGray
    $gus = Read-GTText $fort.Path
    $MAIN = $script:GTFnMain
    $SGS = $script:GTFnSg

    Assert 'reads ini' ($gus.Length -gt 0) ''
    Assert 'detects CRLF' ((Get-GTNewline $gus) -eq "`r`n") 'expected CRLF'
    Assert 'keeps METADATA header' ($gus.StartsWith(';METADATA=')) ''
    Assert 'finds sections' ((Get-GTIniSections -Text $gus).Count -ge 5) ''
    Assert 'reads a main key' ($null -ne (Get-GTIniValue -Text $gus -Section $MAIN -Key 'FrameRateLimit')) ''
    Assert 'reads a scalability key' ($null -ne (Get-GTIniValue -Text $gus -Section $SGS -Key 'sg.ShadowQuality')) ''
    Assert 'missing key returns null' ($null -eq (Get-GTIniValue -Text $gus -Section $MAIN -Key 'NoSuchKeyHere')) ''

    # A no-op write has to come back byte identical, or every launch would
    # churn the file and the backups would be meaningless.
    $same = Set-GTIniValue -Text $gus -Section $MAIN -Key 'FrameRateLimit' `
        -Value (Get-GTIniValue -Text $gus -Section $MAIN -Key 'FrameRateLimit')
    Assert 'no-op write is byte identical' ($same -ceq $gus) ''

    $one = Set-GTIniValue -Text $gus -Section $MAIN -Key 'bMotionBlur' -Value 'True'
    Assert 'one edit changes one line' ((Get-LineDelta $gus $one) -eq 1) "got $(Get-LineDelta $gus $one)"
    Assert 'edit reads back' ((Get-GTIniValue -Text $one -Section $MAIN -Key 'bMotionBlur') -eq 'True') ''

    # Duplicate keys are lists the game owns. Collapsing them loses data.
    $dupA = (Get-GTIniValues -Text $gus -Section $MAIN -Key 'RecentSelections').Count
    $dupB = (Get-GTIniValues -Text $one -Section $MAIN -Key 'RecentSelections').Count
    Assert 'duplicate keys survive an edit' ($dupA -eq $dupB -and $dupA -gt 1) "before $dupA after $dupB"

    # One line in this file is about 4 KB. It must never wrap.
    $bigA = ($gus -split "`r`n" | Where-Object { $_ -like 'RowIdToOfferSeenLevel=*' })
    $bigB = ($one -split "`r`n" | Where-Object { $_ -like 'RowIdToOfferSeenLevel=*' })
    if ($bigA) { Assert 'very long line untouched' ($bigA -ceq $bigB) '' }

    Assert 'missing key without -Add is a no-op' `
        ((Set-GTIniValue -Text $gus -Section $MAIN -Key 'NoSuchKeyHere' -Value '1') -ceq $gus) ''

    # -Add must not double the blank line that separates two sections.
    $added = Set-GTIniValue -Text $gus -Section $SGS -Key 'sg.TestOnlyKey' -Value '7' -Add
    Assert '-Add writes the key' ((Get-GTIniValue -Text $added -Section $SGS -Key 'sg.TestOnlyKey') -eq '7') ''
    Assert '-Add adds exactly one line' `
        ((($added -split "`r`n").Count - ($gus -split "`r`n").Count) -eq 1) ''
    Assert '-Add keeps single blank line before next section' `
        ($added -notmatch 'sg\.TestOnlyKey=7\r\n\r\n\r\n') ''
    Assert '-Add leaves other sections alone' `
        ((Get-GTIniValues -Text $added -Section $MAIN -Key 'RecentSelections').Count -eq $dupA) ''

    # Engine.ini: 956 Paths= lines, and CachedClientID in two sections.
    $enginePath = Join-Path $fort.ConfigDir 'Engine.ini'
    if (Test-Path -LiteralPath $enginePath) {
        $eng = Read-GTText $enginePath
        $paths = (Get-GTIniValues -Text $eng -Section 'Core.System' -Key 'Paths').Count
        $gameSec = 'GameNetDriver StatelessConnectHandlerComponent'
        $beaconSec = 'BeaconNetDriver StatelessConnectHandlerComponent'
        $eng2 = Set-GTIniValue -Text $eng -Section $gameSec -Key 'CachedClientID' -Value '99'
        Assert 'engine.ini Paths list survives' `
            ((Get-GTIniValues -Text $eng2 -Section 'Core.System' -Key 'Paths').Count -eq $paths) "had $paths"
        Assert 'section scoping edits only its own section' `
            ((Get-GTIniValue -Text $eng2 -Section $gameSec -Key 'CachedClientID') -eq '99' -and
            (Get-GTIniValue -Text $eng2 -Section $beaconSec -Key 'CachedClientID') -eq
            (Get-GTIniValue -Text $eng -Section $beaconSec -Key 'CachedClientID')) ''
        Assert 'engine.ini one edit changes one line' ((Get-LineDelta $eng $eng2) -eq 1) ''
    }

    # --- fortnite preset --------------------------------------------------
    Write-Host "`n== fortnite preset ==" -ForegroundColor Cyan

    $reported = Get-GTFortnitePresetDiff -Text $gus
    $applied = Set-GTFortnitePreset -Text $gus
    $moved = Get-LineDelta $gus $applied.Text
    Assert 'diff count matches applied count' ($reported -eq $applied.Count) "diff $reported applied $($applied.Count)"
    Assert 'applied count matches lines moved' ($applied.Count -eq $moved) "applied $($applied.Count) moved $moved"
    Assert 'preset is idempotent' ((Set-GTFortnitePreset -Text $applied.Text).Count -eq 0) ''
    Assert 'preset adds no lines' `
        ((($applied.Text -split "`r`n").Count) -eq (($gus -split "`r`n").Count)) ''
    Assert 'preset keeps duplicate keys' `
        ((Get-GTIniValues -Text $applied.Text -Section $MAIN -Key 'RecentSelections').Count -eq $dupA) ''
    Assert 'preset keeps METADATA header' ($applied.Text.StartsWith(';METADATA=')) ''
    Assert 'preset stays CRLF' `
        (([regex]::Matches($applied.Text, "`n")).Count -eq ([regex]::Matches($applied.Text, "`r`n")).Count) ''

    foreach ($p in $script:GTFnPreset) {
        $got = Get-GTIniValue -Text $applied.Text -Section $p.S -Key $p.K
        if ($null -eq $got) { continue }
        Assert "preset sets $($p.K)" ($got -eq $p.V) "wanted $($p.V) got $got"
    }

    # Companion keys have to move with the key that owns them, or Fortnite
    # sees the pair disagree and puts the old value back.
    $sync = Set-GTFnValue -Text $gus -Key 'sg.ReflectionQuality' -Value '3'
    Assert 'companion keys follow their owner' `
        ((Get-GTFnValue -Text $sync -Key 'DesiredReflectionQuality') -eq '3' -and
        (Get-GTFnValue -Text $sync -Key 'PreNaniteReflectionQuality') -eq '3') ''
    $aud = Set-GTFnValue -Text $gus -Key 'AudioQualityLevel' -Value '0'
    Assert 'audio pair stays matched' `
        ((Get-GTFnValue -Text $aud -Key 'LastConfirmedAudioQualityLevel') -eq '0') ''

    # Every key the UI offers must actually resolve, or a group renders empty.
    $missing = @()
    foreach ($g in $script:GTFnGroups) {
        foreach ($k in $g.Keys) {
            if (-not $script:GTFnMeta.ContainsKey($k)) { $missing += "$k (no meta)" }
        }
    }
    Assert 'every grouped key has meta' ($missing.Count -eq 0) ($missing -join ', ')
}

Write-Host "`n$pass passed, $fail failed" -ForegroundColor $(if ($fail) { 'Red' } else { 'Green' })
if ($fail) { exit 1 }
