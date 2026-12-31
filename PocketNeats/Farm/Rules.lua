-- From Gulli Farm Tracker 1.20.3+loot-fix-of-1.21.2 by tools/neats/build_farm.py. Do not edit by hand.
local ns = select(2, ...).PN.Farm
local S = { UnitFullName = ns.Game.FullName }
ns.Skin = S
local addon = "PocketNeats"
local sets, bagFns, bagFrame, snap = {}, {}, nil, nil

local function priceNum(v) return type(v) == "number" and v > 0 and v or nil end
local function auctionatorApi() return Auctionator and Auctionator.API and Auctionator.API.v1 end
S.PRICE_SOURCES = {
    -- Gulli's own scans of this realm's auction house (Vendor Flip keeps them), once it has any
    { name = "Gulli Auction", on = function() return GulliAuction and GulliAuction.Price and GulliAuction.Ready and GulliAuction.Ready() end,
      price = function(id) return GulliAuction.Price(id) end },
    { name = "Auctionator", on = auctionatorApi, price = function(id, caller)
        local api = auctionatorApi()
        if not api.GetAuctionPriceByItemID then return nil end
        local price = api.GetAuctionPriceByItemID(caller, id)
        local age = api.GetAuctionAgeByItemID and api.GetAuctionAgeByItemID(caller, id)
        return price, age
    end },
    { name = "auxForever", on = function() return AuxForeverAPI and AuxForeverAPI.GetLatestPrice end, price = function(id)
        if AuxForeverAPI.IsReady and not AuxForeverAPI.IsReady() then return nil end
        return AuxForeverAPI.GetLatestPrice(id)
    end },
    -- Naowh Forever ships every auction house's prices and adds the player's own scans; its
    -- second value is when the price was seen (time())
    { name = "Naowh Forever", on = function() return NaowhForever and NaowhForever.AuctionPrice end, price = function(id)
        local price, at = NaowhForever.AuctionPrice(id)
        at = priceNum(at)
        return price, at and time and math.max(0, (time() - at) / 86400) or 0
    end },
    { name = "TradeSkillMaster", on = function() return TSM_API and TSM_API.GetCustomPriceValue end, price = function(id)
        return TSM_API.GetCustomPriceValue("DBMinBuyout", "i:" .. id), 0
    end },
    { name = "Hammerprice", on = function() return Hammerprice and Hammerprice.GetPrice end, price = function(id)
        return Hammerprice.GetPrice(id), 0
    end },
}
-- The auction price of one item (copper) and its age in days: the first source with a price
-- at most `fresh` days old (3 by default), else the first with any price; nil when no loaded
-- addon knows the item. A source that fails is skipped.
function S.AuctionPrice(id, fresh)
    if not id then return nil end
    local first, firstAge
    for _, src in ipairs(S.PRICE_SOURCES) do
        if src.on() then
            local ok, price, age = pcall(src.price, id, addon)
            price = ok and priceNum(price)
            if price then
                age = type(age) == "number" and age >= 0 and age or 0
                if age <= (fresh or 3) then return price, age end
                if not first then first, firstAge = price, age end
            end
        end
    end
    return first, firstAge
