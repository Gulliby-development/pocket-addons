-- The supplies: a strip of icons from the XP bar to the left, one per place of the kit the bags can fill:
-- weapon, elixirs that stack, flask, food, drink, potions, runes, explosives (the places of our Gulli Buff Advisor). A tap uses it. What is missing on the hero stands nearest to the bar,
-- so pressing one and the same place puts everything on in turn.
-- The icons are secure buttons: placed, shown and aimed only out of a fight; in a fight only pictures and texts change.
local ns = select(2, ...)
local L = select(2, ...).Words
local PN = ns.PN
local S = { CELL = 36, ICON = 32, HIGH = 36, MAX = 14, GAP = 8, FOOT = 4, SOON = 300 }
PN.S = S
local MAIN_HAND, WELL_FED = 16, 19705   -- any food buff has the name of that spell
local WAIT = { food = 14, chili = 14, weapon = 6, elixir = 4, flask = 4, drink = 4, blasted = 4 }   -- seconds a press needs until its buff shows
local EDGED = { [0] = true, [1] = true, [6] = true, [7] = true, [8] = true, [13] = true, [15] = true }
local BLUNT = { [4] = true, [5] = true, [10] = true, [13] = true }
local MANA = { PRIEST = true, PALADIN = true, HUNTER = true, SHAMAN = true, WARLOCK = true, DRUID = true, MAGE = true }
local ORDER = { weapon = 1, elixir = 2, blasted = 3, food = 4, chili = 5, drink = 6, flask = 7,
    health = 8, sick = 9, mana = 10, rejuv = 11, rage = 12, rune = 13, fight = 14, bomb = 15, bandage = 16 }
local BUFF = { weapon = true, elixir = true, food = true, chili = true, drink = true, flask = true, blasted = true }
local STACKS = { elixir = true, drink = true }   -- several at once, as long as they give different stats
-- What serves whom: a stat that is not here serves everybody
local CASTER = { PRIEST = true, WARLOCK = true, MAGE = true }
local function mana(class) return MANA[class] end
local function hits(class) return not CASTER[class] end
local function only(...) local t = {} for _, c in ipairs({ ... }) do t[c] = true end return function(class) return t[class] end end
local SERVES = {
    INTELLECT = mana, SPIRIT = mana, MP5 = mana, MANA = mana, SPELL_DAMAGE = mana, HEALING = mana,
    STRENGTH = hits, AGILITY = hits, ATTACK_POWER = hits, WEAPON_DAMAGE = hits, EXPERTISE = hits,
    HOLY_DAMAGE = only("PALADIN", "PRIEST"), FIRE_DAMAGE = only("MAGE", "WARLOCK", "SHAMAN"), FROST_DAMAGE = only("MAGE", "SHAMAN"),
    SHADOW_DAMAGE = only("PRIEST", "WARLOCK"), NATURE_DAMAGE = only("DRUID", "SHAMAN", "HUNTER"),
}
local ENGINEERING = 202
local f, nextOne
local cells, state = {}, {}   -- state: group -> { on, till, pressed, tried, names } as last known

local function ask(fn, ...)
    if not fn then return end
    local r = { pcall(fn, ...) }
    if r[1] then return unpack(r, 2, 10) end
end
-- An oil counts by its charges
local function count(id) return PN.Num(ask(C_Item.GetItemCount, id, false, (PN.BUFF_ITEMS[id] or {}).uses ~= nil)) or 0 end

-- The rank of a profession, 0 without it. A profession the hero lacks leaves a hole in the game's answer.
function S.Skill(line)
    if not (GetProfessions and GetProfessionInfo) then return 0 end
    for i = 1, 6 do
        local index = select(i, GetProfessions())
        if index then
            local rank, _, _, _, id = select(3, ask(GetProfessionInfo, index))
            if id == line then return PN.Num(rank) or 0 end
        end
    end
    return 0
end
-- Two with a stat in common do not stack; the critical chance some give beside it does not count
local function clash(a, b)
    if a.group and a.group == b.group then return true end
    for stat in pairs(a[3]) do if stat ~= "CRIT" and b[3][stat] then return true end end
    return false
