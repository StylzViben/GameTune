#requires -Version 5.1
<#
    GameTune - Counter-Strike 2.

    One file carries everything on this page:

        <steam>\userdata\<id>\730\local\cfg\cs2_video.txt

    It is Valve KeyValues with a "video.cfg" root, the same shape as Apex's
    videoconfig.txt, so 05-VideoConfig.ps1 reads and writes it. CS2 rewrites
    it every time it exits, so a change only sticks if the file is locked.

    Unlike Apex there is no mirroring into the cfg. Apex's autoexec re-runs
    every videoconfig value at load, so a change there has to be carried
    across or it does nothing. These keys are the video panel's own storage
    and are not known to be settable from the console at runtime, so the
    lock switch is the mechanism, not a cfg copy. Claiming otherwise would
    be inventing an authority model this game has not been shown to have.

    Where the numbers came from. Every option range below is the set of
    values the game itself writes, read out of

        game\csgo\cfg\video_defaults_0.txt .. video_defaults_3.txt

    which are the four presets CS2 generates for Low, Medium, High and Very
    High. Every label is the game's own, read out of resource\csgo_english
    inside pak01. Nothing here is from a community list.

        key                            0     1     2     3
        shaderquality                  0     0     1     1
        r_texturefilteringquality      0     1     3     5
        msaa_samples                   0     2     4     8
        r_csgo_cmaa_enable             0     0     0     0
        videocfg_shadow_quality        0     1     2     3
        videocfg_dynamic_shadows       0     1     1     1
        videocfg_texture_detail        0     1     2     2
        videocfg_particle_detail       0     1     2     3
        videocfg_ao_detail             0     0     2     3
        videocfg_hdr_detail            3     3    -1    -1
        videocfg_fsr_detail            3     2     0     0
#>

$script:GTCs2AppId = '730'
$script:GTCs2Exe = 'game\bin\win64\cs2.exe'
$script:GTCs2Processes = @('cs2')

# ------------------------------------------------------------- option sets --
$script:GTCs2Quality = @{ '0' = 'Low'; '1' = 'Medium'; '2' = 'High'; '3' = 'Very High' }
$script:GTCs2OffOn = @{ '0' = 'Off'; '1' = 'On' }

<#
    Latency. CS2 stores both vendors' feature in one key and only changes
    what the settings panel calls it, so the label follows the card that is
    fitted. Anti-Lag 2.0 has no boost mode, hence the shorter list.
#>
$script:GTCs2Latency = @{
    NVIDIA = @{ Label = 'NVIDIA Reflex low latency'
        Options        = @(
            @{ V = '0'; L = 'Disabled'; H = 'capping frames, or steadier frametimes' }
            @{ V = '1'; L = 'Enabled'; H = 'a GPU bottleneck, or G-Sync' }
            @{ V = '2'; L = 'Enabled + Boost'; H = 'lowest latency, costs frames' }
        )
    }
    AMD    = @{ Label = 'AMD Anti-Lag 2.0'
        Options        = @(
            @{ V = '0'; L = 'Disabled'; H = 'capping frames, or steadier frametimes' }
            @{ V = '1'; L = 'Enabled'; H = 'a GPU bottleneck, or FreeSync' }
        )
    }
}
$script:GTCs2LatencyAny = @{ Label = 'Low latency'
    Options              = @(
        @{ V = '0'; L = 'Disabled'; H = 'capping frames, or steadier frametimes' }
        @{ V = '1'; L = 'Enabled'; H = 'a GPU bottleneck, or variable refresh' }
        @{ V = '2'; L = 'Enabled + Boost'; H = 'lowest latency, costs frames' }
    )
}

<#
    The frame rate cap is not a video key: it is fps_max, and it lives in
    autoexec.cfg. Kept out of the preset for the same reason it is in every
    other game here, and the panel named below is the one that holds under
    load, which the in-game cap does not.
#>
$script:GTCs2FpsKey = 'fps_max'
$script:GTCs2FpsPanel = @{ NVIDIA = 'NVIDIA Control Panel'; AMD = 'AMD Software' }

<#
    Renderer. CS2 ships rendersystemdx11.dll and rendersystemvulkan.dll and
    picks DirectX 11 unless the launch options say otherwise, so this is a
    Steam launch option rather than anything on disk in the game folder.
#>
$script:GTCs2VulkanFlag = '-vulkan'
$script:GTCs2VulkanRx = '(?<!\S)-vulkan\b'

<#
    CPU cores usage preference, the game's own name for it.

    A third file, and a small one:

        game\csgo\cfg\boot.vcfg

    Same Valve KeyValues shape as cs2_video.txt with a "boot" root instead
    of "video.cfg", so 05-VideoConfig.ps1 reads and writes it unchanged.

    Where this came from. The key and its four values are the strings beside
    "cfg/boot.vcfg" and "Engine2/ThreadPoolCoreTypeRequest" in engine2.dll:

        undifferentiated  split  performance  efficiency

    and the four labels are the game's own, out of resource\csgo_english:

        SFUI_Settings_Thread_Pool_Options_Undifferentiated        No Preference
        SFUI_Settings_Thread_Pool_Options_Performance_And_Efficiency
                                                                 Prefer Performance Cores
        SFUI_Settings_Thread_Pool_Options_Performance             Performance Cores Only
        SFUI_Settings_Thread_Pool_Options_Efficiency              Efficiency Cores Only

    Four labels, four values, and only one pairing survives reading them
    together: Performance_And_Efficiency is the one that uses both, which is
    split. The game's own info string says a restart is required, so the
    card says so too.
#>
$script:GTCs2BootRel = 'game\csgo\cfg\boot.vcfg'
$script:GTCs2ThreadPoolKey = 'GlobalThreadPoolMode'
$script:GTCs2ThreadPool = @(
    @{ V = 'undifferentiated'; L = 'No Preference' }
    @{ V = 'split'; L = 'Prefer Performance Cores' }
    @{ V = 'performance'; L = 'Performance Cores Only' }
    @{ V = 'efficiency'; L = 'Efficiency Cores Only' }
)

<#
    Launch options.

    Rx is what to strip before writing, and it is not just the flag: a
    "+cvar value" pair is two tokens and removing only the first would leave
    a bare number in the launch options. Every pattern is anchored with
    (?<!\S) so -fullscreen does not match inside -nofullscreen.

    Two of these carry no description. cl_clock_recvmargin_enable and
    cl_cq_min_queue are not documented anywhere I can check, and a made-up
    sentence about what they do would read exactly like a checked one. The
    flag is in the hint; that is the honest amount to say.
