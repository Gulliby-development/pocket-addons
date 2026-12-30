"""Copies the routes, the marks and the drawing on the ground of Gulli Gathering into PocketNeats/Gather, with an own
namespace and own saves. Left out: its window, panel, farm map, tracking swap, live scanner (no cursor reaches the minimap on a gamepad) and the light on a node
(it changes the soft target settings the gamepad controls live on).

    python3 tools/neats/build_gather.py <gulli-toolkit> <PocketNeats>

Nothing of the copy is edited by hand: run this again after a Gathering update, then the tests. Skin.lua and Host.lua
in that folder are ours and are not touched.
"""
import re
import shutil
import sys
from pathlib import Path

kit, addon = Path(sys.argv[1]), Path(sys.argv[2])
src, out = kit / "Gulli-Gathering", addon / "Gather"
(out / "Art").mkdir(parents=True, exist_ok=True)
read = lambda n: (src / n).read_text(encoding="utf-8")
version = re.search(r"## Version: (\S+)", read("Gulli-Gathering.toc"))[1]
MADE = f"-- From Gulli Gathering {version} by tools/neats/build_gather.py. Do not edit by hand.\n"
ART = "Interface\\\\AddOns\\\\PocketNeats\\\\Gather\\\\Art\\\\"


def swap(text, old, new, times=1):
    """Replace exactly `times` places, or stop: the module changed under us."""
    assert text.count(old) == times, (old, text.count(old))
    return text.replace(old, new)


def own(text):
    """The first `local x, ns = ...` becomes our namespace."""
    text, n = re.subn(r"^local \w+, ns = \.\.\.$", "local ns = select(2, ...).PN.Gather", text, count=1, flags=re.M)
    assert n == 1
    return text


def drop(text, first, last):
    """Without the text from `first` up to, not including, `last`."""
    a = text.index(first)
    return text[:a] + text[text.index(last, a):]


def write(name, text):
    (out / name).write_text(MADE + own(text), encoding="utf-8", newline="\n")


def cut(text, first, last, extra=0):
    lines = text.split("\n")
    a = next(i for i, l in enumerate(lines) if l.startswith(first))
    b = next(i for i in range(a, len(lines)) if lines[i].startswith(last))
    return "\n".join(lines[a:b + extra])


for name in ("Nodes", "Data", "Routes", "Yields", "Gold", "GroundKit", "GroundTrack", "GroundPath", "GroundRoute",
             "GroundMarker"):
    write(name + ".lua", read(name + ".lua"))

# The texts, English under the game's own language; only these two take memory
loc = read("Locales.lua")
table = lambda lang: "{\n" + cut(loc, f"T.{lang} = {{", "}", 1).split("\n", 1)[1].rstrip()
texts = ("local own = select(2, ...)\nlocal ns = own.PN.Gather\nlocal T = { en = " + table("en") + " }\n"
         + "".join(f'if own.Speaks("{lang}") then T.{lang} = {table(lang)} end\n' for lang in ("de", "es", "fr", "pl", "pt", "ru", "zh"))
         + "ns.L = setmetatable({}, { __index = function(_, k) return T[own.lang][k] or T.en[k] or k end })\n")
(out / "Texts.lua").write_text(MADE + texts, encoding="utf-8", newline="\n")

# The rules, without the hub, the slash command and the events (Host.lua has ours)
core = read("Core.lua")
core = core[:core.index("-- The hub ---")]
core = swap(core, 'ns.ICON = "Interface\\\\AddOns\\\\Gulli-Gathering\\\\icon"',
            'ns.ICON = "Interface\\\\Icons\\\\INV_Misc_Flower_02"')
# a ride is learned from also while nothing is tracked
core = swap(core, "if ns.paused or not (ns.cdb and GetUnitSpeed", "if not (ns.cdb and GetUnitSpeed")
write("Core.lua", core)

# The loop: its waypoint is there only while something is shown
loop = swap(read("Loop.lua"), "if not (stop and ns.db.waypoint) then return unpin() end",
            "if ns.paused or not (stop and ns.db.waypoint) then return unpin() end")
write("Loop.lua", loop)

# The ground data: our own folders where they are, else those of Gulli Gathering Ground
ground = read("Ground.lua")
ground = swap(ground, "-- seconds before a data add-on", """-- (Pocket Neats: its own copy of the data comes first)
local function dataAddon(instance)
	local name = DATA_ADDON[instance]
	local own = name and name:gsub("^Gulli%-GatheringGround", "PocketNeats_Ground")
	local there = C_AddOns and C_AddOns.DoesAddOnExist
	return own and there and there(own) and own or name
end
-- seconds before a data add-on""")
ground = swap(ground, "local name = DATA_ADDON[instance]\n\tif not name", "local name = dataAddon(instance)\n\tif not name", 2)
write("Ground.lua", ground)

for name in ("GroundDots", "Circle", "Pins", "Ping"):
    text = swap(read(name + ".lua"), "Interface\\\\AddOns\\\\Gulli-Gathering\\\\Art\\\\", ART)
    if name == "Circle":
        text = swap(text, '"GulliGatheringCircle"', '"PocketNeatsGatherCircle"')
    if name == "Pins":
        # the mouse: tooltips, the bar on the map and clicks on the stops
        text = drop(text, "-- What a stop's or a place's tooltip says", "-- The world map ---")
        text = drop(text, "-- the map's own (a waypoint,", "local wm = {")
        text = drop(text, "local function over(parent", "local function hideAll()")
        text = drop(text, "-- The dot under the cursor names itself", "function ns.HookWorldMap()")
        text = text[:text.index("-- Tooltips of the game world ---")]
        a = text.index('        local b = ns.StopMark(layer, "Button")')
        b = text.index("    -- the map changes its zoom")
        text = text[:a] + "        return ns.StopMark(layer)\n    end)\n" + text[b:]
        text = swap(text, "        ns.HoverMap()\n", "")
        text = swap(text, "    if not wm.top then buildPanels() end\n", "")
        # a route only looked at (ns.preview) goes when the map closes
        text = swap(text, 'function() ns.HoverMap(true) end', "function() ns.preview, ns.picked = nil, nil end")
        text = swap(text, "    if wm.top then wm.top:Hide(); wm.low:Hide() end\n", "")
        text = swap(text, "            passClicks(b, following)\n", "")
        text = swap(text, "    paintPanels(route, stops, following)\n", "")
        text = swap(text, "    if ns.paused or not (ns.db.worldMap and id and R.Zone(id)) then return hideAll() end",
                    "    if ns.paused and not ns.preview or not (ns.db.worldMap and id and R.Zone(id)) then return hideAll() end")
        text = swap(text, "        if ns.paused or not ns.db or not (wm.layer or build(self)) then return end",
                    "        if ns.paused and not ns.preview or not ns.db or not (wm.layer or build(self)) then return end")
    write(name + ".lua", text)

for name in ("Always", "Often", "Rare", "Spot", "Halo", "Arrow", "Circle", "Empty", "GroundBeam", "GroundDot", "GroundRing"):
    shutil.copyfile(src / "Art" / f"{name}.tga", out / "Art" / f"{name}.tga")
for name in ("Round", "Glow"):
    shutil.copyfile(src / "Media" / f"{name}.tga", out / "Art" / f"{name}.tga")
print("Gathering", version, "->", out)
