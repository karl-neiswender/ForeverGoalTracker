local ADDON, FGT = ...
local U = FGT.MaterialsUI
local T = FGT.titleBarUI
local C = U.colors

-- A short release ledger, newest first. Add an entry here with every
-- release (same player-facing lines as CHANGELOG.md). The newest entry's
-- version is what makes the button glow for players who haven't seen it.
-- Keep it short, and write every line in the same words
-- (reports/release-notes/style-guide.md): "Added ...", "You can now ...",
-- "Changed ... (was ...)", "Fixed ...", "Removed ...", "Renamed ...", and
-- the closing "UI improvements and bug fixes" when small tweaks went in.
-- tools/copycheck.py enforces the verbs.
FGT.WHATS_NEW = {
    { version = "2.26.0", date = "Jan 1, 2027", items = {
        "Added Linken's Sword of Mastery to the Goal Library, with every quest in Linken's chain",
        "Added sources for more than 140 items and recipes on Forever in the Gear Planner",
    } },
    { version = "2.25.1", date = "Dec 26, 2026", items = {
        "Changed Gear Planner items and sources to Forever's latest patch",
        "Added places to more than 90 item sources on Forever in the Gear Planner, so you can see where the creature is",
    } },
    { version = "2.25.0", date = "Dec 22, 2026", items = {
        "Added gear sources to ready-made sets: untick PvP, Dungeons, Questing and open world or Crafting, and the set refills with the next best item",
        "Added Raiding to level 60 ready-made sets on Forever: Hyjal Summit, the Barrow Deeps and Onyxia's Lair. Untick it for pre-raid gear",
        "Added Only my professions to ready-made sets: crafted gear comes from the professions your character has learned. Untick it for every profession",
        "Added crafted gear to many level 50 and 60 ready-made sets on Forever",
        "Changed many ready-made sets on Forever to better items, at levels 20 to 60. Sets you already added are offered them",
        "UI improvements and bug fixes",
    } },
    { version = "2.24.1", date = "Dec 21, 2026", items = {
        "Changed the level 30, 50 and 60 Protection Warrior ready-made sets to a sword or mace (was a dagger)",
        "Fixed gear sets not checking off items already worn when the set was added",
        "Fixed other characters' saved gear being cleared at logout. Each character's next login saves it again",
    } },
    { version = "2.24.0", date = "Dec 21, 2026", items = {
        "Added ready-made sets to the Gear Planner at levels 40, 50 and 60 (pre-raid) for every class and spec on Forever, on both factions",
        "Added Include rare world drops to ready-made sets: untick it for a farmable pick in place of rare epics like Nightblade",
        "Added ready-made set updates: when we improve a set you already added, the Gear Planner offers the new items",
        "Added Mana per 5 sec to the Gear Planner's stat filter and set totals",
        "Added Venomhide Ravasaur, the Horde mount from Un'Goro Crater, to the Goal Library on Forever",
        "Changed five level 20 and 30 Horde ready-made sets to rings you can get at their level (was Band of Allegiance or Sacred Band)",
        "Fixed Gear Planner stats on Forever: equip bonuses like +42 attack power showed as +1, and epic caster weapons left out their spell damage",
        "Fixed Winterspring Frostsaber showing up for Horde characters. It is now marked Alliance only",
        "UI improvements and bug fixes",
    } },
    { version = "2.23.0", date = "Dec 17, 2026", items = {
        "Added ready-made sets to the Gear Planner: level 20 and level 30 sets for every class and spec on Forever, on both factions",
        "Added a New menu to the Gear Planner: start a blank set, a ready-made set, what you're wearing, or a Wowhead import",
        "Added a Source filter to the Gear Planner: show only items from dungeons and raids, quests, crafting, vendors, PvP or the open world",
        "Added a Spec choice to gear sets. Its goal shows the spec's icon, or your class icon",
        "Added fire, frost and other single-school spell damage to the Gear Planner's stat filter and set totals",
        "Changed Import from Wowhead to keep random bonuses (\"of Arcane Wrath\") along with items and enchants",
        "Added a hint about Umbrinoth, the hidden ninth boss, to Clear the Barrow Deeps on Forever",
        "Changed Gear Planner items and sources to Forever's latest hotfixes",
        "UI improvements and bug fixes",
    } },
    { version = "2.22.1", date = "Dec 13, 2026", items = {
        "Changed the last Eluvi'tor the Dawn Waker step on Forever to the 40-player fight with Altairus that players found",
        "Changed Gear Planner items and sources to Forever's latest hotfixes",
    } },
    { version = "2.22.0", date = "Dec 11, 2026", items = {
        "Added every boss to Clear Hyjal Summit (13) and Clear the Barrow Deeps (8) on Forever, each ticked when you defeat it",
        "Added the full Taldramir, the Whispering Wood quest line on Forever, with linked items, quests, NPCs and places, and new art",
        "Added Eluvi'tor the Dawn Waker to the Goal Library on Forever",
        "Added map pins for the Hyjal Summit, Barrow Deeps and Onyxia's Lair entrances on Forever",
        "Added a Gear sets header in My Goals: click it to collapse or show your gear sets",
        "Added an arrow on goal maps that shows where you are",
        "Changed Onyxia's Lair and its attunement to confirmed in Forever",
        "Changed Gear Planner items and sources to Forever's latest hotfixes, including Hyjal Summit loot",
    } },
    { version = "2.21.1", date = "Dec 9, 2026", items = {
        "Changed random bonuses in the Gear Planner on Forever to Forever's own rolls (was Classic Era's)",
        "Changed Gear Planner items and sources to Forever's latest patch",
        "Added dungeon names and map pins to more Forever drops in the Gear Planner",
        "Changed Dungeon Set 1, Chain of the Scarlet Crusade and four rare weapons to confirmed in Forever",
        "Fixed Krol'dok Battlegear and Defias Enforcer's Garb steps that named the wrong drop or no drop",
    } },
    { version = "2.21.0", date = "Dec 3, 2026", items = {
        "Added random bonuses to the Gear Planner: pick a green item's roll and see every roll from its dice button",
        "Added where to get the recipe under crafted gear set steps: its trainer, or the vendor, drop or quest that has it",
        "Added Auction House prices from Auctionator or TradeSkillMaster to buy it links in gear set steps",
        "Added a Needs warning to gear set steps when your character lacks a profession an item needs",
        "Added Open in Gear Planner when you Right-click a gear set goal in My Goals",
        "Added Blessing of Kalimdor to the Goal Library on Forever: the cloak, ring and necklace set from three Barrens rares",
        "Fixed gear set steps that said \"a vendor\" or left out where a creature is",
        "UI improvements and bug fixes",
    } },
    { version = "2.20.1", date = "Nov 29, 2026", items = {
        "Added map pins for five Forever dungeons: The Shaper's Terrace, Blackmaw Hold, The Drowned City, The Hall of Thanes and Excavation Site: Wetlands",
        "Added dungeon and zone names to more Forever drops in the Gear Planner",
        "Fixed characters listed twice on Forever since its November 20 patch. Each character's two records, and their Gear Planner sets, are joined into one",
        "Fixed missing icons on Forever items in the Gear Planner",
        "Changed Gear Planner items and sources to Forever's latest patch",
    } },
    { version = "2.20.0", date = "Nov 23, 2026", items = {
        "Added View set: see a Gear Planner set on its character, with its racial backdrop and weather",
        "Added links to Gear Planner steps: vendors and quest givers with map pins, quests and enchants",
        "Changed Gear Planner steps to show their slot (was a step number), with each enchant under its item",
        "Changed This character to also hide other races' mounts and other classes' rows inside a goal",
        "Changed Gear Planner items and sources to Forever's latest patch",
        "UI improvements and bug fixes",
    } },
    { version = "2.19.0", date = "Nov 20, 2026", items = {
        "You can now see in chat when a Goal Library goal you aren't tracking finishes or moves forward (new setting: Library goals in chat)",
        "You can now hover a finished step to see which of your characters finished it",
        "Changed Epic Racial Mounts on Forever to follow the game's own free swift mount quests",
        "Changed Tier 2.5, Tier 3 and four Alterac Valley weapons to confirmed on Forever",
        "Added a Skyborne backdrop and a Clear all link to the Gear Planner",
        "Changed Gear Planner items and sources to Forever's latest patch",
        "UI improvements and bug fixes",
    } },
    { version = "2.18.2", date = "Nov 15, 2026", items = {
        "Added Wit's Edge, the new level 60 Mage sword, to the Goal Library on Forever",
        "Added Forever sources for more than 80 Gear Planner items",
        "Changed Gear Planner items and sources to Forever's latest patch",
        "UI improvements and bug fixes",
    } },
    { version = "2.18.1", date = "Nov 11, 2026", items = {
        "Added Forsaken Charger, the Undead Paladin epic mount, to the Goal Library on Forever",
        "Changed My Goals to start on This character (was All goals)",
        "Changed Forever characters to show their full names, without realm names",
        "Changed Hypnotic Blade, Illusionary Rod, Cruel Barb and dozens more dungeon weapons to confirmed or listed on Forever",
        "Changed Gear Planner items and sources to Forever's latest patch",
        "UI improvements and bug fixes",
    } },
    { version = "2.18.0", date = "Nov 9, 2026", items = {
        "You can now click a goal in the Goal Library to preview it, with no need to add it first",
        "Added Rotmender's Raiment, Krol'dok Battlegear, Defias Enforcer's Garb and Stormcloth Regalia to the Goal Library on Forever",
        "Added map links for Ruins of Lordaeron, Krol'dok Stronghold and Alcaz Prison on Forever",
        "Fixed Import from Wowhead for the planner's newer links",
    } },
    { version = "2.17.1", date = "Nov 7, 2026", items = {
        "Added Cozy Sleeping Bag to the Goal Library on Forever, with every quest and note linked to the map",
        "Added Coldflame Saber and Taldramir, the Whispering Wood to the Goal Library on Forever",
        "Changed Gear Planner items and sources to Forever's latest patch",
        "UI improvements and bug fixes",
    } },
    { version = "2.17.0", date = "Nov 4, 2026", items = {
        "You can now send feedback from the game with the bug icon in the title bar or /goals feedback",
        "Added Import from Wowhead to Gear Planner",
        "Added locks on steps that need a level, reputation, skill or quest you have not reached",
        "Added dozens of weapons and Exalted: Steamwheedle Cartel to the Goal Library, with more goal artwork",
        "Renamed Tips to Hints",
        "UI improvements and bug fixes",
    } },
    { version = "2.16.0", date = "Oct 24, 2026", items = {
        "Added Gear Planner: plan a gear set slot by slot on your character, with item search, filters and where each item comes from",
        "Added enchants and scopes to Gear Planner, tracked as goal steps with their materials",
        "Added a level range to each gear set, and gear set goals with your character's leveling artwork",
        "Added Library goal links in Gear Planner: legendaries and sets open or add their goal",
        "Added Start from my current gear, and hints when another character holds a piece of your set",
        "Added a character preview with racial backdrops and weather, and Z to sheathe weapons in Gear Planner",
        "UI improvements and bug fixes",
    } },
    { version = "2.15.2", date = "Oct 17, 2026", items = {
        "Added Hide completed goals to My Goals, with the choice remembered after reloads",
        "Changed New & Updated to list matching sets and mounts individually",
        "Changed item set guides to show pieces directly, with expandable requirements for Tier 3 and Tier 2.5",
        "Changed completed goal cards to use darker backgrounds and green completion markers",
        "Fixed character filtering for Buff Other Players and wrapping in narrow item set guides",
        "UI improvements and bug fixes",
    } },
    { version = "2.15.1", date = "Oct 16, 2026", items = {
        "Added clickable dungeon names with entrance pins in guides",
        "Added map links for Light's Hope Chapel, City of Dalaran and both Ahn'Qiraj raids",
        "Added Darkspear Islands reputation goals and Teebu's Blazing Longsword",
        "Added more goal artwork and corrected several background selections",
        "UI improvements and bug fixes",
    } },
    { version = "2.15.0", date = "Oct 15, 2026", items = {
        "Added a map view for goal pages, with Show on map links for steps, reputations and two raids",
        "Added the Zin'rokh and Arcanite Reaper goals",
        "Added banners, blooms, fire and sunlight for more goals",
        "Changed the faction filter to hide the other faction's goals, even ones you added",
        "Changed the Charger to an Alliance goal (was both factions)",
        "UI improvements and bug fixes",
    } },
    { version = "2.14.0", date = "Oct 14, 2026", items = {
        "Added a pop-out window for a goal's steps",
        "Added a goals list that folds to a slim icon rail",
        "Added the Partners in Crime and Summon Players goals",
        "Added blown sand, star glints and more light to goal images",
        "Removed the Large goal photos setting",
        "UI improvements and bug fixes",
    } },
    { version = "2.13.0", date = "Oct 13, 2026", items = {
        "Added light to goal images, with an Image effects setting: Full, Subtle or Off",
        "Added Ambassador banners for each race's capital city",
        "You can now Ctrl-click an armor set's icon to try on the whole set",
        "Added social goals for guildmates, trades, buffs, campfires and emotes",
        "Changed goal suggestions to follow your professions",
        "UI improvements and bug fixes",
    } },
    { version = "2.12.0", date = "Oct 12, 2026", items = {
        "Added Goal Library filters, with a Progression sort for armor sets",
        "Added armor sets and racial mounts for your class or character",
        "You can now search My Goals and show only this character's goals",
        "Added a Materials panel to each goal",
        "Added this What's new button",
        "UI improvements and bug fixes",
    } },
    { version = "2.11.1", date = "Oct 11, 2026", items = {
        "Fixed profession scanning, and artwork now follows your character's professions",
        "Added profession, reputation, dungeon, raid, mount and armor-set artwork",
        "Added artist credits beside the artwork",
        "You can now Ctrl-click mount items and color variants to preview them",
        "Added Wolfsbane for Undead Paladins in Forever",
        "Changed guide milestones and item sources to read more clearly",
    } },
    { version = "2.11.0", date = "Oct 10, 2026", items = {
        "Added Needed for hints to item tooltips",
        "You can now Ctrl-click gear in guides to preview it on your character",
        "You can now show or hide completed guide steps",
        "Added Tier 2.5 armor sets, the Stranglethorn Fishing Extravaganza and four AQ battle tank goals",
        "Added an ancient leather book behind the empty tracker",
    } },
    { version = "2.10.1", date = "Oct 9, 2026", items = {
        "Added the Violet Sorcerer's Vestments goal",
        "Added more banner images",
    } },
    { version = "2.10.0", date = "Oct 9, 2026", items = {
        "You can now add personal notes to goals",
        "Added individual armor set goals",
        "Added step locks on Classic Era",
        "Added goal banner artwork",
    } },
    { version = "2.9.0", date = "Oct 8, 2026", items = {
        "Added more links in guides and tips",
        "UI improvements and bug fixes",
    } },
}

