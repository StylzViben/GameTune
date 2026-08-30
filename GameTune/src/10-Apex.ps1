#requires -Version 5.1
<#
    GameTune - Apex Legends module.

    Three files matter and each behaves differently:

      autoexec.cfg    ours. Hand-authored, comment-aligned, executed at
                      load. Never reformatted, only single values swapped.
      videoconfig.txt the game's. Rewritten wholesale on every exit, so
                      changes only stick if the file is locked read-only.
      settings.cfg    the game's. Holds binds, mouse, audio, and the
                      Reflex / Anti-Lag cvars. Also rewritten on exit.

    The Reflex cvar names below were read out of a real settings.cfg, not
    taken from a community list.
#>

$script:GTApexAppId = '1172470'
$script:GTApexExe = 'r5apex_dx12.exe'
$script:GTApexExeFallback = 'r5apex.exe'
$script:GTApexProcesses = @('r5apex_dx12', 'r5apex', 'EasyAntiCheat_launcher')

$script:GTApexRepo = 'StylzViben/Apex-legends-optmizer'
$script:GTApexAsset = 'autoexec.cfg'

# --- video preset ---------------------------------------------------------
# 'keep' means the optimiser must not touch it: it is either the user's
# own choice (resolution, VRAM, display mode) or the game's bookkeeping.
$script:GTApexPreset = @(
    @{ K = 'setting.cl_gib_allow'; V = '0' }
    @{ K = 'setting.cl_particle_fallback_base'; V = '3' }
    @{ K = 'setting.cl_particle_fallback_multiplier'; V = '2' }
    @{ K = 'setting.cl_ragdoll_maxcount'; V = '0' }
    @{ K = 'setting.cl_ragdoll_self_collision'; V = '0' }
    @{ K = 'setting.mat_forceaniso'; V = '1' }
    @{ K = 'setting.mat_mip_linear'; V = '0' }
    @{ K = 'setting.stream_memory'; V = '3000000'; Keep = $true }
    @{ K = 'setting.mat_picmip'; V = '0'; Keep = $true }
    @{ K = 'setting.particle_cpu_level'; V = '0' }
    @{ K = 'setting.r_createmodeldecals'; V = '0' }
    @{ K = 'setting.r_decals'; V = '0' }
    @{ K = 'setting.r_lod_switch_scale'; V = '0.400000' }
    @{ K = 'setting.shadow_enable'; V = '0' }
    @{ K = 'setting.shadow_depth_dimen_min'; V = '0' }
    @{ K = 'setting.shadow_depth_upres_factor_max'; V = '0' }
    @{ K = 'setting.shadow_maxdynamic'; V = '0' }
    @{ K = 'setting.dvs_enable'; V = '0' }
    @{ K = 'setting.dvs_gpuframetime_min'; V = '0' }
    @{ K = 'setting.dvs_gpuframetime_max'; V = '0' }
    @{ K = 'setting.sound_volume'; V = '1'; Keep = $true }
    @{ K = 'setting.last_display_width'; V = ''; Keep = $true }
    @{ K = 'setting.last_display_height'; V = ''; Keep = $true }
    @{ K = 'setting.nowindowborder'; V = '1'; Keep = $true }
    @{ K = 'setting.fullscreen'; V = '1'; Keep = $true }
    @{ K = 'setting.defaultres'; V = ''; Keep = $true }
    @{ K = 'setting.defaultresheight'; V = ''; Keep = $true }
    @{ K = 'setting.volumetric_lighting'; V = '0' }
    @{ K = 'setting.volumetric_fog'; V = '0' }
    @{ K = 'setting.mat_vsync_mode'; V = '0' }
    @{ K = 'setting.mat_backbuffer_count'; V = '1' }
    @{ K = 'setting.mat_antialias_mode'; V = '0' }
    @{ K = 'setting.csm_enabled'; V = '0' }
    @{ K = 'setting.csm_coverage'; V = '0' }
    @{ K = 'setting.csm_cascade_res'; V = '256' }
    @{ K = 'setting.fadeDistScale'; V = '0.500000' }
    @{ K = 'setting.new_shadow_settings'; V = '1' }
    @{ K = 'setting.dynamic_streaming_budget'; V = '0' }
    @{ K = 'setting.gamma'; V = '1.000000'; Keep = $true }
    @{ K = 'setting.configversion'; V = '10'; Keep = $true }
    @{ K = 'setting.map_detail_level'; V = '0' }
    @{ K = 'setting.ssao_quality'; V = '0' }
)

<#
    Plain-English names for videoconfig keys, with the values each one
    accepts. A key with no Opts is free text: Apex takes any number and
    the useful range is wider than a list would suggest.
    L = label, D = description, Opts = allowed values, Names = value labels.
#>
$script:GTApexOffOn = @{ '0' = 'Off'; '1' = 'On' }

