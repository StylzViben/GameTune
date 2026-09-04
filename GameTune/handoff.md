# GameTune handoff

Working state as of 2026-09-03.

**Read this before adding a game.** Every game page is the same design. A new game
fills in the same skeleton with its own keys; it does not invent a new layout. What
changes per game is which sections have content and what the write contract is
underneath.

## Status

| Game | State |
|---|---|
| Apex Legends | Mapped. Four tabs. |
| Fortnite | Mapped. Single surface. |
| Counter-Strike 2 | Mapped. Four tabs. |
| Apps section | Deliberate placeholder. |

Build `.\Compile.ps1` -> `GameTune.ps1`, ~410 KB, 15 modules.
Tests **90 engine / 47 write / 75 UI**, all passing. `.\Test-Render.ps1` writes
`render\*.png` for visual checks.

Run `powershell -NoProfile -ExecutionPolicy Bypass -STA -File .\GameTune.ps1`

---

# The design

## Shell, identical for every game

72px icon rail, 2px red top edge, no title bar. Header carries the back arrow, the
icon extracted from the game's own exe, the game name, and the real resolved exe path
underneath. Then an optional tab strip, a scrolling card pane, and a footer holding
only the Revert button.

A game with one surface shows **no tab strip**. Fortnite is the reference for that.

## Page skeleton, in this order

Red uppercase section labels (`New-GTSection`) separate the four blocks. A game with
nothing for a block omits it; it never reorders them.

1. **Display**: resolution, display mode, frame rate cap.
2. **GPU**: latency (Reflex / Anti-Lag), renderer or backend selection.
3. **CPU**: only where the game has a CPU-level setting of its own. CS2 is the
   only one so far.
4. **Preset**: the lock switch, then the optimize button.
5. **Fine tuning**: collapsible groups, closed by default so the page opens short.

### Display

Resolution is two fields with an `x` between, right-aligned, and a hint naming what
the monitor or the game last reported. Display mode is pills. The frame rate cap is a
field and **never has a recommended default**. It carries a warn message about
matching refresh rate, and it is excluded from every preset.

### GPU

Latency first, then the renderer. Both are pills. Where a choice depends on something
outside the config file (a launch argument, a vendor), say so in the hint rather than
hiding it.

### Preset

Two cards, always in this order:

- **Lock `<file>`**: a switch, with a description saying the game rewrites the file on
  exit, and a warn message naming exactly what stops working while locked.
- **Optimize `<file>`**: an accent button, a message that is amber "N settings differ
  from the preset" or green "Matches the preset", and a hint listing what the preset
  deliberately leaves alone.

The diff count is recomputed on every render, so editing anything in Fine tuning
updates it immediately. The count the preset reports must equal the number of lines it
actually changes; see the companion-key note below for how that gets broken.

### Fine tuning

`New-GTGroupHeader` per group with a count on the right, all closed on first open.
Controls only get built when a group is expanded, so that is where a broken control
surfaces. One card per setting.

## Card anatomy

| Slot | Use |
|---|---|
| Title | Plain English. Name the thing the player recognises, not the key. |
| Desc | Only when it carries information. Default to none. |
| Hint | Consolas. `[section] key` or `key`, plus anything else the write touches. |
| Control | Right-aligned. |
| Message | Warn / info / good, with a glyph. For consequences, not decoration. |

Where a setting writes more than one key, the hint says so. That is how the app stays
honest about paired keys instead of pretending one control equals one line.

## Control vocabulary

| Control | When |
|---|---|
| `New-GTPills` | Up to about four mutually exclusive choices. |
| `New-GTDropdown` | More than four, or a numeric scale. |
| `New-GTSwitch` | Booleans. |
| `New-GTField` | Free numbers and text. Commits on Enter or focus loss. |

Reuse these. **No new XAML styles** were needed to add Fortnite, and none should be
needed for the next game.

## Write contract, shared by every game