local W = { open = false }
FGT.WhatsNew = W
local NEWEST = FGT.WHATS_NEW[1].version
local GOLD = { 0.80, 0.62, 0.16 }
local RULE = { 0.45, 0.38, 0.26 }
local BRIGHT = { 1, 0.86, 0.35 }
local REST = { 0.66, 0.55, 0.38 } -- warm bronze, from the UI's etched edges

local function DB() return ForeverGoalTrackerDB end
local function IsNew()
    local db = DB()
    return db and not db.demoBackup and db.whatsNewSeen ~= NEWEST
end

-- Mark the newest release seen. Fresh installs have nothing "new" to see.
local function Initialize()
    local db = DB()
    if db and db.whatsNewSeen == nil and FGT.firstRun then db.whatsNewSeen = NEWEST end
end

-- ------------------------------------------------------------
-- The button beside the settings gear
-- ------------------------------------------------------------
local btn = CreateFrame("Button", nil, T.bar)
W.button = btn
btn:SetHeight(22)
btn.glow = btn:CreateTexture(nil, "BACKGROUND")
btn.glow:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\glow")
btn.glow:SetBlendMode("ADD")
btn.glow:SetPoint("CENTER", 0, 0)
btn.glow:SetAlpha(0)
btn.text = U.font(btn, 12, "", unpack(REST))
btn.text:SetText("What's new")
btn.text:SetPoint("CENTER", 0, 0)
btn:SetWidth(btn.text:GetStringWidth() + 14)
btn.glow:SetSize(btn:GetWidth() + 44, 34)
btn:SetPoint("RIGHT", T.gear, "LEFT", -6, 0)