#>
$script:GTCs2Launch = @(
    @{ Id = 'fpsmax'; Flag = '+fps_max 0'; Rx = '(?<!\S)\+fps_max\s+\S+'
        L                 = 'Uncap the frame rate'; D = 'Removes the in-game frame cap.'
    }
    @{ Id = 'fullscreen'; Flag = '-fullscreen'; Rx = '(?<!\S)-fullscreen\b'
        L                     = 'Force fullscreen'; D = 'Ignores the saved window mode.'
    }
    @{ Id = 'thirdparty'; Flag = '-allow_third_party_software'; Rx = '(?<!\S)-allow_third_party_software\b'
        L                     = 'Allow overlays and capture software'
        D                     = 'CS2 blocks software that hooks it unless this is set.'
    }
    @{ Id = 'recvmargin'; Flag = '+cl_clock_recvmargin_enable 0'; Rx = '(?<!\S)\+cl_clock_recvmargin_enable\s+\S+'
        L                     = 'Clock receive margin off'
    }
    @{ Id = 'cqqueue'; Flag = '+cl_cq_min_queue 1'; Rx = '(?<!\S)\+cl_cq_min_queue\s+\S+'
        L                  = 'Command queue minimum of 1'
    }
)

<#
    Not a switch of its own. -noreflex is what the launch options have to
    say when Reflex is off in cs2_video.txt, so it follows that card rather
    than being a second place to set the same thing and disagree with it.
#>
$script:GTCs2NoReflex = @{ Flag = '-noreflex'; Rx = '(?<!\S)-noreflex\b' }

function Set-GTCs2LaunchToken {
    <#
        Adds or removes one flag in a launch option string, leaving every
        other token exactly where it was.

        Editing rather than rebuilding matters here: the string belongs to
        the player, it can carry anything Steam accepts, and the renderer
        card writes to the same string from the other tab. Composing it from
        our own list would quietly delete both.
    #>
    param(
        [AllowEmptyString()][string]$Options,
        [Parameter(Mandatory)][string]$Pattern,
        [AllowEmptyString()][string]$Flag,
        [bool]$On
    )
    $s = [regex]::Replace([string]$Options, $Pattern, '')
    $s = ($s -replace '\s{2,}', ' ').Trim()
    if ($On -and $Flag) { $s = ($s + ' ' + $Flag).Trim() }
    return $s
}

function Test-GTCs2LaunchFlag {
    <# Whether a flag is currently in the launch options. #>
    param([AllowEmptyString()][string]$Options, [Parameter(Mandatory)][string]$Pattern)
    if (-not $Options) { return $false }
    return [regex]::IsMatch($Options, $Pattern)
}

<#
    Anti-aliasing is one choice in the game's menu and two keys on disk:
    CMAA2 is not an MSAA sample count, it is a separate post-process that
    runs with the sample count at zero. One card, both keys, and the hint
    says so.
#>
$script:GTCs2AaKey = 'setting.msaa_samples'
$script:GTCs2CmaaKey = 'setting.r_csgo_cmaa_enable'
$script:GTCs2AaOpts = @(
    @{ V = 'none'; L = 'None'; Msaa = '0'; Cmaa = '0' }
    @{ V = 'cmaa'; L = 'CMAA2'; Msaa = '0'; Cmaa = '1' }
    @{ V = '2'; L = '2x MSAA'; Msaa = '2'; Cmaa = '0' }
    @{ V = '4'; L = '4x MSAA'; Msaa = '4'; Cmaa = '0' }
    @{ V = '8'; L = '8x MSAA'; Msaa = '8'; Cmaa = '0' }
)

<#
    The preset.

    Resolution, refresh rate, display mode, monitor and aspect ratio are
    absent on purpose: they are the player's own. So is every key CS2 uses
    to remember which card it detected.

    Two settings are deliberately not at their floor, and both are above
    anything CS2's own presets pick:

        Dynamic shadows at All, because None removes shadow information
        indoors and Sun only still loses players and smoke.

        High dynamic range at Quality. CS2 picks Performance for its own
        Low and Medium tiers; this preset does not.
#>
$script:GTCs2Preset = @(
    @{ K = 'setting.shaderquality'; V = '0' }
    @{ K = 'setting.r_texturefilteringquality'; V = '0' }
    @{ K = 'setting.msaa_samples'; V = '0' }
    @{ K = 'setting.r_csgo_cmaa_enable'; V = '0' }
    @{ K = 'setting.videocfg_shadow_quality'; V = '0' }
    @{ K = 'setting.videocfg_dynamic_shadows'; V = '2' }
    @{ K = 'setting.videocfg_texture_detail'; V = '0' }
    @{ K = 'setting.videocfg_particle_detail'; V = '0' }
    @{ K = 'setting.videocfg_ao_detail'; V = '0' }
    @{ K = 'setting.videocfg_hdr_detail'; V = '-1' }
    @{ K = 'setting.videocfg_fsr_detail'; V = '0' }
    @{ K = 'setting.mat_vsync'; V = '0' }
    @{ K = 'setting.r_low_latency'; V = '1' }

    # Listed so the "left alone" line on the page is checkable against the
    # preset rather than being a claim in prose. Keep means never written.
    @{ K = 'setting.defaultres'; V = ''; Keep = $true }
    @{ K = 'setting.defaultresheight'; V = ''; Keep = $true }
    @{ K = 'setting.refreshrate_numerator'; V = ''; Keep = $true }
    @{ K = 'setting.refreshrate_denominator'; V = ''; Keep = $true }
    @{ K = 'setting.fullscreen'; V = ''; Keep = $true }
    @{ K = 'setting.nowindowborder'; V = ''; Keep = $true }
    @{ K = 'setting.coop_fullscreen'; V = ''; Keep = $true }
    @{ K = 'setting.aspectratiomode'; V = ''; Keep = $true }
    @{ K = 'setting.monitor_index'; V = ''; Keep = $true }
    @{ K = 'setting.high_dpi'; V = ''; Keep = $true }
    @{ K = 'setting.fullscreen_min_on_focus_loss'; V = ''; Keep = $true }
    @{ K = 'setting.cpu_level'; V = ''; Keep = $true }
    @{ K = 'setting.gpu_level'; V = ''; Keep = $true }
    @{ K = 'setting.gpu_mem_level'; V = ''; Keep = $true }
    @{ K = 'setting.knowndevice'; V = ''; Keep = $true }
)

