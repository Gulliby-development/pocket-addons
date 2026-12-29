local _, ns = ...
-- Fills a dungeon group from the game's own group finder. The game wants a press for the listing
-- and for each search, one thing a press; the invitations go out by themselves.
-- The way it judges listings and answers follows Auto Group Finder by Rasalas (MIT, LICENSES.txt).

local G = { on = false, pending = {}, roleOf = {}, skip = {}, found = {}, picked = {}, results = 0 }
ns.Group = G
local L = C_LFGList
local ROLES = { "TANK", "HEALER", "DAMAGER" }
local NEED = { TANK = 1, HEALER = 1, DAMAGER = 3 }
local NAME = { TANK = "Танк", HEALER = "Лекарь", DAMAGER = "Боец" }
local LOW = { TANK = "танк", HEALER = "лекарь", DAMAGER = "боец" }
local ICON = { TANK = "Interface\\Icons\\INV_Shield_06", HEALER = "Interface\\Icons\\Spell_Holy_FlashHeal", DAMAGER = "Interface\\Icons\\Ability_DualWield" }
local CAN = { WARRIOR = { "TANK", "DAMAGER" }, PALADIN = { "TANK", "HEALER", "DAMAGER" }, DRUID = { "TANK", "HEALER", "DAMAGER" },
    PRIEST = { "HEALER", "DAMAGER" }, SHAMAN = { "HEALER", "DAMAGER" } }
local DUNGEONS, STYLE = 2, 2 -- the finder's category; "fun, relaxed", which the listing has to name
local INVITE_WAIT, REFUSED, SEARCH_WAIT, LEVELS_UNDER = 65, 900, 3, 2

local function readable(t, ...)
    if type(t) ~= "table" then return false end
    for _, k in ipairs({ ... }) do if ns.Secret(t[k]) then return false end end
    return true
end
local function keyOf(name) return Ambiguate and Ambiguate(name, "none") or name end
local function short(name) return Ambiguate and Ambiguate(name, "short") or name end

---- My role and the dungeons -----------------------------------------------------------------------
function G.Role()
    local can = CAN[ns.Class()] or { "DAMAGER" }
    for _, r in ipairs(can) do if ns.cdb.role == r then return r end end
    local spec = ns.Spec()
    local mine = spec and (spec.tank and "TANK" or spec.kind == "heal" and "HEALER") or "DAMAGER"
    for _, r in ipairs(can) do if r == mine then return r end end
    return "DAMAGER"
