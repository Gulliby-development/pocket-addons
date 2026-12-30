-- The part "map": a square minimap with other addons' buttons folded away, the look of the player's auras
-- (Auras.lua) and a short quest list (Quests.lua). Size and place of the game's frames belong to the Edit Mode layout.
local _, ns = ...
local HG = ns.HG
local S = HG.S
local M = {}
ns.Map = M

M.L = HG.Texts("map")

local ROUND = "ui-hud-minimap-frame-generic-mask" -- the game's own mask, MinimapClusterMixin:UpdateMinimapConfig
local faded = setmetatable({}, { __mode = "k" }) -- region -> { alpha, mouse }
local on, over, hooked, clock, folded, shapeBefore, shapeOurs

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
    return { c and c.ZoneTextButton, c and c.Tracking, c and c.Tracking and c.Tracking.Button, TimeManagerClockButton, GameTimeFrame, AddonCompartmentFrame,
        c and c.IndicatorFrame, c and c.IndicatorFrame and c.IndicatorFrame.MailFrame } -- the letter hangs under the map, over the guide: ours stands on it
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
-- What a row of the menu shows for a button: its icon and a name a person knows
local FRAMING = { [136430] = true, [136467] = true, [136477] = true, [136468] = true, [130924] = true } -- the round border, ground and light of such buttons
local function looks(t)
    if type(t) ~= "table" or not t.GetTexture then return end
    local atlas = t.GetAtlas and HG.Str(t:GetAtlas())
    local pic = t:GetTexture()
    if HG.Secret(pic) or not (atlas or pic) or FRAMING[pic] then return end
    if type(pic) == "string" and (pic:lower():find("trackingborder") or pic:lower():find("minimap%-background") or pic:lower():find("highlight")) then return end
    local coord
    if t.GetTexCoord then
        local a, b, _, c, d = t:GetTexCoord() -- upper left x, y, lower left x, y, upper right x
        if HG.Num(a) and HG.Num(b) and HG.Num(c) and HG.Num(d) and d > a and c > b then coord = { a, d, b, c } end
    end
    return pic, coord, atlas
end
local function picture(f)
    for _, t in ipairs({ rawget(f, "icon") or false, rawget(f, "Icon") or false, f.GetNormalTexture and f:GetNormalTexture() or false }) do
        if t then
            local pic, coord, atlas = looks(t)
            if pic or atlas then return pic, coord, atlas end
        end
    end
    for _, t in ipairs({ f:GetRegions() }) do
        local pic, coord, atlas = looks(t)
        if pic or atlas then return pic, coord, atlas end
    end
end
function M.NameOf(f)
    local name = (HG.Str(f:GetName()) or "?"):gsub("^LibDBIcon10_", "")
    local short = name:gsub("[Mm]ini[Mm]ap", ""):gsub("Button", ""):gsub("Icon", ""):gsub("[_%d]+$", ""):gsub("^_+", "")
    if short == "" then short = name end
    local get = C_AddOns and C_AddOns.GetAddOnMetadata
    for _, addon in ipairs({ name, short }) do
        local ok, title = pcall(get or error, addon, "Title")
        title = ok and HG.Str(title)
        if title and title ~= "" then
            return strtrim((title:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]*:", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")))
        end
    end
    return short
end
-- The button itself stays where its addon put it, unseen; a row presses it
local function press(f, button)
    if f:IsObjectType("Button") and f:GetScript("OnClick") then return HG.Safe(f.Click, f, button) end
    for _, what in ipairs({ "OnMouseDown", "OnMouseUp" }) do
        local fn = f:GetScript(what)
        if fn then HG.Safe(fn, f, button, true) end
    end
