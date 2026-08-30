#requires -Version 5.1
<#
    GameTune - config updates from GitHub Releases.

    Every call is optional and must fail quietly: the app has to work on a
    machine with no network, a proxy, or a rate-limited GitHub.
#>

function Initialize-GTTls {
    <# PowerShell 5.1 still defaults to SSL3/TLS1.0, which GitHub refuses. #>
    try {
        $want = [Net.SecurityProtocolType]::Tls12
        if ([enum]::GetNames([Net.SecurityProtocolType]) -contains 'Tls13') {
            $want = $want -bor [Net.SecurityProtocolType]::Tls13
        }
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor $want
    } catch {
        Write-GTLog "Could not raise TLS version: $($_.Exception.Message)" warn
    }
}

function Invoke-GTWeb {
    <# Thin wrapper that never throws. Returns $null on any failure. #>
    param(
        [Parameter(Mandatory)][string]$Uri,
        [int]$TimeoutSec = 12
    )
    Initialize-GTTls
    try {
        return Invoke-WebRequest -Uri $Uri -Headers @{
            'User-Agent' = "GameTune/$($script:GT.Version)"
            'Accept'     = 'application/vnd.github+json'
        } -TimeoutSec $TimeoutSec -UseBasicParsing -ErrorAction Stop
    } catch {
        Write-GTLog "Request failed for $Uri : $($_.Exception.Message)" warn
        return $null
    }
}

function Get-GTLatestRelease {
    <#
        Latest release of a GitHub repo.
        Returns $null when offline or when the repo has no releases.
    #>
    param(
        [Parameter(Mandatory)][string]$Repo,      # "owner/name"
        [string]$AssetName
    )

    $r = Invoke-GTWeb -Uri "https://api.github.com/repos/$Repo/releases/latest"
    if (-not $r) { return $null }

    try { $j = $r.Content | ConvertFrom-Json } catch { return $null }
    if (-not $j.tag_name) { return $null }

    $asset = $null
    if ($j.assets) {
        if ($AssetName) {
            $asset = $j.assets | Where-Object { $_.name -eq $AssetName } | Select-Object -First 1
        }
        if (-not $asset) { $asset = $j.assets | Select-Object -First 1 }
    }

    return [pscustomobject]@{
        Tag         = $j.tag_name
        Name        = $j.name
        Body        = $j.body
        Published   = $j.published_at
        AssetName   = if ($asset) { $asset.name } else { $null }
        AssetUrl    = if ($asset) { $asset.browser_download_url } else { $null }
        AssetSize   = if ($asset) { $asset.size } else { 0 }
        HtmlUrl     = $j.html_url
    }
}

function Get-GTReleaseAsset {
    <# Downloads a release asset as text. Follows GitHub's CDN redirect. #>
    param([Parameter(Mandatory)][string]$Url)

    Initialize-GTTls
    try {
        $r = Invoke-WebRequest -Uri $Url -Headers @{ 'User-Agent' = "GameTune/$($script:GT.Version)" } `
            -TimeoutSec 30 -UseBasicParsing -ErrorAction Stop
    } catch {
        Write-GTLog "Asset download failed: $($_.Exception.Message)" warn
        return $null
    }

    # Decode as UTF-8 explicitly; Invoke-WebRequest guesses badly for
    # text/plain and can mangle a config's box-drawing banner.
    if ($r.RawContentStream) {
        $bytes = New-Object byte[] $r.RawContentStream.Length
        [void]$r.RawContentStream.Seek(0, 'Begin')
        [void]$r.RawContentStream.Read($bytes, 0, $bytes.Length)
        if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
            return [System.Text.Encoding]::UTF8.GetString($bytes, 3, $bytes.Length - 3)
        }
        return (New-Object System.Text.UTF8Encoding($false)).GetString($bytes)
    }
    return $r.Content
}

function Compare-GTVersion {
    <#
        Compares two version-ish tags such as "V2.2" and "V2.2.1".
        Returns -1, 0 or 1. Unparseable input compares as equal so the UI
        never nags about an update it cannot reason about.
    #>
    param([string]$A, [string]$B)

    function Parse([string]$s) {
        if (-not $s) { return $null }
        $m = [regex]::Match($s, '(\d+(?:\.\d+)*)')
        if (-not $m.Success) { return $null }
        return @($m.Groups[1].Value -split '\.' | ForEach-Object { [int]$_ })
    }

    $x = Parse $A; $y = Parse $B
    if ($null -eq $x -or $null -eq $y) { return 0 }

    $n = [Math]::Max($x.Count, $y.Count)
    for ($i = 0; $i -lt $n; $i++) {
        $xi = if ($i -lt $x.Count) { $x[$i] } else { 0 }
        $yi = if ($i -lt $y.Count) { $y[$i] } else { 0 }
        if ($xi -lt $yi) { return -1 }
        if ($xi -gt $yi) { return 1 }
    }
    return 0
}
