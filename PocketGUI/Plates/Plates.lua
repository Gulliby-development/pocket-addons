-- Plates: ready sets of the game's own nameplate settings, and a bright mark on the target's plate.
-- The plates stay the game's: we only write its settings and lay one frame of ours over the target's bar.
local _, ns = ...
local HG, S = ns.HG, ns.HG.S
local P = {}
HG.Plates = P
local L = HG.Texts{
    enUS = { PART = "Nameplates", solo = "Solo", dungeon = "Dungeon", large = "Large", own = "My own",
        thin = "Thin", modern = "Modern", block = "Block", cast = "Cast first" },
    ruRU = { PART = "Полоски над врагами", solo = "Одному", dungeon = "Подземелье", large = "Крупные", own = "Свой набор",
        thin = "Тонкие", modern = "Современные", block = "Блок", cast = "Заклинание крупно" },
}
-- For the settings window: the choices in their order and their names
P.TEXT = L
P.PRESETS = { "solo", "dungeon", "large" }
P.STYLES = { "thin", "modern", "block", "cast" }
P.SIZES = { 75, 100, 125, 140, 160 } -- percent, by the game's five steps
local STYLE = { modern = 0, thin = 1, block = 2, cast = 4 } -- Enum.NamePlateStyle, the four of WoW Forever
local SET = {
    solo = { style = "thin", size = 3, auras = 1.4, casts = true, threat = false, debuffs = true, class = true, friendly = false },
    dungeon = { style = "cast", size = 2, auras = 1.2, casts = true, threat = true, debuffs = true, class = true, friendly = false },
    large = { style = "modern", size = 4, auras = 1.4, casts = true, threat = true, debuffs = true, class = true, friendly = false },
}

---------------------------------------------------------------------------
-- Settings that hold several switches: the game gives and takes them one by one.
-- What the player had is kept per switch in db.bits and given back like a plain setting.
local function bits(name, want)
    HG.AfterCombat("bits:" .. name, function()
        if not C_CVar.GetCVarBitfield then return end
        local all = HG.DB("plates").bits
        local kept = all[name]
        if type(kept) ~= "table" or type(kept.own) ~= "table" or type(kept.set) ~= "table" then kept = { own = {}, set = {} } end
        for i, on in pairs(want) do
            local now = C_CVar.GetCVarBitfield(name, i)
            if now ~= nil then -- nil: this client has no such setting
                if type(kept.own[i]) ~= "boolean" then kept.own[i] = now end
                kept.set[i] = on
                all[name] = kept
                if now ~= on then C_CVar.SetCVarBitfield(name, i, on) end
            end
        end
    end)
end
local function bitsBack()
    local all = HG.DB("plates").bits
    for name in pairs(all) do
        HG.AfterCombat("bits:" .. name, function()
            local kept = all[name]
            if type(kept) == "table" and type(kept.own) == "table" and type(kept.set) == "table" then
                for i, own in pairs(kept.own) do
                    -- a switch the player changed since stays
                    if type(i) == "number" and type(own) == "boolean" and C_CVar.GetCVarBitfield(name, i) == kept.set[i] then
                        C_CVar.SetCVarBitfield(name, i, own)
                    end
                end
            end
            all[name] = nil
        end)
    end
end
-- A setting we leave to the player: his value comes back if we had changed it
local function leave(name)
    local kept = HG.db.cvars[name]
    if type(kept) == "table" and kept.part == "plates" and kept.own ~= nil then HG.CVar("plates", name, kept.own) end
end