$script:GTApexVideoMeta = @{
    'setting.csm_enabled'                    = @{ L = 'Sun shadows'; D = 'The most expensive single video setting in Apex.'; Opts = @('0', '1'); Names = $script:GTApexOffOn }
    'setting.csm_coverage'                   = @{ L = 'Sun shadow distance'; D = 'How far sun shadows are drawn.'; Opts = @('0', '1', '2'); Names = @{ '0' = 'Off'; '1' = 'Low'; '2' = 'High' } }
    'setting.csm_cascade_res'                = @{ L = 'Sun shadow resolution'; D = 'Sharpness of sun shadows.'; Opts = @('256', '512', '1024'); Names = @{ '256' = 'Low'; '512' = 'Medium'; '1024' = 'High' } }
    'setting.shadow_enable'                  = @{ L = 'Spot shadows'; D = 'Shadows cast by lights other than the sun.'; Opts = @('0', '1'); Names = $script:GTApexOffOn }
    'setting.shadow_maxdynamic'              = @{ L = 'Moving shadow count'; D = 'How many moving objects can cast a shadow.'; Opts = @('0', '1', '2', '4'); Names = @{ '0' = 'None' } }
    'setting.shadow_depth_dimen_min'         = @{ L = 'Shadow map floor'; D = 'Smallest shadow map Apex will use.' }
    'setting.shadow_depth_upres_factor_max'  = @{ L = 'Shadow map upscale'; D = 'How far shadow maps get upscaled.'; Opts = @('0', '1', '2'); Names = @{ '0' = 'None' } }
    'setting.new_shadow_settings'            = @{ L = 'New shadow pipeline'; D = 'The reworked shadow path. Leave on.'; Opts = @('0', '1'); Names = $script:GTApexOffOn }

    'setting.mat_antialias_mode'             = @{ L = 'Anti-aliasing'; D = 'TSAA softens distant players. Off is sharper and cheaper.'; Opts = @('0', '2'); Names = @{ '0' = 'Off'; '2' = 'TSAA' } }
    'setting.ssao_quality'                   = @{ L = 'Ambient occlusion'; D = 'Contact shadowing in corners and under objects.'; Opts = @('0', '1', '2'); Names = @{ '0' = 'Off'; '1' = 'Low'; '2' = 'High' } }
    'setting.volumetric_lighting'            = @{ L = 'Volumetric lighting'; D = 'God rays and visible light shafts.'; Opts = @('0', '1'); Names = $script:GTApexOffOn }
    'setting.volumetric_fog'                 = @{ L = 'Volumetric fog'; D = 'Thick fog volumes. Hides players and costs frames.'; Opts = @('0', '1'); Names = $script:GTApexOffOn }
    'setting.map_detail_level'               = @{ L = 'Map detail'; D = 'World clutter density.'; Opts = @('0', '1', '2'); Names = @{ '0' = 'Low'; '1' = 'Medium'; '2' = 'High' } }
    'setting.fadeDistScale'                  = @{ L = 'Prop fade distance'; D = 'How far small props stay visible. Lower is cheaper.' }
    'setting.r_lod_switch_scale'             = @{ L = 'Model detail distance'; D = 'How far away models drop to low detail.' }
    'setting.mat_forceaniso'                 = @{ L = 'Anisotropic filtering'; D = 'Texture sharpness at shallow viewing angles.'; Opts = @('1', '2', '4', '8', '16'); Names = @{ '1' = 'Bilinear'; '2' = '2x'; '4' = '4x'; '8' = '8x'; '16' = '16x' } }
    'setting.mat_mip_linear'                 = @{ L = 'Smooth texture blending'; D = 'Blends between texture detail levels instead of snapping.'; Opts = @('0', '1'); Names = $script:GTApexOffOn }

    'setting.cl_gib_allow'                   = @{ L = 'Gibs'; D = 'Body part debris on death.'; Opts = @('0', '1'); Names = $script:GTApexOffOn }
    'setting.cl_ragdoll_maxcount'            = @{ L = 'Ragdolls'; D = 'How many death physics bodies stay on screen.'; Opts = @('0', '1', '2', '4', '8'); Names = @{ '0' = 'None' } }
    'setting.cl_ragdoll_self_collision'      = @{ L = 'Ragdoll self-collision'; D = 'Limb on limb physics for dead players.'; Opts = @('0', '1'); Names = $script:GTApexOffOn }
    'setting.cl_particle_fallback_base'      = @{ L = 'Particle fallback distance'; D = 'Distance at which effects switch to cheap versions.'; Opts = @('0', '1', '2', '3') }
    'setting.cl_particle_fallback_multiplier' = @{ L = 'Particle fallback strength'; D = 'How aggressively effects go cheap. Higher swaps sooner.'; Opts = @('0', '1', '2', '3') }
    'setting.particle_cpu_level'             = @{ L = 'Particle CPU detail'; D = 'CPU side effect density.'; Opts = @('0', '1', '2'); Names = @{ '0' = 'Low'; '1' = 'Medium'; '2' = 'High' } }
    'setting.r_decals'                       = @{ L = 'Impact decals'; D = 'Bullet marks on walls and floors.'; Opts = @('0', '1'); Names = $script:GTApexOffOn }
    'setting.r_createmodeldecals'            = @{ L = 'Bullet holes on players'; D = 'Impact marks that stick to player models.'; Opts = @('0', '1'); Names = $script:GTApexOffOn }

    'setting.dvs_enable'                     = @{ L = 'Adaptive resolution'; D = 'Drops render resolution to hold a frame target. Blurry under pressure.'; Opts = @('0', '1'); Names = $script:GTApexOffOn }
    'setting.dvs_gpuframetime_min'           = @{ L = 'Adaptive resolution floor'; D = 'Frame time in microseconds before it scales down. 0 with the ceiling also at 0 turns it off outright.' }
    'setting.dvs_gpuframetime_max'           = @{ L = 'Adaptive resolution ceiling'; D = 'Frame time in microseconds before it scales back up. 0 with the floor also at 0 turns it off outright.' }
    'setting.mat_vsync_mode'                 = @{ L = 'V-Sync'; D = 'Adds a full frame of latency.'; Opts = @('0', '1', '2'); Names = @{ '0' = 'Off'; '1' = 'On'; '2' = 'Adaptive' } }
    'setting.mat_backbuffer_count'           = @{ L = 'Buffered frames'; D = '1 is no buffering. Fewer queued frames means less input delay.' }
    'setting.dynamic_streaming_budget'       = @{ L = 'Dynamic texture budget'; D = 'Lets Apex resize the texture budget mid match. Causes hitching.'; Opts = @('0', '1'); Names = $script:GTApexOffOn }
}

