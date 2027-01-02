-- Tank.lua: the tank timer. The big defensives that run, counted from the own cast, with a warning before they end.
-- The orders and conditions follow HIVE Combat 1.11.5 (https://github.com/hive-guild/hive-combat), MIT License,
-- Copyright (c) 2026 HIVE Guild. The notice is in LICENSES.txt and goes along with every copy.
local _, ns = ...
ns.Rules = ns.Rules or {}
local R = ns.Rules

-- key -> seconds, when to warn (0 = never: Templar's Bulwark ends when its shield is used up)
local K = { LIST = {
    WARRIOR = { { key = "shieldWall", dur = 12, warn = 3, shield = true }, { key = "lastStand", dur = 20, warn = 3 },
        { key = "challengingShout", dur = 6, warn = 2, mass = true } },
    DRUID = { { key = "barkskin", dur = 15, warn = 3 }, { key = "frenziedRegen", dur = 10, warn = 3, bear = true },
        { key = "challengingRoar", dur = 6, warn = 2, mass = true } },
    PALADIN = { { key = "templarsBulwark", dur = 8, warn = 0 } },
} }
R.Tank = K
local on = {}
function K.Clear() on = {} end -- a death, a new character
function K.Cast(class, id, now, name)
    local keys = R.KeysFor(id, name)
    if not keys then return nil end
    for _, row in ipairs(K.LIST[class] or {}) do
        for i = 1, #keys do
            if keys[i] == row.key then on[row.key] = { row = row, at = now } return row.key end
        end
    end
end
-- What runs, the first to end on top: { key, left, dur, warn }
function K.Now(now)
    local list = {}
    for key, e in pairs(on) do
        local left = e.at + e.row.dur - now
        if left <= 0 then on[key] = nil
        else table.insert(list, { key = key, left = left, dur = e.row.dur, warn = left <= e.row.warn, mass = e.row.mass }) end
    end
    table.sort(list, function(a, b) if a.left ~= b.left then return a.left < b.left end return a.key < b.key end)
    return list
end
