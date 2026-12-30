-- The gathering guide: off costs and shows nothing, on it leads, and it goes quiet and comes back by itself.
local W, PN, ok, eq, clean, go = ...
local ns, H, GP, V = PN.Gather, PN.Gather.Host, PN.GatherPlate, PN.V
local function plate() return GP.f ~= nil and GP.f.shown end
local function row(name) for i, r in ipairs(V.list) do if r.name:find(name, 1, true) then return r, i end end end
local function dots() return #ns.Kit.GroundDots.Shown() end
-- stand on a loop: `along` yards from its start, looking along it
local function stand(route, along)
    W.east, W.north = ns.Routes.PointAt(route, along)
    local e, n = ns.Routes.PointAt(route, (along + 12) % route.len)
    W.facing = math.atan2(-(e - W.east), n - W.north) % (2 * math.pi)
    W.camera.yaw, W.world = W.facing, route.continent
end

-- off
eq(ns.entered, true, "in the world") eq(H.On(), false, "off at first") eq(ns.paused, true, "quiet") ok(not plate(), "no plate")
eq(W.way, nil, "no waypoint") eq(#W.loaded, 0, "no ground loaded")
local before = #W.timers
W.Fire("ZONE_CHANGED_NEW_AREA") W.Fire("SKILL_LINES_CHANGED") W.Run(5) eq(#W.timers, before, "nothing ticks while it is off") clean()

-- the page without a profession and with both
W.skill = { [182] = 75, [186] = 60, [762] = nil } W.Fire("SKILL_LINES_CHANGED") W.Run(1)
W.map = 1413 W.east, W.north = ns.Routes.ToWorld(1413, .5, .4)
V.Open(V.GATHER) clean()
eq(#H.Kinds(), 3, "herbs, ore, both") ok(V.list[1].head and V.list[1].name:find("Здесь"), "this place first")
local lead = row("Вести по кругу") ok(lead and lead.press and lead.a == "Вести меня", "the loop of this zone") ok(row("Показать места вокруг меня"), "or only around")
eq(H.Kind(), "both", "both") W.Pad("PADDLEFT") eq(H.Kind(), "ore", "ore") W.Pad("PADDLEFT") eq(H.Kind(), "ore", "the first stays") W.Pad("PADDRIGHT") W.Pad("PADDRIGHT") eq(H.Kind(), "herb", "herbs")
W.Pad("PADDLEFT") eq(H.Kind(), "both", "both again")
W.Pad("PAD3") eq(H.ByGold(), true, "by gold") eq(#V.list > 2, true, "never empty") W.Pad("PAD3") eq(H.ByGold(), false, "by skill") clean()

-- what to gather on it
go("Что собирать на круге") W.Pad("PAD1") eq(H.pick, true, "the list of what grows") local first = V.list[1].name ok(V.list[1].right == "собираю", "all on")
W.Pad("PAD1") eq(V.list[1].right, "мимо", "left out") W.Pad("PAD1") eq(V.list[1].right, "собираю", "and back") W.Pad("PAD1") W.Pad("PAD2") eq(H.pick, nil, "B: back to the page")
ok(V.win.shown, "still open") ok(row("Что собирать на круге").sub:find("без: " .. first, 1, true), "named in words")
for _ = 1, 40 do local r = H.PickRows(H.Shown())[2] if r and r.right == "собираю" then r.press() end end
local on = 0 for _, r in ipairs(H.PickRows(H.Shown())) do if r.right == "собираю" then on = on + 1 end end ok(on >= 1, "the last one cannot be left out")
ns.cdb.without = {} V.Paint()

-- lead me
local map, which, index = H.Shown()
local route = ns.Routes.Get(map, which, index)
stand(route, 40)
W.way, W.onWaypoint = { map = 1413, x = .11, y = .12 }, true     -- the player's own waypoint
go("Вести по кругу") W.Pad("PAD1") eq(V.win.shown, false, "the window steps aside")
eq(ns.cdb.track, "loop", "on") eq(ns.paused, false, "shows") ok(plate(), "the plate") ok(W.way and W.way.x ~= .11, "leads to the next stop")
W.Run(3) clean() ok(GP.f.name.text ~= "" and GP.f.far.text:find("м$"), "name and yards") ok(GP.f.line.text:find("^место %d+ из %d+$"), "which place: " .. tostring(GP.f.line.text))
-- walking: the next place becomes another one
local old = ns.Loop().next
for d = 40, route.len / 3, 6 do stand(route, d) W.Run(.3) end clean()
ok(ns.LoopProgress() > 0, "walked past places") ok(ns.Loop().next ~= old, "the next one")
-- a fight, a dungeon, a flight elsewhere
W.Fire("PLAYER_REGEN_DISABLED") W.combat = true ok(not plate(), "hidden in a fight") eq(ns.paused, true, "quiet") W.Run(3) eq(ns.cdb.track, "loop", "but remembered")
PocketNeats_GatherPage() clean() V.win:Hide() W.combat = false W.Fire("PLAYER_REGEN_ENABLED") W.Run(3) ok(plate(), "back after it") clean()
W.inst = "Пещеры" W.Fire("PLAYER_ENTERING_WORLD", false, false) W.Run(3) ok(not plate(), "hidden in a dungeon") W.inst = nil W.Fire("PLAYER_ENTERING_WORLD", false, false) W.Run(3) ok(plate(), "back outside") clean()
local e0, n0 = W.east, W.north
W.map, W.east = 1411, W.east + 9000 W.Fire("ZONE_CHANGED_NEW_AREA") W.Run(3) ok(not plate(), "gone elsewhere: quiet") eq(ns.cdb.track, "loop", "still remembered")
ok(W.way and W.way.x == .11, "the player's own waypoint is back")
W.map, W.east = map, e0 W.Fire("ZONE_CHANGED_NEW_AREA") W.Run(3) ok(plate(), "back in the zone") clean()
-- the world map: the loop and the places are drawn on it, and a herb left out goes from it
do
    local big = CreateFrame("Frame") big.shown = false
    big.ScrollContainer = { Child = CreateFrame("Frame") } big.ScrollContainer.Child.w, big.ScrollContainer.Child.h = 1000, 667
    big.GetMapID = function() return map end
    WorldMapFrame = big
    ns.HookWorldMap() big:Show() ns.PaintMap() clean()
    local function shows(node)
        local n = 0 for _, m in ipairs(ns.WorldMarks().at or {}) do if m[3].node == node then n = n + 1 end end return n
    end
    local marks = ns.MapMarks()
    ok(marks.lines > 0 and marks.stops > 0 and marks.dots > 0, "the map is drawn: " .. marks.lines .. " " .. marks.stops .. " " .. marks.dots)
    local node for _, m in ipairs(ns.WorldMarks().at or {}) do if ns.cdb.loop.off[m[3].node] == nil and ns.Loop().route.nodes[m[3].node] then node = m[3].node break end end
    ok(node and shows(node) > 0, "a herb of the loop")
    ns.LoopNode(node, false) ns.PaintMap() eq(shows(node), 0, "left out: gone from the map")
    ns.LoopNode(node, true) ns.PaintMap() ok(shows(node) > 0, "and back") clean()
    big:Hide() WorldMapFrame = nil
end
-- the page meanwhile
PocketNeats_GatherPage() ok(row("Закончить"), "stop") ok(row("Пропустить это место"), "skip") ok(row("Идти в другую сторону"), "turn")
local dir = ns.cdb.loop.dir go("Идти в другую сторону") W.Pad("PAD1") eq(ns.cdb.loop.dir, -dir, "turned") local nxt = ns.Loop().next go("Пропустить это место") W.Pad("PAD1") ok(ns.Loop().next ~= nxt, "skipped") clean()
go("Закончить") W.Pad("PAD1") eq(ns.cdb.track, nil, "off") ok(not plate(), "the plate goes") ok(W.way and W.way.x == .11, "his waypoint is his again") W.Run(5) eq(ns.Following(), false, "no loop") clean() V.win:Hide()

-- the key: the same loop, then off; off in a fight ends after it
PocketNeats_Gather() eq(ns.cdb.track, "loop", "one key: on") eq(ns.cdb.loop.map, map, "the last loop") PocketNeats_Gather() eq(ns.cdb.track, nil, "and off")
W.Fire("PLAYER_REGEN_DISABLED") W.combat = true PocketNeats_Gather() eq(ns.cdb.track, nil, "never starts in a fight") W.combat = false W.Fire("PLAYER_REGEN_ENABLED")
PocketNeats_Gather() W.Fire("PLAYER_REGEN_DISABLED") W.combat = true PocketNeats_Gather() W.combat = false W.Fire("PLAYER_REGEN_ENABLED") W.Run(3) eq(ns.Following(), false, "switched off in a fight") ok(not plate(), "gone") ok(W.way and W.way.x == .11, "waypoint back") clean()

-- only what is around
H.Around() W.Run(3) eq(ns.cdb.track, "near", "around") ok(plate(), "plate") ok(W.way and W.way.x == .11, "no waypoint is taken") ok(GP.f.line.text:find("рядом") or GP.f.line.text:find("ищу"), "says so: " .. GP.f.line.text) H.Off() clean()

-- the ground: loaded only when it draws, dots on the loop, light mode without
stand(route, 40)
W.ground = function() return W.Flat(-W.east, W.north, W.height, 20) end
eq(ns.GroundState(), "there", "installed") eq(#W.loaded, 0, "still not loaded")
H.Follow(map, which, index) W.camera.yaw = W.facing
local seen for _ = 1, 60 do W.Run(.05) if W.way ~= seen then seen = W.way W.Fire("USER_WAYPOINT_UPDATED") end end clean()
eq(#W.loaded, 1, "one continent") eq(W.loaded[1], "PocketNeats_Ground_Kalimdor", "the right one") eq(ns.Kit.GroundDots.why, nil, "it draws") ok(dots() > 5, "dots: " .. dots())
local spots, bad = {}, 0
for d = -80, 80, .2 do local e, n = ns.Routes.PointAt(route, (40 + d) % route.len) local x, y = W.Project(e, n, W.height) if x then spots[#spots + 1] = { x, y } end end
for _, t in ipairs(ns.Kit.GroundDots.Shown()) do
    local x, y, best = t.point and t.point[4], t.point and t.point[5], 1e9
    if x and x > 0 and x < 1024 and y > 0 and y < 768 then for _, p in ipairs(spots) do best = math.min(best, math.sqrt((p[1] - x) ^ 2 + (p[2] - y) ^ 2)) end if best > 8 then bad = bad + 1 end end
end
ok(bad <= dots() / 2, "dots lie on the loop, off it: " .. bad .. " of " .. dots())
W.Fire("PLAYER_REGEN_DISABLED") W.combat = true W.Run(.3) eq(dots(), 0, "nothing on the ground in a fight") W.combat = false W.Fire("PLAYER_REGEN_ENABLED") W.Run(2) ok(dots() > 5, "back") clean()
V.Open(V.SETTINGS_TAB) go("Рисовать на земле") W.Pad("PAD1") eq(H.Ground(), false, "without the ground") W.Run(1) eq(dots(), 0, "no dots") ok(plate(), "the plate leads on") W.Pad("PAD1") W.Run(2) ok(dots() > 5, "and again")
-- the plate's settings
go("Размер плашки сбора") W.Pad("PADDRIGHT") ok(PN.db.gatherSize > 100, "bigger") PN.db.gatherSize = 100
go("Подвинуть плашку сбора") W.Pad("PAD1") ok(GP.moving, "moves") W.Pad("PADDLEFT") W.Pad("PAD1") eq(PN.db.gatherWhere, "own", "own place") ok(not GP.moving, "done")
go("Место плашки сбора") W.Pad("PAD1") eq(PN.db.gatherWhere, "bags", "back over the farm plate") go("Плашка сбора") W.Pad("PAD1") ok(not plate(), "off by itself") W.Pad("PAD1") ok(plate(), "on") clean() W.Pad("PAD2")

-- a reload keeps it, another gathering addon wins, off leaves nothing
W.Fire("PLAYER_LOGOUT") W.Fire("PLAYER_ENTERING_WORLD", false, true) W.Run(3) ok(ns.Following() and plate(), "goes on after a loading screen") clean()
W.addons["Gulli-Gathering"] = true H.Update() ok(not plate() and ns.paused, "steps back for Gulli Gathering") V.Open(V.GATHER) eq(#V.list, 0, "says why") ok(V.empty:find("Gulli Gathering"), "by name") W.Pad("PAD2") W.addons["Gulli-Gathering"] = nil
H.Off() W.Run(3) eq(dots(), 0, "nothing drawn") ok(not plate(), "no plate") clean()
-- what grows now: on from the start, reads the minimap under the pad's hidden cursor, rests in a fight, off by its row
do
    local M, db, dots = ns.LiveMap, ns.db, {}
    eq(db.live, true, "on at first") eq(ns.DEFAULTS.live, true, "by default")
    local cursor, size, drawn = { 512, 300 }, 140, nil
    C_TooltipInfo = { GetMinimapMouseover = function()
        W.reads = (W.reads or 0) + 1
        if not drawn then return nil end
        local yards = 233 / (drawn[3] / 2)
        for _, p in ipairs(dots) do
            local x, y = drawn[1] + (p.east - W.east) / yards, drawn[2] + (p.north - W.north) / yards
            if math.abs(x - cursor[1]) <= 8 and math.abs(y - cursor[2]) <= 8 then return { type = 9, lines = { { leftText = W.Hide("x") } } } end
        end
    end }
    InputUtil = { IsGamepadUIEnabled = function() return true end }
    GetCursorPosition, IsMouselooking, IsMouseButtonDown, SpellIsTargeting = function() return cursor[1], cursor[2] end,
        function() return true end, function() return false end, function() return false end
    local reach = true
    GetMouseFoci = function() return { reach and M.IsAway() and Minimap or WorldFrame } end
    UnitOnTaxi = UnitOnTaxi or function() return false end
    if not GameTooltip then GameTooltip = CreateFrame("Frame") end
    GameTooltip.shown = false
    local home = { "TOPRIGHT", UIParent, "TOPRIGHT", -20, -20 }
    local at = home
    for k, fn in pairs({ UpdateBlips = function() end, GetZoom = function() return 0 end, SetZoom = function() end,
        GetSize = function(s) return s.w, s.h end, GetNumPoints = function() return 1 end,
        GetPoint = function() return unpack(at) end, SetPoint = function(_, ...) at = { ... } end, ClearAllPoints = function() end,
        GetCenter = function(s) if at[1] == "CENTER" then return at[4], at[5] end return 934, 678 end,
        GetNumChildren = function() return 0 end, GetChildren = function() end, GetRegions = function() end,
        GetFrameStrata = function() return "LOW" end, IsClampedToScreen = function() return true end,
        IsMouseClickEnabled = function() return true end, IsMouseMotionEnabled = function() return true end,
        IsMouseWheelEnabled = function() return true end, IsProtected = function() return false end,
        IsMouseOver = function() return false end }) do rawset(Minimap, k, fn) end
    rawset(UIParent, "GetChildren", function() end)
    local kind
    C_Minimap.GetNumTrackingTypes = function() return 1 end
    C_Minimap.GetTrackingInfo = function() return { type = "spell", name = "x", active = kind ~= nil, spellID = ns.KINDS[kind or "herb"].find[1] } end
    local function run(sec) for _ = 1, sec / .05 do
        W.Run(.05)
        drawn = at[1] == "CENTER" and at[4] > -5000 and { at[4], at[5], size } or nil
        size = Minimap.w
    end end
    stand(route, 40) H.Follow(map, which, index) run(8) clean()
    ok(H.LiveText():find("Ждёт"), "waits for a finder: " .. tostring(H.LiveText())) eq(W.reads, nil, "no reading")
    -- something stands at a known place with nothing else near it
    local here = ns.Routes.Places(map)
    for _, p in ipairs(here) do
        local d, only = math.sqrt((p.east - W.east) ^ 2 + (p.north - W.north) ^ 2), true
        if d > 20 and d < 90 and ns.Shows(p.node) then
            for _, q in ipairs(here) do if q ~= p and (q.east - p.east) ^ 2 + (q.north - p.north) ^ 2 < 900 then only = false end end
            if only then dots[1] = p kind = ns.NODES[p.node][2] break end
        end
    end
    ok(dots[1], "a place of its own") W.Fire("MINIMAP_UPDATE_TRACKING") run(12) clean()
    eq(ns.tracking, kind, "the finder is known") eq(ns.LiveWaits(), nil, "looks") ok(W.reads > 0, "reads") ok(ns.Grows(dots[1]), "it stands") eq(#ns.Standing(), 1, "nothing else")
    -- a fight: the map is at home before it and no reading in it
    W.Fire("PLAYER_REGEN_DISABLED") W.combat = true local n = W.reads ok(not M.IsAway() and at[1] == "TOPRIGHT", "at home") run(3) eq(W.reads, n, "none in a fight")
    W.combat = false W.Fire("PLAYER_REGEN_ENABLED") run(8) ok(W.reads > n, "goes on") clean()
    -- the row switches it, and a cursor that reaches nothing ends it
    V.Open(V.SETTINGS_TAB) go("Что растёт сейчас") W.Pad("PAD1") eq(db.live, false, "off") run(2) n = W.reads run(6) eq(W.reads, n, "quiet") eq(at[1], "TOPRIGHT", "at home")
    reach = false W.Pad("PAD1") eq(db.live, true, "on again") V.win:Hide() run(30) eq(ns.LiveWaits(), "BROKEN", "gives up") eq(at[1], "TOPRIGHT", "at home") clean()
    H.Off() run(1) C_TooltipInfo, InputUtil = nil, nil
end
W.map, W.east, W.north, W.way = 1413, nil, nil, nil

-- the ground data: our own folder wins, else the public package, else none
local chunk = loadfile("PocketNeats/Gather/Ground.lua")
local function fresh(folder) W.groundFolder = folder local n = { PN = { Gather = { Kit = {} } } } chunk("PocketNeats", n) return n.PN.Gather.Kit.Ground end
eq(fresh("PocketNeats_Ground").State(1), "there", "our own folder") eq(fresh("Gulli-GatheringGround").State(1), "there", "Gulli Gathering Ground") eq(fresh("Other").State(1), "none", "nothing installed")
W.groundFolder, W.ground = "PocketNeats_Ground", nil clean()
