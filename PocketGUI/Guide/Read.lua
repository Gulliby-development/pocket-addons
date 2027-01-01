-- What Polestar's guide says now, in our own small form. Polestar (GPL-3.0, by its authors) stays an addon of its
-- own: we only ask it. Its documented call (Polestar.API.GetProgressSnapshot) has the steps and counts but not every
-- line's words, so the words come from the calls its own window draws with, each asked for and guarded: a version
-- without one of them costs a line its words, never an error.
local _, ns = ...
local HG = ns.HG
local G = {}
ns.Guide = G
HG.Guide = G

G.L = HG.Texts("guide")

-- Polestar's own table, or nil
function G.P()
    local p = _G.Polestar
    if type(p) == "table" and type(p.API) == "table" and p.API.version == 1 and type(p.Engine) == "table" then return p end
end
-- Asks one of its functions; nil when it is missing or fails
function G.Ask(t, name, ...)
    local fn = type(t) == "table" and t[name]
    if type(fn) ~= "function" then return end
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a, b, c end
end

-- The pause on our plate is Polestar's hide: the arrow, the line, the pins and its buttons go together, it follows the
-- quests meanwhile, and a reload keeps it. Its own pause leaves things on the map and ends by itself after a while.
function G.CanHide()
    local P = G.P()
    return P ~= nil and (type(P.SetHidden) == "function" or type(P.Bindings) == "table" and type(P.Bindings.Hide) == "function")
end
function G.Hide(hide)
    local P = G.P()
    if not P or (G.Ask(P, "Hidden") and true or false) == hide then return end
    if type(P.SetHidden) == "function" then G.Ask(P, "SetHidden", hide) else G.Ask(P.Bindings, "Hide") end
end

-- The picture of a goal by its verb
local I = "Interface\\Icons\\"
local QUEST = "Interface\\GossipFrame\\"
local PIC = { accept = QUEST .. "AvailableQuestIcon", turnin = QUEST .. "ActiveQuestIcon", kill = I .. "Ability_DualWield", collect = I .. "INV_Misc_Bag_08", buy = I .. "INV_Misc_Coin_02",
    train = I .. "INV_Misc_Book_09", trainskill = I .. "INV_Misc_Book_09", getfp = I .. "Ability_Mount_Wyvern_01", fly = I .. "Ability_Mount_Wyvern_01", hearth = I .. "INV_Misc_Rune_01",
    sethome = I .. "INV_Misc_Rune_01", use = I .. "INV_Misc_Gear_01", interact = I .. "INV_Misc_Gear_01", talk = QUEST .. "GossipGossipIcon", ["goto"] = I .. "INV_Misc_Map_01",
    level = I .. "Spell_Holy_BorrowedTime", equip = I .. "INV_Chest_Chain_05", complete = I .. "INV_Misc_Note_01" }
G.PIC, G.ANY = PIC, I .. "INV_Misc_Note_01"

local function num(v) return HG.Num(v) end
local function clean(s) -- colours and pictures of Polestar's own look away; ours come from the state
    s = HG.Str(s)
    if not s then return end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|[TA].-|[ta]", ""):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    return s ~= "" and s or nil
end
G.Clean = clean

local function words(P, goal)
    local text = clean(G.Ask(P.UI, "PlainGoalText", goal)) or clean(goal.text)
    if text then return text end
    local quest = num(goal.quest)
    return clean(goal.subject) or clean(goal.npcName) or quest and C_QuestLog and C_QuestLog.GetTitleForQuestID and clean(C_QuestLog.GetTitleForQuestID(quest)) or nil
end

