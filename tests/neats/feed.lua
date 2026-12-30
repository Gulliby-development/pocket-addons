-- The loot feed
local W, PN, ok, eq, clean = ...
local R, V, db = PN.R, PN.V, PN.db
W.Run(10)
LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE = "Ваша добыча: %s.", "Ваша добыча: %sx%d."
local function link(id, name) return "|cffffffff|Hitem:" .. id .. "::::::|h[" .. name .. "]|h|r" end
local function loot(id, name, n) W.Fire("CHAT_MSG_LOOT", (n or 1) > 1 and LOOT_ITEM_SELF_MULTIPLE:gsub("%%s", function() return link(id, name) end):gsub("%%d", n) .. "" or (LOOT_ITEM_SELF:gsub("%%s", function() return link(id, name) end))) end
W.items[9001] = { name = "Сломанный клык", quality = 0, ilvl = 5, sell = 35, class = 15, sub = 0, bind = 0, icon = 1 }
W.items[9002] = { name = "Волчья лапа", quality = 1, ilvl = 1, sell = 0, class = 12, sub = 0, bind = 1, icon = 2 }
W.items[9003] = { name = "Очень длинное имя трофея", quality = 1, ilvl = 1, sell = 50, class = 12, sub = 0, bind = 1, icon = 3 }

-- which lines of the chat count
eq(R.Parse("Гулли получает добычу: " .. link(9001, "x") .. "."), nil, "somebody else's loot")
eq(R.Parse(W.Hide("secret")), nil, "a hidden line") eq(R.Parse(nil), nil, "no line")
local l, n = R.Parse("Ваша добыча: " .. link(9001, "Клык") .. "x12.") eq(l, link(9001, "Клык"), "the link") eq(n, 12, "how many")
local was = LOOT_ITEM_SELF LOOT_ITEM_SELF = "%2$s <- %1$s" eq(R.Parse("me <- " .. link(9001, "K")), link(9001, "K"), "numbered arguments") LOOT_ITEM_SELF = was
LOOT_ITEM_SELF, was = nil, LOOT_ITEM_SELF eq(R.Parse("Ваша добыча: " .. link(9001, "K") .. "."), nil, "a client without the text") LOOT_ITEM_SELF = was

