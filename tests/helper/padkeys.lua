-- The gamepad bars for the buttons tab: what the tests and the pictures share. P(W) puts them in; P.bars is what they hold.
local P = { NAMES = {
    [679] = "Holy Strike", [407632] = "Hammer of the Righteous", [20271] = "Judgement", [1310994] = "Swift Judgement", [26573] = "Consecration", [20925] = "Holy Shield",
    [879] = "Exorcism", [24275] = "Hammer of Wrath", [2812] = "Holy Wrath", [20473] = "Holy Shock", [20216] = "Divine Favor", [1310911] = "Light's Vigil", [1328548] = "Oath of Light", [1310897] = "Voice of Truth",
    [1311649] = "Seal of Fury", [20166] = "Seal of Wisdom", [20165] = "Seal of Light", [20375] = "Seal of Command", [21084] = "Seal of Righteousness", [21082] = "Seal of the Crusader", [20164] = "Seal of Justice",
    [25780] = "Righteous Fury", [1311015] = "Templar's Bulwark", [642] = "Divine Shield", [498] = "Divine Protection", [633] = "Lay on Hands", [853] = "Hammer of Justice", [20066] = "Repentance",
    [19750] = "Flash of Light", [635] = "Holy Light", [4987] = "Cleanse", [1152] = "Purify", [7328] = "Redemption", [2878] = "Turn Undead", [19752] = "Divine Intervention", [5502] = "Sense Undead",
    [19740] = "Blessing of Might", [19742] = "Blessing of Wisdom", [20217] = "Blessing of Kings", [20911] = "Blessing of Sanctuary", [1038] = "Blessing of Salvation", [19977] = "Blessing of Light", [1044] = "Blessing of Freedom", [1022] = "Blessing of Protection", [6940] = "Blessing of Sacrifice",
    [7294] = "Retribution Aura", [465] = "Devotion Aura", [19746] = "Concentration Aura", [19876] = "Shadow Resistance Aura", [19888] = "Frost Resistance Aura", [19891] = "Fire Resistance Aura",
    [23214] = "Summon Charger", [1296534] = "Summon Forsaken Charger", [13819] = "Summon Warhorse", [1279399] = "Summon Warhorse", [7744] = "Will of the Forsaken", [20577] = "Cannibalize", [20594] = "Stoneform", [20600] = "Perception",
    [10332] = "Holy Strike", [2018] = "Blacksmithing" },
    -- an undead paladin of level 45, Protection
    KNOWS = { 10332, 20271, 26573, 20925, 879, 24275, 1311649, 20166, 20165, 21084, 21082, 20164, 25780, 1311015, 642, 498, 633, 853, 19750, 635, 4987, 1152, 7328, 2878,
        19740, 19742, 20217, 1038, 1044, 1022, 7294, 465, 19746, 19876, 19888, 19891, 7744, 20577 } }
P.ICONS = { [21082] = "Spell_Holy_HolySmite", [6940] = "Spell_Holy_SealOfSacrifice", [10332] = "INV_Sword_01", [20271] = "Spell_Holy_RighteousFury", [26573] = "Spell_Holy_InnerFire", [20925] = "Spell_Holy_BlessingOfProtection", [879] = "Spell_Holy_Excorcism_02", [24275] = "Ability_ThunderClap",
    [1311649] = "Spell_Holy_SealOfFury", [20166] = "Spell_Holy_RighteousnessAura", [20165] = "Spell_Holy_HealingAura", [21084] = "Ability_ThunderBolt", [25780] = "Spell_Holy_SealOfFury", [1311015] = "INV_Shield_05",
    [642] = "Spell_Holy_DivineIntervention", [498] = "Spell_Holy_Restoration", [633] = "Spell_Holy_LayOnHands", [853] = "Spell_Holy_SealOfMight", [19750] = "Spell_Holy_FlashHeal", [635] = "Spell_Holy_HolyBolt",
    [4987] = "Spell_Holy_Renew", [7328] = "Spell_Holy_Resurrection", [19740] = "Spell_Holy_FistOfJustice", [19742] = "Spell_Holy_SealOfWisdom", [20217] = "Spell_Magic_MageArmor", [1038] = "Spell_Holy_SealOfSalvation",
    [1044] = "Spell_Holy_SealOfValor", [1022] = "Spell_Holy_SealOfProtection", [7294] = "Spell_Holy_AuraOfLight", [1279399] = "Spell_Nature_Swiftness", [7744] = "Spell_Shadow_RaiseDead", [20577] = "Ability_Racial_Cannibalize" }
