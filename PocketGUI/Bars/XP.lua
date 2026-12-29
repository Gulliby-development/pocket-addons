-- The experience bar; at the top level the reputation the player watches
local _, ns = ...
local HG, B = ns.HG, ns.Bars
local S = HG.S
local DONE, REST, REP = { .72, .46, 1 }, { .28, .42, .72 }, { .35, .62, .4 }
local f

local function build()
    f = CreateFrame("Frame", "PocketGUIXP", UIParent)
    f:SetSize(398, 22)
    f:SetFrameStrata("MEDIUM")
    f.rest = S.Bar(f)
    f.rest:SetPoint("BOTTOMLEFT")
    f.rest:SetPoint("BOTTOMRIGHT")
    f.rest:SetHeight(8) -- thin and bright, the words stand over it
    f.rest:SetStatusBarColor(REST[1], REST[2], REST[3], .55)
    f.done = S.Bar(f.rest)
    f.done:SetAllPoints(f.rest)
    f.done.ground:Hide()
    for i = 1, 9 do
        local t = f.done:CreateTexture(nil, "ARTWORK", nil, 2)
        t:SetSize(1, 8)
        t:SetColorTexture(0, 0, 0, .35)
        t:SetPoint("CENTER", f.done, "LEFT", 398 * i / 10, 0)
    end
    f.text = S.Text(f.done, 13, S.TEXT, true)
    S.Font(f.text, 13, true, "OUTLINE")
    f.text:SetPoint("BOTTOMLEFT", f.rest, "TOPLEFT", 0, 1) -- the middle belongs to the key under Tempo's button
    f.rate = S.Text(f.done, 13, S.TEXT, true)
    S.Font(f.rate, 13, true, "OUTLINE")
    f.rate:SetPoint("BOTTOMRIGHT", f.rest, "TOPRIGHT", 0, 1)
    HG.Place{ key = "xp", title = B.L.XP, part = "bars", frame = f, x = 316, y = 742, w = 398, h = 22 }
    HG.xpBar = f
end

local function top()
    if IsXPUserDisabled and IsXPUserDisabled() then return true end
    if GameRulesUtil and GameRulesUtil.IsPlayerAtEffectiveMaxLevel then return GameRulesUtil.IsPlayerAtEffectiveMaxLevel() end
    return false
end
-- Experience per hour over the last quarter of an hour, as "950" or "12.4k"; nil until something was gained
local SPAN, gains, began, last = 900, {}, nil, nil
function B.XPRate(xp, all, lvl)
    local now = GetTime()
    began = began or now
    if last then
        local got = lvl == last.lvl and xp - last.xp or lvl == last.lvl + 1 and last.all - last.xp + xp or 0
        if got > 0 then gains[#gains + 1] = { at = now, xp = got } end
    end
    last = { xp = xp, all = all, lvl = lvl }
    while gains[1] and now - gains[1].at > SPAN do table.remove(gains, 1) end
    if not gains[1] then return end
    local sum = 0
    for _, g in ipairs(gains) do sum = sum + g.xp end
    local rate = sum / HG.Clamp(now - began, 60, SPAN) * 3600
    return rate >= 1000 and ("%.1fk"):format(rate / 1000) or ("%d"):format(math.floor(rate))
end
-- Shares of the bar 0..1 and its texts (the left one, the colour, the rate at the right), or nil when there is nothing to show
function B.XPView()
    if not top() then
        local xp, all, lvl = HG.Num(B.Ask("UnitXP", "player")), HG.Num(B.Ask("UnitXPMax", "player")), HG.Num(B.Ask("UnitLevel", "player"))
        if not (xp and all and lvl) or all <= 0 then return end
        local rest = HG.Num(B.Ask("GetXPExhaustion")) or 0
        local share, more = HG.Clamp(xp / all, 0, 1), math.max(0, rest / all)
        local text, rate = B.L.LEVEL:format(lvl, math.floor(share * 100)), B.XPRate(xp, all, lvl)
        return share, HG.Clamp(share + more, 0, 1), text, DONE, rate and B.L.RATE:format(rate) or ""
    end
    local w = B.db and B.db.rep and C_Reputation and C_Reputation.GetWatchedFactionData and C_Reputation.GetWatchedFactionData()
    if type(w) ~= "table" then return end
    local name, low, high, at = HG.Str(w.name), HG.Num(w.currentReactionThreshold), HG.Num(w.nextReactionThreshold), HG.Num(w.currentStanding)
    if not (name and low and high and at) or name == "" then return end
    local share = high > low and HG.Clamp((at - low) / (high - low), 0, 1) or 1
    return share, 0, B.L.REP:format(name, math.floor(share * 100)), REP
end
function B.XPDraw()
    if not (f and B.db and B.db.xp) then return end
    local share, rest, text, color, rate = B.XPView()
    f:SetShown(share ~= nil)
    if not share then return end
    f.done:SetMinMaxValues(0, 1) f.done:SetValue(share)
    f.rest:SetMinMaxValues(0, 1) f.rest:SetValue(rest)
    f.done:SetStatusBarColor(color[1], color[2], color[3])
    f.text:SetText(text) f.rate:SetText(rate or "")
end
-- the rate also falls while nothing is gained
C_Timer.NewTicker(15, function() if f and f:IsShown() and HG.parts.bars.running then HG.Safe(B.XPDraw) end end)
local waits
local function soon() -- a hand-in gives several of these at once
    if waits then return end
    waits = true
    C_Timer.After(.1, function() waits = nil B.XPDraw() end)
end
for _, e in ipairs({ "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD", "UPDATE_FACTION", "ENABLE_XP_GAIN", "DISABLE_XP_GAIN" }) do
    HG.On(e, soon, "bars")
end

function B.XP(want)
    if want then
        if not f then build() end
        B.XPDraw()
    elseif f then
        f:Hide()
    end
end
