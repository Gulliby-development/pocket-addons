-- The window: tabs, fights, the breakdown and the settings, all by the pad or by touch.
-- The pad is read only while this window shows, and it closes itself when a fight starts.
local ADDON, ns = ...
local PN = ns.PN
local D, M, N, F, P = PN.D, PN.M, PN.N, PN.Farm, PN.P
local V = { tab = 1, sel = 1, off = 0, at = 1 }
PN.V = V
local WIDE, HIGH, ROW, SHOWN = 620, 558, 60, 6
local TABS = {
    { name = "Урон", key = "DamageDone" }, { name = "Лечение", key = "HealingDone" },
    { name = "Получено", key = "DamageTaken" }, { name = "Прочее", keys = { "Interrupts", "Dispels", "Deaths" } },
    { name = "Фарм", farm = true }, { name = "Сбор", gather = true }, { name = "Настройки", settings = true },
}
V.TABS = TABS
for i, t in ipairs(TABS) do
    if t.farm then V.FARM = i elseif t.gather then V.GATHER = i elseif t.settings then V.SETTINGS_TAB = i end
end
local PAD = { a = "PAD1", b = "PAD2", x = "PAD3", y = "PAD4", lb = "PADLSHOULDER", rb = "PADRSHOULDER",
    up = "PADDUP", down = "PADDDOWN", left = "PADDLEFT", right = "PADDRIGHT" }
local PLAIN = { a = "A", b = "B", x = "X", y = "Y", lb = "L1", rb = "R1" }
local OURS = {}
for k, b in pairs(PAD) do OURS[b] = k end
local win

local function keyName(k)
    local ok, s = pcall(GetBindingText or error, PAD[k], "KEY_ABBR")
    if not ok or type(s) ~= "string" or s == "" or s == PAD[k] then s = PLAIN[k] end
    return s
end

---------------------------------------------------------------------------
-- Settings: label, what it is now, what a press does
local EUI = "EllesmereUIDamageMeters"
local function yes(v) return v and "включено" or "выключено" end
local function flip(k, after)
    return function()
        PN.db[k] = not PN.db[k]
        if after then after() end
    end
end
local function redraw() M.stamp = nil PN.Safe(M.Draw) end
local GP, GH = PN.GatherPlate, PN.Gather.Host
local function numbers() N.Apply() end
-- A switch of the farm counting (Farm/)
local function farm(k) return function() return yes(F.db[k]) end, function() F.SetPref(k, not F.db[k]) end end
local function farmRow(name, k, note)
    local value, press = farm(k)
    return { name, value, press, note = note }
end
local function size(k, after)
    return function(dir)
        local n = PN.db[k] + 10 * (dir or 1)
        if n > 200 then n = dir and 200 or 80 elseif n < 80 then n = 80 end
        PN.db[k] = n
        after()
    end
