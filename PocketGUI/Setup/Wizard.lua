-- The first setup: the screen, the parts, the addons that do the same, the layout of the game's frames.
-- Other addons are switched off only by the player's press on that row, and the same place brings them back.
local _, ns = ...
local HG, U, S, L = ns.HG, ns.Setup, ns.HG.S, ns.Setup.L
local Z = {}
U.Wizard = Z
local STEPS = 4
local win, step, again

local function rowsOf(n)
    local out = {}
    if n == 1 then
        local wide = HG.Shape() == "16x9"
        out[1] = { text = L.SCREEN, desc = L.SCREEN_D, value = function() return wide and "16:9" or "4:3" end }
        local h = HG.Num(UIParent:GetHeight()) or HG.H
        if math.abs(h - HG.H) > 8 then out[2] = { text = L.SCALE, desc = L.SCALE_D, value = function() return math.floor(HG.H / h * 100 + .5) .. "%", S.WARN end } end
        out[#out + 1] = { text = L.NEXT, run = function() Z.Go(2) end }
    elseif n == 2 then
        for _, p in ipairs(HG.order) do out[#out + 1] = U.PartRow(p) end
        out[#out + 1] = { text = L.NEXT, run = function() Z.Go(3) end }
    elseif n == 3 then
        local old = U.OldAddons()
        if #old > 0 then out[1] = { text = L.OLD_OFF, desc = L.OLD_OFF_D, run = function() if U.OldOff() > 0 then U.DB().step = 4 U.Reload() end end } end
        if U.OldKept() then out[#out + 1] = { text = L.OLD_BACK, desc = L.OLD_BACK_D, run = function() if U.OldBack() then U.Reload() end end } end
        for _, name in ipairs(old) do out[#out + 1] = { text = name, value = function() return L.LOADED, S.WARN end } end
        if #out == 0 then out[1] = { text = L.OLD_NONE, color = S.GOOD } end
        out[#out + 1] = { text = L.NEXT, run = function() Z.Go(4) end }
    else
        local state = U.Layout.State()
        if state == "none" then out[1] = { text = L.LAYOUT, value = function() return L.ST_none, S.MUTED end }
        elseif state ~= "on" then
            out[1] = { text = L.PUT, desc = L.PUT_D, run = function()
                U.DB().done = true
                if not U.ApplyLayout() then U.DB().done = nil end
            end }
        end
        out[#out + 1] = { text = state == "on" and L.READY or L.SKIP, desc = L.READY_D, run = function() U.DB().done = true win:Hide() end }
    end
    return out
end

function Z.Go(n)
    step = HG.Clamp(n, 1, STEPS)
    win.title:SetText(L.WIZ .. "   " .. step .. " / " .. STEPS)
    win.head:SetText(L["W" .. step])
    win.note:SetText(L["W" .. step .. "_D"])
    win.list:Set(rowsOf(step))
end
function Z.Press(k, held)
    if win.list:Press(k) or held then return end
    if k == "lb" then Z.Go(step - 1) elseif k == "rb" then Z.Go(step + 1)
    elseif k == "b" then
        -- asked once is enough; the window can start it again
        U.DB().done = true
        win:Hide()
        HG.Say(L.LATER_WIZ)
    end
end
local function build()
    win = U.Window(620, 560, L.WIZ, Z.Press)
    win.head = S.Text(win, 16, S.TEXT, true)
    win.head:SetPoint("TOPLEFT", 16, -50)
    win.note = S.Text(win, 12, S.MUTED)
    win.note:SetPoint("TOPLEFT", 16, -74)
    win.note:SetPoint("RIGHT", -16, 0)
    win.note:SetJustifyH("LEFT")
    win.list = U.Rows(win, 592, 8)
    win.list:SetPoint("TOPLEFT", 14, -118)
    win:HookScript("OnHide", function() if not U.DB().done and U.fight then again = true end end)
    win.list.drawn = function() win:Hints({ { "a", L.CHOOSE }, { "lb", L.PREV }, { "rb", L.NEXT }, { "b", L.WIZ_LATER } }) end
end
function Z.Open(n)
    if HG.InCombat() then again = true return false end
    if not win then build() end
    win:Show()
    Z.Go(n or 1)
    return true
end
function Z.Peek() return win, step end

-- The rows of the parts are drawn anew after a switch, in whichever window shows
local redraw = U.Redraw
function U.Redraw()
    if win and win:IsShown() then win.list:Set(rowsOf(step), true) else redraw() end
end

-- a fight closes it like every window of ours, and it comes back after the fight
HG.On("PLAYER_REGEN_ENABLED", function() if again then again = nil Z.Open(step) end end)

-- What the layout needs from the player, said once in chat
local told
local function tell()
    local state = U.Layout.State()
    if (state == "other" or state == "old") and told ~= state then told = state HG.Say(L["SAY_" .. state]) end
end
HG.On("DISPLAY_SIZE_CHANGED", tell)
local entered
HG.On("PLAYER_ENTERING_WORLD", function()
    if entered then return end
    entered = true
    C_Timer.After(4, function()
        local at = HG.Num(U.DB().step) -- where the wizard stood before its own reload
        U.DB().step = nil
        if not U.DB().done or at then Z.Open(at)
        elseif U.Layout.State() == "old" and not U.DB().dirty then Z.Open(4) -- a new version places the game's frames in another way
        else tell() end
    end)
end)
