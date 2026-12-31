-- Pictures: cd gulli-toolkit; lua5.1 <repo>/tests/neats/shoot.lua <repo> <out folder>
local ROOT_, OUT = arg[1], arg[2]
ROOT = ROOT_
Preview = true
local R = dofile("tools/preview/frames.lua")
local W = dofile(ROOT_ .. "/tests/neats/wow.lua")
local mine = W.frames
R.Install(W) R.Reset(1024, 768) UIParent = R.UIParent
GameFontHighlight = true
BARS = {}
PIC = { [135959] = "Spell_Holy_RighteousFury", [132347] = "Spell_Holy_SealOfMight", [135974] = "Ability_ThunderBolt", [135291] = "INV_Hammer_01" }
local function peek(o, k)
    local fn = o[k]
    if fn then rawset(o, k, function(self, ...)
        local a = { ... } for i = 1, select("#", ...) do a[i] = W.Peek(a[i]) end
        return fn(self, unpack(a, 1, select("#", ...))) end) end
end
local make = CreateFrame
CreateFrame = function(k, n, p, t)
    local f = make(k, n, p, t)
    local cfs = f.CreateFontString
    local ct = f.CreateTexture
    rawset(f, "CreateTexture", function(self, ...) local t = ct(self, ...) local st = t.SetTexture
        rawset(t, "SetTexture", function(o, x, ...) return st(o, PIC[x] and "Interface\\Icons\\" .. PIC[x] or x, ...) end) return t end)
    rawset(f, "CreateFontString", function(self, a, b) local s = cfs(self, a, b) s:SetFont("Fonts\\FRIZQT__.TTF", 12, "") peek(s, "SetText") peek(s, "SetFormattedText") return s end)
    if k == "StatusBar" then
        local t, lo, hi, v = f:CreateTexture(nil, "ARTWORK"), 0, 1, 0
        t:SetPoint("TOPLEFT") t:SetPoint("BOTTOMLEFT")
        BARS[#BARS + 1] = function() t:SetWidth(math.max(.01, f:GetWidth() * math.min(1, (v - lo) / math.max(1e-6, hi - lo)))) end
        rawset(f, "SetStatusBarColor", function(_, r, g, b, a) t:SetColorTexture(r, g, b, a or 1) end)
        rawset(f, "SetValue", function(_, x) v = x end)
        rawset(f, "SetMinMaxValues", function(_, a, b) lo, hi = a, b end)
        peek(f, "SetValue") peek(f, "SetMinMaxValues") end
    return f
end
_ECHAT_DB = { profile = { chat = { visibilityOverride = "never" } } }
local PN = W.Load(ROOT_ .. "/PocketNeats/")
local V, M, N = PN.V, PN.M, PN.N
local function save(name)
    for _, fn in ipairs(BARS) do fn() end
    local h = io.open(OUT .. "/" .. name .. ".html", "w") h:write(R.Html(UIParent, 0)) h:close()
    for _, o in ipairs(R.Overlaps(UIParent)) do print(name, "overlap", o[1], o[2]) end
    for _, t in ipairs(R.Outside(UIParent)) do print(name, "outside", t) end
    for _, t in ipairs(R.Cut(UIParent)) do print(name, "cut", t[1], t[2], t[3]) end
end
X = { [135959] = "Spell_Holy_RighteousFury", [132347] = "Spell_Holy_SealOfMight", [135974] = "Ability_ThunderBolt", [135291] = "INV_Hammer_01" }
for _, x in pairs(W.spells) do x[2] = "Interface\\Icons\\" .. X[x[2]] end
W.spells[20154][1] = "Печать праведности"
local SP = { { 6603, 412 }, { 2495, 361 }, { 20154, 190 }, { 20271, 114 } }
local id = 0
local function fight(sec, others, name, k)
    id = id + 1
    local s = { id = id, name = name, sec = sec, [0] = {} }
    for _, o in ipairs(others or {}) do table.insert(s[0], o) end
    local l, sum = {}, 0
    for i, x in ipairs(SP) do l[i] = { x[1], math.floor(x[2] * (k or 1)) } sum = sum + l[i][2] end
    table.insert(s[0], { guid = "Player-1", name = "Гулли", class = "PALADIN", amount = sum, spells = l })
    table.sort(s[0], function(a, b) return a.amount > b.amount end)
    W.Fire("PLAYER_REGEN_DISABLED") table.insert(W.sessions, s) W.all = s
    local BT = W.ns.BT
    for _, x in ipairs(l) do local n, ic = PN.D.SpellInfo(x[1]) BT:CountSpell(n, x[2], false, false, "|T" .. ic .. ":0|t") end
    W.Run(14)
end
local function over() W.Fire("PLAYER_REGEN_ENABLED") W.Run(1.5) end
W.target = { name = "Дикий кабан", class = "normal" }
for i = 1, 5 do fight(24 + i, nil, "Дикий кабан") over() W.Run(9) end
fight(21, nil, "Дикий кабан") N.Sample() W.Run(1.9) save("solo") over() W.Run(1) save("result") W.Run(9)
W.party = 4
local p = { { guid = "P2", name = "Огнелана", class = "MAGE", amount = 4310 }, { guid = "P3", name = "Бронемир", class = "WARRIOR", amount = 2905 },
    { guid = "P4", name = "Тихострел", class = "HUNTER", amount = 2440 }, { guid = "P5", name = "Лира", class = "PRIEST", amount = 322 } }
W.target = { name = "Мутанус Пожиратель", class = "elite" }
fight(72, p, "Мутанус Пожиратель", 3.5) save("group") PN.Toggle() save("big") PN.Toggle() over() save("card") W.Run(12) save("after")
PN.Toggle() save("players") W.Pad("PADDDOWN") W.Pad("PAD1") save("breakdown") W.Pad("PAD2")
W.sessions[#W.sessions][5] = { { guid = "Player-1", name = "Гулли", class = "PALADIN", amount = 3 }, { guid = "P3", name = "Бронемир", class = "WARRIOR", amount = 2 } }
W.sessions[#W.sessions][9] = { { guid = "P5", name = "Лира", class = "PRIEST", amount = 1 } }
V.Tab(4) save("misc") W.addons.EllesmereUIDamageMeters = true V.Tab(V.SETTINGS_TAB) save("settings")
for _ = 1, 12 do W.Pad("PADDDOWN") end save("settings2") for _ = 1, 9 do W.Pad("PADDUP") end W.Pad("PAD1") save("move")
W.Pad("PAD2") PN.db.farmOn = true
-- the farm: bags and an XP bar as they stand in the game, then the plate, a find and the page
W.party = 0
local function real(name, l, b, w, h, c)
    local f = CreateFrame("Frame", name, UIParent) f:SetSize(w, h) f:SetPoint("BOTTOMLEFT", l, b)
    local t = f:CreateTexture() t:SetAllPoints() t:SetColorTexture(unpack(c))
    rawset(f, "GetLeft", function() return l end) rawset(f, "GetBottom", function() return b end)
    rawset(f, "GetWidth", function() return w end) rawset(f, "GetHeight", function() return h end)
    rawset(f, "GetEffectiveScale", function() return 1 end) rawset(f, "GetEffectiveAlpha", function() return 1 end)
end
rawset(UIParent, "GetEffectiveScale", function() return 1 end)
real("EllesmereEAB_XPBar", 316, 1, 397, 16, { .45, .2, .6 }) real("ThumbButtons", 0, 1, 75, 60, { .3, .25, .2 }) real("LauncherFPS", 75, 1, 130, 45, { .1, .1, .1 })
local I = "Interface\\Icons\\"
W.items = { [2589] = { name = "Льняная ткань", class = 7, sell = 13, icon = I .. "INV_Fabric_Linen_01" }, [2835] = { name = "Грубый камень", class = 7, sell = 2, icon = I .. "INV_Stone_06" },
    [2770] = { name = "Медная руда", class = 7, sell = 5, icon = I .. "INV_Ore_Copper_01" }, [774] = { name = "Малахит", class = 7, sell = 15, icon = I .. "INV_Misc_Gem_Emerald_03" },
    [4] = { name = "Сломанный клык", quality = 0, sell = 64, icon = I .. "INV_Misc_Bone_08" }, [6] = { name = "Прочная кольчужная перчатка", quality = 1, class = 4, sell = 212, icon = I .. "INV_Gauntlets_04" } }
W.Run(1) save("farm-empty")
W.Loot(4, 14) W.Coin(1874) W.Run(300) W.Loot(2589, 23) W.Run(200) W.Loot(2770, 12) W.Loot(6, 1) W.Run(240) W.Loot(2835, 8) W.Run(6) W.Loot(774, 2) W.Run(1) save("farm-loot")
W.Run(9) save("farm-plate") PocketNeats_Farm() save("farm-page") W.Pad("PADDRIGHT") save("farm-places") W.Pad("PADDLEFT") W.Pad("PAD3") W.Run(1) save("farm-paused") W.Pad("PAD3")
V.Tab(V.SETTINGS_TAB) for _ = 1, 9 do W.Pad("PADDDOWN") end save("farm-settings") for _ = 1, 9 do W.Pad("PADDDOWN") end save("farm-settings2")
for _, e in ipairs(W.errors) do print(e:sub(1, 400)) end

-- the strip of consumables
local function give(id, name, icon, n, use) W.items[id] = { name = name, icon = I .. icon } W.uses[id] = use or name W.bags[id] = n end
PN.V.win:Hide() W.items[900] = { name = "Меч", class = 2, sub = 7 } W.weapon = 900
give(2863, "Точило", "INV_Stone_SharpeningStone_02", 8) give(2457, "Малая ловкость", "INV_Potion_91", 3) give(2454, "Сила льва", "INV_Potion_56", 4) give(118, "Лечение", "INV_Potion_49", 12)
W.Fire("BAG_UPDATE_DELAYED") W.Run(1) save("strip-need")
W.stone = GetTime() + 1700 W.Buff("Малая ловкость", 3500) W.Buff("Сила льва", 240) W.Run(1) save("strip-on")
give(1251, "Бинт", "INV_Misc_Bandage_15", 20) W.Fire("BAG_UPDATE_DELAYED") real("BagsBar", 713, 1, 311, 45, { .3, .25, .2 }) W.Run(1) save("strip-bags")
PN.V.Open(PN.V.SETTINGS_TAB) for _ = 1, 21 do W.Pad("PADDDOWN") end save("strip-settings")

-- the gathering guide
local ns, H, GP = PN.Gather, PN.Gather.Host, PN.GatherPlate
local GA = dofile("tools/preview/gathering.lua")
local icon = C_Item.GetItemIconByID
C_Item.GetItemIconByID = function(x) return GA.icons[x] and I .. GA.icons[x] or icon and icon(x) end
W.names = { [1411] = "Дуротар", [1412] = "Мулгор", [1413] = "Степи", [1420] = "Тирисфальские леса", [1421] = "Серебряный бор", [1442] = "Когтистые горы",
    [1440] = "Ясеневый лес", [1424] = "Предгорья Хилсбрада", [1441] = "Тысяча Игл", [1453] = "Штормград", [1432] = "Лок Модан", [1436] = "Западный край", [1439] = "Темные берега", [1433] = "Красногорье", [1431] = "Сумеречный лес", [1426] = "Дун Морог", [1437] = "Болотина", [1438] = "Тельдрассил", [1429] = "Элвиннский лес" }
W.stone = nil W.auras = {} for k in pairs(W.bags) do W.bags[k] = nil end W.Fire("BAG_UPDATE_DELAYED") W.Run(1)
W.skill = { [182] = 75, [186] = 60 } W.map = 1413 W.east, W.north = ns.Routes.ToWorld(1413, .5, .4) W.Fire("SKILL_LINES_CHANGED") W.Run(1)
V.Open(V.GATHER) save("gather") for _ = 1, 11 do W.Pad("PADDDOWN") end save("gather-more")
for _ = 1, 11 do W.Pad("PADDUP") end
local function to(name) for i, r in ipairs(V.list) do if r.name:find(name, 1, true) then V.sel = i V.Paint() return end end print("no row", name) end
to("Что собирать") W.Pad("PAD1") W.Pad("PADDDOWN") W.Pad("PAD1") save("gather-pick") W.Pad("PAD2")
local map, which, index = H.Shown()
local route = ns.Routes.Get(map, which, index)
W.east, W.north = ns.Routes.PointAt(route, 700) W.world, W.facing = route.continent, .4
to("Вести по кругу") W.Pad("PAD1") W.Run(1) save("gather-plate")
PocketNeats_GatherPage() save("gather-on")
W.Pad("PAD3") save("gather-gold")
V.Tab(V.SETTINGS_TAB) to("Рисовать на земле") for _ = 1, 4 do W.Pad("PADDDOWN") end save("gather-settings")
to("Подвинуть плашку сбора") W.Pad("PAD1") save("gather-move") W.Pad("PAD2")
for _, e in ipairs(W.errors) do print(e:sub(1, 400)) end

-- the drawing on the ground, with the real heights (GROUND = the folder of the ground data)
local G, print = os.getenv("GROUND"), function(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end io.stderr:write(table.concat(t, " "), "\n") end
if G then
    local inst = 1
    W.ground = function()
        for n = 1, 5 do local t = os.clock() assert(loadfile(G .. "/Gulli-GatheringGround_Kalimdor/Kalimdor_" .. n .. ".lua"))("x", {}) print("file " .. n, os.clock() - t) end
        return GulliGroundData[inst]
    end
    W.Pad("PAD2") V.win:Hide()
    collectgarbage() local before = collectgarbage("count")
    local K, at = ns.Kit, tonumber(os.getenv("AT") or 700)
    local function put(d)
        W.east, W.north = ns.Routes.PointAt(route, d % route.len)
        local e, n = ns.Routes.PointAt(route, (d + 15) % route.len)
        W.facing = math.atan2(-(e - W.east), n - W.north) % (2 * math.pi)
        W.camera.yaw = W.facing
        local z = K.Ground.LikelyZ(inst, -W.north and -W.east, W.north)
        if z then W.height = z end
    end
    route = ns.Routes.Get(H.Shown())
    W.camera.zoom, W.camera.pitch = 16, .42
    local seen
    local function live(s) for _ = 1, s * 20 do W.Run(.05) if W.way ~= seen then seen = W.way W.Fire("USER_WAYPOINT_UPDATED") end end end
    PN.db.gatherWhere = "bags" put(at) ns.GroundApply() live(3) collectgarbage()
    print("memory MB", (collectgarbage("count") - before) / 1024, "height", W.height, "why", tostring(K.GroundDots.why), "dots", #K.GroundDots.Shown())
    local worst, t0, none, steps, whys = 0, os.clock(), 0, 0, {}
    for d = at, at + 900, 1 do
        put(d) W.Run(.05) if W.way ~= seen then seen = W.way W.Fire("USER_WAYPOINT_UPDATED") end
        steps = steps + 1 if #K.GroundDots.Shown() == 0 then none = none + 1 local w = tostring(K.GroundDots.why) whys[w] = (whys[w] or 0) + 1 end
    end
    print("walked 900 yards, ms a frame", (os.clock() - t0) * 1000 / steps, "without dots", none, "of", steps)
    for w, n in pairs(whys) do print("  ", w, n) end
    save("gather-ground")
    for _, e in ipairs(W.errors) do print(e:sub(1, 400)) end
end

-- the whole kit in two rows
do local function give(id, name, icon, n) W.items[id] = { name = name, icon = I .. icon } W.uses[id] = name W.bags[id] = n end
PN.V.win:Hide() give(929, "Healing Potion", "INV_Potion_51", 6) give(4596, "Discolored Healing Potion", "INV_Potion_54", 4) give(3385, "Mana Potion", "INV_Potion_71", 7) give(250339, "Mageblood Elixir", "INV_Potion_45", 2) give(250939, "Frenzy Potion", "INV_Potion_41", 3)
give(260814, "Dynamite", "INV_Misc_Bomb_08", 5) give(5480, "Venison", "INV_Misc_Food_14", 8) W.Fire("BAG_UPDATE_DELAYED") W.Run(1) PN.R.lines = {} save("strip-kit") end