end
local function plate() P.Draw() end
local S = PN.S
local function strip() S.Draw() end
V.SETTINGS = {
    { "Бой", head = true },
    { "Счётчик боя", function() return yes(PN.db.meter) end, flip("meter", function() V.Commands() redraw() end) },
    { "Место счётчика", function() return PN.db.where == "own" and "своё" or "вместо чата" end,
        function() PN.db.where = PN.db.where == "own" and "chat" or "own" redraw() end,
        note = "Вместо чата: виден, пока чат свёрнут" },
    { "Размер счётчика", function() return PN.db.plate .. "%" end, size("plate", redraw) },
    { "Подвинуть счётчик", function() return "" end, function() V.StartMove("meter") end,
        note = "Крестовиной или пальцем, потом место станет своим" },
    { "Цифры урона с иконками", function() return PN.NumbersRival() and "уступают" or yes(PN.db.numbers) end,
        flip("numbers", numbers),
        note = function() return PN.NumbersRival() and "Включён " .. PN.NumbersRival() .. ", цифры показывает он" end },
    { "Где цифры", function() return PN.db.lane == "mob" and "над мобом" or "сбоку от героя" end,
        function() PN.db.lane = PN.db.lane == "mob" and "side" or "mob" N.Clear() numbers() end },
    { "Размер цифр", function() return PN.db.size .. "%" end, function(dir)
        local s = PN.db.size + 10 * (dir or 1)
        if s > 150 then s = dir and 150 or 80 elseif s < 80 then s = 80 end
        PN.db.size = s
        numbers()
    end },
    { "Показать пример цифр", function() return "" end, function() N.Sample() end },
    { "Урон по мне", function() return yes(PN.db.taken) end, flip("taken", numbers), note = "Слева от героя" },
    { "Родные цифры игры", function() return PN.db.hideGame and "спрятаны" or "видны" end, flip("hideGame", numbers) },
    { "Вибрация на крит", function() return yes(PN.db.rumble) end, flip("rumble", function()
        if PN.db.rumble then N.Rumble() end
    end) },
    { "Фарм", head = true },
    { "Плашка фарма", function() return yes(PN.db.farmOn) end, flip("farmOn", plate),
        note = "Выключена: счёт всё равно идёт" },
    { "Место плашки", function() return PN.db.farmWhere == "own" and "своё" or "у полоски опыта" end,
        function() PN.db.farmWhere = PN.db.farmWhere == "own" and "bags" or "own" plate() end },
    { "Размер плашки", function() return PN.db.farmSize .. "%" end, size("farmSize", plate) },
    { "Подвинуть плашку", function() return "" end, function() V.StartMove("farm") end,
        note = "Крестовиной или пальцем, потом место станет своим" },
    farmRow("Всё по цене торговца", "vendorOnly", "Без аукциона: только то, что даст торговец"),
    farmRow("Пауза в городе и когда отошёл", "autoPause"),
    farmRow("Вычитать ремонт", "deductRepairs"),
    farmRow("Вычитать расходники", "deductConsumables", "Еда, вода и зелья, потраченные за сессию"),
    farmRow("Считать почту и аукцион", "mail", "Обычно выключено: это не добыча"),
    { "Сбор", head = true },
    { "Рисовать на земле", GH.GroundText, function() GH.SetGround(not GH.Ground()) end, note = function()
        local st = PN.Gather.GroundState()
        if st == "none" or st == "off" then return "Не хватает папок PocketNeats_Ground, всё остальное работает" end
        return "Выключено: только плашка, миникарта и карта, это легче для консоли" end },
    { "Цена над местами", function() return yes(PN.Gather.db.price) end, function() GH.SetPrice(not PN.Gather.db.price) end,
        note = "Сколько в среднем приносит жила или трава" },
    { "Места не по навыку", function() return yes(PN.Gather.db.high) end,
        function() PN.Gather.SetPref("high", not PN.Gather.db.high) GH.Stale() end, note = "Показывать и то, что ещё нельзя собрать" },
    { "Кольца на миникарте", function() return yes(PN.Gather.db.pins) end,
        function() PN.Gather.SetPref("pins", not PN.Gather.db.pins) end },
    { "Плашка сбора", function() return yes(PN.db.gatherOn) end, flip("gatherOn", GP.Draw), note = "Видна, только пока сбор включён" },
    { "Место плашки сбора", function() return PN.db.gatherWhere == "own" and "своё" or "над фармом" end,
        function() PN.db.gatherWhere = PN.db.gatherWhere == "own" and "bags" or "own" GP.Draw() end },
    { "Размер плашки сбора", function() return PN.db.gatherSize .. "%" end, size("gatherSize", GP.Draw) },
    { "Подвинуть плашку сбора", function() return "" end, function() V.StartMove("gather") end },
    { "Расходники", head = true },
    { "Полоска расходников", function() return yes(PN.db.strip) end, flip("strip", strip),
        note = "Слева от полоски опыта, тап применяет" },
    { "Что показывать", function() return PN.db.stripWhat == "all" and "все из сумок" or "купленные" end,
        function() PN.db.stripWhat = PN.db.stripWhat == "all" and "bought" or "all" strip() end,
        note = "Купленные: то, что взято на вкладке «Расходники» в Pocket Helper" },
    { "Место полоски", function() return PN.db.stripWhere == "own" and "своё" or "у полоски опыта" end,
        function() PN.db.stripWhere = PN.db.stripWhere == "own" and "bar" or "own" strip() end },
    { "Размер полоски", function() return PN.db.stripSize .. "%" end, size("stripSize", strip) },
    { "Иконок в ряду", function() return tostring(PN.db.stripRow) end, function(dir)
        local n = PN.db.stripRow + (dir or 1)
        if n > 8 then n = dir and 8 or 3 elseif n < 3 then n = 3 end
        PN.db.stripRow = n
        strip()
    end, note = "Остальные встают вторым рядом сверху" },
    { "Подвинуть полоску", function() return "" end, function() V.StartMove("strip") end,
        note = "Крестовиной или пальцем, потом место станет своим" },
    { "Окно", head = true },
    { "Сделать макрос для панели", function() return "" end, function() V.MakeMacro() end,
        note = "Кнопка на панели открывает это окно" },
    { "Начать «Всё время» заново", function() return "" end, function() D.Reset() V.say = "Счёт начат заново" end },
    { "Счётчик EllesmereUI", function() return V.euiOff and "нажмите ещё раз" or "включён" end, function()
        if V.euiOff then (C_UI and C_UI.Reload or ReloadUI)() return end
        local fn = C_AddOns and C_AddOns.DisableAddOn or DisableAddOn
        if pcall(fn, EUI) then
            V.euiOff = true
            V.say = "Выключен. Ещё нажатие перезагрузит интерфейс (или /reload)"
        end
    end, when = function() return PN.Loaded(EUI) end, note = "Два счётчика сразу не нужны, нажмите, чтобы выключить его" },
}
-- The macro presses a button of ours: a command would run through a chat box, see V.Commands
local MACRO = "/click PocketNeatsOpen"
local opener = CreateFrame("Button", "PocketNeatsOpen", UIParent)
opener:Hide()
opener:SetScript("OnClick", function() PN.Toggle() end)
-- The macro 1.5 and older made says /pn; one the player changed is left alone
local function mendMacro()
    if InCombatLockdown() or not (GetMacroBody and EditMacro) then return end
    local id = GetMacroIndexByName("Neats") or 0
    if id > 0 and strtrim(GetMacroBody(id) or "") == "/pn" then pcall(EditMacro, id, nil, nil, MACRO) end
end
PN.On("PLAYER_ENTERING_WORLD", function() C_Timer.After(5, mendMacro) end)
PN.On("PLAYER_REGEN_ENABLED", mendMacro)
function V.MakeMacro()
    if InCombatLockdown() then return end
    mendMacro()
    if (GetMacroIndexByName("Neats") or 0) > 0 then V.say = "Макрос Neats уже есть в списке макросов" return end
    local ok, id = pcall(CreateMacro, "Neats", "Ability_DualWield", MACRO)
    V.say = ok and id and "Макрос Neats готов: положите его на панель из списка макросов"
        or "Не вышло: в списке общих макросов нет места"
end

---------------------------------------------------------------------------
-- What the window lists now
function V.Where()
    if V.all then return "all" end
    local f = V.fights and V.fights[V.at]
    return f and f.id or "now"
