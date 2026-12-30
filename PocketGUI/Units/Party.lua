-- The party and the raid. On a client without the raid style party: you first, then the game's four member frames under
-- our boxes, and nothing of these alone or in a raid.
-- The game's party frame has no place for you, so your row is only a picture over its first member; to target
-- yourself, press your own frame.
local _, ns = ...
local HG, U = ns.HG, ns.Units
local SPEC = { w = 125, h = 56, name = 14, health = 26, power = 6, pad = 0, leader = true, ready = true }
local rows = {}

local function spec(more)
    local o = {}
    for k, v in pairs(SPEC) do o[k] = v end
    for k, v in pairs(more or {}) do o[k] = v end
    return o
end

local function me()
    if rows.me or not U.layer or not PartyFrame then return rows.me end
    rows.me = U.Box("player", spec())
    rows.me:SetPoint("BOTTOMLEFT", PartyFrame, "TOPLEFT", -2, 7)
    U.PartyAuras(rows.me, "player")
    return rows.me
end

---------------------------------------------------------------------------
-- With the gamepad interface the game always draws a party as raid style frames (EditModeManager.lua,
-- UseRaidStylePartyFrames): five of them, you among them, each telling its unit in `unit`. A raid is up to eight such
-- columns side by side (CompactRaidGroup1 to 8, five members each). They take the presses and the pad's targeting, so
-- they stay; our tiles lie over them, one look for a party and a raid, and follow whom each one stands for.
-- The size is the one Setup/Layout.lua gives the game's frames, so the tiles stand without a gap.
local TILE = { tile = true, w = 90, h = 44, pad = 0, name = 16, health = 39, power = 5, leader = true, ready = true, range = true }
local DRAWN = { "healthBar", "powerBar", "centerStatusIcon", "readyCheckIcon", "background", "horizDivider", "horizTopBorder", "horizBottomBorder", "vertLeftBorder", "vertRightBorder", "name", "statusText", "roleIcon", "overAbsorbGlow", "overHealAbsorbGlow", "totalAbsorb", "totalAbsorbOverlay", "myHealPrediction", "otherHealPrediction", "myHealAbsorb" }
local LISTS = { "buffFrames", "debuffFrames", "dispelDebuffFrames" }
local function bare(f) -- what the game draws of a member, but not the marks of the pad's targeting
    for _, k in ipairs(DRAWN) do
        local r = f[k]
        if type(r) == "table" and r.SetAlpha then U.Hide(r, r.SetVertexColor ~= nil) end
    end
    for _, k in ipairs(LISTS) do for _, r in ipairs(type(f[k]) == "table" and f[k] or {}) do U.Hide(r) end end
end
local columns = {} -- the game's group frame -> its tiles
local function members(g) return type(g) == "table" and type(g.memberUnitFrames) == "table" and g.memberUnitFrames or nil end
local function compact()
    local g = _G.CompactPartyFrame
    return g and g:IsShown() and members(g) or nil
end
local function column(g)
    local list = members(g)
    if not list or not U.layer then return end
    for _, r in ipairs({ g.title or false, g.borderFrame or false }) do if r then U.Hide(r) end end
    columns[g] = columns[g] or {}
    for i, f in ipairs(list) do
        local b, unit = columns[g][i], HG.Str(f.unit)
        if not b and unit then -- an empty place gets its tile when somebody takes it
            b = U.Box("none", TILE)
            U.PartyAuras(b, "none")
            columns[g][i] = b
            U.Attach(b, f)
        end
        bare(f)
        if b then
            b:ClearAllPoints() b:SetPoint("CENTER", f)
            if unit and unit ~= b.unit then U.Retarget(b, unit) end
        end
    end
end
local function paintTiles()
    column(_G.CompactPartyFrame)
    for i = 1, 8 do column(_G["CompactRaidGroup" .. i]) end
end

-- The game makes its member frames when a party first shows, and may deal them out anew
function U.PaintParty()
    if not PartyFrame or not U.on then return end
    paintTiles()
    for i = 1, 4 do
        local f = PartyFrame["MemberFrame" .. i]
        if f then
            local b = rows[i]
            if not b then
                b = U.Box("party" .. i, spec{ range = true })
                U.PartyAuras(b, "party" .. i)
                rows[i] = b
            end
            U.Strip(f)
            b:ClearAllPoints()
            b:SetPoint("CENTER", f)
            U.Attach(b, f)
        end
    end
    if PartyFrame.Background then U.Hide(PartyFrame.Background) end
end

function U.FollowParty()
    if not U.on or not PartyFrame then return end
    for _, tiles in pairs(columns) do for _, b in pairs(tiles) do U.Follow(b) end end
    if compact() then
        if rows.me then rows.me:Hide() if rows.me.after then rows.me.after(false) end end
        return
    end
    local show = IsInGroup() and not IsInRaid() and PartyFrame:IsVisible() and PartyFrame.MemberFrame1 ~= nil and PartyFrame.MemberFrame1:IsVisible()
    if show and not me() then return end
    if rows.me then
        rows.me:SetShown(show or false)
        if show then U.Refresh(rows.me) end
        if rows.me.after then rows.me.after(show) end
    end
    for i = 1, 4 do if rows[i] and rows[i].game then U.Follow(rows[i]) end end
end

-- after the game has set its own frames
HG.On("GROUP_ROSTER_UPDATE", function()
    C_Timer.After(0, function() if U.on then U.PaintParty() U.FollowParty() end end)
end, "units")
