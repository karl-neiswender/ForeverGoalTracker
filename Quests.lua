local ADDON, FGT = ...

-- ============================================================
-- Quests named in steps and tips
-- ============================================================
-- A quest name in single quotes ('A Proper String') becomes a bright
-- yellow link with a gold "!" in front (FGT.LinkText). Hover shows who
-- starts it and where each of your characters stands on it; right-click
-- gives the Wowhead link. Only quoted names are linked, so an item that
-- shares a quest's name ("Frame of Atiesh") stays an item.
--
-- { name, { quest ids }, start = NPC id, startName }. daily = true: blue,
-- like the game's daily quests. startItem = { id, name }: an item that
-- begins the quest ("This Item Begins a Quest" on Wowhead). Several ids: the
-- faction or class versions of one quest (any of them counts). From
-- Wowhead Classic (2026-10-07); start is Wowhead's "Start:" NPC.
FGT.QUESTS = {
    -- Winterspring Frostsaber
    { "Frostsaber Provisions", { 4970 }, start = 10618, startName = "Rivern Frostwind", daily = true },
    { "Winterfall Intrusion", { 5201 }, start = 10618, startName = "Rivern Frostwind", daily = true },
    { "Rampaging Giants", { 5981 }, start = 10618, startName = "Rivern Frostwind", daily = true },
    -- Venomhide Ravasaur (Forever, Horde; 2026-12-17)
    { "Ravasaur Provisions", { 94399 }, start = 11701, startName = "Mor'vek" },
    -- Rhok'delar and Lok'delar
    { "A Proper String", { 7635 }, start = 14525, startName = "Stoma the Ancient" },
    { "Stave of the Ancients", { 7636 }, start = 14524, startName = "Vartrus the Ancient" },
    { "The Ancient Leaf", { 7632 }, startItem = { 18703, "Ancient Petrified Leaf" } },
    { "Ancient Sinew Wrapped Lamina", { 7634 }, start = 14526, startName = "Hastat the Ancient" },
    -- Atiesh
    { "The Charge of the Dragonflights", { 8555 }, start = 15192, startName = "Anachronos" },
    -- Dungeon Set 2: every class has its own version of these, so no ids
    -- (no status in the tooltip; right-click searches Wowhead)
    { "An Earnest Proposition", {}, perClass = true },
    { "Just Compensation", {}, perClass = true },
    { "Anthion's Parting Words", {}, perClass = true },
    { "Saving the Best for Last", {}, perClass = true },
    -- Thunderfury
    { "Examine the Vessel", { 7785 } },
    -- Gear Planner sources (Hunter pre-raid), Wowhead Classic 2026-10-21
    { "The Treasure of the Shen'dralar", { 7462, 7877 }, start = 14358, startName = "Shen'dralar Ancient" },
    { "The Greatest Race of Hunters", { 7503 } },
    { "General Drakkisath's Demise", { 5102 }, start = 9560, startName = "Marshal Maxwell" },
    { "Hero of the Stormpike", { 8271 }, start = 13816, startName = "Prospector Stonehewer" },
    { "Thunderaan the Windseeker", { 7786 }, start = 14347, startName = "Highlord Demitrian" },
    { "Rise, Thunderfury!", { 7787 } },
    -- Benediction, Sulfuras, Quel'Serrar
    { "The Balance of Light and Shadow", { 7622 }, start = 14494, startName = "Eris Havenfire" },
    { "A Binding Contract", { 7604 }, startItem = { 18628, "Thorium Brotherhood Contract" } },
    { "The Forging of Quel'Serrar", { 7508, 7509 }, start = 14368, startName = "Lorekeeper Lydros",
      startItem = { 18401, "Nostro's Compendium of Dragon Slaying" } },
    -- Dreadsteed
    { "Mor'zul Bloodbringer", { 7562 }, startName = "a warlock demon trainer: Spackle Thornberry (Stormwind), Jubahl Corpseseeker (Ironforge), Martha Strain (Undercity) or Kurgul (Orgrimmar)" },
    { "Rage of Blood", { 7563 }, start = 14436, startName = "Mor'zul Bloodbringer" },
    { "Wildeyes", { 7564 }, start = 14436, startName = "Mor'zul Bloodbringer" },
    { "Kroshius' Infernal Core", { 7603 }, start = 14470, startName = "Impsy" },
    { "Lord Banehollow", { 7623 }, start = 14437, startName = "Gorzeeki Wildeyes" },
    { "Ulathek the Traitor", { 7624 }, start = 9516, startName = "Lord Banehollow" },
    { "Xorothian Stardust", { 7625 }, start = 9516, startName = "Lord Banehollow" },
    { "Bell of Dethmoora", { 7626 }, start = 14436, startName = "Mor'zul Bloodbringer" },
    { "Wheel of the Black March", { 7627 }, start = 14436, startName = "Mor'zul Bloodbringer" },
    { "Doomsday Candle", { 7628 }, start = 14436, startName = "Mor'zul Bloodbringer" },
    { "Imp Delivery", { 7629 }, start = 14437, startName = "Gorzeeki Wildeyes" },
    { "Arcanite", { 7630 }, start = 14437, startName = "Gorzeeki Wildeyes" },
    { "Dreadsteed of Xoroth", { 7631 }, start = 14436, startName = "Mor'zul Bloodbringer" },
    -- Charger
    { "Lord Grayson Shadowbreaker", { 7638 }, start = 6171, startName = "Duthorian Rall" },
    { "Emphasis on Sacrifice", { 7637 }, start = 928, startName = "Lord Grayson Shadowbreaker" },
    { "To Show Due Judgment", { 7639 }, start = 11406, startName = "High Priest Rohan" },
    -- The Forsaken Charger chain reuses two names (Wowhead Forever, 2026-11-11), so those share an entry.
    { "Exorcising Terrordale", { 7640, 97176 }, startName = "Lord Grayson Shadowbreaker in Stormwind City (Undead Paladins: Danitha Morr at Bandarion Keep)" },
    { "The Work of Grimand Elmore", { 7641 }, start = 928, startName = "Lord Grayson Shadowbreaker" },
    { "Collection of Goods", { 7642, 97179 }, startName = "Grimand Elmore in Stormwind City (Undead Paladins: Ott in Tarren Mill)" },
    { "Ancient Equine Spirit", { 7643 }, start = 928, startName = "Lord Grayson Shadowbreaker" },
    { "Blessed Arcanite Barding", { 7644 }, start = 14566, startName = "Ancient Equine Spirit" },
    { "Manna-Enriched Horse Feed", { 7645 }, start = 2357, startName = "Merideth Carlson" },
    { "The Divination Scryer", { 7646 }, start = 928, startName = "Lord Grayson Shadowbreaker" },
    { "Judgment and Redemption", { 7647 }, start = 928, startName = "Lord Grayson Shadowbreaker" },
    -- attunements and keys
    { "The Dread Citadel - Naxxramas", { 9121, 9122, 9123 }, start = 16116, startName = "Archmage Angela Dosantos" },
    { "Attunement to the Core", { 7848 }, start = 14387, startName = "Lothos Riftwaker" },
    { "Blackhand's Command", { 7761 }, startItem = { 18987, "Blackhand's Command" } },
    { "Seal of Ascension", { 4742, 4743 }, start = 10299, startName = "Scarshield Infiltrator" },
    { "The Key to Scholomance", { 5505, 5511 }, startName = "Alchemist Arbington (Alliance) or Apothecary Dithers (Horde)" },
    { "Dark Iron Legacy", { 3801, 3802 }, start = 8888, startName = "Franclorn Forgewright" },
    -- Onyxia, Alliance
    { "Dragonkin Menace", { 4182 }, start = 9562, startName = "Helendis Riverhorn" },
    { "The True Masters", { 4224 }, start = 9560, startName = "Marshal Maxwell" },
    { "Marshal Windsor", { 4241 }, start = 9560, startName = "Marshal Maxwell" },
    { "Abandoned Hope", { 4242 }, start = 9023, startName = "Marshal Windsor" },
    { "A Crumpled Up Note", { 4264 }, startItem = { 11446, "A Crumpled Up Note" } },
    { "A Shred of Hope", { 4282 }, start = 9023, startName = "Marshal Windsor" },
    { "Jail Break!", { 4322 }, start = 9023, startName = "Marshal Windsor" },
    { "Stormwind Rendezvous", { 6402 }, start = 9560, startName = "Marshal Maxwell" },
    { "The Great Masquerade", { 6403 }, start = 12580, startName = "Reginald Windsor" },
    { "The Dragon's Eye", { 6501 }, start = 1748, startName = "Highlord Bolvar Fordragon" },
    { "Drakefire Amulet", { 6502 }, start = 10929, startName = "Haleh" },
    -- Onyxia, Horde
    { "Warlord's Command", { 4903 }, startItem = { 12563, "Warlord Goretooth's Command" } },
    { "Eitrigg's Wisdom", { 4941 }, start = 9077, startName = "Warlord Goretooth" },
    { "For The Horde!", { 4974 }, start = 4949, startName = "Thrall" },
    { "What the Wind Carries", { 6566 }, start = 4949, startName = "Thrall" },
    { "The Champion of the Horde", { 6567 }, start = 4949, startName = "Thrall" },
    { "The Testament of Rexxar", { 6568 }, start = 10182, startName = "Rexxar" },
    { "Oculus Illusions", { 6569 }, start = 11872, startName = "Myranda the Hag" },
    { "Emberstrife", { 6570 }, start = 11872, startName = "Myranda the Hag" },
    { "The Test of Skulls, Scryer", { 6582 }, start = 10321, startName = "Emberstrife" },
    { "The Test of Skulls, Somnus", { 6583 }, start = 10321, startName = "Emberstrife" },
    { "The Test of Skulls, Chronalis", { 6584 }, start = 10321, startName = "Emberstrife" },
    { "The Test of Skulls, Axtroz", { 6585 }, start = 10321, startName = "Emberstrife" },
    { "Ascension...", { 6601 }, start = 10321, startName = "Emberstrife" },
    { "Blood of the Black Dragon Champion", { 6602 }, start = 10182, startName = "Rexxar" },
    -- Append to preserve the indices used by existing quest links.
    { "Master Angler", { 8193 }, start = 15077, startName = "Riggle Bassbait" },
    -- Wolfsbane: Forever-only Horde Paladin chain (Wowhead, 2026-10-11).
    { "Diplomatic Incident", { 91858 }, startName = "Danitha Morr at Bandarion Keep in Tirisfal Glades" },
    { "A Curious Pair", { 91859 }, startName = "Trevan Rol at the Sepulcher in Silverpine Forest" },
    { "A Grim Fate", { 91860 }, startName = "Deathguard Baldren at the Sepulcher" },
    { "Into Fenris Keep", { 91861 }, startName = "the tauren corpse on Fenris Isle" },
    { "Lumina Windsinger", { 91862 }, startName = "Lumina Windsinger in Fenris Keep" },
    { "The Windshaper's Wrath", { 96204 }, startName = "Lumina Windsinger in Fenris Keep" },
    { "The Debt", { 95034 }, startName = "Lumina Windsinger at the Sepulcher" },
    { "A Moon-Kissed Blade", { 95036 }, startName = "Lumina Windsinger at the Sepulcher" },
    { "Seeking the Kor Gem", { 95042 }, startName = "Ulric Frostveil at the Zoram Strand in Ashenvale" },
    { "An Underrated Talent", { 95111 }, startName = "Trevan Rol at the Sepulcher" },
    { "Ott's Masterwork", { 95125 }, startName = "Ott in Tarren Mill" },
    { "The Moonsilver Blade", { 95126 }, startName = "Ott in Tarren Mill" },
    { "Old Fire-Eye", { 95140 }, startName = "Lumina Windsinger at the Sepulcher" },
    -- Named in weapon goals (ids from the Questie database in research_notes; Corruption has an Alliance and a Horde version).
    { "Hero of the Frostwolf", { 8272 } },
    { "The Legend of Korrak", { 7181 } },
    { "Korrak the Bloodrager", { 7202 } },
    { "Corruption of Earth and Seed", { 7064, 7065 } },
    -- Cozy Sleeping Bag: Forever note trail (forever.warcraftdb.com, 2026-11-07). Each starts at an object.
    { "... and that note you found", { 79007, 79008 }, startName = "the Burned-Out Remains (Alliance: Westfall, Horde: the Barrens)" },
    { "Stepping Stones", { 79192 }, startName = "the Nailed Plank (Alliance: the Barrens, Horde: Westfall)" },
    { "Scramble", { 79980 }, startName = "the Pocket Litter in Stonetalon Mountains" },
    { "Wet Job", { 79974 }, startName = "the Mound of Dirt in Stonetalon Mountains" },
    { "Eagle's Fist", { 79975 }, startName = "the Carved Figurine in Loch Modan" },
    { "This Must Be The Place", { 79976 }, startName = "the Messenger Bag on Thoradin's Wall" },
    -- Forsaken Charger: Forever-only Undead Paladin chain (Wowhead, 2026-11-11). The first quest's giver is not listed.
    { "A Worthy Endeavor", { 97174 } },
    { "Due Sacrifice", { 97175 }, startName = "Danitha Morr at Bandarion Keep in Tirisfal Glades" },
    { "Acts of Mercy", { 97177 }, startName = "High Priest Zayus in Orgrimmar" },
    { "Ott of Tarren Mill", { 97178 }, startName = "Danitha Morr at Bandarion Keep in Tirisfal Glades" },
    -- Stormcloth Gloves pattern (forever.warcraftdb.com, 2026-11-11). Its giver is not listed.
    { "I Need a Tailor", { 92814 } },
    -- Epic racial mounts in Forever (forever.warcraftdb.com, 2026-11-17): one version per race, so any
    -- of the ids counts. The trainer teaches Journeyman Riding; the mount vendor gives a swift mount.
    { "Swift as the Wind", { 99201, 99202, 99203, 99204, 99205, 99206, 99207, 99208, 99209 },
      startName = "your race's riding trainer" },
    { "An Epic Ride", { 99210, 99211, 99212, 99213, 99214, 99215, 99216, 99217, 99218 },
      startName = "your race's mount vendor" },
    -- Eluvi'tor the Dawn Waker (warcraft-secrets.com guide, 2026-12-10). The Name of the Beast has two parts.
    { "Coming of Age", { 92460 }, start = 251362, startName = "Ailee Farheart" },
    { "The Ancient Hilt", { 93161 }, startName = "the Ancient Hilt in the Ruins of Ban'aethal" },
    { "Fall From Grace", { 2784 } },
    { "The Name of the Beast", { 3509, 3510 } },
    { "Elven Legends", { 7481, 7482 }, startName = "Sage Korolusk at Camp Mojache (Horde) or Scholar Runethorn at Feathermoon Stronghold (Alliance)" },
    { "Libram of Binding", { 98685 }, start = 14368, startName = "Lorekeeper Lydros" },
    -- Linken's chain (ids from the Questie database in research_notes, 2026-12-29). Its first name covers three quests.
    { "It's a Secret to Everybody", { 3844, 3845, 3908 }, startName = "A Wrecked Raft in Un'Goro Crater" },
    { "The Videre Elixir", { 3909 }, start = 9298, startName = "Donova Snowden" },
    { "Meet at the Grave", { 3912 }, start = 9298, startName = "Donova Snowden" },
    { "A Grave Situation", { 3913 }, start = 9299, startName = "Gaeriyan" },
    { "Linken's Sword", { 3914 }, startName = "A Conspicuous Gravestone in Tanaris" },
    { "A Gnome's Assistance", { 3941 }, start = 8737, startName = "Linken" },
    { "Linken's Memory", { 3942 }, start = 9117, startName = "J.D. Collie" },
    { "Silver Heart", { 4084 }, start = 9116, startName = "Eridan Bluewind" },
    { "Aquementas", { 4005 }, start = 9116, startName = "Eridan Bluewind" },
    { "Linken's Adventure", { 3961 }, start = 9117, startName = "J.D. Collie" },
    { "It's Dangerous to Go Alone", { 3962 }, start = 8737, startName = "Linken" },

}