$script:GTApexVideoGroups = @(
    @{ Name = 'Shadows'; Keys = @('setting.csm_enabled', 'setting.csm_coverage', 'setting.csm_cascade_res',
            'setting.shadow_enable', 'setting.shadow_maxdynamic', 'setting.shadow_depth_dimen_min',
            'setting.shadow_depth_upres_factor_max', 'setting.new_shadow_settings') }
    @{ Name = 'Detail'; Keys = @('setting.mat_antialias_mode', 'setting.ssao_quality', 'setting.volumetric_lighting',
            'setting.volumetric_fog', 'setting.map_detail_level', 'setting.fadeDistScale',
            'setting.r_lod_switch_scale', 'setting.mat_forceaniso', 'setting.mat_mip_linear') }
    @{ Name = 'Effects'; Keys = @('setting.cl_gib_allow', 'setting.cl_ragdoll_maxcount', 'setting.cl_ragdoll_self_collision',
            'setting.cl_particle_fallback_base', 'setting.cl_particle_fallback_multiplier',
            'setting.particle_cpu_level', 'setting.r_decals', 'setting.r_createmodeldecals') }
    @{ Name = 'Latency and streaming'; Keys = @('setting.dvs_enable', 'setting.dvs_gpuframetime_min',
            'setting.dvs_gpuframetime_max', 'setting.mat_vsync_mode', 'setting.mat_backbuffer_count',
            'setting.dynamic_streaming_budget') }
)

<#
    Plain-English names and allowed values for autoexec cvars. Drives the
    settings editor on the Autoexec tab and the Gameplay tab. A key with
    no Opts is free text.
#>
$script:GTB01 = @('0', '1')

