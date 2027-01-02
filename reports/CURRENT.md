# Current handoff: 2026-10-23

Baseline: `main` at `cf8ce9e` (pulled 2026-10-23 on the PC). The instruction
restructuring of 2026-10-16 is still local and uncommitted; the Mac kept writing
notes into the old CLAUDE.md until it was pulled here, and those notes are folded
into this file and AGENTS.md. Read once when relevant. Replace resolved entries;
do not accumulate history here.

## Source and release state

- TOC is 2.15.2, interfaces 11509/16001. `v2.15.2` is release commit `a9f879e`;
  the workflow uploaded to CurseForge and GitHub ([record](checks/release-2.15.2.md)).
  The public CurseForge feed still showed 2.15.1 at that check.
- Everything after the tag is the Gear Planner, unreleased, in CHANGELOG
  Unreleased. Karl's priority: Gear Planner is the next feature release (2.16.0);
  fixes ship as small 2.15.x patches ([release plan](Release-plan-2026-10-17.md),
  [build plan](Gear-Planner-build-plan.md)).
- Use the TOC for current modules/load order, not historical Core-only maps.

## Linken's Sword of Mastery (2026-12-29, PC, Claude, unreleased, native review pending)

- New goal `linkens_sword` on both clients: 17 steps, UPDATED on Forever (rare there, uncommon on Era; the category follows the
  client). Unconfirmed: whether Linken's vendor listing (about 20 gold on Forever) needs the chain. No banner yet (fallback art).
  Map spots come from a player guide, not checked in game. Tests: `tools/linken-tests.lua`.

## Faction mounts (2026-12-17, PC, unreleased, native review pending)

- `frostsaber` is now `faction = "Alliance"` (it showed for Horde characters). New Forever goal `mount_venomhide` (Horde), suggested
  under collecting. Item 46102 and faction 630 are in the client tables; quests come from player guides. Unconfirmed: the price
  and the Honored quest's name. It has no banner yet (fallback art). Tests: `tools/faction-mount-tests.lua`.

## Gear sources on ready-made sets (2026-12-22, PC, Claude, released in 2.25.0, native review pending)

- Karl approved the mockup: checks for PvP, Raiding (level 60 sets on Forever only), Dungeons, Questing and open world, and
  Crafting, all ticked. Include rare world drops sits under Questing, Only my professions (ticked, replaces the old profession
  box) under Crafting. At least one source stays. Saved per character (`sources` in the planner's character record; only
  what differs from the default); a tracked set keeps its own copy (`build.sources`).
- `GearFallbacks.lua` is generated: run `python tools/fallbackdb.py` after changing a set, a profile or item data (a test says
  so when it is stale). It tags each item's ways and ranks each set's stand-ins. `Cat.FillSet` fills a set from a choice.
- Order per slot: the set's pick, its hand-made swap or farmable pick, then the ranked list. Rare world drops are never
  automatic stand-ins. Slots a set leaves empty stay empty. With Raiding off and all professions, sets equal the curated ones.
- Raiding: raid gear scoring over 2% better takes the slot (6 to 13 slots per level 60 set). Open raids are Hyjal Summit, the
  Barrow Deeps and Onyxia's Lair (`OPEN_RAIDS`; Karl said three, the third is inferred). Onyxia: only items seen dropping on
  Forever. World bosses and other raids stay out until confirmed. Set bonuses, procs and on-use effects aren't scored.
- Relics have a hand-made order in the tool; two raid relics are left out (scripted effects, unreadable).
- Real holes: level 20 helms without a profession, some relics, and a trinket at 20 and 30 with PvP off.
- `FGT.PresetUpdates` never offers an item from a source turned off. Every character's professions are now saved at login.
- To see in game: the check column scrolling in a short window, long source lines, empty slot rows, the first open's speed.

## Level 60 sets (2026-12-22, PC, Claude, committed, native review pending)

- All 28 specs scored on both sides (`--preraid`), totals and slots, crafted gear included. Changed: Robe of the Archmage
  (Mages), Robe of the Void (Warlocks), Truefaith Vestments (Discipline, Holy), each with the old chest as its swap;
  Black Dragonscale Helm and Legionite Glaive (Beast Mastery, Marksmanship).
- Left on purpose: Black Dragonscale Helm for Survival (only better with Careful Aim, which about a third of Survival
  builds skip), and a second Persuader (an off hand never needs a second copy).

## Level 50 sets (2026-12-22, PC, Claude, committed, native review pending)

- All 28 specs scored on both sides, totals and slots: 98% or better. Changed: Marksmanship boots (Fleetfoot Greaves).
- Profession items are allowed at every level, each with a swap (Karl, 2026-12-22; the review's "left out by design" was
  not Karl's rule). Added at 50: Tailoring sandals (Mage, Warlock, Priest) and Black Gloves (Demonology); Blacksmithing
  waistguards (Protection), Prefect's Gloves (Holy Paladin) and Thorium Greatmace (Horde Retribution and Enhancement;
  its swap is the farmable Darkspear Raider's Reaper, so no `rare` weapon there).

## Level 40 sets, and a slot check of 20 to 40 (2026-12-22, PC, Claude, committed, native review pending)

- All 28 specs scored on both sides at 40: 99% or better. Totals over 100% (epic world drops the ranking leaves out)
  can hide a weak slot, so each slot was compared too. The level 30 check before this one went by totals only.
- Changed at 40: boots for Arms, Fury, Holy Paladin (Blacksmithing) and Balance (Leatherworking), the old ones as swaps;
  Marksmanship bracers. Changed at 30: Worgenbane Talisman for the five healers' second trinket.
- Left on purpose: Advisor's/Lorekeeper's Ring for Snake Hoop at 30 (0.6%, a reputation for a quest reward), Ankh of Life
  for Discipline at 40 (a world drop), Pristine Sash at 20 (a second profession).

## Level 30 sets (2026-12-22, PC, Claude, committed, native review pending)

- All 28 specs scored on both sides: 99% or better except Marksmanship (97%), which got a new chest, belt (Leatherworking,
  the old one as its swap) and legs, with `PRESET_CHANGES`. Nothing else changed.

## Other level 20 sets (2026-12-22, PC, Claude, committed, native review pending)

- All 25 other specs scored on both sides. Changed: Feral DPS (chest, belt, legs, boots; Alliance bracers), and Alliance
  casters and healers (Minor Channeling Ring; Staff of Westfall for Priests and Restoration), with `PRESET_CHANGES`.
- Mage and Balance: Magician's Mantle for the shoulders on both sides (Karl's choice; other caster sets already use it).
- Left on purpose: gaps mostly closed by random-bonus greens (Mage cloaks and Horde bracers), and Feral Tank (97%).

