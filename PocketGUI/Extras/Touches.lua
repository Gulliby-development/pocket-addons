-- Three helpers that work on frames of others: the bag bar, the colour of the pad's icons, the addon pins of the map.
-- After Handheld Takko, HandheldTakko_BagBar/GamepadBagBar.lua, HandheldTakko_RangeColor/GamepadRangeColor.lua and
-- HandheldTakko_MapHover/GamepadMapHover.lua, by Andy, GPL-3.0.
local _, ns = ...
local HG, X = ns.HG, ns.HG.Extras
local L = X.L

---------------------------------------------------------------------------
-- The bag bar: the game hides it in the gamepad mode, though a finger could use it
local bagHooked, bagOurs
local function showBags()
    if not HG.parts.bagbar.running or not BagsBar or not X.Gamepad() or BagsBar:IsShown() then return end
    bagOurs = true
    BagsBar:Show()
end
local bagsSoon = X.Soon(0, function() HG.AfterCombat("bagbar", showBags) end)
HG.On("PLAYER_ENTERING_WORLD", bagsSoon, "bagbar")
-- Off at first (owner, 2026-12-29): with a pad the bags open from the menu, and the bar only takes room.
HG.Part{ key = "bagbar", title = L.BAGS, off = true, clash = { "HandheldTakko_BagBar", "EllesmereUIBags", "EllesmereUIActionBars" },
    enable = function()
        if BagsBar and not bagHooked then
            bagHooked = true
            hooksecurefunc(BagsBar, "Hide", function() if HG.parts.bagbar.running then bagsSoon() end end)
        end
        bagsSoon()
    end,
    disable = function()
        if bagOurs and BagsBar and X.Gamepad() then BagsBar:Hide() end
        bagOurs = nil
    end,
}

---------------------------------------------------------------------------
-- The icons of the pad's buttons: red out of range or without mana, grey while they cannot be used
local RED, GREY, WHITE, BLUE = { .85, .15, .15 }, { .4, .4, .4 }, { 1, 1, 1 }, { .5, .5, 1 }
local buttons, found = setmetatable({}, { __mode = "k" }), false
-- nil when the game hides the answer: then its own colour stays
local function usable(action, noMana)
    local can, poor = C_ActionBar.IsUsableAction(action)
    if HG.Secret(can) or HG.Secret(poor) then return end
    return can and WHITE or poor and noMana or GREY
end
local function tint(button, inRange)
    local action = HG.Num(button.action)
    if not action or not button.icon then return end
    local has = HasAction(action)
    if HG.Secret(has) or not has or HG.Secret(inRange) then return end
    local on = HG.parts.rangecolor.running
    local c = on and inRange == false and RED or usable(action, on and RED or BLUE)
    if c then button.icon:SetVertexColor(c[1], c[2], c[3]) end
end
local function now(button)
    local action = HG.Num(button.action)
    if action then tint(button, C_ActionBar.IsActionInRange(action)) end
end
local function hookButtons()
    if found then return end
    local page = GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit
    if not page or type(page.actionBars) ~= "table" then return end
    for _, bar in pairs(page.actionBars) do
        for _, button in ipairs(type(bar) == "table" and type(bar.actionButtons) == "table" and bar.actionButtons or {}) do
            if not buttons[button] and button.RefreshRange and button.UpdateUsable then
                buttons[button], found = true, true
                hooksecurefunc(button, "RefreshRange", function(self, checks, inRange)
                    if not HG.parts.rangecolor.running or HG.Secret(checks) then return end
                    if checks then HG.Safe(tint, self, inRange) else HG.Safe(tint, self) end
                end)
                hooksecurefunc(button, "UpdateUsable", function(self) if HG.parts.rangecolor.running then HG.Safe(now, self) end end)
            end
        end
    end
    for button in pairs(buttons) do now(button) end
end
-- the bars are built when the gamepad mode comes on
local hookSoon = X.Soon(1, function() if HG.parts.rangecolor.running then hookButtons() end end)
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ADDON_LOADED", "ACTIONBAR_SLOT_CHANGED" }) do HG.On(e, function() if not found then hookSoon() end end, "rangecolor") end
HG.Part{ key = "rangecolor", title = L.RANGE, clash = { "HandheldTakko_RangeColor" },
    enable = function()
        if found then for button in pairs(buttons) do now(button) end else hookSoon() end
    end,
    disable = function() for button in pairs(buttons) do HG.Safe(tint, button) end end,
}

---------------------------------------------------------------------------
-- The map: the pins other addons lay through the library HereBeDragons do not answer the pad's cursor.
-- Only the library's own pins are changed, never a pin of the game.
local TEMPLATE = "HereBeDragonsPinsTemplate"
local was, mapHooked = setmetatable({}, { __mode = "k" }), false
local function call(pin, what)
    local icon = HG.parts.maphover.running and pin.icon
    if not icon or what == "OnEnter" and not icon:IsShown() then return end
    local fn = icon:GetScript(what)
    if fn then HG.Safe(fn, icon) end
end
local function enter(pin) call(pin, "OnEnter") end
local function leave(pin) call(pin, "OnLeave") end
local function patch(pin)
    if was[pin] then return end
    was[pin] = { pin.OnMouseEnter or false, pin.OnMouseLeave or false }
    pin.OnMouseEnter, pin.OnMouseLeave = enter, leave
end
local function patchAll()
    if not HG.parts.maphover.running or not (WorldMapFrame and WorldMapFrame.EnumeratePinsByTemplate) then return end
    for pin in WorldMapFrame:EnumeratePinsByTemplate(TEMPLATE) do patch(pin) end
end
HG.Part{ key = "maphover", title = L.MAP, clash = { "HandheldTakko_MapHover" },
    enable = function()
        local lib = LibStub and LibStub("HereBeDragons-Pins-2.0", true)
        if not lib then return end
        if lib.worldmapProviderPin then patch(lib.worldmapProviderPin) end
        if not mapHooked and lib.worldmapProvider and lib.worldmapProvider.HandlePin then
            mapHooked = true
            hooksecurefunc(lib.worldmapProvider, "HandlePin", patchAll)
        end
        patchAll()
    end,
    disable = function()
        for pin, old in pairs(was) do
            pin.OnMouseEnter, pin.OnMouseLeave = old[1] or nil, old[2] or nil
        end
        wipe(was)
    end,
}
