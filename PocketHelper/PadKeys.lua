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
-- The buttons that are the same for every class and spec: what comes there, a kind of the player's own things.
local COMMON = { { "food", "L1" }, { "health", "L2" }, { "mana", "L3" }, { "mount", "B8" } }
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
-- A mount on a button can be told as a mount of the journal, or as what the game made of the spell we put there.
local function horse(kind, id, slot)
    local mounts, M = data().mounts, C_MountJournal
    if not mounts or kind == "spell" or kind == "macro" or kind == "item" then return nil end
    if ns.cdb.padMount and ns.cdb.padMount == kind .. ":" .. tostring(id) then
        for _, mount in pairs(mounts) do if owned(mount) then return mount end end
    end
    local ok, name, spell = pcall(function() return M.GetMountInfoByID(id) end)
    local icon = GetActionTexture and GetActionTexture(slot)
    for _, mount in pairs(mounts) do
        if icon and owned(mount) and icon == C_Spell.GetSpellTexture(mount) then return mount end
        if M and M.GetMountFromSpell and M.GetMountFromSpell(mount) == id and kind == "summonmount" or ok and spell and (spell == mount or name and name == nameOf(mount)) then return mount end
    end
end
-- What is on an action now: nil, or { spell = id } for one of ours, or { mine = what it is }. A macro is known by its
-- name, since the game gives the spell it would cast now in place of its number.
local function onBar(slot, ours, books)
    local kind, id = GetActionInfo(slot)
    if not kind or ns.Secret(kind) or ns.Secret(id) then return nil end
    if kind == "spell" and ours[nameOf(id) or ""] then return { spell = id } end
    if kind == "flyout" and books and books[id] and books[id].ours then return { spell = -id, stays = books[id].stays } end
    local mount = horse(kind, id, slot)
    if mount then return { spell = mount } end
    local text = GetActionText and GetActionText(slot)
    text = type(text) == "string" and text or ""
    local name = kind == "spell" and nameOf(id) or kind == "item" and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id) or text
    return { mine = kind .. ":" .. (kind == "macro" and "" or tostring(id)) .. ":" .. text, name = type(name) == "string" and name ~= "" and name or nil }
end
-- The same as a word that can be saved: "" for nothing.
local function word(now) return not now and "" or now.spell and "=" .. now.spell or now.mine end
local function macroNamed(name) local i = name ~= "" and GetMacroIndexByName and GetMacroIndexByName(name) or 0 return i > 0 and i or nil end
-- Two buttons with the same thing have the same of this. nil when it could not be put back once it is off.
local function twin(mine)
    local kind, id, text = mine:match("^(%a+):([^:]*):(.*)$")
    if kind == "item" then return C_Item.PickupItem and "item:" .. id end
    local i = kind == "macro" and macroNamed(text)
    local body = i and select(3, GetMacroInfo(i))
    if not body then return nil end
    -- a macro that only calls the class's own mount is that mount
    local cast = ("\n" .. body:lower()):gsub("\n#[^\n]*", ""):match("^%s*/cast%s+([^\n;%[]-)%s*$")
    for _, mount in pairs(data().mounts or {}) do if cast and cast == (nameOf(mount) or ""):lower() then return "mount" end end
    return "macro:" .. (body:gsub("%s+", " "))
end

-- What a macro is for: "health", "mana", "food" or "mount", else nil. Its name says so first: an addon that keeps such a
-- macro up to date puts a mana potion into the healing one once the bags have no other. Then the item it uses, its lines.
local function itemFor(id)
    local d = ns.BuffItems[id]
    if d and (d[1] == "health" or d[1] == "mana") then return d[1] end
    local ok, _, _, _, _, _, class, sub = pcall(C_Item.GetItemInfoInstant, id)
    return ok and class == 0 and sub == 5 and "food" or nil
end
local function macroFor(name, body)
    name, body = name:lower():match("^%s*(.-)%s*$"), (body or ""):lower()
    for cast in body:gmatch("/cast%s+([^\n]+)") do
        local M, spell = C_MountJournal, cast:gsub("%b[]", ""):match("^[%s!]*([^;]-)%s*$")
        local info = M and M.GetMountFromSpell and spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(spell)
        if info and info.spellID and M.GetMountFromSpell(info.spellID) then return "mount" end
    end
    if name == "mount" and (body:find("/cast", 1, true) or body:find("mount", 1, true)) then return "mount" end
    if body:find("/cast", 1, true) or not body:find("/use", 1, true) then return nil end
    if name:find("eat", 1, true) or name:find("food", 1, true) or name:find("drink", 1, true) then return "food" end
    if name == "mp" or name:find("mana", 1, true) then return "mana" end
    if name == "hp" or name == "potion" or name:find("heal", 1, true) then return "health" end
    for id in body:gmatch("item:(%d+)") do
        local kind = itemFor(tonumber(id))
        if kind then return kind end
    end
    return body:find("mana", 1, true) and "mana" or body:find("heal", 1, true) and "health" or nil
