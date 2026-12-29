-- Chat: the block of touch buttons, one under the other (chat, layer, host, reload, our window) the counts of unread messages on the first one, and the note of a whisper while the chat is folded.
-- What the layer and reload buttons do comes from Handheld Takko, HandheldTakko_TouchBars/Layer.lua and Reload.lua,
-- by Andy, GPL-3.0. Layers are switched by LayerAnarchy, by srhinos, through its own functions.
local _, ns = ...
local HG, S = ns.HG, ns.HG.S
local Chat = HG.Chat
local L = HG.Texts{
    enUS = { PART = "Chat and touch buttons", TOUCH = "Touch buttons", CHAT = "Chat", SWAP = "Layer", HOST_ON = "Host", HOST_OFF = "Host",
        RELOAD = "Reload", SETUP = "Setup", AGAIN = "Tap again", WHISPER = "New whisper", FROM = "%s whispers" },
    ruRU = { PART = "Чат и кнопки для пальца", TOUCH = "Кнопки для пальца", CHAT = "Чат", SWAP = "Слой", HOST_ON = "Хост", HOST_OFF = "Хост",
        RELOAD = "Reload", SETUP = "Экран", AGAIN = "Ещё раз", WHISPER = "Личное сообщение", FROM = "%s шепчет" },
}
local W, H, GAP, NOTE, TALL = 52, 52, 3, 8, 52 -- TALL: the note's height
local ORDER = { "chat", "swap", "host", "reload", "setup" }
local PER = 1
local WIDE, HIGH = PER * W + (PER - 1) * GAP, math.ceil(#ORDER / PER) * (H + GAP) - GAP
local column, buttons, note, ticker, armed = nil, {}, nil, nil, 0
local unread = { tell = 0, group = 0 } -- while the chat is folded: whispers, and what the party or raid wrote
local INK = { tell = { .85, .38, .75 }, group = { .2, .5, .95 } } -- the game's own colours of these chats, deeper

---------------------------------------------------------------------------
-- LayerAnarchy, only while it is loaded. Its saved table is read, never written.
local function laThere() return HG.Loaded("LayerAnarchy") and type(LayerAnarchy_Swap) == "function" end
local function hosting()
    local db = LayerAnarchyDB
    return not (type(db) == "table" and type(db.settings) == "table" and db.settings.help == false)
end
-- The word on its own Swap button ("Swap", a countdown), while its box shows
local function swapWord()
    local box = LayerAnarchyBox
    local swap = type(box) == "table" and box.IsShown and box:IsShown() and box.swap
    if type(swap) ~= "table" then return L.SWAP, true end
    local ok, text = pcall(function() return swap.label:GetText() end)
    local ok2, on = pcall(function() return swap:IsEnabled() end)
    text = ok and HG.Str(text) or ""
    if text == "" or text == "Swap" then text = L.SWAP end
    return text, not (ok2 and on == false)
end

---------------------------------------------------------------------------
-- The note: who whispered, in the place of the folded chat. A tap opens the chat.
local function hideNote() if note then note.till = 0 note:Hide() end end
function Chat.Note(title, text)
    if not column then return end
    if not note then
        note = CreateFrame("Button", nil, column)
        note:SetSize(210, TALL)
        S.Flat(note, .7).Edge(S.GOLD)
        note.title = S.Text(note, 13, S.GOLD, true)
        note.title:SetPoint("TOPLEFT", 10, -9)
        note.title:SetPoint("TOPRIGHT", -10, -9)
        note.text = S.Text(note, 12)
        note.text:SetPoint("TOPLEFT", 10, -28)
        note.text:SetPoint("TOPRIGHT", -10, -28)
        for _, fs in ipairs({ note.title, note.text }) do fs:SetJustifyH("LEFT") fs:SetWordWrap(false) end
        note:SetScript("OnClick", function() hideNote() Chat.Set(false) end)
    end
    note:ClearAllPoints()
    note:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 272, -34) -- beside the damage counter, before the arrow
    note.title:SetText(title)
    note.text:SetText(text or "")
    note.till = GetTime() + NOTE
    note:Show()
    C_Timer.After(NOTE + .05, function() if note:IsShown() and GetTime() >= note.till then hideNote() end end)
end
local function onWhisper(text, sender)
    if not Chat.IsFolded() then return end
    unread.tell = unread.tell + 1
    Chat.Paint()
    if not HG.DB("chat").note then return end
    -- in a fight the game may hide who wrote and what
    text, sender = HG.Str(text), HG.Str(sender)
    Chat.Note(sender and L.FROM:format(sender:match("^[^%-]+") or sender) or L.WHISPER, text)
end
HG.On("CHAT_MSG_WHISPER", onWhisper, "chat")
HG.On("CHAT_MSG_BN_WHISPER", onWhisper, "chat")
-- Your own line comes back too: it is no news. With a hidden writer it counts.
local function onGroup(...)
    if not Chat.IsFolded() then return end
    local guid, me = HG.Str((select(12, ...))), UnitGUID and HG.Str(UnitGUID("player"))
    if guid and guid == me then return end
    unread.group = unread.group + 1
    Chat.Paint()
end
for _, e in ipairs({ "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER" }) do HG.On("CHAT_MSG_" .. e, onGroup, "chat") end

