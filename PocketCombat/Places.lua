-- Where the plates stand. Each is drawn once on the 1024 by 768 board and goes with the middle of the screen, so
-- it holds on 4:3 and 16:9. With Pocket GUI its setup moves them (they join it as guests through its public
-- global); without it they stay at their default places.
local _, ns = ...
local L = ns.L
local P = { BOARD_W = 1024, BOARD_H = 768, MIN = .8, MAX = 2 }
ns.Places = P
ns.frames = {}
-- x from the board's left, foot = from the plate's top to the board's bottom edge
P.list = {
    cooldowns = { title = L.COOLDOWNS, x = 407, foot = 279, w = 210, h = 26 },
    swing = { title = L.SWING, x = 407, foot = 200, w = 210, h = 12 },
    -- over the row, in the middle: right of the block the target frame's own buttons lie over it
    timer = { title = L.TIMER, x = 489, foot = 299, w = 46, h = 18 },
    resource = { title = L.RESOURCE, x = 407, foot = 244, w = 210, h = 12 },
    points = { title = L.POINTS, x = 407, foot = 251, w = 210, h = 5 },
    procs = { title = L.PROCS, x = 295, foot = 264, w = 106, h = 34 },
    next = { title = L.NEXT, x = 623, foot = 264, w = 34, h = 34 },
    missing = { title = L.MISSING, x = 659, foot = 264, w = 34, h = 34 },
}
function P.GUI(name, ...)
    local g = PocketGUI
    if type(g) ~= "table" or type(g.api) ~= "number" or type(g[name]) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(g[name], ...)
    if not ok or ns.Secret(a) then return nil end
    return a, b, c, d
end
local function saved(key)
    local p = ns.db and ns.db.places[key]
    if type(p) == "table" and ns.Num(p.x) and ns.Num(p.y) then return p end
end
function P.Scale(key)
    local p = saved(key)
    local s = p and ns.Num(p.scale) or 1
    return math.max(P.MIN, math.min(P.MAX, s))
end
-- x, y of the plate's top left from the screen's top left, its width and height, all with its scale in them
function P.Box(key)
    local d = P.list[key]
    if not d then return nil end
    local sw, sh = ns.Num(UIParent:GetWidth()) or P.BOARD_W, ns.Num(UIParent:GetHeight()) or P.BOARD_H
    local s = P.Scale(key)
    local w, h = d.w * s, d.h * s
    local p = saved(key)
    local x, y
    if p then x, y = p.x, p.y else x, y = sw / 2 + d.x - P.BOARD_W / 2, sh - d.foot end
    x = math.max(0, math.min(sw - w, x))
    y = math.max(0, math.min(sh - h, y))
    return x, y, w, h
end
function P.Lay(key)
    local f = ns.frames[key]
    if not f then return end
    local x, y = P.Box(key)
    local s = P.Scale(key)
    f:SetScale(s)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / s, -y / s)
end
function P.Move(key, x, y, scale)
    if not P.list[key] or not ns.Num(x) or not ns.Num(y) or InCombatLockdown() then return false end
    ns.db.places[key] = { x = x, y = y, scale = ns.Num(scale) or P.Scale(key) }
    P.Lay(key)
    return true
end
function P.Reset(key)
    if InCombatLockdown() then return false end
    ns.db.places[key] = nil
    P.Lay(key)
    return true
end
-- A plate nobody will ever see needs no place in the setup
local function some(list) return type(list) == "table" and #list > 0 end
function P.There(key)
    if not ns.db or ns.db[key] ~= true then return false end
    if key == "timer" then return true end
    local tree = ns.Tree()
    if key == "cooldowns" then return ns.Class() == "PALADIN" or tree ~= nil end
    if key == "swing" then return ns.Retribution() or (tree ~= nil and tree.swing ~= nil and tree.swing ~= false) end
    if not tree then return false end
    if key == "resource" then return tree.resource ~= nil or tree.mana == true end
    if key == "points" then return tree.points == "combo" end
    if key == "procs" then return some(tree.procs) or some(tree.lit) or some(tree.gates) end
    if key == "missing" then return some(tree.missing) end
    if key == "next" then return type(tree.Next) == "function" end
    return false
end
function P.Share()
    for key, d in pairs(P.list) do
        P.GUI("Place", { key = "PocketCombat:" .. key, addon = "Pocket Combat", title = d.title, icon = "Interface\\AddOns\\PocketCombat\\icon",
            min = P.MIN, max = P.MAX,
            box = function() if not P.There(key) then return end return P.Box(key) end,
            scale = function() return P.Scale(key) end, moved = function() return saved(key) ~= nil end,
            move = function(x, y, scale) P.Move(key, x, y, scale) end, reset = function() P.Reset(key) end })
    end
end
ns.On("PLAYER_LOGIN", P.Share)
ns.On("DISPLAY_SIZE_CHANGED", function() for key in pairs(P.list) do P.Lay(key) end end)

-- Pocket GUI's letters when it is there (they have no Chinese signs), else the game's
local BOLD = "Interface\\AddOns\\PocketGUI\\Fonts\\FiraSans-Bold.ttf"
function P.Font(text, size)
    local mine = ns.lang ~= "zh" and type(PocketGUI) == "table" and text:SetFont(BOLD, size, "OUTLINE")
    if not mine and not text:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE") then text:SetFontObject("GameFontHighlight") end
end
