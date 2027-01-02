local ADDON, FGT = ...

-- ============================================================
-- Goal Library
-- ============================================================
-- Extra goals you can add from the Library tab. They join the 11
-- goals in Data.lua (which start out active) in one shared catalog;
-- only goals you've added show on the tracker and count toward the
-- overall bar.
--
-- Rule cheat-sheet (any one condition met on any character counts):
--   rep = { faction = id, standing = 5..8 }   5 Friendly .. 8 Exalted
--   item = id | { ids }, count = n            summed across characters
--   quest = id | { ids }                      turned in on any character
--   questTaken = id | { ids }                 picked up (in the log) or turned in
--   skill = { name = "Fishing", rank = 300 }
--   boss = "Ragnaros"                         a kill seen while the addon runs
--   owned / ownedPattern = names              bags, gear or mount collection
--   money = copper, level = n
--   guild = true                              any character has been in a guild
--   friends = n                               friends on a character's friends list
--   stat = { id = n, value = n, what = text } a Statistics window counter (Forever; goal needs = "stats")
--
-- Goal field for suggestions (the wizard and Find your next goal):
--   suggestSkill = { name = "Fishing", rank = 225 }   only offered to a character
--       whose skill is at least that rank; the Library still lists it for anyone,
--       so such a goal opens with a "Learn it" step.

FGT.categoryColors["Social"]     = { 1.00, 0.56, 0.69 } -- rose #ff8fb0
FGT.categoryColors["Reputation"] = { 0.40, 0.85, 0.55 }
FGT.categoryColors["Raid"]       = { 0.95, 0.40, 0.30 }
FGT.categoryColors["Profession"] = { 0.85, 0.70, 0.45 }
FGT.categoryColors["PvP"]        = { 0.55, 0.65, 1.00 }
FGT.categoryColors["Attunement"] = { 0.45, 0.82, 0.86 }

local STANDINGS = { [5] = "Friendly", [6] = "Honored", [7] = "Revered", [8] = "Exalted" }

-- Friendly -> Exalted, each standing auto-ticked from your reputation.
-- How to earn the reputation goes in the goal's tips.
local function RepSteps(factionId)
    local steps = {}
    for st = 5, 8 do
        table.insert(steps, { text = "Reach " .. STANDINGS[st] .. ".", auto = { rep = { faction = factionId, standing = st } } })
    end
    return steps
end

-- One Exalted step per Steamwheedle Cartel town, each ticked from that town's own reputation.
-- Powderfuse only exists on Forever (Wowhead Forever faction 2827), so that step is added there only.
local function CartelSteps()
    local steps = {}
    for _, town in ipairs({ { "Booty Bay", 21 }, { "Ratchet", 470 }, { "Gadgetzan", 369 }, { "Everlook", 577 } }) do
        table.insert(steps, { text = "Reach Exalted with " .. town[1] .. ".", auto = { rep = { faction = town[2], standing = 8 } } })
    end
    if (select(4, GetBuildInfo()) or 0) >= 16000 then
        table.insert(steps, { text = "Reach Exalted with Powderfuse.", auto = { rep = { faction = 2827, standing = 8 } } })
    end
    return steps
end

-- One step per boss, each auto-ticked when the kill is seen. Optional
-- suffix lines (a last boss with its own rule) follow the bosses.
local function BossSteps(prefix, bosses, suffix)
    local steps = {}
    for _, line in ipairs(prefix) do table.insert(steps, line) end
    for _, b in ipairs(bosses) do
        -- a boss can be a list of name variants; the first is shown
        local label = type(b) == "table" and b[1] or b
        table.insert(steps, { text = "Defeat " .. label .. ".", auto = { boss = b } })
    end
    for _, line in ipairs(suffix or {}) do table.insert(steps, line) end
    return steps
end

local SKILL_ICONS = {
    ["Alchemy"] = "trade_alchemy",
    ["Blacksmithing"] = "trade_blacksmithing",
    ["Enchanting"] = "trade_engraving",
    ["Engineering"] = "trade_engineering",
    ["Herbalism"] = "trade_herbalism",
    ["Leatherworking"] = "trade_leatherworking",
    ["Mining"] = "trade_mining",
    ["Skinning"] = "inv_misc_pelt_wolf_01",
    ["Tailoring"] = "trade_tailoring",
    ["Fishing"] = "trade_fishing",
    ["Cooking"] = "inv_misc_food_15",
    ["First Aid"] = "spell_holy_sealofsacrifice",
}

local function SkillStep(name, rank)
    return { text = "Reach " .. name .. " " .. rank .. ".", icon = SKILL_ICONS[name],
             auto = { skill = { name = name, rank = rank } } }
end

local library = {

    -- ---------------- Reputation ----------------
    {
        id = "rep_timbermaw", library = true, forever = "confirmed",
        icon = { "achievement_reputation_timbermaw", "inv_misc_monsterclaw_04" },
        name = "Exalted: Timbermaw Hold",
        short = "Timbermaw Hold",
        category = "Reputation", difficulty = "Hard",
        timeEstimate = "2-4 Weeks",
        note = "The furbolgs of Felwood and Winterspring. Rewards include safe passage through the Timbermaw tunnels and Leatherworking patterns.",
        steps = RepSteps(576),
        tips = {
            "Kill Deadwood furbolgs in Felwood and Winterfall furbolgs in Winterspring for reputation.",
            "Turn in {item:21377:Deadwood Headdress Feathers} and {item:21383:Winterfall Spirit Beads} in batches of 5 at Timbermaw Hold.",
        },
    },
    {
        id = "rep_thorium", library = true, forever = "confirmed",
        icon = { "achievement_reputation_thoriumbrotherhood", "trade_blacksmithing" },
        name = "Exalted: Thorium Brotherhood",
        short = "Thorium Brotherhood",
        category = "Reputation", difficulty = "Very Hard",
        timeEstimate = "3+ Months",
        note = "Unlock epic recipes and fire resistance gear from Lokhtos Darkbargainer.",
        steps = RepSteps(59),
        tips = {
            "Turn in {item:11370:Dark Iron Ore} and {item:18942:Fiery Flux} to Lokhtos Darkbargainer (Grim Guzzler, Blackrock Depths) early on.",
            "From Honored on, turn in {map:mc:Molten Core} materials such as {item:17011:Lava Cores} and {item:17010:Fiery Cores}.",
        },
    },
    {
        id = "rep_argentdawn", library = true, forever = "confirmed",
        icon = { "achievement_reputation_argentcrusader", "spell_holy_holybolt" },
        name = "Exalted: Argent Dawn",
        short = "Argent Dawn",
        category = "Reputation", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "Honored opens the Naxxramas attunement; Exalted unlocks the best Argent Dawn shoulder enchants.",
        steps = RepSteps(529),
        tips = {
            "Wear an {item:12846:Argent Dawn Commission} while killing undead in the Plaguelands, Stratholme and Scholomance.",
            "Turn in Scourgestones at Light's Hope Chapel or Chillwind Camp.",
        },
    },
    {
        id = "rep_cenarion", library = true, forever = "confirmed",
        icon = { "ability_racial_ultravision", "inv_misc_herb_01" },
        name = "Exalted: Cenarion Circle",
        short = "Cenarion Circle",
        category = "Reputation", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "Earn reputation through Silithus quests, Twilight cultist turn-ins and Ruins of Ahn'Qiraj.",
        steps = RepSteps(609),
        tips = {
            "Do the Silithus quests at Cenarion Hold.",
            "Turn in {item:20404:Encrypted Twilight Texts} and clear Ruins of Ahn'Qiraj.",
        },
    },
    {
        id = "rep_zandalar", library = true, forever = "confirmed",
        icon = { "achievement_reputation_zandalar", "inv_misc_coin_01" },
        name = "Exalted: Zandalar Tribe",
        short = "Zandalar Tribe",
        category = "Reputation", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "Earned in Zul'Gurub. Unlocks the class-specific Zandalar armor sets and head/leg enchants.",
        steps = RepSteps(270),
        tips = {
            "Clear Zul'Gurub; every kill in the raid gives Zandalar reputation.",
            "Turn in sets of ZG coins and bijous at Yojamba Isle.",
        },
    },
    {
        id = "rep_hydraxian", library = true, forever = "confirmed",
        icon = { "spell_frost_summonwaterelemental", "inv_misc_gem_pearl_04" },
        name = "Exalted: Hydraxian Waterlords",
        short = "Hydraxians",
        category = "Reputation", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "Needed to douse Molten Core's runes without Aqual Quintessence; Revered gives the Eternal Quintessence.",
        steps = RepSteps(749),
        tips = {
            "Complete quests from Duke Hydraxis on his island east of Azshara.",
            "Kill {map:mc:Molten Core} trash and bosses; each kill adds reputation.",
        },
    },
    {
        id = "rep_nozdormu", library = true, forever = "confirmed",
        icon = { "achievement_reputation_nozdormu", "inv_misc_head_dragon_bronze", "inv_misc_head_dragon_01" },
        name = "Exalted: Brood of Nozdormu",
        short = "Brood of Nozdormu",
        category = "Reputation", difficulty = "Extreme",
        timeEstimate = "3+ Months",
        note = "Starts at Hated. Anachronos's rings improve as your reputation rises.",
        steps = RepSteps(910),
        tips = {
            "Complete 'The Charge of the Dragonflights' line to obtain your Signet Ring.",
            "Clear Temple of Ahn'Qiraj; kills and {item:21230:Ancient Qiraji Artifacts} raise reputation.",
        },
    },
    {
        id = "rep_steamwheedle", library = true, forever = "updated",
        icon = { "inv_misc_coin_02", "inv_misc_coin_01" },
        name = "Exalted: Steamwheedle Cartel",
        short = "Steamwheedle Cartel",
        category = "Reputation", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "The goblin trading towns keep their own reputation each: Booty Bay, Ratchet, Gadgetzan and Everlook. Each town is one step and fills from that town's standing.",
        foreverNote = "Forever adds a fifth town, Powderfuse, with its own step.",
        steps = CartelSteps(),
        tips = {
            "Each town tracks its own reputation bar.",
            "Quests and kills near each town raise that town's reputation.",
        },
    },
    {
        id = "rep_ambassador_ally", library = true, faction = "Alliance", forever = "confirmed",
        icon = { "spell_arcane_teleportstormwind", "inv_bannerpvp_02" },
        name = "Ambassador: Alliance Capitals",
        short = "Alliance Ambassador",
        category = "Reputation", difficulty = "Very Hard",
        timeEstimate = "3+ Months",
        note = "Exalted with all four Alliance capitals. Use quests and cloth turn-ins to raise reputation.",
        steps = {
            { text = "Reach Exalted with Stormwind.", icon = "spell_arcane_teleportstormwind", auto = { rep = { faction = 72, standing = 8 }, forFaction = "Alliance" } },
            { text = "Reach Exalted with Ironforge.", icon = "spell_arcane_teleportironforge", auto = { rep = { faction = 47, standing = 8 }, forFaction = "Alliance" } },
            { text = "Reach Exalted with Darnassus.", icon = "spell_arcane_teleportdarnassus", auto = { rep = { faction = 69, standing = 8 }, forFaction = "Alliance" } },
            { text = "Reach Exalted with Gnomeregan Exiles.", icon = "inv_misc_gear_01", auto = { rep = { faction = 54, standing = 8 }, forFaction = "Alliance" } },
        },
        tips = {
            "Repeat cloth turn-ins at each city's quartermaster: {cloth_stormwind:Stormwind}, {cloth_ironforge:Ironforge}, {cloth_darnassus:Darnassus} and {cloth_gnomeregan:Gnomeregan Exiles}.",
        },
    },
    {
        id = "rep_ambassador_horde", library = true, faction = "Horde", forever = "confirmed",
        icon = { "spell_arcane_teleportorgrimmar", "inv_bannerpvp_01" },
        name = "Ambassador: Horde Capitals",
        short = "Horde Ambassador",
        category = "Reputation", difficulty = "Very Hard",
        timeEstimate = "3+ Months",
        note = "Exalted with all four Horde capitals. Use quests and cloth turn-ins to raise reputation.",
        steps = {
            { text = "Reach Exalted with Orgrimmar.", icon = "spell_arcane_teleportorgrimmar", auto = { rep = { faction = 76, standing = 8 }, forFaction = "Horde" } },
            { text = "Reach Exalted with Thunder Bluff.", icon = "spell_arcane_teleportthunderbluff", auto = { rep = { faction = 81, standing = 8 }, forFaction = "Horde" } },
            { text = "Reach Exalted with Undercity.", icon = "spell_arcane_teleportundercity", auto = { rep = { faction = 68, standing = 8 }, forFaction = "Horde" } },
            { text = "Reach Exalted with the Darkspear Trolls.", icon = "inv_misc_head_troll_01", auto = { rep = { faction = 530, standing = 8 }, forFaction = "Horde" } },
        },
        tips = {
            "Repeat cloth turn-ins at each city's quartermaster: {cloth_orgrimmar:Orgrimmar}, {cloth_thunderbluff:Thunder Bluff}, {cloth_undercity:Undercity} and {cloth_darkspear:Darkspear Trolls}.",
        },
    },

    -- ---------------- Mounts ----------------
    {
        id = "mount_deathcharger", library = true,
        icon = "ability_mount_undeadhorse",
        name = "Deathcharger's Reins",
        short = "Deathcharger",
        category = "Mount", difficulty = "Extreme",
        timeEstimate = "3+ Months",
        note = "Rare mount from Baron Rivendare on Stratholme's undead side.",
        steps = { -- (v2.3.1: the "get a group" step moved to tips; see stepsFix231 in Core.lua)
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Deathcharger's Reins from Baron Rivendare in Stratholme.", auto = { item = 13335, owned = { "Deathcharger" } } },
        },
        completeWith = { item = 13335, owned = { "Deathcharger" } },
        tips = {
            "Reach Stratholme's undead side through the service entrance with the {key_strat:Key to the City}.",
            "Bring a group, or solo with strong gear. Expect many runs.",
        },
    },
    {
        id = "mount_raptor", library = true,
        icon = "ability_mount_raptor",
        name = "Swift Razzashi Raptor",
        short = "Razzashi Raptor",
        category = "Mount", difficulty = "Very Hard",
        timeEstimate = "1-2 Months",
        note = "Rare drop from Bloodlord Mandokir in Zul'Gurub.",
        steps = { -- (v2.3.1: "Join a raid" moved to tips; see stepsFix231 in Core.lua)
            { text = "Loot the Swift Razzashi Raptor from Bloodlord Mandokir in Zul'Gurub.", auto = { item = 19872, owned = { "Swift Razzashi Raptor" } } },
        },
        completeWith = { item = 19872, owned = { "Swift Razzashi Raptor" } },
        tips = {
            "Bring a 20-player raid to Zul'Gurub.",
        },
    },
    {
        id = "mount_tiger", library = true,
        icon = "ability_mount_jungletiger",
        name = "Swift Zulian Tiger",
        short = "Zulian Tiger",
        category = "Mount", difficulty = "Very Hard",
        timeEstimate = "1-2 Months",
        note = "Rare drop from High Priest Thekal in Zul'Gurub.",
        steps = { -- (v2.3.1: "Join a raid" moved to tips; see stepsFix231 in Core.lua)
            { text = "Loot the Swift Zulian Tiger from High Priest Thekal in Zul'Gurub.", auto = { item = 19902, owned = { "Swift Zulian Tiger" } } },
        },
        completeWith = { item = 19902, owned = { "Swift Zulian Tiger" } },
        tips = {
            "Bring a 20-player raid to Zul'Gurub.",
        },
    },
    {
        id = "mount_qiraji", library = true,
        icon = "inv_misc_qirajicrystal_05",
        name = "Black Qiraji Resonating Crystal",
        short = "Black Qiraji",
        category = "Mount", difficulty = "Extreme",
        timeEstimate = "Varies",
        note = "Scarab Lord mount from the opening of Ahn'Qiraj. Availability in Forever is unconfirmed.",
        steps = {
            "Complete the Scepter of the Shifting Sands quest chain.",
            "Ring the Scarab Gong in Silithus to open Ahn'Qiraj.",
            { text = "Obtain the Black Qiraji Resonating Crystal.", auto = { item = 21176, owned = { "Black Qiraji" } } },
        },
        completeWith = { item = 21176, owned = { "Black Qiraji" } },
        tips = {
            "Finish your realm's Ahn'Qiraj war effort before ringing the gong. Forever's event rules are unconfirmed.",
        },
    },
    {
        id = "mount_dreadsteed", library = true,
        icon = "ability_mount_dreadsteed",
        name = "Dreadsteed (Warlock Epic Mount)",
        short = "Dreadsteed",
        category = "Mount", difficulty = "Very Hard",
        timeEstimate = "2-4 Weeks",
        note = "Warlock epic mount from a level 60 quest chain ending in Dire Maul.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Complete 'Mor'zul Bloodbringer' from a demon trainer in a capital city.", auto = { quest = 7562 } },
            { text = "Complete 'Rage of Blood'.", auto = { quest = 7563 } },
            { text = "Complete 'Wildeyes'.", auto = { quest = 7564 } },
            { text = "Complete 'Lord Banehollow' from Gorzeeki Wildeyes.", auto = { quest = 7623 }, mapZoom = 199 },
            { text = "Complete 'Ulathek the Traitor' for Lord Banehollow in Jaedenar, Felwood.", auto = { quest = 7624 } },
            { text = "Complete 'Xorothian Stardust' for Gorzeeki Wildeyes.", auto = { quest = 7625 }, mapZoom = 199 },
            { text = "Complete 'Imp Delivery'.", auto = { quest = 7629 } },
            { text = "Complete 'Bell of Dethmoora' for Gorzeeki Wildeyes.", auto = { quest = 7626 }, mapZoom = 199 },
            { text = "Complete 'Wheel of the Black March' for Gorzeeki Wildeyes.", auto = { quest = 7627 }, mapZoom = 199 },
            { text = "Complete 'Doomsday Candle' for Gorzeeki Wildeyes.", auto = { quest = 7628 }, mapZoom = 199 },
            { text = "Complete 'Arcanite'.", auto = { quest = 7630 } },
            { text = "Defeat the Xorothian Dreadsteed in Dire Maul ('Dreadsteed of Xoroth').", auto = { quest = 7631 } },
        },
        completeWith = { quest = 7631 },
        tips = {
            "Start with a demon trainer: Spackle Thornberry (Stormwind), Jubahl Corpseseeker (Ironforge), Martha Strain (Undercity) or Kurgul (Orgrimmar).",
            "Bring a group for the Dire Maul ritual.",
        },
    },
    {
        id = "mount_charger", library = true, faction = "Alliance", -- (Forever's Undead Paladins have their own way to a mount)
        icon = "ability_mount_charger",
        name = "Charger (Paladin Epic Mount)",
        short = "Charger",
        category = "Mount", difficulty = "Very Hard",
        timeEstimate = "2-4 Weeks",
        note = "Paladin epic mount from Lord Grayson Shadowbreaker's level 60 quest chain ending in Scholomance.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Complete 'Lord Grayson Shadowbreaker' from Duthorian Rall.", auto = { quest = 7638 }, mapZoom = 20 },
            { text = "Complete 'Emphasis on Sacrifice'.", auto = { quest = 7637 } },
            { text = "Complete 'To Show Due Judgment'.", auto = { quest = 7639 } },
            { text = "Complete 'Exorcising Terrordale'.", auto = { quest = 7640 } },
            { text = "Complete 'The Work of Grimand Elmore'.", auto = { quest = 7641 } },
            { text = "Complete 'Collection of Goods'.", auto = { quest = 7642 } },
            { text = "Complete 'Ancient Equine Spirit'.", auto = { quest = 7643 } },
            { text = "Complete 'Blessed Arcanite Barding'.", auto = { quest = 7644 } },
            { text = "Complete 'Manna-Enriched Horse Feed'.", auto = { quest = 7645 } },
            { text = "Complete 'The Divination Scryer'.", auto = { quest = 7646 } },
            { text = "Complete 'Judgment and Redemption' in {key_scholo:Scholomance} to earn the Charger.", auto = { quest = 7647 } },
        },
        completeWith = { quest = 7647 },
    },
    {
        -- Forsaken Charger: Wowhead Forever, 2026-11-11. Quests 97174 to 97179 are listed (series: A Worthy
        -- Endeavor, Due Sacrifice, Acts of Mercy, Exorcising Terrordale; then Ott of Tarren Mill, Collection of
        -- Goods); 97180 to 97187 return nothing yet, so the rest of the chain is not revealed. The mount is spell
        -- 1296534 "Summon Forsaken Charger" (requires level 60, mount 3001). When the missing quests appear,
        -- insert them before the last step and remap saved progress (steps are saved by position).
        id = "mount_forsaken_charger", library = true, forever = "new", needs = "forever",
        faction = "Horde", classOnly = "PALADIN",
        icon = "ability_mount_charger",
        name = "Forsaken Charger",
        short = "Forsaken Charger",
        category = "Mount", difficulty = "Very Hard",
        timeEstimate = "2-4 Weeks",
        note = "Undead Paladin epic mount from Danitha Morr's level 60 quest chain at Bandarion Keep.",
        foreverNote = "A new epic mount for Undead Paladins. The last part of the chain is not revealed yet.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Complete 'A Worthy Endeavor' by speaking with Danitha Morr at Bandarion Keep.", auto = { quest = 97174 } },
            { text = "Complete 'Due Sacrifice': donate 150 gold to High Priest Zayus in Orgrimmar for his censer.", auto = { quest = 97175 } },
            { text = "Complete 'Acts of Mercy' by bringing the censer back to Danitha Morr.", auto = { quest = 97177 } },
            { text = "Complete 'Exorcising Terrordale': free 25 Terrordale Spirits in the Eastern Plaguelands.", auto = { quest = 97176 } },
            { text = "Complete 'Ott of Tarren Mill' by speaking with Ott in Hillsbrad Foothills.", auto = { quest = 97178 } },
            { text = "Gather 40 {item:14047:Runecloth}.", auto = { item = 14047, count = 40, quest = 97179 } },
            { text = "Gather 6 {item:12360:Arcanite Bar}.", auto = { item = 12360, count = 6, quest = 97179 } },
            { text = "Gather 10 {item:8836:Arthas' Tears}.", auto = { item = 8836, count = 10, quest = 97179 } },
            { text = "Gather 5 {item:13180:Stratholme Holy Water}.", auto = { item = 13180, count = 5, quest = 97179 } },
            { text = "Complete 'Collection of Goods': bring the materials and 150 gold to Ott.", auto = { quest = 97179 } },
            { text = "Finish Danitha Morr's chain and learn Summon Forsaken Charger.", auto = { owned = { "Forsaken Charger" } } },
        },
        completeWith = { owned = { "Forsaken Charger" } },
        tips = {
            "Bring 300 gold: 150 for the censer and 150 for Ott's work on the barding.",
            "The quests after 'Collection of Goods' are Unconfirmed. This goal will add them when they are revealed.",
        },
    },

    {
        -- Venomhide Ravasaur, the Horde's counterpart to the Winterspring Frostsaber (2026-12-17). From Forever's
        -- client tables: item 46102 (Horde races, level 60, requires spell 10861 Raptor Riding, paired with item
        -- 13086) and faction 630. Quests from player guides (pcgames.de, 2026-12-03). The guides disagree on the
        -- Honored quest's name (Stomping Giants or Rampaging Giants) and the price, so neither is stated.
        id = "mount_venomhide", library = true, forever = "new", needs = "forever",
        faction = "Horde",
        icon = "ability_mount_raptor",
        name = "Venomhide Ravasaur",
        short = "Venomhide",
        category = "Mount", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "Horde-only mount from the Ravasaur Trainers in Un'Goro Crater. Non-Trolls also need Darkspear Trolls Exalted to learn Raptor Riding.",
        foreverNote = "The Horde's own version of the Winterspring Frostsaber. The price is Unconfirmed.",
        steps = {
            { text = "Reach level 58.", auto = { level = 58 } },
            { text = "Reach 1500/3000 Neutral with the Ravasaur Trainers.", auto = { rep = { faction = 630, standing = 4, value = 1500 } } },
            { text = "Reach Friendly with the Ravasaur Trainers.", auto = { rep = { faction = 630, standing = 5 } } },
            { text = "Reach Honored with the Ravasaur Trainers.", auto = { rep = { faction = 630, standing = 6 } } },
            { text = "Reach Exalted with the Ravasaur Trainers.", auto = { rep = { faction = 630, standing = 8 } } },
            { text = "Reach Exalted with the Darkspear Trolls (Trolls skip this).", auto = { rep = { faction = 530, standing = 8 } },
              skipIfRace = "Troll" }, -- hidden while you play a Troll (FGT.PieceSkipped)
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Get the {item:46102:Whistle of the Venomhide Ravasaur} from {npc:11701:Mor'vek}.", auto = { item = 46102, owned = { "Venomhide Ravasaur" } } },
        },
        completeWith = { item = 46102, owned = { "Venomhide Ravasaur" } },
        tips = {
            "Start with 'Ravasaur Provisions' from {npc:11701:Mor'vek}: 5 Dimetrodon Meat and 5 Pterrordax Meat, both from Un'Goro Crater. It is repeatable.",
            "Mor'vek adds 'Silithid Intrusion' at 1500/3000 Neutral, and a quest for the elite stegodons in Terror Run at Honored.",
        },
    },

    -- ---------------- Weapons ----------------
    {
        -- Wowhead Forever item 267369 and its quest chain, checked 2026-10-11.
        id = "wolfsbane", library = true, forever = "new", needs = "forever",
        faction = "Horde", classOnly = "PALADIN", itemQuality = 3,
        icon = "inv_sword_01",
        name = "Wolfsbane",
        category = "Rare Weapon", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "Undead Paladin two-handed sword from Silverpine Forest quests. Requires materials from the Deadmines, Shadowfang Keep and Blackfathom Depths.",
        foreverNote = "A new Horde Paladin quest weapon. Its blazing-wind proc deals extra damage to wolves and worgen.",
        steps = {
            { text = "Reach level 18.", auto = { level = 18 } },
            { text = "Learn Two-Handed Swords from Archibald.", auto = { skill = { name = "Two-Handed Swords", rank = 1 }, forRace = "Scourge", forFaction = "Horde", forClass = "PALADIN", description = "an Undead Paladin learns Two-Handed Swords" } },
            { text = "Complete 'Diplomatic Incident' from Danitha Morr.", auto = { quest = 91858 }, mapZoom = 73 },
            { text = "Complete 'A Curious Pair' from Trevan Rol.", auto = { quest = 91859 } },
            { text = "Complete 'A Grim Fate' from Deathguard Baldren.", auto = { quest = 91860 } },
            { text = "Complete 'Into Fenris Keep' in the keep's basement.", auto = { quest = 91861 } },
            { text = "Complete 'Lumina Windsinger' in Fenris Keep.", auto = { quest = 91862 } },
            { text = "Complete 'The Windshaper's Wrath' on Fenris Isle.", auto = { quest = 96204 } },
            { text = "Complete 'The Debt' with Lumina Windsinger.", auto = { quest = 95034 } },
            { text = "Accept 'A Moon-Kissed Blade' from Lumina Windsinger.", auto = { questTaken = 95036 } },
            { text = "Loot Whitestone Oak Lumber from goblins in the Deadmines.", auto = { item = 6994, quest = 95036, forRace = "Scourge", forFaction = "Horde" } },
            { text = "Collect Enchanted Silver Ingot beside Archmage Arugal in Shadowfang Keep.", auto = { item = 267361, quest = 95036, forRace = "Scourge", forFaction = "Horde" } },
            { text = "Complete 'Seeking the Kor Gem' for Ulric Frostveil.", auto = { quest = 95042 }, mapZoom = 258 },
            { text = "Complete 'A Moon-Kissed Blade' with Trevan Rol.", auto = { quest = 95036 } },
            { text = "Complete 'An Underrated Talent' from Trevan Rol to Ott.", auto = { quest = 95111 } },
            { text = "Complete 'Ott's Masterwork' with Ott.", auto = { quest = 95125 } },
            { text = "Complete 'The Moonsilver Blade' from Ott.", auto = { quest = 95126 } },
            { text = "Complete 'Old Fire-Eye' with Lumina Windsinger to receive Wolfsbane.", auto = { quest = 95140, item = 267369 } },
        },
        completeWith = { quest = 95140, item = 267369 },
        tips = {
            "At level 18, find Danitha Morr at Bandarion Keep in western Tirisfal Glades.",
            "Loot the {item:267412:Fenris Isle Key} from Rot Hide Gnolls in Fenris Keep. Give it to Lumina before her escort.",
            "Accept 'A Moon-Kissed Blade' before gathering materials. See {item:267454:Trevan's Weapon Notes}.",
            "Loot {item:6994:Whitestone Oak Lumber} from goblins near Sneed's room in the Deadmines. Find the {item:267361:Enchanted Silver Ingot} on the table beside Arugal in Shadowfang Keep.",
            "Accept 'Seeking the Kor Gem' from Ulric Frostveil. Loot the {item:6995:Corrupted Kor Gem} from naga near Blackfathom Depths and return it for the {item:272448:Purified Kor Gem}.",
            "Raise Two-Handed Swords before fighting Old Fire-Eye. Hit him with the {item:268484:Moonsilver Blade} to break his protection. Bring help.",
        },
    },
    {
        -- Coldflame Saber: player request by in-game feedback, 2026-11-07. Wowhead Forever tooltips (2026-11-07):
        -- Coldflame Saber 276631 (rare Mage-only main-hand sword, requires level 21, bind on pickup); Blade of
        -- Silverlaine 273637 (Baron Silverlaine, Shadowfang Keep, 2.10%); Scroll of the Saber 277490 (Mage only,
        -- "Use on Blade of Silverlaine"). The scroll comes from deciphering random world-drop scrolls with
        -- Comprehend Scroll (trainer, level 6) and needs Comprehension 15 (Method guide). No known odds. The
        -- skill line name "Comprehension" is unverified in game.
        id = "coldflame_saber", library = true, forever = "new", needs = "forever",
        classOnly = "MAGE", itemQuality = 3,
        icon = "inv_sword_05",
        name = "Coldflame Saber",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Days",
        note = "A Mage-only sword made by using a deciphered Scroll of the Saber on the Blade of Silverlaine from Shadowfang Keep.",
        foreverNote = "A new Mage weapon in Forever, built from a rare deciphered scroll and a Shadowfang Keep drop.",
        steps = {
            { text = "Learn Comprehend Scroll from a Mage trainer at level 6.", auto = { skill = { name = "Comprehension", rank = 1 } } },
            { text = "Raise Comprehension to 15 by deciphering scrolls with Comprehend Scroll.", auto = { skill = { name = "Comprehension", rank = 15 } } },
            { text = "Decipher a {item:277490:Scroll of the Saber} from an untranslated scroll.", icon = "inv_misc_note_01",
              auto = { item = { 277490, 276631 } } },
            { text = "Loot {item:273637:Blade of Silverlaine} from Baron Silverlaine in {map:sfk:Shadowfang Keep}.", icon = "inv_sword_05",
              auto = { item = { 273637, 276631 } } },
            { text = "Reach level 21.", auto = { level = 21 } },
            { text = "Use the Scroll of the Saber on the Blade of Silverlaine to make {item:276631:Coldflame Saber}.", icon = "inv_sword_05",
              auto = { item = 276631 } },
        },
        completeWith = { item = 276631 },
        tips = {
            "Untranslated scrolls are random drops from enemies while questing and in dungeons. Which one turns into the Scroll of the Saber is luck: one player needed 119 tries.",
            "The Blade drops about 2% of the time and binds when picked up, so roll on it yourself. You can reach Baron Silverlaine without clearing the whole dungeon, so kill him, reset and repeat.",
            "Using the scroll takes 10 seconds and uses up the Blade.",
        },
    },
    {
        -- Wit's Edge: Karl's request, 2026-11-12, from the Wowhead Forever news post "New High Level Battle Mage
        -- Weapon Discovered" (2026-11-12). Wowhead Forever tooltips (2026-11-12): Wit's Edge 276632 (rare Mage-only
        -- main-hand sword, item level 65, requires level 57, bind on pickup, Wit's End: melee hits can grant
        -- Clearcasting); Scroll of Wit 277504 (Mage only, "Use on Witchblade"); Witchblade 13964 (Darkmaster
        -- Gandling, Scholomance, 33.33%; GearSources agrees). The news post says the scroll comes from Comprehension
        -- on the level 175 skill scrolls (a Reddit report). Neither the rank nor the odds are confirmed in game.
        id = "wits_edge", library = true, forever = "new", needs = "forever",
        classOnly = "MAGE", itemQuality = 3,
        icon = "inv_sword_11",
        name = "Wit's Edge",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Days",
        note = "A Mage-only sword made by using a deciphered Scroll of Wit on the Witchblade from Scholomance.",
        foreverNote = "A new level 60 Mage weapon in Forever, built from a rare deciphered scroll and a Scholomance drop.",
        steps = {
            { text = "Learn Comprehend Scroll from a Mage trainer at level 6.", auto = { skill = { name = "Comprehension", rank = 1 } } },
            { text = "Raise Comprehension to 175 by deciphering scrolls with Comprehend Scroll.", auto = { skill = { name = "Comprehension", rank = 175 } } },
            { text = "Decipher a {item:277504:Scroll of Wit} from a level 175 untranslated scroll.", icon = "inv_misc_note_01",
              auto = { item = { 277504, 276632 } } },
            { text = "Loot {item:13964:Witchblade} from Darkmaster Gandling in {map:scholo:Scholomance}.", icon = "inv_weapon_shortblade_25",
              auto = { item = { 13964, 276632 } } },
            { text = "Reach level 57.", auto = { level = 57 } },
            { text = "Use the {item:277504:Scroll of Wit} on the {item:13964:Witchblade} to make {item:276632:Wit's Edge}.", icon = "inv_sword_11",
              auto = { item = 276632 } },
        },
        completeWith = { item = 276632 },
        tips = {
            "Unconfirmed: players report the {item:277504:Scroll of Wit} comes from the level 175 untranslated scrolls. Which one turns into it is luck.",
            "The {item:13964:Witchblade} drops about a third of the time from Darkmaster Gandling in {map:scholo:Scholomance} and binds when picked up, so roll on it yourself.",
        },
    },
    {
        -- Eluvi'tor the Dawn Waker: Karl's request, 2026-12-10, from the warcraft-secrets.com guide of that name
        -- (read 2026-12-10). Eluvi'tor 284042 (one-hand sword) is now in GearData. Item, quest and NPC ids are the
        -- guide's Wowhead links; the client
        -- hotfixes list the secret items (282315, 282337, 282404, 282431, 282547, 282548, 282699, 282707, 282712).
        -- Quest 98642 is a hidden flag the guide says marks handing Narassin's Tome to Mordent Evenshade; it ticks
        -- the steps up to that point. The Altairus ritual was solved by players (Icy Veins, read 2026-12-13): a
        -- 40-player fight, his breath strikes the bound hilt while the Eluvi'ana and Quel'Serrar holders channel.
        -- Steps are saved by position: insert new steps only with a progress remap.
        id = "eluvitor", library = true, forever = "new", needs = "forever",
        icon = "inv_sword_11",
        name = "Eluvi'tor the Dawn Waker", short = "Eluvi'tor",
        category = "Epic Weapon", difficulty = "Extreme",
        timeEstimate = "Weeks",
        note = "A secret Highborne sword reforged from an ancient hilt, a lost blade and a cleansed water globe, across Zephras Isle, Kalimdor and Dire Maul.",
        foreverNote = "A secret chase in Forever. The last step is a 40-player fight with Altairus and needs a Quel'Serrar wielder.",
        steps = {
            { text = "Complete 'Coming of Age' from Ailee Farheart in Thendal Village on Zephras Isle to get {item:264908:Ancient Heirloom}.",
              auto = { quest = 92460, item = 264908 } },
            { text = "Reveal the Ancient Hilt in the Ruins of Ban'aethal with a {item:280612:Night Watchman's Torch}.",
              auto = { questTaken = 93161, item = 282315 } },
            { text = "Complete 'The Ancient Hilt' with Ealaane Nimbuswalker to get {item:282315:Ancient Hilt}.",
              auto = { quest = 93161, item = 282315 } },
            { text = "Find the Ancient Sword on Zephras Isle and loot {item:264501:Ancient Skyborne Blade}.",
              auto = { item = { 264501, 276188 } } },
            { text = "Bring the blade to Ealaane Nimbuswalker to get {item:276188:Eluvi'ana}.", auto = { item = 276188 } },
            { text = "Get a water globe. Horde: {item:16782:Strange Water Globe} from Baron Aquanis in Blackfathom Deeps. Alliance: {item:279275:Clouded Water Globe} from Baron Marinous in Darkshore.",
              auto = { item = { 16782, 279275, 282337, 282699 } } },
            { text = "Trade it for {item:282337:Befouled Water Globe}. Horde: Je'neu Sancrea at Zoram'gar Outpost. Alliance: Onu at the Grove of the Ancients.",
              auto = { item = { 282337, 282699 } } },
            { text = "Wear the Ancient Heirloom, carry the Befouled Water Globe and speak with the Highborne Spirit in Ashenvale.",
              auto = { quest = 98642 } },
            { text = "Defeat Athrikus Narassin atop the Tower of Althalaxx in Darkshore and loot {item:282406:Azsharan Key}.",
              auto = { item = { 282406, 282404 }, quest = 98642 } },
            { text = "Open the lockbox behind him with the key to get {item:282404:Narassin's Tome}.",
              auto = { item = 282404, quest = 98642 } },
            { text = "Return to the Highborne Spirit with the tome.", auto = { quest = 98642 } },
            { text = "Give the tome to Mordent Evenshade in Shen'dralas.",
              auto = { quest = 98642 } },
            { text = "With 4 players wearing the Ancient Heirloom, flip the four Ancient Switches in the Ruins of Isildien, Feralas, and loot {item:282548:Star of Elune} from the Shen'dralar Vault.",
              auto = { item = { 282548, 282699 } } },
            { text = "Complete the Azshara chain from 'Fall From Grace' through 'The Name of the Beast'.",
              auto = { quest = 3510, item = 282547 } },
            { text = "Speak with Lord Arkkoroc in Azshara, then dive to the Abyssal Chest in the bay and loot {item:282547:Abyssal Mote}.",
              auto = { item = { 282547, 282699 } } },
            { text = "Collect 20 {item:282431:Tears of Anguish} from Anguished and Suffering Highborne in Winterspring.",
              auto = { item = 282431, count = 20 } },
            { text = "Bring the Star of Elune, Abyssal Mote and Tears of Anguish to the Shrine of Coalescence in Mount Hyjal, and use the Befouled Water Globe there to make {item:282699:Cleansed Water Globe}.",
              auto = { item = 282699 } },
            { text = "Complete 'Elven Legends' by finding the Skeletal Remains of Telmius Dreamseeker in the Dire Maul library.", auto = { quest = { 7481, 7482 } } },
            { text = "Gather 1 {item:282712:Libram of Binding}.", auto = { item = 282712, quest = 98685 } },
            { text = "Gather 1 {item:18335:Pristine Black Diamond}.", auto = { item = 18335, quest = 98685 } },
            { text = "Gather 2 {item:14344:Large Brilliant Shard}.", auto = { item = 14344, count = 2, quest = 98685 } },
            { text = "Gather 1 {item:12363:Arcane Crystal}.", auto = { item = 12363, quest = 98685 } },
            { text = "Complete 'Libram of Binding' with Lorekeeper Lydros to get {item:282707:Arcanum of Binding}.",
              auto = { quest = 98685, item = 282707 } },
            { text = "Use the {item:282707:Arcanum of Binding} on the Ancient Hilt, then speak with Prince Tortheldrin in Dire Maul for his Scrawled Note." },
            { text = "Gather a 40-player raid with a Warrior or Paladin who carries {quelserrar:Quel'Serrar}." },
            { text = "Fight Altairus on Zephras Isle with the bound Ancient Hilt laid before him. Once his fire breath strikes it, the Eluvi'ana and Quel'Serrar holders channel their blades onto the hilt. Loot {item:284042:Eluvi'tor}.",
              auto = { item = 284042 } },
        },
        completeWith = { item = 284042 },
        tips = {
            "Horde reach Zephras Isle by boat from Mulgore, Alliance by boat from Dalaran.",
            "'Coming of Age' needs the Skyborne Heroic Pack. Without it, or if you deleted the ring, find the {item:264908:Ancient Heirloom} on the top floor of the Thendal Village treehouse.",
            "The {item:280612:Night Watchman's Torch} is a secret of its own. If you don't have one, bring a player who does.",
            "Many hidden parts appear only while you wear the {item:264908:Ancient Heirloom}: the Shen'dralar Vault, its switches and some spots on Zephras Isle.",
            "The Ancient Sword moves between spawn points: the mountainside (47.6, 71.9 and 48.9, 72.7), the bottom of the lake (50.5, 44.4), the floating island under the bridge (59.9, 82.2) and the riverbank before the waterfall (66.3, 43.2). Search with friends.",
            "Alliance: collect 20 {item:279276:Mathystral Amulet Fragment} from Stormscale naga in Darkshore, combine them into the {item:279277:Mathystral Amulet} and use it on Baron Marinous.",
            "Mordent only offers 'I have something that might be of interest to you' if you carry the Ancient Heirloom, Ancient Hilt, Eluvi'ana, Befouled Water Globe and Narassin's Tome.",
            "Star of Elune: level 50 or higher is recommended. Put one player on each switch (58.5, 71.0 on the top floor; 57.3, 71.8; 59.7, 72.0; 61.0, 73.7) and flip them within 10 seconds of each other. Each player loots the vault in turn; the switches then need a while to reset.",
            "The Abyssal Mote chain starts in Swamp of Sorrows or Blasted Lands, depending on your faction. Unless you are a Druid, Shaman, Warlock or Undead, bring a {item:5996:Draught of Water Breathing} for the dive.",
            "Prince Tortheldrin only talks about the blades if you carry a Royal Seal of Eldre'Thalas, a Dire Maul class quest reward.",
            "Source unknown: the {item:282712:Libram of Binding}. Farm it or buy it on the Auction House.",
            "The {item:18249:Crescent Key} from Pusillin in Dire Maul East opens the way to the library through Dire Maul North.",
            "Unconfirmed: datamining suggests Quel'Shalla from the Barrow Deeps raid can stand in for Quel'Serrar.",
            "Finishing the whole chain also rewards the {item:282291:Shen'dorei Wisp} pet.",
            "Unconfirmed: some players think the story continues past Eluvi'tor.",
        },
    },
    {
        -- Forever 2026-12-09: listed, in Forever's database (changed there) with its forging quest; steps unchecked.
        id = "quelserrar", library = true, forever = "listed",
        icon = "inv_sword_01",
        name = "Quel'Serrar",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "Tanking sword (Warrior and Paladin) forged in Onyxia's breath.",
        steps = {
            { text = "Loot {item:18401:Nostro's Compendium of Dragon Slaying}, a rare drop in Dire Maul.", auto = { item = 18401, quest = { 7508, 7509 } } },
            { text = "Collect the Unfired Ancient Blade from 'The Forging of Quel'Serrar' in the Dire Maul library.",
              auto = { quest = { 7508, 7509 }, questTaken = { 7508, 7509 }, item = 18489 } },
            { text = "Heat the blade in {raid_ony:Onyxia's} fire breath.", auto = { item = { 18488, 18492, 18348 } } },
            { text = "Drive the Heated Ancient Blade into Onyxia's corpse before it cools.", auto = { item = { 18492, 18348 } },
              links = { { 18488, "Heated Ancient Blade" } } },
            { text = "Return the Treated Ancient Blade to receive Quel'Serrar.", auto = { item = 18348 },
              links = { { 18492, "Treated Ancient Blade" } } },
        },
        completeWith = { item = 18348 },
    },

    {
        id = "zinrokh", library = true, instance = { 309, "Zul'Gurub" },
        icon = "inv_sword_01",
        name = "Zin'rokh, Destroyer of Worlds",
        short = "Zin'rokh",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A two-handed sword dropped by Hakkar in Zul'Gurub.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Zin'rokh, Destroyer of Worlds from Hakkar in Zul'Gurub.", auto = { item = 19854 } },
        },
        completeWith = { item = 19854 },
        tips = {
            "Warriors, Paladins and Hunters can use this sword. Learn Two-Handed Swords before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 17076, checked 2026-10-25: epic Bind on Pickup two-hand sword, item level 77,
        -- requires level 60, +16 Stamina, +1% crit, chance on hit to ignore 700 armor for 10 sec (stacks to 3).
        -- Dropped by Ragnaros in Molten Core, about 5% (GearSources agrees). Not in Forever's tables yet,
        -- so not marked confirmed.
        id = "bonereavers_edge", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_sword_12",
        name = "Bonereaver's Edge",
        short = "Bonereaver's Edge",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A two-handed sword dropped by Ragnaros in Molten Core.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Bonereaver's Edge from Ragnaros in {map:mc:Molten Core}.", auto = { item = 17076, owned = { "Bonereaver's Edge" } } },
        },
        completeWith = { item = 17076, owned = { "Bonereaver's Edge" } },
        tips = {
            "Drop chance is about 5%.",
            "Warriors, Paladins and Hunters can use this sword. Learn Two-Handed Swords before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 17068, checked 2026-10-25: epic Bind on Pickup one-hand axe, item level 75,
        -- requires level 60, chance on hit for 110 to 140 Shadow damage. Dropped by Onyxia in Onyxia's Lair
        -- (GearSources agrees). Not in Forever's tables yet, so not marked confirmed.
        id = "deathbringer", library = true, itemQuality = 4, instance = { 249, "Onyxia's Lair" },
        icon = "inv_axe_09",
        name = "Deathbringer",
        short = "Deathbringer",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A one-handed axe dropped by Onyxia in Onyxia's Lair.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Deathbringer from Onyxia in {map:ony:Onyxia's Lair}.", auto = { item = 17068, owned = { "Deathbringer" } } },
        },
        completeWith = { item = 17068, owned = { "Deathbringer" } },
        tips = {
            "You need the Drakefire Amulet from the {att_ony:Onyxia attunement} to enter.",
            "Warriors, Paladins, Hunters and Shamans can use this axe. Learn One-Handed Axes before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 18803, checked 2026-10-25: epic Bind on Pickup two-hand mace, item level 70,
        -- requires level 60, +25 Stamina, +24 Intellect, +15 Fire Resistance, 9 mana per 5 sec. It comes from
        -- the Cache of the Firelord, the chest that appears after Majordomo Executus in Molten Core
        -- (GearSources lists Majordomo). Not in Forever's tables yet, so not marked confirmed.
        id = "lava_dredger", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_gizmo_02",
        name = "Hyperthermically Insulated Lava Dredger",
        short = "Lava Dredger",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A two-handed mace from the Cache of the Firelord, the chest after Majordomo Executus in Molten Core.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Hyperthermically Insulated Lava Dredger from the Cache of the Firelord in {map:mc:Molten Core}.", auto = { item = 18803, owned = { "Hyperthermically Insulated Lava Dredger" } } },
        },
        completeWith = { item = 18803, owned = { "Hyperthermically Insulated Lava Dredger" } },
        tips = {
            "Defeat Majordomo Executus to spawn the Cache of the Firelord.",
            "Warriors, Paladins, Shamans and Druids can use this mace. Learn Two-Handed Maces before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 11809, checked 2026-10-25: rare (blue) Bind on Pickup two-hand polearm, item level
        -- 56, requires level 51, chance on hit for a fire shield and a ring of fire (130 to 170 damage). Dropped by
        -- Ambassador Flamelash in Blackrock Depths (GearSources agrees). Confirmed in Forever 2026-11-30:
        -- forever.warcraftdb.com loot shows Ambassador Flamelash dropping it.
        id = "flame_wrath", library = true, forever = "confirmed", itemQuality = 3, instance = { 230, "Blackrock Depths" },
        icon = "inv_spear_01",
        name = "Flame Wrath",
        short = "Flame Wrath",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A two-handed polearm dropped by Ambassador Flamelash in Blackrock Depths.",
        steps = {
            { text = "Reach level 51.", auto = { level = 51 } },
            { text = "Loot Flame Wrath from Ambassador Flamelash in Blackrock Depths.", auto = { item = 11809, owned = { "Flame Wrath" } } },
        },
        completeWith = { item = 11809, owned = { "Flame Wrath" } },
        tips = {
            "Warriors, Paladins, Hunters and Druids can use this polearm. Learn Polearms before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 12797 and its plans, item 12836, checked 2026-10-25. Rare (blue) Bind on Equip
        -- one-hand sword, item level 63, requires level 58; chance on hit slows the target's movement 30% and
        -- its attacks 25% for 5 sec. The plans need Blacksmithing 300 and Master Swordsmith (Wowhead's
        -- tooltip) and drop from Foreman Marcrid, a level 58 rare in Western Plaguelands (drop chance not
        -- listed; his sightings span x 44 to 50, y 30 to 42). Reagents are in GearData: 18 Arcanite Bar, 8 Blue
        -- Sapphire, 8 Azerothian Diamond, 4 Essence of Water, 2 Dense Grinding Stone, 4 Enchanted Leather.
        -- The Forever item page exists (also Unique-Equipped there); its plans' source is unchecked.
        -- Forever 2026-12-09: back to listed: Forever has no record of it dropping or being crafted yet.
        id = "frostguard", library = true, forever = "listed", itemQuality = 3,
        icon = "inv_sword_11",
        name = "Frostguard",
        short = "Frostguard",
        category = "Rare Weapon", difficulty = "Very Hard",
        timeEstimate = "Weeks",
        note = "A one-handed sword made by a Master Swordsmith. It needs Blacksmithing 300 and the plans from Foreman Marcrid in Western Plaguelands.",
        steps = {
            { text = "Reach level 58.", auto = { level = 58 } },
            { text = "Reach Blacksmithing 300.", auto = { skill = { name = "Blacksmithing", rank = 300 } } },
            { text = "Learn the Master Swordsmith specialization." },
            { text = "Loot Plans: Frostguard from Foreman Marcrid in Western Plaguelands.", auto = { item = 12836 } },
            { text = "Gather 18 Arcanite Bars.", auto = { item = 12360, count = 18 } },
            { text = "Gather 8 Blue Sapphires.", auto = { item = 12361, count = 8 } },
            { text = "Gather 8 Azerothian Diamonds.", auto = { item = 12800, count = 8 } },
            { text = "Gather 4 Essence of Water.", auto = { item = 7080, count = 4 } },
            { text = "Gather 4 Enchanted Leather.", auto = { item = 12810, count = 4 } },
            { text = "Gather 2 Dense Grinding Stones.", auto = { item = 12644, count = 2 } },
            { text = "Craft Frostguard at an anvil.", auto = { item = 12797, owned = { "Frostguard" } } },
        },
        completeWith = { item = 12797, owned = { "Frostguard" } },
        tips = {
            "{item:12836:Plans: Frostguard} drop from Foreman Marcrid, a rare level 58 creature who walks the area east of Lake Mereldar.",
            "Alchemists make {item:12360:Arcanite Bars} from {item:12359:Thorium Bars} and {item:12363:Arcane Crystals}.",
            "Warriors, Paladins, Rogues, Hunters, Mages and Warlocks can use it. Learn One-Handed Swords before equipping it. It is Bind on Equip, and on Forever it is also Unique-Equipped.",
        },
    },

    {
        -- Wowhead Classic item 12794 and its plans, item 12837, checked 2026-10-29. Rare (blue) Bind on Equip
        -- one-hand mace, item level 63, requires level 57, 58 to 108 damage, speed 2.00; chance on hit blasts up
        -- to 3 targets for 105 to 145 Nature damage. The plans need Blacksmithing 300 and Master Hammersmith and
        -- drop from Goraluk Anvilcrack, a level 61 elite in Upper Blackrock Spire (1 plan in 32 kills on
        -- Wowhead, a sample too small for a rate). Reagents (GearData agrees): 20 Enchanted Thorium Bar, 8 Huge
        -- Emerald, 8 Large Opal, 6 Essence of Earth, 4 Enchanted Leather. Forever: named in its tables, and
        -- Forever lists an updated version, but the change is not known. Not confirmed.
        id = "masterwork_stormhammer", library = true, forever = "listed", itemQuality = 3,
        icon = "inv_hammer_04",
        name = "Masterwork Stormhammer",
        short = "Stormhammer",
        category = "Rare Weapon", difficulty = "Very Hard",
        timeEstimate = "Weeks",
        note = "A one-handed mace made by a Master Hammersmith. It needs Blacksmithing 300 and the plans from Goraluk Anvilcrack in Upper Blackrock Spire.",
        steps = {
            { text = "Reach level 57.", auto = { level = 57 } },
            { text = "Reach Blacksmithing 300.", auto = { skill = { name = "Blacksmithing", rank = 300 } } },
            { text = "Learn the Master Hammersmith specialization." },
            { text = "Loot Plans: Masterwork Stormhammer from Goraluk Anvilcrack in Upper Blackrock Spire.", auto = { item = 12837 } },
            { text = "Gather 20 Enchanted Thorium Bars.", auto = { item = 12655, count = 20 } },
            { text = "Gather 8 Huge Emeralds.", auto = { item = 12364, count = 8 } },
            { text = "Gather 8 Large Opals.", auto = { item = 12799, count = 8 } },
            { text = "Gather 6 Essence of Earth.", auto = { item = 7076, count = 6 } },
            { text = "Gather 4 Enchanted Leather.", auto = { item = 12810, count = 4 } },
            { text = "Craft Masterwork Stormhammer at an anvil.", auto = { item = 12794, owned = { "Masterwork Stormhammer" } } },
        },
        completeWith = { item = 12794, owned = { "Masterwork Stormhammer" } },
        tips = {
            "Upper Blackrock Spire needs the {key_ubrs:Seal of Ascension}.",
            "{item:12837:Plans: Masterwork Stormhammer} drop from Goraluk Anvilcrack, a level 61 elite.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Paladins, Rogues, Priests, Shamans and Druids can use it. Learn One-Handed Maces before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 13360, checked 2026-10-25: rare (blue) Bind on Pickup one-hand dagger, item level
        -- 63, requires level 58, +5 Stamina, +10 Intellect, +6 Spirit. Wowhead lists Grand Crusader Dathrohan (707
        -- of 4,029 kills, about 17%) and Balnazzar, the one boss fight in Stratholme's living side; GearSources
        -- names Balnazzar. Confirmed in Forever 2026-11-30: forever.warcraftdb.com loot shows Balnazzar dropping
        -- it.
        id = "gift_of_the_elven_magi", library = true, forever = "confirmed", itemQuality = 3, instance = { 329, "Stratholme" },
        icon = "inv_weapon_shortblade_15",
        name = "Gift of the Elven Magi",
        short = "Elven Magi",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A one-handed dagger for casters, dropped by Balnazzar in Stratholme.",
        steps = {
            { text = "Reach level 58.", auto = { level = 58 } },
            { text = "Loot Gift of the Elven Magi from Balnazzar on the living side of Stratholme.", auto = { item = 13360, owned = { "Gift of the Elven Magi" } } },
        },
        completeWith = { item = 13360, owned = { "Gift of the Elven Magi" } },
        tips = {
            "Drop chance is about 1 in 6 kills.",
            "Every class except Paladins can use a dagger. Learn Daggers before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 19099, checked 2026-10-25: rare (blue) Bind on Pickup, Unique one-hand dagger,
        -- item level 65, requires level 60, +10 Agility, chance on hit for 45 Frost damage. Sold for gold by
        -- the Frostwolf Supply Officers, Jekyll Flandring (outside Alterac Valley, in Alterac Mountains) and
        -- Grunnda Wolfheart (inside the battleground); both are Horde vendors. Wowhead's price is 31 gold
        -- 53 silver. The standing is not on the item page; a 2006 Wowhead comment says Revered with the
        -- Frostwolf Clan, which matches the Frostwolf gear, so verify in game.
        -- Forever 2026-12-09: listed, Forever's item page lists Jekyll Flandring in Alterac Mountains as its vendor; steps unchecked.
        id = "glacial_blade", library = true, forever = "listed", itemQuality = 3, faction = "Horde",
        icon = "inv_weapon_shortblade_06",
        name = "Glacial Blade",
        short = "Glacial Blade",
        category = "PvP", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "A Horde one-handed dagger bought with gold from the Frostwolf Supply Officer, once you are Revered with the Frostwolf Clan.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Reach Revered with the {pvp_av_horde:Frostwolf Clan}.", auto = { rep = { faction = 729, standing = 7 } } },
            { text = "Buy Glacial Blade from Jekyll Flandring, the Frostwolf Supply Officer outside Alterac Valley.", auto = { item = 19099, owned = { "Glacial Blade" } } },
        },
        completeWith = { item = 19099, owned = { "Glacial Blade" } },
        tips = {
            "Play Alterac Valley and turn in armor scraps, blood and crystals between matches to earn Frostwolf Clan reputation.",
            "Jekyll Flandring sells it for about 31 gold 53 silver. Grunnda Wolfheart, inside Alterac Valley, sells it too.",
            "Every class except Paladins can use a dagger. Learn Daggers before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 17071, checked 2026-10-25: epic Bind on Pickup one-hand dagger, item level 69,
        -- requires level 60, chance on hit for 75 Shadow damage and -25 to all stats for 30 sec. Dropped by
        -- Garr in Molten Core (GearSources agrees). Not in Forever's tables yet, so not marked confirmed.
        id = "gutgore_ripper", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_weapon_shortblade_18",
        name = "Gutgore Ripper",
        short = "Gutgore Ripper",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A one-handed dagger dropped by Garr in Molten Core.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Gutgore Ripper from Garr in {map:mc:Molten Core}.", auto = { item = 17071, owned = { "Gutgore Ripper" } } },
        },
        completeWith = { item = 17071, owned = { "Gutgore Ripper" } },
        tips = {
            "Every class except Paladins can use a dagger. Learn Daggers before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 19874, checked 2026-10-25: epic Bind on Pickup two-hand polearm, item level 66,
        -- requires level 60, equip: chance to decapitate on a melee swing for 452 to 676 damage. Dropped by
        -- Bloodlord Mandokir in Zul'Gurub (GearSources agrees; Wowhead lists no drop chance). Not in Forever's
        -- tables yet, so not marked confirmed.
        id = "halberd_of_smiting", library = true, itemQuality = 4, instance = { 309, "Zul'Gurub" },
        icon = "inv_weapon_halberd_12",
        name = "Halberd of Smiting",
        short = "Halberd of Smiting",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A two-handed polearm dropped by Bloodlord Mandokir in Zul'Gurub.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Halberd of Smiting from Bloodlord Mandokir in Zul'Gurub.", auto = { item = 19874, owned = { "Halberd of Smiting" } } },
        },
        completeWith = { item = 19874, owned = { "Halberd of Smiting" } },
        tips = {
            "Warriors, Paladins, Hunters and Druids can use this polearm. Learn Polearms before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 19862, checked 2026-11-02: epic Bind on Pickup shield, item level 68, requires
        -- level 60, 2575 armor, 47 block, equip: +30 block value, +7 Defense, +2% block. Dropped by Hakkar in
        -- Zul'Gurub (GearSources and warcraftdb agree; no drop chance listed). Not in Forever's tables yet, so
        -- not marked confirmed.
        id = "aegis_of_the_blood_god", library = true, itemQuality = 4, instance = { 309, "Zul'Gurub" },
        icon = "inv_shield_12",
        name = "Aegis of the Blood God",
        short = "Aegis of the Blood God",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A shield dropped by Hakkar in Zul'Gurub.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Aegis of the Blood God from Hakkar in Zul'Gurub.", auto = { item = 19862, owned = { "Aegis of the Blood God" } } },
        },
        completeWith = { item = 19862, owned = { "Aegis of the Blood God" } },
        tips = {
            "Warriors, Paladins and Shamans can use a shield. Learn Shield before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 7713, checked 2026-10-25: rare (blue) Bind on Pickup two-hand staff, item level
        -- 39, requires level 34, +7 Stamina, +15 Intellect, +10 Spirit. Dropped by Arcanist Doan, the last boss
        -- of the Scarlet Monastery Library (GearSources agrees; Wowhead's drop count is a single kill, so no
        -- rate is given). Confirmed in Forever 2026-11-11: forever.warcraftdb.com loot shows Arcanist Doan dropping it.
        id = "illusionary_rod", library = true, forever = "confirmed", itemQuality = 3, instance = { 189, "Scarlet Monastery" },
        icon = "inv_wand_04",
        name = "Illusionary Rod",
        short = "Illusionary Rod",
        category = "Rare Weapon", difficulty = "Moderate",
        timeEstimate = "Varies",
        note = "A two-handed caster staff dropped by Arcanist Doan in the Scarlet Monastery Library.",
        steps = {
            { text = "Reach level 34.", auto = { level = 34 } },
            { text = "Loot Illusionary Rod from Arcanist Doan in the Scarlet Monastery Library.", auto = { item = 7713, owned = { "Illusionary Rod" } } },
        },
        completeWith = { item = 7713, owned = { "Illusionary Rod" } },
        tips = {
            "Warriors, Hunters, Priests, Shamans, Druids, Mages and Warlocks can use it. Learn Staves before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 7714, checked 2026-10-29: rare (blue) Bind on Pickup main-hand dagger, item level
        -- 39, requires level 34, 26 to 49 damage, speed 1.40, +8 Intellect, +3 Spirit, equip: +9 spell damage and
        -- healing. Dropped by Arcanist Doan, the last boss of the Scarlet Monastery Library (GearSources agrees;
        -- Wowhead lists no drop chance). Every comment calls it a caster dagger, so the class list is the casters
        -- who can use a dagger, not Warriors, Hunters or Rogues. Confirmed in Forever 2026-11-11: forever.warcraftdb.com
        -- loot shows Arcanist Doan dropping it.
        id = "hypnotic_blade", library = true, forever = "confirmed", itemQuality = 3, instance = { 189, "Scarlet Monastery" },
        icon = "inv_weapon_shortblade_07",
        name = "Hypnotic Blade",
        short = "Hypnotic Blade",
        category = "Rare Weapon", difficulty = "Moderate",
        timeEstimate = "Varies",
        note = "A caster's dagger dropped by Arcanist Doan in the Scarlet Monastery Library.",
        steps = {
            { text = "Reach level 34.", auto = { level = 34 } },
            { text = "Loot Hypnotic Blade from Arcanist Doan in the Scarlet Monastery Library.", auto = { item = 7714, owned = { "Hypnotic Blade" } } },
        },
        completeWith = { item = 7714, owned = { "Hypnotic Blade" } },
        tips = {
            "Players call it a strong caster dagger for its level, especially for Mages and Warlocks, and not a Rogue weapon. Priests, Shamans, Mages, Warlocks and Druids can use a dagger. Learn Daggers before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 17719, checked 2026-10-25: rare (blue) Bind on Pickup one-hand sword, item level 53,
        -- requires level 48, equip: +1% spell crit. Dropped by Tinkerer Gizlock in Maraudon (GearSources agrees;
        -- Wowhead's sample is only five kills, so no drop rate is given). Confirmed in Forever 2026-11-30:
        -- forever.warcraftdb.com loot shows Tinkerer Gizlock dropping it.
        id = "inventors_focal_sword", library = true, forever = "confirmed", itemQuality = 3, instance = { 349, "Maraudon" },
        icon = "inv_sword_14",
        name = "Inventor's Focal Sword",
        short = "Focal Sword",
        category = "Rare Weapon", difficulty = "Moderate",
        timeEstimate = "Varies",
        note = "A one-handed sword for casters, dropped by Tinkerer Gizlock in Maraudon.",
        steps = {
            { text = "Reach level 48.", auto = { level = 48 } },
            { text = "Loot Inventor's Focal Sword from Tinkerer Gizlock in Maraudon.", auto = { item = 17719, owned = { "Inventor's Focal Sword" } } },
        },
        completeWith = { item = 17719, owned = { "Inventor's Focal Sword" } },
        tips = {
            "Warriors, Paladins, Rogues, Hunters, Mages and Warlocks can use it. Learn One-Handed Swords before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 19884, checked 2026-10-25: epic Bind on Pickup two-hand staff, item level 66,
        -- requires level 60, +10 Stamina, +10 Intellect, +2% spell hit, 14 mana per 5 sec, 27 spell power.
        -- Dropped by Jin'do the Hexxer in Zul'Gurub (GearSources agrees; the sample is 16 kills, so no rate
        -- is given). The Forever item page exists with different numbers (94 spell power, lower damage).
        -- Forever 2026-12-09: back to listed: Forever has no record of it dropping, and Zul'Gurub's loot is not in Forever's data yet.
        id = "jindos_judgement", library = true, forever = "listed", itemQuality = 4, instance = { 309, "Zul'Gurub" },
        icon = "inv_staff_33",
        name = "Jin'do's Judgement",
        short = "Jin'do's Judgement",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A two-handed caster staff dropped by Jin'do the Hexxer in Zul'Gurub.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Jin'do's Judgement from Jin'do the Hexxer in Zul'Gurub.", auto = { item = 19884, owned = { "Jin'do's Judgement" } } },
        },
        completeWith = { item = 19884, owned = { "Jin'do's Judgement" } },
        tips = {
            "Warriors, Hunters, Priests, Shamans, Druids, Mages and Warlocks can use it. Learn Staves before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 2244, checked 2026-10-25: epic Bind on Equip one-hand sword, item level 56,
        -- requires level 51, +7 Strength, +5 Stamina, equip: +1% crit. A world drop with no boss: 102
        -- creatures of level 53 to 60 are listed, mostly in Stratholme, Blackrock Spire and Depths, Dire
        -- Maul and Scholomance, a few in the open world. Not in Forever's tables yet, so not marked confirmed.
        id = "krol_blade", library = true, forever = "listed", itemQuality = 4,
        icon = "inv_sword_18",
        name = "Krol Blade",
        short = "Krol Blade",
        category = "Epic Weapon", difficulty = "Extreme",
        timeEstimate = "Varies",
        note = "A rare one-handed sword that any level 53 to 60 creature can drop. No boss has it.",
        steps = {
            { text = "Reach level 51.", auto = { level = 51 } },
            { text = "Loot Krol Blade, a rare drop from level 53 to 60 creatures.", auto = { item = 2244, owned = { "Krol Blade" } } },
        },
        completeWith = { item = 2244, owned = { "Krol Blade" } },
        tips = {
            "About 100 creatures of level 53 to 60 drop it, none of them bosses. Most reports are from Stratholme, Blackrock Spire, Blackrock Depths, Dire Maul and Scholomance, where you kill the most creatures at that level.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Paladins, Rogues, Hunters, Mages and Warlocks can use it. Learn One-Handed Swords before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 19909, checked 2026-10-25: epic Bind on Pickup, Unique two-hand staff, item
        -- level 65, requires level 60, +15 Stamina, +19 Intellect, +35 Spirit, equip: +46 healing. Dropped by
        -- High Priestess Arlokk in Zul'Gurub (GearSources agrees; the sample is 14 kills, so no rate is
        -- given). Not in Forever's tables yet (Wowhead Forever has no page), so not marked confirmed.
        id = "will_of_arlokk", library = true, itemQuality = 4, instance = { 309, "Zul'Gurub" },
        icon = "inv_staff_35",
        name = "Will of Arlokk",
        short = "Will of Arlokk",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A two-handed healing staff dropped by High Priestess Arlokk in Zul'Gurub.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Will of Arlokk from High Priestess Arlokk in Zul'Gurub.", auto = { item = 19909, owned = { "Will of Arlokk" } } },
        },
        completeWith = { item = 19909, owned = { "Will of Arlokk" } },
        tips = {
            "Warriors, Hunters, Priests, Shamans, Druids, Mages and Warlocks can use it. Learn Staves before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 20038, checked 2026-10-25: epic Bind on Pickup bow, item level 66, requires
        -- level 60, +11 Agility, +8 Stamina. Dropped by Bloodlord Mandokir in Zul'Gurub (GearSources agrees;
        -- Wowhead lists no drop chance). The icon file name keeps Blizzard's own spelling ("waepon"). Not in
        -- Forever's tables yet (Wowhead Forever has no page), so not marked confirmed.
        id = "mandokirs_sting", library = true, itemQuality = 4, instance = { 309, "Zul'Gurub" },
        icon = "inv_waepon_bow_zulgrub_d_01",
        name = "Mandokir's Sting",
        short = "Mandokir's Sting",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A bow dropped by Bloodlord Mandokir in Zul'Gurub.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Mandokir's Sting from Bloodlord Mandokir in Zul'Gurub.", auto = { item = 20038, owned = { "Mandokir's Sting" } } },
        },
        completeWith = { item = 20038, owned = { "Mandokir's Sting" } },
        tips = {
            "Warriors, Hunters and Rogues can use a bow. Learn Bows before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 19853, checked 2026-10-29: epic Bind on Pickup, Unique gun, item level 68, requires
        -- level 60, 76 to 142 damage, speed 2.80, equip: +30 attack power. Dropped by Hakkar (creature 14834) in
        -- Zul'Gurub (GearSources agrees); Wowhead gives no drop chance. Not in Forever's tables yet, so not marked
        -- confirmed.
        id = "gurubashi_dwarf_destroyer", library = true, itemQuality = 4, instance = { 309, "Zul'Gurub" },
        icon = "inv_weapon_rifle_10",
        name = "Gurubashi Dwarf Destroyer",
        short = "Dwarf Destroyer",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A gun dropped by Hakkar in Zul'Gurub.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Gurubashi Dwarf Destroyer from Hakkar in Zul'Gurub.", auto = { item = 19853, owned = { "Gurubashi Dwarf Destroyer" } } },
        },
        completeWith = { item = 19853, owned = { "Gurubashi Dwarf Destroyer" } },
        tips = {
            "Warriors, Hunters and Rogues can use a gun. Learn Guns before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 7723, checked 2026-10-25: rare (blue) Bind on Pickup two-hand mace, item level
        -- 44, requires level 39, +17 Stamina, +16 Spirit. Dropped by Scarlet Commander Mograine in the Scarlet
        -- Monastery Cathedral (GearSources lists Mograine and High Inquisitor Whitemane; Wowhead lists
        -- Mograine, from a sample of 38 kills, so no rate is given). The Forever item page exists with different
        -- stats (+8 Strength, +14 Stamina, +16 Intellect, 105 to 159 damage).
        id = "mograines_might", library = true, forever = "confirmed", itemQuality = 3, instance = { 189, "Scarlet Monastery" },
        icon = "inv_mace_13",
        name = "Mograine's Might",
        short = "Mograine's Might",
        category = "Rare Weapon", difficulty = "Moderate",
        timeEstimate = "Varies",
        note = "A two-handed mace dropped by Scarlet Commander Mograine in the Scarlet Monastery Cathedral.",
        steps = {
            { text = "Reach level 39.", auto = { level = 39 } },
            { text = "Loot Mograine's Might from Scarlet Commander Mograine in the Scarlet Monastery Cathedral.", auto = { item = 7723, owned = { "Mograine's Might" } } },
        },
        completeWith = { item = 7723, owned = { "Mograine's Might" } },
        tips = {
            "Warriors, Paladins, Shamans and Druids can use this mace. Learn Two-Handed Maces before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 18822, checked 2026-10-25: epic Bind on Pickup two-hand sword, item level 68,
        -- requires level 60, +42 Strength, equip: +8 Two-Handed Swords skill. Dropped by four Molten Core
        -- bosses, per Wowhead's kill counts: Garr about 6.3%, Magmadar about 6.5%, Baron Geddon about 3.7% and
        -- Golemagg about 2.8% (GearSources says "several bosses"). Not in Forever's tables yet (Wowhead
        -- Forever has no page), so not marked confirmed.
        id = "obsidian_edged_blade", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_sword_28",
        name = "Obsidian Edged Blade",
        short = "Obsidian Edged Blade",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A two-handed sword dropped by Magmadar, Garr, Baron Geddon and Golemagg the Incinerator in Molten Core.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Obsidian Edged Blade from a {map:mc:Molten Core} boss.", auto = { item = 18822, owned = { "Obsidian Edged Blade" } } },
        },
        completeWith = { item = 18822, owned = { "Obsidian Edged Blade" } },
        tips = {
            "Magmadar, Garr, Baron Geddon and Golemagg the Incinerator can drop it, roughly 3% to 6.5% each.",
            "Warriors, Paladins and Hunters can use this sword. Learn Two-Handed Swords before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 18816, checked 2026-10-25: epic Bind on Pickup, Unique one-hand dagger, item
        -- level 77, requires level 60, chance on hit for 40 to 56 Fire damage. Dropped by Ragnaros in Molten
        -- Core, 12.6% on Wowhead's tooltip (a sample of 119 kills; GearSources agrees). Not in Forever's
        -- tables yet (Wowhead Forever has no page), so not marked confirmed.
        id = "perditions_blade", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_sword_48",
        name = "Perdition's Blade",
        short = "Perdition's Blade",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A one-handed dagger dropped by Ragnaros in Molten Core.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Perdition's Blade from Ragnaros in {map:mc:Molten Core}.", auto = { item = 18816, owned = { "Perdition's Blade" } } },
        },
        completeWith = { item = 18816, owned = { "Perdition's Blade" } },
        tips = {
            "Drop chance is about 12%, roughly 1 kill in 8.",
            "Every class except Paladins can use a dagger. Learn Daggers before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 19364, checked 2026-10-25: epic Bind on Pickup two-hand sword, item level 81,
        -- requires level 60, +33 Stamina, equip: +86 attack power. Dropped by Nefarian in Blackwing Lair
        -- (GearSources agrees; Wowhead's sample is 39 kills, so no rate is given). Not in Forever's tables
        -- yet (Wowhead Forever has no page), so not marked confirmed.
        id = "ashkandi", library = true, itemQuality = 4, instance = { 469, "Blackwing Lair" },
        icon = "inv_sword_50",
        name = "Ashkandi, Greatsword of the Brotherhood",
        short = "Ashkandi",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A two-handed sword dropped by Nefarian in Blackwing Lair.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Ashkandi from Nefarian in {map:bwl:Blackwing Lair}.", auto = { item = 19364, owned = { "Ashkandi, Greatsword of the Brotherhood" } } },
        },
        completeWith = { item = 19364, owned = { "Ashkandi, Greatsword of the Brotherhood" } },
        tips = {
            "Warriors, Paladins and Hunters can use this sword. Learn Two-Handed Swords before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 19351, checked 2026-10-25: epic Bind on Pickup, Unique one-hand sword, item
        -- level 75, requires level 60, 86 to 162 damage, equip: +1% parry and +4 Swords skill. Dropped by
        -- Broodlord Lashlayer in Blackwing Lair (GearSources agrees; Wowhead shows no drop chance). Not
        -- confirmed in Forever's tables yet, so not marked confirmed.
        id = "maladath", library = true, itemQuality = 4, instance = { 469, "Blackwing Lair" },
        icon = "inv_sword_49",
        name = "Maladath, Runed Blade of the Black Flight",
        short = "Maladath",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A one-handed sword dropped by Broodlord Lashlayer in Blackwing Lair.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Maladath from Broodlord Lashlayer in {map:bwl:Blackwing Lair}.", auto = { item = 19351, owned = { "Maladath, Runed Blade of the Black Flight" } } },
        },
        completeWith = { item = 19351, owned = { "Maladath, Runed Blade of the Black Flight" } },
        tips = {
            "Warriors, Paladins, Rogues, Hunters, Mages and Warlocks can use this sword. Learn One-Handed Swords before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 23577, checked 2026-10-25: epic Bind on Pickup, Unique one-hand sword, item
        -- level 89, requires level 60, 76 to 143 damage, 140 armor, +14 Stamina, equip: +6 Swords skill.
        -- Dropped by Kel'Thuzad in Naxxramas, 1 in 5 kills on Wowhead (a sample of 5; GearSources agrees, so no
        -- rate is given). Not confirmed in Forever's tables yet, so not marked confirmed.
        id = "hungering_cold", library = true, itemQuality = 4, instance = { 533, "Naxxramas" },
        icon = "inv_sword_62",
        name = "The Hungering Cold",
        short = "Hungering Cold",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A one-handed sword dropped by Kel'Thuzad in Naxxramas.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot The Hungering Cold from Kel'Thuzad in {map:naxx:Naxxramas}.", auto = { item = 23577, owned = { "The Hungering Cold" } } },
        },
        completeWith = { item = 23577, owned = { "The Hungering Cold" } },
        tips = {
            "Warriors, Paladins, Rogues, Hunters, Mages and Warlocks can use this sword. Learn One-Handed Swords before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 22798, checked 2026-10-28: epic Bind on Pickup two-hand mace, item level 89,
        -- requires level 60, 289 to 435 damage, +20 Strength, +46 Stamina, equip: +2% critical strike.
        -- Dropped by Kel'Thuzad in Naxxramas, 2 in 10 kills on Wowhead (a sample of 10; GearSources agrees,
        -- so no rate is given). Not in Forever's tables yet, so not marked confirmed.
        id = "might_of_menethil", library = true, itemQuality = 4, instance = { 533, "Naxxramas" },
        icon = "inv_mace_25",
        name = "Might of Menethil",
        short = "Might of Menethil",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A two-handed mace dropped by Kel'Thuzad in Naxxramas.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Might of Menethil from Kel'Thuzad in {map:naxx:Naxxramas}.", auto = { item = 22798, owned = { "Might of Menethil" } } },
        },
        completeWith = { item = 22798, owned = { "Might of Menethil" } },
        tips = {
            "Warriors, Paladins, Shamans and Druids can use a two-handed mace. Learn Two-Handed Maces before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 22821, checked 2026-10-29: epic Bind on Pickup wand, item level 92, requires level
        -- 60, 146 to 271 Shadow damage, speed 1.50, equip: +1% spell crit and +16 spell damage and healing. Dropped
        -- by Kel'Thuzad (creature 15990) in Naxxramas; Wowhead gives no drop chance and GearSources agrees. Not in
        -- Forever's tables yet, so not marked confirmed.
        id = "doomfinger", library = true, itemQuality = 4, instance = { 533, "Naxxramas" },
        icon = "inv_wand_1h_stratholme_d_02",
        name = "Doomfinger",
        short = "Doomfinger",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A caster's wand dropped by Kel'Thuzad in Naxxramas.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Doomfinger from Kel'Thuzad in {map:naxx:Naxxramas}.", auto = { item = 22821, owned = { "Doomfinger" } } },
        },
        completeWith = { item = 22821, owned = { "Doomfinger" } },
        tips = {
            "Players point out it is the rare wand that adds spell crit. Priests, Mages and Warlocks can use a wand. Learn Wands before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 22820, checked 2026-10-29: epic Bind on Pickup wand, item level 83, requires level
        -- 60, 119 to 222 Shadow damage, speed 1.50, +7 Stamina, +7 Intellect, equip: +12 spell damage and healing
        -- and +1% spell hit. Dropped by Patchwerk (creature 16028) in Naxxramas; Wowhead gives no drop chance and
        -- GearSources agrees. Not in Forever's tables yet, so not marked confirmed.
        id = "wand_of_fates", library = true, itemQuality = 4, instance = { 533, "Naxxramas" },
        icon = "inv_wand_1h_stratholme_d_01",
        name = "Wand of Fates",
        short = "Wand of Fates",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A caster's wand dropped by Patchwerk in Naxxramas.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Wand of Fates from Patchwerk in the Military Quarter of {map:naxx:Naxxramas}.", auto = { item = 22820, owned = { "Wand of Fates" } } },
        },
        completeWith = { item = 22820, owned = { "Wand of Fates" } },
        tips = {
            "Players weigh it against Doomfinger: this one has more stats and spell hit, and Doomfinger has more damage and spell crit. Priests, Mages and Warlocks can use a wand. Learn Wands before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 23242, checked 2026-10-29: epic Bind on Pickup, Unique off-hand fist weapon, item
        -- level 88, requires level 60, 75 to 140 damage, speed 1.50, +8 Stamina, +22 attack power, equip: +1%
        -- crit and +1% hit. Dropped by Sapphiron (creature 15989) in Naxxramas, 20.90% on Wowhead (GearSources
        -- agrees). An off-hand weapon needs Dual Wield, so the class list is the fist users who dual wield.
        -- Not in Forever's tables yet, so not marked confirmed.
        id = "claw_of_the_frost_wyrm", library = true, itemQuality = 4, instance = { 533, "Naxxramas" },
        icon = "inv_weapon_hand_03",
        name = "Claw of the Frost Wyrm",
        short = "Frost Wyrm Claw",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "An off-hand fist weapon dropped by Sapphiron in Naxxramas.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Claw of the Frost Wyrm from Sapphiron in the Frostwyrm Lair of {map:naxx:Naxxramas}.", auto = { item = 23242, owned = { "Claw of the Frost Wyrm" } } },
        },
        completeWith = { item = 23242, owned = { "Claw of the Frost Wyrm" } },
        tips = {
            "Drop chance is about 21%, roughly 1 kill in 5.",
            "It goes in the off hand, so you need Dual Wield. Warriors, Rogues and Hunters can use a fist weapon there. Learn Fist Weapons before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 18534, checked 2026-10-25: rare (blue) Bind on Pickup two-hand staff, item level 63,
        -- requires level 58, +11 Stamina, +14 Intellect, +7 Spirit, equip: +1% spell crit and +23 spell power.
        -- Wowhead lists Mizzle the Crafty (no drop chance) and the Gordok Tribute chest (1 of 8 opened) in Dire
        -- Maul North; GearSources names the Gordok Tribute. Confirmed in Forever 2026-11-30: forever.warcraftdb.com
        -- loot shows it in the Gordok Tribute.
        id = "rod_of_the_ogre_magi", library = true, forever = "confirmed", itemQuality = 3, instance = { 429, "Dire Maul" },
        icon = "inv_staff_32",
        name = "Rod of the Ogre Magi",
        short = "Ogre Magi Rod",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A two-handed caster staff from the Gordok Tribute chest in Dire Maul North.",
        steps = {
            { text = "Reach level 58.", auto = { level = 58 } },
            { text = "Loot Rod of the Ogre Magi from the Gordok Tribute in Dire Maul North.", auto = { item = 18534, owned = { "Rod of the Ogre Magi" } } },
        },
        completeWith = { item = 18534, owned = { "Rod of the Ogre Magi" } },
        tips = {
            "The Gordok Tribute chest appears in Dire Maul North after you defeat King Gordok.",
            "{item:18534:Rod of the Ogre Magi} is one of its rare rewards: 1 of 8 chests opened had it, a small sample. Mizzle the Crafty also lists it.",
            "Warriors, Hunters, Priests, Shamans, Druids, Mages and Warlocks can use it. Learn Staves before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 17074, checked 2026-10-25: epic Bind on Pickup two-hand polearm, item level 63,
        -- requires level 58, chance on hit to steal 100 to 180 life, use: transforms into Thunderstrike
        -- (1 min cooldown). Dropped by Sulfuron Harbinger in Molten Core (GearSources agrees; the sample is 22
        -- kills, so no rate is given). Not in Forever's tables yet (Wowhead Forever has no page), so not marked
        -- confirmed.
        id = "shadowstrike", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_spear_08",
        name = "Shadowstrike",
        short = "Shadowstrike",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A two-handed polearm dropped by Sulfuron Harbinger in Molten Core.",
        steps = {
            { text = "Reach level 58.", auto = { level = 58 } },
            { text = "Loot Shadowstrike from Sulfuron Harbinger in {map:mc:Molten Core}.", auto = { item = 17074, owned = { "Shadowstrike" } } },
        },
        completeWith = { item = 17074, owned = { "Shadowstrike" } },
        tips = {
            "Warriors, Paladins, Hunters and Druids can use this polearm. Learn Polearms before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 13953, checked 2026-10-25: rare (blue) Bind on Pickup main-hand sword, item level
        -- 62, requires level 57, chance on hit to silence the target for 6 sec. Dropped by Darkmaster Gandling in
        -- Scholomance (GearSources agrees; the sample is 15 kills, so no rate is given). Confirmed in Forever
        -- 2026-11-30: forever.warcraftdb.com loot shows Darkmaster Gandling dropping it.
        id = "silent_fang", library = true, forever = "confirmed", itemQuality = 3, instance = { 289, "Scholomance" },
        icon = "inv_sword_41",
        name = "Silent Fang",
        short = "Silent Fang",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A one-handed sword that silences its target, dropped by Darkmaster Gandling in Scholomance.",
        steps = {
            { text = "Reach level 57.", auto = { level = 57 } },
            { text = "Loot Silent Fang from Darkmaster Gandling in Scholomance.", auto = { item = 13953, owned = { "Silent Fang" } } },
        },
        completeWith = { item = 13953, owned = { "Silent Fang" } },
        tips = {
            "Scholomance needs the {key_scholo:Skeleton Key}.",
            "It is a main-hand sword. Warriors, Paladins, Rogues, Hunters, Mages and Warlocks can use it. Learn One-Handed Swords before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 17104, checked 2026-10-25: epic Bind on Pickup two-hand axe, item level 76,
        -- requires level 60, equip: +34 attack power and 150 mana or 20 rage on a kill that gives experience
        -- (10 sec cooldown). Dropped by Ragnaros in Molten Core, 2.52% on Wowhead's tooltip (a sample of 119
        -- kills; GearSources agrees). Not in Forever's tables yet (Wowhead Forever has no page), so not marked
        -- confirmed.
        id = "spinal_reaper", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_axe_09",
        name = "Spinal Reaper",
        short = "Spinal Reaper",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A two-handed axe dropped by Ragnaros in Molten Core.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Spinal Reaper from Ragnaros in {map:mc:Molten Core}.", auto = { item = 17104, owned = { "Spinal Reaper" } } },
        },
        completeWith = { item = 17104, owned = { "Spinal Reaper" } },
        tips = {
            "Drop chance is about 2.5%, roughly 1 kill in 40.",
            "Warriors, Paladins, Hunters and Shamans can use this axe. Learn Two-Handed Axes before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 18842, checked 2026-10-25: epic Bind on Pickup two-hand staff, item level 70,
        -- requires level 60, +16 Stamina, +37 Intellect, +14 Spirit, equip: +1% spell crit and +40 spell
        -- power. Dropped by Golemagg the Incinerator in Molten Core (GearSources agrees; the sample is 22
        -- kills, so no rate is given). Not in Forever's tables yet (Wowhead Forever has no page), so not marked
        -- confirmed.
        id = "staff_of_dominance", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_staff_13",
        name = "Staff of Dominance",
        short = "Staff of Dominance",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A two-handed caster staff dropped by Golemagg the Incinerator in Molten Core.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Staff of Dominance from Golemagg the Incinerator in {map:mc:Molten Core}.", auto = { item = 18842, owned = { "Staff of Dominance" } } },
        },
        completeWith = { item = 18842, owned = { "Staff of Dominance" } },
        tips = {
            "Warriors, Hunters, Priests, Shamans, Druids, Mages and Warlocks can use it. Learn Staves before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 21452, checked 2026-10-25: epic Bind on Pickup two-hand staff, item level 72,
        -- requires level 60, +24 Stamina, +23 Intellect, +14 Spirit, equip: +60 spell power, +1% spell crit
        -- and +1% spell hit. Dropped by Ossirian the Unscarred in the Ruins of Ahn'Qiraj (GearSources agrees;
        -- the sample is 37 kills, so no rate is given). Not in Forever's tables yet (Wowhead Forever has no
        -- page), so not marked confirmed.
        id = "staff_of_the_ruins", library = true, itemQuality = 4, instance = { 509, "Ruins of Ahn'Qiraj" },
        icon = "inv_staff_12",
        name = "Staff of the Ruins",
        short = "Staff of the Ruins",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A two-handed caster staff dropped by Ossirian the Unscarred in the Ruins of Ahn'Qiraj.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Staff of the Ruins from Ossirian the Unscarred in the Ruins of Ahn'Qiraj.", auto = { item = 21452, owned = { "Staff of the Ruins" } } },
        },
        completeWith = { item = 21452, owned = { "Staff of the Ruins" } },
        tips = {
            "Warriors, Hunters, Priests, Shamans, Druids, Mages and Warlocks can use it. Learn Staves before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 9372, checked 2026-10-28: epic Bind on Pickup, Unique two-hand sword, item level
        -- 55, requires level 50, 108 to 163 damage, chance on hit: -15 Strength and 90 to 210 Shadow damage plus
        -- 125 over 15 sec. Created by Call of Sul'thraze, the Use of Jang'thraze the Protector (11086, Chief Ukorz
        -- Sandscalp, 10 of 60 kills on Wowhead) with Sang'thraze the Deflector (9379, Antu'sul, 14 of 97); both
        -- are Bind on Pickup and GearSources agrees on the bosses. The halves are used up when combined, so
        -- their steps also accept the finished sword. Not in Forever's tables yet, so not marked confirmed.
        id = "sulthraze", library = true, forever = "listed", itemQuality = 4, instance = { 209, "Zul'Farrak" },
        icon = "inv_sword_40",
        name = "Sul'thraze the Lasher",
        short = "Sul'thraze",
        category = "Epic Weapon", difficulty = "Moderate",
        timeEstimate = "Varies",
        note = "A two-handed sword forged from two blades dropped in Zul'Farrak.",
        steps = {
            { text = "Reach level 50.", auto = { level = 50 } },
            { text = "Loot Sang'thraze the Deflector from Antu'sul in Zul'Farrak.", auto = { item = { 9379, 9372 }, owned = { "Sang'thraze the Deflector", "Sul'thraze the Lasher" } } },
            { text = "Loot Jang'thraze the Protector from Chief Ukorz Sandscalp in Zul'Farrak.", auto = { item = { 11086, 9372 }, owned = { "Jang'thraze the Protector", "Sul'thraze the Lasher" } } },
            { text = "Use Jang'thraze to combine the two blades into Sul'thraze the Lasher.", auto = { item = 9372, owned = { "Sul'thraze the Lasher" } } },
        },
        completeWith = { item = 9372, owned = { "Sul'thraze the Lasher" } },
        tips = {
            "About 1 kill in 7 drops {item:9379:Sang'thraze the Deflector}, and about 1 in 6 drops {item:11086:Jang'thraze the Protector}.",
            "Both bind when picked up, so the same character has to loot both. Keep them in your bags, then use Jang'thraze.",
            "Warriors, Paladins and Hunters can use a two-handed sword. Learn Two-Handed Swords before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 6622, checked 2026-10-25: rare (blue) Bind on Equip main-hand sword, item level
        -- 63, requires level 58, chance on hit for +10 damage and +150 armor for 15 sec. A world drop with no
        -- single source: 102 creatures of level 56 to 63 are listed, with the best counts from the big bosses
        -- (kills seen on Wowhead: Onyxia 975 of 37,824, about 2.6%; Nefarian about 2.9%; Lord Kazzak about 4.3%;
        -- Azuregos about 1.8%), many Molten Core creatures, and the Sack and Chest of Spoils. The Forever item
        -- page exists with the same numbers.
        -- Forever 2026-12-09: back to listed: Forever has no record of it dropping yet.
        id = "sword_of_zeal", library = true, forever = "listed", itemQuality = 3,
        icon = "inv_sword_39",
        name = "Sword of Zeal",
        short = "Sword of Zeal",
        category = "Rare Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A rare one-handed sword that high-level raid bosses and elites can drop.",
        steps = {
            { text = "Reach level 58.", auto = { level = 58 } },
            { text = "Loot Sword of Zeal, a rare drop from level 56 to 63 creatures.", auto = { item = 6622, owned = { "Sword of Zeal" } } },
        },
        completeWith = { item = 6622, owned = { "Sword of Zeal" } },
        tips = {
            "About 100 creatures drop it. The best known sources are Onyxia (about 2.6%), Nefarian (about 2.9%), Lord Kazzak (about 4.3%) and Azuregos (about 1.8%), plus many {map:mc:Molten Core} creatures and the Sack of Spoils.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "It is a main-hand sword: Warriors, Paladins, Rogues, Hunters, Mages and Warlocks can use it. Learn One-Handed Swords before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 647, checked 2026-10-25: epic Bind on Equip two-hand sword, item level 57,
        -- requires level 52, chance on hit +200 Strength for 10 sec. No boss drops it: 108 ordinary
        -- creatures of level 52 to 60 are listed, each at a handful of drops (most in Stratholme,
        -- Scholomance, Blackrock Spire and Dire Maul).
        -- Forever 2026-12-09: confirmed, forever.warcraftdb.com loot shows it as a random drop (Wrath Hammer Construct in Blackrock Depths).
        id = "destiny", library = true, forever = "confirmed", itemQuality = 4,
        icon = "inv_sword_19",
        name = "Destiny",
        short = "Destiny",
        category = "Epic Weapon", difficulty = "Extreme",
        timeEstimate = "Varies",
        note = "A rare two-handed sword that any level 52 to 60 creature can drop. No boss has it.",
        steps = {
            { text = "Reach level 52.", auto = { level = 52 } },
            { text = "Loot Destiny, a rare drop from level 52 to 60 creatures.",
              auto = { item = 647, owned = { "Destiny" } } },
        },
        completeWith = { item = 647, owned = { "Destiny" } },
        tips = {
            "Over 100 creatures of level 52 to 60 drop it, none of them bosses. Most reports are from Stratholme, Scholomance, Blackrock Spire and Dire Maul, where you kill the most creatures at that level.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Paladins and Hunters can use it.",
        },
    },

    {
        -- Wowhead Classic item 17105, checked 2026-10-25: epic Bind on Pickup one-hand mace, item level 69,
        -- requires level 60, +10 Stamina, +10 Intellect, 5 mana per 5 sec, 25 spell power. Dropped by Garr
        -- in Molten Core (GearSources agrees). Not in Forever's tables yet, so not marked confirmed.
        id = "aurastone_hammer", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_hammer_05",
        name = "Aurastone Hammer",
        short = "Aurastone Hammer",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A one-handed mace for healers and casters, dropped by Garr in Molten Core.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Aurastone Hammer from Garr in {map:mc:Molten Core}.", auto = { item = 17105, owned = { "Aurastone Hammer" } } },
        },
        completeWith = { item = 17105, owned = { "Aurastone Hammer" } },
        tips = {
            "Warriors, Paladins, Rogues, Priests, Shamans and Druids can use it. Learn One-Handed Maces before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 13937, checked 2026-10-25: epic Bind on Pickup two-hand staff, item level 62,
        -- requires level 57, +30 Stamina, +20 Spirit, use: +20 Intellect to party members within 30 yards (10 min
        -- cooldown). Dropped by Darkmaster Gandling in Scholomance (GearSources agrees). Confirmed in Forever
        -- 2026-11-30: forever.warcraftdb.com loot shows Darkmaster Gandling dropping it.
        id = "headmasters_charge", library = true, forever = "confirmed", itemQuality = 4, instance = { 289, "Scholomance" },
        icon = "inv_jewelry_talisman_12",
        name = "Headmaster's Charge",
        short = "Headmaster's Charge",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A two-handed staff that buffs your party's Intellect, dropped by Darkmaster Gandling in Scholomance.",
        steps = {
            { text = "Reach level 57.", auto = { level = 57 } },
            { text = "Loot Headmaster's Charge from Darkmaster Gandling in Scholomance.", auto = { item = 13937, owned = { "Headmaster's Charge" } } },
        },
        completeWith = { item = 13937, owned = { "Headmaster's Charge" } },
        tips = {
            "Scholomance needs the {key_scholo:Skeleton Key}.",
            "Warriors, Hunters, Priests, Shamans, Druids, Mages and Warlocks can use it. Learn Staves before equipping it.",
        },
    },

    {
        -- Wowhead Forever item 1728, checked 2026-10-15. The item page does
        -- not list a source, so leave its acquisition source unknown.
        -- Forever 2026-12-09: back to listed: now in Forever's database, but no source is reported.
        id = "teebus", library = true, forever = "listed", itemQuality = 4,
        icon = "inv_sword_22",
        name = "Teebu's Blazing Longsword",
        short = "Teebu's Longsword",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A unique level-60 main-hand sword. Source unknown.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Collect Teebu's Blazing Longsword  |cff888888Source unknown|r",
              auto = { item = 1728, owned = { "Teebu's Blazing Longsword" } } },
        },
        completeWith = { item = 1728, owned = { "Teebu's Blazing Longsword" } },
        tips = {
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Paladins, Hunters, Rogues, Mages and Warlocks can use it. Learn One-Handed Swords before equipping it.",
        },
    },

    {
        -- Wowhead Classic spell 16994 (item 12784, plans item 12838), checked 2026-10-15. Ingredients
        -- are counted in the Materials drawer from the "Gather" steps.
        id = "arcanite_reaper", library = true, forever = "listed", itemQuality = 3,
        icon = "inv_axe_09",
        name = "Arcanite Reaper",
        short = "Arcanite Reaper",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Weeks",
        note = "A two-handed axe made by a Blacksmith. It needs Blacksmithing 300, the plans from Blackrock Spire and 20 Arcanite Bars.",
        steps = {
            { text = "Reach level 58.", auto = { level = 58 } },
            { text = "Reach Blacksmithing 300.", auto = { skill = { name = "Blacksmithing", rank = 300 } } },
            { text = "Loot Plans: Arcanite Reaper from Bannok Grimaxe in Blackrock Spire.", auto = { item = 12838 } },
            { text = "Gather 20 Arcanite Bars.", auto = { item = 12360, count = 20 } },
            { text = "Gather 6 Enchanted Leather.", auto = { item = 12810, count = 6 } },
            { text = "Gather 2 Dense Grinding Stones.", auto = { item = 12644, count = 2 } },
            { text = "Craft the Arcanite Reaper at an anvil.", auto = { item = 12784, owned = { "Arcanite Reaper" } } },
        },
        completeWith = { item = 12784, owned = { "Arcanite Reaper" } },
        tips = {
            "Alchemists make {item:12360:Arcanite Bars} from {item:12359:Thorium Bars} and {item:12363:Arcane Crystals}.",
            "Equipping the axe takes level 58 and the Two-Handed Axes skill: Warriors, Paladins, Hunters and Shamans can use it.",
        },
    },

    -- Added 2026-10-26 from Karl's list. Stats come from the Wowhead Classic tooltips, sources from
    -- GearSources and its warcraftdb cache (tools/.cache/warcraftdb). Those whose Forever loot matched were marked confirmed 2026-11-30.
    {
        -- Item 13401: rare (blue) Bind on Pickup one-hand mace, item level 61, requires level 56, chance on hit
        -- lowers all attributes of the target by 15 for 1 min. Dropped by Timmy the Cruel in Stratholme's living
        -- side (no drop chance listed). Confirmed in Forever 2026-11-30: forever.warcraftdb.com loot shows Timmy
        -- the Cruel dropping it.
        id = "cruel_hand_of_timmy", library = true, forever = "confirmed", itemQuality = 3, instance = { 329, "Stratholme" },
        icon = "inv_misc_bone_elfskull_01",
        name = "The Cruel Hand of Timmy",
        short = "Hand of Timmy",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A one-handed mace dropped by Timmy the Cruel in Stratholme.",
        steps = {
            { text = "Reach level 56.", auto = { level = 56 } },
            { text = "Loot The Cruel Hand of Timmy from Timmy the Cruel on the living side of Stratholme.", auto = { item = 13401, owned = { "The Cruel Hand of Timmy" } } },
        },
        completeWith = { item = 13401, owned = { "The Cruel Hand of Timmy" } },
        tips = {
            "Warriors, Paladins, Rogues, Priests, Shamans and Druids can use a one-handed mace. Learn Maces before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 13396, checked 2026-10-29: rare (blue) Bind on Pickup wand, item level 57, requires
        -- level 52, 70 to 131 Shadow damage, speed 1.80, equip: +14 shadow damage. Dropped by Skul (creature
        -- 10393), a level 58 rare elite on Stratholme's living side (GearSources agrees); Wowhead's sample is 1
        -- drop in 3 kills, too small for a rate. Spawn spots are from a Wowhead comment: Festival Lane and by Fras
        -- Siabi's shop near the living-side entrance. Confirmed in Forever 2026-11-30: forever.warcraftdb.com loot
        -- shows Skul dropping it.
        id = "skuls_ghastly_touch", library = true, forever = "confirmed", itemQuality = 3, instance = { 329, "Stratholme" },
        icon = "inv_misc_bone_elfskull_01",
        name = "Skul's Ghastly Touch",
        short = "Skul's Touch",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A shadow wand dropped by Skul, a rare creature on Stratholme's living side.",
        steps = {
            { text = "Reach level 52.", auto = { level = 52 } },
            { text = "Loot Skul's Ghastly Touch from Skul on the living side of Stratholme.", auto = { item = 13396, owned = { "Skul's Ghastly Touch" } } },
        },
        completeWith = { item = 13396, owned = { "Skul's Ghastly Touch" } },
        tips = {
            "Skul is a rare level 58 elite on the living side of Stratholme, so he is not always there. Players say he spawns in Festival Lane or by Fras Siabi's shop, near the living-side entrance.",
            "Players rate it highly for Warlocks and Shadow Priests.",
            "Priests, Mages and Warlocks can use a wand. Learn Wands before equipping it.",
        },
    },

    {
        -- Item 11923: rare (blue) Bind on Pickup main-hand mace, item level 57, requires level 52, equip: +31
        -- healing. From the Chest of The Seven in Blackrock Depths. Confirmed in Forever 2026-11-30:
        -- forever.warcraftdb.com loot shows it in the Chest of The Seven.
        id = "hammer_of_grace", library = true, forever = "confirmed", itemQuality = 3, instance = { 230, "Blackrock Depths" },
        icon = "inv_hammer_07",
        name = "The Hammer of Grace",
        short = "Hammer of Grace",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A healer's main-hand mace from the Chest of The Seven in Blackrock Depths.",
        steps = {
            { text = "Reach level 52.", auto = { level = 52 } },
            { text = "Loot The Hammer of Grace from the Chest of The Seven in Blackrock Depths.", auto = { item = 11923, owned = { "The Hammer of Grace" } } },
        },
        completeWith = { item = 11923, owned = { "The Hammer of Grace" } },
        tips = {
            "Defeat The Seven to open their chest.",
            "Warriors, Paladins, Rogues, Priests, Shamans and Druids can use a main-hand mace. Learn Maces before equipping it.",
        },
    },

    {
        -- Item 11920: rare (blue) Bind on Pickup main-hand axe, item level 56, requires level 51, chance on hit
        -- steals 45 life. From the Chest of The Seven in Blackrock Depths. Confirmed in Forever 2026-11-30:
        -- forever.warcraftdb.com loot shows it in the Chest of The Seven.
        id = "wraith_scythe", library = true, forever = "confirmed", itemQuality = 3, instance = { 230, "Blackrock Depths" },
        icon = "inv_axe_13",
        name = "Wraith Scythe",
        short = "Wraith Scythe",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A main-hand axe from the Chest of The Seven in Blackrock Depths.",
        steps = {
            { text = "Reach level 51.", auto = { level = 51 } },
            { text = "Loot Wraith Scythe from the Chest of The Seven in Blackrock Depths.", auto = { item = 11920, owned = { "Wraith Scythe" } } },
        },
        completeWith = { item = 11920, owned = { "Wraith Scythe" } },
        tips = {
            "Defeat The Seven to open their chest.",
            "Warriors, Paladins, Hunters and Shamans can use a main-hand axe. Learn Axes before equipping it.",
        },
    },

    {
        -- Item 22254: rare (blue) Bind on Pickup wand, item level 57, requires level 52, +6 Intellect, equip: 2
        -- mana per 5 sec and +9 healing. Watchman Doomgrip in Blackrock Depths 0.75%, Warbringer Construct 0.09%,
        -- Dark Coffer 0.3%, Secret Safe (warcraftdb). Confirmed in Forever 2026-11-30: forever.warcraftdb.com loot
        -- shows Watchman Doomgrip dropping it.
        id = "wand_of_eternal_light", library = true, forever = "confirmed", itemQuality = 3, instance = { 230, "Blackrock Depths" },
        icon = "inv_wand_02",
        name = "Wand of Eternal Light",
        short = "Eternal Light",
        category = "Rare Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A healer's wand dropped by Watchman Doomgrip in Blackrock Depths.",
        steps = {
            { text = "Reach level 52.", auto = { level = 52 } },
            { text = "Loot Wand of Eternal Light from Watchman Doomgrip in Blackrock Depths.", auto = { item = 22254, owned = { "Wand of Eternal Light" } } },
        },
        completeWith = { item = 22254, owned = { "Wand of Eternal Light" } },
        tips = {
            "Drop chance is under 1%.",
            "Warbringer Constructs, Dark Coffers and the Secret Safe in Blackrock Depths can also hold it, even more rarely.",
            "Priests, Mages and Warlocks can use a wand. Learn Wands before equipping it.",
        },
    },

    {
        -- Item 17705: rare (blue) Bind on Pickup, Unique-Equipped one-hand sword, item level 53, chance on hit
        -- grants an extra attack. A choice reward from Corruption of Earth and Seed (quests 7064 and 7065), the
        -- Princess Theradras quest for Maraudon. Confirmed in Forever 2026-11-30: forever.warcraftdb.com loot shows
        -- it as the reward for Corruption of Earth and Seed.
        id = "thrash_blade", library = true, forever = "confirmed", itemQuality = 3, instance = { 349, "Maraudon" },
        icon = "inv_sword_36",
        name = "Thrash Blade",
        short = "Thrash Blade",
        category = "Rare Weapon", difficulty = "Moderate",
        timeEstimate = "Varies",
        note = "A one-handed sword you choose as the reward for Corruption of Earth and Seed in Maraudon.",
        steps = {
            { text = "Complete 'Corruption of Earth and Seed' and choose Thrash Blade.", auto = { item = 17705, owned = { "Thrash Blade" } } },
        },
        completeWith = { item = 17705, owned = { "Thrash Blade" } },
        tips = {
            "Defeat Princess Theradras, the last boss of Maraudon, then turn the quest in at Desolace.",
            "Warriors, Paladins, Rogues, Hunters, Mages and Warlocks can use a one-handed sword. Learn Swords before equipping it.",
        },
    },

    {
        -- Item 11902: Bind on Pickup one-hand sword, item level 56, no level requirement, chance on hit deals Nature
        -- damage. A choice reward from quest 3962, the end of a 13 quest chain (ids and order from the Questie
        -- database in research_notes; Wowhead's Forever page lists the same series, read 2026-12-29). Uncommon on
        -- Classic Era; Forever made it rare with more damage (GearData). Spots and hints: wowhandbook.com's Forever
        -- guide and player comments, 2026-12-29. ForeverChanges and Wowhead list Linken selling it on Forever;
        -- whether that needs the chain is unknown. Steps are saved by position.
        id = "linkens_sword", library = true, forever = "updated", itemQuality = (select(4, GetBuildInfo()) or 0) >= 16000 and 3 or 2,
        icon = "inv_sword_39",
        name = "Linken's Sword of Mastery",
        short = "Linken's Sword",
        category = (select(4, GetBuildInfo()) or 0) >= 16000 and "Rare Weapon" or "Uncommon Weapon", difficulty = "Hard",
        timeEstimate = "Days",
        note = "A one-handed sword from Linken's quest chain in Un'Goro Crater, which visits Winterspring, Feralas, Tanaris and Felwood.",
        foreverNote = "Now a rare sword in Forever, with more damage (uncommon on Classic Era).",
        steps = {
            { text = "Reach level 47.", auto = { level = 47 } },
            { text = "Accept 'It's a Secret to Everybody' at A Wrecked Raft in Un'Goro Crater and find A Small Pack underwater.",
              auto = { quest = 3844 } },
            { text = "Bring the pack's contents to Linken at Marshal's Refuge.", auto = { quest = 3845 } },
            { text = "Take Linken's sword to Donova Snowden in Winterspring.", auto = { quest = 3908 } },
            { text = "Collect Evoroot in northern Feralas and trade it to Gregan Brewspewer for {item:11243:Videre Elixir}.",
              auto = { item = 11243, quest = 3909 } },
            { text = "Complete 'The Videre Elixir' with Donova Snowden.", auto = { quest = 3909 } },
            { text = "Drink a Videre Elixir at the graveyard outside Gadgetzan and complete 'Meet at the Grave' with Gaeriyan.",
              auto = { quest = 3912 } },
            { text = "Return to life and complete 'A Grave Situation' at A Conspicuous Gravestone.", auto = { quest = 3913 } },
            { text = "Complete 'Linken's Sword' with Linken.", auto = { quest = 3914 } },
            { text = "Complete 'A Gnome's Assistance' with J.D. Collie.", auto = { quest = 3941 } },
            { text = "Complete 'Linken's Memory' with Eridan Bluewind in Felwood.", auto = { quest = 3942 } },
            { text = "Complete 'Silver Heart' with 11 Silvery Claws and 1 Irontree Heart.", auto = { quest = 4084 } },
            { text = "Summon Aquementas at the stone circle past Lost Rigger Cove in Tanaris to get {item:11522:Silver Totem of Aquementas}.",
              auto = { item = 11522, quest = 4005 } },
            { text = "Complete 'Aquementas' with J.D. Collie.", auto = { quest = 4005 } },
            { text = "Complete 'Linken's Adventure' with Linken.", auto = { quest = 3961 } },
            { text = "Defeat Blazerunner on Fire Plume Ridge and take {item:11179:Golden Flame} from the chest in his cave.",
              auto = { item = 11179, quest = 3962 } },
            { text = "Complete 'It's Dangerous to Go Alone' and choose Linken's Sword of Mastery.",
              auto = { item = 11902, owned = { "Linken's Sword of Mastery" } } },
        },
        completeWith = { item = 11902, owned = { "Linken's Sword of Mastery" } },
        tips = {
            "You choose one reward: the sword or {item:11904:Spirit of Aquementas}, a caster off-hand. {item:11905:Linken's Boomerang} comes with either.",
            "Evoroot grows in the Ruins of Ravenwind (44.5, 10.2). Buy Bait from Gregan Brewspewer and use it near Miblon Snarltooth to clear the way.",
            "Drinking the elixir kills you. Speak with Gaeriyan as a ghost before you return to life.",
            "Silvery Claws drop from wolves and bears in Felwood. The Irontree Heart drops from Irontree Wanderers and Stompers in Irontree Woods.",
            "The stone circle is on the eastern peninsula (70.3, 49.9). Stay inside it until Aquementas attacks. Leave early and you may miss the totem.",
            "The totem goes in your off hand and removes Blazerunner's protective aura. You can swap your weapons back during the fight.",
            "Blazerunner is a level 56 elite. Bring a friend or two, or be level 55 or higher to try him alone.",
            "Unconfirmed: in Forever, Linken may also sell the sword for about 20 gold.",
            "Warriors, Paladins, Rogues, Hunters, Mages and Warlocks can use it. Learn One-Handed Swords before equipping it.",
        },
    },

    {
        -- Item 19861: epic Bind on Pickup wand, item level 68, requires level 60, equip: +18 spell power.
        -- Dropped by Hakkar in Zul'Gurub (no drop chance listed).
        id = "touch_of_chaos", library = true, itemQuality = 4, instance = { 309, "Zul'Gurub" },
        icon = "inv_wand_09",
        name = "Touch of Chaos",
        short = "Touch of Chaos",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A wand dropped by Hakkar in Zul'Gurub.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Touch of Chaos from Hakkar in Zul'Gurub.", auto = { item = 19861, owned = { "Touch of Chaos" } } },
        },
        completeWith = { item = 19861, owned = { "Touch of Chaos" } },
        tips = {
            "Priests, Mages and Warlocks can use a wand. Learn Wands before equipping it.",
        },
    },

    {
        -- Item 17075: epic Bind on Pickup, Unique one-hand sword, item level 74, requires level 60, chance on
        -- hit deals a fatal wound for 240 damage. Dropped by Onyxia, 8% (warcraftdb).
        id = "viskag", library = true, itemQuality = 4, instance = { 249, "Onyxia's Lair" },
        icon = "inv_sword_18",
        name = "Vis'kag the Bloodletter",
        short = "Vis'kag",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A one-handed sword dropped by Onyxia.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Vis'kag the Bloodletter from Onyxia in Onyxia's Lair.", auto = { item = 17075, owned = { "Vis'kag the Bloodletter" } } },
        },
        completeWith = { item = 17075, owned = { "Vis'kag the Bloodletter" } },
        tips = {
            "Drop chance is about 8%, roughly 1 kill in 12.",
            "Warriors, Paladins, Rogues, Hunters, Mages and Warlocks can use a one-handed sword. Learn Swords before equipping it.",
        },
    },

    {
        -- Item 19321: epic Bind on Pickup, Unique shield, item level 65, requires level 60, 2468 armor, 44
        -- block, +15 Stamina, equip: +27 block value. Sold for gold by both factions' Alterac Valley supply
        -- officers (79 gold 53 silver): Thanthaldis Snowgleam and Gaelden Hammersmith (Alliance), Jekyll
        -- Flandring and Grunnda Wolfheart (Horde). The standing is not in the source data; Exalted is from
        -- memory, so verify in game. Forever's tables list an updated version (item level 60, +14 Stamina).
        -- Forever 2026-12-09: listed, Forever's item page lists Jekyll Flandring in Alterac Mountains as its vendor; steps unchecked.
        id = "immovable_object", library = true, forever = "listed", itemQuality = 4,
        icon = "spell_frost_chillingarmor",
        name = "The Immovable Object",
        short = "Immovable Object",
        category = "PvP", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "A tanking shield bought with gold from the Alterac Valley supply officer, once you are Exalted.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Reach Exalted with the {pvp_av_alliance:Stormpike Guard} or {pvp_av_horde:Frostwolf Clan}.", auto = { rep = { faction = { 730, 729 }, standing = 8 } } },
            { text = "Buy The Immovable Object from your faction's Alterac Valley supply officer.", auto = { item = 19321, owned = { "The Immovable Object" } } },
        },
        completeWith = { item = 19321, owned = { "The Immovable Object" } },
        tips = {
            "Play Alterac Valley and turn in armor scraps, blood and crystals between matches to earn reputation.",
            "It costs about 79 gold 53 silver. Alliance buy it from Thanthaldis Snowgleam outside Alterac Valley or Gaelden Hammersmith inside. Horde buy it from Jekyll Flandring outside or Grunnda Wolfheart inside.",
            "Warriors, Paladins and Shamans can use a shield.",
        },
    },

    {
        -- Item 19324: epic Bind on Pickup, Unique one-hand dagger, item level 65, requires level 60, chance on
        -- hit wounds for 200 to 300 damage and lowers Intellect by 25 for 30 sec. Sold by the same four Alterac
        -- Valley supply officers (125 gold 66 silver). Exalted is from memory, so verify in game. Forever's
        -- tables list an updated version (item level 60, requires level 55).
        -- Forever 2026-12-09: listed, Forever's item page lists Jekyll Flandring in Alterac Mountains as its vendor; steps unchecked.
        id = "lobotomizer", library = true, forever = "listed", itemQuality = 4,
        icon = "inv_sword_29",
        name = "The Lobotomizer",
        short = "Lobotomizer",
        category = "PvP", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "A one-handed dagger bought with gold from the Alterac Valley supply officer, once you are Exalted.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Reach Exalted with the {pvp_av_alliance:Stormpike Guard} or {pvp_av_horde:Frostwolf Clan}.", auto = { rep = { faction = { 730, 729 }, standing = 8 } } },
            { text = "Buy The Lobotomizer from your faction's Alterac Valley supply officer.", auto = { item = 19324, owned = { "The Lobotomizer" } } },
        },
        completeWith = { item = 19324, owned = { "The Lobotomizer" } },
        tips = {
            "Play Alterac Valley and turn in armor scraps, blood and crystals between matches to earn reputation.",
            "It costs about 125 gold 66 silver. Alliance buy it from Thanthaldis Snowgleam outside Alterac Valley or Gaelden Hammersmith inside. Horde buy it from Jekyll Flandring outside or Grunnda Wolfheart inside.",
            "Every class except Paladins can use a dagger. Learn Daggers before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 19323, checked 2026-10-28: epic Bind on Pickup, Unique two-hand mace, item level
        -- 65, requires level 60, 175 to 292 damage, +19 Strength, +15 Stamina, equip: +2% critical strike,
        -- chance on hit: stuns for 1 sec. Sold by the same four Alterac Valley supply officers (156 gold 49
        -- silver). Exalted is from memory, so verify in game. Forever's tables list an updated version (item
        -- level 60, requires level 55, +18 Strength, +17 Stamina).
        -- Forever 2026-12-09: listed, Forever's item page lists Jekyll Flandring in Alterac Mountains as its vendor; steps unchecked.
        id = "unstoppable_force", library = true, forever = "listed", itemQuality = 4,
        icon = "inv_hammer_13",
        name = "The Unstoppable Force",
        short = "Unstoppable Force",
        category = "PvP", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "A two-handed mace bought with gold from the Alterac Valley supply officer, once you are Exalted.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Reach Exalted with the {pvp_av_alliance:Stormpike Guard} or {pvp_av_horde:Frostwolf Clan}.", auto = { rep = { faction = { 730, 729 }, standing = 8 } } },
            { text = "Buy The Unstoppable Force from your faction's Alterac Valley supply officer.", auto = { item = 19323, owned = { "The Unstoppable Force" } } },
        },
        completeWith = { item = 19323, owned = { "The Unstoppable Force" } },
        tips = {
            "Play Alterac Valley and turn in armor scraps, blood and crystals between matches to earn reputation.",
            "It costs about 156 gold 49 silver. Alliance buy it from Thanthaldis Snowgleam outside Alterac Valley or Gaelden Hammersmith inside. Horde buy it from Jekyll Flandring outside or Grunnda Wolfheart inside.",
            "Warriors, Paladins, Shamans and Druids can use a two-handed mace. Learn Two-Handed Maces before equipping it.",
        },
    },

    {
        -- Item 19108: rare (blue) Bind on Pickup wand, item level 63, equip: +16 Frost spell damage. A choice
        -- reward from Hero of the Stormpike (8271), Hero of the Frostwolf (8272), The Legend of Korrak (7181)
        -- and Korrak the Bloodrager (7202), all in Alterac Valley (warcraftdb). Confirmed in Forever 2026-11-17: forever.warcraftdb.com
        -- shows the same four quests offering it.
        id = "wand_of_biting_cold", library = true, forever = "confirmed", itemQuality = 3,
        icon = "inv_wand_01",
        name = "Wand of Biting Cold",
        short = "Biting Cold",
        category = "PvP", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A Frost wand you choose as a quest reward in Alterac Valley.",
        steps = {
            { text = "Complete an Alterac Valley quest that offers Wand of Biting Cold and choose it.", auto = { item = 19108, owned = { "Wand of Biting Cold" } } },
        },
        completeWith = { item = 19108, owned = { "Wand of Biting Cold" } },
        tips = {
            "It is a choice reward from 'Hero of the Stormpike' (Alliance), 'Hero of the Frostwolf' (Horde), 'The Legend of Korrak' and 'Korrak the Bloodrager'.",
            "Priests, Mages and Warlocks can use a wand. Learn Wands before equipping it.",
        },
    },

    {
        -- Item 13047: rare (blue) Bind on Equip two-hand mace, item level 58, requires level 53, +14 Strength,
        -- +21 Stamina, +12 Spirit. A world drop: 675 creatures listed, no boss (warcraftdb).
        -- Forever 2026-12-09: confirmed, forever.warcraftdb.com loot shows it as a random drop (Risen Guard in Scholomance).
        id = "twig_of_the_world_tree", library = true, forever = "confirmed", itemQuality = 3,
        icon = "inv_mace_13",
        name = "Twig of the World Tree",
        short = "World Tree Twig",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A rare two-handed mace that many high-level creatures can drop. No boss has it.",
        steps = {
            { text = "Reach level 53.", auto = { level = 53 } },
            { text = "Loot Twig of the World Tree, a rare world drop.", auto = { item = 13047, owned = { "Twig of the World Tree" } } },
        },
        completeWith = { item = 13047, owned = { "Twig of the World Tree" } },
        tips = {
            "Many creatures near its level drop it, never a boss.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Paladins, Shamans and Druids can use a two-handed mace. Learn Two-Handed Maces before equipping it.",
        },
    },

    {
        -- Forever's healer legendary. Steps from Wowhead's walkthrough (guide updated 2026-12-11, sent by
        -- Karl); every item, NPC and quest id below comes from the guide's own Wowhead links. Stage items:
        -- 266151 Twisted Bough of the World Tree (Nythus the Dreambound, Hyjal Summit), 266152 Bough of the
        -- World Tree, 266153 Taldramir. Parts 1 to 3 and the vessels are confirmed in game; Archimonde's
        -- Fall, the ritual and The Wild King step are datamined. Quest steps tick from the quest or from the
        -- item it gives. The old single "Collect" step is now the last step (Core.lua remaps its saved
        -- tick, bossSteps20261211). Stage 2's name is inside stage 1's, so it is matched by item id only.
        -- The NPCs and the two places are in Npcs.lua.
        id = "taldramir", library = true, forever = "new", needs = "forever", itemQuality = 5,
        icon = "inv_staff_13",
        name = "Taldramir, the Whispering Wood",
        short = "Taldramir",
        category = "Legendary Weapon", difficulty = "Very Hard",
        timeEstimate = "1-2 Months",
        note = "A healer legendary staff for Priests, Shamans and Druids. It starts with a staff from Nythus the Dreambound in Hyjal Summit and needs six crafted vessels and a raid.",
        foreverNote = "Unconfirmed: the steps after the six vessels come from datamining and may change.",
        steps = {
            { text = "Loot {item:266151:Twisted Bough of the World Tree} from Nythus the Dreambound in {map:hyjal_summit:Hyjal Summit}, then equip it.",
              auto = { item = 266151, owned = { "Twisted Bough of the World Tree" } } },
            { text = "Complete {quest:94859:Saturated Power} from the inn in Mount Hyjal: find the {item:266217:Seed of the World Tree} in the {map:well_of_eternity:Well of Eternity}, under Nordrassil.",
              auto = { quest = 94859, item = 266217 } },
            { text = "Complete {quest:94874:Communing with Dreamers}: use Commune on the Slumbering Druids in the {map:barrow_dens:Stormrage Barrow Dens}, Moonglade.",
              auto = { quest = 94874 } },
            { text = "Complete {quest:95013:The Book Thief} to recover {item:267307:Wisp Rituals and You}.",
              auto = { quest = 95013, item = 267307 } },
            { text = "Complete {quest:95249:Make a Deal} with {npc:258912:Elaren Stargrove} for {item:267309:Elaren's Ritual Notes}.",
              auto = { quest = 95249, item = 267309 } },
            { text = "Fill the staff with moonlight and cleanse it to get {item:266152:Bough of the World Tree}.",
              auto = { item = 266152 } },
            { text = "Get {item:266144:Blessed Moonwell Water} from an Alchemist (300): {item:266138:Peculiar Fungus}, 12 {item:13468:Black Lotus} and 32 {item:13463:Dreamfoil}. Its quest starts with {npc:259585:Master Mycologist Shurome} in Felwood.",
              auto = { item = 266144, owned = { "Blessed Moonwell Water" } } },
            { text = "Get a {item:266145:Dark Iron Brazier} from a Blacksmith (300): {item:266139:Incendius' Fury}, 12 {item:12360:Arcanite Bar} and 8 {item:11371:Dark Iron Bar}. Its quest starts with {npc:259901:Igthar Forgefury} in the Burning Steppes.",
              auto = { item = 266145, owned = { "Dark Iron Brazier" } } },
            { text = "Get a {item:266146:Wisplight Lantern} from an Enchanter (300): {item:266140:Scholomance Ritual Candle}, 12 {item:20725:Nexus Crystal} and 8 {item:16203:Greater Eternal Essence}. Its quest starts with {npc:259908:Naia Moonsong} in Winterspring.",
              auto = { item = 266146, owned = { "Wisplight Lantern" } } },
            { text = "Get a {item:266147:Moongazer's Lens} from an Engineer (300): {item:266141:Radiant Power Crystal}, 12 {item:16006:Delicate Arcanite Converter}, 4 {item:16000:Thorium Tube} and 5 {item:7191:Fused Wiring}. Its quest starts with {npc:249235:Kaylaena Springwhisper} in Mount Hyjal.",
              auto = { item = 266147, owned = { "Moongazer's Lens" } } },
            { text = "Get {item:266149:Drums of Glory} from a Leatherworker (300): {item:266142:Smoldering Hide of the Beast}, 12 {item:15407:Cured Rugged Hide} and 48 {item:8170:Rugged Leather}. Its quest starts with {npc:259909:Or'kug} in the Burning Steppes.",
              auto = { item = 266149, owned = { "Drums of Glory" } } },
            { text = "Get a {item:266150:Shroud of Stars} from a Tailor (300): {item:266143:Hexxed Cloth}, 12 {item:14342:Mooncloth} and 32 {item:14048:Bolt of Runecloth}, sewn at any moonwell.",
              auto = { item = 266150, owned = { "Shroud of Stars" } } },
            { text = "Defeat Archimonde in Archimonde's Fall, a solo battle in Mount Hyjal.",
              auto = { boss = "Archimonde" } },
            { text = "Perform the ritual with {npc:258912:Elaren Stargrove} in the {map:barrow_dens:Stormrage Barrow Dens} to get {item:271789:Nordrassil's Hope}.",
              auto = { item = 271789, owned = { "Nordrassil's Hope" } } },
            { text = "Defeat The Wild King in {map:hyjal_summit:Hyjal Summit} with {item:271789:Nordrassil's Hope} in your bags." },
            { text = "Awaken {item:266153:Taldramir, the Whispering Wood}.",
              auto = { item = 266153, owned = { "Taldramir, the Whispering Wood" } } },
        },
        completeWith = { item = 266153, owned = { "Taldramir, the Whispering Wood" } },
        tips = {
            "Requires level 60. Only Priests, Shamans and Druids can earn it so far.",
            "Bring water breathing for the Well of Eternity.",
            "The six vessels need crafters with 300 skill. Pick up their Letters of Recommendation from the profession vendors at the Azeroth Commerce Authority camp in Redridge Mountains (Alliance) or Durotar Supply and Logistics outside the Crossroads (Horde).",
            "Each crafter also finishes a short quest for the vessel's rare reagent, such as a dungeon drop or a puzzle.",
        },
    },

    {
        -- Wowhead Classic item 870, checked 2026-10-28: epic Bind on Equip two-hand axe, item level 40, requires
        -- level 35, 93 to 141 damage, chance on hit: 155 to 197 Fire damage plus 24 over 6 sec. A world drop from
        -- level 40 to 43 creatures: 33 listed, no boss, each at a tiny rate (Grimtotem Naturalist in Feralas, 1 of
        -- 321 kills). Not in Forever's tables yet, so not marked confirmed.
        id = "fiery_war_axe", library = true, forever = "listed", itemQuality = 4,
        icon = "inv_axe_02",
        name = "Fiery War Axe",
        short = "Fiery War Axe",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "An epic two-handed axe that level 40 to 43 creatures can drop. No boss has it.",
        steps = {
            { text = "Reach level 35.", auto = { level = 35 } },
            { text = "Loot Fiery War Axe, a rare world drop from level 40 to 43 creatures.", auto = { item = 870, owned = { "Fiery War Axe" } } },
        },
        completeWith = { item = 870, owned = { "Fiery War Axe" } },
        tips = {
            "About 30 creatures of level 40 to 43 have dropped it, none of them bosses, such as the Grimtotem in Feralas and the scalebanes in Swamp of Sorrows.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Paladins, Hunters and Shamans can use a two-handed axe. Learn Two-Handed Axes before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 944, checked 2026-11-02: epic Bind on Equip two-hand staff, item level 61, requires
        -- level 56, 147 to 221 damage, +20 Fire and Frost resistance, equip: +36 Fire and +36 Frost damage. A
        -- world drop: 462 creatures listed on warcraftdb (levels 56 to 63, 332 of them elite, including Azuregos
        -- and a few other world bosses), each at a tiny rate. Not in Forever's tables yet, so not marked confirmed.
        id = "elemental_mage_staff", library = true, forever = "listed", itemQuality = 4,
        icon = "inv_staff_07",
        name = "Elemental Mage Staff",
        short = "Elemental Mage Staff",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "An epic staff that level 56 to 63 creatures can drop, mostly elites.",
        steps = {
            { text = "Reach level 56.", auto = { level = 56 } },
            { text = "Loot Elemental Mage Staff, a rare world drop from level 56 to 63 creatures.", auto = { item = 944, owned = { "Elemental Mage Staff" } } },
        },
        completeWith = { item = 944, owned = { "Elemental Mage Staff" } },
        tips = {
            "About 460 creatures have dropped it, mostly elites, such as the Alterac Yetis and the Ancient Core Hounds in Molten Core.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Hunters, Priests, Shamans, Druids, Mages and Warlocks can use it. Learn Staves before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 2243, checked 2026-10-29: epic Bind on Equip, Unique one-hand mace, item level 62,
        -- requires level 57, 50 to 94 damage, speed 1.60, +13 Intellect, +10 Spirit, chance on hit: the next spell
        -- cast within 4 sec is instant. A world drop: Wowhead lists no creature and GearSources agrees. Comments
        -- report it from trash in Molten Core and Stratholme and from a Chillwind in Winterspring, with no rate.
        -- Not in Forever's tables yet, so not marked confirmed.
        id = "hand_of_edward_the_odd", library = true, forever = "listed", itemQuality = 4,
        icon = "inv_mace_14",
        name = "Hand of Edward the Odd",
        short = "Hand of Edward",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "An epic one-handed mace that high-level creatures can drop. No boss has it.",
        steps = {
            { text = "Reach level 57.", auto = { level = 57 } },
            { text = "Loot Hand of Edward the Odd, a very rare world drop.", auto = { item = 2243, owned = { "Hand of Edward the Odd" } } },
        },
        completeWith = { item = 2243, owned = { "Hand of Edward the Odd" } },
        tips = {
            "It is a world drop with no listed source. Players have found it on trash in {map:mc:Molten Core} and Stratholme and on a Chillwind in Winterspring.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Players say it procs rarely.",
            "Warriors, Paladins, Rogues, Priests, Shamans and Druids can use it. Learn One-Handed Maces before equipping it. Players rate it highest for Paladins and Shamans.",
        },
    },

    {
        -- Wowhead Classic item 873, checked 2026-10-29: epic Bind on Equip two-hand staff, item level 40, requires
        -- level 35, 119 to 180 damage, speed 3.70, +11 Intellect, +11 Spirit, equip: +26 spell damage and healing.
        -- A world drop: Wowhead lists 28 creatures of level 28 to 43 (all but a few between 39 and 43), a dozen of
        -- them in Stranglethorn Vale, the rest in Scarlet Monastery, Gnomeregan, Razorfen Downs, Badlands, Desolace,
        -- Tanaris, Ashenvale and others; each is one drop in hundreds of kills. GearSources calls it a world drop.
        -- Wowhead has no comments. Not in Forever's tables yet, so not marked confirmed.
        id = "staff_of_jordan", library = true, forever = "listed", itemQuality = 4,
        icon = "inv_staff_13",
        name = "Staff of Jordan",
        short = "Staff of Jordan",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "An epic two-handed caster staff that level 39 to 43 creatures can drop. No boss has it.",
        steps = {
            { text = "Reach level 35.", auto = { level = 35 } },
            { text = "Loot Staff of Jordan, a very rare world drop.", auto = { item = 873, owned = { "Staff of Jordan" } } },
        },
        completeWith = { item = 873, owned = { "Staff of Jordan" } },
        tips = {
            "About 28 creatures have dropped it, mostly level 39 to 43. Wowhead's list leans on Stranglethorn Vale (Skullsplitters, Bloodsail pirates, Elder Mistvale Gorillas), and Scarlet Monastery, Gnomeregan and Razorfen Downs add some.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Hunters, Priests, Shamans, Druids, Mages and Warlocks can use a staff. Learn Staves before equipping it.",
        },
    },

    {
        -- Item 13006: rare (blue) Bind on Equip main-hand mace, item level 62, requires level 57, +10 Strength,
        -- +10 Stamina. A world drop: 402 creatures listed, no boss (warcraftdb).
        id = "mass_of_mcgowan", library = true, forever = "listed", itemQuality = 3,
        icon = "inv_hammer_17",
        name = "Mass of McGowan",
        short = "Mass of McGowan",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A rare main-hand mace that many high-level creatures can drop. No boss has it.",
        steps = {
            { text = "Reach level 57.", auto = { level = 57 } },
            { text = "Loot Mass of McGowan, a rare world drop.", auto = { item = 13006, owned = { "Mass of McGowan" } } },
        },
        completeWith = { item = 13006, owned = { "Mass of McGowan" } },
        tips = {
            "Many creatures near its level drop it, never a boss.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Paladins, Rogues, Priests, Shamans and Druids can use a main-hand mace. Learn Maces before equipping it.",
        },
    },

    {
        -- Item 1721: rare (blue) Bind on Equip main-hand mace, item level 54, requires level 49, +5 Strength,
        -- +11 Stamina. A world drop: 573 creatures listed, no boss (warcraftdb).
        id = "viking_warhammer", library = true, forever = "listed", itemQuality = 3,
        icon = "inv_hammer_09",
        name = "Viking Warhammer",
        short = "Viking Warhammer",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A rare main-hand mace that many creatures around level 50 can drop. No boss has it.",
        steps = {
            { text = "Reach level 49.", auto = { level = 49 } },
            { text = "Loot Viking Warhammer, a rare world drop.", auto = { item = 1721, owned = { "Viking Warhammer" } } },
        },
        completeWith = { item = 1721, owned = { "Viking Warhammer" } },
        tips = {
            "Many creatures near its level drop it, never a boss.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Paladins, Rogues, Priests, Shamans and Druids can use a main-hand mace. Learn Maces before equipping it.",
        },
    },

    {
        -- Item 1979: epic Bind on Equip shield, item level 50, requires level 45, 1937 armor, 34 block, +10
        -- Strength, +15 Stamina, 3% chance when struck to add 150 armor for 20 sec. A world drop: 429
        -- creatures listed, no boss (warcraftdb).
        id = "wall_of_the_dead", library = true, forever = "listed", itemQuality = 4,
        icon = "inv_shield_02",
        name = "Wall of the Dead",
        short = "Wall of the Dead",
        category = "Epic Weapon", difficulty = "Extreme",
        timeEstimate = "Varies",
        note = "A rare epic shield that many creatures around level 45 to 50 can drop. No boss has it.",
        steps = {
            { text = "Reach level 45.", auto = { level = 45 } },
            { text = "Loot Wall of the Dead, a rare world drop.", auto = { item = 1979, owned = { "Wall of the Dead" } } },
        },
        completeWith = { item = 1979, owned = { "Wall of the Dead" } },
        tips = {
            "Many creatures near its level drop it, never a boss.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Paladins and Shamans can use a shield.",
        },
    },

    {
        -- Item 1168: epic Bind on Equip shield, item level 59, requires level 54, 2256 armor, 40 block, +10
        -- Fire and Shadow resistance; when struck, 3% chance to steal 35 life and 1% chance for 75 to 125
        -- Fire damage to nearby enemies. A world drop: 629 creatures listed, no boss (warcraftdb).
        id = "skullflame_shield", library = true, forever = "listed", itemQuality = 4,
        icon = "inv_shield_01",
        name = "Skullflame Shield",
        short = "Skullflame Shield",
        category = "Epic Weapon", difficulty = "Extreme",
        timeEstimate = "Varies",
        note = "A rare epic shield that many high-level creatures can drop. No boss has it.",
        steps = {
            { text = "Reach level 54.", auto = { level = 54 } },
            { text = "Loot Skullflame Shield, a rare world drop.", auto = { item = 1168, owned = { "Skullflame Shield" } } },
        },
        completeWith = { item = 1168, owned = { "Skullflame Shield" } },
        tips = {
            "Many creatures near its level drop it, never a boss.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Paladins and Shamans can use a shield.",
        },
    },

    {
        -- Item 18680: rare (blue) Bind on Pickup bow, item level 61, requires level 56, +11 Agility. Shared loot of
        -- six Scholomance bosses: Doctor Theolen Krastinov, Instructor Malicia, Lady Illucia Barov, Lord Alexei
        -- Barov, Lorekeeper Polkelt and The Ravenian (warcraftdb, no drop chances listed). Confirmed in Forever
        -- 2026-11-30: forever.warcraftdb.com loot shows the same Scholomance bosses dropping it.
        id = "ancient_bone_bow", library = true, forever = "confirmed", itemQuality = 3, instance = { 289, "Scholomance" },
        icon = "inv_weapon_bow_08",
        name = "Ancient Bone Bow",
        short = "Ancient Bone Bow",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A bow that several bosses in Scholomance can drop.",
        steps = {
            { text = "Reach level 56.", auto = { level = 56 } },
            { text = "Loot Ancient Bone Bow from a boss in Scholomance.", auto = { item = 18680, owned = { "Ancient Bone Bow" } } },
        },
        completeWith = { item = 18680, owned = { "Ancient Bone Bow" } },
        tips = {
            "Scholomance needs the {key_scholo:Skeleton Key}.",
            "Doctor Theolen Krastinov, Instructor Malicia, Lady Illucia Barov, Lord Alexei Barov, Lorekeeper Polkelt and The Ravenian can all drop it.",
            "Warriors, Hunters and Rogues can use a bow. Learn Bows before equipping it.",
        },
    },

    {
        -- Item 12798: rare (blue) Bind on Equip main-hand axe, item level 63, requires level 58, chance on hit
        -- reduces the target's armor by 200, stacking 3 times. Plans: Annihilator (item 12835) need
        -- Blacksmithing 300 and Master Axesmith (spell 17041, from ItemSparse) and drop from Quartermaster
        -- Zigris in Lower Blackrock Spire, 10% (warcraftdb). Reagents are in GearData. Forever's tables list
        -- an updated version (+14 attack power).
        id = "annihilator", library = true, forever = "listed", itemQuality = 3,
        icon = "inv_axe_12",
        name = "Annihilator",
        short = "Annihilator",
        category = "Rare Weapon", difficulty = "Very Hard",
        timeEstimate = "Weeks",
        note = "A main-hand axe made by a Master Axesmith. It needs Blacksmithing 300 and the plans from Quartermaster Zigris in Lower Blackrock Spire.",
        steps = {
            { text = "Reach level 58.", auto = { level = 58 } },
            { text = "Reach Blacksmithing 300.", auto = { skill = { name = "Blacksmithing", rank = 300 } } },
            { text = "Learn the Master Axesmith specialization." },
            { text = "Loot Plans: Annihilator from Quartermaster Zigris in Lower Blackrock Spire.", auto = { item = 12835 } },
            { text = "Gather 40 Thorium Bars.", auto = { item = 12359, count = 40 } },
            { text = "Gather 12 Arcanite Bars.", auto = { item = 12360, count = 12 } },
            { text = "Gather 10 Essence of Undeath.", auto = { item = 12808, count = 10 } },
            { text = "Gather 8 Huge Emeralds.", auto = { item = 12364, count = 8 } },
            { text = "Gather 4 Enchanted Leather.", auto = { item = 12810, count = 4 } },
            { text = "Gather 2 Dense Grinding Stones.", auto = { item = 12644, count = 2 } },
            { text = "Craft the Annihilator at an anvil.", auto = { item = 12798, owned = { "Annihilator" } } },
        },
        completeWith = { item = 12798, owned = { "Annihilator" } },
        tips = {
            "About 1 kill in 10 drops {item:12835:Plans: Annihilator}.",
            "Alchemists make {item:12360:Arcanite Bars} from {item:12359:Thorium Bars} and {item:12363:Arcane Crystals}.",
            "Warriors, Paladins, Hunters and Shamans can use a main-hand axe. Learn Axes before equipping it.",
        },
    },

    {
        -- Item 17103: epic Bind on Pickup main-hand sword, item level 71, requires level 60, +7 Stamina,
        -- +12 Intellect, equip: +1% spell crit and +40 spell power. Dropped by Golemagg the Incinerator in
        -- Molten Core, 25% (warcraftdb). Not in Forever's tables yet, so not marked confirmed.
        id = "azuresong_mageblade", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_sword_39",
        name = "Azuresong Mageblade",
        short = "Azuresong",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A caster's main-hand sword dropped by Golemagg the Incinerator in Molten Core.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Azuresong Mageblade from Golemagg the Incinerator in {map:mc:Molten Core}.", auto = { item = 17103, owned = { "Azuresong Mageblade" } } },
        },
        completeWith = { item = 17103, owned = { "Azuresong Mageblade" } },
        tips = {
            "Drop chance is about 25%, roughly 1 kill in 4.",
            "Warriors, Paladins, Rogues, Hunters, Mages and Warlocks can use a main-hand sword. Learn Swords before equipping it.",
        },
    },

    {
        -- Item 12783: rare (blue) Bind on Equip, Unique one-hand dagger, item level 63, requires level 58, +4
        -- Strength, equip: +1% crit. Plans: Heartseeker (item 12839) need Blacksmithing 300 and Weaponsmith
        -- (spell 9787, from ItemSparse) and drop from Cannon Master Willey in Stratholme's living side, 6%
        -- (warcraftdb). Reagents are in GearData. Forever's tables list an updated version (+4 Agility in
        -- place of Strength, not Unique).
        id = "heartseeker", library = true, forever = "listed", itemQuality = 3,
        icon = "inv_sword_17",
        name = "Heartseeker",
        short = "Heartseeker",
        category = "Rare Weapon", difficulty = "Very Hard",
        timeEstimate = "Weeks",
        note = "A one-handed dagger made by a Weaponsmith. It needs Blacksmithing 300 and the plans from Cannon Master Willey in Stratholme.",
        steps = {
            { text = "Reach level 58.", auto = { level = 58 } },
            { text = "Reach Blacksmithing 300.", auto = { skill = { name = "Blacksmithing", rank = 300 } } },
            { text = "Learn the Weaponsmith specialization." },
            { text = "Loot Plans: Heartseeker from Cannon Master Willey on the living side of Stratholme.", auto = { item = 12839 } },
            { text = "Gather 10 Arcanite Bars.", auto = { item = 12360, count = 10 } },
            { text = "Gather 10 Enchanted Thorium Bars.", auto = { item = 12655, count = 10 } },
            { text = "Gather 6 Star Rubies.", auto = { item = 7910, count = 6 } },
            { text = "Gather 6 Azerothian Diamonds.", auto = { item = 12800, count = 6 } },
            { text = "Gather 6 Large Opals.", auto = { item = 12799, count = 6 } },
            { text = "Gather 2 Enchanted Leather.", auto = { item = 12810, count = 2 } },
            { text = "Gather 4 Dense Grinding Stones.", auto = { item = 12644, count = 4 } },
            { text = "Craft Heartseeker at an anvil.", auto = { item = 12783, owned = { "Heartseeker" } } },
        },
        completeWith = { item = 12783, owned = { "Heartseeker" } },
        tips = {
            "About 1 kill in 17 drops {item:12839:Plans: Heartseeker}.",
            "Axesmiths, Hammersmiths and Swordsmiths are Weaponsmiths too.",
            "Alchemists make {item:12360:Arcanite Bars} from {item:12359:Thorium Bars} and {item:12363:Arcane Crystals}.",
            "Every class except Paladins can use a dagger. Learn Daggers before equipping it.",
        },
    },

    {
        -- Item 19166: epic Bind on Equip one-hand dagger, item level 66, requires level 60, chance on hit
        -- reduces your threat to the current target. Plans: Black Amnesty (item 19208) need Blacksmithing 300
        -- and Weaponsmith (spell 9787, from ItemSparse) and are sold by Lokhtos Darkbargainer for 7 gold
        -- (warcraftdb). The standing is in neither source; Revered with the Thorium Brotherhood is from
        -- memory, so verify in game. Reagents are in GearData. Named in Forever's tables, not confirmed.
        id = "black_amnesty", library = true, forever = "listed", itemQuality = 4,
        icon = "inv_weapon_shortblade_12",
        name = "Black Amnesty",
        short = "Black Amnesty",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "3+ Months",
        note = "A one-handed dagger made by a Weaponsmith, from plans sold by the Thorium Brotherhood in Blackrock Depths.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Reach Blacksmithing 300.", auto = { skill = { name = "Blacksmithing", rank = 300 } } },
            { text = "Learn the Weaponsmith specialization." },
            { text = "Reach Revered with the {rep_thorium:Thorium Brotherhood}.", auto = { rep = { faction = 59, standing = 7 } } },
            { text = "Buy Plans: Black Amnesty from Lokhtos Darkbargainer in Blackrock Depths.", auto = { item = 19208 } },
            { text = "Gather 12 Arcanite Bars.", auto = { item = 12360, count = 12 } },
            { text = "Gather 6 Fiery Cores.", auto = { item = 17010, count = 6 } },
            { text = "Gather 3 Lava Cores.", auto = { item = 17011, count = 3 } },
            { text = "Gather 4 Dark Iron Bars.", auto = { item = 11371, count = 4 } },
            { text = "Gather 1 Blood of the Mountain.", auto = { item = 11382, count = 1 } },
            { text = "Craft Black Amnesty at an anvil.", auto = { item = 19166, owned = { "Black Amnesty" } } },
        },
        completeWith = { item = 19166, owned = { "Black Amnesty" } },
        tips = {
            "{item:19208:Plans: Black Amnesty} costs about 7 gold.",
            "Axesmiths, Hammersmiths and Swordsmiths are Weaponsmiths too.",
            "{item:17010:Fiery Cores} and {item:17011:Lava Cores} come from {map:mc:Molten Core}. {item:11382:Blood of the Mountain} drops in Blackrock Depths.",
            "Every class except Paladins can use a dagger. Learn Daggers before equipping it.",
        },
    },

    {
        -- Item 12651: rare (blue) Bind on Pickup crossbow, item level 59, requires level 54, +3 Agility, equip: +1%
        -- hit. Dropped by Shadow Hunter Vosh'gajin in Lower Blackrock Spire, 8% (warcraftdb). Confirmed in Forever
        -- 2026-11-30: forever.warcraftdb.com loot shows Shadow Hunter Vosh'gajin dropping it.
        id = "blackcrow", library = true, forever = "confirmed", itemQuality = 3, instance = { 229, "Blackrock Spire" },
        icon = "inv_weapon_crossbow_04",
        name = "Blackcrow",
        short = "Blackcrow",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A crossbow dropped by Shadow Hunter Vosh'gajin in Lower Blackrock Spire.",
        steps = {
            { text = "Reach level 54.", auto = { level = 54 } },
            { text = "Loot Blackcrow from Shadow Hunter Vosh'gajin in Lower Blackrock Spire.", auto = { item = 12651, owned = { "Blackcrow" } } },
        },
        completeWith = { item = 12651, owned = { "Blackcrow" } },
        tips = {
            "Drop chance is about 8%, roughly 1 kill in 12.",
            "Warriors, Hunters and Rogues can use a crossbow. Learn Crossbows before equipping it.",
        },
    },

    {
        -- Item 17072: epic Bind on Pickup gun, item level 70, requires level 60, +6 Stamina, equip: +1% crit.
        -- Dropped by Golemagg the Incinerator in Molten Core, 25% (warcraftdb). GearSources_Forever also lists
        -- Golemagg from beta loot, but the client tables do not name it, so not marked confirmed.
        id = "blastershot_launcher", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_weapon_rifle_09",
        name = "Blastershot Launcher",
        short = "Blastershot",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A gun dropped by Golemagg the Incinerator in Molten Core.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Blastershot Launcher from Golemagg the Incinerator in {map:mc:Molten Core}.", auto = { item = 17072, owned = { "Blastershot Launcher" } } },
        },
        completeWith = { item = 17072, owned = { "Blastershot Launcher" } },
        tips = {
            "Drop chance is about 25%, roughly 1 kill in 4.",
            "Warriors, Hunters and Rogues can use a gun. Learn Guns before equipping it.",
        },
    },

    {
        -- Item 19107: rare (blue) Bind on Pickup crossbow, item level 63, no required level, +8 Strength, +7
        -- Agility. A choice reward from Hero of the Stormpike (8271), Hero of the Frostwolf (8272), The Legend
        -- of Korrak (7181) and Korrak the Bloodrager (7202), all in Alterac Valley (warcraftdb), the same
        -- quests as Wand of Biting Cold. Confirmed in Forever 2026-11-17: forever.warcraftdb.com shows the
        -- same four quests offering it.
        id = "bloodseeker", library = true, forever = "confirmed", itemQuality = 3,
        icon = "inv_weapon_crossbow_07",
        name = "Bloodseeker",
        short = "Bloodseeker",
        category = "PvP", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A crossbow you choose as a quest reward in Alterac Valley.",
        steps = {
            { text = "Complete an Alterac Valley quest that offers Bloodseeker and choose it.", auto = { item = 19107, owned = { "Bloodseeker" } } },
        },
        completeWith = { item = 19107, owned = { "Bloodseeker" } },
        tips = {
            "It is a choice reward from 'Hero of the Stormpike' (Alliance), 'Hero of the Frostwolf' (Horde), 'The Legend of Korrak' and 'Korrak the Bloodrager'.",
            "Warriors, Hunters and Rogues can use a crossbow. Learn Crossbows before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 19106, checked 2026-10-28: rare (blue) Bind on Pickup polearm, item level 63, no
        -- required level, 155 to 233 damage, speed 3.60, +13 Strength, +21 Agility, +20 Stamina. A choice reward
        -- from Hero of the Stormpike (8271), Hero of the Frostwolf (8272), The Legend of Korrak (7181) and Korrak
        -- the Bloodrager (7202), all in Alterac Valley, the same quests as Bloodseeker. Confirmed in Forever
        -- 2026-11-17: forever.warcraftdb.com shows the same four quests offering it.
        id = "ice_barbed_spear", library = true, forever = "confirmed", itemQuality = 3,
        icon = "inv_spear_04",
        name = "Ice Barbed Spear",
        short = "Ice Barbed Spear",
        category = "PvP", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A polearm you choose as a quest reward in Alterac Valley.",
        steps = {
            { text = "Complete an Alterac Valley quest that offers Ice Barbed Spear and choose it.", auto = { item = 19106, owned = { "Ice Barbed Spear" } } },
        },
        completeWith = { item = 19106, owned = { "Ice Barbed Spear" } },
        tips = {
            "It is a choice reward from 'Hero of the Stormpike' (Alliance), 'Hero of the Frostwolf' (Horde), 'The Legend of Korrak' and 'Korrak the Bloodrager'.",
            "Warriors, Paladins and Hunters can use a polearm. Learn Polearms before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 12791, checked 2026-10-29: rare (blue) Bind on Pickup main-hand dagger, item level
        -- 55, requires level 50, 51 to 95 damage, speed 2.00, chance on hit to make the target bleed for 100 damage
        -- over 30 sec. Dropped by Plugger Spazzring (creature 9499) in Blackrock Depths; Wowhead gives no drop
        -- chance and GearSources agrees. Confirmed in Forever 2026-11-30: forever.warcraftdb.com loot shows Plugger
        -- Spazzring dropping it.
        id = "barman_shanker", library = true, forever = "confirmed", itemQuality = 3, instance = { 230, "Blackrock Depths" },
        icon = "inv_drink_10",
        name = "Barman Shanker",
        short = "Barman Shanker",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A one-handed dagger dropped by Plugger Spazzring in Blackrock Depths.",
        steps = {
            { text = "Reach level 50.", auto = { level = 50 } },
            { text = "Loot Barman Shanker from Plugger Spazzring in Blackrock Depths.", auto = { item = 12791, owned = { "Barman Shanker" } } },
        },
        completeWith = { item = 12791, owned = { "Barman Shanker" } },
        tips = {
            "Every class except Paladins can use a dagger. Learn Daggers before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 22335, checked 2026-10-29: rare (blue) Bind on Pickup two-hand staff, item level
        -- 63, requires level 58, 90 to 136 damage, speed 2.10, +11 Stamina, +10 Intellect, equip: +30 spell
        -- damage and healing, +1% spell hit. Dropped by Lord Valthalak (creature 16042) in Upper Blackrock
        -- Spire; Wowhead gives no drop chance and GearSources agrees. Summon and fight hints are Wowhead item
        -- comments (several agree, checked 2026-10-29): he is summoned in the Beast's Room with a brazier
        -- earned at the end of the Dungeon Set 2 (Tier 0.5) quests, and the fight is hard. The brazier's exact
        -- name and the quest that gives it are not on the page.
        -- Forever 2026-12-09: confirmed, forever.warcraftdb.com loot shows Lord Valthalak dropping it (6 of 11 kills), so the summon works.
        id = "lord_valthalaks_staff_of_command", library = true, forever = "confirmed", itemQuality = 3, instance = { 229, "Blackrock Spire" },
        icon = "inv_staff_07",
        name = "Lord Valthalak's Staff of Command",
        short = "Staff of Command",
        category = "Rare Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A two-handed caster staff dropped by Lord Valthalak in Upper Blackrock Spire.",
        steps = {
            { text = "Reach level 58.", auto = { level = 58 } },
            { text = "Loot Lord Valthalak's Staff of Command from Lord Valthalak in Upper Blackrock Spire.", auto = { item = 22335, owned = { "Lord Valthalak's Staff of Command" } } },
        },
        completeWith = { item = 22335, owned = { "Lord Valthalak's Staff of Command" } },
        tips = {
            "Upper Blackrock Spire needs the {key_ubrs:Seal of Ascension}.",
            "Lord Valthalak is not a regular boss: he has to be summoned in the Beast's Room.",
            "Players say you summon him with a brazier you get at the end of the {set_dungeon2:Dungeon Set 2 (Tier 0.5)} quests, where he is one of the last fights. Someone who has finished them can summon him again for a group.",
            "Players call it a hard fight with shades that spawn until he is near 40% health. Mana drains, Shadow Protection and a well-geared tank help.",
            "Warriors, Hunters, Priests, Shamans, Druids, Mages and Warlocks can use a staff. Learn Staves before equipping it.",
        },
    },

    {
        -- Item 22806: epic Bind on Pickup, Unique one-hand sword, item level 81, requires level 60, 100 armor,
        -- +17 Stamina, equip: +1% hit. Dropped by Grand Widow Faerlina in Naxxramas (no drop chance listed).
        -- Not in Forever's tables yet, so not marked confirmed.
        id = "widows_remorse", library = true, itemQuality = 4, instance = { 533, "Naxxramas" },
        icon = "inv_sword_60",
        name = "Widow's Remorse",
        short = "Widow's Remorse",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A one-handed sword dropped by Grand Widow Faerlina in Naxxramas.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Widow's Remorse from Grand Widow Faerlina in the Arachnid Quarter of {map:naxx:Naxxramas}.", auto = { item = 22806, owned = { "Widow's Remorse" } } },
        },
        completeWith = { item = 22806, owned = { "Widow's Remorse" } },
        tips = {
            "Warriors, Paladins, Rogues, Hunters, Mages and Warlocks can use a one-handed sword. Learn One-Handed Swords before equipping it.",
        },
    },

    {
        -- Item 1263: epic Bind on Equip two-hand axe, item level 60, requires level 55, chance on hit wounds
        -- for 200 to 300 damage and lowers Intellect by 25 for 30 sec. A world drop: 518 creatures listed, no
        -- boss (warcraftdb). Not in Forever's tables yet, so not marked confirmed.
        id = "brain_hacker", library = true, forever = "listed", itemQuality = 4,
        icon = "inv_weapon_halberd_10",
        name = "Brain Hacker",
        short = "Brain Hacker",
        category = "Epic Weapon", difficulty = "Extreme",
        timeEstimate = "Varies",
        note = "A rare two-handed axe that many high-level creatures can drop. No boss has it.",
        steps = {
            { text = "Reach level 55.", auto = { level = 55 } },
            { text = "Loot Brain Hacker, a rare world drop.", auto = { item = 1263, owned = { "Brain Hacker" } } },
        },
        completeWith = { item = 1263, owned = { "Brain Hacker" } },
        tips = {
            "Many creatures near its level drop it, never a boss.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Paladins, Hunters and Shamans can use a two-handed axe. Learn Two-Handed Axes before equipping it.",
        },
    },

    {
        -- Item 3475: epic Bind on Equip cloak, item level 65, requires level 60, 50 armor, +15 Fire
        -- resistance, equip: deals 5 Fire damage to melee attackers. A world drop with no single source: 68
        -- creatures are listed, no drop chances (warcraftdb), mostly level 60 elites and bosses in Molten
        -- Core, Blackwing Lair and Ahn'Qiraj plus Azuregos.
        -- Forever 2026-12-09: listed, in Forever's database; no drop reported.
        id = "cloak_of_flames", library = true, forever = "listed", itemQuality = 4,
        icon = "inv_misc_cape_08",
        name = "Cloak of Flames",
        short = "Cloak of Flames",
        category = "Epic Weapon", difficulty = "Extreme",
        timeEstimate = "Varies",
        note = "A rare fire resistance cloak that level 60 elites and bosses can drop. No boss has it.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Cloak of Flames, a rare world drop.", auto = { item = 3475, owned = { "Cloak of Flames" } } },
        },
        completeWith = { item = 3475, owned = { "Cloak of Flames" } },
        tips = {
            "About 70 level 60 creatures have dropped it, mostly in {map:mc:Molten Core}, {map:bwl:Blackwing Lair} and Ahn'Qiraj, plus world bosses such as Azuregos.",
            "It binds when equipped, so you can also buy one on the Auction House.",
        },
    },

    {
        -- Item 17102: epic Bind on Pickup cloak, item level 74, requires level 60, 57 armor, +22 Agility, +12
        -- Stamina, +6 Fire and +6 Nature resistance. Dropped by Ragnaros in Molten Core (no drop chance
        -- listed; GearSources agrees). Not in Forever's tables yet, so not marked confirmed.
        id = "cloak_of_the_shrouded_mists", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_misc_cape_17",
        name = "Cloak of the Shrouded Mists",
        short = "Shrouded Mists",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A cloak dropped by Ragnaros in Molten Core.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Cloak of the Shrouded Mists from Ragnaros in {map:mc:Molten Core}.", auto = { item = 17102, owned = { "Cloak of the Shrouded Mists" } } },
        },
        completeWith = { item = 17102, owned = { "Cloak of the Shrouded Mists" } },
    },

    {
        -- Item 20648: rare (blue) Bind on Pickup, Unique main-hand mace, item level 63, no required level, +5
        -- Stamina, +9 Intellect, equip: 3 mana per 5 sec. A choice reward from Hero of the Stormpike (8271)
        -- and Hero of the Frostwolf (8272) in Alterac Valley (GearSources). Confirmed in Forever 2026-11-17:
        -- forever.warcraftdb.com shows the same two quests offering it. The client spells the name without a hyphen.
        id = "cold_forged_hammer", library = true, forever = "confirmed", itemQuality = 3,
        icon = "inv_hammer_22",
        name = "Cold Forged Hammer",
        short = "Cold Forged Hammer",
        category = "PvP", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A healer's mace you choose as a quest reward in Alterac Valley.",
        steps = {
            { text = "Complete Hero of the Stormpike or Hero of the Frostwolf and choose Cold Forged Hammer.", auto = { item = 20648, owned = { "Cold Forged Hammer" } } },
        },
        completeWith = { item = 20648, owned = { "Cold Forged Hammer" } },
        tips = {
            "It is a choice reward from 'Hero of the Stormpike' (Alliance) and 'Hero of the Frostwolf' (Horde), both Alterac Valley quests.",
            "Warriors, Paladins, Rogues, Priests, Shamans and Druids can use a main-hand mace. Learn Maces before equipping it.",
        },
    },

    {
        -- Item 18805: epic Bind on Pickup, Unique one-hand dagger, item level 70, requires level 60, +9
        -- Stamina, equip: +1% crit and +20 attack power. Comes from the Cache of the Firelord, Majordomo
        -- Executus's chest in Molten Core, and drops from Flamewaker Elites (0.36%) and Healers (0.26%)
        -- (warcraftdb; GearSources names Majordomo). Not in Forever's tables yet, so not marked confirmed.
        id = "core_hound_tooth", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_weapon_shortblade_11",
        name = "Core Hound Tooth",
        short = "Core Hound Tooth",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A one-handed dagger from the Cache of the Firelord, Majordomo Executus's chest in Molten Core.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Core Hound Tooth from the Cache of the Firelord in {map:mc:Molten Core}.", auto = { item = 18805, owned = { "Core Hound Tooth" } } },
        },
        completeWith = { item = 18805, owned = { "Core Hound Tooth" } },
        tips = {
            "Defeat Majordomo Executus to spawn the Cache of the Firelord.",
            "Flamewaker Elites and Healers can also drop it, but only about 1 time in 300.",
            "Every class except Paladins can use a dagger. Learn Daggers before equipping it.",
        },
    },

    {
        -- Item 19102: rare (blue) Bind on Pickup, Unique two-hand staff, item level 65, requires level 60, +25
        -- Stamina, +16 Intellect, equip: up to 15 spell power. Sold for gold by the Stormpike Supply Officers,
        -- Thanthaldis Snowgleam (outside Alterac Valley, in Alterac Mountains) and Gaelden Hammersmith (inside
        -- the battleground); both are Alliance vendors. Price 39 gold 85 silver (warcraftdb). The standing is
        -- not in the source data; Revered with the Stormpike Guard is from memory (the same pattern as Glacial
        -- Blade), so verify in game. Forever's tables list an updated version (+25 Intellect, 25 spell power,
        -- 25 healing, no Stamina).
        -- Forever 2026-12-09: listed, in Forever's database; steps unchecked.
        id = "crackling_staff", library = true, forever = "listed", itemQuality = 3, faction = "Alliance",
        icon = "inv_staff_20",
        name = "Crackling Staff",
        short = "Crackling Staff",
        category = "PvP", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "An Alliance two-handed caster staff bought with gold from the Stormpike Supply Officer, once you are Revered with the Stormpike Guard.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Reach Revered with the {pvp_av_alliance:Stormpike Guard}.", auto = { rep = { faction = 730, standing = 7 } } },
            { text = "Buy Crackling Staff from Thanthaldis Snowgleam, the Stormpike Supply Officer outside Alterac Valley.", auto = { item = 19102, owned = { "Crackling Staff" } } },
        },
        completeWith = { item = 19102, owned = { "Crackling Staff" } },
        tips = {
            "Play Alterac Valley and turn in armor scraps, blood and crystals between matches to earn Stormpike Guard reputation.",
            "Thanthaldis Snowgleam sells it for about 39 gold 85 silver. Gaelden Hammersmith, inside Alterac Valley, sells it too.",
            "Warriors, Hunters, Priests, Shamans, Druids, Mages and Warlocks can use a staff. Learn Staves before equipping it.",
        },
    },

    {
        -- Item 17077: epic Bind on Pickup wand, item level 63, requires level 58, 102 to 191 Fire damage, +10
        -- Intellect, +10 Fire resistance. Dropped by Lucifron, Gehennas, Shazzrah and Sulfuron Harbinger in
        -- Molten Core (warcraftdb, no drop chances listed). Not in Forever's tables yet, so not marked confirmed.
        id = "crimson_shocker", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_staff_13",
        name = "Crimson Shocker",
        short = "Crimson Shocker",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A Fire wand dropped by four bosses in Molten Core.",
        steps = {
            { text = "Reach level 58.", auto = { level = 58 } },
            { text = "Loot Crimson Shocker from a boss in {map:mc:Molten Core}.", auto = { item = 17077, owned = { "Crimson Shocker" } } },
        },
        completeWith = { item = 17077, owned = { "Crimson Shocker" } },
        tips = {
            "Lucifron, Gehennas, Shazzrah and Sulfuron Harbinger can drop it.",
            "Priests, Mages and Warlocks can use a wand. Learn Wands before equipping it.",
        },
    },

    {
        -- Item 18526: rare (blue) Bind on Pickup cloth helm, item level 63, requires level 58, 73 armor, +16
        -- Stamina, +18 Intellect, +11 Spirit, equip: +1% spell crit. Dropped by King Gordok in Dire Maul North
        -- (warcraftdb and GearSources; no drop chance listed). Confirmed in Forever 2026-11-30:
        -- forever.warcraftdb.com loot shows King Gordok dropping it.
        id = "crown_of_the_ogre_king", library = true, forever = "confirmed", itemQuality = 3, instance = { 429, "Dire Maul" },
        icon = "inv_crown_01",
        name = "Crown of the Ogre King",
        short = "Ogre King's Crown",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A cloth caster helm dropped by King Gordok in Dire Maul North.",
        steps = {
            { text = "Reach level 58.", auto = { level = 58 } },
            { text = "Loot Crown of the Ogre King from King Gordok in Dire Maul North.", auto = { item = 18526, owned = { "Crown of the Ogre King" } } },
        },
        completeWith = { item = 18526, owned = { "Crown of the Ogre King" } },
    },

    {
        -- Item 19365: epic Bind on Pickup, Unique main-hand fist weapon, item level 75, requires level 60, +13
        -- Strength, +7 Stamina, equip: +1% crit. Dropped by Firemaw in Blackwing Lair (warcraftdb and
        -- GearSources; no drop chance listed). Not in Forever's tables yet, so not marked confirmed.
        id = "claw_of_the_black_drake", library = true, itemQuality = 4, instance = { 469, "Blackwing Lair" },
        icon = "inv_weapon_shortblade_27",
        name = "Claw of the Black Drake",
        short = "Black Drake Claw",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A main-hand fist weapon dropped by Firemaw in Blackwing Lair.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Claw of the Black Drake from Firemaw in {map:bwl:Blackwing Lair}.", auto = { item = 19365, owned = { "Claw of the Black Drake" } } },
        },
        completeWith = { item = 19365, owned = { "Claw of the Black Drake" } },
        tips = {
            "Warriors, Rogues, Hunters, Shamans and Druids can use a fist weapon. Learn Fist Weapons before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 19348, checked 2026-10-29: epic Bind on Pickup shield, item level 74, requires level
        -- 60, 2787 armor, 51 block, +6 Stamina, +17 Intellect, +6 Spirit, equip: +37 healing. Dropped by
        -- Vaelastrasz the Corrupt (creature 13020) in Blackwing Lair (GearSources agrees); Wowhead's sample is 1
        -- drop in 16 kills, too small for a rate. It is a healer's shield, and the comments name Paladins and
        -- Shamans as its users, so the class list is those two, not Warriors. Not in Forever's tables yet, so not
        -- marked confirmed.
        id = "red_dragonscale_protector", library = true, itemQuality = 4, instance = { 469, "Blackwing Lair" },
        icon = "inv_shield_20",
        name = "Red Dragonscale Protector",
        short = "Dragonscale Shield",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A healer's shield dropped by Vaelastrasz the Corrupt in Blackwing Lair.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Red Dragonscale Protector from Vaelastrasz the Corrupt in {map:bwl:Blackwing Lair}.", auto = { item = 19348, owned = { "Red Dragonscale Protector" } } },
        },
        completeWith = { item = 19348, owned = { "Red Dragonscale Protector" } },
        tips = {
            "Paladins and Shamans can use a shield, and players call this one a healer's shield for them. Learn Shield before equipping it.",
        },
    },

    {
        -- Item 13044: rare (blue) Bind on Equip two-hand sword, item level 57, requires level 52, equip: +99
        -- attack power against Demons. A world drop: 711 creatures are listed, no boss, the best chance 0.1%
        -- from Darkmaster Gandling in Scholomance, plus three chests at 0.01% (warcraftdb). Not in Forever's
        -- tables yet, so not marked confirmed.
        -- Forever 2026-12-09: confirmed, forever.warcraftdb.com loot shows it as a random drop (Smolderthorn Headhunter, Unstable Corpse).
        id = "demonslayer", library = true, forever = "confirmed", itemQuality = 3,
        icon = "inv_sword_03",
        name = "Demonslayer",
        short = "Demonslayer",
        category = "Rare Weapon", difficulty = "Extreme",
        timeEstimate = "Varies",
        note = "A rare two-handed sword that hundreds of creatures can drop. No boss has it.",
        steps = {
            { text = "Reach level 52.", auto = { level = 52 } },
            { text = "Loot Demonslayer, a rare world drop.", auto = { item = 13044, owned = { "Demonslayer" } } },
        },
        completeWith = { item = 13044, owned = { "Demonslayer" } },
        tips = {
            "Over 700 creatures have dropped it, none of them with a real chance: the best listed is Darkmaster Gandling in Scholomance at about 0.1%, and a few chests at 0.01%. Expect to kill a great many creatures near its level.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Paladins and Hunters can use it. Learn Two-Handed Swords before equipping it.",
        },
    },

    {
        -- Item 12602: rare (blue) Bind on Pickup shield, item level 63, requires level 58, 2153 armor, 40 block, +7
        -- Stamina, +10 Fire resistance, equip: +10 defense. Dropped by General Drakkisath in Upper Blackrock Spire
        -- (warcraftdb and GearSources; no drop chance listed). Confirmed in Forever 2026-11-30:
        -- forever.warcraftdb.com loot shows General Drakkisath dropping it.
        id = "draconian_deflector", library = true, forever = "confirmed", itemQuality = 3, instance = { 229, "Blackrock Spire" },
        icon = "inv_shield_20",
        name = "Draconian Deflector",
        short = "Draconian Deflector",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A tanking shield dropped by General Drakkisath in Upper Blackrock Spire.",
        steps = {
            { text = "Reach level 58.", auto = { level = 58 } },
            { text = "Loot Draconian Deflector from General Drakkisath in Upper Blackrock Spire.", auto = { item = 12602, owned = { "Draconian Deflector" } } },
        },
        completeWith = { item = 12602, owned = { "Draconian Deflector" } },
        tips = {
            "Upper Blackrock Spire needs the {key_ubrs:Seal of Ascension}.",
            "Warriors, Paladins and Shamans can use a shield.",
        },
    },

    {
        -- Item 17066: epic Bind on Pickup shield, item level 67, requires level 60, 2539 armor, 46 block, +10
        -- Stamina, equip: 3 Arcane damage to melee attackers, +2% block chance, +23 block value. Dropped by
        -- Garr in Molten Core (warcraftdb and GearSources; no drop chance listed). Not in Forever's tables yet,
        -- so not marked confirmed.
        id = "drillborer_disk", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_shield_10",
        name = "Drillborer Disk",
        short = "Drillborer Disk",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A tanking shield dropped by Garr in Molten Core.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Drillborer Disk from Garr in {map:mc:Molten Core}.", auto = { item = 17066, owned = { "Drillborer Disk" } } },
        },
        completeWith = { item = 17066, owned = { "Drillborer Disk" } },
        tips = {
            "Warriors, Paladins and Shamans can use a shield.",
        },
    },

    {
        -- Item 19349 (Wowhead Classic): epic Bind on Pickup shield, item level 77, requires level 60, 2893 armor,
        -- 54 block, +23 Stamina, equip: +19 block value and +7 Defense. Dropped by Chromaggus in Blackwing Lair
        -- (GearSources agrees; no drop chance checked). Not in Forever's tables yet, so not marked confirmed.
        id = "elementium_reinforced_bulwark", library = true, itemQuality = 4, instance = { 469, "Blackwing Lair" },
        icon = "inv_shield_17",
        name = "Elementium Reinforced Bulwark",
        short = "Reinforced Bulwark",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A tanking shield dropped by Chromaggus in Blackwing Lair.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Elementium Reinforced Bulwark from Chromaggus in {map:bwl:Blackwing Lair}.", auto = { item = 19349, owned = { "Elementium Reinforced Bulwark" } } },
        },
        completeWith = { item = 19349, owned = { "Elementium Reinforced Bulwark" } },
        tips = {
            "Warriors, Paladins and Shamans can use a shield.",
        },
    },

    {
        -- Item 2099: epic Bind on Equip gun, item level 58, requires level 53, equip: a chance to strike the
        -- ranged target with a Flaming Cannonball for 33 to 49 Fire damage. A world drop: 580 creatures are
        -- listed, no boss, no drop chances (warcraftdb). Not in Forever's tables yet, so not marked confirmed.
        id = "dwarven_hand_cannon", library = true, forever = "listed", itemQuality = 4,
        icon = "inv_weapon_rifle_09",
        name = "Dwarven Hand Cannon",
        short = "Hand Cannon",
        category = "Epic Weapon", difficulty = "Extreme",
        timeEstimate = "Varies",
        note = "A rare gun that hundreds of creatures can drop. No boss has it.",
        steps = {
            { text = "Reach level 53.", auto = { level = 53 } },
            { text = "Loot Dwarven Hand Cannon, a rare world drop.", auto = { item = 2099, owned = { "Dwarven Hand Cannon" } } },
        },
        completeWith = { item = 2099, owned = { "Dwarven Hand Cannon" } },
        tips = {
            "About 580 creatures have dropped it, none of them bosses.",
            "It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Hunters and Rogues can use a gun.",
        },
    },

    {
        -- Item 19100: rare (blue) Bind on Pickup, Unique one-hand dagger, item level 65, requires level 60, +10
        -- Agility, chance on hit for 45 Nature damage. The Alliance counterpart of Glacial Blade: sold for gold
        -- by the Stormpike Supply Officers, Thanthaldis Snowgleam (outside Alterac Valley, in Alterac
        -- Mountains) and Gaelden Hammersmith (inside the battleground), 31 gold 65 silver (warcraftdb). The
        -- standing is not in the source data; Revered with the Stormpike Guard is from memory (the same
        -- pattern as Glacial Blade), so verify in game. Named in Forever's tables, not confirmed.
        -- Forever 2026-12-09: listed, in Forever's database; steps unchecked.
        id = "electrified_dagger", library = true, forever = "listed", itemQuality = 3, faction = "Alliance",
        icon = "inv_weapon_shortblade_15",
        name = "Electrified Dagger",
        short = "Electrified Dagger",
        category = "PvP", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "An Alliance one-handed dagger bought with gold from the Stormpike Supply Officer, once you are Revered with the Stormpike Guard.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Reach Revered with the {pvp_av_alliance:Stormpike Guard}.", auto = { rep = { faction = 730, standing = 7 } } },
            { text = "Buy Electrified Dagger from Thanthaldis Snowgleam, the Stormpike Supply Officer outside Alterac Valley.", auto = { item = 19100, owned = { "Electrified Dagger" } } },
        },
        completeWith = { item = 19100, owned = { "Electrified Dagger" } },
        tips = {
            "Play Alterac Valley and turn in armor scraps, blood and crystals between matches to earn Stormpike Guard reputation.",
            "Thanthaldis Snowgleam sells it for about 31 gold 65 silver. Gaelden Hammersmith, inside Alterac Valley, sells it too.",
            "Every class except Paladins can use a dagger. Learn Daggers before equipping it.",
        },
    },

    {
        -- Item 18203: epic Bind on Pickup, Unique main-hand fist weapon, item level 66, requires level 60, +4
        -- Agility, chance on hit to raise attack speed 30% for 5 sec. Dropped by Magmadar in Molten Core, 20%
        -- (warcraftdb and GearSources). Part of the four-piece set Spirit of Eskhandar: Left Claw from
        -- Azuregos, Pelt from Lord Kazzak, Collar from Onyxia (GearSources). Not in Forever's tables yet, so
        -- not marked confirmed.
        id = "eskhandars_right_claw", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_misc_monsterclaw_04",
        name = "Eskhandar's Right Claw",
        short = "Eskhandar's Claw",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A main-hand fist weapon dropped by Magmadar in Molten Core.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Eskhandar's Right Claw from Magmadar in {map:mc:Molten Core}.", auto = { item = 18203, owned = { "Eskhandar's Right Claw" } } },
        },
        completeWith = { item = 18203, owned = { "Eskhandar's Right Claw" } },
        tips = {
            "Drop chance is about 20%, roughly 1 kill in 5.",
            "It belongs to the four-piece Spirit of Eskhandar set. The Left Claw drops from Azuregos, the Pelt from Lord Kazzak and the Collar from Onyxia.",
            "Warriors, Rogues, Hunters, Shamans and Druids can use a fist weapon. Learn Fist Weapons before equipping it.",
        },
    },

    {
        -- Item 13218: rare (blue) Bind on Pickup, Unique one-hand dagger, item level 61, requires level 56, no
        -- stats; chance on hit slows the target's casting and attack speed 10% for 10 sec. Dropped by Crystal Fang
        -- in Lower Blackrock Spire (warcraftdb and GearSources; no drop chance listed). Pairs with Venomspitter
        -- (Mother Smolderweb, same dungeon) as the set Spider's Kiss. Confirmed in Forever 2026-11-30:
        -- forever.warcraftdb.com loot shows Crystal Fang dropping it.
        id = "fang_of_the_crystal_spider", library = true, forever = "confirmed", itemQuality = 3, instance = { 229, "Blackrock Spire" },
        icon = "inv_weapon_shortblade_16",
        name = "Fang of the Crystal Spider",
        short = "Crystal Spider Fang",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A one-handed dagger dropped by Crystal Fang in Lower Blackrock Spire.",
        steps = {
            { text = "Reach level 56.", auto = { level = 56 } },
            { text = "Loot Fang of the Crystal Spider from Crystal Fang in Lower Blackrock Spire.", auto = { item = 13218, owned = { "Fang of the Crystal Spider" } } },
        },
        completeWith = { item = 13218, owned = { "Fang of the Crystal Spider" } },
        tips = {
            "It forms the two-piece Spider's Kiss set with {item:13183:Venomspitter}, which drops from Mother Smolderweb in the same dungeon.",
            "Every class except Paladins can use a dagger. Learn Daggers before equipping it.",
        },
    },

    {
        -- Item 12590: epic Bind on Pickup one-hand dagger, item level 63, requires level 58, no stats; chance on
        -- hit makes all attacks land and crit for 3 sec. Dropped by Warchief Rend Blackhand in Upper Blackrock
        -- Spire, 1% (warcraftdb and GearSources). Confirmed in Forever 2026-11-30: forever.warcraftdb.com loot
        -- shows Warchief Rend Blackhand dropping it.
        id = "felstriker", library = true, forever = "confirmed", itemQuality = 4, instance = { 229, "Blackrock Spire" },
        icon = "inv_weapon_shortblade_25",
        name = "Felstriker",
        short = "Felstriker",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A one-handed dagger dropped by Warchief Rend Blackhand in Upper Blackrock Spire.",
        steps = {
            { text = "Reach level 58.", auto = { level = 58 } },
            { text = "Loot Felstriker from Warchief Rend Blackhand in Upper Blackrock Spire.", auto = { item = 12590, owned = { "Felstriker" } } },
        },
        completeWith = { item = 12590, owned = { "Felstriker" } },
        tips = {
            "Upper Blackrock Spire needs the {key_ubrs:Seal of Ascension}.",
            "Drop chance is about 1%, roughly 1 kill in 100.",
            "Every class except Paladins can use a dagger. Learn Daggers before equipping it.",
        },
    },

    {
        -- Item 19334: epic Bind on Pickup two-hand sword, item level 73, requires level 60, +22 Agility, +16
        -- Stamina, chance on hit for +300 Strength for 8 sec. Dropped by Razorgore the Untamed in Blackwing
        -- Lair (warcraftdb and GearSources; no drop chance listed). Not in Forever's tables yet, so not marked
        -- confirmed.
        id = "the_untamed_blade", library = true, itemQuality = 4, instance = { 469, "Blackwing Lair" },
        icon = "inv_sword_50",
        name = "The Untamed Blade",
        short = "Untamed Blade",
        category = "Epic Weapon", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A two-handed sword dropped by Razorgore the Untamed in Blackwing Lair.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot The Untamed Blade from Razorgore the Untamed in {map:bwl:Blackwing Lair}.", auto = { item = 19334, owned = { "The Untamed Blade" } } },
        },
        completeWith = { item = 19334, owned = { "The Untamed Blade" } },
        tips = {
            "Warriors, Paladins and Hunters can use a two-handed sword. Learn Two-Handed Swords before equipping it.",
        },
    },

    {
        -- Item 7954 and spell 10003: rare (blue) Bind on Equip main-hand mace, item level 47, requires level 42,
        -- no stats; chance on hit disarms the target for 10 sec. Crafted by a Blacksmith: the Warcraft Wiki's
        -- weaponsmithing table lists it at skill 235, taught by a trainer, under the Weaponsmith specialty
        -- (that table is not the client data; the client tables give no required rank). Reagents are in
        -- GearData: 24 Mithril Bar, 4 Core of Earth, 6 Truesilver Bar, 5 Citrine, 5 Jade, 4 Solid Grinding
        -- Stone, 4 Thick Leather. Needs a Blacksmith Hammer. Forever: named in its tables, not confirmed.
        id = "the_shatterer", library = true, forever = "listed", itemQuality = 3,
        icon = "inv_hammer_18",
        name = "The Shatterer",
        short = "The Shatterer",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Weeks",
        note = "A main-hand mace made by a Weaponsmith. It needs Blacksmithing 235 and a lot of Mithril and Truesilver.",
        steps = {
            { text = "Reach level 42.", auto = { level = 42 } },
            { text = "Reach Blacksmithing 235.", auto = { skill = { name = "Blacksmithing", rank = 235 } } },
            { text = "Learn the Weaponsmith specialization." },
            { text = "Learn The Shatterer from a Blacksmithing trainer." },
            { text = "Gather 24 Mithril Bars.", auto = { item = 3860, count = 24 } },
            { text = "Gather 6 Truesilver Bars.", auto = { item = 6037, count = 6 } },
            { text = "Gather 4 Cores of Earth.", auto = { item = 7075, count = 4 } },
            { text = "Gather 5 Citrine.", auto = { item = 3864, count = 5 } },
            { text = "Gather 5 Jade.", auto = { item = 1529, count = 5 } },
            { text = "Gather 4 Solid Grinding Stones.", auto = { item = 7966, count = 4 } },
            { text = "Gather 4 Thick Leather.", auto = { item = 4304, count = 4 } },
            { text = "Craft The Shatterer at an anvil.", auto = { item = 7954, owned = { "The Shatterer" } } },
        },
        completeWith = { item = 7954, owned = { "The Shatterer" } },
        tips = {
            "Check your Blacksmithing trainer for the exact skill.",
            "You need a Blacksmith Hammer to craft it. It binds when equipped, so you can also buy one on the Auction House.",
            "Warriors, Paladins, Rogues, Priests, Shamans and Druids can use a main-hand mace. Learn Maces before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 7961 and spell 10007, checked 2026-10-29: rare (blue) Bind on Equip one-hand sword,
        -- item level 49, requires level 44, 59 to 111 damage, speed 2.60, chance on hit lowers the target's armor
        -- by 100 for 20 sec and stops it stealthing or turning invisible. Crafted at an anvil with Blacksmithing
        -- 245 (Wowhead; no specialization is listed). Wowhead's "Taught by" lists three trainers: Borgosh
        -- Corebender and Kelgruk Bloodaxe in Orgrimmar, Ironus Coldsteel in Ironforge; training cost 1 gold
        -- 35 silver. Reagents (GearData agrees): 28 Mithril Bar, 8 Truesilver Bar, 6 Breath of Wind, 6 Aquamarine,
        -- 2 Lesser Invisibility Potion, 4 Solid Grinding Stone, 2 Thick Leather. Needs a Blacksmith Hammer.
        -- Forever: named in its tables, not confirmed.
        id = "phantom_blade", library = true, forever = "listed", itemQuality = 3,
        icon = "inv_sword_40",
        name = "Phantom Blade",
        short = "Phantom Blade",
        category = "Rare Weapon", difficulty = "Hard",
        timeEstimate = "Weeks",
        note = "A one-handed sword made by a Blacksmith. It needs Blacksmithing 245 and a lot of Mithril and Truesilver.",
        steps = {
            { text = "Reach level 44.", auto = { level = 44 } },
            { text = "Reach Blacksmithing 245.", auto = { skill = { name = "Blacksmithing", rank = 245 } } },
            { text = "Learn Phantom Blade from a Blacksmithing trainer." },
            { text = "Gather 28 Mithril Bars.", auto = { item = 3860, count = 28 } },
            { text = "Gather 8 Truesilver Bars.", auto = { item = 6037, count = 8 } },
            { text = "Gather 6 Breath of Wind.", auto = { item = 7081, count = 6 } },
            { text = "Gather 6 Aquamarine.", auto = { item = 7909, count = 6 } },
            { text = "Gather 2 Lesser Invisibility Potions.", auto = { item = 3823, count = 2 } },
            { text = "Gather 4 Solid Grinding Stones.", auto = { item = 7966, count = 4 } },
            { text = "Gather 2 Thick Leather.", auto = { item = 4304, count = 2 } },
            { text = "Craft Phantom Blade at an anvil.", auto = { item = 7961, owned = { "Phantom Blade" } } },
        },
        completeWith = { item = 7961, owned = { "Phantom Blade" } },
        tips = {
            "Borgosh Corebender and Kelgruk Bloodaxe in Orgrimmar and Ironus Coldsteel in Ironforge teach it for about 1 gold 35 silver.",
            "You need a Blacksmith Hammer to craft it. It binds when equipped, so you can also buy one on the Auction House.",
            "Players say Breath of Wind is the hardest reagent to find.",
            "Warriors, Paladins, Rogues, Hunters, Mages and Warlocks can use a one-handed sword. Learn One-Handed Swords before equipping it.",
        },
    },

    {
        -- Wowhead Classic item 5191, checked 2026-10-29: rare (blue) Bind on Pickup one-hand sword, item level 24,
        -- requires level 19, 30 to 57 damage, speed 2.80, equip: +12 attack power. Dropped by Edwin VanCleef
        -- (creature 639) in the Deadmines (GearSources agrees); Wowhead gives no drop chance and its comments are
        -- anecdotes (about 10 runs is typical, some players report far more). Confirmed in Forever 2026-11-11:
        -- forever.warcraftdb.com loot shows Edwin VanCleef dropping it.
        id = "cruel_barb", library = true, forever = "confirmed", itemQuality = 3, instance = { 36, "The Deadmines" },
        icon = "inv_sword_24",
        name = "Cruel Barb",
        short = "Cruel Barb",
        category = "Rare Weapon", difficulty = "Moderate",
        timeEstimate = "Varies",
        note = "A one-handed sword dropped by Edwin VanCleef in the Deadmines.",
        steps = {
            { text = "Reach level 19.", auto = { level = 19 } },
            { text = "Loot Cruel Barb from Edwin VanCleef in the Deadmines.", auto = { item = 5191, owned = { "Cruel Barb" } } },
        },
        completeWith = { item = 5191, owned = { "Cruel Barb" } },
        tips = {
            "Players report anything from a few runs to dozens before it drops.",
            "Players love it as an early weapon, and Rogues and Warriors often carry two. Warriors, Paladins, Rogues, Hunters, Mages and Warlocks can use a one-handed sword. Learn One-Handed Swords before equipping it.",
        },
    },

    {
        -- Item 18832: epic Bind on Pickup, Unique one-hand sword, item level 70, requires level 60, +9 Strength,
        -- +9 Agility, equip: +1% crit. Dropped by Garr in Molten Core, 20% (warcraftdb). Not in Forever's
        -- tables yet, so not marked confirmed.
        id = "brutality_blade", library = true, itemQuality = 4, instance = { 409, "Molten Core" },
        icon = "inv_sword_15",
        name = "Brutality Blade",
        short = "Brutality Blade",
        category = "Epic Weapon", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "A one-handed sword dropped by Garr in Molten Core.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Loot Brutality Blade from Garr in {map:mc:Molten Core}.", auto = { item = 18832, owned = { "Brutality Blade" } } },
        },
        completeWith = { item = 18832, owned = { "Brutality Blade" } },
        tips = {
            "Drop chance is about 20%, roughly 1 kill in 5.",
            "Warriors, Paladins, Rogues, Hunters, Mages and Warlocks can use a one-handed sword. Learn One-Handed Swords before equipping it.",
        },
    },

    -- ---------------- Raids ----------------
    {
        id = "raid_mc", library = true, instance = { 409, "Molten Core" },
        icon = { "achievement_boss_ragnaros", "spell_fire_lavaspawn", "inv_misc_head_dragon_01" },
        name = "Clear Molten Core",
        short = "Molten Core",
        category = "Raid", difficulty = "Hard",
        timeEstimate = "1-2 Weeks",
        note = "Boss kills are tracked while you're in the raid with the addon enabled.",
        steps = BossSteps({
            { text = "Complete {att_mc:Attunement to the Core} in Blackrock Depths.", auto = { quest = 7848 } },
        }, { "Lucifron", "Magmadar", "Gehennas", "Garr", "Shazzrah", "Baron Geddon",
             "Golemagg the Incinerator", "Sulfuron Harbinger", "Majordomo Executus", "Ragnaros" }),
    },
    {
        -- Forever 2026-12-11: confirmed, open since December 9 with no changes (Wowhead; Karl's entrance waypoint).
        id = "raid_ony", library = true, forever = "confirmed", instance = { 249, "Onyxia's Lair" },
        icon = "inv_misc_head_dragon_01",
        name = "Slay Onyxia",
        short = "Onyxia",
        category = "Raid", difficulty = "Hard",
        timeEstimate = "1-2 Weeks",
        note = "Needs the Drakefire Amulet from the faction-specific attunement chain. Keep it in your inventory when you enter; it does not need to be equipped. Bring fire resistance.",
        steps = {
            { text = "Earn the Drakefire Amulet from the {att_ony:Onyxia attunement}.", auto = { item = 16309 } },
            { text = "Defeat Onyxia in {map:ony:Onyxia's Lair}.", auto = { boss = "Onyxia" } },
            { text = "Loot the Head of Onyxia and turn it in at your capital city.", auto = { item = { 18422, 18423 } } },
        },
    },
    {
        -- Wowhead Classic npc 12397, checked 2026-10-25: Lord Kazzak, the Blasted Lands world boss (a 40-player
        -- raid fight in the open). Wowhead's sightings cover x 32 to 44, y 62 to 80, centred near 37, 73. His
        -- loot includes The Eye of Shadow, the Infernal Headcage, the Empyrean Demolisher and the Core Felcloth
        -- Bag pattern. Whether the game reports his kill to the addon (ENCOUNTER_END) is unverified, so the
        -- note says to tick it by hand if it does not tick. Not marked confirmed in Forever.
        id = "raid_kazzak", library = true,
        icon = "spell_shadow_summoninfernal",
        name = "Slay Lord Kazzak",
        short = "Lord Kazzak",
        category = "Raid", difficulty = "Very Hard",
        timeEstimate = "Varies",
        note = "A world boss in the Blasted Lands that needs a full raid. If the kill does not tick on its own, tick it by hand.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Defeat Lord Kazzak in the Tainted Scar in the Blasted Lands.", auto = { boss = "Lord Kazzak" } },
        },
        tips = {
            "No attunement or instance is needed, but he is a raid-sized fight: bring a full raid.",
            "He drops {item:18665:The Eye of Shadow}, {item:18546:Infernal Headcage}, {item:17112:Empyrean Demolisher}, {item:19134:Flayed Doomguard Belt} and other epics, plus the {item:21371:Pattern: Core Felcloth Bag}.",
            "Anyone in the raid who is eligible can loot, so you do not need a drop for the goal: the kill is what counts.",
        },
    },
    {
        id = "raid_bwl", library = true, instance = { 469, "Blackwing Lair" },
        icon = { "achievement_boss_nefarion", "inv_misc_head_dragon_black", "inv_misc_head_dragon_01" },
        name = "Clear Blackwing Lair",
        short = "Blackwing Lair",
        category = "Raid", difficulty = "Very Hard",
        timeEstimate = "2-4 Weeks",
        note = "Boss kills are tracked while you're in the raid with the addon enabled.",
        steps = BossSteps({
            { text = "Complete {att_bwl:Blackhand's Command} in {key_ubrs:Upper Blackrock Spire} {map:brs:Show on map}.", auto = { quest = 7761 } },
        }, { "Razorgore the Untamed", "Vaelastrasz the Corrupt", "Broodlord Lashlayer", "Firemaw",
             "Ebonroc", "Flamegor", "Chromaggus", "Nefarian" }),
    },
    {
        id = "raid_zg", library = true, instance = { 309, "Zul'Gurub" },
        icon = { "achievement_boss_hakkar", "inv_misc_coin_01" },
        name = "Clear Zul'Gurub",
        short = "Zul'Gurub",
        category = "Raid", difficulty = "Hard",
        timeEstimate = "1-2 Weeks",
        note = "The 20-player troll raid. Gahz'ranka and the Edge of Madness boss are optional.",
        steps = BossSteps({}, { "High Priestess Jeklik", "High Priest Venoxis", "High Priestess Mar'li",
            "Bloodlord Mandokir", "Edge of Madness", "High Priest Thekal", "Gahz'ranka",
            "High Priestess Arlokk", "Jin'do the Hexxer", "Hakkar" }),
    },
    {
        id = "raid_aq20", library = true, instance = { 509, "Ruins of Ahn'Qiraj" },
        icon = { "achievement_boss_ossirian", "inv_misc_qirajicrystal_01" },
        name = "Clear Ruins of Ahn'Qiraj",
        short = "Ahn'Qiraj (AQ20)",
        category = "Raid", difficulty = "Hard",
        timeEstimate = "1-2 Weeks",
        note = "The 20-player AQ raid in Silithus. Kills here also build Cenarion Circle reputation.",
        steps = BossSteps({}, { "Kurinnaxx", "General Rajaxx", "Moam", "Buru the Gorger",
            "Ayamiss the Hunter", "Ossirian the Unscarred" }),
        tips = {
            "Moam, Buru and Ayamiss are optional; the raid can go straight from Rajaxx to Ossirian.",
            "Ossirian is only vulnerable near the crystals around his room. Move him from crystal to crystal.",
        },
    },
    {
        id = "raid_aq40", library = true, instance = { 531, "Ahn'Qiraj Temple", "Temple of Ahn'Qiraj" },
        icon = { "achievement_boss_cthun", "inv_misc_qirajicrystal_05" },
        name = "Clear Temple of Ahn'Qiraj",
        short = "Ahn'Qiraj (AQ40)",
        category = "Raid", difficulty = "Very Hard",
        timeEstimate = "1-2 Months",
        note = "The 40-player AQ raid. The Bug Trio, Viscidus and Ouro are optional for reaching C'Thun.",
        steps = BossSteps({}, { "The Prophet Skeram", { "Silithid Royalty", "Bug Trio" }, "Battleguard Sartura",
            "Fankriss the Unyielding", "Viscidus", "Princess Huhuran", { "Twin Emperors", "Emperor Vek" }, "Ouro", "C'Thun" }),
    },
    {
        id = "raid_naxx", library = true, instance = { 533, "Naxxramas" },
        icon = { "achievement_boss_kelthuzad_01", "inv_misc_head_dragon_01" },
        name = "Clear Naxxramas",
        short = "Naxxramas",
        category = "Raid", difficulty = "Extreme",
        timeEstimate = "3+ Months",
        note = "Clear all four wings, Sapphiron and Kel'Thuzad.",
        steps = BossSteps({
            { text = "Get {att_naxx:attuned to Naxxramas} at Light's Hope Chapel.", auto = { quest = { 9121, 9122, 9123 } } },
        }, { "Anub'Rekhan", "Grand Widow Faerlina", "Maexxna", "Noth the Plaguebringer", "Heigan the Unclean",
             "Loatheb", "Instructor Razuvious", "Gothik the Harvester", { "Four Horsemen" }, "Patchwerk",
             "Grobbulus", "Gluth", "Thaddius", "Sapphiron", "Kel'Thuzad" }),
    },
    -- New in WoW Forever, open since December 9, 2026. Boss lists from Wowhead's raid guides (updated
    -- 2026-12-10; Karl asked for every boss as a step, 2026-12-11): Hyjal Summit 13 encounters, the Barrow
    -- Deeps 8. The guides' order is not confirmed, but each ends with its last boss. Kills tick from the
    -- encounter name, matched as a substring, so each boss also lists a short name in case the game's
    -- encounter name is shorter. The last boss also ticks from its kill statistic. Until 2026-12-11 that
    -- last boss was the only step; Core.lua moves its saved tick to the end (bossSteps20261211).
    -- No `instance` yet: their map IDs are unknown.
    {
        id = "raid_hyjal", library = true, forever = "new",
        icon = { "spell_nature_starfall", "ability_druid_starfall" },
        name = "Clear Hyjal Summit",
        short = "Hyjal Summit",
        category = "Raid", difficulty = "Hard",
        timeEstimate = "1-2 Weeks",
        note = "The 20-player raid at the summit of Mount Hyjal. Thirteen bosses, ending with The Wild King.",
        steps = BossSteps({}, { "Bandalar", "Time-Lost Battalion", { "Old Gloomlurker", "Gloomlurker" },
            { "Kathris the Haunted", "Kathris" }, { "Elder Minderel", "Minderel" }, "Council of Thorns",
            "Ancient of Decay", { "Sylvestris Dusksong", "Sylvestris" }, { "Gharalis the Abyssal", "Gharalis" },
            { "Anara Chillwind", "Anara" }, { "Tracker Stillwind", "Stillwind" },
            { "Nythus the Dreambound", "Nythus" } }, {
            { text = "Defeat The Wild King.", hideProgressBar = true,
              auto = { boss = { "The Wild King", "Wild King" }, stat = { id = 63580, value = 1, what = "Wild King kills" } } },
        }),
        tips = {
            "You can take several bosses in any order. The Wild King comes last.",
            "Nythus the Dreambound drops Twisted Bough of the World Tree, which starts the Taldramir legendary for healers.",
        },
    },
    {
        id = "raid_barrow", library = true, forever = "new",
        icon = { "spell_nature_sleep", "spell_nature_starfall" },
        name = "Clear the Barrow Deeps",
        short = "Barrow Deeps",
        category = "Raid", difficulty = "Hard",
        timeEstimate = "2-4 Weeks",
        note = "The 10-player prison raid of The Watchers. Enter in Winterspring, Mount Hyjal or at the end of Blackmaw Hold. Eight bosses, ending with Sonya Darkhallow.",
        steps = BossSteps({}, { "Chillhowl", { "Khalith the Dreadspinner", "Khalith" }, "Amethrax",
            { "Ravus and Darlissa", "Ravus", "Darlissa" }, { "Elder Tangleclaw", "Tangleclaw" }, "Well of Sorrow",
            { "Del'lynar Songwood", "Del'lynar" } }, {
            { text = "Defeat Sonya Darkhallow.", hideProgressBar = true,
              auto = { boss = { "Sonya Darkhallow", "Sonya" }, stat = { id = 63581, value = 1, what = "Sonya Darkhallow kills" } } },
        }),
        tips = {
            "The last three bosses wait behind a locked door. The first five bosses drop shards of the Brooch of the Wardens, the key you forge once you reach Honored with The Watchers.",
            "Unsullied Owl Statuettes found inside give a large amount of reputation with The Watchers.",
            -- Wowhead news 384247 (2026-12-15), NPC 259913. The raid achievement still counts eight bosses.
            "A hidden ninth boss, Umbrinoth, comes after Sonya Darkhallow. Unconfirmed: players report that resurrecting Sonya after you defeat her starts the fight.",
        },
    },
    -- ---------------- Attunements and keys ----------------
    -- One goal each, so players add only the ones they need. IDs checked
    -- on Wowhead. Attunements are per character; a tick means at least
    -- one of your characters has it.
    {
        id = "att_mc", library = true,
        icon = "achievement_boss_ragnaros",
        name = "Attunement: Molten Core",
        short = "MC Attunement",
        category = "Attunement", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "Molten Core attunement from the entry portal in Blackrock Depths.",
        steps = {
            { text = "Reach level 55.", auto = { level = 55 } },
            { text = "Pick up 'Attunement to the Core' from Lothos Riftwaker in Blackrock Mountain.", auto = { questTaken = 7848, quest = 7848 }, mapZoom = 107 },
            { text = "Recover a Core Fragment at the Molten Core entry portal in Blackrock Depths.", auto = { item = 18412, quest = 7848 } },
            { text = "Return the Core Fragment to Lothos Riftwaker.", auto = { quest = 7848 }, mapZoom = 107 },
        },
    },
    {
        -- Forever 2026-12-11: confirmed (Karl), Onyxia's Lair is open and needs the Drakefire Amulet as in Classic.
        id = "att_ony_ally", library = true, forever = "confirmed", faction = "Alliance",
        icon = "inv_jewelry_talisman_11",
        name = "Attunement: Onyxia's Lair (Alliance)",
        short = "Onyxia Attunement",
        category = "Attunement", difficulty = "Hard",
        timeEstimate = "1-2 Weeks",
        note = "Alliance quest chain for the Drakefire Amulet. Starts in the Burning Steppes, then Blackrock Depths, Stormwind and Upper Blackrock Spire. 'The True Masters' is a series of six quests, tracked here as one step. Keep the amulet in your inventory to enter Onyxia's Lair.",
        steps = {
            { text = "Complete 'Dragonkin Menace' from Helendis Riverhorn.", auto = { quest = 4182 } },
            { text = "Complete 'The True Masters'.", auto = { quest = 4224 } },
            { text = "Complete 'Marshal Windsor'.", auto = { quest = 4241 } },
            { text = "Complete 'Abandoned Hope'.", auto = { quest = 4242 } },
            { text = "Complete 'A Crumpled Up Note'.", auto = { quest = 4264 } },
            { text = "Complete 'A Shred of Hope'.", auto = { quest = 4282 } },
            { text = "Complete 'Jail Break!'.", auto = { quest = 4322 } },
            { text = "Complete 'Stormwind Rendezvous'.", auto = { quest = 6402 } },
            { text = "Complete 'The Great Masquerade'.", auto = { quest = 6403 } },
            { text = "Complete 'The Dragon's Eye'.", auto = { quest = 6501 } },
            { text = "Complete 'Drakefire Amulet' and receive the amulet.", auto = { quest = 6502, item = 16309 } },
        },
        completeWith = { item = 16309, quest = 6502 },
    },
    {
        -- Forever 2026-12-11: confirmed (Karl), Onyxia's Lair is open and needs the Drakefire Amulet as in Classic.
        id = "att_ony_horde", library = true, forever = "confirmed", faction = "Horde",
        icon = "inv_jewelry_talisman_11",
        name = "Attunement: Onyxia's Lair (Horde)",
        short = "Onyxia Attunement",
        category = "Attunement", difficulty = "Hard",
        timeEstimate = "1-2 Weeks",
        note = "Horde quest chain for the Drakefire Amulet. Starts with 'Blood and Thunder' from Warlord Goretooth in Kargath (Badlands), then Lower Blackrock Spire, Orgrimmar, Desolace, the Western Plaguelands and Dustwallow Marsh (Emberstrife's four Test of Skulls quests), and ends in Upper Blackrock Spire. Keep the amulet in your inventory to enter Onyxia's Lair.",
        steps = {
            { text = "Turn in 'Warlord's Command' to Warlord Goretooth.", auto = { quest = 4903 }, mapZoom = 317 },
            { text = "Complete 'Eitrigg's Wisdom'.", auto = { quest = 4941 } },
            { text = "Complete 'For The Horde!'.", auto = { quest = 4974 } },
            { text = "Complete 'What the Wind Carries'.", auto = { quest = 6566 } },
            { text = "Complete 'The Champion of the Horde'.", auto = { quest = 6567 } },
            { text = "Complete 'The Testament of Rexxar'.", auto = { quest = 6568 } },
            { text = "Complete 'Oculus Illusions'.", auto = { quest = 6569 } },
            { text = "Complete 'Emberstrife'.", auto = { quest = 6570 } },
            { text = "Complete 'The Test of Skulls, Scryer'.", auto = { quest = 6582 } },
            { text = "Complete 'The Test of Skulls, Somnus'.", auto = { quest = 6583 } },
            { text = "Complete 'The Test of Skulls, Chronalis'.", auto = { quest = 6584 } },
            { text = "Complete 'The Test of Skulls, Axtroz'.", auto = { quest = 6585 } },
            { text = "Complete 'Ascension...'.", auto = { quest = 6601 } },
            { text = "Complete 'Blood of the Black Dragon Champion' and receive the Drakefire Amulet.", auto = { quest = 6602, item = 16309 } },
        },
        completeWith = { item = 16309, quest = 6602 },
    },
    {
        id = "att_bwl", library = true,
        icon = "achievement_boss_nefarion",
        name = "Attunement: Blackwing Lair",
        short = "BWL Attunement",
        category = "Attunement", difficulty = "Hard",
        timeEstimate = "1-2 Weeks",
        note = "Earn the Mark of Drakkisath in Blackrock Spire to use the Blackwing Lair entrance orb.",
        steps = {
            { text = "Reach level 55.", auto = { level = 55 } },
            { text = "Loot and read Blackhand's Command from the Scarshield Quartermaster in Blackrock Spire.", auto = { item = 18987, questTaken = 7761, quest = 7761 } },
            { text = "Defeat General Drakkisath in {key_ubrs:Upper Blackrock Spire}.", auto = { boss = "General Drakkisath", quest = 7761 } },
            { text = "Touch Drakkisath's Brand behind him to gain the Mark of Drakkisath.", auto = { quest = 7761 } },
        },
    },    {
        id = "att_naxx", library = true,
        icon = "achievement_boss_kelthuzad_01",
        name = "Attunement: Naxxramas",
        short = "Naxx Attunement",
        category = "Attunement", difficulty = "Hard",
        timeEstimate = "2-4 Weeks",
        note = "Attunement at Light's Hope Chapel in Eastern Plaguelands. Requires Honored with the Argent Dawn.",
        steps = {
            { text = "Reach level 60.", auto = { level = 60 } },
            { text = "Reach Honored with the {rep_argentdawn:Argent Dawn}.", auto = { rep = { faction = 529, standing = 6 }, quest = { 9121, 9122, 9123 } } },
            { text = "Get attuned at Light's Hope Chapel.", auto = { quest = { 9121, 9122, 9123 } } },
        },
        tips = {
            "Revered lowers the attunement cost.",
        },
    },
    {
        -- Forever 2026-12-09: listed, the Seal of Ascension and its quest are in Forever's data; steps unchecked.
        id = "key_ubrs", library = true, forever = "listed",
        icon = "inv_jewelry_ring_01",
        name = "Key: Seal of Ascension (Upper Blackrock Spire)",
        short = "UBRS Key",
        category = "Attunement", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "Opens Upper Blackrock Spire. Collect the gems in Lower Blackrock Spire.",
        steps = {
            { text = "Pick up 'Seal of Ascension' inside Blackrock Spire.", auto = { questTaken = { 4742, 4743 }, quest = { 4742, 4743 }, item = 12344 } },
            { text = "Forge the Seal of Ascension.", auto = { item = 12344, quest = 4743, owned = { "Seal of Ascension" } } },
        },
    },
    {
        id = "key_scholo", library = true,
        icon = "inv_misc_key_11",
        name = "Key: Skeleton Key (Scholomance)",
        short = "Scholomance Key",
        category = "Attunement", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "The Skeleton Key opens Scholomance's front door.",
        steps = {
            { text = "Complete 'The Key to Scholomance' and receive the Skeleton Key.", auto = { item = 13704, quest = { 5505, 5511 }, owned = { "Skeleton Key" } } },
        },
    },
    {
        id = "key_brd", library = true,
        icon = "inv_misc_key_08",
        name = "Key: Shadowforge Key (Blackrock Depths)",
        short = "Shadowforge Key",
        category = "Attunement", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "Opens the Shadowforge doors inside Blackrock Depths.",
        steps = {
            { text = "Complete the first 'Dark Iron Legacy'.", auto = { quest = { 3801, 3802 }, item = 11000 } },
            { text = "Complete the second 'Dark Iron Legacy' and receive the Shadowforge Key.", auto = { item = 11000, quest = 3802, owned = { "Shadowforge Key" } } },
        },
    },
    {
        id = "key_strat", library = true,
        icon = "inv_misc_key_13",
        name = "Key: Key to the City (Stratholme)",
        short = "Stratholme Key",
        category = "Attunement", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "Opens the locked gates in Stratholme.",
        steps = {
            { text = "Loot the Key to the City from Magistrate Barthilas in Stratholme.", auto = { item = 12382, owned = { "Key to the City" } } },
        },
    },
    {
        id = "key_dm", library = true,
        icon = "inv_misc_key_10",
        name = "Key: Crescent Key (Dire Maul)",
        short = "Dire Maul Key",
        category = "Attunement", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "Opens the locked doors in Dire Maul's West and North wings.",
        steps = {
            { text = "Loot the Crescent Key from Pusillin in Dire Maul East.", auto = { item = 18249, owned = { "Crescent Key" } } },
        },
    },
    -- ---------------- Professions ----------------
    {
        id = "prof_secondary", library = true, forever = "confirmed", group = true,
        icon = { "trade_fishing" },
        name = "Max Secondary Skills",
        short = "Secondary Skills",
        category = "Profession", difficulty = "Moderate",
        timeEstimate = "2-4 Weeks",
        note = "Reach 300 in Fishing, Cooking and First Aid across your characters. Pick the skills you want in the Library.",
        steps = { SkillStep("Fishing", 300), SkillStep("Cooking", 300), SkillStep("First Aid", 300) },
    },
    {
        id = "prof_all", library = true, forever = "confirmed", group = true,
        icon = { "trade_engineering" },
        name = "Max Primary Professions",
        short = "Professions",
        category = "Profession", difficulty = "Extreme",
        timeEstimate = "Ongoing",
        note = "Reach 300 in primary professions across your characters. Pick the professions you want in the Library.",
        steps = { SkillStep("Alchemy", 300), SkillStep("Blacksmithing", 300), SkillStep("Enchanting", 300),
                  SkillStep("Engineering", 300), SkillStep("Herbalism", 300), SkillStep("Leatherworking", 300),
                  SkillStep("Mining", 300), SkillStep("Skinning", 300), SkillStep("Tailoring", 300) },
    },


    -- Classic tournament rules, items and quest checked on Wowhead,
    -- 2026-10-10: /classic/guide/wow-classic-stranglethorn-vale-fishing-extravaganza
    {
        -- Forever 2026-12-09: listed, both prizes are in Forever's database; the tournament is unchecked.
        id = "fishing_extravaganza", library = true, forever = "listed",
        name = "Win the Stranglethorn Fishing Extravaganza", short = "Fishing Extravaganza",
        icon = "trade_fishing", category = "Profession", difficulty = "Very Hard",
        -- Suggested only to an angler; tips put Fishing 225+ as the practical level
        suggestSkill = { name = "Fishing", rank = 225 },
        timeEstimate = "Varies",
        note = "Be first to deliver 40 Speckled Tastyfish to Riggle Bassbait in Booty Bay and win a prize.",
        completeWith = { quest = 8193, item = { 19970, 19979 } },
        tips = {
            "Classic Era's tournament runs on Sundays. Check your realm's schedule; Forever's timing and rules are unconfirmed.",
            "Fishing 225 or higher reduces escaped fish.",
            "Set your hearthstone in Booty Bay and leave bag space.",
            "Either prize completes the goal: {item:19970:Arcanite Fishing Pole} or {item:19979:Hook of the Master Angler}.",
            "{item:19807:Speckled Tastyfish} expire after the event. You cannot save them for next week.",
        },
        steps = {
            { text = "Learn Fishing from a Fishing trainer.", icon = "trade_fishing", auto = { skill = { name = "Fishing", rank = 1 } } },
            { text = "Reach Fishing 150.", icon = "trade_fishing", auto = { skill = { name = "Fishing", rank = 150 } } },
            { text = "Catch 40 Speckled Tastyfish from Pools of Tastyfish in Stranglethorn Vale.", icon = "inv_misc_fish_21", auto = { item = 19807, count = 40 } },
            { text = "Turn in 'Master Angler' to Riggle Bassbait in Booty Bay before the other anglers.", icon = "trade_fishing", auto = { quest = 8193, item = { 19970, 19979 } } },
        },
    },

    -- The 1 Ring: Wowhead Classic item 8350, a joke ring ("Not quite as good as the 2 Ring") with +1 to every
    -- stat, bind when equipped, level 10. Only fishing drops it, very rarely: Wowhead's catch counts (read
    -- 2026-10-24) are about 0.19% of catches in Westfall and 0.02% or less in the capital cities, the
    -- Barrens, Silverpine and Darkshore. Karl's request. Counts the fish caught since the goal was added
    -- (Tallies.lua). Not marked confirmed in Forever.
    {
        -- Forever 2026-12-09: listed, in Forever's database; steps unchecked.
        id = "collect_the_1_ring", library = true, forever = "listed",
        icon = "inv_jewelry_ring_03",
        name = "The 1 Ring", short = "The 1 Ring",
        category = "Collectible", difficulty = "Extreme",
        timeEstimate = "Ongoing",
        note = "A joke ring with +1 to every stat, caught only by fishing. Very rare. Progress is tracked automatically.",
        completeWith = { item = 8350 },
        tally = { event = "fishing", label = "fish caught so far" },
        tips = {
            "Only fishing drops it. Wowhead's catch counts put it at roughly 1 in 500 catches in Westfall and far rarer, about 1 in 5,000 or worse, in the capital cities, the Barrens and Darkshore. Treat these as rough.",
            "It binds when equipped, so you can also buy one on the Auction House until someone wears it.",
            "You need level 10 to wear it. Its flavor text reads 'Not quite as good as the 2 Ring'.",
        },
        steps = {
            { text = "Learn Fishing from a Fishing trainer and get a Fishing Pole.", icon = "trade_fishing", auto = { skill = { name = "Fishing", rank = 1 } } },
            { text = "Catch {item:8350:The 1 Ring} while fishing.", icon = "inv_jewelry_ring_03", auto = { item = 8350 }, tally = true },
        },
    },

    -- Cozy Sleeping Bag: Forever item 211527 (rare, reusable, one-hour cooldown), Karl's request 2026-11-07.
    -- Quest chain read from forever.warcraftdb.com 2026-11-07: 79008 (Alliance, Burned-Out Remains in
    -- Westfall) or 79007 (Horde, in the Barrens), then 79192 Stepping Stones (Nailed Plank, ends at Pocket
    -- Litter), 79980 Scramble (to the Mound of Dirt), 79974 Wet Job (to the Carved Figurine, Loch Modan),
    -- 79975 Eagle's Fist (to the Messenger Bag, Thoradin's Wall) and 79976 This Must Be The Place (to the
    -- Hastily Rolled-Up Satchel), which gives the bag. All require level 14. Coordinates from the Method
    -- and wow.gg guides (2026-11-07; the Pocket Litter only from wow.gg). The Warcraft Tavern guide names
    -- the starting spots the other way round, but Forever's database places the Alliance start (object
    -- 415107) in Westfall. Not yet checked in game.
    {
        id = "cozy_sleeping_bag", library = true, forever = "new", needs = "forever", itemQuality = 3,
        icon = "inv_misc_bag_bigbagofenchantments",
        name = "Cozy Sleeping Bag", short = "Sleeping Bag",
        category = "Collectible", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "A hidden note trail across four zones that ends with a sleeping bag you can rest on for bonus experience. Progress is tracked automatically.",
        foreverNote = "A secret chase in Forever: follow a stranger's notes from Westfall and the Barrens to Thoradin's Wall.",
        tips = {
            "Each note is an object on the ground, not a quest giver. Click it to read it and pick up the next quest.",
            "Both note spots hold one object per faction: the cart wreckage at Alexston Farmstead in Westfall, and the burnt tower south of Camp Taurajo in the Barrens.",
            "Horde: Loch Modan is the hardest part. The dam is a long trip and level 30 guards are nearby.",
            "Thoradin's Wall: climb the cart leaning in the northern gap, then walk along the top of the wall to the platform.",
        },
        steps = {
            { text = "Reach level 14.", auto = { level = 14 } },
            { text = "Pick up '... and that note you found' from the note in the Burned-Out Remains (Alliance: Westfall, Horde: the Barrens).",
              icon = "inv_misc_note_01", auto = { questTaken = { 79007, 79008 } } },
            { text = "Turn in '... and that note you found' at the Nailed Plank on the other continent (Alliance: the Barrens, Horde: Westfall).",
              icon = "inv_misc_note_01", auto = { quest = { 79007, 79008 } } },
            { text = "Complete 'Stepping Stones' at the Pocket Litter in Stonetalon Mountains.", auto = { quest = 79192 } },
            { text = "Complete 'Scramble' at the Mound of Dirt, a hundred paces north down the cliff.", auto = { quest = 79980 } },
            { text = "Complete 'Wet Job' at the Carved Figurine on the Stonewrought Dam in Loch Modan.", auto = { quest = 79974 } },
            { text = "Complete 'Eagle's Fist' at the Messenger Bag on Thoradin's Wall.", auto = { quest = 79975 } },
            { text = "Complete 'This Must Be The Place' at the Hastily Rolled-Up Satchel to receive {item:211527:Cozy Sleeping Bag}.",
              icon = "inv_misc_bag_bigbagofenchantments", auto = { quest = 79976, item = 211527 } },
        },
        completeWith = { quest = 79976, item = 211527 },
    },

    -- ---------------- Milestones ----------------
    {
        id = "gold_5k", library = true, forever = "confirmed",
        icon = { "inv_misc_coin_02", "inv_misc_coin_01" },
        name = "Save 5,000 Gold",
        category = "Milestone", difficulty = "Hard",
        timeEstimate = "Varies",
        note = "Reach your gold target on one character. Progress is tracked automatically.",
        -- Right-click > Change target. Steps are the marks (fractions of
        -- the target), rebuilt by FGT.ApplyTargets; the steps below are
        -- the default target's.
        target = { kind = "money", default = 5000, min = 100, max = 200000, marks = { 0.2, 0.5, 1 },
                   name = "Save %s Gold", step = "Hold %s gold on one character.", unit = "gold" },
        steps = {
            { text = "Hold 1,000 gold on one character.", auto = { money = 1000 * 10000 } },
            { text = "Hold 2,500 gold on one character.", auto = { money = 2500 * 10000 } },
            { text = "Hold 5,000 gold on one character.", auto = { money = 5000 * 10000 } },
        },
    },

    -- ---------------- Social ----------------
    {
        id = "social_guild", library = true, forever = "confirmed",
        icon = { "inv_shirt_guildtabard_01", "inv_misc_groupneedmore" },
        name = "Join a Guild",
        category = "Social", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "Join a guild and wear its tabard. Progress is tracked automatically.",
        tips = {
            "Find guilds in Guild Recruitment or General chat.",
            "Buy {item:5976:Guild Tabards} from a capital city's Guild Master after your guild designs its tabard.",
        },
        steps = {
            { text = "Join a guild.", auto = { guild = true } },
            { text = "Buy a Guild Tabard from a Guild Master in a capital city.", auto = { item = 5976 } },
        },
    },
    {
        id = "social_friends", library = true, forever = "confirmed",
        icon = { "inv_misc_groupneedmore", "inv_misc_grouplooking" },
        name = "Make Friends",
        category = "Social", difficulty = "Moderate",
        timeEstimate = "Varies",
        note = "Build your friends list. Progress is tracked automatically.",
        tips = {
            "Right-click a player's name and choose Add Friend, or type /friend and their name.",
        },
        target = { kind = "friends", default = 25, min = 5, max = 100, marks = { 0.2, 0.4, 1 },
                   step = "Have %s friends.", unit = "friends" },
        steps = {
            { text = "Have 5 friends.", auto = { friends = 5 } },
            { text = "Have 10 friends.", auto = { friends = 10 } },
            { text = "Have 25 friends.", auto = { friends = 25 } },
        },
    },
    -- The next four count things the addon sees you do (Core.lua: FGT.COUNTERS), across all your
    -- characters. Icons are placeholders until Karl's art arrives.
    {
        id = "social_guild_dungeon", library = true, forever = "confirmed",
        icon = { "inv_misc_head_dragon_green", "inv_misc_groupneedmore" },
        name = "Dungeons with Guildmates", short = "Guild Dungeons",
        category = "Social", difficulty = "Moderate",
        timeEstimate = "Weeks",
        note = "Defeat dungeon bosses with a guildmate in your party. Progress is tracked automatically.",
        tips = {
            "One guildmate in your party is enough. You need to be in a guild yourself.",
            "Only bosses defeated while the addon is enabled are counted.",
        },
        target = { kind = "guildDungeonBosses", default = 25, min = 5, max = 200, marks = { 0.2, 0.4, 1 },
                   step = "Defeat %s dungeon bosses with guildmates.", unit = "bosses" },
        steps = {
            { text = "Defeat 5 dungeon bosses with guildmates.", auto = { guildDungeonBosses = 5 } },
            { text = "Defeat 10 dungeon bosses with guildmates.", auto = { guildDungeonBosses = 10 } },
            { text = "Defeat 25 dungeon bosses with guildmates.", auto = { guildDungeonBosses = 25 } },
        },
    },
    {
        id = "social_guild_raid", library = true, forever = "confirmed",
        icon = { "inv_misc_head_dragon_black", "inv_misc_groupneedmore" },
        name = "Raids with Guildmates", short = "Guild Raids",
        category = "Social", difficulty = "Hard",
        timeEstimate = "Months",
        note = "Defeat raid bosses with guildmates in your raid. Progress is tracked automatically.",
        tips = {
            "Five guildmates in your raid are enough, so a guild run counts and a pickup raid does not. You need to be in a guild yourself.",
            "Only bosses defeated while the addon is enabled are counted.",
        },
        target = { kind = "guildRaidBosses", default = 25, min = 5, max = 200, marks = { 0.2, 0.4, 1 },
                   step = "Defeat %s raid bosses with guildmates.", unit = "bosses" },
        steps = {
            { text = "Defeat 5 raid bosses with guildmates.", auto = { guildRaidBosses = 5 } },
            { text = "Defeat 10 raid bosses with guildmates.", auto = { guildRaidBosses = 10 } },
            { text = "Defeat 25 raid bosses with guildmates.", auto = { guildRaidBosses = 25 } },
        },
    },
    {
        id = "social_buffs", library = true, forever = "confirmed",
        classes = { MAGE = true, DRUID = true, PRIEST = true, PALADIN = true },
        icon = { "inv_misc_rune_03", "inv_misc_groupneedmore" },
        name = "Buff Others",
        category = "Social", difficulty = "Easy",
        timeEstimate = "Days",
        note = "Cast buffs on other players. Mages, Druids, Priests and Paladins can. Progress is tracked automatically.",
        tips = {
            "Arcane Intellect, Mark of the Wild, Power Word: Fortitude, Divine Spirit, Blessings and the other buffs you can cast on a friend count.",
            "Group buffs, like Arcane Brilliance and Gift of the Wild, count when you are in a group.",
            "Buffs are matched by their English names, so they do not count on other game languages yet.",
        },
        target = { kind = "buffs", default = 100, min = 10, max = 1000, marks = { 0.1, 0.5, 1 },
                   step = "Cast %s buffs on other players.", unit = "buffs" },
        steps = {
            { text = "Cast 10 buffs on other players.", auto = { buffs = 10 } },
            { text = "Cast 50 buffs on other players.", auto = { buffs = 50 } },
            { text = "Cast 100 buffs on other players.", auto = { buffs = 100 } },
        },
    },
    -- Ritual of Summoning, spell 698 on Wowhead Classic and Forever (2026-10-14): Warlock, level 20,
    -- one Soul Shard, icon spell_shadow_twilight. Counted when the ritual's cast succeeds (Core.lua:
    -- FGT.SUMMON_SPELL); the game gives the warlock no event when the summon itself completes.
    {
        id = "social_summons", library = true, forever = "confirmed",
        classes = { WARLOCK = true },
        icon = { "spell_shadow_twilight", "inv_misc_groupneedmore" },
        name = "Summon Players", short = "Summon Players",
        category = "Social", difficulty = "Easy",
        timeEstimate = "Weeks",
        note = "Summon group members with Ritual of Summoning. Only Warlocks can. Progress is tracked automatically.",
        tips = {
            "Warlocks learn Ritual of Summoning at level 20. Each ritual uses a {item:6265:Soul Shard}.",
            "A summon counts when your ritual begins. Two more group members click the portal to finish it.",
        },
        target = { kind = "summons", default = 50, min = 5, max = 500, marks = { 0.1, 0.5, 1 },
                   step = "Summon %s players.", unit = "summons" },
        steps = {
            { text = "Summon 5 players.", auto = { summons = 5 } },
            { text = "Summon 25 players.", auto = { summons = 25 } },
            { text = "Summon 50 players.", auto = { summons = 50 } },
        },
    },
    {
        id = "social_trades", library = true, forever = "confirmed",
        icon = { "inv_misc_coin_01", "inv_misc_groupneedmore" },
        name = "Make Trades",
        category = "Social", difficulty = "Easy",
        timeEstimate = "Days",
        note = "Complete trades with other players. Progress is tracked automatically.",
        tips = {
            "A trade counts when both of you accept it.",
        },
        target = { kind = "trades", default = 25, min = 5, max = 200, marks = { 0.2, 0.4, 1 },
                   step = "Complete %s trades with other players.", unit = "trades" },
        steps = {
            { text = "Complete 5 trades with other players.", auto = { trades = 5 } },
            { text = "Complete 10 trades with other players.", auto = { trades = 10 } },
            { text = "Complete 25 trades with other players.", auto = { trades = 25 } },
        },
    },
    {
        id = "social_campfires", library = true, forever = "new", needs = "campfire",
        icon = { "spell_fire_fire", "inv_misc_groupneedmore" },
        name = "Place Campfires", short = "Campfires",
        category = "Social", difficulty = "Easy",
        timeEstimate = "Days",
        note = "Place campfires, new in Forever. Progress is tracked automatically.",
        tips = {
            "A campfire counts when you place it from a Campfire Kit. Crafting a kit does not count.",
            "Campfires cannot be placed close to another fire, so each one has to be somewhere new.",
        },
        target = { kind = "campfires", default = 25, min = 5, max = 200, marks = { 0.2, 0.4, 1 },
                   step = "Place %s campfires.", unit = "campfires" },
        steps = {
            { text = "Place 5 campfires.", auto = { campfires = 5 } },
            { text = "Place 10 campfires.", auto = { campfires = 10 } },
            { text = "Place 25 campfires.", auto = { campfires = 25 } },
        },
    },
    -- Dances are counted from the emote itself (Core.lua hooks DoEmote); the Statistics window has no dance
    -- counter. Not checked on Forever, so not marked confirmed.
    {
        id = "social_dances", library = true,
        icon = { "inv_misc_note_01", "inv_misc_groupneedmore" },
        name = "Dance", short = "Dance",
        category = "Social", difficulty = "Easy",
        timeEstimate = "Days",
        note = "Dance with /dance. Progress is tracked automatically.",
        tips = {
            "Type /dance in chat, or choose Dance from the Emotes menu. Every dance counts, alone or not.",
            "Only dances made while the addon is enabled are counted.",
        },
        target = { kind = "dances", default = 25, min = 5, max = 500, marks = { 0.2, 0.4, 1 },
                   step = "Dance %s times.", one = "Dance for the first time.", unit = "dances" },
        steps = {
            { text = "Dance 5 times.", auto = { dances = 5 } },
            { text = "Dance 10 times.", auto = { dances = 10 } },
            { text = "Dance 25 times.", auto = { dances = 25 } },
        },
    },
    -- Chests are counted from the "Opening" cast on an object named like a chest (Core.lua: FGT.IsChestCast), only
    -- while this goal is added. Not checked on Forever, so not marked confirmed.
    {
        id = "social_chests", library = true,
        icon = { "inv_box_01", "inv_misc_groupneedmore" },
        name = "Open Treasure Chests", short = "Treasure Chests",
        category = "Social", difficulty = "Moderate",
        timeEstimate = "Weeks",
        note = "Open treasure chests in the world and in dungeons. Progress is tracked automatically.",
        tips = {
            "Right-click a chest such as a Solid Chest, Large Iron Bound Chest or Dark Coffer. It counts when the opening finishes.",
            "Locked chests need a key or Lockpicking first. Chests that open without a cast, which includes some raid chests, may not be counted.",
            "Only chests opened while this goal is added and the addon is enabled are counted, on any of your characters.",
        },
        target = { kind = "chests", default = 25, min = 5, max = 500, marks = { 0.2, 0.4, 1 },
                   step = "Open %s treasure chests.", one = "Open your first treasure chest.", unit = "chests" },
        steps = {
            { text = "Open 5 treasure chests.", auto = { chests = 5 } },
            { text = "Open 10 treasure chests.", auto = { chests = 10 } },
            { text = "Open 25 treasure chests.", auto = { chests = 25 } },
        },
    },
    {
        id = "social_dance_partners", library = true,
        icon = { "inv_misc_note_03", "inv_misc_groupneedmore" },
        name = "Dance With Others", short = "Dance Partners",
        category = "Social", difficulty = "Easy",
        timeEstimate = "Days",
        note = "Dance with other players. Progress is tracked automatically.",
        tips = {
            "Target another player and type /dance, or type /dance and their name. It counts as a dance with them.",
            "Only dances made while the addon is enabled are counted.",
        },
        target = { kind = "dancesWithOthers", default = 10, min = 3, max = 200, marks = { 0.3, 0.5, 1 },
                   step = "Dance with other players %s times.", one = "Dance with another player.", unit = "dances" },
        steps = {
            { text = "Dance with another player 3 times.", auto = { dancesWithOthers = 3 } },
            { text = "Dance with other players 5 times.", auto = { dancesWithOthers = 5 } },
            { text = "Dance with other players 10 times.", auto = { dancesWithOthers = 10 } },
        },
    },
}

for _, goal in ipairs(library) do
    table.insert(FGT.goals, goal)
end

-- Cloth donations to the capitals (Classic Era 1.12). Each capital's cloth quartermaster takes 60 Wool, Silk,
-- Mageweave and Runecloth once (minimum levels 12, 26, 40 and 50), then repeats "Additional Runecloth" (20
-- Runecloth, about 50 reputation). Quest ids, faction ids and reputation values are from the Questie database
-- bundled in research_notes; the quartermasters' names and places are from the Warcraft Wiki's Cloth
-- Quartermaster page. Faction ids are the Ambassador goals' (72, 47, 69, 54, 76, 81, 68, 530).
do
    local CITIES = {
        { key = "stormwind", name = "Stormwind", faction = "Alliance", rep = 72,
          npc = "Clavicus Knavingham", where = "the Mage Quarter of Stormwind City",
          quests = { 7791, 7793, 7794, 7795 }, icon = "spell_arcane_teleportstormwind" },
        { key = "ironforge", name = "Ironforge", faction = "Alliance", rep = 47,
          npc = "Mistina Steelshield", where = "the Great Forge in Ironforge",
          quests = { 7802, 7803, 7804, 7805 }, icon = "spell_arcane_teleportironforge" },
        { key = "darnassus", name = "Darnassus", faction = "Alliance", rep = 69,
          npc = "Raedon Duskstriker", where = "Craftsmen's Terrace in Darnassus",
          quests = { 7792, 7798, 7799, 7800 }, icon = "spell_arcane_teleportdarnassus" },
        { key = "gnomeregan", name = "Gnomeregan Exiles", short = "Gnomeregan", faction = "Alliance", rep = 54,
          npc = "Bubulo Acerbus", where = "Tinker Town in Ironforge",
          quests = { 7807, 7808, 7809, 7811 }, icon = "inv_misc_gear_01" },
        { key = "orgrimmar", name = "Orgrimmar", faction = "Horde", rep = 76,
          npc = "Rashona Straglash", where = "the Drag in Orgrimmar",
          quests = { 7826, 7827, 7831, 7824 }, icon = "spell_arcane_teleportorgrimmar" },
        { key = "undercity", name = "Undercity", faction = "Horde", rep = 68,
          npc = "Ralston Farnsley", where = "the Magic Quarter in Undercity",
          quests = { 7813, 7814, 7817, 7818 }, icon = "spell_arcane_teleportundercity" },
        { key = "thunderbluff", name = "Thunder Bluff", faction = "Horde", rep = 81,
          npc = "Rumstag Proudstrider", where = "the Middle Rise in Thunder Bluff",
          quests = { 7820, 7821, 7822, 7823 }, icon = "spell_arcane_teleportthunderbluff" },
        { key = "darkspear", name = "Darkspear Trolls", short = "Darkspear", faction = "Horde", rep = 530,
          npc = "Vehena", where = "the Valley of Spirits in Orgrimmar",
          quests = { 7833, 7834, 7835, 7836 }, icon = "inv_misc_head_troll_01" },
    }
    local TIERS = { { "Wool Cloth", "wool" }, { "Silk Cloth", "silk" }, { "Mageweave Cloth", "mageweave" }, { "Runecloth", "runecloth" } }
    for _, c in ipairs(CITIES) do
        local steps = {}
        for i, cloth in ipairs(TIERS) do
            steps[#steps + 1] = {
                text = string.format("Turn in 60 %s to %s in %s.", cloth[1], c.npc, c.where),
                icon = "inv_fabric_" .. cloth[2] .. "_01",
                auto = { quest = c.quests[i], forFaction = c.faction },
            }
        end
        for _, level in ipairs({ { 6, "Honored" }, { 7, "Revered" }, { 8, "Exalted" } }) do
            steps[#steps + 1] = {
                text = string.format("Reach %s with %s.", level[2], c.name),
                icon = c.icon,
                auto = { rep = { faction = c.rep, standing = level[1] }, forFaction = c.faction },
            }
        end
        table.insert(FGT.goals, {
            id = "cloth_" .. c.key, library = true, faction = c.faction,
            icon = { c.icon, "inv_fabric_runecloth_01" },
            name = "Cloth Donations: " .. c.name,
            short = (c.short or c.name) .. " Cloth",
            category = "Reputation", difficulty = "Hard",
            timeEstimate = "3+ Months",
            note = "Donate cloth to " .. c.npc .. " in " .. c.where .. ", then repeat Runecloth turn-ins up to Exalted with " .. c.name .. ".",
            steps = steps,
            tips = {
                "The one-time donations unlock at levels 12 (Wool), 26 (Silk), 40 (Mageweave) and 50 (Runecloth).",
                "After the Runecloth donation, " .. c.npc .. " offers the repeatable quest Additional Runecloth: 20 Runecloth for about 50 reputation. Repeat it to climb to Exalted.",
                "Counts toward the {rep_ambassador:Ambassador} goal.",
            },
        })
    end
end

-- AQ40 trash mounts: Classic names, IDs, icons and sources checked on
-- Wowhead's four crystal item pages, 2026-10-10. Independent color goals.
do
    for _, crystal in ipairs({
        { "Blue", 21218, "inv_misc_qirajicrystal_04" },
        { "Green", 21323, "inv_misc_qirajicrystal_03" },
        { "Yellow", 21324, "inv_misc_qirajicrystal_01" },
        { "Red", 21321, "inv_misc_qirajicrystal_02" },
    }) do
        local color, id, icon = crystal[1], crystal[2], crystal[3]
        local name = color .. " Qiraji Resonating Crystal"
        table.insert(FGT.goals, {
            id = "mount_qiraji_" .. color:lower(), library = true,
            name = name, short = color .. " Qiraji", icon = icon,
            category = "Mount", difficulty = color == "Red" and "Very Hard" or "Hard",
            timeEstimate = "Varies",
            note = "Collect the " .. color:lower() .. " Qiraji battle tank from trash in Temple of Ahn'Qiraj.",
            steps = {
                { text = "Loot the " .. name .. " from trash enemies in Temple of Ahn'Qiraj.",
                  icon = icon, auto = { item = id, owned = { color .. " Qiraji" } } },
            },
            completeWith = { item = id, owned = { color .. " Qiraji" } },
            tips = {
                "Classic Era: level 60 required; usable only inside Temple of Ahn'Qiraj. Forever's rules are unconfirmed.",
                "Red is rarer than blue, green and yellow. These mounts do not require the {mount_qiraji:black battle tank}'s Scarab Gong event.",
            },
        })
    end
end

-- ============================================================
-- Item sets (Tier 1, Tier 2, dungeon sets)
-- ============================================================
-- Each class set is a section; each piece ticks itself when it shows
-- up in your bags, bank or gear on any character (by item ID or name).
-- Piece names and IDs from Wowhead's Classic item-set pages.
local function BuildSetSections(sets)
    local sections = {}
    for _, set in ipairs(sets) do
        local class, setName, pieces = set[1], set[2], set[3]
        local list = {}
        for _, p in ipairs(pieces) do
            -- p = { piece name, item id, where it comes from (Wowhead), item icon (optional) }
            table.insert(list, { name = p[1], text = p[3] and ("Collect " .. p[1]
                .. (p[3]:match("^PvP rank") and " at " or " from ") .. p[3] .. ".")
                or ("Collect " .. p[1] .. "  |cff888888Source unknown|r"),
                                 icon = p[4], materials = {}, auto = { item = p[2], owned = { p[1] } } })
        end
        -- set[4] = true: a set new in WoW Forever (blue NEW part)
        table.insert(sections, { icon = "ClassIcon_" .. class, name = class .. " - " .. setName, pieces = list,
                                 forever = set[4] and "new" or nil })
    end
    return sections
end

local TIER1 = {
    { "Warrior", "Battlegear of Might", { { "Helm of Might", 16866, "Garr", "inv_helmet_09" }, { "Pauldrons of Might", 16868, "Sulfuron Harbinger", "inv_shoulder_15" }, { "Breastplate of Might", 16865, "Golemagg the Incinerator", "inv_chest_plate16" }, { "Gauntlets of Might", 16863, "Lucifron", "inv_gauntlets_10" }, { "Legplates of Might", 16867, "Magmadar", "inv_pants_04" }, { "Belt of Might", 16864, "Molten Core trash", "inv_belt_09" }, { "Bracers of Might", 16861, "Molten Core trash", "inv_bracer_19" }, { "Sabatons of Might", 16862, "Gehennas", "inv_boots_plate_04" } } },
    { "Paladin", "Lawbringer Armor", { { "Lawbringer Helm", 16854, "Garr", "inv_helmet_05" }, { "Lawbringer Spaulders", 16856, "Baron Geddon", "inv_shoulder_20" }, { "Lawbringer Chestguard", 16853, "Golemagg the Incinerator", "inv_chest_plate03" }, { "Lawbringer Gauntlets", 16860, "Gehennas", "inv_gauntlets_29" }, { "Lawbringer Legplates", 16855, "Magmadar", "inv_pants_04" }, { "Lawbringer Belt", 16858, "Molten Core trash", "inv_belt_27" }, { "Lawbringer Bracers", 16857, "Molten Core trash", "inv_bracer_18" }, { "Lawbringer Boots", 16859, "Lucifron", "inv_boots_plate_09" } } },
    { "Hunter", "Giantstalker Armor", { { "Giantstalker's Helmet", 16846, "Garr", "inv_helmet_05" }, { "Giantstalker's Epaulets", 16848, "Sulfuron Harbinger", "inv_shoulder_10" }, { "Giantstalker's Breastplate", 16845, "Golemagg the Incinerator", "inv_chest_chain_03" }, { "Giantstalker's Gloves", 16852, "Shazzrah", "inv_gauntlets_10" }, { "Giantstalker's Leggings", 16847, "Magmadar", "inv_pants_mail_03" }, { "Giantstalker's Belt", 16851, "Molten Core trash", "inv_belt_28" }, { "Giantstalker's Bracers", 16850, "Molten Core trash", "inv_bracer_17" }, { "Giantstalker's Boots", 16849, "Gehennas", "inv_boots_chain_13" } } },
    { "Rogue", "Nightslayer Armor", { { "Nightslayer Cover", 16821, "Garr", "inv_helmet_41" }, { "Nightslayer Shoulder Pads", 16823, "Sulfuron Harbinger", "inv_shoulder_25" }, { "Nightslayer Chestpiece", 16820, "Golemagg the Incinerator", "inv_chest_cloth_07" }, { "Nightslayer Gloves", 16826, "Gehennas", "inv_gauntlets_21" }, { "Nightslayer Pants", 16822, "Magmadar", "inv_pants_06" }, { "Nightslayer Belt", 16827, "Molten Core trash", "inv_belt_23" }, { "Nightslayer Bracelets", 16825, "Molten Core trash", "inv_bracer_02" }, { "Nightslayer Boots", 16824, "Shazzrah", "inv_boots_08" } } },
    { "Priest", "Vestments of Prophecy", { { "Circlet of Prophecy", 16813, "Garr", "inv_helmet_34" }, { "Mantle of Prophecy", 16816, "Sulfuron Harbinger", "inv_shoulder_02" }, { "Robes of Prophecy", 16815, "Golemagg the Incinerator", "inv_chest_cloth_03" }, { "Gloves of Prophecy", 16812, "Gehennas", "inv_gauntlets_14" }, { "Pants of Prophecy", 16814, "Magmadar", "inv_pants_08" }, { "Girdle of Prophecy", 16817, "Molten Core trash", "inv_belt_22" }, { "Vambraces of Prophecy", 16819, "Molten Core trash", "inv_bracer_09" }, { "Boots of Prophecy", 16811, "Shazzrah", "inv_boots_07" } } },
    { "Shaman", "The Earthfury", { { "Earthfury Helmet", 16842, "Garr", "inv_helmet_09" }, { "Earthfury Epaulets", 16844, "Baron Geddon", "inv_shoulder_29" }, { "Earthfury Vestments", 16841, "Golemagg the Incinerator", "inv_chest_chain_11" }, { "Earthfury Gauntlets", 16839, "Gehennas", "inv_gauntlets_11" }, { "Earthfury Legguards", 16843, "Magmadar", "inv_pants_03" }, { "Earthfury Belt", 16838, "Molten Core trash", "inv_belt_14" }, { "Earthfury Bracers", 16840, "Molten Core trash", "inv_bracer_16" }, { "Earthfury Boots", 16837, "Lucifron", "inv_boots_plate_06" } } },
    { "Mage", "Arcanist Regalia", { { "Arcanist Crown", 16795, "Garr", "inv_helmet_53" }, { "Arcanist Mantle", 16797, "Baron Geddon", "inv_shoulder_02" }, { "Arcanist Robes", 16798, "Golemagg the Incinerator", "inv_chest_cloth_03" }, { "Arcanist Gloves", 16801, "Shazzrah", "inv_gauntlets_14" }, { "Arcanist Leggings", 16796, "Magmadar", "inv_pants_08" }, { "Arcanist Belt", 16802, "Molten Core trash", "inv_belt_30" }, { "Arcanist Bindings", 16799, "Molten Core trash", "inv_belt_29" }, { "Arcanist Boots", 16800, "Lucifron", "inv_boots_07" } } },
    { "Warlock", "Felheart Raiment", { { "Felheart Horns", 16808, "Garr", "inv_helmet_08" }, { "Felheart Shoulder Pads", 16807, "Baron Geddon", "inv_shoulder_23" }, { "Felheart Robes", 16809, "Golemagg the Incinerator", "inv_chest_cloth_09" }, { "Felheart Gloves", 16805, "Lucifron", "inv_gauntlets_19" }, { "Felheart Pants", 16810, "Magmadar", "inv_pants_cloth_14" }, { "Felheart Belt", 16806, "Molten Core trash", "inv_belt_13" }, { "Felheart Bracers", 16804, "Molten Core trash", "inv_bracer_07" }, { "Felheart Slippers", 16803, "Shazzrah", "inv_boots_cloth_05" } } },
    { "Druid", "Cenarion Raiment", { { "Cenarion Helm", 16834, "Garr", "inv_helmet_09" }, { "Cenarion Spaulders", 16836, "Baron Geddon", "inv_shoulder_07" }, { "Cenarion Vestments", 16833, "Golemagg the Incinerator", "inv_chest_cloth_06" }, { "Cenarion Gloves", 16831, "Shazzrah", "inv_gauntlets_07" }, { "Cenarion Leggings", 16835, "Magmadar", "inv_pants_06" }, { "Cenarion Belt", 16828, "Molten Core trash", "inv_belt_06" }, { "Cenarion Bracers", 16830, "Molten Core trash", "inv_bracer_03" }, { "Cenarion Boots", 16829, "Lucifron", "inv_boots_08" } } },
}

local TIER2 = {
    { "Warrior", "Battlegear of Wrath", { { "Helm of Wrath", 16963, "Onyxia", "inv_helmet_71" }, { "Pauldrons of Wrath", 16961, "Chromaggus", "inv_shoulder_34" }, { "Breastplate of Wrath", 16966, "Nefarian", "inv_chest_plate16" }, { "Gauntlets of Wrath", 16964, "Firemaw, Ebonroc or Flamegor", "inv_gauntlets_10" }, { "Legplates of Wrath", 16962, "Ragnaros", "inv_pants_04" }, { "Waistband of Wrath", 16960, "Vaelastrasz the Corrupt", "inv_belt_09" }, { "Bracelets of Wrath", 16959, "Razorgore the Untamed", "inv_bracer_19" }, { "Sabatons of Wrath", 16965, "Broodlord Lashlayer", "inv_boots_plate_04" } } },
    { "Paladin", "Judgement Armor", { { "Judgement Crown", 16955, "Onyxia", "inv_helmet_74" }, { "Judgement Spaulders", 16953, "Chromaggus", "inv_shoulder_37" }, { "Judgement Breastplate", 16958, "Nefarian", "inv_chest_plate03" }, { "Judgement Gauntlets", 16956, "Firemaw, Ebonroc or Flamegor", "inv_gauntlets_29" }, { "Judgement Legplates", 16954, "Ragnaros", "inv_pants_04" }, { "Judgement Belt", 16952, "Vaelastrasz the Corrupt", "inv_belt_27" }, { "Judgement Bindings", 16951, "Razorgore the Untamed", "inv_bracer_18" }, { "Judgement Sabatons", 16957, "Broodlord Lashlayer", "inv_boots_plate_09" } } },
    { "Hunter", "Dragonstalker Armor", { { "Dragonstalker's Helm", 16939, "Onyxia", "inv_helmet_05" }, { "Dragonstalker's Spaulders", 16937, "Chromaggus", "inv_shoulder_10" }, { "Dragonstalker's Breastplate", 16942, "Nefarian", "inv_chest_chain_03" }, { "Dragonstalker's Gauntlets", 16940, "Firemaw, Ebonroc or Flamegor", "inv_gauntlets_10" }, { "Dragonstalker's Legguards", 16938, "Ragnaros", "inv_pants_03" }, { "Dragonstalker's Belt", 16936, "Vaelastrasz the Corrupt", "inv_belt_28" }, { "Dragonstalker's Bracers", 16935, "Razorgore the Untamed", "inv_bracer_17" }, { "Dragonstalker's Greaves", 16941, "Broodlord Lashlayer", "inv_boots_plate_07" } } },
    { "Rogue", "Bloodfang Armor", { { "Bloodfang Hood", 16908, "Onyxia", "inv_helmet_41" }, { "Bloodfang Spaulders", 16832, "Chromaggus", "inv_shoulder_23" }, { "Bloodfang Chestpiece", 16905, "Nefarian", "inv_chest_cloth_07" }, { "Bloodfang Gloves", 16907, "Firemaw, Ebonroc or Flamegor", "inv_gauntlets_21" }, { "Bloodfang Pants", 16909, "Ragnaros", "inv_pants_06" }, { "Bloodfang Belt", 16910, "Vaelastrasz the Corrupt", "inv_belt_23" }, { "Bloodfang Bracers", 16911, "Razorgore the Untamed", "inv_bracer_02" }, { "Bloodfang Boots", 16906, "Broodlord Lashlayer", "inv_boots_08" } } },
    { "Priest", "Vestments of Transcendence", { { "Halo of Transcendence", 16921, "Onyxia", "inv_helmet_24" }, { "Pauldrons of Transcendence", 16924, "Chromaggus", "inv_shoulder_02" }, { "Robes of Transcendence", 16923, "Nefarian", "inv_chest_cloth_03" }, { "Handguards of Transcendence", 16920, "Firemaw, Ebonroc or Flamegor", "inv_gauntlets_14" }, { "Leggings of Transcendence", 16922, "Ragnaros", "inv_pants_08" }, { "Belt of Transcendence", 16925, "Vaelastrasz the Corrupt", "inv_belt_22" }, { "Bindings of Transcendence", 16926, "Razorgore the Untamed", "inv_bracer_09" }, { "Boots of Transcendence", 16919, "Broodlord Lashlayer", "inv_boots_07" } } },
    { "Shaman", "The Ten Storms", { { "Helmet of Ten Storms", 16947, "Onyxia", "inv_helmet_69" }, { "Epaulets of Ten Storms", 16945, "Chromaggus", "inv_shoulder_33" }, { "Breastplate of Ten Storms", 16950, "Nefarian", "inv_chest_chain_11" }, { "Gauntlets of Ten Storms", 16948, "Firemaw, Ebonroc or Flamegor", "inv_gauntlets_11" }, { "Legplates of Ten Storms", 16946, "Ragnaros", "inv_pants_03" }, { "Belt of Ten Storms", 16944, "Vaelastrasz the Corrupt", "inv_belt_14" }, { "Bracers of Ten Storms", 16943, "Razorgore the Untamed", "inv_bracer_16" }, { "Greaves of Ten Storms", 16949, "Broodlord Lashlayer", "inv_boots_plate_06" } } },
    { "Mage", "Netherwind Regalia", { { "Netherwind Crown", 16914, "Onyxia", "inv_helmet_70" }, { "Netherwind Mantle", 16917, "Chromaggus", "inv_shoulder_32" }, { "Netherwind Robes", 16916, "Nefarian", "inv_chest_cloth_03" }, { "Netherwind Gloves", 16913, "Firemaw, Ebonroc or Flamegor", "inv_gauntlets_14" }, { "Netherwind Pants", 16915, "Ragnaros", "inv_pants_08" }, { "Netherwind Belt", 16818, "Vaelastrasz the Corrupt", "inv_belt_22" }, { "Netherwind Bindings", 16918, "Razorgore the Untamed", "inv_bracer_09" }, { "Netherwind Boots", 16912, "Broodlord Lashlayer", "inv_boots_07" } } },
    { "Warlock", "Nemesis Raiment", { { "Nemesis Skullcap", 16929, "Onyxia", "inv_helmet_08" }, { "Nemesis Spaulders", 16932, "Chromaggus", "inv_shoulder_19" }, { "Nemesis Robes", 16931, "Nefarian", "inv_chest_leather_01" }, { "Nemesis Gloves", 16928, "Firemaw, Ebonroc or Flamegor", "inv_gauntlets_19" }, { "Nemesis Leggings", 16930, "Ragnaros", "inv_pants_07" }, { "Nemesis Belt", 16933, "Vaelastrasz the Corrupt", "inv_belt_13" }, { "Nemesis Bracers", 16934, "Razorgore the Untamed", "inv_bracer_07" }, { "Nemesis Boots", 16927, "Broodlord Lashlayer", "inv_boots_05" } } },
    { "Druid", "Stormrage Raiment", { { "Stormrage Cover", 16900, "Onyxia", "inv_helmet_09" }, { "Stormrage Pauldrons", 16902, "Chromaggus", "inv_shoulder_07" }, { "Stormrage Chestguard", 16897, "Nefarian", "inv_chest_chain_16" }, { "Stormrage Handguards", 16899, "Firemaw, Ebonroc or Flamegor", "inv_gauntlets_25" }, { "Stormrage Legguards", 16901, "Ragnaros", "inv_pants_06" }, { "Stormrage Belt", 16903, "Vaelastrasz the Corrupt", "inv_belt_06" }, { "Stormrage Bracers", 16904, "Razorgore the Untamed", "inv_bracer_03" }, { "Stormrage Boots", 16898, "Broodlord Lashlayer", "inv_boots_08" } } },
}

-- Dungeon Set 1 (Tier 0): drops from Scholomance, Stratholme and Blackrock
-- Spire. Sources, icons and IDs from Wowhead's item pages ("Dropped by").
local DUNGEON1 = {
    { "Warrior", "Battlegear of Valor", { { "Helm of Valor", 16731, "Darkmaster Gandling (Scholomance)", "inv_helmet_02" }, { "Spaulders of Valor", 16733, "Warchief Rend Blackhand (Upper Blackrock Spire)", "inv_shoulder_30" }, { "Breastplate of Valor", 16730, "General Drakkisath (Upper Blackrock Spire)", "inv_chest_plate03" }, { "Gauntlets of Valor", 16737, "Ramstein the Gorger (Stratholme)", "inv_gauntlets_26" }, { "Legplates of Valor", 16732, "Baron Rivendare (Stratholme)", "inv_pants_04" }, { "Belt of Valor", 16736, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_belt_34" }, { "Bracers of Valor", 16735, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_bracer_18" }, { "Boots of Valor", 16734, "Kirtonos the Herald (Scholomance)", "inv_boots_plate_03" } } },
    { "Paladin", "Lightforge Armor", { { "Lightforge Helm", 16727, "Darkmaster Gandling (Scholomance)", "inv_helmet_08" }, { "Lightforge Spaulders", 16729, "The Beast (Upper Blackrock Spire)", "inv_shoulder_10" }, { "Lightforge Breastplate", 16726, "General Drakkisath (Upper Blackrock Spire)", "inv_chest_plate03" }, { "Lightforge Gauntlets", 16724, "Timmy the Cruel (Stratholme)", "inv_gauntlets_19" }, { "Lightforge Legplates", 16728, "Baron Rivendare (Stratholme)", "inv_pants_04" }, { "Lightforge Belt", 16723, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_belt_11" }, { "Lightforge Bracers", 16722, "Lord Alexei Barov or trash in Scholomance", "inv_bracer_14" }, { "Lightforge Boots", 16725, "Grand Crusader Dathrohan (Stratholme)", "inv_boots_plate_03" } } },
    { "Hunter", "Beaststalker Armor", { { "Beaststalker's Cap", 16677, "Darkmaster Gandling (Scholomance)", "inv_helmet_24" }, { "Beaststalker's Mantle", 16679, "Overlord Wyrmthalak (Lower Blackrock Spire)", "inv_shoulder_10" }, { "Beaststalker's Tunic", 16674, "General Drakkisath (Upper Blackrock Spire)", "inv_chest_chain_03" }, { "Beaststalker's Gloves", 16676, "War Master Voone (Lower Blackrock Spire)", "inv_gauntlets_10" }, { "Beaststalker's Pants", 16678, "Baron Rivendare (Stratholme)", "inv_pants_03" }, { "Beaststalker's Belt", 16680, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_belt_28" }, { "Beaststalker's Bindings", 16681, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_bracer_17" }, { "Beaststalker's Boots", 16675, "Nerub'enkan (Stratholme)", "inv_boots_plate_07" } } },
    { "Rogue", "Shadowcraft Armor", { { "Shadowcraft Cap", 16707, "Darkmaster Gandling (Scholomance)", "inv_helmet_41" }, { "Shadowcraft Spaulders", 16708, "Cannon Master Willey (Stratholme)", "inv_shoulder_07" }, { "Shadowcraft Tunic", 16721, "General Drakkisath (Upper Blackrock Spire)", "inv_chest_leather_07" }, { "Shadowcraft Gloves", 16712, "Shadow Hunter Vosh'gajin (Lower Blackrock Spire)", "inv_gauntlets_24" }, { "Shadowcraft Pants", 16709, "Baron Rivendare (Stratholme)", "inv_pants_02" }, { "Shadowcraft Belt", 16713, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_belt_03" }, { "Shadowcraft Bracers", 16710, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_bracer_07" }, { "Shadowcraft Boots", 16711, "Rattlegore (Scholomance)", "inv_boots_08" } } },
    { "Priest", "Vestments of the Devout", { { "Devout Crown", 16693, "Darkmaster Gandling (Scholomance)", "inv_crown_01" }, { "Devout Mantle", 16695, "Solakar Flamewreath (Upper Blackrock Spire)", "inv_shoulder_02" }, { "Devout Robe", 16690, "General Drakkisath (Upper Blackrock Spire)", "inv_chest_cloth_11" }, { "Devout Gloves", 16692, "Archivist Galford (Stratholme)", "inv_gauntlets_14" }, { "Devout Skirt", 16694, "Baron Rivendare (Stratholme)", "inv_pants_08" }, { "Devout Belt", 16696, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_belt_10" }, { "Devout Bracers", 16697, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_belt_31" }, { "Devout Sandals", 16691, "Maleki the Pallid (Stratholme)", "inv_boots_05" } } },
    { "Shaman", "The Elements", { { "Coif of Elements", 16667, "Darkmaster Gandling (Scholomance)", "inv_helmet_04" }, { "Pauldrons of Elements", 16669, "Gyth (Upper Blackrock Spire)", "inv_shoulder_29" }, { "Vest of Elements", 16666, "General Drakkisath (Upper Blackrock Spire)", "inv_chest_chain_11" }, { "Gauntlets of Elements", 16672, "Pyroguard Emberseer (Upper Blackrock Spire)", "inv_gauntlets_11" }, { "Kilt of Elements", 16668, "Baron Rivendare (Stratholme)", "inv_pants_03" }, { "Cord of Elements", 16673, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_belt_16" }, { "Bindings of Elements", 16671, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_bracer_02" }, { "Boots of Elements", 16670, "Highlord Omokk (Lower Blackrock Spire)", "inv_boots_wolf" } } },
    { "Mage", "Magister's Regalia", { { "Magister's Crown", 16686, "Darkmaster Gandling (Scholomance)", "inv_crown_02" }, { "Magister's Mantle", 16689, "Ras Frostwhisper (Scholomance)", "inv_shoulder_23" }, { "Magister's Robes", 16688, "General Drakkisath (Upper Blackrock Spire)", "inv_chest_cloth_25" }, { "Magister's Gloves", 16684, "Doctor Theolen Krastinov (Scholomance)", "inv_gauntlets_17" }, { "Magister's Leggings", 16687, "Baron Rivendare (Stratholme)", "inv_pants_06" }, { "Magister's Belt", 16685, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_belt_08" }, { "Magister's Bindings", 16683, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_jewelry_ring_23" }, { "Magister's Boots", 16682, "Hearthsinger Forresten (Stratholme)", "inv_boots_02" } } },
    { "Warlock", "Dreadmist Raiment", { { "Dreadmist Mask", 16698, "Darkmaster Gandling (Scholomance)", "inv_helmet_29" }, { "Dreadmist Mantle", 16701, "Jandice Barov (Scholomance)", "inv_misc_bone_taurenskull_01" }, { "Dreadmist Robe", 16700, "General Drakkisath (Upper Blackrock Spire)", "inv_chest_cloth_49" }, { "Dreadmist Wraps", 16705, "Lorekeeper Polkelt (Scholomance)", "inv_gauntlets_32" }, { "Dreadmist Leggings", 16699, "Baron Rivendare (Stratholme)", "inv_pants_08" }, { "Dreadmist Belt", 16702, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_belt_12" }, { "Dreadmist Bracers", 16703, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_bracer_13" }, { "Dreadmist Sandals", 16704, "Baroness Anastari (Stratholme)", "inv_boots_05" } } },
    { "Druid", "Wildheart Raiment", { { "Wildheart Cowl", 16720, "Darkmaster Gandling (Scholomance)", "inv_helmet_27" }, { "Wildheart Spaulders", 16718, "Gizrul the Slavener (Lower Blackrock Spire)", "inv_shoulder_01" }, { "Wildheart Vest", 16706, "General Drakkisath (Upper Blackrock Spire)", "inv_chest_plate06" }, { "Wildheart Gloves", 16717, "The Unforgiven (Stratholme)", "inv_gauntlets_17" }, { "Wildheart Kilt", 16719, "Baron Rivendare (Stratholme)", "inv_pants_08" }, { "Wildheart Belt", 16716, "The Ravenian (Scholomance)", "inv_belt_15" }, { "Wildheart Bracers", 16714, "random dungeon trash (Stratholme, Scholomance, Blackrock Spire)", "inv_bracer_09" }, { "Wildheart Boots", 16715, "Mother Smolderweb (Lower Blackrock Spire)", "inv_boots_08" } } },
}

-- Dungeon Set 2 (Tier 0.5): every piece is a quest reward from the upgrade
-- chain, and the quest depends only on the slot (checked per item on Wowhead).
local DUNGEON2 = {
    { "Warrior", "Battlegear of Heroism", { { "Helm of Heroism", 21999, "the quest 'Saving the Best for Last'", "inv_helmet_02" }, { "Spaulders of Heroism", 22001, "the quest 'Anthion's Parting Words'", "inv_shoulder_30" }, { "Breastplate of Heroism", 21997, "the quest 'Saving the Best for Last'", "inv_chest_plate03" }, { "Gauntlets of Heroism", 21998, "the quest 'Just Compensation'", "inv_gauntlets_26" }, { "Legplates of Heroism", 22000, "the quest 'Anthion's Parting Words'", "inv_pants_04" }, { "Belt of Heroism", 21994, "the quest 'Just Compensation'", "inv_belt_34" }, { "Bracers of Heroism", 21996, "the quest 'An Earnest Proposition'", "inv_bracer_18" }, { "Boots of Heroism", 21995, "the quest 'Anthion's Parting Words'", "inv_boots_plate_03" } } },
    { "Paladin", "Soulforge Armor", { { "Soulforge Helm", 22091, "the quest 'Saving the Best for Last'", "inv_helmet_08" }, { "Soulforge Spaulders", 22093, "the quest 'Anthion's Parting Words'", "inv_shoulder_10" }, { "Soulforge Breastplate", 22089, "the quest 'Saving the Best for Last'", "inv_chest_plate03" }, { "Soulforge Gauntlets", 22090, "the quest 'Just Compensation'", "inv_gauntlets_19" }, { "Soulforge Legplates", 22092, "the quest 'Anthion's Parting Words'", "inv_pants_04" }, { "Soulforge Belt", 22086, "the quest 'Just Compensation'", "inv_belt_11" }, { "Soulforge Bracers", 22088, "the quest 'An Earnest Proposition'", "inv_bracer_14" }, { "Soulforge Boots", 22087, "the quest 'Anthion's Parting Words'", "inv_boots_plate_03" } } },
    { "Hunter", "Beastmaster Armor", { { "Beastmaster's Cap", 22013, "the quest 'Saving the Best for Last'", "inv_helmet_24" }, { "Beastmaster's Mantle", 22016, "the quest 'Anthion's Parting Words'", "inv_shoulder_10" }, { "Beastmaster's Tunic", 22060, "the quest 'Saving the Best for Last'", "inv_chest_chain_03" }, { "Beastmaster's Gloves", 22015, "the quest 'Just Compensation'", "inv_gauntlets_10" }, { "Beastmaster's Pants", 22017, "the quest 'Anthion's Parting Words'", "inv_pants_03" }, { "Beastmaster's Belt", 22010, "the quest 'Just Compensation'", "inv_belt_28" }, { "Beastmaster's Bindings", 22011, "the quest 'An Earnest Proposition'", "inv_bracer_17" }, { "Beastmaster's Boots", 22061, "the quest 'Anthion's Parting Words'", "inv_boots_plate_07" } } },
    { "Rogue", "Darkmantle Armor", { { "Darkmantle Cap", 22005, "the quest 'Saving the Best for Last'", "inv_helmet_41" }, { "Darkmantle Spaulders", 22008, "the quest 'Anthion's Parting Words'", "inv_shoulder_07" }, { "Darkmantle Tunic", 22009, "the quest 'Saving the Best for Last'", "inv_chest_leather_07" }, { "Darkmantle Gloves", 22006, "the quest 'Just Compensation'", "inv_gauntlets_24" }, { "Darkmantle Pants", 22007, "the quest 'Anthion's Parting Words'", "inv_pants_02" }, { "Darkmantle Belt", 22002, "the quest 'Just Compensation'", "inv_belt_03" }, { "Darkmantle Bracers", 22004, "the quest 'An Earnest Proposition'", "inv_bracer_07" }, { "Darkmantle Boots", 22003, "the quest 'Anthion's Parting Words'", "inv_boots_08" } } },
    { "Priest", "Vestments of the Virtuous", { { "Virtuous Crown", 22080, "the quest 'Saving the Best for Last'", "inv_crown_01" }, { "Virtuous Mantle", 22082, "the quest 'Anthion's Parting Words'", "inv_shoulder_02" }, { "Virtuous Robe", 22083, "the quest 'Saving the Best for Last'", "inv_chest_cloth_11" }, { "Virtuous Gloves", 22081, "the quest 'Just Compensation'", "inv_gauntlets_14" }, { "Virtuous Skirt", 22085, "the quest 'Anthion's Parting Words'", "inv_pants_08" }, { "Virtuous Belt", 22078, "the quest 'Just Compensation'", "inv_belt_10" }, { "Virtuous Bracers", 22079, "the quest 'An Earnest Proposition'", "inv_belt_31" }, { "Virtuous Sandals", 22084, "the quest 'Anthion's Parting Words'", "inv_boots_05" } } },
    { "Shaman", "The Five Thunders", { { "Coif of The Five Thunders", 22097, "the quest 'Saving the Best for Last'", "inv_helmet_04" }, { "Pauldrons of The Five Thunders", 22101, "the quest 'Anthion's Parting Words'", "inv_shoulder_29" }, { "Vest of The Five Thunders", 22102, "the quest 'Saving the Best for Last'", "inv_chest_chain_11" }, { "Gauntlets of The Five Thunders", 22099, "the quest 'Just Compensation'", "inv_gauntlets_11" }, { "Kilt of The Five Thunders", 22100, "the quest 'Anthion's Parting Words'", "inv_pants_03" }, { "Cord of The Five Thunders", 22098, "the quest 'Just Compensation'", "inv_belt_16" }, { "Bindings of The Five Thunders", 22095, "the quest 'An Earnest Proposition'", "inv_bracer_02" }, { "Boots of The Five Thunders", 22096, "the quest 'Anthion's Parting Words'", "inv_boots_wolf" } } },
    { "Mage", "Sorcerer's Regalia", { { "Sorcerer's Crown", 22065, "the quest 'Saving the Best for Last'", "inv_crown_02" }, { "Sorcerer's Mantle", 22068, "the quest 'Anthion's Parting Words'", "inv_shoulder_23" }, { "Sorcerer's Robes", 22069, "the quest 'Saving the Best for Last'", "inv_chest_cloth_25" }, { "Sorcerer's Gloves", 22066, "the quest 'Just Compensation'", "inv_gauntlets_17" }, { "Sorcerer's Leggings", 22067, "the quest 'Anthion's Parting Words'", "inv_pants_06" }, { "Sorcerer's Belt", 22062, "the quest 'Just Compensation'", "inv_belt_08" }, { "Sorcerer's Bindings", 22063, "the quest 'An Earnest Proposition'", "inv_jewelry_ring_23" }, { "Sorcerer's Boots", 22064, "the quest 'Anthion's Parting Words'", "inv_boots_02" } } },
    { "Warlock", "Deathmist Raiment", { { "Deathmist Mask", 22074, "the quest 'Saving the Best for Last'", "inv_helmet_29" }, { "Deathmist Mantle", 22073, "the quest 'Anthion's Parting Words'", "inv_misc_bone_taurenskull_01" }, { "Deathmist Robe", 22075, "the quest 'Saving the Best for Last'", "inv_chest_cloth_49" }, { "Deathmist Wraps", 22077, "the quest 'Just Compensation'", "inv_gauntlets_32" }, { "Deathmist Leggings", 22072, "the quest 'Anthion's Parting Words'", "inv_pants_08" }, { "Deathmist Belt", 22070, "the quest 'Just Compensation'", "inv_belt_12" }, { "Deathmist Bracers", 22071, "the quest 'An Earnest Proposition'", "inv_bracer_13" }, { "Deathmist Sandals", 22076, "the quest 'Anthion's Parting Words'", "inv_boots_05" } } },
    { "Druid", "Feralheart Raiment", { { "Feralheart Cowl", 22109, "the quest 'Saving the Best for Last'", "inv_helmet_27" }, { "Feralheart Spaulders", 22112, "the quest 'Anthion's Parting Words'", "inv_shoulder_01" }, { "Feralheart Vest", 22113, "the quest 'Saving the Best for Last'", "inv_chest_plate06" }, { "Feralheart Gloves", 22110, "the quest 'Just Compensation'", "inv_gauntlets_17" }, { "Feralheart Kilt", 22111, "the quest 'Anthion's Parting Words'", "inv_pants_08" }, { "Feralheart Belt", 22106, "the quest 'Just Compensation'", "inv_belt_15" }, { "Feralheart Bracers", 22108, "the quest 'An Earnest Proposition'", "inv_bracer_09" }, { "Feralheart Boots", 22107, "the quest 'Anthion's Parting Words'", "inv_boots_08" } } },
}

-- ------------------------------------------------------------
-- WoW Forever sets. Pieces are { name, item id, icon }; the builders
-- below turn them into the { name, id, source, icon } tuples above.
-- Item IDs, names and icons from Wowhead's Forever item-set pages
-- (2026-10-07). Forever gives some classes several versions of a set
-- (one per role); they look the same, so ForeverSections merges them.
-- ------------------------------------------------------------

-- The raid sets from Forever's first new raids (icons are named for Hyjal
-- Summit). Which boss drops what isn't revealed yet, so no sources.
local FOREVER_RAID = {
    { "Warrior", "Battlegear of Glory", { { "Helm of Glory", 280904, "inv_helm_plate_raidwarriorhyjalc60_d_01" }, { "Shoulders of Glory", 280903, "inv_shoulder_plate_raidwarriorhyjalc60_d_01" }, { "Breastplate of Glory", 280902, "inv_chest_plate_raidwarriorhyjalc60_d_01" }, { "Gauntlets of Glory", 280899, "inv_glove_plate_raidwarriorhyjalc60_d_01" }, { "Legplates of Glory", 280901, "inv_pant_plate_raidwarriorhyjalc60_d_01" }, { "Greaves of Glory", 280900, "inv_boot_plate_raidwarriorhyjalc60_d_01" } } },
    { "Warrior", "Battleplate of Glory", { { "Greathelm of Glory", 280910, "inv_helm_plate_raidwarriorhyjalc60_d_01" }, { "Pauldrons of Glory", 280909, "inv_shoulder_plate_raidwarriorhyjalc60_d_01" }, { "Chestguard of Glory", 280908, "inv_chest_plate_raidwarriorhyjalc60_d_01" }, { "Handguards of Glory", 280905, "inv_glove_plate_raidwarriorhyjalc60_d_01" }, { "Legguards of Glory", 280907, "inv_pant_plate_raidwarriorhyjalc60_d_01" }, { "Sabatons of Glory", 280906, "inv_boot_plate_raidwarriorhyjalc60_d_01" } } },
    { "Paladin", "Justice Armor", { { "Justice Headpiece", 280936, "inv_helm_plate_raidpaladinhyjalc60_d_01" }, { "Justice Epaulets", 280935, "inv_shoulder_plate_raidpaladinhyjalc60_d_01" }, { "Justice Tunic", 280934, "inv_chest_plate_raidpaladinhyjalc60_d_01" }, { "Justice Gloves", 280931, "inv_glove_plate_raidpaladinhyjalc60_d_01" }, { "Justice Legplates", 280933, "inv_pant_plate_raidpaladinhyjalc60_d_01" }, { "Justice Treads", 280932, "inv_boot_plate_raidpaladinhyjalc60_d_01" } } },
    { "Paladin", "Justice Battlegear", { { "Justice Crown", 280930, "inv_helm_plate_raidpaladinhyjalc60_d_01" }, { "Justice Spaulders", 280929, "inv_shoulder_plate_raidpaladinhyjalc60_d_01" }, { "Justice Breastplate", 280928, "inv_chest_plate_raidpaladinhyjalc60_d_01" }, { "Justice Gauntlets", 280925, "inv_glove_plate_raidpaladinhyjalc60_d_01" }, { "Justice Leggings", 280927, "inv_pant_plate_raidpaladinhyjalc60_d_01" }, { "Justice Greaves", 280926, "inv_boot_plate_raidpaladinhyjalc60_d_01" } } },
    { "Paladin", "Justice Battleplate", { { "Justice Greathelm", 280937, "inv_helm_plate_raidpaladinhyjalc60_d_01" }, { "Justice Pauldrons", 280942, "inv_shoulder_plate_raidpaladinhyjalc60_d_01" }, { "Justice Chestguard", 280941, "inv_chest_plate_raidpaladinhyjalc60_d_01" }, { "Justice Handguards", 280938, "inv_glove_plate_raidpaladinhyjalc60_d_01" }, { "Justice Legguards", 280940, "inv_pant_plate_raidpaladinhyjalc60_d_01" }, { "Justice Sabatons", 280939, "inv_boot_plate_raidpaladinhyjalc60_d_01" } } },
    { "Hunter", "Wildstalker Armor", { { "Wildstalker's Helm", 280898, "inv_helm_mail_raidhunterhyjalc60_d_01" }, { "Wildstalker's Spaulders", 280897, "inv_shoulder_l_mail_raidhunterhyjalc60_d_01" }, { "Wildstalker's Breastplate", 280896, "inv_chest_mail_raidhunterhyjalc60_d_01" }, { "Wildstalker's Gauntlets", 280893, "inv_glove_mail_raidhunterhyjalc60_d_01" }, { "Wildstalker's Legguards", 280895, "inv_pant_mail_raidhunterhyjalc60_d_01" }, { "Wildstalker's Greaves", 280894, "inv_boot_mail_raidhunterhyjalc60_d_01" } } },
    { "Rogue", "Grimstitch Armor", { { "Grimstitch Mask", 280877, "inv_helm_leather_raidroguehyjalc60_d_01" }, { "Grimstitch Spaulders", 280876, "inv_shoulder_leather_raidroguehyjalc60_d_01" }, { "Grimstitch Chestpiece", 280879, "inv_robe_leather_raidroguehyjalc60_d_01" }, { "Grimstitch Gloves", 280875, "inv_glove_leather_raidroguehyjalc60_d_01" }, { "Grimstitch Pants", 280872, "inv_pant_leather_raidroguehyjalc60_d_01" }, { "Grimstitch Boots", 280878, "inv_boot_leather_raidroguehyjalc60_d_01" } } },
    { "Priest", "Vestments of Conviction", { { "Halo of Conviction", 280918, "inv_helm_cloth_raidpriesthyjalc60_d_01" }, { "Pauldrons of Conviction", 280917, "inv_shoulder_r_cloth_raidpriesthyjalc60_d_01" }, { "Robes of Conviction", 280912, "inv_robe_cloth_raidpriesthyjalc60_d_01" }, { "Handguards of Conviction", 280913, "inv_glove_cloth_raidpriesthyjalc60_d_01" }, { "Leggings of Conviction", 280915, "inv_pant_cloth_raidpriesthyjalc60_d_01" }, { "Boots of Conviction", 280914, "inv_boot_cloth_raidpriesthyjalc60_d_01" } } },
    { "Priest", "Raiments of Conviction", { { "Crown of Conviction", 280924, "inv_helm_cloth_raidpriesthyjalc60_d_01" }, { "Mantle of Conviction", 280923, "inv_shoulder_r_cloth_raidpriesthyjalc60_d_01" }, { "Garb of Conviction", 280919, "inv_robe_cloth_raidpriesthyjalc60_d_01" }, { "Gloves of Conviction", 280920, "inv_glove_cloth_raidpriesthyjalc60_d_01" }, { "Pants of Conviction", 280922, "inv_pant_cloth_raidpriesthyjalc60_d_01" }, { "Treads of Conviction", 280921, "inv_boot_cloth_raidpriesthyjalc60_d_01" } } },
    { "Shaman", "The Spiritcaller", { { "Spiritcaller Helmet", 280951, "inv_helm_mail_raidshamanhyjalc60_d_01" }, { "Spiritcaller Epaulets", 280944, "inv_shoulder_mail_raidshamanhyjalc60_d_01" }, { "Spiritcaller Breastplate", 280950, "inv_chest_mail_raidshamanhyjalc60_d_01" }, { "Spiritcaller Gauntlets", 280949, "inv_glove_mail_raidshamanhyjalc60_d_01" }, { "Spiritcaller Pants", 280947, "inv_pant_mail_raidshamanhyjalc60_d_01" }, { "Spiritcaller Greaves", 280945, "inv_boot_mail_raidshamanhyjalc60_d_01" } } },
    { "Shaman", "The Spiritcaller's Rage", { { "Spiritcaller Crown", 280957, "inv_helm_mail_raidshamanhyjalc60_d_01" }, { "Spiritcaller Spaulders", 280956, "inv_shoulder_mail_raidshamanhyjalc60_d_01" }, { "Spiritcaller Armor", 280955, "inv_chest_mail_raidshamanhyjalc60_d_01" }, { "Spiritcaller Grips", 280952, "inv_glove_mail_raidshamanhyjalc60_d_01" }, { "Spiritcaller Leggings", 280954, "inv_pant_mail_raidshamanhyjalc60_d_01" }, { "Spiritcaller Treads", 280953, "inv_boot_mail_raidshamanhyjalc60_d_01" } } },
    { "Shaman", "The Spiritcaller's Storm", { { "Spiritcaller Headdress", 280963, "inv_helm_mail_raidshamanhyjalc60_d_01" }, { "Spiritcaller Mantle", 280962, "inv_shoulder_mail_raidshamanhyjalc60_d_01" }, { "Spiritcaller Embrace", 280961, "inv_chest_mail_raidshamanhyjalc60_d_01" }, { "Spiritcaller Gloves", 280958, "inv_glove_mail_raidshamanhyjalc60_d_01" }, { "Spiritcaller Kilt", 280960, "inv_pant_mail_raidshamanhyjalc60_d_01" }, { "Spiritcaller Boots", 280959, "inv_boot_mail_raidshamanhyjalc60_d_01" } } },
    { "Mage", "Manaflare Regalia", { { "Manaflare Crown", 280455, "inv_helm_cloth_raidmagehyjalc60_d_01" }, { "Manaflare Mantle", 280454, "inv_shoulder_cloth_raidmagehyjalc60_d_01" }, { "Manaflare Robes", 280450, "inv_chest_cloth_raidmagehyjalc60_d_01" }, { "Manaflare Gloves", 280451, "inv_glove_cloth_raidmagehyjalc60_d_01" }, { "Manaflare Pants", 280453, "inv_pant_cloth_raidmagehyjalc60_d_01" }, { "Manaflare Boots", 280452, "inv_boot_cloth_raidmagehyjalc60_d_01" } } },
    { "Warlock", "Demonheart Raiment", { { "Demonheart Skullcap", 280887, "inv_helm_cloth_raidwarlockhyjalc60_d_01" }, { "Demonheart Spaulders", 280882, "inv_shoulder_cloth_raidwarlockhyjalc60_d_01" }, { "Demonheart Robes", 280883, "inv_chest_cloth_raidwarlockhyjalc60_d_01" }, { "Demonheart Gloves", 280888, "inv_glove_cloth_raidwarlockhyjalc60_d_01" }, { "Demonheart Leggings", 280886, "inv_pant_cloth_raidwarlockhyjalc60_d_01" }, { "Demonheart Boots", 280889, "inv_boot_cloth_raidwarlockhyjalc60_d_01" } } },
    { "Druid", "Grovekeeper Raiment", { { "Grovekeeper Cover", 280977, "inv_helm_leather_raiddruidhyjalc60_d_01" }, { "Grovekeeper Pauldrons", 280976, "inv_shoulder_leather_raiddruidhyjalc60_d_01" }, { "Grovekeeper Chestguard", 280974, "inv_robe_leather_raiddruidhyjalc60_d_01" }, { "Grovekeeper Handguards", 280965, "inv_glove_leather_raiddruidhyjalc60_d_01" }, { "Grovekeeper Legguards", 280971, "inv_pant_leather_raiddruidhyjalc60_d_01" }, { "Grovekeeper Boots", 280967, "inv_boot_leather_raiddruidhyjalc60_d_01" } } },
}

-- Forever's PvP sets ("Premier ..." pieces). The rank in each piece's name
-- is the PvP rank that unlocks it; PvpSections turns it into the source.
-- A trailing true marks sets new in Forever (Horde Paladins, Alliance
-- Shamans, and the extra role versions for Priests, Druids and Shamans).
local PVP_ALLY_PLATE = {
    { "Warrior", "Field Marshal's Battlegear", { { "Premier Field Marshal's Plate Helm", 272787, "inv_helmet_05" }, { "Premier Marshal's Plate Shoulderguards", 272789, "inv_shoulder_20" }, { "Premier Field Marshal's Plate Armor", 272786, "inv_chest_plate03" }, { "Premier Lieutenant Commander's Plate Gauntlets", 272793, "inv_gauntlets_29" }, { "Premier Marshal's Plate Legguards", 272788, "inv_pants_04" }, { "Premier Knight-Champion's Plate Boots", 272792, "inv_boots_plate_09" } } },
    { "Paladin", "Field Marshal's Aegis", { { "Premier Field Marshal's Luminous Faceguard", 273332, "inv_helmet_05" }, { "Premier Marshal's Luminous Pauldrons", 273334, "inv_shoulder_20" }, { "Premier Field Marshal's Luminous Chestplate", 273331, "inv_chest_plate03" }, { "Premier Lieutenant Commander's Luminous Gloves", 273329, "inv_gauntlets_29" }, { "Premier Marshal's Luminous Legplates", 273333, "inv_pants_04" }, { "Premier Knight-Champion's Luminous Boots", 273330, "inv_boots_plate_09" } } },
    { "Paladin", "Field Marshal's Vindication", { { "Premier Field Marshal's Chevalier Faceguard", 272783, "inv_helmet_05" }, { "Premier Marshal's Chevalier Pauldrons", 272785, "inv_shoulder_20" }, { "Premier Field Marshal's Chevalier Chestplate", 272782, "inv_chest_plate03" }, { "Premier Lieutenant Commander's Chevalier Gloves", 272780, "inv_gauntlets_29" }, { "Premier Marshal's Chevalier Legplates", 272784, "inv_pants_04" }, { "Premier Knight-Champion's Chevalier Boots", 272781, "inv_boots_plate_09" } }, true },
}
local PVP_ALLY_MAIL = {
    { "Hunter", "Field Marshal's Pursuit", { { "Premier Field Marshal's Chainmail Helm", 272774, "inv_helmet_05" }, { "Premier Marshal's Chainmail Spaulders", 272777, "inv_shoulder_10" }, { "Premier Field Marshal's Chainmail Breastplate", 272775, "inv_chest_chain_03" }, { "Premier Lieutenant Commander's Chainmail Grips", 272772, "inv_gauntlets_10" }, { "Premier Marshal's Chainmail Legguards", 272776, "inv_pants_mail_17" }, { "Premier Knight-Champion's Chainmail Boots", 272771, "inv_boots_plate_07" } } },
    { "Shaman", "Field Marshal's Earthshaker", { { "Premier Field Marshal's Flatmail Helm", 274188, "inv_helmet_09" }, { "Premier Marshal's Flatmail Spaulders", 274190, "inv_shoulder_29" }, { "Premier Field Marshal's Flatmail Armor", 274187, "inv_chest_chain_11" }, { "Premier Lieutenant Commander's Flatmail Gauntlets", 274184, "inv_gauntlets_11" }, { "Premier Marshal's Flatmail Leggings", 274189, "inv_pants_mail_15" }, { "Premier Knight-Champion's Flatmail Boots", 274183, "inv_boots_plate_06" } }, true },
    { "Shaman", "Field Marshal's Thunderfist", { { "Premier Field Marshal's Scalemail Helm", 274203, "inv_helmet_09" }, { "Premier Marshal's Scalemail Spaulders", 274205, "inv_shoulder_29" }, { "Premier Field Marshal's Scalemail Armor", 274202, "inv_chest_chain_11" }, { "Premier Lieutenant Commander's Scalemail Gauntlets", 274199, "inv_gauntlets_11" }, { "Premier Marshal's Scalemail Leggings", 274204, "inv_pants_mail_15" }, { "Premier Knight-Champion's Scalemail Boots", 274198, "inv_boots_plate_06" } }, true },
    { "Shaman", "Field Marshal's Wartide", { { "Premier Field Marshal's Linkmail Helm", 274211, "inv_helmet_09" }, { "Premier Marshal's Linkmail Spaulders", 274213, "inv_shoulder_29" }, { "Premier Field Marshal's Linkmail Armor", 274210, "inv_chest_chain_11" }, { "Premier Lieutenant Commander's Linkmail Gauntlets", 274207, "inv_gauntlets_11" }, { "Premier Marshal's Linkmail Leggings", 274212, "inv_pants_mail_15" }, { "Premier Knight-Champion's Linkmail Boots", 274206, "inv_boots_plate_06" } }, true },
}
local PVP_ALLY_LEATHER = {
    { "Rogue", "Field Marshal's Vestments", { { "Premier Field Marshal's Leather Mask", 272764, "inv_helmet_41" }, { "Premier Marshal's Leather Epaulets", 272766, "inv_shoulder_23" }, { "Premier Field Marshal's Leather Chestpiece", 272762, "inv_chest_cloth_07" }, { "Premier Lieutenant Commander's Leather Handgrips", 272763, "inv_gauntlets_21" }, { "Premier Marshal's Leather Leggings", 272765, "inv_pants_06" }, { "Premier Knight-Champion's Leather Footguards", 272755, "inv_boots_08" } } },
    { "Druid", "Field Marshal's Sanctuary", { { "Premier Field Marshal's Beasthide Helmet", 272760, "inv_helmet_41" }, { "Premier Marshal's Beasthide Spaulders", 272758, "inv_shoulder_23" }, { "Premier Field Marshal's Beasthide Breastplate", 272761, "inv_chest_cloth_07" }, { "Premier Lieutenant Commander's Beasthide Gauntlets", 272757, "inv_gauntlets_21" }, { "Premier Marshal's Beasthide Legguards", 272759, "inv_pants_06" }, { "Premier Knight-Champion's Beasthide Boots", 272768, "inv_boots_08" } } },
    { "Druid", "Field Marshal's Refuge", { { "Premier Field Marshal's Dreamhide Helmet", 273402, "inv_helmet_41" }, { "Premier Marshal's Dreamhide Spaulders", 273400, "inv_shoulder_23" }, { "Premier Field Marshal's Dreamhide Breastplate", 273403, "inv_chest_cloth_07" }, { "Premier Lieutenant Commander's Dreamhide Gauntlets", 273399, "inv_gauntlets_21" }, { "Premier Marshal's Dreamhide Legguards", 273401, "inv_pants_06" }, { "Premier Knight-Champion's Dreamhide Boots", 273404, "inv_boots_08" } }, true },
    { "Druid", "Field Marshal's Wildhide", { { "Premier Field Marshal's Lunarhide Helmet", 273394, "inv_helmet_41" }, { "Premier Marshal's Lunarhide Spaulders", 273392, "inv_shoulder_23" }, { "Premier Field Marshal's Lunarhide Breastplate", 273395, "inv_chest_cloth_07" }, { "Premier Lieutenant Commander's Lunarhide Gauntlets", 273391, "inv_gauntlets_21" }, { "Premier Marshal's Lunarhide Legguards", 273393, "inv_pants_06" }, { "Premier Knight-Champion's Lunarhide Boots", 273396, "inv_boots_08" } }, true },
}
local PVP_ALLY_CLOTH = {
    { "Priest", "Field Marshal's Raiment", { { "Premier Field Marshal's Voidcloth Headdress", 272818, "inv_helmet_24" }, { "Premier Marshal's Voidcloth Mantle", 272820, "inv_shoulder_02" }, { "Premier Field Marshal's Voidcloth Vestments", 272821, "inv_chest_cloth_02" }, { "Premier Lieutenant Commander's Voidcloth Gloves", 272824, "inv_gauntlets_14" }, { "Premier Marshal's Voidcloth Pants", 272819, "inv_pants_06" }, { "Premier Knight-Champion's Voidcloth Sandals", 272823, "inv_boots_07" } } },
    { "Priest", "Field Marshal's Investiture", { { "Premier Field Marshal's Mooncloth Headdress", 273421, "inv_helmet_24" }, { "Premier Marshal's Mooncloth Mantle", 273423, "inv_shoulder_02" }, { "Premier Field Marshal's Mooncloth Vestments", 273424, "inv_chest_cloth_02" }, { "Premier Lieutenant Commander's Mooncloth Gloves", 273427, "inv_gauntlets_14" }, { "Premier Marshal's Mooncloth Pants", 273422, "inv_pants_06" }, { "Premier Knight-Champion's Mooncloth Sandals", 273426, "inv_boots_07" } }, true },
    { "Mage", "Field Marshal's Regalia", { { "Premier Field Marshal's Silk Coronet", 272750, "inv_helmet_24" }, { "Premier Marshal's Silk Spaulders", 272753, "inv_shoulder_23" }, { "Premier Field Marshal's Silk Vestments", 272752, "inv_chest_cloth_12" }, { "Premier Lieutenant Commander's Silk Gloves", 272749, "inv_gauntlets_14" }, { "Premier Marshal's Silk Leggings", 272751, "inv_pants_08" }, { "Premier Knight-Champion's Silk Footwraps", 272746, "inv_boots_cloth_03" } } },
    { "Warlock", "Field Marshal's Threads", { { "Premier Field Marshal's Dreadweave Coronal", 272802, "inv_helmet_24" }, { "Premier Marshal's Dreadweave Shoulders", 272804, "inv_shoulder_02" }, { "Premier Field Marshal's Dreadweave Robe", 272805, "inv_chest_cloth_09" }, { "Premier Lieutenant Commander's Dreadweave Gloves", 272808, "inv_gauntlets_14" }, { "Premier Marshal's Dreadweave Leggings", 272803, "inv_pants_cloth_09" }, { "Premier Knight-Champion's Dreadweave Boots", 272807, "inv_boots_07" } } },
}
local PVP_HORDE_PLATE = {
    { "Warrior", "Warlord's Battlegear", { { "Premier Warlord's Mortarplate Headpiece", 272507, "inv_helmet_09" }, { "Premier General's Mortarplate Shoulders", 272509, "inv_shoulder_11" }, { "Premier Warlord's Mortarplate Armor", 272506, "inv_chest_plate16" }, { "Premier Champion's Mortarplate Gauntlets", 272513, "inv_gauntlets_10" }, { "Premier General's Mortarplate Leggings", 272508, "inv_pants_04" }, { "Premier Centurion's Mortarplate Boots", 272510, "inv_boots_plate_04" } } },
    { "Paladin", "Warlord's Aegis", { { "Premier Warlord's Lamellar Faceguard", 274253, "inv_helmet_05" }, { "Premier General's Lamellar Pauldrons", 274255, "inv_shoulder_20" }, { "Premier Warlord's Lamellar Chestplate", 274252, "inv_chest_plate03" }, { "Premier Champion's Lamellar Gloves", 274250, "inv_gauntlets_29" }, { "Premier General's Lamellar Legplates", 274254, "inv_pants_04" }, { "Premier Centurion's Lamellar Boots", 274251, "inv_boots_plate_09" } }, true },
    { "Paladin", "Warlord's Vindication", { { "Premier Warlord's Scaled Faceguard", 274239, "inv_helmet_05" }, { "Premier General's Scaled Pauldrons", 274241, "inv_shoulder_20" }, { "Premier Warlord's Scaled Chestplate", 274238, "inv_chest_plate03" }, { "Premier Champion's Scaled Gloves", 274236, "inv_gauntlets_29" }, { "Premier General's Scaled Legplates", 274240, "inv_pants_04" }, { "Premier Centurion's Scaled Boots", 274237, "inv_boots_plate_09" } }, true },
}
local PVP_HORDE_MAIL = {
    { "Hunter", "Warlord's Pursuit", { { "Premier Warlord's Chain Helmet", 272531, "inv_helmet_09" }, { "Premier General's Chain Shoulders", 272533, "inv_shoulder_29" }, { "Premier Warlord's Chain Chestpiece", 272530, "inv_chest_chain_11" }, { "Premier Champion's Chain Gloves", 272536, "inv_gauntlets_11" }, { "Premier General's Chain Legguards", 272532, "inv_pants_mail_16" }, { "Premier Centurion's Chain Sabatons", 272534, "inv_boots_plate_06" } } },
    { "Shaman", "Warlord's Earthshaker", { { "Premier Warlord's Linked Helm", 272543, "inv_helmet_09" }, { "Premier General's Linked Spaulders", 272545, "inv_shoulder_29" }, { "Premier Warlord's Linked Armor", 272542, "inv_chest_chain_11" }, { "Premier Champion's Linked Gauntlets", 272539, "inv_gauntlets_11" }, { "Premier General's Linked Leggings", 272544, "inv_pants_mail_15" }, { "Premier Centurion's Linked Boots", 272538, "inv_boots_plate_06" } } },
    { "Shaman", "Warlord's Thunderfist", { { "Premier Warlord's Mail Helm", 273341, "inv_helmet_09" }, { "Premier General's Mail Spaulders", 273343, "inv_shoulder_29" }, { "Premier Warlord's Mail Armor", 273340, "inv_chest_chain_11" }, { "Premier Champion's Mail Gauntlets", 273337, "inv_gauntlets_11" }, { "Premier General's Mail Leggings", 273342, "inv_pants_mail_15" }, { "Premier Centurion's Mail Boots", 273336, "inv_boots_plate_06" } }, true },
    { "Shaman", "Warlord's Wartide", { { "Premier Warlord's Ringmail Helm", 273349, "inv_helmet_09" }, { "Premier General's Ringmail Spaulders", 273351, "inv_shoulder_29" }, { "Premier Warlord's Ringmail Armor", 273348, "inv_chest_chain_11" }, { "Premier Champion's Ringmail Gauntlets", 273345, "inv_gauntlets_11" }, { "Premier General's Ringmail Leggings", 273350, "inv_pants_mail_15" }, { "Premier Centurion's Ringmail Boots", 273344, "inv_boots_plate_06" } }, true },
}
local PVP_HORDE_LEATHER = {
    { "Rogue", "Warlord's Vestments", { { "Premier Warlord's Shadowhide Helm", 272526, "inv_helmet_09" }, { "Premier General's Shadowhide Spaulders", 272527, "inv_shoulder_07" }, { "Premier Warlord's Shadowhide Breastplate", 272528, "inv_chest_chain_16" }, { "Premier Champion's Shadowhide Mitts", 272525, "inv_gauntlets_25" }, { "Premier General's Shadowhide Legguards", 272529, "inv_pants_06" }, { "Premier Centurion's Shadowhide Treads", 272523, "inv_boots_08" } } },
    { "Druid", "Warlord's Sanctuary", { { "Premier Warlord's Dragonhide Helmet", 272515, "inv_helmet_09" }, { "Premier General's Dragonhide Epaulets", 272516, "inv_shoulder_07" }, { "Premier Warlord's Dragonhide Hauberk", 272514, "inv_chest_chain_16" }, { "Premier Champion's Dragonhide Gloves", 272520, "inv_gauntlets_25" }, { "Premier General's Dragonhide Leggings", 272517, "inv_pants_06" }, { "Premier Centurion's Dragonhide Boots", 272519, "inv_boots_08" } } },
    { "Druid", "Warlord's Refuge", { { "Premier Warlord's Kodohide Helmet", 273414, "inv_helmet_09" }, { "Premier General's Kodohide Epaulets", 273415, "inv_shoulder_07" }, { "Premier Warlord's Kodohide Hauberk", 273413, "inv_chest_chain_16" }, { "Premier Champion's Kodohide Gloves", 273419, "inv_gauntlets_25" }, { "Premier General's Kodohide Leggings", 273416, "inv_pants_06" }, { "Premier Centurion's Kodohide Boots", 273418, "inv_boots_08" } }, true },
    { "Druid", "Warlord's Wildhide", { { "Premier Warlord's Wyrmhide Helmet", 273406, "inv_helmet_09" }, { "Premier General's Wyrmhide Epaulets", 273407, "inv_shoulder_07" }, { "Premier Warlord's Wyrmhide Hauberk", 273405, "inv_chest_chain_16" }, { "Premier Champion's Wyrmhide Gloves", 273411, "inv_gauntlets_25" }, { "Premier General's Wyrmhide Leggings", 273408, "inv_pants_06" }, { "Premier Centurion's Wyrmhide Boots", 273410, "inv_boots_08" } }, true },
}
local PVP_HORDE_CLOTH = {
    { "Priest", "Warlord's Raiment", { { "Premier Warlord's Satin Cowl", 272575, "inv_helmet_08" }, { "Premier General's Satin Mantle", 272574, "inv_shoulder_19" }, { "Premier Warlord's Satin Robes", 272576, "inv_chest_leather_01" }, { "Premier Champion's Satin Gloves", 272572, "inv_gauntlets_27" }, { "Premier General's Satin Leggings", 272577, "inv_pants_07" }, { "Premier Centurion's Satin Boots", 272570, "inv_boots_05" } } },
    { "Priest", "Warlord's Investiture", { { "Premier Warlord's Silken Cowl", 273434, "inv_helmet_08" }, { "Premier General's Silken Mantle", 273433, "inv_shoulder_19" }, { "Premier Warlord's Silken Robes", 273435, "inv_chest_leather_01" }, { "Premier Champion's Silken Gloves", 273431, "inv_gauntlets_27" }, { "Premier General's Silken Leggings", 273436, "inv_pants_07" }, { "Premier Centurion's Silken Boots", 273429, "inv_boots_05" } }, true },
    { "Mage", "Warlord's Regalia", { { "Premier Warlord's Magus Cowl", 272498, "inv_helmet_08" }, { "Premier General's Magus Amice", 272501, "inv_shoulder_19" }, { "Premier Warlord's Magus Raiment", 272500, "inv_chest_leather_01" }, { "Premier Champion's Magus Handguards", 272505, "inv_gauntlets_19" }, { "Premier General's Magus Trousers", 272499, "inv_pants_07" }, { "Premier Centurion's Magus Boots", 272504, "inv_boots_05" } } },
    { "Warlock", "Warlord's Threads", { { "Premier Warlord's Felweave Hood", 272559, "inv_helmet_08" }, { "Premier General's Felweave Mantle", 272558, "inv_shoulder_19" }, { "Premier Warlord's Felweave Robe", 272560, "inv_chest_leather_01" }, { "Premier Champion's Felweave Gloves", 272556, "inv_gauntlets_19" }, { "Premier General's Felweave Pants", 272561, "inv_pants_07" }, { "Premier Centurion's Felweave Boots", 272554, "inv_boots_05" } } },
}

-- { name, id, icon } pieces -> BuildSetSections tuples. With rank = true,
-- the source is the PvP rank named in the piece ("Premier Marshal's ...").
local PVP_RANKS = {
    { "Field Marshal's", "PvP rank 13 (Field Marshal)" }, { "Marshal's", "PvP rank 12 (Marshal)" },
    { "Lieutenant Commander's", "PvP rank 10 (Lieutenant Commander)" }, { "Knight%-Champion's", "PvP rank 9 (Knight-Champion)" },
    { "Warlord's", "PvP rank 13 (Warlord)" }, { "General's", "PvP rank 12 (General)" },
    { "Champion's", "PvP rank 10 (Champion)" }, { "Centurion's", "PvP rank 9 (Centurion)" },
}
-- A class's versions of a set look the same (only the stats differ), so
-- they become ONE part (Karl, 2026-10-07): named after the class's first
-- version, and each piece ticks from that slot's piece in ANY version
-- (pieces are listed in the same slot order in every version). The part
-- is NEW only when every version is new in Forever.
local function ForeverSections(list, rank)
    local out, byClass = {}, {}
    for _, set in ipairs(list) do
        local class = set[1]
        local merged = byClass[class]
        if not merged then
            merged = { class, set[2], {}, set[4] }
            byClass[class] = merged
            table.insert(out, merged)
        elseif not set[4] then
            merged[4] = nil
        end
        for i, p in ipairs(set[3]) do
            local piece = merged[3][i]
            if not piece then
                local source
                if rank then
                    -- the rank right after "Premier " (Field Marshal's before Marshal's)
                    local after = p[1]:gsub("^Premier ", "")
                    for _, r in ipairs(PVP_RANKS) do
                        if after:find("^" .. r[1]) then source = r[2] break end
                    end
                end
                piece = { p[1], {}, source, p[3], {} }
                merged[3][i] = piece
            end
            table.insert(piece[2], p[2])
            table.insert(piece[5], p[1])
        end
    end
    local sections = BuildSetSections(out)
    -- every version's item ID and name counts for the piece
    for si, set in ipairs(out) do
        for pi, p in ipairs(set[3]) do
            sections[si].pieces[pi].auto = { item = p[2], owned = p[5] }
        end
    end
    return sections
end

-- The eight PvP set goals: faction x armor type, each class's sets as parts.
local PVP_SET_GOALS = {
    { "ally", "Alliance", "Field Marshal's", "Plate", "Warriors and Paladins", PVP_ALLY_PLATE, "inv_helmet_05" },
    { "ally", "Alliance", "Field Marshal's", "Mail", "Hunters and Shamans", PVP_ALLY_MAIL, "inv_helmet_09" },
    { "ally", "Alliance", "Field Marshal's", "Leather", "Rogues and Druids", PVP_ALLY_LEATHER, "inv_helmet_41" },
    { "ally", "Alliance", "Field Marshal's", "Cloth", "Priests, Mages and Warlocks", PVP_ALLY_CLOTH, "inv_helmet_24" },
    { "horde", "Horde", "Warlord's", "Plate", "Warriors and Paladins", PVP_HORDE_PLATE, "inv_helmet_09" },
    { "horde", "Horde", "Warlord's", "Mail", "Hunters and Shamans", PVP_HORDE_MAIL, "inv_helmet_09" },
    { "horde", "Horde", "Warlord's", "Leather", "Rogues and Druids", PVP_HORDE_LEATHER, "inv_helmet_09" },
    { "horde", "Horde", "Warlord's", "Cloth", "Priests, Mages and Warlocks", PVP_HORDE_CLOTH, "inv_helmet_08" },
}

local sets = {
    {
        id = "set_tier1", library = true, group = true,
        itemQuality = 4, -- piece names' color when the game doesn't know the item
        -- On Wowhead Forever the set exists but its pieces are hidden ("Item
        -- #16846 doesn't exist"): not revealed yet, not removed (2026-10-07;
        -- an earlier "removed" call misread that message)
        icon = "inv_helmet_09",
        name = "Tier 1 Set Appearances",
        short = "Tier 1 Sets",
        category = "Item Set", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "The Molten Core sets. Bosses drop most pieces; trash drops belts and bracers. Pick the classes you want in the Library; owned pieces complete automatically.",
        sections = BuildSetSections(TIER1),
    },
    {
        id = "set_tier2", library = true, group = true,
        itemQuality = 4, -- piece names' color when the game doesn't know the item
        -- On Wowhead Forever the set exists but its pieces are hidden ("Item
        -- #16846 doesn't exist"): not revealed yet, not removed (2026-10-07;
        -- an earlier "removed" call misread that message)
        icon = "inv_helmet_71",
        name = "Tier 2 Set Appearances",
        short = "Tier 2 Sets",
        category = "Item Set", difficulty = "Very Hard",
        timeEstimate = "3+ Months",
        note = "Helms come from Onyxia, legs from Ragnaros, and the rest from Blackwing Lair. Pick the classes you want in the Library; owned pieces complete automatically.",
        sections = BuildSetSections(TIER2),
    },
    {
        -- Forever 2026-12-09: confirmed, 69 of 72 class pieces seen dropping from the named bosses on forever.warcraftdb.com; the other three are on the right boss's loot table.
        id = "set_dungeon1", library = true, forever = "confirmed", group = true,
        itemQuality = 3, -- piece names' color when the game doesn't know the item
        icon = "inv_helmet_02",
        name = "Dungeon Set 1 (Tier 0)",
        short = "Dungeon Set 1",
        category = "Item Set", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "The blue level-60 dungeon sets from Scholomance, Stratholme and Blackrock Spire. Pick the classes you want in the Library; owned pieces complete automatically.",
        sections = BuildSetSections(DUNGEON1),
        tips = {
            "Darkmaster Gandling (Scholomance) drops helms, General Drakkisath (Upper Blackrock Spire) chests, and Baron Rivendare (Stratholme) legs for every class.",
            "Most belts and bracers drop from trash in these dungeons.",
        },
    },
    {
        -- Forever 2026-12-09: listed, the upgrade quests and every piece are in Forever's data; nobody has reported finishing them.
        id = "set_dungeon2", library = true, forever = "listed", group = true,
        itemQuality = 3, -- piece names' color when the game doesn't know the item
        icon = "inv_helmet_08",
        name = "Dungeon Set 2 (Tier 0.5)",
        short = "Dungeon Set 2",
        category = "Item Set", difficulty = "Very Hard",
        timeEstimate = "1-2 Months",
        note = "Upgrade Dungeon Set 1 pieces through quests requiring materials and gold. Start 'An Earnest Proposition' with Deliana in Ironforge (Alliance) or Mokvar in Orgrimmar (Horde). Pick the classes you want in the Library; owned pieces complete automatically.",
        sections = BuildSetSections(DUNGEON2),
        tips = {
            "The chain starts with 'An Earnest Proposition' (bracers), then 'Just Compensation' (belt and gloves), 'Anthion's Parting Words' (shoulders, legs, boots) and 'Saving the Best for Last' (helm and chest).",
            "Keep your Dungeon Set 1 pieces. Each upgrade needs its matching piece.",
        },
    },
    {
        -- Updated in Warcraft Forever: same pieces, new set bonuses (Wowhead
        -- Forever, item-set=162, 2026-10-06) and the druid serpent form.
        id = "set_viper", library = true, forever = "updated",
        icon = "inv_shirt_16",
        name = "Embrace of the Viper",
        short = "Viper Set",
        category = "Item Set", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "A five-piece leather set from Wailing Caverns.",
        foreverNote = "New Forever set bonus: transform into a snake.",
        steps = {
            { text = "Loot Armor of the Fang from Lord Pythas in Wailing Caverns.", icon = "inv_shirt_16", auto = { item = 6473, owned = { "Armor of the Fang" } } },
            { text = "Loot Leggings of the Fang from Lord Cobrahn in Wailing Caverns.", icon = "inv_pants_11", auto = { item = 10410, owned = { "Leggings of the Fang" } } },
            { text = "Loot Footpads of the Fang from Lord Serpentis in Wailing Caverns.", icon = "inv_boots_04", auto = { item = 10411, owned = { "Footpads of the Fang" } } },
            { text = "Loot Belt of the Fang from Lady Anacondra in Wailing Caverns.", icon = "inv_belt_30", auto = { item = 10412, owned = { "Belt of the Fang" } } },
            { text = "Loot Gloves of the Fang from Druids of the Fang in Wailing Caverns.", icon = "inv_gauntlets_18", auto = { item = 10413, owned = { "Gloves of the Fang" } } },
        },
    },
    {
        -- Wowhead Classic item-set 163 (Chain of the Scarlet Crusade), checked 2026-10-26: six mail pieces,
        -- levels 30 to 38, set bonuses +10 armor (2), +1 defense (3), +5 Shadow resistance (4), +15 attack power
        -- against Undead (5), +1% hit (6). Sources from warcraftdb: Chestpiece 0.5% from Scarlet Champions,
        -- Belt 2% from Scarlet Defenders and Myrmidons, Leggings 15% from Herod or Scarlet Commander Mograine,
        -- Gauntlets 2% from Scarlet Centurions, Boots a rare drop from about 40 Scarlet Monastery creatures,
        -- Wristguards 2% from Scarlet Guardsmen and Protectors. Herod's Shoulder (7718) and Raging Berserker's
        -- Helm (7719) are not in the set; both are Bind on Pickup mail from Herod, listed in tips only because
        -- steps cannot be optional.
        -- Forever 2026-12-09: confirmed, forever.warcraftdb.com loot shows five of the six pieces from the named Scarlet Monastery creatures; the Boots are not reported yet.
        id = "set_scarlet_crusade", library = true, forever = "confirmed", itemQuality = 3, instance = { 189, "Scarlet Monastery" },
        icon = "inv_chest_chain_07",
        name = "Chain of the Scarlet Crusade",
        short = "Scarlet Crusade",
        category = "Item Set", difficulty = "Hard",
        timeEstimate = "Weeks",
        note = "A six-piece mail set from the Scarlet Monastery. Herod's Shoulder and Raging Berserker's Helm are optional extras.",
        steps = {
            { text = "Loot Scarlet Chestpiece from a Scarlet Champion in the Scarlet Monastery.", icon = "inv_chest_chain_07", auto = { item = 10328, owned = { "Scarlet Chestpiece" } } },
            { text = "Loot Scarlet Belt from a Scarlet Defender or Scarlet Myrmidon in the Scarlet Monastery.", icon = "inv_belt_06", auto = { item = 10329, owned = { "Scarlet Belt" } } },
            { text = "Loot Scarlet Leggings from Herod or Scarlet Commander Mograine in the Scarlet Monastery.", icon = "inv_pants_03", auto = { item = 10330, owned = { "Scarlet Leggings" } } },
            { text = "Loot Scarlet Gauntlets from a Scarlet Centurion in the Scarlet Monastery.", icon = "inv_gauntlets_19", auto = { item = 10331, owned = { "Scarlet Gauntlets" } } },
            { text = "Loot Scarlet Boots, a rare drop from creatures in the Scarlet Monastery.", icon = "inv_boots_02", auto = { item = 10332, owned = { "Scarlet Boots" } } },
            { text = "Loot Scarlet Wristguards from a Scarlet Guardsman or Scarlet Protector in the Scarlet Monastery.", icon = "inv_bracer_03", auto = { item = 10333, owned = { "Scarlet Wristguards" } } },
        },
        tips = {
            "Optional: {item:7718:Herod's Shoulder} and {item:7719:Raging Berserker's Helm} drop from Herod in the Armory wing. They are not part of the set but match it, and both bind when picked up.",
            "The pieces need levels 30 to 38. Warriors and Paladins can wear mail at once; Hunters and Shamans wear it from level 40.",
            "Drop chances are low: about 0.5% for the chestpiece, 2% for the belt, gauntlets and wristguards, and 15% for the leggings.",
        },
    },
    {
        -- New in WoW Forever (Karl, 2026-10-07): the class sets of the first
        -- new raids, early in raiding (around Onyxia). Don't mention the item
        -- level Wowhead shows; max level is 60.
        id = "set_forever_raid", library = true, group = true, forever = "new",
        itemQuality = 4,
        icon = "inv_helm_plate_raidwarriorhyjalc60_d_01",
        name = "Forever Raid Set Appearances",
        short = "Forever Raid Sets",
        category = "Item Set", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "New class sets from Hyjal Summit and the Barrow Deeps, opening December 9, 2026. Pick the sets you want in the Library; owned pieces complete automatically.",
        foreverNote = "Drop sources are unknown.",
        sections = ForeverSections(FOREVER_RAID),
    },
    {
        -- Wowhead Forever item-set 2131 and item pages 284715/284716, 2026-10-14.
        id = "set_partners_in_crime", library = true, forever = "new", needs = "forever",
        icon = "inv_jewelry_ring_54",
        name = "Partners in Crime", short = "Partners in Crime",
        category = "Item Set", difficulty = "Hard",
        timeEstimate = "Weeks",
        note = "Collect both rings. Owned pieces complete automatically.",
        foreverNote = "A new two-ring set that grants Strength and a chance to become Angry on melee swings.",
        steps = {
            { text = "Loot First Mate Band from Mr. Smite in the Deadmines.", icon = "inv_jewelry_ring_01",
              auto = { item = 284715, owned = { "First Mate Band" } } },
            { text = "Collect Band of the Better Half  |cff888888Source unknown|r", icon = "inv_jewelry_ring_54",
              auto = { item = 284716, owned = { "Band of the Better Half" } } },
        },
        tips = {
            "{item:284715:First Mate Band} needs level 17 and {item:284716:Band of the Better Half} needs level 60. Both bind on pickup.",
            "Equip both rings for the set bonus.",
            "{item:284715:First Mate Band} is a rare drop. Expect repeat Deadmines runs.",
        },
    },
    {
        -- Wowhead Forever item-set 2134 and all five item pages, 2026-10-09.
        -- Mantle and Robes have drop sources; the Sandals since 2026-11-11. Leggings and Wraps still unknown.
        id = "set_violet_sorcerer", library = true, forever = "new", needs = "forever",
        itemQuality = 3,
        icon = "inv_chest_cloth_25",
        name = "Violet Sorcerer's Vestments",
        short = "Violet Sorcerer's",
        category = "Item Set", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "New five-piece cloth set in Forever. Owned pieces complete automatically.",
        foreverNote = "A new five-piece set that grants mana regeneration and a chance to summon an Arcane elemental.",
        steps = {
            { text = "Loot Violet Sorcerer's Mantle from Shade of the Archmage in the City of Dalaran.", icon = "inv_shoulder_02",
              auto = { item = 273051, owned = { "Violet Sorcerer's Mantle" } } },
            { text = "Loot Violet Sorcerer's Robes from Arcanic Enigma in the City of Dalaran.", icon = "inv_chest_cloth_25",
              auto = { item = 273044, owned = { "Violet Sorcerer's Robes" } } },
            { text = "Collect Violet Sorcerer's Leggings  |cff888888Source unknown|r", icon = "inv_pants_06",
              auto = { item = 286988, owned = { "Violet Sorcerer's Leggings" } } },
            -- forever.warcraftdb.com, 2026-12-09: Sandals seen from Fallen Mage (NPC 255066), 1 of 30 kills; its zone is not listed.
            { text = "Loot Violet Sorcerer's Sandals from a Fallen Mage.", icon = "inv_boots_05",
              auto = { item = 286987, owned = { "Violet Sorcerer's Sandals" } } },
            { text = "Collect Violet Sorcerer's Wraps  |cff888888Source unknown|r", icon = "inv_gauntlets_06",
              auto = { item = 286989, owned = { "Violet Sorcerer's Wraps" } } },
        },
        tips = {
            "{item:273051:Violet Sorcerer's Mantle} and {item:273044:Violet Sorcerer's Robes} bind on pickup. The other three pieces are tradable until equipped.",
            "Players have seen {item:286987:Violet Sorcerer's Sandals} drop from a Fallen Mage about 1 time in 30. Where Fallen Mages are is Unconfirmed.",
            "Full set requires level 30. No class restriction listed.",
        },
    },
    {
        -- Rotmender's Raiment: client ItemSet 2133 (slots from forever-Item.csv); names and levels from
        -- forever.warcraftdb.com; drops, chances and icons from foreverchanges.pro and maxdps.com, 2026-11-08.
        -- Those two disagree on the trash drops: "any enemy" against one named creature per piece.
        id = "set_rotmenders_raiment", library = true, forever = "new", needs = "forever",
        itemQuality = 3,
        icon = "inv_shirt_04",
        name = "Rotmender's Raiment",
        short = "Rotmender's",
        category = "Item Set", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "New five-piece cloth leveling set from Ruins of Lordaeron, a level 15 to 20 dungeon. Owned pieces complete automatically.",
        foreverNote = "A new five-piece leveling set for healers, with a healing-over-time proc at five pieces.",
        steps = {
            { text = "Loot {item:286978:Rotmender's Garb} from enemies in Ruins of Lordaeron.", icon = "inv_shirt_04",
              auto = { item = 286978, owned = { "Rotmender's Garb" } } },
            { text = "Loot {item:286980:Rotmender's Sash} from enemies in Ruins of Lordaeron.", icon = "inv_belt_11",
              auto = { item = 286980, owned = { "Rotmender's Sash" } } },
            { text = "Loot {item:271207:Rotmender's Leggings} from The Abandoned in Ruins of Lordaeron.", icon = "inv_pants_cloth_05",
              auto = { item = 271207, owned = { "Rotmender's Leggings" } } },
            { text = "Loot {item:271214:Rotmender's Treads} from Rath'mael in Ruins of Lordaeron.", icon = "inv_boots_05",
              auto = { item = 271214, owned = { "Rotmender's Treads" } } },
            { text = "Loot {item:286979:Rotmender's Gloves} from enemies in Ruins of Lordaeron.", icon = "inv_gauntlets_22",
              auto = { item = 286979, owned = { "Rotmender's Gloves" } } },
        },
        tips = {
            "The entrance is in the ruined capital of Lordaeron in Tirisfal Glades.",
            "The Abandoned drops {item:271207:Rotmender's Leggings} about 37% of the time and Rath'mael drops {item:271214:Rotmender's Treads} about 30%. Both bind on pickup.",
            "{item:286978:Rotmender's Garb}, {item:286980:Rotmender's Sash} and {item:286979:Rotmender's Gloves} are tradable until equipped, so check the Auction House.",
            -- forever.warcraftdb.com loot samples, 2026-11-11, Sash added 2026-12-09 (small: 2 to 78 kills each).
            "Players have seen {item:286978:Rotmender's Garb} drop from Ghostly Citizens, Plague Ghouls, Skeletons and Skeletal Soldiers, {item:286979:Rotmender's Gloves} from Ragged Ghouls, and {item:286980:Rotmender's Sash} from a Stone Watcher and a Ghoul. Expect repeat runs.",
            "Full set requires level 19. No class restriction listed.",
        },
    },
    {
        -- Krol'dok Battlegear: client ItemSet 2135; names and levels from forever.warcraftdb.com; binding from
        -- foreverchanges.pro; icons from maxdps.com; drops and entrance from the conquestcapped.com Krol'dok
        -- Stronghold guide, 2026-11-08 (Chest "seen dropping" from Nar'gurk; the other four only "probable" trash).
        -- forever.warcraftdb.com loot, 2026-12-09, disagrees: Nar'gurk drops the Helmet (3 of 10 kills, also on his
        -- loot table); the Chest and Legplates have no reported drop; Pauldrons and Gauntlets come from trash.
        id = "set_kroldok_battlegear", library = true, forever = "new", needs = "forever",
        itemQuality = 3,
        icon = "inv_chest_plate01",
        name = "Krol'dok Battlegear",
        short = "Krol'dok",
        category = "Item Set", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "New five-piece plate tank set from Krol'dok Stronghold, a level 40 to 45 dungeon. Owned pieces complete automatically.",
        foreverNote = "A new five-piece tank set that can heal you on a block and builds Stamina as you take damage.",
        steps = {
            { text = "Loot {item:275006:Krol'dok Warplate Helmet} from Nar'gurk in Krol'dok Stronghold.", icon = "inv_helmet_20",
              auto = { item = 275006, owned = { "Krol'dok Warplate Helmet" } } },
            { text = "Loot {item:287014:Krol'dok Warplate Pauldrons} from enemies in Krol'dok Stronghold.", icon = "inv_shoulder_22",
              auto = { item = 287014, owned = { "Krol'dok Warplate Pauldrons" } } },
            { text = "Collect {item:275005:Krol'dok Warplate Chest}  |cff888888Source unknown|r", icon = "inv_chest_plate01",
              auto = { item = 275005, owned = { "Krol'dok Warplate Chest" } } },
            { text = "Loot {item:287013:Krol'dok Warplate Legplates} from enemies in Krol'dok Stronghold.", icon = "inv_pants_04",
              auto = { item = 287013, owned = { "Krol'dok Warplate Legplates" } } },
            { text = "Loot {item:287012:Krol'dok Warplate Gauntlets} from enemies in Krol'dok Stronghold.", icon = "inv_gauntlets_22",
              auto = { item = 287012, owned = { "Krol'dok Warplate Gauntlets" } } },
        },
        tips = {
            "The entrance is a small cave near the fortress gates in the Riverglades, around 37.5, 37.2. The gates themselves stay closed.",
            "{item:275006:Krol'dok Warplate Helmet} and {item:275005:Krol'dok Warplate Chest} bind on pickup. {item:287014:Krol'dok Warplate Pauldrons}, {item:287013:Krol'dok Warplate Legplates} and {item:287012:Krol'dok Warplate Gauntlets} are tradable until equipped, so check the Auction House.",
            "Players have seen {item:275006:Krol'dok Warplate Helmet} drop from Nar'gurk, {item:287014:Krol'dok Warplate Pauldrons} from Twilight Peons, Krol'dok Brutes and Twilight Grunts, and {item:287012:Krol'dok Warplate Gauntlets} from Shadowhide Bullies and Twilight Grunts. Where {item:275005:Krol'dok Warplate Chest} and {item:287013:Krol'dok Warplate Legplates} drop is Unconfirmed.",
            "Full set requires level 41. No class restriction listed.",
        },
    },
    {
        -- Defias Enforcer's Garb: client ItemSet 2136; names and levels from forever.warcraftdb.com; binding from
        -- foreverchanges.pro; icons from maxdps.com; drops and entrance from the conquestcapped.com Alcaz Prison
        -- guide, 2026-11-08 (Shoulderpads and Prowlers "seen dropping"; Mask and Chest "probable" trash; Legguards
        -- not known). Other sites still guess the Deadmines from the name. forever.warcraftdb.com loot, 2026-12-09:
        -- Legguards from Blazeroar (2 of 8 kills, also on his loot table); Chest from Defias Bounty Hunters and
        -- Alcaz Jailers; Mask and Prowlers have no reported drop.
        id = "set_defias_enforcer", library = true, forever = "new", needs = "forever",
        itemQuality = 3,
        icon = "inv_chest_leather_08",
        name = "Defias Enforcer's Garb",
        short = "Defias Enforcer's",
        category = "Item Set", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "New five-piece leather set from Alcaz Prison, a level 48 to 53 dungeon. Owned pieces complete automatically.",
        foreverNote = "A new five-piece melee set with a critical strike proc that doubles in swamps.",
        steps = {
            { text = "Loot {item:287019:Defias Enforcer's Mask} from enemies in Alcaz Prison.", icon = "inv_misc_bandana_03",
              auto = { item = 287019, owned = { "Defias Enforcer's Mask" } } },
            { text = "Loot {item:276741:Defias Enforcer's Shoulderpads} from The Questioner in Alcaz Prison.", icon = "inv_shoulder_08",
              auto = { item = 276741, owned = { "Defias Enforcer's Shoulderpads" } } },
            { text = "Loot {item:287020:Defias Enforcer's Chest} from enemies in Alcaz Prison.", icon = "inv_chest_leather_08",
              auto = { item = 287020, owned = { "Defias Enforcer's Chest" } } },
            { text = "Loot {item:276746:Defias Enforcer's Legguards} from Blazeroar in Alcaz Prison.", icon = "inv_pants_06",
              auto = { item = 276746, owned = { "Defias Enforcer's Legguards" } } },
            { text = "Loot {item:287021:Defias Enforcer's Prowlers} from enemies in Alcaz Prison.", icon = "inv_boots_05",
              auto = { item = 287021, owned = { "Defias Enforcer's Prowlers" } } },
        },
        tips = {
            "The entrance is in the basement of the old tower on Alcaz Island, off the coast of Dustwallow Marsh, around 75.3, 14.1.",
            "{item:276741:Defias Enforcer's Shoulderpads} and {item:276746:Defias Enforcer's Legguards} bind on pickup. {item:287019:Defias Enforcer's Mask}, {item:287020:Defias Enforcer's Chest} and {item:287021:Defias Enforcer's Prowlers} are tradable until equipped, so check the Auction House.",
            "Players have seen {item:287020:Defias Enforcer's Chest} drop from Defias Bounty Hunters and Alcaz Jailers. Where {item:287019:Defias Enforcer's Mask} drops is Unconfirmed.",
            "Full set requires level 50. No class restriction listed.",
        },
    },
    {
        -- Stormcloth Regalia: client ItemSet 1972 (new in Forever; the items are Classic's). Recipes, reagents and
        -- Forever's own patterns (254681 to 254686) from the client tables; skill 185 (Pants) and 205 (Boots) from
        -- foreverchanges.pro, the rest by the same 45-point offset from each recipe's top rank. Pattern sources
        -- are not recorded anywhere yet, 2026-11-08.
        id = "set_stormcloth_regalia", library = true, forever = "new", needs = "forever",
        itemQuality = 2,
        icon = "inv_chest_cloth_08",
        name = "Stormcloth Regalia",
        short = "Stormcloth",
        category = "Item Set", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "A six-piece cloth set made with Tailoring. Owned pieces complete automatically.",
        foreverNote = "These Tailoring patterns never reached players in the original game. In Forever the six pieces form a healing set.",
        steps = {
            { text = "Craft {item:10010:Stormcloth Pants} with Tailoring, or buy them.", icon = "inv_pants_13",
              auto = { item = 10010, owned = { "Stormcloth Pants" } } },
            { text = "Craft {item:10011:Stormcloth Gloves} with Tailoring, or buy them.", icon = "inv_gauntlets_17",
              auto = { item = 10011, owned = { "Stormcloth Gloves" } } },
            { text = "Craft {item:10020:Stormcloth Vest} with Tailoring, or buy it.", icon = "inv_chest_cloth_08",
              auto = { item = 10020, owned = { "Stormcloth Vest" } } },
            { text = "Craft {item:10032:Stormcloth Headband} with Tailoring, or buy it.", icon = "inv_helmet_30",
              auto = { item = 10032, owned = { "Stormcloth Headband" } } },
            { text = "Craft {item:10038:Stormcloth Shoulders} with Tailoring, or buy them.", icon = "inv_shoulder_25",
              auto = { item = 10038, owned = { "Stormcloth Shoulders" } } },
            { text = "Craft {item:10039:Stormcloth Boots} with Tailoring, or buy them.", icon = "inv_boots_05",
              auto = { item = 10039, owned = { "Stormcloth Boots" } } },
        },
        tips = {
            "Each piece needs its own pattern, starting with {item:254681:Pattern: Stormcloth Pants}, and Tailoring 185 to 205.",
            -- forever.warcraftdb.com, 2026-11-11: quest 92814 (choice reward) and vendor Gorhak (NPC 253139, 60 x item 254432).
            "{item:254682:Pattern: Stormcloth Gloves} is a reward choice from 'I Need a Tailor' in Desolace, or costs 60 {item:254432:Carved Centaur Totem} from Gorhak, the Magram Clan Quartermaster in Desolace. The other five patterns: Source unknown.",
            "All six pieces take 27 {item:4339:Bolt of Mageweave}, 23 {item:7079:Globe of Water}, 14 {item:8343:Heavy Silken Thread} and 2 {item:4304:Thick Leather}.",
            "The pieces are tradable until equipped, so you can buy them without learning Tailoring.",
            "Full set requires level 45. No class restriction listed.",
        },
    },
    {
        -- Blessing of Kalimdor: client ItemSet 2132 (pieces 285329 to 285331; levels and Bind on Pickup from
        -- Forever's ItemSparse). Set bonus from Wowhead Forever item-set 2132. forever.warcraftdb.com has no
        -- source yet; foreverdb.net (build 71139, read 2026-12-01) has the Cloak and Signet "seen" from Takk the
        -- Leaper and Swiftmane. Humar the Pridelord for the Mark is from the forg.gg and wowhandbook.com guides
        -- only, 2026-12-03: Unconfirmed until a player reports the drop.
        id = "set_blessing_of_kalimdor", library = true, forever = "new", needs = "forever",
        itemQuality = 3,
        icon = "inv_jewelry_necklace_04",
        name = "Blessing of Kalimdor",
        short = "Blessing of Kalimdor",
        category = "Item Set", difficulty = "Moderate",
        timeEstimate = "Days",
        note = "New three-piece set of a cloak, a ring and a necklace from rare creatures in The Barrens. Owned pieces complete automatically.",
        foreverNote = "A new leveling set from three Barrens rares. Two pieces give 5% movement speed in The Barrens and Stonetalon Mountains.",
        steps = {
            { text = "Loot {item:285329:Raptor Hide Cloak} from Takk the Leaper in The Barrens.", icon = "inv_misc_cape_17",
              auto = { item = 285329, owned = { "Raptor Hide Cloak" } } },
            { text = "Loot {item:285330:Signet of the Zhevra} from Swiftmane in The Barrens.", icon = "inv_jewelry_ring_03",
              auto = { item = 285330, owned = { "Signet of the Zhevra" } } },
            { text = "Loot {item:285331:Mark of the Pack Leader} from Humar the Pridelord in The Barrens.", icon = "inv_jewelry_necklace_04",
              auto = { item = 285331, owned = { "Mark of the Pack Leader" } } },
        },
        tips = {
            "Takk the Leaper is level 19, Swiftmane 21 and Humar the Pridelord 23. All three are rare spawns, so check back if one is not there.",
            "Unconfirmed: guides say Humar the Pridelord drops {item:285331:Mark of the Pack Leader}, but no player has reported it yet.",
            "Drop chances are Unconfirmed. Expect to kill each rare more than once.",
            "All three pieces bind on pickup. {item:285329:Raptor Hide Cloak} needs level 16, {item:285330:Signet of the Zhevra} 18 and {item:285331:Mark of the Pack Leader} 20.",
            "No class restriction listed.",
        },
    },
}

for _, goal in ipairs(sets) do
    table.insert(FGT.goals, goal)
end

-- Forever's PvP sets, one goal per faction and armor type. Hidden on
-- Classic Era (`needs = "forever"`): these "Premier" pieces only exist
-- in Forever. Status "listed": in Wowhead's Forever database, but how
-- Forever's PvP ranks work isn't confirmed yet.
for _, g in ipairs(PVP_SET_GOALS) do
    local key, faction, title, armor, who, list, icon = g[1], g[2], g[3], g[4], g[5], g[6], g[7]
    table.insert(FGT.goals, {
        id = "pvp_set_" .. armor:lower() .. "_" .. key, library = true, group = true,
        itemQuality = 4,
        faction = faction, forever = "listed", needs = "forever",
        icon = icon,
        name = title .. " " .. armor .. " Sets",
        short = title .. " " .. armor,
        category = "PvP", difficulty = "Extreme",
        timeEstimate = "3+ Months",
        note = "The " .. faction .. " PvP " .. armor:lower() .. " sets for " .. who .. ". Pieces unlock from rank 9 (boots) to rank 13 (helm and chest). Pick the sets you want in the Library; owned pieces complete automatically.",
        foreverNote = "Listed ranks come from item names. Forever's PvP rank rules are unconfirmed.",
        sections = ForeverSections(list, true),
    })
end

-- ============================================================
-- PvP (one goal per faction)
-- ============================================================
-- Rank steps tick from your current or highest-ever PvP rank; the
-- faction's own characters are the only ones that count.
local RANKS = {
    Alliance = { [6] = "Knight", [10] = "Lieutenant Commander", [11] = "Commander",
                 [12] = "Marshal", [13] = "Field Marshal", [14] = "Grand Marshal" },
    Horde    = { [6] = "Stone Guard", [10] = "Champion", [11] = "Lieutenant General",
                 [12] = "General", [13] = "Warlord", [14] = "High Warlord" },
}
local BANNER = { Alliance = { "achievement_pvp_a_a", "inv_bannerpvp_02" }, Horde = { "achievement_pvp_h_16", "inv_bannerpvp_01" } }

local function RankStep(faction, n)
    return { text = string.format("Reach Rank %d, %s.", n, RANKS[faction][n]),
             auto = { pvpRank = n, forFaction = faction } }
end

local function RepGoal(id, faction, factionId, name, bg, icon, how, needs, forever, short)
    local steps = {}
    for st = 5, 8 do
        table.insert(steps, { text = "Reach " .. ({ [5] = "Friendly", [6] = "Honored", [7] = "Revered", [8] = "Exalted" })[st] .. ".",
                              auto = { rep = { faction = factionId, standing = st }, forFaction = faction } })
    end
    return {
        id = id, library = true, faction = faction, forever = forever or "confirmed", needs = needs,
        icon = icon, name = "Exalted: " .. name, short = short or name,
        category = "PvP", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = string.format("The %s %s battleground faction. Exalted unlocks its best rewards.", faction, bg),
        steps = steps,
        tips = how,
    }
end

local pvp = {}
for _, f in ipairs({ "Alliance", "Horde" }) do
    local A = (f == "Alliance")
    local key = A and "ally" or "horde"

    table.insert(pvp, {
        id = "pvp_rank14_" .. key, library = true, faction = f,
        -- the Grand Marshal (Wowhead cata achievement 5343) and High Warlord (443) icons; the
        -- faction banner is the fallback. keepIcon: ArmorSets.lua gives every other faction PvP
        -- goal the shared rank icon, and would have replaced these.
        keepIcon = true,
        icon = A and { "achievement_pvp_a_14", BANNER[f][1], BANNER[f][2] }
                  or { "achievement_pvp_h_14", BANNER[f][1], BANNER[f][2] },
        name = A and "Grand Marshal" or "High Warlord",
        category = "PvP", difficulty = "Extreme",
        timeEstimate = "3+ Months",
        note = "Reach rank 14 and buy its weapons. Your current or highest recorded rank counts.",
        steps = {
            RankStep(f, 6), RankStep(f, 10), RankStep(f, 12), RankStep(f, 13), RankStep(f, 14),
            "Buy your rank 14 weapon from the PvP quartermaster.",
        },
    })

    local mounts = A and { "Black War Steed", "Black War Tiger", "Black War Ram", "Black Battlestrider" }
                     or { "Black War Wolf", "Black War Raptor", "Black War Kodo", "Red Skeletal Warhorse" }
    table.insert(pvp, {
        id = "pvp_mount_" .. key, library = true, faction = f,
        icon = BANNER[f],
        name = (A and "Alliance" or "Horde") .. " War Mount (Rank 11)",
        short = (A and "Alliance" or "Horde") .. " War Mount",
        category = "PvP", difficulty = "Very Hard",
        timeEstimate = "1-2 Months",
        note = "The epic PvP mount, sold to " .. RANKS[f][11] .. "s and above: " .. table.concat(mounts, ", ") .. ".",
        steps = {
            RankStep(f, 11),
            { text = A and "Buy a war mount from Lieutenant Karter in {map:pvp_alliance:Stormwind City}."
                       or "Buy a war mount from Raider Bork in {map:pvp_horde:Orgrimmar}.",
              auto = { owned = mounts, forFaction = f } },
        },
        tips = { "Earn honor every week in battlegrounds and world PvP. Rank depends on your honor compared with everyone else's." },
        completeWith = { owned = mounts, forFaction = f },
    })

    local avMount = A and "Stormpike Battle Charger" or "Frostwolf Howler"
    table.insert(pvp, {
        id = "pvp_avmount_" .. key, library = true, faction = f,
        keepIcon = not A, -- the Frostwolf Howler keeps its white wolf (Karl, 2026-10-13)
        icon = A and { "ability_mount_mountainram", "inv_bannerpvp_02" } or { "ability_mount_whitedirewolf", "ability_mount_blackdirewolf" },
        name = avMount,
        short = A and "Stormpike Charger" or nil,
        category = "PvP", difficulty = "Hard",
        timeEstimate = "1-2 Months",
        note = "Alterac Valley's Exalted mount for the " .. (A and "Stormpike Guard" or "Frostwolf Clan") .. ".",
        tips = { "Play Alterac Valley, and turn in armor scraps, blood and crystals between matches." },
        steps = {
            { text = "Reach Exalted with the {pvp_av_" .. key .. ":" .. (A and "Stormpike Guard" or "Frostwolf Clan") .. "}.",
              auto = { rep = { faction = A and 730 or 729, standing = 8 }, forFaction = f } },
            -- item 19030 / 19029 (Wowhead Classic); the vendors stand outside AV
            { text = "Buy the " .. avMount .. " from " .. (A and "Thanthaldis Snowgleam" or "Jekyll Flandring") .. ".",
              auto = { owned = { avMount }, item = A and 19030 or 19029, forFaction = f } },
        },
        completeWith = { owned = { avMount }, forFaction = f },
    })

    table.insert(pvp, RepGoal("pvp_wsg_" .. key, f, A and 890 or 889,
        A and "Silverwing Sentinels" or "Warsong Outriders", "Warsong Gulch",
        { "inv_misc_rune_07", BANNER[f][1] },
        { "Win and play Warsong Gulch; flag captures and wins give the most reputation." }))
    table.insert(pvp, RepGoal("pvp_ab_" .. key, f, A and 509 or 510,
        A and "League of Arathor" or "The Defilers", "Arathi Basin",
        { "inv_jewelry_amulet_07", BANNER[f][1] },
        { "Play Arathi Basin; holding bases and winning give the most reputation." }))
    table.insert(pvp, RepGoal("pvp_av_" .. key, f, A and 730 or 729,
        A and "Stormpike Guard" or "Frostwolf Clan", "Alterac Valley",
        { A and "inv_jewelry_necklace_21" or "inv_shirt_guildtabard_01", BANNER[f][1] },
        { "Play Alterac Valley and do its turn-in quests between matches." }))
end

-- Forever's 15v15 Darkspear Islands battleground has one faction per side.
-- The factions do not exist on Classic Era, so these goals stay Forever-only.
table.insert(pvp, RepGoal("pvp_darkspear_raiders", "Horde", 2798,
    "Darkspear Raiders", "Darkspear Islands",
    { "inv_misc_head_troll_01", BANNER.Horde[1] },
    { "Play Darkspear Islands. Hold capture points and return the center flag to a controlled point for your team." },
    "forever", "new"))
table.insert(pvp, RepGoal("pvp_theramore_expedition", "Alliance", 2799,
    "Theramore Expeditionary Force", "Darkspear Islands",
    { "inv_misc_map_02", BANNER.Alliance[1] },
    { "Play Darkspear Islands. Hold capture points and return the center flag to a controlled point for your team." },
    "forever", "new", "Theramore Expedition"))

table.insert(pvp, {
    id = "pvp_hk", library = true,
    icon = { "inv_sword_48", "inv_sword_04" },
    name = "Honorable Kills",
    category = "PvP", difficulty = "Hard",
    timeEstimate = "Ongoing",
    note = "Lifetime honorable kills on one character. Progress is tracked automatically.",
    target = { kind = "hk", default = 25000, min = 100, max = 1000000, marks = { 0.04, 0.2, 0.4, 1 },
               step = "Earn %s honorable kills.", unit = "honorable kills" },
    steps = {
        { text = "Earn 1,000 honorable kills.", auto = { hk = 1000 } },
        { text = "Earn 5,000 honorable kills.", auto = { hk = 5000 } },
        { text = "Earn 10,000 honorable kills.", auto = { hk = 10000 } },
        { text = "Earn 25,000 honorable kills.", auto = { hk = 25000 } },
    },
})

-- Duels won, from Forever's Statistics window (stat 319, per character;
-- `needs = "stats"` hides it on Classic Era, which has no such window).
table.insert(pvp, {
    id = "pvp_duelist", library = true, forever = "confirmed", needs = "stats",
    icon = { "ability_dualwield", "inv_sword_04" },
    name = "Duelist",
    category = "PvP", difficulty = "Moderate",
    timeEstimate = "Ongoing",
    note = "Win duels. Progress is tracked from your Statistics window.",
    tips = {
        "Right-click a player's portrait and choose Duel to challenge them.",
    },
    target = { kind = "stat", stat = 319, what = "duels won", default = 100, min = 20, max = 10000,
               marks = { 0.01, 0.1, 0.5, 1 }, step = "Win %s duels.", one = "Win your first duel.", unit = "duels" },
    steps = {
        { text = "Win your first duel.", auto = { stat = { id = 319, value = 1, what = "duels won" } } },
        { text = "Win 10 duels.", auto = { stat = { id = 319, value = 10, what = "duels won" } } },
        { text = "Win 50 duels.", auto = { stat = { id = 319, value = 50, what = "duels won" } } },
        { text = "Win 100 duels.", auto = { stat = { id = 319, value = 100, what = "duels won" } } },
    },
})

for _, goal in ipairs(pvp) do
    table.insert(FGT.goals, goal)
end

-- Emotes from Forever's Statistics window, Social category (per character, like Duelist; hidden on
-- Classic Era, which has no such window). Stat ids: 1042 hugs, 1045 cheers, 1065 waves, 1066 LOLs.
-- The Social page also counts facepalms (1047) and the world's smallest violin (1067).
for _, e in ipairs({
    { id = "social_hugs", stat = 1042, name = "Give Hugs", what = "hugs", slash = "/hug",
      first = "Give your first hug.", many = "Give %s hugs.", icon = { "inv_valentinescard01", "inv_misc_groupneedmore" } },
    { id = "social_cheers", stat = 1045, name = "Give Cheers", what = "cheers", slash = "/cheer",
      first = "Give your first cheer.", many = "Give %s cheers.", icon = { "inv_drink_05", "inv_misc_groupneedmore" } },
    { id = "social_waves", stat = 1065, name = "Give Waves", what = "waves", slash = "/wave",
      first = "Give your first wave.", many = "Give %s waves.", icon = { "inv_gauntlets_17", "inv_misc_groupneedmore" } },
    { id = "social_lol", stat = 1066, name = "Say LOL", what = "LOLs", slash = "/lol",
      first = "Laugh at something funny.", many = "Say LOL %s times.", icon = { "spell_misc_emotionhappy", "inv_misc_groupneedmore" } },
}) do
    local function Step(n)
        return { text = n == 1 and e.first or string.format(e.many, n), auto = { stat = { id = e.stat, value = n, what = e.what } } }
    end
    table.insert(FGT.goals, {
        id = e.id, library = true, forever = "confirmed", needs = "stats",
        icon = e.icon,
        name = e.name,
        category = "Social", difficulty = "Easy",
        timeEstimate = "Days",
        note = "Progress is tracked from your Statistics window.",
        tips = { "Type " .. e.slash .. " in chat, or use the Emotes menu." },
        target = { kind = "stat", stat = e.stat, what = e.what, default = 100, min = 10, max = 10000,
                   marks = { 0.01, 0.1, 0.5, 1 }, step = e.many, one = e.first, unit = e.what },
        steps = { Step(1), Step(10), Step(50), Step(100) },
    })
end
