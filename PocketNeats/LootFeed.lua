-- The loot feed: over the hero's own box, a line for each thing just looted, with what it brings and the one note
-- that matters most (a quest's count, better than what is worn, junk). Lines go by themselves; nothing here takes
-- a touch. The rules follow the loot feed of our own Gulli Loot; while that one is on, ours steps back.
local ns = select(2, ...)
local L = select(2, ...).Words
local PN = ns.PN
local F = PN.Farm
-- The box is what the feed may take at most: the lines fill it from the bottom up
local R = { WIDE = 230, HIGH = 150, ROWS = 5, KEEP = 20, SECONDS = 6, FADE = 1.5, MONEY_WAIT = 2, lines = {} }
PN.R = R
local ONE, TWO, FOOT, PAD, ICON = 22, 36, 18, 4, 18
local RAID = 86          -- in a raid its boxes stand right over us
local ABOVE, RIGHT = 96, 35   -- from the hero's box: over its debuffs, clear of the group
local SOURCE = {
    vendor = "Interface\\Icons\\INV_Misc_Coin_02",
    auction = "Interface\\Minimap\\Tracking\\Auctioneer",
    disenchant = "Interface\\Icons\\INV_Enchant_Disenchant",
}
local GOOD, YELLOW = { .49, .81, .45 }, { 1, .82, .2 }
local f

---------------------------------------------------------------------------
-- Reading the game

-- A line of the chat against one of the game's own patterns ("You receive loot: %sx%d."): its arguments in their
-- order, nil when it is another line
local patterns = {}
local function pattern(fmt)
    local p = patterns[fmt]
    if p then return p end
    local out, order, at, i = "^", {}, 0, 1
    while i <= #fmt do
        local n, kind = fmt:match("^%%(%d+)%$([sd])", i)
        local size = n and #n + 3
        if not n then
            kind, size = fmt:match("^%%([sd])", i), 2
            if kind then at = at + 1 n = at end
        end
        if n then
            order[#order + 1] = tonumber(n)
            out, i = out .. (kind == "d" and "(%-?%d+)" or "(.+)"), i + size
        elseif fmt:match("^|4[^;]*;", i) then
            out, i = out .. "%S+", i + #fmt:match("^|4[^;]*;", i)
        else
            out, i = out .. fmt:sub(i, i):gsub("%p", "%%%0"), i + 1
        end
    end
    p = { out .. "$", order }
    patterns[fmt] = p
    return p
end
local function read(fmt, text)
    if type(fmt) ~= "string" then return end
    local p = pattern(fmt)
    local got = { text:match(p[1]) }
    if #got == 0 then return end
    local out = {}
    for i, n in ipairs(p[2]) do out[n] = got[i] end
    return out[1], out[2]
end
-- What the player looted: the link and how many
function R.Parse(msg)
    msg = PN.Str(msg)
    if not msg then return end
    local link, n = read(LOOT_ITEM_SELF_MULTIPLE, msg)
    if not link then link, n = read(LOOT_ITEM_SELF, msg), 1 end
    if link and link:find("|Hitem:") then return link, math.max(1, tonumber(n) or 1) end
end

-- "3/8 Wolf Paw" and "Wolf Paw: 3/8"
local function objective(text)
    text = text:gsub("^%s*%d+%s*/%s*%d+%s+", ""):gsub("%s*:?%s*%d+%s*/%s*%d+%s*$", "")
    return strtrim(text)
end
-- The quest in the log that asks for this thing: its title, how many are there, how many it needs
function R.Quest(name)
    local Q = C_QuestLog
    if not (name and Q and Q.GetNumQuestLogEntries and Q.GetInfo and Q.GetQuestObjectives) then return end
    local full
    for i = 1, PN.Num(Q.GetNumQuestLogEntries()) or 0 do
        local q = Q.GetInfo(i)
        if q and not q.isHeader and not q.isHidden and PN.Str(q.title) and PN.Num(q.questID) then
            for _, o in ipairs(Q.GetQuestObjectives(q.questID) or {}) do
                local text = o.type == "item" and PN.Str(o.text)
                if text and objective(text) == name then
                    local at = { q.title, PN.Num(o.numFulfilled) or 0, PN.Num(o.numRequired) or 0 }
                    if at[2] < at[3] and not o.finished then return at end
                    full = full or at
                end
            end
        end
    end
    return full
end

local SLOTS = { INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
    INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
    INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 },
    INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 },
    INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 } }
local function level(link)
    local I = C_Item
    local v = I and I.GetDetailedItemLevelInfo and I.GetDetailedItemLevelInfo(link)
    return PN.Num(v) or I and I.GetItemInfo and PN.Num((select(4, I.GetItemInfo(link))))
