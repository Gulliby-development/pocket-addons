-- Stances, forms and paladin auras. With a gamepad the game never shows its own stance bar, so these are buttons of ours.
local _, ns = ...
local HG, B = ns.HG, ns.Bars
local S = HG.S
local SIZE, GAP, MOST = 28, 9, 10
local f, buttons = nil, {}

local function tip(b)
    if GameTooltip:IsForbidden() then return end
    GameTooltip:SetOwner(b, "ANCHOR_TOPLEFT")
    GameTooltip:SetShapeshift(b.at)
end
local function button(i)
    local b = CreateFrame("Button", "PocketGUIStance" .. i, f, "SecureActionButtonTemplate")
    b.at = i
    b:SetSize(SIZE, SIZE)
    b:SetPoint("LEFT", (i - 1) * (SIZE + GAP), 0)
    b:RegisterForClicks("AnyUp")
    b:SetAttribute("useOnKeyDown", false)
    b.box = S.Plate(b)
    b.icon = S.Icon(b, SIZE - 2)
    b.icon:SetPoint("CENTER")
    b.mark = b:CreateTexture(nil, "OVERLAY")
    b.mark:SetPoint("BOTTOMLEFT", 1, 1)
    b.mark:SetPoint("BOTTOMRIGHT", -1, 1)
    b.mark:SetHeight(3)
    b.mark:SetColorTexture(S.GOLD[1], S.GOLD[2], S.GOLD[3])
    b.cool = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cool:SetPoint("TOPLEFT", 1, -1)
    b.cool:SetPoint("BOTTOMRIGHT", -1, 1)
    b:SetScript("OnEnter", tip)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

-- Pictures only, so it also runs in a fight. What the game hides keeps its last look.
function B.StanceLook()
    if not (f and B.db and B.db.stances) then return end
    for i, b in ipairs(buttons) do
        local icon, active, castable = B.Ask("GetShapeshiftFormInfo", i)
        if type(icon) ~= "nil" then b.icon:SetTexture(icon) end
        if type(active) ~= "nil" and not HG.Secret(active) then
            b.on = active and true or false
            b.box.Edge(b.on and S.GOLD or S.EDGE)
            b.mark:SetShown(b.on)
        end
        if type(castable) ~= "nil" and not HG.Secret(castable) then b.icon:SetVertexColor(castable and 1 or .4, castable and 1 or .4, castable and 1 or .4) end
        local from, long = B.Ask("GetShapeshiftFormCooldown", i)
        from, long = HG.Num(from), HG.Num(long)
        if from and long then
            if long > 0 then b.cool:SetCooldown(from, long) else b.cool:Clear() end
        end
    end
end

-- How many there are and what each casts: out of a fight only
local function lay()
    if not f then return end
    local n = B.db and B.db.stances and math.min(MOST, HG.Num(B.Ask("GetNumShapeshiftForms")) or 0) or 0
    for i = 1, n do
        buttons[i] = buttons[i] or button(i)
        local _, _, _, spell = B.Ask("GetShapeshiftFormInfo", i)
        spell = HG.Num(spell)
        buttons[i]:SetAttribute("type", spell and "spell" or nil)
        buttons[i]:SetAttribute("spell", spell)
        buttons[i]:Show()
    end
    for i = n + 1, #buttons do buttons[i]:Hide() end
    f:SetShown(n > 0)
    B.StanceLook()
end
function B.StanceLay() HG.AfterCombat("bars:stances", lay) end

for _, e in ipairs({ "UPDATE_SHAPESHIFT_FORMS", "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED" }) do
    HG.On(e, function() if f then B.StanceLay() end end, "bars")
end
for _, e in ipairs({ "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_USABLE", "UPDATE_SHAPESHIFT_COOLDOWN" }) do
    HG.On(e, B.StanceLook, "bars")
end

function B.Stances(want)
    if want and not f then
        f = CreateFrame("Frame", "PocketGUIStances", UIParent)
        f:SetSize(176, 30)
        f:SetFrameStrata("MEDIUM")
        HG.Place{ key = "stances", title = B.L.STANCES, part = "bars", frame = f, x = 151, y = 550, w = 176, h = 30, at = "BOTTOM" }
    end
    if f then B.StanceLay() end
end
