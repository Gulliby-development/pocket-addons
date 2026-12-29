-- The placement mode ("Move frames"): the game stays in sight, every frame is a thin outline to drag by a finger or push by
-- the D-pad. Ours and other addons' plates move at once, the game's as outlines: their places go into the Edit Mode
-- layout with "Done", which then loads the interface anew.
local _, ns = ...
local HG, U, S, L = ns.HG, ns.Setup, ns.HG.S, ns.Setup.L
local E = {}
U.Editor = E
local GRID, FINE = 8, 1
local NEAR, FINGER, KNOB, FOOT = 6, 36, 40, 48 -- how near a line pulls, the least touch zone, the tag's buttons, the two buttons below
local THIN = { .92, .9, .84 }
local ui, items, at, was, fine, asks

local function screen() return UIParent:GetWidth(), UIParent:GetHeight() end
local function placeOf(it) if it.game then return U.Layout.PlaceOf(it.key) end return HG.PlaceOf(it.key) end
local function boxOf(it)
    if it.guest then
        -- another addon's plate says itself where it is; one that went away keeps its last box
        local x, y, w, h, scale = HG.GuestBox(it.key)
        if x then it.box = { x, y, w, h, scale } end
        return unpack(it.box)
    end
    local sw, sh = screen()
    local point, ox, oy, scale = placeOf(it)
    local w, h = it.w * scale, it.h * scale
    local x, y = U.ToBox(point, ox, oy, w, h, sw, sh)
    return x, y, w, h, scale
end

-- The box goes to x, y (from the top left) and stays on the screen; the nearest anchor is found anew
local function put(it, x, y, scale)
    local sw, sh = screen()
    local w, h = it.w * scale, it.h * scale
    if it.guest then local _, _, gw, gh, now = boxOf(it) w, h = gw * scale / now, gh * scale / now end
    x = HG.Clamp(x, 0, math.max(0, sw - w))
    y = HG.Clamp(y, 0, math.max(0, sh - h))
    E.touched = true
    if it.guest then return HG.GuestMove(it.key, x, y, scale) end
    local point, ox, oy = HG.Anchor(x, y, w, h, sw, sh)
    if it.game then U.Layout.Move(it.key, point, ox, oy, scale) E.game = true else HG.Move(it.key, point, ox, oy, scale) end
end