end

-- What the bags hold of the list, and may be used by this character: group -> items, the strongest first
local function fits(id, d, class, level, sub)
    local need = PN.Num((select(5, ask(C_Item.GetItemInfo, id)))) or d[2]
    if math.max(need, d[2]) > level or d.class and not d.class:find(class, 1, true) then return false end
    if d[1] == "mana" or d[1] == "rejuv" or d.res == "mana" then return MANA[class] == true end
    if d.res == "energy" then return class == "ROGUE" end
    if d.melee and not hits(class) then return false end
    if d.eng and S.Skill(ENGINEERING) < d.eng then return false end
    local serves = next(d[3]) == nil
    for stat, n in pairs(d[3]) do if n > 0 and (not SERVES[stat] or SERVES[stat](class)) then serves = true end end
    if not serves then return false end
    if d[1] ~= "weapon" then return true end
    if not sub then return false end
    return d.fits == "any" or d.fits == "edged" and EDGED[sub] or d.fits == "blunt" and BLUNT[sub]
        or d.fits == "melee" and (EDGED[sub] or BLUNT[sub]) or d.fits == "staff" and sub == 10 or false
end
local function bought()
    local db = PN.db.stripWhat == "bought" and _G.PocketHelperCharDB
    local marks = type(db) == "table" and type(db.supplies) == "table" and db.supplies
    if marks and next(marks) then return marks end   -- without any mark there is nothing to go by: all of them
