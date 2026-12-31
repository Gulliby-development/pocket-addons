local _, ns = ...
-- Made by tools/helper/build_buffs.lua, do not edit. Item id -> kind, level, what it gives.
-- From Forever Buff Advisor, Copyright (c) 2026 Grimnix, MIT (LICENSES.txt), by way of Gulli Buff Advisor.
ns.BuffItems = {
    [118] = { "health", 1, { RESTORE=80 } }, -- Minor Healing Potion
    [724] = { "food", 5, { STRENGTH=3 }, dur=900 }, -- Goretusk Liver Pie
    [787] = { "food", 1, { ATTACK_POWER=6 }, dur=900 }, -- Slitherskin Mackerel
    [858] = { "health", 3, { RESTORE=160 } }, -- Lesser Healing Potion
    [929] = { "health", 12, { RESTORE=320 } }, -- Healing Potion
    [954] = { "elixir", 10, { STRENGTH=5 }, dur=1800, group="STRENGTH" }, -- Scroll of Strength
    [955] = { "elixir", 5, { INTELLECT=4 }, dur=1800, group="INTELLECT" }, -- Scroll of Intellect
    [1017] = { "food", 15, { AGILITY=5 }, dur=900 }, -- Seasoned Wolf Kabob
    [1082] = { "food", 5, { INTELLECT=3 }, dur=900 }, -- Redridge Goulash
    [1177] = { "elixir", 0, { ARMOR=50 }, dur=3600, group="ARMOR" }, -- Oil of Olaf
    [1180] = { "elixir", 5, { STAMINA=4 }, dur=1800, group="STAMINA" }, -- Scroll of Stamina
    [1181] = { "elixir", 1, { SPIRIT=3 }, dur=1800, group="SPIRIT" }, -- Scroll of Spirit
    [1251] = { "bandage", 0, { RESTORE=66 }, skill=1 }, -- Linen Bandage
    [1477] = { "elixir", 25, { AGILITY=9 }, dur=1800, group="AGILITY" }, -- Scroll of Agility II
    [1478] = { "elixir", 15, { ARMOR=120 }, dur=1800, group="ARMOR" }, -- Scroll of Protection II
    [1710] = { "health", 21, { RESTORE=520 } }, -- Greater Healing Potion
    [1711] = { "elixir", 20, { STAMINA=8 }, dur=1800, group="STAMINA" }, -- Scroll of Stamina II
    [1712] = { "elixir", 15, { SPIRIT=7 }, dur=1800, group="SPIRIT" }, -- Scroll of Spirit II
    [2289] = { "elixir", 25, { STRENGTH=9 }, dur=1800, group="STRENGTH" }, -- Scroll of Strength II
    [2290] = { "elixir", 20, { INTELLECT=8 }, dur=1800, group="INTELLECT" }, -- Scroll of Intellect II
    [2454] = { "elixir", 1, { STRENGTH=4 }, dur=3600, group="STRENGTH" }, -- Elixir of Minor Strength
    [2455] = { "mana", 5, { RESTORE=160 } }, -- Minor Mana Potion
    [2456] = { "rejuv", 5, { RESTORE=120 } }, -- Minor Rejuvenation Potion
    [2457] = { "elixir", 2, { AGILITY=4 }, dur=3600, group="AGILITY" }, -- Elixir of Minor Agility
    [2458] = { "elixir", 2, { HEALTH=27 }, dur=3600, group="HEALTH" }, -- Elixir of Minor Fortitude
    [2581] = { "bandage", 0, { RESTORE=114 }, skill=20 }, -- Heavy Linen Bandage
    [2680] = { "food", 1, { AGILITY=1 }, dur=900 }, -- Spiced Wolf Meat
    [2681] = { "food", 1, { STRENGTH=1 }, dur=900 }, -- Roasted Boar Meat
    [2682] = { "food", 1, { INTELLECT=1 }, dur=900 }, -- Cooked Crab Claw
    [2683] = { "food", 5, { INTELLECT=3 }, dur=900 }, -- Crab Cake
    [2684] = { "food", 5, { AGILITY=3 }, dur=900 }, -- Coyote Steak
    [2685] = { "food", 15, { STRENGTH=5 }, dur=900 }, -- Succulent Pork Ribs
    [2687] = { "food", 5, { STRENGTH=3 }, dur=900 }, -- Dry Pork Ribs
    [2862] = { "weapon", 1, { WEAPON_DAMAGE=2 }, dur=1800, fits="edged" }, -- Rough Sharpening Stone
    [2863] = { "weapon", 5, { WEAPON_DAMAGE=3 }, dur=1800, fits="edged" }, -- Coarse Sharpening Stone
    [2871] = { "weapon", 15, { WEAPON_DAMAGE=4 }, dur=1800, fits="edged" }, -- Heavy Sharpening Stone
    [2888] = { "food", 1, { STRENGTH=1 }, dur=900 }, -- Beer Basted Boar Ribs
    [3012] = { "elixir", 10, { AGILITY=5 }, dur=1800, group="AGILITY" }, -- Scroll of Agility
    [3013] = { "elixir", 1, { ARMOR=60 }, dur=1800, group="ARMOR" }, -- Scroll of Protection
    [3220] = { "food", 5, { STRENGTH=3 }, dur=900 }, -- Blood Sausage
    [3239] = { "weapon", 1, { WEAPON_DAMAGE=2 }, dur=1800, fits="blunt" }, -- Rough Weightstone
    [3240] = { "weapon", 5, { WEAPON_DAMAGE=3 }, dur=1800, fits="blunt" }, -- Coarse Weightstone
    [3241] = { "weapon", 15, { WEAPON_DAMAGE=4 }, dur=1800, fits="blunt" }, -- Heavy Weightstone
    [3382] = { "elixir", 1, { HP5=2 }, dur=3600, group="HP5" }, -- Minor Troll's Blood Elixir
    [3383] = { "elixir", 10, { INTELLECT=3 }, dur=3600, group="INTELLECT" }, -- Elixir of Wisdom
    [3385] = { "mana", 14, { RESTORE=320 } }, -- Lesser Mana Potion
    [3388] = { "elixir", 15, { HP5=6 }, dur=3600, group="HP5" }, -- Lesser Troll's Blood Elixir
    [3389] = { "elixir", 16, { ARMOR=150 }, dur=3600, group="ARMOR" }, -- Elixir of Lesser Defense
    [3390] = { "elixir", 18, { AGILITY=8 }, dur=3600, group="AGILITY" }, -- Elixir of Lesser Agility
    [3391] = { "elixir", 20, { STRENGTH=8 }, dur=3600, group="STRENGTH" }, -- Elixir of Ogre Strength
    [3530] = { "bandage", 0, { RESTORE=161 }, skill=50 }, -- Wool Bandage
    [3531] = { "bandage", 0, { RESTORE=301 }, skill=75 }, -- Heavy Wool Bandage
    [3662] = { "food", 5, { AGILITY=3 }, dur=900 }, -- Crocolisk Steak
    [3663] = { "food", 1, { STAMINA=3 }, dur=900 }, -- Murloc Fin Soup
    [3664] = { "food", 15, { AGILITY=5 }, dur=900 }, -- Crocolisk Gumbo
    [3665] = { "food", 15, { STAMINA=5 }, dur=900 }, -- Curiously Tasty Omelet
    [3666] = { "food", 15, { STAMINA=5 }, dur=900 }, -- Gooey Spider Cake
    [3726] = { "food", 5, { STRENGTH=3 }, dur=900 }, -- Big Bear Steak
    [3727] = { "food", 15, { AGILITY=5 }, dur=900 }, -- Hot Lion Chops
    [3728] = { "food", 25, { AGILITY=10 }, dur=900 }, -- Tasty Lion Steak
    [3729] = { "food", 15, { STAMINA=5 }, dur=900 }, -- Soothing Turtle Bisque
    [3825] = { "elixir", 25, { HEALTH=120 }, dur=3600, group="HEALTH" }, -- Elixir of Lesser Fortitude
    [3826] = { "elixir", 26, { HP5=12 }, dur=3600, group="HP5" }, -- Troll's Blood Elixir
    [3827] = { "mana", 22, { RESTORE=520 } }, -- Mana Potion
    [3928] = { "health", 35, { RESTORE=800 } }, -- Superior Healing Potion
    [4419] = { "elixir", 35, { INTELLECT=12 }, dur=1800, group="INTELLECT" }, -- Scroll of Intellect III
    [4421] = { "elixir", 30, { ARMOR=180 }, dur=1800, group="ARMOR" }, -- Scroll of Protection III
    [4422] = { "elixir", 35, { STAMINA=12 }, dur=1800, group="STAMINA" }, -- Scroll of Stamina III
    [4424] = { "elixir", 30, { SPIRIT=11 }, dur=1800, group="SPIRIT" }, -- Scroll of Spirit III
    [4425] = { "elixir", 40, { AGILITY=13 }, dur=1800, group="AGILITY" }, -- Scroll of Agility III
    [4426] = { "elixir", 40, { STRENGTH=13 }, dur=1800, group="STRENGTH" }, -- Scroll of Strength III
    [4457] = { "food", 25, { INTELLECT=10 }, dur=900 }, -- Barbecued Buzzard Wing
    [4592] = { "food", 5, { ATTACK_POWER=10 }, dur=900 }, -- Longjaw Mud Snapper
    [4596] = { "sick", 5, { RESTORE=160 } }, -- Minor Discolored Healing Potion
    [4623] = { "fight", 33, { ARMOR=1000 }, dur=90 }, -- Lesser Stoneshield Potion
    [5095] = { "food", 5, { SPELL_DAMAGE=1 }, dur=900 }, -- Rainbow Fin Albacore
    [5206] = { "elixir", 0, { WEAPON_DAMAGE=1 }, dur=600, group="WEAPON_DAMAGE" }, -- Bogling Root
    [5472] = { "food", 1, { STAMINA=1 }, dur=900 }, -- Kaldorei Spider Kabob
    [5477] = { "food", 1, { INTELLECT=1 }, dur=900 }, -- Strider Stew
    [5479] = { "food", 5, { STAMINA=3 }, dur=900 }, -- Crispy Lizard Tail
    [5480] = { "food", 15, { STRENGTH=5 }, dur=900 }, -- Lean Venison
    [5525] = { "food", 1, { STAMINA=1 }, dur=900 }, -- Boiled Clams
    [5526] = { "food", 5, { STAMINA=3 }, dur=900 }, -- Clam Chowder
    [5527] = { "food", 15, { STAMINA=5 }, dur=900 }, -- Goblin Deviled Clams
    [5631] = { "rage", 4, {  }, class="WARRIOR,DRUID" }, -- Rage Potion
    [5633] = { "rage", 25, {  }, class="WARRIOR,DRUID" }, -- Great Rage Potion
    [5997] = { "elixir", 1, { ARMOR=50 }, dur=3600, group="ARMOR" }, -- Elixir of Minor Defense
    [6038] = { "food", 25, { STAMINA=10 }, dur=900 }, -- Giant Clam Scorcho
    [6149] = { "mana", 31, { RESTORE=800 } }, -- Greater Mana Potion
    [6290] = { "food", 1, { ATTACK_POWER=2 }, dur=900 }, -- Brilliant Smallfish
    [6373] = { "elixir", 18, { FIRE_DAMAGE=10 }, dur=3600, group="FIRE_DAMAGE" }, -- Elixir of Fire Power
    [6450] = { "bandage", 0, { RESTORE=400 }, skill=100 }, -- Silk Bandage
    [6451] = { "bandage", 0, { RESTORE=640 }, skill=125 }, -- Heavy Silk Bandage
    [6887] = { "food", 35, { SPELL_DAMAGE=22 }, dur=900 }, -- Spotted Yellowtail
    [6888] = { "food", 1, { STAMINA=1 }, dur=900 }, -- Herb Baked Egg
    [6890] = { "food", 1, { STRENGTH=1 }, dur=900 }, -- Smoked Bear Meat
    [7676] = { "rune", 5, { RESTORE=100 }, res="energy" }, -- Thistle Tea
    [7964] = { "weapon", 25, { WEAPON_DAMAGE=6 }, dur=1800, fits="edged" }, -- Solid Sharpening Stone
    [7965] = { "weapon", 25, { WEAPON_DAMAGE=6 }, dur=1800, fits="blunt" }, -- Solid Weightstone
    [8364] = { "food", 25, { ATTACK_POWER=20 }, dur=900 }, -- Mithril Head Trout
    [8410] = { "blasted", 55, { STRENGTH=25 }, dur=3600 }, -- R.O.I.D.S.
    [8411] = { "blasted", 55, { STAMINA=25 }, dur=3600 }, -- Lung Juice Cocktail
    [8412] = { "blasted", 55, { AGILITY=25 }, dur=3600 }, -- Ground Scorpok Assay
    [8423] = { "blasted", 55, { INTELLECT=25 }, dur=3600 }, -- Cerebral Cortex Compound
    [8424] = { "blasted", 55, { SPIRIT=25 }, dur=3600 }, -- Gizzard Gum
    [8544] = { "bandage", 0, { RESTORE=800 }, skill=150 }, -- Mageweave Bandage
    [8545] = { "bandage", 0, { RESTORE=1104 }, skill=175 }, -- Heavy Mageweave Bandage
    [8949] = { "elixir", 27, { AGILITY=15 }, dur=3600, group="AGILITY" }, -- Elixir of Agility
    [8951] = { "elixir", 29, { ARMOR=250 }, dur=3600, group="ARMOR" }, -- Elixir of Defense
    [9144] = { "rejuv", 35, { RESTORE=750 } }, -- Wildvine Potion
    [9155] = { "elixir", 37, { SPELL_DAMAGE=20 }, dur=3600, group="SPELL_DAMAGE" }, -- Arcane Elixir
    [9179] = { "elixir", 37, { INTELLECT=25 }, dur=3600, group="INTELLECT" }, -- Elixir of Greater Intellect
    [9187] = { "elixir", 38, { AGILITY=25 }, dur=3600, group="AGILITY" }, -- Elixir of Greater Agility
    [9206] = { "elixir", 48, { STRENGTH=25 }, dur=3600, group="STRENGTH" }, -- Elixir of Greater Strength
    [9264] = { "elixir", 40, { SHADOW_DAMAGE=40 }, dur=3600, group="SHADOW_DAMAGE" }, -- Elixir of Shadow Power
    [10305] = { "elixir", 45, { ARMOR=240 }, dur=1800, group="ARMOR" }, -- Scroll of Protection IV
    [10306] = { "elixir", 45, { SPIRIT=15 }, dur=1800, group="SPIRIT" }, -- Scroll of Spirit IV
    [10307] = { "elixir", 50, { STAMINA=16 }, dur=1800, group="STAMINA" }, -- Scroll of Stamina IV
    [10308] = { "elixir", 50, { INTELLECT=16 }, dur=1800, group="INTELLECT" }, -- Scroll of Intellect IV
    [10309] = { "elixir", 55, { AGILITY=17 }, dur=1800, group="AGILITY" }, -- Scroll of Agility IV
    [10310] = { "elixir", 55, { STRENGTH=17 }, dur=1800, group="STRENGTH" }, -- Scroll of Strength IV
    [10646] = { "bomb", 0, { DAMAGE=600 }, eng=205 }, -- Goblin Sapper Charge
    [11951] = { "rune", 0, { RESTORE=800 }, res="health" }, -- Whipper Root Tuber
    [11952] = { "rune", 0, { RESTORE=425 }, res="mana" }, -- Night Dragon's Breath
    [12209] = { "food", 15, { AGILITY=5 }, dur=900 }, -- Lean Wolf Steak
    [12210] = { "food", 15, { INTELLECT=5 }, dur=900 }, -- Roast Raptor
    [12212] = { "food", 35, { AGILITY=15 }, dur=900 }, -- Jungle Stew
    [12213] = { "food", 5, { STAMINA=3 }, dur=900 }, -- Carrion Surprise
    [12214] = { "food", 15, { STAMINA=5 }, dur=900 }, -- Mystery Stew
    [12215] = { "food", 25, { STAMINA=10 }, dur=900 }, -- Heavy Kodo Stew
    [12216] = { "food", 25, { INTELLECT=10 }, dur=900 }, -- Spiced Chili Crab
    [12217] = { "chili", 25, {  }, dur=600, melee=true }, -- Dragonbreath Chili
    [12218] = { "food", 35, { STAMINA=15 }, dur=900 }, -- Monster Omelet
    [12224] = { "food", 1, { INTELLECT=1 }, dur=900 }, -- Crispy Bat Wing
    [12404] = { "weapon", 35, { WEAPON_DAMAGE=8 }, dur=1800, fits="edged" }, -- Dense Sharpening Stone
    [12451] = { "elixir", 55, { STRENGTH=30 }, dur=1800, group="STRENGTH" }, -- Juju Power
    [12460] = { "elixir", 55, { ATTACK_POWER=40 }, dur=600, group="ATTACK_POWER" }, -- Juju Might
    [12643] = { "weapon", 35, { WEAPON_DAMAGE=8 }, dur=1800, fits="blunt" }, -- Dense Weightstone
    [12662] = { "rune", 0, { RESTORE=1200 }, res="mana" }, -- Demonic Rune
    [12820] = { "elixir", 45, { ATTACK_POWER=35 }, dur=1800, group="ATTACK_POWER", melee=true }, -- Winterfall Firewater
    [13442] = { "rage", 46, { STRENGTH=60 }, dur=20, class="WARRIOR,DRUID" }, -- Mighty Rage Potion
    [13443] = { "mana", 41, { RESTORE=1200 } }, -- Superior Mana Potion
    [13444] = { "mana", 49, { RESTORE=1800 } }, -- Major Mana Potion
    [13445] = { "elixir", 43, { ARMOR=450 }, dur=3600, group="ARMOR" }, -- Elixir of Greater Defense
    [13446] = { "health", 45, { RESTORE=1400 } }, -- Major Healing Potion
    [13447] = { "elixir", 38, { INTELLECT=18, SPIRIT=18 }, dur=3600, group="INTELLECT" }, -- Elixir of the Sages
    [13452] = { "elixir", 46, { AGILITY=25, CRIT=2 }, dur=3600, group="AGILITY" }, -- Elixir of the Mongoose
    [13453] = { "elixir", 45, { STAMINA=18, STRENGTH=18 }, dur=3600, group="STRENGTH" }, -- Elixir of Brute Force
    [13454] = { "elixir", 47, { SPELL_DAMAGE=35 }, dur=3600, group="SPELL_DAMAGE" }, -- Greater Arcane Elixir
    [13455] = { "fight", 46, { ARMOR=2000 }, dur=120 }, -- Greater Stoneshield Potion
    [13510] = { "flask", 50, { HEALTH=1200 }, dur=7200 }, -- Flask of the Titans
    [13511] = { "flask", 50, { MANA=2000 }, dur=7200 }, -- Flask of Distilled Wisdom
    [13512] = { "flask", 50, { SPELL_DAMAGE=150 }, dur=7200 }, -- Flask of Supreme Power
    [13851] = { "food", 25, { AGILITY=10 }, dur=900 }, -- Hot Wolf Ribs
    [13927] = { "food", 35, { ATTACK_POWER=30 }, dur=900 }, -- Cooked Glossy Mightfish
    [13928] = { "food", 35, { CRIT=1 }, dur=900 }, -- Grilled Squid
    [13929] = { "food", 35, { CRIT=1 }, dur=900 }, -- Hot Smoked Bass
    [13931] = { "food", 35, { SPELL_DAMAGE=22 }, dur=900 }, -- Nightfin Soup
    [13932] = { "food", 35, { ATTACK_POWER=40 }, dur=900 }, -- Poached Sunscale Salmon
    [13933] = { "food", 45, { SPELL_DAMAGE=28 }, dur=900 }, -- Lobster Stew
    [13934] = { "food", 45, { ATTACK_POWER=40 }, dur=900 }, -- Mightfish Steak
    [13935] = { "food", 45, { SPELL_DAMAGE=28 }, dur=900 }, -- Baked Salmon
    [14529] = { "bandage", 0, { RESTORE=1360 }, skill=200 }, -- Runecloth Bandage
    [14530] = { "bandage", 0, { RESTORE=2000 }, skill=225 }, -- Heavy Runecloth Bandage
    [15993] = { "bomb", 0, { DAMAGE=400 }, eng=260 }, -- Thorium Grenade
    [16766] = { "food", 35, { STAMINA=15 }, dur=900 }, -- Undermine Clam Chowder
    [16971] = { "food", 40, { SPIRIT=12, STAMINA=12 }, dur=900 }, -- Clamlette Surprise
    [17222] = { "food", 35, { STAMINA=15 }, dur=900 }, -- Spider Sausage
    [17708] = { "elixir", 28, { FROST_DAMAGE=15 }, dur=3600, group="FROST_DAMAGE" }, -- Elixir of Frost Power
    [18045] = { "food", 35, { AGILITY=15 }, dur=900 }, -- Tender Wolf Steak
    [18253] = { "rejuv", 50, { RESTORE=1600 } }, -- Major Rejuvenation Potion
    [18254] = { "food", 35, { INTELLECT=15 }, dur=900 }, -- Runn Tum Tuber Surprise
    [18262] = { "weapon", 50, { CRIT=2 }, dur=1800, fits="melee" }, -- Elemental Sharpening Stone
    [18269] = { "drink", 0, { STAMINA=10 }, dur=900 }, -- Gordok Green Grog
    [18284] = { "drink", 0, { INTELLECT=-5, SPIRIT=25 }, dur=900 }, -- Kreeg's Stout Beatdown
    [18588] = { "bomb", 30, { DAMAGE=250 } }, -- Ez-Thro Dynamite II
    [18641] = { "bomb", 0, { DAMAGE=400 }, eng=250 }, -- Dense Dynamite
    [20074] = { "food", 25, { AGILITY=10 }, dur=900 }, -- Heavy Crocolisk Stew
    [20452] = { "food", 45, { STRENGTH=20 }, dur=900 }, -- Smoked Desert Dumplings
    [20520] = { "rune", 0, { RESTORE=1200 }, res="mana" }, -- Dark Rune
    [20709] = { "drink", 0, { STAMINA=5 }, dur=900 }, -- Rumsey Rum Light
    [20744] = { "weapon", 5, { HEALING=8, SPELL_DAMAGE=8 }, dur=1800, fits="any", uses=5 }, -- Minor Wizard Oil
    [20745] = { "weapon", 20, { HEALING=10, MP5=5 }, dur=1800, fits="any", uses=5 }, -- Minor Mana Oil
    [20746] = { "weapon", 30, { HEALING=16, SPELL_DAMAGE=16 }, dur=1800, fits="any", uses=5 }, -- Lesser Wizard Oil
    [20747] = { "weapon", 40, { HEALING=20, MP5=10 }, dur=1800, fits="any", uses=5 }, -- Lesser Mana Oil
    [20750] = { "weapon", 40, { HEALING=24, SPELL_DAMAGE=24 }, dur=1800, fits="any", uses=5 }, -- Wizard Oil
    [21072] = { "food", 10, { SPELL_DAMAGE=4 }, dur=900 }, -- Smoked Sagefish
    [21114] = { "drink", 0, { STAMINA=10 }, dur=900 }, -- Rumsey Rum Dark
    [21151] = { "drink", 0, { STAMINA=15 }, dur=900 }, -- Rumsey Rum Black Label
    [21217] = { "food", 30, { SPELL_DAMAGE=7 }, dur=900 }, -- Sagefish Delight
    [21546] = { "elixir", 40, { HOLY_DAMAGE=40 }, dur=3600, group="HOLY_DAMAGE" }, -- Elixir of Holy Power
    [241650] = { "sick", 60, { RESTORE=2800 } }, -- Major Discolored Healing Potion
    [246948] = { "elixir", 45, { ATTACK_POWER=35 }, dur=1800, group="ATTACK_POWER", melee=true }, -- Distilled Firewater
    [247239] = { "sick", 3, { RESTORE=320 } }, -- Lesser Discolored Healing Potion
    [247240] = { "sick", 12, { RESTORE=640 } }, -- Discolored Healing Potion
    [247241] = { "sick", 21, { RESTORE=1040 } }, -- Greater Discolored Healing Potion
    [247242] = { "sick", 35, { RESTORE=1600 } }, -- Superior Discolored Healing Potion
    [247754] = { "elixir", 1, { SPELL_DAMAGE=5 }, dur=3600, group="SPELL_DAMAGE" }, -- Minor Arcane Elixir
    [247755] = { "elixir", 1, { WEAPON_DAMAGE=1 }, dur=3600, group="WEAPON_DAMAGE" }, -- Elixir of Minor Force
    [249865] = { "food", 1, { HEALING=2 }, dur=900 }, -- Peace Tea
    [249866] = { "food", 5, { HEALING=7 }, dur=900 }, -- Royal Tea
    [249867] = { "food", 15, { HEALING=11 }, dur=900 }, -- Root Tea
    [249868] = { "food", 25, { HEALING=22 }, dur=900 }, -- Triage Tea
    [249869] = { "food", 35, { HEALING=33 }, dur=900 }, -- Sunny Tea
    [249870] = { "food", 45, { HEALING=44 }, dur=900 }, -- Sage's Tea
    [249871] = { "food", 1, { SPIRIT=1 }, dur=900 }, -- Venomous Smoothie
    [249872] = { "food", 5, { SPIRIT=3 }, dur=900 }, -- Slimy Smoothie
    [249873] = { "food", 15, { SPIRIT=5 }, dur=900 }, -- Mrrggl Smrrthle
    [249874] = { "food", 25, { SPIRIT=10 }, dur=900 }, -- Calcified Smoothie
    [249875] = { "food", 35, { SPIRIT=15 }, dur=900 }, -- Spicy Smoothie
    [249876] = { "food", 45, { SPIRIT=20 }, dur=900 }, -- Wicked Smoothie
    [250065] = { "food", 35, { STRENGTH=15 }, dur=900 }, -- Savory Stag Sliders
    [250066] = { "food", 45, { INTELLECT=20 }, dur=900 }, -- Soaring Pamplona
    [250067] = { "food", 45, { INTELLECT=20 }, dur=900 }, -- Bat Hachee
    [250068] = { "food", 45, { STAMINA=20 }, dur=900 }, -- Savory Turtle Stew
    [250069] = { "food", 45, { AGILITY=20 }, dur=900 }, -- Flank au Poivre
    [250070] = { "food", 45, { STRENGTH=20 }, dur=900 }, -- Bear Bruscitti
    [250071] = { "food", 45, { STRENGTH=20 }, dur=900 }, -- Steaming Stag Steak
    [250072] = { "food", 45, { AGILITY=20 }, dur=900 }, -- Swiftstrike Steak
    [250073] = { "food", 25, { INTELLECT=10 }, dur=900 }, -- Raging Raptor Ribs
    [250074] = { "food", 25, { STRENGTH=10 }, dur=900 }, -- Bear Brisket
    [250075] = { "food", 45, { INTELLECT=20 }, dur=900 }, -- Prehistoric Pulled Raptor
    [250076] = { "food", 35, { INTELLECT=15 }, dur=900 }, -- Raptor Rouladen
    [250077] = { "food", 5, { INTELLECT=3 }, dur=900 }, -- Twice-Spiced Raptor Slice
    [250078] = { "food", 25, { STAMINA=10 }, dur=900 }, -- Giant Scrambled Eggs
    [250079] = { "food", 1, { INTELLECT=1 }, dur=900 }, -- Tasty Raptor Bites
    [250080] = { "food", 5, { STAMINA=3 }, dur=900 }, -- Breakfast Omelette
    [250081] = { "food", 45, { STAMINA=20 }, dur=900 }, -- Clam Linguine
    [250328] = { "elixir", 55, { AGILITY=25, INTELLECT=25 }, dur=3600, group="AGILITY" }, -- Elixir of Cunning
    [250329] = { "elixir", 55, { ARMOR=500, HEALTH=400 }, dur=3600, group="HEALTH" }, -- Elixir of the Phalanx
    [250330] = { "elixir", 5, { HEALING=10 }, dur=3600, group="HEALING" }, -- Minor Cleric's Elixir
    [250331] = { "elixir", 25, { HEALING=20 }, dur=3600, group="HEALING" }, -- Lesser Cleric's Elixir
    [250332] = { "elixir", 45, { HEALING=30 }, dur=3600, group="HEALING" }, -- Cleric's Elixir
    [250333] = { "elixir", 55, { HEALING=40 }, dur=3600, group="HEALING" }, -- Greater Cleric's Elixir
    [250334] = { "elixir", 45, { HEALTH=200 }, dur=3600, group="HEALTH" }, -- Elixir of Fortitude
    [250335] = { "elixir", 55, { HEALTH=400 }, dur=3600, group="HEALTH" }, -- Elixir of Greater Fortitude
    [250336] = { "elixir", 55, { HP5=9, MP5=10 }, dur=3600, group="MP5" }, -- Elixir of Wicked Regeneration
    [250337] = { "elixir", 55, { CRIT=2, INTELLECT=25 }, dur=3600, group="INTELLECT" }, -- Elixir of the Owl
    [250338] = { "elixir", 55, { CRIT=2, SPIRIT=25 }, dur=3600, group="SPIRIT" }, -- Elixir of Sages
    [250339] = { "elixir", 5, { MP5=3 }, dur=3600, group="MP5" }, -- Minor Mageblood Elixir
    [250340] = { "elixir", 25, { MP5=6 }, dur=3600, group="MP5" }, -- Lesser Mageblood Elixir
    [250341] = { "elixir", 55, { MP5=20 }, dur=3600, group="MP5" }, -- Greater Mageblood Elixir
    [250342] = { "elixir", 25, { SPELL_DAMAGE=15 }, dur=3600, group="SPELL_DAMAGE" }, -- Lesser Arcane Elixir
    [250343] = { "elixir", 55, { NATURE_DAMAGE=40 }, dur=3600, group="NATURE_DAMAGE" }, -- Elixir of Nature Power
    [250344] = { "elixir", 5, { SPIRIT=3 }, dur=3600, group="SPIRIT" }, -- Elixir of Minor Spirit
    [250345] = { "elixir", 25, { SPIRIT=6 }, dur=3600, group="SPIRIT" }, -- Elixir of Lesser Spirit
    [250346] = { "elixir", 45, { SPIRIT=10 }, dur=3600, group="SPIRIT" }, -- Elixir of Spirit
    [250347] = { "elixir", 55, { SPIRIT=18 }, dur=3600, group="SPIRIT" }, -- Elixir of Greater Spirit
    [250348] = { "elixir", 55, { CRIT=2, SPIRIT=25 }, dur=3600, group="SPIRIT" }, -- Elixir of the Whale
    [250349] = { "elixir", 45, { STRENGTH=10 }, dur=3600, group="STRENGTH" }, -- Elixir of Strength
    [250350] = { "elixir", 55, { AGILITY=18, STRENGTH=18 }, dur=3600, group="STRENGTH" }, -- Elixir of Ferocity
    [250351] = { "elixir", 55, { CRIT=2, STRENGTH=25 }, dur=3600, group="STRENGTH" }, -- Elixir of the Grizzly
    [250353] = { "elixir", 25, { INTELLECT=6 }, dur=3600, group="INTELLECT" }, -- Elixir of Lesser Intellect
    [250354] = { "elixir", 45, { INTELLECT=10 }, dur=3600, group="INTELLECT" }, -- Elixir of Intellect
    [250932] = { "fight", 5, { SPELL_DAMAGE=7 }, dur=30 }, -- Minor Spellblasting Potion
    [250933] = { "fight", 15, { SPELL_DAMAGE=11 }, dur=30 }, -- Lesser Spellblasting Potion
    [250934] = { "fight", 25, { SPELL_DAMAGE=16 }, dur=30 }, -- Spellblasting Potion
    [250935] = { "fight", 35, { SPELL_DAMAGE=23 }, dur=30 }, -- Greater Spellblasting Potion
    [250936] = { "fight", 45, { SPELL_DAMAGE=33 }, dur=30 }, -- Superior Spellblasting Potion
    [250937] = { "fight", 55, { SPELL_DAMAGE=47 }, dur=30 }, -- Major Spellblasting Potion
    [250938] = { "fight", 5, { ATTACK_POWER=12 }, dur=30 }, -- Minor Frenzy Potion
    [250939] = { "fight", 15, { ATTACK_POWER=18 }, dur=30 }, -- Lesser Frenzy Potion
    [250940] = { "fight", 25, { ATTACK_POWER=28 }, dur=30 }, -- Frenzy Potion
    [250941] = { "fight", 35, { ATTACK_POWER=40 }, dur=30 }, -- Greater Frenzy Potion
    [250942] = { "fight", 45, { ATTACK_POWER=56 }, dur=30 }, -- Superior Frenzy Potion
    [250943] = { "fight", 55, { ATTACK_POWER=80 }, dur=30 }, -- Major Frenzy Potion
    [250944] = { "fight", 5, { HEALING=13 }, dur=30 }, -- Minor Mender's Potion
    [250945] = { "fight", 15, { HEALING=20 }, dur=30 }, -- Lesser Mender's Potion
    [250946] = { "fight", 25, { HEALING=31 }, dur=30 }, -- Mender's Potion
    [250947] = { "fight", 35, { HEALING=44 }, dur=30 }, -- Greater Mender's Potion
    [250948] = { "fight", 45, { HEALING=62 }, dur=30 }, -- Superior Mender's Potion
    [250949] = { "fight", 55, { HEALING=88 }, dur=30 }, -- Major Mender's Potion
    [260814] = { "bomb", 0, { DAMAGE=400 } }, -- SAF-T Clever Dynamite
    [260816] = { "bomb", 0, { DAMAGE=400 } }, -- EZ-Thro Thorium Grenade
    [260817] = { "bomb", 0, { DAMAGE=450 } }, -- EZ-Thro Dark Bomb
    [263509] = { "food", 5, { STAMINA=1 }, dur=900 }, -- Skywall Souffle
    [263512] = { "food", 5, { INTELLECT=1 }, dur=900 }, -- Pincer Bites
    [274273] = { "flask", 55, { HIT=2, STAMINA=30 }, dur=7200, zone=true }, -- Flask of Natural Accuracy
    [274274] = { "flask", 55, { CRIT=2, STAMINA=30 }, dur=7200, zone=true }, -- Flask of Natural Aggression
    [274275] = { "flask", 55, { EXPERTISE=2, STAMINA=30 }, dur=7200, zone=true, melee=true }, -- Flask of Natural Precision
    [274276] = { "flask", 55, { HASTE=2, STAMINA=30 }, dur=7200, zone=true }, -- Flask of Natural Swiftness
    [274947] = { "weapon", 5, { FIRE_DAMAGE=4 }, dur=3600, fits="staff", class="MAGE" }, -- Scroll of Imbue Lesser Flame
    [274971] = { "food", 25, { SPELL_DAMAGE=14 }, dur=900 }, -- Briny Seafood Stew
    [274976] = { "food", 25, { STRENGTH=10 }, dur=900 }, -- Plain Ol' Paletusk
    [275069] = { "elixir", 5, { INTELLECT=2 }, dur=3600, group="FAMILIAR", class="MAGE" }, -- Scroll of Rat Familiar
    [277483] = { "elixir", 16, { INTELLECT=6 }, dur=3600, group="FAMILIAR", class="MAGE" }, -- Scroll of Frog Familiar
    [277485] = { "weapon", 16, { FROST_DAMAGE=8 }, dur=3600, fits="staff", class="MAGE" }, -- Scroll of Imbue Frost
    [277493] = { "elixir", 25, { INTELLECT=12 }, dur=3600, group="FAMILIAR", class="MAGE" }, -- Scroll of Cat Familiar
    [277494] = { "weapon", 25, { HIT=0.5 }, dur=3600, fits="staff", class="MAGE" }, -- Scroll of Imbue Accuracy
    [277497] = { "weapon", 25, { FIRE_DAMAGE=12 }, dur=3600, fits="staff", class="MAGE" }, -- Scroll of Imbue Flame
    [277500] = { "weapon", 46, { FIRE_DAMAGE=20 }, dur=3600, fits="staff", class="MAGE" }, -- Scroll of Imbue Greater Flame
    [277501] = { "weapon", 46, { FROST_DAMAGE=20 }, dur=3600, fits="staff", class="MAGE" }, -- Scroll of Imbue Greater Frost
    [277502] = { "weapon", 46, { CRIT=1 }, dur=3600, fits="staff", class="MAGE" }, -- Scroll of Imbue Precision
    [286152] = { "food", 35, { ARMOR=150 }, dur=900 }, -- Plated Armorfish
}
