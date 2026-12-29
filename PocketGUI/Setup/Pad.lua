-- The pad in our windows (the way of Pocket Neats), and the list of rows every window is made of.
local _, ns = ...
local HG, U, S, L = ns.HG, ns.Setup, ns.HG.S, ns.Setup.L
local PAD = { a = "PAD1", b = "PAD2", x = "PAD3", y = "PAD4", lb = "PADLSHOULDER", rb = "PADRSHOULDER",
    up = "PADDUP", down = "PADDDOWN", left = "PADDLEFT", right = "PADDRIGHT" }
local NAME = { a = "A", b = "B", x = "X", y = "Y", lb = "L1", rb = "R1" }
local KEY, REPEAT = {}, { up = true, down = true, left = true, right = true }
for k, v in pairs(PAD) do KEY[v] = k end

function U.KeyName(k)
    local t = GetBindingText and HG.Str(GetBindingText(PAD[k], "KEY_ABBR"))
    return t and t ~= "" and t ~= PAD[k] and t or NAME[k]
end

-- The frame takes the pad while it shows; press(k, again) gets the key's short name. Other buttons go on to the
-- game, unless `all`.
function U.TakePad(f, press, all)
    local held, wait
    f:EnableGamePadButton(true)
    f:SetScript("OnGamePadButtonDown", function(self, button)
        local k = KEY[button]
        if not HG.InCombat() then self:SetPropagateKeyboardInput(not k and not all) end
        if not k then return end
        held, wait = REPEAT[k] and k or nil, .4
        HG.Safe(press, k, false)
    end)
    f:SetScript("OnGamePadButtonUp", function(_, button) if KEY[button] == held then held = nil end end)
    f:HookScript("OnHide", function() held = nil end)
    f:SetScript("OnUpdate", function(_, dt)
        if not held then return end
        wait = wait - dt
        if wait <= 0 then wait = .07 HG.Safe(press, held, true) end
    end)
end

-- A flat button for touch and mouse. bare: only its words, no ground
function U.Button(parent, text, w, h, click, bare)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, math.max(28, h or 32))
    if not bare then b.box = S.Flat(b, .75) end
    b.lit = b:CreateTexture(nil, "BACKGROUND", nil, 1)
    b.lit:SetAllPoints()
    b.lit:SetColorTexture(S.GOLD[1], S.GOLD[2], S.GOLD[3], .22)
    b.lit:Hide()
    b.label = S.Text(b, 14)
    b.label:SetPoint("CENTER")
    b.label:SetText(text)
    b:SetScript("OnClick", function() HG.Safe(click, b) end)
    function b:Lit(on) self.lit:SetShown(on) if self.box then self.box.Edge(on and S.GOLD or S.EDGE) end end
    function b:Fit(room, least) self:SetWidth(math.max(least or 60, (HG.Num(self.label:GetStringWidth()) or 80) + (room or 24))) end
    return b
end

