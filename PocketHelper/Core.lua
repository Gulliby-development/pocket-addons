local addonName, ns = ...
local L = ns.L
-- Shared rules: what an item gives this character, and what should happen to it.

local floor, max, min = math.floor, math.max, math.min

function ns.Print(text) print("|cffe0b050Pocket Helper:|r " .. text) end
local function secret(v) return issecretvalue and issecretvalue(v) or false end
ns.Secret = secret

function ns.Money(c)
    c = max(0, floor((tonumber(c) or 0) + .5))
    local g, s, k = floor(c / 10000), floor(c / 100) % 100, c % 100
    local out = {}
    if g > 0 then out[#out + 1] = "|cffffd700" .. g .. L.GOLD .. "|r" end
    if s > 0 then out[#out + 1] = "|cffc7c7cf" .. s .. L.SILVER .. "|r" end
    if (k > 0 and g == 0) or #out == 0 then out[#out + 1] = "|cffeda55f" .. k .. L.COPPER .. "|r" end
    return table.concat(out, " ")
end

---- Saved settings ---------------------------------------------------------------------------
ns.Defaults = { equip = true, boe = false, sell = true, hidePole = true }
function ns.Load()
    if type(PocketHelperDB) ~= "table" then PocketHelperDB = {} end
    if type(PocketHelperCharDB) ~= "table" then PocketHelperCharDB = {} end
    local db, cdb = PocketHelperDB, PocketHelperCharDB
    for k, v in pairs(ns.Defaults) do if type(db[k]) ~= type(v) then db[k] = v end end
    if type(db.keep) ~= "table" then db.keep = {} end
    if type(db.offer) ~= "table" then db.offer = {} end -- held back by a rule, but the player puts it up
    -- What the auction asked last (row key -> price, time), and green gear it pays well for (id -> time).
    if type(db.seen) ~= "table" then db.seen = {} end
    for k, e in pairs(db.seen) do
        if type(e) ~= "table" or type(e.price) ~= "number" or type(e.at) ~= "number" or time() - e.at > 14 * 86400 or e.at > time() + 60 then db.seen[k] = nil end
    end
    if type(db.worth) ~= "table" then db.worth = {} end
    for k, t in pairs(db.worth) do if type(t) ~= "number" or time() - t > 3 * 86400 or t > time() + 60 then db.worth[k] = nil end end
    if type(cdb.spec) ~= "string" or (cdb.spec ~= "AUTO" and not ns.Specs[cdb.spec]) then cdb.spec = "AUTO" end
    if type(cdb.declined) ~= "table" then cdb.declined = {} end
    if type(cdb.toVendor) ~= "table" then cdb.toVendor = {} end
    if type(cdb.bought) ~= "table" then cdb.bought = {} end -- upgrades bought here are worn without asking
    for id, t in pairs(cdb.toVendor) do
        if type(t) ~= "number" or time() - t > 3 * 86400 or t > time() + 60 then cdb.toVendor[id] = nil end
    end
    if type(db.places) ~= "table" then db.places = {} end -- where the player put our buttons
    if type(db.auto) ~= "table" then db.auto = {} end
    if type(cdb.auto) ~= "table" then cdb.auto = {} end
    if type(cdb.supplies) ~= "table" then cdb.supplies = {} end -- consumables bought to be used
    if type(cdb.slots) ~= "table" then cdb.slots = {} end
    if type(cdb.loose) ~= "table" then cdb.loose = {} end
    if type(cdb.ranks) ~= "table" then cdb.ranks = {} end -- spell name -> the best rank seen
    cdb.padKeys = ns.PadKeys.Mend(cdb.padKeys) -- what the buttons held before ours
    if type(db.phrases) ~= "table" then db.phrases = {} end
    for i = #db.phrases, 1, -1 do if type(db.phrases[i]) ~= "string" then table.remove(db.phrases, i) end end
    -- The cleaner's own: what to clean, what the player kept; per character the level and the last run.
    if type(db.clean) ~= "table" then db.clean = {} end
    for _, k in ipairs({ "keep", "keepQuests" }) do if type(db.clean[k]) ~= "table" then db.clean[k] = {} end end
    if type(cdb.clean) ~= "table" then cdb.clean = {} end
    local level, last = cdb.clean.level, cdb.clean.last
    if type(level) ~= "number" or level < 1 or level > 99 then cdb.clean.level = nil end
    if type(last) ~= "table" or type(last.quests) ~= "table" or type(last.items) ~= "table" then
        cdb.clean.last = nil
    else
        if type(last.where) ~= "table" then last.where = nil end
        if type(last.time) ~= "number" then last.time = nil end
    end
    if type(db.sayTo) ~= "table" then db.sayTo = {} end
    if type(db.angle) ~= "number" then db.angle = 200 end
    ns.db, ns.cdb = db, cdb
end

---- Auction data -----------------------------------------------------------------------------
local LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
-- Item id -> duration (1: 2 h, 2: 8 h, 3: 24 h), reference price in copper, is a material.
function ns.Market(id)
    if not ns.market then
        ns.market = {}
        for key, raw in pairs(ns.Raw) do
            local mat, dur, at = key:sub(1, 1) == "M", tonumber(key:sub(2)), 0
            for step, letter in raw:gmatch("(%d*)(%a)") do
                at = at + (tonumber(step) or 1)
                ns.market[at] = { dur = dur, mat = mat, ref = max(1, floor(1.3 ^ (LETTERS:find(letter, 1, true) - 1) + .5)) }
            end
        end
        ns.Raw = nil
    end
    return ns.market[id]
end

---- Items --------------------------------------------------------------------------------------
-- Where a kind of gear goes; what is not here (shirts, tabards, bags) is no gear to us.
ns.Slots = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 },
    INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 },
    INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 },
    INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 }, INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 },
    INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 },
    INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}
