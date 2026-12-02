#!/usr/bin/env python3
"""
GearLint - checks GearSwap gear files for mistakes GearSwap won't tell you about.

GearSwap silently skips any piece it can't use (a typo, a job that can't wear it, the wrong slot),
so a set can quietly be weaker than it looks. GearLint loads each Linktri_<JOB>_Gear.lua the way
Sel's framework does (in a sandbox, with stand-ins for the framework), collects every set, and
checks every piece against Windower's item data.

It never changes any file. It only reports.

Usage:
    pip install lupa
    python tools/gearlint/gearlint.py --resources <Windower Resources>/resources_data [--data data/Linktri]
                                      [--job DNC] [--markdown report.md]

Checks:
    unknown-item      no item has this name (typo or wrong abbreviation)
    wrong-job         this job can't wear it
    wrong-slot        it doesn't go in this slot
    rare-twice        a Rare item is used in two slots of the same set
    sortie-ear2       a Sortie job earring isn't in ear2 (house rule)
    dt-ring           Defending Ring used without Murky Ring in a set (house rule: Murky first)
    unresolved        a piece couldn't be worked out (built in code GearLint can't follow); info only

Ignore list (tools/gearlint/ignore.txt): one rule per line, "<check> <JOB or *> <item name or *>",
e.g.  "wrong-slot * Nyame Helm"  or  "unresolved DNC *". Lines starting with # are comments.
"""
import argparse, glob, json, os, re, sys
from lupa import luajit21 as LJ
from lupa import lua51 as L51

JOBS = {'WAR': 1, 'MNK': 2, 'WHM': 3, 'BLM': 4, 'RDM': 5, 'THF': 6, 'PLD': 7, 'DRK': 8, 'BST': 9, 'BRD': 10,
        'RNG': 11, 'SAM': 12, 'NIN': 13, 'DRG': 14, 'SMN': 15, 'BLU': 16, 'COR': 17, 'PUP': 18, 'DNC': 19,
        'SCH': 20, 'GEO': 21, 'RUN': 22}

# GearSwap slot names (and aliases) -> resources slot id
SLOTS = {'main': 0, 'sub': 1, 'range': 2, 'ranged': 2, 'ammo': 3, 'head': 4, 'body': 5, 'hands': 6, 'legs': 7,
         'feet': 8, 'neck': 9, 'waist': 10, 'ear1': 11, 'left_ear': 11, 'lear': 11, 'ear2': 12, 'right_ear': 12,
         'rear': 12, 'ring1': 13, 'left_ring': 13, 'lring': 13, 'ring2': 14, 'right_ring': 14, 'rring': 14,
         'back': 15}
SLOT_NAME = {0: 'main', 1: 'sub', 2: 'range', 3: 'ammo', 4: 'head', 5: 'body', 6: 'hands', 7: 'legs', 8: 'feet',
             9: 'neck', 10: 'waist', 11: 'ear1', 12: 'ear2', 13: 'ring1', 14: 'ring2', 15: 'back'}
RARE = 0x8000

# Sortie job earrings (base names; +1/+2 also count)
SORTIE_EARRINGS = ['Boii Earring', 'Bhikku Earring', 'Ebers Earring', 'Wicce Earring', 'Lethargy Earring',
                   "Skulker's Earring", "Chevalier's Earring", "Heathen's Earring", 'Nukumi Earring', 'Fili Earring',
                   'Amini Earring', 'Kasuga Earring', 'Hattori Earring', "Peltast's Earring", "Beckoner's Earring",
                   'Hashishin Earring', "Chasseur's Earring", 'Karagoz Earring', 'Maculele Earring',
                   'Arbatel Earring', 'Azimuth Earring', 'Erilaz Earring']

SORTIE_LOWER = {n.lower() for n in SORTIE_EARRINGS}

