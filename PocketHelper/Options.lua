local _, ns = ...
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
    check("equip", "Надевать улучшения", "Сам надевает вещи из сумок, которые лучше надетых: персональные и те, что не привязываются.", gear)
    check("boe", "Надевать и непривязанные вещи",
        "Надевает и то, что станет персональным при надевании (зелёное и синее). Продать такую вещь потом нельзя. Эпические вещи сам не надевает.", gear)
    check("sell", "Продавать торговцу", "У торговца сам продаёт хлам и вещи, которые не лучше надетых и плохо идут на аукционе.")
    local spec = Settings.RegisterAddOnSetting(category, "PocketHelper_spec", "spec", ns.cdb, "string", "Специализация", "AUTO")
    Settings.CreateDropdown(category, spec, function()
        local c = Settings.CreateControlTextContainer()
        c:Add("AUTO", "Авто")
        local class = ns.Classes[ns.Class()]
        for _, key in ipairs(class and class.tabs or {}) do c:Add(key, ns.Specs[key].name) end
        if class and class.extra then c:Add(class.extra, ns.Specs[class.extra].name) end
        return c:GetData()
    end, "Для кого считать, что лучше. Авто смотрит на твои таланты.")
    if spec.SetValueChangedCallback then spec:SetValueChangedCallback(gear) end
    Settings.RegisterAddOnCategory(category)
end
