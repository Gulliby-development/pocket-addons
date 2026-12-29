-- One line at the top when the game's frames do not stand where they should: a new version, another screen, another layout,
-- or frames moved before a fight began. A tap puts them in place and loads the interface, which only the player's press may do.
local _, ns = ...
local HG, U, S, L = ns.HG, ns.Setup, ns.HG.S, ns.Setup.L
local f, away

local function build()
    f = CreateFrame("Button", nil, UIParent)
    f:SetFrameStrata("HIGH")
    f:SetHeight(48)
    f:SetPoint("TOP", 0, -140) -- under the guide's arrow
    S.Flat(f, .82)
    local edge = f:CreateTexture(nil, "ARTWORK")
    edge:SetPoint("TOPLEFT") edge:SetPoint("BOTTOMLEFT")
    edge:SetWidth(3)
    edge:SetColorTexture(unpack(S.GOLD))
    f.text = S.Text(f, 16)
    f.text:SetPoint("LEFT", 16, 0)
    f.text:SetWordWrap(false)
    f.text:SetText(L.UPDATE)
    f.tap = S.Text(f, 16, S.GOLD, true)
    f.tap:SetPoint("LEFT", f.text, "RIGHT", 18, 0)
    f.tap:SetText(L.TAP)
    f.note = S.Text(f, 12, S.MUTED)
    f.note:SetPoint("TOP", f, "BOTTOM", 0, -4)
    f.note:SetText(L.UPDATE_D)
    f.close = U.Button(f, "X", 44, 48, function() away = true f:Hide() end, true)
    f.close:SetPoint("RIGHT")
    f:SetScript("OnClick", function() if not HG.InCombat() then HG.Safe(U.ApplyLayout) end end)
end
function U.Strip()
    if not HG.db then return end
    local state = U.Layout.State()
    local show = not away and U.DB().done and not HG.InCombat() and not U.fight and not U.Open() and (state == "old" or state == "other")
    if not show then if f then f:Hide() end return end
    if not f then build() end
    f:SetWidth((HG.Num(f.text:GetStringWidth()) or 200) + (HG.Num(f.tap:GetStringWidth()) or 60) + 96)
    f:Show()
end
local function soon() C_Timer.After(.2, U.Strip) end
U.Closed = soon
HG.On("PLAYER_REGEN_DISABLED", function() if f then f:Hide() end end)
HG.On("PLAYER_REGEN_ENABLED", soon)
HG.On("DISPLAY_SIZE_CHANGED", function() away = nil soon() end)
HG.On("PLAYER_ENTERING_WORLD", function() C_Timer.After(4.5, U.Strip) end)
-- for the tests
function U.StripFrame() return f end
