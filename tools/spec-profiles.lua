-- Spec profiles: what each spec wants from gear, as stat weights at a level, on Classic Era or Forever.
-- Used by tools/rank-gear.py to draft ready-made sets; nothing in the addon loads it yet.
--
-- Weights are in one unit per role: 1 attack power (melee and ranged), 1 spell damage of the spec's
-- main school (casters), 1 healing (healers), 1 Stamina (tanks). They come from the game's rules below,
-- not from another addon's lists. Numbers marked "estimate" are ours; check them in game when you can.
--
-- Rules used (sources in reports/Gear-Planner-spec-profiles-2026-12-17.md):
--   * attack power per Strength and per Agility: the game's ChrClasses table (Forever 1.60.1);
--     Cat Form adds 1 per Agility, like Classic.
--   * 14 attack power = 1 weapon DPS, on both clients (several Forever guides; a claimed 3.5 was not found).
--   * Forever: Cat and Bear attack with the weapon's DPS (Blizzard, Sep 30); Survival Hunters fight in melee;
--     hit and crit are one stat for spells and attacks; Stamina gives 15 health (Classic 10).
--   * Agility per 1% crit at level 60: Rogue 29, Hunter 53, others 20; Intellect per 1% spell crit: about 60.
--     Below 60 both scale down with level (estimate: in proportion to level).
--   * The size of 1% crit or hit: 1% of a typical character's damage at that level (estimate, table BASE).
--   * Mana every 5 seconds (m): tied to the spec's Intellect weight, its sustain share. 1 Intellect is
--     15 mana once; 1 mana per 5 is 12 a minute, so over a few pulls it is worth a few Intellect:
--     healers 2.5 times it, others 2 times (estimate; healers about 1.5 to 2 healing, casters about
--     0.5 to 0.9 spell damage, near common Classic weights). Specs without mana (or tanks) give it 0.
local P = {}

