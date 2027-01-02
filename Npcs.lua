local ADDON, FGT = ...

-- ============================================================
-- NPCs named in steps and tips
-- ============================================================
-- Their names become teal links (FGT.LinkText): hover for where they
-- stand, click to put a pin on the map (a TomTom waypoint when TomTom is
-- installed), right-click for the Wowhead link. Only people you travel
-- to; raid and dungeon bosses stay plain text.
--
-- From Wowhead Classic (2026-10-07): id = NPC id, map = uiMapID, x/y in
-- percent. alias = shorter names steps use too ("Vartrus").
-- disguise = the friendly form a demon hides as, where the pin goes.
-- where = shown instead of a pin (inside an instance, no coordinates).
-- forever = true for Forever-only NPCs (Wowhead's /forever/ database).
-- f = { map, x, y }: a different spot on Forever. missingInForever = true:
-- not in Wowhead's Forever database (the tooltip says so on Forever).
-- Checked 2026-10-07: every Classic NPC below is in the Forever database.
FGT.NPCS = {
    -- Weapon trainer listed in Wowhead Forever, checked 2026-10-11.
    -- Archibald walks the War Quarter (Wowhead puts him within a few units of 57, 32).
    { id = 11870, name = "Archibald", tag = "Weapon Master", where = "Undercity, in the War Quarter", map = 1458, zone = "Undercity", x = 57.0, y = 32.4 },
    -- Wolfsbane's quest chain (Wowhead Forever, checked 2026-10-15): the giver of each step.
    { id = 246378, name = "Danitha Morr", forever = true, map = 1420, zone = "Tirisfal Glades", x = 22.0, y = 44.6, where = "At Bandarion Keep" },
    { id = 248840, name = "Trevan Rol", forever = true, map = 1421, zone = "Silverpine Forest", x = 43.4, y = 41.0, where = "At the Sepulcher" },
    { id = 259611, name = "Deathguard Baldren", forever = true, map = 1421, zone = "Silverpine Forest", x = 45.6, y = 41.8, where = "At the Sepulcher" },
    { id = 259620, name = "Lumina Windsinger", forever = true, map = 1421, zone = "Silverpine Forest", x = 43.2, y = 41.0, where = "At the Sepulcher (another Lumina is in Fenris Keep)" },
    { id = 259649, name = "Ulric Frostveil", forever = true, map = 1440, zone = "Ashenvale", x = 11.8, y = 34.5, where = "At the Zoram Strand" },
    { id = 3539, name = "Ott", forever = true, map = 1424, zone = "Hillsbrad Foothills", x = 60.4, y = 26.0, where = "In Tarren Mill" },
    -- Classic fishing tournament guide, Wowhead, 2026-10-10.
    { id = 15077, name = "Riggle Bassbait", tag = "Fishmaster", where = "Booty Bay, on the central docks near the inn during the fishing tournament" },
    -- AQ40 turn-ins: Classic IDs and instance location checked on Wowhead's
    -- Tier 2.5 guide, 2026-10-10. Forever positions are not yet verified.
    { id = 15502, name = "Andorgos", where = "Inside Temple of Ahn'Qiraj, near C'Thun's chamber" },
    { id = 15503, name = "Kandrostrasz", where = "Inside Temple of Ahn'Qiraj, near C'Thun's chamber" },
    { id = 15504, name = "Vethsera", where = "Inside Temple of Ahn'Qiraj, near C'Thun's chamber" },
    -- Cloth quartermasters and Light's Hope Chapel class quartermasters (Wowhead Classic, 2026-10-31).
    -- Classic positions; not checked in Forever.
    { id = 14722, name = "Clavicus Knavingham", map = 1453, zone = "Stormwind City", x = 44.2, y = 73.5, where = "In the Mage Quarter", unverifiedInForever = true },
    { id = 14723, name = "Mistina Steelshield", map = 1455, zone = "Ironforge", x = 43.3, y = 32.6, where = "In the Great Forge", unverifiedInForever = true },
    { id = 14724, name = "Bubulo Acerbus", map = 1455, zone = "Ironforge", x = 73.4, y = 47.6, where = "In Tinker Town", unverifiedInForever = true },
    { id = 14725, name = "Raedon Duskstriker", map = 1457, zone = "Darnassus", x = 63.5, y = 22.9, where = "In Craftsmen's Terrace", unverifiedInForever = true },
    { id = 14726, name = "Rashona Straglash", map = 1454, zone = "Orgrimmar", x = 63.5, y = 51.0, where = "In the Drag", unverifiedInForever = true },
    { id = 14727, name = "Vehena", map = 1454, zone = "Orgrimmar", x = 37.8, y = 87.5, where = "In the Valley of Spirits", unverifiedInForever = true },
    { id = 14728, name = "Rumstag Proudstrider", map = 1456, zone = "Thunder Bluff", x = 43.5, y = 42.5, where = "In the Middle Rise", unverifiedInForever = true },
    { id = 14729, name = "Ralston Farnsley", map = 1458, zone = "Undercity", x = 72.0, y = 29.0, where = "In the Magic Quarter", unverifiedInForever = true },
    { id = 16112, name = "Korfax, Champion of the Light", map = 1423, zone = "Eastern Plaguelands", x = 81.6, y = 58.0, where = "At Light's Hope Chapel", unverifiedInForever = true },
    { id = 16113, name = "Father Inigo Montoy", map = 1423, zone = "Eastern Plaguelands", x = 81.5, y = 58.2, where = "At Light's Hope Chapel", unverifiedInForever = true },
    { id = 16115, name = "Commander Eligor Dawnbringer", map = 1423, zone = "Eastern Plaguelands", x = 81.5, y = 58.2, where = "At Light's Hope Chapel", unverifiedInForever = true },
    { id = 16131, name = "Rohan the Assassin", map = 1423, zone = "Eastern Plaguelands", x = 81.4, y = 58.4, where = "At Light's Hope Chapel", unverifiedInForever = true },
    { id = 16132, name = "Huntsman Leopold", map = 1423, zone = "Eastern Plaguelands", x = 81.4, y = 58.4, where = "At Light's Hope Chapel", unverifiedInForever = true },
    { id = 16133, name = "Mataus the Wrathcaster", map = 1423, zone = "Eastern Plaguelands", x = 81.4, y = 58.2, where = "At Light's Hope Chapel", unverifiedInForever = true },
    { id = 16134, name = "Rimblat Earthshatter", map = 1423, zone = "Eastern Plaguelands", x = 81.0, y = 59.0, where = "At Light's Hope Chapel", unverifiedInForever = true },
    { id = 16135, name = "Rayne", map = 1423, zone = "Eastern Plaguelands", x = 81.2, y = 59.0, where = "At Light's Hope Chapel", unverifiedInForever = true },
    -- quest givers and turn-ins
    { id = 16116, name = "Archmage Angela Dosantos", tag = "Brotherhood of the Light", map = 1423, zone = "Eastern Plaguelands", x = 81.4, y = 58.2 },
    { id = 10618, name = "Rivern Frostwind", tag = "Wintersaber Trainers", map = 1452, zone = "Winterspring", x = 49.8, y = 9.8 },
    { id = 15192, name = "Anachronos", map = 1446, zone = "Tanaris", x = 65.2, y = 50.0 },
    { id = 14524, name = "Vartrus the Ancient", alias = { "Vartrus" }, map = 1448, zone = "Felwood", x = 48.8, y = 24.2 },
    { id = 14525, name = "Stoma the Ancient", map = 1448, zone = "Felwood", x = 48.6, y = 23.2 }, -- next to Vartrus
    { id = 14347, name = "Highlord Demitrian", alias = { "Demitrian" }, map = 1451, zone = "Silithus", x = 21.6, y = 8.4 },
    { id = 14494, name = "Eris Havenfire", alias = { "Eris" }, map = 1423, zone = "Eastern Plaguelands", x = 20.8, y = 18.4 },
    { id = 5520, name = "Spackle Thornberry", tag = "Demon Trainer", map = 1453, zone = "Stormwind City", x = 25.8, y = 77.6 },
    { id = 6171, name = "Duthorian Rall", map = 1453, zone = "Stormwind City", x = 39.8, y = 29.8 },
    { id = 14387, name = "Lothos Riftwaker", where = "Inside Blackrock Mountain, by the Molten Core portal",
      f = { 1428, 26.4, 24.6, "Burning Steppes" } }, -- Forever maps him outside
    { id = 12944, name = "Lokhtos Darkbargainer", alias = { "Lokhtos" }, tag = "The Thorium Brotherhood", where = "Inside Blackrock Depths, in the Grim Guzzler" },
    { id = 9562, name = "Helendis Riverhorn", map = 1428, zone = "Burning Steppes", x = 85.4, y = 68.8 },
    { id = 9077, name = "Warlord Goretooth", tag = "Kargath Expeditionary Force", map = 1418, zone = "Badlands", x = 5.8, y = 47.6 },
    -- named in tips (2026-10-07 sweep): out in the world, same spot on Forever
    { id = 6109, name = "Azuregos", map = 1447, zone = "Azshara", x = 48.0, y = 75.4 },
    -- Rare level 58 who drops Plans: Frostguard, Wowhead Classic 2026-10-25: sightings span x 44 to 50,
    -- y 30 to 42 (east of Lake Mereldar); the pin is their centre.
    { id = 1844, name = "Foreman Marcrid", tag = "Rare", map = 1422, zone = "Western Plaguelands", x = 46.6, y = 34.5,
      where = "He walks the area east of Lake Mereldar.", unverifiedInForever = true },
    -- World boss, Wowhead Classic 2026-10-25: sightings span x 32 to 44, y 62 to 80; the pin is their centre.
    { id = 12397, name = "Lord Kazzak", tag = "World Boss", map = 1419, zone = "Blasted Lands", x = 37.3, y = 72.6,
      where = "In the Tainted Scar. He roams the south-west of the zone.", unverifiedInForever = true },
    { id = 13278, name = "Duke Hydraxis", map = 1447, zone = "Azshara", x = 79.2, y = 73.4 },
    -- quest givers (Quests.lua starts), checked on Wowhead Classic and
    -- Forever 2026-10-07: same spots on both
    { id = 14526, name = "Hastat the Ancient", map = 1448, zone = "Felwood", x = 48.2, y = 24.2 },
    { id = 14368, name = "Lorekeeper Lydros", where = "Inside Dire Maul, in the library" },
    { id = 14358, name = "Shen'dralar Ancient", where = "Inside Dire Maul, in the library" },
    { id = 13816, name = "Prospector Stonehewer", map = 1416, zone = "Alterac Mountains", x = 40.6, y = 79.6 },
    { id = 14436, name = "Mor'zul Bloodbringer", map = 1428, zone = "Burning Steppes", x = 12.6, y = 31.4 },
    { id = 14437, name = "Gorzeeki Wildeyes", map = 1428, zone = "Burning Steppes", x = 12.4, y = 31.4 },
    { id = 14470, name = "Impsy", tag = "Niby's Minion", map = 1448, zone = "Felwood", x = 41.4, y = 44.8 },
    { id = 6382, name = "Jubahl Corpseseeker", tag = "Demon Trainer", map = 1455, zone = "Ironforge", x = 52.8, y = 6.0 },
    { id = 5753, name = "Martha Strain", tag = "Demon Trainer", map = 1458, zone = "Undercity", x = 85.4, y = 15.8 },
    { id = 5815, name = "Kurgul", tag = "Demon Trainer", map = 1454, zone = "Orgrimmar", x = 47.4, y = 46.8 },
    { id = 928, name = "Lord Grayson Shadowbreaker", tag = "Paladin Trainer", map = 1453, zone = "Stormwind City", x = 37.2, y = 33.0 },
    { id = 11406, name = "High Priest Rohan", tag = "Priest Trainer", map = 1455, zone = "Ironforge", x = 23.4, y = 6.4 },
    { id = 1416, name = "Grimand Elmore", map = 1453, zone = "Stormwind City", x = 51.6, y = 12.2 },
    { id = 2357, name = "Merideth Carlson", tag = "Horse Breeder", map = 1424, zone = "Hillsbrad Foothills", x = 52.0, y = 55.6 },
    { id = 11056, name = "Alchemist Arbington", map = 1422, zone = "Western Plaguelands", x = 42.6, y = 83.8 },
    { id = 11057, name = "Apothecary Dithers", map = 1420, zone = "Tirisfal Glades", x = 83.2, y = 69.2 },
    { id = 8888, name = "Franclorn Forgewright", where = "Inside Blackrock Mountain, as a spirit by his statue" },
    { id = 10299, name = "Scarshield Infiltrator", tag = "Scarshield Legion", where = "Inside Blackrock Spire" },
    { id = 9560, name = "Marshal Maxwell", map = 1428, zone = "Burning Steppes", x = 84.6, y = 68.8 },
    { id = 9023, name = "Marshal Windsor", where = "Inside Blackrock Depths, in the prison" },
    { id = 12580, name = "Reginald Windsor", map = 1429, zone = "Elwynn Forest", x = 32.0, y = 49.2 },
    { id = 1748, name = "Highlord Bolvar Fordragon", map = 1453, zone = "Stormwind City", x = 77.4, y = 18.8 },
    { id = 10929, name = "Haleh", map = 1452, zone = "Winterspring", x = 54.4, y = 51.2 },
    { id = 4949, name = "Thrall", tag = "Warchief", map = 1454, zone = "Orgrimmar", x = 32.0, y = 37.8 },
    { id = 10182, name = "Rexxar", tag = "Champion of the Horde", map = 1443, zone = "Desolace", x = 39.4, y = 79.4,
      where = "Walks the road through Stonetalon Mountains, Desolace and Feralas" },
    { id = 11872, name = "Myranda the Hag", map = 1422, zone = "Western Plaguelands", x = 50.8, y = 77.8 },
    { id = 10321, name = "Emberstrife", map = 1445, zone = "Dustwallow Marsh", x = 56.2, y = 88.0 },
    -- Rhok'delar demons: each hides as a friendly NPC until you talk to them
    { id = 14535, name = "Artorius the Doombringer", disguise = "Artorius the Amiable", map = 1452, zone = "Winterspring", x = 51.4, y = 36.2 },
    { id = 14534, name = "Klinfran the Crazed", disguise = "Franklin the Friendly", map = 1428, zone = "Burning Steppes", x = 17.0, y = 54.0 },
    { id = 14530, name = "Solenor the Slayer", disguise = "Nelson the Nice", map = 1451, zone = "Silithus", x = 18.2, y = 78.2, f = { 1451, 20.2, 79.6 } },
    { id = 11701, name = "Mor'vek", tag = "Ravasaur Trainers", forever = true, map = 1449, zone = "Un'Goro Crater", x = 71.6, y = 73.6 },
    { id = 14533, name = "Simone the Seductress", disguise = "Simone the Inconspicuous", wanders = true, map = 1449, zone = "Un'Goro Crater", x = 24.2, y = 54.6 },
    -- Classic PvP halls, researched 2026-10-17; pins show the hall approach, not an
    -- exact indoor vendor position. Forever positions still need native confirmation.
    { id = 12783, name = "Lieutenant Karter", tag = "Mount Vendor", map = 1453, zone = "Stormwind City", x = 72.4, y = 50.8,
      where = "Inside Champions' Hall in Old Town. The pin shows the hall approach.", unverifiedInForever = true },
    { id = 12796, name = "Raider Bork", tag = "Mount Quartermaster", map = 1454, zone = "Orgrimmar", x = 39.9, y = 69.1,
      where = "Inside the Hall of Legends. The pin shows the hall approach.", unverifiedInForever = true },
    -- Alterac Valley mount vendors, outside the battleground
    { id = 13217, name = "Thanthaldis Snowgleam", tag = "Stormpike Supply Officer", map = 1416, zone = "Alterac Mountains", x = 39.4, y = 81.4 },
    { id = 13219, name = "Jekyll Flandring", tag = "Frostwolf Supply Officer", map = 1416, zone = "Alterac Mountains", x = 62.8, y = 59.4 },
    -- epic racial mount vendors (also VENDOR_NPC in Data.lua)
    { id = 384, name = "Katie Hunter", tag = "Horse Breeder", map = 1429, zone = "Elwynn Forest", x = 84.0, y = 65.4 },
    { id = 1261, name = "Veron Amberstill", tag = "Ram Breeder", map = 1426, zone = "Dun Morogh", x = 63.4, y = 50.6 },
    { id = 4730, name = "Lelanai", tag = "Saber Handler", map = 1457, zone = "Darnassus", x = 38.4, y = 15.6 },
    { id = 7955, name = "Milli Featherwhistle", tag = "Mechanostrider Merchant", map = 1426, zone = "Dun Morogh", x = 49.2, y = 48.0 },
    { id = 3362, name = "Ogunaro Wolfrunner", tag = "Kennel Master", map = 1454, zone = "Orgrimmar", x = 69.4, y = 12.4 },
    { id = 3685, name = "Harb Clawhoof", tag = "Kodo Mounts", map = 1412, zone = "Mulgore", x = 47.4, y = 58.4, f = { 1412, 46.6, 62.0 } },
    { id = 4731, name = "Zachariah Post", tag = "Undead Horse Merchant", map = 1420, zone = "Tirisfal Glades", x = 59.8, y = 52.6 },
    { id = 7952, name = "Zjolnir", tag = "Raptor Handler", map = 1411, zone = "Durotar", x = 55.2, y = 75.4 },
    { id = 265756, name = "Genn Fairweather", tag = "Stablemaster and Riding Trainer", forever = true, map = 2521, zone = "Zephras Isle", x = 53.8, y = 81.2 },
    -- Racial riding trainers: Forever's 'Swift as the Wind' teaches Journeyman Riding (RIDING_TRAINER in
    -- Data.lua). Spots from forever.warcraftdb.com map pins, 2026-11-17; Kildar, Ultham Ironhorn and
    -- Binjy Featherwhistle have no Forever pin, so theirs are Classic (classic.warcraftdb.com).
    { id = 4732, name = "Randal Hunter", tag = "Horse Riding Instructor", map = 1429, zone = "Elwynn Forest", x = 84.3, y = 64.9 },
    { id = 4772, name = "Ultham Ironhorn", tag = "Ram Riding Instructor", map = 1426, zone = "Dun Morogh", x = 63.9, y = 50.1 },
    { id = 4753, name = "Jartsam", tag = "Nightsaber Riding Instructor", map = 1457, zone = "Darnassus", x = 38.1, y = 16.1 },
    { id = 7954, name = "Binjy Featherwhistle", tag = "Mechanostrider Pilot", map = 1426, zone = "Dun Morogh", x = 49.1, y = 48.1 },
    { id = 4752, name = "Kildar", tag = "Wolf Riding Instructor", map = 1454, zone = "Orgrimmar", x = 69.4, y = 13.1 },
    { id = 3690, name = "Kar Stormsinger", tag = "Kodo Riding Instructor", map = 1412, zone = "Mulgore", x = 46.8, y = 61.9 },
    { id = 4773, name = "Velma Warnam", tag = "Undead Horse Riding Instructor", map = 1420, zone = "Tirisfal Glades", x = 60.2, y = 52.4 },
    { id = 7953, name = "Xar'Ti", tag = "Raptor Riding Trainer", map = 1411, zone = "Durotar", x = 55.3, y = 75.5 },
    -- Blessing of Kalimdor rares in The Barrens. Ids from Wowhead Forever's NPC pages; spots and routes from the
    -- forg.gg and wowhandbook.com Forever set guides, 2026-12-03 (the pin is the centre of each route).
    { id = 5842, name = "Takk the Leaper", tag = "Rare", map = 1413, zone = "The Barrens", x = 59.9, y = 9.7,
      where = "He roams the northern plains around the Sludge Fen." },
    { id = 5831, name = "Swiftmane", tag = "Rare", map = 1413, zone = "The Barrens", x = 60.7, y = 32.9,
      where = "He roams the plains east of the Crossroads." },
    { id = 5828, name = "Humar the Pridelord", tag = "Rare", map = 1413, zone = "The Barrens", x = 62.1, y = 33.3,
      where = "He rests under the big tree north of Ratchet." },
    -- Cozy Sleeping Bag chain: objects on the ground, not NPCs (object = true; right-click opens Wowhead's
    -- object page). Ids from forever.warcraftdb.com, spots from the Method and wow.gg guides, 2026-11-07.
    -- Each faction starts at its own Burned-Out Remains and crosses to the other zone's Nailed Plank.
    -- 415107 is the Westfall remains in the database; 415106 (no spot listed) is taken to be the Barrens
    -- one. Only one Nailed Plank id (424010) was found, so both faction entries use it.
    { id = 415107, name = "Burned-Out Remains", object = true, forever = true, faction = "Alliance", tag = "Note",
      map = 1436, zone = "Westfall", x = 37.1, y = 50.1, where = "At Alexston Farmstead, in the cart wreckage" },
    { id = 415106, name = "Burned-Out Remains", object = true, forever = true, faction = "Horde", tag = "Note",
      map = 1413, zone = "The Barrens", x = 46.1, y = 74.3, where = "In the burnt tower south of Camp Taurajo" },
    { id = 424010, name = "Nailed Plank", object = true, forever = true, faction = "Alliance", tag = "Note",
      map = 1413, zone = "The Barrens", x = 46.1, y = 74.3, where = "At the burnt tower south of Camp Taurajo" },
    { id = 424010, name = "Nailed Plank", object = true, forever = true, faction = "Horde", tag = "Note",
      map = 1436, zone = "Westfall", x = 37.1, y = 50.1, where = "At Alexston Farmstead, by the cart wreckage" },
    { id = 424005, name = "Pocket Litter", object = true, forever = true, tag = "Note",
      map = 1442, zone = "Stonetalon Mountains", x = 40.6, y = 52.4, where = "At a small camp up the hill path near Sun Rock Retreat" },
    { id = 424012, name = "Mound of Dirt", object = true, forever = true, tag = "Note",
      map = 1442, zone = "Stonetalon Mountains", x = 39.6, y = 49.9, where = "On the ledge down the cliff, north of the camp" },
    { id = 424007, name = "Carved Figurine", object = true, forever = true, tag = "Note",
      map = 1432, zone = "Loch Modan", x = 49.4, y = 12.9, where = "On a ledge of the Stonewrought Dam" },
    { id = 406918, name = "Messenger Bag", object = true, forever = true, tag = "Note",
      map = 1424, zone = "Hillsbrad Foothills", x = 87.3, y = 49.6, where = "On a platform on top of Thoradin's Wall" },
    { id = 424006, name = "Hastily Rolled-Up Satchel", object = true, forever = true, tag = "Note",
      map = 1424, zone = "Hillsbrad Foothills", x = 87.3, y = 49.6, where = "Under the Messenger Bag on Thoradin's Wall" },
    -- Eluvi'tor the Dawn Waker: ids and spots from the warcraft-secrets.com guide's Wowhead links and /way
    -- lines, 2026-12-10. Not checked in game. Map 2521 is Zephras Isle; 2652 is Shen'dralas (the guide's map id).
    { id = 251362, name = "Ailee Farheart", forever = true, map = 2521, zone = "Zephras Isle", x = 42.8, y = 23.4, where = "In Thendal Village" },
    { id = 259012, name = "Ealaane Nimbuswalker", forever = true, map = 2521, zone = "Zephras Isle", x = 66.0, y = 74.3 },
    { id = 251461, name = "Altairus", forever = true, map = 2521, zone = "Zephras Isle", x = 58.0, y = 24.0 },
    { id = 12736, name = "Je'neu Sancrea", map = 1440, zone = "Ashenvale", x = 11.6, y = 34.2, where = "At Zoram'gar Outpost" },
    { id = 270294, name = "Baron Marinous", forever = true, map = 1439, zone = "Darkshore", x = 59.1, y = 22.8 },
    { id = 3616, name = "Onu", map = 1439, zone = "Darkshore", x = 43.6, y = 76.4, where = "At the Grove of the Ancients" },
    { id = 273642, name = "Highborne Spirit", forever = true, map = 1440, zone = "Ashenvale", x = 15.6, y = 19.3 },
    { id = 3660, name = "Athrikus Narassin", map = 1439, zone = "Darkshore", x = 56.0, y = 26.3, where = "At the top of the Tower of Althalaxx" },
    { id = 253471, name = "Mordent Evenshade", forever = true, map = 2652, zone = "Shen'dralas", x = 35.0, y = 46.4 },
    -- Taldramir, the Whispering Wood: ids from Wowhead's walkthrough links, spots from each NPC's Wowhead
    -- Forever page, 2026-12-11. Not checked in game. Map 2482 is Mount Hyjal.
    { id = 258912, name = "Elaren Stargrove", forever = true, map = 1450, zone = "Moonglade", x = 66.8, y = 59.4, where = "In the Stormrage Barrow Dens" },
    { id = 259585, name = "Master Mycologist Shurome", alias = { "Shurome" }, forever = true, map = 1448, zone = "Felwood", x = 51.4, y = 82.0 },
    { id = 259901, name = "Igthar Forgefury", forever = true, map = 1428, zone = "Burning Steppes", x = 26.4, y = 23.4 },
    { id = 259908, name = "Naia Moonsong", forever = true, map = 1452, zone = "Winterspring", x = 65.4, y = 19.4, where = "In the Hidden Grove" },
    { id = 249235, name = "Kaylaena Springwhisper", forever = true, map = 2482, zone = "Mount Hyjal", x = 60.2, y = 61.4 },
    { id = 259909, name = "Or'kug", forever = true, map = 1428, zone = "Burning Steppes", x = 29.6, y = 43.6 },
    -- Linken's quest chain (both clients): ids from the Questie database in research_notes, spots from
    -- wowhandbook.com's Forever guide, 2026-12-29. Not checked in game.
    { id = 161505, name = "A Wrecked Raft", object = true, tag = "Quest", map = 1449, zone = "Un'Goro Crater", x = 63.0, y = 68.6, where = "In the water" },
    { id = 161504, name = "A Small Pack", object = true, map = 1449, zone = "Un'Goro Crater", x = 63.1, y = 69.1, where = "Underwater, beneath the raft" },
    { id = 8737, name = "Linken", map = 1449, zone = "Un'Goro Crater", x = 44.7, y = 8.1, where = "At Marshal's Refuge" },
    { id = 9298, name = "Donova Snowden", map = 1452, zone = "Winterspring", x = 31.3, y = 45.1, where = "At the hot springs in the west" },
    { id = 7775, name = "Gregan Brewspewer", map = 1444, zone = "Feralas", x = 45.1, y = 25.6, where = "North of the Twin Colossals" },
    { id = 9299, name = "Gaeriyan", map = 1446, zone = "Tanaris", x = 53.9, y = 23.3, where = "In the mountains north of the graveyard. Visible only while you are a ghost." },
    { id = 148504, name = "A Conspicuous Gravestone", object = true, map = 1446, zone = "Tanaris", x = 53.8, y = 29.1, where = "In the graveyard outside Gadgetzan" },
    { id = 9117, name = "J.D. Collie", map = 1449, zone = "Un'Goro Crater", x = 41.9, y = 2.7, where = "In the cave at Marshal's Refuge" },
    { id = 9116, name = "Eridan Bluewind", tag = "Emerald Circle", map = 1448, zone = "Felwood", x = 51.3, y = 81.5, where = "At the Emerald Sanctuary" },
    { id = 9376, name = "Blazerunner", tag = "Elite", map = 1449, zone = "Un'Goro Crater", x = 49.4, y = 49.3, where = "On Fire Plume Ridge" },
}