local function Paint(k) -- k: 0 at rest .. 1 fully lit
    local r = REST[1] + (BRIGHT[1] - REST[1]) * k
    local g = REST[2] + (BRIGHT[2] - REST[2]) * k
    local b = REST[3] + (BRIGHT[3] - REST[3]) * k
    if btn.hover then return end
    btn.text:SetTextColor(r, g, b)
    btn.glow:SetVertexColor(1, 0.82, 0.3)
    btn.glow:SetAlpha(0.16 * k)
end

function W.RefreshButton()
    btn:SetScript("OnUpdate", nil)
    if W.open or not IsNew() then
        btn.pulsing = false
        Paint(W.open and 1 or 0)
        if btn.hover then btn.text:SetTextColor(1, 1, 1) end
        btn.glow:SetAlpha(btn.hover and 0.07 or 0)
        return
    end
    if FGT.Setting("celebrations") == "off" then Paint(0.55); return end
    local t = 0
    btn:SetScript("OnUpdate", function(_, dt)
        t = t + dt
        Paint(0.25 + 0.4 * (0.5 - 0.5 * math.cos(t * math.pi * 2 / 2.8)))
    end)
end
-- Hovering turns the text pure white with a lighter glow, glowing or not.
local function Hover(on)
    btn.hover = on
    if on then
        btn.text:SetTextColor(1, 1, 1)
        btn.glow:SetVertexColor(1, 0.9, 0.6)
        btn.glow:SetAlpha(0.07)
    elseif IsNew() and not W.open then
        -- the pulse driver repaints on its next frame (or Paint below)
        if FGT.Setting("celebrations") == "off" then Paint(0.55) end
    else
        Paint(W.open and 1 or 0)
        btn.glow:SetAlpha(0)
    end
