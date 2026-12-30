# plates: nameplates

File: `Plates/Plates.lua`; test `tests/gui/parts/plates.lua`. The nameplates stay the game's: we only write game settings and lay one frame of ours over the target's plate.

- Three sets: `solo` (thin, 125%, the one at first), `dungeon` (big spell, 100%, threat), `large` (modern, 140%, own debuffs 140%, threat).
- By hand: the style, one of the game's five sizes (75, 100, 125, 140, 160%), debuffs from 70 to 140%, details of the spell, threat, debuffs, class colour of enemies, friendly plates, the gold mark of the target.
- The player's own values are kept and come back when the part goes off; what the player changed since stays. Settings made of several bits (spell, threat, auras) are kept bit by bit in `db.bits`.
- The part steps back for Plater, Platynator, EasyDefaultPlates and EllesmereUINameplates.

For the setup window: `HG.Plates.PRESETS`, `STYLES`, `SIZES`; `HG.Plates.Preset(name)`, `HG.Plates.Set(key, value)`; values in `HG.DB("plates")`: `preset` (`own` after a change by hand), `style`, `size` (1 to 5), `auras`, `casts`, `threat`, `debuffs`, `class`, `friendly`, `mark`.

Look at on a console:

1. Each set changes the plates at once, without a `/reload`.
2. The gold mark lies exactly on the target's plate in all four styles and goes with the target.
3. Friendly plates are hidden; `friendly` brings back what was there.
4. With the part off the game's settings are as before, after a new login too.

Limit: when the addon is deleted without switching the part off, our values stay in the game.
