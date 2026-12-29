-- Our own look for Polestar's arrow: a chevron that turns green when you walk the right way, the distance big, the name
-- under it. Polestar (GPL-3.0) goes on finding the way: its arrow stays where it is, only see-through, and we ask it for
-- the angle (Nav.Sample) and read the words it has written. A version without one of these keeps its own arrow.
local _, ns = ...
local HG, G = ns.HG, ns.Guide
local S = HG.S
local f, on, theirs, ours = nil, false, nil, false
local at, words, goal = 0, 0, nil
local PI = math.pi

local function nav() local P = G.P() local N = P and P.Nav return type(N) == "table" and type(N.arrow) == "table" and N or nil end
local function ready()
    local N = nav()
    local A = N and N.arrow
    return A and type(N.Sample) == "function" and type(A.frame) == "table" and type(A.skinParts) == "table" and type(A.skinParts.distance) == "table" and N or nil
end
-- green ahead, gold to the side, a soft red behind
function G.ArrowColor(angle)
    local t = math.min(1, math.abs(angle) / PI)
    local a, b, k = { .5, .86, .4 }, S.GOLD, t * 2
    if t > .5 then a, b, k = S.GOLD, { .9, .42, .32 }, t * 2 - 1 end
    return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k
end
local function text(part)
    if type(part) ~= "table" or not part.GetText or not part:IsShown() then return end
    return G.Clean(part:GetText())
end
local function read(N)
    local p = N.arrow.skinParts
    local far, name, time = text(p.distance), text(p.label), text(p.eta)
    f.far:SetText(far or "")
    f.time:SetText(time and #time < 16 and time or "")
    f.name:SetText(name or "")
    -- the distance and the time stand side by side, together in the middle
    local w = HG.Num(f.time:GetStringWidth()) or 0
    f.far:ClearAllPoints() f.far:SetPoint("TOP", f.pic, "BOTTOM", w > 0 and -(w + 8) / 2 or 0, 2)
end
local function turn(N)
    local ok, state, _, angle = pcall(N.Sample)
    angle = ok and HG.Num(angle) or nil
    if state == "arrived" or state == "search" then angle = nil end
    goal = angle
    f.pic:SetShown(angle ~= nil)
end
local function tick(_, sec)
    local N = ready()
    if not N then f:Hide() return end
    at, words = at + sec, words + sec
    if at >= .06 then at = 0 turn(N) end
    if words >= .2 then words = 0 read(N) end
    if not goal then f.angle = nil return end
    -- it glides, never jumps
    local now = f.angle or goal
    local gap = (goal - now + PI) % (2 * PI) - PI
    f.angle = now + gap * math.min(1, sec * 12)
    f.pic:SetRotation(f.angle)
    f.pic:SetVertexColor(G.ArrowColor((f.angle + PI) % (2 * PI) - PI))
end
local function build()
    f = CreateFrame("Frame", "PocketGUIArrow", UIParent)
    f:SetSize(220, 96) f:SetFrameStrata("LOW")
    f.pic = f:CreateTexture(nil, "ARTWORK")
    f.pic:SetTexture(S.MEDIA .. "Arrow") f.pic:SetSize(50, 50) f.pic:SetPoint("TOP")
    f.far = S.Text(f, 18, S.TEXT, true) S.Font(f.far, 18, true, "OUTLINE")
    f.time = S.Text(f, 14, S.MUTED, true) S.Font(f.time, 14, true, "OUTLINE")
    f.time:SetPoint("LEFT", f.far, "RIGHT", 8, -1)
    f.name = S.Text(f, 14, S.GOLD, true) S.Font(f.name, 14, true, "OUTLINE")
    f.name:SetPoint("TOP", f.pic, "BOTTOM", 0, -20) f.name:SetWidth(220) f.name:SetMaxLines(2) f.name:SetJustifyH("CENTER")
    f:SetScript("OnUpdate", tick)
end
local function see(alpha) ours = true theirs:SetAlpha(alpha) ours = false end
local function follow()
    if not (f and theirs) then return end
    f:SetShown(on and theirs:IsShown() and ready() ~= nil)
    if f:IsShown() then at, words = 1, 1 tick(nil, 0) end
end
function G.ArrowLook(want)
    local N = ready()
    on = want and N ~= nil
    if not N then return end
    if on and not theirs then
        theirs = N.arrow.frame
        if not f then build() end
        f:SetPoint("TOP", theirs, "TOP")
        hooksecurefunc(theirs, "SetAlpha", function() if on and not ours then see(0) end end) -- it fades by itself
        theirs:HookScript("OnShow", follow)
        theirs:HookScript("OnHide", follow)
    end
    if theirs then see(on and 0 or 1) follow() end
end