ns.SlotName = { L.SL_HEAD, L.SL_NECK, L.SL_SHOULDER, false, L.SL_CHEST, L.SL_WAIST, L.SL_LEGS, L.SL_FEET, L.SL_WRIST, L.SL_HANDS,
    L.SL_FINGER, L.SL_FINGER, L.SL_TRINKET, L.SL_TRINKET, L.SL_BACK, L.SL_MAIN, L.SL_OFF, L.SL_RANGED }

-- The words of a stat's key, tried in this order.
local WORDS = {
    { "FERAL", "fap" }, { "RESISTANCE0", "armor" }, { "EXTRA_ARMOR", "armor" }, { "PENETRATION", "arp" },
    { "RESIST", false }, { "MANA_REGEN", "mp5" }, { "POWER_REGEN0", "mp5" }, { "HEALTH", false },
    { "DAMAGE_PER_SECOND", "dps" }, { "DEFENSE", "def" }, { "HEAL", "heal" }, { "SPELL_POWER", "sp" },
    { "SPELL_DAMAGE", "sd" }, { "BONUS_DAMAGE", "sd" }, { "HASTE", "haste" }, { "EXPERTISE", "exp" },
    { "CRIT", "crit" }, { "HIT", "hit" }, { "DODGE", "dodge" }, { "PARRY", "parry" }, { "BLOCK", "block" },
    { "RANGED_ATTACK_POWER", "rap" }, { "ATTACK_POWER", "ap" }, { "STRENGTH", "str" }, { "AGILITY", "agi" },
    { "STAMINA", "sta" }, { "INTELLECT", "int" }, { "SPIRIT", "spi" },
}
local SCHOOL = { HOLY = 2, FIRE = 3, NATURE = 4, FROST = 5, SHADOW = 6, ARCANE = 7 }
function ns.StatOf(key)
    local u = tostring(key):upper()
    for word, n in pairs(SCHOOL) do
        if u:find(word, 1, true) and (u:find("DAMAGE", 1, true) or u:find("POWER", 1, true)) then return "school" .. n end
    end
    -- hit and crit of the other kind only ("ranged hit" for a mage) still count: such gear is rare
    for _, w in ipairs(WORDS) do if u:find(w[1], 1, true) then return w[2] or nil end end
end

