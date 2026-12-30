-- Where our frames stand. A place is kept per layout, so 4:3 and 16:9 never spoil each other.
-- A layout: "4x3" (a 4:3 screen), "16x9" (a wide one: what is in the middle stays there, what is at an edge stays at that edge)
-- and "tight" (the 4:3 one on a wide screen, all of it in the middle). The player's own places lie on top of each.
-- Only the scaffold's owner changes this file.
local _, ns = ...
local HG = ns.HG
local list, byKey = {}, {}
HG.W, HG.H = 1024, 768 -- the drawing board of every default place: the 4:3 screen in UI units

function HG.Wide()
    local w, h = UIParent:GetWidth(), UIParent:GetHeight()
    return h > 0 and w / h > 1.5
end
function HG.Shape()
    if not HG.Wide() then return "4x3" end
    return HG.db and HG.db.tight == true and "tight" or "16x9"
end
-- How far the layout's edges stand from the screen's: only "tight" leaves room there
function HG.Inset()
    if HG.Shape() ~= "tight" then return 0 end
    return math.floor((UIParent:GetWidth() - UIParent:GetHeight() * HG.W / HG.H) / 2 + .5)
end

-- A box on a screen, measured from the top left, as the nearest anchor and its offsets.
-- So a default drawn for 4:3 keeps its edge or its middle on a wide screen.
function HG.Anchor(x, y, w, h, sw, sh, at)
    local cx, cy = x + w / 2, y + h / 2
    local function off(side, row)
        return side == "LEFT" and x or side == "RIGHT" and x + w - sw or cx - sw / 2, row == "TOP" and -y or row == "BOTTOM" and sh - y - h or sh / 2 - cy
    end
    local side = cx < sw * .36 and "LEFT" or cx > sw * .64 and "RIGHT" or ""
    local row = cy < sh * .36 and "TOP" or cy > sh * .5 and "BOTTOM" or ""
    if at then -- a frame that belongs to one edge says so: the middle third is no rule for it
        side = at:find("LEFT") and "LEFT" or at:find("RIGHT") and "RIGHT" or ""
        row = at:find("TOP") and "TOP" or at:find("BOTTOM") and "BOTTOM" or ""
    end
    local ox, oy = off(side, row)
    local point = row .. side
    return point == "" and "CENTER" or point, ox, oy
end

-- The default place of a box of the board in the layout of now
function HG.Home(p)
    local point, x, y = HG.Anchor(p.x, p.y, p.w, p.h, HG.W, HG.H, p.at)
    local inset = point:find("LEFT") and HG.Inset() or point:find("RIGHT") and -HG.Inset() or 0
    return point, x + inset, y
end

