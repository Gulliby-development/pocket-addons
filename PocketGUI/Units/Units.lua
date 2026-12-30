-- P1: the player, the target, the target's target, the focus, the pet and the party.
-- The game's own frames stay where they are and take the clicks, the menu and the pad; we only make their picture
-- see-through and lay boxes of our own over them. Our boxes are children of a layer of ours, never of the game's
-- frames: the pad's navigation walks those frames' children, and a stranger there may cost the pad its buttons.
local _, ns = ...
local HG = ns.HG
local U = { boxes = {}, units = {} }
ns.Units = U
local KEY = "units"

U.L = HG.Texts("units")

---------------------------------------------------------------------------
-- What we change on the game's frames, kept in tables of ours, and how it goes back
local hidden, hooked, back = {}, setmetatable({}, { __mode = "k" }), {}

-- Makes a region or a frame of the game see-through. `vertex`: the game also colours it, and a colour brings the
-- alpha back, so it is taken away again after each one.
function U.Hide(r, vertex)
    if not r then return end
    if not hidden[r] then hidden[r] = HG.Num(r:GetAlpha()) or 1 end
    r:SetAlpha(0)
    if vertex and r.SetVertexColor and not hooked[r] then
        hooked[r] = true
        hooksecurefunc(r, "SetVertexColor", function() if hidden[r] then r:SetAlpha(0) end end)
    end
end
-- Everything drawn on a frame, but the children in `keep`
function U.Strip(f, keep)
    for _, r in ipairs({ f:GetRegions() }) do
        if r:GetObjectType() ~= "MaskTexture" then U.Hide(r, true) end
    end
    for _, c in ipairs({ f:GetChildren() }) do
        if not (keep and keep[c]) then U.Hide(c) end
    end
end
-- Changes the game's frame out of a fight; `undo` runs when the part stops
function U.Change(key, fn, undo)
    HG.AfterCombat("units:" .. key, function()
        if not U.on then return end
        if back[key] == nil then back[key] = undo end
        fn()
    end)
end
-- The frame takes touches only where our box is
function U.Touch(f, w, h)
    local was = { f:GetHitRectInsets() }
    U.Change("touch" .. tostring(f), function()
        local fw, fh, s = HG.Num(f:GetWidth()) or w, HG.Num(f:GetHeight()) or h, U.Scale(f)
        local x, y = (fw - w / s) / 2, (fh - h / s) / 2
        f:SetHitRectInsets(x, x, y, y)
    end, function() f:SetHitRectInsets(was[1] or 0, was[2] or 0, was[3] or 0, was[4] or 0) end)
end
-- A frame's scale against the screen's: the Edit Mode may scale it, our boxes keep their size
function U.Scale(f)
    local a, b = HG.Num(f:GetEffectiveScale()), HG.Num(UIParent:GetEffectiveScale())
    return a and b and a > 0 and b > 0 and a / b or 1
end

---------------------------------------------------------------------------
-- A box follows its game frame: shown while the frame is
function U.Attach(b, f)
    b.game = f
    if not hooked[f] then
        hooked[f] = true
        local function follow() local own = U.byGame[f] if own then U.Follow(own) end end
        f:HookScript("OnShow", follow)
        f:HookScript("OnHide", follow)
    end
    U.byGame[f] = b
end
U.byGame = setmetatable({}, { __mode = "k" })
function U.Follow(b)
    local show = U.on and b.game:IsVisible() or false
    b:SetShown(show)
    if show then U.Refresh(b) end
    if b.after then b.after(show) end
end

