-- From the top of the repository: lua5.1 tests/helper/test.lua
dofile("tests/prices.lua")
local W, ns
local function fresh(db, cdb)
    PocketHelperDB, PocketHelperCharDB = db, cdb
    W = dofile("tests/helper/wow.lua")
end
local n = 0
local function ok(v, what) n = n + 1 if not v then error("FAILED: " .. what, 2) end end
local function armor(id, str, o)
    local t = { id = id, name = "Armor" .. id, quality = 2, ilvl = 25, level = 20, loc = "INVTYPE_CHEST", inv = 5, sell = 500, class = 4, sub = 3, bind = 2, stats = { ITEM_MOD_STRENGTH_SHORT = str } }
    for k, v in pairs(o or {}) do t[k] = v end
    return W.Item(t)
end
local function has(list, id) for _, x in ipairs(list or {}) do if x == id then return true end end return false end

-- 1. Wearing
fresh()
armor(1, 5) armor(2, 12) armor(3, 20) armor(4, 30, { level = 33 })
W.worn[5] = { id = 1, link = W.Link(1) }
W.Put(2, 1, true) W.Put(3, 1, false) W.Put(4, 1, true)
ns = W.Load() W.Run(10)
ok(W.worn[5].id == 2, "a soulbound upgrade is worn by itself")
ok(W.Count(3) == 1, "a loose one waits for its switch")
ns.db.boe = true ns.CheckGear() W.Run(10)
ok(W.worn[5].id == 3, "with the switch it is worn")
-- the player takes the weaker one back
local before = #W.log
C_Item.EquipItemByName(W.Link(2), 5) W.Run(15)
ok(W.worn[5].id == 2 and ns.cdb.declined[3], "the player's own choice stays")
-- vendor: the worn-out piece goes, the declined one and the one for later stay
W.merchant = true W.Fire("MERCHANT_SHOW") W.Run(20)
ok(has(W.sold, 1), "the old piece is sold")
ok(W.Count(3) == 1 and W.Count(4) == 1, "declined and future gear stays")
W.combat = true W.Put(2, 1, true) W.Fire("PLAYER_REGEN_DISABLED") W.Fire("BAG_UPDATE_DELAYED") W.Run(5)
ok(#W.blocked == 0, "nothing in a fight")

-- two-hander against two hands; caster never takes strength
fresh()
W.Item{ id = 10, name = "One", quality = 2, loc = "INVTYPE_WEAPON", class = 2, sub = 7, sell = 10, stats = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 15 } }
W.Item{ id = 11, name = "Two", quality = 2, loc = "INVTYPE_2HWEAPON", class = 2, sub = 8, sell = 10, bind = 1, stats = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 25 } }
W.worn[16] = { id = 10, link = W.Link(10) } W.Put(11, 1, true)
ns = W.Load() W.Run(10)
ok(W.worn[16].id == 11, "a better two-hander is worn")

-- 2. Broken saves
fresh({ equip = 5, keep = "x" }, { spec = 7, declined = 1, toVendor = { [1] = "a", [2] = 5 }, bought = false })
ns = W.Load()
ok(ns.db.equip == true and type(ns.db.keep) == "table" and ns.cdb.spec == "AUTO" and next(ns.cdb.toVendor) == nil, "broken saves are mended")

