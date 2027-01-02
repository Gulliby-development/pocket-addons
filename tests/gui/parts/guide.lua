-- Tests of the part "guide". The Polestar here answers in the shape of the real 0.5.1, against which the part was
-- also run (tests/gui/guide-real.lua, needs a checkout of Polestar).
local W, test, same = ...
local set, state, heard, called, where
local function goal(t, text, more) local g = { t = t, status = "active", group = 1, text = text } for k, v in pairs(more or {}) do g[k] = v end return g end
local function pole(steps)
    set, state, heard, called, where = { ["ui.shown"] = true, ["qol.hideButtonsWithGuide"] = true, ["qol.targetSimple"] = false }, { at = 1, live = 1, steps = steps }, {}, {}, { "CENTER", "CENTER", 260, -140 }
    local function call(name) return function(...) called[#called + 1] = { name, ... } end end
    Polestar = { API = { version = 1, GetProgressSnapshot = function() return { schemaVersion = 1, state = "active", upcoming = { { index = 2, title = "Дальняя застава" } } } end },
        Get = function(k) return set[k] end, Set = function(k, v) set[k] = v for _, fn in ipairs(heard) do fn(k) end end, On = function(_, fn) heard[#heard + 1] = fn end,
        Hidden = function() return state.hidden end, Paused = function() return state.paused end,
        SetHidden = function(v) state.hidden = v for _, fn in ipairs(heard) do fn("hidden") end end,
        Bindings = { Menu = call("Menu"), Pause = call("Pause") },
        UI = { PlainGoalText = function(g) return g.text end, StepNo = function(i) return i end, StepTotal = function() return 60 end, MapName = function() return "Дуротар" end },
        QoL = { Buttons = { SavedPos = function() return where end, SetPosition = function(p) if W.combat then W.blocked[#W.blocked + 1] = "buttons" end where = p end } },
        Engine = { GetGuide = function() return not state.none and { title = "Степи" } or nil end, GetStepIndex = function() return state.at end, GetStepCount = function() return #state.steps end,
            GetLiveStep = function() return state.live end, GetStepView = function(i) return state.steps[i] end, GetSkipUndo = function() return state.undo end, GroupQuestion = function() return state.group, "Торк" end,
            AimGoal = call("Aim"), ToggleGoal = call("Tick"), Skip = call("Skip"), UndoSkip = call("Undo"), Next = call("Next"), Prev = call("Prev"), LookAt = call("Look"), AnswerGroup = call("Answer") } }
end
local STEP = function() return { index = 1, title = "Перекрёсток", note = "Заргх стоит у таверны.", focus = 1, current = 1, groups = { { name = "Заргх" }, { name = "Газрог" }, { name = "Торк" } }, goals = {
    goal("accept", "Принять |cffffd100«Мясо»|r"), goal("kill", "Убить Долгонога", { progress = { cur = 2, max = 7 } }), goal("turnin", "Сдать «Набор»", { status = "skipped" }), goal("talk", "Поговорить", { manual = true }),
    goal("accept", "Принять «Воры»", { group = 2 }), goal("accept", "Принять «Набеги»", { group = 3 }), goal("accept", "Готово", { status = "done" }) } } end
local function load(db, steps)
    for _, n in ipairs({ "PocketGUIGuide", "PocketGUIQuests", "PocketGUIQuestItems" }) do _G[n] = nil end
    pole(steps or { STEP() })
    local HG = W.Load(db and { parts = { guide = db } }, function() end)
    W.Run(1.5)
    return HG, W.ns.Guide
end
local function forget() Polestar = nil end

test("guide: without Polestar nothing shows and nothing breaks", function()
    Polestar = nil
    local HG = W.Load() W.Run(2) same(HG.State("guide"), "on") same(PocketGUIGuide, nil) same(W.ns.Guide.View().state, "none")
    HG.SetPart("guide", false) HG.SetPart("guide", true)
    for _, odd in ipairs({ 5, {}, { API = { version = 2 }, Engine = {} } }) do Polestar = odd W.Load() W.Run(2) same(PocketGUIGuide, nil) end
    Polestar = { API = { version = 1 }, Engine = { GetGuide = function() error("no") end } } -- the calls are gone or fail
    W.Load() W.Run(2) same(W.ns.Guide.View().state, "pick") forget()
end)
test("guide: one person at a time, plain words, counts, who is next", function()
    local _, G = load()
    local v = G.View()
    same(v.state, "step") same(v.title, "Заргх") same(#v.goals, 3) same(v.goals[1].text, "Принять «Мясо»") same(v.goals[1].now, true)
    same(v.goals[2].cur, 2) same(v.goals[2].max, 7) same(v.goals[3].tick, true) same(v.done, 1) same(v.next, "Газрог") same(v.others, 1) same(v.total, 60) same(v.note, "Заргх стоит у таверны.")
    same(PocketGUIGuide:IsShown(), true) same(set["ui.shown"], false, "its own window folds")
    state.steps[1].goals = { goal("accept", "Принять") } same(G.View().next, "Дальняя застава", "the next step when nobody else is here")
    forget()
end)
test("guide: Polestar's own settings come back", function()
    local HG = load()
    same(set["qol.hideButtonsWithGuide"], false) same(set["nav.arrowPos"].point, "TOPLEFT") same(where[3] ~= 260, true)
    HG.SetPart("guide", false)
    same(set["ui.shown"], true) same(set["qol.hideButtonsWithGuide"], true) same(set["nav.arrowPos"], nil) same(set["qol.targetSimple"], false) same(where[3], 260) same(next(HG.DB("guide").kept), nil)
    HG.SetPart("guide", true) W.Run(1) set["qol.targetSimple"] = "his" HG.SetPart("guide", false) same(set["qol.targetSimple"], "his", "what the player changed stays")
    forget()
end)
test("guide: a second login keeps the first own values", function()
    local HG = load() local db = HG.db
    local s, w = set, where
    W.Load(db) W.Run(2) same(W.HG.DB("guide").kept["ui.shown"].own, true) same(W.HG.DB("guide").buttonsWas[1][3], 260)
    forget()
end)
test("guide: a fight changes only the plate, and what must wait waits", function()
    local HG, G = load()
    W.Fire("PLAYER_REGEN_DISABLED") W.Run(.5)
    HG.DB("guide").buttons = false HG.parts.guide.changed(HG.DB("guide")) same(where[3] ~= 260, true)
    state.steps[1].goals[2].progress.cur = 3 Polestar.Set("x", 1) W.Run(.3) same(G.View().goals[2].cur, 3)
    W.Fire("PLAYER_REGEN_ENABLED") W.Run(.5) same(where[3], 260)
    forget()
end)
test("guide: its full window and our plate take turns", function()
    local _, G = load()
    Polestar.Set("ui.shown", true) W.Run(.3) same(G.View().state, "away") same(PocketGUIGuide:IsShown(), true, "the button that folds it")
    state.hidden = true Polestar.Set("x", 1) W.Run(.3) same(G.View().state, "hidden", "hidden from Polestar's own menu") same(PocketGUIGuide:IsShown(), true) state.hidden = nil
    Polestar.Set("ui.shown", false) state.none = true Polestar.Set("x", 1) W.Run(.3) same(G.View().state, "pick") same(PocketGUIGuide:IsShown(), true)
    state.none, state.paused = nil, true same(G.View().state, "paused") state.paused = nil
    state.steps = {} same(G.View().state, "ended") Polestar.Set("x", 1) W.Run(.3)
    forget()
end)
test("guide: the two bars hide Polestar, and the plate stays to bring it back", function()
    local _, G = load()
    local f, HG = PocketGUIGuide, W.HG
    local besides = {} local real = W.ns.Map.Beside W.ns.Map.Beside = function(t) besides[#besides + 1] = t or false real(t) end
    same(f.pause:IsShown(), true) f.dots.scripts.OnClick() same(f.menu:IsShown(), true)
    for _, fight in ipairs({ false, true }) do
        if fight then W.Fire("PLAYER_REGEN_DISABLED") W.combat = true W.Run(.3) end
        f.pause.scripts.OnClick() W.Run(.3)
        same(state.hidden, true) same(G.View().state, "hidden") same(f:IsShown(), true, "the plate stays") same(f.wide:IsShown(), true)
        same(f.title:GetText(), G.L.PAUSED) same(f.wide.text:GetText(), G.L.GO_ON) same(f.used < 80, true, "small")
        for _, gone in ipairs({ "pause", "dots", "step", "prev", "next", "menu" }) do same(f[gone]:IsShown(), false, gone) end
        same(besides[#besides].list, true, "the quest list comes back under it")
        same(select(2, PocketGUIQuests:GetPoint()), f.back, "and never over it, in a fight too")
        f.wide.scripts.OnClick() W.Run(.3)
        same(state.hidden, false) same(G.View().state, "step") same(f.menu:IsShown(), false) same(besides[#besides].list, false)
    end
    W.combat = false W.Fire("PLAYER_REGEN_ENABLED") W.Run(.3)
    same(#W.blocked, 0)
    -- its own pause under the hide: one press ends both
    state.hidden, state.paused = true, true Polestar.Set("x", 1) W.Run(.3) called = {} f.wide.scripts.OnClick() same(state.hidden, false) same(called[1][1], "Pause") state.paused = nil
    -- a version with only the key binding, and one with neither
    Polestar.SetHidden, Polestar.Bindings.Hide = nil, function() state.hidden = not state.hidden end
    Polestar.Set("x", 1) W.Run(.3) f.pause.scripts.OnClick() same(state.hidden, true) G.Hide(true) same(state.hidden, true, "never turned round by a second press") W.Run(.3) f.wide.scripts.OnClick() same(state.hidden, false)
    Polestar.Bindings.Hide = nil Polestar.Set("x", 1) W.Run(.3) same(f.pause:IsShown(), false) same(f.step:IsShown(), true)
    forget()
end)
test("guide: a group question is answered on the plate", function()
    local _, G = load()
    state.group = 77 local v = G.View() same(v.asks.text ~= nil, true) v.asks.answer(false)
    same(called[#called][1], "Answer") same(called[#called][2], 77) same(called[#called][3], "skip") Polestar.Set("x", 1) W.Run(.3)
    forget()
end)
test("guide: the arrow and the buttons join the arranging mode", function()
    local HG = load()
    local x, y = HG.GuestBox("Polestar:arrow") same(x, 412) same(y, 8)
    HG.GuestMove("Polestar:arrow", 100, 60) same(set["nav.arrowPos"].x, 100) same(set["nav.arrowPos"].y, -60) same(select(6, HG.GuestBox("Polestar:arrow")), true)
    HG.GuestReset("Polestar:arrow") same(set["nav.arrowPos"].x, 412)
    HG.GuestMove("Polestar:buttons", 480, 320) same((HG.GuestBox("Polestar:buttons")), 480) HG.GuestReset("Polestar:buttons")
    forget()
end)
test("guide: broken saves", function()
    for _, db in ipairs({ { goals = "x", kept = 5, arrowAt = 3, buttonsAt = { ["4x3"] = "x" }, buttonsWas = 7 }, { kept = { ["ui.shown"] = 5 }, arrowAt = { ["4x3"] = { x = "a" } } } }) do load(db) same(PocketGUIGuide:IsShown(), true) end
    forget()
end)

test("guide: Polestar's arrow in our look: it goes see-through, ours turns and says its words, and it comes back", function()
    local G = W.Load().Guide or W.ns.Guide
    local keep = Polestar
    local a = CreateFrame("Frame") a:SetAlpha(1) a:Show()
    local function say(t) local r = CreateFrame("Frame"):CreateFontString() r:SetText(t) r.IsShown = function() return true end r.GetText = function() return t end return r end
    local angle = 0
    Polestar = { API = { version = 1 }, Engine = {}, Nav = { Sample = function() return "travel", 50, angle end, arrow = { frame = a, skinParts = { distance = say("50 yd"), label = say("|cffffffffThork|r"), eta = say("0:07") } } } }
    G.ArrowLook(true)
    same(a.alpha, 0) same(PocketGUIArrow:IsShown() and true, true)
    a:SetAlpha(.8) same(a.alpha, 0, "its own fading brings it not back")
    local r, g = G.ArrowColor(0) same(g > r, true, "green ahead") r, g = G.ArrowColor(math.pi) same(r > g, true, "red behind")
    G.ArrowLook(false) same(a.alpha, 1) same(PocketGUIArrow:IsShown() or false, false)
    Polestar = keep
end)

test("guide: the button for the step's creature is off, Polestar's macro is on and stays", function()
    local keep = Polestar
    local set = { ["qol.targetButton"] = true, ["qol.targetMacro"] = false }
    Polestar = { API = { version = 1, GetProgressSnapshot = function() end }, Engine = {}, Get = function(k) return set[k] end, Set = function(k, v) set[k] = v end, On = function() end }
    W.Load() W.Run(2)
    same(set["qol.targetButton"], false) same(set["qol.targetMacro"], true)
    W.HG.SetPart("guide", false)
    same(set["qol.targetButton"], true) same(set["qol.targetMacro"], true, "the macro stays on the bars")
    Polestar = keep
end)

test("guide: as tall as the free room under the map, and back again for the focus", function()
    local was = UnitExists
    local HG, G = load()
    local f, W_, H_ = PocketGUIGuide, UIParent:GetWidth(), UIParent:GetHeight()
    local left = W_ - 220
    f.GetScale, f.GetTop, f.GetLeft = function() return 1 end, function() return H_ - 194 end, function() return left end
    local focus = false
    UnitExists = function(u) if u == "focus" then return focus end return was(u) end
    local function look() G.Draw() return f.most end
    local free = H_ - 194 - (768 - 520)
    same(look(), free, "down to the effects over the target's box") same(f.used <= free, true)
    same(f.then_:GetText():find("Торк") ~= nil, true, "everyone who waits at the step by name")
    focus = true same(look(), math.max(222, H_ - 194 - (768 - 404)), "over the focus")
    focus = W.Secret and W.Secret(true) or true look()
    focus = false left = 100 same(look(), 222, "moved elsewhere: only what was always free") left = W_ - 220
    f.GetTop = function() end same(look(), 222, "the client does not say where it is") f.GetTop = function() return H_ - 194 end
    W.Fire("PLAYER_REGEN_DISABLED") same(look(), 222, "in a fight") W.Fire("PLAYER_REGEN_ENABLED") same(look(), free)
    UnitExists = was forget()
end)
test("guide: who had the old three goals gets six, another number stays", function()
    same(load({ goals = 3 }).DB("guide").goals, 6) same(load({ goals = 2 }).DB("guide").goals, 2) same(load({ goals = 3, roomy = true }).DB("guide").goals, 3)
    forget()
end)

local function run()
    return { name = "Тюрьма", loot = { { itemName = "Рука Декстрена", boss = "Декстрен Вард" } }, quests = {
        { id = 1, title = "Преступление", done = true, objectives = {} },
        { id = 2, title = "Бунт в Тюрьме", done = false, objectives = { { text = "Узник", cur = 4, max = 10 }, { text = "Каторжник", cur = 8, max = 8, done = true }, { text = "Голова Базила", cur = 0, max = 1, boss = "Базил Тредд" } } } } }
end
local function inside(model)
    local window = CreateFrame("Frame", "PolestarDungeonTracker") window:Hide()
    Polestar.Dungeons = { Run = { Model = function() return model[1] end } }
    Polestar.UI.DungeonTracker = { Refresh = function() window:SetShown(model[1] ~= nil and not state.hidden) end }
    return window
end
test("guide: in a dungeon the plate has Polestar's quests for it under the step, and its window steps aside", function()
    local HG, G = load()
    local f, model = PocketGUIGuide, {}
    local window = inside(model)
    f.GetScale, f.GetTop, f.GetLeft = function() return 1 end, function() return UIParent:GetHeight() - 194 end, function() return UIParent:GetWidth() - 220 end
    G.Draw() same(f.here:IsShown(), false, "outside nothing of it")
    model[1] = run()
    local d = G.Dungeon()
    same(d.done, 1) same(d.total, 2) same(#d.lines, 5) same(d.lines[1].kind, "loot") same(d.lines[2].text, "Бунт в Тюрьме") same(d.lines[3].count, "4/10") same(d.lines[4].boss, "Базил Тредд") same(d.lines[5].kind, "ready")
    G.Draw() same(f.here:IsShown(), true) same(f.here:GetText(), "Тюрьма") same(f.hereCount:GetText(), "1/2")
    same(f.title:IsShown(), true, "the step stays") same(f.title:GetText(), "Заргх") same(G.GoalShown(), true) same(f.used <= f.most, true)
    Polestar.UI.DungeonTracker.Refresh() same(window:IsShown(), false, "one window, not two")
    for _, fight in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do W.Fire(fight) W.Run(.3) same(f.here:IsShown(), true, "in a fight too") same(f.used <= f.most, true) end
    for i = 1, 30 do model[1].quests[2].objectives[i] = { text = "Узник " .. i, cur = 1, max = 9 } end
    G.Draw() same(f.used <= f.most, true, "far more than fits") same(f.hereMore:IsShown(), true) same(G.GoalShown(), true)
    state.none = true G.Draw() same(f.here:IsShown(), true, "without a guide too") state.none = nil
    set["ui.shown"] = true Polestar.Set("x", 1) W.Run(.3) same(window:IsShown(), true, "Polestar's full window has its own list") Polestar.Set("ui.shown", false) W.Run(.3) same(window:IsShown(), false)
    model[1] = nil G.Draw() same(f.here:IsShown(), false)
    model[1] = run() G.Draw() same(window:IsShown(), false)
    HG.SetPart("guide", false) same(window:IsShown(), true, "our part off: its window is back")
    PolestarDungeonTracker = nil forget()
end)
test("guide: the dungeon list: switched off in Polestar, odd answers, an older Polestar", function()
    local _, G = load()
    same(G.Dungeon(), nil)
    local model = { run() } inside(model)
    set["trackers.dungeon.enabled"] = false same(G.Dungeon(), nil) set["trackers.dungeon.enabled"] = nil
    state.hidden = true same(G.Dungeon(), nil) state.hidden = nil
    for _, odd in ipairs({ 5, {}, { quests = 3, loot = "x" }, { quests = { 5, {}, { title = "A", objectives = { 3, {} } } }, loot = { 1, {} } } }) do model[1] = odd G.Dungeon() G.Draw() end
    Polestar.Dungeons = { Run = { Model = function() error("no") end } } same(G.Dungeon(), nil) G.Draw()
    Polestar.UI.DungeonTracker = nil G.Draw()
    PolestarDungeonTracker = nil forget()
end)

test("guide: a drawing never takes a button away under the finger, and the game's unseen tracker lies under the plate", function()
    local _, G = load()
    local f, gone = PocketGUIGuide, {}
    local function watch(name, b) local hide = b.Hide b.Hide = function(s) if s:IsShown() then gone[#gone + 1] = name end hide(s) end end
    local function page(names) for _, n in ipairs(names) do same(f[n]:IsShown(), true, n) watch(n, f[n]) end end
    page({ "prev", "next", "pause", "dots", "step", "note" })
    -- the rows of the goals and the round button of one: they are the other buttons of the plate's page
    local page_ = f.prev:GetParent()
    for _, b in ipairs(W.frames) do if b:GetParent() == page_ and b.mark and b:IsShown() then watch("row", b) if b.tick:IsShown() then watch("tick", b.tick) end end end
    for _ = 1, 5 do Polestar.Set("x", 1) W.Run(.3) end
    same(table.concat(gone, " "), "", "step")
    f.dots.scripts.OnClick() gone = {} watch("menu", f.menu) G.Draw() G.Draw() same(table.concat(gone, " "), "", "menu")
    f.pause.scripts.OnClick() W.Run(.3) gone = {} watch("go on", f.wide)
    for _ = 1, 5 do Polestar.Set("x", 1) W.Run(.3) end
    same(table.concat(gone, " "), "", "paused") same(f.next:IsShown(), false)
    f.wide.scripts.OnClick() W.Run(.3) same(f.wide:IsShown(), false) same(f.next:IsShown(), true)
    same(page_:GetFrameLevel() >= 100, true, "over the tracker")
    forget()
end)
