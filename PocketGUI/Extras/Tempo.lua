-- The place of Tempo (0xgleSequences, by 0xgle), the button that shows the next spell: over the farm counter, out of the
-- middle where the cast bar stands. Tempo stays its own addon: none of its code is here, nothing is written into its frames
-- or its saves. We only set the point of its button, out of a fight, and give its own place back when the part stops.
local _, ns = ...
local HG = ns.HG
local L = HG.Texts{
    enUS = { TITLE = "Rotation helper (Tempo)", NONE = "Tempo is not loaded" },
    ruRU = { TITLE = "Подсказка ротации (Tempo)", NONE = "Tempo не загружен" },
}
local KEY, SIZE = "tempo", 52
local X, Y = 512, 700 -- the middle of the button on the board; right in the middle, under the pad's two crosses
local on, hooked, moving = false, false, false

local function button() return _G.OxgleSequencesButton end
local function engine() local t = _G.OxgleSequences return type(t) == "table" and type(t.Engine) == "table" and t.Engine or nil end
local function at(make)
    local db = HG.DB(KEY)
    if type(db.at) ~= "table" then db.at = {} end
    local p = db.at[HG.Shape()]
    if type(p) == "table" and HG.Num(p.x) and HG.Num(p.y) then return p end
end
-- from the screen's lower middle, like the pad and the farm counter
local function where()
    local p = at()
    if p then return p.x, p.y end
    return X - HG.W / 2, HG.H - Y
end
local function place()
    HG.AfterCombat("tempo:place", function()
        local b = button()
        if not (on and b) then return end
        local x, y = where()
        local s = HG.Num(b:GetScale()) or 1
        moving = true
        b:ClearAllPoints()
        b:SetPoint("CENTER", UIParent, "BOTTOM", x / s, y / s)
        moving = false
        -- its two hints (interrupt, defence) stand left of it instead of over it, where the pad's buttons are; hints the
        -- player dragged himself stay where he put them
        local own = type(_G.OxgleSequences) == "table" and type(_G.OxgleSequences.char) == "table" and type(_G.OxgleSequences.char.hintPos) == "table" and next(_G.OxgleSequences.char.hintPos)
        if at() or own or not b.GetChildren then return end
        local left = -8
        for _, k in ipairs({ b:GetChildren() }) do
            if type(k) == "table" and type(k.PlaceHint) == "function" and not (k.IsProtected and k:IsProtected()) then
                k:ClearAllPoints() k:SetPoint("RIGHT", b, "LEFT", left, 0)
                left = left - (HG.Num(k:GetWidth()) or 36) - 4
            end
        end
    end)
end
local function start()
    if not (on and button()) then return end
    local e = engine()
    if not hooked and e and type(e.ApplyPosition) == "function" then
        hooked = true
        hooksecurefunc(e, "ApplyPosition", function() if on and not moving then place() end end)
    end
    HG.AddGuest{ key = "Tempo", addon = "Tempo", title = L.TITLE, icon = "Interface\\Icons\\INV_Misc_PocketWatch_01",
        box = function()
            local b = button()
            if not (on and b and b:IsShown()) then return end
            local x, y = where()
            local size = SIZE * (HG.Num(b:GetScale()) or 1)
            return UIParent:GetWidth() / 2 + x - size / 2, UIParent:GetHeight() - y - size / 2, size, size
        end,
        moved = function() return at() ~= nil end,
        move = function(x, y)
            local size = SIZE * (HG.Num(button():GetScale()) or 1)
            at() HG.DB(KEY).at[HG.Shape()] = { x = x + size / 2 - UIParent:GetWidth() / 2, y = UIParent:GetHeight() - y - size / 2 }
            place()
        end,
        reset = function() at() HG.DB(KEY).at[HG.Shape()] = nil place() end }
    place()
end
HG.Part{ key = KEY, title = L.TITLE, defaults = { at = {} },
    note = function() if not button() then return L.NONE end end,
    enable = function() on = true start() end,
    disable = function()
        on = false
        local e = engine()
        if e and type(e.ApplyPosition) == "function" then HG.AfterCombat("tempo:place", function() if not on then pcall(e.ApplyPosition, e) end end) end
    end }
-- its button may be made after us
HG.On("PLAYER_ENTERING_WORLD", function() C_Timer.After(2, start) end, KEY)
