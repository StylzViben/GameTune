#requires -Version 5.1
<#
    GameTune - backups and revert.

    Every change this app makes is applied immediately, so the safety net
    is the backup taken before the first write of a session. Rules:

      * One backup per file per session, taken before the first write.
      * The backup sits beside the original as <name>.<date>.bak so it is
        obvious in Explorer and travels with the game folder.
      * An existing backup is never overwritten; a counter is appended.
      * Revert copies the backup back and clears the session record.
#>

function Get-GTBackupPath {
    param([Parameter(Mandatory)][string]$Path)
    $base = "$Path.$($script:GT.Stamp).bak"
    if (-not (Test-Path -LiteralPath $base)) { return $base }
    for ($i = 2; $i -lt 100; $i++) {
        $try = "$Path.$($script:GT.Stamp)-$i.bak"
        if (-not (Test-Path -LiteralPath $try)) { return $try }
    }
    return "$Path.$([guid]::NewGuid().ToString('N').Substring(0,8)).bak"
}

function Backup-GTFile {
    <#
        Takes a one-time backup of a file for this session.
        Returns the backup path, or $null when nothing was backed up
        (already done this session, or the file does not exist yet).
    #>
    param(
        [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][string]$Path
    )

    if ($script:GT.Backups.ContainsKey($Key)) { return $null }
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        # Record that the file did not exist, so revert can delete it.
        $script:GT.Backups[$Key] = [pscustomobject]@{
            Path    = $Path
            Backup  = $null
            Existed = $false
            Time    = Get-Date
        }
        return $null
    }

    $dest = Get-GTBackupPath -Path $Path
    Copy-Item -LiteralPath $Path -Destination $dest -Force
    $script:GT.Backups[$Key] = [pscustomobject]@{
        Path    = $Path
        Backup  = $dest
        Existed = $true
        Time    = Get-Date
    }
    Write-GTLog "Backup: $dest" ok
    return $dest
}

function Restore-GTFile {
    <# Restores one backed-up file. Returns $true when something changed. #>
    param([Parameter(Mandatory)][string]$Key)

    if (-not $script:GT.Backups.ContainsKey($Key)) { return $false }
    $b = $script:GT.Backups[$Key]

    if (-not $b.Existed) {
        # We created this file; revert means removing it again.
        if (Test-Path -LiteralPath $b.Path) {
            Set-GTReadOnly -Path $b.Path -ReadOnly $false | Out-Null
            Remove-Item -LiteralPath $b.Path -Force
            Write-GTLog "Removed $($b.Path) (did not exist before)" ok
        }
        [void]$script:GT.Backups.Remove($Key)
        return $true
    }

    if (-not (Test-Path -LiteralPath $b.Backup)) {
        Write-GTLog "Backup missing: $($b.Backup)" error
        return $false
    }

    Set-GTReadOnly -Path $b.Path -ReadOnly $false | Out-Null
    Copy-Item -LiteralPath $b.Backup -Destination $b.Path -Force
    Write-GTLog "Reverted $($b.Path)" ok
    [void]$script:GT.Backups.Remove($Key)
    return $true
}

function Restore-GTAll {
    <# Reverts every file touched this session. Returns the count. #>
    $n = 0
    foreach ($k in @($script:GT.Backups.Keys)) {
        if (Restore-GTFile -Key $k) { $n++ }
    }
    return $n
}

function Get-GTBackupCount {
    return $script:GT.Backups.Count
}

function Save-GTFileWithBackup {
    <# Backup-then-write, the only write path the UI should use. #>
    param(
        [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text
    )
    [void](Backup-GTFile -Key $Key -Path $Path)
    Write-GTText -Path $Path -Text $Text
}
