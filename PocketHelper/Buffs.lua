local _, ns = ...
local L = ns.L
-- Consumables worth buying while levelling: what this character may use now, what each gives the
-- spec, what it costs here, and the purchase (a press asks the price, the next one pays).

local floor, max, min, ceil = math.floor, math.max, math.min, math.ceil
local B = { hours = 2, way = {} }
ns.Buffs = B

local STAT = { STRENGTH = "str", AGILITY = "agi", INTELLECT = "int", SPIRIT = "spi", STAMINA = "sta", ATTACK_POWER = "ap", MP5 = "mp5", ARMOR = "armor" }
local WORD = { STRENGTH = L.ST_str, AGILITY = L.ST_agi, INTELLECT = L.ST_int, SPIRIT = L.ST_spi, STAMINA = L.ST_sta, ATTACK_POWER = L.ST_ap,
    MP5 = L.ST_mp5, HP5 = L.ST_hp5, ARMOR = L.ST_armor, HEALTH = L.ST_health, SPELL_DAMAGE = L.ST_sp, HEALING = L.ST_heal,
    WEAPON_DAMAGE = L.ST_weapon, CRIT = L.ST_crit, HIT = L.ST_hit, FIRE_DAMAGE = L.ST_fire, FROST_DAMAGE = L.ST_frost,
    SHADOW_DAMAGE = L.ST_shadow, HOLY_DAMAGE = L.ST_holy, NATURE_DAMAGE = L.ST_nature }
local SCHOOL = { HOLY_DAMAGE = 2, FIRE_DAMAGE = 3, NATURE_DAMAGE = 4, FROST_DAMAGE = 5, SHADOW_DAMAGE = 6 }
local MANA = { PRIEST = 1, PALADIN = 1, HUNTER = 1, SHAMAN = 1, WARLOCK = 1, DRUID = 1, MAGE = 1 }
local EDGED, BLUNT = { [0] = 1, [1] = 1, [6] = 1, [7] = 1, [8] = 1, [13] = 1, [15] = 1 }, { [4] = 1, [5] = 1, [10] = 1, [13] = 1 }
local KINDS = { "health", "mana", "elixir", "food", "weapon", "bandage" }
local TITLE = { elixir = L.BK_elixir, food = L.BK_food, weapon = L.BK_weapon, health = L.BK_health, mana = L.BK_mana, bandage = L.BK_bandage }
local GROUPS = 4 -- of elixirs, the strongest for the spec
local LOOK = { elixir = 4, food = 5, weapon = 3, health = 5, mana = 3, bandage = 2 } -- prices asked, of one group
local WORTH = .05 -- of the money: cheap enough to recommend

-- What the numbers of an item are worth to the spec, in the same points as gear.
function B.Value(spec, stats, two)
    local v = 0
    for k, n in pairs(stats) do
        local s = STAT[k]
        if k == "RESTORE" then v = v + n
        elseif k == "ATTACK_POWER" then v = v + n * ((spec.ap or 0) + (spec.rap or 0))
        elseif k == "HEALING" then v = v + n * (spec.kind == "heal" and spec.heal or 0)
        elseif k == "SPELL_DAMAGE" then v = v + n * (spec.kind ~= "heal" and spec.sp or 0)
        elseif SCHOOL[k] then v = v + n * (spec.school == SCHOOL[k] and spec.sp or 0)
        -- a point on each hit, by the usual speed of such a weapon
        elseif k == "WEAPON_DAMAGE" then v = v + n / (two and 3.4 or 2.5) * (spec.mh or 0)
        elseif k == "CRIT" then v = v + n * 14 * (spec.crit or 0) -- rating for a percent
        elseif k == "HIT" then v = v + n * 10 * (spec.hit or 0)
        elseif s and k ~= "STAMINA" and k ~= "ARMOR" then v = v + n * (spec[s] or 0)
        else
            -- What only keeps one alive settles little, but for a tank.
            local unit = max(spec.str or 0, spec.agi or 0, spec.sp or 0, spec.heal or 0)
            local sta, armor = spec.sta or .05 * unit, spec.armor or .001 * unit
            v = v + n * (k == "STAMINA" and sta or k == "HEALTH" and sta / 10 or k == "ARMOR" and armor or k == "HP5" and sta / 5 or 0)
        end
    end
    return v
end

local function firstAid()
    if not (GetProfessions and GetProfessionInfo) then return 0 end
    for i = 1, 6 do
        local index = select(i, GetProfessions())
        if index then
            local _, _, skill, _, _, _, line = GetProfessionInfo(index)
            if line == 129 then return skill or 0 end
        end
    end
    return 0
end

