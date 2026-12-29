-- Writes PocketHelper/Builds.lua. Run from the top of the repository:
--   lua5.1 tools/helper/talents/build.lua <Talents-4Everyone checkout> <routes.json>
-- routes.json, kept outside this repository: the published levelling orders of all 27 specs (each names its guide), as collected in
-- raynna/raynnatalentguide. The talents themselves (node, spell, ranks, rows) come from
-- J-Groove/Talents-4Everyone, Apache-2.0. Every step is checked against the rules of the tree.
local function json(s)
    local i = 1
    local function ws() i = s:find("%S", i) end
    local val
    function val()
        ws()
        local c = s:sub(i, i)
        if c == "{" or c == "[" then
            local t, close = {}, c == "{" and "}" or "]"
            i = i + 1 ws()
            while s:sub(i, i) ~= close do
                if c == "{" then local k = val() ws() i = i + 1 t[k] = val() else t[#t + 1] = val() end
                ws() if s:sub(i, i) == "," then i = i + 1 end ws()
            end
            i = i + 1 return t
        elseif c == '"' then local e = s:find('"', i + 1, true) local v = s:sub(i + 1, e - 1) i = e + 1 return v
        end
        local v = s:match("^[%w%.%-]+", i) i = i + #v return tonumber(v) or v == "true"
    end
    return val()
end
local h = assert(io.open(arg[2])) local routes = json(h:read("*a")) h:close()
local T = {} local chunk = assert(loadfile(arg[1] .. "/Data.lua")) setfenv(chunk, {}) chunk("x", T)
local TREE = { ["Feral Combat"] = "Feral Combat" }
local KEY = { ["DRUID_FERAL COMBAT"] = "DRUID_FERALDPS", ["HUNTER_BEAST MASTERY"] = "HUNTER_BEASTMASTERY" }
local out, bad = {}, 0
for _, r in ipairs(routes) do
    local class
    for _, c in pairs(T.Data.classes) do if c.name:upper() == r.class then class = c end end
    local rank, spent, steps, total = {}, {}, {}, 0
    local function find(name)
        for t, tree in ipairs(class) do for i, x in ipairs(tree.talents) do if x.name == name then return t, i, x, tree.nodes[i] end end end
    end
    for n, c in ipairs(r.chunks) do
        local t, i, x, node = find(c.name)
        if not t then print("MISSING", r.class, r.spec, c.name) bad = bad + 1
        else
            local key = t * 100 + i
            if c.max ~= x.ranks or c.rank > x.ranks then print("RANKS", r.class, r.spec, c.name, c.rank, c.max, x.ranks) bad = bad + 1 end
            for _ = (rank[key] or 0) + 1, math.min(c.rank, x.ranks) do
                local above = 0
                for j, y in ipairs(class[t].talents) do if y.row < x.row then above = above + (rank[t * 100 + j] or 0) end end
                if above < (x.row - 1) * 5 then print("ROW", r.class, r.spec, n, c.name, above) bad = bad + 1 end
                if x.req and (rank[t * 100 + x.req.index] or 0) < x.req.rank then print("REQ", r.class, r.spec, n, c.name) bad = bad + 1 end
                rank[key], total = (rank[key] or 0) + 1, total + 1
            end
            steps[#steps + 1] = ("%d:%d:%d"):format(node, x.spell or 0, c.rank)
        end
    end
    local key = r.class .. "_" .. r.spec:upper() key = KEY[key] or key
    if total ~= 51 then print("TOTAL", key, total) end
    out[#out + 1] = ('    %s = "%s", -- %s'):format(key, table.concat(steps, " "), r.url)
end
table.sort(out)
local f = io.open("PocketHelper/Builds.lua", "w")
f:write("local _, ns = ...\n-- Made by tools/helper/talents/build.lua, do not edit. Levelling orders: talent node, spell, rank to reach.\n",
    "-- Each order is the published guide named at its end; the talents are from Talents-4Everyone (Apache-2.0).\nns.Builds = {\n",
    table.concat(out, "\n"), "\n}\nns.Builds.DRUID_FERALTANK = ns.Builds.DRUID_FERALDPS\n")
f:close() print("bad", bad)
