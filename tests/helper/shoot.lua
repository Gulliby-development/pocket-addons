-- Pictures of the window: cd gulli-toolkit; lua5.1 <repo>/tests/helper/shoot.lua <out folder>
Preview, ROOT = true, arg[0]:match("^(.*)/tests/helper/[^/]*$")
local R = dofile("tools/preview/frames.lua")
local W = dofile(ROOT .. "/tests/helper/wow.lua")
R.Install(W) R.Reset(1024, 768) UIParent = R.UIParent
GameFontHighlightMedium = true
local make = CreateFrame
CreateFrame = function(k, n, p, t)
    local f = make(k, n, p, t)
    local cfs = f.CreateFontString
    rawset(f, "CreateFontString", function(self, a, b, font)
        local s = cfs(self, a, b)
        s:SetFont("Fonts\\FRIZQT__.TTF", font:find("Large") and 16 or font:find("Medium") and 14 or 12, "")
        if font:find("GameFontNormal") then s:SetTextColor(1, .82, 0) else s:SetTextColor(1, 1, 1) end
        return s
    end)
    return f
end
local function save(name)
    local h = io.open(arg[1] .. "/" .. name .. ".html", "w") h:write(R.Html(UIParent, 0)) h:close()
    for _, o in ipairs(R.Overlaps(UIParent)) do print(name, "overlap", o[1], o[2]) end
    for _, t in ipairs(R.Outside(UIParent)) do print(name, "outside", t) end
    for _, t in ipairs(R.Cut(UIParent)) do print(name, "cut", t[1], t[2], t[3]) end
end
local I = "Interface\\Icons\\"
W.money = 184300
for _, t in ipairs({ { 2592, "Шерсть", "INV_Fabric_Wool_01", 47 }, { 2772, "Железная руда", "INV_Ore_Iron_01", 23 }, { 3821, "Златошип", "INV_Misc_Herb_15", 12 }, { 3818, "Бледнолист", "INV_Misc_Herb_12", 9 },
    { 4234, "Толстая кожа", "INV_Misc_LeatherScrap_08", 20 }, { 1529, "Нефрит", "INV_Misc_Gem_Stone_01", 2 }, { 3356, "Королевская кровь", "INV_Misc_Herb_03", 14 }, { 4338, "Магическая ткань", "INV_Fabric_Mageweave_01", 31 }, { 3575, "Слиток железа", "INV_Ingot_Iron", 6 }, { 1206, "Моховой агат", "INV_Misc_Gem_Opal_02", 3 } }) do
    W.Item{ id = t[1], name = t[2], icon = I .. t[3], class = 7, sub = 5, sell = 10 } W.Put(t[1], t[4])
end
W.Item{ id = 1, name = "Старая кираса", quality = 2, class = 4, sub = 3, loc = "INVTYPE_CHEST", inv = 5, stats = { ITEM_MOD_STRENGTH_SHORT = 5 }, bind = 1 } W.worn[5] = { id = 1, link = W.Link(1) }
local function gear(id, name, q, loc, inv, icon, str, sta, price, sub, class, dps)
    W.Item{ id = id, name = name, quality = q, class = class or 4, sub = sub or 3, loc = loc, inv = inv, icon = I .. icon, level = 25, ilvl = 30, bind = 2, stats = { ITEM_MOD_STRENGTH_SHORT = str, ITEM_MOD_STAMINA_SHORT = sta, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = dps } }
    W.List(id, price)
