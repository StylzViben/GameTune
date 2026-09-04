#requires -Version 5.1
<#
    GameTune - Fortnite.

    Fortnite has no console and no autoexec, so Apex's "the cfg is the final
    authority" model does not apply here. One file carries everything:

        %LOCALAPPDATA%\FortniteGame\Saved\Config\WindowsClient\GameUserSettings.ini

    Engine.ini is deliberately untouched. On a real machine it holds 956
    "Paths=" lines and nothing else; modern Fortnite ignores the scalability
    overrides that the old guides still tell people to put there.

    Both INIs open with ";METADATA=(Diff=true, UseCommands=true)". Diff=true
    means Unreal only stores values that differ from its defaults, so a key
    being absent means "at default", not "unsupported". That is why writing a
    key the file does not have is a legitimate operation here, and why an
    absent key is never treated as proof that Fortnite ignores the name.
#>

$script:GTFnMain = '/Script/FortniteGame.FortGameUserSettings'
$script:GTFnSg = 'ScalabilityGroups'
$script:GTFnRhi = 'D3DRHIPreference'

$script:GTFnProcesses = @('FortniteClient-Win64-Shipping', 'FortniteLauncher', 'FortniteBootstrapper')
$script:GTFnExe = 'FortniteGame\Binaries\Win64\FortniteClient-Win64-Shipping.exe'

# ------------------------------------------------------------- option sets --
$script:GTFnQualOpts = @(
    @{ V = '0'; L = 'Low' }, @{ V = '1'; L = 'Medium' }
    @{ V = '2'; L = 'High' }, @{ V = '3'; L = 'Epic' }
)
$script:GTFnBoolOpts = @(@{ V = 'False'; L = 'Off' }, @{ V = 'True'; L = 'On' })
$script:GTFnAudioOpts = @(@{ V = '0'; L = 'Low' }, @{ V = '1'; L = 'Medium' }, @{ V = '2'; L = 'High' })
$script:GTFnNumOpts = @(0..5 | ForEach-Object { @{ V = "$_"; L = "$_" } })

<#
    The preset.

    Resolution, display mode and FrameRateLimit are absent on purpose: the
    first two are the player's own, and a frame cap has no correct default,
    the same rule Apex's fps_max follows.

    TemporalSuperResolutionQuality is left alone because it is inert while
    the anti-aliasing method is Disabled and its value is a string whose
    other members are unconfirmed. ArmASRQuality and QualcommGSRQuality are
    left alone because they are ARM and Qualcomm mobile upscalers.