<#
    Plain-English names, with the values each key accepts.
    L = label, D = description, Opts = allowed values, Names = value labels.
    A key with no Opts is free text.
#>
$script:GTCs2VideoMeta = @{
    'setting.videocfg_shadow_quality'      = @{ L = 'Global shadow quality'; Opts = @('0', '1', '2', '3'); Names = $script:GTCs2Quality }
    'setting.videocfg_dynamic_shadows'     = @{ L = 'Dynamic shadows'; Opts = @('0', '1', '2')
        Names                                  = @{ '0' = 'None'; '1' = 'Sun only'; '2' = 'All' }
        D                                      = 'None loses players and smoke indoors.'
    }

    'setting.shaderquality'                = @{ L = 'Shader detail'; Opts = @('0', '1'); Names = @{ '0' = 'Low'; '1' = 'High' } }
    'setting.videocfg_texture_detail'      = @{ L = 'Model and texture detail'; Opts = @('0', '1', '2'); Names = $script:GTCs2Quality }
    'setting.videocfg_particle_detail'     = @{ L = 'Particle detail'; Opts = @('0', '1', '2', '3'); Names = $script:GTCs2Quality }
    'setting.videocfg_ao_detail'           = @{ L = 'Ambient occlusion'; Opts = @('0', '2', '3')
        Names                                  = @{ '0' = 'Disabled'; '2' = 'Medium'; '3' = 'High' }
    }
    'setting.videocfg_hdr_detail'          = @{ L = 'High dynamic range'; Opts = @('3', '-1')
        Names                                  = @{ '3' = 'Performance'; '-1' = 'Quality' }
        D                                      = 'Performance is what CS2 picks for its own Low and Medium presets.'
    }
    'setting.r_texturefilteringquality'    = @{ L = 'Texture filtering'; Opts = @('0', '1', '2', '3', '4', '5')
        Names                                  = @{ '0' = 'Bilinear'; '1' = 'Trilinear'; '2' = 'Anisotropic 2x'
            '3' = 'Anisotropic 4x'; '4' = 'Anisotropic 8x'; '5' = 'Anisotropic 16x'
        }
    }

    'setting.videocfg_fsr_detail'          = @{ L = 'FidelityFX Super Resolution'; Opts = @('0', '1', '2', '3', '4')
        Names                                  = @{ '0' = 'Disabled'; '1' = 'Ultra quality'; '2' = 'Quality'
            '3' = 'Balanced'; '4' = 'Performance'
        }
        D                                      = 'Renders below your resolution and upscales.'
    }

    'setting.mat_vsync'                    = @{ L = 'V-Sync'; Opts = @('0', '1'); Names = $script:GTCs2OffOn
        D                                      = 'Adds a full frame of latency.'
    }
    'setting.monitor_index'                = @{ L = 'Monitor' }
    'setting.fullscreen_min_on_focus_loss' = @{ L = 'Minimize when you alt-tab'; Opts = @('0', '1'); Names = $script:GTCs2OffOn }
    'setting.high_dpi'                     = @{ L = 'High DPI scaling'; Opts = @('0', '1'); Names = $script:GTCs2OffOn }

    # Primaries, rendered by hand above Fine tuning rather than in a group.
    'setting.r_low_latency'                = @{ L = 'Low latency' }
    'setting.msaa_samples'                 = @{ L = 'Anti-aliasing' }
    'setting.defaultres'                   = @{ L = 'Resolution' }
    'setting.defaultresheight'             = @{ L = 'Resolution height' }
    'setting.fullscreen'                   = @{ L = 'Display mode' }
}

# The collapsible groups on the Fine tuning part of the page, in order.
$script:GTCs2VideoGroups = @(
    @{ Name = 'Shadows'; Keys = @('setting.videocfg_shadow_quality', 'setting.videocfg_dynamic_shadows') }
    @{ Name = 'Detail'; Keys = @('setting.shaderquality', 'setting.videocfg_texture_detail',
            'setting.videocfg_particle_detail', 'setting.videocfg_ao_detail',
            'setting.videocfg_hdr_detail', 'setting.r_texturefilteringquality')
    }
    @{ Name = 'Anti-aliasing and upscaling'; Keys = @('setting.msaa_samples', 'setting.videocfg_fsr_detail') }
    @{ Name = 'Display'; Keys = @('setting.mat_vsync', 'setting.monitor_index',
            'setting.fullscreen_min_on_focus_loss', 'setting.high_dpi')
    }
)

# ------------------------------------------------------------- discovery --
function Get-GTCs2 {
    <#
        Locates the CS2 install and the cs2_video.txt of the account that
        actually has one. Returns $null when CS2 is not installed.

        SteamRoot and Libraries are passed in where the caller has already
        paid for the library sweep; both are resolved here otherwise so the
        tests can call this on its own.
    #>
    param(
        $Machine,
        [string]$SteamRoot,
        [System.Collections.IEnumerable]$Libraries
    )

    if (-not $SteamRoot) { $SteamRoot = Get-GTSteamRoot }
    if (-not $Libraries) {
        $Libraries = @()
        if ($SteamRoot) { $Libraries = Get-GTSteamLibraries -SteamRoot $SteamRoot }
    }

    $installs = @(Get-GTSteamApp -AppId $script:GTCs2AppId -ExeRelative $script:GTCs2Exe -Libraries $Libraries)
    if ($installs.Count -eq 0) {
        Write-GTLog 'Counter-Strike 2 not found' warn
        return $null
    }

    # Prefer an install that already has a real autoexec: on a machine with
    # two copies that is the one the player actually uses. Same rule as Apex.
    $ranked = $installs | Sort-Object @{
        Expression = {
            $p = Join-Path $_.Root 'game\csgo\cfg\autoexec.cfg'
            if ((Test-Path -LiteralPath $p) -and (Get-Item -LiteralPath $p).Length -gt 64) { 0 } else { 1 }
        }
    }, @{ Expression = { $_.Modified }; Descending = $true }
    $pick = @($ranked)[0]

    <#
        cs2_video.txt is per Steam account, and this machine has four. Take
        the most recently used account that actually has the file rather
        than the first one on disk; an account that has never launched CS2
        has a 730 folder with no local cfg in it.
    #>
    $users = @(Get-GTSteamUsers -SteamRoot $SteamRoot)
    $videoPath = $null
    $videoUser = $null
    foreach ($u in $users) {
        $p = Join-Path $SteamRoot ('userdata\{0}\730\local\cfg\cs2_video.txt' -f $u.Id)
        if (Test-Path -LiteralPath $p -PathType Leaf) {
            $videoPath = $p
            $videoUser = $u
            break
        }
    }

    $result = [pscustomobject]@{
        Id           = 'cs2'
        Name         = 'Counter-Strike 2'
        Installs     = @($ranked)
        Root         = $pick.Root
        Exe          = $pick.Exe
        Launcher     = $pick.Launcher
        SteamRoot    = $SteamRoot
        AutoexecPath = (Join-Path $pick.Root 'game\csgo\cfg\autoexec.cfg')
        # Per install, not per account: this one sits in the game folder.
        BootPath     = (Join-Path $pick.Root $script:GTCs2BootRel)
        VideoPath    = $videoPath
        VideoUser    = $videoUser
        Users        = $users
    }

    $who = if ($videoUser) { if ($videoUser.PersonaName) { $videoUser.PersonaName } else { $videoUser.Id } } else { 'no account' }
    Write-GTLog "CS2: $($result.Root) [$($result.Launcher)] video from $who" ok
    return $result
}

