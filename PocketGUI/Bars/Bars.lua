-- The part "bars": our cast, experience and stance bars, and the game's own ones put away.
local _, ns = ...
local HG = ns.HG
local B = {}
ns.Bars = B

B.L = HG.Texts{
    enUS = { TITLE = "Bars", CAST = "Cast bar", XP = "Experience bar", STANCES = "Stances and auras", LEVEL = "%d, %d%%", RATE = "%s XP/h",
        REP = "%s: %d%%", BROKEN = "Interrupted" },
    ruRU = { TITLE = "Полосы", CAST = "Полоса заклинания", XP = "Полоса опыта", STANCES = "Стойки и ауры", LEVEL = "%d, %d%%", RATE = "%s XP/ч",
        REP = "%s: %d%%", BROKEN = "Прервано" },
}

---------------------------------------------------------------------------
-- The game's bars go under a hidden frame of ours. They keep running there and none of their fields or
-- methods is touched, so nothing of ours gets into the game's own code. What each had before is in `kept`.
local kept = setmetatable({}, { __mode = "k" })
local BARS = { "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarLeft", "MultiBarRight", "MultiBar5", "MultiBar6", "MultiBar7" }

-- A game call the client may not have answers nothing
function B.Ask(name, ...)
    local fn = _G[name]
    if fn then return fn(...) end
end

function B.OnPad()
    if not (C_InputInterfaceStyle and Enum.InputDeviceInterfaceType) then return false end
    return C_InputInterfaceStyle.GetCurrentStyle() == Enum.InputDeviceInterfaceType.Gamepad
end

local function put(name, away)
    local f = _G[name]
    if not f then return end
    if away then
        if not B.hold then B.hold = CreateFrame("Frame", nil, UIParent) B.hold:SetAllPoints() B.hold:Hide() end
        local by = f:GetParent()
        if by == B.hold then return end
        -- Seen again after the game moved it itself: that place is the one to give back
        kept[f] = { by = by or UIParent, strata = f:GetFrameStrata(), level = f:GetFrameLevel() }
        f:SetParent(B.hold)
    elseif kept[f] then
        local was = kept[f]
        kept[f] = nil
        if f:GetParent() ~= B.hold then return end
        f:SetParent(was.by)
        if was.strata and f:GetFrameStrata() ~= was.strata then f:SetFrameStrata(was.strata) end
        if was.level and f:GetFrameLevel() ~= was.level then f:SetFrameLevel(was.level) end
    end
end

-- Runs only out of a fight: the action bars and the stance bar are protected
local function sort()
    local db = B.db or {}
    put("PlayerCastingBarFrame", db.cast)
    put("StatusTrackingBarManager", db.xp)
    put("StanceBar", db.stances)
    local pad = db.hide and B.OnPad()
    for _, name in ipairs(BARS) do put(name, pad) end
end
function B.Sort() HG.AfterCombat("bars:sort", sort) end

-- After a change of one of the settings while the part runs: ns.Bars.Refresh()
function B.Refresh()
    local db = B.db
    if not db then return end
    B.Cast(db.cast) B.XP(db.xp) B.Stances(db.stances)
    B.Sort()
end

HG.Part{ key = "bars", title = B.L.TITLE,
    defaults = { cast = true, xp = true, stances = true, hide = true, rep = true },
    clash = { "EllesmereUIActionBars", "EllesmereUIUnitFrames" },
    enable = function(db) B.db = db B.Refresh() end,
    disable = function()
        B.db = nil
        if B.Cast then B.Cast(false) end
        if B.XP then B.XP(false) end
        if B.Stances then B.Stances(false) end
        B.Sort()
    end }

for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "INPUT_DEVICE_INTERFACE_TRANSITION", "EDIT_MODE_LAYOUTS_UPDATED" }) do
    -- The game puts its frames in place on the same event, so ours comes a moment later
    HG.On(event, function() C_Timer.After(0, function() if B.db then B.Sort() end end) end, "bars")
end
