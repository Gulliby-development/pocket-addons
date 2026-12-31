-- Pocket Combat: what a fight needs on a handheld's screen: cooldowns, the player's own effects, the power, the
-- swing and a fight timer. The class rules are in Rules\ (ns.Rules); this file feeds them the game's events.
-- It only reads the game and draws; it never casts.
local ADDON, ns = ...
ns.DEFAULTS = { cooldowns = true, swing = true, timer = true, resource = true, points = true, procs = true, missing = true,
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
    return db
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
    for _, fn in ipairs(handlers[event] or {}) do fn(...) end
end)
ns.On("ADDON_LOADED", function()
    PocketCombatDB = ns.Mend(PocketCombatDB)
    ns.db = PocketCombatDB
end)

---- Who plays
function ns.Class() local _, class = UnitClass("player") return ns.Str(class) end
local function tabPoints(i)
    if C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo then
        local ok, _, _, _, _, _, _, points = pcall(C_SpecializationInfo.GetSpecializationInfo, i)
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
        local best, most = false, 0
        for i = 1, 3 do local p = tabPoints(i) or 0 if p > most then best, most = i, p end end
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
for _, e in ipairs(R.EVENTS) do ns.On(e, function(...) pcall(G.OnEvent, e, ...) end) end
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
for _, e in ipairs({ "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED", "TRAIT_CONFIG_UPDATED" }) do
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