---------------------------------------------------------------------------
-- The mark on the target's plate
local mark
local function build()
    mark = CreateFrame("Frame")
    mark:Hide()
    local function piece(w, h, a, ax, ay, b, bx, by)
        local t = mark:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(S.GOLD[1], S.GOLD[2], S.GOLD[3], 1)
        t:SetPoint(a, ax, ay)
        if b then t:SetPoint(b, bx, by) end
        if w then t:SetWidth(w) end
        if h then t:SetHeight(h) end
    end
    piece(nil, 2, "TOPLEFT", -2, 2, "TOPRIGHT", 2, 2)
    piece(nil, 2, "BOTTOMLEFT", -2, -2, "BOTTOMRIGHT", 2, -2)
    -- thick ends, seen at arm's length
    piece(5, nil, "TOPLEFT", -7, 4, "BOTTOMLEFT", -7, -4)
    piece(5, nil, "TOPRIGHT", 7, 4, "BOTTOMRIGHT", 7, -4)
end
local function barOf(plate)
    local uf = plate and not plate:IsForbidden() and plate.UnitFrame
    if not uf or uf:IsForbidden() then return end
    local bar = uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar
    if not bar then return end
    local shown = bar:IsShown()
    if HG.Secret(shown) or not shown then return end -- a plate with the name alone
    return bar
end
local function paintMark()
    if not mark then return end
    local db = HG.DB("plates")
    local bar
    if HG.parts.plates.running and db.mark and UnitExists("target") then
        local ok, found = pcall(function() return barOf(C_NamePlate.GetNamePlateForUnit("target")) end)
        bar = ok and found or nil
    end
    mark:Hide()
    if not bar then mark:SetParent(UIParent) return end
    mark:SetParent(bar)
    mark:ClearAllPoints()
    mark:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
    mark:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
    mark:SetFrameLevel(20)
    mark:Show()
end
local waiting
-- The game lays the plate out in the same moment, so look a frame later, once for many events
local function markSoon()
    if waiting then return end
    waiting = true
    C_Timer.After(0, function() waiting = false HG.Safe(paintMark) end)
end
for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED" }) do HG.On(e, markSoon, "plates") end

---------------------------------------------------------------------------
-- A quest's creature: a gold sign left of its bar and how many are still wanted before it
local signs, live = setmetatable({}, { __mode = "k" }), {} -- plate -> our frame, unit -> plate
local function wanted(unit)
    if UnitIsPlayer(unit) == true then return end
    local related = C_QuestLog and C_QuestLog.UnitIsRelatedToActiveQuest and C_QuestLog.UnitIsRelatedToActiveQuest(unit)
    if not HG.Secret(related) and related == false then return end
    local ok, data = pcall(function() return C_TooltipInfo and C_TooltipInfo.GetUnit and C_TooltipInfo.GetUnit(unit) end)
    local lines, any = {}, false
    if ok and HG.QuestLines then lines, any = HG.QuestLines(data) end
    if lines[1] then
        local have, need = lines[1]:match("(%d+)%s*/%s*(%d+)")
        return true, have and tostring(tonumber(need) - tonumber(have)) or nil
    end
    -- related, but the tooltip names no goal: a quest giver counts as related too, so only what can be fought
    local fight = UnitCanAttack("player", unit)
    return not any and not HG.Secret(related) and related == true and not HG.Secret(fight) and fight == true or nil
end
local function sign(plate)
    local s = signs[plate]
    if s then return s end
    s = CreateFrame("Frame", nil, plate)
    s:SetSize(18, 18)
    s.disc = s:CreateTexture(nil, "ARTWORK") s.disc:SetAllPoints() s.disc:SetTexture(S.MEDIA .. "Round") s.disc:SetVertexColor(0, 0, 0, .75)
    s.mark = S.Text(s, 14, S.GOLD, true) S.Font(s.mark, 15, true, "OUTLINE") s.mark:SetPoint("CENTER") s.mark:SetText("!")
    s.count = S.Text(s, 13, S.GOLD, true) S.Font(s.count, 13, true, "OUTLINE")
    signs[plate] = s
    return s
