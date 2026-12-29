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

-- A flat button for touch and mouse
function U.Button(parent, text, w, h, click)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, math.max(28, h or 32))
    b.box = S.Box(b, .95)
    b.lit = b:CreateTexture(nil, "BACKGROUND", nil, 1)
    b.lit:SetAllPoints()
    b.lit:SetColorTexture(S.GOLD[1], S.GOLD[2], S.GOLD[3], .22)
    b.lit:Hide()
    b.label = S.Text(b, 13)
    b.label:SetPoint("CENTER")
    b.label:SetText(text)
    b:SetScript("OnClick", function() HG.Safe(click, b) end)
    function b:Lit(on) self.lit:SetShown(on) self.box.Edge(on and S.GOLD or S.EDGE) end
    return b
end

---------------------------------------------------------------------------
-- Rows: { text, desc, value = fn -> text, color, run = fn, step = fn(dir), extra = fn }, or { head = text }.
-- run: A or a tap. step: left and right. extra: X. Shows `n` rows, the rest by the D-pad or the wheel.
local ROW = 42
function U.Rows(parent, w, n)
    local list = CreateFrame("Frame", nil, parent)
    list:SetSize(w, n * ROW)
    list.items, list.at, list.top, list.rows = {}, 1, 0, {}
    local function usable(i) local it = list.items[i] return it and (it.run or it.step or it.extra) and true or false end
    local function act(fn, ...) if fn then HG.Safe(fn, ...) list:Draw() end end
    for i = 1, n do
        local r = CreateFrame("Button", nil, list)
        r:SetSize(w, ROW - 2)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
        r.lit = r:CreateTexture(nil, "BACKGROUND")
        r.lit:SetAllPoints()
        r.lit:SetColorTexture(S.GOLD[1], S.GOLD[2], S.GOLD[3], .16)
        r.mark = r:CreateTexture(nil, "ARTWORK")
        r.mark:SetPoint("TOPLEFT") r.mark:SetPoint("BOTTOMLEFT")
        r.mark:SetWidth(3)
        r.mark:SetColorTexture(unpack(S.GOLD))
        r.text = S.Text(r, 14)
        r.text:SetJustifyH("LEFT")
        r.text:SetWordWrap(false)
        r.desc = S.Text(r, 11, S.MUTED)
        r.desc:SetPoint("BOTTOMLEFT", 12, 4)
        r.desc:SetPoint("RIGHT", -10, 0)
        r.desc:SetJustifyH("LEFT")
        r.desc:SetWordWrap(false)
        r.value = S.Text(r, 14, S.GOLD, true)
        r.value:SetJustifyH("RIGHT")
        r:SetScript("OnClick", function()
            local at = list.top + i
            if not usable(at) then return end
            list.at = at
            local it = list.items[at]
            act(it.run or it.step or it.extra, 1)
        end)
        list.rows[i] = r
    end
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
                r.lit:SetShown(on) r.mark:SetShown(on)
                r.text:ClearAllPoints()
                r.text:SetPoint(it.desc and "TOPLEFT" or "LEFT", 12, it.desc and -4 or 0)
                r.text:SetPoint("RIGHT", -170, 0)
                r.text:SetText(it.head or it.text)
                r.text:SetTextColor(unpack(it.head and S.GOLD or it.color or S.TEXT))
                r.desc:SetText(it.desc or "")
                r.value:ClearAllPoints()
                r.value:SetPoint(it.desc and "TOPRIGHT" or "RIGHT", -10, it.desc and -4 or 0)
                r.value:SetText(value or "")
                r.value:SetTextColor(unpack(color or S.GOLD))
            end
        end
        self.more:SetShown(count > n)
        self.more.label:SetText(self.top + n < count and L.MORE:format(count - self.top - n) or L.FIRST)
        if self.drawn then self.drawn(self.items[self.at]) end
    end
    -- by touch: how many rows are below, a tap shows them, after the last one the first again
    list.more = U.Button(list, "", 190, 28, function()
        list.top = list.top + n >= #list.items and 0 or list.top + n
        list:Draw()
    end)
    list.more:SetPoint("TOPRIGHT", list, "BOTTOMRIGHT", 0, -2)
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

-- A window with a title, a cross and a line of hints: { { "a", text }, ... }, each one a button for touch too
function U.Window(w, h, title, press)
    local f = CreateFrame("Frame", nil, UIParent)
    f:Hide()
    f:SetSize(w, h)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(true)
    S.Box(f, .97)
    f.title = S.Text(f, 18, S.GOLD, true)
    f.title:SetPoint("TOPLEFT", 16, -13)
    f.title:SetJustifyH("LEFT")
    f.title:SetText(title)
    f.close = U.Button(f, "X", 32, 32, function() press("b") end)
    f.close:SetPoint("TOPRIGHT", -8, -8)
    f.hints = {}
    function f:Hints(list)
        local x = 14
        for i = 1, math.max(#list, #self.hints) do
            local b, it = self.hints[i], list[i]
            if it and not b then
                b = U.Button(self, "", 100, 30, function(me) press(me.key) end)
                self.hints[i] = b
            end
            b:SetShown(it ~= nil)
            if it then
                b.key = it[1]
                b.label:SetText("|cffedbd5c" .. U.KeyName(it[1]) .. "|r  " .. it[2])
                b:SetWidth(math.max(60, (HG.Num(b.label:GetStringWidth()) or 80) + 24))
                b:ClearAllPoints()
                b:SetPoint("BOTTOMLEFT", x, 10)
                x = x + b:GetWidth() + 8
            end
        end
    end
    f:SetScript("OnShow", function(self) U.Only(self) end)
    U.AddWindow(f)
    U.TakePad(f, press)
    return f
end