---------------------------------------------------------------------------
-- Rows: { text, desc, value = fn -> text, color, run = fn, step = fn(dir), extra = fn, go, more }, or { head = text }.
-- run: A or a tap. step: left and right. extra: X. go: the row opens a page (an arrow says so). more: extra has a
-- button of its own at the right end for a finger. desc shows under the list for the chosen row only.
local ROW, MORE = 52, 48
function U.Rows(parent, w, n)
    local list = CreateFrame("Frame", nil, parent)
    list:SetSize(w, n * ROW)
    list.items, list.at, list.top, list.rows = {}, 1, 0, {}
    local function usable(i) local it = list.items[i] return it and (it.run or it.step or it.extra) and true or false end
    local function act(fn, ...) if fn then HG.Safe(fn, ...) list:Draw() end end
    for i = 1, n do
        local r = CreateFrame("Button", nil, list)
        r:SetSize(w, ROW)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
        r.lit = r:CreateTexture(nil, "BACKGROUND")
        r.lit:SetAllPoints()
        r.lit:SetColorTexture(S.GOLD[1], S.GOLD[2], S.GOLD[3], .16)
        r.line = r:CreateTexture(nil, "BORDER")
        r.line:SetPoint("BOTTOMLEFT") r.line:SetPoint("BOTTOMRIGHT")
        r.line:SetHeight(1)
        r.line:SetColorTexture(1, 1, 1, .12)
        r.mark = r:CreateTexture(nil, "ARTWORK")
        r.mark:SetPoint("TOPLEFT") r.mark:SetPoint("BOTTOMLEFT")
        r.mark:SetWidth(3)
        r.mark:SetColorTexture(unpack(S.GOLD))
        r.value = S.Text(r, 15, S.GOLD, true)
        r.value:SetJustifyH("RIGHT")
        r.value:SetWordWrap(false)
        r.text = S.Text(r, 16)
        r.text:SetJustifyH("LEFT")
        r.text:SetWordWrap(false)
        r:SetScript("OnClick", function()
            local at = list.top + i
            if not usable(at) then return end
            list.at = at
            local it = list.items[at]
            act(it.run or it.step or it.extra, 1)
        end)
        r.more = U.Button(r, ">", MORE, ROW - 4, function()
            local it = list.items[list.top + i]
            if not it or not it.extra then return end
            list.at = list.top + i
            act(it.extra)
        end, true)
        r.more:SetPoint("RIGHT", 0, 0)
        list.rows[i] = r
    end
    list.desc = S.Text(list, 13, S.MUTED)
    list.desc:SetJustifyH("LEFT")
    function list:Draw()
        local count = #self.items
        self.top = math.max(0, math.min(self.top, count - n))
        for i, r in ipairs(self.rows) do
            local it = self.items[self.top + i]
            r:SetShown(it ~= nil)
            if it then
                local on = self.top + i == self.at and usable(self.at)
                local value, color = nil, nil
                if it.value then value, color = it.value() end
                if it.step then value = "<   " .. (value or "") .. "   >" elseif it.go then value = (value and value .. "   " or "") .. ">" end
                r.lit:SetShown(on) r.mark:SetShown(on)
                r.more:SetShown(it.more and it.extra ~= nil or false)
                r.value:ClearAllPoints()
                r.value:SetPoint("RIGHT", it.more and it.extra and -MORE or -12, 0)
                r.value:SetText(value or "")
                r.value:SetTextColor(unpack(color or it.go and S.MUTED or S.GOLD))
                r.text:ClearAllPoints()
                r.text:SetPoint(it.head and "BOTTOMLEFT" or "LEFT", 14, it.head and 8 or 0)
                r.text:SetPoint("RIGHT", r.value, "LEFT", -10, 0)
                r.text:SetText(it.head or it.text)
                r.text:SetTextColor(unpack(it.head and S.GOLD or it.color or S.TEXT))
            end
        end
        local foot = -math.min(n, count) * ROW - 8
        self.more:SetShown(count > n)
        self.more.label:SetText(self.top + n < count and L.MORE:format(count - self.top - n) or L.FIRST)
        local it = self.items[self.at]
        self.desc:ClearAllPoints()
        self.desc:SetPoint("TOPLEFT", 14, foot)
        self.desc:SetWidth(w - 28 - (count > n and 190 or 0))
        self.desc:SetText(it and it.desc or "")
        if self.drawn then self.drawn(it) end
    end
    -- by touch: how many rows are below, a tap shows them, after the last one the first again
    list.more = U.Button(list, "", 180, 36, function()
        list.top = list.top + n >= #list.items and 0 or list.top + n
        list:Draw()
    end)
    list.more:SetPoint("TOPRIGHT", list, "BOTTOMRIGHT", 0, -6)
    local function show(i) if i <= list.top then list.top = i - 1 elseif i > list.top + n then list.top = i - n end end
    function list:Go(dir)
        local i = self.at + dir
        while self.items[i] and not usable(i) do i = i + dir end
        if usable(i) then self.at = i show(i) if i == 2 and not usable(1) then self.top = 0 end end
        self:Draw()
    end
    function list:Set(items, keep)
        self.items = items
        if not keep or not usable(self.at) then self.at, self.top = 0, 0 self:Go(1) else self:Draw() end
    end
    -- true when the key was for the list
    function list:Press(k)
        local it = self.items[self.at] or {}
        if k == "up" then self:Go(-1) elseif k == "down" then self:Go(1)
        elseif k == "left" and it.step then act(it.step, -1)
        elseif k == "right" and it.step then act(it.step, 1)
        elseif k == "a" and (it.run or it.step) then act(it.run or it.step, 1)
        elseif k == "x" and it.extra then act(it.extra)
        else return false end
        return true
    end
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(self, dir) self.top = self.top - dir self:Draw() end)
    return list
end

-- A page over the darkened game: a column in the middle with a small title, a cross and a line of hints at its foot,
-- { { "a", text }, ... }, each one a button for touch too
function U.Window(w, h, title, press)
    local f = CreateFrame("Frame", nil, UIParent)
    f:Hide()
    f:SetAllPoints(UIParent)
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(true)
    f.dim = f:CreateTexture(nil, "BACKGROUND")
    f.dim:SetAllPoints()
    f.dim:SetColorTexture(.02, .02, .02, .78)
    local c = CreateFrame("Frame", nil, f)
    f.column = c
    c:SetSize(w, h)
    c:SetPoint("CENTER")
    f.title = S.Text(c, 18, S.GOLD, true)
    f.title:SetPoint("TOPLEFT", 14, -12)
    f.title:SetJustifyH("LEFT")
    f.title:SetWordWrap(false)
    f.title:SetText(title)
    f.close = U.Button(c, "X", 44, 40, function() press("b") end, true)
    f.close:SetPoint("TOPRIGHT", 0, -2)
    f.hints = {}
    function f:Hints(list)
        local all = 0
        for i = 1, math.max(#list, #self.hints) do
            local b, it = self.hints[i], list[i]
            if it and not b then
                b = U.Button(c, "", 100, 40, function(me) press(me.key) end, true)
                self.hints[i] = b
            end
            b:SetShown(it ~= nil)
            if it then
                b.key = it[1]
                b.label:SetText("|cffedbd5c" .. U.KeyName(it[1]) .. "|r  " .. it[2])
                b:Fit(28)
                all = all + b:GetWidth()
            end
        end
        local x = (w - all) / 2
        for i = 1, #list do
            local b = self.hints[i]
            b:ClearAllPoints()
            b:SetPoint("BOTTOMLEFT", x, 4)
            x = x + b:GetWidth()
        end
    end
    f:SetScript("OnShow", function(self) U.Only(self) end)
    U.AddWindow(f)
    U.TakePad(f, press)
    return f
end
