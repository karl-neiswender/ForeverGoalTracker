-- Linken's Sword of Mastery (Karl, 2026-12-29): a quest chain on both clients, rare on Forever and uncommon on
-- Era. Each quest ticks its own step, the trinket choice leaves the goal open, and owning the sword completes it.
local F, D = STUB_NS, ForeverGoalTrackerDB
local g = assert(F.GoalById("linkens_sword"))
assert(F.LibraryVisible(g), "visible on both clients")
assert(g.category == (F.isForever and "Rare Weapon" or "Uncommon Weapon") and F.categoryColors[g.category], "quality follows the client")
assert(F.ForeverWord(g) == (F.isForever and "UPDATED" or nil), "marked UPDATED on Forever only")
assert(#g.steps == 17, "17 steps: steps are saved by position")
local function links(i) return F.LinkText(g.steps[i].text) end
for i, id in pairs({ [2] = 161505, [3] = 8737, [4] = 9298, [5] = 7775, [7] = 9299, [8] = 148504, [10] = 9117, [11] = 9116, [16] = 9376 }) do
    assert(links(i):find("fgtnpc:" .. id .. "|h", 1, true), "step " .. i .. " links its person or object")
    local n = F.NpcById(id)
    assert(n and n.map and n.x and n.y, "map spot for " .. id)
end
for _, i in ipairs({ 2, 6, 7, 8, 9, 10, 11, 12, 14, 15, 17 }) do
    assert(links(i):find("fgtquest:", 1, true), "step " .. i .. " links its quest")
end
assert(F.GearCatalog.GoalFor(11902, "Alliance") == g and F.GearCatalog.GoalFor(11902, "Horde") == g, "the Gear Planner links the goal")

local active, chars, progress = D.active, D.characters, D.progress
D.active, D.characters, D.progress = { linkens_sword = true }, {}, { linkens_sword = {} }
local c = { name = "Hero", class = "ROGUE", faction = "Alliance", level = 60, items = {}, quests = {}, questsTaken = {} }
D.characters["Hero-Other"] = c
local ticks = D.progress.linkens_sword
c.quests[3844], c.quests[3845] = true, true
STUB_FIRE("BAG_UPDATE_DELAYED")
assert(ticks[2] and ticks[3] and not ticks[4], "the three same-named quests tick their own steps")
for _, id in ipairs({ 3908, 3909, 3912, 3913, 3914, 3941, 3942, 4084, 4005, 3961, 3962 }) do c.quests[id] = true end
STUB_FIRE("BAG_UPDATE_DELAYED")
for i = 2, 16 do assert(ticks[i], "the finished chain ticks step " .. i) end
assert(not ticks[17], "finishing the chain without the sword leaves the goal open")
c.items[11902] = 1
STUB_FIRE("BAG_UPDATE_DELAYED")
for i = 1, #g.steps do assert(ticks[i], "owning the sword completes step " .. i) end
D.active, D.characters, D.progress = active, chars, progress
print("  Linken's Sword: links, map spots, per-quest steps and completion ok")
