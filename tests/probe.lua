-- From the top of the repository: lua5.1 tests/probe.lua: the probe on a small fake client.
local combat, clicks, fails, n = false, nil, 0, 0
local function same(a, b, what) n = n + 1 if a ~= b then fails = fails + 1 print("FAIL " .. what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end end
local M = {} M.__index = M
local made = {}
local function refuse(f) if combat and f.secure then error("ADDON_ACTION_BLOCKED") end end
function M:SetScale(s) refuse(self) assert(s > 0) self.s = s end
function M:GetScale() return self.s or 1 end
function M:ClearAllPoints() refuse(self) self.p = {} end
function M:SetPoint(...) refuse(self) self.p = self.p or {} self.p[#self.p + 1] = { ... } end
function M:GetPoint(i) return unpack(self.p[i], 1, 5) end
function M:GetNumPoints() return #(self.p or {}) end
function M:SetScript(k, fn) self[k] = fn end
function M:RegisterEvent(e) self.ev = self.ev or {} self.ev[e] = true end
function M:SetShown(on) self.shown = on end
function M:Show() self.shown = true end
function M:Hide() self.shown = false end
function M:IsShown() return self.shown ~= false end
function M:SetText(t) self.t = t end
function M:CreateTexture() return setmetatable({}, M) end
M.CreateFontString = M.CreateTexture
for _, k in ipairs({ "SetSize", "SetWidth", "SetHeight", "SetAllPoints", "SetColorTexture", "SetJustifyH", "SetFrameStrata", "EnableMouse" }) do M[k] = function() end end
function CreateFrame(kind, name, parent) local f = setmetatable({ parent = parent, kind = kind }, M) made[#made + 1] = f if name then _G[name] = f end return f end
UIParent, SlashCmdList = CreateFrame("Frame"), {}
local locale = arg[1] or "ruRU"
function GetLocale() return locale end
function InCombatLockdown() return combat end
date, wipe = os.date, function(t) for k in pairs(t) do t[k] = nil end end
function hooksecurefunc(t, k, fn) local old = t[k] t[k] = function(...) old(...) fn(...) end end
function CopyTable(t) local c = {} for k, v in pairs(t) do c[k] = type(v) == "table" and CopyTable(v) or v end return c end
local tick
C_Timer = { NewTicker = function(_, fn) tick = fn end, After = function(_, fn) fn() end }
C_AddOns = { IsAddOnLoaded = function(a) return a == "Tempo" end }
function ReloadUI() end

-- the game's frames
local function secure(parent, x, y) local f = CreateFrame("Frame", nil, parent) f.secure = true f:SetPoint("CENTER", parent, "CENTER", x or 0, y or 0) return f end
local function press(b, dx) b:ClearAllPoints() b:SetPoint("CENTER", b.bar, "CENTER", dx, 0) end
local function pad()
	local m = secure(UIParent) m.PageUnit = secure(m)
	m.SetScale = function() error("the frame's own SetScale was called") end
	for name, x in pairs({ TopCenteredAnchor = 0, LeftCenteredAnchor = -195, RightCenteredAnchor = 195, BottomCenteredAnchor = 0 }) do
		local a = secure(m.PageUnit, x) m.PageUnit[name] = a a.Bar = secure(a)
		for _, side in ipairs({ "Left", "Right" }) do
			local h = secure(a.Bar) a.Bar[side] = h
			for i = 1, 4 do local b = secure(h) b.bar = a.Bar press(b, side == "Left" and -58 or 55) h["ActionButton" .. i] = b end
		end
	end
	GamepadMainActionBarFrame = m
end

-- Edit Mode
Enum = { EditModeSystem = { GamepadMainActionBar = 30 }, EditModeLayoutType = { Preset = 0, Account = 1, Character = 2 } }
local function lay(name, kind, y) return { layoutName = name, layoutType = kind, systems = { { system = 5 }, { system = 30, anchorInfo = { point = "BOTTOM", offsetX = 0, offsetY = y } } } } end
local presets = { lay("Modern", 0, 1), lay("Classic", 0, 1), lay("Gamepad", 0, 110) }
EditModePresetLayoutManager = { GetCopyOfPresetLayouts = function() return CopyTable(presets) end }
local store
C_EditMode = {
	GetLayouts = function() return CopyTable(store) end,
	SaveLayouts = function(i) assert(#i.layouts >= 3 and i.layouts[3].layoutName == "Gamepad") local s = CopyTable(i) for _ = 1, 3 do table.remove(s.layouts, 1) end store = s end,
	SetActiveLayout = function(i) store.activeLayout = i end,
	OnLayoutAdded = function() end, OnLayoutDeleted = function() end,
}
local function active() return CopyTable(({ presets[1], presets[2], presets[3], unpack(store.layouts) })[store.activeLayout]) end

local ns, probe
local function load(saved, noPad)
	made, tick, combat = {}, nil, false
	GamepadMainActionBarFrame = nil
	if not noPad then pad() end
	HandheldGUIProbeDB, ns = saved, {}
	for _, f in ipairs({ "Texts", "Probe", "Window" }) do assert(loadfile("tools/probe/HandheldGUIProbe/" .. f .. ".lua"))("HandheldGUIProbe", ns) end
	for _, f in ipairs(made) do if f.ev and f.ev.ADDON_LOADED then probe = f end end
	probe:OnEvent("ADDON_LOADED", "HandheldGUIProbe")
	probe:OnEvent("PLAYER_ENTERING_WORLD", true, false)
	if tick then tick() end
end
local function fight(on) if on then probe:OnEvent("PLAYER_REGEN_DISABLED") combat = true else combat = false probe:OnEvent("PLAYER_REGEN_ENABLED") end end
local function P() return GamepadMainActionBarFrame.PageUnit end
local function x(f) return (select(4, f:GetPoint(1))) end
local function logged(s) for _, l in ipairs(HandheldGUIProbeDB.log) do if l:find(s, 1, true) then return true end end return false end

for k in pairs({ en = 1, ru = 1 }) do load() for key in pairs(ns.TEXTS.en) do same(ns.TEXTS[k][key] ~= nil, true, k .. " " .. key) end end
for key in pairs(ns.TEXTS.ru) do same(ns.TEXTS.en[key] ~= nil, true, "en " .. key) end

-- untouched while everything is off
load() store = { layouts = {}, activeLayout = 3 }
same(GamepadMainActionBarFrame.s, nil, "nothing touched")
same(x(P().LeftCenteredAnchor), -195, "anchor untouched")

-- sizes
ns.Set("scale", true, 130) same(GamepadMainActionBarFrame:GetScale(), 1.3, "scale on")
ns.Set("halves", true) same(P().TopCenteredAnchor.Bar.Left:GetScale(), 1.25, "half on")
fight(true)
same(ns.Set("scale", true, 150), ns.L.WAIT, "waits for the end of the fight") tick()
same(GamepadMainActionBarFrame:GetScale(), 1.3, "nothing in a fight")
fight(false) same(GamepadMainActionBarFrame:GetScale(), 1.5, "after the fight")
ns.Set("scale", false) ns.Set("halves", false)
same(GamepadMainActionBarFrame:GetScale(), 1, "scale back") same(P().TopCenteredAnchor.Bar.Left:GetScale(), 1, "half back")

-- rows apart, compact layout, the game lays its own again
ns.Set("anchors", true, 50) same(x(P().LeftCenteredAnchor), -245, "left row") same(x(P().RightCenteredAnchor), 245, "right row")
ns.Set("anchors", true, 60) same(x(P().LeftCenteredAnchor), -255, "no adding up")
press({ ClearAllPoints = function() P().LeftCenteredAnchor:ClearAllPoints() end, SetPoint = function(_, ...) P().LeftCenteredAnchor:SetPoint("CENTER", P(), "CENTER", -195, 0) end }, 0)
tick() same(x(P().LeftCenteredAnchor), -255, "laid again") same(logged("laid again: anchors"), true, "and noted")
ns.Set("anchors", false) same(x(P().LeftCenteredAnchor), -195, "row back")
local r = P().RightCenteredAnchor r:SetPoint("TOPLEFT") ns.Set("anchors", true) same(r:GetNumPoints(), 2, "compact left alone") ns.Set("anchors", false)

-- buttons apart: held out of a fight, slips in it, right again after
local b = P().BottomCenteredAnchor.Bar.Left.ActionButton2
ns.Set("spread", true, 20) same(x(b), -78, "button moved")
press(b, -75) same(x(b), -95, "after the game's own move") same(b:GetNumPoints(), 1, "one point")
fight(true) tick() combat = false b.secure = nil combat = true press(b, -58) tick() tick()
same(x(b), -58, "slips in a fight") same(select(2, ns.Counts()), 1, "counted once")
fight(false) same(x(b), -78, "right again") ns.Set("spread", false) same(x(b), -58, "button back")
press(b, -58) same(x(b), -58, "hook quiet when off")

-- blocked calls and the player's word
probe:OnEvent("ADDON_ACTION_BLOCKED", "RXPGuides", "InteractUnit()") same(logged("blocked RXPGuides InteractUnit()"), true, "blocked noted")
ns.Toggle() same(HandheldGUIProbeWindow:IsShown(), true, "window") ns.Verdict(false) same(logged("PLAYER: buttons died"), true, "verdict")
for _, f in ipairs(made) do if f.kind == "Button" and f.OnClick then f:OnClick() end end

-- the layout: from a preset, from a character's layout, from a full list
for _, c in ipairs({ { {}, 3, 110 }, { { lay("A", 1, 7), lay("C", 2, 9) }, 5, 9 }, { { lay("A", 1, 7), lay("C", 2, 9) }, 4, 7 } }) do
	load() store = { layouts = CopyTable(c[1]), activeLayout = c[2] }
	local was = active().layoutName
	same(ns.Set("layout", true, 40), ns.L.NEEDRELOAD, "layout on") same(active().layoutName, "HG Probe", "ours active")
	same(active().systems[2].anchorInfo.offsetY, c[3] + 40, "higher") ns.Set("layout", true, 60)
	same(active().systems[2].anchorInfo.offsetY, c[3] + 60, "no adding up") same(#store.layouts, #c[1] + 1, "one more")
	load(HandheldGUIProbeDB) same(ns.State(), "layout=60", "kept over a reload")
	same(ns.Set("layout", false), ns.L.NEEDRELOAD, "layout off")
	same(active().layoutName, was, "old one back") same(#store.layouts, #c[1], "ours gone") same(active().systems[2].anchorInfo.offsetY, c[3], "as it was")
end
load() store = { layouts = { lay("1", 1, 1), lay("2", 1, 1), lay("3", 1, 1), lay("4", 1, 1), lay("5", 1, 1) }, activeLayout = 4 }
same(ns.Set("layout", true), ns.L.E_FULL, "full") same(ns.Step("layout").on, false, "stays off") same(#store.layouts, 5, "nothing added")

-- a broken save, no pad on the screen
load({ steps = { scale = 5, halves = { on = "x", val = 0 / 0 }, anchors = { val = 9e5 } }, log = 3, prev = 1 })
same(ns.Step("halves").val, 125, "mended") same(ns.Step("anchors").val, 240, "in range")
load(nil, true) same(ns.Set("scale", true), ns.L.NOPAD, "no pad") pad() tick() same(GamepadMainActionBarFrame:GetScale(), 1.25, "laid once it is there")
print(n .. " checks, " .. fails .. " failed") os.exit(fails == 0 and 0 or 1)
