-- Skill gains: "+1 Mining" with its icon and the new rank floats up and fades, professions and weapon skills alike.
-- After Handheld Takko, HandheldTakko_SkillPop/SkillPop.lua, by Andy, GPL-3.0.
local _, ns = ...
local HG, S, X = ns.HG, ns.HG.S, ns.HG.Extras
local L = X.L
-- Weapon skills and defense by their skill lines. The game gives them no picture, so each has one here.
local WEAPONS = {
    [43] = "INV_Sword_04", [55] = "INV_Sword_27", [44] = "INV_Axe_01", [172] = "INV_Axe_09", [54] = "INV_Mace_01", [160] = "INV_Hammer_05",
    [173] = "INV_Weapon_ShortBlade_05", [162] = "INV_Gauntlets_04", [136] = "INV_Staff_08", [229] = "INV_Spear_06",
    [45] = "INV_Weapon_Bow_05", [226] = "INV_Weapon_Crossbow_01", [46] = "INV_Weapon_Rifle_01", [176] = "INV_ThrowingKnife_02",
    [228] = "INV_Wand_01", [95] = "INV_Shield_06",
}
local STAY, RISE, H, ICON, GAP = 2.6, 60, 40, 34, 8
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
            if name and rank and rank > 0 then out["p" .. (HG.Num(line) or name)] = { name = name, icon = icon, rank = rank, top = top or 0, prof = true } end
        end
    end
    if HG.DB("skillpop").weapons and C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID then
        for id, icon in pairs(WEAPONS) do
            local info = C_SkillInfo.GetSkillLineInfoByID(id)
            local rank = info and HG.Num(info.rank)
            if rank and rank > 0 and HG.Str(info.name) then out["w" .. id] = { name = info.name, icon = "Interface\\Icons\\" .. icon, rank = rank, top = HG.Num(info.maxRank) or 0 } end
        end
    end
    return out
end

local function paint(f, s)
    f.icon:SetTexture(s.icon or 136248)
    f.main:SetText(("|cff73c759+%d|r %s"):format(f.gain, s.name))
    local rank = s.top > 0 and s.rank .. " / " .. s.top or tostring(s.rank)
    -- the last rank of the game has nothing to train after it
    if s.prof and s.top > 0 and s.top < 300 and s.rank >= s.top then rank = rank .. "  |cfff2bf40" .. L.CAPPED .. "|r" end
    f.sub:SetText(rank)
    -- as wide as its words, so the picture and the text stand in the middle together
    f:SetWidth(ICON + GAP + math.ceil(math.max(HG.Num(f.main:GetStringWidth()) or 0, HG.Num(f.sub:GetStringWidth()) or 0)))
end
local function step(f, dt)
    f.t = f.t + dt
    local p = math.min(1, f.t / STAY)
    f:SetAlpha(HG.Clamp(math.min(f.t / .15, (STAY - f.t) / .7), 0, 1))
    f:ClearAllPoints()
    -- the next one stands under the first: over it is the guide's arrow
    f:SetPoint("BOTTOM", anchor, "CENTER", 0, -f.row * (H + 6) + RISE * (1 - (1 - p) * (1 - p)))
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
        f.icon = S.Icon(f, ICON)
        f.icon:SetPoint("LEFT")
        S.Rim(f, f.icon, S.GOLD)
        -- it stands on the world with no box behind it, so the letters have an outline
        f.main, f.sub = S.Text(f, 20, S.GOLD, true), S.Text(f, 13)
        S.Font(f.main, 20, true, "OUTLINE") S.Font(f.sub, 13, false, "OUTLINE")
        f.main:SetJustifyH("LEFT") f.sub:SetJustifyH("LEFT")
        f.main:SetPoint("TOPLEFT", ICON + GAP, 1)
        f.sub:SetPoint("TOPLEFT", ICON + GAP, -24)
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
HG.On("PLAYER_REGEN_ENABLED", soon, "skillpop") -- what a fight kept hidden
-- For the settings window: weapons too, and a sample
function X.SkillWeapons(on) HG.DB("skillpop").weapons = on and true or false look(true) end
function X.SkillSample() if anchor then pop("sample", { name = L.SKILL, icon = 136248, rank = 75, top = 75, prof = true }, 1) end end

HG.Part{ key = "skillpop", title = L.SKILL, defaults = { weapons = true, asked = false }, clash = { "HandheldTakko_SkillPop" },
    enable = function()
        -- until 0.12 weapons were off at first and older saves say so; they come on once, a later "off" stays
        local db = HG.DB("skillpop")
        if not db.asked then db.asked, db.weapons = true, true end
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
