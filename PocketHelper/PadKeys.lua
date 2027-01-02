local _, ns = ...
local L = ns.L
-- Puts the spells of the character's spec on the pad's buttons by how much they matter, from a press in the window only.
-- The game's gamepad bars have four layers: no trigger (only the cross: the other four buttons are the game's own),
-- right trigger, left trigger, both. Something of the player's own (macro, item, mount, profession) is never taken off.

local K = {}
ns.PadKeys = K
K.title, K.empty, K.Board, K.fit = L.K_TITLE, "", true, 99

---- The places ---------------------------------------------------------------------------------------
-- A layer's buttons in the game's order: left, up, right, down of the cross, then of the four others (X, Y, B, A).
K.LAYERS = { "N", "R", "L", "B" }
local FIRST = { N = 1, L = 9, R = 17, B = 25 } -- the game keeps them as none, left, right, both
local PER_PAGE, OWN = 32, 4 -- slots of a page, and those of them the game keeps for itself (5 to 8)
local function page()
    local unit = GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit
    local ok, n = pcall(function() return unit:GetCurrentPage() end)
    return ok and type(n) == "number" and n >= 1 and n <= 3 and n or 1
end
-- The action behind a button, as the game counts it; nil for the four it keeps.
function K.Slot(layer, button, onPage)
    local G = C_GamepadUI
    local first = G and G.GetFirstGamepadActionStorageSlotIndex and G.GetFirstGamepadActionStorageSlotIndex()
    local at = FIRST[layer] + button - 1
    if not first or layer == "N" and button > 4 then return nil end
    return first + (onPage - 1) * (PER_PAGE - OWN) + at - 1 - (at > 4 and OWN or 0)
end

---- What goes where -----------------------------------------------------------------------------------
-- Any rank's id names a spell. A button has its first choice and what stands in for it while that one is not learned.
local S = {
    holyStrike = 679, hammer = 407632, judgement = 20271, swift = 1310994, consecration = 26573, holyShield = 20925,
    exorcism = 879, wrath = 24275, holyWrath = 2812, shock = 20473, favor = 20216, vigil = 1310911, oath = 1328548, voice = 1310897,
    fury = 1311649, wisdom = 20166, light = 20165, command = 20375, right = 21084, crusader = 21082, justice = 20164,
    righteousFury = 25780, bulwark = 1311015, shield = 642, protection = 498, hands = 633, stun = 853, repentance = 20066,
    flash = 19750, heal = 635, cleanse = 4987, purify = 1152, redemption = 7328, turn = 2878, intervention = 19752, sense = 5502,
    might = 19740, bwisdom = 19742, kings = 20217, sanctuary = 20911, salvation = 1038, blight = 19977, freedom = 1044, bop = 1022, sacrifice = 6940,
    retribution = 7294, devotion = 465, concentration = 19746, shadow = 19876, frost = 19888, fire = 19891,
    charger = 23214, forsaken = 1296534, warhorse = 13819, horse = 1279399,
    will = 7744, cannibalize = 20577, stoneform = 20594, perception = 20600,
}
local MOUNT, HORSE = { "forsaken", "charger", "horse", "warhorse" }, { forsaken = true, charger = true, horse = true, warhorse = true }
local RACIAL, MEAL = { "will", "stoneform", "perception" }, { "cannibalize" }
-- For others and for the road: the same for every spec.
local BOTH = { { "might" }, { "kings" }, { "redemption" }, { "salvation", "blight" }, { "freedom" }, { "bop" }, MOUNT, { "cleanse", "purify" } }
local PLANS = {
    PALADIN_PROTECTION = {
        N = { { "holyShield", "judgement" }, { "consecration", "exorcism" }, { "hammer", "judgement", "swift" }, { "holyStrike" } },
        R = { { "stun" }, { "bulwark", "shield", "protection" }, { "flash", "heal" }, { "hands" },
            { "judgement", "swift", "exorcism" }, { "wisdom" }, { "light" }, { "fury", "right" } },
        L = { MEAL, { "righteousFury" }, { "bwisdom" }, { "retribution", "devotion" }, { "swift", "exorcism" }, { "wrath", "exorcism" }, { "shield", "protection" }, RACIAL },
        B = { BOTH[1], BOTH[2], BOTH[3], { "heal", "salvation" }, BOTH[5], BOTH[6], BOTH[7], BOTH[8] }, rest = { "exorcism", "sanctuary", "devotion", "protection" } },
    PALADIN_RETRIBUTION = {
        N = { { "holyStrike" }, { "judgement" }, { "command", "right" }, { "consecration", "exorcism" } },
        R = { { "repentance" }, { "flash", "heal" }, { "shield", "protection" }, { "hands" },
            { "wrath", "shock", "exorcism" }, { "exorcism" }, { "stun" }, { "right", "crusader" } },
        L = { MEAL, { "might" }, { "retribution", "devotion" }, { "heal" }, { "wisdom" }, { "light" }, { "protection" }, RACIAL },
        B = { { "bwisdom" }, BOTH[2], BOTH[3], BOTH[4], BOTH[5], BOTH[6], BOTH[7], BOTH[8] }, rest = { "shock", "crusader", "swift", "devotion" } },
    PALADIN_HOLY = {
        N = { { "flash", "heal" }, { "shock" }, { "heal" }, { "vigil", "cleanse", "purify" } },
        R = { { "stun" }, { "bop" }, { "shield", "protection" }, { "freedom" }, { "favor" }, { "oath" }, { "hands" }, { "cleanse", "purify" } },
        L = { MEAL, { "bwisdom" }, { "concentration", "devotion" }, { "voice" }, { "judgement" }, { "wisdom" }, { "light" }, RACIAL },
        B = { { "might" }, { "kings" }, { "redemption" }, { "salvation", "blight" }, { "holyStrike" }, { "right" }, MOUNT, { "consecration" } },
        rest = { "protection", "devotion", "intervention" } },
}
-- Last of all, where a button is still free.
local REST = { "might", "bwisdom", "sacrifice", "salvation", "blight", "sanctuary", "concentration", "justice", "right", "crusader", "holyWrath", "turn",
    "retribution", "devotion", "fire", "frost", "shadow", "intervention", "sense" }