-- What to ask prices for: groups of { id, value, d }, best first; one of a group works at a time.
function B.Candidates()
    local spec, class, level = ns.Spec(), ns.Class(), UnitLevel("player")
    if not spec then return {} end
    local link = GetInventoryItemLink("player", 16)
    local held = link and ns.Info(link)
    local aid, groups, by = firstAid(), {}, {}
    for id, d in pairs(ns.BuffItems) do
        local kind, ok = d[1], d[2] <= level and (not d.class or d.class:find(class, 1, true) ~= nil)
        if kind == "weapon" then
            local sub = held and held.class == 2 and held.sub
            ok = ok and sub and (d.fits == "any" or d.fits == "edged" and EDGED[sub] or d.fits == "blunt" and BLUNT[sub] or d.fits == "melee" and (EDGED[sub] or BLUNT[sub])
                or d.fits == "staff" and sub == 10)
            -- A caster hits nobody, and a hunter shoots.
            if d[3].WEAPON_DAMAGE and (spec.kind ~= "phys" or spec.feral or class == "HUNTER") then ok = false end
        elseif kind == "mana" then ok = ok and MANA[class]
        elseif kind == "bandage" then ok = ok and aid >= (d.skill or 1) end
        if d.melee and (spec.kind ~= "phys" or class == "HUNTER") then ok = false end
        local value = ok and B.Value(spec, d[3], held and held.loc == "INVTYPE_2HWEAPON") or 0
        if value > 0 then
            local name = kind == "elixir" and "e" .. (d.group or id) or kind
            if not by[name] then
                by[name] = { kind = kind }
                groups[#groups + 1] = by[name]
            end
            table.insert(by[name], { id = id, value = value, d = d, kind = kind })
        end
    end
    for _, g in ipairs(groups) do
        table.sort(g, function(a, b) if a.value ~= b.value then return a.value > b.value end return a.id < b.id end)
        for i = #g, LOOK[g.kind] + 1, -1 do g[i] = nil end
    end
    table.sort(groups, function(a, b)
        if a.kind ~= b.kind then for _, k in ipairs(KINDS) do if a.kind == k then return true elseif b.kind == k then return false end end end
        if a[1].value ~= b[1].value then return a[1].value > b[1].value end
        return a[1].id < b[1].id
    end)
    local out, elixirs = {}, 0
    for _, g in ipairs(groups) do
        if g.kind == "elixir" then elixirs = elixirs + 1 end
        if g.kind ~= "elixir" or elixirs <= GROUPS then out[#out + 1] = g end
    end
    return out
end

---- Prices ------------------------------------------------------------------------------------------
local function link(id) return "item:" .. id end
-- What n of it cost now, and how many there are.
function B.Total(lots, n)
    local sum, got = 0, 0
    for _, l in ipairs(lots or {}) do
        if not l.own then
            local take = min(n - got, l.count)
            sum, got = sum + take * l.price, got + take
            if got >= n then break end
        end
    end
    return sum, got
end
local function perHour(o)
    if o.kind == "health" or o.kind == "mana" or o.kind == "bandage" then return 2.5 end
    return 3600 / (o.d.dur or 3600)
end
function B.Want(o) return max(1, ceil(B.hours * perHour(o))) end
function B.Have(o) return (C_Item.GetItemCount(o.id) or 0) + (B.way[o.id] or 0) end
-- What a press buys: up to the stock, and with the stock there one more hour of it.
function B.Next(o)
    local need = B.Want(o) - B.Have(o)
    if need > 0 then return need end
    return max(1, ceil(perHour(o))), true
end

function B.Ask()
    if not ns.atAuction or B.scan then return end
    local groups, s = B.Candidates(), { left = 0, all = 0 }
    B.groups, B.note = groups, nil
    local list = {}
    for _, g in ipairs(groups) do for _, o in ipairs(g) do list[#list + 1] = o end end
    if #list == 0 then return ns.Refresh() end
    B.scan, s.left, s.all = s, #list, #list
    ns.AskNow()
    for i = #list, 1, -1 do -- to the front of the queue, so the last one asked stands first
        local o = list[i]
        o.info = ns.Info(link(o.id))
        ns.Search(C_AuctionHouse.MakeItemKey(o.id), function(lots)
            if B.scan ~= s then return end
            o.lots = lots or {}
            s.left = s.left - 1
            if s.left <= 0 then B.scan = nil end
            ns.Refresh()
        end, true)
    end
    ns.Refresh()
end
-- The window came to this tab.
function B.Shown() if ns.atAuction and not B.groups and not B.scan then B.Ask() end end
ns.On("AUCTION_HOUSE_SHOW", function() B.groups, B.scan, B.now, B.note = nil, nil, nil, nil end)
ns.On("AUCTION_HOUSE_CLOSED", function() B.scan, B.now = nil, nil end)

-- Of a group: the best on sale, and one much cheaper instead when there is one.
local function choose(g)
    local out = {}
    for _, o in ipairs(g) do
        local sum, got = B.Total(o.lots, 1)
        o.info = o.info or ns.Info(link(o.id))
        if got > 0 and o.info and o.info.level <= UnitLevel("player") then
            if not out[1] then out[1] = o o.unit = sum
            elseif o.value == out[1].value and #out == 1 and sum < out[1].unit then out[1] = o o.unit = sum
            elseif o.value < out[1].value and #out == 1 and sum <= out[1].unit * .6 then out[2] = o o.unit = sum end
        end
    end
    return out
end

---- Buying --------------------------------------------------------------------------------------------
local function say(text) B.note = text ns.Refresh() end
local function drop()
    local now = B.now
    B.now = nil
    if ns.sending == now then ns.sending = nil end
    if now and now.phase == "ready" and now.commodity and C_AuctionHouse.CancelCommoditiesPurchase then pcall(C_AuctionHouse.CancelCommoditiesPurchase) end
end
local function waitFor(now, seconds, text)
    local phase = now.phase
    C_Timer.After(seconds, function()
        if B.now == now and now.phase == phase then
            drop()
            say(text)
        end
    end)
end
function B.Press(o)
    if not o or not ns.atAuction then return end
    B.note = nil
    local now = B.now
    if now and now.o == o and now.phase == "ready" then
        if ns.Throttled() then return say(L.AH_BUSY) end
        if now.total > GetMoney() then drop() return say(L.NO_MONEY) end
        now.phase, ns.sending = "buying", now
        if now.commodity then C_AuctionHouse.ConfirmCommoditiesPurchase(o.id, now.n)
        else C_AuctionHouse.PlaceBid(now.lot.id, now.lot.price) end
        waitFor(now, 10, L.AH_SILENT_MAIL)
        return ns.Refresh()
    end
    if now and now.phase ~= "ready" or ns.sending or B.scan then return end
    if now then drop() end
    local n = B.Next(o)
    local sum, got = B.Total(o.lots, n)
    if got == 0 then return say(L.AH_GONE) end
    if sum > GetMoney() then return say(L.SHORT_OF:format(ns.Money(sum - GetMoney()))) end
    if ns.Throttled() then return say(L.AH_BUSY) end
    local lot
    for _, l in ipairs(o.lots) do if not l.own then lot = l break end end
    now = { o = o, n = got, commodity = not lot.id, lot = lot }
    B.now = now
    if now.commodity then
        now.phase, ns.sending = "quote", now
        C_AuctionHouse.StartCommoditiesPurchase(o.id, got)
        waitFor(now, 8, L.AH_SILENT)
    else
        -- Sold as a single lot: one a purchase.
        now.phase, now.n, now.total = "ready", 1, lot.price
        waitFor(now, 40, "")
    end
    ns.Refresh()
end
ns.On("COMMODITY_PRICE_UPDATED", function(_, total)
    local now = B.now
    if not now or now.phase ~= "quote" then return end
    now.phase, now.total, ns.sending = "ready", total or 0, nil
    waitFor(now, 40, "")
    ns.Refresh()
end)
ns.On("COMMODITY_PRICE_UNAVAILABLE", function()
    if B.now and B.now.phase == "quote" then drop() say(L.QUOTE_LESS) end
end)
local function done()
    local now = B.now
    if not now or now.phase ~= "buying" then return end
    drop()
    local o, left = now.o, now.n
    B.way[o.id] = (B.way[o.id] or 0) + now.n
    ns.cdb.supplies[o.id] = true -- bought to use: never sold or put up again
    for i = #o.lots, 1, -1 do o.lots[i] = { price = o.lots[i].price, count = o.lots[i].count, own = o.lots[i].own, id = o.lots[i].id } end
    while left > 0 do
        local at
        for i, l in ipairs(o.lots) do if not l.own then at = i break end end
        if not at then break end
        local take = min(left, o.lots[at].count)
        o.lots[at].count, left = o.lots[at].count - take, left - take
        if o.lots[at].count <= 0 then table.remove(o.lots, at) end
    end
    say(L.BOUGHT_N:format(o.info.name, now.n))
end
local function failed()
    if B.now and B.now.phase == "buying" then drop() say(L.AH_REFUSED) end
end
ns.On("COMMODITY_PURCHASE_SUCCEEDED", done)
ns.On("COMMODITY_PURCHASE_FAILED", failed)
ns.On("AUCTION_HOUSE_PURCHASE_COMPLETED", function(id) if B.now and B.now.lot and B.now.lot.id == id then done() end end)
ns.On("AUCTION_HOUSE_SHOW_ERROR", failed)
-- What the mailbox gave is counted in the bags now.
ns.On("MAIL_SHOW", function() B.way = {} end)

---- The tab ----------------------------------------------------------------------------------------------
local function gives(o)
    local out, r = {}, o.d[3].RESTORE
    if r then return (o.kind == "mana" and L.GIVES_MANA or L.GIVES_HEALTH):format(r) end
    local keys = {}
    for k in pairs(o.d[3]) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do
        local n, w = o.d[3][k], WORD[k] or k
        out[#out + 1] = w .. (n > 0 and " +" or " ") .. n .. ((k == "CRIT" or k == "HIT") and "%" or "")
    end
    return table.concat(out, ", ")
end
local function span(sec) return sec >= 3600 and L.HOURS:format(floor(sec / 3600)) or L.MINUTES:format(floor(sec / 60)) end
B.title = L.BUFFS
B.empty = L.BUFFS_EMPTY
function B.List()
    local out, gold = {}, GetMoney()
    for _, g in ipairs(B.groups or {}) do
        local picks = choose(g)
        -- Potions are looked for by name: say it when there are none.
        if not picks[1] and not B.scan and (g.kind == "health" or g.kind == "mana") then
            local best = g[1].info
            out[#out + 1] = { name = "none" .. g.kind, icon = best and best.icon, title = TITLE[g.kind], right = L.NOT_SOLD, dim = true,
                detail = L.NOT_SOLD_D }
        end
        for n, o in ipairs(picks) do
            local have, need, more = B.Have(o), B.Next(o)
            local sum, got = B.Total(o.lots, need)
            local now = B.now and B.now.o == o and B.now
            local v = { name = "b" .. o.id, row = o, icon = o.info.icon, quality = o.info.quality, title = o.info.name, count = min(need, got) }
            v.text = gives(o)
            local cheap = not more and sum <= gold * WORTH
            if cheap then v.text = "|cff40d060" .. L.CHEAP .. "|r  " .. v.text end
            if more then v.text = "|cff40d060" .. L.LASTS_H:format(floor(have / perHour(o) * 2) / 2) .. "|r  " .. v.text end
            if now and now.phase == "quote" then v.right = L.ASKING
            elseif now and now.phase == "buying" then v.right = L.BUYING
            else v.right, v.dim = (more and L.ONE_MORE_H or "%s"):format(ns.Money(now and now.total or sum)), more and not now or sum > gold end
            v.detail = ("|cff9a9a9a%s.|r %s%s%s\n%s%s"):format(TITLE[o.kind],
                gives(o), o.d.dur and L.FOR_TIME:format(span(o.d.dur)) or "",
                n == 2 and L.CHEAPER_THAN:format(picks[1].info.name) .. (o.kind == "elixir" and L.NO_STACK or "") or "",
                have > 0 and L.HAVE_N:format(have) or "",
                cheap and "|cff40d060" .. L.ADVICE .. "|r" or got < need and L.ONLY_N:format(got) or
                    L.EACH:format(ns.Money(sum / max(1, got))) .. (more and L.TOP_UP or ""))
            out[#out + 1] = v
        end
    end
    return out
end
function B.Progress() if B.scan then return 1 - B.scan.left / max(1, B.scan.all) end end
function B.Status()
    if B.note and B.note ~= "" then return B.note end
    if B.scan then return L.ASKING_ALL end
    local spec = ns.Spec()
    return L.GOLD_FOR:format(ns.Money(GetMoney()), B.hours, spec and L.FOR_SPEC:format(spec.name) or "")
end
function B.Hints(v)
    local o, h = v and v.row, { x = L.STOCK:format(B.hours), y = B.groups and L.REFRESH or L.ASK }
    if o then
        local now = B.now and B.now.o == o and B.now.phase == "ready" and B.now
        h.a = now and L.BUY_FOR:format(ns.Money(now.total)) or select(2, B.Next(o)) and L.HOUR_MORE or L.BUY
    end
    return h
end
function B.A(v) B.Press(v and v.row) end
function B.X()
    if B.now and B.now.phase ~= "ready" then return end
    drop()
    B.hours, B.note = B.hours == 2 and 4 or B.hours == 4 and 1 or 2, nil
    ns.Refresh()
end
function B.Y()
    if B.scan or B.now and B.now.phase ~= "ready" then return end
    drop()
    B.Ask()
end
