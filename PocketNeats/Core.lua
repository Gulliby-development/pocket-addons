-- Pocket Neats: settings, events and the few questions every part asks.
-- ns is shared with the engine (Engine/), everything of ours lives in ns.PN.
local ADDON, ns = ...
local L = ns.Words
local PN = {}
ns.PN = PN
PN.Farm = {}   -- the farm counter (Farm/): Gulli Farm Tracker's own rules
PN.Gather = {} -- the gathering guide (Gather/): Gulli Gathering's own rules, switched in Gather/Host.lua

PN.DEFAULTS = {
    meter = true,          -- the counter on the screen
    where = "chat",        -- "chat": in the chat's place while it is folded; "own": always, where it was put
    plate = 100,           -- percent: the counter's size
    x = 2, y = 34,         -- the "own" place, from the top left corner
    type = "DamageDone",   -- what the group's rows count
    numbers = true,        -- our damage numbers
    lane = "side",         -- "side" of the hero or over the "mob"
    size = 100,            -- percent
    taken = false,         -- hits on the player, left of the hero
    hideGame = true,       -- the game's own damage numbers step aside
    rumble = false,        -- the pad shakes on a crit
    farmOn = true,         -- the farm plate
    farmWhere = "bags",    -- "bags": right of the XP bar (left of the bags until 1.2); "own": where it was put
    farmSize = 100,        -- percent
    farmX = 760, farmY = 730, -- the "own" place, from the top left corner
    strip = true,          -- the strip of consumables, left of the XP bar
    stripWhat = "all",     -- "all": the whole kit the bags hold; "bought": only what Pocket Helper bought
    stripWhere = "bar",    -- "bar": left of the XP bar; "own": where it was put
    stripSize = 100,       -- percent
    stripRow = 5,          -- icons in a row, the rest goes above
    stripX = 277, stripY = 733, -- the "own" place of its first icon
    gatherOn = true,       -- the plate with the next place, only while the gathering guide leads
    gatherWhere = "bags",  -- "bags": over the farm plate; "own": where it was put
    gatherSize = 100,      -- percent
    gatherX = 718, gatherY = 658, -- the "own" place, from the top left corner
    feedOn = true,         -- the loot feed
    feedWhere = "hero",    -- "hero": over the hero's box; "own": where it was put
    feedSize = 100,        -- percent
    feedX = 186, feedY = 356, -- the "own" place, from the top left corner
}

function PN.Secret(v) return issecretvalue ~= nil and issecretvalue(v) == true end
-- A plain number, or nil (also for a hidden one)
function PN.Num(v)
    if PN.Secret(v) or type(v) ~= "number" or v ~= v then return nil end
    return v
end
function PN.Str(v)
    if PN.Secret(v) or type(v) ~= "string" then return nil end
    return v
end

local function copy(from)
    local t = {}
    for k, v in pairs(from) do t[k] = type(v) == "table" and copy(v) or v end
    return t
end
PN.Copy = copy

-- A saved value of another kind than its default gives way to the default
function PN.Fill(db, defaults)
    for k, v in pairs(defaults) do
        if type(db[k]) ~= type(v) then db[k] = type(v) == "table" and copy(v) or v end
    end
    return db
end

function PN.Mend()
    if type(PocketNeatsDB) ~= "table" then PocketNeatsDB = {} end
    local db = PN.Fill(PocketNeatsDB, PN.DEFAULTS)
    PN.db = db
    if db.where ~= "own" then db.where = "chat" end
    if db.lane ~= "mob" then db.lane = "side" end
    db.size = math.min(160, math.max(70, db.size))
    if db.v ~= 2 then   -- 1.0's place was made for a plate three times as large
        db.v, db.where, db.x, db.y = 2, "chat", 2, 34
    end
    if db.farmV ~= 3 then   -- 1.3 has a new place for the farm plate
        db.farmV, db.farmWhere = 3, "bags"
    end
    if db.stripV ~= 2 then   -- 1.15 shows the whole kit, five in a row; a longer row of his own stays
        db.stripV, db.stripWhat = 2, "all"
        if db.stripRow < 5 then db.stripRow = 5 end
    end
    if db.stripWhat ~= "bought" then db.stripWhat = "all" end
    if db.stripWhere ~= "own" then db.stripWhere = "bar" end
    db.stripSize = math.min(200, math.max(80, db.stripSize))
    db.stripRow = math.floor(math.min(8, math.max(3, db.stripRow)))
    db.plate = math.min(200, math.max(80, db.plate))
    if db.farmWhere ~= "own" then db.farmWhere = "bags" end
    db.farmSize = math.min(200, math.max(80, db.farmSize))
    if db.gatherWhere ~= "own" then db.gatherWhere = "bags" end
    db.gatherSize = math.min(200, math.max(80, db.gatherSize))
    if db.feedWhere ~= "own" then db.feedWhere = "hero" end
    db.feedSize = math.min(200, math.max(80, db.feedSize))
    for _, k in ipairs({ "x", "y", "farmX", "farmY", "stripX", "stripY", "gatherX", "gatherY", "feedX", "feedY" }) do
        if db[k] ~= db[k] or db[k] < 0 or db[k] > 4000 then db[k] = PN.DEFAULTS[k] end
    end
    if PN.TYPES and not PN.TYPES[db.type] then db.type = PN.DEFAULTS.type end
    if type(db.cvars) ~= "table" then db.cvars = {} end
    if type(db.engine) ~= "table" then db.engine = {} end
