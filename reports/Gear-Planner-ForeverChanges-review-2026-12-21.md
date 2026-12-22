# Gear Planner: ForeverChanges review of the level 40, 50 and 60 sets (2026-12-21, PC, Claude)

Karl asked for a full ForeverChanges review of every class and spec at levels 40, 50 and 60. ForeverChanges
(foreverchanges.pro/bis/level-N/<class>/<spec>) was read by hand, one page at a time, as a second opinion: we did not
scrape it and did not copy its lists. Each of their slots was scored with our weights (`tools/rank-gear.py`) beside our
pick for that slot. Where the two differed, the cause was traced to one of three things: our data, our weights, or a
real difference of opinion.

## What the review found in our data (fixed)

Most of the large disagreements turned out to be our data, not taste:

- **Forever equip amounts read as 1.** Forever keeps the amount of an equip bonus in `EffectBasePointsF`, which
  geardb.py did not read. Every Forever-changed equip bonus came out as 1. For example:
  - Cleansed Vilebranch Medallion and Rune of the Guard Captain now show 42 attack power, not 2;
  - Counterattack Lodestone now shows 30, not 1;
  - Briarwood Reed now shows 15 spell power, not 2;
  - Warlock's Royal Seal now shows 18, not 1.
  
  This is why our trinkets looked nearly worthless next to ForeverChanges' picks.
- **Epic caster weapons lacked Forever's hidden spell power.** The server's spellcaster weapon bonus applies to epics
  too:
  - Headmaster's Charge and Hand of Edward the Odd show 91 in game (our rule gives 90);
  - Staff of Jordan shows 60.
  
  Twisted Bough and Glowing Brightwood Staff still show none. The rule now covers these epics. As a result, Staff of
  Jordan is our level 40 caster staff (it was ForeverChanges' pick), and Hand of Edward the Odd is in the caster sets
  at 60.
- **Mana every 5 seconds was never counted.** Forever stat 43 (434 items) and the Classic aura 85 were dropped. It is
  now its own stat ("Mana per 5 sec", code `m`) in the stat filter and set totals. Its weight is tied to each spec's
  Intellect weight: ×2.5 for healers, ×2 for others, none for tanks. This lifted Priestess Cloak, Padre's Trousers and
  Mantle of Lost Hope into the healer sets, where ForeverChanges already had them.
- **A bonus listed twice counted twice.** Briarwood Reed's second copy only works in swamps, so identical equip
  effects now count once.
- **Forever's raid crafting material was not blocked.** Malleable Essence of Nature (disenchanted from Hyjal Summit and
  Barrow Deeps items) now counts as a raid material. 23 level 60 picks were crafts that need it, which our pre-raid
  rule says to leave out. They are gone.

## Changes to the sets

The sets were ranked again with the fixed data and rewritten (counts against commit b214354):

| Level | Sets changed | Slot changes | Farmable `rare` changes | Swap changes |
| --- | --- | --- | --- | --- |
| 40 | 22 of 56 | 69 | 10 | 3 |
| 50 | 17 of 56 | 45 | 4 | 3 |
| 60 | 28 of 56 | 123 | 7 | 7 |

The Alliance Shaman level 40 sets keep their hand-set `[18] = false` swap.

## Relics

Relics are spell effects, so our scoring gives them 0. Each Forever relic's tooltip was read on ForeverChanges, and
the relics were picked by hand:

| Spec | Levels 40 and 50 | Level 60 | ForeverChanges | Why |
| --- | --- | --- | --- | --- |
| Holy Paladin | Libram of Invocation | Libram of Economy | Invocation (50), Libram of Truth (60) | Holy Light is the spell Holy spends its mana on. Truth only cheapens Cleanse. |
| Protection Paladin | Libram of Invocation | Libram of Law | Invocation | Judgement damage is threat. Steadfast Libram needs raid material. |
| Retribution Paladin | Tenets of the Silver Hand | Libram of Law | Tenets | Law gives +4% Judgement damage everywhere. Tenets only works against undead. |
| Balance Druid | Talons of Wrath | Idol of the Moon | Talons (50), Moon (60) | Agree. |
| Feral Druid | Idol of Shifting Tides | Idol of Ferocity | Shifting Tides (50), Ferocity (60) | Agree. |
| Feral tank Druid | Idol of Shifting Tides | Idol of Brutality | Brutality (60) | Agree. |
| Restoration Druid | Mystic Mushroom | Idol of Rejuvenation | Mystic Mushroom | Close call; see the disagreements. |
| Elemental Shaman | Polished Driftwood Icon | Totem of the Storm | Driftwood, Storm (60) | Agree. |
| Enhancement Shaman | Polished Driftwood Icon | Totem of Rage | Driftwood, Rage (60) | Agree. |
| Restoration Shaman | Polished Driftwood Icon | Tidal Totem | Driftwood | Close call; see the disagreements. |

The committed level 60 Balance and Restoration Druid sets carried Idol of Ferocity, a Feral idol. That is fixed.

## Disagreements we kept

- **Hand of Justice.** On Forever it is 12 attack power plus a 1% chance of an extra attack, worth about 30 attack
  power. Our quest trinkets (Rune of the Guard Captain, Cleansed Vilebranch Medallion, both 42 attack power) beat it.
- **Royal Seal of Eldre'Thalas (18) and Briarwood Reed (15).** Both are behind Cleansed Vilebranch Icon (24 spell
  power, 1% crit) and Weakness Analyzer (18).
- **"of the Tiger" and "of the Monkey" blues.** Our weights rate items like Berserker Bracers and the Theramore
  pieces higher. ForeverChanges also leans on on-use trinkets (Diamond Flask, Six Demon Bag), which our scoring
  values at nothing; that is a known limit.
- **Profession items** (Robe of the Archmage, Fiery Sandals and others) were left out in this review. That was Claude's
  choice, not Karl's rule, and Karl dropped it on 2026-12-22: use them at every level, with a swap for characters
  without the profession.
- **Smotts' Compass** is not in the level 40 sets, because its quest (Facing Negolash) is level 50. It is in the level
  50 sets.
- **Items we cannot source.** Some ForeverChanges items have no source in our data: Wyvern Heart Band, Gill's Gills,
  Queen Guard's Royal Seal, Windserpent Scaled Cloak and Sentimental Locket. Darkmantle Footpads is not in our data
  at all.
- **Restoration Druid 60.** Idol of Rejuvenation (+5% Regrowth on Rejuvenation targets) over Mystic Mushroom (+5%
  Spirit). The Mushroom is the better choice for long fights that run low on mana.
- **Restoration Shaman 60.** Tidal Totem (Healing Wave costs 5% less) over Polished Driftwood Icon (8% of mana
  regeneration continues while casting). Driftwood is worth more for a player who casts without pause.

## Older sets this review questioned (fixed afterwards, Karl asked)

Both rings come from quests more than 8 levels above their sets. The Horde sets now take the next best ring each one
can use; the Alliance copies already had their own picks.

- Level 30 Arms, Fury and Enhancement: Legionnaire's Band (Warsong Gulch) for Band of Allegiance (quest level 45).
- Level 20 Shadow Priest: Black Pearl Ring (Lady Vespira) for Sacred Band (quest level 29).
- Level 20 Destruction Warlock: Skull Ring (Souvenirs of Death) for Sacred Band.

## Validation

- `python tools/check.py`: rc 0.
- New Forever-only asserts in `tools/gear-planner-tests.lua` cover:
  - Headmaster's Charge (90) and Staff of Jordan (60) spell power;
  - Briarwood Reed's 15 spell power, counted once;
  - Burst of Knowledge's 8 mana every 5 seconds.
- `tools/sync-forever.sh` was run.
- Not yet reviewed in game.