## Level 20 Hunter sets (2026-12-22, PC, Claude, committed, native review pending)

- Beast Mastery gets Careful Aim only in the 50s: its sets drop the Intellect pieces for Agility and attack power.
- Survival: chest, belt, boots, second ring and bow changed for melee stats.
- Marksmanship: Forever's Careful Aim gives 1 attack power per Intellect, so both sides' sets take Trapper's Leather Pants and Boots,
  Ratchet Wristwraps, Lavishly Jeweled Ring and Impaling Harpoon; Alliance also takes Tunic of Westfall. All have
  `PRESET_CHANGES` entries. Weights: [spec profiles](Gear-Planner-spec-profiles-2026-12-17.md).

## Worn gear, logout wipe and tank daggers (2026-12-21, PC, Claude, released in 2.24.1; circlet and logout confirmed in game by Karl, sword swaps not yet)

- Logout: live Forever answers inventory, skill and money questions with nothing at `PLAYER_LOGOUT`, so the last save
  emptied every character's `items`, `worn`, `skills` and `money` (all 16 in Karl's save). It now only notes `lastSeen`.
  Each character's record returns at their next login; ticked steps were never lost.
- `FGT.RefreshPlannerGoals` looks up the set's items itself: the last scan never watched a new set's items, so worn
  gear stayed unticked until the next scan. `FGT.PaintGearOwned` updates the open planner's checks after a scan.
- Protection Warrior sets at 30, 50 and 60 take Legionnaire's or Protector's Sword, Viking Warhammer and Timeworn Mace
  for daggers (`noDagger` in spec-profiles.lua), with `PRESET_CHANGES` entries. Tests: `tools/gear-owned-tests.lua`.

## Ready-made set updates (2026-12-21, PC, Claude, uncommitted, native review pending)

- A ready-made set is copied when added, so later list changes never reached it. `Cat.PRESET_CHANGES`
  (GearCatalog.lua) now records each change to a released set: set, slot, from, to, why.
- Every change to a released set needs a line there. Leave old entries in place: the key (set:slot:to) is
  how a copy remembers it.
- `FGT.PresetUpdates(build, owner)` offers a change only if all of these hold:
  - the copy still plans the old item;
  - it isn't collected on the goal, and isn't in the logged-in character's bags or bank;
  - the new item suits the character.
- `FGT.SettlePresetUpdates` takes the changes or keeps the old items, and records them in `build.presetSeen`.
- The set's goal leads its tips with the change. The Gear Planner shows a gold "Ready-made set update" button
  beside Set totals; its panel has Update and Keep mine.
- First entries: the five Horde ring fixes (7b485fc). Tests: the end of `tools/gear-planner-tests.lua`.
- Not yet seen in game: the button's width beside Set totals, and the panel's height with two changes.

## ForeverChanges review of the 40, 50 and 60 sets (2026-12-21, PC, Claude, uncommitted, native review pending)

- Karl asked for a full ForeverChanges review of every class and spec at levels 40, 50 and 60. Decisions and reasons:
  [review](Gear-Planner-ForeverChanges-review-2026-12-21.md).
- geardb.py data fixes:
  - Forever equip amounts come from `EffectBasePointsF`;
  - epics get the spellcaster weapon bonus;
  - new stat `m` (mana every 5 seconds; spec-profiles weight 2.5 times Intellect for healers, 2 times for others,
    none for tanks);
  - identical equip effects count once.
- rank-gear.py treats Malleable Essence of Nature as a raid material.
- All three levels were re-ranked and rewritten.
- Relics were picked by hand from Forever tooltips. The Balance and Restoration Druid level 60 sets had a Feral idol;
  that is fixed.

## Level 60 ready-made sets (2026-12-21, PC, Claude, committed, native review pending)

- 56 pre-raid presets (`<class>_<spec>_60_<side>`, Karl chose pre-raid), made like level 50 with
  `rank-gear.py --preraid`: no raid, world boss (Azuregos, Kazzak, the green dragons) or PvP rank gear, no item above
  level 66, no Ahn'Qiraj Bronze Dragonflight rings, nothing crafted from raid materials (Fiery and Lava Core, Core
  Leather, Elementium, Zul'Gurub's leathers, Bloodvine, Souldarite, Powerful Mojo, Malleable Essence of Nature). Forever's raids count: Hyjal
  Summit, The Barrow Deeps, Well of Eternity, Stormrage Barrow Dens.
- Karl chose "replace" for the Wowhead Rogue and Alliance Hunter lists. Done as `forever = false` (Classic Era only,
  new meaning in `C.PresetsFor`): Forever shows ours, Classic Era keeps the only level 60 lists it has, saved sets
  and the gallery shot keep their ids.
