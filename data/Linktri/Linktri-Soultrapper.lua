-- LINKTRI 2026-12-10: Soultrapper 2000 mode (all jobs).
--
-- Takes soul plate pictures with the Soultrapper 2000 (range slot) and a blank plate (ammo slot).
-- High-speed plates (H.S. Soul Plate) are used first; plain Blank Soulplates if you're out of those.
--
-- How it works:
-- "H.S. Soul Plate" is the game's short name for the Blank High-Speed Soul Plate (an empty ammo-slot plate),
-- not the finished "Soul Plate" picture item, which the Soultrapper can't use.
--
--   * Soultrap mode locks the Soultrapper 2000 and a plate into range/ammo until you turn it off, so
--     GearSwap doesn't swap them out between shots. The Soultrapper has a 10-second wait after you put it on
--     and a 30-second wait between shots, so keeping it on saves you the 10 seconds every picture.
--   * "snap" turns the mode on if it isn't already, waits until the Soultrapper is ready, then uses it on
--     your current target (monsters only). You can press it early: it fires the moment it's ready.
--   * Optional auto mode fires on its own whenever your target is a monster at or below the HP% you set
--     (low HP is worth more zeni) and the Soultrapper is ready. One picture per monster; use snap for more.
--
-- Commands:
--   //gs c soultrap            toggle Soultrap mode on/off
--   //gs c soultrap on | off
--   //gs c soultrap snap       take a picture of your target (Ctrl+Alt+T)
--   //gs c soultrap auto 10    auto-snap when the target is at 10% HP or lower (any number 1-100)
--   //gs c soultrap auto off   stop auto-snapping
--   //gs c soultrap status     show mode, plates left and whether it's ready
--
-- Note: changing the range slot resets your TP, and on COR/RNG it takes your gun off. Turn it off to get your
-- normal gear back (//gs c soultrap off).
-- REVERT: remove the include line at the bottom of Linktri-Globals.lua.

local st = {
	trapper = 'Soultrapper 2000',
	plates  = {'H.S. Soul Plate', 'Blank Soulplate'},   -- in order of preference (game names)
	key     = '^!t',                                     -- Ctrl+Alt+T
	on      = false,
	auto    = nil,     -- HP% threshold, or nil
	waiting = false,   -- a snap is queued until the Soultrapper is ready
	wait_until = 0,
	last_fire = 0,
	saved_auto_ammo = nil,
	gen = 0,          -- tick loop generation, so toggling fast never runs two loops
	last_relock = 0,
	last_auto_id = nil,  -- auto takes one picture per monster
}

if not disable_priority:contains('Soultrap') then
	-- just under "User", so it beats everything Sel does on its own (weapons, use-item, TH, etc.)
	table.insert(disable_priority, #disable_priority, 'Soultrap')
end

local st_long = {['H.S. Soul Plate'] = 'Blank High-Speed Soul Plate', ['Blank Soulplate'] = 'Blank Soul Plate'}
local function st_name(p) return p and st_long[p] or p end

local function st_say(text, mode) linktri_chat(mode or 207, '[Soultrap] '..text) end

local function st_count(name)
	local n = 0
	for _, bag in ipairs({'inventory', 'wardrobe', 'wardrobe2', 'wardrobe3', 'wardrobe4', 'wardrobe5', 'wardrobe6', 'wardrobe7', 'wardrobe8'}) do
		local it = player[bag] and player[bag][name]
		if it then n = n + (it.count or 1) end
	end
	return n
end

local function st_plate()
	for _, p in ipairs(st.plates) do
		if st_count(p) > 0 then return p end
	end
end

local function st_ready_in()
	-- seconds until the equipped Soultrapper can be used (0 = now), or nil if it isn't on
	if not item_equipped(st.trapper) then return nil end
	local info = get_usable_item(st.trapper)
	if not info then return nil end
	if info.usable then return 0 end
	if info.next_use_time then
		return math.max(0, math.ceil(info.next_use_time + local_offset - os.time()))
	end
	return nil
end

local function st_lock()
	local plate = st_plate()
	if not plate then
		st_say('No blank soul plates in your inventory or wardrobes.', 123)
		return false
	end
	if not item_available(st.trapper) then
		st_say('No '..st.trapper..' in your inventory or wardrobes.', 123)
		return false
	end
	internal_disable_set({range = st.trapper, ammo = plate}, 'Soultrap')
	send_command('gs c update')
	return true
end

local function st_set_on(on, quiet)
	if on == st.on then
		if on then st_lock() end
		return
	end
	if on then
		if not st_lock() then return end
		st.on = true
		-- COR/RNG: don't let auto-ammo fight the plate in the ammo slot
		if state.AutoAmmoMode then
			st.saved_auto_ammo = state.AutoAmmoMode.value
			state.AutoAmmoMode:set(false)
		end
		if not quiet then st_say('ON: '..st.trapper..' + '..st_name(st_plate())..' locked. //gs c soultrap off to put your gear back.') end
	else
		st.on, st.waiting, st.auto = false, false, nil
		internal_enable_set('Soultrap')
		if state.AutoAmmoMode and st.saved_auto_ammo ~= nil then
			state.AutoAmmoMode:set(st.saved_auto_ammo)
			st.saved_auto_ammo = nil
		end
		send_command('gs c update')
		if not quiet then st_say('OFF: normal gear restored.') end
	end
end

local function st_target()
	local t = windower.ffxi.get_mob_by_target('t')
	if t and t.spawn_type == 16 and t.hpp and t.hpp > 0 then return t end
end

local function st_fire()
	local t = st_target()
	if not t then return false end
	st.last_fire = os.clock()
	st.waiting = false
	windower.chat.input('/item "'..st.trapper..'" <t>')
	-- report plates left after the shot goes off
	coroutine.schedule(function()
		local plate = st_plate()
		local left = plate and st_count(plate) or 0
		st_say('Snapped '..t.name..' at '..t.hpp..'% HP. Plates left: '..left..(plate and (' ('..st_name(plate)..')') or ''))
		if not plate then st_say('Out of blank plates.', 123) end
	end, 4)
	return true
end

local function st_snap()
	if not st_target() then
		st_say('Target a monster first.', 123)
		return
	end
	if not st.on then st_set_on(true) end
	if not st.on then return end
	st.waiting = true
	st.wait_until = os.clock() + 45
	local r = st_ready_in()
	if r and r > 0 then st_say('Will snap in about '..r..'s.') end
end

-- 1-second loop while the mode is on: fires queued snaps and auto snaps.
local function st_tick(gen)
	if not st.on or gen ~= st.gen then return end
	if os.clock() - st.last_fire > 3 then
		local r = st_ready_in()
		if r == 0 then
			if st.waiting then
				if not st_fire() then
					st.waiting = false
					st_say('Lost your target; snap cancelled.', 123)
				end
			elseif st.auto then
				local t = st_target()
				if t and t.hpp <= st.auto and t.id ~= st.last_auto_id then
					st.last_auto_id = t.id
					st_fire()
				end
			end
		elseif r == nil and not item_equipped(st.trapper) and os.clock() - st.last_relock > 5 then
			-- something took it off (zoning, death, Sel unlock): put it back, or turn off if the items are gone
			st.last_relock = os.clock()
			if not st_lock() then st_set_on(false) return end
		end
		if st.waiting and os.clock() > st.wait_until then
			st.waiting = false
			st_say('Soultrapper never became ready; snap cancelled.', 123)
		end
	end
	coroutine.schedule(function() st_tick(gen) end, 1)
end

local function st_status()
	local plate = st_plate()
	local r = st_ready_in()
	st_say('Mode '..(st.on and 'ON' or 'off')
		..' | Auto: '..(st.auto and (st.auto..'% HP') or 'off')
		..' | Blank plates: high-speed '..st_count('H.S. Soul Plate')..', regular '..st_count('Blank Soulplate')
		..' | '..(r == nil and 'Soultrapper not equipped' or (r == 0 and 'Ready' or ('Ready in '..r..'s'))), 122)
end

local st_prev_self_command = user_self_command
function user_self_command(commandArgs, eventArgs)
	local cmd = commandArgs[1] and commandArgs[1]:lower()
	if cmd == 'soultrap' or cmd == 'soultrapper' then
		local sub = (commandArgs[2] or 'toggle'):lower()
		local was_on = st.on
		if sub == 'toggle' then st_set_on(not st.on)
		elseif sub == 'on' then st_set_on(true)
		elseif sub == 'off' then st_set_on(false)
		elseif sub == 'snap' then st_snap()
		elseif sub == 'auto' then
			local v = commandArgs[3] and commandArgs[3]:lower()
			local n = tonumber(v)
			if v == 'off' or v == nil then
				st.auto = nil
				st_say('Auto snap off.')
			elseif n and n >= 1 and n <= 100 then
				st.auto = math.floor(n)
				st_set_on(true)
				st_say('Auto snap on: fires when your target is at '..st.auto..'% HP or lower.')
			else
				st_say('Usage: //gs c soultrap auto <1-100> | off', 123)
			end
		else
			st_status()
		end
		if st.on and not was_on then
			st.gen = st.gen + 1
			local g = st.gen
			coroutine.schedule(function() st_tick(g) end, 1)
		end
		eventArgs.handled = true
		return
	end
	if st_prev_self_command then st_prev_self_command(commandArgs, eventArgs) end
end

send_command('bind '..st.key..' gs c soultrap snap')

local st_prev_unload = user_unload
function user_unload()
	send_command('unbind '..st.key)
	if st_prev_unload then st_prev_unload() end
end
