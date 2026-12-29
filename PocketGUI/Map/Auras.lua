-- The player's buffs and debuffs: the game's own buttons with cropped icons, a thin edge and our font.
-- Their place, size and order stay the Edit Mode layout's.
local _, ns = ...
local HG, M = ns.HG, ns.Map
local S = HG.S
local had = setmetatable({}, { __mode = "k" }) -- button -> { rim, fonts }

local function font(fs, size, keep)
    if not fs then return end
    keep[fs] = keep[fs] or fs:GetFontObject() or false
    S.Font(fs, size, true, "OUTLINE")
end
local function dress(b)
    if b.isAuraAnchor or not b.Icon then return end
    local own = had[b]
    if not own then
        own = { fonts = {}, rim = S.Rim(b, b.Icon) } -- lines, not a plate: the game draws the icon in the lowest layer
        had[b] = own
    end
    for _, t in ipairs(own.rim) do t:Show() end
    b.Icon:SetTexCoord(.08, .92, .08, .92)
    -- In some languages the game gives the time its font anew on every frame: leave it there
    if not SMALLER_AURA_DURATION_FONT_MIN_THRESHOLD then font(b.Duration, 11, own.fonts) end
    font(b.Count, 12, own.fonts)
end
local function undress(b)
    local own = had[b]
    if not own then return end
    for _, t in ipairs(own.rim) do t:Hide() end
    b.Icon:SetTexCoord(0, 1, 0, 1)
    for fs, object in pairs(own.fonts) do if object then fs:SetFontObject(object) end end
    own.fonts = {}
end

function M.Auras(want)
    for _, name in ipairs({ "BuffFrame", "DebuffFrame" }) do
        local f = _G[name]
        for _, b in ipairs(f and f.auraFrames or {}) do if want then dress(b) else undress(b) end end
    end
end
