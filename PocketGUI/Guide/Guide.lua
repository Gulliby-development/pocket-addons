-- The part "guide": Polestar's step on a small plate at the right, for a thumb and a 5 inch screen: whose turn it is,
-- what to do there, how many are left and who comes next. Nothing on it is protected, so it also changes in a fight.
-- Polestar's own window stays one touch away; while it is open the plate is only the button that folds it again.
-- The two bars pause the guide: Polestar hides, and the plate stays as the one button that brings it back.
local _, ns = ...
local HG, G = ns.HG, ns.Guide
local S, L = HG.S, G.L
local KEY = "guide"
local W, H, PAD, HEAD, MOST = 220, 222, 10, 32, 8
-- How far down the plate may reach on the board, both counted from the screen's bottom since what stands there does too:
-- the effects over the target's box begin at 526, the focus, while there is one, at 408 (Units). 162: the target's left end
-- from the middle; a plate the player moved further left has other things under it and keeps the least height, H.
local FLOOR, FOCUS, SIDE = 768 - 520, 768 - 404, 162
-- Over the game's own quest tracker, which stands at the same place: in a fight it may come back unseen (Map/Quests.lua can
-- only make it see-through then), and what lies on top takes the touches
local LEVEL = 200
local high = H -- how tall it may be now
local f, page, rows, view, on = nil, nil, {}, nil, false
local short, menu, sure, inFight, asked = false, false, 0, false, false
local heardOn -- Polestar's messages are heard once a session

local function button(parent, w, h, text, fn)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b.box = S.Flat(b, 1)
    b.box.Back(.09, { 1, 1, 1 })
    b.text = S.Text(b, 14, S.TEXT, true)
    b.text:SetPoint("CENTER")
    b.text:SetText(text)
    local light = b:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints() light:SetColorTexture(1, 1, 1, .1)
    b:SetScript("OnClick", fn)
    return b
end
local function engine(name, ...) local P = G.P() if P then return G.Ask(P.Engine, name, ...) end end
local function bind(name) local P = G.P() if P then G.Ask(P.Bindings, name) end end
local function full(open) local P = G.P() if P then G.Ask(P, "Set", "ui.shown", open) end end

---------------------------------------------------------------------------
local function row(i)
    local r = rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, page)
    r:SetWidth(W - 4)
    r.mark = r:CreateTexture(nil, "BACKGROUND")
    r.mark:SetAllPoints() r.mark:SetColorTexture(S.GOLD[1], S.GOLD[2], S.GOLD[3], .1)
    r.bar = r:CreateTexture(nil, "ARTWORK")
    r.bar:SetPoint("TOPLEFT") r.bar:SetPoint("BOTTOMLEFT") r.bar:SetWidth(3) r.bar:SetColorTexture(unpack(S.GOLD))
    r.pic = r:CreateTexture(nil, "ARTWORK")
    r.pic:SetSize(18, 18) r.pic:SetPoint("TOPLEFT", 6, -5)
    r.text = S.Text(r, 14)
    r.text:SetJustifyH("LEFT") r.text:SetMaxLines(3)
    r.count = S.Text(r, 14, S.GOLD, true)
    r.count:SetPoint("TOPRIGHT", -6, -6) r.count:SetJustifyH("RIGHT")
    r.tick = button(r, 28, 28, "", function() local v = view if v and v.index then engine("ToggleGoal", v.index, r.goal) end G.Soon() end)
    r.tick:SetPoint("TOPRIGHT", -2, -1)
    r.tick.sign = r.tick:CreateTexture(nil, "ARTWORK")
    r.tick.sign:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready") r.tick.sign:SetSize(16, 16) r.tick.sign:SetPoint("CENTER") r.tick.sign:SetAlpha(.35)
    r:SetScript("OnClick", function() local v = view if v and v.index and r.goal then engine("AimGoal", v.index, r.goal) end G.Soon() end)
    rows[i] = r
    return r
end

