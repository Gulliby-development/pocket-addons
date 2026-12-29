-- The damage numbers: icon of the ability, then the amount. A column right of the hero, or over the mob.
local ADDON, ns = ...
local L = ns.Words
local PN, BT = ns.PN, ns.BT
local N = { lines = {}, pool = {} }
PN.N = N
N.MAX = 7
N.SHORT = { swing = true, seal = true, shield = true, tick = true, proc = true }
N.SIZE = { crit = 26, hit = 20, small = 14, taken = 16 }
N.ICON = { crit = 28, hit = 22, small = 16, taken = 16, dot = 9 }
N.LIFE = { crit = 2.4, hit = 1.6, small = 1.4 }
N.RISE = 24          -- pixels a second of the slow drift up
N.LANE = { side = { 625, 300 }, taken = { 300, 300 }, over = { 113, 362 }, free = { -110, 330 } } -- over, free: from the middle
local SCHOOL = { [1] = { .85, .8, .7 }, [2] = { 1, .9, .5 }, [4] = { 1, .5, .2 }, [8] = { .4, .9, .3 }, [16] = { .5, .8, 1 },
    [32] = { .7, .5, 1 }, [64] = { 1, .6, 1 } }
local MISS = { .65, .62, .58 }
local WHITE = { 1, 1, 1 }

local function newLine()
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetFrameStrata("MEDIUM")
    f:SetSize(10, 10)
    f.icon = PN.Icon(f, 28)
    f.num = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.num:SetJustifyH("LEFT")
    f.count = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.count:SetPoint("LEFT", f.num, "RIGHT", 4, 0)
    return f
end

-- Where a line starts. Over the mob while its nameplate shows, else beside the hero.
function N.Base(line)
    -- Pocket GUI's frames stand where they would start: the damage taken goes beside the hero's effects, the
    -- damage done over the target and its effects
    local gui = PN.GUI("State", "units") == "on"
    local left, top = PN.UnitBox(line.taken and "PlayerFrame" or "TargetFrame")
    if line.taken then
        if left then return UIParent, "BOTTOMLEFT", left + 210, top + 40 end
        local at = gui and N.LANE.free or N.LANE.taken
        return UIParent, gui and "BOTTOM" or "BOTTOMLEFT", at[1], at[2]
    end
    if line.plate then
        if line.plate:IsShown() then
            return line.plate, "TOP", -30, 8
        end
        line.plate = nil
    end
    if left then return UIParent, "BOTTOMLEFT", left, top + 72 end
    local at = gui and N.LANE.over or N.LANE.side
    return UIParent, gui and "BOTTOM" or "BOTTOMLEFT", at[1], at[2]
end
local function plateOf(unit)
    if PN.db.lane ~= "mob" or not PN.Str(unit) then return nil end
    if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return nil end
    local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
    if not ok or not plate then return nil end
    -- a plate the game guards cannot be an anchor of ours
    if plate.IsForbidden and plate:IsForbidden() then return nil end
    return plate
end

local function height(line) return math.max(line.size, line.iconSize) + 4 end

function N.Place(line)
    local to, point, x, y = N.Base(line)
    local s = line.scale or 1
    line.frame:SetScale(s)
    line.frame:ClearAllPoints()
    line.frame:SetPoint("LEFT", to, point, x / s, (y + line.y) / s)
end

local function drop(i)
    local line = table.remove(N.lines, i)
    line.frame:Hide()
    table.insert(N.pool, line.frame)
end

local function draw(line)
    local f = line.frame
    f.icon:SetSize(line.iconSize, line.iconSize)
    f.icon:ClearAllPoints()
    f.icon:SetPoint("LEFT", 0, 0)
    f.num:ClearAllPoints()
    if line.icon then
        f.icon:SetTexture(line.icon)
        f.icon:SetTexCoord(.07, .93, .07, .93)
        f.icon:SetVertexColor(1, 1, 1)
        f.icon:Show()
        f.num:SetPoint("LEFT", line.iconSize + 4, 0)
    elseif line.dot then
        f.icon:SetTexture("Interface\\COMMON\\Indicator-Gray")
        f.icon:SetTexCoord(0, 1, 0, 1)
        f.icon:SetVertexColor(line.dot[1], line.dot[2], line.dot[3])
        f.icon:Show()
        f.num:SetPoint("LEFT", line.iconSize + 4, 0)
    else
        f.icon:Hide()
        f.num:SetPoint("LEFT", 0, 0)
    end
    PN.Font(f.num, line.size, true, "OUTLINE")
    PN.Font(f.count, math.max(12, math.floor(line.size * .6)), true, "OUTLINE")
    f.num:SetTextColor(line.color[1], line.color[2], line.color[3])
    f.count:SetTextColor(.85, .8, .7)
    f.count:SetText(line.count > 1 and "x" .. line.count or "")
    if line.text then
        f.num:SetText(line.text)
    elseif PN.Secret(line.secret) then
        -- a hidden amount can only be handed on to the game's own text call; 0 hides the line's number
        f.num:SetFormattedText("%s", C_StringUtil and C_StringUtil.TruncateWhenZero
            and C_StringUtil.TruncateWhenZero(line.secret) or line.secret)
    else
        f.num:SetText((line.minus and "-" or "") .. PN.Short(line.amount))
    end
