-- Eluvi'tor the Dawn Waker (Karl, 2026-12-10): a Forever-only secret sword chase. Its steps link the quests
-- and people of the guide, hidden quest 98642 (the tome given to Mordent) ticks the steps before it, and
-- owning Eluvi'tor completes the goal.
local F, D = STUB_NS, ForeverGoalTrackerDB
local g = assert(F.GoalById("eluvitor"))
assert(g.category == "Epic Weapon" and g.forever == "new" and g.needs == "forever")
assert(F.LibraryVisible(g) == F.isForever, "Eluvi'tor is only visible in Forever")
assert(g.completeWith.item == 284042)
assert(#g.steps == 26, "26 steps: steps are saved by position")

if F.isForever then
    local function links(i) return F.LinkText(g.steps[i].text) end
    assert(links(1):find("fgtquest:", 1, true) and links(1):find("fgtnpc:251362", 1, true), "Coming of Age and Ailee Farheart are linked")
    assert(links(3):find("fgtnpc:259012", 1, true), "Ealaane Nimbuswalker is linked")
    assert(links(12):find("fgtnpc:253471", 1, true), "Mordent Evenshade is linked")
    assert(links(26):find("fgtnpc:251461", 1, true) and links(26):find("item:284042", 1, true), "the ritual links Altairus and the sword")
    for _, id in ipairs({ 251362, 259012, 251461, 273642, 253471, 270294 }) do
        local n = F.NpcById(id)
        assert(n and n.map and n.x and n.y, "NPC " .. id .. " has a map spot")
    end

    local active, chars, progress = D.active, D.characters, D.progress
    D.active, D.characters, D.progress = { eluvitor = true }, {}, { eluvitor = {} }
    local c = { name = "Seeker", class = "ROGUE", faction = "Alliance", level = 60, items = {}, quests = {}, questsTaken = {} }
    D.characters["Seeker-Other"] = c
    c.quests[98642] = true
    STUB_FIRE("BAG_UPDATE_DELAYED")
    for i = 8, 12 do assert(D.progress.eluvitor[i], "giving Mordent the tome ticks step " .. i) end
    assert(not D.progress.eluvitor[13], "the tome does not tick the Star of Elune")
    c.items[284042] = 1
    STUB_FIRE("BAG_UPDATE_DELAYED")
    for i = 1, #g.steps do assert(D.progress.eluvitor[i], "owning Eluvi'tor completes step " .. i) end
    D.active, D.characters, D.progress = active, chars, progress
end
