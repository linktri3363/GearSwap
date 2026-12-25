-- Linktri-ResistAware.lua (2026-12-24): resist-aware enfeebling for every job.
-- Included from Linktri-Globals.lua. To roll back, comment out that include line.
--
-- WHAT IT DOES
--   When a monster resists your enfeebles (once by default; you can set how many times), every enfeeble you cast on that monster after that uses your
--   Resistant set, as if you had switched Casting Mode to Resistant yourself. Other monsters aren't affected.
--   * It also remembers the monster's NAME until you reload GearSwap, so the next one of the same kind
--     (the same NM again, or more of the same trash) starts on Resistant right away.
--   * Counts as an enfeeble: Enfeebling Magic, the elemental debuffs (Burn, Frost, Choke, Rasp, Shock, Drown)
--     and songs cast on an enemy (Lullaby, Elegy, Threnody...).
--   * Only steps in when Casting Mode is Normal or Fodder. SIRD, DT, Proc, Occult Acumen and Resistant itself
--     are left alone, so a WHM in SIRD mode keeps its SIRD gear.
--   * The switch is only for that one cast: your Casting Mode setting is the same as before afterwards.
--   * Your own job rules still apply on top (RDM keeps its weapons while meleeing in Resistant mode).
--
-- COMMANDS
--   //gs resist          show what it's doing
--   //gs resist on/off   turn it on or off (on by default)
--   //gs resist clear    forget every monster it has marked
--   //gs resist after 2  switch after this many resists on the same monster (1 to 10, default 1; kept after reloads)

local RA = {on = true, after = 1, mobs = {}, names = {}, wrapped = {}}

-- Your settings (on/off and the resist count) are kept in this file, next to this one. It's not part of the repo.
local SETTINGS_FILE = windower.addon_path .. 'data/Linktri/ResistAware-settings.lua'
do
    local f = io.open(SETTINGS_FILE, 'r')
    if f then
        local chunk = loadstring(f:read('*a'))
        f:close()
        local ok, t = pcall(chunk or function() end)
        if ok and type(t) == 'table' then
            if type(t.on) == 'boolean' then RA.on = t.on end
            if tonumber(t.after) then RA.after = math.max(1, math.min(10, math.floor(tonumber(t.after)))) end
        end
    end
end
local function save_settings()
    local f = io.open(SETTINGS_FILE, 'w')
    if not f then return end
    f:write(('return {on = %s, after = %d}\n'):format(tostring(RA.on), RA.after))
    f:close()
end

local RESIST_MESSAGES = {[85] = true, [284] = true, [653] = true, [654] = true, [655] = true, [656] = true}
local UPGRADE_FROM = {Normal = true, Fodder = true}
local ELEMENTAL_DEBUFFS = {Burn = true, Frost = true, Choke = true, Rasp = true, Shock = true, Drown = true}
local ENFEEBLING_SKILL, SINGING_SKILL = 35, 40

local function say(text) windower.add_to_chat(207, '[GearSwap] ' .. text) end

-- Is this spell one of your enfeebles? Works from GearSwap's spell table or a resources entry.
local function is_enfeeble(spell)
    if not spell then return false end
    local name = spell.english or spell.en
    if ELEMENTAL_DEBUFFS[name] then return true end
    if spell.skill == 'Enfeebling Magic' or spell.skill == ENFEEBLING_SKILL then return true end
    if spell.skill == 'Singing' or spell.skill == SINGING_SKILL then
        local t = spell.targets
        if type(t) == 'table' then return t.Enemy == true end
        if type(t) == 'number' then return t % 64 >= 32 end
        return spell.target and spell.target.type == 'MONSTER'
    end
    return false
end

-- A marked monster that's gone or dead is forgotten
local function marked(id)
    local m = id and RA.mobs[id]
    if not m then return nil end
    local mob = windower.ffxi.get_mob_by_id(id)
    if not mob or (mob.hpp or 0) == 0 or not mob.valid_target then
        RA.mobs[id] = nil
        return nil
    end
    return m
end

local function should_upgrade(spell)
    if not RA.on or not is_enfeeble(spell) then return false end
    local cm = state and state.CastingMode
    if not cm or not UPGRADE_FROM[cm.value] or not cm:contains('Resistant') then return false end
    local target = spell.target
    if not target or not target.id then return false end
    local m = marked(target.id)
    if m and (m.from_name or m.resists >= RA.after) then return true end
    -- Same kind of monster resisted before (this session): mark this one too
    if target.name and RA.names[target.name] then
        RA.mobs[target.id] = {name = target.name, resists = 0, from_name = true}
        return true
    end
    return false
