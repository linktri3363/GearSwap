-- Linktri-PorterKeep.lua: exceptions for GearLint's PorterPacker check (//gs c gearlint porter, and the GitHub report).
-- Names can be short or long ("Ptero. Brais +3" or "Pteroslaver Brais +3"). ALL applies to every job.
return {
	-- On the PorterPacker list on purpose, even though no GearSwap set uses it.
	keep = {
		ALL = {},
		DRG = {"Ptero. Brais +3"},  -- rather have it on hand than in storage
	},
	-- Used in a GearSwap set, but left in storage on purpose (not on the PorterPacker list).
	stored = {
		ALL = {},
		SAM = {"Brutal Earring", "Loquac. Earring", "Twilight Helm", "Twilight Mail", "Wh. Rarab Cap +1"},
	},
}
