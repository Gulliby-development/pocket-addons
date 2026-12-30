-- What may step back in a fight, and your own bars at rest. Only the alpha of our frames and of the game's buffs changes,
-- so nothing protected is touched; whether you are full is asked out of a fight, where the game tells it.
local _, ns = ...
local HG = ns.HG
local FIGHT = { PocketGUITouch = .65, PocketGUIZoom = .65, PocketGUIGuide = .6, PocketGUIQuests = .6, BuffFrame = .4 }
local fight = false
local function rest()
    local U = ns.Units
    local b = U and U.on and U.units.player and U.units.player[1]
    if not b then return end
    local a = 1
    if not fight and not UnitExists("target") then
        local h, H, p, P = HG.Num(UnitHealth("player")), HG.Num(UnitHealthMax("player")), HG.Num(UnitPower("player")), HG.Num(UnitPowerMax("player"))
        local token = select(2, UnitPowerType("player"))
        if h and H and h >= H and (token == "RAGE" or not (p and P) or p >= P) then a = .5 end
    end
    b:SetAlpha(a)
end
local function set()
    for name, a in pairs(FIGHT) do local f = _G[name] if f then f:SetAlpha(fight and a or 1) end end
    rest()
end
HG.On("PLAYER_REGEN_DISABLED", function() fight = true set() end)
HG.On("PLAYER_REGEN_ENABLED", function() fight = false set() end)
HG.On("PLAYER_ENTERING_WORLD", function() C_Timer.After(1, set) end)
HG.On("PLAYER_TARGET_CHANGED", rest)
for _, e in ipairs({ "UNIT_HEALTH", "UNIT_POWER_UPDATE", "UNIT_MAXHEALTH" }) do HG.On(e, function(unit) if HG.Str(unit) == "player" and not fight then rest() end end) end