#>
$script:GTFnPreset = @(
    # scalability
    @{ K = 'sg.ResolutionQuality'; S = $script:GTFnSg; V = '100' }
    @{ K = 'sg.ViewDistanceQuality'; S = $script:GTFnSg; V = '2' }
    @{ K = 'sg.AntiAliasingQuality'; S = $script:GTFnSg; V = '0' }
    @{ K = 'sg.ShadowQuality'; S = $script:GTFnSg; V = '0' }
    @{ K = 'sg.GlobalIlluminationQuality'; S = $script:GTFnSg; V = '0' }
    @{ K = 'sg.ReflectionQuality'; S = $script:GTFnSg; V = '0' }
    @{ K = 'sg.PostProcessQuality'; S = $script:GTFnSg; V = '0' }
    @{ K = 'sg.TextureQuality'; S = $script:GTFnSg; V = '0' }
    @{ K = 'sg.EffectsQuality'; S = $script:GTFnSg; V = '0' }
    @{ K = 'sg.FoliageQuality'; S = $script:GTFnSg; V = '0' }
    @{ K = 'sg.ShadingQuality'; S = $script:GTFnSg; V = '0' }
    @{ K = 'sg.LandscapeQuality'; S = $script:GTFnSg; V = '0' }

    # nanite off, everything downstream of it at the floor
    @{ K = 'bUseNanite'; S = $script:GTFnMain; V = 'False' }
    @{ K = 'DesiredGlobalIlluminationQuality'; S = $script:GTFnMain; V = '0' }
    @{ K = 'DesiredReflectionQuality'; S = $script:GTFnMain; V = '0' }
    @{ K = 'PreNaniteGlobalIlluminationQuality'; S = $script:GTFnMain; V = '0' }
    @{ K = 'PreNaniteReflectionQuality'; S = $script:GTFnMain; V = '0' }

    # every power saver off
    @{ K = 'bAllowLowPowerMode'; S = $script:GTFnMain; V = 'False' }
    @{ K = 'bIsEnergySavingEnabledIdle'; S = $script:GTFnMain; V = 'False' }
    @{ K = 'bIsEnergySavingEnabledFocusLoss'; S = $script:GTFnMain; V = 'False' }
    @{ K = 'EnergySavingLevelFocusLoss'; S = $script:GTFnMain; V = '0' }
    @{ K = 'bStopRenderingInBackground'; S = $script:GTFnMain; V = 'False' }

    # audio at low; both keys, or the game puts the old value back
    @{ K = 'AudioQualityLevel'; S = $script:GTFnMain; V = '0' }
    @{ K = 'LastConfirmedAudioQualityLevel'; S = $script:GTFnMain; V = '0' }

    # upscalers and anti-aliasing off
    @{ K = 'bEnableDLSSFrameGeneration'; S = $script:GTFnMain; V = 'False' }
    @{ K = 'DLSSQuality'; S = $script:GTFnMain; V = '0' }
    @{ K = 'XeSSQuality'; S = $script:GTFnMain; V = '0' }
    @{ K = 'FortAntiAliasingMethod'; S = $script:GTFnMain; V = 'Disabled' }

    # input
    @{ K = 'bDisableMouseAcceleration'; S = $script:GTFnMain; V = 'True' }

    # the rest
    @{ K = 'bShowGrass'; S = $script:GTFnMain; V = 'False' }
    @{ K = 'bUseVSync'; S = $script:GTFnMain; V = 'False' }
    @{ K = 'bMotionBlur'; S = $script:GTFnMain; V = 'False' }
)

<#
    Per key display data.

    Also: companion keys that must carry the same value. Fortnite compares
    these against their partner and reverts the pair when they disagree, so
    writing one alone silently does nothing.
