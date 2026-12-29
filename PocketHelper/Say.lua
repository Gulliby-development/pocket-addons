local _, ns = ...
-- Says ready phrases without typing: to the last who whispered, the target, the group and so on.
-- Whispers, group and guild go out at the press. The game refuses say, yell and the trade channel
-- from an addon (and everything while it locks the chat): those run the game's own chat command from
-- a secure button (ns.PlaceTap), by a finger or by A. Never open the chat box from here: an addon that
-- does leaves its mark on it, the gamepad mode reads it, and the pad's buttons are dead until /reload.

local S = { section = 1 }
ns.Say = S
local CHANNELS = { "REPLY", "TARGET", "GROUP", "GUILD", "SAY", "YELL", "TRADE" }
local NAME = { REPLY = "Last whisper", TARGET = "Target", GROUP = "Party", GUILD = "Guild", SAY = "Say", YELL = "Yell", TRADE = "Trade" }
local ABOUT = { REPLY = "ответ тому, кто писал последним", TARGET = "личное сообщение цели", GROUP = "твоей группе", GUILD = "гильдии", SAY = "вслух, слышат рядом", YELL = "крик, слышно далеко", TRADE = "общий канал" }
local PICTURE = { REPLY = "INV_Letter_15", TARGET = "Ability_Hunter_SniperShot", GROUP = "INV_Misc_GroupLooking", GUILD = "INV_Misc_TabardPVP_01", SAY = "INV_Misc_Note_01", YELL = "Ability_Warrior_BattleShout", TRADE = "INV_Misc_Coin_02" }
local SLASH = { SAY = "/s ", YELL = "/y ", TRADE = "/2 " }
local last -- the name of who whispered last
local asking -- the phrase whose channel is being chosen

local function groupKind()
    if IsInGroup(LE_PARTY_CATEGORY_INSTANCE or 2) and not IsInGroup(LE_PARTY_CATEGORY_HOME or 1) then return "INSTANCE_CHAT" end
    return IsInRaid and IsInRaid() and "RAID" or "PARTY"
end
local function targetName()
    if not UnitExists("target") or not UnitIsPlayer("target") or UnitIsUnit("target", "player") then return nil end
    local name = GetUnitName("target", true)
    return name and not ns.Secret(name) and name or nil
end
-- The kind for the game and the name it goes to, or nil when the channel is not there now.
function S.Route(to)
    if to == "REPLY" then if last then return "WHISPER", last end
    elseif to == "TARGET" then local n = targetName() if n then return "WHISPER", n end
    elseif to == "GROUP" then if IsInGroup() then return groupKind() end
    elseif to == "GUILD" then if IsInGuild and IsInGuild() then return "GUILD" end
    elseif to == "TRADE" then
        local id, name = GetChannelName(2)
        if id and id > 0 then return "BOX", name end
    else return "BOX" end
end

