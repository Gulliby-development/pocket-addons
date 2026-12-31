"""Copies the rules of Gulli Farm Tracker into PocketNeats/Farm, with an own namespace and own saves.

    python3 tools/neats/build_farm.py <gulli-toolkit> <PocketNeats>

Nothing of the copy is edited by hand: run this again after a Farm Tracker update, then the tests.

The copy today is Farm Tracker 1.20.3 with the loot fixes of 1.21.1 and 1.21.2 (gulli-toolkit #1525, #1527) laid on it:
from 1.21.0 on its Core.lua also calls the gold ledger, the mobs and the routes, which are not copied.
"""
import re
import sys
from pathlib import Path

kit, out = Path(sys.argv[1]), Path(sys.argv[2]) / "Farm"
src = kit / "Gulli-FarmTrack"
out.mkdir(exist_ok=True)
read = lambda n: (src / n).read_text(encoding="utf-8")
version = re.search(r"## Version: (\S+)", read("Gulli-FarmTrack.toc"))[1]
def made_up(text):
    """The example names of the toolkit's comments become invented ones."""
    names = {}
    return re.sub(r"\bBullet [A-Z][a-z]+", lambda m: names.setdefault(m[0], ["Anna Frost", "Anna Snow"][min(len(names), 1)]), text)


MADE = f"-- From Gulli Farm Tracker {version} by tools/neats/build_farm.py. Do not edit by hand.\n"


def swap(text, old, new, times=1):
    """Replace exactly `times` places, or stop: the module changed under us."""
    assert text.count(old) == times, (old, text.count(old))
    return text.replace(old, new)


def own(text):
    """The first `local x, ns = ...` becomes our namespace."""
    text, n = re.subn(r"^local \w+, ns = \.\.\.$", 'local ns = select(2, ...).PN.Farm', text, count=1, flags=re.M)
    assert n == 1
    return text


def write(name, text):
    (out / name).write_text(MADE + made_up(text), encoding="utf-8")


def cut(text, first, last, extra=0):
    """The lines from the one that starts with `first` to the next that starts with `last`."""
    lines = text.split("\n")
    a = next(i for i, l in enumerate(lines) if l.startswith(first))
    b = next(i for i in range(a, len(lines)) if lines[i].startswith(last))
    return "\n".join(lines[a:b + extra]).rstrip() + "\n"


# the game layer
write("Game.lua", own(read("Game.lua")))

# the few rules of the skin the module calculates with
skin = read("Skin.lua")
de = cut(skin, "S.DE_GREEN", "-- ---------- sessions")
de = swap(de, "    local hud = hudState()\n    local set = hud and rawget(hud, key)\n", "    local set = sets[key]\n")
de = swap(de, "    if hud then rawset(hud, key, set) end\n", "    sets[key] = set\n")
write("Rules.lua", """local ns = select(2, ...).PN.Farm
local S = { UnitFullName = ns.Game.FullName }
ns.Skin = S
local addon = "PocketNeats"
local sets, bagFns, bagFrame, snap = {}, {}, nil, nil

""" + cut(skin, "local function priceNum", "function S.HasPrices", 1) + "\n" + de + "\n"
      + cut(skin, "S.RELOG_KEEP", "end", 1) + "\n"
      + cut(skin, "local function plainText", "end", 1) + cut(skin, "function S.FullName", "end", 1)
      + cut(skin, "function S.Char(", "end", 1) + "\n"
      + cut(skin, "local function copyDeep", "end", 1) + cut(skin, "local function badNumber", "end", 1)
      + cut(skin, "function S.FillDefaults", "end", 1) + "\n"
      + cut(skin, "function S.LastBag", "local function onBagEvent") + """
-- one reading of the bags, thrown away by every bag event
local function listen()
    if bagFrame then return end
    bagFrame = CreateFrame("Frame")
    for _, e in ipairs({ "BAG_UPDATE", "BAG_UPDATE_DELAYED", "BAG_CONTAINER_UPDATE", "PLAYER_ENTERING_WORLD" }) do
        pcall(bagFrame.RegisterEvent, bagFrame, e)
    end
    bagFrame:SetScript("OnEvent", function(_, event)
        snap = nil
        if event == "BAG_UPDATE_DELAYED" then for _, fn in pairs(bagFns) do fn() end end
    end)
end
function S.Bags(fresh)
    listen()
    if fresh or not snap then snap = readBags() end
    return snap
end
function S.BagCount(id) return S.Bags().count[id] or 0 end
function S.BagFree() return S.Bags().free[0] or 0 end
function S.OnBags(key, fn) listen() bagFns[key] = fn end
""")