function Test-GTCs2Running {
    return Test-GTProcess -Name $script:GTCs2Processes
}

# ------------------------------------------------------------ read/write --
function Get-GTCs2VideoState {
    <# Loads cs2_video.txt and reports how far it is from the preset. #>
    param([Parameter(Mandatory)]$Cs2)

    if (-not $Cs2.VideoPath -or -not (Test-Path -LiteralPath $Cs2.VideoPath)) { return $null }
    $vc = Read-GTVideoConfig -Path $Cs2.VideoPath
    if (-not $vc) { return $null }

    return [pscustomobject]@{
        Path     = $Cs2.VideoPath
        Text     = $vc.Text
        Table    = $vc.Table
        Shape    = $vc.Shape
        Differs  = (Get-GTCs2PresetDiff -Table $vc.Table)
        ReadOnly = (Test-GTReadOnly -Path $Cs2.VideoPath)
    }
}

function Get-GTCs2PresetDiff {
    <# How many tunable keys differ from the preset right now. #>
    param([Parameter(Mandatory)]$Table)
    $n = 0
    foreach ($p in $script:GTCs2Preset) {
        if ($p.ContainsKey('Keep') -and $p.Keep) { continue }
        if (-not $Table.Contains($p.K)) { continue }
        if ($Table[$p.K] -ne $p.V) { $n++ }
    }
    return $n
}

function Set-GTCs2Preset {
    <#
        Applies the preset to a video table in memory. Keys marked Keep and
        any key the file does not already have are left alone, so the
        game's own bookkeeping is never invented.
    #>
    param([Parameter(Mandatory)]$Table)

    $n = 0
    foreach ($p in $script:GTCs2Preset) {
        if ($p.ContainsKey('Keep') -and $p.Keep) { continue }
        if (-not $Table.Contains($p.K)) { continue }
        if ($Table[$p.K] -ne $p.V) { $Table[$p.K] = $p.V; $n++ }
    }
    return $n
}

function Get-GTCs2Aa {
    <# Which anti-aliasing option the two keys currently add up to. #>
    param([Parameter(Mandatory)]$Table)

    if ($Table[$script:GTCs2CmaaKey] -eq '1') { return 'cmaa' }
    $msaa = [string]$Table[$script:GTCs2AaKey]
    foreach ($o in $script:GTCs2AaOpts) {
        if ($o.V -eq 'cmaa' -or $o.V -eq 'none') { continue }
        if ($o.Msaa -eq $msaa) { return $o.V }
    }
    return 'none'
}

function Get-GTCs2Latency {
    <# The latency control this machine's card should be offered. #>
    param([string]$Vendor)
    if ($Vendor -and $script:GTCs2Latency.ContainsKey($Vendor)) { return $script:GTCs2Latency[$Vendor] }
    return $script:GTCs2LatencyAny
}

# ============================================================= crosshairs ==
<#
    The crosshair workshop.

    One crosshair, one key. A crosshair either carries a share code, in
    which case the bind is a single apply_crosshair_code and is exact, or it
    was built here, in which case the bind writes the cvars.

    apply_crosshair_code is a real ConCommand registered in client.dll, so
    binding a code needs no decoding at all. The decoder below exists only
    so the preview can show what a pasted code actually looks like before it
    is bound, and so the sliders start where the code left them.
#>

# Read out of client.dll beside the "CSGO-" prefix. Note the gaps: I, l, 0,
# 1 and g are absent, which is what makes it 57 rather than 62.
$script:GTCs2XhAlpha = 'ABCDEFGHJKLMNOPQRSTUVWXYZabcdefhijkmnopqrstuvwxyz23456789'

# cl_crosshaircolor 0-4 are fixed colours; 5 means read the r/g/b cvars.
$script:GTCs2XhPalette = @{
    '0' = @(255, 0, 0); '1' = @(0, 255, 0); '2' = @(255, 255, 0)
    '3' = @(0, 0, 255); '4' = @(0, 210, 255)
}

<#
    Every crosshair cvar CS2 has, grouped and in the order they are written.

    This is not from a guide. It is every cl_crosshair* name that appears in
    a real cs2_user_convars_0_slot0.vcfg, plus cl_crosshair_friendly_warning,
    which the game keeps in cs2_machine_convars.vcfg instead.

        G     group on the page          K     field on the crosshair
        L     short label                Cvar  what gets written
        T     seg / bool / num / rgb     Only  when the setting does anything
