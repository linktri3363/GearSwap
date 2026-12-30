> [!CAUTION]
> # 🛑 DO NOT CONTACT ME IN GAME ABOUT THIRD-PARTY CONTENT OR ADD-ONS 🛑
> **This means no tells, no party chat, no linkshell chat. Do not bring it up in game at all.**

# GearSwap (Linktri's setup)

Linktri's GearSwap for Final Fantasy XI: the GearSwap addon, [Selindrile's libraries and job files](https://github.com/Selindrile/GearSwap), and Linktri's own gear sets and extras for all 22 jobs.

GearSwap is by Byrth. The Sel-Include libraries and job files are by Selindrile. This repo is Linktri's changed copy.

## What's in here

| Where | What it is |
|---|---|
| `data/*.lua` | Selindrile's job files (one per job) |
| `data/Linktri/` | Linktri's gear sets, one file per job, plus the shared extras below |
| `data/Mytha/`, `data/Selindrile/` | Example gear files to copy for your own character |
| `data/User/` | `Cheat Sheet.txt` (commands and keybinds) and `Instructions.txt` |
| `libs/` | The Sel and Mote libraries, plus the GearSwap parts of [Crucible](https://github.com/linktri3363/Crucible) and [SelGearSwapUI](https://github.com/linktri3363/SelGearSwapUI) |
| `tools/gearlint/` | [GearLint](tools/gearlint/README.md), which finds gear GearSwap would silently skip |
| `init.txt` | An example Windower startup script |

### Shared extras in `data/Linktri/`

| File | What it does |
|---|---|
| `Linktri-Globals.lua` | Settings and functions for every job. Loads most of the files below |
| `Linktri-Items.lua` | Sets that several jobs share |
| `Linktri-SmartTarget.lua` | While engaged, lets a macro's `<t>` pick a different target |
| `Linktri-ResistAware.lua` | Switches to your Resistant set after a monster resists your enfeebles |
| `Linktri-MBWindow.lua` | Finds magic burst windows from your own party's and alliance's skillchains |
| `Linktri-DivineVeil.lua` | Counts who needs a status removal, for Divine Seal and Divine Caress |
| `Linktri-CapacityGuard.lua` | Keeps Capacity mode off on jobs that have finished their job points |
| `Linktri-Soultrapper.lua` | Soultrapper 2000 mode |
| `Linktri-GearLint.lua` | GearLint's in-game check when a job loads |

The comments at the top of each file explain its commands and settings.

## Setting it up

You need [Windower 4](https://www.windower.net/) and [GitHub Desktop](https://desktop.github.com/).

1. If you already have a `GearSwap` folder in `Windower\addons`, move it somewhere safe. Your old job files are in its `data` folder.
2. Open GitHub Desktop. Run it as administrator if Windower is under Program Files.
3. Choose **File > Clone repository**, open the **URL** tab and enter `linktri3363/GearSwap`. For the local path, use your addons folder, e.g. `C:\Program Files (x86)\Windower\addons\GearSwap`.
4. In the `data` folder, copy the `Mytha` folder and rename the copy to your character's name.
5. Rename the files inside it the same way (`Mytha_War_Gear.lua` becomes `YourName_War_Gear.lua`). `Rename.bat` in that folder does them all at once: enter `Mytha`, then your name.
6. Put your own gear in those files. Your old job files can help here.
7. Turn on the **Shortcuts**, **Cancel** and **Itemizer** addons and the **Timers** and **Run** plugins in the Windower launcher. Some features need them.
8. In game: `//lua load gearswap`, or `//gs reload` if it's already loaded.

`data/Linktri/` is built around gear Linktri owns. GearSwap skips anything you don't have without telling you, so use it for ideas rather than as it is.

**Optional:** `init.txt` goes in `Windower\scripts`. Keep a copy of your own first, because it replaces yours.

## Updating

In GitHub Desktop, click **Fetch origin**, then **Pull origin**. Then `//gs reload` in game.

## Learning the commands

Read `data/User/Cheat Sheet.txt`. For every mode in one window with its keybind, use [SelGearSwapUI](https://github.com/linktri3363/SelGearSwapUI).
