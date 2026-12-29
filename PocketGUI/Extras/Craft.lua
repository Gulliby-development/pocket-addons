-- Craft helper: a strip of our own while the profession window is open. How many of the chosen recipe can be made,
-- what to buy or find for it, and what of all the bags allow sells to a vendor for the most.
-- The idea, the sums and the list of vendor goods are from Handheld Takko, HandheldTakko_CraftMax/CraftMax.lua, by Andy, GPL-3.0.
-- Unlike there nothing is added to the game's window: a text or a field on it can make the pad's buttons die.
local _, ns = ...
local HG, S, X = ns.HG, ns.HG.S, ns.HG.Extras
local L = X.L
local VENDOR = {}
for _, id in ipairs({ 2320, 2321, 4291, 8343, 14341, 2324, 2325, 2604, 2605, 4340, 4341, 4342, 6260, 6261, 10290, 4289, 3371, 3372, 8925, 18256,
    2880, 3466, 3857, 4470, 6217, 159, 2678, 2692, 3713 }) do VENDOR[id] = true end
local STEP = 15 -- recipes looked at per frame
local strip, chosen, run, open = nil, nil, 0, false

local function schematic(id)
    local ok, s = pcall(C_TradeSkillUI.GetRecipeSchematic, id, false)
    return ok and type(s) == "table" and s or nil
end
-- max crafts with the vendor's goods bought on the way (math.huge: all of it is), what to buy, what is missing for one
function X.CraftSums(s)
    local list, most = {}, math.huge
    for _, slot in ipairs(s.reagentSlotSchematics or {}) do
        local id, need = slot.reagents and slot.reagents[1] and slot.reagents[1].itemID, HG.Num(slot.quantityRequired)
        if id and need and need > 0 and slot.reagentType == Enum.CraftingReagentType.Basic then
            local have = HG.Num(C_Item.GetItemCount(id)) or 0
            list[#list + 1] = { id = id, need = need, have = have }
            if not VENDOR[id] then most = math.min(most, math.floor(have / need)) end
        end
    end
    if #list == 0 then return 0, {}, {} end
    local buy, miss = {}, {}
    local n = most == math.huge and 1 or math.max(1, most)
    for _, r in ipairs(list) do
        local short = r.need * n - r.have
        if short > 0 then table.insert(VENDOR[r.id] and buy or miss, { id = r.id, n = short }) end
    end
    return most, buy, miss
end
local function names(list, word, color)
    if #list == 0 then return "" end
    local t = {}
    for _, r in ipairs(list) do t[#t + 1] = r.n .. " " .. (C_Item.GetItemNameByID(r.id) or "...") end
    return ("  |cff%s%s|r %s"):format(color, word, table.concat(t, ", "))
end
local function paintChosen()
    local s = chosen and schematic(chosen)
    if not s then return strip.top:SetText(L.CRAFT) end
    local most, buy, miss = X.CraftSums(s)
    strip.top:SetText((most == math.huge and L.ANY or most > 0 and L.CAN:format(most) or L.CANNOT)
        .. names(miss, L.MISS, "f2bf40") .. names(buy, L.BUY, "73c759"))
end
-- The best for a vendor, a few recipes a frame so the game never stops
local function findBest()
    run = run + 1
    local mine, i, best = run, 0, nil
    local ok, ids = pcall(C_TradeSkillUI.GetFilteredRecipeIDs)
    if not ok or type(ids) ~= "table" then return end
    local function go()
        if mine ~= run or not open then return end
        for _ = 1, STEP do
            i = i + 1
            local id = ids[i]
            if not id then
                strip.low:SetText(best and L.BEST:format(best.name, best.n, GetMoneyString and GetMoneyString(best.sum) or best.sum) or "")
                return
            end
            local info = C_TradeSkillUI.GetRecipeInfo(id)
            local s = info and info.learned and schematic(id)
            if s and s.outputItemID then
                local most = X.CraftSums(s)
                local sell = most ~= math.huge and most > 0 and HG.Num((select(11, C_Item.GetItemInfo(s.outputItemID))))
                if sell and sell > 0 then
                    local each = ((HG.Num(s.quantityMin) or 1) + (HG.Num(s.quantityMax) or 1)) / 2
                    local sum = math.floor(most * each * sell)
                    if not best or sum > best.sum then best = { name = HG.Str(info.name) or "?", n = most, sum = sum } end
                end
            end
        end
        C_Timer.After(0, function() HG.Safe(go) end)
    end
    go()
end
local soon = X.Soon(.3, function()
    if not open or not strip then return end
    paintChosen()
    findBest()
end)
local function shut()
    open, chosen, run = false, nil, run + 1
    if strip then strip:Hide() end
end
local function show()
    if not HG.parts.craft.running then return end
    if not strip then
        strip = CreateFrame("Frame", nil, UIParent)
        strip:SetSize(520, 48)
        strip:SetFrameStrata("HIGH")
        S.Box(strip, .92)
        for key, y in pairs({ top = -7, low = -27 }) do
            local fs = S.Text(strip, 13, key == "low" and S.MUTED or nil)
            fs:SetPoint("TOPLEFT", 10, y)
            fs:SetPoint("TOPRIGHT", -10, y)
            fs:SetJustifyH("LEFT")
            fs:SetWordWrap(false)
            strip[key] = fs
        end
        HG.Place{ key = "craft", title = L.CRAFT, part = "craft", frame = strip, x = 252, y = 4, w = 520, h = 48, icon = "Interface\\Icons\\Trade_BlackSmithing" }
    end
    open = true
    strip.top:SetText(L.CRAFT) strip.low:SetText("")
    strip:Show()
    soon()
end
HG.On("TRADE_SKILL_SHOW", show, "craft")
HG.On("TRADE_SKILL_CLOSE", shut, "craft")
HG.On("TRADE_SKILL_LIST_UPDATE", soon, "craft")
HG.On("BAG_UPDATE_DELAYED", soon, "craft")
-- a price or a name that had to be loaded
HG.On("GET_ITEM_INFO_RECEIVED", function(_, ok) if ok and open then soon() end end, "craft")

local listening
HG.Part{ key = "craft", title = L.CRAFT, clash = { "HandheldTakko_CraftMax" },
    enable = function()
        if listening then return end
        listening = true
        -- the game tells everybody which recipe was chosen, so its window needs no touch
        EventRegistry:RegisterCallback("ProfessionsRecipeListMixin.Event.OnRecipeSelected", function(_, info)
            local id = type(info) == "table" and HG.Num(info.recipeID)
            if not id or not HG.parts.craft.running then return end
            chosen = id
            if open then HG.Safe(paintChosen) end
        end, X)
    end,
    disable = shut,
}
