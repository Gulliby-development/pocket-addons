local _, ns = ...
-- What the addon does by itself, one row each. A thing another addon already does here steps back
-- by itself; the player can still ask for it ("on") or switch it off.

local A = {}
ns.Auto = A

---- Who else does it ---------------------------------------------------------------------------
local function loaded(name) return C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(name) and true or false end
local function any(...)
    local names = { ... }
    return function() for _, n in ipairs(names) do if loaded(n) then return n end end end
end
local function dig(t, ...)
    for _, k in ipairs({ ... }) do
        if type(t) ~= "table" then return nil end
        t = t[k]
    end
    return t
end
-- EllesmereUI keeps its account settings in one table; `unset` is what a missing one means there.
local function eui(key, unset)
    return function()
        if type(EllesmereUIDB) ~= "table" or not loaded("EllesmereUIQoL") then return nil end
        local v = EllesmereUIDB[key]
        if v == nil then v = unset end
        return v and "EllesmereUI" or nil
    end
end
local function euiQuests()
    local q = dig(_G._EQT_DB, "profile", "questTracker")
    return type(q) == "table" and q.enabled ~= false and (q.autoAccept or q.autoTurnIn) and "EllesmereUI" or nil
end
local function rxp(key)
    return function() return dig(_G.RXP, "settings", "profile", key) == true and "RestedXP" or nil end
end
-- Polestar, the free guide: it is only asked through its own Get. Its Lite mode does none of this.
local function polestar(...)
    local keys = { ... }
    return function()
        local p = _G.Polestar
        if type(p) ~= "table" or type(p.Get) ~= "function" then return nil end
        if type(p.LiteMode) == "function" and p.LiteMode() then return nil end
        for _, key in ipairs(keys) do if p.Get(key) == true then return "Polestar" end end
    end
end
local function euiRolls()
    local get = dig(_G.EllesmereUI, "_LootRolls", "AutoConfirmActive")
    if type(get) ~= "function" then return nil end
    local ok, on = pcall(get)
    return ok and on and "EllesmereUI" or nil
end
local function euiFriends()
    local f = dig(_G._EFR_DB, "profile", "friends")
    return type(f) == "table" and f.enabled ~= false and f.autoAcceptFriendInvites and "EllesmereUI" or nil
end

