<#
    Write, backup and revert tests.

    Operates only on copies in a temp folder. The real game configs are
    read once as source material and never written to.
#>

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
foreach ($f in (Get-ChildItem (Join-Path $here 'src') -Filter '*.ps1' | Sort-Object Name)) {
    if ($f.Name -match '^(20|30|40|99)-') { continue }   # UI not needed
    . $f.FullName
}

$pass = 0; $fail = 0
function Assert($name, $cond, $detail) {
    if ($cond) { $script:pass++; Write-Host "  PASS  $name" -ForegroundColor Green }
    else { $script:fail++; Write-Host "  FAIL  $name  $detail" -ForegroundColor Red }
}

$tmp = Join-Path $env:TEMP ("gametune-test-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
[void](New-Item -ItemType Directory -Path $tmp -Force)
Write-Host "sandbox: $tmp" -ForegroundColor DarkGray

try {
    # --- source material from the real machine ---------------------------
    $steam = Get-GTSteamRoot
    $libs = Get-GTSteamLibraries -SteamRoot $steam
    $apex = @(Get-GTSteamApp -AppId '1172470' -ExeRelative 'r5apex_dx12.exe' -Libraries $libs)
    $realCfg = $null
    foreach ($a in $apex) {
        $p = Join-Path $a.Root 'cfg\autoexec.cfg'
        if ((Test-Path -LiteralPath $p) -and (Get-Item -LiteralPath $p).Length -gt 1024) { $realCfg = $p; break }
    }
    $sg = Get-GTSavedGames
    $realVid = if ($sg) { Join-Path $sg 'Respawn\Apex\local\videoconfig.txt' } else { $null }

    if (-not $realCfg) { Write-Host 'SKIP: no autoexec to copy' -ForegroundColor Yellow; exit 0 }

    $cfg = Join-Path $tmp 'autoexec.cfg'
    Copy-Item -LiteralPath $realCfg -Destination $cfg
    $origBytes = [IO.File]::ReadAllBytes($cfg)

    Write-Host "`n== write ==" -ForegroundColor Cyan

    $text = Read-GTText $cfg
    $new = Set-GTCvar -Text $text -Key 'fps_max' -Value '311'
    Save-GTFileWithBackup -Key 't.cfg' -Path $cfg -Text $new

    Assert 'file changed on disk' ((Get-GTCvar -Text (Read-GTText $cfg) -Key 'fps_max') -eq '311') ''
    Assert 'backup created' ((Get-GTBackupCount) -eq 1) "$(Get-GTBackupCount)"

    $bk = $script:GT.Backups['t.cfg'].Backup
    Assert 'backup file exists' (Test-Path -LiteralPath $bk) $bk
    Assert 'backup named for today' ($bk -match '\.\d{4}-\d{2}-\d{2}\.bak$') $bk
    Assert 'backup is byte identical to original' (
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($bk)) -eq [Convert]::ToBase64String($origBytes)) ''

    # no BOM, LF preserved
    $wroteBytes = [IO.File]::ReadAllBytes($cfg)
    Assert 'no BOM written' (-not ($wroteBytes[0] -eq 0xEF -and $wroteBytes[1] -eq 0xBB)) ''
    $wroteText = [IO.File]::ReadAllText($cfg)
    Assert 'line endings preserved' (([regex]::Matches($wroteText, "`r`n")).Count -eq 0) 'CRLF appeared'
    Assert 'comment count preserved' (
        ([regex]::Matches($wroteText, '//')).Count -eq ([regex]::Matches([Text.Encoding]::UTF8.GetString($origBytes), '//')).Count) ''

    Write-Host "`n== second write reuses the first backup ==" -ForegroundColor Cyan
    $t2 = Set-GTCvar -Text (Read-GTText $cfg) -Key 'fps_max' -Value '144'
    Save-GTFileWithBackup -Key 't.cfg' -Path $cfg -Text $t2
    Assert 'still one backup' ((Get-GTBackupCount) -eq 1) "$(Get-GTBackupCount)"
    Assert 'backup path unchanged' ($script:GT.Backups['t.cfg'].Backup -eq $bk) ''
    Assert 'second value written' ((Get-GTCvar -Text (Read-GTText $cfg) -Key 'fps_max') -eq '144') ''

    Write-Host "`n== revert ==" -ForegroundColor Cyan
    $n = Restore-GTAll
    Assert 'revert reports one file' ($n -eq 1) "$n"
    Assert 'backups cleared' ((Get-GTBackupCount) -eq 0) ''
    Assert 'file restored byte for byte' (
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($cfg)) -eq [Convert]::ToBase64String($origBytes)) ''

    Write-Host "`n== read-only handling ==" -ForegroundColor Cyan
    [void](Set-GTReadOnly -Path $cfg -ReadOnly $true)
    Assert 'reports read-only' (Test-GTReadOnly -Path $cfg) ''
    $threw = $false
    try { Write-GTText -Path $cfg -Text 'x' } catch { $threw = $true }
    Assert 'write refuses on read-only file' $threw 'no exception'
    Assert 'file untouched after refusal' (
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($cfg)) -eq [Convert]::ToBase64String($origBytes)) ''
    [void](Set-GTReadOnly -Path $cfg -ReadOnly $false)

    Write-Host "`n== backup never clobbers ==" -ForegroundColor Cyan
    $script:GT.Backups.Clear()
    Save-GTFileWithBackup -Key 't.cfg' -Path $cfg -Text (Read-GTText $cfg)
    $bk2 = $script:GT.Backups['t.cfg'].Backup
    Assert 'second session gets a new backup name' ($bk2 -ne $bk) "$bk2"
    Assert 'first backup still on disk' (Test-Path -LiteralPath $bk) ''
    $script:GT.Backups.Clear()

    # --- videoconfig ------------------------------------------------------
    if ($realVid -and (Test-Path -LiteralPath $realVid)) {
        Write-Host "`n== videoconfig write ==" -ForegroundColor Cyan
        $vid = Join-Path $tmp 'videoconfig.txt'
        Copy-Item -LiteralPath $realVid -Destination $vid
        # Copy-Item carries the read-only attribute across, and the real
        # file may be locked by the app's own lock toggle.
        [void](Set-GTReadOnly -Path $vid -ReadOnly $false)
        $vOrig = [IO.File]::ReadAllBytes($vid)

        $vc = Read-GTVideoConfig -Path $vid
        $before = $vc.Table['setting.csm_enabled']
        $changed = Set-GTApexPreset -Table $vc.Table
        Write-Host "  preset changed $changed keys (was csm_enabled=$before)" -ForegroundColor DarkGray

        Save-GTFileWithBackup -Key 't.vid' -Path $vid -Text (ConvertTo-GTVideoConfig $vc.Table $vc.Shape)
        $after = Read-GTVideoConfig -Path $vid
        Assert 'preset applied' ($after.Table['setting.csm_enabled'] -eq '0') ''
        Assert 'key count unchanged' ($after.Table.Count -eq $vc.Table.Count) ''
        Assert 'resolution untouched' (
            $after.Table['setting.defaultres'] -eq (ConvertFrom-GTVideoConfig ([Text.Encoding]::UTF8.GetString($vOrig)))['setting.defaultres']) ''
        Assert 'gamma untouched' (
            $after.Table['setting.gamma'] -eq (ConvertFrom-GTVideoConfig ([Text.Encoding]::UTF8.GetString($vOrig)))['setting.gamma']) ''
        Assert 'adaptive res floor zeroed' ($after.Table['setting.dvs_gpuframetime_min'] -eq '0') ''
        Assert 'adaptive res ceiling zeroed' ($after.Table['setting.dvs_gpuframetime_max'] -eq '0') ''

        [void](Restore-GTFile -Key 't.vid')
        Assert 'videoconfig reverts byte for byte' (
            [Convert]::ToBase64String([IO.File]::ReadAllBytes($vid)) -eq [Convert]::ToBase64String($vOrig)) ''

        # applying the preset twice must be a no-op the second time
        $vc2 = Read-GTVideoConfig -Path $vid
        [void](Set-GTApexPreset -Table $vc2.Table)
        $firstPass = ConvertTo-GTVideoConfig $vc2.Table $vc2.Shape
        [void](Set-GTApexPreset -Table $vc2.Table)
        Assert 'preset is idempotent' ((ConvertTo-GTVideoConfig $vc2.Table $vc2.Shape) -ceq $firstPass) ''
    }

    # --- steam launch options --------------------------------------------
    $steamRoot = Get-GTSteamRoot
    $users = @(Get-GTSteamUsers -SteamRoot $steamRoot)
    $owner = if ($users.Count) { Get-GTSteamUserForApp -Users $users -AppId '1172470' } else { $null }
    if ($owner) {
        Write-Host "`n== steam launch options ==" -ForegroundColor Cyan
        Write-Host "  account: $($owner.PersonaName)" -ForegroundColor DarkGray

        $lc = Join-Path $tmp 'localconfig.vdf'
        Copy-Item -LiteralPath $owner.LocalConfig -Destination $lc
        $lcOrig = Read-GTText $lc
        $val = '-novid -dev +exec autoexec -forcenovsync'

        $lcNew = Set-GTSteamLaunchOptions -Text $lcOrig -AppId '1172470' -Value $val
        Assert 'writes launch options' ($null -ne $lcNew) 'returned null'

        $a = $lcOrig -split "`n"; $b = $lcNew -split "`n"
        $diff = 0
        for ($i = 0; $i -lt [Math]::Max($a.Count, $b.Count); $i++) {
            $x = if ($i -lt $a.Count) { $a[$i] } else { '' }
            $y = if ($i -lt $b.Count) { $b[$i] } else { '' }
            if ($x -cne $y) { $diff++ }
        }
        Assert 'exactly one line differs' ($diff -eq 1) "$diff"
        Assert 'line count unchanged' ($a.Count -eq $b.Count) ''
        Assert 'no duplicate LaunchOptions key' (
            ([regex]::Matches($lcNew, '"LaunchOptions"')).Count -eq ([regex]::Matches($lcOrig, '"LaunchOptions"')).Count) ''
        Assert 'braces stay balanced' (
            ([regex]::Matches($lcNew, '\{')).Count -eq ([regex]::Matches($lcOrig, '\{')).Count -and
            ([regex]::Matches($lcNew, '\}')).Count -eq ([regex]::Matches($lcOrig, '\}')).Count) ''
        Assert 'idempotent' ((Set-GTSteamLaunchOptions -Text $lcNew -AppId '1172470' -Value $val) -ceq $lcNew) ''
        Assert 'unknown appid returns null' (
            $null -eq (Set-GTSteamLaunchOptions -Text $lcOrig -AppId '999999999' -Value 'x')) ''

        # the value really landed in the Apex block, not some other app's
        $m = [regex]::Match($lcNew, '(?m)^[ \t]*"1172470"[ \t]*\r?\n[ \t]*\{')
        $bp = $lcNew.IndexOf('{', $m.Index)
        $blk = $lcNew.Substring($bp, (Get-GTVdfBlockEnd -Text $lcNew -OpenIndex $bp) - $bp + 1)
        Assert 'value lands in the Apex block' (
            [regex]::Match($blk, '"LaunchOptions"\s+"([^"]*)"').Groups[1].Value -eq $val) ''

        # quotes and backslashes must be escaped, not injected raw
        $tricky = Set-GTSteamLaunchOptions -Text $lcOrig -AppId '1172470' -Value 'a"b\c'
        Assert 'escapes quotes and backslashes' ($tricky -match '"LaunchOptions"\s+"a\\"b\\\\c"') 'not escaped'
        Assert 'escaping keeps braces balanced' (
            ([regex]::Matches($tricky, '\}')).Count -eq ([regex]::Matches($lcOrig, '\}')).Count) ''
    } else {
        Write-Host "`n== steam launch options ==  SKIP (no account with an Apex block)" -ForegroundColor Yellow
    }

    <#
        The crosshair block against the real CS2 autoexec on this machine.
        Everything outside the two banners has to come back byte identical:
        the block is written into a config someone wrote by hand, and eating
        one of their lines would be the worst thing this page could do.
    #>
    Write-Host "`n== cs2 crosshair block ==" -ForegroundColor Cyan
    $cs2 = Get-GTCs2 -Machine (Get-GTMachine)
    if ($cs2 -and (Test-Path -LiteralPath $cs2.AutoexecPath)) {
        $orig = Read-GTText $cs2.AutoexecPath
        Write-Host "  $($cs2.AutoexecPath)" -ForegroundColor DarkGray
        Write-Host "  $($orig.Length) chars, $((($orig -split "`n").Count)) lines" -ForegroundColor DarkGray

        $one = @{ Name = 'long range'; Key = 'kp_end'
            Code = 'CSGO-Cn37R-YE7vo-pLCAL-aURmZ-z6zkG'; C = (New-GTCs2Crosshair)
        }
        $withBlock = Set-GTCs2XhBlock -Text $orig -Crosshairs @($one)

        Assert 'block was added' ($withBlock -ne $orig) ''
        Assert 'the original text is still a prefix' ($withBlock.StartsWith($orig.TrimEnd("`r", "`n"))) ''
        Assert 'removing it again restores the file byte for byte' (
            (Set-GTCs2XhBlock -Text $withBlock -Crosshairs @()) -ceq $orig) 'not byte identical'

        # Line endings are the file's own, not whatever this machine defaults to.
        $nl = Get-GTNewline $orig
        $added = $withBlock.Substring($orig.Length)
        Assert 'the block uses the file own line endings' (
            $nl -eq "`n" -or $added -notmatch "(?<!`r)`n") "file uses $(if($nl -eq "`r`n"){'CRLF'}else{'LF'})"

        # Every line the user already had must survive unchanged.
        $before = @($orig -split "\r?\n")
        $after = @($withBlock -split "\r?\n")
        $lost = @($before | Where-Object { $_ -and ($after -cnotcontains $_) })
        Assert 'no existing line was changed or lost' ($lost.Count -eq 0) ($lost -join ' | ')

        # A hand-written line is only rewritten when the key is asked for.
        $capped = Set-GTCvar -Text $orig -Key 'fps_max' -Value '400' -AddUnder 'FPS'
        Assert 'fps_max lands under the file own FPS banner' (
            $capped -match '(?m)^//\s*-+\s*FPS\s*-+\s*$\r?\n(?:.*\r?\n)*?fps_max 400\b') 'not in the FPS section'
        Assert 'fps_max is written unquoted, like its neighbours' (
            $capped -match '(?m)^fps_max 400\s*(?=\r?$)') 'quoted in an unquoted file'
        Assert 'nothing else moved' (
            @(@($capped -split "\r?\n") | Where-Object { $_ -and ($before -cnotcontains $_) }).Count -eq 1) ''
    } else {
        Write-Host '  SKIP (no CS2 autoexec.cfg on this PC)' -ForegroundColor Yellow
    }

    Write-Host "`n== file that did not exist is removed on revert ==" -ForegroundColor Cyan
    $fresh = Join-Path $tmp 'new-autoexec.cfg'
    Save-GTFileWithBackup -Key 't.new' -Path $fresh -Text "fps_max `"0`"`n"
    Assert 'new file created' (Test-Path -LiteralPath $fresh) ''
    [void](Restore-GTFile -Key 't.new')
    Assert 'new file removed on revert' (-not (Test-Path -LiteralPath $fresh)) ''

} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "`n$pass passed, $fail failed" -ForegroundColor $(if ($fail) { 'Red' } else { 'Green' })
if ($fail) { exit 1 }