#>
$script:GTCs2XhFields = @(
    @{ G = 'Shape'; K = 'style'; L = 'style'; Cvar = 'cl_crosshairstyle'; T = 'seg'; Opts = @('0', '1', '2', '3', '4', '5') }
    @{ G = 'Shape'; K = 'size'; L = 'size'; Cvar = 'cl_crosshairsize'; T = 'num'; Min = 0; Max = 10; Step = 0.1 }
    @{ G = 'Shape'; K = 'thickness'; L = 'thickness'; Cvar = 'cl_crosshairthickness'; T = 'num'; Min = 0; Max = 6; Step = 0.1 }
    @{ G = 'Shape'; K = 'gap'; L = 'gap'; Cvar = 'cl_crosshairgap'; T = 'num'; Min = -5; Max = 5; Step = 0.1 }
    @{ G = 'Shape'; K = 'fixedgap'; L = 'fixed gap'; Cvar = 'cl_fixedcrosshairgap'; T = 'num'; Min = -5; Max = 5; Step = 0.1; Only = 'styles 2 and 3' }
    @{ G = 'Shape'; K = 'dot'; L = 'dot'; Cvar = 'cl_crosshairdot'; T = 'bool' }
    @{ G = 'Shape'; K = 't'; L = 't'; Cvar = 'cl_crosshair_t'; T = 'bool' }
    @{ G = 'Shape'; K = 'weapongap'; L = 'weapon gap'; Cvar = 'cl_crosshairgap_useweaponvalue'; T = 'bool' }

    @{ G = 'Color'; K = 'rgb'; L = 'color'; Cvar = 'cl_crosshaircolor_r'; T = 'rgb' }
    @{ G = 'Color'; K = 'usealpha'; L = 'usealpha'; Cvar = 'cl_crosshairusealpha'; T = 'bool' }
    @{ G = 'Color'; K = 'alpha'; L = 'alpha'; Cvar = 'cl_crosshairalpha'; T = 'num'; Min = 0; Max = 255; Step = 1 }

    @{ G = 'Outline'; K = 'outline'; L = 'drawoutline'; Cvar = 'cl_crosshair_drawoutline'; T = 'bool' }
    @{ G = 'Outline'; K = 'outlinethickness'; L = 'outlinethickness'; Cvar = 'cl_crosshair_outlinethickness'; T = 'num'; Min = 0; Max = 3; Step = 0.1 }

    @{ G = 'Dynamic'; K = 'splitdist'; L = 'dynamic_splitdist'; Cvar = 'cl_crosshair_dynamic_splitdist'; T = 'num'; Min = 0; Max = 16; Step = 1; Only = 'while moving' }
    @{ G = 'Dynamic'; K = 'innermod'; L = 'splitalpha_innermod'; Cvar = 'cl_crosshair_dynamic_splitalpha_innermod'; T = 'num'; Min = 0; Max = 1; Step = 0.1; Only = 'while moving' }
    @{ G = 'Dynamic'; K = 'outermod'; L = 'splitalpha_outermod'; Cvar = 'cl_crosshair_dynamic_splitalpha_outermod'; T = 'num'; Min = 0.3; Max = 1; Step = 0.1; Only = 'while moving' }
    @{ G = 'Dynamic'; K = 'splitratio'; L = 'maxdist_splitratio'; Cvar = 'cl_crosshair_dynamic_maxdist_splitratio'; T = 'num'; Min = 0; Max = 1; Step = 0.1; Only = 'while moving' }
    @{ G = 'Dynamic'; K = 'recoil'; L = 'recoil'; Cvar = 'cl_crosshair_recoil'; T = 'bool'; Only = 'while firing' }

    @{ G = 'Other'; K = 'sniperwidth'; L = 'sniper_width'; Cvar = 'cl_crosshair_sniper_width'; T = 'num'; Min = 0; Max = 5; Step = 1; Only = 'scoped' }
    @{ G = 'Other'; K = 'friendlywarning'; L = 'friendly_warning'; Cvar = 'cl_crosshair_friendly_warning'; T = 'seg'
        Opts                                = @('0', '1', '2'); Names = @{ '0' = 'off'; '1' = 'on'; '2' = 'always' }; Only = 'not in a share code'
    }
)

$script:GTCs2XhGroups = @('Shape', 'Color', 'Outline', 'Dynamic', 'Other')

<#
    A WPF key name to the name Source binds it under. Letters, digits and
    the function keys are derived rather than listed; everything whose name
    the two do not agree on is here.

    The numpad entries are the part worth reading twice. Source names those
    keys by what the digit does with num lock off, so the 1 key is kp_end
    and not kp_1, and a bind written the obvious way silently does nothing.
#>
$script:GTCs2KeyMap = @{
    Space           = 'space'; Tab = 'tab'; Return = 'enter'; Back = 'backspace'; Escape = 'escape'
    Capital         = 'capslock'; LeftShift = 'shift'; RightShift = 'shift'
    LeftCtrl        = 'ctrl'; RightCtrl = 'ctrl'; LeftAlt = 'alt'; RightAlt = 'alt'
    Up              = 'uparrow'; Down = 'downarrow'; Left = 'leftarrow'; Right = 'rightarrow'
    <#
        Keyed on what the WPF enum's ToString actually returns, which is not
        always the name it is written with. PageDown comes back as Next and
        OemCloseBrackets as Oem6, so a map keyed on the readable spelling
        alone silently drops those keys. Both spellings are kept.
    #>
    Insert          = 'ins'; Delete = 'del'; Home = 'home'; End = 'end'
    PageUp          = 'pgup'; PageDown = 'pgdn'; Prior = 'pgup'; Next = 'pgdn'
    OemOpenBrackets = 'lbracket'; OemCloseBrackets = 'rbracket'; Oem6 = 'rbracket'; Oem1 = 'semicolon'
    OemQuotes       = 'apostrophe'; OemComma = 'comma'; OemPeriod = 'period'
    OemQuestion     = 'slash'; OemBackslash = 'backslash'; Oem5 = 'backslash'
    OemMinus        = 'minus'; OemPlus = 'equal'; Oem3 = 'backquote'; OemTilde = 'backquote'
    NumPad0         = 'kp_ins'; NumPad1 = 'kp_end'; NumPad2 = 'kp_downarrow'; NumPad3 = 'kp_pgdn'
    NumPad4         = 'kp_leftarrow'; NumPad5 = 'kp_5'; NumPad6 = 'kp_rightarrow'
    NumPad7         = 'kp_home'; NumPad8 = 'kp_uparrow'; NumPad9 = 'kp_pgup'
    Divide          = 'kp_slash'; Multiply = 'kp_multiply'; Subtract = 'kp_minus'
    Add             = 'kp_plus'; Decimal = 'kp_del'
}