end
btn:SetScript("OnEnter", function() Hover(true) end)
btn:SetScript("OnLeave", function() Hover(false) end)

-- ------------------------------------------------------------
-- The ledger window
-- ------------------------------------------------------------
local WIDTH = 360
local pop = CreateFrame("Frame", "ForeverGoalTrackerWhatsNew", U.main, "BackdropTemplate")
W.frame = pop
pop:SetFrameStrata("DIALOG")
pop:SetFrameLevel(U.main:GetFrameLevel() + 80)
pop:SetWidth(WIDTH)
pop:EnableMouse(true)
U.etch(pop, U.styles.panel, 12)
FGT.AddGrime(pop, 0.18, 12, 0.61, 0, 140)
pop.shadow = FGT.AddDropShadow(pop, 40, 0.3, 12, 12) -- faint and soft, sitting a little low
pop.shadow:Hide()
pop:Hide()
tinsert(UISpecialFrames, "ForeverGoalTrackerWhatsNew")

local catcher = CreateFrame("Frame", nil, U.main)
catcher:SetAllPoints(U.main)
catcher:SetFrameStrata("DIALOG")
catcher:SetFrameLevel(pop:GetFrameLevel() - 1)
catcher:EnableMouse(true)
catcher:Hide()
catcher:SetScript("OnMouseDown", function() W.Close() end)

