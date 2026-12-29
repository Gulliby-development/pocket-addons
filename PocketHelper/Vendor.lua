local _, ns = ...
-- Sells at a vendor what is no upgrade, no quest item and nothing for the auction.

local open = false
local ROOM = 6 -- free slots under which green gear no longer waits
local STEP, WAIT, TRIES, IDLE = 12, .25, 5, 24

-- What would go now: gray first, then the cheap things, green gear last (its buyback stays longest).
function ns.ToSell()
    local out, junk = {}, ns.JunkSeller()
    local room, used, items = 0, 0, (ns.Sort())
    for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5 do room = room + (C_Container.GetContainerNumSlots(bag) or 0) end
    used = #items
    for _, it in ipairs(items) do
        -- Green gear waits for the auction's price while there is room for it.
        local waits = it.why == "green" and not ns.cdb.toVendor[it.id] and room - used >= ROOM
        if it.what == "sell" and not waits and not (junk and it.info.quality == 0) then out[#out + 1] = it end
    end
    table.sort(out, function(a, b)
        if a.info.quality ~= b.info.quality then return a.info.quality < b.info.quality end
        if a.info.sell ~= b.info.sell then return a.info.sell < b.info.sell end
        if a.bag ~= b.bag then return a.bag < b.bag end
        return a.slot < b.slot
    end)
    return out
end

local function finish(sold, money)
    ns.selling = nil
    if sold > 0 then ns.Print(("продано предметов: %d, выручка %s"):format(sold, ns.Money(money))) end
    ns.CheckGear()
end

-- Away from a vendor the same call would use or wear the item, and the close event may be missing
-- when the player just walks off: so the game is asked before every step.
local function atVendor()
    if not open then return false end
    local kind = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Merchant
    if kind and C_PlayerInteractionManager and C_PlayerInteractionManager.IsInteractingWithNpcOfType then
        return C_PlayerInteractionManager.IsInteractingWithNpcOfType(kind) and true or false
    end
    return true
end

function ns.Sell()
    if ns.selling or not atVendor() or not ns.db.sell or ns.paused or InCombatLockdown() then return end
    local list = ns.ToSell()
    if #list == 0 then return end
    ns.selling = true
    local sold, money, idle = 0, 0, 0
    local function step()
        if not atVendor() or InCombatLockdown() then return finish(sold, money) end
        local left, sent, moved = {}, 0, false
        for _, it in ipairs(list) do
            local now = ns.SlotItem(it.bag, it.slot)
            if not now or now.itemID ~= it.id or now.hyperlink ~= it.link then
                -- Gone from its slot: only that proves the sale.
                if it.tried then sold, money, moved = sold + 1, money + it.info.sell * it.count, true end
            elseif now.isLocked then
                left[#left + 1] = it
            elseif (it.tried or 0) < TRIES then
                left[#left + 1] = it
                if sent < STEP then
                    it.tried, it.count, sent = (it.tried or 0) + 1, now.stackCount or it.count, sent + 1
                    C_Container.UseContainerItem(it.bag, it.slot)
                end
            end
        end
        list = left
        idle = moved and 0 or idle + 1
        if #list == 0 or idle > IDLE then return finish(sold, money) end
        C_Timer.After(WAIT, step)
    end
    step()
end

ns.On("MERCHANT_SHOW", function()
    open = true
    ns.Later("sell", .4, ns.Sell)
end)
ns.On("MERCHANT_CLOSED", function() open = false end)
