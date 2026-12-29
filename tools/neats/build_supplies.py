"""Copies the consumables list of Pocket Helper into PocketNeats/SuppliesData.lua.

    python3 tools/neats/build_supplies.py <PocketHelper/BuffData.lua> <PocketNeats>

Nothing of the copy is edited by hand: run this again when Pocket Helper's list changes, then the tests.
"""
import sys
from pathlib import Path

text = Path(sys.argv[1]).read_text(encoding="utf-8")
assert text.count("ns.BuffItems = {") == 1
rows = text.split("ns.BuffItems = {", 1)[1]
Path(sys.argv[2], "SuppliesData.lua").write_text(
    "-- Made by tools/neats/build_supplies.py, do not edit. Item id -> kind, level, what it gives.\n"
    "-- From Forever Buff Advisor, Copyright (c) 2026 Grimnix, MIT (LICENSES.txt), by way of Pocket Helper.\n"
    "select(2, ...).PN.BUFF_ITEMS = {" + rows, encoding="utf-8", newline="\n")
