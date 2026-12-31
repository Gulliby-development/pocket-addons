-- The languages of every addon, from the top of the repository: lua5.1 tests/locales.lua
-- Each language has every text with the same placeholders, each text a file asks for is there, no text is left in the code.
GetLocale = GetLocale or function() return "enUS" end
local wrong, count = {}, 0
local function bad(...) wrong[#wrong + 1] = table.concat({ ... }, " ") end
local function marks(s) local n = {} for m in s:gsub("%%%%", ""):gmatch("%%[%d%.%$]*%a") do n[#n + 1] = m end return table.concat(n) end
local function lines(s) return select(2, s:gsub("\n", "")) end
-- signs the game's fonts lack; Chinese text has its own font
local SIGNS = { "\194\183", "\226\128\162", "\195\151", "\226\128\166", "\226\134\146", "\226\137\136", "\226\150\160" }

local function compare(dir, tag, en, mine, path)
    for k, v in pairs(en) do
        local m, name = mine and mine[k], path .. tostring(k)
        if type(v) == "table" then compare(dir, tag, v, m, name .. ".")
        else
            count = count + 1
            if type(m) ~= "string" or m == "" then bad(dir, tag, name, "is missing")
            elseif marks(m) ~= marks(v) then bad(dir, tag, name, "has other placeholders")
            elseif lines(m) ~= lines(v) then bad(dir, tag, name, "has other lines") end
            for _, s in ipairs(tag ~= "zh" and m and SIGNS or {}) do if m:find(s, 1, true) then bad(dir, tag, name, "has a sign the fonts lack") end end
        end
    end
    for k in pairs(mine or {}) do if en[k] == nil then bad(dir, tag, path .. tostring(k), "is not in English") end end
end

for _, dir in ipairs({ "PocketGUI", "PocketHelper", "PocketNeats", "PocketCombat" }) do
    local ns = { allTexts = true }
    assert(loadfile(dir .. "/Locales/Locales.lua"))(dir, ns)
    for _, tag in ipairs(ns.TAGS) do
        local file = dir .. "/Locales/" .. tag .. ".lua"
        assert(loadfile(file))(dir, ns)
        local seen, part = {}, "" -- a text given twice: the first one is lost without an error
        for line in io.lines(file) do
            local p = line:match("^    ([%w_]+) = {$")
            if p then seen, part = {}, p .. "." end
            for k in line:gsub('\\"', ""):gsub('"[^"]*"', '""'):gmatch('([%w_]+) = ""') do
                if seen[k] then bad(dir, tag, part .. k, "is given twice") end
                seen[k] = true
            end
        end
    end
    local en = ns.T.en
    for _, tag in ipairs(ns.TAGS) do if tag ~= "en" then compare(dir, tag, en, ns.T[tag], "") end end
    -- the code
    local h = io.popen('find ' .. dir .. ' -name "*.lua" -not -path "*/Locales/*"')
    for file in h:lines() do
        local s = {}
        for line in io.lines(file) do if not line:match("^%s*%-%-") then s[#s + 1] = line end end
        local code = table.concat(s, "\n")
        local part = code:match('HG%.Texts%("([%w_]+)"%)') or file:match("^PocketGUI/(%w+)/") -- its folder's
        local copied = file:find("/Farm/") or file:find("/Gather/") and not file:find("Host.lua", 1, true) or file:find("/Engine/") -- texts of their own
        local texts = dir ~= "PocketGUI" and (copied and setmetatable({}, { __index = function() return true end }) or en) or en[(part or ""):lower()]
        for k in code:gmatch("[^%w_%.]L%.([%w_]+)") do if not (texts and texts[k]) then bad(file, k, "has no text") end end
        for i, line in ipairs(s) do
            local bare = line:gsub("%s%-%-%s.*$", "")
            if bare:find("[\208\209]") and not file:find("Nodes.lua", 1, true) and not file:find("/Engine/") and not file:find("/%u%l+/Texts.lua") then bad(file, "has a text of its own:", (bare:gsub("^%s+", "")):sub(1, 60)) end
        end
    end
    h:close()
end
if #wrong > 0 then print(table.concat(wrong, "\n", 1, math.min(#wrong, 60))) print(#wrong .. " wrong") os.exit(1) end
print(count .. " texts in eight languages")
