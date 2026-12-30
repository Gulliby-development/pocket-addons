-- Our Edit Mode layout: the game's own frames stand where the player put them, through the game's own system,
-- never through SetPoint. The way the layout is saved and switched to is Handheld Takko's (Setup.lua of Handheld
-- Takko, GPL-3.0). Nothing here reads or opens the game's Edit Mode window.
local _, ns = ...
local HG, U, L = ns.HG, ns.Setup, ns.Setup.L
local Y = {}
U.Layout = Y
Y.NAME = "Pocket GUI"
Y.V = 14 -- raise it when what we write into the layout changes: the player is then asked to put it on again

-- key, system and index of the game's Edit Mode, its box on the 1024 by 768 board (the frame's real size at 100%,
-- which is bigger than what one sees of it), size = { setting, lowest, step, highest } in percent, set = other settings.
-- System, setting and index are names of the game's Enum: a name this client lacks leaves that row or setting out.
local UF, AF, AB = "EditModeUnitFrameSystemIndices", "EditModeAuraFrameSystemIndices", "EditModeActionBarSystemIndices"
local UNIT = { "EditModeUnitFrameSetting", "FrameSize", 100, 5, 200 }
local US = "EditModeUnitFrameSetting"
local PAD = "EditModeGamepadMainActionBarSetting"
local CF = "EditModeChatFrameSetting"
local AS = "EditModeAuraFrameSetting"
local AURA = { AS, "IconSize", 50, 10, 200 }
local BAR = { "EditModeActionBarSetting", "IconSize", 50, 10, 200 }
Y.GAME = {
    { key = "player", system = "UnitFrame", index = { UF, "Player" }, x = 135, y = 565, w = 232, h = 100, at = "BOTTOM", size = UNIT },
    { key = "target", system = "UnitFrame", index = { UF, "Target" }, x = 658, y = 565, w = 232, h = 100, at = "BOTTOM", size = UNIT, set = { { US, "BuffsOnTop", 1 } } },
    { key = "focus", system = "UnitFrame", index = { UF, "Focus" }, x = 800, y = 375, w = 232, h = 100, at = "BOTTOM", size = UNIT,
        set = { { US, "UseLargerFrame", 1 }, { US, "BuffsOnTop", 1 } } },
    -- under the player's health: our box (101 by 25) stands in the middle of the game's frame, its left edge on the health's
    { key = "pet", system = "UnitFrame", index = { UF, "Pet" }, x = 142, y = 639, w = 120, h = 49, at = "BOTTOM", size = UNIT },
    { key = "party", system = "UnitFrame", index = { UF, "Party" }, x = 49, y = 178, w = 90, h = 234, size = UNIT,
        -- the gamepad interface draws a party as raid style frames whatever this says: so as big as our tiles, 90 by 44
        -- (the sliders count in steps of 2 from 72 and 36), under each other, no rim. Its first 14 are the title we hide
        set = { { US, "UseRaidStylePartyFrames", 1 }, { US, "ShowPartyFrameBackground", 0 }, { US, "UseHorizontalGroups", 0 }, { US, "DisplayBorder", 0 },
            { US, "FrameWidth", 9 }, { US, "FrameHeight", 4 } } },
    -- the same tiles at the same place: the first group stands where the party stood, each further one to its right
    { key = "raid", system = "UnitFrame", index = { UF, "Raid" }, x = 51, y = 178, w = 450, h = 234,
        set = { { US, "RaidGroupDisplayType", 0 }, { US, "FrameWidth", 9 }, { US, "FrameHeight", 4 }, { US, "DisplayBorder", 0 } } },
    -- Compact: one set of buttons, the one the held trigger chooses. The game's preset shows all three pages at once.
    { key = "pad", system = "GamepadMainActionBar", x = 184, y = 486, w = 656, h = 202,
        set = { { PAD, "Compact", 1 }, { PAD, "ShowEmptyBars", 1 }, { PAD, "ShowButtonPrompts", 1 }, { PAD, "ShowHighlight", 1 }, { PAD, "ShouldExpand", 1 } },
        raw = { [0] = 1, [2] = 1 } }, -- the same by number, as Handheld Takko writes them, for a client whose names differ
    { key = "cast", system = "CastBar", x = 408, y = 459, w = 208, h = 11, size = { "EditModeCastBarSetting", "BarSize", 100, 10, 150 },
        set = { { "EditModeCastBarSetting", "LockToPlayerFrame", 0 }, { "EditModeCastBarSetting", "ShowCastTime", 1 } } },
    { key = "stances", system = "ActionBar", index = { AB, "StanceBar" }, x = 151, y = 550, w = 176, h = 30, at = "BOTTOM", size = BAR },
    { key = "petbar", system = "ActionBar", index = { AB, "PetActionBar" }, x = 340, y = 440, w = 344, h = 30, size = BAR },
    { key = "map", system = "Minimap", x = 826, y = 0, w = 198, h = 198, size = { "EditModeMinimapSetting", "Size", 50, 10, 200 }, start = .9,
        set = { { "EditModeMinimapSetting", "HeaderUnderneath", 1 } } }, -- the map stands inside a bigger frame: the part "map" puts it into the corner of that one
    -- seven a row, then the next one under it: a longer row would reach the guide's arrow in the middle
    { key = "buffs", system = "AuraFrame", index = { AF, "BuffFrame" }, x = 585, y = 14, w = 260, h = 85, at = "TOPRIGHT", size = AURA,
        set = { { AS, "IconDirection", 0 }, { AS, "IconWrap", 0 }, { AS, "IconLimitBuffFrame", 7 } } },
    -- The game's frame is as big as all sixteen debuffs whatever is on it, and the first one stands in the corner it grows
    -- from: five a row (as wide as the stances under it), from the middle of the screen to the left, further rows upwards.
    { key = "debuffs", system = "AuraFrame", index = { AF, "DebuffFrame" }, x = 151, y = 514, w = 175, h = 30, at = "BOTTOM", size = AURA,
        set = { { AS, "IconDirection", 0 }, { AS, "IconWrap", 1 }, { AS, "IconLimitDebuffFrame", 5 } } },
    { key = "chat", system = "ChatFrame", x = 6, y = 26, w = 380, h = 120,
        set = { { CF, "WidthHundreds", 3 }, { CF, "WidthTensAndOnes", 80 }, { CF, "HeightHundreds", 1 }, { CF, "HeightTensAndOnes", 20 } } },
    { key = "tooltip", system = "HudTooltip", x = 790, y = 392, w = 222, h = 120 },
    { key = "tracker", system = "ObjectiveTracker", x = 789, y = 186, w = 235, h = 150 },
    { key = "xp", system = "StatusTrackingBar", index = { "EditModeStatusTrackingBarSystemIndices", "StatusTrackingBar1" },
        x = 316, y = 750, w = 398, h = 14, size = { "EditModeStatusTrackingBarSetting", "Size", 50, 5, 130 } },
}
local BY = {}
for _, g in ipairs(Y.GAME) do BY[g.key] = g end
local function enum(group, name) local e = Enum and Enum[group] return e and e[name] end

