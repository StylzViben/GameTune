#requires -Version 5.1
<#
    GameTune - core state, logging, and encoding-safe file IO.

    Nothing in this file may assume a specific machine. Every path is
    resolved at runtime by 02-Discovery.ps1.
#>

# No Set-StrictMode here on purpose. This script is designed to be run
# through "irm ... | iex", which executes in the caller's own session, so
# anything set at script scope would leak into the user's shell.

<#
    The middle dot used to separate facts in hint lines.

    It is built at run time rather than typed literally so every source
    file stays pure ASCII. A non-ASCII byte would force a UTF-8 BOM on the
    compiled script, and "irm ... | iex" hands that BOM to the parser as a
    stray character stuck to the first line.
#>
$script:GTSep = ' ' + [char]0x00B7 + ' '

$script:GT = [ordered]@{
    Name      = 'GameTune'
    Version   = '0.1.0'
    Log       = New-Object System.Collections.ArrayList
    Backups   = @{}          # key -> @{ Path; Backup; Stamp }
    Machine   = $null        # filled by Get-GTMachine
    Games     = @{}          # id -> discovery result
    Stamp     = (Get-Date -Format 'yyyy-MM-dd')
}

function Write-GTLog {
    param(
        [Parameter(Mandatory)][string]$Message,
        [ValidateSet('info', 'warn', 'error', 'ok')][string]$Level = 'info'
    )
    $entry = [pscustomobject]@{
        Time    = (Get-Date -Format 'HH:mm:ss')
        Level   = $Level
        Message = $Message
    }
    [void]$script:GT.Log.Add($entry)
    if ($env:GAMETUNE_VERBOSE) { Write-Host ("[{0}] {1,-5} {2}" -f $entry.Time, $Level, $Message) }
}

<#
    Text IO.

    Apex writes its config files as UTF-8 without a BOM using bare LF
    endings. Windows PowerShell 5.1's Get-Content/Set-Content default to
    the ANSI codepage on read and add a BOM on write, which corrupts any
    non-ASCII character and can confuse the game's parser. Every read and
    write in this app goes through these two functions instead.
#>

function Read-GTText {
    param([Parameter(Mandatory)][string]$Path)

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $null }
    try {
        $bytes = [System.IO.File]::ReadAllBytes($Path)
    } catch {
        Write-GTLog "Cannot read $Path : $($_.Exception.Message)" warn
        return $null
    }
    if ($bytes.Length -eq 0) { return '' }

    # Honour a BOM if one is present, otherwise decode as UTF-8. UTF-8
    # decoding is a superset of ASCII so plain-ASCII files are unaffected.
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        return [System.Text.Encoding]::UTF8.GetString($bytes, 3, $bytes.Length - 3)
    }
    if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) {
        return [System.Text.Encoding]::Unicode.GetString($bytes, 2, $bytes.Length - 2)
    }
    if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFE -and $bytes[1] -eq 0xFF) {
        return [System.Text.Encoding]::BigEndianUnicode.GetString($bytes, 2, $bytes.Length - 2)
    }
    return (New-Object System.Text.UTF8Encoding($false)).GetString($bytes)
}

function Get-GTNewline {
    <# Returns the dominant line ending in a string, defaulting to LF. #>
    param([string]$Text)
    if ([string]::IsNullOrEmpty($Text)) { return "`n" }
    $crlf = ([regex]::Matches($Text, "`r`n")).Count
    $lf = ([regex]::Matches($Text, "`n")).Count - $crlf
    if ($crlf -gt $lf) { return "`r`n" }
    return "`n"
}

function Write-GTText {
    <#
        Writes UTF-8 with no BOM, through a temp file in the same folder so
        a crash mid-write cannot leave a half-written config behind.
    #>
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text
    )

    $dir = Split-Path -Parent $Path
    if ($dir -and -not (Test-Path -LiteralPath $dir)) {
        [void](New-Item -ItemType Directory -Path $dir -Force)
    }

    if (Test-Path -LiteralPath $Path) {
        $attr = (Get-Item -LiteralPath $Path -Force).Attributes
        if ($attr -band [System.IO.FileAttributes]::ReadOnly) {
            throw "$Path is read-only. Unlock it before writing."
        }
    }

    $enc = New-Object System.Text.UTF8Encoding($false)
    $tmp = "$Path.gttmp"
    try {
        [System.IO.File]::WriteAllText($tmp, $Text, $enc)
        # Move-Item -Force is not atomic on all filesystems but is the
        # closest thing available without P/Invoking ReplaceFile.
        Move-Item -LiteralPath $tmp -Destination $Path -Force
    } catch {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        throw
    }
    Write-GTLog "Wrote $Path ($($Text.Length) chars)" ok
}

function Test-GTFileLocked {
    <# True when another process holds the file open for writing. #>
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $false }
    try {
        $fs = [System.IO.File]::Open($Path, 'Open', 'ReadWrite', 'None')
        $fs.Close()
        $fs.Dispose()
        return $false
    } catch {
        return $true
    }
}

function Set-GTReadOnly {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][bool]$ReadOnly
    )
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $false }
    $item = Get-Item -LiteralPath $Path -Force
    if ($ReadOnly) {
        $item.Attributes = $item.Attributes -bor [System.IO.FileAttributes]::ReadOnly
    } else {
        $item.Attributes = $item.Attributes -band (-bnot [System.IO.FileAttributes]::ReadOnly)
    }
    return $true
}

<#
    A tiny key/value store that survives between sessions, for the handful
    of things the app must remember about a person rather than a game, such
    as a one-time notice they have already dismissed.

    Every operation is best effort: a machine where AppData is not writable
    still runs, it just forgets.
#>

function Get-GTStatePath {
    $dir = Join-Path $env:APPDATA 'GameTune'
    return (Join-Path $dir 'state.json')
}

function Get-GTState {
    param([Parameter(Mandatory)][string]$Key, $Default = $null)

    $path = Get-GTStatePath
    if (-not (Test-Path -LiteralPath $path)) { return $Default }
    try {
        $json = Read-GTText $path
        if (-not $json) { return $Default }
        $obj = $json | ConvertFrom-Json
        if ($obj.PSObject.Properties[$Key]) { return $obj.$Key }
    } catch {
        Write-GTLog "Could not read saved state: $($_.Exception.Message)" warn
    }
    return $Default
}

function Set-GTState {
    param([Parameter(Mandatory)][string]$Key, $Value)

    $path = Get-GTStatePath
    $data = @{}
    if (Test-Path -LiteralPath $path) {
        try {
            $json = Read-GTText $path
            if ($json) {
                ($json | ConvertFrom-Json).PSObject.Properties |
                    ForEach-Object { $data[$_.Name] = $_.Value }
            }
        } catch { }
    }
    $data[$Key] = $Value
    try {
        Write-GTText -Path $path -Text ($data | ConvertTo-Json -Compress)
        return $true
    } catch {
        Write-GTLog "Could not save state: $($_.Exception.Message)" warn
        return $false
    }
}

function Test-GTReadOnly {
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $false }
    return [bool]((Get-Item -LiteralPath $Path -Force).Attributes -band [System.IO.FileAttributes]::ReadOnly)
}
