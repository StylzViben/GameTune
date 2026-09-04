#requires -Version 5.1
<#
    GameTune - runtime discovery.

    This module must never assume a path. Steam can live on any drive,
    libraries can be spread across drives, the Saved Games folder can be
    redirected, a machine can have several Steam accounts, and a game can
    be installed more than once or come from a non-Steam launcher.
    Everything here is resolved at run time and every result is optional.
#>

if (-not ('GameTune.Native' -as [type])) {
    Add-Type -Namespace GameTune -Name Native -MemberDefinition @'
[DllImport("shell32.dll", CharSet = CharSet.Unicode)]
public static extern int SHGetKnownFolderPath(
    [MarshalAs(UnmanagedType.LPStruct)] Guid rfid, uint dwFlags, IntPtr hToken, out IntPtr ppszPath);

[DllImport("ole32.dll")]
public static extern void CoTaskMemFree(IntPtr pv);

public static string KnownFolder(string guid) {
    IntPtr p = IntPtr.Zero;
    try {
        if (SHGetKnownFolderPath(new Guid(guid), 0, IntPtr.Zero, out p) == 0)
            return System.Runtime.InteropServices.Marshal.PtrToStringUni(p);
        return null;
    } finally {
        if (p != IntPtr.Zero) CoTaskMemFree(p);
    }
}
'@
}

function Get-GTKnownFolder {
    <# Resolves a Windows known folder by GUID, with a profile-relative fallback. #>
    param(
        [Parameter(Mandatory)][string]$Guid,
        [string]$Fallback
    )
    try {
        $p = [GameTune.Native]::KnownFolder($Guid)
        if ($p -and (Test-Path -LiteralPath $p)) { return $p }
    } catch {
        Write-GTLog "KnownFolder $Guid failed: $($_.Exception.Message)" warn
    }
    if ($Fallback) {
        $fb = Join-Path $env:USERPROFILE $Fallback
        if (Test-Path -LiteralPath $fb) { return $fb }
    }
    return $null
}

function Get-GTSavedGames {
    # FOLDERID_SavedGames
    Get-GTKnownFolder -Guid '4C5C32FF-BB9D-43b0-B5B4-2D72E54EAAA4' -Fallback 'Saved Games'
}

