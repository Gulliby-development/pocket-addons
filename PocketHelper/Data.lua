local _, ns = ...
-- Reference prices come from an optional addon, PocketPrices. Without it an item is priced by the live lots alone.
--   PocketPrices.Raw           M|G (material or gear) .. 1|2|3 (2, 8 or 24 h) -> [id step, 1 when left out][letter n]: 1.3^n copper
--   PocketPrices.VendorBetter  materials a vendor pays more for than the auction
local data = type(PocketPrices) == "table" and PocketPrices or {}
ns.Raw = type(data.Raw) == "table" and data.Raw or {}
ns.VendorBetter = type(data.VendorBetter) == "table" and data.VendorBetter or {}
