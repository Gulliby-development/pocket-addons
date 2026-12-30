-- What the gathering files (Gather/, made by tools/neats/build_gather.py) ask of the look and the client, answered with
-- Pocket Neats' own. Loads before them.
local PN = select(2, ...).PN
local ns = PN.Gather
ns.Game = PN.Farm.Game
local S = {}
ns.Skin = S

local ART = "Interface\\AddOns\\PocketNeats\\Gather\\Art\\"
S.ROUND, S.GLOW_TEX = ART .. "Round", ART .. "Glow"
S.GOLD, S.GOLD_DIM = { 1, .82, 0 }, { .788, .651, .275 }
S.TEXT, S.MUTED, S.FAINT = { .957, .929, .886 }, { .769, .722, .651 }, { .612, .561, .486 }
S.GOOD = { .404, .831, .486 }
S.BASE = .2
function S.MotionIn() end

function S.AuctionPrice(...) return PN.Farm.Skin.AuctionPrice(...) end
S.FillDefaults = PN.Farm.Skin.FillDefaults
function S.SavedTables(db, ...)
    for i = 1, select("#", ...) do
        local k = select(i, ...)
        if db[k] ~= nil and type(db[k]) ~= "table" then db[k] = nil end
    end
end
function S.MoneyText(copper) return PN.Coins(copper) end
function S.SetFont(region, size, flags) PN.Font(region, size, false, flags) end
function S.Text(parent, size, color) return PN.Text(parent, size, nil, color) end

function S.RoundMask(owner, t, file)
    if not owner.CreateMaskTexture then return end
    local m = owner:CreateMaskTexture()
    if not m then return end
    m:SetTexture(file or S.ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(t)
    t:AddMaskTexture(m)
    return m
end
function S.Circle(parent, size, color, layer, sub)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0)
    t:SetTexture(S.ROUND)
    t:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
    t:SetSize(size, size)
    return t
end
-- The quest log's colour of a level
function S.LevelColor(level, mine)
    if GetQuestDifficultyColor then
        local c = GetQuestDifficultyColor(level)
        if c then return { c.r, c.g, c.b } end
    end
    local d = level - (mine or UnitLevel("player") or level)
    return d >= 5 and { 1, .2, .15 } or d >= 3 and { 1, .5, .25 } or d >= -2 and { 1, .85, .1 }
        or d >= -8 and { .3, .8, .3 } or { .6, .6, .6 }
end

-- The scanner "grows now" needs a cursor that reaches the minimap. In gamepad mode the game keeps it in
-- mouselook, where it touches no frame, and an addon can not end that (tried on the console, 2026-12-30). So it is not here.
function ns.Grows() end
function ns.StopGrows() end
function ns.Standing() end
ns.LiveMap = { IsAway = function() return false end }
function ns.Text(key) return ns.L[key] end