local title = U.title(pop, 13)
title:SetPoint("TOPLEFT", 16, -17)
title:SetText("What's new")

local close = CreateFrame("Button", nil, pop)
close:SetSize(22, 22)
close:SetPoint("TOPRIGHT", -8, -10)
close:SetScript("OnClick", function() W.Close() end)
FGT.IconButton(close, "close", 13)

local scroll = U.scroll(pop)
scroll.scroll:SetPoint("TOPLEFT", pop, "TOPLEFT", 14, -46)
scroll.scroll:SetPoint("BOTTOMRIGHT", pop, "BOTTOMRIGHT", -22, 12)
scroll:Finalize()
scroll.trackHit:ClearAllPoints()
scroll.trackHit:SetPoint("TOP", scroll.scroll, "TOPRIGHT", 9, 0)
scroll.trackHit:SetPoint("BOTTOM", scroll.scroll, "BOTTOMRIGHT", 9, 0)

local blocks = {}
local function Block(i)
    local b = blocks[i]
    if b then return b end
    b = CreateFrame("Frame", nil, scroll.content)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    b.bg:SetAllPoints()
    b.version = U.font(b, 13, "", unpack(C.TITLE or C.TEXT))
    b.version:SetPoint("TOPLEFT", 10, -9)
    b.date = U.font(b, 10, "", unpack(C.SUBTEXT))
    b.date:SetPoint("TOPRIGHT", -10, -11)
    -- the glow breathes behind a dot that never changes size
    b.halo = b:CreateTexture(nil, "ARTWORK")
    b.halo:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\glow")
    b.halo:SetBlendMode("ADD")
    b.halo:SetVertexColor(1, 0.82, 0.3)
    b.halo:SetSize(22, 22)
    b.halo:SetAlpha(0.015)
    b.dot = b:CreateTexture(nil, "OVERLAY")
    b.dot:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\dot")
    b.dot:SetVertexColor(1, 0.82, 0.3)
    b.dot:SetSize(14, 14)
    b.dot:SetPoint("LEFT", b.version, "RIGHT", 5, 0)
    b.halo:SetPoint("CENTER", b.dot, "CENTER", 0, 0)
    b.new = U.font(b, 9, "", unpack(BRIGHT))
    b.new:SetText("NEW")
    b.new:SetPoint("LEFT", b.dot, "RIGHT", 1, 0)
    b.lines = {}
    -- a faint rule under the block, fading out toward both ends
    b.ruleL = b:CreateTexture(nil, "ARTWORK"); b.ruleR = b:CreateTexture(nil, "ARTWORK")
    for _, t in ipairs({ b.ruleL, b.ruleR }) do t:SetTexture("Interface\\Buttons\\WHITE8X8"); t:SetHeight(1) end
    b.ruleL:SetPoint("BOTTOMLEFT", 8, -5); b.ruleL:SetPoint("BOTTOMRIGHT", b, "BOTTOM", 0, -5)
    b.ruleR:SetPoint("BOTTOMLEFT", b, "BOTTOM", 0, -5); b.ruleR:SetPoint("BOTTOMRIGHT", -8, -5)
    U.gradient(b.ruleL, RULE, RULE, 0, 0.5); U.gradient(b.ruleR, RULE, RULE, 0.5, 0)
    blocks[i] = b
    return b
