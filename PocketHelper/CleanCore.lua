-- The rules of Gulli-QuestCleaner 1.18.11 (github.com/Gulliby-development/gulli-toolkit, GPLv3), written by
-- tools/helper/build_clean.py: change the rules there, not here. The tab is Clean.lua.
local _, PH = ...
local ns = {}
PH.CleanCore = ns
local L = PH.L

local ITEM_CLASS_QUEST = 12 -- Enum.ItemClass.Questitem

-- Quest-class items that stay useful after their quest: dungeon keys, attunements,
-- raid summoning items. Never offered for deletion.
local PERMANENT = {
    [16309] = true, -- Drakefire Amulet (Onyxia's Lair)
    [12344] = true, -- Seal of Ascension (Upper Blackrock Spire)
    [17333] = true, -- Aqual Quintessence (Molten Core runes)
    [22754] = true, -- Eternal Quintessence
    [9240] = true,  -- Mallet of Zul'Farrak
    [17191] = true, -- Scepter of Celebras
    [11000] = true, -- Shadowforge Key
    [11140] = true, -- Prison Cell Key
    [18249] = true, -- Crescent Key
    [18250] = true, -- Gordok Shackle Key
    [18266] = true, -- Gordok Courtyard Key
    [18268] = true, -- Gordok Inner Door Key
    [13704] = true, -- Skeleton Key (Scholomance)
    [12382] = true, -- Key to the City (Stratholme)
    [7146] = true,  -- The Scarlet Key
    [5396] = true,  -- Key to Searing Gorge
    [6893] = true,  -- Workshop Key (Gnomeregan)
    [6948] = true,  -- Hearthstone
}

local function data() return PH.QuestData end
local function db() return PH.db.clean end
local function charDB() return PH.cdb.clean end
ns.Print = PH.Print

local FOLD = {}
do
    local from = "\196\132\196\134\196\152\197\129\197\131\197\146\197\154\197\185\197\187" -- ĄĆĘŁŃŒŚŹŻ
    for c in from:gmatch("[\196\197].") do FOLD[c] = c:sub(1, 1) .. string.char(c:byte(2) + 1) end
    for b = 128, 158 do -- À to Þ, without the sign ×
        if b ~= 151 then FOLD["\195" .. string.char(b)] = "\195" .. string.char(b + 32) end
    end
    for b = 144, 159 do FOLD["\208" .. string.char(b)] = "\208" .. string.char(b + 32) end -- А to П
    for b = 160, 175 do FOLD["\208" .. string.char(b)] = "\209" .. string.char(b - 32) end -- Р to Я
    FOLD["\208\129"] = "\209\145" -- Ё
end

local function lower(s)
    if type(s) ~= "string" or PH.Secret(s) then return "" end
    return (s:lower():gsub("[\195\196\197\208][\128-\191]", FOLD))
end

-- What the auction asks: another price addon's number, else our own reference price.
function ns.AuctionPrice(id)
    local m = PH.Market(id)
    return PH.AddonPrice(id) or m and m.ref
end

function ns.AllBankBags()
    local out = {}
    local ids = Enum and Enum.BagIndex
    if ids and ids.CharacterBankTab_1 then
        for i = 1, 9 do out[#out + 1] = ids["CharacterBankTab_" .. i] end
        return out
    end
    out[1] = BANK_CONTAINER or -1
    local first = (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) + 1
    for b = first, first + (NUM_BANKBAGSLOTS or 7) - 1 do out[#out + 1] = b end
    return out
end

local G = {}
ns.Game = G
-- Is v a secret value? Always a boolean.
function G.Secret(v)
    return v ~= nil and issecretvalue ~= nil and issecretvalue(v) == true
end

-- Is v there and readable (not nil, not secret)?
function G.Readable(v)
    return v ~= nil and not G.Secret(v)
end

-- v when it is readable, else nil: `local name = G.Plain(UnitName(unit))`.
function G.Plain(v)
    if G.Secret(v) then return nil end
    return v
end

-- The green range the client gives for the player's own level, or nil. On WoW Forever it is too
-- small (5 at level 45, where the quest log still shows quests nine levels below in green), so it
-- never makes a level gray by itself: ask G.GrayLevel.
function G.TrivialRange()
    local f = UnitQuestTrivialLevelRange or GetQuestGreenRange
    if not f then return nil end
    local ok, range = pcall(f, "player")
    range = ok and G.Plain(range) or nil
    return type(range) == "number" and range or nil
end

-- The highest quest level that is gray at a level (the player's own without one): the classic
-- rule, or lower when the client says so for the player's own level.
function G.GrayLevel(level)
    local mine = G.Plain(UnitLevel and UnitLevel("player")) or 1
    level = level or mine
    local gray
    if level <= 5 then gray = 0
    elseif level <= 39 then gray = level - 5 - math.floor(level / 10)
    elseif level <= 59 then gray = level - 1 - math.floor(level / 5)
    else gray = level - 9 end
    local range = level == mine and G.TrivialRange()
    if range then gray = math.min(gray, level - range - 1) end
    return math.max(0, gray)
end

-- Is a quest an NPC offers gray? `told` is what the client says; its level, when known, has the
-- last word, since the client calls green quests trivial too.
function G.OfferIsGray(questID, told, level)
    if not G.Readable(told) or not told then return false end
    if not level and questID and C_QuestLog and C_QuestLog.GetQuestDifficultyLevel then
        local ok, l = pcall(C_QuestLog.GetQuestDifficultyLevel, questID)
        level = ok and l or nil
    end
    level = G.Plain(level)
    if type(level) ~= "number" or level <= 0 then return true end
    return level <= G.GrayLevel()
end

-- Does the game's quest log show this quest in gray? nil when the client does not tell.
function G.QuestIsGray(questID)
    local f = C_PlayerInfo and C_PlayerInfo.GetContentDifficultyQuestForPlayer
    local trivial = Enum and Enum.RelativeContentDifficulty and Enum.RelativeContentDifficulty.Trivial
    if not f or not trivial or not questID then return nil end
    local ok, v = pcall(f, questID)
    if not ok or not G.Readable(v) then return nil end
    return v == trivial
end


---- Quests --------------------------------------------------------------------

local function numEntries()
    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries then
        return C_QuestLog.GetNumQuestLogEntries() or 0
    end
    return (GetNumQuestLogEntries()) or 0
end

local function entry(index)
    if C_QuestLog and C_QuestLog.GetInfo then
        local info = C_QuestLog.GetInfo(index)
        if not info then return nil end
        return info.title, info.level, info.isHeader, info.isHidden, info.questID, info.suggestedGroup
    end
    local title, level, group, isHeader, _, _, _, questID = GetQuestLogTitle(index)
    return title, level, isHeader, false, questID, tonumber(group)
end

-- "complete" when the objectives are done, "failed" when the quest failed, else nil.
local function questState(questID, index)
    if C_QuestLog and C_QuestLog.IsFailed and C_QuestLog.IsFailed(questID) then return "failed" end
    if C_QuestLog and C_QuestLog.IsComplete then
        if C_QuestLog.IsComplete(questID) then return "complete" end
        return nil
    end
    if GetQuestLogTitle then
        local c = select(6, GetQuestLogTitle(index))
        if c == 1 then return "complete" elseif c == -1 then return "failed" end
    end
end

-- Every quest in the log: { questID, title, level, index, zone, zoneOrder }. The zone is
-- the quest log header above the quest (in Vanilla content, the zone or a category).
-- A quest the game hides is left out unless `hidden`: it is never planned, but what it
-- needs stays.
function ns.Quests(hidden)
    local out = {}
    local zone, zoneOrder = nil, 0
    for i = 1, numEntries() do
        local title, level, isHeader, isHidden, questID, group = entry(i)
        if isHeader then
            zone, zoneOrder = title, zoneOrder + 1
        elseif title and (hidden or not isHidden) and questID and questID > 0 then
            out[#out + 1] = { questID = questID, title = title, level = level or 0, index = i,
                              zone = zone or "", zoneOrder = zoneOrder, group = group or 0,
                              state = questState(questID, i) }
        end
    end
    return out
end

-- The most quests the log holds.
function ns.MaxQuests()
    if C_QuestLog and C_QuestLog.GetMaxNumQuestsCanAccept then
        return C_QuestLog.GetMaxNumQuestsCanAccept() or 20
    end
    return MAX_QUESTS or 20
end

-- tagID (Enum.QuestTag) and whether the quest is elite.
local function questTag(questID)
    if C_QuestLog and C_QuestLog.GetQuestTagInfo then
        local info = C_QuestLog.GetQuestTagInfo(questID)
        if info then return info.tagID, info.isElite end
    end
end

local TAG_GROUP, TAG_RAID, TAG_DUNGEON = 1, 62, 81
local TAG_RAID10, TAG_RAID25 = 88, 89

-- Why a quest is never planned, as a setting key, or nil. q is a quest of ns.Quests.
-- Group quests follow keepElite in saves from before keepGroup existed.
local function protectedBy(q)
    local d = db()
    local questID = q.questID
    if d.keepQuests[questID] then return "locked" end
    if d.keepComplete ~= false and q.state == "complete" then return "keepComplete" end
    if d.keepClass ~= false and data().class[questID] then return "keepClass" end
    local tag, elite = questTag(questID)
    if d.keepDungeon ~= false and (tag == TAG_DUNGEON or tag == TAG_RAID or tag == TAG_RAID10 or tag == TAG_RAID25) then
        return "keepDungeon"
    end
    if d.keepElite ~= false and elite then return "keepElite" end
    local keepGroup = d.keepGroup
    if keepGroup == nil then keepGroup = d.keepElite ~= false end
    if keepGroup and (tag == TAG_GROUP or (q.group or 0) > 1) then return "keepGroup" end
end
ns.ProtectedBy = protectedBy

-- The highest quest level that is green for the player: below yellow (two levels under
-- the player's own), above gray.
function ns.GreenLevel()
    return math.max(1, (UnitLevel("player") or 1) - 3)
end

-- The highest quest level that is gray (trivial) for the player.
function ns.GrayLevel() return ns.Game.GrayLevel() end

-- The level saved for this character, or nil. Until 1.18.10 the Gray button took the client's
-- green range alone and saved a level whose quests were still green: such a level goes down to
-- the real gray level, once.
function ns.SavedLevel()
    local c = charDB()
    local level = type(c.level) == "number" and c.level or nil
    local mine, range = ns.Game.Plain(UnitLevel("player")) or 0, ns.Game.TrivialRange()
    if not c.grayFixed and mine > 1 and range then
        c.grayFixed = true
        local gray = ns.GrayLevel()
        if level and level > gray and level <= mine - range - 1 then
            level = math.max(1, gray)
            c.level = level
        end
    end
    return level
end

local function inLog(questID)
    for _, q in ipairs(ns.Quests()) do
        if q.questID == questID then return q end
    end
end

-- All text of a quest (objectives, summary, description), lowercased, to find the
-- items it asks for by name; plus the item ids of its usable quest item.
local function questNeeds(q, text, ids)
    if C_QuestLog and C_QuestLog.GetQuestObjectives then
        for _, o in ipairs(C_QuestLog.GetQuestObjectives(q.questID) or {}) do
            if o.text then text[#text + 1] = o.text end
        end
    end
    local prev = C_QuestLog and C_QuestLog.GetSelectedQuest and C_QuestLog.GetSelectedQuest()
    if C_QuestLog and C_QuestLog.SetSelectedQuest then
        C_QuestLog.SetSelectedQuest(q.questID)
    elseif SelectQuestLogEntry then
        SelectQuestLogEntry(q.index)
    end
    if GetQuestLogQuestText then
        local desc, objectives = GetQuestLogQuestText(q.index)
        text[#text + 1] = desc or ""
        text[#text + 1] = objectives or ""
    end
    if C_QuestLog and C_QuestLog.SetSelectedQuest then C_QuestLog.SetSelectedQuest(prev or 0) end
    if GetQuestLogSpecialItemInfo then
        local link = GetQuestLogSpecialItemInfo(q.index)
        local id = link and tonumber(link:match("item:(%d+)"))
        if id then ids[id] = true end
    end
end

local function needsOf(quests)
    local text, ids = {}, {}
    for _, q in ipairs(quests) do questNeeds(q, text, ids) end
    return lower(table.concat(text, "\n")), ids
end

local function needed(item, blob, ids)
    if ids[item.itemID] then return true end
    return item.name ~= "" and blob:find(lower(item.name), 1, true) ~= nil
end

---- Bags ----------------------------------------------------------------------

local function lastBag()
    return NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
end

local function slotInfo(bag, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local i = C_Container.GetContainerItemInfo(bag, slot)
        if not i then return nil end
        return i.itemID, i.hyperlink, i.stackCount, i.isLocked, i.iconFileID, i.itemName
    end
    local icon, count, locked, _, _, _, link, _, _, id = GetContainerItemInfo(bag, slot)
    return id, link, count, locked, icon
end
ns.SlotInfo = slotInfo

local function numSlots(bag)
    if C_Container and C_Container.GetContainerNumSlots then
        return C_Container.GetContainerNumSlots(bag) or 0
    end
    return GetContainerNumSlots(bag) or 0
end

local function questInfo(bag, slot)
    if C_Container and C_Container.GetContainerItemQuestInfo then
        local q = C_Container.GetContainerItemQuestInfo(bag, slot)
        if q then return q.isQuestItem, q.questID, q.isActive end
        return
    end
    if GetContainerItemQuestInfo then return GetContainerItemQuestInfo(bag, slot) end
end

local function classOf(itemID)
    local getInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local _, _, _, _, _, classID = getInstant(itemID)
    return classID
end

local function questDone(questID)
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
        return C_QuestLog.IsQuestFlaggedCompleted(questID)
    end
    return IsQuestFlaggedCompleted and IsQuestFlaggedCompleted(questID)
end

-- Free slots every item fits in: a quiver or a soul bag takes no quest item.
local function freeSlots()
    local get = (C_Container and C_Container.GetContainerNumFreeSlots) or GetContainerNumFreeSlots
    local free = 0
    for bag = 0, lastBag() do
        local n, family = get(bag)
        if (family or 0) == 0 then free = free + (n or 0) end
    end
    return free
end
ns.FreeSlots = freeSlots

local function sellPrice(itemID)
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not getInfo then return 0 end
    return select(11, getInfo(itemID)) or 0
end

-- A quest item players trade (the organs of the Blasted Lands beasts): not bound, and the
-- auction brings more than a vendor pays.
local AH_CUT = 0.05
local function sellsAtAuction(itemID)
    local price = ns.AuctionPrice(itemID)
    if not price or price * (1 - AH_CUT) <= sellPrice(itemID) then return false end
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local bind = getInfo and select(14, getInfo(itemID))
    return bind ~= 1 and bind ~= 4
end

-- Whether bit `id` (1-based) is set in a race or class mask; 0 means everyone. Masks pass
-- 2^32 on Forever, past what bit.band takes, so this uses plain arithmetic.
local function hasBit(mask, id)
    if not mask or mask == 0 or not id then return true end
    return math.floor(mask / 2 ^ (id - 1)) % 2 == 1
end

-- A race mask with every original race of the player's side is a quest for that whole side:
-- the new races WoW Forever added (none of the data's bits) take it too.
local SIDE_RACES = { Horde = { 2, 5, 6, 8 }, Alliance = { 1, 3, 4, 7 } }
local function raceFits(mask)
    local race = select(3, UnitRace("player"))
    if hasBit(mask, race) then return true end
    local all = SIDE_RACES[UnitFactionGroup and UnitFactionGroup("player") or ""]
    if not all then return false end
    for _, r in ipairs(all) do if not hasBit(mask, r) then return false end end
    return true
end

-- A quest the player can still take: not done, not closed by a quest they did, and open
-- to their race, class and level.
local function canTake(questID)
    local q = data().quest[questID]
    if not q or questDone(questID) then return false end
    if not raceFits(q[2]) then return false end
    if not hasBit(q[3], select(3, UnitClass("player"))) then return false end
    if q[4] > 0 and (UnitLevel("player") or 1) > q[4] then return false end
    for _, other in ipairs(q[5] or {}) do
        if questDone(other) then return false end
    end
    return true
end

-- The bank's containers while the bank is open.
local function bankBags() return ns.atBank and ns.AllBankBags() or {} end
ns.BankBags = bankBags

-- Quest items in the bags (and the bank while it is open):
-- { bag, slot, itemID, link, name, count, icon, starts, bank }.
local function bagQuestItems()
    local out = {}
    local bags, bank = {}, {}
    for bag = 0, lastBag() do bags[#bags + 1] = bag end
    for _, bag in ipairs(bankBags()) do bags[#bags + 1] = bag; bank[bag] = true end
    for _, bag in ipairs(bags) do
        for slot = 1, numSlots(bag) do
            local id, link, count, _, icon, name = slotInfo(bag, slot)
            if id then
                local isQuestItem, startsQuest = questInfo(bag, slot)
                if classOf(id) == ITEM_CLASS_QUEST or isQuestItem or startsQuest then
                    name = name or (link and link:match("%[(.-)%]")) or ""
                    out[#out + 1] = { bag = bag, slot = slot, itemID = id, link = link, name = name,
                                      count = count or 1, icon = icon, starts = startsQuest, bank = bank[bag] }
                end
            end
        end
    end
    return out
end

---- Plan ----------------------------------------------------------------------

-- Quests at or below maxLevel, except the kinds the player protects. A quest that an
-- item started is hard to take again, so it starts unticked; a quest in a chain gets a mark.
-- opts.zone keeps only the quests of that quest log zone. A failed quest is planned at any
-- level (unless the player locked it), since it cannot be finished. Up to the gray level only
-- gray quests are meant, so one the quest log does not show in gray stays.
function ns.PlanQuests(maxLevel, opts)
    opts = opts or {}
    local out = {}
    local D = data()
    local failed = db().offerFailed ~= false
    local onlyGray = maxLevel <= math.max(1, ns.GrayLevel())
    for _, q in ipairs(ns.Quests()) do
        local inZone = not opts.zone or q.zone == opts.zone
        local why = protectedBy(q)
        if inZone and failed and q.state == "failed" and why ~= "locked" then
            q.warn = "TAG_FAILED"
            q.checked = true
            out[#out + 1] = q
        elseif inZone and q.level > 0 and q.level <= maxLevel and not why
            and not (onlyGray and ns.Game.QuestIsGray(q.questID) == false) then
            if D.itemStart[q.questID] then
                q.warn = "TAG_ITEM"
            elseif D.chain[q.questID] then
                q.warn = "TAG_CHAIN"
            end
            q.checked = q.warn ~= "TAG_ITEM"
            out[#out + 1] = q
        end
    end
    -- Zones in quest log order, then by level inside a zone.
    table.sort(out, function(a, b)
        if a.zoneOrder ~= b.zoneOrder then return a.zoneOrder < b.zoneOrder end
        if a.level ~= b.level then return a.level < b.level end
        return a.title < b.title
    end)
    return out
end

-- Where a quest starts: "NPC name (zone)", or nil when the data does not know.
function ns.WhereToTake(questID)
    local D = data()
    local g = D.start and D.giver and D.start[questID] and D.giver[D.start[questID]]
    if not g then return nil end
    local zone = g[2] and g[2] > 0 and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(g[2])
    if zone and zone ~= "" then return L.WHERE:format(g[1], zone) end
    return g[1]
end

-- The planned quests grouped by zone, in plan order: { { name, quests = {...} }, ... }.
function ns.Zones(planned)
    local out, byName = {}, {}
    for _, q in ipairs(planned or {}) do
        local z = byName[q.zone]
        if not z then
            z = { name = q.zone, quests = {} }
            byName[q.zone] = z
            out[#out + 1] = z
        end
        z.quests[#z.quests + 1] = q
    end
    return out
end

-- Quest items that only the planned quests need, or no quest at all. Each item
-- lists the planned quests that need it (links). Quests outside the plan stay,
-- so their items are never offered. Items the player kept before stay out, and so do
-- items for a quest above maxLevel the player can still take. Returns the plan and
-- the items kept for such quests.
function ns.PlanItems(planned, maxLevel)
    if not maxLevel then
        maxLevel = 0
        for _, q in ipairs(planned or {}) do maxLevel = math.max(maxLevel, q.level) end
    end
    local D = data()
    local inPlan = {}
    for _, q in ipairs(planned or {}) do
        local text, ids = {}, {}
        questNeeds(q, text, ids)
        q.blob, q.ids = lower(table.concat(text, "\n")), ids
        inPlan[q.questID] = true
    end
    local staying, logged = {}, {}
    for _, q in ipairs(ns.Quests(true)) do
        logged[q.questID] = true
        if not inPlan[q.questID] then staying[#staying + 1] = q end
    end
    -- What the data says about an item: a quest in the log that stays needs it, or a
    -- quest above the level still to take; else the planned quests that need it.
    local function fromData(it)
        local future
        for _, qid in ipairs(D.need[it.itemID] or {}) do
            if logged[qid] then
                if not inPlan[qid] then return "stays" end
            elseif not future then
                local q = D.quest[qid]
                -- a quest without a level of its own (0 or less) goes by the player's
                if q and (q[1] > maxLevel or q[1] <= 0) and canTake(qid) then future = qid end
            end
        end
        return future and "future"
    end
    local keepBlob, keepIds = needsOf(staying)
    local keep = db().keep

    local out, future = {}, {}
    for _, it in ipairs(bagQuestItems()) do
        local protected = GulliToolkit and GulliToolkit.IsProtected and GulliToolkit.IsProtected(it.itemID)
        -- Without its name (not loaded yet) nothing can say that no quest needs it.
        if it.name == "" and not it.starts then
            if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(it.itemID) end
        elseif not PERMANENT[it.itemID] and not D.keep[it.itemID] and not keep[it.itemID] and not protected then
            it.links = {}
            local known = not it.starts and fromData(it)
            if known == "future" then
                future[#future + 1] = it
            elseif it.starts then
                if questDone(it.starts) then
                    it.why = "WHY_DONE"
                    out[#out + 1] = it
                end
            elseif not known and not needed(it, keepBlob, keepIds) then
                local wants = {}
                for _, qid in ipairs(D.need[it.itemID] or {}) do wants[qid] = true end
                for _, q in ipairs(planned or {}) do
                    if wants[q.questID] or needed(it, q.blob, q.ids) then it.links[#it.links + 1] = q end
                end
                it.why = #it.links > 0 and "WHY_ABANDONED" or "WHY_NO_QUEST"
                out[#out + 1] = it
            end
            it.checked = not (it.why and sellsAtAuction(it.itemID))
            if not it.checked then it.why = "WHY_AUCTION" end
        end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out, future
end

-- An item goes only when the player ticked it and every quest it is for goes too.
function ns.ItemGoes(it)
    if not it.checked then return false end
    for _, q in ipairs(it.links or {}) do
        if not q.checked then return false end
    end
    return true
end

---- Run -----------------------------------------------------------------------

-- False when the game will not let this quest go, or aims at another one.
local function abandon(q)
    if C_QuestLog and C_QuestLog.SetAbandonQuest then
        if C_QuestLog.CanAbandonQuest and not C_QuestLog.CanAbandonQuest(q.questID) then return false end
        local prev = C_QuestLog.GetSelectedQuest and C_QuestLog.GetSelectedQuest()
        C_QuestLog.SetSelectedQuest(q.questID)
        C_QuestLog.SetAbandonQuest()
        local aimed = not C_QuestLog.GetAbandonQuest or C_QuestLog.GetAbandonQuest() == q.questID
        if aimed then C_QuestLog.AbandonQuest() end
        if prev and prev ~= q.questID then C_QuestLog.SetSelectedQuest(prev) end
        return aimed
    elseif AbandonQuest then
        local now = inLog(q.questID)
        if not now then return false end
        SelectQuestLogEntry(now.index)
        SetAbandonQuest()
        AbandonQuest()
        return true
    end
    return false
end

-- The preview may be minutes old. What still goes of its items now: ticked, not protected
-- since, and not needed by a quest that stays, also one taken after the preview.
local function stillGoes(quests, items)
    local going, staying, logged = {}, {}, {}
    for _, q in ipairs(quests or {}) do if q.checked then going[q.questID] = true end end
    for _, q in ipairs(ns.Quests(true)) do
        if not going[q.questID] then
            staying[#staying + 1] = q
            logged[q.questID] = true
        end
    end
    local blob, ids = needsOf(staying)
    local need = data().need
    return function(it)
        if not ns.ItemGoes(it) then return false end
        if GulliToolkit and GulliToolkit.IsProtected and GulliToolkit.IsProtected(it.itemID) then return false end
        if it.starts then return true end
        for _, qid in ipairs(need[it.itemID] or {}) do if logged[qid] then return false end end
        return not needed(it, blob, ids)
    end
end

local function useItem(bag, slot)
    if C_Container and C_Container.UseContainerItem then
        C_Container.UseContainerItem(bag, slot)
    else
        UseContainerItem(bag, slot)
    end
end

local function cursorItemID()
    local kind, id = GetCursorInfo()
    if kind == "item" then return id end
end

local function pickup(bag, slot)
    if C_Container and C_Container.PickupContainerItem then
        C_Container.PickupContainerItem(bag, slot)
    else
        PickupContainerItem(bag, slot)
    end
end

-- Runs from the OK click. DeleteCursorItem is restricted: the game allows one call per
-- hardware event and blocks the next (ADDON_ACTION_BLOCKED), so each OK deletes at most
-- one item; abandons and sales are not restricted and all go at once. The game confirms
-- a delete later, so the cursor can still show the item right after DeleteCursorItem:
-- clear it and go on. ns.Leftover tells afterwards what is still there for the next OK.
-- With a merchant open, an item that has a price is sold instead.
-- Returns the quests, the item stacks it tried to delete and the stacks it sold.
local SAME_RUN = 120

function ns.Run(quests, items)
    if InCombatLockdown() then
        ns.Print(L.IN_COMBAT)
        return 0, 0, 0
    end
    ClearCursor()
    local abandoned, deleted, sold = 0, 0, 0
    local now = time and time() or 0
    -- The clicks of one cleaning add up to one last cleaning.
    local prev = charDB().last
    local last = (prev and prev.time and now - prev.time <= SAME_RUN and prev.items) and prev
        or { quests = {}, items = {} }
    last.time = now
    local before = #last.quests + #last.items
    local goes = stillGoes(quests, items)
    local stuck = {} -- quests the game keeps: their items stay with them
    for _, q in ipairs(quests or {}) do
        local there = q.checked and inLog(q.questID)
        if there and not abandon(q) then
            stuck[q.questID] = true
        elseif there then
            abandoned = abandoned + 1
            last.quests[#last.quests + 1] = q.title
            last.where = last.where or {}
            last.where[#last.quests] = ns.WhereToTake(q.questID)
        end
    end
    local function free(it)
        for _, q in ipairs(it.links or {}) do if stuck[q.questID] then return false end end
        return true
    end
    local first, fresh
    for _, it in ipairs(items or {}) do
        if goes(it) and free(it) then
            local id, _, _, locked = slotInfo(it.bag, it.slot)
            local here = id == it.itemID and not locked
            if here and PH.AtMerchant() and not it.bank and sellPrice(it.itemID) > 0 then
                useItem(it.bag, it.slot)
                sold = sold + 1
                last.items[#last.items + 1] = it.name
            elseif here then
                first = first or it
                if not it.tried then fresh = fresh or it end
            end
        end
    end
    -- An item the game refused once goes to the back, so it never holds up the rest.
    local it = fresh or first
    if it then
        it.tried = true
        pickup(it.bag, it.slot)
        if cursorItemID() == it.itemID then
            DeleteCursorItem()
            deleted = 1
            last.items[#last.items + 1] = it.name
        end
        if GetCursorInfo() then ClearCursor() end
    end
    if #last.quests + #last.items > before then charDB().last = last end
    return abandoned, deleted, sold
end

-- How many ticked items a run would still delete (not sell): one OK each.
function ns.ToDelete(items)
    local n = 0
    for _, it in ipairs(items or {}) do
        if ns.ItemGoes(it) and not (PH.AtMerchant() and not it.bank and sellPrice(it.itemID) > 0) then
            n = n + 1
        end
    end
    return n
end

-- What is still there of a plan after a run: ticked quests still in the log and
-- ticked items still in their slot.
function ns.Leftover(quests, items)
    local q2, i2 = {}, {}
    local goes = stillGoes(quests, items)
    for _, q in ipairs(quests or {}) do
        if q.checked and inLog(q.questID) then q2[#q2 + 1] = q end
    end
    for _, it in ipairs(items or {}) do
        if goes(it) and slotInfo(it.bag, it.slot) == it.itemID then i2[#i2 + 1] = it end
    end
    return q2, i2
end

---- Setup ---------------------------------------------------------------------

-- When the log is nearly full, say once in the chat how many old quests a cleaning would
-- abandon. Only a hint: nothing goes without the window.
local hinted = false
local function logHint()
    local n, max = #ns.Quests(), ns.MaxQuests()
    if max - n > 2 then
        hinted = false
        return
    end
    local level = ns.SavedLevel()
    if hinted or not level then return end
    local count = 0
    for _, q in ipairs(ns.PlanQuests(level)) do
        if q.checked then count = count + 1 end
    end
    if count > 0 then
        hinted = true
        ns.Print(L.LOG_FULL:format(n, max, count))
    end
end
ns.LogHint = logHint

-- Why the cleaner keeps or offers a quest item, for its tooltip: { key, text } or nil for
-- an item that is not a quest item. Built once per quest log or bag change.
local function buildVerdicts()
    local D = data()
    local quests = ns.Quests(true)
    local logged = {}
    for _, q in ipairs(quests) do logged[q.questID] = q end
    local per = {}
    for _, q in ipairs(quests) do
        local text, ids = {}, {}
        questNeeds(q, text, ids)
        per[#per + 1] = { q = q, blob = lower(table.concat(text, "\n")), ids = ids }
    end
    ns.verdicts = { per = per, logged = logged, D = D }
    return ns.verdicts
end

function ns.ItemVerdict(itemID, name)
    if not itemID then return nil end
    local starts
    local D = data()
    if classOf(itemID) ~= ITEM_CLASS_QUEST and not D.need[itemID] then return nil end
    local keep = db().keep
    local protected = GulliToolkit and GulliToolkit.IsProtected and GulliToolkit.IsProtected(itemID)
    if PERMANENT[itemID] or D.keep[itemID] or keep[itemID] or protected then return { "TT_KEPT" } end
    local v = ns.verdicts or buildVerdicts()
    for _, qid in ipairs(D.need[itemID] or {}) do
        if v.logged[qid] then return { "TT_NEEDED", v.logged[qid].title } end
    end
    local it = { itemID = itemID, name = name or "" }
    for _, e in ipairs(v.per) do
        if needed(it, e.blob, e.ids) then return { "TT_NEEDED", e.q.title } end
    end
    for _, qid in ipairs(D.need[itemID] or {}) do
        if canTake(qid) then
            local t = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(qid)
            return { "TT_LATER", t or ("#" .. qid) }
        end
    end
    if it.name == "" then return nil end -- not loaded yet, so nobody knows
    return { sellsAtAuction(itemID) and "WHY_AUCTION" or "TT_OFFER" }
end
