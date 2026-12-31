-- What is drawn: the row of cooldowns with the seal, the swing bar, the fight's time. Plain frames only, nothing
-- secure, so they may show and hide in a fight. Each is built when it first shows.
local _, ns = ...
local P, R = ns.Places, ns.Seals
local B = { ICON = 26, GAP = 2, SEAL_GAP = 6, TICK = .2, MAX = 6 }
ns.Block = B
-- A paladin's cooldowns, by their rank 1 spell, the most pressed first; only the ones the character knows
-- get an icon, and the row holds B.MAX of them beside the seal
B.SPELLS = {
    -- Holy Strike, Judgement, Hammer of Wrath, Exorcism, Consecration, Hammer of Justice, Holy Wrath
    PALADIN = { 10333, 20271, 24275, 879, 26573, 853, 2812 },
}
local function texture(id)
    local ok, t = pcall(function() return C_Spell.GetSpellTexture(id) end)
    return ok and not ns.Secret(t) and t or "Interface\\Icons\\INV_Misc_QuestionMark"
end
local function plate(key)
    local d = P.list[key]
    local f = CreateFrame("Frame", "PocketCombat_" .. key, UIParent)
    f:SetSize(d.w, d.h)
    f:SetFrameStrata("MEDIUM")
    f:Hide()
    ns.frames[key] = f
    P.Lay(key)
    return f
end
local function icon(parent, x)
    local b = CreateFrame("Frame", nil, parent)
    b:SetSize(B.ICON, B.ICON)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, 0)
    local back = b:CreateTexture(nil, "BACKGROUND")
    back:SetColorTexture(0, 0, 0, .6)
    back:SetAllPoints()
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetPoint("TOPLEFT", 1, -1)
    b.tex:SetPoint("BOTTOMRIGHT", -1, 1)
    b.tex:SetTexCoord(.08, .92, .08, .92)
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints(b.tex)
    return b
end

---- The row: the seal first, then the cooldowns
-- What the seal's square shows now: nil, or its spell, seconds left, copies, whether it is time to switch
function B.SealView(now)
    local key, left, copies, id = R.Now(now)
    if not key then return nil end
    if not ns.Retribution() then copies = nil end
    return { key = key, id = id, left = left, copies = copies, full = copies ~= nil and copies >= ns.db.copies }
end
function B.Known()
    local list = {}
    for _, id in ipairs(B.SPELLS[ns.Class() or ""] or {}) do
        local mine = ns.KnownSpell(id)
        if mine and #list < B.MAX then list[#list + 1] = mine end
    end
    return list
end
-- The row shows in a fight, a little after it, and while an enemy is the target
function B.RowShown(now)
    if not P.There("cooldowns") then return false end
    if ns.FightTime(now) then return true end
    local ok, enemy = pcall(function() return UnitExists("target") and UnitCanAttack("player", "target") end)
    return ok and not ns.Secret(enemy) and enemy == true
end
local row
local function sweep(b)
    -- the game draws the cooldown itself: its numbers are hidden from an addon in a fight
    local ok, d = pcall(C_Spell.GetSpellCooldownDuration, b.spell, true)
    if ok and d ~= nil then
        if not pcall(b.cd.SetCooldownFromDurationObject, b.cd, d, true) then b.cd:Clear() end
    else b.cd:Clear() end
end
local function paintSeal(now)
    local v, b = B.SealView(now), row.seal
    b:SetShown(v ~= nil)
    if not v then b.shownAt = nil return end
    if b.id ~= v.id then b.id = v.id b.tex:SetTexture(texture(v.id)) end
    local at = R.state.at
    if b.shownAt ~= at then b.shownAt = at b.cd:SetCooldown(at, R.SEAL_TIME) end
    b.count:SetText(v.copies and tostring(math.min(v.copies, 9)) or "")
    if v.full then b.count:SetTextColor(.3, 1, .3) else b.count:SetTextColor(1, .82, 0) end
end
local function buildRow()
    row = plate("cooldowns")
    row.seal = icon(row, 0)
    row.seal.count = row.seal:CreateFontString(nil, "OVERLAY")
    P.Font(row.seal.count, 14)
    row.seal.count:SetPoint("BOTTOMRIGHT", row.seal, "BOTTOMRIGHT", -1, 1)
    row.icons = {}
end
function B.FillRow()
    if not row then return end
    local list = B.Known()
    for i, id in ipairs(list) do
        local b = row.icons[i]
        if not b then b = icon(row, B.ICON + B.SEAL_GAP + (i - 1) * (B.ICON + B.GAP)) row.icons[i] = b end
        if b.spell ~= id then b.spell = id b.tex:SetTexture(texture(id)) end
        b:Show()
        sweep(b)
    end
    for i = #list + 1, #row.icons do row.icons[i]:Hide() row.icons[i].spell = nil end
    row.count = #list
