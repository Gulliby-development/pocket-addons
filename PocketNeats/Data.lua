-- What the game's own damage meter (C_DamageMeter) knows. In a fight its amounts are hidden from
-- addons: they may only be handed on to a bar or a text, in the order the game gives them.
local ADDON, ns = ...
local L = ns.Words
local PN = ns.PN
local D = {}
PN.D = D
local API = C_DamageMeter

-- Our key -> the game's type, the tab's word, what one row's number means
PN.TYPES = {
    DamageDone = { id = 0, name = L.T_DAMAGE },
    HealingDone = { id = 2, name = L.T_HEALING },
    DamageTaken = { id = 7, name = L.T_TAKEN },
    Interrupts = { id = 5, name = L.T_INTERRUPTS, count = true },
    Dispels = { id = 6, name = L.T_DISPELS, count = true },
    Deaths = { id = 9, name = L.T_DEATHS, count = true },
}
D.OVERALL, D.CURRENT = 0, 1
D.LEAD, D.TAIL = 2, .7 -- seconds before and after the fight whose hits still belong to it
D.clock = {}           -- session id -> seconds by our own clock: the game's may run on between two pulls

function D.Ready()
    if not API or not API.GetCombatSessionFromType then return false end
    if not API.IsDamageMeterAvailable then return true end
    local ok, yes = pcall(API.IsDamageMeterAvailable)
    return ok and yes ~= false
end
local function ask(fn, ...)
    if not D.Ready() or not fn then return nil end
    local ok, a = pcall(fn, ...)
    if ok and not PN.Secret(a) and type(a) == "table" then return a end
end

