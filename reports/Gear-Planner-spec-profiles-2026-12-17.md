# Spec profiles and gear ranking (2026-12-17, PC, dev tools only)

Karl asked for a core profile per spec (what it cares about, as stat weights) on Forever and Classic,
so ready-made sets per level band can be drafted from rules instead of rechecked by hand.

## Files
- `tools/spec-profiles.lua`: 28 specs keyed by class and `C.SPECS` id. Role (physical, spell, heal, tank),
  weapon setup, schools, sustain notes, Forever/Classic differences. `P.Weights(class, spec, level, client)`
  returns weights in one unit per role (1 attack power, 1 spell damage, 1 healing, 1 Stamina for tanks).
  Nothing in the addon loads it yet.
- `tools/rank-gear.py CLASS spec level [--client classic] [--faction Alliance] [--rolls] [--prof] [--compare preset]`:
  best items per slot with percent of the slot's best, a best whole set, and a preset's score against it
  (`--compare` turns on profession items, since the sets use them).

## Rules used
- Attack power per Strength/Agility: the game's ChrClasses table (Forever 1.60.1). Warrior and Rogue get 2
  ranged attack power per Agility there, not 1 as one guide says.
- 14 attack power = 1 weapon DPS on both clients. One claim of "1 DPS per 3.5" was not found in any page read.
- Forever: Cat and Bear attack with the weapon's DPS (Blizzard, Sep 30); hit and crit are one stat for
  spells and attacks; Stamina gives 15 health. Survival Hunter is melee on Forever.
- Agility per 1% crit at 60: Rogue 29, Hunter 53, others 20; Intellect per 1% spell crit about 60;
  scaled down in proportion to level below 60 (estimate).
- The worth of 1% crit/hit: 1% of a typical character's damage at that level (estimate, `BASE` table).
- Weapon DPS and armor: Classic's ItemSparse has them; Forever's are worked out from ItemDamage*/ItemArmor*
  tables (copied into tools/.cache), which match Classic on 98% or more of shared items.
