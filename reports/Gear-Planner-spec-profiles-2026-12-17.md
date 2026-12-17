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

## Applied (Karl approved 2026-12-17)
- Balance: Battlesmasher of Magic (15224, roll 12917) + Defective Samophlange (274743); without
  Leatherworking, Scouting Tunic of Magic (6584) and Pagan Britches of Magic (14165), roll 12734. 80% -> 92%.
- Fire: Militant Shortsword of Magic (15211, roll 12917) + Pulsating Hydra Heart (5183). 89% -> 91%;
  fire damage without Tailoring 67 -> 89.
- Arcane: Militant Shortsword of Magic + Defective Samophlange kept. Arcane without Tailoring 67 -> 81 (86%).
- Frost unchanged (Coldspire Staff). Off hands stay items without a random roll on purpose.

## Known limits
- Classic data gives some caster weapons attack power (The End of Dreams A305), which skews Classic melee
  ranking; check the GearData attack power source before using Classic rankings.
- Weights are estimates; check a few against in-game tooltips/damage before trusting small gaps.
