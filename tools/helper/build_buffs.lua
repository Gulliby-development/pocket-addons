-- Writes PocketHelper/BuffData.lua from Gulli Buff Advisor. Run from the top of the repository:
--   lua5.1 tools/helper/build_buffs.lua ../gulli-toolkit
-- Its data is that of Forever Buff Advisor, Copyright (c) 2026 Grimnix, MIT (LICENSES.txt).
local ns = {}
assert(loadfile(arg[1] .. "/Gulli-BuffAdvisor/Data.lua"))("x", ns)
local D = ns.DataLoad() or ns.D
local CAT = { elixir = "elixir", scroll = "elixir", firewater = "elixir", familiar = "elixir", food = "food", weapon = "weapon", misc = "elixir",
    flask = "flask", drink = "drink", blasted = "blasted", chili = "chili", rune = "rune", bomb = "bomb" }
local out = {}
for id, it in pairs(D.items) do
    local cat, r = CAT[it.slot], it.restores
    if it.slot == "potion" and it.kind == "restore" and r then
        -- the discolored ones heal twice as much and take a part of it back
        cat = r.health and r.mana and "rejuv" or r.mana and "mana" or it.name:find("Discolored", 1, true) and "sick" or "health"
    elseif it.slot == "potion" and it.kind == "combat" then cat = "fight" elseif it.kind == "rage" then cat = "rage" end
    if it.kind == "bandage" then cat = "bandage" end
    if it.own then cat = nil end -- a rogue brews the poisons
    if cat then
        local s, keys = {}, {}
        for k in pairs(it.stats or {}) do keys[#keys + 1] = k end
        table.sort(keys)
        for _, k in ipairs(keys) do s[#s + 1] = k .. "=" .. it.stats[k] end
        if cat == "health" or cat == "sick" or cat == "mana" then s[1] = "RESTORE=" .. (r.health or r.mana) end
        if cat == "rejuv" then s[1] = "RESTORE=" .. r.health end
        if cat == "rune" then s[1] = "RESTORE=" .. (r.mana or r.energy or r.health) end
        if cat == "bomb" then s[1] = "DAMAGE=" .. it.damage end
        if cat == "bandage" then s[1] = "RESTORE=" .. it.heals end
        if #s > 0 or cat == "chili" or cat == "rage" then
            local extra = {}
            if it.dur then extra[#extra + 1] = "dur=" .. it.dur end
            if it.slot == "familiar" then extra[#extra + 1] = 'group="FAMILIAR"' elseif it.group and cat == "elixir" then extra[#extra + 1] = ('group="%s"'):format(it.group) end
            for _, k in ipairs({ "fits", "class" }) do if it[k] then extra[#extra + 1] = ('%s="%s"'):format(k, it[k]) end end
            if cat == "rune" then extra[#extra + 1] = ('res="%s"'):format(r.mana and "mana" or r.energy and "energy" or "health") end
            if it.eng then extra[#extra + 1] = "eng=" .. it.eng end
            if cat == "weapon" and it.name:find(" Oil$") then extra[#extra + 1] = "uses=5" end -- an oil has charges
            if it.zone then extra[#extra + 1] = "zone=true" end
            if it.skill then extra[#extra + 1] = "skill=" .. it.skill end
            if it.slot == "firewater" or it.melee or cat == "chili" then extra[#extra + 1] = "melee=true" end
            out[#out + 1] = { id = id, line = ('    [%d] = { "%s", %d, { %s }%s }, -- %s'):format(id, cat, it.level or 0, table.concat(s, ", "),
                #extra > 0 and ", " .. table.concat(extra, ", ") or "", it.name) }
        end
    end
end
table.sort(out, function(a, b) return a.id < b.id end)
local f = io.open("PocketHelper/BuffData.lua", "w")
f:write("local _, ns = ...\n-- Made by tools/helper/build_buffs.lua, do not edit. Item id -> kind, level, what it gives.\n",
    "-- From Forever Buff Advisor, Copyright (c) 2026 Grimnix, MIT (LICENSES.txt), by way of Gulli Buff Advisor.\nns.BuffItems = {\n")
for _, r in ipairs(out) do f:write(r.line, "\n") end
f:write("}\n") f:close() print(#out .. " items")
