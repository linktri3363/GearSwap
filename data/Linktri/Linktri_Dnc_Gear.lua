-- ======================================================================
-- ROLLER'S RING - Lucky 11 Roll Detection System
-- ======================================================================
lucky_11_rolls = {}
lucky_11_ring_slot = 'ring2'  -- Change to 'ring1' if you prefer

-- Map roll ability IDs to buff IDs
roll_ability_to_buff = {
    [98] = 310,   -- Fighter's Roll
    [99] = 311,   -- Monk's Roll
    [100] = 312,  -- Healer's Roll
    [101] = 313,  -- Wizard's Roll
    [102] = 314,  -- Warlock's Roll
    [103] = 315,  -- Rogue's Roll
    [104] = 316,  -- Gallant's Roll
    [105] = 317,  -- Chaos Roll
    [106] = 318,  -- Beast Roll
    [107] = 319,  -- Choral Roll
    [108] = 320,  -- Hunter's Roll
    [109] = 321,  -- Samurai Roll
    [110] = 322,  -- Ninja Roll
    [111] = 323,  -- Drachen Roll
    [112] = 324,  -- Evoker's Roll
    [113] = 325,  -- Magus's Roll
    [114] = 326,  -- Corsair's Roll
    [115] = 327,  -- Puppet Roll
    [116] = 328,  -- Dancer's Roll
    [117] = 329,  -- Scholar's Roll
    [118] = 330,  -- Bolter's Roll
    [119] = 331,  -- Caster's Roll
    [120] = 332,  -- Courser's Roll
    [121] = 333,  -- Blitzer's Roll
    [122] = 334,  -- Tactician's Roll
    [302] = 335,  -- Allies' Roll
    [303] = 336,  -- Miser's Roll
    [304] = 337,  -- Companion's Roll
    [305] = 338,  -- Avenger's Roll
    [390] = 600,  -- Naturalist's Roll
    [391] = 601,  -- Runeist's Roll
}

-- COR Roll ability IDs (for fast lookup)
cor_roll_set = {}
for id, _ in pairs(roll_ability_to_buff) do
    cor_roll_set[id] = true
end

-- Function to check if we have any Lucky 11 rolls active
function has_lucky_11_rolls()
    local player = windower.ffxi.get_player()
    if not player then return false end
    
    local current_time = os.time()
    
    for buff_id, roll_data in pairs(lucky_11_rolls) do
        -- Give a 3 second grace period for newly detected rolls (buff may not be in player.buffs yet)
        local grace_period = roll_data.detected_at and (current_time - roll_data.detected_at < 3)
        
        if not grace_period then
            local has_buff = false
            for _, buff in pairs(player.buffs) do
                if buff == buff_id then
                    has_buff = true
                    break
                end
            end
            if not has_buff then
                lucky_11_rolls[buff_id] = nil
            end
        end
    end
    
    for _ in pairs(lucky_11_rolls) do
        return true
    end
    return false
end

-- Register action event to detect roll numbers
windower.register_event('action', function(act)
    if act.category == 6 then
        if cor_roll_set[act.param] then
            local player = windower.ffxi.get_player()
            if not player then return end
            
            for _, target in pairs(act.targets) do
                if target.id == player.id then
                    local roll_num = target.actions[1].param
                    local roll_id = act.param
                    
                    local roll_name = "Unknown Roll"
                    if res.job_abilities[roll_id] then
                        roll_name = res.job_abilities[roll_id].en
                    end
                    
                    if roll_num == 11 then
                        local buff_id = roll_ability_to_buff[roll_id]
                        if buff_id then
                            lucky_11_rolls[buff_id] = {
                                roll_name = roll_name,
                                roll_number = roll_num,
                                detected_at = os.time(),
                            }
                            add_to_chat(122, '[Lucky 11] ' .. roll_name .. ' detected! Roller\'s Ring equipped.')
                            -- Delay to allow buff to appear in player.buffs before gear refresh
                            coroutine.schedule(function()
                                handle_equipping_gear(player.status)
                            end, 0.5)
                        end
                    end
                    break
                end
            end
        end
    end
end)

