-- Tests of the part "setup", owned by its thread. W is the fake client, W.Load() starts the addon.
local W, test, plain = ...
local function flat(v)
    if type(v) ~= "table" then return tostring(v) end
    local k = {}
    for i, x in pairs(v) do k[#k + 1] = tostring(i) .. "=" .. flat(x) end
    table.sort(k)
    return "{" .. table.concat(k, ",") .. "}"
end
local function same(a, b) if type(a) == "table" and type(b) == "table" then a, b = flat(a), flat(b) end plain(a, b) end

-- The game's Edit Mode: three presets, the saved layouts, and what was called
local function editMode(own, active)
    local E = { saves = 0, own = own or {}, active = active or 3 }
    Enum.EditModeLayoutType = { Preset = 0, Account = 1, Character = 2 }
    Enum.InputDeviceInterfaceType = { Mouse = 0, Gamepad = 1 }
    Enum.EditModeSystem = { ActionBar = 0, CastBar = 1, Minimap = 2, UnitFrame = 3, AuraFrame = 6, ChatFrame = 8, HudTooltip = 11,
        ObjectiveTracker = 12, MicroMenu = 13, StatusTrackingBar = 15, GamepadMainActionBar = 30 }
    Enum.EditModeUnitFrameSystemIndices = { Player = 1, Target = 2, Focus = 3, Party = 4, Pet = 8 }
    Enum.EditModeUnitFrameSetting = { FrameSize = 16, BuffsOnTop = 3, UseLargerFrame = 4, UseRaidStylePartyFrames = 5, ShowPartyFrameBackground = 6 }
    Enum.EditModeAuraFrameSystemIndices = { BuffFrame = 1, DebuffFrame = 2 }
    Enum.EditModeAuraFrameSetting = { IconWrap = 1, IconDirection = 2, IconLimitBuffFrame = 3, IconLimitDebuffFrame = 4, IconSize = 5 }
    Enum.EditModeActionBarSystemIndices = { StanceBar = 11, PetActionBar = 12 }
    Enum.EditModeActionBarSetting = { IconSize = 3 }
    Enum.EditModeCastBarSetting = { BarSize = 0, LockToPlayerFrame = 1, ShowCastTime = 2 }
    Enum.EditModeMinimapSetting = { Size = 2 }
    Enum.EditModeStatusTrackingBarSystemIndices = { StatusTrackingBar1 = 1 }
    Enum.EditModeStatusTrackingBarSetting = { Size = 3 }
    local function systems()
        local t = {}
        local function add(system, index, settings)
            t[#t + 1] = { system = system, systemIndex = index, settings = settings or {}, isInDefaultPosition = true,
                anchorInfo = { point = "TOP", relativeTo = "Other", relativePoint = "TOP", offsetX = 5, offsetY = 5 } }
        end
        for _, i in ipairs({ 1, 2, 3, 4, 8 }) do add(3, i, { { setting = 16, value = 0 }, { setting = 0, value = 1 } }) end
        add(0, 11) add(0, 12) add(1) add(2) add(6, 1) add(6, 2) add(8) add(11) add(12) add(13) add(15, 1) add(30)
        return t
    end
    local function presets()
        local t = {}
        for i, name in ipairs({ "Modern", "Classic", "Gamepad" }) do
            t[i] = { layoutIndex = i, layoutName = name, layoutType = 0, interfaceStyle = name == "Gamepad" and 1 or 0, systems = systems() }
        end
        return t
    end
    EditModePresetLayoutManager = { GetCopyOfPresetLayouts = presets }
    C_EditMode = {
        GetLayouts = function() return { layouts = E.own, activeLayout = E.active } end,
        SaveLayouts = function(info)
            assert(not InCombatLockdown(), "saved in a fight")
            E.saves, E.own = E.saves + 1, {}
            for _, l in ipairs(info.layouts) do if l.layoutType ~= 0 then E.own[#E.own + 1] = l end end
        end,
        OnLayoutAdded = function() end,
        SetActiveLayout = function(i) E.active = i end,
    }
    return E
end
local function forget() C_EditMode, EditModePresetLayoutManager, EditModeManagerFrame = nil, nil, nil end
local function load(db, prepare)
    local ns
    W.reloaded = nil
    db = db or { v = 1, setup = { done = true } }
    local HG = W.Load(db, function(n) ns = n if prepare then prepare(n.HG) end end)
    return HG, ns.Setup
end
local function ns_text(U, key) return U.L[key] end
local PAD = { a = "PAD1", b = "PAD2", x = "PAD3", y = "PAD4", lb = "PADLSHOULDER", rb = "PADRSHOULDER", up = "PADDUP", down = "PADDDOWN",
    left = "PADDLEFT", right = "PADDRIGHT" }
local function press(f, ...)
    for _, k in ipairs({ ... }) do
        f:GetScript("OnGamePadButtonDown")(f, PAD[k] or k)
        f:GetScript("OnGamePadButtonUp")(f, PAD[k] or k)
    end
end
local function system(l, id, index) for _, s in ipairs(l.systems) do if s.system == id and s.systemIndex == index then return s end end end
local function setting(s, id) for _, x in ipairs(s.settings) do if x.setting == id then return x.value end end end
local function box(HG) -- a frame of a part of ours
    HG.Part{ key = "one", title = "Часть", defaults = { size = 5, deep = { a = true }, mode = "x", list = {} },
        options = { { key = "size", text = "Размер", min = 1, max = 10, step = 2 }, { key = "deep.a", text = "Внутри" },
            { key = "mode", text = "Вид", values = { { "x", "Икс" }, { "y", "Игрек" } } } },
        enable = function() W.on = (W.on or 0) + 1 end, disable = function() W.off = (W.off or 0) + 1 end }
    HG.Place{ key = "own", title = "Своё", part = "one", frame = CreateFrame("Frame", nil, UIParent), x = 100, y = 700, w = 100, h = 40 }
end
local function own(HG) for _, p in ipairs(HG.PlaceList()) do if p.key == "own" then return HG.PlaceOf("own") end end end
local function go(U, key) -- the editor's cursor onto a frame
    local ui, items, at = U.Editor.Peek()
    for _ = 1, #items do if items[at].key == key then return ui end press(ui, "rb") ui, items, at = U.Editor.Peek() end
    error("not in the editor: " .. key)
end

test("setup: our layout is made from the gamepad preset and the former one comes back", function()
    local E = editMode({ { layoutName = "Моя", layoutType = 1, systems = {} }, { layoutName = "Перс", layoutType = 2, systems = {} } }, 4)
    local HG, U = load()
    same(U.Layout.State(), "off")
    U.ApplyLayout()
    same(W.reloaded and true, true)
    same(#E.own, 3) same(E.own[2].layoutName, "Pocket GUI") same(E.own[3].layoutName, "Перс") same(E.active, 5)
    local l = E.own[2]
    local p = system(l, 3, 1)
    same(p.anchorInfo.relativeTo, "UIParent") same(p.isInDefaultPosition, false) same(p.anchorInfo.point, "BOTTOM")
    same(p.anchorInfo.offsetX, 135 + 116 - 512) same(p.anchorInfo.offsetY, 768 - 565 - 100)
    local c = system(l, 8) if c and setting(c, 0) then same(setting(c, 0) * 100 + setting(c, 1), 380, "the width of the chat") end
    same(setting(p, 0), 1) same(setting(system(l, 2), 2), 4) -- the map at 90%
    local d = system(l, 6, 2)
    same(d.anchorInfo.point, "BOTTOM") same(setting(d, 2), 0, "from the middle to the left") same(setting(d, 1), 1) same(setting(d, 4), 5)
    local b = system(l, 6, 1)
    same(b.anchorInfo.point, "TOPRIGHT") same(b.anchorInfo.offsetX, -179) same(setting(b, 3), 7, "seven a row, the next row under it") same(setting(b, 1), 0) same(setting(b, 2), 0)
    local g = system(l, 3, 4) same(g.anchorInfo.point .. g.anchorInfo.offsetX, "LEFT49", "the party stands off the edge")
    same(system(l, 13).anchorInfo.relativeTo, "Other") -- the micro menu stays as the game has it
    for _, s in ipairs(l.systems) do if s.system == 30 then same(setting(s, 0), 1) same(setting(s, 2), 1, "only the pad's active set") l.pad = true end end
    same(l.pad, true)
    same(U.Layout.State(), "on") same((U.Layout.Former()), "Моя")
    U.DB().layoutV = 1 same(U.Layout.State(), "old", "places of an older version") U.DB().layoutV = U.Layout.V
    -- again: replaced, not added, and the former one is still the player's
    U.ApplyLayout()
    same(#E.own, 3) same((U.Layout.Former()), "Моя")
    U.GiveBack()
    same(E.active, 4) same(U.Layout.State(), "off")
    forget()
end)

test("setup: the layout named Handheld GUI is ours and gets the new name", function()
    local E = editMode()
    local HG, U = load()
    U.ApplyLayout()
    system(E.own[1], 13).anchorInfo.offsetX = 77
    E.own[1].layoutName = "Handheld GUI"
    same(U.Layout.State(), "on")
    U.ApplyLayout()
    same(#E.own, 1, "no second one") same(E.own[1].layoutName, "Pocket GUI") same(system(E.own[1], 13).anchorInfo.offsetX, 77, "his own changes stay")
    same((U.Layout.Former()), "Gamepad")
    forget()
end)

test("setup: what the player changed in our layout stays, a fresh one starts anew", function()
    local E = editMode()
    local HG, U = load()
    U.ApplyLayout()
    same((U.Layout.Former()), "Gamepad")
    system(E.own[1], 13).anchorInfo.offsetX = 77
    U.ApplyLayout() same(system(E.own[1], 13).anchorInfo.offsetX, 77)
    U.ApplyLayout(true) same(system(E.own[1], 13).anchorInfo.offsetX, 5)
    forget()
end)

test("setup: no layout in a fight, beside the open Edit Mode, or with the list full", function()
    local full = {}
    for i = 1, 5 do full[i] = { layoutName = "L" .. i, layoutType = 1, systems = {} } end
    local E = editMode(full)
    local HG, U = load()
    same(select(2, U.ApplyLayout()), "full")
    W.combat = true same(select(2, U.ApplyLayout()), "fight") same(select(2, U.GiveBack()), "fight") W.combat = false
    EditModeManagerFrame = { IsShown = function() return true end }
    same(select(2, U.ApplyLayout()), "open")
    same(E.saves, 0) same(U.DB().former, nil)
    forget()
    same(select(2, U.ApplyLayout()), "none") same(U.Layout.State(), "none")
end)

test("setup: the editor moves ours at once and gives everything back on Cancel", function()
    editMode()
    local HG, U = load(nil, box)
    local was = { own(HG) }
    U.Editor.Open()
    local ui = go(U, "own")
    press(ui, "right", "right", "up", "y")
    local point, x, y, scale = own(HG)
    same(scale, 1.05) same(x ~= was[2], true)
    go(U, "player") press(ui, "left")
    same(select(5, U.Layout.PlaceOf("player")), true)
    press(ui, "b") same(ui:IsShown(), true, "it asks first") press(ui, "left") same(select(4, U.Editor.Peek()), false, "another key goes on moving")
    press(ui, "b", "b")
    same(ui:IsShown(), false) same({ own(HG) }, was) same(select(5, U.Layout.PlaceOf("player")), false) same(U.DB().dirty, nil)
    same(W.reloaded or false, false)
    forget()
end)

test("setup: Save without a frame of the game needs no reload, with one it writes the layout", function()
    local E = editMode()
    local HG, U = load(nil, box)
    U.Editor.Open()
    local ui = go(U, "own")
    press(ui, "up", "b", "a")
    same(E.saves, 0) same(select(5, HG.PlaceOf("own")), true)
    -- a unit frame has no size of the game's while ours draw it
    HG.SetPart("units", true) same(U.Layout.Sizable({ key = "cast", size = {} }), true)
    HG.SetPart("units", false)
    U.Editor.Open() go(U, "target") press(ui, "x", "y", "y", "left", "b", "a")
    same(E.saves, 1) same(W.reloaded and true, true)
    local t = system(E.own[1], 3, 2)
    same(setting(t, 16), 2) -- 110%: two steps of five
    forget()
end)

test("setup: a unit frame keeps the game's size while our unit frames are on", function()
    local E = editMode()
    local HG, U = load(nil, box)
    if HG.State("units") ~= "on" then forget() return end
    U.Editor.Open()
    local ui = go(U, "target") press(ui, "y", "y", "y") same(select(4, U.Layout.PlaceOf("target")), 1)
    press(ui, "b", "b")
    U.ApplyLayout()
    same(setting(system(E.own[1], 3, 2), 3), 1) same(setting(system(E.own[1], 3, 3), 4), 1) same(setting(system(E.own[1], 3, 4), 5), 1)
    forget()
end)

test("setup: plates of other addons: moved at once, back on Cancel, only those that show", function()
    editMode()
    local HG, U = load(nil, box)
    local function plate(key, moved)
        local p = { x = 200, y = 300, s = 1, m = moved, there = true, resets = 0 }
        PocketGUI.Place{ key = key, addon = "Neats", title = key, min = .8, max = 1.2, scale = function() return p.s end, moved = function() return p.m end,
            box = function() if p.there then return p.x, p.y, 100 * p.s, 40 * p.s end end,
            move = function(x, y, s) p.x, p.y, p.s, p.m = x, y, s or p.s, true end,
            reset = function() p.x, p.y, p.s, p.m, p.resets = 200, 300, 1, false, p.resets + 1 end }
        return p
    end
    local a, b, c = plate("g1", false), plate("g2", true), plate("g3", true)
    b.x, b.y, b.s, c.there = 500, 400, 1.1, false
    U.Editor.Open()
    local ui, items = U.Editor.Peek()
    for _, it in ipairs(items) do same(it.key == "g3", false) end
    go(U, "g1") press(ui, "right", "y", "y", "y", "y", "y", "y", "y") same(a.x > 200, true) same(a.s, 1.2)
    go(U, "g2") press(ui, "down", "x") same(b.y > 400, true)
    for _ = 1, 200 do press(ui, "right") end same(b.x + 100 * b.s < 1024.01, true)
    b.there = false press(ui, "left") b.there = true -- switched off meanwhile: no error
    press(ui, "b", "b")
    same(ui:IsShown(), false) same({ a.x, a.y, a.s, a.m, a.resets }, { 200, 300, 1, false, 1 }) same({ b.x, b.y, b.s, b.m, b.resets }, { 500, 400, 1.1, true, 0 })
    -- untouched on Cancel: not a call
    U.Editor.Open() press(ui, "b") same(ui:IsShown(), false, "nothing moved, nothing asked") same(a.resets, 1)
    -- Save keeps, without a reload; Reset one and all
    U.Editor.Open() go(U, "g2") press(ui, "up", "b", "a") same(b.y < 400, true) same(W.reloaded or false, false)
    U.Editor.Open() go(U, "g2") U.Editor.ResetOne() same(b.resets, 1) same(a.resets, 1) press(ui, "b", "a")
    forget()
end)

test("setup: options with a setter of the part, and the button for rows below", function()
    editMode()
    local HG, U = load()
    U.OpenWindow("parts")
    local win = U.View.Peek()
    local list = win.list
    if #list.items > #list.rows then
        same(list.more:IsShown(), true) list.more:GetScript("OnClick")(list.more) same(list.top > 0, true)
        for _ = 1, 9 do if list.top > 0 then list.more:GetScript("OnClick")(list.more) end end same(list.top, 0)
    end
    for _, key in ipairs({ "plates", "padhints", "skillpop" }) do
        if HG.parts[key] then
            U.View.Part(HG.parts[key])
            for i = 1, #win.list.items do
                local it = win.list.items[i]
                if it.step then it.step(1) it.step(-1) end
                if it.value then same(type((it.value())), "string") end
            end
        end
    end
    forget()
end)

test("setup: a frame never leaves the screen, on 4:3 and on 16:9", function()
    editMode()
    for _, s in ipairs({ { 1024, 768 }, { 1365, 768 } }) do
        local HG, U = load(nil, box)
        W.Screen(s[1], s[2])
        U.Editor.Open()
        for _, g in ipairs(U.Layout.Rows()) do
            local ui = go(U, g.key)
            for _, k in ipairs({ "left", "up", "right", "down" }) do
                for _ = 1, 200 do press(ui, k) end
                for _ = 1, 3 do press(ui, "y") end
                local point, ox, oy, scale = U.Layout.PlaceOf(g.key)
                local x, y = U.ToBox(point, ox, oy, g.w * scale, g.h * scale, s[1], s[2])
                same(x > -.01 and y > -.01, true)
                same(x + g.w * scale < s[1] + .01 or g.w * scale > s[1], true)
                same(y + g.h * scale < s[2] + .01 or g.h * scale > s[2], true)
            end
        end
        U.Editor.Press("b") U.Editor.Press("b")
        W.Screen(1024, 768)
    end
    forget()
end)

test("setup: a fight closes the editor, keeps the places and blocks nothing", function()
    local E = editMode()
    local HG, U = load(nil, box)
    U.Editor.Open()
    local ui = go(U, "player") press(ui, "up")
    W.Fire("PLAYER_REGEN_DISABLED") W.combat = true
    same(ui:IsShown(), false) same(E.saves, 0) same(U.DB().dirty, true)
    same(U.Editor.Open(), false) HG.ToggleWindow() W.Run(1)
    W.combat = false W.Fire("PLAYER_REGEN_ENABLED")
    same(select(5, U.Layout.PlaceOf("player")), true)
    forget()
end)

test("setup: other pad buttons go on to the game from the window, not from the editor", function()
    editMode()
    local HG, U = load(nil, box)
    U.OpenWindow()
    local win, passed = U.View.Peek()
    win.SetPropagateKeyboardInput = function(_, v) passed = v end
    press(win, "PADLTRIGGER") same(passed, true)
    press(win, "down") same(passed, false)
    U.Editor.Open()
    same(win:IsShown(), false)
    local ui = U.Editor.Peek()
    ui.SetPropagateKeyboardInput = function(_, v) passed = v end
    press(ui, "PADLTRIGGER") same(passed, false)
    forget()
end)

test("setup: the window switches a part and changes its settings", function()
    editMode()
    W.on, W.off = 0, 0
    local HG, U = load(nil, box)
    local view = U.View
    local db = HG.DB("one")
    U.OpenWindow("parts")
    local win = view.Peek()
    for i, it in ipairs(win.list.items) do if it.text == "Часть" then win.list.at = i it.run() same(db.on, false) it.run() same(db.on, true) it.extra() end end
    same(select(2, view.Peek()), "part")
    press(win, "right") same(db.size, 7) press(win, "right", "right", "right") same(db.size, 10)
    press(win, "left") same(db.size, 9)
    press(win, "down", "a") same(db.deep.a, false)
    press(win, "down", "right") same(db.mode, "y")
    same(W.on > 2, true)
    press(win, "b") same(select(2, view.Peek()), "parts") same(win.list.items[win.list.at].text, "Часть", "the cursor is back on the row")
    press(win, "b") same(select(2, view.Peek()), "home")
    press(win, "b") same(win:IsShown(), false)
    forget()
end)

test("setup: export and import carry the settings and refuse a broken line", function()
    editMode()
    local HG, U = load(nil, box)
    local db = HG.DB("one")
    db.size, db.deep.a, db.mode, db.on, db.list, db.secret = 3, false, "а|; %x}", false, { "q", 4 }, "нет"
    HG.Move("own", "CENTER", 12.5, -7, 1.2) U.Layout.Move("cast", "TOP", 1, -2, 1.1)
    local line = U.Share.Export()
    same(line:find("[|\n]"), nil) same(line:find("secret"), nil)
    for i = 1, #line - 1, 7 do same(U.Share.Import(line:sub(1, i)), false) end
    for _, bad in ipairs({ "", "x", "HG1:", "HG1:t{", "HG1:n1;", "HG1:t{t{}b1}", "HG1:t{s1;ninf;}", "HG1:" .. ("t{s1;"):rep(50), line .. "x" }) do
        same(U.Share.Import(bad), false)
    end
    same(U.Share.Import(nil), false) same(db.size, 3)
    local HG2, U2 = load(nil, box)
    same(HG2.DB("one").size, 5)
    W.combat = true same(select(2, U2.Share.Import(line)), "fight") W.combat = false
    same(U2.Share.Import(line), true)
    db = HG2.DB("one")
    same(db.size, 3) same(db.deep.a, false) same(db.mode, "а|; %x}") same(db.on, false) same(db.list, { "q", 4 })
    same({ HG2.PlaceOf("own") }, { "CENTER", 12.5, -7, 1.2, true })
    same(select(4, U2.Layout.PlaceOf("cast")), 1.1)
    -- a value of another kind and an unknown part change nothing
    same(U2.Share.Import(U2.Share.Write({ parts = { one = { size = "big", more = 1 }, no = { on = true } }, places = { ["4x3"] = { own = { point = "X", x = 1, y = 1 } } } })), true)
    same(db.size, 3) same(db.more, nil) same(HG2.PlaceOf("own"), "CENTER")
    forget()
end)

test("setup: the first setup comes once by itself, never into a fight, and one press does all of it", function()
    local E = editMode()
    W.addons.EllesmereUI = true
    local HG, U = load({ v = 1 }, box)
    same(U.Wizard.Peek(), nil)
    W.Fire("PLAYER_REGEN_DISABLED") W.combat = true
    W.Run(6) same(U.Wizard.Peek(), nil)
    W.combat = false W.Fire("PLAYER_REGEN_ENABLED")
    local win = U.Wizard.Peek()
    same(win:IsShown(), true) same(win.old.text:find("EllesmereUI", 1, true) ~= nil, true, "it names what goes off")
    W.Fire("PLAYER_REGEN_DISABLED") same(win:IsShown(), false) W.Fire("PLAYER_REGEN_ENABLED") same(win:IsShown(), true)
    local state, had = { EllesmereUI = 2, EllesmereUIBags = 2, HandheldTakko_CraftMax = 2, HandheldTakko = 0, Questie = 2 }, C_AddOns
    local names = { "EllesmereUI", "EllesmereUIBags", "HandheldTakko", "HandheldTakko_CraftMax", "Questie" }
    C_AddOns = setmetatable({ GetNumAddOns = function() return #names end, GetAddOnInfo = function(i) return names[i] end, GetAddOnEnableState = function(n) return state[n] end,
        DisableAddOn = function(n) state[n] = 0 end, EnableAddOn = function(n) state[n] = 2 end, SaveAddOns = function() end }, { __index = had })
    -- the game's Edit Mode is open: nothing at all happens, and it says why
    EditModeManagerFrame = { IsShown = function() return true end }
    press(win, "a") same(state.EllesmereUI, 2) same(E.saves, 0) same(W.reloaded or false, false) same(win:IsShown(), true) same(U.DB().done, nil)
    EditModeManagerFrame = nil
    press(win, "a")
    same(E.saves, 1) same(U.DB().done, true) same(W.reloaded, true)
    same(state.EllesmereUI + state.EllesmereUIBags + state.HandheldTakko_CraftMax, 0) same(state.Questie, 2)
    same(U.OldKept(), { "EllesmereUI", "EllesmereUIBags", "HandheldTakko_CraftMax" })
    -- and back, from "More"
    U.OpenWindow("more")
    for _, it in ipairs(U.View.Peek().list.items) do if it.text == ns_text(U, "OLD_BACK") then it.run() end end
    same(state.EllesmereUIBags, 2) same(state.HandheldTakko, 0, "was off before") same(U.OldKept(), nil)
    C_AddOns, W.addons.EllesmereUI = had, nil
    HG, U = load({ v = 1, setup = { done = true } }, box) W.Run(6) same(U.Wizard.Peek(), nil)
    -- "Later" is asked once
    HG, U = load({ v = 1 }, box) W.Run(6) press(U.Wizard.Peek(), "b") same(U.DB().done, true) same(W.reloaded or false, false)
    forget()
end)

test("setup: a part beside another addon runs only when the player insists", function()
    editMode()
    W.addons.EllesmereUI = true
    local HG, U = load(nil, function(h) h.Part{ key = "two", title = "Два", clash = { "EllesmereUI", "Nobody" } } end)
    same(U.OldAddons(), { "EllesmereUI" })
    U.OpenWindow("parts")
    for _, it in ipairs(U.View.Peek().list.items) do if it.text == "Два" then it.run() same(HG.State("two"), "on") it.run() same(HG.State("two"), "off") end end
    W.addons.EllesmereUI = nil
    forget()
end)

test("setup: broken saves and a game without Edit Mode", function()
    for _, bad in ipairs({ "x", 5, { game = "x", former = 3 }, { done = true, game = { ["4x3"] = { player = { point = 5, x = "a" }, cast = 4 }, ["16x9"] = 1 }, former = { preset = 99 } } }) do
        editMode()
        local HG, U = load({ v = 1, setup = bad }, box)
        same(select(5, U.Layout.PlaceOf("player")), false)
        same((U.Layout.Former()), nil)
        U.OpenWindow() U.OpenWindow("more") U.Editor.Open() U.Editor.Press("right") U.Editor.Press("b") U.Editor.Press("a")
        forget()
        U.OpenWindow() U.OpenWindow("more") W.Run(6)
        same(select(2, U.ApplyLayout()), "none")
    end
end)

test("setup: hidden values and a cursor the game hides", function()
    editMode()
    local HG, U = load(nil, box)
    U.Editor.Open()
    local ui, items = U.Editor.Peek()
    local cursor = GetCursorPosition
    GetCursorPosition = function() return W.Hide(5), W.Hide(5) end
    local o = ui.outlines[1]
    o:GetScript("OnMouseDown")(o) W.Run(.2) o:GetScript("OnMouseUp")(o)
    -- a finger drags by steps
    GetCursorPosition = function() return 100, 100 end
    local i for n, it in ipairs(items) do if it.key == "own" then i = n end end
    o = ui.outlines[i]
    o:GetScript("OnMouseDown")(o)
    GetCursorPosition = function() return 140, 140 end
    W.Run(.1) o:GetScript("OnMouseUp")(o)
    same(select(5, HG.PlaceOf("own")), true)
    GetCursorPosition = cursor
    forget()
end)

test("setup: one line at the top when the game's frames are not where they should be", function()
    local E = editMode()
    local HG, U = load()
    U.ApplyLayout() W.Run(6) same(U.StripFrame(), nil, "all in place")
    U.Layout.Move("target", "BOTTOM", 250, 140)
    same(U.Layout.State(), "old") U.Strip()
    local f = U.StripFrame() same(f:IsShown(), true)
    -- not over our own windows, not in a fight, back after both
    U.OpenWindow() same(f:IsShown(), false) U.View.Peek():Hide() W.Run(.5) same(f:IsShown(), true)
    W.Fire("PLAYER_REGEN_DISABLED") W.combat = true same(f:IsShown(), false) W.Run(1) same(f:IsShown(), false)
    W.combat = false W.Fire("PLAYER_REGEN_ENABLED") W.Run(.5) same(f:IsShown(), true)
    -- the tap does it
    local saves = E.saves W.reloaded = nil f:GetScript("OnClick")(f)
    same(E.saves, saves + 1) same(W.reloaded, true) same(U.Layout.State(), "on") U.Strip() same(f:IsShown(), false)
    -- the place taken back by hand: nothing to do again
    U.Layout.Move("target", "BOTTOM", 1, 1) same(U.Layout.State(), "old") U.Layout.Move("target", "BOTTOM", 250, 140) same(U.Layout.State(), "on")
    -- another screen, and the cross
    U.DB().shape = "16x9" same(U.Layout.State(), "other") U.Strip() same(f:IsShown(), true)
    f.close:GetScript("OnClick")(f.close) same(f:IsShown(), false) U.Strip() same(f:IsShown(), false, "away until the next login")
    W.Fire("DISPLAY_SIZE_CHANGED") W.Run(.5) same(f:IsShown(), true, "but not for a new screen")
    forget()
end)

test("setup: map, chat, quests and guide leave no gap at the edges, the group stands away", function()
    editMode()
    local HG, U = load()
    local all = {}
    for _, p in ipairs(HG.PlaceList()) do all[p.key] = p end
    for _, g in ipairs(U.Layout.GAME) do all[g.key] = all[g.key] or g end
    for _, k in ipairs({ "map", "quests", "guide", "tracker" }) do if all[k] then same(all[k].x + all[k].w, 1024, k) end end
    same(all.map.y, 0) same(all.chat.x, 6, "the plate behind the chat is 6 wider") same(all.chat.y, 26, "and 26 higher")
    same(all.party.x, 49) same(all.raid.x, 51, "the game puts its party frames 2 inside theirs: the first group stands where the party stood")
    local function set(g, k) for _, x in ipairs(g.set) do if x[2] == k then return x[3] end end end
    same(all.raid.y, all.party.y) same(set(all.raid, "RaidGroupDisplayType"), 0, "a column per group, side by side")
    for _, g in ipairs({ all.party, all.raid }) do same(set(g, "FrameWidth") * 2 + 72, 90) same(set(g, "FrameHeight") * 2 + 36, 44) end
    -- the pet: our 101x25 box in the middle of the game's frame, the mood mark right of it. Under his own health,
    -- over two rows of supplies (692), clear of the pad's cross (370)
    local pet, me = all.pet, all.player
    local left, top = pet.x + (pet.w - 101) / 2, pet.y + (pet.h - 25) / 2
    same(pet.at, me.at, "both go with the middle") same(math.abs(left - (me.x + (me.w - 200) / 2)) <= 1, true, "in line with the health")
    same(top >= me.y + (me.h + 62) / 2, true, "under it") same(top + 25 <= 692, true, "over the supplies") same(left + 101 + 22 < 370, true, "left of the cross")
    same(all.buffs.x + all.buffs.w <= 1024 - all.map.w * all.map.start, true, "the buffs stay clear of the map")
end)

test("setup: the middle stays in the middle and the edges at the edges on a wide screen", function()
    editMode()
    local HG, U = load()
    -- the one list of what belongs where: a new place joins it
    local SIDE = { xp = "", cast = "", stances = "", craft = "", quiet = "", skillpop = "", tip = "RIGHT", zoom = "RIGHT", ["units.tot"] = "", ["units.auras"] = "",
        player = "", target = "", focus = "", pet = "", pad = "", petbar = "", debuffs = "",
        touch = "LEFT", party = "LEFT", raid = "LEFT", chat = "LEFT", map = "RIGHT", buffs = "RIGHT", tooltip = "RIGHT", tracker = "RIGHT", quests = "RIGHT", guide = "RIGHT" }
    local all = {}
    for _, p in ipairs(HG.PlaceList()) do all[p.key] = p end
    for _, g in ipairs(U.Layout.GAME) do all[g.key] = all[g.key] or g end
    local function box(p, sw)
        local point, ox = HG.Home(p)
        return (U.ToBox(point, ox, 0, p.w, p.h, sw, 768))
    end
    for key, p in pairs(all) do
        local side = SIDE[key]
        same(side ~= nil, true, "a place nobody decided on: " .. key)
        local x = box(p, 1024)
        W.Screen(1365, 768) same(HG.Shape(), "16x9")
        local wide = box(p, 1365)
        HG.db.tight = true same(HG.Shape(), "tight")
        local tight = box(p, 1365)
        HG.db.tight = nil W.Screen(1024, 768)
        same(math.abs(x - p.x) < .01, true, key .. " on 4:3: as drawn")
        same(math.abs(wide - x - (side == "LEFT" and 0 or side == "RIGHT" and 341 or 170.5)) < .01, true, key .. " on 16:9")
        same(math.abs(tight - x - 170.5) < 1, true, key .. " in the 4:3 layout on a wide screen")
    end
    forget()
end)

test("setup: the layout is picked, with the own places on top or without, and nothing is lost", function()
    local E = editMode()
    local HG, U = load(nil, box)
    local g = { x = 200, y = 300, s = 1, m = false }
    PocketGUI.Place{ key = "g1", addon = "Neats", title = "g1", scale = function() return g.s end, moved = function() return g.m end, box = function() return g.x, g.y, 100 * g.s, 40 * g.s end,
        move = function(x, y, s) g.x, g.y, g.s, g.m = x, y, s or g.s, true end, reset = function() g.x, g.y, g.s, g.m = 200, 300, 1, false end }
    local function row() U.OpenWindow() return U.View.Peek().list.items[1] end
    local function value() return (row().value()) end
    local was = { own(HG) }
    -- a 4:3 screen, nothing moved: one layout, and the row leads to the moving
    same(value(), "4:3") same(row().step, nil) row().run() same(U.Editor.Peek():IsShown(), true) press(U.Editor.Peek(), "b")
    HG.Move("own", "CENTER", 5, 6, 1) U.Layout.Move("target", "BOTTOM", 250, 140) HG.GuestMove("g1", 500, 400, 1.2)
    local mine = value() same(mine:find("4:3", 1, true) ~= nil and mine ~= "4:3", true)
    row().step(1) same(value(), "4:3") same({ own(HG) }, was) same(select(5, U.Layout.PlaceOf("target")), false) same({ g.x, g.y, g.s, g.m }, { 200, 300, 1, false })
    row().step(1) same(value(), mine) same({ own(HG) }, { "CENTER", 5, 6, 1, true }) same(select(2, U.Layout.PlaceOf("target")), 250) same({ g.x, g.y, g.s, g.m }, { 500, 400, 1.2, true })
    -- moving again while they are put away brings them back; Cancel puts them away again
    row().step(1) U.Editor.Open() same({ own(HG) }, { "CENTER", 5, 6, 1, true }) same(g.x, 500)
    press(U.Editor.Peek(), "b") same({ own(HG) }, was) same(g.x, 200) same(value(), "4:3") row().step(1)
    -- a wide screen: both layouts, each with places of its own
    W.Screen(1365, 768) same(value(), "16:9") same(select(5, own(HG)), false) same(g.x, 200, "the plates of others too")
    row().step(1) same(HG.Shape(), "tight") same(value(), "4:3") same(PocketGUI.Inset(), 171)
    HG.Move("own", "CENTER", 1, 1, 1) same(value(), mine) same(HG.db.places["4x3"].own.x, 5, "the real 4:3 screen keeps its own")
    row().step(1) same(value(), "16:9") same(PocketGUI.Inset(), 0) row().step(-1) same(value(), mine) row().step(-1) same(value(), "4:3") row().step(-1) same(value(), "16:9")
    W.Screen(1024, 768) same({ g.x, g.y, g.s, g.m }, { 500, 400, 1.2, true }, "back on the small screen")
    -- never in a fight
    W.combat = true same(HG.SetLayout(true, false), false) W.combat = false
    -- reset asks first and forgets only this layout
    same(value(), mine) row().extra() local win = U.View.Peek() same(win.mode, "ask") press(win, "b") same(value(), mine)
    row().extra() press(win, "a") same(value(), "4:3") same({ own(HG) }, was) same(HG.db.places.tight.own.x, 1)
    forget()
end)

test("setup: broken choices of a layout do no harm", function()
    for _, bad in ipairs({ { tight = "x", plain = 5, guests = 7 }, { plain = { ["4x3"] = "x" }, guests = { ["4x3"] = 3 } }, { guests = { ["4x3"] = { g1 = 5, g2 = { x = "a" } } }, plain = { ["4x3"] = true } } }) do
        editMode()
        bad.v, bad.setup = 1, { done = true }
        local HG, U = load(bad, box)
        U.OpenWindow() HG.SetLayout(nil, false) HG.SetLayout(nil, true) U.Editor.Open() press(U.Editor.Peek(), "b") HG.ResetLayout()
        same(select(5, own(HG)), false)
        forget()
    end
end)

test("setup: a dragged frame is pulled to the middle and to its neighbours, not in small steps", function()
    editMode()
    local HG, U = load(nil, box)
    HG.Move("own", "TOPLEFT", 455, -300, 1) -- 100 wide: its middle is 7 left of the screen's
    U.Editor.Open()
    local ui = go(U, "own")
    press(ui, "right") local point, x = own(HG) same(point == "TOP" or point == "CENTER", true) same(x, 0, "right in the middle") same(ui.upright:IsShown(), true, "the line says so")
    press(ui, "a", "right") same(select(2, own(HG)), 1, "one unit, nothing pulls") same(ui.upright:IsShown(), false)
    -- a thin frame can be caught by a finger, and a big one never covers a small one
    local _, items = U.Editor.Peek()
    for _, a in ipairs(items) do for _, b in ipairs(items) do if a.w * a.h > b.w * b.h then same(a.rank < b.rank, true) end end end
    press(ui, "b", "b")
    forget()
end)

test("setup: the parts there are have their settings in the window, and every text exists", function()
    editMode()
    local HG, U = load()
    for _, p in ipairs(HG.order) do
        for _, o in ipairs(U.Options(p)) do
            same(o.text:find("^O_"), nil)
            local at, last = p.defaults, o.key
            for a, b in o.key:gmatch("([^.]+)%.([^.]+)") do at, last = at[a], b end
            same(at[last] ~= nil, true)
        end
    end
    if HG.parts.map then
        local function has(key)
            for _, it in ipairs(U.Editor.List()) do if it.key == key then return true end end
            return false
        end
        same({ has("quests"), has("tracker") }, { true, false })
        HG.DB("map").quests = "none" same({ has("quests"), has("tracker") }, { false, false })
        HG.DB("map").quests = "game" same({ has("quests"), has("tracker") }, { false, true })
        HG.DB("map").quests = "list"
    end
    -- the bar of a part that is switched off alone is the game's again, and the editor offers that one
    if HG.parts.bars then
        local function has() for _, g in ipairs(U.Layout.Rows()) do if g.key == "cast" then return true end end return false end
        same(has(), false)
        local win
        U.OpenWindow("parts") U.View.Part(HG.parts.bars) win = U.View.Peek()
        press(win, "a") same(HG.DB("bars").cast, false) same(has(), true)
    end
    forget()
end)
