-- Where our frames stand. A place is kept per screen shape, so 4:3 and 16:9 never spoil each other.
-- Only the scaffold's owner changes this file.
local _, ns = ...
local HG = ns.HG
local list, byKey = {}, {}
HG.W, HG.H = 1024, 768 -- the drawing board of every default place: the 4:3 screen in UI units

function HG.Shape()
    local w, h = UIParent:GetWidth(), UIParent:GetHeight()
    return h > 0 and w / h > 1.5 and "16x9" or "4x3"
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
    local s = saved()[key]
    if type(s) == "table" and POINTS[s.point] and HG.Num(s.x) and HG.Num(s.y) then
        return s.point, s.x, s.y, HG.Clamp(HG.Num(s.scale) or 1, .5, 2), true
    end
    local point, x, y = HG.Anchor(p.x, p.y, p.w, p.h, HG.W, HG.H, p.at)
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
    return foot - top - 20
end
-- and its right edge is the map's right edge
function HG.Right(key, point, x, scale)
    if not point:find("RIGHT") or select(5, HG.PlaceOf(key)) then return x end
    local m, wide = Minimap, HG.Num(UIParent:GetWidth())
    local r, a, b = m and m:IsVisible() and HG.Num(m:GetRight()), m and HG.Num(m:GetEffectiveScale()), HG.Num(UIParent:GetEffectiveScale())
    if not (wide and r and a and b and b > 0) then return x end
    r = r * a / b - wide
    return r <= 0 and r > -60 and r or x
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

HG.On("UI_SCALE_CHANGED", function() HG.LayAll() end)
HG.On("DISPLAY_SIZE_CHANGED", function() HG.LayAll() end)
