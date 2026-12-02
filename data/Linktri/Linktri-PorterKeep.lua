-- Linktri-PorterKeep.lua: exceptions for GearLint's PorterPacker check (//gs c gearlint porter, and the GitHub report).
-- Names can be short or long ("Ptero. Brais +3" or "Pteroslaver Brais +3"). ALL applies to every job.
return {
	-- On the PorterPacker list on purpose, even though no GearSwap set uses it.
	keep = {
		ALL = {},
		DRG = {"Ptero. Brais +3"},  -- rather have it on hand than in storage
		COR = {"Laksa. Tricorne +1", "Laksa. Frac +1", "Laksa. Gants +1", "Laksa. Trews +1", "Laksa. Bottes +1"},
		DRK = {"Igno. Burgeonet +1", "Igno. Cuirass +1", "Igno. Gauntlets +1", "Igno. Flan. +1", "Igno. Sollerets +1"},
		NIN = {"Hachi. Hatsu. +1", "Hachi. Chain. +1", "Hachiya Tekko +1", "Hachi. Hakama +1", "Hachi. Kyahan +1"},
		SMN = {"Convo. Pigaches +3"},
	},
	-- Used in a GearSwap set, but left in storage on purpose (not on the PorterPacker list).
	stored = {
		ALL = {},
		SAM = {"Brutal Earring", "Loquac. Earring", "Twilight Helm", "Twilight Mail", "Wh. Rarab Cap +1"},
	},
}
