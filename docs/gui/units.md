# units: you, target, focus, pet, party and raid

Files: `Units/Units.lua` (the part and its events), `Box.lua` (a frame), `Cast.lua`, `Auras.lua`, `Party.lua`; test `tests/gui/parts/units.lua`.

- The game's frames stay where they are and take the clicks, the menu and the choice by pad. Their picture is transparent and ours lies over them, so we need no secure frames of our own.
- Our frames are children of a layer on UIParent, not of the game's frames: the pad's navigation walks over the children of those (`Blizzard_GamepadSmartNavigation`). We write nothing into the game's tables and never call its update methods.
- What we change on the game's frames: alpha; out of combat the click area (`SetHitRectInsets`), the place and size of `TargetFrameToT` and the scale of the cast bars of target and focus (0.001, since their switch `showTargetCastbar` does not work in this client). CVars: `showTargetOfTarget` 1, `showPartyPets` 0. Switching the part off brings everything back.
- The game's aura container for addons (`CustomAuraContainerTemplate`) draws the auras, in a fight too. Target: up to six of your debuffs and four buffs below, others' debuffs above, four in a row, 20 in all. Focus: up to seven of yours. Party and raid: up to two debuffs you can remove, in the bottom right corner of the tile.
- The cast of target and focus stands under the frame, grey when it cannot be interrupted.
- Party and raid are the same tiles, 90 by 44 (name, percent, mana), one right under another. They lie on the game's `CompactPartyFrame` and `CompactRaidGroup1..8` and follow their `unit`. A party of five is one column; in a raid each further group stands to the right.

## What the layout must give

Our frame stands in the middle of the game's and does not depend on its Edit Mode size. Player, target and focus of the game are 232 by 100. For a focus of 160 by 34 at x, y set x - 36, y - 33 and switch on the larger focus frame (`UseLargerFrame`). Party and raid tiles take one place; the raid grows to the right (`RaidGroupDisplayType` 0) without borders. Auras on top (`BuffsOnTop`) is on for target and focus, so the game's transparent icons lie under ours. Places of our own: `units.tot`, `units.auras`. The numbers are in `Setup/Layout.lua`.

## Look at on a console

1. The pad's buttons live after: a new target in a fight, the target's death, joining a group, a quest handed in, a `/reload`. If they die, switch the part off and try again.
2. A press on the target, its target and a party member chooses them. The menu opens.
3. The game's picture never shows through: in a fight, while resting, with a pet attacking, with threat.
4. Auras of the target in a fight: yours below, others above, a tooltip by touch.
5. An enemy's cast runs, grey when it cannot be interrupted. The game's own bar is not seen.
6. Portraits, their ring and the mood of a hunter's pet.

Not there: bosses, pets of the group, the target of the focus.
