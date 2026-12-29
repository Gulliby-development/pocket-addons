"""Writes PocketHelper/Dungeons.lua: the quests of each dungeon, from Gulli Dungeon Journal's data
(QuestieDB, GPLv3). Run from the top of the repository: python3 tools/helper/build_dungeons.py ../gulli-toolkit"""
import re
import subprocess
import sys

root = sys.argv[1]
# The instance ids of the classic dungeons and the open raids; WoW Forever's own go by name.
MAPS = {"RFC": 389, "WC": 43, "DM": 36, "SFK": 33, "BFD": 48, "STOCKS": 34, "GNOMER": 90, "RFK": 47, "SM": 189, "RFD": 129,
        "ULDA": 70, "ZF": 209, "MARA": 349, "ST": 109, "BRD": 230, "LBRS": 229, "UBRS": 229, "DME": 429, "DMW": 429, "DMN": 429,
        "SCHOLO": 289, "STRATL": 329, "STRATU": 329, "HYJAL": 2981, "BARROW": 3052, "ONYXIA": 249}
source = open(root + "/tools/dungeonprep/build_data.py", encoding="utf-8").read()
rows = re.findall(r'^    \("(\w+)", \[([\d, ]+)\], "([^"]+)", \d+, \d+\),', source, re.M)
lua = """local ns = {} loadfile(arg[1] .. "/Gulli-DungeonPrep/Data.lua")("x", ns)
for key, list in pairs((ns.D or ns.Data).byDungeon) do io.write(key, " ", table.concat(list, ","), "\\n") end"""
out = subprocess.run(["lua5.1", "-", root], input=lua, capture_output=True, text=True, check=True).stdout
quests = {k: [int(x) for x in v.split(",") if x] for k, _, v in (line.partition(" ") for line in out.splitlines())}
places = {}
for key, areas, name in rows:
    at = MAPS.get(key) or key
    p = places.setdefault(at, {"areas": set(), "quests": set(), "names": []})
    p["areas"].update(int(a) for a in areas.split(","))
    p["quests"].update(quests[key])
    p["names"].append(name)
with open("PocketHelper/Dungeons.lua", "w", encoding="utf-8") as f:
    f.write("local _, ns = ...\n-- Made by tools/helper/build_dungeons.py, do not edit. Quests that belong to a dungeon or raid.\n"
            "-- Quest data (c) the Questie team and contributors, GPLv3. map: the instance; areas: its area ids.\nns.DungeonQuests = {\n")
    for at, p in sorted(places.items(), key=lambda x: str(x[0])):
        f.write('    { %sareas = { %s }, quests = " %s " }, -- %s\n' % ("map = %d, " % at if isinstance(at, int) else "",
                ", ".join(map(str, sorted(p["areas"]))), " ".join(map(str, sorted(p["quests"]))), ", ".join(p["names"])))
    f.write("}\n")
print(len(places), "places", sum(len(p["quests"]) for p in places.values()), "quests")
