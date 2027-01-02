local _, ns = ...
local L = ns.L
-- The one window: tabs, a list, the buttons of the pad along the bottom. It listens to the
-- pad itself and only while it shows, so the game's own gamepad windows are never touched.

local W, H, ROW, ROWS = 860, 612, 44, 9
local win, tabs, tab, index, top = nil, nil, 1, 1, 0
local GOLD = { .93, .74, .36 }

local function box(parent, r, g, b, a)
    local t = parent:CreateTexture(nil, "BACKGROUND")
    t:SetColorTexture(r, g, b, a or 1)
    return t
end
local function text(parent, font, justify)
    if font == "GameFontHighlight" and GameFontHighlightMedium then font = "GameFontHighlightMedium" end
    local f = parent:CreateFontString(nil, "OVERLAY", font)
    f:SetJustifyH(justify or "LEFT")
    f:SetWordWrap(false)
    return f
end
local PAD = { rt = "PADRTRIGGER", lt = "PADLTRIGGER", a = "PAD1", b = "PAD2", x = "PAD3", y = "PAD4", lb = "PADLSHOULDER", rb = "PADRSHOULDER" }
local PLAIN = { rt = "RT", lt = "LT", a = "A", b = "B", x = "X", y = "Y", lb = "LB", rb = "RB" }
-- The picture the game itself shows for a button of this pad.
local function key(k)
    local ok, s = pcall(GetBindingText or error, PAD[k], "KEY_ABBR")
    if not ok or type(s) ~= "string" or s == "" or s == PAD[k] then s = PLAIN[k] end
    return s
end

local function list() return tabs[tab].List() end
local function current(rows) return rows[index] end
local function press(what)
    if ns.Say.Writing(what) then return end
    local t = tabs[tab]
    if what == "b" then
        if t.Back and t.Back() then return end
        return ns.Close()
    end
    local fn, v = t[what:upper()], current(list())
    -- A new search or a new order starts at the top.
    win.chosen = (what ~= "y" or t == ns.Auto or t == ns.SlotTab or t == ns.Clean or t == ns.PadKeys) and not (what == "x" and t == ns.Upgrades) and v and v.name or nil
    if fn then fn(v) end
end
function ns.ChooseRow(name) if win then win.chosen, index = name, name and index or 1 end end
local function pickTab(i)
    tab, index, top, win.chosen = i, 1, 0, nil
    if tabs[tab].Shown then tabs[tab].Shown() end
    ns.Refresh()