function E.List()
    local out = {}
    for _, p in ipairs(U.Layout.Ours()) do
        out[#out + 1] = { key = p.key, title = p.title or p.key, w = p.w, h = p.h }
    end
    for _, g in ipairs(U.Layout.Rows()) do
        out[#out + 1] = { key = g.key, title = L["G_" .. g.key], w = g.w, h = g.h, game = true, fixed = not U.Layout.Sizable(g) }
    end
    for _, g in ipairs(HG.Guests()) do
        local x, y, w, h, scale, moved = HG.GuestBox(g.key)
        if x and scale > 0 then
            out[#out + 1] = { key = g.key, title = HG.Str(g.title) or g.key, w = w / scale, h = h / scale, guest = HG.Str(g.addon) or "",
                box = { x, y, w, h, scale }, was = { x, y, scale, moved } }
        end
    end
    -- the smaller a frame, the higher its touch zone lies: a big one never hides a small one from the finger
    local size = {}
    for i, it in ipairs(out) do it.sx, it.sy = boxOf(it) size[i] = it end
    table.sort(size, function(a, b) if a.w * a.h ~= b.w * b.h then return a.w * a.h > b.w * b.h end return a.key < b.key end)
    for i, it in ipairs(size) do it.rank = i end
    -- from the top down, so L1 and R1 walk the screen in order
    table.sort(out, function(a, b) if a.sy ~= b.sy then return a.sy < b.sy end if a.sx ~= b.sx then return a.sx < b.sx end return a.key < b.key end)
    return out
end

---------------------------------------------------------------------------
-- Lines that pull: the middle of the screen, and the edges and middles of the other frames.
-- lo: where the frame begins, long: its length. Returns where it goes, and the line it met.
local function pull(lo, long, axis)
    local best, line = NEAR + .01, nil
    local function try(mark, extra)
        for _, part in ipairs({ 0, .5, 1 }) do
            local d = mark - (lo + long * part)
            -- the middle of the screen counts only for the middle of the frame, and wins over a neighbour
            if (not extra or part == .5) and math.abs(d) + (extra and -.5 or 0) < math.abs(best) then best, line = d, mark end
        end
    end
    local sw, sh = screen()
    try((axis == "x" and sw or sh) / 2, true)
    for i, it in ipairs(items) do
        if i ~= at then
            local x, y, w, h = boxOf(it)
            local a, l = axis == "x" and x or y, axis == "x" and w or h
            try(a) try(a + l / 2) try(a + l)
        end
    end
    if line then return lo + best, line end
    return lo
end
local function guides(x, y)
    ui.upright:SetShown(x ~= nil)
    ui.flat:SetShown(y ~= nil)
    if x then ui.upright:ClearAllPoints() ui.upright:SetPoint("TOPLEFT", x - .5, 0) end
    if y then ui.flat:ClearAllPoints() ui.flat:SetPoint("TOPLEFT", 0, .5 - y) end
end

local function ask(on)
    asks = on and true or false
    ui.done:Lit(asks) ui.cancel:Lit(asks)
end

local function outline(i)
    local o = ui.outlines[i]
    if o then return o end
    o = CreateFrame("Button", nil, ui)
    o.fill = o:CreateTexture(nil, "BACKGROUND")
    o.fill:SetAllPoints()
    o.edges = {}
    for n, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local t = o:CreateTexture(nil, "BORDER")
        t:SetPoint(side[1]) t:SetPoint(side[2])
        o.edges[n] = t
    end
    -- a finger or the mouse: a touch picks, a drag moves
    o:SetScript("OnMouseDown", function(self)
        if self.at ~= at then at = self.at fine = false end
        ask(false)
        local x, y = GetCursorPosition()
        local s = UIParent:GetEffectiveScale()
        x, y = HG.Num(x), HG.Num(y)
        if x and y then
            local bx, by, _, _, scale = boxOf(items[at])
            self.drag = { x = x / s, y = y / s, bx = bx, by = by, scale = scale }
        end
        E.Draw()
    end)
    local function stop(self) if self.drag then self.drag = nil guides() end end
    o:SetScript("OnMouseUp", stop)
    o:SetScript("OnHide", stop)
    o:SetScript("OnUpdate", function(self)
        local d = self.drag
        if not d then return end
        local x, y = GetCursorPosition()
        local s = UIParent:GetEffectiveScale()
        x, y = HG.Num(x), HG.Num(y)
        if not (x and y) then return end
        local dx, dy = x / s - d.x, d.y - y / s
        if not d.moved and math.abs(dx) + math.abs(dy) < 6 then return end
        local nx, ny = math.floor(d.bx + dx + .5), math.floor(d.by + dy + .5)
        if nx == d.nx and ny == d.ny then return end
        d.moved, d.nx, d.ny = true, nx, ny
        local it = items[self.at]
        local _, _, w, h = boxOf(it)
        local px, lx = pull(nx, w, "x")
        local py, ly = pull(ny, h, "y")
        guides(lx, ly)
        put(it, px, py, d.scale)
        E.Draw()
    end)
    ui.outlines[i] = o
    return o
end

-- The name and the three buttons at the picked frame: over it, under it at the top of the screen, never past an edge
local function tag(it)
    local x, y, _, h, scale = boxOf(it)
    local sw, sh = screen()
    local t = ui.tag
    t.text:SetText(it.title .. "  " .. math.floor(scale * 100 + .5) .. "%" .. (fine and "  " .. L.FINE or ""))
    local name = (HG.Num(t.text:GetStringWidth()) or 100) + 20
    t.name:SetSize(name, KNOB)
    t.small:SetShown(not it.fixed) t.big:SetShown(not it.fixed)
    t.back:ClearAllPoints()
    t.back:SetPoint("LEFT", t.name, "RIGHT", it.fixed and 4 or 4 + 2 * (KNOB + 4), 0)
    local wide = name + (it.fixed and 1 or 3) * (KNOB + 4)
    t:SetSize(wide, KNOB)
    local ty = y >= KNOB + 8 and y - KNOB - 4 or y + h + 4
    local tx = HG.Clamp(x, 4, math.max(4, sw - wide - 4))
    if ty + KNOB > sh - FOOT - 16 then ty = sh - FOOT - 20 - KNOB end -- clear of Cancel and Done
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", ui, "TOPLEFT", tx, -ty)
end

function E.Draw()
    if not ui or not ui:IsShown() then return end
    for i = 1, math.max(#items, #ui.outlines) do
        local it, o = items[i], outline(i)
        o:SetShown(it ~= nil)
        if it then
            local x, y, w, h = boxOf(it)
            local on = i == at
            local c = on and S.GOLD or THIN
            o.at = i
            o:ClearAllPoints()
            o:SetPoint("TOPLEFT", ui, "TOPLEFT", x, -y)
            o:SetSize(w, h)
            local rx, ry = math.max(0, (FINGER - w) / 2), math.max(0, (FINGER - h) / 2)
            o:SetHitRectInsets(-rx, -rx, -ry, -ry)
            o:SetFrameLevel(ui:GetFrameLevel() + 2 + it.rank)
            o.fill:SetColorTexture(c[1], c[2], c[3], on and .25 or .05)
            for n, t in ipairs(o.edges) do
                t:SetColorTexture(c[1], c[2], c[3], on and 1 or .6)
                if n <= 2 then t:SetHeight(on and 3 or 1) else t:SetWidth(on and 3 or 1) end
            end
        end
    end
    local it = items[at]
    ui.tag:SetShown(it ~= nil)
    ui.done.label:SetText(E.game and L.DONE_LOAD or L.DONE)
    ui.done:Fit(40, 150)
    ui.cancel:Fit(40, 150)
    ui.info:SetText(asks and L.ED_ASK:format("|cffedbd5c" .. U.KeyName("a") .. "|r", "|cffedbd5c" .. U.KeyName("b") .. "|r")
        or L.ED_KEYS:format("|cffedbd5c" .. U.KeyName("lb") .. " " .. U.KeyName("rb") .. "|r", "|cffedbd5c" .. L.DPAD .. "|r",
            "|cffedbd5c" .. U.KeyName("x") .. " " .. U.KeyName("y") .. "|r", "|cffedbd5c" .. U.KeyName("a") .. "|r"))
    ui.line:SetSize((HG.Num(ui.info:GetStringWidth()) or 300) + 28, 32)
    if not it then return end
    tag(it)
    -- the line of keys stands away from what is being moved
    local _, y, _, h = boxOf(it)
    local low = y + h / 2 > select(2, screen()) / 2
    ui.line:ClearAllPoints()
    ui.line:SetPoint(low and "TOP" or "BOTTOM", 0, low and -124 or FOOT + 24)
end

local function size(dir)
    local it = items[at]
    if not it or it.fixed then return end
    if it.guest then
        local x, y, _, _, scale = boxOf(it)
        return put(it, x, y, math.floor((scale + dir * .05) * 20 + .5) / 20)
    end
    local point, x, y, scale = placeOf(it)
    -- the anchor point stays where it is
    if it.game then
        local step = 0
        for _, g in ipairs(U.Layout.GAME) do if g.key == it.key then step = g.size[4] / 100 end end
        U.Layout.Move(it.key, point, x, y, U.Layout.Snap(it.key, scale + dir * step))
        E.game = true
    else
        HG.Move(it.key, point, x, y, HG.Clamp(math.floor((scale + dir * .05) * 20 + .5) / 20, .5, 2))
    end
    local bx, by, _, _, now = boxOf(it)
    put(it, bx, by, now) -- a frame that grew over the edge comes back
end
function E.Size(dir) ask(false) size(dir) E.Draw() end
function E.ResetOne()
    local it = items[at]
    if not it then return end
    ask(false)
    E.touched = true
    if it.game then U.Layout.Reset(it.key) E.game = true elseif it.guest then HG.GuestReset(it.key) else HG.ResetPlace(it.key) end
    E.Draw()
end

function E.Press(k, again)
    local it = items[at]
    guides()
    if asks and (k == "a" or k == "b") then
        if not again then E.Close(k == "a") end
        return
    end
    ask(false)
    if k == "b" then
        if not E.touched then return E.Close(false) end
        ask(true)
    elseif not it then return
    elseif k == "lb" then at = (at - 2) % #items + 1
    elseif k == "rb" then at = at % #items + 1
    elseif k == "a" then fine = not fine
    elseif k == "x" then size(-1)
    elseif k == "y" then size(1)
    else
        local x, y, w, h, scale = boxOf(it)
        local d = fine and FINE or GRID
        local lx, ly
        x, y = x + (k == "right" and d or k == "left" and -d or 0), y + (k == "down" and d or k == "up" and -d or 0)
        if not fine then
            if k == "left" or k == "right" then x, lx = pull(x, w, "x") else y, ly = pull(y, h, "y") end
        end
        put(it, x, y, scale)
        guides(lx, ly)
    end
    E.Draw()
end

local function build()
    ui = CreateFrame("Frame", nil, UIParent)
    ui:Hide()
    ui:SetAllPoints(UIParent)
    ui:SetFrameStrata("FULLSCREEN_DIALOG")
    ui:EnableMouse(true)
    ui.outlines = {}
    local dim = ui:CreateTexture(nil, "BACKGROUND")
    dim:SetAllPoints()
    dim:SetColorTexture(0, 0, 0, .3)
    local mid = ui:CreateTexture(nil, "BACKGROUND", nil, 1)
    mid:SetPoint("TOP") mid:SetPoint("BOTTOM")
    mid:SetWidth(1)
    mid:SetColorTexture(S.GOLD[1], S.GOLD[2], S.GOLD[3], .4)
    -- the line a frame stands on while it moves
    local over = CreateFrame("Frame", nil, ui)
    over:SetAllPoints()
    over:SetFrameLevel(ui:GetFrameLevel() + 80)
    ui.upright, ui.flat = over:CreateTexture(nil, "OVERLAY"), over:CreateTexture(nil, "OVERLAY")
    for _, t in ipairs({ ui.upright, ui.flat }) do t:SetColorTexture(S.GOLD[1], S.GOLD[2], S.GOLD[3], .9) t:Hide() end
    local function long() local sw, sh = screen() ui.upright:SetSize(1, sh) ui.flat:SetSize(sw, 1) end
    long()
    ui.Long = long

    local t = CreateFrame("Frame", nil, ui)
    ui.tag = t
    t:SetFrameLevel(ui:GetFrameLevel() + 90)
    t.name = CreateFrame("Frame", nil, t)
    t.name:SetPoint("LEFT")
    local back = t.name:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(unpack(S.GOLD))
    t.text = S.Text(t.name, 14, { .1, .07, .03 }, true)
    t.text:SetShadowColor(0, 0, 0, 0)
    t.text:SetPoint("CENTER")
    t.small = U.Button(t, "-", KNOB, KNOB, function() E.Size(-1) end)
    t.small:SetPoint("LEFT", t.name, "RIGHT", 4, 0)
    t.big = U.Button(t, "+", KNOB, KNOB, function() E.Size(1) end)
    t.big:SetPoint("LEFT", t.small, "RIGHT", 4, 0)
    for _, b in ipairs({ t.small, t.big }) do S.Font(b.label, 20, true) end
    t.back = U.Button(t, "", KNOB, KNOB, function() E.ResetOne() end)
    t.back.icon = t.back:CreateTexture(nil, "ARTWORK")
    t.back.icon:SetPoint("CENTER")
    t.back.icon:SetSize(20, 20)
    t.back.icon:SetTexture("Interface\\Buttons\\UI-RefreshButton")

    ui.line = CreateFrame("Frame", nil, ui)
    ui.line:SetFrameLevel(ui:GetFrameLevel() + 85)
    S.Flat(ui.line, .55)
    ui.info = S.Text(ui.line, 14)
    ui.info:SetPoint("CENTER")

    -- under the thumbs, clear of the column of touch buttons
    ui.cancel = U.Button(ui, L.CANCEL, 150, FOOT, function() E.Close(false) end)
    ui.cancel:SetPoint("BOTTOMLEFT", 88, 12)
    ui.done = U.Button(ui, L.DONE, 150, FOOT, function() E.Close(true) end)
    ui.done:SetPoint("BOTTOMRIGHT", -16, 12)
    for _, b in ipairs({ ui.cancel, ui.done }) do b:SetFrameLevel(ui:GetFrameLevel() + 88) S.Font(b.label, 17, true) end
    ui.done.label:SetTextColor(unpack(S.GOLD))
    U.AddWindow(ui)
    U.TakePad(ui, E.Press, true)
    -- closed from outside (a fight): the places stay, the game's frames wait for the layout
    ui:HookScript("OnHide", function() if was then E.Keep() end end)
end

function E.Open()
    if HG.InCombat() then HG.Say(L.ERR_fight) return false end
    if not ui then build() end
    U.Only(ui)
    -- the own places are what is moved here: hidden ones come back first
    local plain = not HG.Custom()
    if plain then HG.SetLayout(nil, true) end
    was = { shape = HG.Shape(), plain = plain, places = U.Copy(HG.db.places[HG.Shape()]), game = U.Copy(U.DB().game[HG.Shape()]) }
    items, at, fine, E.game, E.touched = E.List(), 1, false, false, false
    ui.Long()
    ask(false)
    guides()
    ui:Show()
    E.Draw()
    return true
end
-- What was moved stays
function E.Keep()
    was = nil
    if E.game then U.DB().dirty, E.game = true, false end
end
-- save: the game's frames need the layout and a reload, ours stand already. Else everything goes back.
function E.Close(save)
    if not was then return end
    local old, game = was, E.game
    was = nil
    if save and E.touched then
        E.game = false
        if game then U.DB().dirty = true end
        ui:Hide()
        if game then U.ApplyLayout() end
        return
    end
    HG.db.places[old.shape], U.DB().game[old.shape] = old.places, old.game
    E.game = false
    HG.LayAll()
    for _, it in ipairs(items) do
        if it.guest then
            local x, y, s, moved = unpack(it.was, 1, 4)
            local nx, ny, _, _, scale, nmoved = HG.GuestBox(it.key)
            if nx and (nx ~= x or ny ~= y or scale ~= s or nmoved ~= moved) then
                if moved then HG.GuestMove(it.key, x, y, s) else HG.GuestReset(it.key) end
            end
        end
    end
    if old.plain then HG.SetLayout(nil, false) end
    ui:Hide()
end
-- a screen of another shape has its own places
HG.On("DISPLAY_SIZE_CHANGED", function()
    if was and was.shape ~= HG.Shape() then ui:Hide() end
end)
-- for the tests
function E.Peek() return ui, items, at, asks end
