-- The part of the engine that draws, replaced by our own (Numbers.lua): here are only the
-- functions the matching asks for. Area names go through as they are, so Emit knows the kind.
local ADDON, ns = ...
local BT, S = ns.BT, ns.S
local Str, Num = S.Str, S.Num

function BT:Area(kind) return kind end
function BT:HealArea(kind) return kind end
function BT:HealShown() return false end
function BT:HealedName() return "" end
function BT:SelectArea() end
function BT:FontPath() return STANDARD_TEXT_FONT end
function BT:OutlineFlags() return "OUTLINE" end
function BT:CritColor(_, color) return color end
function BT:OutCritColor(color) return color end
function BT:VerifyLine() end
function BT:VerifyRecord() end

function BT:BigCrit(crit, n)
    if not crit then return false end
    n = Num and Num(n)
    return not n or n >= (self.db and self.db.minCrit or 0)
end

function BT:UnitFromGUID(guid)
    guid = Str and Str(guid)
    if not guid or not UnitTokenFromGUID then return nil end
    local ok, unit = pcall(UnitTokenFromGUID, guid)
    return ok and Str(unit) or nil
end

-- Numbers.lua puts the real one in its place
function BT:Emit() end