local SPEC = { "PALADIN_PROTECTION", "PALADIN_RETRIBUTION", "PALADIN_HOLY" }

-- The layers are the gamepad interface's own; the plans are the paladin's so far.
function K.Fits() return ns.Class() == "PALADIN" and ns.PadStyle() end
function K.Spec()
    if K.spec and PLANS[K.spec] then return K.spec end
    local _, key = ns.Spec()
    return PLANS[key or ""] and key or SPEC[1]
end

---- What the character has ------------------------------------------------------------------------------
local function nameOf(id) return C_Spell.GetSpellName(id) end
local function owned(id)
    if IsPlayerSpell and IsPlayerSpell(id) then return true end
    local M = C_MountJournal
    local mount = M and M.GetMountFromSpell and M.GetMountFromSpell(id)
    return mount and M.GetMountInfoByID and select(11, M.GetMountInfoByID(mount)) or false
end
-- key -> the spell to put there (the best rank), and name -> true for every spell this tab looks after.
local function learned()
    local best, have, ours = ns.BestRanks(), {}, {}
    for key, id in pairs(S) do
        local name = nameOf(id)
        if name then
            if HORSE[key] then
                if owned(id) then have[key] = id end
            else have[key] = best[name] end
            ours[name] = key
        end
    end
    return have, ours
end
local function same(a, b) return a == b or a and b and nameOf(a) ~= nil and nameOf(a) == nameOf(b) end
-- What is on an action now: nil, or { spell = id } for one of ours, or { mine = what it is }.
local function onBar(slot, ours)
    local kind, id = GetActionInfo(slot)
    if not kind or ns.Secret(kind) or ns.Secret(id) then return nil end
    if kind == "spell" and ours[nameOf(id) or ""] then return { spell = id } end
    for key in pairs(HORSE) do
        local M = C_MountJournal
        if kind == "summonmount" and M and M.GetMountFromSpell and M.GetMountFromSpell(S[key]) == id then return { spell = S[key] } end
    end
    local name = kind == "spell" and nameOf(id) or kind == "item" and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
        or GetActionText and GetActionText(slot)
    return { mine = kind .. ":" .. tostring(id) .. ":" .. tostring(GetActionText and GetActionText(slot) or ""), name = type(name) == "string" and name or nil }
end

