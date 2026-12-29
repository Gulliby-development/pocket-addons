-- The window of /pg: the parts, the screen, moving the settings to another character's or player's game.
local _, ns = ...
local HG, U, S, L = ns.HG, ns.Setup, ns.HG.S, ns.Setup.L
local V = {}
U.View = V
local PAGES = { "parts", "screen", "share" }
local W, H, SHOWN = 620, 560, 9
local win, page, part

local function onOff(v) return v and L.ON or L.OFF, v and S.GOOD or S.MUTED end

-- The settings of the parts that do not list their own in HG.Part{ options }
local function plates(key, more)
    local o = { key = key, set = function(v) HG.Plates.Set(key, v) end }
    for k, v in pairs(more or {}) do o[k] = v end
    return o
end
local function named(list)
    local out = {}
    for i, k in ipairs(list) do out[i] = { k, HG.Plates.TEXT[k] or k } end
    return out
end
local KNOWN = {
    bars = function() return { { key = "cast" }, { key = "xp" }, { key = "stances" }, { key = "hide" }, { key = "rep" } } end,
    chat = function() return { { key = "note" }, { key = "buttons.chat" }, { key = "buttons.swap" }, { key = "buttons.host" }, { key = "buttons.reload" }, { key = "buttons.setup" } } end,
    map = function()
        return { { key = "square" }, { key = "header" }, { key = "fold" }, { key = "friends" }, { key = "auras" },
            { key = "quests", values = { { "list", L.Q_LIST }, { "game", L.Q_GAME }, { "none", L.Q_NONE } } } }
    end,
    padhints = function() return { { key = "noAuraTip", set = "Hints" }, { key = "noLegend", set = "Hints" } } end,
    skillpop = function() return { { key = "weapons", set = "SkillWeapons" } } end,
    plates = function()
        local P = HG.Plates
        if not (P and P.Set and P.Preset and P.TEXT) then return {} end
        local sizes = {}
        for i, pct in ipairs(P.SIZES) do sizes[i] = { i, pct .. "%" } end
        return {
            { key = "preset", values = named(P.PRESETS), other = P.TEXT.own, set = P.Preset },
            plates("style", { values = named(P.STYLES) }), plates("size", { values = sizes }),
            plates("auras", { word = "debuffSize", values = { { .7, "70%" }, { .8, "80%" }, { .9, "90%" }, { 1, "100%" }, { 1.1, "110%" }, { 1.2, "120%" }, { 1.3, "130%" }, { 1.4, "140%" } } }),
            plates("casts"), plates("threat"), plates("debuffs"), plates("class"), plates("friendly"), plates("mark"), plates("health"),
        }
    end,
}
function U.Options(p)
    if type(p.options) == "table" then return p.options end
    local out = KNOWN[p.key] and KNOWN[p.key]() or {}
    for _, o in ipairs(out) do
        local name = "O_" .. (o.word or o.key:gsub("buttons%.", "b_"))
        o.text, o.desc = L[name], L[name .. "_D"] ~= name .. "_D" and L[name .. "_D"] or nil
        if type(o.set) == "string" then
            local fn = HG.Extras and HG.Extras[o.set]
            o.set = fn and function(v)
                HG.DB(p.key)[o.key] = v
                if p.running then fn(v) end
            end
        end
    end
    return out
end

-- A part's row: A switches it, X opens its own settings. Also the wizard's list.
function U.PartRow(p, options)
    local has = options and #U.Options(p) > 0
    local state, who = HG.State(p.key)
    return {
        text = p.title or p.key,
        desc = state == "clash" and L.CLASH:format(who) or state == "broken" and L.BROKEN or p.note and p.note() or has and L.HAS or nil,
        value = function()
            local now = HG.State(p.key)
            if now == "clash" then return L.BUSY, S.WARN elseif now == "broken" then return L.BROKE, S.BAD end
            return onOff(now == "on")
        end,
        run = function()
            local now = HG.State(p.key)
            -- beside another addon that does the same only when the player insists
            HG.SetPart(p.key, now == "off" or now == "clash", now == "clash")
            if U.Redraw then U.Redraw() end
        end,
        extra = has and function() V.Part(p) end or nil,
    }
end

-- A setting of a part (see notes/setup.md): key may be a path such as "buttons.chat"
local function place(db, key)
    local at, last = db, key
    for step, rest in key:gmatch("([^.]+)%.([^.]+)") do at, last = type(at[step]) == "table" and at[step] or {}, rest end
    return at, last
