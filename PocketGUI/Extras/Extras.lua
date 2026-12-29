-- Extras: small helpers after the modules of Handheld Takko, each a part with a switch of its own.
local _, ns = ...
local HG = ns.HG
local X = {}
HG.Extras = X
X.L = HG.Texts("extras")
function X.Gamepad()
    local style = C_InputInterfaceStyle and C_InputInterfaceStyle.GetCurrentStyle
    return style ~= nil and Enum.InputDeviceInterfaceType ~= nil and style() == Enum.InputDeviceInterfaceType.Gamepad
end
-- Runs fn once, a moment after the last of a burst of calls
function X.Soon(sec, fn)
    local waiting
    return function()
        if waiting then return end
        waiting = true
        C_Timer.After(sec, function() waiting = false HG.Safe(fn) end)
    end
end

-- The game's own hints of the gamepad mode: the tooltip that pops up by itself on a new buff and the legend of buttons
function X.Hints()
    if not HG.parts.padhints.running then return end
    HG.CVarBack("padhints")
    local db = HG.DB("padhints")
    if db.noAuraTip then HG.CVar("padhints", "GamepadShowAutoAuraTooltip", 0) end
    if db.noLegend then HG.CVar("padhints", "GamepadShowPersistentInputLegend", 0) end
end
HG.Part{ key = "padhints", title = X.L.HINTS, defaults = { noAuraTip = true, noLegend = true }, enable = X.Hints }
