local _, ns = ...
local L = ns.L
-- The small automations: trainer, repair, mail, loot, containers, invitations and the like.

-- With the gamepad interface a window of the game's is never closed from here: closing it runs the game's code that
-- gives the pad its keys back, in our name, and in the next fight the game then refuses those keys until a /reload.
-- The game closes such a window itself, or the player with one press.
function ns.HidePopup(which) if StaticPopup_Hide and not ns.PadStyle() then StaticPopup_Hide(which) end end
local function at(kind)
    local K, M = Enum.PlayerInteractionType, C_PlayerInteractionManager
    return K and K[kind] and M and M.IsInteractingWithNpcOfType and M.IsInteractingWithNpcOfType(K[kind]) and true or false
end
local function casting() return UnitCastingInfo("player") or UnitChannelInfo("player") end
-- Free and all slots that take any item. The reagent bag (past NUM_BAG_SLOTS) never counts, whatever family the game
-- gives it: with room left in it alone the bags are full.
function ns.BagRoom()
    local n, all = 0, 0
    for bag = 0, NUM_BAG_SLOTS or 4 do
        local slots, family = C_Container.GetContainerNumFreeSlots(bag)
        if (family or 0) == 0 then n, all = n + (slots or 0), all + (C_Container.GetContainerNumSlots(bag) or 0) end
    end
    return n, all
end
local function free() return (ns.BagRoom()) end
ns.FreeSlots = free
function ns.AtMerchant() return at("Merchant") end

---- Trainer ------------------------------------------------------------------------------------
local trainer = false
local function classTrainer()
    if IsTradeskillTrainer and IsTradeskillTrainer() then return false end
    local T = C_Trainer
    return not (T and T.GetTrainerType and Enum.TrainerType and T.GetTrainerType() == Enum.TrainerType.Pet)
end
-- A rank opens the next one, so it looks again until nothing is left. From the last line up,
-- because a bought line leaves the list.
local function learn(round, spent, count)
    if not trainer or not ns.Does("train") or not classTrainer() then return end
    local wallet, bought = GetMoney(), 0
    for i = GetNumTrainerServices() or 0, 1, -1 do
        local name, kind = GetTrainerServiceInfo(i)
        if name and kind == "available" then
            local cost = GetTrainerServiceCost(i) or 0
            if cost <= wallet then
                BuyTrainerService(i)
                wallet, spent, bought = wallet - cost, spent + cost, bought + 1
            end
        end
    end
    count = count + bought
    if bought > 0 and round < 8 then return C_Timer.After(.7, function() learn(round + 1, spent, count) end) end
    if count > 0 then ns.Print(L.LEARNED:format(count, ns.Money(spent))) end
end
ns.On("TRAINER_SHOW", function()
    trainer = true
    ns.Later("train", .5, function() learn(1, 0, 0) end)
end)
ns.On("TRAINER_CLOSED", function() trainer = false end)

---- Higher ranks on the bars ------------------------------------------------------------------------
-- Only a slot that held the best rank so far gets the new one: a lower rank was put there on purpose.
local function bestRanks()
    local B, bank, out = C_SpellBook, Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0, {}
    for line = 1, B.GetNumSpellBookSkillLines() or 0 do
        local l = B.GetSpellBookSkillLineInfo(line)
        if l and not l.offSpecID then
            for slot = l.itemIndexOffset + 1, l.itemIndexOffset + l.numSpellBookItems do
                if B.GetSpellBookItemType(slot, bank) == Enum.SpellBookItemType.Spell and not B.IsSpellBookItemPassive(slot, bank)
                    and not B.IsSpellBookItemLowRank(slot, bank) then
                    local i = B.GetSpellBookItemInfo(slot, bank)
                    if i and i.spellID and i.name then out[i.name] = i.spellID end
                end
            end
        end
    end
    return out
end
ns.BestRanks = bestRanks
local function eachAction(fn)
    for a = 1, 180 do fn(a) end
    local G = C_GamepadUI
    local a = G and G.GetFirstGamepadActionStorageSlotIndex and G.GetFirstGamepadActionStorageSlotIndex()
    local last = a and a + 999
    -- every one, not up to the first gap: a stance or a form has places of its own
    while a and a <= last do
        if G.IsValidGamepadActionStorageSlotIndex(a) then fn(a) end
        a = a + 1
    end