end
function B.Cooldowns()
    if not row or not row:IsShown() then return end
    for i = 1, row.count or 0 do sweep(row.icons[i]) end
end

---- The swing of a Retribution paladin
B.swing = {}
function B.SwingView(now)
    local s = B.swing
    if not s.at or not P.There("swing") then return nil end
    local done = now - s.at
    if done >= s.span then return nil end
    return done, s.span
end
local bar
local function buildBar()
    bar = plate("swing")
    local back = bar:CreateTexture(nil, "BACKGROUND")
    back:SetColorTexture(0, 0, 0, .6)
    back:SetAllPoints()
    bar.fill = CreateFrame("StatusBar", nil, bar)
    bar.fill:SetPoint("TOPLEFT", 1, -1)
    bar.fill:SetPoint("BOTTOMRIGHT", -1, 1)
    bar.fill:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
    bar.fill:SetStatusBarColor(.96, .78, .3)
    bar:SetScript("OnUpdate", function()
        local done, span = B.SwingView(GetTime())
        if not done then bar:Hide() return end
        bar.fill:SetMinMaxValues(0, span)
        bar.fill:SetValue(done)
    end)
end
function B.OnSwing(span, kind, now)
    span, kind = ns.Num(span), ns.Num(kind)
    if not span or span <= 0 or (kind or 0) ~= 0 then return end -- 0 is the main hand
    R.Swing(now)
    B.swing.at, B.swing.span = now, span
    if not P.There("swing") then return end
    if not bar then buildBar() end
    bar:Show()
end

---- The fight's time
local clock
local function buildClock()
    clock = plate("timer")
    local back = clock:CreateTexture(nil, "BACKGROUND")
    back:SetColorTexture(0, 0, 0, .6)
    back:SetAllPoints()
    clock.text = clock:CreateFontString(nil, "OVERLAY")
    P.Font(clock.text, 13)
    clock.text:SetPoint("CENTER")
    local wait = 0
    clock:SetScript("OnUpdate", function(_, dt)
        wait = wait - (ns.Num(dt) or B.TICK)
        if wait > 0 then return end
        wait = B.TICK
        B.Tick()
    end)
end
-- The text of the clock, nil when there is no fight to tell of
function B.ClockText(now)
    local t = P.There("timer") and ns.FightTime(now)
    return t and ns.Clock(t) or nil
end
-- What changes with time while something shows: the clock's text, the seal's end
function B.Tick()
    local now = GetTime()
    local text = B.ClockText(now)
    if clock then
        if text then clock.text:SetText(text) end
        if not text then clock:Hide() end
    end
    if row and row:IsShown() then
        if B.RowShown(now) then paintSeal(now) else row:Hide() end
    end
end
function ns.Refresh()
    if not ns.db then return end
    local now = GetTime()
    if B.ClockText(now) then
        if not clock then buildClock() end
        clock.text:SetText(B.ClockText(now))
        clock:Show()
    elseif clock then clock:Hide() end
    if B.RowShown(now) then
        if not row then buildRow() end
        if not row:IsShown() then row:Show() B.FillRow() end
        paintSeal(now)
        -- the clock's plate ticks for the row too; without a fight the row looks by itself
        if not row.ticks then
            row.ticks = true
            local wait = 0
            row:SetScript("OnUpdate", function(_, dt)
                wait = wait - (ns.Num(dt) or B.TICK)
                if wait > 0 then return end
                wait = B.TICK
                if not (clock and clock:IsShown()) then B.Tick() end
            end)
        end
    elseif row then row:Hide() end
end

ns.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spell)
    if ns.Secret(unit) or unit ~= "player" then return end
    if R.Cast(spell, GetTime()) then ns.Refresh() end
end)
ns.On("PLAYER_SWING", function(span, kind) B.OnSwing(span, kind, GetTime()) ns.Refresh() end)
ns.On("SPELL_UPDATE_COOLDOWN", B.Cooldowns)
ns.On("PLAYER_TARGET_CHANGED", function() ns.Refresh() end)
ns.On("SPELLS_CHANGED", function() if row and row:IsShown() then B.FillRow() end end)
ns.On("PLAYER_DEAD", function() R.Clear() B.swing.at = nil ns.Refresh() end)
local function read() R.Read(GetTime()) ns.Refresh() end
ns.On("PLAYER_ENTERING_WORLD", read)
ns.On("PLAYER_REGEN_ENABLED", read)
