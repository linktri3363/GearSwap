--[[
SelGearSwapUI-GearSwap.lua - the GearSwap half of SelGearSwapUI.
Part of SelGearSwapUI, by Linktri. MIT License.

SET UP
  1. In game:  //sgui install   (copies this file into Windower/addons/GearSwap/libs)
  2. Add this line to a globals file that every job loads (for Sel users: <YourName>-Globals.lua):
         include('SelGearSwapUI-GearSwap.lua')
  3. //gs reload
Made for Selindrile's GearSwap (Sel-Include). The window reads Sel's modes (the state table).

WHAT IT DOES
  * Tells the SelGearSwapUI window which modes this job has, what they're set to, and their keybinds.
    It checks twice a second, so changes you make with keybinds show up in the window too.
  * Changes made in the window go through Sel's own commands (gs c set / cycle / toggle), exactly like a keybind.
  * "Remember my choices" (off unless you turn it on in the window): your choices for each job are saved and put
    back the next time GearSwap loads that job. Defense mode (F10 and friends) is never remembered.
  * Restyles Sel's on-screen mode line (the HUD) to match EnemyBar2 (can be turned off in the window).
  * Other GearSwap files can add their own settings to the window with sgui_register{...} (see below).
]]

local SG = {extras = {}, extras_order = {}, binds = {}, live_binds = {}, last = nil}
local DATA = windower.windower_path .. 'addons/SelGearSwapUI/data/'
local REMEMBER_SKIP = {DefenseMode = true, CraftingMode = true, CraftQuality = true}

local function say(text) add_to_chat(207, '[SelGearSwapUI] ' .. text) end

local function read(path)
    local f = io.open(path, 'r')
    if not f then return nil end
    local text = f:read('*a')
    f:close()
    local chunk = loadstring(text)
    if not chunk then return nil end
    local ok, t = pcall(chunk)
    return ok and type(t) == 'table' and t or nil
end

