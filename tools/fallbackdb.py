#!/usr/bin/env python3
"""Writes GearFallbacks.lua: how each item in the ready-made sets can be had, and each set's ranked
next best items, for the Gear Planner's source checks (PvP, Raiding, Dungeons, Questing and open world, Crafting).

  python tools/fallbackdb.py             write GearFallbacks.lua
  python tools/fallbackdb.py --raids     also list each level 60 set's raid gear against its own picks

Run it after changing a ready-made set (GearCatalog.lua), the spec profiles or the item data. Offline: it reads
the addon itself, the client tables (through tools/rank-gear.py) and the warcraftdb pages in tools/.cache.

Ways an item can be had, one letter each: P PvP, R raids open on Forever, D dungeons (and quests done in one),
O quests, vendors, creatures and drops out in the world, W a rare world drop (O, with rare drops on),
C crafted, X crafted from raid materials (needs crafting and raids).
"""
import importlib.util, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
DB = os.path.join(HERE, ".cache", "warcraftdb")
OPEN_RAIDS = ("Hyjal Summit", "The Barrow Deeps", "Onyxia's Lair")  # open on Forever (Karl, 2026-12-22)
RAID_ZONES = {"Naxxramas", "Ahn'Qiraj", "Zul'Gurub", "Ruins of Ahn'Qiraj", "Blackwing Lair", "Onyxia's Lair",
              "The Barrow Deeps", "Hyjal Summit", "Molten Core", "Silithus"}
BATTLEGROUNDS = {"Alterac Valley", "Arathi Basin", "Warsong Gulch"}
WAYS_BY_HAND = {19024: "P", 18706: "P"}  # the Gurubashi Arena's trinkets

# Relics have no stats to score: our own order per spec, best first (their effects read from the client's
# spell tables, 2026-12-22). The two raid relics' effects are scripted there, so they are left out.
RELICS = {
    "balance": [23197, 272430, 249441, 249396, 263411],
    "feraldps": [22397, 220606, 263411, 249396],
    "feraltank": [23198, 279251, 272428, 263411, 249396],
    "DRUID restoration": [22398, 272429, 279250, 249396, 263411],
    "PALADIN holy": [272436, 279248, 23201, 22401, 249442, 249397],
    "PALADIN protection": [272435, 279247, 22401, 249442, 249397],
    "retribution": [272435, 23203, 22401, 249397, 249442],
    "elemental": [23199, 22395, 272433, 228176, 249398, 263412],
    "enhancement": [22395, 272432, 272433, 249398, 263412],
    "SHAMAN restoration": [272431, 23200, 22345, 279249, 249398, 263412],
}


def page(site, item):
    try:
        with open(os.path.join(DB, site, "%d.json" % item), encoding="utf-8") as f:
            return json.load(f)["tabs"]
    except (OSError, ValueError, KeyError):
        return {}


def rows(tabs, name):
    return (tabs.get(name) or {}).get("rows") or []


def evidence(client):
    """({item: quest ways}, items sold for battleground marks or honor, items seen dropped in Onyxia's Lair on Forever)"""
    with open(os.path.join(ROOT, "Npcs.lua"), encoding="utf-8") as f:
        dungeons = set(re.findall(r'id = "dungeon:\w+", name = "([^"]+)"', f.read())) | {"The Deadmines", "Dalaran"}
    quests, onyxia = {}, set()
    ids = {int(n[:-5]) for site in ("item", "forever") for n in os.listdir(os.path.join(DB, site)) if n.endswith(".json")}
    for i in ids:
        forever = page("forever", i)
        tabs = forever if client == "forever" and rows(forever, "reward-from") else page("item", i) or forever
        ways = set()
        for r in rows(tabs, "reward-from"):
            zone, kind = r.get("zone"), r.get("quest_type")
            if kind == "PvP" or zone in BATTLEGROUNDS:
                ways.add("P")
            elif kind == "Dungeon" or (zone in dungeons and zone not in RAID_ZONES) or (kind == "Raid" and zone == "Blackrock Spire"):
                ways.add("D")
            else:
                ways.add("O")
        if ways:
            quests[i] = "".join(sorted(ways))
        if rows(forever, "dropped-by") and any(r.get("instance_name") == "Onyxia's Lair" for r in rows(forever, "source")):
            onyxia.add(i)
    with open(os.path.join(ROOT, "GearLinks.lua"), encoding="utf-8") as f:
        links = f.read()

    def block(name):
        return re.search(r"FGT\.%s = \[==\[\n(.*?)\n\]==\]" % name, links, re.S).group(1).split("\n")
    officers = {l.split("|")[0] for n in ("GEARNPCS", "GEARNPCS_FOREVER") for l in block(n) if "Supply Officer" in l.split("|")[2]}
    pvp = {int(l.split("|")[0]) for n in ("GEARLINKS", "GEARLINKS_FOREVER") for l in block(n)
           if l.split("|")[1] == "V" and set(l.split("|")[2].split(",")) <= officers}
    return quests, pvp, onyxia