local FIRST = 501
-- class -> every spell its plans name, with the key as the name where no real one is known
function P.Learn(plans, racials, class)
    local out = {}
    for _, list in ipairs({ plans[class].spells, racials }) do for key, id in pairs(list) do P.NAMES[id] = P.NAMES[id] or key out[#out + 1] = id end end
    for key, id in pairs(plans[class].mounts or {}) do P.NAMES[id] = P.NAMES[id] or key end
    for _, id in ipairs(plans[class].own and plans[class].own.spells or {}) do P.NAMES[id] = P.NAMES[id] or "form " .. id out[#out + 1] = id end
    table.sort(out)
    return out
end
function P.Install(W, knows, class)
    P.bars = {}
    local bars, held = P.bars, nil
    W.class, W.spellNames, W.book = class or "PALADIN", P.NAMES, {}
    for _, id in ipairs(knows or P.KNOWS) do W.book[#W.book + 1] = { id = id, name = P.NAMES[id] } end
    if not class then
        W.book[#W.book + 1] = { id = 679, name = "Holy Strike", low = true }
        W.book[#W.book + 1] = { id = 6940, name = "Blessing of Sacrifice", future = true }
    end
    W.spells = { [1279399] = true }
    C_GamepadUI = { GetFirstGamepadActionStorageSlotIndex = function() return FIRST end, GetFirstGamepadActionBarStorageSlotIndexForActiveStance = function() return P.stance end, IsValidGamepadActionStorageSlotIndex = function(a) return a >= FIRST and a < FIRST + 84 end }
    Enum.InputDeviceInterfaceType = { Gamepad = 2 } C_InputInterfaceStyle = { GetCurrentStyle = function() return 2 end }
    GamepadMainActionBarFrame = { PageUnit = { GetCurrentPage = function() return P.page or 1 end } }
    local function calm(what) if W.combat then error("blocked in a fight: " .. what) end end
    GetActionInfo = function(a) local b = bars[a] if b then return b[1], b[2] end end
    GetActionText = function(a) return bars[a] and bars[a][3] end
    GetActionTexture = function(a) return bars[a] and bars[a][4] end
    GetCursorInfo = function() if held then return held[1], held[2] end end
    ClearCursor = function() held = nil end
    C_Spell.PickupSpell = function(id) calm("PickupSpell") if id ~= P.refused then held = P.mounts and P.mounts[id] and { "summonmount", P.mounts[id] } or { "spell", id } end end
    C_Spell.GetSpellTexture = function(id) return "Interface\\Icons\\" .. (P.ICONS[id] or "INV_Misc_QuestionMark") end
    P.macros = {} -- index -> { name, icon, body }; the character's own from 121 on
    MAX_ACCOUNT_MACROS = 120
    GetNumMacros = function() local a, b = 0, 0 for i in pairs(P.macros) do if i > 120 then b = b + 1 else a = a + 1 end end return a, b end
    GetMacroInfo = function(i) local m = P.macros[i] if m then return m[1], m[2], m[3] end end
    GetMacroIndexByName = function(n) for i, m in pairs(P.macros) do if m[1] == n then return i end end return 0 end
    C_Item.PickupItem = function(id) calm("PickupItem") held = { "item", id } end
    PickupMacro = function(i) calm("PickupMacro") local m = P.macros[i] held = m and { "macro", i, m[1], m[2] } end
    -- the spellbook's button for a row of spells; P.Flyout(id, name, ids) puts one into the book
    Enum.SpellBookItemType.Flyout = 4
    P.flyouts = {}
    P.Flyout = function(id, name, ids) P.flyouts[id] = { name, ids } W.book[#W.book + 1] = { flyout = id } end
    C_SpellBook.GetSpellBookItemType = function(i) return W.book[i].flyout and 4 or W.book[i].future and 2 or 1 end
    C_SpellBook.GetSpellBookItemInfo = function(i) local b = W.book[i] return b.flyout and { actionID = b.flyout, iconID = "Interface\\Icons\\Spell_Holy_FistOfJustice", name = P.flyouts[b.flyout][1] } or { spellID = b.id, name = b.name } end
    C_SpellBook.PickupSpellBookItem = function(i) calm("PickupSpellBookItem") held = { "flyout", W.book[i].flyout } end
    GetFlyoutInfo = function(id) local f = P.flyouts[id] if f then return f[1], "", #f[2], true end end
    GetFlyoutSlotInfo = function(id, n) local s = P.flyouts[id][2][n] return s, nil, s ~= 6940, P.NAMES[s] end
    PickupAction = function(a) calm("PickupAction") held, bars[a] = bars[a], nil end
    PlaceAction = function(a) calm("PlaceAction") assert(a >= FIRST and a < FIRST + 84 or P.stance and a >= P.stance and a < P.stance + 8, "no such place") local was = bars[a] bars[a], held = held, was end
end
return P
