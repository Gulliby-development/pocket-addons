-- Tests of the part "chat", owned by its thread. W is the fake client, W.Load() starts the addon.
local W, test, same = ...

-- The game's chat: a dock with two windows, their tabs, buttons and edit boxes
local active, folder
local function mouse(f, on)
    f.click, f.motion, f.wheel = on, on, on
    f.IsMouseClickEnabled = function(s) return s.click end f.SetMouseClickEnabled = function(s, v) s.click = v end
    f.IsMouseMotionEnabled = function(s) return s.motion end f.SetMouseMotionEnabled = function(s, v) s.motion = v end
    f.IsMouseWheelEnabled = function(s) return s.wheel end f.EnableMouseWheel = function(s, v) s.wheel = v end
    f.kids = {}
    f.GetChildren = function(s) return unpack(s.kids) end
    return f
end
local function window(i)
    local name = "ChatFrame" .. i
    local f = mouse(CreateFrame("Frame", name), false)
    f.GetName = function() return name end
    f.editBox, f.buttonFrame = mouse(CreateFrame("EditBox"), true), mouse(CreateFrame("Frame"), true)
    f.editBox.alpha, f.buttonFrame.alpha = .35, .2
    f.scroll = mouse(CreateFrame("Button"), true)
    f.kids = { f.editBox, f.buttonFrame, f.scroll }
    mouse(CreateFrame("Button", name .. "Tab"), true).alpha = .4
    return f
end
local function game()
    active = nil
    GENERAL_CHAT_DOCK = { DOCKED_CHAT_FRAMES = { window(1), window(2) } }
    mouse(CreateFrame("Frame", "GeneralDockManager"), false)
    mouse(CreateFrame("Button", "ChatFrameMenuButton"), true)
    ChatFrameUtil = { GetActiveWindow = function() return active end, ActivateChat = function(b) active = b b:SetAlpha(1) end,
        DeactivateChat = function(b) active = nil b:SetAlpha(.35) end }
    FCF_DockUpdate = function() end
    ReloadUI = function() W.reloaded = true end
end
local function start(db) W.reloaded = nil local HG = W.Load(db, game) return HG, HG.Chat end
local function tap(key)
    local n = ({ chat = 1, swap = 2, host = 3, reload = 4 })[key]
    local at = 0
    for i, f in ipairs(W.frames) do if f == PocketGUITouch then at = i end end
    local b = W.frames[at + n]
    b.scripts.OnClick(b)
    return b
end
local function open(what)
    same(ChatFrame1.alpha, 1, what) same(ChatFrame1Tab.alpha, (what == "open again" or what == "a fight") and .9 or .4, what) same(ChatFrame1.buttonFrame.alpha, .2, what)
    same(ChatFrame1.editBox.alpha, .35, what) same(ChatFrame1Tab.click, true, what) same(ChatFrame1.scroll.click, true, what)
    same(ChatFrame1.scroll.wheel, true, what) same(ChatFrame1.click, false, what .. ": was off before") same(ChatFrameMenuButton.click, true, what)
end
local function shut(what)
    for _, f in ipairs({ ChatFrame1, ChatFrame2, ChatFrame1Tab, ChatFrame1.buttonFrame, ChatFrame1.editBox, ChatFrameMenuButton }) do
        same(f.alpha, 0, what) same(f.click, false, what)
    end
    same(ChatFrame1.scroll.click, false, what) same(ChatFrame1.scroll.wheel, false, what)
    same(ChatFrame1.shown, true, what .. ": never hidden")
end

