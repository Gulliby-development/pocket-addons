-- Quiet blocks: in place of the game's window "addon blocked", a line in the chat and a card with a big Reload button.
-- After Handheld Takko, HandheldTakko_QuietPopups/QuietPopups.lua, by Andy, GPL-3.0.
local _, ns = ...
local HG, S, X = ns.HG, ns.HG.S, ns.HG.Extras
local L = X.L
local EVENT = "ADDON_ACTION_FORBIDDEN"
local card, count, seen = nil, 0, {}

local function build()
    card = CreateFrame("Frame", nil, UIParent)
    card:SetSize(360, 64)
    card:SetFrameStrata("DIALOG")
    card:EnableMouse(true)
    S.Box(card, .94, S.WARN)
    card.title = S.Text(card, 14, S.WARN, true)
    card.title:SetPoint("TOPLEFT", 12, -12)
    card.text = S.Text(card, 12)
    card.text:SetPoint("TOPLEFT", 12, -34)
    card.text:SetWidth(184)
    card.text:SetJustifyH("LEFT")
    card.text:SetWordWrap(false)
    local function button(w, x, text, fn)
        local b = CreateFrame("Button", nil, card)
        b:SetSize(w, 48)
        b:SetPoint("RIGHT", x, 0)
        S.Box(b, .9, S.GOLD)
        local fs = S.Text(b, 14, S.TEXT, true)
        fs:SetPoint("CENTER")
        fs:SetText(text)
        b:SetScript("OnClick", fn)
        return b
    end
    card.reload = button(96, -56, L.RELOAD, function() ReloadUI() end)
    card.close = button(44, -8, "x", function() card:Hide() count = 0 end)
    card:Hide()
    HG.Place{ key = "quiet", title = L.QUIET, part = "quiet", frame = card, x = 332, y = 110, w = 360, h = 64, icon = "Interface\\Icons\\INV_Misc_Gear_01" }
end

-- Other addons' blocks come here too: the game names the addon it blames, not always the right one
HG.On(EVENT, function(addon, action)
    addon, action = HG.Str(addon) or L.ADDON, HG.Str(action) or "?"
    count = count + 1
    card.title:SetText(count > 1 and L.BLOCKED_N:format(count) or L.BLOCKED)
    card.text:SetText(addon .. ": " .. action)
    card:Show()
    local key = addon .. "|" .. action
    if seen[key] then return end
    seen[key] = true
    HG.Say(L.BLOCKED_SAY:format(addon, action))
end, "quiet")

local took
HG.Part{ key = "quiet", title = L.QUIET, clash = { "HandheldTakko_QuietPopups" },
    enable = function()
        if not card then build() end
        -- the game's own listener that opens its window
        took = GameEvent and GameEvent.UnregisterInternalEvent and pcall(GameEvent.UnregisterInternalEvent, EVENT) or false
    end,
    disable = function()
        count = 0
        if card then card:Hide() end
        if took then
            pcall(GameEvent.RegisterInternalEvent, EVENT, function(...) return GameEvent.HandleAddonActionForbidden(...) end)
            took = nil
        end
    end,
}
