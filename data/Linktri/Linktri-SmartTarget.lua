--------------------------------------------------------------------------------------------------
-- Linktri-SmartTarget.lua  (LINKTRI 2026-11-28)
--
-- While ENGAGED, rewrites a macro's <t> so you can pick a different target:
--   * Support actions (can target Party/Ally/Player)  ->  <stpc>   (SmartTarget, default ON)
--   * Offensive actions (spells, JAs, WSs on Enemy)    ->  <stnpc>  (SwarmTarget, default OFF)
--
-- Untouched: not engaged, anything not written as <t> (<me>, <bt>, <stpc>, names...), self-only
-- actions, pet commands, ranged attacks, items, trusts, Geo-/Indi- spells, Steps, Flourishes.
-- Runs in user_pretarget, which Sel calls BEFORE job_pretarget, so any job-specific
-- change_target() (e.g. GEO's <me> logic) still wins.
--
-- Commands / binds:
--   //gs c toggle SmartTarget    master on/off (off = this file does nothing)
--   //gs c toggle SwarmTarget    offensive <stnpc> rewrite on/off      [Ctrl+Alt+S]
--
-- ROLLBACK: comment out the include('Linktri-SmartTarget.lua') line in Linktri-Globals.lua
-- and //gs reload. Nothing else depends on this file.
--------------------------------------------------------------------------------------------------

state.SmartTarget = M(true,  'Smart Target')
state.SwarmTarget = M(false, 'Swarm Target')

send_command('bind ^!s gs c toggle SwarmTarget')

-- Action types that are never rewritten. Edit freely.
smarttarget_skip_types = S{'Trust', 'Geomancy', 'Step', 'Flourish1', 'Flourish2', 'Flourish3', 'Item'}
-- Command prefixes that are never rewritten (pet commands, ranged attack, items, monstrosity).
smarttarget_skip_prefixes = S{'/pet', '/bstpet', '/range', '/ra', '/item', '/ms'}

-- Resource 'targets' may be a set (targets.Enemy == true) or a list; handle both.
local function st_has(targets, key)
	if type(targets) ~= 'table' then return false end
	if targets[key] then return true end
	for _, v in pairs(targets) do
		if v == key then return true end
	end
	return false
end

function user_pretarget(spell, spellMap, eventArgs)
	if not state.SmartTarget.value then return end
	if player.status ~= 'Engaged' then return end
	if not spell.target or spell.target.raw ~= '<t>' then return end
	if smarttarget_skip_types:contains(spell.type) then return end
	if spell.prefix and smarttarget_skip_prefixes:contains(spell.prefix) then return end

	local t = spell.targets
	if not t then return end

	-- Support is checked FIRST: Cure I-VI, Full Cure and Curing Waltz I-V can also target enemies
	-- (they damage undead), so "can target Enemy" alone does not mean offensive.
	if st_has(t, 'Party') or st_has(t, 'Ally') or st_has(t, 'Player') then
		-- Support: engaged <t> is the mob, so let you pick a player instead.
		if spell.target.type ~= 'SELF' and spell.target.type ~= 'PLAYER' then
			change_target('<stpc>')
		end
	elseif st_has(t, 'Enemy') then
		-- Offensive: only in swarm mode, so single-target fights keep instant <t>.
		if state.SwarmTarget.value then
			change_target('<stnpc>')
		end
	end
	-- Self-only (no Enemy/Party/Ally/Player): leave alone.
end