LUA_PRELUDE = r'''
local env = {}
local magic_mt
local function magic() return setmetatable({__magic = true}, magic_mt) end
magic_mt = {
  __index = function(t, k) if k == '__magic' then return nil end local m = magic(); rawset(t, k, m); return m end,
  __call = function() return magic() end,
  __concat = function(a, b) return tostring(a) .. tostring(b) end,
  __tostring = function() return '?' end,
  __add = function() return 0 end, __sub = function() return 0 end, __mul = function() return 0 end,
  __div = function() return 0 end, __unm = function() return 0 end, __len = function() return 0 end,
  __eq = function() return false end, __lt = function() return false end, __le = function() return false end,
}
local function autoviv()
  local mt = {}
  mt.__index = function(t, k) local n = setmetatable({}, mt); rawset(t, k, n); return n end
  return setmetatable({}, mt)
end
local function S(t) local s = {} for _, v in ipairs(t or {}) do s[v] = true end
  return setmetatable(s, {__index = {contains = function(self, x) return rawget(self, x) == true end}}) end
local function T(t) t = t or {} return setmetatable(t, {__index = {contains = function(self, x)
  for _, v in pairs(self) do if v == x then return true end end return false end}}) end
local function M(...) local a = {...}; local first = type(a[1]) == 'table' and a[1] or a
  local m = magic(); rawset(m, 'value', first[1]); rawset(m, 'current', first[1]); return m end
local function set_combine(...)
  local out = {}
  for _, s in ipairs({...}) do
    if type(s) == 'table' and not rawget(s, '__magic') then for k, v in pairs(s) do out[k] = v end end
  end
  return out
end
for k, v in pairs({pairs = pairs, ipairs = ipairs, type = type, tostring = tostring, tonumber = tonumber,
    pcall = pcall, select = select, unpack = unpack, next = next, rawget = rawget, rawset = rawset, error = error,
    setmetatable = setmetatable, getmetatable = getmetatable, assert = assert, print = function() end,
    string = string, table = table, math = math, os = {time = os.time, clock = os.clock, date = os.date}}) do env[k] = v end
env.S, env.T, env.M, env.L = S, T, M, T
env.set_combine = set_combine
env.sets = autoviv()
env.gear = {}
env.empty = 'empty'
env._G = env
setmetatable(env, {__index = function(t, k) local m = magic(); rawset(t, k, m); return m end})
GEARLINT_ENV = env
function gearlint_run(src, name)
  local chunk, err = loadstring(src, '=' .. name)
  if not chunk then return false, tostring(err) end
  setfenv(chunk, env)
  local ok, e = pcall(chunk)
  return ok, tostring(e or '')
end
function gearlint_call(fname)
  local f = rawget(env, fname)
  if type(f) ~= 'function' then return true, 'absent' end
  local ok, e = pcall(f)
  return ok, tostring(e or '')
end
'''


def load_items(res_dir):
    path = os.path.join(res_dir, 'items.lua')
    L = LJ.LuaRuntime()
    items = L.execute(open(path, encoding='utf-8').read())
    if isinstance(items, tuple):
        items = items[0]   # items.lua returns (items, field list)
    by_name = {}
    for _, it in items.items():
        info = {'id': it['id'], 'en': it['en'], 'enl': it['enl'] or it['en'], 'jobs': it['jobs'] or 0, 'slots': it['slots'] or 0,
                'flags': it['flags'] or 0, 'category': it['category']}
        for key in ('en', 'enl'):
            n = it[key]
            if n:
                lst = by_name.setdefault(n.lower(), [])
                if info not in lst:
                    lst.append(info)   # some names have several IDs (relic/mythic/empyrean/aeonic/prime stages)
    return by_name


def collect_sets(L, env):
    """Walk sets; return list of (path, {slot: value}) for every table that holds gear slots."""
    out, seen = [], set()

    def is_magic(t):
        return L.eval('function(t) return type(t) == "table" and rawget(t, "__magic") == true end')(t)

    def walk(t, path, depth):
        if depth > 12 or L.eval('type')(t) != 'table' or is_magic(t):
            return
        tid = L.eval('function(t) return tostring(t) end')(t)
        if tid in seen:
            return
        seen.add(tid)
        slots = {}
        children = []
        for pair in L.eval('function(t) local o = {} for k, v in pairs(t) do o[#o+1] = {k, v} end return o end')(t).values():
            key, val = pair[1], pair[2]
            if isinstance(key, str) and key.lower() in SLOTS:
                slots[key.lower()] = val
            elif L.eval('type')(val) == 'table':
                children.append((key, val))
        if slots:
            out.append((path, slots))
        for key, val in children:
            if isinstance(key, str) and re.match(r'^[A-Za-z_][A-Za-z0-9_]*$', key):
                walk(val, f'{path}.{key}', depth + 1)
            else:
                walk(val, f'{path}[{key!r}]', depth + 1)

    walk(env['sets'], 'sets', 0)
    return out


