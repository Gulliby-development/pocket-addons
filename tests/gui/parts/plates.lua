-- Tests of the part "plates", owned by its thread. W is the fake client, W.Load() starts the addon.
local W, test, same = ...

local BITS = { "nameplateCastBarDisplay", "nameplateThreatDisplay", "nameplateEnemyNpcAuraDisplay", "nameplateEnemyPlayerAuraDisplay", "nameplateInfoDisplay" }
local plate
local function game()
    W.cvars = { nameplateStyle = "1", nameplateSize = "2", nameplateAuraScale = "1", nameplateShowEnemies = "0", nameplateShowClassColor = "0",
        nameplateShowFriendlyPlayers = "1", nameplateShowFriendlyNpcs = "1" }
    W.bits = {}
    for _, n in ipairs(BITS) do W.bits[n] = { false, true, false, false, false } end
    C_CVar.GetCVarBitfield = function(n, i) local b = W.bits[n] if b then return b[i] end end
    C_CVar.SetCVarBitfield = function(n, i, v)
        if W.combat then W.blocked[#W.blocked + 1] = "bits " .. n return false end
        W.bits[n][i] = v return true
    end
    local function frame() local f = CreateFrame("Frame") f.IsForbidden = function() return false end return f end
    local bar = frame()
    plate = frame()
    plate.UnitFrame = frame()
    plate.UnitFrame.HealthBarsContainer = { healthBar = bar }
    bar.SetParent, plate.bar = nil, bar
    C_NamePlate.GetNamePlateForUnit = function(u) return u == "target" and W.target and plate or nil end
end
local function start(db) W.target = nil return W.Load(db, game) end
-- the mark is the last frame made without a name that was laid on the bar
local function marked() for _, f in ipairs(W.frames) do if f.point and f.point[2] == plate.bar then return f.shown end end return false end
local function own(what)
    same(W.cvars.nameplateStyle, "1", what) same(W.cvars.nameplateSize, "2", what) same(W.cvars.nameplateAuraScale, "1", what)
    same(W.cvars.nameplateShowEnemies, "0", what) same(W.cvars.nameplateShowFriendlyPlayers, "1", what) same(W.cvars.nameplateShowFriendlyNpcs, "1", what)
    for _, n in ipairs(BITS) do for i = 1, 5 do same(W.bits[n][i], i == 2, what .. " " .. n .. i) end end
end

test("plates: the first set, and everything back when switched off", function()
    local HG = start()
    same(W.cvars.nameplateSize, "3") same(W.cvars.nameplateAuraScale, "1.4") same(W.cvars.nameplateShowEnemies, "1")
    same(W.cvars.nameplateShowFriendlyPlayers, "0") same(W.bits.nameplateCastBarDisplay[5], true) same(W.bits.nameplateThreatDisplay[2], false)
    HG.SetPart("plates", false) own("off") same(next(HG.DB("plates").bits), nil) same(next(HG.db.cvars), nil)
end)
test("plates: the health as a number in the bar, by its switch", function()
    local HG = start()
    local b = W.bits.nameplateInfoDisplay
    same(b[2], true) same(b[1], false, "no percent") same(b[3], false, "the rare sign is the player's")
    HG.Plates.Set("health", false) same(b[2], false) same(HG.DB("plates").preset, "solo")
    HG.Plates.Set("health", true) same(b[2], true)
    HG.SetPart("plates", false) own("off")
end)
test("plates: the sets, and one choice of the player", function()
    local HG = start()
    HG.Plates.Preset("dungeon")
    same(W.cvars.nameplateStyle, "4") same(W.cvars.nameplateSize, "2") same(W.bits.nameplateThreatDisplay[3], true)
    HG.Plates.Preset("large") same(W.cvars.nameplateStyle, "0") same(W.cvars.nameplateSize, "4") same(HG.DB("plates").preset, "large")
    HG.Plates.Set("friendly", true) same(W.cvars.nameplateShowFriendlyPlayers, "1", "the player's own") same(HG.DB("plates").preset, "own")
    HG.Plates.Set("style", 7) same(HG.DB("plates").style, "modern", "another kind is refused")
    HG.Plates.Set("mark", false) HG.Plates.Preset("nonsense")
    -- a new session with the same save: the player's values are still known
    local db = PocketGUIDB
    local keep, bits = W.cvars, W.bits
    HG = W.Load(db)
    same(W.cvars, keep) HG.SetPart("plates", false) own("after a new session")
end)
test("plates: a switch the player changed since stays", function()
    local HG = start()
    W.bits.nameplateCastBarDisplay[5] = false W.bits.nameplateThreatDisplay[2] = true W.cvars.nameplateSize = "5"
    HG.SetPart("plates", false)
    same(W.bits.nameplateCastBarDisplay[1], false) same(W.bits.nameplateCastBarDisplay[5], false)
    same(W.bits.nameplateThreatDisplay[2], true) same(W.cvars.nameplateSize, "5")
end)
test("plates: a fight changes no setting, the mark still moves", function()
    local HG = start()
    W.Fire("PLAYER_REGEN_DISABLED")
    HG.Plates.Preset("dungeon") same(W.cvars.nameplateSize, "3") same(W.bits.nameplateThreatDisplay[2], false)
    W.target = { name = "Волк" } W.Fire("PLAYER_TARGET_CHANGED") W.Run(.1) same(marked(), true)
    W.Fire("PLAYER_REGEN_ENABLED") same(W.cvars.nameplateSize, "2") same(W.bits.nameplateThreatDisplay[2], true)
end)
test("plates: the mark follows the target, never a bare name or a closed plate", function()
    local HG = start()
    same(marked(), false)
    W.target = { name = "Волк" } W.Fire("NAME_PLATE_UNIT_ADDED", "nameplate1") W.Run(.1) same(marked(), true)
    plate.bar.shown = false W.Fire("PLAYER_TARGET_CHANGED") W.Run(.1) same(marked(), false, "name alone")
    plate.bar.shown = true plate.bar.IsShown = function() return W.Hide(true) end W.Fire("PLAYER_TARGET_CHANGED") W.Run(.1) same(marked(), false, "hidden answer")
    plate.bar.IsShown = nil W.Fire("PLAYER_TARGET_CHANGED") W.Run(.1) same(marked(), true)
    plate.IsForbidden = function() return true end W.Fire("PLAYER_TARGET_CHANGED") W.Run(.1) same(marked(), false, "closed")
    plate.IsForbidden = function() return false end
    HG.Plates.Set("mark", true) W.Run(.1) same(marked(), true)
    HG.SetPart("plates", false) same(marked(), false)
end)
test("plates: stands back, a broken save, a client without the settings", function()
    for _, a in ipairs({ "Plater", "Platynator", "EasyDefaultPlates", "EllesmereUINameplates" }) do
        W.addons[a] = true same(start().State("plates"), "clash") same(W.cvars.nameplateSize, "2") W.addons[a] = nil
    end
    for _, db in ipairs({ { style = "x", size = 99, auras = -4, bits = 3 }, { size = 0/0, bits = { nameplateThreatDisplay = 1, x = { own = 2, set = {} } } } }) do
        local HG = start({ parts = { plates = db } })
        same(HG.State("plates"), "on") HG.SetPart("plates", false)
    end
    local HG = W.Load(nil, function() game() W.cvars, W.bits = {}, {} end)
    same(HG.State("plates"), "on") same(next(W.cvars), nil) HG.SetPart("plates", false)
    C_CVar.GetCVarBitfield, C_CVar.SetCVarBitfield, W.target, W.cvars = nil, nil, nil, {}
    C_NamePlate.GetNamePlateForUnit = function() end
end)
