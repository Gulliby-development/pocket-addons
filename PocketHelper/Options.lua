local _, ns = ...
local L = ns.L
-- The page under Options > AddOns.

function ns.BuildOptions()
    if not (Settings and Settings.RegisterVerticalLayoutCategory) then return end
    local category = Settings.RegisterVerticalLayoutCategory("Pocket Helper")
    local function check(key, name, tip, changed)
        local s = Settings.RegisterAddOnSetting(category, "PocketHelper_" .. key, key, ns.db, "boolean", name, ns.Defaults[key])
        Settings.CreateCheckbox(category, s, tip)
        if changed and s.SetValueChangedCallback then s:SetValueChangedCallback(changed) end
    end
    local function gear() ns.CheckGear() end
    check("equip", L.A_EQUIP, L.O_EQUIP_D, gear)
    check("boe", L.O_BOE,
        L.O_BOE_D, gear)
    check("sell", L.A_SELL, L.O_SELL_D)
    check("hidePole", L.O_POLE, L.O_POLE_D, function() ns.PoleBag() end)
    local spec = Settings.RegisterAddOnSetting(category, "PocketHelper_spec", "spec", ns.cdb, "string", L.SPEC, "AUTO")
    Settings.CreateDropdown(category, spec, function()
        local c = Settings.CreateControlTextContainer()
        c:Add("AUTO", L.AUTO)
        local class = ns.Classes[ns.Class()]
        for _, key in ipairs(class and class.tabs or {}) do c:Add(key, ns.Specs[key].name) end
        if class and class.extra then c:Add(class.extra, ns.Specs[class.extra].name) end
        return c:GetData()
    end, L.SPEC_D)
    if spec.SetValueChangedCallback then spec:SetValueChangedCallback(gear) end
    Settings.RegisterAddOnCategory(category)
end
