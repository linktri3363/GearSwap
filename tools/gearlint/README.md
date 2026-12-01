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

## Where to see results

Every time you push a change to `data/Linktri`, GitHub runs it on its own.
Open the repo on GitHub, click **Actions**, click **GearLint**, then open the newest run.
The report is on that page. A finding never blocks or fails anything.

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