end
local function move(by, dx)
    local rows = list()
    if #rows == 0 then return end
    local t = tabs[tab]
    index = t.Step and t.Step(index, dx or 0, dx and 0 or by) or math.max(1, math.min(#rows, index + by))
    win.chosen = rows[index].name
    ns.Refresh()
end

---- The pad --------------------------------------------------------------------------------------
local MOVE = { PADDUP = -1, PADDDOWN = 1 }
local PRESS = { PAD1 = "a", PAD2 = "b", PAD3 = "x", PAD4 = "y" }
-- Ours while the window shows; sticks and triggers stay the game's.
local OURS = { PADDUP = 1, PADDDOWN = 1, PADDLEFT = 1, PADDRIGHT = 1, PAD1 = 1, PAD2 = 1, PAD3 = 1, PAD4 = 1,
    PADLSHOULDER = 1, PADRSHOULDER = 1 }
local held, again
function ns.PadDown(button)
    if not PRESS[button] and ns.Say.Writing() then return end
    if MOVE[button] then
        held, again = MOVE[button], GetTime() + .4
        move(held)
    elseif PRESS[button] then press(PRESS[button])
    elseif (button == "PADDLEFT" or button == "PADDRIGHT") and tabs[tab].Step then move(0, button == "PADDLEFT" and -1 or 1)
    elseif (button == "PADDLEFT" or button == "PADDRIGHT") and tabs[tab].Side
        -- false: this tab has no use for it here, so it turns the tabs
        and tabs[tab].Side(button == "PADDLEFT" and -1 or 1, current(list())) ~= false then return
    elseif button == "PADLSHOULDER" or button == "PADDLEFT" then if tab > 1 then pickTab(tab - 1) end
    elseif button == "PADRSHOULDER" or button == "PADDRIGHT" then if tab < #tabs then pickTab(tab + 1) end
    end
end
local function propagate(on)
    if not InCombatLockdown() then win:SetPropagateKeyboardInput(on) end
end

---- Building ----------------------------------------------------------------------------------
local function hint(parent, what)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(44)
    b.back = box(b, .2, .17, .13)
    b.back:SetAllPoints()
    b.label = text(b, "GameFontHighlightLarge", "CENTER")
    b.label:SetPoint("CENTER")
    b:SetScript("OnClick", function() press(what) end)
    return b
end

local function row(parent, i)
    local r = CreateFrame("Button", nil, parent)
    r:SetHeight(ROW - 2)
    r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
    r:SetPoint("RIGHT")
    r.back = box(r, .15, .13, .11)
    r.back:SetAllPoints()
    r.bar = r:CreateTexture(nil, "ARTWORK")
    r.bar:SetColorTexture(unpack(GOLD))
    r.bar:SetPoint("TOPLEFT")
    r.bar:SetPoint("BOTTOMLEFT")
    r.bar:SetWidth(5)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(34, 34)
    r.icon:SetPoint("LEFT", 14, 0)
    r.icon:SetTexCoord(.07, .93, .07, .93)
    r.right = text(r, "GameFontHighlightLarge", "RIGHT")
    r.right:SetPoint("RIGHT", -14, 0)
    r.right:SetWidth(170)
    r.sub = text(r, "GameFontHighlight", "RIGHT")
    r.sub:SetPoint("RIGHT", r.right, "LEFT", -10, 0)
    r.sub:SetWidth(250)
    r.title = text(r, "GameFontNormalLarge")
    r.title:SetPoint("LEFT", 60, 0)
    r.title:SetPoint("RIGHT", r.sub, "LEFT", -10, 0)
    -- A touch chooses the row; a touch on the chosen one is the main button.
    r:SetScript("OnClick", function(self)
        if index == self.index then return press("a") end
        index, win.chosen = self.index, self.name
        ns.Refresh()
    end)
    return r
end

local function build()
    win = CreateFrame("Frame", "PocketHelperWindow", UIParent)
    ns.window = win
    win:Hide()
    win:SetSize(W, H)
    win:SetPoint("CENTER")
    win:SetFrameStrata("FULLSCREEN_DIALOG")
    win:EnableMouse(true)
    box(win, .45, .35, .2):SetAllPoints()
    local inner = win:CreateTexture(nil, "BORDER")
    inner:SetColorTexture(.09, .075, .06, 1)
    inner:SetPoint("TOPLEFT", 2, -2)
    inner:SetPoint("BOTTOMRIGHT", -2, 2)

    win.tabs = {}
    for i = 1, 6 do
        local b = CreateFrame("Button", nil, win)
        b:SetHeight(42)
        b.back = box(b, .2, .17, .13)
        b.back:SetAllPoints()
        b.label = text(b, "GameFontNormalLarge", "CENTER")
        b.label:SetPoint("CENTER")
        b:SetScript("OnClick", function() pickTab(i) end)
        win.tabs[i] = b
    end
    win.lb, win.rb = text(win, "GameFontHighlightLarge", "CENTER"), text(win, "GameFontHighlightLarge", "CENTER")
    win.lb:SetPoint("CENTER", win, "TOPLEFT", 38, -33)
    win.rb:SetPoint("CENTER", win, "TOPRIGHT", -38, -33)
    win.place = text(win, "GameFontHighlight", "RIGHT")
    win.place:SetPoint("BOTTOMRIGHT", -20, 74)

    win.list = CreateFrame("Frame", nil, win)
    win.list:SetPoint("TOPLEFT", 16, -64)
    win.list:SetPoint("TOPRIGHT", -16, -64)
    win.list:SetHeight(ROWS * ROW)
    win.rows = {}
    for i = 1, ROWS do win.rows[i] = row(win.list, i) end
    win.empty = text(win.list, "GameFontHighlightLarge", "CENTER")
    win.empty:SetWordWrap(true)
    win.empty:SetPoint("CENTER")
    win.empty:SetSpacing(6)

    win.detail = text(win, "GameFontHighlight")
    win.detail:SetWordWrap(true)
    win.detail:SetPoint("TOPLEFT", 20, -(66 + ROWS * ROW))
    win.detail:SetPoint("RIGHT", -20, 0)
    win.detail:SetHeight(44)
    win.detail:SetJustifyV("TOP")

    -- Two boxes side by side: what is worn, and what would take its place.
    win.sides = {}
    for i, head in ipairs({ L.NOW_WORN, L.NEW }) do
        local b = CreateFrame("Frame", nil, win)
        b:SetSize((W - 40) / 2, 138)
        b:SetPoint("TOPLEFT", 16 + (i - 1) * ((W - 40) / 2 + 8), -(68 + 7 * ROW))
        b.back = box(b, i == 1 and .13 or .17, i == 1 and .12 or .15, i == 1 and .11 or .09)
        b.back:SetAllPoints()
        b.head = text(b, "GameFontHighlight")
        b.head:SetPoint("TOPLEFT", 12, -7)
        b.head:SetPoint("RIGHT", -12, 0)
        b.title = head
        b.name = text(b, "GameFontHighlight")
        b.name:SetPoint("TOPLEFT", 12, -26)
        b.name:SetPoint("RIGHT", -12, 0)
        b.lines, b.diffs = {}, {}
        for n = 1, 5 do
            local l, d = text(b, "GameFontHighlight"), text(b, "GameFontHighlight")
            l:SetPoint("TOPLEFT", 12, -29 - n * 17)
            l:SetWidth(i == 2 and 236 or (W - 40) / 2 - 24)
            d:SetPoint("TOPLEFT", 256, -29 - n * 17)
            d:SetWidth(100)
            b.lines[n], b.diffs[n] = l, d
        end
        win.sides[i] = b
    end

    win.track = win:CreateTexture(nil, "ARTWORK")
    win.track:SetColorTexture(.2, .17, .13, 1)
    win.track:SetPoint("BOTTOMLEFT", 16, 64)
    win.track:SetPoint("BOTTOMRIGHT", -16, 64)
    win.track:SetHeight(4)
    win.fill = win:CreateTexture(nil, "OVERLAY")
    win.fill:SetColorTexture(unpack(GOLD))
    win.fill:SetPoint("TOPLEFT", win.track)
    win.fill:SetPoint("BOTTOMLEFT", win.track)
    win.status = text(win, "GameFontHighlight")
    win.status:SetPoint("BOTTOMLEFT", 20, 74)
    win.status:SetPoint("RIGHT", -110, 0)

    win.hints = {}
    for _, k in ipairs({ "a", "x", "y", "b" }) do win.hints[k] = hint(win, k) end

    win:SetScript("OnUpdate", function()
        if held and GetTime() >= again then
            again = GetTime() + .09
            move(held)
        end
    end)
    win:SetScript("OnShow", function() ns.Group.Chip() end)
    win:SetScript("OnHide", function() held = nil ns.Group.Chip() ns.PlaceTap() end)
    if win.EnableGamePadButton then
        win:EnableGamePadButton(true)
        win:SetScript("OnGamePadButtonDown", function(_, button)
            -- A over the secure button is that button's own press (a binding), not ours.
            if button == "PAD1" and ns.tapReady then return propagate(true) end
            propagate(not OURS[button])
            ns.PadDown(button)
        end)
        win:SetScript("OnGamePadButtonUp", function(_, button)
            if MOVE[button] then held = nil end
        end)
    end
end

local GRAY, GREEN, RED = "|cff9a9a9a", "|cff40d060", "|cffff6050"
local function kinds(items, slot)
    local out = {}
    for i, it in ipairs(items) do
        -- The second piece is always the other hand's.
        out[i] = ns.KindName(it, i == 1 and slot or it.loc == "INVTYPE_WEAPON" and slot == 17 and 16 or 17)
    end
    return table.concat(out, " + ")
end
local function names(items)
    local out = {}
    for i, it in ipairs(items) do
        local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[it.quality or 1] or { r = 1, g = 1, b = 1 }
        out[i] = ("|cff%02x%02x%02x%s|r"):format(c.r * 255, c.g * 255, c.b * 255, it.name)
    end
    return table.concat(out, " + ")
end
local function drawSides(c)
    for _, b in ipairs(win.sides) do b:SetShown(c and true or false) end
    if not c then return end
    local left, right = win.sides[1], win.sides[2]
    local was, new = kinds(c.old, c.oldSlot), kinds(c.new, c.newSlot)
    left.head:SetText(GRAY .. left.title .. (was ~= "" and ":|r " .. was or "|r"))
    right.head:SetText(GRAY .. right.title .. ":|r " .. new .. (c.new[2] and L.FROM_BAG or ""))
    left.name:SetText(#c.old > 0 and names(c.old) or GRAY .. L.EMPTY .. "|r")
    right.name:SetText(names(c.new))
    local rows = ns.Compare(c.old, c.new)
    -- More stats than lines: the smallest changes give way.
    while #rows > #left.lines do
        local least
        for i, r in ipairs(rows) do if not least or math.abs(r.diff) < math.abs(rows[least].diff) then least = i end end
        table.remove(rows, least)
    end
    for i = 1, #left.lines do
        local r = rows[i]
        left.lines[i]:SetText(r and #c.old > 0 and (r.none and GRAY .. "-|r" or r.left) or "")
        right.lines[i]:SetText(r and (r.lost and GRAY .. r.right .. "|r" or r.right) or "")
        right.diffs[i]:SetText(r and (r.diff > 0 and GREEN .. r.sign .. "|r" or r.diff < 0 and RED .. r.sign .. "|r" or GRAY .. "=|r") or "")
    end
end

---- The board of the buttons tab -------------------------------------------------------------------
local board
local function buildBoard()
    board = CreateFrame("Frame", nil, win)
    board:SetPoint("TOPLEFT", 16, -60)
    board:SetSize(W - 32, 424)
    board.cells = {}
    local pads = { R = key("rt"), L = key("lt"), B = key("lt") .. " + " .. key("rt") }
    for i, layer in ipairs(ns.PadKeys.LAYERS) do
        local right, low = (i - 1) % 2, i > 2 and 1 or 0
        local back = box(board, .13, .115, .095)
        back:SetPoint("TOPLEFT", right * 418, -low * 214)
        back:SetSize(410, 206)
        local head = text(board, "GameFontHighlight")
        head:SetPoint("TOPLEFT", right * 418 + 12, -low * 214 - 8)
        head:SetWidth(386)
        head:SetText((pads[layer] and pads[layer] .. "  " or "") .. ns.PadKeys.Head(layer))
    end
    -- without a trigger these four do what the game gave them
    for i, k in ipairs({ "x", "y", "b", "a" }) do
        local f = text(board, "GameFontHighlightLarge", "CENTER")
        local x, y = ns.PadKeys.Spot("N", 4 + i)
        f:SetPoint("CENTER", board, "TOPLEFT", x, -y)
        f:SetText(key(k))
        f:SetAlpha(.5)
    end
    local own = text(board, "GameFontHighlight", "CENTER")
    own:SetPoint("BOTTOM", board, "TOPLEFT", 290, -202)
    own:SetWidth(230)
    own:SetText(ns.L.K_GAMES)
    own:SetAlpha(.7)
    for i = 1, 28 do
        local b = CreateFrame("Button", nil, board)
        b:SetSize(44, 44)
        b.edge = box(b, .3, .25, .18)
        b.edge:SetAllPoints()
        b.back = b:CreateTexture(nil, "BORDER")
        b.back:SetColorTexture(.06, .05, .04, 1)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetTexCoord(.07, .93, .07, .93)
        b:SetScript("OnClick", function(self)
            index, win.chosen = self.index, self.name
            ns.Refresh()
        end)
        board.cells[i] = b
    end
end
local function drawBoard(t, rows)
    if t.Board and not board then buildBoard() end
    if not board then return end
    board:SetShown(t.Board and #rows > 0 or false)
    if not t.Board then return end
    for i, b in ipairs(board.cells) do
        local v = rows[i]
        b:SetShown(v and true or false)
        if v then
            local x, y = t.Spot(v.layer, v.button)
            local on, wide = i == index, i == index and 4 or 2
            b.index, b.name = i, v.name
            b:ClearAllPoints()
            b:SetPoint("CENTER", board, "TOPLEFT", x, -y)
            b.edge:SetColorTexture(on and 1 or .3, on and .85 or .25, on and .4 or .18, 1)
            for _, r in ipairs({ b.back, b.icon }) do
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", wide, -wide)
                r:SetPoint("BOTTOMRIGHT", -wide, wide)
            end
            b.icon:SetShown(v.icon and true or false)
            b.icon:SetTexture(v.icon)
            b.icon:SetAlpha(v.ghost and .35 or 1)
        end
    end
end

---- Drawing -----------------------------------------------------------------------------------
function ns.Refresh() ns.Later("draw", 0, ns.Draw) end
function ns.Draw()
    if not (win and win:IsShown()) then return end
    local t, rows = tabs[tab], list()
    -- A row the player chose stays chosen when the list changes under it; until then it is the first.
    if not win.chosen then index = 1 end
    for i, v in ipairs(rows) do if v.name == win.chosen then index = i break end end
    index = math.max(1, math.min(index, #rows))
    if win.chosen then win.chosen = rows[index] and rows[index].name end
    local fit = t.fit or ROWS
    if index <= top then top = index - 1 elseif index > top + fit then top = index - fit end
    top = math.max(0, math.min(top, #rows - fit))

    local tabW = (W - 132 - (#tabs - 1) * 8) / #tabs
    for i, b in ipairs(win.tabs) do
        b:SetShown(tabs[i] and true or false)
        if tabs[i] then
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", 66 + (i - 1) * (tabW + 8), -12)
            b:SetWidth(tabW)
            b.label:SetText(tabs[i].title)
        end
        if i == tab then b.back:SetColorTexture(.42, .31, .14, 1) else b.back:SetColorTexture(.2, .17, .13, 1) end
    end
    win.lb:SetText(key("lb"))
    win.rb:SetText(key("rb"))
    win.place:SetText(#rows > fit and L.OF:format(index, #rows) or "")
    for i, r in ipairs(win.rows) do
        local v = i <= fit and not t.Board and rows[top + i]
        r:SetShown(v and true or false)
        if v then
            r.index, r.name = top + i, v.name
            local on = r.index == index
            if on then r.back:SetColorTexture(.34, .26, .13, 1) else r.back:SetColorTexture(.15, .13, .11, 1) end
            r.bar:SetShown(on)
            r.icon:SetTexture(v.icon)
            r.title:SetPoint("LEFT", v.icon and 60 or 18, 0)
            local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[v.quality or 1]
            r.title:SetTextColor(c and c.r or 1, c and c.g or 1, c and c.b or 1)
            r.title:SetText(v.title .. (v.count and " x" .. v.count or ""))
            r.sub:SetText(v.text or "")
            r.right:SetText(v.right or "")
            r:SetAlpha(v.dim and .5 or 1)
        end
    end
    win.empty:SetShown(#rows == 0)
    win.empty:SetText(not (t.Progress and t.Progress()) and t.empty or "")
    local v = rows[index]
    drawSides(v and v.compare)
    drawBoard(t, rows)
    win.detail:SetText(v and v.detail or "")
    win.detail:SetPoint("TOPLEFT", 20, -(t.Board and 490 or 66 + ROWS * ROW)) -- under the board
    win.detail:SetHeight(t.Board and 22 or 44)
    win.status:SetText(t.Status() or "")

    local share = t.Progress and t.Progress()
    win.track:SetShown(share and true or false)
    win.fill:SetShown(share and share > 0 or false)
    if share then win.fill:SetWidth(math.max(1, (W - 32) * math.min(1, share))) end

    local h = t.Hints(v)
    h.b = h.b or L.CLOSE
    local shown = {}
    for _, k in ipairs({ "a", "x", "y", "b" }) do
        win.hints[k]:SetShown(h[k] and true or false)
        if h[k] then shown[#shown + 1] = k end
    end
    local wide = (W - 32 - (#shown - 1) * 8) / #shown
    for i, k in ipairs(shown) do
        local b = win.hints[k]
        b:ClearAllPoints()
        b:SetPoint("BOTTOMLEFT", 16 + (i - 1) * (wide + 8), 12)
        b:SetWidth(wide)
        b.label:SetText(key(k) .. "  " .. h[k])
        if k == "a" then b.back:SetColorTexture(.42, .31, .14, 1) end
    end
    ns.PlaceTap()
end

---- The secure button ------------------------------------------------------------------------------
-- Say and yell are the player's own to speak: a tap on this one, laid over the main button, runs
-- the game's own chat command; so does A, bound to it only while it shows. It stands on UIParent, so
-- the window itself never becomes protected. It works on the way down: the release of the A that
-- opened the question must not send anything.
local tap, tapRow
local function hideTap()
    ns.tapReady = false
    if tap then
        ClearOverrideBindings(tap)
        tap:Hide()
    end
end
function ns.PlaceTap()
    if InCombatLockdown() then return end
    local open = win and win:IsShown()
    tapRow = open and tabs[tab] == ns.Say and list()[index] or nil
    local macro = tapRow and ns.Say.Macro(tapRow)
    if not macro then return hideTap() end
    if not tap then
        tap = CreateFrame("Button", "PocketHelperTap", UIParent, "SecureActionButtonTemplate")
        tap:SetFrameStrata("TOOLTIP")
        tap:RegisterForClicks("AnyDown")
        tap:SetAttribute("useOnKeyDown", true)
        tap:SetAttribute("type", "macro")
        tap:SetScript("PostClick", function() ns.Say.Tapped(tapRow) end)
    end
    local a, s = win.hints.a, win:GetScale()
    local left, bottom = a:GetLeft(), a:GetBottom()
    if not left or not bottom then -- not laid out yet
        hideTap()
        return ns.Later("tap", .1, ns.PlaceTap)
    end
    tap:SetAttribute("macrotext", macro)
    tap:ClearAllPoints()
    tap:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left * s, bottom * s)
    tap:SetSize(a:GetWidth() * s, a:GetHeight() * s)
    tap:Show()
    SetOverrideBindingClick(tap, true, "PAD1", "PocketHelperTap", "LeftButton")
    ns.tapReady = true
end

---- Opening ------------------------------------------------------------------------------------
-- At the auction house its two tabs come first; elsewhere only what works everywhere.
local function useTabs()
    local was = tabs and tabs[tab]
    tabs = ns.atAuction and { ns.Post, ns.Upgrades, ns.Buffs, ns.Group, ns.Say, ns.Auto } or { ns.Group, ns.Say, ns.Clean, ns.SlotTab, ns.Auto }
    if not ns.atAuction and ns.PadKeys.Fits() then table.insert(tabs, 5, ns.PadKeys) end
    tab = 1
    for i, t in ipairs(tabs) do if t == was then tab = i end end
end
function ns.Open(i)
    if InCombatLockdown() then return end
    if not win then build() end
    useTabs()
    win:SetScale(math.min(UIParent:GetWidth() * .94 / W, UIParent:GetHeight() * .9 / H, 1.4))
    propagate(true)
    win:Show()
    pickTab(i or tab)
    ns.Draw()
end
function ns.OpenOn(what)
    ns.Open()
    if not (win and win:IsShown()) then return end
    for i, t in ipairs(tabs) do if t == ns[what] then pickTab(i) end end
    ns.Draw()
end
function PocketHelper_Say() if win and win:IsShown() then ns.Close() else ns.OpenOn("Say") end end
BINDING_NAME_POCKETHELPER_SAY = L.KEY_SAY
function PocketHelper_Toggle()
    if win and win:IsShown() then return ns.Close() end
    if InCombatLockdown() then return ns.Print(L.NOT_IN_FIGHT) end
    ns.Open()
end
BINDING_HEADER_POCKETHELPER = "Pocket Helper"
BINDING_NAME_POCKETHELPER_OPEN = L.KEY_OPEN
BINDING_NAME_POCKETHELPER_SEARCH = L.KEY_SEARCH
function PocketHelper_Compartment() PocketHelper_Toggle() end
function ns.Close() if win then win:Hide() end end

local reopen
function ns.OnAuction(open)
    if not open then
        ns.Upgrades.scan, ns.Upgrades.buying = nil, nil
        ns.Close()
        if reopen then reopen:Hide() end
        return
    end
    ns.Post.note, ns.Post.asked, ns.Post.posted, ns.Post.income = nil, {}, 0, 0
    ns.Upgrades.offers, ns.Upgrades.shown, ns.Upgrades.scan, ns.Upgrades.note, ns.Upgrades.have = {}, nil, nil, nil, nil
    if not reopen then
        -- The way back for a finger, once the window was closed.
        reopen = CreateFrame("Button", nil, UIParent)
        reopen:SetSize(170, 40)
        reopen:SetPoint("TOP", 0, -4)
        reopen:SetFrameStrata("DIALOG")
        ns.Places.Look(reopen, .93, .74, .36)
        local l = text(reopen, "GameFontHighlight", "CENTER")
        l:SetPoint("CENTER")
        l:SetText("Pocket Helper")
        reopen:SetScript("OnClick", function() ns.Open() end)
    end
    reopen:Show()
    ns.Post.Build()
    ns.Open(1)
end
function ns.OnItems()
    if not ns.atAuction then return end
    ns.Upgrades.Loaded()
    if not ns.sending then ns.Post.Build() end
    ns.Refresh()
end
ns.On("PLAYER_REGEN_DISABLED", function() ns.Close() end)

-- With the game's gamepad interface no command of ours: the chat box runs it and closes in the same breath,
-- and the game then blocks its own calls for the pad until a /reload. The button at the map opens the window.
function ns.PadStyle()
    local kind = Enum and Enum.InputDeviceInterfaceType
    local style = C_InputInterfaceStyle and C_InputInterfaceStyle.GetCurrentStyle
    return kind and kind.Gamepad and style and style() == kind.Gamepad or false
end
local function command(text)
    local sign, rest = tostring(text or ""):match("^%s*([%+%-])%s*(.-)%s*$")
    if sign == "+" then return ns.Say.Add(rest) elseif sign == "-" then return ns.Say.Remove(rest) end
    local word = tostring(text or ""):lower():match("^%s*(.-)%s*$")
    if word == "clean" then return PocketHelper_Clean() elseif word == "last" then return ns.Clean.PrintLast() end
    if word == "zone" then
        ns.OpenOn("Clean")
        return ns.Clean.Start(GetRealZoneText and GetRealZoneText() or nil)
    end
    PocketHelper_Toggle()
end
if not ns.PadStyle() then
    SLASH_POCKETHELPER1 = "/ph"
    SlashCmdList.POCKETHELPER = command
end

---- The button at the minimap: a touch opens the window, a drag moves it --------------------------------------
local function minimapButton()
    if not Minimap then return end
    local b = CreateFrame("Button", "PocketHelperMinimapButton", Minimap)
    b:SetSize(34, 34)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(20)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\Icons\\INV_Misc_Bag_10_Green")
    icon:SetTexCoord(.07, .93, .07, .93)
    icon:SetAllPoints()
    local function place()
        local a, r = math.rad(ns.db.angle), Minimap:GetWidth() / 2 + 8
        b:ClearAllPoints()
        b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
    end
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local s, cx, cy = Minimap:GetEffectiveScale(), Minimap:GetCenter()
            ns.db.angle = math.deg(math.atan2(y / s - cy, x / s - cx))
            place()
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnClick", function() PocketHelper_Toggle() end)
    place()
end
ns.On("ADDON_LOADED", function(name) if name == "PocketHelper" then minimapButton() end end)