#>
$script:GTFnMeta = @{
    # --- primaries
    'ResolutionSizeX'        = @{ L = 'Resolution'; S = $script:GTFnMain }
    'ResolutionSizeY'        = @{ L = 'Resolution height'; S = $script:GTFnMain }
    'FullscreenMode'         = @{ L = 'Display mode'; S = $script:GTFnMain
        Opts                     = @(@{ V = '0'; L = 'Fullscreen' }, @{ V = '1'; L = 'Borderless' }, @{ V = '2'; L = 'Windowed' })
        Also                     = @('PreferredFullscreenMode', 'LastConfirmedFullscreenMode')
    }
    'FrameRateLimit'         = @{ L = 'Frame rate cap'; S = $script:GTFnMain }
    'LatencyTweak2'          = @{ L = 'NVIDIA Reflex'; S = $script:GTFnMain
        Opts                     = @(@{ V = '0'; L = 'Off' }, @{ V = '1'; L = 'On' }, @{ V = '2'; L = 'On + Boost' })
    }
    'PreferredFeatureLevel'  = @{ L = 'Rendering mode'; S = $script:GTFnRhi
        Opts                     = @(@{ V = 'es31'; L = 'Performance'; S = 'es31' }
            @{ V = 'SM5'; L = 'DirectX 11'; S = 'SM5' }
            @{ V = 'SM6'; L = 'DirectX 12'; S = 'SM6' })
    }

    # --- quality
    'sg.ResolutionQuality'   = @{ L = '3D resolution'; S = $script:GTFnSg }
    'sg.ViewDistanceQuality' = @{ L = 'View distance'; S = $script:GTFnSg; Opts = $script:GTFnQualOpts }
    'sg.ShadowQuality'       = @{ L = 'Shadows'; S = $script:GTFnSg; Opts = $script:GTFnQualOpts }
    'sg.AntiAliasingQuality' = @{ L = 'Anti-aliasing'; S = $script:GTFnSg; Opts = $script:GTFnQualOpts }
    'sg.TextureQuality'      = @{ L = 'Textures'; S = $script:GTFnSg; Opts = $script:GTFnQualOpts }
    'sg.EffectsQuality'      = @{ L = 'Effects'; S = $script:GTFnSg; Opts = $script:GTFnQualOpts }
    'sg.PostProcessQuality'  = @{ L = 'Post processing'; S = $script:GTFnSg; Opts = $script:GTFnQualOpts }
    'sg.FoliageQuality'      = @{ L = 'Foliage'; S = $script:GTFnSg; Opts = $script:GTFnQualOpts }
    'sg.ShadingQuality'      = @{ L = 'Shading'; S = $script:GTFnSg; Opts = $script:GTFnQualOpts }
    'sg.ReflectionQuality'   = @{ L = 'Reflections'; S = $script:GTFnSg; Opts = $script:GTFnQualOpts
        Also                     = @('DesiredReflectionQuality', 'PreNaniteReflectionQuality')
    }
    'sg.GlobalIlluminationQuality' = @{ L = 'Global illumination'; S = $script:GTFnSg; Opts = $script:GTFnQualOpts
        Also                           = @('DesiredGlobalIlluminationQuality', 'PreNaniteGlobalIlluminationQuality')
    }
    'sg.LandscapeQuality'    = @{ L = 'Landscape'; S = $script:GTFnSg; Opts = $script:GTFnQualOpts }

    # --- rendering
    'bUseNanite'             = @{ L = 'Nanite geometry'; S = $script:GTFnMain; Opts = $script:GTFnBoolOpts
        D                        = 'Off is faster on most cards.'
    }
    'DesiredGlobalIlluminationQuality'   = @{ L = 'Global illumination target'; S = $script:GTFnMain; Opts = $script:GTFnQualOpts }
    'DesiredReflectionQuality'           = @{ L = 'Reflection target'; S = $script:GTFnMain; Opts = $script:GTFnQualOpts }
    'PreNaniteGlobalIlluminationQuality' = @{ L = 'Global illumination, pre-Nanite'; S = $script:GTFnMain; Opts = $script:GTFnQualOpts }
    'PreNaniteReflectionQuality'         = @{ L = 'Reflections, pre-Nanite'; S = $script:GTFnMain; Opts = $script:GTFnQualOpts }

    # --- frame rate
    'FrontendFrameRateLimit' = @{ L = 'Lobby frame rate cap'; S = $script:GTFnMain }
    'bUseVSync'              = @{ L = 'Vertical sync'; S = $script:GTFnMain; Opts = $script:GTFnBoolOpts }
    'bUseDynamicResolution'  = @{ L = 'Dynamic resolution'; S = $script:GTFnMain; Opts = $script:GTFnBoolOpts }

    # --- latency
    'bLatencyTweak1'         = @{ L = 'Latency markers'; S = $script:GTFnMain; Opts = $script:GTFnBoolOpts }
    'bLatencyFlash'          = @{ L = 'Latency flash indicator'; S = $script:GTFnMain; Opts = $script:GTFnBoolOpts }

    # --- upscaling and anti-aliasing
    'FortAntiAliasingMethod' = @{ L = 'Anti-aliasing method'; S = $script:GTFnMain
        Opts                     = @(@{ V = 'Disabled'; L = 'Off' }, @{ V = 'FXAA'; L = 'FXAA' }
            @{ V = 'TAA'; L = 'TAA' }, @{ V = 'TSR'; L = 'TSR' })
    }
    'bEnableDLSSFrameGeneration' = @{ L = 'DLSS frame generation'; S = $script:GTFnMain; Opts = $script:GTFnBoolOpts
        D                            = 'Adds latency. Off for competitive play.'
    }
    'DLSSQuality'            = @{ L = 'DLSS quality'; S = $script:GTFnMain; Opts = $script:GTFnNumOpts }
    'XeSSQuality'            = @{ L = 'XeSS quality'; S = $script:GTFnMain; Opts = $script:GTFnNumOpts }
    'TemporalSuperResolutionQuality' = @{ L = 'Temporal super resolution'; S = $script:GTFnMain
        D                                = 'Inert while the anti-aliasing method is Off, so the preset leaves it alone.'
    }

    # --- power saving
    'bAllowLowPowerMode'     = @{ L = 'Low power mode'; S = $script:GTFnMain; Opts = $script:GTFnBoolOpts }
    'bIsEnergySavingEnabledIdle' = @{ L = 'Energy saving when idle'; S = $script:GTFnMain; Opts = $script:GTFnBoolOpts }
    'bIsEnergySavingEnabledFocusLoss' = @{ L = 'Energy saving when unfocused'; S = $script:GTFnMain; Opts = $script:GTFnBoolOpts }
    'EnergySavingLevelFocusLoss' = @{ L = 'Energy saving level'; S = $script:GTFnMain; Opts = $script:GTFnNumOpts }
    'bStopRenderingInBackground' = @{ L = 'Stop rendering when minimized'; S = $script:GTFnMain; Opts = $script:GTFnBoolOpts }

    # --- audio
    'AudioQualityLevel'      = @{ L = 'Audio quality'; S = $script:GTFnMain; Opts = $script:GTFnAudioOpts
        Also                     = @('LastConfirmedAudioQualityLevel')
    }
    'LastConfirmedAudioQualityLevel' = @{ L = 'Audio quality, confirmed'; S = $script:GTFnMain; Opts = $script:GTFnAudioOpts
        D                                = 'Fortnite compares the two and puts the old value back if they disagree.'
    }

    # --- input
    'bDisableMouseAcceleration' = @{ L = 'Disable mouse acceleration'; S = $script:GTFnMain; Opts = $script:GTFnBoolOpts }

    # --- visibility
    'bShowGrass'             = @{ L = 'Grass'; S = $script:GTFnMain; Opts = $script:GTFnBoolOpts }
    'bMotionBlur'            = @{ L = 'Motion blur'; S = $script:GTFnMain; Opts = $script:GTFnBoolOpts }
    'bShowFPS'               = @{ L = 'Frame rate counter'; S = $script:GTFnMain; Opts = $script:GTFnBoolOpts }
    'bUseGPUCrashDebugging'  = @{ L = 'GPU crash debugging'; S = $script:GTFnMain; Opts = $script:GTFnBoolOpts }
}

