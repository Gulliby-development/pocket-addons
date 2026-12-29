-- Pictures of the setup windows: cd gulli-toolkit; lua5.1 <repo>/tests/gui/setup-shoot.lua <repo> <out folder> [wide]
local OUT
ROOT, OUT = arg[1], arg[2]
local R = dofile("tools/preview/frames.lua")
local W = dofile(ROOT .. "/tests/gui/wow.lua")
R.Install(W) R.Reset(arg[3] and 1365 or 1024, 768) UIParent = R.UIParent
rawset(UIParent, "GetEffectiveScale", function() return 1 end)
local make = CreateFrame
CreateFrame = function(k, n, p, t)
    local f = make(k, n, p, t)
    local cfs = f.CreateFontString
    rawset(f, "CreateFontString", function(self, a, b) local s = cfs(self, a, b) s:SetFont("Fonts\\FRIZQT__.TTF", 12, "") return s end)
    return f
end
local fake = {}
local src = io.open(ROOT .. "/tests/gui/parts/setup.lua"):read("*a"):match("^(.-)\ntest%(")
local editMode = assert(loadstring(src .. "\nreturn editMode"))(W, function() end, function() end)
local out = io.stderr
local function say(...) out:write(table.concat({ ... }, " "), "\n") end
local function save(name)
    local h = io.open(OUT .. "/" .. name .. ".html", "w") h:write(R.Html(UIParent, 0)) h:close()
    for _, o in ipairs(R.Overlaps(UIParent)) do say(name, "overlap", tostring(o[1]), tostring(o[2])) end
    for _, t in ipairs(R.Outside(UIParent)) do say(name, "outside", tostring(t)) end
    for _, t in ipairs(R.Cut(UIParent)) do say(name, "cut", tostring(t[1]), tostring(t[2]), tostring(t[3])) end
end
editMode()
local ns
local HG = W.Load({ v = 1 }, function(n) ns = n end)
local U = ns.Setup
W.Run(5)
for i = 1, 5 do local ok, e = pcall(U.Wizard.Open, i) if ok then save("wizard" .. i) else say("wizard", i, e) end end
for _, k in ipairs({ "parts", "screen", "share" }) do U.OpenWindow(k) save("window-" .. k) end
for _, k in ipairs({ "bars", "chat", "map", "guide", "plates", "padhints" }) do if HG.parts[k] then U.OpenWindow("parts") U.View.Part(HG.parts[k]) save("part-" .. k) end end
U.OpenWindow("share") U.View.Text(true) save("window-export")
PocketGUI.Place{ key = "neats", addon = "Pocket Neats", title = "Фарм", box = function() return 24, 330, 150, 60 end, move = function() end }
    U.Editor.Open() save("editor")
local ui = U.Editor.Peek()
local function press(k) ui:GetScript("OnGamePadButtonDown")(ui, k) ui:GetScript("OnGamePadButtonUp")(ui, k) end
press("PADRSHOULDER") press("PADDRIGHT") press("PADDRIGHT") save("editor-moved")
for _, e in ipairs(W.errors) do say(e:sub(1, 500)) end
