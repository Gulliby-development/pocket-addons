local _, ns = ...
-- The tab "Чистка": Gulli-QuestCleaner for a pad. First what to clean, then the whole list with ticks;
-- nothing goes before OK there. The rules are CleanCore.lua.

local S, C, L = {}, ns.CleanCore, ns.CleanTexts
ns.Clean = S
S.title, S.empty = "Чистка", ""

local I = "Interface\\Icons\\"
local GRAY, GOLD, GREEN, RED = "|cff9a9a9a", "|cffe0b050", "|cff60d060", "|cffff6050"
local plan -- the list being looked at; nil: the settings
local note, count, busy, shownAt = "", nil, false, 0
local total = { quests = 0, items = 0 }
local runs = 0

local function gulli() return C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Gulli-QuestCleaner") or false end
local function on(key)
    local d = ns.db.clean
    if key == "zoneOnly" then return d.zoneOnly == true end
    if key == "keepGroup" and d.keepGroup == nil then return d.keepElite ~= false end
    return d[key] ~= false
end
function S.Level()
    return ns.cdb.clean.level or math.max(1, (UnitLevel("player") or 1) - 10)
end
local function setLevel(n)
    ns.cdb.clean.level = math.max(1, math.min(99, n))
    count, note = nil, ""
    ns.Refresh()