-- 3. Random bags: what must never be sold
math.randomseed(7)
for round = 1, 150 do
    fresh()
    local never = {}
    local expect = {}
    armor(1, 10) W.worn[5] = { id = 1, link = W.Link(1) }
    for i = 1, 60 do
        local id, r = 900000 + i, math.random(15)
        local t = { id = id, name = "Thing" .. id .. "x", quality = 1, sell = math.random(1, 900), class = 15, sub = 0 }
        local bound, bad = false, true
        if r == 1 then t.quality, bad = 0, false
        elseif r == 2 then t.class = 12
        elseif r == 3 then t.class = 0
        elseif r == 4 then t.class, t.sub = 7, 5
        elseif r == 5 then t.class = 9
        elseif r == 6 then t.quality, t.class, t.sub, t.loc, bound = 3, 4, 1, "INVTYPE_HEAD", true t.stats = {}
        elseif r == 7 then t.quality, t.class, t.sub, t.loc, t.level = 2, 4, 3, "INVTYPE_CHEST", 32 t.stats = { ITEM_MOD_STRENGTH_SHORT = 40 }
        elseif r == 8 then t.class, t.sub, t.loc = 2, 20, "INVTYPE_2HWEAPON" t.stats = {}
        elseif r == 9 then t.class = 1
        elseif r == 10 then t.quality, t.class, t.sub, t.loc, bad = 2, 4, 1, "INVTYPE_CHEST", false t.stats = { ITEM_MOD_INTELLECT_SHORT = 5 }
        elseif r == 11 then t.quality, t.class, t.sub, t.loc, t.use = 2, 4, 1, "INVTYPE_CHEST", "Boo" t.stats = {}
        elseif r == 12 then t.quality = 0 W.quests[#W.quests + 1] = "0/3 " .. t.name bad = false expect[id] = "quest"
        elseif r == 13 then t.class, t.sub = 6, 2
        elseif r == 14 then t.unloaded = true
        else t.class = 13 end
        if expect[id] == "quest" then t.quality = 1 t.class = 15 bad = true end
        W.Item(t) W.Put(id, math.random(1, 5), bound)
        if bad and r ~= 14 then never[id] = true else expect[id] = r ~= 14 and r ~= 10 or nil end
    end
    ns = W.Load() W.merchant = true
    W.Fire("MERCHANT_SHOW") W.Run(40)
    for _, id in ipairs(W.sold or {}) do ok(not never[id], "sold what must stay: " .. id) end
    for id, v in pairs(expect) do if v == true then ok(W.Count(id) == 0, "junk left although sales were dropped " .. id .. " round " .. round) end end
end

-- walking away in the middle of a sale without a close event: UseContainerItem asserts a vendor
fresh()
for i = 1, 40 do W.Item{ id = 800000 + i, name = "Gray" .. i, quality = 0, sell = 5 } W.Put(800000 + i) end
ns = W.Load() W.merchant = true W.Fire("MERCHANT_SHOW") W.Run(.6) W.merchant = false W.Run(30)
ok(#W.sold < 40 and not ns.selling, "a sale stops with the vendor")

-- 4. Auction
fresh()
local market = {}
ns = W.Load()
ns.Market(1)
local m, g = {}, {}
for id, e in pairs(ns.market) do table.insert(e.mat and m or g, id) end table.sort(m) table.sort(g)
fresh()
local wool, gem, green, cheap = m[20], m[60], g[3], m[100]
for _, id in ipairs({ wool, gem, cheap }) do W.Item{ id = id, name = "Mat" .. id, class = 7, sub = 5, sell = 10, stack = 20 } end
W.Item{ id = green, name = "Green", quality = 2, class = 4, sub = 1, loc = "INVTYPE_HEAD", inv = 1, sell = 300, level = 25, bind = 2, stats = { ITEM_MOD_SPIRIT_SHORT = 9 } }
W.Put(wool, 20) W.Put(wool, 7) W.Put(gem, 3) W.Put(green) W.Put(cheap, 5)
W.items[cheap].sell = 900000
ns = W.Load()
local ref = ns.Market(wool).ref
W.List(wool, 100, 1) W.List(wool, math.floor(ref / 100) * 100 + 200, 60) W.List(cheap, 300, 50)
W.List(green, 90000, 1)
W.Fire("AUCTION_HOUSE_SHOW") W.Run(1)
ok(ns.window:IsShown(), "the window opens at the auction house")
W.Run(20)
ok(ns.cdb.toVendor[cheap], "what the vendor pays more for goes to him")
local rows = ns.Post.List()
ok(#rows == 4, "four rows, one a kind")
for i = 1, 12 do W.Pad("PAD1") W.Run(3) end
ok(#W.posts == 3, "each press posts one lot: " .. #W.posts)
for _, p in ipairs(W.posts) do
    ok(p.dur == ns.Market(p.id).dur, "duration of the data")
    if p.id == wool then ok(p.n == 27 and p.price >= ref * .5, "both stacks, the bait is skipped") end
    if p.id == green then ok(p.price <= ns.Market(green).ref * 3, "never above three times the usual") end
end
ok(W.Count(cheap) == 5, "the vendor's item stays")
W.Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 21) W.Run(2)
ok(not ns.window:IsShown(), "it closes with the auction house")

-- what the data does not name: crates, blue gear, scrolls, recipes; what is held back; no price at a guess
do
    local function thing(id, o) local t = { id = id, name = "T" .. id, quality = 1, sell = 100, class = 15, sub = 0, stack = 20 }
        for k, v in pairs(o) do t[k] = v end W.Item(t) end
    local CRATE, SCROLL, POTION, BLUE, BLUE2, BOUND, GREEN, GREEN2, GREEN3, BAG, RECIPE, CHEAP, EPIC, QUEST = 248684, 955, 118, 700001, 700002, 700003, 700004, 700005, 700006, 700007, 700008, 700009, 700010, 700011
    local function gear(id, o) local t = { class = 4, sub = 1, loc = "INVTYPE_HEAD", inv = 1, quality = 3, level = 20, stack = 1, bind = 2, sell = 1000, stats = { ITEM_MOD_SPIRIT_SHORT = 5 } }
        for k, v in pairs(o or {}) do t[k] = v end thing(id, t) end
    local function setup(db, cdb)
        fresh(db, cdb)
        thing(CRATE, { class = 1, sell = 0, single = true }) thing(SCROLL, { class = 0, sub = 8 }) thing(POTION, { class = 0, sub = 1 })
        gear(BLUE) gear(BLUE2) gear(BOUND) gear(CHEAP) gear(EPIC, { quality = 4 })
        gear(GREEN, { quality = 2 }) gear(GREEN2, { quality = 2 }) gear(GREEN3, { quality = 2 })
        thing(BAG, { class = 1, stack = 1 }) thing(RECIPE, { class = 9, sub = 4, quality = 2, stack = 1 }) thing(QUEST, { class = 12 })
        for _, id in ipairs({ CRATE, SCROLL, POTION, BLUE, BLUE2, CHEAP, EPIC, GREEN, GREEN2, GREEN3, BAG, RECIPE }) do W.Put(id, id == SCROLL and 3 or 1) end
        W.Put(CRATE, 1) W.Put(BOUND, 1, true) W.Put(QUEST, 1)
        ns = W.Load()
        W.List(CRATE, 5000, 1) W.List(CRATE, 5500, 1) W.List(SCROLL, 100, 1) W.List(SCROLL, 700, 40) W.List(BLUE, 90000, 1) W.List(BLUE, 95000, 1)
        W.List(EPIC, 900000, 1) W.List(CHEAP, 500, 1) W.List(GREEN, 9000, 1) W.List(GREEN2, 1200, 1) W.List(RECIPE, 8000, 1)
    end
    setup()
    local gp, gi = GetProfessions, GetProfessionInfo
    GetProfessions = function() return 1, nil, nil, nil, 2 end
    GetProfessionInfo = function(i) return "P", nil, 50, 75, 0, 0, i == 1 and 171 or 185 end
    W.merchant = true W.Fire("MERCHANT_SHOW") W.Run(20)
    ok(#(W.sold or {}) == 0, "with room in the bags nothing goes to the vendor before the auction is asked")
    W.merchant = false W.Fire("MERCHANT_CLOSED")
    W.Fire("AUCTION_HOUSE_SHOW") W.Run(40)
    local function row(id) for _, r in ipairs(ns.Post.rows) do if r.id == id then return r end end end
    ok(row(CRATE) and row(CRATE).count == 2 and ns.Post.Price(row(CRATE)), "crates are offered")
    ok(ns.Post.Price(row(SCROLL)) == 700, "the scroll's bait lot is skipped")
    ok(ns.Post.Price(row(BLUE)) == 89100, "a blue thing at the live price")
    ok(row(EPIC) and row(RECIPE) and row(GREEN) and not row(BOUND) and not row(QUEST), "what else shows")
    ok(row(POTION).held and row(BAG).held, "useful things are held back in sight")
    ok(ns.Post.NoPrice(row(BLUE2)), "nobody sells it: no price")
    ok(row(CHEAP).vendor and row(CHEAP).hand, "a cheap blue thing is for the player's own hand")
    ok(row(GREEN2).vendor and row(GREEN3).vendor and not row(GREEN).vendor, "slow green gear goes to the vendor")
    ns.Post.List()
    local before = W.searches W.Run(30) W.Fire("BAG_UPDATE_DELAYED") W.Run(5) ok(W.searches == before, "no endless asking")
    W.posts = W.posts or {} local n = #W.posts W.press = true ns.Post.Press(row(BLUE2)) W.Run(1) ok(#W.posts == n, "no lot without a price")
    for _, id in ipairs({ CRATE, CRATE, SCROLL, BLUE, EPIC, GREEN, RECIPE }) do W.press = true ns.Post.Press(row(id)) W.Run(3) end
    ok(#W.posts == n + 7 and W.Count(CRATE) == 0 and W.Count(SCROLL) == 0, "all of it is posted: " .. #W.posts - n)
    GetProfessions, GetProfessionInfo = gp, gi
    ns.Post.Keep(row(POTION)) W.Run(1) ok(row(POTION) and not row(POTION).held, "X puts a held thing up")
    ns.Post.Keep(row(POTION)) W.Run(1) ok(row(POTION).mine, "and keeps it again")
    W.Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 21) W.Run(2)
    W.merchant = true W.Fire("MERCHANT_SHOW") W.Run(20)
    ok(has(W.sold, GREEN2) and has(W.sold, GREEN3) and #W.sold == 2 and W.Count(CHEAP) == 1 and W.Count(BLUE2) == 1, "only the slow green gear is sold")
    -- a blue thing the data names is not sold to a vendor by itself either
    setup()
    ns.cdb.toVendor = { [BLUE] = time(), [CHEAP] = time() }
    local market = ns.Market
    ns.Market = function(id) if id == BLUE then return { ref = 500, dur = 2 } end return market(id) end
    W.sold = {} W.merchant = true W.Fire("MERCHANT_SHOW") W.Run(20)
    ok(#W.sold == 0 and W.Count(BLUE) == 1 and W.Count(CHEAP) == 1, "no blue thing goes to the vendor")
    W.merchant = false ns.Market = market
    -- the player bought scrolls to use; broken saves
    setup({ offer = 3, seen = { a = 1, b = { price = "x", at = 1 } }, worth = { [1] = "z" } }, { supplies = { [SCROLL] = true } })
    W.Fire("AUCTION_HOUSE_SHOW") W.Run(40)
    ok(row(SCROLL).held and next(ns.db.worth) == GREEN, "own supplies stay")
    -- nobody sells it today, but the price of the last visit is known
    setup({ seen = { [BLUE2 .. ":0:0"] = { price = 40000, at = time() } } })
    W.Fire("AUCTION_HOUSE_SHOW") W.Run(40)
    local p, old = ns.Post.Price(row(BLUE2)) ok(p and old, "the last price seen")
end

-- confirm asked by the game, keep, a silent house, a fight
fresh()
W.Item{ id = wool, name = "Mat", class = 7, sub = 5, sell = 10 } W.Put(wool, 20) W.confirm, W.silent = true, true
ns = W.Load() W.Fire("AUCTION_HOUSE_SHOW") W.Run(40)
ok(ns.Post.Price(ns.Post.rows[1]), "no answer: the usual price")
W.Pad("PAD1") W.Run(.2) ok(ns.Post.rows[1].confirm, "asks to confirm") W.Pad("PAD1") W.Run(2)
ok(#W.posts == 1, "confirmed by the second press")
W.Put(wool, 5) W.Fire("BAG_UPDATE_DELAYED") W.Run(2)
W.Pad("PAD3") W.Run(2) ok(ns.db.keep[wool], "X keeps it") W.Pad("PAD1") W.Run(2) ok(#W.posts == 1, "a kept item is not posted")
W.Fire("PLAYER_REGEN_DISABLED") W.combat = true W.Run(1) ok(not ns.window:IsShown() and #W.blocked == 0, "hidden in a fight")

-- 5. Upgrades
fresh()
armor(1, 5) W.worn[5] = { id = 1, link = W.Link(1) }
armor(21, 8) armor(22, 15) armor(23, 40) armor(24, 30, { level = 45 }) armor(25, 50, { sub = 4 })
armor(26, 12, { loc = "INVTYPE_HEAD", inv = 1, unloaded = true })
W.List(21, 1000) W.List(22, 20000) W.List(23, 900000) W.List(24, 100) W.List(25, 100) W.List(26, 5000) W.List(22, 25000)
ns = W.Load() W.Fire("AUCTION_HOUSE_SHOW") W.Run(2)
W.Pad("PADRSHOULDER") W.Run(1) W.Pad("PAD4") W.Run(60)
local names = {}
for _, v in ipairs(ns.Upgrades.List()) do names[v.row.info.id] = v end
ok(names[21] and names[22] and names[23] and names[26], "finds the upgrades of each price")
ok(not names[24] and not names[25], "not what the level or armour forbids")
ok(names[23].dim and not names[22].dim, "too dear is dim")
ok(not ns.scanning and not ns.Upgrades.scan, "the scan ends")
-- buy the best one
local v
for i = 1, 5 do
    W.Run(.1)
    v = ns.Upgrades.List()[1]
end
local gold = W.money
W.Pad("PAD1") W.Run(2) ok(W.money == gold, "the first press only asks the price")
W.Pad("PAD1") W.Run(2) ok(#W.mail == 1 and W.money < gold, "the second one buys")
local bought = W.mail[1]
W.Fire("AUCTION_HOUSE_CLOSED") W.Put(bought) W.Fire("BAG_UPDATE_DELAYED") W.Run(10)
ok(W.worn[W.items[bought].loc == "INVTYPE_HEAD" and 1 or 5].id == bought, "what was bought is worn without the switch")
-- closed in the middle of a scan
W.Fire("AUCTION_HOUSE_SHOW") W.Run(1) W.Pad("PADRSHOULDER") W.Pad("PAD4") W.Run(1) W.Fire("AUCTION_HOUSE_CLOSED") W.Run(60)
ok(not ns.scanning and not ns.Upgrades.scan, "a scan ends with the auction house")

-- 6. Every class judges without an error
fresh()
ns = W.Load()
for class, c in pairs(ns.Classes) do
    for t = 1, 3 do
        fresh() W.class, W.tab, W.dual = class, t, class == "ROGUE"
        armor(1, 5, { sub = 1 }) armor(2, 9, { sub = 1, stats = { ITEM_MOD_INTELLECT_SHORT = 9, ITEM_MOD_AGILITY_SHORT = 9, ITEM_MOD_SPELL_POWER_SHORT = 4, ITEM_MOD_STAMINA_SHORT = 5 } })
        W.worn[5] = { id = 1, link = W.Link(1) } W.Put(2, 1, true)
        ns = W.Load() W.Run(5)
        ok(ns.Spec(), "a spec for " .. class .. t)
        ok(W.worn[5].id == 2 or ns.Spec().str, class .. t .. " takes caster or agility cloth over strength")
        ok(#ns.Upgrades.Passes() > 10, "passes")
    end
end
-- 7. Who does it: another addon, a wish of the player, the pause
fresh()
ns = W.Load()
local A = ns.Auto
ok(ns.Does("quests") and ns.Does("repair") and not ns.Does("talents") and not ns.Does("roll"), "defaults")
W.addons.EllesmereUIQoL, EllesmereUIDB = true, { quickLoot = true }
ok(not ns.Does("repair") and A.Who("repair") == "EllesmereUI", "EllesmereUI repairs unless told not to")
ok(not ns.Does("loot") and ns.Does("open") and ns.JunkSeller(), "its other switches one by one")
EllesmereUIDB.autoRepair = false ok(ns.Does("repair"), "it stopped: we do it again")
RXP = { settings = { profile = { enableQuestAutomation = true } } }
ok(not ns.Does("quests") and A.Who("quests") == "RestedXP", "RestedXP takes quests")
A.Press(A.by.quests) ok(ns.Does("quests") and A.Mode("quests") == "on", "a press: we do it all the same")
A.Press(A.by.quests) ok(not ns.Does("quests") and A.Mode("quests") == "off", "then off")
A.Press(A.by.quests) ok(A.Mode("quests") == "auto", "then by itself again")
RXP = 5 ok(ns.Does("quests"), "an odd global is no error") RXP, EllesmereUIDB = nil, nil
ns.paused = true ok(not ns.Does("quests") and not ns.Does("mail"), "pause stops all")
fresh({ auto = 7, angle = "x" }, { auto = false, ranks = 3, build = 9, group = "x", role = {} })
ns = W.Load() ns.PocketTest = ns.Group.Role() ok(ns.db.angle == 200 and ns.TalentLine(), "broken saves of version 2")
for _, f in ipairs(ns.Auto.list) do ok(f.name and f.icon and ns.Auto.Mode(f.key), "row " .. f.key) end

-- 8. Quests
fresh()
armor(1, 5) armor(31, 9) armor(32, 30) armor(33, 60, { level = 50, sell = 90000 }) armor(34, 1, { sell = 7000 })
W.worn[5] = { id = 1, link = W.Link(1) }
ns = W.Load()
W.gActive, W.gAvail = { { questID = 5, isComplete = false }, { questID = 6, isComplete = true } }, { { questID = 7 } }
W.Fire("GOSSIP_SHOW") ok(W.Did("active 6") == 1 and W.Did("avail 7") == 0, "hands in first")
W.gActive = {} W.gAvail = { { questID = 8, isTrivial = true }, { questID = 9, repeatable = true }, { questID = 155 }, { questID = 7 } }
W.Fire("GOSSIP_SHOW") ok(W.Did("avail 7") == 1 and #W.did == 2, "skips gray, endless and escorts")
W.Fire("GOSSIP_SHOW") ok(W.Did("avail 7") == 1, "a refused one is not tried in a loop")
W.quest = 7 W.Fire("QUEST_DETAIL") ok(W.Did("accept 7") == 1, "accepts")
do -- the client calls green quests trivial too: the level has the last word
    local level = W.level
    W.level, W.gAvail = 45, { { questID = 11, isTrivial = true, questLevel = 35 }, { questID = 12, isTrivial = true, questLevel = 39 } }
    W.Fire("GOSSIP_SHOW") ok(W.Did("avail 11") == 0 and W.Did("avail 12") == 1, "a green quest at 45 is taken, a gray one is not")
    W.trivial, C_QuestLog.GetQuestDifficultyLevel = 12, function() return 39 end
    W.quest = 12 W.Fire("QUEST_DETAIL") ok(W.Did("accept 12") == 1, "and accepted")
    W.level, W.trivial, C_QuestLog.GetQuestDifficultyLevel = level, nil, nil
end
W.quest = 155 W.Fire("QUEST_DETAIL") ok(W.Did("accept 155") == 0, "an escort waits for the player")
W.quest, W.questPvp = 10, true W.Fire("QUEST_DETAIL") ok(W.Did("accept 10") == 0, "so does PvP") W.questPvp = false
W.qlog = { [7] = 1 } W.quest = 7 W.Fire("QUEST_PROGRESS") ok(W.Did("complete 7") == 1, "goes on")
W.questCost = 100 W.Fire("QUEST_PROGRESS") ok(W.Did("complete 7") == 1, "not for money") W.questCost = 0
W.quest = 20 W.Fire("QUEST_PROGRESS") ok(W.Did("complete 20") == 0, "a trade that is no quest of ours")
W.quest = 7 W.choices = {} W.Fire("QUEST_COMPLETE") ok(W.Did("reward 0") == 1, "no choice")
W.choices = { 31, 32, 33 } W.did = {} W.Fire("QUEST_COMPLETE") W.Run(5) ok(#W.did == 0, "several rewards: always the player")
W.choices = { 31 } W.Fire("QUEST_COMPLETE") ok(W.Did("reward 1") == 1, "a single one is no choice") W.did = {}
W.gAvail, W.gOpts = {}, { { gossipOptionID = 3, status = 0 } } W.Fire("GOSSIP_SHOW") ok(W.Did("say 3") == 1, "a single line")
W.gOpts = { { gossipOptionID = 4, status = 0 } } W.inside = "party" W.Fire("GOSSIP_SHOW") ok(W.Did("say 4") == 0, "not in a dungeon") W.inside = nil

-- 9. Trainer, repair, ranks
fresh()
W.money = 1000
W.train = { { name = "A", cost = 100 }, { name = "B", cost = 100, after = "A" }, { name = "C", cost = 5000 }, { name = "D", cost = 50 } }
ns = W.Load() W.Fire("TRAINER_SHOW") W.Run(6)
ok(W.Did("learn A") == 1 and W.Did("learn B") == 1 and W.Did("learn D") == 1 and #W.train == 1 and W.money == 750, "learns all it can pay")
W.train, W.trainerType = { { name = "P", cost = 1 } }, 3 W.Fire("TRAINER_SHOW") W.Run(3) ok(W.Did("learn P") == 0, "no pet trainer")
W.trainerType, W.tradeskill = 0, true W.Fire("TRAINER_SHOW") W.Run(3) ok(W.Did("learn P") == 0, "no profession")
W.damage, W.merchant = 200, true W.Fire("MERCHANT_SHOW") W.Run(1) ok(W.Did("repair") == 1, "repairs") W.merchant = false W.Fire("MERCHANT_CLOSED")
W.book = { { id = 1, name = "Bolt" }, { id = 5, name = "Heal" } } W.Fire("SPELLS_CHANGED") W.Run(3)
W.bars = { [3] = 1, [4] = 77, [9] = 1 }
W.book = { { id = 1, name = "Bolt", low = true }, { id = 2, name = "Bolt" }, { id = 9, name = "Heal", future = true }, { id = 5, name = "Heal" } }
W.combat = true W.Fire("LEARNED_SPELL_IN_SKILL_LINE") W.Run(3) ok(W.bars[3] == 1, "not in a fight")
W.combat = false W.Fire("PLAYER_REGEN_ENABLED") W.Run(3) ok(W.bars[3] == 2 and W.bars[9] == 2 and W.bars[4] == 77, "the new rank is on the bars")
W.bars[3] = 1 W.Fire("SPELLS_CHANGED") W.Run(3) ok(W.bars[3] == 1, "a lower rank put there later stays")

-- 10. Mail
fresh()
W.Item{ id = 50, name = "Ore", class = 7, sub = 7, sell = 1 }
W.inbox = { { money = 100 }, { money = 100 }, { items = { 50, 50 } }, { cod = 500, items = { 50 } }, { gm = true, items = { 50 } }, { money = 7, refuse = true }, { money = 30, items = { 50 } } }
ns = W.Load() W.at = "MailInfo" W.money = 0 W.Fire("MAIL_SHOW") W.Fire("MAIL_INBOX_UPDATE") W.Run(20)
ok(W.money == 230 and W.Count(50) == 3 and #W.inbox == 3, "takes all but COD, GM and what the game refuses")
fresh() W.Item{ id = 50, name = "Ore", class = 7, sub = 7, sell = 1 } W.freeMax = 0 W.inbox = { { items = { 50 } }, { money = 5 } }
ns = W.Load() W.at = "MailInfo" W.money = 0 W.Fire("MAIL_SHOW") W.Fire("MAIL_INBOX_UPDATE") W.Run(10) ok(W.money == 5 and W.Count(50) == 0, "full bags: only the money")

fresh() ns = W.Load() W.at = "MailInfo" W.money = 0 W.Fire("MAIL_SHOW") W.Fire("MAIL_INBOX_UPDATE") W.Run(2) W.inbox = { { money = 9 } } W.Fire("MAIL_INBOX_UPDATE") W.Run(5)
ok(W.money == 9, "letters that load late")

-- 11. Loot, containers, bags
fresh()
W.Item{ id = 60, name = "Clam", opens = true } W.Item{ id = 61, name = "Box" } W.Item{ id = 62, name = "Bag", class = 1, sub = 0, level = 1 }
W.Put(60, 2) W.Put(61) W.at = "MailInfo"
ns = W.Load() W.Run(5) ok(W.Did("open 60") == 0, "nothing is opened at a mailbox")
W.at = nil W.Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", "MailInfo") W.Run(8) ok(W.Did("open 60") == 2, "both clams")
-- No event may be needed: a cast that ends, an item that loads late, a slot let go, a refusal.
do local cast = UnitCastingInfo W.did = {}
UnitCastingInfo = function() return "Skinning" end W.Put(60) W.Fire("BAG_UPDATE_DELAYED") W.Run(9) ok(W.Did("open 60") == 0, "not over a cast")
UnitCastingInfo = cast W.Run(4) ok(W.Did("open 60") == 1, "after the cast without an event")
W.Item{ id = 63, name = "Late", opens = true } W.items[63].bare = true W.Put(63) W.Fire("BAG_UPDATE_DELAYED") W.Run(5) ok(W.Did("open 63") == 0, "tooltip not there yet")
W.items[63].bare = nil W.Run(4) ok(W.Did("open 63") == 1, "opened once it is")
local b, s = W.Put(60) W.bags[b][s].locked = true W.Fire("BAG_UPDATE_DELAYED") W.Run(5) W.bags[b][s].locked = nil W.Run(4) ok(W.Did("open 60") == 2, "a slot let go")
W.refuse, W.refused = true, 0 W.Put(60) W.Fire("BAG_UPDATE_DELAYED") W.Run(300) ok(W.refused >= 4 and W.refused <= 9, "a refusal is no loop: " .. W.refused)
W.refuse = nil W.Run(130) ok(W.Did("open 60") == 3, "and never the end")
W.freeMax = 0 W.Put(60) W.Fire("BAG_UPDATE_DELAYED") W.Run(10) ok(W.Did("open 60") == 3, "no room")
W.freeMax = nil W.Fire("BAG_UPDATE_DELAYED") W.Run(3) ok(W.Did("open 60") == 4, "room again")
W.loot = {} W.Fire("LOOT_OPENED") W.Put(60) W.Fire("BAG_UPDATE_DELAYED") W.Run(4) ok(W.Did("open 60") == 5, "an empty loot window that never closed")
W.Fire("LOOT_CLOSED") W.merchant = true W.Fire("MERCHANT_SHOW") W.Put(60) W.Fire("BAG_UPDATE_DELAYED") W.Run(4) local n = W.Did("open 60")
W.merchant = false W.Run(4) ok(n == 5 and W.Did("open 60") == 6, "walked away from a vendor, no event came") end
W.loot = { 1, "locked", 1 } W.Fire("LOOT_READY", false) ok(W.Did("loot 3") == 1 and W.Did("loot 1") == 1 and W.Did("loot 2") == 0, "loot")
W.Fire("LOOT_READY", true) ok(W.Did("loot 3") == 1, "the game's own auto loot is left alone")
W.Fire("LOOT_BIND_CONFIRM", 1) ok(W.Did("bind 1") == 1, "alone it binds") W.party = { { name = "X" } } W.Fire("LOOT_BIND_CONFIRM", 2) ok(W.Did("bind 2") == 0, "not in a group")
W.Put(62) W.Fire("BAG_UPDATE_DELAYED") W.Run(3) ok(W.Count(62) == 1, "no place for the bag")
W.bagSlots[33] = nil W.Fire("BAG_UPDATE_DELAYED") W.Run(3) ok(W.Did("bag 62@33") == 1, "a bag into the empty place")
armor(1, 5) armor(63, 20) armor(64, 1) armor(65, 50, { quality = 4 }) W.worn[5] = { id = 1, link = W.Link(1) }
W.Fire("START_LOOT_ROLL", 63) W.Run(1) ok(W.Did("roll 63=1") == 0, "rolls only when asked") ns.Auto.Press(ns.Auto.by.roll)
for i = 63, 65 do W.Fire("START_LOOT_ROLL", i) end W.Run(2)
ok(W.Did("roll 63=1") == 1 and W.Did("roll 64=2") == 1 and W.Did("roll 65=1") == 0, "need, greed, an epic is the player's")

-- 12. Summons, invitations, death
fresh()
ns = W.Load() W.summon = W.now + 120 W.combat = true W.Fire("CONFIRM_SUMMON", 0, false) W.Run(5) ok(W.Did("summon") == 0 and #W.blocked == 0, "not in a fight")
W.combat = false W.Fire("PLAYER_REGEN_ENABLED") W.Run(3) ok(W.Did("summon") == 1, "after it")
W.summon = W.now + 1 W.Fire("CONFIRM_SUMMON", 0, false) W.Run(5) ok(W.Did("summon") == 1, "too late")
W.Fire("PARTY_INVITE_REQUEST", "Bob", false, false, true, true, false, false, "nobody") ok(W.Did("join") == 0, "no stranger")
W.Fire("PARTY_INVITE_REQUEST", "Ann", false, false, true, true, false, false, "friend") ok(W.Did("join") == 1, "a friend")
ns.Group.on = true W.Fire("PARTY_INVITE_REQUEST", "Bob", false, false, true, true, false, false, "nobody") ok(W.Did("join") == 2, "anyone while searching") ns.Group.on = false
W.fighting = "Priest" W.Fire("RESURRECT_REQUEST", "Priest") ok(W.Did("res") == 0, "the healer fights") W.fighting = nil W.Fire("RESURRECT_REQUEST", "Priest") ok(W.Did("res") == 1, "res")
W.dead = true W.Fire("PLAYER_DEAD") W.Run(3) ok(W.Did("release") == 1, "alone it releases") W.inside = "party" W.Fire("PLAYER_DEAD") W.Run(3) ok(W.Did("release") == 1, "not in a dungeon")

-- 13. Talents: every build to the end, one point a level
local builds = ns.Builds
for key in pairs(builds) do
    if key ~= "DRUID_FERALTANK" then
        fresh() W.class = key:match("^[A-Z]+")
        ns = W.Load()
        local total, last = 0, {}
        for _, s in ipairs(ns.BuildSteps(key)) do total = total + s.rank - (last[s.node] or 0) last[s.node] = s.rank end
        ok(total == 51, key .. " has 51 points: " .. total)
        ns.cdb.build = key W.points = 3 W.Fire("PLAYER_LEVEL_UP") W.Run(20) ok(W.points == 3, "nothing before it is switched on")
        ns.Auto.Press(ns.Auto.by.talents) W.Run(5) ok(W.points == 0, key .. " spends at once")
        ok(W.ranks[ns.BuildSteps(key)[1].node], "from the start of the order")
        W.points = 48 W.Fire("PLAYER_LEVEL_UP") W.Run(12) ok(W.points == 0, key .. " to the end")
        for n, r in pairs(last) do ok(W.ranks[n] == r, "rank") end
        ok(ns.NextTalent() == nil, "done")
    end
end
fresh() W.class = "MAGE" ns = W.Load() ns.Auto.Press(ns.Auto.by.talents) W.Run(2)
W.points, W.combat = 1, true W.Fire("PLAYER_LEVEL_UP") W.Run(30) ok(W.points == 1 and #W.blocked == 0, "waits for the end of the fight")
W.combat = false W.commitFails = 1 W.Fire("PLAYER_REGEN_ENABLED") W.Run(5) ok(W.points == 1, "refused") W.Run(30) ok(W.points == 0, "tried again")
W.group = 2 W.points = 1 W.Fire("PLAYER_LEVEL_UP") W.Run(20) ok(W.points == 1, "the second set of talents is left alone") W.group = 1
ns.NextBuild() ok(ns.Auto.Mode("talents") == "off", "another build does not spend by itself")

-- 14. A group for a dungeon
fresh()
W.lfg = { { name = "Tank One", t = true }, { name = "Heal One", h = true }, { name = "Heal Two", h = true, age = 1 }, { name = "Dps A", d = true }, { name = "Dps B", d = true, t = true }, { name = "Low", d = true, level = 12 },
    { name = "Pair", d = true, n = 2 }, { name = "Other", d = true, acts = { 13 } }, { name = "Gone", d = true, gone = true } }
ns = W.Load() W.class = "WARRIOR" local G = ns.Group
PocketHelper_Toggle() W.Run(1) ok(ns.window:IsShown() and #G.List() == 2, "the dungeons of the level, away from the auction house")
W.Pad("PAD3") ok(G.Role() == "TANK" or G.Role() == "DAMAGER", "role") ns.cdb.role = "DAMAGER"
W.Pad("PAD1") W.Run(1) W.Pad("PAD4") W.Run(1) ok(W.listing and W.Did("search") == 0 and #W.blocked == 0, "the first press lists")
W.Pad("PAD1") W.Run(2) ok(W.Did("search") == 1 and #W.blocked == 0, "the second searches")
ok(W.Did("invite Tank One") + W.Did("invite Dps B") >= 1 and W.Did("invite Heal Two") == 1 and W.Did("invite Heal One") == 0, "one healer, the latest")
ok(W.Did("invite Low") + W.Did("invite Pair") + W.Did("invite Other") + W.Did("invite Gone") == 0, "nobody who does not fit")
local free = G.Open() ok(free.TANK == 0 and free.HEALER == 0, "no second tank or healer")
W.Fire("CHAT_MSG_SYSTEM", "Heal Two declines your group invitation.") ok(W.Did("invite Heal One") == 1, "a refusal: the next one at once")
W.Pad("PAD1") W.Run(1) ok(W.Did("search") == 1, "not too often") W.Run(3) W.Pad("PAD1") W.Run(1) ok(W.Did("search") == 2 and W.Did("invite Heal Two") == 1, "who refused is left alone")
W.party = { { name = "Tank One", role = "TANK" }, { name = "Heal One" }, { name = "Dps A" }, { name = "Dps B" } } W.Fire("GROUP_ROSTER_UPDATE") W.Run(1)
ok(G.done and next(G.pending) == nil, "complete")
table.remove(W.party, 2) W.lfg = { { name = "Heal New", h = true } } W.Fire("GROUP_ROSTER_UPDATE") W.Run(4) ok(not G.done, "someone left") W.Pad("PAD1") W.Run(2) W.Run(3) W.Pad("PAD1") W.Run(1)
ok(W.Did("invite Heal New") == 1, "a new healer")
W.Run(70) ok(G.pending["Heal New"] == nil, "no answer in time")
W.leader = false W.Fire("PARTY_LEADER_CHANGED") W.Run(1) ok(not G.on, "somebody else leads: it stops")
ok(#W.blocked == 0, "nothing the game blocks: " .. table.concat(W.blocked, ","))
W.leader, W.party = true, {} G.Start() W.Fire("PLAYER_REGEN_DISABLED") W.combat = true G.Press() W.Run(2) ok(true, "a fight")
-- 15. Places
local function gear(cdb, two)
    fresh(nil, cdb)
    armor(1, 5) armor(2, 12) armor(3, 5, { loc = "INVTYPE_FINGER", sub = 0 }) armor(4, 9, { loc = "INVTYPE_FINGER", sub = 0, sell = 100 })
    W.worn[5], W.worn[11], W.worn[12] = { id = 1, link = W.Link(1) }, { id = 3, link = W.Link(3) }, { id = 3, link = W.Link(3) }
    W.Put(2, 1, true) W.Put(4, 1, true)
    ns = W.Load() W.Run(15)
end
gear() ok(W.worn[5].id == 2 and (W.worn[11].id == 4 or W.worn[12].id == 4), "all places at first")
gear({ slots = { ring = "off" } }) ok(W.worn[5].id == 2 and W.worn[11].id == 3 and W.worn[12].id == 3, "no rings")
W.merchant = true W.Fire("MERCHANT_SHOW") W.Run(10) ok(W.Count(4) == 1, "the better ring is not sold") W.merchant = false
gear({ slots = { chest = "tell" } }) ok(W.worn[5].id == 1, "only told")
local said = 0 for _, t in ipairs(W.printed) do if t:find("Armor2", 1, true) and t:find("улучшение", 1, true) then said = said + 1 end end ok(said == 1, "told once: " .. said)
gear({ slots = 5, loose = { chest = "x" } }) ok(W.worn[5].id == 2, "broken saves")
ns.OpenOn("SlotTab") W.Run(1)
W.Pad("PAD1") W.Run(1) ok(ns.SlotTab.Mode("head") == "tell" and ns.SlotTab.Mode("feet") == "tell" and ns.SlotTab.Mode("ring") == "wear", "all armour in one press")
W.Pad("PAD3") W.Run(1) ok(ns.SlotTab.Boe("chest") and not ns.SlotTab.Boe("ring"), "loose armour, not rings")
W.Pad("PADDDOWN") W.Run(1) W.Pad("PAD1") W.Run(1) ok(ns.SlotTab.Mode("head") == "off" and ns.SlotTab.Mode("feet") == "tell", "one place")
ok(ns.SlotTab.List()[1].right == "по-разному", "they differ")
-- a loose chest with only that place allowed
fresh(nil, { loose = { chest = true } }) armor(1, 5) armor(2, 12) armor(5, 12, { loc = "INVTYPE_HEAD" }) W.worn[5] = { id = 1, link = W.Link(1) } W.Put(2) W.Put(5)
ns = W.Load() W.Run(15) ok(W.worn[5].id == 2 and not W.worn[1], "loose gear only where it is allowed")
-- a two-hander must not push out a left hand that is off
fresh(nil, { slots = { off = "off" } })
W.Item{ id = 10, name = "One", quality = 2, loc = "INVTYPE_WEAPON", class = 2, sub = 7, sell = 10, stats = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5 } }
W.Item{ id = 11, name = "Two", quality = 2, loc = "INVTYPE_2HWEAPON", class = 2, sub = 8, sell = 10, bind = 1, stats = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 45 } }
W.Item{ id = 12, name = "Shield", quality = 2, loc = "INVTYPE_SHIELD", class = 4, sub = 6, sell = 10, stats = {} }
W.worn[16], W.worn[17] = { id = 10, link = W.Link(10) }, { id = 12, link = W.Link(12) } W.Put(11, 1, true)
ns = W.Load() W.Run(10) ok(W.worn[16].id == 10 and W.worn[17].id == 12, "the shield stays")
for class in pairs(ns.Classes) do fresh() W.class = class ns = W.Load() ok(#ns.SlotTab.List() == 16, "rows " .. class) end

-- 16. Quests in the bags, supplies, room, the rest
fresh()
W.Item{ id = 80, name = "Head", class = 12, starts = 700 } W.Item{ id = 81, name = "Old", class = 12, starts = 701 } W.Item{ id = 82, name = "Late", class = 12, starts = 702, level = 50 }
W.Item{ id = 83, name = "Escort", class = 12, starts = 155 } W.finished = 701
for i = 80, 83 do W.Put(i) end W.at = "MailInfo"
ns = W.Load() W.Run(5) ok(#W.did == 0, "nothing at a mailbox")
W.at = nil W.combat = true W.Fire("BAG_UPDATE_DELAYED") W.Run(4) ok(#W.did == 0, "nor in a fight") W.combat = false
W.Fire("BAG_UPDATE_DELAYED") W.Run(20) ok(W.Did("accept 700") == 1 and #W.did == 2, "the open one only: " .. table.concat(W.did, ";"))
fresh() RXP = { settings = { profile = { enableQuestAutomation = true } } } W.Item{ id = 80, name = "Head", class = 12, starts = 700 } W.Put(80)
ns = W.Load() W.Run(8) ok(W.Did("accept 700") == 1, "also beside RestedXP") RXP = nil
fresh() W.Item{ id = 60, name = "Box", opens = true, locked = true } W.Put(60) ns = W.Load() W.Run(5) ok(W.Did("open 60") == 0, "locked")
W.items[60].locked = nil W.Fire("BAG_UPDATE_DELAYED") W.Run(5) ok(W.Did("open 60") == 1, "picked: it opens")
fresh() W.class, W.money, W.merchant = "PRIEST", 100000, true W.goods = { { id = 159, price = 25, pack = 5 }, { id = 1708, price = 1000, pack = 5 }, { id = 4544, price = 1000, pack = 5 }, { id = 17028, price = 700 } }
W.Item{ id = 1708, name = "Water" } W.Put(1708, 8) ns = W.Load() W.Fire("MERCHANT_SHOW") W.Run(5)
ok(W.Count(1708) == 23 and W.Count(159) == 0 and W.Count(4544) == 10 and W.Count(17028) == 0, "food and water of the level, no candle without its spell")
W.Fire("MERCHANT_SHOW") W.Run(5) ok(W.Count(1708) == 23, "enough is enough")
fresh() W.class, W.money, W.merchant = "PRIEST", 6000, true W.goods = { { id = 1708, price = 1000, pack = 5 } } ns = W.Load() W.Fire("MERCHANT_SHOW") W.Run(5) ok(W.money == 5000, "a fifth of the money at most")
fresh() W.class, W.money, W.merchant = "HUNTER", 100000, true W.goods = { { id = 3030, price = 10, pack = 200 } }
W.Item{ id = 90, name = "Bow", class = 2, sub = 2, loc = "INVTYPE_RANGED", stats = {} } W.worn[18] = { id = 90, link = W.Link(90) } ns = W.Load() W.Fire("MERCHANT_SHOW") W.Run(5) ok(W.Count(3030) == 800, "arrows")
fresh() W.Item{ id = 70, name = "Claw", quality = 0, sell = 5 } W.Item{ id = 71, name = "Fang", quality = 0, sell = 50 } W.Item{ id = 72, name = "Good", quality = 1, sell = 1 }
W.freeMax = 0 W.Put(71) W.Put(70, 3) W.Put(72) ns = W.Load() W.Run(3) ok(PocketHelperRoom and PocketHelperRoom:IsShown(), "full bags: the button")
do -- the icon: what goes, how much it is worth, two presses; it stays while the bags are full
    local tip, room = {}, PocketHelperRoom
    GameTooltip = { SetOwner = function(t, o) t.owner = o for i = #tip, 1, -1 do tip[i] = nil end end, GetOwner = function(t) return t.owner end, Hide = function(t) t.owner = nil end, Show = function() end,
        SetText = function(_, s) tip[#tip + 1] = s end, AddLine = function(_, s) tip[#tip + 1] = s end }
    local function said(s) return table.concat(tip, "\n"):find(s, 1, true) end
    local function tap() W.press = true room.scripts.OnClick(room) W.press = nil end
    room.scripts.OnEnter(room) ok(said(ns.L.SLOTS_FREE:format(0, 80)) and said("Claw") and said(" x3 (") and said("15") and said(ns.L.DROP_TWICE), "the tooltip: " .. table.concat(tip, " / "))
    tap() ok(W.Did("delete 70") == 0 and said(ns.L.DROP_AGAIN), "the first press only shows") W.Run(6) ok(said(ns.L.DROP_TWICE), "for five seconds") tap() ok(W.Did("delete 70") == 0, "then it asks again")
    tap() ok(W.Did("delete 70") == 1 and #W.blocked == 0 and W.Count(72) == 1 and said("Fang") and said(ns.L.DROP_TWICE), "the cheapest gray, the next one asks anew")
    tap() W.Put(70) tap() ok(W.Did("delete 71") == 0 and W.Did("delete 70") == 1, "a cheaper one came in between: asked again")
    tap() ok(W.Did("delete 70") == 2, "and thrown out") tap() tap() ok(W.Count(71) == 0, "one after another")
    ok(room:IsShown() and said(ns.L.NOTHING_GREY), "nothing gray left: still there") tap() tap() ok(W.Count(72) == 1, "never anything but gray")
    W.Run(600) ok(room:IsShown(), "it stays")
    ns.atAuction = true ns.RoomChip() ok(room:IsShown(), "at the auction house too") ns.atAuction = nil
    W.combat = true W.Fire("PLAYER_REGEN_DISABLED") ok(not room:IsShown() and not GameTooltip.owner, "not in a fight") W.Fire("BAG_UPDATE_DELAYED") W.Run(1) ok(not room:IsShown(), "whatever comes in")
    W.combat = false W.Fire("PLAYER_REGEN_ENABLED") for _ = 1, 6 do W.Run(.2) W.Fire("BAG_UPDATE_DELAYED") end ok(room:IsShown(), "back after it, also in a stream of events")
    ns.Auto.Press(ns.Auto.by.space) ok(not room:IsShown(), "switched off at once") ns.Auto.Press(ns.Auto.by.space) ok(room:IsShown(), "and on")
    W.freeMax = nil W.Fire("BAG_UPDATE_DELAYED") W.Run(2) ok(not room:IsShown(), "room again")
    -- room in the reagent bag alone is no room, whatever family the game gives it
    local real = C_Container.GetContainerNumFreeSlots C_Container.GetContainerNumFreeSlots = function(b) return b == 5 and 9 or 0, 0 end
    W.Fire("BAG_UPDATE_DELAYED") W.Run(2) ok(room:IsShown() and ns.FreeSlots() == 0, "the reagent bag does not count") C_Container.GetContainerNumFreeSlots = real
    GameTooltip = nil W.Fire("BAG_UPDATE_DELAYED") W.Run(2)
end
-- Polestar's own button goes while ours is on
do
    local set, sets = true, 0
    Polestar = { Get = function(p) if p == "qol.bagSpace" then return set end end, Set = function(p, v) if p == "qol.bagSpace" then set, sets = v, sets + 1 end end }
    W.Fire("PLAYER_ENTERING_WORLD") ok(set == false and ns.db.poleBag, "hidden by itself") W.Fire("PLAYER_ENTERING_WORLD") ok(sets == 1, "once")
    ns.Auto.Press(ns.Auto.by.space) ok(set == true and not ns.db.poleBag, "ours off: it is back") ns.Auto.Press(ns.Auto.by.space) ok(set == false, "ours on: hidden")
    W.Fire("PLAYER_LOGOUT") ok(set == true and not ns.db.poleBag, "given back at the exit") W.Fire("PLAYER_ENTERING_WORLD")
    ns.db.hidePole = false ns.PoleBag() ok(set == true, "its switch") W.Fire("PLAYER_ENTERING_WORLD") ok(set == true, "stays")
    ns.db.hidePole, set = true, false W.Fire("PLAYER_ENTERING_WORLD") W.Fire("PLAYER_LOGOUT") ok(set == false, "switched off by the player: never switched on")
    for _, odd in ipairs({ 5, {}, { Get = 1, Set = 1 }, { Get = function() error("x") end, Set = function() end }, { Get = function() return true end, Set = function() error("x") end }, { Get = function() return "x" end, Set = function() end } }) do
        Polestar = odd W.Fire("PLAYER_ENTERING_WORLD") W.Fire("PLAYER_LOGOUT") ok(not ns.db.poleBag, "an odd Polestar") end
    Polestar = nil
end
W.Fire("DUEL_REQUESTED", "Bob") ok(W.Did("noduel") == 0, "duels only when asked") ns.Auto.Press(ns.Auto.by.duel) W.Fire("DUEL_REQUESTED", "Bob") ok(W.Did("noduel") == 1, "then declined")
W.ghost = true W.Fire("CORPSE_IN_RANGE") W.Run(2) ok(W.Did("rise") == 0, "off at first") ns.Auto.Press(ns.Auto.by.corpse) W.delay = 10 W.Fire("CORPSE_IN_RANGE") W.Run(3) ok(W.Did("rise") == 0, "waits") W.delay = 0 W.Run(10) ok(W.Did("rise") == 1, "rises")
ns.Auto.Press(ns.Auto.by.share) W.party = { { name = "X" } } W.Fire("QUEST_ACCEPTED", 33) W.Run(2) ok(W.Did("share 33") == 1, "shares")

-- 17. What a weapon is, and the two sides
local function weapon(id, name, loc, sub, dps, o) local t = { id = id, name = name, quality = 2, loc = loc, class = 2, sub = sub, sell = 10, bind = 2, level = 10, stats = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = dps, ITEM_MOD_STRENGTH_SHORT = 2 } } for k, v in pairs(o or {}) do t[k] = v end return W.Item(t) end
local function scan() W.Fire("AUCTION_HOUSE_SHOW") W.Run(2) W.Pad("PADRSHOULDER") W.Run(1) W.Pad("PAD4") W.Run(60) return ns.Upgrades.List() end
local function row(list, id) for _, v in ipairs(list) do if v.row.info.id == id then return v end end end
fresh() W.class = "PALADIN"
weapon(1, "OldMaul", "INVTYPE_2HWEAPON", 5, 8) weapon(2, "NewMaul", "INVTYPE_2HWEAPON", 5, 12, { inv = 17 }) weapon(3, "Hammer", "INVTYPE_WEAPON", 4, 40, { inv = 13 })
W.Item{ id = 4, name = "Shield", quality = 1, loc = "INVTYPE_SHIELD", class = 4, sub = 6, sell = 5, stats = { RESISTANCE0_NAME = 90 } }
W.worn[16] = { id = 1, link = W.Link(1) } W.Put(4, 1, true) W.List(2, 5000) W.List(3, 90000)
ns = W.Load() local list = scan()
local two, one = row(list, 2), row(list, 3)
ok(two and two.text:find("Двуручный молот", 1, true) and #two.compare.old == 1 and #two.compare.new == 1, "a two-hander says so")
ok(one and one.text:find("Одноручный молот", 1, true) and one.compare.new[2] and one.compare.new[2].id == 4 and one.compare.old[1].id == 1, "a one-hander with the shield from the bags")
local c = ns.Compare(two.compare.old, two.compare.new)
ok(c[1].left:find("8.0", 1, true) and c[1].right:find("12.0", 1, true) and c[1].sign == "+4.0" and c[2].diff == 0, "stat beside stat")
c = ns.Compare({}, two.compare.new) ok(c[1].none and not c[1].lost, "nothing worn")
fresh() W.class = "PALADIN" weapon(1, "Mace", "INVTYPE_WEAPON", 4, 5) weapon(2, "NewMaul", "INVTYPE_2HWEAPON", 5, 40, { inv = 17 })
W.Item{ id = 4, name = "Shield", quality = 1, loc = "INVTYPE_SHIELD", class = 4, sub = 6, sell = 5, stats = { RESISTANCE0_NAME = 90 } }
W.worn[16], W.worn[17] = { id = 1, link = W.Link(1) }, { id = 4, link = W.Link(4) } W.List(2, 5000) ns = W.Load() list = scan()
two = row(list, 2) ok(#two.compare.old == 2 and ns.Compare(two.compare.old, two.compare.new)[2].lost, "both hands on the left side, the shield's armour is lost")

-- 18. Consumables
local function buffs(class, level, spec, held, ids, money)
    fresh(nil, { spec = spec }) W.class, W.level, W.money = class, level, money or 100000
    if held then W.Item{ id = 900, name = "Held", loc = held[1], class = 2, sub = held[2], quality = 1, stats = {} } W.worn[16] = { id = 900, link = W.Link(900) } end
    for id, price in pairs(ids) do W.Item{ id = id, name = "C" .. id, class = 0, sell = 1 } W.List(id, price, 50) end
    ns = W.Load() W.Fire("AUCTION_HOUSE_SHOW") W.Run(8) W.Pad("PADRSHOULDER") W.Pad("PADRSHOULDER") W.Run(60)
    local out = {} for _, v in ipairs(ns.Buffs.List()) do if v.row then out[v.row.info.id] = v else out[v.name] = v end end return out
end
local l = buffs("PALADIN", 18, "PALADIN_RETRIBUTION", { "INVTYPE_2HWEAPON", 5 }, { [954] = 100, [2454] = 20, [3391] = 1, [2685] = 60, [5480] = 40, [3241] = 30, [2871] = 5, [929] = 90, [858] = 20, [3385] = 50, [118] = 80, [3012] = 30, [9155] = 5 })
ok(l[954] and l[2454] and l[2454].detail:find("Дешевле", 1, true), "the scroll of strength and the cheaper elixir of the same stat")
ok(not l[3391] and not l[9155], "nothing above the level")
ok(l[5480] and not l[2685], "of equal food the cheaper")
ok(l[3241] and not l[2871], "a weightstone for a maul, no whetstone")
ok(l[929] and l[858] and not l[118] and l[3385], "potions: the best and one much cheaper")
local top = ns.Buffs.List() ok(top[1].row.id == 929 and top[2].row.id == 858 and top[3].name == "nonesick" and top[4].row.id == 3385 and not l.nonehealth, "potions stand first")
ok(l[954].count == 4 and l[2685] == nil and l[5480].count == 8, "enough for two hours")
-- buying: two presses, and it is kept from the vendor and the auction
local first = ns.Buffs.List()[1] local id, cnt, paid = first.row.id, first.count, W.money
W.Pad("PAD1") W.Run(2) ok(W.money == paid and ns.Buffs.Hints(ns.Buffs.List()[1]).a:find("Купить за", 1, true), "the first press asks")
W.Pad("PAD1") W.Run(2) ok(W.money < paid and W.boughtN == cnt and #W.blocked == 0, "the second pays")
local v = ns.Buffs.List()[1] ok(v.dim and v.text:find("есть на 2 ч", 1, true) and v.right:find("ещё час", 1, true) and v.count == 3 and ns.Buffs.Hints(v).a == "Ещё на час", "what is in the mail counts: " .. v.text)
paid = W.money W.Pad("PAD1") W.Run(2) ok(W.money == paid, "one more hour: asks first") W.Pad("PAD1") W.Run(2) v = ns.Buffs.List()[1] ok(W.money == paid - 3 * 90 and v.text:find("есть на 3 ч", 1, true) and ns.Buffs.Have(v.row) == cnt + 3, "then pays for an hour: " .. v.text)
W.items[id].quality = 0 W.items[id].sell = 50 W.Put(id, cnt) W.Fire("AUCTION_HOUSE_CLOSED") W.merchant = true W.Fire("MERCHANT_SHOW") W.Run(10) ok(W.Count(id) == cnt, "supplies are not sold") W.merchant = false
l = buffs("MAGE", 30, "MAGE_FROST", { "INVTYPE_2HWEAPON", 10 }, { [3391] = 5, [250342] = 50, [17708] = 60, [7965] = 5, [3827] = 5, [20746] = 9 })
ok(not l[3391] and not l[7965] and l[250342] and l[17708] and l[3827] and l[20746], "a mage: spells, mana, oil")
l = buffs("WARRIOR", 30, "WARRIOR_ARMS", nil, { [3827] = 5, [1710] = 5, [7965] = 5 }) ok(not l[3827] and l[1710] and not l[7965], "no mana for a warrior, no stone without a weapon")
l = buffs("WARRIOR", 30, "WARRIOR_ARMS", nil, { [1710] = 90000 }, 100) ok(l[1710].dim, "too dear is dim") W.Pad("PAD1") W.Run(2) ok(not W.boughtN and ns.Buffs.note:find("Не хватает", 1, true), "and not bought")
l = buffs("WARRIOR", 30, "WARRIOR_ARMS", nil, { [1710] = 90 }) W.buyFails = true W.Pad("PAD1") W.Run(2) W.Pad("PAD1") W.Run(2) ok(not ns.sending and not ns.Buffs.now and ns.Buffs.note:find("отказал", 1, true), "a refusal")
W.buyFails = nil W.listings = {} W.Pad("PAD1") W.Run(2) ok(not ns.sending and not ns.Buffs.now, "gone meanwhile")
W.Pad("PAD4") W.Run(.2) W.Fire("AUCTION_HOUSE_CLOSED") W.Run(20) ok(not ns.Buffs.scan and not ns.sending, "closed in the middle")
for class, c in pairs(ns.Classes) do for _, spec in ipairs(c.tabs) do for _, level in ipairs({ 1, 15, 38, 60 }) do
    fresh(nil, { spec = spec }) W.class, W.level = class, level ns = W.Load() local g = ns.Buffs.Candidates()
    ok(#g >= 2 and #g <= 22, spec .. level .. " groups " .. #g) for _, x in ipairs(g) do for _, o in ipairs(x) do ok(o.d[2] <= level and o.value > 0, "level") end end
end end end

-- ordinary healing potions and those with a debuff: each a dearer and a cheaper one
l = buffs("PALADIN", 40, "PALADIN_RETRIBUTION", nil, { [3928] = 90, [1710] = 80, [247242] = 300, [247241] = 250, [929] = 70, [250340] = 50, [21546] = 60, [13512] = 5, [9264] = 5, [250941] = 9, [9144] = 40 })
ok(l[3928] and l[1710] and not l[929] and l[247242] and l[247241], "two of each kind") ok(l[247242].text:find("дебафф", 1, true) and l[247242].detail:find("потом отнимает часть", 1, true), "says what it does: " .. l[247242].text)
ok(l[250340] and l[21546] and l[250941] and l[9144] and not l[13512] and not l[9264], "a Retribution paladin: mana per 5 seconds, Holy damage, a potion for the fight; no flask at 40, no shadow")
l = buffs("PALADIN", 60, "PALADIN_RETRIBUTION", nil, { [250350] = 90, [9187] = 20, [9206] = 95, [13512] = 500, [260814] = 5, [18641] = 5, [250341] = 5 })
ok(l[250350] and l[9187] and not l[9206] and l[13512] and l[260814] and not l[18641] and l[250341], "what clashes shares a place; an engineer's bomb is not for him")
l = buffs("PALADIN", 18, "PALADIN_RETRIBUTION", nil, { [929] = 90 }) ok(l[929] and l.nonemana and not l.nonehealth and l.nonemana.right == "нет в продаже", "no mana potion on sale: it says so")
W.Pad("PADDDOWN") W.Run(1) W.Pad("PAD1") W.Run(2) ok(not W.boughtN and not ns.sending, "a press on it buys nothing")
l = buffs("WARRIOR", 18, "WARRIOR_ARMS", nil, {}) ok(l.nonehealth and not l.nonemana, "a warrior is not told of mana")

-- what is no commodity: one a purchase, the next one stands ready by itself
do
    local function oils(price, n, more) fresh(nil, { spec = "PALADIN_RETRIBUTION" }) W.class, W.level, W.money = "PALADIN", 40, 100000
        W.Item{ id = 900, name = "Held", loc = "INVTYPE_2HWEAPON", class = 2, sub = 5, quality = 1, stats = {} } W.worn[16] = { id = 900, link = W.Link(900) }
        W.Item{ id = 20750, name = "Wizard Oil", class = 0, sell = 1, single = true } W.List(20750, price, n) for _, p in ipairs(more or {}) do W.List(20750, p, 1) end
        ns = W.Load() W.Fire("AUCTION_HOUSE_SHOW") W.Run(8) W.Pad("PADRSHOULDER") W.Pad("PADRSHOULDER") W.Run(60)
        for _, v in ipairs(ns.Buffs.List()) do if v.row and v.row.id == 20750 then return v.row end end end
    local B, o = nil, oils(500, 3) B = ns.Buffs ok(o and B.Next(o) == 1, "one oil has charges for two hours")
    B.hours = 8 ok(B.Next(o) == 4, "four for eight") local money = W.money
    local function press() W.press = true B.Press(o) W.press = false W.Run(2) end
    press() ok(W.money == money and B.now.phase == "ready" and B.now.total == 500, "the first press only asks")
    press() ok(W.money == money - 500 and B.now and B.now.phase == "ready" and B.note:find("1 из 4", 1, true), "bought, the next one is ready: " .. tostring(B.note))
    press() press() ok(W.money == money - 1500 and #W.mail == 3 and not B.now, "each press buys one, though the lot's number changes each time") ok(B.Have(o) == 15, "counted by charges")
    -- taken by someone else between the presses: the next lot, not a dead end
    o = oils(500, 1, { 550 }) B = ns.Buffs B.hours = 8 money = W.money press() table.remove(W.listings, 1) press() ok(W.money == money and B.now and B.now.total == 550 and B.note:find("отказал", 1, true), "refused: the next lot stands ready")
    press() ok(W.money == money - 550, "and is bought")
    -- a much dearer one is not taken by the same run of presses
    o = oils(500, 1, { 5000 }) B = ns.Buffs B.hours = 8 money = W.money press() press() ok(not B.now and W.money == money - 500, "a dear one asks again")
    ok(#W.blocked == 0, "nothing blocked")
end

-- 19. Sharing the quests of a place
local function shared() local out = {} for _, d in ipairs(W.did) do out[#out + 1] = d:match("^share (%d+)") end return table.concat(out, " ") end
fresh() ns = W.Load() W.Log({ "Zone", 1, 2, 3, "Elsewhere", 4, 5, 6626, "Area722", 9 }) W.bound = 2 W.onMap = { { questID = 5 } }
PocketHelper_Share() W.Run(20) ok(shared() == "", "alone there is nobody to share with")
W.party = { { name = "A" }, { name = "B" } } W.has = { party13 = true, party23 = true, party11 = true }
PocketHelper_Share() PocketHelper_Share() W.Run(30) ok(shared() == "1 5", "the zone's and those on its map, not what all have or cannot get: " .. shared())
W.did = {} W.inside, W.instName, W.instMap = "party", "Razorfen Downs", 129 PocketHelper_Share() W.Run(30) ok(shared() == "6626 9", "in a dungeon its own: " .. shared())
W.did = {} W.instMap, W.instName = 99999, "Area16620" W.Log({ "Zone", 1, "Area16620", 77 }) PocketHelper_Share() W.Run(30) ok(shared() == "77", "a Forever dungeon by its name")
W.did, W.inside, W.busyOnce = {}, nil, 1 W.Log({ "Zone", 1, 8 }) PocketHelper_Share() W.Run(40) ok(shared() == "1 8 1", "a busy one once more: " .. shared())
W.did = {} PocketHelper_Share() W.Run(1) W.party = {} W.Run(20) ok(shared() == "1", "it stops with the group")
W.party = { { name = "A" } } W.did = {} ns.OpenOn("Auto") W.Run(1)
for i = 1, 3 do W.Pad("PADDDOWN") end W.Run(1) W.Pad("PAD3") W.Run(10) ok(shared() == "8", "X on the row: " .. shared())
ok(ns.Auto.Mode("share") == "off", "and the switch stays as it was")
W.acts[11].mapID = 129 ns.Group.picked[11] = true ns.Group.on = true W.did = {} W.Log({ "Zone", 1, 6626 }) ns.Group.X() W.Run(10) ok(shared() == "6626", "the chosen dungeon's from outside")

-- 20. Ready phrases
for _, s in ipairs(ns.Phrases) do for _, p in ipairs(s) do ok(#p == 2 and #p[2] < 215 and ns.L["F_" .. p[1]] ~= "F_" .. p[1], "fits into one message: " .. p[1]) end end
fresh({ phrases = { 5, "own words", {} }, sayTo = 3 }) ns = W.Load() ok(#ns.db.phrases == 1, "broken phrases")
PocketHelper_Say() W.Run(1) local Y = ns.Say
local function rows() local out = {} for i, v in ipairs(Y.List()) do out[i] = v.title end return table.concat(out, "|") end
W.Pad("PADDDOWN") W.Run(1) W.Pad("PAD1") W.Run(1) ok(rows() == "Сказать|Крикнуть", "alone: only aloud: " .. rows())
ok(Y.Macro(Y.List()[1]):find("^/s Sorry, I play"), "a tap says it aloud") W.Pad("PAD2") W.Run(1) ok(ns.window:IsShown() and Y.List()[1].name == "section", "B goes back, not away")
W.Fire("CHAT_MSG_WHISPER", "hey", "Bob Stone") W.party, W.guild, W.target, W.trade = { { name = "A" } }, true, "Mage Man", true W.Run(1)
W.Pad("PAD1") W.Run(1) ok(rows() == "Последнему: Bob Stone|Цель: Mage Man|Группа|Гильдия|Сказать|Крикнуть|2. Trade", "where to: " .. rows())
W.Pad("PAD1") W.Run(1) ok(#W.said == 1 and W.said[1]:find("^WHISPER Bob Stone: Sorry, I play"), "the last whisper: " .. tostring(W.said[1]))
ok(Y.List()[1].name == "section", "and back to the phrases") W.Pad("PAD1") W.Pad("PADDDOWN") W.Pad("PADDDOWN") W.Run(1) W.Pad("PAD1") W.Run(1) ok(W.said[2] and W.said[2]:find("^PARTY: Sorry"), "the party: " .. tostring(W.said[2]))
W.Run(4) W.Pad("PADDDOWN") W.Run(1) W.Pad("PAD3") W.Run(1) ok(W.said[3] and W.said[3]:find("^PARTY: In a fight"), "X: the same place at once: " .. tostring(W.said[3])) W.Pad("PAD3") W.Run(1) ok(#W.said == 3, "not twice at once")
W.Pad("PADDRIGHT") W.Pad("PADDRIGHT") W.Run(1) ok(rows():find("В Подгород", 1, true) and not rows():find("Штормград", 1, true), "the towns of the side")
W.zone = "Durotar" Y.A(Y.List()[2]) local say for _, v in ipairs(Y.List()) do if v.to == "SAY" then say = v end end ns.ChooseRow(say.name) W.Run(1)
ok(W.binds.PAD1 and ns.tapReady, "A is bound to the secure button") W.Pad("PAD1") W.Run(1)
ok(#W.said == 4 and W.said[4]:find("^MACRO /s WTB portal to Undercity.*Durotar") and ns.window:IsShown() and #W.blocked == 0, "A says it aloud: " .. tostring(W.said[4]))
ok(not W.binds.PAD1 and Y.List()[1].name == "section", "the binding goes, back to the phrases")
W.Pad("PAD3") W.Run(1) ok(#W.said == 4 and Y.List()[1].to == "SAY" and W.binds.PAD1, "X there: one more press") ns.Close() ok(not W.binds.PAD1 and not ns.tapReady, "a closed window binds nothing") PocketHelper_Say() W.Run(1)
W.lockdown = true Y.A(Y.List()[2]) for _, v in ipairs(Y.List()) do if v.to == "REPLY" then ok(Y.Macro(v):find("^/w Bob Stone "), "a lockdown: the secure button") end if v.to == "GROUP" then ok(Y.Macro(v):find("^/p "), "the party too") end end W.lockdown = nil W.Pad("PAD2") W.Run(1)
for _, s in ipairs(ns.Phrases) do for _, p in ipairs(s) do ok(not Y.Text(p):find("[\208\209]"), "English only") end end
SlashCmdList.POCKETHELPER("+ my own") ok(ns.db.phrases[2] == "my own", "own words") SlashCmdList.POCKETHELPER("- 1") ok(#ns.db.phrases == 1 and ns.db.phrases[1] == "my own", "taken off")
W.said = {} W.Fire("CHAT_MSG_WHISPER", "hi", "Cid") W.Run(5) ok(#W.said == 0, "no answer by itself") ns.Auto.Press(ns.Auto.by.reply)
W.Fire("CHAT_MSG_WHISPER", "hi", "Cid") W.Fire("CHAT_MSG_WHISPER", "hi?", "Cid") W.Run(5) ok(#W.said == 1 and W.said[1]:find("WHISPER Cid: Sorry"), "then once")
issecretvalue = function(v) return v == "SECRET" end W.Fire("CHAT_MSG_WHISPER", "SECRET", "SECRET") W.Run(5) ok(#W.said == 1, "a hidden name is left alone")

-- 9. The cleaner
local real = loadfile
local function cleaner(db, cdb)
    fresh(db, cdb)
    W.level = 20
    W.Item{ id = 9001, name = "Wolf Fang", class = 12 } W.Item{ id = 9002, name = "Old Relic", class = 12 } W.Item{ id = 9003, name = "Red Crystal", class = 12 }
    W.Item{ id = 9004, name = "Priced Horn", class = 12, sell = 30 } W.Item{ id = 9005, name = "Later Seed", class = 12 }
    W.zone = "Barrens"
    W.QuestLog{ "Barrens", { 50001, "Kill Wolves", 8, text = "2/8 Wolf Fang" }, { 50002, "High One", 19, text = "0/3 Red Crystal" }, "Durotar", { 50003, "Small Task", 5 },
        { 50004, "Done One", 6, state = "complete" }, { 50005, "Lost One", 25, state = "failed" }, { 50006, "Elite One", 7, tag = 1, elite = true }, { 50007, "Cave", 7, tag = 81 } }
    W.Put(9001, 2, true) W.Put(9002, 1, true) W.Put(9003, 1, true) W.Put(9004, 1, true) W.Put(9005, 1, true)
    ns = W.Load()
    ns.QuestData = { need = { [9005] = { 60001 } }, quest = { [60001] = { 15, 0, 0, 0 } }, keep = {}, itemStart = {}, chain = {}, class = {}, start = {}, giver = {} }
    ns.CleanCore.WhereToTake = function(id) return id == 50001 and "Bob (Barrens)" or nil end
end
local function titles() local t = {} for _, v in ipairs(ns.Clean.List()) do t[#t + 1] = v.name end return table.concat(t, " ") end
local function pick(name) for _, v in ipairs(ns.Clean.List()) do if v.name == name then return v end end end
ns = nil cleaner({ clean = { keep = 5, keepQuests = "x" } }, { clean = { level = "a", last = { quests = 1 } } })
ok(type(ns.db.clean.keep) == "table" and type(ns.db.clean.keepQuests) == "table" and not ns.cdb.clean.level and not ns.cdb.clean.last, "broken saves are mended")
PocketHelper_Clean() W.Run(1) local K = ns.Clean
do -- the old Gray button saved 39 at level 45, where quests down to 36 are green
    local level, clean = W.level, ns.cdb.clean
    W.level, ns.cdb.clean = 45, { level = 39 }
    ok(ns.CleanCore.GrayLevel() == 35 and K.Level() == 35, "a level the old gray button saved goes down: " .. K.Level())
    ns.cdb.clean.level = 39 ok(K.Level() == 39, "once: a chosen one stays")
    W.level, ns.cdb.clean = level, clean
end
ok(ns.window:IsShown() and K.Level() == 10 and ns.CleanCore.GrayLevel() == 13, "the tab opens, ten levels under")
W.Pad("PADDRIGHT") W.Pad("PADDRIGHT") ok(K.Level() == 12, "right adds a level: " .. K.Level()) W.Pad("PADDLEFT") W.Pad("PAD1") W.Pad("PAD4") W.Pad("PADDLEFT") ok(K.Level() == 10, "left, A and Y too: " .. K.Level())
W.Pad("PADDDOWN") W.Pad("PAD1") ok(K.Level() == 13, "the gray level") W.Pad("PAD1") ok(K.Level() == 17, "the green one") K.Side(-7, pick("level"))
ok(K.Level() == 10 and #W.did == 0, "nothing goes from the settings")
W.Pad("PAD3") W.Run(.1) ok(titles():find("z:Barrens q:50001", 1, true) and titles():find("q:50003", 1, true) and titles():find("q:50005", 1, true), "the list: " .. titles())
ok(not titles():find("50002") and not titles():find("50004") and not titles():find("50006") and not titles():find("50007"), "high, done, elite and dungeon stay")
local fangs = titles():match("q:50001 (i:%d:%d)") ok(fangs and pick(fangs).item.itemID == 9001, "the item stands under its quest")
local n4, crystal, seed = 0 for _, v in ipairs(K.List()) do if v.item then n4 = n4 + 1 crystal = crystal or v.item.itemID == 9003 seed = seed or v.item.itemID == 9005 end end
ok(n4 == 3 and not crystal and not seed, "a needed item and one for later are not offered: " .. n4)
W.Pad("PAD3") ok(#W.did == 0, "a double press removes nothing") W.Run(1)
K.A(pick("q:50001")) ok(not ns.CleanCore.ItemGoes(pick(fangs).item) and pick(fangs).detail:find("Останется"), "the item stays with its quest") K.A(pick("q:50001"))
K.A(pick("z:Durotar")) ok(not pick("q:50003").quest.checked and not pick("q:50005").quest.checked, "a zone at once") K.A(pick("z:Durotar")) ok(pick("q:50003").quest.checked, "and back") K.A(pick("q:50003"))
W.combat = true K.Go() ok(#W.did == 0, "nothing in a fight") W.combat = false
W.Pad("PAD3") ok(#W.blocked == 0, "nothing is blocked: " .. table.concat(W.blocked, ",")) local first = table.concat(W.did, "|")
ok(first:find("abandon 50001") and first:find("abandon 50005") and not first:find("50003") and select(2, first:gsub("delete", "")) == 1, "quests at once, one item: " .. first)
W.Pad("PAD3") ok(table.concat(W.did, "|") == first, "locked until the game answered") W.Run(1.5) ok(K.Status():find("Осталось предметов: 2"), "what is left: " .. K.Status())
W.Pad("PAD3") W.Run(1) W.Pad("PAD3") W.Run(1) ok(K.Status():find("брошено заданий 2, убрано стопок 3"), "done: " .. K.Status())
ok(W.Count(9003) == 1 and W.Count(9005) == 1 and W.Count(9001) + W.Count(9002) + W.Count(9004) == 0, "only the offered went")
ok(ns.db.clean.keepQuests[50003] == "Small Task" and #ns.cdb.clean.last.quests == 2 and #ns.cdb.clean.last.items == 3 and ns.cdb.clean.last.where[1], "kept for good, and the last run")
K.PrintLast() W.Pad("PAD3") W.Run(.1) ok(not pick("z:Durotar") and K.Status():find("Чистить нечего"), "the kept quest is not offered again") K.Forget() K.Start() ok(pick("q:50003"), "until it is forgotten")
W.Pad("PAD2") ok(ns.window:IsShown() and pick("level"), "B goes back to the settings") W.Pad("PAD2") W.Run(1) ok(not ns.window:IsShown(), "then closes")
ok(K.TipLine(9003):find("Нужен для: High One") and K.TipLine(9005), "the tooltip says why") ok(not K.TipLine(2) , "nothing on other items")
C_AddOns = C_AddOns or {} local loaded = C_AddOns.IsAddOnLoaded C_AddOns.IsAddOnLoaded = function(a) return a == "Gulli-QuestCleaner" end ok(not K.TipLine(9003), "Gulli's own line wins") C_AddOns.IsAddOnLoaded = loaded
-- at a vendor what has a price is sold; the bank counts only while it is open; only this zone
cleaner() W.bags[6] = { { id = 9002, link = W.Link(9002), count = 1 } } ns.Clean.Start() local function inBank() for _, v in ipairs(ns.Clean.List()) do if v.item and v.item.bank then return true end end end
ok(not inBank(), "the bank is closed") W.Fire("BANKFRAME_OPENED") ns.Clean.Start() ok(inBank(), "the open bank counts") W.Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 8) ns.Clean.Start() ok(not inBank(), "and closes")
ns.db.clean.zoneOnly = true ns.Clean.Start() ok(pick == pick and #ns.CleanCore.PlanQuests(10, { zone = "Barrens" }) == 1, "only the zone")
SlashCmdList.POCKETHELPER("zone") W.Run(1) local z = {} for _, v in ipairs(ns.Clean.List()) do if v.zone then z[#z + 1] = v.zone.name end end ok(#z == 1 and z[1] == "Barrens", "by the command: " .. table.concat(z, ","))
W.Fire("PLAYER_REGEN_DISABLED") W.Run(1) ok(not ns.window:IsShown(), "a fight closes it")
-- the real data loads
do local x = {} assert(real("PocketHelper/CleanData.lua"))("PocketHelper", x) local c = 0 for _ in pairs(x.QuestData.need) do c = c + 1 end ok(c > 1000 and x.QuestData.start and x.QuestData.giver, "the quest data: " .. c) end

-- A worn thing into the trade's "will not be traded"
local function trader(refused)
    fresh()
    armor(1, 5) armor(2, 12, { loc = "INVTYPE_HAND", inv = 10 })
    W.Item{ id = 11, name = "Two", quality = 2, loc = "INVTYPE_2HWEAPON", class = 2, sub = 8, sell = 10, bind = 1, stats = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 25 } }
    W.Item{ id = 12, name = "Old", quality = 2, loc = "INVTYPE_2HWEAPON", class = 2, sub = 8, sell = 10, bind = 1, stats = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 15 } }
    for s, id in pairs({ [5] = 1, [10] = 2, [16] = 11 }) do W.worn[s] = { id = id, link = W.Link(id) } end
    W.Put(12, 1, true) W.wornRefused = refused
    ns = W.Load() W.Run(5)
end
local function icons() local t = {} for _, b in ipairs(PocketHelperTrade.icons) do if b:IsShown() then t[#t + 1] = b end end return t end
PocketHelperTrade = nil trader() PocketHelper_Enchant() ok(not W.deal[7] and not PocketHelperTrade, "nothing without a trade")
W.Trade(true) ok(PocketHelperTrade:IsShown() and #icons() == 3 and icons()[1].slot == 16 and icons()[2].slot == 5, "the column shows what is worn, the weapon first")
icons()[1].scripts.OnClick(icons()[1]) W.Run(2) ok(W.deal[7].id == 11 and W.worn[16].id == 11 and not W.cursor and ns.Trade.Picked() == 16, "a press puts the worn weapon there")
PocketHelper_Enchant() W.Run(2) ok(W.deal[7].id == 1, "the key goes on to the next") PocketHelper_Enchant() PocketHelper_Enchant() W.Run(2) ok(W.deal[7].id == 11, "and round")
icons()[1].scripts.OnClick(icons()[1]) W.Run(2) ok(not W.deal[7] and not W.cursor and W.worn[16].id == 11, "a second press takes it out")
W.cursor = { 0, 1 } PocketHelper_Enchant() W.Run(1) ok(not W.deal[7] and W.cursor, "what the cursor holds is left alone") W.cursor = nil
W.Trade(false) ok(not PocketHelperTrade:IsShown(), "closes with the trade")
ns.db.auto.trade = "off" W.Trade(true) ok(not PocketHelperTrade:IsShown(), "its switch") W.Trade(false)
-- the game refuses a worn thing: through the bags, and back on
trader(true) W.Trade(true) PocketHelper_Enchant() W.Run(4) ok(W.deal[7] and W.deal[7].id == 11 and not W.worn[16] and ns.Trade.Picked() == 16 and #icons() == 3, "the way round")
W.Run(20) ok(not W.worn[16], "nothing is worn in the trade")
W.Trade(false) W.Run(5) ok(W.worn[16] and W.worn[16].id == 11 and W.Count(12) == 1, "back on after the trade")
W.Trade(true) W.combat = true PocketHelper_Enchant() W.Run(4) ok(W.worn[16] and not W.deal[7] and #W.blocked == 0, "never undressed in a fight") W.combat = false W.Trade(false)
-- his case: taken off by hand, then the trade
trader() PickupInventoryItem(16) C_Container.PickupContainerItem(2, 1) W.Run(30) ok(not W.worn[16], "what he took off stays off, the old one does not jump in")
W.Trade(true) W.Run(30) ok(not W.worn[16], "in the trade too") W.Trade(false) W.Run(30) ok(not W.worn[16], "a trade closed by accident")
W.Run(60) ok(W.worn[16] and W.worn[16].id == 11, "then it is worn again")
trader() PickupInventoryItem(16) C_Container.PickupContainerItem(2, 1) W.Run(5) ERR_TRADE_COMPLETE = "Trade complete." W.Trade(true) W.Fire("UI_INFO_MESSAGE", 1, "Trade complete.") W.Trade(false) W.Run(5) ok(W.worn[16] and W.worn[16].id == 11, "at once after a finished trade")
trader() PickupInventoryItem(16) C_Container.PickupContainerItem(2, 1) W.Run(290) ok(not W.worn[16], "five minutes") W.Run(20) ok(W.worn[16], "are over")

-- Pocket GUI beside us or not, EllesmereUI or not
local function near(a, b) return math.abs(a - b) < .01 end
local eui = { repair = { autoRepair = true }, loot = { quickLoot = true }, open = { autoOpenContainers = true }, res = { autoAcceptRes = true }, movie = { skipCinematicsAuto = true } }
for _, gui in ipairs({ false, true }) do
    fresh() PocketGUI = gui and { api = 1 } or nil
    ns = W.Load() A = ns.Auto EllesmereUIDB = nil W.addons.EllesmereUIQoL = nil
    local tag = gui and " with Pocket GUI" or " alone"
    for _, r in ipairs(A.list) do if r.key and r.others then ok((r.off or ns.Does(r.key)) and not A.Who(r.key), r.key .. ": ours, no EllesmereUI," .. tag) end end
    W.addons.EllesmereUIQoL = true
    for key, set in pairs(eui) do if A.by[key] then EllesmereUIDB = set ok(not ns.Does(key) and A.Who(key) == "EllesmereUI", key .. ": EllesmereUI's," .. tag) end end
    EllesmereUIDB, W.addons.EllesmereUIQoL = nil, nil
    local x, y, w, h = ns.Places.Box("search") ok(near(x, 394) and y == (gui and 82 or 52) and w == 236 and h == 44, "the search button's place" .. tag)
    x, y, w, h = ns.Places.Box("room") ok(x == 924 and y == 612 and w == 36 and h == 36, "the bag icon's" .. tag)
end
for _, g in ipairs({ 5, {}, { api = "x", Place = function() error("asked") end }, { api = 1, Place = 7 }, { api = 1, Place = function() error("no") end } }) do
    fresh({ places = { search = 5, room = { x = "a", y = 0 / 0 } } }) PocketGUI = g ns = W.Load() ns.Places.Share()
    ok(near((ns.Places.Box("search")), 394) and near((ns.Places.Box("room")), 924), "odd globals and a broken save: the usual place")
end
local got = {}
do -- a wide screen: both stay as far from the middle as on 4:3
    fresh() PocketGUI = { api = 1 } ns = W.Load() ns.Places.Share()
    local wide, x = UIParent.GetWidth, ns.Places.Box("room")
    UIParent.GetWidth = function() return 1365 end
    ok(near(ns.Places.Box("room"), x + 170.5) and near(ns.Places.Box("search"), 394 + 170.5), "the two buttons on a wide screen")
    UIParent.GetWidth = wide PocketGUI = nil
end
fresh({ places = 7 }) PocketGUI = { api = 1, Place = function(p) got[p.key] = p return true end } ns = W.Load() ns.Places.Share()
for _, key in ipairs({ "search", "room" }) do
    local p = got["PocketHelper:" .. key] ok(p and p.title and p.icon and not p.moved() and p.scale() == 1, key .. ": in the editor")
    local x0, y0, w0 = p.box() p.move(10, 200, 1.5) local x, y, w = p.box() ok(x == 10 and y == 200 and w == w0 * 1.5 and p.moved(), key .. ": moved and bigger")
    p.move(20, 210) ok(p.scale() == 1.5 and p.box() == 20, key .. ": no size given, the size stays") p.move(9000, -5, 9) x, y, w = p.box() ok(x + w <= 1024 and y == 0 and p.scale() == 2, key .. ": on the screen")
    p.move("a", 1) p.move(0 / 0, 1) ok(p.box() == x, key .. ": odd numbers do nothing")
    local was = InCombatLockdown InCombatLockdown = function() return true end p.reset() p.move(1, 1) ok(p.moved() and p.box() == x, key .. ": never in a fight") InCombatLockdown = was
    p.reset() x, y = p.box() ok(x == x0 and y == y0 and not p.moved(), key .. ": back")
end
if ns.Does("space") then ns.Auto.Press(ns.Auto.by.space) end
if ns.Does("space") then ns.Auto.Press(ns.Auto.by.space) end
ok(got["PocketHelper:room"].box() == nil, "switched off: not in the editor") PocketGUI = nil

-- Polestar does it: on "auto" we step back, one switch at a time
fresh() ns = W.Load() A = ns.Auto EllesmereUIDB, RXP = nil, nil
local pole = { ["behavior.autoAccept"] = "quests", ["behavior.autoTurnin"] = "quests", ["qol.skipGossip"] = "gossip", ["qol.autoRepair"] = "repair", ["qol.fastLoot"] = "loot" }
for path, key in pairs(pole) do
    local lite, on = false, true
    Polestar = { Get = function(p) return p == path and on end, LiteMode = function() return lite end }
    for _, k in ipairs({ "quests", "gossip", "repair", "loot" }) do ok((A.Who(k) == "Polestar") == (k == key) and ns.Does(k) == (k ~= key), path .. " and " .. k) end
    A.Press(A.by[key]) ok(ns.Does(key), key .. ": ours all the same") A.Press(A.by[key]) A.Press(A.by[key]) ok(not ns.Does(key), key .. ": by itself again")
    lite = true ok(ns.Does(key), key .. ": Lite does nothing") lite, on = false, false ok(ns.Does(key), key .. ": switched off there")
end
Polestar = { Get = function(p) return p == "qol.sellJunk" end } ok(ns.JunkSeller() == "Polestar" and ns.Does("repair"), "it sells the gray items")
for _, odd in ipairs({ 5, {}, { Get = 1 }, { Get = function() error("no") end }, { Get = function() return "yes" end }, { Get = function() return true end, LiteMode = function() error("x") end } }) do
    Polestar = odd ok(ns.Does("quests") and ns.Does("loot") and not ns.JunkSeller(), "an odd Polestar is no error")
end
Polestar = nil
-- its arrow, under Pocket GUI
for _, t in ipairs({ { false, false, 52 }, { true, false, 82 }, { false, true, 52 }, { true, true, 142 } }) do
    fresh() PocketGUI, W.addons.Polestar = t[1] and { api = 1 } or nil, t[2] or nil ns = W.Load()
    ok(select(2, ns.Places.Box("search")) == t[3] and select(2, ns.Places.Box("room")) == 612, "places " .. tostring(t[1]) .. tostring(t[2]))
end
ns.Places.Move("room", 10, 300) ok(select(2, ns.Places.Box("room")) == 300, "his own place wins") PocketGUI, W.addons.Polestar = nil, nil
-- the game's gamepad interface: no command, own phrases without it
for style = 0, 1 do
    SLASH_POCKETHELPER1, SlashCmdList.POCKETHELPER, C_InputInterfaceStyle = nil, nil, { GetCurrentStyle = function() return style end }
    fresh() Minimap = CreateFrame("Frame", "Minimap", UIParent) Enum.InputDeviceInterfaceType = { MouseKeyboard = 0, Gamepad = 1 } ns = W.Load() ok((SLASH_POCKETHELPER1 == "/ph") == (style == 0) and (SlashCmdList.POCKETHELPER ~= nil) == (style == 0), "command, style " .. style)
end
ok(PocketHelperMinimapButton, "the button at the map is there")
PocketHelper_Say() W.Run(1) Y = ns.Say W.Pad("PADDLEFT") W.Run(1) ok(Y.List()[2].write and #Y.List() == 2, "the own section is last, with a line to write")
local typed = "" local function edit() local e = PocketHelperWriter.edit e.GetText = function() return typed end e.SetText = function(_, s) typed = s end end
W.Pad("PADDDOWN") W.Pad("PAD1") W.Run(1) ok(PocketHelperWriter:IsShown(), "A opens it") edit() typed = "  Привет всем " W.Pad("PADDDOWN") W.Pad("PAD1") W.Run(1)
ok(ns.db.phrases[1] == "Привет всем" and not PocketHelperWriter:IsShown() and ns.window:IsShown(), "A keeps it: " .. tostring(ns.db.phrases[1]))
Y.Write() typed = "x" W.Pad("PAD2") W.Run(1) ok(#ns.db.phrases == 1 and ns.window:IsShown() and not PocketHelperWriter:IsShown(), "B leaves only the line")
Y.Write() typed = "  " PocketHelperWriter.Done() ok(#ns.db.phrases == 1, "nothing is no phrase")
Y.A(Y.List()[3]) local last = Y.List()[#Y.List()] ok(last.drop, "taken off where the places are") Y.A(last) ok(#ns.db.phrases == 0 and Y.List()[2].write, "gone")
Y.A(Y.List()[2]) ns.Close() PocketHelperWriter.scripts.OnHide(PocketHelperWriter) PocketHelper_Say() ok(not Y.Writing(), "a closed window closes the line") C_InputInterfaceStyle, Enum.InputDeviceInterfaceType = nil, nil

-- the pad's keys: with the gamepad interface none of the game's windows is closed from here
for style = 0, 1 do
    fresh({}, {}) C_InputInterfaceStyle, Enum.InputDeviceInterfaceType = { GetCurrentStyle = function() return style end }, { MouseKeyboard = 0, Gamepad = 1 }
    W.party = {}
    local hid = 0 MovieFrame = { Hide = function() hid = hid + 1 end } ns = W.Load()
    local tag, own = ", style " .. style, style == 0 and 1 or 0
    W.Fire("LOOT_BIND_CONFIRM", 1) ok(W.Did("bind 1") == 1 and W.Did("hide LOOT_BIND") == own, "the item is taken, its window" .. tag)
    ns.Auto.Press(ns.Auto.by.duel) W.Fire("DUEL_REQUESTED", "Bob") ok(W.Did("noduel") == 1 and W.Did("hide DUEL_REQUESTED") == own, "the duel is declined, its window" .. tag)
    W.Fire("PLAY_MOVIE", 1) ok(hid == own, "a film" .. tag)
    local yes = 0 ConfirmAcceptQuest = function() yes = yes + 1 end W.Fire("QUEST_ACCEPT_CONFIRM", "Bob", "x") ok(yes == own, "a quest of the group" .. tag)
end
C_InputInterfaceStyle, Enum.InputDeviceInterfaceType, MovieFrame, ConfirmAcceptQuest = nil, nil, nil, nil
-- a new rank also reaches the pad's own places, past a gap
do
    fresh() ns = W.Load() W.Run(3)
    local bars, held, put = { [5] = 101, [201] = 101, [205] = 101, [206] = 90 }, nil, {}
    C_GamepadUI = { GetFirstGamepadActionStorageSlotIndex = function() return 200 end, IsValidGamepadActionStorageSlotIndex = function(a) return a >= 200 and a <= 210 and a ~= 203 end }
    local keep = { GetActionInfo, PlaceAction, C_Spell.PickupSpell, C_SpellBook, Enum.SpellBookItemType, ClearCursor }
    local best = 101
    Enum.SpellBookItemType = { Spell = 1 }
    C_SpellBook = { GetNumSpellBookSkillLines = function() return 1 end, GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = 1 } end,
        GetSpellBookItemType = function() return 1 end, IsSpellBookItemPassive = function() return false end, IsSpellBookItemLowRank = function() return false end,
        GetSpellBookItemInfo = function() return { spellID = best, name = "Bolt" } end }
    GetActionInfo = function(a) if bars[a] then return "spell", bars[a] end end
    C_Spell.PickupSpell = function(id) held = id end PlaceAction = function(a) put[a], bars[a] = held, held end ClearCursor = function() held = nil end
    ns.cdb.ranks = {} ns.Uprank() best = 102 ns.Uprank()
    ok(put[5] == 102 and put[201] == 102 and put[205] == 102 and not put[206] and not held, "every place of the old rank gets the new one")
    GetActionInfo, PlaceAction, C_Spell.PickupSpell, C_SpellBook, Enum.SpellBookItemType, ClearCursor = unpack(keep, 1, 6) C_GamepadUI = nil
end

-- without the prices of PocketPrices, or with odd ones, things still go up at the live lots' price
do
    local keep = PocketPrices
    for _, p in ipairs({ false, { Raw = 5, VendorBetter = "x" } }) do
        PocketPrices = p or nil
        fresh()
        W.Item{ id = 700010, name = "Cloth", class = 7, sub = 5, sell = 10, stack = 20 } W.Put(700010, 20)
        ns = W.Load()
        ok(ns.Market(700010) == nil, "no reference price")
        W.List(700010, 500, 60)
        W.Fire("AUCTION_HOUSE_SHOW") W.Run(20)
        W.Pad("PAD1") W.Run(3)
        ok(#W.posts == 1 and W.posts[1].price > 300 and W.posts[1].price <= 500, "one lot at the live price: " .. #W.posts .. " " .. tostring((W.posts[1] or {}).price))
    end
    PocketPrices = keep
end

-- prices of other addons: the first fresh one, else an old one; a broken addon or a hidden value is passed over
do
    local function eq(a, b, what) ok(a == b, what .. ": " .. tostring(a)) end
    fresh() ns = W.Load()
    eq(ns.AddonPrice(5), nil, "no price addon")
    Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(who, id) return who == "PocketHelper" and id == 5 and 700 or nil end, GetAuctionAgeByItemID = function() return 9 end } } }
    eq(ns.AddonPrice(5), 700, "an old price when there is no other") eq(ns.AddonPrice(6), nil, "a thing it never saw")
    GulliAuction = { Price = function() return 800, 1 end, Ready = function() return false end }
    eq(ns.AddonPrice(5), 700, "one that is not ready is passed over")
    AuxForeverAPI = { GetLatestPrice = function() error("broken") end } NaowhForever = { AuctionPrice = function() return 900, time() end }
    eq(ns.AddonPrice(5), 900, "the first fresh one") eq(ns.CleanCore.AuctionPrice(5), 900, "the cleaner asks the same")
    GulliAuction.Ready = function() return true end eq(ns.AddonPrice(5), 800, "Gulli Vendor Flip first")
    GulliAuction, Auctionator, AuxForeverAPI, NaowhForever = nil, nil, nil, nil
    TSM_API = { GetCustomPriceValue = function(_, s) return s == "i:5" and -1 or nil end } Hammerprice = 5
    eq(ns.AddonPrice(5), nil, "odd answers") TSM_API, Hammerprice = nil, nil
end
-- such a price never moves the live lots' price (it may be a bait lot); it only helps where nobody sells the thing
do
    local keep = PocketPrices
    PocketPrices = nil Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function() return 4000 end } } }
    for _, lots in ipairs({ true, false }) do
        fresh()
        W.Item{ id = 700010, name = "Cloth", class = 7, sub = 5, sell = 10, stack = 20 } W.Put(700010, 20)
        ns = W.Load()
        if lots then W.List(700010, 500, 60) end
        W.Fire("AUCTION_HOUSE_SHOW") W.Run(20) W.Pad("PAD1") W.Run(3)
        local p = (W.posts[1] or {}).price
        ok(#W.posts == 1 and (lots and p > 300 and p <= 500 or not lots and p == 4000), "price with lots " .. tostring(lots) .. ": " .. tostring(p))
    end
    PocketPrices, Auctionator = keep, nil
end

-- the pad's buttons by the spec: what goes where, the player's own things, the way back
do
    local P, was = dofile("tests/helper/padkeys.lua"), { GetActionInfo, PlaceAction, GetCursorInfo, ClearCursor, PickupAction, GetActionText, GetActionTexture }
    local function copy(t) local o = {} for k, v in pairs(t) do o[k] = v end return o end
    local function alike(a, b) for k, v in pairs(a) do if not b[k] or b[k][1] ~= v[1] or b[k][2] ~= v[2] then return false end end for k in pairs(b) do if not a[k] then return false end end return true end
    local function start(cdb, knows) fresh(nil, cdb) P.Install(W, knows) ns = W.Load() ns.cdb.spec = "PALADIN_PROTECTION" return ns.PadKeys, P.bars end
    local function on(K, layer, button) local a = P.bars[K.Slot(layer, button, P.page or 1)] return a and (P.NAMES[a[2]] or a[3]) end
    local K, bars = start({ padKeys = { spells = { 5 }, moves = {} } })
    ok(ns.cdb.padKeys == nil, "a broken undo is dropped")
    -- the same numbers as the game's ActionBindingUtil.lua: none 1-4, left 9-16, right 17-24, both 25-32, four kept by the game
    ok(K.Slot("N", 1, 1) == 501 and K.Slot("N", 5, 1) == nil and K.Slot("L", 1, 1) == 505 and K.Slot("R", 1, 1) == 513 and K.Slot("B", 8, 1) == 528 and K.Slot("N", 1, 2) == 529, "the game's own places")
    bars[501], bars[502] = { "macro", 7, "Pull" }, { "spell", 635 } -- the macro has the best button, Holy Light another good one
    bars[506], bars[513] = { "item", 118 }, { "spell", 2018 }
    bars[520], bars[528] = { "spell", 465 }, { "spell", 7294 } -- auras on the buttons go
    bars[600] = { "spell", 1 } -- another page
    local before = copy(bars)
    PocketHelper_Toggle() ns.OpenOn("PadKeys") W.Run(1)
    ok(#K.List() == 28 and next(bars) and alike(before, bars), "looking changes nothing")
    W.Pad("PAD1") W.Run(1)
    ok(on(K, "N", 1) == "Holy Shield" and on(K, "N", 2) == "Consecration" and on(K, "N", 3) == "Judgement" and on(K, "N", 4) == "Holy Strike", "the best on the cross; no Hammer of the Righteous yet: Judgement")
    ok(bars[504][2] == 10332, "the best rank")
    ok(on(K, "R", 8) == "Seal of Fury" and on(K, "R", 1) == "Templar's Bulwark" and on(K, "R", 2) == "Divine Shield" and on(K, "R", 4) == "Lay on Hands" and on(K, "L", 4) == "Will of the Forsaken" and on(K, "L", 1) == "Cannibalize", "right trigger, racials on the left one")
    ok(on(K, "B", 8) == "Summon Warhorse" and on(K, "B", 1) == "Blessing of Freedom" and on(K, "B", 2) == "Blessing of Protection" and on(K, "B", 3) == "Blessing of Wisdom" and on(K, "B", 4) == "Blessing of Kings", "the blessings together")
    ok(on(K, "L", 8) == "Flash of Light" and on(K, "L", 7) == "Holy Light" and on(K, "L", 5) == "Cleanse", "both heals and the dispel together")
    ok(on(K, "R", 5) == "Seal of the Crusader" and on(K, "R", 3) == "Seal of Righteousness" and on(K, "R", 6) == "Seal of Wisdom" and on(K, "R", 7) == "Seal of Light" and on(K, "L", 6) == "Hammer of Justice", "the seals together")
    local function apart() for a, b in pairs(bars) do
        local name = b[1] == "spell" and P.NAMES[b[2]] or ""
        ok(not name:find(" Aura$") and (not name:find("^Seal ") or a >= 517 and a <= 520 or a == 515), name .. " on " .. a)
    end end
    apart()
    ok(bars[506][2] == 118 and bars[600][2] == 1, "an item on a trigger stays, another page too")
    local macro, smith, seen = 0, 0, {}
    for a, b in pairs(bars) do
        if b[1] == "macro" then macro = a elseif b[2] == 2018 then smith = a end
        local name = b[1] == "spell" and P.NAMES[b[2]]
        ok(not name or not seen[name], "twice: " .. tostring(name)) seen[name or a] = true
    end
    ok(macro > 528 and macro <= 584 and smith > 528 and smith <= 584, "a full bar: his macro and his craft moved to another page, nothing of his is gone")
    ok(not seen["Blessing of Sacrifice"], "nothing that is not learned")
    local plan = K.Plan() for _, p in ipairs(plan) do ok(not p.change, "a second look finds nothing to change: " .. p.name) end
    ok(K.Hints().a == nil and K.Hints().x, "only the way back is offered")
    W.Pad("PAD3") W.Run(1) ok(alike(before, bars) and not ns.cdb.padKeys, "the old buttons are back")
    -- a button he changed since stays as he made it
    K.Apply() bars[503] = { "spell", 635 } K.Undo() ok(bars[503][2] == 635 and bars[502][2] == 635 and bars[501][1] == "macro", "his later change stays")
    -- two places for potions: kept free, filled with his macros, wherever those are now
    K.Undo() bars[506] = nil K.Apply() ok(not bars[506] and not bars[507] and K.List()[14].ghost and K.List()[15].ghost, "two places stay free") K.Undo()
    P.macros = { [1] = { "MP", 1, "#showtooltip\n/use Minor Mana Potion" }, [121] = { "Pots", 1, "/use item:929" }, [122] = { "Healing", 1, "/cast Holy Light" } }
    before = copy(bars) K.Apply() ok(bars[506][2] == 121 and bars[507][2] == 1, "his macros are put there") K.Undo() ok(alike(before, bars), "and taken off again")
    bars[504], bars[524] = { "macro", 121, "Pots" }, { "item", 2455 } before = copy(bars)
    K.Apply() ok(bars[506][2] == 121 and bars[507][2] == 2455, "both from elsewhere to their places") K.Undo() ok(alike(before, bars), "back")
    bars[504], bars[524], P.macros = nil, nil, {} bars[504] = { "spell", 635 }
    -- the other specs, and the page that shows
    P.page = 2 W.Pad("PAD4") W.Run(1) ok(K.Spec() == "PALADIN_RETRIBUTION", "Y: another spec") K.Apply()
    ok(on(K, "N", 1) == "Holy Strike" and bars[529][2] == 10332 and on(K, "L", 4) == "Will of the Forsaken", "on the second page") K.Undo() P.page = nil K.Apply() apart()
    K.Undo() W.Pad("PAD4") W.Run(1) K.Apply() ok(on(K, "N", 1) == "Flash of Light", "Holy") apart() K.Undo()
    -- a fight, something on the cursor, a spell the game does not give
    W.combat = true K.Apply() K.Undo() W.combat = false
    C_Spell.PickupSpell(635) local held = copy(bars) K.Apply() ok(alike(held, bars), "not over a full cursor") ClearCursor()
    P.refused = 1279399 K.Apply() ok(K.note and on(K, "B", 8) ~= "Summon Warhorse", "a refused one leaves its place alone: " .. tostring(K.note)) P.refused = nil
    -- the game's own button for the blessings: in place of the single ones, Freedom and Protection beside it; the auras' one goes
    K, bars = start() P.Flyout(9, "Blessings", { 19740, 19742, 20217, 1038, 1044, 1022, 6940 }) P.Flyout(270, "Auras", { 7294, 465 }) P.Flyout(5, "Portals", { 3561 })
    bars[501], bars[503], bars[521] = { "flyout", 270 }, { "flyout", 5 }, { "spell", 19742 } before = copy(bars)
    K.Apply() ok(bars[523][1] == "flyout" and bars[523][2] == 9 and on(K, "B", 1) == "Blessing of Freedom" and on(K, "B", 2) == "Blessing of Protection", "one button for the blessings")
    local other for a, b in pairs(bars) do
        local name = b[1] == "spell" and P.NAMES[b[2]]
        ok(name ~= "Blessing of Wisdom" and name ~= "Blessing of Kings" and name ~= "Blessing of Might", "no single one: " .. tostring(name))
        ok(b[1] ~= "flyout" or b[2] ~= 270, "no auras") other = other or b[1] == "flyout" and b[2] == 5
    end
    ok(other, "a row of other spells is his own") for _, p in ipairs(K.Plan()) do ok(not p.change, "nothing left to change") end
    ok(K.List()[1].title, "the list draws") K.Undo() ok(alike(before, bars), "back, the auras' button too")
    -- his bars of 2027-01-02: two sets of old macros in the way of the blessings, a mana potion in the healing macro, three horses
    K, bars = start() P.Flyout(264, "Blessings", { 19740, 19742, 20217, 1038, 1044, 1022, 6940 })
    P.macros = { [1] = { "Mount", 1, "#showtooltip Blue Skeletal Horse\n/dismount [mounted]\n/stopmacro [mounted]\n/cast Blue Skeletal Horse" }, [2] = { "ddd", 1, "/cast summon warhorse" },
        [3] = { "Potion", 1, "#showtooltip item:13443\n/use item:13443" }, [4] = { "Mana Potion", 1, "#showtooltip item:13443\n/use item:13443" }, [5] = { "PolestarTarget", 1, "/cleartarget [dead]\n/targetexact Kebok" }, [6] = { "Eat & Drink", 1, "/use item:1645" } }
    bars[505], bars[506], bars[507] = { "macro", 6, "Eat & Drink" }, { "macro", 5, "PolestarTarget" }, { "spell", 20577 }
    bars[522], bars[523], bars[524], bars[527], bars[528] = { "macro", 1, "Mount" }, { "macro", 3, "Potion" }, { "macro", 4, "Mana Potion" }, { "macro", 2, "ddd" }, { "companion", 77, nil, C_Spell.GetSpellTexture(1279399) }
    P.mounts = { [1279399] = 77 }
    before = copy(bars) K.Apply()
    ok(bars[506][3] == "Potion" and bars[507][3] == "Mana Potion" and bars[505][3] == "Eat & Drink" and on(K, "L", 4) == "Will of the Forsaken" and on(K, "B", 4) == "Cannibalize", "food, the potions by their names, the racial")
    ok(on(K, "B", 1) == "Blessing of Freedom" and on(K, "B", 2) == "Blessing of Protection" and bars[523][1] == "flyout" and bars[523][2] == 264, "the blessings are all there")
    local horses, lost = 0, { ["PolestarTarget"] = true, ["Mount"] = true, ["Eat & Drink"] = true }
    for a, b in pairs(bars) do
        if b[1] == "companion" or b[1] == "summonmount" or b[2] == 1279399 or b[3] == "ddd" then horses = horses + 1 ok(a == 528, "the horse has its place: " .. a) end
        if b[3] then lost[b[3]] = nil end
    end
    ok(horses == 1 and not next(lost), "one horse of the class, and his other macros are on the bars") ok(on(K, "N", 1) == "Holy Shield", "and the plan stands")
    for _, p in ipairs(K.Plan()) do ok(not p.change, "nothing left to change: " .. p.name) end
    K.Undo() ok(alike(before, bars), "back as it was, the twins too") P.mounts = nil
    -- a low level: no gaps among the good buttons, and every macro he can have
    K, bars = start(nil, { 679, 20271, 635, 21084, 465, 498 }) W.spells = {} K.Apply() apart()
    for i = 1, 4 do ok(bars[500 + i], "the cross is full") end
    K, bars = start() for a = 501, 528 do bars[a] = { "macro", a, "M" .. a } end before = copy(bars)
    K.Apply() local there = 0 for a, b in pairs(bars) do if b[1] == "macro" then there = there + 1 ok(a > 528, "the plan comes first") end end ok(there == 28, "his bar moves to the next page whole") K.Undo() ok(alike(before, bars), "and back")
    for a = 501, 584 do bars[a] = { "macro", a, "M" .. a } end before = copy(bars) K.Apply() ok(alike(before, bars), "all three pages full of his own things stay") for a = 529, 584 do bars[a] = nil end
    -- random bars: nothing of his is lost, and the way back is exact
    math.randomseed(7)
    local ids = {} for id in pairs(P.NAMES) do ids[#ids + 1] = id end table.sort(ids)
    for round = 1, 200 do
        for a = 501, 528 do local r = math.random(4) bars[a] = r == 1 and { "macro", a, "M" .. a } or r == 2 and { "spell", ids[math.random(#ids)] } or nil end
        before = copy(bars) ns.cdb.padKeys = nil K.spec = ({ "PALADIN_PROTECTION", "PALADIN_RETRIBUTION", "PALADIN_HOLY" })[round % 3 + 1] K.Apply()
        local mine = {} for _, b in pairs(bars) do if b[1] == "macro" then mine[b[2]] = true end end
        for _, b in pairs(before) do ok(b[1] ~= "macro" or mine[b[2]], "a macro is lost") end
        K.Undo() ok(alike(before, bars), "back as it was, round " .. round)
    end
    -- the same four buttons for every class and spec: food, both potions, the mount
    for class, info in pairs(ns.Classes) do for _, spec in ipairs({ info.tabs[1], info.tabs[2], info.tabs[3], info.extra }) do
        fresh() P.Install(W, P.Learn(ns.PadPlans, ns.PadRacials, class), class) ns = W.Load() ns.cdb.spec = spec K, bars = ns.PadKeys, P.bars
        P.macros = { [1] = { "Mount", 1, "/cast Blue Skeletal Horse" }, [2] = { "Eat & Drink", 1, "/use item:1645" }, [3] = { "Potion", 1, "/use item:929" }, [4] = { "Mana Potion", 1, "/use item:2455" } }
        bars[501], bars[520] = { "macro", 3, "Potion" }, { "macro", 2, "Eat & Drink" }
        K.Apply() local nomana = ns.PadPlans[class].nomana
        ok(bars[505][3] == "Eat & Drink" and bars[506][3] == "Potion" and (nomana and bars[507][1] == "spell" or not nomana and bars[507][3] == "Mana Potion"), spec .. ": food and potions in their places")
local racial for _, id in pairs(ns.PadRacials) do racial = racial or id == bars[508][2] end
        ok((bars[528][3] == "Mount" or ns.PadPlans[class].mounts and bars[528][2] == 1279399) and racial, spec .. ": the mount and the racial")
        K.Undo() ok(bars[501][3] == "Potion" and not bars[528], spec .. ": back")
    end end
    -- two sets of talents: the one that is on counts; the game's own call tells of the first
    fresh() P.Install(W) W.tab, W.group, W.sets = 3, 2, { { 0, 5, 31 }, { 2, 32, 0 } } ns = W.Load() ns.cdb.spec = "AUTO"
    ok(ns.PadKeys.Spec() == "PALADIN_PROTECTION" and select(2, ns.Spec()) == "PALADIN_PROTECTION", "the second set is on") W.group = 1 ok(ns.PadKeys.Spec() == "PALADIN_RETRIBUTION", "the first again")
    W.sets = nil ok(ns.PadKeys.Spec() == "PALADIN_RETRIBUTION", "no answer from the trees: as before")
    -- every other class: the plans name only spells they know, every spec fills its buttons, nothing of his is lost
    local plans, racials, count = ns.PadPlans, ns.PadRacials, 0
    for class, info in pairs(ns.Classes) do
        local d = plans[class]
        ok(d, "a plan for " .. class)
        local function known(keys, where) for _, key in ipairs(keys) do
            ok(d.spells[key] or d.mounts and d.mounts[key] or d.groups and d.groups[key] or racials[key] or ({ forsaken = 1, charger = 1, horse = 1, warhorse = 1, dreadsteed = 1, felsteed = 1 })[key], where .. ": " .. key)
        end end
        known(d.rest, class)
        local all = { unpack(info.tabs) } all[#all + 1] = info.extra
        for _, spec in ipairs(all) do
            local plan = d.plans[spec] count = count + 1
            ok(plan and #plan.N == 4 and #plan.R == 8 and #plan.L == 8 and #plan.B == 8, "the layers of " .. spec) known(plan.rest, spec)
            for _, layer in ipairs({ "N", "R", "L", "B" }) do for i, keys in ipairs(plan[layer]) do known(keys, spec .. layer .. i) end end
        end
    end
    ok(count == 28, "every spec")
    for class, info in pairs(ns.Classes) do if class ~= "PALADIN" then
        local d, spells = plans[class], P.Learn(plans, racials, class)
        local all = { unpack(info.tabs) } all[#all + 1] = info.extra
        for _, spec in ipairs(all) do
            fresh() P.Install(W, spells, class) ns = W.Load() ns.cdb.spec = spec K, bars = ns.PadKeys, P.bars
            if d.own then P.Flyout(d.own.flyout, "Forms", d.own.spells) end
            ok(K.Fits() and K.Spec() == spec, "the tab is there for " .. spec)
            local mine, seen = {}, {} for _, id in ipairs(d.own and d.own.spells or {}) do mine[id] = true end
            bars[501], bars[513] = { "macro", 7, "Pull" }, { "spell", d.own and d.own.spells[1] or spells[1] } before = copy(bars)
            K.Apply()
            for a = 501, 528 do
                local b = bars[a]
                ok(b or a == 506 or a == 528 or a == 507 and not d.nomana, spec .. ": an empty button " .. a)
                ok(not b or b[1] == "macro" or not mine[b[2]] and not seen[b[2]], spec .. ": twice, or a form, on " .. a) if b then seen[b[2]] = true end
            end
            for a = 529, 584 do if bars[a] then seen[bars[a][2]] = true end end ok(bars[501][1] == "spell" and seen[7], spec .. ": his macro left the best button") K.List() K.Status()
            for _, p in ipairs(K.Plan()) do ok(not p.change, spec .. ": a second look finds nothing") end
            K.Undo() ok(alike(before, bars), spec .. ": back")
            -- little is learned: the cross is full first, every time
            for round = 1, 12 do
                local few = {} for _, id in ipairs(spells) do if math.random(5) == 1 then few[#few + 1] = id end end
                P.Install(W, few, class) bars = P.bars
                for a = 501, 528 do local r = math.random(4) bars[a] = r == 1 and { "macro", a, "M" .. a } or r == 2 and { "spell", spells[math.random(#spells)] } or nil end
                before = copy(bars) ns.cdb.padKeys = nil K.Apply()
                local there = {} for _, b in pairs(bars) do if b[1] == "macro" then there[b[2]] = true end end
                for _, b in pairs(before) do ok(b[1] ~= "macro" or there[b[2]], spec .. ": a macro is lost") end
                K.Undo() ok(alike(before, bars), spec .. ": back, round " .. round)
            end
        end
    end end
    -- the other class's own rules: the aspects' button stays, a mage's portals are his own row, a warrior keeps one place for a potion
    local function class(name, spec) fresh() P.Install(W, P.Learn(plans, racials, name), name) ns = W.Load() ns.cdb.spec = spec K, bars = ns.PadKeys, P.bars end
    class("HUNTER", "HUNTER_SURVIVAL") P.Flyout(253, "Aspects", { 13165, 13163, 5118 }) bars[501] = { "flyout", 253 } K.Apply()
    ok(bars[501][2] == 253, "the aspects stay") for _, b in pairs(bars) do ok(b[1] ~= "spell" or b[2] ~= 13165 and b[2] ~= 5118, "no single aspect") end K.Undo() ok(bars[501][2] == 253, "still")
    bars[501] = nil K.Apply() ok(bars[527][1] == "flyout", "or they get their place") K.Undo()
    class("WARRIOR", "WARRIOR_ARMS") P.macros = { [121] = { "HP", 1, "/use item:929" }, [122] = { "MP", 1, "/use item:2455" } } K.Apply()
    ok(bars[506][1] == "macro" and bars[507][1] == "spell", "one potion for a warrior") K.Undo()
    -- a stance with a row of its own in place of the left trigger's: that row is filled, the one under it left alone
    local cvar = GetCVar GetCVar = function(n) if n == "GamepadStanceBarOverride" then return "2" end return cvar and cvar(n) end P.stance = 700
    bars[505] = { "macro", 5, "Under" } K.Apply() ok(bars[505][1] == "macro" and not bars[506] and bars[704] and bars[704][1] == "spell", "the stance's own row") K.List() K.Shown()
    ok(K.Status():find(ns.L.K_LEFT_T, 1, true), "and it says so") K.Undo() ok(not bars[704] and bars[505], "back") P.stance, GetCVar = nil, cvar
    W.class = "MONK" ok(not K.Fits(), "no plan, no tab")
    GetActionInfo, PlaceAction, GetCursorInfo, ClearCursor, PickupAction, GetActionText, GetActionTexture = unpack(was, 1, 7)
    C_GamepadUI, GamepadMainActionBarFrame, C_InputInterfaceStyle = nil, nil, nil
end

io.write("ok, ", n, " checks\n")
