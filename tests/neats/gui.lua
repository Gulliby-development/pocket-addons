-- With Pocket GUI beside us, and without it
local W, PN, ok, eq, clean = ...
local M, P, S, GP, V, db = PN.M, PN.P, PN.S, PN.GatherPlate, PN.V, PN.db
local old = _ECHAT_DB
local function chat() local a, b, c = PN.ChatFolded() return tostring(a) .. tostring(b) .. tostring(c) end
local function put(list) for k, v in pairs(list) do db[k] = v end end
put{ where = "chat", farmWhere = "bags", gatherWhere = "bags", stripWhere = "bar", feedWhere = "hero", feedSize = 100, feedOn = true, plate = 100, farmSize = 100, gatherSize = 100, stripSize = 100, meter = true, farmOn = true, gatherOn = true, strip = true }

-- without it: as before
PocketGUI = nil
eq(chat(), "truetruenil", "EllesmereUI's chat") _ECHAT_DB = nil eq(chat(), "falsefalsenil", "no chat that folds")
local lone = { M.Place() } eq(lone[2], 205, "the counter under a chat that stays")
_ECHAT_DB = old
local take = { M.Place() } eq(take[1], 2, "in the corner under the tabs")
local bar = EllesmereEAB_XPBar bar:Show()
eq(P.Place(), 721, "farm at EllesmereUI's bar") eq(S.Corner(), 308, "strip too")

-- broken or odd: as without it
for i, g in ipairs({ 5, {}, { api = 1 }, { api = "x", ChatFolded = function() return false end, XPBar = function() return bar end },
    { api = 1, ChatFolded = function() error("no") end, XPBar = function() error("no") end, Place = function() error("no") end },
    { api = 1, ChatFolded = function() return "yes" end, XPBar = function() return 7 end, Place = 3 },
    { api = 1, ChatFolded = function() return nil end, XPBar = function() return nil end },
    { api = 1, ChatFolded = function() return W.Hide(true) end, XPBar = function() return W.Hide({}) end },
    { api = 1, ChatFolded = function() end, XPBar = function() return { IsVisible = function() error("gone") end } end } }) do
    PocketGUI = g
    eq(chat(), "truetruenil", "chat, case " .. i) eq(P.Place(), 721, "farm, case " .. i) eq(S.Corner(), 308, "strip, case " .. i) V.Share() clean()
end

