-- Tests of the small helpers in Extras/, owned by their thread. W is the fake client, W.Load() starts the addon.
local W, test, same = ...

local pad, handlers, recipes, profs, pin, macros, callbacks
local function button(action)
    local b = CreateFrame("Button")
    b.action, b.icon = action, { SetVertexColor = function(s, r, g, bl) s.c = ("%.2f %.2f %.2f"):format(r, g, bl) end }
    b.RefreshRange, b.UpdateUsable = function() end, function(s) s.icon:SetVertexColor(1, 1, 1) end
    return b
end
local function game()
    pad, recipes, profs, macros, callbacks = true, {}, {}, {}, {}
    W.cvars = { GamepadShowAutoAuraTooltip = "1", GamepadShowPersistentInputLegend = "1" }
    W.bags, W.items, W.pet, W.class = {}, {}, nil, "PALADIN"
    Enum.InputDeviceInterfaceType, Enum.CraftingReagentType = { Gamepad = 2 }, { Basic = 1 }
    C_InputInterfaceStyle = { GetCurrentStyle = function() return pad and 2 or 0 end }
    handlers = { ADDON_ACTION_FORBIDDEN = "game" }
    GameEvent = { UnregisterInternalEvent = function(e) handlers[e] = nil end, RegisterInternalEvent = function(e, fn) handlers[e] = fn end,
        HandleAddonActionForbidden = function() handlers.shown = true end }
    ReloadUI = function() W.reloaded = true end
    -- the bag bar is protected: nothing about it in a fight
    BagsBar = CreateFrame("Frame", "BagsBar")
    BagsBar.Show = function(s) if W.combat then W.blocked[#W.blocked + 1] = "bags" end s.shown = true end
    BagsBar.Hide = function(s) s.shown = false end
    BagsBar:Hide()
    GamepadMainActionBarFrame = { PageUnit = { actionBars = { left = { actionButtons = { button(1), button(2), button(3) } } } } }
    HasAction = function(a) return a ~= 3 end
    W.usable, W.range = {}, {}
    C_ActionBar = { IsUsableAction = function(a) local u = W.usable[a] or { true, false } return u[1], u[2] end, IsActionInRange = function(a) return W.range[a] end }
    GetProfessions = function() return nil, 7 end
    GetProfessionInfo = function() return profs.name or "Горное дело", 136248, profs.rank or 74, 75, 0, 0, 186 end
    C_SkillInfo = { GetSkillLineInfoByID = function(id) if id == 43 then return { name = "Мечи", rank = profs.sword or 10, maxRank = 50 } end end }
    EventRegistry = { RegisterCallback = function(_, e, fn, owner) callbacks[e] = function(...) fn(owner, ...) end end }
    C_TradeSkillUI = { GetFilteredRecipeIDs = function() local t = {} for id in pairs(recipes) do t[#t + 1] = id end return t end,
        GetRecipeInfo = function(id) return { recipeID = id, name = recipes[id].name, learned = recipes[id].learned ~= false } end,
        GetRecipeSchematic = function(id) return recipes[id] end }
    pin = { icon = CreateFrame("Frame"), OnMouseEnter = "old" }
    pin.icon:SetScript("OnEnter", function() pin.over = true end)
    pin.icon:SetScript("OnLeave", function() pin.over = false end)
    WorldMapFrame = { EnumeratePinsByTemplate = function() local done return function() if not done then done = true return pin end end end }
    LibStub = function(name) return name == "HereBeDragons-Pins-2.0" and { worldmapProvider = { HandlePin = function() end } } or nil end
    UnitExists = function(u) return u == "player" or u == "pet" and W.pet ~= nil or u == "target" and W.target ~= nil end
    UnitLevel = function(u) if u == "pet" then return W.pet end return W.level end
    C_PetInfo = { CanPetEatItem = function(id) return W.items[id] and W.items[id].food or false end }
    C_Spell.GetSpellName = function(id) return id == 6991 and "Кормление питомца" or W.spells[id] and W.spells[id][1] end
    GetNumMacros = function() return 3, #macros end
    GetMacroInfo = function(i) local m = macros[i - 120] if m then return m.name, 1, m.body end end
    CreateMacro = function(name, _, body, mine) assert(mine and not W.combat) macros[#macros + 1] = { name = name, body = body } end
    EditMacro = function(i, name, _, body) assert(not W.combat) macros[i - 120].body = body end
    C_Item.GetItemInfo = function(id) local it = W.items[id] if it then return it.name, "", 1, it.ilvl, 1, "", "", 1, "", 1, it.sell or 0 end end
end
local function start(db) W.reloaded = nil return W.Load(db, game) end
local function find(text) for _, f in ipairs(W.frames) do for k, v in pairs(f) do
    if type(v) == "table" and type(rawget(v, "text")) == "string" and v.text:find(text, 1, true) then return f, k end end end end
local function color(i) return GamepadMainActionBarFrame.PageUnit.actionBars.left.actionButtons[i].icon.c end

test("extras: the pad's hints go quiet and come back", function()
    local HG = start()
    same(W.cvars.GamepadShowAutoAuraTooltip, "0") same(W.cvars.GamepadShowPersistentInputLegend, "0")
    HG.DB("padhints").noLegend = false HG.Extras.Hints()
    same(W.cvars.GamepadShowPersistentInputLegend, "1") same(W.cvars.GamepadShowAutoAuraTooltip, "0")
    HG.SetPart("padhints", false) same(W.cvars.GamepadShowAutoAuraTooltip, "1")
end)
test("extras: a blocked action is a card and one line", function()
    local HG = start()
    same(handlers.ADDON_ACTION_FORBIDDEN, nil) W.printed = {}
    W.Fire("PLAYER_REGEN_DISABLED")
    W.Fire("ADDON_ACTION_FORBIDDEN", "RXPGuides", "InteractUnit") W.Fire("ADDON_ACTION_FORBIDDEN", "RXPGuides", "InteractUnit")
    same(#W.printed, 1) local card = find("RXPGuides: InteractUnit") same(card.shown, true) same(card.title.text, "Заблокировано действий: 2")
    W.Fire("ADDON_ACTION_FORBIDDEN", W.Hide("x"), W.Hide("y")) same(card.text.text, "Аддон: ?")
    card.close.scripts.OnClick() same(card.shown, false)
    card.reload.scripts.OnClick() same(W.reloaded, true)
    W.Fire("PLAYER_REGEN_ENABLED")
    HG.SetPart("quiet", false) W.Fire("ADDON_ACTION_FORBIDDEN", "A", "B") same(card.shown, false)
    handlers.ADDON_ACTION_FORBIDDEN() same(handlers.shown, true, "the game's window is back")
end)
test("extras: a skill that went up floats and goes", function()
    local HG = start()
    W.Fire("SKILL_LINES_CHANGED") W.Run(.1) same(find("Горное дело"), nil, "nothing at the login")
    profs.rank = 75 W.Fire("CHAT_MSG_SKILL", W.Hide("x")) W.Fire("SKILL_LINES_CHANGED") W.Run(.2)
    local f = find("Горное дело") same(f.shown, true) same(f.main.text:find("+1", 1, true) ~= nil, true) same(f.sub.text:find("75 / 75", 1, true), 1)
    W.Run(3) same(f.shown, false)
    profs.sword = 11 W.Fire("SKILL_LINES_CHANGED") W.Run(.1) same(find("Мечи"), f, "weapons too, in the same frame")
    same(f.icon.texture, "Interface\\Icons\\INV_Sword_04", "with a picture") W.Run(3)
    HG.Extras.SkillWeapons(false) profs.sword = 12 W.Fire("SKILL_LINES_CHANGED") W.Run(.1) same(f.shown, false, "switched off")
    HG.Extras.SkillWeapons(true) profs.sword = W.Hide(13) W.Fire("SKILL_LINES_CHANGED") W.Run(.1) same(f.shown, false, "hidden in a fight")
    profs.sword = 14 W.Fire("PLAYER_REGEN_ENABLED") W.Run(.1) same(f.shown, true) same(f.main.text:find("+2", 1, true) ~= nil, true, "told after it") W.Run(3)
    profs.rank, profs.sword = 76, 15 W.Fire("SKILL_LINES_CHANGED") W.Run(.1)
    local low, high = find("Мечи"), find("Горное дело") if low.row == 0 then low, high = high, low end
    same(low.point[5] < high.point[5], true, "the second stands under the first, away from the guide's arrow") W.Run(3)
    profs.rank = 75 W.Fire("SKILL_LINES_CHANGED") W.Run(.1)
    profs.rank = 0 W.Fire("SKILL_LINES_CHANGED") W.Run(.1) profs.rank = 75 W.Fire("SKILL_LINES_CHANGED") W.Run(.1) same(f.shown, false, "an empty answer is no loss")
    HG.SetPart("skillpop", false) same(f.shown, false)
    HG.SetPart("skillpop", true) profs.name, profs.rank = W.Hide("x"), W.Hide(5) W.Fire("SKILL_LINES_CHANGED") W.Run(.1) same(f.shown, false, "hidden values")
end)
test("extras: weapon skills come on once in older saves", function()
    local HG = start({ v = 2, parts = { skillpop = { on = true, weapons = false } } })
    same(HG.DB("skillpop").weapons, true)
    HG.Extras.SkillWeapons(false) HG.SetPart("skillpop", false) HG.SetPart("skillpop", true)
    same(HG.DB("skillpop").weapons, false, "the player's own word stays")
end)
test("extras: the craft strip counts, and touches no window of the game", function()
    local HG = start()
    local function slot(id, n) return { reagents = { { itemID = id } }, quantityRequired = n, reagentType = 1 } end
    recipes[10] = { name = "Плащ", outputItemID = 900, quantityMin = 1, quantityMax = 1, reagentSlotSchematics = { slot(2589, 2), slot(2320, 1) } }
    recipes[11] = { name = "Сапоги", outputItemID = 901, quantityMin = 1, quantityMax = 1, reagentSlotSchematics = { slot(2589, 5) } }
    recipes[12] = { name = "Чужое", learned = false, outputItemID = 902, reagentSlotSchematics = { slot(2589, 1) } }
    W.bags = { [2589] = 7 }
    W.items = { [2589] = { name = "Льняная ткань" }, [2320] = { name = "Нить" }, [900] = { name = "Плащ", sell = 10 }, [901] = { name = "Сапоги", sell = 20 }, [902] = { sell = 9999 } }
    local choose = callbacks["ProfessionsRecipeListMixin.Event.OnRecipeSelected"]
    W.Fire("TRADE_SKILL_SHOW") choose({ recipeID = 10 }, "list") W.Run(.6)
    local strip = find("Можно сделать: 3") same(strip.shown, true)
    same(strip.top.text:find("3 Нить", 1, true) ~= nil, true, "the thread for all three") same(strip.low.text, "Выгоднее сдать: Плащ x3, 30")
    W.bags[2589] = 1 W.Fire("BAG_UPDATE_DELAYED") choose({ recipeID = 11 }) W.Run(.6)
    same(strip.top.text:find("Пока не хватает", 1, true), 1) same(strip.top.text:find("4 Льняная ткань", 1, true) ~= nil, true) same(strip.low.text, "")
    choose(nil) W.Fire("TRADE_SKILL_CLOSE") same(strip.shown, false)
    W.Fire("BAG_UPDATE_DELAYED") W.Run(.5) same(strip.shown, false)
    HG.SetPart("craft", false) W.Fire("TRADE_SKILL_SHOW") choose({ recipeID = 10 }) W.Run(.5) same(strip.shown, false)
end)
test("extras: the pet food macro is off at first, then follows the bags", function()
    local HG = start()
    W.pet, W.class = 20, "HUNTER"
    W.items = { [1] = { name = "a", ilvl = 25, food = true }, [2] = { name = "b", ilvl = 16, food = true }, [3] = { name = "c", ilvl = 5, food = true }, [4] = { name = "d", ilvl = 20 } }
    W.bags = { [1] = 5, [2] = 1, [3] = 9, [4] = 9 }
    W.Fire("BAG_UPDATE_DELAYED") W.Run(1) same(#macros, 0)
    HG.SetPart("petfood", true) W.Run(1) same(macros[1].name, "HG Feed") same(macros[1].body:match("item:(%d+)"), "2", "the cheapest that makes it happy")
    W.Fire("PLAYER_REGEN_DISABLED") W.bags[2] = 0 W.Fire("BAG_UPDATE_DELAYED") W.Run(1) same(macros[1].body:match("item:(%d+)"), "2")
    W.Fire("PLAYER_REGEN_ENABLED") W.Run(1) same(macros[1].body:match("item:(%d+)"), "1")
    W.bags[1] = 0 W.Fire("BAG_UPDATE_DELAYED") W.Run(1) same(macros[1].body:match("item:"), nil, "too low is refused")
    W.pet = W.Hide(20) W.Fire("UNIT_PET", "player") W.Run(1) same(#macros, 1)
    HG.SetPart("petfood", false) W.pet = 20 W.bags[1] = 1 W.Fire("BAG_UPDATE_DELAYED") W.Run(1) same(macros[1].body:match("item:"), nil)
    W.class, W.pet = "PALADIN", nil
    for i = 1, 30 do macros[i] = { name = "x" .. i, body = "" } end
    W.class, W.pet, W.printed = "HUNTER", 20, {} HG.SetPart("petfood", true) W.Run(1) same(#macros, 30) same(#W.printed, 1)
end)
test("extras: the bag bar shows with the pad, waits for a fight, hides again", function()
    local HG = start()
    same(HG.State("bagbar"), "off", "the pad opens the bags") same(BagsBar.shown, false)
    HG = start({ parts = { bagbar = { on = true } } }) same(HG.State("bagbar"), "off", "an older save is switched off once")
    HG.SetPart("bagbar", true) W.Run(.2) same(BagsBar.shown, true)
    W.Fire("PLAYER_REGEN_DISABLED") BagsBar:Hide() W.Run(.2) same(BagsBar.shown, false)
    W.Fire("PLAYER_REGEN_ENABLED") same(BagsBar.shown, true)
    HG.SetPart("bagbar", false) W.Run(.2) same(BagsBar.shown, false, "as the game had it")
    HG.SetPart("bagbar", true) W.Run(.2) same(BagsBar.shown, true)
    pad = false BagsBar:Hide() W.Run(.2) same(BagsBar.shown, false, "with mouse and keys the game decides")
end)
test("extras: icons go red out of range, hidden answers leave them alone", function()
    local HG = start()
    W.Run(1.2)
    local b = GamepadMainActionBarFrame.PageUnit.actionBars.left.actionButtons
    W.Fire("PLAYER_REGEN_DISABLED")
    W.range[1] = false b[1]:UpdateUsable() same(color(1), "0.85 0.15 0.15")
    b[1]:RefreshRange(true, true) same(color(1), "1.00 1.00 1.00")
    W.usable[2] = { false, true } b[2]:UpdateUsable() same(color(2), "0.85 0.15 0.15", "no mana")
    W.usable[2] = { false, false } b[2]:UpdateUsable() same(color(2), "0.40 0.40 0.40")
    W.usable[2] = { W.Hide(false), W.Hide(false) } b[2]:UpdateUsable() same(color(2), "1.00 1.00 1.00", "the game's own colour")
    b[2]:RefreshRange(W.Hide(true), W.Hide(false)) b[2]:RefreshRange(true, W.Hide(false)) W.range[2] = W.Hide(false) b[2]:UpdateUsable()
    b[3].icon.c = "x" b[3]:RefreshRange(true, false) same(color(3), "x", "an empty place")
    W.Fire("PLAYER_REGEN_ENABLED")
    b[1]:RefreshRange(true, false) same(color(1), "0.85 0.15 0.15")
    HG.SetPart("rangecolor", false) same(color(1), "1.00 1.00 1.00") b[1]:RefreshRange(true, false) same(color(1), "1.00 1.00 1.00")
end)
test("extras: the library's pins answer the cursor, and get their own back", function()
    local HG = start()
    pin.OnMouseEnter(pin) same(pin.over, true) pin.OnMouseLeave(pin) same(pin.over, false)
    pin.icon.shown = false pin.OnMouseEnter(pin) same(pin.over, false)
    HG.SetPart("maphover", false) same(pin.OnMouseEnter, "old") same(pin.OnMouseLeave, nil)
end)
test("extras: beside Takko they stand back, and nothing of the game may be missing", function()
    local names = { quiet = "QuietPopups", skillpop = "SkillPop", craft = "CraftMax", petfood = "PetFoodPicker", bagbar = "BagBar", rangecolor = "RangeColor", maphover = "MapHover" }
    for _, n in pairs(names) do W.addons["HandheldTakko_" .. n] = true end
    local HG = start({ v = 2, parts = { petfood = { on = true }, bagbar = { on = true }, skillpop = { weapons = 5 }, padhints = 3 } })
    for key in pairs(names) do same(HG.State(key), "clash", key) end
    same(handlers.ADDON_ACTION_FORBIDDEN, "game") same(BagsBar.shown, false) same(pin.OnMouseEnter, "old")
    W.addons = {}
    HG = W.Load(nil, function() game() GameEvent, BagsBar, GamepadMainActionBarFrame, LibStub, C_InputInterfaceStyle, C_SkillInfo, W.cvars = nil, nil, nil, nil, nil, nil, {} end)
    for key in pairs(names) do HG.SetPart(key, true) W.Run(.2) same(HG.State(key), "on", key) HG.SetPart(key, false) end
    GetProfessions, EventRegistry = function() end, { RegisterCallback = function() end }
end)

test("tempo: its button stands over the farm counter, comes back from its own placing, and gets its place back", function()
    W.Screen(1024, 768)
    local calls = 0
    OxgleSequencesButton = CreateFrame("Button", "OxgleSequencesButton", UIParent)
    OxgleSequences = { Engine = { ApplyPosition = function() calls = calls + 1 OxgleSequencesButton:ClearAllPoints() OxgleSequencesButton:SetPoint("CENTER", UIParent, "CENTER", 0, -165) end } }
    W.Load() W.Run(3)
    local function at() local p = OxgleSequencesButton.point return p[3], p[4], p[5] end
    local rel, x, y = at() same(rel, "BOTTOM") same(x, 512 - 512) same(y, 768 - 700)
    OxgleSequences.Engine:ApplyPosition() rel, x = at() same(rel, "BOTTOM") same(x, 0, "Tempo placed itself: ours again")
    W.HG.GuestMove("Tempo", 100, 100) rel, x, y = at() same(x, 126 - 512) same(y, 768 - 126)
    W.HG.GuestReset("Tempo") rel, x = at() same(x, 0)
    W.HG.parts.tempo.disable(W.HG.DB("tempo")) same(at(), "CENTER")
    OxgleSequences, OxgleSequencesButton = nil, nil
end)

test("tip: a creature's tooltip is short, only the open goals, two of them; hidden names stay the game's", function()
    local hooks = {}
    Enum.TooltipDataLineType = { QuestObjective = 8, QuestTitle = 17 } Enum.TooltipDataType = { Unit = 2 }
    local keep, keepHook, keepUnit, pre, seen, units = GameTooltip, hooksecurefunc, UnitExists, nil, 0, { mouseover = true }
    local tip = { shown = false }
    function tip:IsForbidden() return false end function tip:IsShown() return self.shown end
    function tip:HookScript(k, fn) hooks[k] = fn end
    function tip:Hide() self.shown = false end function tip:FadeOut() self.shown = false end
    function tip:Show() if not self.shown then self.shown = true seen = seen + 1 if hooks.OnShow then hooks.OnShow() end end end
    GameTooltip = tip
    hooksecurefunc = function(t, k, fn) if t ~= tip then return keepHook(t, k, fn) end local was = t[k] t[k] = function(...) was(...) fn(...) end end
    UnitExists = function(u) if units[u] ~= nil then return units[u] end return keepUnit(u) end
    TooltipDataProcessor = { AddTooltipPreCall = function(_, fn) pre = fn end, AddTooltipPostCall = function() end }
    -- what the client does: SetOwner hides, then the lines, then Show, unless a pre call answers true
    local function fill(d) tip.shown = false if not pre(tip, d) then tip:Show() end end
    local now, keepTime = 100, GetTime
    W.Load() W.Run(1)
    local function line(t, k, done) return { type = k or 0, leftText = t, completed = done } end
    local data = { lines = { line("Boar"), line("Level 22"), line("Quest", 17), line("- Boar slain: 3/8", 8, false), line("Tusk: 2/2", 8, false), line("Hoof: 0/4", 8), line("Ear: 1/3", 8) } }
    GetTime = function() return now end
    local plate = function(dt) now = now + dt if PocketGUITip.shown then PocketGUITip.scripts.OnUpdate() end return PocketGUITip.shown end
    fill(data) same(seen, 0, "the game's own never shows") same(PocketGUITip.shown, true)
    same(#W.HG.QuestLines(data), 3) same(W.HG.QuestLines(data)[1], "Boar slain: 3/8")
    for i = 1, 60 do -- filled anew ten times a second, with the game taking it away in between
        if i % 3 == 0 then tip:FadeOut() elseif i % 3 == 1 then tip:Hide() end
        same(plate(.05), true, "no gap in our plate") fill(data) same(plate(.05), true)
    end
    same(seen, 0, "not once in six seconds")
    tip:FadeOut() same(plate(.1), true) same(plate(.3), false, "gone with the creature")
    fill(data) units.mouseover = false plate(1.1) same(plate(.4), false, "gone without a word") units.mouseover = true
    fill(data) tip:Show() same(PocketGUITip.shown, false, "an item's tooltip is the game's") same(seen, 1) tip:Hide()
    fill({ lines = { line(W.Hide and W.Hide("Boss") or 5) } }) same(seen, 2, "a hidden name") same(PocketGUITip.shown, false)
    W.HG.SetPart("tip", false) fill(data) same(seen, 3, "switched off: the game's own") same(PocketGUITip.shown, false)
    GetTime, hooksecurefunc, UnitExists = keepTime, keepHook, keepUnit
    GameTooltip, TooltipDataProcessor = keep, nil
end)

test("tip: narrower beside the farm counter, full where there is room", function()
    local keep, keepTip = PocketNeatsFarm, GameTooltip
    W.Load() W.Run(1)
    GameTooltip = { IsForbidden = function() return false end }
    local lines = { { type = 0, leftText = "Boar" }, { type = 0, leftText = "Level 22" } }
    local function show() W.HG.ShowTip{ lines = lines } return PocketGUITip.w end
    PocketNeatsFarm = nil
    show()
    local function at(f, l, r, t, b) f.GetLeft, f.GetRight, f.GetTop, f.GetBottom = function() return l end, function() return r end, function() return t end, function() return b end end
    at(PocketGUITip, 824, 1024, 25, 0)
    same(show(), 200, "no farm counter")
    local shown = true
    PocketNeatsFarm = { IsVisible = function() return shown end, GetEffectiveScale = function() return 1 end }
    at(PocketNeatsFarm, 722, 872, 40, 4) same(show(), 150, "between the counter and the edge")
    same(PocketGUITip.w <= 1024 - 872 - 2, true)
    at(PocketNeatsFarm, 893 - 341, 1043 - 341, 40, 4) same(show(), 200, "a wide screen has room")
    at(PocketNeatsFarm, 722, 872, 140, 104) same(show(), 200, "a counter that stands higher")
    at(PocketNeatsFarm, 850, 1000, 40, 4) same(show(), 120, "never narrower than that")
    if W.Hide then at(PocketNeatsFarm, W.Hide(722), 872, 40, 4) same(show(), 200, "a hidden number") end
    at(PocketNeatsFarm, 722, 872, 40, 4) shown = false same(show(), 200, "a hidden counter")
    PocketNeatsFarm, GameTooltip = keep, keepTip
end)

test("zoom: a tap is one step, a held finger goes on, and the pad of ZoomPad steps back and comes again", function()
    local keepIn, keepOut, keepPad, keepDB = CameraZoomIn, CameraZoomOut, ZoomPadFrame, ZoomPadDB
    local near, far = 0, 0
    CameraZoomIn = function(n) near = near + n end CameraZoomOut = function(n) far = far + n end
    ZoomPadDB = { shown = true }
    ZoomPadFrame = CreateFrame("Frame", "ZoomPadFrame") ZoomPadFrame:Show()
    W.Load() W.Run(1)
    local f = PocketGUIZoom
    same(f:IsShown(), true) same(ZoomPadFrame:IsShown(), false, "never two pairs")
    local function press(b, secs)
        b.scripts.OnMouseDown(b, "LeftButton")
        for _ = 1, math.floor(secs / .05 + .5) do b.scripts.OnUpdate(b, .05) end
        b.scripts.OnMouseUp(b, "LeftButton")
    end
    press(f.near, .1) same(near, 2, "one tap, one step") same(far, 0)
    press(f.out, .1) same(far, 2)
    near = 0 press(f.near, 1.3) same(near >= 16 and near <= 26, true, "held: again and again")
    local was = near f.near.scripts.OnUpdate(f.near, 1) same(near, was, "let go: it stops")
    f.near.scripts.OnMouseDown(f.near, "LeftButton") f.near.scripts.OnHide(f.near) f.near.scripts.OnUpdate(f.near, 1) same(near, was, "hidden while held: it stops")
    f.near.scripts.OnMouseDown(f.near, "RightButton") f.near.scripts.OnMouseUp(f.near, "RightButton") same(near, was, "only a finger or the left button")
    same(ZoomPadDB.shown, true, "its settings are its own")
    W.HG.SetPart("zoom", false) same(f:IsShown(), false) same(ZoomPadFrame:IsShown(), true, "switched off: ZoomPad's come back")
    W.HG.SetPart("zoom", true) same(ZoomPadFrame:IsShown(), false)
    ZoomPadDB.shown = false W.HG.SetPart("zoom", false) same(ZoomPadFrame:IsShown(), false, "the player had hidden it")
    CameraZoomIn, CameraZoomOut, ZoomPadFrame, ZoomPadDB = keepIn, keepOut, keepPad, keepDB
end)