end
-- Better than what is worn in its slot, by the item level, for one who can use it
function R.Better(id, link, loc)
    local slots, own = SLOTS[loc or ""], nil
    if not slots or not GetInventoryItemLink then return false end
    if C_PlayerInfo and C_PlayerInfo.CanUseItem and C_PlayerInfo.CanUseItem(id) == false then return false end
    own = level(link)
    if not own then return false end
    local main = GetInventoryItemLink("player", 16)
    local facts = main and F.ItemFacts(tonumber(main:match("item:(%d+)")))
    local one = CanDualWield and not CanDualWield() and (loc == "INVTYPE_WEAPON" or loc == "INVTYPE_WEAPONOFFHAND")
    for _, slot in ipairs(slots) do
        if not (slot == 17 and one) then
            local worn = GetInventoryItemLink("player", slot)
            if slot == 17 and not worn and facts and facts.loc == "INVTYPE_2HWEAPON" then worn = main end
            if not worn then return true end
            local w = level(worn)
            if w and own > w then return true end
        end
    end
    return false
end

---------------------------------------------------------------------------
-- What a line says

-- What this many of an item bring, the source, and the one note, the most telling first
function R.Facts(line)
    if line.facts and not line.old then return line.facts end
    local out, id = {}, line.id
    local it = F.ItemFacts(id) or {}
    local quest = R.Quest(line.name)
    local each, how = F.ItemValue(id, F.CanDisenchant())
    each = PN.Num(each)
    if each and each > 0 and SOURCE[how == "forced" and "vendor" or how] then
        out.worth, out.how = each * line.n, how == "forced" and "vendor" or how
    end
    local sell = PN.Num(it.sell) or 0
    if not out.worth and it.class == 12 and sell > 0 then out.worth, out.how = sell * line.n, "vendor" end
    if quest and quest[2] < quest[3] then
        out.note, out.color, out.worth, out.how = quest[1], YELLOW, nil, nil
        out.count = quest[2] .. "/" .. quest[3]
    elseif quest then
        out.note, out.color, out.worth, out.how, out.count = quest[1], GOOD, nil, nil, quest[2] .. "/" .. quest[3]
    elseif it.class == 12 then
        out.note, out.color = out.worth and L.FEED_SELL or L.FEED_QUEST, PN.MUTED
    elseif (it.class == 2 or it.class == 4) and (it.quality or 0) > 0 and R.Better(id, line.link, it.loc) then
        out.note, out.color = L.FEED_BETTER, GOOD
    elseif it.quality == 0 then
        out.note, out.color = L.FEED_JUNK, PN.MUTED
    elseif it.class ~= 2 and it.class ~= 4 then
        local have = C_Item and C_Item.GetItemCount and PN.Num(C_Item.GetItemCount(id)) or 0
        if have > line.n then out.note, out.color = L.FEED_BAGS:format(have), PN.MUTED end
    end
    out.quality = PN.Num(it.quality)
    line.facts, line.old = out, nil
    return out
end
-- One line in plain words
function R.Line(line)
    if line.money then
        return { icon = F.GOLD_ICON, name = L.FEED_MONEY, price = PN.Coins(line.money), color = PN.TEXT }
    end
    local x = R.Facts(line)
    local q = x.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[x.quality]
    return { icon = line.icon, name = line.name, n = line.n > 1 and "x" .. line.n or nil,
        color = q and q.r and { q.r, q.g, q.b } or PN.TEXT, price = x.count or x.worth and PN.Coins(x.worth),
        gold = x.count and x.color, how = x.how and SOURCE[x.how], note = x.note, tint = x.color }
end
-- What all kept lines bring together, from two that have a price
function R.Total()
    local sum, n = 0, 0
    for _, line in ipairs(R.lines) do
        local v = line.money or R.Facts(line).worth
        if v then sum, n = sum + v, n + 1 end
    end
    if n > 1 then return sum end
end

---------------------------------------------------------------------------
-- What comes in

-- Gulli Loot shows its own feed: one is enough
function R.Rival()
    if not PN.Loaded("Gulli-Loot") then return false end
    local db, hub = _G.GulliLootDB, _G.GulliToolkitDB
    local rests = type(hub) == "table" and type(hub.paused) == "table" and hub.paused.Loot
    return type(db) == "table" and db.feed == true and not rests
end
local function on() return PN.db and PN.db.feedOn and not R.Rival() end
local function put(line)
    line.at = GetTime()
    table.insert(R.lines, 1, line)
    while #R.lines > R.KEEP do table.remove(R.lines) end
    R.Draw()
end
local function take(same)
    for i, line in ipairs(R.lines) do if same(line) then return table.remove(R.lines, i) end end
