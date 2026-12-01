-- Linktri-GearLint.lua: in-game gear checker (included from Linktri-Globals.lua).
--
-- A few seconds after a job file loads, checks every set against the game's item data and prints a
-- short warning in chat if it finds a problem GearSwap would otherwise skip silently:
--   * no item has that name (typo or bad abbreviation)
--   * this job can't wear it
--   * it doesn't go in that slot
--   * a Rare item is in two slots of the same set
--   * a Sortie job earring isn't in ear2
-- Prints nothing when everything is clean.
--
-- Commands:
--   //gs c gearlint          run the check now and list everything (says "clean" if nothing is wrong)
--   //gs c gearlint owned    list set pieces you don't have in any bag you can reach (slips and mules don't count)
--
-- Rollback: comment out the include line in Linktri-Globals.lua.

local GL = {}
GL.SLOTS = {main=0, sub=1, range=2, ranged=2, ammo=3, head=4, body=5, hands=6, legs=7, feet=8, neck=9, waist=10,
	ear1=11, left_ear=11, lear=11, ear2=12, right_ear=12, rear=12,
	ring1=13, left_ring=13, lring=13, ring2=14, right_ring=14, rring=14, back=15}
GL.SLOT_NAME = {[0]='main','sub','range','ammo','head','body','hands','legs','feet','neck','waist','ear1','ear2','ring1','ring2','back'}
GL.SORTIE = {}
for _, n in ipairs({'boii','bhikku','ebers','wicce','lethargy',"skulker's","chevalier's","heathen's",'nukumi','fili',
	'amini','kasuga','hattori',"peltast's","beckoner's",'hashishin',"chasseur's",'karagoz','maculele','arbatel',
	'azimuth','erilaz'}) do GL.SORTIE[n..' earring'] = true end

local function has_bit(field, n)
	if type(field) == 'number' then return bit.band(field, bit.lshift(1, n)) ~= 0 end
	if type(field) == 'table' then return field[n] == true or (field.contains and field:contains(n)) or false end
	return true -- unknown format: don't complain
end

local function is_rare(item)
	local f = item.flags
	if type(f) == 'number' then return bit.band(f, 0x8000) ~= 0 end
	if type(f) == 'table' then return f.Rare == true or f[0x8000] == true or (f.contains and f:contains('Rare')) or false end
	return false
end

-- name (short or long, any case) -> list of items with that name.
-- Some names have several item IDs (e.g. each Opashoro stage is its own item), so keep them all.
function GL.index()
	if GL.by_name then return GL.by_name end
	local t = {}
	local function add(name, item)
		local key = name:lower()
		t[key] = t[key] or {}
		for _, x in ipairs(t[key]) do if x == item then return end end
		table.insert(t[key], item)
	end
	for _, item in pairs(res.items) do
		if item.category == 'Armor' or item.category == 'Weapon' then
			if item.en then add(item.en, item) end
			if item.enl then add(item.enl, item) end
		end
	end
	GL.by_name = t
	return t
end

-- true if any item with this name passes test(item)
local function any(list, test)
	for _, item in ipairs(list) do if test(item) then return true end end
	return false
end

local function piece_name(v)
	if type(v) == 'string' then return v end
	if type(v) == 'table' and type(rawget(v, 'name')) == 'string' then return rawget(v, 'name') end
	return nil
end