def piece_name(L, val):
    """Item name of a slot value, or None if it can't be worked out. Returns ('empty', ...) for empty."""
    t = L.eval('type')(val)
    if t == 'string':
        return val
    if t == 'table':
        if L.eval('function(t) return rawget(t, "__magic") == true end')(val):
            return None
        n = val['name']
        if isinstance(n, str):
            return n
    return None


def load_ignore(path):
    rules = []
    if os.path.exists(path):
        for line in open(path, encoding='utf-8'):
            line = line.strip()
            if not line or line.startswith('#'):
                continue
            parts = line.split(None, 2)
            if len(parts) == 3:
                rules.append((parts[0], parts[1].upper(), parts[2].lower()))
    return rules


def ignored(rules, check, job, item):
    for c, j, i in rules:
        if c == check and (j == '*' or j == job) and (i == '*' or (item and i == item.lower())):
            return True
    return False


def lint_job(job, gear_file, items_file, items_db):
    L = LJ.LuaRuntime(unpack_returned_tuples=True)
    L.execute(LUA_PRELUDE)
    env = L.globals().GEARLINT_ENV
    player = L.eval('function(env, job) local p = {main_job = job, sub_job = "NIN", name = "Linktri"} '
                    'rawset(env, "player", setmetatable(p, getmetatable(env.state or {}) or {})) end')
    player(env, job)
    notes = []
    if items_file and os.path.exists(items_file):
        ok, err = L.globals().gearlint_run(open(items_file, encoding='utf-8', errors='replace').read(), os.path.basename(items_file))
        if not ok:
            notes.append(f'Linktri-Items.lua did not fully load: {err}')
    ok, err = L.globals().gearlint_run(open(gear_file, encoding='utf-8', errors='replace').read(), os.path.basename(gear_file))
    if not ok:
        notes.append(f'top-level code stopped early: {err}')
    for fn in ('user_job_setup', 'user_setup', 'init_gear_sets'):
        ok, err = L.globals().gearlint_call(fn)
        if not ok:
            notes.append(f'{fn}() stopped early (sets after that point are not checked): {err}')

    findings = []
    pieces = []
    jobbit = 1 << JOBS[job]
    for path, slots in collect_sets(L, env):
        seen_rare = {}
        has_murky = has_defending = False
        for slot, val in slots.items():
            name = piece_name(L, val)
            if name is None:
                findings.append(('unresolved', path, slot, None, 'built in code GearLint cannot follow'))
                continue
            if name.lower() in ('empty', ''):
                continue
            pieces.append((path, name))
            lst = items_db.get(name.lower())
            it = lst[0] if lst else None
            if not it:
                findings.append(('unknown-item', path, slot, name, 'no item has this name (typo or wrong abbreviation?)'))
                continue
            sid = SLOTS[slot]
            if not any((not x['jobs']) or (x['jobs'] & jobbit) for x in lst):
                findings.append(('wrong-job', path, slot, name, f'{job} cannot equip this'))
            if not any((not x['slots']) or (x['slots'] & (1 << sid)) for x in lst):
                ok_slots = [SLOT_NAME[i] for i in range(16) if it['slots'] & (1 << i)]
                findings.append(('wrong-slot', path, slot, name, 'goes in ' + '/'.join(ok_slots)))
            if it['flags'] & RARE:
                key = it['en'].lower()
                if key in seen_rare and seen_rare[key] != slot:
                    findings.append(('rare-twice', path, slot, name, f'Rare item also in {seen_rare[key]}'))
                seen_rare.setdefault(key, slot)
            base = re.sub(r'\s*\+\d$', '', it['enl']).lower()
            if base in SORTIE_LOWER and SLOTS[slot] == 11:
                findings.append(('sortie-ear2', path, slot, name, 'Sortie earrings go in ear2'))
            if it['en'] == 'Murky Ring':
                has_murky = True
            if it['en'] == 'Defending Ring':
                has_defending = True
        if has_defending and not has_murky:
            findings.append(('dt-ring', path, '-', 'Defending Ring', 'one DT ring should be Murky Ring'))
    return findings, notes, pieces


