-- PadBar: owned by one thread, see HANDOFF.md. Add more files to load.xml of this folder.
local _, ns = ...
local HG = ns.HG

-- The names of macros under the pad's buttons are cut to a few letters at this size, so they are see-through. Only the
-- game's texts are asked to fade, out of a fight; nothing is written into a button.
local L = HG.Texts{ enUS = { NAMES = "No macro names on the pad" }, ruRU = { NAMES = "Без имён макросов на геймпаде" } }
local faded, on = {}, false
local function walk(f, depth)
    local name = f.Name
    if type(name) == "table" and name.SetAlpha and name.GetObjectType and name:GetObjectType() == "FontString" and not faded[name] then
        faded[name] = HG.Num(name:GetAlpha()) or 1
        name:SetAlpha(0)
    end
    if depth < 9 and f.GetChildren then local kids = { pcall(f.GetChildren, f) } for i = 2, kids[1] and #kids or 0 do walk(kids[i], depth + 1) end end
end
local function hide()
    HG.AfterCombat("pad:names", function() if on and GamepadMainActionBarFrame then walk(GamepadMainActionBarFrame, 1) end end)
end
HG.Part{ key = "padnames", title = L.NAMES, defaults = {},
    enable = function() on = true hide() end,
    disable = function() on = false for t, a in pairs(faded) do faded[t] = nil t:SetAlpha(a) end end }
HG.On("PLAYER_ENTERING_WORLD", function() C_Timer.After(2, hide) end, "padnames")
