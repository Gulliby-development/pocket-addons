-- Pocket Combat on a fake client. Run from the top of the repository: lua5.1 tests/combat/test.lua
local fails, count = 0, 0
local function ok(v, what) count = count + 1 if not v then fails = fails + 1 print("FAIL: " .. what) end end
local function near(a, b) return a and math.abs(a - b) < .001 end
local W
local function fresh(setup, before)
    for k in pairs(package.loaded) do if k:find("combat") then package.loaded[k] = nil end end
    PocketCombatDB, PocketGUI = nil, nil
    W = dofile("tests/combat/wow.lua")
    -- Seal of Command and its second rank, Seal of the Crusader, Judgement, Consecration, Exorcism
    W.names = { [20375] = "Seal of Command", [20915] = "Seal of Command", [21082] = "Seal of the Crusader", [20154] = "Seal of Righteousness",
        [20271] = "Judgement", [26573] = "Consecration", [20116] = "Consecration", [879] = "Exorcism", [24275] = "Hammer of Wrath",
        [10333] = "Holy Strike", [853] = "Hammer of Justice", [2812] = "Holy Wrath" }
    W.known = { [20915] = true, [21082] = true, [20154] = true, [20271] = true, [20116] = true }
    if setup then setup(W) end
    return W.Load(before)
end

do -- nothing is built before there is something to show
    local ns = fresh()
    ok(next(ns.frames) == nil, "no plate is built at load")
    ok(PocketCombatDB.copies == 3 and PocketCombatDB.timer == true, "the defaults are filled")
    ok(ns.Retribution(), "a paladin with the third tree is Retribution")
end

do -- the fight's time
    local ns = fresh()
    ok(ns.Block.ClockText(W.now) == nil, "no clock out of a fight")
    W.Enter(true)
    ok(ns.frames.timer and ns.frames.timer:IsShown(), "the clock shows when the fight starts")
    W.Run(65)
    ok(ns.Block.ClockText(W.now) == "1:05", "the clock counts minutes and seconds: " .. tostring(ns.Block.ClockText(W.now)))
    ok(PocketCombatDB.fight ~= nil, "the fight's start is saved")
    W.Enter(false)
    W.Run(3)
    ok(ns.Block.ClockText(W.now) == "1:05" and ns.frames.timer:IsShown(), "the time stays a little after the fight")
    W.Run(3)
    ok(not ns.frames.timer:IsShown(), "then the clock goes")
    ok(PocketCombatDB.fight == nil, "a fight that ended is not kept")
end

do -- a reload in a fight finds the fight again
    local ns = fresh(function(w) w.combat = true PocketCombatDB = { fight = { at = time() - 40 } } end)
    ok(ns.Block.ClockText(W.now) == "0:40", "the clock goes on after a reload: " .. tostring(ns.Block.ClockText(W.now)))
    ns = fresh(function(w) w.combat = true PocketCombatDB = { fight = { at = time() - 99999 } } end)
    ok(ns.Block.ClockText(W.now) == "0:00", "an old saved fight is not this one")
    ns = fresh(function() PocketCombatDB = { fight = { at = time() - 40 } } end)
    ok(ns.Block.ClockText(W.now) == nil and PocketCombatDB.fight == nil, "out of a fight a saved fight is dropped")
end