local cache = {}
ns.waiting = {}
-- All we need to know about an item link; nil while the client has not loaded it.
function ns.Info(link)
    if not link or secret(link) then return nil end
    if cache[link] then return cache[link] end
    local id = C_Item.GetItemInfoInstant(link)
    if not id then return nil end
    local name, _, quality, ilvl, lvl, _, _, _, loc, icon, sell, class, sub, bind = C_Item.GetItemInfo(link)
    if not name then
        if not ns.waiting[id] then
            ns.waiting[id] = true
            C_Item.RequestLoadItemDataByID(id)
        end
        return nil
    end
    local it = { id = id, link = link, name = name, quality = quality or 1, level = lvl or 0, ilvl = ilvl or 0,
        loc = loc, slots = ns.Slots[loc or ""], icon = icon, sell = sell or 0, class = class, sub = sub, bind = bind or 0,
        enchanted = (tonumber(link:match("item:%d+:(%d+)")) or 0) > 0 }
    if it.slots then
        local ok, raw = pcall(C_Item.GetItemStats, link)
        it.stats = {}
        for k, v in pairs(ok and type(raw) == "table" and raw or {}) do
            local s = ns.StatOf(k)
            if s and type(v) == "number" then it.stats[s] = (it.stats[s] or 0) + v end
        end
    end
    cache[link] = it
    return it
end

local STATNAMES = { { "armor", L.ST_armor }, { "str", L.ST_str }, { "agi", L.ST_agi }, { "sta", L.ST_sta }, { "int", L.ST_int },
    { "spi", L.ST_spi }, { "ap", L.ST_ap }, { "rap", L.ST_rap }, { "fap", L.ST_fap },
    { "sp", L.ST_sp }, { "sd", L.ST_sd }, { "heal", L.ST_heal }, { "school2", L.ST_holy },
    { "school3", L.ST_fire }, { "school4", L.ST_nature }, { "school5", L.ST_frost }, { "school6", L.ST_shadow },
    { "school7", L.ST_arcane }, { "hit", L.ST_hit }, { "crit", L.ST_crit }, { "haste", L.ST_haste }, { "exp", L.ST_exp },
    { "arp", L.ST_arp }, { "mp5", L.ST_mp5 }, { "def", L.ST_def }, { "dodge", L.ST_dodge }, { "parry", L.ST_parry }, { "block", L.ST_block } }