- Backup before the first write of a session, beside the original as
  `<name>.<date>.bak`. An existing backup is never overwritten; a counter is appended.
- The file text is the source of truth. Change one value, leave everything else byte
  identical. A no-op write produces an identical file.
- Refuse writes while the game is running.
- Redraw after **every** write path, preserving scroll position.
- Revert restores every file touched this session, byte for byte.
- UTF-8, no BOM, each file's own line endings preserved.

---

# Per game

## Apex Legends

Four tabs, because it has a console and a hand-written config.

**Authority model:** `autoexec.cfg` executes after Apex loads everything else, so it
wins. Any value changed anywhere in the app is mirrored into the cfg by
`Sync-GTApexCfgValue`, or the change looks applied and does nothing. Only keys the cfg
already carries are updated; `-Add` is passed where persistence demands it.

Adds beyond the skeleton: an autoexec editor with a line-number gutter and searchable
library, a Gameplay tab of 45 cards across 11 sections, a Launch options tab that
writes Steam's `localconfig.vdf`, and a Conflicts section for when the cfg and
`videoconfig.txt` disagree.

Engines: `04-Cfg.ps1` (cvars), `05-VideoConfig.ps1` (Valve KeyValues).

**Apex has no per-axis mouse cvar.** Checked 2026-09-03, because the stretched
resolution sensitivity fix that circulates for CS2 is written as `m_yaw 0.0165`
and the obvious move is to port it. `m_yaw` and `m_pitch` are not in
`r5apex_dx12.exe`; the only `m_*` cvars it registers are `m_acceleration` and
`m_invert_pitch`, and every other `m_` string in there is a C++ member name.
Apex's mouse controls are `mouse_sensitivity` and
`mouse_zoomed_sensitivity_scalar_0..7`, all of which scale both axes together, so
there is nothing to correct the horizontal alone with. Do not try again.

## Fortnite

One surface, no tab strip. No console, so no authority model. Everything lives in
`%LOCALAPPDATA%\FortniteGame\Saved\Config\WindowsClient\GameUserSettings.ini`.

**Engine.ini is deliberately untouched.** On a real machine it is 956 `Paths=` lines
and nothing else; modern Fortnite ignores the `[SystemSettings]` overrides the old
guides still recommend. Not mentioned in the UI either.

**Performance mode and DirectX are two controls, not one.** Got wrong twice before it
was right:

| Performance mode | DirectX version | Result |
|---|---|---|
| off | DX12 | normal DX12, `SM6` |
| off | DX11 | normal DX11, `SM5` |
| on | DX12 | DX12 performance, `es31`, no launch argument |
| on | DX11 | **DX11 performance**, `es31` **plus** `-d3dx11` |

Performance mode runs on top of a backend rather than replacing the choice. On its own
it falls back to DX12; only the Epic launch argument makes it DX11 performance. So
while performance mode is on the DirectX card must **not** write
`PreferredFeatureLevel`, which silently switches performance mode off.

The launch argument lives in the Epic launcher's own config, in a section named by the
app id built from the manifest as `namespace:catalogItemId:appName`. Same file shape
`08-Ini.ps1` already handles.

**Paired keys.** Fortnite compares certain keys against a partner and reverts the pair
when they disagree, so writing one alone does nothing. Handled by `Also` in
`$script:GTFnMeta`: the `FullscreenMode` trio, the `AudioQualityLevel` pair, and each
`sg.*` quality key with its `Desired*` and `PreNanite*` mirrors.

`Set-GTFortnitePreset` deliberately uses plain `Set-GTIniValue`, **not**
`Set-GTFnValue`: the preset already names every companion on its own line, so letting
`Also` fire there writes a key twice and reports a count lower than the lines that
moved.

Engine: `08-Ini.ps1`.

## Counter-Strike 2