local function build()
    f = CreateFrame("Frame", "PocketGUIGuide", UIParent)
    f:SetSize(W, H) f:SetFrameStrata("LOW")
    f.back = CreateFrame("Frame", nil, f) -- as high as what is on it; the place itself keeps its size
    f.back:SetPoint("TOPLEFT") f.back:SetPoint("TOPRIGHT") f.back:SetFrameLevel(LEVEL - 4)
    page = CreateFrame("Frame", nil, f) -- everything on it lies over the ground
    page:SetPoint("TOPLEFT") page:SetPoint("TOPRIGHT") page:SetHeight(H) page:SetFrameLevel(LEVEL) page:SetClipsChildren(true) -- a last guard, should a font be taller than we count
    f.box = S.Flat(f.back, .55)
    f.head = f.back:CreateTexture(nil, "BACKGROUND", nil, -6) -- a warm band behind the number of the step
    f.head:SetPoint("TOPLEFT", 2, -2) f.head:SetPoint("TOPRIGHT", -2, -2) f.head:SetHeight(HEAD - 2) f.head:SetColorTexture(0, 0, 0, .25)
    f.side = f.back:CreateTexture(nil, "BORDER") f.side:SetPoint("TOPLEFT") f.side:SetPoint("BOTTOMLEFT") f.side:SetWidth(2) f.side:SetColorTexture(unpack(S.GOLD))
    f.prev = button(page, 32, HEAD - 8, "<", function() engine("Prev") G.Soon() end) f.prev:SetPoint("TOPLEFT", 4, -4)
    f.next = button(page, 32, HEAD - 8, ">", function() engine("Next") G.Soon() end) f.next:SetPoint("LEFT", f.prev, "RIGHT", 3, 0)
    f.dots = button(page, 32, HEAD - 8, "", function() menu = not menu G.Draw() end) f.dots:SetPoint("TOPRIGHT", -4, -4)
    for i = -1, 1 do -- three round points, the sign of a menu
        local t = f.dots:CreateTexture(nil, "ARTWORK")
        t:SetTexture(S.MEDIA .. "Round") t:SetSize(5, 5) t:SetPoint("CENTER", i * 8, 0) t:SetVertexColor(unpack(S.TEXT))
    end
    f.pause = button(page, 32, HEAD - 8, "", function() menu = false G.Hide(true) G.Soon() end) f.pause:SetPoint("RIGHT", f.dots, "LEFT", -3, 0)
    for i = -1, 1, 2 do
        local t = f.pause:CreateTexture(nil, "ARTWORK")
        t:SetSize(4, 12) t:SetPoint("CENTER", i * 4, 0) t:SetColorTexture(unpack(S.TEXT))
    end
    for _, b in ipairs({ f.prev, f.next, f.pause, f.dots }) do b:SetHitRectInsets(-1, -1, -4, -4) end -- 32 high for a finger
    f.step = CreateFrame("Button", nil, page) -- a touch on the number goes back to the step that is due
    f.step:SetPoint("LEFT", f.next, "RIGHT", 4, 0) f.step:SetHeight(HEAD - 8)
    f.step.text = S.Text(f.step, 13, S.TEXT, true) f.step.text:SetPoint("CENTER")
    f.step:SetScript("OnClick", function() local live = engine("GetLiveStep") if live then engine("LookAt", live) G.Soon() end end)
    f.track = page:CreateTexture(nil, "BORDER") f.track:SetPoint("TOPLEFT", 2, -HEAD) f.track:SetSize(W - 4, 3) f.track:SetColorTexture(0, 0, 0, .55) -- how far the guide is
    f.line = page:CreateTexture(nil, "ARTWORK") f.line:SetPoint("TOPLEFT", 2, -HEAD) f.line:SetHeight(3) f.line:SetColorTexture(unpack(S.GOLD))

    f.title = S.Text(page, 14, S.GOLD, true) f.title:SetWidth(W - 2 * PAD) f.title:SetJustifyH("LEFT") f.title:SetMaxLines(2)
    f.place = S.Text(page, 11, S.MUTED) f.place:SetWidth(W - 2 * PAD) f.place:SetJustifyH("LEFT") f.place:SetWordWrap(false)
    f.more = S.Text(page, 11, S.MUTED) f.more:SetWidth(W - 2 * PAD) f.more:SetJustifyH("LEFT") f.more:SetWordWrap(false)
    f.note = CreateFrame("Button", nil, page) f.note:SetWidth(W - 2 * PAD)
    f.note.text = S.Text(f.note, 12, { .8, .75, .66 }) f.note.text:SetPoint("TOPLEFT") f.note.text:SetWidth(W - 2 * PAD) f.note.text:SetJustifyH("LEFT")
    f.note:SetScript("OnClick", function() short = not short G.Draw() end)
    f.hereLine = page:CreateTexture(nil, "ARTWORK") f.hereLine:SetSize(W - 4, 1) f.hereLine:SetColorTexture(S.GOLD[1], S.GOLD[2], S.GOLD[3], .5)
    f.here = S.Text(page, 13, S.GOLD, true) f.here:SetJustifyH("LEFT") f.here:SetWordWrap(false)
    f.hereCount = S.Text(page, 13, S.TEXT, true)
    f.hereMore = S.Text(page, 11, S.MUTED) f.hereMore:SetWidth(W - 2 * PAD) f.hereMore:SetJustifyH("LEFT") f.hereMore:SetWordWrap(false)
    f.then_ = S.Text(page, 12, S.TEXT) f.then_:SetWidth(W - 2 * PAD) f.then_:SetJustifyH("LEFT") f.then_:SetWordWrap(false)

    local third = math.floor((W - 4 * 4) / 3)
    f.menu = CreateFrame("Frame", nil, page) f.menu:SetSize(W, 34)
    f.skip = button(f.menu, third + 16, 34, L.SKIP, function()
        if view and view.undo then engine("UndoSkip")
        elseif GetTime() < sure then sure = 0 engine("Skip")
        else sure = GetTime() + 3 C_Timer.After(3.05, function() if on then G.Draw() end end) return G.Draw() end
        G.Soon()
    end)
    f.guides = button(f.menu, third - 8, 34, L.GUIDES, function() menu = false bind("Menu") G.Soon() end)
    f.full = button(f.menu, third - 8, 34, L.FULL, function() menu = false full(true) G.Soon() end)
    f.skip:SetPoint("LEFT", 4, 0) f.guides:SetPoint("LEFT", f.skip, "RIGHT", 4, 0) f.full:SetPoint("LEFT", f.guides, "RIGHT", 4, 0)
    -- one wide button for everything that is not a step: pick a guide, go on, answer, fold the full window
    f.wide = button(page, W - 2 * PAD, 34, "", function() if f.wide.go then f.wide.go() end G.Soon() end)
    -- a question of Polestar's, answered here
    local half = math.floor((W - 3 * 4) / 2)
    f.ask = CreateFrame("Frame", nil, page) f.ask:SetWidth(W)
    f.ask.text = S.Text(f.ask, 12, S.WARN) f.ask.text:SetPoint("TOPLEFT", PAD, 0) f.ask.text:SetWidth(W - 2 * PAD) f.ask.text:SetJustifyH("LEFT") f.ask.text:SetMaxLines(3)
    f.ask.yes = button(f.ask, half, 34, L.YES, function() if view and view.asks then view.asks.answer(true) end G.Soon() end) f.ask.yes:SetPoint("BOTTOMLEFT", 4, 0) f.ask.yes.box.Edge(S.GOLD)
    f.ask.no = button(f.ask, half, 34, L.NO, function() if view and view.asks then view.asks.answer(false) end G.Soon() end) f.ask.no:SetPoint("LEFT", f.ask.yes, "RIGHT", 4, 0)
    HG.Place{ key = "guide", title = L.TITLE, part = KEY, frame = f, x = 1024 - W, y = 186, w = W, h = H, at = "TOPRIGHT", icon = "Interface\\Icons\\INV_Misc_Map_01",
        lay = function(point, x, y, scale)
            f:SetScale(scale) f:ClearAllPoints()
            HG.UnderMap("guide", f, point, x, y, scale)
            HG.Lay("quests") -- the quest items stand beside it
        end }
