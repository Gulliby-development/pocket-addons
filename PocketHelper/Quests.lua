local _, ns = ...
-- Takes quests, hands them in and walks through single lines of talk.

local AGAIN = 20 -- seconds before the same quest or line is tried again (full bags, a refusal)
local tried = {}
local function once(key)
    if tried[key] and GetTime() - tried[key] < AGAIN then return false end
    tried[key] = GetTime()
    return true
end
local function known(id) return type(id) == "number" and id > 0 and not ns.Secret(id) end

local function logFull()
    local Q = C_QuestLog
    if not (Q.GetNumQuestLogEntries and Q.GetMaxNumQuestsCanAccept) then return false end
    local _, have = Q.GetNumQuestLogEntries()
    return type(have) == "number" and have >= (Q.GetMaxNumQuestsCanAccept() or 40)
end
local told = {}
local function tell(id, text)
    if told[id] then return end
    told[id] = true
    ns.Print(text)
end
-- Quests worth taking unseen. Gray ones give next to nothing, repeatable ones never end.
local function wanted(q) return known(q.questID) and not q.isTrivial and not q.repeatable and not ns.EVENT_QUESTS[q.questID] end

local function quests(active, available, takeActive, takeAvailable)
    for _, q in ipairs(active) do
        if q.isComplete and known(q.questID) and once("in" .. q.questID) then takeActive(q) return true end
    end
    for _, q in ipairs(available) do
        if wanted(q) then
            if logFull() then tell("full", "журнал заданий полон") return false end
            if once("take" .. q.questID) then takeAvailable(q) return true end
        end
    end
    return false
end

local function talk()
    if IsInInstance() then return end -- a line there may start a boss
    local options = C_GossipInfo.GetOptions() or {}
    local o = options[1]
    if #options ~= 1 or #(C_GossipInfo.GetAvailableQuests() or {}) > 0 then return end
    for _, q in ipairs(C_GossipInfo.GetActiveQuests() or {}) do if q.isComplete then return end end
    if o.status and o.status ~= 0 or not known(o.gossipOptionID) then return end
    if once("say" .. o.gossipOptionID) then C_GossipInfo.SelectOption(o.gossipOptionID) end
end

ns.On("GOSSIP_SHOW", function()
    local G = C_GossipInfo
    if ns.Does("quests") and quests(G.GetActiveQuests() or {}, G.GetAvailableQuests() or {},
        function(q) G.SelectActiveQuest(q.questID) end, function(q) G.SelectAvailableQuest(q.questID) end) then return end
    if ns.Does("gossip") then talk() end
end)

-- An NPC with quests and no talk lists them by number.
ns.On("QUEST_GREETING", function()
    if not ns.Does("quests") then return end
    local active, available = {}, {}
    for i = 1, GetNumActiveQuests() or 0 do
        local _, complete = GetActiveTitle(i)
        active[i] = { index = i, isComplete = complete, questID = GetActiveQuestID and GetActiveQuestID(i) or i }
    end
    for i = 1, GetNumAvailableQuests() or 0 do
        local trivial, _, repeatable, _, id = GetAvailableQuestInfo(i)
        available[i] = { index = i, isTrivial = trivial, repeatable = repeatable, questID = id }
    end
    quests(active, available, function(q) SelectActiveQuest(q.index) end, function(q) SelectAvailableQuest(q.index) end)
end)

ns.On("QUEST_DETAIL", function()
    local id = GetQuestID()
    if not ns.Does("quests") or not known(id) then return end
    if ns.EVENT_QUESTS[id] then return tell(id, "это задание начинается сразу (сопровождение или событие): прими его, когда будешь готов") end
    if C_QuestLog.IsQuestTrivial and C_QuestLog.IsQuestTrivial(id) then return end
    if QuestFlagsPVP and QuestFlagsPVP() then return tell(id, "это задание включает PvP: решай сам") end
    AcceptQuest()
end)
ns.On("QUEST_ACCEPT_CONFIRM", function()
    -- Someone of the group starts an escort: the way to have it too.
    -- With the pad the game's window has the buttons and would stay: one press of A there does the same.
    if ns.Does("quests") and ConfirmAcceptQuest and not ns.PadStyle() then
        ConfirmAcceptQuest()
        ns.HidePopup("QUEST_ACCEPT")
    end
end)
local function costs() return (GetQuestMoneyToGet and GetQuestMoneyToGet() or 0) > 0 end
local function mine(id) return known(id) and C_QuestLog.GetLogIndexForQuestID(id) ~= nil end
ns.On("QUEST_PROGRESS", function()
    -- A quest that is not in the log is a trade of goods, which is the player's choice.
    if ns.Does("quests") and IsQuestCompletable() and not costs() and mine(GetQuestID()) then CompleteQuest() end
end)

-- With several rewards the choice is always the player's.
local function complete()
    if not ns.Does("quests") or costs() then return end
    local n = GetNumQuestChoices()
    if n <= 1 then GetQuestReward(n) end
end
ns.On("QUEST_COMPLETE", function()
    local id = GetQuestID()
    if mine(id) then complete() end
end)
