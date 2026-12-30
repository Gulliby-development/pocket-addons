-- The tooltip of a creature, short: its name and level and what our quests still want of it, two at most, on a small
-- plate of ours. The game's own long tooltip is never shown for it (not shown and hidden again: that blinks, since the
-- game fills it anew several times a second); for everything else it stays as it is.
local _, ns = ...
local HG = ns.HG
local S = HG.S
local L = HG.Texts("tip")
local W, MOST, ROW = 200, 2, 17
local LEAST = 120 -- how narrow the farm counter beside it may make it
local LINGER, LOOK = .3, 1 -- seconds: a short gap between two fillings is no end; how often we ask whether a creature is still there
local f, on, hooked, gone, look = nil, false, false, nil, 0

local function plain(s)
    s = HG.Str(s)
    return s and (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|[TA].-|[ta]", ""):gsub("^[%s%-]+", ""):gsub("%s+$", "")) or nil
end
-- What the quests still want: the open objective lines of a tooltip. Also for the mark over a nameplate (Plates).
function HG.QuestLines(data)
    local out, kinds = {}, Enum and Enum.TooltipDataLineType
    if type(data) ~= "table" or type(data.lines) ~= "table" or not kinds or not kinds.QuestObjective then return out, false end
    local any = false
    for _, line in ipairs(data.lines) do
        if not HG.Secret(line.type) and line.type == kinds.QuestObjective then
            any = true
            local text, done = plain(line.leftText), line.completed
            if text and text ~= "" and (HG.Secret(done) or not done) then
                local have, need = text:match("(%d+)%s*/%s*(%d+)")
                if not (have and tonumber(have) >= tonumber(need)) then out[#out + 1] = text end
            end
        end
    end
    return out, any
end
local function off()
    gone = nil
    if f then f:Hide() end
end
local function leave() if f and f:IsShown() then gone = gone or GetTime() + LINGER end end
local function there()
    for _, u in ipairs{ "mouseover", "softenemy", "softfriend", "softinteract" } do if UnitExists(u) then return true end end
end
local function build()
    f = CreateFrame("Frame", "PocketGUITip", UIParent)
    f:SetSize(W, 24) f:SetFrameStrata("HIGH") f:Hide()
    S.Flat(f, .6)
    f.level = S.Text(f, 13, S.MUTED, true) f.level:SetPoint("TOPRIGHT", -6, -3)
    f.name = S.Text(f, 14, S.TEXT, true) f.name:SetPoint("TOPLEFT", 6, -3) f.name:SetPoint("RIGHT", f.level, "LEFT", -4, 0) f.name:SetJustifyH("LEFT") f.name:SetWordWrap(false)
    f.more = S.Text(f, 12, S.MUTED, true)
    f.line = {}
    for i = 1, MOST do
        local t = S.Text(f, 12, S.GOLD, true)
        t:SetPoint("TOPLEFT", 6, -3 - i * ROW) t:SetWidth(W - 12) t:SetJustifyH("LEFT") t:SetWordWrap(false)
        f.line[i] = t
    end
    f.more:SetPoint("TOPRIGHT", -6, -3 - MOST * ROW)
    f:SetScript("OnUpdate", function()
        local now = GetTime()
        if gone then if now >= gone then off() end return end
        if now < look then return end
        look = now + LOOK
        if not there() then leave() end -- the game took its tooltip away without a word
    end)
    -- right in the lower right corner (owner: no gap to the edges), beside the farm counter; it grows up from there, at most to the zoom buttons (Zoom.lua)
    HG.Place{ key = "tip", title = L.TITLE, part = "tip", frame = f, x = 824, y = 709, w = W, h = 59, at = "BOTTOMRIGHT", icon = "Interface\\Icons\\INV_Misc_Note_01" }
end
-- The farm counter of Pocket Neats stands left of the corner: the plate leaves it its room, on a narrow screen by being narrower
local function edges(frame)
    local l, r, t, b, s = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom(), frame:GetEffectiveScale()
    if HG.Num(l) and HG.Num(r) and HG.Num(t) and HG.Num(b) and HG.Num(s) then return l * s, r * s, t * s, b * s, s end
end
local function width(high)
    local farm, point = PocketNeatsFarm, f:GetPoint(1)
    if type(farm) ~= "table" or not farm.IsVisible or not farm:IsVisible() or not (HG.Str(point) or ""):find("RIGHT") then return W end
    local _, right, _, low, s = edges(f)
    local l, r, t, b = edges(farm)
    if not (right and l) or l >= right or r <= right - W * s or b >= low + high * s or t <= low then return W end
    return math.max(LEAST, math.min(W, math.floor((right - r) / s - 2)))
end
local function unit(tip, data)
    if not on or tip ~= GameTooltip or tip:IsForbidden() then return end
    local first = type(data) == "table" and data.lines and data.lines[1]
    local name = first and plain(first.leftText)
    if not name then off() return false end -- a hidden name: the game's own tooltip may show it, we may not read it
    if not f then build() end
    f.name:SetText(name)
    local c = first.leftColor
    if type(c) == "table" and HG.Num(c.r) then f.name:SetTextColor(c.r, c.g, c.b) else f.name:SetTextColor(unpack(S.TEXT)) end
    local level = "" -- the first number of the lines under the name: "Level 39", "Level ?? (Boss)"
    for i = 2, math.min(4, #data.lines) do
        local text = plain(data.lines[i].leftText)
        level = text and text:match("%d+") or text and text:match("%?%?") or level
        if level ~= "" then break end
    end
    f.level:SetText(level)
    local want = HG.QuestLines(data)
    local high = 6 + ROW * (1 + math.min(MOST, #want)) + 2
    local w = width(high)
    for i, t in ipairs(f.line) do
        t:SetText(want[i] or "") t:SetShown(want[i] ~= nil)
        t:SetWidth(w - 12 - (i == MOST and #want > MOST and 26 or 0))
    end
    f.more:SetText(#want > MOST and "+" .. #want - MOST or "")
    f:SetSize(w, high)
    f:Show()
    gone, look = nil, GetTime() + LOOK
    return true
end
function HG.ShowTip(data) unit(GameTooltip, data) end -- for the pictures (test/screen-shoot.lua)
HG.Part{ key = "tip", title = L.TITLE, defaults = {},
    enable = function()
        on = true
        if hooked or not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPreCall and Enum.TooltipDataType and GameTooltip and GameTooltip.HookScript) then return end
        hooked = true
        -- answered with true, the game adds no lines and does not show its tooltip (SetOwner had hidden it before)
        TooltipDataProcessor.AddTooltipPreCall(Enum.TooltipDataType.Unit, function(tip, data)
            local ok, ours = HG.Safe(unit, tip, data)
            if not ok then off() return end
            if ours and tip:IsShown() then tip:Hide() gone = nil end
            return ours
        end)
        hooksecurefunc(GameTooltip, "Hide", leave)
        hooksecurefunc(GameTooltip, "FadeOut", leave)
        GameTooltip:HookScript("OnShow", off) -- something else shows there now
    end,
    disable = function() on = false off() end }
