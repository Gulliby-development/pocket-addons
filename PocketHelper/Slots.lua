local _, ns = ...
-- Which places the addon may dress, and how: "wear" by itself, "tell" in the chat only, or "off".
-- Kept per character, since a tank and a mage want different things.

local S = {}
ns.SlotTab = S
local I = "Interface\\Icons\\"
S.list = {
    { key = "armor", name = "Вся броня сразу", icon = I .. "INV_Chest_Chain_05", all = true },
    { key = "head", name = "Голова", icon = I .. "INV_Helmet_03", slots = { 1 }, armor = true },
    { key = "shoulder", name = "Плечи", icon = I .. "INV_Shoulder_02", slots = { 3 }, armor = true },
    { key = "back", name = "Спина", icon = I .. "INV_Misc_Cape_02", slots = { 15 }, armor = true },
    { key = "chest", name = "Грудь", icon = I .. "INV_Chest_Leather_08", slots = { 5 }, armor = true },
    { key = "wrist", name = "Запястья", icon = I .. "INV_Bracer_02", slots = { 9 }, armor = true },
    { key = "hands", name = "Кисти", icon = I .. "INV_Gauntlets_04", slots = { 10 }, armor = true },
    { key = "waist", name = "Пояс", icon = I .. "INV_Belt_03", slots = { 6 }, armor = true },
    { key = "legs", name = "Ноги", icon = I .. "INV_Pants_03", slots = { 7 }, armor = true },
    { key = "feet", name = "Ступни", icon = I .. "INV_Boots_05", slots = { 8 }, armor = true },
    { key = "neck", name = "Шея", icon = I .. "INV_Jewelry_Necklace_01", slots = { 2 } },
    { key = "ring", name = "Кольца", icon = I .. "INV_Jewelry_Ring_03", slots = { 11, 12 } },
    { key = "trinket", name = "Аксессуары", icon = I .. "INV_Jewelry_Talisman_07", slots = { 13, 14 },
        tip = "Сам кладёт аксессуар только в пустую ячейку: какой из двух лучше, по цифрам не понять." },
    { key = "main", name = "Оружие", icon = I .. "INV_Sword_04", slots = { 16 }, tip = "Правая рука и двуручное." },
    { key = "off", name = "Левая рука", icon = I .. "INV_Shield_06", slots = { 17 },
        tip = "Щит, второе оружие, предмет в левой руке. Если выключить, двуручное не снимет то, что в ней." },
    { key = "ranged", name = "Дальний бой", icon = I .. "INV_Weapon_Bow_07", slots = { 18 }, tip = "Луки, ружья, жезлы и метательное." },
    { key = "relic", name = "Реликвии", icon = I .. "INV_Relics_TotemofRage", tip = "Манускрипты, тотемы и идолы." },
}
S.by, S.at = {}, {}
for _, r in ipairs(S.list) do
    S.by[r.key] = r
    for _, slot in ipairs(r.slots or {}) do S.at[slot] = r end
end
local MODES = { "wear", "tell", "off" }
local WORD = { wear = "|cff60d060надевать|r", tell = "|cffffd100сообщать|r", off = "не трогать" }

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
S.title, S.empty = "Вещи", ""
function S.List()
    local out = {}
    local worn = ns.Worn() or {}
    for _, r in ipairs(S.list) do
        -- One place in the game: a class has either a relic or a ranged weapon.
        if not (r.key == "relic" and not relicFits()) and not (r.key == "ranged" and relicFits()) then
            local mode, loose
            if r.all then mode, loose = same(S.Mode), same(S.Boe) else mode, loose = S.Mode(r.key), S.Boe(r.key) end
            local v = { name = r.key, row = r, title = r.name, icon = r.icon, right = mode and WORD[mode] or "по-разному", dim = mode == "off" }
            if mode ~= "off" then v.text = loose == nil and "" or loose and "и непривязанные" or "только персональные" end
            local names = {}
            for _, slot in ipairs(r.key == "relic" and { 18 } or r.slots or {}) do if worn[slot] then names[#names + 1] = worn[slot].name end end
            v.detail = (r.tip and r.tip .. " " or "") .. (#names > 0 and "Сейчас надето: " .. table.concat(names, ", ") .. "." or "")
            out[#out + 1] = v
        end
    end
    return out
end
function S.Status()
    if not ns.db.equip then return "«Надевать улучшения» выключено на вкладке «Авто»" end
    return ns.paused and "Пауза: сам ничего не надеваю" or ""
end
function S.Hints(v)
    if not v then return {} end
    return { a = "Режим", x = not v.dim and "Непривязанные" or nil, y = ns.db.equip and "Выключить всё" or "Включить всё" }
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
