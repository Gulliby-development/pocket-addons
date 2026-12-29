-- The plate over the farm plate: the next place of the loop, where it is and how far. Only while the guide leads and
-- shows (Gather/Host.lua); a tap opens the page "Сбор".
local PN = select(2, ...).PN
local L = select(2, ...).Words
local ns, H = PN.Gather, PN.Gather.Host
local W = {}
PN.GatherPlate = W
W.WIDE, W.HIGH = 230, 56
local FOOT = 48     -- over the unfolded bags
local PARTS = 10

-- With Pocket GUI another addon's button may stand over the farm plate: so left of the pad's buttons, beside its column
function W.Corner() return PN.db.gatherWhere ~= "own" and type((PN.GUI("State", "units"))) == "string" end
function W.Place()
    local db = PN.db
    if db.gatherWhere == "own" then return db.gatherX, db.gatherY end
    local k, bar = db.gatherSize / 100, PN.XPBar and PN.XPBar()
    if W.Corner() then
        -- the player's box down beside the pad's buttons takes that corner: then over it and its effects
        local left, top = PN.UnitBox("PlayerFrame")
        if top and top < 250 then return math.floor(left + .5), math.floor(UIParent:GetHeight() - top - 86 - W.HIGH * k + .5) end
    end
    if W.Corner() then return 88 + PN.Inset(), math.floor(UIParent:GetHeight() - 136 - W.HIGH * k + .5) end
    local x = bar and bar.r + 5 or 718 + PN.Side()
    x = math.max(0, math.min(x, UIParent:GetWidth() - W.WIDE * k))
    return math.floor(x + .5), math.floor(UIParent:GetHeight() - FOOT - W.HIGH * k + .5)
end
local function build()
    local f = CreateFrame("Button", "PocketNeatsGather", UIParent)
    W.f = f
    f:SetSize(W.WIDE, W.HIGH)
    f:SetFrameStrata("MEDIUM")
    PN.Ground(f)
    f.icon = PN.Icon(f, 34)
    f.icon:SetPoint("TOPLEFT", 6, -6)
    f.arrow = f:CreateTexture(nil, "OVERLAY")
    f.arrow:SetTexture("Interface\\AddOns\\PocketNeats\\Gather\\Art\\Arrow")
    f.arrow:SetSize(22, 22)
    f.arrow:SetPoint("TOPRIGHT", -12, -4)
    f.far = PN.HudText(f, 14, "CENTER", PN.TEXT, true)
    f.far:SetPoint("TOP", f.arrow, "BOTTOM", 0, -1)
    f.name = PN.HudText(f, 14, "LEFT", PN.GOLD, true)
    f.name:SetPoint("TOPLEFT", 47, -7)
    f.name:SetPoint("RIGHT", f, "RIGHT", -54, 0)
    f.line = PN.HudText(f, 12, "LEFT", PN.MUTED, true)
    f.line:SetPoint("TOPLEFT", 47, -25)
    f.line:SetPoint("RIGHT", f, "RIGHT", -54, 0)
    for _, t in ipairs({ f.name, f.line }) do t:SetWordWrap(false) end
    f.parts = {}
    local w = (W.WIDE - (PARTS - 1) * 2) / PARTS
    for i = 1, PARTS do
        local t = f:CreateTexture(nil, "ARTWORK")
        t:SetSize(w, 3)
        t:SetPoint("BOTTOMLEFT", (i - 1) * (w + 2), 0)
        f.parts[i] = t
    end
    f:SetScript("OnClick", function() if not W.moving then PocketNeats_GatherPage() end end)
    f:SetScript("OnUpdate", function(self, gone)
        self.wait = (self.wait or 0) + gone
        if self.wait < .1 then return end
        self.wait = 0
        W.Paint()
    end)
    f:Hide()
end
local SAMPLE = { icon = "Interface\\Icons\\INV_Jewelry_Talisman_03", name = L.SAMPLE_NODE, line = L.PLACE_N:format(4, 10), yards = 120, turn = .6,
    done = 3, all = 10 }
function W.Paint()
    local f = W.f
    local v = W.moving and SAMPLE or H.View()
    if not v then return f:Hide() end
    f.icon:SetTexture(v.icon)
    f.name:SetText(v.name)
    f.line:SetText(v.line)
    f.far:SetText(v.yards and L.METRES:format(math.floor(v.yards + .5)) or "")
    f.arrow:SetShown(v.turn ~= nil)
    if v.turn then
        f.arrow:SetRotation(v.turn)
        if math.abs(math.sin(v.turn / 2)) < .2 then f.arrow:SetVertexColor(.45, .9, .5) else f.arrow:SetVertexColor(1, .82, .35) end
    end
    for i, t in ipairs(f.parts) do
        t:SetShown(v.all ~= nil)
        if v.all and i <= math.floor(v.done / math.max(1, v.all) * PARTS + .5) then t:SetColorTexture(.93, .74, .36)
        else t:SetColorTexture(0, 0, 0, .5) end
    end
end
function W.Draw()
    local show = W.moving or PN.db and PN.db.gatherOn and not ns.paused and H.On()
    if not show then if W.f then W.f:Hide() end return end
    if not W.f then build() end
    local f, k = W.f, PN.db.gatherSize / 100
    local x, y = W.Place()
    if W.x ~= x or W.y ~= y or W.k ~= k then
        W.x, W.y, W.k = x, y, k
        f:SetScale(k)
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / k, -y / k)
    end
    f:Show()
    W.Paint()
end
H.Draw = W.Draw
