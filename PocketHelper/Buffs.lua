local _, ns = ...
-- Consumables worth buying while levelling: what this character may use now, what each gives the
-- spec, what it costs here, and the purchase (a press asks the price, the next one pays).

local floor, max, min, ceil = math.floor, math.max, math.min, math.ceil
local B = { hours = 2, way = {} }
ns.Buffs = B

local STAT = { STRENGTH = "str", AGILITY = "agi", INTELLECT = "int", SPIRIT = "spi", STAMINA = "sta", ATTACK_POWER = "ap", MP5 = "mp5", ARMOR = "armor" }
local WORD = { STRENGTH = "сила", AGILITY = "ловкость", INTELLECT = "интеллект", SPIRIT = "дух", STAMINA = "выносливость", ATTACK_POWER = "сила атаки",
    MP5 = "мана за 5 сек.", HP5 = "здоровье за 5 сек.", ARMOR = "броня", HEALTH = "здоровье", SPELL_DAMAGE = "сила заклинаний", HEALING = "исцеление",
    WEAPON_DAMAGE = "урон оружия", CRIT = "крит", HIT = "меткость", FIRE_DAMAGE = "урон от огня", FROST_DAMAGE = "урон от льда",
    SHADOW_DAMAGE = "урон от тьмы", HOLY_DAMAGE = "урон от света", NATURE_DAMAGE = "урон от природы" }
local SCHOOL = { HOLY_DAMAGE = 2, FIRE_DAMAGE = 3, NATURE_DAMAGE = 4, FROST_DAMAGE = 5, SHADOW_DAMAGE = 6 }
local MANA = { PRIEST = 1, PALADIN = 1, HUNTER = 1, SHAMAN = 1, WARLOCK = 1, DRUID = 1, MAGE = 1 }
local EDGED, BLUNT = { [0] = 1, [1] = 1, [6] = 1, [7] = 1, [8] = 1, [13] = 1, [15] = 1 }, { [4] = 1, [5] = 1, [10] = 1, [13] = 1 }
local KINDS = { "health", "mana", "elixir", "food", "weapon", "bandage" }
local TITLE = { elixir = "Эликсир или свиток", food = "Еда", weapon = "На оружие", health = "Лечебное зелье", mana = "Зелье маны", bandage = "Бинты" }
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
        if ns.Throttled() then return say("Аукцион занят, нажми ещё раз") end
        if now.total > GetMoney() then drop() return say("Не хватает денег") end
        now.phase, ns.sending = "buying", now
        if now.commodity then C_AuctionHouse.ConfirmCommoditiesPurchase(o.id, now.n)
        else C_AuctionHouse.PlaceBid(now.lot.id, now.lot.price) end
        waitFor(now, 10, "Аукцион не ответил. Проверь почту, прежде чем покупать снова")
        return ns.Refresh()
    end
    if now and now.phase ~= "ready" or ns.sending or B.scan then return end
    if now then drop() end
    local n = B.Next(o)
    local sum, got = B.Total(o.lots, n)
    if got == 0 then return say("Этого больше нет в продаже") end
    if sum > GetMoney() then return say("Не хватает " .. ns.Money(sum - GetMoney())) end
    if ns.Throttled() then return say("Аукцион занят, нажми ещё раз") end
    local lot
    for _, l in ipairs(o.lots) do if not l.own then lot = l break end end
    now = { o = o, n = got, commodity = not lot.id, lot = lot }
    B.now = now
    if now.commodity then
        now.phase, ns.sending = "quote", now
        C_AuctionHouse.StartCommoditiesPurchase(o.id, got)
        waitFor(now, 8, "Аукцион не ответил, нажми ещё раз")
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
    if B.now and B.now.phase == "quote" then drop() say("Столько уже нет, обнови цены") end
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
    say("Куплено: " .. o.info.name .. " x" .. now.n .. ". Забери из почты")
