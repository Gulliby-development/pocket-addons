local _, ns = ...
-- Spends talent points in the order of a published levelling guide. Only ever buys: nothing is
-- taken back. It starts once the player chose a build and switched it on for this character.

local T = {}
local committing, tries, told = nil, 0, nil

local function classSpecs()
    local c, out = ns.Classes[ns.Class()], {}
    for _, key in ipairs(c and c.tabs or {}) do if ns.Builds[key] then out[#out + 1] = key end end
    return out
end
function ns.BuildKey()
    local key = ns.cdb.build
    if ns.Builds[key] and key:find(ns.Class(), 1, true) == 1 then return key end
    local _, spec = ns.Spec()
    return ns.Builds[spec or ""] and spec or classSpecs()[1]
end
function ns.BuildSteps(key)
    if T[key] then return T[key] end
    local steps = {}
    for node, spell, rank in (ns.Builds[key] or ""):gmatch("(%d+):(%d+):(%d+)") do
        steps[#steps + 1] = { node = tonumber(node), spell = tonumber(spell), rank = tonumber(rank) }
    end
    T[key] = steps
    return steps
end

local function config()
    local S = C_SpecializationInfo
    if not (C_Traits and C_ClassTalents and S and S.GetCombatConfigIDForSpecGroup) then return nil end
    local group = S.GetActiveSpecGroup and S.GetActiveSpecGroup() or 1
    return S.GetCombatConfigIDForSpecGroup(group), group
end
-- The talents of this character: node id and spell id -> node id, and the unspent points.
local function read(id)
    local info = C_Traits.GetConfigInfo(id)
    if not (info and info.treeIDs) then return nil end
    local nodes, bySpell, points, seen = {}, {}, 0, {}
    for _, tree in ipairs(info.treeIDs) do
        for _, c in ipairs(C_Traits.GetTreeCurrencyInfo(id, tree, false) or {}) do
            if not seen[c.traitCurrencyID] then
                seen[c.traitCurrencyID] = true
                points = points + (c.quantity or 0)
            end
        end
        for _, node in ipairs(C_Traits.GetTreeNodes(tree) or {}) do
            local n = C_Traits.GetNodeInfo(id, node)
            if n and n.ID ~= 0 then
                nodes[node] = n
                for _, e in ipairs(n.entryIDs or {}) do
                    local entry = C_Traits.GetEntryInfo(id, e)
                    local def = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
                    if def and def.spellID then bySpell[def.spellID] = node end
                end
            end
        end
    end
    return nodes, bySpell, points
end
local function nodeOf(step, nodes, bySpell) return bySpell[step.spell] or nodes[step.node] and step.node end

-- The first step that is not done yet.
function ns.NextTalent()
    local id = config()
    if not id then return nil end
    local nodes, bySpell, points = read(id)
    if not nodes then return nil end
    for _, s in ipairs(ns.BuildSteps(ns.BuildKey())) do
        local node = nodeOf(s, nodes, bySpell)
        if node and (nodes[node].ranksPurchased or 0) < s.rank then return s, points end
    end
    return nil, points
end
function ns.TalentLine()
    local key = ns.BuildKey()
    if not key then return "", "Для этого класса билда нет." end
    local s, points = ns.NextTalent()
    local name = s and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(s.spell)
    return ns.Specs[key].name, ("Билд: %s. %sСвободных очков: %d. Сам тратит очки по порядку гайда для прокачки, X меняет билд.")
        :format(ns.Specs[key].name, name and ("Следующий талант: " .. name .. ". ") or "", points or 0)
end
function ns.NextBuild()
    local list, now = classSpecs(), ns.BuildKey()
    for i, key in ipairs(list) do if key == now or ns.Builds[key] == ns.Builds[now] then ns.cdb.build = list[i % #list + 1] break end end
    -- Looking through the builds must not spend anything.
    if ns.cdb.auto.talents ~= "off" and ns.Auto.Mode("talents") ~= "off" then
        ns.cdb.auto.talents = "off"
        ns.Print("билд сменён, таланты выключены: включи их, когда выберешь")
    end
    ns.Refresh()
end
function ns.TalentsSwitched(on)
    if not on then return end
    ns.cdb.build = ns.BuildKey()
    local _, group = config()
    ns.cdb.group, tries = group, 0
    ns.Later("talents", .5, ns.SpendTalents)
end

local wait
function ns.SpendTalents()
    if not ns.Does("talents") or committing or tries >= 3 then return end
    if InCombatLockdown() or UnitIsDeadOrGhost("player") or UnitCastingInfo("player") or UnitChannelInfo("player")
        or PlayerSpellsFrame and PlayerSpellsFrame:IsShown() then
        wait = true
        return ns.Later("talents", 10, ns.SpendTalents)
    end
    wait = nil
    local id, group = config()
    if not id or group ~= (ns.cdb.group or group) then return end -- the other set of talents is not ours
    if C_Traits.ConfigHasStagedChanges(id) or C_ClassTalents.GetStarterBuildActive and C_ClassTalents.GetStarterBuildActive() then return end
    local nodes, bySpell, points = read(id)
    if not nodes or points <= 0 then return end
    local bought, names, stuck = 0, {}, nil
    for _, s in ipairs(ns.BuildSteps(ns.BuildKey())) do
        local node = nodeOf(s, nodes, bySpell)
        for _ = node and (nodes[node].ranksPurchased or 0) or s.rank, s.rank - 1 do
            if bought >= points then break end
            -- A step the tree does not allow yet (points were spent elsewhere) waits, the next one goes on.
            if not C_Traits.PurchaseRank(id, node) then stuck = true break end
            nodes[node].ranksPurchased = (nodes[node].ranksPurchased or 0) + 1
            bought = bought + 1
            names[#names + 1] = C_Spell.GetSpellName and C_Spell.GetSpellName(s.spell) or tostring(s.spell)
        end
        if bought >= points then break end
    end
    if bought == 0 then
        if stuck and told ~= points then
            told = points
            ns.Print("не могу вложить очки талантов по билду: твои таланты от него отличаются")
        end
        return
    end
    if C_Traits.IsReadyForCommit and not C_Traits.IsReadyForCommit() or not C_ClassTalents.CommitConfig(nil) then
        C_Traits.RollbackConfig(id)
        tries = tries + 1
        return ns.Later("talents", 15, ns.SpendTalents)
    end
    local mine = { id = id, names = names }
    committing = mine
    C_Timer.After(30, function() if committing == mine then committing = nil end end)
end
ns.On("TRAIT_CONFIG_UPDATED", function(id)
    if committing and id == committing.id then
        ns.Print("изучены таланты: " .. table.concat(committing.names, ", "))
        committing, tries = nil, 0
        ns.Later("talents", 2, ns.SpendTalents)
    end
end)
ns.On("CONFIG_COMMIT_FAILED", function(id)
    if committing and id == committing.id then
        C_Traits.RollbackConfig(id)
        committing, tries = nil, tries + 1
        ns.Later("talents", 15, ns.SpendTalents)
    end
end)
local function soon(delay) return function() if not committing then ns.Later("talents", delay, ns.SpendTalents) end end end
ns.On("PLAYER_LEVEL_UP", function() tries = 0 soon(3)() end)
ns.On("PLAYER_ENTERING_WORLD", soon(5))
ns.On("TRAIT_TREE_CURRENCY_INFO_UPDATED", soon(3))
ns.On("PLAYER_REGEN_ENABLED", function() if wait then soon(2)() end end)
-- Points lie around and no build was chosen yet: said once a level.
ns.On("PLAYER_LEVEL_UP", function()
    ns.Later("points", 6, function()
        if ns.Auto.Mode("talents") ~= "off" or ns.cdb.auto.talents == "off" then return end
        local s, points = ns.NextTalent()
        if s and points > 0 then ns.Print("есть очки талантов. Могу тратить их сам: окно Pocket Helper, вкладка «Авто», «Таланты по билду»") end
    end)
end)