local function quote(v)
    if type(v) == 'string' then return string.format('%q', v) end
    if type(v) == 'number' or type(v) == 'boolean' then return tostring(v) end
    if type(v) == 'table' then
        local parts = {}
        local n = #v
        for i = 1, n do parts[#parts + 1] = quote(v[i]) end
        local keys = {}
        for k in pairs(v) do if type(k) ~= 'number' or k < 1 or k > n then keys[#keys + 1] = k end end
        table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
        for _, k in ipairs(keys) do
            parts[#parts + 1] = '[' .. quote(type(k) == 'boolean' and tostring(k) or k) .. ']=' .. quote(v[k])
        end
        return '{' .. table.concat(parts, ',') .. '}'
    end
    return 'nil'
end

local function write(path, t)
    local f = io.open(path, 'w')
    if not f then return false end
    f:write('return ' .. quote(t) .. '\n')
    f:close()
    return true
end

-- Settings chosen in the window (the window writes this file)
local function settings()
    local s = read(DATA .. 'gs_settings.lua') or {}
    if s.remember == nil then s.remember = false end
    if s.hud_style == nil then s.hud_style = true end
    s.hud_size = tonumber(s.hud_size) or 10
    return s
end

local function char_job()
    return (player and player.name or 'Player') .. '_' .. (player and player.main_job or 'JOB')
end

--------------------------------------------------------------------------------------------------
-- Modes
--------------------------------------------------------------------------------------------------
local function is_mode(v) return type(v) == 'table' and rawget(v, '_track') ~= nil end

local function describe(name, m)
    local t = m._track
    local e = {type = t._type, desc = t._description}
    if t._type == 'boolean' then
        e.value = m.value and true or false
        e.default = t._default and true or false
    elseif t._type == 'list' then
        e.value = m.value
        e.options = {}
        for i = 1, (t._count or 0) do e.options[i] = m[i] end
        e.default = m[t._default or 1]
    else
        e.value = tostring(m.value)
    end
    return e
end

-- Sel's keybinds, read from your files and from binds made since this file loaded
local KEY_NAMES = {['^'] = 'Ctrl+', ['!'] = 'Alt+', ['@'] = 'Win+', ['~'] = 'Shift+', ['#'] = 'Apps+'}
local function key_label(key)
    local mods, rest = key:match('^([%^!@~#]*)(.+)$')
    local out = ''
    for c in (mods or ''):gmatch('.') do out = out .. (KEY_NAMES[c] or '') end
    rest = rest or key
    return out .. (rest:match('^f%d+$') and rest:upper() or (rest:sub(1, 1):upper() .. rest:sub(2)))
end

local function note_bind(key, command, into)
    into = into or SG.binds
    local verb, name = command:match('^gs c (%a+) ([%w_]+)')
    if verb and name then
        local value = command:match('^gs c set [%w_]+ (.+)$')
        into[name .. (value and ('=' .. value) or '')] = key_label(key)
        if verb ~= 'set' then into[name] = key_label(key) end
    end
end

local function scan_file(path)
    local f = io.open(path, 'r')
    if not f then return end
    for line in f:lines() do
        local code = line:gsub('%-%-.*$', '')
        local key, command = code:match("bind%s+([^%s'\"]+)%s+([^'\"]+)['\"]")
        if key and command then note_bind(key, (command:gsub('%s+$', ''))) end
    end
    f:close()
end

local function scan_binds()
    SG.binds = {}
    if not player or not player.name then return end
    local base = windower.addon_path .. 'data/'
    local job = player.main_job or ''
    local jobcap = job:sub(1, 1) .. job:sub(2):lower()
    for _, p in ipairs({base .. 'user-Globals.lua', base .. player.name .. '-Globals.lua', base .. player.name .. '/' .. player.name .. '-Globals.lua',
        base .. job .. '.lua', base .. player.name .. '_' .. jobcap .. '_Gear.lua', base .. player.name .. '/' .. player.name .. '_' .. jobcap .. '_Gear.lua'}) do
        scan_file(p)
    end
    -- Binds made while the lua loaded (user_job_setup...) come last, so they win
    for k, v in pairs(SG.live_binds) do SG.binds[k] = v end
end

-- Catch binds made from now on (job files set many of theirs in user_job_setup)
do
    local real = send_command
    send_command = function(cmd, ...)
        if type(cmd) == 'string' then
            for part in (cmd .. ';'):gmatch('([^;]+);') do
                local key, command = part:match('^%s*bind%s+(%S+)%s+(.+)$')
                if key and command then note_bind(key, (command:gsub('%s+$', '')), SG.live_binds) end
            end
        end
        return real(cmd, ...)
    end
end

local function snapshot()
    local job_list, seen = {}, {}
    for _, list in ipairs({stateBool or {}, stateList or {}}) do
        for _, n in ipairs(list) do
            if is_mode(state[n]) and not seen[n] then job_list[#job_list + 1] = n; seen[n] = true end
        end
    end
    local entries = {}
    for name, m in pairs(state or {}) do
        if type(name) == 'string' and is_mode(m) then entries[name] = describe(name, m) end
    end
    for name, e in pairs(entries) do
        e.key = SG.binds[name .. '=' .. tostring(e.value)] or SG.binds[name]
    end
    local extras = {}
    for _, name in ipairs(SG.extras_order) do
        local x = SG.extras[name]
        local ok, v = pcall(x.get)
        extras[#extras + 1] = {name = name, label = x.label, type = x.type, options = x.options, value = ok and v or nil, help = x.help}
    end
    return {job = player and player.main_job, sub = player and player.sub_job, char = player and player.name,
        job_list = job_list, entries = entries, extras = extras}
end

-- Fingerprint of every value, to notice changes
local function fingerprint(snap)
    local parts = {}
    for name, e in pairs(snap.entries) do parts[#parts + 1] = name .. '=' .. tostring(e.value) end
    for _, x in ipairs(snap.extras) do parts[#parts + 1] = x.name .. '=' .. tostring(x.value) end
    table.sort(parts)
    return table.concat(parts, ';') .. '|' .. tostring(snap.job) .. '/' .. tostring(snap.sub)
end

local function remember_save(snap)
    local keep = {}
    for _, name in ipairs(snap.job_list) do
        local e = snap.entries[name]
        if e and not REMEMBER_SKIP[name] and (e.type == 'boolean' or e.type == 'list') then keep[name] = e.value end
    end
    write(DATA .. 'remember_' .. char_job() .. '.lua', keep)
end

local function dump(force)
    if not state or not player or not player.main_job then return end
    local snap = snapshot()
    local fp = fingerprint(snap)
    if not force and fp == SG.last then return end
    local changed = SG.last ~= nil
    SG.last = fp
    write(DATA .. 'state.lua', snap)
    send_command('sgui state')
    if changed and settings().remember then remember_save(snap) end
end

local function restore()
    local s = settings()
    if not s.remember then return end
    local saved = read(DATA .. 'remember_' .. char_job() .. '.lua')
    if not saved then return end
    local n = 0
    for name, value in pairs(saved) do
        local m = state[name]
        if is_mode(m) and not REMEMBER_SKIP[name] and m.value ~= value then
            local ok = pcall(function() m:set(value) end)
            if ok then n = n + 1 end
        end
    end
    if n > 0 then
        if update_job_states then pcall(update_job_states) end
        send_command('gs c update')
        say(('Put back %d saved choice%s for %s.'):format(n, n == 1 and '' or 's', player.main_job))
    end
end

--------------------------------------------------------------------------------------------------
-- HUD (Sel's on-screen mode line) in EnemyBar2's style
--------------------------------------------------------------------------------------------------
local EB2_COLORS = {
    Yellow = '\\cs(187,255,0)',      -- changed / active (EB2's highlight green)
    White = '\\cs(200,220,255)',     -- labels and default values (EB2's label blue)
    OffWhite = '\\cs(235,240,255)',
    Gray = '\\cs(150,160,180)',
    Fire = '\\cs(255,80,80)', Ice = '\\cs(140,160,255)', LightBlue = '\\cs(160,180,255)', Wind = '\\cs(110,255,110)',
    Earth = '\\cs(220,214,110)', Lightning = '\\cs(190,90,190)', Water = '\\cs(110,110,255)', Light = '\\cs(255,255,155)',
    Dark = '\\cs(150,150,150)',
}

local function place_hud()
    local hud = read(DATA .. 'hud_pos.lua')
    if hud and type(display) == 'table' and tonumber(hud.x) and tonumber(hud.y) then display.x, display.y = hud.x, hud.y end
end

local function style_hud()
    local s = settings()
    if not s.hud_style or not stateBox then return end
    stateBox:font('Grammara')
    stateBox:size(s.hud_size)
    stateBox:bold(true)
    stateBox:bg_alpha(0)
    stateBox:stroke_width(2)
    stateBox:stroke_alpha(180)
    stateBox:stroke_color(50, 50, 50)
end

if type(display) == 'table' and settings().hud_style then display.colors = EB2_COLORS end
if init_job_states then
    local real = init_job_states
    init_job_states = function(...)
        if type(display) == 'table' then
            if settings().hud_style then display.colors = EB2_COLORS else display.colors = nil end
        end
        place_hud()
        local r = real(...)
        style_hud()
        if update_job_states and stateBox then pcall(update_job_states) end
        return r
    end
end

-- If Sel already drew the HUD before this file loaded, redo it in the new look
if stateBox and stateList and init_job_states then pcall(init_job_states, stateBool or {}, stateList) end

-- Remember where the HUD was dragged to
local function watch_hud()
    if not stateBox then return end
    local x, y = stateBox:pos()
    if not x then return end
    if SG.hud_x and (x ~= SG.hud_x or y ~= SG.hud_y) then write(DATA .. 'hud_pos.lua', {x = x, y = y}) end
    SG.hud_x, SG.hud_y = x, y
end

--------------------------------------------------------------------------------------------------
-- Extra settings from other files
--   sgui_register{name = 'ResistAware', label = 'Resist-aware enfeebling', type = 'boolean',
--                 get = function() return on end, set = function(value) ... end, help = 'one line'}
--   type 'list' also takes options = {'1', '2', '3'}
--------------------------------------------------------------------------------------------------
function sgui_register(x)
    if type(x) ~= 'table' or not x.name or not x.get or not x.set then return end
    if not SG.extras[x.name] then SG.extras_order[#SG.extras_order + 1] = x.name end
    SG.extras[x.name] = x
end

--------------------------------------------------------------------------------------------------
-- Commands from the window:  gs sgui <dump|set name value|settings|restore|forget>
--------------------------------------------------------------------------------------------------
register_unhandled_command(function(cmd, ...)
    if not cmd or cmd:lower() ~= 'sgui' then return false end
    local args = {...}
    local word = (args[1] or ''):lower()
    if word == 'dump' then
        scan_binds()
        dump(true)
    elseif word == 'set' and args[2] then
        local x = SG.extras[args[2]]
        local value = table.concat(args, ' ', 3)
        if x then
            if x.type == 'boolean' then value = (value == 'on' or value == 'true') end
            local ok, err = pcall(x.set, value)
            if not ok then say('error: ' .. tostring(err)) end
            dump(true)
        end
    elseif word == 'settings' then
        local s = settings()
        if type(display) == 'table' then display.colors = s.hud_style and EB2_COLORS or nil end
        if stateBox and init_job_states and stateList then
            -- rebuild the HUD so the new look takes effect
            pcall(init_job_states, stateBool, stateList)
        end
        if s.remember then
            local snap = snapshot()
            remember_save(snap)
        end
    elseif word == 'forget' then
        os.remove(DATA .. 'remember_' .. char_job() .. '.lua')
        say('Forgot the saved choices for ' .. tostring(player and player.main_job) .. '.')
    end
    return true
end)

-- Start: read binds, put back remembered choices, then keep the window up to date
coroutine.schedule(function()
    scan_binds()
    restore()
    dump(true)
end, 2.5)

-- Twice a second, look for changes. (A GearSwap event, so it stops by itself when GearSwap reloads.)
local next_check = os.clock() + 3
windower.raw_register_event('prerender', function()
    local now = os.clock()
    if now < next_check then return end
    next_check = now + 0.5
    pcall(dump, false)
    pcall(watch_hud)
end)
