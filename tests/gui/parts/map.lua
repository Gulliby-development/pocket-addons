-- Tests of the part "map", owned by its thread. W is the fake client, W.Load() starts the addon.
local W, test, same = ...

local quests, led, itemOf, icons
local function box(name, w, h, button)
    local f = CreateFrame("Frame", name)
    f.w, f.h, f.mouse = w or 100, h or 20, true
    f.EnableMouse = function(s, v) s.mouse = v end
    f.IsMouseEnabled = function(s) return s.mouse end
    f.GetName = function() return name end
    f.IsForbidden, f.IsProtected = function() return false end, function() return false end
    f.IsObjectType = function(_, k) return k == "Button" and button or false end
    f.HasScript = function() return true end
    return f
end
local function game()
    Minimap = box("Minimap", 198, 198)
    Minimap.SetMaskTexture = function(s, t) s.mask = t end
    MinimapBackdrop = box("MinimapBackdrop") MinimapBackdrop.StaticOverlayTexture = box()
    MinimapCompassTexture, MinimapCompassTextureUnderlay = box(), nil -- a hole in the list
    MinimapCluster = box("MinimapCluster")
    MinimapCluster.ZoneTextButton, MinimapCluster.Tracking, MinimapCluster.DielFrame = box(), box(), box()
    MinimapCluster.Tracking.Button = box()
    MinimapCluster.UpdateMinimapConfig = function() Minimap.mask = "round" MinimapCompassTexture.alpha = 1 end
    TimeManagerClockButton, GameTimeFrame, AddonCompartmentFrame = box(), box(), nil
    icons = { box("LibDBIcon10_Questie", 31, 31, true), box("MyAddonButton", 32, 32, true), box("QuestieFrame12", 16, 16, true), box("BigThing", 200, 200, true), box(nil, 20, 20, true) }
    Minimap.GetChildren = function() return unpack(icons, 1, 5) end
    MinimapBackdrop.GetChildren = function() end
    GetMinimapZoneText = function() return "Перекрёсток" end
    GetMinimapShape = nil
    local function aura()
        local b = box() b.Icon, b.Duration, b.Count = box(), box(), box()
        b.Icon.SetTexCoord = function(s, a) s.cut = a end
        for _, fs in ipairs({ b.Duration, b.Count }) do
            fs.object = "game" fs.GetFontObject = function(s) return s.object end
            fs.SetFontObject = function(s, o) s.object = o end fs.SetFont = function(s) s.object = nil return true end
        end
        return b
    end
    BuffFrame, DebuffFrame = box("BuffFrame"), box("DebuffFrame")
    BuffFrame.auraFrames, DebuffFrame.auraFrames = { aura(), { isAuraAnchor = true }, aura() }, { aura() }
    ObjectiveTrackerFrame = box("ObjectiveTrackerFrame")
    local t, hide, show = ObjectiveTrackerFrame, ObjectiveTrackerFrame.Hide, ObjectiveTrackerFrame.Show
    t.Hide = function(s) if W.combat then W.blocked[#W.blocked + 1] = "tracker" end hide(s) end
    t.Show = function(s) if W.combat then W.blocked[#W.blocked + 1] = "tracker" end show(s) end
    t.Pop = show -- the game's own, secure
end
local function by(id) for _, q in ipairs(quests) do if q.id == id then return q end end end
C_QuestLog = { GetNumQuestWatches = function() return #quests end, GetQuestIDForQuestWatchIndex = function(i) return quests[i] and quests[i].id end,
    GetTitleForQuestID = function(id) return by(id).title end, GetQuestObjectives = function(id) return by(id).goals end,
    IsComplete = function(id) return by(id).done end, IsFailed = function(id) return by(id).failed end, GetLogIndexForQuestID = function(id) return id end }
C_SuperTrack = { GetSuperTrackedQuestID = function() return led end, SetSuperTrackedQuestID = function(id) led = id W.Fire("SUPER_TRACKING_CHANGED") end }
GetQuestLogSpecialItemInfo = function(i) local it = itemOf[i] if it then return "|Hitem:" .. it .. "::|h[x]|h", 7, 2, false end end
GetQuestLogSpecialItemCooldown = function() return 0, 0, 1 end
GameTooltip = GameTooltip or CreateFrame("Frame")

local function load(db)
    quests = { { id = 1, title = "Кабаны", goals = { { text = "Кабан убит: 3/8" }, { text = "Поговорить", finished = true } } }, { id = 2, title = "Письмо", done = true } }
    led, itemOf = 0, { [1] = 555 }
    for _, n in ipairs({ "PocketGUIQuests", "PocketGUIMinimap", "PocketGUIMinimapMore", "PocketGUIQuestItem1", "PocketGUIQuestItem2" }) do _G[n] = nil end
    return W.Load(db and { parts = { map = db } }, game)
end
local function change() W.Fire("QUEST_LOG_UPDATE") W.Run(.3) end
local function view() return W.ns.Map.QuestView() end

test("map: square, header away, everything back", function()
    local HG = load()
    same(HG.State("map"), "on") same(Minimap.mask, HG.S.FLAT) same(MinimapCompassTexture.alpha, 0) same(MinimapCluster.DielFrame.alpha, 0)
    same(MinimapCluster.ZoneTextButton.alpha, 0) same(MinimapCluster.Tracking.Button.mouse, false) same(GetMinimapShape(), "SQUARE")
    same(PocketGUIMinimap.zone:GetText(), "Перекрёсток")
    MinimapCluster:UpdateMinimapConfig() same(Minimap.mask, HG.S.FLAT, "the game drew it round") same(MinimapCompassTexture.alpha, 0)
    HG.DB("map").header = true HG.Refresh("map") same(MinimapCluster.ZoneTextButton.alpha, 1) same(MinimapCluster.Tracking.Button.mouse, true)
    HG.SetPart("map", false)
    same(Minimap.mask, "ui-hud-minimap-frame-generic-mask") same(MinimapCompassTexture.alpha, 1) same(MinimapCluster.DielFrame.alpha, 1)
    same(GetMinimapShape, nil) same(PocketGUIMinimap:IsShown(), false)
    MinimapCluster:UpdateMinimapConfig() same(Minimap.mask, "round", "off is off")
end)
test("map: another addon's shape function is never lost", function()
    local HG = load()
    local other = function() return "ROUND" end
    GetMinimapShape = other HG.SetPart("map", false) same(GetMinimapShape, other) GetMinimapShape = nil
end)
test("map: addon buttons fold, open for a while, come back", function()
    local HG = load()
    same(icons[1].alpha, 0) same(icons[1].mouse, false) same(icons[2].alpha, 0)
    for i = 3, 5 do same(icons[i].alpha, 1, "left alone " .. i) end
    local more = PocketGUIMinimapMore
    same(more:IsShown(), true) same(more:GetWidth() >= 28, true)
    more:GetScript("OnClick")(more) same(icons[1].alpha, 1) same(icons[1].mouse, true)
    W.Run(5) more:GetScript("OnClick")(more) more:GetScript("OnClick")(more) W.Run(6) same(icons[1].alpha, 1, "the first timer is void")
    W.Run(5) same(icons[1].alpha, 0)
    icons[4] = box("LateButton", 32, 32, true) W.Fire("PLAYER_ENTERING_WORLD") W.Run(3.2) same(icons[4].alpha, 0, "a late button")
    HG.SetPart("map", false) W.Run(12) same(icons[1].alpha, 1) same(icons[1].mouse, true) same(icons[4].alpha, 1)
    W.addons.MBB = true load() same(icons[1].alpha, 1, "another collector has them") same(PocketGUIMinimapMore:IsShown(), false) W.addons.MBB = nil
end)
test("auras: cropped with our font, then as they were", function()
    local HG = load()
    local b, d = BuffFrame.auraFrames[1], DebuffFrame.auraFrames[1]
    same(b.Icon.cut, .08) same(d.Icon.cut, .08) same(b.Duration.object, nil) same(rawget(b, "edge"), nil, "nothing on the game's table")
    HG.Refresh("map") HG.SetPart("map", false)
    same(b.Icon.cut, 0) same(b.Duration.object, "game") same(b.Count.object, "game")
    HG.SetPart("map", true) same(b.Icon.cut, .08) HG.SetPart("map", false) same(b.Count.object, "game")
    SMALLER_AURA_DURATION_FONT_MIN_THRESHOLD = 3600 load() same(BuffFrame.auraFrames[1].Duration.object, "game") SMALLER_AURA_DURATION_FONT_MIN_THRESHOLD = nil
end)
test("quests: the list, the lead, the item", function()
    load()
    same(PocketGUIQuests:IsShown(), true) same(ObjectiveTrackerFrame:IsShown(), false)
    local v = view() same(#v, 2) same(#v[1].lines, 1) same(v[1].lines[1], "Кабан убит: 3/8") same(v[2].done, true)
    same(PocketGUIQuestItem1:IsShown(), true) same(PocketGUIQuestItem1.attrs.item, "item:555")
    C_SuperTrack.SetSuperTrackedQuestID(2) same(view()[1].id, 2, "the led one first")
    for i = 3, 9 do quests[i] = { id = i, title = "Q" .. i, goals = {} } end
    change() same(PocketGUIQuests.more:IsShown(), true) same(PocketGUIQuests.more:GetText(), "Ещё 5")
    quests = {} change() same(PocketGUIQuests:IsShown(), false) same(PocketGUIQuestItem1:IsShown(), false)
end)
test("quests: in a fight only the words change", function()
    local HG = load()
    W.Fire("PLAYER_REGEN_DISABLED")
    itemOf = { [2] = 777 } quests[1].done = true change()
    same(PocketGUIQuestItem1.attrs.item, "item:555")
    ObjectiveTrackerFrame:Pop() same(ObjectiveTrackerFrame.alpha, 0) same(ObjectiveTrackerFrame:IsShown(), true)
    HG.SetPart("map", false)
    W.Fire("PLAYER_REGEN_ENABLED") same(PocketGUIQuests:IsShown(), false) same(ObjectiveTrackerFrame:IsShown(), true) same(ObjectiveTrackerFrame.alpha, 1)
    HG.SetPart("map", true) same(ObjectiveTrackerFrame:IsShown(), false)
    W.Fire("PLAYER_REGEN_DISABLED") ObjectiveTrackerFrame:Pop() W.Fire("PLAYER_REGEN_ENABLED") same(ObjectiveTrackerFrame:IsShown(), false, "hidden after the fight")
end)
test("quests: the login in a fight builds the list after it", function()
    load({ quests = "game" })
    same(PocketGUIQuests, nil) same(ObjectiveTrackerFrame:IsShown(), true) same(ObjectiveTrackerFrame.alpha, 1)
    W.HG.DB("map").quests = "list" W.Fire("PLAYER_REGEN_DISABLED") W.HG.Refresh("map") W.ns.Map.Quests("list") same(PocketGUIQuests, nil)
    W.Fire("PLAYER_REGEN_ENABLED") same(PocketGUIQuests:IsShown(), true) same(PocketGUIQuestItem1:IsShown(), true)
    W.HG.DB("map").quests = "none" W.HG.Refresh("map") same(PocketGUIQuests:IsShown(), false) same(ObjectiveTrackerFrame:IsShown(), false) same(PocketGUIQuestItem1:IsShown(), false)
    W.HG.DB("map").quests = "game" W.HG.Refresh("map") same(ObjectiveTrackerFrame:IsShown(), true)
end)
test("map: hidden values and broken saves", function()
    load()
    local H = W.Hide
    led = H(1) GetMinimapZoneText = function() return H("Зона") end W.Fire("ZONE_CHANGED") same(PocketGUIMinimap.zone:GetText(), "")
    quests = { { id = 1, title = H("Кабаны") }, { id = 2, title = "Б", done = H(true), goals = { { text = H("x") }, { text = "y", finished = H(true) } } }, { id = 3, title = "В", goals = nil } }
    change() same(#view(), 2) same(#view()[1].lines, 0)
    for _, db in ipairs({ 5, { quests = 7, square = "x", fold = {} }, { quests = "nonsense" } }) do load(db) end
    same(ObjectiveTrackerFrame:IsShown(), true, "an unknown word leaves the game's list")
end)
test("map: stands back for EllesmereUI", function()
    W.addons.EllesmereUIQuestTracker = true
    same(load().State("map"), "clash") same(ObjectiveTrackerFrame.alpha, 1) same(Minimap.mask, nil)
    W.addons.EllesmereUIQuestTracker = nil
end)