end

---------------------------------------------------------------------------
local parts
-- What this drawing shows. The rest goes at the end of it: a button that is hidden under a finger, even for a moment, loses
-- the touch, and Polestar's messages can draw the plate several times a second.
local drawn = {}
local function show(region) drawn[region] = true region:Show() end
local function sweep(list) for _, r in ipairs(list) do if not drawn[r] then r:Hide() end end end
local function put(region, y, h, x) region:ClearAllPoints() region:SetPoint("TOPLEFT", x or PAD, -y) show(region) return y + h end
local function tall(fs, least) return math.max(least or 0, HG.Num(fs:GetStringHeight()) or 0) end
local function wide(text, go, y) f.wide.text:SetText(text) f.wide.go = go return put(f.wide, y, 34) + PAD end

-- Fills a row with a goal; returns its height. Also only to measure: the tick comes with the last call
local function fill(r, g, last)
    r.goal = g.i
    r.pic:SetTexture(g.pic) if g.pic:find("Icons") then r.pic:SetTexCoord(.08, .92, .08, .92) else r.pic:SetTexCoord(0, 1, 0, 1) end
    r.mark:SetShown(g.now) r.bar:SetShown(g.now)
    local count = g.cur and g.max and g.max > 1 and g.cur .. "/" .. g.max or ""
    r.count:SetText(count)
    local room = count ~= "" and math.ceil(HG.Num(r.count:GetStringWidth()) or 30) + 6 or g.tick and 30 or 0
    r.text:SetWidth(W - 4 - 30 - room - 4)
    r.text:SetText(g.text) r.text:SetTextColor(unpack(g.optional and S.MUTED or S.TEXT))
    r.text:ClearAllPoints() r.text:SetPoint("TOPLEFT", 30, -6)
    local h = math.max(28, tall(r.text, 13) + 11)
    r:SetHeight(h)
    if last then r.tick:SetShown(g.tick and count == "") end
    return h
