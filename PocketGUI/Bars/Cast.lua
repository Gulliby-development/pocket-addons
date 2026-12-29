-- The player's cast bar
local _, ns = ...
local HG, B = ns.HG, ns.Bars
local S = HG.S
local CAST, CHANNEL, DONE, FAIL = { .85, .62, .22 }, { .36, .66, .82 }, S.GOOD, S.BAD
local f, state, from, to, till
local ICON = 28

local function build()
    f = CreateFrame("Frame", "PocketGUICast", UIParent)
    f:SetSize(210, 26)
    f:SetFrameStrata("MEDIUM")
    f:Hide()
    f.icon = S.Icon(f, 26)
    f.icon:SetPoint("LEFT", 0, 0)
    f.bar = S.Bar(f)
    f.bar:SetPoint("TOPLEFT", ICON, 0)
    f.bar:SetPoint("BOTTOMRIGHT", 0, 0)
    f.spark = f.bar:CreateTexture(nil, "OVERLAY")
    f.spark:SetSize(2, ICON - 2)
    f.spark:SetColorTexture(1, .95, .8, .9)
    f.time = S.Text(f.bar, 16, S.TEXT, true)
    f.time:SetWidth(44) f.time:SetJustifyH("RIGHT")
    f.time:SetPoint("RIGHT", -5, 0)
    f.name = S.Text(f.bar, 14)
    f.name:SetPoint("LEFT", 5, 0)
    f.name:SetPoint("RIGHT", f.time, "LEFT", -4, 0)
    f.name:SetJustifyH("LEFT")
    f.name:SetWordWrap(false)
    f:SetScript("OnUpdate", function() B.CastTick() end)
    -- on the line of the two health bars, over the pad's buttons
    HG.Place{ key = "cast", title = B.L.CAST, part = "bars", frame = f, x = 407, y = 540, w = 210, h = 26, at = "BOTTOM" }
end

local function paint(c) f.bar:SetStatusBarColor(c[1], c[2], c[3]) end

function B.CastTick()
    local now = GetTime()
    if state == "end" then
        if now >= till then state = nil f:Hide() return end
        f:SetAlpha(math.min(1, (till - now) / .25))
        return
    end
    if not from then return end -- the game draws this one by itself
    local at = HG.Clamp(now, from, to)
    local share = to > from and (at - from) / (to - from) or 1
    if state == "channel" then share = 1 - share end
    f.bar:SetValue(share)
    f.spark:SetPoint("CENTER", f.bar, "LEFT", share * f.bar:GetWidth(), 0)
    f.time:SetFormattedText("%.1f", to - at)
    -- The stop event was lost (a loading screen): the bar never stays
    if now > to + 1 then state = nil f:Hide() end
end

local function finish(color, text)
    if state == "end" and not text then return end
    state, till = "end", GetTime() + (text and .8 or .25)
    f.spark:Hide()
    f.time:SetText("")
    f.bar:SetMinMaxValues(0, 1)
    f.bar:SetValue(1)
    paint(color)
    if text then f.name:SetText(text) end
end

local function start(channel)
    local name, icon, a, b, _
    if channel then _, name, icon, a, b = B.Ask("UnitChannelInfo", "player") else _, name, icon, a, b = B.Ask("UnitCastingInfo", "player") end
    if type(name) == "nil" then return false end
    state = channel and "channel" or "cast"
    f:SetAlpha(1)
    f.name:SetText(name)
    f.icon:SetTexture(icon)
    paint(channel and CHANNEL or CAST)
    a, b = HG.Num(a), HG.Num(b)
    if a and b then
        from, to = a / 1000, b / 1000
        f.bar:SetMinMaxValues(0, 1)
        f.spark:Show()
        f:Show()
        B.CastTick()
    else -- the times are hidden from us: the game fills the bar itself
        from, to = nil, nil
        f.spark:Hide()
        f.time:SetText("")
        local get = channel and UnitChannelDuration or UnitCastingDuration
        local d = get and get("player")
        if type(d) ~= "nil" and f.bar.SetTimerDuration and Enum.StatusBarTimerDirection then
            f.bar:SetTimerDuration(d, Enum.StatusBarInterpolation.Immediate,
                channel and Enum.StatusBarTimerDirection.RemainingTime or Enum.StatusBarTimerDirection.ElapsedTime)
        else
            f.bar:SetMinMaxValues(0, 1)
            f.bar:SetValue(1)
        end
        f:Show()
    end
    return true
end

local function on(event, fn)
    HG.On(event, function(unit) if unit == "player" and f and B.db and B.db.cast then fn() end end, "bars")
end
local function going() return type((B.Ask("UnitCastingInfo", "player"))) ~= "nil" end
local function flowing() return type((B.Ask("UnitChannelInfo", "player"))) ~= "nil" end
on("UNIT_SPELLCAST_START", function() start(false) end)
on("UNIT_SPELLCAST_DELAYED", function() start(false) end)
on("UNIT_SPELLCAST_CHANNEL_START", function() start(true) end)
on("UNIT_SPELLCAST_CHANNEL_UPDATE", function() start(true) end)
-- A stop, a failure or an interrupt of another spell comes too while this one goes on
on("UNIT_SPELLCAST_STOP", function() if state == "cast" and not going() then finish(DONE) end end)
on("UNIT_SPELLCAST_CHANNEL_STOP", function() if state == "channel" and not flowing() then finish(CHANNEL) end end)
on("UNIT_SPELLCAST_FAILED", function() if state == "cast" and not going() then finish(FAIL, B.L.BROKEN) end end)
on("UNIT_SPELLCAST_INTERRUPTED", function()
    if state and not going() and not flowing() then finish(FAIL, B.L.BROKEN) end
end)
HG.On("PLAYER_ENTERING_WORLD", function()
    if f and B.db and B.db.cast and not start(false) and not start(true) then state = nil f:Hide() end
end, "bars")

function B.Cast(want)
    if want then
        if not f then build() end
        if not start(false) then start(true) end
    elseif f then
        state = nil
        f:Hide()
    end
end
