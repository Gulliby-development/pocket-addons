local _, ns = ...
-- Quests that lie in the bags, supplies, room in the bags, duels, the corpse, sharing.

---- Quests that an item starts ------------------------------------------------------------------------
local tries, asked = {}, nil
local function starter(it)
    local q = C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(it.bag, it.slot)
    local id = type(q) == "table" and q.questID
    if type(id) ~= "number" or ns.Secret(id) or id == 0 or q.isActive then return nil end
    local Q = C_QuestLog
    if Q.IsOnQuest and Q.IsOnQuest(id) or Q.IsQuestFlaggedCompleted and Q.IsQuestFlaggedCompleted(id) then return nil end
    if ns.EVENT_QUESTS[id] or Q.IsQuestTrivial and Q.IsQuestTrivial(id) then return nil end
    return id
end
function ns.StartQuests()
    if not ns.Does("starter") or InCombatLockdown() then return end
    if ns.BagsBusy() then return ns.Later("starter", 4, ns.StartQuests) end
    -- Not over a talk that is going on.
    if QuestFrame and QuestFrame:IsShown() or GossipFrame and GossipFrame:IsShown() then return ns.Later("starter", 4, ns.StartQuests) end
    for _, it in ipairs(ns.Bags()) do
        local id = not it.locked and it.info and it.info.level <= UnitLevel("player") and starter(it)
        if id and (tries[id] or 0) < 2 then
            tries[id] = (tries[id] or 0) + 1
            asked = { id = id, at = GetTime() }
            C_Container.UseContainerItem(it.bag, it.slot)
            return ns.Later("starter", 3, ns.StartQuests) -- the next one
        end
    end
end
-- The page this opened is taken here, also when another addon does the other quests.
ns.On("QUEST_DETAIL", function()
    if not asked or GetTime() - asked.at > 3 or GetQuestID() ~= asked.id then return end
    asked = nil
    if ns.Does("quests") then return end -- Quests.lua has taken it
    AcceptQuest()
end)
ns.On("QUEST_ACCEPTED", function(id)
    if tries[id] then ns.Print("задание из сумки взято: " .. (C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id) or "")) end
end)
local function startSoon() ns.Later("starter", 2, ns.StartQuests) end
ns.On("BAG_UPDATE_DELAYED", startSoon)
ns.On("PLAYER_ENTERING_WORLD", startSoon)
ns.On("PLAYER_REGEN_ENABLED", startSoon)
ns.On("PLAYER_LEVEL_UP", function() tries = {} startSoon() end)

---- Sharing ----------------------------------------------------------------------------------------------
ns.On("QUEST_ACCEPTED", function(id)
    if not ns.Does("share") or not IsInGroup() or type(id) ~= "number" then return end
    C_Timer.After(1, function()
        local Q = C_QuestLog
        if not (QuestLogPushQuest and Q.IsPushableQuest and Q.IsPushableQuest(id) and Q.SetSelectedQuest) then return end
        ns.PushQuest(id)
    end)
end)

---- Supplies ---------------------------------------------------------------------------------------------
-- Kinds: { item, level }, worst to best. The list and the class reagents are those of Gulli Restock.
local WATER = { { 159, 1 }, { 1179, 5 }, { 1205, 15 }, { 1708, 25 }, { 1645, 35 }, { 8766, 45 } }
local FOOD = { { 4540, 1 }, { 117, 1 }, { 2070, 1 }, { 4536, 1 }, { 787, 1 }, { 4604, 1 }, { 4541, 5 }, { 2287, 5 }, { 414, 5 }, { 4537, 5 },
    { 4592, 5 }, { 4605, 5 }, { 4542, 15 }, { 3770, 15 }, { 422, 15 }, { 4538, 15 }, { 4593, 15 }, { 4606, 15 }, { 4544, 25 }, { 3771, 25 },
    { 1707, 25 }, { 4539, 25 }, { 4594, 25 }, { 4607, 25 }, { 4601, 35 }, { 4599, 35 }, { 3927, 35 }, { 4602, 35 }, { 4608, 35 }, { 8950, 45 },
    { 8952, 45 }, { 8932, 45 }, { 8953, 45 }, { 8957, 45 }, { 8948, 45 } }