---------------------------------------------------------------------------
-- The buttons
local DO = {
    chat = function() HG.ToggleChat() end,
    swap = function() if laThere() then HG.Safe(LayerAnarchy_Swap) end end,
    host = function()
        local cmd = SlashCmdList.LAYERANARCHY
        if type(cmd) == "function" then HG.Safe(cmd, hosting() and "host off" or "host on") end
    end,
    setup = function() if HG.ToggleWindow then HG.ToggleWindow() end end, -- with the pad there is no /pg (Core.lua)
    -- two taps within three seconds, so a stray touch reloads nothing
    reload = function()
        if GetTime() < armed then return ReloadUI() end
        armed = GetTime() + 3
        C_Timer.After(3.05, function() if GetTime() >= armed then Chat.Paint() end end)
    end,
}
local ICON = "Interface\\Icons\\INV_Misc_Note_01" -- only for the list of places: the buttons carry words alone

local function build()
    column = CreateFrame("Frame", "PocketGUITouch", UIParent)
    column:SetSize(WIDE, HIGH)
    column:SetFrameStrata("MEDIUM")
    for _, key in ipairs(ORDER) do
        local b = CreateFrame("Button", nil, column)
        b:SetSize(W, H)
        b:SetHitRectInsets(-6, -8, -GAP / 2, -GAP / 2) -- no tap falls between two of them
        b.box = S.Flat(b, .5)
        b.label = S.Text(b, 13, nil, true)
        b.label:SetPoint("LEFT", 1, 0)
        b.label:SetPoint("RIGHT", -1, 0)
        b.label:SetJustifyH("CENTER")
        b.label:SetWordWrap(true) b.label:SetMaxLines(2) -- "Host off" takes two lines, so the button stays a square
        local light = b:CreateTexture(nil, "HIGHLIGHT")
        light:SetAllPoints()
        light:SetColorTexture(1, 1, 1, .1)
        b:SetScript("OnClick", function() DO[key]() Chat.Paint() end)
        buttons[key] = b
    end
    -- blue at the left: the group, pink at the right: whispers. Round, with the number in it
    for key, at in pairs({ group = "TOPLEFT", tell = "TOPRIGHT" }) do
        local dot = buttons.chat:CreateTexture(nil, "ARTWORK", nil, 3)
        dot:SetTexture(S.MEDIA .. "Round") dot:SetSize(22, 22)
        dot:SetPoint("CENTER", buttons.chat, at, at == "TOPLEFT" and 9 or -9, -7)
        dot:SetVertexColor(unpack(INK[key]))
        local n = S.Text(buttons.chat, 12, { 1, 1, 1 }, true)
        n:SetPoint("CENTER", dot, 0, 0)
        buttons.chat[key] = { dot = dot, n = n }
    end
    HG.Place{ key = "touch", title = L.TOUCH, part = "chat", frame = column, x = 12, y = 758 - HIGH, w = WIDE, h = HIGH, icon = ICON }
end

local function face(b, text, edge, on)
    S.Font(b.label, 13, true)
    b.label:SetText(text)
    local longest = 0 -- one long word goes smaller, never cut
    for word in text:gmatch("%S+") do longest = math.max(longest, #(word:gsub("[\128-\191]", ""))) end
    if longest > 6 then S.Font(b.label, 11, true) elseif longest > 5 then S.Font(b.label, 12, true) end
    b.label:SetTextColor(unpack(on == false and S.MUTED or S.TEXT))
    b.box.Edge(edge or S.EDGE)
end
function Chat.Paint()
    if not column then return end
    local folded, db = Chat.Wants(), HG.DB("chat")
    if not Chat.IsFolded() then unread.tell, unread.group = 0, 0 hideNote() end
    face(buttons.chat, L.CHAT, not folded and S.GOLD, not folded)
    for key, n in pairs(unread) do
        local b = buttons.chat[key]
        b.n:SetText(n > 99 and "99+" or n > 0 and tostring(n) or "")
        b.dot:SetShown(n > 0)
    end
    if unread.tell + unread.group > 0 then buttons.chat.box.Edge(unread.tell > 0 and INK.tell or INK.group) end
    local wait = GetTime() < armed
    face(buttons.reload, wait and L.AGAIN or L.RELOAD, wait and S.WARN)
    face(buttons.setup, L.SETUP)
    local la = laThere()
    if la then
        local word, on = swapWord()
        face(buttons.swap, word, nil, on)
        local h = hosting()
        face(buttons.host, h and L.HOST_ON or L.HOST_OFF, h and S.GOLD, h)
    end
    -- the ones that show stand side by side, row after row
    local n = 0
    for _, key in ipairs(ORDER) do
        local b = buttons[key]
        local show = db.buttons[key] and (la or (key ~= "swap" and key ~= "host"))
        b:SetShown(show)
        if show then
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", (n % PER) * (W + GAP), -math.floor(n / PER) * (H + GAP))
            n = n + 1
        end
    end
end
function Chat.Changed() Chat.Paint() Chat.LookFollow() end

HG.Part{ key = "chat", title = L.PART, clash = { "EllesmereUI", "HandheldTakko_TouchBars" },
    defaults = { folded = false, note = true, buttons = { chat = true, swap = true, host = true, reload = true, setup = true } },
    enable = function(db)
        if not column then build() end
        column:Show()
        Chat.Look() -- first: folding remembers what it finds
        Chat.Start(db)
        Chat.Paint()
        -- LayerAnarchy tells nobody when its countdown moves
        if laThere() and not ticker then ticker = C_Timer.NewTicker(1, Chat.Paint) end
    end,
    disable = function()
        if ticker then ticker:Cancel() ticker = nil end
        Chat.LookOff()
        Chat.Stop()
        Chat.Plain()
        unread.tell, unread.group, armed = 0, 0, 0
        hideNote()
        if column then column:Hide() end
    end,
}