end
-- The room from the plate's top down to what stands under it. Never less than H: so much was always free
local function room()
    local s = f:GetScale()
    local top, left, wide = HG.Num(f:GetTop()), HG.Num(f:GetLeft()), HG.Num(UIParent:GetWidth())
    if inFight or not (top and left and wide) or left * s < wide / 2 + SIDE then return H end
    local focus = UnitExists and UnitExists("focus")
    local foot = (HG.Secret(focus) or focus) and FOCUS or FLOOR
    return math.max(H, math.floor((top * s - foot) / s))
end
-- What is left to do in the dungeon we are in, under the step: its name and how many quests are done, then a line for each
-- thing. measure: only says how high it is. Lines that do not fit are counted; finished quests go without a word, the head counts them.
local lines = {}
local function line(i)
    local r = lines[i]
    if r then return r end
    r = CreateFrame("Frame", nil, page)
    r:SetWidth(W - 2 * PAD)
    r.count = S.Text(r, 12, S.GOLD, true) r.count:SetPoint("TOPRIGHT") r.count:SetJustifyH("RIGHT")
    r.text = S.Text(r, 12, S.TEXT) r.text:SetJustifyH("LEFT") r.text:SetMaxLines(2)
    lines[i] = r
    return r
end
local LOOK = { loot = { S.WARN, 0 }, quest = { S.GOLD, 0 }, goal = { S.TEXT, 8 }, ready = { S.GOOD, 0 } }
local TICK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t "
local BOSS = "|cffb09e85%s|r"
local function here(d, y, most, measure)
    local top = y
    f.hereCount:SetText(d.total > 0 and d.done .. "/" .. d.total or "")
    f.here:SetWidth(W - 2 * PAD - 8 - math.ceil(HG.Num(f.hereCount:GetStringWidth()) or 24))
    f.here:SetText(d.name)
    if not measure then put(f.hereLine, y + 5, 1, 2) f.hereCount:ClearAllPoints() f.hereCount:SetPoint("TOPRIGHT", -PAD, -y - 10) show(f.hereCount) end
    if measure then y = y + 10 + tall(f.here, 15) + 3 else y = put(f.here, y + 10, tall(f.here, 15) + 3) end
    local n, left = #d.lines, 0
    local shown = 0
    for i, l in ipairs(d.lines) do
        local r, look = line(i), LOOK[l.kind]
        r.count:SetText(l.count or "")
        local wide = W - 2 * PAD - look[2] - (l.count and math.ceil(HG.Num(r.count:GetStringWidth()) or 30) + 6 or 0)
        local boss = l.boss and BOSS:format(l.boss)
        r.text:ClearAllPoints() r.text:SetPoint("TOPLEFT", look[2], 0) r.text:SetWidth(wide)
        r.text:SetText(l.kind == "loot" and (boss and L.LOOT_OF:format(l.text, boss) or L.LOOT:format(l.text)) or boss and l.text .. " (" .. boss .. ")" or l.kind == "ready" and TICK .. l.text or l.text)
        r.text:SetTextColor(unpack(look[1]))
        local h = tall(r.text, 14) + 2
        if left > 0 or y + h + (i < n and 16 or 0) > most then -- once one does not fit, none after it: the order stays
            if l.kind ~= "ready" and l.kind ~= "quest" then left = left + 1 elseif left == 0 then left = .5 end
        else
            r:SetHeight(h) y = y + h shown = i
            if not measure then put(r, y - h, h) end
        end
    end
    left = math.floor(left)
    if shown > 0 and left > 0 and d.lines[shown].kind == "quest" then -- a quest's name alone at the end says nothing
        y = y - lines[shown]:GetHeight() drawn[lines[shown]] = nil
    end
    if left > 0 and not measure then f.hereMore:SetText(L.MORE:format(left)) y = put(f.hereMore, y, 14) end
    return measure and y - top or y