# The collapsible groups on the Fine tuning part of the page, in order.
$script:GTFnGroups = @(
    @{ Name = 'Quality'; Keys = @('sg.ResolutionQuality', 'sg.ViewDistanceQuality', 'sg.ShadowQuality',
            'sg.AntiAliasingQuality', 'sg.TextureQuality', 'sg.EffectsQuality', 'sg.PostProcessQuality',
            'sg.FoliageQuality', 'sg.ShadingQuality', 'sg.ReflectionQuality',
            'sg.GlobalIlluminationQuality', 'sg.LandscapeQuality')
    }
    @{ Name = 'Rendering'; Keys = @('bUseNanite', 'DesiredGlobalIlluminationQuality', 'DesiredReflectionQuality',
            'PreNaniteGlobalIlluminationQuality', 'PreNaniteReflectionQuality')
    }
    @{ Name = 'Frame rate'; Keys = @('FrontendFrameRateLimit', 'bUseVSync', 'bUseDynamicResolution') }
    @{ Name = 'Latency'; Keys = @('bLatencyTweak1', 'bLatencyFlash') }
    @{ Name = 'Upscaling and anti-aliasing'; Keys = @('FortAntiAliasingMethod', 'bEnableDLSSFrameGeneration',
            'DLSSQuality', 'XeSSQuality', 'TemporalSuperResolutionQuality')
    }
    @{ Name = 'Power saving'; Keys = @('bAllowLowPowerMode', 'bIsEnergySavingEnabledIdle',
            'bIsEnergySavingEnabledFocusLoss', 'EnergySavingLevelFocusLoss', 'bStopRenderingInBackground')
    }
    @{ Name = 'Audio'; Keys = @('AudioQualityLevel', 'LastConfirmedAudioQualityLevel') }
    @{ Name = 'Input'; Keys = @('bDisableMouseAcceleration') }
    @{ Name = 'Visibility'; Keys = @('bShowGrass', 'bMotionBlur', 'bUseGPUCrashDebugging') }
)