# reference prices for a client without a price addon: the last source
write("Prices.lua", own("""local x, ns = ...
-- Reference prices come from an optional addon, PocketPrices (its format: PocketHelper/Data.lua)
local raw = type(PocketPrices) == "table" and type(PocketPrices.Raw) == "table" and PocketPrices.Raw
if not raw then return end
local LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
local market
local function read()
    market = {}
    for _, line in pairs(raw) do
        local at = 0
        for step, letter in line:gmatch("(%d*)(%a)") do
            at = at + (tonumber(step) or 1)
            market[at] = math.max(1, math.floor(1.3 ^ (LETTERS:find(letter, 1, true) - 1) + .5))
        end
    end
end
local list = ns.Skin.PRICE_SOURCES
list[#list + 1] = { name = "Pocket Neats", on = function() return true end, price = function(id)
    if not market then read() end
    return market[id], 0 -- a reference price, not what somebody asked that day
end }
"""))

# the texts, English under the game's own language; only these two take memory
loc = read("Locales.lua")
table = lambda lang: "{\n" + cut(loc, f"T.{lang} = {{", "}", 1).split("\n", 1)[1].rstrip()
write("Texts.lua", "local own = select(2, ...)\nlocal ns = own.PN.Farm\nlocal T = { en = " + table("en") + " }\n"
      + "".join(f'if own.Speaks("{lang}") then T.{lang} = {table(lang)} end\n' for lang in ("de", "es", "fr", "pl", "pt", "ru", "zh"))
      + "ns.L = setmetatable({}, { __index = function(_, k) return T[own.lang][k] or T.en[k] or k end })\n")

# the counting
core = own(read("Core.lua"))
core = core[:core.index('SLASH_GULLIFARMTRACK1 = ')]
core = swap(core, 'if a1 ~= ADDON then return end', 'if a1 ~= "PocketNeats" then return end')
core = swap(core, """        if type(GulliFarmTrackDB) ~= "table" then GulliFarmTrackDB = {} end
        if type(GulliFarmTrackCharDB) ~= "table" then GulliFarmTrackCharDB = {} end
        ns.db, ns.cdb = GulliFarmTrackDB, GulliFarmTrackCharDB
""", """        if type(PocketNeatsDB) ~= "table" then PocketNeatsDB = {} end
        if type(PocketNeatsCharDB) ~= "table" then PocketNeatsCharDB = {} end
        for _, saved in ipairs({ PocketNeatsDB, PocketNeatsCharDB }) do
            if type(saved.farm) ~= "table" then saved.farm = {} end
        end
        ns.db, ns.cdb = PocketNeatsDB.farm, PocketNeatsCharDB.farm
""")
core = swap(core, "        if not ns.db.hudHidden then ns.db.panel, ns.db.hudHidden = false, true end\n", "")
core = swap(core, "            if GulliToolkit and GulliToolkit.Notify then GulliToolkit.Notify(\"FarmTrack\", text) end\n", "")
assert "ADDON" not in core.replace("ADDON_LOADED", "")
write("Core.lua", core)
write("Places.lua", own(read("Farm.lua")))
for f in sorted(out.iterdir()):
    print(f.name, f.stat().st_size)