Four tabs: **Video settings**, **Autoexec**, **Crosshair workshop**, **Launch
options**. Four files: `userdata\<id>\730\local\cfg\cs2_video.txt` and
`game\csgo\cfg\boot.vcfg` through `05-VideoConfig.ps1`,
`game\csgo\cfg\autoexec.cfg` through `04-Cfg.ps1`, and Steam's `localconfig.vdf`.

**boot.vcfg needs no engine of its own.** It is the same flat KeyValues shape as
`cs2_video.txt` with a `"boot"` root instead of `"video.cfg"`, and
`Get-GTVideoConfigShape` reads the root out of the file rather than assuming it,
so the existing engine round-trips it byte identically. It holds one key,
`GlobalThreadPoolMode`, which is the game's **CPU cores usage preference**.

Its four values came out of `engine2.dll`, beside `cfg/boot.vcfg` and
`Engine2/ThreadPoolCoreTypeRequest`: `undifferentiated`, `split`, `performance`,
`efficiency`. The four labels are the game's own, out of `resource\csgo_english`.
Only one pairing survives reading them together: `Performance_And_Efficiency`
("Prefer Performance Cores") is the one that uses both, so it is `split`.

`Get-GTCoreTypes` in `02-Discovery.ps1` decides whether the card can do anything.
There is no WMI property for core types, so it calls
`GetLogicalProcessorInformationEx` and counts distinct `EfficiencyClass` values.
On a CPU with one kind of core the card is shown but disabled and says why,
because the game still offers the setting. **The cast in there is load bearing:**
`Measure-Object -Maximum` returns a Double, hashtable lookup is type sensitive,
and without `[int]` the performance core count comes back empty.

**No authority model, unlike Apex.** The video keys are the video panel's own
storage and are not known to be settable from the console at runtime, so nothing
is mirrored into the cfg. The lock switch is the mechanism. Claiming otherwise
would be inventing an authority model this game has not been shown to have.

**Where the numbers came from.** Every option range is the set of values the game
itself writes, read out of `game\csgo\cfg\video_defaults_0..3.txt` inside
`pak01_dir.vpk`; every label is the game's own, out of `resource\csgo_english`.
Nothing is from a community list. The table is in the `12-Cs2.ps1` header.

**The autoexec is proved to run**, not assumed: values only that file sets
(`viewmodel_presetpos`, `rate`, `hud_scaling`, `cl_teamcounter_...`) turn up in
the game-written machine and user convars, with no `+exec autoexec` in the launch
options.

**Two settings are not in either file.** The frame rate cap is `fps_max` in
autoexec.cfg, and the renderer is the `-vulkan` Steam launch option, written into
`localconfig.vdf` by the same helper Apex's Launch tab uses. Both cards say so in
the hint.

### Launch options

**This tab edits the string, it does not compose it.** Apex builds its whole
launch string from its own list and writes it wholesale. CS2 cannot: the renderer
card on the Video tab writes the same string from another tab, and the player's
own flags (`-nojoy` and the like) are in there too. `Set-GTCs2LaunchToken` swaps
one flag in or out and leaves every other token exactly where it was. Every
pattern is anchored `(?<!\S)` so `-fullscreen` does not match inside
`-nofullscreen`, and a `+cvar value` pair is removed as two tokens or the value
is left behind as a bare number.

Every switch writes as soon as it moves, like the renderer card, and Steam has to
be closed. Two of the five carry no description on purpose:
`cl_clock_recvmargin_enable` and `cl_cq_min_queue` are not documented anywhere
checkable, and an invented sentence would read exactly like a verified one.

**`-noreflex` is derived, not a switch.** It belongs in the launch options exactly
when Reflex is off in `cs2_video.txt`, so `Set-GTCs2VideoKey` syncs it and the
card here is disabled. Two switches for one decision is how the launch options and
the video config end up disagreeing. When Steam is open the sync cannot happen, so
`Test-GTCs2NoReflexInStep` puts a warning on the card instead of failing silently.