LUA = r'''
local Cat, P = STUB_NS.GearCatalog, loadstring(PROFILES)()
local SCHOOL = { L = 1, F = 1, N = 1, O = 1, D = 1, M = 1 }
local CODES = { "a", "s", "t", "i", "p", "A", "S", "H", "L", "F", "N", "O", "D", "M", "h", "c", "d", "m" }
local W, spec
local raw = {}
local function RawOf(item)
    local r = raw[item.id]; if r then return r end
    r = {}
    for _, c in ipairs(CODES) do
        local v = SCHOOL[c] and Cat.SchoolOnly(item, c) or Cat.Stat(item, c)
        if v ~= 0 then r[c] = v end
    end
    raw[item.id] = r
    return r
end
-- (as tools/rank-gear.py scores an item, with its stats kept between specs)
local function Score(item, slot, bonus)
    local t = 0
    for c, v in pairs(RawOf(item)) do t = t + (W[c] or 0) * v end
    if bonus then for _, c in ipairs(CODES) do t = t + (W[c] or 0) * (bonus.values[c] or 0) end end
    local x = EXTRA[item.id]
    if x then
        t = t + ((slot == 18 and W.R or slot == 17 and W.w or slot == 16 and W.W) or 0) * x[1] + (W.X or 0) * x[2]
    end
    return t
end
--QUEST--
--RAID--
--SLOTS--
local acq = { Horde = {}, Alliance = {}, any = {} }
local function Acq(item, side)
    local c = acq[side or "any"]
    if c[item.id] == nil then c[item.id] = Cat.Acquisition(item, side) or "" end
    return c[item.id]
end
-- a set's own rare drops (it names a farmable pick for them) count as rare, epic or not
local RARE = {}
for _, p in pairs(Cat.PRESETS) do for slot in pairs(p.rare or {}) do RARE[p.slots[slot]] = true end end
-- What a candidate needs to know of an item for one side: its ways, professions, and whether it is out.
local info = {}
local function Info(item, side)
    local key = item.id .. side
    if info[key] then return info[key] end
    local how, r = Acq(item, side), {}
    info[key] = r
    if item.name:find("^QA") or item.name:find("Test") or how:find("not revealed", 1, true) or how:find("Source unknown", 1, true)
        or how:find((side == "Horde" and "Alliance" or "Horde") .. " only", 1, true)
        or (Acq(item, nil):find("^Complete {quest") and not how:find("^Complete {quest")) then r.out = true end
    local kind, source = Cat.SourceKind(item), Cat.Source(item) or {}
    local ways = HAND[item.id]
    if not ways then
        if kind == "pvp" or PVP[item.id] then ways = "P"
        elseif kind == "craft" then ways = "C"
        elseif kind == "instance" then ways = "D"
        elseif kind == "quest" then ways = QUESTS[item.id] or "O"
        elseif (item.q or 0) >= 4 and how:find("world drop", 1, true) then ways = "W"
        else ways = "O" end
    end
    if RARE[item.id] and ways == "O" then ways = "W" end
    if kind ~= "quest" and QUESTS[item.id] then for w in QUESTS[item.id]:gmatch(".") do if not ways:find(w) then ways = ways .. w end end end
    if CLIENT == "forever" then
        local place = table.concat({ how, source.place or "", source.where or "", source.label or "" }, " ")
        for _, name in ipairs(OPEN) do
            if kind == "instance" and place:find(name, 1, true) then
                ways, r.raid = "R", true
                if name == "Onyxia's Lair" and not ONYXIA[item.id] then r.out = true end -- Classic's loot, not seen on Forever
            end
        end
        for _, x in ipairs(Cat.Reagents(item.id) or {}) do if kind == "craft" and x[1] == 274030 then ways, r.raid = "X", true end end
    end
    -- anything else the pre-raid rule keeps out stays out; PvP gear up to item level 66 is a fair next best
    if not r.raid and Raid(item, how) and not (ways == "P" and (item.ilvl or 0) <= 66) then r.out = true end
    if (item.req or 0) == 0 and how:find("^Complete") then r.quest = QuestLevel(item.id) or 0 end
    r.ways, r.skill, r.uses = ways, (ways:find("[CX]") and Cat.CraftSkill(item)) or "", {}
    for _, need in ipairs(Cat.Needs(item) or {}) do r.uses[need.name] = true end
    return r
end
-- f can stand in for e whenever e can be had: a way at least as open for each of e's, no profession e doesn't need
local function Covers(f, e)
    for name in pairs(f.uses) do if not e.uses[name] then return false end end
    for w in e.ways:gmatch(".") do
        local ok = f.ways:find(w) and (not (w == "C" or w == "X") or f.skill == e.skill)
            or (w == "W" and f.ways:find("O"))
            or (w == "X" and (f.ways:find("R") or (f.ways:find("C") and f.skill == e.skill)))
        if not ok then return false end
    end
    return true
end
local used = {}
local classes, ids = {}, {}
for id, p in pairs(Cat.PRESETS) do if (p.forever and true or false) == (CLIENT == "forever") then ids[#ids + 1] = id end end
table.sort(ids)
local cands = {}
local function Candidates(class, side, level)
    local key = class .. side .. level
    if cands[key] then return cands[key] end
    local out = {}
    for _, s in ipairs(SLOTS) do
        local l = {}
        for _, item in ipairs(Cat.Search(s[2], { class = class, faction = side, level = level, usable = true,
            revealedOnly = CLIENT == "forever" or nil })) do
            local n = Info(item, side)
            -- (a stand-in has to be something a player can go and get: rare world drops only where a set names them itself)
            if not n.out and n.ways ~= "W" and (item.req or 0) <= level and not (n.quest and n.quest > level + 8) and (not n.raid or level == 60) then l[#l + 1] = item end
        end
        out[s[1]] = l
    end
    cands[key] = out
    return out
end
for _, id in ipairs(ids) do
    local p = Cat.PRESETS[id]
    W, spec = P.Weights(p.class, p.specId or "marksmanship", p.level, CLIENT)
    assert(W, "no profile for " .. id)
    local relics = RELICS[p.specId or ""] or RELICS[p.class .. " " .. (p.specId or "")]
    for _, side in ipairs(p.faction and { p.faction } or { "Horde" }) do
        local cand, line = Candidates(p.class, side, p.level), {}
        for _, s in ipairs(SLOTS) do
            local slot, list, seen = s[1], {}, {}
            local function OffOk(item)
                if item.twoHand or spec.hands == "two" then return false end
                if spec.hands == "shield" then return item.sub == 406 end
                if spec.hands == "single" then return item.sub == 406 or item.inv == 23 end
                if spec.hands == "dual" then return item.sub < 300 end
                return true
            end
            local function Entry(item)
                local e, rolls = { item = item, n = Info(item, side) }, Cat.Bonuses(item)
                if rolls then
                    for _, r in ipairs(rolls) do
                        local v = Score(item, slot, r.bonus)
                        if not e.score or v > e.score then e.score, e.bonus = v, r.bonus.id end
                    end
                end
                e.score = e.score or Score(item, slot)
                if slot == 18 and relics then
                    e.score = 0
                    for i, relic in ipairs(relics) do if relic == item.id then e.score = 100 - i end end
                end
                return e
            end
            for _, item in ipairs(cand[slot]) do
                local ok = true
                if slot == 16 then ok = (not spec.dagger or item.sub == 215) and not (spec.noDagger and item.sub == 215)
                    and not (spec.hands == "two" and not item.twoHand) and not (spec.hands == "shield" and item.twoHand) end
                if slot == 17 then ok = OffOk(item) end
                if slot == 18 and spec.ranged and item.sub == 216 then ok = false end
                if ok then local e = Entry(item); if e.score > 0 then list[#list + 1] = e; seen[item.id] = e end end
            end
            -- the set's own picks are always there, so anything can be weighed against them
            for _, at in ipairs(slot == 11 and { 11, 12 } or slot == 13 and { 13, 14 } or { slot }) do
                for _, from in ipairs({ "slots", "swaps", "rare" }) do
                    local own = p[from] and p[from][at]
                    local item = own and Cat.Get(own)
                    if item then
                        if not seen[own] then seen[own] = Entry(item); list[#list + 1] = seen[own] end
                        seen[own].own = true
                        if from == "slots" then
                            local roll = p.bonuses and p.bonuses[at]
                            if roll then seen[own].score, seen[own].bonus = Score(item, slot, Cat.ItemBonus(item, roll)), roll end
                            if RAIDS_TOO then seen[own].pick = true end
                        end
                    end
                end
            end
            table.sort(list, function(x, y) if x.score ~= y.score then return x.score > y.score end return x.item.id < y.item.id end)
            local keep, need = {}, (slot == 11 or slot == 13 or slot == 16 or slot == 17) and 2 or 1
            for _, e in ipairs(list) do
                local covered = 0
                for _, f in ipairs(keep) do
                    if (slot ~= 16 or (f.item.twoHand and true or false) == (e.item.twoHand and true or false)) and Covers(f.n, e.n) then covered = covered + 1 end
                end
                if e.own or covered < need then keep[#keep + 1] = e end
            end
            local out = {}
            for _, e in ipairs(keep) do
                used[e.item.id] = e.n.ways
                out[#out + 1] = e.item.id .. ":" .. math.max(0, math.floor(e.score * 10 + 0.5)) .. (e.bonus and (":" .. e.bonus) or "")
            end
            if out[1] then line[#line + 1] = slot .. "=" .. table.concat(out, ",") end
            if RAIDS_TOO and p.level == 60 then
                local low
                for _, e in ipairs(keep) do if e.pick then low = low and math.min(low, e.score) or e.score end end
                local text = {}
                for _, e in ipairs(list) do
                    if e.pick then text[#text + 1] = ("[%s %.1f]"):format(e.item.name, e.score)
                    elseif e.n.raid and e.score > (low or 0) and #text < 7 then text[#text + 1] = ("%s #%d %.1f"):format(e.item.name, e.item.id, e.score) end
                end
                io.write("T|" .. id .. "|" .. s[2] .. "|" .. table.concat(text, ", ") .. "\n")
            end
        end
        io.write("S|" .. id .. "|" .. table.concat(line, "|") .. "\n")
    end
end
for id, ways in pairs(used) do io.write("I|" .. id .. ":" .. ways .. "\n") end
'''


