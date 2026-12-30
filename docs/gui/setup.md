# setup: the window, moving frames, layouts, the first setup

Folder `Setup/`; test `tests/gui/parts/setup.lua`; pictures `tests/gui/setup-shoot.lua`.

- `/pg` or the Setup button opens one page of four rows: **Layout**, **Move the frames**, **What is on** (the parts in groups; the arrow or X opens a part's settings) and **More** (export, import, build the game's layout anew, bring the old one back, old addons, the first setup). A fifth row shows only while the game's frames stand elsewhere than they should.
- Layouts (`HG.Shape()` in `Places.lua`): `4x3`, `16x9` and `tight` (4:3 on a wide screen, everything closer to the middle). There is one set of default places, drawn on the 1024 by 768 board: a frame holds to the middle or to an edge (`HG.Home`). The test "the middle stays in the middle" lists which is which, and a new place joins it.
- "Own" is a layout with the player's places over it (`HG.db.places[layout]`, `setup.game[layout]`). They can be taken away and brought back (`HG.SetLayout(tight, own)`); a reset asks first.
- Plates of other addons know one place. When the layout changes, it is noted in `HG.db.guests` and comes back with that layout.
- **Move the frames**: the game stays in sight. A finger drags. L1/R1 choose a frame, the D-pad moves it (by 8, or 1 with "fine"), X/Y change the size, B asks whether to save. A frame snaps to the middle of the screen and to its neighbours within 6. A fight closes the mode and keeps what was moved.
- Our own frames move at once (`HG.Move`). The game's frames move after "Save and reload": their places go into the Edit Mode layout "Pocket GUI".
- The strip "Update the places" (`Strip.lua`) shows when the game's layout does not match (`Layout.State()`), out of combat and never over our windows. A tap writes the layout and reloads.
- The first setup is one page, one press, one reload: old interfaces go off, the layout is written. It opens 4 seconds after the login until it is done. A fight hides it and gives it back.
- Export is a line `HG1:`. Nothing in it is ever run as code; unknown keys and values of another kind are dropped.

## For other parts

A part's settings in the window are the field `options` of `HG.Part`:

    options = {
        { key = "cast", text = "...", desc = "..." },                       -- a switch
        { key = "size", text = "...", min = 1, max = 10, step = 1, unit = "%" },
        { key = "a.b", text = "...", values = { { "x", "..." }, { "y", "..." } } },
    },
    -- set = fn(v): the part sets the value itself; other = "..." is shown for a value that is not in the list
    changed = function(db, key) end,  -- optional; without it the window calls HG.Refresh(part)

`key` is a path in `defaults`. The settings of `bars`, `chat`, `map`, `plates`, `padhints` and `skillpop` are listed in `Setup/Window.lua` (`KNOWN`); a part's own `options` win.

A frame of the game leaves the editor when a running part gives a place with the same key (`Setup/Layout.lua`, `Y.GAME`). When the part has a switch named like the place (`bars.cast`) and it is off, the game's frame is offered again. Plates of other addons (`PocketGUI.Place`) move at once; Cancel gives the old place back. The size of the game's unit frames stays 100% while the part `units` is on.

## Look at on a console

1. After a full restart the first setup opens by itself. The D-pad and A work in it and the character does not walk.
2. One press, one reload: old interfaces off, the game's frames at their places, "Pocket GUI" in the game's Edit Mode and the old layout still there.
3. Several fights, quests handed in, a vendor: do the pad's buttons stay alive? This is the main risk.
4. Moving and resizing by D-pad and by finger. Cancel brings everything back.
5. Sizes: do the outlines match the real frames?
6. Export on one character, import on another. Bringing the old layout back.

Not done: moving the D-pad and ABXY groups apart, see [padbar.md](padbar.md).

The way `Setup/Layout.lua` writes a layout comes from Handheld Takko (GPL-3.0), named in the file's header.