---- The list -------------------------------------------------------------------------------------
-- setting: an old plain switch of ns.db. char: kept per character. others: who may do it already.
local I = "Interface\\Icons\\"
A.list = {
    { key = "talents", name = "Таланты по билду", char = true, off = true, icon = I .. "Ability_Marksmanship",
        others = { any("LevelTalents", "zTalentPlanner") } },
    { key = "quests", name = "Брать и сдавать задания", icon = I .. "INV_Misc_Book_08",
        tip = "Берёт и сдаёт задания сам. Если наград на выбор несколько, выбираешь ты. Серые, сопровождение, за деньги и с PvP оставляет тебе.",
        others = { euiQuests, rxp("enableQuestAutomation"), polestar("behavior.autoAccept", "behavior.autoTurnin"), any("Gulli-AutoQuest", "AutoTurnIn", "Dialogue") } },
    { key = "starter", name = "Задания из сумок", icon = I .. "INV_Scroll_03",
        tip = "Предмет в сумке начинает задание: сам открывает его и берёт. Серые и сопровождение не трогает.",
        others = { any("AutoTurnIn") } },
    { key = "share", name = "Делиться заданиями", off = true, icon = I .. "INV_Letter_05", tip = "Сам предлагает группе каждое новое задание.",
        others = { any("Gulli-PartyQuests") } },
    { key = "gossip", name = "Проходить разговоры", icon = I .. "INV_Misc_Note_01",
        tip = "Если у персонажа одна реплика и нет заданий, выбирает её сам. В подземельях не трогает.", others = { eui("autoGossip"), polestar("qol.skipGossip") } },
    { key = "train", name = "Учить всё у тренера", icon = I .. "INV_Misc_Book_11",
        tip = "У тренера класса покупает все доступные умения. Профессии и питомцев не трогает.",
        others = { rxp("enableTrainerAutomation") } },
    { key = "uprank", name = "Новые ранги на панели", icon = I .. "Spell_Holy_MagicalSentry",
        tip = "Выучил новый ранг: ставит его на панели вместо прежнего старшего. Младшие ранги, что ты поставил сам, не трогает.",
        others = { function() return dig(EllesmereUIDB, "spellUprank", "enabled") == true and "EllesmereUI" or nil end } },
    { key = "equip", setting = "equip", name = "Надевать улучшения", icon = I .. "INV_Chest_Chain_05",
        tip = "Надевает из сумок то, что лучше надетого: персональное и непривязывающееся. X: какие слоты и как." },
    { key = "boe", setting = "boe", name = "И непривязанные вещи", icon = I .. "INV_Chest_Leather_08",
        tip = "Надевает и зелёное, и синее, что станет персональным. Продать такое потом нельзя. По слотам настраивается на вкладке «Вещи»." },
    { key = "bags", name = "Надевать новые сумки", icon = I .. "INV_Misc_Bag_08",
        tip = "Кладёт найденную сумку в пустую ячейку для сумок.",
        others = { function() return dig(_G.GulliToolkitDB, "tweaks", "autoBags", "on") and "Gulli Toolkit" or nil end } },
    { key = "sell", setting = "sell", name = "Продавать торговцу", icon = I .. "INV_Misc_Coin_02",
        tip = "Продаёт хлам и вещи хуже надетых. Если серое уже продаёт другой аддон, берёт только остальное." },
    { key = "repair", name = "Чинить вещи", icon = I .. "Trade_BlackSmithing", tip = "Чинит всё у торговца, если хватает денег.",
        others = { eui("autoRepair", true), polestar("qol.autoRepair"), any("Gulli-Merchant") } },
    { key = "restock", name = "Покупать припасы", icon = I .. "INV_Drink_05",
        tip = "У торговца пополняет еду, воду, стрелы или пули и реагенты класса. За раз тратит не больше пятой части денег.",
        others = { function() return dig(EllesmereUIDB, "restock", "enabled") == true and "EllesmereUI" or nil end, any("Gulli-Restock") } },
    { key = "space", name = "Кнопка «Сумки полны»", icon = I .. "INV_Misc_Bag_10",
        tip = "Когда места нет, показывает на экране кнопку: одно нажатие выбрасывает самую дешёвую серую вещь." },
    { key = "trade", name = "Столбик под зачарование в трейде", icon = I .. "Trade_Engraving",
        tip = "Справа от трейда показывает надетые вещи: нажатие кладёт вещь в «не будет передано», ещё одно забирает обратно." },
    { key = "mail", name = "Забирать почту", icon = I .. "INV_Letter_15",
        tip = "У ящика сам забирает все деньги и предметы. Письма с наложенным платежом не трогает.", others = { any("Postal", "Gulli-Mail") } },
    { key = "loot", name = "Быстрый сбор добычи", icon = I .. "INV_Box_02", tip = "Забирает всю добычу сразу.",
        others = { eui("quickLoot"), polestar("qol.fastLoot"), any("Gulli-Loot", "SpeedyAutoLoot") } },
    { key = "open", name = "Открывать контейнеры", icon = I .. "INV_Misc_Shell_01", tip = "Открывает моллюсков, мешки, сундуки и ящики из сумок. Запертые открывает сразу после взлома.",
        others = { eui("autoOpenContainers") } },
    { key = "bind", name = "Подтверждать добычу", icon = I .. "INV_Misc_Gem_Pearl_05",
        tip = "Не спрашивает «вещь станет персональной»: в одиночку при сборе и после твоего броска кубика.", others = { euiRolls } },
    { key = "roll", name = "Бросать кубик за меня", off = true, icon = I .. "INV_Misc_Dice_01",
        tip = "«Нужно» на улучшение для твоей специализации, иначе «Не откажусь». Эпические вещи оставляет тебе.", others = { any("Gulli-Loot") } },
    { key = "delete", name = "Вписывать УДАЛИТЬ", icon = I .. "INV_Misc_Bone_HumanSkull_01",
        tip = "Когда удаляешь ценную вещь, слово подтверждения уже вписано, остаётся нажать кнопку.", others = { eui("autoFillDelete") } },
    { key = "summon", name = "Принимать призыв", icon = I .. "Spell_Shadow_Twilight",
        tip = "Соглашается на призыв чернокнижника и камня встреч. В бою ждёт его конца.", others = { any("Gulli-Social") } },
    { key = "friends", name = "Приглашения друзей и гильдии", icon = I .. "INV_Misc_GroupLooking",
        tip = "Вступает в группу, если зовёт друг или согильдиец.", others = { euiFriends, any("Gulli-Social") } },
    { key = "strangers", name = "Приглашения, пока ищу группу", icon = I .. "INV_Misc_GroupNeedMore",
        tip = "Пока твой поиск данжа включён, вступает в группу к любому, кто позвал." },
    { key = "res", name = "Принимать воскрешение", icon = I .. "Spell_Holy_Resurrection",
        tip = "Соглашается, если тот, кто воскрешает, уже не в бою.", others = { eui("autoAcceptRes"), any("Gulli-Social") } },
    { key = "release", name = "Покидать тело", icon = I .. "Ability_Vanish",
        tip = "В одиночку вне подземелий и на полях боя сам выходит из тела. В группе ждёт воскрешения." },
    { key = "corpse", name = "Оживать у тела", off = true, icon = I .. "Spell_Shadow_RaiseDead",
        tip = "Добежал духом до тела: оживает сразу. Рядом могут стоять враги, поэтому сначала выключено." },
    { key = "duel", name = "Отклонять дуэли", off = true, icon = I .. "Ability_Parry", others = { any("Gulli-Social") } },
    { key = "reply", name = "Отвечать, что я на консоли", off = true, icon = I .. "INV_Letter_15", others = { any("Gulli-Social") },
        tip = "На личное сообщение сам отвечает, что ты играешь на геймпаде и печатаешь медленно. Одному человеку не чаще раза в полчаса." },
    { key = "movie", name = "Пропускать ролики", icon = I .. "INV_Misc_Spyglass_03", others = { eui("skipCinematicsAuto") } },
}
A.by = {}
for _, f in ipairs(A.list) do A.by[f.key] = f end

