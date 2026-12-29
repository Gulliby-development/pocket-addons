-- The one look of every part. Only the scaffold's owner changes this file.
local ADDON, ns = ...
local HG = ns.HG
local S = {}
HG.S = S

S.FONT = "Interface\\AddOns\\" .. ADDON .. "\\Fonts\\FiraSans-Medium.ttf"
S.BOLD = "Interface\\AddOns\\" .. ADDON .. "\\Fonts\\FiraSans-Bold.ttf"
if ns.lang == "zh" then S.FONT, S.BOLD = STANDARD_TEXT_FONT, STANDARD_TEXT_FONT end -- ours has no Chinese signs, the game's own font there has
S.FLAT = "Interface\\Buttons\\WHITE8X8"
S.GOLD, S.TEXT, S.MUTED = { .93, .74, .36 }, { .96, .92, .85 }, { .69, .62, .52 }
S.GOOD, S.WARN, S.BAD = { .45, .78, .35 }, { .95, .75, .25 }, { .85, .28, .22 }
S.BACK, S.EDGE = { .085, .07, .055 }, { .42, .33, .2 }
S.MIN = 11 -- no text on the screen is smaller

function S.Grow() return HG.Clamp((HG.Num(UIParent:GetHeight()) or 768) / 768, 1, 1.1) end
function S.Font(fs, size, bold, flags)
    size = math.floor((size or 14) * S.Grow() + .5)
    if not fs:SetFont(bold and S.BOLD or S.FONT, math.max(S.MIN, size or 14), flags or "") then fs:SetFont(STANDARD_TEXT_FONT, size or 14, flags or "") end
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, .9)
end
function S.Text(parent, size, color, bold)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    S.Font(fs, size, bold)
    fs:SetTextColor(unpack(color or S.TEXT))
    return fs
