local ADDON, FGT = ...

-- ============================================================
-- Palette (flat, modern, dark)
-- ============================================================
-- Charcoal + gold, in the style of talentsforever.com:
--   bg #121212, panel #1e1e1e, panel2 #262626, line #3a3a3a,
--   ink #e8e8e8, ink2 #bdbdbd, muted #8a8a8a,
--   gold #ffd100, gold2 #c89b1a, title gold #ffd75e, green #4fbf3a
-- Palette lives in one table (keeps the file under Lua's 200-local limit).
local C = {}
C.BG          = { 0.071, 0.071, 0.071, 0.98 }
C.PANEL       = { 0.035, 0.034, 0.032, 1 } -- matches the panel gradient mid-low
C.PANEL2      = { 0.149, 0.149, 0.149, 1 }
C.BORDER      = { 0.227, 0.227, 0.227, 1 }
C.ACCENT      = { 1.00, 0.82, 0.00 }      -- gold
C.GOLD2       = { 0.784, 0.608, 0.102 }   -- deep gold
C.TITLE       = { 1.00, 0.843, 0.369 }    -- heading gold
C.TEXT        = { 0.91, 0.91, 0.91 }
C.INK2        = { 0.741, 0.741, 0.741 }
C.SUBTEXT     = { 0.541, 0.541, 0.541 }
C.SELECTED_EYEBROW = { 0.88, 0.78, 0.53 } -- soft gold on selected cards
C.DONE        = { 0.31, 0.75, 0.23 }
C.ROW         = { 0.165, 0.165, 0.165, 1 } -- #2a2a2a
C.ROW_LINE    = { 0.20, 0.20, 0.20, 1 }    -- #333
C.ROW_HOVER   = { 0.243, 0.243, 0.243, 1 } -- #3e3e3e
C.ROW_SEL     = { 0.29, 0.259, 0.161, 1 }  -- #4a4229
C.BTN         = { 0.227, 0.227, 0.227, 1 } -- #3a3a3a
C.BTN_HOVER   = { 0.29, 0.29, 0.29, 1 }    -- #4a4a4a
C.BOX_RING    = { 0.42, 0.42, 0.42, 1 }    -- #6b6b6b
C.BOX_DONE_BG = { 0.18, 0.165, 0.12, 1 }   -- #2e2a1f
-- WoW Forever blues, for Forever-only goals and the "not confirmed yet" notice.
C.FOREVER      = { 0.251, 0.549, 1.00 }   -- #408cff, text and edges
C.FOREVER_MID  = { 0.000, 0.298, 0.749 }  -- #004cbf
C.FOREVER_DEEP = { 0.090, 0.357, 0.549 }  -- #175b8c
C.FOREVER_LIGHT = { 0.61, 0.79, 1.00 }    -- #9ccaff, NEW labels (reads on blue tiles)
C.FACTION_INSET = { 0.07, 0.07, 0.07 }
C.FACTION_SHADE = { 0, 0, 0 }
C.FACTION_EDGE = { 0.55, 0.55, 0.55 }

local FONT = "Fonts\\FRIZQT__.TTF"

local SOLID = "Interface\\Buttons\\WHITE8x8"
local BACKDROP_SOLID = { bgFile = SOLID }
local BACKDROP_LINED = { bgFile = SOLID, edgeFile = SOLID, edgeSize = 1 }

-- Which client is this? Era/Anniversary reports 11xxx; the Warcraft
-- Forever beta runs on the modern engine and reports 16xxx. The same
-- files load in both (the .toc lists both interface numbers); this
-- flag only changes labels. Progress is saved separately per client
-- because each install folder keeps its own SavedVariables.
local CLIENT_INTERFACE = select(4, GetBuildInfo()) or 0
FGT.isForever = CLIENT_INTERFACE >= 16000
FGT.clientLabel = FGT.isForever and "FOREVER" or "CLASSIC"
FGT.NAME = "Forever Goal Tracker"
local TAG = "|cffffd75eForever Goal Tracker:|r " -- prefix for chat messages

-- Karl's UI icons (Media/icons, 64px): "<name>" painted gold, or
-- "<name>-white" in grey for icons tinted in code (SetVertexColor).
-- The glyph fills the square (3px padding), unlike Blizzard's check
-- texture, so sizes are smaller than the textures they replaced.
function FGT.Icon(name) return "Interface\\AddOns\\" .. ADDON .. "\\Media\\icons\\" .. name end

-- GetItemInfo moved to C_Item.GetItemInfo on the modern engine Forever runs
-- on (the old global is gone there: 2.7 work crashed on it); Classic Era
-- has the global. Same returns either way; nil when unavailable.
function FGT.ItemInfo(id)
    local f = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if f then return f(id) end
end

-- math.atan2 has been dropped from some newer clients' Lua environment
-- (only math.atan with one argument remains guaranteed). Use the real
-- one when it exists, otherwise compute the same thing by hand.
local Atan2 = math.atan2 or function(y, x)
    if x > 0 then
        return math.atan(y / x)
    elseif x < 0 and y >= 0 then
        return math.atan(y / x) + math.pi
    elseif x < 0 and y < 0 then
        return math.atan(y / x) - math.pi
    elseif x == 0 and y > 0 then
        return math.pi / 2
    elseif x == 0 and y < 0 then
        return -math.pi / 2
    else
        return 0
    end
end

local LIST_WIDTH   = 216
local FRAME_WIDTH  = 1240 -- initial placeholder; FGT.DefaultSize uses the screen
local FRAME_HEIGHT = 750
local MIN_FRAME_WIDTH  = 520
local MIN_FRAME_HEIGHT = 360

-- Measure in the same coordinate space as the frame's UIParent anchor.
-- GetScreenWidth/Height can differ from UIParent under the client's UI scale.
function FGT.ScreenSize()
    local w = UIParent and UIParent:GetWidth()
    local h = UIParent and UIParent:GetHeight()
    return (w and w > 0) and w or GetScreenWidth(),
        (h and h > 0) and h or GetScreenHeight()
end

-- The default is 70% of the screen. Each dimension can resize to
-- 75–110% of that baseline. Keep the readable floor where it fits,
-- and let screen fit win on exceptionally small screens/high scales.
function FGT.WindowSizeBounds()
    local s = FGT.windowScale or 1
    local screenW, screenH = FGT.ScreenSize()
    screenW, screenH = screenW / s, screenH / s
    local availableW = math.max(1, math.floor(screenW - 60))
    local availableH = math.max(1, math.floor(screenH - 60))
    local defaultW = math.min(availableW, math.max(MIN_FRAME_WIDTH, math.floor(screenW * 0.70)))
    local defaultH = math.min(availableH, math.max(MIN_FRAME_HEIGHT, math.floor(screenH * 0.70)))
    local minW = math.min(defaultW, math.max(MIN_FRAME_WIDTH, math.ceil(defaultW * 0.75)))
    local minH = math.min(defaultH, math.max(MIN_FRAME_HEIGHT, math.ceil(defaultH * 0.75)))
    local maxW = math.min(availableW, math.floor(defaultW * 1.10))
    local maxH = math.min(availableH, math.floor(defaultH * 1.10))
    return minW, minH, maxW, maxH, defaultW, defaultH
end

-- Single source of truth for "is this size safe to use" - applied both
-- when a saved size is loaded AND when a new size is saved, so a bad
-- value can never get written back out even if something upstream
-- (a client resize-bounds quirk, a stale SavedVariables entry) hands
-- us one.
local function ClampFrameSize(w, h)
    local minW, minH, maxW, maxH, defaultW, defaultH = FGT.WindowSizeBounds()
    local cw = math.max(minW, math.min(maxW, w or defaultW))
    local ch = math.max(minH, math.min(maxH, h or defaultH))
    return cw, ch
end

-- Start each play session at roughly 70% of the screen in both dimensions.
function FGT.DefaultSize()
    local _, _, _, _, w, h = FGT.WindowSizeBounds()
    return w, h
end

-- ============================================================
-- Saved variables
-- ============================================================
-- Which goals are on your tracker. The original goals (Data.lua) start
-- active; Library goals start inactive until you add them.
-- Group goals (classes, professions, mount races, Tier 3 sets) are
-- added part by part. A part is a step index, or a section index for
-- goals built from sections.
function FGT.GroupParts(goal)
    local parts = {}
    if goal.sections then
        for si, section in ipairs(goal.sections) do
            -- Forever-only parts (the Skyborne mount) don't exist on Classic Era.
            if section.forever ~= "new" or FGT.isForever then
                table.insert(parts, { key = si, label = section.name, icon = section.icon, forever = section.forever })
            end
        end
    else
        for i, entry in ipairs(goal.steps) do
            local label = type(entry) == "table" and entry.text or entry
            label = label:gsub("%.$", "")
            table.insert(parts, { key = i, label = label, icon = type(entry) == "table" and entry.icon or nil })
        end
    end
    return parts
end

local function PartSelected(goal, key)
    if goal.armorChildren then
        local child = goal.armorChildren[key]
        return child and ForeverGoalTrackerDB and ForeverGoalTrackerDB.active
            and ForeverGoalTrackerDB.active[child.id] and true or false
    end
    if not goal.group then return true end
    local sel = ForeverGoalTrackerDB and ForeverGoalTrackerDB.activeParts
        and ForeverGoalTrackerDB.activeParts[goal.id]
    return sel and sel[key] and true or false
end
FGT.PartSelected = PartSelected

function FGT.SelectedPartCount(goal)
    local n = 0
    for _, part in ipairs(FGT.GroupParts(goal)) do
        if PartSelected(goal, part.key) then n = n + 1 end
    end
    return n
end

local function IsActive(goal)
    if not ForeverGoalTrackerDB then return false end
    if goal.group then return FGT.SelectedPartCount(goal) > 0 end
    return ForeverGoalTrackerDB.active and ForeverGoalTrackerDB.active[goal.id] and true or false
end

local function ActiveGoals()
    local out = {}
    for _, g in ipairs(FGT.goals) do
        if not g.libraryOnly and IsActive(g) then table.insert(out, g) end
    end
    return out
end
FGT.ActiveGoals = ActiveGoals

local function EnsureDB()
    if type(ForeverGoalTrackerDB) ~= "table" then
        ForeverGoalTrackerDB = {}
    end
    if type(ForeverGoalTrackerDB.progress) ~= "table" then
        ForeverGoalTrackerDB.progress = {}
    end
    -- First install: start with an empty tracker, whose empty state
    -- points people to the Library. Existing saves keep what they have.
    if type(ForeverGoalTrackerDB.active) ~= "table" then
        ForeverGoalTrackerDB.active = {}
        ForeverGoalTrackerDB.tab = "tracker"
        FGT.firstRun = true
    end
    if ForeverGoalTrackerDB.tab == nil then
        ForeverGoalTrackerDB.tab = "tracker"
    end
    -- Group goals that were on (or default to) the tracker before parts
    -- existed start with every part selected.
    if type(ForeverGoalTrackerDB.activeParts) ~= "table" then
        ForeverGoalTrackerDB.activeParts = {}
    end
    -- favorited goals sit in their own section at the top of My Goals
    if type(ForeverGoalTrackerDB.favorites) ~= "table" then
        ForeverGoalTrackerDB.favorites = {}
    end
    for _, g in ipairs(FGT.goals) do
        if g.group and ForeverGoalTrackerDB.activeParts[g.id] == nil then
            local sel = {}
            if ForeverGoalTrackerDB.active[g.id] then
                for _, part in ipairs(FGT.GroupParts(g)) do sel[part.key] = true end
            end
            ForeverGoalTrackerDB.activeParts[g.id] = sel
        end
    end
    if ForeverGoalTrackerDB.selected == nil then
        ForeverGoalTrackerDB.selected = FGT.goals[1] and FGT.goals[1].id or nil
    end
    if ForeverGoalTrackerDB.minimapPos == nil then
        ForeverGoalTrackerDB.minimapPos = 200
    end
    if ForeverGoalTrackerDB.sortMode == nil then
        ForeverGoalTrackerDB.sortMode = "alpha"
    end
    -- Dimensions belong to this Lua session; old saved sizes are discarded.
    ForeverGoalTrackerDB.frameWidth, ForeverGoalTrackerDB.frameHeight = nil, nil

end

-- ============================================================
-- Settings (DB.settings). Defaults are how the addon behaved before
-- settings existed, so every option only turns something off or
-- adjusts it. The settings page itself is built further down.
-- ============================================================
FGT.SETTING_DEFAULTS = {
    greeting = true,         -- login check-in in chat
    versionReminder = true,  -- share the version with your guild and group, and say once when a newer one is out
    completeChat = true,     -- "You just completed ..." chat line
    completeBanner = true,   -- goal-complete banner
    screenshot = false,      -- game screenshot when a goal finishes (Karl: off by default)
    stepChat = true,         -- "3 steps checked off", boss kills, level 60
    lootChat = false,        -- "Looted Arcanite Bar, 7 to go" for items a tracked goal needs
    libraryChat = true,      -- a goal you aren't tracking finished, or an item you hold counts toward one
    celebrations = "full",   -- "full" / "subtle" / "off"
    sound = "off",           -- sound when a goal completes: a key of FGT.SOUNDS
    soundChannel = "SFX",    -- the game volume slider it follows: Master, SFX, Ambience, Music, Dialog
    minimap = true,          -- minimap button shown
    openOnLogin = false,     -- open the window after login
    scale = 1,               -- window scale
    alpha = 1,               -- window opacity
    tallGoalArt = true,      -- full-height goal artwork, cropped without stretching (no longer in Settings; tests flip it)
    imageEffects = "full",   -- "full": lights, embers, snow, bloom, dust and clouds on goal art; "subtle": the clouds only; "off": none
    mapPins = "auto",        -- NPC map pins: "auto" (TomTom if installed), "tomtom", "game"
    hideCompletedGoals = false, -- My Goals list filter; progress stays intact
    hideCompletedSteps = false, -- guide filter, controlled beside the steps heading
    itemNeeds = true,        -- tracked goals on native bag, loot and AH item tooltips
    barNumbers = "hover",    -- the main bar's numbers: "hover" (and briefly when progress moves) or "always"
    barTicks = true,         -- 25, 50 and 75 marks on the main bar and long goal bars
    cardDensity = "compact", -- My Goals cards: "compact" (slim rows; Karl, 2026-10-28) or "comfortable" (icon, label, name, bar)
}

---@overload fun(key: "scale"|"alpha"): number
---@overload fun(key: "minimap"): boolean
---@param key string
---@return any
function FGT.Setting(key)
    local s = ForeverGoalTrackerDB and ForeverGoalTrackerDB.settings
    local v = s and s[key]
    if v == nil then return FGT.SETTING_DEFAULTS[key] end
    return v
end

-- The level of image effects: "full", "subtle" or "off". (Older saves stored
-- true or false.)
function FGT.EffectsLevel()
    local v = FGT.Setting("imageEffects")
    if v == false or v == "off" then return "off" end
    if v == "subtle" then return "subtle" end
    return "full"
end

function FGT.SetSetting(key, value)
    if not ForeverGoalTrackerDB then return end
    ForeverGoalTrackerDB.settings = ForeverGoalTrackerDB.settings or {}
    -- store only what differs from the default, so future default
    -- changes still reach players who never touched the option
    if value == FGT.SETTING_DEFAULTS[key] then value = nil end
    ForeverGoalTrackerDB.settings[key] = value
end

local function IsStepDone(goalId, index)
    local g = ForeverGoalTrackerDB.progress[goalId]
    return g ~= nil and g[index] == true
end

local function SetStepDone(goalId, index, value)
    local g = ForeverGoalTrackerDB.progress[goalId]
    if not g then
        g = {}
        ForeverGoalTrackerDB.progress[goalId] = g
    end
    g[index] = value or nil
end

-- Composite progress key for one material line inside a Tier 3 piece.
local function MaterialKey(sectionIndex, pieceIndex, materialIndex)
    return sectionIndex .. "_" .. pieceIndex .. "_m" .. materialIndex
end

-- Composite progress key for a Tier 3 piece itself (the "I obtained this
-- piece" checkbox, separate from its materials checklist).
local function PieceKey(sectionIndex, pieceIndex)
    return sectionIndex .. "_" .. pieceIndex .. "_piece"
end

-- One piece's progress, the single rule every count uses. A piece with
-- materials (Tier 3) counts its materials only: it's done when they all
-- are, and owning it ticks them all. A piece without materials (a mount
-- task, a Tier 1/2 item) is a single checkbox.
function FGT.PieceProgress(goalId, si, pi, piece)
    local collection = FGT.armorCollections[goalId]
    if collection then goalId, si = collection.armorChildren[si].id, 1 end
    if FGT.PieceSkipped(piece) then return 0, 0 end -- not shown, not counted
    local n = #piece.materials
    if n == 0 then
        return IsStepDone(goalId, PieceKey(si, pi)) and 1 or 0, 1
    end
    local done = 0
    for mi = 1, n do
        if IsStepDone(goalId, MaterialKey(si, pi, mi)) then done = done + 1 end
    end
    return done, n
end

-- ============================================================
-- Character roster (account-wide)
-- ============================================================
-- An addon can only read the character that's logged in, so every
-- character records itself here on login, on every XP gain and on
-- level up. Goals that track levels read this table, so they know
-- about every character you've logged into at least once.
local MAX_LEVEL = 60

-- "Name-Realm". Since about 2026-11-20 Forever's realm call can return an empty name, which gave
-- every character a second "Name-" record (Karl, 2026-11-29: "Done on" listed Gordon twice). An
-- empty realm uses the one this character was saved under (FGT.SavedRealm), kept for the session.
local function CharKey()
    local name = UnitName("player") or "?"
    local realm = GetRealmName and GetRealmName() or "?"
    if realm == "" then
        local saved = FGT.savedRealm
        if not (saved and saved.name == name) then
            saved = { name = name, realm = FGT.SavedRealm(name) }
            if saved.realm then FGT.savedRealm = saved end
        end
        realm = saved.realm or ""
    end
    return name .. "-" .. realm
end

-- The realm a character was saved under, for when the game gives none: its own most recent record
-- with a realm, else the realm this account last saw, else the only realm any record names.
-- (Character names never hold a hyphen; realm names can.)
function FGT.SavedRealm(name)
    local DB = ForeverGoalTrackerDB
    local chars = type(DB) == "table" and DB.characters
    if type(chars) ~= "table" then return nil end
    local best, seen, only, many = nil, -1, nil, false
    for key, c in pairs(chars) do
        local who, realm
        if type(key) == "string" then who, realm = key:match("^([^-]+)%-(.+)$") end
        if realm then
            local when = type(c) == "table" and c.lastSeen or 0
            if who == name and when > seen then best, seen = realm, when end
            if only == nil then only = realm elseif only ~= realm then many = true end
        end
    end
    return best or (type(DB.realm) == "string" and DB.realm ~= "" and DB.realm) or (not many and only) or nil
end

-- Two records of one character, joined (FGT.MergeBlankRealms): the newer one's snapshot (level,
-- bags, gear, skills, reputations) wins; earned progress from both stays. Flags are joined,
-- counters added (each record counted its own days) and high-water marks kept.
function FGT.MergeCharacter(a, b)
    local new, old = a, b
    if (b.lastSeen or 0) > (a.lastSeen or 0) then new, old = b, a end
    for _, field in ipairs({ "quests", "questsTaken", "bosses", "owned" }) do
        if type(old[field]) == "table" then
            new[field] = type(new[field]) == "table" and new[field] or {}
            for k, v in pairs(old[field]) do
                if v and not new[field][k] then new[field][k] = v end
            end
        end
    end
    if type(old.counts) == "table" then
        new.counts = type(new.counts) == "table" and new.counts or {}
        for k, v in pairs(old.counts) do new.counts[k] = (new.counts[k] or 0) + (tonumber(v) or 0) end
    end
    if type(old.stats) == "table" then
        new.stats = type(new.stats) == "table" and new.stats or {}
        for k, v in pairs(old.stats) do new.stats[k] = math.max(new.stats[k] or 0, tonumber(v) or 0) end
    end
    for _, field in ipairs({ "hk", "pvpRank", "friends" }) do
        if old[field] then new[field] = math.max(new[field] or 0, old[field]) end
    end
    new.guilded = new.guilded or old.guilded
    new.surname = new.surname or old.surname
    new.sex = new.sex or old.sex
    return new
end

-- One record per character: each "Name-" record saved while the realm came back empty joins the
-- character's record with a realm (or takes that realm when it has none), and its Gear Planner
-- sets move with it. Runs at every load; once merged there is nothing left to do. A record whose
-- realm can't be told, or whose namesake is another class, is left alone. Returns how many joined.
function FGT.MergeBlankRealms()
    local DB = ForeverGoalTrackerDB
    local chars = type(DB) == "table" and DB.characters
    if type(chars) ~= "table" then return 0 end
    local blanks, merged = {}, 0
    for key, c in pairs(chars) do
        if type(key) == "string" and type(c) == "table" and key:match("^[^-]+%-$") then blanks[#blanks + 1] = key end
    end
    table.sort(blanks)
    for _, blank in ipairs(blanks) do
        local name = blank:sub(1, -2)
        local realm = FGT.SavedRealm(name)
        local target = realm and (name .. "-" .. realm)
        local a, b = chars[blank], target and chars[target]
        if target and not (type(b) == "table" and a.class and b.class and a.class ~= b.class) then
            local c = type(b) == "table" and FGT.MergeCharacter(a, b) or a
            c.realm = realm
            chars[target], chars[blank] = c, nil
            if FGT.MovePlannerSets then FGT.MovePlannerSets(blank, target) end
            merged = merged + 1
        end
    end
    return merged
end

-- ------------------------------------------------------------
-- What to watch: collected once from every rule in Data.lua, so the
-- scanner only stores what some goal actually cares about.
-- ------------------------------------------------------------
local WATCH = { items = {}, quests = {}, taken = {}, factions = {}, skills = {}, names = {}, patterns = {} }
-- The professions a character can learn as its own, saved at every login whether or not a goal needs one: the Gear
-- Planner's ready-made sets ask what each character can craft.
FGT.OWN_PROFESSIONS = { "Alchemy", "Blacksmithing", "Enchanting", "Engineering", "Herbalism", "Leatherworking", "Mining",
    "Skinning", "Tailoring" }
for _, name in ipairs(FGT.OWN_PROFESSIONS) do WATCH.skills[name] = true end
FGT.EMPTY = {}

local function AsList(v)
    if v == nil then return FGT.EMPTY end -- shared and read-only, no new table per call
    return type(v) == "table" and v or { v }
end

local function CollectRule(rule)
    if not rule then return end
    for _, id in ipairs(AsList(rule.item)) do WATCH.items[id] = true end
    for _, id in ipairs(AsList(rule.quest)) do WATCH.quests[id] = true end
    -- a picked-up quest also counts once it's turned in, so watch both
    for _, id in ipairs(AsList(rule.questTaken)) do
        WATCH.taken[id] = true
        WATCH.quests[id] = true
    end
    if rule.rep then
        for _, fid in ipairs(AsList(rule.rep.faction)) do WATCH.factions[fid] = true end
    end
    if rule.skill then WATCH.skills[rule.skill.name] = true end
    -- a Gear Planner item's professions (to use it, or to craft one that binds on pickup)
    for _, need in ipairs(rule.needs or {}) do WATCH.skills[need.name] = true end
    if rule.stat then
        WATCH.stats = WATCH.stats or {}
        WATCH.stats[rule.stat.id] = true
    end
    for _, n in ipairs(AsList(rule.owned)) do WATCH.names[n] = true end
    if rule.bonusName then WATCH.names[rule.bonusName] = true end
    for _, pat in ipairs(AsList(rule.ownedPattern)) do WATCH.patterns[pat] = true end
end

local function BuildWatchList()
    for _, goal in ipairs(FGT.goals) do
        CollectRule(goal.completeWith)
        for _, entry in ipairs(goal.steps or {}) do
            if type(entry) == "table" then CollectRule(entry.auto) end
        end
        for _, section in ipairs(goal.sections or {}) do
            for _, piece in ipairs(section.pieces) do CollectRule(piece.auto) end
        end
    end
    -- every linked quest (Quests.lua), for the quest tooltips' status lines
    for _, q in ipairs(FGT.QUESTS or {}) do
        for _, id in ipairs(q[2]) do WATCH.quests[id] = true; WATCH.taken[id] = true end
    end
    if FGT.CollectMaterialWatch then FGT.CollectMaterialWatch(WATCH.items) end
end

-- ------------------------------------------------------------
-- Version-safe wrappers (Era 1.15 and the Forever client expose some
-- of these under C_ namespaces, some as old globals).
-- ------------------------------------------------------------
-- The inventory slots that hold the four bags: 20-23 on Classic Era, higher on
-- Forever's modern engine (Karl, 2026-10-21: slot 20 was empty there), so ask the game.
function FGT.BagSlots()
    if FGT.bagSlots then return FGT.bagSlots end
    local slots = {}
    local convert = (C_Container and C_Container.ContainerIDToInventoryID) or rawget(_G, "ContainerIDToInventoryID")
    for bag = 1, 4 do
        local ok, slot = false, nil
        if convert then ok, slot = pcall(convert, bag) end
        slots[bag] = (ok and type(slot) == "number") and slot or (19 + bag)
    end
    if convert then FGT.bagSlots = slots end -- the numbering never changes in a session
    return slots
end

local function ItemCount(id)
    local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
    local n = fn and fn(id, true) or 0
    local equipped = (C_Item and C_Item.IsEquippedItem) or IsEquippedItem
    if (n or 0) == 0 and equipped and equipped(id) then n = 1 end
    -- a quiver or bag worn in a bag slot (20-23) is not in a bag, so look there too
    if (n or 0) == 0 and GetInventoryItemID then
        for _, slot in ipairs(FGT.BagSlots()) do
            if GetInventoryItemID("player", slot) == id then n = (n or 0) + 1 end
        end
    end
    return n or 0
end

local function QuestDone(id)
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
        return C_QuestLog.IsQuestFlaggedCompleted(id) and true or false
    end
    return IsQuestFlaggedCompleted and IsQuestFlaggedCompleted(id) and true or false
end

-- Quest IDs currently in the quest log, as a set. Uses C_QuestLog.IsOnQuest
-- where the client has it, otherwise reads the log (questID is the 8th
-- return of GetQuestLogTitle).
function FGT.QuestsInLog(ids)
    local found = {}
    if C_QuestLog and C_QuestLog.IsOnQuest then
        for id in pairs(ids) do
            if C_QuestLog.IsOnQuest(id) then found[id] = true end
        end
        return found
    end
    if GetNumQuestLogEntries and GetQuestLogTitle then
        for i = 1, (GetNumQuestLogEntries() or 0) do
            local _, _, _, isHeader, _, _, _, questID = GetQuestLogTitle(i)
            if not isHeader and questID and ids[questID] then found[questID] = true end
        end
    end
    return found
end

-- returns standingId (1 Hated .. 4 Neutral .. 8 Exalted), points into it
local function FactionStanding(fid)
    if C_Reputation and C_Reputation.GetFactionDataByID then
        local d = C_Reputation.GetFactionDataByID(fid)
        if d and d.reaction then
            return d.reaction, (d.currentStanding or 0) - (d.currentReactionThreshold or 0)
        end
    end
    if GetFactionInfoByID then
        local name, _, standing, barMin, _, barValue = GetFactionInfoByID(fid)
        if name and standing then return standing, (barValue or 0) - (barMin or 0) end
    end
end

-- Factions that are actually in this character's reputation panel.
-- The game answers "Neutral, 0" for factions you've never met, so a
-- faction only counts once it shows up here. Returns nil if the client
-- offers no way to list them (then we fall back to trusting the value).
local function KnownFactions()
    local known, any = {}, false
    if C_Reputation and C_Reputation.GetNumFactions and C_Reputation.GetFactionDataByIndex then
        for i = 1, C_Reputation.GetNumFactions() do
            local d = C_Reputation.GetFactionDataByIndex(i)
            if d and d.factionID and not d.isHeader then known[d.factionID] = true; any = true end
        end
    elseif GetNumFactions and GetFactionInfo then
        for i = 1, GetNumFactions() do
            local _, _, _, _, _, _, _, _, isHeader, _, _, _, _, factionID = GetFactionInfo(i)
            if factionID and not isHeader then known[factionID] = true; any = true end
        end
    end
    return any and known or nil
end

local function SkillRanks()
    local out = {}
    -- Modern clients expose professions separately from the legacy skills pane.
    -- Preserve nil slots: secondary skills can exist without primary professions.
    if GetProfessions and GetProfessionInfo then
        local professions = {GetProfessions()}
        for i = 1, 6 do
            if professions[i] then
                local name, _, rank = GetProfessionInfo(professions[i])
                if name and WATCH.skills[name] and type(rank) == "number" then out[name] = rank end
            end
        end
    end
    if GetNumSkillLines and GetSkillLineInfo then
        for i = 1, GetNumSkillLines() do
            local name, isHeader, _, rank = GetSkillLineInfo(i)
            if name and not isHeader and WATCH.skills[name] then out[name] = rank end
        end
    end
    return out
end

local function ContainerSlots(bag)
    if C_Container and C_Container.GetContainerNumSlots then return C_Container.GetContainerNumSlots(bag) or 0 end
    return GetContainerNumSlots and GetContainerNumSlots(bag) or 0
end
local function ContainerLink(bag, slot)
    if C_Container and C_Container.GetContainerItemLink then return C_Container.GetContainerItemLink(bag, slot) end
    return GetContainerItemLink and GetContainerItemLink(bag, slot)
end

local function WatchedName(name)
    if not name then return false end
    if WATCH.names[name] then return true end
    for n in pairs(WATCH.names) do
        if name:find(n, 1, true) then return true end
    end
    for pat in pairs(WATCH.patterns) do
        if name:find(pat) then return true end
    end
    return false
end

-- Adds every watched item/mount name this character has to `owned`
-- (gear, bags, the bank when it's open, and the mount collection).
-- Names are only ever added, never removed, so a mount you learned
-- from its item or gear you replaced still counts.
local bankOpen = false
local function ScanOwnedNames(owned)
    local function add(link)
        local name = link and link:match("%[(.-)%]")
        if WatchedName(name) then owned[name] = true end
    end
    for slot = 1, 19 do add(GetInventoryItemLink("player", slot)) end
    -- -2 is the keyring, where dungeon keys live (no slots on clients
    -- without one, so it's harmless there)
    local bags = { 0, 1, 2, 3, 4, -2 }
    if bankOpen then
        table.insert(bags, -1)
        for b = 5, 11 do table.insert(bags, b) end
    end
    for _, bag in ipairs(bags) do
        for slot = 1, ContainerSlots(bag) do add(ContainerLink(bag, slot)) end
    end
    if C_MountJournal and C_MountJournal.GetMountIDs then
        for _, mid in ipairs(C_MountJournal.GetMountIDs() or {}) do
            local name, _, _, _, _, _, _, _, _, _, isCollected = C_MountJournal.GetMountInfoByID(mid)
            if isCollected and WatchedName(name) then owned[name] = true end
        end
    end
end

-- ------------------------------------------------------------
-- Statistics (Forever's Statistics window; not on Classic Era): the
-- game's own per-character counters, like duels won. Goals that use
-- them carry `needs = "stats"` and are hidden where the API is missing.
-- Values come back as text: "--" for none, "533", "292 (Humanoid)", or
-- money with coin icons ("5|T...GoldIcon...|t 56|T...SilverIcon...|t").
-- ------------------------------------------------------------
function FGT.HasStats() return GetStatisticsCategoryList ~= nil and GetStatistic ~= nil end

function FGT.StatNumber(q)
    q = tostring(q or "")
    if q:find("Icon") then -- money, in copper
        local function coin(kind)
            local n = q:match("([%d,]+)%s*|T[^|]*" .. kind .. "Icon")
            return n and tonumber((n:gsub(",", ""))) or 0
        end
        return coin("Gold") * 10000 + coin("Silver") * 100 + coin("Copper")
    end
    local n = q:gsub(",", ""):match("^%s*(%d+)")
    return tonumber(n) or 0
end

-- The watched statistics for the character you're on, by stat ID. The
-- game only lists them by category, so this walks every category; at
-- most once every 10 seconds unless forced.
function FGT.ReadStats(force)
    local watch = WATCH.stats
    if not (watch and FGT.HasStats()) or FGT.loggingOut then return nil end
    local now = GetTime and GetTime() or 0
    if not force and FGT.statsReadAt and now - FGT.statsReadAt < 10 then return nil end
    FGT.statsReadAt = now
    local out = {}
    for _, cat in pairs(GetStatisticsCategoryList() or {}) do
        local num = GetCategoryNumAchievements and GetCategoryNumAchievements(cat) or 0
        for i = 1, num do
            local quantity, _, statID = GetStatistic(cat, i)
            if statID and watch[statID] then out[statID] = FGT.StatNumber(quantity) end
        end
    end
    return out
end

-- A character's name for display. Forever characters have a second name, which only reaches the
-- saved data once they log in; the first name alone keeps identifying them (CharKey).
function FGT.CharacterFullName(c)
    return c.surname and (c.name .. " " .. c.surname) or c.name
end

local function RecordCharacter()
    if not ForeverGoalTrackerDB then return end
    local name = UnitName("player")
    if not name or name == "" then return end
    ForeverGoalTrackerDB.characters = ForeverGoalTrackerDB.characters or {}
    local c = ForeverGoalTrackerDB.characters[CharKey()] or {}
    ForeverGoalTrackerDB.characters[CharKey()] = c

    local _, classFile = UnitClass("player")
    local raceFile = UnitRace and select(2, UnitRace("player")) or nil
    c.name     = name
    if FGT.isForever and UnitNameUnmodified then -- (UnitName gives the first name alone)
        local _, surname = UnitNameUnmodified("player")
        if type(surname) == "string" and surname ~= "" then c.surname = surname end
    end
    c.realm    = CharKey():match("^[^-]+%-(.*)$") or ""
    -- the realm this account last saw, for characters the game later gives no realm (CharKey)
    if c.realm ~= "" and GetRealmName and GetRealmName() == c.realm then ForeverGoalTrackerDB.realm = c.realm end
    c.class    = classFile
    c.race     = raceFile
    c.sex      = UnitSex and UnitSex("player") or c.sex -- 2 male, 3 female (the planner's model)
    c.level    = UnitLevel("player") or 1
    c.xp       = UnitXP and UnitXP("player") or 0
    c.xpMax    = UnitXPMax and UnitXPMax("player") or 0
    c.faction  = UnitFactionGroup and UnitFactionGroup("player") or nil
    c.money    = GetMoney and GetMoney() or 0
    c.lastSeen = time and time() or 0

    c.items = {}
    for id in pairs(WATCH.items) do
        local n = ItemCount(id)
        if n > 0 then c.items[id] = n end
    end
    c.quests = c.quests or {}
    for id in pairs(WATCH.quests) do
        if QuestDone(id) then c.quests[id] = true end
    end
    -- picked up: remembered even after it leaves the log (turned in or
    -- abandoned), since steps never untick
    c.questsTaken = c.questsTaken or {}
    for id in pairs(FGT.QuestsInLog(WATCH.taken)) do c.questsTaken[id] = true end
    c.reps = c.reps or {}
    local known = KnownFactions()
    for fid in pairs(WATCH.factions) do
        if known == nil or known[fid] then
            local standing, value = FactionStanding(fid)
            if standing then c.reps[fid] = { standing = standing, value = value } end
        else
            c.reps[fid] = nil -- never met: don't trust the default "Neutral"
        end
    end
    c.skills = SkillRanks()
    -- which professions were looked at: one missing from c.skills is then known to be missing
    c.skillsChecked = {}
    for name in pairs(WATCH.skills) do c.skillsChecked[name] = true end
    -- Worn enchants for Gear Planner enchant steps: "itemId:enchantId" per equipment slot.
    -- Item links carry the enchant id in their second field (empty on newer clients when none).
    -- Worn items too: a Bind on Equip item someone wears is soulbound, so it can't be mailed.
    c.enchants, c.worn = {}, {}
    for slot = 1, 19 do
        local link, id, enchant = GetInventoryItemLink and GetInventoryItemLink("player", slot), nil, nil
        if link then id, enchant = link:match("item:(%d+):(%d+)") end
        if id and enchant ~= "0" then c.enchants[slot] = id .. ":" .. enchant end
        local worn = link and tonumber(link:match("item:(%d+)"))
        if worn then c.worn[slot] = worn end
    end

    -- PvP: best of current and highest-ever rank (1..14), lifetime HKs.
    local ok = pcall(function()
        local best = 0
        if UnitPVPRank and GetPVPRankInfo then
            local _, n = GetPVPRankInfo(UnitPVPRank("player"))
            best = math.max(best, n or 0)
        end
        if GetPVPLifetimeStats then
            local hk, _, highest = GetPVPLifetimeStats()
            c.hk = math.max(c.hk or 0, hk or 0)
            if highest and GetPVPRankInfo then
                local _, n = GetPVPRankInfo(highest)
                best = math.max(best, n or 0)
            end
        end
        c.pvpRank = math.max(c.pvpRank or 0, best)
    end)
    c.owned = c.owned or {}
    ScanOwnedNames(c.owned)

    -- Social: ever in a guild, and the most friends seen on the list (both
    -- remembered: guild and friend data can arrive late after login).
    -- Not during logout (see PLAYER_LOGOUT).
    if not FGT.loggingOut then pcall(function()
        if IsInGuild and IsInGuild() then c.guilded = true end
        local friends = (C_FriendList and C_FriendList.GetNumFriends and C_FriendList.GetNumFriends())
            or (GetNumFriends and GetNumFriends()) or 0
        c.friends = math.max(c.friends or 0, friends or 0)
    end) end

    -- statistics (Forever): counters only grow, so keep the highest seen
    local ok2, stats = pcall(FGT.ReadStats, FGT.forceStats)
    FGT.forceStats = nil
    if ok2 and stats then
        c.stats = c.stats or {}
        for id, v in pairs(stats) do c.stats[id] = math.max(c.stats[id] or 0, v) end
    end
end

-- Exact level including the fraction of the current level's XP, so a
-- character at 34 and halfway to 35 counts as 34.5.
local function PreciseLevel(c)
    local lvl = c.level or 0
    if lvl >= MAX_LEVEL then return MAX_LEVEL end
    if c.xpMax and c.xpMax > 0 then
        lvl = lvl + math.min(0.999, (c.xp or 0) / c.xpMax)
    end
    return lvl
end

-- Highest character of a class: returns the record plus all records
-- of that class sorted highest first (for the tooltip).
local function BestOfClass(classFile)
    local list = {}
    for _, c in pairs(ForeverGoalTrackerDB and ForeverGoalTrackerDB.characters or {}) do
        if c.class == classFile then table.insert(list, c) end
    end
    table.sort(list, function(a, b) return PreciseLevel(a) > PreciseLevel(b) end)
    return list[1], list
end

-- A goal step that is driven by data instead of a manual checkbox.
local function IsAutoStep(entry)
    return type(entry) == "table" and entry.autoClass ~= nil
end

local function AutoStepFraction(entry)
    local best = BestOfClass(entry.autoClass)
    if not best then return 0 end
    return PreciseLevel(best) / MAX_LEVEL
end

-- ------------------------------------------------------------
-- Rule checks. A rule is satisfied if ANY of its conditions is met on
-- ANY character in the roster (items are summed across characters).
-- ------------------------------------------------------------
local STANDING = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }

local function Roster()
    return (ForeverGoalTrackerDB and ForeverGoalTrackerDB.characters) or {}
end

-- A rule with forRace only looks at characters of that race (epic
-- racial mounts: the Dwarf trains, saves and buys the ram).
local function RosterFor(rule)
    if not (rule and (rule.forRace or rule.forFaction or rule.forClass or rule.forCharacter)) then return Roster() end
    local out = {}
    for k, c in pairs(Roster()) do
        if (not rule.forCharacter or k == rule.forCharacter)
            and (not rule.forRace or c.race == rule.forRace)
            and (not rule.forFaction or c.faction == rule.forFaction)
            and (not rule.forClass or c.class == rule.forClass) then
            out[k] = c
        end
    end
    return out
end

-- A step that doesn't apply to you: the epic mount's Exalted step is
-- hidden (and left out of every count) while you play that race, who
-- can buy the mount without the reputation.
function FGT.PieceSkipped(piece)
    local race = type(piece) == "table" and piece.skipIfRace
    return race and UnitRace ~= nil and select(2, UnitRace("player")) == race or false
end

local function ItemTotal(ids, roster)
    local total = 0
    for _, c in pairs(roster or Roster()) do
        for _, id in ipairs(ids) do
            total = total + ((c.items and c.items[id]) or 0)
        end
    end
    return total
end

local function BestRep(fid, roster)
    local bestS, bestV
    for _, c in pairs(roster or Roster()) do
        local r = c.reps and c.reps[fid]
        if r and (not bestS or r.standing > bestS or (r.standing == bestS and r.value > bestV)) then
            bestS, bestV = r.standing, r.value
        end
    end
    return bestS, bestV
end

local function OwnsName(test, roster)
    for _, c in pairs(roster or Roster()) do
        for name in pairs(c.owned or {}) do
            if test(name) then return true end
        end
    end
    return false
end

-- Counters the addon keeps itself, per character (c.counts[key]) and added up across the
-- roster: boss kills with guildmates (ENCOUNTER_END and BOSS_KILL), completed trades, and
-- campfires placed. A rule names one: auto = { trades = 25 }.
FGT.COUNTERS = {
    guildDungeonBosses = "dungeon bosses defeated with guildmates",
    guildRaidBosses = "raid bosses defeated with guildmates",
    trades = "trades with other players",
    campfires = "campfires placed",
    buffs = "buffs cast on other players",
    summons = "summoning rituals begun",
    dances = "dances",
    dancesWithOthers = "dances with other players",
    chests = "treasure chests opened",
}
local function CounterTotal(roster, key)
    local total = 0
    for _, c in pairs(roster) do total = total + ((c.counts and c.counts[key]) or 0) end
    return total
end

local function RuleMet(rule)
    if not rule then return false end
    local roster = RosterFor(rule)
    if rule.level then
        for _, c in pairs(roster) do if (c.level or 0) >= rule.level then return true, "level " .. rule.level .. " (" .. tostring(c.name) .. ")" end end
    end
    if rule.raceLevel then
        for _, c in pairs(roster) do
            if c.race == rule.raceLevel.race and (c.level or 0) >= rule.raceLevel.level then return true, "raceLevel " .. c.race end
        end
    end
    if rule.race then
        for _, c in pairs(roster) do if c.race == rule.race then return true, "race " .. c.race end end
    end
    -- a Gear Planner item with a planned random bonus: only that roll ("... of the Monkey") counts
    if rule.item and rule.bonusName then
        if OwnsName(function(n) return n == rule.bonusName end, roster) then return true, "owned " .. rule.bonusName end
    elseif rule.item and ItemTotal(AsList(rule.item), roster) >= (rule.count or 1) then
        return true, "item x" .. ItemTotal(AsList(rule.item), roster)
    end
    -- a planned enchant, worn in its slot (on the planned item when the rule names one)
    if rule.enchant then
        for _, c in pairs(roster) do
            local worn, id, enchant = c.enchants and c.enchants[rule.slot], nil, nil
            if worn then id, enchant = worn:match("^(%d+):(%d+)$") end
            if tonumber(enchant) == rule.enchant and (not rule.onItem or tonumber(id) == rule.onItem) then
                return true, "enchant " .. enchant
            end
        end
    end
    for _, id in ipairs(AsList(rule.quest)) do
        for _, c in pairs(roster) do if c.quests and c.quests[id] then return true, "quest " .. id end end
    end
    for _, id in ipairs(AsList(rule.questTaken)) do
        for _, c in pairs(roster) do
            if (c.questsTaken and c.questsTaken[id]) or (c.quests and c.quests[id]) then
                return true, "quest taken " .. id
            end
        end
    end
    if rule.rep then
        for _, fid in ipairs(AsList(rule.rep.faction)) do
            local st, val = BestRep(fid, roster)
            if st and (st > rule.rep.standing or (st == rule.rep.standing and val >= (rule.rep.value or 0))) then
                return true, string.format("rep %d standing=%d value=%s", fid, st, tostring(val))
            end
        end
    end
    if rule.boss then
        for _, want in ipairs(AsList(rule.boss)) do
            local w = want:lower()
            for _, c in pairs(roster) do
                for killed in pairs(c.bosses or {}) do
                    if killed:lower():find(w, 1, true) then return true, "boss " .. killed end
                end
            end
        end
    end
    if rule.skill then
        for _, c in pairs(roster) do
            if c.skills and (c.skills[rule.skill.name] or 0) >= rule.skill.rank then return true, "skill " .. rule.skill.name end
        end
    end
    if rule.money then
        for _, c in pairs(roster) do if (c.money or 0) >= rule.money then return true, "money" end end
    end
    if rule.pvpRank then
        for _, c in pairs(roster) do if (c.pvpRank or 0) >= rule.pvpRank then return true, "pvp rank " .. c.pvpRank end end
    end
    if rule.hk then
        for _, c in pairs(roster) do if (c.hk or 0) >= rule.hk then return true, "hk " .. c.hk end end
    end
    if rule.guild then
        for _, c in pairs(roster) do if c.guilded then return true, "guild (" .. tostring(c.name) .. ")" end end
    end
    if rule.friends then
        for _, c in pairs(roster) do if (c.friends or 0) >= rule.friends then return true, "friends " .. c.friends end end
    end
    for key in pairs(FGT.COUNTERS) do
        if rule[key] and CounterTotal(roster, key) >= rule[key] then return true, key .. " " .. CounterTotal(roster, key) end
    end
    if rule.stat then
        for _, c in pairs(roster) do
            local v = c.stats and c.stats[rule.stat.id] or 0
            if v >= rule.stat.value then return true, "stat " .. rule.stat.id .. " = " .. v end
        end
    end
    for _, want in ipairs(AsList(rule.owned)) do
        if OwnsName(function(n) return n:find(want, 1, true) ~= nil end, roster) then return true, "owned" end
    end
    for _, pat in ipairs(AsList(rule.ownedPattern)) do
        if OwnsName(function(n) return n:find(pat) ~= nil end, roster) then return true, "ownedPattern" end
    end
    return false
end
FGT.StepRuleMet = RuleMet -- prerequisite evidence uses the same roster rules

-- Which recorded characters meet a step's rule on their own, by name (Karl, 2026-11-17: a step
-- done on another character says which). The same conditions as RuleMet, one character at a
-- time; for summed rules (items, counters) the characters who hold some. Nil when no rule or
-- nobody: a hand-ticked step, or an item since used up, names no one. Sorted, so it reads steady.
function FGT.StepWho(rule)
    if type(rule) ~= "table" then return nil end
    local names = {}
    for _, c in pairs(RosterFor(rule)) do
        local ok = (rule.level and (c.level or 0) >= rule.level)
            or (rule.raceLevel and c.race == rule.raceLevel.race and (c.level or 0) >= rule.raceLevel.level)
            or (rule.race and c.race == rule.race)
            or (rule.skill and c.skills and (c.skills[rule.skill.name] or 0) >= rule.skill.rank)
            or (rule.money and (c.money or 0) >= rule.money)
            or (rule.pvpRank and (c.pvpRank or 0) >= rule.pvpRank)
            or (rule.hk and (c.hk or 0) >= rule.hk)
            or (rule.guild and c.guilded)
            or (rule.friends and (c.friends or 0) >= rule.friends)
            or (rule.stat and ((c.stats and c.stats[rule.stat.id]) or 0) >= rule.stat.value)
        if not ok and rule.item and rule.bonusName then
            ok = (c.owned and c.owned[rule.bonusName]) and true or false
        elseif not ok and rule.item then
            for _, id in ipairs(AsList(rule.item)) do
                if ((c.items and c.items[id]) or 0) > 0 then ok = true break end
            end
        end
        if not ok and rule.enchant then
            local worn = c.enchants and c.enchants[rule.slot]
            local id, enchant = (worn or ""):match("^(%d+):(%d+)$")
            ok = tonumber(enchant) == rule.enchant and (not rule.onItem or tonumber(id) == rule.onItem)
        end
        if not ok then
            for _, id in ipairs(AsList(rule.quest)) do
                if c.quests and c.quests[id] then ok = true break end
            end
        end
        if not ok then
            for _, id in ipairs(AsList(rule.questTaken)) do
                if (c.questsTaken and c.questsTaken[id]) or (c.quests and c.quests[id]) then ok = true break end
            end
        end
        if not ok and rule.rep then
            for _, fid in ipairs(AsList(rule.rep.faction)) do
                local r = c.reps and c.reps[fid]
                if r and (r.standing > rule.rep.standing
                    or (r.standing == rule.rep.standing and (r.value or 0) >= (rule.rep.value or 0))) then ok = true break end
            end
        end
        if not ok and rule.boss then
            for _, want in ipairs(AsList(rule.boss)) do
                for killed in pairs(c.bosses or FGT.EMPTY) do
                    if killed:lower():find(want:lower(), 1, true) then ok = true break end
                end
                if ok then break end
            end
        end
        if not ok then
            for key in pairs(FGT.COUNTERS) do
                if rule[key] and ((c.counts and c.counts[key]) or 0) > 0 then ok = true break end
            end
        end
        if not ok and (rule.owned or rule.ownedPattern) then
            local one = { c }
            for _, want in ipairs(AsList(rule.owned)) do
                if OwnsName(function(n) return n:find(want, 1, true) ~= nil end, one) then ok = true break end
            end
            for _, pat in ipairs(AsList(rule.ownedPattern)) do
                if not ok and OwnsName(function(n) return n:find(pat) ~= nil end, one) then ok = true end
            end
        end
        if ok and c.name then names[#names + 1] = FGT.CharacterFullName(c) end
    end
    if #names == 0 then return nil end
    table.sort(names)
    return names
end

-- Who finished a step, two ways (Karl, 2026-11-17):
-- tooltip: "Done on Karl and Taliesin" when hovering any finished step or its bar segment.
-- under the step: "On Gordon" only for steps tied to one character (a quest in their log, an item
-- in their bags, a mount they own), where the next step needs that character; left out when that
-- is the character you're playing. Level, reputation, skill and gold steps stay in the tooltip:
-- any character counts there, so a list under every one was noise. Three names, then "+2 more".
function FGT.StepWhoLine(rule)
    local names = FGT.StepWho(rule)
    if not names then return nil end
    -- (no new local here: Core's main chunk is close to Lua's 200-local limit)
    if not (rule.quest or rule.questTaken or rule.item or rule.owned or rule.ownedPattern or rule.enchant) then
        return nil
    end
    local me = UnitName and UnitName("player")
    local others = false
    for _, n in ipairs(names) do
        if n ~= me and n:match("^(%S+)") ~= me then others = true break end
    end
    if not others then return nil end
    local shown = {}
    for k = 1, math.min(3, #names) do shown[k] = names[k] end
    local text
    if #names > 3 then
        text = table.concat(shown, ", ") .. " +" .. (#names - 3) .. " more"
    elseif #shown == 1 then
        text = shown[1]
    else
        text = table.concat(shown, ", ", 1, #shown - 1) .. " and " .. shown[#shown]
    end
    return "On " .. text
end

-- Tooltip lines for a finished step: "Done on", then one name a line so no name breaks in two
-- (Karl, 2026-11-17). Six names, then "+2 more". Returns whether it added anything.
function FGT.AddStepWhoTip(rule)
    local names = FGT.StepWho(rule)
    if not names then return false end
    GameTooltip:AddLine("Done on", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    for k = 1, math.min(6, #names) do GameTooltip:AddLine("   " .. names[k], 0.9, 0.9, 0.9) end
    if #names > 6 then GameTooltip:AddLine("   +" .. (#names - 6) .. " more", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3]) end
    return true
end

-- Short live readout for a step row: text, plus current/max when the
-- step has a count worth drawing as a bar. (Feedback reports quote it.)
local function RuleReadout(rule)
    if not rule then return nil end
    local roster = RosterFor(rule)
    if rule.item and rule.count and rule.count > 1 and not rule.bonusName then
        local have = ItemTotal(AsList(rule.item), roster)
        return string.format("%d / %d", math.min(have, rule.count), rule.count), math.min(have, rule.count), rule.count
    end
    if rule.rep then
        local best
        for _, fid in ipairs(AsList(rule.rep.faction)) do
            local st = BestRep(fid, roster)
            if st and (not best or st > best) then best = st end
        end
        if best then return STANDING[best] or "?" end
        return "not met yet"
    end
    if rule.skill then
        -- Learning a weapon skill is a binary prerequisite, not a rank grind.
        if rule.skill.rank == 1 then return nil end
        local best = 0
        for _, c in pairs(roster) do best = math.max(best, (c.skills and c.skills[rule.skill.name]) or 0) end
        return string.format("%d / %d", best, rule.skill.rank), math.min(best, rule.skill.rank), rule.skill.rank
    end
    if rule.hk then
        local best = 0
        for _, c in pairs(roster) do best = math.max(best, c.hk or 0) end
        return string.format("%d / %d", math.min(best, rule.hk), rule.hk), math.min(best, rule.hk), rule.hk
    end
    if rule.pvpRank then
        local best = 0
        for _, c in pairs(roster) do best = math.max(best, c.pvpRank or 0) end
        return string.format("Rank %d / %d", best, rule.pvpRank), math.min(best, rule.pvpRank), rule.pvpRank
    end
    if rule.friends then
        local best = 0
        for _, c in pairs(roster) do best = math.max(best, c.friends or 0) end
        return string.format("%d / %d", math.min(best, rule.friends), rule.friends), math.min(best, rule.friends), rule.friends
    end
    for key in pairs(FGT.COUNTERS) do
        if rule[key] then
            local total = math.min(CounterTotal(roster, key), rule[key])
            return string.format("%d / %d", total, rule[key]), total, rule[key]
        end
    end
    if rule.stat then
        local best, want = 0, rule.stat.value
        for _, c in pairs(roster) do best = math.max(best, c.stats and c.stats[rule.stat.id] or 0) end
        return string.format("%d / %d", math.min(best, want), want), math.min(best, want), want
    end
    if rule.money then
        local best = 0
        for _, c in pairs(roster) do best = math.max(best, c.money or 0) end
        local g, goal = math.floor(best / 10000), math.floor(rule.money / 10000)
        return string.format("%dg / %dg", math.min(g, goal), goal), math.min(g, goal), goal
    end
    return nil
end
FGT.RuleReadout = RuleReadout

-- Partial progress for the step segments (Karl's progress bar redesign, 2026-10-26). Each
-- standing is an equal share of a reputation step, whatever its points, so the bar moves at the
-- pace players think in. Points per standing, Hated to Exalted.
FGT.REP_BAND = { 36000, 3000, 3000, 3000, 6000, 12000, 21000, 1000 }
FGT.STANDING = STANDING

-- How far a reputation rule has climbed from the standing `base` toward its target: 0..1, plus
-- the best character's standing, points into it, that standing's size and the character's name.
function FGT.RepProgress(rule, base)
    local target = rule.rep.standing or 8
    local st, val, who
    for _, fid in ipairs(AsList(rule.rep.faction)) do
        for _, c in pairs(RosterFor(rule)) do
            local r = c.reps and c.reps[fid]
            if r and (not st or r.standing > st or (r.standing == st and (r.value or 0) > val)) then
                st, val, who = r.standing, r.value or 0, c.name
            end
        end
    end
    if not st then return 0 end
    local size = FGT.REP_BAND[st] or 1
    if st >= target then return 1, st, val, size, who end
    base = math.min(base or 4, target - 1)
    if st < base then return 0, st, val, size, who end
    return ((st - base) + math.min(1, val / size)) / (target - base), st, val, size, who
end

-- Where a reputation step's climb starts: the previous step's standing when that step is for the
-- same faction (Friendly, then Honored...), else Neutral.
function FGT.RepBase(goal, i)
    local rep = goal.steps[i].auto.rep
    for k = i - 1, 1, -1 do
        local prev = goal.steps[k]
        local pr = type(prev) == "table" and prev.auto and prev.auto.rep
        if pr then
            if pr.faction == rep.faction then return pr.standing or 4 end
            return 4
        end
    end
    return 4
end

-- A step's fill, 0..1: 1 once it is ticked, else its count (skill, items, kills, gold, levels,
-- reputation) when the step has one, else 0. Never 1 before the step is ticked.
function FGT.StepFraction(goal, i)
    if IsStepDone(goal.id, i) then return 1 end
    local entry = goal.steps[i]
    local rule = type(entry) == "table" and entry.auto
    if type(rule) ~= "table" or entry.autoClass then return 0 end
    local f = 0
    if rule.rep then
        f = FGT.RepProgress(rule, FGT.RepBase(goal, i))
    elseif rule.level then
        local best = 0
        for _, c in pairs(RosterFor(rule)) do best = math.max(best, c.level or 0) end
        f = best / rule.level
    else
        local _, cur, max = RuleReadout(rule)
        if cur and max and max > 0 then f = cur / max end
    end
    return math.max(0, math.min(0.999, f))
end

local function DescribeRule(rule)
    if rule.description then return rule.description end
    local parts = {}
    local function itemName(id)
        local n = FGT.ItemInfo(id)
        return n or ("item " .. id)
    end
    if rule.level then table.insert(parts, "any character reaches level " .. rule.level) end
    if rule.raceLevel then table.insert(parts, "a " .. rule.raceLevel.race .. " character reaches level " .. rule.raceLevel.level) end
    if rule.item then
        local ids = AsList(rule.item)
        table.insert(parts, rule.bonusName and ("you own " .. rule.bonusName)
            or (((rule.count or 1) > 1 and ("you hold " .. rule.count .. "x ") or "you own ") .. itemName(ids[1])))
    end
    if rule.quest then table.insert(parts, "you complete the quest") end
    if rule.questTaken then table.insert(parts, "you accept the quest") end
    if rule.rep then
        table.insert(parts, "reputation reaches " .. (STANDING[rule.rep.standing] or "?")
            .. ((rule.rep.value or 0) > 0 and (" " .. rule.rep.value) or ""))
    end
    if rule.race then table.insert(parts, "you have a " .. (rule.race == "Scourge" and "Undead" or rule.race) .. " character") end
    if rule.boss then
        table.insert(parts, "you defeat " .. AsList(rule.boss)[1] .. " with the addon enabled")
    end
    if rule.skill then table.insert(parts, rule.skill.name .. " reaches " .. rule.skill.rank) end
    if rule.money then table.insert(parts, "a character has " .. math.floor(rule.money / 10000) .. " gold") end
    if rule.pvpRank then table.insert(parts, "your current or highest recorded PvP rank reaches " .. rule.pvpRank) end
    if rule.hk then table.insert(parts, "a character reaches " .. rule.hk .. " lifetime honorable kills") end
    if rule.guild then table.insert(parts, "a character joins a guild") end
    if rule.friends then table.insert(parts, "a character has " .. rule.friends .. " friends") end
    for key, what in pairs(FGT.COUNTERS) do
        if rule[key] then table.insert(parts, "your characters reach " .. rule[key] .. " " .. what) end
    end
    if rule.stat then
        table.insert(parts, "a character's " .. (rule.stat.what or "statistic") .. " reaches " .. rule.stat.value
            .. " (Statistics)")
    end
    if rule.owned or rule.ownedPattern then table.insert(parts, "you own it in bags, gear or your mount collection") end
    -- Scope qualifies every alternative; it is not another way to finish.
    local scope = {}
    if rule.forRace then scope[#scope+1] = rule.forRace == "Scourge" and "Undead" or rule.forRace end
    if rule.forFaction then scope[#scope+1] = rule.forFaction end
    if rule.forClass then scope[#scope+1] = rule.forClass end
    return table.concat(parts, ", or ") .. (#scope > 0 and (" (" .. table.concat(scope, ", ") .. " characters only)") or "")
end

-- Ticks every step whose rule is met. Never unticks: items get
-- consumed (the Eye of Sulfuras disappears into the mace), so once a
-- step has been seen done it stays done. A goal's completeWith rule
-- (owning the final reward) ticks the whole goal.
local function ApplyAutoRules(onlyGoal)
    if not ForeverGoalTrackerDB then return 0 end
    if ForeverGoalTrackerDB.demoBackup then return 0 end -- demo mode: keep the staged progress as is
    local changed = 0
    -- Every automatic tick logs why (saved with the addon data), so a
    -- wrong tick can be traced to the rule and the numbers behind it.
    ForeverGoalTrackerDB.autoLog = ForeverGoalTrackerDB.autoLog or {}
    -- This pass's ticks, for the chat notices about goals you aren't tracking (FGT.LibraryNotices)
    local ticks = {}
    FGT.autoTicks = ticks
    local function mark(goalId, key, why)
        if not IsStepDone(goalId, key) then
            SetStepDone(goalId, key, true)
            changed = changed + 1
            ticks[#ticks + 1] = { goalId, key, why }
            ForeverGoalTrackerDB.autoLog[goalId .. ":" .. tostring(key)] =
                (why or "?") .. " | " .. (date and date("%Y-%m-%d %H:%M:%S") or "")
        end
    end
    for _, goal in ipairs(onlyGoal and {onlyGoal} or FGT.goals) do
        if not goal.libraryOnly then
        local all = goal.completeWith and (RuleMet(goal.completeWith)) or false
        -- Steps already ticked are skipped: they can never untick, and
        -- re-checking hundreds of them on every bag change only made
        -- throwaway garbage.
        if goal.steps then
            for i, entry in ipairs(goal.steps) do
                if IsStepDone(goal.id, i) then
                    -- nothing to do
                elseif all then
                    mark(goal.id, i, "completeWith")
                elseif type(entry) == "table" and not entry.autoClass and entry.auto then
                    local met, why = RuleMet(entry.auto)
                    if met then mark(goal.id, i, why) end
                end
            end
        end
        for si, section in ipairs(goal.sections or {}) do
            for pi, piece in ipairs(section.pieces) do
                local met, why = false, nil
                local pd, pt = FGT.PieceProgress(goal.id, si, pi, piece)
                if not all and pd < pt then
                    met, why = RuleMet(piece.auto)
                end
                if all or met then
                    mark(goal.id, PieceKey(si, pi), all and "completeWith" or why)
                    -- the materials went into the piece, so they're done too
                    -- (Tier 3 only; mount tasks have no materials)
                    for mi in ipairs(piece.materials) do mark(goal.id, MaterialKey(si, pi, mi), "piece owned") end
                end
            end
        end
        end
    end
    return changed
end

local function GoalProgress(goal)
    -- Level-tracked goals count levels, not checkboxes: 9 classes x 60.
    if goal.autoLevels then
        local done, total = 0, 0
        for i, entry in ipairs(goal.steps) do
            if PartSelected(goal, i) then
            total = total + MAX_LEVEL
            if IsAutoStep(entry) then
                done = done + math.floor(AutoStepFraction(entry) * MAX_LEVEL + 1e-6)
            end
            end
        end
        return done, total
    end
    if goal.sections then
        local done, total = 0, 0
        for si, section in ipairs(goal.sections) do
            if PartSelected(goal, si) then
                for pi, piece in ipairs(section.pieces) do
                    local d, t = FGT.PieceProgress(goal.id, si, pi, piece)
                    done, total = done + d, total + t
                end
            end
        end
        return done, total
    end

    local done, total = 0, 0
    for i = 1, #goal.steps do
        if PartSelected(goal, i) and not FGT.PieceSkipped(goal.steps[i]) then
            total = total + 1
            if IsStepDone(goal.id, i) then
                done = done + 1
            end
        end
    end
    return done, total
end

FGT.GoalProgress = GoalProgress

-- The steps a goal's bar shows as segments, in guide order (skipped and unchosen steps left
-- out), or nil when the bar stays one continuous bar: set goals with pieces, the leveling goal,
-- and goals with more than 12 steps (Karl, 2026-10-26: more would read as a comb).
function FGT.SegmentSteps(goal)
    if goal.autoLevels or goal.sections or not goal.steps then return nil end
    local list = {}
    for i = 1, #goal.steps do
        if PartSelected(goal, i) and not FGT.PieceSkipped(goal.steps[i]) then list[#list + 1] = i end
    end
    if #list < 1 or #list > 12 then return nil end
    return list
end

-- A goal's share done, 0..1, counting how far each unfinished step has come (a skill at 272 of
-- 300 counts most of its step). What every bar and the overall percentage show; finishing and
-- celebrating still go by ticked steps (GoalProgress).
-- Within one redraw (FGT.fracPass, set by SelectGoal and RefreshOverall) each goal is worked
-- out once: the list, the main bar and the goal page all ask, and progress can't change mid-draw.
function FGT.GoalFraction(goal)
    local pass = FGT.fracPass
    if pass and pass.stamp ~= GetTime() then pass, FGT.fracPass = nil, nil end -- (a redraw that stopped early)
    if pass and pass[goal] then return pass[goal] end
    local f
    if goal.autoLevels or goal.sections or not goal.steps then
        local d, t = GoalProgress(goal)
        f = t > 0 and d / t or 0
    else
        local sum, n = 0, 0
        for i = 1, #goal.steps do
            if PartSelected(goal, i) and not FGT.PieceSkipped(goal.steps[i]) then
                n = n + 1
                sum = sum + FGT.StepFraction(goal, i)
            end
        end
        f = n > 0 and sum / n or 0
    end
    if pass then pass[goal] = f end
    return f
end

-- Section-level (one class's set) progress, used by the Tier 3 header rows.
local function SectionProgress(goal, si, section)
    local done, total = 0, 0
    for pi, piece in ipairs(section.pieces) do
        local d, t = FGT.PieceProgress(goal.id, si, pi, piece)
        done, total = done + d, total + t
    end
    return done, total
end

-- Overall progress is the average of every goal's percentage, so a
-- 540-level goal doesn't drown out a 7-step one. Returned as
-- (points, 1000 * goals) to keep the bar math simple.
local function OverallProgress()
    local sum, count, each = 0, 0, {}
    for _, g in ipairs(ActiveGoals()) do
        local f = FGT.GoalFraction(g) -- partial steps count (progress bar redesign, 2026-10-26)
        each[g] = f
        sum = sum + f
        count = count + 1
    end
    FGT.lastFractions = each -- (the main bar's tooltip reads these instead of working them out again)
    return math.floor(sum * 1000 + 0.5), count * 1000
end

-- How many whole goals (not just steps) are fully checked off.
local function CountGoalsComplete()
    local complete = 0
    for _, g in ipairs(ActiveGoals()) do
        local d, t = GoalProgress(g)
        if t > 0 and d == t then
            complete = complete + 1
        end
    end
    return complete
end

-- The first step still to do, in guide order, as display text (nil when
-- the goal is finished). Group goals only look at the parts you chose;
-- when several sections are chosen the section name leads ("Troll: ...").
function FGT.NextStep(goal)
    if goal.sections then
        local chosen = FGT.SelectedPartCount(goal)
        for si, section in ipairs(goal.sections) do
            if PartSelected(goal, si) then
                for pi, piece in ipairs(section.pieces) do
                    local d, t = FGT.PieceProgress(goal.id, si, pi, piece)
                    if d < t then
                        local text = FGT.StepText(piece.text or piece.name)
                        if chosen > 1 then text = section.name:gsub(" %- .*", "") .. ": " .. text end
                        return text, piece -- (the step itself too: Maplet.lua reads its mapZoom)
                    end
                end
            end
        end
        return nil
    end
    for i, entry in ipairs(goal.steps) do
        if PartSelected(goal, i) and not FGT.PieceSkipped(entry) then
            local text = type(entry) == "table" and entry.text or entry
            if IsAutoStep(entry) then
                if AutoStepFraction(entry) < 1 then return text .. " to level " .. MAX_LEVEL, entry end
            elseif not IsStepDone(goal.id, i) then
                return FGT.StepText(text), entry
            end
        end
    end
    return nil
end

-- "12 of 18 steps done", or "3 of 9 classes at 60" for the leveling goal.
function FGT.StepCountText(goal)
    if goal.autoLevels then
        local n, at60 = 0, 0
        for i, entry in ipairs(goal.steps) do
            if PartSelected(goal, i) then
                n = n + 1
                if AutoStepFraction(entry) >= 1 then at60 = at60 + 1 end
            end
        end
        return string.format("%d of %d classes at %d", at60, n, MAX_LEVEL)
    end
    local d, t = GoalProgress(goal)
    return string.format("%d of %d steps done", d, t)
end

-- "Oct 6, 2026" for a saved completion time, or nil.
function FGT.CompletedOn(goal)
    local DB = ForeverGoalTrackerDB
    local t = DB and DB.goalDates and DB.goalDates[goal.id]
    if not t then return nil end
    return date("%b ", t) .. tonumber(date("%d", t)) .. date(", %Y", t)
end

-- Convert a 0-1 r,g,b table into a "RRGGBB" hex string for inline
-- |cffRRGGBB color codes in font strings.
local function HexColor(c)
    return string.format("%02x%02x%02x",
        math.floor((c[1] or 1) * 255 + 0.5),
        math.floor((c[2] or 1) * 255 + 0.5),
        math.floor((c[3] or 1) * 255 + 0.5))
end

-- ============================================================
-- Small helpers
-- ============================================================
local function Flat(parent, r, g, b, a)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetTexture("Interface\\Buttons\\WHITE8x8")
    t:SetVertexColor(r, g, b, a or 1)
    return t
end

-- Line height across the type scale, as a multiple of the font size.
-- WoW draws a line at the font's size, and SetSpacing adds the rest
-- between wrapped lines.
FGT.LINE_HEIGHT = 1.2
-- Goal steps breathe more: a step and the line under it (a recipe, a tally, who finished it)
-- read as separate lines, not one block (Karl, 2026-12-03).
FGT.STEP_LINE_HEIGHT = 1.45
function FGT.SetLineHeight(fs, size)
    fs:SetSpacing(math.floor(size * (FGT.LINE_HEIGHT - 1) + 0.5))
end

-- Steps read as checklist items, so they're shown without a closing
-- period (periods between sentences inside a step stay).
function FGT.StepText(s)
    return FGT.LinkText((tostring(s or ""):gsub("%.%s*$", "")))
end

-- ============================================================
-- Goal links: "{att_naxx:attuned to Naxxramas}" in step or tip text
-- becomes gold, clickable text that offers to track that goal. Only
-- goals that exist in the catalog become links; anything else shows as
-- plain text. Aliases pick a goal per faction.
-- ============================================================
FGT.LINK_ALIAS = {
    att_ony = function() return UnitFactionGroup("player") == "Horde" and "att_ony_horde" or "att_ony_ally" end,
    rep_ambassador = function() return UnitFactionGroup("player") == "Horde" and "rep_ambassador_horde" or "rep_ambassador_ally" end,
}

function FGT.GoalById(id)
    if not FGT.goalIndex then
        FGT.goalIndex = {}
        for _, g in ipairs(FGT.goals) do FGT.goalIndex[g.id] = g end
    end
    return FGT.goalIndex[id]
end

FGT.GOAL_HEX = "cc9e29"           -- goal links: the progress bar's deep gold (Karl)
FGT.GOAL_RGB = { 0.80, 0.62, 0.16 }

-- Goal link text as a metallic gold gradient (Karl, in place of the
-- moving shine): amber at both ends, bright gold in the middle. Each run
-- of one color is closed with |r (the game keeps a color stack).
do
    -- center: where the bright gold sits, 0 = first letter, 1 = last
    -- (default the middle); it glides left and right (the ticker below)
    -- the progress bar's golds (Karl): deep gold at rest, its bright gold
    -- where the glow passes. W: how far the glow blooms
    local EDGE, MID, W = FGT.GOAL_RGB, { 1.00, 0.91, 0.45 }, 0.8
    function FGT.GoldGradient(label, center)
        center = center or 0.5
        local chars = {}
        for c in label:gmatch("[%z\1-\127\194-\244][\128-\191]*") do chars[#chars + 1] = c end
        local n, out, last = #chars, {}, nil
        for i, c in ipairs(chars) do
            local t = n > 1 and (i - 1) / (n - 1) or 0.5
            local d = math.min(1, math.abs(t - center) / W)
            local k = math.floor((math.cos(d * math.pi) + 1) / 2 * 8 + 0.5) / 8 -- steps, so runs share a color
            local hex = string.format("%02x%02x%02x",
                (EDGE[1] + (MID[1] - EDGE[1]) * k) * 255 + 0.5,
                (EDGE[2] + (MID[2] - EDGE[2]) * k) * 255 + 0.5,
                (EDGE[3] + (MID[3] - EDGE[3]) * k) * 255 + 0.5)
            if hex ~= last then
                if last then out[#out + 1] = "|r" end
                out[#out + 1] = "|cff" .. hex
                last = hex
            end
            out[#out + 1] = c
        end
        if last then out[#out + 1] = "|r" end
        return table.concat(out)
    end
end

-- Enchant links in Gear Planner steps: green, like the enchant line on an item. Hover for the
-- game's own spell tooltip (an Enchanting formula lists its reagents).
do
    local SPELL_GREEN = "4fd14f"
    function FGT.SpellTag(id, label)
        return "|cff" .. SPELL_GREEN .. "|Hfgtspell:" .. id .. "|h" .. label .. "|h|r"
    end
    function FGT.ShowSpellTip(owner, id)
        GameTooltip:SetOwner(owner, "ANCHOR_CURSOR")
        local ok = GameTooltip.SetSpellByID and pcall(GameTooltip.SetSpellByID, GameTooltip, id)
        if not ok then pcall(GameTooltip.SetHyperlink, GameTooltip, "spell:" .. id) end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Shift-click: link in chat", C.GOLD2[1], C.GOLD2[2], C.GOLD2[3])
        GameTooltip:AddLine("Right-click: Wowhead", C.GOLD2[1], C.GOLD2[2], C.GOLD2[3])
        GameTooltip:Show()
    end
    function FGT.SpellChat(id)
        local legacy = rawget(_G, "GetSpellLink") -- Classic Era's global; C_Spell elsewhere
        local link = legacy and legacy(id)
        if not link and C_Spell and C_Spell.GetSpellLink then link = C_Spell.GetSpellLink(id) end
        if link and not (ChatEdit_InsertLink and ChatEdit_InsertLink(link)) and ChatFrame_OpenChat then ChatFrame_OpenChat(link) end
    end
end

function FGT.LinkText(s)
    -- {item:ID:name}: an item named in a tip (or a step that doesn't track
    -- it) links like the step items do (FGT.ItemTag, further down)
    s = (s:gsub("{item:(%d+):([^}]+)}", function(id, label)
        return FGT.ItemTag and FGT.ItemTag(tonumber(id), label) or label
    end))
    s = (s:gsub("{map:([%w_]+):([^}]+)}", function(id, label)
        return FGT.LocationTag and FGT.LocationTag("dungeon:" .. id, label) or label
    end))
    -- {npc:ID:name}, {quest:ID:name}, {spell:ID:name}: a Gear Planner step's vendor or quest
    -- giver, its quest and its enchant (GearCatalog.lua), linked by id rather than by name
    s = (s:gsub("{npc:(%d+):([^}]+)}", function(id, label)
        return FGT.NpcTag and FGT.NpcTag(tonumber(id), label) or label
    end))
    s = (s:gsub("{quest:(%d+):([^}]+)}", function(id, label)
        return FGT.QuestTag and FGT.QuestTag(tonumber(id), label) or label
    end))
    s = (s:gsub("{spell:(%d+):([^}]+)}", function(id, label)
        return FGT.SpellTag and FGT.SpellTag(tonumber(id), label) or label
    end))
    s = (s:gsub("{([%w_]+):([^}]+)}", function(id, label)
        local alias = FGT.LINK_ALIAS[id]
        if alias then id = alias() end
        if not FGT.GoalById(id) then return label end
        -- amber (Karl): apart from the bright yellow of quest links
        -- (the label stays plain here: the ticker paints the moving gradient)
        return "|cff" .. FGT.GOAL_HEX .. "|Hfgtgoal:" .. id .. "|h" .. label .. "|h|r"
    end))
    -- then quest names, then NPC names (below)
    if FGT.LinkQuests then s = FGT.LinkQuests(s) end
    if FGT.LinkNpcs then s = FGT.LinkNpcs(s) end
    return FGT.LinkDungeons and FGT.LinkDungeons(s) or s
end

-- ============================================================
-- Goal link shine (Karl): a slow band of light sweeps across gold goal
-- links in steps and tips, like the border comets. A font string can't
-- animate part of its text, so the link's letters are redrawn in
-- brighter gold as the band passes. FGT.Shimmer(fs) wraps a font
-- string's SetText/GetText so the rest of the code only ever sees the
-- plain text. Paused while the mouse is on the text (tooltips stay
-- steady), off with Celebrations off; finished steps' faded links
-- don't match the gold, so they don't shine.
-- ============================================================
do
    local list = {}
    local GOLD, HI = FGT.GOAL_RGB, { 1, 0.98, 0.9 } -- amber to near white
    local PERIOD, SWEEP, BAND = 4, 1.1, 2.5 -- seconds per cycle, seconds of sweep, half-width in letters

    local function Hex(k)
        return string.format("%02x%02x%02x",
            (GOLD[1] + (HI[1] - GOLD[1]) * k) * 255 + 0.5,
            (GOLD[2] + (HI[2] - GOLD[2]) * k) * 255 + 0.5,
            (GOLD[3] + (HI[3] - GOLD[3]) * k) * 255 + 0.5)
    end
    local function ShineLabel(label, phase)
        local chars = {}
        for c in label:gmatch("[%z\1-\127\194-\244][\128-\191]*") do chars[#chars + 1] = c end
        local pos = phase * (#chars + 2 * BAND) - BAND
        -- each run of one color is closed with |r: the game keeps a stack
        -- of colors, and unclosed runs let the gold spill past the link
        local out, last = {}, nil
        for i, c in ipairs(chars) do
            local d = math.abs(i - pos)
            local k = d < BAND and (math.cos(d / BAND * math.pi) + 1) / 2 or 0
            local hex = Hex(math.floor(k * 10 + 0.5) / 10) -- steps, so runs share a color
            if hex ~= last then
                if last then out[#out + 1] = "|r" end
                out[#out + 1] = "|cff" .. hex
                last = hex
            end
            out[#out + 1] = c
        end
        if last then out[#out + 1] = "|r" end
        return table.concat(out)
    end
    -- the scanning gradient: the bright gold glides from one end of the
    -- link to the other and back, easing at each end (Karl)
    local SCAN = 8.5 -- seconds for a full left-right-left loop
    local function Scan(base, center)
        return (base:gsub("|cff" .. FGT.GOAL_HEX .. "|Hfgtgoal:([^|]+)|h(.-)|h|r", function(id, label)
            return "|cff" .. FGT.GOAL_HEX .. "|Hfgtgoal:" .. id .. "|h" .. FGT.GoldGradient(label, center) .. "|h|r"
        end))
    end
    FGT.ScanText = Scan -- (tools/check.py)
    local function Shine(base, phase)
        return (base:gsub("|cff" .. FGT.GOAL_HEX .. "|Hfgtgoal:([^|]+)|h(.-)|h|r", function(id, label)
            return "|cff" .. FGT.GOAL_HEX .. "|Hfgtgoal:" .. id .. "|h" .. ShineLabel(label, phase) .. "|h|r"
        end))
    end

    FGT.ShineText = Shine -- (tools/check.py)

    FGT.itemFade, FGT.linkPrevHex = {}, {} -- (see Fade below and FGT.LinkItemName)

    -- where the bright gold of goal links sits right now: an eased
    -- ping-pong, a little past both ends; in the middle with Celebrations off
    local function Center()
        if FGT.Setting("celebrations") == "off" then return 0.5 end
        return 0.5 - 0.6 * math.cos(2 * math.pi * GetTime() / SCAN)
    end

    -- item links whose details just arrived ease from the color they were
    -- drawn in to their real one (Karl: no snap). FGT.itemFade[id] =
    -- { t0, from hex }, set by the GET_ITEM_INFO_RECEIVED redraw.
    local finished = {}
    local function Fade(text, now)
        for id, f in pairs(FGT.itemFade) do
            local p = math.max(0, math.min(1, (now - f[1]) / 0.5))
            if p >= 1 then finished[id] = true end
            local e = 1 - (1 - p) ^ 2
            text = text:gsub("|cff(%x%x%x%x%x%x)(|Hitem:" .. id .. "|h)", function(hex, link)
                local out = ""
                for k = 1, 5, 2 do
                    local a, b = tonumber(f[2]:sub(k, k + 1), 16), tonumber(hex:sub(k, k + 1), 16)
                    out = out .. string.format("%02x", math.floor(a + (b - a) * e + 0.5))
                end
                return "|cff" .. out .. link
            end)
        end
        return text
    end

    -- what a text actually shows: goal links in their scanning gold, item
    -- links mid-fade. Used both when the text is set (so the very first
    -- frame is already right: setting the plain text and painting it a tick
    -- later flashed the final color, Karl) and by the ticker below.
    local function Paint(base, center, now)
        if type(base) ~= "string" then return base end
        local out = base
        if base:find("|Hfgtgoal:", 1, true) then out = Scan(out, center) end
        if next(FGT.itemFade) and base:find("|Hitem:", 1, true) then out = Fade(out, now) end
        return out
    end

    function FGT.Shimmer(fs)
        local set, get = fs.SetText, fs.GetText
        fs.fgtSet = set
        fs.SetText = function(self, t)
            self.fgtBase = t
            local shown = Paint(t, Center(), GetTime())
            self.fgtShown = shown
            set(self, shown)
        end
        fs.GetText = function(self)
            if self.fgtBase ~= nil then return self.fgtBase end
            return get(self)
        end
        table.insert(list, fs)
    end

    local ticker = CreateFrame("Frame")
    FGT.shimmerTicker = ticker -- (so /goals gcprobe can measure it)
    local acc = 0
    ticker:SetScript("OnUpdate", function(_, elapsed)
        -- every frame while an item link is fading (smooth), else 20 a second
        acc = acc + elapsed
        if acc < 0.05 and not next(FGT.itemFade) then return end
        acc = 0
        -- nothing to repaint while the tracker is closed (every text it
        -- paints is inside it): skip the whole scan, 20 times a second
        local window = rawget(_G, "ForeverGoalTrackerFrame")
        if window and not window:IsShown() and not (FGT.Popout and FGT.Popout.open) then return end
        local center, now = Center(), GetTime()
        -- the open goal link card's title scans too (Karl)
        local L = FGT.linkCard
        if L and L:IsShown() and L.goal then
            local want = FGT.GoldGradient(L.goal.name, center)
            if want ~= L.nameShown then
                L.nameShown = want
                L.name:SetText(want)
            end
        end
        -- a goal link's tooltip title shines along with the links
        local tip = FGT.tipShine
        if tip then
            local title = _G.GameTooltipTextLeft1
            if not (GameTooltip:IsShown() and GameTooltip:IsOwned(tip.owner)) or not title then
                FGT.tipShine = nil
            else
                local want = FGT.GoldGradient(tip.name, center)
                if want ~= tip.shown then
                    tip.shown = want
                    title:SetText(want)
                end
            end
        end
        for _, fs in ipairs(list) do
            local base = fs.fgtBase
            -- never redraw under the cursor while it's on a link: a redraw
            -- rebuilds the link's hover area and the game thinks you left it
            -- (tooltip flicker). Hovering the rest of the text keeps shining.
            local onLink = FGT.overLink and fs:IsMouseOver()
            if type(base) == "string" and not onLink and fs:IsVisible() then
                local want = Paint(base, center, now)
                if want ~= fs.fgtShown then
                    fs.fgtShown = want
                    fs.fgtSet(fs, want)
                end
            end
        end
        for id in pairs(finished) do FGT.itemFade[id] = nil; finished[id] = nil end
    end)
end

-- ============================================================
-- NPC links (Npcs.lua): teal names in steps and tips. Hover shows where
-- they stand, click puts a pin on the map (a TomTom waypoint when TomTom
-- is installed), right-click gives the Wowhead link.
-- ============================================================
do
    local TEAL = "5fd4bd"
    local byId, names
    local function Index()
        if names then return end
        byId, names = {}, {}
        -- faction = "Alliance" or "Horde": a spot only that faction uses (two entries can share a name)
        local mine = UnitFactionGroup and UnitFactionGroup("player")
        for _, n in ipairs(FGT.NPCS or {}) do
            if (not n.forever or FGT.isForever) and (not n.faction or not mine or n.faction == mine) then
                -- Forever's own spot, where it differs
                if FGT.isForever and n.f then
                    n.map, n.x, n.y, n.zone = n.f[1], n.f[2], n.f[3], n.f[4] or n.zone
                end
                byId[n.id] = n
                table.insert(names, { n.name, n.id })
                for _, a in ipairs(n.alias or {}) do table.insert(names, { a, n.id }) end
            end
        end
        -- reputation hubs (Npcs.lua FGT.HUBS): found by id for the map, never linked by name
        for _, hub in pairs(FGT.HUBS or {}) do byId[hub.id] = hub end
        for _, entrance in ipairs(FGT.DUNGEONS or {}) do byId[entrance.id] = entrance end
        -- longest first, so "Vartrus the Ancient" wins over "Vartrus"
        table.sort(names, function(a, b) return #a[1] > #b[1] end)
    end
    -- an NPC only the Gear Planner's links name (GearLinks.lua): found by id, never by name
    function FGT.NpcById(id)
        Index()
        if byId[id] == nil and FGT.GearCatalog and FGT.GearCatalog.LinkNpc then
            byId[id] = FGT.GearCatalog.LinkNpc(id) or false
        end
        return byId[id] or nil
    end
    function FGT.NpcTag(id, label)
        if not FGT.NpcById(id) then return label end
        return "|cff" .. TEAL .. "|Hfgtnpc:" .. id .. "|h" .. label .. "|h|r"
    end

    local function Word(c) return c ~= "" and c:find("[%w']") ~= nil end
    function FGT.LinkNpcs(text)
        Index()
        local linked = {}
        for _, e in ipairs(names) do
            local name, id = e[1], e[2]
            if not linked[id] then
                local from = 1
                while true do
                    local s, e2 = text:find(name, from, true)
                    if not s then break end
                    local before, after = text:sub(s - 1, s - 1), text:sub(e2 + 1, e2 + 1)
                    -- whole words only, and never inside another link
                    if not Word(before) and not Word(after)
                        and not text:sub(1, s - 1):find("|H[^|]*|h[^|]*$") then
                        text = text:sub(1, s - 1) .. "|cff" .. TEAL .. "|Hfgtnpc:" .. id .. "|h"
                            .. name .. "|h|r" .. text:sub(e2 + 1)
                        linked[id] = true
                        break
                    end
                    from = e2 + 1
                end
            end
        end
        return text
    end

    local function Coords(n) return string.format("%.1f, %.1f", n.x, n.y) end

    function FGT.HasTomTom() return (TomTom and TomTom.AddWaypoint) and true or false end
    -- the map pins setting: TomTom only when it's installed and not turned
    -- off (a saved "tomtom" falls back to the game map if TomTom is removed)
    function FGT.UseTomTom()
        return FGT.HasTomTom() and FGT.Setting("mapPins") ~= "game"
    end

    -- the clear "why not" line (Karl): no pin inside dungeons, or not
    -- found in WoW Forever yet
    function FGT.NpcNote(n)
        if FGT.isForever and n.missingInForever then
            return "Not found in Forever yet. This spot is from Classic Era."
        end
        -- a spot read from Classic Era's own map data that Forever hasn't confirmed (raid entrances)
        if FGT.isForever and n.unverifiedInForever then return "Unconfirmed in Forever. This spot is from Classic Era." end
        if not n.map then
            return n.noSpot and "No map spot known." or "No map pin: inside a dungeon, where the map can't show it."
        end
    end
    function FGT.NpcNoteColor(n)
        if FGT.isForever and (n.missingInForever or n.unverifiedInForever) then return C.FOREVER_LIGHT[1], C.FOREVER_LIGHT[2], C.FOREVER_LIGHT[3], true end
        return 1, 0.62, 0.45, true
    end

    -- a dungeon's usual level range, shown beside its location (not the entry requirement)
    function FGT.AddLevelLine(n)
        if n and n.levels then
            GameTooltip:AddLine("Level " .. n.levels, C.TEXT[1], C.TEXT[2], C.TEXT[3])
        end
    end

    function FGT.ShowNpcTip(owner, id)
        local n = FGT.NpcById(id)
        if not n then return end
        GameTooltip:SetOwner(owner, "ANCHOR_CURSOR")
        GameTooltip:AddLine(n.name, 0.37, 0.83, 0.74)
        if n.tag then GameTooltip:AddLine("<" .. n.tag .. ">", C.INK2[1], C.INK2[2], C.INK2[3]) end
        FGT.AddLevelLine(n)
        if n.map then
            GameTooltip:AddLine(n.zone .. "  " .. Coords(n), C.TEXT[1], C.TEXT[2], C.TEXT[3])
            if n.where then GameTooltip:AddLine(n.where, C.INK2[1], C.INK2[2], C.INK2[3], true) end
        elseif n.where then
            GameTooltip:AddLine(n.where, C.TEXT[1], C.TEXT[2], C.TEXT[3], true)
        end
        if FGT.NpcNote(n) then GameTooltip:AddLine(FGT.NpcNote(n), FGT.NpcNoteColor(n)) end
        if n.disguise then
            GameTooltip:AddLine("Disguised as " .. n.disguise .. (n.wanders and " (wanders nearby)" or "") .. ".",
                C.INK2[1], C.INK2[2], C.INK2[3], true)
        end
        GameTooltip:AddLine(" ")
        if n.map then
            local tomtom = FGT.UseTomTom()
            GameTooltip:AddLine(tomtom and "Shift-click: TomTom waypoint" or "Shift-click: show on map",
                C.GOLD2[1], C.GOLD2[2], C.GOLD2[3])
            GameTooltip:AddLine("Right-click: map and Wowhead", C.GOLD2[1], C.GOLD2[2], C.GOLD2[3])
        else
            GameTooltip:AddLine("Right-click: Wowhead", C.GOLD2[1], C.GOLD2[2], C.GOLD2[3])
        end
        GameTooltip:Show()
    end

    function FGT.ShowNpcOnMap(id)
        local n = FGT.NpcById(id)
        if not n then return end
        if not n.map then
            print(TAG .. n.name .. " can't be shown on the map: " .. ((n.where or "no spot known"):gsub("^%u", string.lower)) .. ".")
            return
        end
        local x, y = n.x / 100, n.y / 100
        local label = n.disguise and (n.name .. " (as " .. n.disguise .. ")") or n.name
        if FGT.UseTomTom() then
            pcall(TomTom.AddWaypoint, TomTom, n.map, x, y,
                { title = label, from = "Forever Goal Tracker", persistent = false, minimap = true, world = true })
            print(TAG .. "TomTom waypoint set: " .. label .. ", " .. n.zone .. " " .. Coords(n) .. ".")
            return
        end
        -- the game's own map pin, where the client has it
        local pinned = false
        if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
            local can = not C_Map.CanSetUserWaypointOnMap or C_Map.CanSetUserWaypointOnMap(n.map)
            if can then
                pinned = pcall(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(n.map, x, y))
                if pinned and C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                    pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
                end
            end
        end
        if not (InCombatLockdown and InCombatLockdown()) and OpenWorldMap then pcall(OpenWorldMap, n.map) end
        print(TAG .. (pinned and "map pin set: " or "") .. label .. ", " .. n.zone .. " " .. Coords(n) .. ".")
    end
end

-- ============================================================
-- Quest links (Quests.lua): a quest name in quotes becomes a bright
-- yellow link with the game's gold "!" in front (Karl). Hover shows who
-- starts it and where each of your characters stands; a plain click
-- ticks the step, shift-click puts the name in chat, right-click gives
-- the Wowhead link.
-- ============================================================
do
    local YELLOW, DAILY_BLUE = "fff23a", "5cb8ff"
    -- 15px, nudged 5px down: the icon's art sits high in its square, so its dot rests on the baseline
    local QUEST = "Interface\\GossipFrame\\AvailableQuestIcon"
    local DAILY = "Interface\\GossipFrame\\DailyQuestIcon"
    -- the blue daily "!" where the client has it, else the gold one
    if not (GetFileIDFromPath and GetFileIDFromPath(DAILY)) then DAILY = QUEST end
    local function Icon(path, dim)
        return "|T" .. path .. ":15:15:0:-5" .. (dim and ":32:32:0:32:0:32:120:120:120" or "") .. "|t"
    end
    FGT.QUEST_ICON, FGT.DAILY_ICON = Icon(QUEST), Icon(DAILY)
    -- the icons in front of links, and their greyed copies for finished
    -- steps (StyleCheckRow swaps them)
    FGT.LINK_ICONS = FGT.LINK_ICONS or {}
    table.insert(FGT.LINK_ICONS, { FGT.QUEST_ICON, Icon(QUEST, true) })
    if DAILY ~= QUEST then table.insert(FGT.LINK_ICONS, { FGT.DAILY_ICON, Icon(DAILY, true) }) end
    -- A Gear Planner quest (GearLinks.lua), linked by its id: kept in FGT.QUESTS past the end of
    -- the list (key 100000 + id), so the name scan above never sees it but the tooltip, chat and
    -- Wowhead handlers below work as for any quest.
    function FGT.QuestTag(id, label)
        local key = 100000 + id
        if not FGT.QUESTS[key] then
            local q = FGT.GearCatalog and FGT.GearCatalog.LinkQuest and FGT.GearCatalog.LinkQuest(id)
            local giver = q and q.start and FGT.NpcById(q.start)
            FGT.QUESTS[key] = { label, { id }, start = q and q.start, startName = giver and giver.name or nil }
        end
        return FGT.QUEST_ICON .. "|cff" .. YELLOW .. "|Hfgtquest:" .. key .. "|h" .. label .. "|h|r"
    end
    local order
    function FGT.LinkQuests(text)
        if not text:find("'", 1, true) then return text end
        if not order then
            order = {}
            for key, q in ipairs(FGT.QUESTS or {}) do table.insert(order, { "'" .. q[1] .. "'", key, q[1] }) end
            table.sort(order, function(a, b) return #a[1] > #b[1] end) -- longest first
        end
        for _, e in ipairs(order) do
            local s, e2 = text:find(e[1], 1, true)
            if s and not text:sub(1, s - 1):find("|H[^|]*|h[^|]*$") then
                local daily = FGT.QUESTS[e[2]].daily -- blue, like the game's daily quests (Karl)
                text = text:sub(1, s - 1) .. (daily and FGT.DAILY_ICON or FGT.QUEST_ICON)
                    .. "|cff" .. (daily and DAILY_BLUE or YELLOW) .. "|Hfgtquest:" .. e[2] .. "|h"
                    .. e[3] .. "|h|r" .. text:sub(e2 + 1)
            end
        end
        return text
    end

    -- "Turned in", "In your quest log" or "Picked up" for one character
    local function Status(c, ids, isMe)
        for _, id in ipairs(ids) do
            if c.quests and c.quests[id] then return "Turned in", 0.35, 0.85, 0.35 end
        end
        if isMe then
            local want = {}
            for _, id in ipairs(ids) do want[id] = true end
            if next(FGT.QuestsInLog(want)) then return "In your quest log", 1, 0.95, 0.23 end
        end
        for _, id in ipairs(ids) do
            if c.questsTaken and c.questsTaken[id] then return "Picked up", 1, 0.82, 0.4 end
        end
    end

    function FGT.ShowQuestTip(owner, key)
        local q = FGT.QUESTS and FGT.QUESTS[key]
        if not q then return end
        GameTooltip:SetOwner(owner, "ANCHOR_CURSOR")
        if q.daily then
            GameTooltip:AddLine(q[1], 0.36, 0.72, 1)
            GameTooltip:AddLine("Daily quest", 0.36, 0.72, 1)
        else
            GameTooltip:AddLine(q[1], 1, 0.95, 0.23)
        end
        if q.startName then
            -- where the giver stands: their zone, or the instance note
            local npc = q.start and FGT.NpcById and FGT.NpcById(q.start)
            local where = npc and ((npc.map and npc.zone and (" in " .. npc.zone))
                or (npc.where and (" (" .. npc.where:gsub("^%u", string.lower) .. ")"))) or ""
            GameTooltip:AddLine("Starts with " .. q.startName .. where, C.TEXT[1], C.TEXT[2], C.TEXT[3], true)
        end
        if q.startItem then -- "This Item Begins a Quest"
            GameTooltip:AddLine("Starts with: |cfff0dcb0" .. q.startItem[2] .. "|r", C.TEXT[1], C.TEXT[2], C.TEXT[3], true)
        end
        GameTooltip:AddLine(" ")
        if q.perClass then
            GameTooltip:AddLine("Quest varies by class.", C.INK2[1], C.INK2[2], C.INK2[3], true)
        else
            -- your characters, most recently played first
            local list, me = {}, CharKey()
            for k, c in pairs(Roster()) do table.insert(list, { k = k, c = c }) end
            table.sort(list, function(a, b) return (a.c.lastSeen or 0) > (b.c.lastSeen or 0) end)
            local shown = 0
            for _, e in ipairs(list) do
                local label, r, g, b = Status(e.c, q[2], e.k == me)
                if label and shown < 6 then
                    shown = shown + 1
                    local cc = RAID_CLASS_COLORS and e.c.class and RAID_CLASS_COLORS[e.c.class]
                    GameTooltip:AddDoubleLine(e.c.name or e.k, label,
                        cc and cc.r or C.TEXT[1], cc and cc.g or C.TEXT[2], cc and cc.b or C.TEXT[3], r, g, b)
                end
            end
            if shown == 0 then
                GameTooltip:AddLine("Not started on tracked characters.", C.INK2[1], C.INK2[2], C.INK2[3], true)
            end
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Shift-click: link in chat", C.GOLD2[1], C.GOLD2[2], C.GOLD2[3])
        GameTooltip:AddLine("Right-click: Wowhead", C.GOLD2[1], C.GOLD2[2], C.GOLD2[3])
        GameTooltip:Show()
    end

    function FGT.QuestChat(key)
        local q = FGT.QUESTS and FGT.QUESTS[key]
        if not q then return end
        if not (ChatEdit_InsertLink and ChatEdit_InsertLink(q[1])) and ChatFrame_OpenChat then
            ChatFrame_OpenChat(q[1])
        end
    end

    function FGT.QuestWowhead(key)
        local q = FGT.QUESTS and FGT.QUESTS[key]
        if not q then return end
        if q[2][1] then
            FGT.OpenWowheadCard("quest", q[2][1], q[1])
        else
            FGT.OpenWowheadCard("search", 0, q[1]) -- per-class quests: a search
        end
    end
end

-- Makes goal links inside a frame's text hoverable and clickable. While
-- the mouse is on a link, FGT.overLink is set so the step under it
-- doesn't tick (ToggleStep checks it).
function FGT.EnableGoalLinks(f)
    if not f.SetHyperlinksEnabled then return end -- very old clients: plain text
    f:SetHyperlinksEnabled(true)
    f:SetScript("OnHyperlinkEnter", function(self, link, text)
        -- an item name in a step (FGT.LinkItemName): the game's item tooltip
        local variantId = tonumber(link:match("^fgtvariants:(%d+)") or "")
        if variantId then
            FGT.overLink = "item"
            FGT.ShowVariantsTip(self, variantId, self.ruleEntry)
            return
        end
        local itemId = tonumber(link:match("^item:(%d+)") or "")
        if itemId then
            FGT.overLink = "item"
            local name = type(text) == "string" and text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1") or nil
            FGT.ShowItemTip(self, itemId, self.ruleEntry, name, nil, nil, nil, link:find("^item:%d+:") and link or nil)
            return
        end
        local mapNpc = link:match("^fgtentrance:([%w_:]+)$")
        mapNpc = mapNpc and (mapNpc:find(":", 1, true) and mapNpc or ("dungeon:" .. mapNpc)) or tonumber(link:match("^fgtmap:(%d+)") or "")
        if mapNpc then
            FGT.overLink = "map" -- Maplet.lua's "show on map" after a step that names someone
            if FGT.ShowMapLinkTip then FGT.ShowMapLinkTip(self, mapNpc) end
            return
        end
        local npcId = tonumber(link:match("^fgtnpc:(%d+)") or "")
        if npcId then
            FGT.overLink = "npc"
            FGT.ShowNpcTip(self, npcId)
            return
        end
        local questKey = tonumber(link:match("^fgtquest:(%d+)") or "")
        if questKey then
            FGT.overLink = "quest"
            FGT.ShowQuestTip(self, questKey)
            return
        end
        local spellId = tonumber(link:match("^fgtspell:(%d+)") or "")
        if spellId then
            FGT.overLink = "spell"
            FGT.ShowSpellTip(self, spellId)
            return
        end
        local needsKey = link:match("^fgtneeds:(.+)$")
        if needsKey then
            local tip = FGT.needsTips[needsKey]
            if tip then
                FGT.overLink = "needs"
                GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
                GameTooltip:AddLine(tip.title, 1, 0.35, 0.29)
                for _, line in ipairs(tip.lines) do GameTooltip:AddLine(line, C.INK2[1], C.INK2[2], C.INK2[3], true) end
                GameTooltip:Show()
            end
            return
        end
        local buyId = tonumber(link:match("^fgtbuy:(%d+)") or "")
        if buyId then
            FGT.overLink = "buy"
            FGT.ShowBuyTip(self, buyId, tonumber(link:match("^fgtbuy:%d+:(%d+)") or ""))
            return
        end
        local id = link:match("^fgtgoal:(.+)")
        local goal = id and FGT.GoalById(id)
        if not goal then return end
        FGT.overLink = id
        GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
        local A = FGT.GOAL_RGB -- the ticker paints the link's moving gradient on it
        GameTooltip:AddLine(goal.name, A[1], A[2], A[3])
        GameTooltip:AddLine(IsActive(goal) and "Click to open" or "Click to add",
            C.INK2[1], C.INK2[2], C.INK2[3])
        GameTooltip:Show()
        FGT.tipShine = { owner = self, name = goal.name }
    end)
    f:SetScript("OnHyperlinkLeave", function(self)
        FGT.overLink = nil
        GameTooltip:Hide()
        -- back on the rest of a step row: its own tooltip again
        local enter = self.GetScript and self:GetScript("OnEnter")
        if enter and self:IsMouseOver() then enter(self) end
    end)
    f:SetScript("OnHyperlinkClick", function(self, link, text, button)
        GameTooltip:Hide()
        local buyId = tonumber(link:match("^fgtbuy:(%d+)") or "")
        if buyId then
            FGT.BuyClick(buyId, tonumber(link:match("^fgtbuy:%d+:(%d+)") or ""))
            return
        end
        if link:find("^fgtneeds:") then return end
        local mapNpc = link:match("^fgtentrance:([%w_:]+)$")
        mapNpc = mapNpc and (mapNpc:find(":", 1, true) and mapNpc or ("dungeon:" .. mapNpc)) or tonumber(link:match("^fgtmap:(%d+)") or "")
        if mapNpc then
            -- (the link may carry the step's own starting zoom: fgtmap:<npc>:<percent>)
            if FGT.MapLinkClick then FGT.MapLinkClick(mapNpc, tonumber(link:match("^fgtmap:%d+:(%d+)") or "")) end
            return
        end
        local npcId = tonumber(link:match("^fgtnpc:(%d+)") or "")
        if npcId then
            local n = FGT.NpcById(npcId)
            if button == "RightButton" then
                -- (object = true: a clickable thing on the ground, Wowhead's object page)
                FGT.OpenWowheadCard(n and n.object and "object" or "npc", npcId, n and n.name or text, nil, n)
                return
            elseif IsShiftKeyDown() then
                FGT.ShowNpcOnMap(npcId)
                return
            end
        end
        local questKey = tonumber(link:match("^fgtquest:(%d+)") or "")
        if questKey then
            if button == "RightButton" then
                FGT.QuestWowhead(questKey)
                return
            elseif IsShiftKeyDown() then
                FGT.QuestChat(questKey)
                return
            end
        end
        local spellId = tonumber(link:match("^fgtspell:(%d+)") or "")
        if spellId then
            if button == "RightButton" then
                FGT.OpenWowheadCard("spell", spellId, text)
                return
            elseif IsShiftKeyDown() then
                FGT.SpellChat(spellId)
                return
            end
        end
        -- a plain click on an NPC, quest, enchant or item name ticks the step (below)
        local tick = (npcId or questKey or spellId) and true
        -- a mount type: right-click and shift-click use its first color
        local itemId = tonumber(link:match("^item:(%d+)") or link:match("^fgtvariants:(%d+)") or "")
        if itemId then
            if button == "RightButton" and link:find("^fgtvariants:") then
                FGT.OpenVariantsWowhead(itemId)
            elseif button == "RightButton" then
                FGT.OpenWowheadCard("item", itemId, text)
            elseif IsShiftKeyDown() then
                FGT.InsertItemLink(itemId)
            elseif FGT.PreviewItemClick(itemId, button, link:find("^fgtvariants:") and FGT.variants and FGT.variants[itemId] and FGT.variants[itemId].items) then
                return
            else
                tick = true
            end
        end
        if tick then
            -- like the rest of the row: the link makes a big part of it
            local click = self.GetScript and self:GetScript("OnClick")
            if click then
                local was = FGT.overLink
                FGT.overLink = nil
                click(self, "LeftButton")
                FGT.overLink = was
            end
            return
        end
        local id = link:match("^fgtgoal:(.+)")
        if id and FGT.OpenLinkCard then FGT.OpenLinkCard(id) end
    end)
end

-- Role-based typography. Keep the original nominal size so repeated
-- switches never accumulate scaling; pooled and lazily built widgets
-- use the same path. Weak keys let discarded widgets leave the registry.
FGT.fontWidgets = setmetatable({}, { __mode = "k" })
FGT.TYPE_STYLES = {
    serif = { body = FONT, title = FONT, bodyScale = 1, titleScale = 1 },
}
FGT.activeTypeStyle = "serif" -- internal profile; no player font preference
function FGT.ApplyWidgetFont(widget, spec)
    local style = FGT.TYPE_STYLES[FGT.activeTypeStyle] or FGT.TYPE_STYLES.serif
    local size = spec.size * style[spec.role .. "Scale"]
    if not widget:SetFont(style[spec.role], size, spec.flags) then
        -- A missing/new font must not leave the widget unreadable.
        size = spec.size
        if not widget:SetFont(FGT.TYPE_STYLES.serif[spec.role], size, spec.flags) then
            widget:SetFont(FONT, size, spec.flags)
        end
    end
    -- Preserve the old wrapped-line advance even when headings grow.
    -- (a number is the widget's own multiple: goal steps' FGT.STEP_LINE_HEIGHT)
    if spec.lineHeight then
        local multiple = type(spec.lineHeight) == "number" and spec.lineHeight or FGT.LINE_HEIGHT
        widget:SetSpacing(math.max(0, spec.size + math.floor(spec.size * (multiple - 1) + 0.5) - size))
    end
end
function FGT.RegisterFont(widget, role, size, flags, lineHeight)
    local spec = { role = role, size = size, flags = flags or "", lineHeight = lineHeight }
    FGT.fontWidgets[widget] = spec
    FGT.ApplyWidgetFont(widget, spec)
end
function FGT.ApplyTypeStyle(skipLayout)
    for widget, spec in pairs(FGT.fontWidgets) do FGT.ApplyWidgetFont(widget, spec) end
    if not skipLayout and FGT.LayoutTypeStyle then FGT.LayoutTypeStyle() end
end

local function NewFontString(parent, size, flags, r, g, b)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    FGT.RegisterFont(fs, "body", size, flags, true)
    fs:SetTextColor(r or C.TEXT[1], g or C.TEXT[2], b or C.TEXT[3])
    fs:SetJustifyH("LEFT")
    return fs
end

-- Warcraft heading in gold with a dark drop shadow. Titles keep their
-- own role and size, using the same font face as the body text.
local function NewTitleString(parent, size)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    FGT.RegisterFont(fs, "title", size, "", true)
    fs:SetTextColor(C.TITLE[1], C.TITLE[2], C.TITLE[3])
    fs:SetShadowColor(0.2, 0.14, 0.02, 1)
    fs:SetShadowOffset(1, -1)
    fs:SetJustifyH("LEFT")
    return fs
end

-- Flat fill + 1px outline in one call (rows, buttons, chips).
local function Skin(frame, bg, line)
    frame:SetBackdrop(line and BACKDROP_LINED or BACKDROP_SOLID)
    frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
    if line then
        frame:SetBackdropBorderColor(line[1], line[2], line[3], line[4] or 1)
    end
end

-- A small outlined label pill, like the site's .chips.
local function NewChip(parent, size)
    local chip = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    Skin(chip, { 0.03, 0.03, 0.03, 0.9 }, { 0.26, 0.24, 0.20, 1 })
    chip.text = NewFontString(chip, size or 9, "", C.INK2[1], C.INK2[2], C.INK2[3])
    chip.text:SetPoint("CENTER", 0, 0)
    function chip:SetLabel(text, c)
        self.text:SetText(text)
        if c then self.text:SetTextColor(c[1], c[2], c[3]) end
        self:SetSize(math.ceil(self.text:GetStringWidth()) + 12, (size or 9) + 7)
    end
    return chip
end

-- Horizontal gold line that fades to transparent toward the right (the
-- masthead underline). Uses the ColorMixin SetGradient both Era 1.15
-- and Forever support; a flat line is the fallback.
local function NewFadeLine(parent)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetTexture(SOLID)
    t:SetHeight(1)
    -- (remembered like ApplyHGradient's, so the wizard can grey it)
    t.fgtGdir, t.fgtG1, t.fgtG2, t.fgtGa1, t.fgtGa2 = "H", C.GOLD2, C.GOLD2, 1, 0
    local ok = CreateColor and pcall(t.SetGradient, t, "HORIZONTAL",
        CreateColor(C.GOLD2[1], C.GOLD2[2], C.GOLD2[3], 1),
        CreateColor(C.GOLD2[1], C.GOLD2[2], C.GOLD2[3], 0))
    if not ok then
        t:SetVertexColor(C.GOLD2[1], C.GOLD2[2], C.GOLD2[3], 0.6)
    end
    return t
end

-- ============================================================
-- Etched look: dark vertical gradients + WoW's own tooltip border
-- ============================================================
-- Styles are { top, bottom, edge } colors. The border is the game's
-- "UI-Tooltip-Border" (the thin bevelled frame Blizzard uses on
-- tooltips) tinted per style, so everything reads as part of the game.
local ETCH_EDGE = "Interface\\Tooltips\\UI-Tooltip-Border"

local STYLE = {
    window   = { top = { 0.105, 0.095, 0.080 }, bottom = { 0.016, 0.016, 0.016 }, edge = { 0.78, 0.61, 0.10, 1 } },
    panel    = { top = { 0.060, 0.057, 0.052 }, bottom = { 0.022, 0.022, 0.022 }, edge = { 0.33, 0.29, 0.20, 1 } },
    row      = { top = { 0.150, 0.142, 0.130 }, bottom = { 0.050, 0.048, 0.045 }, edge = { 0.28, 0.26, 0.22, 1 } },
    rowHover = { top = { 0.225, 0.205, 0.170 }, bottom = { 0.085, 0.078, 0.065 }, edge = { 0.55, 0.47, 0.30, 1 } },
    rowSel   = { top = { 0.380, 0.290, 0.060 }, bottom = { 0.110, 0.080, 0.015 }, edge = { 1.00, 0.82, 0.00, 1 } },
    goldHover = { top = { 0.470, 0.365, 0.085 }, bottom = { 0.155, 0.115, 0.025 }, edge = { 1.00, 0.89, 0.30, 1 } },
    button   = { top = { 0.240, 0.225, 0.200 }, bottom = { 0.080, 0.075, 0.068 }, edge = { 0.42, 0.37, 0.26, 1 } },
    btnHover = { top = { 0.330, 0.300, 0.240 }, bottom = { 0.120, 0.110, 0.090 }, edge = { 0.85, 0.68, 0.20, 1 } },
    danger   = { top = { 0.420, 0.110, 0.090 }, bottom = { 0.140, 0.030, 0.030 }, edge = { 0.62, 0.22, 0.16, 1 } },
    dangerHv = { top = { 0.540, 0.150, 0.120 }, bottom = { 0.190, 0.045, 0.040 }, edge = { 0.90, 0.35, 0.25, 1 } },
    forever  = { top = { 0.040, 0.120, 0.200 }, bottom = { 0.015, 0.040, 0.075 }, edge = { 0.09, 0.36, 0.55, 1 } },
    -- finished goals and parts in the Library ("Complete" button)
    done     = { top = { 0.130, 0.300, 0.080 }, bottom = { 0.040, 0.110, 0.030 }, edge = { 0.31, 0.75, 0.23, 1 } },
    -- Completed Library cards sit back; the button and icon check stay bright.
    doneCard = { top = { 0.055, 0.052, 0.048 }, bottom = { 0.018, 0.017, 0.016 }, edge = { 0.16, 0.15, 0.13, 1 } },
    fDoneCard = { top = { 0.018, 0.040, 0.065 }, bottom = { 0.008, 0.016, 0.028 }, edge = { 0.08, 0.18, 0.29, 1 } },
    -- Settings choices you won't hear (game sound or that channel off)
    muted    = { top = { 0.120, 0.118, 0.115 }, bottom = { 0.050, 0.050, 0.050 }, edge = { 0.24, 0.24, 0.23, 1 } },
    mutedSel = { top = { 0.190, 0.180, 0.160 }, bottom = { 0.070, 0.066, 0.060 }, edge = { 0.52, 0.46, 0.32, 1 } },
    -- Blue twins of row / rowHover / rowSel for things new in Forever.
    fRow     = { top = { 0.060, 0.110, 0.180 }, bottom = { 0.020, 0.036, 0.062 }, edge = { 0.09, 0.36, 0.55, 1 } },
    fHover   = { top = { 0.085, 0.160, 0.260 }, bottom = { 0.030, 0.058, 0.095 }, edge = { 0.25, 0.55, 1.00, 1 } },
    fSel     = { top = { 0.070, 0.240, 0.460 }, bottom = { 0.015, 0.075, 0.170 }, edge = { 0.55, 0.78, 1.00, 1 } },
    -- an open group row on a Forever goal: darker than fSel, so it reads as
    -- open without outshining the title (Karl)
    fOpen    = { top = { 0.045, 0.135, 0.260 }, bottom = { 0.012, 0.042, 0.095 }, edge = { 0.40, 0.66, 1.00, 1 } },
}
-- Which blue twin replaces each gold state.
STYLE.foreverTwin = { [STYLE.doneCard] = STYLE.fDoneCard, [STYLE.row] = STYLE.fRow, [STYLE.rowHover] = STYLE.fHover, [STYLE.rowSel] = STYLE.fSel,
    [STYLE.panel] = STYLE.fRow, [STYLE.button] = STYLE.fRow, [STYLE.btnHover] = STYLE.fHover }

-- Vertical gradient on a texture (top color -> bottom color). SetGradient
-- takes (min = bottom, max = top). Falls back to a flat midpoint color.
-- (each gradient remembers what it was given, as plain fields with no new
-- table per call, so the wizard can grey it and put it back: W.Grey)
-- SetGradient reads its two colour objects at once, so two are reused for every call instead of
-- making a fresh pair each time: a colour object copies the game's whole colour mixin (about 1 KB),
-- and the border comets and banner lights redraw gradients every frame, which made megabytes of
-- garbage a second while the tracker was open (/goals gcprobe, 2026-10-13).
local gradLow, gradHigh
local function GradientColors(lo, loA, hi, hiA)
    if not CreateColor then return nil end
    if not gradLow then
        local low, high = CreateColor(0, 0, 0, 1), CreateColor(0, 0, 0, 1)
        if not (low and high) then return nil end
        gradLow, gradHigh = low, high
    end
    gradLow.r, gradLow.g, gradLow.b, gradLow.a = lo[1], lo[2], lo[3], loA or 1
    gradHigh.r, gradHigh.g, gradHigh.b, gradHigh.a = hi[1], hi[2], hi[3], hiA or 1
    return gradLow, gradHigh
end
local function ApplyVGradient(tex, top, bottom, topA, bottomA)
    tex.fgtGdir, tex.fgtG1, tex.fgtG2, tex.fgtGa1, tex.fgtGa2 = "V", top, bottom, topA, bottomA
    local lo, hi = GradientColors(bottom, bottomA, top, topA)
    local ok = lo and pcall(tex.SetGradient, tex, "VERTICAL", lo, hi)
    if not ok then
        tex:SetVertexColor((top[1] + bottom[1]) / 2, (top[2] + bottom[2]) / 2,
            (top[3] + bottom[3]) / 2, ((topA or 1) + (bottomA or 1)) / 2)
    end
end

-- Horizontal gradient (left color -> right color).
local function ApplyHGradient(tex, left, right, leftA, rightA)
    tex.fgtGdir, tex.fgtG1, tex.fgtG2, tex.fgtGa1, tex.fgtGa2 = "H", left, right, leftA, rightA
    local lo, hi = GradientColors(left, leftA, right, rightA)
    local ok = lo and pcall(tex.SetGradient, tex, "HORIZONTAL", lo, hi)
    if not ok then
        tex:SetVertexColor(right[1], right[2], right[3], ((leftA or 1) + (rightA or 1)) / 2)
    end
end

-- Turns any BackdropTemplate frame into an etched, gradient tile.
-- Re-call frame:SetEtch(style) to switch states (hover, selected...).
local function Etch(frame, style, edgeSize)
    edgeSize = edgeSize or 12
    local inset = math.floor(edgeSize / 4)
    frame.etchInset = inset
    frame:SetBackdrop({ edgeFile = ETCH_EDGE, edgeSize = edgeSize,
        insets = { left = inset, right = inset, top = inset, bottom = inset } })

    frame.etchBg = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
    frame.etchBg:SetTexture(SOLID)
    frame.etchBg:SetPoint("TOPLEFT", inset, -inset)
    frame.etchBg:SetPoint("BOTTOMRIGHT", -inset, inset)

    -- 1px inner top sheen, the "bevel" catching light.
    frame.etchHi = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
    frame.etchHi:SetTexture(SOLID)
    frame.etchHi:SetHeight(1)
    frame.etchHi:SetPoint("TOPLEFT", inset, -inset)
    frame.etchHi:SetPoint("TOPRIGHT", -inset, -inset)
    frame.etchHi:SetVertexColor(1, 0.92, 0.70, 0.07)

    function frame:SetEtch(st)
        -- Things new in Forever wear blue instead of gold in every state.
        if self.foreverNew then st = (self.twin and self.twin[st]) or STYLE.foreverTwin[st] or st end
        ApplyVGradient(self.etchBg, st.top, st.bottom)
        if self.groupFade then
            local selected = st == STYLE.rowSel or st == STYLE.fOpen
            self.etchBg:SetShown(selected)
            local span = math.max(1, self:GetWidth() - 4)
            for i, tex in ipairs(self.groupFade) do
                local p = (i - 0.5) / #self.groupFade
                local alpha = 1 - 0.50 * p * p * (3 - 2 * p)
                tex:ClearAllPoints()
                tex:SetPoint("TOPLEFT", self, "TOPLEFT", 2 + span * (i - 1) / #self.groupFade, -2)
                tex:SetSize(span / #self.groupFade, math.max(1, self:GetHeight() - 4))
                ApplyVGradient(tex, st.top, st.bottom, alpha, alpha)
                tex:SetShown(not selected)
            end
        end
        self:SetBackdropBorderColor(st.edge[1], st.edge[2], st.edge[3], st.edge[4] or 1)
        if self.factionWatermark then
            if self.foreverNew then
                self.factionWatermark:SetVertexColor(0.38, 0.55, 0.76, 0.14)
            elseif st == STYLE.rowSel then
                self.factionWatermark:SetVertexColor(0.65, 0.51, 0.28, 0.14)
            else
                self.factionWatermark:SetVertexColor(0.58, 0.53, 0.44, 0.14)
            end
        end
    end
    frame:SetEtch(style)
end

-- Soft monochrome faction artwork cropped into the upper-right corner.
-- White alpha cutouts share one tint and fade across both factions.
-- (layer: the frame that draws it, when not the card itself: My Goals cards
-- draw it in their clipped text layer, so it wipes away with the text)
function FGT.AddFactionCardEtch(row, faction, layer)
    if faction ~= "Alliance" and faction ~= "Horde" then return end
    local path = "Interface\\AddOns\\" .. ADDON .. "\\Media\\faction-soft-" .. string.lower(faction)
    local tex = (layer or row):CreateTexture(nil, "ARTWORK", nil, -4)
    tex:SetTexture(path)
    -- Sample an enlarged 98x103 emblem inside the card's etched rim.
    -- Crop the top/right without painting over the border.
    tex:SetSize(73, 66)
    tex:SetTexCoord(0, 73 / 98, 20 / 103, 86 / 103)
    tex:SetPoint("TOPRIGHT", row, "TOPRIGHT", -3, -3)
    tex:SetVertexColor(0.58, 0.53, 0.44, 0.14)
    row.factionWatermark = tex
    row.factionEtch = {tex}
end

-- Embossed divider (Karl, 2026-10-07): a 1px dark shadow line over a 1px
-- bronze highlight, like the panel borders, so it reads as carved into the
-- panel rather than drawn on it. Bronze, not gold: gold lines compete with
-- the progress bars. Fades in on the left and out to the right. A frame
-- (2px tall) so it can be placed, shown and hidden like a texture.
function FGT.NewEmbossLine(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(2)
    -- shadow, then the brown of the panels' bottom edge (sampled from a
    -- screenshot: about 42, 36, 25), a hair brighter to read mid-panel
    local LINES = { { 0, 0, 0, 0.75 }, { 0.19, 0.16, 0.11, 0.55 } } -- quiet: a groove, not a line (Karl)
    for i, c in ipairs(LINES) do
        local col = { c[1], c[2], c[3] }
        local l, m, r = f:CreateTexture(nil, "ARTWORK"), f:CreateTexture(nil, "ARTWORK"), f:CreateTexture(nil, "ARTWORK")
        for _, t in ipairs({ l, m, r }) do
            t:SetTexture(SOLID)
            t:SetHeight(1)
        end
        local y = -(i - 1)
        l:SetPoint("TOPLEFT", f, "TOPLEFT", 0, y)
        l:SetWidth(24)
        r:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, y)
        r:SetWidth(180)
        m:SetPoint("TOPLEFT", l, "TOPRIGHT")
        m:SetPoint("TOPRIGHT", r, "TOPLEFT")
        ApplyHGradient(l, col, col, 0, c[4])
        m:SetVertexColor(c[1], c[2], c[3], c[4])
        ApplyHGradient(r, col, col, c[4], 0)
    end
    return f
end

-- Subtle dirt texture over a window or panel fill (Karl, 2026-10-07):
-- Media/grime (512px, seamless) repeated at its real size inside the
-- etched border, above the fill and below everything else. alpha sets the
-- strength; offset (0-1) shifts where the tile starts, so panels next to
-- each other don't repeat in step. Only on the big surfaces: cards, rows,
-- buttons, tooltips and Forever blue stay flat.
do
    local GRIME = "Interface\\AddOns\\" .. ADDON .. "\\Media\\grime"
    local TILE = 512
    -- Strongest at the top, fading out downward (Karl: the texture lives
    -- mostly in the header and bleeds a little into the panels, leaving the
    -- lists clean): a body at full strength for `solid` px, then a strip
    -- whose vertex alpha runs to 0 over `fade` px (gradients ignore
    -- SetAlpha, lesson 14), then the rest at a faint floor: just enough
    -- grain to dither the panels' dark gradients, which otherwise show as
    -- bands (Karl). All three share one set of texture coordinates.
    local FLOOR = 0.07
    function FGT.AddGrime(frame, alpha, edgeSize, offset, solid, fade)
        local inset = math.floor((edgeSize or 12) / 4)
        solid, fade = solid or 0, fade or 140
        local body = frame:CreateTexture(nil, "BACKGROUND", nil, -5)
        local strip = frame:CreateTexture(nil, "BACKGROUND", nil, -5)
        local rest = frame:CreateTexture(nil, "BACKGROUND", nil, -5)
        for _, t in ipairs({ body, strip, rest }) do
            t:SetTexture(GRIME, "REPEAT", "REPEAT")
        end
        rest:SetPoint("TOPLEFT", strip, "BOTTOMLEFT")
        rest:SetPoint("BOTTOMRIGHT", -inset, inset)
        rest:SetVertexColor(1, 1, 1, FLOOR)
        body:SetPoint("TOPLEFT", inset, -inset)
        body:SetPoint("TOPRIGHT", -inset, -inset)
        strip:SetPoint("TOPLEFT", body, "BOTTOMLEFT")
        strip:SetPoint("TOPRIGHT", body, "BOTTOMRIGHT")
        body:SetVertexColor(1, 1, 1, alpha)
        ApplyVGradient(strip, { 1, 1, 1 }, { 1, 1, 1 }, alpha, FLOOR)
        offset = offset or 0
        local function Fit()
            local w, h = frame:GetWidth() - 2 * inset, frame:GetHeight() - 2 * inset
            if w <= 0 or h <= 0 then return end
            local s = math.min(solid, h)
            local f = math.max(1, math.min(fade, h - s))
            body:SetHeight(math.max(0.01, s))
            body:SetShown(s > 0)
            strip:SetHeight(f)
            local x0, x1, y0 = offset, offset + w / TILE, offset * 0.6
            body:SetTexCoord(x0, x1, y0, y0 + s / TILE)
            strip:SetTexCoord(x0, x1, y0 + s / TILE, y0 + (s + f) / TILE)
            rest:SetShown(h - s - f > 0)
            rest:SetTexCoord(x0, x1, y0 + (s + f) / TILE, y0 + h / TILE)
        end
        frame:HookScript("OnSizeChanged", Fit)
        Fit()
        frame.grime = body
        frame.grimeParts = {body, strip, rest}
        return body
    end
end

-- ============================================================
-- WoW Forever status
-- ============================================================
-- Every goal is written from Classic Era data. Whether it exists in
-- Warcraft Forever, and works the same, is only known once it shows up
-- in Wowhead's Forever database (items are hidden there until someone
-- loots one after launch). A goal's `forever` field says what we know:
--   nil          not confirmed yet (the default)
--   "listed"     in Forever's database, but the steps aren't checked
--   "confirmed"  checked: same steps in Forever
--   "new"        only exists in Forever (hidden on Classic Era)
--   "updated"    in Classic too, but Forever changed it (the Viper set's
--                new bonus): marked UPDATED on Forever, plain on Classic Era
-- Both wear the blue theme on Forever; only the word differs (NEW /
-- UPDATED). A goal's `foreverNote` says what's new; it shows in the blue
-- goal-page notice.
FGT.FOREVER_BUG = "Interface\\AddOns\\" .. ADDON .. "\\Media\\forever"
FGT.testNew = {} -- /goals testnew: preview the "new" look (not saved)

function FGT.ForeverStatus(goal)
    if FGT.testNew[goal.id] then return "new" end
    if goal.forever == "updated" then
        return FGT.isForever and "updated" or "confirmed"
    end
    return goal.forever or "unconfirmed"
end

-- "NEW" or "UPDATED" when a goal (or part) gets the blue Forever look,
-- otherwise nil.
function FGT.ForeverWord(goal)
    local s = FGT.ForeverStatus(goal)
    if s == "new" then return "NEW" end
    if s == "updated" then return "UPDATED" end
end

-- One line for tooltips (short) and the goal page notice, or nil when
-- there's nothing to say. Unconfirmed goals only matter on Forever.
function FGT.ForeverNote(goal, short)
    -- a gear set is the player's own plan: no Forever notice (Karl, 2026-12-03)
    if goal and goal.plannerOwner then return nil end
    local s = FGT.ForeverStatus(goal)
    if s == "new" or s == "updated" then
        return (not short and goal.foreverNote)
            or (s == "new" and "New in Forever." or "Updated in Forever.")
    end
    if not FGT.isForever then return nil end
    if s == "listed" then
        -- a goal can say what's unconfirmed about it (the PvP sets: the ranks)
        return (not short and goal.foreverNote)
            or (short and "Steps unconfirmed in Forever." or "Listed in Forever. Steps are based on Classic Era and unconfirmed.")
    elseif s == "unconfirmed" then
        -- a goal can say more (Tier 1 and 2: removed in Forever)
        return (not short and goal.foreverNote)
            or (short and "Unconfirmed in Forever." or "Unconfirmed in Forever. Steps are based on Classic Era.")
    end
end

-- The plain glow dot (gold section marks in the Library filters).
FGT.FOREVER_DOT = "Interface\\AddOns\\" .. ADDON .. "\\Media\\dot"
-- The mark for anything new or updated in Forever: the game's own glowing
-- blue diamond (the "new" pip on Edit Mode in the Game Menu, atlas
-- UI-HUD-MicroMenu-Communities-Icon-Notification; Karl, 2026-11-03). Read
-- by file ID from the game, nothing copied; Era and Forever both ship it
-- at the same spot on this 1024x512 sheet.
FGT.FOREVER_DIAMOND = { file = 4708813, l = 859 / 1024, r = 897 / 1024, t = 1 / 512, b = 39 / 512 }
-- Tinted from the game's cyan toward the light Forever blue of the NEW text
-- beside it (Karl, 2026-11-03: "maybe change the tint").
FGT.FOREVER_DIAMOND_TINT = { 156 / 255, 202 / 255, 1 }
-- Its glow takes about half the cell (the solid core is 18 of 38px), so it
-- draws 5px larger than the old dot's `size` (Karl: a little larger), with a
-- space before the word. Nudged down 3px to sit level with capital letters.
-- grey: the dimmed mark on finished goals' grey info line (Karl)
function FGT.ForeverDot(size, grey, offset)
    local t = FGT.FOREVER_DIAMOND_TINT
    local tint = grey and "125:125:120"
        or string.format("%d:%d:%d", t[1] * 255, t[2] * 255, t[3] * 255)
    size = size + 5
    return string.format("|T%d:%d:%d:0:%d:1024:512:859:897:1:39:%s|t ", FGT.FOREVER_DIAMOND.file, size, size, offset or -3, tint)
end
-- The same diamond on a texture (the folded rail's corner mark).
function FGT.SetForeverDiamond(tex)
    local d, t = FGT.FOREVER_DIAMOND, FGT.FOREVER_DIAMOND_TINT
    tex:SetTexture(d.file)
    tex:SetTexCoord(d.l, d.r, d.t, d.b)
    tex:SetVertexColor(t[1], t[2], t[3])
end

-- "<dot>NEW" (or UPDATED) in light Forever blue, after a name.
function FGT.NewTag(word)
    return FGT.ForeverDot(14) .. "|cff9ccaff" .. (word or "NEW") .. "|r"
end

function FGT.AddForeverPulse(frame, border)
    local glow = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    glow:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\shadow")
    glow:SetBlendMode("ADD")
    glow:SetVertexColor(0.25, 0.55, 1)
    glow:SetPoint("TOPLEFT", frame, "TOPLEFT", -8, 6)
    glow:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 8, -6)
    frame:SetScript("OnUpdate", function()
        local animated = FGT.Setting("celebrations") ~= "off"
        local pulse = animated and (0.5 - 0.5 * math.cos(GetTime() * 2 * math.pi / 5)) or 0
        glow:SetAlpha(0.09 + 0.05 * pulse)
        if border then
            frame:SetBackdropBorderColor(0.25 + 0.12 * pulse, 0.55 + 0.14 * pulse, 1, 0.75 + 0.2 * pulse)
        end
    end)
end

-- True when a goal is new or updated in Forever, or holds a part that is
-- (Epic Racial Mounts and its Skyborne mount). Drives the Library chip.
function FGT.HasForeverNew(goal)
    if FGT.ForeverWord(goal) then return true end
    for _, section in ipairs(goal.sections or {}) do
        if FGT.ForeverWord(section) then return true end
    end
    return false
end

-- Marks a tile (goal card, group header, Library row) as new or updated
-- in Forever: SetEtch then swaps its gold states for the blue twins.
-- Callers re-etch right after. Returns "NEW", "UPDATED" or nil.
function FGT.ApplyForeverLook(frame, goal)
    local word = FGT.ForeverWord(goal)
    frame.foreverNew = word and true or false
    if frame.bar and frame.bar.SetBlue then frame.bar:SetBlue(frame.foreverNew) end
    return word
end

-- The folded rail's diamond means "not looked at yet", as the game's own does
-- (Karl, 2026-11-03): a new or updated goal counts as seen once you've opened
-- it and moved on to another, so it keeps its diamond while it's open. The
-- NEW chips stay; they describe the goal. Saved: DB.foreverSeen[id].
function FGT.ForeverSeen(id)
    local db = ForeverGoalTrackerDB
    return db and db.foreverSeen and db.foreverSeen[id] and true or false
end
function FGT.MarkForeverSeen(id)
    local db = ForeverGoalTrackerDB
    local goal = id and db and FGT.GoalById(id)
    if not goal or not FGT.ForeverWord(goal) then return end
    db.foreverSeen = db.foreverSeen or {}
    db.foreverSeen[id] = true
end

-- A part's row (Library part row, goal page group row). A new part in an
-- older goal (the Skyborne mount) gets the blue look and its NEW tag; every
-- part of an all-new goal (Forever Raid Sets) gets the blue look without
-- the tag, since the goal already says NEW (Karl). Returns the tag word.
function FGT.ApplyPartLook(frame, part, goal)
    local word = FGT.ApplyForeverLook(frame, part)
    if not word and FGT.ForeverWord(goal) then
        frame.foreverNew = true
        if frame.bar and frame.bar.SetBlue then frame.bar:SetBlue(true) end
    end
    return word
end

-- ============================================================
-- Icons, loaded straight from the game's own Interface\Icons files
-- (names from Wowhead). A goal can list fallbacks; the first one the
-- client actually has wins, and the question mark is the last resort.
-- ============================================================
local function ResolveIcon(spec)
    if not spec then return nil end
    local list = type(spec) == "table" and spec or { spec }
    for _, name in ipairs(list) do
        if type(name) == "number" then return name end
        local path = name:find("\\", 1, true) and name or ("Interface\\Icons\\" .. name)
        if not GetFileIDFromPath or GetFileIDFromPath(path) then
            return path
        end
    end
    return "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- Square icon slot: black well, 1px quality-colored rim, cropped art
-- (the default icon edge is trimmed like Blizzard's action buttons).
local function NewIcon(parent, size)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    f:SetSize(size, size)
    Skin(f, { 0, 0, 0, 1 }, { 0, 0, 0, 1 })
    f.tex = f:CreateTexture(nil, "ARTWORK")
    f.tex:SetPoint("TOPLEFT", 1, -1)
    f.tex:SetPoint("BOTTOMRIGHT", -1, 1)
    f.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    -- soft inner shadow at the bottom of the icon
    f.shade = f:CreateTexture(nil, "OVERLAY")
    f.shade:SetTexture(SOLID)
    f.shade:SetPoint("BOTTOMLEFT", 1, 1)
    f.shade:SetPoint("BOTTOMRIGHT", -1, 1)
    f.shade:SetHeight(math.floor(size * 0.45))
    ApplyVGradient(f.shade, { 0, 0, 0 }, { 0, 0, 0 }, 0, 0.45)
    function f:SetIcon(spec, rim)
        local path = ResolveIcon(spec)
        if path then
            self.tex:SetTexture(path)
            self:Show()
        else
            self:Hide()
        end
        local c = rim or C.GOLD2
        self.rim = c -- (StyleCheckRow greys it on finished steps)
        self:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    end
    return f
end

-- Recessed progress track with a glossy vertical-gradient fill (the
-- XP-bar look): bright gold on top shading to deep amber, green once
-- the goal is complete. The text label sits under the bar's right end.
local function NewBar(parent, height)
    local bar = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    bar:SetHeight(height)
    Skin(bar, { 0.012, 0.012, 0.012, 1 }, { 0, 0, 0, 1 })

    -- faint lit lip along the bottom edge so the track looks carved in
    local lip = bar:CreateTexture(nil, "BORDER")
    bar.lip = lip
    lip:SetTexture(SOLID)
    lip:SetHeight(1)
    lip:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, 0)
    lip:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, 0)
    lip:SetVertexColor(1, 0.9, 0.6, 0.08)
    -- rounded corners, the fill clipped into them (Bars.lua; it also places the lip). Guarded: an
    -- error there stopped the whole addon loading in Era (2026-11-03), so it reports and moves on.
    FGT.Bars.Guard(FGT.Bars.Round, bar, height)

    -- Fill: deep amber on the left building to blazing gold at the tip.
    bar.fill = bar:CreateTexture(nil, "ARTWORK", nil, 1)
    bar.fill:SetTexture(SOLID)
    bar.fill:SetPoint("TOPLEFT", 1, -1)
    bar.fill:SetPoint("BOTTOMLEFT", 1, 1)

    -- Darkens the lower half so the fill reads as a rounded, lit bar.
    bar.shade = bar:CreateTexture(nil, "ARTWORK", nil, 2)
    bar.shade:SetTexture(SOLID)
    bar.shade:SetAllPoints(bar.fill)
    ApplyVGradient(bar.shade, { 0, 0, 0 }, { 0, 0, 0 }, 0, 0.45)

    -- 1px highlight along the top edge.
    bar.sheen = bar:CreateTexture(nil, "OVERLAY", nil, 1)
    bar.sheen:SetTexture(SOLID)
    bar.sheen:SetPoint("TOPLEFT", bar.fill, "TOPLEFT", 0, 0)
    bar.sheen:SetPoint("TOPRIGHT", bar.fill, "TOPRIGHT", 0, 0)
    bar.sheen:SetHeight(1)
    ApplyHGradient(bar.sheen, { 1, 0.9, 0.6 }, { 1, 1, 0.9 }, 0.05, 0.8)

    -- Hot tip: an additive glow inside the end of the fill, so the bar
    -- is brightest exactly where progress stops (never past it).
    bar.tip = bar:CreateTexture(nil, "OVERLAY", nil, 2)
    bar.tip:SetTexture(SOLID)
    bar.tip:SetBlendMode("ADD")
    bar.tip:SetPoint("TOPRIGHT", bar.fill, "TOPRIGHT", 0, 0)
    bar.tip:SetPoint("BOTTOMRIGHT", bar.fill, "BOTTOMRIGHT", 0, 0)
    -- (softer on the taller bars, where the light has more room: Karl, 2026-10-26)
    bar.softTipAlpha = height >= 13 and 0.5 or 0.75
    ApplyHGradient(bar.tip, { 1.00, 0.85, 0.40 }, { 1.00, 0.95, 0.70 }, 0, bar.softTipAlpha)

    bar.label = NewFontString(parent, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
    bar.label:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -4)
    bar.label:SetJustifyH("RIGHT")

    -- Fill and tip colors per look: { fill left, fill right, tip left, tip right }.
    local LOOKS = {
        done = { { 0.08, 0.32, 0.04 }, { 0.55, 1.00, 0.40 } },
        -- new in Forever: deep Forever blue building to light blue
        blue = { { 0.01, 0.12, 0.36 }, { 0.40, 0.70, 1.00 }, { 0.40, 0.70, 1.00 }, { 0.80, 0.92, 1.00 } },
        gold = { { 0.32, 0.18, 0.01 }, { 1.00, 0.86, 0.30 }, { 1.00, 0.85, 0.40 }, { 1.00, 0.95, 0.70 } },
        -- a finished step's segment while its goal is still open: a quieter, settled gold
        seal = { { 0.30, 0.20, 0.05 }, { 0.78, 0.60, 0.20 } },
    }
    local function Mix(a, b, p) return { a[1] + (b[1] - a[1]) * p, a[2] + (b[2] - a[2]) * p, a[3] + (b[3] - a[3]) * p } end

    -- Reaching 100% while you watch: the fill slides from gold (or blue)
    -- into green and the bright tip dims out, over 0.6 s, instead of both
    -- switching in one frame (Karl). Gradients ignore SetAlpha, so each
    -- frame redraws them (lesson 14).
    local FADE = 0.6
    local function FadeToDone(self, from)
        local f, d = LOOKS[from], LOOKS.done
        local tipAlpha = self.softTipAlpha or 0.75
        self.fading = 0
        self.fader = self.fader or CreateFrame("Frame", nil, self)
        self.fader:SetScript("OnUpdate", function(fr, elapsed)
            if self.look ~= "done" then -- dropped below 100% meanwhile
                self.fading = nil
                fr:SetScript("OnUpdate", nil)
                return
            end
            self.fading = self.fading + elapsed
            local p = math.min(1, self.fading / FADE)
            local e = 1 - (1 - p) ^ 2 -- ease out
            ApplyHGradient(self.fill, Mix(f[1], d[1], e), Mix(f[2], d[2], e))
            if f[3] then ApplyHGradient(self.tip, f[3], f[4], 0, tipAlpha * (1 - e)) end -- (settled gold has no tip)
            if p >= 1 then
                self.fading = nil
                self.tip:Hide()
                fr:SetScript("OnUpdate", nil)
            end
        end)
    end

    local spanLo, spanHi = { 0, 0, 0 }, { 0, 0, 0 } -- (reused: Render runs every frame of a glide)

    -- Draws the fill at a fraction (0..1). The green "complete" look
    -- only kicks in once the fill has actually arrived at 100%.
    function bar:Render(pct)
        local inner = math.max(0, self:GetWidth() - 2)
        local fillW = math.max(0.01, inner * pct)
        self.fill:SetWidth(fillW)
        local on = pct > 0.0005
        local complete = pct >= 0.9995
        self.fill:SetShown(on)
        self.shade:SetShown(on)
        self.sheen:SetShown(on and height >= 6 and not self.flatFill)
        -- the hot tip covers at most half the fill, so a short fill never turns one bright block
        self.tip:SetWidth(math.max(0.01, math.min(self.softTipWidth or math.max(24, height * 2), fillW * 0.5)))
        self.tip:SetShown(on and (not complete or self.fading ~= nil))
        -- held: a goal page segment (its goal turns green as one bar, not segment by segment), or
        -- the goal page bar while the segments melt into it (FGT.RefreshGoalBar)
        local held = self.span or self.holdGold
        local look = (complete and not held) and (self.sealed and "seal" or "done") or (self.blue and "blue" or "gold")
        if look ~= self.look then
            local from = self.look
            self.look = look
            local L = LOOKS[look]
            -- (from settled gold too: the goal page's segments merging into one bar, FGT.RefreshGoalBar)
            if look == "done" and (from == "gold" or from == "blue" or from == "seal") and self:IsVisible()
                and not self.instant and FGT.Setting("celebrations") ~= "off" then
                FadeToDone(self, from)
                self.tip:SetShown(LOOKS[from][3] ~= nil)
            else
                self.fading = nil
                if self.fader then self.fader:SetScript("OnUpdate", nil) end
                ApplyHGradient(self.fill, (look == "gold" and self.fillStart) or L[1], L[2])
                if L[3] then ApplyHGradient(self.tip, L[3], L[4], 0, self.softTipAlpha or 0.75) end
                if look == "done" or look == "seal" then self.tip:Hide() end
            end
        end
        -- The goal page's segments share one gradient across the whole bar (Karl, 2026-10-26,
        -- option B): each takes the colours of its own stretch of it, up to where its fill ends.
        if self.span and (look == "gold" or look == "blue") then
            local L, a, b = LOOKS[look], self.span[1], self.span[2]
            local e = a + (b - a) * pct
            for k = 1, 3 do
                spanLo[k] = L[1][k] + (L[2][k] - L[1][k]) * a
                spanHi[k] = L[1][k] + (L[2][k] - L[1][k]) * e
            end
            ApplyHGradient(self.fill, spanLo, spanHi)
        end
        FGT.Bars.Update(self, pct, complete)
    end

    -- The fill is drawn in pixels, so it re-fits whenever the bar's width
    -- changes (the Materials drawer sliding in); otherwise it holds its old
    -- width mid-slide and snaps at the end.
    bar:SetScript("OnSizeChanged", function(self)
        if self.cur and not self.fading then self:Render(self.cur) end
    end)

    -- Blue instead of gold, for goals and parts new in Forever.
    function bar:SetBlue(on)
        on = on and true or false
        if on ~= (self.blue or false) then
            self.blue = on
            if self.cur then self:Render(self.cur) end
        end
    end

    -- Glides toward the target: covers most of the gap quickly, then
    -- eases in (about half a second). Runs only while moving.
    local function Step(self, elapsed)
        local gap = self.target - self.cur
        if math.abs(gap) < 0.001 then
            self.cur = self.target
            self:SetScript("OnUpdate", nil)
            if self.celebrate and self.cur >= 0.9995 then FGT.BarShine(self) end
        else
            self.cur = self.cur + gap * math.min(1, elapsed * 9)
        end
        self:Render(self.cur)
    end

    function bar:SetProgress(done, total, customLabel)
        local pct = total > 0 and math.min(1, done / total) or 0
        self.label:SetText(customLabel or string.format("%d / %d  ·  %d%%", done, total, math.floor(pct * 100 + 0.5)))
        local from = self.target or self.cur
        self.target = pct
        if from and not self.instant then FGT.Bars.Gain(self, from, pct) end
        if self.shineL then -- a finished shine never lingers into a new glide
            self.shineL:Hide(); self.shineC:Hide(); self.shineR:Hide()
        end
        if self.instant or not self:IsVisible() then
            -- hidden bars (or pooled rows) jump straight there
            self.cur = (self.instant or self.cur ~= nil) and pct or 0
            self:Render(self.cur)
            if self.instant then self:SetScript("OnUpdate", nil) return end
        end
        self.cur = self.cur or 0
        if math.abs(self.target - self.cur) < 0.001 then
            self:Render(self.target) -- re-fit to the current width
        else
            self:SetScript("OnUpdate", Step)
        end
    end
    FGT.allBars = FGT.allBars or {}
    table.insert(FGT.allBars, bar) -- for the idle glint below
    FGT.Bars.Attach(bar, height) -- the bright tip, its pulse and the earned trail (Bars.lua)
    FGT.Bars.Guard(FGT.Bars.Clip, bar) -- the track and every layer of the fill keep inside the rounded corners
    return bar
end

-- Idle glint: every few seconds a faint light travels along the filled
-- part of each visible progress bar and ends at its tip, which flares
-- (Bars.lua), top to bottom as a gentle wave.
-- It stays inside the fill (a clip frame on it), skips empty and
-- finished bars, and only plays with Celebrations on Full. Its own
-- driver, so it never takes over a bar's glide or 100% shine.
do
    local EVERY, SWEEP, WAVE = 4.5, 2.4, 0.08 -- seconds between, one slow sweep, delay per bar
    local LIGHT = { 1.00, 0.96, 0.80 }
    local active = {}
    local wait = 1.5
    local function Glint(bar)
        if bar.glint then return bar.glint end
        local clip = CreateFrame("Frame", nil, bar)
        clip:SetPoint("TOPLEFT", bar.fill, "TOPLEFT", 0, 0)
        clip:SetPoint("BOTTOMRIGHT", bar.fill, "BOTTOMRIGHT", 0, 0)
        if clip.SetClipsChildren then pcall(clip.SetClipsChildren, clip, true) end
        local g = { clip = clip }
        g.l = clip:CreateTexture(nil, "OVERLAY")
        g.r = clip:CreateTexture(nil, "OVERLAY")
        for _, t in ipairs({ g.l, g.r }) do
            t:SetTexture(SOLID)
            t:SetBlendMode("ADD")
            t:SetVertexColor(0, 0, 0, 0) -- new textures start white and shown:
            t:Hide()                     -- keep them dark until the sweep draws them
            t:SetPoint("TOP", clip, "TOP", 0, 0)
            t:SetPoint("BOTTOM", clip, "BOTTOM", 0, 0)
        end
        g.r:SetPoint("LEFT", g.l, "RIGHT", 0, 0)
        FGT.Bars.Guard(FGT.Bars.Clip, bar, clip) -- (and inside the bar's rounded ends)
        bar.glint = g
        return g
    end
    local driver = CreateFrame("Frame")
    driver:SetScript("OnUpdate", function(_, elapsed)
        wait = wait - elapsed
        if wait <= 0 then
            wait = EVERY
            if FGT.Setting and FGT.Setting("celebrations") == "full" then
                local list = {}
                for _, bar in ipairs(FGT.allBars or {}) do
                    -- a goal page segment (bar.glintGroup) joins one sweep along its whole bar,
                    -- light or not; finished steps shine too, in the bar's one gold
                    local grp = bar.glintGroup
                    if bar:IsVisible() and bar.fill:IsShown() and bar.look ~= "done" and bar.look ~= "seal"
                        and (grp or not bar.noLight) and (bar.cur or 0) > 0.02 then
                        table.insert(list, bar)
                        if grp then grp.glintSpan = 0 end
                    end
                end
                table.sort(list, function(a, b) return (a:GetTop() or 0) > (b:GetTop() or 0) end)
                -- one delay per bar, or per segmented bar; each segment's place along it
                local i, seen = 0, nil
                for _, bar in ipairs(list) do
                    local grp = bar.glintGroup
                    if not grp or grp ~= seen then i = i + 1 end
                    seen = grp
                    active[bar] = -(i - 1) * WAVE
                    if grp then
                        bar.glintOff = (bar.fill:GetLeft() or 0) - (grp:GetLeft() or 0)
                        grp.glintSpan = math.max(grp.glintSpan, bar.glintOff + bar.fill:GetWidth())
                    end
                end
            end
        end
        for bar, t in pairs(active) do
            t = t + elapsed
            active[bar] = t
            local g = Glint(bar)
            if t >= 0 then
                local p = t / SWEEP
                local fw = bar.fill:GetWidth()
                if p >= 1 or not bar:IsVisible() then
                    g.l:Hide(); g.r:Hide()
                    active[bar] = nil
                    if p >= 1 then FGT.Bars.Flare(bar) end -- the light arrives at the tip
                else
                    -- a wide, soft band gliding at an even pace toward the tip, where it ends
                    -- and the tip flares (one light per bar: Karl, 2026-10-26)
                    local half = math.max(8, math.min(70, fw * 0.35))
                    local x = -2 * half + (fw + half) * p
                    local grp = bar.glintGroup
                    if grp then -- the band crosses the whole segmented bar; each segment shows its part
                        local span = grp.glintSpan or fw
                        half = math.max(8, math.min(90, span * 0.2))
                        x = -2 * half + (span + half) * p - (bar.glintOff or 0)
                    end
                    local a = 0.22 * math.min(1, p / 0.2) * math.min(1, (1 - p) / 0.15)
                    if bar.brightTip then a = a * 1.4 end -- (the goal page bar: a clearer shine, Karl 2026-10-26)
                    g.l:SetWidth(half)
                    g.r:SetWidth(half)
                    g.l:ClearAllPoints()
                    g.l:SetPoint("TOP", g.clip, "TOP", 0, 0)
                    g.l:SetPoint("BOTTOM", g.clip, "BOTTOM", 0, 0)
                    g.l:SetPoint("LEFT", g.clip, "LEFT", x, 0)
                    ApplyHGradient(g.l, LIGHT, LIGHT, 0, a)
                    ApplyHGradient(g.r, LIGHT, LIGHT, a, 0)
                    g.l:Show(); g.r:Show()
                end
            end
        end
    end)
end

-- ============================================================
-- Completion celebration
-- ============================================================
-- Plays once, at the moment something turns complete while you're
-- looking at it: a group row, a goal card, a Tier 3 piece, a step's
-- checkbox, the goal's progress bar. FGT.doneSeen remembers what each
-- one looked like last time it was drawn, so opening a goal that's
-- already finished stays quiet. Lives on FGT to stay clear of the
-- main chunk's local limit.
FGT.doneSeen = {}

function FGT.CheckCelebration(row, key, complete, play)
    if FGT.Popout and FGT.Popout.open and not row.popoutView and row.guideIdentity
        and row.guideIdentity:sub(1, #FGT.Popout.goalId + 1) == FGT.Popout.goalId .. "|" then return end
    local was = FGT.doneSeen[key]
    if FGT.quietCelebrate then was = complete end -- silent redraws: no fanfare
    FGT.doneSeen[key] = complete
    if row.fxKey and row.fxKey ~= key then FGT.EndCelebration(row) end
    if complete and was == false then
        if FGT.Setting("celebrations") == "off" then return end
        row.fxKey = key
        play(row)
    end
end

do
local GLOW_A = 0.16
local DEEP, PALE = { 1.00, 0.62, 0.10 }, { 1.00, 0.95, 0.72 }

local function Clamp01(x) return x < 0 and 0 or (x > 1 and 1 or x) end
-- ease-out-back: shoots a little past 1, then settles
local function PopEase(t) local u = t - 1; return 1 + 2.6 * u * u * u + 1.6 * u * u end

-- Gradient textures ignore SetAlpha in game, so fades redraw them.
local function SetGlow(row, a)
    ApplyHGradient(row.doneGlow, C.DONE, C.DONE, 0, GLOW_A * a)
end

-- Three additive strips (deep gold edges, a pale bright core) that
-- sweep across a frame; built lazily for whatever frame shines.
local function MakeShine(f, height)
    f.shineL = f:CreateTexture(nil, "OVERLAY", nil, 1)
    f.shineC = f:CreateTexture(nil, "OVERLAY", nil, 2)
    f.shineR = f:CreateTexture(nil, "OVERLAY", nil, 1)
    for _, t in ipairs({ f.shineL, f.shineC, f.shineR }) do
        t:SetTexture(SOLID)
        t:SetBlendMode("ADD")
        t:SetVertexColor(0, 0, 0, 0)
        t:SetHeight(height)
        t:Hide()
    end
    f.shineL:SetWidth(48)
    f.shineC:SetWidth(7)
    f.shineR:SetWidth(48)
    f.shineC:SetPoint("LEFT", f.shineL, "RIGHT", 0, 0)
    f.shineR:SetPoint("LEFT", f.shineC, "RIGHT", 0, 0)
end

local function ShowShine(f, on)
    f.shineL:SetShown(on)
    f.shineC:SetShown(on)
    f.shineR:SetShown(on)
end

-- sh = 0..1 along the sweep. Steady speed the whole way (easing to a
-- stop read as a stall); a quick fade in, then a long soft fade out
-- while it keeps moving, with the bright core going first so it never
-- shrinks to a thin line.
local function ShineFrame(f, sh, inset)
    local band = f.shineL:GetWidth() + f.shineC:GetWidth() + f.shineR:GetWidth()
    local travel = math.max(0, f:GetWidth() - band - 2 * inset)
    f.shineL:ClearAllPoints()
    f.shineL:SetPoint("LEFT", f, "LEFT", inset + travel * sh, 0)
    local a = Clamp01(sh / 0.15)
    if sh > 0.45 then a = 0.5 + 0.5 * math.cos(math.pi * (sh - 0.45) / 0.55) end
    local core = a * a * a
    ApplyHGradient(f.shineL, DEEP, PALE, 0, 0.32 * a)
    ApplyHGradient(f.shineC, PALE, PALE, 0.5 * core, 0.5 * core)
    ApplyHGradient(f.shineR, PALE, DEEP, 0.32 * a, 0)
end

-- Adds the celebration layers to an etched tile (group rows, goal
-- cards): a faint green wash from the right for finished ones, a gold
-- ring that bursts out of the border, and the gold shine.
function FGT.AddCelebrationFX(row, inset, shineHeight)
    row.fxInset = inset
    row.doneGlow = row:CreateTexture(nil, "BACKGROUND", nil, -5)
    row.doneGlow:SetTexture(SOLID)
    row.doneGlow:SetPoint("TOPLEFT", inset, -inset)
    row.doneGlow:SetPoint("BOTTOMRIGHT", -inset, inset)
    SetGlow(row, 1)
    row.doneGlow:Hide()
    row.burst = CreateFrame("Frame", nil, row, "BackdropTemplate")
    row.burst:SetFrameLevel(row:GetFrameLevel() + 3)
    row.burst:SetBackdrop({ edgeFile = ETCH_EDGE, edgeSize = 10 })
    row.burst:SetBackdropBorderColor(1.00, 0.82, 0.00, 1)
    row.burst:Hide()
    MakeShine(row, shineHeight)
end

-- What pops: a checkmark texture (grows from nothing) or a chip frame
-- like the COMPLETE tag (scales up from nothing).
local function PopFrame(row, t)
    local c = Clamp01((t - 0.05) / 0.4)
    local s = PopEase(c)
    if row.popChip then
        row.popChip:SetScale(math.max(0.01, s))
        row.popChip:SetAlpha(Clamp01(c * 3))
        if row.bigCheck then
            -- the big check lands a beat after the tag
            local b = Clamp01((t - 0.12) / 0.4)
            row.bigCheck:SetScale(math.max(0.01, PopEase(b)))
            row.bigCheck:SetAlpha(Clamp01(b * 3))
        end
    elseif row.popTex then
        local px = math.max(0.01, row.popSize * s)
        row.popTex:SetSize(px, px)
        row.popTex:SetAlpha(Clamp01(c * 3))
    end
end

function FGT.EndCelebration(row)
    row:SetScript("OnUpdate", nil)
    row.fxT, row.fxKey = nil, nil
    if row.popChip then
        row.popChip:SetScale(1)
        row.popChip:SetAlpha(1)
        if row.bigCheck then
            row.bigCheck:SetScale(1)
            row.bigCheck:SetAlpha(1)
            row.checkGlow:SetAlpha(0)
            row.checkShadow:SetAlpha(0.75)
        end
    elseif row.popTex then
        row.popTex:SetSize(row.popSize, row.popSize)
        row.popTex:SetAlpha(1)
    end
    if row.burst then
        row.burst:Hide()
        ShowShine(row, false)
        SetGlow(row, 1)
    end
end

local function PopStep(self, elapsed)
    self.fxT = self.fxT + elapsed
    if self.fxT >= 0.5 then return FGT.EndCelebration(self) end
    PopFrame(self, self.fxT)
end

-- Small moment: a checkmark springs in, overshoots, and settles.
-- tex/size default to the Tier 3 piece's green check.
function FGT.PopCheck(row, tex, size)
    if row.fxT then FGT.EndCelebration(row) end
    row.popChip = nil
    row.popTex = tex or row.doneCheck
    row.popSize = size or 18
    row.fxT = 0
    PopFrame(row, 0)
    row:SetScript("OnUpdate", PopStep)
end

-- A step's checkbox pops when you tick it. ToggleStep notes what was
-- just ticked; the row drawing that step calls this.
function FGT.MaybePopTick(row, goalId, key)
    if FGT.Popout and FGT.Popout.open and FGT.Popout.goalId == goalId and not row.popoutView then return end
    if row.isDone and (FGT.justTicked == goalId .. "|" .. key or FGT.restoringReset == goalId) then
        FGT.justTicked = nil
        if FGT.Setting("celebrations") == "off" then return end
        FGT.PopCheck(row, row.check, 22)
    end
end

-- Big moment: the pop, plus the gold ring bursting out of the border,
-- the shine sweeping across, and the green glow fading in.
local function CelebrateStep(self, elapsed)
    local t = self.fxT + elapsed
    self.fxT = t
    if t >= 0.7 then return FGT.EndCelebration(self) end
    PopFrame(self, t)

    -- Subtle celebrations keep the pop and the glow, without the ring
    -- burst and the shine.
    if not self.fxSubtle then
        -- The ring keeps moving until it's gone: a gentle ease-out, and a
        -- fade that finishes first, so it never sits still while visible.
        local r = Clamp01(t / 0.55)
        local o = 7 * (1 - (1 - r) ^ 2)
        self.burst:ClearAllPoints()
        self.burst:SetPoint("TOPLEFT", -o, o)
        self.burst:SetPoint("BOTTOMRIGHT", o, -o)
        self.burst:SetAlpha((1 - r) ^ 2)

        ShineFrame(self, Clamp01((t - 0.06) / 0.55), self.fxInset)
    end
    SetGlow(self, Clamp01(t / 0.6))
    if self.bigCheck then
        -- bright green glow as the check lands, easing into a soft shadow
        local g = Clamp01((t - 0.12) / 0.15) * (1 - Clamp01((t - 0.3) / 0.4))
        self.checkGlow:SetAlpha(0.9 * g)
        self.checkShadow:SetAlpha(0.75 * Clamp01((t - 0.25) / 0.45))
    end
end

-- Group rows pop their green check; goal cards pop the COMPLETE tag.
function FGT.CelebrateRow(row)
    if row.fxT then FGT.EndCelebration(row) end
    if row.check and row.check.SetLabel then
        row.popChip = row.check
    elseif row.bigCheck then
        row.popChip = row.bigCheck
        row.popTex, row.popSize = nil, nil
    elseif row.iconCheck and row.iconCheck:IsShown() then -- a group header's check on its icon
        row.popChip, row.popTex, row.popSize = nil, row.iconCheck, 18
    else
        row.popChip, row.popTex, row.popSize = nil, row.doneCheck, 20
    end
    row.fxT = 0
    row.fxSubtle = FGT.Setting("celebrations") == "subtle"
    row.burst:SetShown(not row.fxSubtle)
    ShowShine(row, not row.fxSubtle)
    CelebrateStep(row, 0)
    row:SetScript("OnUpdate", CelebrateStep)
end

-- The goal's progress bar: once its fill glides all the way to 100%,
-- a gold shine runs along it. Called by the bar itself (bar.celebrate).
local function BarShineStep(self, elapsed)
    self.shineT = self.shineT + elapsed
    local sh = Clamp01(self.shineT / 0.9)
    ShineFrame(self, sh, 1)
    if sh >= 1 then
        self:SetScript("OnUpdate", nil)
        ShowShine(self, false)
    end
end

function FGT.BarShine(bar)
    if FGT.Setting("celebrations") ~= "full" then return end
    if not bar.shineL then
        MakeShine(bar, math.max(2, bar:GetHeight() - 2))
        if bar.roundRing then FGT.Bars.Guard(FGT.Bars.Clip, bar) end -- the shine stays inside the rounded ends
    end
    -- a wide soft band sized to the bar (like the idle glint), bright core in the middle
    local side = math.max(12, math.min(70, bar:GetWidth() * 0.35))
    bar.shineL:SetWidth(side)
    bar.shineR:SetWidth(side)
    bar.shineT = 0
    ShineFrame(bar, 0, 1)
    ShowShine(bar, true)
    bar:SetScript("OnUpdate", BarShineStep)
end
end

-- A subtle top/bottom fade overlay, colored to match the panel behind it,
-- so a scrollable list hints that there's more content off-screen.
--
-- This is built from several stacked, flat-alpha strips instead of a real
-- gradient texture API. Real gradient APIs (SetGradientAlpha / SetGradient)
-- have proven to be a moving target across client updates - a client that
-- silently drops one used to take the whole addon down at load (see the
-- CreateScrollArea comment below). Solid-color strips only ever use
-- SetVertexColor, which has been stable since vanilla, so this can't break
-- the same way again.
-- soft: a gentler bottom (the goal list: bright finished or Forever cards
-- showed the full-strength fade as a dark band, Karl)
local function CreateEdgeFade(parent, isTop, soft, bottomHeight)
    -- the bottom fade is taller, eases in, and ends on the panels' darker
    -- bottom shade, so it melts into the grime fading out there (Karl)
    -- the top is taller than a row with a progress bar, so a row slides
    -- under as a whole instead of leaving its bar behind (Karl); a solid
    -- lip at the edge was tried and made that worse
    local height = isTop and 40 or bottomHeight or (soft and 36 or 28)
    local steps = height -- one strip per pixel: a smooth ramp, no visible steps (Karl: banding)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(height)
    f:SetFrameStrata(parent:GetFrameStrata())
    f:SetFrameLevel(parent:GetFrameLevel() + 20)
    -- top: the panel color with the faint grime blended in (Media/grime
    -- averages about #1e160f), a touch darker than the panel so rows feel
    -- like they slide under it; bottom: the panels' darker bottom shade
    local c = isTop and { 0.05, 0.045, 0.04 } or { 0.022, 0.022, 0.021 }
    f.strips = {}
    f.stripAlphas = {}
    f.stripColor = c
    local stepH = height / steps
    for i = 1, steps do
        -- i = 1 sits at the outer edge (nearly opaque panel color) and
        -- fades toward ~0 alpha by the inner edge, closest to the content.
        local alpha = 1 - ((i - 0.5) / steps)
        -- eased: soft where it meets the rows (gentler at the top, whose
        -- band is taller so a step with a progress bar fades as a whole)
        if not isTop and bottomHeight then
            -- Goal page: ease both ends so the shadow has no abrupt lip.
            alpha = alpha * alpha * (3 - 2 * alpha)
        else
            alpha = alpha ^ (isTop and 1.3 or (soft and 1.2 or 1.6))
        end
        if soft and not isTop then alpha = alpha * 0.75 end
        local strip = Flat(f, c[1], c[2], c[3], alpha)
        f.strips[#f.strips + 1] = strip
        f.stripAlphas[#f.strips] = alpha
        strip:ClearAllPoints()
        if isTop then
            strip:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(i - 1) * stepH)
            strip:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -(i - 1) * stepH)
        else
            strip:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, (i - 1) * stepH)
            strip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, (i - 1) * stepH)
        end
        strip:SetHeight(stepH)
    end
    return f
end

-- The bottom shade eases out when your scrolling reaches the end of a list,
-- and back in when you scroll up from there (Karl). Only scrolling animates
-- it: when a page opens or re-lays out (`instant`) it is simply in place, or
-- it would fade in over the text and read as a flash. A fade already under
-- way is never cut short. Its strips are plain textures, so the frame's
-- alpha fades them. Instant with Celebrations off.
local edgeTarget = setmetatable({}, { __mode = "k" })
FGT.edgeListeners = setmetatable({}, { __mode = "k" }) -- shade frame -> called as its alpha changes
local function FadeEdge(f, on, instant)
    local target = on and 1 or 0
    if instant then
        -- already there, or easing there: keep it (but a shade hidden from
        -- outside, as when the goal page closes, is put back)
        if edgeTarget[f] == target and (f:GetScript("OnUpdate") or f:IsShown() == on) then return end
        edgeTarget[f] = target
        f:SetScript("OnUpdate", nil); f:SetAlpha(target); f:SetShown(on)
        if FGT.edgeListeners[f] then FGT.edgeListeners[f]() end
        return
    end
    local settled = (on and f:IsShown() and f:GetAlpha() >= 1) or (not on and not f:IsShown())
    if settled then f:SetScript("OnUpdate", nil); edgeTarget[f] = target; return end
    if edgeTarget[f] == target and f:GetScript("OnUpdate") then return end -- already on its way
    edgeTarget[f] = target
    local parent = f:GetParent()
    if not (parent and parent:IsVisible()) or (FGT.Setting and FGT.Setting("celebrations") == "off") then
        f:SetScript("OnUpdate", nil); f:SetAlpha(target); f:SetShown(on)
        if FGT.edgeListeners[f] then FGT.edgeListeners[f]() end
        return
    end
    if on and not f:IsShown() then f:SetAlpha(0); f:Show() end
    f:SetScript("OnUpdate", function(self, dt)
        local a = self:GetAlpha()
        a = target > a and math.min(target, a + dt/0.35) or math.max(target, a - dt/0.35)
        self:SetAlpha(a)
        if FGT.edgeListeners[self] then FGT.edgeListeners[self]() end
        if a == target then
            self:SetScript("OnUpdate", nil)
            if target == 0 then self:Hide() end
        end
    end)
end

-- A minimal mouse-wheel scroll area: a ScrollFrame + content frame, a thin
-- flat scrollbar, and top/bottom edge fades. Call :Finalize() once the
-- returned .scroll frame has been anchored, then use .content as the parent
-- for whatever gets listed inside it.
local function CreateScrollArea(parent, softBottom, bottomHeight)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    scroll:EnableMouseWheel(true)

    local content = CreateFrame("Frame", nil, scroll)
    scroll:SetScrollChild(content)

    local fadeTop = CreateEdgeFade(parent, true)
    local fadeBottom = CreateEdgeFade(parent, false, softBottom, bottomHeight)

    -- Scrollbar. The visible track and thumb stay slim, but each sits in
    -- a wider invisible hit area that takes the mouse, so you can grab
    -- the thumb (or click the track) without dragging the whole window.
    local HIT_W = 12
    local trackHit = CreateFrame("Button", nil, parent)
    trackHit:SetFrameStrata(parent:GetFrameStrata())
    trackHit:SetFrameLevel(parent:GetFrameLevel() + 20)
    trackHit:SetWidth(HIT_W)
    trackHit:EnableMouse(true)
    trackHit:EnableMouseWheel(true)
    local track = Flat(trackHit, STYLE.row.edge[1], STYLE.row.edge[2], STYLE.row.edge[3], 0.20)
    track:SetPoint("TOP", trackHit, "TOP", 0, 0)
    track:SetPoint("BOTTOM", trackHit, "BOTTOM", 0, 0)
    track:SetWidth(3)

    local thumbHit = CreateFrame("Button", nil, trackHit)
    thumbHit:SetWidth(HIT_W)
    thumbHit:SetFrameLevel(trackHit:GetFrameLevel() + 1)
    thumbHit:EnableMouse(true)
    local thumb = Flat(thumbHit, STYLE.row.edge[1], STYLE.row.edge[2], STYLE.row.edge[3], 0.95)
    thumb:SetPoint("TOP", thumbHit, "TOP", 0, 0)
    thumb:SetPoint("BOTTOM", thumbHit, "BOTTOM", 0, 0)
    thumb:SetWidth(3)

    local obj = {
        scroll = scroll,
        content = content,
        fadeTop = fadeTop,
        fadeBottom = fadeBottom,
        track = track,
        thumb = thumb,
        trackHit = trackHit,
    }

    local function Metrics()
        local viewH = scroll:GetHeight()
        local contentH = content:GetHeight()
        local maxScroll = math.max(0, contentH - viewH)
        local thumbH = contentH > 0 and math.max(20, viewH * (viewH / contentH)) or viewH
        return viewH, contentH, maxScroll, thumbH, math.max(1, viewH - thumbH)
    end

    local function SetScroll(value)
        local _, _, maxScroll = Metrics()
        scroll:SetVerticalScroll(math.max(0, math.min(maxScroll, value)))
        obj:Update()
    end

    local function CursorY()
        local _, y = GetCursorPosition()
        return y / trackHit:GetEffectiveScale()
    end

    -- Thumb: grab and drag; the content follows the cursor 1:1 along
    -- the track. Brightens while hovered or dragged.
    local dragging = false
    local function Highlight(on)
        -- The same subdued bronze as etched borders, with a small lift
        -- on hover/drag instead of the progress bars' saturated yellow.
        local color = on and STYLE.button.edge or STYLE.row.edge
        thumb:SetVertexColor(color[1], color[2], color[3], on and 1 or 0.95)
    end
    thumbHit:SetScript("OnEnter", function() Highlight(true) end)
    thumbHit:SetScript("OnLeave", function() if not dragging then Highlight(false) end end)
    thumbHit:SetScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" then return end
        dragging = true
        local startY, startScroll = CursorY(), scroll:GetVerticalScroll()
        self:SetScript("OnUpdate", function()
            local _, _, maxScroll, _, travel = Metrics()
            SetScroll(startScroll + (startY - CursorY()) * (maxScroll / travel))
        end)
    end)
    thumbHit:SetScript("OnMouseUp", function(self)
        dragging = false
        self:SetScript("OnUpdate", nil)
        Highlight(self:IsMouseOver())
    end)
    thumbHit:SetScript("OnHide", function(self)
        dragging = false
        self:SetScript("OnUpdate", nil)
    end)

    -- Track: click above or below the thumb to jump there.
    trackHit:SetScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" then return end
        local top = self:GetTop()
        if not top then return end
        local _, _, maxScroll, thumbH, travel = Metrics()
        local pos = (top - CursorY()) - thumbH / 2
        SetScroll(math.max(0, math.min(travel, pos)) / travel * maxScroll)
    end)
    trackHit:SetScript("OnMouseWheel", function(_, delta)
        SetScroll(scroll:GetVerticalScroll() - delta * 36)
    end)

    function obj:Finalize()
        content:SetWidth(scroll:GetWidth())

        fadeTop:ClearAllPoints()
        fadeTop:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
        fadeTop:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 0, 0)

        fadeBottom:ClearAllPoints()
        fadeBottom:SetPoint("BOTTOMLEFT", scroll, "BOTTOMLEFT", 0, 0)
        fadeBottom:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 0, 0)

        trackHit:ClearAllPoints()
        trackHit:SetPoint("TOP", scroll, "TOPRIGHT", 3, 0)
        trackHit:SetPoint("BOTTOM", scroll, "BOTTOMRIGHT", 3, 0)

        -- Keep the scroll child's width glued to the (now resizable)
        -- viewport, so text inside it re-wraps instead of clipping or
        -- leaving dead space after the window is resized.
        scroll:SetScript("OnSizeChanged", function(self)
            content:SetWidth(self:GetWidth())
            obj:Update()
        end)
    end

    function obj:Update()
        local viewH, contentH, maxScroll, thumbH, travel = Metrics()
        local current = scroll:GetVerticalScroll()
        if current > maxScroll then
            current = maxScroll
            scroll:SetVerticalScroll(current)
        end

        -- Rows slide under soft edge gradients, a sense of depth (Karl).
        -- (Fading each row's own alpha instead was tried and dropped: the
        -- rows looked like they vanished rather than went under.)
        fadeTop:SetShown(maxScroll > 1 and current > 1)
        -- animate only when the list was scrolled (same length, new position)
        local scrolled = obj.lastMax and math.abs(obj.lastMax - maxScroll) < 1
            and math.abs((obj.lastCurrent or current) - current) >= 0.5
        obj.lastMax, obj.lastCurrent = maxScroll, current
        -- (`holdShade`: a glide is carrying you to the end, e.g. opening Tips,
        -- so the shade must not snap on over the heading on the way)
        -- (`easeShade`: the next change eases too, e.g. when folding the tips
        -- away makes a short list stop scrolling)
        FadeEdge(fadeBottom, maxScroll > 1 and current < maxScroll - 1 and not obj.holdShade,
            not scrolled and not obj.holdShade and not obj.easeShade)
        obj.easeShade = nil

        if maxScroll > 1 then
            trackHit:Show()
            local offset = (current / maxScroll) * travel
            thumbHit:SetHeight(thumbH)
            thumbHit:ClearAllPoints()
            thumbHit:SetPoint("TOP", trackHit, "TOP", 0, -offset)
        else
            trackHit:Hide()
        end
    end

    scroll:SetScript("OnMouseWheel", function(self, delta)
        SetScroll(self:GetVerticalScroll() - delta * 36)
    end)

    return obj
end

-- ============================================================
-- Main frame
-- ============================================================
local main = CreateFrame("Frame", "ForeverGoalTrackerFrame", UIParent, "BackdropTemplate")
main:SetSize(FRAME_WIDTH, FRAME_HEIGHT)
main:SetPoint("CENTER")
main:SetFrameStrata("HIGH")
main:SetMovable(true)
main:EnableMouse(true)
main:SetClampedToScreen(true)
main:RegisterForDrag("LeftButton")
-- We save the position ourselves; stop the game's layout cache from
-- also restoring it (two systems placing one window = random jumps).
if main.SetDontSavePosition then main:SetDontSavePosition(true) end
Etch(main, STYLE.window, 16)
FGT.AddGrime(main, 0.25, 16, 0, 150, 220) -- the header, fading out below it

-- Pin the window by its top-left corner in plain screen coordinates.
-- Moving or sizing a frame that's still anchored by its CENTER makes
-- the game convert the anchor on the first drag, using stale numbers,
-- which is what made the window jump the first time you grabbed it.
local function NormalizeAnchor()
    local left, top = main:GetLeft(), main:GetTop()
    if not (left and top) then return end
    main:ClearAllPoints()
    main:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
end

local function SavePosition()
    if not ForeverGoalTrackerDB then return end
    local left, top = main:GetLeft(), main:GetTop()
    if left and top then
        ForeverGoalTrackerDB.frameLeft, ForeverGoalTrackerDB.frameTop = left, top
    end
end

-- Moving is done by hand, like resizing: the game's StartMoving could
-- re-measure the window when grabbed and drop it somewhere odd. Here the
-- window moves exactly as far as the cursor has moved since the grab,
-- kept fully on screen.
local isMoving, isSizing = false, false
FGT.mover = CreateFrame("Frame")
FGT.mover:Hide()
FGT.mover:SetScript("OnUpdate", function()
    local st = FGT.moveStart
    if not st then return end
    local s = main:GetEffectiveScale()
    local mx, my = GetCursorPosition()
    local w, h = main:GetWidth(), main:GetHeight()
    local sw, sh = GetScreenWidth(), GetScreenHeight()
    local left = math.max(0, math.min(sw - w, st.left + (mx / s - st.x)))
    local top = math.max(h, math.min(sh, st.top + (my / s - st.y)))
    main:ClearAllPoints()
    main:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
end)
local function BeginMove()
    if isSizing then return end
    NormalizeAnchor()
    local left, top = main:GetLeft(), main:GetTop()
    if not (left and top) then return end
    local s = main:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    FGT.moveStart = { x = cx / s, y = cy / s, left = left, top = top }
    isMoving = true
    FGT.mover:Show()
end
local function EndMove()
    if not isMoving then return end
    FGT.mover:Hide()
    FGT.moveStart = nil
    isMoving = false
    NormalizeAnchor()
    SavePosition()
end
main:SetScript("OnDragStart", BeginMove)
main:SetScript("OnDragStop", EndMove)

-- Warm gold haze bleeding down from the masthead, fading to black.
local topGlow = main:CreateTexture(nil, "BACKGROUND", nil, -5)
topGlow:SetTexture(SOLID)
topGlow:SetPoint("TOPLEFT", 4, -4)
topGlow:SetPoint("TOPRIGHT", -4, -4)
topGlow:SetHeight(110)
ApplyVGradient(topGlow, { 0.78, 0.55, 0.10 }, { 0.78, 0.55, 0.10 }, 0.13, 0)
main:Hide()

-- Resizable window. SetResizeBounds is the newer unified API; older
-- clients only have the separate Set{Min,Max}Resize pair, so try the
-- new one first and fall back rather than assuming either exists.
-- Bounds are computed against the actual screen (see FGT.WindowSizeBounds)
-- so the window can never be told to grow bigger than the screen itself.
-- The screen size isn't final while the addon is still loading (the UI
-- scale is applied later), so bounds are re-measured every time the
-- window opens and right before every resize drag, not just once.
main:SetResizable(true)
local function UpdateResizeBounds()
    local minW, minH, maxW, maxH = FGT.WindowSizeBounds()
    if main.SetResizeBounds then
        main:SetResizeBounds(minW, minH, maxW, maxH)
    else
        main:SetMinResize(minW, minH)
        main:SetMaxResize(maxW, maxH)
    end
end
UpdateResizeBounds()

-- Belt-and-suspenders: don't just trust SetResizeBounds/SetMinResize/
-- SetMaxResize to actually hold the line during a live drag - clamp in
-- real time too, so the window is physically unable to grow past the
-- screen (or below the usable minimum) no matter what. This is what's
-- supposed to stop the window from ever again snapping to the screen
-- height and dragging the resize grip off the bottom edge with it.
-- Only corrects sizes set by code; during a live resize drag the game's
-- own bounds are in charge (correcting mid-drag fought the drag and
-- caused the snapping to odd widths).
main:SetScript("OnSizeChanged", function(self)
    if isSizing then return end
    local w, h = self:GetWidth(), self:GetHeight()
    local cw, ch = ClampFrameSize(w, h)
    if math.abs(w - cw) > 0.5 or math.abs(h - ch) > 0.5 then
        self:SetSize(cw, ch)
    end
end)

-- Resize grip (bottom-right corner). The drag itself is native to the
-- client and cheap; the actual re-layout (re-wrapping step text,
-- repositioning goal rows) is deferred to mouse-up so a live drag
-- doesn't re-run a 300+ row Tier 3 layout every frame. That handler is
-- wired further down, once SelectGoal/LayoutGoalList exist.
local resizeGrip = CreateFrame("Button", nil, main)
resizeGrip:SetSize(16, 16)
resizeGrip:SetPoint("BOTTOMRIGHT", -2, 2)
resizeGrip.dots = {}
local function GripDot(x, y, size)
    local dot = Flat(resizeGrip, C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], 0.6)
    dot:SetSize(size, size)
    dot:SetPoint("BOTTOMRIGHT", resizeGrip, "BOTTOMRIGHT", x, y)
    resizeGrip.dots[#resizeGrip.dots + 1] = dot
    return dot
end
GripDot(-2, 2, 2)
GripDot(-2, 7, 2)
GripDot(-7, 2, 2)
-- gold on hover and while dragging, like the pop-out's grip (Karl, 2026-10-14)
function FGT.LightResizeGrip(on)
    local c = on and C.ACCENT or C.SUBTEXT
    for _, dot in ipairs(resizeGrip.dots) do dot:SetVertexColor(c[1], c[2], c[3], on and 0.95 or 0.6) end
end
resizeGrip:SetScript("OnEnter", function()
    FGT.LightResizeGrip(true)
    GameTooltip:SetOwner(resizeGrip, "ANCHOR_LEFT"); GameTooltip:AddLine("Drag to resize"); GameTooltip:Show()
end)
resizeGrip:SetScript("OnLeave", function()
    if not resizeGrip:GetScript("OnUpdate") then FGT.LightResizeGrip(false) end
    GameTooltip:Hide()
end)
-- Sizing is done by hand instead of the game's StartSizing, which
-- re-measured the window on mouse-down and could snap the height before
-- the mouse even moved. Here the size changes only by how far the
-- cursor travels from where it was pressed, so a plain click is a no-op.
resizeGrip:SetScript("OnMouseDown", function(self)
    if isMoving then return end
    UpdateResizeBounds()
    NormalizeAnchor()
    isSizing = true
    local s = main:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    FGT.sizeStart = { x = cx / s, y = cy / s, w = main:GetWidth(), h = main:GetHeight() }
    self:SetScript("OnUpdate", function()
        local st = FGT.sizeStart
        if not st then return end
        local sc = main:GetEffectiveScale()
        local mx, my = GetCursorPosition()
        local w, h = ClampFrameSize(st.w + (mx / sc - st.x), st.h - (my / sc - st.y))
        -- keep the bottom-right corner on screen, since the window is
        -- clamped to it and would otherwise get pushed instead of sized
        local left, top = main:GetLeft(), main:GetTop()
        if left and top then
            local minW, minH = FGT.WindowSizeBounds()
            local screenW = FGT.ScreenSize()
            screenW = screenW / (FGT.windowScale or 1)
            w = math.min(w, math.max(minW, screenW - left))
            h = math.min(h, math.max(minH, top))
        end
        if math.abs(main:GetWidth() - w) > 0.5 or math.abs(main:GetHeight() - h) > 0.5 then
            main:SetSize(w, h)
        end
    end)
end)

-- Title bar
local titleBar = CreateFrame("Frame", nil, main)
titleBar:SetPoint("TOPLEFT", 0, 0)
titleBar:SetPoint("TOPRIGHT", 0, 0)
titleBar:SetHeight(40)
titleBar:EnableMouse(true)
titleBar:RegisterForDrag("LeftButton")
titleBar:SetScript("OnDragStart", BeginMove)
titleBar:SetScript("OnDragStop", EndMove)

-- Masthead: a slim strip with the Warcraft title in gold and a gold
-- underline that fades out to the right. (The tagline went with the
-- progress bar redesign, Karl 2026-10-26: the bar below has the room.)
local title = NewTitleString(titleBar, 18)
title:SetText(FGT.NAME)
title:SetPoint("LEFT", 16, 0)

local titleLine = NewFadeLine(titleBar)
titleLine:SetPoint("BOTTOMLEFT", titleBar, "BOTTOMLEFT", 16, 0)
titleLine:SetPoint("BOTTOMRIGHT", titleBar, "BOTTOMRIGHT", -16, 0)

-- Expand / collapse markers: Karl's plus and minus icons drawn over the
-- old "+" / "-" text, which stays (invisible) so spacing doesn't change.
function FGT.SetPlusMinus(fs, open)
    if not fs.pm then
        fs.pm = fs:GetParent():CreateTexture(nil, "OVERLAY")
        fs.pm:SetSize(11, 11)
        fs.pm:SetPoint("CENTER", fs, "CENTER", 0, 0)
        fs:SetAlpha(0)
        -- the icon lives on the parent, so it follows the text's Show/Hide
        hooksecurefunc(fs, "Show", function() fs.pm:Show() end)
        hooksecurefunc(fs, "Hide", function() fs.pm:Hide() end)
        hooksecurefunc(fs, "SetShown", function(_, on) fs.pm:SetShown(on) end)
    end
    fs.pm:SetShown(fs:IsShown())
    fs:SetText(open and "-" or "+")
    fs.pm:SetTexture(FGT.Icon(open and "minus" or "plus"))
end
-- An icon button with no box (Karl): the painted icon, a little dimmed at
-- rest, full strength plus an additive copy on hover so it brightens.
-- btn.lit = true keeps it lit (the gear while Settings is open).
function FGT.IconButton(btn, name, size)
    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetSize(size, size)
    btn.icon:SetPoint("CENTER", 0, 0)
    btn.icon:SetTexture(FGT.Icon(name))
    btn.glow = btn:CreateTexture(nil, "OVERLAY")
    btn.glow:SetAllPoints(btn.icon)
    btn.glow:SetTexture(FGT.Icon(name))
    btn.glow:SetBlendMode("ADD")
    function btn:RefreshIcon()
        local on = self.lit or self:IsMouseOver()
        self.icon:SetAlpha(on and 1 or 0.82)
        self.glow:SetAlpha(self:IsMouseOver() and 0.35 or (self.lit and 0.15 or 0))
    end
    btn:HookScript("OnEnter", btn.RefreshIcon)
    btn:HookScript("OnLeave", btn.RefreshIcon)
    btn:HookScript("OnMouseDown", function(self) self.icon:SetPoint("CENTER", 1, -1) end)
    btn:HookScript("OnMouseUp", function(self) self.icon:SetPoint("CENTER", 0, 0) end)
    btn:RefreshIcon()
end

-- Darker, more solid tooltips for the addon's own tooltips (Karl). The
-- game's tooltip is shared by the whole UI, so this only happens while
-- its owner is in our window (or our minimap button or banner). The
-- game redraws its own tooltip background, so instead of recoloring it we
-- add our own layers under it: a solid near-black backing inside the
-- border and the soft drop shadow (FGT.AddDropShadow), shown only for our
-- tooltips. The compare tooltips ("Equipped") follow GameTooltip.
do
    local function Ours(owner)
        while owner do
            if owner == main or owner == FGT.minimapButton or owner.fgtOwn then return true end
            owner = owner.GetParent and owner:GetParent() or nil
        end
        return false
    end
    local function Backer(tip)
        if tip.fgtBack then return end
        local b = tip:CreateTexture(nil, "BACKGROUND", nil, -8)
        b:SetPoint("TOPLEFT", 3, -3)
        b:SetPoint("BOTTOMRIGHT", -3, 3)
        b:SetColorTexture(0.03, 0.025, 0.02, 0.93)
        tip.fgtBack = b
        tip.fgtShadow = FGT.AddDropShadow(tip, 44, 0.38, 5, 12)
        -- AddDropShadow shows the shadow on every show; keep it to ours
        tip:HookScript("OnShow", function(self) self.fgtShadow:SetShown(self.fgtBack:IsShown()) end)
    end
    local function SetDark(tip, on)
        if not tip then return end
        if on then Backer(tip) end
        if tip.fgtBack then
            tip.fgtBack:SetShown(on)
            tip.fgtShadow:SetShown(on and tip:IsShown())
        end
    end
    FGT.SetTipDark = SetDark
    ---@class GameTooltip
    ---@field fgtDark boolean?
    hooksecurefunc(GameTooltip, "SetOwner", function(self, owner)
        self.fgtDark = Ours(owner)
        SetDark(self, self.fgtDark)
    end)
    for _, name in ipairs({ "ShoppingTooltip1", "ShoppingTooltip2" }) do
        local t = _G[name]
        if t and t.HookScript then
            t:HookScript("OnShow", function(self) SetDark(self, GameTooltip.fgtDark and true or false) end)
        end
    end
end

local closeBtn = CreateFrame("Button", nil, titleBar)
closeBtn:SetSize(22, 22)
closeBtn:SetPoint("RIGHT", -12, 0)
FGT.IconButton(closeBtn, "close", 16)
closeBtn:SetScript("OnClick", function() main:Hide() end)

-- Overall progress bar: the window's headline (Karl's redesign, 2026-10-26;
-- reports/Progress-bars-2026-10-26.md). 24 tall, centered between the title
-- strip and the tabs. At rest it shows no words: hovering lights its rim and
-- fades the percentage and goal count in, inside the bar, and after a pause a
-- tooltip adds what the bar can't show. When progress moves, the numbers show
-- for a few seconds. Settings, Progress bars, Numbers: Always keeps them on.
local overallBar = NewBar(main, 24)
overallBar.ringOn = FGT.Bars.GLASS_RING -- hovers with the same bright hairline as the goal page's segments (Karl, 2026-10-27)
overallBar:SetPoint("TOPLEFT", 16, -59)
overallBar:SetPoint("TOPRIGHT", -16, -59)
overallBar.label:Hide()
overallBar.pulse = true
overallBar.fillStart = { 0.62, 0.40, 0.08 } -- a lighter start, so the dark numbers over the fill read
do
    local O = { shown = 0, want = 0 }
    FGT.overallUI = O
    O.nums = FGT.Bars.InsideNumbers(overallBar, function(parent, size) return NewFontString(parent, size, "") end, 12)
    O.nums:SetAlpha(0)
    FGT.Bars.SetTicks(overallBar, { 0.25, 0.5, 0.75 })
    local fader = CreateFrame("Frame", nil, overallBar)
    -- the same quick speed in and out (Karl, 2026-10-26); Celebrations Off just switches
    local function Fade(self, elapsed)
        if FGT.Setting("celebrations") == "off" then
            O.shown = O.want
        elseif O.want > O.shown then
            O.shown = math.min(O.want, O.shown + elapsed / FGT.Bars.HOVER_FADE)
        else
            O.shown = math.max(O.want, O.shown - elapsed / FGT.Bars.HOVER_FADE)
        end
        O.nums:SetAlpha(O.shown)
        if O.shown == O.want then self:SetScript("OnUpdate", nil) end
    end
    function O.Want()
        local on = FGT.Setting("barNumbers") == "always" or O.hover
            or (O.flashUntil and GetTime() < O.flashUntil)
        O.want = (on and FGT.overallPopulated) and 1 or 0
        if O.want ~= O.shown then fader:SetScript("OnUpdate", Fade) end
    end
    function O.Flash()
        O.flashUntil = GetTime() + 2.5
        O.Want()
        C_Timer.After(2.6, O.Want)
    end
    overallBar:EnableMouse(true)
    -- The goal page's bars show their ring inside a faint outline; this one has none at rest, so
    -- on hover the same outline fades in and out with its ring and the ring reads as inside it
    -- (Karl, 2026-10-27).
    local outline = FGT.Bars.Outline(overallBar)
    outline:SetBackdropBorderColor(1.00, 0.85, 0.55, 0)
    outline.ringOn = { 1.00, 0.85, 0.55, 0.16 }
    -- The tooltip fades in and out with the rim, on the same curve (Karl, 2026-10-26: it lagged
    -- behind the border). A quick sweep across the window only brushes it, since it fades.
    overallBar:SetScript("OnEnter", function(self)
        O.hover = true
        FGT.Bars.Ring(self, true)
        FGT.Bars.Ring(outline, true)
        O.Want()
        if FGT.ShowOverallTip then FGT.ShowOverallTip(self) end
    end)
    overallBar:SetScript("OnLeave", function(self)
        O.hover = nil
        FGT.Bars.Ring(self, false)
        FGT.Bars.Ring(outline, false)
        O.Want()
        FGT.Bars.TipOut(self)
    end)
end

-- Tabs sit between the overall bar and the panels.
local TABS_TOP = -102
local PANEL_TOP = -142

-- Left panel (goal list) - "sticky": a fixed width set once via SetWidth,
-- never a second horizontal anchor, so resizing the window never
-- stretches or squishes it. Its height still tracks the window via the
-- TOPLEFT/BOTTOMLEFT anchor pair.
local listPanel = CreateFrame("Frame", nil, main, "BackdropTemplate")
listPanel:SetPoint("TOPLEFT", 16, PANEL_TOP)
listPanel:SetPoint("BOTTOMLEFT", main, "BOTTOMLEFT", 16, 16)
listPanel:SetWidth(LIST_WIDTH)
Etch(listPanel, STYLE.panel, 12)
FGT.AddGrime(listPanel, 0.18, 12, 0.37, 0, 140)

-- Right panel (detail) - fully anchor-driven (both corners), so it
-- fluidly fills whatever space is left of the sticky left panel as the
-- window is resized, with no manual width/height bookkeeping needed.
local detailPanel = CreateFrame("Frame", nil, main, "BackdropTemplate")
detailPanel:SetPoint("TOPLEFT", listPanel, "TOPRIGHT", 12, 0)
detailPanel:SetPoint("BOTTOMRIGHT", main, "BOTTOMRIGHT", -16, 16)
Etch(detailPanel, STYLE.panel, 12)
FGT.AddGrime(detailPanel, 0.18, 12, 0.71, 0, 140)
do -- Short inner shadows stay inside the etched edge, below content.
    local top = detailPanel:CreateTexture(nil, "BORDER", nil, 0)
    top:SetTexture(SOLID)
    top:SetPoint("TOPLEFT", detailPanel, "TOPLEFT", 4,-4)
    top:SetPoint("TOPRIGHT", detailPanel, "TOPRIGHT", -4,-4)
    top:SetHeight(14)
    ApplyVGradient(top, {0,0,0}, {0,0,0}, 0.26,0)
    local right = detailPanel:CreateTexture(nil, "BORDER", nil, 0)
    right:SetTexture(SOLID)
    right:SetPoint("TOPRIGHT", detailPanel, "TOPRIGHT", -4,-4)
    right:SetPoint("BOTTOMRIGHT", detailPanel, "BOTTOMRIGHT", -4,4)
    right:SetWidth(10)
    ApplyHGradient(right, {0,0,0}, {0,0,0}, 0,0.24)
end

-- What each sort's order is called, normal then reversed (the arrow button's tooltip).
local SORT_DIRECTION = {
    alpha = { "A to Z", "Z to A" },
    difficulty = { "Easiest first", "Hardest first" },
    duration = { "Shortest first", "Longest first" },
    progress = { "Most progress first", "Least progress first" },
    progression = { "Earliest sets first", "Latest sets first" },
}
-- A small button beside a sort dropdown that reverses the order. getMode() is the sort in use;
-- onClick(reversed) runs after it flips.
function FGT.NewSortDirButton(parent, getMode, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(22, 22)
    Etch(b, STYLE.button, 10)
    -- Codex's sort icon (two triangles, up over down), drawn as two halves: the half that
    -- matches the order is lit, the other dimmed (down normally, up reversed)
    b.up = b:CreateTexture(nil, "OVERLAY")
    b.down = b:CreateTexture(nil, "OVERLAY")
    for i, half in ipairs({ b.up, b.down }) do
        half:SetTexture(FGT.Icon("sort"))
        half:SetSize(14, 7)
        half:SetTexCoord(0, 1, (i - 1) * 0.5, i * 0.5)
    end
    b.up:SetPoint("BOTTOM", b, "CENTER", 0, 0)
    b.down:SetPoint("TOP", b, "CENTER", 0, 0)
    function b:SetReversed(on)
        self.reversed = on and true or false
        self.up:SetAlpha(self.reversed and 1 or 0.3)
        self.down:SetAlpha(self.reversed and 0.3 or 1)
    end
    b:SetReversed(false)
    b:SetScript("OnEnter", function(self)
        self:SetEtch(STYLE.btnHover)
        local names = SORT_DIRECTION[getMode()] or SORT_DIRECTION.alpha
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Reverse the order", C.TITLE[1], C.TITLE[2], C.TITLE[3])
        GameTooltip:AddLine("Now: " .. names[self.reversed and 2 or 1], 0.9, 0.9, 0.9, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self) self:SetEtch(STYLE.button); GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self)
        self:SetReversed(not self.reversed)
        if onClick then onClick(self.reversed) end
    end)
    return b
end

-- Sort control - a dropdown button above the list. Built by hand (not
-- Blizzard's UIDropDownMenu template, which differs between clients).
local sortModes = {
    { key = "alpha",      label = "A - Z" },
    { key = "difficulty", label = "Difficulty" },
    { key = "duration",   label = "Duration" },
    { key = "progress",   label = "Progress" },
}
local sortModeIndex = 1
local sortDesc = false -- the order reversed (saved)

-- Styled like the site's toolbar buttons: #3a3a3a, lighter on hover.
local sortBar = CreateFrame("Button", nil, listPanel, "BackdropTemplate")
sortBar:SetPoint("TOPLEFT", listPanel, "TOPLEFT", 6, -6)
sortBar:SetPoint("TOPRIGHT", listPanel, "TOPRIGHT", -6 - 82, -6) -- room for the reverse arrow and Clear (4 + 22 + 4 + 52)
sortBar:SetHeight(22)
Etch(sortBar, STYLE.button, 10)
local sortLabel = NewFontString(sortBar, 10, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
sortLabel:SetPoint("LEFT", sortBar, "LEFT", 8, 0)
-- Karl's gold chevron (Media/icons/chevron), centered on the label's
-- line. Points down when closed; flipped up while the menu is open.
local caret = CreateFrame("Frame", nil, sortBar)
caret:SetSize(14, 14)
caret:SetPoint("RIGHT", sortBar, "RIGHT", -6, 0)
caret.icon = caret:CreateTexture(nil, "OVERLAY")
caret.icon:SetAllPoints(caret)
caret.icon:SetTexture(FGT.Icon("chevron"))
local function SetCaret(open)
    caret.icon:SetTexCoord(0, 1, open and 1 or 0, open and 0 or 1)
end
SetCaret(false)

local sortMenu -- created below, once the sort functions exist
sortBar:SetScript("OnEnter", function(self) self:SetEtch(STYLE.btnHover) end)
sortBar:SetScript("OnLeave", function(self)
    if not (sortMenu and sortMenu:IsShown()) then self:SetEtch(STYLE.button) end
end)

-- Search box under the sort bar: narrows My Goals as you type, by goal
-- name, short name and category.
FGT.listQuery = ""
do
    local box = CreateFrame("EditBox", nil, listPanel, "BackdropTemplate")
    box:SetHeight(22)
    box:SetPoint("TOPLEFT", sortBar, "BOTTOMLEFT", 0, -4)
    box:SetPoint("TOPRIGHT", sortBar, "BOTTOMRIGHT", 82, -4) -- full width, under Sort, the reverse arrow and Clear
    Etch(box, STYLE.row, 10)
    box:SetAutoFocus(false)
    FGT.RegisterFont(box, "body", 11, "")
    box:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3])
    box:SetTextInsets(22, 20, 0, 0)
    box:SetMaxLetters(40)
    local glass = box:CreateTexture(nil, "OVERLAY")
    glass:SetTexture(FGT.Icon("search-white"))
    glass:SetSize(13, 13)
    glass:SetPoint("LEFT", 6, -1)
    glass:SetVertexColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    local hint = NewFontString(box, 11, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    hint:SetPoint("LEFT", 22, 0)
    hint:SetText("Search my goals")
    local clear = CreateFrame("Button", nil, box)
    clear:SetSize(16, 16)
    clear:SetPoint("RIGHT", -4, 0)
    clear.icon = clear:CreateTexture(nil, "ARTWORK")
    clear.icon:SetSize(10, 10)
    clear.icon:SetPoint("CENTER", 0, 0)
    clear.icon:SetTexture(FGT.Icon("close-white"))
    clear.icon:SetVertexColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    clear:SetScript("OnEnter", function(self) self.icon:SetVertexColor(1, 1, 1) end)
    clear:SetScript("OnLeave", function(self) self.icon:SetVertexColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3]) end)
    clear:SetScript("OnClick", function() box:SetText(""); box:ClearFocus() end)
    clear:Hide()
    box:SetScript("OnTextChanged", function(self)
        FGT.listQuery = (self:GetText() or ""):lower():match("^%s*(.-)%s*$")
        hint:SetShown(FGT.listQuery == "" and not self:HasFocus())
        clear:SetShown(FGT.listQuery ~= "")
        if FGT.LayoutGoalList then FGT.LayoutGoalList() end
    end)
    box:SetScript("OnEditFocusGained", function(self) hint:Hide(); self:SetBackdropBorderColor(C.GOLD2[1], C.GOLD2[2], C.GOLD2[3], 1) end)
    box:SetScript("OnEditFocusLost", function(self)
        hint:SetShown((self:GetText() or "") == "")
        self:SetBackdropBorderColor(STYLE.row.edge[1], STYLE.row.edge[2], STYLE.row.edge[3], 1)
    end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    FGT.listSearch = box
end

-- Scrollable content area inside the goal list panel
local listScrollObj = CreateScrollArea(listPanel, true) -- softer bottom fade over bright cards
listScrollObj.scroll:SetPoint("TOPLEFT", FGT.listSearch, "BOTTOMLEFT", 0, -4)
listScrollObj.scroll:SetPoint("BOTTOMRIGHT", listPanel, "BOTTOMRIGHT", -10, 4)
listScrollObj:Finalize()
local listContent = listScrollObj.content

-- ============================================================
-- Goal list rows
-- ============================================================
local goalRows = {}
local selectedId = nil

-- Sorts a fresh copy of FGT.goals by the given mode's comparator and
-- repositions the already-created row frames to match - the rows
-- themselves are never recreated, only moved.
local difficultyRank = {}
for i, d in ipairs(FGT.difficultyOrder) do
    difficultyRank[d] = i
end

local function CompareGoals(mode, a, b)
    if mode == "difficulty" then
        local ra, rb = difficultyRank[a.difficulty] or 0, difficultyRank[b.difficulty] or 0
        if ra ~= rb then return ra < rb end
    elseif mode == "duration" then
        local ra, rb = FGT.timeRank[a.timeEstimate] or 0, FGT.timeRank[b.timeEstimate] or 0
        if ra ~= rb then return ra < rb end
    elseif mode == "progression" then
        -- sets in the order you'd get them; everything else after, A - Z
        local ra, rb = FGT.SetOrder(a), FGT.SetOrder(b)
        if ra ~= rb then return ra < rb end
        if ra < 100 and a.armorClass ~= b.armorClass then return (a.armorClass or "") < (b.armorClass or "") end
    elseif mode == "progress" then
        local da, ta = GoalProgress(a)
        local db, tb = GoalProgress(b)
        local pa = ta > 0 and da / ta or 0
        local pb = tb > 0 and db / tb or 0
        if pa ~= pb then return pa > pb end -- most progress first
    end
    -- alphabetical by what the list actually shows; goals that show the same name keep a fixed order
    -- (by id), so the reversed list is exactly the opposite
    local na, nb = a.short or a.name, b.short or b.name
    if na ~= nb then return na < nb end
    return (a.id or "") < (b.id or "")
end

local LayoutGoalList -- forward declare, defined after listScrollObj exists

local function UpdateSortLabel()
    sortLabel:SetText("|cffbdbdbdSort:|r  " .. sortModes[sortModeIndex].label)
end

-- the reverse arrow beside the sort bar (Clear sits after it)
sortBar.dir = FGT.NewSortDirButton(sortBar, function() return sortModes[sortModeIndex].key end, function(on)
    sortDesc = on
    if ForeverGoalTrackerDB then ForeverGoalTrackerDB.sortDesc = on or nil end
    LayoutGoalList()
end)
sortBar.dir:SetPoint("LEFT", sortBar, "RIGHT", 4, 0)
FGT.sortBar = sortBar -- (for the checks in tools/check.py)

local function SetSortMode(index)
    sortModeIndex = index
    -- a new sort starts in its normal order
    sortDesc = false
    sortBar.dir:SetReversed(false)
    if ForeverGoalTrackerDB then
        ForeverGoalTrackerDB.sortMode = sortModes[sortModeIndex].key
        ForeverGoalTrackerDB.sortDesc = nil
    end
    UpdateSortLabel()
    LayoutGoalList()
end

-- Dropdown menu: etched gold-rimmed panel under the button, one row per
-- sort mode, the same width as the button. Names line up with "Sort:",
-- and the current choice gets a gold check on the right, under the caret
-- (Karl). A transparent catcher over the window closes it when you click
-- anywhere else.
sortMenu = CreateFrame("Frame", nil, main, "BackdropTemplate")
sortMenu:SetPoint("TOPLEFT", sortBar, "BOTTOMLEFT", 0, -2)
sortMenu:SetPoint("TOPRIGHT", sortBar, "BOTTOMRIGHT", 0, -2)
sortMenu:SetFrameLevel(main:GetFrameLevel() + 60)
Etch(sortMenu, { top = { 0.10, 0.09, 0.08 }, bottom = { 0.03, 0.03, 0.03 }, edge = { 0.78, 0.61, 0.10, 1 } }, 12)
sortMenu:EnableMouse(true)
sortMenu:Hide()

-- Soft drop shadow for popups: Media/shadow.tga (a round blur, drawn by
-- tools/shadow.py) as a nine-slice in a frame just under the popup,
-- nudged down. The blur starts a little inside the popup's edge, so what
-- shows is only the soft outer falloff, with rounded corners.
-- spread: blur width in pixels; inset: how far inside the edge it starts.
function FGT.AddDropShadow(f, spread, alpha, drop, inset)
    -- defaults tuned in game with Karl: wide, faint and soft
    spread, alpha, drop, inset = spread or 30, alpha or 0.55, drop or 6, inset or 8
    local s = CreateFrame("Frame", nil, f:GetParent())
    s:SetFrameStrata(f:GetFrameStrata())
    s:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
    s:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -drop - inset)
    s:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, -drop + inset)
    local TEX = "Interface\\AddOns\\" .. ADDON .. "\\Media\\shadow"
    local A, B = 0.49, 0.51 -- the center lines, stretched for edges and middle
    local R = spread
    s.pieces = {}
    -- each piece: its top-left (point of s, x, y), its bottom-right
    -- (point of s, x, y), then texcoords left, right, top, bottom
    local pieces = {
        { "TOPLEFT", -R, R, "TOPLEFT", 0, 0,          0, 0.5, 0, 0.5 },  -- corners
        { "TOPRIGHT", 0, R, "TOPRIGHT", R, 0,         0.5, 1, 0, 0.5 },
        { "BOTTOMLEFT", -R, 0, "BOTTOMLEFT", 0, -R,   0, 0.5, 0.5, 1 },
        { "BOTTOMRIGHT", 0, 0, "BOTTOMRIGHT", R, -R,  0.5, 1, 0.5, 1 },
        { "TOPLEFT", 0, R, "TOPRIGHT", 0, 0,          A, B, 0, 0.5 },    -- top
        { "BOTTOMLEFT", 0, 0, "BOTTOMRIGHT", 0, -R,   A, B, 0.5, 1 },    -- bottom
        { "TOPLEFT", -R, 0, "BOTTOMLEFT", 0, 0,       0, 0.5, A, B },    -- left
        { "TOPRIGHT", 0, 0, "BOTTOMRIGHT", R, 0,      0.5, 1, A, B },    -- right
        { "TOPLEFT", 0, 0, "BOTTOMRIGHT", 0, 0,       A, B, A, B },      -- middle
    }
    for i, p in ipairs(pieces) do
        local t = s:CreateTexture(nil, "BACKGROUND")
        t:SetTexture(TEX)
        t:SetVertexColor(0, 0, 0, alpha)
        t:SetPoint("TOPLEFT", s, p[1], p[2], p[3])
        t:SetPoint("BOTTOMRIGHT", s, p[4], p[5], p[6])
        t:SetTexCoord(p[7], p[8], p[9], p[10])
        s.pieces[i] = t
    end
    s:SetShown(f:IsShown())
    f:HookScript("OnShow", function() s:Show() end)
    f:HookScript("OnHide", function() s:Hide() end)
    f.shadow = s
    return s
end
FGT.AddDropShadow(sortMenu)

local sortCatcher = CreateFrame("Button", nil, main)
sortCatcher:SetAllPoints(main)
sortCatcher:SetFrameLevel(main:GetFrameLevel() + 55)
sortCatcher:Hide()

local MENU_ROW = 24
local sortMenuRows = {}
local function RefreshSortMenu()
    for i, row in ipairs(sortMenuRows) do
        local current = (i == sortModeIndex)
        row.check:SetShown(current)
        if current then
            row.label:SetTextColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
        else
            row.label:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3])
        end
    end
end

local function CloseSortMenu()
    sortMenu:Hide()
    sortCatcher:Hide()
    SetCaret(false)
    sortBar:SetEtch(sortBar:IsMouseOver() and STYLE.btnHover or STYLE.button)
end

local function OpenSortMenu()
    RefreshSortMenu()
    sortMenu:Show()
    sortCatcher:Show()
    SetCaret(true)
    sortBar:SetEtch(STYLE.btnHover)
end

for i, mode in ipairs(sortModes) do
    local row = CreateFrame("Button", nil, sortMenu)
    row:SetHeight(MENU_ROW)
    row:SetPoint("TOPLEFT", sortMenu, "TOPLEFT", 4, -4 - (i - 1) * MENU_ROW)
    row:SetPoint("TOPRIGHT", sortMenu, "TOPRIGHT", -4, -4 - (i - 1) * MENU_ROW)

    row.hl = row:CreateTexture(nil, "BACKGROUND")
    row.hl:SetTexture(SOLID)
    row.hl:SetAllPoints(row)
    ApplyHGradient(row.hl, C.ACCENT, C.ACCENT, 0.18, 0.02)
    row.hl:Hide()

    row.check = row:CreateTexture(nil, "OVERLAY")
    row.check:SetTexture(FGT.Icon("check"))
    row.check:SetSize(12, 12)
    row.check:SetPoint("RIGHT", row, "RIGHT", -5, 0) -- centered under the chevron

    row.label = NewFontString(row, 11, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
    row.label:SetPoint("LEFT", row, "LEFT", 4, 0) -- lines up with "Sort:"
    row.label:SetText(mode.label)

    row:SetScript("OnEnter", function(self) self.hl:Show() end)
    row:SetScript("OnLeave", function(self) self.hl:Hide() end)
    row:SetScript("OnClick", function()
        SetSortMode(i)
        CloseSortMenu()
    end)
    sortMenuRows[i] = row
end
sortMenu:SetHeight(#sortModes * MENU_ROW + 8)

sortBar:SetScript("OnClick", function()
    if sortMenu:IsShown() then CloseSortMenu() else OpenSortMenu() end
end)
sortCatcher:SetScript("OnClick", CloseSortMenu)
main:HookScript("OnHide", CloseSortMenu)

-- A dropdown in the Sort menu's style, for other pickers (My Goals view,
-- Library "For"). options: { { key, label, color = {r,g,b} }, ... };
-- a { divider = true } entry draws a faint rule. dd.onChange(key) runs
-- on a pick; dd:SetValue(key) shows a choice without calling it.
-- host: the window its menu opens over (the main window unless given; the pop-out passes its own).
do
    local ROW = 24
    function FGT.NewDropdown(parent, prefix, edge, host)
        host = host or main
        local dd = CreateFrame("Button", nil, parent, "BackdropTemplate")
        dd:SetHeight(22)
        Etch(dd, STYLE.button, edge or 10)
        dd.label = NewFontString(dd, 10, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
        dd.label:SetPoint("LEFT", dd, "LEFT", 8, 0)
        dd.label:SetPoint("RIGHT", dd, "RIGHT", -24, 0)
        dd.label:SetWordWrap(false)
        dd.caret = dd:CreateTexture(nil, "OVERLAY")
        dd.caret:SetSize(14, 14)
        dd.caret:SetPoint("RIGHT", dd, "RIGHT", -6, 0)
        dd.caret:SetTexture(FGT.Icon("chevron"))
        dd.prefix, dd.options, dd.rows = prefix, {}, {}

        local menu = CreateFrame("Frame", nil, host, "BackdropTemplate")
        menu:SetPoint("TOPLEFT", dd, "BOTTOMLEFT", 0, -2)
        menu:SetPoint("TOPRIGHT", dd, "BOTTOMRIGHT", 0, -2)
        menu:SetFrameLevel(host:GetFrameLevel() + 60)
        Etch(menu, { top = { 0.10, 0.09, 0.08 }, bottom = { 0.03, 0.03, 0.03 }, edge = { 0.78, 0.61, 0.10, 1 } }, 12)
        menu:EnableMouse(true)
        menu:Hide()
        FGT.AddDropShadow(menu)
        local catcher = CreateFrame("Button", nil, host)
        catcher:SetAllPoints(host)
        catcher:SetFrameLevel(host:GetFrameLevel() + 55)
        catcher:Hide()
        dd.menu, dd.catcher = menu, catcher

        local function Close()
            menu:Hide(); catcher:Hide()
            dd.caret:SetTexCoord(0, 1, 0, 1)
            dd:SetEtch(dd:IsMouseOver() and STYLE.btnHover or STYLE.button)
        end
        dd.Close = Close
        function dd:LabelFor(key)
            for _, o in ipairs(self.options) do
                if o.key == key then return o.short or o.label, o.color end
            end
        end
        function dd:SetValue(key)
            self.value = key
            local text, color = self:LabelFor(key)
            local c = color and string.format("|cff%02x%02x%02x", color[1] * 255, color[2] * 255, color[3] * 255) or ""
            self.label:SetText((self.prefix and ("|cffbdbdbd" .. self.prefix .. "|r  ") or "") .. c .. (text or "") .. (color and "|r" or ""))
        end
        function dd:SetOptions(options)
            self.options = options
            local y = 4
            local n = 0
            for _, o in ipairs(options) do
                if o.divider then
                    y = y + 7
                else
                    n = n + 1
                    local row = self.rows[n]
                    if not row then
                        row = CreateFrame("Button", nil, menu)
                        row:SetHeight(ROW)
                        row.hl = row:CreateTexture(nil, "BACKGROUND")
                        row.hl:SetTexture(SOLID)
                        row.hl:SetAllPoints(row)
                        ApplyHGradient(row.hl, C.ACCENT, C.ACCENT, 0.18, 0.02)
                        row.hl:Hide()
                        row.check = row:CreateTexture(nil, "OVERLAY")
                        row.check:SetTexture(FGT.Icon("check"))
                        row.check:SetSize(12, 12)
                        row.check:SetPoint("RIGHT", row, "RIGHT", -5, 0)
                        row.label = NewFontString(row, 11, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
                        row.label:SetPoint("LEFT", row, "LEFT", 4, 0)
                        row.label:SetWordWrap(false)
                        row.count = NewFontString(row, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
                        row.count:SetPoint("RIGHT", row, "RIGHT", -24, 0)
                        row:SetScript("OnEnter", function(r) r.hl:Show() end)
                        row:SetScript("OnLeave", function(r) r.hl:Hide() end)
                        row:SetScript("OnClick", function(r)
                            Close()
                            dd:SetValue(r.key)
                            if dd.onChange then dd.onChange(r.key) end
                        end)
                        self.rows[n] = row
                    end
                    row.key, row.option = o.key, o
                    row:ClearAllPoints()
                    row:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -y)
                    row:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -4, -y)
                    row.label:SetText(o.label)
                    row.count:SetText(o.count or "")
                    row.label:SetPoint("RIGHT", row, "RIGHT", o.count and -52 or -20, 0)
                    row:Show()
                    y = y + ROW
                end
            end
            for i = n + 1, #self.rows do self.rows[i]:Hide() end
            menu:SetHeight(y + 4)
        end
        local function Open()
            for _, row in ipairs(dd.rows) do
                if row:IsShown() then
                    local current = row.key == dd.value
                    row.check:SetShown(current)
                    local c = (current and C.ACCENT) or row.option.color or C.TEXT
                    row.label:SetTextColor(c[1], c[2], c[3])
                end
            end
            menu:Show(); catcher:Show()
            dd.caret:SetTexCoord(0, 1, 1, 0)
            dd:SetEtch(STYLE.btnHover)
        end
        dd:SetScript("OnClick", function() if menu:IsShown() then Close() else Open() end end)
        dd:SetScript("OnEnter", function(self) self:SetEtch(STYLE.btnHover) end)
        dd:SetScript("OnLeave", function(self) if not menu:IsShown() then self:SetEtch(STYLE.button) end end)
        catcher:SetScript("OnClick", Close)
        host:HookScript("OnHide", Close)
        return dd
    end
end

-- My Goals view: every goal on the tracker, or only the ones the
-- logged-in character can do (class, race and faction). A view only:
-- progress still counts every character. Session-only, like the
-- Materials drawer; it starts on This character after each reload
-- (Karl, 2026-11-11), and All goals is one pick away.
do
    local view = FGT.NewDropdown(listPanel, "Show:")
    FGT.myGoalsView = view
    view:SetPoint("TOPLEFT", listPanel, "TOPLEFT", 6, -6)
    view:SetPoint("TOPRIGHT", listPanel, "TOPRIGHT", -6, -6)
    sortBar:ClearAllPoints()
    sortBar:SetPoint("TOPLEFT", view, "BOTTOMLEFT", 0, -4)
    sortBar:SetPoint("TOPRIGHT", listPanel, "TOPRIGHT", -6 - 82, -32) -- room for the reverse arrow and Clear
    function FGT.RefreshViewOptions()
        local p = FGT.PlayerProfile()
        local who = "this character"
        local race = p.race and UnitRace and UnitRace("player")
        local class = p.class and UnitClass and UnitClass("player")
        if race and class then who = race .. " " .. class end
        view:SetOptions({
            { key = "all", label = "All goals" },
            { key = "me", label = "This character (" .. who .. ")", short = "This character" },
        })
        view:SetValue(view.value or "me")
    end
    FGT.RefreshViewOptions()
    local completed = CreateFrame("Button", nil, FGT.listSearch)
    FGT.completedGoalsBtn = completed
    completed:SetPoint("TOPLEFT", FGT.listSearch, "BOTTOMLEFT", 2, -3)
    completed:SetPoint("TOPRIGHT", FGT.listSearch, "BOTTOMRIGHT", -2, -3)
    completed:SetHeight(16)
    completed.text = NewFontString(completed, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
    completed.text:SetPoint("LEFT")
    function FGT.RefreshCompletedGoalsButton()
        completed.text:SetText(FGT.Setting("hideCompletedGoals") and "Show completed goals" or "Hide completed goals")
    end
    completed:SetScript("OnEnter", function(self) self.text:SetTextColor(C.TITLE[1], C.TITLE[2], C.TITLE[3]) end)
    completed:SetScript("OnLeave", function(self) self.text:SetTextColor(C.INK2[1], C.INK2[2], C.INK2[3]) end)
    completed:SetScript("OnClick", function()
        FGT.SetSetting("hideCompletedGoals", not FGT.Setting("hideCompletedGoals"))
        FGT.RefreshCompletedGoalsButton()
        listScrollObj.scroll:SetVerticalScroll(0)
        LayoutGoalList()
    end)
    listScrollObj.scroll:ClearAllPoints()
    listScrollObj.scroll:SetPoint("TOPLEFT", completed, "BOTTOMLEFT", -2, -4)
    listScrollObj.scroll:SetPoint("BOTTOMRIGHT", listPanel, "BOTTOMRIGHT", -10, 4)
    view.onChange = function()
        LayoutGoalList()
        -- keep the open goal in view; otherwise open the first one shown
        local first
        for _, g in ipairs(ActiveGoals()) do
            if FGT.MyGoalsShows(g) then
                if g.id == selectedId then first = nil break end
                first = first or g.id
            end
        end
        if first then FGT.SelectGoal(first)
        elseif selectedId and FGT.GoalById(selectedId) then
            FGT.RefreshStepView(FGT.GoalById(selectedId)) -- its other races' and classes' parts show or hide
        end
    end
end
do
    -- The race or class one part of a pick-your-parts goal is for, or nil when
    -- it suits anyone: an Epic Racial Mounts race (its pieces name the race), a
    -- class's armor set ("Druid - ...") or a Level Classes to 60 row.
    local function PartOwner(goal, key)
        if goal.sections then
            local section = goal.sections[key]
            if not section then return nil end
            if section.partRace == nil then
                local race = false
                for _, piece in ipairs(section.pieces or {}) do
                    local a = type(piece) == "table" and piece.auto
                    race = (type(piece) == "table" and piece.skipIfRace)
                        or (a and (a.forRace or (a.raceLevel and a.raceLevel.race))) or false
                    if race then break end
                end
                section.partRace = race
            end
            -- "Druid - Bloodfang Armor" names a class; "Human - Swift Steed" names a race
            local class = FGT.SectionClass(section.name)
            for _, c in ipairs(FGT.CLASSES) do
                if c.token == class then return section.partRace or nil, class end
            end
            return section.partRace or nil, nil
        end
        local entry = goal.steps and goal.steps[key]
        return nil, type(entry) == "table" and entry.autoClass or nil
    end

    -- This character view: a group goal's parts for another race or class stay
    -- hidden on the goal page (a Gnome Warlock sees only the Mechanostrider and
    -- the Warlock row). A view only; progress still counts every character.
    function FGT.PartForMe(goal, key)
        local view = FGT.myGoalsView
        if not (goal and goal.group) or not view or view.value ~= "me" then return true end
        local race, class = PartOwner(goal, key)
        if not race and not class then return true end
        local me = FGT.PlayerProfile()
        if race and me.race and race ~= me.race then return false end
        if class and me.class and class ~= me.class then return false end
        return true
    end

    -- False when every part picked for a group goal belongs to someone else.
    local function HasPartForMe(goal)
        if not goal.group then return true end
        local count = goal.sections and #goal.sections or (goal.steps and #goal.steps) or 0
        local any = false
        for key = 1, count do
            if PartSelected(goal, key) then
                any = true
                if FGT.PartForMe(goal, key) then return true end
            end
        end
        return not any
    end

    function FGT.MyGoalsShows(goal)
        local view = FGT.myGoalsView
        if FGT.Setting("hideCompletedGoals") then
            local done, total = GoalProgress(goal)
            if total > 0 and done >= total then return false end
        end
        return not view or view.value ~= "me" or (FGT.GoalFits(goal, FGT.PlayerProfile()) and HasPartForMe(goal))
    end
end
-- Closing mid-drag (Escape) must not leave the window stuck to the mouse.
main:HookScript("OnHide", function()
    if isMoving or isSizing then
        main:StopMovingOrSizing()
        resizeGrip:SetScript("OnUpdate", nil)
        FGT.sizeStart = nil
        FGT.mover:Hide()
        FGT.moveStart = nil
        isMoving, isSizing = false, false
        NormalizeAnchor()
        SavePosition()
    end
end)

-- Shared context line on the goal page and on its My Goals card.
function FGT.GoalEyebrow(goal, card)
    -- A Gear Planner set is the player's own, not a Library set: "GEAR SET · NAME", the name in
    -- the owner's class color, so sets for different characters read apart.
    if goal.plannerOwner then
        local c = ForeverGoalTrackerDB and ForeverGoalTrackerDB.characters and ForeverGoalTrackerDB.characters[goal.plannerOwner]
        local color = c and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.class or ""]
        local who = c and c.name and string.upper(c.name)
        if who and color and color.colorStr then who = "|c" .. color.colorStr .. who .. "|r" end
        return "GEAR SET" .. (who and ("  |cff77736a\194\183|r  " .. who) or "")
    end
    if card and goal.armorClass then
        return string.upper(goal.armorClass) .. " SET"
    end
    local category = goal.armorParent and goal.armorParent:match("^pvp_set_") and "PvP Set" or goal.category
    return string.upper(category) .. (goal.armorClass
        and ("  |cff77736a\194\183|r  " .. FGT.ArmorClassLabel(goal.armorClass)) or "")
        .. (goal.faction and not card and ("  |cff77736a\194\183|r  |cff"
            .. (goal.faction == "Horde" and "e8483d" or "408cff")
            .. string.upper(goal.faction) .. " ONLY|r") or "")
        .. (goal.classOnly and not card and ("  |cff77736a\194\183|r  "
            .. FGT.ArmorClassLabel(goal.classOnly):gsub("|r", " ONLY|r")) or "")
end

local function RefreshGoalList()
    -- first, so a goal finished just now already has its date below
    if FGT.CheckGoalCompletions then FGT.CheckGoalCompletions() end
    -- (a card that appears while the list is folded gets its rail marks now)
    local railed = FGT.ListIsRail and FGT.ListIsRail()
    for _, row in pairs(goalRows) do
        if railed and not row.rail and row:IsShown() then
            FGT.RailMarks(row); row.rail:SetAlpha(1); row.rail:Show()
            row.body:SetAlpha(0); row.body:Hide()
        end
        local done, total = GoalProgress(row.goal)
        local share = math.floor(FGT.GoalFraction(row.goal) * 1000 + 0.5) -- partial steps count
        row.bar:SetProgress(share, 1000)
        local isSelected = (row.goal.id == selectedId)
        local isNew = FGT.ApplyForeverLook(row, row.goal)
        if row.railBar then
            row.railBar:SetProgress(share, 1000)
            row.railBar:SetBlue(isNew and true or false)
        end
        if isNew then row.newChip:SetLabel(FGT.ForeverDot(12) .. isNew, C.FOREVER_LIGHT) end
        local finished = total > 0 and done == total
        local on = finished and FGT.CompletedOn(row.goal)
        local label = finished and (on and ("Completed " .. on) or "Completed") or FGT.GoalEyebrow(row.goal, true)
        -- a compact card carries the percentage on this line (its bar is a hairline)
        if row.compact and not finished and share > 0 then
            label = label .. "  |cff77736a\194\183|r  " .. math.max(1, math.floor(share / 10)) .. "%"
        end
        row.eyebrow:SetText(label)
        -- finished: the Library's finished card (Karl, 2026-11-03): grey words and date, no bar
        local eyebrowColor = (isSelected and not finished and (isNew and C.FOREVER_LIGHT or C.SELECTED_EYEBROW))
            or C.SUBTEXT
        row.eyebrow:SetTextColor(eyebrowColor[1], eyebrowColor[2], eyebrowColor[3])
        row.eyebrow:SetAlpha(finished and 0.65 or 1)
        row.name:SetAlpha(finished and 0.65 or 1)
        row.complete = finished
        if finished then
            row:SetEtch(STYLE.doneCard)
            row.name:SetTextColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        elseif isSelected then
            row:SetEtch(STYLE.rowSel)
            row.name:SetTextColor(1, 1, 1)
        else
            row:SetEtch(STYLE.row)
            row.name:SetTextColor(C.INK2[1], C.INK2[2], C.INK2[3])
        end
        -- the open goal: a very slow, faint streak around its border, like
        -- a picked interest tile (added the first time a card is opened;
        -- the comet code loads after this list's first draw)
        if isSelected and not row.comet and FGT.AddBorderComet then
            FGT.AddBorderComet(row, 2, 0.3, 10)
            row.comet.vis = 0 -- fades in
        end
        if row.comet then
            row.comet.on = isSelected
            -- gone at once from the card you left (a fade lingered there,
            -- Karl); the new one still fades in
            if not isSelected then row.comet.vis = 0 end
            row.comet.color = isNew and C.FOREVER_LIGHT or nil
        end
        local favs = ForeverGoalTrackerDB and ForeverGoalTrackerDB.favorites or {}
        local fav = favs[row.goal.id] and true or false
        row.star:SetShown(fav)
        if row.railStar then row.railStar:SetShown(fav); row.railStarShadow:SetShown(fav) end
        local showNew = isNew and not fav
        row.newChip:SetShown(showNew and true or false)
        if row.railNew then row.railNew:SetShown((isNew and not FGT.ForeverSeen(row.goal.id)) and true or false) end
        row.newChip:ClearAllPoints()
        row.newChip:SetPoint("TOPRIGHT", row.body, "TOPRIGHT", -8, -8)
        local rightInset = fav and 28 or (showNew and (row.newChip:GetWidth() + 14) or 8)
        -- the star and NEW chip sit on the top line: the label on a comfortable card, the name on a compact one
        row.eyebrow:SetPoint("RIGHT", row.compact and -8 or -rightInset, 0)
        row.name:SetPoint("RIGHT", row.compact and -rightInset or -8, 0)
        local complete = finished
        row.doneGlow:Hide()
        row.bigCheck:SetShown(complete)
        row.icon.tex:SetDesaturated(complete)
        row.icon.tex:SetAlpha(complete and 0.35 or 1)
        local rim = row.catColor
        if complete then
            local g = rim[1] * 0.3 + rim[2] * 0.59 + rim[3] * 0.11
            row.icon:SetBackdropBorderColor(g, g, g, 1)
        else
            row.icon:SetBackdropBorderColor(rim[1], rim[2], rim[3], 1)
        end
        -- no empty track on a goal not started yet (Karl, 2026-10-28): a quiet line on a
        -- comfortable card, nothing on a compact one
        local started = share > 0 or finished
        row.bar:SetShown(started and not finished) -- a finished card shows its date instead
        row.notStarted:SetShown(not started and not row.compact)
        -- the faction mark only on the card you are on or pointing at
        if row.factionWatermark then row.factionWatermark:SetShown(isSelected or row.hovered or false) end
        FGT.CheckCelebration(row, "card_" .. row.goal.id, complete, FGT.CelebrateRow)
    end
    if FGT.Setting("hideCompletedGoals") and LayoutGoalList then LayoutGoalList() end
end

local SelectGoal -- forward declare

local yStart = -8
FGT.ROW_H = 72 -- eyebrow/completion date, name, then progress bar
FGT.ROW_H_COMPACT = 48 -- name, then the label with the percentage (Settings: Goal cards)
local function RowH() return FGT.Setting("cardDensity") == "compact" and FGT.ROW_H_COMPACT or FGT.ROW_H end
-- Lays a card out for the chosen density (Karl, 2026-10-28). Comfortable: a 50px icon, the
-- label, the name, and the bar level with the icon's bottom. Compact: a 32px icon, the name,
-- the label with the percentage under it, and the bar as a thin line along the card's bottom.
function FGT.StyleGoalRow(row)
    local compact = FGT.Setting("cardDensity") == "compact"
    local size = compact and 32 or 50
    row.compact = compact
    row:SetHeight(RowH())
    row.icon:SetSize(size, size)
    row.icon.shade:SetHeight(math.floor(size * 0.45))
    row.icon:ClearAllPoints()
    row.icon:SetPoint("TOPLEFT", row, "TOPLEFT", 10, compact and -8 or -11)
    row.bigCheck:SetScale(size / 50)
    -- the faction mark a little smaller on the slimmer card (Karl, 2026-10-28; same crop, scaled)
    if row.factionWatermark then row.factionWatermark:SetSize(compact and 62 or 73, compact and 56 or 66) end
    row.name:ClearAllPoints(); row.eyebrow:ClearAllPoints(); row.bar:ClearAllPoints()
    -- a step smaller on compact cards (Karl's in-game review, 2026-10-28)
    FGT.RegisterFont(row.name, "body", compact and 12 or 13, "", true)
    FGT.RegisterFont(row.eyebrow, "body", compact and 8 or 9, "", true)
    local barH = compact and 4 or 6 -- compact: a 2px fill inside the track's 1px rim
    row.bar:SetHeight(barH)
    if FGT.Bars and FGT.Bars.Resize then FGT.Bars.Resize(row.bar, barH) end
    if compact then
        row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 9, -3)
        row.eyebrow:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -5)
        row.bar:SetPoint("BOTTOMLEFT", row.body, "BOTTOMLEFT", 3, 3)
        row.bar:SetPoint("RIGHT", row.body, "RIGHT", -3, 0)
    else
        row.eyebrow:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 9, 0)
        row.name:SetPoint("TOPLEFT", row.eyebrow, "BOTTOMLEFT", 0, -7)
        row.bar:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 9, 1)
        row.bar:SetPoint("RIGHT", row.body, "RIGHT", -10, 0)
    end
    row.eyebrow:SetPoint("RIGHT", -8, 0)
    row.name:SetPoint("RIGHT", -8, 0)
end
function FGT.EnsureGoalRow(goal, i)
    if goalRows[goal.id] then return goalRows[goal.id] end
    i = i or 1
    local row = CreateFrame("Button", nil, listContent, "BackdropTemplate")
    row:SetPoint("TOPLEFT", listContent, "TOPLEFT", 6, yStart - (i - 1) * (RowH() + 4))
    row:SetPoint("RIGHT", listContent, "RIGHT", -2, 0)
    row:SetHeight(RowH())
    row.goal = goal
    Etch(row, STYLE.row, 12)
    -- Everything right of the icon (text, bar, star, NEW chip, faction mark)
    -- lives in `body`, inside a clip frame at the card's edge. When the list
    -- folds to its icon rail (Rail.lua), the card narrows, body keeps its open
    -- width, and the clip trims it from the right as it fades: the card
    -- closes like a lid instead of squeezing its text.
    row.clip = CreateFrame("Frame", nil, row)
    row.clip:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.clip:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -3, 0)
    if row.clip.SetClipsChildren then row.clip:SetClipsChildren(true) end
    row.body = CreateFrame("Frame", nil, row.clip)
    row.body:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.body:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
    FGT.AddFactionCardEtch(row, goal.faction, row.body)

    -- Item icon, rimmed in the category's quality color.
    local catColor = FGT.categoryColors[goal.category] or C.ACCENT
    row.icon = NewIcon(row, 50) -- bottom lines up with the third text line
    row.icon:SetPoint("TOPLEFT", row, "TOPLEFT", 10, -11)
    row.icon:SetIcon(FGT.GoalIcon(goal), catColor)

    row.eyebrow = NewFontString(row.body, 9, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    row.eyebrow:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 9, 0)
    row.eyebrow:SetPoint("RIGHT", -8, 0)
    row.eyebrow:SetJustifyH("LEFT")
    row.eyebrow:SetText(FGT.GoalEyebrow(goal, true))
    row.eyebrow:SetWordWrap(false)
    row.eyebrow:SetNonSpaceWrap(false)

    row.name = NewFontString(row.body, 13, "", C.INK2[1], C.INK2[2], C.INK2[3])
    row.name:SetPoint("TOPLEFT", row.eyebrow, "BOTTOMLEFT", 0, -7)
    row.name:SetPoint("RIGHT", -8, 0)
    row.name:SetJustifyH("LEFT")
    -- the list uses the goal's short name; the full name shows on the right
    row.name:SetText(goal.short or goal.name)
    row.name:SetWordWrap(false)
    row.name:SetNonSpaceWrap(false)
    row.name:SetShadowColor(0, 0, 0, 1)
    row.name:SetShadowOffset(1, -1)

    -- Forever-only goals: a blue NEW chip with the Forever logo.
    row.newChip = NewChip(row.body, 8)
    row.newChip:SetPoint("TOPRIGHT", row.body, "TOPRIGHT", -8, -8)
    row.newChip:SetLabel(FGT.ForeverDot(12) .. "NEW", C.FOREVER_LIGHT)
    row.newChip:SetBackdrop(nil)
    FGT.AddForeverPulse(row.newChip)
    row.newChip:Hide()

    -- Finished goals: a big green check over the greyed-out icon, with
    -- a soft shadow under it. It pops in wrapped in a green glow that
    -- settles into the shadow (FGT.CelebrateRow).
    row.catColor = catColor
    row.bigCheck = CreateFrame("Frame", nil, row)
    row.bigCheck:SetSize(50, 50)
    row.bigCheck:SetPoint("CENTER", row.icon, "CENTER", 0, 0)
    row.bigCheck:SetFrameLevel(row.icon:GetFrameLevel() + 2)
    for _, part in ipairs({
        { "checkShadow", "BACKGROUND", 40, 1, -2, { 0, 0, 0 }, 0.75, "BLEND" },
        { "checkGlow", "BORDER", 54, 0, 0, { 0.55, 1.00, 0.40 }, 0, "ADD" },
        { "checkMark", "ARTWORK", 36, 0, 0, { 0.45, 0.95, 0.30 }, 1, "BLEND" },
    }) do
        local t = row.bigCheck:CreateTexture(nil, part[2])
        t:SetTexture(FGT.Icon("check-white"))
        t:SetDesaturated(true)
        t:SetSize(part[3] * 0.72, part[3] * 0.72)
        t:SetPoint("CENTER", part[4], part[5] + 1)
        t:SetVertexColor(part[6][1], part[6][2], part[6][3])
        t:SetAlpha(part[7])
        t:SetBlendMode(part[8])
        row[part[1]] = t
    end
    row.bigCheck:Hide()
    FGT.AddCelebrationFX(row, 3, 64)

    -- gold star in the top-right corner of favorited goals
    row.star = row.body:CreateTexture(nil, "OVERLAY")
    row.star:SetTexture(FGT.Icon("star")) -- Karl's painted gold star
    row.star:SetSize(15, 15)
    row.star:SetPoint("TOPRIGHT", row.body, "TOPRIGHT", -8, -8)
    row.star:Hide()

    -- Last line, level with the icon's bottom: progress, including the
    -- full bar on completed goals. Their date replaces the eyebrow.
    row.bar = NewBar(row.body, 6) -- 6 tall, one plain bar (progress bar redesign, 2026-10-26)
    row.bar:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 9, 1)
    row.bar:SetPoint("RIGHT", row.body, "RIGHT", -10, 0)
    row.bar.label:Hide()
    -- in the bar's place until the goal is started (a comfortable card only)
    row.notStarted = NewFontString(row.body, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    row.notStarted:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 9, -1)
    row.notStarted:SetText("Not started")
    row.notStarted:Hide()

    -- (the icon rail's own marks, row.rail, are made by Rail.lua the first
    -- time a card folds: most cards in the catalog are never shown)

    row:SetScript("OnEnter", function(self)
        self.hovered = true
        if self.factionWatermark then self.factionWatermark:Show() end
        if self.goal.id ~= selectedId then
            self:SetEtch(self.complete and STYLE.doneCard or STYLE.rowHover)
            self.name:SetTextColor(1, 1, 1)
        end
        -- level with the hovered card's top, not above it (ANCHOR_RIGHT sat beside
        -- the card above, Karl 2026-10-14)
        GameTooltip:SetOwner(self, "ANCHOR_NONE")
        GameTooltip:ClearAllPoints()
        GameTooltip:SetPoint("TOPLEFT", self, "TOPRIGHT", 8, 0)
        GameTooltip:AddLine(self.goal.name)
        -- (folded into the icon rail, the card shows this same full tooltip: Karl,
        -- 2026-10-14, replacing the earlier name-only one)
        local gc = FGT.categoryColors[self.goal.category] or C.ACCENT
        GameTooltip:AddLine(self.goal.category, gc[1], gc[2], gc[3])
        local dc = FGT.difficultyColors[self.goal.difficulty] or C.SUBTEXT
        GameTooltip:AddLine(self.goal.difficulty or "", dc[1], dc[2], dc[3])
        if self.goal.timeEstimate then
            GameTooltip:AddLine(self.goal.timeEstimate, C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
        end
        local fnote = FGT.ForeverNote(self.goal, true)
        if fnote then GameTooltip:AddLine(fnote, C.FOREVER[1], C.FOREVER[2], C.FOREVER[3], true) end
        local fresh = FGT.PlannerFreshness and FGT.PlannerFreshness(self.goal)
        if fresh then GameTooltip:AddLine(fresh, C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true) end
        local d, t = GoalProgress(self.goal)
        if t > 0 and d == t then
            local on = FGT.CompletedOn(self.goal)
            GameTooltip:AddLine(on and ("Completed " .. on) or "Complete", C.DONE[1], C.DONE[2], C.DONE[3])
        else
            GameTooltip:AddLine(FGT.StepCountText(self.goal), C.INK2[1], C.INK2[2], C.INK2[3])
        end
        GameTooltip:AddLine("Right-click for options", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(self)
        self.hovered = false
        RefreshGoalList()
        GameTooltip:Hide()
    end)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            GameTooltip:Hide()
            FGT.OpenGoalMenu(self)
        else
            SelectGoal(self.goal.id)
        end
    end)

    FGT.StyleGoalRow(row)
    goalRows[goal.id] = row
    return row
end
for i, goal in ipairs(FGT.goals) do FGT.EnsureGoalRow(goal, i) end

LayoutGoalList = function()
    if FGT.RefreshCompletedGoalsButton then FGT.RefreshCompletedGoalsButton() end
    -- the My Goals view (All goals / This character) narrows what's listed
    local sorted = {}
    for _, g in ipairs(ActiveGoals()) do
        local q = FGT.listQuery or ""
        local hay = (g.name .. " " .. (g.short or "") .. " " .. (g.category or "")):lower()
        if (not FGT.MyGoalsShows or FGT.MyGoalsShows(g)) and (q == "" or hay:find(q, 1, true)) then sorted[#sorted + 1] = g end
    end
    local shown = {}
    for _, g in ipairs(sorted) do shown[g.id] = true end
    for _, g in ipairs(FGT.goals) do
        if goalRows[g.id] then goalRows[g.id]:SetShown(shown[g.id] and true or false) end
    end
    -- Favorites first, then your Gear Planner sets, then the rest; each group follows the sort.
    -- A favorited gear set stays with the favorites: the star is the player's own choice.
    local mode = sortModes[sortModeIndex].key
    -- (this also runs once at load, before the saved variables exist)
    local favs = ForeverGoalTrackerDB and ForeverGoalTrackerDB.favorites or {}
    local function Group(g) return favs[g.id] and 1 or (g.plannerOwner and 2 or 3) end
    table.sort(sorted, function(a, b)
        local ga, gb = Group(a), Group(b)
        if ga ~= gb then return ga < gb end
        if sortDesc then return CompareGoals(mode, b, a) end
        return CompareGoals(mode, a, b)
    end)

    -- A thin gold divider between groups, brightest in the middle and fading out toward both
    -- ends. One per boundary (favorites | gear sets | the rest).
    FGT.favDividers = FGT.favDividers or {}
    local dividers = FGT.favDividers
    for _, d in ipairs(dividers) do d:Hide() end
    local used = 0
    local function NextDivider()
        used = used + 1
        local divider = dividers[used]
        if not divider then
            divider = CreateFrame("Frame", nil, listContent)
            divider:SetHeight(1)
            local l, r = divider:CreateTexture(nil, "ARTWORK"), divider:CreateTexture(nil, "ARTWORK")
            for _, t in ipairs({ l, r }) do t:SetTexture(SOLID); t:SetHeight(1) end
            l:SetPoint("LEFT"); l:SetPoint("RIGHT", divider, "CENTER")
            r:SetPoint("LEFT", divider, "CENTER"); r:SetPoint("RIGHT")
            ApplyHGradient(l, C.GOLD2, C.GOLD2, 0, 0.45)
            ApplyHGradient(r, C.GOLD2, C.GOLD2, 0.45, 0)
            dividers[used] = divider
        end
        return divider
    end
    FGT.favDivider = dividers[1]

    -- The gear sets group opens with a header that folds it (Karl, 2026-12-11), saved as
    -- DB.gearSetsFolded. A favorited set stays with the favorites and never folds. Folded
    -- cards still count as listed for the Filters count: folding is not a filter.
    local header = FGT.gearSetsHeader
    if not header then
        header = CreateFrame("Button", nil, listContent)
        header:SetHeight(22)
        header.caret = header:CreateTexture(nil, "OVERLAY")
        header.caret:SetTexture(FGT.Icon("chevron"))
        header.caret:SetSize(12, 12)
        header.body = CreateFrame("Frame", nil, header)
        header.body:SetAllPoints()
        header.label = NewFontString(header.body, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
        header.label:SetText("Gear sets")
        header.label:SetPoint("LEFT", header, "LEFT", 30, 0)
        header.count = NewFontString(header.body, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        header.count:SetPoint("LEFT", header.label, "RIGHT", 0, 0)
        header.line = header.body:CreateTexture(nil, "ARTWORK")
        header.line:SetTexture(SOLID); header.line:SetHeight(1)
        header.line:SetPoint("LEFT", header.count, "RIGHT", 8, 0)
        header.line:SetPoint("RIGHT", header, "RIGHT", -10, 0)
        ApplyHGradient(header.line, C.GOLD2, C.GOLD2, 0.45, 0)
        local function Paint(self)
            local c = self:IsMouseOver() and C.TITLE or C.INK2
            self.label:SetTextColor(c[1], c[2], c[3])
            self.caret:SetVertexColor(c[1], c[2], c[3])
        end
        header:SetScript("OnEnter", function(self)
            Paint(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("Gear sets", C.TITLE[1], C.TITLE[2], C.TITLE[3])
            GameTooltip:AddLine(ForeverGoalTrackerDB.gearSetsFolded and "Click: Show your gear sets" or "Click: Collapse your gear sets",
                C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
            GameTooltip:Show()
        end)
        header:SetScript("OnLeave", function(self) Paint(self); GameTooltip:Hide() end)
        header:SetScript("OnClick", function(self)
            if not ForeverGoalTrackerDB then return end
            ForeverGoalTrackerDB.gearSetsFolded = not ForeverGoalTrackerDB.gearSetsFolded or nil
            GameTooltip:Hide()
            LayoutGoalList()
            RefreshGoalList()
            if self:IsMouseOver() then self:GetScript("OnEnter")(self) end
        end)
        FGT.gearSetsHeader = header
    end
    local folded = ForeverGoalTrackerDB and ForeverGoalTrackerDB.gearSetsFolded or false
    local sets = 0
    for _, g in ipairs(sorted) do if Group(g) == 2 then sets = sets + 1 end end
    header:Hide()
    local rail = FGT.ListIsRail and FGT.ListIsRail()
    header.body:SetShown(not rail)
    header.caret:ClearAllPoints()
    if rail then header.caret:SetPoint("CENTER") else header.caret:SetPoint("LEFT", header, "LEFT", 12, 0) end
    -- the chevron art points down: down while open, right while folded
    header.caret:SetRotation(folded and math.pi / 2 or 0)
    header.count:SetText(folded and ("  ·  " .. sets) or "")

    local y = yStart
    local prev -- the group of the last thing placed
    for i, g in ipairs(sorted) do
        local row = goalRows[g.id]
        local group = Group(g)
        if group == 2 and prev ~= 2 then
            if i > 1 then y = y - 6 end
            header:ClearAllPoints()
            header:SetPoint("TOPLEFT", listContent, "TOPLEFT", 6, y)
            header:SetPoint("RIGHT", listContent, "RIGHT", -2, 0)
            header:Show()
            y = y - 26
            prev = 2
        elseif prev and prev ~= group then
            y = y - 6
            local divider = NextDivider()
            divider:ClearAllPoints()
            divider:SetPoint("TOPLEFT", listContent, "TOPLEFT", 16, y)
            divider:SetPoint("RIGHT", listContent, "RIGHT", -12, 0)
            divider:Show()
            y = y - 11
        end
        prev = group
        if row then row.foldedAway = nil end
        if group == 2 and folded then
            if row then row:Hide(); row.foldedAway = true end
        elseif row then
            if g.group then row.icon.tex:SetTexture(ResolveIcon(FGT.GoalIcon(g))) end -- race-matched thumbnail
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", listContent, "TOPLEFT", 6, y)
            row:SetPoint("RIGHT", listContent, "RIGHT", -2, 0) -- 12 from the list's edge each side, like the left
        end
        if not (group == 2 and folded) then y = y - (RowH() + 4) end
    end

    -- "Find your next goal" after the last card (built after this runs at load)
    local fm = FGT.FindMoreButton and FGT.FindMoreButton()
    if fm then
        -- hidden in demos (keeps shots 1 to 4 as they are) unless the scene shows it
        local show = #sorted > 0 and (FGT.listQuery or "") == "" and (FGT.demoFind or not (ForeverGoalTrackerDB and ForeverGoalTrackerDB.demoBackup))
        fm:SetShown(show)
        if show then
            y = y - 8
            fm:ClearAllPoints()
            fm:SetPoint("TOPLEFT", listContent, "TOPLEFT", 6, y)
            fm:SetPoint("RIGHT", listContent, "RIGHT", -2, 0)
            y = y - (fm:GetHeight() + 10)
        end
    end

    -- nothing fits this character: say so instead of an empty list
    if not FGT.viewEmpty then
        FGT.viewEmpty = NewFontString(listContent, 11, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        FGT.viewEmpty:SetPoint("TOPLEFT", listContent, "TOPLEFT", 14, yStart - 10)
        FGT.viewEmpty:SetPoint("RIGHT", listContent, "RIGHT", -14, 0)
    end
    FGT.viewEmpty:SetText((FGT.listQuery or "") ~= "" and "No goals match your search."
        or FGT.Setting("hideCompletedGoals") and "No goals match this view. Try Show completed goals or Show: All goals."
        or "None of your goals fit this character. Show: All goals lists them all.")
    FGT.viewEmpty:SetShown(#sorted == 0 and #ActiveGoals() > 0)

    -- the cards' own height, not padded to the view: a view that shrinks for a moment (the
    -- list's header growing as it slides open) must not see a list too long and show the bar
    local totalListHeight = -y
    listContent:SetHeight(math.max(totalListHeight, 1))
    listScrollObj:Update()
    if FGT.Rail then FGT.Rail:UpdateFilter() end
end

FGT.LayoutGoalList = LayoutGoalList
-- Settings: Goal cards, and once at login with the saved choice.
function FGT.ApplyCardDensity()
    for _, row in pairs(goalRows) do FGT.StyleGoalRow(row) end
    if FGT.emptyUI and FGT.emptyUI.StyleCards then FGT.emptyUI.StyleCards() end
    if FGT.Rail and FGT.Rail.Density then FGT.Rail:Density() end
    LayoutGoalList()
    RefreshGoalList()
end
-- Narrow bridge for Rail.lua (the goals list folding to its icon rail).
FGT.RailUI = {
    list = listPanel, scroll = listScrollObj, content = listContent, rows = goalRows,
    sortBar = sortBar, sortMenu = sortMenu, layout = LayoutGoalList, refresh = RefreshGoalList,
}
UpdateSortLabel()
LayoutGoalList()

-- ============================================================
-- Detail panel contents
-- ============================================================
-- Small uppercase category label in its category color, above the title
-- (the site's tooltip "small" style).
-- Large item icon at the top-left of the goal page.
-- A real scroll viewport clips all goal widgets to the panel. On short
-- windows the header and steps scroll together; taller windows retain the
-- familiar fixed banner and independently scrolling steps.
do
    local view = CreateScrollArea(detailPanel, nil, 50)
    view.scroll:SetPoint("TOPLEFT", detailPanel, "TOPLEFT", 4, -4)
    view.scroll:SetPoint("BOTTOMRIGHT", detailPanel, "BOTTOMRIGHT", -10, 4)
    view.content:SetHeight(600)
    view:Finalize()
    view.scroll:HookScript("OnHide", function()
        view.trackHit:Hide(); view.fadeTop:Hide(); view.fadeBottom:Hide()
    end)
    view.scroll:HookScript("OnShow", function() view:Update() end)
    FGT.detailViewport, FGT.detailBody = view, view.content
end

local DETAIL_ICON = 70
FGT.DETAIL_NARROW = 400 -- below this page width the header stacks (FGT.LayoutGoalBanner)
-- The goal's bar runs along the top of the page, above the icon and title, with the same gap
-- above the title block (to the bar) and below it (to the steps). Karl chose this from the
-- segment mockups (option D, 2026-10-26); the title block used to start 24 from the top.
FGT.GOAL_BAR_TOP, FGT.GOAL_BAR_HEIGHT, FGT.GOAL_HEAD_GAP = 10, 9, 24
FGT.DETAIL_TOP = FGT.GOAL_BAR_TOP + FGT.GOAL_BAR_HEIGHT + FGT.GOAL_HEAD_GAP
local detailIcon = NewIcon(FGT.detailBody, DETAIL_ICON)
detailIcon:SetPoint("TOPLEFT", 22, -FGT.DETAIL_TOP)
-- Goals with one final reward (weapons, mounts): hovering the big icon
-- shows that item, compared with what you're wearing (Karl). The reward
-- is the goal's `rewardItem`, or the first item of its `completeWith`.
detailIcon:EnableMouse(true)
detailIcon:SetScript("OnEnter", function(self)
    local id = FGT.detailReward
    if id then FGT.ShowItemTip(self, id, nil, FGT.detailRewardName, true)
    elseif FGT.detailSet then
        -- an armor set: the icon tries on the whole set
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(FGT.detailRewardName, C.TITLE[1], C.TITLE[2], C.TITLE[3])
        GameTooltip:AddLine("Ctrl-click: try on the whole set", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
        GameTooltip:Show()
    end
end)
detailIcon:SetScript("OnLeave", function() GameTooltip:Hide() end)
detailIcon:SetScript("OnMouseUp", function(_, button)
    if FGT.detailReward then FGT.PreviewItemClick(FGT.detailReward, button)
    elseif FGT.detailSet then FGT.PreviewSetClick(FGT.detailSet, button) end
end)

local detailTag = NewFontString(FGT.detailBody, 10, "", C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
detailTag:SetPoint("TOPLEFT", detailIcon, "TOPRIGHT", 12, -1)

local detailTitle = NewTitleString(FGT.detailBody, 20)
detailTitle:SetPoint("TOPLEFT", detailTag, "BOTTOMLEFT", 0, -8)
detailTitle:SetPoint("RIGHT", -22, 0)
detailTitle:SetWordWrap(true)

-- Difficulty + time estimate as two chips.
local detailDiffChip = NewChip(FGT.detailBody, 9)
detailDiffChip:SetPoint("TOPLEFT", detailIcon, "BOTTOMLEFT", 0, -20)

local detailTimeChip = NewChip(FGT.detailBody, 9)
detailTimeChip:SetPoint("LEFT", detailDiffChip, "RIGHT", 10, 0)

local detailNote = NewFontString(FGT.detailBody, 12, "", C.INK2[1], C.INK2[2], C.INK2[3])
detailNote:SetPoint("TOPLEFT", detailDiffChip, "BOTTOMLEFT", 0, -24)
detailNote:SetPoint("RIGHT", -22, 0)
detailNote:SetWordWrap(true)
detailNote:SetJustifyH("LEFT")

-- Personal notes are separate from the Library's description and progress.
do
    local n = CreateFrame("Frame", nil, FGT.detailBody)
    n:EnableMouse(false) -- display only; the note icon is the sole editor entry point
    n:SetPoint("TOPLEFT", detailNote, "BOTTOMLEFT", 0, -10)
    n:SetPoint("RIGHT", FGT.detailBody, "RIGHT", -22, 0)
    n.text = NewFontString(n, 11, "", C.INK2[1], C.INK2[2], C.INK2[3])
    n.text:SetPoint("TOPLEFT")
    n.text:SetPoint("RIGHT")
    n.text:SetWordWrap(true)
    n.text:SetJustifyH("LEFT")
    n:Hide()
    FGT.personalNote = n

    function FGT.GoalNote(goal)
        local notes = ForeverGoalTrackerDB and ForeverGoalTrackerDB.notes
        local text = notes and goal and notes[goal.id]
        return type(text) == "string" and text or ""
    end

    function FGT.SetGoalNote(goal, text)
        local DB = ForeverGoalTrackerDB
        if not (DB and goal and FGT.GoalById(goal.id)) then return end
        text = (text or ""):gsub("\r", ""):match("^%s*(.-)%s*$")
        DB.notes = DB.notes or {}
        DB.notes[goal.id] = text ~= "" and text or nil
        if selectedId == goal.id then SelectGoal(goal.id, true) end
    end

    local b = CreateFrame("Button", nil, FGT.detailBody)
    b:SetSize(22, 22)
    FGT.detailNoteBtn = b
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetTexture(FGT.Icon("note-white"))
    b.icon:SetSize(15, 15)
    b.icon:SetPoint("CENTER")
    function FGT.StyleNoteButton(on)
        local c = on and C.ACCENT or C.SUBTEXT
        b.icon:SetVertexColor(c[1], c[2], c[3], on and 1 or 0.8)
    end
    b:SetScript("OnEnter", function(self)
        FGT.StyleNoteButton(true)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(FGT.GoalNote(self.goal) ~= "" and "Edit personal note" or "Add personal note", C.TITLE[1], C.TITLE[2], C.TITLE[3])
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() FGT.StyleNoteButton(); GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self) if self.goal then FGT.OpenNoteCard(self.goal) end end)
    FGT.StyleNoteButton(false) -- same grey/rest and gold/hover as Edit goal

    function FGT.LayoutPersonalNote(goal)
        local text = FGT.GoalNote(goal)
        b.goal = goal
        b:SetShown(goal ~= nil)
        FGT.StyleNoteButton()
        n:SetShown(text ~= "")
        if text == "" then return detailNote end
        -- User text stays literal, even if it contains WoW formatting codes.
        n.text:SetWidth(math.max(120, FGT.detailBody:GetWidth() - 44))
        n.text:SetText("|cffcc9e29NOTE:|r " .. text:gsub("|", "||"))
        n:SetHeight(math.max(14, math.ceil(n.text:GetStringHeight())))
        return detailNote
    end

    function FGT.CloseNoteCard(instant)
        local T = FGT.noteCard
        if not T then return end
        local W = FGT.welcome
        if instant ~= true and T:IsShown() and T.greyActive and W.Motion() ~= "off" then
            if T.closing then return end
            T.closing = true
            T.box:ClearFocus()
            W.Tween("noteOpen", nil)
            local alpha, scale, shade = T:GetAlpha(), T:GetScale(), T.greyAmount or 1
            W.Tween("noteClose", 0.18, function(p)
                local e = W.EaseOut(p)
                T:SetAlpha(alpha * (1 - e))
                T.shadow:SetAlpha(alpha * (1 - e))
                T:SetScale(W.Motion() == "full" and scale * (1 - 0.015 * e) or 1)
                T.greyAmount = shade * (1 - e)
                T.dim:SetVertexColor(0, 0, 0, 0.72 * T.greyAmount)
                W.SetGrey(T.greyAmount)
            end, function() FGT.CloseNoteCard(true) end)
            return
        end
        if W and W.Tween then W.Tween("noteOpen", nil); W.Tween("noteClose", nil) end
        if T.greyActive then W.Grey(false) end
        T.greyActive, T.greyAmount, T.closing = nil, nil, nil
        T.box:ClearFocus(); T:Hide(); T.catcher:Hide(); T.goal = nil
        T:SetAlpha(1); T:SetScale(1)
        if T.shadow then T.shadow:SetAlpha(1) end
    end

    function FGT.SaveNoteCard()
        local T = FGT.noteCard
        if not (T and T.goal) or T.closing then return end
        local goal, text = T.goal, T.box:GetText()
        if not (text and text:find("%S")) then return end
        FGT.CloseNoteCard(true) -- restore colors before redrawing the saved note
        FGT.SetGoalNote(goal, text)
    end

    function FGT.DeleteNoteCard()
        local T = FGT.noteCard
        if not (T and T.goal) or T.closing then return end
        local goal = T.goal
        FGT.CloseNoteCard(true)
        FGT.SetGoalNote(goal, "")
    end

    function FGT.StyleNoteControls()
        local T = FGT.noteCard
        if not (T and T.save) then return end
        local hasText = (T.box:GetText() or ""):find("%S") ~= nil
        -- Count UTF-8 characters, rather than bytes, for accented text too.
        local _, count = (T.box:GetText() or ""):gsub("[^\128-\191]", "")
        T.hint:SetText(string.format("%d / 240 characters", count))
        T.save.gold = hasText
        T.save:SetEnabled(hasText)
        local hover = T.save:IsMouseOver()
        T.save:SetEtch(hasText and (hover and STYLE.goldHover or STYLE.rowSel) or STYLE.muted)
        T.save.text:SetTextColor(unpack(hasText and (hover and { 1, 0.95, 0.75 } or C.TITLE) or C.SUBTEXT))
        local saved = FGT.GoalNote(T.goal) ~= ""
        T.delete:SetEnabled(saved)
        T.delete:SetEtch(saved and (T.delete:IsMouseOver() and STYLE.dangerHv or STYLE.button) or STYLE.muted)
        local c = saved and { 1, 0.5, 0.42 } or C.SUBTEXT
        T.delete.text:SetTextColor(c[1], c[2], c[3])
    end

    function FGT.OpenNoteCard(goal)
        FGT.CloseNoteCard(true)
        GameTooltip:Hide()
        if FGT.CloseTargetCard then FGT.CloseTargetCard() end
        local T = FGT.noteCard
        if not T then
            T = CreateFrame("Frame", nil, main, "BackdropTemplate")
            FGT.noteCard = T
            T:SetSize(330, 270)
            T:SetFrameLevel(main:GetFrameLevel() + 60)
            T:SetClampedToScreen(true)
            T:EnableMouse(true)
            Etch(T, STYLE.rowSel, 12)
            FGT.AddDropShadow(T, 64, 0.85, 8, 10) -- broad, soft and dark behind the note card
            T.catcher = CreateFrame("Button", nil, main)
            T.catcher:SetAllPoints(main)
            T.catcher:SetFrameLevel(main:GetFrameLevel() + 55)
            T.catcher:RegisterForClicks("AnyUp")
            T.catcher:EnableMouseWheel(true)
            T.catcher:SetScript("OnMouseWheel", function() end)
            T.catcher:SetScript("OnClick", FGT.CloseNoteCard)
            T.dim = T.catcher:CreateTexture(nil, "BACKGROUND")
            T.dim:SetTexture(SOLID)
            T.dim:SetPoint("TOPLEFT", 4, -4)
            T.dim:SetPoint("BOTTOMRIGHT", -4, 4)
            T.dim:SetVertexColor(0, 0, 0, 0.72) -- same dark layer as the welcome wizard
            T.close = CreateFrame("Button", nil, T)
            T.close:SetSize(20, 20)
            T.close:SetPoint("TOPRIGHT", -10, -10)
            T.close:SetScript("OnClick", FGT.CloseNoteCard)
            FGT.IconButton(T.close, "close", 13)
            T.title = NewTitleString(T, 13)
            T.title:SetPoint("TOPLEFT", 14, -14)
            T.title:SetPoint("RIGHT", T, "RIGHT", -42, 0)
            T.title:SetText("Add personal note")
            T.sub = NewFontString(T, 10, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
            T.sub:SetPoint("TOPLEFT", T.title, "BOTTOMLEFT", 0, -6)
            T.sub:SetPoint("RIGHT", T, "RIGHT", -14, 0)
            T.sub:SetWordWrap(true)
            T.sub:SetJustifyH("LEFT")
            T.field = CreateFrame("Frame", nil, T, "BackdropTemplate")
            T.field:SetPoint("TOPLEFT", T.sub, "BOTTOMLEFT", 0, -12)
            T.field:SetPoint("BOTTOMRIGHT", T, "BOTTOMRIGHT", -14, 65)
            Skin(T.field, { 0, 0, 0, 0.6 }, C.BOX_RING)
            T.scroll = CreateFrame("ScrollFrame", nil, T.field)
            T.scroll:SetPoint("TOPLEFT", 4, -4)
            T.scroll:SetPoint("BOTTOMRIGHT", -4, 4)
            T.box = CreateFrame("EditBox", nil, T.scroll)
            T.box:SetWidth(294)
            T.box:SetHeight(110)
            T.scroll:SetScrollChild(T.box)
            T.box:SetMultiLine(true)
            T.box:SetAutoFocus(false)
            FGT.RegisterFont(T.box, "body", 12, "")
            T.box:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3])
            T.box:SetTextInsets(8, 8, 8, 8)
            T.box:SetMaxLetters(240)
            T.box:SetScript("OnEscapePressed", FGT.CloseNoteCard)
            T.box:SetScript("OnTextChanged", FGT.StyleNoteControls)
            T.scroll:EnableMouseWheel(true)
            T.scroll:SetScript("OnMouseWheel", function(self, delta)
                self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScrollRange(), self:GetVerticalScroll() - delta * 24)))
            end)
            T.scroll:SetScript("OnSizeChanged", function(self) T.box:SetWidth(self:GetWidth()) end)
            T.box:SetScript("OnCursorChanged", function(_, _, y, _, height)
                local top = -y
                local current = T.scroll:GetVerticalScroll()
                local bottom = top + height + 8
                if top < current then T.scroll:SetVerticalScroll(math.max(0, top))
                elseif bottom > current + T.scroll:GetHeight() then
                    T.scroll:SetVerticalScroll(math.max(0, bottom - T.scroll:GetHeight()))
                end
            end)
            T.hint = NewFontString(T, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
            T.hint:SetPoint("BOTTOMLEFT", 14, 47)
            T.hint:SetText("0 / 240 characters")
            for i, label in ipairs({ "Save", "Delete note" }) do
                local btn = CreateFrame("Button", nil, T, "BackdropTemplate")
                btn:SetSize(90, 24)
                btn:SetPoint("BOTTOMLEFT", 14 + (i - 1) * 100, 14)
                Etch(btn, STYLE.button, 10)
                btn.text = NewFontString(btn, 11, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
                btn.text:SetPoint("CENTER")
                btn.text:SetText(label)
                btn:SetScript("OnEnter", FGT.StyleNoteControls)
                btn:SetScript("OnLeave", FGT.StyleNoteControls)
                btn:SetScript("OnClick", i == 1 and FGT.SaveNoteCard or FGT.DeleteNoteCard)
                if i == 1 then T.save = btn else T.delete = btn end
            end
            T:Hide(); T.catcher:Hide()
        end
        T.goal = goal
        T:ClearAllPoints()
        T:SetPoint("CENTER", main, "CENTER")
        T.sub:SetText(goal.name)
        T.box:SetText(FGT.GoalNote(goal))
        FGT.StyleNoteControls()
        T.scroll:SetVerticalScroll(0)
        T.catcher:Show(); T:Show()
        T.box:SetFocus()
        local W = FGT.welcome
        W.Grey(true)
        T.greyActive = true
        local full = W.Motion() == "full"
        W.Tween("noteOpen", 0.28, function(p)
            local e = W.EaseOut(p)
            T.greyAmount = e
            T.dim:SetVertexColor(0, 0, 0, 0.72 * e)
            W.SetGrey(e)
            T:SetAlpha(e)
            T.shadow:SetAlpha(e)
            local u = p - 1
            local pop = 1 + 1.7 * u * u * u + 0.7 * u * u
            T:SetScale(full and (0.96 + 0.04 * pop) or 1)
        end, function() T:SetAlpha(1); T:SetScale(1); T.shadow:SetAlpha(1) end)
    end
    main:HookScript("OnHide", function() FGT.CloseNoteCard(true) end)
end

-- WoW Forever: a NEW chip beside the difficulty chips, and a slim blue
-- notice under the description for goals not confirmed in Forever yet.
do
    local chip = NewChip(FGT.detailBody, 9)
    chip:SetLabel(FGT.ForeverDot(12, false, -3) .. "NEW IN FOREVER", C.FOREVER_LIGHT)
    FGT.AddForeverPulse(chip, true)
    chip:SetBackdropBorderColor(C.FOREVER_DEEP[1], C.FOREVER_DEEP[2], C.FOREVER_DEEP[3], 1)
    chip:Hide()
    FGT.detailNewChip = chip

    -- "Completed Oct 6, 2026" on finished goals: the same plain chip as Hard and 1-2 Weeks
    -- (LayoutGoalBanner sizes and frames it), with green text
    local done = NewChip(FGT.detailBody, 9)
    done:Hide()
    FGT.detailDoneChip = done

    local n = CreateFrame("Frame", nil, FGT.detailBody, "BackdropTemplate")
    n:SetPoint("TOPLEFT", detailNote, "BOTTOMLEFT", 0, -12)
    n:SetPoint("RIGHT", -16, 0)
    Etch(n, STYLE.forever, 10)
    n:SetBackdropBorderColor(0, 0, 0, 0)
    ApplyHGradient(n.etchBg, STYLE.forever.top, STYLE.forever.top, 1, 0)
    ApplyHGradient(n.etchHi, STYLE.forever.edge, STYLE.forever.edge, 0.7, 0)
    local bottom = n:CreateTexture(nil, "BACKGROUND")
    bottom:SetTexture(SOLID)
    bottom:SetHeight(1)
    bottom:SetPoint("BOTTOMLEFT", 2, 2)
    bottom:SetPoint("BOTTOMRIGHT", -2, 2)
    ApplyHGradient(bottom, STYLE.forever.edge, STYLE.forever.edge, 0.7, 0)
    -- Finish the blue wash before the panel's right edge, leaving the photo clear.
    n:SetScript("OnSizeChanged", function(self, width)
        local fadeWidth = math.max(1, (width - 4) * 0.65)
        self.etchBg:SetPoint("BOTTOMRIGHT", self, "BOTTOMLEFT", 2 + fadeWidth, 2)
        self.etchHi:SetPoint("TOPRIGHT", self, "TOPLEFT", 2 + fadeWidth, -2)
        bottom:SetPoint("BOTTOMRIGHT", self, "BOTTOMLEFT", 2 + fadeWidth, 2)
    end)
    n.text = NewFontString(n, 10, "", 0.72, 0.84, 1.00)
    n.text:SetPoint("TOPLEFT", n, "TOPLEFT", 10, -9)
    n.text:SetJustifyH("LEFT")
    n.text:SetWordWrap(true)
    n:Hide()
    FGT.foreverNotice = n
end

-- Raid lockout: on a raid goal (data field `instance` = { mapId, name, other name }),
-- a "SAVED UNTIL TUE" chip when the character you're on is saved there.
-- The game sends lockouts after RequestRaidInfo (UPDATE_INSTANCE_INFO);
-- they're kept for this session only, since they change every week.
do
    local chip = NewChip(FGT.detailBody, 9)
    chip:SetBackdropBorderColor(0.45, 0.22, 0.16, 1)
    chip:EnableMouse(true)
    chip:SetScript("OnEnter", function(self)
        if not self.reset then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Saved this week", C.TITLE[1], C.TITLE[2], C.TITLE[3])
        GameTooltip:AddLine(string.format("This character is saved to %s until %s.",
            self.raid, date("%A at %H:%M", self.reset)), C.INK2[1], C.INK2[2], C.INK2[3], true)
        GameTooltip:Show()
    end)
    chip:SetScript("OnLeave", function() GameTooltip:Hide() end)
    chip:Hide()
    FGT.detailLockChip = chip
    FGT.lockouts = {}

    -- seconds until reset -> absolute time, by map ID and by name
    local function ReadLockouts()
        local out = {}
        local n = GetNumSavedInstances and GetNumSavedInstances() or 0
        for i = 1, n do
            local name, _, reset, _, locked, extended, _, _, _, _, _, _, _, mapId = GetSavedInstanceInfo(i)
            if name and reset and reset > 0 and (locked or extended) then
                local at = time() + reset
                out[name] = at
                if mapId then out[mapId] = at end
            end
        end
        FGT.lockouts = out
        if FGT.lockGoal and FGT.detailBody:IsVisible() then FGT.LayoutLockout(FGT.lockGoal, FGT.lockAnchor) end
    end
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGIN")
    pcall(f.RegisterEvent, f, "UPDATE_INSTANCE_INFO")
    f:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGIN" then
            if RequestRaidInfo then RequestRaidInfo() end
        else
            pcall(ReadLockouts)
        end
    end)

    -- anchor: the chip it sits after
    function FGT.LayoutLockout(goal, anchor)
        FGT.lockGoal, FGT.lockAnchor = goal, anchor
        local inst = goal.instance
        local at = inst and (FGT.lockouts[inst[1]] or FGT.lockouts[inst[2]] or (inst[3] and FGT.lockouts[inst[3]]))
        if at and at > time() then
            chip.reset, chip.raid = at, inst[2]
            chip:SetLabel("SAVED UNTIL " .. string.upper(tostring(date("%a", at))), C.INK2)
            chip:ClearAllPoints()
            chip:SetPoint("LEFT", anchor, "RIGHT", 6, 0)
            chip:Show()
        else
            chip.reset = nil
            chip:Hide()
        end
    end
end

-- "Edit goal": a quiet pencil at the top right of the goal page, only on
-- goals you can edit (a `target`). Opens the same card as right-click >
-- Edit goal. Grey at rest, gold on hover, with an "Edit goal" tooltip.
do
    local b = CreateFrame("Button", nil, FGT.detailBody)
    b:SetSize(22, 22)
    b:SetPoint("TOPRIGHT", FGT.detailBody, "TOPRIGHT", -12, -12)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetTexture(FGT.Icon("pencil-white")) -- grey, tinted gold on hover
    b.icon:SetSize(15, 15)
    b.icon:SetPoint("CENTER")
    local function Tint(on)
        local c = on and C.ACCENT or C.SUBTEXT
        b.icon:SetVertexColor(c[1], c[2], c[3], on and 1 or 0.8)
    end
    Tint(false)
    b:SetScript("OnEnter", function(self)
        Tint(true)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(self.goal and self.goal.plannerOwner and "Edit in Gear Planner" or "Edit goal", C.TITLE[1], C.TITLE[2], C.TITLE[3])
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() Tint(false); GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self)
        GameTooltip:Hide()
        if not self.goal then return end
        if self.goal.plannerOwner then if FGT.OpenGearSet then FGT.OpenGearSet(self.goal) end
        elseif FGT.OpenTargetCard then FGT.OpenTargetCard(self.goal) end
    end)
    b:Hide()
    FGT.detailEditBtn = b
    -- "View set" (ViewSet.lua): an eye beside the pencil on a Gear Planner goal, opening the set
    -- on its character in a small view-only window
    -- (an eye and the words "View set" in gold, so it reads at a glance beside the grey icons)
    local v = CreateFrame("Button", nil, FGT.detailBody)
    v.icon = v:CreateTexture(nil, "ARTWORK")
    v.icon:SetTexture(FGT.Icon("eye-white"))
    v.icon:SetSize(18, 18)
    v.icon:SetPoint("LEFT", 2, 0)
    v.label = NewFontString(v, 11, "", C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
    v.label:SetPoint("LEFT", v.icon, "RIGHT", 4, 0)
    v.label:SetText("View set")
    v:SetSize(math.ceil(v.label:GetStringWidth()) + 28, 22)
    local function ViewTint(on)
        local c = on and C.TITLE or C.ACCENT
        v.icon:SetVertexColor(c[1], c[2], c[3], 1)
        v.label:SetTextColor(on and 1 or c[1], on and 1 or c[2], on and 1 or c[3])
    end
    ViewTint(false)
    v:SetScript("OnEnter", function(self)
        ViewTint(true)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("View set", C.TITLE[1], C.TITLE[2], C.TITLE[3])
        GameTooltip:AddLine("See this set on its character.", C.INK2[1], C.INK2[2], C.INK2[3])
        GameTooltip:Show()
    end)
    v:SetScript("OnLeave", function() ViewTint(false); GameTooltip:Hide() end)
    v:SetScript("OnClick", function(self)
        GameTooltip:Hide()
        if self.goal and FGT.ShowViewSet then FGT.ShowViewSet(self.goal) end
    end)
    v:Hide()
    FGT.viewSetBtn = v
    function FGT.UpdateEditButton(goal)
        b.goal, v.goal = goal, goal
        -- gear sets open their planner page, and only on the character they belong to
        b:SetShown(goal and (goal.target ~= nil or goal.plannerOwner ~= nil) or false)
        v:SetShown(goal and goal.plannerOwner and FGT.ShowViewSet and FGT.GearView and FGT.GearView.SetFor(goal) and true or false)
        v:ClearAllPoints(); v:SetPoint("TOPRIGHT", FGT.detailBody, "TOPRIGHT", b:IsShown() and -46 or -20, -(FGT.DETAIL_TOP - 2))
        -- the reset arrow sits left of the pencil and the eye (or in their place), and a
        -- long title stays clear of them
        local resetShown = goal and not goal.autoLevels
        -- in 26 px icon slots; the labeled eye takes its own width
        local before = (b:IsShown() and 1 or 0) + (v:IsShown() and (v:GetWidth() + 4) / 26 or 0)
        if FGT.resetBtn then
            FGT.resetBtn:ClearAllPoints()
            FGT.resetBtn:SetPoint("TOPRIGHT", FGT.detailBody, "TOPRIGHT", -20 - 26 * before, -(FGT.DETAIL_TOP - 2))
        end
        local icons = before + (resetShown and 1 or 0)
        FGT.detailNoteBtn:ClearAllPoints()
        FGT.detailNoteBtn:SetPoint("TOPRIGHT", FGT.detailBody, "TOPRIGHT", -20 - 26 * icons, -(FGT.DETAIL_TOP - 2))
        icons = icons + 1
        if FGT.PlaceMapButton then FGT.PlaceMapButton(icons) end -- Maplet.lua: the map pin, left of the note
        -- The title begins below the action icons and can use the full width.
        detailTitle:SetPoint("RIGHT", FGT.detailBody, "RIGHT", -22, 0)
        b:ClearAllPoints(); b:SetPoint("TOPRIGHT", FGT.detailBody, "TOPRIGHT", -20, -(FGT.DETAIL_TOP - 2))
    end
end

-- The goal page's bar: one continuous bar for set goals, the leveling goal and goals with more
-- than 12 steps; other goals show their steps as segments (FGT.detailSegs, below) in its place.
-- No words on it: hovering gives the count. Its light pulses (Bars.lua). It runs along the top
-- of the page (FGT.GOAL_BAR_TOP), and its empty track is glass so the goal's art shows through.
local detailBar = NewBar(FGT.detailBody, FGT.GOAL_BAR_HEIGHT)
detailBar.pulse = true
detailBar.celebrate = true -- gold shine when it glides to 100%
detailBar.label:Hide()
FGT.Bars.SetTicks(detailBar, { 0.25, 0.5, 0.75 })
-- the same look and size as the segments (option B): flat glass, one outline 2 outside it
FGT.Bars.Glass(detailBar, true)
FGT.Bars.Outline(detailBar)
detailBar.plainWhenDone = true -- no tick marks once the goal is finished
detailBar:SetPoint("TOPLEFT", 22, -FGT.GOAL_BAR_TOP)
detailBar:SetPoint("RIGHT", -22, 0)

do -- scoped (200-local budget)
-- The goal page's step segments (Karl's progress bar redesign, 2026-10-26; Bars.lua draws them).
-- One segment per step in guide order, filled as far as the step has come. Steps done out of
-- order fill in place. The light sits on the step you last moved; once that one is done, on the
-- first step you can do. Steps that can't be done yet are hatched. Hover a segment for its step;
-- hovering a step row rings its segment. Glass tracks, like the continuous bar.
-- Option B (Karl, 2026-10-26): one gradient across the whole bar instead of one per segment, no
-- edge on each segment but one faint outline around them all, and tighter gaps (2; was 4).
local segs = FGT.Bars.NewSegments(FGT.detailBody, FGT.GOAL_BAR_HEIGHT, function(parent, height)
    local bar = NewBar(parent, height)
    FGT.Bars.Glass(bar, true)
    return bar
end)
segs.gap = 2
segs.wholeGradient = true
FGT.Bars.Outline(segs)
local merge = CreateFrame("Frame") -- the finish animation (FGT.RefreshGoalBar); no parent, so it always ends
segs:SetPoint("TOPLEFT", detailBar, "TOPLEFT", 0, 0)
segs:SetPoint("BOTTOMRIGHT", detailBar, "BOTTOMRIGHT", 0, 0)
segs:Hide()
FGT.detailSegs = segs
local memory = {} -- per goal: last seen fill per step, and the step last moved (this session)

-- A step that needs other steps finished first (the order locks). Requirement locks (a level or
-- standing not reached) only stop a hand tick: that step is the one you are working on, so it is
-- not hatched (Karl saw a level step hatched while levelling, 2026-10-26).
function FGT.SegmentBlocked(goal, i)
    local locked, missing = FGT.StepLocked(goal, i)
    return locked and (#missing.all > 0 or #missing.any > 0) or false
end

-- The segments for a goal: (data list for segs:Set, step indexes), or nil for a continuous bar.
function FGT.SegmentData(goal)
    local steps = FGT.SegmentSteps(goal)
    if not steps then return nil end
    local mem = memory[goal.id] or { fill = {} }
    memory[goal.id] = mem
    local d, t = GoalProgress(goal)
    local complete = t > 0 and d >= t
    local list, best, bestGain = {}, nil, 0
    for k, i in ipairs(steps) do
        local done = IsStepDone(goal.id, i)
        local f = done and 1 or FGT.StepFraction(goal, i)
        local before = mem.fill[i]
        if before and f - before > bestGain then best, bestGain = i, f - before end
        mem.fill[i] = f
        list[k] = { frac = f, done = done, sealed = done and not complete,
            locked = not done and FGT.SegmentBlocked(goal, i) }
    end
    if best then mem.last = best end
    -- the light: the step last moved while it is unfinished, else the first step you can do
    local tip
    for k, i in ipairs(steps) do
        if i == mem.last and not list[k].done then tip = k end
    end
    if not tip then
        for k in ipairs(steps) do
            if not list[k].done and not list[k].locked then tip = k; break end
        end
    end
    -- The step you can do next has not started: the light sits at the end of the gold just before
    -- it, where the eye looks for it, instead of hiding at the start of an empty segment (Karl,
    -- 2026-10-26: no tip once a step is ticked).
    if tip and (list[tip].frac or 0) <= 0.0005 and tip > 1 and list[tip - 1].done then
        tip = tip - 1
        list[tip].tipEnd = true
    end
    if tip then list[tip].tip = true end
    return list, steps
end

local function Commas(n)
    local s = tostring(math.floor(n + 0.5)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (s:gsub("^,", ""))
end
local SUB = C.SUBTEXT
local REP_COLORS = { { 0.80, 0.30, 0.22 }, { 0.80, 0.30, 0.22 }, { 0.75, 0.27, 0.00 }, { 0.90, 0.70, 0.00 },
    { 0.00, 0.60, 0.10 }, { 0.00, 0.60, 0.10 }, { 0.00, 0.60, 0.10 }, { 0.00, 0.60, 0.10 } } -- the game's own

-- A step's short name for its progress bar tooltip (Karl, 2026-10-27): the step's own wording as
-- plain text (links and colours stripped, since a link in a tooltip looks clickable but is not),
-- no trailing full stop, and no leading quantity when the progress line carries the count
-- ("Collect 20 Sulfuron Ingots" becomes "Collect Sulfuron Ingots"). A step can set `short`
-- to say it its own way; anything longer than STEP_TITLE_MAX is cut at a word.
local STEP_TITLE_MAX = 40
local ACTION_VERBS = { Defeat = true, Kill = true, Slay = true, Loot = true, Collect = true, Gather = true,
    Buy = true, Get = true, Obtain = true, Purchase = true, Craft = true, Make = true, Pick = true }
function FGT.StepTitle(entry, hasCount, keepWith)
    local text = type(entry) == "table" and (entry.short or entry.text or entry.name) or entry
    -- a step that links an attunement goal is that attunement, however its text is worded
    if type(entry) == "table" and not entry.short and tostring(text):find("{att_", 1, true) then
        return "Complete Attunement"
    end
    text = FGT.StepText(text)
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h(.-)|h", "%1")
    text = text:gsub("%[(.-)%]", "%1"):gsub("%s+", " ")
    text = strtrim(text):gsub("[%.:;,]+$", "")
    if hasCount then text = text:gsub("^(%a+) [%d,]+x? ", "%1 ") end
    -- "Defeat X in Y's Lair", "Loot X from Y", "Loot X and turn it in": the title is the verb and
    -- its object; where and who from stay in the step row (Karl, 2026-10-27)
    -- "Reach Exalted with the Stormpike Guard" is "Reach Exalted": the faction is in the step row
    -- (keepWith: another step in the goal would then share the title, so the faction stays)
    if not keepWith and not (type(entry) == "table" and entry.short) and text:match("^Reach %a+ with ") then
        text = text:gsub(" with .*$", "")
    end
    if not (type(entry) == "table" and entry.short) and ACTION_VERBS[text:match("^(%a+) ")] then
        for _, cut in ipairs({ " in ", " inside ", " from ", " at ", " near ", " on ", ", " }) do
            local at = text:find(cut, 6, true)
            if at then text = text:sub(1, at - 1) end
        end
        for _, verb in ipairs({ "turn", "bring", "hand", "deliver", "return", "take", "give", "use" }) do
            local at = text:find(" and " .. verb .. " ", 1, true)
            if at then text = text:sub(1, at - 1) end
        end
    end
    if #text > STEP_TITLE_MAX then
        text = text:sub(1, STEP_TITLE_MAX):gsub("%s+%S*$", "") .. "..."
    end
    return text
end

-- One segment's tooltip: the step's short name, how far it has come (count and percent, or just
-- whether it is done when it has no count), then the goal's share done. Steps it needs are
-- named, never pointed at ("above", "left"). The percent is the segment's own fill.
function FGT.ShowSegmentTip(owner, goal, i, above)
    local entry = goal.steps[i]
    local rule = type(entry) == "table" and entry.auto or nil
    local done = IsStepDone(goal.id, i)
    local blocked = not done and FGT.SegmentBlocked(goal, i)
    local readout, cur, max
    if rule and not rule.rep and not rule.level then readout, cur, max = RuleReadout(rule) end
    local pct = string.format("%d%%", math.floor(FGT.StepFraction(goal, i) * 100))
    GameTooltip:SetOwner(owner, "ANCHOR_NONE")
    local title = FGT.StepTitle(entry, (max or 0) > 0)
    for k, other in ipairs(goal.steps) do -- a title another step shares keeps its full wording
        if k ~= i and FGT.StepTitle(other) == FGT.StepTitle(entry) then
            title = FGT.StepTitle(entry, (max or 0) > 0, true)
            break
        end
    end
    GameTooltip:AddLine(title, 1, 1, 1)
    if done then
        GameTooltip:AddLine("Done", C.DONE[1], C.DONE[2], C.DONE[3])
        if rule then FGT.AddStepWhoTip(rule) end -- which characters met it
    elseif rule and rule.level then
        local best = 0
        for _, c in pairs(RosterFor(rule)) do best = math.max(best, c.level or 0) end
        GameTooltip:AddLine(string.format("Level %d / %d  \194\183  %s", math.min(best, rule.level), rule.level, pct),
            SUB[1], SUB[2], SUB[3])
    elseif rule and rule.rep then
        local _, st, val, size, who = FGT.RepProgress(rule, FGT.RepBase(goal, i))
        if st and st < (rule.rep.standing or 8) then
            local c = REP_COLORS[st] or SUB
            GameTooltip:AddLine(FGT.STANDING[st] .. ":  " .. Commas(val) .. " / " .. Commas(size) .. "  \194\183  step " .. pct,
                c[1], c[2], c[3])
            if who and who ~= UnitName("player") then GameTooltip:AddLine("Best: " .. who, SUB[1], SUB[2], SUB[3]) end
        else
            GameTooltip:AddLine(pct, SUB[1], SUB[2], SUB[3])
        end
    elseif (max or 0) > 0 then
        GameTooltip:AddLine(string.format("%s  \194\183  %s", readout, pct), SUB[1], SUB[2], SUB[3])
    elseif not blocked then
        GameTooltip:AddLine("Not done", SUB[1], SUB[2], SUB[3]) -- no count: a yes or no step
    end
    if blocked then FGT.AddStepLockLines(goal, i, true) end
    GameTooltip:AddLine(string.format("Goal %d%%", math.floor(FGT.GoalFraction(goal) * 100 + 0.5)), 0.6, 0.6, 0.6)
    GameTooltip:Show()
    -- above the pop-out's bar (its step rows sit under it); under the goal page's, which runs
    -- along the page's top edge
    FGT.Bars.TipIn(owner, 8, above)
end

segs.onEnter = function(self, k, bar)
    local goal = FGT.GoalById(selectedId)
    local i = self.steps and self.steps[k]
    if not (goal and i) then return end
    self:Light(k)
    FGT.ShowSegmentTip(bar, goal, i)
    if FGT.LightStepRow then FGT.LightStepRow(i) end
end
segs.onLeave = function(self, _, bar)
    self:Light(nil)
    FGT.Bars.TipOut(bar)
    if FGT.LightStepRow then FGT.LightStepRow(nil) end
end

-- A step row is hovered (or left: nil): ring its segment.
function FGT.LightSegment(i)
    if not segs:IsShown() then return end
    local k
    for n, step in ipairs(segs.steps or {}) do if step == i then k = n end end
    segs:Light(k)
end

-- Draws the goal page's bar: segments, or the continuous bar. Opening another goal jumps.
function FGT.RefreshGoalBar(goal)
    local list, steps = FGT.SegmentData(goal)
    local jump = segs.goalId ~= goal.id or FGT.quietCelebrate
    segs.goalId = goal.id
    local count = FGT.completedStepsBtn and FGT.completedStepsBtn.count
    if count then
        local done = 0
        for _, d in ipairs(list or FGT.EMPTY) do if d.done then done = done + 1 end end
        count:SetText(list and ("·  " .. done .. " / " .. #list) or "")
        count:SetShown(list ~= nil)
    end
    -- A finished goal shows one bar, a single green gradient end to end, not six green segments
    -- (Karl, 2026-10-26); the count beside Hide completed stays.
    local whole = list ~= nil
    for _, d in ipairs(list or FGT.EMPTY) do if not d.done then whole = false end end
    if merge.goalId then
        if merge.goalId == goal.id and whole then return end -- already finishing: let it play
        FGT.StopGoalBarMerge()
    end
    if list and not whole then
        segs.steps = steps
        segs:Show()
        detailBar:SetAlpha(0)
        detailBar:EnableMouse(false)
        segs:Set(list, jump)
    elseif whole and not jump and segs:IsVisible() and FGT.Setting("celebrations") ~= "off" then
        -- Finished while you watch: the last segment fills, the segments melt into one bar (the
        -- same whole-bar gold, so only the gaps fill in), then it turns green and the shine runs.
        segs:Set(list, false)
        detailBar.holdGold = true
        detailBar:Render(1)
        merge.goalId, merge.t = goal.id, 0
        merge:Show()
    else
        segs:Hide()
        detailBar:SetAlpha(1)
        detailBar:EnableMouse(true)
    end
end

-- The finish, in three beats (Karl, 2026-10-26: "elegant and smooth"): HOLD lets the last
-- segment glide full; MELT cross-fades the segments into the one bar (both in the same gold
-- gradient across the bar, so only the gaps fill in); then the bar's own fade to green (0.6 s)
-- and its shine.
merge.HOLD, merge.MELT = 0.6, 0.4
merge:Hide()
merge:SetScript("OnUpdate", function(self, elapsed)
    self.t = self.t + elapsed
    local p = math.min(1, math.max(0, (self.t - self.HOLD) / self.MELT))
    local e = p * p * (3 - 2 * p) -- ease in and out
    segs:SetAlpha(1 - e)
    detailBar:SetAlpha(e)
    if p >= 1 then
        self.goalId = nil
        self:Hide()
        segs:Hide()
        segs:SetAlpha(1)
        detailBar:EnableMouse(true)
        detailBar.holdGold = nil
        detailBar:Render(1) -- gold to green (FadeToDone)
        FGT.BarShine(detailBar)
    end
end)

-- Another goal opened, or the goal reopened, mid-finish: end it where things stand.
function FGT.StopGoalBarMerge()
    merge.goalId = nil
    merge:Hide()
    segs:SetAlpha(1)
    detailBar.holdGold = nil
    if detailBar.cur then detailBar:Render(detailBar.cur) end
end

-- The continuous bar's hover: the count it no longer prints.
detailBar:SetScript("OnEnter", function(self)
    local goal = FGT.GoalById(selectedId)
    if not goal then return end
    GameTooltip:SetOwner(self, "ANCHOR_NONE")
    GameTooltip:AddLine(string.format("Goal %d%%", math.floor(FGT.GoalFraction(goal) * 100 + 0.5)), 1, 1, 1)
    GameTooltip:AddLine(FGT.StepCountText(goal), SUB[1], SUB[2], SUB[3])
    GameTooltip:Show()
    FGT.Bars.TipIn(self, 6)
end)
detailBar:SetScript("OnLeave", function(self) FGT.Bars.TipOut(self) end)
end

do -- Banner art lives behind the real widgets; no duplicate UI renderer.
    local B = CreateFrame("Frame", nil, detailPanel)
    B:EnableMouse(false)
    B:SetPoint("TOPLEFT", detailPanel, "TOPLEFT", 4, -4)
    B:SetPoint("TOPRIGHT", detailPanel, "TOPRIGHT", -4, -4)
    B:SetHeight(500) -- measured below; independent of the text scroll offset
    B.background = detailPanel:CreateTexture(nil, "BACKGROUND", nil, -4)
    B.background:SetTexture(SOLID)
    B.background:SetAllPoints(B)
    B.border = CreateFrame("Frame", nil, B)
    B.border:SetHeight(2)
    B.border:SetPoint("BOTTOMLEFT", B, "BOTTOMLEFT")
    B.border:SetPoint("BOTTOMRIGHT", B, "BOTTOMRIGHT")
    -- The banner ends in a soft blend now, rather than a separate ruled edge.
    B.border:SetAlpha(0)
    ApplyVGradient(B.background, STYLE.panel.top, STYLE.panel.bottom, 0, 0)
    B.art = detailPanel:CreateTexture(nil, "BACKGROUND", nil, -3)
    B.art:SetPoint("TOPRIGHT", detailPanel, "TOPRIGHT", -4,-4)
    -- Fade the actual image alpha, avoiding a colored rectangle at its left edge.
    ApplyHGradient(B.art, {1,1,1}, {1,1,1}, 0,0.18)
    B.fadeStrips = {}
    for i=1,64 do
        local t = detailPanel:CreateTexture(nil, "BACKGROUND", nil, -3)
        B.fadeStrips[i] = t
        t:Hide()
    end
    -- art -3, then the glow and rays (-2, -1), then the shading over both
    B.left = detailPanel:CreateTexture(nil, "BACKGROUND", nil, 0)
    B.top = detailPanel:CreateTexture(nil, "BACKGROUND", nil, 1)
    B.bottom = detailPanel:CreateTexture(nil, "BACKGROUND", nil, 1)
    for _, t in ipairs({B.left,B.top,B.bottom}) do t:SetTexture(SOLID) end
    B.left:SetPoint("TOPLEFT", B.art, "TOPLEFT")
    B.top:SetPoint("TOPRIGHT", B, "TOPRIGHT")
    B.bottom:SetPoint("BOTTOMRIGHT", B, "BOTTOMRIGHT")
    ApplyHGradient(B.left, {0.012,0.011,0.008}, {0.012,0.011,0.008}, 1, 0)
    ApplyVGradient(B.top, {0.02,0.017,0.012}, {0.02,0.017,0.012}, 0.65, 0)
    B.bottom:Hide() -- removed bottom veil; never draw below the panel
    B.artPaths = {
        thunderfury = "thunderfury-banner.blp",
        rhokdelar = "rhokdelar-banner.blp",
        raid_ony = "raid_ony-banner.blp",
        raid_bwl = "raid_bwl-banner.blp",
        zinrokh = "zinrokh-banner.blp",
        sword_of_zeal = "sword_of_zeal-banner.blp",
        staff_of_the_ruins = "staff_of_the_ruins-banner.blp",
        staff_of_dominance = "staff_of_dominance-banner.blp",
        spinal_reaper = "spinal_reaper-banner.blp",
        silent_fang = "silent_fang-banner.blp",
        shadowstrike = "shadowstrike-banner.blp",
        rod_of_the_ogre_magi = "rod_of_the_ogre_magi-banner.blp",
        hungering_cold = "hungering_cold-banner.blp",
        maladath = "maladath-banner.blp",
        destiny = "destiny-banner.blp",
        touch_of_chaos = "touch_of_chaos-banner.blp",
        thrash_blade = "thrash_blade-banner.blp",
        wand_of_eternal_light = "wand_of_eternal_light-banner.blp",
        wraith_scythe = "wraith_scythe-banner.blp",
        hammer_of_grace = "hammer_of_grace-banner.blp",
        cruel_hand_of_timmy = "cruel_hand_of_timmy-banner.blp",
        raid_kazzak = "raid_kazzak-banner.blp",
        ashkandi = "ashkandi-banner.blp",
        bonereavers_edge = "bonereavers_edge-banner.blp",
        deathbringer = "deathbringer-banner.blp",
        flame_wrath = "flame_wrath-banner.blp",
        frostguard = "frostguard-banner.blp",
        gift_of_the_elven_magi = "gift_of_the_elven_magi-banner.blp",
        glacial_blade = "glacial_blade-banner.blp",
        gutgore_ripper = "gutgore_ripper-banner.blp",
        halberd_of_smiting = "halberd_of_smiting-banner.blp",
        illusionary_rod = "illusionary_rod-banner.blp",
        inventors_focal_sword = "inventors_focal_sword-banner.blp",
        jindos_judgement = "jindos_judgement-banner.blp",
        krol_blade = "krol_blade-banner.blp",
        mograines_might = "mograines_might-banner.blp",
        obsidian_edged_blade = "obsidian_edged_blade-banner.blp",
        headmasters_charge = "headmasters_charge-banner.blp",
        aurastone_hammer = "aurastone_hammer-banner.blp",
        lava_dredger = "lava_dredger-banner.blp",
        will_of_arlokk = "will_of_arlokk-banner.blp",
        mandokirs_sting = "mandokirs_sting-banner.blp",
        perditions_blade = "perditions_blade-banner.blp",
        mount_dreadsteed = "mount_dreadsteed-banner.blp",
        mount_charger = "mount_charger-banner.blp",

        quelserrar = "quelserrar-banner.blp",
        ashbringer = "ashbringer-banner.blp", atiesh = "atiesh-banner.blp", sulfuras = "sulfuras-banner.blp",
        benediction = "benediction-banner.blp",
        raid_mc = "raid_mc-banner.blp",
        att_mc = "att_mc-banner.blp",
        set_tier1 = "set_tier1-banner.blp",
        set_tier25 = "set_tier25-banner.blp",
        fishing_extravaganza = "fishing_extravaganza-banner.blp",
        rep_ambassador_horde = "rep_ambassador_horde-banner.blp",
        rep_ambassador_ally = "rep_ambassador_ally-banner.blp",
        raid_naxx = "raid_naxx-banner.blp",
        tier3 = "tier3-banner.blp",
        att_naxx = "att_naxx-banner.blp",
        lokdelar = "lokdelar-banner.blp", frostsaber = "frostsaber-banner.blp",
        set_viper = "set_viper-banner.blp", rep_cenarion = "rep_cenarion-banner.blp",
        key_scholo = "key_scholo-banner.blp",
        rep_argentdawn = "rep_argentdawn-banner.blp",
    }
    B.artAspects = {
        rep_ambassador_horde = 4/3,
        rep_ambassador_ally = 4/3,
        fishing_extravaganza = 4/3,
        set_tier25 = 4/3,
        thunderfury = 4/3,
        rhokdelar = 4/3,
        raid_ony = 4/3,
        raid_bwl = 4/3,
        zinrokh = 4/3,
        sword_of_zeal = 4/3,
        staff_of_the_ruins = 4/3,
        staff_of_dominance = 4/3,
        spinal_reaper = 4/3,
        silent_fang = 4/3,
        shadowstrike = 4/3,
        rod_of_the_ogre_magi = 4/3,
        hungering_cold = 4/3,
        maladath = 4/3,
        destiny = 4/3,
        touch_of_chaos = 4/3,
        thrash_blade = 4/3,
        wand_of_eternal_light = 4/3,
        wraith_scythe = 4/3,
        hammer_of_grace = 4/3,
        cruel_hand_of_timmy = 4/3,
        raid_kazzak = 4/3,
        ashkandi = 4/3,
        bonereavers_edge = 4/3,
        deathbringer = 4/3,
        flame_wrath = 4/3,
        frostguard = 4/3,
        gift_of_the_elven_magi = 4/3,
        glacial_blade = 4/3,
        gutgore_ripper = 4/3,
        halberd_of_smiting = 4/3,
        illusionary_rod = 4/3,
        inventors_focal_sword = 4/3,
        jindos_judgement = 4/3,
        krol_blade = 4/3,
        mograines_might = 4/3,
        obsidian_edged_blade = 4/3,
        headmasters_charge = 4/3,
        aurastone_hammer = 4/3,
        lava_dredger = 4/3,
        will_of_arlokk = 4/3,
        mandokirs_sting = 4/3,
        perditions_blade = 4/3,
        mount_dreadsteed = 4/3,
        mount_charger = 0.7501831501831502,

        quelserrar = 4/3,
        ashbringer = 4/3, atiesh = 4/3, sulfuras = 4/3,
        benediction = 4/3,
        raid_mc = 4/3,
        att_mc = 4/3,
        set_tier1 = 4/3,
        raid_naxx = 0.6679712981082844,
        tier3 = 4/3,
        att_naxx = 4/3,
        lokdelar = 4/3, frostsaber = 4/3, set_viper = 4/3,
        rep_cenarion = 4/3, key_scholo = 4/3,
        rep_argentdawn = 4/3,
        epicmounts = 4/3,
    }
    -- Faction variants share their goal's aspect ratio and monochrome treatment.
    -- Choose from the logged-in character, independent of Library filters/roster.
    B.factionArtPaths = {
        tier3_warrior = {Alliance = "tier3_warrior-banner.blp", Horde = "tier3_warrior_koringar-banner.blp"},
        tier3_warlock = {Alliance = "tier3_warlock-alliance-banner.blp", Horde = "tier3_warlock-horde-banner.blp"},
        set_tier2_hunter = {Alliance = "set_tier2_hunter-alliance-banner.blp"},
        set_tier2_rogue = {Alliance = "set_tier2_rogue-alliance-banner.blp"},
        set_tier2_warlock = {Alliance = "set_tier2_warlock-alliance-banner.blp"},
        set_tier2_druid = {Horde = "set_tier2_druid-horde-banner.blp"}, -- (this Horde art is Stormrage, Tier 2; Tier 3 uses the shared art)
        set_tier1_warlock = {
            Alliance = "set_tier1_warlock-alliance-banner.blp",
            Horde = "set_tier1_warlock-banner.blp",
        },
        set_tier1_priest = {
            Alliance = "set_tier1_priest-banner.blp",
            Horde = "set_tier1_priest-horde-banner.blp",
        },
        set_tier2_priest = {
            Alliance = "set_tier2_priest-banner.blp",
        },
        tier3_priest = {
            Alliance = "tier3_priest-banner.blp",
        },
        set_tier2_warrior = {
            Alliance = "set_tier2_warrior-alliance-banner.blp",
            Horde = "set_tier2_warrior-banner.blp",
        },
    }
    -- Optional character variants: every specified condition must match.
    -- Most specific compatible artwork wins; list order breaks equal scores.
    -- Only approved runtime textures belong here, never source/review files.
    B.artVariants = {
        set_tier1_warlock = {
            {path="set_tier1_warlock_troll_female-banner.blp", faction="Horde", race="Troll", sex=3, aspect=4/3, preprocessed=true},
        },
        set_tier1_warrior = {
            {path="set_tier1_warrior_orc_female-banner.blp", faction="Horde", race="Orc", sex=3, aspect=4/3, preprocessed=true},
            {path="set_tier1_warrior_orc_male-banner.blp", faction="Horde", race="Orc", sex=2, aspect=4/3, preprocessed=true},
        },
        set_tier2_hunter = {
            {path="set_tier2_hunter_nightelf_male-banner.blp", faction="Alliance", race="NightElf", sex=2, aspect=4/3, preprocessed=true},
            {path="set_tier2_hunter_orc_female-banner.blp", faction="Horde", race="Orc", sex=3, aspect=4/3, preprocessed=true},
        },
        set_tier2_mage = {
            {path="set_tier2_mage_human_female-banner.blp", faction="Alliance", race="Human", sex=3, aspect=4/3, preprocessed=true},
        },
        set_tier2_priest = {
            {path="set_tier2_priest_nightelf_female-banner.blp", faction="Alliance", race="NightElf", sex=3, aspect=4/3, preprocessed=true},
        },
        set_tier2_rogue = {
            {path="set_tier2_rogue_undead_male-banner.blp", faction="Horde", race="Scourge", sex=2, aspect=4/3, preprocessed=true},
        },
        set_tier2_shaman = {
            {path="set_tier2_shaman_orc_female-banner.blp", faction="Horde", race="Orc", sex=3, aspect=4/3, preprocessed=true},
            {path="set_tier2_shaman_tauren_male-banner.blp", faction="Horde", race="Tauren", sex=2, aspect=4/3, preprocessed=true},
        },
        set_tier2_warlock = {
            {path="set_tier2_warlock_human_male-banner.blp", faction="Alliance", race="Human", sex=2, aspect=4/3, preprocessed=true},
        },
        tier3_druid = {
            {path="tier3_druid_nightelf_female-banner.blp", faction="Alliance", race="NightElf", sex=3, aspect=4/3, preprocessed=true},
            {path="tier3_druid_tauren_female-banner.blp", faction="Horde", race="Tauren", sex=3, aspect=4/3, preprocessed=true},
        },
        tier3_hunter = {
            {path="tier3_hunter_orc_female-banner.blp", faction="Horde", race="Orc", sex=3, aspect=4/3, preprocessed=true},
        },
        tier3_warrior = {
            {path="tier3_warrior_human_female-banner.blp", faction="Alliance", race="Human", sex=3, aspect=4/3, preprocessed=true},
        },
        tier3_shaman = {
            {path="tier3_shaman_tauren_female-banner.blp", faction="Horde", race="Tauren", sex=3, aspect=4/3, preprocessed=true},
        },
        tier3_mage = {
            {path="tier3_mage_gnome_female-banner.blp", faction="Alliance", race="Gnome", sex=3, aspect=4/3, preprocessed=true},
            {path="tier3_mage_orc_female-banner.blp", faction="Horde", race="Orc", sex=3, aspect=4/3, preprocessed=true},
        },
        tier3_paladin = {
            {path="tier3_paladin_dwarf_female-banner.blp", faction="Alliance", race="Dwarf", sex=3, aspect=4/3, preprocessed=true},
        },
        set_tier1_druid = {
            {path="set_tier1_druid_nightelf_female-banner.blp", faction="Alliance", race="NightElf", sex=3, aspect=4/3, preprocessed=true},
            {path="set_tier1_druid_tauren_female-banner.blp", faction="Horde", race="Tauren", sex=3, aspect=4/3, preprocessed=true},
        },
        -- This PvP weapon has dedicated art instead of the shared PvP fallback.
        glacial_blade = {
            {path="glacial_blade-banner.blp", faction="Horde", aspect=4/3, preprocessed=true},
        },
        set_tier1_rogue = {
            {path="set_tier1_rogue_dwarf_female-banner.blp", faction="Alliance", race="Dwarf", sex=3, aspect=4/3, preprocessed=true},
            {path="set_tier1_rogue_human_female-banner.blp", faction="Alliance", race="Human", sex=3, aspect=4/3, preprocessed=true},
            {path="set_tier1_rogue-alliance-banner.blp", faction="Alliance"},
        },
        benediction = {
            {path="benediction-alliance-banner.blp", faction="Alliance"},
            {path="benediction-banner.blp", faction="Horde"},
        },
        allclasses = {
            {path="allclasses_gnome_mage_male-banner.blp", faction="Alliance", class="MAGE", race="Gnome", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_gnome_priest_male-banner.blp", faction="Alliance", class="PRIEST", race="Gnome", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_skyborne_mage_female-banner.blp", faction="Alliance", class="MAGE", race="Skyborne", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_human_mage_female-banner.blp", faction="Alliance", class="MAGE", race="Human", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_human_mage_male-banner.blp", faction="Alliance", class="MAGE", race="Human", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_human_priest_female-banner.blp", faction="Alliance", class="PRIEST", race="Human", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_human_priest_male-banner.blp", faction="Alliance", class="PRIEST", race="Human", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_human_warlock_male-banner.blp", faction="Alliance", class="WARLOCK", race="Human", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_nightelf_druid_female-banner.blp", faction="Alliance", class="DRUID", race="NightElf", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_nightelf_druid_male-banner.blp", faction="Alliance", class="DRUID", race="NightElf", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_nightelf_hunter_male-banner.blp", faction="Alliance", class="HUNTER", race="NightElf", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_nightelf_priest_female-banner.blp", faction="Alliance", class="PRIEST", race="NightElf", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_nightelf_priest_male-banner.blp", faction="Alliance", class="PRIEST", race="NightElf", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_nightelf_rogue_male-banner.blp", faction="Alliance", class="ROGUE", race="NightElf", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_orc_hunter_male-banner.blp", faction="Horde", class="HUNTER", race="Orc", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_orc_hunter_female-banner.blp", faction="Horde", class="HUNTER", race="Orc", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_orc_mage_female-banner.blp", faction="Horde", class="MAGE", race="Orc", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_orc_mage_male-banner.blp", faction="Horde", class="MAGE", race="Orc", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_orc_rogue_female-banner.blp", faction="Horde", class="ROGUE", race="Orc", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_orc_shaman_female-banner.blp", faction="Horde", class="SHAMAN", race="Orc", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_orc_shaman_male-banner.blp", faction="Horde", class="SHAMAN", race="Orc", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_orc_warlock_female-banner.blp", faction="Horde", class="WARLOCK", race="Orc", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_orc_warlock_male-banner.blp", faction="Horde", class="WARLOCK", race="Orc", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_orc_warrior_female-banner.blp", faction="Horde", class="WARRIOR", race="Orc", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_orc_warrior_male-banner.blp", faction="Horde", class="WARRIOR", race="Orc", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_tauren_druid_male-banner.blp", faction="Horde", class="DRUID", race="Tauren", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_tauren_druid_female-banner.blp", faction="Horde", class="DRUID", race="Tauren", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_tauren_hunter_female-banner.blp", faction="Horde", class="HUNTER", race="Tauren", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_tauren_hunter_male-banner.blp", faction="Horde", class="HUNTER", race="Tauren", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_tauren_shaman_female-banner.blp", faction="Horde", class="SHAMAN", race="Tauren", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_tauren_shaman_male-banner.blp", faction="Horde", class="SHAMAN", race="Tauren", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_tauren_warrior_female-banner.blp", faction="Horde", class="WARRIOR", race="Tauren", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_troll_mage_female-banner.blp", faction="Horde", class="MAGE", race="Troll", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_troll_priest_female-banner.blp", faction="Horde", class="PRIEST", race="Troll", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_troll_rogue_female-banner.blp", faction="Horde", class="ROGUE", race="Troll", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_troll_warlock_male-banner.blp", faction="Horde", class="WARLOCK", race="Troll", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_troll_warrior_male-banner.blp", faction="Horde", class="WARRIOR", race="Troll", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_troll_warrior_female-banner.blp", faction="Horde", class="WARRIOR", race="Troll", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_undead_mage_female-banner.blp", faction="Horde", class="MAGE", race="Scourge", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_undead_mage_male-banner.blp", faction="Horde", class="MAGE", race="Scourge", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_undead_warlock_female-banner.blp", faction="Horde", class="WARLOCK", race="Scourge", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_undead_warlock_male-banner.blp", faction="Horde", class="WARLOCK", race="Scourge", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_undead_warrior_female-banner.blp", faction="Horde", class="WARRIOR", race="Scourge", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_undead_warrior_female-banner.blp", faction="Horde", class="PALADIN", race="Scourge", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_undead_warrior_male-banner.blp", faction="Horde", class="WARRIOR", race="Scourge", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_undead_warrior_male-banner.blp", faction="Horde", class="PALADIN", race="Scourge", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_dwarf_paladin_female-banner.blp", faction="Alliance", class="PALADIN", race="Dwarf", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_dwarf_priest_female-banner.blp", faction="Alliance", class="PRIEST", race="Dwarf", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_dwarf_priest_male-banner.blp", faction="Alliance", class="PRIEST", race="Dwarf", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_dwarf_shaman_female-banner.blp", faction="Alliance", class="SHAMAN", race="Dwarf", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_dwarf_warrior_female-banner.blp", faction="Alliance", class="WARRIOR", race="Dwarf", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_gnome_warlock_male-banner.blp", faction="Alliance", class="WARLOCK", race="Gnome", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_undead_priest_male-banner.blp", faction="Horde", class="PRIEST", race="Scourge", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_undead_priest_female-banner.blp", faction="Horde", class="PRIEST", race="Scourge", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_human_rogue_female-banner.blp", faction="Alliance", class="ROGUE", race="Human", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_human_hunter_male-banner.blp", faction="Alliance", class="HUNTER", race="Human", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_human_paladin_male-banner.blp", faction="Alliance", class="PALADIN", race="Human", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_troll_hunter_male-banner.blp", faction="Horde", class="HUNTER", race="Troll", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_troll_hunter_female-banner.blp", faction="Horde", class="HUNTER", race="Troll", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_troll_rogue-banner.blp", faction="Horde", class="ROGUE", race="Troll", aspect=4/3, preprocessed=true},
            {path="allclasses_undead_rogue_male-banner.blp", faction="Horde", class="ROGUE", race="Scourge", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_undead_rogue_female-banner.blp", faction="Horde", class="ROGUE", race="Scourge", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_troll_priest-banner.blp", faction="Horde", class="PRIEST", race="Troll", aspect=4/3, preprocessed=true},
            {path="allclasses_troll_warlock-banner.blp", faction="Horde", class="WARLOCK", race="Troll", aspect=4/3, preprocessed=true},
            -- until the Troll Shaman leveling banners are made (plan A084, A192): the Troll Tier 1 Shaman art
            {path="set_tier1_shaman_troll-banner.blp", faction="Horde", class="SHAMAN", race="Troll", aspect=4/3, preprocessed=true},
            {path="allclasses_orc_rogue-banner.blp", faction="Horde", class="ROGUE", race="Orc", aspect=4/3, preprocessed=true},
            {path="allclasses_human_warrior_male-banner.blp", faction="Alliance", class="WARRIOR", race="Human", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_human_warrior_female-banner.blp", faction="Alliance", class="WARRIOR", race="Human", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_human_paladin-banner.blp", faction="Alliance", class="PALADIN", race="Human", aspect=4/3, preprocessed=true},
            {path="allclasses_human_hunter-banner.blp", faction="Alliance", class="HUNTER", race="Human", aspect=4/3, preprocessed=true},
            {path="allclasses_human_rogue_male-banner.blp", faction="Alliance", class="ROGUE", race="Human", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_gnome_rogue-banner.blp", faction="Alliance", class="ROGUE", race="Gnome", aspect=4/3, preprocessed=true},
            {path="allclasses_gnome_rogue_female-banner.blp", faction="Alliance", class="ROGUE", race="Gnome", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_gnome_caster-banner.blp", faction="Alliance", class="PRIEST", race="Gnome", aspect=4/3, preprocessed=true},
            {path="allclasses_gnome_caster-banner.blp", faction="Alliance", class="MAGE", race="Gnome", aspect=4/3, preprocessed=true},
            {path="allclasses_gnome_warlock_female-banner.blp", faction="Alliance", class="WARLOCK", race="Gnome", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_gnome_warrior_male-banner.blp", faction="Alliance", class="WARRIOR", race="Gnome", sex=2, aspect=4/3, preprocessed=true},
            -- (the approved female Gnome PvP Warrior art, also her leveling banner: Karl, 2026-10-28)
            {path="allclasses_gnome_warrior_female-banner.blp", faction="Alliance", class="WARRIOR", race="Gnome", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_nightelf_warrior_male-banner.blp", faction="Alliance", class="WARRIOR", race="NightElf", sex=2, aspect=4/3, preprocessed=true},
            {path="allclasses_nightelf_warrior_female-banner.blp", faction="Alliance", class="WARRIOR", race="NightElf", sex=3, aspect=4/3, preprocessed=true},
            {path="allclasses_nightelf_rogue-banner.blp", faction="Alliance", class="ROGUE", race="NightElf", aspect=4/3, preprocessed=true},
            {path="allclasses_dwarf_warrior-banner.blp", faction="Alliance", class="WARRIOR", race="Dwarf", aspect=4/3, preprocessed=true},
            {path="allclasses_dwarf_rogue-banner.blp", faction="Alliance", class="ROGUE", race="Dwarf", aspect=4/3, preprocessed=true},
            {path="allclasses_dwarf_rogue_female-banner.blp", faction="Alliance", class="ROGUE", race="Dwarf", sex=3, aspect=4/3, preprocessed=true},
            -- Skyborne Rogues use the earlier Skyborne location image (Karl, 2026-10-29).
            {path="allclasses_skyborne_rogue-banner.blp", faction="Alliance", class="ROGUE", race="Skyborne"},
            {path="allclasses_skyborne_rogue-banner.blp", faction="Horde", class="ROGUE", race="Skyborne"},
            {path="allclasses_dwarf_paladin-banner.blp", faction="Alliance", class="PALADIN", race="Dwarf"},
            {path="allclasses_tauren_warrior-banner.blp", faction="Horde", class="WARRIOR", race="Tauren"},
            {path="allclasses_alliance_warlock-banner.blp", faction="Alliance", class="WARLOCK"},
            {path="allclasses_horde_druid-banner.blp", faction="Horde", class="DRUID"},
            {path="allclasses_dwarf_hunter-banner.blp", faction="Alliance", class="HUNTER", race="Dwarf"},
            {path="allclasses_dwarf_hunter_female-banner.blp", faction="Alliance", class="HUNTER", race="Dwarf", sex=3, aspect=4/3, preprocessed=true},
            {path="benediction-alliance-banner.blp", faction="Alliance", class="PRIEST", race="NightElf"},
            {path="tier3_hunter-banner.blp", faction="Horde", class="HUNTER", race="Troll"},
            {path="allclasses_nightelf_hunter-banner.blp", faction="Alliance", class="HUNTER", race="NightElf"},
            {path="allclasses_horde_hunter-banner.blp", faction="Horde", class="HUNTER"},
            {path="allclasses_dwarf_shaman-banner.blp", faction="Alliance", class="SHAMAN", race="Dwarf"},
            {path="allclasses_undead_paladin-banner.blp", faction="Horde", class="PALADIN", race="Scourge"},
            {path="allclasses_troll_mage-banner.blp", faction="Horde", class="MAGE", race="Troll"},
            {path="allclasses_troll_mage-banner.blp", faction="Horde", class="MAGE"},
            {path="set_tier1_priest-banner.blp", faction="Alliance", class="PRIEST", race="Human"},
            {path="set_tier2_priest-banner.blp", faction="Alliance", class="PRIEST", race="Dwarf"},
            {path="rhokdelar-banner.blp", faction="Alliance", class="HUNTER"},
            {path="set_tier1_mage-banner.blp", faction="Alliance", class="MAGE", race="Human"},
            {path="set_tier1_mage-banner.blp", faction="Alliance", class="MAGE"},
            {path="tier3_warrior-banner.blp", faction="Alliance", class="WARRIOR", race="Dwarf"},
            {path="set_tier2_warrior-alliance-banner.blp", faction="Alliance", class="WARRIOR", race="NightElf"},
            {path="set_tier2_warrior-alliance-banner.blp", faction="Alliance", class="WARRIOR"},
            {path="set_tier2_warrior-banner.blp", faction="Horde", class="WARRIOR"},
            {path="set_tier2_druid-banner.blp", faction="Alliance", class="DRUID"},
            {path="set_tier2_paladin-banner.blp", faction="Alliance", class="PALADIN"},
            {path="set_tier2_shaman-banner.blp", faction="Horde", class="SHAMAN", race="Tauren"},
            {path="set_tier1_shaman-banner.blp", faction="Horde", class="SHAMAN"},
            {path="set_tier1_warlock-banner.blp", faction="Horde", class="WARLOCK"},
        },
        epicmounts = {
            {path="epicmounts_human-banner.blp", faction="Alliance", race="Human", part=1},
            {path="epicmounts_dwarf-banner.blp", faction="Alliance", race="Dwarf", part=2},
            {path="epicmounts_nightelf-banner.blp", faction="Alliance", race="NightElf", part=3},
            {path="epicmounts_gnome-banner.blp", faction="Alliance", race="Gnome", part=4},
            {path="epicmounts_orc-banner.blp", faction="Horde", race="Orc", part=5},
            {path="epicmounts_troll-banner.blp", faction="Horde", race="Troll", part=8},
            {path="epicmounts_tauren-banner.blp", faction="Horde", race="Tauren", part=6},
            {path="epicmounts_undead-banner.blp", faction="Horde", race="Scourge", part=7},
            {path="epicmounts_skyborne-banner.blp", faction="Alliance", race="Skyborne", part=9, aspect=4/3, preprocessed=true},
        },
    }
    -- Approved faction-specific plate art, shared by each collection's class goals.
    for _, faction in ipairs({"ally", "horde"}) do
        local id = "pvp_set_plate_" .. faction
        local variants = {{path=id .. "-banner.blp", aspect=4/3, preprocessed=true}}
        B.artVariants[id] = variants
        for _, child in ipairs(FGT.armorCollections[id].armorChildren) do
            B.artVariants[child.id] = variants
        end
    end
    B.artVariants.collect_the_1_ring = {{path="collect_the_1_ring-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.set_dungeon1_druid = {{path="set_dungeon1_druid_nightelf-banner.blp", faction="Alliance", class="DRUID", race="NightElf", aspect=4/3, preprocessed=true}}
    B.artVariants.set_dungeon1_hunter = {
        {path="set_dungeon1_hunter_nightelf-banner.blp", faction="Alliance", class="HUNTER", race="NightElf", aspect=4/3, preprocessed=true},
        {path="set_dungeon1_hunter_tauren-banner.blp", faction="Horde", class="HUNTER", race="Tauren", aspect=4/3, preprocessed=true},
        {path="dungeon_hunter_human_male-banner.blp", faction="Alliance", race="Human", sex=2, aspect=4/3, preprocessed=true},
    }
    B.artVariants.set_dungeon2_hunter = {
        {path="set_dungeon2_hunter_tauren-banner.blp", faction="Horde", class="HUNTER", race="Tauren", aspect=4/3, preprocessed=true},
        {path="dungeon_hunter_human_male-banner.blp", faction="Alliance", race="Human", sex=2, aspect=4/3, preprocessed=true},
    }
    B.artVariants.set_dungeon1_mage = {
        {path="set_dungeon1_mage_human-banner.blp", faction="Alliance", class="MAGE", race="Human", aspect=4/3, preprocessed=true},
        {path="set_dungeon1_mage_troll-banner.blp", faction="Horde", class="MAGE", race="Troll", aspect=4/3, preprocessed=true},
    }
    B.artVariants.set_dungeon2_mage = {
        {path="set_dungeon2_mage_human-banner.blp", faction="Alliance", class="MAGE", race="Human", aspect=4/3, preprocessed=true},
        {path="set_dungeon2_mage_troll-banner.blp", faction="Horde", class="MAGE", race="Troll", aspect=4/3, preprocessed=true},
    }
    B.artVariants.set_dungeon1_warrior = {
        {path="set_dungeon1_warrior_dwarf-banner.blp", faction="Alliance", class="WARRIOR", race="Dwarf", aspect=4/3, preprocessed=true},
        {path="set_dungeon1_warrior_tauren-banner.blp", faction="Horde", class="WARRIOR", race="Tauren", aspect=4/3, preprocessed=true},
    }
    B.artVariants.set_dungeon2_warrior = {{path="set_dungeon1_warrior_tauren-banner.blp", faction="Horde", class="WARRIOR", race="Tauren", aspect=4/3, preprocessed=true}}
    B.artVariants.set_dungeon1_rogue = {{path="set_dungeon1_rogue_orc-banner.blp", faction="Horde", class="ROGUE", race="Orc", aspect=4/3, preprocessed=true}}
    B.artVariants.set_dungeon2_rogue = {{path="set_dungeon1_rogue_orc-banner.blp", faction="Horde", class="ROGUE", race="Orc", aspect=4/3, preprocessed=true}}
    B.artVariants.set_dungeon1_paladin = {
        {path="set_dungeon1_paladin_human-banner.blp", faction="Alliance", class="PALADIN", race="Human", aspect=4/3, preprocessed=true},
        {path="set_dungeon1_paladin_undead-banner.blp", faction="Horde", class="PALADIN", race="Scourge", aspect=4/3, preprocessed=true},
    }
    B.artVariants.set_dungeon2_paladin = {
        {path="set_dungeon2_paladin_human-banner.blp", faction="Alliance", class="PALADIN", race="Human", aspect=4/3, preprocessed=true},
        {path="set_dungeon2_paladin_undead-banner.blp", faction="Horde", class="PALADIN", race="Scourge", aspect=4/3, preprocessed=true},
    }
    B.artVariants.set_dungeon2_druid = {
        {path="set_dungeon2_druid_nightelf-banner.blp", faction="Alliance", class="DRUID", race="NightElf", aspect=4/3, preprocessed=true},
        {path="set_dungeon2_druid_troll-banner.blp", faction="Horde", class="DRUID", race="Troll", aspect=4/3, preprocessed=true},
    }
    B.artVariants.set_dungeon2_priest = {{path="set_dungeon2_priest_nightelf-banner.blp", faction="Alliance", class="PRIEST", race="NightElf", aspect=4/3, preprocessed=true}}
    B.artVariants.pvp_set_plate_ally_warrior = {
        {path="pvp_set_plate_ally_warrior_gnome_female-banner.blp", faction="Alliance", race="Gnome", sex=3, aspect=4/3, preprocessed=true},
        {path="pvp_set_plate_ally-banner.blp", aspect=4/3, preprocessed=true},
    }
    B.artVariants.pvp_set_plate_ally_paladin = {
        {path="pvp_field_marshal_s_aegis_paladin_m-banner.blp", faction="Alliance", race="Dwarf", sex=2, aspect=4/3, preprocessed=true},
        {path="pvp_set_plate_ally-banner.blp", aspect=4/3, preprocessed=true},
    }
    B.artVariants.widows_remorse = {{path="widows_remorse-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.lobotomizer = {{path="lobotomizer-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.demonslayer = {{path="demonslayer-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.claw_of_the_black_drake = {{path="claw_of_the_black_drake-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.might_of_menethil = {{path="might_of_menethil-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.sulthraze = {{path="sulthraze-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.fiery_war_axe = {{path="fiery_war_axe-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.viskag = {{path="viskag-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.unstoppable_force = {{path="unstoppable_force-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.immovable_object = {{path="immovable_object-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.wand_of_biting_cold = {{path="wand_of_biting_cold-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.mass_of_mcgowan = {{path="mass_of_mcgowan-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.twig_of_the_world_tree = {{path="twig_of_the_world_tree-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.black_amnesty = {{path="black_amnesty-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.brain_hacker = {{path="brain_hacker-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.cloak_of_flames = {{path="cloak_of_flames-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.cloak_of_the_shrouded_mists = {{path="cloak_of_the_shrouded_mists-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.crimson_shocker = {{path="crimson_shocker-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.draconian_deflector = {{path="draconian_deflector-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.dwarven_hand_cannon = {{path="dwarven_hand_cannon-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.wall_of_the_dead = {{path="wall_of_the_dead-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.doomfinger = {{path="doomfinger-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.cold_forged_hammer = {{path="cold_forged_hammer-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.crackling_staff = {{path="crackling_staff-banner.blp", faction="Alliance", aspect=4/3, preprocessed=true}}
    B.artVariants.crown_of_the_ogre_king = {{path="crown_of_the_ogre_king-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.social_dance_partners = {{path="social_dance_partners-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.drillborer_disk = {{path="drillborer_disk-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.electrified_dagger = {{path="electrified_dagger-banner.blp", faction="Alliance", aspect=4/3, preprocessed=true}}
    B.artVariants.eskhandars_right_claw = {{path="eskhandars_right_claw-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.fang_of_the_crystal_spider = {{path="fang_of_the_crystal_spider-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.felstriker = {{path="felstriker-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.heartseeker = {{path="heartseeker-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.skullflame_shield = {{path="skullflame_shield-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.the_untamed_blade = {{path="the_untamed_blade-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.viking_warhammer = {{path="viking_warhammer-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.barman_shanker = {{path="barman_shanker-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.claw_of_the_frost_wyrm = {{path="claw_of_the_frost_wyrm-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.gurubashi_dwarf_destroyer = {{path="gurubashi_dwarf_destroyer-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.hand_of_edward_the_odd = {{path="hand_of_edward_the_odd-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.hypnotic_blade = {{path="hypnotic_blade-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.ice_barbed_spear = {{path="ice_barbed_spear-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.lord_valthalaks_staff_of_command = {{path="lord_valthalaks_staff_of_command-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.masterwork_stormhammer = {{path="masterwork_stormhammer-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.phantom_blade = {{path="phantom_blade-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.red_dragonscale_protector = {{path="red_dragonscale_protector-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.skuls_ghastly_touch = {{path="skuls_ghastly_touch-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.staff_of_jordan = {{path="staff_of_jordan-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.wand_of_fates = {{path="wand_of_fates-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.att_bwl = {{path="att_bwl-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.core_hound_tooth = {{path="core_hound_tooth-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.bloodseeker = {{path="bloodseeker-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.blackcrow = {{path="blackcrow-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.brutality_blade = {{path="brutality_blade-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.set_scarlet_crusade = {{path="set_scarlet_crusade-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.ancient_bone_bow = {{path="ancient_bone_bow-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.annihilator = {{path="annihilator-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.azuresong_mageblade = {{path="azuresong_mageblade-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.social_chests = {{path="social_chests-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.social_dances = {
        {path="social_dances_alliance-banner.blp", faction="Alliance", aspect=4/3, preprocessed=true},
        {path="social_dances_horde-banner.blp", faction="Horde", aspect=4/3, preprocessed=true},
    }
    for _, city in ipairs({"stormwind", "ironforge", "darnassus", "gnomeregan", "orgrimmar", "undercity", "thunderbluff", "darkspear"}) do
        B.artVariants["cloth_" .. city] = {{path="cloth_donations-banner.blp", aspect=4/3, preprocessed=true}}
    end
    B.artVariants.tier3_rogue = {
        {path="tier3_rogue_human-banner.blp", faction="Alliance", race="Human", aspect=4/3, preprocessed=true},
        {path="tier3_rogue_orc_female-banner.blp", faction="Horde", race="Orc", sex=3, aspect=4/3, preprocessed=true},
        {path="tier3_rogue_orc_male-banner.blp", faction="Horde", race="Orc", sex=2, aspect=4/3, preprocessed=true},
    }
    B.artVariants.tier3_priest = {
        {path="tier3_priest_gnome-banner.blp", faction="Alliance", race="Gnome", aspect=4/3, preprocessed=true},
        {path="tier3_priest_troll_male-banner.blp", faction="Horde", race="Troll", sex=2, aspect=4/3, preprocessed=true},
    }
    B.artVariants.pvp_set_mail_ally = {{path="pvp_set_mail_ally-banner.blp", aspect=4/3, preprocessed=true}}
    for _, child in ipairs(FGT.armorCollections.pvp_set_mail_ally.armorChildren) do
        B.artVariants[child.id] = B.artVariants.pvp_set_mail_ally
    end
    B.pvpArtVariants = {
        {path="set_tier2_warrior-alliance-banner.blp", faction="Alliance"},
        {path="set_tier2_warrior-banner.blp", faction="Horde"},
    }
    -- Shared combat artwork for kills and duels on either faction.
    B.artVariants.social_buffs = {
        {path="social_buffs_alliance-banner.blp", faction="Alliance", class="PRIEST", aspect=4/3, preprocessed=true},
        {path="social_buffs_alliance-banner.blp", faction="Alliance", class="WARRIOR", aspect=4/3, preprocessed=true},
        {path="social_buffs_alliance-banner.blp", faction="Alliance", class="SHAMAN", aspect=4/3, preprocessed=true},
        {path="social_buffs_alliance-banner.blp", faction="Alliance", class="WARLOCK", aspect=4/3, preprocessed=true},
        {path="social_buffs_alliance-banner.blp", faction="Alliance", class="HUNTER", aspect=4/3, preprocessed=true},
        {path="social_buffs_mage-banner.blp", class="MAGE", aspect=4/3, preprocessed=true},
        {path="social_buffs_druid-banner.blp", class="DRUID", aspect=4/3, preprocessed=true},
        {path="social_buffs_paladin-banner.blp", class="PALADIN", aspect=4/3, preprocessed=true},
        {path="social_buffs_priest-banner.blp", class="PRIEST", aspect=4/3, preprocessed=true},
    }
    B.artVariants.pvp_hk = {{path="pvp_drums_of_war-banner.blp"}}
    B.artVariants.pvp_duelist = {{path="pvp_drums_of_war-banner.blp"}}
    B.artVariants.pvp_rank14_ally = {{path="pvp_rank14-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.pvp_rank14_horde = B.artVariants.pvp_rank14_ally
    B.artVariants.pvp_set_mail_horde = {{path="pvp_set_mail_horde-banner.blp"}}
    B.artVariants.pvp_set_mail_horde_shaman = {{path="pvp_set_mail_horde_shaman-banner.blp"}}
    B.artVariants.pvp_set_cloth_ally = {{path="pvp_set_cloth_ally-banner.blp"}}
    B.artVariants.pvp_set_cloth_horde = {{path="pvp_set_cloth_horde-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.pvp_set_leather_ally = {{path="pvp_set_leather_ally-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.pvp_set_leather_ally_druid = {
        {path="pvp_field_marshal_s_sanctuary_druid_m-banner.blp", faction="Alliance", race="NightElf", sex=2, aspect=4/3, preprocessed=true},
        {path="pvp_set_leather_ally-banner.blp", aspect=4/3, preprocessed=true},
    }
    B.artVariants.pvp_set_cloth_ally_priest = {
        {path="pvp_field_marshal_s_raiment_priest_f-banner.blp", faction="Alliance", race="Human", sex=3, aspect=4/3, preprocessed=true},
        {path="pvp_set_cloth_ally-banner.blp"},
    }
    B.artVariants.pvp_set_cloth_ally_mage = {
        {path="pvp_field_marshal_s_regalia_mage_f-banner.blp", faction="Alliance", race="Human", sex=3, aspect=4/3, preprocessed=true},
        {path="pvp_set_cloth_ally-banner.blp"},
    }
    B.artVariants.pvp_set_cloth_ally_warlock = {
        {path="pvp_field_marshal_s_threads_warlock_f-banner.blp", faction="Alliance", race="Gnome", sex=3, aspect=4/3, preprocessed=true},
        {path="pvp_set_cloth_ally-banner.blp"},
    }
    B.artVariants.pvp_set_leather_ally_rogue = {
        {path="pvp_field_marshal_s_vestments_rogue_m-banner.blp", faction="Alliance", race="NightElf", sex=2, aspect=4/3, preprocessed=true},
        {path="pvp_set_leather_ally-banner.blp", aspect=4/3, preprocessed=true},
    }
    B.artVariants.set_dungeon1_priest = {
        {path="set_dungeon1_priest_dwarf-banner.blp", faction="Alliance", class="PRIEST", race="Dwarf", aspect=4/3, preprocessed=true},
        {path="key_strat-banner.blp"},
    }
    B.artVariants.set_tier1_hunter = {
        {path="set_tier1_hunter_human_female-banner.blp", faction="Alliance", race="Human", sex=3, aspect=4/3, preprocessed=true},
        {path="set_tier1_hunter_nightelf_male-banner.blp", faction="Alliance", race="NightElf", sex=2, aspect=4/3, preprocessed=true},
        {path="set_tier1_hunter_tauren_male-banner.blp", faction="Horde", race="Tauren", sex=2, aspect=4/3, preprocessed=true},
        {path="set_tier1_hunter-alliance-banner.blp", faction="Alliance", aspect=4/3, preprocessed=true},
    }
    B.artVariants.set_dungeon2_shaman = {
        {path="set_dungeon2_shaman_orc-banner.blp", faction="Horde", class="SHAMAN", race="Orc", aspect=4/3, preprocessed=true},
        {path="set_dungeon2_shaman-banner.blp", aspect=4/3, preprocessed=true},
    }
    B.artVariants.pvp_mount_ally = {{path="pvp_mount_ally-banner.blp"}}
    B.artVariants.pvp_mount_horde = {{path="pvp_mount_horde-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.pvp_avmount_ally = {{path="pvp_mount_ally-banner.blp"}}
    B.artVariants.pvp_avmount_horde = {{path="pvp_av_horde-banner.blp"}}
    -- Ambassador banners follow the logged-in character's race: each capital city for its
    -- races, the current image (Stormwind / Orgrimmar) for everyone else, including both
    -- Skyborne and an unknown race. `pending=true` keeps a variant out of use until its
    -- approved texture is in Media/ (a missing file would draw as a blank or green square):
    -- when the BLP lands, delete `pending=true` (tools/check.py lists any still pending).
    -- A new image has no light until its own spec is added to B.glows, keyed by the image.
    B.artVariants.rep_ambassador_ally = {
        {path="rep_ambassador_ally_ironforge-banner.blp", faction="Alliance", race="Dwarf", aspect=4/3, preprocessed=true},
        {path="rep_ambassador_ally_ironforge-banner.blp", faction="Alliance", race="Gnome", aspect=4/3, preprocessed=true},
        {path="rep_ambassador_ally_darnassus-banner.blp", faction="Alliance", race="NightElf", aspect=4/3, preprocessed=true},
    }
    B.artVariants.rep_ambassador_horde = {
        {path="rep_ambassador_horde_thunderbluff-banner.blp", faction="Horde", race="Tauren", aspect=4/3, preprocessed=true},
        {path="rep_ambassador_horde_undercity-banner.blp", faction="Horde", race="Scourge", aspect=4/3, preprocessed=true},
    }
    table.insert(B.artVariants.tier3_rogue, {path="tier3_rogue_troll-banner.blp", faction="Horde", race="Troll", aspect=4/3, preprocessed=true})
    B.artVariants.set_tier1_shaman = {
        {path="set_tier1_shaman_orc_female-banner.blp", faction="Horde", race="Orc", sex=3, aspect=4/3, preprocessed=true},
        {path="set_tier1_shaman_troll-banner.blp", faction="Horde", race="Troll", aspect=4/3, preprocessed=true},
    }
    for _, id in ipairs({"set_dungeon1_warlock", "set_dungeon2_warlock"}) do
        B.artVariants[id] = {{path="allclasses_troll_warlock-banner.blp", faction="Horde", race="Troll", aspect=4/3, preprocessed=true}}
    end
    table.insert(B.artVariants.set_dungeon2_warlock, 1, {path="set_dungeon2_warlock_orc-banner.blp", faction="Horde", class="WARLOCK", race="Orc", aspect=4/3, preprocessed=true})
    table.insert(B.artVariants.set_dungeon1_warlock, 1, {path="set_dungeon1_warlock_gnome-banner.blp", faction="Alliance", class="WARLOCK", race="Gnome", aspect=4/3, preprocessed=true})
    table.insert(B.artVariants.set_dungeon1_warlock, 2, {path="set_dungeon1_warlock_orc-banner.blp", faction="Horde", class="WARLOCK", race="Orc", aspect=4/3, preprocessed=true})
    table.insert(B.artVariants.social_buffs, 1, {path="social_buffs_horde-banner.blp", faction="Horde", class="MAGE", aspect=4/3, preprocessed=true})
    table.insert(B.artVariants.social_buffs, {path="social_buffs_horde-banner.blp", faction="Horde", aspect=4/3, preprocessed=true})
    B.artVariants.pvp_set_mail_horde = {{path="pvp_troll_hunter_mail-banner.blp", aspect=4/3, preprocessed=true}}
    B.artVariants.pvp_set_plate_horde_warrior = {
        {path="pvp_warlord_s_battlegear_warrior_f-banner.blp", faction="Horde", race="Troll", sex=3, aspect=4/3, preprocessed=true},
        {path="pvp_set_plate_horde-banner.blp", aspect=4/3, preprocessed=true},
    }
    B.artVariants.pvp_set_mail_horde_shaman = {
        {path="pvp_warlord_s_earthshaker_shaman_f-banner.blp", faction="Horde", race="Tauren", sex=3, aspect=4/3, preprocessed=true},
        {path="pvp_set_mail_horde_shaman-banner.blp"},
    }
    B.artVariants.pvp_set_leather_horde_druid = {
        {path="pvp_warlord_s_sanctuary_druid_f-banner.blp", faction="Horde", race="Tauren", sex=3, aspect=4/3, preprocessed=true},
        {path="pvp_warlord_s_sanctuary_druid_m-banner.blp", faction="Horde", race="Tauren", sex=2, aspect=4/3, preprocessed=true},
        {path="set_tier2_warrior-banner.blp"},
    }
    B.artVariants.pvp_set_cloth_horde_warlock = {
        {path="pvp_warlord_s_threads_warlock_m-banner.blp", faction="Horde", race="Orc", sex=2, aspect=4/3, preprocessed=true},
        {path="pvp_set_cloth_horde-banner.blp", aspect=4/3, preprocessed=true},
    }
    B.artVariants.pvp_set_cloth_horde_mage = {
        {path="pvp_warlord_s_regalia_mage_m-banner.blp", faction="Horde", race="Orc", sex=2, aspect=4/3, preprocessed=true},
        {path="pvp_set_cloth_horde-banner.blp", aspect=4/3, preprocessed=true},
    }
    function B:PlayerArtContext()
        -- Use stable file tokens, not localized class/race display names.
        local race, class
        if UnitRace then race = select(2, UnitRace("player")) end
        if UnitClass then class = select(2, UnitClass("player")) end
        return {race=race, class=class, sex=UnitSex and UnitSex("player"), faction=UnitFactionGroup and UnitFactionGroup("player")}
    end
    function B:BestArtVariant(variants, player)
        local best, score = nil, -1
        for _, variant in ipairs(variants or {}) do
            if not variant.pending
                and (not variant.faction or variant.faction == player.faction)
                and (not variant.class or variant.class == player.class)
                and (not variant.race or variant.race == player.race)
                and (not variant.sex or variant.sex == player.sex) then
                local weight = (variant.class and 100 or 0) + (variant.race and 20 or 0)
                    + (variant.faction and 10 or 0) + (variant.sex and 1 or 0)
                if weight > score then best, score = variant, weight end
            end
        end
        return best
    end
    -- Only the logged-in character's skills choose profession artwork.
    -- Keep a random choice until the eligible pool changes or /reload.
    B.professionArt = {
        Engineering = "prof_engineering-banner.blp",
        Mining = "prof_mining-banner.blp",
        Herbalism = "prof_herbalism-banner.blp",
        Alchemy = "prof_alchemy-banner.blp",
        ["First Aid"] = "prof_first_aid-banner.blp",
        Cooking = "prof_cooking-banner.blp",
        Fishing = "prof_fishing-banner.blp",
        Blacksmithing = "prof_blacksmithing-banner.blp",
        Leatherworking = "prof_leatherworking-banner.blp",
        Enchanting = "prof_enchanting-banner.blp",
        Tailoring = "prof_tailoring-banner.blp",
    }
    B.professionArtChoices = {}
    function B:ProfessionArt(goal)
        if not goal or goal.category ~= "Profession" or not goal.group then return nil end
        local me = Roster()[CharKey()]
        local pool = {}
        for _, step in ipairs(goal.steps or {}) do
            local skill = step.auto and step.auto.skill
            local path = skill and self.professionArt[skill.name]
            if path and UnitFactionGroup("player") == "Horde" then
                if skill.name == "Engineering" then path = "prof_engineering-horde-banner.blp"
                elseif skill.name == "Blacksmithing" then path = "prof_blacksmithing-horde-banner.blp" end
            end
            if path and me and me.skills and (me.skills[skill.name] or 0) > 0 then
                pool[#pool+1] = path
            end
        end
        if #pool == 0 then return nil end
        local key, signature = CharKey() .. ":" .. goal.id, table.concat(pool, ":")
        local choice = self.professionArtChoices[key]
        if not choice or choice.signature ~= signature then
            choice = {signature=signature, path=pool[math.random(#pool)]}
            self.professionArtChoices[key] = choice
        end
        return choice.path, 4/3, true
    end
    -- A Library goal's own banner for `who`, or nil when it only has the shared art.
    function B:OwnArt(id, who)
        local path, aspect, preprocessed = self:ResolveArt(id, who)
        if path and path ~= self.artPaths.allclasses then return path, aspect, preprocessed end
    end
    -- A Gear Planner set shows the art of what it is built around, for the character it was planned
    -- for (an alt's set keeps the alt's art whoever is logged in). Karl, 2026-10-28: its weapon first
    -- (a Hunter's ranged weapon before the others), then the Library set most of its armor comes from
    -- (two pieces or more, so one stray piece does not take over), then the owner's race and class,
    -- then the owner's faction. Only goals with their own banner count; shared art is the last resort.
    local SET_WEAPONS, HUNTER_WEAPONS = { 16, 17, 18 }, { 18, 16, 17 }
    B.factionArt = {
        Alliance = "set_forever_raid_alliance-banner.blp",
        Horde = "set_forever_raid_horde-banner.blp",
    }
    function B:GearSetArt(goal, owner)
        -- the Horde Feral sets, every level: the Tauren cat, the Tauren bear
        local preset = goal.plannerPreset
        if type(preset) == "string" and preset:match("^druid_feral_%d+_horde$") then
            return "planner_druid_feral_20_horde-banner.blp", 4/3, true
        end
        if type(preset) == "string" and preset:match("^druid_feral_tank_%d+_horde$") then
            return "planner_druid_feral_tank_20_horde-banner.blp", 4/3, true
        end
        local Cat, bySlot = FGT.GearCatalog, {}
        for _, step in ipairs(goal.steps or {}) do
            local item = step.plannerSlot and step.auto and step.auto.item
            if type(item) == "number" then bySlot[step.plannerSlot] = item end
        end
        if Cat and Cat.GoalFor then
            for _, slot in ipairs(owner.class == "HUNTER" and HUNTER_WEAPONS or SET_WEAPONS) do
                local library, kind = nil, nil
                if bySlot[slot] then library, kind = Cat.GoalFor(bySlot[slot], owner.faction) end
                if library and kind == "reward" then
                    local path, aspect, preprocessed = self:OwnArt(library.id, owner)
                    if path then return path, aspect, preprocessed end
                end
            end
            local sets, order = {}, {}
            for _, slot in ipairs(Cat.SLOT_ORDER) do
                local library, kind = nil, nil
                if bySlot[slot] then library, kind = Cat.GoalFor(bySlot[slot], owner.faction) end
                if library and kind == "set" then
                    if not sets[library.id] then sets[library.id] = 0; order[#order + 1] = library end
                    sets[library.id] = sets[library.id] + 1
                end
            end
            -- most pieces first; a tie keeps the set worn highest on the body (slot order)
            local rank = {}
            for i, library in ipairs(order) do rank[library.id] = i end
            table.sort(order, function(a, b)
                if sets[a.id] ~= sets[b.id] then return sets[a.id] > sets[b.id] end
                return rank[a.id] < rank[b.id]
            end)
            for _, library in ipairs(order) do
                if sets[library.id] < 2 then break end
                local path, aspect, preprocessed = self:OwnArt(library.id, owner)
                if path then return path, aspect, preprocessed end
            end
        end
        local pick = self:BestArtVariant(self.artVariants.allclasses, owner)
        if pick then return pick.path, pick.aspect or (4/3), pick.preprocessed ~= false end
        local faction = owner.faction and self.factionArt[owner.faction]
        if faction then return faction, 4/3, true end
        return self.artPaths.allclasses, self.artAspects.allclasses or 1, self.preprocessed.allclasses or false
    end
    -- `who` (optional) chooses variants for another character; the logged-in one by default.
    function B:ResolveArt(id, who)
        local player = who or self:PlayerArtContext()
        local goal = FGT.GoalById(id)
        local professionPath, professionAspect, professionProcessed = self:ProfessionArt(goal)
        if professionPath then return professionPath, professionAspect, professionProcessed end
        if goal and goal.plannerOwner then
            local c = Roster()[goal.plannerOwner]
            local owner = c and { faction = c.faction, class = c.class, race = c.race, sex = c.sex } or player
            return self:GearSetArt(goal, owner)
        end
        local pvp = goal and goal.category == "PvP"
        if pvp then
            -- A PvP goal keeps its own faction, while a matching character
            -- can select approved race and sex artwork for that faction.
            local ownFaction = player.faction == goal.faction
            player = {faction=goal.faction, race=ownFaction and player.race or nil,
                sex=ownFaction and player.sex or nil}
        end
        local choices = self.artVariants[id]
            or (pvp and goal.armorParent and self.artVariants[goal.armorParent])
            or (pvp and id ~= "pvp_av_horde" and self.pvpArtVariants)
        local best = self:BestArtVariant(choices, player)
        if not best and id == "epicmounts" then
            -- Missing race art: prefer a sole selected mount in this faction.
            local selected = ForeverGoalTrackerDB and ForeverGoalTrackerDB.activeParts
                and ForeverGoalTrackerDB.activeParts.epicmounts or {}
            local count, part = 0, nil
            for key, active in pairs(selected) do
                if active then count, part = count + 1, key end
            end
            for _, variant in ipairs(choices) do
                if count == 1 and variant.part == part and variant.faction == player.faction then best = variant end
            end
            -- A faction mount is the final fallback when its race has no art.
            if not best then
                for _, variant in ipairs(choices) do
                    if variant.faction == player.faction then best = variant; break end
                end
            end
        end
        if best then return best.path, best.aspect or (4/3), best.preprocessed ~= false end
        local variants = self.factionArtPaths[id]
        return (variants and variants[player.faction]) or self.artPaths[id],
            self.artAspects[id] or 1, self.preprocessed[id] or false
    end
    function B:ArtPath(id)
        local path = self:ResolveArt(id)
        return path
    end
    -- Approved monochrome masters need no runtime desaturation.
    -- Older color banners keep their existing look until their final pass.
    B.preprocessed = {
        rep_ambassador_horde=true,
        rep_ambassador_ally=true,
        fishing_extravaganza=true,
        set_tier25=true,
        tier3=true, att_naxx=true,
        rep_argentdawn=true,
        epicmounts=true,
        ashbringer=true, atiesh=true, sulfuras=true, thunderfury=true,
        rhokdelar=true, raid_ony=true, mount_dreadsteed=true,
        quelserrar=true, benediction=true, raid_bwl=true, zinrokh=true,
        sword_of_zeal=true,
        staff_of_the_ruins=true,
        staff_of_dominance=true,
        spinal_reaper=true,
        silent_fang=true,
        shadowstrike=true,
        rod_of_the_ogre_magi=true,
        hungering_cold=true,
        maladath=true,
        destiny=true,
        touch_of_chaos=true,
        thrash_blade=true,
        wand_of_eternal_light=true,
        wraith_scythe=true,
        hammer_of_grace=true,
        cruel_hand_of_timmy=true,
        raid_kazzak=true,
        ashkandi=true,
        bonereavers_edge=true,
        deathbringer=true,
        flame_wrath=true,
        frostguard=true,
        gift_of_the_elven_magi=true,
        glacial_blade=true,
        gutgore_ripper=true,
        halberd_of_smiting=true,
        illusionary_rod=true,
        inventors_focal_sword=true,
        jindos_judgement=true,
        krol_blade=true,
        mograines_might=true,
        obsidian_edged_blade=true,
        headmasters_charge=true,
        aurastone_hammer=true,
        lava_dredger=true,
        will_of_arlokk=true,
        mandokirs_sting=true,
        perditions_blade=true,
        raid_mc=true, att_mc=true, set_tier1=true,
        lokdelar=true, frostsaber=true, set_viper=true, rep_cenarion=true, key_scholo=true,
    }
    -- Individual sets can carry their own banner; other sets retain the
    -- collection's existing artwork until a dedicated image is approved.
    for _, parent in pairs(FGT.armorCollections) do
        for _, child in ipairs(parent.armorChildren) do
            B.artPaths[child.id] = B.artPaths[parent.id]
            B.artAspects[child.id] = B.artAspects[parent.id]
            B.preprocessed[child.id] = B.preprocessed[parent.id]
        end
    end
    for _, id in ipairs({"set_tier1_rogue", "set_tier2_rogue", "tier3_rogue",
            "set_tier1_hunter", "set_tier2_hunter", "tier3_hunter", "set_tier1_mage", "set_tier2_mage",
            "set_tier1_warrior", "set_tier2_warrior", "set_tier1_druid", "set_tier2_druid",
            "set_tier1_shaman", "set_tier2_shaman", "tier3_druid", "set_tier1_warlock", "set_tier2_warlock",
            "tier3_warrior", "tier3_mage", "tier3_priest", "tier3_shaman", "tier3_warlock", "tier3_paladin", "set_tier2_paladin", "set_tier1_priest", "set_tier2_priest", "set_violet_sorcerer", "raid_hyjal", "raid_barrow",
            "raid_aq20", "raid_aq40", "mount_deathcharger", "raid_zg", "key_dm", "mount_qiraji", "rep_timbermaw", "gold_5k", "set_tier1_paladin"}) do
        B.artPaths[id] = id .. "-banner.blp"
        B.artAspects[id], B.preprocessed[id] = 4/3, true
    end
    for _, id in ipairs({"rep_zandalar"}) do
        B.artPaths[id] = B.artPaths.raid_zg
        B.artAspects[id], B.preprocessed[id] = 4/3, true
    end
    B.artPaths.mount_raptor = "mount_raptor-banner.blp"
    B.artAspects.mount_raptor, B.preprocessed.mount_raptor = 4/3, true
    -- Place Campfires uses its own campfire scene.
    B.artPaths.social_campfires = "social_campfires-banner.blp"
    B.artPaths.social_friends = "social_friends-banner.blp"
    B.artPaths.social_cheers = "social_cheers-banner.blp"
    B.artPaths.social_waves = "social_waves-banner.blp"
    B.artPaths.social_guild = "social_guild-banner.blp"
    B.artPaths.social_guild_dungeon = "social_guild_dungeon-banner.blp"
    B.artPaths.social_hugs = "social_hugs-banner.blp"
    B.artPaths.social_lol = "social_lol-banner.blp"
    B.artAspects.social_lol, B.preprocessed.social_lol = 4/3, true
    B.artAspects.social_hugs, B.preprocessed.social_hugs = 4/3, true
    B.artPaths.arcanite_reaper = "arcanite_reaper-banner.blp"
    B.artAspects.arcanite_reaper, B.preprocessed.arcanite_reaper = 4/3, true
    B.artPaths.teebus = "teebus-banner.blp"
    B.artAspects.teebus, B.preprocessed.teebus = 4/3, true
    B.artPaths.social_guild_raid = "social_guild_raid-banner.blp"
    B.artAspects.social_guild_raid, B.preprocessed.social_guild_raid = 4/3, true
    B.artPaths.social_trades = "social_trades-banner.blp"
    B.artAspects.social_trades, B.preprocessed.social_trades = 4/3, true
    B.artPaths.tier3_warrior = "tier3_warrior_koringar-banner.blp"
    B.artAspects.tier3_warrior, B.preprocessed.tier3_warrior = 4/3, true
    for _, id in ipairs({"aegis_of_the_blood_god", "elemental_mage_staff", "elementium_reinforced_bulwark",
            "blastershot_launcher", "the_shatterer", "cruel_barb", "taldramir"}) do
        B.artPaths[id] = id .. "-banner.blp"
        B.artAspects[id], B.preprocessed[id] = 4/3, true
    end
    B.artAspects.social_guild_dungeon, B.preprocessed.social_guild_dungeon = 4/3, true
    B.artPaths.social_summons = "social_summons-banner.blp"
    B.artPaths.set_partners_in_crime = "set_partners_in_crime-banner.blp"
    B.artAspects.set_partners_in_crime, B.preprocessed.set_partners_in_crime = 4/3, true
    B.artAspects.social_summons, B.preprocessed.social_summons = 4/3, true
    B.artAspects.social_waves, B.preprocessed.social_waves = 4/3, true
    B.artAspects.social_guild, B.preprocessed.social_guild = 4/3, true
    B.artAspects.social_cheers, B.preprocessed.social_cheers = 4/3, true
    B.artAspects.social_friends, B.preprocessed.social_friends = 4/3, true
    B.artAspects.social_campfires, B.preprocessed.social_campfires = 4/3, true
    B.artPaths.wolfsbane = "wolfsbane-banner.blp"
    -- Forsaken Charger: the Undead Paladin leveling portrait until it has its own banner (Karl, 2026-11-11).
    B.artPaths.mount_forsaken_charger = "allclasses_undead_paladin-banner.blp"
    B.artAspects.mount_forsaken_charger, B.preprocessed.mount_forsaken_charger = 4/3, true
    B.artPaths.key_ubrs = "key_ubrs-banner.blp"
    B.artPaths.key_brd = "key_ubrs-banner.blp"
    B.artAspects.key_brd, B.preprocessed.key_brd = 4/3, true
    B.artAspects.key_ubrs, B.preprocessed.key_ubrs = 4/3, true
    B.artPaths.key_strat = "key_strat-banner.blp"
    B.artAspects.key_strat, B.preprocessed.key_strat = 4/3, true
    B.artPaths.rep_hydraxian = "rep_hydraxian-banner.blp"
    B.artAspects.rep_hydraxian, B.preprocessed.rep_hydraxian = 4/3, true
    B.artPaths.rep_nozdormu = "rep_nozdormu-banner.blp"
    B.artAspects.rep_nozdormu, B.preprocessed.rep_nozdormu = 4/3, true
    B.artAspects.mount_charger, B.preprocessed.mount_charger = 4/3, true
    B.artAspects.raid_naxx, B.preprocessed.raid_naxx = 4/3, true
    B.artPaths.att_bwl = "raid_bwl-banner.blp"
    B.artAspects.att_bwl, B.preprocessed.att_bwl = 4/3, true
    B.artPaths.set_dungeon1_hunter = "set_dungeon1_hunter-banner.blp"
    B.artPaths.set_tier25_hunter = "set_tier25_hunter-banner.blp"
    B.artAspects.set_tier25_hunter, B.preprocessed.set_tier25_hunter = 4/3, true
    for _, id in ipairs({"set_tier25_mage", "set_tier25_priest", "set_tier25_warlock"}) do
        B.artPaths[id] = "set_tier25_cloth-banner.blp"
        B.artAspects[id], B.preprocessed[id] = 4/3, true
    end
    for _, id in ipairs({"set_tier25_druid", "set_tier25_rogue"}) do
        B.artPaths[id] = "set_tier25_leather-banner.blp"
        B.artAspects[id], B.preprocessed[id] = 4/3, true
    end
    for _, id in ipairs({"set_tier25_paladin", "set_tier25_warrior"}) do
        B.artPaths[id] = "set_tier25_plate-banner.blp"
        B.artAspects[id], B.preprocessed[id] = 4/3, true
    end
    B.artAspects.set_dungeon1_hunter, B.preprocessed.set_dungeon1_hunter = 4/3, true
    B.artPaths.set_dungeon2 = "set_dungeon2-banner.blp"
    B.artAspects.set_dungeon2, B.preprocessed.set_dungeon2 = 4/3, true
    for _, child in ipairs(FGT.armorCollections.set_dungeon2.armorChildren) do
        B.artPaths[child.id] = "set_dungeon2-banner.blp"
        B.artAspects[child.id], B.preprocessed[child.id] = 4/3, true
    end
    B.artPaths.set_dungeon2_hunter = "set_dungeon2_hunter-banner.blp"
    B.artAspects.set_dungeon2_hunter, B.preprocessed.set_dungeon2_hunter = 4/3, true
    B.artPaths.set_dungeon1_warrior = "set_dungeon1_warrior-banner.blp"
    B.artAspects.set_dungeon1_warrior, B.preprocessed.set_dungeon1_warrior = 4/3, true
    B.artPaths.set_dungeon1_warlock = "set_dungeon1_warlock-banner.blp"
    B.artAspects.set_dungeon1_warlock, B.preprocessed.set_dungeon1_warlock = 4/3, true
    B.artPaths.set_dungeon1_shaman = "set_dungeon1_shaman-banner.blp"
    B.artAspects.set_dungeon1_shaman, B.preprocessed.set_dungeon1_shaman = 4/3, true
    B.artPaths.set_dungeon1_paladin = "set_dungeon1_paladin-banner.blp"
    B.artAspects.set_dungeon1_paladin, B.preprocessed.set_dungeon1_paladin = 4/3, true
    B.artPaths.att_ony_horde = "att_ony_horde-banner.blp"
    B.artAspects.att_ony_horde, B.preprocessed.att_ony_horde = 4/3, true
    B.artPaths.att_ony_ally = "att_ony_ally-banner.blp"
    B.artAspects.att_ony_ally, B.preprocessed.att_ony_ally = 4/3, true
    for _, id in ipairs({"set_dungeon1_mage", "set_dungeon1_rogue", "set_dungeon1_druid"}) do
        B.artPaths[id] = "set_dungeon2-banner.blp"
        B.artAspects[id], B.preprocessed[id] = 4/3, true
    end
    B.artAspects.wolfsbane, B.preprocessed.wolfsbane = 4/3, true
    B.artPaths.mount_tiger = "mount_tiger-banner.blp"
    B.artAspects.mount_tiger, B.preprocessed.mount_tiger = 4/3, true
    -- Keep the approved lone battle tank shared by the four AQ40 colors,
    -- independently of future artwork on the Scarab Lord's black mount.
    for _, color in ipairs({"blue", "green", "yellow", "red"}) do
        local id = "mount_qiraji_" .. color
        B.artPaths[id] = "mount_qiraji_aq-banner.blp"
        B.artAspects[id], B.preprocessed[id] = 4/3, true
    end
    -- Shared artwork for PvP ranks, mounts, reputation and class sets.
    for _, goal in ipairs(FGT.goals) do
        if goal.category == "PvP" then
            B.artPaths[goal.id] = "pvp_shared-banner.blp"
            B.artAspects[goal.id], B.preprocessed[goal.id] = 4/3, true
        end
    end
    B.artPaths.pvp_av_horde = "pvp_av_horde-banner.blp"
    B.artAspects.pvp_av_horde, B.preprocessed.pvp_av_horde = 4/3, true
    -- Dedicated reputation banners take precedence over shared PvP art.
    for _, id in ipairs({"rep_thorium", "pvp_wsg_ally", "pvp_wsg_horde", "pvp_av_ally", "pvp_darkspear_raiders", "pvp_theramore_expedition"}) do
        local path = id .. "-banner.blp"
        B.artPaths[id] = path
        B.artAspects[id], B.preprocessed[id] = 4/3, true
        B.artVariants[id] = {{path=path, aspect=4/3, preprocessed=true}}
    end
    -- Leveling art follows the logged-in character, independent of selected
    -- classes and the account roster. Shared art covers missing variants.
    B.artPaths.allclasses = "pvp_shared-banner.blp"
    B.artAspects.allclasses, B.preprocessed.allclasses = 4/3, true
    B.artVariants.set_forever_raid = {
        {path="set_forever_raid_alliance-banner.blp", faction="Alliance", aspect=4/3, preprocessed=true},
        {path="set_forever_raid_horde-banner.blp", faction="Horde", aspect=4/3, preprocessed=true},
    }
    B.artPaths.set_forever_raid = "set_forever_raid_alliance-banner.blp"
    B.artAspects.set_forever_raid, B.preprocessed.set_forever_raid = 4/3, true
    for _, child in ipairs(FGT.armorCollections.set_forever_raid.armorChildren) do
        B.artVariants[child.id] = B.artVariants.set_forever_raid
        B.artPaths[child.id] = "set_forever_raid_alliance-banner.blp"
        B.artAspects[child.id], B.preprocessed[child.id] = 4/3, true
    end
    for _, id in ipairs({"pvp_ab_ally", "pvp_ab_horde"}) do
        B.artPaths[id] = "pvp_arathi-banner.blp"
        B.artAspects[id], B.preprocessed[id] = 4/3, true
        B.artVariants[id] = {{path="pvp_arathi-banner.blp"}}
    end
    -- Brightness tuning multiplies the existing reveal and bottom fades.
    -- Approved defaults go here; in-game overrides are saved per goal.
    B.artOpacity = {}
    function B:GetArtOpacity()
        local id = self.goal and self.goal.id
        local db = ForeverGoalTrackerDB
        local value = id and db and db.bannerOpacity and db.bannerOpacity[id]
        if value == nil then value = id and self.artOpacity[id] end
        return math.max(0, math.min(1, tonumber(value) or 1))
    end
    B.imageSeen = {} -- per-session, never written to SavedVariables
    -- A soft light that breathes at the heart of some banner art (Thunderfury's
    -- gem). `glows[goalId] = { u, v, size, { r, g, b } }`: u and v are where it
    -- sits in the artwork (0 to 1 from its top left), size is a share of the
    -- art's width; `strength` scales one goal's light, `raysStrength` its
    -- rays alone, `turn` the seconds per full turn of the rays (180). Both lights sit on the panel between the photo and its
    -- shading, and fade toward the left exactly as the photo does.
    -- falling snow over the whole art (see the particles below)
    local function Snow(count)
        return { fall = true, box = { 0.0, 1.0, 0.0, 1.0 }, count = count, blurShare = 0.15, rise = 0.55 }
    end
    local function Motes(box, count, scale)
        return { float = true, box = box, count = count, blurShare = 0.12, rise = 0.06, scale = scale }
    end
    -- sunlight: rays from a source plus motes drifting in the light
    local function Sunlight(sunrays, box, motes, extra)
        sunrays.wide, sunrays.streaks = true, true -- a faint wide layer, and visible streaks that fade in and out
        local spec = { 0.5, 0.4, 0.3, { 1, 1, 1 }, glow = false, strength = 0.6,
            sunrays = sunrays, embers = Motes(box, motes or 20) }
        -- extras: a soft `beam`, a bloom glow (u, v, size and glow = true), embers...
        for k, v in pairs(extra or {}) do spec[k] = v end
        return spec
    end
    -- Blown sand (Karl, 2026-10-14) for desert and barren banners: grains streaking sideways
    -- and faint dust puffs, quickening in slow gusts. `box` is where it blows (usually the
    -- lower part of the art), `wind` its direction in degrees (default 180, straight toward
    -- the left; y runs down the screen, so below 180 leans down, above 180 leans up).
    local function Sand(box, count, wind)
        return { drift = true, box = box, count = count, blurShare = 0.12, rise = 0.55, wind = wind, strength = 1.4 }
    end
    local function SnowOnly(count)
        return { 0.5, 0.4, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9, embers = Snow(count) }
    end
    -- Druid and nature banners keep the page's windy drifting leaves (Ambience.lua, Forever only)
    -- in addition to whatever lights and particles they have (Karl, 2026-10-13). Any banner with
    -- particles normally hides them; list a banner here, by image or by goal id, to keep them.
    -- New druid or nature artwork belongs in this list.
    B.leafy = {
        ["social_buffs_druid-banner.blp"] = true,            -- Buff Others, Druid
        ["rep_ambassador_ally_darnassus-banner.blp"] = true, -- Darnassus
        ["set_tier1_druid-banner.blp"] = true, ["set_tier2_druid-banner.blp"] = true,
        ["tier3_druid-banner.blp"] = true, ["set_tier2_druid-horde-banner.blp"] = true,  -- druid sets
        ["tier3_druid_nightelf_female-banner.blp"] = true, ["tier3_druid_tauren_female-banner.blp"] = true,
        ["set_dungeon1_druid_nightelf-banner.blp"] = true,
        ["set_dungeon2_druid_nightelf-banner.blp"] = true,
        ["set_dungeon2_druid_troll-banner.blp"] = true,
        ["allclasses_horde_druid-banner.blp"] = true,        -- leveling, Horde Druid
        ["set_tier2_paladin-banner.blp"] = true,             -- Judgement Armor (a forest)
        rhokdelar = true, lokdelar = true,                    -- forest weapons
        ["set_forever_raid-banner.blp"] = true,
        ["set_forever_raid_horde-banner.blp"] = true,
        ["set_forever_raid_alliance-banner.blp"] = true,              -- every Forever raid set (one shared image)
        ["raid_hyjal-banner.blp"] = true,                    -- Hyjal Summit
        ["set_tier2_hunter-alliance-banner.blp"] = true,     -- Dragonstalker, Alliance art (a forest valley)
    }
    function B:IsLeafy(goalId, path)
        return (path and self.leafy[path]) or self.leafy[goalId] or false
    end
    B.glows = {
        -- the gem at the crossguard, and the lightning and blade edges glow. (A glint that slid
        -- down the blade was tried and taken off, Karl 2026-10-13; the path was
        -- { { 0.68, 0.385 }, { 0.60, 0.445 }, { 0.50, 0.52 }, { 0.41, 0.59 } } in `glides`.)
        thunderfury = { 0.762, 0.322, 0.30, { 1, 1, 1 }, pulse = 0.30, -- the gem swells 85% to 115% (Karl, 2026-10-13)
            bloom = { "thunderfury-bloom-1", strength = 0.6 } }, -- (in zones, see B.bloomParts)
        ashbringer = { 0.738, 0.339, 0.28, { 1, 1, 1 } },   -- the skull on the blade
        -- Redemption (Paladin Tier 3): a large, slowly turning ray burst on the orb at her fingers
        -- (the orb's own glow comes from the bloom, so the soft glow is off)
        ["tier3_paladin-banner.blp"] = { 0.886, 0.303, 0.35, { 1, 1, 1 }, glow = false, rays = 3.4, turn = 70,
            raysStrength = 1.1 },
        -- Shaman Tier 2 (Alliance and Horde share the image): the storm lightning glows
        -- (Karl, 2026-10-13: the electric sparks, `embers = { { zap = true, box, count, strength } }`,
        -- were tried here and taken off; the bloom stays)
        ["set_tier2_shaman-banner.blp"] = { 0.5, 0.4, 0.3, { 1, 1, 1 }, glow = false, strength = 1,
            bloom = { "set_tier2_shaman-bloom", strength = 0.6 } },
        -- the holy spell in his hand, with faint rays turning very slowly
        rep_argentdawn = { 0.546, 0.311, 0.40, { 1, 1, 1 }, rays = 2.3, strength = 1.25,
            sunrays = { 0.85, -0.10, 120, 35, 4, 0.9, strength = 0.5 }, -- a few faint sunrays too
            -- light motes floating around him (particles hide the page's windy leaves here)
            embers = Motes({ 0.30, 0.95, 0.05, 0.80 }, 36) },
        -- keyed by image when a goal has several: Benediction's night elf
        -- priest (Alliance art only), the gem at the head of her staff
        ["benediction-alliance-banner.blp"] = { 0.537, 0.220, 0.46, { 1, 1, 1 }, rays = 1.5, strength = 1.25,
            -- more floating motes around the priestess (particles hide the page's windy leaves here)
            embers = Motes({ 0.35, 1.0, 0.05, 0.85 }, 40) },
        -- Judgement Armor (Paladin Tier 2, also the Paladin leveling banner):
        -- the light in his raised hand, near the art's right edge
        ["set_tier2_paladin-banner.blp"] = { 0.885, 0.322, 0.62, { 1, 1, 1 }, rays = 2.2, strength = 0.85,
            raysStrength = 0.6, turn = 300,
            -- sunrays slanting down through the trees from the bright sky behind him
            sunrays = { 0.62, -0.08, 112, 40, 5, 0.95, strength = 1 },
            embers = { float = true, box = { 0.35, 0.85, 0.05, 0.70 }, count = 22, blurShare = 0.12, rise = 0.06 } },
        -- Vestments of Faith (Priest Tier 3): an angelic beam on the kneeling
        -- priestess, motes floating in it
        tier3_priest = { 0.73, 0.3, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            beam = { 0.72, -0.10, 0.95, 0.75, strength = 1 },
            embers = { float = true, box = { 0.45, 1.0, 0.0, 0.85 }, count = 40, blurShare = 0.12, rise = 0.06 } },
        -- Sulfuras: heat on the hammer head, and embers rising off the
        -- head and handle (`embers.box` = u0, u1, v0, v1 where most start;
        -- the rest rise anywhere in `field`, off the lava)
        sulfuras = { 0.612, 0.21, 0.40, { 1, 1, 1 }, strength = 0.9,
            embers = { box = { 0.50, 0.74, 0.08, 0.66 }, field = { 0.30, 1.0, 0.30, 0.95 },
                fieldShare = 0.4, count = 56, blurShare = 0.22, rise = 0.30 } },
        -- Embers only (`glow = false`; u, v is just a point inside the art).
        -- Banners with embers hide the page's floating dust (the faint
        -- clouds stay): sideways dust and rising embers compete. `dust = true`
        -- on a spec keeps both.
        -- Shared images are keyed by image so every goal using them gets it.
        ["raid_bwl-banner.blp"] = { 0.7, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9, -- Blackwing Lair and its attunement
            embers = { box = { 0.40, 0.95, 0.40, 0.75 }, field = { 0.30, 1.0, 0.20, 0.90 }, count = 48, blurShare = 0.22, rise = 0.30 } },
        ["att_bwl-banner.blp"] = { 0.8, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = { box = { 0.72, 0.98, 0.38, 0.78 }, field = { 0.55, 1.0, 0.20, 0.90 }, count = 48, blurShare = 0.22, rise = 0.30 } },
        raid_mc = { 0.75, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = { box = { 0.45, 1.0, 0.35, 0.85 }, field = { 0.30, 1.0, 0.10, 0.95 }, count = 60, blurShare = 0.22, rise = 0.30 } },
        att_mc = { 0.65, 0.6, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = { box = { 0.30, 0.95, 0.45, 0.75 }, field = { 0.10, 1.0, 0.20, 0.90 }, count = 60, blurShare = 0.22, rise = 0.30 } },
        att_naxx = { 0.75, 0.85, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = { box = { 0.50, 1.0, 0.72, 0.95 }, field = { 0.30, 1.0, 0.50, 0.95 }, count = 40, blurShare = 0.22, rise = 0.30 } },
        raid_ony = { 0.65, 0.6, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = { box = { 0.45, 0.85, 0.45, 0.80 }, field = { 0.20, 1.0, 0.20, 0.95 }, count = 40, blurShare = 0.22, rise = 0.30 } },
        mount_dreadsteed = { 0.7, 0.7, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = { box = { 0.45, 0.95, 0.55, 0.88 }, field = { 0.35, 1.0, 0.30, 0.95 }, count = 56, blurShare = 0.22, rise = 0.30 } },
        ["key_strat-banner.blp"] = { 0.6, 0.65, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9, -- Stratholme key and The Devout
            embers = { box = { 0.30, 0.95, 0.45, 0.85 }, field = { 0.20, 1.0, 0.20, 0.95 }, count = 40, blurShare = 0.22, rise = 0.30 } },
        -- (the fire is the bright haze behind him at the lower right: orange in the original)
        wolfsbane = { 0.8, 0.72, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = { box = { 0.62, 1.0, 0.55, 0.90 }, field = { 0.40, 1.0, 0.30, 0.95 }, count = 44, blurShare = 0.22, rise = 0.30 } },
        set_tier1_shaman = { 0.6, 0.55, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9, -- The Earthfury
            embers = { box = { 0.25, 0.95, 0.30, 0.80 }, field = { 0.20, 1.0, 0.10, 0.95 }, count = 48, blurShare = 0.22, rise = 0.30 } },
        tier3_shaman = { 0.6, 0.55, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9, -- The Earthshatterer
            embers = { box = { 0.25, 0.95, 0.30, 0.75 }, field = { 0.20, 1.0, 0.10, 0.95 }, count = 48, blurShare = 0.22, rise = 0.30 } },
        -- Snow: the same particles falling (`fall = true`): slow 10 to 18 s
        -- flakes fluttering down through the whole art. Like Karl's reference:
        -- dense, mostly tiny sharp flakes, a few small bright halos.
        frostsaber = SnowOnly(120),
        rep_timbermaw = SnowOnly(110),
        pvp_av_horde = SnowOnly(110),                            -- Frostwolf Clan
        tier3_mage = SnowOnly(95),                               -- Frostfire Regalia
        ["pvp_mount_ally-banner.blp"] = SnowOnly(110),          -- Alliance war mount, Stormpike Battle Charger
        ["epicmounts_dwarf-banner.blp"] = SnowOnly(100),        -- the Swift Ram for a Dwarf
        pvp_avmount_horde = SnowOnly(100),                       -- Frostwolf Howler (its image is shared, so by goal)
        set_tier1_hunter = SnowOnly(100),                        -- Giantstalker
        ["allclasses_dwarf_hunter-banner.blp"] = SnowOnly(90),  -- leveling, Dwarf Hunter
        ["set_tier1_rogue-alliance-banner.blp"] = SnowOnly(100), -- Nightslayer (the snowy Alliance image)
        ["pvp_av_ally-banner.blp"] = SnowOnly(110),             -- Stormpike Guard
        ["set_dungeon1_hunter-banner.blp"] = SnowOnly(100),     -- Beaststalker (the snow hides the page's windy leaves)
        ["pvp_set_mail_horde_shaman-banner.blp"] = SnowOnly(110), -- Warlord's Earthshaker
        -- Cooking: a campfire in the snow: snow, and a soft flame glow on the fire (no embers, Karl)
        ["prof_cooking-banner.blp"] = { 0.69, 0.43, 0.30, { 1, 1, 1 }, strength = 1.0, flicker = 0.35, embers = Snow(90) },
        -- Sunlight (Karl's list, 2026-10-12). sunrays = { u, v, angle, spread, count, length }
        -- wide parallel rays from the left, falling diagonally toward the bottom right
        ["rep_ambassador_ally-banner.blp"] = Sunlight({ 0.30, -0.10, 45, 0.6, 6, 1.2, parallel = true, broad = true, strength = 0.7 },
            { 0.25, 0.95, 0.10, 0.85 }, 70), -- a lot more motes of light (Karl, 2026-10-14; was 20)
        -- Horde capitals: a natural sun, faint rays all around it and a soft
        -- halo on the disc, not a downward spotlight (Karl)
        ["rep_ambassador_horde-banner.blp"] = { 0.55, 0.346, 0.18, { 1, 1, 1 }, strength = 1.0, -- on the sun's disc
            sunrays = { 0.55, 0.346, 90, 330, 9, 0.9, strength = 0.65 },
            embers = Motes({ 0.30, 1.0, 0.20, 0.80 }, 18) },
        -- one very wide, subtle beam from the top right corner onto the horse's head
        mount_charger = Sunlight({ 1.02, -0.06, 140, 0, 0, 1.4, wideCount = 1, strength = 1.2 },
            { 0.25, 1.0, 0.0, 0.90 }, 72),
        -- every Forever raid set: the bright sky at the top right, slower and softer,
        -- over a wide, soft, subtle beam
        ["set_forever_raid_alliance-banner.blp"] = Sunlight({ 1.02, -0.08, 125, 45, 7, 1.3, strength = 0.8 },
            { 0.40, 1.0, 0.10, 0.80 }, 20, { beam = { 0.80, -0.10, 0.90, 0.95, strength = 0.4 } }),
        -- broad, very soft sunlight from the flying gull's body, some rays reaching the
        -- bottom right, and a large, slow ray burst around the bird
        fishing_extravaganza = Sunlight({ 0.548, 0.19, 92, 70, 6, 1.0, strength = 0.5, thin = 0.6 },
            { 0.30, 1.0, 0.10, 0.75 }, 16, { beam = { 0.548, 0.0, 0.80, 0.80, strength = 0.35 },
                glow = true, [1] = 0.548, [2] = 0.19, [3] = 0.30, rays = 4.5, turn = 300, raysStrength = 0.6 }),
        -- Sunbeams: Lawbringer straight down on the halo behind his head;
        -- Lok'delar a narrow slanted shaft through the forest onto the stave
        set_tier1_paladin = { 0.6, 0.4, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            beam = { 0.60, -0.10, 0.90, 0.70, strength = 1 },
            embers = Motes({ 0.35, 0.90, 0.0, 0.85 }, 26) },
        lokdelar = Sunlight({ 0.45, -0.15, 70, 14, 4, 1.3, strength = 0.6 }, { 0.40, 1.0, 0.10, 0.85 }, 22),
        -- Lightforge: the glowing hammer head with turning rays (like Argent Dawn)
        set_dungeon1_paladin = { 0.68, 0.57, 0.40, { 1, 1, 1 }, rays = 3.6, strength = 1.1, raysStrength = 0.8, turn = 240 },
        -- Onyxia attunements: embers off her breath and the fire
        att_ony_ally = { 0.8, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = { box = { 0.65, 1.0, 0.25, 0.75 }, field = { 0.40, 1.0, 0.20, 0.90 }, count = 50, blurShare = 0.22, rise = 0.30 } },
        att_ony_horde = { 0.8, 0.7, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = { box = { 0.40, 1.0, 0.50, 0.90 }, field = { 0.35, 1.0, 0.30, 0.95 }, count = 56, blurShare = 0.22, rise = 0.30 } },
        -- Rhok'delar: a backlight, streaks from behind him tilted toward the
        -- bottom right, and a soft bloom around him
        rhokdelar = Sunlight({ 0.62, -0.06, 70, 60, 7, 1.3, strength = 0.6 }, { 0.40, 1.0, 0.0, 0.80 }, 22,
            { glow = true, [1] = 0.64, [2] = 0.28, [3] = 0.75, strength = 0.5,
                -- light catching both shoulder pads and under both arms
                blooms = { { 0.715, 0.25, 0.22, 1 }, { 0.58, 0.14, 0.18, 1 }, { 0.535, 0.31, 0.16, 0.8 }, { 0.68, 0.32, 0.16, 0.8 } } }),
        -- vertical beams: onto the treasure pile, and onto the floating key and its chest
        gold_5k = { 0.62, 0.4, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            beam = { 0.62, -0.10, 0.85, 1.0, strength = 1 },
            embers = Motes({ 0.35, 0.95, 0.0, 0.80 }, 24),
            gleams = { box = { 0.30, 0.95, 0.42, 0.66 }, count = 7, size = 0.045 } }, -- glints on the coins
        key_scholo = { 0.63, 0.4, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            beam = { 0.63, -0.10, 0.92, 0.85, strength = 1 },
            embers = Motes({ 0.45, 0.85, 0.0, 0.85 }, 22) },
        -- Valor: from the top right corner, with a soft bloom at the light source
        set_dungeon1_warrior = Sunlight({ 1.02, -0.06, 130, 40, 7, 1.3 }, { 0.40, 1.0, 0.0, 0.75 }, 20,
            { glow = true, [1] = 0.93, [2] = 0.06, [3] = 0.65, strength = 0.55 }),
        -- wide shafts from the left, heading toward the bottom centre and right
        set_violet_sorcerer = Sunlight({ 0.35, -0.10, 55, 40, 6, 1.3, broad = true }, { 0.20, 1.0, 0.0, 0.80 }, 24),
        -- UBRS key: the lava splashing up around the gate's foot
        key_ubrs = { 0.65, 0.8, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = { box = { 0.48, 1.0, 0.62, 0.95 }, field = { 0.40, 1.0, 0.30, 0.95 }, count = 48, blurShare = 0.22, rise = 0.30 } },
        -- Honorable Kills and Duelist: sun through the branches from the top corner
        ["pvp_drums_of_war-banner.blp"] = Sunlight({ 1.02, -0.08, 128, 45, 8, 1.2 }, { 0.30, 1.0, 0.0, 0.80 }, 20,
            { embers = { box = { 0.35, 0.95, 0.55, 0.90 }, field = { 0.20, 1.0, 0.20, 0.95 }, count = 36, blurShare = 0.22, rise = 0.30 } }),
        -- Codex's 2026-10-13 batch. Buff Others (one image per class): the staff crystal and the
        -- sigil bloom, with a slow ray burst from the sigil and a few arcane motes
        ["social_buffs_mage-banner.blp"] = { 0.74, 0.18, 0.26, { 1, 1, 1 }, glow = false, rays = 2.4, turn = 240,
            raysStrength = 0.55, strength = 0.8, embers = Motes({ 0.45, 0.98, 0.05, 0.90 }, 24) },
        -- the glowing paw: a soft beam falling from it onto his raised hand, fireflies in the forest
        ["social_buffs_druid-banner.blp"] = { 0.67, 0.18, 0.30, { 1, 1, 1 }, glow = false, strength = 0.8,
            beam = { 0.70, 0.22, 0.70, 0.35, strength = 0.5 }, embers = Motes({ 0.40, 0.98, 0.05, 0.90 }, 28) },
        -- the curtains of holy light: a broad holy beam pouring from the top of the picture down
        -- them (Karl: a beam instead of the glints), with soft motes rising in it
        ["social_buffs_paladin-banner.blp"] = { 0.77, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 1.0,
            beam = { 0.77, -0.10, 0.88, 0.42, strength = 1.4 },
            embers = Motes({ 0.60, 0.90, 0.10, 0.80 }, 22) },
        -- the palm is already white, so a bloom would add nothing: big turning rays, a fan of long rays and rising motes
        ["social_buffs_priest-banner.blp"] = { 0.75, 0.32, 0.40, { 1, 1, 1 }, glow = false, rays = 4.6, turn = 200, raysSoft = true,
            raysStrength = 1.2, strength = 1.4,
            -- (Karl: much stronger) a big turning burst plus a fan of long rays from the palm
            sunrays = { 0.75, 0.32, 90, 330, 9, 1.0, strength = 0.9 },
            embers = Motes({ 0.40, 0.98, 0.0, 0.85 }, 22) },
        -- Making Friends: soft parallel sunlight from the top right (no light source in the art for a bloom)
        ["social_friends-banner.blp"] = Sunlight({ 0.95, -0.08, 125, 0.5, 5, 1.2, parallel = true, broad = true, strength = 0.6 },
            { 0.40, 1.0, 0.05, 0.80 }, 16),
        -- Marshal's armor: gentle sunlight from the top left corner down to the bottom right (Karl), a faint bloom on the crest (baked), a glint at the sword tip
        ["pvp_set_plate_ally-banner.blp"] = Sunlight({ 0.0, 0.0, 38, 0.40, 6, 1.3, parallel = true, strength = 0.55 },
            { 0.40, 1.0, 0.05, 0.85 }, 18, { gleams = { box = { 0.23, 0.29, 0.22, 0.30 }, count = 2, size = 0.035 } }),
        -- Warlord's armor: embers drifting up off the battlefield behind him (the halo's bloom is baked)
        ["pvp_set_plate_horde-banner.blp"] = { 0.64, 0.2, 0.4, { 1, 1, 1 }, glow = false, strength = 0.8,
            embers = { box = { 0.30, 0.65, 0.62, 0.98 }, field = { 0.20, 1.0, 0.35, 0.98 }, count = 36, blurShare = 0.22, rise = 0.30 } },
        -- Give Cheers: the wall lantern's flame glows and flickers slowly, the foamy tankard blooms
        -- (baked), and dust floats in the tavern's lamplight
        ["social_cheers-banner.blp"] = { 0.43, 0.18, 0.20, { 1, 1, 1 }, strength = 0.9, flicker = 0.35,
            embers = Motes({ 0.35, 1.0, 0.08, 0.75 }, 24) },
        -- Dire Maul key: light motes drifting over the moonlit plaza (the bloom is baked)
        ["key_dm-banner.blp"] = { 0.6, 0.6, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = Motes({ 0.35, 1.0, 0.25, 0.92 }, 44) },
        -- Benediction, Horde art: soft motes floating around the mace head and its sparkles
        ["benediction-banner.blp"] = { 0.58, 0.45, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = Motes({ 0.40, 0.76, 0.24, 0.64 }, 28) },
        -- Darnassus (Night Elf Ambassador): light pouring through the canopy gap onto the bridge,
        -- soft blooms on its lanterns and glowing orbs (baked), and drifting motes that read as leaves
        ["rep_ambassador_ally_darnassus-banner.blp"] = Sunlight(
            { 0.74, -0.08, 100, 0.35, 5, 1.2, parallel = true, strength = 0.6 },
            { 0.35, 0.95, 0.0, 0.85 }, 48, { beam = { 0.74, -0.10, 0.80, 0.40, strength = 0.9 } }),
        -- Thunder Bluff (Tauren Ambassador): broad light breaking through the clouds at the top
        -- right (a soft glow at the gap), wind-blown motes across the mesas
        ["rep_ambassador_horde_thunderbluff-banner.blp"] = Sunlight(
            { 0.90, -0.06, 115, 0.5, 5, 1.3, parallel = true, broad = true, strength = 0.55 },
            { 0.40, 1.0, 0.05, 0.75 }, 20, { glow = true, [1] = 0.90, [2] = 0.05, [3] = 0.35, strength = 0.5 }),
        -- Undercity (Undead Ambassador): a pillar of light from the ceiling onto the throne and
        -- the floor seal, blooms (baked) on the ceiling light, torches and waterfall bases, and
        -- dust drifting in the hall
        ["rep_ambassador_horde_undercity-banner.blp"] = { 0.70, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            beam = { 0.70, -0.05, 0.80, 0.46, strength = 0.9 }, embers = Motes({ 0.35, 1.0, 0.05, 0.85 }, 36),
            -- soft breathing light around the throne and the steps below it
            blooms = { { 0.70, 0.56, 0.34, 1 }, { 0.70, 0.70, 0.30, 0.8 } } },
        -- Ironforge (Dwarf and Gnome Ambassador): snow blowing across the gate
        -- Sand banners (Karl, 2026-10-14): every one blows straight across toward the left
        -- (wind 180) along the bottom half of the art (v 0.5-0.92). Blooms are added on top.
        -- Ruins of Ahn'Qiraj: across the battlefield.
        ["raid_aq20-banner.blp"] = { 0.5, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = Sand({ 0.0, 1.0, 0.5, 0.92 }, 110) },
        -- Temple of Ahn'Qiraj: the same blown sand. (A banner with particles hides the page's
        -- drifting leaves, so they are gone here too, Karl 2026-10-14.)
        ["raid_aq40-banner.blp"] = { 0.5, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = Sand({ 0.0, 1.0, 0.5, 0.92 }, 110) },
        -- Cenarion Circle (Cenarion Hold in Silithus): across the hillside below the buildings.
        -- Taken off the windy leaves list: leaves and sand together were too busy.
        ["rep_cenarion-banner.blp"] = { 0.5, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = Sand({ 0.0, 1.0, 0.5, 0.92 }, 110) },
        -- Dungeons with Guildmates, Gahz'rilla in the Zul'Farrak sandstorm: denser, since
        -- this one is a storm (it followed the painted diagonal at 148 degrees until Karl
        -- asked for level sand everywhere).
        ["social_guild_dungeon-banner.blp"] = { 0.5, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = Sand({ 0.12, 1.0, 0.5, 0.92 }, 140) },
        -- Black Qiraji (the Scarab Lord's mount, mounts/scarab-lord-review.png): across the
        -- churned ground the tank tears through.
        ["mount_qiraji-banner.blp"] = { 0.5, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = Sand({ 0.0, 1.0, 0.5, 0.92 }, 110) },
        -- Blue, Green, Yellow and Red Qiraji (the shared lone battle tank,
        -- mounts/aq-battle-tanks.jpg): across the dunes it walks over.
        ["mount_qiraji_aq-banner.blp"] = { 0.5, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = Sand({ 0.0, 1.0, 0.5, 0.92 }, 110) },
        -- Every AQ40 (Tier 2.5) class set, which all share the set_tier25 image: sand across
        -- the ground below the temple.
        ["set_tier25-banner.blp"] = { 0.5, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = Sand({ 0.0, 1.0, 0.5, 0.92 }, 110) },
        -- Ironforge: firelight glowing from inside the great door, flickering slowly like the
        -- Great Forge beyond it, under the falling snow (Karl, 2026-10-14). The doorway spans
        -- about u 0.61-0.73, v 0.60-0.80 on cities/ironforge-master.png; a light column inside
        -- sits at u 0.67.
        ["rep_ambassador_ally_ironforge-banner.blp"] = { 0.67, 0.68, 0.30, { 1, 1, 1 }, strength = 0.9,
            flicker = 0.3, embers = Snow(100) },
        -- Grand Marshal and High Warlord (one shared image, Karl 2026-10-14): a lot of light
        -- motes around the helm. Having particles hides the page's floating leaves, so they are
        -- gone here; a subtle bloom is baked on the halo (see B.bloomStems).
        ["pvp_rank14-banner.blp"] = { 0.5, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = Motes({ 0.30, 1.0, 0.0, 0.88 }, 80, 1.6) }, -- motes 60% larger (Karl)
        -- Brood of Nozdormu (Karl, 2026-10-14): stars shining in the distance. Each named star
        -- slowly swells into a four-point glint, turns a little and fades out again, on its own
        -- beat (the bloom baked on the star field is added on top). Positions are read off
        -- brood-nozdormu-master.png with tools/gridview.py; the larger stars glint larger.
        ["rep_nozdormu-banner.blp"] = { 0.5, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            -- (positions snapped to each star's brightest pixel; strength 0.8: softer than the default 1, Karl wants it subtle)
            gleams = { size = 0.04, strength = 0.8, points = {
                { 0.348, 0.053, 0.05 }, { 0.280, 0.128, 0.05 }, { 0.684, 0.036, 0.05 }, { 0.771, 0.207, 0.07 },
                { 0.342, 0.356, 0.04 }, { 0.472, 0.368, 0.04 }, { 0.427, 0.457, 0.045 }, { 0.432, 0.596, 0.05 },
                { 0.495, 0.631, 0.04 }, { 0.854, 0.234, 0.035 }, { 0.927, 0.290, 0.05 }, { 0.422, 0.186, 0.04 },
            } } },
        -- Leveling, Undead Paladin: holy light on the raised hammer head (its eyes bloom too, baked),
        -- slow turning rays from it, and a few ash motes drifting in the storm clouds
        ["allclasses_undead_paladin-banner.blp"] = { 0.79, 0.13, 0.40, { 1, 1, 1 }, rays = 4.2, turn = 260,
            raysStrength = 0.7, strength = 1.0, embers = Motes({ 0.45, 1.0, 0.0, 0.65 }, 20) },
        -- the Horde war mount: snow like the Alliance one (blooms on the horn's breath and the ground burst)
        ["pvp_mount_horde-banner.blp"] = SnowOnly(110),
        -- The banners of 2026-10-15 (Karl asked for a bloom and effect pass; blooms are baked separately).
        -- Zin'rokh: sparks thrown off the burst where the blade meets the ground
        ["zinrokh-banner.blp"] = { 0.58, 0.80, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = { box = { 0.46, 0.72, 0.68, 0.88 }, field = { 0.35, 0.95, 0.30, 0.90 }, fieldShare = 0.35,
                count = 38, blurShare = 0.22, rise = 0.30 } },
        -- Warlord's cloth: sparkles drifting off the spell at each hand
        ["pvp_set_cloth_horde-banner.blp"] = { 0.7, 0.3, 0.3, { 1, 1, 1 }, glow = false, strength = 0.8,
            -- (Karl: much more fire as well: embers rising off each hand and over the battlefield)
            embers = { Motes({ 0.50, 0.70, 0.08, 0.34 }, 16), Motes({ 0.78, 0.98, 0.08, 0.34 }, 16),
                { box = { 0.50, 0.70, 0.10, 0.36 }, field = { 0.30, 1.0, 0.05, 0.90 }, fieldShare = 0.3,
                    count = 44, blurShare = 0.22, rise = 0.30 },
                { box = { 0.78, 0.98, 0.10, 0.36 }, field = { 0.30, 1.0, 0.05, 0.90 }, fieldShare = 0.3,
                    count = 44, blurShare = 0.22, rise = 0.30 },
                { box = { 0.05, 1.0, 0.55, 0.85 }, count = 36, blurShare = 0.22, rise = 0.30 } } },
        -- Marshal's cloth: arcane dust in the streams
        ["pvp_set_cloth_ally-banner.blp"] = { 0.7, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.8,
            embers = Motes({ 0.45, 1.0, 0.25, 0.95 }, 34) },
        -- Marshal's leather: the full moon's light (the glow sits at the art's right edge, clipped to it)
        ["pvp_set_leather_ally-banner.blp"] = { 0.894, 0.15, 0.34, { 1, 1, 1 }, strength = 0.8,
            embers = Motes({ 0.30, 1.0, 0.05, 0.85 }, 14) },
        -- Raids with Guildmates: dust in the light at the dragon's feet
        ["social_guild_raid-banner.blp"] = { 0.5, 0.5, 0.3, { 1, 1, 1 }, glow = false, strength = 0.8,
            -- (Karl: much more fire as well: embers rising from the burning ground and over the whole hall)
            embers = { Motes({ 0.40, 0.95, 0.25, 0.78 }, 24),
                { box = { 0.30, 0.95, 0.58, 0.82 }, field = { 0.15, 1.0, 0.20, 0.90 }, fieldShare = 0.4,
                    count = 80, blurShare = 0.22, rise = 0.30 },
                { box = { 0.45, 0.85, 0.30, 0.75 }, count = 40, blurShare = 0.22, rise = 0.30 } } },
        -- the Undead epic mount: ghost-fire sparks off the hooves and the grass
        ["epicmounts_undead-banner.blp"] = { 0.5, 0.6, 0.3, { 1, 1, 1 }, glow = false, strength = 0.9,
            embers = { box = { 0.30, 0.82, 0.40, 0.76 }, field = { 0.25, 0.95, 0.10, 0.95 }, fieldShare = 0.3,
                count = 36, blurShare = 0.22, rise = 0.30 } },
        -- Striker's Garb and Dragonstalker (Alliance art): daylight through the trees and over the valley
        ["set_tier25_hunter-banner.blp"] = Sunlight({ 0.58, -0.10, 100, 30, 5, 1.3, strength = 0.55 },
            { 0.30, 1.0, 0.0, 0.80 }, 20),
        ["set_tier2_hunter-alliance-banner.blp"] = Sunlight({ 0.42, -0.10, 100, 40, 5, 1.2, strength = 0.5 },
            { 0.30, 1.0, 0.0, 0.80 }, 18),
        -- Arcanite Reaper: daylight breaking over the axe from the upper right (its head blooms, baked)
        ["arcanite_reaper-banner.blp"] = Sunlight({ 1.02, -0.06, 128, 45, 6, 1.3, strength = 0.7 },
            { 0.30, 1.0, 0.0, 0.75 }, 18),
        -- Make Trades: the snow falling in the clearing
        ["social_trades-banner.blp"] = SnowOnly(90),
    }
    -- Banners that bloom (tools/bloomall.py bakes Media/<stem>-bloom.blp for each; Karl's list,
    -- 2026-10-13). Keyed by the banner image, so every goal that shows the image gets it, and
    -- added to whatever light the banner already has. Thunderfury and Shaman Tier 2 ask for
    -- theirs in their own specs above.
    B.bloomStems = {
        "raid_aq20", "raid_aq40", "pvp_mount_ally", "set_tier1_mage", "ashbringer", "atiesh", "raid_bwl",
        "benediction", "benediction-alliance", "set_tier1_druid", "mount_charger", "tier3_hunter",
        "mount_deathcharger", "key_dm", "set_tier2_hunter", "mount_dreadsteed", "tier3_druid",
        "set_tier2_druid-horde", "set_tier1_shaman", "tier3_shaman", "tier3_mage", "raid_hyjal", "att_mc",
        "raid_mc", "att_naxx", "set_tier2_mage", "set_tier1_rogue", "set_tier1_rogue-alliance", "raid_ony",
        "att_ony_ally", "att_ony_horde", "tier3_paladin", "key_scholo", "key_strat", "sulfuras",
        "rep_thorium", "wolfsbane", "prof_cooking",
        "social_buffs_mage", "social_buffs_druid", "pvp_set_plate_ally", "pvp_set_plate_horde", "pvp_mount_horde",
        "allclasses_undead_paladin", "rep_ambassador_ally_darnassus", "rep_ambassador_horde_undercity", "social_cheers", "set_tier2_warlock",
        -- the morning banners of 2026-10-14 (Karl approved the previews)
        "social_summons", "set_partners_in_crime", "social_waves", "raid_naxx", "social_guild",
        "social_guild_dungeon",
        "rep_nozdormu", -- Brood of Nozdormu: the stars and the nebula (2026-10-14)
        "pvp_rank14", -- Grand Marshal / High Warlord: the halo, subtle (2026-10-14)
        -- 2026-10-15
        "zinrokh", "pvp_set_cloth_horde", "pvp_set_cloth_ally", "pvp_set_leather_ally", "tier3_warlock-horde",
        "social_guild_raid", "tier3_warrior_koringar", "epicmounts_undead", "arcanite_reaper",
    }
    -- The goals those banners (and Thunderfury's and Shaman Tier 2's) belong to, for /goals addblooms.
    FGT.BLOOM_GOALS = {
        "thunderfury", "set_tier2_shaman", "raid_aq20", "raid_aq40", "pvp_mount_ally", "pvp_avmount_ally",
        "set_tier1_mage", "ashbringer", "atiesh", "att_bwl", "raid_bwl", "benediction", "set_tier1_druid",
        "mount_charger", "tier3_hunter", "mount_deathcharger", "key_dm", "set_tier2_hunter", "mount_dreadsteed",
        "tier3_druid", "set_tier1_shaman", "tier3_shaman", "tier3_mage", "raid_hyjal", "att_mc", "raid_mc",
        "att_naxx", "set_tier2_mage", "set_tier1_rogue", "raid_ony", "att_ony_ally", "att_ony_horde",
        "tier3_paladin", "key_scholo", "key_strat", "set_dungeon1_priest", "sulfuras", "rep_thorium",
        "wolfsbane", "social_campfires",
        "social_buffs", "social_friends", "pvp_set_plate_ally", "pvp_set_plate_horde", "pvp_mount_horde",
        "allclasses", "rep_ambassador_ally", "rep_ambassador_horde", "social_cheers", "set_tier2_warlock",
        "social_summons", "set_partners_in_crime", "social_waves", "raid_naxx", "social_guild",
        "social_guild_dungeon", "rep_nozdormu", "pvp_rank14_ally", "pvp_rank14_horde",
        "zinrokh", "social_guild_raid", "tier3_warlock", "tier3_warrior", "epicmounts", "arcanite_reaper",
    }
    -- Strength per image after Karl's first look in game (2026-10-13); the rest are 0.6.
    -- (The Zulian Tiger's bloom was taken off.)
    B.bloomStrength = {
        raid_aq40 = 0.4, ashbringer = 0.4, benediction = 0.4, ["benediction-alliance"] = 0.4,
        tier3_hunter = 0.4, set_tier1_mage = 0.35, raid_ony = 0.45,
        social_buffs_mage = 0.5, social_buffs_druid = 0.5, pvp_set_plate_ally = 0.3, pvp_set_plate_horde = 0.35,
        pvp_mount_horde = 0.4, allclasses_undead_paladin = 0.5,
        rep_ambassador_ally_darnassus = 0.5, rep_ambassador_horde_undercity = 0.5,
        social_cheers = 0.45,
        -- the ring is already bright; Kel'Thuzad's frost burst is a lighter touch (2026-10-14)
        set_partners_in_crime = 0.4, raid_naxx = 0.5,
        social_guild_dungeon = 0.4, -- the storm's glare is already bright
        pvp_rank14 = 0.3, -- the helm's halo is already baked into the art: a light touch
        -- 2026-10-15: the arcane streams and the glare are already bright; the rest a medium touch
        pvp_set_cloth_ally = 0.4, social_guild_raid = 0.4, pvp_set_leather_ally = 0.5,
        ["tier3_warlock-horde"] = 0.5, tier3_warrior_koringar = 0.5, epicmounts_undead = 0.5,
        arcanite_reaper = 0.4, -- the axe head is already bright

    }
    -- A bloom can be baked in zones (tools/bloomall.py ZONES): one texture per band of the
    -- picture, each dimming and brightening on its own slow beat, so the glow ripples through
    -- the art instead of breathing as one (Karl: Atiesh, 2026-10-13). `depth` is how far a zone
    -- dims (0.7: down to 30%); periods are 6 to 12 s sine beats, never a flash. The first
    -- zone's texture is the bloom's own; the others are made on demand.
    B.bloomParts = {
        atiesh = { depth = 0.7,
            { "atiesh-bloom-1", period = 6.3, phase = 0.0 },
            { "atiesh-bloom-2", period = 9.1, phase = 2.4 },
            { "atiesh-bloom-3", period = 11.7, phase = 4.1 },
            { "atiesh-bloom-4", period = 7.7, phase = 5.5 },
        },
    }
    -- Thunderfury: four zones along the blade, from its tip to the gem, so the glow ripples
    -- along the sword and through the lightning around it (its own spec names the bloom).
    B.bloomParts.thunderfury = { depth = 0.6,
        { "thunderfury-bloom-1", period = 5.9, phase = 0.0 },
        { "thunderfury-bloom-2", period = 8.3, phase = 1.9 },
        { "thunderfury-bloom-3", period = 10.7, phase = 3.8 },
        { "thunderfury-bloom-4", period = 7.1, phase = 5.2 },
    }
    B.glows.thunderfury.bloom.parts = B.bloomParts.thunderfury
    B.blooms, B.bloomSpecs = {}, {}
    for _, stem in ipairs(B.bloomStems) do
        local parts = B.bloomParts[stem]
        B.blooms[stem .. "-banner.blp"] = { parts and parts[1][1] or (stem .. "-bloom"),
            strength = B.bloomStrength[stem] or 0.6, parts = parts }
    end
    -- The light for the banner on screen: its image first, then its goal, with the image's
    -- bloom added. A banner with a bloom but no light of its own gets a light that is only
    -- the bloom (glow = false).
    function B:GlowSpec()
        if not self.goal then return nil end
        local path = self:ResolveArt(self.goal.id)
        local spec = (path and self.glows[path]) or self.glows[self.goal.id]
        local bloom = path and self.blooms[path]
        if not bloom or (spec and spec.bloom) then return spec end
        local derived = self.bloomSpecs[path]
        if not derived or derived.baseSpec ~= (spec or false) then
            if spec then
                derived = setmetatable({ bloom = bloom, baseSpec = spec }, { __index = spec })
            else
                derived = { 0.5, 0.4, 0.3, { 1, 1, 1 }, glow = false, strength = 1, bloom = bloom, baseSpec = false }
            end
            self.bloomSpecs[path] = derived
        end
        return derived
    end
    B.glowFrame = CreateFrame("Frame", nil, detailPanel) -- drives the drift only
    B.glowTex = detailPanel:CreateTexture(nil, "BACKGROUND", nil, -1)
    B.glowTex:SetTexture("Interface\\AddOns\\"..ADDON.."\\Media\\glow")
    B.glowTex:SetBlendMode("ADD")
    -- optional rays behind the glow (Media/rays, drawn by tools/rays.py):
    -- one full turn every three minutes, too slow to read as spinning
    B.raysTex = detailPanel:CreateTexture(nil, "BACKGROUND", nil, -2)
    B.raysTex:SetTexture("Interface\\AddOns\\"..ADDON.."\\Media\\rays", nil, nil, "TRILINEAR")
    B.raysTex:SetBlendMode("ADD")
    B.raysTex:Hide()
    -- A baked bloom (tools/bloom.py): light spilling from the picture's own
    -- brightest parts, drawn additively over the art with the same crop. A
    -- spec asks for it with bloom = { "name-bloom", strength = 0.6 }, and it
    -- breathes within a few percent on beats of 7 s or longer. Never a flash.
    B.bloomTex = detailPanel:CreateTexture(nil, "BACKGROUND", nil, -2)
    B.bloomTex:SetBlendMode("ADD")
    if B.bloomTex.SetSnapToPixelGrid then B.bloomTex:SetSnapToPixelGrid(false) end
    if B.bloomTex.SetTexelSnappingBias then B.bloomTex:SetTexelSnappingBias(0) end
    B.bloomTex:Hide()
    -- The photo fades to the left, darkens at the top and fades at the
    -- bottom; this mask (Media/light-mask, tools/beams.py) gives every light
    -- the same fades, so lights sit under the art's darkening (Karl).
    B.lightMask = detailPanel.CreateMaskTexture and detailPanel:CreateMaskTexture()
    if B.lightMask then
        B.lightMask:SetTexture("Interface\\AddOns\\"..ADDON.."\\Media\\light-mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        B.glowTex:AddMaskTexture(B.lightMask)
        B.raysTex:AddMaskTexture(B.lightMask)
        B.bloomTex:AddMaskTexture(B.lightMask)
    end
    -- Turned smoothly each frame (by its texture corners, see ClipLight)
    -- rather than by a Rotation animation, and kept off the pixel grid, so
    -- the slow turn doesn't step.
    for _, t in ipairs({ B.raysTex, B.glowTex }) do
        if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
        if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
    end
    B.glowFrame:Hide()
    B.glowTex:Hide()
    -- Gradients ignore SetAlpha (lesson 14), so each light is drawn as a
    -- horizontal gradient: its strength times the photo's own left-to-right
    -- fade (0 at the art's left edge, full at its right) under each edge.
    B.lightSpan = {} -- each light's left and right edge in the art, for PaintGlow
    -- Every light is repainted each step, but the game only has 256 alpha
    -- levels: a gradient whose two edge alphas are unchanged at that
    -- precision is left alone (no colour tables made, no API calls).
    B.lightWhite, B.lightNoSpan = { 1, 1, 1 }, { 0, 0 }
    function B:PaintGradient(t, c, a)
        a = a*(1 - (self.mapMix or 0)) -- the map (Maplet.lua) fades every light out with the art
        local span = self.lightSpan[t] or self.lightNoSpan
        local a1, a2 = a, a
        if not self.lightMask and not self.flat then
            local aw = math.max(1, self.art:GetWidth())
            a1, a2 = a*math.max(0, math.min(1, span[1]/aw)), a*math.max(0, math.min(1, span[2]/aw))
        end
        local q1, q2 = math.floor(a1*255 + 0.5), math.floor(a2*255 + 0.5)
        if t.fgtQ1 == q1 and t.fgtQ2 == q2 and t.fgtQc == c then return end
        t.fgtQ1, t.fgtQ2, t.fgtQc = q1, q2, c
        ApplyHGradient(t, c, c, a1, a2)
    end
    function B:PaintGlow(glowA, raysA)
        local level = self.glowLevel or 0
        local c = self.glowColor or self.lightWhite
        self:PaintGradient(self.glowTex, c, glowA*level)
        self:PaintGradient(self.raysTex, c, raysA*level)
    end
    -- Draws a light of full size `size` centered at (cx, cy) in the art
    -- (x right, y down), turned by `turn` radians, trimmed to the artwork's
    -- edges: the panel doesn't clip its own textures, so the quad covers
    -- only the visible part and its texture corners are rotated to match.
    function B:ClipLight(t, cx, cy, size, turn)
        local aw, ah = self.art:GetWidth(), self.shownArtHeight or 0
        local x0, x1 = math.max(0, cx - size/2), math.min(aw, cx + size/2)
        local y0, y1 = math.max(0, cy - size/2), math.min(ah, cy + size/2)
        -- (never empty: PlaceGlow only lights a point inside the art)
        x1, y1 = math.max(x1, x0 + 1), math.max(y1, y0 + 1)
        local span = self.lightSpan[t]
        if not span then span = {}; self.lightSpan[t] = span end
        span[1], span[2] = x0, x1
        turn = turn or 0
        -- the same placement as last time (a still bloom): nothing to send
        if t.fgtX0 == x0 and t.fgtY0 == y0 and t.fgtX1 == x1 and t.fgtY1 == y1
            and t.fgtCx == cx and t.fgtCy == cy and t.fgtTurn == turn and t.fgtSize == size then return end
        t.fgtX0, t.fgtY0, t.fgtX1, t.fgtY1, t.fgtCx, t.fgtCy, t.fgtTurn, t.fgtSize = x0, y0, x1, y1, cx, cy, turn, size
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", self.art, "TOPLEFT", x0, -y0)
        t:SetSize(x1 - x0, y1 - y0)
        local cs, sn = 1, 0
        if turn ~= 0 then cs, sn = math.cos(turn), math.sin(turn) end
        local ulx, uly = self.RotatedCoord(x0, y0, cx, cy, size, cs, sn)
        local llx, lly = self.RotatedCoord(x0, y1, cx, cy, size, cs, sn)
        local urx, ury = self.RotatedCoord(x1, y0, cx, cy, size, cs, sn)
        local lrx, lry = self.RotatedCoord(x1, y1, cx, cy, size, cs, sn)
        t:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
    end
    function B.RotatedCoord(px, py, cx, cy, size, cs, sn)
        local dx, dy = (px - cx)/size, (py - cy)/size
        return 0.5 + dx*cs - dy*sn, 0.5 + dx*sn + dy*cs
    end
    -- Lays the bloom over the whole shown art, cropped exactly as the art is.
    -- The texture for the bloom's zone i: the first is the bloom's own, the rest are made on demand.
    B.bloomExtra = {}
    function B:BloomTexture(i)
        if i == 1 then return self.bloomTex end
        local t = self.bloomExtra[i]
        if not t then
            t = detailPanel:CreateTexture(nil, "BACKGROUND", nil, -2)
            t:SetBlendMode("ADD")
            if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
            if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
            if self.lightMask then t:AddMaskTexture(self.lightMask) end
            t:Hide()
            self.bloomExtra[i] = t
        end
        return t
    end
    -- Only the zones the current bloom has are shown.
    function B:ShowBloomParts()
        local bloom = self.bloomOn and self.glowSpec and self.glowSpec.bloom
        local n = bloom and bloom.parts and #bloom.parts or 1
        for i, t in pairs(self.bloomExtra) do t:SetShown((bloom and i <= n) and true or false) end
    end
    function B:FitBloom(bloom)
        local aw = math.max(1, self.art:GetWidth())
        local uv = self.uv
        for i = 1, bloom.parts and #bloom.parts or 1 do
            local t = self:BloomTexture(i)
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", self.art, "TOPLEFT", 0, 0)
            t:SetSize(aw, math.max(1, self.shownArtHeight or 1))
            t:SetTexCoord(uv[1], uv[2], uv[3], uv[4])
            self.lightSpan[t] = { 0, aw }
            local file = bloom.parts and bloom.parts[i][1] or bloom[1]
            if t.fgtFile ~= file then
                t:SetTexture("Interface\\AddOns\\"..ADDON.."\\Media\\"..file)
                t.fgtFile = file
            end
        end
    end
    -- breathes between about 85% and 100% of its strength, two unrelated slow beats
    function B:StepBloom(time)
        local bloom = self.glowSpec and self.glowSpec.bloom
        if not (bloom and self.bloomOn) then return end
        local level = (self.glowLevel or 0)*(bloom.strength or 0.6)
        if bloom.parts then
            -- each zone dims and brightens on its own beat
            local depth = bloom.parts.depth or 0.7
            for i, part in ipairs(bloom.parts) do
                local w = 0.5 + 0.5*math.sin(time*2*math.pi/part.period + part.phase)
                self:PaintLight(self:BloomTexture(i), level*((1 - depth) + depth*w))
            end
            return
        end
        local w = 0.5 + 0.3*math.sin(time*2*math.pi/7.3) + 0.2*math.sin(time*2*math.pi/11.9 + 1.3)
        self:PaintLight(self.bloomTex, level*(0.85 + 0.15*w))
    end
    -- How far a glow swells and shrinks as it drifts: `pulse` on a spec is the
    -- total swing as a share of its size (default 0.08, so 96% to 104%; at most 0.4).
    function B.PulseScale(spec, n)
        local p = math.min(0.4, math.max(0, spec.pulse or 0.08))
        return 1 - p/2 + p*(n or 0.5)
    end
    function B:DrawLights(n, turn)
        local spec = self.glowSpec
        if not (spec and self.glowCX) then return end
        local size = spec[3]*self.art:GetWidth()*self.PulseScale(spec, n)
        self:ClipLight(self.glowTex, self.glowCX, self.glowCY, size, 0)
        if spec.rays then
            self:ClipLight(self.raysTex, self.glowCX, self.glowCY, spec[3]*self.art:GetWidth()*spec.rays, turn or 0)
        end
    end
    -- Particles on banner art: embers rising, or snow falling (`fall`).
    -- Embers (Karl's reference: a dense bokeh ember field): most are tiny
    -- sharp sparks (Media/dot); a share are big, soft, dim out-of-focus ones
    -- (Media/glow) that drift slower, as if nearer the camera. Each has its
    -- own speed, heading, gentle curve and sway, life of 2.5 to 8 s; most
    -- start in `box` (the fire), the rest anywhere in `field`.
    -- Snow (Karl's reference video, slower): slightly blurred flakes
    -- (Media/shadow, a soft round blur), some larger, plus big soft near
    -- ones for depth; 10 to 18 s each, fluttering down and fading out
    -- toward the bottom of the art.
    -- `embers` is one setting or a list of them (Cooking: fire and snow).
    -- No sudden changes in brightness anywhere (photosensitivity rule).
    B.emberDots = {}
    B.emberArt = {
        spark = "Interface\\AddOns\\"..ADDON.."\\Media\\dot",
        flake = "Interface\\AddOns\\"..ADDON.."\\Media\\shadow",
        blur = "Interface\\AddOns\\"..ADDON.."\\Media\\glow",
        zap = "Interface\\AddOns\\"..ADDON.."\\Media\\gleam",
    }
    -- `zap = true` sets (Karl): a few tiny electric sparks that slowly appear
    -- and fade at a spot where lightning strikes something. They don't travel:
    -- each swells in over 0.55 s or more, fades over a second or more and
    -- then rests 1.5 to 5 s before showing up again, so nothing ever flashes.
    --   embers = { zap = true, box = { u0, u1, v0, v1 }, count = 3, strength = 1.8 }
    B.zapLimits = { life = 2.2, fadeIn = 0.25, fadeOut = 0.5, rest = 1.5 } -- life: shortest, in seconds
    local function ParticleSets(spec)
        local p = spec and spec.embers
        if not p then return {} end
        return p[1] and p or { p }
    end
    B.ParticleSets = ParticleSets
    function B:ArtPoint(u, v)
        local uv = self.uv
        return (u - uv[1])/(uv[2] - uv[1])*self.art:GetWidth(),
            (v - uv[3])/(uv[4] - uv[3])*(self.shownArtHeight or 0)
    end
    function B:HideEmbers()
        for _, e in ipairs(self.emberDots) do e.tex:Hide(); e.shownNow = false end
        self.emberCount = 0
    end
    function B:SpawnEmber(e, warm)
        local cfg = e.cfg
        local aw = self.art:GetWidth()
        local area = (cfg.field and math.random() < (cfg.fieldShare or 0.4)) and cfg.field or cfg.box
        local x0, y0 = self:ArtPoint(area[1], area[3])
        local x1, y1 = self:ArtPoint(area[2], area[4])
        e.x, e.y = x0 + (x1 - x0)*math.random(), y0 + (y1 - y0)*math.random()
        local blur, fall = e.blur, cfg.fall
        if cfg.zap then
            local z = self.zapLimits
            e.life = z.life + 2.0*math.random()
            e.heading, e.curve, e.speed = 0, 0, 0
            e.sway, e.freq, e.phase = 0, 0.1, 0
            e.size = aw*(0.014 + 0.016*math.random())
            e.peak = 0.30 + 0.35*math.random()
            e.age = warm and e.life*math.random() or 0
            e.wait = nil
            return
        end
        if fall and not warm then
            -- new snow starts along the top of its area, then falls through it
            e.y = y0 + (y1 - y0)*0.08*math.random()
        end
        local drift = cfg.drift
        if drift then
            -- blown sand: sideways along the wind (`wind`, degrees, measured with y running
            -- down the screen: 180 = toward the left, under 180 = left and down; default 180,
            -- level, Karl 2026-10-14), tiny specks plus a few wide, very faint dust puffs
            local wind = math.rad(cfg.wind or 180)
            if not warm then
                -- new sand blows in from the upwind edge of its area
                local fromRight = math.cos(wind) < 0
                e.x = fromRight and (x1 - (x1 - x0)*0.06*math.random()) or (x0 + (x1 - x0)*0.06*math.random())
            end
            e.life = blur and (10 + 6*math.random()) or (3 + 3*math.random())
            e.heading = wind + (math.random()*2 - 1)*math.rad(6)
            e.curve = (math.random()*2 - 1)*math.rad(3)
            e.sway, e.freq = aw*(blur and 0.006 or 0.004)*(0.4 + math.random()), 0.15 + 0.35*math.random()
        elseif cfg.float then
            -- motes in light: drifting slowly any way, long-lived
            e.life = 8 + 6*math.random()
            e.heading = math.random()*2*math.pi
            e.curve = (math.random()*2 - 1)*math.rad(8)
            e.sway, e.freq = aw*0.008*(0.4 + math.random()), 0.05 + 0.10*math.random()
        elseif fall then
            -- snow: slow, long-lived, fluttering; mostly down, give or take 25 degrees
            e.life = 10 + 8*math.random()
            e.heading = math.pi/2 + (math.random()*2 - 1)*math.rad(25)
            e.curve = (math.random()*2 - 1)*math.rad(5)
            e.sway, e.freq = aw*0.02*(0.4 + math.random()), 0.06 + 0.14*math.random()
        else
            e.life = (blur and 4 or 2.5) + 4*math.random()
            -- embers: upward, give or take 40 degrees, slowly curving
            e.heading = -math.pi/2 + (math.random()*2 - 1)*math.rad(40)
            e.curve = (math.random()*2 - 1)*math.rad(12)
            e.sway, e.freq = aw*0.006*(0.3 + math.random()), 0.1 + 0.3*math.random()
        end
        e.age = 0
        e.phase = math.random()*2*math.pi
        e.speed = cfg.rise*aw*(0.35 + 0.9*math.random())/e.life*(blur and 0.55 or 1)
        local r = math.random()
        e.stretch = 1
        if drift then
            if blur then
                -- dust haze: wide, flat and faint
                e.size = aw*(0.06 + 0.05*r)
                e.stretch = 4 + 3*math.random()
                e.peak = 0.10 + 0.10*math.random()
            else
                -- grains: specks, nearly round (Karl, 2026-10-14: the first, streaked
                -- 6 to 15 px grains read as large and elongated, not sand). About
                -- 3 to 6 px on a 1,180 px banner, the dot's bright core 1 to 2 px;
                -- more of them (Sand's count) keeps it reading as blowing sand.
                e.size = aw*(0.0026 + 0.0024*r*r)
                e.stretch = 1 + 0.4*math.random()
                -- opacity varies a lot between grains (Karl, 2026-10-14): some faint, some
                -- bright, and about two in three also swell and fade on their own slow beat
                -- (2.5 to 7 s) as they fly, never flashing
                e.peak = 0.18 + 0.77*math.random()
                e.twDepth = math.random() < 0.65 and (0.4 + 0.5*math.random()) or 0
                e.twFreq, e.twPhase = 0.14 + 0.26*math.random(), math.random()*2*math.pi
            end
        elseif cfg.float then
            e.size = aw*(blur and (0.02 + 0.02*r) or (0.004 + 0.010*r*r))*(cfg.scale or 1) -- (`scale` on a spec makes its motes larger)
            e.peak = blur and (0.08 + 0.10*math.random()) or (0.25 + 0.35*math.random())
        elseif blur then
            e.size = aw*(fall and (0.03 + 0.035*r) or (0.035 + 0.045*r))
            e.peak = (fall and 0.12 or 0.10) + 0.16*math.random()
        elseif fall then
            -- mostly small, some clearly larger
            e.size = aw*(0.006 + 0.022*r*r*r)
            e.peak = 0.35 + 0.5*math.random()
        else
            e.size = aw*(0.006 + 0.012*r*r) -- mostly tiny, a few larger
            e.peak = 0.45 + 0.55*math.random()
        end
        if cfg.sizeScale then e.size = e.size*cfg.sizeScale end -- (a spec may make its particles smaller or larger)
        if warm then
            -- already mid-flight, so the field is full from the first frame
            local skip = e.life*math.random()
            e.x = e.x + math.cos(e.heading)*e.speed*skip
            e.y = e.y + math.sin(e.heading)*e.speed*skip
            e.age = skip
        end
        e.wait = nil
        e.sizeNow = nil -- (a new shape: sand's stretch differs from one grain to the next)
    end
    function B:ResetEmbers()
        local n = 0
        self.embAw, self.embAh = nil, nil -- (the new particles start at the art's current size)
        for _, cfg in ipairs(ParticleSets(self.glowSpec)) do
            local blurs = cfg.zap and 0 or math.floor(cfg.count*(cfg.blurShare or 0.25) + 0.5)
            for k = 1, cfg.count do
                n = n + 1
                local e = self.emberDots[n]
                if not e then
                    -- (the Gear Planner runs a second copy of this engine on its backdrop: its own host
                    -- frame and draw level, see PlannerEffects.lua)
                    local t = (self.host or detailPanel):CreateTexture(nil, "BACKGROUND", nil, self.emberLevel or -1)
                    t:SetBlendMode("ADD")
                    if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
                    if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
                    e = { tex = t }
                    self.emberDots[n] = e
                end
                e.cfg, e.blur = cfg, k <= blurs
                e.shownNow, e.sizeNow, e.alphaNow = nil, nil, nil -- (the texture may have been another set's)
                e.tl, e.tr, e.tt, e.tb = nil, nil, nil, nil
                e.tex:SetTexCoord(0, 1, 0, 1) -- (sand trims its own coordinates at the art's edges)
                e.tex:SetTexture(cfg.zap and self.emberArt.zap or e.blur and self.emberArt.blur
                    or ((cfg.fall or cfg.float) and self.emberArt.flake or self.emberArt.spark))
                if self.coldStart then
                    -- (the Gear Planner: the field builds up over `coldStart` seconds, each particle
                    -- fading in where it starts, instead of the whole field appearing at once)
                    self:SpawnEmber(e)
                    e.wait = math.random()*self.coldStart
                    e.tex:Hide(); e.shownNow = false
                else
                    self:SpawnEmber(e, true)
                end
            end
        end
        for k = n + 1, #self.emberDots do self.emberDots[k].tex:Hide() end
        self.emberCount = n
    end
    function B:StepEmbers(dt)
        local n = self.emberCount or 0
        if n == 0 then return end
        dt = math.min(dt or 0, 0.05) -- (a long frame must not make the particles jump)
        local aw, ah = math.max(1, self.art:GetWidth()), self.shownArtHeight or 0
        -- When the art resizes (the side panels opening and closing) every particle's place,
        -- size, sway and speed scale with it, so the particles stay put on the picture instead
        -- of gliding behind it (Karl, 2026-10-14).
        local pw, ph = self.embAw, self.embAh
        if pw and (pw ~= aw or ph ~= ah) then
            local sx = aw/pw
            local sy = (ph and ph > 0 and ah > 0) and ah/ph or 1
            for k = 1, n do
                local e = self.emberDots[k]
                e.x, e.y = e.x*sx, e.y*sy
                e.size, e.sway, e.speed = e.size*sx, e.sway*sx, e.speed*sx
            end
        end
        -- Simplest of all (Karl, 2026-10-14): while the art is resizing the particles fade out
        -- (about 0.15 s), and once it has been still for a quarter second they fade back in.
        -- (a size that wobbles by a fraction of a pixel is not resizing)
        local resizing = pw and (math.abs(pw - aw) > 0.75 or math.abs((ph or ah) - ah) > 0.75)
        self.embStill = resizing and 0 or ((self.embStill or 1) + dt)
        local calmTarget = (self.embStill < 0.25 and not self.flat) and 0 or 1 -- (`flat`, the planner: they scale with the art instead)
        local calm = self.embCalm or 1
        calm = calm + (calmTarget - calm)*math.min(1, dt*(calmTarget == 0 and 12 or 3))
        self.embCalm = calm
        self.embAw, self.embAh = aw, ah
        local base = (self.glowLevel or 0)*0.55*calm
        -- Wind for blown sand: a steady, strong wind. The slow gusts were taken out (Karl,
        -- 2026-10-14: a steady wind is cheaper and read as choppy when it changed speed).
        local gustSpeed, gustAlpha = 1.9, 1
        self.gust = 0
        local tail = math.max(1, math.min(140, ah*0.35)) -- the art's faded bottom (see below)
        for k = 1, n do
            local e = self.emberDots[k]
            local cfg = e.cfg
            -- Each particle moves at most about 80 times a second, whatever the frame rate: the
            -- extra frames of a fast machine (190 fps measured, 61 ms of every second) are
            -- skipped and the time carried over, so the motion is the same and costs a third.
            local acc = (e.acc or 0) + dt
            if acc < 0.012 then e.acc = acc else e.acc = 0 end
            local dt = acc
            repeat
            if acc < 0.012 then break end
            if e.wait then
                e.wait = e.wait - dt
                if e.wait <= 0 then self:SpawnEmber(e) end
                if e.shownNow ~= false then e.tex:Hide(); e.shownNow = false end
            else
                e.age = e.age + dt
                local p = e.age/e.life
                if p >= 1 then
                    e.wait = cfg.zap and (self.zapLimits.rest + 3.5*math.random()) or math.random()*2
                    if e.shownNow ~= false then e.tex:Hide(); e.shownNow = false end
                else
                    e.heading = e.heading + e.curve*dt
                    local drift = cfg.drift
                    local step = e.speed*dt*(drift and gustSpeed or 1)
                    e.x = e.x + math.cos(e.heading)*step
                    e.y = e.y + math.sin(e.heading)*step
                    local wobble = e.sway*math.sin(e.phase + e.age*e.freq*2*math.pi)
                    -- (sand flutters up and down across its path; the rest sway sideways)
                    local x = drift and e.x or (e.x + wobble)
                    local y = drift and (e.y + wobble) or e.y
                    local fade
                    if drift then
                        fade = math.min(1, p/0.2)*math.min(1, (1 - p)/0.3)*gustAlpha
                        local tw = e.twDepth
                        if tw and tw > 0 then
                            fade = fade*(1 - tw*(0.5 - 0.5*math.cos(e.twPhase + e.age*e.twFreq*2*math.pi)))
                        end
                    elseif cfg.float then
                        -- (`fadeIn`: the share of its life it takes to appear; 0.2 unless a spec says)
                        fade = math.min(1, p/(cfg.fadeIn or 0.2))*math.min(1, (1 - p)/0.3)
                    elseif cfg.fall then
                        -- snow also melts away over the bottom 40% of the art
                        fade = math.min(1, p/(cfg.fadeIn or 0.12))*math.min(1, (1 - p)/0.25)*math.max(0, math.min(1, (ah - y)/(ah*0.4)))
                    elseif cfg.zap then
                        fade = math.min(1, p/self.zapLimits.fadeIn)*math.min(1, (1 - p)/self.zapLimits.fadeOut)
                    else
                        fade = math.min(1, p/0.25)*math.min(1, (1 - p)/0.5)
                    end
                    -- Every particle fades out where the artwork itself fades to nothing at the
                    -- bottom (the same eased stretch as B:Fit's tail: 35% of the shown art, at
                    -- most 140). There is no dark layer there to sit under (Karl, 2026-10-14).
                    -- Snow already melts away over its bottom 40%, so it keeps its own fade.
                    if not cfg.fall and not self.flat then
                        local below = math.max(0, math.min(1, (ah - y)/tail))
                        fade = fade*below*below*(3 - 2*below)
                    end
                    local inside = x > 0 and x < aw and y > 0 and y < ah
                    local size = e.size*((e.blur or cfg.fall or cfg.float or drift) and 1 or (1 - 0.4*p)) -- sparks burn smaller; snow, motes and sand don't
                    -- Sand is trimmed to the art's own rectangle (the wide dust puffs used to hang
                    -- over the edge into the Materials drawer, Karl 2026-10-14): the part inside
                    -- is drawn, with its texture coordinates cut to match.
                    local cx, cy, cw, ch, tl, tr, tt2, tb = x, y, size*(e.stretch or 1), size, 0, 1, 0, 1
                    if inside and drift then
                        local l, r, tp, bt = x - cw/2, x + cw/2, y - ch/2, y + ch/2
                        local l2, r2, tp2, bt2 = math.max(0, l), math.min(aw, r), math.max(0, tp), math.min(ah, bt)
                        if r2 <= l2 or bt2 <= tp2 then
                            inside = false
                        else
                            cx, cy, cw, ch = (l2 + r2)/2, (tp2 + bt2)/2, r2 - l2, bt2 - tp2
                            tl, tr, tt2, tb = (l2 - l)/(r - l), (r2 - l)/(r - l), (tp2 - tp)/(bt - tp), (bt2 - tp)/(bt - tp)
                        end
                    end
                    local t = e.tex
                    if inside ~= e.shownNow then t:SetShown(inside); e.shownNow = inside end
                    if inside then
                        -- (one anchor, so SetPoint replaces it: no ClearAllPoints; the size and
                        -- the 8-bit alpha are only sent when they change; sand is stretched along the wind)
                        t:SetPoint("CENTER", self.art, "TOPLEFT", cx, -cy)
                        if e.sizeNow ~= cw or e.sizeH ~= ch then t:SetSize(cw, ch); e.sizeNow, e.sizeH = cw, ch end
                        if drift and (e.tl ~= tl or e.tr ~= tr or e.tt ~= tt2 or e.tb ~= tb) then
                            t:SetTexCoord(tl, tr, tt2, tb); e.tl, e.tr, e.tt, e.tb = tl, tr, tt2, tb
                        end
                        -- fades toward the left like the photo
                        local alpha = math.floor(base*(cfg.strength or 1)*e.peak*fade*(self.flat and 1 or math.min(1, x/aw))*(1 - (self.mapMix or 0))*255 + 0.5)
                        if e.alphaNow ~= alpha then t:SetAlpha(alpha/255); e.alphaNow = alpha end
                    end
                end
            end
            until true
        end
    end
    -- Light shafts (Karl): `beam` is a vertical moonbeam or angelic light,
    -- narrow at the top and broad at the bottom (Media/beam); `sunrays` are
    -- slanting shafts fanning from a light source (Media/shaft), each
    -- breathing on its own slow beat and swaying a degree or two. Both slow
    -- and faint, never flashing; pair them with floating motes (`embers`
    -- with `float = true`). Drawn just under the glow, over the photo.
    --   beam = { u, top, bottom, width, strength }  (width: share of the art's width)
    --   sunrays = { u, v, angle, spread, count, length, strength, wide }
    --     (u, v: the source, may sit just outside the art; angle in degrees,
    --     0 = right, 90 = straight down; length: share of the art's width).
    --     `broad` draws the streaks wider (Media/shaft) for a softer, fuller light.
    --     `parallel` makes natural sunlight instead of a fan: the rays fall
    --     side by side at nearly one angle across a band `spread` art widths
    --     wide (a fan from one point reads as a spotlight, Karl).
    --     `wide` adds the visible-sunlight layer: three long, thick, very slow
    --     rays (Media/shaft-wide) that fade out toward their ends.
    --     `wideCount` sets how many wide rays (3); with count 0 and wideCount 1
    --     a single very wide, soft beam can point anywhere.
    --   blooms = { { u, v, size, strength }, ... }: soft light pools (Media/glow)
    --     breathing slowly, e.g. light catching armour.
    --   gleams = { box, count, size }: light catching a few points (coins),
    --     each a small glint (Media/gleam) that slowly swells and fades.
    --   flames = { { u, v, size, strength, depth, speed }, ... }: a candle, torch or
    --     brazier light that flickers slowly, like slow-motion firelight. `depth` is
    --     how far it dims (default 0.35, at most 0.5), `speed` scales the slow beat
    --     (default 1, kept between 0.5 and 1.5). The main glow flickers the same
    --     way when its spec has `flicker = depth`.
    --   glides = { { path = { { u, v }, ... }, size, strength, travel, rest } }: a
    --     soft glint that slides along a path (a blade, a polished edge), fading in
    --     and out, then rests dark before the next pass.
    -- Safe by construction (never a flash, Karl): every light's brightness moves
    -- by at most B.lightLimits.rate of its full strength per second (a hard
    -- slew limit, whatever the waves ask for), no beat is shorter than
    -- B.lightLimits.minBeat seconds, and a glint never travels faster than
    -- B.lightLimits.glide art widths a second. tools/materials-tests.lua checks it.
    -- Karl's aim: natural light that sets the scene, never washing it out.
    B.lightLimits = { rate = 0.45, minBeat = 2.0, maxDepth = 0.5, glide = 0.2 }
    B.shafts, B.shaftInfo = {}, {}
    B.shaftArt = {
        beam = "Interface\\AddOns\\"..ADDON.."\\Media\\beam",
        ray = "Interface\\AddOns\\"..ADDON.."\\Media\\shaft",
        wide = "Interface\\AddOns\\"..ADDON.."\\Media\\shaft-wide",
        broad = "Interface\\AddOns\\"..ADDON.."\\Media\\shaft",
        streak = "Interface\\AddOns\\"..ADDON.."\\Media\\streak",
        bloom = "Interface\\AddOns\\"..ADDON.."\\Media\\glow",
        gleam = "Interface\\AddOns\\"..ADDON.."\\Media\\gleam",
        flame = "Interface\\AddOns\\"..ADDON.."\\Media\\glow",
        glide = "Interface\\AddOns\\"..ADDON.."\\Media\\gleam",
    }
    function B:HideShafts()
        for _, t in ipairs(self.shafts) do t:Hide(); t.fgtOn = false end
        self.shaftCount = 0
    end
    function B:PaintLight(t, a)
        self:PaintGradient(t, self.lightWhite, a)
    end
    -- Show and Hide only when the state really changes (an API call each)
    function B:ShowOnce(t)
        if not t.fgtOn then t:Show(); t.fgtOn = true end
    end
    function B:HideOnce(t)
        if t.fgtOn ~= false then t:Hide(); t.fgtOn = false end
    end
    -- an upright rectangle in the art, trimmed to the artwork's edges
    function B:ClipRect(t, x0, y0, x1, y1)
        local aw, ah = self.art:GetWidth(), self.shownArtHeight or 0
        local cx0, cy0 = math.max(0, x0), math.max(0, y0)
        local cx1, cy1 = math.min(aw, x1), math.min(ah, y1)
        if cx1 - cx0 < 1 or cy1 - cy0 < 1 then self:HideOnce(t) return end
        self:ShowOnce(t)
        local span = self.lightSpan[t]
        if not span then span = {}; self.lightSpan[t] = span end
        span[1], span[2] = cx0, cx1
        if t.fgtX0 == cx0 and t.fgtY0 == cy0 and t.fgtX1 == cx1 and t.fgtY1 == cy1
            and t.fgtRx0 == x0 and t.fgtRy0 == y0 and t.fgtRx1 == x1 and t.fgtRy1 == y1 then return end
        t.fgtX0, t.fgtY0, t.fgtX1, t.fgtY1, t.fgtRx0, t.fgtRy0, t.fgtRx1, t.fgtRy1 = cx0, cy0, cx1, cy1, x0, y0, x1, y1
        t.fgtCx = nil -- (a rotated light's cache; this texture is an upright rectangle now)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", self.art, "TOPLEFT", cx0, -cy0)
        t:SetSize(cx1 - cx0, cy1 - cy0)
        t:SetTexCoord((cx0 - x0)/(x1 - x0), (cx1 - x0)/(x1 - x0), (cy0 - y0)/(y1 - y0), (cy1 - y0)/(y1 - y0))
    end
    -- A slow, never-repeating flicker between 1 - depth and 1: three sine
    -- beats with unrelated periods (each at least minBeat seconds), then a
    -- hard slew limit so the level can't move faster than lightLimits.rate.
    -- `state` holds the beats and the current level; call with the time and
    -- the seconds since the last call.
    function B:FlickerLevel(state, time, dt, depth, speed)
        local lim = self.lightLimits
        depth = math.min(lim.maxDepth, math.max(0, depth or 0.35))
        speed = math.min(1.5, math.max(0.5, speed or 1))
        if not state.beats then
            state.beats = {
                { p = 2.0 + 1.1*math.random(), ph = math.random()*2*math.pi, w = 0.5 },
                { p = 3.7 + 1.6*math.random(), ph = math.random()*2*math.pi, w = 0.3 },
                { p = 6.1 + 2.8*math.random(), ph = math.random()*2*math.pi, w = 0.2 },
            }
        end
        local sum = 0
        for _, b in ipairs(state.beats) do
            sum = sum + b.w*math.sin(time*2*math.pi*speed/math.max(lim.minBeat, b.p) + b.ph)
        end
        local target = 1 - depth*(0.5 - 0.5*sum) -- sum is within -1..1
        local level = state.level or target
        local step = lim.rate*math.min(dt or 0, 0.1)
        level = level + math.max(-step, math.min(step, target - level))
        state.level = level
        return level, 0.5 + 0.5*sum
    end
    -- Where a glint is along its path at `time` (art fractions) and how bright
    -- (0..1, fading in and out); nil while it rests between passes.
    function B:GlidePoint(info, time)
        local cycle = info.travel + info.rest
        local s = ((time + info.phase*cycle) % cycle)/info.travel
        if s >= 1 then return nil end
        local at = s*s*(3 - 2*s)*info.total -- eases in and out along the path
        local pts = info.points
        for i = 2, #pts do
            local seg = info.segs[i - 1]
            if at <= seg or i == #pts then
                local f = seg > 0 and math.min(1, at/seg) or 1
                return pts[i - 1][1] + (pts[i][1] - pts[i - 1][1])*f,
                    pts[i - 1][2] + (pts[i][2] - pts[i - 1][2])*f, math.sin(math.pi*s)^2
            end
            at = at - seg
        end
    end
    function B:ResetShafts()
        self:HideShafts()
        local spec = self.glowSpec
        if not spec then return end
        local n = 0
        local function Next(kind, cfg)
            n = n + 1
            local t = self.shafts[n]
            if not t then
                t = (self.host or detailPanel):CreateTexture(nil, "BACKGROUND", nil, self.shaftLevel or -2)
                t:SetBlendMode("ADD")
                if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
                if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
                if self.lightMask then t:AddMaskTexture(self.lightMask) end
                self.shafts[n] = t
            end
            t:SetTexture(self.shaftArt[kind], nil, nil, "TRILINEAR")
            -- (a texture reused for another light starts with no remembered state)
            t.fgtX0, t.fgtCx, t.fgtRx0, t.fgtQ1, t.fgtOn = nil, nil, nil, nil, nil
            local info = { kind = kind, cfg = cfg, period = 9 + 9*math.random(), phase = math.random()*2*math.pi,
                swayP = 20 + 15*math.random(), swayPh = math.random()*2*math.pi }
            self.shaftInfo[n] = info
            return info
        end
        if spec.beam then Next("beam", spec.beam) end
        local sr = spec.sunrays
        if sr then
            for i = 1, sr[5] do
                local info = Next(sr.streaks and (sr.broad and "broad" or "streak") or "ray", sr)
                local f = sr[5] > 1 and ((i - 1)/(sr[5] - 1) - 0.5) or 0
                if sr.parallel then
                    info.angle = math.rad(sr[3] + (math.random()*2 - 1)*3)
                    info.off = (f + (math.random()*2 - 1)*0.08)*sr[4]
                else
                    info.angle = math.rad(sr[3] + sr[4]*f + (math.random()*2 - 1)*sr[4]*0.12)
                end
                info.len = sr[6]*(0.75 + 0.5*math.random())
                if sr.streaks then
                    -- streaks breathe slowly: natural light, not a rave (Karl)
                    info.period, info.swayP = 16 + 14*math.random(), 35 + 25*math.random()
                end
            end
            if sr.wide then
                local wc = sr.wideCount or 3
                for i = 1, wc do
                    local info = Next("wide", sr)
                    local f = wc > 1 and ((i - 1)/(wc - 1) - 0.5) or 0
                    info.angle = (sr.parallel or wc == 1) and math.rad(sr[3] + (math.random()*2 - 1)*(wc == 1 and 0 or 4))
                        or math.rad(sr[3] + sr[4]*0.7*f + (math.random()*2 - 1)*6)
                    if sr.parallel then info.off = f*sr[4]*0.8 end
                    info.len = sr[6]*(1.5 + 0.4*math.random())
                    info.period, info.swayP = 16 + 12*math.random(), 30 + 20*math.random()
                end
            end
        end
        for _, b in ipairs(spec.blooms or {}) do
            local info = Next("bloom", b)
            info.period = 10 + 8*math.random()
        end
        local gl = spec.gleams
        if gl then
            local boxes = gl.boxes or { gl.box }
            -- `points = { { u, v, size }, ... }` puts a glint on each named spot (stars), instead
            -- of scattering `count` of them in a box
            local pts = gl.points
            for k = 1, pts and #pts or gl.count do
                local info = Next("gleam", gl)
                if pts then
                    info.u, info.v, info.size = pts[k][1], pts[k][2], pts[k][3]
                    info.period = 5 + 5*math.random()
                else
                    local box = boxes[(k - 1) % #boxes + 1]
                    info.u = box[1] + (box[2] - box[1])*math.random()
                    info.v = box[3] + (box[4] - box[3])*math.random()
                    info.period = 4 + 4*math.random()
                end
            end
        end
        for _, f in ipairs(spec.flames or {}) do Next("flame", f) end
        for _, g in ipairs(spec.glides or {}) do
            local info = Next("glide", g)
            -- the path is in art fractions; measure it in widths of the art, and
            -- slow the pass if it would travel faster than lightLimits.glide
            local ratio = 1/(self.sourceAspect or 1) -- master height per width
            info.points, info.segs, info.total = g.path, {}, 0
            for i = 2, #g.path do
                local len = math.sqrt((g.path[i][1] - g.path[i - 1][1])^2 + ((g.path[i][2] - g.path[i - 1][2])*ratio)^2)
                info.segs[i - 1] = len
                info.total = info.total + len
            end
            info.travel = math.max(g.travel or 3.5, info.total/(self.uv[2] - self.uv[1])/self.lightLimits.glide)
            info.rest = g.rest or 9
            info.phase = math.random() -- where in its cycle each glint starts
        end
        self.shaftCount = n
    end
    function B:StepShafts(time)
        local n = self.shaftCount or 0
        if n == 0 then return end
        local dt = self.shaftLast and (time - self.shaftLast) or 0
        self.shaftLast = time
        local aw = math.max(1, self.art:GetWidth())
        local level = self.glowLevel or 0
        for i = 1, n do
            local t, info = self.shafts[i], self.shaftInfo[i]
            local cfg = info.cfg
            local breathe = 0.5 + 0.5*math.sin(time*2*math.pi/info.period + info.phase)
            if info.kind == "beam" then
                local cx, top = self:ArtPoint(cfg[1], cfg[2])
                local _, bottom = self:ArtPoint(cfg[1], cfg[3])
                cx = cx + aw*0.004*math.sin(time*2*math.pi/23 + info.swayPh) -- the faintest drift
                local w = cfg[4]*aw
                self:ClipRect(t, cx - w/2, top, cx + w/2, bottom)
                self:PaintLight(t, level*(cfg.strength or 1)*(0.55 + 0.45*breathe)*0.45)
            elseif info.kind == "bloom" then
                local x, y = self:ArtPoint(cfg[1], cfg[2])
                self:ShowOnce(t)
                self:ClipLight(t, x, y, cfg[3]*aw, 0)
                self:PaintLight(t, level*(cfg[4] or 1)*(0.6 + 0.4*breathe)*0.3)
            elseif info.kind == "flame" then
                local lvl, w2 = self:FlickerLevel(info, time, dt, cfg[5], cfg[6])
                local x, y = self:ArtPoint(cfg[1], cfg[2])
                self:ShowOnce(t)
                self:ClipLight(t, x, y, cfg[3]*aw*(0.97 + 0.06*w2), 0)
                self:PaintLight(t, level*(cfg[4] or 1)*lvl*0.45)
            elseif info.kind == "glide" then
                local u, v, glow = self:GlidePoint(info, time)
                if not u then
                    self:HideOnce(t)
                else
                    local x, y = self:ArtPoint(u, v)
                    self:ShowOnce(t)
                    self:ClipLight(t, x, y, (cfg.size or 0.06)*aw, 0)
                    self:PaintLight(t, level*(cfg.strength or 1)*glow*0.9)
                end
            elseif info.kind == "gleam" then
                -- swells and fades over 4 to 8 s, resting dark in between
                local x, y = self:ArtPoint(info.u, info.v)
                local glint = math.max(0, math.sin(time*2*math.pi/info.period + info.phase))^3
                self:ShowOnce(t)
                self:ClipLight(t, x, y, (info.size or cfg.size)*aw*(0.7 + 0.3*glint), time*0.15 + info.phase)
                self:PaintLight(t, level*1.6*(cfg.strength or 1)*glint)
            else
                local cx, cy = self:ArtPoint(cfg[1], cfg[2])
                if info.off then
                    -- parallel rays: each starts along a line across the light's path
                    cx = cx - math.sin(info.angle)*info.off*aw
                    cy = cy + math.cos(info.angle)*info.off*aw
                end
                local wide = info.kind == "wide"
                local angle = info.angle + math.rad(wide and 1 or 1.5)*math.sin(time*2*math.pi/info.swayP + info.swayPh)
                self:ShowOnce(t)
                self:ClipLight(t, cx, cy, 2*info.len*aw, -angle)
                if wide then
                    self:PaintLight(t, level*(cfg.strength or 1)*(0.35 + 0.65*breathe)*0.09)
                elseif info.kind == "streak" or info.kind == "broad" then
                    -- a visible streak that slowly fades fully out and back in
                    local f = math.max(0, math.sin(time*2*math.pi/info.period + info.phase))^2
                    self:PaintLight(t, level*(cfg.strength or 1)*(cfg.thin or 1)*f*0.4)
                else
                    self:PaintLight(t, level*(cfg.strength or 1)*(cfg.thin or 1)*(0.25 + 0.75*breathe)*0.4)
                end
            end
        end
    end
    -- Ambient, like the drifting clouds and dust: a faint light that swells
    -- and settles over many seconds. Two slow waves with unrelated periods
    -- keep it from feeling like a pulse. No flashes or flicker (it must be
    -- safe for players sensitive to flashing light).
    B.glowAnim = { playing = false, t = 0 }
    function B.glowAnim:IsPlaying() return self.playing end
    function B.glowAnim:Play()
        self.playing = true
        B.glowFrame:SetScript("OnUpdate", function(_, dt) B:Tick(dt) end)
    end
    function B.glowAnim:Stop()
        self.playing = false
        B.glowFrame:SetScript("OnUpdate", nil)
        B:PaintGlow(0.2, 0.05/0.54)
        B:HideEmbers() -- embers only move; with Celebrations off there are none
    end
    -- The lights and particles step every frame (tickStep 0). Stepping 30
    -- times a second (2.13) saved little and stuttered whenever the frame
    -- rate didn't divide evenly into 30 steps (Karl on the Mac, 2026-10-14):
    -- motion landed on uneven frames. Measured with tools/perfbench.py, the
    -- busiest banner (90 snowflakes) costs about 50 microseconds a step, so
    -- every frame at 120 fps is under 1% of a core. /goals lightrate compares.
    B.tickStep = 0
    function B:Tick(dt)
        local acc = (self.tickAcc or 0) + dt
        if acc < self.tickStep then self.tickAcc = acc; return end
        self.tickAcc = 0
        self:StepGlow(acc)
    end
    function B:StepGlow(dt)
        local a = self.glowAnim
        a.t = a.t + dt
        -- 0 to 1, drifting: periods of about 9 and 14 seconds
        local n = 0.5 + 0.3*math.sin(a.t*2*math.pi/9.1) + 0.2*math.sin(a.t*2*math.pi/14.3 + 1.7)
        local flicker = (self.glowSpec or {}).flicker
        if flicker then
            -- a fire or candle: the glow dims and brightens like slow firelight
            local depth = math.min(self.lightLimits.maxDepth, math.max(0.0001, flicker))
            self.glowFlame = self.glowFlame or {}
            local lvl = self:FlickerLevel(self.glowFlame, a.t, dt, depth)
            n = (lvl - (1 - depth))/depth
        end
        -- the rays pulse on their own slow 8 s beat, from about 1% to 10%
        -- visible and back (the light's overall level is 54%)
        local w = 0.5 - 0.5*math.cos(a.t*2*math.pi/8)
        local spec = self.glowSpec or {}
        local turn = spec.turn or 180
        self.lastN, self.lastTurn = n, -(a.t % turn)/turn*2*math.pi
        self:DrawLights(self.lastN, self.lastTurn)
        self:StepEmbers(dt)
        self:StepShafts(a.t)
        self:StepBloom(a.t)
        self.lastGlowA, self.lastRaysA = 0.12 + 0.16*n, (0.01 + 0.09*w)/0.54*(spec.raysStrength or 1)
        self:PaintGlow(self.lastGlowA, self.lastRaysA)
    end
    function B:PlaceGlow()
        local spec = self:GlowSpec() or {}
        self.glowSpec = spec[1] and spec or nil
        local u = self.uv
        -- Settings > Images > Image effects turns every banner light off
        local on = FGT.EffectsLevel() == "full" and spec[1] and u and self.hasArt and self.shownArtHeight
        if on then
            local x = (spec[1]-u[1])/(u[2]-u[1])*self.art:GetWidth()
            local y = (spec[2]-u[3])/(u[4]-u[3])*self.shownArtHeight
            -- a glow must sit on the art, clear of its faded bottom; embers-only
            -- lights use their boxes instead, so their point isn't checked
            on = spec.glow == false or (x > 0 and x < self.art:GetWidth() and y > 0 and y < self.shownArtHeight*0.8)
            if on then
                self.glowColor, self.glowCX, self.glowCY = spec[4], x, y
                if self.lightMask then
                    self.lightMask:ClearAllPoints()
                    self.lightMask:SetPoint("TOPLEFT", self.art, "TOPLEFT", 0, 0)
                    self.lightMask:SetSize(math.max(1, self.art:GetWidth()), math.max(1, self.shownArtHeight))
                end
                -- (a re-layout keeps the lights' swell and turn; the window settles several
                -- times as a goal opens, and resetting them snapped the rays back each time)
                self:DrawLights(self.lastN or 0.5, self.lastTurn or 0)
            end
        end
        local live = on
        self.glowFrame:SetShown(on and true or false)
        self.glowTex:SetShown((on and spec.glow ~= false) and true or false)
        local bloom = on and spec.bloom
        self.bloomOn = bloom and true or false
        self.bloomTex:SetShown(self.bloomOn)
        if bloom then self:FitBloom(bloom) end
        self:ShowBloomParts()
        self.raysTex:SetShown((on and spec.rays) and true or false)
        -- `raysSoft`: the same rays, wider and much blurrier (Priest's buff banner)
        local raysArt = (on and spec.raysSoft) and "rays-soft" or "rays"
        if self.raysFor ~= raysArt then
            self.raysTex:SetTexture("Interface\\AddOns\\"..ADDON.."\\Media\\"..raysArt, nil, nil, "TRILINEAR")
            self.raysFor = raysArt
            rawset(self.raysTex, "fgtX0", nil) -- (a new texture file: send its placement and texture corners again)
        end
        if on then
            self.glowLevel = (self.imageFade or 1)*0.54*self:GetArtOpacity()*(spec.strength or 1)
            if not live then self:DrawLights(0.5, 0); self:PaintGlow(0.2, 0.05/0.54) end
            -- (re-layouts keep the embers in flight; a new goal starts fresh)
            if not live then self:HideEmbers(); self:HideShafts(); self.emberFor = nil
            elseif self.emberFor ~= spec then self:ResetEmbers(); self:ResetShafts(); self.emberFor = spec end
            self:PaintLightsNow()
            if live and not self.glowAnim:IsPlaying() then self.glowAnim:Play()
            elseif not live and self.glowAnim:IsPlaying() then self.glowAnim:Stop() end
        elseif self.glowAnim:IsPlaying() then
            self.glowAnim:Stop()
        end
        if not on then self:HideEmbers(); self:HideShafts(); self.emberFor = nil end
        -- floating dust (Ambience.lua, Forever only) steps aside for embers
        local A = FGT.ambience
        if A and A.SetDust then
            local leafy = self.goal and self:IsLeafy(self.goal.id, self:ResolveArt(self.goal.id))
            A.SetDust(not (on and spec.embers and not spec.dust and not leafy))
        end
    end
    -- A light's texture is shown before the animation's first step, and a new texture draws at
    -- full strength until it is painted, so the glow, rays and bloom are painted at the current
    -- level the moment they are placed and whenever the first-open fade moves them (a bloom
    -- flashed at full strength for a moment on a goal's first open).
    function B:PaintLightsNow()
        local spec = self.glowSpec
        if not spec then return end
        self:PaintGlow(self.lastGlowA or 0.2, self.lastRaysA or 0.05/0.54*(spec.raysStrength or 1))
        self:StepBloom(self.glowAnim.t)
    end
    function B:SetImageFade(amount)
        self.imageFade = amount
        if self.glowFrame and self.glowSpec then
            self.glowLevel = amount*0.54*self:GetArtOpacity()*(self.glowSpec.strength or 1)
            self:PaintLightsNow()
        end
        -- the map crossfade (Maplet.lua) fades the art out as it fades in; imageFade stays the reveal alone
        amount = amount*(1 - (self.mapMix or 0))
        if self.credit then self.credit:SetAlpha((self.creditSizeAlpha or 0)*amount) end
        -- Keep art on the panel's working background layer, below text.
        local alpha = 0.18*amount*self:GetArtOpacity()
        ApplyHGradient(self.art, {1,1,1}, {1,1,1}, 0,alpha)
        for _,t in ipairs(self.fadeStrips) do
            ApplyHGradient(t, {1,1,1}, {1,1,1}, 0,alpha*(t.fadeWeight or 0))
        end
    end
    function B:StopImageFade()
        self:SetScript("OnUpdate", nil)
        self.revealGoal = nil
        self:SetImageFade(1)
    end
    function B:RevealImages()
        if not self.goal or not self:IsVisible() then return end
        local id = self.goal.id
        if self.revealGoal == id then return end -- progress/layout refreshes keep the fade
        self:StopImageFade()
        self.revealGoal = id
        if self.imageSeen[id] or FGT.Setting("celebrations") == "off" then
            self.imageSeen[id] = true
            return
        end
        self:SetImageFade(0)
        self.revealElapsed = 0
        self:SetScript("OnUpdate", function(frame, elapsed)
            frame.revealElapsed = frame.revealElapsed + elapsed
            local p = math.min(1, frame.revealElapsed/1.1)
            if FGT.Setting("celebrations") == "off" then p = 1 end
            frame:SetImageFade(p*p*(3-2*p))
            if p == 1 then
                frame.imageSeen[id] = true
                frame:SetScript("OnUpdate", nil)
            end
        end)
    end
    -- Credit lives above the scrolling guide and stays inside its scrollbar.
    B.creditLayer = CreateFrame("Frame", nil, B)
    B.creditLayer:SetAllPoints(detailPanel)
    B.creditLayer:SetFrameLevel(FGT.detailViewport.scroll:GetFrameLevel()+10)
    B.credit = B.creditLayer:CreateFontString(nil, "OVERLAY")
    FGT.RegisterFont(B.credit, "body", 7, "")
    B.credit:SetTextColor(0.48, 0.48, 0.48)
    B.credit:SetPoint("BOTTOMRIGHT", detailPanel, "BOTTOMRIGHT", -38, 7)
    B.artArtists = {
        ["planner_druid_feral_20_horde-banner.blp"] = "Lars Grant-West",
        ["allclasses_undead_priest_male-banner.blp"] = "Bob Larkin",
        ["allclasses_undead_priest_female-banner.blp"] = "Triston Elwell",
        ["allclasses_human_hunter_male-banner.blp"] = "Jim Nelson",
        ["dungeon_hunter_human_male-banner.blp"] = "Leo Che (Concept Art House)",
        ["allclasses_human_rogue_male-banner.blp"] = "Ralph Horsley",
        ["allclasses_undead_rogue_female-banner.blp"] = "Gonzalo Ordonez",
        ["pvp_set_plate_ally_warrior_gnome_female-banner.blp"] = "Alex Horley Orlandelli",
        ["allclasses_gnome_warrior_female-banner.blp"] = "Alex Horley Orlandelli",
        ["set_tier1_rogue_dwarf_female-banner.blp"] = "Ralph Horsley",
        ["core_hound_tooth-banner.blp"] = "Michael Sutfin",
        ["bloodseeker-banner.blp"] = "Ralph Horsley",
        ["blackcrow-banner.blp"] = "Bob Eggleton",
        ["brutality_blade-banner.blp"] = "Jim Nelson",
        ["immovable_object-banner.blp"] = "Stefan Kopinski",
        ["wand_of_biting_cold-banner.blp"] = "Lucio Parrillo",
        ["mass_of_mcgowan-banner.blp"] = "Ron Lemen",
        ["set_forever_raid_horde-banner.blp"] = "Alex Horley",
        ["azuresong_mageblade-banner.blp"] = "Donato Giancola",
        ["widows_remorse-banner.blp"] = "Craig Elliott",
        ["lobotomizer-banner.blp"] = "Michael Sutfin",
        ["cloth_donations-banner.blp"] = "Matt Cavotta",
        ["social_dances_horde-banner.blp"] = "Mauro Cascioli",
        ["allclasses_troll_hunter_female-banner.blp"] = "Christopher Moeller",
        ["set_tier1_shaman_troll-banner.blp"] = "RK Post",
        ["allclasses_troll_priest-banner.blp"] = "Warren Mahy",
        ["tier3_rogue_troll-banner.blp"] = "Bill Ruan",
        ["social_buffs_horde-banner.blp"] = "Steven Belledin",
        ["allclasses_human_paladin-banner.blp"] = "Jakub Kasper",
        ["allclasses_human_warrior_female-banner.blp"] = "James Ryman",
        ["allclasses_human_warrior_male-banner.blp"] = "Adam Byrne",
        ["tier3_rogue_human-banner.blp"] = "Nacho Molina Parra",
        ["tier3_priest_gnome-banner.blp"] = "Milivoj Ceran",
        ["allclasses_nightelf_warrior_male-banner.blp"] = "Wayne Reynolds",
        ["allclasses_nightelf_warrior_female-banner.blp"] = "Kim Demulder",
        ["allclasses_nightelf_rogue-banner.blp"] = "Paolo Parente",
        ["allclasses_dwarf_warrior-banner.blp"] = "Karl Richardson",
        ["social_cheers-banner.blp"] = "Sean O'Daniels",
        ["frostguard-banner.blp"] = "Bob Eggleton",
        ["staff_of_dominance-banner.blp"] = "Greg Hildebrandt",
        ["silent_fang-banner.blp"] = "Milivoj Ceran",
        ["touch_of_chaos-banner.blp"] = "Tom Baxa",
        ["raid_kazzak-banner.blp"] = "Kerem Beyit",
        ["ashkandi-banner.blp"] = "Gonzalo Ordonez",
        ["glacial_blade-banner.blp"] = "Luca Zontini",
        ["halberd_of_smiting-banner.blp"] = "Glenn Fabry",
        ["inventors_focal_sword-banner.blp"] = "Patrick McEvoy",
        ["jindos_judgement-banner.blp"] = "Glenn Fabry",
        ["aurastone_hammer-banner.blp"] = "Zoltan Boros & Gabor Szikszai",
        ["will_of_arlokk-banner.blp"] = "Matt Gaser",
        ["mandokirs_sting-banner.blp"] = "Zoltan Boros",
        ["rep_thorium-banner.blp"] = "Samwise Didier",
        ["set_tier1_hunter-banner.blp"] = "Tim Shevtsov",
        -- Exact-image attribution evidence: reports/artwork-artist-evidence-2026-10-13.json
        ["social_friends-banner.blp"] = "Jaslynn Tham",
        ["pvp_mount_horde-banner.blp"] = "Efrem Palacios",
        ["pvp_set_mail_ally-banner.blp"] = "Anton Zemskov",
        ["prof_leatherworking-banner.blp"] = "Kagi",
        ["prof_enchanting-banner.blp"] = "Akkapoj T.",
        ["prof_tailoring-banner.blp"] = "Kagi",
        ["prof_first_aid-banner.blp"] = "L. Chanchai",
        ["prof_blacksmithing-horde-banner.blp"] = "Ursula Dorada",
        ["social_buffs_druid-banner.blp"] = "Brad Vancata",
        ["social_buffs_priest-banner.blp"] = "Cos Koniotis",
        ["set_viper-banner.blp"] = "Steve Prescott",
        ["key_scholo-banner.blp"] = "Kevin Sidharta",
        ["sulfuras-banner.blp"] = "James Ryman",
        ["quelserrar-banner.blp"] = "Joe Wilson",
        ["raid_ony-banner.blp"] = "L. Lullabi & A. Zemskov",
        ["social_buffs_paladin-banner.blp"] = "Zoltan Boros & Gabor Szikszai",
        ["social_buffs_mage-banner.blp"] = "Dave Berggren",
        ["raid_aq40-banner.blp"] = "Jorge Jacinto",
        ["epicmounts_nightelf-banner.blp"] = "Ralph Horsley",
        ["epicmounts_troll-banner.blp"] = "Zoltan Boros & Gabor Szikszai",
        ["epicmounts_dwarf-banner.blp"] = "Matt Dixon",
        ["epicmounts_human-banner.blp"] = "Ralph Horsley",
        ["epicmounts_gnome-banner.blp"] = "Carl Critchlow",
        ["tier3_paladin-banner.blp"] = "Chippy",
        ["rep_timbermaw-banner.blp"] = "Chris Seaman",
        ["rep_ambassador_ally_ironforge-banner.blp"] = "Zoltan Boros & Gabor Szikszai",
        ["allclasses_troll_mage-banner.blp"] = "Alex Garner",
        ["set_tier25-banner.blp"] = "Jaemin Kim",
        ["raid_mc-banner.blp"] = "Greg Staples",
        ["set_tier1-banner.blp"] = "Alex Horley",
        ["raid_zg-banner.blp"] = "Izzy Hoover",
        ["mount_dreadsteed-banner.blp"] = "Alex Horley",
        ["set_tier1_rogue-banner.blp"] = "Konstantin Porubov",
        ["set_tier2_rogue-banner.blp"] = "Alex Horley",
        ["set_tier2_rogue-alliance-banner.blp"] = "Guangjian Huang",
        ["tier3_rogue-banner.blp"] = "BOSi Studio",
        ["set_dungeon1_warrior-banner.blp"] = "UDON",
        ["mount_deathcharger-banner.blp"] = "Ralph Horsley",
        ["set_tier2_paladin-banner.blp"] = "Sam Nielson",
        ["rep_ambassador_horde_thunderbluff-banner.blp"] = "Peter Lee",
        ["rep_ambassador_horde_undercity-banner.blp"] = "Peter Lee",
        ["rep_ambassador_ally_darnassus-banner.blp"] = "Peter Lee",
        ["pvp_set_plate_horde-banner.blp"] = "Alex Horley",
        ["att_ony_ally-banner.blp"] = "Dany Orizio",
        ["att_ony_horde-banner.blp"] = "Miguel Coimbra",
        ["allclasses_dwarf_paladin-banner.blp"] = "Glenn Rane",
        ["set_forever_raid_alliance-banner.blp"] = "Alex Horley",
        ["allclasses_horde_druid-banner.blp"] = "Alex Alexandrov",
        ["allclasses_tauren_warrior-banner.blp"] = "Adrian Smith",
        ["pvp_arathi-banner.blp"] = "Howard Lyon",
        ["pvp_set_mail_horde_shaman-banner.blp"] = "Alex Horley",
        ["prof_mining-banner.blp"] = "Patrick McEvoy",
        ["rep_hydraxian-banner.blp"] = "Jonboy Meyers",
        ["rep_cenarion-banner.blp"] = "Eugene Dlinnov",
        ["prof_herbalism-banner.blp"] = "Romain De Santi",
        ["prof_fishing-banner.blp"] = "Steve Prescott",
        ["wolfsbane-banner.blp"] = "Samwise Didier",
        ["ashbringer-banner.blp"] = "James Ryman",
        ["set_dungeon1_hunter-banner.blp"] = "Jim Nelson",
        ["benediction-alliance-banner.blp"] = "Jimmy Lo",
        ["pvp_wsg_ally-banner.blp"] = "Konstantin Porubov",
        ["pvp_wsg_horde-banner.blp"] = "Hideaki Takamura",
        ["pvp_av_ally-banner.blp"] = "J. Paick & K. Turovec",
        ["pvp_av_horde-banner.blp"] = "Glenn Rane",
        ["set_tier1_warlock-alliance-banner.blp"] = "Karl Kopinski",
        ["set_tier1_rogue-alliance-banner.blp"] = "Glenn Rane",
        ["set_dungeon1_shaman-banner.blp"] = "Alex Horley",
        ["set_dungeon2_shaman-banner.blp"] = "Alex Horley",
    }
    function B:Fit()
        local path = self.goal and self:ResolveArt(self.goal.id)
        local artist = path and self.artArtists[path]
        local creditPrefix = path == "set_tier1_rogue-alliance-banner.blp" and "Art by " or "Artwork by "
        self.credit:SetText(artist and (creditPrefix..artist) or "")
        local function fade(size, low, high)
            local t = math.max(0, math.min(1, (size-low)/(high-low)))
            return t*t*(3-2*t)
        end
        self.creditSizeAlpha = fade(detailPanel:GetWidth(), 350, 520)
            *fade(detailPanel:GetHeight(), 280, 430)*0.90
        self.credit:SetAlpha(self.creditSizeAlpha*(self.imageFade or 1)*(1 - (self.mapMix or 0)))
        local w = math.max(1, detailPanel:GetWidth()-8)
        -- Let artwork continue beneath the compact header before fading out.
        local h = math.max(math.max(1, self:GetHeight())*0.92,
            w*0.6*0.92/(self.sourceAspect or 1))
        if FGT.Setting("tallGoalArt") then
            h = math.max(1, detailPanel:GetHeight()-8)
        end
        -- Scale with window width; crop from the top-right of the source.
        local aw = w*0.6*0.92
        -- A wider fade gives tall artwork a gentler entrance behind the guide.
        if FGT.Setting("tallGoalArt") then aw = w*0.70 end
        -- When the goals list opens the page narrows and the art shrinks to fit. It does so
        -- at its own slow pace (B.artLag, set by Rail.lua), not the panel's (Karl, 2026-10-14).
        if self.artLag and self.lagFrame and self.awShown and self.awShown > aw + 0.5 then
            aw = self.awShown
            self.lagFrame:Show()
        else
            self.awShown = aw
            if self.lagFrame and self.lagFrame:IsShown() then self.lagFrame:Hide() end
            if not FGT.railBusy then self.artLag = false end
        end
        local shownHeight = math.min(h, math.max(1, detailPanel:GetHeight()-8))
        self.fullImageHeight = shownHeight
        self.shownArtHeight = shownHeight
        local fadeHeight = math.min(140,shownHeight*0.35)
        local solidHeight = shownHeight-fadeHeight
        self.art:SetSize(aw,solidHeight)
        -- Restore the source proportions while covering the artwork area.
        local ratio = aw/h/(self.sourceAspect or 1)
        if ratio >= 1 then
            self.uv = {0,1,0,(1/ratio)*shownHeight/h}
        else
            self.uv = {1-ratio,1,0,shownHeight/h}
        end
        local u = self.uv
        local span = u[4]-u[3]
        self.art:SetTexCoord(u[1],u[2],u[3],u[3]+span*solidHeight/shownHeight)
        for i,t in ipairs(self.fadeStrips) do
            local y1 = solidHeight+fadeHeight*(i-1)/#self.fadeStrips
            local y2 = solidHeight+fadeHeight*i/#self.fadeStrips
            t:ClearAllPoints()
            t:SetPoint("TOPRIGHT", self.art, "TOPRIGHT", 0,-y1)
            t:SetSize(aw,y2-y1)
            t:SetTexCoord(u[1],u[2],u[3]+span*y1/shownHeight,u[3]+span*y2/shownHeight)
            local p = (i-0.5)/#self.fadeStrips
            t.fadeWeight = 1-p*p*(3-2*p)
            t:SetShown(self.hasArt and self:IsShown())
        end
        self:SetImageFade(self.imageFade or 1)
        self:PlaceGlow()
        self.left:SetSize(aw*0.78,shownHeight)
        self.top:SetSize(w,math.min(shownHeight,h*0.28))
        -- Sample the panel's own gradient at the artwork's actual vertical position.
        -- The remaining top treatment follows the panel's actual shade.
        local panelHeight = math.max(1, detailPanel:GetHeight()-8)
        local function PanelColor(y)
            local p = math.min(1, math.max(0,y/panelHeight))
            local c = {}
            for i=1,3 do c[i] = STYLE.panel.top[i] + (STYLE.panel.bottom[i]-STYLE.panel.top[i])*p end
            return c
        end
        local topColor = PanelColor(0)
        ApplyHGradient(self.left, topColor, topColor, 0,0)
        ApplyVGradient(self.top, topColor, PanelColor(h*0.28), 0.65,0)
        self.bottom:Hide()
    end
    B:SetScript("OnSizeChanged", function(self) self:Fit() end)
    -- steps the art's width down at a slow, eased-in pace while it catches up with the page
    B.lagFrame = CreateFrame("Frame", nil, detailPanel)
    B.lagFrame:Hide()
    B.lagFrame:SetScript("OnUpdate", function(f, dt)
        f.t = (f.t or 0) + dt
        B.awShown = B.awShown - 85*math.min(1, f.t/0.6)*dt
        B:Fit()
    end)
    B.lagFrame:SetScript("OnHide", function(f) f.t = 0 end)
    B:SetScript("OnHide", function(self)
        self:StopImageFade()
        for _,t in ipairs({self.background,self.border,self.art,self.left,self.top,self.bottom}) do t:Hide() end
        for _,t in ipairs(self.fadeStrips) do t:Hide() end
        self.glowFrame:Hide(); self.glowTex:Hide(); self.raysTex:Hide(); self.bloomTex:Hide(); self.bloomOn = false; self:ShowBloomParts(); self.glowAnim:Stop(); self:HideEmbers(); self:HideShafts(); self.emberFor = nil
    end)
    B:SetScript("OnShow", function(self)
        self.background:Show()
        self.border:Show()
        for _,t in ipairs({self.art,self.left,self.top}) do t:SetShown(self.hasArt and true or false) end
        self.bottom:Hide()
        self:Fit()
        self:RevealImages()
    end)
    B:Hide()
    FGT.goalBanner = B
    B.title, B.tag, B.icon, B.description, B.panel = detailTitle, detailTag, detailIcon, detailNote, detailPanel
    B.difficulty, B.duration = detailDiffChip, detailTimeChip
    function FGT.LayoutGoalBanner(goal)
        B.goal = goal
        -- A narrow page stacks the header: the tag and title go under the icon, at the
        -- page's full width, and the chips follow them (Karl, 2026-10-26: on a laptop
        -- the title had no room beside the icon and the tag ran under the action icons).
        local bodyW = FGT.detailBody:GetWidth() or 0
        local narrow = bodyW > 1 and bodyW < FGT.DETAIL_NARROW
        FGT.detailNarrow = narrow
        detailTag:ClearAllPoints()
        if narrow then
            detailTag:SetPoint("TOPLEFT", detailIcon, "BOTTOMLEFT", 0, -14)
            detailTag:SetPoint("RIGHT", FGT.detailBody, "RIGHT", -22, 0)
        else
            detailTag:SetPoint("TOPLEFT", detailIcon, "TOPRIGHT", 12, -1)
        end
        local textHeight = (detailTag:GetStringHeight() or 12) + 8 + (detailTitle:GetStringHeight() or 24)
        local rowHeight = narrow and (DETAIL_ICON + 14 + textHeight + 14 + 22)
            or math.max(DETAIL_ICON, textHeight + 8 + 22)
        -- (the Completed chip shares the plain frame and size, so it lines up with the row: Karl, 2026-10-26)
        for _,chip in ipairs({detailDiffChip,detailTimeChip,FGT.detailNewChip,FGT.detailDoneChip}) do
            chip:SetSize(math.ceil(chip.text:GetStringWidth())+24,22)
            chip:SetBackdrop({bgFile=SOLID,edgeFile=ETCH_EDGE,edgeSize=8,insets={left=2,right=2,top=2,bottom=2}})
            chip:SetBackdropColor(0.02,0.02,0.015,0.75)
            chip:SetBackdropBorderColor(0.34,0.30,0.20,1)
            if chip == FGT.detailNewChip then
                chip:SetBackdropBorderColor(C.FOREVER_DEEP[1],C.FOREVER_DEEP[2],C.FOREVER_DEEP[3],1)
            end
        end
        -- Completion/Forever/lockout badges wrap instead of entering the description.
        local firstX = narrow and 22 or (22 + DETAIL_ICON + 12)
        local x, y = firstX, FGT.DETAIL_TOP+rowHeight-22
        if FGT.UpdateMapChip then FGT.UpdateMapChip(goal) end -- Maplet.lua: "Show on map" on reputation goals
        for _,chip in ipairs({detailDiffChip,detailTimeChip,FGT.detailNewChip,FGT.detailDoneChip,FGT.detailLockChip,FGT.detailMapChip}) do
            if chip:IsShown() then
                local width = chip:GetWidth()
                if x > firstX and x+width > FGT.detailBody:GetWidth()-22 then x,y = firstX,y+30 end
                chip:ClearAllPoints(); chip:SetPoint("TOPLEFT", FGT.detailBody, "TOPLEFT", x,-y)
                x = x+width+6
            end
        end
        detailNote:ClearAllPoints()
        local personal = FGT.personalNote
        personal:ClearAllPoints()
        personal:SetPoint("TOPLEFT", FGT.detailBody, "TOPLEFT", 22,-(y+22+24))
        personal:SetPoint("RIGHT", FGT.detailBody, "RIGHT", -22,0)
        if FGT.GoalNote(goal) ~= "" then
            detailNote:SetPoint("TOPLEFT", personal, "BOTTOMLEFT", 0,-14)
        else
            detailNote:SetPoint("TOPLEFT", FGT.detailBody, "TOPLEFT", 22,-(y+22+8))
        end
        detailNote:SetPoint("RIGHT", FGT.detailBody, "RIGHT", -22,0)
        FGT.detailHeaderHeight = y + 22 + (FGT.GoalNote(goal) ~= "" and 24 or 8)
            + (FGT.GoalNote(goal) ~= "" and personal:GetHeight() + 14 or 0)
            + math.max(12, detailNote:GetStringHeight() or 12)
            + (FGT.foreverNotice:IsShown() and FGT.foreverNotice:GetHeight() + 12 or 0)
            + FGT.GOAL_HEAD_GAP - (FGT.foreverNotice:IsShown() and 4 or 12) -- to the steps divider (LayoutForeverInfo)
            + 2 + 6 + 14 + 12 -- divider, heading, the list's top gap
        B:SetHeight(FGT.detailHeaderHeight + 68)
        if FGT.UpdateDetailViewport then FGT.UpdateDetailViewport() end
        local art, aspect, preprocessed = B:ResolveArt(goal.id)
        B.hasArt = art ~= nil
        B.sourceAspect = aspect
        if art then
            B.art:SetTexture("Interface\\AddOns\\"..ADDON.."\\Media\\"..art)
            B.art:SetDesaturated(not preprocessed)
            for _,t in ipairs(B.fadeStrips) do
                t:SetTexture("Interface\\AddOns\\"..ADDON.."\\Media\\"..art)
                t:SetDesaturated(not preprocessed)
            end
            B:SetImageFade(B.imageFade or 1)
        end
        for _,t in ipairs({B.art,B.left,B.top}) do t:SetShown(B.hasArt) end
        B.bottom:Hide()
        -- Textures live on detailPanel, but their fade driver must be shown too.
        -- Existing saved goals can bypass HideEmptyTracker's first-run Show path.
        B:Show()
        B:Fit()
        B:RevealImages()
    end
end

-- Shows or hides the Forever chip and notice for a goal, and hangs the
-- progress bar under whichever is last.
function FGT.LayoutForeverInfo(goal)
    local descriptionEnd = FGT.LayoutPersonalNote(goal)
    local chip = FGT.detailNewChip
    chip:ClearAllPoints()
    chip:SetPoint("LEFT", detailTimeChip:IsShown() and detailTimeChip or detailDiffChip, "RIGHT", 6, 0)
    local word = FGT.ForeverWord(goal)
    if word then chip:SetLabel(FGT.ForeverDot(12, false, -3) .. word .. " IN FOREVER", C.FOREVER_LIGHT) end
    chip:SetShown(word ~= nil)
    detailBar:SetBlue(word ~= nil)
    FGT.detailSegs:SetBlue(word ~= nil)

    local dc = FGT.detailDoneChip
    if FGT.CheckGoalCompletions then FGT.CheckGoalCompletions() end -- date a goal finished just now
    local d, t = GoalProgress(goal)
    local on = t > 0 and d == t and FGT.CompletedOn(goal)
    dc:ClearAllPoints()
    dc:SetPoint("LEFT", word and chip or (detailTimeChip:IsShown() and detailTimeChip or detailDiffChip), "RIGHT", 6, 0)
    if on then dc:SetLabel("Completed " .. on, C.DONE) end
    dc:SetShown(on and true or false)
    FGT.LayoutLockout(goal, on and dc or (word and chip) or (detailTimeChip:IsShown() and detailTimeChip or detailDiffChip))

    local n = FGT.foreverNotice
    n:ClearAllPoints()
    n:SetPoint("TOPLEFT", descriptionEnd, "BOTTOMLEFT", 0, -12)
    n:SetPoint("RIGHT", FGT.detailBody, "RIGHT", -22, 0)
    -- New goals only get the notice when there's something to explain.
    local note = (not word or goal.foreverNote) and FGT.ForeverNote(goal)
    -- The steps hang under whichever is last, FGT.GOAL_HEAD_GAP below it, the same as the gap
    -- between the bar and the title block. (The steps row's controls reach 4 above its divider;
    -- the empty description line sits 8 under the chips.)
    local divider = FGT.stepsDivider
    divider:ClearAllPoints()
    divider:SetPoint("RIGHT", FGT.detailBody, "RIGHT", -16, 0)
    if note then
        local w = math.max(120, FGT.detailBody:GetWidth() - 44)
        n.text:SetWidth(w - 20)
        n.text:SetText(note)
        n:SetHeight(math.max(30, math.ceil(n.text:GetStringHeight()) + 18))
        n:Show()
        divider:SetPoint("TOPLEFT", n, "BOTTOMLEFT", 0, -(FGT.GOAL_HEAD_GAP - 4))
    else
        n:Hide()
        divider:SetPoint("TOPLEFT", descriptionEnd, "BOTTOMLEFT", 0, -(FGT.GOAL_HEAD_GAP - 12))
    end
    FGT.LayoutGoalBanner(goal)
end

local divider = CreateFrame("Frame", nil, FGT.detailBody) -- invisible layout anchor above the steps
divider:SetHeight(2)
FGT.stepsDivider = divider -- (the tips line ends where this one does)
divider:SetPoint("TOPLEFT", detailNote, "BOTTOMLEFT", 0, -12) -- (placed per goal: LayoutForeverInfo)
divider:SetPoint("RIGHT", -16, 0)

local stepsHeader = NewTitleString(FGT.detailBody, 12)
stepsHeader:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", 0, -6)
stepsHeader:SetText("Step by step")
-- The heading's own row: its height and left edge, running to the page's right edge, so the
-- controls beside it (Show completed, Expand all, Pop out) share its centre line.
FGT.stepsRow = CreateFrame("Frame", nil, FGT.detailBody)
FGT.stepsRow:SetPoint("TOPLEFT", stepsHeader, "TOPLEFT")
FGT.stepsRow:SetPoint("BOTTOMLEFT", stepsHeader, "BOTTOMLEFT")
FGT.stepsRow:SetPoint("RIGHT", divider, "RIGHT", -8, 0)
FGT.STEPS_ROW_DROP = -1 -- the 10 pt controls sit 1 lower than centre to share the 12 pt heading's baseline

-- A quiet guide filter. Only the layout changes; saved ticks and progress
-- always include completed steps, even when they are hidden.
do
    local b = CreateFrame("Button", nil, FGT.detailBody)
    b:SetPoint("LEFT", stepsHeader, "RIGHT", 14, 0)
    b.text = NewFontString(b, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
    b.text:SetPoint("LEFT")
    b:SetScript("OnEnter", function(self) self.text:SetTextColor(C.TITLE[1], C.TITLE[2], C.TITLE[3]) end)
    b:SetScript("OnLeave", function(self) self.text:SetTextColor(C.INK2[1], C.INK2[2], C.INK2[3]) end)
    b:SetScript("OnClick", function()
        FGT.SetSetting("hideCompletedSteps", not FGT.Setting("hideCompletedSteps"))
        if selectedId then SelectGoal(selectedId, true) end
    end)
    FGT.completedStepsBtn = b
    -- How many of the bar's steps are done ("· 2 / 6"): the segments carry no numbers, and the
    -- bar is far from the steps now (option D). A child of the button, so it hides and fades
    -- with it; FGT.RefreshGoalBar fills it in.
    b.count = NewFontString(b, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
    b.count:SetPoint("LEFT", b.text, "RIGHT", 8, 0)
end

-- A gear set goal's Show menu (Karl, 2026-12-13): "Show: Dungeon or raid" keeps those items bright
-- and dims the rest, further than a finished step, so the list keeps its slot order. One item can
-- match several kinds (crafted and Auction House); an item the set's character can't have (it
-- lacks the profession to equip it, or to craft one that binds on pickup) matches none. A view only,
-- chosen per goal for the session; progress never changes.
FGT.gearFocus = {}
FGT.FOCUS_DIM = 0.28 -- a dimmed row's alpha; a finished one only greys its text
-- The goal page and the pop-out each have one, sharing the choice in FGT.gearFocus.
-- goalId() names the goal it filters; redraw(id) runs after a pick.
function FGT.NewGearFocus(parent, host, goalId, redraw)
    local dd = FGT.NewDropdown(parent, "Show:", nil, host)
    -- quiet, like Hide completed beside it: no box, only its words and the chevron
    dd:SetBackdrop(nil); dd.etchBg:Hide(); dd.etchHi:Hide()
    dd:SetHeight(16)
    dd.label:ClearAllPoints(); dd.label:SetPoint("LEFT", dd, "LEFT", 0, 0)
    dd.label:SetTextColor(C.INK2[1], C.INK2[2], C.INK2[3])
    dd.caret:SetSize(10, 10); dd.caret:ClearAllPoints(); dd.caret:SetPoint("LEFT", dd.label, "RIGHT", 4, 0)
    dd.menu:ClearAllPoints(); dd.menu:SetPoint("TOPLEFT", dd, "BOTTOMLEFT", -4, -4); dd.menu:SetWidth(190)
    function dd:SetEtch(st)
        local c = st == STYLE.btnHover and C.TITLE or C.INK2
        self.label:SetTextColor(c[1], c[2], c[3])
    end
    function dd:Fit()
        self:SetWidth(math.ceil(self.label:GetStringWidth()) + 16)
    end
    dd.onChange = function(key)
        local id = goalId()
        if not id then return end
        FGT.gearFocus[id] = key ~= "all" and key or nil
        redraw(id)
    end
    dd:Hide()
    return dd
end
FGT.gearFocusBtn = FGT.NewGearFocus(FGT.detailBody, nil, function() return selectedId end,
    function(id) SelectGoal(id, true) end)

-- Fills the Show menu for a gear set goal, each kind with how many of its items match.
function FGT.UpdateGearFocus(goal, view)
    local dd = view and view.focus or FGT.gearFocusBtn
    local Cat = FGT.GearCatalog
    if not (goal and goal.plannerOwner and FGT.GearFocusMatch and Cat and Cat.FOCUS_KINDS) then
        dd:Hide(); dd.Close()
        return
    end
    local counts, total = {}, 0
    for i, entry in ipairs(goal.steps or FGT.EMPTY) do
        if PartSelected(goal, i) and FGT.GearFocusMatch(goal, entry, "usable") ~= nil then
            total = total + 1
            local done = IsStepDone(goal.id, i)
            for _, kind in ipairs(Cat.FOCUS_KINDS) do
                if FGT.GearFocusMatch(goal, entry, kind[1], done) then counts[kind[1]] = (counts[kind[1]] or 0) + 1 end
            end
            if FGT.GearFocusMatch(goal, entry, "usable", done) then counts.usable = (counts.usable or 0) + 1 end
        end
    end
    local options = { { key = "all", label = "All items", count = tostring(total) }, { divider = true } }
    for _, kind in ipairs(Cat.FOCUS_KINDS) do
        local n = counts[kind[1]]
        -- (a kind with nothing in this set stays out, except the one already chosen)
        if n or FGT.gearFocus[goal.id] == kind[1] then
            options[#options + 1] = { key = kind[1], label = kind[2], count = tostring(n or 0) }
        end
    end
    if (counts.usable or 0) < total or FGT.gearFocus[goal.id] == "usable" then
        options[#options + 1] = { divider = true }
        options[#options + 1] = { key = "usable", label = "Items I can use", count = tostring(counts.usable or 0) }
    end
    dd:SetOptions(options)
    dd:SetValue(FGT.gearFocus[goal.id] or "all")
    dd:Fit()
    dd:Show()
end

-- The Show menu's mark on a step row. A row it leaves out goes grey and faint: its words
-- (item links lose their quality colors), checkbox and icon. A row it keeps has its slot name
-- lit in gold with a faint glow behind it (Karl, 2026-12-14). Neither, with lit unset, resets it.
function FGT.DimStepRow(row, dim, lit)
    local a = dim and FGT.FOCUS_DIM or 1
    row.focusDim = (dim or lit) and true or nil
    row.text:SetAlpha(a); row.num:SetAlpha(a); row.box:SetAlpha(a)
    if row.levelText then row.levelText:SetAlpha(a) end
    if row.icon then
        row.icon:SetAlpha((row.isDone and 0.5 or 1) * a)
        if row.icon.tex then row.icon.tex:SetDesaturated((dim or row.isDone) and true or false) end
    end
    if dim then
        local text = row.text:GetText()
        if type(text) == "string" then
            -- the icons inside the words grey too: the map pin swaps to its grey copy, the red
            -- warning (white art, tinted) takes a grey tint, the quest "!" its dimmed copy
            local pin = FGT.Icon("map-location") .. ":"
            local swaps = { { pin, FGT.Icon("map-location-grey") .. ":" }, { ":255:90:74|t", ":150:150:150|t" } }
            for _, pair in ipairs(FGT.LINK_ICONS or FGT.EMPTY) do swaps[#swaps + 1] = pair end
            for _, pair in ipairs(swaps) do
                local plain, grey = pair[1], pair[2]
                local s, e = text:find(plain, 1, true)
                while s do
                    text = text:sub(1, s - 1) .. grey .. text:sub(e + 1)
                    s, e = text:find(plain, s + #grey, true)
                end
            end
            row.text:SetText((text:gsub("|cff(%x%x)(%x%x)(%x%x)", function(r, g, b)
                local v = (tonumber(r, 16) * 0.3 + tonumber(g, 16) * 0.59 + tonumber(b, 16) * 0.11)
                v = math.floor(v + 0.5)
                return string.format("|cff%02x%02x%02x", v, v, v)
            end)))
        end
        row.text:SetTextColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        row.num:SetTextColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    elseif lit then
        row.num:SetTextColor(C.TITLE[1], C.TITLE[2], C.TITLE[3])
    end
    if lit and not row.slotGlow then
        row.slotGlow = row:CreateTexture(nil, "BACKGROUND", nil, 1)
        row.slotGlow:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\glow")
        row.slotGlow:SetBlendMode("ADD")
        row.slotGlow:SetVertexColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3], 0.16)
    end
    if row.slotGlow then
        if lit then
            -- sized to the word, a little wider and taller, so it reads as light around it
            local w = math.max(24, (row.num:GetStringWidth() or 30) + 26)
            row.slotGlow:ClearAllPoints()
            row.slotGlow:SetPoint("CENTER", row.num, "LEFT", w / 2 - 13, 0)
            row.slotGlow:SetSize(w, 26)
            row.slotGlow:Show()
        else
            row.slotGlow:Hide()
        end
    end
end

function FGT.ShowStepSection(goal, si, section, view)
    if not PartSelected(goal, si) or not FGT.PartForMe(goal, si) then return false end
    local done, total = SectionProgress(goal, si, section)
    return not FGT.HideGuideEntry("section:" .. si, total > 0 and done == total, view)
end

-- "Expand all" / "Collapse all" on the right of the heading, for goals
-- with two or more groups chosen (mount races, set classes). Groups only;
-- Tier 3 pieces keep their materials folded.
do
    local b = CreateFrame("Button", nil, FGT.detailBody)
    b:SetPoint("TOPRIGHT", divider, "BOTTOMRIGHT", -8, -10)
    b.text = NewFontString(b, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
    b.text:SetPoint("RIGHT")
    b:SetScript("OnEnter", function(self) self.text:SetTextColor(C.TITLE[1], C.TITLE[2], C.TITLE[3]) end)
    b:SetScript("OnLeave", function(self) self.text:SetTextColor(C.INK2[1], C.INK2[2], C.INK2[3]) end)
    b:Hide()
    FGT.expandAllBtn = b
end

-- Shows the button for a goal and labels it: "Expand all" while any
-- chosen group is closed, otherwise "Collapse all".
function FGT.UpdateExpandAll(goal, view)
    if view then return end
    local b = FGT.expandAllBtn
    if not goal.sections then b:Hide() return end
    local visible = 0
    local anyClosed = false
    for si, section in ipairs(goal.sections) do
        if FGT.ShowStepSection(goal, si, section) then
            visible = visible + 1
            if not FGT.SectionIsOpen(goal, si) then anyClosed = true end
        end
    end
    if visible < 2 then b:Hide() return end
    b.text:SetText(anyClosed and "Expand all" or "Collapse all")
    b:SetSize(math.ceil(b.text:GetStringWidth()) + 4, 16)
    b:SetScript("OnClick", function()
        for si, section in ipairs(goal.sections) do
            if FGT.ShowStepSection(goal, si, section) then FGT.sectionOpen[goal.id .. "_" .. si] = anyClosed end
        end
        SelectGoal(goal.id, true) -- (RefreshSteps is declared further down)
    end)
    b:Show()
end

local stepsScrollObj = CreateScrollArea(FGT.detailBody, nil, 72) -- tall, eased bottom shade, darkest at the panel edge
stepsScrollObj.scroll:SetPoint("TOPLEFT", stepsHeader, "BOTTOMLEFT", 0, -12)
-- down to the panel's inner edge (its border is 3px), so the bottom
-- gradient meets the edge with no gap (no reset button below any more)
stepsScrollObj.scroll:SetPoint("BOTTOMRIGHT", FGT.detailBody, "BOTTOMRIGHT", -24, 3)
stepsScrollObj:Finalize()
local stepsContainer = stepsScrollObj.content
local RefreshSteps -- shared by guide motion and the row click handlers below
-- Keep newly completed entries for their check animation, then fade them
-- away before moving the surviving entries to their new positions.
function FGT.CancelGuideMotion()
    local W = FGT.welcome
    if W and W.Tween then W.Tween("guideExit", nil); W.Tween("guideSlide", nil) end
    local layout = FGT.guideLayout
    if layout then
        for _, node in ipairs(layout.nodes) do
            node.frame:SetAlpha(1)
            node.frame:SetPoint("TOPLEFT", stepsContainer, "TOPLEFT", node.x, -node.y)
        end
        if layout.height then stepsContainer:SetHeight(layout.height); stepsScrollObj:Update() end
    end
end

function FGT.FinishGuideHeight(height, view)
    if view then
        view.layout.height = math.max(1, height)
        view.content:SetHeight(view.layout.height)
        view.scroll:Update()
        return
    end
    height = math.max(1, height)
    FGT.guideLayout.height = height
    -- Keep the scroll bounds large enough for the old row positions until
    -- the slide ends, especially when the player is near the bottom.
    stepsContainer:SetHeight(math.max(height, FGT.guideSlideHeight or 0))
    stepsScrollObj:Update()
end

function FGT.BeginGuideLayout(goal, view)
    if view then
        local old = view.layout
        local same = old and old.goal == goal.id
        view.layout = {goal = goal.id, nodes = {}, byKey = {},
            previous = same and not view.skipPrevious and old.byKey or {},
            pending = same and old.pending or {}}
        view.skipPrevious = nil
        return
    end
    FGT.CancelGuideMotion()
    local old = FGT.guideLayout
    local same = old and old.goal == goal.id
    FGT.guideLayout = {goal = goal.id, nodes = {}, byKey = {},
        previous = same and old.byKey or {},
        pending = same and old.pending or {}}
    if not FGT.Setting("hideCompletedSteps") or FGT.Setting("celebrations") == "off" or FGT.quietCelebrate then
        FGT.guideLayout.previous, FGT.guideLayout.pending = {}, {}
    end
end

function FGT.HideGuideEntry(key, done, view)
    if view then
        if not FGT.Setting("hideCompletedSteps") or not done then return false end
        local layout = view.layout
        local prior = layout and layout.previous[key]
        if prior and not prior.done and FGT.Setting("celebrations") ~= "off" then layout.pending[key] = true end
        return not (layout and layout.pending[key])
    end
    if not FGT.Setting("hideCompletedSteps") or not done then
        if FGT.guideLayout then FGT.guideLayout.pending[key] = nil end
        return false
    end
    local layout = FGT.guideLayout
    local prior = layout and layout.previous[key]
    if prior and prior.done == false then layout.pending[key] = true end
    return not (layout and layout.pending[key])
end

function FGT.PlaceGuideEntry(frame, key, y, done, x, view)
    local layout = view and view.layout or FGT.guideLayout
    local identity = layout.goal .. "|" .. key
    if frame.guideIdentity ~= identity and frame.fxT then FGT.EndCelebration(frame) end
    frame.guideIdentity = identity
    local node = {frame = frame, key = key, y = y, x = x or 0, done = done}
    layout.nodes[#layout.nodes + 1], layout.byKey[key] = node, node
    frame:SetAlpha(1)
end

function FGT.EndGuideLayout(goal, view)
    if view then
        if next(view.layout.pending) and not view.hidePending then
            local ticket = {}
            view.hidePending = ticket
            local id = goal.id
            C_Timer.After(0.55, function()
                if view.hidePending ~= ticket then return end
                view.hidePending = nil
                if view.goalId ~= id or not view.layout then return end
                view.layout.pending = {}
                view.skipPrevious = true
                view.refresh()
            end)
        end
        return
    end
    local layout, W = FGT.guideLayout, FGT.welcome
    if not next(layout.pending) or not W or not W.Tween then return end
    W.Tween("guideExit", 0.28, function(p)
        for _, node in ipairs(layout.nodes) do
            if layout.pending[node.key] then node.frame:SetAlpha(1 - W.EaseOut(p)) end
        end
    end, function()
        if FGT.guideLayout ~= layout or selectedId ~= goal.id then return end
        layout.pending = {}
        FGT.guideSlideHeight = layout.height
        RefreshSteps(goal)
        FGT.guideSlideHeight = nil
        local fresh = FGT.guideLayout
        W.Tween("guideSlide", 0.26, function(p)
            local eased = W.EaseOut(p)
            for _, node in ipairs(fresh.nodes) do
                local before = layout.byKey[node.key]
                if before then
                    local y = before.y + (node.y - before.y) * eased
                    node.frame:SetPoint("TOPLEFT", stepsContainer, "TOPLEFT", node.x, -y)
                end
            end
        end, function()
            stepsContainer:SetHeight(fresh.height)
            stepsScrollObj:Update()
        end)
    end, 0.55)
end

function FGT.LayoutStepControls(view)
    if view then return end
    local b = FGT.completedStepsBtn
    -- Pop out sits at the far right of the row; Expand all just left of it
    local launch = FGT.popoutLaunch
    local expandWidth = FGT.expandAllBtn:IsShown() and (FGT.expandAllBtn:GetWidth() + 20) or 0
    local countWidth = b.count:IsShown() and (b.count:GetStringWidth() + 8) or 0
    local focus = FGT.gearFocusBtn
    local focusWidth = focus:IsShown() and (focus:GetWidth() + 14) or 0
    local room = FGT.detailBody:GetWidth() - 44
    local rowWidth = stepsHeader:GetStringWidth() + 14 + b:GetWidth() + countWidth + focusWidth + expandWidth
    -- When the whole row doesn't fit with its word, Pop out keeps only its icon first;
    -- only if that still doesn't fit does Show completed drop below the heading (2026-10-26).
    if launch and launch.SetCompact then
        launch:SetCompact(launch:IsShown() and rowWidth + launch.fullWidth + 14 > room)
    end
    local launchWidth = launch and launch:IsShown() and (launch:GetWidth() + 14) or 0
    local narrow = rowWidth + launchWidth > room
    b:ClearAllPoints()
    if narrow then
        b:SetPoint("TOPLEFT", stepsHeader, "BOTTOMLEFT", 0, -6)
    else
        b:SetPoint("LEFT", stepsHeader, "RIGHT", 14, FGT.STEPS_ROW_DROP)
    end
    -- a gear set's Show menu follows Hide completed (and its count)
    focus:ClearAllPoints()
    focus:SetPoint("LEFT", b.count:IsShown() and b.count or b.text, "RIGHT", 14, 0)
    FGT.expandAllBtn:ClearAllPoints()
    FGT.expandAllBtn:SetPoint("RIGHT", FGT.stepsRow, "RIGHT", -launchWidth, FGT.STEPS_ROW_DROP)
    stepsScrollObj.scroll:ClearAllPoints()
    stepsScrollObj.scroll:SetPoint("TOPLEFT", narrow and b or stepsHeader, "BOTTOMLEFT", 0, -12)
    stepsScrollObj.scroll:SetPoint("BOTTOMRIGHT", FGT.detailBody, "BOTTOMRIGHT", -24, 3)
end
-- Tips are drawn straight on the list, so it carries their goal links.
stepsContainer:EnableMouse(true)
FGT.EnableGoalLinks(stepsContainer)
stepsContainer:SetHeight(1)
FGT.detailStepsScroll = stepsScrollObj
-- The goal page's steps fade themselves near the scroll edges instead of
-- sliding under a painted band, which smudged the banner art behind them
-- (Karl). WoW masks can't fade text, so each row (and each tip line) takes
-- an alpha from how close it sits to the edge. The top fade only appears
-- once you've scrolled, the bottom one only while there's more below.
do
    local S = stepsScrollObj
    S.fadeTop:SetAlpha(0) -- the bottom band stays (Karl); only the top one smudged the art
    local TOP, BOTTOM = 34, 56
    local function Ease(x) x = math.max(0, math.min(1, x)) return x * x * (3 - 2 * x) end
    function FGT.StepsEdgeFade()
        local sc = S.scroll
        local top, bottom = sc:GetTop(), sc:GetBottom()
        if not top or not bottom then return end
        local cur = sc:GetVerticalScroll()
        local maxScroll = math.max(0, stepsContainer:GetHeight() - sc:GetHeight())
        -- the bottom dimming follows the shade exactly (held off, eased in or
        -- out with it), so the steps and the shade are one fade, never two
        local shade = S.fadeBottom
        local shadeA = shade:IsShown() and shade:GetAlpha() or 0
        local topK, bottomK = math.min(1, cur / 24), math.min(1, (maxScroll - cur) / 24, shadeA)
        local layout = FGT.guideLayout
        local fading = {} -- rows mid "hide completed" fade keep their own alpha
        if FGT.tipsFading and FGT.tipsUI then -- and so do tips mid fade
            for _, row in ipairs(FGT.tipsUI.rows) do fading[row], fading[row.dot] = true, true end
        end
        if layout and layout.pending then
            for _, node in ipairs(layout.nodes or {}) do
                if layout.pending[node.key] then fading[node.frame] = true end
            end
        end
        local function Fade(r)
            if type(r) ~= "table" or r.fgtPopoutTransfer or fading[r] or not r:IsShown() then return end
            local t, b = r:GetTop(), r:GetBottom()
            if not t or not b or t - b > 80 then r:SetAlpha(1) return end
            local c = (t + b) / 2
            local a = 1 - (1 - Ease((top - c) / TOP)) * topK
            a = math.min(a, 1 - (1 - Ease((c - bottom) / BOTTOM)) * bottomK)
            r:SetAlpha(a)
        end
        for _, child in ipairs({ stepsContainer:GetChildren() }) do Fade(child) end
        for _, region in ipairs({ stepsContainer:GetRegions() }) do Fade(region) end
    end
    local update = S.Update
    S.Update = function(self, ...)
        update(self, ...)
        FGT.StepsEdgeFade()
    end
    S.scroll:HookScript("OnVerticalScroll", FGT.StepsEdgeFade)
    FGT.edgeListeners[S.fadeBottom] = FGT.StepsEdgeFade
end
function FGT.UpdateDetailViewport()
    local view = FGT.detailViewport
    if view.updating then return end
    view.updating = true
    local height = math.max(1, view.scroll:GetHeight())
    local header = FGT.detailHeaderHeight or 0
    view.short = height < header + 100
    view.content:SetHeight(view.short and (header + math.max(100, stepsContainer:GetHeight()) + 8) or height)
    if not view.short then view.scroll:SetVerticalScroll(0) end
    if view.short then stepsScrollObj.scroll:SetVerticalScroll(0) end
    stepsScrollObj:Update()
    view:Update()
    view.updating = nil
end
FGT.detailViewport.scroll:HookScript("OnSizeChanged", FGT.UpdateDetailViewport)

-- Glides the goal page to its end (eased, 0.45 s): the steps list, or the
-- whole page on short windows. The mouse wheel stops it; instant with
-- Celebrations off.
do
    local driver = CreateFrame("Frame")
    local pending -- what to do when a glide ends (closing tips folds them away)
    local function Finish(keepHold)
        driver:SetScript("OnUpdate", nil)
        -- (a new glide ending an old one keeps the hold its caller just set:
        -- releasing it here let the shade ease in over the Tips row, Karl's
        -- /goals tipsdebug recording showed)
        if not keepHold then stepsScrollObj.holdShade, FGT.detailViewport.holdShade = nil, nil end
        local done = pending
        pending = nil
        if done then done() end
    end
    -- the mouse wheel stops a glide, but its follow-up still happens
    function FGT.StopGuideScroll() Finish() end
    local function Guide()
        local view = FGT.detailViewport
        return view.short and view or stepsScrollObj
    end
    function FGT.GuideScrollPosition() return Guide().scroll:GetVerticalScroll() end
    -- glide to `target` (default: the end), calling `step(p)` as it goes
    -- (p 0 to 1, eased) and `done` at the end. With a `step` it always takes
    -- its full time, even with no distance to cover, so fades never snap.
    function FGT.ScrollGuideTo(target, done, step)
        local obj = Guide()
        local scroll = obj.scroll
        local from, to = scroll:GetVerticalScroll(), target or scroll:GetVerticalScrollRange()
        to = math.max(0, math.min(to, scroll:GetVerticalScrollRange()))
        Finish(true) -- a glide already running ends first
        pending = done
        if (math.abs(to - from) < 1 and not step) or FGT.Setting("celebrations") == "off" then
            scroll:SetVerticalScroll(to); obj:Update()
            if step then step(1) end
            Finish()
            return
        end
        local t = 0
        driver:SetScript("OnUpdate", function(_, dt)
            t = t + dt
            local p = math.min(1, t/0.45)
            local e = 1 - (1 - p)^3
            scroll:SetVerticalScroll(from + (to - from)*e)
            obj:Update()
            if step then step(e) end
            if p >= 1 then Finish() end
        end)
    end
    function FGT.ScrollGuideToEnd() FGT.ScrollGuideTo() end
end
stepsContainer:HookScript("OnSizeChanged", FGT.UpdateDetailViewport)
do
    local original = stepsScrollObj.scroll:GetScript("OnMouseWheel")
    stepsScrollObj.scroll:SetScript("OnMouseWheel", function(self, delta)
        FGT.StopGuideScroll() -- your own scrolling wins over the tips glide
        if FGT.detailViewport.short then
            local outer = FGT.detailViewport.scroll
            outer:GetScript("OnMouseWheel")(outer, delta)
        else
            original(self, delta)
        end
    end)
end


-- "Reset this goal": a quiet undo-arrow icon at the top right, next to the
-- Edit goal pencil (Karl: no big red button at the bottom, so the steps
-- run to the panel's edge). Grey at rest, soft red on hover; gold while
-- a reset can be undone. After a reset it offers "Undo reset" for 10
-- seconds, holding a copy of the goal's ticks (and its finished state and
-- date): FGT.resetUndo = { id, progress, done, date } while that's possible.
local resetBtn = CreateFrame("Button", nil, FGT.detailBody)
resetBtn:SetSize(22, 22)
resetBtn:SetPoint("TOPRIGHT", FGT.detailBody, "TOPRIGHT", -12, -12)
resetBtn.icon = resetBtn:CreateTexture(nil, "ARTWORK")
resetBtn.icon:SetTexture(FGT.Icon("refresh-white"))
resetBtn.icon:SetTexCoord(1, 0, 0, 1) -- mirror the arrow horizontally
resetBtn.icon:SetSize(15, 15)
resetBtn.icon:SetPoint("CENTER")
FGT.resetBtn = resetBtn
function FGT.StyleResetButton()
    local undo = FGT.resetUndo
    local hover = resetBtn:IsMouseOver()
    resetBtn.icon:SetTexture(FGT.Icon(undo and "refresh" or "refresh-white"))
    local c = undo and { 1, 1, 1 } or (hover and { 1, 0.55, 0.5 }) or C.SUBTEXT
    resetBtn.icon:SetVertexColor(c[1], c[2], c[3], (undo or hover) and 1 or 0.8)
    if hover then
        GameTooltip:SetOwner(resetBtn, "ANCHOR_LEFT")
        if undo then
            GameTooltip:AddLine("Undo reset", C.TITLE[1], C.TITLE[2], C.TITLE[3])
            GameTooltip:AddLine("Restores cleared steps.", C.INK2[1], C.INK2[2], C.INK2[3], true)
            GameTooltip:AddLine(string.format("%d seconds left", math.max(0, math.ceil(undo.expires - GetTime()))), C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
        else
            GameTooltip:AddLine("Reset this goal", 1, 0.6, 0.55)
            GameTooltip:AddLine("Clears completed steps. Undo within 10 seconds.", C.INK2[1], C.INK2[2], C.INK2[3], true)
        end
        GameTooltip:Show()
    elseif GameTooltip:IsOwned(resetBtn) then
        GameTooltip:Hide()
    end
end
resetBtn:SetScript("OnEnter", FGT.StyleResetButton)
resetBtn:SetScript("OnLeave", FGT.StyleResetButton)
resetBtn:SetScript("OnUpdate", function(self, elapsed)
    if self.spin then
        self.spin = self.spin + elapsed
        local t = math.min(1, self.spin / 0.65)
        -- One clockwise turn with a soft start and stop.
        self.icon:SetRotation(2 * math.pi * (t * t * (3 - 2 * t)))
        if t == 1 then self.spin = nil; self.icon:SetRotation(0) end
    end
    local undo = FGT.resetUndo
    local seconds = undo and math.max(0, math.ceil(undo.expires - GetTime()))
    if undo and seconds == 0 then
        FGT.resetUndo = nil
        FGT.StyleResetButton()
    elseif seconds ~= self.undoSeconds then
        if self:IsMouseOver() and GameTooltip:IsOwned(self) then FGT.StyleResetButton() end
    end
    self.undoSeconds = seconds
end)
resetBtn:SetScript("OnHide", function(self)
    self.spin = nil
    self.icon:SetRotation(0)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end)
resetBtn:SetScript("OnClick", function()
    if not selectedId then return end
    local DB = ForeverGoalTrackerDB
    local undo = FGT.resetUndo
    if undo and GetTime() >= undo.expires then FGT.resetUndo = nil; undo = nil end
    if FGT.Setting("celebrations") ~= "off" then resetBtn.spin = 0 end
    if undo and undo.id == selectedId then
        -- Restore the saved state with the usual bar glide and check pops.
        DB.progress[undo.id] = undo.progress
        if DB.goalsDone then DB.goalsDone[undo.id] = undo.done end
        if DB.goalDates then DB.goalDates[undo.id] = undo.date end
        FGT.resetUndo = nil
        FGT.restoringReset = selectedId
        SelectGoal(selectedId)
        FGT.restoringReset = nil
    else
        local copy = {}
        for k, v in pairs(DB.progress[selectedId] or {}) do copy[k] = v end
        undo = { id = selectedId, progress = copy,
            done = DB.goalsDone and DB.goalsDone[selectedId],
            date = DB.goalDates and DB.goalDates[selectedId], expires = GetTime() + 10 }
        FGT.resetUndo = undo
        DB.progress[selectedId] = {}
        SelectGoal(selectedId)
        C_Timer.After(10, function()
            if FGT.resetUndo == undo then
                FGT.resetUndo = nil
                FGT.StyleResetButton()
            end
        end)
    end
    FGT.StyleResetButton()
end)

-- ============================================================
-- Step row pool
-- ============================================================
local stepRowPool = {}

-- A progress bar segment is hovered (or left: nil): light its step row the way hovering does.
function FGT.LightStepRow(i)
    for _, row in ipairs(stepRowPool) do
        if row.hover and row:IsShown() then
            -- (row.hover is a small object with Show and Hide only)
            local on = (i ~= nil and row.segStep == i) or row:IsMouseOver()
            if on then row.hover:Show() else row.hover:Hide() end
            -- the checkbox ring takes the hover style too, as it does under the pointer
            -- (done boxes keep their gold; tracked and locked rows never turn white)
            if not row.isDone and not row.autoEntry and not row.depLocked then
                local ring = on and { 1, 1, 1 } or C.BOX_RING
                row.box:SetBackdropBorderColor(ring[1], ring[2], ring[3], 1)
            end
        end
    end
end

local function GetStepRow(index, view)
    local stepRowPool = view and view.rows or stepRowPool
    local stepsContainer = view and view.content or stepsContainer
    local row = stepRowPool[index]
    if row then return row end

    row = CreateFrame("Button", nil, stepsContainer)
    row.popoutView = view
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp") -- right-click: Wowhead link
    row:SetPoint("LEFT", stepsContainer, "LEFT", 0, 0)
    row:SetPoint("RIGHT", stepsContainer, "RIGHT", 0, 0)
    FGT.EnableGoalLinks(row)

    row.box = CreateFrame("Frame", nil, row, "BackdropTemplate")
    row.box:SetSize(16, 16)
    row.box:SetPoint("TOPLEFT", 2, -2)
    -- Checkbox styled like a talent slot: black well with a gray ring,
    -- ring turns white on hover and gold once checked ("maxed").
    Skin(row.box, { 0, 0, 0, 1 }, C.BOX_RING)

    -- Hover: a soft warm wash that fades in on the left and out to the
    -- right, a little taller than the row, so text never meets a hard edge
    -- (Karl). Three pieces behind the text; row.hover shows and hides them.
    do
        -- (a soft vignette texture was tried and dropped: it looked cheap)
        local A, W, PAD = 0.025, { 1, 0.95, 0.85 }, 5
        local l, m, r = Flat(row, 1, 1, 1, 1), Flat(row, 1, 1, 1, 1), Flat(row, 1, 1, 1, 1)
        l:SetWidth(40)
        r:SetWidth(160)
        ApplyHGradient(l, W, W, 0, A)
        m:SetVertexColor(W[1], W[2], W[3], A)
        ApplyHGradient(r, W, W, A, 0)
        local parts = { l, m, r }
        row.hover = {}
        -- sized to the text (and the progress bar under it, if any), not
        -- the row, with PAD px of room above and below; it starts fading in
        -- at the checkbox's right edge, so the box itself stays clear (Karl)
        function row.hover:Show()
            local rowTop, rowLeft = row:GetTop(), row:GetLeft()
            local tTop, tBottom = row.text:GetTop(), row.text:GetBottom()
            local y, h, x = 3, (row:GetHeight() or 20) + 6, 20
            if rowTop and tTop and tBottom then
                if row.miniBar:IsShown() and row.miniBar:GetBottom() then
                    tBottom = math.min(tBottom, row.miniBar:GetBottom())
                end
                y, h = (tTop - rowTop) + PAD, (tTop - tBottom) + 2 * PAD
            end
            if rowLeft and row.box:GetRight() then x = row.box:GetRight() - rowLeft + 2 end
            l:ClearAllPoints(); r:ClearAllPoints(); m:ClearAllPoints()
            l:SetPoint("TOPLEFT", row, "TOPLEFT", x, y)
            r:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, y)
            m:SetPoint("TOPLEFT", l, "TOPRIGHT")
            m:SetPoint("TOPRIGHT", r, "TOPLEFT")
            for _, t in ipairs(parts) do t:SetHeight(h); t:Show() end
        end
        function row.hover:Hide() for _, t in ipairs(parts) do t:Hide() end end
        row.hover:Hide()
    end
    row:SetScript("OnEnter", function(self)
        self.hover:Show()
        if self.depLocked then FGT.ShowStepLockTip(self); return end
        if not self.isDone and not self.autoEntry then
            self.box:SetBackdropBorderColor(1, 1, 1, 1)
        end
        if self.autoEntry then
            local _, list = BestOfClass(self.autoEntry.autoClass)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(self.autoEntry.text, C.TITLE[1], C.TITLE[2], C.TITLE[3])
            if #list == 0 then
                GameTooltip:AddLine("Log into a character of this class to track their level.",
                    C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
            else
                for _, c in ipairs(list) do
                    GameTooltip:AddDoubleLine(FGT.CharacterFullName(c) .. ((c.realm ~= "" and not FGT.isForever) and (" - " .. c.realm) or ""),
                        string.format("%.1f", PreciseLevel(c)), 0.9, 0.9, 0.9, 1, 0.82, 0)
                end
                GameTooltip:AddLine("Updates automatically as you level.", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
            end
            GameTooltip:Show()
        elseif self.ruleEntry then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("Tracked automatically", C.TITLE[1], C.TITLE[2], C.TITLE[3])
            local now = RuleReadout(self.ruleEntry)
            if now then
                GameTooltip:AddDoubleLine("Right now", now, C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], 1, 0.82, 0)
            end
            if self.isDone then FGT.AddStepWhoTip(self.ruleEntry) end
            -- (a click on a finished step unchecks it)
            GameTooltip:AddLine(self.isDone and "Click to uncheck." or "Click to check off manually.", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
            if self.itemId then
                GameTooltip:AddLine("Right-click: Wowhead",
                    C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
            elseif self.questId then
                GameTooltip:AddLine("Right-click: quest on Wowhead", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
            end
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
        self.hover:Hide()
        if not self.isDone then
            self.box:SetBackdropBorderColor(C.BOX_RING[1], C.BOX_RING[2], C.BOX_RING[3], 1)
        end
    end)
    -- a step row and its progress bar segment light each other (progress bar redesign)
    if not view then
        row:HookScript("OnEnter", function(self) if self.segStep then FGT.LightSegment(self.segStep) end end)
        row:HookScript("OnLeave", function(self) if self.segStep then FGT.LightSegment(nil) end end)
    end

    -- The game's own gold checkmark, so a checked step looks exactly
    -- like a ticked Blizzard checkbox.
    row.check = row.box:CreateTexture(nil, "OVERLAY")
    row.check:SetTexture(FGT.Icon("check"))
    row.check:SetSize(15, 15)
    row.check:SetPoint("CENTER", 0, 0)
    row.check:Hide()

    row.num = NewFontString(row, 11, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    -- numbers right-aligned in a fixed column, so "10." lines up with "9."
    -- (rows without a number keep their old, tighter spacing), and set a
    -- touch lower so the first line of text centers on the checkbox (Karl)
    row.num:SetPoint("TOPLEFT", row.box, "TOPRIGHT", 8, -2)
    row.num:SetJustifyH("RIGHT")
    hooksecurefunc(row.num, "SetText", function(self, t)
        self:SetWidth((t and t ~= "") and 18 or 0.1)
    end)

    -- Optional per-step icon (used by "Level Every Class to 60").
    row.icon = NewIcon(row, 20)
    row.icon:SetPoint("TOPLEFT", row.box, "TOPRIGHT", 8, 2)
    row.icon:Hide()
    -- hovering the icon shows the item's tooltip (Karl); clicks pass on to
    -- the row, so the icon still ticks the step like before
    row.icon:EnableMouse(true)
    row.icon:SetScript("OnEnter", function()
        local enter = row:GetScript("OnEnter")
        if enter then enter(row) end -- the row's hover highlight
        if row.itemId then FGT.ShowItemTip(row.icon, row.itemId, row.ruleEntry, row.itemNames and row.itemNames[1]) end
    end)
    row.icon:SetScript("OnLeave", function()
        GameTooltip:Hide()
        local leave = row:GetScript("OnLeave")
        if leave and not row:IsMouseOver() then leave(row) end
    end)
    row.icon:SetScript("OnMouseUp", function(_, button)
        if row:IsMouseOver() then row:Click(button) end
    end)

    row.text = NewFontString(row, 12, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
    FGT.RegisterFont(row.text, "body", 12, "", FGT.STEP_LINE_HEIGHT)
    FGT.Shimmer(row.text) -- goal links in the step shine
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(true)

    -- Level-tracked rows: a level readout on the right and a thin bar
    -- under the text that fills as the character levels.
    row.levelText = NewFontString(row, 11, "", C.INK2[1], C.INK2[2], C.INK2[3])
    row.levelText:SetPoint("TOPRIGHT", row, "TOPRIGHT", -4, -4)
    row.levelText:SetJustifyH("RIGHT")
    row.levelText:Hide()
    row.miniBar = NewBar(row, 5)
    FGT.Bars.Glass(row.miniBar) -- translucent track like the goal page's bar (Karl, 2026-10-31)
    -- Quiet: the track should hardly draw the eye, only the fill does (Karl). A whisper of shade and
    -- a barely-there hairline.
    row.miniBar:SetBackdropColor(0, 0, 0, 0.14)
    row.miniBar:SetBackdropBorderColor(1.00, 0.85, 0.55, 0.09)
    row.miniBar.label:Hide()
    row.miniBar:Hide()
    -- (pooled rows get reused across goals and steps: FGT.MiniProgress jumps when a row starts
    -- showing a different step and glides when the same step's count moves)

    -- Set pieces with a materials list: a +/- fold toggle in the
    -- checkbox's spot and a "1 / 3" count on the right. Materials get a
    -- faint guide line on their left so they read as part of the piece.
    row.toggle = NewFontString(row, 12, "", C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
    row.toggle:SetPoint("TOPLEFT", row, "TOPLEFT", 20, -3)
    row.toggle:SetWidth(12)
    row.toggle:SetJustifyH("CENTER")
    row.toggle:Hide()
    row.count = NewFontString(row, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    row.count:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, -4)
    row.count:SetJustifyH("RIGHT")
    row.count:Hide()
    -- green check that replaces the count once every material is done
    row.doneCheck = row:CreateTexture(nil, "OVERLAY")
    row.doneCheck:SetTexture(FGT.Icon("check-white"))
    row.doneCheck:SetSize(13, 13)
    row.doneCheck:SetPoint("TOPRIGHT", row, "TOPRIGHT", -5, 0)
    row.doneCheck:SetDesaturated(true)
    row.doneCheck:SetVertexColor(C.DONE[1], C.DONE[2], C.DONE[3])
    row.doneCheck:Hide()
    row.guide = Flat(row, C.GOLD2[1], C.GOLD2[2], C.GOLD2[3], 0.22)
    row.guide:SetWidth(1)
    row.guide:Hide()

    -- Places the text after the number, or after the icon when the step
    -- has one (the number is hidden then; the icon says it all).
    function row:SetStepIcon(spec)
        -- every render starts as a plain manual row
        self.autoEntry = nil
        self.ruleEntry = nil
        self.itemId, self.questId = nil, nil -- what the row links to (FGT.SetStepLinks)
        self.pieceKey = nil
        self.levelText:Hide()
        self.miniBar:Hide()
        self.toggle:Hide()
        self.count:Hide()
        self.doneCheck:Hide()
        self.guide:Hide()
        self.box:Show()
        self.icon:ClearAllPoints()
        self.icon:SetPoint("TOPLEFT", self.box, "TOPRIGHT", 8, 2)
        self.text:ClearAllPoints()
        if spec then
            self.icon:SetIcon(spec, FGT.stepRim or C.GOLD2)
            self.icon:Show()
            self.num:Hide()
            self.text:SetPoint("LEFT", self.icon, "RIGHT", 8, 0)
        else
            self.icon:Hide()
            self.num:Show()
            self.text:SetPoint("TOPLEFT", self.num, "TOPRIGHT", 4, 1)
        end
        -- stops 22 short of the row's edge, so a long line (and a "Show on map" link) keeps clear of the scroll bar
        self.text:SetPoint("RIGHT", self, "RIGHT", -22, 0)
    end
    row:SetStepIcon(nil)

    stepRowPool[index] = row
    return row
end

local function ToggleStep(goalId, index, view)
    if FGT.overLink then return end -- the click was on a goal link in the step
    if FGT.StepLocked(FGT.GoalById(goalId), index) then return end
    local nowDone = not IsStepDone(goalId, index)
    SetStepDone(goalId, index, nowDone)
    -- A shared step (riding, reaching 60 for the racial mounts) is the
    -- same in every part, so ticking it by hand ticks it everywhere.
    local goal = FGT.GoalById(goalId)
    local si, pi = tostring(index):match("^(%d+)_(%d+)_piece$")
    local piece = goal and goal.sections and si and goal.sections[tonumber(si)]
        and goal.sections[tonumber(si)].pieces[tonumber(pi)]
    if piece and piece.shared then
        for s2, sec in ipairs(goal.sections) do
            for p2, other in ipairs(sec.pieces) do
                if other.shared == piece.shared then SetStepDone(goalId, PieceKey(s2, p2), nowDone) end
            end
        end
    end
    FGT.justTicked = nowDone and (goalId .. "|" .. index) or nil
    if view then
        FGT.CheckGoalCompletions()
        if selectedId then SelectGoal(selectedId, true) end
        if FGT.RefreshOverall then FGT.RefreshOverall() end
        if FGT.RefreshPopout then FGT.RefreshPopout() end
    else
        SelectGoal(goalId, true)
    end
end

-- A click on a locked step (ordinary steps and group pieces alike): Shift-click removes the lock for
-- the session without ticking (Karl, 2026-10-24); a plain click jiggles the lock and explains it.
-- Returns true when the step was locked, so the caller does not tick it.
function FGT.LockedStepClick(row, goal, key, view)
    if not FGT.StepLocked(goal, key) then return false end
    if IsShiftKeyDown() then
        FGT.UnlockStep(goal, key)
        if view then
            if selectedId then SelectGoal(selectedId, true) end
            if FGT.RefreshPopout then FGT.RefreshPopout() end
        else
            SelectGoal(goal.id, true)
        end
        return true
    end
    FGT.PlayLockMotion(row, "jiggle")
    FGT.ShowStepLockTip(row)
    FGT.lockTried[goal.id .. "|" .. tostring(key)] = true -- (so the next tooltip carries the hint)
    return true
end

-- Shared checked/unchecked visual state for any pooled checkbox row
-- (flat steps, Tier 3 pieces, and Tier 3 materials all use this).
local function StyleCheckRow(row, done)
    row.isDone = done and true or false
    if done then
        row.check:Show()
        -- a lighter fill, so the gold check stands out from its box (Karl)
        row.box:SetBackdropColor(C.BOX_DONE_BG[1], C.BOX_DONE_BG[2], C.BOX_DONE_BG[3], 0.45)
        row.box:SetBackdropBorderColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3], 1)
        row.text:SetTextColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        row.num:SetTextColor(C.GOLD2[1], C.GOLD2[2], C.GOLD2[3])
        -- links keep their own color, so fade them too: halfway to the
        -- dimmed text, a hint of the item's quality left (Karl)
        local text = row.text:GetText()
        if type(text) == "string" and text:find("|H", 1, true) then
            -- the icons in front of links (quest "!", goal chain) grey too
            for _, pair in ipairs(FGT.LINK_ICONS or FGT.EMPTY) do
                local plain, dim = pair[1], pair[2]
                local s, e = text:find(plain, 1, true)
                while s do
                    text = text:sub(1, s - 1) .. dim .. text:sub(e + 1)
                    s, e = text:find(plain, s + #dim, true)
                end
            end
            row.text:SetText((text:gsub("|cff(%x%x)(%x%x)(%x%x)", function(r, g, b)
                local function mix(x, s) return math.floor((tonumber(x, 16) / 255 * 0.45 + s * 0.55) * 255 + 0.5) end
                return string.format("|cff%02x%02x%02x", mix(r, C.SUBTEXT[1]), mix(g, C.SUBTEXT[2]), mix(b, C.SUBTEXT[3]))
            end)))
        end
    else
        row.check:Hide()
        row.box:SetBackdropColor(0, 0, 0, 1)
        row.box:SetBackdropBorderColor(C.BOX_RING[1], C.BOX_RING[2], C.BOX_RING[3], 1)
        row.text:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3])
        row.num:SetTextColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    end
    -- a finished step's item icon steps back: grey and faded
    if row.icon and row.icon.tex then
        row.icon.tex:SetDesaturated(done and true or false)
        row.icon:SetAlpha(done and 0.5 or 1)
        local c = done and { 0.42, 0.42, 0.42 } or row.icon.rim or C.GOLD2
        row.icon:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    end
end

-- Re-anchors a pooled row's checkbox at the given left indent, so the
-- same row pool can render top-level steps, Tier 3 pieces (indented),
-- and Tier 3 materials (indented further) without separate pools.
FGT.ENCHANT_INDENT = 14 -- how far a Gear Planner enchant row's checkbox steps in under its item
local function SetRowIndent(row, indent)
    row.box:ClearAllPoints()
    row.box:SetPoint("TOPLEFT", indent, -2)
end

-- ============================================================
-- Tier 3 collapsible class headers
-- ============================================================
local headerRowPool = {}
FGT.sectionOpen = {} -- "goalId_section" -> true (opened) / false (closed by you); nil = default
-- Default: a goal with just one chosen part (one mount, one class's set)
-- shows it open; with several, they start closed.
function FGT.SectionIsOpen(goal, si)
    local v = FGT.sectionOpen[goal.id .. "_" .. si]
    if v == nil then return FGT.SelectedPartCount(goal) == 1 end
    return v
end
FGT.pieceExpanded = {} -- "goalId_section_piece" -> true while its materials are shown

local function GetHeaderRow(index, view)
    local headerRowPool = view and view.headers or headerRowPool
    local stepsContainer = view and view.content or stepsContainer
    local row = headerRowPool[index]
    if row then return row end

    row = CreateFrame("Button", nil, stepsContainer, "BackdropTemplate")
    row.popoutView = view
    row.twin = { [STYLE.rowSel] = STYLE.fOpen } -- softer blue when open (Forever goals)
    row:SetPoint("LEFT", stepsContainer, "LEFT", 0, 0)
    row:SetPoint("RIGHT", stepsContainer, "RIGHT", 0, 0)
    row:SetHeight(30)
    Etch(row, STYLE.row, 10)

    -- Keep the vertical shading, easing to half transparency at the right.
    row.groupFade = {}
    for i = 1, 64 do
        local tex = row:CreateTexture(nil, "BACKGROUND", nil, -7)
        tex:SetTexture(SOLID)
        row.groupFade[i] = tex
    end
    row:SetScript("OnSizeChanged", function(self, width, height)
        local span = math.max(1, width - 4)
        for i, tex in ipairs(self.groupFade) do
            tex:ClearAllPoints()
            tex:SetPoint("TOPLEFT", self, "TOPLEFT", 2 + span * (i - 1) / 64, -2)
            tex:SetSize(span / 64, math.max(1, height - 4))
        end
    end)
    row:SetEtch(STYLE.row)

    row.arrow = NewFontString(row, 10, "", C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
    row.arrow:SetPoint("LEFT", 6, 0)
    row.arrow:SetWidth(10)
    row.arrow:SetJustifyH("CENTER")

    -- class / mount icon for the section
    row.icon = NewIcon(row, 20)
    row.icon:SetPoint("LEFT", row.arrow, "RIGHT", 6, 0)

    row.name = NewFontString(row, 12, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
    row.name:SetShadowColor(0, 0, 0, 1)
    row.name:SetShadowOffset(1, -1)
    row.name:SetPoint("RIGHT", row, "RIGHT", -60, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    row.count = NewFontString(row, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    row.count:SetPoint("RIGHT", -8, 0)

    -- Finished sections: a faint green wash from the right, the gold
    -- celebration layers, and a green check in place of the count (the
    -- game's checkmark, recolored).
    FGT.AddCelebrationFX(row, 2, 26)
    row.doneCheck = row:CreateTexture(nil, "OVERLAY")
    row.doneCheck:SetTexture(FGT.Icon("check-white"))
    row.doneCheck:SetSize(14, 14)
    row.doneCheck:SetPoint("RIGHT", -5, 1)
    row.doneCheck:SetDesaturated(true)
    row.doneCheck:SetVertexColor(C.DONE[1], C.DONE[2], C.DONE[3])
    row.doneCheck:Hide()
    -- the Library's finished look (Karl, 2026-11-03): the green check over a faded icon
    row.iconCheck = row.icon:CreateTexture(nil, "OVERLAY", nil, 7)
    row.iconCheck:SetTexture(FGT.Icon("check-white"))
    row.iconCheck:SetSize(18, 18)
    row.iconCheck:SetPoint("CENTER", row.icon, "CENTER", 0, 0)
    row.iconCheck:SetVertexColor(C.DONE[1], C.DONE[2], C.DONE[3])
    row.iconCheck:Hide()

    -- Expanded headers wear the "selected" gold look; collapsed ones are
    -- plain tiles that lighten on hover. Finished ones sit back quietly on
    -- the Library's dark finished surface, until hovered or opened.
    function row:ApplyState(hovered)
        local countColor = self.expanded
            and (self.foreverNew and C.FOREVER_LIGHT or C.SELECTED_EYEBROW)
            or C.SUBTEXT
        self.count:SetTextColor(countColor[1], countColor[2], countColor[3])
        local quiet = self.complete and not hovered and not self.expanded
        self.icon.tex:SetAlpha(quiet and 0.35 or 1)
        self.icon.tex:SetDesaturated(quiet)
        self.iconCheck:SetShown(self.complete and true or false)
        if self.complete and self.doneGlow then self.doneGlow:Hide() end -- no green wash: the check says it
        -- the gold rim goes grey too (same brightness, no color)
        local rim = self.foreverNew and C.FOREVER or C.GOLD2
        if quiet then
            local g = rim[1] * 0.3 + rim[2] * 0.59 + rim[3] * 0.11
            self.icon:SetBackdropBorderColor(g, g, g, 1)
        else
            self.icon:SetBackdropBorderColor(rim[1], rim[2], rim[3], 1)
        end
        self.arrow:SetAlpha(quiet and 0.6 or 1)
        if self.expanded then
            self:SetEtch(STYLE.rowSel)
            self.name:SetTextColor(1, 1, 1)
        else
            self:SetEtch(hovered and STYLE.rowHover or (quiet and STYLE.doneCard) or STYLE.row)
            if hovered then
                self.name:SetTextColor(1, 1, 1)
            elseif quiet then
                self.name:SetTextColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
            else
                self.name:SetTextColor(C.INK2[1], C.INK2[2], C.INK2[3])
            end
        end
        self.name:SetAlpha(quiet and 0.65 or 1)
    end
    row:SetScript("OnEnter", function(self) self:ApplyState(true) end)
    row:SetScript("OnLeave", function(self) self:ApplyState(false) end)

    headerRowPool[index] = row
    return row
end

-- RefreshSteps is forward-declared above the guide animation callbacks.

-- Renders a Tier 3 goal: one collapsible header per class, and (when
-- expanded) its 8 pieces, each with its own indented materials checklist.
-- Only jump back to the top when a different goal is opened; ticking a
-- step or expanding a section keeps your place in the list.
local lastRenderedGoal = nil
local function ResetScrollIfNewGoal(goal, view)
    if view then
        if view.goalId ~= goal.id then
            view.scroll.scroll:SetVerticalScroll(0)
            view.goalId = goal.id
        end
        return
    end
    if goal.id ~= lastRenderedGoal then
        if FGT.StopGuideScroll then FGT.StopGuideScroll() end -- a tips glide belongs to the goal you left
        stepsScrollObj.scroll:SetVerticalScroll(0)
        lastRenderedGoal = goal.id
    end
end

-- Tips: advice with no checkbox (goal.tips), listed under the steps.
-- Lives on FGT to stay clear of the main chunk's local limit.
-- Tips fold open and closed under a "+ Tips (3)" header; closed by
-- default, remembered per goal until /reload.
FGT.tipsOpen = {}
-- /goals tipsdebug: records 2 s from the next Tips click, printing only the
-- frames where something changed
function FGT.RecordTips()
    local T, S = FGT.tipsUI, FGT.detailStepsScroll
    local rec, t = {}, 0
    local f = FGT.tipsDebugFrame or CreateFrame("Frame")
    FGT.tipsDebugFrame = f
    f:SetScript("OnUpdate", function(_, dt)
        t = t + dt
        local sc = S.scroll
        local top = T.btn:GetTop() and sc:GetBottom() and math.floor(T.btn:GetTop() - sc:GetBottom()) or -1
        rec[#rec + 1] = string.format("%.2f row %s a%.2f y%d line a%.2f hdr a%.2f cnt a%.2f shade %s%.2f scroll %d/%d",
            t, T.btn:IsShown() and "on" or "OFF", T.btn:GetAlpha(), top, T.line:GetAlpha(), T.header:GetAlpha(), T.count:GetAlpha(),
            S.fadeBottom:IsShown() and "" or "hidden ", S.fadeBottom:GetAlpha(), sc:GetVerticalScroll(), sc:GetVerticalScrollRange())
        if t >= 2 then
            f:SetScript("OnUpdate", nil)
            -- saved, not printed (too long for chat): /reload writes it to
            -- SavedVariables, where Claude can read it
            local kept, last = {}, nil
            for _, line in ipairs(rec) do
                local key = line:gsub("^%S+ ", "")
                if key ~= last then kept[#kept + 1] = line end
                last = key
            end
            ForeverGoalTrackerDB.tipsDebug = kept
            print(TAG .. "tips recording saved (" .. #kept .. " changes). Type /reload, then tell Claude.")
        end
    end)
end
-- Opening or closing the tips redraws only the tips, not the whole goal
-- page (a full redraw repaints every step, link and bar, which flickered).
function FGT.RedrawTips()
    local T = FGT.tipsUI
    local goal = T and T.startY and FGT.GoalById(T.goalId)
    if not goal then return end
    if not FGT.guideLayout then SelectGoal(goal.id, true) return end -- (no page laid out yet: draw it all)
    FGT.FinishGuideHeight(FGT.LayoutTips(goal, T.startY, T.width))
    FGT.UpdateDetailViewport()
end
function FGT.LayoutTips(goal, yOffset, width)
    local T = FGT.tipsUI
    if not T then
        T = { rows = {} }
        T.line = FGT.NewEmbossLine(stepsContainer) -- above the tips
        T.btn = CreateFrame("Button", nil, stepsContainer)
        T.arrow = NewFontString(T.btn, 12, "", C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
        T.arrow:SetPoint("LEFT", T.btn, "LEFT", 0, 0)
        T.header = NewTitleString(T.btn, 12)
        T.header:SetPoint("LEFT", T.btn, "LEFT", 14, 0)
        T.count = NewFontString(T.btn, 11, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        T.count:SetPoint("LEFT", T.header, "RIGHT", 6, 0)
        T.btn:SetScript("OnEnter", function() T.header:SetTextColor(1, 1, 1) end)
        T.btn:SetScript("OnLeave", function() T.header:SetTextColor(C.TITLE[1], C.TITLE[2], C.TITLE[3]) end)
        T.btn:SetScript("OnClick", function()
            if FGT.tipsDebugArmed then FGT.tipsDebugArmed = nil; FGT.RecordTips() end
            local id = T.goalId
            local opening = not FGT.tipsOpen[id]
            if opening then
                -- remember where you were, then glide down to the tips as
                -- they fade in (Karl)
                T.returnTo = { id = id, at = FGT.GuideScrollPosition() }
                FGT.tipsOpen[id] = true
                stepsScrollObj.holdShade, FGT.detailViewport.holdShade = true, true
                FGT.RedrawTips()
                FGT.FadeTips(0)
                C_Timer.After(0.05, function()
                    FGT.ScrollGuideTo(nil, function() FGT.FadeTips(1) end, function(p) FGT.FadeTips(p) end)
                end)
            else
                -- glide back up first (to where you were, or up by the tips'
                -- height), then fold them away, so the list never snaps
                FGT.SetPlusMinus(T.arrow, false) -- the icon answers the click at once
                local back = T.returnTo and T.returnTo.id == id and T.returnTo.at
                local here = FGT.GuideScrollPosition()
                local target = back or math.max(0, here - (T.openHeight or 0))
                T.returnTo = nil
                -- the tips fade out as the guide glides back up. The shade
                -- stays off on the way: easing in over the Tips row and out
                -- again at the end read as a flash (Karl); it settles once
                -- the tips have folded away.
                stepsScrollObj.holdShade, FGT.detailViewport.holdShade = true, true
                FGT.ScrollGuideTo(math.min(target, here), function()
                    FGT.tipsOpen[id] = nil
                    FGT.FadeTips(1) -- (hidden by the redraw; ready for next time)
                    -- (only redraw if you're still on that goal)
                    if T.goalId == id then
                        -- keep the shade held through the fold: for a frame the
                        -- game still reports the longer list, which eased the
                        -- shade (and the step dimming) in, then out (Karl). Once
                        -- the new length has settled, ease to where it belongs.
                        stepsScrollObj.holdShade, FGT.detailViewport.holdShade = true, true
                        FGT.RedrawTips()
                        C_Timer.After(0.05, function()
                            stepsScrollObj.holdShade, FGT.detailViewport.holdShade = nil, nil
                            stepsScrollObj.easeShade, FGT.detailViewport.easeShade = true, true
                            stepsScrollObj:Update()
                            FGT.detailViewport:Update()
                        end)
                    end
                end, function(p) FGT.FadeTips(1 - p) end)
            end
        end)
        FGT.tipsUI = T
    end
    local tips = goal.tips or {}
    local open = FGT.tipsOpen[goal.id]
    T.startY, T.width = yOffset, width -- for FGT.RedrawTips
    function FGT.FadeTips(a)
        FGT.tipsFading = a < 1 or nil -- the step edge-fade leaves them alone meanwhile
        for _, row in ipairs(T.rows) do row:SetAlpha(a); row.dot:SetAlpha(a) end
    end
    T.goalId = goal.id
    for i = (open and #tips or 0) + 1, #T.rows do
        T.rows[i]:Hide()
        T.rows[i].dot:Hide()
    end
    if #tips == 0 then
        T.line:Hide()
        T.btn:Hide()
        return yOffset
    end

    yOffset = yOffset + 8
    T.line:ClearAllPoints()
    T.line:SetPoint("TOPLEFT", stepsContainer, "TOPLEFT", 0, -yOffset)
    FGT.PlaceGuideEntry(T.line, "tips:line", yOffset)
    -- same right end as the divider above the steps, so both fade alike
    T.line:SetPoint("RIGHT", FGT.stepsDivider, "RIGHT", 0, 0)
    T.line:Show()
    yOffset = yOffset + 9
    T.header:SetText("Hints")
    FGT.SetPlusMinus(T.arrow, open)
    -- the count stays put either way: changing it on a click read as a flash (Karl)
    T.count:SetText("(" .. #tips .. ")")
    T.count:SetAlpha(1)
    local hh = (T.header:GetStringHeight() or 12) + 6
    T.btn:ClearAllPoints()
    T.btn:SetPoint("TOPLEFT", stepsContainer, "TOPLEFT", 0, -yOffset)
    FGT.PlaceGuideEntry(T.btn, "tips:button", yOffset)
    T.btn:SetSize(math.ceil(T.header:GetStringWidth() + T.count:GetStringWidth()) + 40, hh)
    T.btn:Show()
    yOffset = yOffset + hh + (open and 8 or 4)
    if not open then return yOffset end
    local tipsStart = yOffset - 4 -- where the closed list would end

    for i, tip in ipairs(tips) do
        local row = T.rows[i]
        if not row then
            row = NewFontString(stepsContainer, 12, "", C.INK2[1], C.INK2[2], C.INK2[3])
            FGT.Shimmer(row) -- goal links in the tip shine
            row:SetWordWrap(true)
            row:SetShadowColor(0, 0, 0, 1)
            row:SetShadowOffset(1, -1)
            -- small gold diamond as the bullet
            row.dot = Flat(stepsContainer, C.GOLD2[1], C.GOLD2[2], C.GOLD2[3], 0.9)
            row.dot:SetSize(4, 4)
            row.dot:SetRotation(math.rad(45))
            T.rows[i] = row
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", stepsContainer, "TOPLEFT", 14, -yOffset)
        FGT.PlaceGuideEntry(row, "tips:" .. i, yOffset, nil, 14)
        row:SetWidth(math.max(50, width - 18))
        row:SetText(FGT.LinkText(tip))
        row:Show()
        row.dot:ClearAllPoints()
        row.dot:SetPoint("TOPLEFT", stepsContainer, "TOPLEFT", 3, -yOffset - 5)
        FGT.PlaceGuideEntry(row.dot, "tips:dot:" .. i, yOffset + 5, nil, 3)
        row.dot:Show()
        yOffset = yOffset + (row:GetStringHeight() or 14) + 8
    end
    T.openHeight = yOffset - tipsStart -- what closing them takes away
    return yOffset
end

-- A standalone set needs no repeated outer heading; each recipe still expands.
function FGT.FlatItemCollection(goal)
    if goal.group or not (goal.category == "Item Set" or goal.armorClass) or not goal.sections or #goal.sections ~= 1 then return false end
    return true
end

local function RefreshTierSections(goal, view)
    local stepsContainer = view and view.content or stepsContainer
    local stepRowPool = view and view.rows or stepRowPool
    local headerRowPool = view and view.headers or headerRowPool
    ResetScrollIfNewGoal(goal, view)
    local width = stepsContainer:GetWidth()
    local yOffset = 0
    local rowIndex = 0
    local headerIndex = 0
    local simple = FGT.FlatItemCollection(goal)

    for si, section in ipairs(goal.sections) do
        if FGT.ShowStepSection(goal, si, section, view) then
        headerIndex = headerIndex + 1
        if not simple and not (view and view.singleSection == si) then
        local header = GetHeaderRow(headerIndex, view)
        header:SetParent(stepsContainer)
        header:ClearAllPoints()
        header:SetPoint("TOPLEFT", stepsContainer, "TOPLEFT", 0, -yOffset)
        header:SetPoint("RIGHT", stepsContainer, "RIGHT", 0, 0)

        local openKey = goal.id .. "_" .. si
        local expanded = FGT.SectionIsOpen(goal, si)
        FGT.SetPlusMinus(header.arrow, expanded)
        -- a part that's new in Forever (the Skyborne mount): blue look + NEW
        local partNew = FGT.ApplyPartLook(header, section, goal)
        header.name:SetText(partNew and (section.name .. "   " .. FGT.NewTag(partNew)) or section.name)
        header.icon:SetIcon(section.icon or goal.icon, header.foreverNew and C.FOREVER or C.GOLD2)
        if view then
            header.icon:Hide()
            header.name:ClearAllPoints()
            header.name:SetPoint("LEFT", header.arrow, "RIGHT", 8, 0)
            header.name:SetPoint("RIGHT", header, "RIGHT", -60, 0)
        end
        header.expanded = expanded and true or false

        local sd, st = SectionProgress(goal, si, section)
        header.complete = st > 0 and sd == st
        FGT.PlaceGuideEntry(header, "section:" .. si, yOffset, header.complete, nil, view)
        header.count:SetText(sd .. " / " .. st)
        header.count:SetShown(not header.complete)
        -- the check sits on the icon; the pop-out's headers have no icon, so it stays at the end there
        header.doneCheck:SetShown(header.complete and not header.icon:IsShown())
        header.doneGlow:Hide()
        header:ApplyState(header:IsMouseOver())
        -- An open group that finishes just now folds itself closed once
        -- its celebration has played, so its quiet finished look shows.
        local justDone = header.complete and FGT.doneSeen[openKey] == false and not FGT.quietCelebrate
            and (view or not (FGT.Popout and FGT.Popout.open and FGT.Popout.goalId == goal.id))
        FGT.CheckCelebration(header, openKey, header.complete, FGT.CelebrateRow)
        if justDone and expanded and not FGT.Setting("hideCompletedSteps") then
            C_Timer.After(1.4, function()
                if FGT.SectionIsOpen(goal, si) and (view and view.goalId == goal.id or not view and selectedId == goal.id) then
                    FGT.sectionOpen[openKey] = false
                    FGT.RefreshStepView(goal, view)
                end
            end)
        end

        header:SetScript("OnClick", function()
            FGT.sectionOpen[openKey] = not FGT.SectionIsOpen(goal, si)
            FGT.RefreshStepView(goal, view)
        end)
        header:Show()
        yOffset = yOffset + header:GetHeight() + 4
        elseif headerRowPool[headerIndex] then headerRowPool[headerIndex]:Hide() end

        if simple or FGT.SectionIsOpen(goal, si) then
            for pi, piece in ipairs(section.pieces) do
                local md, mt = FGT.PieceProgress(goal.id, si, pi, piece)
                if not FGT.PieceSkipped(piece) and not FGT.HideGuideEntry("piece:" .. si .. ":" .. pi, md == mt, view) then -- (closes after the materials)
                rowIndex = rowIndex + 1
                local row = GetStepRow(rowIndex, view)
                row:SetParent(stepsContainer)
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", stepsContainer, "TOPLEFT", 0, -yOffset)
                row:SetPoint("RIGHT", stepsContainer, "RIGHT", 0, 0)
                local indent = (simple or view and view.singleSection) and 2 or 18
                SetRowIndent(row, indent)
                row:SetStepIcon(not view and piece.icon or nil) -- compact pop-out keeps one header icon
                -- A piece the game can check (level, reputation, skill, quest) is locked until met, like an
                -- ordinary step, and now shows it: the lock used to be enforced on click but hidden here,
                -- so the click did nothing (Karl, 2026-10-26, Epic Racial Mounts). Pieces with materials
                -- have no checkbox and are never locked.
                if #piece.materials > 0 then FGT.ClearStepLock(row) else FGT.StyleStepLock(row, goal, PieceKey(si, pi)) end
                FGT.SetStepLinks(row, piece.auto, piece)

                -- Pieces with materials fold open individually (closed by
                -- default) and show how many of their materials are done.
                local hasMats = #piece.materials > 0
                local pieceKey = goal.id .. "_" .. si .. "_" .. pi
                local open = hasMats and FGT.pieceExpanded[pieceKey]

                row.num:SetText("")
                local pieceText = FGT.StepText(piece.text or piece.name)
                -- a finished piece met on another character names who (FGT.StepWhoLine)
                local who = md == mt and FGT.StepWhoLine(piece.auto)
                if who then pieceText = pieceText .. "\n|cff8f897c" .. who .. "|r" end
                row.text:SetText(FGT.MapLinkText and FGT.MapLinkText(pieceText, md == mt, hasMats, piece.mapZoom) or pieceText)
                FGT.LinkItemName(row) -- the piece's name as an item link
                -- Top-align wrapped labels and use one horizontal anchor: a RIGHT
                -- anchor would override SetWidth and let text run into the count.
                local textLeft = indent + (not view and piece.icon and 52 or 28)
                local textRight = 6
                if hasMats then
                    row.count:SetText(md .. " / " .. mt)
                    textRight = math.max(44, row.count:GetStringWidth() + 20)
                end
                row.text:ClearAllPoints()
                row.text:SetPoint("TOPLEFT", row, "TOPLEFT", textLeft, -2)
                row.text:SetWidth(math.max(1, width - textLeft - textRight))
                StyleCheckRow(row, md == mt)
                FGT.PlaceGuideEntry(row, "piece:" .. si .. ":" .. pi, yOffset, md == mt, nil, view)
                if not hasMats then FGT.MaybePopTick(row, goal.id, PieceKey(si, pi)) end

                if hasMats then
                    -- No checkbox: the piece is done when its materials are.
                    -- The +/- takes the checkbox's spot, like the class headers.
                    row.box:Hide()
                    row.toggle:ClearAllPoints()
                    row.toggle:SetPoint("TOPLEFT", row, "TOPLEFT", indent + 2, -3)
                    FGT.SetPlusMinus(row.toggle, open)
                    row.toggle:Show()
                    row.count:SetTextColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
                    row.count:SetShown(md < mt)
                    row.doneCheck:SetShown(md == mt)
                    FGT.CheckCelebration(row, pieceKey, md == mt, FGT.PopCheck)
                    row.pieceKey = pieceKey
                end

                local textHeight = row.text:GetStringHeight() or 14
                local rowHeight2 = math.max(22, textHeight + 8)
                row:SetHeight(rowHeight2)
                row:SetScript("OnClick", function(self, button)
                    if FGT.StepLinkClick(self, button) then return end
                    if self.pieceKey then
                        FGT.pieceExpanded[self.pieceKey] = not FGT.pieceExpanded[self.pieceKey]
                        FGT.RefreshStepView(goal, view)
                    elseif not FGT.LockedStepClick(self, goal, PieceKey(si, pi), view) then
                        ToggleStep(goal.id, PieceKey(si, pi), view) -- mount tasks: the row is the checkbox
                    end
                end)
                row:Show()
                yOffset = yOffset + rowHeight2 + (open and 2 or 4)

                if open then
                    for mi, materialText in ipairs(piece.materials) do
                        if not FGT.HideGuideEntry("material:" .. si .. ":" .. pi .. ":" .. mi, IsStepDone(goal.id, MaterialKey(si, pi, mi)), view) then
                        rowIndex = rowIndex + 1
                        local mrow = GetStepRow(rowIndex, view)
                        mrow:SetParent(stepsContainer)
                        mrow:ClearAllPoints()
                        mrow:SetPoint("TOPLEFT", stepsContainer, "TOPLEFT", 0, -yOffset)
                        mrow:SetPoint("RIGHT", stepsContainer, "RIGHT", 0, 0)
                        local materialIndent = (simple or view and view.singleSection) and 24 or 40
                        SetRowIndent(mrow, materialIndent)
                        mrow:SetStepIcon(nil)
                        FGT.ClearStepLock(mrow)

                        mrow.num:SetText("")
                        mrow.text:SetText(FGT.StepText(materialText))
                        mrow.text:SetWidth(math.max(50, width - materialIndent - 44))
                        StyleCheckRow(mrow, IsStepDone(goal.id, MaterialKey(si, pi, mi)))
                        FGT.PlaceGuideEntry(mrow, "material:" .. si .. ":" .. pi .. ":" .. mi, yOffset, mrow.isDone, nil, view)
                        FGT.MaybePopTick(mrow, goal.id, MaterialKey(si, pi, mi))
                        if not mrow.isDone then
                            mrow.text:SetTextColor(C.INK2[1], C.INK2[2], C.INK2[3])
                        end

                        local mTextHeight = mrow.text:GetStringHeight() or 14
                        local mRowHeight = math.max(20, mTextHeight + 4)
                        mrow:SetHeight(mRowHeight)
                        -- guide line under the piece's checkbox, joining its materials
                        mrow.guide:ClearAllPoints()
                        mrow.guide:SetPoint("TOPLEFT", mrow, "TOPLEFT", materialIndent - 14, (mi == 1) and 2 or 3)
                        mrow.guide:SetPoint("BOTTOMLEFT", mrow, "BOTTOMLEFT", materialIndent - 14, (mi == #piece.materials) and 8 or 0)
                        mrow.guide:Show()
                        mrow:SetScript("OnClick", function(self, button)
                            if FGT.StepLinkClick(self, button) then return end
                            ToggleStep(goal.id, MaterialKey(si, pi, mi), view)
                        end)
                        mrow:Show()
                        yOffset = yOffset + mRowHeight + 3
                        end
                    end
                    yOffset = yOffset + 4
                end
                end
            end
        end
        end
    end

    for i = headerIndex + 1, #headerRowPool do
        headerRowPool[i]:Hide()
    end
    for i = rowIndex + 1, #stepRowPool do
        stepRowPool[i]:Hide()
    end

    FGT.UpdateExpandAll(goal, view)
    FGT.LayoutStepControls(view)
    FGT.FinishStepView(goal, yOffset, width, view)
end

RefreshSteps = function(goal, view)
    local stepsContainer = view and view.content or stepsContainer
    local stepRowPool = view and view.rows or stepRowPool
    local headerRowPool = view and view.headers or headerRowPool
    FGT.BeginGuideLayout(goal, view)
    if not view then stepsHeader:SetText((goal.category == "Item Set" or goal.armorClass) and "Items to collect" or "Steps") end
    local filter = FGT.completedStepsBtn
    if not view then filter.text:SetText(FGT.Setting("hideCompletedSteps") and "Show completed" or "Hide completed")
    filter:SetSize(math.ceil(filter.text:GetStringWidth()) + 4, 16) end
    if not view then filter:Show() end
    if not view or view.focus then FGT.UpdateGearFocus(goal, view) end
    -- (a pooled row a gear set's Show menu dimmed comes back for whatever it shows next)
    for _, pooled in ipairs(stepRowPool) do if pooled.focusDim then FGT.DimStepRow(pooled, false) end end
    -- icon frames on this goal's steps: blue on Forever-new goals
    FGT.stepRim = FGT.ForeverWord(goal) and C.FOREVER or C.GOLD2
    FGT.stepQuality = goal.itemQuality -- item name color when the game doesn't know
    if goal.sections then
        RefreshTierSections(goal, view)
        FGT.EndGuideLayout(goal, view)
        return
    end

    ResetScrollIfNewGoal(goal, view)
    local width = stepsContainer:GetWidth()
    local yOffset = 0
    local shown = 0
    -- the gear set's Show menu: rows whose item comes from elsewhere dim (an enchant follows its item)
    local focus = goal.plannerOwner and FGT.gearFocus[goal.id] or nil
    local focusMatch = true
    for i, entry in ipairs(goal.steps) do
        local stepText = FGT.StepText(type(entry) == "table" and entry.text or entry)
        local stepIcon = not view and type(entry) == "table" and entry.icon or nil
        local row = GetStepRow(i, view)
        row.segStep = i -- (hovering the row rings its progress bar segment)
        if not PartSelected(goal, i) or FGT.PieceSkipped(entry) or not FGT.PartForMe(goal, i) then
            row:Hide() -- part of a group you haven't added, a step your race skips, or another class's row
        else
        shown = shown + 1
        local complete = IsAutoStep(entry) and AutoStepFraction(entry) >= 1 or
            (not IsAutoStep(entry) and IsStepDone(goal.id, i))
        if FGT.HideGuideEntry("step:" .. i, complete, view) then
            row:Hide()
        else
        row:SetParent(stepsContainer)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", stepsContainer, "TOPLEFT", 0, -yOffset)
        row:SetPoint("RIGHT", stepsContainer, "RIGHT", 0, 0)
        SetRowIndent(row, 2)

        -- a Gear Planner set names each step's slot (Head, Finger 1) in place of a number, in a
        -- wider column; the slot then needn't repeat in the step's text
        local slotLabel = FGT.GearStepSlot and FGT.GearStepSlot(goal, entry)
        -- its planned enchant tucks in under the item: the checkbox steps in, "Enchant" takes
        -- the slot's place in the slot names' own grey, and its text keeps the steps' column, so
        -- every step starts at one edge (Karl, 2026-12-03; the green label and Enchanting icon of
        -- 2026-11-23 crowded the green enchant link beside them)
        local enchantRow = slotLabel and type(entry) == "table" and entry.auto and entry.auto.enchant and true or false
        if enchantRow then
            SetRowIndent(row, 2 + FGT.ENCHANT_INDENT)
            slotLabel = "Enchant"
        end
        row.num:SetText(slotLabel or (shown .. "."))
        row.num:SetJustifyH(slotLabel and "LEFT" or "RIGHT")
        row.slotExtra = slotLabel and 54 or 0 -- 72 wide against a number's 18
        if slotLabel then
            row.num:SetWordWrap(false) -- "Main Hand" stays on one line
            -- (narrower by the checkbox's step in, so the text starts where the other steps' do)
            row.num:SetWidth(72 - (enchantRow and FGT.ENCHANT_INDENT or 0))
            if entry.slotSuffix and stepText:sub(-#entry.slotSuffix) == entry.slotSuffix then
                stepText = stepText:sub(1, -#entry.slotSuffix - 1)
            end
        end
        row:SetStepIcon(stepIcon)

        local rowHeight2
        if IsAutoStep(entry) then
            FGT.ClearStepLock(row)
            -- Level-tracked row: no manual checkbox, it reads the roster.
            row.autoEntry = entry
            local best = BestOfClass(entry.autoClass)
            local lvl = best and PreciseLevel(best) or 0
            local done = lvl >= MAX_LEVEL
            if best then
                row.text:SetText(stepText .. "  |cff8a8a8a" .. FGT.CharacterFullName(best) .. "|r")
                row.levelText:SetText(done and string.format("|cff9fe870Level %d / %d|r", MAX_LEVEL, MAX_LEVEL)
                    or string.format("Level %d / %d", math.floor(lvl), MAX_LEVEL))
            else
                row.text:SetText(stepText .. "  |cff6b6b6bnot seen yet|r")
                row.levelText:SetText("|cff6b6b6b-|r")
            end
            row.levelText:Show()
            StyleCheckRow(row, done)
            -- Read-only row: no checkbox, the class icon takes its spot
            -- and the level readout + bar show progress.
            row.box:Hide()
            row.icon:ClearAllPoints()
            row.icon:SetPoint("TOPLEFT", row, "TOPLEFT", 2, -2)
            if view then
                row.num:Hide()
                row.text:ClearAllPoints()
                row.text:SetPoint("TOPLEFT", row, "TOPLEFT", 2, -2)
            end
            row.text:SetWidth(math.max(50, width - (view and 4 or 32) - 70))
            if not best then row.text:SetTextColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3]) end

            row.miniBar:ClearAllPoints()
            row.miniBar:SetPoint("TOPLEFT", row.text, "BOTTOMLEFT", 0, -6)
            row.miniBar:SetPoint("RIGHT", row, "RIGHT", -4, 0)
            row.miniBar:Show()
            FGT.MiniProgress(row, goal.id .. ":" .. i .. ":level", math.floor(lvl * 100), MAX_LEVEL * 100)

            local textHeight = row.text:GetStringHeight() or 14
            rowHeight2 = math.max(34, textHeight + 20)
            row:SetHeight(rowHeight2)
            row:SetScript("OnClick", nil)
        else
            -- a gear set's item that another character holds: where it is, and whether it can be mailed
            local elsewhere = not IsStepDone(goal.id, i) and FGT.PlannerElsewhere and FGT.PlannerElsewhere(goal, entry)
            if elsewhere then stepText = stepText .. "\n|cff8f897c" .. elsewhere .. "|r" end
            -- and a profession its character lacks: an alert and "Needs Tailoring" after the step, the
            -- reason in its tooltip (to use the item, or to craft one that binds on pickup)
            local needs, why = nil, nil
            if FGT.PlannerNeeds then needs, why = FGT.PlannerNeeds(goal, entry, IsStepDone(goal.id, i)) end
            if needs then
                local key = goal.id .. "#" .. i
                FGT.needsTips[key] = { title = needs, lines = why }
                stepText = stepText .. "  |Hfgtneeds:" .. key .. "|h" .. FGT.ALERT_ICON .. "|cffff5a4a "
                    .. needs .. "|r|h"
            end
            -- a crafted item's recipe: where to learn or buy it, until the item is in hand
            if type(entry) == "table" and entry.recipe and not IsStepDone(goal.id, i) then
                stepText = stepText .. "\n|cff8f897c" .. FGT.StepText(entry.recipe) .. "|r"
            end
            -- a step that shows its goal's tally (Tallies.lua): "1,284 fish caught so far" under the step
            if type(entry) == "table" and entry.tally and FGT.TallyLine then
                stepText = stepText .. "\n|cff8f897c" .. FGT.TallyLine(goal) .. "|r"
            end
            -- a finished step met on another character names who (FGT.StepWhoLine)
            if IsStepDone(goal.id, i) and type(entry) == "table" and entry.auto then
                local who = FGT.StepWhoLine(entry.auto)
                if who then stepText = stepText .. "\n|cff8f897c" .. who .. "|r" end
            end
            row.text:SetText(FGT.MapLinkText and FGT.MapLinkText(stepText, IsStepDone(goal.id, i), nil, type(entry) == "table" and entry.mapZoom or nil,
                goal.plannerOwner ~= nil) or stepText)
            -- 22 more than the icon and number need, so a long line (and a "Show on map" link) stops short of the scroll bar
            row.text:SetWidth(math.max(50, width - (stepIcon and 58 or 46) - 22 - (row.slotExtra or 0)))
            -- item links first, so a finished step fades them too (Karl)
            FGT.SetStepLinks(row, type(entry) == "table" and entry.auto or nil, entry)

            StyleCheckRow(row, IsStepDone(goal.id, i))
            FGT.MaybePopTick(row, goal.id, i)
            FGT.StyleStepLock(row, goal, i)

            local textHeight = row.text:GetStringHeight() or 14
            -- Text is centered on the step's icon. Wrapped text is taller than the icon, so the
            -- checkbox (or lock) and icon move down by the difference and the first line starts at
            -- the row's top: it used to rise above the row, and on the first step out of the list.
            if stepIcon then
                local over = math.floor((textHeight - row.icon:GetHeight()) / 2 + 0.5)
                if over > 0 then
                    row.box:ClearAllPoints()
                    row.box:SetPoint("TOPLEFT", 2, -2 - over)
                end
            end
            -- (a step of two or more lines gets 4 more, so it stands apart from the next one, unless
            -- the next one is its own enchant, which stays close under it)
            local nextEntry = goal.steps and goal.steps[i + 1]
            local ownEnchant = type(nextEntry) == "table" and nextEntry.auto and nextEntry.auto.enchant
            rowHeight2 = math.max(stepIcon and 26 or 20, textHeight + ((textHeight > 20 and not ownEnchant) and 10 or 6))

            -- Steps with a detection rule: readout on the right, plus a
            -- bar for non-item counts (skill, gold, etc.). Item-collection
            -- progress now belongs in Materials instead of under the step.
            local rule = type(entry) == "table" and entry.auto or nil
            row.ruleEntry = rule
            if rule then
                local _, cur, max = RuleReadout(rule)
                if rule.rep and not cur then
                    -- reputation: the points into the standing the character is in, once the
                    -- climb has reached this step (progress bar redesign, 2026-10-26)
                    local f, _, val, size = FGT.RepProgress(rule, FGT.RepBase(goal, i))
                    if f > 0 and f < 1 then cur, max = val, size end
                end
                -- Only the long single climbs get a step bar (reputation, skills, gold), and only
                -- once they have started. Count ladders (kills, friends, ranks, emotes) leave it
                -- to the goal bar, so no empty strips (Karl, 2026-10-31).
                local climb = rule.rep or rule.skill or rule.money
                if cur and max and climb and cur > 0 and not entry.hideProgressBar
                    and not (rule.item and rule.count and rule.count > 1)
                    and not IsStepDone(goal.id, i) then
                    row.miniBar:ClearAllPoints()
                    row.miniBar:SetPoint("TOPLEFT", row.text, "BOTTOMLEFT", 0, -6)
                    row.miniBar:SetPoint("RIGHT", row, "RIGHT", -4, 0)
                    row.miniBar:Show()
                    FGT.MiniProgress(row, goal.id .. ":" .. i, cur, max)
                    rowHeight2 = rowHeight2 + 12
                end
            end
            row:SetHeight(rowHeight2)

            row:SetScript("OnClick", function(self, button)
                if FGT.StepLinkClick(self, button) then return end
                if FGT.LockedStepClick(self, goal, i, view) then return end
                ToggleStep(goal.id, i, view)
            end)
        end

        if focus and FGT.GearFocusMatch then
            local match = FGT.GearFocusMatch(goal, entry, focus, IsStepDone(goal.id, i))
            if match ~= nil then focusMatch = match end
            FGT.DimStepRow(row, not focusMatch, focusMatch)
        end
        row:Show()
        FGT.PlaceGuideEntry(row, "step:" .. i, yOffset, complete, nil, view)
        yOffset = yOffset + rowHeight2 + 6
        end
        end
    end

    -- hide unused pooled rows (both flat-step rows and any leftover
    -- Tier 3 header rows from a previous goal's hierarchical render)
    for i = #goal.steps + 1, #stepRowPool do
        stepRowPool[i]:Hide()
    end
    for i = 1, #headerRowPool do
        headerRowPool[i]:Hide()
    end

    FGT.UpdateExpandAll(goal, view)
    FGT.LayoutStepControls(view)
    FGT.FinishStepView(goal, yOffset, width, view)
    FGT.EndGuideLayout(goal, view)
end

function FGT.RefreshStepView(goal, view)
    if view then view.refresh() else RefreshSteps(goal) end
end

function FGT.FinishStepView(goal, height, width, view)
    if view then
        FGT.FinishGuideHeight(height, view)
    else
        if FGT.PopoutStepHeight then height = FGT.PopoutStepHeight(goal, height, width) end
        local tipsHeight = FGT.LayoutTips(goal, height, width)
        FGT.FinishGuideHeight(tipsHeight)
        if FGT.UpdatePopoutPlaceholder then FGT.UpdatePopoutPlaceholder(goal, height, width) end
    end
end

SelectGoal = function(id, skipListRefresh)
    local parent = FGT.armorCollections[id]
    if parent then
        for _, child in ipairs(parent.armorChildren) do
            if IsActive(child) then id = child.id break end
        end
    end
    if FGT.noteCard and FGT.noteCard.goal and FGT.noteCard.goal.id ~= id then FGT.CloseNoteCard(true) end
    local goal
    for _, g in ipairs(FGT.goals) do
        if g.id == id and not g.libraryOnly and IsActive(g) then goal = g break end
    end
    if not goal then
        goal = ActiveGoals()[1]
        if not goal then
            FGT.ShowEmptyTracker()
            if FGT.RefreshMaterials then FGT.RefreshMaterials() end
            return
        end
        id = goal.id
    end
    -- remembered, so an emptied list reads as cleared, not as a first visit
    ForeverGoalTrackerDB.hadGoals = true
    FGT.HideEmptyTracker()
    -- the goal you're leaving has been looked at: its rail diamond clears
    if selectedId and selectedId ~= id then FGT.MarkForeverSeen(selectedId) end
    selectedId = id
    ForeverGoalTrackerDB.selected = id
    FGT.fracPass = { stamp = GetTime() } -- one redraw: each goal's share is worked out once

    detailTitle:SetText(goal.name)
    local cw = goal.completeWith
    FGT.detailReward = not goal.sections and (goal.rewardItem or (cw and AsList(cw.item)[1])) or nil
    FGT.detailRewardName = goal.name
    FGT.detailSet = FGT.SetPreviewIds and FGT.SetPreviewIds(goal) and goal or nil -- an armor set: Ctrl-click tries it all on
    local catColor = FGT.categoryColors[goal.category] or C.ACCENT
    detailIcon:SetIcon(FGT.GoalIcon(goal), catColor)
    detailTag:SetText(FGT.GoalEyebrow(goal))
    detailTag:SetTextColor(catColor[1], catColor[2], catColor[3])

    detailDiffChip:SetLabel(goal.difficulty or "", C.SUBTEXT) -- quiet: plain case, no difficulty color
    if goal.timeEstimate then
        detailTimeChip:SetLabel(goal.timeEstimate, C.SUBTEXT)
        detailTimeChip:Show()
    else
        detailTimeChip:Hide()
    end

    -- Keep descriptions in the data for tooltips; temporarily hide banner copy.
    detailNote:SetText("")
    detailNote:Hide()
    FGT.UpdateEditButton(goal)
    FGT.LayoutForeverInfo(goal)

    resetBtn:SetShown(not goal.autoLevels)
    if FGT.resetUndo and FGT.resetUndo.id ~= goal.id then FGT.resetUndo = nil end -- undo is per goal
    FGT.StyleResetButton()
    -- The bar is shared by every goal: opening a different goal jumps
    -- straight to its value, so it only glides when progress changes.
    -- Goals of up to 12 steps show segments in its place (FGT.RefreshGoalBar).
    local segmented = FGT.SegmentSteps(goal) ~= nil
    detailBar.noLight = segmented or nil
    detailBar.instant = detailBar.goalId ~= goal.id or FGT.quietCelebrate or segmented or nil
    detailBar.goalId = goal.id
    detailBar:SetProgress(math.floor(FGT.GoalFraction(goal) * 1000 + 0.5), 1000)
    detailBar.instant = nil
    FGT.RefreshGoalBar(goal)

    RefreshSteps(goal)
    if FGT.detailViewport.goalId ~= goal.id then
        FGT.detailViewport.scroll:SetVerticalScroll(0)
        FGT.detailViewport.goalId = goal.id
    end
    FGT.UpdateDetailViewport()
    RefreshGoalList()
    if FGT.RefreshOverall then FGT.RefreshOverall() end
    if FGT.RefreshMaterials then FGT.RefreshMaterials() end
    if FGT.RefreshPopout then FGT.RefreshPopout() end
    FGT.fracPass = nil
end

do -- scoped: keeps these locals out of the file's 200-local budget
-- ============================================================
-- Tabs: My Goals | Goal Library
-- ============================================================
-- The main bar and its numbers (built with the bar, near the title strip). The numbers only
-- flash when the percentage moves while the window shows it, or when the first goal arrives.
local function RefreshOverall()
    local populated = #ActiveGoals() > 0
    local wasPopulated = FGT.overallPopulated
    FGT.overallPopulated = populated
    overallBar:Show()
    local own = not FGT.fracPass
    if own then FGT.fracPass = { stamp = GetTime() } end
    local d, t = OverallProgress()
    if own then FGT.fracPass = nil end
    local pct = math.floor(d / math.max(1, t) * 100 + 0.5)
    overallBar:SetProgress(d, t)
    local O = FGT.overallUI
    O.nums:SetText(pct .. "%", string.format("%d / %d goals", CountGoalsComplete(), #ActiveGoals()))
    if populated and main:IsVisible() and ((O.lastPct and O.lastPct ~= pct) or wasPopulated == false) then
        O.Flash()
    end
    O.lastPct = populated and pct or nil
    O.Want()
end
FGT.RefreshOverall = RefreshOverall

-- The main bar's tooltip, opened with its hover rim: what the bar itself can't show. It reads the
-- numbers the last redraw worked out, so it opens at once even with many goals (Karl saw a lag
-- with 167 goals when it worked them all out again, 2026-10-26).
function FGT.ShowOverallTip(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_NONE")
    GameTooltip:AddLine("Overall progress")
    local each = FGT.overallPopulated and FGT.lastFractions
    if not each then
        GameTooltip:AddLine("Track goals from the Goal Library to see your progress here.", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
    else
        local best, bestF
        for g, f in pairs(each) do
            if f < 1 and (not bestF or f > bestF) then best, bestF = g, f end
        end
        if best then
            GameTooltip:AddDoubleLine("Nearest to done", string.format("%s, %d%%", best.short or best.name, math.floor(bestF * 100 + 0.5)),
                C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], 1, 1, 1)
        end
        local pct = FGT.overallUI.lastPct or 0
        local next = (pct < 25 and 25) or (pct < 50 and 50) or (pct < 75 and 75) or (pct < 100 and 100) or nil
        if next then
            GameTooltip:AddDoubleLine("Next milestone", next .. "%", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], C.TITLE[1], C.TITLE[2], C.TITLE[3])
        else
            GameTooltip:AddLine("Every goal complete", C.DONE[1], C.DONE[2], C.DONE[3])
        end
    end
    GameTooltip:Show()
    FGT.Bars.TipIn(owner, 6)
end

-- Folder tabs: the active tab is a box with rounded top corners, a gold
-- glow along its top edge and no bottom edge. Its sides curve outward
-- into a thin line that runs under the row and fades out by the middle
-- of the window. Inactive tabs are just text.
local TAB_H = 30
local TAB_CURVE = 8 -- size of the curved corners where the tab meets the line
local TAB_STYLE = { top = { 0.150, 0.125, 0.070 }, bottom = { 0.060, 0.057, 0.052 }, edge = { 0.78, 0.61, 0.10, 1 } }
local TAB_LINE = STYLE.panel.edge
local TAB_CORNER = "Interface\\AddOns\\" .. ADDON .. "\\Media\\tabcorner-"
-- the curves are a dimmer gold than the box edge, which the border art darkens
local TAB_CURVE_GOLD = { 0.45, 0.36, 0.09 }
local tabs = {}
local tabLineL = main:CreateTexture(nil, "ARTWORK")
local tabLineR = main:CreateTexture(nil, "ARTWORK")
for _, t in ipairs({ tabLineL, tabLineR }) do
    t:SetTexture(SOLID)
    t:SetHeight(1)
end

-- The line breaks under the active tab, so the tab reads as open.
local function PlaceTabLine()
    local on
    for _, t in ipairs(tabs) do if t.active then on = t end end
    local y = TABS_TOP - TAB_H + 1
    tabLineL:ClearAllPoints()
    tabLineR:ClearAllPoints()
    tabLineL:SetPoint("TOPLEFT", main, "TOPLEFT", 16, y)
    if on then
        tabLineL:SetPoint("TOPRIGHT", on, "BOTTOMLEFT", 3 - TAB_CURVE, 1)
        tabLineR:SetPoint("TOPLEFT", on, "BOTTOMRIGHT", TAB_CURVE - 3, 1)
        tabLineR:SetPoint("TOPRIGHT", main, "TOP", 0, y)
        ApplyHGradient(tabLineL, TAB_LINE, TAB_LINE, 1, 1)
        ApplyHGradient(tabLineR, TAB_LINE, TAB_LINE, 1, 0)
        tabLineR:Show()
    else
        tabLineL:SetPoint("TOPRIGHT", main, "TOP", 0, y)
        ApplyHGradient(tabLineL, TAB_LINE, TAB_LINE, 1, 0)
        tabLineR:Hide()
    end
end

local function NewTab(label)
    local tab = CreateFrame("Button", nil, main)
    tab:SetHeight(TAB_H)
    -- The box hangs below a clip frame that ends where the curves begin,
    -- which hides the box's bottom edge but keeps the rounded top corners.
    local clip = CreateFrame("Frame", nil, tab)
    clip:SetPoint("TOPLEFT", 0, 0)
    clip:SetPoint("BOTTOMRIGHT", 0, TAB_CURVE)
    local clips = clip.SetClipsChildren and pcall(clip.SetClipsChildren, clip, true)
    tab.box = CreateFrame("Frame", nil, clip, "BackdropTemplate")
    tab.box:SetPoint("TOPLEFT", 0, 0)
    tab.box:SetPoint("BOTTOMRIGHT", 0, clips and -14 or 0)
    Etch(tab.box, TAB_STYLE, 14)
    -- gold glow fading down from the top edge
    local glow = tab.box:CreateTexture(nil, "ARTWORK")
    glow:SetTexture(SOLID)
    glow:SetPoint("TOPLEFT", 3, -3)
    glow:SetPoint("TOPRIGHT", -3, -3)
    glow:SetHeight(12)
    ApplyVGradient(glow, C.ACCENT, C.ACCENT, 0.22, 0)
    -- bright gold line along the top, strongest in the middle
    local hiL = tab.box:CreateTexture(nil, "ARTWORK", nil, 1)
    local hiR = tab.box:CreateTexture(nil, "ARTWORK", nil, 1)
    for _, t in ipairs({ hiL, hiR }) do
        t:SetTexture(SOLID)
        t:SetHeight(1)
    end
    hiL:SetPoint("TOPLEFT", 3, -3)
    hiL:SetPoint("TOPRIGHT", tab.box, "TOP", 0, -3)
    hiR:SetPoint("TOPLEFT", tab.box, "TOP", 0, -3)
    hiR:SetPoint("TOPRIGHT", -3, -3)
    local hiGold = { 1.00, 0.88, 0.45 }
    ApplyHGradient(hiL, hiGold, hiGold, 0.25, 0.95)
    ApplyHGradient(hiR, hiGold, hiGold, 0.95, 0.25)

    -- Below the clip: the tab's fill carries on down to the line, and
    -- each side curves outward into it (gold fading to the line color).
    tab.feet = CreateFrame("Frame", nil, tab)
    tab.feet:SetAllPoints()
    local f = (TAB_H - TAB_CURVE) / (TAB_H - TAB_CURVE + 14) -- box gradient at the clip edge
    local fr, fg, fb = TAB_STYLE.top[1] + (TAB_STYLE.bottom[1] - TAB_STYLE.top[1]) * f,
        TAB_STYLE.top[2] + (TAB_STYLE.bottom[2] - TAB_STYLE.top[2]) * f,
        TAB_STYLE.top[3] + (TAB_STYLE.bottom[3] - TAB_STYLE.top[3]) * f
    local strip = tab.feet:CreateTexture(nil, "BACKGROUND")
    strip:SetTexture(SOLID)
    strip:SetVertexColor(fr, fg, fb, 1)
    strip:SetPoint("BOTTOMLEFT", 3, 0)
    strip:SetPoint("BOTTOMRIGHT", -3, 0)
    strip:SetHeight(TAB_CURVE)
    for side = 1, 2 do
        local fill = tab.feet:CreateTexture(nil, "BACKGROUND", nil, 1)
        local line = tab.feet:CreateTexture(nil, "ARTWORK")
        fill:SetTexture(TAB_CORNER .. "fill")
        line:SetTexture(TAB_CORNER .. "line")
        fill:SetVertexColor(fr, fg, fb, 1)
        for _, t in ipairs({ fill, line }) do
            t:SetSize(TAB_CURVE, TAB_CURVE)
            if side == 1 then
                t:SetPoint("BOTTOMRIGHT", tab, "BOTTOMLEFT", 3, 0)
            else
                t:SetPoint("BOTTOMLEFT", tab, "BOTTOMRIGHT", -3, 0)
                t:SetTexCoord(1, 0, 0, 1) -- mirrored
            end
        end
        if side == 1 then
            ApplyHGradient(line, TAB_LINE, TAB_CURVE_GOLD, 1, 1)
        else
            ApplyHGradient(line, TAB_CURVE_GOLD, TAB_LINE, 1, 1)
        end
    end

    -- the label sits above the box
    local over = CreateFrame("Frame", nil, tab)
    over:SetAllPoints()
    over:SetFrameLevel(tab.box:GetFrameLevel() + 2)
    tab.text = NewTitleString(over, 12)
    tab.text:SetPoint("CENTER", 0, -1)
    tab.text:SetText(label)
    -- Preserve the original tab/list footprint independently of visible typography.
    -- This hidden measurement uses the previous heading font at its original size.
    local footprint = tab:CreateFontString(nil, "OVERLAY")
    footprint:Hide()
    local labelWidth = tab.text:GetStringWidth()
    if footprint:SetFont("Interface\\AddOns\\" .. ADDON .. "\\Fonts\\Cinzel-Bold.ttf", 12, "") then
        footprint:SetText(label)
        labelWidth = footprint:GetStringWidth()
    end
    tab:SetWidth(math.ceil(labelWidth) + 40)
    tab:SetScript("OnEnter", function(self)
        if not self.active then self.text:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3]) end
    end)
    tab:SetScript("OnLeave", function(self)
        if not self.active then self.text:SetTextColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3]) end
    end)
    function tab:SetActive(on)
        self.active = on
        self.box:SetShown(on)
        self.feet:SetShown(on)
        if on then
            self.text:SetTextColor(C.TITLE[1], C.TITLE[2], C.TITLE[3])
        else
            self.text:SetTextColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        end
        PlaceTabLine()
    end
    table.insert(tabs, tab)
    return tab
end

FGT.NewPlannerTab = NewTab
local trackerTab = NewTab("My Goals")
trackerTab:SetPoint("TOPLEFT", main, "TOPLEFT", 16, TABS_TOP)
local libraryTab = NewTab("Goal Library")
libraryTab:SetPoint("LEFT", trackerTab, "RIGHT", 6, 0)
-- Give goal titles 50 more units beyond the original combined tab footprint.
listPanel:SetWidth(trackerTab:GetWidth() + 6 + libraryTab:GetWidth() + 50)

-- A bright gold streak that circles a button's border, fading out behind
-- it like a comet's tail (talentsforever.com's "Back to Class" button).
-- It follows the border's rounded corners and eases in and out on each
-- lap (4.5 s). Still when Celebrations are off. inset = where the
-- border line starts inside the frame.
do
    local LAP, T, R, DOTS = 4.5, 2, 4, 4 -- lap time, line width, corner radius, dots per corner
    local T_DEFAULT = T -- f.comet.width overrides T per comet (thinner on small buttons)
    local GOLD = { 1.00, 0.89, 0.48 }
    -- arc centers (from the frame's corners) and start angles, in order
    local ARCS = {
        tr = { 1, 0, -90 }, br = { 1, 1, 0 }, bl = { 0, 1, 90 }, tl = { 0, 0, 180 },
    }
    -- a straight piece on edge 1-4; a and b run along the edge from its first corner
    local function Place(f, tex, edge, a, b, fa, fb)
        local w, h, c = f:GetWidth(), f:GetHeight(), f.comet.inset + T / 2
        local GOLD = f.comet.color or GOLD -- optional tint (blue on Forever-new goals)
        tex:ClearAllPoints()
        if edge == 1 then -- top, left to right
            tex:SetPoint("TOPLEFT", f, "TOPLEFT", c + a, -(c - T / 2))
            tex:SetSize(b - a, T)
            ApplyHGradient(tex, GOLD, GOLD, fa, fb)
        elseif edge == 2 then -- right, top to bottom
            tex:SetPoint("TOPLEFT", f, "TOPLEFT", w - c - T / 2, -(c + a))
            tex:SetSize(T, b - a)
            ApplyVGradient(tex, GOLD, GOLD, fa, fb)
        elseif edge == 3 then -- bottom, right to left
            tex:SetPoint("TOPLEFT", f, "TOPLEFT", w - c - b, -(h - c - T / 2))
            tex:SetSize(b - a, T)
            ApplyHGradient(tex, GOLD, GOLD, fb, fa)
        else -- left, bottom to top
            tex:SetPoint("TOPLEFT", f, "TOPLEFT", c - T / 2, -(h - c - b))
            tex:SetSize(T, b - a)
            ApplyVGradient(tex, GOLD, GOLD, fb, fa)
        end
        tex:Show()
    end
    local function Tex(cm, pool, i)
        local tex = cm[pool][i]
        if not tex then
            tex = cm.layer:CreateTexture(nil, "OVERLAY")
            tex:SetTexture(SOLID)
            tex:SetBlendMode("ADD")
            cm[pool][i] = tex
        end
        return tex
    end
    -- how bright the streak is at a position along the border (no closure: Draw runs every frame)
    local function CometAlpha(pos, peak, P, tail, head, peakA)
        local u = (pos - peak) % P
        if u > P / 2 then u = u - P end
        if u <= 0 and u >= -tail then return peakA * (1 + u / tail) end
        if u > 0 and u <= head then return peakA * (1 - u / head) end
        return 0
    end
    local function Draw(f)
        local cm = f.comet
        T = cm.width or T_DEFAULT
        local w, h = f:GetWidth(), f:GetHeight()
        local c = cm.inset + T / 2
        local lw, lh = w - 2 * c - 2 * R, h - 2 * c - 2 * R
        local n, nd = 0, 0
        local peakA = cm.alpha * cm.vis -- fades with the on/off switch
        if lw > 0 and lh > 0 and peakA > 0.005 and FGT.Setting("celebrations") ~= "off" then
            local A = math.pi * R / 2
            -- (the segment and piece tables are kept on the comet and refilled each frame: making
            -- them fresh was part of the garbage this made, 2026-10-13)
            local segs = cm.segs
            if not segs then
                segs = { { 1, 0 }, { "tr", 0 }, { 2, 0 }, { "br", 0 }, { 3, 0 }, { "bl", 0 }, { 4, 0 }, { "tl", 0 } }
                cm.segs = segs
            end
            segs[1][2], segs[2][2], segs[3][2], segs[4][2] = lw, A, lh, A
            segs[5][2], segs[6][2], segs[7][2], segs[8][2] = lw, A, lh, A
            local P = 2 * (lw + lh) + 4 * A
            -- cm.ref: move like another button's comet (same speed and tail
            -- in pixels), so buttons of different sizes match
            local lap, Pt = cm.lap or LAP, P
            local ref = cm.ref
            if ref and ref:GetWidth() > 0 then
                local rc = (ref.comet and ref.comet.inset or cm.inset) + T / 2
                Pt = 2 * (ref:GetWidth() - 2 * rc - 2 * R + ref:GetHeight() - 2 * rc - 2 * R) + 4 * A
                lap = (ref.comet and ref.comet.lap or LAP) * P / Pt
            end
            -- gentle ease: a little slower at the start of a lap, quicker
            -- through the middle, never below half speed (no "stuck" look)
            local x = (cm.t / lap) % 1
            x = x - 0.5 * math.sin(2 * math.pi * x) / (2 * math.pi)
            local peak = x * P
            local tail, head = Pt * 0.22, Pt * 0.08
            local pieces = cm.pieces
            if not pieces then
                pieces = { { 0, 0, 0, 0 }, { 0, 0, 0, 0 } }
                cm.pieces = pieces
            end
            local p1, p2 = pieces[1], pieces[2]
            p1[1], p1[2], p1[3], p1[4] = peak - tail, peak, 0, peakA
            p2[1], p2[2], p2[3], p2[4] = peak, peak + head, peakA, 0
            local start = 0
            for _, sg in ipairs(segs) do
                local kind, len = sg[1], sg[2]
                if type(kind) == "number" then
                    for _, pc in ipairs(pieces) do
                        for shift = -P, P, P do -- the streak wraps past the start
                            local a0, a1 = pc[1] + shift, pc[2] + shift
                            local s0, s1 = math.max(a0, start), math.min(a1, start + len)
                            if s1 - s0 > 0.5 then
                                local fa = pc[3] + (pc[4] - pc[3]) * (s0 - a0) / (a1 - a0)
                                local fb = pc[3] + (pc[4] - pc[3]) * (s1 - a0) / (a1 - a0)
                                n = n + 1
                                Place(f, Tex(cm, "tex", n), kind, R + s0 - start, R + s1 - start, fa, fb)
                            end
                        end
                    end
                else
                    -- a rounded corner: a few small dots along the quarter circle
                    local arc = ARCS[kind]
                    local cx = (arc[1] == 1) and (w - c - R) or (c + R)
                    local cy = (arc[2] == 1) and (h - c - R) or (c + R)
                    for k = 0, DOTS - 1 do
                        local q = (k + 0.5) / DOTS
                        local al = CometAlpha(start + q * len, peak, P, tail, head, peakA)
                        if al > 0.02 then
                            local ang = math.rad(arc[3] + 90 * q)
                            local px, py = cx + R * math.cos(ang), cy + R * math.sin(ang)
                            nd = nd + 1
                            local dot = Tex(cm, "dots", nd)
                            dot:ClearAllPoints()
                            dot:SetPoint("TOPLEFT", f, "TOPLEFT", px - T / 2, -(py - T / 2))
                            dot:SetSize(T, T)
                            local g = cm.color or GOLD
                            dot:SetVertexColor(g[1], g[2], g[3], al)
                            dot:Show()
                        end
                    end
                end
                start = start + len
            end
        end
        for i = n + 1, #cm.tex do cm.tex[i]:Hide() end
        for i = nd + 1, #cm.dots do cm.dots[i]:Hide() end
    end
    -- lap: seconds per lap (default 4.5). f.comet.on = false fades it out
    -- (and true back in) over about half a second.
    function FGT.AddBorderComet(f, inset, alpha, lap)
        local layer = CreateFrame("Frame", nil, f)
        layer:SetAllPoints()
        layer:SetFrameLevel(f:GetFrameLevel() + 3)
        f.comet = { inset = inset or 2, alpha = alpha or 0.9, lap = lap, t = 0, tex = {}, dots = {},
                    layer = layer, on = true, vis = 1 }
        layer:SetScript("OnUpdate", function(_, elapsed)
            local cm = f.comet
            cm.t = cm.t + elapsed
            local want = cm.on and 1 or 0
            cm.vis = cm.vis + (want - cm.vis) * math.min(1, elapsed * 4)
            Draw(f)
        end)
    end
end

-- Empty tracker (first open, or every goal removed): the goal page with
-- nothing on it yet (Karl, 2026-10-27, replacing the leather book). On the
-- right, the character's banner fades in behind a greeting and "Help me get
-- started"; in the list, a "+" card to the Goal Library where the first goal
-- will go, and a faint card under it.
local emptyNote = NewFontString(detailPanel, 13, "", C.INK2[1], C.INK2[2], C.INK2[3])
emptyNote:SetJustifyH("LEFT")
emptyNote:SetSpacing(3)
emptyNote:SetText("Pick a few long-term goals. Steps tick themselves off as you play.")
emptyNote:Hide()

do
    local E = { ART_ALPHA = 0.45 } -- the art's strength, as the welcome hero's
    local WHITE = { 1, 1, 1 }

    -- The banner: full height on the right, cropped from its right edge,
    -- faded in from the left, with the panel's own color over its top and
    -- bottom (as the welcome hero and the goal page).
    local hero = CreateFrame("Frame", nil, detailPanel)
    hero:SetPoint("TOPLEFT", detailPanel, "TOPLEFT", 4, -4)
    hero:SetPoint("BOTTOMRIGHT", detailPanel, "BOTTOMRIGHT", -4, 4)
    hero:EnableMouse(false)
    hero.art = hero:CreateTexture(nil, "BACKGROUND", nil, 1)
    hero.shade = hero:CreateTexture(nil, "BACKGROUND", nil, 3)
    hero.shade:SetTexture(SOLID)
    hero.shade:SetPoint("BOTTOMLEFT", hero, "BOTTOMLEFT", 0, 0)
    hero.shade:SetPoint("BOTTOMRIGHT", hero, "BOTTOMRIGHT", 0, 0)
    ApplyVGradient(hero.shade, STYLE.panel.bottom, STYLE.panel.bottom, 0, 1)
    hero.top = hero:CreateTexture(nil, "BACKGROUND", nil, 3)
    hero.top:SetTexture(SOLID)
    hero.top:SetPoint("TOPLEFT", hero, "TOPLEFT", 0, 0)
    hero.top:SetPoint("TOPRIGHT", hero, "TOPRIGHT", 0, 0)
    ApplyVGradient(hero.top, STYLE.panel.top, STYLE.panel.top, 0.9, 0)
    hero.credit = NewFontString(hero, 8, "", 0.48, 0.48, 0.48)
    hero.credit:SetPoint("BOTTOMRIGHT", hero, "BOTTOMRIGHT", -12, 6)
    E.hero = hero

    -- Up to 62% of the panel's width, cropped to the source's proportions
    function hero:Fit()
        local w, h = self:GetWidth(), self:GetHeight()
        if not E.artPath or w <= 0 or h <= 0 then return end
        local aw = math.min(math.floor(w * 0.62), math.floor(h * E.artAspect))
        self.art:ClearAllPoints()
        self.art:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, 0)
        self.art:SetSize(aw, h)
        self.art:SetTexCoord(1 - math.min(1, (aw / h) / E.artAspect), 1, 0, 1)
        self.shade:SetHeight(math.floor(h * 0.5))
        self.top:SetHeight(math.floor(h * 0.22))
    end

    -- The character's leveling banner, as the welcome's first load
    function E.SetArt()
        local B = FGT.goalBanner
        local path, aspect, preprocessed = B:ResolveArt("allclasses")
        E.artPath, E.artAspect = path, aspect or 1
        hero.art:SetShown(path ~= nil)
        hero.credit:SetText("")
        if not path then return end
        hero.art:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\" .. path)
        hero.art:SetDesaturated(not preprocessed)
        local artist = B.artArtists and B.artArtists[path]
        if artist then hero.credit:SetText("Artwork by " .. artist) end
        E.SetArtAlpha(E.artP or 1) -- a new texture keeps the current strength
        hero:Fit()
    end
    -- 0 to 1 of its strength; a gradient, so it fades by redrawing, not SetAlpha
    function E.SetArtAlpha(p)
        E.artP = p
        ApplyHGradient(hero.art, WHITE, WHITE, 0, E.ART_ALPHA * p)
        hero.credit:SetAlpha(0.6 * p)
    end

    -- The text column, left-aligned like the goal page's header: who, a
    -- greeting, one line on what the addon does, and the suggestions button.
    local column = CreateFrame("Frame", nil, detailPanel)
    column:SetSize(1, 1)
    E.column = column
    E.eyebrow = NewFontString(column, 11, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    E.eyebrow:SetJustifyH("LEFT")
    E.title = NewTitleString(column, 24)
    E.title:SetJustifyH("LEFT")
    emptyNote:SetParent(column)

    -- The welcome wizard's suggestions, straight to "What interests you?"
    E.help = CreateFrame("Button", nil, column, "BackdropTemplate")
    E.help:SetHeight(36)
    Etch(E.help, STYLE.rowSel, 12)
    E.help.text = NewTitleString(E.help, 14)
    E.help.text:SetPoint("CENTER", 0, 0)
    E.help.text:SetText("Help me get started")
    E.help:SetWidth(math.ceil(E.help.text:GetStringWidth()) + 64)
    E.help:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 1, 1) end)
    E.help:SetScript("OnLeave", function(self) self.text:SetTextColor(C.TITLE[1], C.TITLE[2], C.TITLE[3]) end)
    E.help:SetScript("OnClick", function()
        if not FGT.OpenWelcome then return end
        if E.cleared then FGT.OpenWelcome(nil, true) else FGT.OpenWelcome(2) end
    end)
    FGT.AddBorderComet(E.help, 2, 0.9)

    -- A quiet text link to the Gear Planner, not a second button (Karl: the
    -- welcome's buttons copied here were too much). The + card covers the Library.
    E.gear = CreateFrame("Button", nil, column)
    E.gear.text = NewFontString(E.gear, 12, "", C.INK2[1], C.INK2[2], C.INK2[3])
    E.gear.text:SetPoint("LEFT", E.gear, "LEFT", 0, 0)
    E.gear.text:SetText("Plan my gear") -- the welcome's words for it
    E.gear:SetSize(math.ceil(E.gear.text:GetStringWidth()) + 4, 20)
    E.gear:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 1, 1) end)
    E.gear:SetScript("OnLeave", function(self) self.text:SetTextColor(C.INK2[1], C.INK2[2], C.INK2[3]) end)
    E.gear:SetScript("OnClick", function() if FGT.ShowTab then FGT.ShowTab("gear") end end)

    -- Places the column a little above the panel's middle (reads as centered,
    -- as the welcome hero); `rise` lowers it for the entrance.
    function E.Layout(rise)
        local pw, ph = detailPanel:GetWidth(), detailPanel:GetHeight()
        if pw <= 0 or ph <= 0 then return end
        local colW = math.max(220, math.min(380, math.floor(pw * 0.46)))
        E.title:SetWidth(colW)
        emptyNote:SetWidth(colW)
        local total = 12 + 8 + math.ceil(E.title:GetStringHeight()) + 12
            + math.ceil(emptyNote:GetStringHeight()) + 24 + E.help:GetHeight() + 14 + E.gear:GetHeight()
        E.columnY = math.max(24, math.floor((ph - total) / 2) - 12)
        column:SetSize(colW, total)
        column:ClearAllPoints()
        column:SetPoint("TOPLEFT", detailPanel, "TOPLEFT", 44, -E.columnY - (rise or 0))
        E.eyebrow:ClearAllPoints()
        E.eyebrow:SetPoint("TOPLEFT", column, "TOPLEFT", 0, 0)
        E.title:ClearAllPoints()
        E.title:SetPoint("TOPLEFT", column, "TOPLEFT", 0, -20)
        emptyNote:ClearAllPoints()
        emptyNote:SetPoint("TOPLEFT", E.title, "BOTTOMLEFT", 0, -12)
        E.help:ClearAllPoints()
        E.help:SetPoint("TOPLEFT", emptyNote, "BOTTOMLEFT", 0, -24)
        E.gear:ClearAllPoints()
        E.gear:SetPoint("TOPLEFT", E.help, "BOTTOMLEFT", 2, -14)
    end
    hero:SetScript("OnSizeChanged", function(self)
        self:Fit()
        if column:IsShown() then E.Layout() end
    end)

    -- Fresh words and art each time the empty tracker opens (level, race art).
    -- Only two kinds of player see it (Karl, 2026-10-28): one who closed the
    -- welcome before picking anything, and one who cleared their list. The first
    -- gets the welcome's start; the second is told their progress is safe.
    function E.Refresh()
        local name = UnitName("player") or ""
        local raceName, className = UnitRace("player"), UnitClass("player")
        local who = (raceName or "") .. " " .. (className or "")
        local level = UnitLevel("player") or 1
        E.cleared = ForeverGoalTrackerDB and ForeverGoalTrackerDB.hadGoals or false
        -- the level only once it says something (a new character is level 1)
        E.eyebrow:SetText(level >= 10 and string.format("%s · Level %d", who, level) or who)
        if E.cleared then
            E.title:SetText(name ~= "" and (name .. ", your list is clear") or "Your list is clear")
            emptyNote:SetText("Your progress is saved. Add a goal back and it picks up where you left off.")
            E.help.text:SetText("Find my next goal")
        else
            E.title:SetText(name ~= "" and (name .. ", let's find your first goal") or "Let's find your first goal")
            emptyNote:SetText("A mount, a weapon, a raid set, a reputation: pick what you're working toward. Steps check off as you play.")
            E.help.text:SetText("Help me get started")
        end
        E.help:SetWidth(math.ceil(E.help.text:GetStringWidth()) + 64)
        -- an invitation, not a count: a big number reads as homework (Karl)
        E.add.name:SetText(E.cleared and "Choose your next goal" or "Choose your first goal")
        E.StyleCards()
        E.SetArt()
        E.Layout()
    end

    -- Where the first goal will go: a card like a goal's, with a "+" for its
    -- thumbnail, to the Goal Library (Karl). The whole card is the button.
    local add = CreateFrame("Button", nil, listPanel, "BackdropTemplate")
    add:SetHeight(FGT.ROW_H)
    add:SetPoint("TOPLEFT", listPanel, "TOPLEFT", 12, -12)
    add:SetPoint("RIGHT", listPanel, "RIGHT", -12, 0) -- the goal cards' insets, 12 each side
    Etch(add, STYLE.row, 12)
    local function Slot(card)
        local slot = CreateFrame("Frame", nil, card, "BackdropTemplate")
        slot:SetSize(50, 50) -- a goal card's icon
        slot:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -11)
        Etch(slot, STYLE.panel, 8)
        return slot
    end
    add.slot = Slot(add)
    -- the UI kit's chiseled gold "+", as the rail's and the section toggles' (Karl)
    add.plus = add.slot:CreateTexture(nil, "ARTWORK")
    add.plus:SetTexture(FGT.Icon("plus"))
    add.plus:SetSize(22, 22)
    add.plus:SetPoint("CENTER", add.slot, "CENTER", 0, 0)
    add.eyebrow = NewFontString(add, 9, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    add.eyebrow:SetText("GOAL LIBRARY")
    add.eyebrow:SetPoint("TOPLEFT", add.slot, "TOPRIGHT", 9, 0)
    add.name = NewFontString(add, 13, "", C.INK2[1], C.INK2[2], C.INK2[3])
    add.name:SetText("Choose your own goal")
    add.name:SetPoint("TOPLEFT", add.eyebrow, "BOTTOMLEFT", 0, -7)
    add.name:SetShadowColor(0, 0, 0, 1)
    add.name:SetShadowOffset(1, -1)
    -- At rest a quiet card with a gold "+"; hovered, a goal card's hover with
    -- the "+" and the name brightening.
    function add:Paint(hover)
        self:SetEtch(hover and STYLE.rowHover or STYLE.row)
        self.plus:SetAlpha(hover and 1 or 0.7)
        if hover then self.name:SetTextColor(1, 1, 1)
        else self.name:SetTextColor(C.INK2[1], C.INK2[2], C.INK2[3]) end
    end
    add:SetScript("OnEnter", function(self)
        self:Paint(true)
        GameTooltip:SetOwner(self, "ANCHOR_NONE")
        GameTooltip:ClearAllPoints()
        GameTooltip:SetPoint("TOPLEFT", self, "TOPRIGHT", 8, 0) -- as the goal cards'
        GameTooltip:AddLine("Goal Library", C.TITLE[1], C.TITLE[2], C.TITLE[3])
        GameTooltip:AddLine("Browse every goal and add the ones you want.", C.INK2[1], C.INK2[2], C.INK2[3], true)
        GameTooltip:Show()
    end)
    add:SetScript("OnLeave", function(self) self:Paint(false); GameTooltip:Hide() end)
    add:SetScript("OnClick", function()
        GameTooltip:Hide()
        if FGT.ShowTab then FGT.ShowTab("library") end
    end)
    add:Paint(false)
    E.add = add

    -- A faint empty card under it, so the panel reads as a list
    local ghost = CreateFrame("Frame", nil, listPanel, "BackdropTemplate")
    ghost:SetHeight(FGT.ROW_H)
    ghost:SetPoint("TOPLEFT", add, "BOTTOMLEFT", 0, -4)
    ghost:SetPoint("TOPRIGHT", add, "BOTTOMRIGHT", 0, -4)
    ghost:EnableMouse(false)
    Etch(ghost, STYLE.row, 12)
    ghost.slot = Slot(ghost)
    E.GHOST_ALPHA = 0.3
    E.ghost = ghost

    -- Both cards follow Settings > Goal cards, laid out like a goal card of that density
    -- (FGT.StyleGoalRow): compact puts the name first and the label under it (Karl, 2026-10-28).
    function E.StyleCards()
        local compact = FGT.Setting("cardDensity") == "compact"
        local size = compact and 32 or 50
        for _, card in ipairs({ add, ghost }) do
            card:SetHeight(compact and FGT.ROW_H_COMPACT or FGT.ROW_H)
            card.slot:SetSize(size, size)
            card.slot:ClearAllPoints()
            card.slot:SetPoint("TOPLEFT", card, "TOPLEFT", 10, compact and -8 or -11)
        end
        add.plus:SetSize(compact and 16 or 22, compact and 16 or 22)
        FGT.RegisterFont(add.name, "body", compact and 12 or 13, "", true)
        FGT.RegisterFont(add.eyebrow, "body", compact and 8 or 9, "", true)
        add.name:ClearAllPoints(); add.eyebrow:ClearAllPoints()
        if compact then
            add.name:SetPoint("TOPLEFT", add.slot, "TOPRIGHT", 9, -3)
            add.eyebrow:SetPoint("TOPLEFT", add.name, "BOTTOMLEFT", 0, -5)
        else
            add.eyebrow:SetPoint("TOPLEFT", add.slot, "TOPRIGHT", 9, 0)
            add.name:SetPoint("TOPLEFT", add.eyebrow, "BOTTOMLEFT", 0, -7)
        end
    end

    E.parts = { hero, column, add, ghost }
    for _, p in ipairs(E.parts) do p:Hide() end
    FGT.emptyUI = E
end

-- "Find your next goal": a button after the last goal card that opens the
-- welcome wizard's suggestions, skipping goals you already have. Same gold
-- look and comet as "Help me get started" (Karl). Placed by LayoutGoalList.
function FGT.FindMoreButton()
    local b = FGT.findMore
    if b then return b end
    b = CreateFrame("Button", nil, listContent, "BackdropTemplate")
    b:SetHeight(40)
    Etch(b, STYLE.rowSel, 12) -- gold, like "Help me get started" (Karl)
    b.text = NewTitleString(b, 13)
    b.text:SetPoint("CENTER", 0, 0)
    b.text:SetText("Find your next goal")
    b:SetScript("OnEnter", function(self)
        self.text:SetTextColor(1, 1, 1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Find your next goal", C.TITLE[1], C.TITLE[2], C.TITLE[3])
        GameTooltip:AddLine("Suggestions for this character. Tracked goals are excluded.",
            C.INK2[1], C.INK2[2], C.INK2[3], true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self)
        self.text:SetTextColor(C.TITLE[1], C.TITLE[2], C.TITLE[3])
        GameTooltip:Hide()
    end)
    b:SetScript("OnClick", function()
        GameTooltip:Hide()
        if FGT.OpenWelcome then FGT.OpenWelcome(nil, true) end
    end)
    FGT.AddBorderComet(b, 2, 0.9) -- same comet as "Help me get started"
    b.comet.ref = FGT.emptyUI.help -- and the same speed, though this button is wider
    FGT.findMore = b
    return b
end

local detailParts -- every detail-panel element hidden by the empty state
function FGT.ShowEmptyTracker()
    if FGT.HidePopoutGuide then FGT.HidePopoutGuide() end
    if FGT.RailEmpty then FGT.RailEmpty(true) end -- the empty tracker shows the full list
    FGT.CancelGuideMotion()
    FGT.guideLayout = nil
    FGT.CloseNoteCard(true)
    local appearing = not emptyNote:IsVisible()
    selectedId = nil
    for _, part in ipairs(detailParts) do part:Hide() end
    emptyNote:Show()
    for _, p in ipairs(FGT.emptyUI.parts) do p:Show() end
    FGT.emptyUI.Refresh()
    sortBar:Hide() -- nothing to sort
    if FGT.myGoalsView then FGT.myGoalsView:Hide() end
    if FGT.listSearch then FGT.listSearch:SetText(""); FGT.listSearch:ClearFocus(); FGT.listSearch:Hide() end -- nothing to search
    RefreshGoalList()
    RefreshOverall()
    if appearing then FGT.AnimateEmpty() end
end
-- When the empty tracker appears (and when the window opens on it): the
-- text column and the list's cards fade in, the column rising 8px, then
-- the banner fades in behind, as the welcome hero's art does. Subtle:
-- fades only. Off: instant.
function FGT.AnimateEmpty()
    local W, E = FGT.welcome, FGT.emptyUI
    if not (W and W.Tween) then return end
    local full = W.Motion() == "full"
    W.Tween("empty", 0.7, function(p)
        local e = W.EaseOut(p)
        E.column:SetAlpha(e)
        E.add:SetAlpha(e)
        E.ghost:SetAlpha(E.GHOST_ALPHA * e)
        E.Layout(full and 8 * (1 - e) or 0)
    end, function()
        E.column:SetAlpha(1); E.add:SetAlpha(1); E.ghost:SetAlpha(E.GHOST_ALPHA); E.Layout()
    end)
    W.Tween("emptyArt", 1.1, function(p) E.SetArtAlpha(p * p * (3 - 2 * p)) end, nil, 0.25)
end
main:HookScript("OnShow", function()
    if emptyNote:IsShown() then
        FGT.emptyUI.Refresh() -- the level may have changed while the window was closed
        FGT.AnimateEmpty()
    end
end)
function FGT.HideEmptyTracker()
    if not emptyNote:IsShown() then return end
    if FGT.RailEmpty then FGT.RailEmpty(false) end
    emptyNote:Hide()
    for _, p in ipairs(FGT.emptyUI.parts) do p:Hide() end
    sortBar:Show()
    if FGT.myGoalsView then FGT.myGoalsView:Show() end
    if FGT.listSearch then FGT.listSearch:Show() end
    if FGT.RailFilters then FGT.RailFilters() end -- folded filters stay folded
    FGT.RefreshOverall()
    for _, part in ipairs(detailParts) do part:Show() end
end
detailParts = { FGT.detailViewport.scroll, detailIcon, detailTag, detailTitle, detailDiffChip, detailTimeChip, detailNote,
    detailBar, FGT.detailSegs, divider, stepsHeader, stepsScrollObj.scroll, resetBtn,
    FGT.detailNewChip, FGT.detailDoneChip, FGT.foreverNotice, FGT.expandAllBtn, FGT.detailLockChip, FGT.detailEditBtn,
    FGT.viewSetBtn, FGT.personalNote, FGT.detailNoteBtn, FGT.goalBanner, FGT.completedStepsBtn }

-- "Clear" next to the sort bar: removes every goal from My Goals in one
-- go, after a confirm in the right-click menu's style. Progress is kept
-- (adding a goal back brings its ticks back), like removing one goal.
do
    local btn = CreateFrame("Button", nil, sortBar, "BackdropTemplate") -- hides with the sort bar
    btn:SetSize(52, 22)
    btn:SetPoint("LEFT", sortBar.dir, "RIGHT", 4, 0)
    Etch(btn, STYLE.button, 10)
    btn.text = NewFontString(btn, 10, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
    btn.text:SetPoint("CENTER", 0, 0)
    btn.text:SetText("Clear")
    btn:SetScript("OnEnter", function(self)
        self:SetEtch(STYLE.btnHover)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Remove all goals", C.TITLE[1], C.TITLE[2], C.TITLE[3])
        GameTooltip:AddLine("Saved progress is kept.", 0.9, 0.9, 0.9, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function(self) self:SetEtch(STYLE.button); GameTooltip:Hide() end)

    local M = CreateFrame("Frame", nil, main, "BackdropTemplate")
    M:SetFrameLevel(main:GetFrameLevel() + 60)
    M:SetWidth(200)
    M:SetHeight(2 * MENU_ROW + 8)
    Etch(M, { top = { 0.10, 0.09, 0.08 }, bottom = { 0.03, 0.03, 0.03 }, edge = { 0.78, 0.61, 0.10, 1 } }, 12)
    M:EnableMouse(true)
    M:Hide()
    M.catcher = CreateFrame("Button", nil, main)
    M.catcher:SetAllPoints(main)
    M.catcher:SetFrameLevel(main:GetFrameLevel() + 55)
    M.catcher:RegisterForClicks("AnyUp")
    M.catcher:Hide()
    local function Close() M:Hide(); M.catcher:Hide() end
    M.catcher:SetScript("OnClick", Close)
    main:HookScript("OnHide", Close)
    M.rows = {}
    for i = 1, 2 do
        local row = CreateFrame("Button", nil, M)
        row:SetHeight(MENU_ROW)
        row:SetPoint("TOPLEFT", M, "TOPLEFT", 4, -4 - (i - 1) * MENU_ROW)
        row:SetPoint("TOPRIGHT", M, "TOPRIGHT", -4, -4 - (i - 1) * MENU_ROW)
        row.hl = row:CreateTexture(nil, "BACKGROUND")
        row.hl:SetTexture(SOLID)
        row.hl:SetAllPoints(row)
        ApplyHGradient(row.hl, C.ACCENT, C.ACCENT, 0.18, 0.02)
        row.hl:Hide()
        row.icon = row:CreateTexture(nil, "ARTWORK") -- Karl's UI icons
        row.icon:SetSize(13, 13)
        row.icon:SetPoint("LEFT", row, "LEFT", 7, 0)
        row.label = NewFontString(row, 11, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
        row.label:SetPoint("LEFT", row, "LEFT", 27, 0)
        row:SetScript("OnEnter", function(self) self.hl:Show() end)
        row:SetScript("OnLeave", function(self) self.hl:Hide() end)
        M.rows[i] = row
    end
    FGT.clearMenu = M
    M.rows[1].label:SetTextColor(1.00, 0.50, 0.42)
    M.rows[1].icon:SetTexture(FGT.Icon("trash"))
    M.rows[2].icon:SetTexture(FGT.Icon("close"))
    M.rows[2].label:SetText("Cancel")
    M.rows[2]:SetScript("OnClick", Close)
    M.rows[1]:SetScript("OnClick", function()
        Close()
        local DB = ForeverGoalTrackerDB
        DB.active = {}
        for id in pairs(DB.activeParts) do DB.activeParts[id] = {} end
        DB.favorites = {}
        SelectGoal(nil)
        LayoutGoalList()
        FGT.RefreshOverall()
        if FGT.LayoutLibrary then FGT.LayoutLibrary() end
    end)
    btn:SetScript("OnClick", function()
        if M:IsShown() then Close() return end
        local n = #ActiveGoals()
        M.rows[1].label:SetText(n == 1 and "Remove 1 goal" or string.format("Remove all %d goals", n))
        M:ClearAllPoints()
        M:SetPoint("TOPRIGHT", btn, "BOTTOMRIGHT", 0, -4)
        M:Show()
        M.catcher:Show()
    end)
end

-- ------------------------------------------------------------
-- Library panel
-- ------------------------------------------------------------
local libraryPanel = CreateFrame("Frame", nil, main, "BackdropTemplate")
-- Cards sit right of a filter column that takes the goal list's place.
libraryPanel:SetPoint("TOPLEFT", listPanel, "TOPRIGHT", 12, 0)
libraryPanel:SetPoint("BOTTOMRIGHT", main, "BOTTOMRIGHT", -16, 16)
Etch(libraryPanel, STYLE.panel, 12)
FGT.AddGrime(libraryPanel, 0.18, 12, 0.13, 0, 140)
libraryPanel:Hide()

-- Result count over the cards ("18 goals · Druid · Item Sets").
local libSummary = NewFontString(libraryPanel, 11, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
libSummary:SetPoint("LEFT", libraryPanel, "TOPLEFT", 14, -20)
libSummary:SetPoint("RIGHT", libraryPanel, "TOPRIGHT", -14, -20)
libSummary:SetWordWrap(false)

-- Categories, one at a time. "added" and "new" are separate filters now
-- (Show and New & Updated), not categories.
local FILTERS = {
    { key = "all",        label = "All" },
    { key = "Legendary",  label = "Legendary", match = "^Legendary" },
    { key = "Epic Weapon", label = "Weapons", match = "Weapon$" },
    { key = "Mount",      label = "Mounts", match = "^Mount" },
    { key = "Reputation", label = "Reputation" },
    { key = "Raid",       label = "Raids" },
    { key = "Attunement", label = "Attunements" },
    { key = "Item Set",   label = "Item Sets" },
    { key = "Profession", label = "Professions" },
    { key = "PvP",        label = "PvP" },
    { key = "Milestone",  label = "Milestones" },
    { key = "Collectible", label = "Collectibles" },
    { key = "Social",     label = "Social" },
}
local libFilter = "all"
-- The other filters. Session-only: they start clear after each reload.
local LF = { show = "all", newOnly = false, forWho = "any", rows = {}, labels = {} }
FGT.LF = LF -- (for the checks in tools/check.py)
FGT.libState = LF
local libScroll = CreateScrollArea(libraryPanel)
local LayoutLibrary -- forward

-- The filter column, in the goal list's spot. A child of the Library
-- panel, so it shows and hides with it.
local fp = CreateFrame("Frame", nil, libraryPanel, "BackdropTemplate")
LF.panel = fp
fp:SetPoint("TOPLEFT", listPanel, "TOPLEFT", 0, 0)
fp:SetPoint("BOTTOMRIGHT", listPanel, "BOTTOMRIGHT", 0, 0)
Etch(fp, STYLE.panel, 12)
FGT.AddGrime(fp, 0.18, 12, 0.37, 0, 140)
local fpScroll = CreateScrollArea(fp)
LF.scroll = fpScroll
local fc = fpScroll.content

local function Refilter()
    libScroll.scroll:SetVerticalScroll(0)
    LayoutLibrary()
end
function LF.Label(text)
    local fs = NewFontString(fc, 9, "", C.GOLD2[1], C.GOLD2[2], C.GOLD2[3])
    fs:SetText(text)
    LF.labels[#LF.labels + 1] = fs
    return fs
end

-- Show: All / Added / Not added
LF.showLabel = LF.Label("SHOW")
LF.showButtons = {}
for i, opt in ipairs({ { "all", "All" }, { "added", "Added" }, { "notadded", "Not added" } }) do
    local b = CreateFrame("Button", nil, fc, "BackdropTemplate")
    b:SetHeight(22)
    Etch(b, STYLE.button, 8)
    b.text = NewFontString(b, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
    b.text:SetPoint("CENTER", 0, 0)
    b.text:SetText(opt[2])
    b.key = opt[1]
    b:SetScript("OnClick", function() LF.show = opt[1]; Refilter() end)
    b:SetScript("OnEnter", function(self) if LF.show ~= self.key then self:SetEtch(STYLE.btnHover) end end)
    b:SetScript("OnLeave", function() LF.Paint() end)
    LF.showButtons[i] = b
end

-- New & Updated (Forever): an on/off switch, like the Settings page,
-- built on first layout (the switch maker lives in the Settings block).
if FGT.isForever then
    local row = CreateFrame("Button", nil, fc)
    row:SetHeight(22)
    row.text = NewFontString(row, 11, "", C.FOREVER_LIGHT[1], C.FOREVER_LIGHT[2], C.FOREVER_LIGHT[3])
    row.text:SetPoint("LEFT", 0, 0)
    row.text:SetText(FGT.ForeverDot(14) .. "New & Updated only")
    row:SetScript("OnClick", function() LF.newOnly = not LF.newOnly; Refilter() end)
    LF.newRow = row
end

-- For: anyone, the logged-in character, or one class.
LF.forLabel = LF.Label("FOR")
LF.forDrop = FGT.NewDropdown(fc, nil, 8)
function LF.ForOptions()
    local opts = { { key = "any", label = "Anyone" } }
    local race = UnitRace and UnitRace("player")
    local class = UnitClass and UnitClass("player")
    opts[2] = { key = "me", label = "My character" .. ((type(race) == "string" and type(class) == "string") and (" (" .. race .. " " .. class .. ")") or ""), short = "My character" }
    opts[3] = { divider = true }
    for _, c in ipairs(FGT.CLASSES) do
        local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.token]
        opts[#opts + 1] = { key = c.token, label = c.name,
            color = color and type(color.r) == "number" and { color.r, color.g, color.b } or nil }
    end
    LF.forDrop:SetOptions(opts)
    LF.forDrop:SetValue(LF.forWho)
end
function LF.SetFor(key)
    LF.forWho = key
    LF.forDrop:SetValue(key)
    if key == "me" then
        local faction = FGT.PlayerProfile().faction
        if faction and LF.faction ~= faction then
            LF.faction = faction
            LF.autoFaction = faction
        end
    elseif LF.autoFaction then
        -- the faction My character chose goes back to Both, unless you changed it
        if LF.faction == LF.autoFaction then LF.faction = nil end
        LF.autoFaction = nil
    end
end
LF.forDrop.onChange = function(key) LF.SetFor(key); Refilter() end

-- Who the For filter means right now, or nil for anyone.
function LF.Who()
    if LF.forWho == "any" then return nil end
    if LF.forWho == "me" then return FGT.PlayerProfile() end
    return { class = LF.forWho }
end

LF.factionLabel = LF.Label("FACTION")
LF.catLabel = LF.Label("CATEGORY")
LF.catDrop = FGT.NewDropdown(fc, nil, 8)
LF.catDrop.onChange = function(key) libFilter = key; Refilter() end

-- A small gold dot beside a section label while that filter is changed.
function LF.Dot(label)
    local d = fc:CreateTexture(nil, "OVERLAY")
    d:SetTexture(FGT.FOREVER_DOT)
    d:SetVertexColor(1, 0.82, 0.3)
    d:SetSize(12, 12)
    d:SetPoint("LEFT", label, "RIGHT", 1, 0)
    d:Hide()
    label.dot = d
end
LF.Dot(LF.showLabel); LF.Dot(LF.forLabel); LF.Dot(LF.factionLabel); LF.Dot(LF.catLabel)

LF.reset = CreateFrame("Button", nil, fc)
LF.reset:SetHeight(20)
LF.reset.text = NewFontString(LF.reset, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
LF.reset.text:SetPoint("RIGHT", 0, 0)
LF.reset.text:SetText("Reset filters")
LF.reset:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 1, 1) end)
LF.reset:SetScript("OnLeave", function(self) self.text:SetTextColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3]) end)
-- Everything but the search (the hidden-matches "Show" button keeps it).
function LF.ClearFilters()
    LF.show, LF.newOnly, LF.forWho, libFilter = "all", false, "any", "all"
    LF.autoFaction = nil
    LF.faction = nil
    LF.forDrop:SetValue("any")
end
function LF.Reset()
    LF.ClearFilters()
    if FGT.searchBox then FGT.searchBox:SetText("") end
    FGT.libSearch = ""
end
LF.reset:SetScript("OnClick", function() LF.Reset(); Refilter() end)
function LF.Active()
    return LF.show ~= "all" or LF.newOnly or LF.forWho ~= "any" or libFilter ~= "all"
        or (FGT.factionSeg and FGT.factionSeg.Current() ~= "Both") or (FGT.libSearch or "") ~= ""
end

-- Faction picker, shown under the chips on filters that hold faction
-- goals: Both / [crest] Alliance / [crest] Horde. Starts on Both.
do
    local seg = { buttons = {} }
    local OPTIONS = {
        { key = "Both" },
        { key = "Alliance", crest = "Interface\\TargetingFrame\\UI-PVP-Alliance", color = { 0.30, 0.55, 1.00 } },
        { key = "Horde",    crest = "Interface\\TargetingFrame\\UI-PVP-Horde",    color = { 0.91, 0.28, 0.24 } },
    }
    -- Defaults to Both: goals aren't tied to the character you're on,
    -- since players plan for alts on either side.
    function seg.Current()
        return LF.faction or "Both"
    end
    for i, opt in ipairs(OPTIONS) do
        local b = CreateFrame("Button", nil, fc, "BackdropTemplate")
        b:SetHeight(22)
        Etch(b, STYLE.button, 8)
        b.text = NewFontString(b, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
        b.text:SetText(opt.key)
        local w = math.ceil(b.text:GetStringWidth())
        if opt.crest then
            -- the emblem sits in the top-left part of the target-frame texture
            b.crest = b:CreateTexture(nil, "ARTWORK")
            b.crest:SetTexture(opt.crest)
            b.crest:SetTexCoord(0, 0.62, 0, 0.62)
            b.crest:SetSize(16, 16)
            b.crest:SetPoint("LEFT", 8, 0)
            b.text:SetPoint("LEFT", b.crest, "RIGHT", 4, 0)
            b:SetWidth(w + 40)
        else
            b.text:SetPoint("CENTER", 0, 0)
            b:SetWidth(w + 24)
        end
        b.opt = opt
        b:SetScript("OnClick", function()
            LF.faction = opt.key
            Refilter()
        end)
        b:SetScript("OnEnter", function(self) if seg.Current() ~= opt.key then self:SetEtch(STYLE.btnHover) end end)
        b:SetScript("OnLeave", function() seg.Refresh() end)
        seg.buttons[i] = b
    end
    function seg.Refresh()
        local cur = seg.Current()
        for _, b in ipairs(seg.buttons) do
            local on = (b.opt.key == cur)
            b:SetEtch(on and STYLE.rowSel or STYLE.button)
            local c = b.opt.color or (on and C.TITLE or C.INK2)
            b.text:SetTextColor(c[1], c[2], c[3])
            b.text:SetAlpha((on or not b.opt.color) and 1 or 0.7)
            if b.crest then b.crest:SetDesaturated(not on); b.crest:SetAlpha(on and 1 or 0.6) end
        end
    end
    FGT.factionSeg = seg
end

-- Search box, top right of the Library header. Filters as you type by
-- goal name, short name and category, within the selected chip.
do
    local box = CreateFrame("EditBox", nil, fp, "BackdropTemplate")
    box:SetHeight(22)
    box:SetPoint("TOPLEFT", fp, "TOPLEFT", 10, -10)
    box:SetPoint("TOPRIGHT", fp, "TOPRIGHT", -10, -10)
    Etch(box, STYLE.row, 10) -- the same etched edge as the buttons and cards
    box:SetAutoFocus(false)
    FGT.RegisterFont(box, "body", 11, "")
    box:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3])
    box:SetTextInsets(22, 20, 0, 0)
    box:SetMaxLetters(40)

    local glass = box:CreateTexture(nil, "OVERLAY")
    glass:SetTexture(FGT.Icon("search-white")) -- tinted like the hint text
    glass:SetSize(13, 13)
    glass:SetPoint("LEFT", 6, -1)
    glass:SetVertexColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])

    local hint = NewFontString(box, 11, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    hint:SetPoint("LEFT", 22, 0)
    hint:SetText("Search goals")

    local clear = CreateFrame("Button", nil, box)
    clear:SetSize(16, 16)
    clear:SetPoint("RIGHT", -4, 0)
    -- grey X, tinted like the hint text; white on hover
    clear.icon = clear:CreateTexture(nil, "ARTWORK")
    clear.icon:SetSize(10, 10)
    clear.icon:SetPoint("CENTER", 0, 0)
    clear.icon:SetTexture(FGT.Icon("close-white"))
    clear.icon:SetVertexColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    clear:SetScript("OnEnter", function(self) self.icon:SetVertexColor(1, 1, 1) end)
    clear:SetScript("OnLeave", function(self) self.icon:SetVertexColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3]) end)
    clear:SetScript("OnClick", function() box:SetText(""); box:ClearFocus() end)
    clear:Hide()

    box:SetScript("OnTextChanged", function(self)
        local q = (self:GetText() or ""):lower():match("^%s*(.-)%s*$")
        FGT.libSearch = q
        hint:SetShown(q == "" and not self:HasFocus())
        clear:SetShown(q ~= "")
        libScroll.scroll:SetVerticalScroll(0)
        LayoutLibrary()
    end)
    box:SetScript("OnEditFocusGained", function(self) hint:Hide(); self:SetBackdropBorderColor(C.GOLD2[1], C.GOLD2[2], C.GOLD2[3], 1) end)
    box:SetScript("OnEditFocusLost", function(self)
        hint:SetShown((self:GetText() or "") == "")
        self:SetBackdropBorderColor(STYLE.row.edge[1], STYLE.row.edge[2], STYLE.row.edge[3], 1)
    end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    FGT.libSearch = ""
    FGT.searchBox = box
end

-- Search and faction rules, applied on top of the chip filter.
-- Goals this client can show at all (before any filter).
function LF.Available(goal, allowChild)
    if goal.plannerOwner then return false end
    if goal.libraryChild and not allowChild then return false end
    -- Forever-only goals can't be earned on Classic Era.
    if goal.forever == "new" and not FGT.isForever then return false end
    if goal.needs == "stats" and not FGT.HasStats() then return false end -- no Statistics window
    if goal.needs == "forever" and not FGT.isForever then return false end -- Forever-only items
    if goal.needs == "campfire" and not (FGT.isForever and FGT.CampfireReady()) then return false end -- until we can count them
    return true
end
function LF.SearchMatch(goal)
    local q = FGT.libSearch
    if not q or q == "" then return true end
    local hay = (goal.name .. " " .. (goal.short or "") .. " " .. (goal.category or "") .. " " .. (goal.faction or "")):lower()
    if goal.armorParent then
        local parent = FGT.GoalById(goal.armorParent)
        if parent then hay = hay .. " " .. parent.name:lower() end
    end
    if goal.partOf then hay = hay .. " " .. goal.partOf.name:lower() end
    for _, child in ipairs(goal.armorChildren or {}) do hay = hay .. " " .. child.name:lower() end
    return hay:find(q, 1, true) ~= nil
end
-- The filters (not the category) that hide a goal, as tag names; empty
-- when none do.
function LF.Blockers(goal)
    local out = {}
    local on = LF.On(goal)
    -- (the faction filter hides added goals too: an added goal used to stay listed whatever the
    -- filter said, so Horde showed the Alliance PvP goals you had added. Karl, 2026-10-15)
    if goal.faction then
        local want = FGT.factionSeg.Current()
        if want ~= "Both" and goal.faction ~= want then out[#out + 1] = want end
    end
    if LF.show == "added" and not on then out[#out + 1] = "Added" end
    if LF.show == "notadded" and on then out[#out + 1] = "Not added" end
    if LF.newOnly and not FGT.HasForeverNew(goal) then out[#out + 1] = "New & Updated" end
    if not FGT.GoalFits(goal, LF.Who()) then out[#out + 1] = "For: " .. (LF.forDrop:LabelFor(LF.forWho) or "") end
    return out
end
function FGT.LibraryVisible(goal)
    return LF.Available(goal) and #LF.Blockers(goal) == 0 and LF.SearchMatch(goal)
end
-- Can this client offer the goal at all (class sets included, search ignored)? The Gear Planner
-- links items to Library goals with it.
function FGT.LibraryAvailable(goal) return LF.Available(goal, true) end

local function CurrentFilter()
    for _, f in ipairs(FILTERS) do if f.key == libFilter then return f end end
    return FILTERS[1]
end

-- Armor collections hold one set per class. With a class (or My
-- character) picked, the Library lists that class's sets as their own
-- cards; with Anyone it keeps the collections.
LF.TIERS = {
    set_dungeon1 = { 1, "Dungeon Set 1" }, set_dungeon2 = { 2, "Dungeon Set 2" },
    set_tier1 = { 3, "Tier 1" }, set_tier2 = { 4, "Tier 2" }, set_tier25 = { 5, "Tier 2.5" },
    tier3 = { 6, "Tier 3" }, set_forever_raid = { 2.5, "Forever Raid" },
}
function LF.Tier(goal)
    local t = goal.armorParent and LF.TIERS[goal.armorParent]
    if t then return t[1], t[2] end
    if goal.armorParent and goal.armorParent:match("^pvp_set_") then return 8, "PvP Set" end
    return 0, nil
end
-- Where a set falls in a character's journey: Dungeon Sets, Tier 1 to 3,
-- then Forever's raid sets and PvP; one-off sets slot in by level. Other
-- goals are 100 (after the sets).
function FGT.SetOrder(goal)
    local t = LF.TIERS[goal.id]
    if t then return t[1] end
    local n = LF.Tier(goal)
    if n > 0 then return n end
    local one = { set_viper = 0.5, set_violet_sorcerer = 1.5 }
    return one[goal.id] or 100
end
function LF.Flat()
    local who = LF.Who()
    return who and who.class and who or nil
end
-- A group part made for one race (Epic Racial Mounts) pulls out as its own
-- card for My character. The card stands for that part: adding it picks
-- the part, just like its row under Choose.
LF.partGoals = {}
function LF.PartGoal(goal, si)
    local section = goal.sections[si]
    local key = goal.id .. "#" .. si
    if not LF.partGoals[key] then
        local faction = section.faction or goal.faction
        for _, piece in ipairs(section.pieces or {}) do
            faction = faction or (piece.auto and piece.auto.forFaction)
        end
        LF.partGoals[key] = { id = key, partOf = goal, partKey = si, icon = section.icon,
            name = section.name:match(" %- (.+)$") or section.name,
            partLabel = (section.name:match("^(.-) %- ") or "") .. " epic mount",
            category = goal.category, difficulty = goal.difficulty, faction = faction, needs = goal.needs,
            timeEstimate = goal.timeEstimate, forever = section.forever or goal.forever,
            itemQuality = goal.itemQuality }
    end
    return LF.partGoals[key]
end
function LF.RacePart(goal, race)
    if not (race and goal.group and goal.sections) then return nil end
    for si, section in ipairs(goal.sections) do
        if section.forever ~= "new" or FGT.isForever then
            for _, piece in ipairs(section.pieces or {}) do
                if piece.skipIfRace == race or (piece.auto and piece.auto.forRace == race) then
                    return LF.PartGoal(goal, si)
                end
            end
        end
    end
end

local function FilterMatches(f, goal)
    if f.key == "all" then return true end
    if f.match then return goal.category:find(f.match) ~= nil end
    -- the Field Marshal and Warlord armor sets are PvP goals that also read as item sets (Karl, 2026-10-15)
    if f.key == "Item Set" and goal.id:find("^pvp_set_") then return true end
    return goal.category == f.key
end

-- The goals a category shows under every other filter.
function LF.Results(f)
    local flat = LF.Flat()
    local out = {}
    for _, g in ipairs(FGT.goals) do
        local part = flat and flat.race and LF.RacePart(g, flat.race)
        if LF.newOnly and g.armorChildren then
            for _, child in ipairs(g.armorChildren) do
                if FilterMatches(f, child) and LF.Available(child, true)
                    and #LF.Blockers(child) == 0 and LF.SearchMatch(child) then out[#out + 1] = child end
            end
        elseif LF.newOnly and g.group and g.sections then
            for si, section in ipairs(g.sections) do
                if FGT.ForeverWord(section) or FGT.ForeverWord(g) then
                    local pg = LF.PartGoal(g, si)
                    if FilterMatches(f, pg) and LF.Available(pg, true)
                        and #LF.Blockers(pg) == 0 and LF.SearchMatch(pg) then out[#out + 1] = pg end
                end
            end
        elseif part then
            if FilterMatches(f, g) and LF.Available(g) and #LF.Blockers(part) == 0 and LF.SearchMatch(part) then
                out[#out + 1] = part
            end
        elseif flat and g.armorChildren then
            for _, child in ipairs(g.armorChildren) do
                if child.armorClass and child.armorClass:upper() == flat.class and FilterMatches(f, child)
                    and LF.Available(child, true) and #LF.Blockers(child) == 0 and LF.SearchMatch(child) then
                    out[#out + 1] = child
                end
            end
        elseif FilterMatches(f, g) and FGT.LibraryVisible(g) then
            out[#out + 1] = g
        end
    end
    -- sets read as a progression (Dungeon 1 ... Tier 3, PvP); the rest A to Z
    table.sort(out, function(a, b)
        local ra, rb = LF.Tier(a), LF.Tier(b)
        if ra ~= rb then return ra < rb end
        return a.name < b.name
    end)
    return out
end

-- One card per goal in the catalog: icon, name, category / difficulty /
-- time, a progress bar, and an Add / Remove button on the right.
local CARD_H = 64
local libCards = {}
FGT.libCards = libCards -- for FGT.ApplyTargets (outside this block)

local libExpanded = {}

-- Sets the Library view from outside (demo mode): a filter chip and,
-- optionally, one group goal with its parts list open.
function FGT.SetLibraryView(filterKey, expandId)
    -- (demo scenes still name the old "added" / "new" chips)
    LF.show, LF.newOnly, LF.forWho = "all", false, "any"
    if filterKey == "added" then LF.show = "added"; filterKey = "all" end
    if filterKey == "new" then LF.newOnly = true; filterKey = "all" end
    libFilter = filterKey or "all"
    LF.forDrop:SetValue("any")
    LF.faction, LF.autoFaction = nil, nil
    LF.sort = "alpha"; LF.sortDrop:SetValue("alpha")
    LF.sortDesc = false; LF.sortDir:SetReversed(false)
    if FGT.searchBox and FGT.searchBox:GetText() ~= "" then FGT.searchBox:SetText("") end
    for k in pairs(libExpanded) do libExpanded[k] = nil end
    if expandId then libExpanded[expandId] = true end
    libScroll.scroll:SetVerticalScroll(0)
end


-- The filter column: search on top, then Show, New & Updated (Forever),
-- For, Faction and the categories with live counts, then Reset filters.
function LF.Paint()
    for _, b in ipairs(LF.showButtons) do
        local on = LF.show == b.key
        b:SetEtch(on and STYLE.rowSel or STYLE.button)
        local c = on and C.TITLE or C.INK2
        b.text:SetTextColor(c[1], c[2], c[3])
    end
    if LF.newSwitch then LF.newSwitch:Refresh() end
    FGT.factionSeg.Refresh()
    LF.showLabel.dot:SetShown(LF.show ~= "all")
    LF.forLabel.dot:SetShown(LF.forWho ~= "any")
    LF.factionLabel.dot:SetShown(FGT.factionSeg.Current() ~= "Both")
    LF.catLabel.dot:SetShown(libFilter ~= "all")
    LF.reset:SetShown(LF.Active())
end
function LF.Layout()
    if not LF.forDrop.options[1] then LF.ForOptions() end
    if LF.newRow and not LF.newSwitch and FGT.NewToggle then
        LF.newSwitch = FGT.NewToggle(LF.newRow, { look = "blue",
            get = function() return LF.newOnly end,
            set = function(on) LF.newOnly = on; Refilter() end })
        LF.newSwitch:ClearAllPoints()
        LF.newSwitch:SetPoint("RIGHT", LF.newRow, "RIGHT", 0, 0)
    end
    fpScroll.scroll:ClearAllPoints()
    fpScroll.scroll:SetPoint("TOPLEFT", fp, "TOPLEFT", 8, -40)
    fpScroll.scroll:SetPoint("BOTTOMRIGHT", fp, "BOTTOMRIGHT", -14, 8)
    local w = math.max(120, fp:GetWidth() - 22)
    fc:SetWidth(w)
    local y = 6
    local function Label(fs)
        fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", fc, "TOPLEFT", 2, -y)
        y = y + 15
    end
    local function Across(buttons)
        local n, gap = #buttons, 4
        local bw = (w - gap * (n - 1)) / n
        for i, b in ipairs(buttons) do
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", fc, "TOPLEFT", (i - 1) * (bw + gap), -y)
            b:SetWidth(bw)
        end
        y = y + 22 + 14
    end
    local function Full(f)
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", fc, "TOPLEFT", 0, -y)
        f:SetWidth(w)
        y = y + 22 + 14
    end
    Label(LF.showLabel)
    LF.reset:ClearAllPoints()
    LF.reset:SetPoint("RIGHT", LF.showLabel, "LEFT", w - 2, 0)
    LF.reset:SetWidth(LF.reset.text:GetStringWidth() + 4)
    Across(LF.showButtons)
    if LF.newRow then y = y - 4; Full(LF.newRow) end
    Label(LF.forLabel)
    Full(LF.forDrop)
    Label(LF.factionLabel)
    Across(FGT.factionSeg.buttons)
    Label(LF.catLabel)
    -- category choices with live counts under every other filter
    local opts = {}
    for i, f in ipairs(FILTERS) do
        opts[i] = { key = f.key, label = f.label, count = #LF.Results(f) }
    end
    LF.catDrop:SetOptions(opts)
    LF.catDrop:SetValue(libFilter)
    Full(LF.catDrop)
    fc:SetHeight(y)
    fpScroll:Update()
    LF.Paint()
end
fpScroll:Finalize()

local function AfterSelectionChange(goal, nowActive)
    if LF.batch then
        LF.batch.first = LF.batch.first or (nowActive and goal) or nil
        return
    end
    LayoutGoalList()
    if nowActive and not selectedId then
        SelectGoal(goal.id)
    elseif not nowActive and selectedId == goal.id then
        SelectGoal(nil)
    elseif selectedId then
        SelectGoal(selectedId, true)
    end
    RefreshOverall()
    LayoutLibrary()
    if FGT.RefreshPopout then FGT.RefreshPopout() end
end

local function SetPartActive(goal, key, on)
    if goal.armorChildren then
        local child = FGT.SetArmorPartActive(goal, key, on)
        AfterSelectionChange(child, on)
        return
    end
    local sel = ForeverGoalTrackerDB.activeParts[goal.id] or {}
    ForeverGoalTrackerDB.activeParts[goal.id] = sel
    sel[key] = on or nil
    AfterSelectionChange(goal, IsActive(goal))
end

local function SetGoalActive(goal, on)
    if goal.armorChildren then
        local first
        for _, part in ipairs(FGT.GroupParts(goal)) do
            local child = FGT.SetArmorPartActive(goal, part.key, on)
            first = first or child
        end
        AfterSelectionChange(first, on)
        return
    end
    if goal.group then
        local sel = {}
        if on then
            for _, part in ipairs(FGT.GroupParts(goal)) do sel[part.key] = true end
        end
        ForeverGoalTrackerDB.activeParts[goal.id] = sel
        AfterSelectionChange(goal, on)
        return
    end
    -- a goal that keeps a tally (Tallies.lua) starts it at zero when added and drops it when removed
    if on and not ForeverGoalTrackerDB.active[goal.id] then
        if FGT.TallyStart then FGT.TallyStart(goal) end
    elseif not on and FGT.TallyStop then
        FGT.TallyStop(goal)
    end
    ForeverGoalTrackerDB.active[goal.id] = on or nil
    if goal.id == "social_chests" then FGT.WatchCasts() end -- the cast watcher runs only while it is added
    if LF.batch then
        LF.batch.first = LF.batch.first or (on and goal) or nil
        return
    end
    LayoutGoalList()
    if on and not selectedId then
        SelectGoal(goal.id)
    elseif not on and selectedId == goal.id then
        SelectGoal(nil)
    elseif selectedId then
        SelectGoal(selectedId, true)
    end
    RefreshOverall()
    LayoutLibrary()
    if FGT.RefreshPopout then FGT.RefreshPopout() end
end
-- The Gear Planner adds and checks Library goals the same way the Library and goal links do.
FGT.SetGoalActive, FGT.IsGoalActive = SetGoalActive, IsActive
-- a new catch (Tallies.lua): the open goal's page shows the new count
function FGT.RefreshTallies()
    local g = selectedId and FGT.GoalById(selectedId)
    if g and g.tally and main:IsShown() then SelectGoal(selectedId, true) end
end

-- ============================================================
-- Right-click menu on a My Goals card: favorite / unfavorite the goal,
-- or remove it from the tracker (its progress is kept). Styled like the
-- sort menu; any click outside closes it.
-- ============================================================
function FGT.CloseGoalMenu()
    local M = FGT.goalMenu
    if M then
        M:Hide()
        M.catcher:Hide()
    end
end

function FGT.OpenGoalMenu(card)
    local M = FGT.goalMenu
    if not M then
        M = CreateFrame("Frame", nil, main, "BackdropTemplate")
        M:SetFrameLevel(main:GetFrameLevel() + 60)
        M:SetClampedToScreen(true)
        M:SetWidth(180)
        Etch(M, { top = { 0.10, 0.09, 0.08 }, bottom = { 0.03, 0.03, 0.03 }, edge = { 0.78, 0.61, 0.10, 1 } }, 12)
        M:EnableMouse(true)
        M.catcher = CreateFrame("Button", nil, main)
        M.catcher:SetAllPoints(main)
        M.catcher:SetFrameLevel(main:GetFrameLevel() + 55)
        M.catcher:RegisterForClicks("AnyUp")
        M.catcher:SetScript("OnClick", FGT.CloseGoalMenu)
        M.rows = {}
        for i = 1, 6 do
            local row = CreateFrame("Button", nil, M)
            row:SetHeight(MENU_ROW)
            row.hl = row:CreateTexture(nil, "BACKGROUND")
            row.hl:SetTexture(SOLID)
            row.hl:SetAllPoints(row)
            ApplyHGradient(row.hl, C.ACCENT, C.ACCENT, 0.18, 0.02)
            row.hl:Hide()
            row.icon = row:CreateTexture(nil, "ARTWORK") -- Karl's UI icons
            row.icon:SetSize(13, 13)
            row.icon:SetPoint("LEFT", row, "LEFT", 7, 0)
            row.label = NewFontString(row, 11, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
            row.label:SetPoint("LEFT", row, "LEFT", 27, 0)
            row:SetScript("OnEnter", function(self) self.hl:Show() end)
            row:SetScript("OnLeave", function(self) self.hl:Hide() end)
            M.rows[i] = row
        end
        -- 1: favorite toggle
        M.rows[1]:SetScript("OnClick", function()
            local id = M.goal.id
            local favs = ForeverGoalTrackerDB.favorites
            favs[id] = (not favs[id]) or nil
            FGT.CloseGoalMenu()
            LayoutGoalList()
            RefreshGoalList()
        end)
        -- 2: remove from My Goals
        M.rows[2].label:SetText("Remove from My Goals")
        M.rows[2].icon:SetTexture(FGT.Icon("trash"))
        M.rows[1].icon:SetTexture(FGT.Icon("star"))
        M.rows[3].icon:SetTexture(FGT.Icon("pencil"))
        M.rows[2].label:SetTextColor(1.00, 0.50, 0.42)
        M.rows[2]:SetScript("OnClick", function()
            local goal = M.goal
            FGT.CloseGoalMenu()
            ForeverGoalTrackerDB.favorites[goal.id] = nil
            SetGoalActive(goal, false)
        end)
        -- 3: edit goal: change its target (goals built on one number, like gold)
        M.rows[3].label:SetText("Edit goal")
        M.rows[3]:SetScript("OnClick", function()
            local goal = M.goal
            FGT.CloseGoalMenu()
            if FGT.OpenTargetCard then FGT.OpenTargetCard(goal) end
        end)
        M.rows[4].label:SetText("Pop out steps")
        M.rows[4].icon:SetTexture(FGT.Icon("pop-out")) -- the goal page's pop-out arrow, not the chain link
        M.rows[4]:SetScript("OnClick", function()
            local goal = M.goal
            FGT.CloseGoalMenu()
            if FGT.Popout then FGT.Popout:Open(goal.id) end
        end)
        M.rows[5].label:SetText("Send feedback")
        M.rows[5].icon:SetTexture(FGT.Icon("bug-gold"))
        M.rows[5]:SetScript("OnClick", function()
            local goal = M.goal
            FGT.CloseGoalMenu()
            if FGT.Feedback then FGT.Feedback.Open({ goalId = goal.id, about = goal.short or goal.name }) end
        end)
        -- 6: a Gear Planner set's goal opens its set in the planner, on the character that owns it
        M.rows[6].label:SetText("Open in Gear Planner")
        M.rows[6].icon:SetTexture(FGT.Icon("plan-my-gear-helm"))
        M.rows[6]:SetScript("OnClick", function()
            local goal = M.goal
            FGT.CloseGoalMenu()
            if FGT.OpenGearSet then FGT.OpenGearSet(goal) end
        end)
        -- new frames start shown
        M:Hide()
        M.catcher:Hide()
        FGT.goalMenu = M
    end

    M.goal = card.goal
    local fav = ForeverGoalTrackerDB.favorites[card.goal.id]
    M.rows[1].label:SetText(fav and "Remove from favorites" or "Add to favorites")
    -- open in Gear Planner (a planner set's goal), favorite, pop out, edit goal (when the goal has
    -- a target), feedback, remove last
    local planner = card.goal.plannerOwner ~= nil and FGT.OpenGearSet ~= nil
    local order = { M.rows[1], M.rows[4] }
    if planner then table.insert(order, 1, M.rows[6]) end
    M.rows[6]:SetShown(planner)
    if card.goal.target then table.insert(order, M.rows[3]) end
    table.insert(order, M.rows[5])
    table.insert(order, M.rows[2])
    M.rows[3]:SetShown(card.goal.target ~= nil)
    for i, row in ipairs(order) do
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", M, "TOPLEFT", 4, -4 - (i - 1) * MENU_ROW)
        row:SetPoint("TOPRIGHT", M, "TOPRIGHT", -4, -4 - (i - 1) * MENU_ROW)
    end
    M:SetHeight(#order * MENU_ROW + 8)

    -- open at the cursor
    local x, y = GetCursorPosition()
    local scale = M:GetEffectiveScale()
    M:ClearAllPoints()
    M:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale, y / scale)
    M:Show()
    M.catcher:Show()
end

-- A right-click menu like the goal cards' for other lists (the Gear Planner's set cards):
-- items are { label, icon, color, onClick, confirm }, or texture (a game icon) in place of icon and
-- checked (a gold check: the current choice). An item with `confirm` asks once ("Click
-- again to delete") before it runs. Any click outside closes it.
function FGT.CloseListMenu()
    local M = FGT.listMenu
    if M then M:Hide(); M.catcher:Hide() end
end
function FGT.OpenListMenu(items)
    local M = FGT.listMenu
    if not M then
        M = CreateFrame("Frame", nil, main, "BackdropTemplate")
        M:SetFrameLevel(main:GetFrameLevel() + 60)
        M:SetClampedToScreen(true)
        M:SetWidth(180)
        Etch(M, { top = { 0.10, 0.09, 0.08 }, bottom = { 0.03, 0.03, 0.03 }, edge = { 0.78, 0.61, 0.10, 1 } }, 12)
        M:EnableMouse(true)
        M.catcher = CreateFrame("Button", nil, main)
        M.catcher:SetAllPoints(main)
        M.catcher:SetFrameLevel(main:GetFrameLevel() + 55)
        M.catcher:RegisterForClicks("AnyUp")
        M.catcher:SetScript("OnClick", FGT.CloseListMenu)
        M.rows = {}
        FGT.listMenu = M
    end
    for i, item in ipairs(items) do
        local row = M.rows[i]
        if not row then
            row = CreateFrame("Button", nil, M)
            row:SetHeight(MENU_ROW)
            row.hl = row:CreateTexture(nil, "BACKGROUND")
            row.hl:SetTexture(SOLID)
            row.hl:SetAllPoints(row)
            ApplyHGradient(row.hl, C.ACCENT, C.ACCENT, 0.18, 0.02)
            row.hl:Hide()
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(13, 13)
            row.icon:SetPoint("LEFT", row, "LEFT", 7, 0)
            row.label = NewFontString(row, 11, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
            row.label:SetPoint("LEFT", row, "LEFT", 27, 0)
            row.check = row:CreateTexture(nil, "ARTWORK")
            row.check:SetTexture(FGT.Icon("check"))
            row.check:SetSize(11, 11)
            row.check:SetPoint("RIGHT", row, "RIGHT", -8, 0)
            row.check:SetVertexColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
            row:SetScript("OnEnter", function(self) self.hl:Show() end)
            row:SetScript("OnLeave", function(self) self.hl:Hide() end)
            row:SetScript("OnClick", function(self)
                local it = self.item
                if it.confirm and not self.armed then
                    self.armed = true
                    self.label:SetText(it.confirm)
                    return
                end
                FGT.CloseListMenu()
                if it.onClick then it.onClick() end
            end)
            M.rows[i] = row
        end
        row.item, row.armed = item, nil
        row.label:SetText(item.label)
        local c = item.color or C.TEXT
        row.label:SetTextColor(c[1], c[2], c[3])
        row.icon:SetTexture(item.texture or FGT.Icon(item.icon))
        if item.texture then row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) else row.icon:SetTexCoord(0, 1, 0, 1) end
        row.check:SetShown(item.checked and true or false)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", M, "TOPLEFT", 4, -4 - (i - 1) * MENU_ROW)
        row:SetPoint("TOPRIGHT", M, "TOPRIGHT", -4, -4 - (i - 1) * MENU_ROW)
        row:Show()
    end
    for i = #items + 1, #M.rows do M.rows[i]:Hide() end
    M.count = #items
    M:SetHeight(#items * MENU_ROW + 8)
    local x, y = GetCursorPosition()
    local scale = M:GetEffectiveScale()
    M:ClearAllPoints()
    M:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale, y / scale)
    M:Show()
    M.catcher:Show()
end
FGT.MENU_DANGER = { 1.00, 0.50, 0.42 } -- the goal menu's red for Remove and Delete

-- ============================================================
-- Goal link card: clicking a goal link in a step or tip opens a small
-- card for that goal (icon, name, what it is) with "+ Add to My Goals",
-- or "Open goal" once it's on your tracker. Clicking anywhere else
-- closes it, like the right-click menu.
-- ============================================================
function FGT.CloseLinkCard()
    local L = FGT.linkCard
    if L then L:Hide(); L.catcher:Hide() end
end

function FGT.OpenLinkCard(id)
    local goal = FGT.GoalById(id)
    if not goal then return end
    local L = FGT.linkCard
    if not L then
        L = CreateFrame("Frame", nil, main, "BackdropTemplate")
        L:SetFrameLevel(main:GetFrameLevel() + 60)
        L:SetClampedToScreen(true)
        L:SetWidth(270)
        Etch(L, { top = { 0.10, 0.09, 0.08 }, bottom = { 0.03, 0.03, 0.03 }, edge = { 0.78, 0.61, 0.10, 1 } }, 12)
        L:EnableMouse(true)
        L.catcher = CreateFrame("Button", nil, main)
        L.catcher:SetAllPoints(main)
        L.catcher:SetFrameLevel(main:GetFrameLevel() + 55)
        L.catcher:RegisterForClicks("AnyUp")
        L.catcher:SetScript("OnClick", FGT.CloseLinkCard)

        L.icon = NewIcon(L, 36)
        L.icon:SetPoint("TOPLEFT", 12, -12)
        L.tag = NewFontString(L, 9, "", C.ACCENT[1], C.ACCENT[2], C.ACCENT[3])
        L.tag:SetPoint("TOPLEFT", L.icon, "TOPRIGHT", 10, -1)
        L.name = NewTitleString(L, 13)
        L.name:SetPoint("TOPLEFT", L.tag, "BOTTOMLEFT", 0, -3)
        L.name:SetPoint("RIGHT", L, "RIGHT", -12, 0)
        L.name:SetJustifyH("LEFT")
        L.name:SetWordWrap(true)
        L.note = NewFontString(L, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
        L.note:SetJustifyH("LEFT")
        L.note:SetWordWrap(true)
        L.note:SetWidth(270 - 24)

        L.btn = CreateFrame("Button", nil, L, "BackdropTemplate")
        L.btn:SetSize(150, 24)
        Etch(L.btn, STYLE.button, 10)
        L.btn.text = NewFontString(L.btn, 11, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
        L.btn.text:SetPoint("CENTER")
        -- gold like "Find your next goal" while it adds; plain for Open goal
        function L.btn:Style(hover)
            if self.gold then
                self:SetEtch(STYLE.rowSel)
                local c = hover and { 1, 1, 1 } or C.TITLE
                self.text:SetTextColor(c[1], c[2], c[3])
            else
                self:SetEtch(hover and STYLE.btnHover or STYLE.button)
                self.text:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3])
            end
        end
        L.btn:SetScript("OnEnter", function(self) self:Style(true) end)
        L.btn:SetScript("OnLeave", function(self) self:Style(false) end)
        L.btn:SetScript("OnClick", function()
            local g = L.goal
            if IsActive(g) then
                -- already tracked: take you to it
                main:Show()
                FGT.CloseLinkCard()
                if FGT.ShowTab then FGT.ShowTab("tracker") end
                SelectGoal(g.id)
            else
                -- done: close the card, the chat line confirms it
                FGT.CloseLinkCard()
                GameTooltip:Hide()
                SetGoalActive(g, true)
                print(TAG .. g.name .. " added to My Goals.")
            end
        end)
        -- a slow shine around the card, and the "Help me get started" gold
        -- comet on Add while the goal isn't on your list (Karl)
        FGT.AddBorderComet(L, 2, 0.4, 9)
        FGT.AddBorderComet(L.btn, 2, 0.9, 6) -- its own slow lap: copying the big button's speed raced on this small one
        L.btn.comet.width = 1 -- a thinner line on this small button (Karl)
        -- new frames start shown: hide them so the first open is placed
        -- at the cursor below (it took three clicks to open before)
        L:Hide()
        L.catcher:Hide()
        FGT.linkCard = L
    end

    local popupParent = FGT.Popout and FGT.Popout.open and not main:IsShown() and FGT.Popout.frame or main
    L:SetParent(popupParent)
    L:SetFrameLevel(popupParent:GetFrameLevel() + 60)
    L.catcher:SetParent(popupParent)
    L.catcher:ClearAllPoints(); L.catcher:SetAllPoints(popupParent)
    L.catcher:SetFrameLevel(popupParent:GetFrameLevel() + 55)
    L.goal = goal
    local catColor = FGT.categoryColors[goal.category] or C.ACCENT
    L.icon:SetIcon(FGT.GoalIcon(goal), catColor)
    L.tag:SetText(string.upper(goal.category)
        .. (goal.faction and ("  \194\183  " .. string.upper(goal.faction) .. " ONLY") or ""))
    L.tag:SetTextColor(catColor[1], catColor[2], catColor[3])
    L.name:SetText(goal.name)
    L.nameShown = nil -- (the gradient ticker repaints it)
    L.note:ClearAllPoints()
    L.note:SetPoint("TOPLEFT", L, "TOPLEFT", 12, -12 - math.max(36, 16 + L.name:GetStringHeight()) - 10)
    L.note:SetText(goal.note or "")
    local active = IsActive(goal)
    L.btn.text:SetText(active and "Open goal" or "+ Add to My Goals")
    L.btn.comet.on = not active
    L.btn.comet.vis = active and 0 or 1 -- no fade on open
    L.btn.gold = not active
    L.btn:Style(L.btn:IsMouseOver())
    L.btn:ClearAllPoints()
    L.btn:SetPoint("TOPLEFT", L.note, "BOTTOMLEFT", 0, -12)
    L:SetHeight(12 + math.max(36, 16 + L.name:GetStringHeight()) + 10 + L.note:GetStringHeight() + 12 + 24 + 12)

    -- open at the cursor (first time) and stay put while it updates
    if not L:IsShown() then
        local x, y = GetCursorPosition()
        local scale = L:GetEffectiveScale()
        L:ClearAllPoints()
        L:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale + 8, y / scale - 8)
    end
    L:Show()
    L.catcher:Show()
end

-- Label alone: dead center. Label + checkmark: center the pair, i.e.
-- shift the label right by half the checkmark's width (12px + 4px gap).
local function CenterCardLabel(card)
    card.btnText:ClearAllPoints()
    card.btnText:SetPoint("CENTER", card.btn, "CENTER", card.btnCheck:IsShown() and 8 or 0, 0)
end

local function StyleCardButtonInner(card)
    local goal = card.goal
    local hover = card.btn:IsMouseOver()
    local on = LF.On(goal)
    if goal.group then
        local n, total = FGT.SelectedPartCount(goal), #FGT.GroupParts(goal)
        on = (n == total)
        if n > 0 and n < total then
            card.btn:SetEtch(hover and STYLE.btnHover or STYLE.button)
            card.btnText:SetText("+ Add rest")
            card.btnText:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3])
            card.btnCheck:Hide()
            return
        end
    end
    -- a tracked goal that's finished says Complete, in green
    local d, t = LF.Progress(goal)
    local done = on and t > 0 and d >= t
    -- gold check; the grey one tinted green once it's done
    card.btnCheck:SetTexture(FGT.Icon(done and "check-white" or "check"))
    if done then
        card.btnCheck:SetVertexColor(C.DONE[1], C.DONE[2], C.DONE[3])
    else
        card.btnCheck:SetVertexColor(1, 1, 1)
    end
    if done and not hover then
        card.btn:SetEtch(STYLE.done)
        card.btnText:SetText("Complete")
        card.btnText:SetTextColor(0.62, 0.95, 0.50)
        card.btnCheck:Show()
    elseif on then
        card.btn:SetEtch(hover and STYLE.dangerHv or STYLE.rowSel)
        card.btnText:SetText(hover and (goal.group and "Remove all" or "Remove") or "Added")
        card.btnText:SetTextColor(1, hover and 0.8 or 0.85, hover and 0.8 or 0.3)
        card.btnCheck:SetShown(not hover)
    else
        card.btn:SetEtch(hover and STYLE.btnHover or STYLE.button)
        card.btnText:SetText(goal.group and "+ Add all" or "+ Add")
        card.btnText:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3])
        card.btnCheck:Hide()
    end
end

local function StyleCardButton(card)
    StyleCardButtonInner(card)
    CenterCardLabel(card)
end

-- Add or remove a Library goal: the card's button and the preview's.
function LF.ToggleGoal(goal)
    if goal.partOf then
        SetPartActive(goal.partOf, goal.partKey, not LF.On(goal))
    elseif goal.group then
        local all = FGT.SelectedPartCount(goal) == #FGT.GroupParts(goal)
        SetGoalActive(goal, not all)
    else
        SetGoalActive(goal, not IsActive(goal))
    end
end

-- A left click on a card (LibraryPreview.lua): a click released elsewhere doesn't count.
function LF.CardClick(card, frame, button)
    if button == "LeftButton" and frame:IsMouseOver() and FGT.LibraryPreview then
        FGT.LibraryPreview:CardClick(card.goal)
    end
end

-- The magnifying glass says a click previews: shown while the mouse is on the card but not its
-- buttons. Only the glass is touched here: the text always keeps room for it, so nothing shifts.
LF.cards = libCards -- (for the checks in tools/check.py)
function LF.SyncPreviewGlyph(card)
    local preview = FGT.LibraryPreview
    local on = (preview and preview.canOpen and card:IsMouseOver() and not card.btn:IsMouseOver()
        and not (card.pick and card.pick:IsMouseOver())) and true or false
    if card.glyphOn == on then return end
    card.glyphOn = on
    card.previewGlyph:SetShown(on)
end
-- After a layout: the next frame, once the cards have settled, the glass finds the mouse again.
function LF.QueueGlyphSync()
    if LF.glyphQueued then return end
    LF.glyphQueued = true
    C_Timer.After(0, function()
        LF.glyphQueued = false
        for _, card in pairs(libCards) do
            if card:IsShown() then LF.SyncPreviewGlyph(card) end
        end
    end)
end

-- The previewed goal's card wears the selected style, as on My Goals.
function LF.PaintSelection()
    local preview = FGT.LibraryPreview
    for _, card in pairs(libCards) do
        local selected = preview and preview:IsSelected(card.goal) or false
        if card.previewSel ~= selected then
            card.previewSel = selected
            card.restStyle = selected and STYLE.rowSel or card.baseStyle or STYLE.row
            card:SetEtch(card.restStyle)
        end
    end
end

local function GetCard(goal)
    local card = libCards[goal.id]
    if card then return card end
    card = CreateFrame("Frame", nil, libScroll.content, "BackdropTemplate")
    card:SetHeight(CARD_H)
    Etch(card, STYLE.row, 12)
    card.goal = goal

    local catColor = FGT.categoryColors[goal.category] or C.ACCENT
    card.icon = NewIcon(card, 42)
    card.icon:SetPoint("LEFT", card, "LEFT", 10, 0)
    card.icon:SetIcon(FGT.GoalIcon(goal), catColor)
    card.baseRim = catColor -- finished cards swap it for grey
    card.iconCheck = card.icon:CreateTexture(nil, "OVERLAY", nil, 7)
    card.iconCheck:SetTexture(FGT.Icon("check-white"))
    card.iconCheck:SetSize(26, 26)
    card.iconCheck:SetPoint("CENTER", card.icon, "CENTER", 0, 0)
    card.iconCheck:SetVertexColor(C.DONE[1], C.DONE[2], C.DONE[3])
    card.iconCheck:Hide()
    -- an armor set's thumbnail: Ctrl-click tries on the whole set (like the goal page's big icon)
    if FGT.SetPreviewIds and FGT.SetPreviewIds(goal) then
        card.icon:EnableMouse(true)
        card.icon:SetScript("OnEnter", function(self)
            LF.SyncPreviewGlyph(card) -- (the thumbnail is still the card, not one of its buttons)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(card.goal.name, C.TITLE[1], C.TITLE[2], C.TITLE[3])
            GameTooltip:AddLine("Ctrl-click: try on the whole set", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
            GameTooltip:Show()
        end)
        card.icon:SetScript("OnLeave", function() LF.SyncPreviewGlyph(card); GameTooltip:Hide() end)
        card.icon:SetScript("OnMouseUp", function(self, button)
            if not FGT.PreviewSetClick(card.goal, button) then LF.CardClick(card, self, button) end
        end)
    end

    card.btn = CreateFrame("Button", nil, card, "BackdropTemplate")
    card.btn:SetSize(92, 26)
    card.btn:SetPoint("RIGHT", card, "RIGHT", -10, 0)
    Etch(card.btn, STYLE.button, 10)
    card.btnText = NewFontString(card.btn, 11, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
    card.btnText:SetPoint("CENTER", 0, 0)
    card.btnText:SetJustifyH("CENTER")
    card.btnCheck = card.btn:CreateTexture(nil, "OVERLAY")
    card.btnCheck:SetTexture(FGT.Icon("check"))
    card.btnCheck:SetSize(12, 12)
    card.btnCheck:SetPoint("RIGHT", card.btnText, "LEFT", -4, 0) -- room between check and word (Karl)
    card.btn:SetScript("OnEnter", function() StyleCardButton(card) end)
    card.btn:SetScript("OnLeave", function() StyleCardButton(card) end)
    card.btn:SetScript("OnClick", function() LF.ToggleGoal(goal) end)

    -- Group goals: a "Choose" toggle opens the list of parts below.
    if goal.group then
        card.pick = CreateFrame("Button", nil, card, "BackdropTemplate")
        card.pick:SetSize(78, 26)
        card.pick:SetPoint("RIGHT", card.btn, "LEFT", -6, 0)
        Etch(card.pick, STYLE.button, 10)
        card.pickText = NewFontString(card.pick, 11, "", C.INK2[1], C.INK2[2], C.INK2[3])
        card.pickText:SetPoint("CENTER", 0, 0)
        card.pickText:SetJustifyH("CENTER")
        card.pick:SetScript("OnEnter", function(self) self:SetEtch(STYLE.btnHover) end)
        card.pick:SetScript("OnLeave", function(self)
            self:SetEtch(libExpanded[goal.id] and STYLE.rowSel or STYLE.button)
        end)
        card.pick:SetScript("OnClick", function()
            libExpanded[goal.id] = not libExpanded[goal.id]
            LayoutLibrary()
        end)
        card.subs = {}
    end

    card.name = NewFontString(card, 13, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
    card.name:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 10, -1)
    card.name:SetPoint("RIGHT", card.pick or card.btn, "LEFT", -10, 0)
    card.name:SetWordWrap(false)
    card.name:SetText(goal.name)
    card.name:SetShadowColor(0, 0, 0, 1)
    card.name:SetShadowOffset(1, -1)

    local diffColor = FGT.difficultyColors[goal.difficulty] or C.SUBTEXT
    card.meta = NewFontString(card, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    card.meta:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -4)
    card.meta:SetPoint("RIGHT", card.pick or card.btn, "LEFT", -10, 0)
    card.meta:SetWordWrap(false)
    local _, tier = LF.Tier(goal)
    local catText = goal.partLabel and string.upper(goal.partLabel) or tier and (string.upper(tier) .. "  ·  " .. FGT.ArmorClassLabel(goal.armorClass) .. "|cff" .. HexColor(catColor))
        or string.upper(goal.category)
    card.metaBase = string.format("|cff%s%s|r  ·  |cff%s%s|r  ·  %s",
        HexColor(catColor), catText,
        HexColor(diffColor), string.upper(goal.difficulty or ""), goal.timeEstimate or "")
    if goal.faction then
        local fc = goal.faction == "Alliance" and "4d8cff" or "e8483c"
        card.metaBase = string.format("|cff%s%s|r  ·  ", fc, string.upper(goal.faction)) .. card.metaBase
    end
    card.metaPlain = card.metaBase
    card.meta:SetText(card.metaBase)

    card.previewGlyph = card:CreateTexture(nil, "OVERLAY")
    card.previewGlyph:SetTexture(FGT.Icon("preview-plus-white"))
    card.previewGlyph:SetSize(20, 20)
    card.previewGlyph:SetPoint("RIGHT", card.pick or card.btn, "LEFT", -8, 0)
    card.previewGlyph:Hide()
    card.name:SetPoint("RIGHT", card.pick or card.btn, "LEFT", -34, 0) -- (long text stays clear of the glass)
    card.meta:SetPoint("RIGHT", card.pick or card.btn, "LEFT", -34, 0)

    card.bar = NewBar(card, 4)
    card.bar:SetPoint("BOTTOMLEFT", card.icon, "BOTTOMRIGHT", 10, 1)
    card.bar:SetPoint("RIGHT", card.pick or card.btn, "LEFT", -10, 0)
    card.bar.label:Hide()
    -- Reuse the completion overlay frame; Library cards keep its wash hidden.
    FGT.AddCelebrationFX(card, 3, 56)

    -- hover the card for the full description
    card:EnableMouse(true)
    card:SetScript("OnMouseUp", function(self, button) LF.CardClick(self, self, button) end)
    card:SetScript("OnEnter", function(self)
        self:SetEtch(self.previewSel and STYLE.rowSel or STYLE.rowHover)
        LF.SyncPreviewGlyph(self)
        local preview = FGT.LibraryPreview
        if preview and preview.open then
            -- the drawer already says the rest: just what a click does, on the magnifying glass
            GameTooltip:SetOwner(self, "ANCHOR_NONE")
            GameTooltip:ClearAllPoints()
            GameTooltip:SetPoint("BOTTOM", self.previewGlyph, "TOP", 0, 6)
            GameTooltip:AddLine(preview:IsSelected(goal) and "Click: Hide preview" or "Click: Preview", C.TITLE[1], C.TITLE[2], C.TITLE[3])
            GameTooltip:Show()
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(goal.name, C.TITLE[1], C.TITLE[2], C.TITLE[3])
        if goal.note then GameTooltip:AddLine(goal.note, 0.9, 0.9, 0.9, true) end
        local fnote = FGT.ForeverNote(goal, true)
        if fnote then GameTooltip:AddLine(fnote, C.FOREVER[1], C.FOREVER[2], C.FOREVER[3], true) end
        local d, t = LF.Progress(goal) -- a card may stand for one part (LF.RacePart)
        GameTooltip:AddLine(string.format("%d of %d steps done", d, t), C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        if preview and preview.canOpen then GameTooltip:AddLine("Click: Preview", C.TITLE[1], C.TITLE[2], C.TITLE[3]) end
        GameTooltip:Show()
    end)
    card:SetScript("OnLeave", function(self)
        self:SetEtch(self.restStyle or STYLE.row) -- grey again on finished cards
        LF.SyncPreviewGlyph(self)
        GameTooltip:Hide()
    end)

    libCards[goal.id] = card
    return card
end

-- Progress of a single part (for the little bar under each part, and
-- the Complete button). Above StyleSubButton, its first user.
local function PartProgress(goal, key)
    if goal.sections then
        return SectionProgress(goal, key, goal.sections[key])
    end
    local entry = goal.steps[key]
    if IsAutoStep(entry) then
        return math.floor(AutoStepFraction(entry) * 100), 100
    end
    return IsStepDone(goal.id, key) and 1 or 0, 1
end

-- Library cards can stand for a part (LF.RacePart); these answer for both.
function LF.On(goal)
    if goal.partOf then return FGT.PartSelected(goal.partOf, goal.partKey) end
    return IsActive(goal)
end
function LF.Progress(goal)
    if goal.partOf then return PartProgress(goal.partOf, goal.partKey) end
    return GoalProgress(goal)
end

-- One row per part of a group goal, shown under its card when expanded.
local SUB_H = 32
local function StyleSubButton(sub)
    local on = FGT.PartSelected(sub.goal, sub.key)
    local hover = sub.btn:IsMouseOver()
    local d, t = PartProgress(sub.goal, sub.key)
    if on and t > 0 and d >= t and not hover then
        -- finished part: Complete in green (hover still offers Remove)
        sub.btn:SetEtch(STYLE.done)
        sub.btnText:SetText("Complete")
        sub.btnText:SetTextColor(0.62, 0.95, 0.50)
    elseif on then
        sub.btn:SetEtch(hover and STYLE.dangerHv or STYLE.rowSel)
        sub.btnText:SetText(hover and "Remove" or "Added")
        sub.btnText:SetTextColor(1, hover and 0.8 or 0.85, hover and 0.8 or 0.3)
    else
        sub.btn:SetEtch(hover and STYLE.btnHover or STYLE.button)
        sub.btnText:SetText("+ Add")
        sub.btnText:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3])
    end
end

local function GetSub(card, index, part)
    local sub = card.subs[index]
    if not sub then
        sub = CreateFrame("Frame", nil, libScroll.content, "BackdropTemplate")
        sub:SetHeight(SUB_H)
        Etch(sub, STYLE.panel, 10)
        sub.icon = NewIcon(sub, 20)
        sub.icon:SetPoint("LEFT", sub, "LEFT", 10, 0)
        sub.label = NewFontString(sub, 11, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
        sub.label:SetPoint("LEFT", sub.icon, "RIGHT", 8, 0)
        sub.btn = CreateFrame("Button", nil, sub, "BackdropTemplate")
        sub.btn:SetSize(78, 22)
        sub.btn:SetPoint("RIGHT", sub, "RIGHT", -8, 0)
        Etch(sub.btn, STYLE.button, 8)
        sub.btnText = NewFontString(sub.btn, 10, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
        sub.btnText:SetPoint("CENTER", 0, 0)
        sub.btnText:SetJustifyH("CENTER")
        sub.btn:SetScript("OnEnter", function() StyleSubButton(sub) end)
        sub.btn:SetScript("OnLeave", function() StyleSubButton(sub) end)
        sub.btn:SetScript("OnClick", function()
            SetPartActive(sub.goal, sub.key, not FGT.PartSelected(sub.goal, sub.key))
        end)
        sub.bar = NewBar(sub, 3)
        sub.bar:SetPoint("BOTTOMLEFT", sub.icon, "BOTTOMRIGHT", 8, -3)
        sub.bar:SetPoint("RIGHT", sub.btn, "LEFT", -10, 0)
        sub.bar.label:Hide()
        -- Finished Library parts use a small check and muted icon, without a wash.
        FGT.AddCelebrationFX(sub, 3, 26)
        sub.doneCheck = sub:CreateTexture(nil, "OVERLAY")
        sub.doneCheck:SetTexture(FGT.Icon("check-white"))
        sub.doneCheck:SetSize(13, 13)
        sub.doneCheck:SetPoint("LEFT", sub.label, "RIGHT", 6, 1)
        sub.doneCheck:SetDesaturated(true)
        sub.doneCheck:SetVertexColor(C.DONE[1], C.DONE[2], C.DONE[3])
        sub.doneCheck:Hide()
        -- as on the finished card: the green check over the faded icon
        sub.iconCheck = sub.icon:CreateTexture(nil, "OVERLAY", nil, 7)
        sub.iconCheck:SetTexture(FGT.Icon("check-white"))
        sub.iconCheck:SetSize(18, 18)
        sub.iconCheck:SetPoint("CENTER", sub.icon, "CENTER", 0, 0)
        sub.iconCheck:SetVertexColor(C.DONE[1], C.DONE[2], C.DONE[3])
        sub.iconCheck:Hide()
        card.subs[index] = sub
    end
    sub.goal, sub.key = card.goal, part.key
    local partNew = FGT.ApplyPartLook(sub, part, card.goal)
    sub.label:SetText(partNew and (part.label .. "   " .. FGT.NewTag(partNew)) or part.label)
    sub:SetEtch(STYLE.panel) -- blue twin when the part is new
    sub.icon:SetIcon(part.icon or card.goal.icon, sub.foreverNew and C.FOREVER or C.GOLD2)
    StyleSubButton(sub)
    return sub
end

LayoutLibrary = function()
    LF.Layout()

    -- cards: active goals first within the filter, then alphabetical
    local placed = {} -- what this layout keeps; the rest is hidden after the loop
    local list = LF.Results(CurrentFilter())
    table.sort(list, function(a, b)  -- Sort dropdown, and its reverse arrow
        if LF.sortDesc then return CompareGoals(LF.sort, b, a) end
        return CompareGoals(LF.sort, a, b)
    end)
    LF.shown = list
    LF.RefreshAddAll()
    local top = LF.LayoutTags(#list)
    libScroll.scroll:ClearAllPoints()
    libScroll.scroll:SetPoint("TOPLEFT", libraryPanel, "TOPLEFT", 10, top)
    libScroll.scroll:SetPoint("BOTTOMRIGHT", libraryPanel, "BOTTOMRIGHT", -18, 10)
    libScroll.content:SetWidth(libScroll.scroll:GetWidth())
    local cy = 0
    for _, g in ipairs(list) do
        local card = GetCard(g)
        placed[card] = true
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", libScroll.content, "TOPLEFT", 4, -cy)
        card:SetPoint("RIGHT", libScroll.content, "RIGHT", -4, 0)
        -- Forever-only goals: blue wash and rim, NEW at the front of the meta line.
        local isNew = FGT.ApplyForeverLook(card, g)
        card:SetEtch(STYLE.row)
        card.restStyle = STYLE.row
        card.metaBase = isNew and (FGT.NewTag(isNew) .. "  ·  " .. card.metaPlain) or card.metaPlain
        -- Finished cards use a darker surface while keeping their Forever identity.
        -- The green button and icon check stay bright above the dimmed content.
        local gd, gt = LF.Progress(g)
        local finished = LF.On(g) and gt > 0 and gd >= gt
        if finished then
            local sourceGoal = g.partOf or g
            local on = FGT.CompletedOn(sourceGoal)
            local plain = card.metaPlain:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            card:SetEtch(STYLE.doneCard)
            card.restStyle = STYLE.doneCard
            card.metaBase = (isNew and (FGT.NewTag(isNew) .. "  ·  ") or "")
                .. "|cff7d7d78" .. plain .. "  ·  " .. (on and ("Completed " .. on) or "Complete") .. "|r"

        end
        card.baseStyle, card.previewSel = card.restStyle, nil -- (the preview's gold goes back on below)
        card.icon:SetIcon(FGT.GoalIcon(g), isNew and C.FOREVER or finished and { 0.40, 0.40, 0.39 } or card.baseRim)
        card.doneGlow:Hide()
        card.icon.tex:SetDesaturated(finished)
        card.icon.tex:SetAlpha(finished and 0.35 or 1)
        card.iconCheck:SetShown(finished)
        card.name:SetAlpha(finished and 0.65 or 1)
        card.meta:SetAlpha(finished and 0.65 or 1)
        local nc = finished and C.SUBTEXT or C.TEXT
        card.name:SetTextColor(nc[1], nc[2], nc[3])
        card.meta:SetText(card.metaBase)
        local d, t = LF.Progress(g)
        card.bar:SetProgress(d, t)
        -- only goals on the tracker can make progress, so only they get a
        -- bar; a finished goal shows its date instead
        card.bar:SetShown(LF.On(g) and not finished)
        StyleCardButton(card)
        card:Show()
        cy = cy + CARD_H + 6

        if g.group then
            local parts = FGT.GroupParts(g)
            local n = FGT.SelectedPartCount(g)
            card.meta:SetText(card.metaBase .. string.format("  ·  |cffffd75e%d of %d chosen|r", n, #parts))
            local open = libExpanded[g.id]
            card.pickText:SetText(open and "Hide" or "Choose")
            card.pick:SetEtch(open and STYLE.rowSel or STYLE.button)
            if open then
                local who = LF.Who()
                for i, part in ipairs(parts) do
                  if FGT.PartFits(g, part, who) then -- For: only that class's version
                    local sub = GetSub(card, i, part)
                    placed[sub] = true
                    sub:ClearAllPoints()
                    sub:SetPoint("TOPLEFT", libScroll.content, "TOPLEFT", 40, -cy)
                    sub:SetPoint("RIGHT", libScroll.content, "RIGHT", -4, 0)
                    local pd, pt = PartProgress(g, part.key)
                    local chosen = FGT.PartSelected(g, part.key)
                    local finished = chosen and pt > 0 and pd >= pt
                    sub.bar:SetProgress(pd, pt)
                    sub.bar:SetShown(chosen and not finished)
                    -- finished: the same dark surface, faded icon with its check and grey name as the card
                    sub.doneGlow:Hide()
                    sub.doneCheck:Hide()
                    sub.iconCheck:SetShown(finished)
                    sub:SetEtch(finished and STYLE.doneCard or STYLE.panel)
                    sub.icon.tex:SetDesaturated(finished)
                    sub.icon.tex:SetAlpha(finished and 0.35 or 1)
                    if finished and not sub.foreverNew then sub.icon:SetBackdropBorderColor(0.40, 0.40, 0.39, 1) end -- the card's grey rim
                    local lc = finished and C.SUBTEXT or C.TEXT
                    sub.label:SetTextColor(lc[1], lc[2], lc[3])
                    sub.label:SetAlpha(finished and 0.65 or 1)
                    sub:Show()
                    cy = cy + SUB_H + 3
                  end
                end
                cy = cy + 6
            end
        end
    end
    -- Hide only what left the list. Hiding every card and showing it again in the same pass could
    -- leave a card's background, text and button invisible while the card itself stayed visible
    -- (measured on a blank card in game, 2026-11-09).
    for _, card in pairs(libCards) do -- every card, part cards included
        if not placed[card] then card:Hide() end
        for _, sub in ipairs(card.subs or {}) do
            if not placed[sub] then sub:Hide() end
        end
    end
    -- Matches your search that the filters hide: say so, with a one-click way
    -- to see them (keeps the search, clears the filters).
    local q = FGT.libSearch or ""
    local hidden = {}
    if q ~= "" then
        local shownSet = {}
        for _, g in ipairs(list) do shownSet[g] = true end
        for _, g in ipairs(FGT.goals) do
            if not shownSet[g] and LF.Available(g) and LF.SearchMatch(g)
                and not (LF.newOnly and g.group) and not (LF.Flat() and (g.armorChildren or LF.RacePart(g, LF.Flat().race))) then hidden[#hidden + 1] = g end
        end
        table.sort(hidden, function(a, b) return a.name < b.name end)
    end
    if not LF.more then
        LF.more = NewFontString(libScroll.content, 11, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        LF.more:SetJustifyH("CENTER")
        LF.moreBtn = CreateFrame("Button", nil, libraryPanel, "BackdropTemplate")
        LF.moreBtn:SetHeight(22)
        Etch(LF.moreBtn, STYLE.button, 8)
        LF.moreBtn.text = NewFontString(LF.moreBtn, 10, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
        LF.moreBtn.text:SetPoint("CENTER", 0, 0)
        LF.moreBtn:SetScript("OnEnter", function(self) self:SetEtch(STYLE.btnHover) end)
        LF.moreBtn:SetScript("OnLeave", function(self) self:SetEtch(STYLE.button) end)
        LF.moreBtn:SetScript("OnClick", function() LF.ClearFilters(); Refilter() end)
    end
    LF.more:Hide(); LF.moreBtn:Hide()
    if #hidden > 0 then
        local blockers = LF.Blockers(hidden[1])
        if libFilter ~= "all" and not FilterMatches(CurrentFilter(), hidden[1]) then
            table.insert(blockers, 1, CurrentFilter().label)
        end
        local why = #blockers > 0 and (" (" .. table.concat(blockers, ", ") .. ")") or ""
        if #list == 0 then
            LF.more:SetText((#hidden == 1 and (hidden[1].name .. " is") or (#hidden .. " matches are"))
                .. " hidden by your filters" .. why .. ".")
            LF.moreBtn.text:SetText(#hidden == 1 and "Show it" or "Show them")
        else
            LF.more:SetText((#hidden == 1 and "1 more match is" or (#hidden .. " more matches are")) .. " hidden by your filters.")
            LF.moreBtn.text:SetText("Show all matches")
        end
        LF.more:ClearAllPoints()
        LF.more:SetPoint("TOPLEFT", libScroll.content, "TOPLEFT", 10, -(cy + (#list == 0 and 30 or 12)))
        LF.more:SetPoint("RIGHT", libScroll.content, "RIGHT", -10, 0)
        LF.more:Show()
        LF.moreBtn:SetWidth(LF.moreBtn.text:GetStringWidth() + 28)
        LF.moreBtn:ClearAllPoints()
        LF.moreBtn:SetPoint("TOP", LF.more, "BOTTOM", 0, -8)
        LF.moreBtn:Show()
        cy = cy + (#list == 0 and 30 or 12) + LF.more:GetStringHeight() + 40
    end
    libScroll.content:SetHeight(math.max(1, cy))
    libScroll:Update()

    -- nothing at all matched
    if not FGT.libNoMatch then
        FGT.libNoMatch = NewFontString(libraryPanel, 12, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        FGT.libNoMatch:SetJustifyH("CENTER")
    end
    FGT.libNoMatch:ClearAllPoints()
    FGT.libNoMatch:SetPoint("TOP", libScroll.scroll, "TOP", 0, -40)
    FGT.libNoMatch:SetText((q ~= "") and ("No goals match \"" .. FGT.searchBox:GetText() .. "\".") or "No goals match these filters.")
    FGT.libNoMatch:SetShown(#list == 0 and #hidden == 0)
    LF.QueueGlyphSync()
    if FGT.LibraryPreview then FGT.LibraryPreview:Refresh() end
end

-- Sort for the cards, and Add all for everything listed (with a confirm).
LF.sortDrop = FGT.NewDropdown(libraryPanel, "Sort:", 8)
LF.sortDrop:SetWidth(140)
LF.sortDrop:SetOptions({
    { key = "alpha", label = "A - Z" },
    { key = "difficulty", label = "Difficulty" },
    { key = "duration", label = "Duration" },
    { key = "progression", label = "Progression" },
})
LF.sort = "alpha"
LF.sortDrop:SetValue("alpha")
LF.sortDesc = false
LF.sortDir = FGT.NewSortDirButton(libraryPanel, function() return LF.sort end, function(on) LF.sortDesc = on; Refilter() end)
LF.sortDir:SetPoint("RIGHT", LF.sortDrop, "LEFT", -4, 0)
LF.sortDrop.onChange = function(key)
    LF.sort = key
    LF.sortDesc = false -- a new sort starts in its normal order
    LF.sortDir:SetReversed(false)
    Refilter()
end

-- the farthest right, where each card's own Add button sits
LF.addAll = FGT.NewDropdown(libraryPanel, nil, 8)
LF.addAll:SetWidth(104)
LF.addAll:SetPoint("TOPRIGHT", libraryPanel, "TOPRIGHT", -14, -10)
-- the goals on screen not yet on My Goals (a group counts once)
function LF.Missing()
    local out = {}
    for _, g in ipairs(LF.shown or {}) do
        if g.group then
            if FGT.SelectedPartCount(g) < #FGT.GroupParts(g) then out[#out + 1] = g end
        elseif not LF.On(g) then
            out[#out + 1] = g
        end
    end
    return out
end
function LF.Added()
    local out = {}
    for _, g in ipairs(LF.shown or {}) do
        if (g.group and FGT.SelectedPartCount(g) > 0) or (not g.group and LF.On(g)) then out[#out + 1] = g end
    end
    return out
end
-- Add all while anything listed is missing; once all of it is on My
-- Goals, the same button offers Remove all.
function LF.RefreshAddAll()
    local n = #LF.Missing()
    LF.addMode = n > 0 and "add" or "remove"
    if LF.addMode == "remove" then n = #LF.Added() end
    local noun = n == 1 and "1 goal" or (n .. " goals")
    LF.addAll:SetOptions({
        { key = LF.addMode, label = LF.addMode == "add" and ("Add " .. noun .. " to My Goals") or ("Remove " .. noun .. " from My Goals"),
          color = LF.addMode == "remove" and { 1, 0.5, 0.42 } or nil },
        { key = "cancel", label = "Cancel" },
    })
    LF.addAll.label:SetText(LF.addMode == "add" and "+ Add all" or "Remove all")
    LF.addAll:SetShown(n > 0)
    LF.sortDrop:ClearAllPoints()
    if n > 0 then
        LF.sortDrop:SetPoint("RIGHT", LF.addAll, "LEFT", -6, 0)
    else
        LF.sortDrop:SetPoint("TOPRIGHT", libraryPanel, "TOPRIGHT", -14, -10)
    end
    -- the menu reads wider than the button
    LF.addAll.menu:ClearAllPoints()
    LF.addAll.menu:SetPoint("TOPRIGHT", LF.addAll, "BOTTOMRIGHT", 0, -2)
    LF.addAll.menu:SetWidth(210)
end
LF.addAll.onChange = function(key)
    LF.addAll.label:SetText(LF.addMode == "add" and "+ Add all" or "Remove all")
    if key ~= "add" and key ~= "remove" then return end
    local on = key == "add"
    LF.batch = {}
    for _, g in ipairs(on and LF.Missing() or LF.Added()) do
        if g.partOf then SetPartActive(g.partOf, g.partKey, on) else SetGoalActive(g, on) end
    end
    local first = LF.batch.first
    LF.batch = nil
    -- one refresh for the lot
    LayoutGoalList()
    if first and not selectedId then SelectGoal(first.id)
    elseif selectedId then SelectGoal(selectedId, true) end
    RefreshOverall()
    LayoutLibrary()
end

-- Over the cards: the result count, then one removable tag per active
-- filter. Returns where the cards start (wraps onto more lines).
LF.tags = {}
function LF.ActiveTags()
    local out = {}
    local q = FGT.libSearch or ""
    if q ~= "" then out[#out + 1] = { "\"" .. FGT.searchBox:GetText() .. "\"", function() FGT.searchBox:SetText(""); FGT.libSearch = "" end } end
    if LF.forWho ~= "any" then out[#out + 1] = { LF.forDrop:LabelFor(LF.forWho), function() LF.SetFor("any") end } end
    if libFilter ~= "all" then out[#out + 1] = { CurrentFilter().label, function() libFilter = "all" end } end
    if LF.show ~= "all" then out[#out + 1] = { LF.show == "added" and "Added" or "Not added", function() LF.show = "all" end } end
    if LF.newOnly then out[#out + 1] = { "New & Updated", function() LF.newOnly = false end } end
    local faction = FGT.factionSeg.Current()
    if faction ~= "Both" then out[#out + 1] = { faction, function() LF.faction = nil end } end
    return out
end
function LF.LayoutTags(count)
    libSummary:ClearAllPoints()
    libSummary:SetPoint("TOPLEFT", libraryPanel, "TOPLEFT", 14, -15)
    local tagged = #LF.ActiveTags() > 0
    libSummary:SetText("Showing |cfff0dcb0" .. (count == 1 and "1 goal" or (count .. " goals")) .. "|r" .. (tagged and " for" or ""))
    local maxX = libraryPanel:GetWidth() - 14 - LF.sortDrop:GetWidth() - 12 - (LF.addAll:IsShown() and (LF.addAll:GetWidth() + 6) or 0)
    local x, y = 14 + libSummary:GetStringWidth() + 12, -10
    for _, t in ipairs(LF.tags) do t:Hide() end
    for i, tag in ipairs(LF.ActiveTags()) do
        local t = LF.tags[i]
        if not t then
            t = CreateFrame("Button", nil, libraryPanel, "BackdropTemplate")
            t:SetHeight(22)
            Etch(t, STYLE.button, 8)
            t.text = NewFontString(t, 10, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
            t.text:SetPoint("LEFT", 9, 0)
            t.x = t:CreateTexture(nil, "OVERLAY")
            t.x:SetTexture(FGT.Icon("close-white"))
            t.x:SetSize(8, 8)
            t.x:SetPoint("RIGHT", -8, 0)
            t.x:SetVertexColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
            t:SetScript("OnEnter", function(self) self:SetEtch(STYLE.btnHover); self.x:SetVertexColor(1, 1, 1) end)
            t:SetScript("OnLeave", function(self) self:SetEtch(STYLE.button); self.x:SetVertexColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3]) end)
            t:SetScript("OnClick", function(self) self.clear(); Refilter() end)
            LF.tags[i] = t
        end
        t.text:SetText(tag[1])
        t.clear = tag[2]
        local w = t.text:GetStringWidth() + 32
        t:SetWidth(w)
        if x + w > maxX and x > 14 + libSummary:GetStringWidth() + 12 then x = 14; y = y - 26 end
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", libraryPanel, "TOPLEFT", x, y)
        t:Show()
        x = x + w + 6
    end
    return math.min(-40, y - 30)
end
libScroll:Finalize()
FGT.LayoutLibrary = LayoutLibrary

local function ShowTab(which)
    FGT.CloseNoteCard(true)
    ForeverGoalTrackerDB.tab = which
    if FGT.CloseSettings then FGT.CloseSettings() end -- a tab click leaves Settings
    local lib = (which == "library")
    local gear = which == "gear"
    trackerTab:SetActive(not lib and not gear)
    if FGT.GearPlanner then FGT.GearPlanner:SetShown(gear) end
    if FGT.gearTab then FGT.gearTab:SetActive(gear) end
    libraryTab:SetActive(lib)
    listPanel:SetShown(not lib and not gear)
    detailPanel:SetShown(not lib and not gear)
    libraryPanel:SetShown(lib)
    if lib then
        LayoutLibrary()
    elseif not gear then
        LayoutGoalList()
        SelectGoal(selectedId or ForeverGoalTrackerDB.selected, true)
    end
end
FGT.ShowTab = ShowTab
-- for the Settings page (built in its own block below)
FGT.trackerTab, FGT.libraryTab, FGT.libraryPanel = trackerTab, libraryTab, libraryPanel
trackerTab:SetScript("OnClick", function() FGT.ShowTab("tracker") end)
libraryTab:SetScript("OnClick", function() FGT.ShowTab("library") end)
libraryPanel:SetScript("OnSizeChanged", function()
    if not libraryPanel:IsShown() then return end
    -- while the preview slides only the cards' width follows; one full layout when it lands
    if FGT.LibraryPreview and FGT.LibraryPreview.sliding then
        libScroll.content:SetWidth(libScroll.scroll:GetWidth())
    else
        LayoutLibrary()
    end
end)

end

do -- scoped (200-local budget)
-- ============================================================
-- Settings page
-- ============================================================
-- Opened from the gear in the title bar. It takes the place of the tab
-- content inside the main window, so it always matches the window's
-- size, and scrolls like the step list. The page is built from
-- FGT.SETTINGS (groups of rows); adding an option is one row there plus
-- its default in FGT.SETTING_DEFAULTS. Groups flow into two columns
-- (whichever is shorter), or one column on a narrow window.
local S = { built = false, groups = {}, controls = {} }

local panel = CreateFrame("Frame", nil, main, "BackdropTemplate")
panel:SetPoint("TOPLEFT", main, "TOPLEFT", 16, PANEL_TOP)
panel:SetPoint("BOTTOMRIGHT", main, "BOTTOMRIGHT", -16, 16)
Etch(panel, STYLE.panel, 12)
FGT.AddGrime(panel, 0.18, 12, 0.53, 0, 140)
panel:Hide()
FGT.settingsPanel = panel

S.header = NewTitleString(panel, 14)
S.header:SetPoint("TOPLEFT", 14, -12)
S.header:SetText("Settings")
S.sub = NewFontString(panel, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
S.sub:SetPoint("LEFT", S.header, "RIGHT", 10, -1)
do
    local getMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local version = getMeta and getMeta(ADDON, "Version")
    S.sub:SetText((version and ("Version " .. version .. "  ·  ") or "") .. "Changes apply right away")
end

S.scroll = CreateScrollArea(panel)
S.scroll.scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -40)
S.scroll.scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -18, 10)
S.scroll:Finalize()

-- ------------------------------------------------------------
-- Building blocks. Every row is a frame with :Layout(width) that
-- returns its height; controls sit at the row's top right.
-- ------------------------------------------------------------
local function NewRow(parent, label, desc)
    local r = CreateFrame("Frame", nil, parent)
    r.label = NewFontString(r, 12, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
    r.label:SetPoint("TOPLEFT", 0, -9)
    r.label:SetJustifyH("LEFT")
    r.label:SetWordWrap(true)
    r.label:SetText(label or "")
    if desc then
        r.desc = NewFontString(r, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        r.desc:SetPoint("TOPLEFT", r.label, "BOTTOMLEFT", 0, -3)
        r.desc:SetJustifyH("LEFT")
        r.desc:SetWordWrap(true)
        r.desc:SetText(desc)
    end
    -- hairline between rows (hidden on a group's first row)
    r.line = r:CreateTexture(nil, "BACKGROUND")
    r.line:SetTexture(SOLID)
    r.line:SetHeight(1)
    r.line:SetPoint("TOPLEFT")
    r.line:SetPoint("TOPRIGHT")
    r.line:SetVertexColor(1, 0.92, 0.7, 0.07)
    function r:Layout(w)
        local ctl = self.control
        local cw = ctl and (ctl:GetWidth() + 14) or 0
        -- A wide control (a long row of choices) would squeeze the text,
        -- so it moves under the label instead of beside it.
        local stacked = ctl and (w - cw) < 150
        local tw = stacked and w or math.max(60, w - cw)
        self.label:SetWidth(tw)
        local h = self.label:GetStringHeight() or 12
        if self.desc then
            self.desc:SetWidth(tw)
            h = h + 3 + (self.desc:GetStringHeight() or 10)
        end
        if ctl then
            ctl:ClearAllPoints()
            if stacked then
                ctl:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(9 + h + 8))
                h = h + 8 + ctl:GetHeight()
            else
                ctl:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, ctl.topOffset or -8)
                h = math.max(h, ctl:GetHeight())
            end
        end
        h = h + 18
        self:SetSize(w, h)
        return h
    end
    return r
end

-- On/off switch: a pill track with a 1px rim and a vertical gradient
-- like the buttons (gold when on, dark when off), and a round knob with
-- its own top-lit gradient and a soft shadow. Shapes are Media/pill and
-- Media/knob (white, tinted here).
local PILL = "Interface\\AddOns\\" .. ADDON .. "\\Media\\pill"
local KNOB = "Interface\\AddOns\\" .. ADDON .. "\\Media\\knob"
local TOGGLE_LOOK = {
    on  = { rim = { 0.85, 0.68, 0.20 }, top = { 0.55, 0.42, 0.10 }, bottom = { 0.22, 0.16, 0.03 },
            knobTop = { 1.00, 0.96, 0.78 }, knobBottom = { 0.92, 0.70, 0.22 } },
    off = { rim = { 0.32, 0.30, 0.26 }, top = { 0.17, 0.16, 0.15 }, bottom = { 0.05, 0.05, 0.05 },
            knobTop = { 0.66, 0.65, 0.62 }, knobBottom = { 0.36, 0.35, 0.33 } },
    blue = { rim = { 0.40, 0.62, 1.00 }, top = { 0.12, 0.32, 0.72 }, bottom = { 0.02, 0.09, 0.26 },
            knobTop = { 0.94, 0.97, 1.00 }, knobBottom = { 0.58, 0.76, 1.00 } },
}
local function NewToggle(row, spec)
    local t = CreateFrame("Button", nil, row)
    t:SetSize(36, 18)
    t:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, -8)
    t.rim = t:CreateTexture(nil, "BACKGROUND")
    t.rim:SetTexture(PILL)
    t.rim:SetAllPoints(t)
    t.fill = t:CreateTexture(nil, "BORDER")
    t.fill:SetTexture(PILL)
    t.fill:SetPoint("TOPLEFT", 1, -1)
    t.fill:SetPoint("BOTTOMRIGHT", -1, 1)
    t.shadow = t:CreateTexture(nil, "ARTWORK", nil, 1)
    t.shadow:SetTexture(KNOB)
    t.shadow:SetSize(14, 14)
    t.shadow:SetVertexColor(0, 0, 0, 0.55)
    t.knob = t:CreateTexture(nil, "ARTWORK", nil, 2)
    t.knob:SetTexture(KNOB)
    t.knob:SetSize(14, 14)
    function t:Refresh()
        local on
        if spec.get then on = spec.get() and true or false else on = FGT.Setting(spec.key) and true or false end
        local L = on and (spec.look == "blue" and TOGGLE_LOOK.blue or TOGGLE_LOOK.on) or TOGGLE_LOOK.off
        local lift = self:IsMouseOver() and 0.12 or 0
        self.rim:SetVertexColor(math.min(1, L.rim[1] + lift), math.min(1, L.rim[2] + lift), math.min(1, L.rim[3] + lift))
        ApplyVGradient(self.fill, L.top, L.bottom)
        ApplyVGradient(self.knob, L.knobTop, L.knobBottom)
        local x = on and 20 or 2
        self.knob:ClearAllPoints()
        self.knob:SetPoint("LEFT", self, "LEFT", x, 0)
        self.shadow:ClearAllPoints()
        self.shadow:SetPoint("LEFT", self, "LEFT", x, -1)
    end
    t:SetScript("OnEnter", function(self) self:Refresh() end)
    t:SetScript("OnLeave", function(self) self:Refresh() end)
    t:SetScript("OnClick", function(self)
        if spec.set then spec.set(not spec.get()); self:Refresh(); return end
        FGT.SetSetting(spec.key, not FGT.Setting(spec.key))
        self:Refresh()
        if spec.apply then spec.apply(FGT.Setting(spec.key)) end
    end)
    return t
end
FGT.NewToggle = NewToggle -- also the Library's New & Updated switch

-- A row of small buttons, one per option; the chosen one is gold.
local function NewChoice(row, spec)
    local f = CreateFrame("Frame", nil, row)
    f:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, -6)
    f.topOffset = -6
    f.buttons = {}
    local x = 0
    for i, opt in ipairs(spec.options) do
        local b = CreateFrame("Button", nil, f, "BackdropTemplate")
        Etch(b, STYLE.button, 8)
        b.text = NewFontString(b, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
        b.text:SetPoint("CENTER", 0, 0)
        b.text:SetText(opt[2])
        b:SetSize(math.ceil(b.text:GetStringWidth()) + 18, 22)
        b:SetPoint("LEFT", f, "LEFT", x, 0)
        x = x + b:GetWidth() + 3
        b.value = opt[1]
        b:SetScript("OnClick", function(self)
            if self.mutedWhy then return end -- greyed out: you wouldn't hear it
            FGT.SetSetting(spec.key, opt[1])
            f:Refresh()
            if spec.apply then spec.apply(opt[1]) end
        end)
        b:SetScript("OnEnter", function(self)
            if self.mutedWhy then
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine(self.mutedWhy, 1, 1, 1)
                GameTooltip:Show()
            elseif FGT.Setting(spec.key) ~= self.value then
                self:SetEtch(STYLE.btnHover)
            end
        end)
        b:SetScript("OnLeave", function() f:Refresh(); GameTooltip:Hide() end)
        f.buttons[i] = b
    end
    f:SetSize(math.max(1, x - 3), 22)
    -- spec.muted() / spec.optionMuted(value) return why you won't hear it
    -- (the game's sound settings); those buttons go grey and can't be clicked.
    function f:Refresh()
        local rowWhy = spec.muted and spec.muted()
        local width = 0
        for _, b in ipairs(self.buttons) do
            b:SetWidth(math.ceil(b.text:GetStringWidth()) + 18)
            b:ClearAllPoints()
            b:SetPoint("LEFT", self, "LEFT", width, 0)
            width = width + b:GetWidth() + 3
        end
        self:SetWidth(math.max(1, width - 3))
        if spec.mutedDesc and row.desc then row.desc:SetText(rowWhy and spec.mutedDesc or spec.desc) end
        local lc = rowWhy and C.SUBTEXT or C.TEXT
        row.label:SetTextColor(lc[1], lc[2], lc[3])
        for _, b in ipairs(self.buttons) do
            local on = FGT.Setting(spec.key) == b.value
            b.mutedWhy = rowWhy or (spec.optionMuted and spec.optionMuted(b.value))
            local off = b.mutedWhy ~= nil
            if off then
                b:SetEtch(on and STYLE.mutedSel or STYLE.muted)
                local c = on and C.MUTED_SEL or C.MUTED
                b.text:SetTextColor(c[1], c[2], c[3])
            else
                b:SetEtch(on and STYLE.rowSel or STYLE.button)
                local c = on and C.TITLE or C.INK2
                b.text:SetTextColor(c[1], c[2], c[3])
            end
        end
    end
    return f
end

-- Slider in whole percent steps (stored as a fraction, 100% = 1).
-- spec.live applies while dragging (opacity); otherwise on release
-- (scale, which would move the slider under the cursor).
local function NewSlider(row, spec)
    local f = CreateFrame("Frame", nil, row)
    f:SetSize(150, 18)
    f:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, -8)
    f.value = NewFontString(f, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
    f.value:SetPoint("RIGHT", 0, 0)
    f.value:SetWidth(38)
    f.value:SetJustifyH("RIGHT")
    local track = CreateFrame("Frame", nil, f, "BackdropTemplate")
    track:SetPoint("LEFT", f, "LEFT", 6, 0)
    track:SetSize(100, 4)
    Skin(track, { 0.012, 0.012, 0.012, 1 }, { 0, 0, 0, 1 })
    local fill = track:CreateTexture(nil, "ARTWORK")
    fill:SetTexture(SOLID)
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMLEFT", 1, 1)
    fill:SetVertexColor(C.GOLD2[1], C.GOLD2[2], C.GOLD2[3])
    local thumb = CreateFrame("Frame", nil, f, "BackdropTemplate")
    thumb:SetSize(10, 16)
    Skin(thumb, { 0.38, 0.29, 0.06, 1 }, C.ACCENT)
    local hit = CreateFrame("Button", nil, f)
    hit:SetPoint("TOPLEFT", track, "TOPLEFT", -6, 8)
    hit:SetPoint("BOTTOMRIGHT", track, "BOTTOMRIGHT", 6, -8)
    local lo, hi, step = spec.min, spec.max, spec.step -- whole percents
    -- spec.get / spec.set: a value that isn't a saved setting (the pop-out's)
    local Get = spec.get or function() return FGT.Setting(spec.key) end
    local Set = spec.set or function(v) FGT.SetSetting(spec.key, v) end
    local function Draw(pct)
        local p = (pct - lo) / (hi - lo)
        fill:SetWidth(math.max(0.01, 98 * p))
        thumb:ClearAllPoints()
        thumb:SetPoint("CENTER", track, "LEFT", 100 * p, 0)
        f.value:SetText(pct .. "%")
    end
    local function FromCursor()
        local x = GetCursorPosition() / track:GetEffectiveScale()
        local p = math.max(0, math.min(1, (x - track:GetLeft()) / track:GetWidth()))
        return lo + math.floor(p * (hi - lo) / step + 0.5) * step
    end
    hit:SetScript("OnMouseDown", function(self)
        self:SetScript("OnUpdate", function()
            local pct = FromCursor()
            f.pending = pct
            Draw(pct)
            if spec.live and spec.apply then spec.apply(pct / 100) end
        end)
    end)
    hit:SetScript("OnMouseUp", function(self)
        self:SetScript("OnUpdate", nil)
        local pct = f.pending or math.floor(Get() * 100 + 0.5)
        f.pending = nil
        Set(pct / 100)
        Draw(pct)
        if spec.apply then spec.apply(pct / 100) end
    end)
    function f:Refresh() Draw(math.floor(Get() * 100 + 0.5)) end
    return f
end
FGT.NewSlider = NewSlider -- also the pop-out's opacity sliders

local function NewButton(parent, text, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    Etch(b, STYLE.button, 8)
    b.text = NewFontString(b, 10, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
    b.text:SetPoint("CENTER", 0, 0)
    function b:SetLabel(t)
        self.text:SetText(t)
        self:SetSize(math.max(64, math.ceil(self.text:GetStringWidth()) + 20), 22)
    end
    b:SetLabel(text)
    b:SetScript("OnEnter", function(self) self:SetEtch(STYLE.btnHover) end)
    b:SetScript("OnLeave", function(self) self:SetEtch(STYLE.button) end)
    b:SetScript("OnClick", onClick)
    return b
end

-- ------------------------------------------------------------
-- Tracked characters: most recently played first, 8 at a time with a
-- "Show all" link. Remove asks once ("Confirm") before it deletes.
-- ------------------------------------------------------------
local CHAR_SHOWN = 8
local function CharacterList(parent)
    local f = CreateFrame("Frame", nil, parent)
    f.line = f:CreateTexture(nil, "BACKGROUND") -- unused hairline, keeps rows uniform
    f.line:Hide()
    f.items = {}
    f.more = CreateFrame("Button", nil, f)
    f.more:SetHeight(18)
    f.more.text = NewFontString(f.more, 10, "", C.TITLE[1], C.TITLE[2], C.TITLE[3])
    f.more.text:SetPoint("LEFT")
    f.more:SetScript("OnClick", function()
        S.showAllChars = not S.showAllChars
        FGT.LayoutSettings()
    end)
    f.note = NewFontString(f, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    f.note:SetJustifyH("LEFT")
    f.note:SetWordWrap(true)
    f.note:SetText("A character is added when you log into it. Removing one drops its saved items, quests and reputation from the totals; steps already ticked stay ticked.")

    local function NewItem()
        local it = CreateFrame("Frame", nil, f)
        it:SetHeight(30)
        it.name = NewFontString(it, 12, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
        it.name:SetPoint("TOPLEFT", 0, -3)
        it.name:SetJustifyH("LEFT")
        it.name:SetWordWrap(false)
        it.detail = NewFontString(it, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        it.detail:SetPoint("TOPLEFT", it.name, "BOTTOMLEFT", 0, -2)
        it.detail:SetJustifyH("LEFT")
        it.detail:SetWordWrap(false)
        it.me = NewFontString(it, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        it.me:SetPoint("RIGHT", it, "RIGHT", 0, 0)
        it.me:SetText("this character")
        it.remove = NewButton(it, "Remove", function(self)
            if self.armed then
                ForeverGoalTrackerDB.characters[it.key] = nil
                FGT.LayoutSettings()
            else
                -- first click arms it; the second removes
                self.armed = true
                self:SetLabel("Confirm")
                self:SetEtch(STYLE.dangerHv)
                C_Timer.After(3, function()
                    if self.armed then
                        self.armed = nil
                        self:SetLabel("Remove")
                        self:SetEtch(STYLE.button)
                    end
                end)
            end
        end)
        it.remove:SetScript("OnLeave", function(self) self:SetEtch(self.armed and STYLE.dangerHv or STYLE.button) end)
        it.remove:SetPoint("RIGHT", it, "RIGHT", 0, 0)
        return it
    end

    function f:Layout(w)
        local DB = ForeverGoalTrackerDB
        local list = {}
        for key, c in pairs(DB and DB.characters or {}) do
            list[#list + 1] = { key = key, c = c }
        end
        table.sort(list, function(a, b) return (a.c.lastSeen or 0) > (b.c.lastSeen or 0) end)
        local shown = S.showAllChars and #list or math.min(#list, CHAR_SHOWN)
        local me = CharKey()
        local y = 6
        for i = 1, shown do
            local it = self.items[i] or NewItem()
            self.items[i] = it
            local c = list[i].c
            it.key = list[i].key
            local cc = RAID_CLASS_COLORS and c.class and RAID_CLASS_COLORS[c.class]
            it.name:SetText(c.name and FGT.CharacterFullName(c) or it.key)
            if cc then it.name:SetTextColor(cc.r, cc.g, cc.b) else it.name:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3]) end
            local className = (LOCALIZED_CLASS_NAMES_MALE and c.class and LOCALIZED_CLASS_NAMES_MALE[c.class]) or ""
            if FGT.isForever then
                it.detail:SetText(string.format("Level %d %s", c.level or 1, className))
            else
                it.detail:SetText(string.format("Level %d %s  ·  %s", c.level or 1, className, c.realm or ""))
            end
            local isMe = it.key == me
            it.me:SetShown(isMe)
            it.remove:SetShown(not isMe)
            it.remove.armed = nil
            it.remove:SetLabel("Remove")
            it.remove:SetEtch(STYLE.button)
            it.name:SetWidth(w - 90)
            it.detail:SetWidth(w - 90)
            it:ClearAllPoints()
            it:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
            it:SetWidth(w)
            it:Show()
            y = y + 34
        end
        for i = shown + 1, #self.items do self.items[i]:Hide() end
        if #list > CHAR_SHOWN then
            self.more.text:SetText(S.showAllChars and "Show fewer" or ("Show all " .. #list))
            self.more:SetWidth(self.more.text:GetStringWidth() + 4)
            self.more:ClearAllPoints()
            self.more:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
            self.more:Show()
            y = y + 22
        else
            self.more:Hide()
        end
        self.note:SetWidth(w)
        self.note:ClearAllPoints()
        self.note:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(y + 4))
        y = y + 4 + (self.note:GetStringHeight() or 20) + 6
        self:SetSize(w, y)
        return y
    end
    return f
end

-- ------------------------------------------------------------
-- What's on the page. Row types: toggle, choice, slider, button, and
-- info (text only), custom (build(parent) returns a frame with :Layout(width)).
-- ------------------------------------------------------------
local function KeybindLabel()
    local key = GetBindingKey and GetBindingKey("FGT_TOGGLE")
    return key or "Not set"
end

-- The game's own sound settings (Options > Sound), read live and never
-- changed here. Used to grey out sound choices you wouldn't hear.
C.MUTED     = { 0.40, 0.39, 0.37 }
C.MUTED_SEL = { 0.62, 0.56, 0.40 }
FGT.CHANNEL_CVARS = {
    Master   = { vol = "Sound_MasterVolume", name = "Master" },
    SFX      = { on = "Sound_EnableSFX",      vol = "Sound_SFXVolume",      name = "Effects" },
    Ambience = { on = "Sound_EnableAmbience", vol = "Sound_AmbienceVolume", name = "Ambience" },
    Music    = { on = "Sound_EnableMusic",    vol = "Sound_MusicVolume",    name = "Music" },
    Dialog   = { on = "Sound_EnableDialog",   vol = "Sound_DialogVolume",   name = "Dialog" },
}
function FGT.SoundCVar(name)
    local get = (C_CVar and C_CVar.GetCVar) or GetCVar
    local ok, v = pcall(get, name)
    return ok and tonumber(v) or nil
end
-- All game sound is off, or Master is at 0%.
function FGT.SoundOff()
    if FGT.SoundCVar("Sound_EnableAllSound") == 0 or FGT.SoundCVar("Sound_MasterVolume") == 0 then
        return "Your game sound is disabled"
    end
end
-- That channel is unchecked or its slider is at 0%.
function FGT.ChannelMuted(ch)
    local cv = FGT.CHANNEL_CVARS[ch]
    if not cv then return end
    if (cv.on and FGT.SoundCVar(cv.on) == 0) or FGT.SoundCVar(cv.vol) == 0 then
        return "Your " .. cv.name:lower() .. " channel is disabled"
    end
end

function FGT.LayoutTypeStyle()
    -- Re-measure text-driven controls before the surrounding rows.
    FGT.RefreshSettings()
    FGT.LayoutSettings()
    LayoutGoalList()
    if selectedId then SelectGoal(selectedId, true) end
    if FGT.libraryPanel:IsShown() and FGT.LayoutLibrary then FGT.LayoutLibrary() end
    FGT.RefreshOverall()
end

FGT.SETTINGS = {
    { title = "Item tooltips", rows = {
        { type = "toggle", key = "itemNeeds", label = "Show Needed for",
          desc = "Show tracked goals and remaining item needs. Counts use your characters' last scans." },
    } },
    { title = "Chat and alerts", rows = {
        { type = "toggle", key = "greeting", label = "Login check-in",
          desc = "Show overall progress after login" },
        { type = "toggle", key = "completeChat", label = "Goal complete message",
          desc = "Announce completed goals in chat" },
        { type = "toggle", key = "completeBanner", label = "Goal complete banner",
          desc = "Show a banner when a goal completes" },
        { type = "toggle", key = "screenshot", label = "Screenshot when a goal finishes",
          desc = "Save to the game's Screenshots folder" },
        { type = "toggle", key = "stepChat", label = "Step updates in chat",
          desc = "\"3 steps checked off\", boss kills and characters reaching 60" },
        { type = "toggle", key = "lootChat", label = "Needed loot in chat",
          desc = "When you loot an item a tracked goal needs, say how many are still to go" },
        { type = "toggle", key = "libraryChat", label = "Library goals in chat",
          desc = "When a goal you aren't tracking finishes, or an item you get counts toward one, say so with a link" },
        { type = "toggle", key = "versionReminder", label = "Version reminders",
          desc = "Say once when a newer version is out. Shares only the version number with your guild and group" },
        { type = "button", label = "Try the goal-complete alerts",
          desc = "Preview your enabled alerts",
          text = "Preview", onClick = function() FGT.TestBanner() end },
    } },
    { title = "Celebrations and sound", rows = {
        { type = "choice", key = "celebrations", label = "Celebrations",
          desc = "Completion effects. Subtle keeps only the checkmark pop.",
          options = { { "full", "Full" }, { "subtle", "Subtle" }, { "off", "Off" } } },
        { type = "choice", key = "sound", label = "Sound when a goal completes",
          desc = "Picking one plays it",
          options = { { "off", "Off" }, { "levelup", "Level up" }, { "questturnin", "Quest turn-in" } },
          muted = function() return FGT.SoundOff() end,
          mutedDesc = "Game sound is off in Options > Sound",
          apply = function(v) FGT.PlayGoalSound(v) end },
        { type = "choice", key = "soundChannel", label = "Sound channel",
          desc = "Use this channel's volume",
          options = { { "Master", "Master" }, { "SFX", "Effects" }, { "Ambience", "Ambience" },
                      { "Music", "Music" }, { "Dialog", "Dialog" } },
          muted = function() return FGT.SoundOff() end,
          optionMuted = function(v) return FGT.ChannelMuted(v) end,
          apply = function() FGT.PlayGoalSound(FGT.Setting("sound")) end },
    } },
    { title = "My Goals list", rows = {
        { type = "choice", key = "cardDensity", label = "Goal cards",
          desc = "Compact fits about twice as many goals on screen",
          options = { { "compact", "Compact" }, { "comfortable", "Comfortable" } },
          apply = function() FGT.ApplyCardDensity() end },
    } },
    { title = "Progress bars", rows = {
        { type = "choice", key = "barNumbers", label = "Numbers",
          desc = "Show the overall percentage and goal count on hover, or keep them on the bar",
          options = { { "hover", "On hover" }, { "always", "Always" } },
          apply = function() if FGT.overallUI then FGT.overallUI.Want() end end },
        { type = "toggle", key = "barTicks", label = "Tick marks",
          desc = "Marks at 25, 50 and 75 percent",
          apply = function() if selectedId then SelectGoal(selectedId, true) end; FGT.RefreshOverall() end },
    } },
    { title = "Images", rows = {
        { type = "choice", key = "imageEffects", label = "Image effects",
          desc = "Full: light, embers, snow and dust. Subtle: just the drifting clouds. Off: the image alone",
          options = { { "full", "Full" }, { "subtle", "Subtle" }, { "off", "Off" } },
          apply = function()
              if FGT.goalBanner and FGT.goalBanner:IsShown() then FGT.goalBanner:Fit() end
              if FGT.ambience then FGT.ambience.Refresh() end
              if FGT.PlannerEffects then FGT.PlannerEffects.Refresh() end
          end },
    } },
    { title = "Window and minimap", rows = {
        { type = "toggle", key = "minimap", label = "Minimap button",
          apply = function(on) if FGT.minimapButton then FGT.minimapButton:SetShown(on) end end },
        { type = "toggle", key = "openOnLogin", label = "Open on login",
          desc = "Open the tracker after login" },
        { type = "button", label = "Goal suggestions", desc = "Find goals for this character",
          text = "Open", onClick = function() FGT.OpenWelcome(2) end },
        { type = "slider", key = "scale", label = "Scale", min = 70, max = 130, step = 5,
          apply = function(v) FGT.ApplyWindowScale(v) end },
        { type = "slider", key = "alpha", label = "Opacity", min = 50, max = 100, step = 5, live = true,
          apply = function(v) main:SetAlpha(v) end },
        { type = "button", label = "Keybind", desc = "Set it in Options, Keybindings, AddOns",
          text = KeybindLabel, onClick = function()
              local ok = Settings and Settings.OpenToCategory and Settings.KEYBINDINGS_CATEGORY_ID
                  and pcall(Settings.OpenToCategory, Settings.KEYBINDINGS_CATEGORY_ID)
              if not ok then print(TAG .. "set a key in Options > Keybindings > AddOns > Forever Goal Tracker.") end
          end },
        { type = "button", label = "Window size and position", desc = "Restore default size and center the window",
          text = "Reset", onClick = function() FGT.ResetWindow() end },
    } },
    { title = "NPC map pins", rows = {
        { type = "choice", key = "mapPins", label = "Where map pins go",
          desc = "Choose where NPC map pins appear. Automatic uses TomTom when installed.",
          options = { { "auto", "Automatic" }, { "tomtom", "TomTom" }, { "game", "Game map" } },
          optionMuted = function(v) if v == "tomtom" and not FGT.HasTomTom() then return "TomTom isn't installed" end end },
    } },
    { title = "Tracked characters", rows = {
        { type = "custom", build = CharacterList },
    } },
}

function FGT.BuildSettings()
    if S.built then return end
    S.built = true
    for gi, spec in ipairs(FGT.SETTINGS) do
        local g = CreateFrame("Frame", nil, S.scroll.content, "BackdropTemplate")
        Etch(g, STYLE.row, 12)
        g.title = NewTitleString(g, 13)
        g.title:SetPoint("TOPLEFT", 12, -12)
        g.title:SetText(spec.title)
        g.rows = {}
        for _, rs in ipairs(spec.rows) do
            local r
            if rs.type == "custom" then
                r = rs.build(g)
            else
                r = NewRow(g, rs.label, rs.desc)
                if rs.type == "toggle" then
                    r.control = NewToggle(r, rs)
                elseif rs.type == "choice" then
                    r.control = NewChoice(r, rs)
                elseif rs.type == "slider" then
                    r.control = NewSlider(r, rs)
                elseif rs.type == "button" then
                    local btn = NewButton(r, "", rs.onClick)
                    btn:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, -6)
                    btn.topOffset = -6
                    -- text may be a function (the keybind shows the current key)
                    function btn:Refresh()
                        self:SetLabel(type(rs.text) == "function" and rs.text() or rs.text)
                    end
                    r.control = btn
                end
            end
            if r.control and r.control.Refresh then table.insert(S.controls, r.control) end
            table.insert(g.rows, r)
        end
        S.groups[gi] = g
    end
end

-- Lays the groups out for the current window size.
function FGT.LayoutSettings()
    if not (S.built and panel:IsShown()) then return end
    local W = S.scroll.scroll:GetWidth()
    if not W or W < 50 then return end
    S.scroll.content:SetWidth(W)
    local gap = 12
    local cols = (W >= 560) and 2 or 1
    local colW = math.floor((W - gap * (cols - 1)) / cols)
    local colY = {}
    for c = 1, cols do colY[c] = 0 end
    for _, g in ipairs(S.groups) do
        -- the group's own height for this width
        g:SetWidth(colW)
        local y, inner = 36, colW - 24 -- below the group title
        for i, r in ipairs(g.rows) do
            local h = r:Layout(inner)
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", g, "TOPLEFT", 12, -y)
            r.line:SetShown(i > 1)
            y = y + h
        end
        g:SetHeight(y + 8)
        -- into the shorter column
        local col = 1
        for c = 2, cols do if colY[c] < colY[col] then col = c end end
        g:ClearAllPoints()
        g:SetPoint("TOPLEFT", S.scroll.content, "TOPLEFT", (col - 1) * (colW + gap), -colY[col])
        colY[col] = colY[col] + y + 8 + gap
    end
    local total = 0
    for c = 1, cols do total = math.max(total, colY[c]) end
    S.scroll.content:SetHeight(math.max(1, total - gap))
    S.scroll:Update()
end

function FGT.RefreshSettings()
    for _, ctl in ipairs(S.controls) do ctl:Refresh() end
end

panel:SetScript("OnSizeChanged", function() FGT.LayoutSettings() end)

-- Follow the game's sound settings while the page is open (Ctrl+S, or a
-- volume slider in Options > Sound). Not every change fires CVAR_UPDATE,
-- so the page checks twice a second and redraws only when one changed.
do
    local watched = { "Sound_EnableAllSound" }
    for _, cv in pairs(FGT.CHANNEL_CVARS) do
        if cv.on then watched[#watched + 1] = cv.on end
        watched[#watched + 1] = cv.vol
    end
    local last, wait = nil, 0
    panel:HookScript("OnUpdate", function(_, elapsed)
        wait = wait - elapsed
        if wait > 0 or not S.built then return end
        wait = 0.5
        local parts = {}
        for i, name in ipairs(watched) do parts[i] = tostring(FGT.SoundCVar(name) == 0) end
        local now = table.concat(parts, ",")
        if last and now ~= last then
            FGT.RefreshSettings()
            FGT.LayoutSettings()
        end
        last = now
    end)
end

-- ------------------------------------------------------------
-- Opening and closing. The gear sits left of the close button.
-- ------------------------------------------------------------
-- Karl's gold gear (Media/icons/gear), no box, matching the close X
-- beside it. It stays a little lit while Settings is open.
local gear = CreateFrame("Button", nil, titleBar)
gear:SetSize(22, 22)
gear:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
gear:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Settings")
    GameTooltip:Show()
end)
gear:SetScript("OnLeave", function() GameTooltip:Hide() end)
FGT.IconButton(gear, "gear", 17) -- after SetScript: SetScript would drop its hooks
FGT.titleBarUI = { bar = titleBar, gear = gear } -- for WhatsNew.lua

function FGT.UpdateGear()
    gear.lit = panel:IsShown()
    gear:RefreshIcon()
end
FGT.UpdateGear()
gear:SetScript("OnClick", function()
    if panel:IsShown() then FGT.LeaveSettings() else FGT.OpenSettings() end
end)

function FGT.OpenSettings()
    FGT.CloseNoteCard(true)
    if not main:IsShown() then FGT.ToggleFrame() end
    FGT.BuildSettings()
    if FGT.CloseGoalMenu then FGT.CloseGoalMenu() end
    if FGT.CloseLinkCard then FGT.CloseLinkCard() end
    listPanel:Hide()
    detailPanel:Hide()
    FGT.libraryPanel:Hide()
    if FGT.GearPlanner then FGT.GearPlanner:Hide() end
    if FGT.gearTab then FGT.gearTab:SetActive(false) end
    FGT.trackerTab:SetActive(false)
    FGT.libraryTab:SetActive(false)
    panel:Show()
    FGT.UpdateGear()
    FGT.RefreshSettings()
    S.scroll.scroll:SetVerticalScroll(0)
    FGT.LayoutSettings()
end

-- Hides the page without touching the tabs (ShowTab calls this).
function FGT.CloseSettings()
    if panel:IsShown() then
        panel:Hide()
        FGT.UpdateGear()
    end
end

-- Back to the tab you were on.
function FGT.LeaveSettings()
    if panel:IsShown() then
        FGT.ShowTab(ForeverGoalTrackerDB and ForeverGoalTrackerDB.tab or "tracker")
    end
end
main:HookScript("OnHide", function() FGT.LeaveSettings() end)

-- ------------------------------------------------------------
-- Window scale and reset
-- ------------------------------------------------------------
-- Keeps the window's top-left corner where it is on screen while the
-- scale changes; PlaceWindow then re-checks size and position.
function FGT.ApplyWindowScale(s)
    s = s or 1
    FGT.windowScale = s
    local old = main:GetScale()
    if math.abs(old - s) < 0.001 then return end
    local l, t = main:GetLeft(), main:GetTop()
    main:SetScale(s)
    if l and t and ForeverGoalTrackerDB then
        ForeverGoalTrackerDB.frameLeft, ForeverGoalTrackerDB.frameTop = l * old / s, t * old / s
    end
    FGT.PlaceWindow()
    FGT.LayoutSettings()
end

function FGT.ResetWindow()
    local DB = ForeverGoalTrackerDB
    if not DB then return end
    FGT.sessionWidth, FGT.sessionHeight = FGT.DefaultSize()
    DB.frameLeft, DB.frameTop = nil, nil
    FGT.PlaceWindow()
    LayoutGoalList()
    if selectedId then SelectGoal(selectedId, true) end
    FGT.LayoutSettings()
end

-- ------------------------------------------------------------
-- Options > AddOns: a short page with a button to the real settings.
-- ------------------------------------------------------------
do
    local op = CreateFrame("Frame")
    op.name = FGT.NAME
    local t = op:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", 16, -16)
    t:SetText(FGT.NAME)
    local d = op:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -8)
    d:SetText("Settings live in the tracker window, behind the gear icon.")
    local b = NewButton(op, "Open settings", function()
        if SettingsPanel and SettingsPanel:IsShown() then pcall(HideUIPanel, SettingsPanel) end
        if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then pcall(HideUIPanel, InterfaceOptionsFrame) end
        FGT.OpenSettings()
    end)
    b:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, -12)
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        pcall(function()
            local cat = Settings.RegisterCanvasLayoutCategory(op, FGT.NAME)
            Settings.RegisterAddOnCategory(cat)
        end)
    elseif InterfaceOptions_AddCategory then
        pcall(InterfaceOptions_AddCategory, op)
    end
end

end

-- Key Bindings (Bindings.xml): Options > Keybindings > AddOns.
BINDING_HEADER_FOREVERGOALTRACKER = "Forever Goal Tracker"
BINDING_NAME_FGT_TOGGLE = "Open or close the tracker"
function ForeverGoalTracker_Toggle() FGT.ToggleFrame() end

-- ============================================================
-- Toggle / init
-- ============================================================
function FGT.ToggleFrame()
    if main:IsShown() then
        main:Hide()
    else
        local a = FGT.Setting("alpha") -- fade in to the chosen opacity
        main:SetAlpha(0)
        main:Show()
        if UIFrameFadeIn then
            UIFrameFadeIn(main, 0.15, 0, a)
        else
            main:SetAlpha(a)
        end
    end
end

-- ============================================================
-- Chat greeting, finished-goal announcements and the banner
-- ============================================================
do -- scoped (200-local budget)
local CHEERS = {
    "You got this!", "Look at you go!", "Let's get it!", "One step closer.",
    "Keep that momentum.", "Legends are built one step at a time.", "Onward, hero!",
    "Today's a good day for progress.", "The grind is paying off.",
    "Your future self says thanks.", "Small steps, epic loot.", "Nothing can stop you now.",
    "Fortune favors the persistent.", "Every run counts.", "Keep stacking those wins.",
    "You're on a roll.", "Make it a legendary day.", "Azeroth won't conquer itself.",
    "Steady hands, big rewards.", "The best loot goes to the stubborn.",
}
local PRAISE = {
    "Well earned.", "Legendary.", "Take a bow.", "What a moment.",
    "One for the history books.", "Nicely done.",
}
local function Pick(list) return list[math.random(#list)] end

-- Clickable chat links. The chat frame hands every clicked link to
-- SetItemRef; ours ("fgt:...") open the tracker, everything else goes
-- on to the game's own handler untouched.
local function GoalLink(goal)
    return "|cffffd100|Haddon:" .. ADDON .. ":goal:" .. goal.id .. "|h[" .. goal.name .. "]|h|r"
end
local OPEN_LINK = "|cffffd100|Haddon:" .. ADDON .. ":open|h[Open tracker]|h|r"

function FGT.OpenToGoal(id)
    if not main:IsShown() then FGT.ToggleFrame() end
    if id and #ActiveGoals() > 0 then
        FGT.ShowTab("tracker")
        SelectGoal(id)
    elseif #ActiveGoals() == 0 then
        FGT.ShowTab("library")
    end
end

-- Never replace the game's SetItemRef: a replaced global taints every chat
-- link click, and Blizzard blocks protected actions such as Copy Character
-- Name. Current links use the game's "addon" link type, which it routes to
-- the SetItemRef event untainted. Old "fgt:" links already in chat history
-- are caught by a secure post-hook.
-- A goal you aren't tracking (the Library notices in chat): open the Library with its preview.
function FGT.OpenLibraryGoal(id)
    local goal = id and FGT.GoalById(id)
    if not goal then return end
    if not main:IsShown() then FGT.ToggleFrame() end
    FGT.ShowTab("library")
    local preview = FGT.LibraryPreview
    if preview and not preview:IsSelected(goal) then preview:CardClick(goal) end
end

local function HandleOurLink(kind, id)
    if kind == "library" then return FGT.OpenLibraryGoal(id) end
    FGT.OpenToGoal(kind == "goal" and id or nil)
end
if EventRegistry and EventRegistry.RegisterCallback then
    EventRegistry:RegisterCallback("SetItemRef", function(_, link)
        if type(link) == "string" and link:sub(1, 6) == "addon:" then
            local _, name, kind, id = strsplit(":", link)
            if name == ADDON then HandleOurLink(kind, id) end
        end
    end, FGT)
end
if type(SetItemRef) == "function" then
    hooksecurefunc("SetItemRef", function(link)
        if type(link) == "string" and link:sub(1, 4) == "fgt:" then
            local _, kind, id = strsplit(":", link)
            HandleOurLink(kind, id)
        end
    end)
end

-- 1. A few seconds after login or /reload, once the login chatter has
-- passed: overall progress and a random cheer.
function FGT.LoginGreeting()
    if not FGT.Setting("greeting") then return end
    local function say()
        local goals = ActiveGoals()
        if #goals == 0 then
            print(TAG .. "your tracker is empty. " .. OPEN_LINK .. " to pick your first goal.")
            return
        end
        local d, t = OverallProgress()
        local pct = d / math.max(1, t) * 100
        pct = (pct >= 100) and 100 or math.floor(pct)
        local cheer
        if pct >= 100 then
            cheer = "Every goal complete. Time to pick new ones!"
        elseif pct == 0 then
            cheer = "Every legend starts at zero. Let's get it!"
        else
            cheer = Pick(CHEERS)
        end
        print(TAG .. string.format("You've completed |cffffffff%d%%|r of your goals. %s ", pct, cheer) .. OPEN_LINK)
    end
    if C_Timer and C_Timer.After then C_Timer.After(4, say) else say() end
end

-- 2. The banner: a gold-edged tile near the top of the screen with the
-- goal's icon and name. It plays the same celebration as the list,
-- holds for a few seconds (longer while hovered), and opens the goal
-- when clicked. Several at once queue up.
---@type any
local toast
local queue = {}
local HOLD, FADE_IN, FADE_OUT = 6, 0.25, 0.6

local function BuildToast()
    toast = CreateFrame("Button", nil, UIParent, "BackdropTemplate")
    toast:SetSize(340, 64)
    toast.fgtOwn = true -- our tooltips are drawn darker
    toast:SetPoint("TOP", UIParent, "TOP", 0, -70)
    -- one layer above the tracker window (HIGH), so the window's lines
    -- and panels never draw across the banner
    toast:SetFrameStrata("DIALOG")
    Etch(toast, STYLE.window, 12)
    toast.icon = NewIcon(toast, 42)
    toast.icon:SetPoint("LEFT", toast, "LEFT", 12, 0)
    toast.label = NewTitleString(toast, 10)
    toast.label:SetPoint("TOPLEFT", toast.icon, "TOPRIGHT", 10, -3)
    toast.label:SetText("Goal complete")
    toast.name = NewFontString(toast, 14, "", 1, 1, 1)
    toast.name:SetPoint("TOPLEFT", toast.label, "BOTTOMLEFT", 0, -5)
    toast.name:SetPoint("RIGHT", toast, "RIGHT", -40, 0)
    toast.name:SetJustifyH("LEFT")
    toast.name:SetWordWrap(false)
    toast.doneCheck = toast:CreateTexture(nil, "OVERLAY")
    toast.doneCheck:SetTexture(FGT.Icon("check-white"))
    toast.doneCheck:SetSize(14, 14)
    toast.doneCheck:SetPoint("RIGHT", toast, "RIGHT", -10, 1)
    toast.doneCheck:SetDesaturated(true)
    toast.doneCheck:SetVertexColor(C.DONE[1], C.DONE[2], C.DONE[3])
    FGT.AddCelebrationFX(toast, 3, 56)
    toast.doneGlow:Show()
    toast:SetScript("OnClick", function(self)
        local id = self.goalId
        self.life = HOLD + FADE_IN -- skip straight to the fade out
        FGT.OpenToGoal(id)
    end)
    -- Fade and timing run on a child frame: the celebration itself
    -- uses the banner's own OnUpdate.
    toast.driver = CreateFrame("Frame", nil, toast)
    toast.driver:SetScript("OnUpdate", function(_, elapsed)
        local t = toast
        -- hovering holds it on screen (but never mid-fade)
        local holding = t.life >= FADE_IN and t.life < FADE_IN + HOLD and t:IsMouseOver()
        if not holding then t.life = t.life + elapsed end
        local life = t.life
        if life < FADE_IN then
            t:SetAlpha(life / FADE_IN)
        elseif life < FADE_IN + HOLD then
            t:SetAlpha(1)
            if not t.played then
                t.played = true
                if FGT.Setting("celebrations") ~= "off" then FGT.CelebrateRow(t) end
            end
        elseif life < FADE_IN + HOLD + FADE_OUT then
            t:SetAlpha(1 - (life - FADE_IN - HOLD) / FADE_OUT)
        else
            t:Hide()
            FGT.NextToast()
        end
    end)
    toast:Hide()
end

function FGT.NextToast()
    local goal = table.remove(queue, 1)
    if not goal then return end
    if not toast then BuildToast() end
    toast.goalId = goal.id
    toast.icon:SetIcon(goal.icon, FGT.categoryColors[goal.category] or C.ACCENT)
    toast.name:SetText(goal.name)
    toast.life, toast.played = 0, false
    toast:SetAlpha(0)
    toast:Show()
end

-- force: /goals testbanner shows both whatever the settings say.
local function Announce(goal, force)
    if force or FGT.Setting("completeChat") then
        print(TAG .. "You just completed " .. GoalLink(goal) .. "! " .. Pick(PRAISE))
    end
    if force or FGT.Setting("completeBanner") then
        table.insert(queue, goal)
        if not (toast and toast:IsShown()) then FGT.NextToast() end
    end
end

-- Optional sound when a whole goal finishes (off by default). Sound kit
-- IDs from Wowhead's UI sounds (https://www.wowhead.com/sounds/user-interface):
-- 888 LEVELUP, 878 igQuestListComplete (the quest turn-in chime).
FGT.SOUNDS = { levelup = 888, questturnin = 878 }

function FGT.PlayGoalSound(which)
    local id = FGT.SOUNDS[which]
    if id and PlaySound then pcall(PlaySound, id, FGT.Setting("soundChannel")) end
end

function FGT.GoalCompleteSound()
    FGT.PlayGoalSound(FGT.Setting("sound"))
end

-- Optional screenshot when a goal finishes (Settings, off by default).
-- Waits a moment so the banner (or the card's celebration) is in the
-- picture; goals finishing together give one screenshot. The game saves
-- it in its Screenshots folder; addons can't choose the name or place.
function FGT.GoalScreenshot()
    if not FGT.Setting("screenshot") or FGT.shotPending or not Screenshot then return end
    FGT.shotPending = true
    C_Timer.After(1.2, function()
        FGT.shotPending = nil
        pcall(Screenshot)
    end)
end

-- /goals testbanner: plays the announcement for the open goal (or the
-- first goal on the tracker) without changing any progress.
function FGT.TestBanner()
    local DB = ForeverGoalTrackerDB
    local goal
    for _, g in ipairs(FGT.goals) do
        if DB and g.id == DB.selected then goal = g end
    end
    goal = goal or ActiveGoals()[1] or FGT.goals[1]
    print(TAG .. "Test banner (no progress changed):")
    Announce(goal, true)
    FGT.GoalCompleteSound() -- the chosen sound and channel, like a real finish
    FGT.GoalScreenshot()
end

-- Remembers which goals are finished (DB.goalsDone) so each one is
-- announced once, the moment it finishes. Goals finished with the
-- window open celebrate in the list instead, so they're only noted.
-- The first run after updating just takes stock, quietly.
function FGT.CheckGoalCompletions()
    local DB = ForeverGoalTrackerDB
    if not DB then return end
    local first = type(DB.goalsDone) ~= "table"
    if first then DB.goalsDone = {} end
    -- When each goal was finished (time()), for "Completed Oct 6, 2026".
    -- Goals already finished before dates existed simply have none.
    if type(DB.goalDates) ~= "table" then DB.goalDates = {} end
    local quiet = first or main:IsShown() or DB.demoBackup -- no banners for demo goals
    for _, g in ipairs(ActiveGoals()) do
        local d, t = GoalProgress(g)
        if t > 0 and d == t then
            if not DB.goalsDone[g.id] then
                DB.goalsDone[g.id] = true
                if not first then DB.goalDates[g.id] = time() end
                if not first and not DB.demoBackup then FGT.GoalCompleteSound(); FGT.GoalScreenshot() end
                if not quiet then Announce(g) end
            end
        else
            DB.goalsDone[g.id] = nil
            DB.goalDates[g.id] = nil
        end
    end
end
end

-- Let Escape close the window like any other Blizzard panel. Registering
-- with UISpecialFrames is the standard way and works on every client.
-- (The old OnKeyDown + SetPropagateKeyboardInput approach throws an
-- ADDON_ACTION_BLOCKED error in combat on the modern engine that
-- Warcraft Forever runs on, and could eat keypresses.)
tinsert(UISpecialFrames, "ForeverGoalTrackerFrame")

-- ScrollFrame/content heights measured while the window (and everything
-- inside it) is still hidden aren't always reliable, so re-measure both
-- scroll areas the moment the window actually becomes visible.
main:SetScript("OnShow", function()
    if not FGT.sessionWindowOpened then
        FGT.sessionWindowOpened = true
        FGT.sessionWidth, FGT.sessionHeight = FGT.DefaultSize()
        -- Each session starts at the default size and centered. An anchor
        -- from a differently sized window would shift its visual center.
        if ForeverGoalTrackerDB then
            ForeverGoalTrackerDB.frameLeft, ForeverGoalTrackerDB.frameTop = nil, nil
        end
    end
    if FGT.PlaceWindow then FGT.PlaceWindow() end -- screen is final by now
    LayoutGoalList()
    listScrollObj:Update()
    if FGT.ShowTab and ForeverGoalTrackerDB then FGT.ShowTab(ForeverGoalTrackerDB.tab) end
    if selectedId then
        SelectGoal(selectedId, true)
    end
end)

-- Size and position the window from saved data, measured against the
-- real screen at this moment. Saved spot missing or off-screen ->
-- centered. Always ends anchored TOPLEFT so drags start clean.
function FGT.PlaceWindow()
    if not ForeverGoalTrackerDB then return end
    UpdateResizeBounds()
    local defaultW, defaultH = FGT.DefaultSize()
    local w, h = ClampFrameSize(FGT.sessionWidth or defaultW, FGT.sessionHeight or defaultH)
    main:SetSize(w, h)
    FGT.sessionWidth, FGT.sessionHeight = w, h
    local left, top = ForeverGoalTrackerDB.frameLeft, ForeverGoalTrackerDB.frameTop
    local sc = FGT.windowScale or 1 -- positions are in the window's own (scaled) units
    local sw, sh = FGT.ScreenSize()
    sw, sh = sw / sc, sh / sc
    main:ClearAllPoints()
    if left and top then
        -- nudge a saved spot back on screen rather than recentering, so a
        -- fraction of a pixel of UI-scale rounding can't move the window
        left = math.max(0, math.min(sw - w, left))
        top = math.max(h, math.min(sh, top))
        main:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    else
        main:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", math.floor((sw - w) / 2), math.floor((sh + h) / 2))
    end
end

-- Finish wiring the resize grip now that LayoutGoalList/SelectGoal
-- exist: once the user releases the drag, save the new size and
-- reflow the goal list and the currently-open goal's steps to the
-- new width.
resizeGrip:SetScript("OnMouseUp", function(self)
    if not isSizing then return end
    self:SetScript("OnUpdate", nil)
    FGT.LightResizeGrip(self:IsMouseOver())
    FGT.sizeStart = nil
    isSizing = false
    NormalizeAnchor()
    SavePosition()
    local cw, ch = ClampFrameSize(main:GetWidth(), main:GetHeight())
    if math.abs(main:GetWidth() - cw) > 0.5 or math.abs(main:GetHeight() - ch) > 0.5 then
        main:SetSize(cw, ch)
    end
    if ForeverGoalTrackerDB then
        FGT.sessionWidth, FGT.sessionHeight = cw, ch
    end
    if FGT.RailFit then FGT.RailFit() end -- Rail.lua: a narrow window folds the goals list
    LayoutGoalList()
    if selectedId then
        SelectGoal(selectedId, true)
    end
end)

-- ============================================================
-- Minimap button
-- ============================================================
local minimapButton = CreateFrame("Button", "ForeverGoalTrackerMinimapButton", Minimap)
minimapButton:SetSize(31, 31)
minimapButton:SetFrameStrata("MEDIUM")
FGT.minimapButton = minimapButton -- for the "Minimap button" setting
minimapButton:SetFrameLevel(8)
minimapButton:RegisterForClicks("LeftButtonUp")
minimapButton:RegisterForDrag("LeftButton")
minimapButton:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

local mmBackground = minimapButton:CreateTexture(nil, "BACKGROUND")
mmBackground:SetSize(20, 20)
mmBackground:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
mmBackground:SetPoint("TOPLEFT", 7, -5)

local mmIcon = minimapButton:CreateTexture(nil, "ARTWORK")
mmIcon:SetSize(21, 21)
mmIcon:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\minimap")
mmIcon:SetPoint("TOPLEFT", 6, -5)

local mmBorder = minimapButton:CreateTexture(nil, "OVERLAY")
mmBorder:SetSize(53, 53)
mmBorder:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
mmBorder:SetPoint("TOPLEFT")

local function UpdateMinimapButtonPosition()
    local angle = math.rad(ForeverGoalTrackerDB.minimapPos or 200)
    -- Sit on the rim of whatever size minimap this client has (a fixed
    -- 80 put the button just outside Forever's smaller minimap).
    local radius = (Minimap:GetWidth() or 140) / 2 + 5
    local x = math.cos(angle) * radius
    local y = math.sin(angle) * radius
    minimapButton:ClearAllPoints()
    minimapButton:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

minimapButton:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
        local mx, my = Minimap:GetCenter()
        local px, py = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        px, py = px / scale, py / scale
        local angle = math.deg(Atan2(py - my, px - mx))
        ForeverGoalTrackerDB.minimapPos = angle
        UpdateMinimapButtonPosition()
    end)
end)

minimapButton:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
end)

minimapButton:SetScript("OnClick", function()
    FGT.ToggleFrame()
end)

minimapButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine(FGT.NAME)
    -- Progress at a glance: overall, then each favorite's next step.
    local active = ForeverGoalTrackerDB and ActiveGoals() or {}
    if #active > 0 then
        local d, t = OverallProgress()
        GameTooltip:AddLine(string.format("%d%% overall  ·  %d of %d goals complete",
            math.floor(d / math.max(1, t) * 100 + 0.5), CountGoalsComplete(), #active), C.INK2[1], C.INK2[2], C.INK2[3])
        local favs = ForeverGoalTrackerDB.favorites or {}
        local list = {}
        for _, g in ipairs(active) do if favs[g.id] then table.insert(list, g) end end
        table.sort(list, function(a, b) return (a.short or a.name) < (b.short or b.name) end)
        local star = "|T" .. FGT.Icon("star") .. ":12:12|t "
        for i, g in ipairs(list) do
            if i > 5 then break end
            local gd, gt = GoalProgress(g)
            GameTooltip:AddLine(" ")
            GameTooltip:AddDoubleLine(star .. (g.short or g.name), string.format("%d%%", math.floor(gd / math.max(1, gt) * 100 + 0.5)),
                C.TITLE[1], C.TITLE[2], C.TITLE[3], C.INK2[1], C.INK2[2], C.INK2[3])
            local nxt = FGT.NextStep(g)
            local on = not nxt and FGT.CompletedOn(g)
            if nxt then
                GameTooltip:AddLine("Next: " .. nxt, C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
            else
                GameTooltip:AddLine(on and ("Completed " .. on) or "Complete", C.DONE[1], C.DONE[2], C.DONE[3])
            end
        end
        GameTooltip:AddLine(" ")
    end
    GameTooltip:AddLine("Click to open tracker", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Drag to move this button", 0.7, 0.7, 0.7)
    GameTooltip:Show()
end)

minimapButton:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("ADDON_LOADED")
initFrame:SetScript("OnEvent", function(self, event, name)
    if name ~= ADDON then return end
    EnsureDB()
    FGT.MergeBlankRealms() -- (before the planner goals: they are named after their character's record)
    if FGT.LoadPlannerGoals then FGT.LoadPlannerGoals() end
    BuildWatchList()
    -- v1.6 one-time fix: v1.5 counted any character for the epic mount
    -- riding/gold/purchase tasks, so clear those ticks and let the new
    -- race-specific rules re-check them.
    -- v1.6.2 one-time fix: the "met the Wintersaber Trainers" step could
    -- tick off from the game's default Neutral answer for unmet factions.
    -- Clear it (and the bogus saved standings) and let the fixed rule
    -- re-check.
    if not ForeverGoalTrackerDB.repFix then
        local p = ForeverGoalTrackerDB.progress.frostsaber
        if p then p[2] = nil end
        for _, c in pairs(ForeverGoalTrackerDB.characters or {}) do
            for fid, r in pairs(c.reps or {}) do
                if r.standing == 4 and (r.value or 0) == 0 then c.reps[fid] = nil end
            end
        end
        ForeverGoalTrackerDB.repFix = true
    end
    if not ForeverGoalTrackerDB.mountRaceFix then
        local p = ForeverGoalTrackerDB.progress.epicmounts
        if p then
            for key in pairs(p) do
                if key:match("^%d+_[234]_piece$") then p[key] = nil end
            end
        end
        ForeverGoalTrackerDB.mountRaceFix = true
    end
    -- v2.1.2 one-time fix: tips moved out of the step lists, so saved
    -- ticks shift to their step's new number (false = step removed).
    if not ForeverGoalTrackerDB.tipsFix then
        local rep = { [1] = false, [2] = false, [3] = 1, [4] = 2, [5] = 3, [6] = 4 }
        local pvpMount = { [1] = false, [2] = 1, [3] = 2 }
        local remap = {
            ashbringer = { [7] = 6, [8] = false, [9] = false },
            benediction = { [4] = 3, [5] = 4, [6] = 5, [7] = false },
            lokdelar = { [8] = 7 },
            rhokdelar = { [6] = false },
            set_viper = { [6] = false },
            pvp_mount_ally = pvpMount, pvp_mount_horde = pvpMount,
            pvp_avmount_ally = pvpMount, pvp_avmount_horde = pvpMount,
        }
        for _, id in ipairs({ "rep_timbermaw", "rep_thorium", "rep_argentdawn", "rep_cenarion",
                "rep_zandalar", "rep_hydraxian", "rep_nozdormu", "pvp_wsg_ally", "pvp_wsg_horde",
                "pvp_ab_ally", "pvp_ab_horde", "pvp_av_ally", "pvp_av_horde" }) do
            remap[id] = rep
        end
        for id, map in pairs(remap) do
            local old = ForeverGoalTrackerDB.progress[id]
            if old then
                local new = {}
                for k, v in pairs(old) do
                    local to = map[k]
                    if to == nil then
                        new[k] = new[k] or v
                    elseif to then
                        new[to] = new[to] or v
                    end
                end
                ForeverGoalTrackerDB.progress[id] = new
            end
        end
        ForeverGoalTrackerDB.tipsFix = true
    end
    -- v2.3.1 one-time fix: steps you can't check off ("Join a raid team",
    -- "Get a group") became tips, so later ticks move up one.
    if not ForeverGoalTrackerDB.stepsFix231 then
        local zg = { [1] = false, [2] = 1, [3] = 2 }
        local remap = {
            ashbringer = { [3] = false, [4] = 3, [5] = 4, [6] = 5 },
            mount_deathcharger = { [2] = false, [3] = 2, [4] = 3 },
            mount_raptor = zg, mount_tiger = zg,
        }
        for id, map in pairs(remap) do
            local old = ForeverGoalTrackerDB.progress[id]
            if old then
                local new = {}
                for k, v in pairs(old) do
                    local to = map[k]
                    if to == nil then
                        new[k] = new[k] or v
                    elseif to then
                        new[to] = new[to] or v
                    end
                end
                ForeverGoalTrackerDB.progress[id] = new
            end
        end
        ForeverGoalTrackerDB.stepsFix231 = true
    end
    -- "Large goal photos" left Settings (Karl, 2026-10-14): everyone gets the
    -- large photos, including players who had turned them off.
    if ForeverGoalTrackerDB.settings then ForeverGoalTrackerDB.settings.tallGoalArt = nil end
    -- One-time fix: racial mounts gained an Exalted step at position 2
    -- (any race of the faction can buy them), so steps 2-4 of the eight
    -- Classic races move down one. Skyborne (part 9) keeps its 4 steps.
    if not ForeverGoalTrackerDB.mountsFix then
        local p = ForeverGoalTrackerDB.progress.epicmounts
        if p then
            local new = {}
            for key, v in pairs(p) do
                local s, i, rest = key:match("^(%d+)_(%d+)(_.*)$")
                s, i = tonumber(s), tonumber(i)
                if s and s <= 8 and i >= 2 then key = s .. "_" .. (i + 1) .. rest end
                new[key] = new[key] or v
            end
            ForeverGoalTrackerDB.progress.epicmounts = new
        end
        ForeverGoalTrackerDB.mountsFix = true
    end
    -- One-time fix: the racial mounts' Exalted step used to tick itself
    -- when any character of that race existed, which showed a tick to
    -- other races who still need the reputation. It now ticks only at
    -- Exalted, so clear the ticks that rule made (the auto log says why).
    if not ForeverGoalTrackerDB.exaltedRaceFix then
        local p = ForeverGoalTrackerDB.progress.epicmounts
        local log = ForeverGoalTrackerDB.autoLog or {}
        if p then
            for si = 1, 8 do
                local key = si .. "_2_piece"
                local why = log["epicmounts:" .. key]
                if p[key] and why and why:match("^race ") then
                    p[key] = nil
                    log["epicmounts:" .. key] = nil
                end
            end
        end
        ForeverGoalTrackerDB.exaltedRaceFix = true
    end
    -- Same for the Winterspring Frostsaber's Darnassus step (step 7).
    if not ForeverGoalTrackerDB.frostRaceFix then
        local p = ForeverGoalTrackerDB.progress.frostsaber
        local log = ForeverGoalTrackerDB.autoLog or {}
        local why = log["frostsaber:7"]
        if p and p[7] and why and why:match("^race ") then
            p[7] = nil
            log["frostsaber:7"] = nil
        end
        ForeverGoalTrackerDB.frostRaceFix = true
    end
    -- Preserve sparse ticks when preparation tips leave the guide and level
    -- requirements become explicit. Run after the older positional remaps.
    if not ForeverGoalTrackerDB.guideFix20261011Final then
        local maps = {
            sulfuras = { [11]=false, [12]=11, [13]=12 },
            frostsaber = { [2]=false, [3]=2, [4]=3, [5]=4, [6]=5, [7]=6, [8]=7 },
            mount_dreadsteed = { [1]=2, [2]=3, [3]=4, [4]=false, [5]=8, [6]=12, [7]=13 },
        }
        local levelGoals = {"benediction", "lokdelar", "rhokdelar", "att_mc", "att_bwl"}
        if ForeverGoalTrackerDB.guideFix20261011 then
            -- The first beta reload already applied the shorter guide pass.
            maps = {mount_dreadsteed = {[5]=8, [6]=12, [7]=13}}
        else
            for _, id in ipairs({"mount_charger", "att_naxx", "wolfsbane"}) do
                levelGoals[#levelGoals+1] = id
            end
        end
        maps.mount_tiger = {[1]=false, [2]=1}
        maps.mount_raptor = {[1]=false, [2]=1}
        maps.mount_deathcharger = {[2]=false, [3]=2}
        for _, id in ipairs(levelGoals) do
            maps[id] = {}
            for i=1,32 do maps[id][i] = i+1 end
        end
        for id, map in pairs(maps) do
            local old = ForeverGoalTrackerDB.progress[id]
            if old then
                local new = {}
                for key, value in pairs(old) do
                    local target = map[key]
                    if target == nil then target = key end
                    if target then new[target] = value end
                end
                ForeverGoalTrackerDB.progress[id] = new
            end
        end
        ForeverGoalTrackerDB.guideFix20261011Final = true
    end
    -- Insert the sword-training prerequisite without moving saved quest ticks.
    if not ForeverGoalTrackerDB.wolfsbaneTrainingFix then
        local old = ForeverGoalTrackerDB.progress.wolfsbane
        if old then
            local new = {}
            for key, value in pairs(old) do
                new[type(key) == "number" and key >= 2 and key + 1 or key] = value
            end
            ForeverGoalTrackerDB.progress.wolfsbane = new
        end
        ForeverGoalTrackerDB.wolfsbaneTrainingFix = true
    end
    -- The Fishing Extravaganza gained a "Learn Fishing" first step, so its
    -- saved ticks move down one place.
    if not ForeverGoalTrackerDB.fishingLearnFix then
        local old = ForeverGoalTrackerDB.progress.fishing_extravaganza
        if old then
            local new = {}
            for key, value in pairs(old) do
                new[type(key) == "number" and key + 1 or key] = value
            end
            ForeverGoalTrackerDB.progress.fishing_extravaganza = new
        end
        ForeverGoalTrackerDB.fishingLearnFix = true
    end
    -- 2026-12-11: the Forever raids gained every boss as a step and Taldramir its full quest line.
    -- Each goal's old single step is now its last, so a saved tick (and its auto log reason) moves there.
    if not ForeverGoalTrackerDB.bossSteps20261211 then
        local log = ForeverGoalTrackerDB.autoLog
        for id, last in pairs({ raid_hyjal = 13, raid_barrow = 8, taldramir = 16 }) do
            local old = ForeverGoalTrackerDB.progress[id]
            if old and old[1] ~= nil then
                old[last], old[1] = old[last] or old[1], nil
            end
            if log and log[id .. ":1"] then
                log[id .. ":" .. last], log[id .. ":1"] = log[id .. ":" .. last] or log[id .. ":1"], nil
            end
        end
        ForeverGoalTrackerDB.bossSteps20261211 = true
    end
    -- v2.2.0 one-time fix: Tier 3 materials were a placeholder list and are
    -- now each piece's real recipe. The token and scraps lines kept their
    -- place; the crafting materials changed, so clear their ticks (owned
    -- pieces tick them again).
    if not ForeverGoalTrackerDB.t3RecipeFix then
        local p = ForeverGoalTrackerDB.progress.tier3
        if p then
            for key in pairs(p) do
                local m = key:match("^%d+_%d+_m(%d+)$")
                if m and tonumber(m) >= 3 then p[key] = nil end
            end
        end
        ForeverGoalTrackerDB.t3RecipeFix = true
    end
    -- The combined "All Attunements and Keys" goal became nine separate
    -- goals; if it was on the tracker, put all nine there instead.
    if ForeverGoalTrackerDB.active.raid_attunements then
        for _, id in ipairs({ "att_mc", "att_ony", "att_bwl", "att_naxx", "key_ubrs",
                "key_scholo", "key_brd", "key_strat", "key_dm" }) do
            ForeverGoalTrackerDB.active[id] = true
        end
        ForeverGoalTrackerDB.active.raid_attunements = nil
        ForeverGoalTrackerDB.progress.raid_attunements = nil
        if ForeverGoalTrackerDB.selected == "raid_attunements" then ForeverGoalTrackerDB.selected = "att_mc" end
    end
    -- Onyxia's attunement then split by faction (the chains share no quests).
    if ForeverGoalTrackerDB.active.att_ony then
        local f = UnitFactionGroup and UnitFactionGroup("player")
        ForeverGoalTrackerDB.active.att_ony_ally = (f ~= "Horde") or nil
        ForeverGoalTrackerDB.active.att_ony_horde = (f ~= "Alliance") or nil
        ForeverGoalTrackerDB.active.att_ony = nil
        ForeverGoalTrackerDB.progress.att_ony = nil
        if ForeverGoalTrackerDB.selected == "att_ony" then ForeverGoalTrackerDB.selected = "att_mc" end
    end
    -- Molten Core and Blackwing Lair attunements grew from one step to
    -- three; the old single tick (the turn-in) now belongs on step 3.
    for _, id in ipairs({ "att_mc", "att_bwl" }) do
        local p = ForeverGoalTrackerDB.progress[id]
        if p and p[1] and not ForeverGoalTrackerDB.attuneSteps then p[3] = true end
    end
    ForeverGoalTrackerDB.attuneSteps = true
    FGT.MigrateArmorSets(ForeverGoalTrackerDB)
    FGT.MigrateAQMaterials(ForeverGoalTrackerDB)
    -- Forever's epic racial mounts now save gold before training (Data.lua BuildMountTasks), so
    -- the Riding and savings steps traded places. Move their ticks with them, once. Skyborne,
    -- the 9th mount, has no reputation step: its pair sits one step earlier.
    if FGT.isForever and not ForeverGoalTrackerDB.foreverMountOrder then
        local p = ForeverGoalTrackerDB.progress.epicmounts
        for si = 1, 9 do
            local a = si == 9 and 2 or 3
            local ka, kb = si .. "_" .. a .. "_piece", si .. "_" .. (a + 1) .. "_piece"
            if p then p[ka], p[kb] = p[kb], p[ka] end
        end
        ForeverGoalTrackerDB.foreverMountOrder = true
    end
    -- Image effects became Full / Subtle / Off (it was on or off)
    local saved = ForeverGoalTrackerDB.settings
    if saved and (saved.imageEffects == false or saved.imageEffects == true) then
        saved.imageEffects = saved.imageEffects and nil or "off"
    end
    if FGT.ApplyTargets then FGT.ApplyTargets() end -- player-set targets (gold, honorable kills)
    ApplyAutoRules() -- re-check against the saved roster from earlier sessions

    -- Re-clamp against the CURRENT screen every load, not just the
    -- fixed size caps - this is what self-heals a previously
    -- saved oversized window (or one saved on a bigger monitor) back
    -- to something that actually fits and keeps the resize grip
    -- reachable. Scale first: placement measures in scaled units.
    FGT.windowScale = FGT.Setting("scale")
    -- Retire the withdrawn font choice, including a saved Modern selection.
    if ForeverGoalTrackerDB.settings then ForeverGoalTrackerDB.settings.typeStyle = nil end
    FGT.ApplyTypeStyle(true) -- normal startup layout follows below
    main:SetScale(FGT.windowScale)
    main:SetAlpha(FGT.Setting("alpha"))
    FGT.PlaceWindow()

    for i, m in ipairs(sortModes) do
        if m.key == ForeverGoalTrackerDB.sortMode then
            sortModeIndex = i
            break
        end
    end
    sortDesc = ForeverGoalTrackerDB.sortDesc and true or false
    sortBar.dir:SetReversed(sortDesc)
    UpdateSortLabel()
    LayoutGoalList()

    SelectGoal(ForeverGoalTrackerDB.selected)
    FGT.ShowTab(ForeverGoalTrackerDB.tab)
    FGT.RefreshOverall()

    UpdateMinimapButtonPosition()
    minimapButton:SetShown(FGT.Setting("minimap"))
    -- re-place once the minimap has its final size after login
    if C_Timer and C_Timer.After then C_Timer.After(1, UpdateMinimapButtonPosition) end

    if FGT.firstRun then
        print(TAG .. "welcome! Type |cffffffff/goals|r or click the minimap button, then add goals from the Goal Library.")
    end
    self:UnregisterEvent("ADDON_LOADED")
end)

-- Handy for other code (and testing) to jump to a goal.
FGT.SelectGoal = function(id) SelectGoal(id) end
-- Narrow bridge for the separate Materials panel; keep main-chunk locals stable.
FGT.MaterialsUI = {
    main = main, detail = detailPanel, list = listPanel, resizeGrip = resizeGrip, colors = C, styles = STYLE,
    font = NewFontString, title = NewTitleString, bar = NewBar, etch = Etch,
    scroll = CreateScrollArea, gradient = ApplyHGradient, flat = Flat,
    charKey = CharKey, watch = WATCH.items,
    goal = function()
        local DB = ForeverGoalTrackerDB
        local goal = FGT.GoalById(selectedId)
        if DB and goal and IsActive(goal) then return goal end
    end,
    redraw = function() if selectedId then SelectGoal(selectedId, true) end end,
    reflow = function()
        local goal = FGT.GoalById(selectedId)
        if goal then RefreshSteps(goal); FGT.UpdateDetailViewport() end
    end,
}
FGT.PopoutUI = {
    icon = NewIcon,
    vgradient = ApplyVGradient,
    render = function(goal, view)
        local rim, quality = FGT.stepRim, FGT.stepQuality
        local ok, err = pcall(RefreshSteps, goal, view)
        FGT.stepRim, FGT.stepQuality = rim, quality
        if not ok then error(err) end
    end,
    active = IsActive, progress = GoalProgress,
    selected = function() return FGT.GoalById(selectedId) end,
    redraw = function() if ForeverGoalTrackerDB then SelectGoal(selectedId, true) end end,
    content = stepsContainer, header = stepsHeader, rows = stepRowPool, headers = headerRowPool,
}
-- Narrow refresh bridge for runtime planner goals (also rechecks already-owned items).
function FGT.RefreshPlannerGoals(goal)
    -- list cards set their name once when built: a renamed gear set renames its card too
    local row = goal and goalRows[goal.id]
    if row then row.name:SetText(goal.short or goal.name) end
    -- and its icon, which follows the set's spec
    if row then row.icon:SetIcon(FGT.GoalIcon(goal), FGT.categoryColors[goal.category] or C.ACCENT) end
    if goal and goal.plannerOwner then
        -- The last scan didn't look for a new set's items: watch them, and when the set is the
        -- logged-in character's, count what they have now (Karl, 2026-12-21: a worn circlet wasn't
        -- checked off). Only adds; the next scan is the full record.
        local c = goal.plannerOwner == CharKey() and (ForeverGoalTrackerDB.characters or {})[goal.plannerOwner] or nil
        if c then c.items = c.items or {} end
        local named = false
        for _, step in ipairs(goal.steps) do
            local rule = step.auto
            CollectRule(rule)
            local n = c and rule and type(rule.item) == "number" and ItemCount(rule.item) or 0
            if c and n > 0 then c.items[rule.item] = n end
            named = named or (rule and rule.bonusName ~= nil)
        end
        if c and named then c.owned = c.owned or {}; ScanOwnedNames(c.owned) end
    end
    ApplyAutoRules(goal)
    FGT.CheckGoalCompletions()
    LayoutGoalList()
    RefreshGoalList()
    FGT.RefreshOverall()
    if selectedId then SelectGoal(selectedId, true) end
    if FGT.RefreshPopout then FGT.RefreshPopout() end
end
FGT.headerRows = headerRowPool
FGT.stepRows = stepRowPool

do -- scoped (200-local budget)
-- ============================================================
-- Keep the roster current
-- ============================================================
-- Records the logged-in character on login, every XP tick and every
-- level up, then refreshes the window if it's open. XP ticks are
-- throttled to one redraw per second.
local lastRedraw = 0
-- A step row's small count bar (buffs, trades, kills, friends, a statistic, a level). It glides
-- toward a new count when the row still shows the same step, and jumps when the pooled row has
-- just been given another step, so a redraw never slides a bar in from another goal's value.
function FGT.MiniProgress(row, key, cur, max)
    local bar = row.miniBar
    bar.instant = (bar.progressKey ~= key) or FGT.quietCelebrate or nil
    bar.progressKey = key
    bar:SetProgress(cur, max)
    bar.instant = nil
end

local function RefreshOpenWindow()
    FGT.CheckGoalCompletions() -- announces goals finished while closed
    if FGT.RefreshPopout then FGT.RefreshPopout() end
    if not main:IsShown() then return end
    if FGT.PaintGearOwned then FGT.PaintGearOwned() end
    if ForeverGoalTrackerDB and ForeverGoalTrackerDB.tab == "library" and FGT.LayoutLibrary then
        FGT.LayoutLibrary()
        if FGT.RefreshOverall then FGT.RefreshOverall() end
    elseif selectedId then
        SelectGoal(selectedId, true)
    end
end

-- Full scan + rule pass. Bag and money events can fire in bursts, so
-- they're coalesced into one scan half a second after the last one.
-- Goals you aren't tracking still tick in the background. When that finishes one (or one of a
-- group's parts: a mount, a class set), or an item you now hold counts toward one, chat says so
-- with a link that opens it in the Library (Karl, 2026-11-17). Only for ticks made while you play,
-- never the login catch-up; each goal speaks once a session, three lines at most per check.
-- Returns how many of the last pass's ticks were for goals you track, for "3 steps checked off".
do
    local said = {}
    local function Part(goal, key)
        if not goal.group then return nil end
        if type(key) == "number" then return key end
        return tonumber(tostring(key):match("^(%d+)_"))
    end
    local function Tracked(goal, key)
        if goal.plannerOwner then return true end -- your own gear sets
        local part = Part(goal, key)
        if part then return PartSelected(goal, part) end
        return IsActive(goal)
    end
    local function Finished(goal, part)
        if part and goal.sections then
            local section = goal.sections[part]
            for pi, piece in ipairs(section and section.pieces or FGT.EMPTY) do
                local d, t = FGT.PieceProgress(goal.id, part, pi, piece)
                if d < t then return false end
            end
            return section ~= nil
        elseif part then
            return IsStepDone(goal.id, part)
        end
        local d, t = GoalProgress(goal)
        return t > 0 and d >= t
    end
    local function Link(goal, part)
        local section = part and goal.sections and goal.sections[part]
        local name = section and (goal.name .. ": " .. section.name) or goal.name
        return "|cffffd100|Haddon:" .. ADDON .. ":library:" .. goal.id .. "|h[" .. name .. "]|h|r"
    end
    local function Entry(goal, key)
        if type(key) == "number" then return goal.steps and goal.steps[key] end
        local si, pi = tostring(key):match("^(%d+)_(%d+)_piece$")
        local section = si and goal.sections and goal.sections[tonumber(si)]
        return section and section.pieces[tonumber(pi)]
    end
    function FGT.LibraryNotices(announce)
        local ticks, tracked = FGT.autoTicks or FGT.EMPTY, 0
        local lines, extra, seen = {}, 0, {}
        for _, t in ipairs(ticks) do
            local goal = FGT.GoalById(t[1])
            if goal and Tracked(goal, t[2]) then
                tracked = tracked + 1
            elseif goal then
                local part = Part(goal, t[2])
                local id = goal.id .. ":" .. tostring(part or "")
                local card = goal.armorParent and FGT.GoalById(goal.armorParent) or goal
                if announce and not seen[id] and FGT.LibraryAvailable and FGT.LibraryAvailable(card) then
                    local line
                    if Finished(goal, part) then
                        if said[id] ~= "done" then
                            said[id] = "done"
                            line = "You completed " .. Link(goal, part) .. ", a Library goal you're not tracking."
                        end
                    elseif not said[id] then
                        -- an item you now hold that this goal needs
                        local entry = Entry(goal, t[2])
                        local rule = type(entry) == "table" and entry.auto
                        local item = rule and AsList(rule.item)[1]
                        if item then
                            said[id] = "step"
                            local name, itemLink = FGT.ItemInfo(item)
                            -- (an item the game hasn't loaded yet has no name to show)
                            line = ((itemLink or name) and ("Your " .. (itemLink or name)) or "An item you have")
                                .. " counts toward " .. Link(goal, part)
                                .. ", a Library goal you're not tracking."
                        end
                    end
                    if line then
                        seen[id] = true
                        if #lines < 3 then lines[#lines + 1] = line else extra = extra + 1 end
                    end
                end
            end
        end
        if FGT.Setting("libraryChat") then
            for _, line in ipairs(lines) do print(TAG .. line) end
            if extra > 0 then
                print(TAG .. extra .. " more Library goal" .. (extra == 1 and "" or "s") .. " you're not tracking moved forward.")
            end
        end
        return tracked
    end
end

local lootPending, lootSaid = {}, {}
local function ScanNow(announce)
    RecordCharacter()
    -- Items looted since the last scan: say what the goals still need, once per item every few seconds.
    if next(lootPending) then
        local now = GetTime and GetTime() or 0
        for id in pairs(lootPending) do
            lootPending[id] = nil
            if FGT.Setting("lootChat") and (not lootSaid[id] or now - lootSaid[id] >= 5) then
                local needs = FGT.ItemNeeds and FGT.ItemNeeds(id) or {}
                local most
                for _, entry in ipairs(needs) do
                    if not most or entry.remaining > most then most = entry.remaining end
                end
                if most then
                    lootSaid[id] = now
                    local name, link = FGT.ItemInfo(id)
                    print(TAG .. "Looted " .. (link or name or ("item " .. id)) .. ", " ..
                        (most > 0 and (most .. " to go") or "you have enough") .. ".")
                end
            end
        end
    end
    local changed = ApplyAutoRules()
    -- the count is goals you track; the others get their own lines (FGT.LibraryNotices)
    changed = FGT.LibraryNotices(announce and not FGT.firstRun)
    if changed > 0 and announce and not FGT.firstRun and FGT.Setting("stepChat") then
        print(TAG .. string.format("%d step%s checked off automatically.",
            changed, changed == 1 and "" or "s"))
    end
    RefreshOpenWindow()
end

-- ============================================================
-- Edit goal: goals built on one number (gold, honorable kills) carry
-- a `target` in their data. Right-click > Edit goal (or the pencil on the goal page) saves the
-- player's number in DB.targets[id]; the name and steps are rebuilt from
-- it (each step a fraction of the target, rounded to two significant
-- figures), and the goal's ticks are re-checked from scratch.
-- ============================================================
do
    local function Nice(v)
        if v < 100 then return math.max(1, math.floor(v + 0.5)) end
        local mag = 10 ^ (math.floor(math.log10(v)) - 1)
        return math.floor(v / mag + 0.5) * mag
    end
    local function Commas(n)
        local s = tostring(math.floor(n))
        while true do
            local k
            s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
            if k == 0 then return s end
        end
    end
    FGT.Commas = Commas

    function FGT.TargetOf(goal)
        local t = goal.target
        if not t then return nil end
        local saved = ForeverGoalTrackerDB and ForeverGoalTrackerDB.targets and ForeverGoalTrackerDB.targets[goal.id]
        return saved or t.default
    end

    function FGT.ApplyTargets()
        for _, goal in ipairs(FGT.goals) do
            local t = goal.target
            if t then
                local value = FGT.TargetOf(goal)
                if t.name then
                    goal.name = string.format(t.name, Commas(value))
                    -- cards set their name once when built
                    local row, card = goalRows[goal.id], FGT.libCards and FGT.libCards[goal.id]
                    if row then row.name:SetText(goal.short or goal.name) end
                    if card then card.name:SetText(goal.name) end
                end
                for i, frac in ipairs(t.marks) do
                    -- a goal with a `one` text always starts at its first (Duelist: first duel)
                    local n = (i == 1 and t.one) and 1 or (frac == 1) and value or Nice(value * frac)
                    local step = goal.steps[i]
                    step.text = (n == 1 and t.one) or string.format(t.step, Commas(n))
                    step.auto = step.auto or {}
                    if t.kind == "money" then step.auto.money = n * 10000
                    elseif t.kind == "stat" then step.auto.stat = { id = t.stat, value = n, what = t.what }
                    else step.auto[t.kind] = n end
                end
            end
        end
    end

    -- value nil: back to the default
    function FGT.SetTarget(goal, value)
        local DB = ForeverGoalTrackerDB
        if not (DB and goal.target) then return end
        DB.targets = DB.targets or {}
        if value == goal.target.default then value = nil end
        DB.targets[goal.id] = value
        FGT.ApplyTargets()
        -- the old ticks were for other numbers: check again from scratch
        DB.progress[goal.id] = {}
        if FGT.resetUndo and FGT.resetUndo.id == goal.id then FGT.resetUndo = nil end
        FGT.quietCelebrate = true -- a lower target you already reach: no fireworks
        ApplyAutoRules()
        LayoutGoalList()
        RefreshOpenWindow()
        FGT.quietCelebrate = nil
        print(TAG .. goal.name .. ": target set to " .. Commas(FGT.TargetOf(goal)) .. " " .. goal.target.unit .. ".")
    end

    -- The card: goal name, a number box, Save, and "Reset to default".
    function FGT.CloseTargetCard()
        local T = FGT.targetCard
        if T then T:Hide(); T.catcher:Hide(); T.box:ClearFocus() end
    end

    function FGT.OpenTargetCard(goal)
        FGT.CloseNoteCard(true)
        local T = FGT.targetCard
        if not T then
            T = CreateFrame("Frame", nil, main, "BackdropTemplate")
            T:SetFrameLevel(main:GetFrameLevel() + 60)
            T:SetClampedToScreen(true)
            T:SetSize(260, 146)
            Etch(T, { top = { 0.10, 0.09, 0.08 }, bottom = { 0.03, 0.03, 0.03 }, edge = { 0.78, 0.61, 0.10, 1 } }, 12)
            T:EnableMouse(true)
            T.catcher = CreateFrame("Button", nil, main)
            T.catcher:SetAllPoints(main)
            T.catcher:SetFrameLevel(main:GetFrameLevel() + 55)
            T.catcher:RegisterForClicks("AnyUp")
            T.catcher:SetScript("OnClick", FGT.CloseTargetCard)

            T.title = NewTitleString(T, 13)
            T.title:SetPoint("TOPLEFT", 14, -14)
            T.title:SetText("Edit goal")
            T.sub = NewFontString(T, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
            T.sub:SetPoint("TOPLEFT", T.title, "BOTTOMLEFT", 0, -4)
            T.sub:SetPoint("RIGHT", T, "RIGHT", -14, 0)
            T.sub:SetJustifyH("LEFT")

            T.box = CreateFrame("EditBox", nil, T, "BackdropTemplate")
            T.box:SetSize(130, 24)
            T.box:SetPoint("TOPLEFT", T.sub, "BOTTOMLEFT", 0, -12)
            Skin(T.box, { 0, 0, 0, 0.6 }, C.BOX_RING)
            T.box:SetAutoFocus(false)
            FGT.RegisterFont(T.box, "body", 12, "")
            T.box:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3])
            T.box:SetTextInsets(8, 8, 0, 0)
            T.box:SetMaxLetters(9)
            T.unit = NewFontString(T, 11, "", C.INK2[1], C.INK2[2], C.INK2[3])
            T.unit:SetPoint("LEFT", T.box, "RIGHT", 8, 0)
            T.warn = NewFontString(T, 10, "", 1.00, 0.50, 0.42)
            T.warn:SetPoint("TOPLEFT", T.box, "BOTTOMLEFT", 0, -6)

            T.save = CreateFrame("Button", nil, T, "BackdropTemplate")
            T.save:SetSize(90, 24)
            T.save:SetPoint("BOTTOMLEFT", T, "BOTTOMLEFT", 14, 14)
            Etch(T.save, STYLE.button, 10)
            T.save.text = NewFontString(T.save, 11, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
            T.save.text:SetPoint("CENTER")
            T.save.text:SetText("Save")
            T.save:SetScript("OnEnter", function(self) self:SetEtch(STYLE.btnHover) end)
            T.save:SetScript("OnLeave", function(self) self:SetEtch(STYLE.button) end)

            T.reset = CreateFrame("Button", nil, T)
            T.reset.text = NewFontString(T.reset, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
            T.reset.text:SetPoint("CENTER")
            T.reset:SetPoint("LEFT", T.save, "RIGHT", 10, 0)
            T.reset:SetScript("OnEnter", function(self) self.text:SetTextColor(C.TITLE[1], C.TITLE[2], C.TITLE[3]) end)
            T.reset:SetScript("OnLeave", function(self) self.text:SetTextColor(C.INK2[1], C.INK2[2], C.INK2[3]) end)
            T.reset:SetScript("OnClick", function()
                local g = T.goal
                FGT.CloseTargetCard()
                FGT.SetTarget(g, nil)
            end)

            local function Save()
                local t = T.goal.target
                local n = tonumber(((T.box:GetText() or ""):gsub("[,%.%s]", "")))
                if not n or n < t.min or n > t.max then
                    T.warn:SetText("Pick a number from " .. Commas(t.min) .. " to " .. Commas(t.max) .. ".")
                    return
                end
                local g = T.goal
                FGT.CloseTargetCard()
                FGT.SetTarget(g, math.floor(n))
            end
            T.save:SetScript("OnClick", Save)
            T.box:SetScript("OnEnterPressed", Save)
            T.box:SetScript("OnEscapePressed", FGT.CloseTargetCard)
            T.box:SetScript("OnTextChanged", function() T.warn:SetText("") end)
            -- new frames start shown
            T:Hide()
            T.catcher:Hide()
            FGT.targetCard = T
        end

        T.goal = goal
        local t = goal.target
        T.sub:SetText(goal.name)
        T.unit:SetText(t.unit)
        T.box:SetText(Commas(FGT.TargetOf(goal)))
        T.warn:SetText("")
        local custom = FGT.TargetOf(goal) ~= t.default
        T.reset.text:SetText("Reset to " .. Commas(t.default))
        T.reset:SetSize(math.ceil(T.reset.text:GetStringWidth()) + 8, 24)
        T.reset:SetShown(custom)

        local x, y = GetCursorPosition()
        local scale = T:GetEffectiveScale()
        T:ClearAllPoints()
        T:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale + 8, y / scale - 8)
        T:Show()
        T.catcher:Show()
        T.box:SetFocus()
        T.box:HighlightText()
    end
end

-- ============================================================
-- Auction House prices for "or buy it" steps. The addon does not scan the
-- Auction House itself: it reads the price another addon saved at its last
-- scan (Auctionator, then TradeSkillMaster), and asks that addon (or the
-- game's own Auction House) to search when it is open.
-- ============================================================
do
    local CALLER = "Forever Goal Tracker" -- (the name Auctionator's API asks callers for)
    -- Auctionator's public API (Auctionator.API.v1), when it is installed
    local function AuctionatorAPI()
        local addon = rawget(_G, "Auctionator")
        return addon and addon.API and addon.API.v1
    end
    FGT.BUY_HEX = "c9b37a" -- the parchment gold of the other small step links ("show on map")
    -- { price = copper, source = "Auctionator", age = days or nil, market = true when TSM's market value },
    -- or nil and whether a price addon is installed at all
    function FGT.AuctionPrice(itemId, link)
        local api = AuctionatorAPI()
        if api then
            local ok, price
            if link and api.GetAuctionPriceByItemLink then ok, price = pcall(api.GetAuctionPriceByItemLink, CALLER, link) end
            if not (ok and price) and api.GetAuctionPriceByItemID then ok, price = pcall(api.GetAuctionPriceByItemID, CALLER, itemId) end
            if ok and type(price) == "number" and price > 0 then
                local age
                if api.GetAuctionAgeByItemID then
                    local fine, days = pcall(api.GetAuctionAgeByItemID, CALLER, itemId)
                    age = fine and type(days) == "number" and days or nil
                end
                return { price = price, source = "Auctionator", age = age }
            end
        end
        local tsm = rawget(_G, "TSM_API")
        if tsm and tsm.GetCustomPriceValue then
            local itemString = "i:" .. itemId
            if link and tsm.ToItemString then
                local ok, str = pcall(tsm.ToItemString, link)
                if ok and type(str) == "string" then itemString = str end
            end
            for _, source in ipairs({ "DBMinBuyout", "DBMarket" }) do
                local ok, price = pcall(tsm.GetCustomPriceValue, source, itemString)
                if ok and type(price) == "number" and price > 0 then
                    return { price = price, source = "TradeSkillMaster", market = source == "DBMarket" }
                end
            end
        end
        return nil, (api or tsm) and true or false
    end
    -- 12 [gold] 34 [silver] 5 [copper]: each number with its coin after it, as the game shows money
    -- (a coin that is zero is left out, unless the whole amount is)
    FGT.needsTips = {} -- (the steps' "Needs Tailoring" tooltips, by goal and step)
    -- Codex's white warning icon, tinted the alert red inline (a 64x64 texture). (The recipe line
    -- under a crafted step goes without an icon: Karl, 2026-12-03.)
    FGT.ALERT_ICON = "|T" .. FGT.Icon("warning-white") .. ":14:14:0:-5:64:64:0:64:0:64:255:90:74|t"
    local COINS = { "Interface\\MoneyFrame\\UI-GoldIcon", "Interface\\MoneyFrame\\UI-SilverIcon", "Interface\\MoneyFrame\\UI-CopperIcon" }
    function FGT.MoneyText(copper)
        copper = math.floor(copper or 0)
        local parts = { math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100 }
        local out = {}
        for i, n in ipairs(parts) do
            if n > 0 or (i == 3 and #out == 0) then out[#out + 1] = n .. "|T" .. COINS[i] .. ":0:0:2:0|t" end
        end
        return table.concat(out, " ")
    end
    local function AuctionOpen()
        local classic, modern = rawget(_G, "AuctionFrame"), rawget(_G, "AuctionHouseFrame")
        return (classic and classic.IsShown and classic:IsShown()) or (modern and modern.IsShown and modern:IsShown()) or false
    end
    FGT.AuctionOpen = AuctionOpen
    -- the item's name with its planned random bonus, as the Auction House lists it
    local function BuyName(itemId, bonusId)
        local name = FGT.ItemInfo(itemId)
        local gear = FGT.GearCatalog and FGT.GearCatalog.Get(itemId)
        if gear and bonusId and FGT.GearCatalog.BonusName then return FGT.GearCatalog.BonusName(gear, bonusId) end
        -- (a recipe item the game hasn't sent yet: the planner's list knows its name)
        local recipe = not (name or gear) and FGT.GearCatalog and FGT.GearCatalog.RecipeItem and FGT.GearCatalog.RecipeItem(itemId)
        return name or (gear and gear.name) or (recipe and recipe.name)
    end
    function FGT.ShowBuyTip(owner, itemId, bonusId)
        local link = bonusId and FGT.GearCatalog and FGT.GearCatalog.BonusLink(itemId, bonusId) or nil
        local found, installed = FGT.AuctionPrice(itemId, link)
        GameTooltip:SetOwner(owner, "ANCHOR_CURSOR")
        GameTooltip:AddLine("Buy " .. (BuyName(itemId, bonusId) or "it") .. " on the Auction House", 1, 1, 1, true)
        if found then
            GameTooltip:AddDoubleLine(found.market and "Market value" or "Lowest buyout", FGT.MoneyText(found.price),
                C.INK2[1], C.INK2[2], C.INK2[3], 1, 1, 1)
            local when = found.age and (found.age == 0 and ", today" or found.age == 1 and ", 1 day ago" or (", " .. found.age .. " days ago")) or ""
            GameTooltip:AddLine("From " .. found.source .. "'s last scan" .. when .. ".", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
        elseif installed then
            GameTooltip:AddLine("No price yet: your auction addon hasn't seen it in a scan.", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
        else
            GameTooltip:AddLine("Install Auctionator or TradeSkillMaster to see its price here.", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
        end
        GameTooltip:AddLine(AuctionOpen() and "Click: search the Auction House" or "Click at the Auction House to search for it",
            C.TITLE[1], C.TITLE[2], C.TITLE[3])
        GameTooltip:Show()
    end
    -- Search for it: Auctionator's search when it is installed, else the game's own Auction House.
    function FGT.BuyClick(itemId, bonusId)
        local name = BuyName(itemId, bonusId)
        if not name then return false end
        if not AuctionOpen() then
            print(TAG .. "Open the Auction House, then click buy it to search for " .. name .. ".")
            return false
        end
        local api = AuctionatorAPI()
        if api and api.MultiSearchExact and pcall(api.MultiSearchExact, CALLER, { name }) then return true end
        local browse, search = rawget(_G, "BrowseName"), rawget(_G, "AuctionFrameBrowse_Search")
        if browse and search then
            local tab = rawget(_G, "AuctionFrameTab1")
            if tab and tab.Click then tab:Click() end
            browse:SetText(name)
            return pcall(search)
        end
        local modern = rawget(_G, "AuctionHouseFrame")
        local bar = modern and modern.SearchBar
        if bar and bar.SearchBox and bar.StartSearch then
            bar.SearchBox:SetText(name)
            return pcall(bar.StartSearch, bar)
        end
        return false
    end
end

-- ============================================================
-- Item and Wowhead links on steps. A step whose rule names an item
-- (set pieces, materials to gather) shows the game's item tooltip on
-- hover and links the item in chat on shift-click; right-click opens a
-- small card with the Wowhead page (item, or else quest) selected for
-- Ctrl+C, since addons can't open a browser.
-- ============================================================
do
    -- items whose name or quality wasn't loaded yet when their step was
    -- drawn; the open goal redraws when the game sends their details
    local waiting = {}

    -- entry: the step itself, whose `links` name other items the text
    -- mentions ({ { id, name }, ... }: Lok'delar's Ancient Rune Etched Stave)
    function FGT.SetStepLinks(row, rule, entry)
        row.itemId = rule and AsList(rule.item)[1] or nil
        row.questId = rule and (AsList(rule.quest)[1] or AsList(rule.questTaken)[1]) or nil
        row.itemNames = rule and (rule.bonusName and { rule.bonusName } or rule.owned and AsList(rule.owned)) or nil
        row.bonusId = rule and rule.bonusName and rule.bonus or nil
        row.extraLinks = type(entry) == "table" and entry.links or nil
        FGT.LinkItemName(row)
    end

    -- standard WoW quality colors, for when the game can't tell us
    local QUALITY_HEX = { [0] = "9d9d9d", [1] = "ffffff", [2] = "1eff00", [3] = "0070dd", [4] = "a335ee", [5] = "ff8000" }

    -- Item names inside the step text become links in their quality color
    -- (purple epic, blue rare...), so hovering a name shows the item
    -- (Karl). Colors come from the game, or else from the goal's data
    -- (FGT.stepQuality: set pieces stay purple even where Forever removed
    -- them), or white. Names come from the game or our data; a plural "s"
    -- joins the link ("Elementium Bars").
    function FGT.LinkItemName(row)
        local text = row.text:GetText()
        -- (names already inside a link are skipped below, so {item:} tags
        -- and a second pass are safe)
        if type(text) ~= "string" then return end
        -- { id, names... }: the step's extra items first, then the rule's
        -- first item, so a longer name is linked before a shorter one it
        -- holds ("Eye of Sulfuras" before "Sulfuras")
        local items = {}
        for _, l in ipairs(row.extraLinks or {}) do table.insert(items, { l[1], { l[2] }, l.variants and l }) end
        if row.itemId then
            local names = {}
            for _, n in ipairs(row.itemNames or {}) do table.insert(names, n) end
            table.insert(items, { row.itemId, names })
        end
        local done = {}
        for _, it in ipairs(items) do
            local id, names, variants = it[1], it[2], it[3]
            -- a mount type sold in several colors ("Swift Ram"): its own link,
            -- whose tooltip lists the colors (FGT.ShowVariantsTip)
            local linkType = "item:" .. id
            -- a planned random bonus rides on the link (Cat.BonusLink, each client's own): its tooltip shows the roll
            if row.bonusId and id == row.itemId and FGT.GearCatalog then linkType = FGT.GearCatalog.BonusLink(id, row.bonusId) end
            if variants then
                FGT.variants = FGT.variants or {}
                FGT.variants[id] = { name = names[1], items = variants.variants, npc = variants.npc, vendor = variants.vendor }
                linkType = "fgtvariants:" .. id
            end
            ---@type string?
            local name, _, quality = FGT.ItemInfo(id)
            if variants then name = nil end -- "Swift Ram", not "Swift Brown Ram"
            -- the item's own name goes first, except under a planned random bonus: then the full
            -- name ("Ivycloth Cloak of Healing") is linked whole, the bare name only as a fallback
            local at = (row.bonusId and id == row.itemId) and (#names + 1) or 1
            if not name and not variants then
                -- an item Forever hasn't revealed: the planner's database still
                -- knows its name and quality, so it stays a link (its tooltip
                -- says "Not revealed yet")
                local gear = FGT.GearCatalog and FGT.GearCatalog.Get(id)
                if gear then table.insert(names, at, gear.name); quality = quality or gear.q end
            end
            if not name then
                -- (never ask again for an item the game said it doesn't have:
                -- its "no" answer redrew the list, which asked again, in a loop)
                if not variants and not FGT.ItemMissing(id) then
                    waiting[id] = true
                    if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
                end
            else
                table.insert(names, at, name)
                -- "Lok'delar, Stave of the Ancient Keepers" is "Lok'delar" in steps
                local short = name:match("^(.-), ")
                if short then table.insert(names, at + 1, short) end
            end
            quality = quality or FGT.stepQuality
            -- white and grey items would vanish in the near-white step text,
            -- so they get a pale parchment tone instead (softer than the gold
            -- goal links); green and up keep the game's quality colors (Karl)
            local hex = (quality == 1 and "f0dcb0") or (quality == 0 and "b3a68c") or QUALITY_HEX[quality] or "f0dcb0"
            local color = "|cff" .. hex
            -- drawn before the game sent the item: remember the color, so
            -- the real one can fade in when it arrives
            if not name and not variants then FGT.linkPrevHex[id] = hex end
            local linked = false
            for _, n in ipairs(names) do
                -- the first spot that isn't already inside a link ('Rise,
                -- Thunderfury!' is a quest link; the item comes after it)
                local from = 1
                while not done[n] and not linked do
                    local s, e = text:find(n, from, true)
                    if not s then break end
                    if not text:sub(1, s - 1):find("|H[^|]*|h[^|]*$") then -- not inside a link
                        if text:sub(e + 1, e + 1) == "s" then e = e + 1 end
                        text = text:sub(1, s - 1) .. color .. "|H" .. linkType .. "|h"
                            .. text:sub(s, e) .. "|h|r" .. text:sub(e + 1)
                        done[n] = true
                        linked = true
                    else
                        from = e + 1
                    end
                end
                if linked then break end
            end
        end
        -- "Craft X with Tailoring, or buy it": "buy it" shows the Auction House price and searches for it
        if row.itemId then
            local s, e = text:find(", or buy it", 1, true)
            if s then
                text = text:sub(1, s + 4) .. "|cff" .. FGT.BUY_HEX .. "|Hfgtbuy:" .. row.itemId .. (row.bonusId and (":" .. row.bonusId) or "")
                    .. "|hbuy it|h|r" .. text:sub(e + 1)
            end
        end
        row.text:SetText(text)
    end

    -- Items the game can't give us: Forever keeps new items (the raid
    -- sets) hidden until players find them after launch, so their details
    -- never arrive. The server says so (success = false), or we give up
    -- after a couple of seconds (FGT.itemAskedAt).
    -- A "no" lasts a minute, then the game is asked again: Forever reveals
    -- items while you play (Wit's Edge, Karl 2026-11-12), and a no that
    -- lasted the whole session hid them until a reload.
    -- itemMissing[id] = when the game said no
    FGT.itemMissing, FGT.itemAskedAt = {}, {}
    FGT.ITEM_RETRY = 60
    function FGT.ItemMissing(id)
        local t, asked, now = FGT.itemMissing[id], FGT.itemAskedAt[id], GetTime()
        if (t and now - t >= FGT.ITEM_RETRY) or (asked and now - asked >= FGT.ITEM_RETRY) then
            FGT.itemMissing[id], FGT.itemAskedAt[id] = nil, nil -- forget it: ask afresh
            return false
        end
        return t ~= nil
    end
    local function Unavailable(id)
        if FGT.ItemMissing(id) then return true end
        local asked = FGT.itemAskedAt[id]
        return asked and GetTime() - asked > 2
    end
    FGT.ItemUnavailable = Unavailable

    -- {item:ID:name} in steps and tips (FGT.LinkText): the item's link in
    -- its quality color (white and grey items in parchment, like step
    -- links); asks the game for the item so the page redraws when it comes
    function FGT.ItemTag(id, label)
        local _, _, q = FGT.ItemInfo(id)
        if not q then
            local gear = FGT.GearCatalog and FGT.GearCatalog.Get(id)
            q = gear and gear.q -- unrevealed in Forever: our database's quality
        end
        if not FGT.ItemInfo(id) and not FGT.ItemMissing(id) then
            waiting[id] = true
            if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
        end
        local hex = (q == 1 and "f0dcb0") or (q == 0 and "b3a68c") or QUALITY_HEX[q] or "f0dcb0"
        if not q then FGT.linkPrevHex[id] = hex end
        return "|cff" .. hex .. "|Hitem:" .. id .. "|h" .. label .. "|h|r"
    end

    local f = CreateFrame("Frame")
    pcall(f.RegisterEvent, f, "GET_ITEM_INFO_RECEIVED")
    f:SetScript("OnEvent", function(_, _, id, ok)
        if ok == false then
            FGT.itemMissing[id] = GetTime()
            waiting[id] = nil -- nothing new to draw
        end
        -- the open tooltip was waiting for this item: show the real one now
        if FGT.tip and FGT.tip.id == id and GameTooltip:IsOwned(FGT.tip.owner) then
            FGT.ShowItemTip(FGT.tip.owner, id, FGT.tip.rule, FGT.tip.name, FGT.tip.compare, nil, nil, FGT.tip.link)
        end
        if ok == false or not waiting[id] then return end
        waiting[id] = nil
        -- the redraw below lands in 0.3 s; the link eases to its color from there
        FGT.itemFade[id] = { GetTime() + 0.3, FGT.linkPrevHex[id] or "e8e8e8" }
        if f.pending then return end
        f.pending = true
        C_Timer.After(0.3, function() -- several items often arrive together
            f.pending = nil
            if main:IsShown() and selectedId then SelectGoal(selectedId, true) end
            if FGT.RefreshPopout then FGT.RefreshPopout() end
        end)
    end)

    -- The game's tooltip for an item, at the cursor (Karl), then how the
    -- step tracks it and what clicks do.
    -- name: the item's name from our data, shown when the game doesn't have it
    -- compare: also show the game's comparison with what you're wearing
    -- place: optional function(tip) that positions the tooltip instead of following the cursor
    -- link: optional full item link to show ("item:727:0:0:0:0:0:6": a planned random bonus)
    function FGT.ShowItemTip(owner, id, rule, name, compare, extra, place, link)
        FGT.tip = { owner = owner, id = id, rule = rule, name = name, compare = compare, link = link }
        GameTooltip.fgtNeedsItem = nil
        if place then GameTooltip:SetOwner(owner, "ANCHOR_NONE"); place(GameTooltip)
        else GameTooltip:SetOwner(owner, "ANCHOR_CURSOR") end
        local known = FGT.ItemInfo(id)
        if known then
            GameTooltip:SetHyperlink(link or ("item:" .. id))
        else
            -- not loaded: ask once, say "loading" briefly, then say it isn't
            -- in the game yet instead of the game's endless "Retrieving..."
            if not FGT.ItemMissing(id) and C_Item and C_Item.RequestLoadItemDataByID then
                waiting[id] = true -- if it arrives, the page's links get their color too
                C_Item.RequestLoadItemDataByID(id)
            end
            GameTooltip:AddLine(name or "Item", 1, 1, 1)
            if Unavailable(id) then
                -- WoW Forever hides every item until a player finds one after
                -- launch (Wowhead: "Item #... doesn't exist"), Classic ones
                -- included, so there it's "not revealed yet". On Classic Era
                -- an item the game can't give really isn't in the game.
                if FGT.isForever then
                    GameTooltip:AddLine("Not revealed yet", 1.00, 0.50, 0.42)
                    GameTooltip:AddLine("Item details are unavailable in Forever.",
                        C.INK2[1], C.INK2[2], C.INK2[3], true)
                else
                    GameTooltip:AddLine("Not in the game", 1.00, 0.50, 0.42)
                    GameTooltip:AddLine("The game has no details for this item.", C.INK2[1], C.INK2[2], C.INK2[3], true)
                end
            else
                FGT.itemAskedAt[id] = FGT.itemAskedAt[id] or GetTime()
                GameTooltip:AddLine("Loading item...", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
                C_Timer.After(2.1, function() -- still hovering? show the outcome
                    if FGT.tip and FGT.tip.id == id and GameTooltip:IsOwned(owner) then
                        FGT.ShowItemTip(owner, id, rule, name, compare, extra, place, link)
                    end
                end)
            end
        end
        if rule then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Completes when " .. DescribeRule(rule) .. ".", C.TITLE[1], C.TITLE[2], C.TITLE[3], true)
            local now = RuleReadout(rule)
            if now then
                GameTooltip:AddDoubleLine("Right now", now, C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], 1, 0.82, 0)
            end
        end
        if extra then extra(GameTooltip) end -- e.g. the drawer's collected line, ahead of Needed for
        FGT.AddItemNeeds(GameTooltip, id)
        if known and FGT.ItemCanPreview(id) then
            GameTooltip:AddLine(FGT.ItemMountID(id) and "Ctrl-click: preview mount" or "Ctrl-click: try on", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
        end
        if not compare then
            if known then GameTooltip:AddLine("Shift-click: link in chat", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true) end
            GameTooltip:AddLine("Right-click: Wowhead", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
        end
        GameTooltip:Show()
        -- the game's side-by-side comparison with your equipped item
        if compare and known and GameTooltip_ShowCompareItem then pcall(GameTooltip_ShowCompareItem, GameTooltip) end
    end

    -- A mount type sold in several colors ("Swift Ram", Karl): its name in
    -- epic purple, then each color with its icon, marked Owned when any
    -- of your characters has it (in bags, or learned in the mount
    -- collection), then how the step tracks it.
    function FGT.ShowVariantsTip(owner, firstId, rule)
        local v = FGT.variants and FGT.variants[firstId]
        if not v then return end
        local EPIC = { 0.64, 0.21, 0.93 }
        GameTooltip:SetOwner(owner, "ANCHOR_CURSOR")
        GameTooltip:AddLine(v.name, EPIC[1], EPIC[2], EPIC[3])
        GameTooltip:AddLine(string.format("Epic mount · %d colors", #v.items), 1, 1, 1)
        for _, it in ipairs(v.items) do
            local id, ourName = it[1], it[2]
            local name = FGT.ItemInfo(id) or ourName
            local icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id))
                or (GetItemIcon and GetItemIcon(id))
            local owned = ItemTotal({ id }) > 0 or OwnsName(function(n) return n == name or n == ourName end)
            GameTooltip:AddDoubleLine((icon and ("|T" .. icon .. ":16:16|t ") or "") .. name,
                owned and "Owned" or "", EPIC[1], EPIC[2], EPIC[3], C.DONE[1], C.DONE[2], C.DONE[3])
        end
        if rule then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Completes when you own any of them.", C.TITLE[1], C.TITLE[2], C.TITLE[3], true)
        end
        if FGT.ItemMountID(firstId) then
            GameTooltip:AddLine("Ctrl-click: cycle colors", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
        end
        GameTooltip:AddLine(v.npc and ("Right-click: " .. v.vendor .. " on Wowhead (all colors)")
            or "Right-click: Wowhead", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3], true)
        GameTooltip:Show()
    end

    -- a mount type's Wowhead link: its vendor's Sells tab (every color), else the first color
    function FGT.OpenVariantsWowhead(firstId)
        local v = FGT.variants and FGT.variants[firstId]
        if v and v.npc then
            FGT.OpenWowheadCard("npc", v.npc, v.name .. ": every color, sold by " .. v.vendor, "#sells")
        else
            FGT.OpenWowheadCard("item", firstId, v and v.name)
        end
    end

    -- puts the item's link in the chat box (opening it if needed)
    function FGT.InsertItemLink(id)
        local _, link = FGT.ItemInfo(id)
        if not link and Unavailable(id) then
            print(TAG .. (FGT.isForever and "that item isn't revealed in Forever yet, so it can't be linked."
                or "that item isn't in the game, so it can't be linked."))
        elseif not link then
            FGT.itemAskedAt[id] = FGT.itemAskedAt[id] or GetTime()
            if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
            print(TAG .. "that item's details are still loading. Shift-click again in a moment.")
        elseif FGT.Feedback and FGT.Feedback.TakeLink(link) then
            return -- typed into the feedback window instead
        elseif not (ChatEdit_InsertLink and ChatEdit_InsertLink(link)) then
            if ChatFrame_OpenChat then ChatFrame_OpenChat(link) end
        end
    end

    -- true when the click was a link action (the step doesn't tick)
    function FGT.StepLinkClick(row, button)
        if FGT.overLink then return true end -- the name's own link handled it
        if button == "RightButton" then
            if row.itemId and FGT.variants and FGT.variants[row.itemId] then
                GameTooltip:Hide()
                FGT.OpenVariantsWowhead(row.itemId)
            elseif row.itemId or row.questId then
                GameTooltip:Hide()
                FGT.OpenWowheadCard(row.itemId and "item" or "quest", row.itemId or row.questId, row.text:GetText())
                FGT.wowheadCard.row = row
            elseif FGT.Feedback then -- nothing to link: right-click offers feedback on the step
                GameTooltip:Hide()
                FGT.Feedback.ForStep(row)
            end
            return true
        end
        if IsShiftKeyDown() and row.itemId then
            FGT.InsertItemLink(row.itemId)
            return true
        end
        if FGT.PreviewItemClick(row.itemId, button, FGT.variants and FGT.variants[row.itemId] and FGT.variants[row.itemId].items) then return true end
        return false
    end

    -- The card: "Wowhead link", what it's for, the address selected.
    function FGT.CloseWowheadCard()
        local K = FGT.wowheadCard
        if K then K:Hide(); K.catcher:Hide(); K.box:ClearFocus() end
    end

    -- kind: item, quest or npc; anchor: a page section, like "#sells"
    -- npc: an FGT.NPCS entry; its card also shows where they stand and a
    -- button for the map pin (or TomTom waypoint)
    function FGT.OpenWowheadCard(kind, id, label, anchor, npc)
        local K = FGT.wowheadCard
        if not K then
            K = CreateFrame("Frame", nil, main, "BackdropTemplate")
            K:SetFrameLevel(main:GetFrameLevel() + 60)
            K:SetClampedToScreen(true)
            K:SetSize(340, 112)
            Etch(K, { top = { 0.10, 0.09, 0.08 }, bottom = { 0.03, 0.03, 0.03 }, edge = { 0.78, 0.61, 0.10, 1 } }, 12)
            K:EnableMouse(true)
            K.catcher = CreateFrame("Button", nil, main)
            K.catcher:SetAllPoints(main)
            K.catcher:SetFrameLevel(main:GetFrameLevel() + 55)
            K.catcher:RegisterForClicks("AnyUp")
            K.catcher:SetScript("OnClick", FGT.CloseWowheadCard)
            K.title = NewTitleString(K, 13)
            K.title:SetPoint("TOPLEFT", 14, -12)
            K.title:SetText("Wowhead link")
            K.sub = NewFontString(K, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
            K.sub:SetPoint("TOPLEFT", K.title, "BOTTOMLEFT", 0, -4)
            K.sub:SetPoint("RIGHT", K, "RIGHT", -14, 0)
            K.sub:SetJustifyH("LEFT")
            K.sub:SetWordWrap(false)
            K.box = CreateFrame("EditBox", nil, K, "BackdropTemplate")
            K.box:SetHeight(24)
            K.box:SetPoint("TOPLEFT", K.sub, "BOTTOMLEFT", 0, -10)
            K.box:SetPoint("RIGHT", K, "RIGHT", -14, 0)
            Skin(K.box, { 0, 0, 0, 0.6 }, C.BOX_RING)
            K.box:SetAutoFocus(false)
            FGT.RegisterFont(K.box, "body", 11, "")
            K.box:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3])
            K.box:SetTextInsets(8, 8, 0, 0)
            -- the address can't be edited: typing puts it back
            K.box:SetScript("OnTextChanged", function(self, user)
                if user then self:SetText(K.url); self:HighlightText() end
            end)
            K.box:SetScript("OnEscapePressed", FGT.CloseWowheadCard)
            K.box:SetScript("OnEnterPressed", FGT.CloseWowheadCard)
            K.box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
            K.hint = NewFontString(K, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
            K.hint:SetPoint("TOPLEFT", K.box, "BOTTOMLEFT", 0, -6)
            K.hint:SetText("Press Ctrl+C to copy, then paste it into your browser.")
            -- a quiet way to report something wrong with this step or its link
            K.report = CreateFrame("Button", nil, K)
            K.report:SetPoint("TOPLEFT", K.hint, "BOTTOMLEFT", 0, -6)
            K.report.text = NewFontString(K.report, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
            K.report.text:SetPoint("LEFT", 0, 0)
            K.report.text:SetText("Something wrong here? Send feedback")
            K.report:SetSize(K.report.text:GetStringWidth() + 4, 14)
            K.report:SetScript("OnEnter", function(self) self.text:SetTextColor(C.GOLD2[1], C.GOLD2[2], C.GOLD2[3]) end)
            K.report:SetScript("OnLeave", function(self) self.text:SetTextColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3]) end)
            K.report:SetScript("OnClick", function()
                local row, ctx = K.row, K.ctx
                FGT.CloseWowheadCard()
                if not FGT.Feedback then return end
                if row then FGT.Feedback.ForStep(row) else FGT.Feedback.Open(ctx) end
            end)
            -- NPC cards: where they stand, and a map button
            K.place = NewFontString(K, 11, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
            K.place:SetPoint("TOPLEFT", K.sub, "BOTTOMLEFT", 0, -10)
            K.place:SetPoint("RIGHT", K, "RIGHT", -14, 0)
            K.place:SetJustifyH("LEFT")
            K.map = CreateFrame("Button", nil, K, "BackdropTemplate")
            Etch(K.map, STYLE.button, 8)
            K.map.text = NewFontString(K.map, 10, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
            K.map.text:SetPoint("CENTER", 0, 0)
            function K.map:SetLabel(t)
                self.text:SetText(t)
                self:SetSize(math.max(64, math.ceil(self.text:GetStringWidth()) + 20), 22)
            end
            K.map:SetScript("OnEnter", function(self) self:SetEtch(STYLE.btnHover) end)
            K.map:SetScript("OnLeave", function(self) self:SetEtch(STYLE.button) end)
            K.map:SetScript("OnClick", function()
                if K.npc then FGT.ShowNpcOnMap(K.npc.id) end
                FGT.CloseWowheadCard()
            end)
            K.map:SetPoint("TOPLEFT", K.place, "BOTTOMLEFT", 0, -8)
            -- new frames start shown
            K:Hide()
            K.catcher:Hide()
            FGT.wowheadCard = K
        end
        local popupParent = FGT.Popout and FGT.Popout.open and not main:IsShown() and FGT.Popout.frame or main
        K:SetParent(popupParent)
        K:SetFrameLevel(popupParent:GetFrameLevel() + 60)
        K.catcher:SetParent(popupParent)
        K.catcher:ClearAllPoints(); K.catcher:SetAllPoints(popupParent)
        K.catcher:SetFrameLevel(popupParent:GetFrameLevel() + 55)
        local site = FGT.isForever and "forever" or "classic"
        if kind == "search" then -- (per-class quests have no single page)
            K.url = string.format("https://www.wowhead.com/%s/search?q=%s", site, (label or ""):gsub(" ", "+"))
        else
            K.url = string.format("https://www.wowhead.com/%s/%s=%d", site, kind, id) .. (anchor or "")
        end
        local name = kind == "item" and not anchor and FGT.ItemInfo(id) or nil
        K.sub:SetText(name or (label and label:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")) or "")
        K.box:SetText(K.url)
        -- the URL box sits under the NPC's place and map button, if any
        K.npc = npc
        K.row = nil -- the step it came from, if any (StepLinkClick sets it)
        K.ctx = { about = label and label:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1") or nil,
            itemId = kind == "item" and id or nil, questId = kind == "quest" and id or nil }
        K.report:SetShown(FGT.Feedback ~= nil)
        K.box:ClearAllPoints()
        if npc then
            K.title:SetText(npc.name)
            K.sub:SetText(npc.tag and ("<" .. npc.tag .. ">") or (npc.disguise and ("Found as " .. npc.disguise) or ""))
            local note = FGT.NpcNote(npc)
            local nr, ng, nb = FGT.NpcNoteColor(npc)
            K.place:SetText((npc.map and (npc.zone .. "  " .. string.format("%.1f, %.1f", npc.x, npc.y)) or (npc.where or ""))
                .. (note and string.format("\n|cff%02x%02x%02x%s|r", nr * 255, ng * 255, nb * 255, note) or ""))
            K.place:Show()
            K.map:SetShown(npc.map and true or false)
            K.map:SetLabel(FGT.UseTomTom() and "Set TomTom waypoint" or "Show on map")
            K.box:SetPoint("TOPLEFT", npc.map and K.map or K.place, "BOTTOMLEFT", 0, -10)
            K:SetHeight((npc.map and 176 or 142) + (note and 14 or 0) + ((not npc.map and npc.where) and 14 or 0) + 18)
        else
            K.title:SetText("Wowhead link")
            K.place:Hide()
            K.map:Hide()
            K.box:SetPoint("TOPLEFT", K.sub, "BOTTOMLEFT", 0, -10)
            K:SetHeight(130)
        end
        K.box:SetPoint("RIGHT", K, "RIGHT", -14, 0)
        local x, y = GetCursorPosition()
        local scale = K:GetEffectiveScale()
        K:ClearAllPoints()
        K:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale + 8, y / scale - 8)
        K:Show()
        K.catcher:Show()
        K.box:SetFocus()
        K.box:HighlightText()
    end
end

local scanPending = false
local function ScanSoon()
    if scanPending then return end
    scanPending = true
    local run = function() scanPending = false; ScanNow(true) end
    if C_Timer and C_Timer.After then C_Timer.After(0.5, run) else run() end
end

local rosterWatcher = CreateFrame("Frame")
for _, ev in ipairs({
    "PLAYER_LOGIN", "PLAYER_LEVEL_UP", "PLAYER_XP_UPDATE", "PLAYER_LOGOUT",
    "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_MONEY",
    "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED",
    "CHAT_MSG_LOOT", "UPDATE_FACTION", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "SKILL_LINES_CHANGED",
    "NEW_MOUNT_ADDED", "COMPANION_LEARNED", "PLAYER_PVP_RANK_CHANGED", "PLAYER_PVP_KILLS_CHANGED",
    "PLAYER_GUILD_UPDATE", "FRIENDLIST_UPDATE", "DUEL_FINISHED", "UI_INFO_MESSAGE",
}) do
    pcall(rosterWatcher.RegisterEvent, rosterWatcher, ev) -- skip events a client lacks
end
-- Applying an enchant to a worn item changes the item, not the equipment, so it needs this.
if not pcall(rosterWatcher.RegisterUnitEvent, rosterWatcher, "UNIT_INVENTORY_CHANGED", "player") then
    pcall(rosterWatcher.RegisterEvent, rosterWatcher, "UNIT_INVENTORY_CHANGED")
end
-- Does any worn item's enchant differ from this character's saved record?
function FGT.WornEnchantsChanged()
    local c = ForeverGoalTrackerDB and ForeverGoalTrackerDB.characters and ForeverGoalTrackerDB.characters[CharKey()]
    if not (c and GetInventoryItemLink) then return false end
    local saved = c.enchants or {}
    for slot = 1, 19 do
        local link, enchant = GetInventoryItemLink("player", slot), nil
        if link then enchant = link:match("item:%d+:(%d+)") end
        if enchant == "0" then enchant = nil end
        local had = saved[slot] and saved[slot]:match(":(%d+)$")
        if had ~= enchant then return true end
    end
    return false
end
-- Boss kills: ENCOUNTER_END (success) and BOSS_KILL both report the
-- encounter's name; it's stored on the character that was there.
-- A boss killed in a dungeon with a guildmate in the group, or in a raid with at least 5 (a
-- guild run, not a pickup that happens to hold a guildmate). ENCOUNTER_END and BOSS_KILL both
-- report one kill, so a name counts once a minute.
FGT.GUILD_RAID_MIN = 5
function FGT.CountGroupKill(me, name)
    local kind = IsInInstance and select(2, IsInInstance())
    if kind ~= "party" and kind ~= "raid" then return end
    FGT.lastKill = FGT.lastKill or {}
    local now = GetTime()
    if FGT.lastKill[name] and now - FGT.lastKill[name] < 60 then return end
    FGT.lastKill[name] = now
    if not (IsInGuild and IsInGuild() and UnitIsInMyGuild) then return end
    local prefix = (IsInRaid and IsInRaid()) and "raid" or "party"
    local mates = 0
    for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
        local unit = prefix .. i
        if UnitExists(unit) and not UnitIsUnit(unit, "player") and UnitIsInMyGuild(unit) then mates = mates + 1 end
    end
    me.counts = me.counts or {}
    if kind == "party" and mates >= 1 then
        me.counts.guildDungeonBosses = (me.counts.guildDungeonBosses or 0) + 1
    elseif kind == "raid" and mates >= FGT.GUILD_RAID_MIN then
        me.counts.guildRaidBosses = (me.counts.guildRaidBosses or 0) + 1
    end
end

-- Add one to a counter on the logged-in character, then re-check the goals.
function FGT.Count(key, quiet)
    if not ForeverGoalTrackerDB then return end
    RecordCharacter()
    local me = Roster()[CharKey()]
    if not me then return end
    me.counts = me.counts or {}
    me.counts[key] = (me.counts[key] or 0) + 1
    ApplyAutoRules()
    local changed = FGT.LibraryNotices(not quiet)
    if changed > 0 and FGT.Setting("stepChat") and not quiet then
        print(TAG .. string.format("%d step%s checked off.", changed, changed == 1 and "" or "s"))
    end
    RefreshOpenWindow()
end

-- The campfire (new in Forever) has no Statistics counter we know of: it is counted from the
-- spell the game casts when you place one from a kit. The ids are Wowhead's Forever pages for the
-- Basic (item 279981), Journeyman (279961) and Expert (279974) Campfire Kits, 2026-10-13: the
-- "Builds a ... campfire" use spell first, then the campfire spell it links to. Crafting a kit casts
-- a different spell and is not counted. /goals logcasts lists the spells you cast, to check them.
FGT.CAMPFIRE_SPELLS = {
    [1307227] = true, [1229737] = true, -- Basic Campfire
    [1307252] = true, [1283400] = true, -- Journeyman Campfire
    [1307237] = true, [1291341] = true, -- Expert Campfire
}
function FGT.CampfireReady() return FGT.isForever and next(FGT.CAMPFIRE_SPELLS) ~= nil end

-- Buffs cast on other players, matched by spell name (English clients; ranks all share a name).
-- A cast counts when it succeeds on another player (UNIT_SPELLCAST_SENT names the target, the
-- success event confirms the cast), or, for the group versions, when you are in a group.
FGT.BUFF_SPELLS = {}
FGT.GROUP_BUFF_SPELLS = {}
for _, name in ipairs({
    "Arcane Intellect", "Mark of the Wild", "Thorns", "Power Word: Fortitude", "Divine Spirit", "Shadow Protection",
    "Blessing of Might", "Blessing of Wisdom", "Blessing of Kings", "Blessing of Salvation", "Blessing of Light",
    "Blessing of Sanctuary", "Blessing of Freedom", "Blessing of Protection", "Blessing of Sacrifice",
    "Greater Blessing of Might", "Greater Blessing of Wisdom", "Greater Blessing of Kings",
    "Greater Blessing of Salvation", "Greater Blessing of Light", "Greater Blessing of Sanctuary",
    "Amplify Magic", "Dampen Magic",
}) do FGT.BUFF_SPELLS[name] = true end
for _, name in ipairs({
    "Arcane Brilliance", "Gift of the Wild", "Prayer of Fortitude", "Prayer of Spirit", "Prayer of Shadow Protection",
}) do FGT.BUFF_SPELLS[name] = true; FGT.GROUP_BUFF_SPELLS[name] = true end
FGT.BUFF_CLASSES = { MAGE = true, DRUID = true, PRIEST = true, PALADIN = true }
function FGT.CanBuff()
    local class = select(2, UnitClass("player"))
    return FGT.BUFF_CLASSES[class] == true
end
FGT.buffSpellCache = {}
-- A spell's name on either client: the old global where it still exists (Classic Era), else
-- C_Spell (Forever's modern engine removed GetSpellInfo; the lookup is by name so the global is
-- read through rawget, which also keeps the API diagnostics honest).
function FGT.SpellName(id)
    local old = rawget(_G, "GetSpellInfo")
    return (old and old(id)) or (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id))
end
-- Ritual of Summoning (Warlock): the same spell id on Classic Era and Forever. A summon counts
-- when the ritual's cast succeeds; the game tells the warlock nothing when it completes.
FGT.SUMMON_SPELL = 698
function FGT.CanSummon() return select(2, UnitClass("player")) == "WARLOCK" end
function FGT.BuffSpellName(id)
    local known = FGT.buffSpellCache[id]
    if known == nil then
        local name = FGT.SpellName(id)
        known = (type(name) == "string" and FGT.BUFF_SPELLS[name]) and name or false
        FGT.buffSpellCache[id] = known
    end
    return known
end
-- Treasure chests: opening one casts "Opening" on it, so that spell aimed at a target named like a chest
-- counts when the cast succeeds (English names, like the buff list). Watched only while the goal is added.
FGT.CHEST_WORDS = { "chest", "coffer", "strongbox", "footlocker", "safe", "cache", "trunk" }
function FGT.ChestsWanted()
    local DB = ForeverGoalTrackerDB
    return (DB and DB.active and DB.active.social_chests) and true or false
end
function FGT.IsChestCast(spell, target)
    if type(target) ~= "string" or target == "" or FGT.SpellName(spell) ~= "Opening" then return false end
    local lower = target:lower()
    for _, word in ipairs(FGT.CHEST_WORDS) do
        if lower:find(word, 1, true) then return true end
    end
    return false
end
function FGT.CountBuff(name, target)
    if target and target ~= "" and target ~= UnitName("player") then
        FGT.Count("buffs", true)
    elseif FGT.GROUP_BUFF_SPELLS[name] and (GetNumGroupMembers and GetNumGroupMembers() or 0) > 1 then
        FGT.Count("buffs", true)
    end
end

local function RecordBossKill(name)
    if not (name and ForeverGoalTrackerDB) then return end
    RecordCharacter()
    local me = Roster()[CharKey()]
    if not me then return end
    FGT.CountGroupKill(me, name)
    me.bosses = me.bosses or {}
    me.bosses[name] = true
    ApplyAutoRules()
    local changed = FGT.LibraryNotices(true)
    if changed > 0 and FGT.Setting("stepChat") then
        print(TAG .. string.format("%s defeated, %d step%s checked off.",
            name, changed, changed == 1 and "" or "s"))
    end
    RefreshOpenWindow()
end
pcall(rosterWatcher.RegisterEvent, rosterWatcher, "ENCOUNTER_END")
pcall(rosterWatcher.RegisterEvent, rosterWatcher, "BOSS_KILL")

-- Spell casts are only watched while something needs them (a known campfire spell, or the
-- /goals logcasts recorder), so the addon is not woken for every cast you make.
function FGT.WatchCasts()
    local want = FGT.CampfireReady() or FGT.CanBuff() or FGT.CanSummon() or FGT.ChestsWanted()
        or (FGT.castLogUntil and GetTime() < FGT.castLogUntil)
    if want and not FGT.watchingCasts then
        FGT.watchingCasts = pcall(rosterWatcher.RegisterUnitEvent, rosterWatcher, "UNIT_SPELLCAST_SUCCEEDED", "player")
        pcall(rosterWatcher.RegisterUnitEvent, rosterWatcher, "UNIT_SPELLCAST_SENT", "player")
    elseif not want and FGT.watchingCasts then
        pcall(rosterWatcher.UnregisterEvent, rosterWatcher, "UNIT_SPELLCAST_SUCCEEDED")
        pcall(rosterWatcher.UnregisterEvent, rosterWatcher, "UNIT_SPELLCAST_SENT")
        FGT.watchingCasts = false
    end
end

FGT.WatchCasts() -- (nothing to watch until a campfire spell is listed)

-- /dance and the Emotes menu both end in DoEmote (the Statistics window has no dance counter). A dance
-- counts as "with someone" when it names a player or you have another player targeted.
if type(DoEmote) == "function" then
    hooksecurefunc("DoEmote", function(token, target)
        if token ~= "DANCE" then return end
        FGT.Count("dances")
        if (type(target) == "string" and target ~= "")
            or (UnitExists("target") and UnitIsPlayer("target") and not UnitIsUnit("target", "player")) then
            FGT.Count("dancesWithOthers")
        end
    end)
end

rosterWatcher:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9, arg10, arg11, arg12)
    if event == "CHAT_MSG_LOOT" then
        -- only your own loot (arg12 is the looter's GUID); the next bag scan reports it
        if FGT.Setting("lootChat") and type(arg1) == "string" and arg12 and arg12 == UnitGUID("player") then
            local id = tonumber(arg1:match("|Hitem:(%d+)"))
            if id then lootPending[id] = true; ScanSoon() end
        end
        return
    end
    if event == "UNIT_INVENTORY_CHANGED" then
        -- also fires for every arrow shot: rescan only when a worn enchant really changed
        if arg1 ~= "player" or not FGT.WornEnchantsChanged() then return end
    end
    if event == "UI_INFO_MESSAGE" then
        -- "Trade complete." (the message is the second argument on current clients, the first on older ones)
        local message = type(arg2) == "string" and arg2 or arg1
        local tradeDone = rawget(_G, "ERR_TRADE_COMPLETE")
        if tradeDone and message == tradeDone then FGT.Count("trades") end
        return
    end
    if event == "UNIT_SPELLCAST_SENT" then
        -- unit, target name, cast id, spell id: remember who a buff is for until the cast succeeds
        local name = FGT.BuffSpellName(arg4)
        if name then
            FGT.pendingBuffs = FGT.pendingBuffs or {}
            FGT.pendingBuffs[arg3] = { name, arg2 or "" }
        end
        if FGT.ChestsWanted() and FGT.IsChestCast(arg4, arg2) then
            FGT.pendingChests = FGT.pendingChests or {}
            FGT.pendingChests[arg3] = true
        end
        return
    end
    if event == "PLAYER_LOGIN" then FGT.WatchCasts() end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        local spell = arg3
        local pending = FGT.pendingBuffs and FGT.pendingBuffs[arg2]
        if pending then
            FGT.pendingBuffs[arg2] = nil
            FGT.CountBuff(pending[1], pending[2])
        end
        if FGT.pendingChests and FGT.pendingChests[arg2] then
            FGT.pendingChests[arg2] = nil
            FGT.Count("chests")
        end
        if FGT.castLogUntil and GetTime() < FGT.castLogUntil then
            local name = FGT.SpellName(spell) or "?"
            local DB = ForeverGoalTrackerDB
            if DB then
                DB.castLog = DB.castLog or {}
                table.insert(DB.castLog, string.format("%s: %s (%s)", date and date("%H:%M:%S") or "", tostring(spell), tostring(name)))
                while #DB.castLog > 60 do table.remove(DB.castLog, 1) end
            end
            print(TAG .. string.format("cast: %s (spell %s)", tostring(name), tostring(spell)))
        end
        if spell == FGT.SUMMON_SPELL then
            -- the cast takes 5 seconds, so a second report within 4 is the same ritual
            local now = GetTime()
            if not FGT.lastSummon or now - FGT.lastSummon >= 4 then
                FGT.lastSummon = now
                FGT.Count("summons")
            end
        end
        if FGT.CAMPFIRE_SPELLS[spell] and FGT.isForever then
            -- one placing can report more than one of its spells: it counts once
            local now = GetTime()
            if not FGT.lastCampfire or now - FGT.lastCampfire >= 10 then
                FGT.lastCampfire = now
                FGT.Count("campfires")
            end
        end
        return
    end
    if event == "ENCOUNTER_END" then
        if arg5 == 1 then RecordBossKill(arg2) end -- id, name, difficulty, size, success
        return
    end
    if event == "BOSS_KILL" then RecordBossKill(arg2); return end -- id, name
    if event == "BANKFRAME_OPENED" then bankOpen = true end
    if event == "BANKFRAME_CLOSED" then bankOpen = false; return end
    if event == "PLAYER_LOGOUT" then
        -- The game tears down systems during logout: GetStatistic then hit
        -- ASSERT(s_lootInitialized) and crashed the Forever beta client on exit (2.6.0),
        -- and live Forever answers the inventory, skill and money questions with nothing,
        -- which wiped every character's saved gear (2026-12-21). The values read while
        -- playing are already saved, so only the time is noted here.
        FGT.loggingOut = true
        local me = Roster()[CharKey()]
        if me then me.lastSeen = time and time() or me.lastSeen end
        return
    end
    if event == "DUEL_FINISHED" then
        -- the duel counters update a moment after the duel ends
        C_Timer.After(2, function() FGT.forceStats = true; ScanSoon() end)
        return
    end

    if event == "PLAYER_LEVEL_UP" then
        local before = Roster()[CharKey()]
        local oldLevel = before and before.level
        RecordCharacter()
        local me = Roster()[CharKey()]
        if me and arg1 then
            -- UnitLevel can lag a frame behind the event; trust the event.
            me.level, me.xp = arg1, 0
            if arg1 >= MAX_LEVEL and (oldLevel or 0) < MAX_LEVEL and FGT.Setting("stepChat") then
                print(TAG .. string.format("%s reached %d. Class marked complete.", me.name, MAX_LEVEL))
            end
        end
        ApplyAutoRules()
        RefreshOpenWindow()
        return
    end

    if event == "PLAYER_XP_UPDATE" then
        -- XP only moves level bars; skip the full scan, throttle redraws.
        local me = Roster()[CharKey()]
        if me then
            me.xp = UnitXP and UnitXP("player") or me.xp
            me.xpMax = UnitXPMax and UnitXPMax("player") or me.xpMax
        end
        local now = GetTime and GetTime() or 0
        if now - lastRedraw < 1 then return end
        lastRedraw = now
        RefreshOpenWindow()
        return
    end

    if event == "PLAYER_LOGIN" then
        -- ask the server for the friends list (FRIENDLIST_UPDATE rescans)
        pcall(function()
            if C_FriendList and C_FriendList.ShowFriends then C_FriendList.ShowFriends()
            elseif ShowFriends then ShowFriends() end
        end)
        ScanNow(true)
        if not FGT.firstRun then FGT.LoginGreeting() end
        if FGT.Setting("openOnLogin") and not main:IsShown() then FGT.ToggleFrame() end
        return
    end
    ScanSoon()
end)

end

-- ============================================================
-- Demo mode (/goals demo 1-4, /goals demo off): staged goals and
-- progress for gallery screenshots. Your real data is copied to
-- DB.demoBackup first and put back on "off" (it survives a /reload in
-- between). Automatic ticking pauses while a demo is on.
-- ============================================================
do
local SAVED = { "active", "activeParts", "progress", "favorites", "goalsDone", "goalDates", "selected", "tab", "targets",
    "interests", "welcomeSeen", "welcomeBackVersion", "hadGoals" } -- the wizard scenes save interests on close

-- scene extras that live outside the saved data: undo them between scenes
local function ClearExtras()
    if FGT.GearPlannerDemoOff then FGT.GearPlannerDemoOff() end -- the planner scene's pretend character
    if FGT.demoLock then FGT.lockouts[FGT.demoLock] = nil; FGT.demoLock = nil end
    FGT.demoFind = nil
    FGT.demoRail = nil -- the goals list unfolds again (or goes back to the player's own choice)
    if FGT.Maplet then FGT.Maplet:Reset() end -- the map scene's map fades back to the art at once
    if FGT.RailSync then FGT.RailSync(true) end
    if FGT.CloseWelcome then FGT.CloseWelcome(true) end
    -- the Materials drawer closes, My Goals goes back to This character, unsearched
    local M = FGT.materialsPanel
    if M and M.open then
        if M.driver then M.driver:SetScript("OnUpdate", nil) end
        M.open, M.fraction = false, 0
        M:Place()
    end
    if FGT.listSearch and FGT.listSearch:GetText() ~= "" then FGT.listSearch:SetText("") end
    if FGT.myGoalsView and FGT.myGoalsView.value ~= "me" then FGT.myGoalsView:SetValue("me") end
end

local function Copy(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = Copy(x) end
    return t
end

-- One staged roster shared by every scene, so shots match each other.
local function Stage(DB)
    DB.active, DB.activeParts, DB.progress = {}, {}, {}
    DB.favorites, DB.goalsDone, DB.goalDates = {}, {}, {}
    local day = 86400
    -- flat goals: tick the first share of their steps (1 = finished)
    local function Flat(id, share, daysAgo)
        local g = FGT.GoalById(id)
        if not g then return end
        DB.active[id] = true
        local n = math.floor(#g.steps * share + 0.5)
        if share > 0 and n == 0 then n = 1 end
        for i = 1, n do SetStepDone(id, i, true) end
        if share >= 1 then
            DB.goalsDone[id] = true
            DB.goalDates[id] = time() - (daysAgo or 3) * day
        end
    end
    Flat("thunderfury", 0.6)
    Flat("atiesh", 0.3)
    Flat("quelserrar", 1, 15)
    Flat("benediction", 1, 4)
    Flat("rep_argentdawn", 0.5)
    Flat("raid_mc", 0.6)
    Flat("att_naxx", 0.5)
    Flat("set_viper", 0.6)
    Flat("ashbringer", 0.4)
    -- Epic Racial Mounts: Human done, Dwarf 4/5, Night Elf 2/5, Gnome 1/5,
    -- and the Skyborne Galestrider (part 9, new in Forever) 2/4.
    DB.activeParts.epicmounts = { [1] = true, [2] = true, [3] = true, [4] = true, [9] = true }
    for si, n in pairs({ [1] = 5, [2] = 4, [3] = 2, [4] = 1, [9] = 2 }) do
        for pi = 1, n do SetStepDone("epicmounts", PieceKey(si, pi), true) end
    end
    DB.favorites = { thunderfury = true, epicmounts = true, atiesh = true }
    return Flat
end

-- Armor set goals: tick a share of each piece (materials for Tier 3 pieces,
-- the piece itself otherwise); share 1 finishes the set.
local function Pieces(DB, id, share)
    local g = FGT.GoalById(id)
    local section = g and g.sections and g.sections[1]
    if not section then return end
    DB.active[id] = true
    local shares = type(share) == "table" and share or nil
    for pi, piece in ipairs(section.pieces or {}) do
        local part = shares and (shares[pi] or 0) or share
        local mats = piece.materials or {}
        if #mats > 0 then
            for mi = 1, math.floor(#mats * part + 0.5) do SetStepDone(id, MaterialKey(1, pi, mi), true) end
        elseif pi <= math.floor(#section.pieces * part + 0.5) then
            SetStepDone(id, PieceKey(1, pi), true)
        end
    end
    if share == 1 then
        DB.goalsDone[id] = true
        DB.goalDates[id] = time() - 6 * 86400
    end
end

-- The view for each scene. Optional extras (scenes 5 to 7):
--   setup(DB, Flat)  more staged goals or targets, on top of the shared roster
--   welcome = step   opens the welcome wizard with `interests` picked
--   lock = mapId     a pretend raid lockout (the SAVED UNTIL chip)
--   find = true      shows "Find your next goal" (hidden in demos otherwise)
--   bottom = true    scrolls the goal list to the end
--   materials = true opens the goal's Materials drawer
--   libFor, libSort  the Library's For and Sort choices
--   hints = true     opens the goal's Hints
--   stepsBottom = true  scrolls the guide's steps to the end
--   map = true       shows the goal's next step on the map (Maplet.lua); mapZoom = percent to start at (the step's own if absent)
local SCENES = {
    [1] = { tab = "tracker", goal = "thunderfury", stepsBottom = true }, -- hero: My Goals + a guide, scrolled so its last steps show
    [2] = { tab = "library", filter = "new", expand = "epicmounts" },    -- New & Updated, Skyborne row
    [3] = { tab = "tracker", goal = "epicmounts",                        -- groups: finished, counts, NEW open
            open = { "epicmounts_9" } },
    [4] = { tab = "tracker", goal = "ashbringer", rail = true, hints = true }, -- links, hints (open), Forever notice, the goals list folded
    -- welcome wizard over an empty tracker, as a new player sees it
    [5] = { tab = "tracker", welcome = 2, interests = { raid = true, loot = true },   -- interests, two picked
            setup = function(DB) DB.active, DB.activeParts = {}, {} end },
    [6] = { tab = "tracker", welcome = 3, interests = { raid = true, pvp = true, grind = true },   -- goals to get started
            setup = function(DB) DB.active, DB.activeParts = {}, {} end },
    -- what's new in 2.6: Social goals, a changed gold target, the lockout
    -- chip on Molten Core, and "Find your next goal" at the end of the list
    [7] = { tab = "tracker", goal = "raid_mc", lock = 409, find = true, bottom = true,
            setup = function(DB, Flat)
                DB.targets = { gold_5k = 10000 }
                Flat("gold_5k", 0.34)
                Flat("social_guild", 0.5)
                Flat("social_friends", 0.67)
            end },
    -- gallery shot 5: Embrace of the Viper (UPDATED in Forever) open, and
    -- "Find your next goal" at the end of the list
    [8] = { tab = "tracker", goal = "set_viper", find = true, bottom = true,
            setup = function(DB, Flat)
                DB.targets = { gold_5k = 10000 }
                Flat("gold_5k", 0.34)
            end },
    -- the Materials drawer: Dreadnaught's Battlegear (Tier 3 Warrior), its
    -- crafting materials and tokens part collected
    [9] = { tab = "tracker", goal = "tier3_warrior", materials = true,
            setup = function(DB)
                Pieces(DB, "tier3_warrior", { 1, 1, 0.6, 0.5, 0.3 })
            end },
    -- the Goal Library's filter panel: For: Warrior, sorted by Progression,
    -- Tier 1 finished and Tier 2 under way
    [10] = { tab = "library", filter = "all", libFor = "WARRIOR", libSort = "progression",
            setup = function(DB)
                Pieces(DB, "set_tier1_warrior", 1)
                Pieces(DB, "set_tier2_warrior", 0.5)
                Pieces(DB, "set_dungeon1_warrior", 1)
            end },
    -- Wolfsbane, the new Forever quest weapon for Undead Paladins: a guide part way through
    -- its quest chain, with the banner's embers and bloom
    [11] = { tab = "tracker", goal = "wolfsbane",
            setup = function(DB, Flat)
                Flat("wolfsbane", 0.45)
            end },
    -- the map view (2.15.0): the Dreadsteed's quest chain, four steps done, the next one sends you to
    -- Gorzeeki Wildeyes in the Burning Steppes, with the Show on map link in the step and the map on the banner
    [12] = { tab = "tracker", goal = "mount_dreadsteed", map = true, mapZoom = 0,
            setup = function(DB, Flat)
                Flat("mount_dreadsteed", 4 / 13)
            end },
    -- the Gear Planner (2.16.0): a Dwarf Rogue at level 60 with the pre-raid best in slot set, on the dwarf's
    -- snowy backdrop, the Set totals open. The character and set are pretend (GearPlannerDemo) and go away after.
    -- `ownLook`: when the logged-in character is also a Dwarf, the model keeps that character's own look (hair
    -- and all) instead of the game's default Dwarf, which has no hair colour the addon can choose.
    [13] = { tab = "gear",
            planner = { key = "Demo Dwarf Rogue-Demo", name = "Thurgrim", class = "ROGUE", race = "Dwarf",
                faction = "Alliance", level = 60, sex = 2, preset = "rogue_preraid_wowhead", totals = true,
                ownLook = true } },
}

-- /goals shots: every gallery screenshot in one go (Karl). Black photo
-- backdrop, then each scene in gallery order, a pause for its animations,
-- and the game's Screenshot(); demo off at the end. The game saves them
-- in its Screenshots folder; tools/shots.py crops them to the window and
-- names them (Screenshots/01-my-goals.png ...). Lossless TGA for the run,
-- the player's format and quality put back after.
-- The list is in upload order (Karl, 2026-11-02): the hero (Thunderfury), Wolfsbane, then the headline
-- features (Gear Planner, Materials, the map), the guides, the Library, what is new in Forever, then
-- the suggestions and Settings. The welcome interests screen is no longer a gallery shot (scene 5 stays).
-- tools/shots.py names the files in this same order.
-- `forever = true`: the shot is about Forever-only content (Wolfsbane, the NEW and UPDATED labels,
-- Embrace of the Viper); `/goals shots era` leaves those out, so the Forever ones are kept as they are
-- when the rest are retaken on Classic Era (Karl, 2026-10-24). `wait` is the seconds before the shot
-- (the Gear Planner needs time for its model, its items and the snow to settle).
FGT.SHOTS = {
    { scene = 1, file = "01-my-goals" },
    { scene = 11, file = "02-wolfsbane", forever = true },
    { scene = 13, file = "03-gear-planner", wait = 12 },
    { scene = 9, file = "04-materials" },
    { scene = 4, file = "05-links-and-hints" },
    { scene = 10, file = "06-library-filters" },
    { scene = 2, file = "07-new-and-updated", forever = true },
    { scene = 3, file = "08-epic-mounts" },
    { scene = 8, file = "09-find-your-next-goal", forever = true },
    { scene = 6, file = "10-suggestions" },
    { scene = 1, settings = true, file = "11-settings" },
}
-- era: leave out the Forever-only shots. only: just the shot whose file starts with that ("03" or
-- "05-links-and-hints"), for retaking one.
function FGT.TakeShots(era, only)
    local shots = {}
    for _, s in ipairs(FGT.SHOTS) do
        if only then
            if s.file:sub(1, #only) == only then shots[#shots + 1] = s end
        elseif not (era and s.forever) then
            shots[#shots + 1] = s
        end
    end
    if #shots == 0 then print(TAG .. "no gallery shot starts with \"" .. tostring(only) .. "\".") return end
    if FGT.shooting then print(TAG .. "already taking screenshots.") return end
    if not Screenshot then print(TAG .. "this client can't take screenshots from an addon.") return end
    local getCVar = (C_CVar and C_CVar.GetCVar) or GetCVar
    local setCVar = (C_CVar and C_CVar.SetCVar) or SetCVar
    local saved = getCVar and { getCVar("screenshotFormat"), getCVar("screenshotQuality") } or {}
    if setCVar then pcall(setCVar, "screenshotFormat", "tga"); pcall(setCVar, "screenshotQuality", "10") end
    FGT.shooting = true
    -- the overall bar's numbers on in every shot, not only the ones taken just after progress moved
    local savedNumbers = FGT.Setting("barNumbers")
    FGT.SetSetting("barNumbers", "always")
    if FGT.overallUI and FGT.overallUI.Want then FGT.overallUI.Want() end
    SlashCmdList["FOREVERGOALTRACKER"]("photo black")
    print(TAG .. "taking " .. #shots .. " screenshots" .. (era and " (Classic Era ones only)" or "") .. ". Keep your mouse off the window.")
    local function Finish(stopped)
        FGT.shooting = nil
        FGT.SetSetting("barNumbers", savedNumbers)
        if FGT.overallUI and FGT.overallUI.Want then FGT.overallUI.Want() end
        if FGT.CloseSettings then FGT.CloseSettings() end
        FGT.Demo("off")
        SlashCmdList["FOREVERGOALTRACKER"]("photo off")
        if setCVar then
            if saved[1] then pcall(setCVar, "screenshotFormat", saved[1]) end
            if saved[2] then pcall(setCVar, "screenshotQuality", saved[2]) end
        end
        print(TAG .. (stopped and "screenshots stopped (the window closed)." or
            ("done: " .. #shots .. " screenshots in the game's Screenshots folder. Tell Claude to process the shots" .. (era and " (era)." or "."))))
    end
    local function Step(i)
        if not main:IsShown() then Finish(true) return end
        local shot = shots[i]
        if not shot then Finish() return end
        if FGT.CloseSettings then FGT.CloseSettings() end
        FGT.Demo(tostring(shot.scene))
        if shot.settings and FGT.OpenSettings then FGT.OpenSettings() end
        -- let tabs, fades and the wizard settle, then shoot
        C_Timer.After(shot.wait or (i == 1 and 3 or 2.2), function()
            if not main:IsShown() then Finish(true) return end
            -- no stray tooltip (the mouse resting on a character in the world)
            GameTooltip:Hide()
            pcall(Screenshot)
            C_Timer.After(1.2, function() Step(i + 1) end)
        end)
    end
    Step(1)
end

local function Redraw()
    FGT.quietCelebrate = true -- staged finishes shouldn't set off fireworks
    LayoutGoalList()
    RefreshGoalList()
    if FGT.LayoutLibrary then FGT.LayoutLibrary() end
    FGT.quietCelebrate = nil
end

function FGT.Demo(arg)
    local DB = ForeverGoalTrackerDB
    if not DB then return end
    if arg == "off" then
        if not DB.demoBackup then print(TAG .. "demo mode isn't on.") return end
        for _, k in ipairs(SAVED) do DB[k] = DB.demoBackup[k] end
        DB.demoBackup = nil
        ClearExtras()
        if FGT.ApplyTargets then FGT.ApplyTargets() end
        for k in pairs(FGT.sectionOpen) do FGT.sectionOpen[k] = nil end
        if FGT.SetLibraryView then FGT.SetLibraryView("all") end
        FGT.quietCelebrate = true
        if FGT.ShowTab then FGT.ShowTab(DB.tab or "tracker") end
        if DB.selected then SelectGoal(DB.selected, true) end
        FGT.quietCelebrate = nil
        Redraw()
        print(TAG .. "demo off. Your own goals and progress are back.")
        return
    end
    local scene = SCENES[tonumber(arg) or 1]
    if not scene then print(TAG .. "demo scenes are 1 to " .. #SCENES .. ", or /goals demo off.") return end
    if not DB.demoBackup then
        local b = {}
        for _, k in ipairs(SAVED) do b[k] = Copy(DB[k]) end
        DB.demoBackup = b
    end
    ClearExtras()
    local Flat = Stage(DB)
    DB.targets = {}
    if scene.setup then scene.setup(DB, Flat) end
    if FGT.ApplyTargets then FGT.ApplyTargets() end
    if scene.lock then
        FGT.lockouts[scene.lock] = time() + 3 * 86400
        FGT.demoLock = scene.lock
    end
    FGT.demoFind = scene.find
    for k in pairs(FGT.sectionOpen) do FGT.sectionOpen[k] = nil end
    for _, key in ipairs(scene.open or {}) do FGT.sectionOpen[key] = true end
    if scene.hints and scene.goal then FGT.tipsOpen[scene.goal] = true end
    if not main:IsShown() then FGT.ToggleFrame() end
    FGT.quietCelebrate = true
    listScrollObj.scroll:SetVerticalScroll(0)
    if scene.goal then SelectGoal(scene.goal) end
    if scene.tab == "library" and FGT.SetLibraryView then
        FGT.SetLibraryView(scene.filter, scene.expand)
        local LF = FGT.libState
        if scene.libFor then LF.SetFor(scene.libFor) end
        if scene.libSort then LF.sort = scene.libSort; LF.sortDrop:SetValue(scene.libSort) end
    end
    if FGT.ShowTab then FGT.ShowTab(scene.tab) end
    if scene.planner and FGT.GearPlannerDemo then FGT.GearPlannerDemo(scene.planner) end
    FGT.quietCelebrate = nil
    Redraw()
    -- a scene can fold the goals list to its icon rail (the gallery's Corrupted Ashbringer shot)
    FGT.demoRail = scene.rail
    if FGT.RailSync then FGT.RailSync(true) end
    if scene.materials and FGT.materialsPanel then
        -- once the goal page is laid out, so the drawer knows its room
        C_Timer.After(0.1, function()
            if FGT.RefreshMaterials then FGT.RefreshMaterials() end
            FGT.materialsPanel:SetOpen(true, 0.3)
        end)
    end
    if scene.stepsBottom then
        -- after the goal page is laid out, so the steps know their room
        C_Timer.After(0.2, function()
            local s = stepsScrollObj.scroll
            s:SetVerticalScroll(s:GetVerticalScrollRange())
            stepsScrollObj:Update()
        end)
    end
    if scene.bottom then
        -- after the list has been measured
        C_Timer.After(0.05, function()
            local s = listScrollObj.scroll
            s:SetVerticalScroll(s:GetVerticalScrollRange())
            listScrollObj:Update()
        end)
    end
    if scene.map and FGT.ShowMapForDemo then
        -- once the goal page is laid out, so the map knows the banner's size
        C_Timer.After(0.3, function() FGT.ShowMapForDemo(scene.mapZoom) end)
    end
    if scene.welcome and FGT.OpenWelcome then FGT.OpenWelcome(scene.welcome, nil, scene.interests) end
    print(TAG .. "demo scene " .. (tonumber(arg) or 1) .. " of " .. #SCENES .. ". Your real data is safe; /goals demo off brings it back.")
end
end

SLASH_FOREVERGOALTRACKER1 = "/goals"
SLASH_FOREVERGOALTRACKER2 = "/fgt"
SLASH_FOREVERGOALTRACKER3 = "/forevergoals"
SlashCmdList["FOREVERGOALTRACKER"] = function(msg)
    if FGT.HandlePopoutCommand and FGT.HandlePopoutCommand(msg) then return end
    if FGT.HandleRailCommand and FGT.HandleRailCommand(msg) then return end
    if FGT.HandleMapCommand and FGT.HandleMapCommand(msg) then return end
    if FGT.HandleFeedbackCommand and FGT.HandleFeedbackCommand(msg) then return end
    msg = tostring(msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "testhunterpreraid" and FGT.CreateHunterPreRaidBuild then
        FGT.CreateHunterPreRaidBuild(); return
    end
    if msg == "plannerlight" and FGT.TogglePlannerLight then
        FGT.TogglePlannerLight(); return
    end
    local opacity = msg:match("^banneropacity%s*(.*)$")
    if opacity then
        local banner, db = FGT.goalBanner, ForeverGoalTrackerDB
        if not db or not banner.goal or not banner.hasArt then
            print(TAG .. "Open a goal with banner artwork first.")
            return
        end
        local percent = tonumber(opacity)
        if opacity == "reset" or (percent and percent >= 0 and percent <= 100) then
            db.bannerOpacity = db.bannerOpacity or {}
            db.bannerOpacity[banner.goal.id] = opacity ~= "reset" and percent/100 or nil
            banner:SetImageFade(banner.imageFade or 1)
        elseif opacity ~= "" then
            print(TAG .. "Use /goals banneropacity 0-100, or /goals banneropacity reset.")
            return
        end
        print(TAG .. banner.goal.name .. " banner opacity: " .. math.floor(banner:GetArtOpacity()*100+0.5) .. "%.")
        return
    end
    if msg == "testlocks" or msg == "testlocks on" or msg == "testlocks off" or msg == "testlocks status" then
        if not FGT.isForever then
            print(TAG .. "step locks are already enabled on Classic Era.")
            return
        end
        if msg ~= "testlocks status" then
            if msg == "testlocks on" then FGT.testDependencies = true
            elseif msg == "testlocks off" then FGT.testDependencies = nil
            else FGT.testDependencies = not FGT.testDependencies or nil end
            if selectedId then SelectGoal(selectedId, true) end
        end
        print(TAG .. "Forever step-lock preview " .. (FGT.testDependencies and "on" or "off") .. ".")
        if FGT.testDependencies then
            print(TAG .. "uses the audited Classic prerequisites for testing; /goals testlocks off or /reload ends it.")
        end
        local goal = selectedId and FGT.GoalById(selectedId)
        if goal and goal.steps then
            local locked = 0
            for i in ipairs(goal.steps) do if FGT.StepLocked(goal, i) then locked = locked + 1 end end
            print(TAG .. goal.name .. ": " .. locked .. " locked step" .. (locked == 1 and "" or "s") .. ".")
        end
        return
    end
    if msg == "testbanner" then
        FGT.TestBanner()
        return
    end
    if msg == "whatsnew" or msg == "whatsnew reset" then
        if FGT.WhatsNew then FGT.WhatsNew.Command(msg == "whatsnew reset" and "reset" or nil) end
        return
    end
    local rate = msg:match("^lightrate%s*(%S*)$")
    if rate then
        -- Dev tool: how often the banner lights and particles step, to compare
        -- smoothness in game. "frame" (the default), or a number per second.
        -- Until /reload.
        local B = FGT.goalBanner
        if rate == "frame" or rate == "0" then B.tickStep = 0
        elseif tonumber(rate) and tonumber(rate) > 0 then B.tickStep = 1 / tonumber(rate) end
        B.tickAcc = 0
        print(TAG .. "banner lights step " .. (B.tickStep > 0 and string.format("%d times a second", math.floor(1 / B.tickStep + 0.5))
            or "every frame") .. ". Try /goals lightrate 30, 60 or frame.")
        return
    end
    if msg == "gcprobe" then
        -- Dev tool: for 5 seconds, measures the Lua garbage that each per-frame script inside the
        -- tracker window (and the goal link shimmer) makes, and prints the biggest. Garbage is
        -- what the game later has to clean up (it showed as memory climbing while the tracker is
        -- open, 2026-10-13). The scripts are put back afterwards.
        local main, tally, wrapped = FGT.MaterialsUI.main, {}, {}
        local function Inside(frame)
            local p, depth = frame, 0
            while p and depth < 14 do
                if p == main then return true end
                p = p.GetParent and p:GetParent()
                depth = depth + 1
            end
            return false
        end
        local function Wrap(frame, label)
            local ok, fn = pcall(frame.GetScript, frame, "OnUpdate")
            if not (ok and fn) then return end
            local entry = tally[label] or { kb = 0, calls = 0 }
            tally[label] = entry
            wrapped[#wrapped + 1] = { frame, fn }
            frame:SetScript("OnUpdate", function(...)
                local before = collectgarbage("count")
                fn(...)
                local made = collectgarbage("count") - before
                if made > 0 then entry.kb = entry.kb + made end
                entry.calls = entry.calls + 1
            end)
        end
        local frame = EnumerateFrames()
        while frame do
            if Inside(frame) then
                local name = frame.GetName and frame:GetName()
                local parent = frame.GetParent and frame:GetParent()
                local pname = parent and parent.GetName and parent:GetName()
                Wrap(frame, string.format("%s %s lvl%d %dx%d", name or ((pname or "?") .. " child"),
                    frame.GetObjectType and frame:GetObjectType() or "?", frame:GetFrameLevel(),
                    frame:GetWidth() or 0, frame:GetHeight() or 0))
            end
            frame = EnumerateFrames(frame)
        end
        if FGT.shimmerTicker then Wrap(FGT.shimmerTicker, "goal link shimmer") end
        print(TAG .. "measuring garbage from " .. #wrapped .. " per-frame scripts for 5 seconds. Leave the tracker open.")
        C_Timer.After(5, function()
            for _, w in ipairs(wrapped) do w[1]:SetScript("OnUpdate", w[2]) end
            local rows = {}
            for label, entry in pairs(tally) do rows[#rows + 1] = { label = label, kb = entry.kb, calls = entry.calls } end
            table.sort(rows, function(a, b) return a.kb > b.kb end)
            for i = 1, math.min(8, #rows) do
                local r = rows[i]
                print(TAG .. string.format("%.0f KB a second, %d calls: %s", r.kb/5, r.calls, r.label))
            end
        end)
        return
    end
    local perfSeconds = msg:match("^perf%s*(%d*)$")
    if perfSeconds then
        -- Times the banner animation (lights, particles, bloom) on the goal that is open,
        -- for a few seconds, and prints what it cost per step and the addon's memory.
        -- Open a goal with effects (Thunderfury, Frostsaber...) and leave the window open.
        local B = FGT.goalBanner
        if not (B and B.glowAnim and B.glowAnim:IsPlaying()) then
            print(TAG .. "open a goal with light effects first (Thunderfury, Frostsaber, Sulfuras...) with the tracker open, then run /goals perf again.")
            return
        end
        local secs = math.max(3, math.min(60, tonumber(perfSeconds) or 10))
        local timer = rawget(_G, "debugprofilestop") or function() return GetTime()*1000 end
        local original = B.StepGlow
        local ticks, total, worst = 0, 0, 0
        B.StepGlow = function(self, dt)
            local t0 = timer()
            original(self, dt)
            local took = timer() - t0
            ticks, total = ticks + 1, total + took
            if took > worst then worst = took end
        end
        local spec = B.glowSpec or {}
        print(TAG .. "timing the banner effects for " .. secs .. " seconds. Leave the tracker open.")
        C_Timer.After(secs, function()
            B.StepGlow = original
            local memory
            if UpdateAddOnMemoryUsage and GetAddOnMemoryUsage then
                UpdateAddOnMemoryUsage()
                memory = GetAddOnMemoryUsage(ADDON)
            end
            local per = ticks > 0 and total/ticks or 0
            print(TAG .. string.format("%d steps in %d s (%.0f a second). Average %.3f ms, slowest %.2f ms; about %.2f ms of every second.",
                ticks, secs, ticks/secs, per, worst, per*ticks/secs))
            print(TAG .. string.format("Lights: %d particles, %d shafts and blooms, bloom %s. Memory: %s.",
                B.emberCount or 0, B.shaftCount or 0, B.bloomOn and "on" or "off",
                memory and string.format("%.1f MB", memory/1024) or "unavailable on this client"))
        end)
        return
    end
    local auditArg = msg:match("^audit%s*(%a*)$")
    if auditArg then
        if FGT.Audit then FGT.Audit.Command(auditArg) end
        return
    end
    if msg == "logcasts" then
        -- Finds spell ids: for the next 3 minutes every spell you cast is printed and kept in
        -- ForeverGoalTrackerDB.castLog. Place a campfire (or anything else) and read the id.
        FGT.castLogUntil = GetTime() + 180
        ForeverGoalTrackerDB.castLog = {}
        FGT.WatchCasts()
        print(TAG .. "listing every spell you cast for 3 minutes. Place a campfire now.")
        if C_Timer and C_Timer.After then C_Timer.After(182, function() FGT.WatchCasts() end) end
        return
    end
    if msg == "tipsdebug" then
        -- arms a recorder: the next Tips click records 2 s and prints how the
        -- Tips row, the shade and the scroll moved, for chasing flashes
        if not FGT.tipsUI then print(TAG .. "open a goal with tips first.") return end
        FGT.tipsDebugArmed = true
        print(TAG .. "armed: now open or close Tips.")
        return
    end
    if msg == "dust" then
        if FGT.ambience then FGT.ambience.Status() else print(TAG .. "this client has no talent-window particle art, so there is no dust.") end
        return
    end
    if msg == "materialsreset" then
        ForeverGoalTrackerDB.materialsSeen = nil
        print(TAG .. "Materials will nudge again the first time you view each goal with a shopping list.")
        return
    end
    if msg == "settings" or msg == "options" or msg == "config" then
        FGT.OpenSettings()
        return
    end
    local shotsArg = msg:match("^shots%s*(%w*)$")
    if shotsArg then
        FGT.TakeShots(shotsArg == "era", shotsArg ~= "" and shotsArg ~= "era" and shotsArg or nil)
        return
    end
    local demo = msg:match("^demo%s*(%w*)$")
    if demo then
        FGT.Demo(demo ~= "" and demo or "1")
        return
    end
    -- /goals photo [black|green|white]: a solid full-screen backdrop right
    -- under the window, for clean screenshots of just the panel. Green is
    -- pure #00FF00 so it keys out to transparency. Same command again
    -- (or /goals photo off) turns it off.
    local photo = msg:match("^photo%s*(%a*)$")
    if photo then
        local P = FGT.photoBackdrop
        if not P then
            P = CreateFrame("Frame", nil, UIParent)
            P:SetAllPoints(UIParent)
            P:SetFrameStrata("HIGH")
            P:SetFrameLevel(0) -- the window and its menus sit above it
            P.tex = P:CreateTexture(nil, "BACKGROUND")
            P.tex:SetTexture(SOLID)
            P.tex:SetAllPoints(P)
            P:Hide()
            -- closing the window (Escape, X) also ends photo mode
            main:HookScript("OnHide", function() P:Hide() end)
            FGT.photoBackdrop = P
        end
        local colors = { black = { 0, 0, 0 }, green = { 0, 1, 0 }, white = { 1, 1, 1 } }
        if photo == "off" or (photo == "" and P:IsShown()) then
            P:Hide()
            print(TAG .. "photo mode off.")
            return
        end
        local c = colors[photo] or colors.black
        P.tex:SetVertexColor(c[1], c[2], c[3], 1)
        P:Show()
        if not main:IsShown() then FGT.ToggleFrame() end
        print(TAG .. "photo mode on (" .. (colors[photo] and photo or "black") .. "). Type /goals photo again to turn it off.")
        return
    end
    if msg == "welcome" then
        FGT.OpenWelcome(1) -- the welcome wizard again; your goals stay as they are
        return
    end
    if msg == "welcome back" or msg == "welcomeback" then
        FGT.OpenWelcome("back") -- what players with goals see after a feature update
        return
    end
    if msg == "stats" then
        -- Saves every statistic the game tracks (Forever's Statistics
        -- window: categories, stat IDs, names, values) into the saved
        -- variables as DB.statsDump, for planning stats-based goals. Read it
        -- from the SavedVariables file after a /reload.
        if not (GetStatisticsCategoryList and GetStatistic) then
            print(TAG .. "this client has no Statistics window.")
            return
        end
        local out, n = {}, 0
        for _, cat in pairs(GetStatisticsCategoryList() or {}) do
            local catName, parent = GetCategoryInfo(cat)
            local num = GetCategoryNumAchievements and GetCategoryNumAchievements(cat) or 0
            for i = 1, num do
                local quantity, skip = GetStatistic(cat, i)
                local statID = GetAchievementInfo(cat, i)
                if statID then
                    local name = select(2, GetAchievementInfo(statID))
                    n = n + 1
                    out[n] = string.format("%s | %s | %d | %s | %s%s", tostring(parent), tostring(catName), statID,
                        tostring(name), tostring(quantity), skip and " | skip" or "")
                end
            end
        end
        ForeverGoalTrackerDB.statsDump = { at = date("%Y-%m-%d %H:%M"), char = UnitName("player"), list = out }
        print(TAG .. string.format("saved %d statistics. Type /reload so they're written to disk.", n))
        return
    end
    if msg == "lockouts" then
        -- What the game reports (same as Raid Info), and which raid goal
        -- each lockout matches, to check the SAVED UNTIL chip's data.
        local n = GetNumSavedInstances and GetNumSavedInstances() or 0
        if n == 0 then print(TAG .. "the game reports no lockouts for this character.") end
        for i = 1, n do
            local name, _, reset, _, locked, extended, _, isRaid, _, _, _, _, _, mapId = GetSavedInstanceInfo(i)
            local goal
            for _, g in ipairs(FGT.goals) do
                if g.instance and (g.instance[1] == mapId or g.instance[2] == name or g.instance[3] == name) then goal = g end
            end
            print(TAG .. string.format("%s (map %s)%s, resets %s%s -> %s", tostring(name), tostring(mapId),
                isRaid and "" or " [dungeon]", reset and reset > 0 and date("%a %b %d at %H:%M", time() + reset) or "?",
                (locked or extended) and "" or " [not locked]", goal and goal.name or "no goal"))
        end
        return
    end
    if msg == "testlockout" then
        -- Preview: pretends this character is saved to the open raid goal's
        -- raid (resets in 3 days) until /reload. Run again to turn it off.
        local goal = selectedId and FGT.GoalById(selectedId)
        local inst = goal and goal.instance
        if not inst then
            print(TAG .. "open a raid goal on My Goals first (Molten Core, Onyxia, Naxxramas...).")
            return
        end
        local on = not FGT.lockouts[inst[1]]
        FGT.lockouts[inst[1]] = on and (time() + 3 * 86400) or nil
        FGT.lockouts[inst[2]] = nil
        SelectGoal(selectedId, true)
        print(TAG .. (on and ("previewing a lockout for " .. inst[2] .. ".") or "lockout preview off."))
        return
    end
    if msg == "addall" then
        -- Testing: every goal this client can show (both factions), with
        -- every part of group goals.
        local DB = ForeverGoalTrackerDB
        local n, first = 0, nil
        for _, g in ipairs(FGT.goals) do
            local ok = not (g.forever == "new" and not FGT.isForever)
                and not (g.needs == "stats" and not FGT.HasStats())
                and not (g.needs == "forever" and not FGT.isForever)
                and not (g.needs == "campfire" and not (FGT.isForever and FGT.CampfireReady()))
            if ok and not g.libraryOnly and not IsActive(g) then
                if g.group then
                    local sel = DB.activeParts[g.id] or {}
                    DB.activeParts[g.id] = sel
                    for _, part in ipairs(FGT.GroupParts(g)) do sel[part.key] = true end
                else
                    DB.active[g.id] = true
                end
                n = n + 1
                first = first or g.id
            end
        end
        FGT.ShowTab("tracker")
        FGT.SelectGoal(selectedId or first)
        FGT.RefreshOverall()
        if FGT.LayoutLibrary then FGT.LayoutLibrary() end
        print(TAG .. string.format("added %d goal%s to My Goals.", n, n == 1 and "" or "s"))
        return
    end
    if msg == "addblooms" then
        -- Testing: puts every goal whose banner has a bloom on My Goals (both factions,
        -- skipping what this client cannot show), so each one can be looked at in turn.
        local DB = ForeverGoalTrackerDB
        local n, first, skipped = 0, nil, 0
        for _, id in ipairs(FGT.BLOOM_GOALS) do
            local g = FGT.GoalById(id)
            if g and (g.forever == "new" and not FGT.isForever or g.needs == "forever" and not FGT.isForever) then
                skipped = skipped + 1
            elseif g and not g.libraryOnly and not IsActive(g) then
                if g.group then
                    local sel = DB.activeParts[g.id] or {}
                    DB.activeParts[g.id] = sel
                    for _, part in ipairs(FGT.GroupParts(g)) do sel[part.key] = true end
                else
                    DB.active[g.id] = true
                end
                n = n + 1
                first = first or g.id
            end
        end
        FGT.ShowTab("tracker")
        FGT.SelectGoal(first or selectedId)
        FGT.RefreshOverall()
        if FGT.LayoutLibrary then FGT.LayoutLibrary() end
        print(TAG .. string.format("added %d goal%s with a bloom to My Goals%s.", n, n == 1 and "" or "s",
            skipped > 0 and (" (" .. skipped .. " only exist in Forever)") or ""))
        return
    end
    if msg == "resetall" or msg == "resetall undo" then
        -- Testing: clears the ticks of every goal on My Goals. Run twice
        -- within 10 seconds to confirm; "/goals resetall undo" brings the
        -- ticks back (until /reload).
        local DB = ForeverGoalTrackerDB
        if msg == "resetall undo" then
            local b = FGT.resetAllBackup
            if not b then print(TAG .. "nothing to undo.") return end
            DB.progress, DB.goalsDone, DB.goalDates = b.progress, b.done, b.dates
            FGT.resetAllBackup = nil
            FGT.quietCelebrate = true
            if selectedId then SelectGoal(selectedId, true) end
            FGT.quietCelebrate = nil
            FGT.RefreshOverall()
            if FGT.LayoutLibrary then FGT.LayoutLibrary() end
            print(TAG .. "progress restored.")
            return
        end
        if not (FGT.resetAllAsked and GetTime() - FGT.resetAllAsked < 10) then
            FGT.resetAllAsked = GetTime()
            print(TAG .. "this clears the ticks on every goal on My Goals. Type |cffffffff/goals resetall|r again within 10 seconds to confirm.")
            return
        end
        FGT.resetAllAsked = nil
        local function Copy(t)
            local out = {}
            for k, v in pairs(t or {}) do out[k] = type(v) == "table" and Copy(v) or v end
            return out
        end
        FGT.resetAllBackup = { progress = Copy(DB.progress), done = Copy(DB.goalsDone), dates = Copy(DB.goalDates) }
        local n = 0
        for _, g in ipairs(ActiveGoals()) do
            DB.progress[g.id] = {}
            if DB.goalsDone then DB.goalsDone[g.id] = nil end
            if DB.goalDates then DB.goalDates[g.id] = nil end
            n = n + 1
        end
        FGT.resetUndo = nil
        if selectedId then SelectGoal(selectedId, true) end
        FGT.RefreshOverall()
        if FGT.LayoutLibrary then FGT.LayoutLibrary() end
        print(TAG .. string.format("reset %d goal%s. Steps the game can check will tick again on the next scan. Undo with |cffffffff/goals resetall undo|r.", n, n == 1 and "" or "s"))
        return
    end
    if msg == "barprobe" then FGT.Bars.Probe() return end -- the rounded bars' masks, as applied
    if msg == "testnew" then
        -- Preview: shows the open goal as "new in Forever" until /reload.
        if not selectedId then
            print(TAG .. "open a goal on My Goals first.")
            return
        end
        FGT.testNew[selectedId] = not FGT.testNew[selectedId] or nil
        -- a fresh preview starts unseen, so the rail diamond shows again
        local seen = ForeverGoalTrackerDB.foreverSeen
        if FGT.testNew[selectedId] and seen then seen[selectedId] = nil end
        SelectGoal(selectedId, true)
        if FGT.LayoutLibrary then FGT.LayoutLibrary() end
        print(TAG .. (FGT.testNew[selectedId] and "previewing this goal as new in Forever." or "preview off."))
        return
    end
    if msg == "reset" then
        -- Manual escape hatch: puts the window back to its default size
        -- and re-centers it, in case it's ever stuck too big, too small,
        -- or somewhere the resize grip can't be reached.
        FGT.ResetWindow() -- same as the Reset button in Settings
        if not main:IsShown() then
            FGT.ToggleFrame()
        end
        print(TAG .. "window size and position reset.")
    else
        FGT.ToggleFrame()
    end
end

do -- scoped (200-local budget)
-- ============================================================
-- Welcome wizard
-- ============================================================
-- Pops over the darkened window the first time it opens, for everyone,
-- once (DB.welcomeSeen; existing players see it after updating too).
--   1. First load: the character's banner, a greeting and three ways in:
--      Help me get started (or find more), Browse the Library, Plan my gear.
--   "back": after a feature update (DB.welcomeBackVersion), players with
--      goals get Welcome back: progress and the goals closest to done.
--   2. What do you like to do? Six interests, pick any number.
--   3. Goals to get started: suggestions for the logged-in character,
--      ticked, then "Add N goals".
-- Suggestions read the same progress as the tracker, so finished goals
-- are skipped and partly done ones read "Complete ...". Attunements are
-- never suggested (finding those is part of the fun); the raid goals
-- lead there. /goals welcome and Settings open it again.
local W = { picked = {}, list = {} }
FGT.welcome = W

local INTERESTS = {
    { key = "raid",    label = "Raiding",    phrase = "raiding",    icon = { "inv_misc_head_dragon_01" }, art = "raiding" },
    { key = "pvp",     label = "PvP",        phrase = "PvP",        icon = "pvp", art = "pvp" },
    { key = "loot",    label = "Epic Loot",  phrase = "epic loot",  icon = { "inv_sword_39" }, art = "loot" },
    { key = "collect", label = "Collecting", phrase = "collecting", icon = { "ability_mount_ridinghorse" }, art = "collecting" },
    { key = "grind",   label = "The Grind",  phrase = "the grind",  icon = { "inv_misc_coin_02" }, art = "grind" },
    { key = "social",  label = "Socializing", phrase = "socializing", icon = { "inv_misc_groupneedmore" }, art = "social" },
}
local MAX_ROWS = 6    -- rows in all, so the list fits without scrolling
local MAX_SETS = 2    -- item sets among the suggestions
local MAX_TRACKED = 4 -- matching goals already on My Goals, shown dimmed (only if there's room)

-- English part names in the goal data, by the game's race and class tokens.
local RACE_PART = { Human = "Human", Dwarf = "Dwarf", NightElf = "Night Elf", Gnome = "Gnome", Orc = "Orc",
    Tauren = "Tauren", Scourge = "Undead", Troll = "Troll", Skyborne = "Skyborne" }
local CLASS_PART = { WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest",
    SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid" }
-- Legendary and epic weapons each class can use, best fit first.
local WEAPONS = {
    WARRIOR = { "thunderfury", "quelserrar", "sulfuras", "ashbringer" },
    PALADIN = { "thunderfury", "sulfuras", "quelserrar", "ashbringer" },
    HUNTER  = { "rhokdelar", "lokdelar" },
    ROGUE   = { "thunderfury" },
    PRIEST  = { "benediction", "atiesh" },
    SHAMAN  = { "sulfuras" },
    MAGE    = { "atiesh" },
    WARLOCK = { "atiesh" },
    DRUID   = { "atiesh", "sulfuras" },
}
-- A legendary whose guide already runs through a raid replaces that raid.
local COVERS = { thunderfury = "raid_mc", sulfuras = "raid_mc", atiesh = "raid_naxx", ashbringer = "raid_naxx" }
local PRIMARY = { "Alchemy", "Blacksmithing", "Enchanting", "Engineering", "Herbalism",
    "Leatherworking", "Mining", "Skinning", "Tailoring" }

local function Me()
    local raceName, race = UnitRace("player")
    local className, class = UnitClass("player")
    return { race = race, raceName = raceName or "", class = class, className = className or "",
             faction = UnitFactionGroup("player"), level = UnitLevel("player") or 1 }
end

-- Set of the parts whose label starts with `name` ("Warrior - ...",
-- "Warrior", "Alchemy 300"), or nil when the goal has no such part.
local function PartKeys(goal, names)
    local set
    for _, part in ipairs(FGT.GroupParts(goal)) do
        for _, name in ipairs(names) do
            if part.label == name or part.label:sub(1, #name + 1) == name .. " " then
                set = set or {}
                set[part.key] = true
            end
        end
    end
    return set
end

-- Progress over the given parts (all of them when keys is nil),
-- whether or not the goal is on the tracker.
local function Progress(goal, keys)
    local d, t = 0, 0
    if goal.sections then
        for si, section in ipairs(goal.sections) do
            if not keys or keys[si] then
                local a, b = SectionProgress(goal, si, section)
                d, t = d + a, t + b
            end
        end
    elseif goal.autoLevels then
        for i, entry in ipairs(goal.steps) do
            if not keys or keys[i] then
                t = t + MAX_LEVEL
                if IsAutoStep(entry) then d = d + math.floor(AutoStepFraction(entry) * MAX_LEVEL + 1e-6) end
            end
        end
    else
        for i, entry in ipairs(goal.steps) do
            if (not keys or keys[i]) and not FGT.PieceSkipped(entry) then
                t = t + 1
                if IsStepDone(goal.id, i) then d = d + 1 end
            end
        end
    end
    return d, t
end

local function Finished(id)
    local g = FGT.GoalById(id)
    if not g then return true end
    local d, t = Progress(g)
    return t > 0 and d >= t
end

local function OnlyKey(keys)
    local only
    for k in pairs(keys or {}) do
        if only then return nil end
        only = k
    end
    return only
end

-- One suggestion: the goal plus the parts to add (group goals), or nil
-- when it doesn't apply (other faction, Forever-only on Classic Era, or
-- finished). Goals already on My Goals come back with tracked = true:
-- they're listed (dimmed) so you can see they were considered.
-- Whether the logged-in character knows a profession or secondary skill
-- ("Fishing", "Cooking", "Mining"...) at `rank` or better (default: just
-- knows it), from the last roster snapshot.
function FGT.KnowsSkill(name, rank)
    local mine = Roster()[CharKey()]
    return mine ~= nil and mine.skills ~= nil and (mine.skills[name] or 0) >= (rank or 1)
end

local function Entry(me, id, keys, why)
    local parent = FGT.armorCollections[id]
    if parent then
        local key = OnlyKey(keys)
        if not key then return nil end
        id, keys = parent.armorChildren[key].id, nil
    end
    local g = FGT.GoalById(id)
    if not g then return nil end
    if g.faction and g.faction ~= me.faction then return nil end
    if g.forever == "new" and not FGT.isForever then return nil end
    if g.needs == "stats" and not FGT.HasStats() then return nil end
    if g.needs == "forever" and not FGT.isForever then return nil end
    if g.needs == "campfire" and not (FGT.isForever and FGT.CampfireReady()) then return nil end
    if g.classes and not g.classes[me.class] then return nil end -- (a goal only some classes can do)
    if g.removedInForever and FGT.isForever then return nil end -- can't be finished there
    -- a profession goal is only offered to a character who practices it
    -- (and has gotten far enough with it: suggestSkill = { name, rank })
    local need = g.suggestSkill
    if need and not FGT.KnowsSkill(need.name, need.rank) then return nil end
    local set, tracked
    if g.group then
        set = {}
        for k in pairs(keys or {}) do
            if not PartSelected(g, k) then set[k] = true end
        end
        if not next(set) then
            if not keys or not next(keys) then return nil end
            set, tracked = keys, true
        end
    elseif IsActive(g) then
        tracked = true
    end
    -- "Find your next goal": only goals you don't have yet
    if tracked and W.find then return nil end
    local d, t = Progress(g, set)
    if t > 0 and d >= t then return nil end
    local e = { goal = g, keys = set, d = d, t = t, why = why, on = not tracked, tracked = tracked }
    -- blue Forever look: a new part (the Skyborne mount) or a new/updated goal
    local only = OnlyKey(set)
    local look = (only and g.sections and g.sections[only]) or g
    e.word = FGT.ForeverWord(look) or (not g.group and FGT.ForeverWord(g)) or nil
    e.look = e.word and look or nil
    return e
end

-- Display name: the part for one-part picks ("Swift Timber Wolf",
-- "Tier 1: Felheart Raiment"), "Complete ..." once it's partly done.
local function Title(e, me)
    local g = e.goal
    local name = g.name
    local only = OnlyKey(e.keys)
    if g.autoLevels then
        if only then return "Level your " .. me.className .. " to " .. MAX_LEVEL end
        return "Level more classes to " .. MAX_LEVEL
    end
    if g.sections and only then
        local sec = g.sections[only].name
        local what = sec:match(" %- (.+)$") or sec
        if g.id == "epicmounts" or g.id:find("^pvp_set_") then
            name = what -- "Swift Timber Wolf", "Field Marshal's Battlegear"
        else
            name = g.name:gsub(" Set Appearances", ""):gsub(" %(.-%)$", "") .. ": " .. what
        end
    end
    return name
end
W.Title = Title

-- Suggestions for the logged-in character and the picked interests.
local function Suggest(picked, rows)
    local maxRows = rows or MAX_ROWS
    local me = Me()
    local seen = {}
    local function push(list, e)
        if e and not seen[e.goal.id] then
            seen[e.goal.id] = true
            table.insert(list, e)
        end
    end

    -- Always: reach 60 if no character has, and this character's epic
    -- mount (Warlocks and Paladins: their class mount instead).
    local fixed = {}
    local has60 = (me.level >= MAX_LEVEL)
    for _, c in pairs(Roster()) do
        if (c.level or 0) >= MAX_LEVEL then has60 = true end
    end
    local leveling = FGT.GoalById("allclasses")
    if not has60 and leveling then
        push(fixed, Entry(me, "allclasses", PartKeys(leveling, { CLASS_PART[me.class] or "" }), "Everything opens up at 60"))
    end
    if me.class == "WARLOCK" then
        push(fixed, Entry(me, "mount_dreadsteed", nil, "The Warlock's own epic mount"))
    elseif me.class == "PALADIN" and me.faction == "Alliance" then
        push(fixed, Entry(me, "mount_charger", nil, "The Paladin's own epic mount"))
    elseif me.class == "PALADIN" and me.faction == "Horde" and FGT.isForever then
        push(fixed, Entry(me, "mount_forsaken_charger", nil, "The Undead Paladin's own epic mount"))
    else
        local mounts = FGT.GoalById("epicmounts")
        local keys = mounts and PartKeys(mounts, { RACE_PART[me.race] or "" })
        if keys then
            push(fixed, Entry(me, "epicmounts", keys,
                me.race == "Skyborne" and "The Skyborne's own epic mount" or ("The " .. me.raceName .. " epic mount")))
        end
    end

    -- the character's class set; for classes with several versions (one
    -- per role, Forever sets), only the first, so a suggestion stays one set
    local function ClassPart(id)
        local g = FGT.GoalById(id)
        local keys = g and PartKeys(g, { CLASS_PART[me.class] or "" })
        if not keys then return nil end
        local first
        for k in pairs(keys) do if not first or k < first then first = k end end
        return { [first] = true }
    end
    local ARMOR = { WARRIOR = "plate", PALADIN = "plate", HUNTER = "mail", SHAMAN = "mail",
                    ROGUE = "leather", DRUID = "leather", PRIEST = "cloth", MAGE = "cloth", WARLOCK = "cloth" }

    local lists = {}
    for _, it in ipairs(INTERESTS) do
        if picked[it.key] then
            local list = {}
            local tag = it.label
            if it.key == "raid" then
                -- next raid you haven't cleared, its tier set, then the side raids
                local prog = { "raid_mc", "raid_bwl", "raid_aq40", "raid_naxx" }
                local tierOf = { raid_mc = "set_tier1", raid_bwl = "set_tier2", raid_aq40 = "set_tier25", raid_naxx = "tier3" }
                local nextRaid, after, current
                for i, id in ipairs(prog) do
                    if not Finished(id) then
                        local rg = FGT.GoalById(id)
                        if W.find and rg and IsActive(rg) then
                            -- already working on this raid: offer its set, then move up
                            current = current or id
                        else
                            nextRaid, after = id, prog[i + 1]
                            break
                        end
                    end
                end
                -- the class's Dungeon Set 1 leads: the gear that gets you into raids (Karl, 2026-11-03)
                push(list, Entry(me, "set_dungeon1", ClassPart("set_dungeon1"), tag))
                -- Forever's two new raids and their set (Tier 0.5) come first in the progression,
                -- before Onyxia and Molten Core (Entry skips them on Classic Era)
                push(list, Entry(me, "raid_barrow", nil, tag))
                push(list, Entry(me, "raid_hyjal", nil, tag))
                push(list, Entry(me, "set_forever_raid", ClassPart("set_forever_raid"), tag))
                if current and tierOf[current] then
                    push(list, Entry(me, tierOf[current], ClassPart(tierOf[current]), tag))
                end
                if nextRaid then
                    push(list, Entry(me, nextRaid, nil, tag))
                    if tierOf[nextRaid] then push(list, Entry(me, tierOf[nextRaid], ClassPart(tierOf[nextRaid]), tag)) end
                end
                if nextRaid == "raid_mc" or nextRaid == "raid_bwl" then push(list, Entry(me, "raid_ony", nil, tag)) end
                push(list, Entry(me, "raid_zg", nil, tag))
                if after then push(list, Entry(me, after, nil, tag)) end
            elseif it.key == "loot" then
                local sets = {}
                if me.class == "DRUID" then push(sets, Entry(me, "set_viper", nil, tag)) end
                push(sets, Entry(me, "set_dungeon1", ClassPart("set_dungeon1"), tag))
                push(sets, Entry(me, "set_dungeon2", ClassPart("set_dungeon2"), tag))
                -- Tier 0.5, Forever's new raid set, comes before Tier 2.5 in the progression
                push(sets, Entry(me, "set_forever_raid", ClassPart("set_forever_raid"), tag))
                push(sets, Entry(me, "set_tier25", ClassPart("set_tier25"), tag))
                local weapons = {}
                for _, id in ipairs(WEAPONS[me.class] or {}) do push(weapons, Entry(me, id, nil, tag)) end
                -- the class's signature weapons lead, at any level
                for _, e in ipairs(weapons) do table.insert(list, e) end
                for _, e in ipairs(sets) do table.insert(list, e) end
            elseif it.key == "collect" then
                push(list, Entry(me, "fishing_extravaganza", nil, tag))
                push(list, Entry(me, "mount_raptor", nil, tag))
                push(list, Entry(me, "mount_tiger", nil, tag))
                if me.faction == "Alliance" then push(list, Entry(me, "frostsaber", nil, tag)) end
                if me.faction == "Horde" then push(list, Entry(me, "mount_venomhide", nil, tag)) end
                push(list, Entry(me, "mount_deathcharger", nil, tag))
                push(list, Entry(me, "mount_qiraji", nil, tag))
                for _, color in ipairs({"blue", "green", "yellow", "red"}) do
                    push(list, Entry(me, "mount_qiraji_" .. color, nil, tag))
                end
            elseif it.key == "pvp" then
                local f = (me.faction == "Horde") and "horde" or "ally"
                -- the PvP set for your faction and armor type (Forever), your class's set chosen
                local pvpSet = "pvp_set_" .. (ARMOR[me.class] or "") .. "_" .. f
                for _, id in ipairs({ "pvp_avmount_" .. f, "pvp_wsg_" .. f, "pvp_ab_" .. f, "pvp_mount_" .. f,
                                      pvpSet, "pvp_hk", "pvp_av_" .. f, "pvp_rank14_" .. f }) do
                    push(list, Entry(me, id, id == pvpSet and ClassPart(id) or nil, tag))
                end
            elseif it.key == "grind" then
                push(list, Entry(me, "fishing_extravaganza", nil, tag))
                -- the professions this character already knows
                local known = {}
                for _, p in ipairs(PRIMARY) do
                    if FGT.KnowsSkill(p) then table.insert(known, p) end
                end
                local profs = FGT.GoalById("prof_all")
                if profs and #known > 0 then push(list, Entry(me, "prof_all", PartKeys(profs, known), tag)) end
                push(list, Entry(me, "rep_argentdawn", nil, tag))
                push(list, Entry(me, "rep_timbermaw", nil, tag))
                push(list, Entry(me, "gold_5k", nil, tag))
                if has60 and leveling then
                    -- leveling other classes
                    local others = {}
                    for i, entry in ipairs(leveling.steps) do
                        if IsAutoStep(entry) and AutoStepFraction(entry) < 1 then others[i] = true end
                    end
                    push(list, Entry(me, "allclasses", others, tag))
                end
                push(list, Entry(me, "rep_cenarion", nil, tag))
                push(list, Entry(me, (me.faction == "Horde") and "rep_ambassador_horde" or "rep_ambassador_ally", nil, tag))
                local sec = FGT.GoalById("prof_secondary")
                -- the secondary skills this character already practices
                local knownSec = {}
                for _, p in ipairs({ "Fishing", "Cooking", "First Aid" }) do
                    if FGT.KnowsSkill(p) then table.insert(knownSec, p) end
                end
                if sec and #knownSec > 0 then push(list, Entry(me, "prof_secondary", PartKeys(sec, knownSec), tag)) end
                for _, id in ipairs({ "rep_thorium", "rep_zandalar", "rep_hydraxian", "rep_nozdormu", "rep_steamwheedle" }) do
                    push(list, Entry(me, id, nil, tag))
                end
            elseif it.key == "social" then
                push(list, Entry(me, "social_guild", nil, tag))
                push(list, Entry(me, "social_friends", nil, tag))
                push(list, Entry(me, "social_guild_dungeon", nil, tag))
                push(list, Entry(me, "social_guild_raid", nil, tag))
                push(list, Entry(me, "social_trades", nil, tag))
                push(list, Entry(me, "social_buffs", nil, tag))
                push(list, Entry(me, "social_summons", nil, tag))
                for _, id in ipairs({ "social_hugs", "social_cheers", "social_waves", "social_lol" }) do
                    push(list, Entry(me, id, nil, tag)) -- (Entry skips them without a Statistics window)
                end
                push(list, Entry(me, "social_campfires", nil, tag))
                push(list, Entry(me, "social_dances", nil, tag))
                push(list, Entry(me, "social_dance_partners", nil, tag))
                push(list, Entry(me, "social_chests", nil, tag))
            end
            -- goals you've already started go first
            local started, rest = {}, {}
            for _, e in ipairs(list) do table.insert(e.d > 0 and started or rest, e) end
            for _, e in ipairs(rest) do table.insert(started, e) end
            table.insert(lists, started)
        end
    end

    -- Take turns between the interests, so each one is represented. A
    -- raid whose legendary is already in is skipped, and a legendary
    -- replaces its raid if the raid came first.
    local function RoundRobin(from, max, maxTracked)
        local picks, chosen, idx = {}, {}, {}
        local new, old, sets = 0, 0, 0
        local progress = true
        while new < max and progress do
            progress = false
            for li, list in ipairs(from) do
                if new >= max then break end
                local i = idx[li] or 1
                while list[i] do
                    local e = list[i]
                    local id = e.goal.id
                    i = i + 1
                    -- at most two item sets in all (dungeon and tier sets look alike)
                    local covered = (e.tracked and old >= maxTracked)
                        or (e.goal.category == "Item Set" and sets >= MAX_SETS)
                    for leg, raid in pairs(COVERS) do
                        if raid == id and chosen[leg] then covered = true end
                    end
                    if not covered then
                        local raid = COVERS[id]
                        if raid and chosen[raid] then
                            for pi, p in ipairs(picks) do
                                if p.goal.id == raid then
                                    table.remove(picks, pi)
                                    if p.tracked then old = old - 1 else new = new - 1 end
                                    break
                                end
                            end
                            chosen[raid] = nil
                        end
                        table.insert(picks, e)
                        chosen[id] = true
                        if e.tracked then old = old + 1 else new = new + 1 end
                        if e.goal.category == "Item Set" then sets = sets + 1 end
                        progress = true
                        break
                    end
                end
                idx[li] = i
            end
        end
        return picks
    end
    -- leveling and the mount come first; interests fill the rest
    local newFixed = 0
    for _, e in ipairs(fixed) do if not e.tracked then newFixed = newFixed + 1 end end
    local picks = RoundRobin(lists, math.max(0, maxRows - newFixed), MAX_TRACKED)

    -- Keep the list full. Each time "Find your next goal" is used, the picked interests have fewer
    -- goals left; top the new rows up to a full list with goals from the other interests, so a few
    -- rounds of adding goals do not shrink the list to a couple of rows.
    W.fallback = false
    local newPicks = 0
    for _, e in ipairs(picks) do if not e.tracked then newPicks = newPicks + 1 end end
    local need = maxRows - newFixed - newPicks
    if need > 0 and not picked.__all then
        local all = { __all = true }
        for _, it in ipairs(INTERESTS) do all[it.key] = true end
        local skip = {}
        for _, e in ipairs(fixed) do skip[e.goal.id] = true end
        for _, e in ipairs(picks) do skip[e.goal.id] = true end
        local added = 0
        -- ask for a long list from every interest, so there is plenty to choose from
        for _, e in ipairs((Suggest(all, maxRows * 3))) do
            if added < need and not skip[e.goal.id] and not e.tracked then
                table.insert(picks, e)
                skip[e.goal.id] = true
                added = added + 1
            end
        end
        -- only when nothing at all matched the picked interests does the heading say so
        W.fallback = added > 0 and newPicks == 0
    end

    -- Under 60: easier goals first, the long-haul dream last.
    if me.level < MAX_LEVEL then
        local rank = {}
        for i, d in ipairs(FGT.difficultyOrder) do rank[d] = i end
        for i, e in ipairs(picks) do e.order = i end
        table.sort(picks, function(a, b)
            local ra, rb = rank[a.goal.difficulty] or 9, rank[b.goal.difficulty] or 9
            if ra ~= rb then return ra < rb end
            return a.order < b.order
        end)
    end

    -- new suggestions first, then the ones already on My Goals
    local out = {}
    for pass = 1, 2 do
        for _, list in ipairs({ fixed, picks }) do
            for _, e in ipairs(list) do
                if (pass == 1) == (not e.tracked) and #out < maxRows then table.insert(out, e) end
            end
        end
    end
    return out, me
end
W.Suggest = Suggest

-- "an Orc Warlock who loves raiding, PvP and the grind"
local function PickedLine(me, picked)
    local words = {}
    for _, it in ipairs(INTERESTS) do
        if picked[it.key] then table.insert(words, it.phrase) end
    end
    local loves
    if #words == 1 then
        loves = words[1]
    else
        loves = table.concat(words, ", ", 1, #words - 1) .. " and " .. words[#words]
    end
    local who = me.raceName .. " " .. me.className
    local article = who:match("^[AEIOUaeiou]") and "an" or "a"
    return string.format("Picked for %s %s who loves %s", article, who, loves)
end

-- ------------------------------------------------------------
-- UI
-- ------------------------------------------------------------
local function Button(parent, text, primary)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetHeight(28)
    Etch(b, STYLE.button, 10)
    b.text = NewTitleString(b, 12)
    b.text:SetPoint("CENTER", 0, 0)
    b.primary = primary
    function b:SetLabel(t)
        self.text:SetText(t)
        self:SetWidth(math.max(110, math.ceil(self.text:GetStringWidth()) + 40))
    end
    function b:SetOn(on)
        self.enabled = on
        if not on then
            self:SetEtch(STYLE.muted)
            self.text:SetTextColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        else
            self:SetEtch(self.primary and STYLE.rowSel or STYLE.button)
            local c = self.primary and C.TITLE or C.TEXT
            self.text:SetTextColor(c[1], c[2], c[3])
        end
    end
    b:SetScript("OnEnter", function(self)
        if self.enabled then self:SetEtch(self.primary and STYLE.rowSel or STYLE.btnHover) end
        if self.enabled and self.primary then self.text:SetTextColor(1, 1, 1) end
    end)
    b:SetScript("OnLeave", function(self) self:SetOn(self.enabled) end)
    b:SetScript("OnClick", function(self) if self.enabled and self.onClick then self.onClick() end end)
    b:SetLabel(text)
    b:SetOn(true)
    return b
end

-- Small grey text link ("No thanks", "x").
local function TextLink(parent, text, size)
    local b = CreateFrame("Button", nil, parent)
    b.text = NewFontString(b, size or 11, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    b.text:SetPoint("CENTER", 0, 0)
    b.text:SetText(text)
    b:SetSize(math.ceil(b.text:GetStringWidth()) + 8, (size or 11) + 8)
    b:SetScript("OnEnter", function(self) self.text:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3]) end)
    b:SetScript("OnLeave", function(self) self.text:SetTextColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3]) end)
    return b
end

-- Interest tile micro-interactions, every frame while a tile shows:
-- hover grows the icon ~10% and brightens its glow; a click pops it
-- (springy bounce plus a small wiggle); a picked tile's glow breathes.
-- Full: all of it. Subtle: glow only. Off: still.
function W.TileMotion(t, elapsed)
    local motion = W.Motion()
    local on = W.picked[t.it.key]
    local k = math.min(1, elapsed * 12)
    local want = (motion == "full") and ((t.hover and 1.10) or (on and 1.04) or 1) or 1
    t.s = (t.s or 1) + (want - (t.s or 1)) * k
    local pop, rot = 0, 0
    if t.popT then
        t.popT = t.popT + elapsed
        if t.popT > 0.7 then
            t.popT = nil
        elseif motion == "full" then
            local d = math.exp(-t.popT * 7)
            pop = 0.16 * d * math.cos(t.popT * 18)
            rot = 0.13 * d * math.sin(t.popT * 24) -- about 7 degrees, settling
        end
    end
    local sc = t.s + pop
    local glowWant = 0.22
    if motion ~= "off" then
        if t.hover then glowWant = 0.40
        elseif on then glowWant = 0.32 + 0.08 * math.sin(GetTime() * 2.4) end
    end
    t.g = (t.g or 0.22) + (glowWant - (t.g or 0.22)) * k
    if t.art then
        t.art:SetSize(56 * sc, 56 * sc)
        if t.art.SetRotation then t.art:SetRotation(rot) end
        t.glow:SetSize(88 * (0.9 + 0.1 * sc), 88 * (0.9 + 0.1 * sc))
        t.glow:SetVertexColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3], t.g)
    else
        t.icon:SetSize(40 * sc, 40 * sc)
    end
end

-- Welcome button icons, the same feel as the interest tiles: hover lifts
-- the icon, grows it ~10% and tips it slightly; a click pops it. Full: all
-- of it. Subtle: the glow only. Off: still. Idle buttons skip the work.
function W.IconMotion(b, elapsed)
    local motion = W.Motion()
    local k = math.min(1, elapsed * 12)
    local want = (motion == "full" and b.hover) and 1 or 0
    local glowWant = (motion ~= "off" and b.hover) and 0.42 or 0.2
    if not b.popT and math.abs(want - b.h) < 0.002 and math.abs(glowWant - b.g) < 0.002 then return end
    b.h = b.h + (want - b.h) * k
    b.g = b.g + (glowWant - b.g) * k
    local pop, rot = 0, 0
    if b.popT then
        b.popT = b.popT + elapsed
        if b.popT > 0.7 then
            b.popT = nil
        elseif motion == "full" then
            local d = math.exp(-b.popT * 7)
            pop = 0.16 * d * math.cos(b.popT * 18)
            rot = 0.13 * d * math.sin(b.popT * 24)
        end
    end
    local size = b.iconSize * (1 + (b.primary and 0.10 or 0.15) * b.h + pop) -- small icons grow more, so it reads
    b.iconTex:SetSize(size, size)
    b.iconTex:SetPoint("CENTER", b.slot, "CENTER", 0, 2 * b.h)
    if b.iconTex.SetRotation then b.iconTex:SetRotation(rot - 0.09 * b.h) end
    b.glow:SetVertexColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3], b.g)
end

-- Welcome button looks: a calmer gold than rowSel (the comet already says
-- "start here"), and dark outlines for the other two, one step quieter.
local HERO_GOLD = { top = { 0.300, 0.228, 0.050 }, bottom = { 0.090, 0.066, 0.014 }, edge = { 0.86, 0.69, 0.12, 1 } }
local HERO_GHOST = { top = { 0.062, 0.058, 0.052 }, bottom = { 0.030, 0.029, 0.027 }, edge = { 0.40, 0.35, 0.25, 1 } }

-- A welcome button with an icon (Media/icons/<icon>.tga): primary is the
-- big gold one with a line of description, the others a dark outline.
local function HeroButton(parent, icon, iconSize, primary)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    Etch(b, primary and HERO_GOLD or HERO_GHOST, 12)
    b.primary, b.iconSize, b.h, b.g = primary, iconSize, 0, 0.2
    b.slot = CreateFrame("Frame", nil, b)
    b.slot:SetSize(iconSize, iconSize)
    b.slot:SetPoint("LEFT", b, "LEFT", primary and 18 or 12, 0)
    b.glow = b:CreateTexture(nil, "ARTWORK", nil, 1)
    b.glow:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\glow")
    b.glow:SetBlendMode("ADD")
    b.glow:SetSize(iconSize * 1.9, iconSize * 1.9)
    b.glow:SetPoint("CENTER", b.slot, "CENTER", 0, 0)
    b.glow:SetVertexColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3], 0.2)
    b.iconTex = b:CreateTexture(nil, "ARTWORK", nil, 2)
    b.iconTex:SetTexture(FGT.Icon(icon))
    b.iconTex:SetSize(iconSize, iconSize)
    b.iconTex:SetPoint("CENTER", b.slot, "CENTER", 0, 0)
    b.name = NewTitleString(b, primary and 17 or 13)
    if primary then
        -- name and description are placed as one block, centered on the button's height (ShowFirstLoad)
        b.desc = NewFontString(b, 11, "", 0.85, 0.78, 0.60)
        b.desc:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -4)
    else
        b.name:SetPoint("LEFT", b.slot, "RIGHT", 10, 0)
        b.name:SetPoint("RIGHT", b, "RIGHT", -10, 0)
        b.name:SetWordWrap(false)
        b.name:SetTextColor(C.INK2[1], C.INK2[2], C.INK2[3]) -- quieter than the gold way in
    end
    b:SetScript("OnEnter", function(self)
        self.hover = true
        self:SetEtch(self.primary and STYLE.rowSel or STYLE.rowHover)
        if not self.primary then self.name:SetTextColor(C.TITLE[1], C.TITLE[2], C.TITLE[3]) end
    end)
    b:SetScript("OnLeave", function(self)
        self.hover = false
        self:SetEtch(self.primary and HERO_GOLD or HERO_GHOST)
        if not self.primary then self.name:SetTextColor(C.INK2[1], C.INK2[2], C.INK2[3]) end
    end)
    b:SetScript("OnClick", function(self)
        self.popT = 0
        if self.onClick then self.onClick() end
    end)
    b:SetScript("OnUpdate", W.IconMotion)
    return b
end

-- One "closest to done" row on the welcome-back screen: icon, name,
-- percent, a thin bar and the next step. Forever goals keep their blue.
local function BackRow(parent)
    local r = CreateFrame("Button", nil, parent, "BackdropTemplate")
    r:SetHeight(50)
    Etch(r, STYLE.row, 10)
    r.icon = NewIcon(r, 36)
    r.icon:SetPoint("LEFT", r, "LEFT", 10, 0)
    r.name = NewFontString(r, 12, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
    r.name:SetPoint("TOPLEFT", r, "TOPLEFT", 58, -8)
    r.name:SetPoint("RIGHT", r, "RIGHT", -12, 0)
    r.name:SetWordWrap(false)
    r.pct = NewFontString(r, 12, "", C.TITLE[1], C.TITLE[2], C.TITLE[3])
    r.pct:SetPoint("RIGHT", r, "TOPRIGHT", -12, -26) -- level with its bar
    r.barBg = r:CreateTexture(nil, "ARTWORK")
    r.barBg:SetTexture(SOLID)
    r.barBg:SetVertexColor(0, 0, 0, 0.85)
    r.barBg:SetHeight(5)
    r.barBg:SetPoint("TOPLEFT", r, "TOPLEFT", 58, -24)
    r.barBg:SetPoint("RIGHT", r, "RIGHT", -56, 0)
    r.bar = r:CreateTexture(nil, "ARTWORK", nil, 1)
    r.bar:SetTexture(SOLID)
    r.bar:SetHeight(5)
    r.bar:SetPoint("TOPLEFT", r.barBg, "TOPLEFT", 0, 0)
    r.next = NewFontString(r, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    r.next:SetPoint("TOPLEFT", r, "TOPLEFT", 58, -33)
    r.next:SetPoint("RIGHT", r, "RIGHT", -12, 0)
    r.next:SetWordWrap(false)
    r:SetScript("OnEnter", function(self) self:SetEtch(self.forever and STYLE.fHover or STYLE.rowHover) end)
    r:SetScript("OnLeave", function(self) self:SetEtch(self.forever and STYLE.fRow or STYLE.row) end)
    r:SetScript("OnClick", function(self) W.OpenGoal(self.goal) end)
    return r
end

function W.OpenGoal(goal)
    FGT.CloseWelcome(true)
    FGT.ShowTab("tracker")
    if goal then FGT.SelectGoal(goal.id) end
end

-- path, aspect, preprocessed: as the goal page's banner resolver returns them
function W.SetArt(path, aspect, preprocessed)
    W.artPath, W.artAspect = path, aspect or 1
    if not path then return end
    W.art:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\" .. path)
    W.art:SetDesaturated(not preprocessed)
    local artist = FGT.goalBanner.artArtists[path]
    local prefix = path == "set_tier1_rogue-alliance-banner.blp" and "Art by " or "Artwork by " -- as the goal page
    W.credit:SetText(artist and (prefix .. artist) or "")
end

-- The art's strength (0 to 1 of its 45%): the reveal fades it in after the card
local ART_ALPHA, WHITE = 0.45, { 1, 1, 1 }
function W.SetArtAlpha(p)
    ApplyHGradient(W.art, WHITE, WHITE, 0, ART_ALPHA * p)
    W.credit:SetAlpha(0.6 * p) -- quieter than the goal page's, over brighter art
end

-- The clouds drift while a welcome screen with art is up: Full and Subtle
-- image effects, as on the goal page; Off keeps them away.
function W.Clouds(on)
    local A = FGT.ambience
    if A and A.Apply and W.clouds then A.Apply(W.clouds, FGT.EffectsLevel(), on and true or false, false) end
end

-- Sizes the art to the card: full height, up to 62% of the width, cropped
-- to the source's proportions from its right edge (like the goal page).
function W.LayoutArt(cw, ch)
    local show = W.artPath ~= nil
    W.art:SetShown(show)
    W.artShade:SetShown(show)
    W.artTop:SetShown(show)
    W.credit:SetShown(show)
    W.Clouds(show)
    if not show then return end
    local h = ch - 8
    local w = math.min(math.floor(cw * 0.62), math.floor(h * W.artAspect))
    W.art:ClearAllPoints()
    W.art:SetPoint("TOPRIGHT", W.card, "TOPRIGHT", -4, -4)
    W.art:SetSize(w, h)
    -- alpha fade at the left edge, on top of the banner's own; it fades in
    -- over about a second once the card has arrived, like goal page art
    W.SetArtAlpha(0)
    W.Tween("art", 1.1, function(p) W.SetArtAlpha(p * p * (3 - 2 * p)) end, nil, 0.25)
    W.artShade:SetHeight(math.floor(ch * 0.5))
    W.artTop:SetHeight(math.floor(ch * 0.22))
    local ratio = math.min(1, (w / h) / W.artAspect)
    W.art:SetTexCoord(1 - ratio, 1, 0, 1)
end

local ROW_H = 54

local function Build()
    if W.frame then return end
    -- darkened window behind the card; takes the clicks
    local f = CreateFrame("Frame", nil, main)
    f:SetAllPoints(main)
    f:SetFrameLevel(main:GetFrameLevel() + 70)
    f:EnableMouse(true)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function() end)
    local dim = f:CreateTexture(nil, "BACKGROUND")
    dim:SetTexture(SOLID)
    dim:SetPoint("TOPLEFT", 4, -4)
    dim:SetPoint("BOTTOMRIGHT", -4, 4)
    dim:SetVertexColor(0, 0, 0, 0.72)
    W.dim = dim
    f:Hide()
    W.frame = f

    local card = CreateFrame("Frame", nil, f, "BackdropTemplate")
    Etch(card, STYLE.window, 16)
    card:EnableMouse(true)
    W.card = card

    -- the same gold X as the window's close button (Karl)
    local close = CreateFrame("Button", nil, card)
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", card, "TOPRIGHT", -10, -10)
    close:SetScript("OnClick", function() FGT.CloseWelcome() end)
    FGT.IconButton(close, "close", 13)

    W.title = NewTitleString(card, 20)
    W.title:SetPoint("TOP", card, "TOP", 0, -26)
    W.sub = NewFontString(card, 12, "", C.INK2[1], C.INK2[2], C.INK2[3])
    W.sub:SetPoint("TOP", W.title, "BOTTOM", 0, -10)
    W.sub:SetJustifyH("CENTER")

    -- Banner art for the first-load and welcome-back screens (W.SetArt):
    -- an approved goal banner on the right, faded into the card at its
    -- left and bottom edges, with the goal page's slow clouds over it
    -- (Ambience.lua), masked to the card and faded out toward the text.
    W.art = card:CreateTexture(nil, "BACKGROUND", nil, 1)
    W.artShade = card:CreateTexture(nil, "BACKGROUND", nil, 3)
    W.artShade:SetTexture(SOLID)
    W.artShade:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 4, 4)
    W.artShade:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -4, 4)
    ApplyVGradient(W.artShade, STYLE.window.bottom, STYLE.window.bottom, 0, 1)
    -- a shorter shade under the gold top edge, so the art doesn't meet it hard
    W.artTop = card:CreateTexture(nil, "BACKGROUND", nil, 3)
    W.artTop:SetTexture(SOLID)
    W.artTop:SetPoint("TOPLEFT", card, "TOPLEFT", 4, -4)
    W.artTop:SetPoint("TOPRIGHT", card, "TOPRIGHT", -4, -4)
    ApplyVGradient(W.artTop, STYLE.window.top, STYLE.window.top, 0.9, 0)
    -- "Artwork by ...", as on the goal page, for banners with a verified artist
    W.credit = NewFontString(card, 8, "", 0.48, 0.48, 0.48)
    W.credit:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -16, 10)
    local A = FGT.ambience
    -- The clouds start at the card's left edge, so no edge of theirs crosses the art; the
    -- mask covers just the art and fades them in across it (clear at its left edge).
    W.clouds = (A and A.Build) and A.Build(card, card, 2, 2) or {}
    local mask = card.CreateMaskTexture and card:CreateMaskTexture()
    if mask then
        mask:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\fade-left", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetPoint("TOPLEFT", W.art, "TOPLEFT", 0, 0)
        mask:SetPoint("BOTTOMRIGHT", W.art, "BOTTOMRIGHT", 0, 0)
    end
    for _, l in ipairs(W.clouds) do
        if mask then l.tex:AddMaskTexture(mask) end
        if l.steady then l.tex:SetAlpha(0.09) end -- a touch stronger than the goal page's 5%
    end

    -- Shared text column of both screens
    W.heroEyebrow = NewFontString(card, 11, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    W.heroTitle = NewTitleString(card, 28)
    W.heroSub = NewFontString(card, 13, "", C.INK2[1], C.INK2[2], C.INK2[3])
    W.heroSub:SetSpacing(3)

    -- First load (A): the suggested path big, with the gold comet; the
    -- Library and Gear Planner as two smaller buttons
    W.help = HeroButton(card, "help-get-started", 44, true)
    FGT.AddBorderComet(W.help, 2, 0.9)
    W.help.onClick = function() W.Show(2) end
    -- sizes by the art's visible shape: the wide book a little bigger, the tall helm smaller
    W.browse = HeroButton(card, "browse-goals", 33)
    W.browse.onClick = function()
        FGT.CloseWelcome(true)
        FGT.ShowTab("library")
    end
    W.gear = HeroButton(card, "plan-my-gear-helm", 28)
    W.gear.name:SetText("Plan my gear")
    W.gear.onClick = function()
        FGT.CloseWelcome(true)
        FGT.ShowTab("gear")
    end

    -- Welcome back (E): overall progress, the goals closest to done,
    -- Keep going (comet) and Find my next goal
    W.backLabel = NewFontString(card, 11, "", C.GOLD2[1], C.GOLD2[2], C.GOLD2[3])
    W.backLabel:SetText("Closest to done")
    W.backRows = {}
    for i = 1, 3 do W.backRows[i] = BackRow(card) end
    W.keep = Button(card, "Keep going", true)
    W.keep:SetHeight(34)
    FGT.AddBorderComet(W.keep, 2, 0.9)
    W.keep.onClick = function() W.OpenGoal(W.closest and W.closest[1] and W.closest[1].goal) end
    W.findNext = Button(card, "Find my next goal", false)
    W.findNext:SetHeight(34)
    W.findNext.onClick = function()
        -- the same as "Find your next goal" under My Goals, without closing first
        W.find = true
        W.picked = {}
        for k, v in pairs(ForeverGoalTrackerDB.interests or {}) do W.picked[k] = v end
        W.Show(next(W.picked) and 3 or 2)
    end
    W.heroParts = { W.art, W.artShade, W.artTop, W.credit, W.heroEyebrow, W.heroTitle, W.heroSub,
        W.help, W.browse, W.gear, W.backLabel, W.keep, W.findNext }

    -- Step 2: interest tiles
    W.tiles = {}
    for i, it in ipairs(INTERESTS) do
        local t = CreateFrame("Button", nil, card, "BackdropTemplate")
        Etch(t, STYLE.row, 12)
        t.it = it
        t.icon = NewIcon(t, 40)
        t.icon:SetPoint("CENTER", t, "TOP", 0, -36)
        -- custom art (Media/interests/<name>.tga): shown whole, no rim or
        -- crop, with a very soft gold glow behind it
        if it.art then
            t.icon:Hide()
            t.glow = t:CreateTexture(nil, "ARTWORK", nil, 1)
            t.glow:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\glow")
            t.glow:SetBlendMode("ADD")
            t.glow:SetSize(88, 88)
            t.glow:SetPoint("CENTER", t, "TOP", 0, -40)
            t.glow:SetVertexColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3], 0.22)
            t.art = t:CreateTexture(nil, "ARTWORK", nil, 2)
            t.art:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\interests\\" .. it.art)
            t.art:SetSize(56, 56)
            t.art:SetPoint("CENTER", t, "TOP", 0, -40)
        end
        t.name = NewTitleString(t, 12)
        t.name:SetPoint("BOTTOM", t, "BOTTOM", 0, 14)
        t.name:SetText(it.label)
        function t:Refresh()
            local on = W.picked[self.it.key]
            self.comet.on = on and true or false
            self:SetEtch(on and STYLE.rowSel or (self.hover and STYLE.rowHover or STYLE.row))
            local c = on and C.TITLE or C.INK2
            self.name:SetTextColor(c[1], c[2], c[3])
        end
        t:SetScript("OnEnter", function(self) self.hover = true; self:Refresh() end)
        t:SetScript("OnLeave", function(self) self.hover = false; self:Refresh() end)
        t:SetScript("OnClick", function(self)
            W.picked[self.it.key] = (not W.picked[self.it.key]) or nil
            self.popT = 0 -- the pop and wiggle (TileMotion)
            self:Refresh()
            W.next:SetOn(next(W.picked) ~= nil)
        end)
        -- a slow, soft gold streak circles the border while the tile is picked
        FGT.AddBorderComet(t, 2, 0.4, 6.5)
        t.comet.on, t.comet.vis = false, 0
        t:SetScript("OnUpdate", W.TileMotion)
        W.tiles[i] = t
    end

    -- Step 3: suggestion rows in a scroll area
    W.scroll = CreateScrollArea(card)
    W.rows = {}
    W.note = NewFontString(card, 11, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])

    -- footer buttons (shared by steps 2 and 3)
    W.back = TextLink(card, "Back", 12)
    W.next = Button(card, "Next", true)
    W.add = Button(card, "Add goals", true)
    W.back:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 18, 20)
    W.next:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -20, 16)
    W.add:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -20, 16)
    W.next.onClick = function() W.Show(3) end
    W.add.onClick = function() W.AddChosen() end

    W.scroll:Finalize()
end

local function GetRow(i)
    local row = W.rows[i]
    if row then return row end
    row = CreateFrame("Button", nil, W.scroll.content, "BackdropTemplate")
    row:SetHeight(ROW_H - 6)
    Etch(row, STYLE.row, 10)
    row.box = CreateFrame("Frame", nil, row, "BackdropTemplate")
    row.box:SetSize(16, 16)
    row.box:SetPoint("LEFT", row, "LEFT", 12, 0)
    Skin(row.box, { 0, 0, 0, 1 }, C.BOX_RING)
    row.check = row.box:CreateTexture(nil, "OVERLAY")
    row.check:SetTexture(FGT.Icon("check"))
    row.check:SetSize(15, 15)
    row.check:SetPoint("CENTER", 0, 0)
    row.icon = NewIcon(row, 36)
    row.icon:SetPoint("LEFT", row.box, "RIGHT", 12, 0)
    -- right side: "On My Goals" for goals you already track
    row.extra = NewFontString(row, 10, "", C.INK2[1], C.INK2[2], C.INK2[3])
    row.extra:SetJustifyH("RIGHT")
    row.name = NewFontString(row, 12, "", C.TEXT[1], C.TEXT[2], C.TEXT[3])
    row.name:SetPoint("BOTTOMLEFT", row.icon, "RIGHT", 10, 1)
    row.name:SetPoint("RIGHT", row, "RIGHT", -120, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.meta = NewFontString(row, 10, "", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
    row.meta:SetPoint("TOPLEFT", row.icon, "RIGHT", 10, -3)
    row.meta:SetPoint("RIGHT", row, "RIGHT", -120, 0)
    row.meta:SetJustifyH("LEFT")
    row.meta:SetWordWrap(false)
    function row:Refresh()
        local e = self.entry
        if e.tracked then
            -- already on My Goals: quiet, no checkbox, can't be toggled
            self:SetEtch(STYLE.muted)
            self.box:Hide()
            self.icon:SetAlpha(0.55)
            self.name:SetTextColor(C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
            return
        end
        self.box:Show()
        self.icon:SetAlpha(1)
        self.name:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3])
        local st = e.on and STYLE.rowSel or (self.hover and STYLE.rowHover or STYLE.row)
        self:SetEtch(st)
        self.check:SetShown(e.on)
        if e.on then
            self.box:SetBackdropColor(C.BOX_DONE_BG[1], C.BOX_DONE_BG[2], C.BOX_DONE_BG[3], 0.45)
            self.box:SetBackdropBorderColor(C.ACCENT[1], C.ACCENT[2], C.ACCENT[3], 1)
        else
            self.box:SetBackdropColor(0, 0, 0, 1)
            self.box:SetBackdropBorderColor(C.BOX_RING[1], C.BOX_RING[2], C.BOX_RING[3], 1)
        end
    end
    row:SetScript("OnEnter", function(self)
        self.hover = true
        self:Refresh()
        local g = self.entry.goal
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(g.name, C.TITLE[1], C.TITLE[2], C.TITLE[3])
        if g.note then GameTooltip:AddLine(g.note, 0.9, 0.9, 0.9, true) end
        if self.entry.tracked then
            GameTooltip:AddLine("Already on My Goals.", C.SUBTEXT[1], C.SUBTEXT[2], C.SUBTEXT[3])
        end
        local fn = FGT.ForeverNote(self.entry.look or g, true)
        if fn then GameTooltip:AddLine(fn, C.FOREVER_LIGHT[1], C.FOREVER_LIGHT[2], C.FOREVER_LIGHT[3], true) end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(self)
        self.hover = false
        self:Refresh()
        GameTooltip:Hide()
    end)
    row:SetScript("OnClick", function(self)
        if self.entry.tracked then return end
        self.entry.on = not self.entry.on
        self:Refresh()
        W.UpdateAdd()
    end)
    W.rows[i] = row
    return row
end

function W.UpdateAdd()
    local n = 0
    for _, e in ipairs(W.list) do if e.on then n = n + 1 end end
    W.add:SetLabel(n == 1 and "Add 1 goal" or string.format("Add %d goals", n))
    W.add:SetOn(n > 0)
end

local function FillRows(me)
    local y = 0
    for i, e in ipairs(W.list) do
        local row = GetRow(i)
        row.entry = e
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", W.scroll.content, "TOPLEFT", 0, -y)
        row:SetPoint("RIGHT", W.scroll.content, "RIGHT", -6, 0)
        local g = e.goal
        local only = OnlyKey(e.keys)
        local icon = (g.sections and only and g.sections[only].icon) or g.icon
        -- blue twin styles for things new in Forever
        row.foreverNew = e.word and true or false
        row.icon:SetIcon(icon, row.foreverNew and C.FOREVER or C.GOLD2)
        local title = Title(e, me)
        row.name:SetText(e.word and (title .. "   " .. FGT.NewTag(e.word)) or title)
        local dc = FGT.difficultyColors and FGT.difficultyColors[g.difficulty]
        local diff = g.difficulty and (dc and ("|cff" .. HexColor(dc) .. g.difficulty .. "|r") or g.difficulty) or ""
        local parts = { e.why }
        if g.difficulty then table.insert(parts, diff) end
        if g.timeEstimate then table.insert(parts, g.timeEstimate) end
        row.meta:SetText(table.concat(parts, "  ·  "))
        -- right side: "On My Goals" for goals you already track
        row.extra:SetText(e.tracked and "On My Goals" or "")
        row.extra:ClearAllPoints()
        row.extra:SetPoint("RIGHT", row, "RIGHT", -14, 0)
        row.hover = false
        row:Refresh()
        row:Show()
        y = y + ROW_H
    end
    for i = #W.list + 1, #W.rows do W.rows[i]:Hide() end
    W.scroll.content:SetHeight(math.max(1, y))
    W.scroll.scroll:SetVerticalScroll(0)
    W.scroll:Update()
end

-- First load (step 1): the character's leveling banner, a greeting and
-- the three ways in, as one column centered on the card's height.
local function ShowFirstLoad(cw, ch, me, who)
    local n = #ActiveGoals()
    local name = UnitName("player") or ""
    W.SetArt(FGT.goalBanner:ResolveArt("allclasses"))
    W.LayoutArt(cw, ch)
    local colW = math.floor(cw * 0.44) -- room between the buttons and the art's figure
    -- the level only once it says something (a new character is level 1)
    W.heroEyebrow:SetText(me.level >= 10 and string.format("%s · Level %d", who, me.level) or who)
    W.heroTitle:SetText(string.format(n > 0 and "Welcome back, %s!" or "Welcome, %s!", name))
    W.heroSub:SetWidth(colW)
    W.heroSub:SetText("Forever Goal Tracker keeps your long-term goals in one place and checks off steps as you play.")
    W.help.name:SetText(n > 0 and "Help me find more" or "Help me get started")
    W.help.desc:SetText("Tell us what you enjoy and get goals picked for your " .. who .. ".")
    W.browse.name:SetText(string.format("Browse %d goals", FGT.CatalogGoalCount()))
    local helpH, smallH, smallW = 78, 46, math.floor((colW - 10) / 2)
    local subH = math.ceil(W.heroSub:GetStringHeight())
    local total = 12 + 8 + 30 + 12 + subH + 26 + helpH + 10 + smallH
    -- optical center: a little above the true middle, which reads as centered
    local x, y = 44, math.max(24, math.floor((ch - total) / 2) - 12)
    W.heroEyebrow:ClearAllPoints()
    W.heroEyebrow:SetPoint("TOPLEFT", W.card, "TOPLEFT", x, -y)
    y = y + 12 + 8
    W.heroTitle:ClearAllPoints()
    W.heroTitle:SetPoint("TOPLEFT", W.card, "TOPLEFT", x, -y)
    y = y + 30 + 12
    W.heroSub:ClearAllPoints()
    W.heroSub:SetPoint("TOPLEFT", W.card, "TOPLEFT", x, -y)
    y = y + subH + 26
    W.help:ClearAllPoints()
    W.help:SetSize(colW, helpH)
    W.help:SetPoint("TOPLEFT", W.card, "TOPLEFT", x, -y)
    -- the title and its line of description centered together on the button's height
    local textX = 18 + W.help.iconSize + 16
    W.help.desc:SetWidth(colW - textX - 16)
    local block = math.ceil(W.help.name:GetStringHeight()) + 4 + math.ceil(W.help.desc:GetStringHeight())
    W.help.name:ClearAllPoints()
    W.help.name:SetPoint("TOPLEFT", W.help, "TOPLEFT", textX, -math.floor((helpH - block) / 2))
    y = y + helpH + 10
    W.browse:ClearAllPoints()
    W.browse:SetSize(smallW, smallH)
    W.browse:SetPoint("TOPLEFT", W.card, "TOPLEFT", x, -y)
    W.gear:ClearAllPoints()
    W.gear:SetSize(smallW, smallH)
    W.gear:SetPoint("TOPLEFT", W.browse, "TOPRIGHT", 10, 0)
    local items = { W.heroEyebrow, W.heroTitle, W.heroSub, W.help, W.browse, W.gear }
    for _, f in ipairs(items) do f:Show() end
    W.Enter(items)
end

-- Welcome back (after a feature update): overall progress and the three
-- goals closest to done, over the closest goal's own banner.
local function ShowWelcomeBack(cw, ch)
    local list = {}
    for _, g in ipairs(ActiveGoals()) do
        local f = FGT.GoalFraction(g)
        if f < 1 then table.insert(list, { goal = g, f = f }) end
    end
    table.sort(list, function(a, b)
        if a.f ~= b.f then return a.f > b.f end
        return (a.goal.name or "") < (b.goal.name or "")
    end)
    W.closest = list
    -- art: the first of the listed goals that has a banner, else the character's
    local path, aspect, pre
    for i = 1, math.min(3, #list) do
        path, aspect, pre = FGT.goalBanner:ResolveArt(list[i].goal.id)
        if path then break end
    end
    if not path then path, aspect, pre = FGT.goalBanner:ResolveArt("allclasses") end
    W.SetArt(path, aspect, pre)
    W.LayoutArt(cw, ch)

    local colW = math.floor(cw * 0.55)
    local total, complete = #ActiveGoals(), CountGoalsComplete()
    local d, t = OverallProgress()
    W.heroTitle:SetText(string.format("Welcome back, %s!", UnitName("player") or ""))
    W.heroSub:SetWidth(colW)
    -- nothing started yet: no report card of zeros
    local started = complete > 0 or (list[1] and list[1].f > 0)
    W.backLabel:SetText(started and "Closest to done" or "Up next")
    if total == 0 then
        W.heroSub:SetText("Nothing on My Goals yet. Find something to chase.")
    elseif not started then
        W.heroSub:SetText(string.format("%d goal%s on My Goals", total, total == 1 and "" or "s"))
    else
        W.heroSub:SetText(string.format("%d of %d goal%s complete  ·  %d%% overall", complete, total,
            total == 1 and "" or "s", t > 0 and math.floor(d / t * 100) or 0))
    end
    local rows = math.min(3, #list)
    local rowH, gap = 50, 8
    local subH = math.ceil(W.heroSub:GetStringHeight())
    local listH = rows > 0 and (14 + 10 + rows * rowH + (rows - 1) * gap + 24) or 24
    local sum = 30 + 10 + subH + 24 + listH + 34
    local x, y = 44, math.max(24, math.floor((ch - sum) / 2))
    W.heroTitle:ClearAllPoints()
    W.heroTitle:SetPoint("TOPLEFT", W.card, "TOPLEFT", x, -y)
    y = y + 30 + 10
    W.heroSub:ClearAllPoints()
    W.heroSub:SetPoint("TOPLEFT", W.card, "TOPLEFT", x, -y)
    y = y + subH + 24
    local items = { W.heroTitle, W.heroSub }
    if rows > 0 then
        W.backLabel:ClearAllPoints()
        W.backLabel:SetPoint("TOPLEFT", W.card, "TOPLEFT", x, -y)
        table.insert(items, W.backLabel)
        y = y + 14 + 10
    end
    for i, r in ipairs(W.backRows) do
        local e = list[i]
        if i <= rows then
            local g = e.goal
            r.goal = g
            r.forever = FGT.ForeverWord(g) ~= nil
            r:SetEtch(r.forever and STYLE.fRow or STYLE.row)
            r.icon:SetIcon(g.icon, r.forever and C.FOREVER or C.GOLD2)
            r.name:SetText(g.name)
            r.pct:SetText(math.floor(e.f * 100) .. "%")
            r:ClearAllPoints()
            r:SetSize(colW, rowH)
            r:SetPoint("TOPLEFT", W.card, "TOPLEFT", x, -y)
            -- at 0% only the dark track: a sliver reads as a glitch
            r.bar:SetWidth(math.max(1, (colW - 114) * e.f))
            r.bar:SetShown(e.f > 0)
            if r.forever then
                ApplyHGradient(r.bar, C.FOREVER_DEEP, C.FOREVER, 1, 1)
            else
                ApplyHGradient(r.bar, { 0.42, 0.31, 0.05 }, C.TITLE, 1, 1)
            end
            -- plain text: links and markers can't be used from here (Karl)
            local step = FGT.NextStep(g)
            if step then
                step = step:gsub("|H.-|h(.-)|h", "%1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                    :gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("%[(.-)%]", "%1"):gsub("^%s+", "")
            end
            r.next:SetText(step and ("Next: " .. step) or "")
            r:Show()
            table.insert(items, r)
            y = y + rowH + gap
        else
            r:Hide()
        end
    end
    if rows > 0 then y = y - gap + 24 end
    -- the same width, so Keep going doesn't look like the lesser choice
    W.keep:SetLabel("Keep going"); W.findNext:SetLabel("Find my next goal")
    local bw = math.max(W.keep:GetWidth(), W.findNext:GetWidth())
    W.keep:SetWidth(bw); W.findNext:SetWidth(bw)
    W.keep:ClearAllPoints()
    W.keep:SetPoint("TOPLEFT", W.card, "TOPLEFT", x, -y)
    W.keep:SetShown(rows > 0)
    W.findNext:ClearAllPoints()
    if rows > 0 then
        W.findNext:SetPoint("LEFT", W.keep, "RIGHT", 10, 0)
        table.insert(items, W.keep)
    else
        W.findNext:SetPoint("TOPLEFT", W.card, "TOPLEFT", x, -y)
    end
    table.insert(items, W.findNext)
    W.heroTitle:Show(); W.heroSub:Show(); W.backLabel:SetShown(rows > 0); W.findNext:Show()
    W.Enter(items)
end

-- Shows one step: 1 (first load), "back" (welcome back), 2 (interests) or
-- 3 (suggestions). The card shrinks with the window.
function W.Show(step)
    Build()
    W.step = step
    local mw, mh = main:GetWidth(), main:GetHeight()
    local hero = step == 1 or step == "back"
    local cw = math.min(hero and 900 or (step == 2 and 720 or 640), mw - 40) -- step 2: room for six tiles
    local ch = math.min(hero and 440 or (step == 3 and 520 or 330), mh - 40)
    W.card:ClearAllPoints()
    W.card:SetSize(cw, ch)
    W.card:SetPoint("CENTER", W.frame, "CENTER", 0, 0)

    for _, f in ipairs(W.heroParts) do f:Hide() end
    W.Clouds(false)
    for _, r in ipairs(W.backRows) do r:Hide() end
    W.title:SetShown(not hero)
    W.sub:SetShown(not hero)
    for _, t in ipairs(W.tiles) do t:Hide() end
    for _, r in ipairs(W.rows) do r:Hide() end
    W.scroll.scroll:Hide()
    W.scroll.content:SetHeight(1) -- nothing to scroll: hides its bar and edge fades
    W.scroll:Update()
    W.note:Hide()
    W.back:Hide(); W.next:Hide(); W.add:Hide()
    W.sub:SetWidth(cw - 60)

    local me = Me()
    local who = me.raceName .. " " .. me.className
    if step == 1 then
        ShowFirstLoad(cw, ch, me, who)
    elseif step == "back" then
        ShowWelcomeBack(cw, ch)
    elseif step == 2 then
        W.title:SetText("What interests you?")
        W.sub:SetText("Pick as many as you like.")
        local gap = 8
        local n = #W.tiles
        local tw = math.floor((cw - 48 - gap * (n - 1)) / n)
        for i, t in ipairs(W.tiles) do
            t:SetSize(tw, 104)
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", W.card, "TOPLEFT", 24 + (i - 1) * (tw + gap), -110)
            local icon = t.it.icon
            if icon == "pvp" then
                icon = (me.faction == "Horde") and { "achievement_pvp_h_16", "inv_bannerpvp_01" } or { "achievement_pvp_a_a", "inv_bannerpvp_02" }
            end
            if t.art then t.icon:Hide() else t.icon:SetIcon(icon) end
            t.hover = false
            t:Refresh()
            t:Show()
        end
        -- Back only when you came from the welcome screen
        W.back:SetShown(W.startStep == 1)
        W.back:SetScript("OnClick", function() W.Show(1) end)
        W.next:Show()
        W.next:SetOn(next(W.picked) ~= nil)
        W.Enter(W.tiles)
    else
        W.title:SetText(W.find and "Your next goals" or "Goals to get started")
        local list
        list, me = Suggest(W.picked)
        W.list = list
        if W.fallback then
            W.sub:SetText("You're ahead of us on those! Here are a few other things to chase.")
        else
            W.sub:SetText(PickedLine(me, W.picked))
        end
        W.scroll.scroll:ClearAllPoints()
        W.scroll.scroll:SetPoint("TOPLEFT", W.card, "TOPLEFT", 22, -86)
        W.scroll.scroll:SetPoint("BOTTOMRIGHT", W.card, "BOTTOMRIGHT", -28, 86)
        W.scroll.scroll:Show()
        W.scroll.content:SetWidth(W.scroll.scroll:GetWidth())
        FillRows(me)
        local shown = {}
        for i = 1, #W.list do shown[i] = W.rows[i] end
        W.Enter(shown)
        W.note:ClearAllPoints()
        W.note:SetPoint("BOTTOM", W.card, "BOTTOM", 0, 60)
        W.note:SetText(#list > 0 and "Add or remove goals anytime from the Goal Library."
            or "Nothing to suggest right now. The Goal Library has everything.")
        W.note:Show()
        W.back:Show()
        W.back:SetScript("OnClick", function() W.Show(2) end)
        W.add:Show()
        W.UpdateAdd()
    end
end

function W.AddChosen()
    local DB = ForeverGoalTrackerDB
    local first, n = nil, 0
    for _, e in ipairs(W.list) do
        if e.on then
            if e.goal.group then
                local sel = DB.activeParts[e.goal.id] or {}
                DB.activeParts[e.goal.id] = sel
                for k in pairs(e.keys) do sel[k] = true end
            else
                DB.active[e.goal.id] = true
            end
            n = n + 1
            first = first or e.goal.id
        end
    end
    FGT.CloseWelcome(true)
    if n == 0 then return end
    FGT.ShowTab("tracker")
    FGT.SelectGoal(first)
    FGT.RefreshOverall()
    if FGT.LayoutLibrary then FGT.LayoutLibrary() end
    print(TAG .. string.format("added %d goal%s to My Goals. Good luck out there!", n, n == 1 and "" or "s"))
end

-- step: 1 (the two choices, default) or 2 (straight to the interests).
-- find: "Find your next goal" from the end of My Goals; skips goals you
-- already have and starts on step 3 with your saved interests.
-- demoPicked: demo scenes 5 and 6 open it with these interests picked.
function FGT.OpenWelcome(step, find, demoPicked)
    local DB = ForeverGoalTrackerDB
    if not DB then return end
    if DB.demoBackup and not demoPicked then
        -- demo goals carry staged ticks and favorites; adding to them would mislead
        print(TAG .. "goal suggestions are off in demo mode. Type |cffffffff/goals demo off|r first.")
        return
    end
    if not main:IsShown() then
        DB.welcomeSeen = true -- the OnShow hook below won't open it a second time
        FGT.ToggleFrame()
    end
    if FGT.CloseSettings then FGT.CloseSettings() end
    if FGT.CloseGoalMenu then FGT.CloseGoalMenu() end
    if FGT.CloseLinkCard then FGT.CloseLinkCard() end
    if FGT.CloseTargetCard then FGT.CloseTargetCard() end
    if FGT.CloseNoteCard then FGT.CloseNoteCard(true) end
    DB.welcomeSeen = true -- shown once; closing it any way counts
    W.picked = {} -- always starts with nothing picked
    for k, v in pairs(demoPicked or {}) do W.picked[k] = v end
    W.find = find and true or nil
    if find then
        -- your interests from last time; none saved yet: ask first
        for k, v in pairs(DB.interests or {}) do W.picked[k] = v end
        step = next(W.picked) and 3 or 2
    end
    W.startStep = step or 1
    W.Tween("close", nil) -- reopened mid-close
    W.closing = nil
    W.Show(step or 1)
    W.frame:Show()
    W.Grey(true)
    W.AnimateIn()
end

-- instant: no fade-out (when the window changes right after, like adding
-- goals or going to the Library, so colors aren't restored over new ones)
function FGT.CloseWelcome(instant)
    if W.frame and W.frame:IsShown() and not instant and W.Motion() ~= "off" and not W.closing then
        W.closing = true
        W.Tween("open", nil)
        W.Tween("close", 0.28, function(p)
            local q = 1 - p
            W.card:SetAlpha(q)
            if W.Motion() == "full" then W.card:SetScale(0.97 + 0.03 * q) end
            W.SetGrey(1 - W.EaseOut(p))
        end, function()
            W.closing = nil
            FGT.CloseWelcome(true)
        end)
        return
    end
    W.closing = nil
    W.Tween("open", nil)
    W.Tween("close", nil)
    if W.frame then W.frame:Hide(); W.Clouds(false) end
    W.Grey(false)
    if ForeverGoalTrackerDB and next(W.picked) then
        local keep = {}
        for k, v in pairs(W.picked) do keep[k] = v end
        ForeverGoalTrackerDB.interests = keep -- for a later "For you" sort
    end
end

-- While the wizard is up, the window behind it goes grey as well as
-- dark: images desaturate, text and border colors turn to their grey
-- (luminance) value. Everything is put back when it closes. (Gradient
-- fills can't be greyed, but the dark layer covers them.)
---@type table?
local grey = nil
local function Lum(r, g, b) return 0.30 * r + 0.59 * g + 0.11 * b end
local function Collect(frame)
    if not grey then return end
    for _, r in ipairs({ frame:GetRegions() }) do
        if r:IsObjectType("Texture") then
            if r.IsDesaturated and not r:IsDesaturated() then table.insert(grey.tex, r) end
            -- colors set in code don't desaturate: gold lines (vertex
            -- color) and gradients (remembered by ApplyV/HGradient)
            if r.fgtGdir then
                local a, b = r.fgtG1, r.fgtG2
                grey.grad[r] = { r.fgtGdir, { a[1], a[2], a[3] }, { b[1], b[2], b[3] }, r.fgtGa1, r.fgtGa2 }
            elseif r.GetVertexColor then
                local vr, vg, vb, va = r:GetVertexColor()
                if vr and not (vr == 1 and vg == 1 and vb == 1) then grey.vc[r] = { vr, vg, vb, va } end
            end
        elseif r:IsObjectType("FontString") then
            local cr, cg, cb, ca = r:GetTextColor()
            if cr then grey.fs[r] = { cr, cg, cb, ca } end
        end
    end
    if frame.GetBackdropBorderColor and frame.GetBackdrop and frame:GetBackdrop() then
        local cr, cg, cb, ca = frame:GetBackdropBorderColor()
        if cr then grey.bd[frame] = { cr, cg, cb, ca } end
    end
    for _, child in ipairs({ frame:GetChildren() }) do
        -- Both modal cards stay in color while the addon behind them greys.
        local T = FGT.noteCard
        if child ~= W.frame and child ~= T and (not T or (child ~= T.catcher and child ~= T.shadow)) then Collect(child) end
    end
end
-- amount 0 = full color, 1 = grey (and the dark layer at full strength)
function W.SetGrey(amount)
    if W.dim then W.dim:SetVertexColor(0, 0, 0, 0.72 * amount) end
    if not grey then return end
    for _, t in ipairs(grey.tex) do
        if t.SetDesaturation then t:SetDesaturation(amount) else t:SetDesaturated(amount > 0.5) end
    end
    for fs, c in pairs(grey.fs) do
        local l = Lum(c[1], c[2], c[3])
        fs:SetTextColor(c[1] + (l - c[1]) * amount, c[2] + (l - c[2]) * amount, c[3] + (l - c[3]) * amount, c[4])
    end
    for f, c in pairs(grey.bd) do
        local l = Lum(c[1], c[2], c[3])
        f:SetBackdropBorderColor(c[1] + (l - c[1]) * amount, c[2] + (l - c[2]) * amount, c[3] + (l - c[3]) * amount, c[4])
    end
    local function G(c)
        local l = Lum(c[1], c[2], c[3])
        return { c[1] + (l - c[1]) * amount, c[2] + (l - c[2]) * amount, c[3] + (l - c[3]) * amount }
    end
    for t, c in pairs(grey.vc) do
        local g = G(c)
        t:SetVertexColor(g[1], g[2], g[3], c[4])
    end
    for t, g in pairs(grey.grad) do
        if g[1] == "V" then ApplyVGradient(t, G(g[2]), G(g[3]), g[4], g[5])
        else ApplyHGradient(t, G(g[2]), G(g[3]), g[4], g[5]) end
    end
end
function W.Grey(on)
    if on and not grey then
        grey = { tex = {}, fs = {}, bd = {}, vc = {}, grad = {} }
        pcall(Collect, main)
        W.SetGrey(1)
    elseif not on and grey then
        W.SetGrey(0)
        for _, t in ipairs(grey.tex) do t:SetDesaturated(false) end
        grey = nil
    end
end

-- ------------------------------------------------------------
-- Motion. One OnUpdate drives every running tween; the Celebrations
-- setting picks how much moves: full (fades, grow and rise), subtle
-- (fades only) or off (instant).
-- ------------------------------------------------------------
function W.Motion() return FGT.Setting("celebrations") or "full" end
function W.EaseOut(p) return 1 - (1 - p) ^ 3 end
local EaseOut = W.EaseOut
local tweens = {}
local driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function(_, elapsed)
    -- Callbacks can rebuild the guide and add/cancel tweens. Iterate a
    -- snapshot so those changes cannot invalidate Lua 5.1's next key.
    local pending = {}
    for key, tw in pairs(tweens) do
        pending[#pending + 1] = { key, tw }
    end
    for _, entry in ipairs(pending) do
        local key, tw = entry[1], entry[2]
        -- A previous callback may have cancelled or replaced this entry.
        if tweens[key] == tw then
            tw.t = tw.t + elapsed
            local p = math.min(1, tw.t / tw.dur)
            if p >= 0 then tw.fn(p) end
            if p >= 1 and tweens[key] == tw then
                tweens[key] = nil
                if tw.done then tw.done() end
            end
        end
    end
    if not next(tweens) then driver:Hide() end
end)
-- W.Tween(key, seconds, fn(p), done, delay); seconds nil cancels the key
function W.Tween(key, dur, fn, done, delay)
    if not dur then tweens[key] = nil return end
    if W.Motion() == "off" then fn(1); if done then done() end return end
    tweens[key] = { t = -(delay or 0), dur = dur, fn = fn, done = done }
    fn(0)
    driver:Show()
end

-- Opening: dark layer and grey fade in, the card grows in from 95%
-- with a soft settle and fades in.
local function EaseBack(p) local u = p - 1; return 1 + 1.7 * u * u * u + 0.7 * u * u end
function W.AnimateIn()
    local full = W.Motion() == "full"
    W.Tween("open", 0.34, function(p)
        W.SetGrey(EaseOut(p))
        W.card:SetAlpha(math.min(1, p * 1.6))
        W.card:SetScale(full and (0.95 + 0.05 * EaseBack(p)) or 1)
    end, function() W.card:SetScale(1); W.card:SetAlpha(1) end)
end

-- Step content rises into place one item after another.
function W.Enter(items)
    local full = W.Motion() == "full"
    for i, f in ipairs(items) do
        local pts = {}
        for k = 1, (f:GetNumPoints() or 0) do pts[k] = { f:GetPoint(k) } end
        local rise = full
        W.Tween("enter" .. i, 0.26, function(p)
            local e = EaseOut(p)
            f:SetAlpha(e)
            if rise and #pts > 0 then
                f:ClearAllPoints()
                for _, pt in ipairs(pts) do
                    f:SetPoint(pt[1], pt[2], pt[3], pt[4] or 0, (pt[5] or 0) - 10 * (1 - e))
                end
            end
        end, nil, 0.04 * (i - 1))
    end
end

-- Escape (or any close of the window) closes the wizard for good.
main:HookScript("OnHide", function() if W.frame and W.frame:IsShown() then FGT.CloseWelcome(true) end end)

-- The release's feature version ("2.16" for 2.16.x): patches don't count.
function W.FeatureVersion()
    local getMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or rawget(_G, "GetAddOnMetadata")
    local version = getMeta and getMeta(ADDON, "Version")
    return version and version:match("^(%d+%.%d+)")
end

-- First time the window opens: the first-load welcome. After that, once
-- per feature release (2.17, not 2.16.1), welcome back for players with
-- goals (DB.welcomeBackVersion). A new player doesn't get both.
main:HookScript("OnShow", function()
    local DB = ForeverGoalTrackerDB
    if not DB or DB.demoBackup or (W.frame and W.frame:IsShown()) then return end
    local feature = W.FeatureVersion()
    if not DB.welcomeSeen then
        DB.welcomeBackVersion = feature
        FGT.OpenWelcome(1)
    elseif feature and DB.welcomeBackVersion ~= feature then
        DB.welcomeBackVersion = feature
        if #ActiveGoals() > 0 then FGT.OpenWelcome("back") end
    end
end)
end
