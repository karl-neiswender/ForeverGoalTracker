-- One record per character (Karl, 2026-11-29): Forever's realm call came back empty from about
-- 2026-11-20, so every character got a second "Name-" record and "Done on" named Gordon twice.
local F, D = STUB_NS, ForeverGoalTrackerDB
local savedChars, savedPlanner, savedRealm = D.characters, D.gearPlanner, D.realm
local realmFn, nameFn = GetRealmName, UnitName
local function hex(key) return (key:gsub(".", function(c) return string.format("%02x", string.byte(c)) end)) end
local R = "Big Realm 1"

D.realm = nil
D.characters = {
    ["Gordon-" .. R] = { name = "Gordon", surname = "Ramsly", class = "ROGUE", race = "Dwarf", level = 21, lastSeen = 100,
        quests = { [10] = true }, questsTaken = { [11] = true }, bosses = { Hogger = true }, owned = { ["Old Ring"] = true },
        counts = { dungeons = 3 }, stats = { [7] = 5 }, hk = 9, items = { [1] = 1 }, reps = { [72] = { standing = 5, value = 1 } } },
    ["Gordon-"] = { name = "Gordon", surname = "Ramsly", class = "ROGUE", race = "Dwarf", level = 25, lastSeen = 200,
        quests = { [20] = true }, bosses = {}, owned = {}, counts = { dungeons = 2 }, stats = { [7] = 4 }, hk = 4,
        items = { [2] = 1 }, reps = { [72] = { standing = 6, value = 2 } } },
    ["Grimothy-"] = { name = "Grimothy", class = "MAGE", level = 12, lastSeen = 150, quests = { [10] = true } },
    ["Twin-"] = { name = "Twin", class = "PRIEST", level = 5, lastSeen = 300 },
    ["Twin-" .. R] = { name = "Twin", class = "HUNTER", level = 40, lastSeen = 50 },
}
local oldGoal = "planner_" .. hex("Gordon-") .. "_1"
D.gearPlanner = { version = 2, prefs = D.gearPlanner and D.gearPlanner.prefs or { quality = 0, kinds = {} }, characters = {
    ["Gordon-" .. R] = { nextId = 2, selected = 1, builds = { { id = 1, name = "Old set", slots = {}, level = 21 } } },
    ["Gordon-"] = { nextId = 3, selected = 2, builds = {
        { id = 1, name = "Tracked", slots = {}, level = 25, tracked = true, goalId = oldGoal },
        { id = 2, name = "Starred", slots = {}, level = 25 } } },
    ["Grimothy-"] = { nextId = 2, selected = 1, builds = { { id = 1, name = "Mage set", slots = {}, level = 12 } } },
} }
D.progress[oldGoal] = { [1] = true }
D.favorites = D.favorites or {}
local starred = "planner_" .. hex("Gordon-") .. "_2"
D.favorites[starred] = true

assert(F.SavedRealm("Gordon") == R and F.SavedRealm("Grimothy") == R, "the only realm the records name")
assert(F.MergeBlankRealms() == 2, "Gordon and Grimothy join; Twin's namesake is another class")
local g = D.characters["Gordon-" .. R]
assert(not D.characters["Gordon-"] and not D.characters["Grimothy-"] and D.characters["Grimothy-" .. R], "one record each")
assert(D.characters["Twin-"] and D.characters["Twin-" .. R].class == "HUNTER", "a different character is left alone")
assert(g.level == 25 and g.items[2] and not g.items[1] and g.reps[72].standing == 6, "the newer snapshot wins")
assert(g.quests[10] and g.quests[20] and g.questsTaken[11] and g.bosses.Hogger and g.owned["Old Ring"], "earned progress stays")
assert(g.counts.dungeons == 5 and g.stats[7] == 5 and g.hk == 9 and g.realm == R, "counters add up, high-water marks kept")
assert(F.MergeBlankRealms() == 0, "nothing left the second time")

-- Gear Planner sets move along and keep their goal IDs (progress and stars stay)
local store = D.gearPlanner.characters["Gordon-" .. R]
assert(not D.gearPlanner.characters["Gordon-"] and #store.builds == 3 and store.selected == 1, "sets join, own selection kept")
assert(store.builds[2].id == 2 and store.builds[3].id == 3 and store.nextId == 4, "moved sets get fresh numbers")
assert(store.builds[2].goalId == oldGoal and store.builds[3].goalId == starred, "each keeps its goal ID")
assert(D.gearPlanner.characters["Grimothy-" .. R].builds[1].name == "Mage set", "a lone record's sets just move")
F.LoadPlannerGoals()
local goal = F.GoalById(oldGoal)
assert(goal and goal.plannerOwner == "Gordon-" .. R and D.progress[oldGoal], "the tracked set's goal names the joined record")
for _, step in ipairs(goal.steps) do
    assert(not (step.auto and step.auto.forCharacter) or step.auto.forCharacter == "Gordon-" .. R, "steps count the joined record")
end

-- the tooltip names Gordon once
local who = F.StepWho({ quest = 10 })
assert(table.concat(who, ",") == "Gordon Ramsly,Grimothy", "Done on: one line per character")

-- an empty realm from the game uses the saved one, so no new "Name-" record appears
GetRealmName = function() return "" end
UnitName = function() return "Gordon" end
F.savedRealm = nil
assert(F.MaterialsUI.charKey() == "Gordon-" .. R, "empty realm: the realm Gordon was saved under")
UnitName = function() return "Newbie" end
assert(F.MaterialsUI.charKey() == "Newbie-" .. R, "a new character: the account's only realm")

GetRealmName, UnitName, F.savedRealm = realmFn, nameFn, nil
D.characters, D.gearPlanner, D.realm = savedChars, savedPlanner, savedRealm
D.progress[oldGoal], D.favorites[starred] = nil, nil
F.LoadPlannerGoals()
print("  blank-realm records join their character: progress, counters and Gear Planner sets kept")
