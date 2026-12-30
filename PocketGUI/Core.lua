-- Pocket GUI: the common ground of every part. Only the scaffold's owner changes this file.
local ADDON, ns = ...
local HG = { parts = {}, order = {}, VERSION = "0.12.0" }
ns.HG = HG

---------------------------------------------------------------------------
-- Small helpers
-- In a fight the game may hand out hidden ("secret") values: any use of one is an error, so ask first.
function HG.Secret(v) return issecretvalue ~= nil and issecretvalue(v) or false end
function HG.Num(v) if HG.Secret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end return v end
function HG.Str(v) if HG.Secret(v) or type(v) ~= "string" then return nil end return v end
function HG.InCombat() return InCombatLockdown() end
function HG.Loaded(addon) return C_AddOns and C_AddOns.IsAddOnLoaded(addon) or false end
function HG.Clamp(v, low, high) return math.max(low, math.min(high, v)) end

-- Puts the defaults under a saved table; a value of another kind than its default gives way to the default
function HG.Fill(db, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(db[k]) ~= "table" then db[k] = {} end
            HG.Fill(db[k], v)
        elseif type(db[k]) ~= type(v) or db[k] ~= db[k] then
            db[k] = v
        end
    end
    return db
end

function HG.Say(text) print("|cffedbd5cPocket GUI|r: " .. text) end

local function report(e) geterrorhandler()(e) return e end
-- Runs fn; its error goes to the game's error window and stops nothing else. Returns false on an error.
function HG.Safe(fn, ...)
    local a, n = { ... }, select("#", ...)
    return xpcall(function() return fn(unpack(a, 1, n)) end, report)
end

-- Texts of one part: HG.Texts("bars") reads Locales/<language>.lua. A missing text falls back to English.
-- A table { enUS = {...}, ruRU = {...} } works too, for a part that is still being made.
function HG.Texts(t)
    local mine, base
    if type(t) == "table" then mine, base = t[GetLocale()] or t.enUS, t.enUS else mine, base = (ns.T[ns.lang] or {})[t] or {}, ns.T.en[t] end
    return setmetatable({}, { __index = function(_, k) return mine[k] or base[k] or k end })
end
local L = HG.Texts("core")

---------------------------------------------------------------------------
-- Events: HG.On("EVENT", fn, part). With a part, fn is called only while that part runs.
local frame, heard, late = CreateFrame("Frame"), {}, {}
function HG.On(event, fn, part)
    if not heard[event] then
        if not pcall(frame.RegisterEvent, frame, event) then return false end -- a client without this event
        heard[event] = {}
    end
    table.insert(heard[event], { fn = fn, part = part })
    return true
end

-- Runs fn at once out of a fight, else when the fight ends. The last call with a key wins.
function HG.AfterCombat(key, fn)
    if not InCombatLockdown() then late[key] = nil HG.Safe(fn) return true end
    late[key] = fn
    return false
end

---------------------------------------------------------------------------
-- Parts
-- HG.Part{ key, title, defaults = {}, clash = { "OtherAddon" }, enable = fn(db), disable = fn(db) }
-- A part is on at first. It stands back while an addon of `clash` is loaded, unless the player forced it.
-- enable may run many times: build frames once, then show them. disable undoes everything enable did.
-- Both run only out of a fight.
function HG.Part(p)
    assert(type(p.key) == "string" and not HG.parts[p.key], "a part needs a key of its own")
    p.defaults, p.clash = p.defaults or {}, p.clash or {}
    HG.parts[p.key] = p
    table.insert(HG.order, p)
    return p
end

-- The saved settings of a part (also holds `on` and `force`)
function HG.DB(key) return HG.db and HG.db.parts[key] end

-- What a part does now: "on", "off" (the player), "clash" (with the other addon's name), "broken"
function HG.State(key)
    local p, db = HG.parts[key], HG.DB(key)
    if not p or not db then return "off" end
    if p.broken then return "broken" end
    if not db.on then return "off" end
    if not db.force then
        for _, addon in ipairs(p.clash) do if HG.Loaded(addon) then return "clash", addon end end
    end
    return "on"
end

local function enable(p)
    if not p.enable or HG.Safe(p.enable, HG.DB(p.key)) then return end
    p.running, p.broken = false, true
    if p.disable then HG.Safe(p.disable, HG.DB(p.key)) end
end

local function apply(p)
    local want = HG.State(p.key) == "on"
    if want == (p.running or false) then return end
    p.running = want
    if want then enable(p) elseif p.disable then HG.Safe(p.disable, HG.DB(p.key)) end
    if not p.running then HG.CVarBack(p.key) end
    if HG.LayAll then HG.LayAll() end
    if p.key == "chat" and not p.running then HG.Slash() end
end

function HG.Apply(key)
    local p = HG.parts[key]
    if p then HG.AfterCombat("part:" .. key, function() apply(p) end) end
end

-- After a changed setting of a part: its enable runs again while it works, after the fight
function HG.Refresh(key)
    local p = HG.parts[key]
    if not p then return end
    HG.AfterCombat("refresh:" .. key, function()
        if not p.running or HG.State(key) ~= "on" then return end
        enable(p)
        if not p.running then HG.CVarBack(key) end
        if HG.LayAll then HG.LayAll() end
    end)
end

-- The player's switch. force = true also runs the part beside an addon it would stand back for.
function HG.SetPart(key, on, force)
    local db = HG.DB(key)
    if not db then return end
    db.on = on and true or false
    if force ~= nil then db.force = force and true or false end
    HG.parts[key].broken = nil
    HG.Apply(key)
end

---------------------------------------------------------------------------
-- Game settings (CVars): the player's own value is kept and given back when the part stops
function HG.CVar(part, name, value)
    value = tostring(value)
    HG.AfterCombat("cvar:" .. name, function()
        local now = C_CVar.GetCVar(name)
        if now == nil then return end -- this client has no such setting
        local kept = HG.db.cvars[name]
        if type(kept) ~= "table" then kept = { own = now } HG.db.cvars[name] = kept end
        kept.part, kept.set = part, value
        if now ~= value then C_CVar.SetCVar(name, value) end
    end)
end
function HG.CVarBack(part)
    for name, kept in pairs(HG.db.cvars) do
        if type(kept) ~= "table" then HG.db.cvars[name] = nil
        elseif kept.part == part then
            HG.AfterCombat("cvar:" .. name, function()
                -- a value the player changed since stays
                if C_CVar.GetCVar(name) == kept.set then C_CVar.SetCVar(name, kept.own) end
                HG.db.cvars[name] = nil
            end)
        end
    end
end

---------------------------------------------------------------------------
-- What other addons may read (Pocket Neats, Pocket Helper). Bars and Chat fill HG.xpBar and HG.chatFolded.
PocketGUI = { api = 1,
    -- the experience bar's frame while it shows, else nil
    XPBar = function() local f = HG.xpBar if f and f:IsVisible() then return f end end,
    -- true or false, nil while our chat part does not run
    ChatFolded = function() if HG.chatFolded then return HG.chatFolded() end end,
    -- "on", "off", "clash" or "broken"
    State = function(key) return (HG.State(key)) end,
    -- how far the layout's side edges stand from the screen's (0, but for the 4:3 layout on a wide screen)
    Inset = function() return HG.db and HG.Inset() or 0 end,
    -- a plate of another addon joins the arranging, see HG.Guests in Places.lua
    Place = function(p) return HG.AddGuest(p) end,
}

---------------------------------------------------------------------------
-- Start
local function start()
    -- Until 0.5 this addon was HandheldGUI. Its settings are taken over once, from a copy of its saved file under our
    -- name. While the old folder is still switched on, both would lay the same frames: then we do nothing but say so.
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    if loaded and loaded("HandheldGUI") then HG.twin = true return end
    if type(PocketGUIDB) ~= "table" and type(HandheldGUIDB) == "table" then PocketGUIDB = HandheldGUIDB end
    HandheldGUIDB = nil
    if type(PocketGUIDB) ~= "table" then PocketGUIDB = {} end
    HG.db = HG.Fill(PocketGUIDB, { v = 1, parts = {}, places = {}, cvars = {} })
    if HG.db.v < 2 then -- the bag bar was on at first in 0.2
        HG.db.v = 2
        if type(HG.db.parts.bagbar) == "table" then HG.db.parts.bagbar.on = false end
    end
    for _, p in ipairs(HG.order) do
        if type(HG.db.parts[p.key]) ~= "table" then HG.db.parts[p.key] = {} end
        local db = HG.Fill(HG.db.parts[p.key], p.defaults)
        HG.Fill(db, { on = p.off ~= true, force = false })
    end
end

frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
heard.ADDON_LOADED, heard.PLAYER_LOGIN, heard.PLAYER_REGEN_ENABLED = {}, {}, {}
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" and ... == ADDON then start() end
    if HG.twin and event == "PLAYER_LOGIN" then
        HG.Say(L.TWIN)
    end
    if not HG.db then return end
    if event == "PLAYER_LOGIN" then
        for _, p in ipairs(HG.order) do HG.Apply(p.key) end
        if HG.State("chat") ~= "on" then HG.Slash() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        local now = late
        late = {}
        for _, fn in pairs(now) do HG.Safe(fn) end
    end
    for _, h in ipairs(heard[event] or {}) do
        if not h.part or HG.parts[h.part].running then HG.Safe(h.fn, ...) end
    end
end)

---------------------------------------------------------------------------
-- /pg opens the window (Setup), /pg state, /pg on|off <part>
function PocketGUI_Toggle() if HG.ToggleWindow then HG.ToggleWindow() else HG.Say(HG.VERSION) end end
function PocketGUI_ToggleChat() if HG.ToggleChat then HG.Safe(HG.ToggleChat) end end
-- names of the keys of Bindings.xml in the game's key settings
-- (they keep the old addon's names: the game stores the player's keys by them)
BINDING_HEADER_HANDHELDGUI = "Pocket GUI"
BINDING_NAME_HANDHELDGUI_TOGGLE = L.KEY_OPEN
BINDING_NAME_HANDHELDGUI_CHAT = L.KEY_CHAT

-- With the game's gamepad interface an addon's slash command gets the pad's own calls blocked when the chat box closes
-- (Blizzard's forum, threads 2367777 and 2370253; Polestar does the same). So there is none then, unless our touch
-- column with its button is off and nothing else would open the window.
local function command(text)
    local cmd, key = strtrim(text or ""):match("^(%S*)%s*(.-)$")
    if cmd == "state" then
        for _, p in ipairs(HG.order) do
            local s, who = HG.State(p.key)
            HG.Say(p.key .. ": " .. s .. (who and " (" .. who .. ")" or ""))
        end
    elseif (cmd == "on" or cmd == "off") and HG.parts[key] then
        HG.SetPart(key, cmd == "on")
    else
        PocketGUI_Toggle()
    end
end
function HG.GamepadUI()
    local kind = Enum and Enum.InputDeviceInterfaceType
    return kind and kind.Gamepad and C_InputInterfaceStyle and C_InputInterfaceStyle.GetCurrentStyle and C_InputInterfaceStyle.GetCurrentStyle() == kind.Gamepad or false
end
function HG.Slash() SLASH_POCKETGUI1, SLASH_POCKETGUI2 = "/pg", "/hg" SlashCmdList.POCKETGUI = command end
if not HG.GamepadUI() then HG.Slash() end
