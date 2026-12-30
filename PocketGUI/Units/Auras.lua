-- Effects on the target, the focus and the party, through the game's own container for addons
-- (Blizzard_AuraContainer, CustomAuraContainerTemplate): it reads, sorts and draws them itself, also in a fight,
-- where an addon may not. We only give the filters, the sizes and the pictures.
local _, ns = ...
local HG, U = ns.HG, ns.Units
local S, L = HG.S, U.L

-- runs once per icon, when it is made
local clock
local function dress(size, timer)
    if timer and not clock and CreateFont then
        clock = CreateFont("PocketGUIAuraTime")
        S.Font(clock, 14, true, "OUTLINE")
    end
    return function(btn)
        btn:SetSize(size, size)
        local edge = btn:CreateTexture(nil, "BACKGROUND")
        edge:SetAllPoints() edge:SetColorTexture(0, 0, 0, 1)
        -- poison, magic and the like colour the edge
        local kind = btn:CreateTexture(nil, "BORDER")
        kind:SetAllPoints() kind:SetTexture(S.FLAT)
        btn:AddDispelTypeTexture(kind, { style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset })
        local icon = btn:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", 1, -1) icon:SetPoint("BOTTOMRIGHT", -1, 1)
        icon:SetTexCoord(.08, .92, .08, .92)
        btn:SetIcon(icon)
        local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
        cd:SetAllPoints(icon) cd:SetReverse(true) cd:SetHideCountdownNumbers(not timer) if timer and clock and cd.SetCountdownFont then cd:SetCountdownFont("PocketGUIAuraTime") end cd:SetDrawEdge(false)
        btn:SetDurationCooldown(cd)
        local over = CreateFrame("Frame", nil, btn)
        over:SetAllPoints() over:SetFrameLevel(cd:GetFrameLevel() + 2)
        local n = S.Text(over, 11, S.TEXT, true)
        n:SetPoint("BOTTOMRIGHT", 1, -1)
        btn:SetApplicationCount(n)
    end
end

-- groups: { key, filter, size, max, gap }; `line` is the longest row, rows grow up from the lower left corner
local function container(parent, unit, line, groups)
    if not C_AddOns.IsAddOnLoaded("Blizzard_AuraContainer") and C_AddOns.LoadAddOn then C_AddOns.LoadAddOn("Blizzard_AuraContainer") end
    local ok, c = pcall(CreateFrame, "AuraContainer", nil, parent, "CustomAuraContainerTemplate")
    if not ok or not c or not c.AddAuraGroup then return end -- a client without it: no effects, the rest works
    c:SetSize(1, 1)
    c:SetUnit(unit)
    c:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
    c:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Up)
    c:SetFlowLayoutMaximumLineSize(line)
    for _, g in ipairs(groups) do
        c:AddAuraGroup(g[1], g[2], { maxFrameCount = g[4], initializeFrame = dress(g[3], g.timer),
            layout = { elementSpacing = g.space or 3, lineSpacing = 3, groupSpacing = g[5] or 0, groupLineSpacing = 3, elementWidth = g[3], elementHeight = g[3] } })
    end
    return c
end

function U.TargetAuras(b)
    local h = CreateFrame("Frame", nil, U.layer)
    h:SetSize(200, 28)
    h:SetFrameLevel(540)
    h:Hide()
    HG.Place{ key = "units.auras", title = L.AURAS, part = "units", frame = h, x = 674, y = 552, w = 200, h = 28, at = "BOTTOM" }
    -- Over the target's name: your effects big with their time, one small row over them: the others' and its buffs
    local low = container(h, "target", 100, { { "mine", "HARMFUL|PLAYER", 28, 3, timer = true, space = 6 } })
    local high = container(h, "target", 206, { { "others", "HARMFUL|!PLAYER", 20, 5 }, { "buffs", "HELPFUL", 20, 3, 12 } })
    if low then low:SetPoint("BOTTOMLEFT") end
    if high then high:SetPoint("BOTTOMLEFT", 0, 34) end
    b.after = function(show)
        h:SetShown(show)
        if show then for _, c in ipairs({ low or false, high or false }) do if c then c:UpdateAllAuras() end end end
    end
end

function U.FocusAuras(b)
    local c = container(b, "focus", 160, { { "mine", "HARMFUL|PLAYER", 20, 3 } })
    if not c then return end
    c:SetPoint("BOTTOMLEFT", b, "BOTTOMRIGHT", -72, 7) -- at the end of the bar itself
    b.after = function(show) if show then c:UpdateAllAuras() end end
end

-- What you can take off a group member: right of the box, in a tile in its lower right corner
function U.PartyAuras(b, unit)
    local tile = b.o.tile
    local c = container(b, unit, tile and 44 or 70, { { "off", "HARMFUL|RAID", 20, tile and 2 or 3, space = tile and 1 or nil } })
    if not c then return end
    if tile then c:SetPoint("BOTTOMLEFT", b, "BOTTOMRIGHT", -44, b.o.power + 1)
    else c:SetPoint("BOTTOMLEFT", b, "BOTTOMRIGHT", 4, 2) end
    b.auraBox = c
    b.after = function(show) if show then c:UpdateAllAuras() end end
end
