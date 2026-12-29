local _, ns = ...
-- Puts up for auction what the data says sells there, one lot a press.

local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min
ns.HOURS = { 2, 8, 24 }
local FRESH = 300 -- seconds a price stays good

local P = { rows = {}, prices = {}, failed = {}, asked = {}, posted = 0, income = 0 }
ns.Post = P

-- What the lots themselves say an item goes for: the lot in the middle, or a third into the units.
local function middle(lots, commodity)
    local all, seen = 0, 0
    for _, l in ipairs(lots) do all = all + l.count end
    for _, l in ipairs(lots) do
        seen = seen + l.count
        if seen >= all * (commodity and .34 or .5) then return l.price end
    end
end

-- The price of one to ask, or nil when nothing tells it. lots: cheapest first. ref: what it usually goes for.
function ns.PickPrice(lots, ref, commodity)
    ref = ref or middle(lots, commodity)
    if not ref then return nil end
    local all = 0
    for _, l in ipairs(lots) do all = all + l.count end
    local seen, base = 0, nil
    for _, l in ipairs(lots) do
        seen = seen + l.count
        -- A few lots far under the usual price are bait or a mistake: they go in a minute.
        local bait = not l.own and l.price < ref * .5 and seen < all * (commodity and .2 or .34)
        if not bait then base = l break end
    end
    local price
    if not base then price = commodity and ref or ref * 1.1
    elseif base.own or commodity then price = base.price
    else price = base.price * .99 end
    -- Nobody waits for a price far over the usual one. Where many are on sale the market itself
    -- has gone up since the data was made, so it counts more than the data.
    price = min(price, ref * (not commodity and 3 or all >= 40 and 4 or 1.5))
    local C = C_AuctionHouse
    if C.SupportsCopperValues and not C.SupportsCopperValues() then
        local s = price / 100
        price = max(1, base and floor(s) or ceil(s)) * 100
    end
    return max(1, floor(price))
end

local function location(row) return ItemLocation:CreateFromBagAndSlot(row.bag, row.slot) end
local function stillThere(row)
    local now = ns.SlotItem(row.bag, row.slot)
    return now and now.itemID == row.id and now.hyperlink == row.link and not now.isLocked
end

-- Why a thing that could be sold is held back; X puts it up all the same.
local HELD = { use = "расходник, вдруг пригодится", bag = "сумка", recipe = "рецепт твоей профессии", supply = "куплено в «Расходники»",
    later = "наденешь позже", wear = "лучше надетого", ["taken off"] = "снято тобой или в комплекте", quest = "нужно для задания", fishing = "в руках удочка" }
local function sellable(it)
    local f = C_AuctionHouse.IsSellItemValid
    return not (ns.atAuction and f) or f(location(it), false) and true or false
end

