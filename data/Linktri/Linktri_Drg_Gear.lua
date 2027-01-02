-- Setup vars that are user-dependent.  Can override this function in a sidecar file.
function user_job_setup()
	-- Options: Override default values
    state.OffenseMode:options('Normal','SomeAcc','Acc','FullAcc','Fodder')
    state.WeaponskillMode:options('Match','Normal','SomeAcc','Acc','FullAcc','Fodder')
    state.HybridMode:options('Normal','PDT') -- original: 'Normal' only (PDT hybrid sets were unreachable)
    state.PhysicalDefenseMode:options('PDT', 'PDTReraise')
    state.MagicalDefenseMode:options('MDT', 'MDTReraise')
	state.ResistDefenseMode:options('MEVA')
	state.IdleMode:options('Normal', 'PDT','Refresh','Reraise')
    state.ExtraMeleeMode = M{['description']='Extra Melee Mode','None'}
	state.Weapons:options('Geirrothr','Areadbhar','ShiningOne','Naegling') -- original: 'Geirrothr','Areadbhar','Trishula','Naegling' (Trishula not owned)
	state.Passive = M{['description'] = 'Passive Mode','None','MP','Twilight'}

    select_default_macro_book()
	
	-- Additional local binds
	send_command('bind ^` input /ja "Hasso" <me>')
	send_command('bind !` input /ja "Seigan" <me>')
	send_command('bind ^f11 gs c cycle MagicalDefenseMode')
	send_command('bind @f7 gs c toggle AutoJumpMode')
	send_command('bind @` gs c cycle SkillchainMode')
end

