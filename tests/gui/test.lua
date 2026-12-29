-- lua5.1 tests/gui/test.lua            the scaffold and every part
-- lua5.1 tests/gui/test.lua units      one part (tests/gui/parts/units.lua)
ROOT = arg[0]:match("^(.*)/tests/gui/[^/]*$") or "."
local clean = {}
for k, v in pairs(_G) do clean[k] = v end
-- Every part starts on a fresh client: nothing one part's test fakes or leaves reaches the next
local W
local function client()
    for k in pairs(_G) do if clean[k] == nil then _G[k] = nil end end
    for k, v in pairs(clean) do _G[k] = v end
    clean._G = _G
    W = assert(loadfile(ROOT .. "/tests/gui/wow.lua"))()
end
client()
local bad, n = 0, 0
local function test(name, fn)
    n = n + 1
    local ok, e = xpcall(fn, debug.traceback)
    if ok and #W.errors > 0 then ok, e = false, W.errors[1] end
    if ok and #W.blocked > 0 then ok, e = false, "refused in a fight: " .. table.concat(W.blocked, ", ") end
    if not ok then bad = bad + 1 io.write("FAIL ", name, "\n", tostring(e), "\n") end
    W.errors, W.blocked = {}, {}
end
local function same(a, b, what) if a ~= b then error((what or "") .. ": " .. tostring(a) .. " in place of " .. tostring(b), 2) end end