-- Calls fn(path, slot, name) for every piece in every set.
function GL.walk(fn)
	local seen = {}
	local function walk(t, path, depth)
		if type(t) ~= 'table' or seen[t] or depth > 12 then return end
		seen[t] = true
		local slots, children = {}, {}
		for k, v in pairs(t) do
			if type(k) == 'string' and GL.SLOTS[k:lower()] then
				slots[k:lower()] = v
			elseif type(v) == 'table' then
				children[#children + 1] = {k, v}
			end
		end
		if next(slots) then fn(path, slots) end
		for _, c in ipairs(children) do
			local k = c[1]
			local sub = (type(k) == 'string' and k:match('^[%a_][%w_]*$')) and (path..'.'..k) or (path..'['..tostring(k)..']')
			walk(c[2], sub, depth + 1)
		end
	end
	walk(sets, 'sets', 0)
end

-- Returns a list of {problem, item name, set path}
function GL.check()
	local idx = GL.index()
	local job, job_id = player.main_job, player.main_job_id
	local out = {}
	GL.walk(function(path, slots)
		local rare_seen = {}
		for slot, v in pairs(slots) do
			local name = piece_name(v)
			if name and name:lower() ~= 'empty' and name ~= '' then
				local list = idx[name:lower()]
				local item = list and list[1]
				local sid = GL.SLOTS[slot]
				if not item then
					out[#out + 1] = {'no item has this name (typo?)', name, path}
				else
					if job_id and not any(list, function(i) return not i.jobs or has_bit(i.jobs, job_id) end) then
						out[#out + 1] = {job..' can\'t wear', name, path}
					end
					if not any(list, function(i) return not i.slots or has_bit(i.slots, sid) end) then
						out[#out + 1] = {'wrong slot ('..slot..')', name, path}
					end
					if is_rare(item) then
						local key = item.en:lower()
						if rare_seen[key] and rare_seen[key] ~= slot then
							out[#out + 1] = {'Rare item in two slots', name, path}
						end
						rare_seen[key] = rare_seen[key] or slot
					end
					local base = (item.enl or item.en):lower():gsub('%s*%+%d$', '')
					if GL.SORTIE[base] and sid == 11 then
						out[#out + 1] = {'Sortie earring not in ear2', name, path}
					end
				end
			end
		end
	end)
	return out
end

-- Group by problem + item so one bad piece copied into 20 sets is one line.
function GL.report(findings, verbose)
	local groups, order = {}, {}
	for _, f in ipairs(findings) do
		local key = f[1]..'|'..f[2]
		if not groups[key] then groups[key] = {problem = f[1], name = f[2], paths = {}}; order[#order + 1] = key end
		table.insert(groups[key].paths, f[3])
	end
	if #order == 0 then
		if verbose then windower.add_to_chat(158, 'GearLint: '..player.main_job..' sets are clean.') end
		return
	end
	windower.add_to_chat(123, 'GearLint: '..#order..' gear problem(s) in your '..player.main_job..' sets (GearSwap skips these pieces):')
	local limit = verbose and #order or math.min(#order, 6)
	for i = 1, limit do
		local g = groups[order[i]]
		local where = g.paths[1]..(#g.paths > 1 and (' +'..(#g.paths - 1)..' more set(s)') or '')
		windower.add_to_chat(123, '  '..g.problem..': '..g.name..'  ['..where..']')
		if verbose and #g.paths > 1 then
			for j = 2, #g.paths do windower.add_to_chat(8, '      also '..g.paths[j]) end
		end
	end
	if limit < #order then windower.add_to_chat(123, '  ...and '..(#order - limit)..' more. Type //gs c gearlint for the full list.') end
end

function GL.owned()
	local idx = GL.index()
	local have = {}
	local items = windower.ffxi.get_items()
	for bag, contents in pairs(items or {}) do
		if type(contents) == 'table' then
			for _, it in pairs(contents) do
				if type(it) == 'table' and it.id and it.id > 0 then have[it.id] = true end
			end
		end
	end
	local missing, order = {}, {}
	GL.walk(function(path, slots)
		for _, v in pairs(slots) do
			local name = piece_name(v)
			local list = name and idx[name:lower()]
			local item = list and list[1]
			if item and not any(list, function(i) return have[i.id] end) then
				if not missing[item.en] then missing[item.en] = 0; order[#order + 1] = item.en end
				missing[item.en] = missing[item.en] + 1
			end
		end
	end)
	if #order == 0 then windower.add_to_chat(158, 'GearLint: you have every piece your '..player.main_job..' sets use.') return end
	table.sort(order)
	windower.add_to_chat(207, 'GearLint: '..#order..' piece(s) in your '..player.main_job..' sets aren\'t in any bag you can reach (maybe on a slip or a mule):')
	for _, n in ipairs(order) do windower.add_to_chat(207, '  '..n..' ('..missing[n]..' set(s))') end
end

function GL.run(verbose)
	local ok, err = pcall(function() GL.report(GL.check(), verbose) end)
	if not ok and verbose then windower.add_to_chat(123, 'GearLint failed: '..tostring(err)) end
end

LinktriGearLint = GL

-- Automatic check a few seconds after the job loads (sets exist by then). Silent when clean.
coroutine.schedule(function() GL.run(false) end, 4)

-- //gs c gearlint [owned]
local previous_user_self_command = user_self_command
function user_self_command(commandArgs, eventArgs)
	if commandArgs[1] and commandArgs[1]:lower() == 'gearlint' then
		if commandArgs[2] and commandArgs[2]:lower() == 'owned' then
			local ok, err = pcall(GL.owned)
			if not ok then windower.add_to_chat(123, 'GearLint failed: '..tostring(err)) end
		else
			GL.run(true)
		end
		eventArgs.handled = true
		return
	end
	if previous_user_self_command then return previous_user_self_command(commandArgs, eventArgs) end
end