local function store(f) return f.char and ns.cdb.auto or ns.db.auto end
-- "auto": while nobody else does it. "on": always. "off".
function A.Mode(key)
    local f = A.by[key]
    if f.setting then return ns.db[f.setting] and "on" or "off" end
    local v = store(f)[key]
    if v == "auto" or v == "on" or v == "off" then return v end
    return f.off and "off" or "auto"
end
-- The name of the addon that does it already.
function A.Who(key)
    for _, test in ipairs(A.by[key].others or {}) do
        local ok, who = pcall(test)
        if ok and type(who) == "string" then return who end
    end
end
function ns.Does(key)
    if ns.paused then return false end
    local mode = A.Mode(key)
    return mode == "on" or mode == "auto" and not A.Who(key)
end
-- Gray items are left to an addon that sells them.
local sellers = { eui("autoSellJunk", true), polestar("qol.sellJunk"), any("Gulli-Merchant") }
function ns.JunkSeller()
    for _, f in ipairs(sellers) do
        local good, who = pcall(f)
        if good and who then return who end
    end
end

function A.Press(f)
    ns.Share.note = nil
    if not f then return end
    if f.setting then
        ns.db[f.setting] = not ns.db[f.setting]
        ns.CheckGear()
        return ns.Refresh()
    end
    local mode, who = A.Mode(f.key), A.Who(f.key)
    if mode == "auto" then mode = who and "on" or "off" elseif mode == "on" then mode = "off" else mode = "auto" end
    store(f)[f.key] = mode
    if f.key == "talents" then ns.TalentsSwitched(mode ~= "off") end
    ns.Refresh()
end

---- The tab --------------------------------------------------------------------------------------
A.title = "Авто"
A.empty = ""
function A.List()
    local out = {}
    for _, f in ipairs(A.list) do
        local mode, who = A.Mode(f.key), A.Who(f.key)
        local v = { name = f.key, f = f, title = f.name, icon = f.icon, detail = f.tip }
        if mode == "off" then v.right, v.dim = "выкл", true
        elseif mode == "auto" and who then
            v.right, v.dim = "уступаю", true
            v.text = "делает " .. who
            v.detail = (f.tip and f.tip .. " " or "") .. "Сейчас это делает " .. who .. ", поэтому я не мешаю. A: делать самому."
        else v.right = ns.paused and "пауза" or "|cff60d060вкл|r" end
        if f.key == "share" then
            local place = ns.Share.Place()
            v.text = "X: поделиться сейчас"
            v.detail = f.tip .. ("\n|cff9a9a9aЗдесь (%s) можно раздать заданий:|r %d"):format(place.name, #ns.Share.Quests(place))
        end
        if f.key == "talents" then v.text, v.detail = ns.TalentLine() end
        out[#out + 1] = v
    end
    return out
end
function A.Status() return ns.Share.Status() or ns.paused and "Пауза: сам ничего не делаю, пока не нажмёшь ещё раз" or "" end
function A.Hints(v)
    return { a = v and "Переключить" or nil, x = v and (v.f.key == "talents" and "Другой билд" or v.f.key == "equip" and not ns.atAuction and "Слоты" or v.f.key == "share" and "Поделиться") or nil, y = ns.paused and "Продолжить" or "Пауза" }
end
function A.A(v) A.Press(v and v.f) end
function A.X(v) if v and v.f.key == "talents" then ns.NextBuild() elseif v and v.f.key == "equip" then ns.OpenOn("SlotTab") elseif v and v.f.key == "share" then ns.Share.Start() end end
function A.Y()
    ns.paused = not ns.paused or nil
    if not ns.paused then ns.CheckGear() end
    ns.Refresh()
end