# ------------------------------------------------------------- discovery --
function Get-GTFortnite {
    <#
        Locates the Fortnite install and its config file.
        Returns $null when Fortnite is not installed.
    #>

    $root = $null
    $exe = $null
    $appId = $null
    foreach ($e in (Get-GTEpicApps)) {
        if ($e.DisplayName -notmatch 'Fortnite') { continue }
        $candidate = Join-Path $e.Root $script:GTFnExe
        if (-not (Test-Path -LiteralPath $candidate)) { continue }
        $root = $e.Root
        $exe = $candidate
        $appId = $e.AppId
        break
    }
    if (-not $exe) {
        Write-GTLog 'Fortnite not found' warn
        return $null
    }

    # Always through the environment. This machine has four Windows installs
    # holding stale copies of the same config, and only the live one counts.
    $cfgDir = Join-Path $env:LOCALAPPDATA 'FortniteGame\Saved\Config\WindowsClient'

    return [pscustomobject]@{
        Root       = $root
        Exe        = $exe
        ConfigDir  = $cfgDir
        Path       = (Join-Path $cfgDir 'GameUserSettings.ini')
        AppId      = $appId
        EpicConfig = (Get-GTEpicConfigPath)
    }
}

# ---------------------------------------------------- epic launch options --
<#
    DX11 performance mode.

    Fortnite's renderer can also be picked with PreferredFeatureLevel in
    GameUserSettings.ini, but a launch argument wins over it and survives the
    game rewriting its own config, so the two are offered separately.

    The launcher stores arguments per game in its own INI, in a section named
    after the app id, which is the same shape of file 08-Ini.ps1 already
    handles: CRLF, no BOM, ";METADATA=" header.
#>
$script:GTFnDx11Flag = '-d3dx11'
$script:GTFnArgsKey = 'AdditionalCommandLineParameters'

function Get-GTFnLaunchArgs {
    <# The launcher's argument string for Fortnite, or $null. #>
    param([Parameter(Mandatory)]$Fortnite)

    if (-not $Fortnite.EpicConfig -or -not $Fortnite.AppId) { return $null }
    $text = Read-GTText $Fortnite.EpicConfig
    if ($null -eq $text) { return $null }
    return (Get-GTIniValue -Text $text -Section $Fortnite.AppId -Key $script:GTFnArgsKey)
}

function Test-GTFnDx11 {
    <# True when the DX11 flag is already in the launcher's arguments. #>
    param([Parameter(Mandatory)]$Fortnite)

    $current = Get-GTFnLaunchArgs -Fortnite $Fortnite
    if (-not $current) { return $false }
    # Whole word only, so the flag is not seen inside some other argument.
    return [bool][regex]::IsMatch($current, '(?i)(^|\s)' + [regex]::Escape($script:GTFnDx11Flag) + '(\s|$)')
}

function Set-GTFnDx11 {
    <#
        Adds or removes the DX11 flag, leaving every other argument the
        player has set alone. Returns $true when the file was written.
    #>
    param(
        [Parameter(Mandatory)]$Fortnite,
        [Parameter(Mandatory)][bool]$On
    )

    if (-not $Fortnite.EpicConfig -or -not $Fortnite.AppId) {
        Write-GTLog 'Epic launcher config not found' warn
        return $false
    }

    $text = Read-GTText $Fortnite.EpicConfig
    if ($null -eq $text) { return $false }

    $current = Get-GTIniValue -Text $text -Section $Fortnite.AppId -Key $script:GTFnArgsKey
    if ($null -eq $current) { $current = '' }

    $parts = New-Object System.Collections.ArrayList
    foreach ($p in ($current -split '\s+')) {
        if (-not $p) { continue }
        if ($p -ieq $script:GTFnDx11Flag) { continue }
        [void]$parts.Add($p)
    }
    if ($On) { [void]$parts.Add($script:GTFnDx11Flag) }
    $value = ($parts -join ' ')

    if ($value -eq $current) { return $false }

    # -Add covers the usual case: a player who has never set a launch
    # argument has neither the key nor the section.
    $out = Set-GTIniValue -Text $text -Section $Fortnite.AppId -Key $script:GTFnArgsKey -Value $value -Add
    Save-GTFileWithBackup -Key 'fortnite.epicargs' -Path $Fortnite.EpicConfig -Text $out
    return $true
}

