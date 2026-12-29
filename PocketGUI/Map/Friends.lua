-- The friends who are online now: a small button with their number at the map's corner, their list in the menu beside it,
-- and for a friend in this game an invitation and a line to write. The line is ours: opening the game's own chat box from
-- an addon would get the pad's calls blocked when it closes (see Core.lua).
local _, ns = ...
local HG, M = ns.HG, ns.Map
local S = HG.S
local L = HG.Texts{
    enUS = { FRIENDS = "Friends online", NONE = "Nobody is online right now.", INVITE = "Invite to the group", WRITE = "Send a message",
        BACK = "Back", LEVEL = "level %d", SENT = "Sent", LOCKED = "The game allows no messages right now.", TIP = "Tap: who is online", HOW = "Write and press Enter" },
    ruRU = { FRIENDS = "Друзья онлайн", NONE = "Сейчас никого нет в сети.", INVITE = "Пригласить в группу", WRITE = "Написать",
        BACK = "Назад", LEVEL = "%d ур.", SENT = "Отправлено", LOCKED = "Сейчас игра не даёт писать.", TIP = "Касание: кто в сети", HOW = "Напишите и нажмите Enter" },
}
local F = { closed = nil }
M.Friends = F
local badge, box, chosen, soon

local function join(...)
    local out = {}
    for i = 1, select("#", ...) do local s = select(i, ...) if s and s ~= "" then out[#out + 1] = s end end
    return table.concat(out, ", ")
end
local function level(n) n = HG.Num(n) return n and n > 0 and L.LEVEL:format(n) or nil end

-- { name, sub, here (in this game), class, guid, account, game, whisper }
function F.List()
    local out, seen = {}, {}
    local total = BNGetNumFriends and HG.Num((BNGetNumFriends())) or 0
    for i = 1, C_BattleNet and C_BattleNet.GetFriendAccountInfo and total or 0 do
        local ok, a = pcall(C_BattleNet.GetFriendAccountInfo, i)
        local g = ok and type(a) == "table" and type(a.gameAccountInfo) == "table" and a.gameAccountInfo
        if g and not HG.Secret(g.isOnline) and g.isOnline then
            local program = HG.Str(g.clientProgram) or ""
            local here = program == (BNET_CLIENT_WOW or "WoW") and (WOW_PROJECT_ID == nil or HG.Num(g.wowProjectID) == WOW_PROJECT_ID)
            local who, char = HG.Str(a.accountName), HG.Str(g.characterName)
            if char == "" then char = nil end
            if program ~= "App" and program ~= "BSAp" and (who or char) then -- the phone and the launcher are no game
                local guid = HG.Str(g.playerGuid)
                if guid then seen[guid] = true end
                out[#out + 1] = { here = here, name = here and char or who or char, class = here and HG.Str(g.classFilename) or nil, guid = guid,
                    sub = here and join(char and who ~= char and who, level(g.characterLevel), HG.Str(g.areaName)) or join(HG.Str(g.richPresence) or program),
                    account = HG.Num(a.bnetAccountID), game = here and HG.Num(g.gameAccountID) or nil }
            end
        end
    end
    local C = C_FriendList
    for i = 1, C and C.GetFriendInfoByIndex and HG.Num(C.GetNumFriends()) or 0 do
        local ok, a = pcall(C.GetFriendInfoByIndex, i)
        local name = ok and type(a) == "table" and HG.Str(a.name)
        if name and not HG.Secret(a.connected) and a.connected and not (HG.Str(a.guid) and seen[a.guid]) then
            local _, class
            if HG.Str(a.guid) and GetPlayerInfoByGUID then _, class = GetPlayerInfoByGUID(a.guid) end
            out[#out + 1] = { here = true, name = name, guid = HG.Str(a.guid), class = HG.Str(class), sub = join(level(a.level), HG.Str(a.area)), whisper = name }
        end
    end
    table.sort(out, function(a, b) if a.here ~= b.here then return a.here end return a.name < b.name end)
    return out
end
local function same(a, b) return a.account and a.account == b.account or not a.account and a.name == b.name end

function F.Invite(p)
    if p.game and C_BattleNet.InviteFriend then HG.Safe(C_BattleNet.InviteFriend, p.game)
    elseif p.whisper then HG.Safe(C_PartyInfo.InviteUnit, p.whisper) end
end
-- From Enter in our line, so the game takes it. Returns false when nothing went out.
function F.Send(p, text)
    text = strtrim(text or "")
    if text == "" then return false end
    local C = C_ChatInfo
    if C.InChatMessagingLockdown and C.InChatMessagingLockdown() then HG.Say(L.LOCKED) return false end
    local to = p.whisper
    if not to and p.account and C_BattleNet.GetDefaultTitleWhisperTarget then -- a friend of this game only, not of Battle.net
        local ok, name = pcall(C_BattleNet.GetDefaultTitleWhisperTarget, p.account)
        to = ok and HG.Str(name) or nil
        if to == "" then to = nil end
    end
    if to then return HG.Safe(C.SendChatMessage, text, "WHISPER", nil, to) end
    if p.account and C_BattleNet.SendWhisper then return HG.Safe(C_BattleNet.SendWhisper, p.account, text) end
    return false
end

local function line(menu)
    if box then return box end
    box = CreateFrame("EditBox", nil, menu)
    box:SetHeight(32)
    box:SetPoint("BOTTOMLEFT", 8, 10) box:SetPoint("BOTTOMRIGHT", -8, 10)
    box:SetAutoFocus(false) box:SetMaxBytes(250) box:SetTextInsets(8, 8, 0, 0)
    S.Font(box, 13)
    S.Flat(box, .6).Edge(S.GOLD)
    box.how = S.Text(box, 12, S.MUTED)
    box.how:SetPoint("LEFT", 8, 0)
    box.how:SetText(L.HOW)
    box:SetScript("OnTextChanged", function(s) s.how:SetShown((s:GetText() or "") == "") end)
    box:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(s)
        if chosen and F.Send(chosen, s:GetText()) then s:SetText("") HG.Say(L.SENT) end
        s:ClearFocus()
    end)
    return box
end
local function drop() if box then box:ClearFocus() box:SetText("") box:Hide() end end

local function color(p) if p.class then return { S.ClassColor(p.class) } end return p.here and S.TEXT or S.MUTED end
local function draw(p, run) return { title = p.name, sub = p.sub, color = color(p), run = run } end
local function view()
    local list, rows = F.List(), {}
    if chosen then
        local now
        for _, p in ipairs(list) do if same(p, chosen) then now = p end end
        chosen = now -- went offline meanwhile: back to the list
        if not now then drop() end
    end
    if chosen then
        rows[1] = draw(chosen)
        if chosen.here then rows[#rows + 1] = { title = L.INVITE, color = S.GOLD, run = function() F.Invite(chosen) M.Close(F) end } end
        rows[#rows + 1] = { title = L.WRITE, color = S.GOLD, run = function() local b = line(PocketGUIMapMenu) b:Show() b:SetFocus() M.Draw() end }
        rows[#rows + 1] = { title = L.BACK, run = function() chosen = nil drop() M.Draw() end }
        return { title = L.FRIENDS, wide = 240, rows = rows, foot = box and box:IsShown() and 38 or 0 }
    end
    for i, p in ipairs(list) do rows[i] = draw(p, function() chosen = p M.Draw() end) end
    return { title = L.FRIENDS .. ": " .. #list, wide = 240, rows = rows, empty = L.NONE }
end
F.closed = function() chosen = nil drop() end

local function count()
    if not badge or not badge:IsShown() then return end
    local n = #F.List()
    badge.n:SetText(tostring(n))
    local c = n > 0 and S.GOLD or S.MUTED
    badge.n:SetTextColor(unpack(c))
    for _, t in ipairs(badge.man) do t:SetVertexColor(unpack(c)) end
    if M.IsOpen(F) then M.Draw() end
end
function F.Toggle()
    if M.IsOpen(F) then return M.Close(F) end
    if C_FriendList and C_FriendList.ShowFriends then C_FriendList.ShowFriends() end -- asks the server; the answer draws again
    M.Open(F, view)
end
-- over: our frame on the map
function F.Button(over, want)
    if want and not badge then
        badge = CreateFrame("Button", "PocketGUIMinimapFriends", over)
        badge:SetSize(44, 28) badge:SetPoint("BOTTOMRIGHT", -2, 2)
        S.Flat(badge, .6)
        badge.man = {}
        for i, p in ipairs({ { 9, 9, 6 }, { 17, 9, -5 } }) do -- a head and shoulders
            local t = badge:CreateTexture(nil, "ARTWORK")
            t:SetTexture(S.MEDIA .. "Round") t:SetSize(p[1], p[2]) t:SetPoint("LEFT", i == 1 and 9 or 5, p[3])
            badge.man[i] = t
        end
        badge.n = S.Text(badge, 13, S.GOLD, true)
        badge.n:SetPoint("RIGHT", -5, 0)
        badge:SetScript("OnClick", F.Toggle)
        badge:SetScript("OnEnter", function(s)
            if GameTooltip:IsForbidden() then return end
            GameTooltip:SetOwner(s, "ANCHOR_LEFT") GameTooltip:SetText(L.FRIENDS) GameTooltip:AddLine(L.TIP, .69, .62, .52) GameTooltip:Show()
        end)
        badge:SetScript("OnLeave", function() if not GameTooltip:IsForbidden() then GameTooltip:Hide() end end)
    end
    if badge then badge:SetShown(want) end
    if want then count() else M.Close(F) end
end

local function later()
    if soon then return end
    soon = true
    C_Timer.After(1, function() soon = nil count() end)
end
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "BN_CONNECTED", "BN_DISCONNECTED", "BN_FRIEND_INFO_CHANGED", "BN_FRIEND_ACCOUNT_ONLINE", "BN_FRIEND_ACCOUNT_OFFLINE", "BN_FRIEND_LIST_SIZE_CHANGED", "FRIENDLIST_UPDATE" }) do
    HG.On(e, later, "map")
end