$script:GTApexCfgMeta = @{
    fps_max                                    = @{ L = 'Frame rate cap'; Opts = @('0', '60', '144', '190', '240', '250', '300'); Names = @{ '0' = 'Unlimited' } }
    ssao_enabled                               = @{ L = 'Ambient occlusion'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    ssao_blur                                  = @{ L = 'Ambient occlusion blur'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    r_volumetric_lighting_enabled              = @{ L = 'Volumetric lighting'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    mat_hide_sun_in_last_cascade               = @{ L = 'Skip furthest sun cascade'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    mat_filterlightmaps                        = @{ L = 'Lightmap filtering'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    noise_filter_scale                         = @{ L = 'Film grain'; Opts = @('0', '0.5', '1'); Names = @{ '0' = 'Off'; '0.5' = 'Half'; '1' = 'Full' } }
    mat_mip_linear                             = @{ L = 'Smooth texture blending'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    mat_forceaniso                             = @{ L = 'Anisotropic filtering'; Opts = @('1', '2', '4', '8', '16'); Names = @{ '1' = 'Bilinear'; '2' = '2x'; '4' = '4x'; '8' = '8x'; '16' = '16x' } }
    stream_drop_unused                         = @{ L = 'Drop unused textures'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    stream_cache_preload_from_rpak             = @{ L = 'Preload texture cache'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    r_jiggle_bones                             = @{ L = 'Jiggle physics'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    viewmodel_selfshadow                       = @{ L = 'Gun shadow'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    r_WaterDrawRefraction                      = @{ L = 'Water refraction'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    shadow_maxdynamic                          = @{ L = 'Moving shadow count'; Opts = @('0', '1', '2', '4'); Names = @{ '0' = 'None' } }
    cl_gib_allow                               = @{ L = 'Gibs'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    func_break_max_pieces                      = @{ L = 'Breakable debris'; Opts = @('0', '2', '4', '8'); Names = @{ '0' = 'None' } }
    cl_ragdoll_maxcount                        = @{ L = 'Ragdolls'; Opts = @('0', '1', '2', '4', '8'); Names = @{ '0' = 'None' } }
    cl_ragdoll_self_collision                  = @{ L = 'Ragdoll self-collision'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    cl_always_ragdoll_radius                   = @{ L = 'Forced nearby ragdolls'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    cl_ragdoll_force_fade_time                 = @{ L = 'Ragdoll fade time'; Opts = @('0', '1', '2', '5'); Names = @{ '0' = 'Instant' } }
    cl_particle_fallback_base                  = @{ L = 'Particle fallback distance'; Opts = @('0', '1', '2', '3') }
    cl_particle_fallback_multiplier            = @{ L = 'Particle fallback strength'; Opts = @('0', '1', '2', '3') }
    cl_fasttempentcollision                    = @{ L = 'Effect collision interval'; Opts = @('0', '5', '10', '20'); Names = @{ '0' = 'Every frame' } }
    cl_anim_face_dist                          = @{ L = 'Facial animation distance'; Opts = @('0', '50', '100'); Names = @{ '0' = 'Off' } }
    r_decals                                   = @{ L = 'Impact decals'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    r_createmodeldecals                        = @{ L = 'Bullet holes on players'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    r_modeldecal_maxtotal                      = @{ L = 'Max model decals'; Opts = @('0', '16', '32', '64'); Names = @{ '0' = 'None' } }
    r_deferred_decals                          = @{ L = 'Deferred decals'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    projectile_faketrails                      = @{ L = 'Fake projectile trails'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    projectile_filltrails                      = @{ L = 'Trail gap fill'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    cl_ejectbrass                              = @{ L = 'Shell casings'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    cl_show_splashes                           = @{ L = 'Water splashes'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    mat_depthfeather_enable                    = @{ L = 'Depth feathering'; Opts = $script:GTB01; Names = $script:GTApexOffOn }

    cl_fovScale                                = @{ L = 'Field of view'; Opts = @('1.0', '1.24', '1.42', '1.55', '1.7'); Names = @{ '1.0' = '70'; '1.24' = '90'; '1.42' = '100'; '1.55' = '110'; '1.7' = '120' }; Game = $true }
    fov_disableAbilityScaling                  = @{ L = 'Disable ability FOV scaling'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    player_setting_autosprint                  = @{ L = 'Auto sprint'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    sprint_view_shake_style                    = @{ L = 'Sprint view shake'; Opts = $script:GTB01; Names = @{ '0' = 'On'; '1' = 'Off' }; Game = $true }
    player_setting_damage_closes_deathbox_menu = @{ L = 'Damage closes inventory'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    weapon_setting_autocycle_on_empty          = @{ L = 'Auto weapon swap'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    hud_setting_adsDof                         = @{ L = 'Depth of field in ADS'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    hud_setting_showHopUpPopUp                 = @{ L = 'Hop up popups'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    hud_setting_showButtonHints                = @{ L = 'Button hints'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    hud_setting_showTips                       = @{ L = 'Tips'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    hud_setting_showMedals                     = @{ L = 'Medals'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    hud_setting_showLevelUp                    = @{ L = 'Level up banner'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    hud_setting_showWeaponFlyouts              = @{ L = 'Weapon flyouts'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    hud_setting_damageIndicatorStyle           = @{ L = 'Hit marker'; Opts = @('0', '1', '2'); Names = @{ '0' = 'Off'; '1' = 'X'; '2' = 'X + shield' }; Game = $true }
    hud_setting_damageTextStyle                = @{ L = 'Damage numbers'; Opts = @('0', '1', '2'); Names = @{ '0' = 'Off'; '1' = 'Stacking'; '2' = 'Floating' }; Game = $true }
    hud_setting_pingDoubleTapEnemy             = @{ L = 'Double tap enemy ping'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    damage_indicator_style_pilot               = @{ L = 'Damage direction arrows'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    cl_deathhints_enabled                      = @{ L = 'Death hints'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    net_netGraph2                              = @{ L = 'Performance overlay'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    m_acceleration                             = @{ L = 'Mouse acceleration'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    in_usekeyboardsampletime                   = @{ L = 'Keystroke smoothing'; Opts = $script:GTB01; Names = $script:GTApexOffOn; Game = $true }
    sidearmSwapSelectCooldown                  = @{ L = 'Sidearm swap cooldown'; Opts = @('0', '0.2', '0.5'); Names = @{ '0' = 'None' }; Game = $true }
    ordnanceSwapSelectCooldown                 = @{ L = 'Grenade swap cooldown'; Opts = @('0', '0.2', '0.5'); Names = @{ '0' = 'None' }; Game = $true }

    sound_without_focus                        = @{ L = 'Audio when alt tabbed'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    sound_volume_music_game                    = @{ L = 'In-match music'; Opts = @('0', '0.5', '1'); Names = @{ '0' = 'Off'; '0.5' = 'Half'; '1' = 'Full' } }
    sound_volume_music_lobby                   = @{ L = 'Lobby music'; Opts = @('0', '0.5', '1'); Names = @{ '0' = 'Off'; '0.5' = 'Half'; '1' = 'Full' } }
    chroma_enable                              = @{ L = 'RGB lighting hooks'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
    projectile_predictionErrorCorrectTime      = @{ L = 'Desync correction time'; Opts = @('0.1', '0.3', '0.5') }
    cl_matchmaking_timeout                     = @{ L = 'Connect retry window'; Opts = @('30', '100', '200') }
    cl_ranked_reconnect_timeout                = @{ L = 'Ranked reconnect window'; Opts = @('60', '150', '300') }
    origin_presense_updateRate                 = @{ L = 'EA presence update rate'; Opts = @('5', '20', '60') }
    cl_comms_filter                            = @{ L = 'Comms filter'; Opts = @('-1', '0', '1'); Names = @{ '-1' = 'Everyone'; '0' = 'Friends'; '1' = 'Off' } }
    pin_opt_in                                 = @{ L = 'EA telemetry'; Opts = $script:GTB01; Names = $script:GTApexOffOn }
}

<#
    The Gameplay tab's curated list, in display order.
    Type: toggle (On = the value that means "on"), pill, or fov.
    Def is Apex's own default, shown so a change is always reversible.
#>
$script:GTApexGameplayCards = @(
    @{ Sec = 'Field of view'; Key = 'cl_fovScale'; L = 'FOV scale'; Type = 'fov'; Def = '1.0'
        D = '1.0 is 70 FOV, 1.7 is 120. Bound to key 9 so you can re-apply it in the lobby.' }
    @{ Sec = 'Field of view'; Key = 'fov_disableAbilityScaling'; L = 'Ability FOV scaling'; Type = 'toggle'; On = '0'; Def = '0'
        D = 'Zooms the view when abilities fire.' }

    @{ Sec = 'Movement'; Key = 'player_setting_autosprint'; L = 'Auto sprint'; Type = 'toggle'; On = '1'; Def = '0'
        D = 'Sprint without holding the key.' }
    @{ Sec = 'Movement'; Key = 'sprint_view_shake_style'; L = 'Sprint view shake'; Type = 'toggle'; On = '0'; Def = '0'
        D = 'Camera bob while sprinting.' }
    @{ Sec = 'Movement'; Key = 'player_setting_holdtosprint'; L = 'Hold to sprint'; Type = 'toggle'; On = '1'; Def = '0'
        D = 'Sprint only while the key is held.' }
    @{ Sec = 'Movement'; Key = 'player_setting_stickysprintforward'; L = 'Sticky sprint'; Type = 'toggle'; On = '1'; Def = '0'
        D = 'Keeps sprinting when you let go of forward.' }
    @{ Sec = 'Movement'; Key = 'mantle_boost_input_setting'; L = 'Mantle boost'; Type = 'toggle'; On = '1'; Def = '0'
        D = 'Extra boost coming over a ledge.' }
    @{ Sec = 'Movement'; Key = 'toggle_on_jump_to_deactivate'; L = 'Jump cancels toggles'; Type = 'toggle'; On = '1'; Def = '0'
        D = 'Jumping drops crouch and ADS toggles.' }

    @{ Sec = 'Mouse'; Key = 'm_acceleration'; L = 'Mouse acceleration'; Type = 'toggle'; On = '1'; Def = '1'
        D = 'Off is required for consistent aim.' }
    @{ Sec = 'Mouse'; Key = 'm_invert_pitch'; L = 'Invert vertical look'; Type = 'toggle'; On = '1'; Def = '0'
        D = 'Flips up and down.' }
    @{ Sec = 'Mouse'; Key = 'in_usekeyboardsampletime'; L = 'Keystroke smoothing'; Type = 'toggle'; On = '1'; Def = '1'
        D = 'Cannot be confirmed outside the console.' }

    @{ Sec = 'HUD'; Key = 'hud_setting_damageTextStyle'; L = 'Damage numbers'; Type = 'pill'; Def = '2'
        Opts = @('0', '1', '2'); Names = @{ '0' = 'Off'; '1' = 'Stacking'; '2' = 'Floating' }
        D = 'Stacking numbers read faster than floating ones.' }
    @{ Sec = 'HUD'; Key = 'hud_setting_damageIndicatorStyle'; L = 'Hit marker'; Type = 'pill'; Def = '2'
        Opts = @('0', '1', '2'); Names = @{ '0' = 'Off'; '1' = 'X'; '2' = 'X + shield' }
        D = 'X only, or X plus a shield break indicator.' }
    @{ Sec = 'HUD'; Key = 'damage_indicator_style_pilot'; L = 'Damage direction arrows'; Type = 'toggle'; On = '1'; Def = '1'
        D = 'Shows where incoming fire came from.' }
    @{ Sec = 'HUD'; Key = 'net_netGraph2'; L = 'Performance overlay'; Type = 'toggle'; On = '1'; Def = '0'
        D = 'Frame time and latency readout in the corner.' }
    @{ Sec = 'HUD'; Key = 'hud_setting_pingDoubleTapEnemy'; L = 'Double tap enemy ping'; Type = 'toggle'; On = '1'; Def = '0'
        D = 'Second tap escalates a ping to an enemy callout.' }
    @{ Sec = 'HUD'; Key = 'hud_setting_adsDof'; L = 'Depth of field in ADS'; Type = 'toggle'; On = '1'; Def = '1'
        D = 'Blurs the background while aiming.' }

    @{ Sec = 'Combat readouts'; Key = 'hud_setting_showEnemyHealthBar'; L = 'Enemy health bars'; Type = 'toggle'; On = '1'; Def = '1'
        D = 'Shows remaining health on a target you are hitting.' }
    @{ Sec = 'Combat readouts'; Key = 'hud_setting_showEnemyHighlight'; L = 'Enemy highlight'; Type = 'toggle'; On = '1'; Def = '1'
        D = 'Outlines enemies you are looking at.' }
    @{ Sec = 'Combat readouts'; Key = 'hud_setting_showObituary'; L = 'Kill feed'; Type = 'toggle'; On = '1'; Def = '1'
        D = 'Running list of kills in the corner.' }
    @{ Sec = 'Combat readouts'; Key = 'hud_setting_showOffscreenPortrait'; L = 'Offscreen teammates'; Type = 'toggle'; On = '1'; Def = '1'
        D = 'Portraits at the screen edge for teammates out of view.' }
    @{ Sec = 'Combat readouts'; Key = 'hud_setting_compactOverHeadNames'; L = 'Compact teammate names'; Type = 'toggle'; On = '1'; Def = '0'
        D = 'Smaller name plates over squadmates.' }
    @{ Sec = 'Combat readouts'; Key = 'hud_setting_minimapRotate'; L = 'Rotating minimap'; Type = 'toggle'; On = '1'; Def = '0'
        D = 'Minimap turns with you instead of staying north up.' }
    @{ Sec = 'Combat readouts'; Key = 'player_setting_lowammo_setting'; L = 'Low ammo warning'; Type = 'pill'; Def = '2'
        Opts = @('0', '1', '2'); Names = @{ '0' = 'Off'; '1' = 'Subtle'; '2' = 'Full' }
        D = 'How loudly the HUD warns you that the mag is nearly empty.' }

    @{ Sec = 'HUD clutter'; Key = 'hud_setting_showTips'; L = 'Tips'; Type = 'toggle'; On = '1'; Def = '1'; D = 'Loading and match tips.' }
    @{ Sec = 'HUD clutter'; Key = 'hud_setting_showMedals'; L = 'Medals'; Type = 'toggle'; On = '1'; Def = '1'; D = 'Mid match medal popups.' }
    @{ Sec = 'HUD clutter'; Key = 'hud_setting_showLevelUp'; L = 'Level up banner'; Type = 'toggle'; On = '1'; Def = '1'; D = 'Covers the screen on level up.' }
    @{ Sec = 'HUD clutter'; Key = 'hud_setting_showWeaponFlyouts'; L = 'Weapon flyouts'; Type = 'toggle'; On = '1'; Def = '1'; D = 'Pickup cards on the right.' }
    @{ Sec = 'HUD clutter'; Key = 'hud_setting_showButtonHints'; L = 'Button hints'; Type = 'toggle'; On = '1'; Def = '1'; D = 'Prompt text on interactables.' }
    @{ Sec = 'HUD clutter'; Key = 'hud_setting_showHopUpPopUp'; L = 'Hop up popups'; Type = 'toggle'; On = '1'; Def = '1'; D = 'Attachment pickup cards.' }
    @{ Sec = 'HUD clutter'; Key = 'cl_deathhints_enabled'; L = 'Death hints'; Type = 'toggle'; On = '1'; Def = '1'; D = 'Advice text on the death screen.' }

    @{ Sec = 'Inventory'; Key = 'player_setting_damage_closes_deathbox_menu'; L = 'Damage closes inventory'; Type = 'toggle'; On = '1'; Def = '1'
        D = 'Kicks you out of a deathbox when shot.' }
    @{ Sec = 'Inventory'; Key = 'weapon_setting_autocycle_on_empty'; L = 'Auto weapon swap'; Type = 'toggle'; On = '1'; Def = '1'
        D = 'Swaps guns when the mag runs dry.' }
    @{ Sec = 'Inventory'; Key = 'sidearmSwapSelectCooldown'; L = 'Sidearm swap cooldown'; Type = 'toggle'; On = '1'; Def = '1'
        D = 'Faster weapon swap. Cannot be confirmed outside the console.' }

    @{ Sec = 'Audio'; Key = 'sound_without_focus'; L = 'Audio when alt tabbed'; Type = 'toggle'; On = '1'; Def = '0'
        D = 'Keeps footsteps audible while you are in another window.' }
    @{ Sec = 'Audio'; Key = 'sound_volume_music_game'; L = 'In-match music'; Type = 'toggle'; On = '1'; Def = '1'
        D = 'Music masks footstep and ability audio.' }
    @{ Sec = 'Audio'; Key = 'sound_volume_music_lobby'; L = 'Lobby music'; Type = 'toggle'; On = '1'; Def = '1'; D = 'Menu music only.' }

    @{ Sec = 'Network'; Key = 'projectile_predictionErrorCorrectTime'; L = 'Desync correction time'; Type = 'pill'; Def = '0.5'
        Opts = @('0.1', '0.3', '0.5'); D = 'How long Apex takes to reconcile a mispredicted projectile.' }
    @{ Sec = 'Network'; Key = 'cl_comms_filter'; L = 'Comms filter'; Type = 'pill'; Def = '0'
        Opts = @('-1', '0', '1'); Names = @{ '-1' = 'Everyone'; '0' = 'Friends'; '1' = 'Off' }
        D = 'Who can reach you by voice and text.' }
    @{ Sec = 'Network'; Key = 'cl_matchmaking_timeout'; L = 'Connect retry window'; Type = 'pill'; Def = '30'
        Opts = @('30', '100', '200'); D = 'Seconds Apex keeps retrying a match connection.' }

    @{ Sec = 'Social'; Key = 'voice_enabled'; L = 'Voice chat'; Type = 'toggle'; On = '1'; Def = '1'; D = 'Squad voice comms.' }
    @{ Sec = 'Social'; Key = 'hudchat_visibility'; L = 'Text chat'; Type = 'pill'; Def = '1'
        Opts = @('0', '1', '2'); Names = @{ '0' = 'Hidden'; '1' = 'Fading'; '2' = 'Always' }
        D = 'How much of the chat box stays on screen.' }
    @{ Sec = 'Social'; Key = 'CrossPlay_user_optin'; L = 'Crossplay'; Type = 'toggle'; On = '1'; Def = '1'
        D = 'Matches you with console players.' }
    @{ Sec = 'Social'; Key = 'hud_setting_streamerMode'; L = 'Streamer mode'; Type = 'toggle'; On = '1'; Def = '0'
        D = 'Hides names that could dox you on stream.' }
    @{ Sec = 'Social'; Key = 'hud_setting_anonymousMode'; L = 'Anonymous mode'; Type = 'toggle'; On = '1'; Def = '0'
        D = 'Hides your own name from other players.' }

    @{ Sec = 'Privacy'; Key = 'pin_opt_in'; L = 'EA telemetry'; Type = 'toggle'; On = '1'; Def = '1'
        D = 'Opts out of EA gameplay telemetry.' }
    @{ Sec = 'Privacy'; Key = 'chroma_enable'; L = 'RGB lighting hooks'; Type = 'toggle'; On = '1'; Def = '1'
        D = 'Razer Chroma integration. Loads a vendor DLL at startup.' }
)

function Get-GTApexBinds {
    <#
        The key bindings a config sets, so someone installing it can be told
        what it will take over rather than discovering it mid match.
    #>
    param([Parameter(Mandatory)][AllowEmptyString()][string]$CfgText)

    $out = New-Object System.Collections.ArrayList
    if (-not $CfgText) { return $out }

    foreach ($line in ($CfgText -split "\r?\n")) {
        $m = [regex]::Match($line,
            '^[ \t]*bind\w*[ \t]+"(?<key>[^"]*)"[ \t]+"(?<action>[^"]*)"[^\r\n]*?(?://[ \t]*(?<cmt>[^\r\n]*))?$')
        if (-not $m.Success) { continue }
        [void]$out.Add([pscustomobject]@{
                Key    = $m.Groups['key'].Value
                Action = $m.Groups['action'].Value
                Note   = $m.Groups['cmt'].Value.Trim()
            })
    }
    return $out
}

function Get-GTApexCfgLabel {
    param([Parameter(Mandatory)][string]$Key)
    if ($script:GTApexCfgMeta.ContainsKey($Key)) { return $script:GTApexCfgMeta[$Key].L }
    return $Key
}

function Get-GTApexConflicts {
    <#
        Settings that exist in both autoexec.cfg and videoconfig.txt with
        different values. autoexec runs after the video config is loaded,
        so it is the one that actually takes effect; a mismatch means the
        video tab is showing a value the game will not use.
    #>
    param(
        [Parameter(Mandatory)]$Table,
        [Parameter(Mandatory)][AllowEmptyString()][string]$CfgText
    )

    $out = New-Object System.Collections.ArrayList
    foreach ($k in @($Table.Keys)) {
        $bare = $k -replace '^setting\.', ''
        $inCfg = Get-GTCvar -Text $CfgText -Key $bare
        if ($null -eq $inCfg) { continue }
        if ($inCfg -eq $Table[$k]) { continue }
        [void]$out.Add([pscustomobject]@{
                Key   = $k
                Bare  = $bare
                Video = $Table[$k]
                Cfg   = $inCfg
                Label = if ($script:GTApexVideoMeta.ContainsKey($k)) { $script:GTApexVideoMeta[$k].L } else { $bare }
            })
    }
    return $out
}

$script:GTApexVram = @(
    @{ V = '0'; L = 'Potato' }
    @{ V = '160000'; L = '2 GB' }
    @{ V = '1000000'; L = '4 GB' }
    @{ V = '2000000'; L = '6 GB' }
    @{ V = '3000000'; L = '8 GB' }
)

# Reflex / Anti-Lag. Verified against a game-written settings.cfg.
$script:GTApexLatency = @{
    NVIDIA = @{
        File    = 'settings'
        Keys    = @('gfx_nvnUseLowLatency', 'gfx_nvnUseLowLatencyBoost')
        Label   = 'NVIDIA Reflex'
        Options = @(
            @{ V = '0'; L = 'Off'; Set = @('0', '0'); Hint = '' }
            @{ V = '1'; L = 'On'; Set = @('1', '0'); Hint = 'For a CPU bottleneck' }
            @{ V = '2'; L = 'On + Boost'; Set = @('1', '1'); Hint = 'For a GPU bottleneck' }
        )
    }
    AMD    = @{
        File    = 'settings'
        Keys    = @('gfx_amdUseLowLatency')
        Label   = 'AMD Anti-Lag'
        Options = @(
            @{ V = '0'; L = 'Off'; Set = @('0'); Hint = '' }
            @{ V = '1'; L = 'On'; Set = @('1'); Hint = 'Lowers queued frame latency' }
        )
    }
}

$script:GTApexLaunch = @(
    @{ Id = 'novid'; Flag = '-novid'; Label = 'Skip intro videos'; Desc = 'Boots straight to the menu.'; On = $true }
    @{ Id = 'dev'; Flag = '-dev'; Label = 'Developer mode'; Desc = 'Skips some startup checks.'; On = $true }
    @{ Id = 'preload'; Flag = '-preload'; Label = 'Preload on launch'; Desc = 'Loads assets before the menu appears.'; On = $true }
    @{ Id = 'forcepreload'; Flag = '+cl_forcepreload 1'; Label = 'Force asset preload'; Desc = 'Loads assets up front instead of mid match.'; On = $true }
    @{ Id = 'fs'; Flag = '-fullscreen'; Label = 'Force fullscreen'; Desc = 'Ignores the saved window mode.'; On = $true }
    @{ Id = 'queue'; Flag = '+mat_queue_mode 2'; Label = 'Multicore rendering'; Desc = 'Forces the threaded renderer.'; On = $true }
    @{ Id = 'exec'; Flag = '+exec autoexec'; Label = 'Load autoexec.cfg'; Desc = 'Runs your config at startup.'; On = $true }
    @{ Id = 'letterbox'; Flag = '+mat_letterbox_aspect_min 1.0'; Label = 'Remove letterboxing'; Desc = 'Stops black bars on stretched resolutions.'; On = $true }
)

$script:GTApexLaunchVsync = @{
    Id = 'novsync'; Flag = '-forcenovsync'; Label = 'Force V-Sync off'
    Desc = 'Overrides the in-game V-Sync setting. On or off is your call.'
}

function Get-GTApexThreadFlag {
    <# Apex wants the input thread separated only when cores allow it. #>
    param([int]$Cores)
    if ($Cores -ge 6) { return '-no_render_on_input_thread' }
    return '-render_on_input_thread'
}

function Get-GTApex {
    <#
        Locates every Apex install and its three config files.
        Returns $null when Apex is not installed.
    #>
    param($Machine)

    $steam = Get-GTSteamRoot
    $libs = @()
    if ($steam) { $libs = Get-GTSteamLibraries -SteamRoot $steam }

    $installs = New-Object System.Collections.ArrayList
    foreach ($i in @(Get-GTSteamApp -AppId $script:GTApexAppId -ExeRelative $script:GTApexExe -Libraries $libs)) {
        [void]$installs.Add($i)
    }
    if ($installs.Count -eq 0) {
        foreach ($i in @(Get-GTSteamApp -AppId $script:GTApexAppId -ExeRelative $script:GTApexExeFallback -Libraries $libs)) {
            [void]$installs.Add($i)
        }
    }
    # Apex also ships through the EA App.
    foreach ($i in @(Get-GTUninstallEntry -DisplayNamePattern 'Apex\s*Legends' -ExeRelative $script:GTApexExe)) {
        if (-not ($installs | Where-Object { $_.Exe -eq $i.Exe })) { [void]$installs.Add($i) }
    }

    if ($installs.Count -eq 0) {
        Write-GTLog 'Apex Legends not found' warn
        return $null
    }

    # Prefer an install that already has a real autoexec: on a machine with
    # two copies that is the one the player actually uses.
    $ranked = $installs | Sort-Object @{
        Expression = {
            $p = Join-Path $_.Root 'cfg\autoexec.cfg'
            if ((Test-Path -LiteralPath $p) -and (Get-Item -LiteralPath $p).Length -gt 512) { 0 } else { 1 }
        }
    }, @{ Expression = { $_.Modified }; Descending = $true }

    $pick = @($ranked)[0]
    $sg = if ($Machine) { $Machine.SavedGames } else { Get-GTSavedGames }
    $localDir = if ($sg) { Join-Path $sg 'Respawn\Apex\local' } else { $null }
    $profileDir = if ($sg) { Join-Path $sg 'Respawn\Apex\profile' } else { $null }

    $result = [pscustomobject]@{
        Id           = 'apex'
        Name         = 'Apex Legends'
        Installs     = @($ranked)
        Root         = $pick.Root
        Exe          = $pick.Exe
        Launcher     = $pick.Launcher
        SteamRoot    = $steam
        AutoexecPath = (Join-Path $pick.Root 'cfg\autoexec.cfg')
        VideoPath    = if ($localDir) { Join-Path $localDir 'videoconfig.txt' } else { $null }
        SettingsPath = if ($localDir) { Join-Path $localDir 'settings.cfg' } else { $null }
        # Apex keeps gameplay settings in profile.cfg as well. It is only
        # written once the game has saved a profile, so it is often absent.
        ProfilePath  = if ($profileDir) { Join-Path $profileDir 'profile.cfg' } else { $null }
        Users        = @(Get-GTSteamUsers -SteamRoot $steam)
    }

    Write-GTLog "Apex: $($result.Root) [$($result.Launcher)] ($($installs.Count) install(s))" ok
    return $result
}

function Test-GTApexRunning {
    return Test-GTProcess -Name $script:GTApexProcesses
}

function Get-GTApexVideoState {
    <# Loads videoconfig.txt and reports how far it is from the preset. #>
    param([Parameter(Mandatory)]$Apex)

    if (-not $Apex.VideoPath -or -not (Test-Path -LiteralPath $Apex.VideoPath)) { return $null }
    $vc = Read-GTVideoConfig -Path $Apex.VideoPath
    if (-not $vc) { return $null }

    $differs = 0
    foreach ($p in $script:GTApexPreset) {
        if ($p.ContainsKey('Keep') -and $p.Keep) { continue }
        if (-not $vc.Table.Contains($p.K)) { continue }
        if ($vc.Table[$p.K] -ne $p.V) { $differs++ }
    }

    return [pscustomobject]@{
        Path     = $Apex.VideoPath
        Text     = $vc.Text
        Table    = $vc.Table
        Shape    = $vc.Shape
        Differs  = $differs
        ReadOnly = (Test-GTReadOnly -Path $Apex.VideoPath)
    }
}

function Get-GTApexPresetDiff {
    <# How many tunable keys differ from the preset right now. #>
    param([Parameter(Mandatory)]$Table)
    $n = 0
    foreach ($p in $script:GTApexPreset) {
        if ($p.ContainsKey('Keep') -and $p.Keep) { continue }
        if (-not $Table.Contains($p.K)) { continue }
        if ($Table[$p.K] -ne $p.V) { $n++ }
    }
    return $n
}

function Set-GTApexPreset {
    <#
        Applies the performance preset to a videoconfig table in memory.
        Keys marked Keep and any key the file does not already have are
        left alone, so the game's own bookkeeping is never invented.
    #>
    param([Parameter(Mandatory)]$Table)

    $n = 0
    foreach ($p in $script:GTApexPreset) {
        if ($p.ContainsKey('Keep') -and $p.Keep) { continue }
        if (-not $Table.Contains($p.K)) { continue }
        if ($Table[$p.K] -ne $p.V) { $Table[$p.K] = $p.V; $n++ }
    }
    return $n
}

function Get-GTApexLatencyMode {
    <# Reads the current Reflex / Anti-Lag mode out of settings.cfg. #>
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$SettingsText,
        [Parameter(Mandatory)][string]$Vendor
    )
    if (-not $script:GTApexLatency.ContainsKey($Vendor)) { return $null }
    $spec = $script:GTApexLatency[$Vendor]

    $current = @()
    foreach ($k in $spec.Keys) {
        $v = Get-GTCvar -Text $SettingsText -Key $k
        if ($null -eq $v) { return $null }
        $current += $v
    }
    foreach ($o in $spec.Options) {
        $match = $true
        for ($i = 0; $i -lt $o.Set.Count; $i++) {
            if ($current[$i] -ne $o.Set[$i]) { $match = $false; break }
        }
        if ($match) { return $o.V }
    }
    return $spec.Options[0].V
}

function Set-GTApexLatencyMode {
    <# Returns settings.cfg text with the chosen latency mode applied. #>
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$SettingsText,
        [Parameter(Mandatory)][string]$Vendor,
        [Parameter(Mandatory)][string]$Mode
    )
    if (-not $script:GTApexLatency.ContainsKey($Vendor)) { return $SettingsText }
    $spec = $script:GTApexLatency[$Vendor]
    $opt = $spec.Options | Where-Object { $_.V -eq $Mode } | Select-Object -First 1
    if (-not $opt) { return $SettingsText }

    $text = $SettingsText
    for ($i = 0; $i -lt $spec.Keys.Count; $i++) {
        $text = Set-GTCvar -Text $text -Key $spec.Keys[$i] -Value $opt.Set[$i]
    }
    return $text
}

function Get-GTApexLaunchString {
    <# Builds the launch option string from the toggle state. #>
    param(
        [Parameter(Mandatory)][hashtable]$State,
        [string]$ThreadFlag,
        [bool]$VsyncOff = $true
    )
    $parts = New-Object System.Collections.ArrayList
    foreach ($l in $script:GTApexLaunch) {
        if ($State.ContainsKey($l.Id) -and $State[$l.Id]) { [void]$parts.Add($l.Flag) }
    }
    if ($VsyncOff) { [void]$parts.Add($script:GTApexLaunchVsync.Flag) }
    if ($ThreadFlag) { [void]$parts.Add($ThreadFlag) }
    if ($parts.Count -eq 0) { return '' }
    return ($parts -join ' ')
}

function Get-GTFovFromScale {
    <#
        cl_fovScale to the FOV number Apex shows in its menu.
        Anchored so 1.0 lands on 70 and 1.7 lands on 120 exactly.
    #>
    param([string]$Scale)
    $n = 0.0
    if (-not [double]::TryParse($Scale, [ref]$n)) { return $null }
    return [int][Math]::Round(70 + ($n - 1) * (50 / 0.7))
}

function Get-GTScaleFromFov {
    param([int]$Fov)
    return ('{0:0.00}' -f (1 + ($Fov - 70) * 0.7 / 50))
}
