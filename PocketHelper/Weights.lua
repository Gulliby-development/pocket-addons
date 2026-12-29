local _, ns = ...
local L = ns.L
-- What a point of each stat is worth.
--
-- Most specs: the default "EP" weights of the WoWSims simulator for WoW Forever
-- (github.com/wowsims), Mage and Warlock counted with that simulator.
-- Specs marked (FBA), which WoWSims has no weights for: Forever Buff Advisor.
-- Both under the MIT License; the copyright notices and the license are in LICENSES.txt.
--
-- mh, oh, rd: a point of damage per second of the main hand, off hand and ranged weapon.
-- kind: phys, spell or heal. armor: the armour kinds worth wearing. shield: only with a shield.
-- dw: a two-hander counts this much of its damage, since the weights are for two weapons.
-- school: 2 holy, 3 fire, 4 nature, 5 frost, 6 shadow, 7 arcane.

local CLOTH, LEATHER, MAIL, PLATE = 1, 2, 3, 4
ns.Specs = {
    WARRIOR_ARMS = { name = L.WARRIOR_ARMS, kind = "phys", str = 2.2, agi = 1.76, ap = 1, arp = .46, hit = 5.03, haste = 1.29, crit = 2.32, exp = 1.57, mh = 16.71, oh = 1, rd = .5 },
    WARRIOR_FURY = { name = L.WARRIOR_FURY, kind = "phys", str = 2.2, agi = 1.7, ap = 1, arp = .39, hit = 1.69, haste = 1.76, crit = 2.26, exp = 2.35, mh = 12.59, oh = 2.66, rd = .5, dw = .75 },
    WARRIOR_PROTECTION = { name = L.WARRIOR_PROTECTION, kind = "phys", tank = true, shield = true, sta = 1.15, str = .62, agi = .56, ap = .27, hit = .04, crit = .44, haste = .27, exp = 2.16, arp = .11, def = .32, block = .74, dodge = .09, parry = .11, armor = .07, mh = 1.39, rd = .1 },
    PALADIN_HOLY = { name = L.PALADIN_HOLY, kind = "heal", heal = 1, int = .8, mp5 = 2.5, crit = .57, spi = .3 }, -- (FBA)
    PALADIN_PROTECTION = { name = L.PALADIN_PROTECTION, kind = "phys", tank = true, shield = true, sta = 1, str = .3, agi = .4, armor = .08, sp = .5, def = .3, block = .4, mh = 1 }, -- (FBA)
    PALADIN_RETRIBUTION = { name = L.PALADIN_RETRIBUTION, kind = "phys", str = 2.4, agi = 1.79, int = 1.11, sp = 1.46, ap = 1, hit = 6.726, crit = 2.458, haste = 2.067, arp = .25, exp = 5.341, mp5 = .03, mh = 14.25 },
    HUNTER_BEASTMASTERY = { name = L.HUNTER_BEASTMASTERY, kind = "phys", agi = 1, int = .81, spi = .21, ap = 0, rap = .34, arp = .12, hit = 1.32, crit = .87, haste = .71, mp5 = .66, mh = .02, oh = .01, rd = 2.63 },
    HUNTER_MARKSMANSHIP = { name = L.HUNTER_MARKSMANSHIP, kind = "phys", agi = 1, int = .81, spi = .21, ap = 0, rap = .34, arp = .12, hit = 1.32, crit = .87, haste = .71, mp5 = .66, mh = .02, oh = .01, rd = 2.63 },
    HUNTER_SURVIVAL = { name = L.HUNTER_SURVIVAL, kind = "phys", agi = 1, str = .22, int = .44, spi = .03, ap = .2, rap = .19, arp = .14, hit = 1.43, crit = .83, haste = .52, exp = .64, mp5 = .1, mh = 1.2, oh = .4, rd = 1.31 },
    ROGUE_ASSASSINATION = { name = L.ROGUE_ASSASSINATION, kind = "phys", agi = 2.06, str = 1.1, crit = 2.02, haste = 1.93, hit = 2.8, exp = 2.77, arp = .4, ap = 1, mh = 8.44, oh = 4.16, rd = .1 },
    ROGUE_COMBAT = { name = L.ROGUE_COMBAT, kind = "phys", agi = 1.96, str = 1.1, crit = 1.7, haste = 1.72, hit = 2.42, exp = 2.55, arp = .41, ap = 1, mh = 10.57, oh = 2.93, rd = .1 },
    ROGUE_SUBTLETY = { name = L.ROGUE_SUBTLETY, kind = "phys", agi = 1.93, str = 1.1, crit = 1.63, haste = 1.43, hit = 2.12, exp = 2.42, arp = .4, ap = 1, mh = 10.47, oh = 2.27, rd = .1 },
    PRIEST_DISCIPLINE = { name = L.PRIEST_DISCIPLINE, kind = "heal", heal = 1, crit = .7, haste = .15, int = .2, spi = .15, mp5 = .4, rd = .3 },
    PRIEST_HOLY = { name = L.PRIEST_HOLY, kind = "heal", heal = 1, crit = .3, haste = .5, int = .35, spi = .3, mp5 = .6, rd = .3 },
    PRIEST_SHADOW = { name = L.PRIEST_SHADOW, kind = "spell", school = 6, int = .26, sp = 1, hit = 1.2, crit = .99, mp5 = .01, spi = .05, rd = .3 },
    SHAMAN_ELEMENTAL = { name = L.SHAMAN_ELEMENTAL, kind = "spell", school = 4, int = .19, spi = .02, sp = 1, hit = 1.18, crit = .61, haste = 1.23, mp5 = .04 },
    SHAMAN_ENHANCEMENT = { name = L.SHAMAN_ENHANCEMENT, kind = "phys", str = 2.2, agi = 1.54, int = 2.21, spi = .28, ap = 1, hit = 7.7, crit = 2.91, haste = 2.52, exp = 5.02, arp = .39, sp = 1.38, mh = 14.44, oh = 4 },
    SHAMAN_RESTORATION = { name = L.SHAMAN_RESTORATION, kind = "heal", heal = 1, int = .8, mp5 = 2.5, spi = .4, crit = .5 }, -- (FBA)
    MAGE_ARCANE = { name = L.MAGE_ARCANE, kind = "spell", school = 7, int = .988, spi = .29, sp = 1, hit = 1.424, crit = .72, haste = 1.189, mp5 = .286, rd = .3 },
    MAGE_FIRE = { name = L.MAGE_FIRE, kind = "spell", school = 3, int = .385, spi = .087, sp = 1, hit = 2.021, crit = .818, haste = .378, mp5 = .257, rd = .3 },
    MAGE_FROST = { name = L.MAGE_FROST, kind = "spell", school = 5, int = .56, spi = .309, sp = 1, hit = 1.2, crit = .66, haste = .889, mp5 = .861, rd = .3 },
    WARLOCK_AFFLICTION = { name = L.WARLOCK_AFFLICTION, kind = "spell", school = 6, int = .261, spi = .05, sp = 1, hit = .663, crit = .772, haste = .396, mp5 = .114, rd = .3 },
    WARLOCK_DEMONOLOGY = { name = L.WARLOCK_DEMONOLOGY, kind = "spell", school = 6, int = .35, spi = .1, sp = 1, hit = 1.18, crit = .69, haste = .75, mp5 = .29, rd = .3 },
    WARLOCK_DESTRUCTION = { name = L.WARLOCK_DESTRUCTION, kind = "spell", school = 6, int = .435, spi = .145, sp = 1, hit = 1.112, crit = .722, haste = .719, mp5 = .343, rd = .3 },
    DRUID_BALANCE = { name = L.DRUID_BALANCE, kind = "spell", school = 4, int = .23, spi = .02, sp = 1, hit = 1.15, crit = .72, haste = 1, mp5 = .08 },
    DRUID_FERALDPS = { name = L.DRUID_FERALDPS, kind = "phys", feral = true, str = .598, agi = .677, int = .05, spi = .02, ap = .245, fap = .245, hit = .575, crit = .53, haste = .207, arp = .083, exp = .55, mp5 = .07, mh = 2.17 },
    DRUID_FERALTANK = { name = L.DRUID_FERALTANK, kind = "phys", tank = true, feral = true, str = .459, agi = .44, sta = 1.11, ap = .209, fap = .209, hit = .733, crit = .345, haste = .149, exp = 2.149, def = 1.87, dodge = .22, armor = .2, mh = 2.92 },
    DRUID_RESTORATION = { name = L.DRUID_RESTORATION, kind = "heal", heal = 1, int = .8, mp5 = 2.5, spi = .6, crit = .36 }, -- (FBA)
}

