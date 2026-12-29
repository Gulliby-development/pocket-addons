local _, ns = ...
-- Puts on what is better. Soulbound gear by itself; gear that binds when worn only with its switch.

local tries, wearing, told = {}, nil, {}

local function busy()
    return InCombatLockdown() or UnitIsDeadOrGhost("player") or UnitCastingInfo("player") or UnitChannelInfo("player")
        or (CursorHasItem and CursorHasItem()) or ns.selling or ns.atAuction or ns.atTrade
end

-- What the player took off by hand stays off for a while: it may be on its way to an enchanter.
local HOLD = 300
local held, was = {}, {} -- slot -> { untilWhen, link }; slot -> what is worn
local function isHeld(it)
    local now, wait = GetTime(), nil
    for slot, h in pairs(held) do
        if h[1] <= now then held[slot] = nil
        elseif slot == it.to or h[2] == it.link then wait = true end
    end
    return wait
end
local function twoHanded()
    local link = GetInventoryItemLink("player", 16)
    return link and select(4, C_Item.GetItemInfoInstant(link)) == "INVTYPE_2HWEAPON"
end
-- The hold ends at the latest in so many seconds.
function ns.KeepOff(seconds)
    if not next(held) then return end
    for _, h in pairs(held) do h[1] = math.min(h[1], GetTime() + seconds) end
    ns.Later("held", seconds + 1, ns.CheckGear)
end

function ns.ForgetTold() told = {} end
local function mayWear(it, loose)
    if it.bound or it.info.bind == 0 or it.info.bind == 1 then return true end
    if ns.cdb.bought[it.id] then return true end -- picked by the player at the auction
    -- An epic that is not bound yet is worth more than a surprise.
    return loose and it.info.bind == 2 and it.info.quality <= 3
end

function ns.CheckGear() ns.Later("gear", 1, ns.EquipNext) end

function ns.EquipNext()
    if not ns.db.equip or ns.paused or wearing then return end
    if busy() then ns.gearDirty = true return end
    ns.gearDirty = nil
    local bags, worn = ns.Sort()
    if not worn then return end
    local best
    for _, it in ipairs(bags) do
        if it.what == "equip" and not it.locked and not isHeld(it) then
            local mode, loose = ns.MayDress(it.to, it.info, worn)
            if mode == "off" then -- it stays in the bags and is not sold
            elseif mode == "tell" then
                if not told[it.link] then
                    told[it.link] = true
                    ns.Print("в сумке улучшение: " .. it.link .. (worn[it.to] and " лучше, чем " .. worn[it.to].link or ""))
                end
            elseif mayWear(it, loose) then
                if (tries[it.link] or 0) < 2 and (not best or it.gain > best.gain) then best = it end
            elseif not told[it.link] then
                told[it.link] = true
                ns.Print("в сумке улучшение, но оно не привязано: " .. it.link)
            end
        end
    end
    if not best then return end
    tries[best.link] = (tries[best.link] or 0) + 1
    wearing = { id = best.id, binds = not best.bound, link = best.link, slot = best.to, old = worn[best.to] and worn[best.to].link }
    C_Item.EquipItemByName(best.link, best.to)
    -- The game does not answer when it refuses.
    local mine = wearing
    C_Timer.After(3, function()
        if wearing == mine then
            wearing = nil
            ns.CheckGear()
        end
    end)
end

-- Only our own item is confirmed; mayWear has let it through.
ns.On("EQUIP_BIND_CONFIRM", function(slot)
    if wearing and wearing.binds and slot == wearing.slot and not InCombatLockdown() then EquipPendingItem(slot) end
end)

local put = {} -- slot -> what we put there
ns.On("PLAYER_EQUIPMENT_CHANGED", function(slot)
    local link = GetInventoryItemLink("player", slot)
    local id = link and C_Item.GetItemInfoInstant(link)
    -- A two-hander empties the left hand by itself.
    if link then held[slot] = nil
    elseif was[slot] and not wearing and not (slot == 17 and twoHanded()) then
        held[slot] = { GetTime() + HOLD, was[slot] }
        ns.Later("held", HOLD + 1, ns.CheckGear)
    end
    was[slot] = link
    if wearing and slot == wearing.slot and id == wearing.id then
        ns.Print("надето " .. wearing.link .. (wearing.old and (" вместо " .. wearing.old) or ""))
        put[slot], wearing = { id = id, link = link }, nil
        ns.cdb.bought[id] = nil
    elseif put[slot] and id ~= put[slot].id and not wearing then
        -- The player changed our choice for something weaker: it stays off, and is never sold.
        local was, new = ns.Info(put[slot].link), link and ns.Info(link)
        local pole = new and new.class == 2 and new.sub == 20
        if new and not pole and ns.ValueIn(slot, was) > ns.ValueIn(slot, new) then ns.cdb.declined[put[slot].id] = true end
        if not pole then put[slot] = nil end
    end
    ns.CheckGear()
end)
ns.On("PLAYER_ENTERING_WORLD", function() for slot = 1, 18 do was[slot] = GetInventoryItemLink("player", slot) end end)
for _, event in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD", "SKILL_LINES_CHANGED" }) do
    ns.On(event, function() ns.CheckGear() end)
end
ns.On("PLAYER_REGEN_ENABLED", function() if ns.gearDirty then ns.CheckGear() end end)
ns.On("UNIT_SPELLCAST_STOP", function(unit) if unit == "player" and ns.gearDirty then ns.CheckGear() end end)