end

---------------------------------------------------------------------------
-- Events. An error in one listener never stops the others.
local frame = CreateFrame("Frame")
local heard = {}
local function report(err)
    local h = geterrorhandler and geterrorhandler()
    if h then h(err) end
end
function PN.On(event, fn)
    if not heard[event] then
        if not pcall(frame.RegisterEvent, frame, event) then return end
        heard[event] = {}
    end
    table.insert(heard[event], fn)
end
function PN.Safe(fn, ...)
    local a, n = { ... }, select("#", ...)
    return xpcall(function() return fn(unpack(a, 1, n)) end, report)
end
frame:SetScript("OnEvent", function(_, event, ...)
    for _, fn in ipairs(heard[event] or {}) do PN.Safe(fn, ...) end
end)

function PN.Say(text) print("|cffedbd5cPocket Neats|r: " .. text) end
function PN.InCombat() return InCombatLockdown() or UnitAffectingCombat("player") and true or false end
function PN.InGroup() return IsInGroup() and true or false end
function PN.Loaded(addon)
    local fn = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    return fn and fn(addon) and true or false
end

-- Pocket GUI, when it is here, says where its things are; without it, or with an odd answer, nil.
function PN.GUI(name, ...)
    local g = _G.PocketGUI
    if type(g) ~= "table" or type(g.api) ~= "number" or type(g[name]) ~= "function" then return end
    local ok, v = pcall(g[name], ...)
    if ok and not PN.Secret(v) then return v end
end
-- How much wider the screen is than 4:3, on each side: what has nothing to stand beside goes with the middle
function PN.Side() return math.max(0, (UIParent:GetWidth() - UIParent:GetHeight() * 4 / 3) / 2) end
-- The left edge of Pocket GUI's layout: its 4:3 one leaves room at the sides of a wide screen
function PN.Inset() return PN.Num(PN.GUI("Inset")) or 0 end
-- Pocket GUI's box of the player or the target, 200 by 62 in the middle of the game's frame: its left edge and its
-- top from the bottom left of the screen, also while nobody is in it. nil without that addon. Only read.
function PN.UnitBox(name)
    if PN.GUI("State", "units") ~= "on" then return end
    local o = _G[name]
    local ok, x, y, s = pcall(function()
        local x, y = o:GetCenter()
        return x, y, o:GetEffectiveScale() / UIParent:GetEffectiveScale()
    end)
    x, y, s = ok and PN.Num(x), ok and PN.Num(y), ok and PN.Num(s)
    if x and y and s then return x * s - 100, y * s + 31 end
end
-- Is the chat folded: Pocket GUI's, else Handheld Takko's, which folds in one of two ways. Second answer: is
-- there any such chat here. Third: it is Pocket GUI's, whose tabs fold with it.
function PN.ChatFolded()
    local gui = PN.GUI("ChatFolded")
    if type(gui) == "boolean" then return gui, true, true end
    local e = _G._ECHAT_DB
    local store = type(e) == "table" and type(e.profile) == "table" and e.profile.chat
    if type(store) == "table" and store.enabled ~= false then
        return store.visibilityOverride == "never", true
    end
    if type(_G.ChatFold_IsFolded) == "function" then
        local ok, folded = pcall(_G.ChatFold_IsFolded)
        if ok then return folded and true or false, true end
    end
    return false, false
end

-- How far the chat's tabs (General, Combat Log, ...) reach down from the top of the screen. Only read, never moved.
function PN.TabsBottom()
    local dock = _G.GeneralDockManager
    if not dock then return PN.tabsAt end
    local ok, bottom, scale = pcall(function() return dock:GetBottom(), dock:GetEffectiveScale() / UIParent:GetEffectiveScale() end)
    bottom, scale = ok and PN.Num(bottom), ok and PN.Num(scale)
    if bottom and scale then
        local height = UIParent:GetHeight()
        local y = height - bottom * scale
        if y > 0 and y < height / 2 then PN.tabsAt = math.floor(y + .5) end
    end
    return PN.tabsAt
end

---------------------------------------------------------------------------
-- Shared looks
PN.GOLD = { .93, .74, .36 }
PN.TEXT = { .96, .92, .85 }
PN.MUTED = { .69, .62, .52 }
local FONT = "Interface\\AddOns\\" .. ADDON .. "\\Fonts\\FiraSans-"
function PN.Font(region, size, bold, flags)
    -- ours has no Chinese signs
    local ok = ns.lang ~= "zh" and region:SetFont(FONT .. (bold and "Bold" or "Medium") .. ".ttf", size, flags or "")
    if ok == false then region:SetFont(STANDARD_TEXT_FONT, size, flags or "") end