end
function S.Groups()
    local _, class = UnitClass("player")
    local level, marks = PN.Num(UnitLevel("player")) or 1, bought()
    local held = PN.Num(GetInventoryItemID("player", MAIN_HAND))
    local what, sub
    if held then what, sub = select(6, ask(C_Item.GetItemInfoInstant, held)) end
    sub = what == 2 and PN.Num(sub) or nil
    local out, by, found = {}, {}, {}
    for id, d in pairs(PN.BUFF_ITEMS) do
        if (not marks or marks[id]) and fits(id, d, class, level, sub) and count(id) > 0 then
            found[#found + 1] = { id = id, level = d[2], d = d }
        end
    end
    table.sort(found, function(a, b)
        if a.level ~= b.level then return a.level > b.level end
        local x, y = a.d[3].RESTORE or 0, b.d[3].RESTORE or 0
        if x ~= y then return x > y end
        return a.id > b.id
    end)
    for _, it in ipairs(found) do
        local kind, d, g = it.d[1], it.d, nil
        if STACKS[kind] then
            for _, o in ipairs(out) do if not g and o.kind == kind and clash(PN.BUFF_ITEMS[o.id], d) then g = o end end
        else g = by[kind] end
        if not g then
            local stat = d.group
            if not stat then for k in pairs(d[3]) do if k ~= "CRIT" and (not stat or k < stat) then stat = k end end end
            g = { key = STACKS[kind] and kind .. " " .. (stat or it.id) or kind, kind = kind, id = it.id }
            by[kind], out[#out + 1] = g, g
        end
        g[#g + 1] = it
    end
    return out
end

-- The hero's buffs: name -> the time it ends, 0 for one that does not say; second answer: was any hidden
local function auras()
    local on, hidden = {}, false
    for i = 1, 60 do
        local a = ask(C_UnitAuras and C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
        if PN.Secret(a) then hidden = true break end
        if not a then break end
        local ok, name, ends = pcall(function() return a.name, a.expirationTime end)
        name = ok and PN.Str(name)
        if name then on[name] = PN.Num(ends) or 0 else hidden = true end
    end
    return on, hidden
end

-- Is a stone or an oil on the main hand, and for how many milliseconds; nil when the game hides it.
-- A shaman's own imbue lies beside a stone and is none.
local function stone()
    local slots = Enum and Enum.WeaponSlot
    if C_Item.GetWeaponEnchantInfo and slots then
        local list = ask(C_Item.GetWeaponEnchantInfo, slots.MainHand)
        if type(list) ~= "table" or PN.Secret(list) then return nil end
        local kinds = Enum.ItemEnchantType or {}
        for _, e in pairs(list) do
            if PN.Secret(e) or PN.Secret(e.hasEnchant) or PN.Secret(e.enchantType) then return nil end
            if e.hasEnchant and e.enchantType ~= kinds.Imbue and e.enchantType ~= kinds.Permanent then return true, PN.Num(e.timeLeft) end
        end
        return false
    end
    local has, left = ask(GetWeaponEnchantInfo)
    if PN.Secret(has) then return nil end
    return has and true or false, PN.Num(left)
end

-- What a group's buff does now goes into its state; what the game hides leaves the last word standing
local function look(g, on, hidden)
    local st = state[g.key] or { names = {} }
    state[g.key] = st
    st.id, st.kind = g.id, g.kind
    local now, ends = GetTime(), nil
    if g.kind == "weapon" then
        local has, left = stone()
        if has == nil then return st end
        if has then ends = left and now + left / 1000 or 0 end
    else
        if g.kind == "food" then
            local fed = PN.Str(ask(C_Spell.GetSpellName, WELL_FED))
            if fed then st.names[fed] = true end
        else
            -- also what was drunk before and is gone from the bags
            for _, it in ipairs(g) do
                local name = PN.Str(ask(C_Item.GetItemSpell, it.id))
                if name then st.names[name] = true
                elseif C_Item.RequestLoadItemDataByID then ask(C_Item.RequestLoadItemDataByID, it.id) end
            end
        end
        for name in pairs(st.names) do
            if on[name] then ends = math.max(ends or 0, on[name]) end
        end
        if not ends and hidden then
            if st.till and st.till <= now then st.on, st.till = false, nil end
            return st
        end
    end
    st.on, st.till = ends ~= nil, ends ~= 0 and ends or nil
    if st.on and st.pressed then st.pressed, st.tried = nil, nil end
    if st.pressed and now > st.pressed then st.pressed, st.tried = nil, true end   -- the game refused it: the others go first
    return st
end

-- Runs, but the last one of it was just used: it stays with its time. Not when another place shows the same buff.
local function emptied(groups)
    local seen, out = {}, {}
    for _, g in ipairs(groups) do
        seen[g.key] = true
        for name in pairs(state[g.key].names) do seen[name] = true end
    end
    for key, st in pairs(state) do
        local again = seen[key]
        for name in pairs(st.names) do again = again or seen[name] end
        if not again and st.id and st.kind ~= "weapon" then out[#out + 1] = { key = key, kind = st.kind, id = st.id, { id = st.id } } end
    end
    return out
end

-- The strip as it should be, from the XP bar outwards
function S.List()
    local list, on, hidden = {}, auras()
    local groups = S.Groups()
    for _, g in ipairs(groups) do look(g, on, hidden) end
    for _, g in ipairs(emptied(groups)) do
        if look(g, on, hidden).on then groups[#groups + 1] = g end
    end
    local raid = select(2, ask(IsInInstance)) == "raid"
    for _, g in ipairs(groups) do
        local st = state[g.key]
        local e = { key = g.key, kind = g.kind, id = g.id, n = count(g.id) }
        if BUFF[g.kind] then
            e.left = st.on and st.till and math.max(0, st.till - GetTime()) or nil
            e.on, e.busy = st.on or false, st.pressed ~= nil
            e.soon = e.on and e.left ~= nil and e.left < S.SOON
            e.use = not e.busy and (not e.on or e.soon)
            if e.n == 0 then e.use = false end
            -- a flask is dear: outside a raid it is there to be tapped, but nothing asks for it
            e.spare = e.kind == "flask" and not e.on and not raid
            e.rank = e.spare and 5.5 or e.busy and 4 or not e.on and (st.tried and 2 or 1) or e.soon and 3 or 5
        else
            e.use, e.rank = true, 6
        end
        list[#list + 1] = e
    end
    table.sort(list, function(a, b)
        if a.rank ~= b.rank then return a.rank < b.rank end
        if a.kind ~= b.kind then return ORDER[a.kind] < ORDER[b.kind] end
        return a.key < b.key
    end)
    for i = #list, S.MAX + 1, -1 do list[i] = nil end
    return list
end

-- Icons in a row. Beside the XP bar never more than two rows: a third one would lie on the pet and the health over it.
function S.Per(n)
    if S.moving or PN.db.stripWhere == "own" then return PN.db.stripRow end
    return math.max(PN.db.stripRow, math.ceil(n / 2))
end

-- The bottom right corner of the strip, from the top left corner of the screen
function S.Corner()
    local high = UIParent:GetHeight()
    if S.moving or PN.db.stripWhere == "own" then
        local k = PN.db.stripSize / 100
        return PN.db.stripX + S.HIGH * k, PN.db.stripY + S.HIGH * k
    end
    local bar = PN.XPBar()
    return math.floor((bar and bar.l - S.GAP or PN.Side() + (UIParent:GetWidth() - 2 * PN.Side()) * .3) + .5), high - S.FOOT
end
-- The same place as the top left corner of the first icon, for the moving
function S.Place()
    local x, y = S.Corner()
    local k = PN.db.stripSize / 100
    return math.floor(x - S.HIGH * k + .5), math.floor(y - S.HIGH * k + .5)
end

function S.Left(sec)
    if sec >= 3600 then return L.H:format(math.floor(sec / 3600 + .5)) end
    if sec >= 60 then return L.M:format(math.floor(sec / 60)) end
    return L.S:format(math.floor(sec))
end

local function pressed(b)
    local e = b.e
    if InCombatLockdown() or not e or not e.use or not BUFF[e.kind] or S.moving then return end
    state[e.key].pressed = GetTime() + WAIT[e.kind]
    S.Soon()
end
local function aim(b, e)
    b.e = e
    local id = e and e.use and not S.moving and "item:" .. e.id or nil
    b:SetAttribute("type", id and "item" or nil)
    b:SetAttribute("item", id)
    b:SetAttribute("unit", id and e.kind ~= "weapon" and e.kind ~= "bomb" and "player" or nil)   -- a bomb is thrown, not drunk
    b:SetAttribute("target-slot", id and e.kind == "weapon" and MAIN_HAND or nil)
end
local function secure(name, parent)
    local b = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
    b:RegisterForClicks("AnyUp")
    b:SetAttribute("useOnKeyDown", false)
    b:HookScript("OnClick", pressed)
    return b
end
local function cell(i)
    if cells[i] then return cells[i] end
    local b = secure("PocketNeatsBuff" .. i, f)
    b:SetSize(S.CELL, S.HIGH)
    b:SetFrameLevel(f:GetFrameLevel() + 3)
    b.ring = b:CreateTexture(nil, "BORDER")
    b.ring:SetSize(S.ICON + 2, S.ICON + 2)
    b.ring:SetPoint("CENTER")
    b.icon = PN.Icon(b, S.ICON)
    b.icon:SetPoint("CENTER")
    b.cool = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cool:SetAllPoints(b.icon)
    b.cool:SetDrawEdge(false)
    -- the texts stand over the cooldown's shade
    b.top = CreateFrame("Frame", nil, b)
    b.top:SetAllPoints()
    b.top:SetFrameLevel(b.cool:GetFrameLevel() + 2)
    b.count = PN.HudText(b.top, 14, "RIGHT", nil, true)
    b.count:SetPoint("BOTTOMRIGHT", -3, 2)
    b.time = PN.HudText(b.top, 12, "CENTER", nil, true)
    b.time:SetPoint("TOP", 0, -2)
    b.lit = b:CreateTexture(nil, "HIGHLIGHT")
    b.lit:SetAllPoints(b.icon)
    b.lit:SetColorTexture(1, .85, .5, .25)
    cells[i] = b
    return b
end
local function build()
    f = CreateFrame("Frame", "PocketNeatsStrip", UIParent)
    S.f = f
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    nextOne = secure("PocketNeatsNext", UIParent)   -- for a key: the next missing buff, never a potion
    nextOne:SetSize(1, 1)
    nextOne:Hide()
    S.next = nextOne
end

-- Pictures and texts of one icon: allowed in a fight too
local RING = { need = PN.GOLD, soon = { .95, .55, .2 }, none = { 0, 0, 0 } }
local function paint(b, e)
    if not e then return end
    local c = RING[BUFF[e.kind] and e.use and not e.spare and (e.soon and "soon" or "need") or "none"]
    b.ring:SetColorTexture(c[1], c[2], c[3])
    b.icon:SetTexture(e.icon or ask(C_Item.GetItemIconByID, e.id) or 134400)
    b.icon:SetAlpha((e.on and not e.soon or e.busy or e.n == 0) and .4 or 1)
    b.count:SetText(e.n > 1 and e.n or "")
    b.time:SetText(e.busy and "..." or e.on and e.left and S.Left(e.left) or "")
    local start, sec = ask(C_Item.GetItemCooldown or C_Container.GetItemCooldown, e.id)
    start, sec = PN.Num(start), PN.Num(sec)
    if start and sec and sec > 2 and not BUFF[e.kind] then b.cool:SetCooldown(start, sec) else b.cool:Clear() end
end

function S.Draw()
    if not PN.db then return end
    local fight = InCombatLockdown()
    if fight then
        if not (f and f:IsShown()) then return end
        -- the icons stay where they were: only what they say goes on
        local on = auras()   -- a fight may leave buffs out without a word: only one that is found counts
        for i = 1, S.shown or 0 do
            local e = cells[i].e
            if e then
                e.n = count(e.id)
                if BUFF[e.kind] then
                    local st = look({ key = e.key, kind = e.kind, id = e.id, { id = e.id } }, on, true)
                    e.on, e.busy = st.on or false, false
                    e.left = st.on and st.till and math.max(0, st.till - GetTime()) or nil
                    e.soon = e.on and e.left ~= nil and e.left < S.SOON
                end
                paint(cells[i], e)
            end
        end
        return
    end
    local on = PN.db.strip or S.moving
    local list = on and S.List() or {}
    if #list == 0 and S.moving then list[1] = { key = "sample", kind = "elixir", id = 2454, n = 5, use = true, icon = "Interface\\Icons\\INV_Potion_60" } end
    if not f then
        if #list == 0 then return end
        build()
    end
    local k = PN.db.stripSize / 100
    local per = S.Per(#list)
    f:SetShown(#list > 0)
    f:EnableMouse(S.moving and true or false)
    local ready
    for i = 1, math.max(#list, #cells) do
        local e = list[i]
        local b = e and cell(i) or cells[i]
        aim(b, e)
        b:SetShown(e ~= nil)
        b:EnableMouse(not S.moving)
        if e then
            local row = math.floor((i - 1) / per)
            b:ClearAllPoints()
            b:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -((i - 1) % per) * S.CELL, row * S.HIGH)
            paint(b, e)
            if not ready and BUFF[e.kind] and e.use and not e.spare then ready = e end
        end
    end
    aim(nextOne, ready)
    S.shown, S.list = #list, list
    if #list == 0 then return end
    local x, y = S.Corner()
    f:SetScale(k)
    f:SetSize(math.min(#list, per) * S.CELL, (math.floor((#list - 1) / per) + 1) * S.HIGH)
    f:ClearAllPoints()
    f:SetPoint("BOTTOMRIGHT", UIParent, "TOPLEFT", x / k, -y / k)
end

-- Many things change at once: drawn once, a moment later
local waits
function S.Soon()
    if waits then return end
    waits = true
    C_Timer.After(.2, function() waits = nil PN.Safe(S.Draw) end)
end
for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_LEVEL_UP",
    "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do PN.On(e, S.Soon) end
PN.On("UNIT_AURA", function(unit) if not PN.Secret(unit) and unit == "player" then S.Soon() end end)
PN.On("UNIT_INVENTORY_CHANGED", function(unit) if not PN.Secret(unit) and unit == "player" then S.Soon() end end)
PN.On("GET_ITEM_INFO_RECEIVED", function(id)
    id = PN.Num(id)
    if id and PN.BUFF_ITEMS[id] then S.Soon() end
end)
local ticker
PN.On("PLAYER_ENTERING_WORLD", function()
    S.Soon()
    ticker = ticker or C_Timer.NewTicker(1, function() PN.Safe(S.Draw) end)
end)
