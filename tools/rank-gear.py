#!/usr/bin/env python3
"""Rank gear for one spec at one level with its profile (tools/spec-profiles.lua), to draft
ready-made sets: the best items per slot, the best whole set, and an existing set's score.

  python tools/rank-gear.py DRUID balance 20 --faction Horde            (Forever, the default)
  python tools/rank-gear.py MAGE fire 20 --faction Horde --compare mage_fire_20_horde
  python tools/rank-gear.py ROGUE combat 60 --client classic --rolls

Options: --client forever|classic, --faction Alliance|Horde, --rolls (count random bonuses, best roll),
--prof (count profession-only items; on with --compare), --top N (items listed per slot), --compare <preset id>,
--farm (no epic world drops), --preraid (no raids, world bosses, PvP ranks or item level 67 up).

Weapon DPS and armor are not in GearData.lua: they come from the client tables in tools/.cache
(Classic's ItemSparse has them; Forever works them out from its ItemDamage and ItemArmor tables, which
match Classic on 98% of shared items). Trinket effects ("Use:", "Chance on hit:") are not scored. Spellcaster
weapons' spell damage comes from GearData.lua (geardb.py's Flags_4 rule).
"""
import argparse, csv, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.join(HERE, ".cache")
sys.path.insert(0, HERE)


def table(name):
    with open(os.path.join(CACHE, name + ".csv"), encoding="utf-8", newline="") as f:
        return {r.get("ID") or r.get("ItemLevel"): r for r in csv.DictReader(f)}


def weapon_and_armor(client):
    """{item id: (weapon DPS, armor)} from the client tables."""
    era, out = table("era-ItemSparse"), {}
    for i, r in era.items():
        dps = 0.0
        if float(r.get("ItemDelay") or 0) and float(r.get("MaxDamage_0") or 0):
            dps = (float(r["MinDamage_0"]) + float(r["MaxDamage_0"])) / 2 / (float(r["ItemDelay"]) / 1000)
        out[i] = (dps, float(r.get("Resistances_0") or 0))
    if client != "forever":
        return out
    sparse, item = table("forever-ItemSparse"), table("forever-Item")
    for name, rows in (("ItemSparse", sparse), ("Item", item)):  # Forever's hotfixes replace whole rows
        path = os.path.join(HERE, "forever-hotfixes", name + ".csv")
        if os.path.exists(path):
            with open(path, encoding="utf-8", newline="") as f:
                rows.update({r["ID"]: r for r in csv.DictReader(f)})
    damage = {n: {r["ItemLevel"]: r for r in table("forever-ItemDamage" + n).values()}
              for n in ("OneHand", "TwoHand", "OneHandCaster", "TwoHandCaster", "Ranged", "Thrown", "Wand")}
    total = {r["ItemLevel"]: r for r in table("forever-ItemArmorTotal").values()}
    quality, shield, location = table("forever-ItemArmorQuality"), table("forever-ItemArmorShield"), table("forever-ArmorLocation")
    shield = {r["ItemLevel"]: r for r in shield.values()}
    kinds = {"1": ("Cloth", "Clothmodifier"), "2": ("Leather", "Leathermodifier"), "3": ("Mail", "Chainmodifier"), "4": ("Plate", "Platemodifier")}
    for i, r in sparse.items():
        meta = item.get(i)
        if not meta:
            continue
        level, q, inv, sub = r["ItemLevel"], "Quality_" + r["OverallQualityID"], meta["InventoryType"], meta["SubclassID"]
        dps, armor = 0.0, 0.0
        if meta["ClassID"] == "2" and level in damage["OneHand"]:
            caster = "Caster" if int(r.get("Flags_1") or 0) & 0x200 else ""
            kind = ("Wand" if sub == "19" else "Thrown" if sub == "16" else "Ranged" if sub in ("2", "3", "18")
                    else ("TwoHand" if inv == "17" else "OneHand") + caster)
            dps = float(damage[kind][level].get(q) or 0)
        elif meta["ClassID"] == "4":
            if sub in kinds and level in total and inv in location:
                name, mod = kinds[sub]
                armor = float(total[level][name]) * float(quality[level]["Qualitymod_" + r["OverallQualityID"]]) * float(location[inv][mod])
            elif sub == "6" and level in shield:
                armor = float(shield[level].get(q) or 0)
        if int(r.get("Flags_4") or 0) & 0x600:
            # spellcaster weapons hit softer in game than the tables say (their spell damage is in
            # GearData.lua): about 74% for two-handers, 66% for one-handers, from 12 seen in game
            dps *= 0.742 if inv == "17" else 0.665
        out[i] = (round(dps, 1), round(armor))
    return out


