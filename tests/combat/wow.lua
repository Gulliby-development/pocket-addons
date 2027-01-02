-- A fake WoW Forever client with only what Pocket Combat asks of the game. In a fight it hides what the game hides.
local W = { frames = {}, now = 1000, timers = {}, class = "PALADIN", tab = 3, combat = false, known = {}, names = {}, auras = {},
    sw = 1024, sh = 768, secret = {}, target = false, buffs = {}, power = 40, resting = false }
local SECRET = setmetatable({}, { __tostring = function() return "<secret>" end })
W.SECRET = SECRET
local function region()
    local o = { shown = true, scripts = {} }
    return setmetatable(o, { __index = function(_, k) if not tostring(k):find("^[A-Z]") then return nil end
        return function() return nil end
    end })
end
function CreateFrame(kind, name, parent)
    local f = region()
    f.kind = kind
    f.Show = function(s) s.shown = true end
    f.Hide = function(s) s.shown = false end
    f.SetShown = function(s, v) s.shown = v and true or false end
    f.IsShown = function(s) return s.shown end
    f.SetScript = function(s, k, fn) s.scripts[k] = fn end
    f.RegisterEvent = function(s, e) s.events = s.events or {} s.events[e] = true end
    f.GetWidth, f.GetHeight = function() return W.sw end, function() return W.sh end
    f.SetScale = function(s, v) s.scale = v end
    f.SetSize = function(s, w, h) s.w, s.h = w, h end
    f.SetPoint = function(s, ...) s.point = { ... } end
    f.SetCooldown = function(s, at, span) s.cooldown = { at, span } end
    f.SetCooldownFromDurationObject = function(s, d) s.duration = d end
    f.Clear = function(s) s.duration = nil end
    f.SetMinMaxValues = function(s, a, b) s.max = b end
    f.SetValue = function(s, v) s.value = v end
    f.SetAlpha = function(s, v) s.alpha = v end
    f.SetStatusBarColor = function(s, r, g, b) s.color = { r, g, b } end
    -- the game's aura container: it keeps the groups it is given and draws by itself
    f.AddAuraGroup = function(s, key, filter, o) s.groups = s.groups or {} s.groups[#s.groups + 1] = { key = key, filter = filter, o = o } end
    f.SetUnit = function(s, u) s.unit = u end
    local function sub()
        local r = region()
        r.SetText = function(s, t) s.text = t end
        r.SetTexture = function(s, t) s.texture = t end
        r.SetFont = function(s, font, size) s.font, s.size = font, size return true end
        r.SetShown = function(s, v) s.shown = v and true or false end
        r.SetColorTexture = function(s, r1, g, b, a) s.color = { r1, g, b, a } end
        r.SetTextColor = function(s, r1, g, b) s.color = { r1, g, b } end
        r.SetDesaturated = function(s, v) s.grey = v and true or false end
        return r
    end
    f.CreateTexture, f.CreateFontString = sub, sub
    W.frames[#W.frames + 1] = f
    if name then _G[name] = f end
    return f
end
UIParent = CreateFrame("Frame")
function W.Fire(event, ...)
    for _, f in ipairs(W.frames) do
        if f.events and f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end
-- Time passes: timers run and the shown frames get their OnUpdate
function W.Run(seconds)
    local stop = W.now + seconds
    while W.now < stop do
        local step = math.min(.1, stop - W.now)
        W.now = W.now + step
        for i = #W.timers, 1, -1 do
            local t = W.timers[i]
            if t.at <= W.now then table.remove(W.timers, i) t.fn() end
        end
        for _, f in ipairs(W.frames) do if f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f, step) end end
    end
    W.now = stop
end
C_Timer = { After = function(s, fn) W.timers[#W.timers + 1] = { at = W.now + s, fn = fn } end }
GetTime = function() return W.now end
time = function() return 1766500000 + math.floor(W.now) end
issecretvalue = function(v) return v == SECRET end
GetLocale = function() return W.locale or "enUS" end
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
InCombatLockdown = function() return W.combat end
UnitAffectingCombat = function() return W.combat end
UnitClass = function() return W.class, W.class, 1 end
UnitExists = function() return W.target end
UnitCanAttack = function() return W.target end
UnitIsDead = function() return false end
IsResting = function() return W.resting end
-- the power is hidden in a fight; a status bar takes it all the same
UnitPower = function() return W.combat and SECRET or W.power end
UnitPowerMax = function() return W.combat and SECRET or 100 end
C_AddOns = { IsAddOnLoaded = function() return true end }
AnchorUtil = { FlowDirection = { Right = 1, Up = 2 } }
C_EventUtils = { IsEventValid = function(e) return e ~= "TRAIT_CONFIG_UPDATED" end }
C_SpecializationInfo = { GetSpecializationInfo = function(t) return nil, nil, nil, nil, nil, nil, W.tab == t and 10 or 0 end }
IsPlayerSpell = function(id) return W.known[id] == true end
C_Spell = {
    GetSpellName = function(id) return W.names[id] end,
    GetSpellInfo = function(name) for id, n in pairs(W.names) do if n == name and W.known[id] then return { spellID = id, name = n } end end end,
    GetSpellTexture = function(id) return "icon" .. id end,
    -- the game hands out a cooldown it draws itself; its numbers are hidden
    GetSpellCooldownDuration = function(id) return { spell = id } end,
    GetSpellCooldown = function() return W.combat and SECRET or { startTime = 0, duration = 0 } end,
    -- usable is plain in a fight too; a spell that waits for its moment says no until then
    IsSpellUsable = function(id) if W.unusable and W.unusable[id] then return false, false end return true, false end,
    IsSpellInRange = function() return true end,
}
C_UnitAuras = { GetPlayerAuraBySpellID = function(id)
    if W.combat or W.hideAuras then return SECRET end
    return W.auras[id]
end, GetAuraDataBySpellName = function(unit, name)
    if W.combat or W.hideAuras then return SECRET end
    return unit == "player" and W.buffs[name] or nil
end }
function W.Enter(fight) W.combat = fight if fight then W.Fire("PLAYER_REGEN_DISABLED") else W.Fire("PLAYER_REGEN_ENABLED") end end
function W.Cast(id) W.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", id) end
function W.Swing(span, kind) W.Fire("PLAYER_SWING", span or 3, kind or 0) end
-- before(ns) runs once the files are in and before the character logs in
function W.Load(before)
    local ns = {}
    for line in io.lines("PocketCombat/PocketCombat.toc") do
        local file = line:match("^([^#].-%.lua)%s*$")
        if file then assert(loadfile("PocketCombat/" .. file:gsub("\\", "/")))("PocketCombat", ns) end
    end
    if before then before(ns) end
    W.Fire("ADDON_LOADED", "PocketCombat")
    W.Fire("PLAYER_LOGIN")
    W.Fire("PLAYER_ENTERING_WORLD", true, false)
    return ns
end
return W