-- Define sets and vars used by this job file.
function init_gear_sets()
	--------------------------------------
	-- Start defining the sets
	--------------------------------------
	
	-- Precast Sets
	-- Precast sets to enhance JAs
	sets.precast.JA.Angon = {ammo="Angon",hands="Ptero. Fin. G. +3"} -- LINKTRI: Ptero. +3 hands owned (enhances Angon). Angon ammo is the consumable, equips if carried
	-- LINKTRI 2026-12-30: Vishap Mail +2 in all Jump sets (All Jumps TP Bonus +37, Store TP+4; was +1, TP Bonus +35)
	-- LINKTRI 2026-12-31: Vis. Fng. Gaunt. +2 (All Jumps TP Bonus +32) replaces the +1 in Jump, High Jump and Soul Jump
	sets.precast.JA.Jump = {ammo={ name="Coiste Bodhar", augments={'Path: A',}},
		head="Peltast's Mezail +3",neck="Anu Torque",ear1="Sherida Earring",ear2={ name="Pel. Earring +1", augments={'System: 1 ID: 1676 Val: 0','Accuracy+14','Mag. Acc.+14','Crit.hit rate+5',}},
		body="Vishap Mail +2",hands="Vis. Fng. Gaunt. +2",ring1="Hetairoi Ring",ring2="Chirich Ring +1",
		back="Null Shawl",waist={ name="Sailfi Belt +1", augments={'Path: A',}},legs={ name="Gleti's Breeches", augments={'Path: A',}},feet="Vishap Greaves +2"} -- LINKTRI 2027-01-02: was Vishap Greaves +1 (+2: all Jumps Acc+20/Atk+24)
		-- original: head="Peltast's Mezail +2", body/hands/feet=Gleti's (owned, swapped for Jump TP+35/TP+30/Attack+22%), ring2="Niqmaddu Ring" (not owned), back="Brigantia's Mantle" (not owned), legs="Pelt. Cuissots +2"
	sets.precast.JA['Ancient Circle'] = {legs="Vishap Brais +2"} -- LINKTRI 2026-12-31: was Vishap Brais +1; original: legs="Pelt. Cuissots +2"
	sets.precast.JA['High Jump'] = {ammo={ name="Coiste Bodhar", augments={'Path: A',}},
		-- LINKTRI 2026-12-21: legs Gleti's Breeches (crit rate +7%, PDL+8%); was Pelt. Cuissots +3, whose +19% attack only applies to Spirit/Soul Jump
		head="Peltast's Mezail +3",neck="Anu Torque",ear1="Sherida Earring",ear2={ name="Pel. Earring +1", augments={'System: 1 ID: 1676 Val: 0','Accuracy+14','Mag. Acc.+14','Crit.hit rate+5',}},
		body="Vishap Mail +2",hands="Vis. Fng. Gaunt. +2",ring1="Hetairoi Ring",ring2="Chirich Ring +1",
		back="Null Shawl",waist={ name="Sailfi Belt +1", augments={'Path: A',}},legs={ name="Gleti's Breeches", augments={'Path: A',}},feet="Vishap Greaves +2"} -- LINKTRI 2027-01-02: was Vishap Greaves +1 (+2: all Jumps Acc+20/Atk+24)
		-- original: head="Peltast's Mezail +2", body/hands/feet=Gleti's (owned, swapped for Jump TP+35/TP+30/Attack+22%), ring2="Niqmaddu Ring" (not owned), back="Brigantia's Mantle" (not owned), legs="Pelt. Cuissots +2"
	sets.precast.JA['Soul Jump'] = {ammo={ name="Coiste Bodhar", augments={'Path: A',}},
		-- LINKTRI 2026-12-21: legs Gleti's Breeches (crit rate +7%, PDL+8%); was Pelt. Cuissots +3, whose +19% attack only applies to Spirit/Soul Jump
		head="Peltast's Mezail +3",neck="Anu Torque",ear1="Sherida Earring",ear2={ name="Pel. Earring +1", augments={'System: 1 ID: 1676 Val: 0','Accuracy+14','Mag. Acc.+14','Crit.hit rate+5',}},
		body="Vishap Mail +2",hands="Pel. Vambraces +3",ring1="Hetairoi Ring",ring2="Chirich Ring +1",
		back="Null Shawl",waist={ name="Sailfi Belt +1", augments={'Path: A',}},legs="Pelt. Cuissots +3",feet="Vishap Greaves +2"} -- LINKTRI 2027-01-02: was Vishap Greaves +1 (+2: all Jumps Acc+20/Atk+24)
		-- original: head="Peltast's Mezail +2", body="Pelt. Plackart +2", hands="Pel. Vambraces +2", ring2="Niqmaddu Ring" (not owned), back="Brigantia's Mantle" (not owned), legs="Pelt. Cuissots +2", feet="Pelt. Schyn. +2"
	sets.precast.JA['Spirit Jump'] = {ammo={ name="Coiste Bodhar", augments={'Path: A',}},
		head="Peltast's Mezail +3",neck="Anu Torque",ear1="Sherida Earring",ear2={ name="Pel. Earring +1", augments={'System: 1 ID: 1676 Val: 0','Accuracy+14','Mag. Acc.+14','Crit.hit rate+5',}},
		body="Vishap Mail +2",hands="Vis. Fng. Gaunt. +2",ring1="Hetairoi Ring",ring2="Chirich Ring +1",
		back="Null Shawl",waist={ name="Sailfi Belt +1", augments={'Path: A',}},legs="Pelt. Cuissots +3",feet="Pelt. Schyn. +3"}
		-- original: head="Peltast's Mezail +2", body/hands=Gleti's (owned, swapped for Jump TP+35/TP+30), ring2="Niqmaddu Ring" (not owned), back="Brigantia's Mantle" (not owned), legs="Pelt. Cuissots +2", feet="Pelt. Schyn. +2"
	sets.precast.JA['Super Jump'] = {}
	sets.precast.JA['Spirit Link'] = {head="Vishap Armet +2",hands="Pel. Vambraces +3",feet="Ptero. Greaves +3"} -- LINKTRI 2027-01-02: was Vishap Armet +1 (+2: Spirit Link+14). LINKTRI: + Ptero. Greaves +3 (enhances Empathy) -- original: head="Peltast's Mezail +2" (Armet +1 Spirit Link+12, Vambraces +3 Spirit Link+16%)
	sets.precast.JA['Call Wyvern'] = {body="Pelt. Plackart +3"} -- original: body="Pelt. Plackart +2"
	sets.precast.JA['Deep Breathing'] = {head="Ptero. Armet +3"} -- LINKTRI: enhances Deep Breathing. original: head="Peltast's Mezail +3" (no Deep Breathing stat)
	sets.precast.JA['Spirit Surge'] = {body="Ptero. Mail +3"} -- LINKTRI: enhances Spirit Surge. original: body="Pelt. Plackart +3"
	sets.precast.JA['Steady Wing'] = {}
	
	-- Breath sets
	sets.precast.JA['Restoring Breath'] = {back="Updraft Mantle",head="Ptero. Armet +3",feet="Ptero. Greaves +3"} -- LINKTRI: Ptero. Armet +3 Wyvern Breath+28, Ptero. Greaves +3 Wyvern HP+290 (breath potency scales with wyvern max HP), Updraft Wyvern HP+100. original: head="Peltast's Mezail +3"
	sets.precast.JA['Smiting Breath'] = {back="Updraft Mantle",head="Ptero. Armet +3",feet="Ptero. Greaves +3"} -- LINKTRI: Ptero. Armet +3 Wyvern Breath+28, Ptero. Greaves +3 Wyvern HP+290 (breath potency scales with wyvern max HP), Updraft Wyvern HP+100. original: head="Peltast's Mezail +3"
	sets.HealingBreath = {back="Updraft Mantle",head="Ptero. Armet +3",feet="Ptero. Greaves +3"} -- LINKTRI: Ptero. Armet +3 Wyvern Breath+28, Ptero. Greaves +3 Wyvern HP+290 (breath potency scales with wyvern max HP), Updraft Wyvern HP+100. original: head="Peltast's Mezail +3"
	-- LINKTRI: DRG.lua holds sets.SmitingBreath from aftercast until the breath lands; it was undefined, so the
	-- breath gear came off before Smiting Breath hit.
	sets.SmitingBreath = sets.precast.JA['Smiting Breath']

	-- Fast cast sets for spells (sides 2026-10-23: Alabaster ear1 / Etiolation ear2, Defending ring1 / Lebeche ring2)
	
	sets.precast.FC = {ammo="Impatiens",
		head="Null Masque",neck="Voltsurge Torque",ear1={ name="Alabaster Earring", augments={'Path: A',}},ear2="Etiolation Earring",
		body={ name="Nyame Mail", augments={'Path: B',}},hands={ name="Nyame Gauntlets", augments={'Path: B',}},ring1="Defending Ring",ring2="Lebeche Ring",
		back="Null Shawl",waist="Null Belt",legs="Limbo Trousers",feet={ name="Nyame Sollerets", augments={'Path: B',}}}
		-- original (not owned): head="Carmine Mask +1", ear1="Enchntr. Earring +1", ear2="Loquac. Earring" (stored), body=gear.taeon_pet_body (undefined), hands="Leyline Gloves",
		--   ring2="Prolix Ring", back="Moonlight Cape", waist="Flume Belt +1", legs="Founder's Hose", feet="Carmine Greaves +1"
	
	-- Waltz set (chr and vit)
	sets.precast.Waltz = {}
		
	-- Don't need any special gear for Healing Waltz.
	sets.precast.Waltz['Healing Waltz'] = {}

	sets.midcast.Cure = {}
	
	-- original (none owned): {neck="Phalaina Locket",hands="Buremte Gloves",ring2="Kunaji Ring",waist="Gishdubar Sash"}; Self_Refresh {waist="Gishdubar Sash"}
	sets.Self_Healing = {}
	sets.Cure_Received = {}
	sets.Self_Refresh = {}
	
	-- Midcast Sets
	sets.midcast.FastRecast = {ammo="Staunch Tathlum +1",
		head="Null Masque",neck="Voltsurge Torque",ear1={ name="Alabaster Earring", augments={'Path: A',}},ear2="Etiolation Earring",
		body={ name="Nyame Mail", augments={'Path: B',}},hands={ name="Nyame Gauntlets", augments={'Path: B',}},ring1="Defending Ring",ring2="Lebeche Ring",
		back="Null Shawl",waist="Null Belt",legs="Limbo Trousers",feet={ name="Nyame Sollerets", augments={'Path: B',}}}
		-- original (not owned): head="Carmine Mask +1", ear1="Enchntr. Earring +1", ear2="Loquac. Earring" (stored), body=gear.taeon_pet_body (undefined), hands="Leyline Gloves",
		--   ring2="Prolix Ring", back="Moonlight Cape", waist="Tempus Fugit", legs="Founder's Hose", feet="Carmine Greaves +1"
		
	-- Put HP+ gear and the AF head to make healing breath trigger more easily with this set.
	sets.midcast.HB_Trigger = set_combine(sets.midcast.FastRecast, {head="Peltast's Mezail +3"}) -- original: head="Peltast's Mezail +2"
	
	-- Weaponskill sets

	-- Default set for any weaponskill that isn't any more specifically defined
	-- Using Nyame for WSD bonus (Path B augments)
	sets.precast.WS = {ammo="Knobkierrie",
		head="Peltast's Mezail +3",neck="Shulmanu Collar",ear1={ name="Moonshade Earring", augments={'Attack+4','TP Bonus +250',}},ear2={ name="Pel. Earring +1", augments={'System: 1 ID: 1676 Val: 0','Accuracy+14','Mag. Acc.+14','Crit.hit rate+5',}},
		body={ name="Nyame Mail", augments={'Path: B',}},hands={ name="Nyame Gauntlets", augments={'Path: B',}},ring1="Ephramad's Ring",ring2="Epaminondas's Ring", -- 2026-12-08: WSD+5% (was Beithir Ring)
		back="Null Shawl",waist={ name="Sailfi Belt +1", augments={'Path: A',}},legs={ name="Nyame Flanchard", augments={'Path: B',}},feet={ name="Nyame Sollerets", augments={'Path: B',}}}
		-- original: head=Nyame Helm (owned; Mezail +3 is WSD+12/Atk+71), neck="Fotia Gorget", ring2="Niqmaddu Ring", back="Brigantia's Mantle", waist="Fotia Belt" (all not owned)
		
	sets.precast.WS.SomeAcc = set_combine(sets.precast.WS, {})
	-- original Acc/FullAcc: {neck="Shulmanu Collar"} (same neck as the base set, so they changed nothing)
	sets.precast.WS.Acc = set_combine(sets.precast.WS, {neck="Null Loop"})
	sets.precast.WS.FullAcc = set_combine(sets.precast.WS, {neck="Null Loop",waist="Null Belt"})
	sets.precast.WS.Fodder = set_combine(sets.precast.WS, {})
	
	-- Specific weaponskill sets.  Uses the base set if an appropriate WSMod version isn't found.
	-- Stardiver - Multi-hit WS, benefits from fTP bonus and DA
	-- Gleti's R30: each piece Attack+70/Acc+55 and PDL; Cuirass DA+10%, Breeches TA+5%, Boots STR+5
	sets.precast.WS['Stardiver'] = set_combine(sets.precast.WS, {
		head="Peltast's Mezail +3",
		body={ name="Gleti's Cuirass", augments={'Path: A',}},
		hands={ name="Gleti's Gauntlets", augments={'Path: A',}},
		legs={ name="Gleti's Breeches", augments={'Path: A',}},
		feet={ name="Gleti's Boots", augments={'Path: A',}}})
		-- original: head=Nyame Helm, feet=Nyame Sollerets (owned; Mezail +3 Atk+71/WSD+12, Gleti's Boots R30 Atk+70/PDL+5 for a 4-hit WS)
	sets.precast.WS['Stardiver'].SomeAcc = set_combine(sets.precast.WS['Stardiver'], {})
	sets.precast.WS['Stardiver'].Acc = set_combine(sets.precast.WS['Stardiver'], {neck="Null Loop"})
	sets.precast.WS['Stardiver'].FullAcc = set_combine(sets.precast.WS['Stardiver'].Acc, {waist="Null Belt"})  -- LINKTRI 2026-12-21: was missing (FullAcc fell back to no accuracy)
	sets.precast.WS['Stardiver'].Fodder = set_combine(sets.precast.WS['Stardiver'], {})

	-- Drakesbane - Crit-based WS
	sets.precast.WS['Drakesbane'] = set_combine(sets.precast.WS, {
		head={ name="Gleti's Mask", augments={'Path: A',}},
		body="Hjarrandi Breast.",
		hands={ name="Gleti's Gauntlets", augments={'Path: A',}},
		legs="Pelt. Cuissots +3",
		feet={ name="Gleti's Boots", augments={'Path: A',}}})
		-- original: legs=Gleti's Breeches (owned; Cuissots +3 trade crit rate 7% for crit damage +13% and DT-13%)
		-- Hjarrandi kept over Gleti's Cuirass R30: crit +13% vs +8%, and crit rate is what Drakesbane scales on
	sets.precast.WS['Drakesbane'].SomeAcc = set_combine(sets.precast.WS['Drakesbane'], {})
	sets.precast.WS['Drakesbane'].Acc = set_combine(sets.precast.WS['Drakesbane'], {neck="Null Loop"})
	sets.precast.WS['Drakesbane'].FullAcc = set_combine(sets.precast.WS['Drakesbane'].Acc, {waist="Null Belt"})  -- LINKTRI 2026-12-21: was missing
	sets.precast.WS['Drakesbane'].Fodder = set_combine(sets.precast.WS['Drakesbane'], {})

	-- Camlann's Torment - Single hit WS, pure WSD
	sets.precast.WS["Camlann's Torment"] = set_combine(sets.precast.WS, {
		back="Updraft Mantle"}) -- single hit: Attack+20 back over Null Shawl's DA; original also ear2="Ishvara Earring" (Pel. Earring +1 stays ear2; Ishvara is the ear1 max-TP swap)
	
	-- LINKTRI 2026-12-21: accuracy variants (Camlann's had none, so Acc/FullAcc used the no-accuracy set)
	sets.precast.WS["Camlann's Torment"].SomeAcc = set_combine(sets.precast.WS["Camlann's Torment"], {})
	sets.precast.WS["Camlann's Torment"].Acc = set_combine(sets.precast.WS["Camlann's Torment"], {neck="Null Loop"})
	sets.precast.WS["Camlann's Torment"].FullAcc = set_combine(sets.precast.WS["Camlann's Torment"].Acc, {waist="Null Belt"})
	sets.precast.WS["Camlann's Torment"].Fodder = set_combine(sets.precast.WS["Camlann's Torment"], {})
	
	-- Impulse Drive - 2-hit WS
	-- Impulse Drive: Shining One adds crit rate based on TP spent (plus Impulse Drive damage +40%),
	-- so it uses the Drakesbane crit set. original: set_combine(sets.precast.WS, {})
	sets.precast.WS['Impulse Drive'] = set_combine(sets.precast.WS['Drakesbane'], {})
	sets.precast.WS['Impulse Drive'].SomeAcc = set_combine(sets.precast.WS['Drakesbane'].SomeAcc, {})
	sets.precast.WS['Impulse Drive'].Acc = set_combine(sets.precast.WS['Drakesbane'].Acc, {})
	sets.precast.WS['Impulse Drive'].FullAcc = set_combine(sets.precast.WS['Drakesbane'].FullAcc, {})  -- LINKTRI 2026-12-21: was missing
	sets.precast.WS['Impulse Drive'].Fodder = set_combine(sets.precast.WS['Drakesbane'].Fodder, {})

	-- Savage Blade for Naegling
	sets.precast.WS['Savage Blade'] = set_combine(sets.precast.WS, {
		neck="Shulmanu Collar", -- original: neck="Rep. Plat. Medal" (not owned)
		waist={ name="Sailfi Belt +1", augments={'Path: A',}}})

	
	-- LINKTRI 2026-12-21: accuracy variants (Savage Blade had none)
	sets.precast.WS['Savage Blade'].SomeAcc = set_combine(sets.precast.WS['Savage Blade'], {})
	sets.precast.WS['Savage Blade'].Acc = set_combine(sets.precast.WS['Savage Blade'], {neck="Null Loop"})
	sets.precast.WS['Savage Blade'].FullAcc = set_combine(sets.precast.WS['Savage Blade'].Acc, {waist="Null Belt"})
	sets.precast.WS['Savage Blade'].Fodder = set_combine(sets.precast.WS['Savage Blade'], {})

	-- Sets to return to when not performing an action.
	
	-- Resting sets
	sets.resting = {}
	-- Idle sets - Adamantite Armor + Gleti's regain (2026-12-21)
	-- Idle sets - Updated with Nyame, Murky Ring, Alabaster Earring
	sets.idle = {ammo="Staunch Tathlum +1",
		head="Null Masque",neck="Bathy Choker +1",ear1={ name="Alabaster Earring", augments={'Path: A',}},ear2={ name="Odnowa Earring +1", augments={'Path: A',}},
		body="Adamantite Armor",hands="Gleti's Gauntlets",ring1="Chirich Ring +1",ring2={ name="Murky Ring", augments={'Path: A',}},
		back="Null Shawl",waist="Null Belt",legs="Gleti's Breeches",feet="Gleti's Boots"}
		-- LINKTRI 2026-12-21: Adamantite + Gleti's regain idle. DT: Adamantite 20, Null Masque 10, Murky 10, Alabaster 5,
		-- Telopanos Grip 4 (weapon set), Staunch 3 = 52%; Odnowa MDT-2 keeps magic at 50% on Naegling (no grip). Gleti's adds PDT-20 (physical 74%).
		-- Regain: Null Masque 2 + Gleti's hands 2 / legs 3 / feet 2 = 9 TP per tick. Regen: Bathy 3 + Null Belt 3 + Null Masque 3 + Chirich 2.
		-- Murky (ring2) replaces Defending + Shneddick: Sel puts sets.Kiting (Shneddick) on automatically while you move idle; Alt+F10 locks it on.
		-- previous: neck=Loricate Torque +1, body=Nyame Mail (Path B), hands=Pel. Vambraces +3, legs=Pelt. Cuissots +3, feet=Pelt. Schyn. +3
		
	sets.idle.Refresh = {ammo="Staunch Tathlum +1",
		head="Null Masque",neck="Bathy Choker +1",ear1={ name="Alabaster Earring", augments={'Path: A',}},ear2={ name="Odnowa Earring +1", augments={'Path: A',}},
		body="Adamantite Armor",hands="Gleti's Gauntlets",ring1="Chirich Ring +1",ring2={ name="Murky Ring", augments={'Path: A',}},
		back="Null Shawl",waist="Null Belt",legs="Gleti's Breeches",feet="Gleti's Boots"}
		-- LINKTRI 2026-12-21: Adamantite + Gleti's regain idle. DT: Adamantite 20, Null Masque 10, Murky 10, Alabaster 5,
		-- Telopanos Grip 4 (weapon set), Staunch 3 = 52%; Odnowa MDT-2 keeps magic at 50% on Naegling (no grip). Gleti's adds PDT-20 (physical 74%).
		-- Regain: Null Masque 2 + Gleti's hands 2 / legs 3 / feet 2 = 9 TP per tick. Regen: Bathy 3 + Null Belt 3 + Null Masque 3 + Chirich 2.
		-- Murky (ring2) replaces Defending + Shneddick: Sel puts sets.Kiting (Shneddick) on automatically while you move idle; Alt+F10 locks it on.
		-- previous: neck=Loricate Torque +1, body=Nyame Mail (Path B), hands=Pel. Vambraces +3, legs=Pelt. Cuissots +3, feet=Pelt. Schyn. +3

	-- Twilight Helm/Mail are not owned; these sets fall back to the idle/defense gear until you get them
	-- LINKTRI: Weakness set commented out (2026-10-17). Without it, Sel uses your normal idle set while weakened.
	-- To restore, uncomment the lines below; Sel-Include equips sets.idle.Weak automatically when it exists.
	-- sets.idle.Weak = set_combine(sets.idle, {head="Twilight Helm",body="Twilight Mail"})
		
	sets.idle.Reraise = set_combine(sets.idle, {head="Twilight Helm",body="Twilight Mail"})
	
	-- Defense sets - Updated with better DT gear
	sets.defense.PDT = {ammo="Staunch Tathlum +1",
		head={ name="Nyame Helm", augments={'Path: B',}},neck={ name="Loricate Torque +1", augments={'Path: A',}},ear1={ name="Alabaster Earring", augments={'Path: A',}},ear2={ name="Odnowa Earring +1", augments={'Path: A',}},
		body={ name="Nyame Mail", augments={'Path: B',}},hands={ name="Nyame Gauntlets", augments={'Path: B',}},ring1="Defending Ring",ring2={ name="Murky Ring", augments={'Path: A',}},
		back="Null Shawl",waist="Null Belt",legs={ name="Nyame Flanchard", augments={'Path: B',}},feet={ name="Nyame Sollerets", augments={'Path: B',}}}
		-- original: ear2="Chev. Earring +1" (not DRG-equippable), back="Moonlight Cape", waist="Flume Belt +1" (not owned)
		
	sets.defense.PDTReraise = set_combine(sets.defense.PDT, {head="Twilight Helm",body="Twilight Mail"})

	-- MDT/MEVA original: neck="Warder's Charm +1" (not owned)
	sets.defense.MDT = {ammo="Staunch Tathlum +1",
		head={ name="Nyame Helm", augments={'Path: B',}},neck="Null Loop",ear1={ name="Alabaster Earring", augments={'Path: A',}},ear2={ name="Odnowa Earring +1", augments={'Path: A',}},
		body={ name="Nyame Mail", augments={'Path: B',}},hands={ name="Nyame Gauntlets", augments={'Path: B',}},ring1="Defending Ring",ring2={ name="Murky Ring", augments={'Path: A',}},
		back="Null Shawl",waist="Null Belt",legs={ name="Nyame Flanchard", augments={'Path: B',}},feet={ name="Nyame Sollerets", augments={'Path: B',}}}
		-- original: ear2="Chev. Earring +1" (not DRG-equippable), back="Moonlight Cape", waist="Flume Belt +1" (not owned)
		
	sets.defense.MDTReraise = set_combine(sets.defense.MDT, {head="Twilight Helm",body="Twilight Mail"})
		
	sets.defense.MEVA = {ammo="Staunch Tathlum +1",
		head={ name="Nyame Helm", augments={'Path: B',}},neck="Null Loop",ear1={ name="Alabaster Earring", augments={'Path: A',}},ear2={ name="Odnowa Earring +1", augments={'Path: A',}},
		body={ name="Nyame Mail", augments={'Path: B',}},hands={ name="Nyame Gauntlets", augments={'Path: B',}},ring1="Defending Ring",ring2={ name="Murky Ring", augments={'Path: A',}},
		back="Null Shawl",waist="Null Belt",legs={ name="Nyame Flanchard", augments={'Path: B',}},feet={ name="Nyame Sollerets", augments={'Path: B',}}}
		-- original: ear2="Chev. Earring +1" (not DRG-equippable), back="Moonlight Cape", waist="Flume Belt +1" (not owned)

	-- LINKTRI: PorterPacker packing-safe set (same approach as WHM/BST). Equipped while idle within 6 yalms of a
	-- Porter Moogle so nothing on the PorterPacker DRG list (Peltast's +3, Vishap +1, Sulevia's +2, Flamma +2, ...)
	-- is being worn when it gets packed. Only non-slip gear here; weapons are left as they are.
	sets.packing = {ammo="Staunch Tathlum +1",
		head="Null Masque",neck={ name="Loricate Torque +1", augments={'Path: A',}},ear1={ name="Alabaster Earring", augments={'Path: A',}},ear2={ name="Odnowa Earring +1", augments={'Path: A',}},
		body={ name="Nyame Mail", augments={'Path: B',}},hands={ name="Nyame Gauntlets", augments={'Path: B',}},ring1="Defending Ring",ring2={ name="Murky Ring", augments={'Path: A',}},
		back="Null Shawl",waist="Null Belt",legs={ name="Nyame Flanchard", augments={'Path: B',}},feet={ name="Nyame Sollerets", augments={'Path: B',}}}

	sets.Kiting = {ring2="Shneddick Ring +1"}
	sets.Reraise = {head="Twilight Helm",body="Twilight Mail"}
	sets.buff.Doom = set_combine(sets.buff.Doom, {})
	sets.buff.Sleep = {} -- original: head="Frenzy Sallet" (not owned)
	
    -- Extra defense sets.  Apply these on top of melee or defense sets.
    sets.passive.MP = {} -- original: {ear2="Ethereal Earring",waist="Flume Belt +1"} (not owned)
    sets.passive.Twilight = {head="Twilight Helm", body="Twilight Mail"}
	sets.TreasureHunter = set_combine(sets.TreasureHunter, {})

	-- Equipped automatically when someone starts casting Phalanx II on you (Valorous Phalanx +21 total)
	sets.Phalanx_Received = {
		head={name="Valorous Mask", augments={'INT+12','Magic burst dmg.+7%','Phalanx +4','Accuracy+1 Attack+1',}},
		body={name="Valorous Mail", augments={'STR+5','Rng.Atk.+26','Phalanx +4',}},
		hands={name="Valorous Mitts", augments={'Enmity-4','Mag. Acc.+14 "Mag.Atk.Bns."+14','Phalanx +4','Accuracy+10 Attack+10',}},
		legs={name="Valorous Hose", augments={'Pet: Attack+11 Pet: Rng.Atk.+11','Magic burst dmg.+7%','Phalanx +4',}},
		feet={name="Valorous Greaves", augments={'Mag. Acc.+1','"Cure" spellcasting time -9%','Phalanx +5','Mag. Acc.+14 "Mag.Atk.Bns."+14',}}}
	
	-- Weapons sets - Geirrothr is highest DMG with Haste/Crit, Areadbhar for STP/skill
	sets.weapons.Geirrothr = {main="Geirrothr",sub = "Telopanos Grip"}  -- LINKTRI 2026-12-17: was "Utu Grip"
	sets.weapons.Areadbhar = {main="Areadbhar",sub = "Telopanos Grip"}  -- LINKTRI 2026-12-17: was "Utu Grip"
	sets.weapons.ShiningOne = {main="Shining One",sub = "Telopanos Grip"}  -- LINKTRI 2026-12-17: was "Utu Grip"
	sets.weapons.Trishula = {main="Trishula",sub = "Telopanos Grip"} -- not owned; removed from the Weapons cycle, kept for when you get it  -- LINKTRI 2026-12-17: was "Utu Grip"
	sets.weapons.Naegling = {main="Naegling",sub=""}

	-- Swap to these on Moonshade using WS if at 3000 TP
	-- Moonshade is ear1, so only ear1 swaps; Pel. Earring +1 stays in ear2 (sides 2026-10-23)
	-- original: MaxTP/DayMaxTPWSEars {ear1 Ishvara, ear2 Sherida}, Acc* {ear1 Mache, ear2 Telos}, DayWSEars ear2 Sherida
	sets.MaxTP = {ear1="Ishvara Earring",ear2={ name="Pel. Earring +1", augments={'System: 1 ID: 1676 Val: 0','Accuracy+14','Mag. Acc.+14','Crit.hit rate+5',}}}
	sets.AccMaxTP = {ear1="Mache Earring +1",ear2={ name="Pel. Earring +1", augments={'System: 1 ID: 1676 Val: 0','Accuracy+14','Mag. Acc.+14','Crit.hit rate+5',}}}
	sets.AccDayMaxTPWSEars = sets.AccMaxTP
	sets.DayMaxTPWSEars = sets.MaxTP
	sets.AccDayWSEars = sets.AccMaxTP
	sets.DayWSEars = {ear1={ name="Moonshade Earring", augments={'Attack+4','TP Bonus +250',}},ear2={ name="Pel. Earring +1", augments={'System: 1 ID: 1676 Val: 0','Accuracy+14','Mag. Acc.+14','Crit.hit rate+5',}}}
	
	-- Engaged sets

	-- Variations for TP weapon and (optional) offense/defense modes.  Code will fall back on previous
	-- sets if more refined versions aren't defined.
	-- If you create a set with both offense and defense modes, the offense mode should be first.
	-- EG: sets.engaged.Dagger.Accuracy.Evasion
	
	-- Normal melee group - Updated with Coiste Bodhar, Gleti gear, Sailfi Belt
	-- original (all engaged sets): ear2="Brutal Earring" (Normal/Fodder), ring2="Niqmaddu Ring", back="Brigantia's Mantle" (not owned)

	sets.engaged = {ammo={ name="Coiste Bodhar", augments={'Path: A',}},
		head={ name="Gleti's Mask", augments={'Path: A',}},neck="Anu Torque",ear1="Sherida Earring",ear2="Telos Earring",
		body={ name="Gleti's Cuirass", augments={'Path: A',}},hands={ name="Gleti's Gauntlets", augments={'Path: A',}},ring1="Chirich Ring +1",ring2="Chirich Ring +1",
		back="Null Shawl",waist={ name="Sailfi Belt +1", augments={'Path: A',}},legs={ name="Gleti's Breeches", augments={'Path: A',}},feet={ name="Gleti's Boots", augments={'Path: A',}}}
    sets.engaged.SomeAcc = {ammo={ name="Coiste Bodhar", augments={'Path: A',}},
		head={ name="Gleti's Mask", augments={'Path: A',}},neck="Shulmanu Collar",ear1="Sherida Earring",ear2="Telos Earring",
		body={ name="Gleti's Cuirass", augments={'Path: A',}},hands={ name="Gleti's Gauntlets", augments={'Path: A',}},ring1="Chirich Ring +1",ring2="Chirich Ring +1",
		back="Null Shawl",waist={ name="Sailfi Belt +1", augments={'Path: A',}},legs={ name="Gleti's Breeches", augments={'Path: A',}},feet={ name="Gleti's Boots", augments={'Path: A',}}}
	sets.engaged.Acc = {ammo={ name="Coiste Bodhar", augments={'Path: A',}},
		head={ name="Gleti's Mask", augments={'Path: A',}},neck="Null Loop",ear1="Mache Earring +1",ear2="Telos Earring",
		body={ name="Gleti's Cuirass", augments={'Path: A',}},hands={ name="Gleti's Gauntlets", augments={'Path: A',}},ring1="Chirich Ring +1",ring2="Chirich Ring +1",
		back="Null Shawl",waist={ name="Sailfi Belt +1", augments={'Path: A',}},legs={ name="Gleti's Breeches", augments={'Path: A',}},feet={ name="Gleti's Boots", augments={'Path: A',}}}
    sets.engaged.FullAcc = {ammo={ name="Coiste Bodhar", augments={'Path: A',}},
		head={ name="Gleti's Mask", augments={'Path: A',}},neck="Null Loop",ear1="Mache Earring +1",ear2="Telos Earring",
		body={ name="Gleti's Cuirass", augments={'Path: A',}},hands={ name="Gleti's Gauntlets", augments={'Path: A',}},ring1="Chirich Ring +1",ring2="Chirich Ring +1",
		back="Null Shawl",waist="Null Belt",legs={ name="Gleti's Breeches", augments={'Path: A',}},feet={ name="Gleti's Boots", augments={'Path: A',}}}
	-- LINKTRI 2026-12-21: Acc/FullAcc neck Null Loop (Acc+50, DT-5%, was Shulmanu Collar Acc+20); FullAcc waist Null Belt (Acc+30, was Sailfi Belt +1)
    sets.engaged.Fodder = {ammo={ name="Coiste Bodhar", augments={'Path: A',}},
		head={ name="Gleti's Mask", augments={'Path: A',}},neck="Anu Torque",ear1="Sherida Earring",ear2="Telos Earring",
		body={ name="Gleti's Cuirass", augments={'Path: A',}},hands={ name="Gleti's Gauntlets", augments={'Path: A',}},ring1="Chirich Ring +1",ring2="Chirich Ring +1",
		back="Null Shawl",waist={ name="Sailfi Belt +1", augments={'Path: A',}},legs={ name="Gleti's Breeches", augments={'Path: A',}},feet={ name="Gleti's Boots", augments={'Path: A',}}}

    sets.engaged.AM = {}
    sets.engaged.AM.SomeAcc = {}
	sets.engaged.AM.Acc = {}
    sets.engaged.AM.FullAcc = {}
    sets.engaged.AM.Fodder = {}
	
	-- PDT Hybrid sets - capped DT on five armor pieces + Defending Ring, everything else offense
	-- PDT-63% / MDT-57%: Gleti's Mask PDT6 (physical only), Hjarrandi 12, Vambraces +3 11, Cuissots +3 13, Schyn. +3 11, Defending 10
	-- original (all Nyame, DT-59%): head/body/hands/legs/feet=Nyame Path B, neck=Loricate Torque +1, ear1=Alabaster Earring,
	--   ring2="Niqmaddu Ring", back="Moonlight Cape" (not owned)
    sets.engaged.PDT = {ammo={ name="Coiste Bodhar", augments={'Path: A',}},
		head={ name="Gleti's Mask", augments={'Path: A',}},neck="Anu Torque",ear1="Sherida Earring",ear2="Telos Earring",
		body="Hjarrandi Breast.",hands="Pel. Vambraces +3",ring1="Defending Ring",ring2="Chirich Ring +1",
		back="Null Shawl",waist={ name="Sailfi Belt +1", augments={'Path: A',}},legs="Pelt. Cuissots +3",feet="Pelt. Schyn. +3"}
    sets.engaged.SomeAcc.PDT = set_combine(sets.engaged.PDT, {})
	sets.engaged.Acc.PDT = set_combine(sets.engaged.PDT, {neck="Null Loop"})  -- LINKTRI 2026-12-21: was Shulmanu Collar (Null Loop Acc+50 and DT-5%)
    sets.engaged.FullAcc.PDT = set_combine(sets.engaged.PDT, {neck="Null Loop",waist="Null Belt"})  -- LINKTRI 2026-12-21: was neck Shulmanu Collar only
    sets.engaged.Fodder.PDT = set_combine(sets.engaged.PDT, {})
	
    sets.engaged.AM.PDT = {}
    sets.engaged.AM.SomeAcc.PDT = {}
	sets.engaged.AM.Acc.PDT = {}
    sets.engaged.AM.FullAcc.PDT = {}
    sets.engaged.AM.Fodder.PDT = {}

end

-- LINKTRI: PorterPacker support (ported from the WHM/BST files). Sel runs user_job_customize_idle_set after
-- DRG.lua's own idle customization, so nothing in the job file is overridden.
near_porter = false

function near_porter_moogle()
	local mobs = windower.ffxi.get_mob_array()
	for i, mob in pairs(mobs) do
		-- mob.distance is squared yalms: < 36 means within 6 yalms
		if mob.name == "Porter Moogle" and mob.distance and mob.distance < 36 then
			return true
		end
	end
	return false
end

function user_job_customize_idle_set(idleSet)
	if near_porter_moogle() then
		if not near_porter then
			windower.add_to_chat(160, "Near Porter Moogle - Using packing gear")
			near_porter = true
		end
		return sets.packing
	elseif near_porter then
		windower.add_to_chat(160, "Left Porter Moogle area - Returning to normal gear")
		near_porter = false
	end
	return idleSet
end

-- Select default macro book on initial load or subjob change.
function select_default_macro_book()
    -- Default macro set/book
    if player.sub_job == 'WAR' then
        set_macro_page(1, 14)
    elseif player.sub_job == 'SAM' then
        set_macro_page(1, 14)
    elseif player.sub_job == 'BLU' then
        set_macro_page(1, 14)
    else
        set_macro_page(1, 14)
    end
end