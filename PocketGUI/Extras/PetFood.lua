-- Pet food macro: keeps the character macro "HG Feed" on the best food of the bags for the pet that is out.
-- After Handheld Takko, HandheldTakko_PetFoodPicker/PetFoodPicker.lua, by Andy, GPL-3.0; what a pet eats the game itself says.
local _, ns = ...
local HG, X = ns.HG, ns.HG.Extras
local NAME, FEED = "HG Feed", 6991
local told

-- 3 makes the pet fully happy, 0 is refused: by how far the food's level is below the pet's
local function tier(pet, food)
    local below = pet - food
    return below <= 5 and 3 or below <= 10 and 2 or below <= 14 and 1 or 0
end
function X.PetFood()
    local pet = UnitExists("pet") and HG.Num(UnitLevel("pet"))
    if not pet or not (C_PetInfo and C_PetInfo.CanPetEatItem) then return end
    local best, seen
    seen = {}
    for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id = info and HG.Num(info.itemID)
            if id and not seen[id] then
                seen[id] = true
                local eats = C_PetInfo.CanPetEatItem(id)
                local level = not HG.Secret(eats) and eats and HG.Num((select(4, C_Item.GetItemInfo(id))))
                local t = level and tier(pet, level) or 0
                -- the happiest first, of those the cheapest: the lowest level
                if t > 0 and (not best or t > best.t or t == best.t and level < best.level) then best = { id = id, t = t, level = level } end
            end
        end
    end
    return best and best.id
end
-- Only among this character's own macros: a general one may have the same name
local function mine()
    local first, _, n = (MAX_ACCOUNT_MACROS or 120) + 1, GetNumMacros()
    for i = first, first + n - 1 do if GetMacroInfo(i) == NAME then return i, n end end
    return nil, n
end
local function write()
    if not HG.parts.petfood.running or select(2, UnitClass("player")) ~= "HUNTER" or not UnitExists("pet") then return end
    -- the player types in the game's macro window: a write now would mix up its text
    if MacroFrame and MacroFrame:IsShown() then return end
    local feed = C_Spell.GetSpellName(FEED)
    if not feed then return end
    local food, i, n = X.PetFood(), mine()
    local body = "#showtooltip " .. feed .. "\n/cast " .. feed .. (food and "\n/use item:" .. food or "")
    if not i then
        if n >= (MAX_CHARACTER_MACROS or 30) then
            if not told then told = true HG.Say(X.L.NOROOM) end
            return
        end
        CreateMacro(NAME, "INV_Misc_QuestionMark", body, true)
    elseif select(3, GetMacroInfo(i)) ~= body then
        EditMacro(i, NAME, nil, body)
    end
end
local soon = X.Soon(.5, function() HG.AfterCombat("petfood", write) end)
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "UNIT_PET", "PET_STABLE_CLOSED" }) do HG.On(e, soon, "petfood") end
-- a food whose level was not loaded yet
HG.On("GET_ITEM_INFO_RECEIVED", function(id, ok)
    if ok and HG.Num(id) and UnitExists("pet") and C_Item.GetItemCount(id) > 0 then soon() end
end, "petfood")
HG.On("UNIT_LEVEL", function(unit) if unit == "pet" then soon() end end, "petfood")

-- off at first: it makes a macro. Switched off, the macro stays as it is, since it may be on a bar.
HG.Part{ key = "petfood", title = X.L.PET, off = true, clash = { "HandheldTakko_PetFoodPicker" }, enable = soon }
