-- The menu beside the minimap: one neat panel at the map's left with rows to tap. The addons' buttons (Map.lua) and the
-- friends (Friends.lua) share it, so only one of them is ever open.
local _, ns = ...
local HG, M = ns.HG, ns.Map
local S = HG.S
local ROW, GAP, PAD, HEAD = 38, 2, 8, 30
local f, owner, view, page = nil, nil, nil, 1

local function row(i)
    local b = f.rows[i]
    if b then return b end
    b = CreateFrame("Button", nil, f)
    b:RegisterForClicks("AnyUp")
    b.back = b:CreateTexture(nil, "BACKGROUND")
    b.back:SetAllPoints() b.back:SetColorTexture(1, 1, 1, .06)
    local light = b:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints() light:SetColorTexture(1, 1, 1, .12)
    b.icon = S.Icon(b, 26)
    b.icon:SetPoint("LEFT", 6, 0)
    b.title = S.Text(b, 13, nil, true)
    b.sub = S.Text(b, 11, S.MUTED)
    for _, fs in ipairs({ b.title, b.sub }) do fs:SetJustifyH("LEFT") fs:SetWordWrap(false) end
    b:SetScript("OnClick", function(s, button) if s.run then s.run(button) end end)
    f.rows[i] = b
    return b
end
local function button(text, w)
    local b = CreateFrame("Button", nil, f)
    b:SetSize(w, 28)
    b.box = S.Flat(b, 0)
    b.label = S.Text(b, 14, S.GOLD, true)
    b.label:SetPoint("CENTER") b.label:SetText(text)
    return b
end
local function build()
    f = CreateFrame("Frame", "PocketGUIMapMenu", UIParent)
    f:SetFrameStrata("HIGH")
    f:EnableMouse(true) -- no tap falls through to the world
    f:SetClampedToScreen(true)
    S.Box(f, 1)
    f.rows = {}
    f.title = S.Text(f, 14, S.GOLD, true)
    f.title:SetPoint("TOPLEFT", PAD + 2, -8) f.title:SetPoint("RIGHT", -72, 0)
    f.title:SetJustifyH("LEFT") f.title:SetWordWrap(false)
    f.close = button("x", 34)
    f.close:SetPoint("TOPRIGHT", -2, -2)
    f.close:SetScript("OnClick", function() M.Close() end)
    f.more = button(">", 34)
    f.more:SetPoint("RIGHT", f.close, "LEFT", 0, 0)
    f.more:SetScript("OnClick", function() page = page + 1 M.Draw() end)
    f.empty = S.Text(f, 12, S.MUTED)
    f.empty:SetPoint("TOPLEFT", PAD + 2, -HEAD - 6) f.empty:SetPoint("RIGHT", -PAD, 0)
    f.empty:SetJustifyH("LEFT") f.empty:SetWordWrap(true)
    f:Hide()
end

-- view() gives { title, wide, cols, per, empty, foot, rows = { { icon, coord, atlas, title, sub, color, run } } }
function M.Draw()
    if not (f and view and f:IsShown()) then return end
    local v = view()
    local n, cols, wide, per = #v.rows, v.cols or 1, v.wide or 200, v.per or 8
    local pages = math.max(1, math.ceil(n / per))
    if page > pages then page = 1 end
    f.title:SetText(pages > 1 and v.title .. "  " .. page .. "/" .. pages or v.title)
    f.more:SetShown(pages > 1)
    local first, show = (page - 1) * per, 0
    for i = 1, per do
        local r = v.rows[first + i]
        if r then
            show = i
            local b = row(i)
            b:SetSize(wide, ROW)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", PAD + (i - 1) % cols * (wide + GAP), -HEAD - math.floor((i - 1) / cols) * (ROW + GAP))
            local pic = r.atlas or r.icon
            if r.atlas and b.icon.SetAtlas then b.icon:SetTexCoord(0, 1, 0, 1) b.icon:SetAtlas(r.atlas)
            elseif r.icon then b.icon:SetTexture(r.icon) b.icon:SetTexCoord(unpack(r.coord or { .08, .92, .08, .92 })) end
            b.icon:SetShown(pic ~= nil)
            b.title:ClearAllPoints() b.sub:ClearAllPoints()
            local x = (pic or v.icons) and 40 or 10
            b.title:SetPoint("LEFT", x, r.sub and 8 or 0) b.title:SetPoint("RIGHT", -6, r.sub and 8 or 0)
            b.sub:SetPoint("LEFT", x, -9) b.sub:SetPoint("RIGHT", -6, -9)
            b.title:SetText(r.title or "") b.sub:SetText(r.sub or "")
            b.title:SetTextColor(unpack(r.color or S.TEXT))
            b.run = r.run
            b:EnableMouse(r.run ~= nil)
            b:Show()
        end
    end
    for i = show + 1, #f.rows do f.rows[i]:Hide() end
    f.empty:SetShown(n == 0 and v.empty ~= nil) f.empty:SetText(v.empty or "")
    local lines = math.max(1, math.ceil(show / cols))
    f:SetSize(PAD * 2 + cols * wide + (cols - 1) * GAP, HEAD + lines * (ROW + GAP) + PAD + (v.foot or 0))
end
function M.IsOpen(who) return f ~= nil and f:IsShown() and owner == who end
function M.Close(who)
    if not (f and f:IsShown()) or who and owner ~= who then return end
    f:Hide()
    local was = owner
    owner, view = nil, nil
    if was and was.closed then was.closed() end
end
-- who: a table that owns the menu, closed = fn when it goes
function M.Open(who, fn)
    if not f then build() end
    if owner ~= who then M.Close() page = 1 end
    owner, view = who, fn
    -- in units of the screen: the map itself is scaled by the layout
    f:ClearAllPoints()
    f:SetPoint("TOPRIGHT", Minimap, "TOPLEFT", -8, 0)
    f:Show()
    M.Draw()
    return f
end
-- a fight needs the room, and what a row does may not work there
HG.On("PLAYER_REGEN_DISABLED", function() M.Close() end, "map")
