-- From Gulli Farm Tracker 1.20.3+loot-fix-of-1.21.1 by tools/neats/build_farm.py. Do not edit by hand.
local ns = select(2, ...).PN.Farm
-- Reference prices come from an optional addon, PocketPrices (its format: PocketHelper/Data.lua)
local raw = type(PocketPrices) == "table" and type(PocketPrices.Raw) == "table" and PocketPrices.Raw
if not raw then return end
local LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
local market
local function read()
    market = {}
    for _, line in pairs(raw) do
        local at = 0
        for step, letter in line:gmatch("(%d*)(%a)") do
            at = at + (tonumber(step) or 1)
            market[at] = math.max(1, math.floor(1.3 ^ (LETTERS:find(letter, 1, true) - 1) + .5))
        end
    end
end
local list = ns.Skin.PRICE_SOURCES
list[#list + 1] = { name = "Pocket Neats", on = function() return true end, price = function(id)
    if not market then read() end
    return market[id], 0 -- a reference price, not what somebody asked that day
end }
