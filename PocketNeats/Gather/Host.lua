-- The switch of the gathering guide: nothing of Gather/ draws, asks or ticks before the player turns it on for a loop or
-- for the places around, and it goes quiet by itself in a fight, in a dungeon and when they travel elsewhere.
-- Everything in Gather/ reads one word for that, ns.paused; this file is the only one that writes it.
local PN = select(2, ...).PN
local L = select(2, ...).Words
local ns = PN.Gather
local G, R = ns.Game, ns.Routes
local H = {}
ns.Host = H
local FAR = 600     -- yards off the loop in another zone: travelling, not gathering

ns.paused = true
for k, v in pairs({ mapLoop = false, near = false, swap = false, live = true, tellTrack = false, tellTrainer = false }) do
    ns.DEFAULTS[k] = v
end

-- "Grows now" (Live.lua) reads the minimap under the cursor, which the gamepad interface keeps hidden in the middle of
-- the screen; Gulli Gathering itself waits there.
ns.LIVE_PAD = true

local function places(n) return L.NEAR_N:format(n) end

---------------------------------------------------------------------------
-- On, off and quiet
function H.Rival() return PN.Loaded("Gulli-Gathering") and "Gulli Gathering" or nil end
function H.On() return ns.cdb ~= nil and ns.cdb.track ~= nil and not H.Rival() end
-- Why nothing shows although it is on; "off" when it is not
function H.Quiet()
    if not ns.entered or not H.On() then return "off" end
    if H.fight or InCombatLockdown() then return "fight" end
    if IsInInstance() then return "inside" end
    if H.away then return "away" end
end
local function away()
    local loop = ns.cdb.track == "loop" and ns.cdb.loop
    if not loop or not ns.Following() then return false end
    local map = ns.Here()
    local yards = ns.NextBearing()
    if yards and yards < 120 then loop.reached = true end
    -- on the way to a loop not reached yet it leads on, however far that is
    return loop.reached == true and map ~= loop.map and (not yards or yards > FAR)
end
-- Which finder is on: the dots on the minimap are of its kind
local FIND = {}
for kind, k in pairs(ns.KINDS) do for _, id in ipairs(k.find or {}) do FIND[id] = kind end end
local function finder()
    local kind
    for i = 1, C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetNumTrackingTypes() or 0 do
        local info = C_Minimap.GetTrackingInfo(i)
        if type(info) == "table" and G.Readable(info.spellID) and G.Readable(info.active) and info.active then
            kind = FIND[info.spellID] or kind
        end
    end
    if kind ~= ns.tracking then
        ns.tracking = kind
        ns.LiveFinder()
    end
end
local function apply()
    finder()
    ns.LiveApply()
    ns.LoopPin()
    -- the player's own waypoint comes back when the guide is off or they left; a fight only pauses it
    if ns.paused and (H.away or not H.On()) then ns.GroundDone() end
    ns.GroundApply()
    ns.CircleApply()
    ns.PinsChanged()
end
local ticker
function H.Update()
    if not ns.cdb then return end
    if ns.cdb.track == "loop" and ns.entered and not ns.Following() then ns.cdb.track = nil end
    if not ns.cdb.track and ns.Following() and not H.fight then ns.StopLoop() end
    local gone = H.away
    H.away = H.On() and ns.entered and away() or false
    local quiet = H.Quiet()
    local paused = quiet ~= nil
    if paused ~= ns.paused then
        ns.paused = paused
        if not paused then
            ns.StartPins()
            ns.HookWorldMap()
        end
        apply()
    elseif paused and H.away and not gone then ns.GroundDone() end
    if quiet == "off" then
        if ticker then ticker:Cancel() ticker = nil end
    elseif not ticker then
        ticker = C_Timer.NewTicker(2, function() PN.Safe(H.Update) end)
    end
    ns.RefreshPanel()
end
function ns.RefreshPanel() if H.Draw then H.Draw() end end

-- What the player left out of a loop, kept for the next time
function H.Without(map, which, index)
    local all = ns.cdb.without
    local key = map .. ":" .. which .. ":" .. index
    if type(all[key]) ~= "table" then all[key] = {} end
    return all[key]
