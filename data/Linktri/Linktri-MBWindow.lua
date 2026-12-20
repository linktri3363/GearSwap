-------------------------------------------------------------------------------------------------------------------
-- LINKTRI (2026-10-20): shared skillchain / magic burst window detection.
-- Used by BLM, GEO, SCH, RDM and WHM. To add it to another job:
--   1. Optionally set SC_WINDOW_DURATION (seconds, for a 2-step skillchain) before the include; default 9.
--   2. include('Linktri-MBWindow.lua') at the top of the job's gear file (GearSwap finds it in data/Linktri/).
--   3. In that job's post-midcast, check  is_sc_window_open(spell.target and spell.target.id, spell.element)
--      before equipping the burst set.
--   4. Manual commands: mb_window_manual(true/false) opens/closes a window that applies to any target.
--
-- A window opens only when ALL of these are true:
--   * the action carries a real skillchain message (add_effect_message IDs below - NOT add_effect_animation,
--     which also fires for enspells, additional effects, etc.)
--   * the action is a weapon skill (3), spell (4, e.g. Immanence), NPC/trust TP move (11) or pet ability (13)
--   * whoever performed it is you, a party or alliance member (trusts included), or one of their pets
-- Each window is remembered per monster, so a burst only uses the burst set on the monster that was
-- skillchained (multi-mob pulls, other groups' skillchains nearby don't count).
--
-- LINKTRI (2026-12-20): a window now also knows
--   * its elements: Fusion only counts for Fire and Light spells, so a Blizzard keeps the normal nuke set.
--   * its length: 9s after a 2-step skillchain and 1s less for every extra step (4s minimum), the same timing as
--     SkillchainsPlus. This is checked when the cast STARTS; the burst itself is decided when the spell lands.
--     Helixes (+2s) and slow trust weapon skills add their usual extra time.
--   * its end: another weapon skill with skillchain properties on that monster closes it (BG-Wiki: Magic Burst).
--     Your own bursts never close it: every nuke that fits in the window gets burst gear.
--   * early casts: if the skillchain lands while you're already casting a matching nuke on that monster, the spell's
--     gear is chosen again mid-cast, so it bursts in burst gear. If a weapon skill ends the window mid-cast, the
--     normal nuke gear comes back the same way.
-------------------------------------------------------------------------------------------------------------------

SC_WINDOW_DURATION = SC_WINDOW_DURATION or 9

-- Manual / any-target window (gs c mb on). Kept under the old names so existing job code still works.
SCWindowOpen = false
SCWindowTimer = 0

-- Per-monster windows: MB_WINDOWS[mob id] = {ends = os.clock() value, step = 2+, name = 'Fusion', elements = {Fire=true, Light=true}}
MB_WINDOWS = {}

