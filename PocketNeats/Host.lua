-- Runs the engine of Engine/ (BattleText Forever, MIT): gives it the game's events and its settings,
-- and tells our Emit what kind of hit a line is.
local ADDON, ns = ...
local PN, BT, Parser = ns.PN, ns.BT, ns.Parser
local On = PN.On

-- Only what names your own hits stays on; its texts, sounds and notices are not ours
local OFF = { "outNames", "outNotes", "outHeals", "outMisses_", "inDamage", "inHeals", "inMisses", "inPower",
    "inPowerAll", "inOtherHeals", "nCombat", "nKill", "nXP", "nRep", "nHonor", "nLoot", "nMoney", "nSkill", "nSeals",
    "nBuffs", "nSummary", "nAlerts", "nCombo", "nDispels", "nCooldowns", "nInterrupts", "nStealth", "soundCrit",
    "soundKill", "warnHealth", "warnMana", "hideBlizzard", "hideXP", "friendPlates", "minimap", "loginMessage",
    "shareReminder", "startReminder", "debug", "petTag" }

-- Another addon that draws the same numbers: ours stay off
function PN.NumbersRival() return PN.Loaded("BattleTextForever") and "BattleText Forever" or nil end
function PN.NumbersOn() return PN.db and PN.db.numbers and not PN.NumbersRival() or false end

function PN.StartEngine()
    local db = PN.Copy(BT.DEFAULTS)
    for _, k in ipairs(OFF) do if db[k] ~= nil then db[k] = false end end
    -- learned by the engine, worth keeping between sessions
    if type(PN.db.engine.shieldAmounts) ~= "table" then PN.db.engine.shieldAmounts = {} end
    db.shieldAmounts = PN.db.engine.shieldAmounts
    db.filterIgnored = PN.db.engine.filterIgnored
    BT.db = db
    PN.ApplyEngine()
end
function PN.ApplyEngine()
    local on, taken = PN.NumbersOn(), PN.db.taken
    BT.db.enabled, BT.db.outDamage, BT.db.outMisses = on, on, on
    BT.db.inDamage, BT.db.inMisses = on and taken, on and taken
end

---------------------------------------------------------------------------
-- What the line is: noted while the engine shows one hit
local show, owner = BT.ShowUnitHit, BT.SwingOwner
function BT:ShowUnitHit(h, what, spell, area)
    self._hit = { h = h, what = what, spell = spell, area = area }
    if h.kind == "damage" and h.secret then PN.D.HiddenHit() end
    local ok, a = pcall(show, self, h, what, spell, area)
    self._hit = nil
    if not ok then error(a, 0) end
    return a
end
function BT:SwingOwner(h, hand)
    local pet, notYours = owner(self, h, hand)
    if self._hit then self._hit.pet, self._hit.notYours = pet, notYours end
    return pet, notYours
end

-- Every readable hit of mine also goes into our own count of the fight
local count = BT.CountSpell
function BT:CountSpell(name, n, crit, heal, icon)
    if not heal and not self.testing then
        PN.D.Hit(name, n, type(icon) == "string" and tonumber(icon:match("|T(%d+)")) or nil)
    end
    return count(self, name, n, crit, heal, icon)
end

---------------------------------------------------------------------------
local function when(fn)
    return function(...) if BT.db and BT.db.enabled then fn(...) end end
end
local function mine(fn)
    return when(function(unit, ...) if PN.Str(unit) == "player" then fn(...) end end)
end
On("PLAYER_LOGIN", function()
    if not PN.NumbersOn() then return end
    PN.RunEngine()
end)
function PN.RunEngine()
    if BT.built then return end
    Parser:Init()
    BT:BuildStartButton()
    BT:HookCombatLog()
    BT.built = true
    if BT.startButton then BT.startButton:SetScale(1.4) end
    BT:CheckLogFilter()
    C_Timer.NewTicker(3, function()
        if BT.db.enabled then BT:KeepLogFlowing() BT:CheckLogFilter() end
        if BT.filterButton and not InCombatLockdown() then BT.filterButton:SetScale(1.4) end
        PN.db.engine.filterIgnored = BT.db.filterIgnored
    end)
end
On("COMBAT_LOG_MESSAGE", when(function(a, b, c, d, e) BT:OnCombatLogMessage(a, b, c, d, e) end))
On("UNIT_COMBAT", when(function(a, b, c, d, e) BT:OnUnitCombat(a, b, c, d, e) end))
On("UNIT_SPELLCAST_SENT", mine(function(target, _, spell) BT:OnSpellSent(target, spell) end))
On("UNIT_SPELLCAST_SUCCEEDED", mine(function(_, spell) BT:OnSpellcast(spell) end))
On("NAME_PLATE_UNIT_REMOVED", when(function(unit) BT:RecordDeathEvent(unit) BT:CheckKill(unit, GetTime()) end))
On("GROUP_ROSTER_UPDATE", function() BT.groupAt = nil end)
On("PLAYER_SWING", when(function(a, b) BT:OnSwing(a, b) end))
On("UNIT_SPELLCAST_CHANNEL_START", mine(function(_, id)
    local name = PN.Num(id) and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
    if not PN.Str(name) then return end
    BT:SpellLists()
    BT:CastTo(id, name)
    BT:NoteHelpfulCast(id, name)
    BT:StartArea(name, id)
end))
On("UNIT_SPELLCAST_CHANNEL_STOP", mine(function(_, id) BT:StopArea(id) BT:StopChannelHeal(id) end))
On("UNIT_AURA", mine(function() BT:ScanShield() end))
On("PLAYER_EQUIPMENT_CHANGED", when(function(slot)
    if slot == 16 or slot == 17 then BT.dualWield = nil end
    BT:ScanItemShields()
end))
On("UNIT_INVENTORY_CHANGED", mine(function() BT:RescanGearSoon() end))
On("PLAYER_REGEN_DISABLED", when(function()
    BT:RemakeSpellLists()
    BT:ScanShield()
    BT:ScanItemShields()
    BT:SetStartMacro()
    BT:KeepLogFlowing()
    BT.fight = { start = GetTime(), damage = 0, heal = 0 }
    BT.actedInFight, BT.dryActs, BT.dryFrom, BT.tickLines = false, 0, nil, nil
end))
On("PLAYER_REGEN_ENABLED", when(function()
    BT:ScanShield()
    BT:ForgetOldDots()
    if BT.startPending then BT.startPending = nil BT:UpdateStartButton() end
    BT:CheckAutoStart()
    BT:SetStartMacro()
    BT.filterPending = nil
    BT:CheckLogFilter()
    BT:ScanItemShields()
    BT.fight = nil
end))
On("PLAYER_ENTERING_WORLD", when(function()
    BT:ScanShield()
    BT:ScanItemShields()
    BT:HookCombatLog()
    BT:KeepLogFlowing()
    BT:SetStartMacro()
    BT:UpdateStartButton()
    BT:CheckLogFilter()
end))
