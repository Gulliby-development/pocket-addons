-- Skill gains: "+1 Mining" with the new rank floats up and fades.
-- After Handheld Takko, HandheldTakko_SkillPop/SkillPop.lua, by Andy, GPL-3.0.
local _, ns = ...
local HG, S, X = ns.HG, ns.HG.S, ns.HG.Extras
local L = X.L
-- weapon skills and defense, by their skill lines
local WEAPONS = { 43, 44, 45, 46, 54, 55, 136, 160, 162, 172, 173, 176, 226, 228, 229, 95 }
local STAY, RISE, H = 2.6, 60, 40
local anchor
local known, active, pool = {}, {}, {}

local function read()
    local out = {}
    -- a profession the character lacks is a gap in the answer, so every slot is looked at
    local list = { GetProfessions() }
    for i = 1, 6 do
        if list[i] then
            local name, icon, rank, top, _, _, line = GetProfessionInfo(list[i])
            name, rank, top = HG.Str(name), HG.Num(rank), HG.Num(top)
            if name and rank then out["p" .. (HG.Num(line) or name)] = { name = name, icon = icon, rank = rank, top = top or 0, prof = true } end
        end
    end
    if HG.DB("skillpop").weapons and C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID then
        for _, id in ipairs(WEAPONS) do
            local info = C_SkillInfo.GetSkillLineInfoByID(id)
            local rank = info and HG.Num(info.rank)
            if rank and rank > 0 and HG.Str(info.name) then out["w" .. id] = { name = info.name, rank = rank, top = HG.Num(info.maxRank) or 0 } end
        end
    end
    return out
end

local function paint(f, s)
    f.icon:SetShown(s.icon ~= nil)
    if s.icon then f.icon:SetTexture(s.icon) end
    f.main:SetText(("|cff73c759+%d|r %s"):format(f.gain, s.name))
    local rank = s.top > 0 and s.rank .. " / " .. s.top or tostring(s.rank)
    -- the last rank of the game has nothing to train after it
    if s.prof and s.top > 0 and s.top < 300 and s.rank >= s.top then rank = rank .. "  |cfff2bf40" .. L.CAPPED .. "|r" end
    f.sub:SetText(rank)
end
local function step(f, dt)
    f.t = f.t + dt
    local p = math.min(1, f.t / STAY)
    f:SetAlpha(HG.Clamp(math.min(f.t / .15, (STAY - f.t) / .7), 0, 1))
    f:ClearAllPoints()
    f:SetPoint("BOTTOM", anchor, "CENTER", 0, f.row * (H + 6) + RISE * (1 - (1 - p) * (1 - p)))
    if f.t < STAY then return end
    f:Hide()
    for i, a in ipairs(active) do if a == f then table.remove(active, i) break end end
    pool[#pool + 1] = f
end
local function pop(key, s, gain)
    for _, f in ipairs(active) do
        if f.key == key then f.gain, f.t = f.gain + gain, .15 return paint(f, s) end
    end
    local f = table.remove(pool)
    if not f then
        f = CreateFrame("Frame", nil, UIParent)
        f:SetFrameStrata("HIGH")
        f:SetSize(220, H)
        f.icon = S.Icon(f, 32)
        f.icon:SetPoint("LEFT")
        f.main = S.Text(f, 20, S.GOLD, true)
        f.main:SetPoint("TOPLEFT", 40, 0)
        f.sub = S.Text(f, 13)
        f.sub:SetPoint("TOPLEFT", 40, -24)
        f:SetScript("OnUpdate", step)
    end
    local taken = {}
    for _, a in ipairs(active) do taken[a.row] = true end
    f.row = 0
    while taken[f.row] do f.row = f.row + 1 end
    f.key, f.gain, f.t = key, gain, 0
    active[#active + 1] = f
    paint(f, s)
    step(f, 0)
    f:Show()
end
local function look(silent)
    if not HG.parts.skillpop.running then return end
    for key, s in pairs(read()) do
        local before = known[key]
        if before and s.rank > before and not silent then pop(key, s, s.rank - before) end
        known[key] = s.rank
    end
end
local soon = X.Soon(0, look)
HG.On("SKILL_LINES_CHANGED", soon, "skillpop")
HG.On("CHAT_MSG_SKILL", soon, "skillpop")
-- For the settings window: weapons too, and a sample
function X.SkillWeapons(on) HG.DB("skillpop").weapons = on and true or false look(true) end
function X.SkillSample() if anchor then pop("sample", { name = L.SKILL, icon = 136248, rank = 75, top = 75, prof = true }, 1) end end

HG.Part{ key = "skillpop", title = L.SKILL, defaults = { weapons = false }, clash = { "HandheldTakko_SkillPop" },
    enable = function()
        if not anchor then
            anchor = CreateFrame("Frame", nil, UIParent)
            anchor:SetSize(220, H)
            HG.Place{ key = "skillpop", title = L.SKILL, part = "skillpop", frame = anchor, x = 402, y = 194, w = 220, h = H, icon = "Interface\\Icons\\Trade_Engineering" }
        end
        wipe(known)
        look(true)
    end,
    disable = function()
        for i = #active, 1, -1 do active[i]:Hide() pool[#pool + 1] = table.remove(active, i) end
    end,
}
