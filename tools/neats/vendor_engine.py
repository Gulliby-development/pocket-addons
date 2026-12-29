#!/usr/bin/env python3
"""Copies the hit matching of BattleText Forever (MIT) into PocketNeats/Engine.
Usage: python3 -I tools/neats/vendor_engine.py <BattleTextForever checkout> [commit]
Only names are changed, so an update of the original is one run of this script."""
import pathlib, sys
src = pathlib.Path(sys.argv[1])
commit = sys.argv[2] if len(sys.argv) > 2 else "unknown"
out = pathlib.Path(__file__).resolve().parent.parent / "PocketNeats" / "Engine"
FILES = ["Locales/Locales.lua", "Locales/ruRU.lua", "Parse.lua", "Core.lua", "Incoming.lua",
         "Spells.lua", "Alerts.lua", "Attribution.lua", "Notices.lua"]
HEAD = ("-- Taken from BattleText Forever (github.com/severd8/battletextforever, commit %s),\n"
        "-- MIT, Copyright (c) 2026 severd8; the licence is in LICENSES.txt. Only the names are changed.\n"
        "-- Written by tools/neats/vendor_engine.py, never by hand.\n") % commit[:10]
for f in FILES:
    text = (src / f).read_text(encoding="utf-8")
    text = text.replace("BattleTextForever", "PocketNeatsBT")
    text = text.replace("BattleText Forever", "Pocket Neats").replace("BattleText", "Pocket Neats")
    (out / pathlib.Path(f).name).write_text(HEAD + text, encoding="utf-8", newline="\n")
print("ok", len(FILES))
