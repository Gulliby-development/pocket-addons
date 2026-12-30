-- The window of /pg: a home of four rows (the layout, moving, the parts, more) and the pages behind them.
local _, ns = ...
local HG, U, S, L = ns.HG, ns.Setup, ns.HG.S, ns.Setup.L
local V = {}
U.View = V
local UP = { part = "parts", parts = "home", more = "home" } -- where B leads
local W, H, SHOWN = 560, 640, 9
local win, page, part
local stood = {} -- page -> where its cursor was
-- What the parts are about; a part named in none of them is a small thing
local GROUPS = { "fight", "map", "chat", "small" }
local GROUP = { units = "fight", bars = "fight", plates = "fight", padhints = "fight", padnames = "fight", rangecolor = "fight", tempo = "fight",
    map = "map", guide = "map", maphover = "map", tip = "map", zoom = "map", chat = "chat" }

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

-- A part's row: A switches it, X or the arrow at its end opens its own settings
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
        extra = has and function() V.Part(p) end or nil, more = has,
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

---------------------------------------------------------------------------
-- The layout: 4:3, on a wide screen also 16:9, each one plain or with the player's own places on top
local function owned(shape) return HG.OwnPlaces(shape) + U.Layout.Own(shape) end
local function choices()
    local out = {}
    for _, tight in ipairs(HG.Wide() and { false, true } or { false }) do
        local shape = not HG.Wide() and "4x3" or tight and "tight" or "16x9"
        local name = shape == "16x9" and "16:9" or "4:3"
        out[#out + 1] = { shape = shape, tight = tight, name = name, plain = true }
        if owned(shape) > 0 then out[#out + 1] = { shape = shape, tight = tight, name = L.OWN:format(name) } end
    end
    return out
end
local function chosen(list)
    local shape = HG.Shape()
    local plain = not HG.Custom() or owned(shape) == 0
    for i, c in ipairs(list) do if c.shape == shape and (c.plain or false) == plain then return i, c end end
    return 1, list[1]
end
function V.LayoutRow()
    local n, list = owned(HG.Shape()), choices()
    local row = { text = L.LAYOUT, value = function() return select(2, chosen(choices())).name end }
    if n > 0 then
        row.desc = HG.Custom() and L.OWN_N:format(n) or L.OWN_KEPT:format(n)
        row.extra = function() V.Ask(L.RESET_ASK:format(n), function() HG.ResetLayout() U.Layout.Reset() U.Redraw() end) end
        row.word = L.RESET_ALL
    else row.desc = L.OWN_NONE end
    if #list > 1 then
        row.step = function(dir)
            local all = choices()
            local c = all[(chosen(all) - 1 + dir) % #all + 1]
            HG.SetLayout(c.tight, not c.plain or owned(c.shape) == 0)
            U.Redraw()
        end
    else row.run = U.Editor.Open end
    return row
end

local function rowsOf(name)
    local out = {}
    local state = U.Layout.State()
    if name == "part" then
        for _, o in ipairs(U.Options(part)) do if type(o) == "table" and type(o.key) == "string" then out[#out + 1] = V.OptionRow(part, o) end end
    elseif name == "parts" then
        for _, g in ipairs(GROUPS) do
            local head = { head = L["GR_" .. g] }
            for _, p in ipairs(HG.order) do
                if (GROUP[p.key] or "small") == g then
                    if head then out[#out + 1] = head head = nil end
                    out[#out + 1] = U.PartRow(p, true)
                end
            end
        end
    elseif name == "home" then
        out[1] = V.LayoutRow()
        out[2] = { text = L.EDIT, desc = L.EDIT_D, go = true, run = U.Editor.Open }
        out[3] = { text = L.PARTS, desc = L.PARTS_D, go = true, run = function() V.Go("parts") end, value = function()
            local on = 0
            for _, p in ipairs(HG.order) do if HG.State(p.key) == "on" then on = on + 1 end end
            return L.N_OF:format(on, #HG.order)
        end }
        out[4] = { text = L.MORE_PAGE, desc = L.MORE_D, go = true, run = function() V.Go("more") end }
        -- only while the game's frames do not stand where they should
        if state ~= "none" and state ~= "on" then
            out[5] = { text = state == "off" and L.PUT or L.UPDATE, desc = L.UPDATE_D, color = S.WARN, go = true, run = function() U.ApplyLayout() end }
        end
    else
        local former = U.Layout.Former()
        out[1] = { text = L.EXPORT, desc = L.EXPORT_D, go = true, run = function() V.Text(true) end }
        out[2] = { text = L.IMPORT, desc = L.IMPORT_D, go = true, run = function() V.Text() end }
        if state ~= "none" then
            out[#out + 1] = { text = L.FRESH, desc = L.FRESH_D, go = true, run = function() V.Ask(L.FRESH_ASK, function() U.ApplyLayout(true) end) end }
        end
        if former and state ~= "off" and state ~= "none" then
            out[#out + 1] = { text = L.BACK, desc = L.BACK_D:format(former), go = true, run = function() V.Ask(L.BACK_ASK, U.GiveBack) end }
        end
        if U.OldKept() then out[#out + 1] = { text = L.OLD_BACK, desc = L.OLD_BACK_D, go = true, run = function() if U.OldBack() then U.Reload() end end } end
        out[#out + 1] = { text = L.AGAIN, desc = L.AGAIN_D, go = true, run = function() U.Wizard.Open() end }
    end
    return out
end

-- The hints follow the row under the cursor
local function hints(it)
    if win.mode == "ask" then return win:Hints({ { "a", L.YES }, { "b", L.NO } }) end
    if win.mode == "text" then return win:Hints(win.export and { { "b", L.BACK_KEY } } or { { "a", L.DO_IMPORT }, { "b", L.BACK_KEY } }) end
    local out = {}
    if it and (it.run or it.step) then out[1] = { "a", it.step and L.CHANGE or L.CHOOSE } end
    if it and it.extra then out[#out + 1] = { "x", it.word or L.SETTINGS } end
    out[#out + 1] = { "b", UP[page] and L.BACK_KEY or L.CLOSE }
    win:Hints(out)
end

local function show(mode)
    win.mode = mode
    win.list:SetShown(mode == nil)
    win.ask:SetShown(mode == "ask")
    win.text:SetShown(mode == "text")
    if mode ~= "text" then win.box:ClearFocus() end
end
local TITLE = { home = "Pocket GUI", parts = L.PARTS, more = L.MORE_PAGE }
function V.Go(name, keep)
    if page and win.mode == nil then stood[page] = { win.list.at, win.list.top } end
    -- back up: the cursor stands on the row that led down
    local back = page ~= name and UP[page] == name and stood[name]
    page = name
    show(nil)
    win.title:SetText(TITLE[page] or part.title or part.key)
    if back then win.list.at, win.list.top = back[1], back[2] end
    win.list:Set(rowsOf(page), keep or back)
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
        if UP[page] then V.Go(UP[page]) else win:Hide() end
    end
end

local function build()
    win = U.Window(W, H, "Pocket GUI", V.Press)
    win.list = U.Rows(win.column, W, SHOWN)
    win.list:SetPoint("TOPLEFT", 0, -48)
    win.list.drawn = hints
    win.ask = S.Text(win.column, 18)
    win.ask:SetPoint("TOPLEFT", 30, -200)
    win.ask:SetPoint("RIGHT", -30, 0)
    win.text = CreateFrame("Frame", nil, win.column)
    win.text:SetPoint("TOPLEFT", 14, -52)
    win.text:SetPoint("BOTTOMRIGHT", -14, 54)
    win.note = S.Text(win.text, 13)
    win.note:SetPoint("TOPLEFT", 4, -4)
    win.note:SetPoint("RIGHT", -4, 0)
    win.note:SetJustifyH("LEFT")
    local scroll = CreateFrame("ScrollFrame", nil, win.text)
    scroll:SetPoint("TOPLEFT", 0, -52)
    scroll:SetPoint("BOTTOMRIGHT")
    S.Flat(scroll, .8)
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
    if not HG.db then return false end -- the old addon is on: we stand back
    if HG.InCombat() then HG.Say(L.ERR_fight) return false end
    if not win then build() end
    win:Show()
    V.Go(name or "home")
    return true
end
function HG.ToggleWindow()
    if win and win:IsShown() then win:Hide() return end
    U.OpenWindow("home")
end
-- for the tests
function V.Peek() return win, page end
