-- Winterspring Frostsaber (Alliance) and Venomhide Ravasaur (Horde, Forever only).
local F, D = STUB_NS, ForeverGoalTrackerDB
local saber, raptor = assert(F.GoalById("frostsaber")), assert(F.GoalById("mount_venomhide"))
local horde, ally = { faction = "Horde", race = "Orc" }, { faction = "Alliance", race = "Human" }
assert(not F.GoalFits(saber, horde) and F.GoalFits(saber, ally), "Frostsaber is Alliance only")
assert(F.GoalFits(raptor, horde) and not F.GoalFits(raptor, ally), "Venomhide is Horde only")
assert(F.LibraryVisible(raptor) == F.isForever, "Venomhide is only visible in Forever")
local active, chars, progress = D.active, D.characters, D.progress
D.active, D.characters, D.progress = { mount_venomhide = true }, {}, { mount_venomhide = {} }
local orc = { name = "Orc", race = "Orc", class = "WARRIOR", faction = "Horde", items = {}, quests = {}, questsTaken = {} }
D.characters["Orc-Other"] = orc
orc.items[46102] = 1
STUB_FIRE("BAG_UPDATE_DELAYED")
for i = 1, #raptor.steps do
    assert(D.progress.mount_venomhide[i], "owning the whistle completes the goal, step " .. i)
end
D.active, D.characters, D.progress = active, chars, progress
print("  Faction mounts: Frostsaber and Venomhide eligibility, visibility and completion ok")
