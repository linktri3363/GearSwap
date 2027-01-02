-- Linktri's crafting and fishing gear (LINKTRI 2027-01-01).
--
-- Sel loads this file for every job. When Crafting Mode isn't 'None', the matching set is locked on so nothing
-- swaps it off while you synth or fish. Sel resets Crafting Mode when you change jobs.
--
--   //gs c set CraftingMode Cooking     -- pick a craft (or Fishing); 'None' turns it off
--   //gs c cycle CraftingMode
--   //gs c cycle CraftQuality           -- Normal -> HQ -> NQ
--
-- How the sets stack (Sel-Utility lock_crafting_gear):
--   sets.crafting  +  sets.crafting[Quality]  +  sets.crafting[Craft]  +  sets.crafting[Craft][Quality]
--
-- Several pieces live on Storage Slip 19 (the torques, Goldsmith's Apron, Shaded Specs.) and the Trainee Sword on
-- Slip 11. GearSwap can't equip from a slip, so pull them out first.

-- Base set for any craft. Midras's Helm +1 = synthesis skill gain rate +5%.
-- Rings: Artificer's (synthesis success +1%) and Craftkeeper's (material loss -1%).
sets.crafting = {
	head = "Midras's Helm +1",
	ring1 = "Artificer's Ring",
	ring2 = "Craftkeeper's Ring",
}

-- Quality: HQ swaps Craftkeeper's for Craftmaster's (high-quality success +1); NQ plays it safe with the base rings.
sets.crafting.HQ = { ring2 = "Craftmaster's Ring" }
sets.crafting.NQ = {}

-- Per-craft skill pieces you own. Smithing, Clothcraft and Woodworking have none yet, so they use the base set.
sets.crafting.Goldsmithing = {
	sub = "Toreutic Scutum",        -- Goldsmithing skill +2
	neck = "Goldsm. Torque",        -- Goldsmithing skill +2 (Slip 19)
	body = "Goldsmith's Apron",     -- Goldsmithing skill +1 (Slip 19)
}
-- For HQ attempts, the skill point from Shaded Specs. is worth more than Midras's skill-gain rate.
sets.crafting.Goldsmithing.HQ = { head = "Shaded Specs." }  -- Goldsmithing skill +1 (Slip 19)

sets.crafting.Bonecraft = { neck = "Bone. Torque" }          -- Bonecraft skill +2 (Slip 19)
sets.crafting.Leathercraft = { neck = "Tanner's Torque" }     -- Leathercraft skill +2 (Slip 19)
sets.crafting.Cooking = {
	main = "Debahocho",             -- main hand: Cooking skill +2
	neck = "Culin. Torque",         -- Cooking skill +2 (Slip 19)
}
sets.crafting.Alchemy = { main = "Trainee Sword" }            -- latent: Alchemy skill +1 (Slip 11)

-- Fishing: the synthesis rings and helm do nothing here, so they're replaced.
sets.crafting.Fishing = {
	range = "Lu Shang's F. Rod",
	body = "Fsh. Tunica",           -- Fishing skill +1
	ring1 = "Noddy Ring",           -- Artisan and above: fewer monsters hooked
	ring2 = empty,
	head = empty,
}
-- Fishing doesn't use Craft Quality; keep the HQ ring swap from applying.
sets.crafting.Fishing.HQ = { ring2 = empty }