local function scaffold()
    test("starts clean, and again on a broken save", function()
        W.Load()
        for _, db in ipairs({ 5, { parts = 3, places = "x", cvars = { a = 1 } }, { parts = { units = 7 }, places = { ["4x3"] = 1 } } }) do W.Load(db) end
    end)
    test("the settings of Handheld GUI are taken over once, and never with the old addon on", function()
        HandheldGUIDB = { v = 2, parts = { chat = { on = false } }, keep = "1" }
        local HG = W.Load()
        same(HG.db.parts.chat.on, false) same(PocketGUIDB.keep, "1") same(HandheldGUIDB, nil, "taken over")
        HandheldGUIDB = { v = 2, parts = { chat = { on = false } } }
        HG = W.Load({ v = 2, parts = { chat = { on = true } } }) same(HG.db.parts.chat.on, true, "our own save wins") same(HandheldGUIDB, nil)
        HandheldGUIDB, W.addons.HandheldGUI = { v = 2 }, true
        HG = W.Load() same(HG.db, nil, "stands back") same(HandheldGUIDB.v, 2, "its save stays") same(PocketGUIDB, nil)
        HG.SetPart("chat", true) PocketGUI_Toggle() same(PocketGUI.State("chat") ~= "on", true)
        W.addons.HandheldGUI, HandheldGUIDB = nil, nil
    end)
    test("no slash command with the gamepad interface, unless nothing else opens the window", function()
        Enum.InputDeviceInterfaceType = { Mkb = 0, Gamepad = 1 }
        for _, c in ipairs({ { 0, true, true }, { 1, true, false }, { 1, false, true } }) do
            C_InputInterfaceStyle = { GetCurrentStyle = function() return c[1] end } SlashCmdList.POCKETGUI = nil
            W.Load({ parts = { chat = { on = c[2] } } }) same(SlashCmdList.POCKETGUI ~= nil, c[3])
        end
        SlashCmdList.POCKETGUI = nil W.HG.SetPart("chat", true) C_InputInterfaceStyle = nil W.Load()
    end)
    test("a part starts, stands back, is forced, and gives settings back", function()
        W.cvars.x = "1"
        local log, HG = {}
        W.addons.Other = true
        HG = W.Load(nil, function(ns) ns.HG.Part{ key = "t", defaults = { size = 3 }, clash = { "Other" },
            enable = function(db) log[#log + 1] = "on" .. db.size ns.HG.CVar("t", "x", 0) end, disable = function() log[#log + 1] = "off" end } end)
        same(#log, 0, "stands back") same(HG.State("t"), "clash")
        HG.SetPart("t", true, true) same(log[1], "on3") same(W.cvars.x, "0")
        W.Fire("PLAYER_REGEN_DISABLED") HG.SetPart("t", false) same(#log, 1, "waits for the fight")
        W.Fire("PLAYER_REGEN_ENABLED") same(log[2], "off") same(W.cvars.x, "1", "the player's value")
        HG.SetPart("t", true) W.cvars.x = "5" HG.SetPart("t", false) same(W.cvars.x, "5", "changed since")
        W.addons.Other = nil
    end)
    test("a broken part stops alone", function()
        local ran
        local HG = W.Load(nil, function(ns) ns.HG.Part{ key = "a1", enable = function() error("x") end } ns.HG.Part{ key = "b1", enable = function() ran = true end } end)
        same(HG.State("a1"), "broken") same(ran, true) same(#W.errors, 1) W.errors = {}
    end)
    test("a changed setting runs enable again, after the fight, and only while the part works", function()
        local n, off, fail = 0, 0, false
        local HG = W.Load(nil, function(ns) ns.HG.Part{ key = "r", enable = function() n = n + 1 if fail then error("x") end end, disable = function() off = off + 1 end } end)
        HG.Refresh("r") same(n, 2)
        W.Fire("PLAYER_REGEN_DISABLED") HG.Refresh("r") HG.Refresh("r") same(n, 2)
        W.Fire("PLAYER_REGEN_ENABLED") same(n, 3)
        HG.SetPart("r", false) HG.Refresh("r") HG.Refresh("none") same(n, 3)
        HG.SetPart("r", true) fail = true HG.Refresh("r") same(HG.State("r"), "broken") same(off, 2) W.errors = {}
    end)
    test("places: anchors, both shapes, a fight", function()
        W.Screen(1024, 768)
        local HG = W.Load()
        local f = CreateFrame("Button", nil, UIParent, "SecureUnitButtonTemplate")
        HG.Place{ key = "p", frame = f, x = 12, y = 12, w = 232, h = 112 }
        same(f.point[1], "TOPLEFT") same(f.point[4], 12) same(f.point[5], -12)
        local point, x, y = HG.Anchor(402, 512, 220, 24, 1024, 768)
        same(point, "BOTTOM") same(x, 0) same(y, 232)
        HG.Move("p", "CENTER", 10, 20, 2) same(f.point[1], "CENTER") same(f.point[4], 5) same(f.scale, 2)
        W.Screen(1365, 768) same(f.point[1], "TOPLEFT", "the wide screen has its own place")
        W.Fire("PLAYER_REGEN_DISABLED") HG.Move("p", "TOP", 0, 0) same(f.point[1], "TOPLEFT")
        W.Fire("PLAYER_REGEN_ENABLED") same(f.point[1], "TOP")
        W.Screen(1024, 768) same(f.point[1], "CENTER") HG.ResetPlace("p") same(f.point[1], "TOPLEFT")
    end)
    test("a plate of another addon joins the arranging and keeps its own place", function()
        local HG = W.Load()
        local on, x, y, k, back = true, 700, 700, 1, 0
        local p = { key = "n:farm", title = "Farm", min = .8, max = 1.5, box = function() if on then return x, y, 100 * k, 30 * k end end,
            move = function(a, b, c) x, y, k = a, b, c or k end, reset = function() back = back + 1 end, moved = function() return true end, scale = function() return k end }
        same(PocketGUI.Place({}), false) same(PocketGUI.Place(p), true) same(PocketGUI.Place(p), true) same(#HG.Guests(), 1)
        HG.GuestMove("n:farm", 10, 20, 9)
        local a, b, w, _, scale, moved = HG.GuestBox("n:farm") same(a, 10) same(b, 20) same(w, 150) same(scale, 1.5) same(moved, true)
        W.Fire("PLAYER_REGEN_DISABLED") HG.GuestMove("n:farm", 1, 1) same(x, 10) W.Fire("PLAYER_REGEN_ENABLED") same(x, 1)
        HG.GuestReset("n:farm") same(back, 1)
        on = false same(HG.GuestBox("n:farm"), nil) same(HG.GuestBox("none"), nil)
        PocketGUI.Place{ key = "bad", box = function() error("x") end, move = function() end } same(HG.GuestBox("bad"), nil) same(#W.errors, 1) W.errors = {}
    end)
end

local parts = { "padbar", "units", "bars", "chat", "map", "guide", "plates", "extras", "setup" }
if arg[1] then parts = { arg[1] } else scaffold() end
for _, p in ipairs(parts) do
    local path = ROOT .. "/tests/gui/parts/" .. p .. ".lua"
    local f = io.open(path)
    if f then f:close() client() assert(loadfile(path))(W, test, same) end
end
io.write(("%d tests, %d failed\n"):format(n, bad))
os.exit(bad == 0 and 0 or 1)
