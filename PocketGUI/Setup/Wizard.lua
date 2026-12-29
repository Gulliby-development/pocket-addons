-- The first setup: one page and one press. It switches the addons off that do the same, puts the game's frames in place
-- through our layout, and loads the interface once. Other addons go only by that press, and "More" brings them back.
local _, ns = ...
local HG, U, S, L = ns.HG, ns.Setup, ns.HG.S, ns.Setup.L
local Z = {}
U.Wizard = Z
local win, again

-- the two whole UIs come in many folders: one name each
local function names()
    local out, seen = {}, {}
    for _, name in ipairs(U.OldAddons()) do
        name = name:match("^EllesmereUI") or name == "HandheldTakko" and "Handheld Takko" or name
        if not seen[name] then seen[name] = true out[#out + 1] = name end
    end
    return table.concat(out, ", ")
end
function Z.Go()
    U.DB().done = true
    local ok, why = U.Layout.Apply()
    -- in a fight or beside the open Edit Mode nothing is done at all; without a free place the player is told
    if not ok and why ~= "none" then
        U.DB().done = nil
        win.note:SetText("|cffe0604f" .. L["ERR_" .. why] .. "|r")
        return false
    end
    U.OldOff()
    win:Hide()
    U.Reload()
    return true
end
function Z.Press(k, held)
    if held then return end
    if k == "a" then Z.Go()
    elseif k == "b" then
        -- asked once is enough; the window can start it again
        U.DB().done = true
        win:Hide()
        HG.Say(L.LATER_WIZ)
    end
end
local function build()
    win = U.Window(600, 420, "", Z.Press)
    local c = win.column
    win.close:Hide()
    win.head = S.Text(c, 28, S.GOLD, true)
    win.head:SetPoint("TOP", 0, -20)
    win.head:SetText("Pocket GUI")
    win.what = S.Text(c, 18)
    win.what:SetPoint("TOP", 0, -84)
    win.old = S.Text(c, 18)
    win.old:SetPoint("TOP", win.what, "BOTTOM", 0, -8)
    win.note = S.Text(c, 14, S.MUTED)
    win.note:SetPoint("TOP", win.old, "BOTTOM", 0, -18)
    for _, t in ipairs({ win.what, win.old, win.note }) do t:SetWidth(580) end
    win.put = U.Button(c, "", 230, 52, function() Z.Press("a") end)
    win.put:SetPoint("BOTTOMRIGHT", c, "BOTTOM", -10, 40)
    win.put:Lit(true)
    win.later = U.Button(c, "", 230, 52, function() Z.Press("b") end)
    win.later:SetPoint("BOTTOMLEFT", c, "BOTTOM", 10, 40)
    for b, t in pairs({ [win.put] = { "a", L.PUT_NOW }, [win.later] = { "b", L.WIZ_LATER } }) do
        S.Font(b.label, 18, true)
        b.label:SetText("|cffedbd5c" .. U.KeyName(t[1]) .. "|r  " .. t[2])
    end
    win:HookScript("OnHide", function() if not U.DB().done and U.fight then again = true end end)
end
function Z.Open()
    if HG.InCombat() then again = true return false end
    if not win then build() end
    local old = names()
    win.what:SetText(L.WIZ_WHAT:format(HG.Shape() == "16x9" and "16:9" or "4:3"))
    win.old:SetText(old ~= "" and L.WIZ_OLD:format(old) or "")
    local h = HG.Num(UIParent:GetHeight()) or HG.H
    -- a much bigger or smaller interface than the places were drawn for
    local far = h < HG.H - 8 or h > HG.H * 1.12
    win.note:SetText(L.WIZ_NOTE .. (far and "\n" .. L.SCALE_D:format(math.floor(HG.H / h * 100 + .5)) or ""))
    win:Show()
    return true
end
function Z.Peek() return win end

-- a fight closes it like every window of ours, and it comes back after the fight
HG.On("PLAYER_REGEN_ENABLED", function() if again then again = nil Z.Open() end end)
local entered
HG.On("PLAYER_ENTERING_WORLD", function()
    if entered then return end
    entered = true
    C_Timer.After(4, function()
        if not U.DB().done and U.Layout.State() ~= "none" then Z.Open() end
    end)
end)
