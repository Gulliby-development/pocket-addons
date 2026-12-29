local _, ns = ...
local L = ns.L
-- What the addon does by itself, one row each. A thing another addon already does here steps back
-- by itself; the player can still ask for it ("on") or switch it off.

local A = {}
ns.Auto = A

---- Who else does it ---------------------------------------------------------------------------
local function loaded(name) return C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(name) and true or false end
local function any(...)
    local names = { ... }
    return function() for _, n in ipairs(names) do if loaded(n) then return n end end end
end
local function dig(t, ...)
    for _, k in ipairs({ ... }) do
        if type(t) ~= "table" then return nil end
        t = t[k]
    end
    return t
end
-- EllesmereUI keeps its account settings in one table; `unset` is what a missing one means there.
local function eui(key, unset)
    return function()
        if type(EllesmereUIDB) ~= "table" or not loaded("EllesmereUIQoL") then return nil end
        local v = EllesmereUIDB[key]
        if v == nil then v = unset end
        return v and "EllesmereUI" or nil
    end
end
local function euiQuests()
    local q = dig(_G._EQT_DB, "profile", "questTracker")
    return type(q) == "table" and q.enabled ~= false and (q.autoAccept or q.autoTurnIn) and "EllesmereUI" or nil
end
local function rxp(key)
    return function() return dig(_G.RXP, "settings", "profile", key) == true and "RestedXP" or nil end
end
-- Polestar, the free guide: it is only asked through its own Get. Its Lite mode does none of this.
local function polestar(...)
    local keys = { ... }
    return function()
        local p = _G.Polestar
        if type(p) ~= "table" or type(p.Get) ~= "function" then return nil end
        if type(p.LiteMode) == "function" and p.LiteMode() then return nil end
        for _, key in ipairs(keys) do if p.Get(key) == true then return "Polestar" end end
    end
end
local function euiRolls()
    local get = dig(_G.EllesmereUI, "_LootRolls", "AutoConfirmActive")
    if type(get) ~= "function" then return nil end
    local ok, on = pcall(get)
    return ok and on and "EllesmereUI" or nil
end
local function euiFriends()
    local f = dig(_G._EFR_DB, "profile", "friends")
    return type(f) == "table" and f.enabled ~= false and f.autoAcceptFriendInvites and "EllesmereUI" or nil
end

