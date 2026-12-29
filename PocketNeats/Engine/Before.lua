-- What the engine takes from its own Theme file: only the few parts its two help buttons use.
local ADDON, ns = ...

local T = {}
ns.Theme = T
T.LOGO = "Interface\\Icons\\Ability_DualWield"
T.CHAT_PREFIX = "|cffedbd5cPocket Neats|r"
T.C = { gold = { 0.93, 0.74, 0.36 } }

function T.Border(f)
    local b = f:CreateTexture(nil, "BACKGROUND")
    b:SetAllPoints()
    b:SetColorTexture(0.45, 0.35, 0.2, 1)
end

function T.Panel(f)
    T.Border(f)
    local b = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    b:SetPoint("TOPLEFT", 1, -1)
    b:SetPoint("BOTTOMRIGHT", -1, 1)
    b:SetColorTexture(0.09, 0.075, 0.06, 0.96)
end

function T.HeaderStrip(b, words)
    T.Panel(b)
    b.logo = b:CreateTexture(nil, "ARTWORK")
    b.logo:SetTexture(T.LOGO)
    b.logo:SetPoint("LEFT", 5, 0)
    b.logo:SetSize(20, 20)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.text:SetPoint("LEFT", b.logo, "RIGHT", 6, 0)
    b.text:SetPoint("RIGHT", -6, 0)
    b.text:SetText(words)
    function b:FitLogo(h)
        self.logo:SetSize(h - 6, h - 6)
    end
end
