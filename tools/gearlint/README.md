> [!CAUTION]
> # 🛑 DO NOT CONTACT ME IN GAME ABOUT THIRD-PARTY CONTENT OR ADD-ONS 🛑
> **This means no tells, no party chat, no linkshell chat. Do not bring it up in game at all.**

# GearLint

GearSwap quietly skips gear it can't use. A typo, a piece your job can't wear, or a piece in the
wrong slot doesn't cause an error. The set just ends up weaker than you think. GearLint finds those.

**It only reads your files. It never changes them.**

## What it checks

| Check | Meaning |
|---|---|
| unknown-item | No item has that name. Usually a typo or a bad abbreviation. |
| wrong-job | This job can't wear it. |
| wrong-slot | It doesn't go in that slot. |
| rare-twice | The same Rare item is in two slots of one set. |
| sortie-ear2 | A Sortie job earring isn't in ear2 (house rule). |
| dt-ring | Defending Ring is used without Murky Ring (house rule). |
| unresolved | GearLint couldn't follow the code that builds this piece (info only). |

## In game

A few seconds after a job loads, GearLint checks your sets and prints a short red warning in chat
if something is wrong. It prints nothing when everything is fine.

- `//gs c gearlint` checks now and lists everything (says "clean" if nothing is wrong).
- `//gs c gearlint owned` lists set pieces that aren't in any bag you can reach (on a slip or a mule).
- `//gs c gearlint porter` compares this job's sets with its PorterPacker list: pieces a set uses that aren't
  on the list (they stay on the slip), list items no set uses, and list items worn in sets.packing.
  Pieces you leave off or keep on purpose go in `data/Linktri/Linktri-PorterKeep.lua`.

To turn it off, put `--` in front of the `include('Linktri-GearLint.lua')` line in Linktri-Globals.lua.

## On GitHub

Every time you push a change to `data/Linktri`, GitHub runs GearLint on its own. Your change always goes through.

- **Broken code** (GearSwap can't load the file): the run fails with a red X and GitHub emails you.
- **Gear problems:** GearLint opens an issue called "GearLint: gear problems found" on the repo's
  Issues tab, so you get notified. It adds a comment each time you push while problems remain, and
  closes the issue once everything is clean. Issues are visible to anyone, because the repo is public.
- The report also has a PorterPacker section (all 22 jobs). It's info only. GitHub runs this once a day
  too, so a change made only in the PorterPacker repo still gets checked.
- The full report is under **Actions** > **GearLint** > the newest run.

## Run it on your own PC (optional)

    pip install lupa
    git clone --depth 1 https://github.com/Windower/Resources.git
    python tools/gearlint/gearlint.py --resources Resources/resources_data
    python tools/gearlint/gearlint.py --resources Resources/resources_data --job DNC

## Hide a finding you don't care about

Add a line to `tools/gearlint/ignore.txt`: `<check> <JOB or *> <item name or *>`.
Example: `dt-ring * *` turns off the Defending Ring reminder everywhere.

## Turn it off

GitHub > Actions > GearLint > the "..." button > **Disable workflow**. Or delete
`.github/workflows/gearlint.yml`.