function Test-GTFortniteRunning {
    return Test-GTProcess -Name $script:GTFnProcesses
}

# ------------------------------------------------------------ read/write --
function Get-GTFnSection {
    <# The section a key lives in, defaulting to the main one. #>
    param([Parameter(Mandatory)][string]$Key)
    if ($script:GTFnMeta.ContainsKey($Key) -and $script:GTFnMeta[$Key].S) { return $script:GTFnMeta[$Key].S }
    return $script:GTFnMain
}

function Get-GTFnValue {
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [Parameter(Mandatory)][string]$Key
    )
    return (Get-GTIniValue -Text $Text -Section (Get-GTFnSection $Key) -Key $Key)
}

function Set-GTFnValue {
    <#
        Returns the text with one setting applied, including any companion
        keys that have to carry the same value.
    #>
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Value,
        [switch]$Add
    )

    $meta = $null
    if ($script:GTFnMeta.ContainsKey($Key)) { $meta = $script:GTFnMeta[$Key] }
    $wantAdd = $Add -or ($meta -and $meta.ContainsKey('Add') -and $meta.Add)

    $out = Set-GTIniValue -Text $Text -Section (Get-GTFnSection $Key) -Key $Key -Value $Value -Add:$wantAdd

    if ($meta -and $meta.ContainsKey('Also') -and $meta.Also) {
        foreach ($companion in $meta.Also) {
            $out = Set-GTIniValue -Text $out -Section (Get-GTFnSection $companion) -Key $companion -Value $Value
        }
    }
    return $out
}

function Get-GTFortnitePresetDiff {
    <# How many preset keys differ from what is on disk right now. #>
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Text)

    $n = 0
    foreach ($p in $script:GTFnPreset) {
        $cur = Get-GTIniValue -Text $Text -Section $p.S -Key $p.K
        if ($null -eq $cur) {
            # Absent and the preset would create it, so it counts as differing.
            if ($p.ContainsKey('Add') -and $p.Add) { $n++ }
            continue
        }
        if ($cur -ne $p.V) { $n++ }
    }
    return $n
}

function Set-GTFortnitePreset {
    <#
        Applies the preset to config text. Returns the new text and how many
        settings actually moved.
    #>
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Text)

    $out = $Text
    $n = 0
    foreach ($p in $script:GTFnPreset) {
        $cur = Get-GTIniValue -Text $out -Section $p.S -Key $p.K
        $add = ($p.ContainsKey('Add') -and $p.Add)
        if ($null -eq $cur -and -not $add) { continue }
        if ($cur -eq $p.V) { continue }
        # Deliberately the plain writer, not Set-GTFnValue: the preset already
        # names every companion key on its own line, so letting Also fire here
        # too would write one key twice and report a count lower than the
        # number of lines that moved.
        $out = Set-GTIniValue -Text $out -Section $p.S -Key $p.K -Value $p.V -Add:$add
        $n++
    }
    return [pscustomobject]@{ Text = $out; Count = $n }
}

function Get-GTFortniteState {
    <# Loads GameUserSettings.ini and reports how far it is from the preset. #>
    param([Parameter(Mandatory)]$Fortnite)

    if (-not (Test-Path -LiteralPath $Fortnite.Path)) { return $null }
    $text = Read-GTText $Fortnite.Path
    if ($null -eq $text) { return $null }

    return [pscustomobject]@{
        Path     = $Fortnite.Path
        Text     = $text
        Differs  = (Get-GTFortnitePresetDiff -Text $text)
        ReadOnly = (Test-GTReadOnly -Path $Fortnite.Path)
    }
}