end
local function percent(share) return share and ("%d%%"):format(math.floor(share * 100 + .5)) or "" end
local function each(rate, sec) return rate and rate > 0 and PN.Rate(rate) .. " в секунду" or "" end

-- The farm: what the session brought, item by item, and the places farmed for good
local HOW = { vendor = "у торговца", auction = "аукцион", disenchant = "распыление", slow = "берут плохо, по торговцу",
    forced = "у торговца, ваш выбор", made = "сделано", used = "потрачено на ремесло", quest = "для задания",
    noprice = "нет цены на аукционе, по торговцу", unknown = "цены нет" }
local CAN = { auction = true, slow = true, disenchant = true, forced = true }
function V.LootRows(rows)
    local st = F.Stats()
    local list, coins = F.WorthRows(), F.WorthParts().gold
    if coins > 0 then
        rows[1] = { icon = F.GOLD_ICON, name = "Монеты", sub = "подобрано с добычей", amount = PN.Coins(coins), worth = coins }
    end
    for _, r in ipairs(list) do
        rows[#rows + 1] = { icon = F.ItemIcon(r.id), name = F.ItemName(r.id), worth = r.total, item = CAN[r.how] and r.id, how = r.how,
            sub = r.n .. " шт." .. (r.unit and " по " .. PN.Coins(r.unit) or "") .. ", " .. (HOW[r.how] or ""),
            amount = r.total and PN.Coins(r.total) or "" }
    end
    table.sort(rows, function(a, b)
        local x, y = a.worth or -1e12, b.worth or -1e12
        if x ~= y then return x > y end
        return a.name < b.name
    end)
    local best = rows[1] and rows[1].worth or 0
    for _, r in ipairs(rows) do r.color, r.fill = PN.GOLD, best > 0 and r.worth and math.max(0, r.worth / best) or nil end
    if st.costs > 0 then
        rows[#rows + 1] = { icon = "Interface\\Icons\\Trade_BlackSmithing", name = "Расходы", amount = PN.Coins(-st.costs),
            sub = "ремонт " .. PN.Coins(st.repair) .. (st.consumable > 0 and ", расходники " .. PN.Coins(st.consumable) or "") }
    end
    if #rows == 0 then V.empty = "Пока пусто. Подберите добычу, и счёт пойдёт сам" end
    V.title = { PN.Coins(st.gph) .. " в час", st.est > 0 and "|cffb09e85из них по аукциону|r " .. PN.Coins(st.est) or "",
        "всего " .. PN.Coins(st.total) }
    return rows
