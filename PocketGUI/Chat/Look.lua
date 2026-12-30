-- The look of the open chat: one dark plate of ours behind the messages and the tabs, the game's borders, tab pictures
-- and side buttons see-through. Text, tabs and the line to type in stay the game's; everything goes back when the part stops.
local _, ns = ...
local HG, S = ns.HG, ns.HG.S
local Chat = HG.Chat
local plate, on, ours = nil, false, false
local was, hooked = {}, setmetatable({}, { __mode = "k" }) -- region -> its alpha

local function hide(r)
    if not r or not r.SetAlpha then return end
    if not was[r] then was[r] = HG.Num(r:GetAlpha()) or 1 end
    if not hooked[r] then
        hooked[r] = true
        -- the game fades its borders in and out: remember what it asked for, stay at nothing
        hooksecurefunc(r, "SetAlpha", function(self, a)
            if not on or ours then return end
            was[self] = HG.Num(a) or was[self]
            ours = true self:SetAlpha(0) ours = false
        end)
    end
    ours = true r:SetAlpha(0) ours = false
end
local BORDER = { "Background", "TopLeftTexture", "BottomLeftTexture", "TopRightTexture", "BottomRightTexture", "LeftTexture", "RightTexture", "BottomTexture", "TopTexture" }
local TAB = { "Left", "Middle", "Right", "ActiveLeft", "ActiveMiddle", "ActiveRight", "HighlightLeft", "HighlightMiddle", "HighlightRight" }
local LINE = { "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight" }
local SIDE = { "ChatFrameMenuButton", "ChatFrameChannelButton", "QuickJoinToastButton" }
local bright, fonts = setmetatable({}, { __mode = "k" }), {}
local mouse = {} -- side button -> it took touches

-- The game keeps its chat 32 from the left edge and 60 from the top, for its own buttons and tabs: ours goes into the corner
local clamp, ourClamp = nil, false -- the insets the game asked for
local corner
function corner(want)
    local f = ChatFrame1
    if not (f.SetClampRectInsets and f.GetClampRectInsets) then return end
    if clamp == nil then
        clamp = { f:GetClampRectInsets() }
        hooksecurefunc(f, "SetClampRectInsets", function(_, ...)
            if ourClamp then return end
            clamp = { ... }
            if on then corner(true) end
        end)
    end
    local l, r, t, b = 0, 0, 0, 0
    if not want then
        l, r, t, b = unpack(clamp, 1, 4)
        l, r, t, b = HG.Num(l) or 0, HG.Num(r) or 0, HG.Num(t) or 0, HG.Num(b) or 0
    end
    ourClamp = true f:SetClampRectInsets(l, r, t, b) ourClamp = false
end
local function strip()
    for i = 1, HG.Num(NUM_CHAT_WINDOWS) or 10 do
        local name = "ChatFrame" .. i
        if _G[name] then
            for _, k in ipairs(BORDER) do hide(_G[name .. k]) hide(_G[name .. "ButtonFrame" .. k]) end
            local tab = _G[name .. "Tab"]
            for _, k in ipairs(tab and TAB or {}) do hide(rawget(tab, k)) end
            if tab then
                if not bright[tab] then
                    bright[tab] = true -- the game dims the names of its tabs until a mouse comes; a pad has none
                    hooksecurefunc(tab, "SetAlpha", function(self, a)
                        a = HG.Num(a)
                        if on and not ours and not Chat.IsFolded() and a and a > 0 and a < .9 then ours = true self:SetAlpha(.9) ours = false end
                    end)
                end
            end
            local f = _G[name]
            if f.GetFont and f.SetFont then
                if not fonts[f] then fonts[f] = { f:GetFont() } end
                f:SetFont(S.FONT, math.floor(14 * S.Grow() + .5), "")
            end
            for _, k in ipairs(LINE) do hide(_G[name .. "EditBox" .. k]) end
        end
    end
    for _, name in ipairs(SIDE) do
        local b = _G[name]
        if b and mouse[b] == nil then
            mouse[b] = b.IsMouseEnabled and b:IsMouseEnabled() and true or false
            b:EnableMouse(false)
        end
        hide(b)
    end
end
local function build()
    plate = CreateFrame("Frame", nil, UIParent)
    plate:SetFrameStrata("BACKGROUND") plate:SetFrameLevel(0)
    plate:SetPoint("TOPLEFT", ChatFrame1, "TOPLEFT", -6, 26) plate:SetPoint("BOTTOMRIGHT", ChatFrame1, "BOTTOMRIGHT", 6, -1)
    S.Flat(plate, .6)
    local line = plate:CreateTexture(nil, "BORDER") -- between the tabs and the messages
    line:SetPoint("TOPLEFT", 6, -25) line:SetPoint("TOPRIGHT", -6, -25) line:SetHeight(1)
    line:SetColorTexture(1, 1, 1, .12)
    local e = ChatFrame1.editBox
    if e then
        local b = CreateFrame("Frame", nil, e)
        b:SetPoint("TOPLEFT", plate, "BOTTOMLEFT", 0, -3) b:SetPoint("TOPRIGHT", plate, "BOTTOMRIGHT", 0, -3) b:SetHeight(26) -- as wide as the chat
        b:SetFrameLevel(math.max(0, (HG.Num(e:GetFrameLevel()) or 1) - 1))
        S.Flat(b, .75).Edge(S.GOLD)
        plate.line = b
        -- it shows while the player types, else the line would lie empty under the chat
        e:HookScript("OnEditFocusGained", function() b:SetShown(on) end)
        e:HookScript("OnEditFocusLost", function() b:Hide() end)
    end
end

-- the ground comes with a message and goes ten seconds later; the words themselves fade as the player set it
local last = 0
local function wake()
    if not plate then return end
    last = GetTime()
    plate:SetAlpha(1)
    C_Timer.After(10.1, function() if GetTime() - last >= 10 then plate:SetAlpha(.6) end end)
end
function Chat.Look()
    if not ChatFrame1 then return end
    if not plate then build() hooksecurefunc(ChatFrame1, "AddMessage", wake) end
    on = true
    wake()
    corner(true)
    strip()
    Chat.LookFollow()
end
function Chat.LookFollow()
    if not plate then return end
    plate:SetShown(on and not Chat.IsFolded())
    if plate.line and not (on and plate.line:GetParent() and plate.line:GetParent().HasFocus and plate.line:GetParent():HasFocus()) then plate.line:Hide() end
end
function Chat.LookOff() on = false end -- before the chat is given back, so its tabs get their own alpha
function Chat.Plain()
    on = false
    if clamp then corner(false) end
    for r, a in pairs(was) do was[r] = nil r:SetAlpha(a) end
    for b, took in pairs(mouse) do mouse[b] = nil b:EnableMouse(took) end
    for f, was in pairs(fonts) do fonts[f] = nil if was[1] then f:SetFont(was[1], was[2] or 14, was[3] or "") end end
    Chat.LookFollow()
end
-- a whisper window of its own comes later
HG.On("UPDATE_CHAT_WINDOWS", function() if on then C_Timer.After(0, function() if on then strip() end end) end end, "chat")
