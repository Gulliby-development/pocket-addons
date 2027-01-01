# guide: the step of a Polestar guide

Polestar (GPL-3.0) is an addon of its own: we take none of its code, we only ask it. Files: `Guide/Read.lua` (what Polestar says), `Guide/Guide.lua` (the plate).

- The plate stands under the minimap and may grow down to the effects over the target's box (`room` in `Guide.lua`): 326 high on the 768 board, more on a taller screen. With a focus it ends over the focus, in a fight or when the player moved it to the left it keeps to 222, and it is only as tall as what is on it. It shows one person or place at a time, up to six goals (the setting goes to eight), a counter, everyone else who waits at the step by name and as much of the guide's tip as there is room for; a tap on the tip folds it to two lines. In a fight only the current goal. Goals that do not fit become one line, "more goals".
- Inside a dungeon or a raid the step stays and under it stands what Polestar's "Quests here" window has (`G.Dungeon`, from its `Dungeons.Run.Model`): the dungeon with its quests done, what a dead boss just dropped for a quest, each open quest with what is left and the boss who has it, and the quests ready to hand in. It comes before further goals of the step. Polestar's own floating window hides meanwhile (`G.DungeonWindow`) and comes back when our part is off; we do not switch its setting off, since then its button would lose the run's quest item. With Polestar's dungeon tracker switched off in its options we show no list either.
- A tap on a goal points the arrow at it. `<` and `>` look at other steps, a tap on the number goes back to the current one. `...` has Skip (two taps, then Undo), Guides and Polestar's full window. A question about a group or a dungeon is answered on the plate.
- The two bars pause the guide with Polestar's own hide (`Polestar.SetHidden`): its line, pins, arrow and buttons go together. The plate shrinks to "The guide is paused" with one button that brings all of it back, and the tracked quests stand under it. Polestar follows the quests meanwhile and a reload keeps the hide. We do not use Polestar's own pause: it leaves the pins on the map and ends by itself after two hours or a dungeon.
- Polestar settings we change (`G.Put`): `ui.shown`, `nav.arrowPos`, `qol.hideButtonsWithGuide`, `qol.targetSimple` and the place of its buttons. The old values are kept in `kept` and `buttonsWas` and come back when the part goes off.
- Polestar's arrow and buttons move in our editor as guests.
- Our quest list hides or stands under the plate (`ns.Map.Beside`).
- The one documented call is `Polestar.API.GetProgressSnapshot`. Words and groups of a step come from `Engine.GetStepView` and `UI.PlainGoalText`, guarded: when a new version changes them, the plate loses lines and does not break.
- With the game's pad interface we give no slash command, since one can kill the pad's buttons. The Setup button in the left column opens the window.

After an update of Polestar or a change to the plate, run `tests/gui/guide-real.lua <checkout>` (the real Polestar on its own fake client) and `tests/gui/guide-sweep.lua <checkout> ru|en` (draws every step of every guide in three looks and prints the greatest height and how often the plate left its room).

Look at on a console: the pad's buttons live with Polestar on, its arrow and buttons are at their places.
