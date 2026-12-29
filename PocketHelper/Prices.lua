local addon, ns = ...
-- What the auction asks, from whichever price addon is loaded. The list is that of Gulli Toolkit
-- (github.com/Gulliby-development/gulli-toolkit, GPLv3); Pocket Neats has the same one in Farm/Rules.lua.
-- PocketPrices (Data.lua) stays apart: only its numbers decide what is an auction thing at all.

local function num(v) return not ns.Secret(v) and type(v) == "number" and v > 0 and v < 1e12 and v or nil end

-- Each gives a price in copper and its age in days, or nothing.
local SOURCES = {
    function(id)
        if not (GulliAuction.Ready and GulliAuction.Ready()) then return end
        return GulliAuction.Price(id)
    end,
    function(id)
        local api = Auctionator.API.v1
        return api.GetAuctionPriceByItemID(addon, id), api.GetAuctionAgeByItemID and api.GetAuctionAgeByItemID(addon, id)
    end,
    function(id)
        if AuxForeverAPI.IsReady and not AuxForeverAPI.IsReady() then return end
        return AuxForeverAPI.GetLatestPrice(id)
    end,
    function(id)
        local price, at = NaowhForever.AuctionPrice(id)
        at = num(at)
        return price, at and math.max(0, (time() - at) / 86400)
    end,
    function(id) return TSM_API.GetCustomPriceValue("DBMinBuyout", "i:" .. id) end,
    function(id) return Hammerprice.GetPrice(id) end,
}
local GLOBAL = { "GulliAuction", "Auctionator", "AuxForeverAPI", "NaowhForever", "TSM_API", "Hammerprice" }
local FRESH = 3 -- days

-- The first price at most three days old, else the first of any age. An addon that fails is skipped.
function ns.AddonPrice(id)
    local old
    for i, ask in ipairs(SOURCES) do
        if type(_G[GLOBAL[i]]) == "table" then
            local ok, price, age = pcall(ask, id)
            price = ok and num(price)
            if price and (num(age) or 0) <= FRESH then return price end
            old = old or price or nil
        end
    end
    return old
end