---------------------------------------------------------------------------
-- Places of the game's frames, kept per screen shape like ours. scale is the size setting: 1 = 100%.
local function saved(make)
    local all, shape = U.DB().game, HG.Shape()
    if type(all[shape]) ~= "table" then if not make then return {} end all[shape] = {} end
    return all[shape]
end
local POINTS = { CENTER = 1, TOP = 1, BOTTOM = 1, LEFT = 1, RIGHT = 1, TOPLEFT = 1, TOPRIGHT = 1, BOTTOMLEFT = 1, BOTTOMRIGHT = 1 }

-- Our unit frames stand in the middle of the game's and keep their own size, so the game's size does nothing then
function Y.Sizable(g) return g.size ~= nil and not (g.size == UNIT and HG.parts.units ~= nil and HG.State("units") == "on") end
-- The nearest size the game's setting has
function Y.Snap(key, scale)
    local s = BY[key].size
    if not s or not Y.Sizable(BY[key]) then return 1 end
    local pct = HG.Clamp(scale * 100, s[3], s[5])
    return (s[3] + math.floor((pct - s[3]) / s[4] + .5) * s[4]) / 100
end
-- point, x, y, scale, and true when the player moved it
function Y.PlaceOf(key)
    local g, s = BY[key], saved()[key]
    if HG.Custom() and type(s) == "table" and POINTS[s.point] and HG.Num(s.x) and HG.Num(s.y) then
        return s.point, s.x, s.y, Y.Snap(key, HG.Num(s.scale) or g.start or 1), true
    end
    local point, x, y = HG.Home(g)
    return point, x, y, g.start or 1, false
