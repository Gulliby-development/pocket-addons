-- From the top of the repository: lua5.1 tests/neats/test.lua
dofile("tests/prices.lua")
local say = print
local W = dofile("tests/neats/wow.lua")
local n = 0
local function ok(v, what) n = n + 1 if not v then error(what, 2) end end
local function eq(a, b, what) n = n + 1 if a ~= b then error(("%s: %s, expected %s"):format(what, tostring(a), tostring(b)), 2) end end
local function clean() eq(#W.errors, 0, W.errors[1] or "errors") eq(#W.blocked, 0, W.blocked[1] or "blocked") end
-- broken saves must not stop the start
PocketNeatsDB = { size = "big", x = {}, lane = 7, type = "No", cvars = 5, farm = { life = 3, vendorItems = 7 }, farmX = 0/0, farmSize = 9000, feedX = 0/0, feedSize = -4, feedWhere = 3, engine = false }
PocketNeatsCharDB = { hist = { [17] = 3, a = {} }, elite = "x", farm = { s = 5, targets = "x" } }
_ECHAT_DB = { profile = { chat = { visibilityOverride = "never" } } }
local PN = W.Load()
local M, D, V = PN.M, PN.D, PN.V
clean()
eq(PN.db.size, 100, "size") eq(PN.db.feedX, 186, "the feed's place") eq(PN.db.feedSize, 80, "the feed's size") eq(PN.db.feedWhere, "hero", "where the feed is") PN.db.feedSize = 100 eq(PN.db.type, "DamageDone", "type")

local ME, SW = "Player-1", { { 6603, 400 }, { 2495, 350 }, { 20271, 250 } }
local id = 0
-- A fight of `sec` seconds by the clock with 1000 damage of mine; own = false: our numbers cannot read the hits
local BT = W.ns.BT
local function hit(n, name, icon) BT:CountSpell(name or "Удар воина Света", n, false, false, "|T" .. (icon or 135291) .. ":0|t") end
local function fight(sec, others, name, own)
    id = id + 1
    local s = { id = id, name = name or "Кабан", sec = sec, [0] = {} }
    for _, o in ipairs(others or {}) do table.insert(s[0], o) end
    table.insert(s[0], { guid = ME, name = "Гулли", class = "PALADIN", amount = 1000, spells = SW })
    W.Fire("PLAYER_REGEN_DISABLED")
    table.insert(W.sessions, s) W.all = s
    if own ~= false then hit(400) hit(350, "Правосудие", 135959) hit(250, "Печать", 135974) end
    W.Run(sec)
    return s
end
local function over(t) W.Fire("PLAYER_REGEN_ENABLED") W.Run(t or 0) end
local function near(a, b, what) ok(type(a) == "number" and math.abs(a - b) < .01 * b, what .. ": " .. tostring(a)) end

-- alone: the plate counts by itself, live, and says whom and how long
W.target = { name = "Дикий кабан", class = "normal" }
eq(M.shown, "off", "nothing before the first fight")
fight(20) clean()
eq(M.shown, "strip", "strip") eq(M.strip.total.text, PN.Short(1000) .. " урона", "live damage") ok(M.strip.rate.text:find("^50,%d/с$"), "live rate")
ok(M.strip.clock.text == "0:19" or M.strip.clock.text == "0:20", "live time") eq(M.strip.name.text, "Дикий кабан", "whom")
_ECHAT_DB.profile.chat.visibilityOverride = "always" W.Run(.5)
ok(not M.f.shown, "an open chat hides the counter")
_ECHAT_DB.profile.chat.visibilityOverride = "never" W.Run(.5) ok(M.f.shown, "folded: back")
-- the end shows its result in the same moment
over() clean()
eq(M.shown, "result", "result at once") eq(M.result.cells[1].text.text, "40%", "share") near(D.last.sec, 21, "own time")
eq(M.strip.total.text, PN.Short(1000) .. " урона", "damage after")
W.Run(7) eq(M.shown, "strip", "quiet") eq(M.f.alpha, M.REST, "dim") eq(M.strip.name.text, "Дикий кабан", "the name stays")
-- the game's session runs on over the pull before: only this fight's part counts, by our own clock
do
    local s = W.sessions[#W.sessions]
    W.Fire("PLAYER_REGEN_DISABLED") hit(120) W.Run(10)
    s[0][1].amount, s.sec = 1120, 60
    s[0][1].spells = { { SW[1][1], SW[1][2] + 120 }, SW[2], SW[3] }
    over() near(D.last.amount, 120, "not the pull before") near(D.last.rate, 12, "its rate") W.Run(4) clean()
    near(D.last.amount, 120, "also after the game's numbers") near(D.last.sec, 10, "not the game's 60 seconds")
    eq(#D.last.spells, 1, "only this fight's abilities") eq(M.strip.total.text, "120 урона", "on the plate")
    near(D.Players(s.id, "DamageDone").sec, 31, "the window's time is ours too")
end
-- the game only knows the fight before: ours stays
W.Fire("PLAYER_REGEN_DISABLED") hit(77) W.Run(6) over(6) clean() near(D.last.amount, 77, "an old session is not this fight")
-- the blow that begins a fight comes before its start
W.Run(3) hit(90) W.Run(.3) W.Fire("PLAYER_REGEN_DISABLED") W.Run(5) near(D.fight.own, 90, "the first blow counts") over()
hit(33) near(D.last.amount, 123, "the killing blow too") W.Run(5)
hit(500) W.Run(3) W.Fire("PLAYER_REGEN_DISABLED") eq(D.fight.own, 0, "an old hit does not") over(5)
-- a quick next pull while the game's numbers are still on their way
fight(8) over(.1) W.Fire("PLAYER_REGEN_DISABLED") hit(10) W.Run(5) eq(M.strip.total.text, "10 урона", "the next pull starts at zero")
near(D.fight.own, 10, "alone") over(5) near(D.last.amount, 10, "quick second pull") clean()
-- numbers off or hidden: the game's total live, the difference afterwards
W.Run(30) D.join = 6 fight(20, nil, nil, false) D.HiddenHit() W.Run(.5) ok(M.strip.total.text:find("1000 урона$"), "hidden hits: the game's own sum: " .. M.strip.total.text) ok(M.strip.rate.text:find("/с$"), "and its rate")
eq(M.strip.name.text, "Дикий кабан", "of this fight") D.fight.pause = 2 W.Run(.5) eq(M.strip.name.text, "С прошлым боем", "right after another pull it says so")
hit(40) W.Run(.5) eq(M.strip.total.text, "40+ урона", "then rather what we saw ourselves") D.fight.own, D.fight.pause = 0, 30
over(4) near(D.last.amount, 1000, "from the game") near(D.last.sec, 21.5, "by our clock") clean()
W.Fire("PLAYER_REGEN_DISABLED") W.sessions[#W.sessions][0][1].amount = 1300 D.HiddenHit() W.Run(10) over(4)
near(D.last.amount, 300, "the difference") W.sessions[#W.sessions][0][1].amount = 1000 clean()
-- several mobs, an elite's name wins
W.target = { name = "Кабан", class = "normal" } W.Fire("PLAYER_REGEN_DISABLED") hit(5)
W.target = { name = "Вожак", class = "elite" } W.Fire("PLAYER_TARGET_CHANGED") W.Run(.5) eq(M.strip.name.text, "Вожак", "elite's name") over(12)
W.target = nil W.Run(12)
-- the result waits for the chat
fight(20) _ECHAT_DB.profile.chat.visibilityOverride = "always" over() W.Run(5) ok(not M.f.shown, "waits")
_ECHAT_DB.profile.chat.visibilityOverride = "never" W.Run(.5) eq(M.shown, "result", "shown late") clean()
-- the place: two from the edge, five under the chat's tabs
do
    local x, y = M.Place() eq(x, 2, "x") eq(y, 34, "without the tabs' place")
    GeneralDockManager = { GetBottom = function() return 728 end, GetEffectiveScale = function() return 1 end }
    x, y = M.Place() eq(y, UIParent:GetHeight() - 728 + 5, "five under the tabs")
    GeneralDockManager.GetBottom = function() error("no") end x, y = M.Place() eq(y, UIParent:GetHeight() - 728 + 5, "the last known")
    GeneralDockManager, PN.tabsAt = nil, nil
end

-- a boss in a group: rows, card, and my own row though I am seventh
W.party = 5
local five = {}
for i, c in ipairs({ "MAGE", "ROGUE", "WARRIOR", "SHAMAN", "PRIEST", "HUNTER" }) do
    five[i] = { guid = "Player-" .. (i + 1), name = "Друг" .. i, class = c, amount = 3000 - i * 100, spells = SW }
end
W.target = { name = "Мутанус", class = "elite" }
fight(72, five, "Мутанус") clean()
eq(M.shown, "rows", "rows") eq(W.Peek(M.group.rows[5].name.text), "Гулли", "me last") ok(M.group.rows[5].mine.shown, "my stripe")
do  -- damage and damage a second of everybody, mine and the group's of this fight on top
    local g, f = M.group, PN.D.Now()
    ok(issecretvalue(five[1].amount) == false and g.rows[1].rate.shown, "a rate for each")
    ok(tostring(W.Peek(g.rows[1].rate.text)):find("/с", 1, true), "a second") ok(g.sums[1].amount.shown and g.sums[2].amount.shown, "both sums")
    ok(W.Peek(g.sums[2].amount.text) ~= "", "the group's total") eq(g.sums[2].rate.text, "", "no sum a second of hidden amounts")
    eq(g.title.text, "Мутанус", "whom")
    local own, hidden = f.own, f.hidden
    f.own, f.hidden = 720, false M.Draw() eq(g.sums[1].amount.text, "720", "my damage") eq(g.sums[1].rate.text, PN.Rate(720 / PN.D.Sec(f)) .. "/с", "my rate")
    f.hidden = true M.Draw() eq(g.sums[1].amount.text, "720+", "a hole in the count is said") eq(g.sums[1].rate.text, "", "and gives no rate")
    f.own = 0 M.Draw() ok(W.Peek(g.sums[1].amount.text) ~= "" and g.sums[1].rate.text ~= "", "all hidden: the game's word")
    f.own, f.hidden = own, hidden
    PN.db.type = "Interrupts" M.Draw() ok(not g.sums[1].amount.shown and not (g.rows[1].shown and g.rows[1].rate.shown), "a count has no rate") PN.db.type = "DamageDone" M.Draw() clean()
end
-- the same button in a fight never opens the window
PN.Toggle() ok(M.big.shown and not M.f.shown and not (V.win and V.win.shown), "big list") W.Run(1) PN.Toggle() ok(not M.big.shown and M.f.shown, "closed")
over(1) clean()
eq(M.shown, "card", "card") eq(M.card.place.text, "7-й из 7 по урону", "place") eq(M.card.name.text, "Мутанус", "boss")
W.Run(11) eq(M.shown, "rows", "rows after") eq(M.group.rows[5].share.text, "6%", "percent after")
do local g, last = M.group, PN.D.last eq(g.sums[1].amount.text, PN.Short(last.amount), "mine after") eq(g.sums[1].rate.text, PN.Rate(last.rate) .. "/с", "my rate after")
    eq(g.sums[2].amount.text, PN.Short(last.data.total), "the group's after") eq(g.rows[1].rate.text, PN.Rate(last.data.rows[1].rate) .. "/с", "each one's rate after") end

-- the window by the pad
PN.Toggle() clean()
ok(V.win.shown, "open") eq(#V.list, 7, "players") eq(V.fights[1].name, "Мутанус", "newest first") eq(#V.fights, 5, "five fights")
W.Pad("PADDDOWN") eq(V.sel, 2, "down") W.Pad("PAD1") eq(#V.list, 3, "breakdown") eq(V.list[1].name, "Автоатака", "spell")
eq(V.win.title.text, "Друг2", "whose") W.Pad("PAD2") eq(V.sel, 2, "back to the row")
W.Pad("PADDLEFT") eq(V.at, 2, "older") eq(#V.list, 3, "alone: straight to the breakdown") W.Pad("PADDRIGHT") eq(V.at, 1, "newer")
W.Pad("PADDRIGHT") eq(V.at, 1, "no newer")
W.Pad("PAD3") ok(V.all, "all time") W.Pad("PAD3") ok(not V.all, "by fight")
W.Pad("PADRSHOULDER") eq(V.tab, 2, "healing") eq(#V.list, 0, "empty") W.Pad("PAD4") eq(PN.db.type, "HealingDone", "on screen") PN.db.type = "DamageDone"
W.sessions[#W.sessions][5] = { { guid = ME, name = "Гулли", class = "PALADIN", amount = 2 } }
V.Tab(4) ok(V.list[1].head and V.sel == 2, "head is skipped") W.Pad("PADDUP") eq(V.sel, 2, "stays off the head")
W.Pad("PADTRIGGER") -- not ours: goes on to the game
eq(V.win.prop, true, "other buttons reach the game") W.Pad("PADDUP") eq(V.win.prop, false, "ours do not")

-- settings
V.Tab(V.SETTINGS_TAB)
local function go(name) for i, r in ipairs(V.list) do if r.name == name then V.sel = i V.Paint() return r end end error("no row " .. name) end
for _, r in ipairs({ "Счётчик боя", "Место счётчика", "Цифры урона с иконками", "Где цифры", "Урон по мне", "Родные цифры игры", "Вибрация на крит" }) do
    local was = go(r).right W.Pad("PAD1") ok(go(r).right ~= was, r) W.Pad("PADDLEFT") eq(go(r).right, was, r .. " back")
end
go("Размер цифр") for _ = 1, 9 do W.Pad("PADDRIGHT") end eq(PN.db.size, 150, "largest") W.Pad("PAD1") eq(PN.db.size, 80, "round")
for _ = 1, 3 do W.Pad("PADDLEFT") end eq(PN.db.size, 80, "smallest") PN.db.size = 100
go("Сделать макрос для панели") W.Pad("PADDRIGHT") ok(not W.macros.Neats, "right does not press") W.Pad("PAD1") eq(W.macros.Neats, "/click PocketNeatsOpen", "macro")
go("Показать пример цифр") W.Pad("PAD1") W.Run(3) clean()
for _, r in ipairs(V.list) do ok(r.name ~= "Счётчик EllesmereUI", "no row without it") end
W.addons.EllesmereUIDamageMeters = true V.Paint()
go("Счётчик EllesmereUI") W.Pad("PAD1") eq(W.disabled, "EllesmereUIDamageMeters", "off") ok(not W.reloaded, "no reload yet")
W.Pad("PAD1") ok(W.reloaded, "reload on the second press")
-- moving
local x, y = PN.db.x, PN.db.y
go("Подвинуть счётчик") W.Pad("PAD1") ok(M.moving and not V.win.box.shown, "moving") W.Pad("PADDDOWN") W.Pad("PAD2")
eq(PN.db.y, y, "cancel") eq(PN.db.where, "chat", "place unchanged")
W.Pad("PAD1") W.Pad("PADDRIGHT") W.Pad("PAD1") eq(PN.db.where, "own", "own place") eq(PN.db.x, 12, "ten to the right")
W.Pad("PAD1") ok(M.moving, "again") W.Fire("PLAYER_REGEN_DISABLED") ok(not M.moving and not V.win.shown, "a fight ends it") W.Run(1) over() clean()
-- the counting starts anew
V.Open(V.SETTINGS_TAB) go("Начать «Всё время» заново") W.Pad("PAD1") W.Run(1) eq(M.shown, "off", "nothing left") V.Tab(1) ok(V.empty, "says so") clean()

-- the numbers: hits of the engine become lines with an icon, an unknown one a dot
W.party = 0 PN.N.Clear()
local lines, add = {}, PN.N.Add
PN.N.Add = function(d) lines[#lines + 1] = d return add(d) end
local BT = W.ns.BT
BT._hit = { h = { school = 2, n = 84 }, what = "cast" }
BT:Emit("OutDamage", "|T135959:0|t 84", nil, { crit = true, amount = 84 })
eq(PN.N.lines[1].count, 1, "one hit, no xN") eq(#lines, 1, "a line") ok(tostring(lines[1].icon):find("135959") and lines[1].crit, "icon and crit")
BT._hit = { h = { school = 2, n = 1 }, what = "cast" }
BT:Emit("OutDamage", "12", nil, { amount = 12 }) ok(lines[2].dot and not lines[2].icon, "a dot, not a guess")
W.party = 5 BT:Emit("OutDamage", "12", nil, { amount = 12 }) eq(#lines, 2, "in a group it is not drawn")
BT._hit = nil
BT:Emit("OutDamage", "|T135959:0|t x", nil, { secret = W.Hide(77) }) W.Run(2) clean()
-- lines never lie on each other
PN.N.Clear()
for i = 1, 6 do PN.N.Add({ amount = i, crit = i % 2 == 0, small = i == 3 }) end
for i = 2, #PN.N.lines do
    local a, b = PN.N.lines[i - 1], PN.N.lines[i]
    ok(b.y - a.y >= (math.max(a.size, a.iconSize) + math.max(b.size, b.iconSize)) / 2, "line " .. i .. " has room")
end
-- The farm: loot counts, a vendor and the mail do not, the plate stands by the bags
W.party = 0 PN.N.Clear() if V.win.shown then V.win:Hide() end
local F, P = PN.Farm, PN.P
W.items = { [2589] = { name = "Льняная ткань", class = 7, sell = 13 }, [774] = { name = "Малахит", class = 7, sell = 15 },
    [4] = { name = "Сломанный клык", quality = 0, sell = 40 }, [5] = { name = "Письмо", class = 12 } }
eq(PN.db.farmSize, 200, "a broken size") PN.db.farmSize = 100 P.Draw() local pf = P.f
ok(pf and pf.shown, "the plate shows") eq(pf.line.text, "добычи ещё нет", "nothing yet")
eq(P.WIDE, 150, "size")
W.Loot(4, 3) W.Run(.5)
ok(pf.line.text:find("Сломанный клык") and pf.line.text:find("+3"), "the loot shows") W.Run(5)
eq(pf.line.text, "всего " .. PN.Coins(120), "three gray at the vendor's price") ok(pf.rate.text:find("/ч"), "an hour")
W.Coin(250) W.Run(6) eq(F.Stats().total, 370, "coins count")
W.Fire("MERCHANT_SHOW") W.bags[4] = 0 W.Fire("BAG_UPDATE_DELAYED") W.money = W.money + 120 W.Fire("PLAYER_MONEY") W.Fire("MERCHANT_CLOSED") W.Run(3)
eq(F.Stats().total, 370, "a sale is not counted twice")
W.Fire("MAIL_SHOW") W.bags[774] = 20 W.Fire("BAG_UPDATE_DELAYED") W.Fire("MAIL_CLOSED") W.Run(3) eq(F.s.items[774], nil, "mail is no loot")
W.Loot(2589, 4) W.Loot(5, 1) W.Run(1)
local st = F.Stats() ok(st.total > 370 and st.est > 0, "linen at the price list") clean()
-- money: colours, no copper from a gold up, a minus
eq(PN.Coins(12345), "|cffffd84d1з|r |cffd6d6de23с|r", "gold") eq(PN.Coins(105), "|cffd6d6de1с|r |cffd98a555м|r", "silver")
eq(PN.Coins(0), "|cffd98a550м|r", "none") eq(PN.Coins(-40), "-|cffd98a5540м|r", "minus")
-- the place: right after the XP bar, a hair over the screen's bottom; over unfolded bags, never on a hidden one
local x, y = P.Place() ok(x + 150 <= 1024 and y == 768 - 4 - 36, "without a bar: low, on the screen")
local bar = W.Place("EllesmereEAB_XPBar", 316, 1, 397, 16) x, y = P.Place() eq(x, 721, "8 right of the bar") eq(y, 768 - 4 - 36, "4 over the bottom")
local bags = W.Place("BagsBar", 716, 2, 300, 43) x, y = P.Place() eq(x, 721, "still at the bar") eq(y, 768 - 4 - 36, "nothing lifts it off the bottom")
do local _, strip = PN.S.Corner() eq(y + 36, strip, "the same foot as the strip on the left") end
bar.GetWidth = function() return 700 end x = P.Place() eq(x, 684, "a bar over the whole width is none to stand beside") bar.GetWidth = function() return 397 end bags:Hide() clean()
-- the page
pf:GetScript("OnClick")(pf) ok(V.win.shown and V.tab == V.FARM, "a tap opens the farm")
local function has(t) for i, r in ipairs(V.list) do if r.name == t then V.sel = i V.Paint() return r end end error("no row " .. t, 2) end
eq(has("Монеты").amount, PN.Coins(250), "coins") eq(has("Сломанный клык").amount, PN.Coins(120), "fangs")
local l = has("Льняная ткань") eq(l.how, "auction", "by the list") ok(l.sub:find("4 шт"), "how many")
ok(V.title[1]:find("в час") and V.title[3]:find("всего"), "title")
W.Pad("PAD1") eq(has("Льняная ткань").amount, PN.Coins(52), "A: at the vendor's price") W.Pad("PAD1") eq(has("Льняная ткань").how, "auction", "and back")
local total = F.Stats().total
W.Pad("PAD3") W.Run(.5) ok(F.Paused() == "manual" and pf.stop[1].shown, "X pauses") W.Loot(4, 1) W.Run(1) eq(F.Stats().total, total, "a pause counts nothing")
W.Pad("PAD3") eq(F.Paused(), nil, "and goes on")
-- the window's clock goes on by itself after a pause, with no loot and no key
do
    local function clock() return V.win.fight:GetText() end
    local was = clock() W.Run(5) local on = clock() ok(on ~= was, "the clock moves after Go on: " .. on)
    V.sure = true W.Run(3) ok(V.sure and clock() ~= on, "and asks its question still") V.sure = nil
    W.Pad("PAD3") was = clock() W.Run(5) eq(clock(), was, "a pause stands still") W.Pad("PAD3")
end
W.Pad("PADDRIGHT") ok(V.places and #V.list == 1 and V.list[1].name == "Степи", "places") W.Pad("PAD3") W.Pad("PADDLEFT") ok(not V.places, "back")
-- a reload keeps the session, a new one asks twice
F.events:GetScript("OnEvent")(F.events, "PLAYER_LOGOUT") F.events:GetScript("OnEvent")(F.events, "PLAYER_ENTERING_WORLD", false, true) eq(F.Stats().total, total, "a reload keeps it")
W.Pad("PAD4") eq(F.Stats().total, total, "asks first") W.Pad("PADDDOWN") W.Pad("PAD4") eq(F.Stats().total, total, "another press forgets it")
W.Pad("PAD4") eq(F.Stats().total, 0, "a new session") ok(V.empty:find("Пока пусто"), "says so")
W.Pad("PADDRIGHT") ok(V.list[1].amount == PN.Coins(total), "the place keeps what it brought") W.Pad("PAD2") clean()
-- a city stops the clock
W.resting = true W.Fire("PLAYER_UPDATE_RESTING") W.Run(3) ok(pf.unit.text:find("отдых"), "says why: " .. tostring(pf.unit.text)) W.resting = false W.Fire("PLAYER_UPDATE_RESTING") W.Run(3) eq(F.Paused(), nil, "and on again")
-- in a fight a tap does nothing, the plate goes on
W.Fire("PLAYER_REGEN_DISABLED") pf:GetScript("OnClick")(pf) ok(not V.win.shown, "no window in a fight") W.Loot(4, 1) W.Run(1) ok(pf.shown, "stays in a fight") W.Fire("PLAYER_REGEN_ENABLED") W.Run(1) ok(pf.shown and pf.line.text:find("клык"), "loot of the fight") W.Run(16) clean()
-- its settings
V.Open(V.SETTINGS_TAB) go("Плашка фарма") W.Pad("PAD1") ok(not pf.shown, "off") W.Pad("PAD1") ok(pf.shown, "on")
go("Подвинуть плашку") W.Pad("PAD1") ok(P.moving and not M.moving, "moves") W.Pad("PADDLEFT") W.Pad("PADDUP") W.Pad("PAD1")
eq(PN.db.farmWhere, "own", "own place") eq(PN.db.farmX, 711, "ten to the left") eq(PN.db.where, "own", "the counter stays")
go("Всё по цене торговца") W.Pad("PAD1") eq(F.db.vendorOnly, true, "vendor only") W.Pad("PAD1") W.Pad("PAD2")
-- after a reload the font can come after the texts: they are set again, each as it was
do
    local t = V.win.tabs[V.FARM].text local set, was = {}, t:GetText()
    rawset(t, "SetText", function(s, v) set[#set + 1] = v s.text = v end)
    PN.Again(V.texts) eq(#set, 2, "set again") eq(set[1], "", "emptied first") eq(t:GetText(), was, "the same text") rawset(t, "SetText", nil)
    ok(#V.texts > 40 and PN.making == nil, "the texts of the window, and only those")
end
SlashCmdList.POCKETNEATS("farm") eq(V.tab, V.FARM, "/pn farm") PocketNeats_Farm() ok(not V.win.shown, "and away") clean()
-- the strip of consumables: what was bought, from the XP bar to the left
local S = PN.S
local function keys() local o = {} for i, e in ipairs(S.List()) do o[i] = e.id end return table.concat(o, " ") end
local function put(id, n) W.bags[id] = n W.Fire("BAG_UPDATE_DELAYED") W.Run(.5) end
eq(#S.List(), 0, "nothing bought, no strip") ok(not S.f or not S.f.shown, "and nothing on the screen")
W.items[900] = { name = "Меч", class = 2, sub = 7 } W.weapon = 900
W.uses[2862], W.uses[2454], W.uses[2457], W.uses[118], W.spells[19705] = "Точильный камень", "Сила льва", "Малая ловкость", "Лечение", { "Сытость", 1 }
put(2862, 5) put(2457, 3) put(118, 4) put(7964, 2)
eq(keys(), "2862 2457 118", "stone, agility, potion; no stone above the level")
local b1, b2, b3 = PocketNeatsBuff1, PocketNeatsBuff2, PocketNeatsBuff3
ok(S.f.shown and b1.shown and b3.shown, "on the screen") eq(b1.count.text, 5, "how many") clean()
eq(b1.attrs.item, "item:2862", "a tap uses it") eq(b1.attrs["target-slot"], 16, "on the weapon") eq(b1.attrs.useOnKeyDown, false, "at the release") eq(b2.attrs.unit, "player", "on me") eq(b2.attrs["target-slot"], nil, "no weapon")
eq(S.f.point[4], 308, "ends 8 left of the bar") eq(S.f.point[5], -764, "4 over the bottom") eq(b1.point[4], 0, "the first at the bar") eq(b2.point[4], -36, "the next left of it")
eq(PocketNeatsNext.attrs.item, "item:2862", "the key: the first missing one")
-- only what Pocket Helper bought, when it says so
PocketHelperCharDB = { supplies = { [2457] = true } } eq(keys(), "2862 2457 118", "the whole kit at first") PN.db.stripWhat = "bought" eq(keys(), "2457", "the bought one") PN.db.stripWhat = "all" eq(keys(), "2862 2457 118", "or all") PN.db.stripWhat = "bought"
PocketHelperCharDB = { supplies = 5 } eq(keys(), "2862 2457 118", "a broken save is no list") PocketHelperCharDB = nil
-- a press: it goes on, the next one takes its place at the bar
b1.scripts.OnClick(b1) W.Run(.5) eq(b1.attrs.item, "item:2457", "the next moves up") eq(PocketNeatsNext.attrs.item, "item:2457", "for the key too")
W.stone = GetTime() + 1800 W.Fire("UNIT_INVENTORY_CHANGED", "player") W.Run(1) eq(keys(), "2457 2862 118", "the stone is on") eq(b2.time.text, "29м", "its time") eq(b2.attrs.item, nil, "a running one is not wasted")
b1.scripts.OnClick(b1) W.Run(.5) W.Run(6) eq(b1.attrs.item, "item:2457", "refused: offered again")
W.Buff("Малая ловкость", 3600) eq(PocketNeatsNext.attrs.item, nil, "all on: the key does nothing") eq(b1.attrs.item, nil, "both run")
W.stone = GetTime() + 200 W.Run(2) eq(b1.attrs.item, "item:2862", "ends soon: may be renewed") eq(PocketNeatsNext.attrs.item, "item:2862", "by the key too")
-- a fight: hidden buffs and used up things, and nothing secure is touched
W.Fire("PLAYER_REGEN_DISABLED") W.combat = true W.auras = {} W.cools[118] = { GetTime(), 120 } W.bags[118] = 3 W.Fire("BAG_UPDATE_DELAYED") W.Fire("UNIT_AURA", "player") W.Run(3)
eq(b3.count.text, 3, "counts go on") eq(PN.S.list[2].on, true, "a buff not listed in a fight is not called gone") clean()
W.auras = { W.Hide({}) } W.Run(2) clean() W.combat = false W.Fire("PLAYER_REGEN_ENABLED") W.Run(1) ok(S.List()[3].id == 118, "hidden after it too: as before") W.auras = {} W.Run(1) eq(PocketNeatsNext.attrs.item, "item:2457", "really gone: first again") clean()
-- five in a row, the sixth over the first
put(1251, 6) put(2455, 1) W.uses[2455] = "Мана" eq(#S.List(), 5, "five") eq(PocketNeatsBuff5.point[5], 0, "all in one row")
put(4596, 2) eq(#S.List(), 6, "a potion with a debuff has its own icon") eq(PocketNeatsBuff6.point[5], 36, "the sixth above") eq(PocketNeatsBuff6.point[4], 0, "at the bar again")
-- beside the bar never a third row: the pet stands over the strip
eq(S.Per(10), 5, "two rows of five") eq(S.Per(11), 6, "wider, not higher") eq(S.Per(S.MAX), 7, "the most there is") ok(308 - 7 * S.CELL >= 52, "clear of the touch buttons at the edge")
PN.db.stripWhere = "own" eq(S.Per(12), 5, "a place of his own: as he set it") PN.db.stripWhere = "bar"
W.items[900].sub = 4 ok(not keys():find("2862"), "a sharpening stone is not for a mace") W.weapon = nil W.Run(1) W.weapon = 900 W.items[900].sub = 7
-- its settings and its place
V.Open(V.SETTINGS_TAB) go("Полоска расходников") W.Pad("PAD1") ok(not S.f.shown, "off") W.Pad("PAD1") ok(S.f.shown, "on")
go("Иконок в ряду") W.Pad("PAD1") eq(PN.db.stripRow, 6, "six in a row") eq(PocketNeatsBuff6.point[4], -180, "beside the others")
go("Подвинуть полоску") W.Pad("PAD1") ok(S.moving and not P.moving, "moves") eq(b1.attrs.item, nil, "nothing is used meanwhile") W.Pad("PADDLEFT") W.Pad("PAD1")
eq(PN.db.stripWhere, "own", "own place") eq(PN.db.stripX, 262, "ten to the left") ok(b1.attrs.item, "and works again")
go("Место полоски") W.Pad("PAD1") eq(PN.db.stripWhere, "bar", "back to the bar") W.Pad("PAD2")
for id in pairs({ [2862] = 1, [2457] = 1, [118] = 1, [1251] = 1, [2455] = 1, [7964] = 1, [4596] = 1 }) do W.bags[id] = nil end W.Fire("BAG_UPDATE_DELAYED") W.Run(1) ok(not S.f.shown, "used up: gone") clean()
-- the kit of Buff Advisor: what stacks has an icon each, what clashes shares one, what serves another class stays away
do
    local class, level, all = W.class, W.level, {}
    local function bag(...) for id in pairs(all) do W.bags[id] = nil end all = {} for _, id in ipairs({ ... }) do W.bags[id], all[id], W.uses[id] = 2, true, "U" .. id end W.auras = {} W.Fire("BAG_UPDATE_DELAYED") W.Run(1) end
    local function has() local o = {} for _, e in ipairs(S.List()) do o[e.id] = e end return o end
    W.class, W.level = "PALADIN", 60
    bag(21546, 250341, 250350, 9187, 9206, 13512, 21151, 18284, 12217, 12662, 250943, 260814, 18641, 9264, 5633, 13446, 241650, 18253, 13444, 1251) local l = has()
    ok(l[21546] and l[250341], "a paladin: Holy damage and mana per five seconds") ok(l[250350] and not l[9187] and not l[9206], "one elixir for Strength and Agility, the weaker ones behind it")
    ok(l[13512] and l[21151] and l[18284] and l[12217] and l[12662] and l[250943] and l[13446] and l[241650], "flask, two drinks, chili, rune, potion for the fight, both healing potions")
    ok(l[260814] and not l[18641], "explosives, an engineer's own only for him") ok(not l[9264] and not l[5633], "no shadow damage, no rage") clean()
    ok(#S.List() == S.MAX, "as many as fit: " .. #S.List()) for i = 1, S.MAX do ok(_G["PocketNeatsBuff" .. i].point[5] <= S.HIGH, "never over two rows") end
    -- the flask: a tap, never the key, and no golden rim outside a raid
    bag(13512) l = has() ok(l[13512].spare and l[13512].use, "there for a tap") eq(PocketNeatsNext.attrs.item, nil, "the key leaves it alone")
    W.inst, W.kind = "Onyxia", "raid" ok(not has()[13512].spare, "in a raid it is asked for") W.inst, W.kind = nil, nil
    -- a thrown one is not aimed at the hero
    bag(260814) eq(PocketNeatsBuff1.attrs.item, "item:260814", "thrown") eq(PocketNeatsBuff1.attrs.unit, nil, "at nobody")
    -- the last one used: its time stays until it ends
    bag(250341) W.bags[250341] = nil W.Buff("U250341", 600) W.Run(1) l = has() ok(l[250341] and l[250341].on and not l[250341].use and l[250341].left > 500, "used up, still running") eq(PocketNeatsBuff1.attrs.item, nil, "nothing to tap")
    W.auras = {} W.Run(1) eq(#S.List(), 0, "ended: gone")
    W.class = "WARRIOR" bag(250341, 21546, 12662, 5633) l = has() ok(l[5633] and not l[250341] and not l[21546] and not l[12662], "a warrior: rage, no mana") clean()
    bag() W.class, W.level = class, level
    -- an older save gets the new look once, a longer row of his own stays
    PocketNeatsDB.stripV, PocketNeatsDB.stripWhat, PocketNeatsDB.stripRow = nil, "bought", 3 PN.Mend() eq(PN.db.stripWhat, "all", "the whole kit") eq(PN.db.stripRow, 5, "five")
    PN.db.stripWhat, PN.db.stripRow = "bought", 3 PN.Mend() eq(PN.db.stripWhat, "bought", "then his word counts") eq(PN.db.stripRow, 3, "for the row too") PN.db.stripWhat, PN.db.stripRow = "all", 5
end
assert(loadfile("tests/neats/gather.lua"))(W, PN, ok, eq, clean, go)
assert(loadfile("tests/neats/gui.lua"))(W, PN, ok, eq, clean)
assert(loadfile("tests/neats/feed.lua"))(W, PN, ok, eq, clean)
-- the macro of an older version, and one the player changed
GetMacroBody = function() return W.macros.Neats end EditMacro = function(_, _, _, b) W.macros.Neats = b end
W.macros.Neats = "/pn" W.combat = true W.Fire("PLAYER_ENTERING_WORLD") W.Run(6) eq(W.macros.Neats, "/pn", "not in a fight") W.Fire("PLAYER_REGEN_ENABLED") eq(W.macros.Neats, "/click PocketNeatsOpen", "after it")
W.macros.Neats = "/pn farm" W.Fire("PLAYER_REGEN_ENABLED") eq(W.macros.Neats, "/pn farm", "his own words stay")
V.win:Hide() PocketNeatsOpen:GetScript("OnClick")(PocketNeatsOpen) ok(V.win.shown, "the macro's button opens") V.win:Hide()
-- the game's gamepad interface: no command while the counter is there to tap
ok(SLASH_POCKETNEATS1 == "/pn", "a command without the gamepad interface")
local style = 1 Enum = Enum or {} Enum.InputDeviceInterfaceType = { MouseKeyboard = 0, Gamepad = 1 }
for _, api in ipairs({ { GetCurrentStyle = function() return style end } }) do
    C_InputInterfaceStyle, SLASH_POCKETNEATS1, SLASH_POCKETNEATS2, SlashCmdList.POCKETNEATS = api, nil, nil, nil
    V.Commands() ok(not SLASH_POCKETNEATS1 and not SlashCmdList.POCKETNEATS, "none with it")
    PN.db.meter = false V.Commands() ok(SLASH_POCKETNEATS1 and SlashCmdList.POCKETNEATS, "the counter is off: the command is the way in") PN.db.meter = true
    SLASH_POCKETNEATS1 = nil style = 0 V.Commands() ok(SLASH_POCKETNEATS1, "mouse and keyboard") style = 1
end
C_InputInterfaceStyle, SLASH_POCKETNEATS1 = nil, nil V.Commands() ok(SLASH_POCKETNEATS1, "a client without the question") clean()
-- a disenchant between fights: its dust is made, the corpses looted right after it are loot
do
    local slots = {}
    GetNumLootItems = function() return #slots end
    GetLootSlotLink = function(i) return "|Hitem:" .. slots[i][1] .. "::|h[x]|h" end
    GetLootSlotInfo = function(i) return 1, "x", slots[i][2] end
    GetLootSourceInfo = function(i) return slots[i][3], slots[i][2] end
    local function loot(id, n, from) slots = { { id, n, from } } W.Loot(id, n) slots = {} end
    W.Run(5) local had = F.s.items[2589] or 0
    W.Fire("UNIT_SPELLCAST_START", "player", "c", 13262) W.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "c", 13262)
    loot(774, 2, "Item-1-0-1")
    for i = 1, 4 do W.Run(1) loot(2589, 3, "Creature-0-1-0-0-7-" .. i) end
    eq(F.s.items[2589], had + 12, "cloth of the corpses is loot") eq(F.s.made[2589], nil, "not made")
    eq(F.s.made[774], 2, "what the disenchant gave is made") W.Run(5) clean()
end
-- the game answers for a combat spell too, as an ability without a category: no craft
do
    local old, had = C_TradeSkillUI, F.s.items[2589] or 0
    C_TradeSkillUI = { GetRecipeInfo = function(id) return { recipeID = id, categoryID = id == 116 and 0 or 2657 } end }
    W.Run(5) W.Fire("UNIT_SPELLCAST_START", "player", "c", 116) W.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "c", 116)
    eq(F.Crafting(), false, "a bolt is no craft") W.Loot(2589, 3)
    eq(F.s.items[2589], had + 3, "the cloth after it is loot") eq(F.s.made[2589], nil, "not made")
    eq(F.IsCraft(2329), true, "a recipe is one") C_TradeSkillUI = old W.Run(5) clean()
end
-- the game's own numbers come back at the way out
W.Fire("PLAYER_LOGOUT") clean()
say("ok, " .. n .. " checks")
