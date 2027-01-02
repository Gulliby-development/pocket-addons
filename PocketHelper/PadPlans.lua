local _, ns = ...
-- What goes where on the pad, class by class and spec by spec; PadKeys.lua does the placing. Plain data, no game calls.
--
-- spells: key -> any rank's id, for everything this tab looks after. mounts: the same, which count by being owned.
-- plans: a layer's places in the game's order, left, up, right, down of the cross, then X, Y, B, A. Each has its first
--   choice and what stands in for it while that one is not learned. N no trigger, R right, L left, B both.
-- rest: what fills a free place, best first. fill: which places of a plan give to the cross while little is learned.
-- own: spells the game has a button of its own for (auras, stances, forms), so they are on none of ours.
-- groups: a row of spells of the spellbook (a "flyout") that stands for its single spells.
--
-- The rules are the same for every class: the most important on the cross, what is pressed walking on the right trigger,
-- the rest on the left one, buffs and summons on both. What is alike stands side by side: interrupts, traps, curses,
-- heals with the dispel, shocks, totems, what saves your life. The orders follow Method's guides for WoW Forever and the
-- rules of Pocket Combat.

--
-- Four buttons are the same for every class and spec (owner's word of 2027-01-02), PadKeys.lua fills them: food and drink,
-- the healing and the mana potion on the left trigger's cross, and the mount as the last one of both triggers.
local POT, FOOD, MOUNT = {}, {}, {}
local RACIAL = { "will", "bloodFury", "berserking", "warStomp", "stoneform", "escape", "shadowmeld", "perception" }
-- The left trigger's cross: food, healing potion, mana potion (or a spell for who has no mana), and the racial below.
local function left(x, y, b, a, second) return { FOOD, POT, second or POT, RACIAL, x, y, b, a } end

ns.PadMounts = { "forsaken", "charger", "horse", "warhorse", "dreadsteed", "felsteed" } -- the best first
ns.PadRacials = { will = 7744, cannibalize = 20577, stoneform = 20594, perception = 20600, bloodFury = 20572, berserking = 20554,
    warStomp = 20549, escape = 20589, shadowmeld = 20580 }

local P = {}
ns.PadPlans = P

---- Paladin --------------------------------------------------------------------------------------------
-- Seals stand together, in every spec on the same place: the four letters of the right trigger, a fifth on the cross right
-- beside them. Divine Shield and Lay on Hands on the right trigger's cross, the blessings on the cross of both triggers.
local WISDOM, LIGHT, CLEANSE, HANDS = { "wisdom" }, { "light" }, { "cleanse", "purify" }, { "hands" }
P.PALADIN = {
    spells = {
        holyStrike = 679, hammer = 407632, judgement = 20271, swift = 1310994, consecration = 26573, holyShield = 20925,
        exorcism = 879, wrath = 24275, holyWrath = 2812, shock = 20473, favor = 20216, vigil = 1310911, oath = 1328548, voice = 1310897,
        fury = 1311649, wisdom = 20166, light = 20165, command = 20375, right = 21084, crusader = 21082, justice = 20164,
        righteousFury = 25780, bulwark = 1311015, shield = 642, protection = 498, hands = 633, stun = 853, repentance = 20066,
        flash = 19750, heal = 635, cleanse = 4987, purify = 1152, redemption = 7328, turn = 2878, intervention = 19752, sense = 5502,
        might = 19740, bwisdom = 19742, kings = 20217, sanctuary = 20911, salvation = 1038, blight = 19977, freedom = 1044, bop = 1022, sacrifice = 6940,
    },
    mounts = { charger = 23214, forsaken = 1296534, warhorse = 13819, horse = 1279399 },
    own = { flyout = 270, spells = { 7294, 465, 19746, 19876, 19888, 19891 } },
    groups = { blessings = { by = { 19740, 19742 }, "might", "bwisdom", "kings", "salvation", "sanctuary", "blight" } },
    seals = { "fury", "wisdom", "light", "command", "right", "crusader", "justice" },
    fill = { "L6", "R2", "R1", "R4", "L8", "L7" },
    rest = { "might", "bwisdom", "sacrifice", "salvation", "blight", "sanctuary", "redemption", "holyWrath", "turn", "intervention", "sense" },
    plans = {
        PALADIN_PROTECTION = {
            N = { { "holyShield", "judgement" }, { "consecration", "exorcism" }, { "hammer", "judgement", "swift" }, { "holyStrike" } },
            R = { { "bulwark", "protection" }, { "shield", "protection" }, { "right", "justice" }, HANDS,
                { "crusader", "justice" }, WISDOM, LIGHT, { "fury", "command" } },
            L = left(CLEANSE, { "judgement", "stun" }, { "heal" }, { "flash" }),
            B = { { "freedom" }, { "bop" }, { "blessings", "bwisdom" }, { "kings", "might", "cannibalize", "sacrifice" }, { "righteousFury" }, { "wrath", "exorcism" }, { "shock", "stun", "swift", "exorcism" }, MOUNT },
            rest = { "stun", "swift", "exorcism", "protection" } },
        PALADIN_RETRIBUTION = {
            N = { { "holyStrike" }, { "judgement" }, { "consecration", "exorcism" }, { "shock", "wrath", "exorcism" } },
            R = { { "repentance", "stun" }, { "shield", "protection" }, { "crusader", "justice" }, HANDS,
                { "right", "justice" }, WISDOM, LIGHT, { "command", "fury" } },
            L = left(CLEANSE, { "exorcism", "stun" }, { "heal" }, { "flash" }),
            B = { { "freedom" }, { "bop" }, { "blessings", "might" }, { "bwisdom", "cannibalize", "sacrifice" }, { "kings" }, { "wrath", "swift" }, { "stun", "protection" }, MOUNT },
            rest = { "swift", "protection" } },
        PALADIN_HOLY = {
            N = { { "flash" }, { "heal" }, { "shock", "judgement" }, { "vigil", "voice" } },
            R = { { "judgement" }, { "shield", "protection" }, { "holyStrike" }, HANDS, { "right", "justice" }, WISDOM, LIGHT, { "crusader", "justice" } },
            L = left(CLEANSE, { "stun" }, { "favor" }, { "oath" }),
            B = { { "freedom" }, { "bop" }, { "blessings", "bwisdom" }, { "kings", "cannibalize", "sacrifice" }, { "might" }, { "voice", "consecration" }, { "redemption" }, MOUNT },
            rest = { "consecration", "protection", "intervention" } },
    },
}

---- Warrior --------------------------------------------------------------------------------------------
-- Rage dumps side by side (X and Y of the right trigger), Charge and Intercept left and right of its cross, both interrupts
-- and both shouts on the left trigger's letters, the long cooldowns on the cross of both. Stances have the game's own button.
local WAR_LEFT = left({ "pummel" }, { "bash" }, { "demo" }, { "battle" }, { "bloodrage", "bzrage" })
P.WARRIOR = {
    spells = {
        rend = 772, sunder = 7386, taunt = 355, mocking = 694, pummel = 6552, bash = 72, disarm = 676, charge = 100, intercept = 20252,
        heroic = 78, cleave = 845, execute = 5308, mortal = 12294, bloodthirst = 23881, overpower = 7384, revenge = 6572, victory = 402927,
        thunder = 6343, demo = 1160, whirl = 1680, block = 2565, retaliation = 20230, wall = 871, reckless = 1719, battle = 6673,
        bloodrage = 2687, bzrage = 18499, hamstring = 1715, fear = 5246, spear = 1310222, swings = 1329555, slam = 23922, stand = 12975,
        sweeping = 12292, wish = 12328, howl = 12323, blow = 12809, challenge = 1161, heavy = 1464,
    },
    nomana = true,
    own = { flyout = 269, spells = { 2457, 71, 2458 } },
    rest = { "victory", "bzrage", "sunder", "rend", "thunder", "hamstring", "revenge", "block", "howl", "blow", "mocking", "challenge", "taunt", "disarm", "fear" },
    plans = {
        WARRIOR_ARMS = {
            N = { { "overpower", "rend" }, { "heavy", "thunder" }, { "execute", "sunder" }, { "mortal", "heroic" } },
            R = { { "charge" }, { "sweeping", "howl" }, { "intercept" }, { "whirl", "hamstring" }, { "heroic" }, { "cleave" }, { "spear", "victory" }, { "rend" } },
            L = WAR_LEFT,
            B = { { "retaliation" }, { "wall" }, { "reckless" }, { "bzrage" }, { "taunt" }, { "disarm" }, { "fear" }, MOUNT },
            rest = { "thunder", "sunder", "hamstring" } },
        WARRIOR_FURY = {
            N = { { "whirl", "overpower" }, { "execute", "thunder" }, { "overpower", "rend" }, { "bloodthirst", "heroic" } },
            R = { { "charge" }, { "wish", "howl" }, { "intercept" }, { "hamstring" }, { "heroic" }, { "cleave" }, { "swings", "victory" }, { "sunder" } },
            L = WAR_LEFT,
            B = { { "retaliation" }, { "wall" }, { "reckless" }, { "bzrage" }, { "taunt" }, { "disarm" }, { "fear" }, MOUNT },
            rest = { "thunder", "rend" } },
        WARRIOR_PROTECTION = {
            N = { { "revenge", "rend" }, { "block", "thunder" }, { "slam", "thunder" }, { "sunder", "heroic" } },
            R = { { "charge" }, { "wall" }, { "intercept" }, { "stand" }, { "heroic" }, { "cleave" }, { "taunt" }, { "thunder" } },
            L = WAR_LEFT,
            B = { { "retaliation" }, { "mocking" }, { "reckless" }, { "challenge" }, { "disarm" }, { "blow" }, { "execute", "fear" }, MOUNT },
            rest = { "fear", "hamstring", "bzrage", "overpower" } },
    },
}

---- Hunter ---------------------------------------------------------------------------------------------
-- The traps are the four letters of the left trigger, both melee strikes stand together, and so does what is for the pet
-- (the cross of both triggers; its orders and skills have the game's own buttons).
local HUN_LEFT = left({ "freezing" }, { "frostTrap" }, { "immolation" }, { "explosive" })
local HUN_BOTH = { { "call" }, { "revive" }, { "feed" }, { "mend", "trueshot", "dismiss" }, { "mark" }, { "volley" }, { "aspects", "hawk" }, MOUNT }
P.HUNTER = {
    spells = {
        mark = 1130, serpent = 1978, viper = 3034, scorpid = 3043, conc = 5116, tranq = 19801, scatter = 19503, wyvern = 19386,
        freezing = 1499, frostTrap = 13809, immolation = 13795, explosive = 13813, mend = 136, call = 883, revive = 982, dismiss = 2641, feed = 6991,
        arcane = 3044, auto = 75, aimed = 19434, multi = 2643, summon = 1293241, sniper = 1310687, strider = 1317257, raptor = 2973, mongoose = 1495,
        wing = 2974, counter = 19306, rapid = 3045, feign = 5384, volley = 1510, bestial = 19574, intim = 19577, deterrence = 19263, flare = 1543,
        scare = 1513, distract = 20736, disengage = 781, eagle = 6197, trueshot = 19506, hawk = 13165, monkey = 13163, cheetah = 5118,
    },
    groups = { aspects = { by = { 13165, 13163, 5118 }, "hawk", "monkey", "cheetah" } },
    stays = { [253] = true }, -- the game does not let the aspects' button go from where it is
    rest = { "scatter", "wing", "monkey", "cheetah", "viper", "disengage", "deterrence", "tranq", "flare", "distract", "scorpid", "trueshot", "scare", "dismiss", "eagle" },
    plans = {
        HUNTER_BEASTMASTERY = {
            N = { { "aimed", "serpent" }, { "multi", "conc" }, { "summon", "arcane" }, { "auto" } },
            R = { { "bestial", "mend" }, { "rapid" }, { "intim", "mend" }, { "feign" }, { "raptor" }, { "serpent", "mongoose" }, { "conc" }, { "arcane" } },
            L = HUN_LEFT, B = HUN_BOTH, rest = { "mend", "mongoose" } },
        HUNTER_MARKSMANSHIP = {
            N = { { "sniper", "serpent" }, { "multi", "conc" }, { "aimed", "arcane" }, { "auto" } },
            R = { { "mend" }, { "rapid" }, { "serpent", "scatter" }, { "feign" }, { "raptor" }, { "mongoose" }, { "conc" }, { "arcane" } },
            L = HUN_LEFT, B = HUN_BOTH, rest = {} },
        HUNTER_SURVIVAL = {
            N = { { "mongoose", "serpent" }, { "immolation", "arcane" }, { "strider", "wing" }, { "raptor" } },
            R = { { "mend" }, { "deterrence" }, { "counter", "wyvern" }, { "feign" }, { "serpent" }, { "arcane" }, { "conc" }, { "auto" } },
            L = left({ "freezing" }, { "frostTrap" }, { "multi" }, { "explosive" }), B = HUN_BOTH, rest = { "wyvern", "rapid" } },
    },
}

---- Rogue ----------------------------------------------------------------------------------------------
-- Kick, Gouge and Kidney Shot stand together on the right trigger's letters, Evasion, Sprint and Vanish on its cross, the
-- openers on the left trigger's letters with Stealth on the cross beside them, the long cooldowns on the cross of both.
local ROG_LEFT = left({ "sap" }, { "garrote" }, { "ambush" }, { "cheap" }, { "stealth" })
local function rogue(n, flurry, last, more)
    return { N = n, R = { { "evasion" }, { "sprint" }, { "vanish" }, flurry, { "kick" }, { "gouge" }, { "kidney" }, last }, L = ROG_LEFT,
        B = { { "adrenaline", "mark" }, { "cold", "prep" }, { "prep", "premed" }, { "feint" }, { "blind" }, { "distract" }, { "expose" }, MOUNT }, rest = more }
end
P.ROGUE = {
    spells = {
        kick = 1766, sap = 6770, blind = 2094, gouge = 1776, expose = 8647, ambush = 8676, cheap = 1833, sinister = 1752, backstab = 53, garrote = 703,
        pick = 921, mutilate = 399956, shank = 1329283, mark = 1316709, evis = 2098, slice = 5171, kidney = 408, rupture = 1943, riposte = 14251,
        vanish = 1856, sprint = 2983, evasion = 5277, feint = 1966, distract = 1725, stealth = 1784, cold = 14177, adrenaline = 13750, flurry = 13877,
        ghostly = 14278, hemo = 16511, premed = 14183, prep = 14185, trap = 1842,
    },
    nomana = true,
    rest = { "pick", "feint", "rupture", "backstab", "sinister", "trap" },
    plans = {
        ROGUE_ASSASSINATION = rogue({ { "slice", "gouge" }, { "shank", "rupture" }, { "evis" }, { "mutilate", "sinister" } }, { "cold", "feint" }, { "rupture", "backstab" }, { "backstab" }),
        ROGUE_COMBAT = rogue({ { "slice", "gouge" }, { "shank", "rupture" }, { "evis" }, { "sinister" } }, { "flurry", "feint" }, { "riposte", "rupture" }, { "rupture" }),
        ROGUE_SUBTLETY = rogue({ { "rupture", "slice" }, { "shank", "gouge" }, { "evis" }, { "hemo", "sinister" } }, { "ghostly", "feint" }, { "mark", "slice" }, { "slice", "premed" }),
    },
}

---- Priest ---------------------------------------------------------------------------------------------
-- The dispels side by side on the left trigger, Fade with Psychic Scream on the right one's cross, the heals on its letters,
-- and all the buffs on the cross of both.
local HEAL = { "greater", "heal", "lesser" }
local function priest(x) return { { "fort" }, { "spirit" }, { "inner" }, { "sprot" }, { "shoot" }, x, { "res" }, MOUNT } end
P.PRIEST = {
    spells = {
        flash = 2061, lesser = 2050, heal = 2054, greater = 2060, renew = 139, shield = 17, penance = 402174, dispel = 527, abolish = 552, cure = 528,
        fort = 1243, pfort = 21562, spirit = 14752, pspirit = 27681, sprot = 976, pprot = 27683, ward = 6346, infusion = 10060, mending = 401859,
        grace = 1277370, plan = 1277462, levitate = 1706, res = 2006, pain = 589, plague = 2944, embrace = 15286, death = 401955, burn = 8129,
        chastise = 1277331, shackle = 9484, silence = 15487, shoot = 5019, blast = 8092, flay = 15407, fire = 14914, smite = 585, focus = 14751,
        poh = 596, nova = 15237, well = 724, fade = 586, scream = 8122, sacrifice = 1277324, flashbang = 1277455, form = 15473, inner = 588,
        desperate = 19236, soothe = 453, control = 605, vision = 2096,
    },
    rest = { "shackle", "infusion", "focus", "shield", "renew", "blast", "fire", "pain", "smite", "silence", "ward", "plan", "pfort", "pspirit", "pprot", "burn", "flashbang", "levitate", "control", "soothe", "vision" },
    plans = {
        PRIEST_DISCIPLINE = {
            N = { { "shield" }, { "penance", "renew" }, HEAL, { "flash", "smite" } },
            R = { { "fade" }, { "scream" }, { "infusion", "focus" }, { "desperate", "chastise" }, { "renew" }, { "mending", "grace" }, { "nova", "fire" }, { "poh" } },
            L = left({ "dispel" }, { "abolish", "cure" }, { "pain" }, { "smite" }),
            B = priest({ "ward" }), rest = {} },
        PRIEST_HOLY = {
            N = { { "renew" }, { "mending", "shield" }, HEAL, { "flash", "smite" } },
            R = { { "fade" }, { "scream" }, { "penance", "well", "focus" }, { "desperate", "chastise" }, { "shield" }, { "grace", "fire" }, { "nova", "blast" }, { "poh" } },
            L = left({ "dispel" }, { "abolish", "cure" }, { "pain" }, { "smite" }),
            B = priest({ "ward" }), rest = {} },
        PRIEST_SHADOW = {
            N = { { "pain" }, { "blast" }, { "death", "plague" }, { "flay", "smite" } },
            R = { { "fade" }, { "scream" }, { "sacrifice", "focus" }, { "desperate", "renew" }, { "plague", "fire" }, { "embrace" }, { "silence" }, { "shield" } },
            L = left({ "dispel" }, { "abolish", "cure" }, HEAL, { "flash" }),
            B = priest({ "form", "ward" }), rest = { "renew" } },
    },
}

---- Shaman ---------------------------------------------------------------------------------------------
-- The totems stand together on both triggers: one of each element on the cross, those against something on the letters.
-- The shocks are side by side, both cures with both heals on the left trigger's letters, shield and weapon on the right cross.
local SHA_LEFT = left({ "poison" }, { "disease" }, { "wave" }, { "lesser" })
local SHIELD_L, SHIELD_W = { "lightning", "water" }, { "water", "lightning" }
local function totems(last) return { { "strength", "stoneskin" }, { "windfury", "grace" }, { "mana", "healing" }, { "searing", "magma" }, { "grounding" }, { "tremor" }, last or { "earthbind" }, MOUNT } end
P.SHAMAN = {
    spells = {
        wave = 331, lesser = 8004, chain = 1064, riptide = 408521, poison = 526, disease = 2870, walk = 546, breath = 131, res = 2008, flame = 8050,
        frost = 8056, earth = 8042, purge = 370, bolt = 403, cl = 421, storm = 17364, ns = 16188, tide = 16190, farseer = 425336, mastery = 16166,
        stoneskin = 8071, earthbind = 2484, tremor = 8143, strength = 8075, claw = 5730, magma = 8190, searing = 3599, nova = 408341, tongueTotem = 8227,
        healing = 5394, mana = 5675, cleansing = 8166, diseaseTotem = 8170, grace = 8835, grounding = 8177, windfury = 8512, windwall = 15107,
        call = 66842, recall = 36936, tcall = 437009, lightning = 324, water = 408510, rock = 8017, tongue = 8024, frostWeapon = 8033, wfWeapon = 8232,
        wolf = 2645, far = 6196,
    },
    rest = { "purge", "earthbind", "recall", "magma", "stoneskin", "claw", "healing", "grace", "tongueTotem", "cleansing", "diseaseTotem", "res", "tcall", "windwall", "frost", "walk", "breath", "far", "wfWeapon", "tongue" },
    plans = {
        SHAMAN_ELEMENTAL = {
            N = { { "flame", "earth" }, { "cl", "earth" }, { "call", "searing" }, { "bolt" } },
            R = { SHIELD_W, { "wolf" }, { "mastery", "ns" }, { "tongue", "rock" }, { "earth" }, { "frost" }, { "nova" }, { "magma" } },
            L = SHA_LEFT, B = totems(), rest = {} },
        SHAMAN_ENHANCEMENT = {
            N = { { "flame", "earth" }, { "nova", "searing" }, { "call", "searing" }, { "storm", "bolt" } },
            R = { SHIELD_L, { "wolf" }, { "farseer", "recall" }, { "wfWeapon", "rock" }, { "earth" }, { "frost" }, { "cl", "magma" }, { "bolt" } },
            L = SHA_LEFT, B = totems(), rest = {} },
        SHAMAN_RESTORATION = {
            N = { { "riptide", "flame" }, { "chain", "earth" }, { "wave" }, { "lesser", "bolt" } },
            R = { SHIELD_W, { "wolf" }, { "tide", "recall" }, { "ns", "rock" }, { "earth" }, { "frost" }, { "call" }, { "flame" } },
            L = left({ "poison" }, { "disease" }, { "purge" }, { "bolt" }), B = totems({ "res" }), rest = { "rock" } },
    },
}

---- Mage -----------------------------------------------------------------------------------------------
-- What hits many stands together on the right trigger's letters, what gets you away on its cross (the same four in every
-- spec but for the long cooldown), the buffs on the cross of both and what is conjured beside them.
local GEM, ARMOR = { "ruby", "citrine", "jade", "agate" }, { "mageArmor", "ice", "frostArmor" }
local MAG_LEFT = left({ "counter" }, { "poly" }, { "decurse" }, { "evocation" })
local function mage(armor, long) return { { "intellect" }, armor or ARMOR, { "teleports", "slow" }, long or { "fireWard" }, GEM, { "drink" }, { "food" }, MOUNT } end
P.MAGE = {
    spells = {
        frostbolt = 116, fireball = 133, blast = 2136, scorch = 2948, missiles = 5143, ablast = 400574, awrath = 1326079, ffb = 401502, lance = 1312002,
        counter = 2139, poly = 118, decurse = 475, intellect = 1459, brilliance = 23028, dampen = 604, amplify = 1008, slow = 130, blink = 1953,
        nova = 122, aoe = 1449, cone = 120, blizzard = 10, strike = 2120, block = 11958, fireWard = 543, frostWard = 6143, mshield = 1463,
        barrier = 11426, pom = 12043, power = 12042, combustion = 11129, pyro = 11366, wave = 11113, evocation = 12051, snap = 12472,
        frostArmor = 168, ice = 7302, mageArmor = 6117, agate = 759, jade = 3552, citrine = 10053, ruby = 10054, food = 587, drink = 5504, shoot = 5019,
    },
    groups = { teleports = { by = { 3561, 3562, 3563, 3565, 3566, 3567 } }, portals = { by = { 10059, 11416, 11417, 11418, 11419, 11420 } } },
    rest = { "frostWard", "shoot", "portals", "slow", "mshield", "scorch", "missiles", "fireball", "frostbolt", "brilliance", "dampen", "amplify" },
    plans = {
        MAGE_FROST = {
            N = { { "nova" }, { "cone", "blast" }, { "lance", "blast" }, { "frostbolt", "fireball" } },
            R = { { "blink" }, { "block" }, { "barrier", "mshield" }, { "snap" }, { "blast" }, { "aoe" }, { "blizzard" }, { "strike" } },
            L = MAG_LEFT, B = mage({ "ice", "mageArmor", "frostArmor" }), rest = {} },
        MAGE_FIRE = {
            N = { { "blast" }, { "pyro", "nova" }, { "scorch" }, { "ffb", "fireball", "frostbolt" } },
            R = { { "blink" }, { "block", "mshield" }, { "combustion", "mshield" }, { "nova" }, { "wave", "cone" }, { "aoe" }, { "blizzard" }, { "strike" } },
            L = MAG_LEFT, B = mage(), rest = { "cone" } },
        MAGE_ARCANE = {
            N = { { "blast" }, { "missiles" }, { "awrath", "scorch" }, { "ablast", "frostbolt", "fireball" } },
            R = { { "blink" }, { "block", "mshield" }, { "power", "mshield" }, { "nova" }, { "pyro", "cone" }, { "aoe" }, { "blizzard" }, { "strike" } },
            L = MAG_LEFT, B = mage(nil, { "pom", "fireWard" }), rest = { "fireWard" } },
    },
}

---- Warlock --------------------------------------------------------------------------------------------
-- The curses are the four letters of the left trigger, what frightens stands on the right one's cross with Life Tap, both
-- drains side by side, and the demons on the cross of both (their orders and skills have the game's own buttons).
local WLK_LEFT = left({ "elements", "weakness" }, { "reckless" }, { "tongues" }, { "weakness", "exhaustion" })
local WLK_CROSS = { "fear", "howl", "coil", "tap" }
local STONE, SOUL = { "hs5", "hs4", "hs3", "hs2", "hs1" }, { "ss5", "ss4", "ss3", "ss2", "ss1" }
local function warlock(n, x, y, b, a, up, more)
    local r = {}
    for i, key in ipairs(WLK_CROSS) do r[i] = { key } end
    r[5], r[6], r[7], r[8] = x, y, b, a
    return { N = n, R = r, L = WLK_LEFT, B = { { "demons", "voidwalker" }, up, { "funnel" }, { "felhunter", "succubus", "banish" }, STONE, SOUL, { "armor", "skin" }, MOUNT }, rest = more }
end
P.WARLOCK = {
    spells = {
        agony = 980, corruption = 172, immolate = 348, siphon = 18265, drain = 689, dsoul = 1120, dmana = 5138, weakness = 702, reckless = 704,
        tongues = 1714, exhaustion = 18223, elements = 440892, doom = 603, amplify = 18288, sburn = 17877, incinerate = 412758, conflag = 1293817,
        wrack = 1316697, havoc = 1225228, fear = 5782, banish = 710, coil = 6789, howl = 5484, breath = 5697, bolt = 686, searing = 5676,
        soulfire = 6353, rain = 5740, hellfire = 1949, tap = 1454, funnel = 755, hs1 = 6201, hs2 = 6202, hs3 = 5699, hs4 = 11729, hs5 = 11730,
        ss1 = 693, ss2 = 20752, ss3 = 20755, ss4 = 20756, ss5 = 20757, imp = 688, voidwalker = 697, succubus = 712, felhunter = 691,
        feldom = 18708, sacrifice = 18788, link = 19028, skin = 687, armor = 706, ward = 6229, ritual = 698, enslave = 1098, shoot = 5019,
    },
    mounts = { felsteed = 5784, dreadsteed = 23161 },
    groups = { demons = { by = { 688, 697, 712, 691 }, "imp", "voidwalker", "succubus", "felhunter" } },
    rest = { "shoot", "imp", "succubus", "felhunter", "voidwalker", "rain", "hellfire", "banish", "ward", "ritual", "breath", "link", "enslave", "dmana" },
    plans = {
        WARLOCK_AFFLICTION = warlock({ { "corruption" }, { "agony" }, { "siphon", "immolate" }, { "bolt" } },
            { "immolate", "searing" }, { "wrack", "shoot" }, { "drain" }, { "dsoul" }, { "amplify", "imp" }, { "rain" }),
        WARLOCK_DEMONOLOGY = warlock({ { "corruption" }, { "doom", "agony" }, { "immolate" }, { "bolt" } },
            { "searing" }, { "soulfire", "shoot" }, { "drain" }, { "dsoul" }, { "feldom", "imp" }, { "sacrifice", "link", "agony", "rain" }),
        WARLOCK_DESTRUCTION = warlock({ { "immolate" }, { "conflag", "corruption" }, { "incinerate", "searing" }, { "bolt" } },
            { "sburn", "drain" }, { "doom", "agony" }, { "rain", "dsoul" }, { "corruption", "shoot" }, { "havoc", "imp" }, { "soulfire", "agony", "drain", "dsoul" }),
    },
}

---- Druid ----------------------------------------------------------------------------------------------
-- One row of buttons serves every form, and the forms have the game's own button. Both cures with both heals are the left
-- trigger's letters, and the kit of the other form is the cross of both.
local DRU_LEFT = left({ "poison", "cpoison" }, { "curse" }, { "regrowth", "touch" }, { "rejuv" })
local function druid(cross) return { cross[1], cross[2], cross[3], cross[4], { "markWild" }, { "thorns" }, { "rebirth", "revive" }, MOUNT } end
local BEAR = { { "growl" }, { "swipe" }, { "bash" }, { "maul" } }
local CAT = { { "rake" }, { "rip" }, { "bite" }, { "shred", "claw" } }
local CHARGE, FAERIE = { "charge", "bearCharge" }, { "feralFire", "faerie" }
P.DRUID = {
    spells = {
        rejuv = 774, regrowth = 8936, touch = 5185, swift = 18562, growth = 408120, poison = 2893, cpoison = 8946, curse = 2782, markWild = 1126,
        gift = 21849, thorns = 467, innervate = 29166, rebirth = 20484, revive = 437138, moonfire = 8921, swarm = 5570, faerie = 770, feralFire = 16857,
        growl = 6795, roots = 339, hibernate = 2637, charge = 1238122, bearCharge = 16979, wrath = 5176, star = 2912, shred = 5221, claw = 1082,
        rake = 1822, ravage = 6785, pounce = 9005, rip = 1079, bite = 22568, maul = 6807, swipe = 779, lacerate = 414644, primal = 407995,
        shifting = 1322605, demo = 99, enrage = 5229, bash = 5211, tranquility = 740, hurricane = 16914, ns = 17116, prowl = 5215, dash = 1850,
        tiger = 5217, barkskin = 22812, frenzied = 22842, challenge = 5209, cower = 8998, soothe = 2908, grasp = 16689,
    },
    own = { flyout = 262, spells = { 768, 5487, 9634, 783, 1066, 24858 } },
    rest = { "roots", "prowl", "dash", "innervate", "touch", "moonfire", "wrath", "demo", "enrage", "frenzied", "tiger", "faerie", "hibernate", "challenge", "gift", "grasp", "cower", "soothe", "tranquility" },
    plans = {
        DRUID_FERALDPS = {
            N = { { "rake", "moonfire" }, { "rip" }, { "bite" }, { "shred", "claw", "wrath" } },
            R = { CHARGE, { "barkskin" }, { "dash" }, { "prowl" }, { "shifting", "tiger" }, FAERIE, { "ravage" }, { "pounce" } },
            L = DRU_LEFT, B = druid(BEAR), rest = { "tiger" } },
        DRUID_FERALTANK = {
            N = { { "maul" }, { "swipe", "moonfire" }, { "primal", "demo" }, { "lacerate", "wrath" } },
            R = { CHARGE, { "barkskin" }, { "enrage" }, { "frenzied" }, { "growl" }, FAERIE, { "demo" }, { "bash" } },
            L = DRU_LEFT, B = druid(CAT), rest = { "challenge" } },
        DRUID_BALANCE = {
            N = { { "moonfire" }, { "swarm", "faerie" }, { "star" }, { "wrath" } },
            R = { { "grasp" }, { "barkskin" }, { "innervate" }, { "ns", "touch" }, { "roots" }, { "hibernate" }, { "faerie" }, { "hurricane" } },
            L = DRU_LEFT, B = druid({ { "prowl" }, { "dash" }, { "bash" }, { "touch" } }), rest = { "tranquility" } },
        DRUID_RESTORATION = {
            N = { { "rejuv" }, { "growth", "moonfire" }, { "touch" }, { "regrowth", "wrath" } },
            R = { { "ns", "grasp" }, { "barkskin" }, { "innervate" }, { "tranquility" }, { "swift", "faerie" }, { "swarm", "hurricane" }, { "moonfire" }, { "wrath" } },
            L = left({ "poison", "cpoison" }, { "curse" }, { "roots" }, { "hibernate" }), B = druid({ { "prowl" }, { "dash" }, { "bash" }, { "growl" } }), rest = { "gift", "faerie" } },
    },
}