- ForeverChanges' level 60 list is pre-raid too and agrees on Darkmantle Cap and Blackstone Ring; it favors proc and
  on-use trinkets (Hand of Justice, Royal Seal of Eldre'Thalas) that rank-gear.py scores as nothing.
- Kept on purpose: Argent Dawn exalted rewards (Medallion of the Dawn, Bracers of Subterfuge), Silithus and
  battleground reputation gear, Dungeon set 2 quest pieces, epic crafts sold at the Auction House (Lionheart Helm).

## Level 50 ready-made sets (2026-12-21, PC, Claude, committed, native review pending)

- 56 presets (`<class>_<spec>_50_<side>`), made the same way as level 40 (rank-gear.py best and `--farm`, both sides
  written out, `rare` picks for epic world drops, relics copied from the level 40 sets).
- rank-gear.py now skips a quest reward with no level of its own when its quest is more than 8 levels above the set
  (Deathmist Wraps and Sorcerer's Gloves from the level 60 'Just Compensation' had topped caster hands at 50).
  Karl asked 2026-12-21 to fix the older sets it questioned: the Horde level 30 Arms, Fury and Enhancement sets take
  Legionnaire's Band for Band of Allegiance (quest level 45), the level 20 Shadow Priest and Destruction Warlock sets
  Black Pearl Ring and Skull Ring for Sacred Band (quest level 29). The Alliance copies keep their own picks.
- ForeverChanges level 50 agrees on most slots (Fury Visor, Taran Icebreaker, Blackstone Ring, the Wrath caster greens,
  Atal'ai Gloves). They pick Diamond Flask and Six Demon Bag; our ranker scores on-use trinkets as nothing.

## Level 40 ready-made sets (2026-12-21, PC, Claude, committed 872b09e, native review pending)

- 56 presets (`<class>_<spec>_40_<side>`, both sides written out, not mirrored) generated from `tools/rank-gear.py`
  best sets, `--farm` runs for the swaps. Karl chose: epic world drops are the main pick with a farmable pick
  (`rare`/`rareBonuses`). The new Include rare world drops box (`RM.rare`, state `RM.rareOn`) starts ticked (Karl,
  2026-12-21: epic first); unticked, the farmable picks take their place. Relics copied from the level 30 sets.
- rank-gear.py now prints ids, quality and bonus ids; `--farm` leaves out epic world drops. Its Forever damage and armor
  tables were missing on this PC and were downloaded into `tools/.cache`.
- Open with Karl: Staff of Jordan (ForeverChanges' caster staff; our data gives it no spell damage), Wyvern Heart Band
  and Gill's Gills (no source in our data), Uldaman's Revelosh pieces (ranked below world "of" greens), no profession items.

## Ready-made sets window (2026-12-17, PC, unreleased, native review pending)

- `RM` in `GearPlanner.lua`; lists in `Cat.PRESETS` (fields in its comment), offered through
  `Cat.PresetsFor(class, faction)`. Opened from the welcome card's gold button and the "..." menu.
  The set shown is an unsaved preview; Track this set saves the player's own copy.
- Karl approved the third welcome button, which replaces his 2026-10-27 "only Create and Import".
- Lists so far: Rogue and Alliance Hunter level 60, and our own level 20 Horde sets (Forever), approved 2026-12-17:
  Druid (Feral DPS, Feral Tank, Balance, Restoration), Hunter (one per spec; check
  Venomstrike's damage in game) and Mage (one per spec). More need permission from foreverchanges.pro or our
  own approved lists: do not copy theirs, or Wowhead's in bulk.
- A swap can plan a random bonus (`swapBonuses`): Mages without Tailoring get greens "of Fiery Wrath" and so on (Karl, 2026-12-17).
- Spec (Karl, 2026-12-17): `Cat.SPECS` and `Cat.SpecOf`; a goal wears its set's spec icon, else the class icon. The
  player's choice is `build.spec` (an id, or false for Any), set from the set card's menu or the "..." menu.
- Art (Karl, 2026-12-17): the DPS set has a cat banner and the Tank set a bear (`B:GearSetArt`); the bear's artist
  is not verified, so it has no credit yet. Tauren Balance and Restoration sets use the Tauren leveling art, which
  a set without its own art already falls back to.

## Gear Planner (unreleased, awaiting in-game review)

- Spec profiles and ranking tool (dev only): see
  [Gear-Planner-spec-profiles-2026-12-17.md](Gear-Planner-spec-profiles-2026-12-17.md).

Read the [database report](Gear-Planner-database-2026-10-19.md) first, including
its October 21 notes.
- `GearData.lua` is generated by `tools/geardb.py` from wago.tools exports of the
  client tables (Era 1.15.9 plus Forever 1.60.1; nothing from Wowhead): 6,740 items
  with a Forever status each, plus `recipes`/`foreverRecipes` (SpellEffect 24,
  SpellReagents, SkillLineAbility). Required skill rank is not in those tables.
- Single-school spell damage (2026-12-17): codes L F N O D M in `GearData.lua`, from ItemSparse stats 84 to 89 and
  aura 13 masks. `Cat.Stat` adds spell power to a school, `Cat.SchoolOnly` does not; the totals add it once. The filter
  offers a class its own schools (`Cat.CLASS_SCHOOLS`). Built with `geardb.py --saved`, which skips the live hotfix
  cache: a plain run also adds seven level 60 items the server has sent since (not added yet, they need sources).
- `GearCatalog.lua`: lookup, slot search, class eligibility, sources, sets,
  `Cat.Recipe`/`Cat.Reagents`. `GearPlanner.lua`: the UI (picker, filters, + Set,
  entrance pins, Fill from equipped, Duplicate, Delete, View in Goals, Edit in
  Gear Planner on the goal page).
- Live Forever launch build 1.60.1.70634 (interface 16001, matches the TOC). 2026-10-27, PC:
  `GearData.lua` rebuilt from it (was beta 70532): 8 Forever items changed item level or
  quality, nothing added or removed. `tools/check.py` passes (113 sessions); synced to `_forever_`.
  Native review in live Forever pending.
- Each client uses its own item data: `GearData.lua` `foreverBlocks` hold Forever's version
  of items it changed (flag 4 Updated in Forever), and Forever stats come from its item-level
  budget table ([sources report](Gear-Planner-sources-2026-10-23.md), 2026-10-23).
- Sources: hand-checked, Library sets, then imported from classic/forever.warcraftdb.com
  (`tools/sourcedb.py` builds `GearSources.lua`; [sources report](Gear-Planner-sources-2026-10-23.md),
  Karl's choice 2026-10-23; he confirmed its terms allow bundling, so it is cleared for release),
  recipes, PvP rank, else Source unknown. The client has no
  loot tables; wowclassicdatabase.com and nexus-devs wow-classic-items are not usable.
  Forever's Encounter Journal is empty (probe 2026-10-23),
  so it is not a runtime source; rerun `/goals ejprobe` once on live Forever.
- Molten Core, Blackwing Lair, Onyxia's Lair and Naxxramas are in `FGT.DUNGEONS`
  with `manual = true`: only planner steps link them (`FGT.LocationTag`).
- October 21 beta review: Usable before 40 keeps the 40+ armor type; ammo sources;
  Hunter-only Quiver slot (planner slot 20, inventory type 27); Materials skips a
  goal's own gear (`IsGear`); unrevealed Forever items stay links; four pre-raid
  quests; `FGT.BagSlots()` (Forever's first bag is slot 31, Era 20); plan for alts
  via a roster picker. Unverified: `SetCustomRace` showing an alt's race.
- Testing: Forever beta closed 2026-10-23. Era (a copy refreshed by
  `sh tools/sync-era.sh`; never a link, see git-machines) is the only native client until live Forever opens; Forever-only behavior stays
  unverified until launch. Beta saves backed up in
  `_classic_beta_/ForeverGoalTracker-backups/2026-10-23`.
- [Enchants](Gear-Planner-enchants-2026-10-23.md) (2026-10-23, PC, unreleased): `GearData.lua` `enchants`/`foreverEnchants`
  (189 Era, 226 Forever) from SpellEffect 53 + SpellEquippedItems + SkillLineAbility
  333 + ItemEffect/ItemXItemEffect; `build.enchants[slot] = spell`; enchant steps
  (`auto.enchant`, `slot`, `onItem`) read `c.enchants` recorded from item links.
  Checks: lua51 109 sessions and LuaLS zero problems. Native review in Era pending.
- [Filters and target level](Gear-Planner-filters-2026-10-23.md) (2026-10-23, PC,
  unreleased): `build.level` (a ceiling; 60 when missing), every wearable armor
  type, stat/type/quality dropdowns, best 25 then Show all, leveling greens and
  item stats in `GearData.lua`. Checks pass; native review in Era pending.
- Library links and Track on its own (2026-10-23, PC, unreleased): see the filters
  report's last section. Checks pass; native review in Era pending.
- 2.16.0 release candidate (2026-10-24, PC): Karl asked to release and confirmed Era is ready; the
  Forever beta is closed, so Forever was not tested (stated in the CHANGELOG). Evidence, the
  LuaLS fix and the package check are in [the candidate record](checks/release-2.16.0-candidate.md).
  Since the planner review: backdrops grounded per race with a drop shadow, the Z sheathe key
  (override binding while the planner is open), weather and ambience on every backdrop
  (`PlannerEffects.lua`, a second copy of the banner particle engine), Set totals and character
  menu fixes. Published 2026-10-24 (`v2.16.0`, commit `992d89b`; [record](checks/release-2.16.0.md)); GitHub release, ZIP and the public CurseForge listing verified; gallery retaken on Era and uploaded (Gear Planner shot added). Next: test live Forever on November 4 (Mac `_forever_` is set up: `sh tools/sync-forever.sh`, see git-machines; PC `_forever_` set up 2026-10-27 the same way, saves not copied), then 2.16.1 and planner gallery shots.
- 2.16.0 prep (2026-10-23): TOC, CHANGELOG, What's new (placeholder date "Oct 23, 2026":
  set the real day), ROADMAP and README are ready; nothing is tagged. Out-of-date reminder
  (`VersionCheck.lua`, prefix FGTVER, shares the version with guild and group, warns once;
  Karl confirmed the message in game with a self-whisper). Still open for release: native
  review of the planner changes, fresh checks on the final commit, performance read,
  gallery and description (publishing reference, items 10 to 14), Karl's authorization.
- [Layout redesign](Gear-Planner-layout-2026-10-23.md) (2026-10-23, locked by Karl; built
  the same day, committed `a64878a`; Karl's live review changes of 2026-10-24 are in its
  last section, committed the same day, not pushed): slot list left, model stage center, My Gear Sets as a
  Materials-style drawer right, item and enhancement pop-outs beside the list. `tools/check.py`
  passes (109 sessions, new layout tests in `gear-planner-tests.lua`); synced to Era. Native
  review in Era pending; Ketho/LuaLS not rerun. Karl: build and test it in Era before 2.16.0.
- Import from Wowhead (2026-10-27, PC, unreleased; Karl reviewed it in Era): sets "..." menu and the
  welcome card's second button (it replaced Start from my current gear, still in the menu as New from
  what I'm wearing). Paste a Classic Gear Planner link, preview, Import as a new set (never into the
  open set). `Cat.ReadWowheadLink` decodes format 4 (read from Karl's Rogue link; layout in its
  comment) and refuses anything else. Window and welcome card share one reversible fade timeline
  (`WI.Go`). Unverified: a random-suffix item and a link with runes or other flags (need sample links).
- Welcome slots (2026-10-27, Karl reviewed in Era): with no set open the picker sets the card aside
  (`ES.Away`), lists gear for the character's level (`NewSetLevel`; the boxes keep their own range,
  `LV.pending`), and a pick starts a "New gear set" with that range (`ES.StartFor`). Switching slots
  keeps the picker solid. WhatsNew.lua's 2.16.0 line still names Start from my current gear.
- Next: more presets (Horde Hunter, other classes), leveling greens under 35,
  nested recipe materials, patterns as steps.
  Karl's weekend idea list, checked against what has shipped, with a suggested order before November 4:
  [backlog](Backlog-brainstorm-2026-10-24.md).

## Current invariants and open work

- Forever hotfix items (2026-11-21, PC, Claude): Karl found Engraved Band (260219, Blackmaw
  Reclamation) missing from the Gear Planner. Forever's server sends many items as hotfixes; the client tables
  wago.tools exports list them with no name or stats. `tools/hotfixes.py` reads ItemSparse and Item rows from
  the live client's `_forever_/Cache/ADB/enUS/DBCache.bin` (layouts 6FCC3191 and 9A2A4834 from WoWDBDefs;
  checked against 1,635 rows also in the tables: identical except 3 real hotfix changes). `geardb.py` merges
  them over the tables and saves them to `tools/forever-hotfixes/` (committed) so a machine without that
  cache builds the same data. Season of Discovery ids 200000 to 249999 from hotfixes are ignored (the server
  also sends Inquisition gear and test items). `GearData.lua` rebuilt from build 71037 with hotfixes: 9,687
  to 10,721 items (about 960 new Forever items, most of the new rings), 4,092 Classic items now revealed in
  Forever (flag 0 to 1), foreverBlocks 819 to 1,997 (Forever's server stats differ from Era's on many items).
  Rerun `python3 tools/geardb.py` after playing live Forever on a new build to pick up new hotfixes.

- Release 2.18.1 (2026-11-11, PC, Claude): Karl authorized publishing ("Yes, 2.18.1"); tag `v2.18.1`
  ([record](checks/release-2.18.1.md)). Native review of the charger, weapon labels and My Goals default is still pending.
  Description's latest releases list still needs 2.18.0 and 2.18.1. Still flagged for Karl: Teebu's Blazing Longsword is
  "confirmed" but missing from Forever's database; Frostguard, Sword of Zeal, Jin'do's Judgement and Mograine's Might are
  "confirmed" without Forever loot data. Also shipped: `forever = "confirmed"` on hypnotic_blade, illusionary_rod,
  cruel_barb; `forever = "listed"` on 41 weapons with a Forever item page; My Goals Show starts on "me" (Core.lua,
  Rail.lua `FilterOn`).

- Forsaken Charger and Forever re-check (2026-11-11, PC, Claude, released in 2.18.1): new goal
  `mount_forsaken_charger` (Horde Undead Paladin, Forever only) from Wowhead quests 97174 to 97179; the rest of
  the chain (97180 to 97187 return nothing) is not revealed, so the last step ticks from owning "Forsaken Charger".
  When the missing quests appear, insert them before that step with a progress remap. Re-check of the other
  Forever unknowns via forever.warcraftdb.com (Wowhead returned 403 after the quest scan): Violet Sorcerer's
  Sandals, Rotmender's Garb and Gloves and Pattern: Stormcloth Gloves now have sources; Taldramir, Partners in
  Crime, Krol'dok, Defias Enforcer's and the other five Stormcloth patterns are unchanged. check.py passes;
  synced to Forever. Native review pending (no banner art yet: the goal uses fallback art).

- Release 2.18.0 (2026-11-09, PC, Claude): Karl authorized publishing; tag `v2.18.0` ([record](checks/release-2.18.0.md)). It shows Welcome back
  once to players with goals. Gallery shot of the preview and the description's latest releases list are still to do.
  Karl confirmed in live Forever: drawer fade, open-drawer tooltip, blank cards gone. Not in this push: Codex's realm-hiding edits in
  Core.lua, GearSources.lua, the eye icon files and the CurseForge drafts. The blank cards came from `LayoutLibrary` hiding and
  reshowing every card in one pass (contents reported not visible inside a visible card): only cards leaving the list are hidden now.

- Goal Library preview (2026-11-09, PC, Claude, committed, unreleased; Karl chose the banner header on the
  [mockup](https://claude.ai/artifact/8sUDgZVUzydaYotm9FqMNt)): `LibraryPreview.lua`, a read-only drawer opened by clicking a
  card (same width, pace and small-window overlay as Materials). Hooks in Core.lua: `LF.ToggleGoal`, `LF.CardClick`,
  `LF.PaintSelection`; `FGT.TrySetOn` in ItemTooltips.lua. `tools/check.py` passes (new `library-preview-tests.lua`);
  synced to Forever. Native review pending; needs a full restart (new Lua file and the cards' hover icon, `preview-plus-white`).

- Art matching plan and work order (2026-10-29, PC, Claude; Karl locked the picks in commit `5abd851`): **Codex, start
  with [the plan](Art-matching-plan-2026-10-29.md) (or its `.html`, which has thumbnails): "Codex: start here" is the
  work order.** 151 banners in 19 batches of 8, P1 goal banners first, all to be installed before Nov 4 (live Forever test;
  new textures need a full restart). Karl approves each batch's review sheet before install; Claude verifies each batch
  (`python tools/art-plan.py verify <ids>`, then `python tools/check.py`) and is the only one to mark a row `verified`.
  Skip the 22 low-res rows and 2 blocked rows; Karl is finding larger files (`art-plan.py swap`). Progress is
  `reports/art-plan/status.json`, changed only through `tools/art-plan.py`; the page rebuilds with `art-plan.py build`.
  [Goal-art-checklist.html](Goal-art-checklist.html) stays the record of what is installed and mapped: it now has rows for
  the 15 new Library goals and shows each planned source image; update it per banner as `reports/reference/artwork.md` says.

- Art batch 1 (2026-10-29): Karl approved A001, A003, A004, A005, A006, A007, A009 and A010; eight banners installed and synced to Era, with checklist and Lua checks updated. Claude verification and full-restart native review remain pending.

- Art batch 2 (2026-10-29): Karl approved A012, A014, A015, A016, A017, A018, A019 and A021; eight banners installed and synced to Era, with checklist and Lua checks updated. The duplicate raid_barrow build entry was removed to preserve its approved source. Claude verification and full-restart native review remain pending.

- Art batch 3 (2026-10-29): Karl approved A022, A024, A025, A027, A028, A029, A030 and A031; eight banners installed, including the corrected second Ice Barbed Spear review. Karl confirmed A028's selected card art despite its printed title. Claude verification and full-restart native review remain pending.

- Art batch 4 (2026-10-29): Karl approved A032 through A038; seven banners installed, including the A035 card art he confirmed. A039 needs no new banner because Exalted: Zandalar Tribe already shares the Hakkar raid_zg banner. Claude verification and full-restart native review remain pending.

- Art batch 5 (2026-10-29): Karl approved A041, A042, A043, A044, A045, A047 and A048; seven banners installed. A040 needs no new banner because Shadowforge Key already uses the key_ubrs image. Claude verification and full-restart native review remain pending.

- Art batch 6 (2026-10-29): Karl approved A049 through A055; seven class banners installed. A056 needs no new banner because female Human Warlock already uses the Alliance Warlock image. Claude verification and full-restart native review remain pending.

- Art batch 7 (2026-10-29): Karl approved all eight class banners, selecting A058 v1 and A063 v2. A057, A058 and A060 through A065 are installed. Claude verification and full-restart native review remain pending.

- Art batch 8 (2026-10-29): Karl approved A066 through A073, with A070 v2. Eight Orc class banners are installed. Claude verification and full-restart native review remain pending.

- Art batch 9 (2026-10-29): Karl approved A075 through A082. Eight Tauren and Troll class banners are installed. Claude verification and full-restart native review remain pending.

- Art batch 10 (2026-10-29): Karl approved A083, A085 through A089 and A091, selecting A083 v3 and A086 v2. Seven banners cover eight Troll and Undead class slots; A084 already has mapped art and was left untouched. Claude verification and full-restart native review remain pending.

- Art batch 11 (2026-10-30): Karl approved A092 v3, A093 v1, A094 v1, A095 v1, A098 v1 and A099 v2. All six are installed and synced to Era; A092 serves male Undead Warrior and Paladin. `art-plan.py verify` for these six and `tools/check.py` pass. A097 is blocked after Karl rejected the final staff revision; it remains uninstalled. A096 is blocked because it already has mapped art. Claude status marking and full-restart native review remain pending.

- Art batch 12 (2026-10-30): Karl approved A100, A101, A104, A105 v2, A106 v2, A107 and A108. Seven Tier 1 and Tier 2 set banners are installed and synced to Era; A107 uses the corrected Horde Undead male target after the art plan was retargeted. `art-plan.py verify` for all seven and `tools/check.py` pass. A102 remains blocked. Claude status marking and full-restart native review remain pending.

- Art batch 13 (2026-10-30): Karl approved A109, A111, A112, A113, A114 v4, A115 and A116. Seven Tier 2 and Tier 3 set banners are installed with character-specific mappings and synced to Era; A110 remains blocked. `art-plan.py verify` for all seven and `tools/check.py` pass. Full-restart native review and Claude status marking remain pending.

- Art batch 14 (2026-10-30): Karl approved A117, A118, A120, A122 v2, A123 and A124. Six scenes cover eight Tier 3 and dungeon set targets, including both Dungeon Sets 1 and 2 for Tauren Hunters and Human Mages, and are synced to Era. A119 and A121 are blocked, with A121 unsuitable at banner size. `art-plan.py verify` for all eight targets and `tools/check.py` pass. Full-restart native review and Claude status marking remain pending.

- Art batch 15 (2026-10-30): Karl approved A125, A127, A132, A133 v3, A134 and A136. Six Dungeon Set 1 and 2 class banners are installed with class and faction variants and synced to Era. `art-plan.py verify` for all six and `tools/check.py` pass. A128 and A131 remain blocked. Full-restart native review and Claude status marking remain pending. See `image-tests/batch-15-2026-10-30.md` for source and review picks.

- Art batch 16 (2026-10-31): Karl approved A137, A139, A141, A142 v6 and A146 v1 with the longer crystal blade. Five banners are installed and synced to Era; A146 serves the Mage, Priest and Warlock AQ cloth set goals. `art-plan.py verify` for all five and `tools/check.py` pass. A138, A143 and A145 are blocked, with A145 rejected after the agreed final sword-tip attempt. Full-restart native review remains pending. See `image-tests/batch-16-2026-10-31.md`.

- Art batch 17 (2026-10-31): Karl approved A150, A151, A152, A154 and A155, explicitly choosing A155 v1. Five Alliance PvP class set banners are installed with race and sex specific variants and fallbacks, and synced to Era. `art-plan.py verify` and explicit resolver checks for all five, plus `tools/check.py`, pass. A147 through A149 remain blocked; A153 is skipped for low resolution. Full-restart native review remains pending. See `image-tests/batch-17-2026-10-31.md`.
- Art batch 18 (2026-10-31): Karl approved A156 through A163, explicitly choosing A160 v3 and A162 v3. Eight banners are installed in this checkout with race and sex specific variants. `art-plan.py verify` and `tools/check.py` pass; checklist thumbnails rebuilt. The separate Era copy was not synced because this checkout has unrelated concurrent edits; native review needs a full restart for replaced textures. See `image-tests/batch-18-2026-10-31.md`.
- Art batch 19 (2026-11-01): Karl approved and installed A164, A165, A167, A169 v2 and A170 v1. A169 v2 restores the source's hooked dagger. All five pass `art-plan.py verify` and `tools/check.py`; checklist thumbnails rebuilt. A166 and A171 remain blocked, and A168 remains skipped for low resolution. Native review needs a full restart. See `image-tests/batch-19-2026-11-01.md` and `Media/final-images/review-sheets/batch-19-review.jpg`.

- Art batches 20 to 23 queued (2026-11-02, Karl's last sourcing pass before release): Karl added about 360 cards named race-sex-class-phase (ph1 to ph4 leveling and dungeon gear, ph5 Tier 1, ph6 Tier 2, ph7 Tier 3 or PvP). Batch 20 and 21 re-source 15 rows that were skipped as low-res (A002 and A020 now use the new Blastershot Launcher and The Shatterer cards; A008, A011, A013, A023, A026, A046, A059, A074, A090, A103, A126, A130, A135, A140, A144, A153; the plan row now points at the full-size card). Batch 22 and 23 add A176 to A186: female Gnome Rogue, Orc Hunter and Troll Warrior leveling, Aegis of the Blood God, Elemental Mage Staff, Elementium Reinforced Bulwark, female Human Tier 3 Warrior, male Orc Warlord's Regalia Mage, Cruel Barb (the goblin with the raised sword, from weapon-cutlace-blade.png), Undead Paladin Dungeon Sets 1 and 2 (A184 and A185 share a wide hero shot, crop to 4:3). Nothing is installed. 50 slots stay without art; the checklist's Still missing section lists each with its closest image. Cards sit in `Media/artwork`; the Downloads originals moved to `Downloads/_cards-copied-to-artwork-2026-11-02/`; see `reports/art-plan/downloads-intake-2026-11-02.md`.
- Art batch 20 (2026-11-02): Karl approved A011, A013, A023, A026, A046, A059, A074 and A090. Eight 1200 x 900 masters and runtime banners are installed, mapped and listed in the checklist; A026 uses the Fading Glow wand card and A046 gives female Dwarf Rogues their own banner while preserving the male fallback. Claude verification and full-restart native review remain pending. See `image-tests/batch-20-2026-11-02.md`.
- Art batch 21 (2026-11-02): Karl approved A008, A103, A126, A130, A135 v4, A140, A144 and A153. Eight 1200 x 900 masters and runtime banners are installed and mapped; A130 shares one banner across both Rogue dungeon sets and A135 across both Warrior dungeon sets. Existing set fallbacks remain. Claude verification and full-restart native review remain pending. See `image-tests/batch-21-2026-11-02.md`.
- Art batch 22 (2026-11-02): Karl approved and installed A176 to A183. Eight 1200 x 900 masters and runtime banners are installed, mapped and listed in the checklist. The A178, A180 and A183 source cards were used with Karl's confirmation despite their title or figure mismatches. Existing character fallbacks remain. Claude verification and full-restart native review remain pending. See `image-tests/batch-22-2026-11-02.md` and `Media/final-images/review-sheets/batch-22.jpg`.
- Art batch 23 (2026-11-02): Karl approved and installed A002, A020 and A184 to A186. Five masters and runtime banners are installed, mapped and listed in the checklist. A184 and A185 both use A185 v1; Cruel Barb uses approved v2 with the ship background and blade opening. Claude verification and full-restart native review remain pending. See `image-tests/batch-23-2026-11-02.md` and `Media/final-images/review-sheets/batch-23.jpg`.

- Banner art untangle (decided 2026-10-28 with Karl: after launch, as 2.17.x, not before November 4): banner choice
  in Core.lua is spread over about 100 order-dependent assignments (collection art copied to children, the PvP shared
  loop, dedicated overrides, `factionArtPaths`, race/class/sex variants), and the checklist hand-copies it (`RC_ART`,
  `SETPIC`, statuses), so the two drift. Plan: one declarative table per goal (images with faction, race, class and
  sex, or "borrows X") read by both the resolver and the checklist. Until then add art the usual way. Art priority
  for borrowed rows: the leveling classes first (now shown by the welcome hero, the empty view and gear sets), not
  the 16 armor sets sharing a dungeon, AQ or Hyjal scene.
- Gear set goal art (2026-10-28, PC, Claude, uncommitted, unreleased; Karl's order): `B:GearSetArt` in Core.lua picks
  the weapon's Library reward goal art (Hunters: ranged first), then the Library armor set with the most pieces (2+),
  then the owner's race/class leveling art, then `B.factionArt` (the Hyjal faction banners, Karl approved 2026-10-28), then shared
  art. Only a goal's own banner counts (`B:OwnArt`; the shared PvP/leveling art is skipped). `ResolveArt(id, who)`
  takes an optional character context. check.py passes; synced to Era; native review pending.
- Empty My Goals copy (2026-10-28, PC, Claude, uncommitted): two states keyed by `DB.hadGoals` (set in SelectGoal,
  saved by demo mode). First visit: "Name, let's find your first goal", Help me get started. Cleared list: "Name, your
  list is clear", progress-is-saved line, Find my next goal. Both get a quiet "Plan my gear" text link; the + card
  uses the UI kit's `plus.tga` and reads "Choose your first goal" (cleared: "Choose your next goal"); no goal count
  (Karl: a big number feels overwhelming). Existing players with an empty list today see first-visit copy once. Native review pending.
- My Goals Filters bar (2026-10-28, PC, Claude, uncommitted; Karl chose "everything folds"): Rail.lua `R.bar`
  (sliders icon, "Filters", count "N goals" or gold "N of M", chevron) heads the list; Show, Sort/Clear, Search and
  Hide completed fold under it (`R:SetFilters`, saved as `DB.listFiltersOpen`, folded by default, 0.22 s ease in
  Full). Header height: HEAD_SHUT 32, HEAD_OPEN 130; the rail keeps HEAD 104 (folding the list now also eases the
  cards' top). The rail's filter card always shows every control. Native review pending.
- Goal card density (2026-10-28, PC, Claude, uncommitted): Settings > My Goals list > Goal cards (`cardDensity`,
  "compact", the default since Karl's 2026-10-28 review, or "comfortable"; Karl chose Settings over the Filters bar; the empty view's + card follows it). `FGT.StyleGoalRow` lays a card out:
  compact is 48 tall (`FGT.ROW_H_COMPACT`), 32px icon, name, then the label with " · N%", the bar a 4px line on the
  card's bottom. Both: no empty bar before a goal starts (comfortable shows "Not started"), the faction watermark only
  on the selected or hovered card. Rail.lua `R:Density` narrows the folded rail to 80 for compact. No automatic tip
  (Karl: Compact is about height, the rail about width); announce it in What's new. Native review pending.
- New Library goals (2026-10-28, PC, uncommitted): `unstoppable_force` (AV Exalted, unverified in game),
  `might_of_menethil` (Kel'Thuzad), `sulthraze` (Zul'Farrak, combine step).
- Five weapon banners approved and installed 2026-10-28: Might of Menethil, Sul'thraze,
  Fiery War Axe, Vis'kag the Bloodletter (Karl chose the first review with the person),
  and The Unstoppable Force. Masters, BLPs, resolver, manifest and artwork checklist
  updated and synced to Era. Offline checks pass; full game restart and native visual review pending.
  [Record](image-tests/five-weapons-review-2026-10-28.md).
- Approved and installed 2026-10-29: The Immovable Object, Wand of Biting Cold, Mass of McGowan and Twig of the World Tree. Karl approved Twig v4 with spikes added to the original wrapped wooden head. [Record](image-tests/four-items-review-2026-10-29.md). Full game restart and native review pending.

- Empty My Goals redesign (2026-10-27, PC, Claude, committed, unreleased): the leather book and cobwebs
  are gone. Right panel: the character's `allclasses` banner at 45% (as the welcome hero), left-aligned
  "Race Class · Level N", "Name, what's next?", one line, Help me get started (comet). List: a "+" card
  (Goal Library) where the first goal goes and one faint card. `FGT.emptyUI` in Core.lua; test
  `tools/empty-tracker-tests.lua` replaced `empty-book-tests.lua`. The overall bar stays visible when empty
  (Karl's earlier decision, `71641d9`). `Media/empty-book-*` and `empty-bg` are now unused but kept until
  Karl approves deleting them. check.py passes; synced to Era; native review pending.

- Welcome redesign (2026-10-27/28, PC, Claude, committed, unreleased; mockups on Karl's "Welcome Pop-up
  Concepts" canvas, concepts A and E). Core.lua welcome wizard: step 1 is the first-load hero (the
  character's `allclasses` banner via `FGT.goalBanner:ResolveArt`, greeting, Help me get started with the
  comet, Browse N goals, Plan my gear); step `"back"` is Welcome back (progress, the three goals closest
  to done over the first of them with a banner, Keep going with the comet, Find my next goal; "Up next"
  wording when nothing has progress; Next lines are plain text). Art at 45%, fading in after the card,
  with top and bottom shades, the goal page's clouds (Ambience `A.Build`, fade-left mask, 9%) and the
  artist credit. Icons (Codex): `help-get-started`, `browse-goals`, `plan-my-gear-helm`; hover lift,
  grow and tilt (`W.IconMotion`). Welcome back opens once per feature version (`DB.welcomeBackVersion`,
  major.minor) for players with goals; new players get only the first load. Test: `/goals welcome`,
  `/goals welcome back`. Karl reviewed both in Era 2026-10-28. check.py passes (new scenario); LuaLS
  clean for Core.lua. Not in CHANGELOG/What's new yet.

- Forever Hyjal faction banners approved and installed 2026-10-27: set_forever_raid_alliance retains the existing image; set_forever_raid_horde uses the mirrored Horde scene, shared by all nine class goals. Original 34.4 MB source preserved; 722 KB working copy succeeded after two network failures. Full restart and native review pending. [Record](image-tests/forever-hyjal-factions-2026-10-27.json).

- Scarlet Crusade banner v4 approved and installed 2026-10-27: smooth ivory pointed spikes on image-left shoulder only. Full game restart and native review pending. [Record](image-tests/scarlet-crusade-ivory-review-2026-10-27.json). Ancient Bone Bow, Annihilator (axe head upward) and Azuresong Mageblade also approved and installed 2026-10-27; full restart and native review pending.

- Four weapon banners approved and installed 2026-10-27: Widow's Remorse, The Lobotomizer, Demonslayer, and Claw of the Black Drake. Neutral masters and runtime textures validated; full game restart and native review pending. [Record](image-tests/weapons-widow-lobotomizer-demonslayer-claw-review-2026-10-27.json).

- Alliance Dance banner approved and installed 2026-10-27; Dance now has dedicated artwork for both factions. Full game restart and native visual review pending. [Record](image-tests/dance-alliance-review-2026-10-27.json).

- Approved and installed 2026-10-27: treasure chests, all eight cloth donation goals, and Horde Dance banners. Source card credits retained for cloth and dance. Lua 5.1 checks passed; full game restart and native visual review pending. Record: [installation](image-tests/goals-chests-cloth-dance-review-2026-10-27.json).

- New goal artwork (2026-10-26, PC): Karl's renamed source images are in `Media/artwork`. The high-confidence
  matches for the goals added that day are in [the mapping](Artwork-goal-mapping-2026-10-26.md): Codex can use
  the named file as the source for each goal's banner. Nothing is installed; unmatched files are listed there.

- Progress bar redesign (2026-10-26, PC, locked by Karl, unreleased, committed 2026-10-26):
  [decision record and build status](Progress-bars-2026-10-26.md). New `Bars.lua` before Core.lua.
  Karl reviewed the bars in Era and approved the depth, tip, hover and tooltip passes. Checks pass;
  LuaLS last run before those passes. `/goals perf` with several goals open is still pending.

- Horde Prophecy installed 2026-10-26 from approved `horde-prophecy-review-v1.png`.
  Dedicated Horde Priest Tier 1 texture rebuilt; existing faction mapping retained.
  Alliance keeps its portrait. Full game restart needed; native review pending.

- Weapon backgrounds installed 2026-10-25: twenty approved weapon banners, exact
  grayscale masters, BLPs, goal mappings and eight verified artist credits. Glacial
  Blade has a dedicated PvP art override. [Installation record](image-tests/weapon-background-reviews-2026-10-25.md).
  Native appearance awaits a full game restart. Artwork preference: remove visible
  watermarks/signatures from derivatives and credit verified artists on the goal.

- **Completed 2026-10-26: all 11 weapon banners approved and installed.**
  Full game restart and native visual review remain pending. All originals are
  tracked in `Media/artwork`. Reviews, prompts and installation records are in
  `reports/image-tests/*-review-2026-10-26*.json`. Exact neutral masters, runtime
  textures and the full Lua 5.1 suite passed. Included in the authorized session sync.

  | Goal id | Image |
  |---|---|
  | `ashkandi` | `weapon-ashkandi.png` (approved and installed 2026-10-26) |
  | `destiny` | `weapon-destiny.jpg` (approved and installed 2026-10-26) |
  | `maladath` | `weapon-maladath.jpg` (approved and installed 2026-10-26) |
  | `hungering_cold` | `weapon-hungering-cold.jpg` (approved and installed 2026-10-26; alternate `weapon-hungering-cold-2.png` preserved) |
  | `rod_of_the_ogre_magi` | `weapon-rod-of-the-ogre-magi.jpg` (approved and installed 2026-10-26) |
  | `shadowstrike` | `weapon-shadowstrike.jpg` (approved and installed 2026-10-26) |
  | `silent_fang` | `weapon-silent-fang.png` (version 3 approved and installed 2026-10-26) |
  | `spinal_reaper` | `weapon-spinal-reaper.jpg` (approved and installed 2026-10-26) |
  | `staff_of_dominance` | `weapon-staff-of-dominance.png` (approved and installed 2026-10-26) |
  | `staff_of_the_ruins` | `weapon-staff-of-the-ruins.jpg` (approved and installed 2026-10-26) |
  | `sword_of_zeal` | `weapon-sword-of-zeal.jpg` (approved and installed 2026-10-26) |

  `maladath` and `hungering_cold` are new Library goals added 2026-10-25 (Library.lua,
  Filters.lua).

- Safe chat links are implemented: EventRegistry plus secure legacy post-hook,
  no replacement of SetItemRef. The earlier replacement bug is not an open code
  task; native behavior still needs review when related code changes.
- Visible fonts are native Warcraft; Cinzel Bold supplies hidden tab metrics.
  Materials is per goal; defaults are show-done off, bars on, alts on.
  Forever dependency table is empty by default; testlocks is only a preview.
- README.md and the description draft contain the approved final disclaimer.
  README.txt retains the obsolete sentence. Defer correction to scoped copy work.
- Raid entrance confirmation in Forever remains incomplete. `/goals entrances`
  supplies native data for investigation, not verified locations by itself.
- The [October 15 gallery review](CurseForge-gallery-2.15.0.md) requires a map-view
  retake (pin but no map) and notes the Materials shot predates the Dwarf artwork
  fix. It confirms Settings shows 2.15.0; older 2.14.0-shot reminders are stale.
- Confirm public release/store/gallery state only when that work is requested.
  Do not replay old "next session" tasks or treat archived feature proposals as
  approval. Karl's current task determines priority.

## Validation and this handoff

The [2.15.2 release record](checks/release-2.15.2.md) reports zero Ketho/LuaLS
problems with annotations loaded and 106 Era/Forever runtime scenarios. Gear
Planner commits since then are covered only by `tools/check.py` runs recorded in
its reports; fresh full checks and native review are required before 2.16.0.

Instruction restructuring is local, uncommitted and unpushed at handback by Karl's
request. No addon code, artwork or release metadata changes are part of it.
See [preservation and validation](instruction-preservation-2026-10-16.md) only when
auditing the restructuring, not as an extra startup requirement.
