-- The two buttons over the game: where they stand. Pocket GUI's Unlock mode moves them when that addon is there;
-- it is only asked, never needed: without it they stand where they always did.
local _, ns = ...
local L = ns.L
local P = {}
ns.Places = P
local I = "Interface\\Icons\\"
-- search: in the middle, and how far under the top edge: alone, under Pocket GUI's guide hint, and under Polestar's arrow in it
-- room: the left edge on the 4:3 board and how far its top is over the foot: a small icon low on the right, beside Polestar's buttons
P.list = {
    search = { title = L.PLACE_SEARCH, icon = I .. "INV_Misc_GroupLooking", w = 236, h = 44, top = 52, low = 82, arrow = 142 },
    room = { title = L.PLACE_BAGS, icon = I .. "INV_Misc_Bag_08", w = 36, h = 36, x = 924, foot = 90 },
}
local function readable(v) return not (issecretvalue and issecretvalue(v)) end
local function num(v) if readable(v) and type(v) == "number" and v == v and math.abs(v) < 1e5 then return v end end

-- Pocket GUI's own answer; nil without it, with an older one or when it breaks
function P.GUI(name, ...)
    local g = _G.PocketGUI
    if type(g) ~= "table" or type(g.api) ~= "number" or type(g[name]) ~= "function" then return end
    local good, a = pcall(g[name], ...)
    if good and readable(a) then return a end
end
local function there()
    local g = _G.PocketGUI
    return type(g) == "table" and type(g.api) == "number"
end
local function under(d)
    if not there() then return d.top end
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    return loaded and loaded("Polestar") and d.arrow or d.low
end
local function saved(key)
    local all = type(PocketHelperDB) == "table" and PocketHelperDB.places
    local p = type(all) == "table" and all[key]
    if type(p) == "table" and num(p.x) and num(p.y) then return p end
end
local function between(v, low, high) return math.max(low, math.min(high, v)) end
function P.Scale(key)
    local p = saved(key)
    return p and between(num(p.scale) or 1, .8, 2) or 1
end
-- x, y from the screen's top left, w, h with the scale in them
function P.Box(key)
    local d, p, s = P.list[key], saved(key), P.Scale(key)
    local sw, sh, w, h = UIParent:GetWidth(), UIParent:GetHeight(), d.w * s, d.h * s
    if p then return between(p.x, 0, math.max(0, sw - w)), between(p.y, 0, math.max(0, sh - h)), w, h end
    if d.foot then return d.x + math.max(0, (sw - sh * 4 / 3) / 2), sh - d.foot, w, h end -- on a wide screen it goes with the middle
    return (sw - w) / 2, under(d), w, h
end
function P.Lay(key)
    local d = P.list[key]
    if not d.frame then return end
    local x, y = P.Box(key)
    local s = P.Scale(key)
    d.frame:SetScale(s)
    d.frame:ClearAllPoints()
    d.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / s, -y / s)
end
function P.Add(key, frame) P.list[key].frame = frame P.Lay(key) end
function P.Move(key, x, y, scale)
    x, y = num(x), num(y)
    if not x or not y or InCombatLockdown() then return end
    if type(PocketHelperDB.places) ~= "table" then PocketHelperDB.places = {} end
    PocketHelperDB.places[key] = { x = x, y = y, scale = between(num(scale) or P.Scale(key), .8, 2) }
    P.Lay(key)
end
function P.Reset(key)
    if InCombatLockdown() then return end
    if type(PocketHelperDB.places) == "table" then PocketHelperDB.places[key] = nil end
    P.Lay(key)
end
function P.Share()
    for key, d in pairs(P.list) do
        P.GUI("Place", { key = "PocketHelper:" .. key, addon = "Pocket Helper", title = d.title, icon = d.icon, min = .8, max = 2,
            -- the player's switches: a button that never shows needs no place
            box = function() if key == "room" and not ns.Does("space") then return end return P.Box(key) end,
            scale = function() return P.Scale(key) end, moved = function() return saved(key) ~= nil end,
            move = function(x, y, scale) P.Move(key, x, y, scale) end, reset = function() P.Reset(key) end })
        P.Lay(key)
    end
end
ns.On("PLAYER_LOGIN", P.Share)
ns.On("DISPLAY_SIZE_CHANGED", function() for key in pairs(P.list) do P.Lay(key) end end)

-- The look of what lies over the game: a see-through black ground with a bright line at its foot, and Pocket GUI's
-- letters when it is there
local BOLD = ns.lang == "zh" and STANDARD_TEXT_FONT or "Interface\\AddOns\\PocketGUI\\Fonts\\FiraSans-Bold.ttf" -- that one has no Chinese signs
function P.Look(f, r, g, b)
    local back = f:CreateTexture(nil, "BACKGROUND")
    back:SetColorTexture(0, 0, 0, .6)
    back:SetAllPoints()
    if not r then return end
    local line = f:CreateTexture(nil, "BORDER")
    line:SetColorTexture(r, g, b, 1)
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")
    line:SetHeight(2)
end
function P.Font(fs, size)
    if not there() or not fs.SetFont then return end
    local grow = math.max(1, math.min(1.1, (num(UIParent:GetHeight()) or 768) / 768))
    if fs:SetFont(BOLD, math.floor(size * grow + .5), "") == false then fs:SetFontObject("GameFontHighlight") end
end
