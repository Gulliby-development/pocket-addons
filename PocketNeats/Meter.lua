-- The counter on the screen, a small plate in the corner under the chat's tabs: whom I fight and how long, what
-- I dealt and how much a second. Five rows in a group, a card after an elite.
-- It only reads whether the chat is folded and never touches the chat's or the game's own frames.
local ADDON, ns = ...
local L = ns.Words
local PN = ns.PN
local D = PN.D
local M = {}
PN.M = M
local W, H = 206, 40
M.W, M.H, M.BASE = W, H, 1                          -- how big 100% of the size setting is
M.RESULT, M.CARD, M.WAIT = 6, 10, 30   -- seconds: result line, card, how long they wait for a folded chat
M.MIN_RESULT = 4                       -- a shorter fight gets no result line
M.REST = .75                           -- alpha between fights
M.ROWS = 5
M.WIDE = 190                           -- the card
M.GROUP = 260                          -- the group's rows
M.LINE = 18                            -- a row
M.BESIDE = 208                         -- right of Pocket GUI's party frames and their effects
M.HEAD = 59                            -- over the rows: whom we fight, my damage, the group's

-- Is there room for the counter now
function M.Visible()
    if not PN.db.meter then return false end
    if M.moving or PN.db.where == "own" then return true end
    local folded, known, gui = PN.ChatFolded()
    return gui or folded or not known    -- Pocket GUI's chat leaves room for it, open or folded
end
function M.Place()
    if PN.db.where == "own" or M.moving then return PN.db.x, PN.db.y end
    local folded, known, gui = PN.ChatFolded()
    if gui then
        -- Folded, its tabs are gone too and the corner is free. Open, the chat stands there: then under it, and in a
        -- group beside the party's frames, which stand at the left edge.
        local r = not folded and PN.Rect(_G.ChatFrame1)
        local high, edge = UIParent:GetHeight(), PN.Inset()
        if not r or r.l > 200 + edge or high - r.t > 120 then return 12 + edge, 12 end
        return edge + (PN.InGroup() and M.BESIDE or 12), math.floor(math.min(high - r.b, high / 2) + 6.5)
    end
    return 2, known and (PN.TabsBottom() or 29) + 5 or 205       -- without a chat that folds it stands under the chat
end

-- What to show: "off", "strip", "result", "rows" or "card", and whether it is the quiet time between fights
function M.State(now)
    if M.moving then return PN.InGroup() and "rows" or "strip", false end
    if not M.Visible() then return "off" end
    local f = D.Now()
    if f then return f.group and "rows" or "strip", false end
    local last = D.last
    if not last then return "off" end
    if last.shown == nil then last.shown = now - last.at <= M.WAIT and now or false end
    local age = last.shown and now - last.shown or math.huge
    if last.elite and last.data.mine and age < M.CARD then return "card", false end
    if last.group then return "rows", true end
    if last.sec >= M.MIN_RESULT and #last.spells > 0 and age < M.RESULT then return "result", false end
    return "strip", true
end

---------------------------------------------------------------------------
local function bar(parent)
    local b = CreateFrame("StatusBar", nil, parent)
    b:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    b:SetMinMaxValues(0, 1)
    b:SetValue(0)
    return b
end
local function abbreviated(v)
    if not PN.Secret(v) then return PN.Short(v) end
    local fn = AbbreviateNumbers or AbbreviateLargeNumbers
    return fn and fn(v) or v
end
-- A hidden number is written as it is, without its fractions: only the game may round it
local function writeRate(text, v)
    if PN.Secret(v) then text:SetFormattedText(L.RATE_RAW, v) else text:SetText(L.RATE:format(PN.Rate(v))) end
end
local function nameOf(f)
    if not f or not f.name then return L.FIGHT end
    return f.name .. ((f.mobs or 0) > 1 and " x" .. f.mobs or "")
end