---- The list -------------------------------------------------------------------------------------
-- setting: an old plain switch of ns.db. char: kept per character. others: who may do it already.
local I = "Interface\\Icons\\"
A.list = {
    { key = "talents", name = L.A_TALENTS, char = true, off = true, icon = I .. "Ability_Marksmanship",
        others = { any("LevelTalents", "zTalentPlanner") } },
    { key = "quests", name = L.A_QUESTS, icon = I .. "INV_Misc_Book_08",
        tip = L.A_QUESTS_D,
        others = { euiQuests, rxp("enableQuestAutomation"), polestar("behavior.autoAccept", "behavior.autoTurnin"), any("Gulli-AutoQuest", "AutoTurnIn", "Dialogue") } },
    { key = "starter", name = L.A_STARTER, icon = I .. "INV_Scroll_03",
        tip = L.A_STARTER_D,
        others = { any("AutoTurnIn") } },
    { key = "share", name = L.A_SHARE, off = true, icon = I .. "INV_Letter_05", tip = L.A_SHARE_D,
        others = { any("Gulli-PartyQuests") } },
    { key = "gossip", name = L.A_GOSSIP, icon = I .. "INV_Misc_Note_01",
        tip = L.A_GOSSIP_D, others = { eui("autoGossip"), polestar("qol.skipGossip") } },
    { key = "train", name = L.A_TRAIN, icon = I .. "INV_Misc_Book_11",
        tip = L.A_TRAIN_D,
        others = { rxp("enableTrainerAutomation") } },
    { key = "uprank", name = L.A_UPRANK, icon = I .. "Spell_Holy_MagicalSentry",
        tip = L.A_UPRANK_D,
        others = { function() return dig(EllesmereUIDB, "spellUprank", "enabled") == true and "EllesmereUI" or nil end } },
    { key = "equip", setting = "equip", name = L.A_EQUIP, icon = I .. "INV_Chest_Chain_05",
        tip = L.A_EQUIP_D },
    { key = "boe", setting = "boe", name = L.A_BOE, icon = I .. "INV_Chest_Leather_08",
        tip = L.A_BOE_D },
    { key = "bags", name = L.A_BAGS, icon = I .. "INV_Misc_Bag_08",
        tip = L.A_BAGS_D,
        others = { function() return dig(_G.GulliToolkitDB, "tweaks", "autoBags", "on") and "Gulli Toolkit" or nil end } },
    { key = "sell", setting = "sell", name = L.A_SELL, icon = I .. "INV_Misc_Coin_02",
        tip = L.A_SELL_D },
    { key = "repair", name = L.A_REPAIR, icon = I .. "Trade_BlackSmithing", tip = L.A_REPAIR_D,
        others = { eui("autoRepair", true), polestar("qol.autoRepair"), any("Gulli-Merchant") } },
    { key = "restock", name = L.A_RESTOCK, icon = I .. "INV_Drink_05",
        tip = L.A_RESTOCK_D,
        others = { function() return dig(EllesmereUIDB, "restock", "enabled") == true and "EllesmereUI" or nil end, any("Gulli-Restock") } },
    { key = "space", name = L.A_SPACE, icon = I .. "INV_Misc_Bag_10",
        tip = L.A_SPACE_D },
    { key = "trade", name = L.A_TRADE, icon = I .. "Trade_Engraving",
        tip = L.A_TRADE_D },
    { key = "mail", name = L.A_MAIL, icon = I .. "INV_Letter_15",
        tip = L.A_MAIL_D, others = { any("Postal", "Gulli-Mail") } },
    { key = "loot", name = L.A_LOOT, icon = I .. "INV_Box_02", tip = L.A_LOOT_D,
        others = { eui("quickLoot"), polestar("qol.fastLoot"), any("Gulli-Loot", "SpeedyAutoLoot") } },
    { key = "open", name = L.A_OPEN, icon = I .. "INV_Misc_Shell_01", tip = L.A_OPEN_D,
        others = { eui("autoOpenContainers") } },
    { key = "bind", name = L.A_BIND, icon = I .. "INV_Misc_Gem_Pearl_05",
        tip = L.A_BIND_D, others = { euiRolls } },
    { key = "roll", name = L.A_ROLL, off = true, icon = I .. "INV_Misc_Dice_01",
        tip = L.A_ROLL_D, others = { any("Gulli-Loot") } },
    { key = "delete", name = L.A_DELETE, icon = I .. "INV_Misc_Bone_HumanSkull_01",
        tip = L.A_DELETE_D, others = { eui("autoFillDelete") } },
    { key = "summon", name = L.A_SUMMON, icon = I .. "Spell_Shadow_Twilight",
        tip = L.A_SUMMON_D, others = { any("Gulli-Social") } },
    { key = "friends", name = L.A_FRIENDS, icon = I .. "INV_Misc_GroupLooking",
        tip = L.A_FRIENDS_D, others = { euiFriends, any("Gulli-Social") } },
    { key = "strangers", name = L.A_STRANGERS, icon = I .. "INV_Misc_GroupNeedMore",
        tip = L.A_STRANGERS_D },
    { key = "res", name = L.A_RES, icon = I .. "Spell_Holy_Resurrection",
        tip = L.A_RES_D, others = { eui("autoAcceptRes"), any("Gulli-Social") } },
    { key = "release", name = L.A_RELEASE, icon = I .. "Ability_Vanish",
        tip = L.A_RELEASE_D },
    { key = "corpse", name = L.A_CORPSE, off = true, icon = I .. "Spell_Shadow_RaiseDead",
        tip = L.A_CORPSE_D },
    { key = "duel", name = L.A_DUEL, off = true, icon = I .. "Ability_Parry", others = { any("Gulli-Social") } },
    { key = "reply", name = L.A_REPLY, off = true, icon = I .. "INV_Letter_15", others = { any("Gulli-Social") },
        tip = L.A_REPLY_D },
    { key = "movie", name = L.A_MOVIE, icon = I .. "INV_Misc_Spyglass_03", others = { eui("skipCinematicsAuto") } },
}
A.by = {}
for _, f in ipairs(A.list) do A.by[f.key] = f end