end

-- Run the lua's own precast/midcast with Casting Mode set to Resistant for this one cast
local function wrap(name)
    local current = rawget(_G, name)
    if type(current) ~= 'function' or RA.wrapped[name] == current then return end
    local w = function(spell, ...)
        local upgrade = should_upgrade(spell)
        local old
        if upgrade then
            old = state.CastingMode.value
            state.CastingMode:set('Resistant')
        end
        local ok, r = pcall(current, spell, ...)
        if upgrade then state.CastingMode:set(old) end
        if not ok then error(r, 0) end
        return r
    end
    RA.wrapped[name] = w
    rawset(_G, name, w)
end
wrap('precast')
wrap('midcast')

-- Watch your own enfeebles land or get resisted
windower.raw_register_event('action', function(act)
    if not RA.on or act.category ~= 4 then return end
    local me = windower.ffxi.get_player()
    if not me or act.actor_id ~= me.id then return end
    local spell = gearswap.res.spells[act.param]
    if not is_enfeeble(spell) then return end
    for _, target in ipairs(act.targets or {}) do
        local action = target.actions and target.actions[1]
        if action and RESIST_MESSAGES[action.message] then
            local mob = windower.ffxi.get_mob_by_id(target.id)
            if mob and mob.is_npc then
                local m = RA.mobs[target.id]
                if not m then
                    m = {name = mob.name, resists = 0}
                    RA.mobs[target.id] = m
                end
                m.resists = m.resists + 1
                if m.resists == RA.after and not m.from_name then
                    say(mob.name .. ' resisted ' .. spell.en .. (RA.after > 1 and (' (' .. RA.after .. ' resists)') or '') ..
                        ': your enfeebles on it now use your Resistant set.')
                end
                if m.resists >= RA.after then RA.names[mob.name] = true end
            end
        end
    end
end)

-- Show these settings in the SelGearSwapUI window (Global tab), when it's installed
if sgui_register then
    sgui_register{name = 'ResistAware', label = 'Resist-aware enfeebling', type = 'boolean',
        get = function() return RA.on end,
        set = function(v) RA.on = v and true or false; save_settings() end}
    local counts = {}
    for i = 1, 10 do counts[i] = tostring(i) end
    sgui_register{name = 'ResistAfter', label = 'Resists before switching', type = 'list', options = counts,
        get = function() return tostring(RA.after) end,
        set = function(v) local n = tonumber(v); if n and n >= 1 and n <= 10 then RA.after = math.floor(n); save_settings() end end}
end

register_unhandled_command(function(cmd, ...)
    if not cmd or cmd:lower() ~= 'resist' then return false end
    local word = ((...) or ''):lower()
    if word == 'on' or word == 'off' then
        RA.on = word == 'on'
        save_settings()
        say('Resist-aware enfeebling ' .. (RA.on and 'on.' or 'off.'))
    elseif word == 'after' then
        local n = tonumber((select(2, ...)))
        if not n or n < 1 or n > 10 then
            say('Usage: //gs resist after <1-10>   (now ' .. RA.after .. ')')
        else
            RA.after = math.floor(n)
            save_settings()
            say('Resistant set now kicks in after ' .. RA.after .. ' resist' .. (RA.after == 1 and '' or 's') .. ' on the same monster.')
        end
    elseif word == 'clear' then
        RA.mobs, RA.names = {}, {}
        say('Forgot every monster marked as resistant.')
    else
        local list = {}
        for id in pairs(RA.mobs) do
            local m = marked(id)
            if m and (m.from_name or m.resists >= RA.after) then list[#list + 1] = m.name end
        end
        local names = {}
        for n in pairs(RA.names) do names[#names + 1] = n end
        table.sort(names)
        say('Resist-aware enfeebling is ' .. (RA.on and 'on' or 'off') .. ', switching after ' .. RA.after ..
            ' resist' .. (RA.after == 1 and '' or 's') .. '. Marked now: ' ..
            (#list > 0 and table.concat(list, ', ') or 'none') .. '. Remembered names: ' ..
            (#names > 0 and table.concat(names, ', ') or 'none') .. '.  (//gs resist on/off/clear/after N)')
    end
    return true
end)