end
-- The names of the loaded price addons, in order.
function S.PriceAddons()
    local out = {}
    for _, src in ipairs(S.PRICE_SOURCES) do if src.on() then out[#out + 1] = src.name end end
    return out
end
function S.HasPrices() return #S.PriceAddons() > 0 end

S.DE_GREEN = {
    { 5, 15, 10940, 1, 2, 10938, 1, 2, nil, { 0.80, 0.20, 0 }, { 0.20, 0.80, 0 } },
    { 16, 20, 10940, 2, 3, 10939, 1, 2, 10978, A75, W75 },
    { 21, 25, 10940, 4, 6, 10998, 1, 2, 10978, { 0.75, 0.15, 0.10 }, { 0.15, 0.75, 0.10 }, 10939 },
    { 26, 30, 11083, 1, 2, 11082, 1, 2, 11084, A75, W75, 10939 },
    { 31, 35, 11083, 2, 5, 11134, 1, 2, 11138, A75, W75 },
    { 36, 40, 11137, 1, 2, 11135, 1, 2, 11139, A75, W75 },
    { 41, 45, 11137, 2, 5, 11174, 1, 2, 11177, A75, W75 },
    { 46, 50, 11176, 1, 2, 11175, 1, 2, 11178, A75, W75 },
    { 51, 55, 11176, 2, 5, 16202, 1, 2, 14343, A75, { 0.22, 0.75, 0.03 } },
    { 56, 60, 16204, 1, 2, 16203, 1, 2, 14344, A56, W56 },
    { 61, 999, 16204, 2, 5, 16203, 2, 3, 14344, A56, W56 },
}
-- Blue: { from, to, shard }; `true` gives what a green of that level does (WoW Forever's own band).
S.DE_BLUE = { { 5, 20, true }, { 21, 25, 10978 }, { 26, 30, 11084 }, { 31, 35, 11138 }, { 36, 40, 11139 },
              { 41, 45, 11177 }, { 46, 50, 11178 }, { 51, 55, 14343 }, { 56, 999, 14344 } }
S.NEXUS = 20725
S.DE_NATURE = 274030 -- Malleable Essence of Nature
S.DE_NATURE_CHANCE = 0.95
-- Purple: { from, to, material, min, max, chance, else this material, min, max }.
S.DE_EPIC = {
    { 40, 45, 11177, 2, 4 }, { 46, 50, 11178, 2, 4 }, { 51, 55, 14343, 2, 4 },
    { 56, 60, S.NEXUS, 1, 1, 0.80, 14344, 2, 4 }, { 61, 999, S.NEXUS, 1, 2, 0.75, 14344, 2, 4 },
}
-- With the Arcane Salvager's buff a green's dust and essence come as one more at most, so half a
-- unit more on average (DustFlip counted 1,772 disenchants); shards stay.
S.DE_SALVAGER_AURA = 1283701
S.DE_SALVAGER_BONUS = 0.5
-- Three lesser essences make a greater one and back: only to fill in a missing price.
S.DE_ESSENCE_PAIR = {}
for _, p in ipairs({ { 10938, 10939 }, { 10998, 11082 }, { 11134, 11135 }, { 11174, 11175 }, { 16202, 16203 } }) do
    S.DE_ESSENCE_PAIR[p[1]] = { p[2], 1 / 3 }
    S.DE_ESSENCE_PAIR[p[2]] = { p[1], 3 }
end
-- Every material of the table, lowest first: what a price scan for disenchanting reads.
S.DE_MATERIALS = { 10940, 10938, 10939, 10978, 10998, 11083, 11082, 11084, 11134, 11138, 11137, 11135, 11139,
                   11174, 11177, 11176, 11175, 11178, 16202, 14343, 16204, 16203, 14344, S.NEXUS, S.DE_NATURE }
S.DE_MIN_LEVEL = 5
local DE_GEAR = { [2] = true, [4] = true }
local DE_NO_LOC = { INVTYPE_BODY = true, INVTYPE_TABARD = true }

-- <disenchant lists> written by tools/disenchant/build_data.py, never by hand
-- 2524 items the client never disenchants, 212 that also give the essence of nature.
local DE_BLOCKED =
    "4614,5387,11287-11290,12185,12584,13209,15200,16315,16335-16337,16341-16342,16345,16367,16369-16370," ..
    "16391-16407,16409-16580,17562-17625,17690-17691,17900-17909,18348,18427-18430,18432,18434-18438," ..
    "18440-18445,18447-18449,18452-18457,18461,18713,18715,18747,18825-18828,18830-18831,18833-18838,18840," ..
    "18843-18860,18862-18869,18871,18873-18874,18876-18877,19083-19104,19308-19312,19315,19321,19323-19325," ..
    "19510-19621,19812,19822-19836,19838-19849,19972,20033-20034,20041-20061,20068-20073,20088-20129,20145," ..
    "20150-20212,20214,20220,20241,20283,20406-20408,20425-20431,20434,20437-20444,20487-20488,21115-21120," ..
    "21189-21190,21196-21210,21326,21392-21418,21563,21565-21568,22651,22672-22673,22676,22740-22745," ..
    "22747-22750,22752-22753,22843,22852,22855-22860,22862-22865,22867-22870,22872-22887,23206-23207," ..
    "23243-23244,23251-23264,23272-23319,23451-23456,23464-23469,23558,23570,44803,49715,205420," ..
    "206381-206382,206386-206388,206954,208196,208414,208484,208689,208849,208851,209420,209611-209626," ..
    "210195,210534,210696,211472,211500,211856-211857,212580-212590,213087-213088,215371,216495-216513," ..
    "216516-216522,216607,216615,216620-216623,216698-216707,216884,216938-216939,216941,217287," ..
    "219022-219024,219135-219137,219223,219326,219343,219345,220173,220536,220621,220649,220794-220801," ..
    "220803-220804,220806-220909,220915,221193,221344,221369,221374,221376-221417,221419-221427," ..
    "221429-221432,221434-221443,221446-221448,221450-221460,221462-221469,223073-223078,223164,223167," ..
    "223169,223172,223186,223192-223197,224004-224006,224281-224282,225838,225893,227042-227207,227444," ..
    "227915,227923,228172,228184,228332,228334,228410,228432,228498,228679,230002,231316-231343," ..
    "231346-231353,231530-231541,231543-231549,231551-231555,231557-231558,231560-231624,231626-231628," ..
    "231630-231635,231639-231641,231643,231645-231706,233417-233443,233627-233628,233724-233728," ..
    "233741-233790,234016-234035,234198-234202,234436-234440,234463,234542-234543,234545-234571,234574," ..
    "234576,234578-234590,234614,234761,234819,234964-234968,235005-235013,235044,235473-235474," ..
    "235476-235481,236351-236352,237278-237283,237285-237289,237814-237815,237817-237826,242314-242317," ..
    "249144,249232,249234,249237,249385,266151-266152,268484,268873,270084,271720,271903-271906," ..
    "271908-271911,271913-271920,271940-271941,271945-271946,271955,272059-272062,272064-272075," ..
    "272095-272098,272105,272451-272459,272461-272465,272467-272481,272483-272490,272492,272494-272545," ..
    "272548-272582,272589,272591-272604,272606,272608-272609,272611,272614,272617,272619,272625-272627," ..
    "272630,272634,272636-272637,272640-272643,272647-272650,272656-272657,272663,272669-272671," ..
    "272677-272678,272680-272686,272693,272698-272713,272715-272797,272800-272825,272828,272830," ..
    "272834-272835,272838-272859,273324-273325,273327-273334,273336-273353,273355-273375,273377-273436," ..
    "273443-273445,273447-273450,274021-274024,274027,274176-274190,274192-274215,274217-274241," ..
    "274244-274259,274417-274420,274444-274445,274740-274761,274968-274969,275229,275238-275244,275437," ..
    "275968-275977,275979-275984,276199-276204,276274,278157-278158,278468-278469,281685-281725," ..
    "281727-281733,285352-285353,287620-287628,287648,289303,"
local DE_NATURE =
    "278202-278222,278226-278227,278229,278236-278240,278247-278248,278250-278251,278253-278260," ..
    "278263-278264,278266-278275,278277-278278,278280,278294-278307,278309-278315,278317-278322," ..
    "278389-278390,278394,278405,278407,278409-278410,278412-278414,278416-278422,278424-278427,278429," ..
    "278443,278445,278447,278449-278450,278453-278454,278456-278457,278464,278473-278475,278480-278481," ..
    "278496-278497,278501,278503,278505,278508-278511,278513-278514,278519-278520,278524,278526," ..
    "278537-278539,278541-278542,278544,278546-278547,278555,278607,278611,278614-278616,278656-278664," ..
    "278666-278669,278914,278918-278921,278927-278936,278938-278939,278942,278947,278958-278963," ..
    "278991-278992,279482,279484-279489,279493-279497,279511-279519,280207,291869,"
-- </disenchant lists>

-- The lists as sets, built at first use and shared by every copy of the skin.
local function deSet(key, text)
    local set = sets[key]
    if type(set) == "table" then return set end
    set = {}
    for a, b in text:gmatch("(%d+)%-?(%d*),") do
        a = tonumber(a)
        for id = a, tonumber(b) or a do set[id] = true end
    end
    sets[key] = set
    return set
end
function S.DisenchantBlocked(id) return id ~= nil and deSet("deBlocked1", DE_BLOCKED)[id] == true end
function S.DisenchantNature(id) return id ~= nil and deSet("deNature1", DE_NATURE)[id] == true end

local function deTier(list, ilvl)
    for _, t in ipairs(list) do if ilvl >= t[1] and ilvl <= t[2] then return t end end
end

-- Whether the game disenchants such an item at all: green to purple weapons and armour of an
-- item level the client has a band for, never a fishing pole, a cosmetic, a shirt or a tabard, and
-- never an item the client flags (`id`), or one the game refused before (`learned`, a set of ids
-- a module keeps). `sub` (item subclass) and `loc` (equip location) may be nil.
function S.CanDisenchant(quality, ilvl, class, id, sub, loc, learned)
    if not (DE_GEAR[class] and ilvl and quality) then return false end
    if quality < 2 or quality > 4 then return false end
    if ilvl < (quality == 4 and S.DE_EPIC[1][1] or S.DE_MIN_LEVEL) then return false end
    if class == 2 and sub == 20 then return false end
    if class == 4 and sub == 5 then return false end
    if loc and DE_NO_LOC[loc] then return false end
    if id and (S.DisenchantBlocked(id) or (type(learned) == "table" and learned[id])) then return false end
    return true
end

local function greenMats(t, class, bonus)
    local sh = class == 2 and t[11] or t[10]
    local ess = class == 2 and t[12] or t[6]
    local out = { { t[3], sh[1] * ((t[4] + t[5]) / 2 + bonus), sh[1] },
                  { ess, sh[2] * ((t[7] + t[8]) / 2 + bonus), sh[2] }, need = 2 }
    if t[9] and sh[3] > 0 then out[3] = { t[9], sh[3], sh[3] } end
    return out
end

-- The materials one disenchant gives on average: { { item id, count, chance }, ..., need = n }
-- (the first `need` must have a price to judge it; a green's shard need not), nil for what the
-- game does not disenchant. `class` 2 is a weapon. `opts` (optional): `id` the item (the lists),
-- `sub`, `loc`, `learned` as in S.CanDisenchant, `salvager` true with the Arcane Salvager's buff.
function S.DisenchantMats(quality, ilvl, class, opts)
    opts = type(opts) == "table" and opts or nil
    local id = opts and opts.id
    if not S.CanDisenchant(quality, ilvl, class, id, opts and opts.sub, opts and opts.loc, opts and opts.learned) then
        return nil
    end
    local bonus = opts and opts.salvager and S.DE_SALVAGER_BONUS or 0
    local out
    if quality == 2 then
        out = greenMats(deTier(S.DE_GREEN, ilvl), class, bonus)
    elseif quality == 3 then
        local t = deTier(S.DE_BLUE, ilvl)
        if t[3] == true then
            out = greenMats(deTier(S.DE_GREEN, ilvl), class, bonus)
        else
            out = { { t[3], 1, 1 }, need = 1 }
        end
    else
        local t = deTier(S.DE_EPIC, ilvl)
        local chance = t[6] or 1
        out = { { t[3], chance * (t[4] + t[5]) / 2, chance }, need = 1 }
        if t[7] then out[2] = { t[7], (1 - chance) * (t[8] + t[9]) / 2, 1 - chance } end
    end
    if id and S.DisenchantNature(id) then out[#out + 1] = { S.DE_NATURE, S.DE_NATURE_CHANCE, S.DE_NATURE_CHANCE } end
    return out
end

-- The price of one material: priceOf(id), else its essence pair's price times or by three.
function S.DisenchantPrice(id, priceOf)
    local p = priceOf(id)
    if p and p > 0 then return p end
    local pair = S.DE_ESSENCE_PAIR[id]
    local other = pair and priceOf(pair[1])
    if other and other > 0 then return other * pair[2], true end
    return nil
end

-- What one disenchant brings, in copper: each material at priceOf(id), times `keep` (what is left
-- after the auction's cut, 1 by default). nil when it cannot be disenchanted or a material it
-- needs has no price; a green's shard without a price counts nothing. `opts` as S.DisenchantMats.
-- The second value is the materials it counted.
function S.DisenchantWorth(quality, ilvl, class, priceOf, keep, opts)
    local mats = S.DisenchantMats(quality, ilvl, class, opts)
    if not mats then return nil end
    local sum = 0
    for k, m in ipairs(mats) do
        local p = S.DisenchantPrice(m[1], priceOf)
        if not p and k <= mats.need then return nil end
        sum = sum + m[2] * (p or 0)
    end
    if sum <= 0 then return nil end
    return sum * (keep or 1), mats
end

-- Whether the player stands in the Arcane Salvager's buff (Boosted Disenchanting).
function S.DisenchantBoosted()
    local A = C_UnitAuras
    if not (A and A.GetPlayerAuraBySpellID) then return false end
    local ok, aura = pcall(A.GetPlayerAuraBySpellID, S.DE_SALVAGER_AURA)
    return ok and aura ~= nil and true or false
end

S.RELOG_KEEP = 900

function S.NewSession(isLogin, isReload, seen, now)
    if not isLogin or isReload then return false end
    seen = tonumber(seen)
    return not seen or (now or time()) - seen > S.RELOG_KEEP
end

local function plainText(v)
    return type(v) == "string" and v ~= "" and not (issecretvalue and issecretvalue(v))
end
function S.FullName()
    local full = S.UnitFullName("player")
    if full and full ~= (UnitName("player")) then return full end
end
function S.Char(saved)
    local first = UnitName and UnitName("player")
    if not plainText(first) then first = nil end
    local full = S.FullName() or first
    local realm = GetRealmName and GetRealmName()
    if plainText(realm) then
        if type(saved) == "table" then saved.realm = realm end
    else
        realm = type(saved) == "table" and plainText(saved.realm) and saved.realm or nil
    end
    local guid = UnitGUID and UnitGUID("player")
    if not plainText(guid) then guid = nil end
    local class
    if UnitClass then class = select(2, UnitClass("player")) end
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    return {
        id = guid, name = first, full = full, realm = realm,
        key = guid or (full and full .. "-" .. (realm or "")) or nil,
        class = type(class) == "string" and class or nil,
        faction = plainText(faction) and faction or nil,
    }
end

local function copyDeep(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = copyDeep(x) end
    return t
end
local function badNumber(v)
    return type(v) == "number" and (v ~= v or v == math.huge or v == -math.huge)
end
function S.FillDefaults(db, defaults)
    if type(db) ~= "table" or type(defaults) ~= "table" then return db end
    for k, v in pairs(defaults) do
        local have = db[k]
        local bad = have == nil or badNumber(have)
        if not bad and v ~= false then
            if type(v) == "table" then bad = type(have) ~= "table"
            elseif type(v) == "boolean" then bad = type(have) == "table" or type(have) == "function"
            else bad = type(have) ~= type(v) and type(have) ~= "boolean" end
        end
        if bad then db[k] = copyDeep(v) end
    end
    return db
end

function S.LastBag() return NUM_TOTAL_EQUIPPED_BAG_SLOTS or ((NUM_BAG_SLOTS or 4) + 1) end

local function readBags()
    local CC = C_Container or {}
    local numSlots = CC.GetContainerNumSlots or GetContainerNumSlots
    local freeSlots = CC.GetContainerNumFreeSlots or GetContainerNumFreeSlots
    local count, free, slots = {}, {}, {}
    for bag = 0, S.LastBag() do
        for slot = 1, numSlots and numSlots(bag) or 0 do
            local id, n, link, quality
            if CC.GetContainerItemInfo then
                local info = CC.GetContainerItemInfo(bag, slot)
                if info then id, n, link, quality = info.itemID, info.stackCount, info.hyperlink, info.quality end
            elseif GetContainerItemInfo then
                local _, c, _, q, _, _, l, _, _, i = GetContainerItemInfo(bag, slot)
                id, n, link, quality = i, c, l, q
            end
            if id then
                n = n or 1
                count[id] = (count[id] or 0) + n
                slots[#slots + 1] = { bag = bag, slot = slot, id = id, count = n, link = link, quality = quality }
            end
        end
        if freeSlots then
            local f, family = freeSlots(bag)
            if f then family = family or 0; free[family] = (free[family] or 0) + f end
        end
    end
    return { count = count, free = free, slots = slots }
end

-- one reading of the bags, thrown away by every bag event
local function listen()
    if bagFrame then return end
    bagFrame = CreateFrame("Frame")
    for _, e in ipairs({ "BAG_UPDATE", "BAG_UPDATE_DELAYED", "BAG_CONTAINER_UPDATE", "PLAYER_ENTERING_WORLD" }) do
        pcall(bagFrame.RegisterEvent, bagFrame, e)
    end
    bagFrame:SetScript("OnEvent", function(_, event)
        snap = nil
        if event == "BAG_UPDATE_DELAYED" then for _, fn in pairs(bagFns) do fn() end end
    end)
end
function S.Bags(fresh)
    listen()
    if fresh or not snap then snap = readBags() end
    return snap
end
function S.BagCount(id) return S.Bags().count[id] or 0 end
function S.BagFree() return S.Bags().free[0] or 0 end
function S.OnBags(key, fn) listen() bagFns[key] = fn end