---- The phrases ---------------------------------------------------------------------------------------
local function sections()
    local out = {}
    for _, p in ipairs(ns.Phrases) do out[#out + 1] = p end
    out[#out + 1] = { key = "own", name = "Свои", to = "GROUP", own = true }
    return out
end
local function section()
    local all = sections()
    if not all[S.section] then S.section = 1 end
    return all[S.section], #all
end
-- The channel of this section: the player's pick, else its own, else the first that is there.
function S.Channel()
    local s = section()
    local pick = ns.db.sayTo[s.key]
    if SLASH[pick] or NAME[pick] then if S.Route(pick) then return pick end end
    if S.Route(s.to) then return s.to end
    for _, c in ipairs(CHANNELS) do if S.Route(c) then return c end end
end
function S.Text(p)
    if type(p) == "string" then return p end
    return (p[3]:gsub("{zone}", function() return GetRealZoneText() or "?" end))
end

---- Sending -----------------------------------------------------------------------------------------------
local sentAt, sentWhat = 0, nil
local function locked() return C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() or false end
local function note(text) S.note = text ns.Refresh() end
-- The game's own command for a place, when an addon may not speak there itself.
local function command(to)
    local kind, name = S.Route(to)
    if not kind then return nil end
    if kind == "BOX" then return SLASH[to] end
    if not locked() then return nil end
    return kind == "WHISPER" and "/w " .. name .. " " or kind == "GUILD" and "/g " or kind == "RAID" and "/ra " or kind == "PARTY" and "/p " or "/i "
end
function S.Send(p, to)
    local kind, name = S.Route(to)
    if not kind then return note("Сюда сейчас написать нельзя") end
    if command(to) then return note("Нажми кнопку «Отправить» ещё раз") end
    ns.db.sayTo[section().key] = to
    local text = S.Text(p)
    -- A nervous thumb: the same words twice at once are one message.
    if sentWhat == text .. to and GetTime() - sentAt < 3 then return end
    sentWhat, sentAt = text .. to, GetTime()
    C_ChatInfo.SendChatMessage(text, kind, nil, name)
    note("Отправлено: " .. NAME[to] .. (name and " (" .. name .. ")" or ""))
end

ns.On("CHAT_MSG_WHISPER", function(_, who)
    if ns.Secret(who) or type(who) ~= "string" or who == "" then return end
    last = who
    ns.Refresh()
end)
-- By itself, when the player asked for it: once to each in half an hour.
local answered = {}
ns.On("CHAT_MSG_WHISPER", function(text, who, _, _, _, flag)
    if not last or ns.Secret(who) or last ~= who or flag == "GM" or not ns.Does("reply") or locked() then return end
    if answered[who] and GetTime() - answered[who] < 1800 then return end
    answered[who] = GetTime()
    C_Timer.After(2, function()
        if not locked() then C_ChatInfo.SendChatMessage(ns.Phrases[1][1][3], "WHISPER", nil, who) end
    end)
end)

---- Own phrases: written in our own box, taken off in the list of places; /ph + text, /ph - number do it too -------------------------------------------------------------------
function S.Add(text)
    text = strtrim(text)
    if text == "" then return ns.Print("фраза пустая") end
    if #text > 240 then return ns.Print("слишком длинно для одного сообщения") end
    table.insert(ns.db.phrases, text)
    ns.Print("фраза добавлена в раздел «Свои», номер " .. #ns.db.phrases)
    ns.Refresh()
end
function S.Remove(n)
    n = tonumber(n)
    if not n or not ns.db.phrases[n] then return ns.Print("такой фразы нет") end
    ns.Print("фраза убрана: " .. table.remove(ns.db.phrases, n))
    ns.Refresh()
end

-- A line of our own to write in: the game's popups and chat box stay out of it.
local writer
function S.Write()
    if not writer then
        writer = CreateFrame("Frame", "PocketHelperWriter", ns.window)
        writer:SetFrameStrata("TOOLTIP")
        writer:SetSize(560, 104)
        writer:SetPoint("TOP", 0, -8)
        writer:EnableMouse(true)
        local back = writer:CreateTexture(nil, "BACKGROUND")
        back:SetAllPoints()
        back:SetColorTexture(.06, .05, .04, 1)
        local label = writer:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        label:SetPoint("TOPLEFT", 14, -10)
        label:SetText("Текст фразы, до 240 знаков (русских вдвое меньше)")
        local e = CreateFrame("EditBox", nil, writer)
        writer.edit = e
        e:SetAutoFocus(false)
        e:SetFontObject("GameFontHighlightLarge")
        e:SetSize(400, 44)
        e:SetPoint("BOTTOMLEFT", 14, 10)
        e:SetTextInsets(8, 8, 0, 0)
        e:SetMaxBytes(241)
        local field = e:CreateTexture(nil, "BACKGROUND")
        field:SetAllPoints()
        field:SetColorTexture(.2, .17, .13, 1)
        local function done()
            local text = strtrim(e:GetText() or "")
            writer:Hide()
            if text ~= "" then S.Add(text) end
        end
        e:SetScript("OnEnterPressed", done)
        e:SetScript("OnEscapePressed", function() writer:Hide() end)
        local ok = CreateFrame("Button", nil, writer)
        ok:SetSize(120, 44)
        ok:SetPoint("BOTTOMRIGHT", -14, 10)
        local face = ok:CreateTexture(nil, "BACKGROUND")
        face:SetAllPoints()
        face:SetColorTexture(.2, .17, .13, 1)
        local word = ok:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
        word:SetPoint("CENTER")
        word:SetText("Готово")
        ok:SetScript("OnClick", done)
        writer:SetScript("OnHide", function(self) e:ClearFocus() self:Hide() end)
        writer.Done = done
    end
    writer.edit:SetText("")
    writer:Show()
    writer.edit:SetFocus()
end
-- The pad while the line shows: A keeps it, B leaves it. True: the press was the line's.
function S.Writing(what)
    if not (writer and writer:IsShown()) then return false end
    if what == "a" then writer.Done() elseif what == "b" then writer:Hide() end
    return true
end

---- The tab ---------------------------------------------------------------------------------------------------
S.title, S.empty = "Сказать", ""
local ICONS = { answer = "INV_Letter_15", group = "INV_Misc_GroupLooking", portal = "Spell_Arcane_PortalUnderCity", ask = "INV_Misc_GroupNeedMore", own = "INV_Misc_Note_01" }
local I = "Interface\\Icons\\"
local function there(to)
    local _, name = S.Route(to)
    if to == "TRADE" then return name or NAME[to] end
    return NAME[to] .. ((to == "REPLY" or to == "TARGET") and name and ": " .. name or "")
end
-- The second step: where to say it. The place used last in this section stands first.
local function places()
    local text, first, out = S.Text(asking.phrase), S.Channel(), {}
    local function add(to)
        if not S.Route(to) then return end
        out[#out + 1] = { name = "to" .. to, to = to, icon = I .. PICTURE[to], title = there(to), text = ABOUT[to], say = text,
            detail = "|cff9a9a9aСкажу:|r " .. text .. (command(to) and "\n|cffffd100Отправит кнопка A или палец по кнопке внизу.|r" or "") }
    end
    if first then add(first) end
    for _, c in ipairs(CHANNELS) do if c ~= first then add(c) end end
    if type(asking.phrase) == "string" then
        out[#out + 1] = { name = "drop", drop = true, icon = I .. "INV_Misc_Bag_10_Black", title = "Убрать эту фразу", text = "", detail = text }
    end
    return out
end
function S.List()
    if asking then return places() end
    local s, count = section()
    local out = { { name = "section", icon = I .. ICONS[s.key], title = "|cffedbd5cРаздел: " .. s.name .. "|r", right = S.section .. " из " .. count,
        text = "следующий: A", detail = "Крестовина влево и вправо тоже листает разделы. Свои фразы живут в последнем разделе." } }
    if s.own then
        out[2] = { name = "write", write = true, icon = I .. ICONS.own, title = "Написать свою фразу", text = "", detail = "Откроется строка для текста. Убрать фразу можно там, где выбираешь, куда её сказать." }
    end
    local side = UnitFactionGroup and UnitFactionGroup("player")
    for i, p in ipairs(s.own and ns.db.phrases or s) do
        local own = type(p) == "string"
        if own or not p.side or p.side == side then
            local text = S.Text(p)
            out[#out + 1] = { name = s.key .. i, phrase = p, title = own and p or p[1], text = own and "номер " .. i or "", say = text, detail = "|cff9a9a9aСкажу:|r " .. text }
        end
    end
    return out
end
-- What a tap on the button has to run, for a channel only the player may speak in.
function S.Macro(v)
    local c = v and v.to and command(v.to)
    return c and c .. v.say or nil
end
function S.Tapped(v)
    if not asking then return end
    if v and v.to then ns.db.sayTo[section().key] = v.to end
    local was = asking
    asking = nil
    ns.ChooseRow(was.name)
    note("Отправлено")
end
function S.Status()
    if asking then return "Куда сказать?" end
    return S.note or ""
end
function S.Hints(v)
    if asking then return { a = v and v.drop and "Убрать" or "Отправить", b = "Назад" } end
    local quick = v and v.phrase and S.Channel()
    return { a = v and (v.phrase and "Куда сказать" or v.write and "Написать" or "Другой раздел") or nil, x = quick and "Сразу: " .. NAME[quick] or nil }
end
function S.Side(by)
    if asking then return end
    local _, count = section()
    S.section, S.note = (S.section - 1 + by) % count + 1, nil
    ns.Refresh()
end
function S.A(v)
    if not v then return end
    S.note = nil
    if v.write then return S.Write() end
    if asking and v.drop then
        local was = asking
        asking = nil
        ns.ChooseRow(nil)
        for i, p in ipairs(ns.db.phrases) do if p == was.phrase then return S.Remove(i) end end
        return
    end
    if asking then
        if command(v.to) then return S.Send(asking.phrase, v.to) end -- the secure button's work
        local was = asking
        asking = nil
        ns.ChooseRow(was.name)
        return S.Send(was.phrase, v.to)
    end
    if not v.phrase then return S.Side(1) end
    asking = { phrase = v.phrase, name = v.name }
    ns.ChooseRow(nil)
    ns.Refresh()
end
-- The same place as last time, without the question.
function S.X(v)
    if asking or not (v and v.phrase) then return end
    S.note = nil
    local to = S.Channel()
    if not to then return end
    if not command(to) then return S.Send(v.phrase, to) end
    -- Only the secure button may say it there: that place stands first, one more press sends.
    asking = { phrase = v.phrase, name = v.name }
    ns.ChooseRow(nil)
    ns.Refresh()
end
-- B goes one step back first.
function S.Back()
    if not asking then return false end
    ns.ChooseRow(asking.name)
    asking = nil
    ns.Refresh()
    return true
end
function S.Shown() asking, S.note = nil, nil end