function New-GTCs2Crosshair {
    <#
        A fresh crosshair. These are CS2's own defaults rather than anything
        invented, so a draft that has had nothing done to it is already a
        working crosshair and the preview is never empty.
    #>
    return @{
        style     = '4'; size = 1; thickness = 1; gap = -3; fixedgap = 3
        dot       = $false; t = $false; weapongap = $false
        color     = '5'; r = 0; g = 255; b = 0; usealpha = $true; alpha = 255
        outline   = $false; outlinethickness = 0
        splitdist = 7; innermod = 1; outermod = 0.5; splitratio = 0.3; recoil = $false
        sniperwidth = 2; friendlywarning = '1'
    }
}

function Format-GTCs2Num {
    <#
        Invariant formatting. A cvar written as "1,5" on a machine with a
        comma decimal separator is a broken config, and the only way that
        never happens is to never let the current culture near the value.
    #>
    param($Value)
    $d = 0.0
    if (-not [double]::TryParse([string]$Value, [System.Globalization.NumberStyles]::Float,
            [cultureinfo]::InvariantCulture, [ref]$d)) { return [string]$Value }
    if ([math]::Abs($d - [math]::Round($d)) -lt 0.0001) {
        return ([int][math]::Round($d)).ToString([cultureinfo]::InvariantCulture)
    }
    return $d.ToString('0.###', [cultureinfo]::InvariantCulture)
}

function ConvertFrom-GTCs2ShareCode {
    <#
        Decodes a CSGO-xxxxx-xxxxx-xxxxx-xxxxx-xxxxx crosshair code.

        Base 57 over the alphabet above, characters read BACK TO FRONT, then
        18 big-endian bytes. Byte 0 is the sum of the other seventeen mod
        256 and byte 1 is unused, so the settings start at byte 2. Of the
        four ways this could be read, only that one makes the checksum come
        out, and an invented code fails it.

        Checked against the six code-to-settings pairs in akiver's
        csgo-sharecode test suite: 6 of 6.

        Returns $null for anything that is not 25 code characters, and a
        result with Ok = $false when the checksum does not hold.
    #>
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Code)

    if (-not $Code) { return $null }
    $s = [regex]::Replace($Code.Trim(), '(?i)^CSGO-', '') -replace '-', ''
    if ($s.Length -ne 25) { return $null }

    $big = [System.Numerics.BigInteger]::Zero
    for ($i = $s.Length - 1; $i -ge 0; $i--) {
        $k = $script:GTCs2XhAlpha.IndexOf($s[$i])
        if ($k -lt 0) { return $null }
        $big = $big * 57 + $k
    }

    $b = New-Object int[] 18
    $n = $big
    for ($i = 17; $i -ge 0; $i--) {
        $b[$i] = [int]($n % 256)
        $n = [System.Numerics.BigInteger]::Divide($n, 256)
    }

    $sum = 0
    for ($i = 1; $i -lt 18; $i++) { $sum += $b[$i] }
    if ($b[0] -ne ($sum % 256)) { return [pscustomobject]@{ Ok = $false; Bytes = $b; C = $null } }

    # Two of the fields are signed, and both can legitimately be negative.
    $s8 = { param([int]$v) if ($v -gt 127) { $v - 256 } else { $v } }
    $r1 = { param($v) [math]::Round([double]$v, 1) }

    $c = @{
        gap              = (& $r1 ((& $s8 $b[2]) / 10))
        outlinethickness = (& $r1 ($b[3] / 2))
        r                = $b[4]
        g                = $b[5]
        b                = $b[6]
        alpha            = $b[7]
        splitdist        = ($b[8] -band 7)
        recoil           = (((($b[8] -shr 4)) -band 8) -eq 8)
        fixedgap         = (& $r1 ((& $s8 $b[9]) / 10))
        color            = [string]($b[10] -band 7)
        outline          = (($b[10] -band 8) -eq 8)
        innermod         = (& $r1 (($b[10] -shr 4) / 10))
        outermod         = (& $r1 (($b[11] -band 0xf) / 10))
        splitratio       = (& $r1 (($b[11] -shr 4) / 10))
        thickness        = (& $r1 ($b[12] / 10))
        dot              = (((($b[13] -shr 4)) -band 1) -eq 1)
        weapongap        = (((($b[13] -shr 4)) -band 2) -eq 2)
        usealpha         = (((($b[13] -shr 4)) -band 4) -eq 4)
        t                = (((($b[13] -shr 4)) -band 8) -eq 8)
        style            = [string]((($b[13] -band 0xf) -shr 1))
        size             = (& $r1 ($b[14] / 10))
    }
    return [pscustomobject]@{ Ok = $true; Bytes = $b; C = $c }
}

function Set-GTCs2XhFromCode {
    <#
        Pours a decoded code into an existing crosshair. The sniper width
        and the friendly warning are not carried in a code, so they keep
        whatever they were rather than being reset to a guess.
    #>
    param([Parameter(Mandatory)][hashtable]$Crosshair, [AllowEmptyString()][string]$Code)

    $d = ConvertFrom-GTCs2ShareCode -Code $Code
    if (-not $d -or -not $d.Ok) { return $false }
    foreach ($k in $d.C.Keys) { $Crosshair[$k] = $d.C[$k] }
    return $true
}

function Test-GTCs2ShareCode {
    <#
        What to say about what is currently typed in the code box. The
        alphabet check catches a typo; the checksum catches a code that was
        never valid.
    #>
    param([AllowEmptyString()][string]$Code)

    $s = ''
    if ($Code) { $s = $Code.Trim() }
    if (-not $s) { return [pscustomobject]@{ Ok = $false; Empty = $true; Message = '' } }

    $fail = { param($m) [pscustomobject]@{ Ok = $false; Empty = $false; Message = $m } }
    if ($s -notmatch '(?i)^CSGO-') { return (& $fail 'Has to start with CSGO-.') }

    $groups = @($s.Substring(5) -split '-')
    if ($groups.Count -ne 5 -or @($groups | Where-Object { $_.Length -ne 5 }).Count -gt 0) {
        return (& $fail 'Expected five groups of five.')
    }

    $bad = @()
    foreach ($ch in ($s.Substring(5) -replace '-', '').ToCharArray()) {
        if ($script:GTCs2XhAlpha.IndexOf($ch) -lt 0 -and $bad -notcontains $ch) { $bad += $ch }
    }
    if ($bad.Count) { return (& $fail ('Not in the code alphabet: ' + ($bad -join ' ') + '.')) }

    $d = ConvertFrom-GTCs2ShareCode -Code $s
    if (-not $d) { return (& $fail 'Could not decode that.') }
    if (-not $d.Ok) { return (& $fail 'Checksum fails, so this code was mistyped.') }

    $msg = 'Decoded' + $script:GTSep + 'size ' + (Format-GTCs2Num $d.C.size) +
    $script:GTSep + 'thickness ' + (Format-GTCs2Num $d.C.thickness) +
    $script:GTSep + 'gap ' + (Format-GTCs2Num $d.C.gap) +
    $script:GTSep + 'style ' + $d.C.style
    return [pscustomobject]@{ Ok = $true; Empty = $false; Message = $msg; C = $d.C }
}