end
-- A dark box with a thin edge and softly rounded corners under a frame. radius: 6 (the normal one), 4, or 0 for a square.
-- Returns { Edge(color), Back(alpha) } to recolour. The shapes in Media are our own (Gulli Toolkit's).
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
S.MEDIA = MEDIA
local QUARTER = { TOPLEFT = { 0, .5, 0, .5 }, TOPRIGHT = { .5, 1, 0, .5 }, BOTTOMLEFT = { 0, .5, .5, 1 }, BOTTOMRIGHT = { .5, 1, .5, 1 } }
function S.Box(f, alpha, edge, radius)
    local r = radius or 6
    local box = { back = {}, edges = {} }
    local function piece(list, layer, sub, a, ax, ay, b, bx, by)
        local t = f:CreateTexture(nil, layer, nil, sub)
        t:SetPoint(a, f, a, ax, ay) if b then t:SetPoint(b, f, b, bx, by) end
        t:SetTexture(S.FLAT)
        list[#list + 1] = t
        return t
    end
    local function corners(list, layer, sub, size, inset, file)
        for p, q in pairs(QUARTER) do
            local t = piece(list, layer, sub, p, p:find("LEFT") and inset or -inset, p:find("TOP") and -inset or inset)
            t:SetSize(size, size) t:SetTexture(MEDIA .. file) t:SetTexCoord(q[1], q[2], q[3], q[4])
        end
    end
    if r > 0 then
        piece(box.back, "BACKGROUND", -7, "TOPLEFT", 1, -r, "BOTTOMRIGHT", -1, r)
        for _, side in ipairs({ "TOP", "BOTTOM" }) do
            local y = side == "TOP" and -1 or 1
            piece(box.back, "BACKGROUND", -7, side .. "LEFT", r, y, side .. "RIGHT", -r, y):SetHeight(r - 1)
        end
        corners(box.back, "BACKGROUND", -7, r - 1, 1, "Round")
        corners(box.edges, "BORDER", 0, r, 0, "Ring" .. r)
    else piece(box.back, "BACKGROUND", -7, "TOPLEFT", 0, 0, "BOTTOMRIGHT", 0, 0) end
    piece(box.edges, "BORDER", 0, "TOPLEFT", r, 0, "TOPRIGHT", -r, 0):SetHeight(1)
    piece(box.edges, "BORDER", 0, "BOTTOMLEFT", r, 0, "BOTTOMRIGHT", -r, 0):SetHeight(1)
    piece(box.edges, "BORDER", 0, "TOPLEFT", 0, -r, "BOTTOMLEFT", 0, r):SetWidth(1)
    piece(box.edges, "BORDER", 0, "TOPRIGHT", 0, -r, "BOTTOMRIGHT", 0, r):SetWidth(1)
    function box.Edge(c) for _, t in ipairs(box.edges) do t:SetVertexColor(c[1], c[2], c[3], c[4] or 1) end end
    function box.Back(a, c) c = c or S.BACK for _, t in ipairs(box.back) do t:SetVertexColor(c[1], c[2], c[3], a) end end
    box.Edge(edge or S.EDGE) box.Back(alpha or .85)
    return box
end
-- A thin square rim around a picture of the game's or ours: four lines, so nothing ever lies over the picture itself
function S.Rim(f, icon, color)
    local rim = {}
    for i, p in ipairs({ { "BOTTOMLEFT", "TOPLEFT", -1, 0, "BOTTOMRIGHT", "TOPRIGHT", 1, 0 }, { "TOPLEFT", "BOTTOMLEFT", -1, 0, "TOPRIGHT", "BOTTOMRIGHT", 1, 0 },
        { "TOPRIGHT", "TOPLEFT", 0, 0, "BOTTOMRIGHT", "BOTTOMLEFT", 0, 0 }, { "TOPLEFT", "TOPRIGHT", 0, 0, "BOTTOMLEFT", "BOTTOMRIGHT", 0, 0 } }) do
        local t = f:CreateTexture(nil, "BORDER")
        t:SetPoint(p[1], icon, p[2], p[3], p[4]) t:SetPoint(p[5], icon, p[6], p[7], p[8])
        if i <= 2 then t:SetHeight(1) else t:SetWidth(1) end
        t:SetColorTexture(unpack(color or S.EDGE))
        rim[i] = t
    end
    return rim
end
-- No box: a bar or a text stands on its own dark ground over the world. Edge colours a line around the frame only while it
-- says something (a fight, threat, a warning); the everyday edge is no line at all.
function S.Plate(f, around)
    local rim, box = S.Rim(f, around or f, S.BAD), {}
    for i, t in ipairs(rim) do t:SetDrawLayer("OVERLAY") if i <= 2 then t:SetHeight(2) else t:SetWidth(2) end t:Hide() end
    function box.Edge(c)
        for _, t in ipairs(rim) do t:SetShown(c ~= nil and c ~= S.EDGE) if c then t:SetColorTexture(c[1], c[2], c[3], 1) end end
    end
    box.rim = rim
    function box.Back() end
    return box
end
-- A plain see-through ground without a rim; Edge draws two bright pixels under it when it means something
function S.Flat(f, alpha)
    local back, line, box = f:CreateTexture(nil, "BACKGROUND", nil, -7), f:CreateTexture(nil, "BORDER"), {}
    back:SetAllPoints() back:SetColorTexture(0, 0, 0, alpha or .5)
    line:SetPoint("BOTTOMLEFT") line:SetPoint("BOTTOMRIGHT") line:SetHeight(2) line:Hide()
    function box.Edge(c) line:SetShown(c ~= nil and c ~= S.EDGE) if c then line:SetColorTexture(c[1], c[2], c[3], 1) end end
    function box.Back(a, c) c = c or { 0, 0, 0 } back:SetColorTexture(c[1], c[2], c[3], a) end
    return box
end
-- A status bar on a dark ground. SetMinMaxValues and SetValue take hidden values, so never do sums on them.
function S.Bar(parent, name)
    local b = CreateFrame("StatusBar", name, parent)
    b:SetStatusBarTexture(S.FLAT)
    b.ground = b:CreateTexture(nil, "BACKGROUND")
    b.ground:SetAllPoints()
    b.ground:SetColorTexture(0, 0, 0, .55)
    for i, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local t = b:CreateTexture(nil, "ARTWORK", nil, 7) -- one dark line parts it from the world
        t:SetPoint(side[1]) t:SetPoint(side[2]) t:SetColorTexture(0, 0, 0, .8)
        if i <= 2 then t:SetHeight(1) else t:SetWidth(1) end
    end
    return b
end
function S.Icon(parent, size)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetSize(size, size)
    t:SetTexCoord(.08, .92, .08, .92)
    return t
end
function S.ClassColor(class)
    local c = HG.Str(class) and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return unpack(S.TEXT)
end
