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
-- A class with stances or forms can have a row of its own for each of them, in place of one layer of a page (the game's
-- setting GamepadStanceBarOverride: 2 to 4 are left, right and both of page 1, 5 on the four of page 2, then of page 3).
local ROWS = { [2] = { "L", 1 }, [3] = { "R", 1 }, [4] = { "B", 1 }, [5] = { "N", 2 }, [6] = { "L", 2 }, [7] = { "R", 2 }, [8] = { "B", 2 },
    [9] = { "N", 3 }, [10] = { "L", 3 }, [11] = { "R", 3 }, [12] = { "B", 3 } }
-- The layer of this page that is the stance's own now, and its first action.
function K.Stance(onPage)
    local G = C_GamepadUI
    local first = G and G.GetFirstGamepadActionBarStorageSlotIndexForActiveStance and G.GetFirstGamepadActionBarStorageSlotIndexForActiveStance()
    local row = first and ROWS[tonumber(GetCVar and GetCVar("GamepadStanceBarOverride") or "") or 0]
    if row and row[2] == onPage then return row[1], first end
end
-- The action behind a button, as the game counts it; nil for the four it keeps.
function K.Slot(layer, button, onPage)
    local G = C_GamepadUI
    local first = G and G.GetFirstGamepadActionStorageSlotIndex and G.GetFirstGamepadActionStorageSlotIndex()
    local at = FIRST[layer] + button - 1
    if not first or layer == "N" and button > 4 then return nil end
    local own, from = K.Stance(onPage)
    if own == layer then return from + button - 1 end
    return first + (onPage - 1) * (PER_PAGE - OWN) + at - 1 - (at > 4 and OWN or 0)
end