function Get-GTCs2XhColor {
    <#
        The colour actually in force, as r, g, b. A share code can carry one
        of CS2's five fixed colours instead of an rgb triple, so the bars and
        the preview both have to read cl_crosshaircolor first.
    #>
    param([Parameter(Mandatory)][hashtable]$Crosshair)
    $key = [string]$Crosshair.color
    if ($key -ne '5' -and $script:GTCs2XhPalette.ContainsKey($key)) { return $script:GTCs2XhPalette[$key] }
    return @([int]$Crosshair.r, [int]$Crosshair.g, [int]$Crosshair.b)
}

function Get-GTCs2XhSlug {
    <# A crosshair's name, reduced to something alias will accept. #>
    param([AllowEmptyString()][string]$Name)
    $t = ([string]$Name).Trim().ToLowerInvariant() -replace '[^a-z0-9]+', '_'
    $t = $t.Trim('_')
    if (-not $t) { return 'xh' }
    return $t
}

function Get-GTCs2XhCvarLine {
    <# Every cvar for one crosshair, in the order CS2's own config lists them. #>
    param([Parameter(Mandatory)][hashtable]$C)

    $on = { param($b) if ($b) { 'true' } else { 'false' } }
    $n = { param($v) Format-GTCs2Num $v }

    return (@(
            'cl_crosshairstyle ' + $C.style
            'cl_crosshairsize ' + (& $n $C.size)
            'cl_crosshairthickness ' + (& $n $C.thickness)
            'cl_crosshairgap ' + (& $n $C.gap)
            'cl_fixedcrosshairgap ' + (& $n $C.fixedgap)
            'cl_crosshairdot ' + (& $on $C.dot)
            'cl_crosshair_t ' + (& $on $C.t)
            'cl_crosshairgap_useweaponvalue ' + (& $on $C.weapongap)
            'cl_crosshaircolor ' + $C.color
            'cl_crosshaircolor_r ' + (& $n $C.r)
            'cl_crosshaircolor_g ' + (& $n $C.g)
            'cl_crosshaircolor_b ' + (& $n $C.b)
            'cl_crosshairusealpha ' + (& $on $C.usealpha)
            'cl_crosshairalpha ' + (& $n $C.alpha)
            'cl_crosshair_drawoutline ' + (& $on $C.outline)
            'cl_crosshair_outlinethickness ' + (& $n $C.outlinethickness)
            'cl_crosshair_dynamic_splitdist ' + (& $n $C.splitdist)
            'cl_crosshair_dynamic_splitalpha_innermod ' + (& $n $C.innermod)
            'cl_crosshair_dynamic_splitalpha_outermod ' + (& $n $C.outermod)
            'cl_crosshair_dynamic_maxdist_splitratio ' + (& $n $C.splitratio)
            'cl_crosshair_recoil ' + (& $on $C.recoil)
            'cl_crosshair_sniper_width ' + (& $n $C.sniperwidth)
            'cl_crosshair_friendly_warning ' + $C.friendlywarning
        ) -join '; ')
}

# The banner the workshop writes under, and the marker that lets a rewrite
# find its own block again without disturbing anything around it.
$script:GTCs2XhBanner = '// ---------- Crosshairs (GameTune) ----------'
$script:GTCs2XhEndBanner = '// ---------- end crosshairs ----------'

function Get-GTCs2XhCfgLines {
    <#
        The block that goes into autoexec.cfg. One alias and one bind per
        crosshair, aliases first so every name exists before anything binds
        to it.

        A crosshair that carries a share code writes the code, because that
        is exact and needs no decoder to be right. One built here writes its
        cvars, which is what a hand-written config does anyway.
    #>
    param([array]$Crosshairs)

    $list = @($Crosshairs | Where-Object { $_ -and $_.Key })
    if ($list.Count -eq 0) { return @() }

    $lines = @($script:GTCs2XhBanner)
    foreach ($x in $list) {
        $body = if ($x.Code) { 'apply_crosshair_code ' + $x.Code } else { Get-GTCs2XhCvarLine -C $x.C }
        $label = if ($x.Name) { $x.Name } else { 'crosshair' }
        $lines += 'alias xh_' + (Get-GTCs2XhSlug $x.Name) + ' "' + $body + '; echo ' + $label + '"'
    }
    $lines += ''
    foreach ($x in $list) {
        $lines += 'bind "' + $x.Key + '" "xh_' + (Get-GTCs2XhSlug $x.Name) + '"'
    }
    $lines += $script:GTCs2XhEndBanner
    return $lines
}

<#
    Cvar name back to the field it sets, for reading a block this app wrote
    back off disk. Built by hand rather than derived from GTCs2XhFields
    because the colour is one field on the page and four cvars in the file.
