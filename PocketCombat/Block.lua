-- What is drawn: the row of cooldowns with the seal and the player's own effects, the power and the combo points,
-- the swing bar, the squares for procs and for a missing buff, the fight's time. Plain frames only, nothing secure,
-- so they may show and hide in a fight. Each is built when it first shows. What to show comes from the class rules
-- (ns.Rules); a class without rules yet gets the clock, and a paladin the seal and the cooldowns of B.SPELLS.
local _, ns = ...
local P, R = ns.Places, ns.Rules
local G, S, W = R.Game, R.Seal, R.Swings
local B = { ICON = 26, GAP = 2, SEAL_GAP = 6, TICK = .2, MAX = 6, FX = 4, SQUARE = 34, SOON = .3 }
ns.Block = B
R.MAX.cooldowns, R.MAX.dots = B.MAX, 3 -- the row has room for more than the rules' three and two
-- A paladin's cooldowns while the rules have no tree for the character, by their rank 1 spell, the most pressed
-- first; only the ones the character knows get an icon
B.SPELLS = {
    -- Holy Strike, Judgement, Hammer of Wrath, Exorcism, Consecration, Hammer of Justice, Holy Wrath
    PALADIN = { 10333, 20271, 24275, 879, 26573, 853, 2812 },
}
B.POWER_COLOR = { mana = { .25, .5, 1 }, rage = { .85, .2, .2 }, energy = { 1, .85, .2 }, focus = { 1, .55, .25 } }
local function texture(id)
    local ok, t = pcall(function() return C_Spell.GetSpellTexture(id) end)
    return ok and t ~= nil and not ns.Secret(t) and t or "Interface\\Icons\\INV_Misc_QuestionMark"
end
-- The picture of a key of the rules: the rank the character has, else rank 1
local function keyTexture(key)
    local ids = R.RANKS[key]
    return texture(G.Rank(key) or ids and ids[1] or 0)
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
local function icon(parent, size)
    local b = CreateFrame("Frame", nil, parent)
    b:SetSize(size, size)
    b.back = b:CreateTexture(nil, "BACKGROUND")
    b.back:SetColorTexture(0, 0, 0, .6)
    b.back:SetAllPoints()
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetPoint("TOPLEFT", 1, -1)
    b.tex:SetPoint("BOTTOMRIGHT", -1, 1)
    b.tex:SetTexCoord(.08, .92, .08, .92)
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints(b.tex)
    return b
end
-- A thick gold edge over the icon and its sweep: "press this now"
local function edge(b, on)
    if not on then if b.edge then b.edge:Hide() end return end
    if not b.edge then
        local f = CreateFrame("Frame", nil, b)
        f:SetAllPoints()
        if f.SetFrameLevel and b.cd.GetFrameLevel then f:SetFrameLevel((b.cd:GetFrameLevel() or 0) + 3) end
        for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
            local t = f:CreateTexture(nil, "OVERLAY")
            t:SetColorTexture(1, .82, 0, 1)
            if side == "TOP" or side == "BOTTOM" then
                t:SetPoint(side .. "LEFT") t:SetPoint(side .. "RIGHT") t:SetHeight(2)
            else
                t:SetPoint("TOP" .. side) t:SetPoint("BOTTOM" .. side) t:SetWidth(2)
            end
        end
        b.edge = f
    end
    b.edge:Show()
end
local function put(b, parent, x)
    if b.x == x then return end
    b.x = x
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, 0)
end
local function label(b, size, point, x, y)
    local over = CreateFrame("Frame", nil, b)
    over:SetAllPoints()
    if over.SetFrameLevel and b.cd.GetFrameLevel then over:SetFrameLevel((b.cd:GetFrameLevel() or 0) + 2) end
    local t = over:CreateFontString(nil, "OVERLAY")
    P.Font(t, size)
    t:SetPoint(point, b, point, x, y)
    return t
