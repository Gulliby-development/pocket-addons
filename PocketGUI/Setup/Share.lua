-- Export and import: the settings of our parts and the places, as one line. The line is only ever read, never run.
local _, ns = ...
local HG, U = ns.HG, ns.Setup
local X = {}
U.Share = X
local HEAD, MAX, NODES, DEEP, TEXT = "HG1:", 60000, 3000, 8, 400

-- t{key value ...} table, n<number>; s<text>; b1 b0. A text keeps only plain signs, the rest as %XX.
local function write(v, out)
    local kind = type(v)
    if kind == "number" and HG.Num(v) then out[#out + 1] = "n" .. string.format("%.6g", v) .. ";"
    elseif kind == "boolean" then out[#out + 1] = v and "b1" or "b0"
    elseif kind == "string" then
        out[#out + 1] = "s" .. v:gsub("[^%w_ %-]", function(c) return ("%%%02X"):format(c:byte()) end) .. ";"
    elseif kind == "table" then
        out[#out + 1] = "t{"
        local keys = {}
        for k, x in pairs(v) do
            local tk, tx = type(k), type(x)
            if (tk == "string" or tk == "number") and (tx == "number" and HG.Num(x) or tx == "boolean" or tx == "string" or tx == "table") then keys[#keys + 1] = k end
        end
        table.sort(keys, function(a, b) if type(a) == type(b) then return a < b end return type(a) == "number" end)
        for _, k in ipairs(keys) do write(k, out) write(v[k], out) end
        out[#out + 1] = "}"
    end
end
function X.Write(v) local out = {} write(v, out) return HEAD .. table.concat(out) end

-- The value, or nil when the line is not ours, broken or too big
function X.Read(line)
    line = type(line) == "string" and line:gsub("[\r\n\t]", ""):match("^%s*(.-)%s*$") or ""
    if #line > MAX or line:sub(1, #HEAD) ~= HEAD then return end
    local at, nodes = #HEAD + 1, 0
    local bad = {}
    local function read(deep)
        nodes = nodes + 1
        if nodes > NODES or deep > DEEP then error(bad) end
        local kind = line:sub(at, at)
        at = at + 1
        if kind == "n" or kind == "s" then
            local stop = line:find(";", at, true) or error(bad)
            local text = line:sub(at, stop - 1)
            at = stop + 1
            if kind == "n" then return HG.Num(tonumber(text)) or error(bad) end
            text = text:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)
            if #text > TEXT then error(bad) end
            return text
        elseif kind == "b" then
            local v = line:sub(at, at)
            at = at + 1
            if v ~= "0" and v ~= "1" then error(bad) end
            return v == "1"
        elseif kind == "t" and line:sub(at, at) == "{" then
            at = at + 1
            local t = {}
            while line:sub(at, at) ~= "}" do
                local k = read(deep + 1)
                if type(k) ~= "string" and type(k) ~= "number" then error(bad) end
                t[k] = read(deep + 1)
            end
            at = at + 1
            return t
        end
        error(bad)
    end
    local ok, v = pcall(read, 1)
    if ok and type(v) == "table" and at == #line + 1 then return v end
end

-- Only what the defaults know, of the same kind. A table without defaults inside is a list of the player's.
local function pick(from, defaults)
    local out = {}
    for k, d in pairs(defaults) do
        local v = type(from) == "table" and from[k]
        if v ~= nil and type(v) == type(d) then
            if type(d) ~= "table" then out[k] = v
            elseif next(d) == nil then out[k] = U.Copy(v)
            else out[k] = pick(v, d) end
        end
    end
    return out
end
local POINTS = { CENTER = 1, TOP = 1, BOTTOM = 1, LEFT = 1, RIGHT = 1, TOPLEFT = 1, TOPRIGHT = 1, BOTTOMLEFT = 1, BOTTOMRIGHT = 1 }
local function places(all)
    local out = {}
    for _, shape in ipairs({ "4x3", "16x9", "tight" }) do
        for key, p in pairs(type(all) == "table" and type(all[shape]) == "table" and all[shape] or {}) do
            if type(key) == "string" and type(p) == "table" and POINTS[p.point] and HG.Num(p.x) and HG.Num(p.y)
                and math.abs(p.x) < 4000 and math.abs(p.y) < 4000 then
                out[shape] = out[shape] or {}
                out[shape][key] = { point = p.point, x = p.x, y = p.y, scale = HG.Clamp(HG.Num(p.scale) or 1, .5, 2) }
            end
        end
    end
    return out
end

function X.Export()
    local t = { parts = {}, places = places(HG.db.places), game = places(U.DB().game), tight = HG.db.tight == true }
    for _, p in ipairs(HG.order) do
        local db = HG.DB(p.key)
        t.parts[p.key] = pick(db, p.defaults)
        t.parts[p.key].on = db.on and true or false
    end
    return X.Write(t)
end

local function lay(db, new)
    for k, v in pairs(new) do
        if type(v) == "table" and type(db[k]) == "table" and next(db[k]) ~= nil and next(v) ~= nil then lay(db[k], v) else db[k] = v end
    end
end
-- Lays the line over the settings; true, or false and why ("fight", "line"). The caller reloads the UI.
function X.Import(line)
    if HG.InCombat() then return false, "fight" end
    local t = X.Read(line)
    if not t or type(t.parts) ~= "table" then return false, "line" end
    for _, p in ipairs(HG.order) do
        local from, db = t.parts[p.key], HG.DB(p.key)
        if type(from) == "table" then
            lay(db, pick(from, p.defaults))
            if type(from.on) == "boolean" then db.on = from.on end
        end
    end
    HG.db.tight = t.tight == true or nil
    HG.db.plain = nil -- the places that came are shown
    for shape, list in pairs(places(t.places)) do HG.db.places[shape] = list end
    local db = U.DB()
    for shape, list in pairs(places(t.game)) do db.game[shape] = list end
    -- the game's frames follow at once where our layout is the active one
    local state = U.Layout.State()
    if state == "on" or state == "old" then db.dirty = true U.Layout.Apply() end
    return true
end