end
N.Draw = draw

-- d: icon, dot, amount | secret | text, crit, small, key, window, unit, taken
function N.Add(d)
    local now = GetTime()
    local hidden = d.secret ~= nil
    if d.key and not d.crit and not d.text then
        for _, line in ipairs(N.lines) do
            local window = math.max(.5, d.window or 0)
            local young = now - line.born < 1 or (window > .5 and now - line.born < line.life * .6)
            if line.key == d.key and not line.crit and not line.text and line.hidden == hidden
                and now - line.last <= window and young then
                line.count = line.count + (d.count or 1)
                line.last = now
                if hidden then line.secret = d.secret else line.amount = (line.amount or 0) + (d.amount or 0) end
                draw(line)
                return line
            end
        end
    end
    local kind = d.crit and "crit" or d.taken and "taken" or d.small and "small" or "hit"
    local k = PN.db.size / 100 * PN.Grow()
    local line = { icon = d.icon, dot = d.dot, amount = d.amount, secret = d.secret, hidden = hidden, text = d.text,
        crit = d.crit, key = d.key, unit = d.unit, taken = d.taken, minus = d.minus, count = d.count or 1,
        born = now, last = now, y = 0, life = N.LIFE[kind] or N.LIFE.small, size = math.floor(N.SIZE[kind] * k + .5) }
    line.iconSize = math.floor(N.ICON[d.dot and "dot" or kind] * k + .5)
    line.color = d.color or d.text and MISS or d.crit and PN.GOLD or d.taken and { 1, .4, .35 } or WHITE
    line.plate = not d.taken and plateOf(d.unit) or nil
    line.frame = table.remove(N.pool) or newLine()
    line.frame:SetAlpha(1)
    -- the lines above make room at once
    local at, half = 0, height(line) / 2
    for i = 1, #N.lines do
        local other = N.lines[i]
        if other.taken == line.taken and other.plate == line.plate then
            local need = at + half + height(other) / 2   -- (lines are placed by their middle)
            if other.y < need then other.y = need end
            at, half = other.y, height(other) / 2
        end
    end
    table.insert(N.lines, 1, line)
    while #N.lines > N.MAX do drop(#N.lines) end
    line.scale = line.crit and 1.3 or 1
    draw(line)
    N.Place(line)
    line.frame:Show()
    N.driver:Show()
    if d.crit and not d.taken and PN.db.rumble then N.Rumble() end
    return line
end

function N.Clear()
    for i = #N.lines, 1, -1 do drop(i) end
end

function N.Rumble()
    if not (C_GamePad and C_GamePad.SetVibration) then return end
    pcall(C_GamePad.SetVibration, "High", .5)
    C_Timer.After(.12, function() pcall(C_GamePad.StopVibration) end)
end

function N.Step(dt)
    local now = GetTime()
    for i = #N.lines, 1, -1 do
        local line = N.lines[i]
        local age = now - line.born
        if age >= line.life then
            drop(i)
        else
            line.y = line.y + N.RISE * dt
            if line.crit then line.scale = math.max(1, 1.3 - age / .12 * .3) end
            line.frame:SetAlpha(math.min(1, (line.life - age) / .4))
            N.Place(line)
        end
    end
    if #N.lines == 0 then N.driver:Hide() end
end
N.driver = CreateFrame("Frame")
N.driver:Hide()
N.driver:SetScript("OnUpdate", function(_, dt) PN.Safe(N.Step, dt) end)

---------------------------------------------------------------------------
-- What the engine shows becomes a line of ours
local function iconIn(text)
    local icon = type(text) == "string" and text:match("|T(.-):")
    return tonumber(icon) or icon