end
local function step(v, db, d)
    local small = inFight and db.fight
    f.step.text:SetText(v.at .. " / " .. v.total)
    f.step.text:SetTextColor(unpack(v.live and S.TEXT or S.WARN))
    f.line:SetWidth(math.max(4, (W - 4) * v.share)) show(f.line) show(f.track)
    for _, b in ipairs({ f.prev, f.next, f.dots, f.step }) do show(b) end
    local pause = G.CanHide()
    if pause then show(f.pause) end
    f.step:SetPoint("RIGHT", pause and f.pause or f.dots, "LEFT", -4, 0)
    f.dots.box.Edge(v.asks and S.WARN or menu and S.GOLD or S.EDGE)
    local y = HEAD + 10
    f.title:SetText(v.title or "") y = put(f.title, y, tall(f.title, 15) + 2)
    if v.place and not small then f.place:SetText(v.place) y = put(f.place, y, 13) end
    y = y + 2

    -- The plate never grows past its room (`high`): what has to stand at the bottom is counted first, then the goals take
    -- what is left, then the rest. The goal the arrow leads to always shows.
    local question = not small and v.asks and v.asks.answer and 0
    if question then f.ask.text:SetText(v.asks.text) question = tall(f.ask.text, 14) + 4 + 34 end
    local foot = 6 + (small and 0 or (menu and 38 or 0) + (v.asks and (question or 34) + 4 or 0))
    local list, most, gone = {}, small and 1 or HG.Clamp(HG.Num(db.goals) or 6, 1, MOST), 0
    -- from the fourth goal on they leave room for who comes next and two lines of the tip
    local rest = small and 0 or (v.next and db.next and 18 or 0) + (v.note and db.note and 32 or 0)
    for _, g in ipairs(v.goals) do if g.now then list[1] = g end end
    for _, g in ipairs(v.goals) do if list[1] ~= g then list[#list + 1] = g end end
    -- in a dungeon its own list comes before further goals of the step, as far as both fit
    local inside = d and here(d, 0, 1e4, true) or 0
    local used, n = 0, 0
    for _, g in ipairs(list) do
        if n == most then break end
        local h = fill(row(n + 1), g)
        local more = #list > n + 1 and 16 or 0 -- the line that counts the others
        if n > 0 and y + used + h + 1 + more + foot + inside + (n >= 3 and rest or 0) > high then break end
        used, n = used + h + 1, n + 1
    end
    gone = #list - n
    for i = #list, n + 1, -1 do list[i] = nil end
    table.sort(list, function(p, q) return p.i < q.i end)
    for i, g in ipairs(list) do y = put(row(i), y, fill(row(i), g, true) + 1, 2) end
    local extra = {}
    if gone > 0 then extra[1] = L.MORE:format(gone) end
    if v.done > 0 then extra[#extra + 1] = L.DONE:format(v.done) end
    if extra[1] and not small and y + 16 + foot <= high then f.more:SetText(table.concat(extra, ", ")) y = put(f.more, y + 2, 14) end
    if d and y + 50 + foot <= high then y = here(d, y, high - foot) end
    if not small then
        if v.next and db.next and y + 18 + foot <= high then
            local all = v.others and v.others > 0
            f.then_:SetWordWrap(false) f.then_:SetMaxLines(1)
            f.then_:SetText(all and L.THEN_N:format(v.next, v.others) or L.THEN:format(v.next))
            local one = tall(f.then_, 15)
            if all and y + 3 * one + 32 + foot <= high then -- all who wait at this step by name, when three lines hold them
                f.then_:SetWordWrap(true) f.then_:SetMaxLines(4)
                f.then_:SetText(L.THEN:format(table.concat(v.names, ", ")))
                if tall(f.then_, 15) > 3.5 * one then
                    f.then_:SetWordWrap(false) f.then_:SetMaxLines(1) f.then_:SetText(L.THEN_N:format(v.next, v.others))
                end
            end
            y = put(f.then_, y + 3, tall(f.then_, 15))
        end
        local left = high - y - 4 - foot
        if v.note and db.note and left >= 28 then
            f.note.text:SetMaxLines(short and 2 or math.max(2, math.floor(left / 15))) f.note.text:SetText(v.note)
            local h = math.min(left, tall(f.note.text, 14))
            f.note:SetHeight(h)
            y = put(f.note, y + 4, h)
        end
        if question then f.ask:SetHeight(question) y = put(f.ask, y + 4, question, 0)
        elseif v.asks then y = wide(v.asks.text, function() full(true) end, y + 4) - PAD end
        if menu then
            local again = GetTime() < sure
            f.skip.text:SetText(v.undo and L.UNDO or again and L.SURE or L.SKIP) f.skip.box.Edge(again and S.WARN or S.EDGE)
            y = put(f.menu, y + 4, 34, 0)
        end
    end
    return y + 6
end

function G.Draw()
    asked = false
    if not f or not on then return end
    local db, v = HG.DB(KEY), G.View()
    if view and (view.index ~= v.index or view.guide ~= v.guide) then short = false end
    view = v
    drawn = {}
    high = room() page:SetHeight(high)
    local y
    local d = v.state ~= "away" and G.Dungeon() or nil
    if v.state == "step" then y = step(v, db, d)
    else
        if v.state == "pick" then f.title:SetText(L.PICK_D) y = put(f.title, 8, tall(f.title, 15) + 6) y = wide(L.PICK, function() bind("Menu") end, y)
        elseif v.state == "hidden" then f.title:SetText(L.PAUSED) y = put(f.title, 8, 21)
            y = wide(L.GO_ON, function() G.Hide(false) if v.again then bind("Pause") end end, y)
        elseif v.state == "paused" then f.title:SetText(L.PAUSED) y = put(f.title, 8, 21) y = wide(L.GO_ON, function() bind("Pause") end, y)
        elseif v.state == "ended" then f.title:SetText(L.ENDED) y = put(f.title, 8, tall(f.title, 15) + 6) y = wide(v.asks and L.ASKS or L.PICK, v.asks and function() full(true) end or function() bind("Menu") end, y)
        elseif v.state == "away" then y = wide(L.FOLD, function() full(false) end, PAD) end
    end
    if d and y and v.state ~= "step" then y = here(d, y - 4, high - 6) + 6 end
    sweep(parts) sweep(rows) sweep(lines)
    G.DungeonWindow(d ~= nil and y ~= nil)
    f:SetShown(y ~= nil)
    f.head:SetShown(v.state == "step")
    if y then f.back:SetHeight(math.min(high, y)) end
    f.used, f.most, y = y or 0, high, y and math.min(high, y)
    -- the quest list steps aside for the guide, or goes under it; under a paused one it always stands
    local list = db.quests == "under" or v.state == "hidden" or v.state == "paused"
    if ns.Map and ns.Map.Beside then ns.Map.Beside(y and { frame = f.back, w = W, h = H, room = high, used = y, list = list, items = not db.buttons or db.quests == "under" or v.state ~= "step" } or nil) end
end
function G.TestMenu(on) menu = on end -- for test/guide-sweep.lua
function G.GoalShown() for _, r in ipairs(rows) do if r:IsShown() and r.mark:IsShown() then return true end end return false end
-- Its messages come in bursts
function G.Soon()
    if asked or not on then return end
    asked = true
    C_Timer.After(.1, G.Draw)
end

---------------------------------------------------------------------------
-- The arrow and the buttons of Polestar: put where our screen has room, and moved in our own arranging mode
local ARROW, BUTTONS = { x = 412, y = 8, w = 200, h = 100 }, { x = 900, y = 636 }
local function arrowPos(x, y) return { point = "TOPLEFT", relPoint = "TOPLEFT", x = x, y = -y } end
local function arrowHome() return UIParent:GetWidth() / 2 - ARROW.w / 2, ARROW.y end
local function buttonsPos(x, y) -- the middle of the quest item button, from the screen's middle
    return { "CENTER", "CENTER", x - UIParent:GetWidth() / 2, UIParent:GetHeight() / 2 - y }
end
local function buttonsHome() return UIParent:GetWidth() / 2 + BUTTONS.x - HG.W / 2, UIParent:GetHeight() - (HG.H - BUTTONS.y) end -- under the target, over the zoom buttons' left
local function pole() local P = G.P() return P and P.QoL and P.QoL.Buttons end
local function settle(db)
    if db.arrow then
        local at = db.arrowAt and db.arrowAt[HG.Shape()]
        local x, y = arrowHome()
        if type(at) == "table" and HG.Num(at.x) and HG.Num(at.y) then x, y = at.x, at.y end
        G.Put("nav.arrowPos", arrowPos(x, y))
    else G.Back("nav.arrowPos") end
    G.ArrowLook(db.look and on and true or false)
    G.Put("qol.hideButtonsWithGuide", false)
    if db.buttons then G.Put("qol.targetSimple", true) else G.Back("qol.targetSimple") end
    -- No button for the step's creature on the screen: Polestar's own macro PolestarTarget does it from any pad button.
    -- Polestar keeps that macro up to date; it stays when we go, so no bar loses it.
    if db.macro then
        G.Put("qol.targetButton", false)
        local P = G.P()
        if G.Ask(P, "Get", "qol.targetMacro") == false then G.Ask(P, "Set", "qol.targetMacro", true) end
    else G.Back("qol.targetButton") end
    local B = pole()
    if not B then return end
    HG.AfterCombat("guide:buttons", function()
        if db.buttons and on then
            if db.buttonsWas == nil or db.buttonsWas == false then db.buttonsWas = { G.Ask(B, "SavedPos") } end
            local at = db.buttonsAt and db.buttonsAt[HG.Shape()]
            local x, y = buttonsHome()
            if type(at) == "table" and HG.Num(at.x) and HG.Num(at.y) then x, y = at.x, at.y end
            G.Ask(B, "SetPosition", buttonsPos(x, y))
        elseif type(db.buttonsWas) == "table" then
            G.Ask(B, "SetPosition", db.buttonsWas[1])
            db.buttonsWas = false
        end
    end)
end
local function guests()
    local function at(name) local t = HG.DB(KEY)[name] t = t and t[HG.Shape()] return type(t) == "table" and HG.Num(t.x) and HG.Num(t.y) and t or nil end
    local function set(name, x, y) local db = HG.DB(KEY) if type(db[name]) ~= "table" then db[name] = {} end db[name][HG.Shape()] = x and { x = x, y = y } or nil settle(db) end
    HG.AddGuest{ key = "Polestar:arrow", addon = "Polestar", title = L.ARROW, icon = "Interface\\Icons\\INV_Misc_Map_01",
        box = function() if not (on and HG.DB(KEY).arrow) then return end local x, y = arrowHome() local t = at("arrowAt") return t and t.x or x, t and t.y or y, ARROW.w, ARROW.h end,
        moved = function() return at("arrowAt") ~= nil end, move = function(x, y) set("arrowAt", x, y) end, reset = function() set("arrowAt") end }
    -- the column: the hearthstone over the quest item, the target and a rare under it
    HG.AddGuest{ key = "Polestar:buttons", addon = "Polestar", title = L.BUTTONS, icon = "Interface\\Icons\\INV_Misc_Gear_01",
        box = function() if not (on and HG.DB(KEY).buttons) then return end local x, y = buttonsHome() local t = at("buttonsAt") return (t and t.x or x) - 20, (t and t.y or y) - 64, 40, 128 end,
        moved = function() return at("buttonsAt") ~= nil end, move = function(x, y) set("buttonsAt", x + 20, y + 64) end, reset = function() set("buttonsAt") end }
end

---------------------------------------------------------------------------
local function start()
    if not (on and G.P()) then return end
    if not f then
        build()
        parts = { f.prev, f.next, f.pause, f.dots, f.step, f.line, f.track, f.title, f.place, f.more, f.note, f.then_, f.menu, f.wide, f.ask, f.here, f.hereCount, f.hereLine, f.hereMore }
        guests()
    end
    if not heardOn then
        heardOn = true
        for _, m in ipairs({ "GUIDE_CHANGED", "STEP_CHANGED", "TABS_CHANGED", "STEP_UPDATED", "SETTING_CHANGED", "POLESTAR_HIDDEN", "POLESTAR_PAUSED", "STEP_UNDO_CHANGED", "WAYPOINT_CHANGED", "ROUTE_CHOICE", "DUNGEON_RUN_CHANGED" }) do
            G.Ask(G.P(), "On", m, G.Soon)
        end
    end
    G.Put("ui.shown", false)
    settle(HG.DB(KEY))
    G.Soon()
end
HG.Part{ key = KEY, title = L.TITLE,
    defaults = { goals = 6, roomy = false, note = true, next = true, quests = "hide", fight = true, arrow = true, look = true, buttons = true, macro = true, kept = {}, arrowAt = {}, buttonsAt = {} },
    options = {
        { key = "goals", text = L.O_goals, min = 1, max = MOST },
        { key = "next", text = L.O_next },
        { key = "note", text = L.O_note, desc = L.O_note_D },
        { key = "fight", text = L.O_fight, desc = L.O_fight_D },
        { key = "quests", text = L.O_quests, desc = L.O_quests_D, values = { { "hide", L.Q_HIDE }, { "under", L.Q_UNDER } } },
        { key = "arrow", text = L.O_arrow, desc = L.O_arrow_D },
        { key = "look", text = L.O_look, desc = L.O_look_D },
        { key = "macro", text = L.O_macro, desc = L.O_macro_D },
        { key = "buttons", text = L.O_buttons, desc = L.O_buttons_D },
    },
    changed = function(db) if on and G.P() then settle(db) G.Soon() end end,
    note = function() if not G.P() then return L.NONE end end,
    enable = function(db)
        if not db.roomy then -- three goals were the most that fitted once; who chose another number keeps it
            db.roomy = true
            if db.goals == 3 then db.goals = 6 end
        end
        on = true start()
    end,
    disable = function(db)
        on = false
        if f then f:Hide() end
        G.DungeonWindow(false)
        if ns.Map and ns.Map.Beside then ns.Map.Beside(nil) end
        if not G.P() then return end
        settle({ arrow = false, buttons = false, buttonsWas = db.buttonsWas })
        db.buttonsWas = false
        for path in pairs(db.kept) do G.Back(path) end
    end }
-- Polestar reads its saved guide at the login too, maybe after us
HG.On("PLAYER_ENTERING_WORLD", function() C_Timer.After(1, start) end, KEY)
HG.On("DISPLAY_SIZE_CHANGED", function() if G.P() and f then settle(HG.DB(KEY)) end end, KEY)
HG.On("PLAYER_FOCUS_CHANGED", function() G.Soon() end, KEY)
HG.On("PLAYER_REGEN_DISABLED", function() inFight, menu = true, false G.Soon() end, KEY)
HG.On("PLAYER_REGEN_ENABLED", function() inFight = false G.Soon() end, KEY)
for _, e in ipairs({ "ZONE_CHANGED_NEW_AREA", "QUEST_LOG_UPDATE", "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP" }) do HG.On(e, function() C_Timer.After(.3, G.Soon) end, KEY) end