-- Setup vars that are user-dependent.  Can override this function in a sidecar file.
function user_job_setup()
    state.OffenseMode:options("Normal", "SomeAcc", "Acc", "FullAcc", "Fodder")
    state.HybridMode:options("Normal", "DTLite", "DTFull", "MEVA", "MDB", "Aminon")  -- LINKTRI 2026-12-20: added MEVA, MDB
    state.WeaponskillMode:options("Match", "Normal", "SomeAcc", "Acc", "FullAcc", "Fodder", "Proc")
    state.IdleMode:options("Normal", "Sphere")
    state.PhysicalDefenseMode:options("PDT")
    state.MagicalDefenseMode:options("MDT")
    state.ResistDefenseMode:options("MEVA")
    state.Weapons:options("MpuGandring", "MpuGleti", "Aeneas", "Aeolian", "Twashtar", "Ruthless", "Kleos", "Evisceration", "LowBuff", "Karambit", "Proc")
    
    state.Weapons:set("MpuGandring")
    state.ExtraMeleeMode = M {["description"] = "Extra Melee Mode", "None", "Suppa", "DWEarrings", "DWMax"}
    state.HoxneMode = M(false, 'Hoxne Ampulla Mode') -- LINKTRI: DA+100% enchantment mode; toggle via //gs c hoxne or Ctrl+Alt+H
    
    state.ContentMode = M{['description']='Content Mode', 'Auto', 'Odyssey', 'Sortie', 'General'}

    gear.stp_jse_back = { name="Senuna's Mantle", augments={'DEX+20','Accuracy+20 Attack+20','DEX+10','"Store TP"+10','Damage taken-5%',}}
    gear.wsd_jse_back = {name="Senuna's Mantle", augments={'DEX+20','Accuracy+20 Attack+20','DEX+10','Weapon skill damage +10%','Parrying rate+5%',}}

    -- Additional local binds
    send_command("bind @` gs c step")
    -- LINKTRI: Ctrl+Alt+Win+` and Alt+Win+` used to point at usealtstep/altstep, which DNC.lua
    -- doesn't define (Mote leftovers), so they did nothing. Repointed to AutoStepMode / DanceStance.
    send_command("bind ^!@` gs c cycle AutoStepMode")
    send_command("bind ^@` gs c cycle mainstep")
    send_command("bind !@` gs c cycle DanceStance")
    send_command('bind ^` input /ja "Saber Dance" <me>')
    send_command('bind !` input /ja "Fan Dance" <me>')
    send_command('bind ^\\\\ input /ja "Chocobo Jig II" <me>')
    send_command('bind !\\\\ input /ja "Spectral Jig" <me>')
    send_command('bind !backspace input /ja "Reverse Flourish" <me>')
    send_command('bind ^backspace input /ja "No Foot Rise" <me>')
    send_command("bind %~` gs c cycle SkillchainMode")
    send_command("bind ^f10 gs c cycle ContentMode")
	send_command('bind ^!a gs c pas2')   -- Ctrl+Alt+A triggers Aminon script (LINKTRI: moved off ^!p, which collided with PorterPacker's addon-managed Ctrl+Alt+P pack keybind)
	send_command('bind ^!h gs c hoxne')  -- Ctrl+Alt+H toggles Hoxne Ampulla mode (LINKTRI)

    select_default_macro_book()
end

-- Define sets and vars used by this job file.
function init_gear_sets()
    --------------------------------------
    -- Start defining the sets
    --------------------------------------

    sets.TreasureHunter = set_combine(sets.TreasureHunter, {})

    -- Extra Melee sets.  Apply these on top of melee sets.
    sets.Suppa = {ear1 = "Sherida Earring",ear2 = "Suppanomimi"}
    sets.DWEarrings = {ear1 = "Dudgeon Earring", ear2 = "Heartseeker Earring"}
    sets.DWMax = {
        ear1 = "Dudgeon Earring",           -- DW+7% (set bonus with Heartseeker)
        ear2 = "Heartseeker Earring",       -- DW+7% (set bonus with Dudgeon)
        body = "Macu. Casaque +3",          -- DW+11%
        back = { name="Toetapper Mantle", augments={'"Store TP"+3','"Dual Wield"+2','"Rev. Flourish"+30','Weapon skill damage +3%',}}, -- DW+2%
        waist = "Reiki Yotai"               -- DW+7% | Total gear DW: +34%
    }

    -- LINKTRI: Hoxne Ampulla mode overlay (toggle: //gs c hoxne, or Ctrl+Alt+H).
    -- With the enchantment active, DA is already capped at +100% from the ampulla alone, so
    -- every DA% on gear is wasted - and every DA proc costs 1,000 gil. Triple Attack procs
    -- are FREE (no charge) and hit harder, so this overlay strips all DA sources and stacks
    -- TA + raw stats instead. Ammo is intentionally absent from the overlay: the hoxne toggle
    -- equips the ampulla, auto-uses it once ready (hoxne_try_use), and disable()s the slot, so WS/waltz/step swaps can never unequip it
    -- (unequipping drops the buff until re-used).
    -- Deliberately unchanged: Sailfi Belt +1 (DA+5%) stays in WS sets since its STR+15 is still
    -- the best owned WS waist - its DA is just wasted. (Brutal Earring was retired from Evisceration for Odr.)
    sets.Hoxne = {
        ear1 = "Hoxne Earring",         -- All stats +15 at Mastery Rank 7 (replaces Sherida: DA+5%)
        ear2 = "Odr Earring",           -- DEX+10, Acc+10, Crit+5% (replaces Telos: DA+1%) - LINKTRI: sides swapped so Odr stays ear2
        ring2 = "Gere Ring",            -- STR+10, Atk+16, TA+5% - LINKTRI: sides swapped so Gere stays ring2
        ring1 = "Hetairoi Ring",        -- TA+2%, TA dmg+5, Crit+1%
        waist = "Cornelia's Belt"       -- Haste+10%, STR+10 (replaces Sailfi Belt +1: DA+5%)
    }

    -- Weapons sets
    sets.weapons.MpuGandring = {main = "Mpu Gandring",sub = "Centovente"}
	sets.weapons.MpuGleti = {main = "Mpu Gandring",sub = "Gleti's Knife"}
    sets.weapons.Aeneas = {main = "Aeneas", sub = "Centovente"} -- LINKTRI: was Qutrub Knife/Ethereal Dagger placeholder; actual Aeneas (Path A) owned. Centovente TP Bonus+1000 stacks with Aeneas TP Bonus+500 for Exenterator
    sets.weapons.Aeolian = {main = "Tauret", sub = "Aeneas"} -- LINKTRI: Malevolence is not DNC-equippable (game item data), so this set never equipped a main. Tauret: MAB+16, Magic Dmg+217, DEX/INT+15; Aeneas sub: Magic Dmg+155. Tauret is kept on a storage slip - unpack before using this set
    sets.weapons.Twashtar = {main = { name="Twashtar", augments={'Path: A',}},sub = "Centovente"}
    sets.weapons.Ruthless = {main = { name="Twashtar", augments={'Path: A',}},sub = "Centovente"} -- Same as Twashtar, optimized for Ruthless Stroke spam
    sets.weapons.Kleos = {main = "Tauret",sub = "Gleti's Knife"}
    sets.weapons.Evisceration = {main = "Tauret",sub = "Gleti's Knife"}
    sets.weapons.LowBuff = {main = "Mpu Gandring", sub = "Gleti's Knife"}
    sets.weapons.Karambit = {main = "Karambit"}
    sets.weapons.Proc = {main = "Twinned Blade", sub = "Gleti's Knife"}

    -- Precast Sets

    -- Precast sets to enhance JAs

    sets.precast.JA["No Foot Rise"] = {body="Horos Casaque +4"}

    sets.precast.JA["Trance"] = {head="Horos Tiara +4"}

    -- Enhanced Waltz set (chr and vit) - Optimized for Waltz Potency
    sets.precast.Waltz = {
        ammo = "Yamarang",
        head = "Horos Tiara +4",           -- Waltz potency +15%
        neck = "Etoile Gorget +2",         -- LINKTRI: CHR+25 beats Unmoving CHR+8/VIT+8; gear waltz potency already at the +50% cap
        ear1 = "Odnowa Earring +1",     -- LINKTRI: sides swapped to match idle (Odnowa ear1)
        ear2 = "Infused Earring",
        body = "Maxixi Casaque +4",        -- Waltz potency +19%
        hands = "Horos Bangles +4",        -- LINKTRI: +4 carries no waltz potency (comment was wrong); kept for CHR+38
        ring1 = { name="Murky Ring", augments={'Path: A',}},
        ring2 = "Cacoethic Ring +1",
        back={ name="Toetapper Mantle", augments={'"Store TP"+3','"Dual Wield"+2','"Rev. Flourish"+30','Weapon skill damage +3%',}},
        waist = "Chaac Belt",
        legs = "Dashing Subligar",
        feet = "Maxixi Toe Sh. +4"         -- Waltz potency +14%
    }

    -- LINKTRI: removed Vanya Robe (not DNC-equippable). Body now stays Maxixi Casaque +4 from the
    -- Waltz set: Waltz potency +19% and Waltz received +8%. Mummu Bonnet +2: Waltz received +9%.
    sets.Self_Waltz = {head = "Mummu Bonnet +2", ring2 = "Defending Ring", ammo = "Yamarang",} -- LINKTRI: ring1 -> ring2 so Defending keeps its side; now replaces Cacoethic (Acc only) instead of Murky (DT-10% either way)

    -- Don't need any special gear for Healing Waltz.
    sets.precast.Waltz["Healing Waltz"] = {ammo = "Yamarang"}

    sets.precast.Samba = {
        back = gear.stp_jse_back,
        head = "Maxixi Tiara +4"           
    }

    sets.precast.Jig = {
        feet = "Maxixi Toe Sh. +4",      
        legs = "Horos Tights +4"           
    }

    -- Enhanced Step set - Optimized for accuracy and step landing
    sets.precast.Step = {
        ammo = "Yamarang",              -- LINKTRI: Acc+15/MAcc+15 for step landing; Pebble added nothing
        head = "Maxixi Tiara +4",       -- Step Accuracy +35
        neck = "Etoile Gorget +2",
        ear1 = "Sherida Earring",    -- LINKTRI 2026-12-13: was Telos (Acc+10); Telos stays ear2 so it never swaps sides
        ear2 = "Macu. Earring +1",
        body = "Macu. Casaque +3",      -- Highest accuracy, DT-14%
        hands = "Maxixi Bangles +4",    -- Step Accuracy +40
        ring1 = "Chirich Ring +1",
        ring2 = "Chirich Ring +1",
        back = gear.stp_jse_back,
        waist = "Sailfi Belt +1",
        legs = "Gleti's Breeches",
        feet = "Horos Toe Sh. +4"       -- Step Accuracy +24, Step TP -20
    }

    -- LINKTRI: ammo removed (Paeapua is not DNC-equippable; no owned DNC enmity ammo).
    -- Rings upgraded: Pernicious (Enmity+5) and Supershear (Enmity+5) over Petrov (+4) and Vengeful (+3).
    sets.Enmity = {
        head = "Nyame Helm",
        neck = "Unmoving Collar",
        ear1 = "Trux Earring",
        ear2 = "Ishvara Earring", -- LINKTRI: sides swapped so this item keeps one ear/ring side across sets
        body = "Nyame Mail",
        hands = "Malignance Gloves",
        ring1 = "Pernicious Ring",
        ring2 = "Supershear Ring",
        back = gear.stp_jse_back,
        waist = "Chaac Belt",
        legs = "Nyame Flanchard",
        feet = "Malignance Boots"
    }

    sets.precast.JA.Provoke = sets.Enmity

    sets.precast.Flourish1 = {}
    sets.precast.Flourish1["Violent Flourish"] = {
        ammo = "Yamarang",              -- LINKTRI: Acc+15/MAcc+15 for stun landing; Pebble added nothing
        head = "Maculele Tiara +3",
        neck = "Etoile Gorget +2",
        ear1 = "Sherida Earring",    -- LINKTRI 2026-12-13: was Telos (Acc+10); Telos stays ear2 so it never swaps sides
        ear2 = "Macu. Earring +1",
        body = "Malignance Tabard",
        hands = "Maculele Bangles +3",
        ring1 = "Epona's Ring",
        ring2 = "Gere Ring",
        back = gear.stp_jse_back,
        waist = "Sailfi Belt +1",
        legs = "Gleti's Breeches",
        feet = "Macu. Toe Sh. +3"
    }

    sets.precast.Flourish1["Animated Flourish"] = sets.Enmity

    sets.precast.Flourish1["Desperate Flourish"] = {
        ammo = "Yamarang",              -- LINKTRI: Acc+15/MAcc+15 for gravity landing; Pebble added nothing
        head = "Maculele Tiara +3",
        neck = "Etoile Gorget +2",
        ear1 = "Sherida Earring",    -- LINKTRI 2026-12-13: was Telos (Acc+10); Telos stays ear2 so it never swaps sides
        ear2 = "Macu. Earring +1",
        body = "Malignance Tabard",
        hands = "Maculele Bangles +3",
        ring1 = "Epona's Ring",
        ring2 = "Gere Ring",
        back = gear.stp_jse_back,
        waist = "Sailfi Belt +1",
        legs = "Gleti's Breeches",
        feet = "Macu. Toe Sh. +3"
    }

    sets.precast.Flourish2 = {}
    sets.precast.Flourish2["Reverse Flourish"] = {
        back={ name="Toetapper Mantle", augments={'"Store TP"+3','"Dual Wield"+2','"Rev. Flourish"+30','Weapon skill damage +3%',}},
        hands = "Macu. Bangles +3"
    }

    sets.precast.Flourish3 = {}
    sets.precast.Flourish3["Striking Flourish"] = {
        body = "Macu. Casaque +3"
    }
    sets.precast.Flourish3["Climactic Flourish"] = {
        head = "Maculele Tiara +3"    -- Climactic Flourish: Crit rate +1%, Crit damage +31%
    }

    -- Fast cast sets for spells
    sets.precast.FC = {
        ammo = "Impatiens",
        head = "Maxixi Tiara +4",
        neck = "Voltsurge Torque",
        ear1 = "Etiolation Earring",
        ear2 = "Loquac. Earring",
        body = "Dread Jupon",
        hands = "Nyame Gauntlets",
        ring1 = { name="Murky Ring", augments={'Path: A',}},
        ring2 = "Lebeche Ring",
        legs = "Rawhide Trousers"
    }

    sets.precast.FC.Utsusemi = set_combine(sets.precast.FC, {neck = "Magoraga Beads"})

    -- Weaponskill sets
    -- Default set for any weaponskill that isn't any more specifically defined
    sets.precast.WS = {
        ammo = "Coiste Bodhar",
        head = "Maculele Tiara +3",
        neck = "Etoile Gorget +2",
        ear1 = "Moonshade Earring",
        ear2 = "Macu. Earring +1",
        body = "Nyame Mail",
        hands = "Maxixi Bangles +4",       
        ring1 = "Ilabrat Ring",
        ring2 = "Gere Ring",
        back = gear.wsd_jse_back,
        waist = "Sailfi Belt +1",
        legs = "Horos Tights +4",
        feet = "Nyame Sollerets"
    }

    sets.precast.WS.Acc = set_combine(sets.precast.WS, {
        ammo = "Crepuscular Pebble",
        neck = "Etoile Gorget +2",
        ear2 = "Macu. Earring +1",
        waist = "Sailfi Belt +1"
    })
    
    sets.precast.WS.FullAcc = set_combine(sets.precast.WS.Acc, {
        head = "Nyame Helm",
        hands = "Nyame Gauntlets"
    })
    
    sets.precast.WS.Proc = {
        ammo = "Coiste Bodhar",
        head = "Nyame Helm",
        neck = "Loricate Torque +1",
        ear1 = "Sherida Earring",       -- LINKTRI 2026-12-13: sides fixed so Telos stays ear2 (was ear1 Telos, ear2 Sanare; Sanare adds nothing to a WS)
        ear2 = "Telos Earring",         -- original: Brutal Earring (DA/STP only; Telos Acc+10 helps the proc WS land)
        body = "Nyame Mail",
        hands = "Nyame Gauntlets",
        ring1 = { name="Murky Ring", augments={'Path: A',}},
        ring2 = "Epona's Ring",
        back = gear.stp_jse_back,
        waist = "Chaac Belt",
        legs = "Horos Tights +4",
        feet = "Nyame Sollerets"
    }

    -- Specific weaponskill sets.  Uses the base set if an appropriate WSMod version isn't found.
    sets.precast.WS["Rudra's Storm"] = {
        ammo = "Oshasha's Treatise",    -- LINKTRI: single-hit WS; WSD+3% beats Pebble PDL+3% outside attack-capped content. Acc variant keeps Pebble
        head = "Maculele Tiara +3",
        neck = "Etoile Gorget +2",
        ear1 = "Moonshade Earring",
        ear2 = "Macu. Earring +1",
        body = "Nyame Mail",
        hands = "Maxixi Bangles +4",       
        ring1 = "Ilabrat Ring",
        ring2 = "Gere Ring",
        back = gear.wsd_jse_back,
        waist = "Sailfi Belt +1",
        legs = "Nyame Flanchard",       -- LINKTRI: WSD+11% (R25); high-buff PDL swap to Maculele Tights +3 handled in job_post_precast
        feet = "Nyame Sollerets"
    }
    
    
    sets.precast.WS["Ruthless Stroke"] = {
        ammo = "Oshasha's Treatise",    -- LINKTRI: single-hit WSD scaler; WSD+3% beats Coiste DA+3%
        head = "Maculele Tiara +3",
        neck = "Etoile Gorget +2",
        ear1 = "Moonshade Earring",
        ear2 = "Macu. Earring +1",
        body = "Nyame Mail",
        hands = "Maxixi Bangles +4",
        ring1 = "Ilabrat Ring",
        ring2 = "Gere Ring",
        back = gear.wsd_jse_back,
        waist = "Sailfi Belt +1",
        legs = "Horos Tights +4",
        feet = "Nyame Sollerets"
    }

    -- LINKTRI 2026-12-20: fixed Ruthless Stroke set for MEVA hybrid mode (equipped in place of the set above while
    -- HybridMode is MEVA). Full Nyame keeps WSD+Attack on the hit and gives DT-38% / Magic Evasion+674;
    -- Murky Ring + Staunch Tathlum take DT to 51%. Moonshade/Macu. earrings, Etoile and WSD cape stay; Carrier's Sash for elemental resistance.
    -- At 2750+ TP, ear1 becomes Sherida (Moonshade's TP Bonus would be wasted), same as the normal max-TP swap.
    sets.precast.WS["Ruthless Stroke"].MEVA = {
        ammo = "Staunch Tathlum +1",            -- DT-3%, resist all status +11
        head = "Nyame Helm",                    -- DT-7%, MEva+123, WSD (R25 B)
        neck = "Etoile Gorget +2",
        ear1 = "Moonshade Earring",
        ear2 = "Macu. Earring +1",
        body = "Nyame Mail",                    -- DT-9%, MEva+139
        hands = "Nyame Gauntlets",              -- DT-7%, MEva+112
        ring1 = { name="Murky Ring", augments={'Path: A',}}, -- DT-10%
        ring2 = "Gere Ring",
        back = gear.wsd_jse_back,               -- WSD+10%, DEX+30
        waist = "Carrier's Sash",              -- elemental resistance +15 to every element (LINKTRI 2026-12-20: was Sailfi Belt +1)
        legs = "Nyame Flanchard",               -- DT-8%, MEva+150, WSD+11%
        feet = "Nyame Sollerets"                -- DT-7%, MEva+150
    }

    sets.precast.WS["Rudra's Storm"].SomeAcc = set_combine(sets.precast.WS["Rudra's Storm"], {
        ear2 = "Macu. Earring +1"
    })
    
    sets.precast.WS["Rudra's Storm"].Acc = set_combine(sets.precast.WS["Rudra's Storm"], {
        ammo = "Crepuscular Pebble",
        ear2 = "Macu. Earring +1"
    })
    
    sets.precast.WS["Rudra's Storm"].FullAcc = set_combine(sets.precast.WS["Rudra's Storm"].Acc, {})
    sets.precast.WS["Rudra's Storm"].Fodder = set_combine(sets.precast.WS["Rudra's Storm"], {})

    sets.precast.WS["Shark Bite"] = {
        ammo = "Oshasha's Treatise",    -- LINKTRI: single-hit WS; WSD+3% beats Pebble PDL+3% outside attack-capped content. Acc variant keeps Pebble
        head = "Maculele Tiara +3",
        neck = "Etoile Gorget +2",
        ear1 = "Moonshade Earring",
        ear2 = "Macu. Earring +1",
        body = "Nyame Mail",
        hands = "Maxixi Bangles +4",       
        ring1 = "Ilabrat Ring",
        ring2 = "Gere Ring",
        back = gear.wsd_jse_back,
        waist = "Sailfi Belt +1",
        legs = "Nyame Flanchard",       -- LINKTRI: WSD+11% (R25); high-buff PDL swap to Maculele Tights +3 handled in job_post_precast
        feet = "Nyame Sollerets"
    }
    
    sets.precast.WS["Shark Bite"].SomeAcc = set_combine(sets.precast.WS["Shark Bite"], {
        ear2 = "Macu. Earring +1"
    })
    
    sets.precast.WS["Shark Bite"].Acc = set_combine(sets.precast.WS["Shark Bite"], {
        ammo = "Crepuscular Pebble",
        ear2 = "Macu. Earring +1"
    })
    
    sets.precast.WS["Shark Bite"].FullAcc = set_combine(sets.precast.WS["Shark Bite"].Acc, {})
    sets.precast.WS["Shark Bite"].Fodder = set_combine(sets.precast.WS["Shark Bite"], {})

    -- Optimized Evisceration set for critical hits with your available gear
    sets.precast.WS["Evisceration"] = {
        ammo = "Coiste Bodhar",
        head = "Gleti's Mask",              -- LINKTRI: Crit+5%, PDL+6%, Atk+70/Acc+55 at R30 (Blistering Sallet NQ has no crit rate)
        neck = "Asperity Necklace",
        ear1 = "Sherida Earring",
        ear2 = "Odr Earring",               -- LINKTRI: DEX+10, Crit+5% (replaces Brutal Earring: DA only)
        body = "Gleti's Cuirass",
        hands = "Gleti's Gauntlets",
        ring1 = "Ilabrat Ring",
        ring2 = "Gere Ring",
        back = gear.wsd_jse_back,
        waist = "Sailfi Belt +1",
        legs = "Gleti's Breeches",
        feet = "Gleti's Boots"
    }
    
    sets.precast.WS["Evisceration"].SomeAcc = set_combine(sets.precast.WS["Evisceration"], {
        neck = "Etoile Gorget +2"
    })
    
    sets.precast.WS["Evisceration"].Acc = set_combine(sets.precast.WS["Evisceration"], {
        head = "Maculele Tiara +3",
        neck = "Etoile Gorget +2"
    })
    
    sets.precast.WS["Evisceration"].FullAcc = set_combine(sets.precast.WS["Evisceration"].Acc, {
        body = "Nyame Mail",
        legs = "Nyame Flanchard"
    })
    sets.precast.WS["Evisceration"].Fodder = set_combine(sets.precast.WS["Evisceration"], {})

    -- Optimized Pyrrhic Kleos set
    sets.precast.WS["Pyrrhic Kleos"] = {
        ammo = "Coiste Bodhar",
        head = "Maculele Tiara +3",
        neck = "Asperity Necklace",
        ear1 = "Sherida Earring",
        ear2 = "Macu. Earring +1",
        body = "Horos Casaque +4",         
        hands = "Macu. Bangles +3",
        ring1 = "Ilabrat Ring",
        ring2 = "Gere Ring",
        back = gear.wsd_jse_back,
        waist = "Sailfi Belt +1",
        legs = "Nyame Flanchard",
        feet = "Nyame Sollerets"
    }
    
    sets.precast.WS["Pyrrhic Kleos"].SomeAcc = set_combine(sets.precast.WS["Pyrrhic Kleos"], {
        neck = "Etoile Gorget +2"
    })
    sets.precast.WS["Pyrrhic Kleos"].Acc = set_combine(sets.precast.WS["Pyrrhic Kleos"], {
        ammo = "Crepuscular Pebble",
        neck = "Etoile Gorget +2"
    })
    sets.precast.WS["Pyrrhic Kleos"].FullAcc = set_combine(sets.precast.WS["Pyrrhic Kleos"].Acc, {})
    sets.precast.WS["Pyrrhic Kleos"].Fodder = set_combine(sets.precast.WS["Pyrrhic Kleos"], {})

    -- Enhanced Exenterator set
    sets.precast.WS["Exenterator"] = {
        ammo = "Coiste Bodhar",         -- LINKTRI: multi-hit WS; DA+3% beats Pebble's PDL+3%
        head = "Maculele Tiara +3",
        neck = "Asperity Necklace",
        ear1 = "Sherida Earring",
        ear2 = "Macu. Earring +1",
        body = "Gleti's Cuirass",
        hands = "Gleti's Gauntlets",
        ring1 = "Ilabrat Ring",
        ring2 = "Gere Ring",
        back = gear.wsd_jse_back,
        waist = "Sailfi Belt +1",
        legs = "Maculele Tights +3",
        feet = "Nyame Sollerets"
    }

    sets.precast.WS["Aeolian Edge"] = {
        ammo = "Pemphredo Tathlum",     -- LINKTRI: INT+4, MAcc+8, MAB+4 (Seraphic Ampulla is not DNC-equippable)
        head = "Nyame Helm",
        neck = "Baetyl Pendant",
        ear1 = "Crematio Earring",
        ear2 = "Ishvara Earring", -- LINKTRI: sides swapped so this item keeps one ear/ring side across sets
        body = "Nyame Mail",
        hands = "Nyame Gauntlets",
        ring1 = "Ilabrat Ring",         -- LINKTRI: sides swapped (Ilabrat keeps ring1). DEX+10 for Aeolian Edge's DEX/INT mod (Dingir Ring is not DNC-equippable)
        ring2 = "Metamor. Ring +1",
        back = gear.wsd_jse_back,
        waist = "Orpheus's Sash",       -- LINKTRI: default; job_post_precast swaps in Hachirin-no-Obi on strong wind day/weather. .TH variant still applies Chaac Belt
        legs = "Nyame Flanchard",
        feet = "Nyame Sollerets"
    }

    sets.precast.WS["Aeolian Edge"].TH = set_combine(sets.precast.WS["Aeolian Edge"], sets.TreasureHunter)

    -- LINKTRI 2026-11-29: PDL sets for EB2 pDIF auto-swap (EB2-GearSwap.lua, included from Linktri-Globals).
    -- When EB2 says your hits on the target are capped (//eb pdif autoswap on), these pieces go on TOP of the
    -- weapon skill set chosen above. Capped = extra Attack/WSD-for-Attack is wasted; PDL raises the cap.
    -- Gear PDL multiplies the whole pDIF cap (BG-Wiki). Sortie earring stays in ear2 (not touched here).
    --   Etoile Gorget +2 PDL+10% · Macu. Earring +1 PDL+8% (already ear2) · Maculele Tights +3 PDL+10%
    --   Ephramad's Ring PDL+10% · Crepuscular Pebble PDL+3% · Gleti's PDL 5-9% per piece
    -- Every weapon skill not listed below gets the general pieces:
    sets.PDL = {
        neck = "Etoile Gorget +2",          -- PDL+10% (replaces Asperity Necklace / other necks)
        ring1 = "Ephramad's Ring",          -- PDL+10% (replaces Ilabrat Ring)
    }
    -- Single-hit WSD weapon skills: the WSD pieces lose less than PDL gains once capped
    sets.PDL["Rudra's Storm"] = {
        ammo = "Crepuscular Pebble",        -- PDL+3% vs Oshasha's WSD+3% (small gain when capped)
        legs = "Maculele Tights +3",        -- PDL+10% vs Nyame Flanchard WSD+11%
    }
    sets.PDL["Shark Bite"] = sets.PDL["Rudra's Storm"]
    sets.PDL["Ruthless Stroke"] = {
        ammo = "Crepuscular Pebble",        -- vs Oshasha's Treatise
        legs = "Maculele Tights +3",        -- vs Horos Tights +4
    }
    -- Multi-hit: WSD only boosts the first hit, PDL boosts every hit
    sets.PDL["Pyrrhic Kleos"] = {
        legs = "Maculele Tights +3",        -- vs Nyame Flanchard
    }
    sets.PDL["Exenterator"] = {}            -- general pieces only (legs already Maculele Tights +3)
    sets.PDL["Evisceration"] = {}           -- general pieces only (already full Gleti's)
    -- Magical weapon skill: PDL does nothing
    sets.PDL["Aeolian Edge"] = false

    -- Enhanced TP-based swapping sets
    sets.MaxTP = {
        ear1 = "Sherida Earring",
        ear2 = "Ishvara Earring" 
    }
    sets.AccMaxTP = {
        ear1 = "Sherida Earring",
        ear2 = "Macu. Earring +1"
    }

    -- WS-Specific High TP sets
    sets.MaxTP["Rudra's Storm"] = {
        ear1 = "Sherida Earring",
        ear2 = "Ishvara Earring",
        ring1 = "Ilabrat Ring",
        waist = "Sailfi Belt +1"
    }

    sets.AccMaxTP["Rudra's Storm"] = {
        ear1 = "Sherida Earring",
        ear2 = "Macu. Earring +1",
        ring1 = "Ilabrat Ring",
        waist = "Sailfi Belt +1"
    }

    sets.MaxTP["Pyrrhic Kleos"] = {
        ear1 = "Sherida Earring",
        ear2 = "Macu. Earring +1",
        ring2 = "Gere Ring",
        waist = "Sailfi Belt +1"
    }

    sets.MaxTP["Evisceration"] = {
        ear1 = "Sherida Earring",
        ear2 = "Odr Earring",               -- LINKTRI: was Brutal Earring
        ring1 = "Ephramad's Ring",
        waist = "Sailfi Belt +1"
    }

    sets.MaxTP["Shark Bite"] = {
        ear1 = "Sherida Earring",
        ear2 = "Ishvara Earring",
        ring1 = "Ilabrat Ring",
        waist = "Sailfi Belt +1"
    }
	
    sets.MaxTP["Ruthless Stroke"] = {
        ear1 = "Sherida Earring"  -- Swap Moonshade for Sherida at 3000 TP (STR/DEX+5, DA+5%); ear2 stays Macu. Earring +1 (PDL+8%).
                                  -- LINKTRI 2026-12-13: was Odr, which is ear2 everywhere else
    }

    sets.Skillchain = {
        hands = "Macu. Bangles +3"
    }

    -- Midcast Sets

    sets.midcast.FastRecast = {
        head = "Maxixi Tiara +4",
        neck = "Voltsurge Torque",
        ear1 = "Etiolation Earring",
        ear2 = "Loquac. Earring",
        body = "Dread Jupon",
        hands = "Nyame Gauntlets",
        ring1 = { name="Murky Ring", augments={'Path: A',}},
        ring2 = "Defending Ring",       -- LINKTRI: Kishar Ring is not DNC-equippable; no owned DNC ring helps recast, so DT-10%
        back = gear.stp_jse_back,
        waist = "Chaac Belt",
        legs = "Rawhide Trousers",
        feet = "Malignance Boots"
    }

    -- Specific spells
    sets.midcast.Utsusemi = set_combine(sets.midcast.FastRecast, {back = gear.stp_jse_back})

    -- Sets to return to when not performing an action.

    -- Resting sets
    sets.resting = {}
    sets.ExtraRegen = {}

    -- Idle sets

	sets.idle = {
			ammo = "Staunch Tathlum +1",              -- DT-3% (CHANGED)
			head = "Null Masque",                      -- DT-10%, Regen+3, Refresh+1, Regain+2 (LINKTRI: was Gleti's Mask PDT-6/Regain+2 - net regain unchanged, adds regen/refresh)
			neck = "Loricate Torque +1",               -- DT-6%
			ear1 = "Odnowa Earring +1",                -- DT-3%, MDT-1% (LINKTRI)
			ear2 = "Alabaster Earring",                -- DT-5%, Haste+5% (LINKTRI: idle now caps MDT as well as PDT; sides swapped to match DTLite ear2)
			body = "Gleti's Cuirass",                  -- PDT-9%, Regain+3
			hands = "Gleti's Gauntlets",               
			ring1 = { name="Murky Ring", augments={'Path: A',}}, -- DT-4%
			ring2 = "Defending Ring",                  -- DT-10% (CHANGED)
			back = gear.stp_jse_back,                  -- DT-5%
			waist = "Null Belt",                       -- MEva+30, Regen+3 (LINKTRI: was Carrier's Sash; swap back if stacking elemental resistance for specific content)
			legs = "Gleti's Breeches",                 -- PDT-8%, Regain+3
			feet = "Gleti's Boots"                     -- PDT-5%, Regain+2
		}

    sets.idle.Sphere = set_combine(sets.idle, {body = "Gleti's Cuirass"})

    -- Defense sets

    -- LINKTRI 2026-12-13: F10 rebuilt from full Nyame (59% DT, almost no offense) to DT-61% that keeps TP flowing.
    -- STP ~49, gear Haste ~37% (cap 25%), Dual Wield+11, Subtle Blow+14. Adamantite Armor (DT-20%) checked: it would let
    -- Alabaster go, but Macu. Casaque +3 (DT-14% plus DW/Subtle Blow/Acc+64/Atk+64) keeps far more of the job running.
    -- Was: Coiste / Nyame x5 / Loricate / Etiolation+Sanare / Murky+Epona's / JSE back / Chaac Belt.
    sets.defense.PDT = {
        ammo = "Coiste Bodhar",
        head = "Maculele Tiara +3",            -- Haste+8%, STP+10, Acc+61, Atk+71
        neck = "Null Loop",                    -- DT-5%, Acc+50
        ear1 = "Sherida Earring",              -- STP+5, DA+5%
        ear2 = "Alabaster Earring",            -- DT-5%, Haste+5%
        body = "Macu. Casaque +3",             -- DT-14%, Haste+4%, Dual Wield+11, Subtle Blow+14
        hands = "Malignance Gloves",           -- DT-5%, STP+12, Haste+4%
        ring1 = { name="Murky Ring", augments={'Path: A',}}, -- DT-10%
        ring2 = "Chirich Ring +1",             -- STP+4 (DT already capped, so no Defending Ring)
        back = gear.stp_jse_back,              -- DT-5%, STP+10
        waist = "Sailfi Belt +1",
        legs = "Malignance Tights",            -- DT-7%, STP+10, Haste+9%
        feet = "Macu. Toe Sh. +3"              -- DT-10%, STP+12, Haste+5%
    }                                          -- total DT-61% (cap 50%), so one piece can fail to swap and you're still capped

    -- LINKTRI 2026-12-13: MDT rebuilt around Adamantite Armor. Damage taken (which also cuts magic) 65% (cap 50%),
    -- Magic Def. Bonus +66 from gear (each point shaves magic damage further), gear Haste 28%, STP ~38.
    -- Was full Nyame + Loricate/Etiolation/Sanare/Murky/Epona's/JSE/Null Belt (DT-59%+MDT-3%, MDB+29).
    sets.defense.MDT = {
        ammo = "Coiste Bodhar",
        head = "Null Masque",                  -- DT-10%, MDB+8, Haste+10%, Regen/Refresh/Regain
        neck = "Null Loop",                    -- DT-5%, Acc+50
        ear1 = "Sherida Earring",              -- STP+5, DA+5%
        ear2 = "Alabaster Earring",            -- DT-5%, Haste+5%
        body = "Adamantite Armor",             -- DT-20%, MDB+20, HP+182
        hands = "Gleti's Gauntlets",           -- MDB+12, Haste+3%, Regain+2
        ring1 = { name="Murky Ring", augments={'Path: A',}}, -- DT-10%
        ring2 = "Chirich Ring +1",             -- STP+4 (already capped)
        back = gear.stp_jse_back,              -- DT-5%, STP+10
        waist = "Null Belt",                   -- MEva+30, MDB+3, Regen+3
        legs = "Gleti's Breeches",             -- MDB+14, Haste+5%, Regain+3
        feet = "Macu. Toe Sh. +3"              -- DT-10%, MDB+9, STP+12, Haste+5%
    }

    -- LINKTRI 2026-12-13: MEVA set (land fewer debuffs). DT-53% + MDT-3%, Magic Evasion ~769 from gear
    -- (was ~719), STP ~48, gear Haste 26%. Null Shawl (MEva+50, DA+7%, STP+7) replaces the DT cape;
    -- Malignance Gloves (STP+12) replace Nyame's; Nyame Sollerets (DT-7%) replace Malignance Boots to keep DT over 50.
    sets.defense.MEVA = {
        ammo = "Staunch Tathlum +1",           -- DT-3%, resist all status +11
        head = "Malignance Chapeau",           -- MEva+123, DT-6%, STP+8
        neck = "Loricate Torque +1",           -- DT-6%
        ear1 = "Etiolation Earring",           -- MDT-3%, resist Silence +15
        ear2 = "Sanare Earring",               -- MEva+6, MDB+4
        body = "Malignance Tabard",            -- MEva+139, DT-9%, STP+11
        hands = "Malignance Gloves",           -- MEva+112, DT-5%, STP+12
        ring1 = { name="Murky Ring", augments={'Path: A',}}, -- DT-10%
        ring2 = "Vengeful Ring",               -- MEva+9
        back = "Null Shawl",                   -- MEva+50, DA+7%, STP+7
        waist = "Carrier's Sash",              -- elemental resistance +15 to every element (LINKTRI 2026-12-20: was Null Belt, MEva+30)
        legs = "Malignance Tights",            -- MEva+150, DT-7%, STP+10, Haste+9%
        feet = "Nyame Sollerets"               -- MEva+150, DT-7%
    }

    sets.Kiting = {ring1 = "Shneddick Ring +1"}

    -- Engaged sets

    -- OPTIMIZED: Normal Mode - Pure Offense with natural DT (-33%)
    -- LINKTRI: legs now Malignance Tights. STP: 67, Haste: 30%, Multi-attack: DA+10%, TA+4%
    sets.engaged = {
        ammo = "Coiste Bodhar",
        head = "Maculele Tiara +3",            -- Haste+8%, STP+10, WSD+12%
        neck = "Etoile Gorget +2",
        ear1 = "Sherida Earring",              -- STP+5, DA+5%
        ear2 = "Macu. Earring +1",             -- Acc+15, STP+5, PDL+8% (LINKTRI 2026-12-16: was Telos Earring)
        body = "Duty Cyclas",                  -- DT-7%, DA+7%, Subtle Blow+7, Haste+4%, Acc+46 (LINKTRI 2026-12-23: was Horos Casaque +4, PDT-6% TA+4%)
        hands = "Malignance Gloves",           -- DT-5%, STP+12, Haste+4%
        ring1 = "Chirich Ring +1",             -- STP+4
        ring2 = "Chirich Ring +1",             -- STP+4
        back = gear.stp_jse_back,              -- DT-5%, STP+10
        waist = "Sailfi Belt +1",
        legs = "Duty Flanchard",               -- DT-6%, DA+6%, Subtle Blow+6, Haste+6% (LINKTRI 2026-12-23: was Malignance Tights, DT-7% STP+10)
        feet = "Macu. Toe Sh. +3"              -- DT-10%, STP+12, Haste+5%
    }

    -- OPTIMIZED: DTLite Mode - Balanced Defense (-33% DT)
    -- LINKTRI: with Alabaster Earring: ~32% DT, Haste 35% (overcapped), STP 62
    sets.engaged.DTLite = {
        ammo = "Coiste Bodhar",
        head = "Maculele Tiara +3",            -- Haste+8%, STP+10
        neck = "Etoile Gorget +2",
        ear1 = "Sherida Earring",              -- STP+5, DA+5%
        ear2 = "Alabaster Earring",            -- DT-5%, Haste+5% (LINKTRI: keeps DTLite defensively distinct now that Normal shares Malignance Tights; Acc variants still override to Macu. Earring +1)
        body = "Duty Cyclas",                  -- DT-7%, DA+7%, Subtle Blow+7, Haste+4%, Acc+46 (LINKTRI 2026-12-23: was Horos Casaque +4, PDT-6% TA+4%)
        hands = "Malignance Gloves",           -- DT-5%, STP+12, Haste+4%
        ring1 = "Chirich Ring +1",             -- STP+4
        ring2 = "Chirich Ring +1",             -- STP+4
        back = gear.stp_jse_back,              -- DT-5%, STP+10
        waist = "Sailfi Belt +1",
        legs = "Duty Flanchard",               -- DT-6%, DA+6%, Subtle Blow+6, Haste+6% (LINKTRI 2026-12-23: was Malignance Tights, DT-7% STP+10)
        feet = "Macu. Toe Sh. +3"              -- DT-10%, STP+12, Haste+5%
    }

    -- OPTIMIZED: DTFull Mode - Maximum Defense (DT capped -50%)
    -- LINKTRI revision: prior build totaled 52% DT (overcapped). Null Masque + Null Loop
    -- + Telos keeps the 50% cap while gaining +4% haste, ~+100 acc/macc, and an offensive ear.
    sets.engaged.DTFull = {
        ammo = "Coiste Bodhar",
        head = "Null Masque",                  -- DT-10%, Haste+10%, Acc+50 (LINKTRI: was Malignance Chapeau)
        neck = "Null Loop",                    -- DT-5%, Acc+50/MAcc+50 (LINKTRI: was Loricate Torque +1)
        ear1 = "Sherida Earring",              -- STP+5, DA+5%
        ear2 = "Macu. Earring +1",             -- Acc+15, STP+5, PDL+8% (LINKTRI 2026-12-16: was Telos Earring; DT unchanged, still capped)
        body = "Duty Cyclas",                  -- DT-7%, DA+7%, Subtle Blow+7, Haste+4%, Acc+46 (LINKTRI 2026-12-23: was Horos Casaque +4, PDT-6% TA+4%)
        hands = "Malignance Gloves",           -- DT-5%, STP+12, Haste+4%
        ring1 = "Chirich Ring +1",             -- STP+4 (LINKTRI: sides swapped so Defending stays ring2)
        ring2 = "Defending Ring",              -- DT-10%
        back = gear.stp_jse_back,              -- DT-5%, STP+10
        waist = "Sailfi Belt +1",
        legs = "Duty Flanchard",               -- DT-6%, DA+6%, Subtle Blow+6, Haste+6% (LINKTRI 2026-12-23: was Malignance Tights, DT-7% STP+10)
        feet = "Macu. Toe Sh. +3"              -- DT-10%, STP+12, Haste+5%
    }

    -- Accuracy Variants for Normal Mode
    sets.engaged.SomeAcc = set_combine(sets.engaged, {
        ear2 = "Macu. Earring +1"              -- Trade Telos for more accuracy
    })

    sets.engaged.Acc = set_combine(sets.engaged, {
        ammo = "Crepuscular Pebble",
        ear2 = "Macu. Earring +1",
        hands = "Maculele Bangles +3",         -- Acc+62 instead of STP
        ring1 = "Ilabrat Ring"                 -- Acc+10 instead of a Chirich (LINKTRI: ring2 -> ring1 so Ilabrat keeps its side)
    })

    sets.engaged.FullAcc = set_combine(sets.engaged.Acc, {
        body = "Malignance Tabard",            -- More accuracy
        legs = "Malignance Tights"             -- More accuracy
    })

    sets.engaged.Fodder = set_combine(sets.engaged, {})

    -- Accuracy Variants for DTLite Mode
    sets.engaged.DTLite.SomeAcc = set_combine(sets.engaged.DTLite, {
        ear2 = "Macu. Earring +1"
    })

    sets.engaged.DTLite.Acc = set_combine(sets.engaged.DTLite, {
        ammo = "Crepuscular Pebble",
        ear2 = "Macu. Earring +1",
        hands = "Maculele Bangles +3",
        ring1 = "Ilabrat Ring"                 -- LINKTRI: ring2 -> ring1 so Ilabrat keeps its side
    })

    sets.engaged.DTLite.FullAcc = set_combine(sets.engaged.DTLite.Acc, {
        body = "Malignance Tabard"
    })

    sets.engaged.DTLite.Fodder = set_combine(sets.engaged.DTLite, {})

    -- Accuracy Variants for DTFull Mode
    sets.engaged.DTFull.SomeAcc = set_combine(sets.engaged.DTFull, {})

    sets.engaged.DTFull.Acc = set_combine(sets.engaged.DTFull, {
        hands = "Maculele Bangles +3"
    })

    sets.engaged.DTFull.FullAcc = set_combine(sets.engaged.DTFull.Acc, {
        body = "Malignance Tabard"
    })

    sets.engaged.DTFull.Fodder = set_combine(sets.engaged.DTFull, {})

    -- LINKTRI 2026-12-20: MEVA hybrid mode (Ctrl+F9 cycle). Engaged in the MEVA set (DT-53% + MDT-3%, Magic Evasion ~769,
    -- STP ~48, Haste 26%) while weapon skills, steps and waltzes keep their own sets (F12 would put MEVA on those too).
    -- Weapon skills still get topped up to DT 50% by the DTFull weapon skill DT cap below.
    sets.engaged.MEVA = set_combine(sets.defense.MEVA, {})
    sets.engaged.MEVA.SomeAcc = set_combine(sets.engaged.MEVA, {neck = "Null Loop"})   -- Acc+50, DT-5% (was Loricate DT-6%): DT 52%
    sets.engaged.MEVA.Acc = sets.engaged.MEVA.SomeAcc
    sets.engaged.MEVA.FullAcc = sets.engaged.MEVA.SomeAcc
    sets.engaged.MEVA.Fodder = sets.engaged.MEVA

    -- LINKTRI 2026-12-20: MDB hybrid mode (Ctrl+F9 cycle), Linktri's Gleti's MDB engaged set.
    -- MDB+56, Magic Evasion ~559 (+15 every element from Carrier's Sash), PDT 63% / MDT 41%.
    sets.engaged.MDB = {
        ammo = "Coiste Bodhar",
        head = "Null Masque",                  -- DT-10%, MDB+8
        neck = "Etoile Gorget +2",
        ear1 = "Sherida Earring",
        ear2 = "Alabaster Earring",            -- DT-5%
        body = "Gleti's Cuirass",              -- PDT-9%, MDB+15
        hands = "Macu. Bangles +3",            -- DT-11%, MDB+6
        ring1 = { name="Murky Ring", augments={'Path: A',}}, -- DT-10% (kept on ring1 like the rest of the file)
        ring2 = "Moonlight Ring",              -- DT-5%
        back = "Null Shawl",                   -- Magic Evasion+50
        waist = "Carrier's Sash",              -- elemental resistance +15
        legs = "Gleti's Breeches",             -- PDT-8%, MDB+14
        feet = "Gleti's Boots",                -- PDT-5%, MDB+13
    }
    sets.engaged.MDB.SomeAcc = sets.engaged.MDB
    sets.engaged.MDB.Acc = sets.engaged.MDB
    sets.engaged.MDB.FullAcc = sets.engaged.MDB
    sets.engaged.MDB.Fodder = sets.engaged.MDB

    -- AMINON SORTIE MODE: Optimized for 4.9 yalm unengaged WS spam with Regal Gloves
    sets.engaged.Aminon = {
        ammo = "Staunch Tathlum +1",        -- DT -3%
        head = "Gleti's Mask",              -- Regain +2/tick, HP +147
        neck = "Loricate Torque +1",        -- DT -6%
        ear1 = "Odnowa Earring +1",         -- MDT -2%, HP conversion (LINKTRI 2026-12-13: sides swapped so Odnowa stays ear1, Sanare ear2)
        ear2 = "Sanare Earring",            -- MEVA
        body = "Macu. Casaque +3", 			-- DT -14%
        hands = "Regal Gloves",             -- Converts 20% damage to TP, DT +20%, HP +342, DEX +40, Acc +45
        ring1 = { name="Murky Ring", augments={'Path: A',}},
        ring2 = "Chirich Ring +1",          -- Store TP +10
        back = gear.stp_jse_back,          -- DT -5%, STP+10
        waist = "Sailfi Belt +1",           -- 
        legs = "Gleti's Breeches",          -- Regain +2/tick, HP +209, PDT -8%
        feet = "Gleti's Boots"              -- Regain +2/tick, HP +157, PDT -5%
    }

    sets.engaged.Aminon.SomeAcc = set_combine(sets.engaged.Aminon, {
        ear2 = "Macu. Earring +1"  -- Swap Odnowa for more accuracy if needed
    })

    sets.engaged.Aminon.Acc = set_combine(sets.engaged.Aminon, {
        head = "Maculele Tiara +3",  -- More accuracy than Gleti's
        ear2 = "Macu. Earring +1",
        ring2 = "Ilabrat Ring"  -- Trade Store TP for accuracy
    })

    sets.engaged.Aminon.FullAcc = set_combine(sets.engaged.Aminon.Acc, {
        body = "Horos Casaque +4"  -- Maximum accuracy
    })

    -- Buff sets: Gear that needs to be worn to actively enhance a current player buff.
    sets.buff["Saber Dance"] = {legs="Horos Tights +4"}      
    -- LINKTRI: trimmed overlay to head only. The ammo/body lines were overwriting WS pieces
    -- (Nyame Mail WSD+12%, Oshasha's Treatise) during every Climactic-boosted weaponskill;
    -- Horos Casaque +4 has no crit synergy. Maculele Tiara +3 is the actual Climactic piece.
    sets.buff["Climactic Flourish"] = {
        head = "Maculele Tiara +3"
    }
    sets.buff.Doom = set_combine(sets.buff.Doom, {})
    sets.buff.Sleep = {}
end

-- ======================================================================
-- LINKTRI MODIFICATION: Orpheus's Sash / Hachirin-no-Obi overlay for Aeolian Edge.
-- Ported from Linktri_Blu_Gear.lua (same live-validated tuning as BLM/BLU).
-- Orpheus's Sash: +15 at <=1.93 yalms, tapering to +1 at >=13 yalms.
-- Hachirin-no-Obi: +10 day match, +10 single weather, +25 double weather (stacks with day).
-- ======================================================================
local ORPHEUS_MIN_DIST = 1.93
local ORPHEUS_MAX_DIST = 13.0
local ORPHEUS_MIN_WORTH = 2

local function elemental_ws_waist(spell)
    local el = spell.element
    if not el or el == 'None' then return nil end

    local obi = 0
    if world.day_element == el then obi = obi + 10 end
    if world.weather_element == el then
        local intensity = 1
        if world.weather_id and gearswap and gearswap.res and gearswap.res.weather
                and gearswap.res.weather[world.weather_id] then
            intensity = gearswap.res.weather[world.weather_id].intensity or 1
        end
        obi = obi + (intensity == 2 and 25 or 10)
    end

    local dist = (spell.target and spell.target.distance) or 21
    local aff
    if dist <= ORPHEUS_MIN_DIST then
        aff = 15
    elseif dist >= ORPHEUS_MAX_DIST then
        aff = 1
    else
        aff = math.floor(15 - ((dist - ORPHEUS_MIN_DIST) * (14 / (ORPHEUS_MAX_DIST - ORPHEUS_MIN_DIST))))
    end

    if obi >= aff and obi > 0 then
        return "Hachirin-no-Obi"
    elseif aff >= ORPHEUS_MIN_WORTH then
        return "Orpheus's Sash"
    end
    return nil
end

-- ======================================================================
-- LINKTRI: Content detection for ContentMode "Auto".
-- Previously matched "Odyssey"/"Sheol"/"Sortie" in world.area, which no real zone name contains,
-- so Auto never fired. Zone names are from Windower resources (zones.lua):
--   Odyssey (Sheol): Walk of Echoes [P1] (298), Walk of Echoes [P2] (279)
--   Sortie:          Outer Ra'Kaznar [U1] (275), [U2] (133), [U3] (189)
-- Plain "Walk of Echoes" (182) is the old Walk of Echoes content and is deliberately excluded.
-- The old "2+ GEO/COR/BRD in party" check was removed: GearSwap's party table has no job
-- field, so it never counted anyone. Cycle ContentMode manually (Ctrl+F10) for other high-buff content.
-- ======================================================================
local ODYSSEY_ZONES = S{"Walk of Echoes [P1]", "Walk of Echoes [P2]"}
local SORTIE_ZONES = S{"Outer Ra'Kaznar [U1]", "Outer Ra'Kaznar [U2]", "Outer Ra'Kaznar [U3]"}

function current_content_area()
    local content_area = state.ContentMode and state.ContentMode.value or "Auto"
    if content_area == "Auto" then
        local area = world.area or ""
        if ODYSSEY_ZONES:contains(area) then
            return "Odyssey"
        elseif SORTIE_ZONES:contains(area) then
            return "Sortie"
        end
    end
    return content_area
end

function is_high_buff_situation()
    local content_area = current_content_area()
    return content_area == "Odyssey" or content_area == "Sortie"
end

-- LINKTRI: removed this file's get_effective_player_tp override. It replaced Sel's global version
-- (Sel-Utility) and only counted Moonshade, so Centovente (TP Bonus +1000) and Aeneas (aeonic +500)
-- were ignored and Moonshade was never swapped out at capped TP. A "Centovente at 2000+ TP" patch in
-- user_job_post_precast worked around that; Sel's version now covers it (and Aeneas) directly.
-- Also removed unused get_tp_threshold / get_custom_tp_set (never called) and check_party_buffs.

-- LINKTRI 2026-11-29: EB2 pDIF auto-swap filter (see EB2-GearSwap.lua). With Saber Dance up, keep the
-- legs the weapon skill set chose (Horos Tights +4 for Rudra's Storm, Step 4 below) instead of PDL legs.
function eb2_pdl_filter(spell, set)
    if state.Buff['Saber Dance'] and set.legs then
        local s = set_combine(set, {})
        s.legs = nil
        return s
    end
    return set
end

-- ======================================================================
-- JOB POST PRECAST - Content-aware WS gear optimization
-- Overrides DNC.lua's job_post_precast (gear file loads after). Replicates DNC.lua's
-- Moonshade/Climactic Flourish logic, then adds the Aeolian waist, ContentMode-aware PDL swaps
-- and the Saber Dance legs. LINKTRI: merged in user_job_post_precast, which repeated the
-- MaxTP, Ephramad's Ring and Climactic Flourish equips a second time.
-- Roller's Ring is NOT handled here - user_job_aftercast covers that.
-- ======================================================================
function job_post_precast(spell, spellMap, eventArgs)
    if spell.type ~= 'WeaponSkill' then return end

    -- Step 1: DNC.lua Moonshade swap - drop Moonshade when TP bonuses already reach the 3000 cap
    local WSset = standardize_set(get_precast_set(spell, spellMap))
    if WSset.ear1 == "Moonshade Earring" or WSset.ear2 == "Moonshade Earring" then
        if get_effective_player_tp(spell, WSset) > 3200 then
            local wsacc = check_ws_acc()
            if wsacc:contains('Acc') and not buffactive['Sneak Attack'] and sets.AccMaxTP then
                equip(sets.AccMaxTP[spell.english] or sets.AccMaxTP)
            elseif sets.MaxTP then
                equip(sets.MaxTP[spell.english] or sets.MaxTP)
            end
        end
    end

    -- Step 2: DNC.lua Climactic Flourish overlay
    if state.Buff['Climactic Flourish'] and sets.buff['Climactic Flourish'] then
        equip(sets.buff['Climactic Flourish'])
    end

    -- LINKTRI: Aeolian Edge waist - pick Orpheus's Sash or Hachirin-no-Obi per cast.
    -- Only when the selected set wears Orpheus, so the Treasure Hunter variant's Chaac Belt is kept.
    if spell.english == 'Aeolian Edge' and WSset.waist == "Orpheus's Sash" then
        local waist = elemental_ws_waist(spell)
        if waist then equip({waist = waist}) end
    end

    -- Step 3: ContentMode-aware PDL swaps for high-buff content (Odyssey/Sortie),
    -- where attack is high enough to hit the pDIF cap.
    -- LINKTRI 2026-11-29: now a FALLBACK. When EB2 has a pDIF verdict for this target, EB2 decides
    -- (sets.PDL above via EB2-GearSwap.lua); this only runs when EB2 has no verdict (not loaded,
    -- autoswap off, or still counting hits).
    local eb2_decides = EB2GS and EB2GS.pdif_decided and EB2GS.pdif_decided(spell)
    if is_high_buff_situation() and not eb2_decides then
        -- All WSs: Ephramad's Ring in ring1 for PDL+10% (Climactic Flourish set only touches head)
        equip({ring1 = "Ephramad's Ring"})

        -- LINKTRI: Rudra's Storm / Shark Bite / Ruthless Stroke base sets use Nyame Flanchard
        -- (WSD+11% R25), so high-buff swaps to Maculele Tights +3 for PDL+10%.
        -- Saber Dance active -> Horos Tights +4 instead (below).
        if spell.english == "Ruthless Stroke" or spell.english == "Rudra's Storm" or spell.english == "Shark Bite" then
            if not state.Buff['Saber Dance'] then
                equip({legs = "Maculele Tights +3"})
            end
        end
    end

    -- Step 4: Saber Dance + Rudra's Storm -> Horos Tights +4 (moved from user_job_post_precast)
    if state.Buff['Saber Dance'] and spell.english == "Rudra's Storm" then
        equip({legs = "Horos Tights +4"})
    end
end

-- ======================================================================
-- LINKTRI MODIFICATION: DTFull weaponskill DT cap
-- HybridMode (DTFull) only shapes engaged/TP gear; Sel only applies sets.precast.WS.DT in a full
-- DefenseMode. So in DTFull a weaponskill dropped to whatever DT its WS set had (often ~24%, and
-- physical-only on the Gleti's Evisceration set). This runs LAST in the precast chain (after
-- Moonshade/Climactic/Saber Dance/Ephramad/Skillchain overlays), reads the pending WS gear, and
-- swaps in DT pieces - cheapest damage loss first - until physical AND magical DT are both >= 50%.
-- Values {DT, PDT, MDT} are from the game client item data; Gleti's armor is physical-only.
-- REVERT: delete this block (extra_user_post_precast is otherwise unused).
-- ======================================================================
local WS_DT_SLOTS = {'ammo','head','neck','left_ear','right_ear','body','hands','left_ring','right_ring','back','waist','legs','feet'}
local WS_DT_VALUES = {
    ["Nyame Helm"]={7,0,0}, ["Nyame Mail"]={9,0,0}, ["Nyame Gauntlets"]={7,0,0},
    ["Nyame Flanchard"]={8,0,0}, ["Nyame Sollerets"]={7,0,0},
    ["Gleti's Mask"]={0,6,0}, ["Gleti's Cuirass"]={0,9,0}, ["Gleti's Gauntlets"]={0,7,0},
    ["Gleti's Breeches"]={0,8,0}, ["Gleti's Boots"]={0,5,0}, ["Horos Casaque +4"]={0,6,0}, ["Duty Cyclas"]={7,0,0}, ["Duty Flanchard"]={6,0,0},
    ["Macu. Casaque +3"]={14,0,0}, ["Macu. Bangles +3"]={11,0,0}, ["Maculele Bangles +3"]={11,0,0},
    ["Macu. Toe Sh. +3"]={10,0,0},
    ["Malignance Chapeau"]={6,0,0}, ["Malignance Tabard"]={9,0,0}, ["Malignance Gloves"]={5,0,0},
    ["Malignance Tights"]={7,0,0}, ["Malignance Boots"]={4,0,0},
    ["Null Masque"]={10,0,0}, ["Null Loop"]={5,0,0}, ["Loricate Torque +1"]={6,0,0},
    ["Alabaster Earring"]={5,0,0}, ["Odnowa Earring +1"]={0,0,2}, ["Etiolation Earring"]={0,0,3},
    ["Defending Ring"]={10,0,0}, ["Murky Ring"]={10,0,0},
    ["Crepuscular Pebble"]={3,0,0}, ["Staunch Tathlum +1"]={3,0,0},
}
-- Fill order = least damage lost first. Rings go before armor; Nyame armor keeps WSD on the slots it
-- takes over; head is last so Maculele Tiara +3 (Climactic Flourish / WSD) is the final thing traded.
local WS_DT_FILL = {
    {'right_ring', 'Defending Ring'},
    {'left_ring',  { name="Murky Ring", augments={'Path: A',}}},
    {'neck',       'Null Loop'},
    {'ammo',       'Crepuscular Pebble'},
    {'legs',       'Nyame Flanchard'},
    {'feet',       'Nyame Sollerets'},
    {'body',       'Nyame Mail'},
    {'hands',      'Nyame Gauntlets'},
    {'head',       'Nyame Helm'},
}

local function ws_dt_name(item)
    if type(item) == 'table' then return item.name end
    return item
end

local function ws_dt_of(item)
    local name = ws_dt_name(item)
    if not name or name == '' or name == 'empty' then return 0,0,0 end
    if name == "Senuna's Mantle" then
        -- Only the Store TP cape carries the "Damage taken-5%" augment.
        if type(item) == 'table' and item.augments then
            for _,a in ipairs(item.augments) do
                if a == 'Damage taken-5%' then return 5,0,0 end
            end
        end
        return 0,0,0
    end
    local v = WS_DT_VALUES[name]
    if not v then return 0,0,0 end
    return v[1], v[2], v[3]
end

function ws_dt_cap()
    local pending = (gearswap and gearswap.equip_list) or {}
    local eff = {}
    for _,slot in ipairs(WS_DT_SLOTS) do
        eff[slot] = pending[slot] or player.equipment[slot]
    end

    local function totals()
        local phys, mag = 0, 0
        for _,slot in ipairs(WS_DT_SLOTS) do
            local d, pd, md = ws_dt_of(eff[slot])
            phys = phys + d + pd
            mag = mag + d + md
        end
        return phys, mag
    end
    local function score(p, m) return math.min(p, 50) + math.min(m, 50) end

    local phys, mag = totals()
    for _,f in ipairs(WS_DT_FILL) do
        if phys >= 50 and mag >= 50 then break end
        local slot, item = f[1], f[2]
        local other = (slot == 'left_ring' and 'right_ring') or (slot == 'right_ring' and 'left_ring') or nil
        -- Never ask for the same ring in both ring slots.
        if not (other and ws_dt_name(eff[other]) == ws_dt_name(item)) then
            local old = eff[slot]
            eff[slot] = item
            local np, nm = totals()
            if score(np, nm) > score(phys, mag) then
                equip({[slot] = item})
                phys, mag = np, nm
            else
                eff[slot] = old
            end
        end
    end
    return phys, mag
end

function extra_user_post_precast(spell, spellMap, eventArgs)
    if spell.type == 'WeaponSkill' and state.HybridMode.value == 'MEVA'
            and sets.precast.WS[spell.english] and rawget(sets.precast.WS[spell.english], 'MEVA') then
        -- LINKTRI 2026-12-20: weapon skills with a fixed MEVA set use it as-is (Ruthless Stroke)
        local meva_set = sets.precast.WS[spell.english].MEVA
        if player.tp >= 2750 then meva_set = set_combine(meva_set, {ear1 = "Sherida Earring"}) end
        equip(meva_set)
        return
    end
    if spell.type == 'WeaponSkill' and (state.HybridMode.value == 'DTFull' or state.HybridMode.value == 'MEVA' or state.HybridMode.value == 'MDB') then
        ws_dt_cap()
    end
end

-- ======================================================================
-- LINKTRI: AutoStepMode fix - replaces DNC.lua's check_step (called from its job_tick).
-- DNC.lua's engaged-only test was `not player.status == 'Engaged'`, which is always false, so the
-- engaged requirement never applied, and it also stepped with too little TP.
-- Now: auto-steps only while engaged - EXCEPT in Aminon HybridMode, which fights unengaged at range,
-- so there it still auto-steps unengaged as long as you're in combat with a monster targeted.
-- Also requires enough TP for the step (step_cost()).
-- Only affects AutoStepMode (Ctrl+Alt+Win+`). Manual steps (Win+` / macros) are untouched and
-- work engaged or unengaged as before.
-- ======================================================================
function check_step()
    if state.AutoStepMode.value == 'Off' or moving then return false end
    if not (player.target and player.target.type == "MONSTER") then return false end
    if not in_combat then return false end
    if autostep_engaged_only and player.status ~= 'Engaged' and state.HybridMode.value ~= 'Aminon' then
        return false
    end
    if player.tp < step_cost() then return false end

    local abil_recasts = windower.ffxi.get_ability_recasts()
    if abil_recasts[220] > latency then
        return false
    elseif state.AutoStepMode.value == 'Main' then
        do_step()
    elseif state.AutoStepMode.value == 'Cycle' then
        do_step('cycle')
    end
    return false
end

-- ======================================================================
-- RANGE ENGAGE FIX - Force engaged gear even when outside auto-attack range
-- ======================================================================

-- Force engaged gear when status changes to Engaged
function job_status_change(newStatus, oldStatus)
    if newStatus == 'Engaged' then
        handle_equipping_gear(player.status)
    end
end

-- Force gear update after weaponskills at range
-- LINKTRI: renamed from job_aftercast, which replaced DNC.lua's job_aftercast and silently disabled
-- its CycleStep rotation (gs c step) and the auto Reverse Flourish after a Climactic Flourish WS.
-- Sel runs job_aftercast (DNC.lua) first, then this.
function user_job_aftercast(spell, spellMap, eventArgs)
    if spell.type == 'WeaponSkill' and player.status == 'Engaged' then
        -- After WS completes, re-equip melee set (which includes Roller's Ring via customize_melee_set)
        coroutine.schedule(function()
            if player.status == 'Engaged' then
                handle_equipping_gear(player.status)
            end
        end, 0.5)
    elseif has_lucky_11_rolls() and spell.type ~= 'WeaponSkill' then
        -- Re-equip Roller's Ring after non-WS actions if Lucky 11 roll active
        coroutine.schedule(function()
            if player.status == 'Engaged' then
                handle_equipping_gear(player.status)
            else
                equip({[lucky_11_ring_slot] = "Roller's Ring"})
            end
        end, 0.3)
    end
end

-- Enhanced step accuracy based on current conditions
function user_job_customize_idle_set(idleSet)
    -- AMINON RANGE FIX: When engaged but outside melee range, GearSwap may use idle set
    -- Force FULL Aminon engaged set when status is Engaged and HybridMode is Aminon
    if player.status == 'Engaged' and state.HybridMode.value == 'Aminon' then
        -- Force the complete Aminon set, not just combine
        idleSet = sets.engaged.Aminon
        -- Apply accuracy variant if needed
        if state.OffenseMode.value == 'SomeAcc' and sets.engaged.Aminon.SomeAcc then
            idleSet = set_combine(idleSet, sets.engaged.Aminon.SomeAcc)
        elseif state.OffenseMode.value == 'Acc' and sets.engaged.Aminon.Acc then
            idleSet = set_combine(idleSet, sets.engaged.Aminon.Acc)
        elseif state.OffenseMode.value == 'FullAcc' and sets.engaged.Aminon.FullAcc then
            idleSet = set_combine(idleSet, sets.engaged.Aminon.FullAcc)
        end
    end
    
    -- Equip Roller's Ring if we have Lucky 11 rolls active
    if has_lucky_11_rolls() then
        idleSet = set_combine(idleSet, {[lucky_11_ring_slot] = "Roller's Ring"})
    end
    
    return idleSet
end

-- LINKTRI: removed job_customize_idle_set wrapper. Sel already calls user_job_customize_idle_set,
-- so the wrapper ran it twice and replaced DNC.lua's job_customize_idle_set.

function user_job_customize_melee_set(meleeSet)
    -- AMINON MODE: Force Aminon gear regardless of DW/haste tier
    if state.HybridMode.value == 'Aminon' then
        meleeSet = set_combine(meleeSet, sets.engaged.Aminon)
        -- Apply accuracy variant if needed
        if state.OffenseMode.value == 'SomeAcc' and sets.engaged.Aminon.SomeAcc then
            meleeSet = set_combine(meleeSet, sets.engaged.Aminon.SomeAcc)
        elseif state.OffenseMode.value == 'Acc' and sets.engaged.Aminon.Acc then
            meleeSet = set_combine(meleeSet, sets.engaged.Aminon.Acc)
        elseif state.OffenseMode.value == 'FullAcc' and sets.engaged.Aminon.FullAcc then
            meleeSet = set_combine(meleeSet, sets.engaged.Aminon.FullAcc)
        end
    end

    -- LINKTRI: DefenseMode Saber Dance / Climactic Flourish overlays removed here - DNC.lua's
    -- job_customize_melee_set applies them (it now runs, since the wrapper below was removed).

    -- Content-specific adjustments
    -- LINKTRI: gated to Normal/DTLite with no DefenseMode. Ungated, a manual ContentMode of
    -- "Odyssey" put Ilabrat Ring over DTFull's Defending Ring (DT-10%), dropping the capped
    -- DT-50% set to ~DT-42%, and over Aminon's Murky Ring. Same gating as the Hoxne overlay.
    if current_content_area() == "Odyssey" and state.DefenseMode.value == 'None'
            and (state.HybridMode.value == 'Normal' or state.HybridMode.value == 'DTLite') then
        meleeSet = set_combine(meleeSet, {
            ring1 = "Ilabrat Ring"             -- More accuracy for Odyssey
        })
    end
    
    -- LINKTRI: Hoxne Ampulla overlay. Applied after ContentMode so its rings win, but before
    -- Roller's Ring so a Lucky 11 ring still takes priority. Gated to Normal/DTLite with no
    -- DefenseMode so it can't overwrite Defending Ring in DTFull or the Aminon/defense builds.
    if state.HoxneMode and state.HoxneMode.value and state.DefenseMode.value == 'None'
            and (state.HybridMode.value == 'Normal' or state.HybridMode.value == 'DTLite') then
        meleeSet = set_combine(meleeSet, sets.Hoxne)
    end

    -- Equip Roller's Ring if we have Lucky 11 rolls active
    if has_lucky_11_rolls() then
        meleeSet = set_combine(meleeSet, {[lucky_11_ring_slot] = "Roller's Ring"})
    end
    
    return meleeSet
end

-- LINKTRI: removed job_customize_melee_set wrapper. Sel already calls user_job_customize_melee_set,
-- so the wrapper ran it twice and replaced DNC.lua's job_customize_melee_set.

-- ======================================================================
-- LINKTRI MODIFICATION: Hoxne Ampulla auto-use.
-- Game item data: the ampulla must be worn 5s before it can be used, with a 60s recast.
-- Polls the item's own ready flag (Sel's get_usable_item extdata) once a second and
-- uses it the moment it's ready. Deliberately NOT Sel's useItem system: that one moves
-- the item to the satchel and unlocks the slot afterward, which would drop the buff.
-- ======================================================================
local HOXNE_MAX_TRIES = 15      -- 5s equip delay + margin for being mid-action

function hoxne_try_use(attempt)
    attempt = attempt or 1
    if not (state.HoxneMode and state.HoxneMode.value) then return end
    if player.equipment.ammo ~= "Hoxne Ampulla" then
        add_to_chat(123, 'Hoxne: ampulla is not equipped - not using it.')
        return
    end

    local item = get_usable_item("Hoxne Ampulla")
    if item and item.usable and not midaction() then
        windower.chat.input('/item "Hoxne Ampulla" <me>')
        add_to_chat(122, 'Hoxne: using Hoxne Ampulla (DA+100%, 1,000g per DA proc).')
    elseif attempt < HOXNE_MAX_TRIES then
        coroutine.schedule(function() hoxne_try_use(attempt + 1) end, 1)
    else
        add_to_chat(123, 'Hoxne: ampulla still not ready (recast is 60s). Use it manually or toggle Hoxne mode again.')
    end
end

-- Zoning drops the enchantment; re-use the ampulla once loaded in if Hoxne mode is still on.
function user_job_zone_change(new_id, old_id)
    if state.HoxneMode and state.HoxneMode.value then
        coroutine.schedule(function() hoxne_try_use(1) end, 8)
    end
end

-- Enhanced self command for new toggles
function user_job_self_command(commandArgs, eventArgs)
    if commandArgs[1]:lower() == 'contentmode' then
        state.ContentMode:cycle()
        add_to_chat(122, 'Content Mode: '..state.ContentMode.value)
        eventArgs.handled = true
	elseif commandArgs[1]:lower() == 'pas2' then
        windower.send_command('exec AminonDNC.txt')
        add_to_chat(122, 'Getting jiggy! Go on Chainspell TP Denial!')
        eventArgs.handled = true
    -- LINKTRI: Hoxne Ampulla mode toggle. Locks the ammo slot while active so gear swaps
    -- can never unequip the ampulla (which would drop the DA+100% buff).
    elseif commandArgs[1]:lower() == 'hoxne' then
        state.HoxneMode:toggle()
        if state.HoxneMode.value then
            enable('ammo')
            equip({ammo = "Hoxne Ampulla"})
            disable('ammo')
            add_to_chat(122, 'Hoxne Ampulla mode ON - ammo locked. Ampulla will be used automatically once ready (~5s), and again after zoning.')
            coroutine.schedule(function() hoxne_try_use(1) end, 1)
        else
            enable('ammo')
            add_to_chat(122, 'Hoxne Ampulla mode OFF - ammo slot unlocked.')
        end
        handle_equipping_gear(player.status)
        eventArgs.handled = true
    end
end

-- Enhanced display function
function user_job_display_current_job_state(eventArgs)
    local msg = 'Melee'
    
    if state.CombatForm.has_value then
        msg = msg .. ' (' .. state.CombatForm.value .. ')'
    end
    
    msg = msg .. ': '
    
    msg = msg .. state.OffenseMode.value
    if state.HybridMode.value ~= 'Normal' then
        msg = msg .. '/' .. state.HybridMode.value
    end
    msg = msg .. ', WS: ' .. state.WeaponskillMode.value
    
    if state.DefenseMode.value ~= 'None' then
        msg = msg .. ', ' .. 'Defense: ' .. state.DefenseMode.value .. ' (' .. state[state.DefenseMode.value .. 'DefenseMode'].value .. ')'
    end
    
    if state.Kiting.value then
        msg = msg .. ', Kiting'
    end

    -- LINKTRI: surface Hoxne Ampulla mode in the job state display
    if state.HoxneMode and state.HoxneMode.value then
        msg = msg .. ', HOXNE ($$)'
    end

    msg = msg .. ', ['..state.MainStep.current

    if state.UseAltStep.value == true then
        msg = msg .. '/'..state.AltStep.current
    end
    
    msg = msg .. ']'
    
    -- Add enhanced mode display
    if state.ContentMode then
        msg = msg .. ', Content: ' .. state.ContentMode.value
    end

    add_to_chat(122, msg)

    eventArgs.handled = true
end

-- Select default macro book on initial load or subjob change.
function select_default_macro_book()
    -- Default macro set/book
    if player.sub_job == "WAR" then
        set_macro_page(1, 19)
    elseif player.sub_job == "NIN" then
        set_macro_page(1, 19)
    elseif player.sub_job == "SAM" then
        set_macro_page(1, 19)
    elseif player.sub_job == "THF" then
        set_macro_page(1, 19)
    else
        set_macro_page(1, 19)
    end
end