end
local function kindOn(slot)
    local kind, id = GetActionInfo(slot)
    if kind == "item" then return itemFor(id)
    elseif kind == "macro" then
        local name = GetActionText(slot)
        local i = type(name) == "string" and macroNamed(name)
        return i and macroFor(name, (select(3, GetMacroInfo(i)))) or nil
    end
    return kind == "summonmount" and "mount" or nil
end
-- kind -> the player's macro for it, { index, name, icon }.
local function commonMacros()
    local out = {}
    if not GetNumMacros then return out end
    local all, own = GetNumMacros()
    local first = MAX_ACCOUNT_MACROS or 120
    local function look(from, n)
        for i = from + 1, from + (n or 0) do
            local name, icon, body = GetMacroInfo(i)
            local kind = name and macroFor(name, body)
            if kind and not out[kind] then out[kind] = { index = i, name = name, icon = icon } end
        end
    end
    look(first, own) look(0, all)
    return out
end

---- The plan -------------------------------------------------------------------------------------------------
-- 28 places, each { layer, button, slot, now, spell, mine, from, macro }, and about them: left, the known spells without
-- room; page; books; want, slot -> the word of what comes there; away and twice, the player's own things that go to
-- another page, and those that stood there twice.
--
-- The plan comes first. What the player put there (a macro, an item) keeps its button when the plan leaves it free, else it
-- takes a free one of the far layers, else the same button of another page. Nothing of his is lost: with no room anywhere
-- it stays, and the spell goes without. The same thing on two buttons stays on one.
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
    local about = { left = {}, page = n, books = books, want = {}, away = {}, twice = {} }
    local function give(p, thing) p.mine, p.from, thing.done = thing.now, thing ~= p and thing or nil, true end
    for _, p in ipairs(out) do
        if p.now and p.now.stays then p.spell, used[p.now.spell] = p.now.spell, true end
    end
    -- Several keys may be one spell (ranks with names of their own on one client only), so what is used is the spell.
    local function take(p, keys)
        for _, key in ipairs(keys) do
            local id = have[key]
            if id and not used[id] then
                p.spell, used[id] = id, true
                return true
            end
        end
    end
    -- The common buttons: the class's own mount, else the player's own button for it, else a macro of theirs; else the place
    -- is kept. While there is no food macro, an undead's Cannibalize is the meal.
    local macros = commonMacros()
    for _, common in ipairs(COMMON) do
        local kind, p = common[1], at[common[2]]
        if not p.spell and (kind ~= "mana" or mana()) and not (kind == "mount" and take(p, ns.PadMounts)) then
            p.pot = kind
            local thing = p.now and p.now.mine and kindOn(p.slot) == kind and p
            for _, o in ipairs(out) do if not thing and o.now and o.now.mine and not o.done and kindOn(o.slot) == kind then thing = o end end
            if thing then give(p, thing) else p.macro = macros[kind] end
            if kind == "food" and not thing and not p.macro and take(p, { "cannibalize" }) then p.pot = nil end
        end
    end
    for key in pairs(d.mounts or {}) do if have[key] then used[have[key]] = true end end
    for _, p in ipairs(out) do
        if not p.pot and not p.spell then take(p, plan[p.layer][p.button]) end
        if p.name == "N4" then -- while little is learned, the best buttons take the next important ones
            for i = 1, 4 do
                local good = at["N" .. i]
                for _, button in ipairs(d.fill or FILL) do
                    if good.spell then break end
                    take(good, plan[button:sub(1, 1)][tonumber(button:sub(2))])
                end
            end
        end
    end
    -- His own things
    local seen, rest = {}, {}
    for _, p in ipairs(out) do
        for _, mount in pairs(d.mounts or {}) do if p.spell == mount then seen.mount = true end end
    end
    local function free(p) return not p.pot and not p.spell and not p.mine end
    for _, p in ipairs(out) do if p.done then local t = twin(p.now.mine) if t then seen[t] = true end end end
    for _, p in ipairs(out) do
        if p.now and p.now.mine and not p.done then
            local t = twin(p.now.mine)
            if t and seen[t] then p.done = true about.twice[#about.twice + 1] = p.now.name or L.K_MINE
            elseif free(p) and p.layer ~= "N" then give(p, p)
            else rest[#rest + 1] = p end
            if t then seen[t] = true end
        end
    end
    -- what aims goes first to the few free buttons, then other macros, then what uses an item
    local function rank(p)
        local i = macroNamed(p.now.mine:match("^macro::(.*)$") or "")
        local body = i and select(3, GetMacroInfo(i)) or ""
        return body:find("/target", 1, true) and 1 or p.now.mine:find("^item") and 4 or body:find("/use", 1, true) and 3 or 2
    end
    for i, p in ipairs(rest) do p.rank = rank(p) * 100 + i end
    table.sort(rest, function(a, b) return a.rank < b.rank end)
    local pages = {}
    for m = 1, 3 do if m ~= n then pages[#pages + 1] = m end end
    for _, thing in ipairs(rest) do
        for _, name in ipairs({ "B4", "B2", "B3", "B1", "B7", "B5", "B6", "B8", "L1", "L4", "L5", "L6", "L7", "L8" }) do
            if not thing.done and free(at[name]) then give(at[name], thing) end
        end
        -- the same button of another page, else any free one there
        for pass = 1, 2 do
            for _, m in ipairs(pages) do
                for _, p in ipairs(pass == 1 and { thing } or out) do
                    local slot = K.Slot(p.layer, p.button, m)
                    if not thing.done and slot and about.want[slot] == nil and not GetActionInfo(slot) then
                        about.want[slot], thing.done = word(thing.now), true
                        about.away[#about.away + 1] = (thing.now.name or L.K_MINE) .. " (" .. m .. ")"
                    end
                end
            end
        end
        if not thing.done then
            if thing.spell then used[thing.spell], about.left[#about.left + 1], thing.spell = nil, nameOf(thing.spell), nil end
            thing.macro, thing.pot = nil, nil
            give(thing, thing)
        end
    end
    -- What is left of the spells fills what is left of the buttons.
    local late = {}
    late[1] = "cannibalize"
    for _, key in ipairs(plan.rest) do late[#late + 1] = key end
    for _, key in ipairs(d.rest) do late[#late + 1] = key end
    for _, p in ipairs(out) do
        while free(p) and #late > 0 do take(p, { table.remove(late, 1) }) end
    end
    local function missing(key)
        local id = have[key]
        if id and not used[id] then used[id] = true about.left[#about.left + 1] = nameOf(id) end
    end
    for _, key in ipairs(late) do missing(key) end
    for _, key in ipairs(d.seals or {}) do missing(key) end
    for _, p in ipairs(out) do
        local to = p.mine and p.mine.mine or p.spell and "=" .. p.spell or p.macro and "macro::" .. p.macro.name or ""
        about.want[p.slot], p.change = to, to ~= word(p.now)
    end
    return out, about
end

---- Putting it there ------------------------------------------------------------------------------------------
local function busy()
    if InCombatLockdown() then return true end
    if GetCursorInfo() then K.note = L.K_CURSOR ns.Refresh() return true end
end
local function clear(slot) if GetActionInfo(slot) then PickupAction(slot) ClearCursor() end end
-- Takes what a word means onto the cursor. False when the game gives nothing.
local function pick(what)
    local id = tonumber(what:match("^=(%-?%d+)$"))
    if id and id < 0 then
        local f = flyouts()[-id]
        if f then C_SpellBook.PickupSpellBookItem(f.slot, f.bank) end
    elseif id then C_Spell.PickupSpell(id)
    else
        local kind, item, text = what:match("^(%a+):([^:]*):(.*)$")
        if kind == "macro" and macroNamed(text) then PickupMacro(macroNamed(text))
        elseif kind == "item" and C_Item.PickupItem then C_Item.PickupItem(tonumber(item)) end
    end
    return GetCursorInfo() ~= nil
end
-- Makes the buttons as `want` says, slot -> word. What is the player's own changes places with what stands there, so it is
-- never on the way to nowhere; then the spells. Returns what came there, slot -> { was, now }, and how many were refused.
local function settle(want, ours, books)
    local slots, was = {}, {}
    for slot in pairs(want) do slots[#slots + 1] = slot was[slot] = word(onBar(slot, ours, books)) end
    table.sort(slots)
    local now, failed = {}, 0
    for slot, w in pairs(was) do now[slot] = w end
    local function own(w) return w ~= "" and w:sub(1, 1) ~= "=" end
    for _, slot in ipairs(slots) do
        if own(want[slot]) and now[slot] ~= want[slot] then
            for _, from in ipairs(slots) do
                if now[from] == want[slot] and want[from] ~= now[from] then
                    PickupAction(from) PlaceAction(slot)
                    if GetCursorInfo() then PlaceAction(from) end
                    ClearCursor()
                    now[from], now[slot] = now[slot], now[from]
                    break
                end
            end
        end
    end
    for _, slot in ipairs(slots) do
        local to = want[slot]
        if now[slot] ~= to then
            if to == "" then clear(slot) now[slot] = ""
            elseif pick(to) then
                PlaceAction(slot) ClearCursor()
                now[slot] = to
                -- the game may tell of a mount in its own way from now on
                local kind, id = GetActionInfo(slot)
                for _, mount in pairs(data().mounts or {}) do
                    if to == "=" .. mount and kind and not ns.Secret(kind) and not ns.Secret(id) and kind ~= "spell" then ns.cdb.padMount = kind .. ":" .. tostring(id) end
                end
            else failed = failed + 1 end
        end
    end
    local done, n = {}, 0
    for _, slot in ipairs(slots) do
        if now[slot] ~= was[slot] then done[slot], n = { was[slot], now[slot] }, n + 1 end
    end
    return done, n, failed
end

function K.Apply()
    if busy() then return end
    local plan, about = K.Plan()
    if not plan then return end
    local _, ours, books = learned()
    local done, changed, failed = settle(about.want, ours, books)
    if changed > 0 then
        ns.cdb.padKeys = { slots = done }
        ns.Print(L.K_DONE:format(changed))
        if #about.twice > 0 then ns.Print(L.K_TWICE .. table.concat(about.twice, ", ")) end
        if #about.away > 0 then ns.Print(L.K_AWAY .. table.concat(about.away, ", ")) end
        if #about.left > 0 then ns.Print(L.K_LEFT .. table.concat(about.left, ", ")) end
    end
    K.note = failed > 0 and L.K_FAILED:format(failed) or changed > 0 and L.K_DONE:format(changed) or nil
    ns.Refresh()
end
-- Back to what stood there. A button the player changed since is left alone.
function K.Undo()
    local undo = ns.cdb.padKeys
    if not undo or busy() then return end
    local _, ours, books = learned()
    local want = {}
    for slot, s in pairs(undo.slots) do
        local now = word(onBar(slot, ours, books))
        local a, b = tonumber(now:match("^=(%-?%d+)$")), tonumber(s[2]:match("^=(%-?%d+)$"))
        if now == s[2] or a and b and same(a, b) then want[slot] = s[1] end
    end
    settle(want, ours, books)
    ns.cdb.padKeys = nil
    K.note = L.K_UNDONE
    ns.Refresh()
end
-- A saved undo is read as the file has it; one of 2.19 and before is read too, unless it moved something.
function K.Mend(u)
    if type(u) ~= "table" then return nil end
    if type(u.spells) == "table" and type(u.moves) == "table" and next(u.moves) == nil then
        local slots = {}
        for _, e in ipairs(u.spells) do
            if type(e) ~= "table" or type(e.slot) ~= "number" or type(e.was) ~= "number" or type(e.now) ~= "number" or e.mine then return nil end
            slots[e.slot] = { e.was ~= 0 and "=" .. e.was or "", e.now ~= 0 and "=" .. e.now or "" }
        end
        u = { slots = slots }
    end
    if type(u.slots) ~= "table" or not next(u.slots) then return nil end
    for slot, s in pairs(u.slots) do
        if type(slot) ~= "number" or type(s) ~= "table" or type(s[1]) ~= "string" or type(s[2]) ~= "string" then return nil end
    end
    return u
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
local KEPT = { health = { L.K_HEALTH, "INV_Potion_54" }, mana = { L.K_MANA, "INV_Potion_76" }, food = { L.K_FOOD, "INV_Misc_Food_15" }, mount = { L.K_MOUNT, "Ability_Mount_RidingHorse" } }
local cells, count, missed, shownPage = {}, 0, 0, 1
local function label(what) return what and (what.spell and nameOf(what.spell) or what.name) or nil end
function K.List()
    local plan, about = K.Plan()
    cells, count, missed, shownPage = plan or {}, 0, about and #about.left or 0, about and about.page or 1
    local books = about and about.books
    for _, p in ipairs(cells) do
        if p.change then count = count + 1 end
        p.title = p.pot and not p.mine and not p.macro and KEPT[p.pot][1] or p.macro and p.macro.name or p.mine and (p.mine.name or L.K_MINE) or p.spell and nameOf(p.spell) or L.K_FREE
        p.ghost = p.pot and not p.mine and not p.macro
        p.icon = p.ghost and "Interface\\Icons\\" .. KEPT[p.pot][2] or p.macro and p.macro.icon or p.spell and (p.spell < 0 and books[-p.spell] and books[-p.spell].icon or p.spell > 0 and C_Spell.GetSpellTexture(p.spell)) or p.mine and GetActionTexture((p.from or p).slot) or nil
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