-- The rows: what to post first, then what is held back, kept or worth more to a vendor.
function P.Build()
    local rows, keep, by, kept = {}, {}, {}, {}
    local function add(it, m, try)
        local stack = m and m.mat or not m and not it.info.slots or false
        if stack and by[it.id] then by[it.id].count = by[it.id].count + it.count return end
        local row = { id = it.id, link = it.link, info = it.info, bag = it.bag, slot = it.slot, count = it.count,
            dur = m and m.dur or 3, ref = m and m.ref, mat = stack, known = m and true or false, try = try }
        row.name = stack and "m" .. it.id or it.bag .. ":" .. it.slot .. ":" .. it.link
        if stack then by[it.id] = row end
        rows[#rows + 1] = row
    end
    for _, it in ipairs((ns.Sort())) do
        if it.info and not it.bound then
            local m = ns.Market(it.id)
            local toVendor = ns.cdb.toVendor[it.id]
            local mine = it.what == "keep" and it.why == "mine"
            local vendor = it.what == "sell" and toVendor or it.why == "cheap"
            local held = it.what == "equip" and HELD.wear or it.what == "keep" and HELD[it.why]
            if it.quest or it.info.class == 12 or it.info.bind == 4 or it.info.quality == 0 then held = nil end
            if it.what == "post" and (m or sellable(it)) then add(it, m)
            elseif it.why == "green" and not toVendor and sellable(it) then add(it, nil, true)
            elseif (mine or vendor or held) and not kept[it.id] and (m or sellable(it)) then
                kept[it.id] = true
                keep[#keep + 1] = { id = it.id, link = it.link, info = it.info, count = it.count, name = "k" .. it.id, mine = mine,
                    vendor = vendor and true, hand = it.why == "cheap", held = not mine and not vendor and held or nil }
            end
        end
    end
    table.sort(rows, function(a, b)
        if a.known ~= b.known then return a.known end
        if not a.known and a.info.quality ~= b.info.quality then return a.info.quality > b.info.quality end
        if a.mat ~= b.mat then return a.mat end
        local x, y = (a.ref or 0) * a.count, (b.ref or 0) * b.count
        if x ~= y then return x > y end
        return a.name < b.name
    end)
    for _, k in ipairs(keep) do rows[#rows + 1] = k end
    P.rows = rows
    P.AskPrices()
    return rows
end

local function keyOf(row)
    if not row.key and stillThere(row) then
        local loc = location(row)
        if C_AuctionHouse.IsSellItemValid and not C_AuctionHouse.IsSellItemValid(loc, false) then
            row.problem = "нельзя выставить"
            return nil
        end
        row.key = C_AuctionHouse.GetItemKeyFromItem(loc)
        local status = C_AuctionHouse.GetItemCommodityStatus(loc)
        row.commodity = status == 2 or (status ~= 1 and row.mat) or false
    end
    return row.key
end

local function idle(row) return row.mine or row.vendor or row.held end
local function answer(row)
    if idle(row) or not keyOf(row) then return nil end
    local got = P.prices[ns.KeyName(row.key)]
    return got and GetTime() - got.at <= FRESH and got or nil
end
-- What the auction house says about a row: its price, or nil while we do not know it. The second
-- value: the price is not from today's lots.
function P.Price(row)
    local got = answer(row)
    if not got then return nil end
    local old = not row.ref and #got.lots == 0 and ns.db.seen[ns.KeyName(row.key)]
    return ns.PickPrice(got.lots, row.ref or old and old.price, row.commodity), got.guess or old and true or nil
end
-- The house has answered, and still nothing tells a price: nobody sells it.
function P.NoPrice(row) return answer(row) and not P.Price(row) or false end

function P.AskPrices(front)
    if not ns.atAuction then return end
    local function ask(row, first)
        if answer(row) or not row.key or row.problem then return end
        local name = ns.KeyName(row.key)
        if P.asked[name] and not first then return end
        P.asked[name] = true
        ns.Search(row.key, function(lots)
            P.asked[name] = nil
            if lots then
                P.prices[name], P.failed[name] = { lots = lots, at = GetTime() }, nil
                local price = not row.ref and #lots > 0 and P.Price(row)
                if price then ns.db.seen[name] = { price = price, at = time() } end
            else
                P.failed[name] = (P.failed[name] or 0) + 1
                -- No answer twice: the usual price will do.
                if P.failed[name] >= 2 then P.prices[name] = { lots = {}, at = GetTime(), guess = true }
                elseif ns.atAuction then P.AskPrices() end
            end
            P.CheckVendor(row)
            ns.Refresh()
        end, first)
    end
    for _, row in ipairs(P.rows) do ask(row) end
    if front then ask(front, true) end
end

-- An auction that brings less than the vendor: next time to the vendor.
function P.CheckVendor(row)
    local price, guess = P.Price(row)
    local got = row.try and not price and answer(row)
    if got and not got.guess then -- nobody sells such a green thing: the vendor may have it
        ns.cdb.toVendor[row.id] = time()
        ns.Later("rows", .1, function() P.Build() ns.Refresh() end)
        return true
    end
    -- Green gear the data does not name sells slowly: it has to bring clearly more than the vendor.
    local least = row.try and row.info.sell * 1.4 + 300 or row.info.sell
    if price and not guess and row.try and price * .95 > least then ns.db.worth[row.id] = time() end
    if price and not guess and row.info.sell > 0 and price * .95 <= least then
        ns.db.offer[row.id], ns.db.worth[row.id] = nil, nil
        ns.cdb.toVendor[row.id] = time()
        ns.Later("rows", .1, function() P.Build() ns.Refresh() end)
        return true
    end
end

local function say(text) P.note = text ns.Refresh() end

-- The press. Everything the game asks a press for happens in here.
function P.Press(row)
    if not row or ns.sending or not ns.atAuction then return end
    if idle(row) then return end
    P.note = nil
    if row.problem then return say(row.problem) end
    if not stillThere(row) then P.Build() return say("Сумки изменились, список обновлён") end
    if ns.Throttled() then return say("Аукцион занят, нажми ещё раз") end
    local C, loc = C_AuctionHouse, location(row)
    if row.confirm then
        local c = row.confirm
        row.confirm = nil
        ns.sending = row
        if c.commodity then C.ConfirmPostCommodity(loc, c.dur, c.count, c.price)
        else C.ConfirmPostItem(loc, c.dur, c.count, nil, c.price) end
        return P.Wait(row, c)
    end
    local price = P.Price(row)
    if not price then
        if P.NoPrice(row) then return say("Никто не продаёт, цены нет: выставь в окне игры") end
        ns.AskNow()
        P.AskPrices(row)
        return say("Узнаю цену…")
    end
    if P.CheckVendor(row) then return say("Торговец заплатит больше: продам ему") end
    local count = row.commodity and min(C.GetAvailablePostCount(loc) or 0, row.count) or 1
    if count < 1 then return say("Аукцион не принимает этот предмет") end
    local deposit
    if row.commodity then deposit = C.CalculateCommodityDeposit(row.id, row.dur, count)
    else deposit = C.CalculateItemDeposit(loc, row.dur, count) end
    if (deposit or 0) > GetMoney() then return say("Не хватает денег на залог: " .. ns.Money(deposit)) end
    local lot = { commodity = row.commodity, dur = row.dur, count = count, price = price }
    ns.sending = row
    local ask
    if row.commodity then ask = C.PostCommodity(loc, row.dur, count, price)
    else ask = C.PostItem(loc, row.dur, count, nil, price) end
    if ask then
        ns.sending, row.confirm = nil, lot
        return say("Игра просит подтвердить: нажми ещё раз")
    end
    P.Wait(row, lot)
end

function P.Wait(row, lot)
    P.lot = lot
    ns.Refresh()
    C_Timer.After(8, function()
        if ns.sending == row and P.lot == lot then
            ns.sending = nil
            P.Build()
            say("Аукцион не ответил, проверь список")
        end
    end)
end

ns.On("AUCTION_HOUSE_AUCTION_CREATED", function()
    local row, lot = ns.sending, P.lot
    if not (row and lot) then return end
    ns.sending, P.lot = nil, nil
    P.posted, P.income = P.posted + 1, P.income + lot.price * lot.count * .95
    local got = P.prices[ns.KeyName(row.key)]
    if got then table.insert(got.lots, 1, { price = lot.price, count = lot.count, own = true }) end
    row.done = true
    for i, r in ipairs(P.rows) do if r == row then table.remove(P.rows, i) break end end
    ns.Later("rows", .5, function() P.Build() ns.Refresh() end)
    ns.Refresh()
end)
local function failed()
    if ns.sending and P.lot then
        local row = ns.sending
        ns.sending, P.lot = nil, nil
        row.problem = "аукцион отказал"
        say("Аукцион отказал: " .. row.info.name)
    end
end
ns.On("AUCTION_HOUSE_POST_ERROR", failed)
ns.On("AUCTION_HOUSE_SHOW_ERROR", failed)

ns.On("BAG_UPDATE_DELAYED", function()
    if ns.atAuction and not ns.sending then ns.Later("rows", .4, function() P.Build() ns.Refresh() end) end
end)

-- The second button: keep this item, or give it back to the list.
function P.Keep(row)
    if not row or ns.sending then return end
    if row.vendor then ns.cdb.toVendor[row.id] = nil
    elseif row.mine or row.held then ns.db.keep[row.id], ns.db.offer[row.id] = nil, true
    else ns.db.keep[row.id], ns.db.offer[row.id] = true, nil end
    P.note = nil
    P.Build()
    ns.Refresh()
end

---- What the window shows -------------------------------------------------------------------
P.title = "Выставить"
function P.List()
    local out = {}
    for _, row in ipairs(P.rows) do
        local v = { name = row.name, row = row, icon = row.info.icon, quality = row.info.quality, title = row.info.name,
            link = row.link, count = row.count > 1 and row.count or nil }
        if row.mine then v.text, v.dim = "оставлено себе", true
        elseif row.vendor then v.text, v.dim = row.hand and "торговец платит больше, продай сам" or "торговец платит больше", true
        elseif row.held then v.text, v.dim = row.held, true
        else
            local price, guess = P.Price(row)
            v.text = "на " .. ns.HOURS[row.dur] .. " ч"
            if row.problem then v.text, v.dim = row.problem, true
            elseif ns.sending == row then v.right = "выставляю…"
            elseif row.confirm then v.right = "подтверди"
            elseif price then
                v.right = ns.Money(price * row.count)
                if row.count > 1 then v.text = v.text .. ", по " .. ns.Money(price) end
                if guess then v.text = v.text .. (row.ref and ", обычная цена" or ", прошлая цена") end
            elseif P.NoPrice(row) then
                v.text, v.dim = "никто не продаёт, цены нет", true
            else v.right = "узнаю цену…" end
        end
        if row.info.slots then v.detail = ns.StatText(row.info) end
        out[#out + 1] = v
    end
    return out
end
function P.Status()
    if P.note then return P.note end
    if P.posted > 0 then return ("Выставлено лотов: %d, придёт до %s"):format(P.posted, ns.Money(P.income)) end
    return ""
end
P.empty = "Нечего выставлять: в сумках нет ничего,\nчто принимает аукцион."
function P.Hints(v)
    local row = v and v.row
    if not row then return {} end
    return { a = not idle(row) and (row.confirm and "Подтвердить" or "Выставить") or nil,
        x = idle(row) and "Вернуть в список" or "Оставить себе" }
end
P.A, P.X = function(v) P.Press(v and v.row) end, function(v) P.Keep(v and v.row) end