-- The fights the game keeps, the newest first: { id, name, sec }
function D.Fights(max)
    local out = {}
    local list = ask(API and API.GetAvailableCombatSessions) or {}
    for i = #list, 1, -1 do
        local s = list[i]
        local id = type(s) == "table" and PN.Num(s.sessionID)
        if id then
            out[#out + 1] = { id = id, name = PN.Str(s.name) or L.FIGHT, sec = D.clock[id] or PN.Num(s.durationSeconds) }
            if max and #out >= max then break end
        end
    end
    return out
end

-- where: a session id, "now" or "all"
function D.Session(where, key)
    local t = PN.TYPES[key].id
    if where == "all" then return ask(API and API.GetCombatSessionFromType, D.OVERALL, t) end
    if where == "now" then return ask(API and API.GetCombatSessionFromType, D.CURRENT, t) end
    return ask(API and API.GetCombatSessionFromID, where, t)
end
function D.Spells(where, key, guid, creature)
    local t = PN.TYPES[key].id
    if where == "all" then return ask(API and API.GetCombatSessionSourceFromType, D.OVERALL, t, guid, creature) end
    if where == "now" then return ask(API and API.GetCombatSessionSourceFromType, D.CURRENT, t, guid, creature) end
    return ask(API and API.GetCombatSessionSourceFromID, where, t, guid, creature)
end

local function list(session, field)
    local l = session and session[field]
    return not PN.Secret(l) and type(l) == "table" and l or {}
end
D.List = list

-- The players of a fight once its numbers are readable: rows by amount, my place. nil while hidden.
function D.Players(where, key)
    local s = D.Session(where, key)
    if not s then return nil, "none" end
    local rows = {}
    local sec = D.clock[where]
    for _, src in ipairs(list(s, "combatSources")) do
        local n = PN.Num(src.totalAmount)
        if not n then return nil, "hidden" end
        local row = { name = PN.Str(src.name) or "?", class = PN.Str(src.classFilename), amount = n,
            rate = sec and sec > 0 and n / sec or PN.Num(src.amountPerSecond) or 0, me = src.isLocalPlayer == true, guid = PN.Str(src.sourceGUID),
            creature = PN.Num(src.sourceCreatureID) }
        rows[#rows + 1] = row
    end
    return D.Rank(rows, sec or PN.Num(s.durationSeconds))
end
function D.Rank(rows, sec)
    local total, mine = 0, nil
    table.sort(rows, function(a, b) if a.amount ~= b.amount then return a.amount > b.amount end return a.name < b.name end)
    for _, row in ipairs(rows) do total = total + row.amount end
    for i, row in ipairs(rows) do
        row.place, row.share = i, total > 0 and row.amount / total or 0
        if row.me then mine = row end
    end
    return { rows = rows, total = total, mine = mine, max = rows[1] and rows[1].amount or 0, sec = sec }
end

function D.SpellInfo(id)
    if not id or id <= 0 then return L.WEAPON_HIT, 135641 end
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
    local icon = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)
    return PN.Str(name) or L.ABILITY .. id, icon or 134400
end
-- Biggest first, with each one's share
local function shares(rows)
    local total = 0
    table.sort(rows, function(a, b) if a.amount ~= b.amount then return a.amount > b.amount end return a.name < b.name end)
    for _, row in ipairs(rows) do total = total + row.amount end
    for _, row in ipairs(rows) do row.share = total > 0 and row.amount / total or 0 end
    return rows
end
-- What one player did it with, the biggest first; one line per spell name (the game keeps ranks apart)
function D.Breakdown(where, key, player)
    if not player or not player.guid then return {} end
    local s = D.Spells(where, key, player.guid, player.creature)
    local rows, by, sec = {}, {}, D.clock[where]
    for _, sp in ipairs(list(s, "combatSpells")) do
        local n = PN.Num(sp.totalAmount)
        if n and n > 0 then
            local name, icon = D.SpellInfo(PN.Num(sp.spellID))
            local who = PN.Str(sp.creatureName)
            if who == "" then who = nil end
            local k = name .. "\0" .. (who or "")
            local row = by[k]
            if not row then
                row = { key = k, name = name, icon = icon, who = who, amount = 0, rate = 0 }
                by[k] = row
                rows[#rows + 1] = row
            end
            row.amount, row.rate = row.amount + n, row.rate + (sec and sec > 0 and n / sec or PN.Num(sp.amountPerSecond) or 0)
        end
    end
    return shares(rows)
end

---------------------------------------------------------------------------
-- The fight that runs and the one that ended
-- Alone a fight is counted by ourselves, from the hits our numbers show (Host.lua hands them over): the
-- game's session may hold the pull before, and in a fight it hides its amounts. Afterwards the game's
-- numbers mend ours, but only when they clearly are this fight.
D.fight = nil      -- { start, group, elite, name, mobs, own, spells, hidden }
D.reading = nil    -- a fight that ended and waits for the game's numbers
D.last = nil       -- the ended one: { where, sec, amount, rate, spells, elite, name, mobs, group, data, at }
D.base = nil       -- what the newest session held when it was last read: { id, sums by guid, spells by key }
local loose = {}   -- hits of the last moment before a fight: the blow that began it

local ELITE = { elite = true, rareelite = true, worldboss = true, rare = true }
local function truth(fn, ...)
    if not fn then return false end
    local ok, v = pcall(fn, ...)
    return ok and not PN.Secret(v) and v and true or false
end
-- Whom we fight: the first mob's name (an elite's before any other) and how many there were
local function lookAtTarget()
    local f = D.fight
    if not f or not truth(UnitExists, "target") or truth(UnitIsDead, "target")
        or not truth(UnitCanAttack, "player", "target") then return end
    local name, guid = PN.Str(UnitName("target")), PN.Str(UnitGUID("target"))
    local ok, class = pcall(UnitClassification, "target")
    class = ok and PN.Str(class)
    local fighting = truth(UnitAffectingCombat, "target")
    local elite = class and ELITE[class] or false
    if name and (not f.name or fighting and not f.sure or elite and fighting and not f.elite) then
        f.name, f.sure = name, fighting
    end
    if elite and fighting then f.elite = true end
    if fighting and guid and not f.seen[guid] then f.seen[guid], f.mobs = true, f.mobs + 1 end
end
D.LookAtTarget = lookAtTarget

local function add(f, h)
    f.own = f.own + h.n
    local s = f.spells[h.name]
    if not s then
        s = { key = h.name, name = h.name, icon = h.icon, amount = 0 }
        f.spells[h.name] = s
    end
    s.amount, s.icon = s.amount + h.n, s.icon or h.icon
end
local function ownSpells(f)
    local rows, sec = {}, D.Sec(f)
    for _, s in pairs(f.spells) do
        rows[#rows + 1] = { key = s.key, name = s.name, icon = s.icon or 134400, amount = s.amount,
            rate = sec > 0 and s.amount / sec or 0 }
    end
    return shares(rows)
end
-- One hit of mine with a readable amount
function D.Hit(name, n, icon)
    n = PN.Num(n)
    if not n or n <= 0 then return end
    local now, f = GetTime(), D.fight
    local h = { at = now, name = PN.Str(name) or L.HIT, n = n, icon = icon }
    if f then return add(f, h) end
    f = D.tail
    if f and now - f.stop <= D.TAIL then   -- the killing blow may come after the end
        add(f, h)
        if D.last and D.last.fight == f and not D.last.where then D.Publish(f) end
        return
    end
    loose[#loose + 1] = h
    while loose[1] and now - loose[1].at > D.LEAD do table.remove(loose, 1) end
end
-- A hit of mine whose amount the game hides: our own sum has a hole
function D.HiddenHit() if D.fight then D.fight.hidden = true end end

function D.Sec(f) return math.max(1, (f.stop or GetTime()) - f.start) end
-- Can our own sum stand for the fight
function D.Counted(f) return PN.NumbersOn() and not f.hidden and not f.group end
-- The fight to draw as running: also the one just ended, while nothing of it can be read yet
function D.Now() return D.fight or D.reading and not D.reading.published and D.reading or nil end

function D.Begin()
    local now = GetTime()
    if D.reading then D.Note() D.skipped = true end
    D.reading, D.tail = nil, nil
    local f = { pause = D.ended and now - D.ended or nil, start = now, group = PN.InGroup(), own = 0, spells = {}, seen = {}, mobs = 0 }
    D.fight = f
    for _, h in ipairs(loose) do
        if now - h.at <= D.LEAD then f.start = math.min(f.start, h.at) add(f, h) end
    end
    loose = {}
    lookAtTarget()
    if D.Changed then D.Changed("start") end
end

-- My damage in the running fight as the game counts it, for a text or a bar only: it is hidden while we fight.
-- Third answer: its session probably began with the pull before, so the sum is of both. The game hides its list of
-- sessions in a fight too, so this goes by the pause between the two pulls: how long a one it still joined is learned.
D.join = 6
function D.Live()
    local s = D.Session("now", "DamageDone")
    for _, src in ipairs(list(s, "combatSources")) do
        local ok, me = pcall(function() return src.isLocalPlayer == true end)
        if ok and me and src.totalAmount ~= nil then
            local pause = D.fight and D.fight.pause
            return src.totalAmount, src.amountPerSecond, pause ~= nil and pause <= D.join
        end
    end
end

-- The newest session as the game gives it, and remembered for the next fight
local function newest()
    local s = D.Fights(1)[1]
    local where = s and s.id
    if not where then return end
    return where, D.Players(where, "DamageDone"), s.name
end
function D.Note()
    local where, data = newest()
    if not data then return end
    local base = { id = where, sums = {}, spells = {} }
    for _, p in ipairs(data.rows) do if p.guid then base.sums[p.guid] = p.amount end end
    for _, s in ipairs(D.Breakdown(where, "DamageDone", data.mine)) do base.spells[s.key] = s.amount end
    D.base = base
end
-- Without what the session held before this fight
local function without(rows, held, key)
    local out = {}
    for _, r in ipairs(rows) do
        r.amount = r.amount - (held[r[key]] or 0)
        if r.amount > 0 then out[#out + 1] = r end
    end
    return out
end

local function done(f, where, data, spells, name)
    local sec, was = D.Sec(f), D.last
    for _, r in ipairs(data.rows) do r.rate = r.amount / sec end
    data.sec = sec
    local amount = data.mine and data.mine.amount or 0
    local last = { fight = f, where = where, sec = sec, amount = amount, rate = amount / sec, group = f.group, elite = f.elite,
        data = data, spells = spells, name = f.name or name or L.FIGHT, mobs = f.mobs, at = GetTime() }
    if was and was.fight == f then last.at, last.shown = was.at, was.shown end
    D.last, f.published = last, true
    if D.Changed then D.Changed("done") end
end
function D.Publish(f)
    local _, class = UnitClass("player")
    done(f, nil, D.Rank({ { name = PN.Str(UnitName("player")) or L.ME, class = PN.Str(class), amount = f.own, me = true,
        guid = PN.Str(UnitGUID("player")) } }), ownSpells(f))
end

local function finish(f, tries)
    if D.reading ~= f then return end
    local where, data, name = newest()
    local spells = data and D.Breakdown(where, "DamageDone", data.mine) or {}
    local more = D.base and D.base.id == where
    if data and more then
        data = D.Rank(without(data.rows, D.base.sums, "guid"))
        spells = shares(without(spells, D.base.spells, "key"))
    end
    local mine = data and data.mine and data.mine.amount or 0
    local good = data and data.total > 0
    if good and D.Counted(f) and f.own > 0 then good = mine >= f.own * .9 and mine <= f.own * 1.25 end
    -- the game may need a moment: still hidden, or the session is not there yet
    if not good and tries < 10 then
        C_Timer.After(.3, function() PN.Safe(finish, f, tries + 1) end)
        return
    end
    D.reading = nil
    if data and data.total > 0 then
        if D.skipped then D.clock[where] = nil    -- (it may hold a fight nobody timed)
        elseif more or not D.clock[where] then D.clock[where] = (more and D.clock[where] or 0) + D.Sec(f) end
    end
    if good and f.pause and not D.skipped then
        if more then D.join = math.max(D.join, f.pause) elseif f.pause <= D.join then D.join = math.max(0, f.pause - .1) end
    end
    D.skipped = nil
    D.Note()
    if good then done(f, where, data, spells, name)
    elseif D.Changed then D.Changed("done") end
end
function D.Finish()
    local f = D.fight
    D.fight = nil
    if not f then return end
    f.stop = GetTime()
    D.ended = f.stop
    D.reading, D.tail = f, f
    if D.Counted(f) and f.own > 0 then D.Publish(f) end
    if D.Changed then D.Changed("stop") end
    PN.Safe(finish, f, 1)
end

function D.Reset()
    if API and API.ResetAllCombatSessions then pcall(API.ResetAllCombatSessions) end
end
PN.On("PLAYER_REGEN_DISABLED", D.Begin)
PN.On("PLAYER_REGEN_ENABLED", D.Finish)
PN.On("PLAYER_TARGET_CHANGED", lookAtTarget)
PN.On("ENCOUNTER_START", function(_, name)
    if not D.fight then return end
    D.fight.elite, D.fight.name = true, PN.Str(name) or D.fight.name
end)
PN.On("DAMAGE_METER_RESET", function()
    D.last, D.reading, D.base, D.tail, D.clock = nil, nil, nil, nil, {}
    if D.Changed then D.Changed("reset") end
end)
