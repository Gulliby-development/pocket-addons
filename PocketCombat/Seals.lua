-- A paladin's seal: which one is up, how long it lasts, and how many copies the swings under it left.
-- The rules follow HIVE Combat (MIT, see LICENSES.txt): in WoW Forever a swing under a seal leaves a copy of it,
-- every seal lasts 30 seconds, Judgement does not use the seal up, and a swing right after another is an extra
-- attack that leaves nothing. In a fight the game hides the player's auras, so the seal is told by the player's
-- own casts and counted by our own clock; out of a fight the aura itself is read.
local _, ns = ...
local R = { SEAL_TIME = 30, EXTRA = .3 }
ns.Seals = R
-- key -> the ranks of the seal (the spell cast and its aura); `echo` seals leave copies
R.LIST = {
    command = { echo = true, 20375, 20915, 20918, 20919, 20920 },
    righteousness = { echo = true, 20154, 21084, 20287, 20288, 20289, 20290, 20291, 20292, 20293 },
    fury = { echo = true, 1311649, 1311656, 20163, 20419, 20421, 20422, 20423 },
    justice = { echo = true, 20164 },
    light = { echo = true, 20165, 20347, 20348, 20349 },
    wisdom = { echo = true, 20166, 20356, 20357 },
    crusader = { 21082, 20162, 20305, 20306, 20307, 20308 },
    martyrdom = { 407798 },
}
local byId, byName
local function build()
    byId, byName = {}, {}
    for key, ids in pairs(R.LIST) do
        for _, id in ipairs(ids) do byId[id] = key end
        local name = C_Spell and C_Spell.GetSpellName and ns.Str(C_Spell.GetSpellName(ids[1]))
        if name then byName[name] = key end
    end
end
-- The seal a spell is, by its id, else by its name (a rank the list lacks)
function R.Of(id)
    id = ns.Num(id)
    if not id then return nil end
    if not byId then build() end
    if byId[id] then return byId[id] end
    local name = C_Spell and C_Spell.GetSpellName and ns.Str(C_Spell.GetSpellName(id))
    local key = name and byName[name]
    if key then byId[id] = key end
    return key
end

local s = {} -- seal, id, at, copies, swing
R.state = s
function R.Clear() s.seal, s.id, s.at, s.copies = nil, nil, nil, 0 end
R.Clear()
-- The player cast a spell: a seal goes up, and another seal starts its copies anew
function R.Cast(id, now)
    local key = R.Of(id)
    if not key then return false end
    if key ~= s.seal then s.copies = 0 end
    s.seal, s.id, s.at = key, id, now
    return true
end
-- A main hand swing: one more copy of the seal that is up
function R.Swing(now)
    local extra = s.swing and now - s.swing < R.EXTRA
    s.swing = now
    local key = R.Now(now)
    if extra or not key or not R.LIST[key].echo then return false end
    s.copies = s.copies + 1
    return true
end
-- The seal up now, the seconds it has left, its copies (nil for a seal that leaves none), its spell
function R.Now(now)
    if not s.seal then return nil end
    local left = R.SEAL_TIME - (now - s.at)
    if left <= 0 then R.Clear() return nil end
    return s.seal, left, R.LIST[s.seal].echo and s.copies or nil, s.id
end
-- Out of a fight the aura itself says which seal is up; a hidden answer changes nothing
function R.Read(now)
    if not (C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID) then return end
    if InCombatLockdown() then return end
    local found
    for key, ids in pairs(R.LIST) do
        for _, id in ipairs(ids) do
            local ok, a = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
            if not ok or ns.Secret(a) then return end
            if type(a) == "table" then
                local ends = ns.Num(a.expirationTime)
                if a.expirationTime ~= nil and not ends and ns.Secret(a.expirationTime) then return end
                found = { key = key, id = id, ends = ends }
            end
        end
    end
    if not found then if s.seal then R.Clear() end return end
    if found.key ~= s.seal then s.copies = 0 end
    s.seal, s.id = found.key, found.id
    if found.ends and found.ends > now then s.at = found.ends - R.SEAL_TIME elseif not s.at then s.at = now end
end