LUA = r'''
local Cat, P = STUB_NS.GearCatalog, loadstring(PROFILES)()
local W, spec = P.Weights(CLASS, SPEC, LEVEL, CLIENT)
assert(W, "no profile for " .. CLASS .. " " .. SPEC)
local SCHOOL = { L = 1, F = 1, N = 1, O = 1, D = 1, M = 1 }
local CODES = { "a", "s", "t", "i", "p", "A", "S", "H", "L", "F", "N", "O", "D", "M", "h", "c", "d", "m" }
local function Raw(item, code) return SCHOOL[code] and Cat.SchoolOnly(item, code) or Cat.Stat(item, code) end
-- the item's score in this slot, with a random bonus or none
local function Score(item, slot, bonus)
    local total = 0
    for _, c in ipairs(CODES) do total = total + (W[c] or 0) * (Raw(item, c) + (bonus and bonus.values[c] or 0)) end
    local x = EXTRA[item.id]
    if x then
        local dps = x[1]
        if slot == 18 then total = total + (W.R or 0) * dps
        elseif slot == 17 then total = total + (W.w or 0) * dps
        elseif slot == 16 then total = total + (W.W or 0) * dps end
        total = total + (W.X or 0) * x[2]
    end
    return total
end
-- the lowest level of the quests that reward an item (GearLinks.lua, either list), nil when none says
local function QuestLevel(id)
    local low
    for _, list in ipairs({ "GEARLINKS_FOREVER", "GEARLINKS" }) do
        local ids = ("\n" .. (STUB_NS[list] or "")):match("\n" .. id .. "|Q|([^\n]*)")
        for q in (ids or ""):gmatch("%d+") do
            for _, ql in ipairs({ "GEARQUESTS_FOREVER", "GEARQUESTS" }) do
                local lv = tonumber(("\n" .. (STUB_NS[ql] or "")):match("\n" .. q .. "|[^\n]*|(%d+)\n"))
                if lv and (not low or lv < low) then low = lv end
            end
        end
    end
    return low
end
-- pre-raid (Karl, 2026-12-21): no raid, world boss or PvP rank gear; nothing above item level 66 (Molten Core's floor)
local RAIDS = { "Molten Core", "Onyxia", "Blackwing Lair", "Zul'Gurub", "Ahn'Qiraj", "Naxxramas", "Hyjal Summit",
    "Barrow Deeps", "Well of Eternity", "Stormrage Barrow Dens", "Azuregos", "Kazzak", "Emeriss", "Lethon", "Taerar", "Ysondre" }
-- raid materials: Fiery Core, Lava Core, Core Leather, Elementium Ore, Primal Tiger and Bat Leather, Bloodvine,
-- Souldarite, Powerful Mojo (Molten Core, Blackwing Lair, Zul'Gurub); Forever's Malleable Essence of Nature
-- (disenchanted from Hyjal Summit and Barrow Deeps items)
local RAID_REAGENTS = { [17010] = true, [17011] = true, [17012] = true, [18562] = true, [19767] = true, [19768] = true,
    [19726] = true, [19774] = true, [19943] = true, [274030] = true }
local function Raid(item, how)
    if (item.ilvl or 0) > 66 or Cat.SourceKind(item) == "pvp" then return true end
    -- the Ahn'Qiraj rings (The Path of the Conqueror and its kin, Anachronos in Tanaris)
    if item.name:find("Bronze Dragonflight", 1, true) then return true end
    for _, r in ipairs(Cat.Reagents(item.id) or {}) do if RAID_REAGENTS[r[1]] then return true end end
    local s = Cat.Source(item) or {}
    local text = table.concat({ how, s.place or "", s.where or "", s.label or "" }, " ")
    for _, name in ipairs(RAIDS) do if text:find(name, 1, true) then return true end end
end
local function Blocked(item)
    local how = Cat.Acquisition(item, FACTION) or ""
    if (item.req or 0) > LEVEL or (CLIENT == "classic" and (item.ilvl or 0) > 92) then return "too high" end
    -- a quest reward with no level of its own (Deathmist Wraps): not when its quest is far above the level
    if (item.req or 0) == 0 and how:find("^Complete") and (QuestLevel(item.id) or 0) > LEVEL + 8 then return "too high" end
    if item.name:find("^QA") or item.name:find("Test") then return "test item" end
    if how:find("not revealed", 1, true) or how:find("Source unknown", 1, true) then return "no source" end
    if how:find((FACTION == "Horde" and "Alliance" or "Horde") .. " only", 1, true) then return "other faction" end
    -- a quest reward whose quests are all the other faction's: no quest step for this one
    local any = Cat.Acquisition(item, nil) or ""
    if any:find("^Complete {quest") and not how:find("^Complete {quest") then return "other faction" end
    if not PROF and Cat.Needs(item) then return "profession" end
    if FARM and (item.q or 0) >= 4 and how:find("world drop", 1, true) then return "rare drop" end
    if PRERAID and Raid(item, how) then return "raid" end
end
local SLOTS = { { 1, "HeadSlot" }, { 2, "NeckSlot" }, { 3, "ShoulderSlot" }, { 15, "BackSlot" }, { 5, "ChestSlot" },
    { 9, "WristSlot" }, { 10, "HandsSlot" }, { 6, "WaistSlot" }, { 7, "LegsSlot" }, { 8, "FeetSlot" },
    { 11, "Finger0Slot" }, { 13, "Trinket0Slot" }, { 16, "MainHandSlot" }, { 17, "SecondaryHandSlot" }, { 18, "RangedSlot" } }
local best, lists = {}, {}
local function Name(e) return e.item.name .. (e.bonus and (" " .. e.bonus.name) or "") end
for _, s in ipairs(SLOTS) do
    local slot, list = s[1], {}
    for _, item in ipairs(Cat.Search(s[2], { class = CLASS, faction = FACTION, level = LEVEL, usable = true,
        revealedOnly = CLIENT == "forever" or nil })) do
        local why = Blocked(item)
        local mainOk = slot ~= 16 or ((not spec.dagger or item.sub == 215) and not (spec.noDagger and item.sub == 215))
        if slot == 18 and spec.ranged and item.sub == 216 then mainOk = false end -- a thrown weapon can't fire a Hunter's shots
        if not why and mainOk then
            local rolls = Cat.Bonuses(item)
            if rolls and ROLLS then
                local top
                for _, r in ipairs(rolls) do
                    local v = Score(item, slot, r.bonus)
                    if not top or v > top.score then top = { item = item, bonus = r.bonus, score = v } end
                end
                list[#list + 1] = top
            elseif not rolls then
                list[#list + 1] = { item = item, score = Score(item, slot) }
            end
        end
    end
    table.sort(list, function(x, y) if x.score ~= y.score then return x.score > y.score end return x.item.id < y.item.id end)
    lists[slot] = list
end
-- weapons: a two-hander alone, or a one-hander and the off hand, as the spec holds them
local function OffOk(e)
    if e.item.twoHand then return false end
    if spec.hands == "shield" then return e.item.sub == 406 end
    if spec.hands == "single" then return e.item.sub == 406 or e.item.inv == 23 end
    if spec.hands == "dual" then return e.item.sub < 300 end
    return true
end
local two, one, off
for _, e in ipairs(lists[16]) do
    if e.item.twoHand then two = two or e elseif spec.hands ~= "two" then one = one or e end
end
for _, e in ipairs(lists[17]) do if OffOk(e) then off = off or e; break end end
local pairScore = (one and one.score or 0) + (off and off.score or 0)
if spec.hands == "two" or (two and two.score >= pairScore) then best[16], best[17] = two, nil
else best[16], best[17] = one, off end
for _, s in ipairs(SLOTS) do
    local slot = s[1]
    if slot ~= 16 and slot ~= 17 then best[slot] = lists[slot][1] end
end
-- two rings and two trinkets, not the same one twice
for _, pair in ipairs({ { 11, 12 }, { 13, 14 } }) do
    for _, e in ipairs(lists[pair[1]]) do
        if e ~= best[pair[1]] and e.item.id ~= (best[pair[1]] and best[pair[1]].item.id) then best[pair[2]] = e; break end
    end
end
local function Short(w)
    local out = {}
    for _, c in ipairs({ "W", "w", "R", "A", "S", "H", "L", "F", "N", "O", "D", "M", "a", "s", "i", "p", "t", "c", "h", "d", "m", "X" }) do
        if (w[c] or 0) ~= 0 then out[#out + 1] = c .. "=" .. string.format("%.2f", w[c]):gsub("%.?0+$", "") end
    end
    return table.concat(out, " ")
end
io.write(("%s %s, level %d, %s, %s%s%s\n"):format(CLASS, SPEC, LEVEL, CLIENT, FACTION, ROLLS and ", random bonuses" or "", PROF and ", professions" or ""))
io.write("weights: " .. Short(W) .. "\n")
for _, s in ipairs(SLOTS) do
    local list = lists[s[1]]
    io.write("\n" .. s[2] .. "\n")
    local top = list[1] and list[1].score or 1
    for i = 1, math.min(TOP, #list) do
        local e = list[i]
        local x = EXTRA[e.item.id]
        io.write(("  %5.1f %3d%%  %s  [%s%s%s]  %s  #%d q%d%s\n"):format(e.score, top > 0 and math.floor(e.score / top * 100 + 0.5) or 0, Name(e),
            e.item.stats or "", e.bonus and (" +" .. e.bonus.text) or "", x and x[1] > 0 and (" dps " .. x[1]) or "",
            ((Cat.Acquisition(e.item, FACTION) or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):sub(1, 90)), e.item.id, e.item.q or 0,
            e.bonus and (" b" .. e.bonus.id) or ""))
    end
end
local function Total(set)
    local t = 0
    for slot, e in pairs(set) do t = t + e.score end
    return t
end
io.write(("\nBest set: %.1f\n"):format(Total(best)))
for slot = 1, 18 do if best[slot] then io.write(("  [%d] = %d, -- %s %.1f%s\n"):format(slot, best[slot].item.id, Name(best[slot]),
    best[slot].score, best[slot].bonus and ("  bonus " .. best[slot].bonus.id) or "")) end end
if COMPARE then
    local preset = Cat.PRESETS[COMPARE]
    assert(preset, "no preset " .. COMPARE)
    local t, out = 0, {}
    for slot, id in pairs(preset.slots) do
        local item = Cat.Get(id)
        local bonus = preset.bonuses and preset.bonuses[slot] and Cat.ItemBonus(item, preset.bonuses[slot])
        local v = Score(item, slot, bonus); t = t + v
        out[#out + 1] = ("  [%d] %s %.1f"):format(slot, item.name, v)
    end
    table.sort(out)
    io.write(("\n%s: %.1f (%.0f%% of the best set)\n%s\n"):format(COMPARE, t, t / Total(best) * 100, table.concat(out, "\n")))
end
'''


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("cls"); ap.add_argument("spec"); ap.add_argument("level", type=int)
    ap.add_argument("--client", default="forever", choices=("forever", "classic"))
    ap.add_argument("--faction", default="Horde", choices=("Horde", "Alliance"))
    ap.add_argument("--rolls", action="store_true"); ap.add_argument("--prof", action="store_true")
    ap.add_argument("--top", type=int, default=6); ap.add_argument("--compare")
    ap.add_argument("--farm", action="store_true", help="leave out epic world drops (for a set's rare swaps)")
    ap.add_argument("--preraid", action="store_true", help="leave out raids, world bosses, PvP ranks and item level 67 up")
    a = ap.parse_args()
    if a.compare:
        a.prof = True  # the ready-made sets use profession items, so the best set must be able to as well
    extra = weapon_and_armor(a.client)
    lua_extra = "EXTRA = {" + ",".join("[%s]={%s,%s}" % (i, d, x) for i, (d, x) in extra.items() if d or x) + "}\n"
    with open(os.path.join(HERE, "spec-profiles.lua"), encoding="utf-8") as f:
        profiles = f.read()
    def q(s):
        return '"%s"' % s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    setup = ("CLASS, SPEC, LEVEL, CLIENT, FACTION = %s, %s, %d, %s, %s\nROLLS, PROF, TOP, COMPARE, FARM, PRERAID = %s, %s, %d, %s, %s, %s\nPROFILES = %s\n"
             % (q(a.cls.upper()), q(a.spec), a.level, q(a.client), q(a.faction), str(a.rolls).lower(), str(a.prof).lower(),
                a.top, q(a.compare) if a.compare else "false", str(a.farm).lower(), str(a.preraid).lower(), q(profiles)))
    os.chdir(os.path.join(HERE, ".."))
    src = open("tools/check.py", encoding="utf-8").read()
    src = src[:src.index("ok_all = True")]
    env = {"__name__": "rank_gear"}
    exec(compile(src.replace("__file__", "'tools/check.py'"), "tools/check.py", "exec"), env)
    env["session"](None, after_login=lua_extra + setup + LUA, forever=a.client == "forever")


if __name__ == "__main__":
    main()