def lua(value):
    if isinstance(value, dict):
        return "{" + ",".join("[%s]=%s" % (k if isinstance(k, int) else lua(k), lua(v)) for k, v in value.items()) + "}"
    if isinstance(value, (list, tuple)):
        return "{" + ",".join(lua(v) for v in value) + "}"
    if isinstance(value, bool):
        return str(value).lower()
    if isinstance(value, (int, float)):
        return str(value)
    return '"%s"' % value.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def run(client, raids):
    """The set lines, item ways and raid listing for one client, from the addon running in its test stub."""
    import contextlib, io, subprocess
    if "--child" not in sys.argv:
        out = subprocess.run([sys.executable, os.path.abspath(__file__), "--child", client] + (["--raids"] if raids else []),
                             cwd=ROOT, capture_output=True, text=True, encoding="utf-8")
        if out.returncode:
            sys.exit(out.stdout[-2000:] + out.stderr[-4000:])
        return out.stdout.splitlines()
    spec = importlib.util.spec_from_file_location("rank_gear", os.path.join(HERE, "rank-gear.py"))
    rank = importlib.util.module_from_spec(spec); spec.loader.exec_module(rank)
    code = rank.LUA
    quest = code[code.index("local function QuestLevel"):code.index("-- pre-raid (Karl")]
    raid = code[code.index("local RAIDS"):code.index("local function Blocked")]
    slots = code[code.index("local SLOTS"):code.index("local best, lists")]
    quests, pvp, onyxia = evidence(client)
    with open(os.path.join(HERE, "spec-profiles.lua"), encoding="utf-8") as f:
        profiles = f.read()
    extra = {int(i): [d, a] for i, (d, a) in rank.weapon_and_armor(client).items() if d or a}
    setup = "EXTRA=%s\nQUESTS=%s\nPVP=%s\nONYXIA=%s\nHAND=%s\nOPEN=%s\nRELICS=%s\nPROFILES=%s\nCLIENT=%s\nRAIDS_TOO=%s\n" % (
        lua(extra), lua(quests), lua({i: True for i in pvp}), lua({i: True for i in onyxia}), lua(WAYS_BY_HAND), lua(OPEN_RAIDS),
        lua(RELICS), lua(profiles), lua(client), lua(raids))
    os.chdir(ROOT)
    src = open("tools/check.py", encoding="utf-8").read()
    env = {"__name__": "fallbackdb"}
    exec(compile(src[:src.index("ok_all = True")].replace("__file__", "'tools/check.py'"), "tools/check.py", "exec"), env)
    body = LUA.replace("--QUEST--", quest).replace("--RAID--", raid).replace("--SLOTS--", slots)
    env["session"](None, after_login=setup + body, forever=client == "forever")
    return []


