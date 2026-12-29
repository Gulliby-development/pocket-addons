local _, ns = ...
local L = ns.L
-- Which places the addon may dress, and how: "wear" by itself, "tell" in the chat only, or "off".
-- Kept per character, since a tank and a mage want different things.

local S = {}
ns.SlotTab = S
local I = "Interface\\Icons\\"
S.list = {
    { key = "armor", name = L.SR_ALL, icon = I .. "INV_Chest_Chain_05", all = true },
    { key = "head", name = L.SL_HEAD, icon = I .. "INV_Helmet_03", slots = { 1 }, armor = true },
    { key = "shoulder", name = L.SL_SHOULDER, icon = I .. "INV_Shoulder_02", slots = { 3 }, armor = true },
    { key = "back", name = L.SL_BACK, icon = I .. "INV_Misc_Cape_02", slots = { 15 }, armor = true },
    { key = "chest", name = L.SL_CHEST, icon = I .. "INV_Chest_Leather_08", slots = { 5 }, armor = true },
    { key = "wrist", name = L.SL_WRIST, icon = I .. "INV_Bracer_02", slots = { 9 }, armor = true },
    { key = "hands", name = L.SL_HANDS, icon = I .. "INV_Gauntlets_04", slots = { 10 }, armor = true },
    { key = "waist", name = L.SL_WAIST, icon = I .. "INV_Belt_03", slots = { 6 }, armor = true },
    { key = "legs", name = L.SL_LEGS, icon = I .. "INV_Pants_03", slots = { 7 }, armor = true },
    { key = "feet", name = L.SL_FEET, icon = I .. "INV_Boots_05", slots = { 8 }, armor = true },
    { key = "neck", name = L.SL_NECK, icon = I .. "INV_Jewelry_Necklace_01", slots = { 2 } },
    { key = "ring", name = L.SR_RINGS, icon = I .. "INV_Jewelry_Ring_03", slots = { 11, 12 } },
    { key = "trinket", name = L.SR_TRINKETS, icon = I .. "INV_Jewelry_Talisman_07", slots = { 13, 14 },
        tip = L.SR_TRINKETS_D },
    { key = "main", name = L.SR_WEAPON, icon = I .. "INV_Sword_04", slots = { 16 }, tip = L.SR_WEAPON_D },
    { key = "off", name = L.SL_OFF, icon = I .. "INV_Shield_06", slots = { 17 },
        tip = L.SR_OFF_D },
    { key = "ranged", name = L.SL_RANGED, icon = I .. "INV_Weapon_Bow_07", slots = { 18 }, tip = L.SR_RANGED_D },
    { key = "relic", name = L.SR_RELICS, icon = I .. "INV_Relics_TotemofRage", tip = L.SR_RELICS_D },
}
S.by, S.at = {}, {}
for _, r in ipairs(S.list) do
    S.by[r.key] = r
    for _, slot in ipairs(r.slots or {}) do S.at[slot] = r end
end
local MODES = { "wear", "tell", "off" }
local WORD = { wear = "|cff60d060" .. L.MODE_WEAR .. "|r", tell = "|cffffd100" .. L.MODE_TELL .. "|r", off = L.MODE_OFF }

function S.Mode(key)
    local v = ns.cdb.slots[key]
    return WORD[v] and v or "wear"
end
-- Loose gear: this place's own answer, else the general switch.
function S.Boe(key)
    local v = ns.cdb.loose[key]
    if type(v) == "boolean" then return v end
    return ns.db.boe
end
local function rowOf(slot, info) return info.loc == "INVTYPE_RELIC" and S.by.relic or S.at[slot] end
-- What may happen to an upgrade: a mode, and whether loose gear may be bound.
-- worn: what a two-hander would push out of the left hand counts too.
function ns.MayDress(slot, info, worn)
    local row = rowOf(slot, info)
    if not row then return "wear", ns.db.boe end
    local mode = S.Mode(row.key)
    if info.loc == "INVTYPE_2HWEAPON" and worn and worn[17] and mode ~= "off" then
        local other = S.Mode("off")
        if other ~= "wear" then mode = other end
    end
    return mode, S.Boe(row.key)
end

---- The tab ---------------------------------------------------------------------------------------
-- The one answer of all armour rows, nil when they differ.
local function same(get)
    local v
    for _, r in ipairs(S.list) do
        if r.armor then
            local x = get(r.key)
            if v == nil then v = x elseif v ~= x then return nil end
        end
    end
    return v
end
local function each(row, fn)
    if not row.all then return fn(row.key) end
    for _, r in ipairs(S.list) do if r.armor then fn(r.key) end end
end
local function relicFits()
    local c = ns.Classes[ns.Class()]
    return c and c.relic and true or false
end
S.title, S.empty = L.GEAR, ""
function S.List()
    local out = {}
    local worn = ns.Worn() or {}
    for _, r in ipairs(S.list) do
        -- One place in the game: a class has either a relic or a ranged weapon.
        if not (r.key == "relic" and not relicFits()) and not (r.key == "ranged" and relicFits()) then
            local mode, loose
            if r.all then mode, loose = same(S.Mode), same(S.Boe) else mode, loose = S.Mode(r.key), S.Boe(r.key) end
            local v = { name = r.key, row = r, title = r.name, icon = r.icon, right = mode and WORD[mode] or L.MIXED, dim = mode == "off" }
            if mode ~= "off" then v.text = loose == nil and "" or loose and L.AND_LOOSE or L.SOUL_ONLY end
            local names = {}
            for _, slot in ipairs(r.key == "relic" and { 18 } or r.slots or {}) do if worn[slot] then names[#names + 1] = worn[slot].name end end
            v.detail = (r.tip and r.tip .. " " or "") .. (#names > 0 and L.WORN_NOW:format(table.concat(names, ", ")) or "")
            out[#out + 1] = v
        end
    end
    return out
end
function S.Status()
    if not ns.db.equip then return L.GEAR_OFF end
    return ns.paused and L.GEAR_PAUSED or ""
end
function S.Hints(v)
    if not v then return {} end
    return { a = L.MODE, x = not v.dim and L.LOOSE or nil, y = ns.db.equip and L.ALL_OFF or L.ALL_ON }
end
function S.A(v)
    if not v then return end
    local now, nextMode = v.row.all and same(S.Mode) or not v.row.all and S.Mode(v.row.key), "wear"
    for i, m in ipairs(MODES) do if m == now then nextMode = MODES[i % #MODES + 1] end end
    each(v.row, function(key) ns.cdb.slots[key] = nextMode end)
    ns.ForgetTold()
    ns.CheckGear()
    ns.Refresh()
end
function S.X(v)
    if not v or v.dim then return end
    local now
    if v.row.all then now = same(S.Boe) else now = S.Boe(v.row.key) end
    each(v.row, function(key) ns.cdb.loose[key] = not now end)
    ns.ForgetTold()
    ns.CheckGear()
    ns.Refresh()
end
function S.Y()
    ns.db.equip = not ns.db.equip
    ns.CheckGear()
    ns.Refresh()
end