-- Skillchain add_effect_message IDs (Windower message IDs / Ivaar's Skillchains addon):
--   196 generic "Skillchain", 288-302 named skillchains, 385-398 the same ones when the monster absorbs them, 767-770 Radiance/Umbra
MB_SC_MESSAGES = {[196] = true}
for id = 288, 302 do MB_SC_MESSAGES[id] = true end
for id = 385, 398 do MB_SC_MESSAGES[id] = true end
for id = 767, 770 do MB_SC_MESSAGES[id] = true end

-- Skillchain name for each message, and what can burst on it. An unnamed skillchain (196, 302) accepts any element.
local MB_SC_ORDER = {'Light','Darkness','Gravitation','Fragmentation','Distortion','Fusion','Compression','Liquefaction',
    'Induration','Reverberation','Transfixion','Scission','Detonation','Impaction'}
local MB_SC_NAMES = {[767] = 'Radiance', [768] = 'Umbra', [769] = 'Radiance', [770] = 'Umbra'}
for i, name in ipairs(MB_SC_ORDER) do
    MB_SC_NAMES[287 + i] = name
    MB_SC_NAMES[384 + i] = name
end
local MB_SC_ELEMENTS = {
    Radiance = {'Fire','Wind','Lightning','Light'},  Umbra = {'Earth','Ice','Water','Dark'},
    Light = {'Fire','Wind','Lightning','Light'},     Darkness = {'Earth','Ice','Water','Dark'},
    Fusion = {'Fire','Light'},                       Gravitation = {'Earth','Dark'},
    Fragmentation = {'Wind','Lightning'},            Distortion = {'Ice','Water'},
    Liquefaction = {'Fire'},  Detonation = {'Wind'},   Impaction = {'Lightning'},    Transfixion = {'Light'},
    Scission = {'Earth'},     Induration = {'Ice'},    Reverberation = {'Water'},    Compression = {'Dark'},
}

-- Trust weapon skills (category 11) and pet abilities (category 13) that have skillchain properties, and abilities whose
-- window lasts longer than normal (extra seconds). IDs from SkillchainsPlus skills.lua.
local function id_list(text)
    local ids = {}
    for first, last in text:gmatch('(%d+)%-?(%d*)') do
        for id = tonumber(first), tonumber(last) or tonumber(first) do ids[id] = true end
    end
    return ids
end
local MB_PROPERTY_IDS = {
    [11] = id_list([[829-830 838-839 938-941 943-948 951 953 956 968-970 973 975 979-981 985-987 1027 1029-1034 1039 1041
        1088-1090 1188-1199 1201 1390-1395 1397 1444 1476-1478 1481 1483 1489-1490 1508 1510 1517 1520 1586 1618
        1737 1854 1914 1936 1940-1943 1982-1983 1998 2001 2065-2067 2088-2092 2134-2138 2140 2272-2274 2278 2280
        2299-2301 2386 2444-2445 2468-2470 2472 2476-2479 2486-2487 2588-2590 2594 2743-2744 2891-2902 3161-3164
        3168-3172 3176 3179 3185 3188-3190 3192 3197-3204 3213-3217 3231-3240 3243-3245 3252-3257 3259 3261-3264
        3283-3286 3292-3297 3303 3305-3307 3310-3311 3314-3315 3322-3323 3336-3337 3351 3356 3381-3383 3385
        3411-3425 3431-3432 3434-3439 3445 3448 3454 3466-3473 3487-3501 3503 3536-3538 3542-3544 3551 3556-3561
        3579-3582 3585 3591-3596 3611 3617-3621 3623 3632-3634 3636-3640 3645 3647 3653-3658 3677-3680 3684-3688
        3691 3699-3702 3705 3707-3709 3711 3713 3715-3716 3718-3719 3721-3723 3725-3726 3732-3737 3740-3743 3840
        3842-3843 3845-3846 3849-3851 3853-3854 3857 3859 3863 3866-3868 3875 3877 3885 3891-3892 3894-3895 3897
        3900 3904-3905 3909-3911 3915 3919 3922-3923 3925 3927-3928 3930-3931 3933-3934 3938 3941-3942 4050 4124
        4158 4211-4214]]),
    [13] = id_list([[513 521 528-529 534 544 546-547 550 560 562-563 566 570 576 578 582 592 598 608 612 614 624 630 634 656
        667 672 674-675 677-678 681-683 685-686 689 691 695 698-700 707 709 717 723-724 726-728 732 736-737
        743-745 749 753 756-757 759 761-762 764-765 767-768 772 776-777 780 961 964 970]]),
}
local MB_EXTRA_TIME = {
    [4] = {[278]=2, [279]=2, [280]=2, [281]=2, [282]=2, [283]=2, [284]=2, [285]=2, [885]=2, [886]=2, [887]=2, [888]=2, [889]=2, [890]=2, [891]=2, [892]=2},
    [11] = {[1508]=4, [1510]=3, [2280]=4, [2902]=4, [3169]=3, [3254]=2, [3305]=4, [3435]=4, [3454]=4, 
        [3466]=3, [3467]=3, [3468]=3, [3469]=5, [3503]=2, [3556]=3, [3557]=4, [3560]=4, [3561]=3, 
        [3585]=4, [3595]=3, [3596]=4, [3618]=4, [3621]=4, [3623]=3, [3640]=4, [3657]=3, [3658]=4, 
        [3685]=3, [3705]=4, [3732]=3, [3733]=4, [3736]=4, [3737]=3},
    [13] = {},
}
local MB_HIT_MESSAGES = {[185] = true, [187] = true, [317] = true, [802] = true}

local MB_SC_CATEGORIES = {[3] = true, [4] = true, [11] = true, [13] = true}
local MB_PARTY_KEYS = {'p0','p1','p2','p3','p4','p5','a10','a11','a12','a13','a14','a15','a20','a21','a22','a23','a24','a25'}

-- Mob IDs of you, your party/alliance (including trusts) and their pets
local function mb_party_ids()
    local ids = {}
    local party = windower.ffxi.get_party()
    if not party then return ids end
    for _, key in ipairs(MB_PARTY_KEYS) do
        local member = party[key]
        if member then
            local mob = member.mob
            if mob and mob.id then
                ids[mob.id] = true
                if mob.pet_index and mob.pet_index > 0 then
                    local pet = windower.ffxi.get_mob_by_index(mob.pet_index)
                    if pet and pet.id then ids[pet.id] = true end
                end
            elseif member.id then
                ids[member.id] = true
            end
        end
    end
    return ids
end

-- Did this action put new skillchain properties on the monster without making a skillchain?
local function starts_new_chain(act, action)
    if not action or not MB_HIT_MESSAGES[action.message] then return false end
    if act.category == 3 then
        local skills = gearswap and gearswap.res and gearswap.res.weapon_skills
        local ws = skills and skills[act.param]
        return ws ~= nil and (ws.skillchain_a or '') ~= ''
    end
    local ids = MB_PROPERTY_IDS[act.category]
    return ids ~= nil and ids[act.param] == true
end

-- The nuke you're casting on this monster right now, if any
local function nuke_in_progress(target_id, actor_id)
    if not (state and state.AutoMBMode and state.AutoMBMode.value) then return end
    if player and actor_id == player.id then return end   -- your own action just finished, so nothing is being cast
    local casting, spell, started = midaction()
    if not casting or not spell or spell.action_type ~= 'Magic' then return end
    if spell.skill ~= 'Elemental Magic' and spell.skill ~= 'Divine Magic' then return end
    if not spell.target or spell.target.id ~= target_id then return end
    if type(started) == 'number' and os.time() - started > 20 then return end   -- leftover entry, not a real cast
    return spell
end

-- Run the whole midcast gear choice again for a spell that's still being cast, so every normal rule still applies
-- (casting mode, weapon locks, waist choice, F10 defense).
local function redo_midcast_gear(spell)
    if gearswap.gearswap_disabled then return end
    gearswap.refresh_globals(true)
    gearswap.equip_sets(function() midcast(spell) end, nil)
end

function check_skillchain(act)
    if not act or not MB_SC_CATEGORIES[act.category] or not act.targets then return end
    local now = os.clock()
    local party_ids
    for index, target in ipairs(act.targets) do
        local found
        for _, action in ipairs(target.actions or {}) do
            local msg = action.add_effect_message
            if msg and MB_SC_MESSAGES[msg] then found = msg end
        end
        -- Only the first target of an action takes skillchain properties
        local ended = not found and index == 1 and MB_WINDOWS[target.id] and starts_new_chain(act, (target.actions or {})[1])
        if found or ended then
            party_ids = party_ids or mb_party_ids()
            if party_ids[act.actor_id] then
                local nuke = nuke_in_progress(target.id, act.actor_id)
                local could_burst = nuke and is_sc_window_open(target.id, nuke.element)
                if ended then
                    MB_WINDOWS[target.id] = nil
                else
                    local last = MB_WINDOWS[target.id]
                    local step = (last and now < last.ends and last.step or 1) + 1
                    local extra = MB_EXTRA_TIME[act.category] and MB_EXTRA_TIME[act.category][act.param] or 0
                    local length = math.max(SC_WINDOW_DURATION - (step - 2), 4) + extra
                    local name = MB_SC_NAMES[found]
                    local elements
                    if name then
                        elements = {}
                        for _, element in ipairs(MB_SC_ELEMENTS[name]) do elements[element] = true end
                    end
                    MB_WINDOWS[target.id] = {ends = now + length, step = step, name = name, elements = elements}
                    local mob = windower.ffxi.get_mob_by_id(target.id)
                    windower.add_to_chat(121, '[GearSwap] SKILLCHAIN'..(name and ': '..name or '')..' on '..((mob and mob.name) or 'target')..
                        ' - BURST '..(name and table.concat(MB_SC_ELEMENTS[name], '/') or 'any element')..' ('..length..'s)')
                end
                if nuke and is_sc_window_open(target.id, nuke.element) ~= could_burst then
                    redo_midcast_gear(nuke)
                end
            end
        end
    end
end

-- target_id: the monster you're casting on (spell.target.id). Without it, true if ANY window is open.
-- element: the spell's element (spell.element). Without it, the element isn't checked.
function is_sc_window_open(target_id, element)
    local now = os.clock()
    if SCWindowOpen then
        if (now - SCWindowTimer) < SC_WINDOW_DURATION then
            return true
        end
        SCWindowOpen = false
    end
    if element == 'Thunder' then element = 'Lightning' end
    local open = false
    for id, window in pairs(MB_WINDOWS) do
        if now >= window.ends then
            MB_WINDOWS[id] = nil
        elseif (target_id == nil or id == target_id)
            and (element == nil or window.elements == nil or window.elements[element]) then
            open = true
        end
    end
    return open
end

-- Close the window on one monster, or all of them when no id is given.
function mb_window_close(target_id)
    if target_id then
        MB_WINDOWS[target_id] = nil
    else
        MB_WINDOWS = {}
        SCWindowOpen = false
    end
end

-- Manual control (gs c mb on/off/toggle). An "on" window applies to any target for SC_WINDOW_DURATION.
function mb_window_manual(open)
    if open == nil then open = not is_sc_window_open() end
    if open then
        SCWindowOpen = true
        SCWindowTimer = os.clock()
    else
        mb_window_close()
    end
    return open
end

windower.raw_register_event('action', function(act)
    check_skillchain(act)
end)