def load_slipable(res_dir):
    L = LJ.LuaRuntime()
    sl = L.execute(open(os.path.join(res_dir, 'slips.lua'), encoding='utf-8').read())
    sl = sl[0] if isinstance(sl, tuple) else sl
    return {i for s in sl.values() for i in s['items'].values()}


def lua_table_file(path):
    if not path or not os.path.exists(path):
        return None
    L = LJ.LuaRuntime()
    t = L.execute(open(path, encoding='utf-8', errors='replace').read())
    t = t[0] if isinstance(t, tuple) else t
    def conv(x):
        if L.eval('type')(x) == 'table':
            keys = list(x.keys())
            if keys and all(isinstance(k, int) for k in keys):
                return [conv(x[k]) for k in sorted(keys)]
            return {k: conv(x[k]) for k in keys}
        return x
    return conv(t)


def porter_check(job, set_pieces, pp_file, keep_file, items_db, slipable):
    """set_pieces: list of (path, name). Returns (missing {name: [paths]}, unused [names], unknown [names], packing [names])."""
    plist = lua_table_file(pp_file) or []
    ex = lua_table_file(keep_file) or {}
    def ids(n):
        return {x['id'] for x in items_db.get(n.lower(), [])}
    def group(g):
        out = set()
        for k in ('ALL', job):
            for n in (ex.get(g) or {}).get(k) or []:
                out |= ids(n)
        return out
    keep, stored = group('keep'), group('stored')
    on_list, unknown = set(), []
    for n in plist:
        if ids(n):
            on_list |= ids(n)
        else:
            unknown.append(n)
    used, missing, packing = set(), {}, set()
    for path, name in set_pieces:
        i = ids(name)
        if not i:
            continue
        used |= i
        if (i & slipable) and not (i & on_list) and not (i & stored):
            en = items_db[name.lower()][0]['en']
            missing.setdefault(en, []).append(path)
        if path == 'sets.packing' and (i & on_list):
            packing.add(items_db[name.lower()][0]['en'])
    unused = [n for n in plist if ids(n) and not (ids(n) & (used | keep))]
    return missing, unused, unknown, sorted(packing)