local function newRow(parent, h, size)
    local r = CreateFrame("Frame", nil, parent)
    r:SetHeight(h)
    r.bar = bar(r)
    r.bar:SetPoint("TOPLEFT", 1, -1)
    r.bar:SetPoint("BOTTOMRIGHT", -1, 1)
    local over = CreateFrame("Frame", nil, r)
    over:SetAllPoints()
    over:SetFrameLevel(r.bar:GetFrameLevel() + 2)
    r.mine = over:CreateTexture(nil, "ARTWORK")
    r.mine:SetColorTexture(PN.GOLD[1], PN.GOLD[2], PN.GOLD[3])
    r.mine:SetPoint("TOPLEFT")
    r.mine:SetPoint("BOTTOMLEFT")
    r.mine:SetWidth(size > 16 and 4 or 2)
    if size <= 16 then size = PN.Hud(size) end
    r.amount = PN.Text(over, size, "RIGHT", nil, true)
    r.rate = PN.Text(over, size, "RIGHT", nil, true)
    r.rate:SetWidth(size * (size > 16 and 4.4 or 4))
    r.share = PN.Text(over, size, "RIGHT", PN.GOLD, true)
    r.share:SetPoint("RIGHT", size > 16 and -8 or -4, 0)
    r.share:SetWidth(size * (size > 16 and 3 or 3.3))
    r.name = PN.Text(over, size)
    r.name:SetPoint("LEFT", size > 16 and 10 or 5, 0)
    r.name:SetPoint("RIGHT", r.amount, "LEFT", -4, 0)
    return r