end
gear(21, "Кираса ополчения воинов Западного края", 2, "INVTYPE_CHEST", 5, "INV_Chest_Chain_05", 14, 9, 42000)
gear(22, "Чешуйчатые поножи", 2, "INVTYPE_LEGS", 7, "INV_Pants_03", 11, 6, 21500)
gear(23, "Кольцо силы", 3, "INVTYPE_FINGER", 11, "INV_Jewelry_Ring_03", 9, 0, 960000, 0)
gear(24, "Перчатки разбойника", 2, "INVTYPE_HAND", 10, "INV_Gauntlets_04", 5, 3, 7300)
gear(25, "Боевой топор", 3, "INVTYPE_2HWEAPON", 17, "INV_Axe_09", 12, 5, 150000, 1, 2, 28)
for _, x in ipairs({ { 2592, 900 }, { 2772, 1800 }, { 3821, 700 }, { 3818, 1200 }, { 4234, 2400 }, { 1529, 3300 }, { 4338, 1100 } }) do W.List(x[1], x[2], 200) end
local ns = W.Load()
W.Fire("AUCTION_HOUSE_SHOW") W.Run(25)
W.Pad("PADDDOWN") W.Run(1) ns.Draw() save("post")
W.Pad("PADRSHOULDER") W.Run(1) save("empty")
W.Pad("PAD4") W.Run(3) save("scan")
W.Run(60) W.Pad("PADDDOWN") W.Run(1) W.Pad("PAD1") W.Run(2) save("upgrades")

W.Fire("AUCTION_HOUSE_CLOSED") W.Run(1)
W.acts = { [11] = { fullName = "Курганы Иглошкурых", minLevelSuggestion = 28, maxLevelSuggestion = 38, maxNumPlayers = 5 }, [12] = { fullName = "Монастырь Алого ордена: Кладбище", minLevelSuggestion = 26, maxLevelSuggestion = 36, maxNumPlayers = 5 },
    [13] = { fullName = "Гномреган", minLevelSuggestion = 24, maxLevelSuggestion = 34, maxNumPlayers = 5 } }
W.spellNames = setmetatable({}, { __index = function() return "Бездонная мана" end })
W.addons.EllesmereUIQoL, EllesmereUIDB = true, { quickLoot = true, autoOpenContainers = true }
RXP = { settings = { profile = { enableQuestAutomation = true } } }
ns.cdb.role = "DAMAGER" W.points = 2
PocketHelper_Toggle() W.Run(1) W.Pad("PAD1") W.Run(1) W.Pad("PADDDOWN") W.Run(1) save("dungeons")
W.lfg = { { name = "Гром Ночной", t = true }, { name = "Лира Светлая", h = true }, { name = "Тарн", d = true } }
W.Pad("PAD4") W.Run(4) W.Pad("PAD1") W.Run(2)
W.party = { { name = "Гром Ночной", role = "TANK" } } W.Fire("GROUP_ROSTER_UPDATE") W.Run(1) save("group")
ns.OpenOn("SlotTab") W.Run(1) ns.cdb.slots.ring, ns.cdb.slots.trinket, ns.cdb.slots.main = "tell", "off", "tell" ns.cdb.loose.feet = true
for i = 1, 11 do W.Pad("PADDDOWN") end W.Run(1) save("slots")
W.Pad("PADRSHOULDER") W.Run(1) W.Pad("PADDDOWN") W.Run(1) save("auto")
for i = 1, 16 do W.Pad("PADDDOWN") end W.Run(1) save("auto2")