SEVERITY = {'unknown-item': 'error', 'wrong-job': 'error', 'wrong-slot': 'error', 'rare-twice': 'error',
            'sortie-ear2': 'rule', 'dt-ring': 'rule', 'unresolved': 'info'}


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--resources', required=True, help='Windower Resources resources_data folder')
    ap.add_argument('--data', default='data/Linktri', help='folder with <Name>_<Job>_Gear.lua files')
    ap.add_argument('--job', help='only this job (e.g. DNC)')
    ap.add_argument('--markdown', help='also write a markdown report here')
    ap.add_argument('--porter', help='PorterPacker data folder: also compare each job with its PorterPacker list')
    ap.add_argument('--summary-json', help='write counts (errors, broken files) here for CI')
    ap.add_argument('--fail-on-broken', action='store_true', help='exit 1 if any .lua file has broken code')
    ap.add_argument('--show-info', action='store_true', help='also list "unresolved" (info) findings')
    args = ap.parse_args()

    items_db = load_items(args.resources)
    total = {'error': 0, 'rule': 0, 'info': 0}
    md = ['# GearLint report', '']
    here = os.path.dirname(os.path.abspath(__file__))
    rules = load_ignore(os.path.join(here, 'ignore.txt'))
    items_file = next(iter(glob.glob(os.path.join(args.data, '*-Items.lua'))), None)

    # Broken code check: every .lua in the folder, strict Lua 5.1 (what Windower runs; no goto).
    broken = []
    checker = L51.LuaRuntime().eval('function(s, n) local f, e = loadstring(s, "=" .. n) return e or "" end')
    for lf in sorted(glob.glob(os.path.join(args.data, '*.lua'))):
        err = checker(open(lf, encoding='utf-8', errors='replace').read(), os.path.basename(lf))
        if err:
            broken.append((os.path.basename(lf), err))
    if broken:
        print('BROKEN CODE (GearSwap cannot load these files):')
        md.append('## Broken code (GearSwap cannot load these files)')
        for n, e in broken:
            print(f'   {e}')
            md.append(f'- `{e}`')
        md.append('')

    files = sorted(glob.glob(os.path.join(args.data, '*_*_Gear.lua')))
    porter = {}
    name_prefix = os.path.basename(os.path.normpath(args.data))
    keep_file = os.path.join(args.data, f'{name_prefix}-PorterKeep.lua')
    slipable = load_slipable(args.resources) if args.porter else set()
    for f in files:
        m = re.search(r'_([A-Za-z]{3})_Gear\.lua$', f)
        if not m or m.group(1).upper() not in JOBS:
            continue
        job = m.group(1).upper()
        if args.job and job != args.job.upper():
            continue
        findings, notes, pieces = lint_job(job, f, items_file, items_db)
        if args.porter:
            pp_file = os.path.join(args.porter, f'{name_prefix}_{job}.lua')
            if os.path.exists(pp_file):
                porter[job] = porter_check(job, pieces, pp_file, keep_file, items_db, slipable)
        findings = [x for x in findings if not ignored(rules, x[0], job, x[3])]
        shown = [x for x in findings if args.show_info or SEVERITY[x[0]] != 'info']
        for x in findings:
            total[SEVERITY[x[0]]] += 1
        info_n = sum(1 for x in findings if SEVERITY[x[0]] == 'info')
        head = f'{job} ({os.path.basename(f)}): {sum(1 for x in findings if SEVERITY[x[0]] != "info")} finding(s)' + (f', {info_n} info' if info_n and not args.show_info else '')
        print(head)
        md.append(f'## {head}')
        for n in notes:
            print(f'   note: {n}')
            md.append(f'- note: {n}')
        dt = [x for x in shown if x[0] == 'dt-ring']
        shown = [x for x in shown if x[0] != 'dt-ring']
        if dt:
            names = ', '.join(x[1] for x in dt[:3]) + (f' (+{len(dt) - 3} more)' if len(dt) > 3 else '')
            shown.append(('dt-ring', f'{len(dt)} set(s)', '-', 'Defending Ring', 'no Murky Ring alongside: ' + names))
        for check, path, slot, name, why in sorted(shown, key=lambda x: (SEVERITY[x[0]], x[1], x[2])):
            line = f'   [{SEVERITY[check]}] {check}: {path} {slot} "{name}": {why}' if name else f'   [{SEVERITY[check]}] {check}: {path} {slot}: {why}'
            print(line)
            md.append('- ' + line.strip())
        md.append('')
    if porter:
        md.append('# PorterPacker lists vs GearSwap sets')
        md.append('')
        md.append(f'Exceptions go in data/{name_prefix}/{name_prefix}-PorterKeep.lua. Info only: nothing here fails a run or opens an issue.')
        md.append('')
        print('PorterPacker lists vs GearSwap sets:')
        for job, (missing, unused, unknown, packing) in sorted(porter.items()):
            if not (missing or unused or unknown or packing):
                continue
            md.append(f'## {job}')
            print(f' {job}:')
            if missing:
                line = 'Used in a set but not on the list: ' + ', '.join(f'{n} ({v[0]}' + (f' +{len(v) - 1}' if len(v) > 1 else '') + ')' for n, v in sorted(missing.items()))
                md.append('- ' + line); print('   ' + line)
            if packing:
                line = 'On the list but also in sets.packing: ' + ', '.join(packing)
                md.append('- ' + line); print('   ' + line)
            if unknown:
                line = 'On the list but no item has that name: ' + ', '.join(unknown)
                md.append('- ' + line); print('   ' + line)
            if unused:
                line = f'On the list but no set uses it ({len(unused)}): ' + ', '.join(unused)
                md.append('- ' + line); print('   ' + line)
            md.append('')
    summary = (f'BROKEN CODE in {len(broken)} file(s). ' if broken else '') + f'Total: {total["error"]} error(s), {total["rule"]} house-rule finding(s), {total["info"]} info'
    print(summary)
    md.insert(2, summary)
    md.insert(3, '')
    if args.markdown:
        open(args.markdown, 'w', encoding='utf-8').write('\n'.join(md) + '\n')
    if args.summary_json:
        json.dump({'errors': total['error'], 'rules': total['rule'], 'broken': len(broken)}, open(args.summary_json, 'w'))
    # Gear findings never fail the run. Broken code does, but only when asked (CI).
    return 1 if (broken and args.fail_on_broken) else 0


if __name__ == '__main__':
    sys.exit(main())
