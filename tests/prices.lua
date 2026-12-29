-- Invented prices in the format of the optional addon PocketPrices (see PocketHelper/Data.lua): linen and made-up ids
local function line(first, n, from)
    local t = { first }
    for i = 1, n do t[#t + 1] = string.char(from:byte() + i % 14) end
    return table.concat(t)
end
PocketPrices = {
    Raw = { M1 = line("2589Q700000Q", 40, "K"), M2 = line("710000P", 40, "J"), M3 = line("720000R", 40, "L"),
        G1 = line("730000k", 5, "h"), G2 = line("740000k", 5, "h"), G3 = line("750000k", 5, "h") },
    VendorBetter = { [710005] = true },
}
