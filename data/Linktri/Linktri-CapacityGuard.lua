-- LINKTRI 2026-12-06: Capacity mode guard (all jobs).
--
-- A job that has spent all 2,100 job points has nothing left to buy with capacity points. That is also the
-- requirement for Master Level, so any job at Master Level 0 or higher is in this group. Capacity mode (Ctrl+Z,
-- Mecisto. Mantle / CP rings) is wasted on it.
--
-- What this does:
--   * A few seconds after a job loads, it checks job points for all 22 jobs.
--       - If this job is done and Capacity mode isn't already off for it, it tells you the command to turn it off.
--       - If every job is done and the all-jobs switch isn't on yet, it tells you that command instead.
--   * Once turned off (for this job or for all jobs), Capacity mode can't be switched on: Ctrl+Z or
--     //gs c toggle Capacity just prints a note and leaves it off.
--
-- Commands:
--   //gs c capacity off       turn Capacity mode off for the current job (remembered)
--   //gs c capacity on        allow it again for the current job
--   //gs c capacity alloff    turn it off for every job (remembered)
--   //gs c capacity allon     undo alloff (per-job settings stay)
--   //gs c capacity status    show which jobs are done and which are turned off
--
-- Settings are saved in GearSwap\data\<character>_capacity_off.txt (one job per line, or ALL).
-- REVERT: remove the include line at the bottom of Linktri-Globals.lua.

local cg_file = windower.addon_path..'data/'..player.name..'_capacity_off.txt'
local cg_off = {}

local function cg_load()
	cg_off = {}
	local f = io.open(cg_file, 'r')
	if not f then return end
	for line in f:lines() do
		local token = line:match('^%s*(%S+)')
		if token then cg_off[token:upper()] = true end
	end
	f:close()
end

local function cg_save()
	local f = io.open(cg_file, 'w')
	if not f then
		linktri_chat(123, '[Capacity] Could not save settings to '..cg_file)
		return
	end
	for token in pairs(cg_off) do f:write(token..'\n') end
	f:close()
end

local function cg_blocked(job)
	job = job or player.main_job
	return cg_off.ALL or cg_off[job] or false
end

-- Job-point info for every job: list of {job = 'WAR', spent = 2100}
local function cg_jobs()
	local list = {}
	local jp = player.job_points or (windower.ffxi.get_player() or {}).job_points
	if not jp then return list end
	for id = 1, 22 do
		local job = res.jobs[id] and res.jobs[id].ens
		if job then
			local info = jp[job:lower()]
			list[#list + 1] = {job = job, spent = info and info.jp_spent or 0}
		end
	end
	return list
end

local function cg_done(spent) return spent >= 2100 end

local function cg_force_off(reason)
	if state.Capacity and state.Capacity.value then
		state.Capacity:set(false)
		if data.equipment.cprings:contains(player.equipment.left_ring) then
			internal_enable_set('UseItem')
		end
		send_command('gs c update')
		if reason then linktri_chat(122, reason) end
	end
end

local function cg_check(announce)
	local jobs = cg_jobs()
	if #jobs == 0 then return end
	local all_done, this_done = true, false
	for _, j in ipairs(jobs) do
		if not cg_done(j.spent) then all_done = false end
		if j.job == player.main_job and cg_done(j.spent) then this_done = true end
	end
	if not announce then return end
	if all_done and not cg_off.ALL then
		linktri_chat(207, '[Capacity] All 22 jobs have spent 2,100 job points, so no job needs capacity points anymore.')
		linktri_chat(207, '[Capacity] To turn Capacity mode off for every job: //gs c capacity alloff')
	elseif this_done and not cg_blocked() then
		linktri_chat(207, '[Capacity] '..player.main_job..' has spent all 2,100 job points, so it no longer needs capacity points.')
		linktri_chat(207, '[Capacity] To turn Capacity mode off for '..player.main_job..': //gs c capacity off')
	end
end

local function cg_status()
	local done, notdone = {}, {}
	for _, j in ipairs(cg_jobs()) do
		if cg_done(j.spent) then done[#done + 1] = j.job else notdone[#notdone + 1] = j.job..' ('..j.spent..')' end
	end
	linktri_chat(122, '[Capacity] Done (2,100 JP spent): '..(#done > 0 and table.concat(done, ' ') or 'none'))
	linktri_chat(122, '[Capacity] Still earning (JP spent): '..(#notdone > 0 and table.concat(notdone, ' ') or 'none'))
	local off = {}
	for token in pairs(cg_off) do off[#off + 1] = token end
	table.sort(off)
	linktri_chat(122, '[Capacity] Turned off for: '..(#off > 0 and table.concat(off, ' ') or 'none')
		..' | Capacity mode is '..(state.Capacity.value and 'ON' or 'off')..' on '..player.main_job)
end

-- Block Capacity mode from being switched on where it's turned off (Ctrl+Z, //gs c toggle/set Capacity).
local cg_prev_state_change = user_state_change
function user_state_change(stateField, newValue, oldValue)
	if cg_prev_state_change then cg_prev_state_change(stateField, newValue, oldValue) end
	if (stateField == 'Capacity Mode' or stateField == 'Capacity') and (newValue == true or newValue == 'true') and cg_blocked() then
		cg_force_off('[Capacity] Capacity mode is turned off for '..(cg_off.ALL and 'all jobs' or player.main_job)
			..'. To allow it again: //gs c capacity '..(cg_off.ALL and 'allon' or 'on'))
	end
end

-- //gs c capacity ... (chains to any user_self_command defined before this file)
local cg_prev_self_command = user_self_command
function user_self_command(commandArgs, eventArgs)
	local cmd = commandArgs[1] and commandArgs[1]:lower()
	if cmd == 'capacity' then
		local sub = (commandArgs[2] or 'status'):lower()
		local job = player.main_job
		if sub == 'off' then
			cg_off[job] = true; cg_save()
			cg_force_off()
			linktri_chat(122, '[Capacity] Capacity mode turned off for '..job..'. (//gs c capacity on to undo)')
		elseif sub == 'on' then
			cg_off[job] = nil; cg_save()
			linktri_chat(122, '[Capacity] Capacity mode allowed again for '..job..(cg_off.ALL and ' (but alloff is still set: //gs c capacity allon)' or '')..'.')
		elseif sub == 'alloff' then
			cg_off.ALL = true; cg_save()
			cg_force_off()
			linktri_chat(122, '[Capacity] Capacity mode turned off for all jobs. (//gs c capacity allon to undo)')
		elseif sub == 'allon' then
			cg_off.ALL = nil; cg_save()
			linktri_chat(122, '[Capacity] All-jobs switch cleared. Per-job settings still apply.')
		else
			cg_status()
		end
		eventArgs.handled = true
		return
	end
	if cg_prev_self_command then cg_prev_self_command(commandArgs, eventArgs) end
end

cg_load()
-- On every job-file load: make sure it's off where it should be, then check job points and announce.
coroutine.schedule(function()
	if cg_blocked() then cg_force_off() end
	cg_check(true)
end, 5)
