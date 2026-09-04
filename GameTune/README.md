# GameTune

In-game settings optimizer for Windows, in the shape of a WinUtil-style one-liner.
Black and dark gray with red accents. Every supported game is listed with the icon
pulled straight out of its own executable.

**Apex Legends and Fortnite are mapped. Counter-Strike 2 is detected and shown, but its
tweaks are not mapped yet.**

## Run it

```powershell
irm https://raw.githubusercontent.com/<owner>/<repo>/main/GameTune.ps1 | iex
```

Or from a downloaded copy:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -STA -File .\GameTune.ps1
```

### Requirements

- Windows 10 or 11
- **Windows PowerShell 5.1** (the default `powershell.exe`). PowerShell 7 starts in
  MTA, which WPF cannot use. Run `pwsh -STA` if you want to use 7.
- **No administrator rights.** GameTune only edits files the games themselves write.

## One design, every game

Each game page is the same shape, so learning one teaches you all of them. What differs
is which settings exist and where they live on disk.

**Display**: resolution, display mode, and the frame rate cap. The cap never has a
recommended value; it is yours to set and no preset touches it.

**GPU**: latency (NVIDIA Reflex or AMD Anti-Lag, whichever your card supports) and the
renderer or backend the game runs on.

**Preset**: two controls. A lock switch, because most games rewrite their own config
on exit and locking the file is what makes settings stick. Then a one-click optimize
button that tells you how many settings currently differ, and lists what it will
deliberately leave alone.

**Fine tuning**: everything else, in collapsible categories with counts, closed by
default so the page opens short. Every setting shows the key it writes.

Cards name the setting in plain English, show the exact key underneath, and say when a
change writes more than one line. Nothing is hidden behind a friendly label.

## What each game adds

**Apex Legends** has a console and a hand-written config, so it gets four tabs. Beyond
the shared layout: an autoexec editor with a line-number gutter beside a searchable
library of every setting in the file, a Gameplay tab of 45 settings across 11 sections,
launch options you can copy or import straight into Steam, and a conflicts view for
when the cfg and the video config disagree.

Because `autoexec.cfg` runs after Apex has loaded everything else, whatever it sets
wins. Changes made anywhere in the app are mirrored into the cfg as well, or they would
look applied and do nothing.

**Fortnite** has no console, so everything lives in one file and there is no tab strip.
Performance mode and the DirectX version are separate controls, because performance
mode runs on top of a backend rather than replacing it: on its own it falls back to
DirectX 12, and only an Epic launch argument makes it DirectX 11 performance mode.
GameTune writes both halves so the choice actually takes effect.

## How your files are treated

The config files are the source of truth. GameTune rewrites the one value you changed
and nothing else: comments, ordering, alignment, blank lines and every setting it does
not recognise survive exactly as they were. A no-op write is byte-for-byte identical to
the original.

- **A backup is taken before the first write of each session**, beside the original as
  `<name>.<date>.bak`. An existing backup is never overwritten.
- **Revert** restores every file touched this session, byte for byte.
- **Writes are refused while the game is running**, because the game would overwrite
  them on exit.
- Files are written UTF-8 with no BOM, preserving each file's own line endings.

### Files it touches

| File | Owner | Notes |
|---|---|---|
| `<Apex>\cfg\autoexec.cfg` | you | Executed last, so it overrides the rest |
| `Saved Games\Respawn\Apex\local\videoconfig.txt` | Apex | Rewritten by the game on exit |
| `Saved Games\Respawn\Apex\local\settings.cfg` | Apex | Rewritten by the game on exit |
| `Saved Games\Respawn\Apex\profile\profile.cfg` | Apex | Rewritten by the game on exit |
| `Steam\userdata\<id>\config\localconfig.vdf` | Steam | Only on Import, and only with Steam closed |
| `%LOCALAPPDATA%\FortniteGame\...\GameUserSettings.ini` | Fortnite | Rewritten by the game on exit |
| Epic Games Launcher `GameUserSettings.ini` | Epic | Launch arguments only, and only with Epic closed |

Fortnite's `Engine.ini` is deliberately left alone. Modern Fortnite ignores the
scalability overrides that older guides still recommend putting there.

## Anticheat

GameTune edits configuration files and nothing else. It does not inject, hook, or
attach to any process, and it needs no elevation.

## Building

`GameTune.ps1` is generated. Edit the modules in `src/` and run:

```powershell
.\Compile.ps1
```

That concatenates the modules in order, inlines the logo as base64, normalises source
encoding, and parse-checks the result. The build fails on any non-ASCII byte in the
sources, because a BOM would break the `irm | iex` path.

Tests, none of which write to a real game config:

```powershell
.\Test-Engine.ps1   # config parsers, round-trip safety
.\Test-Write.ps1    # backup, revert, read-only and Steam VDF handling
.\Test-Ui.ps1       # builds the window and every page headlessly
.\Test-Render.ps1   # renders each page to render\*.png
```

`HANDOFF.md` documents the design contract every game page follows, the per-game
differences, and the traps worth knowing before adding the next game.
