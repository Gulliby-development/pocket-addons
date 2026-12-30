# bars: cast, experience, stances, the ordinary bars

Files: `Bars/Bars.lua`, `Cast.lua`, `XP.lua`, `Stances.lua`; test `tests/gui/parts/bars.lua`.

- The cast bar, the experience bar (at the top level the watched reputation) and the stances are frames of ours. Each gets its place through `HG.Place`.
- The game's own cast bar, experience bar, stances and ordinary bars (`MultiBar...`) go under a hidden frame by a change of parent, only out of combat. Switching the part off puts them back. We write no field or method on the game's frames.
- The ordinary bars hide only while the pad is in use (`B.OnPad()`). With a keyboard they stay.
- Stance buttons are secure: in a fight only their look changes. They are round, 28 wide and 1 apart; the active one has a wide gold ring and a smaller icon, so it shows by its shape and not only by colour. Six fit in the 176 of their place.

For other parts:

- Frames `PocketGUICast`, `PocketGUIXP` (also `HG.xpBar`), `PocketGUIStances`.
- Settings in `HG.DB("bars")`: `cast`, `xp`, `stances`, `hide`, `rep`. After a change: `ns.Bars.Refresh()`.
- The Edit Mode layout does not place the game's cast bar, experience bar or stances.
- The part steps back for EllesmereUIActionBars and EllesmereUIUnitFrames.

Look at on a console:

1. The pad's buttons live after a login, a fight, L2/R2 and a `/reload`. This is the main risk, since the bars change their parent.
2. Cast, channel, interrupt: the bar runs evenly with the right colour and text, and the game's bar is gone.
3. The experience bar grows and shows rest. A tap on a stance changes it and lights it.
4. A change between keyboard and pad hides the ordinary bars and brings them back.

The profession window may show a second cast bar, the game's. That is accepted.