---------------------------------------------------------------------------
local function build()
    U.built = true
    U.layer = CreateFrame("Frame", nil, UIParent)
    U.layer:SetAllPoints()
    U.layer:SetFrameStrata("LOW")

    if PlayerFrame then
        local b = U.Box("player", { w = 200, h = 62, name = 16, health = 32, power = 8, pad = 0, state = true, count = true })
        b:SetPoint("CENTER", PlayerFrame)
        U.Attach(b, PlayerFrame)
    end
    if TargetFrame then
        local b = U.Box("target", { w = 200, h = 62, level = true, name = 16, health = 32, power = 8, pad = 0, threat = true, combo = true, count = true })
        b:SetPoint("CENTER", TargetFrame)
        U.Cast(b, 20)
        U.Attach(b, TargetFrame)
        U.TargetAuras(b)
    end
    if FocusFrame then
        local b = U.Box("focus", { w = 152, h = 34, name = 14, health = 30, power = 0, pad = 0, single = true })
        b:SetPoint("CENTER", FocusFrame)
        U.Cast(b, 18)
        U.Attach(b, FocusFrame)
        U.FocusAuras(b)
    end
    if TargetFrameToT then
        -- no event tells what happens to a target's target, so it is read five times a second while it shows
        local b = U.Box("targettarget", { w = 100, h = 28, name = 14, health = 26, power = 0, pad = 0, single = true, poll = .2 })
        b:SetPoint("CENTER", TargetFrameToT)
        U.Attach(b, TargetFrameToT)
        HG.Place{ key = "units.tot", title = U.L.TOT, part = KEY, frame = TargetFrameToT, x = 774, y = 552, w = 100, h = 28, at = "BOTTOM",
            lay = function(point, x, y, scale)
                if not U.on then return end
                local f, s = TargetFrameToT, U.Scale(TargetFrame)
                f:SetScale(scale / s)
                f:SetSize(100, 28)
                f:ClearAllPoints()
                f:SetPoint(point, UIParent, point, x / scale, y / scale)
                b:SetScale(scale)
            end }
    end
    if PetFrame then
        local b = U.Box("pet", { w = 101, h = 25, name = 11, health = 22, power = 0, pad = 0, single = true, mood = true })
        b:SetPoint("CENTER", PetFrame)
        U.Attach(b, PetFrame)
    end
end

-- Takes the game's picture away. Runs again when the game may have made something new.
local function paint()
    if PlayerFrame then
        U.Hide(PlayerFrame.PlayerFrameContainer) U.Hide(PlayerFrame.PlayerFrameContent)
        U.Touch(PlayerFrame, 200, 62)
    end
    for f, size in pairs({ TargetFrame = { 200, 62, "target" }, FocusFrame = { 152, 34, "focus" } }) do
        f = _G[f]
        if f then
            U.Hide(f.TargetFrameContainer) U.Hide(f.TargetFrameContent)
            U.Touch(f, size[1], size[2])
            -- The game fades this bar in and out by its alpha, so a tiny scale hides it. Its own switch
            -- (showTargetCastbar) does not work in this client: the code asks for the text, and "0" counts as yes.
            local bar = f.spellbar
            if bar then
                local was = HG.Num(bar:GetScale()) or 1
                U.Change("bar" .. size[3], function() bar:SetScale(.001) end, function() bar:SetScale(was) end)
            end
        end
    end
    if TargetFrameToT then
        U.Strip(TargetFrameToT)
        back.tot = back.tot or function()
            local f = TargetFrameToT
            f:SetScale(1) f:SetSize(120, 49) f:ClearAllPoints() f:SetPoint("TOPRIGHT", TargetFrame, "BOTTOMRIGHT", 12, 10)
        end
    end
    if FocusFrameToT then -- the focus has no target box in our set
        U.Hide(FocusFrameToT)
        U.Change("focustot", function() FocusFrameToT:EnableMouse(false) end, function() FocusFrameToT:EnableMouse(true) end)
    end
    if PetFrame then U.Strip(PetFrame) U.Touch(PetFrame, 101, 28) end
    if ComboFrame then for _, c in ipairs({ ComboFrame:GetChildren() }) do U.Hide(c) end end
    U.PaintParty()
end

