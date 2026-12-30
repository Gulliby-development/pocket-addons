# map: minimap, auras, quests

Files: `Map/Map.lua`, `Auras.lua`, `Quests.lua`; test `tests/gui/parts/map.lua`.

- The minimap is square, without the round border, the compass and the day/night mark. The game's line above it (zone, clock, tracking, calendar) is hidden by alpha; the zone and the time are written on the map. Mail stays.
- Addon buttons at the map are folded into one button in its bottom left corner and hide again after 10 seconds. With another collector of buttons (MBB and the like) we leave them alone.
- Your auras: cropped icons, a thin border, our font. The buttons stay the game's.
- In place of the game's quest list, one of our own: up to four tracked quests with their open objectives and "ready to hand in". A tap leads to the quest, a second tap stops. Quest items stand in a column at the left; they are secure buttons and do not change in a fight.
- Switching the part off brings everything back. We keep no fields on the game's frames.

For other parts:

- The Edit Mode layout sets the size and place of the minimap and the auras. The texts on the map do not follow its scale.
- Our list is the frame `PocketGUIQuests` (place `quests`), its items `PocketGUIQuestItems` move with it and take 34 more at the left.
- Settings in `HG.DB("map")`: `square`, `header` (the game's line above the map), `fold`, `auras`, `quests` = `list`, `game` or `none`. After a change: `HG.Refresh("map")`.
- The part steps back for EllesmereUIMinimap and EllesmereUIQuestTracker.

Look at on a console:

1. The pad's buttons live after a login, a fight and a `/reload`. The game's quest list is hidden with `Hide`, out of combat.
2. The map is square right after the login and after "rotate minimap" changes. Marks at the edge follow the square.
3. The pad's radial menu still opens tracking, though its icon is hidden.
4. The corner button opens the addon buttons. Mail shows.
5. A tap on a quest leads to it. A quest item works by a tap, in a fight too.
6. The D-pad cannot reach our list: the game's focus key led to its own list.
7. When the game's list appears in a fight, it is invisible until the fight ends but may take taps.