end
function R.Item(link, n)
    local id = tonumber(link:match("item:(%d+)"))
    if not id then return end
    local line = take(function(l) return l.id == id end) or { id = id, n = 0 }
    line.n, line.link, line.old = line.n + n, link, true
    line.name, line.icon = link:match("%[(.-)%]") or F.ItemName(id), F.ItemIcon(id)
    put(line)
end
function R.Money(copper)
    local line = take(function(l) return l.money end) or { money = 0 }
    line.money = line.money + copper
    put(line)
end
PN.On("CHAT_MSG_LOOT", function(msg)
    if not on() then return end
    local link, n = R.Parse(msg)
    if link then R.Item(link, n) end
end)
-- Coins are loot while a loot is open and a moment after: a sale or a letter is not
local open, purse, till
local function begin()
    if not open then open, purse = true, PN.Num(GetMoney()) end
end
PN.On("LOOT_READY", begin)
PN.On("LOOT_OPENED", begin)
PN.On("LOOT_CLOSED", function() open, till = nil, GetTime() + R.MONEY_WAIT end)
PN.On("PLAYER_MONEY", function()
    local now, was = PN.Num(GetMoney()), purse
    purse = now
    if now and was and now > was and (open or till and GetTime() <= till) and on() then R.Money(now - was) end
end)
local function stale() for _, line in ipairs(R.lines) do line.old = true end if #R.lines > 0 then R.Draw() end end
PN.On("BAG_UPDATE_DELAYED", stale)
PN.On("QUEST_LOG_UPDATE", stale)
PN.On("GET_ITEM_INFO_RECEIVED", stale)
local function again() R.Draw() end
PN.On("GROUP_ROSTER_UPDATE", again)
PN.On("DISPLAY_SIZE_CHANGED", again)
PN.On("UI_SCALE_CHANGED", again)

---------------------------------------------------------------------------
-- The picture

-- The top left corner of the box: its foot stands over the debuffs of the hero's box
function R.Place()
    local k, high = PN.db.feedSize / 100, UIParent:GetHeight()
    local left, top = PN.UnitBox("PlayerFrame")
    local x = left and left + RIGHT or 186 + PN.Side()
    local foot = top and high - top - ABOVE or high - 262
    -- the next place of a gathering loop stands there too while it leads: then over it
    local G = PN.GatherPlate
    if G and G.f and G.f:IsShown() then
        local gx, gy = G.Place()
        local gk = PN.db.gatherSize / 100
        if gx < x + R.WIDE * k and x < gx + G.WIDE * gk and gy < foot and gy + G.HIGH * gk > foot - R.HIGH * k then foot = gy - 6 end
    end
    return math.floor(x + .5), math.floor(math.max(0, foot - R.HIGH * k) + .5)
end
local function row(i)
    local r = CreateFrame("Frame", nil, f.sheet)
    r.icon = PN.Icon(r, ICON)
    r.icon:SetPoint("LEFT", 2, 0)
    r.price = PN.HudText(r, 12, "RIGHT", nil, true)
    r.n = PN.HudText(r, 12, "RIGHT", nil, true)
    r.name = PN.HudText(r, 12, "LEFT", nil, true)
    r.note = PN.HudText(r, 12, "LEFT", PN.MUTED)
    r.how = r:CreateTexture(nil, "ARTWORK")
    r.how:SetSize(12, 12)
    f.rows[i] = r
    return r
end
local function build()
    f = CreateFrame("Frame", "PocketNeatsFeed", UIParent)
    R.f = f
    f:SetSize(R.WIDE, R.HIGH)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:EnableMouse(false)
    f.sheet = CreateFrame("Frame", nil, f)
    f.sheet:SetPoint("BOTTOMLEFT")
    f.sheet:SetPoint("BOTTOMRIGHT")
    PN.Ground(f.sheet)
    f.rows = {}
    f.word = PN.HudText(f.sheet, 12, "LEFT", PN.MUTED, true)
    f.word:SetPoint("BOTTOMLEFT", 6, 4)
    f.word:SetText(L.FEED_TOTAL)
    f.sum = PN.HudText(f.sheet, 12, "RIGHT", nil, true)
    f.sum:SetPoint("BOTTOMRIGHT", -4, 4)
    f:SetScript("OnUpdate", function(_, passed)
        f.wait = (f.wait or 0) + passed
        if f.wait < .05 then return end
        f.wait = 0
        R.Fade()
    end)
