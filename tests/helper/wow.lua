-- A fake WoW Forever client: bags, worn gear, a vendor that drops sales, an auction house.
local W = { frames = {}, now = 1000, timers = {}, log = {}, items = {}, bags = {}, worn = {}, money = 500000, level = 30, class = "WARRIOR",
    combat = false, blocked = {}, listings = {}, quests = {}, press = false, nextId = 100, mail = {}, printed = {} }
local function noop() end
if not Preview then
    local function region()
        local o = { shown = true, scripts = {}, w = 100, h = 20 }
        return setmetatable(o, { __index = function(t, k) if not tostring(k):find("^[A-Z]") then return nil end
            return function(self, a) return nil end
        end })
    end
    local M = {}
    function CreateFrame(kind, name, parent)
        local f = region()
        f.Show = function(s) if not s.shown then s.shown = true if s.scripts.OnShow then s.scripts.OnShow(s) end end end
        f.Hide = function(s) if s.shown then s.shown = false if s.scripts.OnHide then s.scripts.OnHide(s) end end end
        f.SetShown = function(s, v) if v then s:Show() else s:Hide() end end
        f.IsShown = function(s) return s.shown end
        f.SetScript = function(s, k, fn) s.scripts[k] = fn end
        f.RegisterEvent = function(s, e) s.events = s.events or {} s.events[e] = true end
        f.GetScale, f.GetLeft, f.GetBottom = function() return 1 end, function() return 10 end, function() return 10 end
        f.GetWidth, f.GetHeight = function() return 1024 end, function() return 768 end
        f.SetAttribute = function(s, k, v) assert(not W.combat) s.attrs = s.attrs or {} s.attrs[k] = v end
        f.SetPropagateKeyboardInput = function(s, v) if W.combat then table.insert(W.blocked, "propagate") end s.prop = v end
        local function sub() local r = region() r.SetText = function(s, t) s.text = t end r.SetShown = function(s, v) s.shown = v end return r end
        f.CreateTexture, f.CreateFontString = sub, sub
        W.frames[#W.frames + 1] = f
        if name then _G[name] = f end
        return f
    end
    UIParent = CreateFrame("Frame")
end
function W.Fire(event, ...)
    for _, f in ipairs(W.frames) do
        local ev = rawget(f, "events") or rawget(f, "_events")
        local fn = f.scripts and f.scripts.OnEvent or (f.GetScript and f:GetScript("OnEvent"))
        if ev and ev[event] and fn then fn(f, event, ...) end
    end
end
function W.Run(seconds, stepTo)
    local stop = W.now + seconds
    while true do
        local best
        for i, t in ipairs(W.timers) do if t.at <= stop and (not best or t.at < W.timers[best].at) then best = i end end
        if not best then break end
        local t = table.remove(W.timers, best)
        W.now = math.max(W.now, t.at)
        t.fn()
    end
    W.now = stop
end
C_Timer = { After = function(s, fn) W.timers[#W.timers + 1] = { at = W.now + s + .001, fn = fn } end }
GetTime = function() return W.now end
time = function() return 1766500000 + math.floor(W.now) end
print = function(t) W.printed[#W.printed + 1] = t end
issecretvalue = function() return false end
InCombatLockdown = function() return W.combat end
UnitLevel = function() return W.level end
UnitClass = function() return W.class, W.class, 1 end
UnitIsDeadOrGhost = function() return false end
UnitCastingInfo, UnitChannelInfo, CursorHasItem = noop, noop, function() return false end
GetMoney = function() return W.money end
GetBindingText = function(k) return k end
NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5
ITEM_QUALITY_COLORS = { [0] = { r = .62, g = .62, b = .62 }, { r = 1, g = 1, b = 1 }, { r = .12, g = 1, b = 0 }, { r = 0, g = .44, b = .87 }, { r = .64, g = .21, b = .93 } }
Enum = { AuctionHouseFilter = { UncommonQuality = 6, RareQuality = 7, EpicQuality = 8 } }
Enum.PlayerInteractionType = { Merchant = 5, Auctioneer = 21 }
C_PlayerInteractionManager = { IsInteractingWithNpcOfType = function() return W.merchant or false end }
SlashCmdList = {}
C_SpellBook = { IsSpellKnown = function() return W.dual or false end }
C_PlayerInfo = { CanUseItem = function() return true end }
C_SpecializationInfo = { GetSpecialization = noop, GetSpecializationInfo = function(t) return nil, nil, nil, nil, nil, nil, W.tab == t and 10 or 0 end }
C_QuestLog = { GetNumQuestLogEntries = function() return #W.quests end, GetInfo = function(i) return { questID = i } end,
    GetQuestObjectives = function(i) return { { text = W.quests[i] } } end }

-- W.Item{ id, name, quality, ilvl, level, loc, sell, class, sub, bind, stats }
function W.Item(t) t.quality = t.quality or 1 W.items[t.id] = t return t end
local function idOf(link) return tonumber(tostring(link):match("item:(%d+)")) or tonumber(link) end
local function linkOf(id, x) return ("|cff1eff00|Hitem:%d::::::%s|h[%s]|h|r"):format(id, x or "", W.items[id].name) end
W.Link = linkOf
C_Item = {
    GetItemInfoInstant = function(l) local id = idOf(l) local t = W.items[id] if not t then return nil end return id, "", "", t.loc or "", t.icon, t.class or 15, t.sub or 0 end,
    GetItemInfo = function(l)
        local t = W.items[idOf(l)]
        if not t or t.unloaded then return nil end
        return t.name, linkOf(t.id), t.quality, t.ilvl or 20, t.level or 1, "", "", t.stack or 1, t.loc or "", t.icon or "Interface\\Icons\\INV_Misc_QuestionMark", t.sell or 0, t.class or 15, t.sub or 0, t.bind or 0
    end,
    RequestLoadItemDataByID = function(id) C_Timer.After(.3, function() if W.items[id] then W.items[id].unloaded = nil end W.Fire("GET_ITEM_INFO_RECEIVED", id, true) end) end,
    GetItemStats = function(l) return W.items[idOf(l)].stats or {} end,
    GetItemSpell = function(l) return W.items[idOf(l)].use end,
    EquipItemByName = function(l, slot)
        if W.combat then table.insert(W.blocked, "equip") return end
        for b, bag in pairs(W.bags) do for s, i in pairs(bag) do if i.link == l then
            local t = W.items[i.id]
            local function wear()
                local old = W.worn[slot]
                W.worn[slot], bag[s] = { id = i.id, link = i.link }, old and { id = old.id, link = old.link, count = 1, bound = true } or nil
                if t.loc == "INVTYPE_2HWEAPON" and W.worn[17] then W.Put(W.worn[17].id, 1, true) W.worn[17] = nil end
                W.log[#W.log + 1] = "equip " .. i.id .. "@" .. slot
                W.Fire("PLAYER_EQUIPMENT_CHANGED", slot) W.Fire("BAG_UPDATE_DELAYED")
            end
            if t.bind == 2 and not i.bound then W.pending = wear W.Fire("EQUIP_BIND_CONFIRM", slot) else C_Timer.After(.1, wear) end
            return
        end end end
    end,
}
EquipPendingItem = function() if W.pending then local f = W.pending W.pending = nil C_Timer.After(.1, f) end end
GetInventoryItemLink = function(_, slot) return W.worn[slot] and W.worn[slot].link end
for b = 0, 5 do W.bags[b] = {} end
function W.Put(id, n, bound, extra)
    for b = 0, 5 do for s = 1, 16 do if not W.bags[b][s] then
        W.bags[b][s] = { id = id, link = linkOf(id, extra), count = n or 1, bound = bound or false }
        return b, s
    end end end
end
function W.Count(id) local n = 0 for _, bag in pairs(W.bags) do for _, i in pairs(bag) do if i.id == id then n = n + i.count end end end return n end
C_Container = {
    GetContainerNumSlots = function(b) return b >= 0 and b <= 5 and 16 or 0 end,
    GetContainerItemInfo = function(b, s) local i = W.bags[b] and W.bags[b][s]
        return i and { itemID = i.id, stackCount = i.count, isBound = i.bound, isLocked = i.locked, iconFileID = W.items[i.id].icon, hyperlink = i.link, hasNoValue = (W.items[i.id].sell or 0) == 0 } end,
    GetContainerItemQuestInfo = function(b, s) local i = W.bags[b][s] return { isQuestItem = i and W.items[i.id].class == 12 } end,
    UseContainerItem = function(b, s)
        assert(W.merchant, "used an item away from a vendor")
        assert(not W.combat)
        local i = W.bags[b][s]
        W.sent = (W.sent or 0) + 1
        i.locked = true
        local drop = W.sent % 3 == 0 -- the server drops every third
        C_Timer.After(.3, function()
            i.locked = nil
            if drop then return end
            W.bags[b][s] = nil
            W.sold = W.sold or {} W.sold[#W.sold + 1] = i.id
            W.money = W.money + W.items[i.id].sell * i.count
            W.Fire("BAG_UPDATE_DELAYED")
        end)
    end,
}
---- Auction
ItemLocation = { CreateFromBagAndSlot = function(_, b, s) return { b = b, s = s } end }
local function at(l) return W.bags[l.b][l.s] end
local function hw(what) if not W.press then error(what .. " without a press", 3) end W.press = false end
local function key(id) return { itemID = id, itemLevel = W.items[id].class == 7 and 0 or W.items[id].ilvl or 0, itemSuffix = 0, battlePetSpeciesID = 0 } end
local results, itemResults = {}, {}
local function mat(id) if not W.items[id] then return true end return W.items[id].class == 7 or W.items[id].class == 0 and not W.items[id].single end
C_AuctionHouse = {
    IsThrottledMessageSystemReady = function() return W.now >= (W.busy or 0) end,
    SendSearchQuery = function(k)
        assert(W.now >= (W.busy or 0), "asked while throttled")
        W.busy = W.now + .4
        W.searches = (W.searches or 0) + 1
        C_Timer.After(.3, function()
            local l = {}
            for _, x in ipairs(W.listings) do if x.item == k.itemID then l[#l + 1] = x end end
            table.sort(l, function(a, b) return a.price < b.price end)
            if W.silent then return end
            if mat(k.itemID) then results[k.itemID] = l W.Fire("COMMODITY_SEARCH_RESULTS_UPDATED", k.itemID)
            else itemResults[k.itemID] = l W.Fire("ITEM_SEARCH_RESULTS_UPDATED", k) end
        end)
    end,
    GetNumCommoditySearchResults = function(id) return #(results[id] or {}) end,
    GetCommoditySearchResultInfo = function(id, i) local x = results[id][i] return { unitPrice = x.price, quantity = x.n, containsOwnerItem = x.own } end,
    GetNumItemSearchResults = function(k) return #(itemResults[k.itemID] or {}) end,
    GetItemSearchResultInfo = function(k, i) local x = itemResults[k.itemID][i] return { buyoutAmount = x.price, quantity = x.n, containsOwnerItem = x.own, auctionID = x.id, itemLink = linkOf(x.item) } end,
    SendBrowseQuery = function(q)
        assert(W.now >= (W.busy or 0), "browsed while throttled")
        W.busy = W.now + .4
        W.browse = {}
        W.lastQuery = q
        local seen = {}
        for _, x in ipairs(W.listings) do
            local t = W.items[x.item]
            local fit
            for _, f in ipairs(q.itemClassFilters) do
                if f.classID == t.class and (not f.subClassID or f.subClassID == t.sub) and (not f.inventoryType or f.inventoryType == t.inv) then fit = true end
            end
            if fit and (t.level or 1) <= q.maxLevel then
                local r = seen[x.item]
                if not r then r = { itemKey = key(x.item), minPrice = x.price, totalQuantity = 0 } seen[x.item] = r table.insert(W.browse, r) end
                r.minPrice, r.totalQuantity = math.min(r.minPrice, x.price), r.totalQuantity + x.n
            end
        end
        C_Timer.After(.3, function() W.Fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") end)
    end,
    HasFullBrowseResults = function() return true end,
    GetBrowseResults = function() return W.browse end,
    RequestMoreBrowseResults = noop,
    IsSellItemValid = function(l) return at(l) and not at(l).bound end,
    GetItemKeyFromItem = function(l) return key(at(l).id) end,
    GetItemCommodityStatus = function(l) return mat(at(l).id) and 2 or 1 end,
    GetAvailablePostCount = function(l) return W.Count(at(l).id) end,
    CalculateCommodityDeposit = function() return 100 end, CalculateItemDeposit = function() return 100 end,
    SupportsCopperValues = function() return false end,
    PostCommodity = function(l, dur, n, price)
        hw("PostCommodity")
        local id = at(l).id
        assert(price % 100 == 0 and price > 0 and dur >= 1 and dur <= 3 and n <= W.Count(id))
        if W.confirm then return true end
        W.TakePost(id, l, dur, n, price)
    end,
    PostItem = function(l, dur, n, bid, buyout)
        hw("PostItem") assert(bid == nil and buyout % 100 == 0)
        W.TakePost(at(l).id, l, dur, n, buyout)
    end,
    ConfirmPostCommodity = function(l, dur, n, price) hw("Confirm") W.TakePost(at(l).id, l, dur, n, price) end,
    ConfirmPostItem = function(l, dur, n, _, price) hw("Confirm") W.TakePost(at(l).id, l, dur, n, price) end,
    PlaceBid = function(id, price)
        hw("PlaceBid")
        C_Timer.After(.3, function()
            for i, x in ipairs(W.listings) do if x.id == id and x.price == price then
                -- one of it is bought; the rest of the same price stays under a new number
                x.n, x.id, W.nextId = x.n - 1, W.nextId + 1, W.nextId + 1 if x.n <= 0 then table.remove(W.listings, i) end
                W.money = W.money - price table.insert(W.mail, x.item)
                W.Fire("PLAYER_MONEY") W.Fire("AUCTION_HOUSE_PURCHASE_COMPLETED", id) return
            end end
            W.Fire("AUCTION_HOUSE_SHOW_ERROR", 1)
        end)
    end,
}
function W.TakePost(id, l, dur, n, price)
    W.posts = W.posts or {}
    C_Timer.After(.3, function()
        local left = n
        for _, bag in pairs(W.bags) do for s = 1, 16 do local i = bag[s]
            if i and i.id == id and left > 0 and (mat(id) or i == W.bags[l.b][l.s]) then
                local t = math.min(left, i.count) left, i.count = left - t, i.count - t
                if i.count == 0 then bag[s] = nil end
            end end end
        W.posts[#W.posts + 1] = { id = id, dur = dur, n = n, price = price }
        W.List(id, price, n, true)
        W.Fire("AUCTION_HOUSE_AUCTION_CREATED", W.nextId) W.Fire("BAG_UPDATE_DELAYED")
    end)
end
function W.List(id, price, n, own) W.nextId = W.nextId + 1 W.listings[#W.listings + 1] = { id = W.nextId, item = id, price = price, n = n or 1, own = own } return W.nextId end

---- Version 2.6: talking
strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
W.said = {}
C_ChatInfo = { InChatMessagingLockdown = function() return W.lockdown or false end, SendChatMessage = function(t, k, _, n)
    assert(#t <= 255 and not W.lockdown) if k == "SAY" or k == "YELL" or k == "CHANNEL" then table.insert(W.blocked, k) return end
    W.said[#W.said + 1] = k .. (n and " " .. n or "") .. ": " .. t end }
-- Opening the chat box from an addon kills the pad's buttons in the game: never.
ChatFrameUtil = { OpenChat = function() error("the chat box opened by an addon") end }
W.binds = {}
SetOverrideBindingClick = function(o, _, k, name) assert(not W.combat) W.binds[k] = { o, name } end
ClearOverrideBindings = function(o) assert(not W.combat) for k, b in pairs(W.binds) do if b[1] == o then W.binds[k] = nil end end end
GetChannelName = function(i) if W.trade then return 2, "2. Trade" end return 0 end
UnitIsPlayer, UnitIsUnit = function() return W.target ~= nil end, function() return false end
UnitFactionGroup = function() return "Horde" end
IsInGuild = function() return W.guild or false end
IsInRaid = function() return false end

---- Version 2.5: sharing by place
GetRealZoneText = function() return W.zone or "Zone" end
GetInstanceInfo = function() return W.instName, "party", 1, "", 5, 0, false, W.instMap end
C_Map = { GetAreaInfo = function(id) return "Area" .. id end, GetBestMapForUnit = function() return 7 end }
C_QuestLog.GetQuestsOnMap = function() return W.onMap or {} end
C_QuestLog.IsUnitOnQuest = function(u, id) return W.has and W.has[u .. id] or false end
C_QuestLog.IsPushableQuest = function(id) return id ~= W.bound end
ERR_QUEST_PUSH_BUSY_S = "%s is busy"
function W.Log(rows) C_QuestLog.GetNumQuestLogEntries = function() return #rows, 0 end
    C_QuestLog.GetInfo = function(i) local r = rows[i] return type(r) == "string" and { isHeader = true, title = r } or { questID = r, title = "Q" .. r } end
    C_QuestLog.GetQuestObjectives = function() return {} end end
QuestLogPushQuest = function() did_("share " .. W.selected) if W.busyOnce == W.selected then W.busyOnce = nil C_Timer.After(.2, function() W.Fire("CHAT_MSG_SYSTEM", "Bob is busy") end) end end

---- Version 2.4: buying commodities, two presses
local function cheapest(id, n)
    local l, sum, got = {}, 0, 0
    for _, x in ipairs(W.listings) do if x.item == id and not x.own then l[#l + 1] = x end end
    table.sort(l, function(a, b) return a.price < b.price end)
    for _, x in ipairs(l) do local t = math.min(n - got, x.n) sum, got = sum + t * x.price, got + t end
    return sum, got, l
end
C_AuctionHouse.MakeItemKey = function(id) return { itemID = id, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 } end
C_AuctionHouse.StartCommoditiesPurchase = function(id, n)
    if not W.press then table.insert(W.blocked, "Start") return end W.press = false
    W.quote = { id = id, n = n }
    C_Timer.After(.3, function() local sum, got = cheapest(id, n) if got < n then W.Fire("COMMODITY_PRICE_UNAVAILABLE") else W.quote.sum = sum W.Fire("COMMODITY_PRICE_UPDATED", sum / n, sum) end end)
end
C_AuctionHouse.ConfirmCommoditiesPurchase = function(id, n)
    if not W.press then table.insert(W.blocked, "Confirm") return end W.press = false
    assert(W.quote and W.quote.id == id and W.quote.n == n)
    C_Timer.After(.3, function()
        if W.buyFails then W.Fire("COMMODITY_PURCHASE_FAILED") return end
        local sum, _, l = cheapest(id, n)
        W.money = W.money - sum
        for _, x in ipairs(l) do local t = math.min(n, x.n) x.n, n = x.n - t, n - t end
        for i = #W.listings, 1, -1 do if W.listings[i].n <= 0 then table.remove(W.listings, i) end end
        W.boughtN = (W.boughtN or 0) + W.quote.n W.Fire("COMMODITY_PURCHASE_SUCCEEDED")
    end)
end
C_AuctionHouse.CancelCommoditiesPurchase = function() W.quote = nil end

---- Version 2.2
local wowEnd = function()
local exists, uname = UnitExists, GetUnitName
UnitExists = function(u) if u == "target" then return W.target ~= nil end return exists(u) end
GetUnitName = function(u, r) if u == "target" then return W.target end return uname(u, r) end
LOCKED = "Locked"
IsPlayerSpell = function(id) return W.spells and W.spells[id] or false end
GetMerchantNumItems = function() return #(W.goods or {}) end
GetMerchantItemID = function(i) return W.goods[i].id end
GetMerchantItemMaxStack = function() return 20 end
C_MerchantFrame = { GetItemInfo = function(i) local g = W.goods[i] return { name = W.items[g.id] and W.items[g.id].name or "G" .. g.id, price = g.price, stackCount = g.pack or 1, numAvailable = -1 } end }
BuyMerchantItem = function(i, n) local g = W.goods[i] local c = n / (g.pack or 1) * g.price assert(W.merchant and W.money >= c) W.money = W.money - c if not W.items[g.id] then W.Item{ id = g.id, name = "G" .. g.id } end W.Put(g.id, n) W.Fire("BAG_UPDATE_DELAYED") end
DeleteCursorItem = function() if not W.press then table.insert(W.blocked, "delete") return end W.press = false local c = W.cursor did_("delete " .. W.bags[c[1]][c[2]].id) W.bags[c[1]][c[2]] = nil W.cursor = nil end
CancelDuel = function() did_("noduel") end
RetrieveCorpse = function() did_("rise") end
GetCorpseRecoveryDelay = function() return W.delay or 0 end
C_QuestLog.SetSelectedQuest = function(id) W.selected = id end
C_QuestLog.IsOnQuest = function(id) return W.on and W.on[id] or false end
C_QuestLog.IsQuestFlaggedCompleted = function(id) return W.finished == id end
C_Container.GetContainerItemQuestInfo = function(b, s) local i = W.bags[b][s] local t = i and W.items[i.id] return { isQuestItem = t and t.class == 12, questID = t and t.starts, isActive = false } end
local use = C_Container.UseContainerItem
C_Container.UseContainerItem = function(b, s)
    local i = W.bags[b][s] local t = i and W.items[i.id]
    if t and t.starts and not W.merchant then assert(not W.combat and not W.at) did_("start " .. t.starts) W.quest = t.starts W.Fire("QUEST_DETAIL") return end
    return use(b, s)
end
end

---- Version 2: quests, trainer, mail, groups, talents. Strict where the game is.
local function press(what) if not W.press then table.insert(W.blocked, what) return false end W.press = false return true end
local function calm(what) if W.combat then table.insert(W.blocked, what) return false end return true end
W.addons, W.did, W.party, W.popups = {}, {}, {}, {}
function did_(what) W.did[#W.did + 1] = what end local did = did_
function W.Did(what) local c = 0 for _, d in ipairs(W.did) do if d == what then c = c + 1 end end return c end
C_AddOns = { IsAddOnLoaded = function(n) return W.addons[n] or false end }
StaticPopup_Hide = function(n) did("hide " .. n) end
for _, k in ipairs({ "MailInfo", "Banker", "TradePartner" }) do Enum.PlayerInteractionType[k] = k end
C_PlayerInteractionManager.IsInteractingWithNpcOfType = function(k)
    if k == 5 then return W.merchant or false end
    return W.at == k
end
C_Container.GetContainerNumFreeSlots = function(b)
    local n = 0 for s = 1, C_Container.GetContainerNumSlots(b) do if not W.bags[b][s] then n = n + 1 end end
    return math.min(n, W.freeMax or 99), 0
end
local sell = C_Container.UseContainerItem
C_Container.UseContainerItem = function(b, s)
    local i = W.bags[b][s]
    if not W.merchant and i and W.items[i.id].opens then
        assert(calm("open"))
        assert(not W.at, "opened at a place that stores or sells")
        if W.refuse then W.refused = W.refused + 1 return end
        did("open " .. i.id) i.count = i.count - 1 if i.count == 0 then W.bags[b][s] = nil end
        W.Fire("BAG_UPDATE_DELAYED") return
    end
    return sell(b, s)
end
C_Container.ContainerIDToInventoryID = function(b) return 30 + b end
C_Container.PickupContainerItem = function(b, s) W.cursor = { b, s } end
CursorHasItem = function() return W.cursor ~= nil end
PutItemInBag = function(inv) local c = W.cursor W.cursor = nil did("bag " .. W.bags[c[1]][c[2]].id .. "@" .. inv) W.bags[c[1]][c[2]] = nil W.bagSlots[inv] = true end
W.bagSlots = { [31] = true, [32] = true, [33] = true, [34] = true }
GetInventoryItemID = function(_, s) return W.bagSlots[s] and 1 or nil end
C_Item.GetItemCount = function(id) return W.Count(id) end
ITEM_OPENABLE, DELETE_ITEM_CONFIRM_STRING = "<Right Click to Open>", "DELETE"
C_Item.IsItemDataCachedByID = function(id) return not (W.items[id] and W.items[id].bare) end
C_TooltipInfo = { GetBagItem = function(b, s) local t = W.items[W.bags[b][s].id] if t.bare then return { lines = { { leftText = t.name }, { leftText = "x" } } } end return { lines = { { leftText = t.name }, { leftText = t.locked and LOCKED or t.opens and ITEM_OPENABLE or "x" } } } end }
-- group
IsInGroup = function() return #W.party > 0 end
UnitIsGroupLeader = function() return W.leader ~= false end
UnitIsGroupAssistant = function() return false end
UnitExists = function(u) return W.party[tonumber(u:match("%d")) or 0] ~= nil end
UnitName = function() return "Me" end
GetUnitName = function(u) if u == "player" then return "Me Self" end local m = W.party[tonumber(u:match("%d"))] return m and m.name end
UnitGroupRolesAssigned = function(u) local m = W.party[tonumber(u:match("%d")) or 0] return m and m.role or "NONE" end
Ambiguate = function(n) return n end
UnitAffectingCombat = function(u) return u == "player" and W.combat or W.fighting == u end
AcceptGroup = function() did("join") end
AcceptResurrect = function() did("res") end
UnitIsDead, UnitIsGhost = function() return W.dead or false end, function() return W.ghost or false end
RepopMe = function() did("release") end
IsInInstance = function() return W.inside ~= nil, W.inside or "none" end
C_FriendList = { IsFriend = function(g) return g == "friend" end, IsIgnored = function() return false end }
C_SummonInfo = { GetSummonConfirmTimeLeft = function() return W.summon and W.summon - W.now or 0 end, GetSummonConfirmAreaName = function() return "Zone" end,
    GetSummonConfirmSummoner = function() return "Lock" end, ConfirmSummon = function() if calm("summon") then did("summon") end end }
ERR_DECLINE_GROUP_S, ERR_ALREADY_IN_GROUP_S = "%s declines your group invitation.", "%s is already in a group."
C_PartyInfo = { InviteUnit = function(n) did("invite " .. n) end }
W.acts = { [11] = { fullName = "Crypt", minLevelSuggestion = 26, maxLevelSuggestion = 36, maxNumPlayers = 5 }, [12] = { fullName = "Tomb", minLevelSuggestion = 28, maxLevelSuggestion = 38, maxNumPlayers = 5 },
    [13] = { fullName = "Deep", minLevelSuggestion = 50, maxLevelSuggestion = 60, maxNumPlayers = 5 } }
W.lfg = {}
C_LFGListRoles = { SetRoles = function(r) W.roles = r return true end }
C_LFGList = {
    GetAvailableActivities = function(c, g) if c ~= 2 then return {} end return g and {} or { 11, 12, 13 } end,
    GetActivityInfoTable = function(id) return W.acts[id] end,
    HasActiveEntryInfo = function() return W.listing ~= nil end,
    CreateListing = function(d) if press("CreateListing") then assert(#d.activityIDs > 0 and d.generalPlaystyle > 0) W.listing = d return true end end,
    RemoveListing = function() W.listing = nil end,
    Search = function() if press("Search") then did("search") C_Timer.After(.5, function() W.Fire("LFG_LIST_SEARCH_RESULTS_RECEIVED") end) end end,
    GetSearchResults = function() local ids = {} for i in ipairs(W.lfg) do ids[i] = i end return #ids, ids end,
    GetSearchResultInfo = function(i) local p = W.lfg[i] return { leaderName = p.name, numMembers = p.n or 1, activityIDs = p.acts or { 11, 12 }, age = p.age or 5, isDelisted = p.gone or false, hasSelf = false } end,
    GetSearchResultLeaderInfo = function(i) local p = W.lfg[i] return { level = p.level or 30, lfgRoles = { tank = p.t or false, healer = p.h or false, dps = p.d or false } } end,
}
-- quests
W.log = W.log
C_QuestLog.GetMaxNumQuestsCanAccept = function() return 25 end
C_QuestLog.GetLogIndexForQuestID = function(id) return W.qlog and W.qlog[id] or nil end
C_QuestLog.IsQuestTrivial = function(id) return W.trivial == id end
C_GossipInfo = { GetActiveQuests = function() return W.gActive or {} end, GetAvailableQuests = function() return W.gAvail or {} end, GetOptions = function() return W.gOpts or {} end,
    SelectActiveQuest = function(id) did("active " .. id) end, SelectAvailableQuest = function(id) did("avail " .. id) end, SelectOption = function(id) did("say " .. id) end }
GetNumActiveQuests, GetNumAvailableQuests = function() return 0 end, function() return 0 end
GetQuestID = function() return W.quest end
AcceptQuest = function() did("accept " .. W.quest) W.on = W.on or {} W.on[W.quest] = true W.Fire("QUEST_ACCEPTED", W.quest) end
ConfirmAcceptQuest = function() did("confirm quest") end
IsQuestCompletable = function() return W.completable ~= false end
CompleteQuest = function() did("complete " .. W.quest) end
GetQuestMoneyToGet = function() return W.questCost or 0 end
QuestFlagsPVP = function() return W.questPvp or false end
GetNumQuestChoices = function() return #(W.choices or {}) end
GetQuestItemLink = function(_, i) return linkOf(W.choices[i]) end
GetQuestReward = function(i) did("reward " .. i) end
-- trainer, repair
Enum.TrainerType = { Pet = 3 }
C_Trainer = { GetTrainerType = function() return W.trainerType or 0 end }
IsTradeskillTrainer = function() return W.tradeskill or false end
W.train = {}
GetNumTrainerServices = function() return #W.train end
GetTrainerServiceInfo = function(i) local t = W.train[i] return t.name, t.after and "unavailable" or "available" end
GetTrainerServiceCost = function(i) return W.train[i].cost end
BuyTrainerService = function(i) local t = W.train[i] assert(not t.after and W.money >= t.cost) W.money = W.money - t.cost did("learn " .. t.name) table.remove(W.train, i)
    for _, x in ipairs(W.train) do if x.after == t.name then C_Timer.After(.2, function() x.after = nil end) end end end
CanMerchantRepair = function() return true end
GetRepairAllCost = function() return W.damage or 0, (W.damage or 0) > 0 end
RepairAllItems = function(g) assert(not g) W.money = W.money - W.damage W.damage = 0 did("repair") end
-- mail
W.inbox = {}
GetInboxNumItems = function() return #W.inbox, #W.inbox end
GetInboxHeaderInfo = function(i) local m = W.inbox[i] return nil, nil, m.from or "AH", m.subject or "Sold", m.money or 0, m.cod or 0, 20, m.items and #m.items or 0, false, false, false, false, m.gm or false end
GetInboxItem = function(i, j) local it = W.inbox[i].items and W.inbox[i].items[j] return it and W.items[it].name end
local function clean(i) local m = W.inbox[i] if (m.money or 0) == 0 and not (m.items and #m.items > 0) then table.remove(W.inbox, i) end end
TakeInboxMoney = function(i) assert((W.inbox[i].cod or 0) == 0 and not W.inbox[i].gm, "took a COD letter") if W.inbox[i].refuse then return end C_Timer.After(.2, function() W.money = W.money + W.inbox[i].money W.inbox[i].money = 0 clean(i) end) end
TakeInboxItem = function(i, j) assert((W.inbox[i].cod or 0) == 0 and not W.inbox[i].gm, "took a COD letter") C_Timer.After(.2, function() W.Put(table.remove(W.inbox[i].items, j), 1) clean(i) W.Fire("BAG_UPDATE_DELAYED") end) end
-- loot
GetNumLootItems = function() return #(W.loot or {}) end
GetLootSlotInfo = function(i) return nil, nil, nil, nil, nil, W.loot[i] == "locked" end
LootSlot = function(i) did("loot " .. i) end
ConfirmLootSlot = function(i) did("bind " .. i) end
ConfirmLootRoll = function(i, k) did("rollok " .. k) end
GetLootRollItemLink = function(i) return linkOf(i) end
GetLootRollItemInfo = function(i) return nil, nil, 1, W.items[i].quality, true, true, true end
RollOnLoot = function(i, k) did("roll " .. i .. "=" .. k) end
-- spells on bars
Enum.SpellBookSpellBank, Enum.SpellBookItemType = { Player = 0 }, { Spell = 1, FutureSpell = 2 }
W.book, W.bars = {}, {}
C_SpellBook.GetNumSpellBookSkillLines = function() return 1 end
C_SpellBook.GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #W.book } end
C_SpellBook.GetSpellBookItemType = function(i) return W.book[i].future and 2 or 1 end
C_SpellBook.IsSpellBookItemPassive = function() return false end
C_SpellBook.IsSpellBookItemLowRank = function(i) return W.book[i].low or false end
C_SpellBook.GetSpellBookItemInfo = function(i) return { spellID = W.book[i].id, name = W.book[i].name } end
C_Spell = { PickupSpell = function(id) assert(calm("PickupSpell")) W.held = id end, GetSpellName = function(id) return W.spellNames and W.spellNames[id] or "Spell" .. id end }
GetCursorInfo, ClearCursor = noop, function() W.held = nil end
GetActionInfo = function(a) if W.bars[a] then return "spell", W.bars[a] end end
PlaceAction = function(a) assert(calm("PlaceAction")) W.bars[a] = W.held end
-- talents: the real shape of the trees comes from the build list itself; W.locked nodes cannot be bought
W.points, W.ranks, W.staged = 0, {}, {}
C_SpecializationInfo.GetActiveSpecGroup = function() return W.group or 1 end
C_SpecializationInfo.GetCombatConfigIDForSpecGroup = function(g) return 700 + g end
C_ClassTalents = { GetStarterBuildActive = function() return false end, CommitConfig = function()
    if not calm("CommitConfig") then return false end
    C_Timer.After(1, function()
        if W.commitFails then W.commitFails = W.commitFails - 1 if W.commitFails == 0 then W.commitFails = nil end W.Fire("CONFIG_COMMIT_FAILED", 701) return end
        for n, r in pairs(W.staged) do W.ranks[n] = (W.ranks[n] or 0) + r W.points = W.points - r end
        W.staged = {} W.Fire("TRAIT_CONFIG_UPDATED", 701) W.Fire("TRAIT_TREE_CURRENCY_INFO_UPDATED")
    end) return true end }
local function stagedSum() local n = 0 for _, r in pairs(W.staged) do n = n + r end return n end
local function nodes() local out = {} for key, b in pairs(W.ns.Builds) do if key:find(W.class, 1, true) == 1 then for n, s in b:gmatch("(%d+):(%d+):") do out[tonumber(n)] = tonumber(s) end end end return out end
C_Traits = {
    GetConfigInfo = function() return { treeIDs = { 1 } } end,
    -- W.sets: group -> points of the three tabs; the tabs come as Holy, Protection, Retribution with their skill lines
    GetGroupDisplayInfoByTreeID = function() return W.sets and { { groupID = 31, skillLineID = 184 }, { groupID = 32, skillLineID = 594 }, { groupID = 33, skillLineID = 267 } } or {} end,
    GetGroupCurrencyInfo = function(id) local s = W.sets[id - 700] return { { traitNodeGroupID = 33, currencyInfos = { { spent = s[2] } } }, { traitNodeGroupID = 32, currencyInfos = { { spent = s[1] } } }, { traitNodeGroupID = 31, currencyInfos = { { spent = s[3] } } } } end,
    GetTreeCurrencyInfo = function() return { { traitCurrencyID = 5, quantity = W.points - stagedSum() } } end,
    GetTreeNodes = function() local l = {} for n in pairs(nodes()) do l[#l + 1] = n end return l end,
    GetNodeInfo = function(_, n) return { ID = n, entryIDs = { n }, ranksPurchased = (W.ranks[n] or 0) + (W.staged[n] or 0) } end,
    GetEntryInfo = function(_, e) return { definitionID = e } end,
    GetDefinitionInfo = function(d) return { spellID = nodes()[d] } end,
    ConfigHasStagedChanges = function() return stagedSum() > 0 end,
    PurchaseRank = function(_, n) if W.points - stagedSum() <= 0 or W.locked and W.locked[n] then return false end W.staged[n] = (W.staged[n] or 0) + 1 return true end,
    IsReadyForCommit = function() return true end,
    RollbackConfig = function() W.staged = {} end,
}

wowEnd()
---- Version 2.7: the cleaner. W.QuestLog{ "Zone", { id, title, level, state=, tag=, elite=, text= } }
function W.QuestLog(rows)
    W.qrows = rows
    local function find(id) for i, r in ipairs(W.qrows) do if type(r) == "table" and r[1] == id then return r, i end end end
    local Q = C_QuestLog
    Q.GetNumQuestLogEntries = function() return #W.qrows, 0 end
    Q.GetInfo = function(i) local r = W.qrows[i] if type(r) == "string" then return { isHeader = true, title = r, questID = 0 } end
        return r and { questID = r[1], title = r[2], level = r[3], isHeader = false, isHidden = r.hidden or false, suggestedGroup = r.group or 0 } end
    Q.GetQuestObjectives = function(id) local r = find(id) return r and r.text and { { text = r.text } } or {} end
    Q.IsComplete = function(id) local r = find(id) return r and r.state == "complete" or false end
    Q.IsFailed = function(id) local r = find(id) return r and r.state == "failed" or false end
    Q.GetQuestTagInfo = function(id) local r = find(id) return r and r.tag and { tagID = r.tag, isElite = r.elite } or nil end
    Q.GetSelectedQuest = function() return W.selected end
    Q.SetAbandonQuest = function() W.abandon = W.selected end
    Q.GetAbandonQuest = function() return W.abandon end
    Q.CanAbandonQuest = function(id) return not (find(id) or {}).stuck end
    Q.AbandonQuest = function()
        if not W.press then table.insert(W.blocked, "abandon") return end
        local id = W.abandon did_("abandon " .. tostring(id))
        C_Timer.After(.3, function() local _, i = find(id) if i then table.remove(W.qrows, i) W.Fire("QUEST_LOG_UPDATE") end end)
    end
end
GetQuestLogQuestText = function() return "", "" end
UnitRace = function() return "Orc", "Orc", 2 end
UnitQuestTrivialLevelRange = function() return 5 end
Enum.BagIndex = {} for i = 1, 9 do Enum.BagIndex["CharacterBankTab_" .. i] = 5 + i end
Enum.PlayerInteractionType.Banker, Enum.PlayerInteractionType.CharacterBanker = 8, 67
Enum.TooltipDataType = { Item = 0 }
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) W.tipfn = fn end }
GetCursorInfo = function() if W.cursor then local i = (W.bags[W.cursor[1]] or {})[W.cursor[2]] if i then return "item", i.id, i.link end end end
do local old = ClearCursor ClearCursor = function() W.cursor = nil if old then old() end end end
do local old = C_Container.GetContainerNumSlots C_Container.GetContainerNumSlots = function(b) if b == 6 then return W.bags[6] and 16 or 0 end return old(b) end end

GetLocale = function() return os.getenv("LOCALE") or "ruRU" end

function W.Load()
    local ns, root = {}, (ROOT or ".") .. "/PocketHelper/"
    for line in io.lines(root .. "PocketHelper.toc") do
        if line:match("%.lua%s*$") then assert((loadfile(root .. (line:match("^%S+"):gsub("\\", "/")))))("PocketHelper", ns) end
    end
    W.ns = ns
    W.Fire("ADDON_LOADED", "PocketHelper")
    W.Fire("PLAYER_ENTERING_WORLD", true, false)
    W.Run(2)
    W.ns = ns
    return ns
end
-- The trade window: slot 7 takes a thing from the bags, and a worn one unless W.wornRefused.
W.deal = {}
function W.Trade(open) W.deal = {} W.Fire(open and "TRADE_SHOW" or "TRADE_CLOSED") if not open then W.Fire("TRADE_CLOSED") end W.Run(.1) end
do
    local oldBag, oldId = C_Container.PickupContainerItem, GetInventoryItemID
    local function there(c) if c.worn then return W.worn[c.worn] end return W.bags[c[1]][c[2]] end
    GetInventoryItemID = function(u, s) if s >= 30 then return oldId(u, s) end return W.worn[s] and W.worn[s].id or nil end
    PickupInventoryItem = function(slot)
        assert(not W.cursor, "swapped by mistake")
        if W.worn[slot] then W.cursor = { worn = slot } end
    end
    C_Container.PickupContainerItem = function(b, s)
        local c = W.cursor
        if not (c and c.worn) then return oldBag(b, s) end
        assert(not W.combat and not W.bags[b][s])
        W.cursor = nil
        C_Timer.After(.4, function()
            local i = W.worn[c.worn]
            W.worn[c.worn], W.bags[b][s] = nil, { id = i.id, link = i.link, count = 1, bound = true }
            W.Fire("PLAYER_EQUIPMENT_CHANGED", c.worn) W.Fire("BAG_UPDATE_DELAYED")
        end)
    end
    ClickTradeButton = function(n)
        assert(n == 7, "that slot gives the thing away")
        local c, before = W.cursor, W.deal[7]
        if c and c.worn and W.wornRefused then return end
        W.deal[7] = c and there(c) or nil
        W.cursor = nil
        if before and not c then W.cursor = { 0, 1 } end
        C_Timer.After(.2, function() W.Fire("TRADE_PLAYER_ITEM_CHANGED", 7) end)
    end
    GetTradePlayerItemInfo = function(n) local i = W.deal[n] if i then return W.items[i.id].name, nil, 1, 2, nil, false, true, i.id end end
end
-- The game runs the secure button's macro, then our script hears of it.
function W.Tap()
    local t = PocketHelperTap
    W.said[#W.said + 1] = "MACRO " .. tostring(rawget(t, "attrs").macrotext)
    local fn = t.scripts and t.scripts.PostClick or t:GetScript("PostClick")
    fn(t)
end
-- A press of a pad button: a hardware event.
function W.Pad(b)
    W.press = true
    local f = W.ns.window
    local bind = W.binds[b]
    local down = f.scripts and f.scripts.OnGamePadButtonDown or f:GetScript("OnGamePadButtonDown")
    down(f, b)
    if f.prop ~= false and bind then W.Tap() end
    W.press = false
    local up = f.scripts and f.scripts.OnGamePadButtonUp or f:GetScript("OnGamePadButtonUp")
    up(f, b)
end
return W