test("chat: folds by alpha and mouse, gives everything back", function()
    local HG, Chat = start()
    open("at first") same(PocketGUI.ChatFolded(), false) same(ChatFold_IsFolded(), false)
    tap("chat") shut("folded") same(PocketGUI.ChatFolded(), true) same(ChatFold_IsFolded(), true)
    ChatFrame1Tab:SetAlpha(1) same(ChatFrame1Tab.alpha, 0, "the game's own fade")
    ChatFrame1Tab:SetAlpha(.4)
    tap("chat") open("open again") same(PocketGUI.ChatFolded(), false)
    ChatFrame1Tab:SetAlpha(.9) same(ChatFrame1Tab.alpha, .9, "not ours while open")
end)
test("chat: in a fight", function()
    local HG = start()
    W.Fire("PLAYER_REGEN_DISABLED")
    tap("chat") shut("a fight") tap("chat") open("a fight") tap("chat")
    W.Fire("PLAYER_REGEN_ENABLED") shut("after it")
end)
test("chat: open while the player types", function()
    start({ parts = { chat = { folded = true } } })
    shut("from the save")
    ChatFrameUtil.ActivateChat(ChatFrame1.editBox)
    same(ChatFrame1.alpha, 1) same(PocketGUI.ChatFolded(), false) same(ChatFrame1.editBox.click, true)
    ChatFrameUtil.DeactivateChat(ChatFrame1.editBox) ChatFrameUtil.ActivateChat(ChatFrame1.editBox)
    W.Run(.5) same(ChatFrame1.alpha, 1, "still typing")
    ChatFrameUtil.DeactivateChat(ChatFrame1.editBox) W.Run(.5) shut("after the line")
    same(PocketGUIDB.parts.chat.folded, true)
end)
test("chat: a window that joins later folds too", function()
    start({ parts = { chat = { folded = true } } })
    table.insert(GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES, window(3))
    FCF_DockUpdate() W.Run(.2) same(ChatFrame3.alpha, 0) same(ChatFrame3Tab.click, false)
end)
test("chat: switched off and on", function()
    local HG = start({ parts = { chat = { folded = true } } })
    HG.SetPart("chat", false) open("off") same(PocketGUI.ChatFolded(), nil) same(ChatFold_IsFolded, nil) same(PocketGUITouch.shown, false)
    ChatFrame1.editBox.alpha = .35
    ChatFrameUtil.ActivateChat(ChatFrame1.editBox) ChatFrameUtil.DeactivateChat(ChatFrame1.editBox) FCF_DockUpdate() W.Fire("CHAT_MSG_WHISPER", "a", "b") W.Run(1)
    open("stays off") HG.ToggleChat() open("stays off")
    HG.SetPart("chat", true) shut("on again") same(PocketGUITouch.shown, true)
end)
test("chat: whispers, also hidden ones", function()
    local HG, Chat = start({ parts = { chat = { folded = true } } })
    local seen
    local real = Chat.Note
    Chat.Note = function(a, b) seen = a .. "/" .. tostring(b) real(a, b) end
    W.Fire("CHAT_MSG_WHISPER", "привет", "Anna Frost-Realm") same(seen, "Anna Frost шепчет/привет")
    W.Fire("PLAYER_REGEN_DISABLED")
    W.Fire("CHAT_MSG_WHISPER", W.Hide("x"), W.Hide("y")) same(seen, "Личное сообщение/nil")
    W.Fire("PLAYER_REGEN_ENABLED")
    local b = tap("chat") same(b.tell.n.text, "", "read") same(b.tell.dot.shown, false)
    seen = nil W.Fire("CHAT_MSG_WHISPER", "a", "b") same(seen, nil, "the open chat shows it itself")
    tap("chat") HG.DB("chat").note = false W.Fire("CHAT_MSG_WHISPER", "a", "b") same(seen, nil) same(b.tell.n.text, "1") same(b.tell.dot.shown, true)
end)
test("chat: the group's unread messages have a count of their own", function()
    local HG = start({ parts = { chat = { folded = true } } })
    local old = UnitGUID UnitGUID = function() return "Player-1" end
    local function say(e, guid) W.Fire("CHAT_MSG_" .. e, "a", "b", 0, 0, 0, 0, 0, 0, 0, 0, 0, guid) end
    say("PARTY", "Player-2") say("PARTY_LEADER", W.Hide("x")) say("PARTY", "Player-1") say("RAID", "Player-3")
    W.Fire("CHAT_MSG_WHISPER", "a", "b")
    local b = tap("reload") b = nil
    local c for i, f in ipairs(W.frames) do if f == PocketGUITouch then c = W.frames[i + 1] end end
    same(c.group.n.text, "3", "not your own") same(c.group.dot.shown, true) same(c.tell.n.text, "1")
    tap("chat") same(c.group.n.text, "") same(c.group.dot.shown, false) say("PARTY", "Player-2") same(c.group.n.text, "", "the open chat shows it")
    UnitGUID = old
end)
test("chat: a whisper's note goes by itself", function()
    local HG, Chat = start({ parts = { chat = { folded = true } } })
    Chat.Note("a", "b") local n = W.frames[#W.frames] same(n.shown, true)
    W.Run(5) Chat.Note("c", "d") W.Run(5) same(n.shown, true, "the newer one") W.Run(4) same(n.shown, false)
    Chat.Note("a", "b") n.scripts.OnClick(n) same(PocketGUI.ChatFolded(), false) same(n.shown, false)
end)
test("chat: reload takes two taps", function()
    start()
    local b = tap("reload") same(W.reloaded, nil) same(b.label.text, "Ещё раз")
    W.Run(4) same(b.label.text, "Reload") tap("reload") same(W.reloaded, nil, "too late")
    tap("reload") same(W.reloaded, true)
end)
test("chat: LayerAnarchy's buttons only with it", function()
    start()
    local b = tap("swap") same(b.shown, false)
    W.addons.LayerAnarchy = true
    local did = {}
    LayerAnarchy_Swap = function() did[#did + 1] = "swap" end
    LayerAnarchyDB = { settings = {} }
    SlashCmdList.LAYERANARCHY = function(t) did[#did + 1] = t LayerAnarchyDB.settings.help = t == "host on" end
    start()
    tap("swap") tap("host") b = tap("host") same(table.concat(did, ","), "swap,host off,host on") same(b.label.text, "Хост")
    LayerAnarchyDB = 5 W.Run(2)
    LayerAnarchyBox = { IsShown = function() return true end, swap = { label = { GetText = function() return "12s" end }, IsEnabled = function() return false end } }
    W.Run(2) same(tap("swap").label.text, "12s")
    LayerAnarchyBox, LayerAnarchyDB, LayerAnarchy_Swap, SlashCmdList.LAYERANARCHY, W.addons.LayerAnarchy = nil
end)
test("chat: broken saves, no chat at all, EllesmereUI", function()
    for _, db in ipairs({ { folded = 5, buttons = 7, note = "x" }, { buttons = { chat = 1 } } }) do start({ parts = { chat = db } }) open("broken save") end
    local HG = W.Load({ parts = { chat = { folded = true } } }, function() game() GENERAL_CHAT_DOCK, ChatFrame1, ChatFrameUtil, FCF_DockUpdate = nil end)
    same(HG.State("chat"), "on")
    W.addons.EllesmereUI = true
    HG = start({ parts = { chat = { folded = true } } }) same(HG.State("chat"), "clash") open("stands back") same(PocketGUI.ChatFolded(), nil)
    W.addons.EllesmereUI = nil
end)

test("chat: a plate of ours behind the open chat, the game's side buttons back when the part stops", function()
    local HG = W.Load().HG or W.ns.HG
    same(type(HG.Chat.Look), "function")
    HG.Chat.LookFollow() HG.Chat.Plain() HG.Chat.Look()
end)
test("chat: the game's clamp gives way, so it reaches the corner, and comes back", function()
    local function clamp(f) f.SetClampRectInsets = function(s, ...) s.clamp = { ... } end f.GetClampRectInsets = function(s) return unpack(s.clamp) end end
    local HG = W.Load(nil, function() game() clamp(ChatFrame1) ChatFrame1.clamp = { -32, 32, 60, -38 } end)
    local function now() return table.concat(ChatFrame1.clamp, " ") end
    same(now(), "0 0 0 0")
    ChatFrame1:SetClampRectInsets(-35, 35, 38, -50) same(now(), "0 0 0 0", "the game asks again")
    HG.SetPart("chat", false) same(now(), "-35 35 38 -50", "what the game asked for last")
    ChatFrame1:SetClampRectInsets(-1, 1, 2, -2) same(now(), "-1 1 2 -2", "off, it is the game's")
    HG.SetPart("chat", true) same(now(), "0 0 0 0")
end)
test("chat: the buttons stand on each other from the corner of the screen", function()
    local HG = start()
    local low, seen = nil, {}
    for i, f in ipairs(W.frames) do if f == PocketGUITouch then for n = 1, 5 do local b = W.frames[i + n]
        if b.shown and b.point then seen[#seen + 1] = b.point[3] same(b.point[1], "BOTTOMLEFT") same(b.point[2], 0) end end end end
    table.sort(seen) same(seen[1], 0, "the last one in the corner")
    for i = 2, #seen do same(seen[i] - seen[i - 1], 52, "no gap") end
    for _, p in ipairs(HG.PlaceList()) do if p.key == "touch" then same(p.x, 0) same(p.y + p.h, 768) end end
end)