end
-- Every start: false and why when it can't
local function ready()
    if not ns.entered then return false end
    if H.Rival() then return false, L.RIVAL .. H.Rival() end
    if H.fight or InCombatLockdown() then return false, L.AFTER_FIGHT end
    return true
end
function H.Follow(map, which, index)
    local ok, why = ready()
    if not ok then return false, why end
    local off = PN.Copy(H.Without(map, which, index))
    if ns.Following() then ns.StopLoop() end
    ns.paused = false
    ns.cdb.track = "loop"
    H.away = false
    if not ns.StartLoop(map, which, index, off) then
        ns.cdb.track, ns.paused = nil, true
        H.Update()
        return false, L.LOOP_OFF
    end
    ns.cdb.last = { map = map, which = which, loop = index }
    ns.paused = true    -- so H.Update starts the marks as well
    H.Update()
    return true
end
function H.Around()
    local ok, why = ready()
    if not ok then return false, why end
    if ns.Following() then ns.StopLoop() end
    ns.cdb.track = "near"
    H.Update()
    return true
end
function H.Off()
    if not ns.cdb then return end
    ns.cdb.track = nil     -- in a fight the loop itself ends after it
    H.Update()
end
-- One key: off when on, else the loop followed last in this zone, else its best one, else the places around
function H.Toggle()
    if not ns.cdb then return end
    if H.On() then H.Off() return PN.Say(L.GATHER_OFF) end
    local map = ns.Here()
    local last, ok, why = ns.cdb.last, nil, nil
    if last and last.map == map and R.Get(last.map, last.which, last.loop) then
        ok, why = H.Follow(last.map, last.which, last.loop)
    end
    if not ok and not why then
        local best = map and R.Zone(map) and ns.BestLoop(map)
        if best then ok, why = H.Follow(best.map, best.which, best.loop) else ok, why = H.Around() end
    end
    if why then return PN.Say(why .. ".") end
    if ok then PN.Say(ns.cdb.track == "loop" and L.LEADING:format(ns.MapName(ns.cdb.loop.map)) or L.SHOWING) end
end

---------------------------------------------------------------------------
-- What to gather: herbs, ore or both, as far as the character gathers them
function H.Kinds()
    local herb, ore = ns.KindThere("herb"), ns.KindThere("ore")
    return herb and ore and { "ore", "both", "herb" } or { herb and "herb" or "ore" }
end
H.KIND = { ore = L.KIND_ORE, both = L.KIND_BOTH, herb = L.KIND_HERB }
function H.Kind()
    local herb, ore = ns.KindOn("herb"), ns.KindOn("ore")
    return herb and ore and "both" or herb and "herb" or "ore"
end
function H.SetKind(kind)
    ns.db.herb, ns.db.ore = kind ~= "ore", kind ~= "herb"
    H.Stale()
    ns.Changed(true)
end
function H.StepKind(dir)
    local kinds, now = H.Kinds(), H.Kind()
    for i, k in ipairs(kinds) do
        if k == now then
            if kinds[i + dir] then H.SetKind(kinds[i + dir]) end
            return
        end
    end
end
function H.ByGold() return ns.db.mode == "gold" end
function H.StepMode()
    ns.db.mode = H.ByGold() and "skill" or "gold"
    H.Stale()
end

---------------------------------------------------------------------------
-- The page "Сбор", as plain rows: { name, sub, right, icon, press = fn, look = fn } or { head }
local zones
function H.Stale() zones = nil end
local function value(v, mode)
    if mode == "gold" then return PN.Coins(v), L.IN_HOUR end
    if mode == "any" then return places(math.floor(v + .5)), L.IN_TEN end
    return "+" .. math.floor(v + .5), L.TO_SKILL
end
local function names(list, max)
    local out, had = {}, {}
    for _, node in ipairs(list) do
        local name = ns.NodeName(node)
        if #out < max and not had[name] then had[name] = true out[#out + 1] = name end
    end
    return table.concat(out, ", ")
end
local function about(map, which, index)
    local loop = R.Zone(map)[which][index]
    return places(loop[3]) .. ", " .. L.LAP_ROW:format(ns.LapMinutes(loop[2]))
