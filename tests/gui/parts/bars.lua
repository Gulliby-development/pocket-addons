-- Tests of the part "bars", owned by its thread. W is the fake client, W.Load() starts the addon.
local W, test, same = ...

local GAME = { "PlayerCastingBarFrame", "StatusTrackingBarManager", "StanceBar", "MultiBarBottomLeft", "MultiBarRight", "MultiBar5" }
-- The game's frames, some of them protected; a new parent in a fight is refused like in the game
local function game()
    for _, n in ipairs(GAME) do
        local f = CreateFrame("Frame", n)
        local safe = n == "PlayerCastingBarFrame" or n == "StatusTrackingBarManager"
        f.by = UIParent
        f.GetParent = function(s) return s.by end
        f.SetParent = function(s, p) if W.combat and not safe then W.blocked[#W.blocked + 1] = "SetParent " .. n end s.by = p end
        f.GetFrameStrata = function(s) return s.strata or "MEDIUM" end
        f.SetFrameStrata = function(s, v) s.strata = v end
        f.GetFrameLevel = function() return 3 end
        -- Nothing of ours may stand on the game's own table
        f.keys = 0 for _ in pairs(f) do f.keys = f.keys + 1 end
    end
end
local function untouched() for _, n in ipairs(GAME) do local c = 0 for _ in pairs(_G[n]) do c = c + 1 end
    same(c <= _G[n].keys + 1, true, "fields on " .. n) end end -- strata may join
local function where(n) return _G[n]:GetParent() == UIParent and "game" or "away" end

Enum.InputDeviceInterfaceType = { Mkb = 0, Gamepad = 1 }
Enum.StatusBarInterpolation = { Immediate = 0 }
Enum.StatusBarTimerDirection = { ElapsedTime = 0, RemainingTime = 1 }
local style, xp, xpMax, rest, atTop, cast, chan, forms, watched
C_InputInterfaceStyle = { GetCurrentStyle = function() return style end }
UnitXP, UnitXPMax, GetXPExhaustion = function() return xp end, function() return xpMax end, function() return rest end
GameRulesUtil = { IsPlayerAtEffectiveMaxLevel = function() return atTop end }
C_Reputation = { GetWatchedFactionData = function() return watched end }
UnitCastingInfo = function() if cast then return unpack(cast, 1, 9) end end
UnitChannelInfo = function() if chan then return unpack(chan, 1, 8) end end
UnitCastingDuration, UnitChannelDuration = function() return { "dur" } end, function() return { "dur" } end
GetNumShapeshiftForms = function() return #forms end
GetShapeshiftFormInfo = function(i) local f = forms[i] if f then return f.icon, f.on, f.can, f.id end end
GetShapeshiftFormCooldown = function(i) return forms[i] and forms[i].from or 0, forms[i] and forms[i].long or 0, 1 end
GameTooltip = GameTooltip or CreateFrame("Frame")

local function reset()
    UnitLevel = function() return W.level end -- another part's test may have left its own
    style, xp, xpMax, rest, atTop, cast, chan, watched = 1, 630, 1000, 0, false, nil, nil, nil
    forms = { { icon = 11, on = true, can = true, id = 465 }, { icon = 12, on = false, can = true, id = 7294 } }
    for _, n in ipairs({ "PocketGUICast", "PocketGUIXP", "PocketGUIStances", "PocketGUIStance1", "PocketGUIStance2", "PocketGUIStance3" }) do _G[n] = nil end
end
local function load(db) reset() return W.Load(db, game) end
local function spell(name, sec, icon) local a = GetTime() * 1000 return { name, name, icon or 5, a, a + sec * 1000, false, "c1", false, 1 } end

test("bars: the game's bars go away and come back", function()
    local HG = load()
    same(HG.State("bars"), "on")
    for _, n in ipairs(GAME) do same(where(n), "away", n) end
    untouched()
    HG.SetPart("bars", false)
    for _, n in ipairs(GAME) do same(where(n), "game", n) end
    same(PocketGUIXP:IsShown(), false) same(PocketGUIStances:IsShown(), false) same(PocketGUICast:IsShown(), false)
    HG.SetPart("bars", true)
    same(where("MultiBar5"), "away") same(PocketGUIXP:IsShown(), true)
end)
test("stances: round, one apart, the active one in a gold ring", function()
    load()
    local a, b = PocketGUIStance1, PocketGUIStance2
    local _, at = b:GetPoint()
    same(b.mask.texture:find("Round") ~= nil, true) same(b.icon.masked, b.mask)
    same(at, 29, "28 wide and 1 apart")
    same(a.icon:GetWidth() < b.icon:GetWidth(), true) same(a.inner:IsShown(), true) same(b.inner:IsShown(), false)
    W.Fire("PLAYER_REGEN_DISABLED")
    forms[1].on, forms[2].on = false, true W.Fire("UPDATE_SHAPESHIFT_FORM")
    same(a.icon:GetWidth() > b.icon:GetWidth(), true) same(#W.blocked, 0)
    W.Fire("PLAYER_REGEN_ENABLED")
end)
test("bars: with a keyboard the action bars stay the game's", function()
    local HG = load()
    style = 0 W.Fire("INPUT_DEVICE_INTERFACE_TRANSITION") W.Run(.1)
    same(where("MultiBarRight"), "game") same(where("PlayerCastingBarFrame"), "away")
    style = 1 W.Fire("PLAYER_REGEN_DISABLED") W.Fire("INPUT_DEVICE_INTERFACE_TRANSITION") W.Run(.1)
    same(where("MultiBarRight"), "game", "waits for the end of the fight")
    W.Fire("PLAYER_REGEN_ENABLED") same(where("MultiBarRight"), "away")
    -- the game took one back by itself
    MultiBarRight:SetParent(UIParent) W.Fire("EDIT_MODE_LAYOUTS_UPDATED") W.Run(.1) same(where("MultiBarRight"), "away")
    HG.DB("bars").hide = false W.ns.Bars.Refresh() same(where("MultiBarRight"), "game")
end)
test("bars: switched off in a fight, all comes back after it", function()
    local HG = load()
    W.Fire("PLAYER_REGEN_DISABLED") HG.SetPart("bars", false) W.Run(.2)
    W.Fire("PLAYER_REGEN_ENABLED") W.Run(.2)
    for _, n in ipairs(GAME) do same(where(n), "game", n) end
    same(PocketGUIStances:IsShown(), false)
end)
test("bars: another addon with bars, ours stand back", function()
    W.addons.EllesmereUIActionBars = true
    local HG = load()
    same(HG.State("bars"), "clash") W.addons.EllesmereUIActionBars = nil
    same(where("StanceBar"), "game") same(PocketGUIXP, nil, "nothing built")
end)
test("bars: broken saves", function()
    for _, db in ipairs({ { parts = { bars = 5 } }, { parts = { bars = { cast = "x", xp = 7, stances = {}, hide = 0 / 0 } } } }) do
        same(load(db).State("bars"), "on") same(PocketGUIXP:IsShown(), true)
    end
end)
test("xp: level, rested, bad answers, the top", function()
    local HG = load()
    local B = W.ns.Bars
    same(HG.xpBar, PocketGUIXP) same(PocketGUIXP.text:GetText(), "17, 63%") same(PocketGUIXP.done.value, .63)
    rest = 2000 W.Fire("UPDATE_EXHAUSTION") W.Run(.2)
    same(PocketGUIXP.text:GetText(), "17, 63%") same(PocketGUIXP.rest.value, 1)
    xpMax = 0 W.Fire("PLAYER_XP_UPDATE") W.Run(.2) same(PocketGUIXP:IsShown(), false)
    xpMax = 1000 xp = W.Hide(5) W.Fire("PLAYER_XP_UPDATE") W.Run(.2) same(PocketGUIXP:IsShown(), false)
    xp = 1 atTop = true W.Fire("PLAYER_LEVEL_UP") W.Run(.2) same(PocketGUIXP:IsShown(), false, "no reputation watched")
    watched = { name = "Штормград", currentReactionThreshold = 3000, nextReactionThreshold = 9000, currentStanding = 6000 }
    W.Fire("UPDATE_FACTION") W.Run(.2) same(PocketGUIXP.text:GetText(), "Штормград: 50%")
    same((select(2, B.XPView())), 0)
end)
test("xp: experience per hour", function()
    load()
    local B = W.ns.Bars
    xp, xpMax, atTop, rest = 100, 1000, false, 0
    local function text() W.Fire("PLAYER_XP_UPDATE") W.Run(.2) return PocketGUIXP.text:GetText() .. "|" .. PocketGUIXP.rate:GetText() end
    text() W.Run(1800) xp = 600
    same(text(), "17, 60%|2.0k XP/ч")
    xp = W.Hide(7) text() xp = 600 same(text(), "17, 60%|2.0k XP/ч", "a hidden answer spoils nothing")
    W.Run(1000) same(PocketGUIXP.rate:GetText(), "", "nothing gained for a quarter of an hour")
    same(B.XPRate(10, 1200, 18), "1.6k", "a new level: the rest of the old one counts") 
end)
test("cast: runs, ends, is delayed, is interrupted", function()
    load()
    local f = PocketGUICast
    same(f:IsShown(), false)
    cast = spell("Вспышка Света", 2) W.Fire("UNIT_SPELLCAST_START", "target") same(f:IsShown(), false, "not ours")
    W.Fire("UNIT_SPELLCAST_START", "player") same(f:IsShown(), true) same(f.name:GetText(), "Вспышка Света")
    W.Run(1) same(math.abs(f.bar.value - .5) < .01, true, "half") same(f.time:GetText(), "1.0")
    cast[5] = cast[5] + 2000 W.Fire("UNIT_SPELLCAST_DELAYED", "player") same(f.time:GetText(), "3.0")
    W.Fire("UNIT_SPELLCAST_FAILED", "player") same(f.name:GetText(), "Вспышка Света", "another spell failed")
    cast = nil W.Fire("UNIT_SPELLCAST_STOP", "player") same(f.bar.value, 1)
    W.Fire("UNIT_SPELLCAST_INTERRUPTED", "player") same(f.name:GetText(), "Прервано")
    W.Run(1) same(f:IsShown(), false)
    cast = spell("Свет", 1) W.Fire("UNIT_SPELLCAST_START", "player") cast = nil W.Fire("UNIT_SPELLCAST_STOP", "player")
    W.Fire("UNIT_SPELLCAST_FAILED", "player") same(f.name:GetText(), "Свет", "a press too early is no break")
    W.Run(.4) same(f:IsShown(), false)
end)
test("cast: a channel drains, a lost stop never leaves the bar", function()
    load()
    local f = PocketGUICast
    chan = spell("Освящение", 4) W.Fire("UNIT_SPELLCAST_CHANNEL_START", "player") W.Run(1)
    same(math.abs(f.bar.value - .75) < .02, true)
    chan = nil W.Run(5) same(f:IsShown(), false)
end)
test("cast: hidden times in a fight", function()
    load()
    local f, given = PocketGUICast
    f.bar.SetTimerDuration = function(_, d) given = d end
    W.Fire("PLAYER_REGEN_DISABLED")
    cast = { W.Hide("x"), W.Hide("x"), W.Hide(5), W.Hide(1), W.Hide(2), W.Hide(false), W.Hide("c"), W.Hide(true), W.Hide(1) }
    W.Fire("UNIT_SPELLCAST_START", "player") W.Run(1)
    same(f:IsShown(), true) same(given ~= nil, true)
    cast = nil W.Fire("UNIT_SPELLCAST_STOP", "player") W.Run(1) same(f:IsShown(), false)
    W.Fire("PLAYER_REGEN_ENABLED")
end)
test("stances: buttons, the active one, a fight, hidden answers", function()
    load()
    local a, b = PocketGUIStance1, PocketGUIStance2
    same(a.attrs.type, "spell") same(a.attrs.spell, 465) same(a.mark:IsShown(), true) same(b.mark:IsShown(), false)
    W.Fire("PLAYER_REGEN_DISABLED")
    forms[1].on, forms[2].on = false, true W.Fire("UPDATE_SHAPESHIFT_FORM")
    same(a.mark:IsShown(), false) same(b.mark:IsShown(), true)
    forms[2].on, forms[2].can, forms[2].from, forms[2].long = W.Hide(false), W.Hide(true), W.Hide(1), W.Hide(2)
    W.Fire("UPDATE_SHAPESHIFT_COOLDOWN") same(b.mark:IsShown(), true, "keeps its look")
    forms[2] = { icon = 12, on = false, can = true, id = 7294 }
    forms[3] = { icon = 13, on = false, can = false, id = 19746 }
    W.Fire("UPDATE_SHAPESHIFT_FORMS") same(PocketGUIStance3, nil)
    W.Fire("PLAYER_REGEN_ENABLED") same(PocketGUIStance3.attrs.spell, 19746)
    forms = {} W.Fire("UPDATE_SHAPESHIFT_FORMS") same(PocketGUIStances:IsShown(), false) same(a:IsShown(), false)
end)
