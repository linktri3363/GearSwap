--[[
Hoxne Ampulla support for Mirdain's GearSwap (Mirdain-Include.lua)
Ported from Linktri's MNK/DNC Selindrile files.

WHAT IT DOES
  The Hoxne Ampulla's enchantment gives Double Attack +100%. Every Double Attack that goes off costs 1,000 gil.
  While Hoxne mode is ON:
    * The ampulla is kept in your ammo slot no matter what set is equipped (idle, engaged, weaponskills, spells).
    * It uses the ampulla for you as soon as it's ready (it must be worn 5 seconds first; 60 second recast).
    * After you zone, it uses the ampulla again (zoning removes the effect).
    * In your ENGAGED gear, Double Attack pieces are swapped for the non-DA pieces you list below, since your DA is
      already maxed by the ampulla and extra DA gear just costs you gil.

HOW TO INSTALL (one line)
  1. Put this file in Windower\addons\GearSwap\data\  (or data\<YourCharacterName>\).
  2. Open your job lua (MNK.lua, DNC.lua, ...). At the VERY BOTTOM of the file, after everything else, add:
         include('Hoxne-Mirdain')
     It has to be the last line, because it adds itself on top of the functions your job file already has.
  3. In game: //gs reload

HOW TO USE
  //gs c hoxne          turn Hoxne mode on or off
  //gs c hoxne on       turn it on
  //gs c hoxne off      turn it off
  Optional key: add this line to your job file's get_sets():   send_command('bind ^!h gs c hoxne')   (Ctrl+Alt+H)

SETTINGS (edit below)
  HOXNE_SWAPS       which DA pieces to swap for which pieces while Hoxne mode is on (engaged sets only)
  HOXNE_SKIP_MODES  OffenseMode names where the swaps are skipped (for example a Subtle Blow mode)
]]

-------------------------------------------------------------------------------------------------------------------
-- Settings
-------------------------------------------------------------------------------------------------------------------

-- slot = { ["piece in your set"] = "piece to wear instead" }
-- Defaults are Linktri's MNK choices. Change them to your own gear. Leave a slot out to never swap it.
HOXNE_SWAPS = {
	ear1  = {["Schere Earring"] = "Odr Earring", ["Sherida Earring"] = "Odr Earring"},
	ear2  = {["Sherida Earring"] = "Hoxne Earring"},
	ring2 = {["Epona's Ring"] = "Ephramad's Ring"},
}

-- OffenseMode values where Hoxne gear swaps are NOT made (the ampulla is still kept on).
HOXNE_SKIP_MODES = {SB = true}

-------------------------------------------------------------------------------------------------------------------
-- Internals
-------------------------------------------------------------------------------------------------------------------

local AMPULLA = "Hoxne Ampulla"
local MAX_TRIES = 15        -- 5 second equip delay plus a margin for being mid-action
local hoxne_extdata = require('extdata')

state = state or {}
state.HoxneMode = state.HoxneMode or M(false, 'Hoxne Ampulla Mode')

-- The same slot can be written different ways in a set
local SLOT_NAMES = {
	ear1  = {'ear1', 'left_ear', 'lear'},
	ear2  = {'ear2', 'right_ear', 'rear'},
	ring1 = {'ring1', 'left_ring', 'lring'},
	ring2 = {'ring2', 'right_ring', 'rring'},
}

local function item_name(item)
	if type(item) == 'table' then return item.name end
	return item
end

local function msg(color, text)
	windower.add_to_chat(color, '[Hoxne] '..text)
end

local function hoxne_on()
	return state.HoxneMode and state.HoxneMode.value
end

-- Gear swaps for engaged sets, worked out from the set that's about to be equipped.
local function hoxne_overlay(final_set, engaged_only)
	if not hoxne_on() then return {} end
	local overlay = {ammo = AMPULLA}
	if engaged_only and player.status ~= 'Engaged' then return overlay end
	if state.OffenseMode and HOXNE_SKIP_MODES[state.OffenseMode.value] then return overlay end
	for slot, map in pairs(HOXNE_SWAPS) do
		for _, key in ipairs(SLOT_NAMES[slot] or {slot}) do
			local current = item_name(final_set and final_set[key])
			if current and map[current] then
				overlay[key] = map[current]
			end
		end
	end
	return overlay
end