---- What goes where: PadPlans.lua ---------------------------------------------------------------------
-- The left trigger's cross keeps two places for the macros of a healing and a mana potion, one for a class without mana.
local POTS = { health = { 2, 3, 4, 1 }, mana = { 3, 4, 1, 2 } }
local FILL = { "R8", "R5", "R6", "R7", "L8", "L7", "R1", "R4", "L6", "L5" }
local function data() return ns.PadPlans[ns.Class() or ""] end
local function mana() local d = data() return d and not d.nomana end
-- The layers are the gamepad interface's own.
function K.Fits() return data() ~= nil and ns.PadStyle() end
local function specs()
    local c = ns.Classes[ns.Class()]
    local out = { unpack(c.tabs) }
    out[#out + 1] = c.extra
    return out, c.first
end
function K.Spec()
    local plans = data().plans
    if K.spec and plans[K.spec] then return K.spec end
    local _, key = ns.Spec()
    return plans[key or ""] and key or select(2, specs())
end

---- What the character has ------------------------------------------------------------------------------
-- The spellbook has buttons that open a row of spells ("flyouts"); here such a one is its id below zero.
local function nameOf(id)
    if id < 0 then return GetFlyoutInfo and GetFlyoutInfo(-id) or nil end
    return C_Spell.GetSpellName(id)
end
-- id -> { slot in the book, icon, the names in it }
local function flyouts()
    local B, out, kind = C_SpellBook, {}, Enum.SpellBookItemType and Enum.SpellBookItemType.Flyout
    if not kind or not GetFlyoutSlotInfo then return out end
    local bank = Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    for line = 1, B.GetNumSpellBookSkillLines() or 0 do
        local l = B.GetSpellBookSkillLineInfo(line)
        for slot = l and l.itemIndexOffset + 1 or 1, l and l.itemIndexOffset + l.numSpellBookItems or 0 do
            local i = B.GetSpellBookItemType(slot, bank) == kind and B.GetSpellBookItemInfo(slot, bank)
            if i and i.actionID then
                local f = { slot = slot, bank = bank, icon = i.iconID, names = {} }
                for n = 1, select(3, GetFlyoutInfo(i.actionID)) or 0 do
                    local id, _, known = GetFlyoutSlotInfo(i.actionID, n)
                    local name = id and known and nameOf(id)
                    if name then f.names[name] = true end
                end
                out[i.actionID] = f
            end
        end
    end
    return out
end
local function owned(id)
    if IsPlayerSpell and IsPlayerSpell(id) then return true end
    local M = C_MountJournal
    local mount = M and M.GetMountFromSpell and M.GetMountFromSpell(id)
    return mount and M.GetMountInfoByID and select(11, M.GetMountInfoByID(mount)) or false
end
-- key -> the spell to put there (the best rank), and name -> true for every spell this tab looks after.
local function learned()
    local d, best, have, ours = data(), ns.BestRanks(), {}, {}
    for _, list in ipairs({ d.spells, ns.PadRacials }) do
        for key, id in pairs(list) do
            local name = nameOf(id)
            if name then have[key], ours[name] = best[name], key end
        end
    end
    for key, id in pairs(d.mounts or {}) do
        local name = nameOf(id)
        if name then
            if owned(id) then have[key] = id end
            ours[name] = key
        end
    end
    -- What the game has a button of its own for is on none of ours.
    local books, mine = flyouts(), {}
    for _, id in ipairs(d.own and d.own.spells or {}) do
        local name = nameOf(id)
        if name then ours[name], mine[name] = "own", true end
    end
    -- A row of spells of the book that stands for its single ones; any other row is the player's own.
    for id, f in pairs(books) do
        f.ours = d.own and d.own.flyout == id or false
        for name in pairs(f.names) do f.ours = f.ours or mine[name] or false end
        f.stays = d.stays and d.stays[id]
        for key, group in pairs(d.groups or {}) do
            local stands
            for _, by in ipairs(group.by) do stands = stands or f.names[nameOf(by) or ""] end
            if stands then
                have[key], f.ours = -id, true
                for _, single in ipairs(group) do if f.names[nameOf(d.spells[single]) or ""] then have[single] = nil end end
            end
        end
    end
    return have, ours, books
end
local function same(a, b) return a == b or a and b and nameOf(a) ~= nil and nameOf(a) == nameOf(b) end
-- What is on an action now: nil, or { spell = id } for one of ours, or { mine = what it is }.
local function onBar(slot, ours, books)
    local kind, id = GetActionInfo(slot)
    if not kind or ns.Secret(kind) or ns.Secret(id) then return nil end
    if kind == "spell" and ours[nameOf(id) or ""] then return { spell = id } end
    if kind == "flyout" and books and books[id] and books[id].ours then return { spell = -id, stays = books[id].stays } end
    for _, mount in pairs(data().mounts or {}) do
        local M = C_MountJournal
        if kind == "summonmount" and M and M.GetMountFromSpell and M.GetMountFromSpell(mount) == id then return { spell = mount } end
    end
    local name = kind == "spell" and nameOf(id) or kind == "item" and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
        or GetActionText and GetActionText(slot)
    return { mine = kind .. ":" .. tostring(id) .. ":" .. tostring(GetActionText and GetActionText(slot) or ""), name = type(name) == "string" and name or nil }
end

-- Is it for a healing or a mana potion? By the item, or for a macro that uses something by its name and lines.
local function potOf(name, body)
    for id in (body or ""):gmatch("item:(%d+)") do
        local d = ns.BuffItems[tonumber(id)]
        if d and (d[1] == "health" or d[1] == "mana") then return d[1] end
    end
    local all = (name .. "\n" .. (body or "")):lower()
    if not all:find("/use", 1, true) or all:find("/cast", 1, true) then return nil end
    local short = name:lower():match("^%s*(.-)%s*$")
    return (short == "mp" or all:find("mana", 1, true)) and "mana" or (short == "hp" or all:find("heal", 1, true)) and "health" or nil
end
local function potOn(slot)
    local kind, id = GetActionInfo(slot)
    if kind == "item" then
        local d = ns.BuffItems[id]
        return d and POTS[d[1]] and d[1] or nil
    elseif kind == "macro" and GetMacroIndexByName then
        local name = GetActionText(slot)
        local i = type(name) == "string" and GetMacroIndexByName(name) or 0
        return i > 0 and potOf(name, (select(3, GetMacroInfo(i)))) or nil
    end
end
-- kind -> the player's macro for it, { index, name, icon }.
local function potMacros()
    local out = {}
    if not GetNumMacros then return out end
    local all, own = GetNumMacros()
    local first = MAX_ACCOUNT_MACROS or 120
    local function look(from, n)
        for i = from + 1, from + (n or 0) do
            local name, icon, body = GetMacroInfo(i)
            local kind = name and potOf(name, body)
            if kind and not out[kind] then out[kind] = { index = i, name = name, icon = icon } end
        end
    end
    look(first, own) look(0, all)
    return out
end

---- The plan -------------------------------------------------------------------------------------------------
-- 28 places, each { layer, button, slot, now, spell, mine, from }; and how many known spells found no room.
function K.Plan()
    local have, ours, books = learned()
    local d, out, at, used, n = data(), {}, {}, {}, page()
    local plan = d.plans[K.Spec()]
    for _, layer in ipairs(K.LAYERS) do
        for button = 1, layer == "N" and 4 or 8 do
            local slot = K.Slot(layer, button, n)
            if not slot then return nil end
            local p = { layer = layer, button = button, slot = slot, name = layer .. button, now = onBar(slot, ours, books) }
            out[#out + 1], at[p.name] = p, p
        end
    end
    -- A potion on a trigger's layer stays there; for the others a place on the left trigger's cross is kept.
    local pots, kept = {}, {}
    for _, p in ipairs(out) do
        local kind = p.now and p.now.mine and potOn(p.slot)
        if kind and (not pots[kind] or pots[kind].layer == "N" or pots[kind].layer == "R") then pots[kind] = p end
    end
    for _, kind in ipairs(mana() and { "health", "mana" } or { "health" }) do
        local has = pots[kind]
        if not has or has.layer == "N" or has.layer == "R" then
            for _, button in ipairs(POTS[kind]) do
                local p = at["L" .. button]
                if not (p.now and p.now.mine) and not p.pot then p.pot, kept[kind] = kind, p break end
            end
        end
    end
    -- The player's own things: on a trigger's side layers they stay where the hand knows them.
    local moving = {}
    for _, p in ipairs(out) do
        if p.now and p.now.stays then p.spell, p.pot, used[p.now.spell] = p.now.spell, nil, true end
        if p.now and p.now.mine then
            if p.layer == "L" or p.layer == "B" then p.mine = p.now else 
                local kind = potOn(p.slot)
                if kind and pots[kind] == p and kept[kind] then kept[kind].mine, kept[kind].from = p.now, p else moving[#moving + 1] = p end
            end
        end
    end
    -- The others leave the best buttons for the far layers, from the last one back; no room there: they stay as well.
    local spare = {}
    for i, order in ipairs({ { 1, 4, 5, 6, 7, 8 }, { 1, 2, 3, 4, 8, 5, 6, 7 } }) do
        local layer = i == 1 and "L" or "B"
        for _, button in ipairs(order) do if not at[layer .. button].mine and not at[layer .. button].pot and not at[layer .. button].spell then spare[#spare + 1] = at[layer .. button] end end
    end
    for i = #moving, 1, -1 do
        local to = table.remove(spare)
        if to then to.mine, to.from = moving[i].now, moving[i] else moving[i].mine = moving[i].now end
    end
    local macros = potMacros()
    for kind, p in pairs(kept) do if not p.mine then p.macro = macros[kind] end end
    -- Several keys may be one spell (ranks with names of their own on one client only), so what is used is the spell.
    local function take(p, keys)
        for _, key in ipairs(keys) do
            local id = have[key]
            if id and not used[id] then
                p.spell, used[id] = id, true
                if d.mounts and d.mounts[key] then for other in pairs(d.mounts) do if have[other] then used[have[other]] = true end end end
                return true
            end
        end
    end
    local late = {}
    for _, p in ipairs(out) do
        local keys = plan[p.layer][p.button]
        if p.pot or p.spell then -- kept for a potion, or what the game keeps there
        elseif p.mine then late[#late + 1] = keys else take(p, keys) end
        if p.name == "N4" then -- while little is learned, the best buttons take the next important ones
            for i = 1, 4 do
                local good = at["N" .. i]
                for _, button in ipairs(d.fill or FILL) do
                    if good.mine or good.spell then break end
                    take(good, plan[button:sub(1, 1)][tonumber(button:sub(2))])
                end
            end
        end
    end
    for _, key in ipairs(plan.rest) do late[#late + 1] = { key } end
    for _, key in ipairs(d.rest) do late[#late + 1] = { key } end
    for _, p in ipairs(out) do
        while not p.mine and not p.pot and not p.spell and #late > 0 do take(p, table.remove(late, 1)) end
    end
    local left = {}
    local function missing(key)
        local id = have[key]
        if id and not used[id] then used[id] = true left[#left + 1] = nameOf(id) return true end
    end
    for _, keys in ipairs(late) do for _, key in ipairs(keys) do if missing(key) then break end end end
    for _, key in ipairs(d.seals or {}) do missing(key) end
    for _, p in ipairs(out) do
        p.change = p.from ~= nil or p.macro ~= nil or not p.mine and not (not p.spell and not p.now or p.spell and p.now and p.now.spell == p.spell)
    end
    return out, left, n, books
end

---- Putting it there ------------------------------------------------------------------------------------------
local function busy()
    if InCombatLockdown() then return true end
    if GetCursorInfo() then K.note = L.K_CURSOR ns.Refresh() return true end
end
local function clear(slot) if GetActionInfo(slot) then PickupAction(slot) ClearCursor() end end
-- False when the game gives nothing to the cursor: the place then stays as it was.
local function put(id, slot)
    if id < 0 then
        local f = flyouts()[-id]
        if f then C_SpellBook.PickupSpellBookItem(f.slot, f.bank) end
    else C_Spell.PickupSpell(id) end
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
            if p.macro then
                PickupMacro(p.macro.index)
                done = GetCursorInfo() ~= nil
                if done then PlaceAction(p.slot) ClearCursor() end
            elseif p.spell then done = put(p.spell, p.slot) else clear(p.slot) end
            if done then
                undo.spells[#undo.spells + 1] = { slot = p.slot, was = was, now = p.spell or 0, mine = p.macro and (onBar(p.slot, {}) or {}).mine or nil }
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
    local _, ours, books = learned()
    for _, m in ipairs(undo.moves) do
        local now, there = onBar(m.to, ours, books), onBar(m.from, ours, books)
        if now and now.mine == m.mine and not (there and there.mine) then
            carry(m.to, m.from)
            if m.was ~= 0 then put(m.was, m.to) else clear(m.to) end
        end
    end
    for _, s in ipairs(undo.spells) do
        local now = onBar(s.slot, ours, books)
        local ok = s.mine and now and now.mine == s.mine or not s.mine and s.now == 0 and not now or now and now.spell and same(now.spell, s.now)
        if ok then if s.was ~= 0 then put(s.was, s.slot) else clear(s.slot) end end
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
    local plan, left, n, books = K.Plan()
    cells, count, missed, shownPage = plan or {}, 0, left and #left or 0, n or 1
    for _, p in ipairs(cells) do
        if p.change then count = count + 1 end
        p.title = p.pot and not p.mine and not p.macro and (p.pot == "mana" and L.K_MANA or L.K_HEALTH) or p.macro and p.macro.name or p.mine and (p.mine.name or L.K_MINE) or p.spell and nameOf(p.spell) or L.K_FREE
        p.ghost = p.pot and not p.mine and not p.macro
        p.icon = p.ghost and "Interface\\Icons\\" .. (p.pot == "mana" and "INV_Potion_76" or "INV_Potion_54") or p.macro and p.macro.icon or p.spell and (p.spell < 0 and books[-p.spell] and books[-p.spell].icon or p.spell > 0 and C_Spell.GetSpellTexture(p.spell)) or p.mine and GetActionTexture((p.from or p).slot) or nil
        local now = p.now and (label(p.now) or L.K_MINE) or L.K_FREE
        p.detail = "|cffffd700" .. p.title .. "|r  " .. (p.ghost and L.K_KEPT or p.from and L.K_MOVED or p.mine and L.K_STAYS or not p.change and L.K_SAME or L.K_NOW:format(now))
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
    local stance = K.Stance(shownPage)
    if stance then return L.K_STANCE:format(HEAD[stance]) end
    return L.K_STATUS:format(ns.Specs[K.Spec()].name, shownPage, count) .. (missed > 0 and L.K_MISSED:format(missed) or "")
end
function K.Hints()
    return { a = count > 0 and L.K_APPLY or nil, x = ns.cdb.padKeys and L.K_UNDO or nil, y = L.K_SPEC }
end
function K.A() if count > 0 then K.Apply() end end
function K.X() K.Undo() end
function K.Y()
    local now = K.Spec()
    local all = specs()
    for i, s in ipairs(all) do if s == now then K.spec = all[i % #all + 1] break end end
    K.note = nil
    ns.Refresh()
end