function ns.StatText(it)
    local out = {}
    if it.stats.dps then out[1] = L.DPS_N:format(it.stats.dps) end
    for _, s in ipairs(STATNAMES) do
        local n = it.stats[s[1]]
        if n then out[#out + 1] = floor(n + .5) .. " " .. s[2] end
    end
    return table.concat(out, ", ")
end

-- What a piece is, in words: a slot alone does not tell a two-hander from a one-hander.
local TWO = { [1] = L.W_AXE2, [5] = L.W_MACE2, [6] = L.W_POLEARM, [8] = L.W_SWORD2, [10] = L.W_STAFF }
local ONE = { [0] = L.W_AXE, [4] = L.W_MACE, [7] = L.W_SWORD, [13] = L.W_FIST, [15] = L.W_DAGGER,
    [2] = L.W_BOW, [3] = L.W_GUN, [16] = L.W_THROWN, [18] = L.W_CROSSBOW, [19] = L.W_WAND }
function ns.KindName(it, slot)
    if it.loc == "INVTYPE_SHIELD" then return L.W_SHIELD end
    if it.loc == "INVTYPE_HOLDABLE" then return L.W_HELD end
    if it.loc == "INVTYPE_RELIC" then return L.W_RELIC end
    if it.class ~= 2 then return ns.SlotName[slot] or "" end
    if it.loc == "INVTYPE_2HWEAPON" then return TWO[it.sub] or L.W_TWO end
    return (ONE[it.sub] or L.W_ONE) .. (slot == 17 and L.OFF_TAIL or "")
end

-- Two sets of pieces side by side: { left, right, diff } for each stat either has.
local function amount(items, key)
    local n = 0
    for _, it in ipairs(items) do n = n + (it.stats and it.stats[key] or 0) end
    return n
end
function ns.Compare(old, new)
    local out = {}
    local function line(key, name, form)
        local a, b = amount(old, key), amount(new, key)
        if form == "%d" then a, b = floor(a + .5), floor(b + .5) end
        if a == 0 and b == 0 then return end
        out[#out + 1] = { left = form:format(a) .. " " .. name, right = form:format(b) .. " " .. name, diff = b - a,
            sign = (b > a and "+" or "") .. form:format(b - a), none = a == 0, lost = b == 0 }
    end
    line("dps", L.DPS, "%.1f")
    for _, s in ipairs(STATNAMES) do line(s[1], s[2], "%d") end
    return out
end

---- The character ----------------------------------------------------------------------------
function ns.Class() return (select(2, UnitClass("player"))) end
-- The tab with the most points of the talents that are on now. With two sets of talents the game's GetSpecializationInfo
-- tells of the first set, so the points come from the active set itself, as the game's talent window counts them.
local TAB = { [26] = 1, [256] = 2, [257] = 3, [594] = 1, [267] = 2, [184] = 3, [50] = 1, [163] = 2, [51] = 3, [253] = 1, [38] = 2, [39] = 3,
    [613] = 1, [56] = 2, [78] = 3, [375] = 1, [373] = 2, [374] = 3, [237] = 1, [8] = 2, [6] = 3, [355] = 1, [354] = 2, [593] = 3, [574] = 1, [134] = 2, [573] = 3 } -- skill line -> tab
function ns.ActiveTab()
    local S, T = C_SpecializationInfo, C_Traits
    if not (S and S.GetActiveSpecGroup and S.GetCombatConfigIDForSpecGroup and T and T.GetConfigInfo and T.GetGroupDisplayInfoByTreeID and T.GetGroupCurrencyInfo) then return nil end
    local ok, best = pcall(function()
        local id = S.GetCombatConfigIDForSpecGroup(S.GetActiveSpecGroup())
        local info, tab, most = id and T.GetConfigInfo(id), nil, 0
        for _, tree in ipairs(info and info.treeIDs or {}) do
            local tabs, groups = {}, {}
            for i, shown in ipairs(T.GetGroupDisplayInfoByTreeID(tree) or {}) do
                groups[#groups + 1], tabs[shown.groupID] = shown.groupID, TAB[shown.skillLineID] or i
            end
            for _, g in ipairs(#groups > 0 and T.GetGroupCurrencyInfo(id, groups) or {}) do
                local spent = 0
                for _, c in ipairs(g.currencyInfos or {}) do spent = spent + (c.spent or 0) end
                if spent > most and tabs[g.traitNodeGroupID] then tab, most = tabs[g.traitNodeGroupID], spent end
            end
        end
        return tab
    end)
    return ok and best or nil
end
-- The number of the active set, for the calls that take it.
function ns.ActiveGroup()
    local S = C_SpecializationInfo
    local ok, n = pcall(function() return S.GetActiveSpecGroup() end)
    return ok and type(n) == "number" and n or nil
end
function ns.DetectSpec()
    local class = ns.Classes[ns.Class()]
    if not class then return nil end
    local tab = ns.ActiveTab()
    if tab then return class.tabs[tab] end
    local C = C_SpecializationInfo
    if C and C.GetSpecialization and C.GetSpecializationInfo then
        local chosen = true
        if C.IsSpecSelectionEnabled then
            local ok, on = pcall(C.IsSpecSelectionEnabled, (select(3, UnitClass("player"))))
            chosen = not (ok and on == false)
        end
        local ok, i = pcall(C.GetSpecialization)
        if chosen and ok and type(i) == "number" then
            local fine, id = pcall(C.GetSpecializationInfo, i)
            local key = fine and type(id) == "number" and ns.SpecById[id]
            if key and key:find(ns.Class(), 1, true) == 1 then return key end
        end
        local best, most = nil, 0
        for t = 1, 3 do
            local fine, _, _, _, _, _, _, points = pcall(C.GetSpecializationInfo, t, false, false, nil, nil, ns.ActiveGroup())
            if fine and type(points) == "number" and points > most then best, most = t, points end
        end
        if best then return class.tabs[best] end
    end
    return class.first
end
function ns.Spec()
    local key = ns.cdb.spec
    if key == "AUTO" or key:find(ns.Class() or "?", 1, true) ~= 1 then key = ns.DetectSpec() end
    return ns.Specs[key or ""], key
end

local function has(list, v) for _, x in ipairs(list) do if x == v then return true end end return false end
local function dualWield() return C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(674) or false end

-- Can this character wear it, now or within `ahead` levels?
function ns.CanWear(it, ahead)
    local class = ns.Classes[ns.Class()]
    if not (class and it and it.slots) then return false end
    local level = UnitLevel("player")
    if it.level > level + (ahead or 0) then return false end
    if it.class == 2 then
        if not has(class.w, it.sub) then return false end
    elseif it.class == 4 then
        if it.sub >= 1 and it.sub <= 4 then
            local top = class.armor[level + (ahead or 0) >= 40 and 40 or 1] or class.armor[1]
            if it.sub > top then return false end
        elseif it.sub == 6 then
            if not class.shield then return false end
        elseif it.sub >= 7 and it.sub ~= class.relic then
            return false
        end
    else
        return false
    end
    if it.level <= level and C_PlayerInfo and C_PlayerInfo.CanUseItem then
        local ok, can = pcall(C_PlayerInfo.CanUseItem, it.id)
        if ok and can == false then return false end
    end
    return true
end

local PLAIN = { "str", "agi", "int", "spi", "mp5", "crit", "haste", "exp", "arp", "def", "dodge", "parry", "block", "fap" }
-- Rating that gives the hit a raid boss asks for: 8% attacks, 17% spells, 10 rating a percent.
function ns.HitCap(spec) return spec.kind == "phys" and 80 or 170 end
-- What an item is worth to the spec. role: mh, 2h, oh, rd for its damage. room: hit still useful.
function ns.Value(spec, it, role, room)
    if not (it and it.stats) then return 0 end
    if not spec.kind then return 0 end
    local s, v = it.stats, 0
    for _, k in ipairs(PLAIN) do v = v + (s[k] or 0) * (spec[k] or 0) end
    v = v + min(s.hit or 0, max(0, room or 999)) * (spec.hit or 0)
    v = v + (s.ap or 0) * ((spec.ap or 0) + (spec.rap or 0)) + (s.rap or 0) * (spec.rap or 0)
    if spec.kind == "heal" then
        v = v + max(s.heal or 0, s.sp or 0) * spec.heal
    else
        v = v + (max(s.sp or 0, s.sd or 0) + (spec.school and s["school" .. spec.school] or 0)) * (spec.sp or 0)
    end
    local dps = s.dps or 0
    if role == "2h" then v = v + dps * (spec.mh or 0) * (spec.dw or 1)
    elseif role then v = v + dps * (spec[role] or 0) end
    -- Stamina and armour only settle what is equal, but for a tank.
    local unit = max(spec.str or 0, spec.agi or 0, spec.sp or 0, spec.heal or 0)
    v = v + (s.sta or 0) * (spec.sta or .05 * unit) + (s.armor or 0) * (spec.armor or .001 * unit)
    if dps > 0 and not spec[role == "2h" and "mh" or role or ""] then v = v + dps * .02 * unit end
    return v
end

-- What is worn: slot -> info. nil when the client has not loaded a piece yet.
function ns.Worn()
    local w = {}
    for slot = 1, 18 do
        local link = slot ~= 4 and GetInventoryItemLink("player", slot)
        if link then
            w[slot] = ns.Info(link)
            if not w[slot] then return nil end
        end
    end
    return w
end

local function roleOf(slot, it)
    if slot == 16 then return it.loc == "INVTYPE_2HWEAPON" and "2h" or "mh" end
    return slot == 17 and "oh" or slot == 18 and "rd" or nil
end
function ns.ValueIn(slot, it) return it and ns.Value(ns.Spec() or {}, it, roleOf(slot, it)) or 0 end
local function hitOf(it) return it and it.stats and it.stats.hit or 0 end

-- How much better the character is with `it`: gain, slot, the worth of what it replaces, that
-- piece, and the piece from the bags that goes into the other hand with it.
-- worn: from ns.Worn(). spare: other gear at hand, for the second half of a pair of weapons.
function ns.Gain(it, worn, spare)
    local spec = ns.Spec()
    if not (spec and it.slots and worn) then return 0 end
    local total = 0
    for _, w in pairs(worn) do total = total + hitOf(w) end
    local function val(x, slot, without)
        return ns.Value(spec, x, roleOf(slot, x), ns.HitCap(spec) - (total - without))
    end
    local function wornVal(slot) return worn[slot] and val(worn[slot], slot, hitOf(worn[slot])) or 0 end

    local first = it.slots[1]
    if first == 13 then
        for _, slot in ipairs(it.slots) do
            if not worn[slot] then return max(.1, val(it, slot, 0)), slot, 0 end
        end
        return 0 -- what a trinket does is mostly not in its numbers
    end
    if first ~= 16 and first ~= 17 then
        local best, at, old
        for _, slot in ipairs(it.slots) do
            local was = wornVal(slot)
            local gain = val(it, slot, hitOf(worn[slot])) - was
            if not best or gain > best then best, at, old = gain, slot, was end
        end
        return best, at, old, worn[at]
    end

    -- Weapons: both hands together.
    local mainW, offW = worn[16], worn[17]
    if mainW and mainW.class == 2 and mainW.sub == 20 then return 0 end -- fishing
    local two = mainW and mainW.loc == "INVTYPE_2HWEAPON"
    local now, both = wornVal(16) + wornVal(17), hitOf(mainW) + hitOf(offW)
    if it.loc == "INVTYPE_2HWEAPON" then
        if spec.shield then return 0 end
        return val(it, 16, both) - now, 16, now, mainW
    end
    local function forMain(x)
        if x.loc ~= "INVTYPE_WEAPON" and x.loc ~= "INVTYPE_WEAPONMAINHAND" then return false end
        return not (ns.Class() == "ROGUE" and mainW and mainW.sub == 15 and x.sub ~= 15)
    end
    local function forOff(x)
        if x.loc == "INVTYPE_SHIELD" then return true end
        if spec.shield then return false end
        if x.loc == "INVTYPE_HOLDABLE" then return true end
        return (x.loc == "INVTYPE_WEAPON" or x.loc == "INVTYPE_WEAPONOFFHAND") and dualWield()
    end
    -- The best partner at hand when a two-hander has to go.
    local function partner(fits, slot)
        local best, item = 0, nil
        for _, x in ipairs(spare or {}) do
            if x ~= it and x.slots and fits(x) and ns.CanWear(x) then
                local v = val(x, slot, both)
                if v > best then best, item = v, x end
            end
        end
        return best, item
    end
    local best, at, with = 0, nil, nil
    if forMain(it) then
        local other, mate = 0, nil
        if two then other, mate = partner(forOff, 17) end
        local gain = two and val(it, 16, both) + other - now or val(it, 16, hitOf(mainW)) - wornVal(16)
        if gain > best then best, at, with = gain, 16, mate end
    end
    if forOff(it) then
        local gain, mate
        if two then
            local other
            other, mate = partner(forMain, 16)
            gain = other > 0 and val(it, 17, both) + other - now or 0
        else
            gain = val(it, 17, hitOf(offW)) - wornVal(17)
        end
        if gain > best then best, at, with = gain, 17, mate end
    end
    if not at then return 0 end
    return best, at, two and now or wornVal(at), worn[two and 16 or at], with
end

-- A gain worth the change: 2% of the old piece, 8% when that one is enchanted.
function ns.Better(gain, old, oldItem)
    return gain > .01 and gain > (old or 0) * (oldItem and oldItem.enchanted and .08 or .02)
end
function ns.GearScore(worn)
    local spec, sum = ns.Spec(), 0
    for slot, it in pairs(worn or {}) do sum = sum + ns.Value(spec, it, roleOf(slot, it)) end
    return max(sum, 1)
end

---- Bags -------------------------------------------------------------------------------------
ns.Tools = { [2901] = 1, [7005] = 1, [5956] = 1, [6219] = 1, [10498] = 1, [9149] = 1, [4471] = 1, [6218] = 1,
    [6339] = 1, [11130] = 1, [11145] = 1, [16207] = 1, [6256] = 1, [6365] = 1, [6366] = 1, [6367] = 1,
    [12225] = 1, [19022] = 1, [19970] = 1, [6948] = 1 }

function ns.SlotItem(bag, slot)
    local i = C_Container.GetContainerItemInfo(bag, slot)
    if type(i) ~= "table" or not i.itemID then return nil end
    return i
end

-- Everything in the bags: { bag, slot, id, count, bound, locked, link, info }.
function ns.Bags()
    local out = {}
    for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local i = ns.SlotItem(bag, slot)
            if i then
                local q = C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(bag, slot)
                out[#out + 1] = { bag = bag, slot = slot, id = i.itemID, count = i.stackCount or 1, bound = i.isBound and true or false,
                    locked = i.isLocked, noValue = i.hasNoValue, link = i.hyperlink, info = ns.Info(i.hyperlink),
                    quest = type(q) == "table" and (q.isQuestItem or q.questID) and true or false }
            end
        end
    end
    return out
end

-- The texts of every open objective, to keep what a quest still asks for.
function ns.QuestTexts()
    local out, Q = {}, C_QuestLog
    if not (Q and Q.GetNumQuestLogEntries and Q.GetInfo and Q.GetQuestObjectives) then return out end
    for i = 1, Q.GetNumQuestLogEntries() or 0 do
        local info = Q.GetInfo(i)
        if info and not info.isHeader and info.questID then
            for _, o in ipairs(Q.GetQuestObjectives(info.questID) or {}) do
                if type(o.text) == "string" and not secret(o.text) then out[#out + 1] = o.text end
            end
        end
    end
    return out
end

local function inSets()
    local out, S = {}, C_EquipmentSet
    if S and S.GetEquipmentSetIDs and S.GetItemIDs then
        local ok, ids = pcall(S.GetEquipmentSetIDs)
        for _, set in ipairs(ok and ids or {}) do
            for _, id in pairs(S.GetItemIDs(set) or {}) do out[id] = true end
        end
    end
    return out
end

-- One look at the bags and what should happen to each item.
-- it.what: "equip" (an upgrade now), "keep", "sell", "post" or "wait" (not loaded). it.why: a word.
function ns.Sort()
    local bags, worn, texts, sets = ns.Bags(), ns.Worn(), ns.QuestTexts(), inSets()
    local spare = {}
    for _, it in ipairs(bags) do if it.info and it.info.slots then spare[#spare + 1] = it.info end end
    for _, it in ipairs(bags) do it.what, it.why = ns.Decide(it, worn, spare, texts, sets) end
    return bags, worn
end

local SCROLLS = {}
for _, id in ipairs({ 954, 955, 1180, 1181, 1477, 1478, 1711, 1712, 2289, 2290, 3012, 3013, 4419, 4421, 4422,
    4424, 4425, 4426, 10305, 10306, 10307, 10308, 10309, 10310 }) do SCROLLS[id] = true end
-- The empty Waylaid Crates of every rank.
local function crate(id) return id >= 248682 and id <= 248699 or id >= 248702 and id <= 248713 end
ns.IsCrate = crate
-- Recipe subclass -> skill line.
local LINES = { 165, 197, 202, 164, 185, 171, 129, 333, 356 }
local function hasProfession(line)
    if not (GetProfessions and GetProfessionInfo) then return true end
    for i = 1, 6 do
        local index = select(i, GetProfessions())
        if index and select(7, GetProfessionInfo(index)) == line then return true end
    end
    return false
end
-- Unbound, unknown to the data: may it go up for auction by itself? A word when the player should say so.
local function heldBack(it)
    local info = it.info
    if crate(it.id) then return nil end
    if info.class == 0 then return not (SCROLLS[it.id] or info.sub == 4) and "use" or nil end
    if info.class == 5 or info.class == 6 then return "use" end
    if info.class == 1 or info.class == 11 then return "bag" end
    if info.class == 9 then return (info.sub == 0 or hasProfession(LINES[info.sub])) and "recipe" or nil end
    if not info.slots and info.class ~= 7 and C_Item.GetItemSpell and C_Item.GetItemSpell(info.link) then return "use" end
end

function ns.Decide(it, worn, spare, texts, sets)
    local info = it.info
    if not info then return "wait" end
    if it.quest or info.class == 12 or info.bind == 4 then return "keep", "quest" end
    if ns.Tools[it.id] or info.class == 13 then return "keep", "tool" end
    if ns.db.keep[it.id] then return "keep", "mine" end
    if ns.db.offer[it.id] and not it.bound then return "post" end
    if (info.class == 1 or info.class == 11) and not crate(it.id) then return "keep", "bag" end
    if ns.cdb.supplies[it.id] then return "keep", "supply" end
    if ns.cdb.declined[it.id] or sets[it.id] then return "keep", "taken off" end
    if info.slots then
        if info.class == 2 and (info.sub == 20 or info.sub == 14) then return "keep", "tool" end
        if not worn then return "wait" end
        -- With a fishing pole in hand no weapon can be compared.
        local held = worn[16]
        if held and held.class == 2 and held.sub == 20 and info.slots[1] >= 16 and info.slots[1] <= 17 then return "keep", "fishing" end
        if ns.CanWear(info, 5) then
            local gain, slot, old, oldItem = ns.Gain(info, worn, spare)
            if ns.Better(gain, old, oldItem) then
                it.gain, it.to = gain, slot
                if info.level <= UnitLevel("player") and ns.CanWear(info) then return "equip" end
                return "keep", "later"
            end
        end
    end
    for _, text in ipairs(texts) do
        if text:find(info.name, 1, true) then return "keep", "quest" end
    end
    local sells = info.sell > 0 and not it.noValue
    if info.quality == 0 then return sells and "sell" or "keep" end
    local m = ns.Market(it.id)
    if m and not it.bound and info.quality <= 3 then
        if ns.cdb.toVendor[it.id] and sells then
            if info.quality >= 3 then return "keep", "cheap" end -- a blue thing leaves for a vendor only by hand
            return "sell"
        end
        return "post"
    end
    if ns.VendorBetter[it.id] and sells and not it.bound and info.quality <= 2 then return "sell" end
    if not it.bound and not (info.slots and info.quality <= 2) then
        local why = heldBack(it)
        if why then return "keep", why end
        if ns.cdb.toVendor[it.id] and sells then
            if info.quality <= 2 then return "sell" end
            return "keep", "cheap"
        end
        return "post"
    end
    if info.slots and sells and info.quality <= 2 and (info.class == 2 or info.class == 4) then
        if info.loc == "INVTYPE_TRINKET" or info.loc == "INVTYPE_THROWN" then return "keep" end
        -- Something to use (a carrot, a disguise) is worth more than its price.
        if C_Item.GetItemSpell and C_Item.GetItemSpell(info.link) then return "keep" end
        if info.quality == 2 and not it.bound then
            if ns.db.worth[it.id] and not ns.cdb.toVendor[it.id] then return "post" end
            return "sell", "green" -- the auction is asked first when it is open
        end
        return "sell"
    end
    return "keep"
end

---- Events -----------------------------------------------------------------------------------
local frame = CreateFrame("Frame")
local handlers = {}
function ns.On(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        pcall(frame.RegisterEvent, frame, event) -- one unknown name must not stop the rest
    end
    table.insert(handlers[event], fn)
end
frame:SetScript("OnEvent", function(_, event, ...)
    for _, fn in ipairs(handlers[event] or {}) do fn(...) end
end)
-- Runs fn once, `delay` after the last call with this key.
local timers = {}
function ns.Later(key, delay, fn)
    local mark = {}
    timers[key] = mark
    C_Timer.After(delay, function()
        if timers[key] == mark then
            timers[key] = nil
            fn()
        end
    end)
end
ns.On("ADDON_LOADED", function(name)
    if name ~= addonName then return end
    ns.Load()
    if ns.BuildOptions then ns.BuildOptions() end
end)
ns.On("GET_ITEM_INFO_RECEIVED", function(id)
    if not ns.waiting[id] then return end
    ns.waiting[id] = nil
    ns.Later("items", .5, function()
        if ns.CheckGear then ns.CheckGear() end
        if ns.OnItems then ns.OnItems() end
    end)
end)