-- A typical character's damage at levels 20, 40 and 60, in the role's unit: physical in attack power
-- (weapon DPS x 14 plus attack power), spells in spell damage (a spell's base damage plus spell damage),
-- heals in healing. Estimates; between the levels they are interpolated.
local BASE = {
    physical = { 380, 850, 2000 },
    spell = { 180, 420, 1000 },
    heal = { 250, 700, 1700 },
}
local function Along(t, level)
    level = math.max(20, math.min(60, level))
    if level <= 40 then return t[1] + (t[2] - t[1]) * (level - 20) / 20 end
    return t[2] + (t[3] - t[2]) * (level - 40) / 20
end
local AGI_PER_CRIT_60 = { ROGUE = 29, HUNTER = 53 }
local function AgiPerCrit(class, level) return (AGI_PER_CRIT_60[class] or 20) * math.max(10, level) / 60 end
local function IntPerCrit(level) return 60 * math.max(10, level) / 60 end
-- attack power per Strength, per Agility (melee), per Agility (ranged): ChrClasses
local AP = { WARRIOR = { 2, 0, 2 }, PALADIN = { 2, 0, 0 }, HUNTER = { 1, 1, 2 }, ROGUE = { 1, 1, 2 }, SHAMAN = { 2, 0, 0 },
    DRUID = { 2, 0, 0 }, PRIEST = { 1, 0, 0 }, MAGE = { 1, 0, 0 }, WARLOCK = { 1, 0, 0 } }

-- The specs. role: physical, spell, heal or tank. Fields, all optional:
--   ranged (physical: the damage comes from the ranged weapon), cat (Cat Form), hands ("two", "dual",
--   "shield", "single" (a shield or held item, never a second weapon), "any": what the weapon slots hold), dagger (main hand daggers only), noDagger (never one), schools (spell damage
--   of one school, by code, as a share of the main unit), critBonus (extra damage of a crit, 1 = double),
--   intAp, spiritMore (talents that make Intellect or Spirit worth more: added at levels 20, 40 and 60),
--   intApFrom (a level, and what Intellect adds from that level on, for a talent taken late),
--   agiFrom (a level, and what Agility is multiplied by from that level on),
--   hit (tanks: the worth of 1% hit at levels 20, 40 and 60; the threat of Sunder Armor and Shield Slam is flat,
--   so a miss costs more than attack power shows; estimate),
--   int / spirit / stamina (sustain, in the unit), mp5 (mana every 5 seconds, when the rule is wrong),
--   forever / classic (fields that differ on that client),
--   note (why, for the people reading this).
P.SPECS = {
    WARRIOR = {
        arms = { role = "physical", hands = "two", stamina = 0.25 },
        fury = { role = "physical", hands = "any", stamina = 0.25, note = "two-handers until dual wield pays at higher levels" },
        protection = { role = "tank", hands = "shield", noDagger = true, hit = { 3, 4, 5 }, note = "a slower weapon hits harder per swing (Karl, 2026-12-21)" },
    },
    PALADIN = {
        holy = { role = "heal", hands = "shield", int = 0.6, spirit = 0.2, schools = { L = 0.1 } },
        protection = { role = "tank", hands = "shield", spell = 0.4, note = "holy damage and spell damage hold threat" },
        retribution = { role = "physical", hands = "two", int = 0.15, spell = 0.25, schools = { L = 0.25 } },
    },
    HUNTER = {
        beastmastery = { role = "physical", ranged = true, hands = "any", int = 0.12, stamina = 0.2,
            forever = { intApFrom = { 57, 1 } }, note = "Forever: most take Careful Aim, but only after the Beast Mastery talents (5 ranks by about 57)" },
        marksmanship = { role = "physical", ranged = true, hands = "any", int = 0.12, stamina = 0.2,
            forever = { intAp = { 1, 1, 1 } }, note = "Forever: Careful Aim (5 ranks, from level 15) gives 1 attack power per Intellect" },
        survival = { role = "physical", hands = "any", int = 0.1, stamina = 0.25,
            classic = { ranged = true }, forever = { intApFrom = { 49, 1 }, agiFrom = { 58, 1.15 } },
            note = "melee on Forever, ranged on Classic; Forever: Careful Aim by about 49, Lightning Reflexes (15% Agility) by 58" },
    },
    ROGUE = {
        assassination = { role = "physical", hands = "dual", dagger = true, stamina = 0.2 },
        combat = { role = "physical", hands = "dual", stamina = 0.2 },
        subtlety = { role = "physical", hands = "dual", dagger = true, stamina = 0.2 },
    },
    PRIEST = {
        discipline = { role = "heal", hands = "any", int = 0.85, spirit = 0.25,
            forever = { spiritMore = { 0, 0.35, 0.35 } }, note = "Forever: Meditation (from level 20) keeps half the Spirit regen while casting" },
        holy = { role = "heal", hands = "any", int = 0.75, spirit = 0.25,
            forever = { spiritMore = { 0, 0.25, 0.45 } }, -- Spiritual Guidance: 0.25 healing per Spirit (from level 30), then Meditation too
            note = "healing, then Intellect, then regen: a dungeon empties mana first (ForeverChanges agrees)" },
        shadow = { role = "spell", hands = "any", schools = { D = 1 }, int = 0.3, spirit = 0.3, stamina = 0.2 },
    },
    SHAMAN = {
        -- no second weapon: Shamans have the skill in the data, but no Forever list holds two
        elemental = { role = "spell", hands = "single", schools = { N = 0.85, F = 0.15 }, int = 0.4, spirit = 0.1 },
        enhancement = { role = "physical", hands = "single", int = 0.15, spell = 0.2, schools = { N = 0.1, F = 0.1 },
            forever = { intAp = { 0, 0.5, 1.5 } }, note = "Forever: Mental Dexterity turns Intellect into attack power late" },
        restoration = { role = "heal", hands = "single", int = 0.55, spirit = 0.25, schools = { N = 0.05 } },
    },
    MAGE = {
        arcane = { role = "spell", hands = "any", schools = { M = 1 }, int = 0.45, spirit = 0.15 },
        fire = { role = "spell", hands = "any", schools = { F = 1 }, critBonus = 0.75, int = 0.35, spirit = 0.1 },
        frost = { role = "spell", hands = "any", schools = { O = 1 }, int = 0.35, spirit = 0.1, stamina = 0.15 },
    },
    WARLOCK = {
        affliction = { role = "spell", hands = "any", schools = { D = 1 }, int = 0.2, stamina = 0.35, spirit = 0.05 },
        demonology = { role = "spell", hands = "any", schools = { D = 0.8, F = 0.2 }, int = 0.25, stamina = 0.35 },
        destruction = { role = "spell", hands = "any", schools = { D = 0.7, F = 0.3 }, critBonus = 0.75, int = 0.25, stamina = 0.3 },
    },
    DRUID = {
        balance = { role = "spell", hands = "any", schools = { N = 0.55, M = 0.45 }, int = 0.4, spirit = 0.2 },
        feraldps = { role = "physical", cat = true, hands = "two", stamina = 0.2, classic = { weaponless = true },
            note = "Forever: Cat Form attacks with the weapon's DPS; Classic: the weapon only adds its stats" },
        feraltank = { role = "tank", cat = true, hands = "two", classic = { weaponless = true } },
        restoration = { role = "heal", hands = "any", int = 0.8, spirit = 0.2, schools = { N = 0.05 },
            note = "Intellect over Spirit until an in-combat regen talent (ForeverChanges agrees)" },
    },
}

local function Merge(spec, client)
    local out = {}
    for k, v in pairs(spec) do if k ~= "forever" and k ~= "classic" then out[k] = v end end
    for k, v in pairs(spec[client] or {}) do out[k] = v end
    return out
end

-- Weights for one spec: { a = .., s = .., ..., W = per weapon DPS (main hand or two-hand), w = per
-- off-hand weapon DPS, R = per ranged weapon DPS, X = per point of armor }. Codes as in GearData.lua.
-- client: "forever" or "classic".
function P.Weights(class, specId, level, client)
    local spec = P.SPECS[class] and P.SPECS[class][specId]
    if not spec then return nil end
    spec = Merge(spec, client)
    local forever = client == "forever"
    local w = { t = spec.stamina or 0.15 }
    if spec.role == "physical" then
        local base = Along(BASE.physical, level)
        local crit, hit = base * 0.01, base * 0.01 * 1.05
        local ap = AP[class]
        local strAp, agiAp = ap[1], spec.ranged and ap[3] or ap[2]
        if spec.cat then strAp, agiAp = 2, 1 end
        w.A, w.s, w.a = 1, spec.ranged and 0 or strAp, agiAp + crit / AgiPerCrit(class, level)
        if spec.agiFrom and level >= spec.agiFrom[1] then w.a = w.a * spec.agiFrom[2] end
        w.c, w.h = crit, hit
        if spec.ranged then
            w.R, w.W, w.w = 14, 0, 0
        elseif spec.cat then
            w.W, w.w, w.R = (forever and not spec.weaponless) and 14 or 0, 0, 0
        else
            w.W, w.w, w.R = 14, spec.hands == "dual" and 7 or (spec.hands == "any" and 6 or 0), 0
        end
        w.i = (spec.int or 0) + (spec.intAp and Along(spec.intAp, level) or 0)
            + (spec.intApFrom and level >= spec.intApFrom[1] and spec.intApFrom[2] or 0)
        w.m = spec.mp5 or 2 * (spec.int or 0)
        w.p = spec.spirit or 0.05
        w.S = spec.spell or 0
        for code, share in pairs(spec.schools or {}) do w[code] = share end
        w.X = 0.01
        if forever then w.t = w.t * 1.5 end
    elseif spec.role == "spell" then
        local base = Along(BASE.spell, level)
        w.S = 1
        for code, share in pairs(spec.schools or {}) do w[code] = share end
        w.c, w.h = base * 0.01 * (spec.critBonus or 0.5), base * 0.01
        w.i = (spec.int or 0.3) + w.c / IntPerCrit(level)
        w.m = spec.mp5 or 2 * (spec.int or 0.3)
        w.p, w.t = spec.spirit or 0.1, spec.stamina or 0.15
        w.W, w.w, w.R, w.X = 0, 0, 0, 0.002
        if forever then w.t = w.t * 1.5 end
    elseif spec.role == "heal" then
        local base = Along(BASE.heal, level)
        w.H, w.S = 1, 0
        for code, share in pairs(spec.schools or {}) do w[code] = share end
        w.c = base * 0.01 * 0.5
        w.i = (spec.int or 0.5) + w.c / IntPerCrit(level)
        w.m = spec.mp5 or 2.5 * (spec.int or 0.5)
        w.p, w.t = (spec.spirit or 0.3) + (spec.spiritMore and Along(spec.spiritMore, level) or 0), 0.1
        w.W, w.w, w.R, w.X = 0, 0, 0, 0.002
    else -- tank: Stamina first, then armor, defense, avoidance and threat
        w.t = forever and 1.5 or 1
        w.X = spec.cat and 0.1 or 0.06 -- (Bear Form multiplies item armor: estimate)
        w.d = 0.9 -- per defense skill (GearData also counts dodge, parry and block here, 25 per 1%)
        local ap = AP[class]
        w.s, w.a = spec.cat and 0.6 or 0.4, 0.6 + (spec.cat and 0.2 or 0)
        w.A, w.h = 0.15, spec.hit and Along(spec.hit, level) or 3
        w.c = 1
        w.W = (spec.cat and not spec.weaponless and forever) and 2 or (spec.cat and 0 or 1.5)
        w.w, w.R = 0, 0
        w.S = spec.spell or 0
        w.i, w.p = 0.05, 0
        if ap then w.s = w.s * ap[1] / 2 end
    end
    return w, spec
end

P.Along = Along
return P