local ARROWS = { { 2512, 1 }, { 2515, 10 }, { 3030, 25 }, { 11285, 40 } }
local BULLETS = { { 2516, 1 }, { 2519, 10 }, { 3033, 25 }, { 11284, 40 } }
-- A spell of the class and the reagent it eats: { spell, item, how many to keep }.
local REAGENTS = {
    MAGE = { { 3561, 17031, 5 }, { 3562, 17031, 5 }, { 3563, 17031, 5 }, { 3565, 17031, 5 }, { 3566, 17031, 5 }, { 3567, 17031, 5 }, { 23028, 17020, 10 } },
    PRIEST = { { 21562, 17028, 10 }, { 21564, 17029, 10 } }, PALADIN = { { 19752, 17033, 2 }, { 25782, 21177, 20 }, { 25894, 21177, 20 } },
    DRUID = { { 20748, 17038, 3 }, { 20747, 17037, 3 }, { 20742, 17036, 3 }, { 20739, 17035, 3 }, { 20484, 17034, 3 }, { 21850, 17026, 10 }, { 21849, 17021, 10 } },
    SHAMAN = { { 20608, 17030, 3 } }, ROGUE = { { 1856, 5140, 5 } },
}
local MANA = { PRIEST = 1, PALADIN = 1, HUNTER = 1, SHAMAN = 1, WARLOCK = 1, DRUID = 1 } -- a mage makes their own
local SHARE = .2 -- of the money, at most, for one visit