#>
$script:GTCs2XhCvarMap = @{
    'cl_crosshairstyle'                        = @{ K = 'style'; T = 'str' }
    'cl_crosshairsize'                         = @{ K = 'size'; T = 'num' }
    'cl_crosshairthickness'                    = @{ K = 'thickness'; T = 'num' }
    'cl_crosshairgap'                          = @{ K = 'gap'; T = 'num' }
    'cl_fixedcrosshairgap'                     = @{ K = 'fixedgap'; T = 'num' }
    'cl_crosshairdot'                          = @{ K = 'dot'; T = 'bool' }
    'cl_crosshair_t'                           = @{ K = 't'; T = 'bool' }
    'cl_crosshairgap_useweaponvalue'           = @{ K = 'weapongap'; T = 'bool' }
    'cl_crosshaircolor'                        = @{ K = 'color'; T = 'str' }
    'cl_crosshaircolor_r'                      = @{ K = 'r'; T = 'num' }
    'cl_crosshaircolor_g'                      = @{ K = 'g'; T = 'num' }
    'cl_crosshaircolor_b'                      = @{ K = 'b'; T = 'num' }
    'cl_crosshairusealpha'                     = @{ K = 'usealpha'; T = 'bool' }
    'cl_crosshairalpha'                        = @{ K = 'alpha'; T = 'num' }
    'cl_crosshair_drawoutline'                 = @{ K = 'outline'; T = 'bool' }
    'cl_crosshair_outlinethickness'            = @{ K = 'outlinethickness'; T = 'num' }
    'cl_crosshair_dynamic_splitdist'           = @{ K = 'splitdist'; T = 'num' }
    'cl_crosshair_dynamic_splitalpha_innermod' = @{ K = 'innermod'; T = 'num' }
    'cl_crosshair_dynamic_splitalpha_outermod' = @{ K = 'outermod'; T = 'num' }
    'cl_crosshair_dynamic_maxdist_splitratio'  = @{ K = 'splitratio'; T = 'num' }
    'cl_crosshair_recoil'                      = @{ K = 'recoil'; T = 'bool' }
    'cl_crosshair_sniper_width'                = @{ K = 'sniperwidth'; T = 'num' }
    'cl_crosshair_friendly_warning'            = @{ K = 'friendlywarning'; T = 'str' }
}

function Get-GTCs2XhFromCfg {
    <#
        Reads a crosshair block back out of an autoexec.cfg, so the list on
        the page survives closing the app rather than looking empty next to
        a file that is already full of binds.

        Only the block between this app's own two banners is read. A
        hand-written alias somewhere else in the file is left alone: it is
        not ours to interpret, and guessing at it would let a rewrite eat it.
    #>
    param([AllowEmptyString()][string]$Text)

    $out = @()
    if (-not $Text) { return $out }

    $rx = [regex]::new('(?m)^' + [regex]::Escape($script:GTCs2XhBanner) + '(?<body>.*?)^' +
        [regex]::Escape($script:GTCs2XhEndBanner), [System.Text.RegularExpressions.RegexOptions]::Singleline)
    $m = $rx.Match($Text)
    if (-not $m.Success) { return $out }
    $body = $m.Groups['body'].Value

    $keys = @{}
    foreach ($bm in [regex]::Matches($body, '(?m)^bind[ \t]+"(?<key>[^"]+)"[ \t]+"xh_(?<slug>[^"]+)"[ \t]*(?=\r?$)')) {
        $keys[$bm.Groups['slug'].Value] = $bm.Groups['key'].Value
    }

    foreach ($am in [regex]::Matches($body, '(?m)^alias[ \t]+xh_(?<slug>\S+)[ \t]+"(?<body>[^"]*)"[ \t]*(?=\r?$)')) {
        $slug = $am.Groups['slug'].Value
        $inner = $am.Groups['body'].Value

        $name = $slug
        $em = [regex]::Match($inner, '[ \t]*;[ \t]*echo[ \t]+(?<n>[^;]*)$')
        if ($em.Success) {
            $name = $em.Groups['n'].Value.Trim()
            $inner = $inner.Substring(0, $em.Index)
        }

        $c = New-GTCs2Crosshair
        $code = ''
        $cm = [regex]::Match($inner, '(?i)apply_crosshair_code[ \t]+(?<c>\S+)')
        if ($cm.Success) {
            $code = $cm.Groups['c'].Value
            [void](Set-GTCs2XhFromCode -Crosshair $c -Code $code)
        } else {
            foreach ($part in ($inner -split ';')) {
                $pm = [regex]::Match($part.Trim(), '^(?<k>[A-Za-z_][A-Za-z0-9_]*)[ \t]+(?<v>\S+)$')
                if (-not $pm.Success) { continue }
                $map = $script:GTCs2XhCvarMap[$pm.Groups['k'].Value]
                if (-not $map) { continue }
                $v = $pm.Groups['v'].Value
                switch ($map.T) {
                    'bool' { $c[$map.K] = ($v -eq 'true' -or $v -eq '1') }
                    'num' {
                        $d = 0.0
                        if ([double]::TryParse($v, [System.Globalization.NumberStyles]::Float,
                                [cultureinfo]::InvariantCulture, [ref]$d)) { $c[$map.K] = $d }
                    }
                    default { $c[$map.K] = $v }
                }
            }
        }

        $key = ''
        if ($keys.ContainsKey($slug)) { $key = $keys[$slug] }
        $out += @{ Name = $name; Key = $key; Code = $code; C = $c }
    }
    return $out
}

function Set-GTCs2XhBlock {
    <#
        Puts the crosshair block into a cfg, replacing the one already there.

        The block is delimited by its own two banners, so a rewrite touches
        nothing else in the file: every hand-written line above and below it
        comes back byte identical. A file that has never had a block gets
        one appended rather than having it forced into someone else's
        section.
    #>
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [array]$Crosshairs
    )

    $nl = Get-GTNewline $Text
    $block = (Get-GTCs2XhCfgLines -Crosshairs $Crosshairs) -join $nl

    $sl = [System.Text.RegularExpressions.RegexOptions]::Singleline
    $rx = [regex]::new('(?m)^' + [regex]::Escape($script:GTCs2XhBanner) + '.*?^' +
        [regex]::Escape($script:GTCs2XhEndBanner) + '[ \t]*(?=\r?$)', $sl)

    if ($rx.IsMatch($Text)) {
        if (-not $block) {
            <#
                The last crosshair was deleted, so the block goes with it,
                and so does exactly the one newline the insert added. One,
                not "as many as are there": eating every blank line in front
                of it would quietly reflow the end of someone's config, and
                deleting a crosshair would not leave the file it started in.
            #>
            $gone = [regex]::new('(?m)(?:\r?\n)?^' + [regex]::Escape($script:GTCs2XhBanner) + '.*?^' +
                [regex]::Escape($script:GTCs2XhEndBanner) + '[ \t]*\r?\n?', $sl)
            return $gone.Replace($Text, '', 1)
        }
        # An evaluator, not a replacement string: $ in a crosshair name is a
        # substitution in one and a dollar sign in the other.
        return $rx.Replace($Text, { param($m) $block }, 1)
    }
    if (-not $block) { return $Text }

    # Exactly one newline in front, so removing exactly one puts the file
    # back the way it was found. A file already ending in a newline gets a
    # blank line out of it; one that does not simply gets terminated.
    $sep = $(if ($Text) { $nl } else { '' })
    return $Text + $sep + $block + $nl
}
