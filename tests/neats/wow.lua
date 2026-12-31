-- A small fake client for Pocket Neats, written for it. Hidden values break on any use, like in the game.
local W = { now = 100, frames = {}, timers = {}, tickers = {}, combat = false, party = 0, addons = {}, cvars = {}, blocked = {},
    macros = {}, printed = {}, errors = {}, sessions = {}, level = 17, class = "PALADIN", binds = {} }
local function noop() end
local bad = function() error("a hidden value was used", 2) end
local HID = { __add = bad, __sub = bad, __mul = bad, __div = bad, __lt = bad, __le = bad, __concat = bad, __unm = bad,
    __mod = bad, __tostring = bad, __eq = bad, __index = bad, __newindex = bad, __call = bad }
function W.Hide(v) return setmetatable({ v }, HID) end
function W.Peek(v) return getmetatable(v) == HID and rawget(v, 1) or v end
issecretvalue = function(v) return type(v) == "table" and getmetatable(v) == HID end
canaccessvalue = function(v) return not issecretvalue(v) end

local function region()
    local r = { shown = true, scripts = {}, alpha = 1, w = 100, h = 20 }
    local own = { Show = function(s) if not s.shown then s.shown = true if s.scripts.OnShow then s.scripts.OnShow(s) end end end,
        Hide = function(s) if s.shown then s.shown = false if s.scripts.OnHide then s.scripts.OnHide(s) end end end,
        SetShown = function(s, v) if v then s:Show() else s:Hide() end end, IsShown = function(s) return s.shown end,
        IsVisible = function(s) return s.shown end, SetText = function(s, t) s.text = t end, GetText = function(s) return s.text end,
        SetFormattedText = function(s, f, ...) local a = { ... } for i = 1, #a do a[i] = W.Peek(a[i]) end
            s.text = f:format(unpack(a)) end,
        SetAlpha = function(s, a) s.alpha = a end, GetAlpha = function(s) return s.alpha end,
        SetSize = function(s, w, h) s.w, s.h = w, h end, SetWidth = function(s, w) s.w = w end, SetHeight = function(s, h) s.h = h end,
        GetWidth = function(s) return s.w end, GetHeight = function(s) return s.h end, GetStringWidth = function() return 40 end,
        SetPoint = function(s, ...) s.point = { ... } end, GetPoint = function(s) return unpack(s.point or {}) end,
        SetTexture = function(s, t) s.texture = t end, GetTexture = function(s) return s.texture end,
        SetScript = function(s, k, fn) s.scripts[k] = fn end, GetScript = function(s, k) return s.scripts[k] end,
        HookScript = function(s, k, fn) local o = s.scripts[k] s.scripts[k] = function(...) if o then o(...) end fn(...) end end,
        SetValue = function(s, v) s.value = v end, SetMinMaxValues = function(s, a, b) s.min, s.max = a, b end,
        GetLeft = function() return 60 end, GetTop = function() return 700 end, GetCenter = function() return 512, 384 end,
        GetFrameLevel = function() return 1 end, GetScale = function() return 1 end, GetEffectiveScale = function() return 1 end,
        SetFont = function() return true end, GetFont = function() return "f", 12, "" end,
        SetPropagateKeyboardInput = function(s, v) if W.combat then W.blocked[#W.blocked + 1] = "propagate" end s.prop = v end }
    return setmetatable(r, { __index = function(_, k) return own[k] or (type(k) == "string" and k:match("^[A-Z]") and noop) or nil end })
end
function CreateFrame(_, name, ...)
    local f = region()
    f.RegisterEvent = function(s, e) s.events = s.events or {} s.events[e] = true end
    f.RegisterUnitEvent = f.RegisterEvent
    f.UnregisterEvent = function(s, e) if s.events then s.events[e] = nil end end
    f.UnregisterAllEvents = function(s) s.events = nil end
    f.CreateTexture, f.CreateFontString, f.CreateLine, f.CreateMaskTexture = region, region, region, region
    f.CreateAnimationGroup = function() local g = region() g.CreateAnimation = region return g end
    f.SetAttribute = function(s, k, v) assert(not W.combat, "attribute in a fight") s.attrs = s.attrs or {} s.attrs[k] = v end
    W.frames[#W.frames + 1] = f
    if name then _G[name] = f end
    local by = ...
    if (select(2, ...) or ""):find("Secure") then
        -- a secure button and what holds it: nothing about them changes in a fight
        for _, g in ipairs({ f, by ~= UIParent and by or nil }) do
            for _, k in ipairs({ "SetPoint", "ClearAllPoints", "Show", "Hide", "SetShown", "SetSize", "SetScale", "EnableMouse", "RegisterForClicks" }) do
                local old = g[k]
                rawset(g, k, function(...) if W.combat then W.blocked[#W.blocked + 1] = k end return old(...) end)
            end
        end
    end
    return f
end
UIParent = CreateFrame("Frame") UIParent.w, UIParent.h = 1024, 768
function W.Fire(event, ...)
    if event == "PLAYER_REGEN_ENABLED" then W.combat = false end
    for i = 1, #W.frames do
        local f = W.frames[i]
        local ev, fn = rawget(f, "events") or rawget(f, "_events"), f:GetScript("OnEvent")
        if ev and ev[event] and fn then fn(f, event, ...) end
    end
    if event == "PLAYER_REGEN_DISABLED" then W.combat = true end
end
function W.Run(sec)
    local stop = W.now + sec
    while W.now < stop - 1e-6 do
        W.now = W.now + .05
        for i = #W.timers, 1, -1 do
            local t = W.timers[i]
            if t.at <= W.now then
                if t.every then t.at = t.at + t.every else table.remove(W.timers, i) end
                if not t.dead then t.fn(t) end
            end
        end
        for i = 1, #W.frames do local f = W.frames[i]
            local fn = f:GetScript("OnUpdate") if fn and f:IsVisible() then fn(f, .05) end end
    end
end
local function timer(sec, fn, every)
    local t = { at = W.now + sec, fn = fn, every = every and sec }
    t.Cancel = function(s) s.dead = true end
    t.IsCancelled = function(s) return s.dead end
    W.timers[#W.timers + 1] = t
    return t
end
C_Timer = { After = function(s, fn) timer(s, fn) end, NewTimer = function(s, fn) return timer(s, fn) end,
    NewTicker = function(s, fn) return timer(s, fn, true) end }
GetTime = function() return W.now end
debugprofilestop = function() return W.now * 1000 end
time, date = function(t) return t and os.time(t) or math.floor(1798300000 + W.now) end, os.date
InCombatLockdown = function() return W.combat end
UnitAffectingCombat = function() return W.combat end
IsInGroup, IsInRaid = function() return W.party > 0 end, function() return false end
GetNumGroupMembers = function() return W.party end
UnitLevel = function() return W.level end
UnitClass = function() return "Паладин", W.class, 2 end
UnitName = function(u) if u == "target" then return W.target and W.target.name end return "Гулли" end
UnitExists = function(u) return u == "player" or u == "target" and W.target ~= nil end
UnitClassification = function() return W.target and W.target.class or "normal" end
UnitCanAttack = function() return true end
UnitGUID = function(u) return u == "player" and "Player-1" or "Creature-0-1-1-1-55-0" end
UnitIsUnit = function(a, b) return a == b end
UnitHealth, UnitHealthMax = function() return 100 end, function() return 100 end
GetLocale = function() return os.getenv("LOCALE") or "ruRU" end
GetBindingText = function(k) return k end
GetInventoryItemID, GetInventoryItemLink = function(_, slot) return slot == 16 and W.weapon or nil end, noop
GetMacroIndexByName = function(n) return W.macros[n] and 1 or 0 end
CreateMacro = function(n, i, b) W.macros[n] = b return 121 end
print = function(...) W.printed[#W.printed + 1] = table.concat({ ... }, " ") end
geterrorhandler = function() return function(e) W.errors[#W.errors + 1] = debug.traceback(tostring(e), 2) end end
RAID_CLASS_COLORS = { PALADIN = { r = .96, g = .55, b = .73 }, WARRIOR = { r = .78, g = .61, b = .43 }, MAGE = { r = .25, g = .78, b = .92 },
    ROGUE = { r = 1, g = .96, b = .41 }, SHAMAN = { r = 0, g = .44, b = .87 }, PRIEST = { r = 1, g = 1, b = 1 }, HUNTER = { r = .67, g = .83, b = .45 } }
STANDARD_TEXT_FONT = "f"
SlashCmdList, UISpecialFrames = {}, {}
tinsert, tremove, wipe = table.insert, table.remove, function(t) for k in pairs(t) do t[k] = nil end return t end
strsplit = function(d, s) local o = {} for p in (s .. d):gmatch("(.-)" .. d) do o[#o + 1] = p end return unpack(o) end
strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
format, floor, max, min, abs, strfind, strmatch, gsub, strlower, strsub = string.format, math.floor, math.max, math.min, math.abs,
    string.find, string.match, string.gsub, string.lower, string.sub
hooksecurefunc = function(t, k, fn)
    if type(t) == "string" then t, k, fn = _G, t, k end
    local o = t[k] t[k] = function(...) local r = { o(...) } fn(...) return unpack(r) end
end
AbbreviateNumbers = function(v) return issecretvalue(v) and W.Hide("~" .. W.Peek(v)) or tostring(v) end
AbbreviateLargeNumbers = AbbreviateNumbers
C_AddOns = { IsAddOnLoaded = function(n) return W.addons[n] or false end, DisableAddOn = function(n) W.disabled = n end }
C_UI = { Reload = function() W.reloaded = true end }
C_CVar = { GetCVar = function(n) return W.cvars[n] end, SetCVar = function(n, v)
    if W.combat then W.blocked[#W.blocked + 1] = "cvar " .. n return false end W.cvars[n] = tostring(v) return true end,
    GetCVarDefault = function() return "1" end, GetCVarBool = function(n) return W.cvars[n] == "1" end }
GetCVar, SetCVar = C_CVar.GetCVar, C_CVar.SetCVar
C_GamePad = { SetVibration = function() W.shook = (W.shook or 0) + 1 end, StopVibration = noop }
C_NamePlate = { GetNamePlateForUnit = noop, GetNamePlates = function() return {} end }
Enum = { CombatLogMessageOrder = { Newest = 0, Oldest = 1 } }
W.spells = { [20271] = { "Правосудие", 135959 }, [2495] = { "Удар Света", 132347 }, [20154] = { "Печать праведности", 135974 }, [6603] = { "Автоатака", 135291 } }
C_Spell = { GetSpellInfo = function(id) local s = W.spells[id] return s and { name = s[1], iconID = s[2], spellID = id } end,
    GetSpellName = function(id) return W.spells[id] and W.spells[id][1] end, GetSpellTexture = function(id) return W.spells[id] and W.spells[id][2] end }

---------------------------------------------------------------------------
-- The game's own damage meter: W.sessions = { { id, name, sec, [type id] = { sources } } }, oldest first
local function session(s, t)
    if not s then return nil end
    local out, top, sum = {}, 0, 0
    for _, p in ipairs(s[t] or {}) do
        top, sum = math.max(top, p.amount), sum + p.amount
        local hid = W.combat and W.Hide or function(v) return v end
        out[#out + 1] = { sourceGUID = hid(p.guid), name = hid(p.name), classFilename = p.class, totalAmount = hid(p.amount),
            amountPerSecond = hid(p.amount / s.sec), isLocalPlayer = p.guid == "Player-1" }
    end
    return { combatSources = out, maxAmount = W.combat and W.Hide(top) or top, totalAmount = W.combat and W.Hide(sum) or sum, durationSeconds = s.sec }
end
local function spells(s, t, guid)
    for _, p in ipairs(s and s[t] or {}) do
        if p.guid == guid then
            local l = {}
            for _, x in ipairs(p.spells or {}) do l[#l + 1] = { spellID = x[1], totalAmount = x[2], amountPerSecond = x[2] / s.sec, creatureName = "" } end
            return { combatSpells = l }
        end
    end
end
local function byId(id) for _, s in ipairs(W.sessions) do if s.id == id then return s end end end
local function byKind(k) return k == 0 and W.all or W.sessions[#W.sessions] end
C_DamageMeter = { IsDamageMeterAvailable = function() return true end,
    GetAvailableCombatSessions = function() local o = {} for _, s in ipairs(W.sessions) do
        o[#o + 1] = { sessionID = s.id, name = s.name, durationSeconds = s.sec } end return o end,
    GetCombatSessionFromType = function(k, t) return session(byKind(k), t) end,
    GetCombatSessionFromID = function(id, t) return session(byId(id), t) end,
    GetCombatSessionSourceFromType = function(k, t, g) return spells(byKind(k), t, g) end,
    GetCombatSessionSourceFromID = function(id, t, g) return spells(byId(id), t, g) end,
    ResetAllCombatSessions = function() W.sessions, W.all = {}, nil W.Fire("DAMAGE_METER_RESET") end }

---------------------------------------------------------------------------
-- Bags, money and places, for the farm counter
W.bags, W.money, W.items, W.zone, W.repair = {}, 12345, {}, "Степи", 0
local function ids() local t = {} for id, n in pairs(W.bags) do if n > 0 then t[#t + 1] = id end end table.sort(t) return t end
C_Container = { GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end,
    GetContainerNumFreeSlots = function(b) return b == 0 and 16 - #ids() or 0, 0 end,
    GetContainerItemInfo = function(b, s) local id = b == 0 and ids()[s] return id and { itemID = id, stackCount = W.bags[id] } or nil end,
    ContainerIDToInventoryID = function(b) return 30 + b end }
C_Item = { GetItemNameByID = function(id) return W.items[id] and W.items[id].name end,
    GetItemIconByID = function(id) return W.items[id] and W.items[id].icon or 134400 end,
    GetItemInfo = function(id) local it = W.items[id] if not it then return end
        return it.name, "|Hitem:" .. id .. "|h", it.quality or 1, it.ilvl or 1, nil, nil, nil, nil, nil, it.icon, it.sell or 0, it.class or 15, 0, it.bind or 0 end,
    RequestLoadItemDataByID = noop,
    GetItemCount = function(id) return W.bags[id] or 0 end,
    GetItemSpell = function(id) return W.uses[id], 1 end,
    GetItemInfoInstant = function(id) local it = W.items[id] if it then return id, "", "", "", it.icon, it.class or 15, it.sub or 0 end end,
    GetItemCooldown = function(id) local c = W.cools[id] if c then return c[1], c[2], 1 end return 0, 0, 1 end,
    GetWeaponEnchantInfo = function() return W.stone and { { hasEnchant = true, enchantType = 2, timeLeft = (W.stone - GetTime()) * 1000 } } or {} end }
W.uses, W.cools, W.auras = {}, {}, {}
Enum = Enum or {} Enum.WeaponSlot, Enum.ItemEnchantType = { MainHand = 0 }, { Permanent = 1, Temporary = 2, Imbue = 3 }
C_UnitAuras = C_UnitAuras or {}
C_UnitAuras.GetAuraDataByIndex = function(_, i) return W.auras[i] end
-- A buff on the hero: its name and how long
function W.Buff(name, sec) W.auras[#W.auras + 1] = { name = name, expirationTime = GetTime() + sec } W.Fire("UNIT_AURA", "player") W.Run(.5) end
GetMoney = function() return W.money end
GetInventoryItemCount = function() return 0 end
GetRealZoneText = function() return W.inst or W.zone end
IsInInstance = function() if W.inst then return true, W.kind or "party" end return false, "none" end
GetInstanceInfo = function() if W.inst then return W.inst, "party", 1, "", 5, 0, false, 389 end return W.zone, "none", 0, "", 0, 0, false, 0 end
IsResting = function() return W.resting or false end
UnitIsAFK = function() return W.afk or false end
UnitIsDeadOrGhost = function() return false end
GetRepairAllCost = function() return W.repair, W.repair > 0 end
GetProfessions, GetCursorInfo, ClearCursor = noop, noop, noop
CursorHasItem = function() return false end
C_TradeSkillUI = { GetRecipeInfo = noop }
GetRealmName, UnitFactionGroup = function() return "" end, function() return "Horde" end
function W.Loot(id, n)
    W.Fire("LOOT_READY") W.bags[id] = (W.bags[id] or 0) + n W.Fire("BAG_UPDATE_DELAYED") W.Fire("LOOT_CLOSED")
end
function W.Coin(c) W.Fire("LOOT_READY") W.money = W.money + c W.Fire("PLAYER_MONEY") W.Fire("LOOT_CLOSED") end
-- A frame of the game's own UI at a place: left, bottom, width, height
function W.Place(name, l, b, w, h)
    local f = CreateFrame("Frame", name)
    f.GetLeft, f.GetBottom, f.GetWidth, f.GetHeight = function() return l end, function() return b end, function() return w end, function() return h end
    f.GetEffectiveAlpha = function(s) return s.alpha end
    return f
end

assert(loadfile((ROOT or ".") .. "/tests/neats/ground.lua"))(W)

function W.Load(root)
    root = root or (ROOT or ".") .. "/PocketNeats/"
    local ns = {}
    for line in io.lines(root .. "PocketNeats.toc") do
        line = line:gsub("%s+$", "")
        if line:match("%.lua$") and not line:match("^#") then assert(loadfile(root .. line:gsub("\\", "/")))("PocketNeats", ns) end
    end
    W.ns, W.PN = ns, ns.PN
    W.Fire("ADDON_LOADED", "PocketNeats")
    W.Fire("PLAYER_LOGIN")
    W.Fire("PLAYER_ENTERING_WORLD", true, false)
    W.Run(.5)
    return ns.PN
end
function W.Pad(b)
    local f = W.PN.V.win
    f:GetScript("OnGamePadButtonDown")(f, b)
    f:GetScript("OnGamePadButtonUp")(f, b)
end
return W