-- a line, and more of the same
eq(#R.lines, 0, "empty at first") loot(9001, "Сломанный клык")
ok(PocketNeatsFeed:IsShown(), "shows") local v = R.Line(R.lines[1])
eq(v.price, PN.Coins(35), "what a vendor pays") eq(v.note, PN.V and W.ns.Words.FEED_JUNK, "junk") eq(v.n, nil, "one has no count") eq(R.Total(), nil, "one line needs no total")
W.Run(4) loot(9001, "Сломанный клык", 3) eq(#R.lines, 1, "the same thing adds up") eq(R.Line(R.lines[1]).n, "x4", "four") eq(R.Line(R.lines[1]).price, PN.Coins(140), "of all four")
W.Run(4) eq(#R.lines, 1, "more of it starts its time anew")
-- coins of a loot, never of a sale
W.Coin(500) eq(R.lines[1].money, 500, "coins on top") W.Coin(20) eq(R.lines[1].money, 520, "coins add up") eq(R.Total(), 660, "together")
W.Run(3) W.money = W.money + 9000 W.Fire("PLAYER_MONEY") eq(R.lines[1].money, 520, "a sale is no loot")
W.money = W.money - 100 W.Fire("LOOT_READY") W.Fire("LOOT_OPENED") W.Fire("PLAYER_MONEY") eq(R.lines[1].money, 520, "nor is a cost") W.Fire("LOOT_CLOSED")
W.Run(7) eq(#R.lines, 0, "all gone") ok(not PocketNeatsFeed:IsShown(), "an empty feed hides")

-- quests
local at, oldlog = 3, C_QuestLog
C_QuestLog = { GetNumQuestLogEntries = function() return 3 end,
    GetInfo = function(i) return i == 1 and { title = "Лес", isHeader = true } or i == 2 and { title = W.Hide("x"), questID = 5 } or { title = "Волки у дороги", questID = 7 } end,
    GetQuestObjectives = function() return { { type = "monster", text = "Волчья лапа: 1/2" }, { type = "item", text = "Волчья лапа: " .. at .. "/8", numFulfilled = at, numRequired = 8 } } end }
loot(9002, "Волчья лапа") v = R.Line(R.lines[1]) eq(v.note, "Волки у дороги", "its quest") eq(v.price, "3/8", "its count")
at = 4 W.Fire("QUEST_LOG_UPDATE") eq(R.Line(R.lines[1]).price, "4/8", "the count goes on")
loot(9003, "Очень длинное имя трофея") v = R.Line(R.lines[1]) eq(v.note, W.ns.Words.FEED_SELL, "no quest needs it") eq(v.price, PN.Coins(50), "a vendor takes it")
C_QuestLog = oldlog loot(9002, "Волчья лапа") eq(R.Line(R.lines[1]).note, W.ns.Words.FEED_QUEST, "a client without a quest log") clean()

-- never more than its box, and less in a raid
for i = 1, 30 do W.items[9100 + i] = { name = "Вещь " .. i, quality = 0, ilvl = 1, sell = i, class = 15, sub = 0, bind = 0, icon = 1 } loot(9100 + i, "Вещь " .. i) end
eq(#R.lines, R.KEEP, "not without end") ok(R.f.sheet:GetHeight() <= R.HIGH, "inside its box") ok(R.shown >= 3, "three lines at least")
local raid = IsInRaid IsInRaid = function() return true end R.Draw() ok(R.f.sheet:GetHeight() <= 72, "low in a raid: its tiles end at 412, our foot is at 487") ok(R.shown >= 1, "but there") IsInRaid = raid
local x, y = R.Place() eq(x, 186, "its place") eq(y + R.HIGH, 506, "its foot") db.feedSize = 150 x, y = R.Place() eq(math.floor(y + R.HIGH * 1.5 + .5), 506, "bigger grows up") db.feedSize = 100

-- over the next place of a gathering loop while that leads
do local G = PN.GatherPlate local f, place = G.f, G.Place G.f, G.Place = { IsShown = function() return true end }, function() return 151, 440 end
    x, y = R.Place() eq(y + R.HIGH, 434, "over the loop's plate") G.Place = function() return 600, 440 end x, y = R.Place() eq(y + R.HIGH, 506, "not when that stands elsewhere") G.f, G.Place = f, place end

-- one feed is enough
W.addons["Gulli-Loot"], GulliLootDB = true, { feed = true } R.Draw() eq(#R.lines, 0, "Gulli Loot shows its own") loot(9001, "Клык") eq(#R.lines, 0, "ours rests")
GulliLootDB.feed = false loot(9001, "Клык") eq(#R.lines, 1, "theirs is off") GulliLootDB = 5 ok(not R.Rival(), "odd saves of theirs") 
GulliLootDB, GulliToolkitDB = { feed = true }, { paused = { Loot = true } } ok(not R.Rival(), "theirs is paused") GulliLootDB, GulliToolkitDB, W.addons["Gulli-Loot"] = nil, nil, nil
db.feedOn = false R.Draw() eq(#R.lines, 0, "off") loot(9001, "Клык") W.Coin(5) eq(#R.lines, 0, "stays off") db.feedOn = true

-- moving shows an example
V.Open(V.SETTINGS_TAB) V.StartMove("feed") ok(PocketNeatsFeed:IsShown() and R.shown == 3, "an example") W.Run(9) ok(PocketNeatsFeed:IsShown(), "stays while it is moved") V.EndMove(false)
ok(not PocketNeatsFeed:IsShown(), "gone after") PocketNeatsWindow:Hide()
-- in a fight too, no part of it is protected
W.combat = true loot(9001, "Клык") ok(PocketNeatsFeed:IsShown(), "in a fight") W.Run(7) W.combat = false clean()
LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE = nil, nil