end
local function fill(r, v, y)
    local high = v.note and TWO or ONE
    local up = v.note and 8 or 0
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", 2, -y)
    r:SetPoint("TOPRIGHT", -2, -y)
    r:SetHeight(high)
    r.icon:SetTexture(v.icon)
    local c = v.gold or PN.TEXT
    r.price:SetText(v.price or "")
    r.price:SetTextColor(c[1], c[2], c[3])
    r.price:ClearAllPoints()
    r.price:SetPoint("RIGHT", -2, up)
    r.n:SetText(v.n or "")
    r.n:ClearAllPoints()
    if v.price then r.n:SetPoint("RIGHT", r.price, "LEFT", -6, 0) else r.n:SetPoint("RIGHT", -2, up) end
    r.name:SetText(v.name or "")
    r.name:SetTextColor(v.color[1], v.color[2], v.color[3])
    r.name:ClearAllPoints()
    r.name:SetPoint("LEFT", ICON + 7, up)
    r.name:SetPoint("RIGHT", v.n and r.n or v.price and r.price or r, (v.n or v.price) and "LEFT" or "RIGHT", -5, 0)
    r.note:SetShown(v.note ~= nil)
    r.how:SetShown(v.how ~= nil and v.price ~= nil)
    r.how:ClearAllPoints()
    if v.note then
        -- the source of the price stands under it
        r.how:SetPoint("RIGHT", -2, -8)
        r.note:SetText(v.note)
        r.note:SetTextColor(v.tint[1], v.tint[2], v.tint[3])
        r.note:ClearAllPoints()
        r.note:SetPoint("LEFT", ICON + 7, -8)
        r.note:SetPoint("RIGHT", v.how and -18 or -2, -8)
    else
        r.how:Hide()
    end
    r.how:SetTexture(v.how)
    r:Show()
    return high
end
-- What the lines look like while the box is moved
local function sample()
    return { { icon = F.GOLD_ICON, name = L.FEED_MONEY, price = PN.Coins(1874), color = PN.TEXT },
        { icon = "Interface\\Icons\\INV_Fabric_Linen_01", name = L.FEED, n = "x3", price = PN.Coins(240), color = PN.TEXT,
            note = L.FEED_BAGS:format(23), tint = PN.MUTED, how = SOURCE.auction },
        { icon = "Interface\\Icons\\INV_Misc_Bone_01", name = L.FEED, price = PN.Coins(35), color = PN.MUTED,
            note = L.FEED_JUNK, tint = PN.MUTED, how = SOURCE.vendor } }, 2149
end
function R.Room()
    if PN.db.feedWhere ~= "own" and not R.moving and IsInRaid and IsInRaid() then return RAID / (PN.db.feedSize / 100) end
    return R.HIGH
end
-- The lines that are due go, the last second and a half of one fades
function R.Fade()
    if R.moving then return end
    local now, gone = GetTime(), false
    for i = #R.lines, 1, -1 do
        if now - R.lines[i].at >= R.SECONDS then table.remove(R.lines, i) gone = true end
    end
    if gone then return R.Draw() end
    local most = 0
    for i, line in ipairs(R.lines) do
        local a = math.max(0, math.min(1, (R.SECONDS - (now - line.at)) / R.FADE))
        if i <= (R.shown or 0) then f.rows[i]:SetAlpha(a) end
        most = math.max(most, a)
    end
    f.sheet:SetAlpha(most)
end
function R.Draw()
    if not PN.db then return end
    if not R.moving and not on() then R.lines = {} end
    local show = R.moving or #R.lines > 0
    if not f then
        if not show then return end
        build()
    end
    f:SetShown(show and true or false)
    f:EnableMouse(R.moving and true or false)
    if not show then return end
    f:SetScale(PN.db.feedSize / 100)
    local x, y
    if R.moving or PN.db.feedWhere == "own" then x, y = PN.db.feedX, PN.db.feedY else x, y = R.Place() end
    local k = f:GetScale()
    if R.x ~= x or R.y ~= y or R.k ~= k then
        R.x, R.y, R.k = x, y, k
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / k, -y / k)
    end
    local views, sum = {}, nil
    if R.moving then views, sum = sample() else
        for i = 1, math.min(R.ROWS, #R.lines) do views[i] = R.Line(R.lines[i]) end
        sum = R.Total()
    end
    local room, at, n = R.Room() - PAD - (sum and FOOT or 0), PAD / 2, 0
    for i, v in ipairs(views) do
        if at + (v.note and TWO or ONE) > room + PAD / 2 then break end
        at, n = at + fill(f.rows[i] or row(i), v, at), i
    end
    for i = n + 1, #f.rows do f.rows[i]:Hide() end
    R.shown = n
    f.word:SetShown(sum ~= nil)
    f.sum:SetText(sum and PN.Coins(sum) or "")
    f.sheet:SetHeight(at + PAD / 2 + (sum and FOOT or 0))
    if R.moving then
        f.sheet:SetAlpha(1)
        for i = 1, n do f.rows[i]:SetAlpha(1) end
    else R.Fade() end
end
