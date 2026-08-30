# GameTune

In-game settings optimizer for Windows, in the shape of a WinUtil-style one-liner.
Black and dark gray with red accents. Every supported game is listed with the icon
pulled straight out of its own executable.

**Apex Legends is mapped. Fortnite and Counter-Strike 2 are detected and shown, but
their tweaks are not mapped yet.**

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
  MTA, which WPF cannot use — run `pwsh -STA` if you want to use 7.
- **No administrator rights.** GameTune only edits files the games themselves write.

## What it does

**Video settings** — resolution, display mode, frame cap, VRAM budget, texture detail,
and NVIDIA Reflex or AMD Anti-Lag depending on the card fitted. A one-click preset for
`videoconfig.txt` that leaves resolution, VRAM, texture detail, display mode and gamma
exactly as you set them. Fine tuning for all 31 remaining video settings, grouped and
in plain English.

**Autoexec** — a text editor with a line-number gutter beside a searchable library of
every setting in the file, grouped by the config's own section banners. Click a value
to set it. Add any cvar of your own. Checks GitHub for a newer config when the tab is
opened, silently, and only says anything if one exists.

**Gameplay** — 45 settings across 11 sections, reading from `profile.cfg`,
`settings.cfg` and `autoexec.cfg`.

**Launch options** — the recommended set as toggles, with the input-thread flag chosen
from your core count. Copy them, or import them straight into Steam.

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
| `<game>\cfg\autoexec.cfg` | you | Executed last, so it overrides the rest |
| `Saved Games\Respawn\Apex\local\videoconfig.txt` | Apex | Rewritten by the game on exit |
| `Saved Games\Respawn\Apex\local\settings.cfg` | Apex | Rewritten by the game on exit |
| `Saved Games\Respawn\Apex\profile\profile.cfg` | Apex | Rewritten by the game on exit |
| `Steam\userdata\<id>\config\localconfig.vdf` | Steam | Only when you press Import, and only with Steam closed |

Because `autoexec.cfg` runs after Apex has loaded its own config files, anything it sets
wins. Changes made anywhere in the app are therefore mirrored into the cfg as well, or
they would look applied and do nothing.

## Anticheat

GameTune edits configuration files and nothing else. It does not inject, hook, or
attach to any process, and it needs no elevation.

## Building

`GameTune.ps1` is generated. Edit the modules in `src/` and run:

```powershell
.\Compile.ps1
```

That concatenates the modules in order, inlines the logo as base64, normalises source
encoding, and parse-checks the result.

Tests, none of which write to a real game config:

```powershell
.\Test-Engine.ps1   # config parsers, round-trip safety
.\Test-Write.ps1    # backup, revert, read-only and Steam VDF handling
.\Test-Ui.ps1       # builds the window and every page headlessly
.\Test-Render.ps1   # renders each page to render\*.png
```
