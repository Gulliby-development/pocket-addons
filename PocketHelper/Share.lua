local _, ns = ...
-- Shares the quests of this place with the group: of the dungeon the player is in, else of the zone.

local GAP, RETRY, ROUNDS = 2, 8, 3 -- seconds between two quests, before asking a busy one again
local S = {}
ns.Share = S
local run -- the sharing that goes on

local function members()
    local out = {}
    for i = 1, 4 do if UnitExists("party" .. i) then out[#out + 1] = "party" .. i end end
    return out
end
local function same(a, b) return type(a) == "string" and type(b) == "string" and a ~= "" and a == b end
local function areaName(id) return C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(id) end

-- The dungeon with this instance id or name.
local function dungeon(map, name)
    for _, d in ipairs(ns.DungeonQuests) do
        if d.map and d.map == map then return d end
        for _, area in ipairs(d.areas) do if same(areaName(area), name) then return d end end
    end
end
-- Where the player is: { name, dungeon }.
function S.Place()
    if IsInInstance() then
        local name, _, _, _, _, _, _, map = GetInstanceInfo()
        return { name = name or "", dungeon = dungeon(map, name) }
    end
    return { name = GetRealZoneText() or "" }
end
function S.PlaceOf(map, name) return { name = name, dungeon = dungeon(map, name) } end

-- The quests of the log that belong there and that somebody in the group lacks.
function S.Quests(place)
    local Q, out, head = C_QuestLog, {}, nil
    local onMap, group = {}, members()
    if not place.dungeon and C_Map and C_Map.GetBestMapForUnit and Q.GetQuestsOnMap then
        local map = C_Map.GetBestMapForUnit("player")
        for _, q in ipairs(map and Q.GetQuestsOnMap(map) or {}) do if q.questID then onMap[q.questID] = true end end
    end
    local names = { [place.name] = true }
    for _, area in ipairs(place.dungeon and place.dungeon.areas or {}) do names[areaName(area) or ""] = true end
    names[""] = nil
    for i = 1, Q.GetNumQuestLogEntries() or 0 do
        local q = Q.GetInfo(i)
        if q and q.isHeader then head = q.title
        elseif q and q.questID and not q.isHidden then
            local id = q.questID
            local here = names[head or ""] or onMap[id] or place.dungeon and place.dungeon.quests:find(" " .. id .. " ", 1, true)
            if here and Q.IsPushableQuest(id) then
                local lacks = #group == 0
                for _, unit in ipairs(group) do if not Q.IsUnitOnQuest(unit, id) then lacks = true end end
                if lacks then out[#out + 1] = { id = id, title = q.title or tostring(id) } end
            end
        end
    end
    return out
end

local function push(id)
    local Q = C_QuestLog
    local was = Q.GetSelectedQuest and Q.GetSelectedQuest()
    Q.SetSelectedQuest(id)
    QuestLogPushQuest()
    if was and was ~= 0 and was ~= id then Q.SetSelectedQuest(was) end
end
ns.PushQuest = push

local function step(r)
    if run ~= r then return end
    local q = table.remove(r.list, 1)
    if q and #members() > 0 then
        r.now, r.done = q, r.done + 1
        push(q.id)
        ns.Refresh()
        return C_Timer.After(GAP, function() step(r) end)
    end
    -- Somebody still had another quest's page open: those once more, a little later.
    if #r.busy > 0 and r.round < ROUNDS and #members() > 0 then
        r.round, r.list, r.busy, r.now, r.done = r.round + 1, r.busy, {}, nil, 0
        r.all = #r.list
        return C_Timer.After(RETRY, function() step(r) end)
    end
    run = nil
    ns.Print("задания розданы" .. (#r.busy > 0 and (", не успели принять: " .. #r.busy) or ""))
    ns.Refresh()
end
function S.Start(place)
    if run then return end
    if not IsInGroup() then S.note = "Ты не в группе: делиться не с кем" return ns.Refresh() end
    place = place or S.Place()
    local list = S.Quests(place)
    if #list == 0 then S.note = "Нечем делиться: " .. place.name return ns.Refresh() end
    S.note = nil
    run = { list = list, all = #list, done = 0, round = 1, busy = {} }
    ns.Print(("делюсь заданиями (%s): %d"):format(place.name, #list))
    step(run)
end
function S.Status()
    if run then return ("Делюсь заданиями: %d из %d"):format(run.done, run.all) end
    return S.note
end
-- For the key under Options > Keybindings.
function PocketHelper_Share()
    S.Start()
    if S.note then ns.Print(S.note) S.note = nil end
end
BINDING_NAME_POCKETHELPER_SHARE = "Поделиться заданиями этого места"

local busyLine
ns.On("CHAT_MSG_SYSTEM", function(msg)
    if not run or not run.now or ns.Secret(msg) then return end
    busyLine = busyLine or type(ERR_QUEST_PUSH_BUSY_S) == "string"
        and ERR_QUEST_PUSH_BUSY_S:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%d?%$?s", ".+") or "^$"
    if msg:find(busyLine) and run.busy[#run.busy] ~= run.now then run.busy[#run.busy + 1] = run.now end
end)