- Not scored: trinket Use/Chance on hit effects, set bonuses, procs (Venomstrike's poison).
- Sources: Blizzard dev notes repost (us.forums.blizzard.com/en/wow/t/major-class-final-tuning/2399448),
  warcrafttavern.com/forever/guides/stats, rankedboost.com/world-of-warcraft/forever/stats,
  method.gg itemization article, wowhead Forever Retribution stat page. Icy Veins refuses automated reads.

## First results (Forever, Horde, level 20, not applied)
- Balance: current set 80% of the best (random rolls and professions on). Biggest gap is the weapon:
  Battlesmasher of Magic 20.8 vs Rhahk'Zor's Hammer 9.8, plus "of Magic" greens in several slots.
- Fire Mage: 89%. Hook Dagger of Magic and Pulsating Hydra Heart over Crescent Staff.
- Marksmanship: 91%. Ranger Bow scores over Venomstrike, but the poison proc is not scored.
- Feral DPS: weapon DPS dominates on Forever (Smite's Mighty Hammer), as the Cat rule says.

## Applied, then corrected (2026-12-17)
- First pass put "of Magic" one-handers in Balance, Fire and Arcane. Wrong: on Forever the server gives
  caster weapons spell damage that the client tables lack, and lowers their weapon damage (seen in game on
  foreverchanges.pro item pages): Crescent Staff +26 (15.2 DPS), Staff of the Blessed Seer +27 (15.7),
  Evocator's Blade +27 (10.9), Quilboar Toothpick +16 (8.1). rank-gear.py has these four as overrides.
- Now Balance, Fire and Arcane hold Crescent Staff (Leaders of the Fang). Balance keeps the "of Magic"
  chest and legs swaps without Leatherworking. Frost keeps Coldspire Staff.
- Fixed in the database (geardb.py, forever_stats): Forever's ItemSparse Flags_4 marks spellcaster weapons.
  0x200: damage and healing = 2 x the item level's top budget (RandPropPoints, slot 0, by quality).
  0x400: healing = 3.72 x that budget, damage a third of it. 0x100 alone: one school's damage, already a stat.
  Green and blue only (Twisted Bough, epic, shows none in game). Fitted to 12 weapons seen in game; 10 exact,
  the two Blackfathom Deeps ones (Staff of the Blessed Seer, Evocator's Blade) come out 28 against 27.
  174 items changed, spell damage and healing only. In game these weapons hit softer than the damage tables
  (about 74% two-hand, 66% one-hand); rank-gear.py applies that, GearData has no weapon damage.

## ForeverChanges comparison (level 20, Horde, read by hand 2026-12-17)
- Agree: Feral DPS weapon (Smite's Mighty Hammer), Frost (Coldspire Staff), Hunter bow (Ranger Bow over
  Venomstrike) and Bronze Dory, caster staff.
- Tank: they pick Rakzur Club; our tool ranks it 99% of the best, Crescent Staff lower once its in-game DPS is
  used. Open for Karl.
- Balance: they count Arcane only ("Starfire and Moonfire do the damage at this level"); our profile splits
  Nature 55 / Arcane 45. Not adopted without checking Wrath's use at 20.
- Restoration: they put Intellect first and Spirit lower (no in-combat regen talent yet at 20); our profile
  weights Spirit 0.45. Worth lowering.
- Hunter: Intellect adds no damage before Careful Aim; matches our low Intellect weight.

## Known limits
- Classic data gives some caster weapons attack power (The End of Dreams A305), which skews Classic melee
  ranking; check the GearData attack power source before using Classic rankings.
- Weights are estimates; check a few against in-game tooltips/damage before trusting small gaps.

## Weights reviewed against GearQuest Forever (2026-12-22)

- Compared per spec with GearQuest Forever 1.5.4's scoring table. Its numbers were a prompt to check ours, not copied.
- Marksmanship, Forever: Careful Aim gives attack power equal to 100% of Intellect at 5 ranks (from level 15), so
  1 Intellect adds 1 attack power (0.12 before, 1.12 now). Assumes the talent is full by level 20.
- Holy and Discipline Priest, Forever: Meditation keeps 50% of mana regeneration while casting (Discipline, from level
  20); Spiritual Guidance adds 25% of Spirit as healing (Holy, from level 30). Spirit was 0.25 at every level; now
  Holy 0.25, 0.5, 0.7 and Discipline 0.25, 0.6, 0.6 at levels 20, 40, 60. The talent amounts are in the client tables;
  the weights are estimates, kept below Intellect.
- Protection Warrior: 1% hit is 3, 4, 5 at levels 20, 40, 60 (3 before). Flat threat is lost on a miss. Estimate.
- Classic Era weights change only for that Protection Warrior hit value.
- rank-gear.py no longer offers thrown weapons to ranged Hunters (Sharpened Cutlery had topped the ranged slot).
- Beast Mastery, Forever: 67% of Beast Mastery builds take Careful Aim (talentsforever.com), but a leveling build gets it
  at 53 to 57, so Intellect adds attack power from level 57 only (1.12), and stays 0.12 before.
- Survival, Forever: one full build (wowforeverbuilder.com, 0/20/31) has Careful Aim by level 49 and Lightning Reflexes
  (15% Agility) by 58, so Intellect adds 1 attack power from 49 and Agility counts 15% more from 58. Levels 50 and 60
  still score 100% or more; only the level 20 sets changed. Wingblade stays for Horde (a sure quest reward).
- Level 20 Beast Mastery sets reworked from Intellect to Agility and attack power.
- Level 20 Marksmanship sets reworked for Intellect: 98% of the best set on both sides (95% before, Horde). Venomstrike
  stays: Ranger Bow scores 8 points more, but it is a rare world drop and the poison is not scored.