-- HG.Place{ key, title, part, frame, x, y, w, h, icon, at (the anchor, when the nearest one is wrong) }: x, y, w, h on the 1024 by 768 board, from its top left.
-- Any frame of ours the player can move. The game's own frames go through the Edit Mode layout (Setup).
-- Register it when the frame is built. `lay = fn(point, x, y, scale)` replaces the plain SetPoint.
function HG.Place(p)
    assert(type(p.key) == "string" and p.x and p.y and p.w and p.h, "a place needs a key and a box")
    assert(p.frame or p.lay, "a place needs a frame")
    if not byKey[p.key] then list[#list + 1] = p end
    for i, old in ipairs(list) do if old.key == p.key then list[i] = p end end
    byKey[p.key] = p
    HG.Lay(p.key)
    return p
end
function HG.PlaceList() return list end

local function saved(make)
    local shape = HG.Shape()
    local t = HG.db.places[shape]
    if type(t) ~= "table" then t = {} if make then HG.db.places[shape] = t end end
    return t
end
local POINTS = { CENTER = 1, TOP = 1, BOTTOM = 1, LEFT = 1, RIGHT = 1, TOPLEFT = 1, TOPRIGHT = 1, BOTTOMLEFT = 1, BOTTOMRIGHT = 1 }

-- point, x, y, scale, and true when the player moved it
function HG.PlaceOf(key)
    local p = byKey[key]
    if not p then return end
    local s = HG.Custom() and saved()[key]
    if type(s) == "table" and POINTS[s.point] and HG.Num(s.x) and HG.Num(s.y) then
        return s.point, s.x, s.y, HG.Clamp(HG.Num(s.scale) or 1, .5, 2), true
    end
    local point, x, y = HG.Home(p)
    return point, x, y, 1, false
end

local function lay(p)
    local point, x, y, scale = HG.PlaceOf(p.key)
    if p.lay then return p.lay(point, x, y, scale) end
    p.frame:SetScale(scale)
    p.frame:ClearAllPoints()
    -- offsets count in the frame's own scale
    p.frame:SetPoint(point, UIParent, point, x / scale, y / scale)
end
function HG.Lay(key)
    local p = byKey[key]
    if p and HG.db then HG.AfterCombat("place:" .. key, function() lay(p) end) end
end
function HG.LayAll() for _, p in ipairs(list) do HG.Lay(p.key) end end

-- What stands under the minimap by default never lies on it and never leaves a gap: the game draws the map lower or bigger than our board
-- thinks, so its real foot counts (16 more for the coordinates under it). A place the player chose stays.
function HG.Low(key, point, y, scale)
    if not point:find("TOP") or select(5, HG.PlaceOf(key)) then return y end
    local m, top = Minimap, HG.Num(UIParent:GetHeight())
    local foot, a, b = m and m:IsVisible() and HG.Num(m:GetBottom()), m and HG.Num(m:GetEffectiveScale()), HG.Num(UIParent:GetEffectiveScale())
    if not (top and foot and a and b and b > 0) then return y end
    foot = foot * a / b
    if foot < top * .55 then return y end -- the map stands somewhere else
    return foot - top - 16
end
-- and its right edge is the map's right edge
function HG.Right(key, point, x, scale)
    if not point:find("RIGHT") or select(5, HG.PlaceOf(key)) then return x end
    local m, wide = Minimap, HG.Num(UIParent:GetWidth())
    local r, a, b = m and m:IsVisible() and HG.Num(m:GetRight()), m and HG.Num(m:GetEffectiveScale()), HG.Num(UIParent:GetEffectiveScale())
    if not (wide and r and a and b and b > 0) then return x end
    r = r * a / b - wide
    return r <= 0 and r > -60 - HG.Inset() and r or x
end
function HG.UnderMap(key, f, point, x, y, scale)
    f:SetPoint(point, UIParent, point, HG.Right(key, point, x, scale) / scale, HG.Low(key, point, y, scale) / scale)
end

function HG.Move(key, point, x, y, scale)
    if not byKey[key] or not POINTS[point] then return end
    saved(true)[key] = { point = point, x = x, y = y, scale = scale or select(4, HG.PlaceOf(key)) }
    HG.Lay(key)
end
function HG.ResetPlace(key)
    if key then saved()[key] = nil HG.Lay(key) else HG.db.places[HG.Shape()] = {} HG.LayAll() end
end

---------------------------------------------------------------------------
-- Plates of other addons (Pocket Neats, Pocket Helper). They keep their own place; we only show and move them.
-- PocketGUI.Place{ key, addon, title, icon, box = fn() -> x, y, w, h or nil, move = fn(x, y, scale),
--   reset = fn(), moved = fn() -> bool, scale = fn() -> number, min, max }
-- x, y from the screen's top left in UIParent units, w, h with the scale in them; no box = switched off, not shown.
local guests, guestBy = {}, {}
function HG.AddGuest(p)
    if type(p) ~= "table" or type(p.key) ~= "string" or type(p.box) ~= "function" or type(p.move) ~= "function" then return false end
    if guestBy[p.key] then
        for i, old in ipairs(guests) do if old.key == p.key then guests[i] = p end end
    else guests[#guests + 1] = p end
    guestBy[p.key] = p
    return true
end
function HG.Guests() return guests end

local function call(p, name, ...)
    if type(p[name]) ~= "function" then return end
    local r = { pcall(p[name], ...) }
    if not r[1] then HG.Safe(error, r[2]) return end
    return r[2], r[3], r[4], r[5]
end
-- x, y, w, h, scale, and whether the player moved it; nil while it is not there or answers something odd
function HG.GuestBox(key)
    local p = guestBy[key]
    if not p then return end
    local x, y, w, h = call(p, "box")
    x, y, w, h = HG.Num(x), HG.Num(y), HG.Num(w), HG.Num(h)
    if not (x and y and w and h) or w <= 0 or h <= 0 then return end
    return x, y, w, h, HG.Num(call(p, "scale")) or 1, call(p, "moved") == true
end
function HG.GuestMove(key, x, y, scale)
    local p = guestBy[key]
    if not p then return end
    if scale then scale = HG.Clamp(scale, HG.Num(p.min) or .5, HG.Num(p.max) or 2) end
    HG.AfterCombat("guest:" .. key, function() call(p, "move", x, y, scale) end)
end
function HG.GuestReset(key)
    local p = guestBy[key]
    if p then HG.AfterCombat("guest:" .. key, function() call(p, "reset") end) end
end

---------------------------------------------------------------------------
-- The choice of a layout, and of the player's own places on top of it. "Without" hides them, nothing is lost.
-- HG.db: shape (the layout of the last look), tight (the 4:3 layout on a wide screen), plain[layout] (without the own places), guests[layout][key] (own places of
-- other addons' plates while their layout is not in use: those addons know only one place)
function HG.Custom(shape) return not (type(HG.db.plain) == "table" and HG.db.plain[shape or HG.Shape()] == true) end
local function kept(shape, make)
    if type(HG.db.guests) ~= "table" then HG.db.guests = {} end
    local t = HG.db.guests[shape]
    if type(t) ~= "table" then t = {} if make then HG.db.guests[shape] = t end end
    return t
end
-- How many own places a layout has (the game's frames are counted by Setup)
function HG.OwnPlaces(shape)
    local n, here = 0, shape == HG.Shape()
    for _, p in pairs(type(HG.db.places[shape]) == "table" and HG.db.places[shape] or {}) do if type(p) == "table" then n = n + 1 end end
    for key, p in pairs(kept(shape)) do if type(p) == "table" and not (here and guestBy[key] and select(6, HG.GuestBox(key))) then n = n + 1 end end
    if here then for _, g in ipairs(guests) do if select(6, HG.GuestBox(g.key)) then n = n + 1 end end end
    return n
end
-- Other addons' plates know one place only: what they had in a layout is noted and given back when that layout is again
local function putAway(shape)
    for _, g in ipairs(guests) do
        local x, y, _, _, scale, moved = HG.GuestBox(g.key)
        if x and moved then
            kept(shape, true)[g.key] = { x = x, y = y, scale = scale }
            HG.GuestReset(g.key)
        end
    end
end
local function takeOut(shape)
    local t = kept(shape)
    for _, g in ipairs(guests) do
        local p = t[g.key]
        if type(p) == "table" and HG.Num(p.x) and HG.Num(p.y) then
            HG.GuestMove(g.key, p.x, p.y, HG.Num(p.scale))
            t[g.key] = nil
        end
    end
end
-- tight: true, false or nil (as it is). own: with the player's places or without. Not in a fight.
function HG.SetLayout(tight, own)
    if HG.InCombat() then return false end
    putAway(HG.Shape())
    if tight ~= nil then HG.db.tight = tight and true or nil end
    local shape = HG.Shape()
    if type(HG.db.plain) ~= "table" then HG.db.plain = {} end
    HG.db.plain[shape] = own == false or nil
    if own ~= false then takeOut(shape) end
    HG.db.shape = shape
    HG.LayAll()
    return true
end
-- The console went onto a big screen or came back: the plates of others follow like ours
local function another()
    if not HG.db then return end
    HG.AfterCombat("places:shape", function()
        local shape, old = HG.Shape(), HG.db.shape
        HG.db.shape = shape
        if type(old) ~= "string" or old == shape then return end
        putAway(old)
        if HG.Custom() then takeOut(shape) end
    end)
end
-- Back to the layout as it was made: the own places are gone
function HG.ResetLayout()
    HG.ResetPlace()
    for _, g in ipairs(guests) do if select(6, HG.GuestBox(g.key)) then HG.GuestReset(g.key) end end
    kept(HG.Shape())
    HG.db.guests[HG.Shape()] = nil
    if type(HG.db.plain) == "table" then HG.db.plain[HG.Shape()] = nil end
end

HG.On("UI_SCALE_CHANGED", function() HG.LayAll() end)
HG.On("DISPLAY_SIZE_CHANGED", function() another() HG.LayAll() end)
HG.On("PLAYER_ENTERING_WORLD", function() C_Timer.After(1, another) end) -- the others have joined by then
