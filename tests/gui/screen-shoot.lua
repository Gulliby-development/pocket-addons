-- The whole screen from the real code, with Pocket Neats and Pocket Helper's places beside it:
-- cd gulli-toolkit; lua5.1 <repo>/tests/gui/screen-shoot.lua <repo> <repo> <repo> <out folder> [wide|tight]
-- Writes guide, guide-kill, guide-ask, solo, party and chat as HTML (tools/preview/shoot.js makes PNGs) and names what lies over what.
local HGROOT, PNROOT, PHROOT, OUT, WIDE = arg[1], arg[2], arg[3], arg[4], arg[5]
local SW, SH = WIDE and 1365 or 1024, 768
ROOT, Preview = PNROOT, true
local R = dofile("tools/preview/frames.lua")
local W = dofile(PNROOT .. "/tests/neats/wow.lua")
R.Install(W) R.Reset(SW, SH) UIParent = R.UIParent
rawset(UIParent, "GetEffectiveScale", function() return 1 end)
GameFontHighlight = true
local I = "Interface\\Icons\\"
local PIC = { [135959] = "Spell_Holy_RighteousFury", [132347] = "Spell_Holy_SealOfMight", [135974] = "Ability_ThunderBolt", [135291] = "INV_Hammer_01", [136248] = "Trade_Mining" }
local ROUND = "x\\Media\\Round"
local function say(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end io.stderr:write(table.concat(t, " "), "\n") end

---------------------------------------------------------------------------
-- Frames that draw bars, round pictures and hidden values
local BARS, FS = {}, {}
local function peek(o, k)
    local fn = o[k]
    rawset(o, k, function(self, ...)
        local a, n = { ... }, select("#", ...)
        for i = 1, n do a[i] = W.Peek(a[i]) end
        return fn(self, unpack(a, 1, n))
    end)
end
local function picture(t)
    local st = t.SetTexture
    rawset(t, "SetTexture", function(o, x, ...)
        x = W.Peek(x)
        if tostring(x):find("TempPortraitAlphaMask") then x = ROUND end
        return st(o, PIC[x] and I .. PIC[x] or x, ...)
    end)
    rawset(t, "SetVertexColorFromBoolean", function(o, v, a, b) o:SetVertexColor(unpack(W.Peek(v) and a or b)) end)
    return t
end
local make = CreateFrame
local AURAS = {}
CreateFrame = function(k, n, p, tpl)
    local f = make(k, n, p, tpl)
    local cfs, ct = f.CreateFontString, f.CreateTexture
    rawset(f, "CreateTexture", function(self, ...) return picture(ct(self, ...)) end)
    rawset(f, "CreateFontString", function(self, a, b) local s = cfs(self, a, b) s:SetFont("Fonts\\FRIZQT__.TTF", 12, "") peek(s, "SetText") peek(s, "SetFormattedText") FS[#FS + 1] = s return s end)
    rawset(f, "SetAlphaFromBoolean", function(s, v, a, b) s:SetAlpha(W.Peek(v) and a or b) end)
    rawset(f, "GetHitRectInsets", function() return 0, 0, 0, 0 end)
    rawset(f, "IsForbidden", function() return false end) rawset(f, "IsProtected", function() return false end)
    rawset(f, "GetEffectiveAlpha", function(s) local a = 1 while s do a = a * (s.__alpha or 1) s = s.__parent end return a end)
    rawset(f, "GetRegions", function(s) return unpack(s.__regions) end) rawset(f, "GetChildren", function(s) return unpack(s.__children) end)
    rawset(f, "IsObjectType", function(s, x) return s.__kind == x end) rawset(f, "HasScript", function() return true end)
    rawset(f, "GetEffectiveScale", function() return 1 end)
    if k == "StatusBar" then
        local t, lo, hi, v = f:CreateTexture(nil, "ARTWORK"), 0, 1, 0
        t:SetColorTexture(1, 1, 1, 1)
        t:SetPoint("TOPLEFT") t:SetPoint("BOTTOMLEFT")
        BARS[#BARS + 1] = function() t:SetWidth(math.max(.01, f:GetWidth() * math.min(1, (v - lo) / math.max(1e-6, hi - lo)))) end
        rawset(f, "GetStatusBarTexture", function() return t end)
        rawset(f, "SetStatusBarColor", function(_, r, g, b, a) t:SetColorTexture(r, g, b, a or 1) end)
        rawset(f, "SetValue", function(_, x) v = x end)
        rawset(f, "SetMinMaxValues", function(_, a, b) lo, hi = a, b end)
        rawset(f, "SetTimerDuration", function() lo, hi, v = 0, 1, .55 end)
        peek(f, "SetValue") peek(f, "SetMinMaxValues")
    elseif k == "AuraContainer" then
        AURAS[#AURAS + 1] = f f.groups = {}
        rawset(f, "SetUnit", function(s, u) s.unit = u end)
        rawset(f, "SetFlowLayoutMaximumLineSize", function(s, w) s.line = w end)
        rawset(f, "AddAuraGroup", function(s, key, _, o)
            local g = { key = key, b = {}, o = o } s.groups[#s.groups + 1] = g
        end)
    end
    return f
end
-- so many effects of each kind on a unit, laid out as the game's container does
local HAVE = { target = { mine = 3, buffs = 1, others = 5 }, party1 = { off = 1 }, focus = { mine = 2 } }
local AI = { mine = "Spell_Holy_SealOfMight", buffs = "Spell_Nature_Regeneration", others = "Spell_Shadow_ShadowWordPain", off = "Spell_Nature_NullifyDisease" }
local function auras()
    for _, c in ipairs(AURAS) do
        local x, y = 0, 0
        for _, g in ipairs(c.groups) do
            local size = g.o.layout.elementWidth
            if x > 0 then x = x + g.o.layout.groupSpacing end
            for i = 1, math.min(g.o.maxFrameCount, (HAVE[c.unit] or {})[g.key] or 0) do
                local b = CreateFrame("Button", nil, c)
                for _, m in ipairs({ "SetIcon", "SetDurationCooldown", "SetApplicationCount", "AddDispelTypeTexture" }) do rawset(b, m, function(_, r) if m == "SetIcon" then r:SetTexture(I .. AI[g.key]) end end) end
                g.o.initializeFrame(b)
                if x + size > c.line then x, y = 0, y + size + 3 end
                b:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", x, y)
                x = x + size + 3
            end
        end
    end
end

---------------------------------------------------------------------------
-- Who is there
local world = { player = { name = "Гулли", class = "PALADIN", player = true, level = 20, hp = 1248, max = 1451, power = 61, pmax = 100 } }
local function u(k, d) return function(unit) local w = world[unit] if not w then return d end if w[k] == nil then return d end return w[k] end end
CreateColor = function(r, g, b, a) return { r, g, b, a } end
AnchorUtil = { FlowDirection = { Right = 1, Up = 2 } }
Enum.CustomAuraButtonDispelTypeTextureStyle = { PreserveAsset = 3 }
CurveConstants = { ScaleTo100 = {} }
W.addons.Blizzard_AuraContainer = true
UnitName, UnitLevel, UnitHealth, UnitHealthMax, UnitPower, UnitPowerMax = u("name"), u("level", 0), u("hp", 0), u("max", 0), u("power", 0), u("pmax", 0)
UnitHealthPercent = function(x) return world[x] and world[x].hp / world[x].max * 100 or 0 end
UnitPowerType = function(x) return 0, world[x] and world[x].token or "MANA" end
UnitClass = function(x) return "?", world[x] and world[x].class end
UnitExists = function(x) return world[x] ~= nil end
UnitIsPlayer, UnitIsConnected, UnitIsDeadOrGhost, UnitIsGhost = u("player", false), u("online", true), u("dead", false), function() return false end
UnitIsTapDenied, UnitReaction, UnitClassification = function() return false end, u("reaction"), u("kind", "normal")
UnitCanAttack = function(_, x) return world[x] and (world[x].reaction or 5) <= 4 or false end
UnitInRange, UnitIsGroupLeader, GetRaidTargetIndex, GetReadyCheckStatus = u("near", true), u("leader", false), function() end, function() end
UnitCastingInfo = function(x) local c = world[x] and world[x].cast if c then return c[1], c[1], I .. c[2], c[3], c[4], false, "id", false, 5 end end
UnitChannelInfo = function() end
UnitCastingDuration, UnitChannelDuration = function() return "cast" end, function() return "channel" end
local FACE = { PALADIN = { .96, .55, .73 }, WARRIOR = { .78, .61, .43 }, PRIEST = { .9, .9, .95 }, MAGE = { .25, .78, .92 }, HUNTER = { .67, .83, .45 } }
SetPortraitTexture = function(t, x) t:SetTexture(ROUND) local c = FACE[world[x] and world[x].class] or { .45, .36, .28 } t:SetVertexColor(c[1] * .5, c[2] * .5, c[3] * .5, 1) end
C_PetInfo = { GetPetHappiness = function() return world.pet and 3 end }
HasPetUI, GetComboPoints = function() return world.pet ~= nil, world.pet ~= nil end, function() return 0 end
UnitXP, UnitXPMax, GetXPExhaustion = function() return 9400 end, function() return 21300 end, function() return 5200 end
UnitThreatSituation = function(u) return (u == "player" and not (IsInGroup and IsInGroup()) or u == "party2" or u == "raid10" or u:find("^target")) and 3 or 0 end
GameRulesUtil = { IsPlayerAtEffectiveMaxLevel = function() return false end }
local forms = { { "Spell_Holy_SealOfProtection", false }, { "Spell_Holy_AuraOfLight", true }, { "Spell_Holy_MindSooth", false },
    { "Spell_Shadow_SealOfKings", false }, { "Spell_Frost_WizardMark", false }, { "Spell_Fire_SealOfFire", false } }
GetNumShapeshiftForms = function() return #forms end
GetShapeshiftFormInfo = function(i) local f = forms[i] if f then return I .. f[1], f[2], true, 100 + i end end
GetShapeshiftFormCooldown = function() return 0, 0, 1 end
GetProfessionInfo, C_InputInterfaceStyle = function() end, { GetCurrentStyle = function() return 1 end }
Enum.InputDeviceInterfaceType = { Mkb = 0, Gamepad = 1 }
Enum.StatusBarInterpolation, Enum.StatusBarTimerDirection = { Immediate = 0 }, { ElapsedTime = 0, RemainingTime = 1 }
local quests = { { 1, "Угроза с равнин", { "Клык равнинного волка: 2/8", "Шкура кодо: 1/3" } }, { 2, "Послание вождя", {}, true }, { 3, "Свинокуры Степей", { "Свинокур-разведчик убит: 6/10" } } }
local function q(id) for _, x in ipairs(quests) do if x[1] == id then return x end end end
C_QuestLog = { GetNumQuestWatches = function() return #quests end, GetQuestIDForQuestWatchIndex = function(i) return quests[i] and quests[i][1] end, GetTitleForQuestID = function(id) return q(id)[2] end,
    GetQuestObjectives = function(id) local o = {} for _, t in ipairs(q(id)[3]) do o[#o + 1] = { text = t } end return o end, IsComplete = function(id) return q(id)[4] end, IsFailed = function() return false end, GetLogIndexForQuestID = function(id) return id end }
C_SuperTrack.GetSuperTrackedQuestID = function() return 1 end
GetQuestLogSpecialItemInfo = function(i) if i == 3 then return "|Hitem:5||h", I .. "INV_Misc_Horn_01", 1, false end end
GetQuestLogSpecialItemCooldown = function() return 0, 0, 1 end
GetMinimapZoneText, GetGameTime = function() return "Перекрёсток" end, function() return 4, 20 end
EventRegistry = EventRegistry or { RegisterCallback = function() end }
GameTooltip.IsForbidden = function() return false end
W.cvars.nameplateStyle = "1"

---------------------------------------------------------------------------
-- The game's own frames, standing where our Edit Mode layout puts them
Enum.TooltipDataLineType = { QuestObjective = 8 } GameTooltip.GetAlpha = function() return 1 end
local ns = {}
local function loader(root, path)
    path = path:gsub("\\", "/")
    if path:match("%.xml$") then
        local f = assert(io.open(root .. path)) local dir = path:match("^(.-)[^/]*$")
        for file in f:read("*a"):gmatch('<Script%s+file="(.-)"') do loader(root, dir .. file) end f:close()
    else assert(loadfile(root .. path))("PocketGUI", ns) end
end
for line in io.lines(HGROOT .. "/PocketGUI/PocketGUI.toc") do line = line:gsub("%s+$", "") if line ~= "" and not line:match("^#") then loader(HGROOT .. "/PocketGUI/", line) end end
local HG = ns.HG
local db = { v = 1, setup = { done = true }, parts = { chat = { folded = true } } }
PocketGUIDB = db db.tight = WIDE == "tight" or nil
HG.db = { v = 1, tight = db.tight, parts = {}, places = {}, cvars = {} }
local Y, stands = ns.Setup.Layout, {}
local oldDB = ns.Setup.DB ns.Setup.DB = function() return { game = {} } end
for _, g in ipairs(Y.GAME) do local point, x, y, s = Y.PlaceOf(g.key) stands[g.key] = { point, x, y, g.w * s, g.h * s } end
ns.Setup.DB = oldDB HG.db = nil
local function stand(key, name, w, h)
    local s = stands[key]
    local f = CreateFrame("Button", name, UIParent)
    f:SetSize(w or s[4], h or s[5]) f:SetPoint(s[1], UIParent, s[1], s[2], s[3]) f.gamekey = key
    return f
end
local function piece(f, ...) for _, k in ipairs({ ... }) do local c = CreateFrame("Frame", nil, f) c:SetAllPoints() f[k] = c end end
local function inks(f, c) local t = f:CreateTexture(nil, "BACKGROUND") t:SetAllPoints() t:SetColorTexture(unpack(c)) return t end
piece(stand("player", "PlayerFrame"), "PlayerFrameContainer", "PlayerFrameContent")
for n, k in pairs({ TargetFrame = "target", FocusFrame = "focus" }) do
    local f = stand(k, n) piece(f, "TargetFrameContainer", "TargetFrameContent", "spellbar") f:Hide()
    local t = CreateFrame("Button", n .. "ToT", f) t:SetSize(120, 49) t:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 12, 10)
end
stand("pet", "PetFrame"):Hide()
PartyFrame = stand("party", "PartyFrame") PartyFrame:Hide() rawset(PartyFrame, "Background", false)
for i = 1, 4 do rawset(PartyFrame, "MemberFrame" .. i, false) end
Minimap = stand("map", "Minimap") inks(Minimap, { .24, .34, .2, 1 })
rawset(Minimap, "GetZoom", function() return 0 end)
MinimapCluster, MinimapBackdrop = CreateFrame("Frame"), CreateFrame("Frame", nil, Minimap)
MinimapCluster:SetSize(200, 200) MinimapCluster:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -HG.Inset(), 0) MinimapCluster.UpdateMinimapConfig = function() end
for _, k in ipairs({ "ZoneTextButton", "Tracking", "DielFrame", "IndicatorFrame" }) do rawset(MinimapCluster, k, false) end rawset(MinimapBackdrop, "StaticOverlayTexture", false)
for key, row in pairs({ buffs = { "BuffFrame", { "Spell_Holy_SealOfWisdom", "Spell_Holy_FistOfJustice", "INV_Potion_56", "INV_Potion_91", "Spell_Holy_SealOfMight", "Spell_Nature_Regeneration", "Spell_Holy_DevotionAura", "Spell_Nature_NullifyDisease", "Trade_Mining" } }, debuffs = { "DebuffFrame", { "Spell_Nature_CorrosiveBreath", "Spell_Shadow_ShadowWordPain" } } }) do
    local f = stand(key, row[1]) f.auraFrames = {}
    for i, icon in ipairs(row[2]) do
        local a = CreateFrame("Button", nil, f) a:SetSize(30, 40) if key == "debuffs" then a:SetPoint("BOTTOMRIGHT", -(i - 1) * 35, 0) else a:SetPoint("TOPRIGHT", -15 - (i - 1) % 7 * 35, -math.floor((i - 1) / 7) * 45) end
        a.Icon = a:CreateTexture(nil, "BACKGROUND") a.Icon:SetTexture(I .. icon) a.Icon:SetSize(30, 30) a.Icon:SetPoint(key == "debuffs" and "BOTTOM" or "TOP")
        a.Duration = a:CreateFontString() a.Duration:SetPoint("TOP", a.Icon, "BOTTOM", 0, -1) a.Duration:SetText(({ "24 м", "4 м", "51 м" })[(i - 1) % 3 + 1])
        rawset(a.Duration, "GetFontObject", function() return "x" end) rawset(a.Duration, "GetDrawLayer", function() end)
        a.Count = a:CreateFontString() rawset(a.Count, "GetFontObject", function() return "x" end)
        f.auraFrames[i] = a
    end
end
ObjectiveTrackerFrame = CreateFrame("Frame", "ObjectiveTrackerFrame", UIParent)
for _, n in ipairs({ "PlayerCastingBarFrame", "StatusTrackingBarManager", "StanceBar", "MultiBarBottomLeft", "MultiBarRight", "MultiBar5" }) do CreateFrame("Frame", n, UIParent) end
-- the pad's bar: two crosses, as Handheld Takko's screen has them
local pad = stand("pad")
local ACT = { "Spell_Holy_SealOfMight", "Spell_Holy_RighteousFury", "Spell_Holy_HolyBolt", "Spell_Holy_SealOfProtection", "Ability_ThunderBolt", "Spell_Holy_LayOnHands", "INV_Potion_54", "INV_Misc_Food_14" }
for c = 0, 1 do for i, d in ipairs({ { 0, 1 }, { -1, 0 }, { 1, 0 }, { 0, -1 } }) do
    local b = CreateFrame("Button", nil, pad) b:SetSize(34, 34) b:SetPoint("BOTTOM", (c == 0 and -90 or 90) + d[1] * 35, 45 + d[2] * 35)
    inks(b, { 0, 0, 0, 1 }) local t = b:CreateTexture() t:SetPoint("CENTER") t:SetSize(32, 32) t:SetTexture(I .. ACT[c * 4 + i])
end end
-- the chat: a dock with two windows
GENERAL_CHAT_DOCK = { DOCKED_CHAT_FRAMES = {} }
for i = 1, 2 do
    local f = stand("chat", "ChatFrame" .. i) f.editBox, f.buttonFrame = CreateFrame("EditBox"), CreateFrame("Frame") f:SetShown(i == 1)
    local tab = CreateFrame("Button", "ChatFrame" .. i .. "Tab", UIParent) tab:SetSize(64, 24) tab:SetPoint("BOTTOMLEFT", f, "TOPLEFT", (i - 1) * 68, 2)
    local ts = tab:CreateFontString() ts:SetPoint("CENTER") ts:SetText(i == 1 and "Общий" or "Бой") ts:SetTextColor(1, .82, 0)
    GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES[i] = f
    if i == 1 then for k, t in ipairs({ "[Общий] Лира: кто в Курганы?", "|cff55ff55[Гильдия] Тарн: собираемся в девять|r", "|cffff80ff[Гром] шепчет: привет, есть места?|r" }) do
        local s = f:CreateFontString() s:SetPoint("BOTTOMLEFT", 6, (3 - k) * 18 + 6) s:SetText(t) s:SetTextColor(1, 1, 1) end end
end
local dock = CreateFrame("Frame", "GeneralDockManager", UIParent) dock:SetPoint("BOTTOMLEFT", ChatFrame1, "TOPLEFT") dock:SetSize(430, 26)
CreateFrame("Button", "ChatFrameMenuButton", UIParent) rawset(ChatFrameMenuButton, "GetName", function() return "ChatFrameMenuButton" end)
FCF_GetCurrentChatFrame = function() return ChatFrame1 end
-- Tempo's round button, only sketched
OxgleSequencesButton = CreateFrame("Button", "OxgleSequencesButton", UIParent) OxgleSequencesButton:SetSize(52, 52) OxgleSequencesButton:SetPoint("CENTER", 0, -165)
do local b = OxgleSequencesButton local r = b:CreateTexture(nil, "BACKGROUND") r:SetTexture(ROUND) r:SetVertexColor(.98, .75, .3, 1) r:SetPoint("CENTER") r:SetSize(56, 56)
    local t = b:CreateTexture(nil, "ARTWORK") t:SetPoint("CENTER") t:SetSize(40, 40) t:SetTexture(I .. "Ability_ThunderBolt")
    local k = b:CreateFontString() k:SetFont("FiraSans-Bold", 12, "") k:SetPoint("TOP", b, "BOTTOM", 0, -3) k:SetText("F10") k:SetTextColor(1, 1, 1)
    for i, x in ipairs({ -8, -46 }) do local h = b:CreateTexture(nil, "ARTWORK") h:SetSize(34, 34) h:SetPoint("RIGHT", b, "LEFT", x, 0) h:SetTexture(I .. ({ "Spell_Holy_SealOfProtection", "Spell_Holy_LayOnHands" })[i]) end end
LayerAnarchy_Swap, W.addons.LayerAnarchy, LayerAnarchyDB = function() end, true, { settings = {} } SlashCmdList.LAYERANARCHY = function() end

---------------------------------------------------------------------------
-- Polestar, answering as the real one does (steps of its Barrens guide), its arrow and buttons only sketched
local pole = io.open(HGROOT .. "/tests/gui/parts/guide.lua"):read("*a"):match("^(.-)\nlocal STEP")
pole = assert(loadstring(pole .. "\nreturn pole, goal, function() return state end"))
local POLE, goal, poleState = pole(W, function() end, function() end)
local STEPS = {
    { title = "The Crossroads", note = "Вы приходите с заставы Far Watch Post. Заргх и Сергра Черный Шип стоят у таверны, Хелбрим и Газрог у северных ворот; Деврак, Торк и Дарсок на площадке башни.", focus = 4, current = 6,
        groups = { { name = "Заргх" }, { name = "Сергра Черный Шип" }, { name = "Газрог" }, { name = "Аптекарь Хелбрим" }, { name = "Деврак" }, { name = "Торк" }, { name = "Дарсок Быстрый Нож" } },
        goals = { goal("accept", "a", { status = "done" }), goal("accept", "a", { status = "done", group = 2 }), goal("accept", "a", { status = "done", group = 3 }), goal("accept", "a", { status = "skipped", group = 3 }), goal("turnin", "Сдать «Образец для Хелбрима»", { group = 4 }),
            goal("accept", "Принять «Управляющий пристанью Головокружилкинc»", { group = 4 }), goal("accept", "Принять «Споры грибов»", { group = 4 }), goal("getfp", "x", { group = 5 }), goal("accept", "x", { group = 6 }), goal("accept", "x", { group = 7 }) } },
    { title = "Лагерь Иглогривых", note = "Водоискатели и терноплеты в западной половине, охотники в середине. Осторожно: пожиратели плоти и берсерки (18-19) элита; они стоят в северо-восточной части лагеря, рядом с ящиками.", current = 1,
        goals = { goal("kill", "Убить Водоискатель из племени Иглогривых", { progress = { cur = 3, max = 8 } }), goal("kill", "Убить Терноплет из племени Иглогривых", { progress = { cur = 1, max = 8 } }), goal("kill", "Убить Охотник из племени Иглогривых", { progress = { cur = 0, max = 8 } }), goal("collect", "Собрать Ящики с припасами для Перекрестка", { progress = { cur = 0, max = 1 } }) } },
    { title = "Торк", note = "Ящики с припасами лежат в северо-восточной части лагеря Иглогривов: нужна группа из 3. Пропустите, если вы один.", current = 1, focus = 1, groups = { { name = "Торк" } }, goals = { goal("accept", "Принять «Снабжение Перекрестка»") } },
}
local long = {} -- far more than fits: twelve long goals, a question and the open menu
for i = 1, 12 do long[i] = goal("collect", "Убить Водоискатель из племени Иглогривых и добыть Огненная смола номер " .. i, { progress = { cur = i, max = 20 } }) end
STEPS[4] = { title = "Лагерь Иглогривых: кабанолюды для NPC Торк", note = STEPS[2].note, current = 1, goals = long }
for i, s in ipairs(STEPS) do s.index = i end
if not os.getenv("NOGUIDE") then
    POLE(STEPS)
    local at = { 3, 6, 4, 7 }
    Polestar.UI.StepNo = function(i) return at[i] end Polestar.UI.StepTotal = function() return 104 end
    Polestar.API.GetProgressSnapshot = function() return { schemaVersion = 1, state = "active", upcoming = { { index = 2, title = "Доберите клювы долгоногов" } } } end
end
local function sketch() -- what Polestar draws itself
    if not Polestar then return end
    local a = CreateFrame("Frame", nil, UIParent) a:SetSize(200, 130) a:SetPoint("TOPLEFT", (SW - 200) / 2, -8)
    local d = a:CreateTexture(nil, "ARTWORK") d:SetTexture(I .. "Ability_Hunter_MarkedForDeath") d:SetTexture(ROUND) d:SetVertexColor(.98, .75, .3, .9) d:SetSize(44, 44) d:SetPoint("TOP", 0, -10)
    local n = a:CreateTexture(nil, "OVERLAY") n:SetTexture(ROUND) n:SetVertexColor(.12, .1, .08, 1) n:SetSize(34, 34) n:SetPoint("CENTER", d)
    for k = 0, 9 do local t = a:CreateTexture(nil, "OVERLAY", nil, 2) t:SetColorTexture(.98, .75, .3, 1) t:SetSize(2 + k * 1.8, 2) t:SetPoint("TOP", d, "TOP", 0, -10 - k * 2) end
    local function text(y, w, size, c) local s = a:CreateFontString() s:SetFont("FiraSans-Bold", size, "") s:SetPoint("TOP", 0, y) s:SetText(w) s:SetTextColor(unpack(c)) return s end
    local far, name = text(-62, "124 м", 14, { 1, 1, 1 }), text(-80, "Аптекарь Хелбрим", 12, { .98, .75, .3 })
    local eta = text(-94, "0:18", 12, { 1, 1, 1 })
    Polestar.Nav = { Sample = function() return "travel", 124, .5 end, arrow = { frame = a, skinParts = { distance = far, label = name, eta = eta } } }
    ns.Guide.ArrowLook(true)
    for i, p in ipairs({ { "INV_Misc_Horn_01", 0 }, { "Ability_Hunter_SniperShot", 1 } }) do
        local b = CreateFrame("Button", nil, UIParent) b:SetSize(36, 36) b:SetPoint("CENTER", UIParent, "TOP", 900 - 512, -(636 + p[2] * 44)) inks(b, { .1, .1, .16, 1 })
        local t = b:CreateTexture() t:SetPoint("CENTER") t:SetSize(32, 32) t:SetTexture(I .. p[1])
    end
end

---------------------------------------------------------------------------
-- Pocket Helper's two buttons only by their places; Pocket Neats whole
W.Fire("ADDON_LOADED", "PocketGUI")
_ECHAT_DB = nil
W.names = { [1413] = "Степи" }
for _, x in pairs(W.spells) do x[2] = I .. PIC[x[2]] end
W.items = { [2589] = { name = "Льняная ткань", class = 7, sell = 13, icon = I .. "INV_Fabric_Linen_01" }, [4] = { name = "Клык", quality = 0, sell = 64, icon = I .. "INV_Misc_Bone_08" } }
local function give(id, name, icon, n) W.items[id] = { name = name, icon = I .. icon } W.uses[id] = name W.bags[id] = n end
W.items[900] = { name = "Меч", class = 2, sub = 7 } W.weapon = 900
give(2863, "Точило", "INV_Stone_SharpeningStone_02", 8) give(2457, "Малая ловкость", "INV_Potion_91", 3) give(118, "Лечение", "INV_Potion_49", 12) give(1251, "Бинт", "INV_Misc_Bandage_15", 20)
PocketNeatsDB = nil
local on = {} local ph = { On = function(e, fn) on[e] = fn end, Does = function() return true end }
for _, f in ipairs({ "Locales", "en", "de", "es", "fr", "pl", "pt", "ru", "zh" }) do assert(loadfile(PHROOT .. "/PocketHelper/Locales/" .. f .. ".lua"))("PocketHelper", ph) end
PocketHelperDB = {} loadfile(PHROOT .. "/PocketHelper/Places.lua")("PocketHelper", ph)
local PN = W.Load(PNROOT .. "/PocketNeats/")
on.PLAYER_LOGIN()
PN.db.farmOn, PN.db.strip = true, true
if PN.V.win then PN.V.win:Hide() end
W.Run(5)

-- the marks of what is where, for the overlaps: only what is on the screen now
local function show(f) return f and f:IsVisible() and f:GetEffectiveAlpha() > .05 end
local function boxes()
    local out = {}
    local function add(name, f) if show(f) then local c = R.Rect(f) out[#out + 1] = { name, c.l, SH - c.t, c.r, SH - c.b } end end
    for _, p in ipairs(HG.PlaceList()) do if p.key ~= "units.tot" and p.key ~= "units.auras" then add("наш " .. p.key, p.frame) end end
    for _, b in ipairs(ns.Units.boxes) do add("рамка " .. b.unit, b) if b.cast then add("каст " .. b.unit, b.cast) end end
    for _, c in ipairs(AURAS) do for _, b in ipairs(c.__children) do add("эффект " .. c.unit, b) end end
    for _, n in ipairs({ "Minimap", "ChatFrame1", "BuffFrame", "DebuffFrame" }) do add(n, _G[n]) end
    for i, b in ipairs(pad.__children) do add("кнопка геймпада " .. i, b) end
    for i = 1, 4 do add("предмет задания", _G["PocketGUIQuestItem" .. i]) end
    for _, g in ipairs(HG.Guests()) do local x, y, w, h = HG.GuestBox(g.key) if x then out[#out + 1] = { "гость " .. g.key, x, y, x + w, y + h } end end
    return out
end
local function check(name)
    local b = boxes()
    for i = 1, #b do local p = b[i]
        if p[2] < -1 or p[3] < -1 or p[4] > SW + 1 or p[5] > SH + 1 then say(name, "за экраном", p[1], p[2], p[3], p[4], p[5]) end
        for j = i + 1, #b do local s = b[j]
            local w, h = math.min(p[4], s[4]) - math.max(p[2], s[2]), math.min(p[5], s[5]) - math.max(p[3], s[3])
            if w > 1 and h > 1 and p[1] ~= s[1] then say(name, "наложение", p[1], "/", s[1], math.floor(w) .. "x" .. math.floor(h)) end
        end
    end
end
-- the game cuts a text at its most lines; the fake frames do not
local function trim()
    for _, t in ipairs(FS) do
        local most, text = t.__maxLines, t.__text
        if most and most > 0 and text and text ~= "" then
            local w, size, line, n, out = t:GetWidth(), t.__fontSize or 12, "", 1, {}
            for word in text:gmatch("%S+") do
                local try = line == "" and word or line .. " " .. word
                if R.textWidth(try, size, t.__face) > w - 2 and line ~= "" then
                    if n == most then line = line .. "..." out.cut = true break end
                    n, line = n + 1, word
                else line = try end
                out[n] = line
            end
            if out.cut then out[most] = line t.__text = table.concat(out, "\n") end
        end
    end
end
local function save(name)
    for _, c in ipairs(UIParent.__children) do if c.__strata == "BACKGROUND" then c.__level = -1 end end
    for _, n in ipairs({ "ChatFrame1", "ChatFrame2", "ChatFrame1Tab", "ChatFrame2Tab" }) do _G[n]:SetFrameLevel(3) end -- over the plate, which lies in the lowest layer
    W.Run(.3) trim()
    for _, fn in ipairs(BARS) do fn() end
    local h = io.open(OUT .. "/" .. name .. ".html", "w")
    h:write((R.Html(UIParent, 0):gsub("background:#1d2229;background%-image:[^;]+;", "background:linear-gradient(180deg,#8f735a 0,#7d6b4c 25%%,#5d6638 55%%,#56612f 100%%);", 1))) h:close()
    check(name)
    for _, t in ipairs(R.Cut(UIParent)) do say(name, "обрезано", t[1], t[2], t[3]) end
end
local function both(name) if world.target then TargetFrame:Show() TargetFrameToT:Show() end W.Fire("PLAYER_TARGET_CHANGED") end
for _, p in ipairs(HG.order) do say("часть", p.key, HG.State(p.key)) end
auras()

local BOAR = { name = "Кабан-секач", class = "WARRIOR", level = 22, hp = 412, max = 980, power = 30, pmax = 100, token = "RAGE", reaction = 2, kind = "elite", cast = { "Свирепый удар", "Ability_Druid_Maul", 0, 1 } }
world.target = BOAR
local function guide(i) local st = poleState() if Polestar then st.at, st.live = i, i Polestar.Set("x", i) W.Run(.5) end end
if Polestar then
    sketch() guide(1) save("guide") guide(2) save("guide-kill") poleState().group = 5 guide(3) ns.Guide.Draw() PocketGUIGuide.dots._OnClick() save("guide-ask")
    PocketGUIGuide.dots._OnClick() poleState().group = nil TargetFrame:Show() TargetFrameToT:Show() world.target = { name = "Кабан-секач", class = "WARRIOR", level = 22, hp = 412, max = 980, power = 30, pmax = 100, token = "RAGE", reaction = 2 } world.targettarget = world.player W.Fire("PLAYER_TARGET_CHANGED") guide(4) if ns.HG.ShowTip then ns.HG.ShowTip({ lines = { { type = 0, leftText = "Кабан-секач", leftColor = { r = .95, g = .45, b = .35 } }, { type = 0, leftText = "Уровень 22, животное" }, { type = 8, leftText = "Клык кабана: 3/8" }, { type = 8, leftText = "Копыто: 0/4" }, { type = 8, leftText = "Ухо: 1/3" } } }) end save("guide-most")
    world.target, world.targettarget = nil, nil TargetFrame:Hide() TargetFrameToT:Hide() W.Fire("PLAYER_TARGET_CHANGED") if Polestar then -- inside a dungeon
        Polestar.Dungeons = { Run = { Model = function() return { name = "Тюрьма", loot = { { itemName = "Рука Декстрена Варда", boss = "Декстрен Вард" } }, quests = {
            { title = "Преступление и наказание", done = true }, { title = "Бунт в Тюрьме", objectives = { { text = "Заключённый Братства", cur = 4, max = 10 }, { text = "Каторжник Братства", cur = 2, max = 8 } } },
            { title = "Что посеешь", objectives = { { text = "Голова Таргорра", cur = 0, max = 1, boss = "Таргорр Ужасный" } } } } } end } }
        guide(3) save("guide-dungeon") guide(2) save("guide-dungeon-full") Polestar.Dungeons = nil
    end
    HG.DB("guide").quests = "under" ns.Guide.Soon() guide(2) save("guide-quests") PocketGUIGuide.pause._OnClick() W.Run(.5) save("guide-paused") PocketGUIGuide.wide._OnClick() W.Run(.5) HG.DB("guide").quests = "hide"
end
world.target, world.targettarget = BOAR, world.player both()
world.pet = { name = "Серый волк", level = 20, hp = 610, max = 740, power = 100, pmax = 100 } PetFrame:Show() -- in every picture from here on
W.Coin(1874) W.Loot(2589, 23) W.Run(20)
-- What the loot feed of Pocket Neats shows: just looted, before a picture is taken
LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %s.", "You receive loot: %sx%d."
local function looted()
    W.Coin(1874)
    for _, t in ipairs({ { 9201, 0, 35, 15, "INV_Misc_Bone_01", "Broken Fang", "Сломанный клык" }, { 9202, 2, 2140, 4, "INV_Belt_03", "Outrunner's Cord", "Пояс Предвестника" },
        { 2589, 1, 13, 7, "INV_Fabric_Linen_01", "Linen Cloth", "Льняная ткань", 3 }, { 9203, 1, 0, 12, "INV_Misc_MonsterClaw_01", "Wolf Paw", "Волчья лапа" } }) do
        local name = GetLocale() == "ruRU" and t[7] or t[6]
        W.items[t[1]] = { name = name, quality = t[2], ilvl = 20, sell = t[3], class = t[4], sub = 5, bind = 0, icon = I .. t[5] }
        W.Fire("CHAT_MSG_LOOT", "You receive loot: |cffffffff|Hitem:" .. t[1] .. "::|h[" .. name .. "]|h|r" .. (t[8] and "x" .. t[8] or "") .. ".")
    end
end
world.player.cast = { "Свет небес", "Spell_Holy_HolyBolt", (GetTime() - 1.2) * 1000, (GetTime() + 1.6) * 1000 }
W.Fire("UNIT_SPELLCAST_START", "player") looted() save("solo")
do -- skills that went up: two professions and a weapon
    local list, sword = { { "Herbalism", "Trade_Herbalism", 112, 150, 182 }, { "Skinning", "INV_Misc_Pelt_Wolf_01", 74, 150, 393 } }, 131
    GetProfessions = function() return 1, 2 end
    GetProfessionInfo = function(i) local p = list[i] return p[1], I .. p[2], p[3], p[4], 0, 0, p[5] end
    C_SkillInfo = { GetSkillLineInfoByID = function(id) return id == 43 and { name = "Swords", rank = sword, maxRank = 145 } or nil end }
    HG.Extras.SkillWeapons(true)
    list[1][3], list[2][3], sword = 113, 75, 132
    W.Fire("SKILL_LINES_CHANGED") W.Run(.5) save("skills") W.Run(3)
    GetProfessionInfo, GetProfessions, C_SkillInfo = function() end, function() end, nil
end
local s = { id = 1, name = "Кабан-секач", sec = 21, [0] = { { guid = "Player-1", name = "Гулли", class = "PALADIN", amount = 1077, spells = { { 6603, 412 }, { 2495, 361 }, { 20154, 190 }, { 20271, 114 } } } } }
world.player.cast = nil W.Fire("UNIT_SPELLCAST_STOP", "player") W.Run(1)

W.sessions[1], W.all = s, s for i, o in ipairs({ { "Огнелана", "MAGE", 1310 }, { "Тордек", "WARRIOR", 905 }, { "Лесничий", "HUNTER", 840 } }) do table.insert(s[0], { guid = "P" .. i, name = o[1], class = o[2], amount = o[3] }) end
table.sort(s[0], function(a, b) return a.amount > b.amount end)
for i, m in ipairs({ { "Мира", "PRIEST", 21, 72, true }, { "Тордек", "WARRIOR", 21, 34 }, { "Лесничий", "HUNTER", 20, 91 }, { "Огнелана", "MAGE", 22, 100 } }) do
    world["party" .. i] = { name = m[1], class = m[2], player = true, level = m[3], hp = m[4], max = 100, power = 60, pmax = 100, leader = m[5] }
end
CompactPartyFrame = CreateFrame("Frame", "CompactPartyFrame", UIParent) rawset(CompactPartyFrame, "memberUnitFrames", {}) for _, k in ipairs({ "title", "borderFrame" }) do rawset(CompactPartyFrame, k, false) end
for i = 1, 5 do
    local f = CreateFrame("Button", nil, CompactPartyFrame) f:SetSize(90, 44) f:SetPoint("TOPLEFT", PartyFrame, "TOPLEFT", 2, -14 - (i - 1) * 44) rawset(f, "unit", i == 1 and "player" or "party" .. (i - 1)) CompactPartyFrame.memberUnitFrames[i] = f
end
W.party = 5 PartyFrame:Show()
IsInGroup, IsInRaid = function() return true end, function() return false end
world.focus = { name = "Тёмный жрец", class = "PRIEST", level = 22, hp = 77, max = 100, power = 80, pmax = 100, reaction = 2, cast = { "Исцеление", "Spell_Holy_Heal", 0, 1 } } FocusFrame:Show()
FocusFrameToT:Hide()
W.Fire("GROUP_ROSTER_UPDATE") W.Fire("PLAYER_FOCUS_CHANGED") W.Run(.3)
W.Fire("PLAYER_REGEN_DISABLED") W.Run(4) looted() save("party") W.Fire("PLAYER_REGEN_ENABLED")
do -- a raid of five groups: the same tiles, a column more for each group
    local CLASSES, NAMES = { "WARRIOR", "PRIEST", "MAGE", "ROGUE", "PALADIN", "HUNTER", "DRUID", "WARLOCK", "SHAMAN" }, { "Тордек", "Мира", "Огнелана", "Шустрик", "Светомир", "Лесничий", "Дубовлад", "Мракобес", "Громобой", "Александрина" }
    PartyFrame:Hide() CompactPartyFrame:Hide() IsInRaid = function() return true end
    for g = 1, 5 do
        local c = CreateFrame("Frame", "CompactRaidGroup" .. g, UIParent) rawset(c, "memberUnitFrames", {}) for _, k in ipairs({ "title", "borderFrame" }) do rawset(c, k, false) end
        _G["CompactRaidGroup" .. g] = c
        for i = 1, 5 do
            local n = (g - 1) * 5 + i
            world["raid" .. n] = { name = NAMES[(n * 3) % 10 + 1], class = CLASSES[(n * 5) % 9 + 1], player = true, level = 60, hp = n == 7 and 18 or 100 - (n * 13) % 50, max = 100, power = 60, pmax = 100, leader = n == 1 }
            local f = CreateFrame("Button", nil, c) f:SetSize(90, 44) f:SetPoint("TOPLEFT", PartyFrame, "TOPLEFT", 2 + (g - 1) * 90, -14 - (i - 1) * 44) rawset(f, "unit", "raid" .. n) c.memberUnitFrames[i] = f
        end
    end
    W.Fire("GROUP_ROSTER_UPDATE") W.Run(.3) save("raid")
    for g = 1, 5 do _G["CompactRaidGroup" .. g]:Hide() end PartyFrame:Show() CompactPartyFrame:Show() IsInRaid = function() return false end W.Fire("GROUP_ROSTER_UPDATE") W.Run(.3)
end
FocusFrame:Hide() HG.ToggleChat() W.Run(1) save("chat")
-- unread messages on the folded chat's button, the two menus beside the map
if not HG.DB("chat").folded then HG.ToggleChat() end
for _ = 1, 12 do W.Fire("CHAT_MSG_PARTY", "a", "b", 0, 0, 0, 0, 0, 0, 0, 0, 0, "P9") end
for _ = 1, 2 do W.Fire("CHAT_MSG_WHISPER", "Есть места в Мёртвые копи?", "Тарн") end
do
    local list = {}
    for _, x in ipairs({ { "Questie", "INV_Misc_Book_09" }, { "Polestar", "INV_Misc_Map_01" }, { "PocketHelper", "INV_Misc_Bag_08" }, { "PocketNeats", "INV_Misc_Coin_02" }, { "Auctionator", "INV_Misc_Coin_01" }, { "LayerAnarchy", "Spell_Holy_PrayerOfHealing" }, { "Details", "Ability_ThunderBolt" }, { "Tempo", "INV_Misc_PocketWatch_01" } }) do
        list[#list + 1] = { title = x[1], icon = I .. x[2], run = function() end }
    end
    local me = {} ns.Map.Open(me, function() return { title = ns.Map.L.ADDONS, rows = list, icons = true, cols = 2, wide = 158, per = 14 } end) save("menu") ns.Map.Close()
    ns.Map.Friends.List = function() return { { here = true, name = "Гром", class = "WARRIOR", sub = "Лира, 21 ур., Степи", account = 1, game = 1 }, { here = true, name = "Огнелана", class = "MAGE", sub = "34 ур., Тернистая долина", whisper = "x" }, { name = "Абель", sub = "Diablo IV" } } end
    W.Fire("FRIENDLIST_UPDATE") W.Run(1.2) PocketGUIMinimapFriends._OnClick(PocketGUIMinimapFriends) save("friends")
    local r = PocketGUIMapMenu.rows r[1]._OnClick(r[1], "LeftButton") r[3]._OnClick(r[3], "LeftButton") save("friend")
end
for _, e in ipairs(W.errors) do say("ОШИБКА", e:sub(1, 700)) end
