-- What the window, the editor, the layout and the wizard share: their saved table and a few small helpers.
local _, ns = ...
local HG = ns.HG
local U = { L = ns.SetupText }
ns.Setup = U

-- HG.db.setup: done (the wizard ran), game[shape][key] (places of the game's own frames), former (the layout
-- that was active before ours), shape (the screen our layout was made for), dirty (places not in the layout yet), sign (the places it holds)
function U.DB()
    if type(HG.db.setup) ~= "table" then HG.db.setup = {} end
    local db = HG.db.setup
    if type(db.game) ~= "table" then db.game = {} end
    if type(db.former) ~= "table" then db.former = nil end
    return db
end

function U.Copy(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = U.Copy(x) end
    return t
end

-- A place as a box from the top left of the screen, and back. The offset belongs to the anchor point.
function U.ToBox(point, ox, oy, w, h, sw, sh)
    local x = point:find("LEFT") and ox or point:find("RIGHT") and sw + ox - w or sw / 2 + ox - w / 2
    local y = point:find("TOP") and -oy or point:find("BOTTOM") and sh - oy - h or sh / 2 - oy - h / 2
    return x, y
end

-- The windows of this folder stand alone: showing one hides the others. All of them close as a fight starts,
-- since the pad keys they take may not be changed in one.
local windows = {}
function U.AddWindow(f)
    windows[#windows + 1] = f
    f:HookScript("OnShow", function() if U.Strip and HG.db then U.Strip() end end)
    f:HookScript("OnHide", function() if U.Closed then U.Closed() end end)
end
function U.Open() for _, w in ipairs(windows) do if w:IsShown() then return true end end return false end
function U.Only(f) for _, w in ipairs(windows) do if w ~= f then w:Hide() end end end
HG.On("PLAYER_REGEN_DISABLED", function()
    U.fight = true -- the lockdown starts only after this event
    for _, w in ipairs(windows) do w:Hide() end
end)
HG.On("PLAYER_REGEN_ENABLED", function() U.fight = false end)

-- Another UI addon that does what we do: folder -> true. Only those the parts name, and the two whole UIs.
function U.OldAddons()
    local seen, out = {}, {}
    local function add(name) if not seen[name] and HG.Loaded(name) then seen[name] = true out[#out + 1] = name end end
    add("EllesmereUI") add("HandheldTakko")
    if HG.Loaded("Polestar") then add("RXPGuides") end -- two guides at once: two arrows, two that take the quests
    for _, p in ipairs(HG.order) do for _, name in ipairs(p.clash) do add(name) end end
    return out
end

-- Those two UIs come in many folders. Switched off for this character only, from the player's press; the names are
-- kept in HG.db.setup.off, so the same press brings them back. The reload is the caller's.
local function enabled(name)
    local guid = HG.Str(UnitGUID("player"))
    local ok, n = pcall(C_AddOns.GetAddOnEnableState, name, guid)
    n = ok and HG.Num(n)
    return n and n > 0 or false
end
local function switch(name, on)
    local fn = on and C_AddOns.EnableAddOn or C_AddOns.DisableAddOn
    -- clients differ on how they want the character named
    for _, who in ipairs({ HG.Str(UnitGUID("player")) or false, HG.Str((UnitName("player"))) or false }) do if who then pcall(fn, name, who) end end
    if enabled(name) ~= on then pcall(fn, name) end
end
local function save() if C_AddOns.SaveAddOns then pcall(C_AddOns.SaveAddOns) end end
function U.OldOff()
    if HG.InCombat() or not (C_AddOns.GetNumAddOns and C_AddOns.DisableAddOn) then return 0 end
    local off, clash = {}, {}
    for _, name in ipairs(U.OldAddons()) do clash[name] = true end
    for i = 1, HG.Num(C_AddOns.GetNumAddOns()) or 0 do
        local name = HG.Str((C_AddOns.GetAddOnInfo(i)))
        if name and (clash[name] or name:find("^EllesmereUI") or name:find("^HandheldTakko")) and enabled(name) then off[#off + 1] = name end
    end
    for _, name in ipairs(off) do switch(name, false) end
    if #off > 0 then U.DB().off = off save() end
    return #off
end
function U.OldKept() local t = U.DB().off return type(t) == "table" and #t > 0 and t or nil end
function U.OldBack()
    local list = U.OldKept()
    if HG.InCombat() or not list then return false end
    for _, name in ipairs(list) do if HG.Str(name) then switch(name, true) end end
    U.DB().off = nil
    save()
    return true
end
