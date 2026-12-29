local _, ns = ...
-- One question at a time to the auction house. Our own questions wait until the house has
-- answered the game's first search (it drops one of two that come together) and for its pace.

local OWN_WAIT, ANSWER_WAIT = 6, 6
local queue, asking = {}, nil
local first, openedAt = false, 0

function ns.Throttled()
    local f = C_AuctionHouse.IsThrottledMessageSystemReady
    return f and not f() or false
end
local function mayAsk() return ns.atAuction and not ns.Throttled() and (first or GetTime() - openedAt > OWN_WAIT) end
function ns.AskNow() first = true end -- the player pressed a button: no wait for the game's search

local function pump()
    if asking or ns.pumping or #queue == 0 then return end
    ns.pumping = true
    C_Timer.After(.15, function()
        ns.pumping = nil
        if not ns.atAuction then queue = {} return end
        if asking or #queue == 0 then return end
        if ns.sending or ns.scanning or not mayAsk() then return pump() end
        local q = table.remove(queue, 1)
        asking = q
        local ok = pcall(C_AuctionHouse.SendSearchQuery, q.key, { { sortOrder = 0, reverseSort = false } }, true)
        if not ok then return ns.Answer(nil) end
        C_Timer.After(ANSWER_WAIT, function() if asking == q then ns.Answer(nil) end end)
    end)
end
function ns.Answer(lots)
    local q = asking
    asking = nil
    if q then q.fn(lots) end
    pump()
end

function ns.KeyName(key) return key.itemID .. ":" .. (key.itemLevel or 0) .. ":" .. (key.itemSuffix or 0) end
-- Reads the lots of an item, cheapest first: fn(lots), or fn(nil) when the house did not answer.
-- A lot: { price = of one, count, own, id = auction id, link }.
function ns.Search(key, fn, front)
    local name = ns.KeyName(key)
    for i, q in ipairs(queue) do if q.name == name then table.remove(queue, i) break end end
    local q = { key = key, name = name, fn = fn }
    if front then table.insert(queue, 1, q) else queue[#queue + 1] = q end
    pump()
end
function ns.DropSearches() queue, asking = {}, nil end

local function byPrice(a, b) return a.price < b.price end
ns.On("COMMODITY_SEARCH_RESULTS_UPDATED", function(id)
    if not asking or asking.key.itemID ~= id then return end
    local lots = {}
    for i = 1, math.min(C_AuctionHouse.GetNumCommoditySearchResults(id) or 0, 100) do
        local r = C_AuctionHouse.GetCommoditySearchResultInfo(id, i)
        if r and r.unitPrice then
            lots[#lots + 1] = { price = r.unitPrice, count = r.quantity or 1, own = (r.containsOwnerItem or (r.numOwnerItems or 0) > 0) and true or false }
        end
    end
    table.sort(lots, byPrice)
    ns.Answer(lots)
end)
ns.On("ITEM_SEARCH_RESULTS_UPDATED", function(key)
    if not asking or type(key) ~= "table" or ns.KeyName(key) ~= asking.name then return end
    local lots = {}
    for i = 1, math.min(C_AuctionHouse.GetNumItemSearchResults(key) or 0, 50) do
        local r = C_AuctionHouse.GetItemSearchResultInfo(key, i)
        if r and r.buyoutAmount and r.buyoutAmount > 0 then
            lots[#lots + 1] = { price = r.buyoutAmount, count = r.quantity or 1, id = r.auctionID, link = r.itemLink,
                own = (r.containsOwnerItem or r.containsAccountItem) and true or false }
        end
    end
    table.sort(lots, byPrice)
    ns.Answer(lots)
end)
ns.On("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", function() first = true end)

ns.On("AUCTION_HOUSE_SHOW", function()
    ns.atAuction, first, openedAt = true, false, GetTime()
    ns.DropSearches()
    if ns.OnAuction then ns.OnAuction(true) end
end)
local function closed()
    if not ns.atAuction then return end
    ns.atAuction, ns.sending, ns.scanning = nil, nil, nil
    ns.DropSearches()
    if ns.OnAuction then ns.OnAuction(false) end
    ns.CheckGear()
end
ns.On("AUCTION_HOUSE_CLOSED", closed)
-- The only sign of it when the player just walks away.
ns.On("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", function(kind)
    if Enum.PlayerInteractionType and kind == Enum.PlayerInteractionType.Auctioneer then closed() end
end)
