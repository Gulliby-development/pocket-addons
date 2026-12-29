-- The part "map": a square minimap with other addons' buttons folded away, the look of the player's auras
-- (Auras.lua) and a short quest list (Quests.lua). Size and place of the game's frames belong to the Edit Mode layout.
local _, ns = ...
local HG = ns.HG
local S = HG.S
local M = {}
ns.Map = M

M.L = HG.Texts{
    enUS = { TITLE = "Map and quests", QUESTS = "Quests", READY = "Ready to hand in", FAILED = "Failed", MORE = "%d more", TRACK = "Tap: lead to this quest",
        ADDONS = "Addon buttons", ADDONS_TIP = "Tap to show or hide" },
    ruRU = { TITLE = "Карта и задания", QUESTS = "Задания", READY = "Можно сдать", FAILED = "Провалено", MORE = "Ещё %d", TRACK = "Касание: вести к этому заданию",
        ADDONS = "Кнопки аддонов", ADDONS_TIP = "Касание показывает и прячет" },
}

local ROUND = "ui-hud-minimap-frame-generic-mask" -- the game's own mask, MinimapClusterMixin:UpdateMinimapConfig
local OPEN_FOR = 10 -- seconds the addons' buttons stay open
local faded = setmetatable({}, { __mode = "k" }) -- region -> { alpha, mouse }
local on, over, hooked, clock, folded, shapeBefore, shapeOurs, shutAt

-- Out of sight without Hide, so the game's own code never notices. `mouse` also stops the touches.
local function fade(r, mouse)
    if not r then return end
    if not faded[r] then faded[r] = { alpha = HG.Num(r:GetAlpha()) or 1, mouse = mouse and r.IsMouseEnabled and r:IsMouseEnabled() or nil } end
    r:SetAlpha(0)
    if mouse and r.EnableMouse then r:EnableMouse(false) end
end
local function back(r)
    local was = r and faded[r]
    if not was then return end
    faded[r] = nil
    r:SetAlpha(was.alpha)
    if was.mouse then r:EnableMouse(true) end
end

local function round() -- what draws the round look
    local c = MinimapCluster
    return { MinimapCompassTexture, MinimapCompassTextureUnderlay, MinimapBackdrop and MinimapBackdrop.StaticOverlayTexture, c and c.DielFrame }
end
local function header() -- the line over the map, whose room the small screen does not have
    local c = MinimapCluster
    return { c and c.ZoneTextButton, c and c.Tracking, c and c.Tracking and c.Tracking.Button, TimeManagerClockButton, GameTimeFrame, AddonCompartmentFrame }
end
-- Only the entries that exist: a list with holes stops ipairs
local function each(list, n, fn, ...) for i = 1, n do if list[i] then fn(list[i], ...) end end end

---------------------------------------------------------------------------
-- Other addons' minimap buttons
local SKIP = { "^Minimap", "^MiniMap", "^PocketGUI", "^GameTime", "^TimeManager", "^QueueStatus", "LandingPage", "^AddonCompartment", "^LFGMinimap", "Ticket",
    "Pin", "Questie", "HandyNotes", "GatherMate", "TomTom", "Arrow", "Ping", "Blip", "Node" }
local COLLECTORS = { "MinimapButtonButton", "MBB", "MinimapButtonBag", "HidingBar", "ButtonBin", "MinimapButtonFrame" }

local function candidate(f)
    if f:IsForbidden() then return false end
    local name = HG.Str(f:GetName())
    if not name then return false end
    if not name:find("^LibDBIcon10_") then for _, s in ipairs(SKIP) do if name:find(s) then return false end end end
    if not (f:IsObjectType("Button") or f:HasScript("OnMouseUp") and f:GetScript("OnMouseUp")) then return false end
    local w, h = HG.Num(f:GetWidth()), HG.Num(f:GetHeight())
    return w and h and w >= 16 and w <= 64 and h >= 16 and h <= 64 and not f:IsProtected() and true or false