---- The plan -------------------------------------------------------------------------------------------------
-- 28 places, each { layer, button, slot, now, spell, mine, from }; and how many known spells found no room.
function K.Plan()
    local have, ours = learned()
    local plan, out, at, used, n = PLANS[K.Spec()], {}, {}, {}, page()
    for _, layer in ipairs(K.LAYERS) do
        for button = 1, layer == "N" and 4 or 8 do
            local slot = K.Slot(layer, button, n)
            if not slot then return nil end
            local p = { layer = layer, button = button, slot = slot, name = layer .. button, now = onBar(slot, ours) }
            out[#out + 1], at[p.name] = p, p
        end
    end
    -- The player's own things: on a trigger's side layers they stay where the hand knows them.
    local moving = {}
    for _, p in ipairs(out) do
        if p.now and p.now.mine then
            if p.layer == "L" or p.layer == "B" then p.mine = p.now else moving[#moving + 1] = p end
        end
    end
    -- The others leave the best buttons for the far layers, from the last one back; no room there: they stay as well.
    local spare = {}
    for _, layer in ipairs({ "L", "B" }) do
        for _, button in ipairs({ 4, 3, 1, 2 }) do if not at[layer .. button].mine then spare[#spare + 1] = at[layer .. button] end end
    end
    for i = #moving, 1, -1 do
        local to = table.remove(spare)
        if to then to.mine, to.from = moving[i].now, moving[i] else moving[i].mine = moving[i].now end
    end
    local function take(p, keys)
        for _, key in ipairs(keys) do
            if have[key] and not used[key] then
                p.spell, used[key] = have[key], true
                if HORSE[key] then for h in pairs(HORSE) do used[h] = true end end
                return true
            end
        end
    end
    local late = {}
    for _, p in ipairs(out) do
        local keys = plan[p.layer][p.button]
        if p.mine then late[#late + 1] = keys else take(p, keys) end
        if p.name == "N4" then -- while little is learned, the best buttons take the next important ones
            for i = 1, 4 do
                local good = at["N" .. i]
                for _, button in ipairs({ 8, 5, 6, 7, 3, 2, 1, 4 }) do
                    if good.mine or good.spell then break end
                    take(good, plan.R[button])
                end
            end
        end
    end
    for _, key in ipairs(plan.rest) do late[#late + 1] = { key } end
    for _, key in ipairs(REST) do late[#late + 1] = { key } end
    for _, p in ipairs(out) do
        while not p.mine and not p.spell and #late > 0 do take(p, table.remove(late, 1)) end
    end
    local left = {}
    for _, keys in ipairs(late) do
        for _, key in ipairs(keys) do if have[key] and not used[key] then used[key] = true left[#left + 1] = nameOf(have[key]) break end end
    end
    for _, p in ipairs(out) do
        p.change = p.from ~= nil or not p.mine and not (not p.spell and not p.now or p.spell and p.now and p.now.spell == p.spell)
    end
    return out, left, n
end

---- Putting it there ------------------------------------------------------------------------------------------
local function busy()
    if InCombatLockdown() then return true end
    if GetCursorInfo() then K.note = L.K_CURSOR ns.Refresh() return true end
end
local function clear(slot) if GetActionInfo(slot) then PickupAction(slot) ClearCursor() end end
-- False when the game gives nothing to the cursor: the place then stays as it was.
local function put(id, slot)
    C_Spell.PickupSpell(id)
    if not GetCursorInfo() then return false end
    PlaceAction(slot)
    ClearCursor()
    return true
end
local function carry(from, to) PickupAction(from) PlaceAction(to) ClearCursor() end

function K.Apply()
    if busy() then return end
    local plan, left = K.Plan()
    if not plan then return end
    local undo, changed, failed = { spec = K.Spec(), spells = {}, moves = {} }, 0, 0
    for _, p in ipairs(plan) do
        if p.from then
            undo.moves[#undo.moves + 1] = { from = p.from.slot, to = p.slot, mine = p.mine.mine, was = p.now and p.now.spell or 0 }
            carry(p.from.slot, p.slot)
            changed = changed + 1
        end
    end
    for _, p in ipairs(plan) do
        if p.change and not p.from then
            local was = p.now and p.now.spell or 0
            local done = true
            if p.spell then done = put(p.spell, p.slot) else clear(p.slot) end
            if done then
                undo.spells[#undo.spells + 1] = { slot = p.slot, was = was, now = p.spell or 0 }
                changed = changed + 1
            else failed = failed + 1 end
        end
    end
    if changed > 0 then
        ns.cdb.padKeys = undo
        ns.Print(L.K_DONE:format(changed))
        if #left > 0 then ns.Print(L.K_LEFT .. table.concat(left, ", ")) end
    end
    K.note = failed > 0 and L.K_FAILED:format(failed) or changed > 0 and L.K_DONE:format(changed) or nil
    ns.Refresh()
end
-- Back to what stood there. A button the player changed since is left alone.
function K.Undo()
    local undo = ns.cdb.padKeys
    if not undo or busy() then return end
    local _, ours = learned()
    for _, m in ipairs(undo.moves) do
        local now, there = onBar(m.to, ours), onBar(m.from, ours)
        if now and now.mine == m.mine and not (there and there.mine) then
            carry(m.to, m.from)
            if m.was > 0 then put(m.was, m.to) else clear(m.to) end
        end
    end
    for _, s in ipairs(undo.spells) do
        local now = onBar(s.slot, ours)
        local ok = s.now == 0 and not now or now and now.spell and same(now.spell, s.now)
        if ok then if s.was > 0 then put(s.was, s.slot) else clear(s.slot) end end
    end
    ns.cdb.padKeys = nil
    K.note = L.K_UNDONE
    ns.Refresh()
end
-- A saved undo is read as the file has it.
function K.Mend(u)
    if type(u) ~= "table" or type(u.spells) ~= "table" or type(u.moves) ~= "table" then return nil end
    local function all(list, keys)
        for _, e in ipairs(list) do
            if type(e) ~= "table" then return false end
            for _, k in ipairs(keys) do if type(e[k]) ~= "number" then return false end end
        end
        return true
    end
    return all(u.spells, { "slot", "was", "now" }) and all(u.moves, { "from", "to", "was" }) and u or nil
end

---- The tab ------------------------------------------------------------------------------------------------------
local HEAD = { N = L.K_NONE, R = L.K_RIGHT, L = L.K_LEFT_T, B = L.K_BOTH }
function K.Head(layer) return HEAD[layer] end
-- Where a button's picture stands on the board, its middle, in units from the top left.
local AT = { { -46, 0 }, { 0, -46 }, { 46, 0 }, { 0, 46 } }
function K.Spot(layer, button)
    local x = (layer == "R" or layer == "B") and 414 or 0
    local y = (layer == "L" or layer == "B") and 214 or 0
    local a = AT[(button - 1) % 4 + 1]
    return x + (button > 4 and 290 or 112) + a[1], y + 112 + a[2]
end
local cells, count, missed, shownPage = {}, 0, 0, 1
local function label(what) return what and (what.spell and nameOf(what.spell) or what.name) or nil end
function K.List()
    local plan, left, n = K.Plan()
    cells, count, missed, shownPage = plan or {}, 0, left and #left or 0, n or 1
    for _, p in ipairs(cells) do
        if p.change then count = count + 1 end
        p.title = p.mine and (p.mine.name or L.K_MINE) or p.spell and nameOf(p.spell) or L.K_FREE
        p.icon = p.spell and C_Spell.GetSpellTexture(p.spell) or p.mine and GetActionTexture((p.from or p).slot) or nil
        local now = p.now and (label(p.now) or L.K_MINE) or L.K_FREE
        p.detail = "|cffffd700" .. p.title .. "|r  " .. (p.from and L.K_MOVED or p.mine and L.K_STAYS or not p.change and L.K_SAME or L.K_NOW:format(now))
    end
    return cells
end
-- The cross moves to the nearest button that way.
function K.Step(index, dx, dy)
    local here = cells[index]
    if not here then return 1 end
    local x, y = K.Spot(here.layer, here.button)
    local best, least
    for i, p in ipairs(cells) do
        local px, py = K.Spot(p.layer, p.button)
        local along, aside = (px - x) * dx + (py - y) * dy, math.abs((px - x) * dy) + math.abs((py - y) * dx)
        if along > 0 and (not least or along + 2 * aside < least) then best, least = i, along + 2 * aside end
    end
    return best or index
end
function K.Shown() K.note, K.spec = nil, nil end
function K.Status()
    if #cells == 0 then return L.K_NO_PAD end
    if K.note then return K.note end
    return L.K_STATUS:format(ns.Specs[K.Spec()].name, shownPage, count) .. (missed > 0 and L.K_MISSED:format(missed) or "")
end
function K.Hints()
    return { a = count > 0 and L.K_APPLY or nil, x = ns.cdb.padKeys and L.K_UNDO or nil, y = L.K_SPEC }
end
function K.A() if count > 0 then K.Apply() end end
function K.X() K.Undo() end
function K.Y()
    local now = K.Spec()
    for i, s in ipairs(SPEC) do if s == now then K.spec = SPEC[i % #SPEC + 1] break end end
    K.note = nil
    ns.Refresh()
end