local function knows(id) return (IsPlayerSpell and IsPlayerSpell(id)) or C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(id) or false end
-- What to have: { items (best last), count }.
local function wants()
    local class, level, out = ns.Class(), UnitLevel("player"), {}
    local function kind(list, count)
        local top = 0
        for _, e in ipairs(list) do if e[2] <= level then top = math.max(top, e[2]) end end
        local items = {}
        for _, e in ipairs(list) do if e[2] == top then items[#items + 1] = e[1] end end
        out[#out + 1] = { items = items, count = count }
    end
    if class == "HUNTER" and (not C_PaperDollInfo or not C_PaperDollInfo.AmmoNeeded or C_PaperDollInfo.AmmoNeeded() ~= false) then
        local link = GetInventoryItemLink("player", 18)
        local it = link and ns.Info(link)
        if it and it.class == 2 then
            if it.sub == 3 then kind(BULLETS, 800) elseif it.sub == 2 or it.sub == 18 then kind(ARROWS, 800) end
        end
    end
    local seen = {}
    for _, r in ipairs(REAGENTS[class] or {}) do
        local group = class == "DRUID" and r[3] == 3 and "seed" or r[2] -- only the seed of the best rank
        if not seen[group] and knows(r[1]) then
            seen[group] = true
            out[#out + 1] = { items = { r[2] }, count = r[3] }
        end
    end
    if MANA[class] then kind(WATER, 20) end
    if class ~= "MAGE" then kind(FOOD, 10) end
    return out
end
function ns.Restock()
    if not ns.Does("restock") or InCombatLockdown() or not ns.AtMerchant() then return end
    if ns.selling then return ns.Later("restock", 1, ns.Restock) end -- first the room and the money
    local sold = {}
    for i = 1, GetMerchantNumItems() or 0 do
        local id = GetMerchantItemID(i)
        if id and not sold[id] then sold[id] = i end
    end
    local money = math.floor(GetMoney() * SHARE)
    local room, spent, names = ns.FreeSlots() - 2, 0, {}
    for _, w in ipairs(wants()) do
        local have, index, id = 0, nil, nil
        for _, item in ipairs(w.items) do
            have = have + (C_Item.GetItemCount(item) or 0)
            if sold[item] and not index then index, id = sold[item], item end
        end
        local info = index and have < w.count and room > 0 and C_MerchantFrame.GetItemInfo(index)
        if info and not info.hasExtendedCost and (info.price or 0) > 0 then
            local pack = math.max(info.stackCount or 1, 1)
            local packs = math.min(math.ceil((w.count - have) / pack), math.floor((money - spent) / info.price))
            if (info.numAvailable or -1) >= 0 then packs = math.min(packs, info.numAvailable) end
            local most = math.max(GetMerchantItemMaxStack and GetMerchantItemMaxStack(index) or pack, pack)
            local left = packs * pack
            while left > 0 and room > 0 do
                local n = math.min(left, math.max(math.floor(most / pack) * pack, pack))
                BuyMerchantItem(index, n)
                left, room, spent = left - n, room - 1, spent + n / pack * info.price
            end
            if packs > 0 then names[#names + 1] = (info.name or C_Item.GetItemInfo(id) or "?") end
        end
    end
    if #names > 0 then ns.Print("куплено про запас: " .. table.concat(names, ", ") .. ", " .. ns.Money(spent)) end
end
ns.On("MERCHANT_SHOW", function() ns.Later("restock", 1.5, ns.Restock) end)

---- Room in the bags: one press throws away the cheapest gray thing ---------------------------------------------
local chip
local function cheapest()
    local best, cost
    for _, it in ipairs(ns.Bags()) do
        if it.info and it.info.quality == 0 and not it.locked and not it.quest and not ns.db.keep[it.id] then
            local c = it.info.sell * it.count
            if not best or c < cost then best, cost = it, c end
        end
    end
    return best, cost
end
-- From a press only: the game lets an addon delete one thing a press.
function PocketHelper_Drop()
    if InCombatLockdown() or CursorHasItem and CursorHasItem() or ns.AtMerchant() then return end
    local it, cost = cheapest()
    if not it then return ns.Print("в сумках нет серых вещей") end
    C_Container.PickupContainerItem(it.bag, it.slot)
    DeleteCursorItem()
    if CursorHasItem and CursorHasItem() then ClearCursor() end
    ns.Print("выброшено: " .. it.link .. (it.count > 1 and " x" .. it.count or "") .. ", " .. ns.Money(cost))
end
function ns.RoomChip()
    local it, cost
    if ns.Does("space") and not InCombatLockdown() and ns.FreeSlots() == 0 and not ns.AtMerchant() and not ns.atAuction then it, cost = cheapest() end
    if it and not chip then
        chip = CreateFrame("Button", "PocketHelperRoom", UIParent)
        chip:SetSize(ns.Places.list.room.w, 44)
        ns.Places.Add("room", chip)
        chip:SetFrameStrata("DIALOG")
        ns.Places.Look(chip, .85, .28, .22)
        chip.label = chip:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        chip.label:SetPoint("CENTER")
        ns.Places.Font(chip.label, 14)
        chip.label:SetWidth(314)
        chip.label:SetWordWrap(false)
        chip:SetScript("OnClick", PocketHelper_Drop)
    end
    if not chip then return end
    chip:SetShown(it and true or false)
    if it then chip.label:SetText("Сумки полны. Выбросить: " .. it.info.name .. " (" .. ns.Money(cost) .. ")") end
end
local function roomSoon() ns.Later("room", .5, ns.RoomChip) end
for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "MERCHANT_SHOW", "MERCHANT_CLOSED" }) do ns.On(e, roomSoon) end
ns.On("PLAYER_REGEN_DISABLED", function() if chip then chip:Hide() end end)
BINDING_NAME_POCKETHELPER_DROP = "Выбросить самое дешёвое серое"

---- Duels, the corpse -------------------------------------------------------------------------------------
ns.On("DUEL_REQUESTED", function(who)
    if not ns.Does("duel") then return end
    CancelDuel()
    ns.HidePopup("DUEL_REQUESTED")
    ns.Print("дуэль отклонена: " .. (ns.Secret(who) and "?" or tostring(who)))
end)
local function rise()
    if not ns.Does("corpse") or not UnitIsGhost("player") then return end
    local wait = GetCorpseRecoveryDelay and GetCorpseRecoveryDelay() or 0
    if wait > 0 then return ns.Later("corpse", wait + .5, rise) end
    RetrieveCorpse()
end
ns.On("CORPSE_IN_RANGE", function() ns.Later("corpse", .5, rise) end)
ns.On("CORPSE_OUT_OF_RANGE", function() ns.Later("corpse", 0, function() end) end)