end
function PN.Text(parent, size, justify, color, bold)
    local t = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    PN.Font(t, size, bold)
    t:SetJustifyH(justify or "LEFT")
    t:SetWordWrap(false)
    t:SetShadowOffset(1, -1)
    t:SetShadowColor(0, 0, 0, .9)
    color = color or PN.TEXT
    t:SetTextColor(color[1], color[2], color[3])
    if PN.making then PN.making[#PN.making + 1] = { t, size, bold } end
    return t
end
-- After a reload the game reads our font files only when a shown text first asks for them, and a text set before that
-- can stay empty until it changes. So both are asked for at login, and a window opened early has its texts set again.
function PN.Again(made)
    for _, m in ipairs(made) do
        local text = m[1]:GetText()
        PN.Font(m[1], m[2], m[3])
        m[1]:SetText("")
        m[1]:SetText(text)
    end
end
PN.On("PLAYER_LOGIN", function()
    if ns.lang == "zh" then return end
    local warm = CreateFrame("Frame", nil, UIParent)
    warm:SetSize(8, 8)
    warm:SetPoint("TOPLEFT")
    warm:SetAlpha(.02)
    for _, bold in ipairs({ false, true }) do
        local t = PN.Text(warm, 14, "LEFT", nil, bold)
        t:SetPoint("TOPLEFT")
        t:SetText("Ag")
    end
    C_Timer.After(20, function() warm:Hide() end)
end)
-- What lies over the game: 12 at least and then bold, 14 to read, and a little more on a taller screen
function PN.Grow() return math.max(1, math.min(1.1, (PN.Num(UIParent:GetHeight()) or 768) / 768)) end
function PN.Hud(size) return math.floor(math.max(12, size) * PN.Grow() + .5) end
function PN.HudText(parent, size, justify, color, bold)
    return PN.Text(parent, PN.Hud(size), justify, color, bold or size < 14)
end
-- The clean look of Pocket GUI: a plain see-through black ground, no edge
function PN.Ground(f, alpha)
    f.back = f:CreateTexture(nil, "BACKGROUND")
    f.back:SetColorTexture(0, 0, 0, alpha or .5)
    f.back:SetAllPoints()
end
-- A dark plate with a thin brown edge, for the windows
function PN.Plate(f, alpha, edge)
    f.edge = f:CreateTexture(nil, "BACKGROUND")
    f.edge:SetColorTexture(.45, .35, .2, edge or .9)
    f.edge:SetAllPoints()
    f.back = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    f.back:SetColorTexture(.09, .075, .06, alpha or .92)
    f.back:SetPoint("TOPLEFT", 1, -1)
    f.back:SetPoint("BOTTOMRIGHT", -1, 1)
end
function PN.Icon(parent, size, layer)
    local t = parent:CreateTexture(nil, layer or "ARTWORK")
    t:SetSize(size, size)
    t:SetTexCoord(.07, .93, .07, .93)
    return t
end
function PN.ClassColor(class)
    local c = PN.Str(class) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return .55, .5, .45
end
function PN.Clock(sec)
    sec = math.floor((PN.Num(sec) or 0) + .5)
    return ("%d:%02d"):format(math.floor(sec / 60), sec % 60)
end
-- A readable amount: 1 284, 12,3к, 1,2м
function PN.Short(n)
    n = PN.Num(n)
    if not n then return "" end
    if n >= 1e6 then return (("%.1f"):format(n / 1e6):gsub("%.", L.POINT)) .. L.MILLION end
    if n >= 1e4 then return (("%.1f"):format(n / 1e3):gsub("%.", L.POINT)) .. L.THOUSAND end
    n = math.floor(n + .5)
    if n >= 1000 then return ("%d%s%03d"):format(math.floor(n / 1000), L.COMMA, n % 1000) end
    return tostring(n)
end
function PN.Rate(n)
    n = PN.Num(n)
    if not n then return "" end
    if n >= 100 then return PN.Short(n) end
    return (("%.1f"):format(n):gsub("%.", L.POINT))
end

-- Money, each coin in its own colour; from a gold up without the copper
local COINS = { { 10000, "ffd84d", L.GOLD }, { 100, "d6d6de", L.SILVER }, { 1, "d98a55", L.COPPER } }
function PN.Coins(copper)
    copper = math.floor((PN.Num(copper) or 0) + .5)
    local out, rest = {}, math.abs(copper)
    for i, c in ipairs(COINS) do
        local n = math.floor(rest / c[1])
        rest = rest % c[1]
        if n > 0 and #out < 2 and not (i == 3 and out.gold) then
            out[#out + 1] = ("|cff%s%d%s|r"):format(c[2], n, c[3])
            if i == 1 then out.gold = true end
        end
    end
    if #out == 0 then out[1] = "|cffd98a550" .. L.COPPER .. "|r" end
    return (copper < 0 and "-" or "") .. table.concat(out, " ")
end

---------------------------------------------------------------------------
PN.On("ADDON_LOADED", function(name)
    if name ~= ADDON or PN.db then return end
    PN.Mend()
    PN.StartEngine()
end)