end
local function zone() return GetRealZoneText and GetRealZoneText() or "" end
local function size(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end

---- The plan --------------------------------------------------------------------------------------
local function make(only)
    local where = only or on("zoneOnly") and zone() or nil
    local level = S.Level()
    local p = { quests = on("quests") and C.PlanQuests(level, { zone = where }) or {}, items = {}, future = {} }
    if on("items") then p.items, p.future = C.PlanItems(p.quests, level) end
    return p
end
local function going(p)
    local q, i = 0, 0
    for _, x in ipairs(p.quests) do if x.checked then q = q + 1 end end
    for _, x in ipairs(p.items) do if C.ItemGoes(x) then i = i + 1 end end
    return q, i
end
local function futureText(p) return #p.future > 0 and ("Оставлено для заданий, которые ещё можно взять: %d."):format(#p.future) or "" end

function S.Start(only)
    if InCombatLockdown() then return ns.Print(L.IN_COMBAT) end
    runs, busy = runs + 1, false
    ns.cdb.clean.level = S.Level()
    local p = make(only)
    total.quests, total.items = 0, 0
    if #p.quests + #p.items == 0 then
        plan, note = nil, "Чистить нечего. " .. futureText(p)
    else
        plan, shownAt = p, GetTime()
        local n = C.ToDelete(p.items)
        note = n > 1 and ("Предметы удаляются по одному: X жать %d раз."):format(n) or futureText(p)
        ns.ChooseRow(nil)
    end
    ns.Refresh()
end
local function leave(text)
    runs, busy, plan, count = runs + 1, false, nil, nil
    note = text or ""
    ns.ChooseRow(nil)
    ns.Refresh()
end

function S.Go()
    if not plan or busy then return end
    -- The press that made the list must not empty the bags when it comes twice.
    if GetTime() - shownAt < .8 then return end
    if InCombatLockdown() then return ns.Print(L.IN_COMBAT) end
    for _, it in ipairs(plan.items) do if not it.checked then ns.db.clean.keep[it.itemID] = true end end
    for _, q in ipairs(plan.quests) do if not q.checked then ns.db.clean.keepQuests[q.questID] = q.title end end
    local q0, i0 = C.Leftover(plan.quests, plan.items)
    local gone, _, sold = C.Run(plan.quests, plan.items)
    busy, runs = true, runs + 1
    local mine = runs
    ns.Refresh()
    -- The game confirms a moment later; then what it refused is still there.
    C_Timer.After(gone + sold > 0 and 1 or .5, function()
        if mine ~= runs or not plan then return end
        busy = false
        local q, i = C.Leftover(plan.quests, plan.items)
        total.quests, total.items = total.quests + #q0 - #q, total.items + #i0 - #i
        if #q + #i == 0 then
            local done = ("Готово: брошено заданий %d, убрано стопок %d."):format(total.quests, total.items)
            ns.Print(done)
            return leave(done)
        end
        plan.quests, plan.items = q, i
        local n = C.ToDelete(i)
        note = #q == 0 and n > 0 and ("Удалено. Осталось предметов: %d, жми X ещё."):format(n) or ("Осталось %d. Нажми X ещё раз."):format(#q + #i)
        ns.Refresh()
    end)
end

---- The settings --------------------------------------------------------------------------------------
local SWITCH = {
    { "zoneOnly", "Только моя зона", "INV_Misc_Map_01", "Бросает только задания зоны, где ты сейчас стоишь." },
    { "quests", "Бросать задания", "INV_Misc_Book_08", "Задания уровня, что выбран выше, и ниже." },
    { "items", "Убирать ненужные предметы заданий", "INV_Misc_Bag_10_Green", "Предметы заданий, которые больше ни одному заданию не нужны. У торговца продаёт, у банка чистит и банк." },
    { "offerFailed", "Проваленные задания", "Ability_Creature_Cursed_02", "Бросает их на любом уровне: сдать такое уже нельзя." },
    { "keepComplete", "Оставлять выполненные", "INV_Misc_Book_09", "Готовое к сдаче задание не трогает." },
    { "keepClass", "Оставлять классовые", "INV_Misc_Note_01", "Задания твоего класса не трогает." },
    { "keepDungeon", "Оставлять подземелья и рейды", "INV_Misc_Key_03", "Задания подземелий и рейдов не трогает." },
    { "keepElite", "Оставлять элитные", "INV_Misc_Head_Dragon_01", "Элитные задания не трогает." },
    { "keepGroup", "Оставлять групповые", "INV_Misc_GroupLooking", "Задания для группы не трогает." },
    { "tooltip", "Объяснять в подсказке", "INV_Scroll_03", "В подсказке предмета задания пишет, для какого задания он нужен или что не нужен никому." },
}
local PRESET = {
    { "серые", function() return C.GrayLevel() end },
    { "зелёные", function() return C.GreenLevel() end },
    { "все до моего уровня", function() return UnitLevel("player") or 1 end },
}
local function settings()
    local out, d = {}, ns.db.clean
    out[1] = { name = "level", icon = I .. "Spell_Holy_BorrowedTime", title = "Уровень заданий", text = "и ниже", right = GOLD .. S.Level() .. "|r",
        detail = "Задания этого уровня и ниже идут на чистку. Влево и вправо на крестовине меняет уровень." }
    local which
    for _, p in ipairs(PRESET) do if math.max(1, p[2]()) == S.Level() then which = p[1] break end end
    out[2] = { name = "preset", icon = I .. "INV_Misc_QuestionMark", title = "Подобрать уровень", right = which or "свой",
        detail = ("Серые: до %d. Зелёные: до %d. A переключает."):format(C.GrayLevel(), C.GreenLevel()) }
    for _, s in ipairs(SWITCH) do
        local yes = on(s[1])
        local tip = s[4]
        if s[1] == "tooltip" and gulli() then tip = "Это уже делает Gulli Quest Cleaner, поэтому здесь молчу." end
        out[#out + 1] = { name = s[1], switch = s[1], icon = I .. s[3], title = s[2], text = s[1] == "zoneOnly" and yes and zone() or "",
            right = yes and GREEN .. "да|r" or "нет", detail = tip, dim = not yes }
    end
    local last = ns.cdb.clean.last
    out[#out + 1] = { name = "last", icon = I .. "INV_Misc_PocketWatch_01", title = "Последняя чистка",
        right = last and ("%d и %d"):format(#last.quests, #last.items) or "-",
        detail = last and ("Заданий %d, предметов %d. A пишет в чат, что ушло и где взять задания снова."):format(#last.quests, #last.items)
            or "Этот персонаж ещё ничего не чистил." }
    local a, b = size(d.keepQuests), size(d.keep)
    out[#out + 1] = { name = "kept", icon = I .. "INV_Misc_Key_14", title = "Отложенные навсегда", right = ("%d и %d"):format(a, b),
        detail = ("Заданий %d, предметов %d: с них ты снял выбор, поэтому больше их не предлагаю. A забывает этот список."):format(a, b) }
    return out
end
function S.PrintLast()
    local last = ns.cdb.clean.last
    if not last then return ns.Print("этот персонаж ещё ничего не чистил") end
    ns.Print(("последняя чистка: заданий %d, предметов %d"):format(#last.quests, #last.items))
    for i, t in ipairs(last.quests) do
        local where = last.where and last.where[i]
        print("  " .. t .. (where and GRAY .. " взять снова: " .. where .. "|r" or ""))
    end
    for _, t in ipairs(last.items) do print("  " .. t) end
end
function S.Forget()
    ns.db.clean.keep, ns.db.clean.keepQuests = {}, {}
    count, note = nil, "Список отложенного очищен."
    ns.Refresh()
end

---- The list -------------------------------------------------------------------------------------------
local function mark(yes) return yes and RED .. "убрать|r" or GREEN .. "оставить|r" end
local function itemRow(it)
    local held = it.checked and not C.ItemGoes(it)
    return { name = ("i:%d:%d"):format(it.bag, it.slot), item = it, icon = it.icon, title = it.name, count = it.count > 1 and it.count or nil,
        text = (it.bank and "в банке" or "предмет"), right = mark(C.ItemGoes(it)), dim = not C.ItemGoes(it),
        detail = held and "Останется: его задание остаётся." or ("Предмет: " .. (L[it.why] or "") .. ".") }
end
local function planned()
    local out, put = {}, {}
    for _, z in ipairs(C.Zones(plan.quests)) do
        local n = 0
        for _, q in ipairs(z.quests) do if q.checked then n = n + 1 end end
        out[#out + 1] = { name = "z:" .. z.name, zone = z, title = GOLD .. (z.name ~= "" and z.name or "?") .. "|r", right = ("%d из %d"):format(n, #z.quests),
            detail = "A отмечает или снимает все задания зоны." }
        for _, q in ipairs(z.quests) do
            local tag = q.warn and L[q.warn]
            out[#out + 1] = { name = "q:" .. q.questID, quest = q, icon = I .. "INV_Misc_Book_08", title = ("[%d] %s"):format(q.level, q.title),
                text = tag or "", right = mark(q.checked), dim = not q.checked,
                detail = (q.warn == "TAG_ITEM" and "Начато предметом: взять снова будет трудно. " or q.warn == "TAG_CHAIN" and "Часть цепочки. " or q.warn and "Провалено, сдать нельзя. " or "")
                    .. (C.WhereToTake(q.questID) and "Взять снова: " .. C.WhereToTake(q.questID) .. "." or "") }
            for _, it in ipairs(plan.items) do
                if not put[it] and it.links and it.links[1] == q then put[it] = true out[#out + 1] = itemRow(it) end
            end
        end
    end
    local head
    for _, it in ipairs(plan.items) do
        if not put[it] then
            if not head then
                head = true
                out[#out + 1] = { name = "z:#", orphans = true, title = GOLD .. "Без задания|r", detail = "Предметы, которые не нужны ни одному заданию в журнале." }
            end
            out[#out + 1] = itemRow(it)
        end
    end
    return out
end
function S.List() return plan and planned() or settings() end

---- The pad --------------------------------------------------------------------------------------------
function S.A(v)
    if not v or busy then return end
    if v.quest then v.quest.checked = not v.quest.checked
    elseif v.item then v.item.checked = not v.item.checked
    elseif v.zone then
        local all = true
        for _, q in ipairs(v.zone.quests) do all = all and q.checked end
        for _, q in ipairs(v.zone.quests) do q.checked = not all end
    elseif v.orphans then
        local all = true
        for _, it in ipairs(plan.items) do if #(it.links or {}) == 0 then all = all and it.checked end end
        for _, it in ipairs(plan.items) do if #(it.links or {}) == 0 then it.checked = not all end end
    elseif v.switch then
        ns.db.clean[v.switch] = not on(v.switch)
        count, note = nil, ""
    elseif v.name == "level" then return setLevel(S.Level() + 1)
    elseif v.name == "preset" then
        local at = 0
        for i, p in ipairs(PRESET) do if math.max(1, p[2]()) == S.Level() then at = i end end
        return setLevel(PRESET[at % #PRESET + 1][2]())
    elseif v.name == "last" then S.PrintLast()
    elseif v.name == "kept" then return S.Forget() end
    ns.Refresh()
end
function S.X() if plan then S.Go() else S.Start() end end
function S.Y(v) if not plan and v and v.name == "level" then setLevel(S.Level() - 1) end end
-- Left and right change the level on its row; everywhere else they turn the tabs.
function S.Side(by, v)
    if plan or not v or v.name ~= "level" then return false end
    setLevel(S.Level() + by)
end
function S.Back()
    if not plan then return false end
    leave()
    return true
end
function S.Shown() plan, note, count, busy, runs = nil, "", nil, false, runs + 1 end

function S.Hints(v)
    if plan then
        if busy then return { b = "Назад" } end
        local a = v and (v.zone and "Вся зона" or v.orphans and "Все" or (v.quest or v.item).checked and "Оставить" or "Убрать")
        return { a = a, x = "OK, убрать", b = "Назад" }
    end
    if not v then return { x = "Показать, что уйдёт" } end
    local a = v.switch and (on(v.switch) and "Выключить" or "Включить") or v.name == "level" and "+1" or v.name == "preset" and "Сменить"
        or v.name == "last" and "В чат" or "Забыть"
    return { a = a, x = "Показать, что уйдёт", y = v.name == "level" and "-1" or nil }
end
function S.Status()
    if plan then
        if busy then return "Убираю..." end
        local q, i = going(plan)
        if note ~= "" then return ("Заданий %d, предметов %d. %s"):format(q, i, note) end
        local free, bags = ns.FreeSlots(), 0
        for _, it in ipairs(plan.items) do if C.ItemGoes(it) and not it.bank then bags = bags + 1 end end
        local log = #C.Quests()
        return ("Журнал: %d » %d из %d. Свободно в сумках: %d » %d."):format(log, log - q, C.MaxQuests(), free, free + bags)
    end
    if note ~= "" then return note end
    if not count then count = { going(make()) } end
    return ("Уйдёт: заданий %d, предметов %d. Сначала покажу список."):format(count[1], count[2])
end

---- What changes under us ----------------------------------------------------------------------------------
local function old() C.verdicts, count = nil, nil end
for _, e in ipairs({ "QUEST_LOG_UPDATE", "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP", "ZONE_CHANGED_NEW_AREA", "MERCHANT_SHOW", "MERCHANT_CLOSED" }) do ns.On(e, old) end
ns.On("BANKFRAME_OPENED", function() C.atBank = true old() end)
ns.On("BANKFRAME_CLOSED", function() C.atBank = false old() end)
ns.On("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", function(kind)
    local t = Enum and Enum.PlayerInteractionType
    if t and (kind == t.Banker or kind == t.CharacterBanker) then C.atBank = false old() end
end)
ns.On("QUEST_ACCEPTED", function() ns.Later("cleanhint", 1, function() if not gulli() then C.LogHint() end end) end)

---- The item's tooltip ---------------------------------------------------------------------------------------
function S.TipLine(id)
    if not (ns.db and ns.db.clean) or not on("tooltip") or gulli() or not id or ns.Secret(id) then return nil end
    local v = C.ItemVerdict(id, C_Item.GetItemNameByID and C_Item.GetItemNameByID(id) or (C_Item.GetItemInfo(id)))
    if not v then return nil end
    local good = v[1] ~= "TT_OFFER"
    local text = v[2] and L[v[1]]:format(v[2]) or L[v[1]]
    if v[1] == "WHY_AUCTION" then text = "Чистка: заданию не нужен, " .. text end
    return text, good and .38 or 1, good and .82 or .75, good and .38 or .3
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tip, d)
        if tip ~= GameTooltip or not d then return end
        local ok, text, r, g, b = pcall(S.TipLine, d.id)
        if ok and text then tip:AddLine(text, r, g, b, true) end
    end)
end

function PocketHelper_Clean() if ns.window and ns.window:IsShown() then ns.Close() else ns.OpenOn("Clean") end end
BINDING_NAME_POCKETHELPER_CLEAN = "Чистка заданий и предметов"