end
local function paintRow(r, name, class, value, max, amount, rate, me, share)
    -- of a player's two names the first is enough here
    r.name:SetText(PN.Str(name) and class and name:match("^(%S+) ") or name)
    local cr, cg, cb = PN.ClassColor(class)
    local dim = cr + cg + cb > 2.6 and .42 or .62   -- (a priest's white bar under white words)
    r.bar:SetStatusBarColor(cr * dim, cg * dim, cb * dim)
    r.bar:SetMinMaxValues(0, max)
    r.bar:SetValue(value)
    r.amount:SetText(amount)
    r.mine:SetShown(me)
    if share then r.share:SetText(("%d%%"):format(math.floor(share * 100 + .5))) end
    r.share:SetShown(share ~= nil)
    if rate then writeRate(r.rate, rate) end
    r.rate:SetShown(rate ~= nil)
    r.rate:ClearAllPoints()
    r.amount:ClearAllPoints()
    if share then r.rate:SetPoint("RIGHT", r.share, "LEFT", -2, 0) else r.rate:SetPoint("RIGHT", -5, 0) end
    if rate then r.amount:SetPoint("RIGHT", r.rate, "LEFT", -2, 0)
    elseif share then r.amount:SetPoint("RIGHT", r.share, "LEFT", -2, 0)
    else r.amount:SetPoint("RIGHT", -5, 0) end
    r:Show()
end
-- The rows of the running fight, in the game's own order; my row is always among them
local function paintLive(rows, key)
    local s = D.Session("now", key)
    local list = D.List(s, "combatSources")
    local pick, mine = {}, nil
    for i, src in ipairs(list) do
        if i <= #rows then pick[i] = src end
        if src.isLocalPlayer == true then mine = i end
    end
    if mine and mine > #rows then pick[#rows] = list[mine] end
    for i, r in ipairs(rows) do
        local src = pick[i]
        if src then
            paintRow(r, src.name, src.classFilename, src.totalAmount, s.maxAmount, abbreviated(src.totalAmount),
                not PN.TYPES[key].count and src.amountPerSecond or nil, src.isLocalPlayer == true)
        else
            r:Hide()
        end
    end
    return #pick, s, mine and list[mine]
end
local function paintDone(rows, data, key)
    local all = data and data.rows or {}
    local n = 0
    for i, r in ipairs(rows) do
        local p = all[i]
        if i == #rows and data and data.mine and data.mine.place > i then p = data.mine end
        if p then
            n = i
            paintRow(r, p.name, p.class, p.amount, math.max(1, data.max), PN.Short(p.amount),
                not PN.TYPES[key].count and p.rate or nil, p.me, p.share)
        else
            r:Hide()
        end
    end
    return n
end

---------------------------------------------------------------------------
function M.Build()
    if M.f then return end
    local f = CreateFrame("Frame", "PocketNeatsMeter", UIParent)
    M.f = f
    f:SetFrameStrata("LOW")
    f:SetSize(W, H)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetScript("OnMouseUp", function() if not M.moving then PN.Toggle() end end)

    local strip = CreateFrame("Frame", nil, f)
    M.strip = strip
    strip:SetPoint("TOPLEFT")
    strip:SetSize(W, H)
    PN.Ground(strip)
    strip.clock = PN.HudText(strip, 12, "RIGHT", PN.MUTED)
    strip.clock:SetPoint("TOPRIGHT", -5, -3)
    strip.name = PN.HudText(strip, 12, "LEFT", PN.GOLD)
    strip.name:SetPoint("TOPLEFT", 5, -3)
    strip.name:SetPoint("RIGHT", strip.clock, "LEFT", -4, 0)
    strip.rate = PN.HudText(strip, 14, "RIGHT", nil, true)
    strip.rate:SetPoint("BOTTOMRIGHT", -5, 3)
    strip.total = PN.HudText(strip, 14, "LEFT", nil, true)
    strip.total:SetPoint("BOTTOMLEFT", 5, 3)

    local result = CreateFrame("Frame", nil, f)
    M.result = result
    result:SetPoint("TOPLEFT", 0, -H - 1)
    result:SetSize(W, 24)
    PN.Ground(result)
    result.cells = {}
    for i = 1, 3 do
        local c = { icon = PN.Icon(result, 16), text = PN.HudText(result, 12) }
        c.icon:SetPoint("LEFT", 5 + (i - 1) * 66, 0)
        c.text:SetPoint("LEFT", c.icon, "RIGHT", 3, 0)
        result.cells[i] = c
    end

    local group = CreateFrame("Frame", nil, f)
    M.group = group
    group:SetPoint("TOPLEFT")
    group:SetSize(M.GROUP, M.HEAD + M.ROWS * M.LINE)
    PN.Ground(group)
    group.time = PN.HudText(group, 12, "RIGHT", PN.MUTED)
    group.time:SetPoint("TOPRIGHT", -5, -3)
    group.title = PN.HudText(group, 14, "LEFT", PN.GOLD, true)
    group.title:SetPoint("TOPLEFT", 5, -3)
    group.title:SetPoint("RIGHT", group.time, "LEFT", -4, 0)
    group.sums = {}      -- what this fight brought: mine, then the whole group's
    for i, word in ipairs({ L.YOU, L.GROUP }) do
        local l = { name = PN.HudText(group, 12, "LEFT", PN.MUTED), amount = PN.HudText(group, 14, "RIGHT", nil, true),
            rate = PN.HudText(group, 14, "RIGHT", nil, true) }
        local y = -21 - (i - 1) * 18
        l.name:SetText(word)
        l.name:SetPoint("TOPLEFT", 5, y - 2)
        l.rate:SetWidth(76)
        l.rate:SetPoint("TOPRIGHT", -5, y)
        l.amount:SetPoint("TOPRIGHT", l.rate, "TOPLEFT", -4, 0)
        group.sums[i] = l
    end
    group.rows = {}
    for i = 1, M.ROWS do
        local r = newRow(group, M.LINE, 14)
        group.rows[i] = r
    end

    local card = CreateFrame("Frame", nil, f)
    M.card = card
    card:SetPoint("TOPLEFT")
    card:SetSize(M.WIDE, 90)
    PN.Ground(card, .6)
    card.time = PN.HudText(card, 12, "RIGHT", PN.MUTED)
    card.time:SetPoint("TOPRIGHT", -5, -4)
    card.name = PN.HudText(card, 14, "LEFT", PN.GOLD, true)
    card.name:SetPoint("TOPLEFT", 5, -4)
    card.name:SetPoint("RIGHT", card.time, "LEFT", -4, 0)
    card.total = PN.HudText(card, 14, "LEFT", nil, true)
    card.total:SetPoint("TOPLEFT", 5, -22)
    card.rate = PN.HudText(card, 14, "RIGHT", nil, true)
    card.rate:SetPoint("TOPRIGHT", -5, -22)
    card.rows = {}
    for i = 1, 3 do
        local y = -43 - (i - 1) * 20
        local r = { icon = PN.Icon(card, 16), name = PN.HudText(card, 12), share = PN.HudText(card, 12, "RIGHT", PN.GOLD, true) }
        r.icon:SetPoint("TOPLEFT", 5, y)
        r.share:SetPoint("RIGHT", card, "TOPRIGHT", -5, y - 8)
        r.name:SetPoint("LEFT", r.icon, "RIGHT", 4, 0)
        r.name:SetPoint("RIGHT", card, "TOPRIGHT", -40, y - 8)
        card.rows[i] = r
    end
    card.place = PN.HudText(card, 12, "LEFT", { .5, .85, .4 }, true)
end

local function total(n) return L.DAMAGE:format(PN.Short(n)) end
local function rate(n) return L.RATE:format(PN.Rate(n)) end
function M.PaintStrip(f)
    local s, last = M.strip, D.last
    if M.moving and not f and not last then
        s.name:SetText(L.TARGET_NAME) s.clock:SetText("0:20") s.total:SetText(total(1240)) s.rate:SetText(rate(62))
    elseif f then
        local sec = D.Sec(f)
        s.name:SetText(nameOf(f))
        s.clock:SetText(PN.Clock(f.stop and sec or GetTime() - f.start))
        if D.Counted(f) and f.own > 0 then
            s.total:SetText(total(f.own))
            s.rate:SetText(rate(f.own / sec))
        else
            -- The game hid some of my hits (or our numbers are off): then its own running sum, which only a text may
            -- show. When its session also holds the pull before, the plate says so, or shows what we saw ourselves.
            local amount, perSec, both = D.Live()
            s.rate:SetText("")
            if D.Counted(f) then s.total:SetText(total(0))
            elseif amount ~= nil and not (both and f.own > 0) then
                s.total:SetFormattedText(L.DAMAGE, abbreviated(amount))
                if perSec ~= nil then writeRate(s.rate, perSec) end
                if both then s.name:SetText(L.WITH_BEFORE) end
            elseif f.own > 0 then s.total:SetText(L.DAMAGE_MORE:format(PN.Short(f.own)))
            else s.total:SetText(D.Ready() and L.COUNTING or L.NO_COUNT) end
        end
    elseif last then
        s.name:SetText(nameOf(last))
        s.clock:SetText(PN.Clock(last.sec))
        s.total:SetText(total(last.amount))
        s.rate:SetText(rate(last.rate))
    end
end
function M.PaintResult()
    local spells = D.last.spells
    for i, c in ipairs(M.result.cells) do
        local sp = spells[i]
        c.icon:SetShown(sp ~= nil)
        if sp then c.icon:SetTexture(sp.icon) end
        c.text:SetText(sp and ("%d%%"):format(math.floor(sp.share * 100 + .5)) or "")
    end
end
local function sum(l, amount, perSec)
    l.amount:SetText(amount or "")
    if perSec then writeRate(l.rate, perSec) else l.rate:SetText("") end
end
-- My damage in this fight and the group's. Mine is our own count, so a pull before this one is never in it;
-- the group's comes from the game, which gives no sum a second while it hides the amounts.
local function paintSums(f, s, mine)
    local me, all = M.group.sums[1], M.group.sums[2]
    if f and f.own > 0 and PN.NumbersOn() then
        sum(me, PN.Short(f.own) .. (f.hidden and "+" or ""), not f.hidden and f.own / D.Sec(f) or nil)
    elseif f and f.hidden or not PN.NumbersOn() then   -- we saw nothing ourselves: the game's word
        sum(me, mine and abbreviated(mine.totalAmount) or "...", mine and mine.amountPerSecond or nil)
    else
        sum(me, "0")
    end
    if not s then return sum(all, "...") end
    local n, sec = PN.Num(s.totalAmount), PN.Num(s.durationSeconds)
    sum(all, abbreviated(s.totalAmount), n and sec and sec > 0 and n / sec or nil)
end
function M.PaintGroup(live)
    local g, n = M.group, 0
    local key = PN.db.type
    local sums = key == "DamageDone"
    if live or M.moving then
        local f, s, mine = D.Now(), nil, nil
        g.title:SetText(sums and f and nameOf(f) or PN.TYPES[key].name)
        g.time:SetText(PN.Clock(f and D.Sec(f) or 0))
        n, s, mine = paintLive(g.rows, key)
        if sums then paintSums(f, s, mine) end
    else
        local last = D.last
        g.title:SetText(nameOf(last))
        g.time:SetText(PN.Clock(last.sec))
        if last.key ~= key then
            last.key = last.where and key or nil
            last.show = key == "DamageDone" and last.data or last.where and D.Players(last.where, key) or nil
        end
        n = paintDone(g.rows, last.show, key)
        if sums then
            sum(g.sums[1], PN.Short(last.amount), last.rate)
            sum(g.sums[2], PN.Short(last.data.total), last.data.total / math.max(1, last.sec))
        end
    end
    local head = sums and M.HEAD or 22
    for _, l in ipairs(g.sums) do for _, t in pairs(l) do t:SetShown(sums) end end
    if g.head ~= head then
        g.head = head
        for i, r in ipairs(g.rows) do
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 1, -head - (i - 1) * M.LINE)
            r:SetPoint("TOPRIGHT", -1, -head - (i - 1) * M.LINE)
        end
    end
    g:SetHeight(head + 1 + math.max(1, n) * M.LINE)
    return g:GetHeight()
