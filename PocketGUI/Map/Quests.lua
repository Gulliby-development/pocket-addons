-- A short list of the tracked quests in place of the game's quest tracker. The quest items stand beside it in a
-- column of their own: they are protected, so they change only out of a fight, while the words change at any time.
local _, ns = ...
local HG, M = ns.HG, ns.Map
local S, L = HG.S, M.L
local W, H, ITEM, MOST, LINES = 200, 200, 28, 4, 3
local f, items, mode, asked, tracker, hooked
local rows = {}
local GAP = 6
local beside -- while the guide leads (Guide/Guide.lua): { frame, w, h, room = how far down both may reach, used, list = the list stands under it,
-- items = our quest item buttons stay too, else Polestar shows its own }
local function under() if beside and beside.list then f:ClearAllPoints() f:SetPoint("TOPRIGHT", beside.frame, "BOTTOMRIGHT", 0, -GAP) end end

---------------------------------------------------------------------------
-- The game's tracker: seen through at once, hidden once no fight runs
local function sweep()
    local t = ObjectiveTrackerFrame
    if not t then return end
    if mode and mode ~= "game" then
        if not tracker then tracker = { alpha = HG.Num(t:GetAlpha()) or 1, shown = t:IsShown() } end
        t:SetAlpha(0)
        HG.AfterCombat("map:tracker", function() if mode ~= "game" and t:IsShown() then tracker.shown = true t:Hide() end end)
        if not hooked then
            hooked = true
            t:HookScript("OnShow", function() if mode ~= "game" then sweep() end end)
        end
    elseif tracker then
        t:SetAlpha(tracker.alpha)
        HG.AfterCombat("map:tracker", function()
            if mode ~= "game" or not tracker then return end
            local shown = tracker.shown
            tracker = nil
            if shown then t:Show() end
        end)
    end
end

