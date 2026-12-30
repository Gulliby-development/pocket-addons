-- Tests of the part "units", owned by its thread. W is the fake client, W.Load() starts the addon.
-- The fake here adds what this part needs: parents, points, regions, children, and the game's own unit frames.
local W, test, same = ...
local P = "units"
local real = CreateFrame
-- the other parts get the fake client back as it was
local function copy(t) local o = {} for k, v in next, t do o[k] = v end return o end
local function restore(t, old) for k in next, copy(t) do if old[k] == nil then rawset(t, k, nil) end end for k, v in next, old do rawset(t, k, v) end end
local before = { { _G, copy(_G) }, { UIParent, copy(UIParent) }, { W, copy(W) }, { W.addons, copy(W.addons) }, { W.cvars, copy(W.cvars) }, { Enum, copy(Enum) } }
local world -- who is there: unit -> { name, class, level, hp, max, power, player, reaction }

local function family(f, kind, parent)
    f.kind, f.parent, f.regions, f.children, f.points, f.flevel = kind, parent, {}, {}, {}, 1
    local set = {
        GetObjectType = function() return kind end, GetParent = function(s) return s.parent end,
        GetRegions = function(s) return unpack(s.regions) end, GetChildren = function(s) return unpack(s.children) end,
        SetPoint = function(s, p, a, b, c, d)
            if type(a) ~= "table" then a, b, c, d = s.parent, p, a, b elseif type(b) ~= "string" then b, c, d = p, b, c end
            s.point = { p, a, b, c or 0, d or 0 } s.points[#s.points + 1] = s.point
        end,
        ClearAllPoints = function(s) s.points = {} end,
        SetAllPoints = function(s, to) s.points = { { "TOPLEFT", to or s.parent, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", to or s.parent, "BOTTOMRIGHT", 0, 0 } } end,
        IsVisible = function(s) while s do if not s.shown then return false end s = s.parent end return true end,
        SetFrameLevel = function(s, n) s.flevel = n end, GetFrameLevel = function(s) return s.flevel end,
        GetEffectiveScale = function(s) local v = 1 while s do v = v * (s.scale or 1) s = s.parent end return v end,
        SetVertexColor = function(s, r, g, b, a) s.color = { r, g, b, a or 1 } if a or s.gameside then s.alpha = a or 1 end end,
        SetColorTexture = function(s, r, g, b, a) s.texture, s.color = "flat", { r, g, b, a or 1 } end,
        SetTextColor = function(s, r, g, b) s.color = { r, g, b, 1 } end, SetFont = function(s, _, n) s.size = n return true end,
        SetStatusBarColor = function(s, r, g, b) s.color = { r, g, b, 1 } end, SetAtlas = function(s, a) s.texture = a end,
        GetStatusBarTexture = function(s) s.fill = s.fill or s:CreateTexture() return s.fill end,
        SetTimerDuration = function(s, d, _, way) s.timer = { d, way } end,
        SetHitRectInsets = function(s, ...) s.insets = { ... } end, GetHitRectInsets = function(s) return unpack(s.insets or { 0, 0, 0, 0 }) end,
        SetJustifyH = function(s, v) s.just = v end, SetSpriteSheetCell = function(s, i) s.cell = i end, EnableMouse = function(s, v) s.mouse = v end,
        SetAlphaFromBoolean = function(s, v, a, b) s.alpha = W.Peek(v) and a or b end,
        SetVertexColorFromBoolean = function(s, v, a, b) s.color = W.Peek(v) and a or b end,
        SetFrameStrata = function() end,
    }
    for k, v in pairs(set) do rawset(f, k, v) end
    return f
end
local function make(kind, name, parent, template)
    if kind == "AuraContainer" and not W.auraBox then error("unknown frame type") end
    local f = family(real(kind, name, nil, nil), kind, parent)
    if parent and parent.children then table.insert(parent.children, f) end
    for _, k in ipairs({ "Texture", "FontString", "MaskTexture" }) do
        rawset(f, "Create" .. k, function(s, _, layer, _, sub)
            local r = family(real("Frame"), k, s)
            W.frames[#W.frames] = nil
            r.layer, r.sub, r.gameside = layer or "ARTWORK", sub or 0, s.gameside
            table.insert(s.regions, r)
            return r
        end)
    end
    if template and template:find("Secure") then
        f.secure = true
        for _, k in ipairs({ "SetPoint", "ClearAllPoints", "Show", "Hide", "SetShown", "SetSize", "SetScale", "EnableMouse", "SetHitRectInsets" }) do
            local old = f[k]
            rawset(f, k, function(...) if W.combat and not W.game then W.blocked[#W.blocked + 1] = k end return old(...) end)
        end
    end
    if kind == "AuraContainer" then
        f.groups = {}
        rawset(f, "SetUnit", function(s, u) s.unit = u end)
        rawset(f, "AddAuraGroup", function(s, key, filter, o)
            local btn = make("AuraButton", nil, s)
            for _, m in ipairs({ "SetIcon", "SetDurationCooldown", "SetApplicationCount", "AddDispelTypeTexture" }) do rawset(btn, m, function(b, r) assert(r) b[m .. "Got"] = r end) end
            o.initializeFrame(btn)
            assert(btn.SetIconGot and btn.SetApplicationCountGot and btn.SetDurationCooldownGot)
            s.groups[#s.groups + 1] = { key = key, filter = filter, o = o }
        end)
        rawset(f, "UpdateAllAuras", function(s) s.looked = (s.looked or 0) + 1 end)
    end
    return f
end

-- What the game itself does is allowed in a fight
local function game(fn, ...) W.game = true fn(...) W.game = false end

local function client()
    family(UIParent, "Frame") UIParent.points = nil
    UIParent.shown = true
    W.auraBox, W.group = true, false
    world = { player = { name = "Гулли", class = "PALADIN", player = true, level = 20, hp = 86, max = 100, power = 61, pmax = 100 } }
    CreateFrame = make
    CreateColor = function(r, g, b, a) return { r, g, b, a } end
    AnchorUtil = { FlowDirection = { Right = 1, Up = 2 } }
    Enum.CustomAuraButtonDispelTypeTextureStyle = { PreserveAsset = 3 }
    CurveConstants = { ScaleTo100 = {} }
    W.addons.Blizzard_AuraContainer = true
    local function u(k, default) return function(unit) local w = world[unit] if not w then return default end return w[k] == nil and default or w[k] end end
    UnitName, UnitLevel, UnitEffectiveLevel = u("name"), u("level", 0), nil
    UnitHealth, UnitHealthMax, UnitPower, UnitPowerMax = u("hp", 0), u("max", 0), u("power", 0), u("pmax", 0)
    UnitHealthPercent = function(unit) local w = world[unit] if not w then return 0 end local v = W.Peek(w.hp) / W.Peek(w.max) * 100 return issecretvalue(w.hp) and W.Hide(v) or v end
    UnitPowerType = function(unit) return 0, world[unit] and world[unit].token or "MANA" end
    UnitClass = function(unit) local w = world[unit] return "?", w and w.class end
    UnitExists = function(unit) return world[unit] ~= nil end
    UnitIsPlayer, UnitIsConnected, UnitIsDeadOrGhost, UnitIsGhost = u("player", false), u("online", true), u("dead", false), u("ghost", false)
    UnitIsTapDenied, UnitReaction, UnitClassification = u("tap", false), u("reaction"), u("kind", "normal")
    UnitCanAttack = function(_, unit) return world[unit] ~= nil and (world[unit].reaction or 5) <= 4 end
    UnitInRange, UnitIsGroupLeader, GetRaidTargetIndex, GetReadyCheckStatus = u("near", true), u("leader", false), u("mark"), u("ready")
    UnitThreatSituation = function(_, unit) return world[unit] and world[unit].threat end
    UnitCastingInfo = function(unit) local c = world[unit] and world[unit].cast if c then return c[1], c[1], 1, 0, 0, false, "id", c[2], 5 end end
    UnitChannelInfo = function(unit) local c = world[unit] and world[unit].channel if c then return c[1], c[1], 1, 0, 0, false, c[2], 5 end end
    UnitCastingDuration, UnitChannelDuration = function() return "cast" end, function() return "channel" end
    SetPortraitTexture = function(t, unit) t.texture = "face:" .. unit end
    HasPetUI = function() return true, world.pet and world.pet.mood ~= nil end
    C_PetInfo = { GetPetHappiness = function() return world.pet and world.pet.mood, 100, 0 end }
    GetComboPoints = function() return W.combo or 0 end
    IsInGroup = function() return W.group end
    IsInRaid = function() return W.raid or false end
    W.cvars.showTargetOfTarget, W.cvars.showPartyPets = "0", "1"

    -- the game's frames, with the pieces the part touches
    local function piece(parent, ...)
        for _, k in ipairs({ ... }) do local c = make("Frame", nil, parent) parent[k] = c end
    end
    local function frame(name, w, h, parent)
        local f = make("Button", name, parent or UIParent, "SecureUnitButtonTemplate")
        f.gameside = true
        f.w, f.h, f.shown = w, h, false
        return f
    end
    local function place(f, x, y) f.points = { { "TOPLEFT", UIParent, "TOPLEFT", x, -y } } end
    local pl = frame("PlayerFrame", 232, 100) piece(pl, "PlayerFrameContainer", "PlayerFrameContent") pl.shown = true place(pl, 87, 487)
    for _, n in ipairs({ "TargetFrame", "FocusFrame" }) do
        local f = frame(n, 232, 100) piece(f, "TargetFrameContainer", "TargetFrameContent", "spellbar")
        f.insets = { 0, 5, 4, 9 }
        local t = frame(n .. "ToT", 120, 49, f) t.portrait = t:CreateTexture() t.bar = make("StatusBar", nil, t) t:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 12, 10)
    end
    place(TargetFrame, 779, 489) place(FocusFrame, 700, 320)
    local pet = frame("PetFrame", 120, 49, pl) pet.flash = pet:CreateTexture() pet.mask = pet:CreateMaskTexture() pet.bar = make("StatusBar", nil, pet)
    place(pet, 86, 575)
    ComboFrame = make("Frame", nil, TargetFrame) piece(ComboFrame, "p1", "p2")
    PartyFrame = make("Frame", nil, UIParent) PartyFrame.w, PartyFrame.h, PartyFrame.shown = 120, 250, false
    place(PartyFrame, 96, 226)
    local index = getmetatable(PartyFrame).__index
    setmetatable(PartyFrame, { __index = function(t, k) if k:find("^MemberFrame") then return nil end return index(t, k) end })
    piece(PartyFrame, "Background")
    W.Party = function(n)
        game(function()
            W.group = n > 0
            for i = 1, 4 do
                local f = PartyFrame["MemberFrame" .. i]
                if n > 0 and not f then
                    f = frame(nil, 120, 53, PartyFrame) f.art = f:CreateTexture() piece(f, "Overlay")
                    f.points = { { "TOPLEFT", PartyFrame, "TOPLEFT", 0, -(i - 1) * 63 } }
                    PartyFrame["MemberFrame" .. i] = f
                end
                if f then f:SetShown(i <= n) end
            end
            PartyFrame:SetShown(n > 0)
        end)
        W.Fire("GROUP_ROSTER_UPDATE") W.Run(.1)
    end
end
-- The game shows its frame, then tells
local function target(w, tot) world.target, world.targettarget = w, tot
    game(function() TargetFrame:SetShown(w ~= nil) TargetFrameToT:SetShown(tot ~= nil) end) W.Fire("PLAYER_TARGET_CHANGED") end
local function focus(w) world.focus = w game(FocusFrame.SetShown, FocusFrame, w ~= nil) W.Fire("PLAYER_FOCUS_CHANGED") end
local function pet(w) world.pet = w game(PetFrame.SetShown, PetFrame, w ~= nil) W.Fire("UNIT_PET", "player") end
local boar = function() return { name = "Кабан", class = "WARRIOR", level = 19, hp = 42, max = 100, power = 0, pmax = 0, reaction = 2 } end

local function load(db) client() W.Load(db) return W.ns.Units, W.HG end
local function box(U, unit, n) return U.units[unit][n or 1] end

test("units: the player's and the target's boxes over see-through game frames", function()
    local U, HG = load()
    same(HG.State(P), "on")
    local p = box(U, "player")
    same(p:IsVisible(), true) same(p.name.text, "Гулли") same(p.pct.text, "86%") same(p.num.text, "86") same(p.level, nil, "your own level stands on the experience bar")
    same(PlayerFrame.PlayerFrameContainer.alpha, 0) same(PlayerFrame.PlayerFrameContent.alpha, 0) same(PlayerFrame.alpha, 1, "the frame itself stays")
    same(box(U, "target"):IsVisible(), false)
    target(boar(), world.player)
    local t = box(U, "target")
    same(t:IsVisible(), true) same(t.name.text, "Кабан") same(t.pct.text, "42%") same(t.num.text, "42") same(t.power.shown, false, "no mana, no bar")
    same(box(U, "targettarget").name.text, "Гулли")
    same(TargetFrame.spellbar.scale, .001, "the game's cast bar")
    world.target.hp = 10 W.Fire("UNIT_HEALTH", "target") same(t.pct.text, "10%")
    world.target.dead = true W.Fire("UNIT_HEALTH", "target") same(t.pct.text, "Труп") same(t.num.text, "")
    target() same(t:IsVisible(), false)
end)

test("units: no box of ours is a child of a game frame, and no field is written into one", function()
    local U = load()
    target(boar(), world.player) focus(boar()) pet({ name = "Волк", level = 20, hp = 5, max = 10, mood = 1 })
    local before = {}
    for _, f in ipairs({ PlayerFrame, TargetFrame, FocusFrame, PetFrame, TargetFrameToT }) do for _, c in ipairs(f.children) do before[c] = true end end
    W.Party(2)
    for _, b in ipairs(U.boxes) do
        same(b.parent, U.layer) same(before[b], nil)
        for _, g in ipairs({ PlayerFrame, TargetFrame, FocusFrame, PetFrame, TargetFrameToT, PartyFrame, PartyFrame.MemberFrame1 }) do
            for k, v in pairs(g) do assert(v ~= b, "a box in the game's table: " .. tostring(k)) end
        end
    end
end)

test("units: ranks, levels and colours", function()
    local U = load()
    local t = box(U, "target")
    local w = boar() w.level, w.kind = 23, "rareelite" target(w)
    same(t.level.text, "23+") same(t.level.color[1], .95, "3 above: a warning") same(t.ring, nil, "no face, no ring")
    w = boar() w.level, w.kind = -1, "worldboss" target(w) same(t.level.text, "??+")
    w = boar() w.reaction = 4 target(w) same(t.name.color[2], .85, "neutral")
    w = boar() w.mark = 8 target(w) same(t.signs.mark.shown, true) same(t.signs.mark.cell, 8)
    target({ name = "Маг", class = "MAGE", player = true, level = 20, hp = 1, max = 1 }) same(t.name.color[3], .92, "a mage's colour")
end)

test("units: pet's mood, focus, casts", function()
    local U = load()
    pet({ name = "Волк", level = 20, hp = 5, max = 10, mood = 1 })
    local b = box(U, "pet") same(b:IsVisible(), true) same(b.mood.shown, true) same(b.mood.texture, "UI-PetMad")
    world.pet.mood = 3 W.Fire("UNIT_HAPPINESS", "pet") same(b.mood.texture, "UI-PetHappiness")
    world.pet.mood = nil W.Fire("UNIT_HAPPINESS", "pet") same(b.mood.shown, false, "a warlock's demon has no mood")
    focus(boar())
    local f = box(U, "focus") same(f.cast.shown, false)
    world.focus.cast = { "Огненный шар", true } W.Fire("UNIT_SPELLCAST_START", "focus")
    same(f.cast.shown, true) same(f.cast.text.text, "Огненный шар") same(f.cast.bar.timer[2], 0) same(f.cast.bar.fill.color[1], .45, "cannot be interrupted")
    world.focus.cast = nil W.Fire("UNIT_SPELLCAST_STOP", "focus") same(f.cast.shown, false)
    world.focus.channel = { "Похищение жизни", false } W.Fire("UNIT_SPELLCAST_CHANNEL_START", "focus") same(f.cast.bar.timer[2], 1) same(f.cast.bar.fill.color[1], .82)
    target(world.focus) same(box(U, "target").cast.shown, true, "a cast that already runs") target(boar()) same(box(U, "target").cast.shown, false)
end)

test("units: the party, you first, nothing alone or in a raid", function()
    local U = load()
    for i = 1, 4 do world["party" .. i] = { name = "Друг " .. i, class = "MAGE", player = true, level = 20, hp = 50, max = 100, power = 5, pmax = 10, near = i ~= 2 } end
    same(U.units.party1, nil, "nothing is built alone")
    W.Party(2)
    same(box(U, "player", 2):IsVisible(), true) same(box(U, "party1"):IsVisible(), true) same(box(U, "party2"):IsVisible(), true)
    same(box(U, "party3"):IsVisible(), false) same(box(U, "party2").alpha, .5, "far away") same(PartyFrame.MemberFrame1.art.alpha, 0)
    world.party1.online = false W.Fire("UNIT_CONNECTION", "party1") same(box(U, "party1").pct.text, "Офлайн")
    world.party1.ready, world.party1.leader = "notready", true W.Fire("READY_CHECK_CONFIRM", "party1", false)
    same(box(U, "party1").signs.ready.texture, "Interface\\RaidFrame\\ReadyCheck-NotReady") same(box(U, "party1").signs.lead.shown, true)
    W.Fire("READY_CHECK_FINISHED") W.Run(6) same(box(U, "party1").signs.ready.shown, false)
    W.raid = true W.Party(2) same(box(U, "player", 2):IsVisible(), false) W.raid = nil
    W.Party(0) same(box(U, "player", 2):IsVisible(), false) same(box(U, "party1"):IsVisible(), false)
end)

test("units: a fight with hidden values, a new target and a new member", function()
    local U = load()
    W.Party(1)
    world.party1 = { name = "Друг", class = "MAGE", player = true, level = 20, hp = 50, max = 100, power = 5, pmax = 10 }
    W.Fire("PLAYER_REGEN_DISABLED")
    same(box(U, "player").box.rim[1].color[1], .85, "a red edge in a fight")
    local H = W.Hide
    local w = { name = H("Босс"), class = H("MAGE"), player = false, level = 22, hp = H(30), max = H(100), power = H(3), pmax = H(10), mark = H(8), threat = H(3),
        near = H(false), cast = { H("Стрела"), H(true) }, reaction = 2, leader = H(true) }
    target(w, w) focus(w)
    local t = box(U, "target")
    same(t.pct.text, "30%") same(t.num.text, "30", "a hidden number") same(W.Peek(t.name.text), "Босс") same(t.signs.mark.shown, true) same(t.power.shown, true) same(t.cast.shown, true)
    for _, e in ipairs({ "UNIT_HEALTH", "UNIT_POWER_FREQUENT", "UNIT_NAME_UPDATE", "UNIT_THREAT_LIST_UPDATE", "UNIT_SPELLCAST_START", "UNIT_CONNECTION", "UNIT_PORTRAIT_UPDATE" }) do
        W.Fire(e, "target") W.Fire(e, H("target"))
    end
    world.party1 = w world.party2 = w
    W.Party(2) W.Run(1)
    pet({ name = "Волк", level = 20, hp = H(5), max = 10, mood = H(1) })
    W.Fire("PLAYER_ENTERING_WORLD") W.Fire("EDIT_MODE_LAYOUTS_UPDATED") W.Run(.2)
    W.HG.SetPart(P, false) same(t:IsVisible(), true, "waits for the fight's end")
    same(#W.blocked, 0)
    W.Fire("PLAYER_REGEN_ENABLED") same(t:IsVisible(), false)
end)

test("units: switched off, everything of the game is back; on again it works", function()
    local U, HG = load()
    pet({ name = "Волк", level = 20, hp = 5, max = 10 }) target(boar(), world.player) W.Party(1)
    same(TargetFrameToT.w, 100) same(TargetFrame.insets[1], 16) same(FocusFrameToT.mouse, false) same(W.cvars.showTargetOfTarget, "1") same(W.cvars.showPartyPets, "0")
    PetFrame.flash:SetVertexColor(1, 0, 0, .7) same(PetFrame.flash.alpha, 0, "the game coloured it") same(PetFrame.mask.alpha, 1)
    HG.SetPart(P, false)
    for _, r in ipairs({ PlayerFrame.PlayerFrameContainer, PlayerFrame.PlayerFrameContent, TargetFrame.TargetFrameContent, TargetFrameToT.portrait, TargetFrameToT.bar,
        PetFrame.flash, PetFrame.bar, FocusFrameToT, ComboFrame.p1, PartyFrame.Background, PartyFrame.MemberFrame1.art }) do same(r.alpha, 1) end
    same(TargetFrameToT.w, 120) same(TargetFrameToT.point[2], TargetFrame) same(TargetFrameToT.point[4], 12)
    same(TargetFrame.insets[2], 5) same(TargetFrame.insets[4], 9) same(TargetFrame.spellbar.scale, 1) same(FocusFrameToT.mouse, true)
    same(W.cvars.showTargetOfTarget, "0") same(W.cvars.showPartyPets, "1")
    PetFrame.flash:SetVertexColor(1, 0, 0, .7) same(PetFrame.flash.alpha, .7)
    for _, b in ipairs(U.boxes) do same(b:IsVisible(), false) end
    local n = #U.boxes
    target(boar()) W.Fire("PLAYER_TARGET_CHANGED") same(box(U, "target"):IsVisible(), false)
    HG.SetPart(P, true) same(box(U, "target"):IsVisible(), true) same(PlayerFrame.PlayerFrameContent.alpha, 0) same(#U.boxes, n, "built once") same(TargetFrameToT.w, 100)
end)

test("units: places, the wide screen, a scaled frame", function()
    W.Screen(1024, 768)
    local U, HG = load()
    local function at(f) return f.points[1][1], f.points[1][4], f.points[1][5] end
    local p, x, y = at(TargetFrameToT) same(p, "BOTTOM") same(x, 774 + 50 - 512) same(y, 768 - 552 - 28)
    HG.Move("units.tot", "CENTER", 10, 20, 2) p, x = at(TargetFrameToT) same(x, 5) same(box(U, "targettarget").scale, 2)
    TargetFrame.scale = .5 HG.Lay("units.tot") same(TargetFrameToT.scale, 4, "the box keeps its size in a scaled target")
    W.Screen(1365, 768) p, x = at(TargetFrameToT) same(p, "BOTTOM") same(x, 774 + 50 - 512) W.Screen(1024, 768)
end)

test("units: effects through the game's container, and a client without it", function()
    local U = load()
    target(boar())
    local seen = {}
    for _, f in ipairs(W.frames) do if rawget(f, "groups") then
        same(f.unit ~= nil, true) same(f.looked == nil and f.unit == "target", false, "looks at a new target")
        for _, g in ipairs(f.groups) do seen[f.unit .. ":" .. g.key] = g end
    end end
    same(seen["target:mine"].filter, "HARMFUL|PLAYER") same(seen["target:mine"].o.maxFrameCount + seen["target:others"].o.maxFrameCount, 8)
    same(seen["target:buffs"].o.maxFrameCount, 3) same(seen["target:buffs"].o.layout.elementWidth, 20) same(seen["focus:mine"] ~= nil, true)
    client() W.auraBox = false W.Load() target(boar()) focus(boar()) same(box(W.ns.Units, "target"):IsVisible(), true)
end)

test("units: a broken save, EllesmereUI beside it", function()
    for _, db in ipairs({ { parts = { units = 5 } }, { parts = { units = { on = "x", force = 3 } }, places = { ["4x3"] = { ["units.tot"] = { point = 5, x = "a" }, ["units.auras"] = 7 } } } }) do
        local U = load(db) target(boar(), world.player) same(box(U, "target"):IsVisible(), true)
    end
    W.addons.EllesmereUIUnitFrames = true
    local U, HG = load() same(HG.State(P), "clash") same(U.built, nil) same(PlayerFrame.PlayerFrameContent.alpha, 1)
    W.addons.EllesmereUIUnitFrames = nil
end)

if UNITS_PICTURE then UNITS_PICTURE(W, load, target, focus, pet, function() return world end) end
for _, b in ipairs(before) do restore(b[1], b[2]) end

test("units: with the pad the game draws the party as raid frames: our boxes lie over all five and follow the sorting", function()
    local U = load()
    for i = 1, 2 do world["party" .. i] = { name = "Друг " .. i, class = "MAGE", player = true, level = 20, hp = 50, max = 100, power = 5, pmax = 10 } end
    CompactPartyFrame = CreateFrame("Frame", "CompactPartyFrame", UIParent) CompactPartyFrame.shown = true
    CompactPartyFrame.memberUnitFrames = {}
    for i, unit in ipairs({ "party1", "player", "party2" }) do
        local f = CreateFrame("Button", nil, CompactPartyFrame) f.unit, f.shown = unit, true
        f.healthBar, f.selectionHighlight = CreateFrame("StatusBar", nil, f), f:CreateTexture()
        CompactPartyFrame.memberUnitFrames[i] = f
    end
    W.Fire("GROUP_ROSTER_UPDATE") W.Run(.1)
    same(#U.units.party1, 1) same(#U.units.party2, 1) same(#U.units.player, 2)
    same(CompactPartyFrame.memberUnitFrames[1].healthBar.alpha, 0) same(CompactPartyFrame.memberUnitFrames[1].selectionHighlight.alpha ~= 0, true, "the pad's mark stays")
    CompactPartyFrame.memberUnitFrames[1].unit, CompactPartyFrame.memberUnitFrames[3].unit = "party2", "party1"
    W.Fire("GROUP_ROSTER_UPDATE") W.Run(.1)
    same(U.units.party2[1].game, CompactPartyFrame.memberUnitFrames[1], "sorted anew")
    CompactPartyFrame = nil
end)

test("units: a raid is the same tiles, one column per group, growing to the right", function()
    local U = load()
    local names = {}
    for i = 1, 7 do world["raid" .. i] = { name = "Друг " .. i, class = "MAGE", player = true, level = 20, hp = 50, max = 100, power = 5, pmax = 10 } end
    local function group(n, units)
        local g = CreateFrame("Frame", "CompactRaidGroup" .. n, UIParent) g.shown, g.memberUnitFrames = true, {}
        for i = 1, 5 do local f = CreateFrame("Button", nil, g) f.unit, f.shown = units[i], units[i] ~= nil g.memberUnitFrames[i] = f end
        _G["CompactRaidGroup" .. n] = g names[#names + 1] = "CompactRaidGroup" .. n
        return g
    end
    local one, two = group(1, { "raid1", "raid2", "raid3", "raid4", "raid5" }), group(2, { "raid6" })
    W.raid = true W.Fire("GROUP_ROSTER_UPDATE") W.Run(.3)
    for i = 1, 6 do same(#U.units["raid" .. i], 1, "raid" .. i) end
    local a, b = U.units.raid1[1], U.units.raid6[1]
    same(a.game, one.memberUnitFrames[1]) same(b.game, two.memberUnitFrames[1]) same(U.units.raid7, nil, "an empty place has no tile")
    same(a:GetWidth(), 90) same(a:GetHeight(), 44)
    world.raid2.class = "PRIEST" U.Name(U.units.raid2[1]) local c = U.units.raid2[1].health.color
    same(.3 * c[1] + .59 * c[2] + .11 * c[3] < .51, true, "a white name reads on a priest's bar")
    -- somebody joins, two change places
    two.memberUnitFrames[2].unit, two.memberUnitFrames[2].shown = "raid7", true
    one.memberUnitFrames[1].unit, two.memberUnitFrames[1].unit = "raid6", "raid1"
    W.Fire("GROUP_ROSTER_UPDATE") W.Run(.3)
    same(U.units.raid7[1].game, two.memberUnitFrames[2]) same(U.units.raid6[1], a, "the tile follows its place") same(U.units.raid1[1], b)
    W.raid = nil for _, n in ipairs(names) do _G[n] = nil end
end)
