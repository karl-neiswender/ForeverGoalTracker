-- Gear a character wears counts on their planned sets right away, and logging out keeps what was saved.
local F, D = STUB_NS, ForeverGoalTrackerDB
local T, Cat = F.GearPlannerTest, F.GearCatalog
local ITEM = F.isForever and 253949 or 12640 -- Pristine Circlet (Karl's Priest, 2026-12-21); Lionheart Helm on Era
local item = assert(Cat.Get(ITEM), "the helm is in this client's data")
local me
for key, c in pairs(D.characters) do if c.name == UnitName("player") then me = key end end
assert(me, "the logged-in character is on the roster")
local worn = true
local oldId, oldLink, oldCount, oldC, oldMoney = GetInventoryItemID, GetInventoryItemLink, GetItemCount, C_Item, GetMoney
GetInventoryItemID = function(_, slot) if slot == 1 and worn then return ITEM end end
GetInventoryItemLink = function(_, slot)
    if slot == 1 and worn then return "|cffffffff|Hitem:" .. ITEM .. "::::|h[" .. item.name .. "]|h|r" end
end
GetItemCount = function(id) return id == ITEM and worn and 1 or 0 end
C_Item = setmetatable({ GetItemCount = GetItemCount }, { __index = oldC })
GetMoney = function() return worn and 12345 or 0 end

local function Track(frame)
    local shown = false
    frame.IsShown = function() return shown end
    frame.Show = function(self)
        if not shown then shown = true; local fn = self:GetScript("OnShow"); if fn then fn(self) end end
    end
    frame.Hide = function(self)
        if shown then shown = false; local fn = self:GetScript("OnHide"); if fn then fn(self) end end
    end
    frame.SetShown = function(self, on) if on then self:Show() else self:Hide() end end
end
Track(F.GearPlanner); Track(F.libraryPanel)
for _, frame in ipairs(STUB_FRAMES) do
    if frame._stubName == "ForeverGoalTrackerFrame" then frame.IsShown = function() return true end end
end
local store = T.store()
local oldBuilds, oldSelected, oldNext = store.builds, store.selected, store.nextId
local build = { id = 950, name = "Worn helm", level = 60, slots = { [1] = ITEM } }
store.builds, store.selected, store.nextId = { build }, 950, 951
F.ShowTab("tracker"); F.ShowTab("gear")
T.add:GetScript("OnClick")(T.add)
assert(build.goalId and D.active[build.goalId], "the set is tracked")
assert(D.progress[build.goalId][1], "a piece already worn is checked off as soon as its set is added")

-- the planner, left open, follows what the character wears
local alpha
T.head.owned.SetAlpha = function(_, a) alpha = a end
worn = false; STUB_FIRE("PLAYER_EQUIPMENT_CHANGED")
assert(alpha == 0, "the open planner clears the check when the helm is gone")
worn = true; STUB_FIRE("PLAYER_EQUIPMENT_CHANGED")
assert(alpha == 1, "and shows it when it's worn again")

-- at logout the game answers every inventory question with nothing
local c = D.characters[me]
assert(c.worn[1] == ITEM and c.items[ITEM] == 1 and c.money == 12345, "the scan saved the helm")
worn = false; STUB_FIRE("PLAYER_LOGOUT")
c = D.characters[me]
assert(c.worn[1] == ITEM and c.items[ITEM] == 1 and c.money == 12345, "logging out keeps the saved gear and gold")
F.loggingOut = nil

GetInventoryItemID, GetInventoryItemLink, GetItemCount, C_Item, GetMoney = oldId, oldLink, oldCount, oldC, oldMoney
D.active[build.goalId] = nil
store.builds, store.selected, store.nextId = oldBuilds, oldSelected, oldNext
F.ShowTab("tracker")

-- a Protection Warrior never plans a dagger: a slower weapon hits harder per swing (Karl, 2026-12-21)
for id, preset in pairs(Cat.PRESETS) do
    local main = preset.forever and preset.class == "WARRIOR" and preset.specId == "protection" and Cat.Get(preset.slots[16])
    assert(not main or main.sub ~= 215, id .. " plans a dagger")
end
print("  worn gear checks off when its set is added, the open planner follows, logout keeps the saved gear")