do -- the seal and its copies
    local ns = fresh()
    local R, B = ns.Rules.Seal, ns.Block
    W.Enter(true)
    ok(B.SealView(W.now) == nil, "no seal before one is cast")
    W.Cast(20915)
    local v = B.SealView(W.now)
    ok(v and v.key == "command" and v.copies == 0 and near(v.left, 30), "a seal cast in a fight is up for 30 seconds")
    W.Swing(3) W.Run(3) W.Swing(3)
    ok(B.SealView(W.now).copies == 2, "each main hand swing leaves a copy")
    W.Run(.1) W.Swing(3)
    ok(B.SealView(W.now).copies == 2, "a swing right after another is an extra attack and leaves none")
    W.Run(3) W.Swing(3, 1)
    ok(B.SealView(W.now).copies == 2, "an off hand swing leaves none")
    W.Swing(3)
    v = B.SealView(W.now)
    ok(v.copies == 3 and v.full, "at the player's number it is time to switch")
    ok(ns.frames.cooldowns.seal.count.text == "3", "the square shows the copies")
    W.Cast(20915)
    ok(B.SealView(W.now).copies == 3 and near(B.SealView(W.now).left, 30), "the same seal again keeps its copies and starts its time anew")
    W.Cast(20154)
    v = B.SealView(W.now)
    ok(v.key == "righteousness" and v.copies == 0, "another seal starts its copies anew")
    W.Cast(21082)
    W.Run(3) W.Swing(3)
    v = B.SealView(W.now)
    ok(v.key == "crusader" and v.copies == nil, "a seal that leaves no copy has no number")
    ok(ns.frames.cooldowns.seal.count.text == "", "and its square shows none")
    W.Cast(20271)
    ok(B.SealView(W.now).key == "crusader", "Judgement does not use the seal up")
    W.Run(31)
    ok(B.SealView(W.now) == nil, "a seal ends after 30 seconds")
    W.Swing(3)
    ok(R.state.copies == 0, "a swing without a seal counts nothing")
    W.Cast(SECRET)
    W.Fire("UNIT_SPELLCAST_SUCCEEDED", W.SECRET, "cast", 20915)
    W.Fire("PLAYER_SWING", W.SECRET, W.SECRET)
    ok(B.SealView(W.now) == nil, "hidden values change nothing")
    W.Cast(20915) W.Swing(3)
    W.Fire("PLAYER_DEAD")
    ok(B.SealView(W.now) == nil, "death ends the seal")
end

do -- out of a fight the aura says which seal is up
    local ns = fresh(function(w) w.auras[20915] = { expirationTime = w.now + 12 } end)
    local v = ns.Block.SealView(W.now)
    ok(v and v.key == "command" and near(v.left, 12), "a seal put up before the login is read from its aura")
    W.Enter(true) W.Swing(3)
    W.auras[20915] = nil
    W.Enter(false)
    ok(ns.Block.SealView(W.now) == nil, "a seal gone after the fight is gone")
    W.Enter(true) W.Cast(20915) W.Swing(3)
    W.combat, W.hideAuras = false, true
    W.Fire("PLAYER_REGEN_ENABLED")
    ok(ns.Block.SealView(W.now) ~= nil, "a hidden answer keeps what we counted")
end