end
local function bar(key, inset)
    local f = plate(key)
    local back = f:CreateTexture(nil, "BACKGROUND")
    back:SetColorTexture(0, 0, 0, .6)
    back:SetAllPoints()
    f.fill = CreateFrame("StatusBar", nil, f)
    f.fill:SetPoint("TOPLEFT", inset, -inset)
    f.fill:SetPoint("BOTTOMRIGHT", -inset, inset)
    f.fill:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
    return f
end

---- What the rules say now
-- nil without a tree, and when a rule breaks: then nothing of the class shows, the rest goes on
function B.Out()
    if not ns.Tree() then return nil end
    local ok, out = ns.Try("rules", G.Show, ns.MainTab())
    return ok and type(out) == "table" and out or nil
end
-- Something to fight is there: a fight, a little after it, or an enemy as the target
function B.Active(now)
    if ns.FightTime(now) then return true end
    local ok, enemy = pcall(function() return UnitExists("target") and UnitCanAttack("player", "target") end)
    return ok and not ns.Secret(enemy) and enemy == true
end
function B.RowShown(now) return P.There("cooldowns") and B.Active(now) end

---- The row: the seal first, then the player's own effects, then the cooldowns
-- What the seal's square shows now: nil, or its spell, seconds left, copies, whether it is time to switch
function B.SealView(now)
    if ns.Class() ~= "PALADIN" then return nil end
    local key, left, copies, id = S.Now(now)
    if not key then return nil end
    -- the copies matter only with Unsealed Wrath, Retribution's last talent; where the game does not tell the
    -- talents, a Retribution paladin is taken to have it
    local counts = R.SealCopies and R.SealCopies(G)
    if counts == nil then counts = ns.Retribution() end
    if not counts then copies = nil end
    return { key = key, id = id, left = left, copies = copies, full = copies ~= nil and copies >= ns.db.copies }
end
-- Out of a fight the aura itself says which seal is up; a hidden or failed answer changes nothing
function B.ReadSeal(now)
    if ns.Class() ~= "PALADIN" or G.AurasHidden() then return end
    if not (C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID) then return end
    local key, left, id
    for seal, ids in pairs(R.SEALS) do
        for i = 1, #ids do
            local ok, a = pcall(C_UnitAuras.GetPlayerAuraBySpellID, ids[i])
            if not ok or ns.Secret(a) then return end
            if type(a) == "table" then
                local ends = ns.Num(a.expirationTime)
                key, id, left = seal, ids[i], ends and ends > now and ends - now or nil
            end
        end
    end
    if not key then S.Read(nil) return end
    if not left and S.Now(now) == key then return end -- the same seal and no time told: our clock stands
    S.Read(key, left, now, id)
