-- The fake game's maps, skills, tracking, ground data and camera for the gathering guide (W is the client of wow.lua).
local W = ...
local function noop() end
W.map, W.world, W.facing, W.height = 1413, 1, 0, 10
W.skill, W.pins, W.cleared, W.quest, W.maps = {}, {}, 0, 0, {}
W.camera = { yaw = 0, pitch = .35, zoom = 12 }
W.names = {}
C_SkillInfo = { GetSkillLineInfoByID = function(l) local s = W.skill[l] return s and { rank = s, maxRank = 300, modifier = 0, name = "S" .. l } or nil end }
C_Item = C_Item or {}
C_Item.GetItemNameByID = C_Item.GetItemNameByID or function(id) return "Item" .. id end
C_Item.GetItemIconByID = C_Item.GetItemIconByID or function(id) return W.icon and W.icon(id) or "icon" .. id end
C_Item.RequestLoadItemDataByID = C_Item.RequestLoadItemDataByID or noop
C_Map = {
    GetBestMapForUnit = function() return W.map end,
    GetMapInfo = function(id)
        if id == 1414 or id == 1415 then return { mapType = 2, name = "Continent", mapID = id, parentMapID = 947 } end
        return { mapType = 3, name = W.names[id] or "Zone" .. id, mapID = id, parentMapID = 1414 }
    end,
    GetMapLevels = function() return 0, 0 end, GetWorldPosFromMapPos = noop, GetPlayerMapPosition = noop,
    GetAreaInfo = function(id) return "Area" .. id end,
    SetUserWaypoint = function(p) W.pins[#W.pins + 1] = p W.way = p end,
    GetUserWaypoint = function() return W.way and { uiMapID = W.way.map, position = { x = W.way.x, y = W.way.y } } end,
    ClearUserWaypoint = function() W.cleared = W.cleared + 1 W.way = nil end,
    CanSetUserWaypointOnMap = function() return true end, OpenWorldMap = function(id) W.maps[#W.maps + 1] = id end,
}
UiMapPoint = { CreateFromCoordinates = function(id, x, y) return { map = id, x = x, y = y } end }
C_SuperTrack = {
    SetSuperTrackedUserWaypoint = function(on) W.onWaypoint = on and true or false if on then W.flight = nil end end,
    IsSuperTrackingUserWaypoint = function() return W.onWaypoint and W.way ~= nil and W.quest == 0 end,
    GetSuperTrackedQuestID = function() return W.quest end, SetSuperTrackedQuestID = function(id) W.quest = id end,
    GetSuperTrackedMapPin = function() if W.flight then return 2, W.flight end end,
    SetSuperTrackedMapPin = function(_, id) W.flight, W.onWaypoint = id, false end, ClearSuperTrackedMapPin = function() W.flight = nil end,
}
UnitPosition = function(u) if u == "player" and W.north and not W.inst then return W.north, -W.east, 0, W.world end end
GetPlayerFacing = function() return W.facing end
GetUnitSpeed = function() return W.moving and 7 or 0, 7, 0, 0 end
IsPlayerMoving, IsMounted = function() return W.moving or false end, function() return false end
UnitOnTaxi, UnitCastingInfo, UnitChannelInfo = function() return false end, noop, noop
IsShiftKeyDown, IsMouseButtonDown = function() return false end, function() return false end
GetCursorPosition = function() return 0, 0 end
CreateVector2D = function(x, y) return { x = x, y = y } end
IsIndoors, IsSwimming, IsFalling = function() return W.indoors or false end, function() return false end, function() return false end
JumpOrAscendStart = noop
IsPlayerSpell = IsPlayerSpell or function() return false end
C_Minimap = { GetNumTrackingTypes = function() return 0 end, GetTrackingInfo = noop, SetTracking = noop, GetViewRadius = function() return 233 end }
Minimap = CreateFrame("Frame", "Minimap", UIParent)
Minimap:SetSize(140, 140)
rawset(Minimap, "GetZoom", function() return 0 end) rawset(Minimap, "GetZoomLevels", function() return 6 end)
GetNumLootItems, GetLootSourceInfo = function() return W.nodeLoot and 1 or 0 end, function() return W.nodeLoot, 1 end
GetLootSlotLink, GetLootSlotInfo, IsFishingLoot = noop, noop, function() return false end
GetBuildInfo = function() return "1.16.1", "70990", "Dec 1 2026", 16001 end
Enum = Enum or {} Enum.SuperTrackingMapPinType = { TaxiNode = 2 }
W.cvars.cameraFov, W.cvars.rotateMinimap = "90", "0"

-- a flat piece of ground in the format of the data folders (Gather/Ground.lua)
local ABC = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function digits(v, n)
    local out = ""
    for _ = 1, n do local d = v % 64 out, v = ABC:sub(d + 1, d + 1) .. out, (v - d) / 64 end
    return out
end
function W.Flat(west, north, height, cells)
    local cx, cy, keys = math.floor((west + 17100) / 64), math.floor((north + 17100) / 64), {}
    for y = cy - cells, cy + cells do for x = cx - cells, cx + cells do keys[#keys + 1] = digits(x + y * 1024, 4) .. digits(0, 5) end end
    local list = table.concat(keys)
    return { complete = true, wc = #keys, wcells = list, walk = "/" .. digits((height + 4000) * 4, 3) .. ("Y"):rep(31) .. "0" .. ("A"):rep(17),
        sc = 0, scells = "", steep = "", tc = #keys, tb = 5, tcells = list, tags = digits(8, 2) .. ("J/"):rep(8), taxi = {} }
end
W.loaded = {}
W.groundFolder = "PocketNeats_Ground"
C_AddOns.DoesAddOnExist = function(name) return W.ground ~= nil and name == W.groundFolder .. "_Kalimdor" end
C_AddOns.IsAddOnLoadable = function(name) if W.ground and name == W.groundFolder .. "_Kalimdor" then return true end return false, "MISSING" end
C_AddOns.LoadAddOn = function(name)
    W.loaded[#W.loaded + 1] = name
    GulliGroundData = GulliGroundData or {} GulliGroundData[1] = W.ground()
    return true
end
-- the camera, and the frame the game puts at the waypoint
local FOV = 90
function W.Project(east, north, up)
    local SW, SH = WorldFrame:GetWidth(), WorldFrame:GetHeight()
    local c = W.camera
    local cy, sy, cp, sp = math.cos(c.yaw), math.sin(c.yaw), math.cos(c.pitch), math.sin(c.pitch)
    local f, right = { -sy * cp, cy * cp, -sp }, { cy, sy, 0 }
    local top = { right[2] * f[3], -right[1] * f[3], right[1] * f[2] - right[2] * f[1] }
    local v = { east - (W.east - c.zoom * f[1]), north - (W.north - c.zoom * f[2]), up - (W.height + 1.9 - c.zoom * f[3]) }
    local function dot(a) return a[1] * v[1] + a[2] * v[2] + a[3] * v[3] end
    local depth = dot(f)
    if depth <= .3 then return nil end
    local focal = SH / 2 / math.tan(math.rad(FOV * .6) / 2)
    return SW / 2 + focal * dot(right) / depth, SH / 2 + focal * dot(top) / depth
end
local function wayAt()
    if W.quest ~= 0 or not W.onWaypoint or not W.way then return nil end
    local z = W.PN.Gather.Routes.Zone(W.way.map)
    if not z then return nil end
    return -(z[3] - W.way.x * (z[3] - z[5])), z[2] - W.way.y * (z[2] - z[4]), W.height
end
W.WayAt = wayAt
WorldFrame = CreateFrame("Frame", "WorldFrame")
WorldFrame.w, WorldFrame.h = 1024, 768
rawset(WorldFrame, "GetWidth", function() return 1024 end) rawset(WorldFrame, "GetHeight", function() return 768 end)
rawset(WorldFrame, "GetCenter", function() return 512, 384 end)
local nav = CreateFrame("Frame")
rawset(nav, "GetCenter", function() local e, n, up = wayAt() if e then return W.Project(e, n, up) end end)
local function shows()
    local e, n, up = wayAt()
    if not e then return false end
    local x, y = W.Project(e, n, up)
    return x ~= nil and x > 0 and x < 1024 and y > 0 and y < 768
end
C_Navigation = { GetFrame = function() return nav end, HasValidScreenPosition = shows, WasClampedToScreen = function() return not shows() end,
    GetDistance = function() local e, n = wayAt() return e and math.sqrt((e - W.east) ^ 2 + (n - W.north) ^ 2) or 0 end }
GetCameraZoom = function() return W.camera.zoom end