do -- the row of cooldowns
    local ns = fresh()
    local B = ns.Block
    local list = B.Known(B.Out())
    ok(#list == 2 and list[1].id == 20271 and list[2].id == 20116, "only known spells, each at the rank the character has")
    ok(not B.RowShown(W.now), "no row without a fight or an enemy")
    W.target = true
    W.Fire("PLAYER_TARGET_CHANGED")
    local row = ns.frames.cooldowns
    ok(row and row:IsShown(), "the row shows with an enemy as the target")
    ok(row.icons[1].spell == 20271 and row.icons[1].cd.duration and row.icons[1].cd.duration.spell == 20271, "the game draws each cooldown itself")
    ok(not row.seal:IsShown(), "no seal square without a seal")
    W.Cast(20915)
    ok(row.seal:IsShown() and row.seal.tex.texture == "icon20915", "the seal's square shows the seal")
    ok(row.seal.cd.cooldown[2] == 30, "with its 30 seconds as a sweep")
    W.known[879] = true
    W.Fire("SPELLS_CHANGED")
    ok(row.count == 3 and row.icons[3].spell == 879, "a spell learned joins the row in its place")
    -- Holy Strike, WoW Forever's own paladin attack, was missing from the row
    W.known[10333] = true
    W.Fire("SPELLS_CHANGED")
    ok(row.icons[1].spell == 10333 and row.icons[2].spell == 20271, "Holy Strike stands first in the row")
    for _, id in ipairs({ 24275, 853, 2812 }) do W.known[id] = true end
    W.Fire("SPELLS_CHANGED")
    ok(row.count == B.MAX and #B.Known(B.Out()) == B.MAX, "the row never holds more than fits beside the seal")
    ok(32 + B.MAX * 28 - 2 <= ns.Places.list.cooldowns.w, "and that many fit the plate")
    W.target = false
    W.Fire("PLAYER_TARGET_CHANGED")
    ok(not row:IsShown(), "the row goes with the target")
    W.Enter(true)
    ok(row:IsShown(), "and shows in a fight")
    W.Enter(false) W.Run(6)
    ok(not row:IsShown(), "and goes a little after it")
end

do -- the swing bar
    local ns = fresh()
    W.Enter(true) W.Swing(3.04)
    local bar = ns.frames.swing
    ok(bar and bar:IsShown(), "a swing shows the bar")
    W.Run(1)
    ok(near(bar.fill.max, 3.04) and math.abs(bar.fill.value - 1) < .11, "it fills with the swing's time")
    W.Run(2.2)
    ok(not bar:IsShown(), "and goes when the swing is over")
    ns = fresh(function(w) w.tab = 1 end)
    W.Enter(true) W.Cast(20915) W.Swing(3)
    ok(ns.frames.swing == nil, "a Holy paladin gets no swing bar")
    ok(ns.Block.SealView(W.now).copies == nil, "and no copies on the seal")
    ok(ns.frames.cooldowns ~= nil, "but the cooldowns")
end

do -- a character with no talent points yet has no tree: only the clock
    local ns = fresh(function(w) w.class = "WARRIOR" w.tab = 0 end)
    W.target = true
    W.Fire("PLAYER_TARGET_CHANGED")
    W.Enter(true) W.Swing(3) W.Cast(20915)
    ok(ns.frames.cooldowns == nil and ns.frames.swing == nil, "without a tree no class plate")
    ok(ns.frames.timer and ns.frames.timer:IsShown(), "but the fight's time")
end

do -- the switches
    local ns = fresh(function() PocketCombatDB = { timer = false, cooldowns = false, swing = false, resource = false, points = false, procs = false, missing = false, cards = false } end)
    W.target = true
    W.Enter(true) W.Cast(20915) W.Swing(3)
    ok(next(ns.frames) == nil, "what is switched off is never built")
end

do -- broken saves
    local ns = fresh(function() PocketCombatDB = "x" end)
    ok(type(PocketCombatDB) == "table" and PocketCombatDB.swing == true, "a save that is no table is made anew")
    ns = fresh(function() PocketCombatDB = { copies = "many", places = 4, fight = { at = "x" }, timer = 1 } end)
    ok(PocketCombatDB.copies == 3 and type(PocketCombatDB.places) == "table" and PocketCombatDB.fight == nil and PocketCombatDB.timer == true, "odd values give way to the defaults")
    ns = fresh(function() PocketCombatDB = { copies = 0 / 0, places = { swing = { x = "a", y = {} }, timer = 7 } } end)
    ok(PocketCombatDB.copies == 3, "a number that is none gives way")
    local x, y = ns.Places.Box("swing")
    ok(near(x, 407) and near(y, 568), "a broken place is the default place")
    W.Enter(true)
    ok(ns.frames.timer:IsShown(), "and nothing breaks")
end

do -- places
    local ns = fresh()
    local P = ns.Places
    local x, y, w, h = P.Box("cooldowns")
    ok(x == 407 and y == 489 and w == 210 and h == 26, "the row stands over the cast bar on the board")
    x, y = P.Box("timer")
    ok(x == 489 and y == 469, "the clock stands over the row, clear of the target frame")
    W.sw, W.sh = 1365, 768
    x = P.Box("swing")
    ok(near(x, 577.5), "on a wide screen a plate goes with the middle")
    W.sw = 1024
    ok(P.Move("swing", 100, 200, 1.5), "a plate moves")
    x, y, w = P.Box("swing")
    ok(x == 100 and y == 200 and w == 315 and PocketCombatDB.places.swing.scale == 1.5, "and keeps its place and size")
    P.Move("swing", 5000, 5000, 9)
    x, y, w = P.Box("swing")
    ok(P.Scale("swing") == 2 and x == 1024 - 420 and y == 768 - 24, "a place off the screen comes back onto it")
    W.combat = true
    ok(not P.Move("swing", 1, 1, 1) and not P.Reset("swing"), "nothing moves in a fight")
    W.combat = false
    P.Reset("swing")
    ok(P.Box("swing") == 407, "a reset gives the default back")
    W.Enter(true) W.Swing(3)
    local p = ns.frames.swing.point
    ok(p[1] == "TOPLEFT" and p[4] == 407 and p[5] == -568, "a built plate is laid at its place")
end

do -- a guest of Pocket GUI's setup
    local got = {}
    local ns = fresh(function() PocketGUI = { api = 1, Place = function(t) got[t.key] = t end } end)
    ok(got["PocketCombat:cooldowns"] and got["PocketCombat:swing"] and got["PocketCombat:timer"], "the plates join Pocket GUI's setup")
    local t = got["PocketCombat:timer"]
    ok(t.title == "Fight timer" and t.addon == "Pocket Combat", "with their names")
    local x, y, w, h = t.box()
    ok(x == 489 and w == 46 and h == 18, "and their boxes")
    t.move(10, 20, 1)
    ok(PocketCombatDB.places.timer.x == 10 and t.moved(), "the setup moves them")
    t.reset()
    ok(not t.moved(), "and puts them back")
    ns = fresh(function(w) w.class = "MAGE" PocketGUI = { api = 1, Place = function(t) got[t.key] = t end } end)
    ok(got["PocketCombat:swing"].box() == nil and got["PocketCombat:timer"].box() ~= nil, "a plate the class never sees has no box")
    ns = fresh(function() PocketGUI = { api = 1, Place = function() error("broken") end } end)
    ok(ns.Places.Box("timer") == 489, "a broken Pocket GUI changes nothing")
    ns = fresh(function() PocketGUI = { Place = 1 } end)
    W.Enter(true)
    ok(ns.frames.timer.text.font == "Interface\\AddOns\\PocketGUI\\Fonts\\FiraSans-Bold.ttf" and ns.frames.timer.text.size >= 11, "Pocket GUI's letters, never under 11")
    ns = fresh(function(w) w.locale = "zhCN" PocketGUI = {} end)
    W.Enter(true)
    ok(ns.frames.timer.text.font == STANDARD_TEXT_FONT, "the game's letters for Chinese")
end

do -- a Retribution paladin's tree: what lights up, the missing seal, the procs, the mana
    local ns = fresh(function(w) w.known[10333] = true end)
    local B = ns.Block
    ok(ns.Tree() and ns.Tree().key == "retribution", "the rules have the tree of the talent tab")
    ok(ns.frames.missing == nil, "no missing seal without something to fight")
    W.target = true
    W.Fire("PLAYER_TARGET_CHANGED")
    local row = ns.frames.cooldowns
    ok(row.icons[1].spell == 10333 and row.icons[2].spell == 20271, "the tree's cooldowns lead the row")
    ok(row.icons[1].lit == true, "a cooldown that can be pressed is lit")
    ok(row.icons[2].lit == false, "Judgement is not lit without a seal")
    ok(ns.frames.missing and ns.frames.missing:IsShown() and ns.frames.missing.icon.tex.texture == "icon20915", "the square says that no seal is up")
    W.Cast(20915)
    ok(not ns.frames.missing:IsShown(), "and goes with the seal")
    W.Enter(true)
    W.Cast(10333)
    ok(row.icons[1].lit == false, "a spell just cast is not lit")
    W.Swing(3) W.Run(3) W.Swing(3) W.Run(3) W.Swing(3)
    W.Run(.3)
    ok(row.icons[2].lit == true, "Judgement lights up with three copies of the seal")
    W.Run(8)
    ok(row.icons[1].lit == true, "and Holy Strike again after its ten seconds")
    local power = ns.frames.resource
    ok(power and power:IsShown() and power.fill.value == W.SECRET, "the mana bar takes the hidden number as it is")
    local procs = ns.frames.procs
    local box
    for _, f in ipairs(W.frames) do if f.groups then box = f end end
    ok(procs and procs:IsShown() and box and box.unit == "player", "the game's own container draws the procs")
    local g = box.groups[1]
    ok(#box.groups == 1 and g.filter == "HELPFUL" and g.o.candidateFilters.includeSpellIDs[1] == 20050, "one group for each chance buff, by its ids")
    ok(ns.frames.points == nil, "a paladin has no combo points")
    W.Run(31)
    ok(ns.frames.missing:IsShown(), "a seal that ran out in the fight is told there: our own clock knows it")
    W.Enter(false) W.target = false W.Run(6)
    ok(not row:IsShown() and not power:IsShown() and not procs:IsShown() and not ns.frames.missing:IsShown(), "all of it goes after the fight")
end

do -- a long buff that is not up is told wherever the character goes, but not at rest and never on a guess
    local setup = function(w) w.tab = 2 w.names[25780] = "Righteous Fury" w.known[25780] = true end
    local ns = fresh(setup)
    local sq = ns.frames.missing
    ok(sq and sq:IsShown() and sq.key == "righteousFury", "Righteous Fury is missed out of a fight")
    W.buffs["Righteous Fury"] = { expirationTime = W.now + 900, duration = 1800 }
    W.Fire("UNIT_AURA", "player") W.Run(.5)
    ok(not sq:IsShown(), "and not once it is up")
    ns = fresh(function(w) setup(w) w.resting = true end)
    ok(ns.frames.missing == nil, "nothing is asked of a resting character")
    ns = fresh(function(w) setup(w) w.hideAuras = true end)
    ok(ns.frames.missing == nil, "a hidden answer is no missing buff")
end

do -- a rogue: energy, combo points, both hands
    local ns = fresh(function(w) w.class = "ROGUE" w.tab = 2 end)
    W.target = true
    W.Fire("PLAYER_TARGET_CHANGED")
    local power, points = ns.frames.resource, ns.frames.points
    ok(power and power:IsShown() and power.fill.value == 40 and power.fill.color[2] == .85, "the energy bar")
    ok(points and points:IsShown() and points.fill.value == 40, "the combo points as a bar the game fills")
    W.power = 60
    W.Fire("UNIT_POWER_UPDATE", "player")
    ok(power.fill.value == 60, "the bar follows the power")
    W.Fire("UNIT_POWER_UPDATE", W.SECRET)
    W.Enter(true)
    W.Swing(2, 1)
    ok(ns.frames.swing and ns.frames.swing:IsShown(), "an off hand swing shows the bar where the tree has both hands")
    ok(ns.frames.cooldowns.seal:IsShown() == false, "and no seal for a rogue")
end

do -- the player's own effects: counted by our own clock from the own cast
    local ns = fresh(function(w) w.class = "MAGE" w.tab = 1 w.names[9001] = "Test Dot" w.known[9001] = true end, function(n)
        local R = n.Rules
        R.RANKS.testDot = { 9001 }
        R.Class("MAGE", { timers = { testDot = { dur = 12, on = "target" } },
            trees = { { key = "test", tab = 1, mana = true, dots = { "testDot" } } } })
    end)
    W.target = true
    W.Enter(true)
    local row = ns.frames.cooldowns
    local b = row.fx[1]
    ok(b and b:IsShown() and b.state == "missing" and b.alpha == .45 and b.tex.grey, "an effect that is not on the enemy is a dim square")
    W.Cast(9001)
    ok(b.state == "up" and b.time.text == "12" and b.alpha == 1, "the own cast starts its time")
    W.Run(9.5)
    ok(b.state == "low" and b.time.text == "3" and b.time.color[2] == .3, "the last seconds are red")
    W.Cast(W.SECRET)
    W.Fire("UNIT_AURA", "target")
    ok(b.state == "low", "hidden answers change nothing")
    W.Run(3)
    ok(b.state == "missing" and b.time.text == "", "and it is missed again when the time is over")
    ok(row.effects == 1 and row.count == 0 and not row.seal:IsShown(), "the row holds what the tree has")
end

do -- a rule that breaks takes only the class's plates away
    local ns = fresh(function(w) w.class = "MAGE" w.tab = 1 end, function(n)
        n.Rules.Class("MAGE", { timers = {}, trees = { { key = "test", tab = 1, mana = true, Next = function() error("broken") end } } })
    end)
    W.target = true
    W.Enter(true)
    ok(ns.Block.Out() == nil and ns.frames.timer:IsShown(), "the clock goes on")
    ok(ns.frames.cooldowns and ns.frames.cooldowns.count == 0, "and the row is empty")
end

do -- the new plates: their places and Pocket GUI's setup
    local got = {}
    local ns = fresh(function(w) w.class = "ROGUE" w.tab = 1 PocketGUI = { api = 1, Place = function(t) got[t.key] = t end } end)
    local P = ns.Places
    local x, y, w, h = P.Box("resource")
    ok(x == 407 and y == 524 and w == 210 and h == 12, "the power stands over the cast bar")
    x, y = P.Box("points")
    ok(x == 407 and y == 517, "the points over it")
    x, y, w = P.Box("procs")
    ok(x + w == 401 and y == 504, "the proc squares end left of the block")
    x, y = P.Box("missing")
    ok(x == 623 and y == 504, "the missing buff stands right of it")
    ok(got["PocketCombat:points"].box() ~= nil and got["PocketCombat:resource"].title == "Power", "a rogue's plates join the setup")
    ns = fresh(function(w) PocketGUI = { api = 1, Place = function(t) got[t.key] = t end } end)
    ok(got["PocketCombat:points"].box() == nil and got["PocketCombat:resource"].box() ~= nil, "a paladin has the mana and no points")
end

do -- two sets of talents: the one that is on decides the row
    local ns = fresh(function(w) w.class = "PALADIN" w.tab = 3 end)
    local on = 2
    C_SpecializationInfo.GetActiveSpecGroup = function() return on end
    C_SpecializationInfo.GetCombatConfigIDForSpecGroup = function(g) return 700 + g end
    C_Traits = C_Traits or {}
    C_Traits.GetConfigInfo = function() return { treeIDs = { 1 } } end
    C_Traits.GetGroupDisplayInfoByTreeID = function() return { { groupID = 1, skillLineID = 594 }, { groupID = 2, skillLineID = 267 }, { groupID = 3, skillLineID = 184 } } end
    C_Traits.GetGroupCurrencyInfo = function(id) return { { traitNodeGroupID = id == 702 and 2 or 3, currencyInfos = { { spent = 30 } } } } end
    W.Fire("ACTIVE_TALENT_GROUP_CHANGED") ok(ns.MainTab() == 2 and not ns.Retribution(), "Protection, the second set")
    on = 1 W.Fire("ACTIVE_TALENT_GROUP_CHANGED") ok(ns.MainTab() == 3, "and back")
    C_Traits = nil
end

do -- a hunter's hawks: two at most, each with its own seconds
    local ns = fresh(function(w) w.class = "HUNTER" w.tab = 2 end)
    ok(ns.Rules.RANKS.deathWish[1] == 12328 and ns.Rules.RANKS.sweepingStrikes[1] == 12292, "Death Wish is Fury's, Sweeping Strikes is of Arms")
    local ids = ns.Rules.RANKS.summonHawk
    W.names[ids[1]] = "Summon Hawk" W.known[ids[1]] = true
    W.Fire("SPELLS_CHANGED")
    W.target = true
    W.Enter(true)
    local row = ns.frames.cooldowns
    ok(row.effects == 0 or row.fx[1].key ~= "summonHawk", "no hawk before one is sent")
    W.Cast(ids[1])
    local b = row.fx[1]
    ok(b and b.key == "summonHawk" and b.time.text == "18", "a hawk sent shows its 18 seconds")
    W.Run(7) W.Cast(ids[1])
    ok(row.fx[1].time.text == "11" and row.fx[2].key == "summonHawk" and row.fx[2].time.text == "18", "the second one stands beside it, the one that ends first in front")
    W.Run(9)
    ok(row.fx[1].state == "low" and row.fx[1].time.color[2] == .3, "its last seconds are red")
    W.Run(3.5)
    ok(row.fx[1].time.text == "6" and (row.effects < 2 or row.fx[2].key ~= "summonHawk"), "a hawk that flew off leaves the row")
    W.Fire("PLAYER_DEAD")
    ok(row.effects == 0 or row.fx[1].key ~= "summonHawk", "death ends them")
end

do -- a plate that fails is noted and takes no other with it; the last fight leaves a note
    local ns = fresh()
    local fill = ns.Block.FillRow
    ns.Block.FillRow = function() error("row broke") end
    W.target = true
    W.Enter(true)
    W.Fire("PLAYER_SWING", 3) -- told without its hand
    W.Run(1)
    ok(ns.frames.timer and ns.frames.timer:IsShown(), "the clock shows although the row fails")
    ok(ns.frames.resource and ns.frames.resource:IsShown(), "and the mana bar")
    ok(ns.frames.swing and ns.frames.swing:IsShown(), "a swing told without its hand is the main hand's")
    local e = PocketCombatDB.errors[1]
    ok(e and e.where == "row" and e.text:find("row broke") and e.n > 1 and #PocketCombatDB.errors == 1, "the fault is kept once, with its count")
    ns.Block.FillRow = fill
    W.Enter(false)
    local l = PocketCombatDB.last
    ok(l and l.tree == "retribution" and l.tab == 3 and l.swings == 1 and l.swing == "number,nil" and l.shown:find("timer"), "the last fight leaves a note of what was drawn")
    ns = fresh(function() PocketCombatDB = { errors = { 1, { text = 2 }, { where = "a", text = "b", n = 1 } }, last = 5 } end)
    ok(#PocketCombatDB.errors == 1 and PocketCombatDB.last == nil, "a broken list of faults is mended")
    ns = fresh()
    W.Fire("PLAYER_TARGET_CHANGED", W.SECRET)
    ok(true, "events go on")
end

do -- the copies of a seal matter only with Unsealed Wrath; each tree asks for its own seal
    local talent
    local function with(w) w.names[1311649] = "Seal of Fury" w.known[1311649] = true end
    local ns = fresh(function(w) with(w) w.tab = 2 end, function(n) n.Rules.Game.Talent = function(key) if key == "unsealedWrath" then return talent end return 0 end end)
    talent = 0
    W.target = true
    W.Fire("PLAYER_TARGET_CHANGED")
    ok(ns.frames.missing.key == "sealOfFury", "Protection is asked for Seal of Fury")
    W.Cast(20915)
    ok(not ns.frames.missing:IsShown(), "any seal that is up is enough")
    W.Enter(true) W.Swing(3) W.Run(3) W.Swing(3)
    ok(ns.Block.SealView(W.now).copies == nil and ns.frames.cooldowns.seal.count.text == "", "no number on the seal without the talent")
    ns = fresh(function(w) w.tab = 2 w.names[21084] = "Seal of Righteousness" end, function(n) n.Rules.Game.Talent = function() return 0 end end)
    W.target = true
    W.Fire("PLAYER_TARGET_CHANGED")
    ok(ns.frames.missing.key == "sealOfRighteousness", "a seal the character lacks gives way to one it has")
    ns = fresh(nil, function(n) n.Rules.Game.Talent = function(key) if key == "unsealedWrath" then return talent end return 0 end end)
    talent = 0
    W.target = true
    W.Fire("PLAYER_TARGET_CHANGED")
    ok(ns.frames.missing.key == "sealOfCommand", "Retribution is asked for Seal of Command")
    W.Cast(20915)
    W.Enter(true) W.Swing(3)
    W.Run(.3)
    ok(ns.Block.SealView(W.now).copies == nil, "Retribution without the talent has no number either")
    ok(ns.frames.cooldowns.icons[1].spell == 20271 and ns.frames.cooldowns.icons[1].lit == true, "and Judgement does not wait for copies")
    talent = 1
    W.Run(.3)
    ok(ns.Block.SealView(W.now).copies == 1 and ns.frames.cooldowns.icons[1].lit == false, "with the talent the swings count and Judgement waits")
end

do -- Hammer of Wrath in the row: dim until the target is low, lit with a thick edge then
    local ns = fresh(function(w) w.known[24275] = true w.unusable = { [24275] = true } end)
    W.target = true
    W.Enter(true)
    local how
    for _, b in ipairs(ns.frames.cooldowns.icons) do if b.spell == 24275 then how = b end end
    ok(how and how.wait == true and how.alpha == .4 and how.lit == false, "above a fifth of its health Hammer of Wrath is dim")
    W.unusable = nil
    W.Run(.3)
    ok(how.wait == false and how.alpha == 1 and how.lit == true and how.edge and how.edge:IsShown(), "and lit with its edge once the game says it can be used")
    ok(ns.frames.procs.lit:IsShown() and ns.frames.procs.lit.key == "hammerOfWrath", "the square left of the block says the same")
    W.unusable = { [24275] = true }
    W.Run(.3)
    ok(how.wait == true and not how.edge:IsShown(), "and dim again")
end

do -- every spell a tree names is a key of the spell list, and a tree never names one twice in a list
    local ns = fresh()
    local R = ns.Rules
    local bad = {}
    for class, def in pairs(R.CLASSES) do
        for _, tree in ipairs(def.trees) do
            for _, list in ipairs({ "cooldowns", "dots", "buffs", "lit", "missing" }) do
                local seen = {}
                for _, x in ipairs(tree[list] or {}) do
                    local key = R.Item(x)
                    if not R.RANKS[key] and not (type(x) == "table" and (x.up or x.known == false)) then bad[#bad + 1] = class .. " " .. tostring(tree.key) .. " " .. list .. " " .. tostring(key) end
                    if seen[key] and list ~= "missing" then bad[#bad + 1] = class .. " twice " .. tostring(key) end
                    seen[key] = true
                end
            end
            for _, p in ipairs(tree.procs or {}) do
                if not R.RANKS[p.buff] then bad[#bad + 1] = class .. " proc " .. tostring(p.buff) end
            end
        end
    end
    ok(#bad == 0, "every key of every tree is known: " .. table.concat(bad, ", "))
end

do -- a tank's debuffs and a rogue's Garrote show their time and never nag
    local ns = fresh(function(w) w.class = "WARRIOR" w.tab = 3 w.names[6343] = "Thunder Clap" w.known[6343] = true end)
    W.target = true
    W.Enter(true)
    local row = ns.frames.cooldowns
    local function fx(key) for i = 1, row.effects do if row.fx[i].key == key then return row.fx[i] end end end
    ok(fx("thunderClap") == nil, "Thunder Clap is not asked for while it is not on the enemy")
    W.Cast(6343)
    ok(fx("thunderClap") and fx("thunderClap").time.text == "10", "once cast, its time shows")
end

do -- a tank's big defensive runs in the row by our own clock
    local ns = fresh(function(w) w.class = "WARRIOR" w.tab = 3 w.names[871] = "Shield Wall" w.known[871] = true end)
    ok(ns.Rules.RANKS.shieldWall[1] == 871, "Shield Wall is a known key")
    W.target = true
    W.Enter(true)
    W.Cast(871)
    local b = ns.frames.cooldowns.fx[1]
    ok(b.key == "shieldWall" and b.time.text == "12", "Shield Wall shows its 12 seconds first in the row")
    W.Run(9.5)
    ok(b.state == "low" and b.time.color[2] == .3, "red shortly before it ends")
    W.Run(3)
    ok(ns.frames.cooldowns.fx[1].key ~= "shieldWall" or not ns.frames.cooldowns.fx[1]:IsShown(), "and gone after")
    W.Cast(871) W.Fire("PLAYER_DEAD")
    ok(#ns.Rules.Tank.Now(W.now) == 0, "death ends it")
end

do -- no next-step square on a handheld (the owner's word of 2027-01-02); a save of 0.2.8 loses its switch
    local ns = fresh(function(w) w.known[10333] = true PocketCombatDB = { next = true } end)
    W.target = true
    W.Enter(true)
    ok(ns.frames.next == nil and ns.Places.list.next == nil and PocketCombatDB.next == nil, "the rules' advice is not drawn")
    local x, y = ns.Places.Box("missing")
    ok(x == 623 and y == 504, "the missing buff stands right of the block again")
end

do -- the own interrupt: stopped, missed, or nothing to stop
    local function rogue(w) w.class = "ROGUE" w.tab = 2 w.names[1766] = "Kick" w.known[1766] = true end
    local ns = fresh(rogue)
    UnitCastingInfo = function() return W.casts end
    W.target = true
    W.Enter(true)
    W.casts = "Fireball"
    W.Cast(1766)
    ok(ns.frames.cards == nil, "no card before the game answers")
    W.Fire("UNIT_SPELLCAST_INTERRUPTED", "target")
    local c = ns.frames.cards
    ok(c and c:IsShown() and c.text.text == "Stopped" and c.icon.tex.texture == "icon1766", "a kick that stopped the cast says so")
    W.Run(3)
    ok(not c:IsShown(), "the card goes after a moment")
    W.Cast(1766)
    W.Fire("UNIT_COMBAT", "target", "DODGE")
    ok(c:IsShown() and c.text.text == "Missed", "a kick that was dodged is a miss")
    W.Run(3)
    W.casts = nil
    W.Cast(1766) W.Run(1)
    ok(c:IsShown() and c.text.text == "Too late", "a kick at a target that casts nothing came too late")
    W.Run(3)
    W.casts = W.SECRET
    W.Cast(1766) W.Run(1)
    ok(not c:IsShown(), "where the game hides the target's cast, nothing is claimed")
    W.Fire("UNIT_SPELLCAST_INTERRUPTED", W.SECRET)
    W.Fire("UNIT_COMBAT", "target", W.SECRET)
    ok(not c:IsShown(), "hidden answers change nothing")
    local x, y = ns.Places.Box("cards")
    ok(x == 295 and y == 468, "the card stands left of the block, over the proc squares")
    UnitCastingInfo = nil
end

print(("%d checks, %d failed"):format(count, fails))
os.exit(fails == 0 and 0 or 1)
