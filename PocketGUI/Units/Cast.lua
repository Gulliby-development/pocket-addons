-- The cast bar under the target and the focus. The game itself moves the bar by a duration object,
-- so nothing here reads the clock and a hidden cast works as well.
local _, ns = ...
local HG, U = ns.HG, ns.Units
local S = HG.S

function U.Cast(b, h)
    local c = CreateFrame("Frame", nil, b)
    c:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -2) c:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -2)
    c:SetHeight(h)
    c.icon = S.Icon(c, h - 2)
    c.icon:SetPoint("LEFT", 1, 0)
    c.bar = S.Bar(c)
    c.bar:SetPoint("TOPLEFT", h, -1) c.bar:SetPoint("BOTTOMRIGHT", -1, 1)
    c.text = S.Text(c.bar, 14)
    c.text:SetPoint("LEFT", 5, 0) c.text:SetPoint("RIGHT", -5, 0)
    c.text:SetHeight(h - 2) c.text:SetWordWrap(false)
    c.lock = c.bar:CreateTexture(nil, "OVERLAY") -- cannot be interrupted: a sign, not only another colour
    c.lock:SetTexture("Interface\\Icons\\Spell_Holy_DivineShield") c.lock:SetTexCoord(.08, .92, .08, .92)
    c.lock:SetSize(h - 6, h - 6) c.lock:SetPoint("RIGHT", -3, 0) c.lock:SetAlpha(0)
    c:Hide()
    b.cast = c
end

local open, locked
local function there(v) return HG.Secret(v) or v ~= nil end
function U.ReadCast(b)
    local c, u = b.cast, b.unit
    local name, _, icon, _, _, _, _, fixed = UnitCastingInfo(u)
    local duration, way = there(name) and UnitCastingDuration and UnitCastingDuration(u), 0
    if not there(name) then
        name, _, icon, _, _, _, fixed = UnitChannelInfo(u)
        duration, way = there(name) and UnitChannelDuration and UnitChannelDuration(u), 1 -- a channel runs empty
    end
    if not there(name) or not duration then c:Hide() return end
    c.text:SetText(name)
    c.icon:SetTexture(icon)
    c.bar:SetTimerDuration(duration, 0, way)
    -- grey when it cannot be interrupted
    local t = c.bar:GetStatusBarTexture()
    if not open then open, locked = CreateColor(.82, .56, .18, 1), CreateColor(.45, .45, .47, 1) end
    if there(fixed) and t.SetVertexColorFromBoolean then t:SetVertexColorFromBoolean(fixed, locked, open) else t:SetVertexColor(.82, .56, .18, 1) end
    if c.lock.SetAlphaFromBoolean and there(fixed) then c.lock:SetAlphaFromBoolean(fixed, 1, 0) else c.lock:SetAlpha(not HG.Secret(fixed) and fixed and 1 or 0) end
    c:Show()
end

local function heard(unit)
    for _, b in ipairs(U.units[HG.Str(unit)] or {}) do if b.cast and b:IsShown() then U.ReadCast(b) end end
end
for _, e in ipairs({ "START", "STOP", "FAILED", "INTERRUPTED", "DELAYED", "CHANNEL_START", "CHANNEL_STOP", "CHANNEL_UPDATE", "INTERRUPTIBLE", "NOT_INTERRUPTIBLE" }) do
    HG.On("UNIT_SPELLCAST_" .. e, heard, "units")
end