end
function M.PaintCard()
    local c, last = M.card, D.last
    c.name:SetText(nameOf(last))
    c.time:SetText(PN.Clock(last.sec))
    c.total:SetText(total(last.amount))
    c.rate:SetText(rate(last.rate))
    local shown = 0
    for i, r in ipairs(c.rows) do
        local sp = last.spells[i]
        r.icon:SetShown(sp ~= nil)
        if sp then r.icon:SetTexture(sp.icon) shown = i end
        r.name:SetText(sp and sp.name or "")
        r.share:SetText(sp and ("%d%%"):format(math.floor(sp.share * 100 + .5)) or "")
    end
    local n, h = #last.data.rows, 44 + shown * 20
    c.place:ClearAllPoints()
    c.place:SetPoint("TOPLEFT", 5, -h + 1)
    c.place:SetText(n > 1 and L.PLACE_BY_DAMAGE:format(last.data.mine.place, n) or "")
    c:SetHeight(h + (n > 1 and 18 or 0))
    return c:GetHeight()
end

function M.Draw()
    if not PN.db then return end
    local now = GetTime()
    local state, rest = M.State(now)
    if state == "off" or M.big and M.big:IsShown() then   -- (the big list stands in for the small one)
        if M.f then M.f:Hide() end
        M.shown = state
        return
    end
    M.Build()
    -- between fights nothing changes, so nothing is drawn again
    local x, y = M.Place()
    local stamp = table.concat({ state, tostring(rest), x, y, PN.db.type, tostring(D.last), PN.db.plate }, " ")
    local f = D.Now()
    if stamp == M.stamp and not f and M.f:IsShown() then return end
    M.stamp, M.shown = stamp, state
    M.f:ClearAllPoints()
    local scale = PN.db.plate / 100 * M.BASE
    M.f:SetScale(scale)
    M.f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / scale, -y / scale)
    M.strip:SetShown(state == "strip" or state == "result")
    M.result:SetShown(state == "result")
    M.group:SetShown(state == "rows")
    M.card:SetShown(state == "card")
    local h = H
    if state == "strip" or state == "result" then M.PaintStrip(f) end
    if state == "result" then M.PaintResult() h = H + 25 end
    if state == "rows" then h = M.PaintGroup(f) end
    if state == "card" then h = M.PaintCard() end
    M.f:SetSize(state == "rows" and M.GROUP or state == "card" and M.WIDE or W, h)
    M.f:SetAlpha(rest and M.REST or 1)
    M.f:Show()