end
function V.OptionRow(p, o)
    local db = HG.DB(p.key)
    local function get() local t, k = place(db, o.key) return t[k] end
    local function set(v)
        if o.set then HG.Safe(o.set, v) return end
        local t, k = place(db, o.key)
        t[k] = v
        if p.running and p.changed then HG.Safe(p.changed, db, o.key) else HG.Refresh(p.key) end
    end
    local row = { text = o.text or o.key, desc = o.desc }
    if type(o.values) == "table" then
        local function at() for i, v in ipairs(o.values) do if v[1] == get() then return i end end end
        row.value = function() return at() and o.values[at()][2] or o.other or o.values[1][2] end
        row.step = function(dir) set(o.values[((at() or (o.other and dir > 0 and 0 or 1)) - 1 + dir) % #o.values + 1][1]) end
    elseif HG.Num(o.min) and HG.Num(o.max) then
        local step = HG.Num(o.step) or 1
        row.value = function() return (HG.Num(get()) or o.min) .. (o.unit or "") end
        row.step = function(dir)
            local n = math.floor(((HG.Num(get()) or o.min) + dir * step - o.min) / step + .5) * step + o.min
            set(HG.Clamp(math.floor(n * 1000 + .5) / 1000, o.min, o.max))
        end
    else
        row.value = function() return onOff(get()) end
        row.run = function() set(not get()) end
    end
    return row
end

local function rowsOf(name)
    local out = {}
    if name == "part" then
        for _, o in ipairs(U.Options(part)) do if type(o) == "table" and type(o.key) == "string" then out[#out + 1] = V.OptionRow(part, o) end end
    elseif name == "parts" then
        for _, p in ipairs(HG.order) do out[#out + 1] = U.PartRow(p, true) end
        if #out == 0 then out[1] = { text = L.NO_PARTS, color = S.MUTED } end
    elseif name == "screen" then
        local state, former = U.Layout.State(), U.Layout.Former()
        out[1] = { text = L.SCREEN, desc = L.SCREEN_D, value = function() return HG.Shape() == "4x3" and "4:3" or "16:9" end }
        out[2] = { text = L.EDIT, desc = L.EDIT_D, run = U.Editor.Open }
        out[3] = { text = L.LAYOUT, desc = L.LAYOUT_D, run = state ~= "none" and function() U.ApplyLayout() end or nil,
            value = function() return L["ST_" .. state], state == "on" and S.GOOD or state == "none" and S.MUTED or S.WARN end }
        if state ~= "none" then out[#out + 1] = { text = L.FRESH, desc = L.FRESH_D, run = function() V.Ask(L.FRESH_ASK, function() U.ApplyLayout(true) end) end } end
        if former and state ~= "off" and state ~= "none" then
            out[#out + 1] = { text = L.BACK, desc = L.BACK_D:format(former), run = function() V.Ask(L.BACK_ASK, U.GiveBack) end }
        end
    else
        out[1] = { text = L.EXPORT, desc = L.EXPORT_D, run = function() V.Text(true) end }
        out[2] = { text = L.IMPORT, desc = L.IMPORT_D, run = function() V.Text() end }
        out[3] = { text = L.AGAIN, desc = L.AGAIN_D, run = function() U.Wizard.Open() end }
    end
    return out
end

-- The hints follow the row under the cursor
local function hints(it)
    if win.mode == "ask" then return win:Hints({ { "a", L.YES }, { "b", L.NO } }) end
    if win.mode == "text" then return win:Hints(win.export and { { "b", L.BACK_KEY } } or { { "a", L.DO_IMPORT }, { "b", L.BACK_KEY } }) end
    local out = {}
    if it and (it.run or it.step) then out[1] = { "a", it.step and L.CHANGE or L.CHOOSE } end
    if it and it.extra then out[#out + 1] = { "x", L.SETTINGS } end
    out[#out + 1] = { "b", page == "part" and L.BACK_KEY or L.CLOSE }
    win:Hints(out)
end

local function show(mode)
    win.mode = mode
    win.list:SetShown(mode == nil)
    win.ask:SetShown(mode == "ask")
    win.text:SetShown(mode == "text")
    if mode ~= "text" then win.box:ClearFocus() end
end
function V.Go(name, keep)
    page = name
    show(nil)
    for i, t in ipairs(win.tabs) do t:Lit(PAGES[i] == page or page == "part" and i == 1) end
    win.title:SetText(page == "part" and (part.title or part.key) or "Pocket GUI")
    win.list:Set(rowsOf(page), keep)
end
function V.Part(p) part = p V.Go("part") end
function U.Redraw() if win and win:IsShown() and win.mode == nil then V.Go(page, true) end end

function V.Ask(text, yes)
    show("ask")
    win.ask:SetText(text)
    win.yes = yes
    hints()
end
function V.Text(export)
    show("text")
    win.export = export and true or false
    win.note:SetText(export and L.EXPORT_HOW or L.IMPORT_HOW)
    win.box:SetText(export and U.Share.Export() or "")
    win.box:SetFocus()
    if export then win.box:HighlightText() end
    hints()
end

function V.Press(k, again)
    if again and k ~= "up" and k ~= "down" and k ~= "left" and k ~= "right" then return end
    if win.mode == "ask" then
        if k == "a" then V.Go(page, true) HG.Safe(win.yes) elseif k == "b" then V.Go(page, true) end
        return
    elseif win.mode == "text" then
        if k == "b" then V.Go(page, true)
        elseif k == "a" and not win.export then
            local ok, why = U.Share.Import(HG.Str(win.box:GetText()))
            if ok then U.Reload() else win.note:SetText("|cffe0604f" .. L["ERR_" .. why] .. "|r") end
        end
        return
    end
    if win.list:Press(k) then return end
    if k == "b" then
        if page == "part" then V.Go("parts") else win:Hide() end
    elseif (k == "lb" or k == "rb") and page ~= "part" then
        local at = 1
        for i, name in ipairs(PAGES) do if name == page then at = i end end
        V.Go(PAGES[(at - 1 + (k == "rb" and 1 or -1)) % #PAGES + 1])
    end
end

local function build()
    win = U.Window(W, H, "Pocket GUI", V.Press)
    win.tabs = {}
    for i, name in ipairs(PAGES) do
        local t = U.Button(win, L["P_" .. name], 150, 32, function() V.Go(name) end)
        t:SetPoint("TOPLEFT", 50 + (i - 1) * 158, -48)
        win.tabs[i] = t
    end
    for _, k in ipairs({ "lb", "rb" }) do
        local b = U.Button(win, U.KeyName(k), 32, 32, function() V.Press(k) end)
        b:SetPoint("TOPLEFT", k == "lb" and 14 or 50 + #PAGES * 158, -48)
    end
    win.list = U.Rows(win, W - 28, SHOWN)
    win.list:SetPoint("TOPLEFT", 14, -92)
    win.list.drawn = hints
    win.ask = S.Text(win, 16)
    win.ask:SetPoint("TOPLEFT", 40, -170)
    win.ask:SetPoint("RIGHT", -40, 0)
    win.text = CreateFrame("Frame", nil, win)
    win.text:SetPoint("TOPLEFT", 14, -92)
    win.text:SetPoint("BOTTOMRIGHT", -14, 54)
    win.note = S.Text(win.text, 13)
    win.note:SetPoint("TOPLEFT", 4, -4)
    win.note:SetPoint("RIGHT", -4, 0)
    win.note:SetJustifyH("LEFT")
    local scroll = CreateFrame("ScrollFrame", nil, win.text)
    scroll:SetPoint("TOPLEFT", 0, -52)
    scroll:SetPoint("BOTTOMRIGHT")
    S.Box(scroll, .9)
    local box = CreateFrame("EditBox", nil, scroll)
    win.box = box
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetMaxLetters(0)
    box:SetSize(W - 40, 300)
    box:SetFont(S.FONT, 12, "")
    box:SetTextInsets(6, 6, 6, 6)
    scroll:SetScrollChild(box)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, dir)
        self:SetVerticalScroll(HG.Clamp(self:GetVerticalScroll() - dir * 40, 0, math.max(0, box:GetHeight() - self:GetHeight())))
    end)
end

function U.OpenWindow(name)
    if HG.InCombat() then HG.Say(L.ERR_fight) return false end
    if not win then build() end
    win:Show()
    V.Go(name or "parts")
    return true
end
function HG.ToggleWindow()
    if win and win:IsShown() then win:Hide() return end
    U.OpenWindow(page ~= "part" and page or "parts")
end
function V.Peek() return win, page end