function ConvertTo-GTPath {
    <# Steam stores paths with forward slashes and inconsistent case. #>
    param([string]$Path)
    if (-not $Path) { return $null }
    $p = $Path -replace '/', '\'
    $p = $p -replace '\\\\', '\'
    $p = $p.TrimEnd('\')
    # The registry stores Steam's path lowercased. Ask the filesystem for
    # the real casing so paths shown in the UI match Explorer.
    try {
        if (Test-Path -LiteralPath $p) {
            $di = New-Object System.IO.DirectoryInfo($p)
            if ($di.Parent) {
                $real = $di.Parent.GetDirectories($di.Name) | Select-Object -First 1
                if ($real) { return $real.FullName.TrimEnd('\') }
            } else {
                return $di.FullName.TrimEnd('\')
            }
        }
    } catch { }
    return $p
}

function Get-GTRealPath {
    <#
        Rebuilds a path using the casing the filesystem actually stores.
        The Steam registry value is all lowercase, and showing that back to
        someone next to their real folder names looks broken.
    #>
    param([string]$Path)
    if (-not $Path -or -not (Test-Path -LiteralPath $Path)) { return $Path }
    try {
        $full = [IO.Path]::GetFullPath($Path)
        $root = [IO.Path]::GetPathRoot($full)
        $rest = $full.Substring($root.Length).Trim('\')
        if (-not $rest) { return $root.ToUpperInvariant() }

        # .NET keeps whatever casing it was handed, so each level has to be
        # looked up in its parent to recover the name as stored on disk.
        $out = $root.ToUpperInvariant().TrimEnd('\')
        foreach ($part in ($rest -split '\\')) {
            $dir = New-Object System.IO.DirectoryInfo($out + '\')
            $match = $null
            try { $match = @($dir.GetFileSystemInfos($part))[0] } catch { }
            if ($match) { $out = $out + '\' + $match.Name }
            else { $out = $out + '\' + $part }
        }
        return $out
    } catch {
        return $Path
    }
}

function Get-GTSteamRoot {
    <# Steam install root, or $null when Steam is not installed. #>
    $candidates = New-Object System.Collections.ArrayList

    foreach ($k in @(
            @{ Path = 'HKCU:\Software\Valve\Steam'; Name = 'SteamPath' },
            @{ Path = 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam'; Name = 'InstallPath' },
            @{ Path = 'HKLM:\SOFTWARE\Valve\Steam'; Name = 'InstallPath' }
        )) {
        try {
            $v = (Get-ItemProperty -Path $k.Path -Name $k.Name -ErrorAction Stop).($k.Name)
            if ($v) { [void]$candidates.Add((ConvertTo-GTPath $v)) }
        } catch { }
    }

    # Fallback for a machine where the registry was never written.
    foreach ($d in (Get-GTDrives)) {
        [void]$candidates.Add((Join-Path $d 'Program Files (x86)\Steam'))
        [void]$candidates.Add((Join-Path $d 'Steam'))
    }

    foreach ($c in $candidates) {
        if ($c -and (Test-Path -LiteralPath (Join-Path $c 'steamapps'))) {
            Write-GTLog "Steam root: $c" ok
            return $c
        }
    }
    Write-GTLog 'Steam not found' warn
    return $null
}

function Get-GTDrives {
    <# Fixed, ready drive roots. #>
    [System.IO.DriveInfo]::GetDrives() |
        Where-Object { $_.IsReady -and $_.DriveType -eq 'Fixed' } |
        ForEach-Object { $_.RootDirectory.FullName }
}

function Get-GTSteamLibraries {
    <#
        Every steamapps folder Steam might be using.

        libraryfolders.vdf is treated as a hint, not as truth: drives get
        reassigned and the file is not rewritten, so each entry is verified
        against the filesystem before it is trusted. A bounded scan of the
        usual locations covers libraries the VDF has lost track of.
    #>
    param([string]$SteamRoot)

    $libs = New-Object System.Collections.ArrayList
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)

    function Add-Lib([string]$root) {
        $sa = Join-Path $root 'steamapps'
        if ((Test-Path -LiteralPath $sa -PathType Container) -and $seen.Add($sa)) {
            [void]$libs.Add($sa)
        }
    }

    if ($SteamRoot) { Add-Lib $SteamRoot }

    if ($SteamRoot) {
        foreach ($vdf in @(
                (Join-Path $SteamRoot 'steamapps\libraryfolders.vdf'),
                (Join-Path $SteamRoot 'config\libraryfolders.vdf')
            )) {
            $text = Read-GTText $vdf
            if (-not $text) { continue }
            foreach ($m in [regex]::Matches($text, '(?im)^\s*"(?:path|\d+)"\s+"([^"]+)"')) {
                $p = ConvertTo-GTPath $m.Groups[1].Value
                if ($p -and $p -match '^[A-Za-z]:') { Add-Lib $p }
            }
        }
    }

    # Common library locations that a stale VDF would miss.
    foreach ($d in (Get-GTDrives)) {
        foreach ($rel in @('SteamLibrary', 'Steam', 'Games\SteamLibrary', 'Games\Steam', 'SteamGames')) {
            Add-Lib (Join-Path $d $rel)
        }
        # One shallow sweep for a launcher folder holding steamapps.
        try {
            Get-ChildItem -LiteralPath $d -Directory -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -notmatch '^(Windows|\$Recycle\.Bin|System Volume Information|ProgramData|Users)$' } |
                Select-Object -First 24 |
                ForEach-Object {
                    Add-Lib $_.FullName
                    Get-ChildItem -LiteralPath $_.FullName -Directory -ErrorAction SilentlyContinue |
                        Select-Object -First 24 |
                        ForEach-Object { Add-Lib $_.FullName }
                }
        } catch { }
    }

    Write-GTLog "Steam libraries found: $($libs.Count)"
    return $libs
}

function Get-GTSteamApp {
    <#
        All installed copies of one Steam AppID, newest first.
        A machine can legitimately have the same game in two libraries.
    #>
    param(
        [Parameter(Mandatory)][string]$AppId,
        [Parameter(Mandatory)][string]$ExeRelative,
        [System.Collections.IEnumerable]$Libraries
    )

    $found = New-Object System.Collections.ArrayList
    foreach ($lib in $Libraries) {
        $manifest = Join-Path $lib "appmanifest_$AppId.acf"
        if (-not (Test-Path -LiteralPath $manifest -PathType Leaf)) { continue }

        $text = Read-GTText $manifest
        if (-not $text) { continue }
        $m = [regex]::Match($text, '(?im)^\s*"installdir"\s+"([^"]+)"')
        if (-not $m.Success) { continue }

        $root = Join-Path (Join-Path $lib 'common') $m.Groups[1].Value
        $exe = Join-Path $root $ExeRelative
        if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { continue }

        [void]$found.Add([pscustomobject]@{
                Root     = $root
                Exe      = $exe
                Library  = $lib
                Manifest = $manifest
                Launcher = 'Steam'
                Modified = (Get-Item -LiteralPath $exe).LastWriteTime
            })
    }
    return ($found | Sort-Object Modified -Descending)
}

function Get-GTUninstallEntry {
    <#
        Finds a game installed outside Steam by looking through the
        Uninstall keys. Covers EA App, Origin, and standalone installers
        without hardcoding any vendor path.
    #>
    param(
        [Parameter(Mandatory)][string]$DisplayNamePattern,
        [Parameter(Mandatory)][string]$ExeRelative
    )

    $roots = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'
    )
    $found = New-Object System.Collections.ArrayList

    foreach ($r in $roots) {
        if (-not (Test-Path $r)) { continue }
        foreach ($k in (Get-ChildItem $r -ErrorAction SilentlyContinue)) {
            try {
                $p = Get-ItemProperty -Path $k.PSPath -ErrorAction Stop
            } catch { continue }
            if (-not $p.PSObject.Properties['DisplayName']) { continue }
            if ($p.DisplayName -notmatch $DisplayNamePattern) { continue }

            $loc = $null
            foreach ($prop in @('InstallLocation', 'InstallDir', 'Path')) {
                if ($p.PSObject.Properties[$prop] -and $p.$prop) { $loc = ConvertTo-GTPath $p.$prop; break }
            }
            if (-not $loc) { continue }

            $exe = Join-Path $loc $ExeRelative
            if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { continue }

            [void]$found.Add([pscustomobject]@{
                    Root     = $loc
                    Exe      = $exe
                    Library  = $null
                    Manifest = $null
                    Launcher = 'EA'
                    Modified = (Get-Item -LiteralPath $exe).LastWriteTime
                })
        }
    }
    return ($found | Sort-Object Modified -Descending)
}

function Get-GTEpicApps {
    <# Epic manifests, for Fortnite and anything else Epic-installed. #>
    $dir = Join-Path $env:ProgramData 'Epic\EpicGamesLauncher\Data\Manifests'
    if (-not (Test-Path -LiteralPath $dir)) { return @() }

    $out = New-Object System.Collections.ArrayList
    foreach ($f in (Get-ChildItem -LiteralPath $dir -Filter '*.item' -ErrorAction SilentlyContinue)) {
        $text = Read-GTText $f.FullName
        if (-not $text) { continue }
        try { $j = $text | ConvertFrom-Json } catch { continue }
        if (-not $j.InstallLocation) { continue }
        # AppId is how the launcher names a game's own settings block, built
        # as namespace:catalogItemId:appName. Taken from the manifest rather
        # than hardcoded so it is correct on any account and any machine.
        $appId = $null
        if ($j.CatalogNamespace -and $j.CatalogItemId -and $j.AppName) {
            $appId = '{0}:{1}:{2}' -f $j.CatalogNamespace, $j.CatalogItemId, $j.AppName
        }
        [void]$out.Add([pscustomobject]@{
                DisplayName = $j.DisplayName
                Root        = ConvertTo-GTPath $j.InstallLocation
                Launcher    = 'Epic'
                AppName     = $j.AppName
                AppId       = $appId
            })
    }
    return $out
}

function Get-GTSteamUsers {
    <#
        Steam accounts on this machine, most recently used first.
        Needed to find the right localconfig.vdf for launch options.
    #>
    param([string]$SteamRoot)

    if (-not $SteamRoot) { return @() }
    $ud = Join-Path $SteamRoot 'userdata'
    if (-not (Test-Path -LiteralPath $ud)) { return @() }

    $out = New-Object System.Collections.ArrayList
    foreach ($d in (Get-ChildItem -LiteralPath $ud -Directory -ErrorAction SilentlyContinue)) {
        if ($d.Name -notmatch '^\d+$' -or $d.Name -eq '0') { continue }
        $lc = Join-Path $d.FullName 'config\localconfig.vdf'
        if (-not (Test-Path -LiteralPath $lc -PathType Leaf)) { continue }

        $name = $null
        $text = Read-GTText $lc
        if ($text) {
            $m = [regex]::Match($text, '(?im)^\s*"PersonaName"\s+"([^"]*)"')
            if ($m.Success) { $name = $m.Groups[1].Value }
        }

        [void]$out.Add([pscustomobject]@{
                Id          = $d.Name
                PersonaName = $name
                LocalConfig = $lc
                Modified    = (Get-Item -LiteralPath $lc).LastWriteTime
            })
    }
    return ($out | Sort-Object Modified -Descending)
}

function Test-GTSteamRunning {
    return Test-GTProcess -Name @('steam', 'steamwebhelper')
}

function Test-GTEpicRunning {
    return Test-GTProcess -Name @('EpicGamesLauncher', 'EpicWebHelper')
}

function Get-GTEpicConfigPath {
    <#
        The launcher's own settings file, which is where per-game launch
        arguments live. Epic has shipped it under more than one folder name,
        so probe rather than assume; this machine uses WindowsEditor.
    #>
    $base = Join-Path $env:LOCALAPPDATA 'EpicGamesLauncher\Saved\Config'
    foreach ($leaf in @('Windows', 'WindowsEditor')) {
        $p = Join-Path (Join-Path $base $leaf) 'GameUserSettings.ini'
        if (Test-Path -LiteralPath $p) { return $p }
    }
    return $null
}

function ConvertTo-GTVdfString {
    <# VDF escapes backslash and quote; nothing else. #>
    param([AllowEmptyString()][string]$Value)
    return ($Value -replace '\\', '\\' -replace '"', '\"')
}

function Get-GTVdfBlockEnd {
    <#
        Index of the brace closing the block that opens at $OpenIndex.
        Counts depth and skips braces that sit inside quoted strings, which
        a regex cannot do and localconfig.vdf needs because app blocks
        contain nested blocks such as "cloud".
    #>
    param([string]$Text, [int]$OpenIndex)

    $depth = 0
    $inStr = $false
    for ($i = $OpenIndex; $i -lt $Text.Length; $i++) {
        $c = $Text[$i]
        if ($inStr) {
            if ($c -eq '\') { $i++; continue }
            if ($c -eq '"') { $inStr = $false }
            continue
        }
        if ($c -eq '"') { $inStr = $true; continue }
        if ($c -eq '{') { $depth++; continue }
        if ($c -eq '}') {
            $depth--
            if ($depth -eq 0) { return $i }
        }
    }
    return -1
}

function Set-GTSteamLaunchOptions {
    <#
        Sets LaunchOptions for one AppID inside a localconfig.vdf, editing
        only that app's block and leaving the other few thousand lines
        untouched. Returns the new text, or $null when the app has no block
        yet (Steam writes one the first time the game is launched).
    #>
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [Parameter(Mandatory)][string]$AppId,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Value
    )

    $open = [regex]::Match($Text, '(?m)^(?<ind>[ \t]*)"' + [regex]::Escape($AppId) + '"[ \t]*\r?\n[ \t]*\{')
    if (-not $open.Success) { return $null }

    $bracePos = $Text.IndexOf('{', $open.Index)
    $end = Get-GTVdfBlockEnd -Text $Text -OpenIndex $bracePos
    if ($end -lt 0) { return $null }

    $indent = $open.Groups['ind'].Value
    $inner = $Text.Substring($bracePos, $end - $bracePos + 1)
    $escaped = ConvertTo-GTVdfString $Value

    $lo = [regex]::Match($inner, '(?m)^(?<pre>[ \t]*"LaunchOptions"[ \t]+")(?<val>(?:[^"\\]|\\.)*)(?<post>")')
    if ($lo.Success) {
        $newInner = $inner.Remove($lo.Groups['val'].Index, $lo.Groups['val'].Length).Insert($lo.Groups['val'].Index, $escaped)
    } else {
        # Insert as the first entry of the block.
        $nl = Get-GTNewline $Text
        $line = $nl + $indent + "`t" + '"LaunchOptions"' + "`t`t" + '"' + $escaped + '"'
        $newInner = $inner.Insert(1, $line)
    }

    return $Text.Substring(0, $bracePos) + $newInner + $Text.Substring($end + 1)
}

function Get-GTSteamLaunchOptions {
    <#
        Reads LaunchOptions for one AppID out of a localconfig.vdf. Returns
        an empty string when the app has a block but no launch options, and
        $null when it has no block at all, so "never launched" and "launched
        with nothing set" stay distinguishable.
    #>
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [Parameter(Mandatory)][string]$AppId
    )

    $open = [regex]::Match($Text, '(?m)^(?<ind>[ \t]*)"' + [regex]::Escape($AppId) + '"[ \t]*\r?\n[ \t]*\{')
    if (-not $open.Success) { return $null }

    $bracePos = $Text.IndexOf('{', $open.Index)
    $end = Get-GTVdfBlockEnd -Text $Text -OpenIndex $bracePos
    if ($end -lt 0) { return $null }

    $inner = $Text.Substring($bracePos, $end - $bracePos + 1)
    $lo = [regex]::Match($inner, '(?m)^[ \t]*"LaunchOptions"[ \t]+"(?<val>(?:[^"\\]|\\.)*)"')
    if (-not $lo.Success) { return '' }
    return ($lo.Groups['val'].Value -replace '\\(.)', '$1')
}

function Get-GTSteamUserForApp {
    <#
        Picks the Steam account to write launch options for: the most
        recently used one that actually has a block for this AppID.
    #>
    param(
        [Parameter(Mandatory)][array]$Users,
        [Parameter(Mandatory)][string]$AppId
    )
    foreach ($u in $Users) {
        $t = Read-GTText $u.LocalConfig
        if (-not $t) { continue }
        if ([regex]::IsMatch($t, '(?m)^[ \t]*"' + [regex]::Escape($AppId) + '"[ \t]*\r?\n')) { return $u }
    }
    return $null
}

if (-not ('GameTune.Cpu' -as [type])) {
    Add-Type -Namespace GameTune -Name Cpu -MemberDefinition @'
[DllImport("kernel32.dll", SetLastError = true)]
public static extern bool GetLogicalProcessorInformationEx(
    int RelationshipType, IntPtr Buffer, ref uint ReturnedLength);
'@
}

function Get-GTCoreTypes {
    <#
        How many performance and efficiency cores this CPU has.

        There is no WMI property for this: Win32_Processor reports one row
        per socket and knows nothing about core types.
        GetLogicalProcessorInformationEx does, and gives each core an
        EfficiencyClass, where a higher number is a faster core. More than
        one distinct class means a hybrid CPU.

        The buffer is walked by hand rather than marshalled into a struct.
        SYSTEM_LOGICAL_PROCESSOR_INFORMATION_EX is variable length with a
        union in it, and every entry carries its own Size, so stepping by
        that is both simpler and safer than declaring the layout twice.

            +0  Relationship   (0 = RelationProcessorCore)
            +4  Size
            +9  EfficiencyClass

        Returns zeroes rather than throwing: this decides whether one card
        appears, and is not worth failing a launch over.
    #>
    $out = [pscustomobject]@{ Performance = 0; Efficiency = 0; Hybrid = $false }

    try {
        $len = [uint32]0
        # First call fails with ERROR_INSUFFICIENT_BUFFER and fills in the size.
        [void][GameTune.Cpu]::GetLogicalProcessorInformationEx(0, [IntPtr]::Zero, [ref]$len)
        if ($len -le 0) { return $out }

        $buf = [System.Runtime.InteropServices.Marshal]::AllocHGlobal([int]$len)
        try {
            if (-not [GameTune.Cpu]::GetLogicalProcessorInformationEx(0, $buf, [ref]$len)) { return $out }

            $classes = @{}
            $off = 0
            while ($off -lt [int]$len) {
                $rel = [System.Runtime.InteropServices.Marshal]::ReadInt32($buf, $off)
                $size = [System.Runtime.InteropServices.Marshal]::ReadInt32($buf, $off + 4)
                if ($size -le 0) { break }
                if ($rel -eq 0) {
                    $ec = [int][System.Runtime.InteropServices.Marshal]::ReadByte($buf, $off + 9)
                    if (-not $classes.ContainsKey($ec)) { $classes[$ec] = 0 }
                    $classes[$ec]++
                }
                $off += $size
            }
            if ($classes.Count -eq 0) { return $out }

            <#
                The top class is the performance one; everything below it is
                an efficiency core, which also covers a CPU with three tiers.

                The cast is load bearing. Hashtable lookup is type sensitive
                and Measure-Object hands back a Double, so $classes[$top]
                silently misses every key and the count comes out empty.
            #>
            $top = [int](($classes.Keys | Measure-Object -Maximum).Maximum)
            $out.Performance = [int]$classes[$top]
            foreach ($k in $classes.Keys) { if ([int]$k -ne $top) { $out.Efficiency += [int]$classes[$k] } }
            $out.Hybrid = ($classes.Count -gt 1)
        } finally {
            [System.Runtime.InteropServices.Marshal]::FreeHGlobal($buf)
        }
    } catch {
        Write-GTLog "Core type query failed: $($_.Exception.Message)" warn
    }
    return $out
}

function Get-GTMachine {
    <#
        Read-only hardware facts. No driver calls, no elevation.
        Used to pick Reflex vs Anti-Lag and to size the VRAM budget.
    #>

    $vendor = 'Unknown'
    $gpuName = 'Unknown display adapter'
    $vramGB = 0
    $refresh = 0

    try {
        $gpus = @(Get-CimInstance Win32_VideoController -ErrorAction Stop |
                Where-Object { $_.PNPDeviceID -and $_.PNPDeviceID -notmatch '^ROOT\\' })

        # Prefer the adapter actually driving a display.
        $gpu = $gpus | Where-Object { $_.CurrentHorizontalResolution -gt 0 } | Select-Object -First 1
        if (-not $gpu) { $gpu = $gpus | Select-Object -First 1 }

        if ($gpu) {
            $gpuName = $gpu.Name
            if ($gpu.CurrentRefreshRate) { $refresh = [int]$gpu.CurrentRefreshRate }
            $compat = "$($gpu.AdapterCompatibility) $($gpu.Name)"
            if ($compat -match 'NVIDIA') { $vendor = 'NVIDIA' }
            elseif ($compat -match 'AMD|ATI|Advanced Micro') { $vendor = 'AMD' }
            elseif ($compat -match 'Intel') { $vendor = 'Intel' }
        }
    } catch {
        Write-GTLog "GPU query failed: $($_.Exception.Message)" warn
    }

    # Win32_VideoController.AdapterRAM is a signed 32-bit field, so it
    # reports 4 GB for every card larger than that. The display class key
    # holds the real size as a 64-bit value.
    try {
        $classKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'
        $best = 0
        foreach ($sub in (Get-ChildItem $classKey -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match '^\d{4}$' })) {
            try {
                $qw = (Get-ItemProperty -Path $sub.PSPath -Name 'HardwareInformation.qwMemorySize' -ErrorAction Stop).'HardwareInformation.qwMemorySize'
                if ($qw -and [double]$qw -gt $best) { $best = [double]$qw }
            } catch { }
        }
        if ($best -gt 0) { $vramGB = [math]::Round($best / 1GB, 1) }
    } catch { }

    if ($vramGB -le 0) {
        try {
            $ram = (Get-CimInstance Win32_VideoController -ErrorAction Stop | Select-Object -First 1).AdapterRAM
            if ($ram -gt 0) { $vramGB = [math]::Round([double]$ram / 1GB, 1) }
        } catch { }
    }

    $cores = 0
    try {
        $cores = ([int](Get-CimInstance Win32_Processor -ErrorAction Stop |
                    Measure-Object -Property NumberOfCores -Sum).Sum)
    } catch { }
    if ($cores -le 0) { $cores = [Environment]::ProcessorCount }

    $hybrid = Get-GTCoreTypes

    $m = [pscustomobject]@{
        GpuVendor  = $vendor
        GpuName    = $gpuName
        VramGB     = $vramGB
        Cores      = $cores
        PCores     = $hybrid.Performance
        ECores     = $hybrid.Efficiency
        Hybrid     = $hybrid.Hybrid
        RefreshHz  = $refresh
        SavedGames = Get-GTSavedGames
    }
    $cpuNote = if ($hybrid.Hybrid) { "$cores cores ($($hybrid.Performance)P + $($hybrid.Efficiency)E)" } else { "$cores cores" }
    Write-GTLog "Machine: $vendor / $gpuName / $vramGB GB VRAM / $cpuNote" ok
    return $m
}

function Test-GTProcess {
    <# True when a process with this base name is running. #>
    param([Parameter(Mandatory)][string[]]$Name)
    foreach ($n in $Name) {
        if (Get-Process -Name $n -ErrorAction SilentlyContinue) { return $true }
    }
    return $false
}