end
local function paintQuest(unit)
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if not plate or plate:IsForbidden() then return end
    live[unit] = plate
    local show, count
    if HG.parts.plates.running and HG.DB("plates").quest then show, count = wanted(unit) end
    if not show then if signs[plate] then signs[plate]:Hide() end return end
    local s, bar = sign(plate), barOf(plate)
    s:ClearAllPoints() s.count:ClearAllPoints()
    if bar then
        s:SetPoint("RIGHT", bar, "LEFT", -9, 0) s.count:SetPoint("RIGHT", s, "LEFT", -3, 0) -- the level stands at the right of the bar
    else
        s:SetPoint("BOTTOM", plate, "TOP", 0, 0) s.count:SetPoint("LEFT", s, "RIGHT", 3, 0)
    end
    s.count:SetText(count or "")
    s:SetFrameLevel(30)
    s:Show()
end
local questWaits
local function allQuests()
    if questWaits then return end
    questWaits = true
    C_Timer.After(.4, function() questWaits = false for unit in pairs(live) do HG.Safe(paintQuest, unit) end end)
end
HG.On("NAME_PLATE_UNIT_ADDED", function(unit) unit = HG.Str(unit) if unit then C_Timer.After(0, function() HG.Safe(paintQuest, unit) end) end end, "plates")
HG.On("NAME_PLATE_UNIT_REMOVED", function(unit)
    unit = HG.Str(unit)
    local plate = unit and live[unit]
    if plate then live[unit] = nil if signs[plate] then signs[plate]:Hide() end end
end, "plates")
HG.On("QUEST_LOG_UPDATE", allQuests, "plates")

---------------------------------------------------------------------------
-- Writes the chosen values into the game's settings
function P.Paint()
    if not HG.parts.plates.running then return end
    local db = HG.DB("plates")
    if not STYLE[db.style] then db.style = "thin" end
    db.size = HG.Clamp(math.floor((HG.Num(db.size) or 3) + .5), 1, #P.SIZES)
    db.auras = HG.Clamp(math.floor((HG.Num(db.auras) or 1) * 10 + .5) / 10, .7, 1.4)
    local function flag(name, on) HG.CVar("plates", name, on and "1" or "0") end
    HG.CVar("plates", "nameplateStyle", STYLE[db.style])
    HG.CVar("plates", "nameplateSize", db.size)
    HG.CVar("plates", "nameplateAuraScale", db.auras)
    flag("nameplateShowEnemies", true)
    flag("nameplateShowClassColor", db.class)
    for _, name in ipairs({ "nameplateShowFriendlyPlayers", "nameplateShowFriendlyNpcs" }) do
        if db.friendly then leave(name) else flag(name, false) end
    end
    -- name and icon always; its target and the bright edge of a dangerous one with `casts`
    bits("nameplateCastBarDisplay", { true, true, db.casts, db.casts, db.casts })
    bits("nameplateThreatDisplay", { db.threat, db.threat, db.threat })
    bits("nameplateEnemyNpcAuraDisplay", { [2] = db.debuffs, [3] = db.debuffs })
    bits("nameplateEnemyPlayerAuraDisplay", { [2] = db.debuffs, [3] = db.debuffs })
    -- the game's own health text in the bar: the number, not the percent
    bits("nameplateInfoDisplay", { false, db.health })
    markSoon()
end
-- For the settings window
function P.Preset(name)
    local set, db = SET[name], HG.DB("plates")
    if not set or not db then return end
    for k, v in pairs(set) do db[k] = v end
    db.preset = name
    P.Paint()
end
function P.Set(key, value)
    local db = HG.DB("plates")
    if not db or type(db[key]) ~= type(value) or key == "bits" then return end
    db[key] = value
    if key ~= "mark" and key ~= "health" then db.preset = "own" end
    P.Paint()
end

local defaults = { preset = "solo", mark = true, quest = true, health = true, bits = {} }
for k, v in pairs(SET.solo) do defaults[k] = v end
HG.Part{ key = "plates", title = L.PART, defaults = defaults,
    clash = { "Plater", "Platynator", "EasyDefaultPlates", "EllesmereUINameplates" },
    enable = function()
        if not mark then build() end
        P.Paint()
    end,
    disable = function()
        bitsBack()
        paintMark()
        for _, s in pairs(signs) do s:Hide() end
    end,
}
