local _, ns = ...
local L = ns.L

local W, ROW = 460, 50
local win, button
local rows = {}

local function box(f, r, g, b, a)
	local t = f:CreateTexture(nil, "BACKGROUND")
	t:SetAllPoints()
	t:SetColorTexture(r, g, b, a or 1)
	return t
end

local function press(parent, w, text, fn)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, 34)
	b.bg = box(b, 0.22, 0.24, 0.28)
	b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	b.text:SetPoint("CENTER")
	b.text:SetText(text)
	b:SetScript("OnClick", fn)
	return b
end

local function refresh(say)
	for _, row in ipairs(rows) do
		local s = ns.Step(row.key)
		row.value:SetText(s.val)
		row.switch.text:SetText(s.on and L.ON or L.OFF)
		row.switch.bg:SetColorTexture(s.on and 0.15 or 0.22, s.on and 0.45 or 0.24, s.on and 0.2 or 0.28, 1)
	end
	local text = say
	if not text then
		if not ns.HasPad() then text = L.NOPAD
		elseif ns.State() == "nothing on" then text = L.IDLE
		else text = L.OK:format(ns.Counts()) end
	end
	win.status:SetText(text)
end

local function build()
	win = CreateFrame("Frame", "HandheldGUIProbeWindow", UIParent)
	win:SetSize(W, 5 * ROW + 170)
	win:SetPoint("TOP", UIParent, "TOP", 0, -30)
	win:SetFrameStrata("DIALOG")
	win:EnableMouse(true)
	box(win, 0.06, 0.07, 0.09, 0.96)
	win.title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	win.title:SetPoint("TOPLEFT", 14, -14)
	win.title:SetText(L.TITLE)
	press(win, 40, "X", function() win:Hide() end):SetPoint("TOPRIGHT", -8, -6)

	for i, key in ipairs(ns.STEPS) do
		local row = CreateFrame("Frame", nil, win)
		row.key = key
		row:SetSize(W - 20, ROW)
		row:SetPoint("TOPLEFT", 10, -44 - (i - 1) * ROW)
		local name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		name:SetPoint("TOPLEFT", 4, -6)
		name:SetWidth(250) name:SetJustifyH("LEFT")
		name:SetText(L[key])
		local desc = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		desc:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -2)
		desc:SetWidth(250) desc:SetJustifyH("LEFT")
		desc:SetText(L[key .. "_d"])
		row.switch = press(row, 56, "", function()
			refresh(ns.Set(key, not ns.Step(key).on))
		end)
		row.switch:SetPoint("RIGHT", 0, 0)
		local step = ns.RANGE[key][4]
		local function by(d)
			local s = ns.Step(key)
			refresh(ns.Set(key, s.on, s.val + d))
		end
		local more = press(row, 34, "+", function() by(step) end)
		more:SetPoint("RIGHT", row.switch, "LEFT", -6, 0)
		row.value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		row.value:SetPoint("RIGHT", more, "LEFT", -2, 0)
		row.value:SetWidth(40)
		press(row, 34, "-", function() by(-step) end):SetPoint("RIGHT", row.value, "LEFT", -2, 0)
		rows[i] = row
	end

	win.status = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	win.status:SetPoint("TOPLEFT", 14, -48 - 5 * ROW)
	win.status:SetWidth(W - 28) win.status:SetJustifyH("LEFT")
	local half = (W - 30) / 2
	press(win, half, L.ALIVE, function() ns.Verdict(true) refresh(L.NOTED) end):SetPoint("BOTTOMLEFT", 10, 50)
	press(win, half, L.DEAD, function() ns.Verdict(false) refresh(L.NOTED) end):SetPoint("BOTTOMRIGHT", -10, 50)
	press(win, half, L.ALLOFF, function() refresh(ns.AllOff()) end):SetPoint("BOTTOMLEFT", 10, 10)
	press(win, half, L.RELOAD, function() ReloadUI() end):SetPoint("BOTTOMRIGHT", -10, 10)
	win:Hide()
end

function ns.Toggle()
	if not ns.Step("scale") then return end
	if not win then build() end
	win:SetShown(not win:IsShown())
	if win:IsShown() then refresh() end
end

-- The way in by touch, also when the pad buttons are dead.
function ns.BuildButton()
	if button then return end
	button = press(UIParent, 44, "HGP", ns.Toggle)
	button:SetHeight(44)
	button:SetPoint("LEFT", UIParent, "LEFT", 6, 60)
	button:SetFrameStrata("HIGH")
end

