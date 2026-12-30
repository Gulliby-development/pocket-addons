# The game's pad buttons: what we know

Read in the client's code (branch `forever`). The probe for it was never tried in the game.

- The block is `GamepadMainActionBarFrame` (Edit Mode system 30, no size setting). It has its own `SetScale` and `SetPoint`, so call the methods of a plain empty frame on it.
- Rows: `PageUnit.{Top,Left,Right,Bottom}CenteredAnchor.Bar`; L2 is Left, R2 is Right, both are Bottom. Groups: `.Left` (the D-pad), `.Right` (ABXY).
- The game sets the place of each button anew on a press and on L2/R2, in a fight too, from the middle of the row. The offset is in the group's scale: the bigger the group, the farther from the middle. At scale 1 the middles of the groups are 113 apart, 145 in an open row; at 1.5 about 170, and the row is about 312 wide.
- So the groups can move apart without growing only when we move the buttons after the game does, and in a fight that is closed. We found no secure event for the press.
- `RefreshCompactLayout` puts the anchors of the rows back: set places of our own after it, out of combat. In the compact look three anchors have two points (`SetAllPoints`), so nothing can move apart there.
