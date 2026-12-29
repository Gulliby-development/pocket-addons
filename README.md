# Pocket Add-ons

Three World of Warcraft addons for WoW Forever on a handheld console with a gamepad. Each one works alone; together they make the whole screen fit a small display.

| Addon | What it does | Open it |
|---|---|---|
| **Pocket GUI** | The screen itself: unit frames, bars, chat with counts of unread messages, map with a menu of addon buttons and online friends, quests, nameplates. You can move every part. | `/pg` |
| **Pocket Helper** | The routine: puts on upgrades, sells junk, posts at the auction house, finds a dungeon group, takes quests. | `/ph` or the minimap button |
| **Pocket Neats** | A combat meter, damage numbers with icons, a farm counter, gathering routes, a strip of consumables. | `/pn` or a tap on the counter |

They are made and tested on a 4:3 screen (1024x768) with the game's gamepad interface. They are young: expect rough edges. They speak English, Deutsch, Español, Français, Polski, Português, Русский and 中文, and follow the language of the game.

## Install

1. Open [Releases](https://github.com/Gulliby-development/pocket-addons/releases) and download the zip of the addon you want.
2. Unpack it into `World of Warcraft/_forever_/Interface/AddOns`.
3. Start the game anew. A `/reload` does not see new files.

## Questions

**I had Handheld GUI.** Pocket GUI is the same addon under a new name. Do not run both: while the old one is on, Pocket GUI steps back. To keep your settings, copy `HandheldGUI.lua` to `PocketGUI.lua` in `WTF/Account/<account>/SavedVariables` while the game is closed, then remove the old folder.

**It does not show a part I expect.** A part steps back when another addon already does the same. The setup window says so.

<details>
<summary>For developers</summary>

- One folder is one addon. The rules are in [AGENTS.md](AGENTS.md).
- Tests: `sh tools/ci/check.sh` (needs Lua 5.1).
- Releases: the Release workflow, one addon at a time.
- The way drawn on the ground needs a data package of about 107 MB. It is not in this repository. The folders `PocketNeats_Ground_*` or those of Gulli Gathering Ground both work.

</details>

## Licence

[GPL-3.0](LICENSE). What comes from other projects is named in the `LICENSES.txt` of each addon, with its own licence.
