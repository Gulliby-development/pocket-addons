-- One unit's box: the face with the level, the name, health with its percent, the resource.
-- Health, resource and names may be hidden values in a fight: they go straight into bars and texts, never into sums.
local _, ns = ...
local HG, U = ns.HG, ns.Units
local S, L = HG.S, U.L
local DISC = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local ELITE, RARE, HOSTILE = { .93, .74, .36 }, { .75, .8, .86 }, { .62, .3, .2 }
local POWER = { MANA = { .25, .47, .88 }, RAGE = { .8, .2, .18 }, ENERGY = { .92, .8, .25 }, FOCUS = { .85, .5, .25 } }

local function disc(parent, size, layer, sub)
    local t = parent:CreateTexture(nil, layer, nil, sub)
    t:SetTexture(DISC)
    t:SetSize(size, size)
    return t
end

-- o: w, h, pad, name and health and power (heights), face (its size, none without), level (without a face), and what else it shows:
-- tile (one block without a gap to its neighbours: the bar fills it, name and percent lie in it), state (rest and fight), threat, combo, count (the health as a number), mood, ready, leader, range, poll (seconds between looks)
function U.Box(unit, o)
    local b = CreateFrame("Frame", nil, U.layer)
    b.unit, b.o = unit, o
    b:SetSize(o.w, o.h)
    b:SetFrameLevel(520)
    b.health = S.Bar(b)
    b.box = not o.tile and S.Plate(b, b.health) or nil
    local x = o.pad
    if o.face then
        b.ring = disc(b, o.face, "ARTWORK", 0)
        b.ring:SetPoint("LEFT", o.pad, 0)
        b.face = disc(b, o.face - 4, "ARTWORK", 1)
        b.face:SetPoint("CENTER", b.ring)
        if o.face >= 34 then
            b.badge = disc(b, 21, "ARTWORK", 2)
            b.badge:SetPoint("BOTTOMRIGHT", b.ring, 3, -3)
            b.badge:SetVertexColor(S.BACK[1], S.BACK[2], S.BACK[3], 1)
            b.level = S.Text(b, 12, S.TEXT, true)
            b.level:SetPoint("CENTER", b.badge)
        end
        x = x + o.face + o.pad
    end
    local wide = o.w - x - o.pad
    -- the rows stand in the middle of the box
    local tall = o.name + 2 + o.health + (o.power > 0 and o.power + 3 or 0)
    local y = -math.floor((o.h - tall) / 2)
    b.name = S.Text((o.single or o.tile) and b.health or b, 14, S.TEXT)
    S.Font(b.name, o.name >= 14 and 14 or 12, false, "OUTLINE")
    b.name:SetPoint("TOPLEFT", x, y)
    b.name:SetSize(wide, o.name)
    b.name:SetJustifyH("LEFT") b.name:SetJustifyV("MIDDLE") b.name:SetWordWrap(false)
    b.health:SetPoint("TOPLEFT", x, y - o.name - 2)
    b.health:SetSize(wide, o.health)
    b.health:SetStatusBarColor(unpack(S.GOOD))
    b.health.ground:SetColorTexture(.35, .08, .08, .6) -- what is lost shows at once
    if o.health >= 15 then
        b.pct = S.Text(b.health, o.health >= 22 and 16 or 14, S.TEXT, true)
        S.Font(b.pct, o.health >= 22 and 16 or 14, true, "OUTLINE")
        b.pct:SetPoint("RIGHT", -10, 0)
        if o.count then -- the health itself, small, in the lower left corner
            b.num = S.Text(b.health, 12, S.TEXT)
            S.Font(b.num, 12, false, "OUTLINE")
            b.num:SetPoint("BOTTOMLEFT", 4, 2)
        end
        if o.level and not b.level then -- without a face the level stands at the end of the name's row
            b.level = S.Text(b, 14, S.TEXT, true)
            S.Font(b.level, 14, true, "OUTLINE")
            b.level:SetPoint("TOPLEFT", x, y)
            b.level:SetSize(24, o.name)
            b.level:SetJustifyH("LEFT") b.level:SetWordWrap(false)
            b.name:SetPoint("TOPLEFT", x + 24, y) b.name:SetWidth(wide - 24)
        end
    end
    if o.tile then
        b.health:SetPoint("TOPLEFT")
        b.name:ClearAllPoints() b.name:SetPoint("TOPLEFT", 4, -3) b.name:SetSize(wide - 8, o.name)
        b.pct:ClearAllPoints() b.pct:SetPoint("TOPLEFT", 4, -5 - o.name)
        S.Font(b.pct, 14, true, "OUTLINE")
    elseif o.single then -- one bar, the name lies in it
        b.name:ClearAllPoints() b.name:SetPoint("LEFT", 6, 0) b.name:SetSize(wide - 12, 16)
        b.health:SetPoint("TOPLEFT", x, -math.floor((o.h - o.health) / 2))
        if b.pct then b.pct:Hide() end
        if unit == "focus" then b.name:SetWidth(74) end -- its effects stand at the end of the bar
    elseif o.health < 15 then -- a low bar: the percent stands at the end of the name's row
        b.pct = S.Text(b, 11, S.MUTED)
        b.pct:SetPoint("TOPRIGHT", -o.pad, y)
        b.pct:SetSize(o.pct or 44, o.name)
        b.pct:SetJustifyH("RIGHT") b.pct:SetWordWrap(false)
        b.name:SetWidth(wide - (o.pct or 44) - 3)
    end
    if o.power > 0 then
        b.power = S.Bar(b)
        b.power:SetPoint("TOPLEFT", b.health, "BOTTOMLEFT", 0, o.tile and 0 or -2)
        b.power:SetSize(wide, o.power)
    end
    -- small signs over the box's upper edge, from the right; in a tile they lie inside, see `signs`
    local top = CreateFrame("Frame", nil, b)
    top:SetAllPoints() top:SetFrameLevel(530)
    if o.tile then b.box = S.Plate(top) end -- the edge lies over the neighbours, so it is whole
    b.signs = {}
    for i, key in ipairs({ "mark", "lead", "ready", "rest" }) do
        local t = top:CreateTexture(nil, "OVERLAY")
        t:SetSize(16, 16)
        t:SetPoint("CENTER", b, "TOPRIGHT", -12 - (i - 1) * 18, 0)
        t:Hide()
        b.signs[key] = t
    end
    b.signs.mark:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    b.signs.lead:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
    b.signs.rest:SetTexture("Interface\\CharacterFrame\\UI-StateIcon")
    b.signs.rest:SetTexCoord(0, .5, 0, .421875)
    if o.mood then
        b.mood = top:CreateTexture(nil, "OVERLAY")
        b.mood:SetSize(18, 18)
        b.mood:SetPoint("LEFT", b, "RIGHT", 3, 0)
        b.mood:Hide()
    end
    if o.combo then
        b.combo = {}
        for i = 1, 5 do
            local t = top:CreateTexture(nil, "OVERLAY")
            t:SetSize(14, 5) t:SetPoint("LEFT", b, "TOPLEFT", x + (i - 1) * 17, 0)
            t:Hide()
            b.combo[i] = t
        end
    end
    if o.poll then
        local since = 0
        b:SetScript("OnUpdate", function(_, sec)
            since = since + sec
            if since >= o.poll then since = 0 U.Name(b) U.Health(b) U.Marks() end
        end)
    end
    b:Hide()
    U.boxes[#U.boxes + 1] = b
    U.units[unit] = U.units[unit] or {}
    table.insert(U.units[unit], b)
    return b
end

-- A box that stands for somebody else now (a sorted party)
function U.Retarget(b, unit)
    for i, x in ipairs(U.units[b.unit] or {}) do if x == b then table.remove(U.units[b.unit], i) break end end
    b.unit = unit
    U.units[unit] = U.units[unit] or {}
    table.insert(U.units[unit], b)
    if b.auraBox then b.auraBox:SetUnit(unit) end
    if b:IsShown() then U.Refresh(b) end
end

---------------------------------------------------------------------------
-- A question whose answer may be hidden: true, false, or nil when the game does not tell
local function ask(fn, ...)
    if not fn then return nil end
    local v = fn(...)
    if HG.Secret(v) then return nil end
    return v and true or false
end

function U.Health(b)
    local u = b.unit
    b.health:SetMinMaxValues(0, UnitHealthMax(u))
    b.health:SetValue(UnitHealth(u))
    local word = ask(UnitIsConnected, u) == false and L.OFFLINE or ask(UnitIsGhost, u) and L.GHOST or ask(UnitIsDeadOrGhost, u) and L.DEAD
    if b.num then
        if word then b.num:SetText("") else b.num:SetFormattedText("%.0f", UnitHealth(u)) end -- a hidden number may go only straight into the text
    end
    if word then
        b.pct:SetText(word)
    elseif UnitHealthPercent and CurveConstants then
        b.pct:SetFormattedText("%.0f%%", UnitHealthPercent(u, true, CurveConstants.ScaleTo100))
    else
        local now, all = HG.Num(UnitHealth(u)), HG.Num(UnitHealthMax(u))
        if now and all and all > 0 then b.pct:SetFormattedText("%.0f%%", now / all * 100) else b.pct:SetText("") end
    end
end

function U.Power(b)
    if not b.power then return end
    local u = b.unit
    local all = UnitPowerMax(u)
    b.power:SetShown(HG.Num(all) ~= 0)
    b.health:SetHeight(HG.Num(all) == 0 and b.o.health + b.o.power + (b.o.tile and 0 or 2) or b.o.health) -- a creature without mana has no bar; a hidden number keeps it
    b.power:SetMinMaxValues(0, all)
    b.power:SetValue(UnitPower(u))
    local _, token = UnitPowerType(u)
    b.power:SetStatusBarColor(unpack(POWER[HG.Str(token) or "MANA"] or POWER.MANA))
end

-- The colour of who it is: a player's class, else how it feels about you
local function color(u)
    if ask(UnitIsPlayer, u) then
        local _, class = UnitClass(u)
        if HG.Str(class) then return S.ClassColor(class) end
        return unpack(S.TEXT)
    end
    if ask(UnitIsTapDenied, u) then return .6, .6, .6 end
    local r = UnitReaction and HG.Num(UnitReaction(u, "player"))
    if r and r <= 3 then return .95, .45, .35 elseif r == 4 then return .97, .85, .4 elseif r then return .55, .85, .45 end
    return unpack(S.TEXT)
end

function U.Name(b)
    local u = b.unit
    b.name:SetText((UnitName(u)))
    local r, g, bl = color(u)
    -- in a tile the name lies on the bar, so a priest's white or a rogue's yellow gets darker until it reads
    local k = b.o.tile and math.min(.8, .5 / math.max(.3 * r + .59 * g + .11 * bl, .01)) or .8
    b.health:SetStatusBarColor(r * k, g * k, bl * k) -- the bar says who it is, the name stays bright
    if b.o.single or b.o.tile then b.name:SetTextColor(unpack(S.TEXT)) else b.name:SetTextColor(r, g, bl) end
    if b.o.own then b.name:SetShown(IsInGroup() and true or false) end -- alone you know who you are
    if not (b.ring or b.level) then return end
    local class = HG.Str(UnitClassification(u))
    local elite, rare = class == "elite" or class == "worldboss" or class == "rareelite", class == "rare" or class == "rareelite"
    local ring = rare and RARE or elite and ELITE or nil
    if not b.ring then -- no face, no ring
    elseif ring then b.ring:SetVertexColor(ring[1], ring[2], ring[3])
    elseif ask(UnitIsPlayer, u) then b.ring:SetVertexColor(r, g, bl)
    else b.ring:SetVertexColor(unpack(HOSTILE)) end
    if b.level then
        local n = HG.Num((UnitEffectiveLevel or UnitLevel)(u))
        b.level:SetText(not n and "" or (n > 0 and n or "??") .. (elite and "+" or ""))
        local c = S.TEXT
        if n and ask(UnitCanAttack, "player", u) then
            local mine = HG.Num(UnitLevel("player")) or n
            local d = n <= 0 and 99 or n - mine
            c = d >= 5 and S.BAD or d >= 3 and S.WARN or d >= -2 and { 1, .95, .45 } or S.GOOD
        end
        b.level:SetTextColor(c[1], c[2], c[3])
    end
end

function U.Face(b)
    if b.face and SetPortraitTexture then SetPortraitTexture(b.face, b.unit) end
end

-- Far group members are dim. The answer may be hidden, so the game itself picks the alpha.
function U.Range(b)
    if not b.o.range or not UnitInRange then return end
    local near = UnitInRange(b.unit)
    if b.SetAlphaFromBoolean then b:SetAlphaFromBoolean(near, 1, .5)
    elseif not HG.Secret(near) then b:SetAlpha(near and 1 or .5) end
end

local MOOD = { "UI-PetMad", "UI-PetNeutral", "UI-PetHappiness" }
function U.Mood(b)
    if not b.mood then return end
    local hunter = HasPetUI and select(2, HasPetUI())
    local n = hunter and C_PetInfo and C_PetInfo.GetPetHappiness and HG.Num((C_PetInfo.GetPetHappiness()))
    b.mood:SetShown(MOOD[n or 0] ~= nil)
    if MOOD[n or 0] then b.mood:SetAtlas(MOOD[n]) end
end

function U.Combo()
    for _, b in ipairs(U.units.target or {}) do
        local _, class = UnitClass("player")
        class = HG.Str(class)
        local n = (class == "ROGUE" or class == "DRUID") and HG.Num(GetComboPoints("player", "target")) or 0
        for i, t in ipairs(b.combo or {}) do
            t:SetShown(n > 0)
            local c = i <= n and S.GOLD or S.BACK
            t:SetColorTexture(c[1], c[2], c[3], 1)
        end
    end
end

-- The raid sign, the leader, the ready check, rest, and the edge: a fight for you, threat for the target
local READY = { ready = "Ready", notready = "NotReady", waiting = "Waiting" }
-- In a tile the signs that show stand side by side in its upper right corner, and the name ends before them
local function signs(b)
    local n = 0
    for _, key in ipairs({ "mark", "lead", "ready" }) do
        local t = b.signs[key]
        if t:IsShown() then
            t:SetSize(14, 14) t:ClearAllPoints() t:SetPoint("TOPRIGHT", b, -3 - n * 15, -3)
            n = n + 1
        end
    end
    b.name:SetWidth(b.o.w - 8 - n * 15)
end
local function marks(b, checked)
    local u, s = b.unit, b.signs
    local i = GetRaidTargetIndex and GetRaidTargetIndex(u)
    -- a hidden answer may also mean "no sign": the picture then refuses it, and nothing shows
    s.mark:SetShown((HG.Secret(i) or i) and pcall(s.mark.SetSpriteSheetCell, s.mark, i, 4, 4) or false)
    s.lead:SetShown(b.o.leader and IsInGroup() and ask(UnitIsGroupLeader, u) or false)
    if b.o.ready then
        local how = not checked and GetReadyCheckStatus and READY[HG.Str(GetReadyCheckStatus(u)) or ""]
        if how then s.ready:SetTexture("Interface\\RaidFrame\\ReadyCheck-" .. how) end
        s.ready:SetShown(how and true or false)
    end
    s.rest:SetShown(b.o.state and not U.fight and ask(IsResting) or false)
    local edge = S.EDGE
    if u == "targettarget" and ask(UnitIsUnit, u, "player") then edge = S.BAD end -- it hits you
    if b.o.state and U.fight then edge = S.BAD end
    if b.o.threat and UnitThreatSituation and IsInGroup() then
        local t = HG.Num(UnitThreatSituation("player", u))
        if t and t >= 2 then edge = S.BAD elseif t == 1 then edge = S.WARN end
    end
    if b.o.tile then -- the game's own marks lie under the tile: gold is your target, red has a creature on it
        signs(b)
        local t = UnitThreatSituation and HG.Num(UnitThreatSituation(u))
        edge = ask(UnitIsUnit, u, "target") and S.GOLD or t and t >= 2 and S.BAD or edge
    end
    b.box.Edge(edge)
end
function U.Marks(checked) for _, b in ipairs(U.boxes) do if b:IsShown() then marks(b, checked == true) end end end

function U.Refresh(b)
    U.Name(b) U.Health(b) U.Power(b) U.Face(b) U.Range(b) U.Mood(b)
    marks(b)
    if b.combo then U.Combo() end
    if b.cast then U.ReadCast(b) end
end
