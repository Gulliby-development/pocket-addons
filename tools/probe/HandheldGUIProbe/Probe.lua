-- The probe for part P0 of Handheld GUI: which ways of moving and scaling the
-- game's pad buttons hold, and which kill the buttons.
-- It writes nothing into the game's frame tables and calls none of their own
-- methods: only the plain widget calls of a frame of ours, out of combat.
-- The Edit Mode step follows Handheld Takko's Setup.lua (GPL-3.0).
local _, ns = ...
local L = ns.L

ns.STEPS = { "layout", "scale", "halves", "anchors", "spread" }
ns.RANGE = {
	layout = { 40, -100, 300, 20 }, scale = { 125, 60, 200, 5 }, halves = { 125, 60, 200, 5 },
	anchors = { 40, -100, 240, 10 }, spread = { 20, -20, 120, 5 },
}
ns.LAYOUT = "HG Probe"
local LOG_MAX = 300

-- Raw widget calls: an Edit Mode frame has its own SetScale and SetPoint, which
-- keep notes in the frame's table.
local raw = CreateFrame("Frame")
local rawScale, rawPoint, rawClear = raw.SetScale, raw.SetPoint, raw.ClearAllPoints
local getScale, getPoint = raw.GetScale, raw.GetPoint

local db
local events = CreateFrame("Frame")
local fight = { slips = 0 }        -- this session
local dirty, seen, first, shifted = true, {}, setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local hooked = setmetatable({}, { __mode = "k" })

local function num(v, d) if type(v) == "number" and v == v and v > -1e6 and v < 1e6 then return v end return d end

function ns.Mend(saved)
	if type(saved) ~= "table" then saved = {} end
	for _, k in ipairs({ "steps", "log" }) do if type(saved[k]) ~= "table" then saved[k] = {} end end
	for _, k in ipairs({ "prev", "base" }) do if type(saved[k]) ~= "table" then saved[k] = nil end end
	for key, r in pairs(ns.RANGE) do
		local s = saved.steps[key]
		if type(s) ~= "table" then s = {} saved.steps[key] = s end
		s.on = s.on == true
		s.val = math.max(r[2], math.min(r[3], num(s.val, r[1])))
	end
	return saved
end