local function store(f) return f.char and ns.cdb.auto or ns.db.auto end
-- "auto": while nobody else does it. "on": always. "off".
function A.Mode(key)
    local f = A.by[key]
    if f.setting then return ns.db[f.setting] and "on" or "off" end
    local v = store(f)[key]
    if v == "auto" or v == "on" or v == "off" then return v end
    return f.off and "off" or "auto"
end
-- The name of the addon that does it already.
function A.Who(key)
    for _, test in ipairs(A.by[key].others or {}) do
        local ok, who = pcall(test)
        if ok and type(who) == "string" then return who end
    end
end
function ns.Does(key)
    if ns.paused then return false end
    local mode = A.Mode(key)
    return mode == "on" or mode == "auto" and not A.Who(key)
end
-- Gray items are left to an addon that sells them.
local sellers = { eui("autoSellJunk", true), polestar("qol.sellJunk"), any("Gulli-Merchant") }
function ns.JunkSeller()
    for _, f in ipairs(sellers) do
        local good, who = pcall(f)
        if good and who then return who end
    end
end

function A.Press(f)
    ns.Share.note = nil
    if not f then return end
    if f.setting then
        ns.db[f.setting] = not ns.db[f.setting]
        ns.CheckGear()
        return ns.Refresh()
    end
    local mode, who = A.Mode(f.key), A.Who(f.key)
    if mode == "auto" then mode = who and "on" or "off" elseif mode == "on" then mode = "off" else mode = "auto" end
    store(f)[f.key] = mode
    if f.key == "talents" then ns.TalentsSwitched(mode ~= "off") end
    if f.key == "space" then ns.RoomSwitched() end
    ns.Refresh()
end

---- The tab --------------------------------------------------------------------------------------
A.title = L.AUTO
A.empty = ""
function A.List()
    local out = {}
    for _, f in ipairs(A.list) do
        local mode, who = A.Mode(f.key), A.Who(f.key)
        local v = { name = f.key, f = f, title = f.name, icon = f.icon, detail = f.tip }
        if mode == "off" then v.right, v.dim = L.OFF, true
        elseif mode == "auto" and who then
            v.right, v.dim = L.YIELD, true
            v.text = L.DOES:format(who)
            v.detail = (f.tip and f.tip .. " " or "") .. L.DOES_D:format(who)
        else v.right = ns.paused and L.PAUSE_LOW or "|cff60d060" .. L.ON .. "|r" end
        if f.key == "share" then
            local place = ns.Share.Place()
            v.text = L.SHARE_NOW
            v.detail = f.tip .. "\n|cff9a9a9a" .. L.SHARE_HERE:format(place.name, #ns.Share.Quests(place)) .. "|r"
        end
        if f.key == "talents" then v.text, v.detail = ns.TalentLine() end
        out[#out + 1] = v
    end
    return out
end
function A.Status() return ns.Share.Status() or ns.paused and L.PAUSED or "" end
function A.Hints(v)
    return { a = v and L.TOGGLE or nil, x = v and (v.f.key == "talents" and L.OTHER_BUILD or v.f.key == "equip" and not ns.atAuction and L.SLOTS or v.f.key == "share" and L.SHARE_DO) or nil, y = ns.paused and L.GO_ON or L.PAUSE }
end
function A.A(v) A.Press(v and v.f) end
function A.X(v) if v and v.f.key == "talents" then ns.NextBuild() elseif v and v.f.key == "equip" then ns.OpenOn("SlotTab") elseif v and v.f.key == "share" then ns.Share.Start() end end
function A.Y()
    ns.paused = not ns.paused or nil
    if not ns.paused then ns.CheckGear() end
    ns.RoomSwitched()
    ns.Refresh()
end
