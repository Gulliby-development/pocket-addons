-- Chat: folds the game's own chat away and gives it back.
-- The way it folds (alpha and mouse only, never Hide or SetPoint, open while the player types) comes from
-- Handheld Takko, HandheldTakko_TouchBars/Chat.lua, by Andy, GPL-3.0. Written anew: no field is ever set on a game frame.
local _, ns = ...
local HG = ns.HG
local Chat = {}
HG.Chat = Chat

-- What we know about the game's frames lives here, never on the frames
local keep = {}                                    -- frame -> { alpha, click, motion, wheel } while it is folded
local hooked = setmetatable({}, { __mode = "k" })
local folded, typing, ours, hookedChat = false, false, false, false
local function mute(f, m)
    if f.SetMouseClickEnabled then
        f:SetMouseClickEnabled(m and m.click or false)
        f:SetMouseMotionEnabled(m and m.motion or false)
    else
        f:EnableMouse(m and m.click or false)
    end
    f:EnableMouseWheel(m and m.wheel or false)
end
-- A protected frame is left alone in a fight (none of the chat's is one today)
local function free(f) return not (InCombatLockdown() and f.IsProtected and f:IsProtected()) end

local function hookAlpha(f)
    if hooked[f] then return end
    hooked[f] = true
    -- The game fades the chat in and out by itself: remember what it asked for, stay at nothing
    hooksecurefunc(f, "SetAlpha", function(self, a)
        local k = keep[self]
        if ours or not k or not k.fade then return end
        k.alpha = HG.Num(a) or k.alpha
        ours = true
        self:SetAlpha(0)
        ours = false
    end)
end

local function hideOne(f, fade, box)
    if not f or keep[f] or not f.EnableMouse or not free(f) then return end
    local click = f.IsMouseClickEnabled and f:IsMouseClickEnabled()
    if click == nil and f.IsMouseEnabled then click = f:IsMouseEnabled() end
    local k = { fade = fade, click = click and true or false, wheel = f.IsMouseWheelEnabled and f:IsMouseWheelEnabled() and true or false,
        motion = f.IsMouseMotionEnabled and f:IsMouseMotionEnabled() and true or false }
    if fade or box then
        k.alpha = HG.Num(f:GetAlpha()) or 1
        if fade then hookAlpha(f) end
        ours = true
        f:SetAlpha(0)
        ours = false
    end
    keep[f] = k
    mute(f)
end
-- A child of a faded frame cannot be seen, but it would still take a tap
local function hideTree(f, skip, depth)
    if not f.GetChildren then return end
    for _, c in ipairs({ f:GetChildren() }) do
        if c ~= skip then
            hideOne(c)
            if depth < 4 then hideTree(c, skip, depth + 1) end
        end
    end
end

local BUTTONS = { "GeneralDockManager", "ChatFrameMenuButton", "ChatFrameChannelButton", "ChatFrameToggleVoiceDeafenButton",
    "ChatFrameToggleVoiceMuteButton", "QuickJoinToastButton" }
local function hideAll()
    local dock = GENERAL_CHAT_DOCK
    local list = dock and type(dock.DOCKED_CHAT_FRAMES) == "table" and dock.DOCKED_CHAT_FRAMES or { ChatFrame1 }
    for _, f in ipairs(list) do
        local name, box = f:GetName(), f.editBox
        hideOne(f, true)
        for _, more in ipairs({ _G[name .. "Tab"] or false, f.buttonFrame or false }) do
            if more then hideOne(more, true) hideTree(more, box, 1) end
        end
        hideTree(f, box, 1)
        if box then hideOne(box, false, true) end
    end
    for _, name in ipairs(BUTTONS) do
        local f = _G[name]
        if f then hideOne(f, true) hideTree(f, nil, 1) end
    end
end
local function showAll()
    ours = true
    for f, k in pairs(keep) do
        if free(f) then
            if k.alpha then f:SetAlpha(k.alpha) end
            mute(f, k)
            keep[f] = nil
        end
    end
    ours = false
end

-- Folded is what the player wants; while they type the chat is open all the same
local function sync()
    if folded and not typing then hideAll() else showAll() end
    if Chat.Changed then Chat.Changed() end
end
function Chat.IsFolded() return folded and not typing end
function Chat.Wants() return folded end
function Chat.Set(on)
    folded = on and true or false
    local db = HG.DB("chat")
    if db then db.folded = folded end
    if folded then typing = false end
    sync()
end
-- Also for a key or another part
function HG.ToggleChat() if HG.State("chat") == "on" and HG.parts.chat.running then Chat.Set(not folded) end end

local function active() return ChatFrameUtil and ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow() ~= nil end
local function onType()
    if not HG.parts.chat.running or not folded or typing or not active() then return end
    typing = true
    sync()
end
local function onTyped()
    if not typing then return end
    -- a moment later: the next line may be opened at once
    C_Timer.After(.3, function()
        if typing and not active() then typing = false sync() end
    end)
end

-- The game redraws its tabs when a window joins the dock (a whisper window): hide the new one too
local again
local function later()
    if again or not Chat.IsFolded() then return end
    again = true
    C_Timer.After(0, function() again = nil if HG.parts.chat.running and Chat.IsFolded() then sync() end end)
end

function Chat.Start(db)
    if not hookedChat then
        hookedChat = true
        if ChatFrameUtil and ChatFrameUtil.ActivateChat then
            hooksecurefunc(ChatFrameUtil, "ActivateChat", onType)
            hooksecurefunc(ChatFrameUtil, "DeactivateChat", onTyped)
        end
        if FCF_DockUpdate then hooksecurefunc("FCF_DockUpdate", later) end
    end
    folded, typing = db.folded, false
    HG.chatFolded = Chat.IsFolded
    ChatFold_IsFolded = Chat.IsFolded -- the name Pocket Neats and Takko's addons know
    sync()
end
function Chat.Stop()
    typing, folded = false, false -- db.folded stays for the next time
    showAll()
    HG.chatFolded = nil
    if ChatFold_IsFolded == Chat.IsFolded then ChatFold_IsFolded = nil end
end
HG.On("UPDATE_CHAT_WINDOWS", later, "chat")
HG.On("UPDATE_FLOATING_CHAT_WINDOWS", later, "chat")
HG.On("PLAYER_ENTERING_WORLD", later, "chat")
