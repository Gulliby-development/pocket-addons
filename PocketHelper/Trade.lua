local _, ns = ...
-- A column beside the trade window: a press puts a worn thing into "will not be traded", so the
-- other player can enchant it without the character window.

local T = {}
ns.Trade = T
local PLACE = 7 -- "will not be traded"
local SLOTS = { 16, 17, 18, 5, 15, 9, 10, 8, 7 } -- what enchants, scopes and armour kits go on
local SIZE, GAP, HEAD = 42, 3, 34

local column
local picked       -- the slot whose thing was pressed last
local off = {}     -- slot -> item id: taken into the bags by us, goes back on after the trade
local turn = 0     -- a newer press ends the waiting of an older one

local function placed()
    local name, _, _, _, _, _, _, id = GetTradePlayerItemInfo(PLACE)
    if name == nil then return nil end
    return true, id
end
local function wornId(slot) return GetInventoryItemID("player", slot) end
local function clear() if CursorHasItem() then ClearCursor() end end

-- What the column shows: slot, icon.
function T.List()
    local out = {}
    for _, slot in ipairs(SLOTS) do
        local id = off[slot] or wornId(slot)
        if id then
            local _, _, _, loc, icon = C_Item.GetItemInfoInstant(id)
            if loc ~= "INVTYPE_RELIC" then out[#out + 1] = { slot = slot, id = id, icon = icon } end
        end
    end
    return out
end
function T.Picked()
    local there, id = placed()
    if there and picked and (id == nil or id == (off[picked] or wornId(picked))) then return picked end
end

local function findInBags(id)
    for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5 do
        for s = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local it = C_Container.GetContainerItemInfo(bag, s)
            if it and it.itemID == id and not it.isLocked then return bag, s, it.hyperlink end
        end
    end
end
local function emptyPlace()
    for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5 do
        local n, family = C_Container.GetContainerNumFreeSlots(bag)
        if (n or 0) > 0 and (family or 0) == 0 then
            for s = 1, C_Container.GetContainerNumSlots(bag) do
                if not C_Container.GetContainerItemInfo(bag, s) then return bag, s end
            end
        end
    end
end
local function fromBag(slot)
    local bag, s = findInBags(off[slot])
    if not bag then return false end
    clear()
    C_Container.PickupContainerItem(bag, s)
    ClickTradeButton(PLACE)
    clear()
    return true
end
-- The way round, for when the game does not take a thing that is worn.
local function throughBags(slot, mine)
    local id = wornId(slot)
    if not id or InCombatLockdown() then return end
    local bag, s = emptyPlace()
    if not bag then return ns.Print("игра не берёт надетую вещь в трейд, а в сумках нет места, чтобы её снять") end
    off[slot] = id
    clear()
    PickupInventoryItem(slot)
    C_Container.PickupContainerItem(bag, s)
    clear()
    local function wait(left)
        if turn ~= mine or not ns.atTrade then return end
        if fromBag(slot) then return end
        if left > 0 then return C_Timer.After(.3, function() wait(left - 1) end) end
        if wornId(slot) then off[slot] = nil end
        ns.Print("не вышло положить вещь в трейд")
    end
    C_Timer.After(.3, function() wait(8) end)
end

function T.Put(slot)
    if not ns.atTrade then return end
    if CursorHasItem() then return ns.Print("сначала положи вещь, которую держит курсор") end
    turn = turn + 1
    local mine = turn
    if T.Picked() == slot then -- a second press takes it out
        picked = nil
        ClickTradeButton(PLACE)
        clear()
        return T.Draw()
    end
    picked = slot
    if off[slot] then
        fromBag(slot)
    else
        if not wornId(slot) then return end
        PickupInventoryItem(slot)
        ClickTradeButton(PLACE)
        clear()
        C_Timer.After(.8, function()
            if turn == mine and ns.atTrade and T.Picked() ~= slot then throughBags(slot, mine) end
        end)
    end
    T.Draw()
end
-- The key: the weapon first, then the next worn thing at each press.
function PocketHelper_Enchant()
    if not ns.atTrade then return ns.Print("сначала открой трейд") end
    local list = T.List()
    if #list == 0 then return end
    local at, now = 0, T.Picked()
    for i, v in ipairs(list) do if v.slot == now then at = i end end
    T.Put(list[at % #list + 1].slot)
end
BINDING_NAME_POCKETHELPER_ENCHANT = "Трейд: надетую вещь под зачарование"

---- The column --------------------------------------------------------------------------------------
local function icon(i)
    local b = CreateFrame("Button", nil, column)
    b:SetSize(SIZE, SIZE)
    b:SetPoint("TOP", 0, -HEAD - (i - 1) * (SIZE + GAP))
    b.edge = b:CreateTexture(nil, "BACKGROUND")
    b.edge:SetAllPoints()
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 3, -3)
    b.icon:SetPoint("BOTTOMRIGHT", -3, 3)
    b.icon:SetTexCoord(.08, .92, .08, .92)
    b:SetScript("OnClick", function(self) T.Put(self.slot) end)
    b:SetScript("OnEnter", function(self)
        if off[self.slot] then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetInventoryItem("player", self.slot)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end
local function build()
    column = CreateFrame("Frame", "PocketHelperTrade", UIParent)
    column:SetFrameStrata("HIGH")
    column:SetClampedToScreen(true)
    column:EnableMouse(true)
    column.icons = {}
    ns.Places.Look(column)
    local head = column:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    head:SetPoint("TOP", 0, -5)
    head:SetText("Под\nчары")
end
function T.Draw()
    local list = ns.atTrade and ns.Does("trade") and T.List() or {}
    if #list == 0 then if column then column:Hide() end return end
    if not column then build() end
    local now = T.Picked()
    for i, v in ipairs(list) do
        local b = column.icons[i] or icon(i)
        column.icons[i] = b
        b.slot = v.slot
        b.icon:SetTexture(v.icon)
        if v.slot == now then b.edge:SetColorTexture(1, .82, 0, 1) else b.edge:SetColorTexture(0, 0, 0, .8) end
        b:Show()
    end
    for i = #list + 1, #column.icons do column.icons[i]:Hide() end
    column:SetSize(SIZE + 12, HEAD + #list * (SIZE + GAP) + 4)
    column:ClearAllPoints()
    if TradeFrame then
        column:SetScale(TradeFrame:GetEffectiveScale() / UIParent:GetEffectiveScale())
        column:SetPoint("TOPLEFT", TradeFrame, "TOPRIGHT", 4, 0)
    else
        column:SetPoint("LEFT", UIParent, "LEFT", 360, 0)
    end
    column:Show()
end

---- After the trade: what we took off goes back on ----------------------------------------------------
local function back(left)
    if ns.atTrade then return end
    if InCombatLockdown() then return end -- PLAYER_REGEN_ENABLED asks again
    local waits
    for slot, id in pairs(off) do
        if wornId(slot) then
            off[slot] = nil
        else
            local bag, _, link = findInBags(id)
            if bag and not CursorHasItem() then C_Item.EquipItemByName(link, slot) end
            waits = true
        end
    end
    if not waits then return ns.CheckGear() end
    if left > 0 then return ns.Later("tradeback", 1.5, function() back(left - 1) end) end
    off = {}
    ns.Print("не вышло надеть вещь обратно, она в сумке")
end

local function draw() if ns.atTrade then T.Draw() end end
ns.On("TRADE_SHOW", function()
    ns.atTrade, picked = true, nil
    turn = turn + 1
    ns.Later("trade", 0, draw) -- the game places its window first
end)
ns.On("TRADE_CLOSED", function()
    if not ns.atTrade then return end -- the game says it twice
    ns.atTrade, picked = nil, nil
    turn = turn + 1
    if column then column:Hide() end
    ns.KeepOff(60) -- a trade closed by accident is opened again
    ns.Later("tradeback", 1, function() back(6) end)
end)
ns.On("UI_INFO_MESSAGE", function(_, text)
    if ns.Secret(text) or not ERR_TRADE_COMPLETE or text ~= ERR_TRADE_COMPLETE then return end
    ns.KeepOff(0)
    ns.CheckGear()
end)
for _, e in ipairs({ "TRADE_PLAYER_ITEM_CHANGED", "TRADE_UPDATE", "PLAYER_EQUIPMENT_CHANGED" }) do ns.On(e, draw) end
ns.On("PLAYER_REGEN_ENABLED", function() if next(off) and not ns.atTrade then ns.Later("tradeback", 1, function() back(6) end) end end)
