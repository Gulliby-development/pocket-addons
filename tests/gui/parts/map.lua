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
    MinimapCluster.IndicatorFrame = box() MinimapCluster.IndicatorFrame.MailFrame = box()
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
    for _, n in ipairs({ "PocketGUIQuests", "PocketGUIMinimap", "PocketGUIMinimapMore", "PocketGUIMinimapFriends", "PocketGUIMapMenu", "PocketGUIQuestItem1", "PocketGUIQuestItem2" }) do _G[n] = nil end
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
local function rows() local out = {} for _, f in ipairs(PocketGUIMapMenu.rows or {}) do if f:IsShown() then out[#out + 1] = f end end return out end
test("map: addon buttons live in a menu beside the map", function()
    local HG = load()
    same(icons[1].alpha, 0) same(icons[1].mouse, false) same(icons[2].alpha, 0)
    for i = 3, 5 do same(icons[i].alpha, 1, "left alone " .. i) end
    local more, did = PocketGUIMinimapMore, {}
    for i = 1, 2 do
        icons[i].GetNormalTexture = function() end icons[i].GetRegions = function() end
        icons[i].scripts.OnClick = function(_, b) did[#did + 1] = i .. b end
        icons[i].Click = function(s, b) s.scripts.OnClick(s, b) end
    end
    icons[1].icon = { GetTexture = function() return 12345 end }
    same(more:IsShown(), true) same(more:GetWidth() >= 28, true)
    more:GetScript("OnClick")(more)
    same(PocketGUIMapMenu:IsShown(), true) same(icons[1].alpha, 0, "none comes back around the map")
    local r = rows()
    same(#r, 2) same(r[1].title:GetText(), "MyAddon") same(r[2].title:GetText(), "Questie") same(r[2].icon.texture, 12345) same(r[2].h >= 28, true)
    r[2].scripts.OnClick(r[2], "LeftButton") same(did[1], "1LeftButton") same(PocketGUIMapMenu:IsShown(), false, "a pick closes it")
    more:GetScript("OnClick")(more) more:GetScript("OnClick")(more) same(PocketGUIMapMenu:IsShown(), false)
    more:GetScript("OnClick")(more) W.Fire("PLAYER_REGEN_DISABLED") same(PocketGUIMapMenu:IsShown(), false, "a fight closes it") W.Fire("PLAYER_REGEN_ENABLED")
    icons[4] = box("LateButton", 32, 32, true) W.Fire("PLAYER_ENTERING_WORLD") W.Run(3.2) same(icons[4].alpha, 0, "a late button")
    HG.SetPart("map", false) same(icons[1].alpha, 1) same(icons[1].mouse, true) same(icons[4].alpha, 1)
    W.addons.MBB = true load() same(icons[1].alpha, 1, "another collector has them") same(PocketGUIMinimapMore:IsShown(), false) W.addons.MBB = nil
end)
test("friends: who is online, an invitation, a message", function()
    local did = {}
    local bn = { { accountName = "Лира", bnetAccountID = 7, gameAccountInfo = { isOnline = true, clientProgram = "WoW", wowProjectID = 1, characterName = "Гром", characterLevel = 20, areaName = "Степи", classFilename = "MAGE", gameAccountID = 70, playerGuid = "P1" } },
        { accountName = "Вне сети", bnetAccountID = 8, gameAccountInfo = { isOnline = false, clientProgram = "" } },
        { accountName = "Абель", bnetAccountID = 9, gameAccountInfo = { isOnline = true, clientProgram = "D4", richPresence = "Diablo" } },
        { accountName = "С телефона", bnetAccountID = 10, gameAccountInfo = { isOnline = true, clientProgram = "BSAp" } },
        { accountName = W.Hide("x"), gameAccountInfo = { isOnline = W.Hide(true), clientProgram = W.Hide("WoW") } } }
    WOW_PROJECT_ID, RAID_CLASS_COLORS = 1, RAID_CLASS_COLORS or { MAGE = { r = .2, g = .7, b = .9 } }
    BNGetNumFriends = function() return #bn end
    local title = ""
    C_BattleNet = { GetFriendAccountInfo = function(i) return bn[i] end, InviteFriend = function(id) did[#did + 1] = "invite" .. id end,
        SendWhisper = function(id, t) did[#did + 1] = id .. t end, GetDefaultTitleWhisperTarget = function() return title end }
    C_FriendList = { GetNumFriends = function() return 2 end, ShowFriends = function() end, GetFriendInfoByIndex = function(i)
        return ({ { name = "Гром", connected = true, guid = "P1", level = 20 }, { name = "Тарн", connected = true, guid = "P2", level = 5, area = "Дуротар" } })[i] end }
    C_ChatInfo = C_ChatInfo or {} local before = C_ChatInfo.SendChatMessage
    C_ChatInfo.SendChatMessage = function(t, k, _, to) did[#did + 1] = t .. k .. to end
    C_PartyInfo = { InviteUnit = function(n) did[#did + 1] = "invite" .. n end }
    PocketGUIMinimapFriends = nil
    local HG = load()
    local b = PocketGUIMinimapFriends
    same(b.n:GetText(), "3", "one friend once, no phone, nobody hidden") same(b:GetHeight() >= 28, true)
    local function tap(i) local r = rows()[i] r.scripts.OnClick(r, "LeftButton") end
    b.scripts.OnClick(b)
    same(rows()[1].title:GetText(), "Гром") same(rows()[1].sub:GetText(), "Лира, 20 ур., Степи") same(rows()[2].title:GetText(), "Тарн") same(rows()[3].title:GetText(), "Абель", "other games last")
    tap(1) same(#rows(), 4) tap(2) same(did[1], "invite70") same(PocketGUIMapMenu:IsShown(), false)
    local F = W.ns.Map.Friends
    local l = F.List()
    F.Send(l[1], " привет ") same(did[2], "7привет") title = "Гром Сын" F.Send(l[1], "а") same(did[3], "аWHISPERГром Сын") F.Send(l[2], "б") same(did[4], "бWHISPERТарн") same(F.Send(l[2], "  "), false)
    F.Invite(l[2]) same(did[5], "inviteТарн")
    C_ChatInfo.InChatMessagingLockdown = function() return true end same(F.Send(l[2], "в"), false) same(#did, 5) C_ChatInfo.InChatMessagingLockdown = nil
    b.scripts.OnClick(b) tap(3) same(#rows(), 3, "no invitation into another game")
    bn[3].gameAccountInfo.isOnline = false W.Fire("BN_FRIEND_INFO_CHANGED") W.Run(1.2) same(b.n:GetText(), "2") same(#rows(), 2, "gone meanwhile: the list again")
    HG.DB("map").friends = false HG.Refresh("map") same(b:IsShown(), false) same(PocketGUIMapMenu:IsShown(), false)
    BNGetNumFriends, C_BattleNet, C_FriendList, C_PartyInfo, WOW_PROJECT_ID = nil
    C_ChatInfo.SendChatMessage = before
    PocketGUIMinimapFriends = nil load() same(PocketGUIMinimapFriends.n:GetText(), "0", "a client without friends")
end)
test("map: the game's letter under the map goes, ours stands on it", function()
    local mail = true
    HasNewMail = function() return mail end
    PocketGUIMinimapMail = nil
    local HG = load()
    local theirs, ours = MinimapCluster.IndicatorFrame, PocketGUIMinimapMail
    same(theirs.alpha, 0) same(theirs.MailFrame.mouse, false) same(ours:IsShown(), true) same(ours.point[1], "BOTTOMLEFT", "inside the map")
    mail = false W.Fire("UPDATE_PENDING_MAIL") same(ours:IsShown(), false)
    mail = true W.Fire("UPDATE_PENDING_MAIL") same(ours:IsShown(), true)
    HG.DB("map").header = true HG.Refresh("map") same(theirs.alpha, 1) same(theirs.MailFrame.mouse, true) same(ours:IsShown(), false, "with the game's line the game's letter")
    HG.DB("map").header = false HG.Refresh("map") HG.SetPart("map", false) same(theirs.alpha, 1) W.Fire("UPDATE_PENDING_MAIL")
    HasNewMail = nil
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
test("map: into the corner of the screen, and back", function()
    local at = { "BOTTOM", "container", "BOTTOM", 3, 4 }
    local function start(db)
        return W.Load({ parts = { map = db } }, function() game() Minimap.point = at end)
    end
    local function stands() return table.concat({ tostring(Minimap.point[1]), tostring(Minimap.point[2] == MinimapCluster), tostring(Minimap.point[4]), tostring(Minimap.point[5]) }, " ") end
    local HG = start({ header = false })
    same(stands(), "TOPRIGHT true 0 0")
    HG.DB("map").header = true HG.Refresh("map") same(stands(), "BOTTOM false 3 4", "the game's line over the map needs its room")
    HG.DB("map").header = false HG.Refresh("map") same(stands(), "TOPRIGHT true 0 0")
    HG.SetPart("map", false) same(stands(), "BOTTOM false 3 4", "given back")
    W.combat = true HG.SetPart("map", true) MinimapCluster.UpdateMinimapConfig() same(stands(), "BOTTOM false 3 4", "nothing moves in a fight")
    W.combat = false W.Fire("PLAYER_REGEN_ENABLED") same(stands(), "TOPRIGHT true 0 0", "after it")
end)