end
local rankWait
function ns.Uprank()
    if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.IsSpellBookItemLowRank) then return end
    if InCombatLockdown() or GetCursorInfo and GetCursorInfo() then rankWait = true return end
    rankWait = nil
    local now, was, swap = bestRanks(), ns.cdb.ranks, {}
    for name, id in pairs(now) do
        if was[name] and was[name] ~= id then swap[was[name]] = id end
        was[name] = id
    end
    if not next(swap) or not ns.Does("uprank") then return end
    local done = {}
    eachAction(function(a)
        local kind, id = GetActionInfo(a)
        if kind == "spell" and not ns.Secret(id) and swap[id] then
            C_Spell.PickupSpell(swap[id])
            PlaceAction(a)
            ClearCursor()
            done[swap[id]] = true
        end
    end)
    for id in pairs(done) do ns.Print(L.NEW_RANK .. (C_Spell.GetSpellLink and C_Spell.GetSpellLink(id) or C_Spell.GetSpellName(id) or id)) end
end
local function ranksSoon() ns.Later("ranks", 1.5, ns.Uprank) end
ns.On("SPELLS_CHANGED", ranksSoon)
ns.On("LEARNED_SPELL_IN_SKILL_LINE", ranksSoon)
ns.On("PLAYER_REGEN_ENABLED", function() if rankWait then ranksSoon() end end)

---- Repair -----------------------------------------------------------------------------------------
local shop = false
local function repair(last)
    if not shop or not ns.Does("repair") or not CanMerchantRepair() then return end
    local cost, can = GetRepairAllCost()
    if not can or (cost or 0) <= 0 then return end
    if cost > GetMoney() then
        -- The sale may bring what is missing.
        if last then ns.Print(L.NO_REPAIR .. ns.Money(cost)) else C_Timer.After(6, function() repair(true) end) end
        return
    end
    RepairAllItems(false)
    ns.Print(L.REPAIRED .. ns.Money(cost))
end
ns.On("MERCHANT_SHOW", function() shop = true repair() end)
ns.On("MERCHANT_CLOSED", function() shop = false end)
-- The only sign of it when the player just walks away.
ns.On("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", function(kind)
    if Enum.PlayerInteractionType and kind == Enum.PlayerInteractionType.Merchant then shop = false end
end)

---- Mail -------------------------------------------------------------------------------------------
local mail
local ATTACH = ATTACHMENTS_MAX_RECEIVE or 16
-- The next thing to take: letter, kind, attachment, a key that tells a refused take.
local function nextMail(m)
    for i = GetInboxNumItems() or 0, 1, -1 do
        local _, _, sender, subject, money, cod, _, count, _, _, _, _, gm = GetInboxHeaderInfo(i)
        if not gm and (cod or 0) == 0 then
            local key = table.concat({ i, tostring(sender), tostring(subject), money or 0, count or 0 }, "\1")
            if (m.tries[key] or 0) < 3 then
                if (money or 0) > 0 then return i, "money", nil, key, money end
                if (count or 0) > 0 then
                    if free() <= 1 then m.full = true
                    else for j = 1, ATTACH do if GetInboxItem(i, j) then return i, "item", j, key end end end
                end
            end
        end
    end
