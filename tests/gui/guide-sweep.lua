-- Does the plate ever grow past its place? Every step of every guide of the real Polestar, with the most goals and
-- the longest texts, at measured text widths: lua5.1 tests/gui/guide-sweep.lua <polestar checkout> [ru|en]
-- Text is measured a little wider than Fira Sans is, so the answer is on the safe side.
arg[2], arg[3] = "14", arg[2] or "ru"
local HGROOT = arg[0]:match("^(.*)/tests/gui/[^/]*$") .. "/PocketGUI/"
local real = io.open(HGROOT:gsub("PocketGUI/$", "") .. "tests/gui/guide-real.lua"):read("*a"):match("^(.-)\nlocal HGROOT")
local P = assert(loadstring(real .. "\nreturn Polestar"))(...)
-- a text's height from its width, size and most lines, as the game wraps it
local M = stub.Methods
local function ulen(s) local _, n = s:gsub("[^\128-\191]", "") return n end
function M:SetMaxLines(n) self.__most = n end
local width, font = M.SetWidth, M.SetFont
function M:SetWidth(w) self.__wide = w return width(self, w) end
function M:SetFont(f, size, ...) self.__size = size return font(self, f, size, ...) end
function M:SetWordWrap(on) self.__one = not on end
local function lines(s)
    local size, wide, n, line = s.__size or 12, s.__wide or 1e4, 1, 0
    for word in tostring(s:GetText() or ""):gmatch("%S+") do
        local w = ulen(word) * size * .58
        if line > 0 and line + size * .3 + w > wide then n, line = n + 1, w else line = line + (line > 0 and size * .3 or 0) + w end
        while line > wide do n, line = n + 1, line - wide end
    end
    return s.__one and 1 or s.__most and s.__most > 0 and math.min(n, s.__most) or n
end
function M:GetStringHeight() return lines(self) * ((self.__size or 12) + 2) end
function M:GetStringWidth() return ulen(tostring(self:GetText() or "")) * (self.__size or 12) * .58 end
local ns = {}
geterrorhandler = function() return function(e) print("ERR", e) end end
for _, f in ipairs({ "Locales/Locales", "Locales/en", "Locales/ru", "Core", "Style", "Places", "Map/Map", "Map/Menu", "Map/Friends", "Map/Auras", "Map/Quests", "Guide/Read", "Guide/Arrow", "Guide/Guide" }) do assert(loadfile(HGROOT .. f .. ".lua"))("PocketGUI", ns) end
PocketGUIDB = nil
stub.fire("ADDON_LOADED", "PocketGUI") stub.fire("PLAYER_LOGIN") stub.fire("PLAYER_ENTERING_WORLD") stub.advance(3)
local HG, G = ns.HG, ns.Guide
local E, view = P.Engine, P.Engine.GetStepView
-- where the plate stands on a 768 high screen, under the map: the fake client knows no places
local f = PocketGUIGuide
f.GetScale, f.GetTop, f.GetLeft = function() return 1 end, function() return 574 end, function() return 804 end
UIParent.GetWidth, UIParent.GetHeight = function() return 1024 end, function() return 768 end
UnitExists = function() return false end
local shown, asks -- the step made to look open, whatever this character may do
E.GetStepIndex = function() return shown and shown.index end
E.GetStepView = function() return shown end
E.GroupQuestion = function() if asks then return 1, "x", { text = "Сопровождение, около 12 мин; 1 из 3 попыток проваливается. По желанию: маршрут обходится без него." } end end
local guides, steps, most, over, tall = 0, 0, 0, 0, {}
local lost = 0
for _, h in ipairs(P.Guides.List()) do
    if P.Engine.SetGuide(h.id) and E.GetGuide() and E.GetGuide().id == h.id then
        guides = guides + 1
        for i = 1, E.GetStepCount() do
            local ok, v = pcall(view, i)
            if ok and v then
                for _, g in ipairs(v.goals) do if not g.folded and not g.header then g.status = "active" end end
                for _, set in ipairs({ { 3, false, false }, { 3, true, true }, { 5, true, true } }) do
                    local db = HG.DB("guide") db.goals, asks = set[1], set[2]
                    v.focus, v.current = 1, 1 shown = v
                    G.TestMenu(set[3]) G.Draw()
                    local y = PocketGUIGuide.used
                    if y > most then most = y tall = { h.id, i, set[1], y } end
                    if y > PocketGUIGuide.most then over = over + 1 end
                    local now for _, g in ipairs(G.View().goals) do now = now or g.now end if now and not G.GoalShown() then lost = lost + 1 end
                end
                steps = steps + 1
            end
        end
    end
end
print("guides", guides, "steps", steps, "tallest", most, "over its room:", over, "without its goal:", lost, unpack(tall))
