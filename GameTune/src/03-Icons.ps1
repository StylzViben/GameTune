#requires -Version 5.1
<#
    GameTune - real icon extraction from a game's executable.

    ExtractAssociatedIcon only ever returns 32x32, which looks soft at the
    64px the game grid draws. PrivateExtractIconsW asks for a specific
    size and returns the true large icon when the exe carries one.
#>

if (-not ('GameTune.Icons' -as [type])) {
    Add-Type -Namespace GameTune -Name Icons -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode)]
public static extern int PrivateExtractIconsW(
    string lpszFile, int nIconIndex, int cxIcon, int cyIcon,
    IntPtr[] phicon, int[] piconid, int nIcons, int flags);

[DllImport("user32.dll")]
public static extern bool DestroyIcon(IntPtr hIcon);
'@ -ReferencedAssemblies 'System.Drawing'
}

function Get-GTExeIcon {
    <#
        Returns a WPF BitmapSource for an executable's icon, or $null.
        Tries progressively smaller sizes so an exe that only ships a
        48px icon still renders instead of failing outright.
    #>
    param(
        [Parameter(Mandatory)][string]$Path,
        [int[]]$Sizes = @(256, 128, 64, 48, 32)
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $null }

    foreach ($size in $Sizes) {
        $handles = New-Object IntPtr[] 1
        $ids = New-Object int[] 1
        $n = 0
        try {
            $n = [GameTune.Icons]::PrivateExtractIconsW($Path, 0, $size, $size, $handles, $ids, 1, 0)
        } catch {
            Write-GTLog "Icon extraction threw for $Path : $($_.Exception.Message)" warn
            return $null
        }
        if ($n -le 0 -or $handles[0] -eq [IntPtr]::Zero) { continue }

        try {
            $src = [System.Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon(
                $handles[0],
                [System.Windows.Int32Rect]::Empty,
                [System.Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
            $src.Freeze()   # cross-thread safe
            Write-GTLog "Icon $size px from $(Split-Path $Path -Leaf)" ok
            return $src
        } catch {
            Write-GTLog "Icon conversion failed: $($_.Exception.Message)" warn
        } finally {
            [void][GameTune.Icons]::DestroyIcon($handles[0])
        }
    }

    Write-GTLog "No icon in $Path" warn
    return $null
}

function Save-GTExeIcon {
    <# Writes an exe's icon to a PNG. Used by tooling, not by the UI. #>
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Destination,
        [int]$Size = 128
    )
    $src = Get-GTExeIcon -Path $Path -Sizes @($Size)
    if (-not $src) { return $false }
    $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
    $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($src))
    $fs = [System.IO.File]::Open($Destination, 'Create')
    try { $enc.Save($fs) } finally { $fs.Close(); $fs.Dispose() }
    return $true
}