end
local function finishMail(m)
    if mail ~= m then return end
    mail = nil
    local parts = {}
    if m.money > 0 then parts[#parts + 1] = ns.Money(m.money) end
    if m.items > 0 then parts[#parts + 1] = L.MAIL_ITEMS .. m.items end
    if #parts > 0 then ns.Print(L.MAIL_TOOK .. table.concat(parts, ", ")) end
    if m.full then ns.Print(L.MAIL_FULL) end
    ns.CheckGear()
end
local function mailStep(m)
    if mail ~= m then return end
    if not at("MailInfo") or not ns.Does("mail") then return finishMail(m) end
    -- A take that worked changed the letter; the same one again was refused.
    if m.last then
        local _, kind, _, key = nextMail(m)
        if key == m.last.key and kind == m.last.kind then
            m.tries[key] = (m.tries[key] or 0) + 1
        elseif m.last.kind == "money" then m.money = m.money + m.last.money
        else m.items = m.items + 1 end
        m.last = nil
    end
    local i, kind, j, key, money = nextMail(m)
    if not i then return finishMail(m) end
    m.last = { key = key, kind = kind, money = money }
    if kind == "money" then TakeInboxMoney(i) else TakeInboxItem(i, j) end
    C_Timer.After(.6, function() mailStep(m) end)
end
ns.On("MAIL_INBOX_UPDATE", function()
    if mail or not ns.Does("mail") or not at("MailInfo") or ns.mailDone or (GetInboxNumItems() or 0) == 0 then return end
    mail = { tries = {}, money = 0, items = 0 }
    ns.mailDone = true -- once a visit, so a letter the player keeps is not taken later
    local m = mail
    C_Timer.After(.3, function() mailStep(m) end)
end)
ns.On("MAIL_SHOW", function() ns.mailDone = nil end)
ns.On("MAIL_CLOSED", function() ns.mailDone = nil end)

---- Loot -------------------------------------------------------------------------------------------
local lootOpen = false
ns.On("LOOT_READY", function(auto)
    if auto == true or not ns.Does("loot") then return end -- the game takes it all itself
    for i = GetNumLootItems() or 0, 1, -1 do
        if not select(6, GetLootSlotInfo(i)) then LootSlot(i) end
    end
end)
ns.On("LOOT_OPENED", function() lootOpen = true end)
ns.On("LOOT_BIND_CONFIRM", function(slot)
    if ns.Does("bind") and not IsInGroup() then
        ConfirmLootSlot(slot)
        ns.HidePopup("LOOT_BIND")
    end
end)
ns.On("CONFIRM_LOOT_ROLL", function(id, kind)
    if ns.Does("bind") then
        ConfirmLootRoll(id, kind)
        ns.HidePopup("CONFIRM_LOOT_ROLL")
    end
end)
local function roll(id, tries)
    if not ns.Does("roll") then return end
    local link = GetLootRollItemLink(id)
    local it, worn = link and ns.Info(link), ns.Worn()
    if not it or not worn then
        if tries < 12 then C_Timer.After(.5, function() roll(id, tries + 1) end) end
        return
    end
    local _, _, _, quality, _, need, greed = GetLootRollItemInfo(id)
    if (quality or 4) >= 4 then return end
    local gain, _, old, oldItem = 0, nil, nil, nil
    if it.slots and ns.CanWear(it) then gain, _, old, oldItem = ns.Gain(it, worn) end
    if need and gain and ns.Better(gain, old, oldItem) then RollOnLoot(id, 1)
    elseif greed then RollOnLoot(id, 2) end
end
ns.On("START_LOOT_ROLL", function(id) roll(id, 0) end)

---- Containers ---------------------------------------------------------------------------------------
local openable, misses, pauseTo = {}, {}, {}
-- true, false, or nil while the client has not loaded the item yet.
local function canOpen(bag, slot, id)
    if ns.IsCrate(id) then return false end -- filled or sold, never "opened"
    if openable[id] ~= nil then return openable[id] end
    local tip = C_TooltipInfo and C_TooltipInfo.GetBagItem and C_TooltipInfo.GetBagItem(bag, slot)
    local open = false
    for _, l in ipairs(tip and tip.lines or {}) do
        if l.leftText and not ns.Secret(l.leftText) then
            -- A locked box opens once somebody picked the lock: ask again next time.
            if LOCKED and l.leftText == LOCKED then return false end
            if l.leftText == ITEM_OPENABLE then open = true end
        end
    end
    if open then openable[id] = true return true end
    -- Fresh loot has a tooltip without its last lines: a "no" counts only once the item is loaded.
    if not tip or C_Item.IsItemDataCachedByID and not C_Item.IsItemDataCachedByID(id) then
        C_Item.RequestLoadItemDataByID(id)
        return nil
    end
    openable[id] = false
    return false
end
local function looting() return lootOpen and (GetNumLootItems() or 0) > 0 end
-- At a vendor or the bank the same call would sell or store it.
local function busy()
    return InCombatLockdown() or casting() or looting() or ns.atAuction or MerchantFrame and MerchantFrame:IsShown() or UnitIsDeadOrGhost("player")
        or UnitOnTaxi and UnitOnTaxi("player")
        or at("Merchant") or at("MailInfo") or at("Banker") or at("CharacterBanker") or at("AccountBanker") or at("GuildBanker") or at("TradePartner")
        or at("Auctioneer")
end
local ROOM = 2 -- a clam gives meat and a pearl
ns.BagsBusy = function() return busy() or free() < ROOM end

local running, toldRoom = false, nil
local openNext
-- One timer at a time, and a new event never pushes it back.
local function openIn(delay)
    if running then return end
    running = true
    C_Timer.After(delay, function() running = false openNext() end)
end
-- The first thing to open, and whether something has to be looked at again.
local function nextToOpen()
    local again = false
    for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local i = ns.SlotItem(bag, slot)
            if i then
                local can = canOpen(bag, slot, i.itemID)
                if can == nil then again = true
                elseif can then
                    if i.isLocked or (pauseTo[i.itemID] or 0) > GetTime() then again = true else return bag, slot, i end
                end
            end
        end
    end
    return nil, nil, nil, again
end
function openNext()
    if not ns.Does("open") then return end
    -- The event that ends a cast, a window or a loot may never come, so it looks again by itself.
    if InCombatLockdown() then return end -- the end of a fight always tells
    if busy() then return openIn(2) end
    local bag, slot, i, again = nextToOpen()
    if not i then
        if again then openIn(2) end
        return
    end
    if free() < ROOM then -- room made in the bags is an event
        if not toldRoom or GetTime() - toldRoom > 600 then
            toldRoom = GetTime()
            ns.Print(L.NOT_OPENING:format(i.hyperlink or L.A_FIND, ROOM))
        end
        return
    end
    local id, had = i.itemID, i.stackCount or 1
    running = true -- until the look below
    C_Container.UseContainerItem(bag, slot)
    C_Timer.After(.8, function()
        running = false
        local now = ns.SlotItem(bag, slot)
        if not now or now.itemID ~= id or (now.stackCount or 1) < had then misses[id] = 0
        elseif not now.isLocked and not looting() then
            -- The game refused it: wait longer after each time, never give up for good.
            misses[id] = (misses[id] or 0) + 1
            pauseTo[id] = GetTime() + math.min(5 * 3 ^ (misses[id] - 1), 120)
        end
        openIn(.2)
    end)
end
for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "MERCHANT_CLOSED", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" }) do ns.On(e, function() openIn(.6) end) end
ns.On("LOOT_CLOSED", function() lootOpen = false openIn(.6) end)

---- A new bag into an empty place ------------------------------------------------------------------------
local bagTries = {}
local wearBag
function wearBag()
    if not ns.Does("bags") or InCombatLockdown() then return end
    if busy() then return ns.Later("bag", 4, wearBag) end
    if CursorHasItem and CursorHasItem() then return end
    local place
    for bag = 1, NUM_BAG_SLOTS or 4 do
        local inv = C_Container.ContainerIDToInventoryID(bag)
        if inv and not GetInventoryItemID("player", inv) then place = inv break end
    end
    if not place then return end
    local best
    for _, it in ipairs(ns.Bags()) do
        local i = it.info
        if i and i.class == 1 and i.sub == 0 and not it.locked and (bagTries[it.id] or 0) < 2 and i.level <= UnitLevel("player")
            and (not best or i.ilvl > best.info.ilvl) then best = it end
    end
    if not best then return end
    bagTries[best.id] = (bagTries[best.id] or 0) + 1
    C_Container.PickupContainerItem(best.bag, best.slot)
    PutItemInBag(place)
    if CursorHasItem and CursorHasItem() then return ClearCursor() end
    ns.Print(L.BAG_ON .. best.link)
end
for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED" }) do ns.On(e, function() ns.Later("bag", 1.5, wearBag) end) end

---- Deleting ---------------------------------------------------------------------------------------
ns.On("DELETE_ITEM_CONFIRM", function()
    if not ns.Does("delete") then return end
    C_Timer.After(0, function()
        for i = 1, 4 do
            local p = _G["StaticPopup" .. i]
            if p and p:IsShown() and (p.which == "DELETE_GOOD_ITEM" or p.which == "DELETE_GOOD_QUEST_ITEM") then
                local edit = p.editBox or p.EditBox or p.GetEditBox and p:GetEditBox()
                if edit then edit:SetText(DELETE_ITEM_CONFIRM_STRING) end
            end
        end
    end)
end)

---- Summons and invitations ----------------------------------------------------------------------------
local summoned
local function accept()
    local S = C_SummonInfo
    if not summoned or not ns.Does("summon") then return end
    if (S.GetSummonConfirmTimeLeft() or 0) <= 0 then summoned = nil return end
    if InCombatLockdown() or UnitAffectingCombat("player") then return end -- the end of the fight asks again
    summoned = nil
    ns.Print(L.SUMMON_FROM:format(S.GetSummonConfirmAreaName() or "?", S.GetSummonConfirmSummoner() or "?"))
    S.ConfirmSummon()
    ns.HidePopup("CONFIRM_SUMMON")
end
ns.On("CONFIRM_SUMMON", function(_, skipsStart)
    if skipsStart then return end -- it would end the starting zone
    summoned = true
    C_Timer.After(2, accept)
end)
ns.On("CANCEL_SUMMON", function() summoned = nil end)
ns.On("PLAYER_REGEN_ENABLED", function() if summoned then C_Timer.After(1, accept) end end)

local function friend(guid)
    if type(guid) ~= "string" or ns.Secret(guid) or guid == "" then return false end
    if C_FriendList and C_FriendList.IsFriend and C_FriendList.IsFriend(guid) then return true end
    if C_BattleNet and C_BattleNet.GetGameAccountInfoByGUID and C_BattleNet.GetGameAccountInfoByGUID(guid) then return true end
    return IsGuildMember and IsGuildMember(guid) or false
end
local joining
ns.On("PARTY_INVITE_REQUEST", function(name, ...)
    if IsInGroup() then return end
    local guid = select(7, ...)
    if friend(guid) and ns.Does("friends") or ns.Group.on and ns.Does("strangers") then
        ns.Print(L.JOINING .. (ns.Secret(name) and "?" or tostring(name)))
        AcceptGroup()
        joining = true
    end
end)
ns.On("GROUP_ROSTER_UPDATE", function()
    if not joining then return end
    joining = nil
    ns.HidePopup("PARTY_INVITE")
    if LFGInvitePopup and StaticPopupSpecial_Hide and not ns.PadStyle() then StaticPopupSpecial_Hide(LFGInvitePopup) end
end)

---- Death ------------------------------------------------------------------------------------------
ns.On("RESURRECT_REQUEST", function(who)
    if not ns.Does("res") then return end
    if who and not ns.Secret(who) then
        local ok, fights = pcall(UnitAffectingCombat, who)
        if not ok or ns.Secret(fights) or fights then return end
    end
    AcceptResurrect()
end)
ns.On("PLAYER_DEAD", function()
    C_Timer.After(2, function()
        if not ns.Does("release") or not UnitIsDead("player") or UnitIsGhost("player") then return end
        local own = C_DeathInfo and C_DeathInfo.GetSelfResurrectOptions and C_DeathInfo.GetSelfResurrectOptions()
        if own and #own > 0 then return end -- a soulstone or an ankh
        local inside, kind = IsInInstance()
        if inside and kind == "pvp" or not inside and not IsInGroup() then RepopMe() end
    end)
end)

---- Films -------------------------------------------------------------------------------------------
ns.On("CINEMATIC_START", function()
    if ns.Does("movie") and CinematicFrame and CinematicFrame.isRealCinematic and StopCinematic then StopCinematic() end
end)
-- A film hides the whole interface; hiding it from here would bring everything back in our name (see HidePopup).
ns.On("PLAY_MOVIE", function() if ns.Does("movie") and MovieFrame and not ns.PadStyle() then MovieFrame:Hide() end end)