end
function D.Changed(what)
    M.stamp = nil
    PN.Safe(M.Draw)
    if PN.V then PN.Safe(PN.V.Changed, what) end
end
PN.On("PLAYER_LOGIN", function()
    C_Timer.NewTicker(.25, function() PN.Safe(D.LookAtTarget) PN.Safe(M.Draw) if M.big and M.big:IsShown() then PN.Safe(M.PaintBig) end end)
end)

---------------------------------------------------------------------------
-- The same button in a fight: a large list to look at. It never listens to the pad, so the fight goes on.
function M.PaintBig()
    local b = M.big
    b.title:SetText(PN.TYPES[PN.db.type].name)
    b.time:SetText(PN.Clock(D.fight and D.Sec(D.fight) or 0))
    local n = paintLive(b.rows, PN.db.type)
    b.empty:SetShown(n == 0)
    b:SetHeight(54 + math.max(1, n) * 42)
end
function M.ToggleBig()
    if not M.big then
        local b = CreateFrame("Frame", "PocketNeatsBig", UIParent)
        M.big = b
        b:Hide()
        b:SetFrameStrata("HIGH")
        b:SetSize(520, 100)
        b:SetPoint("TOP", 0, -120)
        PN.Plate(b, .9)
        b.title = PN.Text(b, 20, "LEFT", PN.GOLD, true)
        b.title:SetPoint("TOPLEFT", 14, -14)
        b.time = PN.Text(b, 18, "RIGHT", PN.MUTED)
        b.time:SetPoint("TOPRIGHT", -14, -15)
        b.empty = PN.Text(b, 16, "LEFT", PN.MUTED)
        b.empty:SetPoint("TOPLEFT", 14, -60)
        b.empty:SetText(L.EMPTY)
        b.rows = {}
        for i = 1, 8 do
            local r = newRow(b, 42, 20)
            r:SetPoint("TOPLEFT", 1, -48 - (i - 1) * 42)
            r:SetPoint("TOPRIGHT", -1, -48 - (i - 1) * 42)
            b.rows[i] = r
        end
    end
    if M.big:IsShown() then
        M.big:Hide()
    else
        M.PaintBig()
        M.big:Show()
    end
    M.Draw()
end
PN.On("PLAYER_REGEN_ENABLED", function()
    if M.big and M.big:IsShown() then M.big:Hide() PN.Safe(M.Draw) end
end)