-- A question of Polestar's that waits: { text, answer = fn(yes) }; without `answer` only its own window takes it
local function asks(P)
    local E = P.Engine
    local quest, _, more = G.Ask(E, "GroupQuestion")
    if num(quest) then return { text = clean(type(more) == "table" and more.text) or G.L.ASK_GROUP, answer = function(yes) G.Ask(E, "AnswerGroup", quest, yes and "do" or "skip") end } end
    local d = G.Ask(E, "DungeonQuestion")
    if type(d) == "table" and num(d.map) then return { text = G.L.ASK_DUNGEON:format(clean(d.name) or "?"), answer = function(yes) G.Ask(E, "ChooseDungeon", d.map, yes and true or false) end } end
    if G.Ask(E, "PendingRouteChoice") or G.Ask(E, "LostQuestion") then return { text = G.L.ASKS } end
end

-- state: "none" (no Polestar), "hidden" (Polestar's own hide: no arrow, no line, no pins), "away" (its full window
-- shows), "paused" (Polestar's own pause; again = it runs under the hide too), "pick" (no guide),
-- "ended", "step". A step: at, total, live, title, place, goals = { { i, text, cur, max, pic, now, tick, ticked } }, more, done,
-- note, next, others, names (all who wait at the step), share (0..1), undo, asks
function G.View()
    local P = G.P()
    if not P then return { state = "none" } end
    local E, UI = P.Engine, P.UI
    if G.Ask(P, "Hidden") then return { state = "hidden", again = G.Ask(P, "Paused") and true or nil } end
    if G.Ask(P, "Get", "ui.shown") then return { state = "away" } end
    if G.Ask(P, "Paused") then return { state = "paused" } end
    local guide = G.Ask(E, "GetGuide")
    if type(guide) ~= "table" then return { state = "pick" } end
    local v = { asks = asks(P), guide = clean(guide.title), undo = G.Ask(E, "GetSkipUndo") ~= nil }
    local at = num(G.Ask(E, "GetStepIndex"))
    local step = at and G.Ask(E, "GetStepView", at, true)
    if type(step) ~= "table" or type(step.goals) ~= "table" then v.state = "ended" return v end
    v.state, v.index = "step", at
    v.at = num(G.Ask(UI, "StepNo", at)) or at
    v.total = num(G.Ask(UI, "StepTotal")) or num(G.Ask(E, "GetStepCount")) or v.at
    v.live = num(G.Ask(E, "GetLiveStep")) == at
    v.share = v.total > 0 and HG.Clamp((v.at - 1) / v.total, 0, 1) or 0

    -- one person or place at a time, as in Polestar's own window
    local groups = type(step.groups) == "table" and step.groups or {}
    local current = num(step.current)
    local focus = num(step.focus) or current and step.goals[current] and num(step.goals[current].group)
    local group = focus and groups[focus]
    v.title = clean(group and group.name) or clean(step.title) or v.guide
    v.goals, v.done, v.more = {}, 0, 0
    local others, seen = {}, {}
    for i, goal in ipairs(step.goals) do
        local s = goal.status
        if not (goal.folded or goal.header or s == "na" or s == "skipped") then
            local mine = not group or goal.group == focus
            if s == "done" then if mine then v.done = v.done + 1 end
            elseif mine then
                local p = type(goal.progress) == "table" and goal.progress or {}
                local text = words(P, goal)
                if text then
                    v.goals[#v.goals + 1] = { i = i, text = text, cur = num(p.cur), max = num(p.max), pic = PIC[goal.t] or G.ANY, now = i == current,
                        tick = goal.manual == true, optional = goal.optional == true }
                end
            else
                local name = clean(groups[goal.group] and groups[goal.group].name)
                if name and not seen[name] then seen[name] = true others[#others + 1] = name end
            end
        end
    end
    v.note = clean(step.note)
    if v.live and num(group and group.map) and C_Map and C_Map.GetBestMapForUnit then
        local here = num(C_Map.GetBestMapForUnit("player"))
        if here and here ~= group.map then v.place = clean(G.Ask(UI, "MapName", group.map)) end
    end
    if others[1] then v.next, v.others, v.names = others[1], #others - 1, others
    elseif v.live then
        local snap = G.Ask(P.API, "GetProgressSnapshot")
        local up = type(snap) == "table" and snap.schemaVersion == 1 and type(snap.upcoming) == "table" and snap.upcoming[1]
        v.next, v.others = up and clean(up.title) or nil, 0
    end
    return v
end

-- Inside a dungeon or a raid: what Polestar's "Quests here" has (its Dungeons.Run.Model), as plain lines for our plate.
-- nil outside, without a quest for the place, when the player switched Polestar's dungeon tracker off or hid Polestar.
-- { name, done, total, lines = { { kind = "loot" | "quest" | "goal" | "ready", text, boss, count } } }: what a dead boss
-- just dropped first, then the open quests with what is left of them, then the ones ready to hand in
function G.Dungeon()
    local P = G.P()
    if not P or G.Ask(P, "Hidden") or G.Ask(P, "Get", "trackers.dungeon.enabled") == false then return end
    local m = type(P.Dungeons) == "table" and G.Ask(P.Dungeons.Run, "Model")
    if type(m) ~= "table" then return end
    local d, ready = { name = clean(m.name) or "", done = 0, total = 0, lines = {} }, {}
    local function add(kind, text, boss, count) if text then d.lines[#d.lines + 1] = { kind = kind, text = text, boss = clean(boss), count = count } end end
    for _, e in ipairs(type(m.loot) == "table" and m.loot or {}) do if type(e) == "table" then add("loot", clean(e.itemName), e.boss) end end
    for _, q in ipairs(type(m.quests) == "table" and m.quests or {}) do
        local title = type(q) == "table" and clean(q.title)
        if title then
            d.total = d.total + 1
            if q.done then d.done = d.done + 1 ready[#ready + 1] = title
            else
                add("quest", title)
                for _, o in ipairs(type(q.objectives) == "table" and q.objectives or {}) do
                    if type(o) == "table" and not o.done then
                        local cur, max = num(o.cur), num(o.max)
                        add("goal", clean(o.text), o.boss, max and (max > 1 or cur) and (cur or 0) .. "/" .. max or nil)
                    end
                end
            end
        end
    end
    for _, title in ipairs(ready) do add("ready", title) end
    return d.lines[1] and d or nil
end
-- Its own floating window of the same steps aside while our plate shows it. It is not switched off: then Polestar would
-- also take the run's quest item from its button, and its full window would lose the list.
local stands, hooked = false, {}
local function floating() return _G.PolestarDungeonTracker end
function G.DungeonWindow(ours)
    local P = G.P()
    local T = P and type(P.UI) == "table" and P.UI.DungeonTracker
    local was = stands
    stands = ours
    if type(T) ~= "table" then return end
    local function away() local w = floating() if stands and type(w) == "table" and w.IsShown and w:IsShown() then w:Hide() end end
    if type(T.Refresh) == "function" and not hooked[T] then
        hooked[T] = true
        hooksecurefunc(T, "Refresh", away) -- it builds and shows its window there
    end
    if ours then away() elseif was then G.Ask(T, "Refresh") end
end

---------------------------------------------------------------------------
-- Polestar's own settings we change: the player's value is kept and comes back, like a game setting of HG.CVar
function G.Put(path, value)
    local P, kept = G.P(), HG.DB("guide").kept
    if not P or type(P.Get) ~= "function" or type(P.Set) ~= "function" then return end
    local now = G.Ask(P, "Get", path)
    if type(kept[path]) ~= "table" then kept[path] = { own = now } end
    kept[path].set = value
    if now ~= value then pcall(P.Set, path, value) end
end
local function same(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for k, v in pairs(a) do if b[k] ~= v then return false end end
    return true
end
function G.Back(path)
    local P, kept = G.P(), HG.DB("guide").kept
    local k = kept[path]
    if not P or type(k) ~= "table" then return end
    -- a value the player changed since stays
    if same(G.Ask(P, "Get", path), k.set) then pcall(P.Set, path, k.own) end
    kept[path] = nil
end