### Crosshair workshop

One workshop builds a crosshair; each one added collapses to a bar that can be
rebound or deleted. One crosshair, one key, no toggling. Nothing is shipped: the
list starts empty and the player fills it.

Every numeric value is a button showing its number that opens into its own panel
with the bar to drag, colour included, and one panel is open at a time. That is
what keeps twenty cvars reading as a list rather than a wall of sliders. The
sliders, the code box and the preview are all in memory and redraw in place;
only **Add to autoexec.cfg** touches the disk.

**Share codes are decoded, not guessed at.** Base 57 over an alphabet read out of
`client.dll`, characters **back to front**, then 18 big-endian bytes. Byte 0 is
the sum of the other seventeen mod 256, byte 1 is unused, settings start at byte
2. Of the four ways round this could be read, only that one makes the checksum
come out. Verified against the six code-to-settings pairs in
`akiver/csgo-sharecode`'s own tests, 6 of 6, and those six are in `Test-Ui.ps1`.

A crosshair carrying a code writes `apply_crosshair_code <code>`, which is a real
ConCommand in `client.dll` and is exact. One built by hand writes its cvars. The
decoder exists so the preview can show a pasted code before it is bound.

**The block is delimited by its own two banners** and rewritten as a unit, so
everything else in a hand-written config comes back byte identical. Insert adds
exactly one newline in front and delete removes exactly one, which is what makes
the round trip byte for byte; `Test-Write.ps1` checks that against the real file
on this machine. The list is read back out of the block at startup, so the page
and the file can never disagree about what is bound.

**Numpad names are Source's own.** The 1 key binds as `kp_end`, not `kp_1`. Also
watch the WPF `Key` enum: `ToString` answers `Next` for PageDown and `Oem6` for
OemCloseBrackets, so a map keyed on the readable spelling drops those keys.

---

# Module map

```
01-Core         state, encoding-safe IO, %APPDATA% key/value store
02-Discovery    Steam / Epic / registry discovery, process checks, VDF surgery
03-Icons        PrivateExtractIconsW for real exe icons
04-Cfg          Source-engine cvar engine        shared
05-VideoConfig  Valve KeyValues engine           shared
06-Backup       backup, revert, read-only. Game agnostic.
07-Update       background check for a newer published cfg
08-Ini          Unreal INI engine                shared
10-Apex         Apex domain data
11-Fortnite     Fortnite domain data
12-Cs2          CS2 domain data, share code decoder, crosshair block writer
20-Xaml         palette and styles
30-Ui           control factory
40-Pages        every page
99-Main         entry point, STA guard
```

`Compile.ps1` sorts by filename, so the numeric prefixes are the load order. A new game
is a new `1x-<Game>.ps1` plus a page section in `40-Pages.ps1`.

# Gotchas that cost real time

**.NET multiline `$` anchors before `\n` only.** Every line-anchored regex needs
`(?=\r?$)` or it silently fails on CRLF files. This bit three times: once in the
engines, once in an ad-hoc search that produced a false "that key is not in your
file", and once in `ConvertFrom-GTVideoConfig`, which returned **zero keys** from
CS2's CRLF `cs2_video.txt` and read as a missing file rather than a broken regex.
Apex writes LF, CS2 writes CRLF.

**Quoting is per line, not per file.** Apex quotes every value; a hand-written CS2
autoexec quotes none. `04-Cfg.ps1` matches both and puts a rewritten line back in
whichever style it was found in. A new line takes the file's own habit, decided by
counting (`Test-GTCfgQuotesValues`), not by which game it belongs to.

**The comma operator binds tighter than arithmetic.** Inside an array literal,
`@($cx - $gap - $len, $cy - $half)` parses as `$cx - $gap - ($len, $cy) - $half`
and dies on `op_Subtraction`. Parenthesise every element. Cost an hour in the
crosshair preview.