end
-- The own effects the row shows: a hunter's hawks, what is on the target, then on the player; never one only the
-- game can draw
function B.Effects(out, now)
    local list = {}
    -- a big defensive that runs comes first of all: its seconds, red shortly before it ends
    if R.Tank then
        local ok, running = pcall(R.Tank.Now, now or GetTime())
        for _, t in ipairs(ok and type(running) == "table" and running or {}) do
            if #list < B.FX then list[#list + 1] = { key = t.key, state = t.warn and "low" or "up", left = t.left } end
        end
    end
    -- a hunter's hawks first: each with the seconds it still flies, by our own clock from the cast
    if out and out.tree and out.tree.hawks and R.Hawks then
        local ok, hawks = pcall(R.Hawks, now or GetTime())
        for _, left in ipairs(ok and type(hawks) == "table" and hawks or {}) do
            if type(left) == "number" and left > 0 and #list < B.FX then
                list[#list + 1] = { key = "summonHawk", state = left <= R.LOW and "low" or "up", left = left }
            end
        end
    end
    for _, from in ipairs(out and { out.dots, out.buffs } or {}) do
        for _, e in ipairs(from or {}) do
            if e.state ~= "game" and #list < B.FX then list[#list + 1] = e end
        end
    end
    return list
end
-- The cooldowns the row shows: { id, key, lit }, as many as fit beside the effects
function B.Known(out, room)
    local list, seen = {}, {}
    room = room or B.MAX
    local function add(id, key, lit)
        if not id or seen[id] or #list >= room then return end
        seen[id] = true
        list[#list + 1] = { id = id, key = key, lit = lit and true or false }
    end
    if out then
        if ns.Class() == "PALADIN" then
            -- Holy Strike is pressed most: it stands first also where a tree does not name it
            local named
            for _, c in ipairs(out.cooldowns or {}) do named = named or c.key == "holyStrike" end
            if not named then add(G.Rank("holyStrike") or nil, "holyStrike") end
        end
        for _, c in ipairs(out.cooldowns or {}) do add(G.Rank(c.key) or nil, c.key, c.lit) end
    end
    -- the room that is left, and a character without a tree: the class's own list
    for _, id in ipairs(B.SPELLS[ns.Class() or ""] or {}) do
        local keys = R.KeysOf(id)
        add(ns.KnownSpell(id), keys and keys[1])
    end
    -- a spell that waits for its moment (Hammer of Wrath under a fifth of the target's health): dim until then,
    -- lit when the game says it can be used
    if out then
        local now, waits = {}, {}
        for _, l in ipairs(out.lit or {}) do now[l.key] = true end
        for _, x in ipairs(out.tree and out.tree.lit or {}) do waits[(R.Item(x))] = true end
        for _, c in ipairs(list) do
            if c.key and waits[c.key] then c.lit, c.wait = now[c.key] == true, now[c.key] ~= true end
        end
    end
    return list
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
    local at = S.state.at
    if b.shownAt ~= at then b.shownAt = at b.cd:SetCooldown(at, S.TIME) end
    b.count:SetText(v.copies and tostring(math.min(v.copies, 9)) or "")
    if v.full then b.count:SetTextColor(.3, 1, .3) else b.count:SetTextColor(1, .82, 0) end
end
local function buildRow()
    row = plate("cooldowns")
    row.seal = icon(row, B.ICON)
    put(row.seal, row, 0)
    row.seal.count = label(row.seal, 14, "BOTTOMRIGHT", -1, 1)
    row.icons, row.fx = {}, {}
end
local function paintEffect(b, e)
    if b.key ~= e.key then b.key = e.key b.tex:SetTexture(keyTexture(e.key)) end
    local up = e.state ~= "missing"
    if b.up ~= up then
        b.up = up
        b:SetAlpha(up and 1 or .45)
        b.tex:SetDesaturated(not up)
    end
    b.state = e.state
    b.time:SetText(up and e.left and tostring(math.ceil(e.left)) or "")
    if e.state == "low" then b.time:SetTextColor(1, .3, .3) else b.time:SetTextColor(1, 1, 1) end
    b.stacks:SetText(up and e.stacks and e.stacks > 1 and tostring(e.stacks) or "")
end
function B.FillRow(out)
    if not row then return end
    local step = B.ICON + B.GAP
    local x = ns.Class() == "PALADIN" and B.ICON + B.SEAL_GAP or 0
    local fx = B.Effects(out)
    for i, e in ipairs(fx) do
        local b = row.fx[i]
        if not b then
            b = icon(row, B.ICON)
            b.time = label(b, 12, "CENTER", 0, 0)
            b.stacks = label(b, 11, "TOPRIGHT", 0, 0)
            row.fx[i] = b
        end
        put(b, row, x)
        paintEffect(b, e)
        b:Show()
        x = x + step
    end
    for i = #fx + 1, #row.fx do row.fx[i]:Hide() row.fx[i].key = nil end
    local list = B.Known(out, B.MAX - #fx)
    for i, c in ipairs(list) do
        local b = row.icons[i]
        if not b then b = icon(row, B.ICON) row.icons[i] = b end
        put(b, row, x)
        if b.spell ~= c.id then b.spell = c.id b.tex:SetTexture(texture(c.id)) sweep(b) end
        if b.lit ~= c.lit then
            b.lit = c.lit
            if c.lit then b.back:SetColorTexture(1, .82, 0, 1) else b.back:SetColorTexture(0, 0, 0, .6) end
            edge(b, c.lit)
        end
        local wait = c.wait == true
        if b.wait ~= wait then
            b.wait = wait
            b:SetAlpha(wait and .4 or 1)
            b.tex:SetDesaturated(wait)
        end
        b:Show()
        x = x + step
    end
    for i = #list + 1, #row.icons do row.icons[i]:Hide() row.icons[i].spell = nil end
    row.count, row.effects = #list, #fx
end
function B.Cooldowns()
    if not row or not row:IsShown() then return end
    for i = 1, row.count or 0 do sweep(row.icons[i]) end
end

---- The power and the combo points: never read, a status bar takes the hidden number
local power, points
-- The power a tree asks for: its number for the game, nil for the character's main one
function B.PowerKind(tree)
    local k = tree and (tree.resource or tree.mana and "mana")
    return type(k) == "string" and G.POWER[k] or nil
end
function B.FeedPower()
    local tree = ns.Tree()
    if power and power:IsShown() then G.FeedPower(power.fill, B.PowerKind(tree)) end
    if points and points:IsShown() then G.FeedPower(points.fill, G.POWER.combo) end
end
local function showPower(tree)
    if not power then power = bar("resource", 1) end
    local k = tree.resource or "mana"
    if power.kind ~= k then
        power.kind = k
        local c = B.POWER_COLOR[k] or B.POWER_COLOR.mana
        power.fill:SetStatusBarColor(c[1], c[2], c[3])
    end
    power:Show()
end
local function showPoints()
    if not points then
        points = bar("points", 0)
        points.fill:SetStatusBarColor(1, .3, .2)
        local w = P.list.points.w
        for i = 1, 4 do
            local cut = points.fill:CreateTexture(nil, "OVERLAY")
            cut:SetColorTexture(0, 0, 0, 1)
            cut:SetSize(2, P.list.points.h)
            cut:SetPoint("LEFT", points, "LEFT", w * i / 5 - 1, 0)
        end
    end
    points:Show()
end

---- The squares left of the block: a reactive spell that can be used now, and the buffs that come by chance.
---- An addon cannot know those in a fight, so the game's own aura container draws them.
local procs
local function dress(shows)
    return function(btn)
        btn:SetSize(B.SQUARE, B.SQUARE)
        local back = btn:CreateTexture(nil, "BACKGROUND")
        back:SetColorTexture(1, .82, 0, 1)
        back:SetAllPoints()
        local tex = btn:CreateTexture(nil, "ARTWORK")
        tex:SetPoint("TOPLEFT", 1, -1)
        tex:SetPoint("BOTTOMRIGHT", -1, 1)
        tex:SetTexCoord(.08, .92, .08, .92)
        if shows and R.RANKS[shows] then tex:SetTexture(keyTexture(shows)) else btn:SetIcon(tex) end
        local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
        cd:SetAllPoints(tex)
        cd:SetReverse(true)
        btn:SetDurationCooldown(cd)
        local over = CreateFrame("Frame", nil, btn)
        over:SetAllPoints()
        local n = over:CreateFontString(nil, "OVERLAY")
        P.Font(n, 12)
        n:SetPoint("BOTTOMRIGHT", -1, 1)
        btn:SetApplicationCount(n)
    end
end
-- The container of one tree's procs; false on a client without it
local function procBox(tree)
    if not (C_AddOns and AnchorUtil and AnchorUtil.FlowDirection) then return false end
    local ok, c = pcall(function()
        if C_AddOns.LoadAddOn and not (C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Blizzard_AuraContainer")) then
            C_AddOns.LoadAddOn("Blizzard_AuraContainer")
        end
        local c = CreateFrame("AuraContainer", nil, procs, "CustomAuraContainerTemplate")
        if not c or not c.AddAuraGroup then return false end
        c:SetSize(1, 1)
        c:SetPoint("BOTTOMLEFT", procs, "BOTTOMLEFT", B.SQUARE + B.GAP, 0)
        c:SetUnit("player")
        c:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
        c:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Up)
        c:SetFlowLayoutMaximumLineSize(2)
        for i, p in ipairs(tree.procs or {}) do
            local ids = type(p) == "table" and R.RANKS[p.buff]
            if ids then
                c:AddAuraGroup("proc" .. i, "HELPFUL", { maxFrameCount = 1, candidateFilters = { includeSpellIDs = ids },
                    initializeFrame = dress(p.shows),
                    layout = { elementSpacing = B.GAP, lineSpacing = B.GAP, groupSpacing = B.GAP, groupLineSpacing = B.GAP,
                        elementWidth = B.SQUARE, elementHeight = B.SQUARE } })
            end
        end
        return c
    end)
    return ok and c or false
end
local function showProcs(tree, out)
    if not procs then
        procs = plate("procs")
        procs.boxes = {}
        procs.lit = icon(procs, B.SQUARE)
        put(procs.lit, procs, 0)
        procs.lit.back:SetColorTexture(1, .82, 0, 1)
    end
    local id = tree.key or tree
    if procs.boxes[id] == nil then procs.boxes[id] = procBox(tree) end
    for key, c in pairs(procs.boxes) do if c then c:SetShown(key == id) end end
    local c = procs.boxes[id]
    if c and procs.box ~= c then procs.box = c pcall(c.UpdateAllAuras, c) end
    -- one square of our own: what can be pressed now, else what a share of the power opens
    local b, lit, gate = procs.lit, out and out.lit and out.lit[1], out and out.gates and out.gates[1]
    local key = lit and lit.key or gate and gate.key
    if key and b.key ~= key then b.tex:SetTexture(keyTexture(key)) end
    b.key = key
    if lit then
        b:SetAlpha(1)
        b:Show()
    elseif gate then
        b:Show()
        if not G.Gate(b, gate) then b:Hide() end -- a client that cannot tell the power's share: no square
    else b:Hide() end
    procs:Show()
end

---- The square right of the block: a buff that should be up and is not, as far as that can be known
local missing
function B.Missing(out, active)
    if not out or not P.There("missing") then return nil end
    local ok, away = pcall(function() return IsResting and IsResting() or UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") end)
    if ok and not ns.Secret(away) and away then return nil end
    for _, m in ipairs(out.missing or {}) do
        -- a buff of minutes is told wherever the character goes, a short one only with something to fight
        local t = R.Track.Timer(m.key)
        local long = t and type(t.dur) == "number" and t.dur >= 300
        if active or (long and not ns.Fighting()) then return m.key end
    end
end
local function showMissing(key)
    if not missing then
        missing = plate("missing")
        missing.icon = icon(missing, B.SQUARE)
        put(missing.icon, missing, 0)
        missing.icon.back:SetColorTexture(1, .25, .2, 1)
    end
    if missing.key ~= key then missing.key = key missing.icon.tex:SetTexture(keyTexture(key)) end
    missing:Show()
end

---- A card: a word about what just happened, for a moment. The first kind: the own interrupt that stopped the cast,
---- missed, or came with nothing to stop.
B.CARD = 2.5
B.CARD_WORD = { stopped = "STOPPED", missed = "MISSED", late = "LATE" }
local card
function B.Card(key, what)
    local word = B.CARD_WORD[what]
    if not word or not P.There("cards") then return end
    if not card then
        card = plate("cards")
        card.icon = icon(card, P.list.cards.h)
        put(card.icon, card, 0)
        local back = card:CreateTexture(nil, "BACKGROUND")
        back:SetColorTexture(0, 0, 0, .6)
        back:SetAllPoints()
        card.text = card:CreateFontString(nil, "OVERLAY")
        P.Font(card.text, 12)
        card.text:SetPoint("LEFT", card, "LEFT", P.list.cards.h + 4, 0)
    end
    card.icon.tex:SetTexture(keyTexture(key))
    card.text:SetText(ns.L[word])
    if what == "stopped" then card.text:SetTextColor(.3, 1, .3) else card.text:SetTextColor(1, .3, .3) end
    card.what, card.key, card.ends = what, key, GetTime() + B.CARD
    card:Show()
end
local kick -- the interrupt pressed last
local function casting()
    local ok, name = pcall(function() return UnitCastingInfo and UnitCastingInfo("target") or UnitChannelInfo and UnitChannelInfo("target") end)
    if not ok or ns.Secret(name) then return nil end
    return name ~= nil
end
function B.OnKick(id, now)
    local I = R.Interrupt
    local key = I and ns.Num(id) and I.Cast(id, now, casting(), ns.Str(C_Spell.GetSpellName(id)))
    if key then kick = key end
end
function B.KickAnswer(what) if what and kick then B.Card(kick, what) ns.Refresh() end end

---- The swing: the kinds the tree names (0 main hand, 1 off hand, 2 shot); a Retribution paladin's main hand
local MAIN = { W.MAIN }
local kinds, kindsOf
function B.SwingKinds()
    local tree = ns.Tree()
    local k = tree and tree.swing
    if k == nil or k == true or k == false then return MAIN end
    if kindsOf ~= k then
        kindsOf, kinds = k, {}
        for _, v in ipairs(type(k) == "table" and k or { k }) do
            local n = type(v) == "number" and v or type(v) == "string" and W[v:upper()]
            if type(n) == "number" then kinds[#kinds + 1] = n end
        end
        if #kinds == 0 then kinds = MAIN end
    end
    return kinds
end
-- Seconds of the running swing that are over and its whole span; nil without one
function B.SwingView(now)
    if not P.There("swing") then return nil end
    for _, kind in ipairs(B.SwingKinds()) do
        local left, span = W.Left(kind, now)
        if left and left > 0 then return span - left, span end
    end
end
local swing
local function showSwing()
    if not swing then
        swing = bar("swing", 1)
        swing.fill:SetStatusBarColor(.96, .78, .3)
        swing:SetScript("OnUpdate", function()
            local done, span = B.SwingView(GetTime())
            if not done then swing:Hide() return end
            swing.fill:SetMinMaxValues(0, span)
            swing.fill:SetValue(done)
        end)
    end
    swing:Show()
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
end
-- The text of the clock, nil when there is no fight to tell of
function B.ClockText(now)
    local t = P.There("timer") and ns.FightTime(now)
    return t and ns.Clock(t) or nil
end

---- All of it. One hidden frame ticks while something that changes with time shows.
local driver
local function hide(f) if f then f:Hide() end end
-- Each plate is drawn by itself: one that fails is noted (ns.Fail) and never takes the others with it
local function drawClock(text)
    if text then
        if not clock then buildClock() end
        clock.text:SetText(text)
        clock:Show()
    else hide(clock) end
end
local function drawRow(on, out, now)
    if on then
        if not row then buildRow() end
        row:Show()
        B.FillRow(out)
        paintSeal(now)
    else hide(row) end
end
local function drawPower(on, tree) if on then showPower(tree) else hide(power) end end
local function drawPoints(on) if on then showPoints() else hide(points) end end
local function drawProcs(on, tree, out) if on then showProcs(tree, out) else hide(procs) end end
local function drawMissing(out, active)
    local lack = B.Missing(out, active)
    if lack then showMissing(lack) else hide(missing) end
end
local function drawSwing() if B.SwingView(GetTime()) then showSwing() end end
function ns.Refresh()
    if not ns.db then return end
    local now = GetTime()
    local active = B.Active(now)
    local okTree, tree = ns.Try("tree", ns.Tree)
    if not okTree then tree = nil end
    local out = tree and (active or P.There("missing")) and B.Out() or nil
    local okText, text = ns.Try("clock text", B.ClockText, now)
    if not okText then text = nil end
    ns.Try("clock", drawClock, text)
    ns.Try("row", drawRow, active and P.There("cooldowns"), out, now)
    ns.Try("power", drawPower, active and tree and P.There("resource"), tree)
    ns.Try("points", drawPoints, active and tree and P.There("points"))
    ns.Try("procs", drawProcs, active and tree and P.There("procs"), tree, out)
    ns.Try("missing", drawMissing, out, active)
    ns.Try("swing", drawSwing)
    if R.Interrupt and kick then B.KickAnswer(R.Interrupt.Tick(now)) end
    if card and card:IsShown() and now >= (card.ends or 0) then card:Hide() end
    B.FeedPower()
    local ticking = text ~= nil or active or (card ~= nil and card:IsShown())
    if ticking and not driver then
        driver = CreateFrame("Frame")
        local wait = 0
        driver:SetScript("OnUpdate", function(_, dt)
            wait = wait - (ns.Num(dt) or B.TICK)
            if wait > 0 then return end
            wait = B.TICK
            ns.Refresh()
        end)
    end
    if driver then driver:SetShown(ticking) end
end
B.Tick = ns.Refresh
-- Events that come in bursts draw once, a moment after the first
local soon
local function refreshSoon()
    if soon then return end
    soon = true
    C_Timer.After(B.SOON, function() soon = nil ns.Refresh() end)
end

local function mine(unit) return not ns.Secret(unit) and unit == "player" end
ns.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, id)
    if not mine(unit) then return end
    B.OnKick(id, GetTime())
    ns.Refresh()
end)
local function theirs(unit) return not ns.Secret(unit) and unit == "target" end
ns.On("UNIT_SPELLCAST_INTERRUPTED", function(unit)
    if theirs(unit) and R.Interrupt then B.KickAnswer(R.Interrupt.Cut(GetTime())) end
end)
ns.On("UNIT_COMBAT", function(unit, action)
    if theirs(unit) and R.Interrupt and ns.Str(action) then B.KickAnswer(R.Interrupt.Miss(action, GetTime())) end
end)
ns.On("PLAYER_SWING", function() ns.Refresh() end)
ns.On("SPELL_UPDATE_COOLDOWN", B.Cooldowns)
for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "SPELLS_CHANGED", "UPDATE_SHAPESHIFT_FORM", "PLAYER_DEAD", "PLAYER_UPDATE_RESTING" }) do
    ns.On(e, function() ns.Refresh() end)
end
ns.On("UNIT_AURA", function(unit) if mine(unit) and not ns.Fighting() then refreshSoon() end end)
for _, e in ipairs({ "UNIT_POWER_UPDATE", "UNIT_POWER_FREQUENT" }) do
    ns.On(e, function(unit) if mine(unit) then B.FeedPower() end end)
end
-- A note of the last fight in the saved variables: what the addon took the character for and what it drew
ns.On("PLAYER_REGEN_ENABLED", function()
    local tree = ns.Tree()
    local shown = {}
    for key, f in pairs(ns.frames) do if f:IsShown() then shown[#shown + 1] = key end end
    table.sort(shown)
    ns.db.last = { at = time(), class = ns.Class(), tab = ns.MainTab() or 0, tree = tree and tostring(tree.key) or "none",
        swings = ns.seen.swings, swing = ns.seen.swing or "none", shown = table.concat(shown, " "),
        screen = ("%dx%d"):format(ns.Num(UIParent:GetWidth()) or 0, ns.Num(UIParent:GetHeight()) or 0) }
    ns.seen.swings = 0
end)
local function read() B.ReadSeal(GetTime()) ns.Refresh() end
ns.On("PLAYER_ENTERING_WORLD", read)
ns.On("PLAYER_REGEN_ENABLED", read)