end
local ADDONS = {}
local function addonRows()
    local rows = {}
    for _, f in ipairs(M.Buttons()) do
        if f:IsShown() then
            local pic, coord, atlas = picture(f)
            rows[#rows + 1] = { title = M.NameOf(f), icon = pic, coord = coord, atlas = atlas, run = function(button) M.Close(ADDONS) press(f, button) end }
        end
    end
    table.sort(rows, function(a, b) return a.title:lower() < b.title:lower() end)
    return { title = M.L.ADDONS, rows = rows, icons = true, cols = #rows > 6 and 2 or 1, wide = #rows > 6 and 158 or 200, per = #rows > 6 and 14 or 6 }
end
function M.ToggleAddons()
    if M.IsOpen(ADDONS) then M.Close(ADDONS) else M.Open(ADDONS, addonRows) end
end
-- want: true folds them away into the menu, false gives them back
function M.Fold(want)
    folded = want
    local seen = 0
    for _, f in ipairs(M.Buttons()) do
        if f:IsShown() then seen = seen + 1 end
        if want then fade(f, true) else back(f) end
    end
    if not want then M.Close(ADDONS) end
    if over then over.more:SetShown(on and M.db.fold and seen > 0 or false) end
end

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
    b:SetScript("OnClick", M.ToggleAddons)
    b:SetScript("OnEnter", function(s)
        if GameTooltip:IsForbidden() then return end
        GameTooltip:SetOwner(s, "ANCHOR_LEFT") GameTooltip:SetText(M.L.ADDONS) GameTooltip:AddLine(M.L.ADDONS_TIP, .69, .62, .52) GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if not GameTooltip:IsForbidden() then GameTooltip:Hide() end end)
    b:Hide()
    over.more = b
    -- a letter waits: beside that button, on the map
    local m = CreateFrame("Frame", "PocketGUIMinimapMail", over)
    m:SetSize(28, 28) m:SetPoint("BOTTOMLEFT", 32, 2)
    S.Flat(m, .6)
    m.pic = m:CreateTexture(nil, "ARTWORK")
    m.pic:SetPoint("CENTER") m.pic:SetSize(20, 15) m.pic:SetAtlas("ui-hud-minimap-mail-icon")
    m:EnableMouse(true)
    m:SetScript("OnEnter", function(s)
        if GameTooltip:IsForbidden() or not MinimapMailFrameUpdate then return end
        GameTooltip:SetOwner(s, "ANCHOR_LEFT") MinimapMailFrameUpdate() -- the game's own words: from whom
    end)
    m:SetScript("OnLeave", function() if not GameTooltip:IsForbidden() then GameTooltip:Hide() end end)
    m:Hide()
    over.mail = m
end
function M.Mail()
    if not (on and over and M.db) then return end
    local new = HasNewMail and HasNewMail()
    over.mail:SetShown(not M.db.header and not HG.Secret(new) and new and true or false)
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

-- The map stands in the middle of a bigger frame of the game, which leaves a gap to the edges of the screen: it goes into
-- the frame's corner. Not with the game's line over the map, which needs that room.
local stood -- where the game had it
local function corner(want)
    local c = MinimapCluster
    if not (c and Minimap.GetPoint) or want == (stood ~= nil) then return end
    HG.AfterCombat("map:corner", function()
        want = on and M.db ~= nil and not M.db.header
        if want == (stood ~= nil) then return end
        local at = stood or { "TOPRIGHT", c, "TOPRIGHT", 0, 0 }
        stood = want and { Minimap:GetPoint(1) } or nil
        if want and not stood[1] then stood = nil return end
        Minimap:ClearAllPoints()
        Minimap:SetPoint(unpack(at, 1, 5))
        HG.Lay("guide") HG.Lay("quests") -- they stand under the map
    end)
end
local function look()
    if not (on and M.db) then return end
    corner(not M.db.header)
    Minimap:SetMaskTexture(S.FLAT)
    each(round(), 4, fade)
    if M.db.header then each(header(), 8, back) else each(header(), 8, fade, true) end
    over.strip:SetShown(not M.db.header) over.zone:SetShown(not M.db.header) over.time:SetShown(not M.db.header)
    M.Words() M.Mail()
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
        M.Friends.Button(over, M.db.friends)
        clock = clock or C_Timer.NewTicker(10, M.Words)
    elseif on then
        on = false
        if clock then clock:Cancel() clock = nil end
        Minimap:SetMaskTexture(ROUND)
        shape(false) M.Fold(false)
        M.Friends.Button(over, false)
        M.Close()
        for r in pairs(faded) do back(r) end
        corner(false)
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
    defaults = { square = true, header = false, fold = true, friends = true, auras = true, quests = "list" },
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
HG.On("UPDATE_PENDING_MAIL", M.Mail, "map")