end
function M.Buttons()
    local list = {}
    for _, name in ipairs(COLLECTORS) do if HG.Loaded(name) then return list end end
    for _, parent in ipairs({ Minimap, MinimapBackdrop }) do
        for _, f in ipairs({ parent:GetChildren() }) do if candidate(f) then list[#list + 1] = f end end
    end
    return list
end
-- want: true folds them, false gives them back
function M.Fold(want)
    folded = want
    local list = M.Buttons()
    local seen = 0
    for _, f in ipairs(list) do
        if f:IsShown() then seen = seen + 1 end
        if want then fade(f, true) else back(f) end
    end
    shutAt = not want and on and M.db and M.db.fold and GetTime() + OPEN_FOR or nil
    if over then over.more:SetShown(on and M.db.fold and seen > 0 or false) end
    if shutAt then
        local mine = shutAt
        C_Timer.After(OPEN_FOR, function() if shutAt == mine and on and M.db.fold then M.Fold(true) end end)
    end
end
function M.Folded() return folded or false end

---------------------------------------------------------------------------
-- Our edge, the zone and the time, over the map
local function build()
    over = CreateFrame("Frame", "PocketGUIMinimap", Minimap)
    over:SetAllPoints(Minimap)
    over:SetFrameLevel((HG.Num(Minimap:GetFrameLevel()) or 1) + 8)
    over.top = CreateFrame("Frame", nil, over) -- the names lie over the marks other addons put on the map
    over.top:SetAllPoints() over.top:SetFrameStrata("MEDIUM") over.top:SetFrameLevel(60)
    S.Rim(over, over, { 0, 0, 0, .8 })
    over.strip = over.top:CreateTexture(nil, "BACKGROUND")
    over.strip:SetPoint("TOPLEFT") over.strip:SetPoint("TOPRIGHT") over.strip:SetHeight(19)
    over.strip:SetColorTexture(0, 0, 0, .7)
    over.time = S.Text(over.top, 12, S.TEXT, true)
    over.time:SetPoint("TOPRIGHT", -4, -2)
    over.zone = S.Text(over.top, 12, S.GOLD)
    over.zone:SetPoint("TOPLEFT", 3, -2) over.zone:SetPoint("RIGHT", over.time, "LEFT", -3, 0)
    over.zone:SetJustifyH("LEFT") over.zone:SetWordWrap(false)
    local b = CreateFrame("Button", "PocketGUIMinimapMore", over)
    b:SetSize(28, 28) b:SetPoint("BOTTOMLEFT", 2, 2)
    S.Flat(b, .6)
    for i = 0, 2 do -- three lines, the sign of a list
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetSize(14, 2) t:SetPoint("CENTER", 0, 5 - 5 * i) t:SetColorTexture(unpack(S.GOLD))
    end
    b:SetScript("OnClick", function() M.Fold(not folded) end)
    b:SetScript("OnEnter", function(s)
        if GameTooltip:IsForbidden() then return end
        GameTooltip:SetOwner(s, "ANCHOR_LEFT") GameTooltip:SetText(M.L.ADDONS) GameTooltip:AddLine(M.L.ADDONS_TIP, .69, .62, .52) GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if not GameTooltip:IsForbidden() then GameTooltip:Hide() end end)
    b:Hide()
    over.more = b
end
-- The layout shrinks the map with a scale; our words keep the size of the rest of the screen
local function rescale()
    local a, b = HG.Num(UIParent:GetEffectiveScale()), HG.Num(Minimap:GetEffectiveScale())
    if a and b and b > 0 then over:SetScale(a / b) end
end
function M.Words()
    if not (on and over) then return end
    rescale()
    over.time:SetText(date("%H:%M"))
    local zone = GetMinimapZoneText and GetMinimapZoneText()
    S.Font(over.zone, 12)
    over.zone:SetText(HG.Str(zone) or "")
    if over.zone.IsTruncated and over.zone:IsTruncated() == true then -- a long name: smaller, and without the word before it
        S.Font(over.zone, 11)
        if over.zone:IsTruncated() == true then over.zone:SetText(((HG.Str(zone) or ""):gsub("^The ", ""))) end
    end
end

-- LibDBIcon asks this global where the edge of the map is, so its buttons hug the square
local function shape(square)
    if square and not shapeOurs then
        shapeBefore, shapeOurs = GetMinimapShape, function() return "SQUARE" end
        GetMinimapShape = shapeOurs
    elseif not square and shapeOurs then
        if GetMinimapShape == shapeOurs then GetMinimapShape = shapeBefore end
        shapeBefore, shapeOurs = nil, nil
    else return end
    local lib = LibStub and LibStub("LibDBIcon-1.0", true)
    if lib and lib.SetButtonRadius then pcall(lib.SetButtonRadius, lib, lib.radius or 5) end
end

local function look()
    if not on then return end
    Minimap:SetMaskTexture(S.FLAT)
    each(round(), 4, fade)
    if M.db.header then each(header(), 6, back) else each(header(), 6, fade, true) end
    over.strip:SetShown(not M.db.header) over.zone:SetShown(not M.db.header) over.time:SetShown(not M.db.header)
    M.Words()
end
local function square(want)
    if not Minimap then return end
    if want then
        on = true
        if not over then build() end
        over:Show()
        if not hooked and MinimapCluster and MinimapCluster.UpdateMinimapConfig then
            hooked = true -- the game draws its round frame anew when the turning map is switched
            hooksecurefunc(MinimapCluster, "UpdateMinimapConfig", look)
        end
        look() shape(true)
        M.Fold(M.db.fold and true or false)
        clock = clock or C_Timer.NewTicker(10, M.Words)
    elseif on then
        on = false
        if clock then clock:Cancel() clock = nil end
        Minimap:SetMaskTexture(ROUND)
        shape(false) M.Fold(false)
        for r in pairs(faded) do back(r) end
        over:Hide()
    end
end

function M.Refresh()
    local db = M.db
    if not db then return end
    HG.AfterCombat("map:look", function() if M.db then square(M.db.square) end end)
    M.Auras(db.auras)
    M.Quests(db.quests)
end

HG.Part{ key = "map", title = M.L.TITLE,
    -- quests: "list" our short list, "game" the game's own, "none" neither
    defaults = { square = true, header = false, fold = true, auras = true, quests = "list" },
    clash = { "EllesmereUIMinimap", "EllesmereUIQuestTracker" },
    enable = function(db) M.db = db M.Refresh() end,
    disable = function()
        M.db = nil
        HG.AfterCombat("map:look", function() if not M.db then square(false) end end)
        M.Auras(false)
        M.Quests("game")
    end }

for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "EDIT_MODE_LAYOUTS_UPDATED" }) do
    -- Addons place their buttons on the same event, some a little later
    HG.On(event, function() C_Timer.After(3, function() if on then HG.AfterCombat("map:late", function() if on then look() if folded then M.Fold(true) end end end) end end) end, "map")
end
for _, event in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do HG.On(event, M.Words, "map") end