-- it runs: its answers come first
local folded, shows, places = true, true, {}
local own = W.Place("PocketGUIXP", 300, 16, 398, 18)
PocketGUI = { api = 1, ChatFolded = function() return folded end, XPBar = function() if shows then return own end end,
    Place = function(p) places[#places + 1] = p end }
eq(chat(), "truetruetrue", "its chat") local x, y = M.Place() eq(x, 0, "in the chat's corner") eq(y, 0, "at the very top") ok(M.Visible(), "shows")
-- open, it hides the counter, whichever of its windows is up (the first one goes when another tab is chosen)
local cf = ChatFrame1
folded = false
for i, at in ipairs({ 622, 40, false }) do
    ChatFrame1 = at and W.Place("ChatFrame1", 12, at, 380, 112) or nil
    W.Run(.5) ok(not M.Visible() and not M.f:IsShown(), "its chat is open: no counter, case " .. i)
    x, y = M.Place() eq(x + y, 0, "and its place stays the corner, case " .. i)
end
db.where = "own" ok(M.Visible(), "at a place of its own it stays") db.where = "chat"
ChatFrame1 = cf folded = true
W.Run(.5) ok(M.Visible(), "folded again: back")
local side = { PN.N.Base({}) } eq(side[4], 300, "the numbers beside the hero")
PocketGUI.State = function(k) return k == "units" and "on" or "off" end side = { PN.N.Base({}) } eq(side[4], 362, "over its target") side = { PN.N.Base({ taken = true }) } eq(side[2] .. side[3], "BOTTOM-110", "beside his effects, from the middle")
x, y = GP.Place() eq(x, 88, "gathering in the free corner")
for _, t in ipairs({ { 292, 259, 402, 632, 330, 362, 88, 576 }, { 251, 153, 361, 674, 224, 256, 151, 442 } }) do
    local cx, cy = t[1], t[2] PlayerFrame = { GetCenter = function() return cx, cy end, GetEffectiveScale = function() return 1 end }
    TargetFrame = { GetCenter = function() return t[4] + 100, cy end, GetEffectiveScale = function() return 1 end }
    side = { PN.N.Base({ taken = true }) } eq(side[3], t[3], "beside my box") eq(side[4], cy + 71, "a little over it") side = { PN.N.Base({}) } eq(side[3], t[4], "over the target") eq(side[4], cy + 103, "and its effects")
    x, y = GP.Place() eq(x, t[7], "gathering x") eq(y, t[8], "gathering y")
end
PlayerFrame, TargetFrame = nil, nil x, y = GP.Place() eq(y, UIParent:GetHeight() - 192, "over the touch buttons") PocketGUI.State = nil
eq(P.Place(), 706, "farm at its bar") eq(S.Corner(), 292, "strip at its bar") eq(GP.Place(), 703, "gathering too")
shows = false eq(P.Place(), 721, "its bar hides: the next one") bar:Hide() eq(P.Place(), 684, "no bar at all: on the screen") shows = true
own.GetBottom = function() return 700 end eq(P.Place(), 684, "its bar moved to the top is none to stand beside") own.GetBottom = function() return 16 end
W.Run(3) clean()

-- a wide screen: what has no bar to stand beside goes with the middle, and Pocket GUI's 4:3 layout keeps the left edge free
do
    local wide, w = UIParent.GetWidth, UIParent:GetWidth() shows = false bar:Hide()
    local near, far = P.Place(), S.Corner()
    UIParent.GetWidth = function() return w + 340 end
    eq(P.Place(), near + 170, "farm beside the middle") eq(S.Corner(), far + 170, "strip too")
    PocketGUI.State = function(k) return k == "units" and "on" or "off" end
    eq(M.Place(), 0, "the counter at the very edge") eq(GP.Place(), 88, "gathering too")
    PocketGUI.Inset = function() return 170 end eq(M.Place(), 170, "or at the layout's edge") eq(GP.Place(), 258, "gathering too")
    PocketGUI.Inset = function() return W.Hide(5) end eq(M.Place(), 0, "an odd answer is none")
    PocketGUI.Inset, PocketGUI.State, UIParent.GetWidth, shows = nil, nil, wide, true clean()
end

-- the shared editor
V.Share() eq(#places, 5, "five plates") local by = {} for _, p in ipairs(places) do by[p.key] = p end
for key, t in pairs({ meter = { "where", "x", "y", "plate", "chat", M }, farm = { "farmWhere", "farmX", "farmY", "farmSize", "bags", P },
    gather = { "gatherWhere", "gatherX", "gatherY", "gatherSize", "bags", GP }, strip = { "stripWhere", "stripX", "stripY", "stripSize", "bar", S },
    feed = { "feedWhere", "feedX", "feedY", "feedSize", "hero", PN.R } }) do
    local p, was = by["PocketNeats:" .. key], db[t[2]]
    ok(p and p.title and p.icon, key .. ": a name and an icon") ok(not p.moved(), key .. ": at its own place") eq(p.scale(), 1, key .. ": size")
    local ax, ay, aw, ah = p.box() ok(ax >= 0 and ay >= 0 and aw > 20 and ah > 20 and ax + aw <= 1025 and ay + ah <= 769, key .. ": on the screen")
    p.move(200, 300) local bx, by2, bw = p.box() eq(math.floor(bx + .5), 200, key .. ": x") eq(by2, 300, key .. ": y") eq(bw, aw, key .. ": as wide") ok(p.moved(), key .. ": moved")
    p.move(200, 300, 1.5) eq(db[t[4]], 150, key .. ": bigger") p.move(200, 300, 9) eq(db[t[4]], 200, key .. ": not past 200%")
    p.move(5000, -50) local cx, cy, cw = p.box() ok(cx + cw <= 1025 and cy >= 0, key .. ": kept on the screen")
    p.move("a", 5) p.move(W.Hide(4), 5) ok(p.box() == cx, key .. ": odd numbers do nothing")
    p.reset() ok(not p.moved(), key .. ": back") local dx, dy = p.box() eq(dx, ax, key .. ": the old x") eq(dy, ay, key .. ": the old y")
    W.combat = true p.move(1, 1) p.reset() ok(not p.moved(), key .. ": never in a fight") W.combat = false
    V.Open(V.SETTINGS_TAB) V.StartMove(key) p.move(1, 1) ok(db[t[1]] ~= "own", key .. ": not while ours moves it") V.EndMove(false) PocketNeatsWindow:Hide()
end
for key, k in pairs({ meter = "meter", farm = "farmOn", gather = "gatherOn", strip = "strip", feed = "feedOn" }) do db[k] = false eq(by["PocketNeats:" .. key].box(), nil, key .. ": off, not in the editor") db[k] = true end
W.Run(1) clean()
PocketGUI, _ECHAT_DB = nil, old own:Hide() bar:Show()
