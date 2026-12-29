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
    same(setting(p, 0), 1) same(setting(system(l, 2), 2), 3) -- the map at 80%
    local d = system(l, 6, 2)
    same(d.anchorInfo.point, "BOTTOM") same(setting(d, 2), 0, "from the middle to the left") same(setting(d, 1), 1) same(setting(d, 4), 5)
    local b = system(l, 6, 1)
    same(b.anchorInfo.point, "TOPRIGHT") same(b.anchorInfo.offsetX, -174) same(setting(b, 3), 7, "seven a row, the next row under it") same(setting(b, 1), 0) same(setting(b, 2), 0)
    local g = system(l, 3, 4) same(g.anchorInfo.point .. g.anchorInfo.offsetX, "LEFT39", "the party stands off the edge")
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
    press(ui, "b", "right", "a")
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
    press(ui, "b", "right", "a")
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
    press(ui, "b", "right", "a")
    same(ui:IsShown(), false) same({ a.x, a.y, a.s, a.m, a.resets }, { 200, 300, 1, false, 1 }) same({ b.x, b.y, b.s, b.m, b.resets }, { 500, 400, 1.1, true, 0 })
    -- untouched on Cancel: not a call
    U.Editor.Open() press(ui, "b", "right", "a") same(a.resets, 1)
    -- Save keeps, without a reload; Reset one and all
    U.Editor.Open() go(U, "g2") press(ui, "up", "b", "a") same(b.y < 400, true) same(W.reloaded or false, false)
    U.Editor.Open() go(U, "g2") U.Editor.Do("RESET_ONE") same(b.resets, 1) same(a.resets, 1) U.Editor.Do("RESET_ALL") same(a.resets, 2)
    U.Editor.Do("SAVE")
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
        U.Editor.Press("b") U.Editor.Press("right") U.Editor.Press("a")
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
    for _, it in ipairs(win.list.items) do if it.text == "Часть" then it.run() same(db.on, false) it.run() same(db.on, true) it.extra() end end
    same(select(2, view.Peek()), "part")
    press(win, "right") same(db.size, 7) press(win, "right", "right", "right") same(db.size, 10)
    press(win, "left") same(db.size, 9)
    press(win, "down", "a") same(db.deep.a, false)
    press(win, "down", "right") same(db.mode, "y")
    same(W.on > 2, true)
    press(win, "b") same(select(2, view.Peek()), "parts")
    press(win, "rb") same(select(2, view.Peek()), "screen") press(win, "lb", "lb") same(select(2, view.Peek()), "share")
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

test("setup: the first setup comes once by itself and never into a fight", function()
    local E = editMode()
    local HG, U = load({ v = 1 }, box)
    same(U.Wizard.Peek(), nil)
    W.Fire("PLAYER_REGEN_DISABLED") W.combat = true
    W.Run(6) same(U.Wizard.Peek(), nil)
    W.combat = false W.Fire("PLAYER_REGEN_ENABLED")
    local win, step = U.Wizard.Peek()
    same(win:IsShown(), true) same(step, 1)
    press(win, "rb", "rb") W.Fire("PLAYER_REGEN_DISABLED") same(win:IsShown(), false)
    W.Fire("PLAYER_REGEN_ENABLED") same(win:IsShown(), true) same(select(2, U.Wizard.Peek()), 3)
    press(win, "rb", "a")
    same(E.saves, 1) same(U.DB().done, true) same(W.reloaded and true, true)
    HG, U = load({ v = 1, setup = { done = true } }, box) W.Run(6) same(U.Wizard.Peek(), nil)
    forget()
end)

test("setup: old addons go off with one press and come back", function()
    editMode()
    W.addons.EllesmereUI = true
    local HG, U = load(nil, function(h) h.Part{ key = "two", title = "Два", clash = { "EllesmereUI", "Nobody" } } end)
    same(U.OldAddons(), { "EllesmereUI" })
    U.Wizard.Open(3)
    local win = U.Wizard.Peek()
    same(win.list.items[2].text, "EllesmereUI") same(win.list.items[2].run, nil)
    local state, had = { EllesmereUI = 2, EllesmereUIBags = 2, HandheldTakko_CraftMax = 2, HandheldTakko = 0, Questie = 2 }, C_AddOns
    local names = { "EllesmereUI", "EllesmereUIBags", "HandheldTakko", "HandheldTakko_CraftMax", "Questie" }
    C_AddOns = setmetatable({ GetNumAddOns = function() return #names end, GetAddOnInfo = function(i) return names[i] end, GetAddOnEnableState = function(n) return state[n] end,
        DisableAddOn = function(n) state[n] = 0 end, EnableAddOn = function(n) state[n] = 2 end, SaveAddOns = function() end }, { __index = had })
    W.reloaded, W.combat = nil, true win.list.items[1].run() same(state.EllesmereUI, 2, "never in a fight") W.combat = false
    win.list.items[1].run()
    same(W.reloaded, true) same(state.EllesmereUI + state.EllesmereUIBags + state.HandheldTakko_CraftMax, 0) same(state.Questie, 2) same(U.DB().step, 4)
    same(U.OldKept(), { "EllesmereUI", "EllesmereUIBags", "HandheldTakko_CraftMax" })
    U.Wizard.Go(3) win.list.items[2].run() same(state.EllesmereUIBags, 2) same(state.HandheldTakko, 0, "was off before") same(U.OldKept(), nil)
    C_AddOns = had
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
        U.OpenWindow("screen") U.OpenWindow("share") U.Editor.Open() U.Editor.Press("right") U.Editor.Press("b") U.Editor.Press("a")
        forget()
        U.OpenWindow("screen") W.Run(6)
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

test("setup: a layout made for another screen is said once", function()
    local E = editMode()
    local HG, U = load()
    U.ApplyLayout()
    U.DB().shape = "16x9"
    W.printed = {}
    W.Run(6) W.Fire("DISPLAY_SIZE_CHANGED")
    same(#W.printed, 1)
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
-- every key the files ask for by name is there in both languages
test("setup: texts", function()
    local all = ""
    for _, f in ipairs({ "Text", "Pad", "Layout", "Editor", "Window", "Wizard", "Setup", "Share" }) do
        local h = io.open("PocketGUI/Setup/" .. f .. ".lua") all = all .. (f == "Text" and "" or h:read("*a")) h:close()
    end
    local h = io.open("PocketGUI/Setup/Text.lua") local text = h:read("*a") h:close()
    local en, ru = text:match("enUS = (%b{})"), text:match("ruRU = (%b{})")
    for key in all:gmatch("[^%w_]L%.([%w_]+)") do
        if not en:find("[%s{]" .. key .. " = ") or not ru:find("[%s{]" .. key .. " = ") then error("no text: " .. key) end
    end
    for key in en:gmatch("([%w_]+) = \"") do if not ru:find("[%s{]" .. key .. " = ") then error("no Russian text: " .. key) end end
end)