HG.Part{ key = KEY, title = U.L.TITLE,
    defaults = {},
    clash = { "EllesmereUIUnitFrames" },
    enable = function()
        U.on = true
        if not U.built then build() end
        HG.CVar(KEY, "showTargetOfTarget", 1)
        HG.CVar(KEY, "showPartyPets", 0)
        HG.CVar(KEY, "raidFramesDisplayClassColor", 1) -- the raid frames we have no tile over (pets, main tanks)
        HG.CVar(KEY, "raidFramesDisplayPowerBars", 1)
        paint()
        U.layer:Show()
        for _, b in ipairs(U.boxes) do if b.game then U.Follow(b) end end
        U.FollowParty()
    end,
    disable = function()
        U.on = false
        if U.layer then U.layer:Hide() end
        for _, b in ipairs(U.boxes) do b:Hide() end
        for r, a in pairs(hidden) do hidden[r] = nil r:SetAlpha(a) end
        for key, undo in pairs(back) do back[key] = nil HG.Safe(undo) end
    end }

---------------------------------------------------------------------------
-- Events: a unit's event redraws only its own boxes
local function of(event, ...)
    local draw = { ... }
    HG.On(event, function(unit)
        for _, b in ipairs(U.units[HG.Str(unit)] or {}) do
            if b:IsShown() then for _, k in ipairs(draw) do U[k](b) end end
        end
    end, KEY)
end
of("UNIT_HEALTH", "Health") of("UNIT_MAXHEALTH", "Health") of("UNIT_CONNECTION", "Refresh") of("UNIT_FLAGS", "Health", "Name")
of("UNIT_POWER_FREQUENT", "Power") of("UNIT_POWER_UPDATE", "Power") of("UNIT_MAXPOWER", "Power") of("UNIT_DISPLAYPOWER", "Power")
of("UNIT_NAME_UPDATE", "Name") of("UNIT_LEVEL", "Name") of("UNIT_FACTION", "Name") of("UNIT_CLASSIFICATION_CHANGED", "Name")
of("UNIT_PORTRAIT_UPDATE", "Face") of("UNIT_MODEL_CHANGED", "Face") of("UNIT_IN_RANGE_UPDATE", "Range")
of("UNIT_HAPPINESS", "Mood")

-- Everybody's boxes, or one unit's
function U.All(unit)
    for _, b in ipairs(unit and U.units[unit] or U.boxes) do if b.game and U.on then U.Follow(b) end end
end
HG.On("PLAYER_TARGET_CHANGED", function() U.All("target") U.All("targettarget") U.Marks() end, KEY)
HG.On("UNIT_TARGET", function(unit) if HG.Str(unit) == "target" then U.All("targettarget") end end, KEY)
HG.On("PLAYER_FOCUS_CHANGED", function() U.All("focus") end, KEY)
HG.On("UNIT_PET", function(unit) if HG.Str(unit) == "player" then U.All("pet") end end, KEY)
HG.On("PLAYER_LEVEL_UP", function() C_Timer.After(0, function() U.All() end) end, KEY)
HG.On("PLAYER_ENTERING_WORLD", function() paint() U.All() U.FollowParty() end, KEY)
-- the Edit Mode may have scaled the frames
HG.On("EDIT_MODE_LAYOUTS_UPDATED", function() C_Timer.After(0, function() if U.on then paint() U.All() U.FollowParty() HG.Lay("units.tot") end end) end, KEY)
for _, e in ipairs({ "RAID_TARGET_UPDATE", "PARTY_LEADER_CHANGED", "READY_CHECK", "READY_CHECK_CONFIRM", "PLAYER_UPDATE_RESTING" }) do
    HG.On(e, function() U.Marks() end, KEY)
end
HG.On("READY_CHECK_FINISHED", function() U.Marks() C_Timer.After(5, function() U.Marks(true) end) end, KEY)
HG.On("PLAYER_REGEN_DISABLED", function() U.fight = true U.Marks() end, KEY)
HG.On("PLAYER_REGEN_ENABLED", function() U.fight = false U.Marks() end, KEY)
-- in a raid these come in swarms, so all of a moment make one look
local soon
local function threat()
    if not IsInRaid() then return U.Marks() end
    if soon then return end
    soon = true
    C_Timer.After(.1, function() soon = nil if U.on then U.Marks() end end)
end
for _, e in ipairs({ "UNIT_THREAT_SITUATION_UPDATE", "UNIT_THREAT_LIST_UPDATE" }) do HG.On(e, threat, KEY) end
HG.On("COMBO_TARGET_CHANGED", function() U.Combo() end, KEY)
