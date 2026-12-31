-- Pocket Combat on a fake client. Run from the top of the repository: lua5.1 tests/combat/test.lua
local fails, count = 0, 0
local function ok(v, what) count = count + 1 if not v then fails = fails + 1 print("FAIL: " .. what) end end
local function near(a, b) return a and math.abs(a - b) < .001 end
local W
local function fresh(setup)
    for k in pairs(package.loaded) do if k:find("combat") then package.loaded[k] = nil end end
    PocketCombatDB, PocketGUI = nil, nil
    W = dofile("tests/combat/wow.lua")
    -- Seal of Command and its second rank, Seal of the Crusader, Judgement, Consecration, Exorcism
    W.names = { [20375] = "Seal of Command", [20915] = "Seal of Command", [21082] = "Seal of the Crusader", [20154] = "Seal of Righteousness",
        [20271] = "Judgement", [26573] = "Consecration", [20116] = "Consecration", [879] = "Exorcism", [24275] = "Hammer of Wrath",
        [10333] = "Holy Strike", [853] = "Hammer of Justice", [2812] = "Holy Wrath" }
    W.known = { [20915] = true, [21082] = true, [20154] = true, [20271] = true, [20116] = true }
    if setup then setup(W) end
    return W.Load()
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
    local R, B = ns.Seals, ns.Block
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
    local list = B.Known()
    ok(#list == 2 and list[1] == 20271 and list[2] == 20116, "only known spells, each at the rank the character has")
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
    ok(row.count == 3 and row.icons[2].spell == 879, "a spell learned joins the row in its place")
    -- Holy Strike, WoW Forever's own paladin attack, was missing from the row
    W.known[10333] = true
    W.Fire("SPELLS_CHANGED")
    ok(row.icons[1].spell == 10333 and row.icons[2].spell == 20271, "Holy Strike stands first in the row")
    for _, id in ipairs({ 24275, 853, 2812 }) do W.known[id] = true end
    W.Fire("SPELLS_CHANGED")
    ok(row.count == B.MAX and #B.Known() == B.MAX, "the row never holds more than fits beside the seal")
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

do -- another class gets only the clock
    local ns = fresh(function(w) w.class = "WARRIOR" end)
    W.target = true
    W.Fire("PLAYER_TARGET_CHANGED")
    W.Enter(true) W.Swing(3) W.Cast(20915)
    ok(ns.frames.cooldowns == nil and ns.frames.swing == nil, "a warrior gets no paladin plates")
    ok(ns.frames.timer and ns.frames.timer:IsShown(), "but the fight's time")
end

do -- the switches
    local ns = fresh(function() PocketCombatDB = { timer = false, cooldowns = false, swing = false } end)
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
    ok(x == 623 and y == 566, "the clock stands right of the block")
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
    ok(x == 623 and w == 46 and h == 18, "and their boxes")
    t.move(10, 20, 1)
    ok(PocketCombatDB.places.timer.x == 10 and t.moved(), "the setup moves them")
    t.reset()
    ok(not t.moved(), "and puts them back")
    ns = fresh(function(w) w.class = "MAGE" PocketGUI = { api = 1, Place = function(t) got[t.key] = t end } end)
    ok(got["PocketCombat:swing"].box() == nil and got["PocketCombat:timer"].box() ~= nil, "a plate the class never sees has no box")
    ns = fresh(function() PocketGUI = { api = 1, Place = function() error("broken") end } end)
    ok(ns.Places.Box("timer") == 623, "a broken Pocket GUI changes nothing")
    ns = fresh(function() PocketGUI = { Place = 1 } end)
    W.Enter(true)
    ok(ns.frames.timer.text.font == "Interface\\AddOns\\PocketGUI\\Fonts\\FiraSans-Bold.ttf" and ns.frames.timer.text.size >= 11, "Pocket GUI's letters, never under 11")
    ns = fresh(function(w) w.locale = "zhCN" PocketGUI = {} end)
    W.Enter(true)
    ok(ns.frames.timer.text.font == STANDARD_TEXT_FONT, "the game's letters for Chinese")
end

print(("%d checks, %d failed"):format(count, fails))
os.exit(fails == 0 and 0 or 1)