-- Where a reputation's goal page points its "Show on map" link: the faction's main hub, for the
-- Exalted goals that have one clear place (Karl, 2026-10-15). Keyed by goal id. They are not
-- people in steps, so they are never linked by name; npcId is the person whose spot it is (the
-- Wowhead link). Spots from Wowhead Classic and Forever (same on both, checked 2026-10-15):
-- Archmage Angela Dosantos stands in Light's Hope Chapel, Commander Mar'alith in Cenarion Hold.
-- Left out on purpose, no single place on a map: Timbermaw Hold (Felwood and Winterspring),
-- Thorium Brotherhood and Zandalar Tribe (inside Blackrock Depths and Zul'Gurub), the
-- Ambassador goals (four capitals).
FGT.HUBS = {
    rep_argentdawn = { id = "hub:rep_argentdawn", name = "Light's Hope Chapel", npcId = 16116, map = 1423, zone = "Eastern Plaguelands", x = 81.4, y = 58.2 },
    rep_cenarion = { id = "hub:rep_cenarion", name = "Cenarion Hold", npcId = 15181, map = 1451, zone = "Silithus", x = 49.2, y = 34.2 },
    rep_hydraxian = { id = "hub:rep_hydraxian", name = "Duke Hydraxis", npcId = 13278, map = 1447, zone = "Azshara", x = 79.2, y = 73.4 },
    -- Raid entrances (raid goals, the same link). World positions are the game's own dungeon entrance
    -- data (wago.tools JournalInstanceEntrance), turned into map spots with Classic Era's map bounds
    -- (UiMapAssignment, build 1.15.9.70003, 2026-10-15). The method reproduces the Zul'Gurub entrance
    -- Karl knows; Forever hasn't confirmed them. Left out: Molten Core and Blackwing Lair (the door
    -- is inside Blackrock Mountain, not clearly on one zone map) and Naxxramas
    -- (the game lists only Northrend's). Ahn'Qiraj positions below were supplied by Karl.
    raid_ony = { id = "hub:raid_ony", name = "Onyxia's Lair", unverifiedInForever = true, map = 1445, zone = "Dustwallow Marsh", x = 52.9, y = 78.1 },
    raid_zg = { id = "hub:raid_zg", name = "Zul'Gurub", unverifiedInForever = true, map = 1434, zone = "Stranglethorn Vale", x = 53.9, y = 17.6 },
    -- Shared entrance location confirmed by Karl, 2026-10-16.
    raid_aq20 = { id = "hub:raid_aq20", name = "Ruins of Ahn'Qiraj", map = 1451, zone = "Silithus", x = 29, y = 92.8 },
    raid_aq40 = { id = "hub:raid_aq40", name = "Temple of Ahn'Qiraj", alias = { "Ahn'Qiraj Temple" }, map = 1451, zone = "Silithus", x = 29, y = 92.8 },
    rep_nozdormu = { id = "hub:rep_nozdormu", name = "Caverns of Time", npcId = 15192, map = 1446, zone = "Tanaris", x = 65.2, y = 50.0 },
}

-- Outdoor approaches, not boss positions. Coordinate facts checked 2026-10-16 against
-- https://github.com/callie-g/HandyNotes_DungeonLocations-classic/blob/main/classic.lua
-- Cave and mountain entrances still require travelling inside to reach the portal.
-- Classic reference positions remain Unconfirmed on Forever.
-- levels = the usual Classic Era level range as text (warcrafttavern.com dungeon table, checked 2026-10-25;
-- wings share one range). Not the entry requirement. Forever ranges are unverified.
FGT.DUNGEONS = {
    -- Explicit {map:} tags in war-mount guides; do not auto-link city names elsewhere.
    { id = "dungeon:pvp_alliance", name = "Champions' Hall", map = 1453, zone = "Stormwind City", x = 72.4, y = 50.8,
      unverifiedInForever = true, where = "Hall approach in Old Town. Lieutenant Karter is inside." },
    { id = "dungeon:pvp_horde", name = "Hall of Legends", map = 1454, zone = "Orgrimmar", x = 39.9, y = 69.1,
      unverifiedInForever = true, where = "Hall approach. Raider Bork is inside." },
    { id = "dungeon:bfd", name = "Blackfathom Deeps", levels = "22-28", map = 1440, zone = "Ashenvale", x = 14, y = 13.1, unverifiedInForever = true, where = "Shows the outdoor approach. Continue inside to reach the instance portal." },
    { id = "dungeon:uldaman", name = "Uldaman", levels = "36-45", map = 1418, zone = "Badlands", x = 44.53, y = 12.12, unverifiedInForever = true, where = "Shows the outdoor approach. Continue inside to reach the instance portal." },
    { id = "dungeon:rfd", name = "Razorfen Downs", levels = "38-42", map = 1413, zone = "The Barrens", x = 49.13, y = 93.48, unverifiedInForever = true, where = "Shows the outdoor approach. Continue inside to reach the instance portal." },
    { id = "dungeon:rfk", name = "Razorfen Kraul", levels = "29-34", map = 1413, zone = "The Barrens", x = 41.89, y = 89.5, unverifiedInForever = true, where = "Shows the outdoor approach. Continue inside to reach the instance portal." },
    { id = "dungeon:wc", name = "Wailing Caverns", levels = "17-24", map = 1413, zone = "The Barrens", x = 47.7, y = 35, unverifiedInForever = false, where = "Shows the outdoor approach. Continue inside to reach the instance portal." },
    { id = "dungeon:brd", name = "Blackrock Depths", levels = "52-60", map = 1428, zone = "Burning Steppes", x = 29.94, y = 47.78, unverifiedInForever = true, where = "Enter Blackrock Mountain, then follow the route down to Blackrock Depths." },
    { id = "dungeon:brs", name = "Blackrock Spire", levels = "57-60", map = 1428, zone = "Burning Steppes", x = 29.94, y = 47.78, unverifiedInForever = true, where = "Enter Blackrock Mountain, then follow the route up to Blackrock Spire.", alias = { "Upper Blackrock Spire", "Lower Blackrock Spire" } },
    { id = "dungeon:mara", name = "Maraudon", levels = "45-51", map = 1443, zone = "Desolace", x = 29.1, y = 62.5, unverifiedInForever = true, where = "Shows the outdoor approach. Continue inside to reach the instance portal." },
    { id = "dungeon:gnomer", name = "Gnomeregan", levels = "30-35", map = 1426, zone = "Dun Morogh", x = 24.46, y = 39.81, unverifiedInForever = true, where = "Shows the outdoor approach. Continue inside to reach the instance portal." },
    { id = "dungeon:strat", name = "Stratholme", levels = "58-60", mapZoom = 44, map = 1423, zone = "Eastern Plaguelands", x = 30.85, y = 17, unverifiedInForever = true, where = "Shows the main entrance. The service entrance is separate." },
    { id = "dungeon:dm", name = "Dire Maul", levels = "58-60", map = 1444, zone = "Feralas", x = 59.11, y = 43.28, unverifiedInForever = true, where = "Shows the outdoor approach to Dire Maul. Follow the route to your wing." },
    { id = "dungeon:rfc", name = "Ragefire Chasm", levels = "13-18", map = 1454, zone = "Orgrimmar", x = 51.6, y = 49.83, unverifiedInForever = true, where = "Shows the outdoor approach. Continue inside to reach the instance portal." },
    { id = "dungeon:sfk", name = "Shadowfang Keep", levels = "20-26", map = 1421, zone = "Silverpine Forest", x = 44.8, y = 67.8, unverifiedInForever = true, where = "Shows the outdoor approach. Continue inside to reach the instance portal." },
    { id = "dungeon:stock", name = "The Stockade", levels = "25-29", map = 1453, zone = "Stormwind City", x = 40.28, y = 55.21, unverifiedInForever = true, where = "Shows the outdoor approach. Continue inside to reach the instance portal.", alias = { "Stockades", "Stockade" } },
    { id = "dungeon:st", name = "Sunken Temple", levels = "50-55", map = 1435, zone = "Swamp of Sorrows", x = 69.5, y = 52.5, unverifiedInForever = true, where = "Shows the outdoor approach. Continue inside to reach the instance portal.", alias = { "The Temple of Atal'hakkar", "Temple of Atal'Hakkar" } },
    { id = "dungeon:zf", name = "Zul'Farrak", levels = "40-47", map = 1446, zone = "Tanaris", x = 38.72, y = 20, unverifiedInForever = true, where = "Shows the outdoor approach. Continue inside to reach the instance portal." },
    { id = "dungeon:sm", name = "Scarlet Monastery", levels = "30-45", map = 1420, zone = "Tirisfal Glades", x = 85.3, y = 32.2, unverifiedInForever = true, where = "Shows the outdoor approach. Continue inside to reach the instance portal." },
    { id = "dungeon:scholo", name = "Scholomance", levels = "58-60", map = 1422, zone = "Western Plaguelands", x = 69, y = 72.9, unverifiedInForever = true, where = "Shows the outdoor approach. Continue inside to reach the instance portal." },
    { id = "dungeon:deadmines", name = "Deadmines", levels = "15-22", map = 1436, zone = "Westfall", x = 42.57, y = 71.71, unverifiedInForever = true, where = "Shows the outdoor approach. Continue inside to reach the instance portal." },
    -- Raid entrances for the Gear Planner's source links. `manual` keeps them out of the automatic
    -- name linking in other guides; the planner tags them itself. Positions checked 2026-10-19 against
    -- the same HandyNotes_DungeonLocations-classic file as above (Onyxia 52.9/77.7, Naxxramas 39.0/26.0,
    -- Blackrock Mountain 29.94/47.78). Molten Core and Blackwing Lair are reached through Blackrock Mountain.
    { id = "dungeon:mc", name = "Molten Core", manual = true, map = 1428, zone = "Burning Steppes", x = 29.94, y = 47.78, unverifiedInForever = true, where = "Enter Blackrock Mountain, then follow the route down through Blackrock Depths to Molten Core." },
    { id = "dungeon:bwl", name = "Blackwing Lair", manual = true, map = 1428, zone = "Burning Steppes", x = 29.94, y = 47.78, unverifiedInForever = true, where = "Enter Blackrock Mountain, then follow the route up through Blackrock Spire to Blackwing Lair." },
    -- Onyxia's Lair: Karl's Forever waypoint, 2026-12-09 (52.9, 77.6), so no longer unverified there.
    { id = "dungeon:ony", name = "Onyxia's Lair", manual = true, map = 1445, zone = "Dustwallow Marsh", x = 52.9, y = 77.6, where = "Shows the cave entrance in the Wyrmbog." },
    { id = "dungeon:naxx", name = "Naxxramas", manual = true, map = 1423, zone = "Eastern Plaguelands", x = 39, y = 26, unverifiedInForever = true, where = "Shows the floating necropolis. Enter at the portal in its base." },
    -- Entrance supplied by Karl during native review, 2026-10-16.
    { id = "dungeon:dalaran", name = "City of Dalaran", forever = true, map = 1421, zone = "Silverpine Forest", x = 69, y = 45.5, where = "Dungeon entrance." },
    -- Forever dungeons, entrances from player guides (not checked in game), 2026-11-08. Ruins of Lordaeron: guides
    -- give 71.6, 11.4 and 72.4, 11.6. Map 2548 is Riverglades in Forever's UiMap table (build 70862).
    { id = "dungeon:ruins_lordaeron", name = "Ruins of Lordaeron", levels = "15-20", forever = true, map = 1420, zone = "Tirisfal Glades", x = 72, y = 11.5, where = "In the keep's main courtyard, up the stairs." },
    { id = "dungeon:kroldok", name = "Krol'dok Stronghold", levels = "40-45", forever = true, map = 2548, zone = "Riverglades", x = 37.5, y = 37.2, where = "In a small cave near the closed fortress gates." },
    { id = "dungeon:alcaz", name = "Alcaz Prison", levels = "48-53", forever = true, map = 1445, zone = "Dustwallow Marsh", x = 75.3, y = 14.1, where = "In the basement of the old tower on Alcaz Island." },
    -- More Forever dungeons for Gear Planner sources, entrances from player guides (not checked in game),
    -- 2026-11-29. Forever's Map table gives its new instances no corpse spot, so the client can't say.
    -- Shaper's Terrace: most guides 48.1, 6.1 (one says 56, 12). Blackmaw Hold: the furbolg gate, guides
    -- 38.4, 32.6 to 38.7, 33.4; the portal is deeper in the tunnel (35.0, 23.4). Drowned City: guides
    -- 21.4, 27.9 to 22, 28. Hall of Thanes: the portal is under the city (27.8, 47.9, WoW Handbook), so
    -- the pin shows where the route starts, the High Seat (43.5, 52.0, Warcraft Tavern). Excavation Site:
    -- guides 47.8, 56.3 to 48.1, 56.5.
    { id = "dungeon:shapers_terrace", name = "The Shaper's Terrace", alias = { "Shaper's Terrace" }, forever = true, map = 1449, zone = "Un'Goro Crater", x = 48.1, y = 6.1, where = "On the hill above Marshal's Refuge, up the wide stone stairs." },
    { id = "dungeon:blackmaw", name = "Blackmaw Hold", forever = true, map = 1447, zone = "Azshara", x = 38.6, y = 33, where = "Through the old furbolg gate. Follow the tunnel to the instance portal." },
    { id = "dungeon:drowned_city", name = "The Drowned City", alias = { "Drowned City" }, forever = true, map = 1434, zone = "Stranglethorn Vale", x = 21.4, y = 27.9, where = "An underwater cave past the Vile Reef, with a large tablet beside it." },
    { id = "dungeon:hall_thanes", name = "The Hall of Thanes", alias = { "Hall of Thanes" }, forever = true, map = 1455, zone = "Ironforge", x = 43.5, y = 52, where = "Enter the High Seat and take the corridor on the left down into Old Ironforge, to the bridge over the lava." },
    { id = "dungeon:excavation_wetlands", name = "Excavation Site: Wetlands", forever = true, map = 1437, zone = "Wetlands", x = 48.1, y = 56.5, where = "Up the winding path left of Thelgen Rock. The meeting stone is below the portal." },
    -- Forever raids opening 2026-12-09, entrances from Karl's waypoints the same day. Mount Hyjal is UiMap
    -- 2482 in Forever's table (build 71346). The Barrow Deeps has three entrances (Winterspring 49.8, 47.0;
    -- Mount Hyjal 70.1, 62.0; the end of Blackmaw Hold); a place has one pin, so it shows Winterspring.
    { id = "dungeon:hyjal_summit", name = "Hyjal Summit", manual = true, forever = true, map = 2482, zone = "Mount Hyjal", x = 85.3, y = 33.1, where = "Shows the raid entrance." },
    { id = "dungeon:barrow_deeps", name = "The Barrow Deeps", alias = { "Barrow Deeps" }, manual = true, forever = true, map = 1452, zone = "Winterspring", x = 49.8, y = 47, where = "Shows the Winterspring entrance. You can also enter in Mount Hyjal (70.1, 62.0) or at the end of Blackmaw Hold." },
    -- Taldramir places (Wowhead walkthrough, 2026-12-11): the seed's /way in the Well of Eternity, and the
    -- Barrow Dens at Elaren Stargrove's spot (her Wowhead page). Not checked in game.
    { id = "dungeon:well_of_eternity", name = "Well of Eternity", manual = true, forever = true, map = 2482, zone = "Mount Hyjal", x = 74.4, y = 36.4, where = "Shows where the Seed of the World Tree lies, in the lake under Nordrassil." },
    { id = "dungeon:barrow_dens", name = "Stormrage Barrow Dens", manual = true, forever = true, map = 1450, zone = "Moonglade", x = 66.8, y = 59.4, where = "Shows Elaren Stargrove inside the Barrow Dens." },
    -- Reuse the existing hub positions for named location links.
    FGT.HUBS.rep_argentdawn,
    FGT.HUBS.raid_zg,
    FGT.HUBS.raid_aq20,
    FGT.HUBS.raid_aq40,
}