HEAD = """-- Generated by tools/fallbackdb.py; do not edit by hand. The Gear Planner's source checks on ready-made sets.
-- GEARWAYS: item id:ways. P PvP, R raids open on Forever, D dungeons, O quests, vendors and the open world,
-- W a rare world drop (O, with rare drops on), C crafted, X crafted from raid materials (C and R).
-- GEARFALLBACKS: set id|slot=item:score:random bonus,... best first (rings under 11, trinkets under 13). The score
-- is ten times tools/rank-gear.py's, and only means something against others in the same set.
local _, FGT = ...
"""


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    raids = "--raids" in sys.argv
    if "--child" in sys.argv:
        run(sys.argv[sys.argv.index("--child") + 1], raids)
        return
    ways, sets = {}, {}
    for client in ("forever", "classic"):
        for line in run(client, raids):
            kind, _, rest = line.partition("|")
            if kind == "I":
                i, w = rest.split(":")
                ways.setdefault(int(i), w)  # Forever's answer first; Classic Era's lists add theirs
            elif kind == "S":
                name, _, slots = rest.partition("|")
                sets[name] = slots
            elif kind == "T":
                print(rest)
    if not sets:
        sys.exit("no sets came back")
    text = HEAD + "FGT.GEARWAYS = [==[\n" + " ".join("%d:%s" % x for x in sorted(ways.items())) + "\n]==]\n"
    # a set whose list is another's word for word names it instead
    first, lines = {}, []
    for name in sorted(sets):
        if sets[name] in first:
            lines.append("%s|=%s" % (name, first[sets[name]]))
        else:
            first[sets[name]] = name
            lines.append(name + "|" + sets[name])
    text += "FGT.GEARFALLBACKS = [==[\n" + "\n".join(lines) + "\n]==]\n"
    with open(os.path.join(ROOT, "GearFallbacks.lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("GearFallbacks.lua: %d sets, %d items, %d KB" % (len(sets), len(ways), len(text) // 1024), file=sys.stderr)


if __name__ == "__main__":
    main()
