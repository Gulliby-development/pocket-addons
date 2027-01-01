-- The farm plate: a small line beside the XP bar with what the farm brings an hour. The counting itself
-- is in Farm/ (our own Gulli Farm Tracker); a tap opens the list of what was looted and where.
local ns = select(2, ...)
local L = select(2, ...).Words
local PN = ns.PN
local F = PN.Farm
local P = { WIDE = 150, HIGH = 36, WHY = { manual = L.P_MANUAL, afk = L.P_AFK, resting = L.P_RESTING } }
PN.P = P
local LOOT, DROP = 4, 8         -- how long a loot and a valuable one stay on the second line
local GAP, FOOT = 8, 4
local f

-- Where a frame of the game stands, in our units; nil when it is hidden or the game does not say. Only read.
local function rect(o)
    if type(o) ~= "table" or not o.IsVisible then return end
    local ok, l, b, w, h, s = pcall(function()
        if not o:IsVisible() or (o:GetEffectiveAlpha() or 1) < .05 then return end
        return o:GetLeft(), o:GetBottom(), o:GetWidth(), o:GetHeight(), o:GetEffectiveScale() / UIParent:GetEffectiveScale()
    end)
    l, b, w, h, s = ok and PN.Num(l), PN.Num(b), PN.Num(w), PN.Num(h), PN.Num(s)
    if not (l and b and w and h and s) or w < 2 or h < 2 then return end
    return { l = l * s, r = (l + w) * s, b = b * s, t = (b + h) * s }
end
PN.Rect = rect
-- The XP bar at the bottom of the screen: Pocket GUI's, EllesmereUI's or the game's own
local BARS = { "EllesmereEAB_XPBar", "MainStatusTrackingBarContainer", "StatusTrackingBarManager" }
function PN.XPBar()
    for i = 0, #BARS do
        local o = i > 0 and _G[BARS[i]] or i == 0 and PN.GUI("XPBar") or nil
        local r = rect(o)
        if r and r.t < UIParent:GetHeight() / 4 and r.r - r.l < UIParent:GetWidth() * 2 / 3 then return r end
    end
end

-- Our place from the top left corner: right after the XP bar's right end, on the screen's bottom like the strip
-- on its left. Nothing lifts it: the game's bag and menu frames keep their size also while nothing of them shows.
function P.Place()
    local k = PN.db.farmSize / 100
    local w, h, wide, high = P.WIDE * k, P.HIGH * k, UIParent:GetWidth(), UIParent:GetHeight()
    local bar = PN.XPBar()
    local left = math.min(bar and bar.r + GAP or wide - 340 - PN.Side(), wide - w)
    return math.floor(left + .5), math.floor(high - FOOT - h + .5)
end

local function build()
    f = CreateFrame("Button", "PocketNeatsFarm", UIParent)
    P.f = f
    f:SetSize(P.WIDE, P.HIGH)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    PN.Ground(f)
    f.icon = PN.Icon(f, 24)
    f.icon:SetPoint("LEFT", 5, 1)
    f.icon:SetTexture(F.GOLD_ICON)
    f.stop = {}   -- two bars over the coin: the count waits
    for i = 1, 2 do
        local t = f:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(1, .95, .8)
        t:SetSize(4, 13)
        t:SetPoint("CENTER", f.icon, "CENTER", i == 1 and -4 or 4, 0)
        f.stop[i] = t
    end
    f.unit = PN.HudText(f, 12, "RIGHT", PN.MUTED, true)
    f.unit:SetPoint("TOPRIGHT", -5, -4)
    f.rate = PN.HudText(f, 18, "LEFT", nil, true)
    f.rate:SetPoint("TOPLEFT", 34, 0)
    f.rate:SetPoint("RIGHT", f.unit, "LEFT", -2, 0)
    f.line = PN.HudText(f, 12, "LEFT", PN.MUTED, true)
    f.line:SetPoint("BOTTOMLEFT", 34, 3)
    f.line:SetPoint("RIGHT", f, "RIGHT", -5, 0)
    -- the bar at the bottom: gold for what is sure, pale for what the auction may give
    f.sure = f:CreateTexture(nil, "ARTWORK")
    f.sure:SetColorTexture(PN.GOLD[1], PN.GOLD[2], PN.GOLD[3])
    f.sure:SetPoint("BOTTOMLEFT")
    f.maybe = f:CreateTexture(nil, "ARTWORK")
    f.maybe:SetColorTexture(.69, .62, .52)
    f.maybe:SetPoint("BOTTOMLEFT", f.sure, "BOTTOMRIGHT")
    f.lit = f:CreateTexture(nil, "HIGHLIGHT")
    f.lit:SetAllPoints()
    f.lit:SetColorTexture(1, .85, .5, .12)
    f:SetScript("OnClick", function() if not P.moving then PocketNeats_Farm() end end)