W.Fire("AUCTION_HOUSE_CLOSED") W.Run(1) W.party = {}
W.class, W.listings, ns.cdb.spec = "PALADIN", {}, "PALADIN_RETRIBUTION"
local function weapon(id, name, loc, inv, sub, dps, str, sta, price, icon) gear(id, name, 2, loc, inv, icon, str, sta, price, sub, 2, dps) end
weapon(101, "Driftwood Smasher", "INVTYPE_2HWEAPON", 17, 5, 7.9, 2, 3, 1, "INV_Mace_09")
W.listings = {}
W.worn = { [16] = { id = 101, link = W.Link(101) }, [5] = { id = 1, link = W.Link(1) } }
W.Item{ id = 104, name = "Щит новобранца", quality = 1, loc = "INVTYPE_SHIELD", class = 4, sub = 6, sell = 5, icon = I .. "INV_Shield_06", stats = { RESISTANCE0_NAME = 120, ITEM_MOD_STAMINA_SHORT = 2 } } W.Put(104, 1, true)
weapon(102, "Heavy Copper Maul", "INVTYPE_2HWEAPON", 17, 5, 10.8, 4, 0, 5799, "INV_Hammer_16")
weapon(103, "Ironwood Hammer", "INVTYPE_WEAPON", 13, 4, 19, 3, 3, 13000, "INV_Mace_01")
gear(105, "Runed Copper Belt", 2, "INVTYPE_WAIST", 6, "INV_Belt_03", 4, 2, 410)
gear(106, "Rough Bronze Boots", 2, "INVTYPE_FEET", 8, "INV_Boots_05", 3, 2, 600)
gear(107, "War Paint Gloves", 2, "INVTYPE_HAND", 10, "INV_Gauntlets_04", 3, 1, 700)
W.Fire("AUCTION_HOUSE_SHOW") W.Run(3) W.Pad("PADRSHOULDER") W.Run(1) W.Pad("PAD4") W.Run(70)
for i, v in ipairs(ns.Upgrades.List()) do W.Pad("PADDUP") end
local shot = 0
for i, v in ipairs(ns.Upgrades.List()) do
    if i > 1 then W.Pad("PADDDOWN") end W.Run(1)
    local id = v.row.info.id
    if id == 102 then save("two") elseif id == 103 then save("one") elseif id == 105 then save("belt") end
end

W.Fire("AUCTION_HOUSE_CLOSED") W.Run(1) W.level, W.money, W.listings = 18, 16800, {}
W.worn[16] = { id = 102, link = W.Link(102) }
for _, t in ipairs({ { 954, "Scroll of Strength", "INV_Scroll_02", 240, 1 }, { 2454, "Elixir of Minor Strength", "INV_Potion_56", 90, 1 }, { 3390, "Elixir of Lesser Agility", "INV_Potion_92", 410, 1 }, { 247754, "Minor Arcane Elixir", "INV_Potion_30", 300, 1 },
    { 5480, "Lean Venison", "INV_Misc_Food_14", 60, 1 }, { 3241, "Heavy Weightstone", "INV_Stone_WeightStone_03", 70, 1 }, { 929, "Healing Potion", "INV_Potion_51", 350, 1 }, { 858, "Lesser Healing Potion", "INV_Potion_50", 80, 1 }, { 3385, "Lesser Mana Potion", "INV_Potion_71", 260, 1 },
    { 247240, "Discolored Healing Potion", "INV_Potion_54", 390, 1 }, { 247239, "Lesser Discolored Healing Potion", "INV_Potion_49", 120, 1 }, { 250339, "Minor Mageblood Elixir", "INV_Potion_45", 150, 1 }, { 250939, "Lesser Frenzy Potion", "INV_Potion_41", 200, 1 } }) do
    W.Item{ id = t[1], name = t[2], icon = I .. t[3], class = 0, quality = t[5], sell = 5 } W.List(t[1], t[4], 60)
end
W.Put(858, 5)
W.Fire("AUCTION_HOUSE_SHOW") W.Run(3) W.Pad("PADRSHOULDER") W.Pad("PADRSHOULDER") W.Run(60) save("buffs")

W.Fire("AUCTION_HOUSE_CLOSED") W.Run(1) W.zone = "Тернистая долина" W.Log({ "Тернистая долина", 1, 2, 3, 4, 5, "Дуротар", 6 })
W.party = { { name = "Гром Ночной", role = "TANK" } } ns.Group.on = false
ns.OpenOn("Auto") W.Run(1) for i = 1, 3 do W.Pad("PADDDOWN") end W.Run(1) save("share")
W.Pad("PAD3") W.Run(3) save("sharing")

ns.Close() W.Run(1) W.listings = {} W.zone = "Durotar" W.Fire("CHAT_MSG_WHISPER", "hello", "Bob Stone") PocketHelper_Say() W.Run(1) W.Pad("PADDDOWN") W.guild, W.target = true, "Mage Man" W.trade = true W.Run(1) save("say") W.Pad("PAD1") W.Run(1) save("where") W.Pad("PAD2")
W.Pad("PADDRIGHT") W.Pad("PADDRIGHT") W.Run(1) save("portal") W.Pad("PADDRIGHT") W.Run(1) save("ask")