ns.Classes = {
    WARRIOR = { tabs = { "WARRIOR_ARMS", "WARRIOR_FURY", "WARRIOR_PROTECTION" }, first = "WARRIOR_ARMS",
        armor = { [40] = PLATE, [1] = MAIL }, w = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 }, shield = true },
    PALADIN = { tabs = { "PALADIN_HOLY", "PALADIN_PROTECTION", "PALADIN_RETRIBUTION" }, first = "PALADIN_RETRIBUTION",
        armor = { [40] = PLATE, [1] = MAIL }, w = { 0, 1, 4, 5, 6, 7, 8 }, shield = true, relic = 7 },
    HUNTER = { tabs = { "HUNTER_BEASTMASTERY", "HUNTER_MARKSMANSHIP", "HUNTER_SURVIVAL" }, first = "HUNTER_BEASTMASTERY",
        armor = { [40] = MAIL, [1] = LEATHER }, w = { 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 18 } },
    ROGUE = { tabs = { "ROGUE_ASSASSINATION", "ROGUE_COMBAT", "ROGUE_SUBTLETY" }, first = "ROGUE_COMBAT",
        armor = { [1] = LEATHER }, w = { 0, 2, 3, 4, 7, 13, 15, 16, 18 } },
    PRIEST = { tabs = { "PRIEST_DISCIPLINE", "PRIEST_HOLY", "PRIEST_SHADOW" }, first = "PRIEST_SHADOW",
        armor = { [1] = CLOTH }, w = { 4, 10, 15, 19 } },
    SHAMAN = { tabs = { "SHAMAN_ELEMENTAL", "SHAMAN_ENHANCEMENT", "SHAMAN_RESTORATION" }, first = "SHAMAN_ENHANCEMENT",
        armor = { [40] = MAIL, [1] = LEATHER }, w = { 0, 1, 4, 5, 10, 13, 15 }, shield = true, relic = 9 },
    MAGE = { tabs = { "MAGE_ARCANE", "MAGE_FIRE", "MAGE_FROST" }, first = "MAGE_FROST", armor = { [1] = CLOTH }, w = { 7, 10, 15, 19 } },
    WARLOCK = { tabs = { "WARLOCK_AFFLICTION", "WARLOCK_DEMONOLOGY", "WARLOCK_DESTRUCTION" }, first = "WARLOCK_AFFLICTION",
        armor = { [1] = CLOTH }, w = { 7, 10, 15, 19 } },
    DRUID = { tabs = { "DRUID_BALANCE", "DRUID_FERALDPS", "DRUID_RESTORATION" }, first = "DRUID_FERALDPS",
        extra = "DRUID_FERALTANK", armor = { [1] = LEATHER }, w = { 4, 5, 6, 10, 13, 15 }, relic = 8 },
}
ns.SpecById = {
    [71] = "WARRIOR_ARMS", [72] = "WARRIOR_FURY", [73] = "WARRIOR_PROTECTION", [65] = "PALADIN_HOLY",
    [66] = "PALADIN_PROTECTION", [70] = "PALADIN_RETRIBUTION", [253] = "HUNTER_BEASTMASTERY",
    [254] = "HUNTER_MARKSMANSHIP", [255] = "HUNTER_SURVIVAL", [259] = "ROGUE_ASSASSINATION",
    [260] = "ROGUE_COMBAT", [261] = "ROGUE_SUBTLETY", [256] = "PRIEST_DISCIPLINE", [257] = "PRIEST_HOLY",
    [258] = "PRIEST_SHADOW", [262] = "SHAMAN_ELEMENTAL", [263] = "SHAMAN_ENHANCEMENT",
    [264] = "SHAMAN_RESTORATION", [62] = "MAGE_ARCANE", [63] = "MAGE_FIRE", [64] = "MAGE_FROST",
    [265] = "WARLOCK_AFFLICTION", [266] = "WARLOCK_DEMONOLOGY", [267] = "WARLOCK_DESTRUCTION",
    [102] = "DRUID_BALANCE", [103] = "DRUID_FERALDPS", [104] = "DRUID_FERALTANK", [105] = "DRUID_RESTORATION",
}