end

-- What the plate says now (plain, for the tests too)
function P.View()
    local st = F.Stats()
    local why = P.WHY[st.paused or ""]
    local v = { paused = why ~= nil, time = F.Clock(st.active), share = st.safe + st.est > 0 and math.max(0, math.min(1, st.safe / (st.safe + st.est))) }
    if not F.HasIncome() then
        v.rate, v.unit, v.line = L.FARM, why or "", L.NO_LOOT
    else
        v.rate, v.unit = (why and "%s" or L.PER_H):format(PN.Coins(st.gph)), why or ""
        v.line = L.TOTAL:format(PN.Coins(st.total))
    end
    if P.fresh and GetTime() < P.fresh.till then
        local n = P.fresh
        v.line = "+" .. (n.n > 1 and n.n .. " " or "") .. n.name
        v.icon, v.worth, v.big = n.icon, n.worth, n.big
    end
    return v
end

local seen
-- What came into the bags since the last look
local function news()
    local s = F.s
    if not s then return end
    if not seen or seen.s ~= s then
        seen = { s = s, items = PN.Copy(s.items) }
        return
    end
    for id, n in pairs(s.items) do
        local more = n - (seen.items[id] or 0)
        if more > 0 then
            local unit = F.ItemValue(id, F.CanDisenchant())
            local worth = unit and unit * more or 0
            local old = P.fresh and GetTime() < P.fresh.till and P.fresh
            if not old or old.worth < worth or not old.big and (old.worth == worth or old.id == id) then
                P.fresh = { id = id, n = more, name = F.ItemName(id), icon = F.ItemIcon(id), worth = worth,
                    till = GetTime() + LOOT }
            end
        end
        seen.items[id] = n
    end
end

function P.Draw()
    if not PN.db or not F.s then return end
    news()
    local on = PN.db.farmOn or P.moving   -- in a fight too
    if not f then
        if not on then return end
        build()
    end
    f:SetShown(on and true or false)
    if not on then return end
    f:SetScale(PN.db.farmSize / 100)
    local x, y
    if P.moving or PN.db.farmWhere == "own" then x, y = PN.db.farmX, PN.db.farmY else x, y = P.Place() end
    local k = f:GetScale()
    if P.x ~= x or P.y ~= y or P.k ~= k then
        P.x, P.y, P.k = x, y, k
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / k, -y / k)
    end
    local v = P.View()
    f.rate:SetText(v.rate)
    f.unit:SetText(v.unit)
    f.line:SetText(v.worth and v.worth > 0 and PN.Coins(v.worth) .. "  " .. v.line or v.line)
    local c = v.icon and (v.big and PN.GOLD or PN.TEXT) or PN.MUTED
    f.line:SetTextColor(c[1], c[2], c[3])
    f.icon:SetTexture(v.icon or F.GOLD_ICON)
    f.icon:SetAlpha(v.paused and .4 or 1)
    for i = 1, 2 do f.stop[i]:SetShown(v.paused) end
    local wide = P.WIDE
    f.sure:SetShown(v.share and v.share > .01 or false)
    f.maybe:SetShown(v.share and v.share < .99 or false)
    f.sure:SetSize(math.max(.1, wide * (v.share or 0)), 2)
    f.maybe:SetSize(math.max(.1, wide * (1 - (v.share or 1))), 2)
    if v.share and v.share <= .01 then f.sure:SetWidth(.1) end
end

-- The counting says something changed: drawn once, a moment later
local waits
function F.Refresh()
    if waits then return end
    waits = true
    C_Timer.After(.2, function()
        waits = nil
        PN.Safe(P.Draw)
        local V = PN.V
        if V.win and V.win:IsShown() and V.tab == V.FARM then PN.Safe(V.Paint) end
    end)
end
-- A find worth telling stays longer
function F.OnDrop(d)
    P.fresh = { id = d.id, n = d.n, name = F.ItemName(d.id), icon = F.ItemIcon(d.id), worth = d.value, big = true,
        till = GetTime() + DROP }
end

local ticker
PN.On("PLAYER_ENTERING_WORLD", function()
    F.Refresh()
    -- the clock, the place beside the XP bar and the last loot's line follow once a second
    ticker = ticker or C_Timer.NewTicker(1, function()
        PN.Safe(P.Draw)
        -- the open farm page has the same clock: without this it stands still until the next loot
        local V = PN.V
        if V.win and V.win:IsShown() and V.tab == V.FARM and not V.places and F.s and not F.Paused() then PN.Safe(V.Paint) end
    end)
end)
