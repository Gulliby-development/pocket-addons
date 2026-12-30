-- Two squares over the creature's plate in the lower right corner: the camera nearer and farther, once with a tap, on and
-- on while a finger stays. The step and the times of the hold are those of ZoomPad by bizzal70, MIT (LICENSES.txt).
-- While ours show, the pad of ZoomPad steps back; its settings stay as they are.
local _, ns = ...
local HG = ns.HG
local S = HG.S
local L = HG.Texts("zoom")
local STEP, DELAY, EVERY = 2, .35, .08 -- yards at once; seconds until a held finger repeats, and from then on
local SIZE, GAP, LONG, THICK = 44, 2, 18, 3
local f, theirs, taken

local function running() return HG.parts.zoom.running end
local function zoom(near)
    local go = near and CameraZoomIn or CameraZoomOut
    if go then HG.Safe(go, STEP) end
end
local function release(b) b.held, b.many = nil, nil b.press:Hide() end
local function bar(b, w, h)
    local t = b:CreateTexture(nil, "OVERLAY")
    t:SetColorTexture(unpack(S.TEXT)) t:SetSize(w, h) t:SetPoint("CENTER")
end
local function button(near, x)
    local b = CreateFrame("Button", nil, f)
    b:SetSize(SIZE, SIZE) b:SetPoint("TOPLEFT", x, 0)
    S.Flat(b, .5)
    bar(b, LONG, THICK)
    if near then bar(b, THICK, LONG) end
    b.press = b:CreateTexture(nil, "ARTWORK") b.press:SetAllPoints() b.press:SetColorTexture(1, 1, 1, .1) b.press:Hide()
    b:SetScript("OnMouseDown", function(_, key)
        if key and key ~= "LeftButton" then return end
        b.held, b.many = DELAY, false b.press:Show()
    end)
    b:SetScript("OnMouseUp", function()
        if b.held and not b.many then zoom(near) end
        release(b)
    end)
    b:SetScript("OnHide", release)
    b:SetScript("OnUpdate", function(_, dt)
        if not b.held then return end
        b.held = b.held - dt
        if b.held > 0 then return end
        b.held, b.many = EVERY, true -- one step a frame at most, also after a frame that took long
        zoom(near)
    end)
    return b
end
local function build()
    f = CreateFrame("Frame", "PocketGUIZoom", UIParent)
    f:SetSize(SIZE * 2 + GAP, SIZE) f:SetFrameStrata("MEDIUM")
    f.out, f.near = button(false, 0), button(true, SIZE + GAP)
    -- the plate under them grows up to 709 at most: they stand on that line, at the edge, and never have to move
    HG.Place{ key = "zoom", title = L.TITLE, part = "zoom", frame = f, x = 934, y = 665, w = SIZE * 2 + GAP, h = SIZE, at = "BOTTOMRIGHT",
        icon = "Interface\\Icons\\INV_Misc_Spyglass_02" }
end
local function stepBack()
    if not running() then return end
    local pad = ZoomPadFrame
    if type(pad) ~= "table" or not pad.HookScript then return end
    if pad ~= theirs then
        theirs = pad
        pad:HookScript("OnShow", function(self) if running() then taken = true self:Hide() end end)
    end
    if pad:IsShown() then taken = true pad:Hide() end
end
HG.On("PLAYER_ENTERING_WORLD", stepBack, "zoom")
HG.Part{ key = "zoom", title = L.TITLE, defaults = {},
    enable = function()
        if not f then build() end
        f:Show()
        stepBack()
    end,
    disable = function()
        if f then f:Hide() end
        if taken and theirs and not (type(ZoomPadDB) == "table" and ZoomPadDB.shown == false) then theirs:Show() end
        taken = nil
    end }
