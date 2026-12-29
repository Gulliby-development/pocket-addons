-- Extras: small helpers after the modules of Handheld Takko, each a part with a switch of its own.
local _, ns = ...
local HG = ns.HG
local X = {}
HG.Extras = X
X.L = HG.Texts{
    enUS = { HINTS = "Fewer pad hints", QUIET = "Quiet blocks", SKILL = "Skill gains", CRAFT = "Craft helper", PET = "Pet food macro",
        BAGS = "Bag bar with the gamepad", RANGE = "Out of range in red", MAP = "Addon pins on the map",
        BLOCKED = "A blocked action", BLOCKED_N = "Blocked actions: %d", BLOCKED_SAY = "%s was refused an action only the game may do: %s. A reload clears it.",
        ADDON = "An addon", RELOAD = "Reload", CAPPED = "Train the next rank", CAN = "You can make: %d", CANNOT = "Not enough yet", ANY = "All from a vendor",
        BUY = "buy", MISS = "missing", BEST = "Best for a vendor: %s x%d, %s", NOROOM = "No room for a new macro of this character." },
    ruRU = { HINTS = "Меньше подсказок геймпада", QUIET = "Тихие блокировки", SKILL = "Рост навыков", CRAFT = "Помощник ремесла", PET = "Макрос корма питомца",
        BAGS = "Панель сумок с геймпадом", RANGE = "Вне дальности красным", MAP = "Метки аддонов на карте",
        BLOCKED = "Действие заблокировано", BLOCKED_N = "Заблокировано действий: %d", BLOCKED_SAY = "%s: игра не дала сделать то, что можно только ей: %s. Помогает перезагрузка.",
        ADDON = "Аддон", RELOAD = "Reload", CAPPED = "Пора учить следующий ранг", CAN = "Можно сделать: %d", CANNOT = "Пока не хватает", ANY = "Всё продаёт торговец",
        BUY = "купить", MISS = "нет", BEST = "Выгоднее сдать: %s x%d, %s", NOROOM = "Нет места для нового макроса персонажа." },
}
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