end

function W.Layout(prevSeen)
    local width = WIDTH - 14 - 22
    scroll.content:SetWidth(width)
    local seenAt = #FGT.WHATS_NEW + 1
    if prevSeen then
        for i, entry in ipairs(FGT.WHATS_NEW) do
            if entry.version == prevSeen then seenAt = i break end
        end
    end
    local y = 2
    for i, entry in ipairs(FGT.WHATS_NEW) do
        local b = Block(i)
        local isNew = i < seenAt
        b:SetWidth(width)
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", 0, -y)
        b.version:SetText(entry.version)
        b.date:SetText(entry.date)
        b.new:SetShown(isNew); b.dot:SetShown(isNew); b.halo:SetShown(isNew)
        local h = 34
        for li, text in ipairs(entry.items) do
            local line = b.lines[li]
            if not line then
                line = { dot = U.font(b, 11, "", unpack(GOLD)), text = U.font(b, 11, "", unpack(C.TEXT)) }
                line.dot:SetText("•")
                line.text:SetJustifyH("LEFT")
                b.lines[li] = line
            end
            line.dot:ClearAllPoints(); line.dot:SetPoint("TOPLEFT", 12, -h)
            line.text:ClearAllPoints(); line.text:SetPoint("TOPLEFT", 26, -h)
            line.text:SetWidth(width - 26 - 12)
            line.text:SetText(text)
            line.dot:Show(); line.text:Show()
            h = h + math.max(14, line.text:GetStringHeight()) + 5
        end
        for li = #entry.items + 1, #b.lines do b.lines[li].dot:Hide(); b.lines[li].text:Hide() end
        h = h + 8
        b:SetHeight(h)
        -- New releases sit on a soft gold wash; older ones stay plain.
        if isNew then
            U.gradient(b.bg, GOLD, GOLD, 0.22, 0.02)
            b.bg:Show()
        else
            b.bg:Hide()
        end
        b.version:SetTextColor(unpack(isNew and BRIGHT or C.INK2))
        -- the rule sits right on the gold wash's bottom edge; plain blocks center it in the gap
        local drop = isNew and 0 or -5
        b.ruleL:ClearAllPoints(); b.ruleL:SetPoint("BOTTOMLEFT", 8, drop); b.ruleL:SetPoint("BOTTOMRIGHT", b, "BOTTOM", 0, drop)
        b.ruleR:ClearAllPoints(); b.ruleR:SetPoint("BOTTOMLEFT", b, "BOTTOM", 0, drop); b.ruleR:SetPoint("BOTTOMRIGHT", -8, drop)
        b.ruleL:SetShown(i < #FGT.WHATS_NEW); b.ruleR:SetShown(i < #FGT.WHATS_NEW)
        b:Show()
        y = y + h + 10
    end
    for i = #FGT.WHATS_NEW + 1, #blocks do blocks[i]:Hide() end
    scroll.content:SetHeight(y)
    scroll.scroll:SetVerticalScroll(0)
    scroll:Update()
end

-- Open/close with a short fade and rise (fades only when motion is reduced).
local pulser = CreateFrame("Frame", nil, pop)
local function StartPulse()
    pulser:SetScript("OnUpdate", nil)
    if FGT.Setting("celebrations") == "off" then
        for _, b in ipairs(blocks) do b.halo:SetAlpha(0.02) end
        return
    end
    local t = 0
    pulser:SetScript("OnUpdate", function(_, dt)
        t = t + dt
        -- a slow breath: the cosine wave eased once more (smootherstep),
        -- so it lingers softly at the top and bottom before turning
        local k = 0.5 - 0.5 * math.cos(t * math.pi * 2 / 4.6)
        k = k * k * k * (k * (k * 6 - 15) + 10)
        for _, b in ipairs(blocks) do
            if b.dot:IsShown() then b.halo:SetAlpha(0.008 + 0.032 * k) end
        end
    end)
end
local driver = CreateFrame("Frame", nil, pop)
local function Place(rise)
    pop:ClearAllPoints()
    pop:SetPoint("TOPRIGHT", btn, "BOTTOMRIGHT", 14, -6 + rise)
end
local function Sized()
    local room = U.main:GetHeight() - 90
    pop:SetHeight(math.max(160, math.min(440, room)))
end

function W.Open()
    if W.open then return end
    local db = DB()
    if not db then return end
    FGT.CloseNoteCard(true)
    Sized()
    local prev = db.whatsNewSeen
    db.whatsNewSeen = NEWEST
    W.open = true
    W.RefreshButton()
    W.Layout(prev)
    StartPulse()
    catcher:Show(); pop:Show(); pop.shadow:Show()
    local mode = FGT.Setting("celebrations")
    if mode == "off" then Place(0); pop:SetAlpha(1); pop.shadow:SetAlpha(1); return end
    local t = 0
    Place(-6); pop:SetAlpha(0); pop.shadow:SetAlpha(0)
    driver:SetScript("OnUpdate", function(_, dt)
        t = t + dt
        local p = math.min(1, t / 0.2)
        local e = 1 - (1 - p) ^ 3
        pop:SetAlpha(e); pop.shadow:SetAlpha(e)
        Place(mode == "full" and -6 * (1 - e) or 0)
        if p >= 1 then driver:SetScript("OnUpdate", nil) end
    end)
end

function W.Close()
    if not W.open and not pop:IsShown() then return end
    driver:SetScript("OnUpdate", nil); pulser:SetScript("OnUpdate", nil)
    W.open = false
    pop:Hide(); pop.shadow:Hide(); catcher:Hide()
    W.RefreshButton()
end

btn:SetScript("OnClick", function()
    if W.open then W.Close() else W.Open() end
end)
pop:SetScript("OnHide", function() if W.open then W.Close() end end)
U.main:HookScript("OnHide", function() W.Close() end)
U.main:HookScript("OnShow", function() Initialize(); W.RefreshButton() end)

-- /goals whatsnew [reset]
function W.Command(arg)
    if arg == "reset" then
        if DB() then DB().whatsNewSeen = nil end
        W.Close(); W.RefreshButton()
        print("|cffffd75eForever Goal Tracker:|r What's new will glow again.")
        return
    end
    if not U.main:IsShown() then FGT.ToggleFrame() end
    W.Open()
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function() Initialize(); W.RefreshButton() end)
W.RefreshButton()