end
function Y.Move(key, point, x, y, scale)
    if not BY[key] or not POINTS[point] then return end
    saved(true)[key] = { point = point, x = x, y = y, scale = scale }
end
function Y.Own(shape)
    local n = 0
    for key, p in pairs(type(U.DB().game[shape]) == "table" and U.DB().game[shape] or {}) do if BY[key] and type(p) == "table" then n = n + 1 end end
    return n
end
function Y.Reset(key) if key then saved()[key] = nil else U.DB().game[HG.Shape()] = nil end end

-- The places of the parts that run. A part may have a switch of the same name for one frame ("cast" of the bars):
-- with it off the game's own frame shows, and the editor offers that one.
-- The quest list has three answers: ours, the game's or none at all.
local function shown(db, key)
    if key == "quests" and type(db.quests) == "string" then return db.quests == "list" end
    return db[key] ~= false
end
function Y.Ours()
    local out = {}
    for _, p in ipairs(HG.PlaceList()) do
        local db = p.part and HG.parts[p.part] and HG.DB(p.part)
        if not db or HG.State(p.part) == "on" and shown(db, p.key) then out[#out + 1] = p end
    end
    return out
end
-- The game's frames the editor shows: not those a part of ours draws itself, under the same key
function Y.Rows()
    local ours, out = {}, {}
    for _, p in ipairs(Y.Ours()) do ours[p.key] = true end
    local map = HG.parts.map and HG.State("map") == "on" and HG.DB("map")
    ours.tracker = map and type(map.quests) == "string" and map.quests ~= "game" or nil
    for _, g in ipairs(Y.GAME) do
        if not ours[g.key] and enum("EditModeSystem", g.system) then out[#out + 1] = g end
    end
    return out
end

---------------------------------------------------------------------------
-- The layout itself
local function layouts()
    if not (C_EditMode and C_EditMode.GetLayouts and C_EditMode.SaveLayouts and C_EditMode.SetActiveLayout) then return end
    local info, mgr = C_EditMode.GetLayouts(), EditModePresetLayoutManager
    if type(info) ~= "table" or type(info.layouts) ~= "table" or not HG.Num(info.activeLayout) then return end
    local presets = mgr and mgr.GetCopyOfPresetLayouts and mgr:GetCopyOfPresetLayouts()
    if type(presets) ~= "table" or #presets == 0 then return end
    return info, presets, info.layouts
end
-- ("Handheld GUI" is our layout from before 0.5: the next write gives it the new name)
local function isOurs(l) return (l.layoutName == Y.NAME or l.layoutName == "Handheld GUI") and l.layoutType == Enum.EditModeLayoutType.Account end

-- What of ours the layout holds, as one line: written down when it is saved, so any other place since then shows
local function sign()
    local out = {}
    for _, g in ipairs(Y.GAME) do
        local point, x, y, scale = Y.PlaceOf(g.key)
        out[#out + 1] = ("%s %s %.1f %.1f %.2f"):format(g.key, point, x, y, scale)
    end
    return table.concat(out, ";")
end
-- "none" (the game gives no layouts), "off" (another one is active), "other" (ours, made for the other screen
-- shape), "old" (places moved since), "on"
function Y.State()
    local info, presets, own = layouts()
    if not info then return "none" end
    local l, db = own[info.activeLayout - #presets], U.DB()
    if not l or not isOurs(l) then return "off" end
    return db.shape ~= HG.Shape() and "other" or ((db.sign and db.sign ~= sign() or not db.sign and db.dirty) or (HG.Num(db.layoutV) or 1) < Y.V) and "old" or "on"
end

local function putRaw(system, setting, value)
    system.settings = type(system.settings) == "table" and system.settings or {}
    for _, s in ipairs(system.settings) do if s.setting == setting then s.value = value return end end
    table.insert(system.settings, { setting = setting, value = value })
end
local function put(system, group, name, value)
    local setting = enum(group, name)
    if setting then putRaw(system, setting, value) end
end

-- Our places written into a layout's systems. Every other system of the game stays as it is there.
function Y.Fill(layout)
    local n = 0
    for _, g in ipairs(Y.GAME) do
        local id, index = enum("EditModeSystem", g.system), g.index and enum(g.index[1], g.index[2])
        for _, s in ipairs(id and (index or not g.index) and layout.systems or {}) do
            if s.system == id and (not g.index or s.systemIndex == index) then
                local point, x, y, scale = Y.PlaceOf(g.key)
                s.anchorInfo = { point = point, relativeTo = "UIParent", relativePoint = point, offsetX = x, offsetY = y }
                s.anchorInfo2, s.isInDefaultPosition = nil, false
                -- the game keeps a slider as its step, not as its percent
                if g.size then put(s, g.size[1], g.size[2], math.floor((scale * 100 - g.size[3]) / g.size[4] + .5)) end
                for _, set in ipairs(g.set or {}) do put(s, unpack(set)) end
                for setting, value in pairs(g.raw or {}) do putRaw(s, setting, value) end
                n = n + 1
                break
            end
        end
    end
    return n
end

-- Writes our layout and makes it the active one. fresh: from the game's gamepad preset again, else what the
-- player changed in our layout in the game's own Edit Mode stays. Returns true, or false and why
-- ("fight", "open", "none", "full"). The caller reloads the UI inside the player's press.
function Y.Apply(fresh)
    if HG.InCombat() then return false, "fight" end
    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return false, "open" end
    local info, presets, own = layouts()
    if not info then return false, "none" end
    local account = Enum.EditModeLayoutType.Account
    local slot, last, count = nil, 0, 0
    for i, l in ipairs(own) do
        if l.layoutType == account then
            count, last = count + 1, i
            if isOurs(l) then slot = i end
        end
    end
    local new
    if slot and not fresh and type(own[slot].systems) == "table" then new = own[slot]
    else
        local style = enum("InputDeviceInterfaceType", "Gamepad")
        for _, p in ipairs(presets) do if style and p.interfaceStyle == style then new = U.Copy(p) end end
        new = new or U.Copy(presets[1])
        new.layoutIndex = nil
    end
    new.layoutName, new.layoutType = Y.NAME, account
    if type(new.systems) ~= "table" or Y.Fill(new) == 0 then return false, "none" end

    local added = not slot
    if added then
        local most = Constants and Constants.EditModeConsts and Constants.EditModeConsts.EditModeMaxLayoutsPerType or 5
        if count >= most then return false, "full" end
        slot = last + 1
    end
    -- what was active before ours, to give it back
    local db, i = U.DB(), info.activeLayout
    local was = own[i - #presets]
    if i <= #presets then db.former = { preset = i }
    elseif was and not isOurs(was) then db.former = { name = was.layoutName, type = was.layoutType } end

    if added then table.insert(own, slot, new) else own[slot] = new end
    local all = {}
    for _, l in ipairs(presets) do all[#all + 1] = l end
    for _, l in ipairs(own) do all[#all + 1] = l end
    info.layouts, info.activeLayout = all, #presets + slot
    C_EditMode.SaveLayouts(info)
    if added and C_EditMode.OnLayoutAdded then pcall(C_EditMode.OnLayoutAdded, #presets + slot, true, true) end
    pcall(C_EditMode.SetActiveLayout, #presets + slot)
    db.shape, db.dirty, db.layoutV, db.sign = HG.Shape(), nil, Y.V, sign()
    return true
end

-- The name of the layout that was active before ours, nil when there is none to go back to
function Y.Former()
    local info, presets, own = layouts()
    local f = info and U.DB().former
    if not f then return end
    if f.preset then return presets[f.preset] and presets[f.preset].layoutName, f.preset end
    for i, l in ipairs(own) do if l.layoutName == f.name and l.layoutType == f.type then return l.layoutName, #presets + i end end
end
function Y.GiveBack()
    if HG.InCombat() then return false, "fight" end
    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return false, "open" end
    local _, index = Y.Former()
    if not index then return false, "none" end
    C_EditMode.SetActiveLayout(index)
    return true
end

-- Inside the player's press: write or give back, then load the UI anew, so the game places its frames by itself
-- and not in the middle of our code. Says why not, when not.
function U.Reload() C_UI.Reload() end
local function finish(ok, why)
    if ok then U.Reload() else HG.Say(L["ERR_" .. why]) end
    return ok, why
end
function U.ApplyLayout(fresh) return finish(Y.Apply(fresh)) end
function U.GiveBack() return finish(Y.GiveBack()) end