end
local function nextRole()
    local can = CAN[ns.Class()] or { "DAMAGER" }
    for i, r in ipairs(can) do if r == G.Role() then ns.cdb.role = can[i % #can + 1] return end end
end

function G.Dungeons()
    local out, level, seen = {}, UnitLevel("player"), {}
    if not (L and L.GetAvailableActivities) then return out end
    local function take(list)
        for _, id in ipairs(list or {}) do
            local a = not seen[id] and L.GetActivityInfoTable(id)
            seen[id] = true
            if a and (a.maxNumPlayers or 5) <= 5 then
                local lo, hi = a.minLevelSuggestion or 0, a.maxLevelSuggestion or 0
                if lo == 0 then lo = a.minLevel or 0 end
                if (lo <= level and (hi == 0 or hi >= level)) or G.picked[id] then
                    out[#out + 1] = { id = id, lo = lo, hi = hi, name = a.fullName ~= "" and a.fullName or a.shortName or "?" }
                end
            end
        end
    end
    take(L.GetAvailableActivities(DUNGEONS))
    take(L.GetAvailableActivities(DUNGEONS, 0))
    for _, g in ipairs(L.GetAvailableActivityGroups and L.GetAvailableActivityGroups(DUNGEONS) or {}) do take(L.GetAvailableActivities(DUNGEONS, g)) end
    table.sort(out, function(a, b)
        if a.lo ~= b.lo then return a.lo > b.lo end
        return a.name < b.name
    end)
    return out
end
local function chosen()
    local ids = {}
    for id in pairs(G.picked) do ids[#ids + 1] = id end
    table.sort(ids)
    return ids
end

---- Who is there ---------------------------------------------------------------------------------------
local function members()
    local t = {}
    for i = 1, 4 do
        local unit = "party" .. i
        if UnitExists(unit) then
            local name = GetUnitName(unit, true)
            if name and not ns.Secret(name) then t[#t + 1] = { key = keyOf(name), unit = unit, name = name } end
        end
    end
    return t
end
-- Open places by role, with and without the invitations on their way. A role with too many
-- people takes a fighter's place.
function G.Open()
    local left, room = { TANK = 1, HEALER = 1, DAMAGER = 3 }, 4
    local function fill(role)
        if not NEED[role] then role = "DAMAGER" end
        left[role] = left[role] - 1
    end
    fill(G.Role())
    for _, m in ipairs(members()) do
        local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(m.unit)
        if ns.Secret(role) or not NEED[role] then role = G.roleOf[m.key] end
        m.role = role
        fill(role)
        room = room - 1
    end
    local free, r = { room = room }, room
    for _, p in pairs(G.pending) do fill(p.role) r = r - 1 end
    for _, role in ipairs(ROLES) do free[role] = math.max(0, left[role]) end
    free.room = math.max(0, r)
    return free, room
end
local function mayInvite() return not IsInGroup() or UnitIsGroupLeader("player") or UnitIsGroupAssistant and UnitIsGroupAssistant("player") end

---- What the search found ------------------------------------------------------------------------------
function G.Read()
    G.found = {}
    local _, ids = L.GetSearchResults()
    local here, level = {}, {}
    for _, m in ipairs(members()) do here[m.key] = true end
    for _, id in ipairs(chosen()) do
        local a = L.GetActivityInfoTable(id)
        level[id] = a and (a.minLevelSuggestion or 0) or 0
    end
    for _, id in ipairs(ids or {}) do
        local r = L.GetSearchResultInfo(id)
        if readable(r, "isDelisted", "hasSelf", "numMembers", "leaderName", "activityIDs", "age") and not r.isDelisted and not r.hasSelf
            and r.numMembers == 1 and r.leaderName then
            local p, key = L.GetSearchResultLeaderInfo(id), keyOf(r.leaderName)
            local fits
            for _, a in ipairs(r.activityIDs or {}) do if G.picked[a] then fits = math.min(fits or 99, level[a]) end end
            if fits and readable(p, "lfgRoles", "level") and p.lfgRoles and not here[key] and not G.pending[key]
                and (G.skip[key] or 0) < GetTime() and ((p.level or 0) == 0 or p.level >= fits - LEVELS_UNDER)
                and not (C_FriendList and C_FriendList.IsIgnored and C_FriendList.IsIgnored(r.leaderName)) then
                G.found[#G.found + 1] = { name = r.leaderName, key = key, age = r.age or 0, level = p.level,
                    friend = (r.numCharFriends or 0) + (r.numBNetFriends or 0) + (r.numGuildMates or 0) > 0,
                    TANK = p.lfgRoles.tank, HEALER = p.lfgRoles.healer, DAMAGER = p.lfgRoles.dps }
            end
        end
    end
    -- Friends first, then who signed up last: that one is surely still there.
    table.sort(G.found, function(a, b)
        if a.friend ~= b.friend then return a.friend end
        if a.age ~= b.age then return a.age < b.age end
        return a.key < b.key
    end)
    G.results = #G.found
end

local check
-- One invitation for each open place, the rare roles first.
function G.Invite()
    if not G.on or ns.paused or InCombatLockdown() or not mayInvite() then return end
    for _, role in ipairs(ROLES) do
        for _, c in ipairs(G.found) do
            local free = G.Open()
            if free[role] <= 0 or free.room <= 0 then break end
            if c[role] and not G.pending[c.key] and (G.skip[c.key] or 0) < GetTime() then
                local p = { role = role, name = c.name, at = GetTime() }
                G.pending[c.key], G.roleOf[c.key] = p, role
                C_PartyInfo.InviteUnit(c.name)
                ns.Print(("зову: %s (%s)"):format(short(c.name), LOW[role]))
                C_Timer.After(INVITE_WAIT, function() if G.pending[c.key] == p then G.Refused(c.key) end end)
            end
        end
    end
    ns.Refresh()
    G.Chip()
end
function G.Refused(key, why)
    local p = G.pending[key]
    if not p then return end
    G.pending[key], G.skip[key] = nil, GetTime() + REFUSED
    ns.Print(short(p.name) .. ": " .. (why or "не ответил"))
    G.Invite()
end

-- The game's own lines tell who said no.
local lines
local function pattern(fmt)
    if type(fmt) ~= "string" then return nil end
    return (fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%d?%$?s", "(.+)"))
end
ns.On("CHAT_MSG_SYSTEM", function(msg)
    if not next(G.pending) or ns.Secret(msg) then return end
    lines = lines or { { pattern(ERR_DECLINE_GROUP_S), "отказ" }, { pattern(ERR_ALREADY_IN_GROUP_S), "уже в группе" },
        { pattern(ERR_BAD_PLAYER_NAME_S), "не в сети" }, { pattern(ERR_IGNORING_YOU_S), "не принимает приглашения" } }
    for _, l in ipairs(lines) do
        local name = l[1] and msg:match(l[1])
        name = name and (name:match("%[(.-)%]") or name)
        if name then
            for key, p in pairs(G.pending) do
                if key == keyOf(name) or short(p.name) == short(name) then return G.Refused(key, l[2]) end
            end
        end
    end
end)

---- The presses ---------------------------------------------------------------------------------------
local function say(text) G.note = text ns.Refresh() end
local function listed() return L.HasActiveEntryInfo and L.HasActiveEntryInfo() or false end

local function list()
    local role = G.Role()
    if not IsInGroup() and C_LFGListRoles and C_LFGListRoles.SetRoles then
        pcall(C_LFGListRoles.SetRoles, { tank = role == "TANK", healer = role == "HEALER", dps = role == "DAMAGER" })
    end
    G.listTries = (G.listTries or 0) + 1
    L.CreateListing({ activityIDs = chosen(), generalPlaystyle = STYLE, newPlayerFriendly = false, voiceMode = 0 })
    say("Объявление выставлено. Нажимай «Искать», пока группа не соберётся")
end
-- One press does one thing: put the listing up, or search.
function G.Press()
    ns.Share.note = nil
    if InCombatLockdown() then return end
    if not L then return end
    if not G.on then return G.Start() end
    if G.done then return G.Stop() end
    if not mayInvite() then return say("Приглашать может только лидер группы") end
    if not listed() and (G.listTries or 0) < 2 then return list() end
    if G.searching and GetTime() - G.searching < 8 then return end
    if GetTime() - (G.searched or 0) < SEARCH_WAIT then return say("Секунду, игра не даёт искать так часто") end
    G.searching, G.searched, G.note = GetTime(), GetTime(), nil
    L.Search(DUNGEONS, 0, 0, nil, false, nil, chosen())
    ns.Refresh()
    G.Chip()
end
function G.Start(v)
    if #chosen() == 0 and v and v.id then G.picked[v.id] = true end
    if #chosen() == 0 then return say("Сначала выбери данж") end
    if not mayInvite() then return say("Приглашать может только лидер группы") end
    G.on, G.done, G.listTries, G.searching, G.searched, G.note = true, nil, 0, nil, nil, nil
    G.found, G.results, G.since = {}, 0, GetTime()
    if listed() then G.listTries = 2 end
    G.Press()
    G.Chip()
    check()
end
-- From a press only: the game may want one to take the listing down.
function G.Stop()
    G.on, G.done, G.searching, G.note = false, nil, nil, nil
    G.pending = {}
    if listed() and L.RemoveListing and (not IsInGroup() or UnitIsGroupLeader("player")) then pcall(L.RemoveListing) end
    ns.Refresh()
    G.Chip()
end
-- For the key under Options > Keybindings and the button on the screen.
function PocketHelper_Search()
    if G.on then return G.Press() end
    ns.OpenOn("Group")
end

function check()
    if not G.on then return end
    for _, m in ipairs(members()) do G.pending[m.key] = nil end
    if IsInGroup() and not mayInvite() then
        ns.Print("ты в чужой группе, поиск остановлен")
        G.on, G.done, G.pending = false, nil, {}
    else
        local _, room = G.Open()
        if room <= 0 and not G.done then
            G.done = true
            ns.Print("|cff60d060группа собрана!|r")
            if PlaySound and SOUNDKIT and SOUNDKIT.READY_CHECK then PlaySound(SOUNDKIT.READY_CHECK, "Master") end
        elseif room > 0 and G.done then
            G.done, G.listTries = nil, 0
            ns.Print("кто-то ушёл, ищу замену: нажми «Искать»")
        end
        if not G.done then G.Invite() end
    end
    ns.Refresh()
    G.Chip()
end
ns.On("GROUP_ROSTER_UPDATE", function() ns.Later("roster", .3, check) end)
ns.On("PARTY_LEADER_CHANGED", function() ns.Later("roster", .3, check) end)
ns.On("PLAYER_REGEN_ENABLED", function() if G.on then ns.Later("roster", .3, check) end end)
ns.On("LFG_LIST_SEARCH_RESULTS_RECEIVED", function()
    if not (G.on and G.searching) then return end
    G.searching = nil
    G.Read()
    G.Invite()
end)
ns.On("LFG_LIST_SEARCH_FAILED", function()
    if G.on and G.searching then
        G.searching = nil
        say("Поиск не ответил, нажми ещё раз")
    end
end)
for _, e in ipairs({ "LFG_LIST_ACTIVE_ENTRY_UPDATE", "LFG_LIST_ENTRY_EXPIRED_TIMEOUT" }) do
    -- The listing went out: the next press puts it up again.
    ns.On(e, function() if G.on and not listed() then G.listTries = 0 end ns.Refresh() end)
end
ns.On("LFG_LIST_AVAILABILITY_UPDATE", function() ns.Refresh() end)

---- The button on the screen while a search runs: a touch is a press ---------------------------------------
local chip
function G.Chip()
    if G.on and not chip then
        chip = CreateFrame("Button", "PocketHelperSearch", UIParent)
        chip:SetSize(ns.Places.list.search.w, 44)
        ns.Places.Add("search", chip)
        chip:SetFrameStrata("DIALOG")
        ns.Places.Look(chip, .93, .74, .36)
        chip.label = chip:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        chip.label:SetPoint("CENTER")
        ns.Places.Font(chip.label, 14)
        chip:SetScript("OnClick", function() G.Press() end)
    end
    if not chip then return end
    chip:SetShown(G.on and not InCombatLockdown() and not (ns.window and ns.window:IsShown()))
    if G.on then
        local _, room = G.Open()
        chip.label:SetText(G.done and "Группа собрана, закрыть" or ("Группа %d/5: искать ещё"):format(5 - room))
    end
end
ns.On("PLAYER_REGEN_DISABLED", function() if chip then chip:Hide() end end)

---- The tab ----------------------------------------------------------------------------------------------
G.title = "Данж"
G.empty = "Для твоего уровня данжей в поиске групп нет."
function G.List()
    local out = {}
    if not G.on then
        for _, d in ipairs(G.Dungeons()) do
            out[#out + 1] = { name = "d" .. d.id, id = d.id, title = d.name, icon = "Interface\\Icons\\INV_Misc_Key_03",
                text = d.lo > 0 and ("%d-%d ур."):format(d.lo, d.hi > 0 and d.hi or 60) or "",
                right = G.picked[d.id] and "|cff60d060выбран|r" or "", detail = "A выбирает данжи (можно несколько), Y начинает поиск. Твоя роль: " .. LOW[G.Role()] .. "." }
        end
        return out
    end
    local free = G.Open()
    out[1] = { name = "me", title = GetUnitName("player", true) or UnitName("player"), text = "ты", right = NAME[G.Role()], icon = ICON[G.Role()] }
    for _, m in ipairs(members()) do
        local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(m.unit)
        if ns.Secret(role) or not NEED[role] then role = G.roleOf[m.key] or "DAMAGER" end
        out[#out + 1] = { name = m.key, title = short(m.name), text = "в группе", right = NAME[role], icon = ICON[role] }
    end
    for key, p in pairs(G.pending) do out[#out + 1] = { name = "p" .. key, title = short(p.name), text = "приглашён, жду ответа", right = NAME[p.role], icon = ICON[p.role], wait = p.at } end
    table.sort(out, function(a, b)
        if (a.wait or 0) ~= (b.wait or 0) then return (a.wait or 0) < (b.wait or 0) end
        if (a.name == "me") ~= (b.name == "me") then return a.name == "me" end
        return a.name < b.name
    end)
    local room = free.room
    for _, r in ipairs(ROLES) do
        for i = 1, free[r] do
            if room > 0 then
                room = room - 1
                out[#out + 1] = { name = "o" .. r .. i, title = "Свободно", text = "ищу", right = NAME[r], icon = ICON[r], dim = true }
            end
        end
    end
    return out
end
function G.Status()
    if G.on and ns.Share.Status() then return ns.Share.Status() end
    if G.note then return G.note end
    if not G.on then
        local n = #chosen()
        return "Роль: " .. LOW[G.Role()] .. (n > 0 and ", выбрано данжей: " .. n or "")
    end
    if G.done then return "Группа собрана" end
    if G.searching then return "Ищу…" end
    if G.searched then return ("Подходящих нашлось: %d. Нажимай «Искать», пока группа не соберётся"):format(G.results) end
    return ""
end
function G.Hints(v)
    if G.on then return { a = G.done and "Готово" or "Искать", x = IsInGroup() and "Раздать задания" or nil, y = not G.done and "Остановить" or nil } end
    return { a = v and (G.picked[v.id] and "Убрать" or "Выбрать") or nil, x = CAN[ns.Class()] and "Моя роль" or nil, y = v and "Начать поиск" or nil }
end
function G.A(v)
    if G.on then return G.Press() end
    if v and v.id then G.picked[v.id] = not G.picked[v.id] or nil G.note = nil ns.Refresh() end
end
-- The quests of the chosen dungeons, also while the group still stands outside.
local function shareChosen()
    local ids = chosen()
    local a = ids[1] and L.GetActivityInfoTable(ids[1])
    if IsInInstance() or not a then return ns.Share.Start() end
    local place = ns.Share.PlaceOf(a.mapID, a.fullName)
    if not place.dungeon then return ns.Share.Start() end
    ns.Share.Start(place)
end
function G.X() if G.on then if IsInGroup() then shareChosen() end return end if not G.on then nextRole() G.note = nil ns.Refresh() end end
function G.Y(v) if G.on then G.Stop() else G.Start(v) end end