end
function V.PlaceRows(rows)
    local all = F.Places({ mine = true, sort = V.byHour and "gph" or "total" })
    local best = 1
    for _, z in ipairs(all.zones) do best = math.max(best, V.byHour and z.gph or z.total) end
    for _, z in ipairs(all.zones) do
        rows[#rows + 1] = { name = z.name or "?", amount = PN.Coins(z.total), color = PN.GOLD,
            fill = math.max(0, (V.byHour and z.gph or z.total) / best),
            sub = PN.Coins(z.gph) .. " в час, " .. F.Span(z.elapsed or 0)
                .. (z.isInstance and (z.runs or 0) > 0 and ", походов: " .. z.runs or "") }
    end
    if #rows == 0 then V.empty = "Здесь соберутся места, где вы фармили" end
    V.title = { "Мест: " .. #rows, "", "всего " .. PN.Coins(all.total) }
    return rows
end

function V.Rows()
    local tab, rows = TABS[V.tab], {}
    V.title, V.empty = nil, nil
    if tab.settings then
        for _, s in ipairs(V.SETTINGS) do
            if not s.when or s.when() then
                local note = s.note
                if type(note) == "function" then note = note() end
                rows[#rows + 1] = s.head and { head = true, name = s[1] }
                    or { set = s, name = s[1], sub = note or "", right = s[2]() }
            end
        end
        return rows
    end
    if tab.gather then
        local list, why = GH.Rows()
        V.empty = why
        return list
    end
    if tab.farm then return V.places and V.PlaceRows(rows) or V.LootRows(rows) end
    local where = V.Where()
    if tab.keys then
        for _, key in ipairs(tab.keys) do
            local d, why = D.Players(where, key)
            if why == "hidden" then V.empty = "Игра покажет числа после боя" return {} end
            if d and #d.rows > 0 then
                rows[#rows + 1] = { head = true, name = PN.TYPES[key].name }
                for _, p in ipairs(d.rows) do
                    rows[#rows + 1] = { name = p.name, class = p.class, me = p.me, amount = PN.Short(p.amount), sub = "",
                        fill = p.amount / math.max(1, d.max) }
                end
            end
        end
        if #rows == 0 then V.empty = "Здесь никто не прерывал, не рассеивал и не умирал" end
        return rows
    end
    local d, why = D.Players(where, tab.key)
    if not d or #d.rows == 0 then
        V.empty = why == "hidden" and "Игра покажет числа после боя"
            or not D.Ready() and "Счётчик игры сейчас недоступен" or "В этом бою пусто"
        return rows
    end
    local who
    if V.player then
        for _, p in ipairs(d.rows) do if p.guid == V.player then who = p end end
    end
    if not who and #d.rows == 1 then who = d.rows[1] end
    V.who = who
    if not who then
        for _, p in ipairs(d.rows) do
            rows[#rows + 1] = { player = p, name = p.place .. ". " .. p.name, class = p.class, me = p.me,
                sub = each(p.rate), amount = PN.Short(p.amount), share = percent(p.share), fill = p.amount / math.max(1, d.max) }
        end
        V.title = { tab.name, "", PN.Short(d.total) }
        return rows
    end
    local spells = D.Breakdown(where, tab.key, who)
    for _, s in ipairs(spells) do
        rows[#rows + 1] = { icon = s.icon, name = s.name, sub = s.who and s.who .. (s.rate > 0 and ", " .. each(s.rate) or "")
            or each(s.rate), amount = PN.Short(s.amount), share = percent(s.share), class = who.class,
            fill = s.amount / math.max(1, spells[1].amount) }
    end
    if #rows == 0 then V.empty = "Игра не дала разбор по способностям" end
    V.title = { who.name, #d.rows > 1 and ("%d-й из %d"):format(who.place, #d.rows) or "",
        PN.Short(who.amount) .. (each(who.rate) ~= "" and " (" .. each(who.rate) .. ")" or "") }
    return rows
end

---------------------------------------------------------------------------
local function badge(parent, k, press)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(38, 30)
    b.back = b:CreateTexture(nil, "BACKGROUND")
    b.back:SetAllPoints()
    b.back:SetColorTexture(.2, .17, .13)
    b.text = PN.Text(b, 15, "CENTER", PN.GOLD, true)
    b.text:SetPoint("CENTER")
    b.k = k
    b:SetScript("OnClick", press)
    return b
end
local function newRow(i)
    local r = CreateFrame("Button", nil, win.box)
    r:SetSize(WIDE - 24, ROW - 4)
    r:SetPoint("TOPLEFT", 12, -132 - (i - 1) * ROW)
    r.back = r:CreateTexture(nil, "BACKGROUND")
    r.back:SetAllPoints()
    r.fill = r:CreateTexture(nil, "BORDER")
    r.fill:SetPoint("BOTTOMLEFT")
    r.fill:SetHeight(4)
    r.mark = r:CreateTexture(nil, "ARTWORK")
    r.mark:SetColorTexture(PN.GOLD[1], PN.GOLD[2], PN.GOLD[3])
    r.mark:SetPoint("TOPLEFT")
    r.mark:SetPoint("BOTTOMLEFT")
    r.mark:SetWidth(4)
    r.icon = PN.Icon(r, 40)
    r.icon:SetPoint("LEFT", 14, 1)
    r.share = PN.Text(r, 19, "RIGHT", PN.GOLD, true)
    r.share:SetPoint("RIGHT", -12, 0)
    r.share:SetWidth(58)
    r.amount = PN.Text(r, 19, "RIGHT", nil, true)
    r.name = PN.Text(r, 18)
    r.sub = PN.Text(r, 14, "LEFT", PN.MUTED)
    r:SetScript("OnClick", function()
        local at = V.off + i
        if V.sel == at then V.Press("a") else V.sel = at V.Paint() end
    end)
    return r
end
local HINTS = { "a", "x", "y", "b" }

function V.Build()
    if win then return end
    win = CreateFrame("Frame", "PocketNeatsWindow", UIParent)
    V.win = win
    win:Hide()
    win:SetAllPoints()
    win:SetFrameStrata("FULLSCREEN_DIALOG")
    local box = CreateFrame("Frame", nil, win)
    win.box = box
    box:SetSize(WIDE, HIGH)
    box:SetPoint("CENTER")
    box:EnableMouse(true)
    PN.Plate(box, .97)
    if UISpecialFrames then tinsert(UISpecialFrames, "PocketNeatsWindow") end

    win.lb = badge(box, "lb", function() V.Press("lb") end)
    win.lb:SetPoint("TOPLEFT", 10, -10)
    win.rb = badge(box, "rb", function() V.Press("rb") end)
    win.rb:SetPoint("TOPRIGHT", -10, -10)
    win.tabs = {}
    local step = (WIDE - 112) / #TABS
    for i, t in ipairs(TABS) do
        local b = CreateFrame("Button", nil, box)
        b:SetSize(step, 34)
        b:SetPoint("TOPLEFT", 56 + (i - 1) * step, -8)
        b.text = PN.Text(b, 13, "CENTER", nil, true)
        b.text:SetPoint("CENTER")
        b.text:SetText(t.name)
        b.line = b:CreateTexture(nil, "ARTWORK")
        b.line:SetColorTexture(PN.GOLD[1], PN.GOLD[2], PN.GOLD[3])
        b.line:SetPoint("BOTTOMLEFT", 6, 0)
        b.line:SetPoint("BOTTOMRIGHT", -6, 0)
        b.line:SetHeight(3)
        b:SetScript("OnClick", function() V.Tab(i) end)
        win.tabs[i] = b
    end

    local function side(text, k, point, x)
        local b = CreateFrame("Button", nil, box)
        b:SetSize(130, 34)
        b:SetPoint(point, x, -50)
        b.text = PN.Text(b, 15, k == "left" and "LEFT" or "RIGHT", PN.MUTED)
        b.text:SetPoint(k == "left" and "LEFT" or "RIGHT")
        b.text:SetText(text)
        b:SetScript("OnClick", function() V.Press(k) end)
        return b
    end
    win.older = side("< бой раньше", "left", "TOPLEFT", 14)
    win.newer = side("бой позже >", "right", "TOPRIGHT", -14)
    win.fight = PN.Text(box, 17, "CENTER", nil, true)
    win.fight:SetPoint("TOP", 0, -58)
    win.fight:SetWidth(WIDE - 300)

    win.title = PN.Text(box, 17, "LEFT", nil, true)
    win.title:SetPoint("TOPLEFT", 14, -98)
    win.place = PN.Text(box, 16, "LEFT", { .5, .85, .4 })
    win.place:SetPoint("LEFT", win.title, "RIGHT", 10, 0)
    win.total = PN.Text(box, 17, "RIGHT", nil, true)
    win.total:SetPoint("TOPRIGHT", -14, -98)
    win.empty = PN.Text(box, 18, "CENTER", PN.MUTED)
    win.empty:SetPoint("CENTER", 0, 0)
    win.empty:SetWidth(WIDE - 60)
    win.rows = {}
    for i = 1, SHOWN + 1 do win.rows[i] = newRow(i) end
    win.more = box:CreateTexture(nil, "ARTWORK")
    win.more:SetColorTexture(.6, .47, .26)
    win.more:SetWidth(4)

    win.hints = {}
    for i, k in ipairs(HINTS) do
        local b = CreateFrame("Button", nil, box)
        b:SetSize((WIDE - 24) / 4 - 6, 36)
        b:SetPoint("BOTTOMLEFT", 12 + (i - 1) * (WIDE - 24) / 4, 8)
        b.back = b:CreateTexture(nil, "BACKGROUND")
        b.back:SetAllPoints()
        b.back:SetColorTexture(.2, .17, .13)
        b.text = PN.Text(b, 14, "CENTER")
        b.text:SetPoint("CENTER")
        b:SetScript("OnClick", function() V.Press(k) end)
        win.hints[k] = b
    end

    -- the line shown while the counter is being moved
    local move = CreateFrame("Frame", nil, win)
    win.move = move
    move:SetSize(560, 84)
    move:SetPoint("BOTTOM", 0, 150)
    move:EnableMouse(true)
    PN.Plate(move, .95)
    move.text = PN.Text(move, 16, "CENTER")
    move.text:SetPoint("TOP", 0, -12)
    move.text:SetText("Двигайте счётчик крестовиной или пальцем")
    for i, k in ipairs({ "a", "b" }) do
        local b = CreateFrame("Button", nil, move)
        b:SetSize(200, 34)
        b:SetPoint("BOTTOM", i == 1 and -110 or 110, 8)
        b.back = b:CreateTexture(nil, "BACKGROUND")
        b.back:SetAllPoints()
        b.back:SetColorTexture(.2, .17, .13)
        b.text = PN.Text(b, 15, "CENTER", PN.GOLD, true)
        b.text:SetPoint("CENTER")
        b.text:SetText(keyName(k) .. (k == "a" and "  Сохранить" or "  Отмена"))
        b:SetScript("OnClick", function() V.Press(k) end)
    end
    move:Hide()

    local function propagate(on)
        if not InCombatLockdown() then win:SetPropagateKeyboardInput(on) end
    end
    local held, wait
    win:SetScript("OnGamePadButtonDown", function(_, button)
        local k = OURS[button]
        propagate(not k)
        if not k then return end
        held, wait = (k == "up" or k == "down" or (V.moving and (k == "left" or k == "right"))) and k or nil, .4
        PN.Safe(V.Press, k)
    end)
    win:SetScript("OnGamePadButtonUp", function() held = nil end)
    win:SetScript("OnUpdate", function(_, dt)
        if not held then return end
        wait = wait - dt
        if wait <= 0 then wait = .09 PN.Safe(V.Press, held) end
    end)
    win:SetScript("OnHide", function()
        held = nil
        if V.moving then V.EndMove(false) end
    end)
    win:EnableGamePadButton(true)
end

local function hint(k, text)
    local b = win.hints[k]
    b:SetShown(text ~= nil)
    if text then b.text:SetText("|cffedbd5c" .. keyName(k) .. "|r  " .. text) end
end
function V.Paint()
    if not win or not win:IsShown() or V.moving then return end
    V.who = nil
    local rows = V.Rows()
    V.list = rows
    V.sel = math.max(1, math.min(V.sel, #rows))
    if rows[V.sel] and rows[V.sel].head then V.sel = math.min(V.sel + 1, #rows) end
    -- the settings have no title lines, so one row more fits
    local tab = TABS[V.tab]
    local set = tab.settings
    -- the settings have no lines over the list, gathering one: what is gathered
    local top = set and -56 or tab.gather and -104 or -132
    local fit = set and SHOWN + 1 or SHOWN
    if V.sel > V.off + fit then V.off = V.sel - fit end
    if V.sel <= V.off then V.off = V.sel - 1 end
    if V.off == 1 and rows[1].head then V.off = 0 end
    V.off = math.max(0, math.min(V.off, #rows - fit))

    win.lb.text:SetText(keyName("lb"))
    win.rb.text:SetText(keyName("rb"))
    for i, b in ipairs(win.tabs) do
        local c = i == V.tab and PN.GOLD or PN.MUTED
        b.text:SetTextColor(c[1], c[2], c[3])
        b.line:SetShown(i == V.tab)
    end
    local f = V.fights[V.at]
    win.fight:SetShown(not set)
    win.fight:SetText(V.all and "Всё время" or f and f.name .. (f.sec and ", " .. PN.Clock(f.sec) or "") or "Боёв ещё не было")
    win.older:SetShown(not set and not V.all and V.at < #V.fights)
    win.newer:SetShown(not set and not V.all and V.at > 1)
    win.older.text:SetText(tab.farm and "< эта сессия" or "< бой раньше")
    win.newer.text:SetText(tab.farm and "мои места >" or "бой позже >")
    if tab.farm then
        local why = P.WHY[F.Paused() or ""]
        win.older:SetShown(V.places)
        win.newer:SetShown(not V.places)
        win.fight:SetText(V.places and "Где фармили" or "Сессия, " .. F.Clock(F.Active()) .. (why and " (" .. why .. ")" or ""))
    end
    if tab.gather then
        local now, before, after = GH.Head()
        win.older:SetShown(before ~= nil and not GH.pick)
        win.newer:SetShown(after ~= nil and not GH.pick)
        win.older.text:SetText("< " .. (before or ""))
        win.newer.text:SetText((after or "") .. " >")
        win.fight:SetText(GH.pick and "Что собирать на круге" or now)
    end
    local t = not set and V.title or {}
    win.title:SetText(t[1] or "")
    win.place:SetText(t[2] or "")
    win.total:SetText(t[3] or "")
    win.empty:SetText(V.empty or "")

    for i, r in ipairs(win.rows) do
        local d = i <= fit and rows[V.off + i]
        r:SetShown(d and true or false)
        if d then
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 12, top - (i - 1) * ROW)
            local on = V.off + i == V.sel
            if d.head then r.back:SetColorTexture(0, 0, 0, 0)
            elseif on then r.back:SetColorTexture(.34, .26, .13)
            else r.back:SetColorTexture(.15, .13, .11) end
            r.mark:SetShown(on and not d.head)
            r.icon:SetShown(d.icon ~= nil)
            if d.icon then r.icon:SetTexture(d.icon) end
            local cr, cg, cb = PN.ClassColor(d.class)
            if d.color then cr, cg, cb = unpack(d.color) end
            r.fill:SetShown(d.fill ~= nil)
            r.fill:SetColorTexture(cr, cg, cb)
            r.fill:SetWidth(math.max(1, (WIDE - 24) * math.min(1, d.fill or 0)))
            r.share:SetText(d.share or "")
            r.amount:SetText(d.amount or d.right or "")
            r.amount:ClearAllPoints()
            if d.share then r.amount:SetPoint("RIGHT", r.share, "LEFT", -6, 0) else r.amount:SetPoint("RIGHT", -14, 0) end
            local x, two = d.icon and 66 or 16, (d.sub or "") ~= ""
            r.name:ClearAllPoints()
            r.name:SetPoint("LEFT", x, two and 10 or 0)
            r.name:SetPoint("RIGHT", r.amount, "LEFT", -10, two and 10 or 0)
            r.name:SetText(d.name)
            local c = (d.me or d.head) and PN.GOLD or d.dim and PN.MUTED or PN.TEXT
            r.name:SetTextColor(c[1], c[2], c[3])
            r.sub:ClearAllPoints()
            r.sub:SetPoint("LEFT", x, -11)
            r.sub:SetPoint("RIGHT", r.amount, "LEFT", -10, -11)
            r.sub:SetText(d.sub or "")
        end
    end
    win.more:SetShown(#rows > fit)
    if #rows > fit then
        local room = fit * ROW - 4
        win.more:ClearAllPoints()
        win.more:SetPoint("TOPRIGHT", -4, top - room * V.off / #rows)
        win.more:SetHeight(room * fit / #rows)
    end

    local now = rows[V.sel]
    hint("a", set and "Изменить" or now and now.player and "Разбор" or nil)
    hint("x", not set and (V.all and "По боям" or "Всё время") or nil)
    hint("y", tab.key and (PN.db.type == tab.key and "Уже на экране" or "На экран") or nil)
    if tab.farm then
        hint("a", now and now.item and (now.how == "forced" and "По аукциону" or "По торговцу") or nil)
        hint("x", V.places and (V.byHour and "По сумме" or "По часу") or F.Paused() and "Продолжить" or "Пауза")
        hint("y", not V.places and (V.sure and "Точно?" or "Новая сессия") or nil)
    end
    if tab.gather then
        hint("a", now and now.a)
        hint("x", not GH.pick and (GH.ByGold() and "Сначала навык" or "Сначала золото") or nil)
        hint("y", now and now.look and "На карте" or nil)
    end
    hint("b", (V.player or tab.gather and GH.pick) and "Назад" or "Закрыть")
    if V.say then PN.Say(V.say) V.say = nil end
end

---------------------------------------------------------------------------
function V.Tab(i)
    V.tab = (i - 1) % #TABS + 1
    V.sel, V.off, V.player, V.sure, GH.pick = 1, 0, nil, nil, nil
    V.Paint()
end
local function step(dir)
    local rows, at = V.list or {}, V.sel
    repeat at = at + dir until not rows[at] or not rows[at].head
    if rows[at] then V.sel = at elseif dir < 0 then V.off = 0 end
    V.Paint()
end
function V.FarmPress(k, now)
    local sure = V.sure
    V.sure = nil
    if k == "left" or k == "right" then
        if (k == "right") ~= (V.places or false) then V.places, V.sel, V.off = k == "right", 1, 0 end
    elseif k == "x" then
        if V.places then V.byHour, V.sel, V.off = not V.byHour, 1, 0 else F.TogglePause() end
    elseif k == "a" then
        if now and now.item then F.ToggleVendor(now.item) end
    elseif k == "y" and not V.places then
        -- the session before stays in the places
        if sure then F.Start(nil, true) P.fresh = nil P.Draw() else V.sure = true end
    end
    V.Paint()
end
function V.GatherPress(k, now)
    if k == "left" or k == "right" then
        if not GH.pick then GH.StepKind(k == "left" and -1 or 1) V.sel, V.off = 1, 0 end
    elseif k == "x" then
        if not GH.pick then GH.StepMode() V.sel, V.off = 1, 0 end
    elseif k == "y" then
        -- the game's map takes the pad, so our window steps aside
        if now and now.look then win:Hide() return now.look() end
    elseif k == "a" and now and now.press then
        local back = V.sel
        local ok = now.press()
        if now.close and ok ~= false then return win:Hide() end
        if now.into then V.back, V.sel, V.off = back, 1, 0 end
    end
    V.Paint()
end
function V.Press(k)
    if not win or not win:IsShown() then return end
    if V.moving then return V.Move(k) end
    if k ~= "y" then V.sure = nil end   -- another press takes the question back
    local tab = TABS[V.tab]
    local now = V.list and V.list[V.sel]
    if k == "lb" then V.Tab(V.tab - 1)
    elseif k == "rb" then V.Tab(V.tab + 1)
    elseif k == "up" then step(-1)
    elseif k == "down" then step(1)
    elseif k == "b" then
        if tab.gather and GH.pick then GH.pick, V.sel, V.off = nil, V.back or 1, 0 V.Paint()
        elseif V.player then V.player, V.sel, V.off = nil, V.back or 1, 0 V.Paint() else win:Hide() end
    elseif tab.farm then
        V.FarmPress(k, now)
    elseif tab.gather then
        V.GatherPress(k, now)
    elseif tab.settings then
        if now and (k == "a" or k == "left" or k == "right") then
            -- left and right change a value; a row that does something waits for A
            if k == "a" or now.right ~= "" and not now.set.when then
                now.set[3](k == "left" and -1 or k == "right" and 1 or nil)
            end
            V.Paint()
        end
    elseif k == "left" or k == "right" then
        if V.all then return end
        local at = V.at + (k == "left" and 1 or -1)
        if V.fights[at] then V.at, V.sel, V.off, V.player = at, 1, 0, nil V.Paint() end
    elseif k == "a" then
        if now and now.player then V.player, V.back, V.sel, V.off = now.player.guid, V.sel, 1, 0 V.Paint() end
    elseif k == "x" then V.all, V.sel, V.off, V.player = not V.all, 1, 0, nil V.Paint()
    elseif k == "y" and tab.key then
        PN.db.type = tab.key
        redraw()
        V.Paint()
    end
end

---------------------------------------------------------------------------
-- Moving the counter, the farm plate or the strip of consumables
local MOVES = {
    meter = { x = "x", y = "y", where = "where", auto = "chat", size = "plate", wide = M.W * M.BASE, high = M.H * M.BASE,
        text = "Двигайте счётчик крестовиной или пальцем", frame = function() return M.f end, place = M.Place, draw = redraw },
    farm = { x = "farmX", y = "farmY", where = "farmWhere", auto = "bags", size = "farmSize", wide = P.WIDE, high = P.HIGH,
        text = "Двигайте плашку фарма крестовиной или пальцем", frame = function() return P.f end, place = P.Place, draw = P.Draw },
    gather = { x = "gatherX", y = "gatherY", where = "gatherWhere", auto = "bags", size = "gatherSize", wide = GP.WIDE, high = GP.HIGH,
        text = "Двигайте плашку сбора крестовиной или пальцем", frame = function() return GP.f end, place = GP.Place, draw = GP.Draw },
    strip = { x = "stripX", y = "stripY", where = "stripWhere", auto = "bar", size = "stripSize", wide = S.CELL, high = S.HIGH,
        text = "Двигайте полоску расходников крестовиной или пальцем", frame = function() return S.f end, place = S.Place, draw = S.Draw,
        -- its place is that of the first icon, at the right end of the lowest row
        read = function(f, k) return f:GetRight() * k - S.HIGH * k, UIParent:GetHeight() - f:GetBottom() * k - S.HIGH * k end },
}
function V.StartMove(kind)
    if InCombatLockdown() then return end
    local m = MOVES[kind]
    V.was = { PN.db[m.x], PN.db[m.y] }
    if PN.db[m.where] ~= "own" then PN.db[m.x], PN.db[m.y] = m.place() end
    V.moving, M.moving, P.moving, S.moving, GP.moving = m, kind == "meter" or nil, kind == "farm" or nil, kind == "strip" or nil, kind == "gather" or nil
    win.box:Hide()
    win.move.text:SetText(m.text)
    win.move:Show()
    m.draw()
    local f = m.frame()
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function() if V.moving == m then f:StartMoving() end end)
    f:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        if f.SetUserPlaced then f:SetUserPlaced(false) end
        if V.moving ~= m then return m.draw() end
        local k = f:GetScale()
        local x, y
        if m.read then x, y = m.read(f, k) else x, y = (f:GetLeft() or 0) * k, UIParent:GetHeight() - (f:GetTop() or 0) * k end
        PN.db[m.x], PN.db[m.y] = math.floor(x + .5), math.floor(y + .5)
        V.Keep(m)
        m.draw()
    end)
end
function V.EndMove(save)
    local m = V.moving
    V.moving, M.moving, P.moving, S.moving, GP.moving = nil, nil, nil, nil, nil
    if save then PN.db[m.where] = "own" else PN.db[m.x], PN.db[m.y] = V.was[1], V.was[2] end
    win.move:Hide()
    win.box:Show()
    m.draw()
    V.Paint()
end
-- Never past the edge of the screen
function V.Keep(m)
    local k = PN.db[m.size] / 100
    PN.db[m.x] = math.max(0, math.min(UIParent:GetWidth() - m.wide * k, PN.db[m.x]))
    PN.db[m.y] = math.max(0, math.min(UIParent:GetHeight() - m.high * k, PN.db[m.y]))
end
local STEP = { up = { 0, -10 }, down = { 0, 10 }, left = { -10, 0 }, right = { 10, 0 } }
function V.Move(k)
    if k == "a" or k == "b" then return V.EndMove(k == "a") end
    local d, m = STEP[k], V.moving
    if not d then return end
    PN.db[m.x], PN.db[m.y] = PN.db[m.x] + d[1], PN.db[m.y] + d[2]
    V.Keep(m)
    m.draw()
end

-- The same four in Pocket GUI's editor, when it has one for others. The places stay ours, so they are the same without it.
local SHARED = {
    { "meter", "Счётчик урона", "Interface\\Icons\\Ability_DualWield", "meter" },
    { "farm", "Фарм", F.GOLD_ICON, "farmOn" },
    { "gather", "Сбор", "Interface\\Icons\\INV_Misc_Herb_07", "gatherOn" },
    { "strip", "Расходники", "Interface\\Icons\\INV_Potion_60", "strip" },
}
-- How far the strip's row reaches left of its first icon
local function reach(m) return m == MOVES.strip and (PN.db.stripRow - 1) * S.CELL * PN.db.stripSize / 100 or 0 end
function V.Share()
    for _, s in ipairs(SHARED) do
        local m = MOVES[s[1]]
        PN.GUI("Place", { key = "PocketNeats:" .. s[1], addon = "Pocket Neats", title = s[2], icon = s[3], min = .8, max = 2,
            box = function()
                if not PN.db[s[4]] then return end
                local x, y, k, left = PN.db[m.x], PN.db[m.y], PN.db[m.size] / 100, reach(m)
                if PN.db[m.where] ~= "own" then x, y = m.place() end
                return x - left, y, m.wide * k + left, m.high * k
            end,
            scale = function() return PN.db[m.size] / 100 end,
            moved = function() return PN.db[m.where] == "own" end,
            move = function(x, y, scale)
                x, y, scale = PN.Num(x), PN.Num(y), PN.Num(scale)
                if not x or not y or V.moving or InCombatLockdown() then return end
                if scale then PN.db[m.size] = math.floor(math.max(.8, math.min(2, scale)) * 100 + .5) end
                PN.db[m.where], PN.db[m.x], PN.db[m.y] = "own", math.floor(x + reach(m) + .5), math.floor(y + .5)
                V.Keep(m)
                m.draw()
            end,
            reset = function()
                if V.moving or InCombatLockdown() then return end
                PN.db[m.where], PN.db[m.size] = m.auto, 100
                m.draw()
            end })
    end
end
PN.On("PLAYER_LOGIN", V.Share)

---------------------------------------------------------------------------
function V.Open(tab)
    V.Build()
    V.fights = D.Fights(5)
    V.at, V.sel, V.off, V.player, V.all, V.places, V.sure, GH.pick = 1, 1, 0, nil, false, false, nil, nil
    if tab then V.tab = tab end
    win:Show()
    win.box:Show()
    V.Paint()
end
-- A fight ended or its numbers came: the list of fights is new, the fight looked at stays
function V.Changed()
    if not win or not win:IsShown() then return end
    local id = V.fights[V.at] and V.fights[V.at].id
    V.fights, V.at = D.Fights(5), 1
    for i, f in ipairs(V.fights) do if f.id == id then V.at = i end end
    V.Paint()
end
function PN.Toggle(tab)
    if not PN.db then return end
    if PN.InCombat() then
        if win and win:IsShown() then win:Hide() end
        return M.ToggleBig()
    end
    if win and win:IsShown() then win:Hide() return end
    V.Open(tab)
end
PN.On("PLAYER_REGEN_DISABLED", function() if win and win:IsShown() then win:Hide() end end)

-- The plate, /pn farm and its key: the farm page, or away again. A fight has its own things to do.
function PN.Farm.Toggle() PocketNeats_Farm() end
function PocketNeats_Farm()
    if not PN.db or PN.InCombat() then return end
    if win and win:IsShown() then
        if V.moving then return end
        if V.tab == V.FARM then win:Hide() else V.Tab(V.FARM) end
        return
    end
    V.Open(V.FARM)
end
-- The gathering plate and /pn сбор: its page, or away again
function PocketNeats_GatherPage()
    if not PN.db or PN.InCombat() then return end
    if win and win:IsShown() then
        if V.moving then return end
        if V.tab == V.GATHER then win:Hide() else V.Tab(V.GATHER) end
        return
    end
    V.Open(V.GATHER)
end
function PocketNeats_Toggle() PN.Toggle() end
BINDING_HEADER_POCKETNEATS = "Pocket Neats"
BINDING_NAME_POCKETNEATS_TOGGLE = "Открыть счётчик боя"
BINDING_NAME_POCKETNEATS_FARM = "Открыть фарм"
BINDING_NAME_POCKETNEATS_GATHER = "Сбор: вести по кругу или закончить"
_G["BINDING_NAME_CLICK PocketNeatsNext:LeftButton"] = "Следующий расходник"
local function command(text)
    text = (text or ""):lower():match("^%s*(.-)%s*$")
    if text == "set" or text == "настройки" then PN.Toggle(V.SETTINGS_TAB)
    elseif text == "farm" or text == "фарм" then PocketNeats_Farm()
    elseif text == "gather" or text == "сбор" then PocketNeats_GatherPage()
    elseif text == "test" or text == "пример" then N.Sample()
    else PN.Toggle() end
end
-- With the game's gamepad interface no command of ours: the chat box runs it and closes in the same breath, and the
-- game then blocks its own calls for the pad until a /reload. Only while the counter, the way in by a tap, is on.
function V.PadStyle()
    local kind = Enum and Enum.InputDeviceInterfaceType
    local style = C_InputInterfaceStyle and C_InputInterfaceStyle.GetCurrentStyle
    return kind and kind.Gamepad and style and style() == kind.Gamepad or false
end
function V.Commands()
    if SLASH_POCKETNEATS1 or V.PadStyle() and not (PN.db and not PN.db.meter) then return end
    SLASH_POCKETNEATS1, SLASH_POCKETNEATS2 = "/pn", "/neats"
    SlashCmdList.POCKETNEATS = command
end
V.Commands()
PN.On("PLAYER_LOGIN", V.Commands)
