local _, ns = ...
-- Looks through the auction house for gear better than what is worn, with its prices.

local max = math.max
local PAGES, SECONDS = 4, 8 -- of one pass
local PER_SLOT, CHECKS, UNSURE = 4, 40, 10

local U = { offers = {}, byPrice = false }
ns.Upgrades = U

---- The passes: narrow questions, since the house cuts a long answer ------------------------------
local QUALITY -- green, blue, purple
function U.Passes()
    local F, class, level = Enum.AuctionHouseFilter, ns.Classes[ns.Class()], UnitLevel("player")
    if not class then return {} end
    QUALITY = { F.UncommonQuality, F.RareQuality, F.EpicQuality }
    local kind, out = class.armor[level >= 40 and 40 or 1] or class.armor[1], {}
    local function armor(sub, ...)
        local f = {}
        for _, inv in ipairs({ ... }) do f[#f + 1] = { classID = 4, subClassID = sub, inventoryType = inv } end
        out[#out + 1] = f
    end
    armor(kind, 1) armor(kind, 3) armor(kind, 5, 20) armor(kind, 6) armor(kind, 7) armor(kind, 8)
    armor(kind, 9) armor(kind, 10) armor(1, 16) armor(0, 2) armor(0, 11)
    local melee, far = {}, {}
    for _, sub in ipairs(class.w) do
        local t = (sub == 2 or sub == 3 or sub == 18 or sub == 19 or sub == 16) and far or melee
        t[#t + 1] = { classID = 2, subClassID = sub }
    end
    out[#out + 1] = melee
    if #far > 0 then out[#out + 1] = far end
    local off = { { classID = 4, subClassID = 0, inventoryType = 23 } }
    if class.shield then off[2] = { classID = 4, subClassID = 6 } end
    out[#out + 1] = off
    return out
end

---- Judging ------------------------------------------------------------------------------------
-- What is worn, with what was bought on this visit already in its place.
local function worn()
    local w = ns.Worn()
    if not w then return nil end
    for slot, it in pairs(U.have or {}) do w[slot] = it or nil end
    return w
end
local function spare()
    local out = {}
    for _, it in ipairs(ns.Bags()) do if it.info and it.info.slots then out[#out + 1] = it.info end end
    return out
end
local function group(slot) return (slot == 12 and 11) or (slot == 14 and 13) or (slot == 17 and 16) or slot end

local function judge(o, w, sp)
    o.gain = nil
    if not (o.info and w and ns.CanWear(o.info)) then return end
    -- A ring like the worn one: mostly unique.
    for _, slot in ipairs(o.info.slots) do if w[slot] and w[slot].id == o.info.id then return end end
    local gain, slot, old, oldItem, with = ns.Gain(o.info, w, sp)
    if ns.Better(gain, old, oldItem) then
        o.gain, o.slot, o.old, o.with = gain, slot, oldItem, with
        -- A two-hander takes the place of both hands.
        o.off = o.info.loc == "INVTYPE_2HWEAPON" and w[17] or nil
    end
end

-- Of one slot only what is better than everything cheaper, at most n of them.
local function pick(list, n)
    table.sort(list, function(a, b)
        if a.price ~= b.price then return a.price < b.price end
        return a.gain > b.gain
    end)
    local out, best = {}, 0
    for _, o in ipairs(list) do
        if o.gain > best * 1.03 then out[#out + 1], best = o, o.gain end
    end
    while #out > n do
        -- The one that adds least over the one before it goes.
        local at, least = 1, math.huge
        for i = 1, #out - 1 do
            local step = out[i].gain - (out[i - 1] and out[i - 1].gain or 0)
            if step < least then at, least = i, step end
        end
        table.remove(out, at)
    end
    return out
end
local function bySlot(list)
    local groups = {}
    for _, o in ipairs(list) do
        if o.gain and not o.gone then
            local g = group(o.slot)
            groups[g] = groups[g] or {}
            table.insert(groups[g], o)
        end
    end
    return groups
end

-- The offers as the window shows them.
function U.Judge()
    local w, sp = worn(), spare()
    if not w then return end
    local total, out = ns.GearScore(w), {}
    for _, o in ipairs(U.offers) do if not o.bought then judge(o, w, sp) end end
    local open = {}
    for _, o in ipairs(U.offers) do if not o.bought then open[#open + 1] = o end end
    for _, list in pairs(bySlot(open)) do
        for _, o in ipairs(pick(list, PER_SLOT)) do
            o.part = o.gain / total * 100
            out[#out + 1] = o
        end
    end
    local gold = GetMoney()
    table.sort(out, function(a, b)
        local x, y = a.price <= gold, b.price <= gold
        if x ~= y then return x end
        if not U.byPrice and a.gain ~= b.gain then return a.gain > b.gain end
        if a.price ~= b.price then return a.price < b.price end
        return a.id < b.id
    end)
    for _, o in ipairs(U.offers) do if o.bought then table.insert(out, 1, o) end end
    U.shown = out
end

---- The scan -----------------------------------------------------------------------------------
local function stop(text)
    ns.scanning, U.scan = nil, nil
    U.note = text
    U.Judge()
    ns.Refresh()
end

local nextPass, check
function U.Scan()
    if not ns.atAuction or ns.sending then return end
    if U.scan then return stop("Поиск остановлен") end
    if not ns.Spec() or #U.Passes() == 0 then return end
    ns.AskNow()
    ns.DropSearches()
    ns.Post.asked = {}
    U.offers, U.shown, U.have, U.note, U.scanned = {}, nil, nil, nil, true
    U.scan = { passes = U.Passes(), at = 0, keys = {}, seen = {} }
    ns.scanning = true
    nextPass()
end

function U.Progress()
    local s = U.scan
    if not s then return nil end
    if s.checks then return .6 + .4 * s.checked / max(1, s.checks), "Проверяю цены" end
    return .6 * s.at / #s.passes, "Ищу на аукционе"
end

local function take()
    -- What costs far more than the purse holds is not worth loading.
    local s, most = U.scan, max(10000, GetMoney() * 2)
    for _, r in ipairs(C_AuctionHouse.GetBrowseResults() or {}) do
        local k = r.itemKey
        if k and r.minPrice and r.minPrice > 0 and r.minPrice <= most and (r.totalQuantity or 0) > 0 and not r.containsOwnerItem then
            local name = ns.KeyName(k)
            if not s.seen[name] then
                s.seen[name] = true
                s.keys[#s.keys + 1] = { key = k, id = k.itemID, price = r.minPrice }
            end
        end
    end
end

-- The next pass once the house is ready; s.wait marks the pass we wait for.
nextPass = function()
    local s = U.scan
    if not s or not ns.atAuction then return end
    if ns.Throttled() then
        C_Timer.After(.2, function() if U.scan == s then nextPass() end end)
        return
    end
    s.at = s.at + 1
    s.pages = 1
    if s.at > #s.passes then return U.Weigh(s) end
    local level, at = UnitLevel("player"), s.at
    s.open = true
    C_AuctionHouse.SendBrowseQuery({ searchString = "", sorts = { { sortOrder = 0, reverseSort = false } },
        minLevel = max(1, level - 15), maxLevel = level, filters = QUALITY, itemClassFilters = s.passes[at] })
    s.last = GetTime()
    local function watch()
        if U.scan ~= s or s.at ~= at or not s.open then return end
        if GetTime() - s.last >= SECONDS then return U.PassDone(s) end
        C_Timer.After(1, watch)
    end
    C_Timer.After(1, watch)
    ns.Refresh()
end
function U.PassDone(s)
    s.open = false
    take()
    C_Timer.After(.1, function() if U.scan == s then nextPass() end end)
end
local function page()
    local s = U.scan
    if not s or not s.open then return end
    s.last = GetTime()
    if C_AuctionHouse.HasFullBrowseResults() or s.pages >= PAGES then return U.PassDone(s) end
    s.pages = s.pages + 1
    local at = s.at
    local function more()
        if U.scan ~= s or s.at ~= at or not s.open then return end
        if ns.Throttled() then return C_Timer.After(.2, more) end
        C_AuctionHouse.RequestMoreBrowseResults()
    end
    more()
end
ns.On("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", page)
ns.On("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", page)
ns.On("AUCTION_HOUSE_BROWSE_FAILURE", function()
    local s = U.scan
    if s and s.open then U.PassDone(s) end
end)

local STRONG = { "str", "agi", "int", "spi", "sta", "ap", "rap", "fap", "sp", "sd", "heal", "hit", "crit", "haste", "mp5", "def" }
local function plain(info)
    for _, k in ipairs(STRONG) do if info.stats[k] then return false end end
    for n = 2, 7 do if info.stats["school" .. n] then return false end end
    return true
end

-- Every key gets a first guess from its item data, a few at a time, once the client has it.
function U.Weigh(s)
    s.checks, s.checked = 1, 0
    ns.Refresh()
    local i, waits = 0, 0
    local w, sp = worn(), spare()
    local good, unsure, later = {}, {}, {}
    local function link(c)
        local suffix = c.key.itemSuffix or 0
        return suffix ~= 0 and ("item:%d::::::%d"):format(c.id, suffix) or "item:" .. c.id
    end
    local function look(c)
        c.info = ns.Info(link(c))
        if not c.info then return false end
        if not c.info.slots or not ns.CanWear(c.info) then return true end
        judge(c, w, sp)
        if c.gain then good[#good + 1] = c end
        -- A random "of the ..." shows its stats only in the lot itself.
        if plain(c.info) then unsure[#unsure + 1] = c end
        return true
    end
    local function run()
        if U.scan ~= s then return end
        w = w or worn()
        for _ = 1, 60 do
            i = i + 1
            local c = s.keys[i]
            if not c then break end
            if w and not look(c) or not w then later[#later + 1] = c end
        end
        if i < #s.keys then return C_Timer.After(.03, run) end
        if #later > 0 and waits < 12 then
            -- The client is still loading items: once more, a moment later.
            waits, s.keys, later, i = waits + 1, later, {}, 0
            return C_Timer.After(.5, run)
        end
        local list, has = {}, {}
        for _, g in pairs(bySlot(good)) do
            for _, c in ipairs(pick(g, PER_SLOT + 1)) do list[#list + 1], has[c] = c, true end
        end
        table.sort(list, function(a, b) return a.gain > b.gain end)
        while #list > CHECKS do table.remove(list) end
        -- The highest plain pieces the purse allows, one a slot at a time.
        local gold, slots = GetMoney(), {}
        table.sort(unsure, function(a, b)
            if a.info.ilvl ~= b.info.ilvl then return a.info.ilvl > b.info.ilvl end
            return a.price < b.price
        end)
        local extra = 0
        for _, c in ipairs(unsure) do
            local g = group(c.info.slots[1])
            if extra < UNSURE and not has[c] and c.price <= gold and (slots[g] or 0) < 2 then
                slots[g], extra, list[#list + 1] = (slots[g] or 0) + 1, extra + 1, c
            end
        end
        ns.scanning = nil
        s.checks = #list
        if #list == 0 then return stop("Улучшений не нашлось") end
        for _, c in ipairs(list) do check(s, c) end
    end
    run()
end

-- The real lots of a candidate, with their own stats.
check = function(s, c)
    ns.Search(c.key, function(lots)
        if U.scan ~= s then return end
        for n, lot in ipairs(lots or {}) do
            if n > 15 then break end
            if not lot.own and lot.link and lot.id then
                U.offers[#U.offers + 1] = { id = lot.id, key = c.key, link = lot.link, price = lot.price, info = ns.Info(lot.link) }
            end
        end
        s.checked = s.checked + 1
        U.Judge()
        if s.checked >= s.checks then
            return stop(#(U.shown or {}) == 0 and "Улучшений не нашлось" or nil)
        end
        ns.Refresh()
    end)
end

-- Links that were not loaded when their lot came.
function U.Loaded()
    local any
    for _, o in ipairs(U.offers) do
        if not o.info then
            o.info = ns.Info(o.link)
            any = any or o.info
        end
    end
    if any then
        U.Judge()
        if not U.scan and #(U.shown or {}) > 0 then U.note = nil end
    end
end

---- Buying: the first press asks the price again, the second one pays ---------------------------
local function say(text) U.note = text ns.Refresh() end
function U.Press(o)
    if not o or not ns.atAuction or ns.sending or o.bought or o.checking then return end
    U.note = nil
    if o.price > GetMoney() then return say("Не хватает " .. ns.Money(o.price - GetMoney())) end
    if o.ready and GetTime() - o.ready < 45 then
        if ns.Throttled() then return say("Аукцион занят, нажми ещё раз") end
        o.ready = nil
        ns.sending, U.buying = o, o
        C_AuctionHouse.PlaceBid(o.id, o.price)
        C_Timer.After(10, function()
            if U.buying == o then
                U.buying = nil
                if ns.sending == o then ns.sending = nil end
                say("Аукцион не ответил. Проверь почту, прежде чем покупать снова")
            end
        end)
        return ns.Refresh()
    end
    o.checking, o.ready = true, nil
    ns.AskNow()
    ns.Search(o.key, function(lots)
        o.checking = nil
        if not lots then return say("Аукцион не ответил, нажми ещё раз") end
        local same
        for _, lot in ipairs(lots) do
            if lot.id == o.id and not lot.own then same = lot break end
        end
        -- Sold meanwhile: the same thing for no more money will do.
        for _, lot in ipairs(same and {} or lots) do
            if lot.link == o.link and not lot.own and lot.price <= o.price then same = lot break end
        end
        if not same then
            o.gone = true
            U.Judge()
            return say("Этот лот уже купили")
        end
        o.id, o.price, o.ready = same.id, same.price, GetTime()
        ns.Refresh()
    end, true)
    ns.Refresh()
end
ns.On("AUCTION_HOUSE_PURCHASE_COMPLETED", function(id)
    local o = U.buying
    if not o or id ~= o.id then return end
    U.buying = nil
    if ns.sending == o then ns.sending = nil end
    o.bought = true
    ns.cdb.bought[o.info.id] = true
    U.have = U.have or {}
    U.have[o.slot] = o.info
    if o.info.loc == "INVTYPE_2HWEAPON" then U.have[17] = false end
    U.Judge()
    say("Куплено: " .. o.info.name .. ". Забери из почты, наденется само")
end)
ns.On("AUCTION_HOUSE_SHOW_ERROR", function()
    local o = U.buying
    if not o then return end
    U.buying = nil
    if ns.sending == o then ns.sending = nil end
    say("Аукцион отказал: лот ушёл или цена другая")
end)
ns.On("PLAYER_MONEY", function() if ns.atAuction and U.shown then U.Judge() ns.Refresh() end end)

---- What the window shows -------------------------------------------------------------------
U.title = "Улучшения"
U.fit = 7 -- the rest of the room is the comparison
function U.List()
    local out, gold = {}, GetMoney()
    for _, o in ipairs(U.shown or {}) do
        local v = { name = "u" .. o.id, row = o, icon = o.info.icon, quality = o.info.quality, title = o.info.name, link = o.link }
        v.text = ns.KindName(o.info, o.slot)
        if o.bought then v.right, v.dim = "куплено", true
        else
            v.text = ("|cff40d060+%s%%|r  %s"):format(("%.1f"):format(o.part):gsub("%.0$", ""), v.text)
            v.right = o.checking and "проверяю…" or U.buying == o and "покупаю…" or ns.Money(o.price)
            v.hot = o.ready and true or nil
            v.dim = o.price > gold
            v.compare = { old = {}, new = { o.info }, oldSlot = o.slot, newSlot = o.slot }
            if o.old then table.insert(v.compare.old, o.old) end
            if o.off and o.off ~= o.old then table.insert(v.compare.old, o.off) end
            if o.with then table.insert(v.compare.new, o.with) end
        end
        out[#out + 1] = v
    end
    return out
end
function U.Status()
    if U.note then return U.note end
    local _, text = U.Progress()
    if text then return text .. "…" end
    local spec = ns.Spec()
    return "Золото: " .. ns.Money(GetMoney()) .. (spec and ", веса: " .. spec.name or "")
end
U.empty = "Нажми «Отсканировать»: покажу, какие вещи\nна аукционе лучше твоих и сколько стоят."
function U.Hints(v)
    local o, h = v and v.row, {}
    h.y = U.scan and "Остановить" or "Отсканировать"
    if o and not o.bought then h.a = o.ready and "Купить за " .. ns.Money(o.price) or "Купить" end
    if #(U.shown or {}) > 1 then h.x = U.byPrice and "Сначала лучшие" or "Сначала дешёвые" end
    return h
end
U.A, U.Y = function(v) U.Press(v and v.row) end, function() U.Scan() end
U.X = function() U.byPrice = not U.byPrice U.Judge() ns.Refresh() end