end
local function byWorth(map, which, index, off)
    local out = {}
    for _, n in ipairs(ns.LoopNodes(map, which, index, ns.Mode())) do
        if not (off and off[n.node]) then out[#out + 1] = n.node end
    end
    return out
end
-- The loop the page is about: the one followed, else the best of this zone
function H.Shown()
    if ns.Following() then
        local l = ns.cdb.loop
        return l.map, l.which, l.loop, l.off
    end
    local map = ns.Here()
    local best = map and R.Zone(map) and ns.BestLoop(map)
    if best then return best.map, best.which, best.loop, H.Without(best.map, best.which, best.loop) end
end
local MAP, FOOT = "Interface\\Icons\\INV_Misc_Map_01", "Interface\\Icons\\Ability_Tracking"
function H.Preview(map, which, index)
    ns.PickLoop(map, which, index, H.Without(map, which, index))
    ns.preview = true
    ns.HookWorldMap()
    if not ns.OpenMap(map) then ns.preview = nil end
end
local function tell(ok, why) if not ok and why then PN.Say(why .. ".") end return ok end

local function nearRow(rows)
    local on = ns.cdb.track == "near"
    rows[#rows + 1] = { icon = MAP, name = on and L.STOP_NEAR or L.SHOW_NEAR,
        sub = on and L.RUNNING or L.NEAR_ONLY, me = on, a = on and L.FINISH or L.SHOW,
        press = function() if on then H.Off() else return tell(H.Around()) end end, close = not on }
end
function H.Rows()
    local rows, mode = {}, ns.Mode()
    if H.Rival() then return rows, L.RIVAL .. H.Rival() .. "." end
    local map, which, index, off = H.Shown()
    if H.pick then
        if not map then H.pick = nil else return H.PickRows(map, which, index, off) end
    end
    local following = ns.Following()
    local here = ns.Here()
    rows[1] = { head = true, name = following and L.ROUTE .. ns.MapName(map) or L.HERE .. (here and ns.MapName(here) or "?") }
    if map then
        local good = byWorth(map, which, index, off)
        local loop = R.Zone(map)[which][index]
        local what, per = value(ns.LoopBrings(map, loop, mode, off), mode)
        local look = function() H.Preview(map, which, index) end
        if following then
            local done, all = ns.LoopProgress()
            rows[#rows + 1] = { icon = FOOT, name = L.FINISH, sub = L.PASSED:format(done, all) .. ", "
                .. L.LAP:format(ns.LapMinutes(loop[2])), right = what .. " " .. per, me = true, a = L.FINISH, press = H.Off, look = look }
            local nxt = ns.Loop().next
            if nxt then
                rows[#rows + 1] = { icon = ns.NodeIcon(nxt.place.node), name = L.SKIP_THIS, a = L.SKIP, look = look,
                    sub = L.NEXT_IS .. ns.NodeName(nxt.place.node), press = function() ns.SkipStop(nxt) end }
            end
            rows[#rows + 1] = { icon = FOOT, name = L.TURN, sub = L.TURN_D, a = L.TURN_DO,
                press = ns.TurnLoop, look = look }
        elseif #good > 0 then
            rows[#rows + 1] = { icon = ns.NodeIcon(good[1]), name = L.LEAD, sub = about(map, which, index) .. ": " .. names(good, 2),
                right = what .. " " .. per, a = L.LEAD_ME, close = true, look = look,
                press = function() return tell(H.Follow(map, which, index)) end }
        end
        nearRow(rows)
        local all, on, left = 0, 0, {}
        for _, n in ipairs(ns.LoopNodes(map, which, index, mode)) do
            all = all + 1
            if off[n.node] then left[#left + 1] = n.node else on = on + 1 end
        end
        rows[#rows + 1] = { icon = "Interface\\Icons\\INV_Misc_Note_01", name = L.PICK_TITLE, right = ">", a = L.PICK,
            sub = L.PICKED_N:format(on, all) .. (#left > 0 and L.WITHOUT .. names(left, 3) or ""),
            press = function() H.pick = true end, into = true, look = look }
    else
        nearRow(rows)
    end
    if not zones or zones.mode ~= mode then zones = { mode = mode, list = ns.ZoneRows(mode) } end
    local first = true
    for _, z in ipairs(zones.list) do
        if z.map ~= map and not z.far then
            if first then rows[#rows + 1], first = { head = true, name = L.ELSEWHERE }, false end
            local what, per = value(z.value, mode)
            rows[#rows + 1] = { icon = z.nodes[1] and ns.NodeIcon(z.nodes[1]) or MAP, name = z.name .. (z.lo and (" " .. z.lo .. "-" .. z.hi) or ""),
                sub = about(z.map, z.which, z.loop) .. ": " .. names(z.nodes, 2), right = what .. " " .. per, a = L.LEAD_ME, close = true,
                press = function() return tell(H.Follow(z.map, z.which, z.loop)) end,
                look = function() H.Preview(z.map, z.which, z.loop) end }
        end
    end
    return rows
end
local NOTE = { always = "BAND_ALWAYS", often = "BAND_OFTEN", rare = "BAND_RARE", none = "BAND_NEVER" }
function H.PickRows(map, which, index, off)
    local rows, keep = {}, H.Without(map, which, index)
    for _, n in ipairs(ns.LoopNodes(map, which, index, ns.Mode())) do
        local node, on = n.node, not off[n.node]
        local note = NOTE[n.band] and ns.Text(NOTE[n.band])
        rows[#rows + 1] = { icon = ns.NodeIcon(node), name = ns.NodeName(node), right = on and L.GATHERING or L.PASS_BY, dim = not on,
            sub = places(n.places) .. (note and ", " .. note or ""), a = on and L.DONT or L.DO,
            press = function()
                if on then   -- the last one stays: a loop of nothing leads nowhere
                    local left = 0
                    for _, o in ipairs(ns.LoopNodes(map, which, index, ns.Mode())) do if not off[o.node] then left = left + 1 end end
                    if left < 2 then return end
                end
                keep[node] = on or nil
                if ns.Following() then ns.LoopNode(node, not on) end
            end }
    end
    return rows
end
-- The three texts over the list
function H.Head()
    local kinds, now, at = H.Kinds(), H.Kind(), 1
    for i, k in ipairs(kinds) do if k == now then at = i end end
    return H.KIND[now], kinds[at - 1] and H.KIND[kinds[at - 1]], kinds[at + 1] and H.KIND[kinds[at + 1]]
end

---------------------------------------------------------------------------
-- What the plate says: icon, name, line, yards, turn, done of all
function H.View()
    if ns.paused or not H.On() then return nil end
    if ns.cdb.track == "loop" then
        local run = ns.Loop()
        local nxt = run and run.next
        if not nxt then return { icon = FOOT, name = L.LOOP_DONE, line = L.NOT_GROWN, done = 1, all = 1 } end
        local yards, turn = ns.NextBearing()
        local done, all = ns.LoopProgress()
        local skill = ns.Band(nxt.place.node) == "high" and L.LOW_SKILL or nil
        return { icon = ns.NodeIcon(nxt.place.node), name = ns.NodeName(nxt.place.node), yards = yards, turn = turn, done = done, all = all,
            line = skill or L.PLACE_N:format(math.min(all, done + 1), all) }
    end
    ns.Kit.ReadNear(GetTime())
    local n = ns.Kit.nearCount or 0
    if n == 0 then return { icon = MAP, name = L.NOTHING_NEAR, line = L.SEARCHING } end
    local _, east, north = ns.Here()
    local best
    for i = 1, n do
        local q = ns.Kit.near[i]
        if not best or q.d < best.d then best = q end
    end
    local turn
    local facing = GetPlayerFacing and GetPlayerFacing()
    if east and facing and G.Readable(facing) then turn = math.atan2(-(best.east - east), best.north - north) - facing end
    return { icon = ns.NodeIcon(best.node), name = ns.NodeName(best.node), yards = best.d, turn = turn, line = L.NEARBY:format(n) }
end

---------------------------------------------------------------------------
-- Settings that are several of Gathering's at once
local GROUND = { "groundLoop", "groundRings", "groundPath" }
function H.Ground() return ns.db.groundLoop end
function H.SetGround(on)
    for _, k in ipairs(GROUND) do ns.db[k] = on end
    ns.SetPref("groundPrice", on and ns.db.price or false)
end
function H.GroundText()
    local s = ns.GroundState()
    if s == "none" or s == "off" then return L.NO_DATA end
    return ns.db.groundLoop and L.ON or L.OFF
end
function H.SetLive(on)
    ns.liveBroken = nil
    ns.SetPref("live", on)
end
-- What the scanner does now, or nil while the guide is off
function H.LiveText()
    if ns.paused or not ns.db.live then return nil end
    return ns.Text("LIVE_" .. (ns.LiveWaits() or "ON"))
end
function H.SetPrice(on)
    ns.db.price = on
    ns.SetPref("groundPrice", on and ns.db.groundLoop)
end

---------------------------------------------------------------------------
PN.On("ADDON_LOADED", function(name)
    if name ~= "PocketNeats" or ns.db then return end
    if type(PocketNeatsCharDB) ~= "table" then PocketNeatsCharDB = {} end
    for _, saved in ipairs({ PocketNeatsDB, PocketNeatsCharDB }) do
        if type(saved.gather) ~= "table" then saved.gather = {} end
    end
    local db, cdb, S = PocketNeatsDB.gather, PocketNeatsCharDB.gather, ns.Skin
    S.SavedTables(db, "taken", "found")
    S.SavedTables(cdb, "loop", "trainer", "ground", "without", "last", "trackingOff")
    -- up to 1.12 the scanner was not here and its switch was saved as off: nobody chose that
    if not db.liveHere then db.live, db.liveHere = nil, true end
    ns.DEFAULTS.price = true
    S.FillDefaults(db, ns.DEFAULTS)
    ns.db, ns.cdb = db, cdb
    ns.Mend()
    cdb.without = cdb.without or {}
    if cdb.track ~= "loop" and cdb.track ~= "near" then cdb.track = nil end
    if cdb.track == "loop" and not cdb.loop then cdb.track = nil elseif cdb.track ~= "loop" then cdb.loop = nil end
    local l = cdb.last
    if l and not (type(l.map) == "number" and type(l.which) == "string" and type(l.loop) == "number") then cdb.last = nil end
end)
-- A change that comes in a burst is looked at once
local waiting = {}
local function soon(key, sec, fn)
    if waiting[key] then return end
    waiting[key] = true
    C_Timer.After(sec, function() waiting[key] = nil PN.Safe(fn) end)
end
local function skills()
    H.Stale()
    ns.ForgetSkills()
    if H.On() then ns.Changed(true) ns.GroundApply() ns.CircleApply() end
end
PN.On("PLAYER_ENTERING_WORLD", function()
    if not ns.db then return end
    H.fight = InCombatLockdown() and true or false
    ns.LiveEvent("PLAYER_ENTERING_WORLD")
    ns.ForgetSkills()
    if H.On() then ns.GroundEnter() end
    soon("enter", 2, function()
        ns.entered = true
        ns.NoteRide()
        if ns.cdb.track == "loop" and not H.Rival() then ns.ResumeLoop() end
        H.Update()
    end)
end)
PN.On("PLAYER_LOGOUT", function() if ns.db then ns.LiveEvent("PLAYER_LOGOUT") ns.GroundLeave() end end)
PN.On("MINIMAP_UPDATE_TRACKING", function() if ns.db and not ns.paused then finder() end end)
PN.On("LOOT_READY", function() if ns.db then ns.OnLoot() end end)
PN.On("LOOT_CLOSED", function() ns.lastLoot = nil end)
PN.On("TRAIT_CONFIG_UPDATED", function() if ns.db then H.Stale() ns.GoldChanged() if H.On() then ns.Changed() end end end)
for _, e in ipairs({ "SKILL_LINES_CHANGED", "PLAYER_LEVEL_UP", "LEARNED_SPELL_IN_SKILL_LINE" }) do
    PN.On(e, function() if ns.db then soon("skills", .5, skills) end end)
end
PN.On("ZONE_CHANGED_NEW_AREA", function() if ns.entered then if H.On() then ns.Changed() end H.Update() end end)
PN.On("PLAYER_MOUNT_DISPLAY_CHANGED", function() if ns.entered then soon("ride", 1, ns.NoteRide) end end)
PN.On("PLAYER_REGEN_DISABLED", function()
    ns.LiveEvent("PLAYER_REGEN_DISABLED")
    H.fight = true
    H.Update()
end)
PN.On("PLAYER_REGEN_ENABLED", function() H.fight = false H.Update() end)
for _, e in ipairs({ "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do
    PN.On(e, function() if ns.db and ns.entered and not ns.paused then ns.LoopPin() end end)
end

function PocketNeats_Gather() H.Toggle() end