ns.Close() W.Run(1) W.party, W.level, W.zone = {}, 20, "Степи"
for _, t in ipairs({ { 9001, "Клык равнинного волка", "INV_Misc_Bone_08", 6 }, { 9002, "Старая реликвия из руин", "INV_Misc_Idol_03", 1 }, { 9004, "Рог кодо", "INV_Misc_Horn_01", 3 } }) do W.Item{ id = t[1], name = t[2], icon = I .. t[3], class = 12 } W.Put(t[1], t[4], true) end
W.QuestLog{ "Степи", { 50001, "Угроза с равнин", 9, text = "2/8 Клык равнинного волка" }, { 50002, "Высокое задание", 19 }, { 50008, "Послание вождя в Перекрёсток", 10 }, "Дуротар", { 50003, "Маленькое поручение", 5 }, { 50005, "Проводи меня домой", 7, state = "failed" } }
PocketHelper_Clean() W.Run(1) save("clean") for i = 1, 9 do W.Pad("PADDDOWN") end W.Run(1) save("cleanlow")
W.Pad("PAD3") W.Run(1) W.Pad("PADDDOWN") W.Run(1) save("cleanlist") for i = 1, 3 do W.Pad("PADDDOWN") end W.Pad("PAD1") W.Run(1) save("cleanoff")
-- The buttons tab: an undead paladin with a macro and a potion of his own
ns.Close() W.Run(1)
local P = dofile(ROOT .. "/tests/helper/padkeys.lua") P.Install(W) ns.cdb.spec = "PALADIN_PROTECTION" P.Flyout(9, "Blessings", { 19740, 19742, 20217, 1038, 1044, 1022 })
P.bars[501], P.bars[502] = { "spell", 635 }, { "spell", 20271 }
P.macros = { [121] = { "Healing Potion", I .. "INV_Potion_54", "/use item:929" } }
ns.OpenOn("PadKeys") W.Run(1) save("keys") W.Pad("PADDRIGHT") W.Pad("PADDRIGHT") W.Pad("PADDRIGHT") W.Pad("PAD1") W.Run(1) save("keysdone")
-- The column beside the trade window (the game's window is only a gray box here)
ns.Close()
W.worn = {}
for _, x in ipairs({ { 16, 9016, "INVTYPE_2HWEAPON", "INV_Sword_27", 2 }, { 5, 9005, "INVTYPE_CHEST", "INV_Chest_Chain_05" }, { 15, 9015, "INVTYPE_CLOAK", "INV_Misc_Cape_02" }, { 9, 9009, "INVTYPE_WRIST", "INV_Bracer_07" },
    { 10, 9010, "INVTYPE_HAND", "INV_Gauntlets_04" }, { 8, 9008, "INVTYPE_FEET", "INV_Boots_05" }, { 7, 9007, "INVTYPE_LEGS", "INV_Pants_03" }, { 17, 9017, "INVTYPE_SHIELD", "INV_Shield_06" }, { 18, 9018, "INVTYPE_RANGED", "INV_Weapon_Bow_07" } }) do
    W.Item{ id = x[2], name = "Вещь", quality = 2, class = x[5] or 4, sub = 1, loc = x[3], icon = I .. x[4] } W.worn[x[1]] = { id = x[2], link = W.Link(x[2]) }
end
TradeFrame = CreateFrame("Frame", "TradeFrame", UIParent) TradeFrame:SetSize(344, 446) TradeFrame:SetPoint("TOPLEFT", 16, -116)
local gray = TradeFrame:CreateTexture(nil, "BACKGROUND") gray:SetColorTexture(.25, .25, .27, 1) gray:SetAllPoints()
W.Trade(true) PocketHelper_Enchant() W.Run(1) save("trade")