---------------------------------------------------------------------------
-- What to show: { id, title, done, failed, led, lines = { text }, index, item = { link, icon, count } }
function M.QuestView()
    local list, Q = {}, C_QuestLog
    if not (Q and Q.GetNumQuestWatches) then return list end
    local led = C_SuperTrack and HG.Num(C_SuperTrack.GetSuperTrackedQuestID())
    for i = 1, HG.Num(Q.GetNumQuestWatches()) or 0 do
        local id = HG.Num(Q.GetQuestIDForQuestWatchIndex(i))
        local title = id and HG.Str(Q.GetTitleForQuestID(id))
        if title then
            local q = { id = id, title = title, led = id == led, lines = {} }
            local done, failed = Q.IsComplete(id), Q.IsFailed and Q.IsFailed(id)
            q.done = not HG.Secret(done) and done and true or false
            q.failed = not HG.Secret(failed) and failed and true or false
            if not (q.done or q.failed) then
                for _, o in ipairs(Q.GetQuestObjectives(id) or {}) do
                    local text = HG.Str(o.text)
                    if text and text ~= "" and not HG.Secret(o.finished) and not o.finished then q.lines[#q.lines + 1] = text end
                end
            end
            q.index = HG.Num(Q.GetLogIndexForQuestID(id))
            if q.index and GetQuestLogSpecialItemInfo then
                local link, icon, count, always = GetQuestLogSpecialItemInfo(q.index)
                if HG.Str(link) and (always or not q.done) then q.item = { link = link, icon = icon, count = HG.Num(count) } end
            end
            if q.led then table.insert(list, 1, q) else list[#list + 1] = q end
        end
    end
    return list
end

---------------------------------------------------------------------------
local function row(i)
    local r = rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, f)
    r:SetWidth(W)
    r.mark = r:CreateTexture(nil, "ARTWORK")
    r.mark:SetPoint("TOPLEFT", 0, -3) r.mark:SetPoint("BOTTOMLEFT", 0, 3) r.mark:SetWidth(2)
    r.mark:SetColorTexture(unpack(S.GOLD))
    r.title = S.Text(r, 14, S.GOLD, true)
    r.title:SetPoint("TOPLEFT", 6, -3) r.title:SetWidth(W - 10)
    r.title:SetJustifyH("LEFT") r.title:SetWordWrap(false)
    r.text = {}
    for k = 1, LINES do
        local t = S.Text(r, 12, S.TEXT)
        t:SetWidth(W - 16) t:SetJustifyH("LEFT") t:SetMaxLines(2)
        t:SetPoint("TOPLEFT", k == 1 and r.title or r.text[k - 1], "BOTTOMLEFT", 0, -2)
        r.text[k] = t
    end
    r:SetScript("OnClick", function(s)
        if s.quest and C_SuperTrack then C_SuperTrack.SetSuperTrackedQuestID(s.led and 0 or s.quest) end -- a second tap stops, like in the game's list
    end)
    r:SetScript("OnEnter", function(s)
        if GameTooltip:IsForbidden() then return end
        GameTooltip:SetOwner(s, "ANCHOR_LEFT") GameTooltip:SetText(s.title:GetText() or "") GameTooltip:AddLine(L.TRACK, .69, .62, .52) GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() if not GameTooltip:IsForbidden() then GameTooltip:Hide() end end)
    rows[i] = r
    return r
end

local function cooldown(b)
    if not (b.index and GetQuestLogSpecialItemCooldown) then return end
    local from, long = GetQuestLogSpecialItemCooldown(b.index)
    if HG.Num(from) and HG.Num(long) then b.wait:SetCooldown(from, long) end
end
local function build()
    f = CreateFrame("Frame", "PocketGUIQuests", UIParent)
    f:SetSize(W, H) f:SetFrameStrata("LOW")
    f.back = f:CreateTexture(nil, "BACKGROUND")
    f.back:SetPoint("TOPLEFT") f.back:SetPoint("TOPRIGHT")
    f.back:SetColorTexture(0, 0, 0, .5)
    f.more = S.Text(f, 11, S.MUTED)
    items = CreateFrame("Frame", "PocketGUIQuestItems", UIParent)
    items:SetSize(ITEM, H) items:SetFrameStrata("LOW")
    items.b = {}
    for i = 1, MOST do
        local b = CreateFrame("Button", "PocketGUIQuestItem" .. i, items, "SecureActionButtonTemplate")
        b:SetSize(ITEM, ITEM) b:SetPoint("TOPRIGHT", 0, -(i - 1) * (ITEM + 4))
        b:RegisterForClicks("AnyUp", "AnyDown")
        b:SetAttribute("type", "item")
        S.Box(b, nil, nil, 0)
        b.icon = S.Icon(b, ITEM - 2) b.icon:SetPoint("CENTER")
        b.count = S.Text(b, 12, S.TEXT, true) b.count:SetPoint("BOTTOMRIGHT", -2, 2)
        b.wait = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate") b.wait:SetAllPoints(b.icon)
        b:SetScript("OnEnter", function(s)
            if GameTooltip:IsForbidden() or not s.link then return end
            GameTooltip:SetOwner(s, "ANCHOR_LEFT") GameTooltip:SetHyperlink(s.link) GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() if not GameTooltip:IsForbidden() then GameTooltip:Hide() end end)
        b:Hide()
        items.b[i] = b
    end
    -- The items stand on the screen by themselves: anchored to the list they would lock it in a fight
    HG.Place{ key = "quests", title = L.QUESTS, part = "map", frame = f, x = 1024 - W, y = 186, w = W, h = H, icon = "Interface\\Icons\\INV_Misc_Book_09",
        lay = function(point, x, y, scale)
            f:SetScale(scale) f:ClearAllPoints()
            HG.UnderMap("quests", f, point, x, y, scale)
            under()
            local wide, high = W, H
            if beside then -- the items stand left of the guide's plate, anchored to the screen like before
                point, x, y, scale = HG.PlaceOf("guide")
                wide, high = beside.w, beside.h
                y, x = HG.Low("guide", point, y, scale), HG.Right("guide", point, x, scale)
            end
            items:SetSize(ITEM, high) items:SetScale(scale) items:ClearAllPoints()
            items:SetPoint(point, UIParent, point, x / scale + (point:find("LEFT") and -(ITEM + GAP) or point:find("RIGHT") and -(wide + GAP) or -(wide + ITEM) / 2 - GAP), y / scale)
        end }
end

local function drawItems(list)
    local n = 0
    for _, q in ipairs(mode == "list" and (not beside or beside.items) and list or {}) do
        if q.item and n < MOST then
            n = n + 1
            local b = items.b[n]
            b.link, b.index = q.item.link, q.index
            b:SetAttribute("item", q.item.link:match("item:%d+") or q.item.link)
            b.icon:SetTexture(q.item.icon)
            b.count:SetText(q.item.count and q.item.count > 1 and q.item.count or "")
            cooldown(b)
            b:Show()
        end
    end
    for i = n + 1, MOST do items.b[i].link, items.b[i].index = nil, nil items.b[i]:Hide() end
end

local function room() -- how tall the list may be
    if not beside then return H end
    return beside.list and math.min(H, (beside.room or beside.h) - beside.used - GAP) or 0
end
function M.QuestDraw()
    asked = false
    if not f or mode ~= "list" then return end
    local H = room()
    local list = M.QuestView()
    local y, n = 0, 0
    for i, q in ipairs(list) do
        local r = row(i)
        r.quest, r.led = q.id, q.led
        r.title:SetText(q.title)
        r.title:SetTextColor(unpack(q.done and S.GOOD or q.failed and S.BAD or S.GOLD))
        r.mark:SetShown(q.led)
        local words = q.done and { L.READY } or q.failed and { L.FAILED } or q.lines
        local h = 3 + (HG.Num(r.title:GetStringHeight()) or 13)
        for k, t in ipairs(r.text) do
            t:SetText(words[k] or "") t:SetShown(words[k] ~= nil)
            t:SetTextColor(unpack(q.done and S.GOOD or q.failed and S.BAD or S.TEXT))
            if words[k] then h = h + 2 + (HG.Num(t:GetStringHeight()) or 12) end
        end
        h = math.max(ITEM, h + 4)
        if n == MOST or y + h > H - 16 and (n > 0 or beside) then break end
        r:SetHeight(h) r:ClearAllPoints() r:SetPoint("TOPLEFT", 0, -y) r:Show()
        y, n = y + h, n + 1
    end
    for i = n + 1, #rows do rows[i]:Hide() end
    f.more:SetShown(#list > n)
    if #list > n then
        f.more:SetFormattedText(L.MORE, #list - n)
        f.more:ClearAllPoints() f.more:SetPoint("TOPLEFT", 6, -y)
        y = y + 16
    end
    f.back:SetHeight(math.max(1, y))
    f:SetShown(n > 0)
    HG.AfterCombat("map:items", function() drawItems(M.QuestView()) end)
end
-- The guide came, went or changed its height
function M.Beside(t)
    local same = (t ~= nil) == (beside ~= nil) and (not t or t.list == beside.list and t.items == beside.items and t.used == beside.used and t.room == beside.room)
    beside = t
    if same or not f then return end
    under() -- the list itself is not protected: in a fight only the items wait
    HG.Lay("quests")
    M.QuestDraw()
end
-- Quest events come in bursts
local function ask()
    if asked or mode ~= "list" then return end
    asked = true
    C_Timer.After(.2, M.QuestDraw)
end

function M.Quests(want)
    mode = (want == "list" or want == "none") and want or "game"
    sweep()
    if mode == "list" then
        if f then M.QuestDraw() return end
        HG.AfterCombat("map:build", function() if mode == "list" and not f then build() end M.QuestDraw() end)
    elseif f then
        f:Hide()
        HG.AfterCombat("map:items", function() drawItems({}) end)
    end
end

for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "QUEST_WATCH_LIST_CHANGED", "SUPER_TRACKING_CHANGED", "BAG_UPDATE_DELAYED" }) do HG.On(event, ask, "map") end
HG.On("BAG_UPDATE_COOLDOWN", function() if items and mode == "list" then for _, b in ipairs(items.b) do cooldown(b) end end end, "map")