function ns.Log(what)
	local log = db.log
	log[#log + 1] = date("%m-%d %H:%M:%S") .. (InCombatLockdown() and " [fight] " or " ") .. what
	while #log > LOG_MAX do table.remove(log, 1) end
end

function ns.State()
	local out = {}
	for _, key in ipairs(ns.STEPS) do
		local s = db.steps[key]
		if s.on then out[#out + 1] = key .. "=" .. s.val end
	end
	return #out > 0 and table.concat(out, " ") or "nothing on"
end

function ns.Step(key) return db.steps[key] end
function ns.Counts() return num(db.fights, 0), fight.slips, num(db.blocked, 0) end

-- ---------------------------------------------------------------- the frames

local function unit() local f = GamepadMainActionBarFrame return f and f.PageUnit end
function ns.HasPad() return unit() ~= nil end

local function bars()
	local u, out = unit(), {}
	if not u then return out end
	for _, a in ipairs({ "TopCenteredAnchor", "LeftCenteredAnchor", "RightCenteredAnchor", "BottomCenteredAnchor" }) do
		if u[a] then
			for _, b in ipairs({ "Bar", "PossessBar", "StanceBar" }) do
				if u[a][b] then out[#out + 1] = u[a][b] end
			end
		end
	end
	return out
end

-- Every frame whose scale we want: frame -> scale (nil: as the game had it).
local function scales()
	local out = {}
	local s, h = db.steps.scale, db.steps.halves
	if unit() then out[GamepadMainActionBarFrame] = s.on and s.val / 100 or false end
	for _, bar in ipairs(bars()) do
		for _, side in ipairs({ "Left", "Right" }) do
			if bar[side] then out[bar[side]] = h.on and h.val / 100 or false end
		end
	end
	return out
end

local function near(a, b) return math.abs((a or 0) - (b or 0)) < 0.05 end

local function layScales(check)
	local bad
	for frame, want in pairs(scales()) do
		local now = getScale(frame)
		if want then
			if not near(now, want) then
				bad = true
				if not check then
					if not first[frame] then first[frame] = now end
					rawScale(frame, want)
				end
			end
		elseif first[frame] and not check then
			rawScale(frame, first[frame])
			first[frame] = nil
		end
	end
	return bad
end

-- The side rows hang on their anchors. The compact layout puts all four on one
-- place (SetAllPoints, two points): then there is nothing to move apart.
local function layAnchors(check)
	local u, s, bad = unit(), db.steps.anchors, nil
	if not u then return end
	for name, dir in pairs({ LeftCenteredAnchor = -1, RightCenteredAnchor = 1 }) do
		local a = u[name]
		if a and a:GetNumPoints() == 1 then
			local p, rel, rp, x, y = getPoint(a, 1)
			local was = shifted[a]
			local base = was and near(was.x, x) and was.base or x
			local want = s.on and base + dir * s.val or base
			if not near(want, x) then
				bad = true
				if not check then
					rawClear(a)
					rawPoint(a, p, rel, rp, want, y)
				end
			end
			if not check then shifted[a] = s.on and { x = want, base = base } or nil end
		end
	end
	return bad
end

local function buttons(fn)
	for _, bar in ipairs(bars()) do
		for side, dir in pairs({ Left = -1, Right = 1 }) do
			for i = 1, 4 do
				local b = bar[side] and bar[side]["ActionButton" .. i]
				if b then fn(b, dir) end
			end
		end
	end
end

local function layButton(b, dir, check)
	local s = db.steps.spread
	if b:GetNumPoints() ~= 1 then return end
	local p, rel, rp, x, y = getPoint(b, 1)
	local was = shifted[b]
	local base = was and near(was.x, x) and was.base or x
	local want = s.on and base + dir * s.val or base
	if near(want, x) then return end
	if not check then
		rawClear(b)
		rawPoint(b, p, rel, rp, want, y)
		shifted[b] = s.on and { x = want, base = base } or nil
	end
	return true
end

-- The game sets each button's place anew at every press of L2, R2 or the button.
local function hookButtons()
	buttons(function(b, dir)
		if hooked[b] then return end
		hooked[b] = true
		hooksecurefunc(b, "SetPoint", function(self)
			if db.steps.spread.on and not InCombatLockdown() then layButton(self, dir) end
		end)
	end)
end

local function layButtons(check)
	local bad
	if db.steps.spread.on and not check then hookButtons() end
	buttons(function(b, dir) if layButton(b, dir, check) then bad = true end end)
	return bad
end

ns.LAY = { scale = layScales, halves = layScales, anchors = layAnchors, spread = layButtons }

function ns.Apply()
	if InCombatLockdown() then dirty = true return false end
	if not unit() then return false end
	layScales() layAnchors() layButtons()
	dirty = false
	return true
end

-- In a fight only look (and count once what slipped), else put it right.
function ns.Tick()
	if not db or not unit() then return end
	if InCombatLockdown() then
		for key, lay in pairs(ns.LAY) do
			if db.steps[key].on and not dirty and not seen[key] and lay(true) then
				seen[key] = true
				fight.slips = fight.slips + 1
				ns.Log("slipped in a fight: " .. key)
			end
		end
		return
	end
	if dirty then ns.Apply() return end
	for key, lay in pairs(ns.LAY) do
		if db.steps[key].on and lay(true) then
			ns.Log("the game moved it, laid again: " .. key)
			ns.Apply()
			return
		end
	end
end

-- ---------------------------------------------------------- the Edit Mode step

local function layouts()
	if not (C_EditMode and C_EditMode.GetLayouts and C_EditMode.SaveLayouts and C_EditMode.SetActiveLayout
		and EditModePresetLayoutManager and Enum and Enum.EditModeSystem) then return end
	local info = C_EditMode.GetLayouts()
	if type(info) ~= "table" or type(info.layouts) ~= "table" then return end
	local presets = EditModePresetLayoutManager:GetCopyOfPresetLayouts()
	local all = {}
	for _, l in ipairs(presets) do all[#all + 1] = l end
	for _, l in ipairs(info.layouts) do all[#all + 1] = l end
	info.layouts = all
	return info, #presets
end

local function find(info, name, kind)
	for i, l in ipairs(info.layouts) do
		if l.layoutName == name and l.layoutType == kind then return i end
	end
end

local function padSystem(layout)
	for _, s in ipairs(layout.systems or {}) do
		if s.system == Enum.EditModeSystem.GamepadMainActionBar then return s end
	end
end

local function layoutOn(val)
	local info, presets = layouts()
	if not info then return L.E_API end
	local account = Enum.EditModeLayoutType.Account
	local ours = find(info, ns.LAYOUT, account)
	local isNew = not ours
	if isNew then
		local active = info.layouts[info.activeLayout]
		if not active then return L.E_API end
		local pad = padSystem(active)
		if not (pad and type(pad.anchorInfo) == "table") then return L.E_SYSTEM end
		local count, last = 0, presets
		for i, l in ipairs(info.layouts) do
			if l.layoutType == account then count, last = count + 1, i end
		end
		local max = Constants and Constants.EditModeConsts and Constants.EditModeConsts.EditModeMaxLayoutsPerType or 5
		if count >= max then return L.E_FULL end
		db.prev = { name = active.layoutName, kind = active.layoutType, index = info.activeLayout }
		db.base = CopyTable(pad.anchorInfo)
		local copy = CopyTable(active)
		copy.layoutName, copy.layoutType = ns.LAYOUT, account
		ours = last + 1
		table.insert(info.layouts, ours, copy)
	end
	local pad = padSystem(info.layouts[ours])
	if not pad then return L.E_SYSTEM end
	if not db.base then db.base = CopyTable(pad.anchorInfo) end
	pad.anchorInfo = CopyTable(db.base)
	pad.anchorInfo.offsetY = num(db.base.offsetY, 0) + val
	pad.isInDefaultPosition = false
	info.activeLayout = ours
	C_EditMode.SaveLayouts(info)
	if isNew and C_EditMode.OnLayoutAdded then C_EditMode.OnLayoutAdded(ours, true, false) end
	C_EditMode.SetActiveLayout(ours)
end

local function layoutOff()
	local info = layouts()
	if not info then return L.E_API end
	local ours = find(info, ns.LAYOUT, Enum.EditModeLayoutType.Account)
	if not ours then db.prev, db.base = nil, nil return end
	local back = db.prev and find(info, db.prev.name, db.prev.kind)
	-- A layout with no way back stays: the player picks another one first.
	if info.activeLayout == ours and not back then return L.E_BACK end
	if info.activeLayout == ours then
		C_EditMode.SetActiveLayout(back)
	else
		back = info.activeLayout
	end
	table.remove(info.layouts, ours)
	info.activeLayout = back > ours and back - 1 or back
	C_EditMode.SaveLayouts(info)
	if C_EditMode.OnLayoutDeleted then C_EditMode.OnLayoutDeleted(ours) end
	C_EditMode.SetActiveLayout(info.activeLayout)
	db.prev, db.base = nil, nil
end

-- ---------------------------------------------------------------- the switches

-- Returns a text for the player when there is something to say.
function ns.Set(key, on, val)
	local s, r = db.steps[key], ns.RANGE[key]
	val = math.max(r[2], math.min(r[3], val or s.val))
	if key == "layout" and (on or s.on) then
		if InCombatLockdown() then return L.WAIT end
		local ok, err = pcall(on and layoutOn or layoutOff, val)
		if not ok then err = L.E_FAIL:format(tostring(err)) end
		if err then ns.Log("layout: " .. err) return err end
	end
	s.on, s.val = on, val
	seen[key] = nil
	ns.Log("set " .. key .. (on and " on " or " off ") .. val)
	if key == "layout" then return L.NEEDRELOAD end
	dirty = true
	if not ns.Apply() then return ns.HasPad() and L.WAIT or L.NOPAD end
end

function ns.AllOff()
	local say
	for _, key in ipairs(ns.STEPS) do
		if db.steps[key].on then say = ns.Set(key, false) or say end
	end
	return say
end

function ns.Verdict(alive)
	ns.Log((alive and "PLAYER: all works; " or "PLAYER: buttons died; ") .. ns.State())
end

-- -------------------------------------------------------------------- events

local function blocked(kind, addon, func)
	db.blocked = num(db.blocked, 0) + 1
	ns.Log(kind .. " " .. tostring(addon) .. " " .. tostring(func) .. "; " .. ns.State())
end

local function env()
	local out = {}
	for _, n in ipairs({ "EllesmereUI", "HandheldTakko", "HandheldGUI", "RXPGuides", "Tempo", "PocketHelper", "PocketNeats" }) do
		if C_AddOns and C_AddOns.IsAddOnLoaded(n) then out[#out + 1] = n end
	end
	return table.concat(out, ",")
end

events:RegisterEvent("ADDON_LOADED")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
	"ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "PLAYER_MOUNT_DISPLAY_CHANGED", "QUEST_TURNED_IN" }) do
	events:RegisterEvent(e)
end
events:SetScript("OnEvent", function(_, event, a, b)
	if event == "ADDON_LOADED" then
		if a ~= "HandheldGUIProbe" then return end
		HandheldGUIProbeDB = ns.Mend(HandheldGUIProbeDB)
		db = HandheldGUIProbeDB
		return
	end
	if not db then return end
	if event == "PLAYER_ENTERING_WORLD" then
		if a or b then
			ns.Log((b and "reload; " or "login; ") .. ns.State() .. "; pad " .. tostring(ns.HasPad()) .. "; " .. env())
			db.fights, db.blocked = 0, 0
			C_Timer.NewTicker(0.5, function() ns.Tick() end)
			C_Timer.After(1, function() ns.BuildButton() end)
		end
		dirty = true
	elseif event == "PLAYER_REGEN_DISABLED" then
		db.fights = num(db.fights, 0) + 1
		wipe(seen)
	elseif event == "PLAYER_REGEN_ENABLED" then
		if dirty or next(seen) then ns.Apply() end
	elseif event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
		blocked(event == "ADDON_ACTION_BLOCKED" and "blocked" or "forbidden", a, b)
	elseif event == "PLAYER_MOUNT_DISPLAY_CHANGED" then
		ns.Log("mount changed")
	elseif event == "QUEST_TURNED_IN" then
		ns.Log("quest handed in")
	end
end)