end
-- Is the hit a plain weapon swing
function N.IsSwing(note)
    local h = note.h
    if note.what ~= "hit" or note.spell then return false end
    if h.kind == "miss" then return h.school == nil or h.school == 1 end
    return h.kind == "damage" and h.school == 1
end

function BT:Emit(area, text, color, opts)
    if not PN.NumbersOn() then return end
    opts = opts or {}
    local note = self._hit
    local d = { crit = opts.crit and true or false, key = opts.key, window = opts.window, unit = opts.unit }
    if area == "InDamage" or area == "InMisses" then
        if not PN.db.taken then return end
        d.taken, d.small, d.key = true, not d.crit, nil
        if area == "InMisses" then d.text = N.Plain(text)
        elseif opts.secret ~= nil then d.secret = opts.secret
        else d.amount, d.minus = opts.amount, true end
        if d.amount == nil and d.secret == nil and d.text == nil then return end
        return N.Add(d)
    end
    if area ~= "OutDamage" and area ~= "OutMisses" then return end
    local h = note and note.h
    d.icon = iconIn(text)
    local swing = note and N.IsSwing(note)
    if note and (note.notYours or not d.icon) then
        -- nobody knows whose hit this is: a wrong icon is worse than none
        if PN.InGroup() or area == "OutMisses" then return end
        local s = h and PN.Num(h.school) or 1
        d.icon, d.dot, d.small, d.crit = nil, SCHOOL[s] or SCHOOL[1], true, false
    elseif not d.icon then
        return
    end
    if area == "OutMisses" then
        d.text, d.small, d.key = N.Plain(text), true, nil
        if d.text == "" then d.text = L.MISS end
        return N.Add(d)
    end
    local what = swing and "swing" or note and note.what or "cast"
    if N.SHORT[what] then d.small = true end
    if opts.secret ~= nil then d.secret = opts.secret
    elseif PN.Num(opts.amount) then d.amount = opts.amount
    else d.text = N.Plain(text) d.color = WHITE end
    return N.Add(d)
end
-- The words of a line without its icon and colours
function N.Plain(text)
    text = PN.Str(text) or ""
    return (text:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

-- A few hits to look at: from the settings
function N.Sample()
    local list = {
        { icon = 135291, amount = 27, small = true }, { icon = 135974, amount = 11, small = true },
        { icon = 132347, amount = 84 }, { icon = 132347, amount = 156, crit = true },
        { icon = 135291, text = L.MISS, small = true }, { icon = 135959, amount = 63 },
    }
    for i, d in ipairs(list) do
        C_Timer.After((i - 1) * .35, function() N.Add(d) end)
    end
end

---------------------------------------------------------------------------
-- The game's own numbers over the mob step aside while ours show. The player's values are kept and given back.
local CVARS = { "floatingCombatTextCombatDamage", "floatingCombatTextCombatDamage_v2",
    "floatingCombatTextCombatLogPeriodicSpells_v2", "floatingCombatTextPetMeleeDamage_v2",
    "floatingCombatTextPetSpellDamage_v2" }
local function cvar(name)
    local ok, v = pcall(C_CVar and C_CVar.GetCVar or GetCVar, name)
    return ok and type(v) == "string" and v or nil
end
local function setCvar(name, v) return pcall(C_CVar and C_CVar.SetCVar or SetCVar, name, v) end
function N.GameNumbers(leaving)
    if InCombatLockdown() and not leaving then N.cvarWait = true return end
    N.cvarWait = nil
    local kept = PN.db.cvars
    if PN.NumbersOn() and PN.db.hideGame and not leaving then
        for _, name in ipairs(CVARS) do
            local v = cvar(name)
            if v and v ~= "0" then
                if kept[name] == nil then kept[name] = v end
                setCvar(name, "0")
            end
        end
    else
        for name, v in pairs(kept) do
            if cvar(name) == "0" then setCvar(name, v) end
            if cvar(name) ~= "0" then kept[name] = nil end
        end
    end
end
PN.On("PLAYER_ENTERING_WORLD", function() N.GameNumbers() end)
PN.On("PLAYER_REGEN_ENABLED", function() if N.cvarWait then N.GameNumbers() end end)
PN.On("PLAYER_LOGOUT", function() N.GameNumbers(true) end)

-- After a change in the settings
function N.Apply()
    PN.ApplyEngine()
    if PN.NumbersOn() then PN.RunEngine() else N.Clear() end
    N.GameNumbers()
end
