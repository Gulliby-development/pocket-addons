-- Pocket Combat: what a fight needs on a handheld's screen: cooldowns, the player's own effects, the power, the
-- swing and a fight timer. The class rules are in Rules\ (ns.Rules); this file feeds them the game's events.
-- It only reads the game and draws; it never casts.
local ADDON, ns = ...
ns.DEFAULTS = { cooldowns = true, swing = true, timer = true, resource = true, points = true, procs = true, missing = true, cards = true,
    copies = 3 }
ns.KEEP = 5 -- seconds the fight's time stays after the fight
ns.FIGHT_MAX = 3600 -- a saved fight older than this is not this fight

-- In a fight the game hands back values an addon may not read
function ns.Secret(v) return issecretvalue ~= nil and issecretvalue(v) == true end
function ns.Num(v)
    if ns.Secret(v) or type(v) ~= "number" then return nil end
    if v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end
function ns.Str(v) if ns.Secret(v) or type(v) ~= "string" or v == "" then return nil end return v end

-- The saved variables as the file has them, which may be broken or old
function ns.Mend(db)
    if type(db) ~= "table" then db = {} end
    for k, d in pairs(ns.DEFAULTS) do if type(db[k]) ~= type(d) then db[k] = d end end
    local c = ns.Num(db.copies)
    db.copies = c and c >= 1 and c <= 9 and math.floor(c) or ns.DEFAULTS.copies
    if type(db.places) ~= "table" then db.places = {} end
    if type(db.fight) ~= "table" or not ns.Num(db.fight.at) then db.fight = nil end
    if type(db.errors) ~= "table" then db.errors = {} end
    if type(db.last) ~= "table" then db.last = nil end
    db.next = nil -- the next-step square of 0.2.8 is gone (the owner's word: not on a handheld)
    for i = #db.errors, 1, -1 do
        local e = db.errors[i]
        if type(e) ~= "table" or type(e.text) ~= "string" or not ns.Num(e.n) then table.remove(db.errors, i) end
    end
    while #db.errors > ns.ERRORS_MAX do table.remove(db.errors) end
    return db
end

-- What went wrong, kept in the saved variables (newest first, a repeat counts up), so a fault on a handheld with no
-- error window can be read afterwards. One part that fails never stops the others.
ns.ERRORS_MAX = 12
function ns.Fail(where, err)
    local db = ns.db
    if type(db) ~= "table" or type(db.errors) ~= "table" then return end
    local text = ns.Secret(err) and "hidden" or tostring(err):sub(1, 300)
    for i, e in ipairs(db.errors) do
        if e.where == where and e.text == text then
            e.n, e.at = e.n + 1, time()
            table.insert(db.errors, 1, table.remove(db.errors, i))
            return
        end
    end
    table.insert(db.errors, 1, { where = where, text = text, n = 1, at = time() })
    while #db.errors > ns.ERRORS_MAX do table.remove(db.errors) end
end
-- Runs fn; an error goes to the list and gives false
function ns.Try(where, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then ns.Fail(where, err) end
    return ok, err
end

local frame, handlers = CreateFrame("Frame"), {}
function ns.On(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        if not C_EventUtils or not C_EventUtils.IsEventValid or C_EventUtils.IsEventValid(event) then pcall(frame.RegisterEvent, frame, event) end
    end
    table.insert(handlers[event], fn)
end
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" and ... ~= ADDON then return end
    for _, fn in ipairs(handlers[event] or {}) do ns.Try(event, fn, ...) end
end)
ns.On("ADDON_LOADED", function()
    PocketCombatDB = ns.Mend(PocketCombatDB)
    ns.db = PocketCombatDB
end)

---- Who plays
function ns.Class() local _, class = UnitClass("player") return ns.Str(class) end
-- The tab with the most points of the talents that are on now. With two sets of talents the game's GetSpecializationInfo
-- tells of the first set, so the points come from the active set itself, as the game's talent window counts them.
local TAB = { [26] = 1, [256] = 2, [257] = 3, [594] = 1, [267] = 2, [184] = 3, [50] = 1, [163] = 2, [51] = 3, [253] = 1, [38] = 2, [39] = 3,
    [613] = 1, [56] = 2, [78] = 3, [375] = 1, [373] = 2, [374] = 3, [237] = 1, [8] = 2, [6] = 3, [355] = 1, [354] = 2, [593] = 3, [574] = 1, [134] = 2, [573] = 3 } -- skill line -> tab
function ns.ActiveTab()
    local S, T = C_SpecializationInfo, C_Traits
    if not (S and S.GetActiveSpecGroup and S.GetCombatConfigIDForSpecGroup and T and T.GetConfigInfo and T.GetGroupDisplayInfoByTreeID and T.GetGroupCurrencyInfo) then return nil end
    local ok, best = pcall(function()
        local id = S.GetCombatConfigIDForSpecGroup(S.GetActiveSpecGroup())
        local info, tab, most = id and T.GetConfigInfo(id), nil, 0
        for _, tree in ipairs(info and info.treeIDs or {}) do
            local tabs, groups = {}, {}
            for i, shown in ipairs(T.GetGroupDisplayInfoByTreeID(tree) or {}) do
                groups[#groups + 1], tabs[shown.groupID] = shown.groupID, TAB[shown.skillLineID] or i
            end
            for _, g in ipairs(#groups > 0 and T.GetGroupCurrencyInfo(id, groups) or {}) do
                local spent = 0
                for _, c in ipairs(g.currencyInfos or {}) do spent = spent + (c.spent or 0) end
                if spent > most and tabs[g.traitNodeGroupID] then tab, most = tabs[g.traitNodeGroupID], spent end
            end
        end
        return tab
    end)
    return ok and best or nil
end
-- The number of the active set, for the calls that take it.
function ns.ActiveGroup()
    local S = C_SpecializationInfo
    local ok, n = pcall(function() return S.GetActiveSpecGroup() end)
    return ok and type(n) == "number" and n or nil
end
local function tabPoints(i)
    if C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo then
        local ok, _, _, _, _, _, _, points = pcall(C_SpecializationInfo.GetSpecializationInfo, i, false, false, nil, nil, ns.ActiveGroup())
        if ok and ns.Num(points) then return points end
    end
    if GetTalentTabInfo then
        local ok, _, _, c, _, e = pcall(GetTalentTabInfo, i)
        if ok then return ns.Num(c) or ns.Num(e) end
    end
end
local main -- false: nothing spent yet
function ns.MainTab()
    if main == nil then
        local best, most = ns.ActiveTab() or false, 0
        for i = 1, best and 0 or 3 do local p = tabPoints(i) or 0 if p > most then best, most = i, p end end
        main = best
    end
    return main or nil
end
function ns.Retribution() return ns.Class() == "PALADIN" and ns.MainTab() == 3 end
local function known(id)
    local ok, yes = pcall(function() return IsPlayerSpell and IsPlayerSpell(id) or C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(id) end)
    return ok and yes == true
end
-- The spell the character casts for a rank 1 id: WoW Forever keeps the ranks apart, and the name gives the known one
function ns.KnownSpell(id)
    local name = C_Spell and C_Spell.GetSpellName and ns.Str(C_Spell.GetSpellName(id))
    local info = name and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
    local mine = type(info) == "table" and ns.Num(info.spellID)
    if mine and known(mine) then return mine end
    if known(id) then return id end
end

---- The class rules: every event they ask for is handed on, each in a pcall, since the game may hide what it sends
local R = ns.Rules
local G = R.Game
ns.On("PLAYER_LOGIN", function()
    local class = ns.Class()
    if not class then return end
    -- a class without rules of its own yet still has its swings, and a paladin the seal
    if not R.CLASSES[class] then R.Class(class, { timers = {}, trees = {} }) end
    G.pref = ns.db
    G.Start(class)
end)
ns.seen = { swings = 0 } -- what this fight told, for the note of the last fight (Block.lua)
for _, e in ipairs(R.EVENTS) do
    if e == "PLAYER_SWING" then
        ns.On(e, function(span, kind, ...)
            ns.seen.swings, ns.seen.swing = ns.seen.swings + 1, (ns.Secret(span) and "hidden" or type(span)) .. "," .. (ns.Secret(kind) and "hidden" or type(kind))
            -- a swing told without its hand is the main hand's
            if ns.Num(span) and not ns.Secret(kind) and kind == nil then kind = 0 end
            ns.Try("rules " .. e, G.OnEvent, e, span, kind, ...)
        end)
    else
        ns.On(e, function(...) ns.Try("rules " .. e, G.OnEvent, e, ...) end)
    end
end
ns.On("PLAYER_DEAD", function() R.Swings.Clear() end)
-- The tree the rules have for the character now, nil without one
function ns.Tree()
    local class = ns.Class()
    return class and R.Tree(class, ns.MainTab(), G.Form()) or nil
end

---- The fight's time: from the moment the fight starts, kept a few seconds after it, found again after a reload
ns.fight = {}
local function redraw() if ns.Refresh then ns.Refresh() end end
ns.On("PLAYER_REGEN_DISABLED", function()
    ns.fight.start, ns.fight.stop = GetTime(), nil
    ns.db.fight = { at = time() }
    redraw()
end)
ns.On("PLAYER_REGEN_ENABLED", function()
    if ns.fight.start and not ns.fight.stop then ns.fight.stop = GetTime() end
    ns.db.fight = nil
    redraw()
    C_Timer.After(ns.KEEP + .1, redraw)
end)
ns.On("PLAYER_ENTERING_WORLD", function()
    main = nil
    local fighting = InCombatLockdown() or UnitAffectingCombat and UnitAffectingCombat("player") == true
    if fighting and not ns.fight.start then
        local ago = ns.db.fight and time() - ns.db.fight.at
        ns.fight.start, ns.fight.stop = GetTime() - (ago and ago >= 0 and ago < ns.FIGHT_MAX and ago or 0), nil
        if not ns.db.fight then ns.db.fight = { at = time() } end
    elseif not fighting then ns.db.fight = nil end
    redraw()
end)
for _, e in ipairs({ "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED", "TRAIT_CONFIG_UPDATED", "ACTIVE_TALENT_GROUP_CHANGED" }) do
    ns.On(e, function() main = nil redraw() end)
end
function ns.Fighting() return ns.fight.start ~= nil and ns.fight.stop == nil end
-- Seconds of the fight to show now, nil once it is over for a while
function ns.FightTime(now)
    local f = ns.fight
    if not f.start then return nil end
    if f.stop and now - f.stop >= ns.KEEP then return nil end
    return math.max(0, (f.stop or now) - f.start)
end
function ns.Clock(seconds) seconds = math.floor(seconds) return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60) end