-- Is the ampulla ready to use? (looks at the item itself, like Selindrile's get_usable_item)
local function ampulla_ready()
	for _, bag in ipairs({'inventory','wardrobe','wardrobe2','wardrobe3','wardrobe4','wardrobe5','wardrobe6','wardrobe7','wardrobe8'}) do
		local items = gearswap.items[bag]
		if items then
			for _, v in pairs(items) do
				if type(v) == 'table' and v.id and v.id ~= 0 and res.items[v.id] and res.items[v.id].english == AMPULLA then
					local ok, data = pcall(hoxne_extdata.decode, v)
					return ok and data and data.usable
				end
			end
		end
	end
	return false
end

local function lock_ammo()
	enable('ammo')
	equip({ammo = AMPULLA})
	disable('ammo')
end

function hoxne_try_use(attempt)
	attempt = attempt or 1
	if not hoxne_on() then return end
	if player.equipment.ammo ~= AMPULLA then
		lock_ammo()
	end
	if player.equipment.ammo == AMPULLA and ampulla_ready() and not midaction() then
		windower.chat.input('/item "'..AMPULLA..'" <me>')
		msg(122, 'Using Hoxne Ampulla (Double Attack +100%, 1,000 gil per Double Attack).')
	elseif attempt < MAX_TRIES then
		coroutine.schedule(function() hoxne_try_use(attempt + 1) end, 1)
	else
		msg(123, 'Ampulla still not ready (60 second recast). Use it by hand, or turn Hoxne mode off and on again.')
	end
end

local function set_mode(value)
	state.HoxneMode:set(value)
	if value then
		lock_ammo()
		msg(122, 'Hoxne mode ON - ammo locked. The ampulla will be used once it\'s ready (about 5 seconds) and again after zoning.')
		coroutine.schedule(function() hoxne_try_use(1) end, 1)
	else
		enable('ammo')
		msg(122, 'Hoxne mode OFF - ammo slot unlocked.')
	end
	equip_set_command()
end

-------------------------------------------------------------------------------------------------------------------
-- Hook into the job file's Mirdain "_custom" functions (wrapping whatever the job file already defined)
-------------------------------------------------------------------------------------------------------------------

local orig = {
	choose_set_custom   = choose_set_custom,
	buff_change_custom  = buff_change_custom,
	status_change_custom = status_change_custom,
	aftercast_custom    = aftercast_custom,
	precast_custom      = precast_custom,
	midcast_custom      = midcast_custom,
	self_command_custom = self_command_custom,
	Cycle_Timer         = Cycle_Timer,
}

-- Idle/engaged style hooks: work out the full set Mirdain will equip, then add the Hoxne overlay on top.
local function wrap_gear_hook(name)
	return function(...)
		local result = orig[name] and orig[name](...) or {}
		if not hoxne_on() then return result end
		local final_set = set_combine(choose_set() or {}, result)
		return set_combine(result, hoxne_overlay(final_set, true))
	end
end

choose_set_custom    = wrap_gear_hook('choose_set_custom')
buff_change_custom   = wrap_gear_hook('buff_change_custom')
status_change_custom = wrap_gear_hook('status_change_custom')
aftercast_custom     = wrap_gear_hook('aftercast_custom')

-- Weaponskills and spells: only keep the ampulla on (no gear swaps).
local function wrap_action_hook(name)
	return function(spell)
		local result = orig[name] and orig[name](spell) or {}
		if not hoxne_on() then return result end
		return set_combine(result, {ammo = AMPULLA})
	end
end

precast_custom = wrap_action_hook('precast_custom')
midcast_custom = wrap_action_hook('midcast_custom')

-- //gs c hoxne [on|off]  (Mirdain passes the command in lower case)
function self_command_custom(command)
	if command == 'hoxne' or command == 'hoxne toggle' then
		set_mode(not hoxne_on())
		return
	elseif command == 'hoxne on' then
		set_mode(true)
		return
	elseif command == 'hoxne off' then
		set_mode(false)
		return
	end
	if orig.self_command_custom then orig.self_command_custom(command) end
end

-- Mirdain unlocks every slot when you zone, wake up, or lose Doom. Every 2 seconds, put the lock back.
function Cycle_Timer()
	if orig.Cycle_Timer then orig.Cycle_Timer() end
	if hoxne_on() and player.equipment.ammo ~= AMPULLA and not midaction() then
		lock_ammo()
	elseif hoxne_on() then
		disable('ammo')
	end
end

-- Zoning removes the enchantment: use the ampulla again once you've loaded in.
windower.raw_register_event('zone change', function()
	if hoxne_on() then
		coroutine.schedule(function() hoxne_try_use(1) end, 8)
	end
end)

msg(207, 'Hoxne Ampulla support loaded. //gs c hoxne to turn it on or off.')