**`@( @(..) @(..) )` over several lines is a statement list**, and the pipeline
unrolls each inner array into the outer one, so four arms arrive as sixteen loose
numbers. Use a list and `.Add()`.

**`Diff=true` in the Unreal INI header.** Unreal stores only what differs from its
defaults, so **an absent key means "at default", not "unsupported"**. Never treat
absence as proof either way.

**Duplicate keys are load bearing.** `RecentSelections` x4, `UserMixCurrentValues` x9,
Engine.ini's `Paths` x956. Any parse-to-hashtable-and-reserialize engine destroys the
file. Every engine here does targeted line surgery for this reason.

**One ~4120 character line.** `RowIdToOfferSeenLevel`. Never wrap or reflow.

**PowerShell aliases outrank functions.** A helper named `Diff` is silently shadowed by
the alias for `Compare-Object`. Same trap with `$args`, `$input`, `$sender`, `$host`.

**`.GetNewClosure()` rebinds `$script:` to a fresh empty scope.** Only locals may be
captured; calls to our own functions are fine. Getting this wrong makes handlers
silently dead.

**Sources must be pure ASCII.** 5.1 decodes a BOM-less non-ASCII `.ps1` as ANSI, but a
BOM breaks `irm | iex`. `Compile.ps1` fails the build on any non-ASCII byte. The middle
dot is built at runtime, see `$script:GTSep`.

**WPF needs STA.** PowerShell 7 starts MTA. `Start-GameTune` checks and says so.

**A skipped write branch skips the redraw.** A handler that does not call the usual
setter also does not refresh, so the card shows stale state after the file already
changed. Caused a real bug in the DirectX card.

**A positional line diff is misleading for inserts.** Every following line shifts, so a
one-line insert reads as ~40 changes. Compare line multisets.

# Open, needs a match to settle

Fortnite rewrites its config on exit; not yet confirmed it keeps what the preset
writes. Four values are inferred rather than read: `DLSSQuality` / `XeSSQuality` at `0`
for off, `AudioQualityLevel` at `0` for low, `EnergySavingLevelFocusLoss` at `0`. Also
unconfirmed: whether `-d3dx11` is the flag Fortnite honours (`-d3d11` is the more usual
spelling), and whether `es31` / `SM5` / `SM6` are exactly right.

Test: apply the preset, play one match, close, re-read. Anything reverted was mapped
wrong. The lock switch is the fallback.

CS2: whether `apply_crosshair_code` is allowed mid-match still needs one game to
confirm. A hand-built crosshair writes plain cvars and does not depend on it. Also
unconfirmed is whether CS2's display-mode mapping matches Apex's; the pair used
here (`fullscreen 1` + `nowindowborder 1` for Fullscreen) is consistent with the
observed file and the `-fullscreen` launch option, but has not been round-tripped
through the in-game menu.

Verified 2026-09-02: preset applied, 32 keys, 0 mismatches, exactly 8 lines changed
against the original backup, duplicate keys and the long line intact.

# Preferences that shaped this

- No em dashes. `$script:GTSep` (middle dot) as the separator.
- No gray subtext unless it carries real information. Strip rather than shorten.
- No status text in the footer. The controls stay in the tree and `Set-GTStatus` still
  works, just collapsed, so its call sites cannot throw.
- A frame rate cap has no recommended default, in any game.
- Follow a specific instruction exactly; do not invent extras around it. Given two
  examples, find the medium between them.

# Next

1. Publish. The copy on GitHub is far behind and still prints a BOM error.
2. Known cosmetic bug, untouched because it is shared across every game: the group
   chevrons in `New-GTGroupHeader` are inverted. Collapsed shows up, expanded shows
   down. One character-pair swap.
3. CS2's library panel lists cvars and their current values but has no clickable
   value chips, because there is no `GTCs2CfgMeta` to say what each one accepts.
   Apex's has one. Not faked with a guessed list.
