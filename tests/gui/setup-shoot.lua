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
W.addons.EllesmereUI, W.addons.HandheldTakko = true, true
U.Wizard.Open() save("wizard") U.Wizard.Peek():Hide()
W.addons.EllesmereUI, W.addons.HandheldTakko = nil, nil
U.DB().done = true
local function put(key, x, y, w, h) -- another addon's plate
    local p = { x, y, 1, false }
    PocketGUI.Place{ key = key, addon = "Pocket Neats", title = key, scale = function() return p[3] end, moved = function() return p[4] end,
        box = function() return p[1], p[2], w * p[3], h * p[3] end, move = function(a, b, s) p[1], p[2], p[3], p[4] = a, b, s or p[3], true end, reset = function() p = { x, y, 1, false } end }
end
put("Farm", UIParent:GetWidth() / 2 + 210, 728, 150, 36) put("Meter", 12, 12, 260, 90)
U.OpenWindow() save("window-home") -- the layout is not in use yet
U.ApplyLayout() HG.Move("xp", "BOTTOM", 0, 40) U.Layout.Move("target", "BOTTOM", 262, 120)
U.OpenWindow() save("window-own") U.View.Press("x") save("window-ask")
for _, k in ipairs({ "parts", "more" }) do U.OpenWindow(k) save("window-" .. k) end
for _, k in ipairs({ "bars", "chat", "map", "guide", "plates", "padhints" }) do if HG.parts[k] then U.OpenWindow("parts") U.View.Part(HG.parts[k]) save("part-" .. k) end end
U.OpenWindow("more") U.View.Text(true) save("window-export")
U.View.Peek():Hide() W.Run(1) save("strip")
U.Editor.Open()
local ui, items, at = U.Editor.Peek()
local function press(k) ui:GetScript("OnGamePadButtonDown")(ui, k) ui:GetScript("OnGamePadButtonUp")(ui, k) end
local function go(key) for _ = 1, #items do ui, items, at = U.Editor.Peek() if items[at].key == key then return end press("PADRSHOULDER") end end
go("target") save("editor") press("PADDRIGHT") press("PADDLEFT") press("PADDDOWN") save("editor-moved") press("PAD2") save("editor-ask") press("PAD2")
U.Editor.Open() go("xp") save("editor-low")
for _, e in ipairs(W.errors) do say(e:sub(1, 500)) end