end
local function failed()
    if B.now and B.now.phase == "buying" then drop() say("Аукцион отказал: лот ушёл или цена другая") end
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
    if r then return (o.kind == "mana" and "+%d маны" or "+%d здоровья"):format(r) end
    local keys = {}
    for k in pairs(o.d[3]) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do
        local n, w = o.d[3][k], WORD[k] or k
        out[#out + 1] = w .. (n > 0 and " +" or " ") .. n .. ((k == "CRIT" or k == "HIT") and "%" or "")
    end
    return table.concat(out, ", ")
end
local function span(sec) return sec >= 3600 and floor(sec / 3600) .. " ч" or floor(sec / 60) .. " мин" end
B.title = "Расходники"
B.empty = "Нажми «Узнать цены»: покажу, какие зелья, эликсиры и еда\nподходят твоему классу и уровню."
function B.List()
    local out, gold = {}, GetMoney()
    for _, g in ipairs(B.groups or {}) do
        local picks = choose(g)
        -- Potions are looked for by name: say it when there are none.
        if not picks[1] and not B.scan and (g.kind == "health" or g.kind == "mana") then
            local best = g[1].info
            out[#out + 1] = { name = "none" .. g.kind, icon = best and best.icon, title = TITLE[g.kind], right = "нет в продаже", dim = true,
                detail = "Для твоего уровня на аукционе сейчас ничего нет." }
        end
        for n, o in ipairs(picks) do
            local have, need, more = B.Have(o), B.Next(o)
            local sum, got = B.Total(o.lots, need)
            local now = B.now and B.now.o == o and B.now
            local v = { name = "b" .. o.id, row = o, icon = o.info.icon, quality = o.info.quality, title = o.info.name, count = min(need, got) }
            v.text = gives(o)
            local cheap = not more and sum <= gold * WORTH
            if cheap then v.text = "|cff40d060дёшево|r  " .. v.text end
            if more then v.text = ("|cff40d060есть на %g ч|r  "):format(floor(have / perHour(o) * 2) / 2) .. v.text end
            if now and now.phase == "quote" then v.right = "узнаю цену…"
            elseif now and now.phase == "buying" then v.right = "покупаю…"
            else v.right, v.dim = (more and "ещё час: " or "") .. ns.Money(now and now.total or sum), more and not now or sum > gold end
            v.detail = ("|cff9a9a9a%s.|r %s%s%s\n%s%s"):format(TITLE[o.kind],
                gives(o), o.d.dur and ", действует " .. span(o.d.dur) or "",
                n == 2 and ". Дешевле, чем " .. picks[1].info.name .. (o.kind == "elixir" and ", вместе не складываются" or "") or "",
                have > 0 and ("Уже есть: %d. "):format(have) or "",
                cheap and "|cff40d060Советую взять: дёшево для твоего кошелька.|r" or got < need and "На аукционе только " .. got .. "." or
                    "По " .. ns.Money(sum / max(1, got)) .. " за штуку." .. (more and " Нажми, чтобы докупить ещё на час." or ""))
            out[#out + 1] = v
        end
    end
    return out
end
function B.Progress() if B.scan then return 1 - B.scan.left / max(1, B.scan.all) end end
function B.Status()
    if B.note and B.note ~= "" then return B.note end
    if B.scan then return "Узнаю цены…" end
    local spec = ns.Spec()
    return ("Золото: %s, запас на %d ч%s"):format(ns.Money(GetMoney()), B.hours, spec and ", для: " .. spec.name or "")
end
function B.Hints(v)
    local o, h = v and v.row, { x = "Запас: " .. B.hours .. " ч", y = B.groups and "Обновить цены" or "Узнать цены" }
    if o then
        local now = B.now and B.now.o == o and B.now.phase == "ready" and B.now
        h.a = now and "Купить за " .. ns.Money(now.total) or select(2, B.Next(o)) and "Ещё на час" or "Купить"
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
