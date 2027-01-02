# Pocket Add-ons

**World of Warcraft on a handheld, with a screen made for it.** Four addons for WoW Forever, a small display and a gamepad. Each one works alone. Together they set up the whole screen.

| Addon | In one line | Open it |
|---|---|---|
| [**Pocket GUI**](#pocket-gui) | The whole screen, clean and big enough to read | `/pg` or the **Setup** button |
| [**Pocket Helper**](#pocket-helper) | Does the small chores for you | `/ph` or its minimap button |
| [**Pocket Neats**](#pocket-neats) | Meter, farm counter, gathering routes, consumables | `/pn` or a tap on the farm counter |
| [**Pocket Combat**](#pocket-combat) | What a fight needs, right over your cast bar | nothing to open yet |

With the game's own gamepad interface, use the buttons and not the slash commands: a typed command can stop the pad's buttons until a `/reload`.

They speak English, Deutsch, Español, Français, Polski, Português, Русский and 中文, and follow the language of the game.

> **They are young.** They are made on a 4:3 screen (1024x768). There is a 16:9 layout too, but nobody has seen it on a real 16:9 handheld yet. The pictures below are drawn from the addons' own code with made-up characters, outside the game: the plain ground is where the world would be.

## Pocket GUI

![Pocket GUI: your whole screen, made for a handheld](docs/images/banner-gui.jpg)

- **Every frame in one look:** you, your target, its target, your focus, your pet. Party and raid are the same small tiles.
- **Chat that folds away.** Counts show what you have not read, and a whisper comes up as a card.
- **A square map** with your quests under it, other addons' buttons in one menu, and your friends who are online.
- **Nameplates** ready for solo, dungeons and large groups.
- **Small things for the pad:** camera plus and minus, a short tooltip in the corner, red icons when you are out of range.
- **Skill gains you can see:** "+1 Herbalism" floats up with its icon and your new rank. Weapon skills do the same.
- **Use what you like.** Every part has its own switch.

![The screen in a party](docs/images/gui-party.jpg)

| In a raid | The setup |
|---|---|
| ![The screen in a raid](docs/images/gui-raid.jpg) | ![The list of parts with their switches](docs/images/gui-setup.jpg) |

![Skills that went up: herbalism, swords and skinning](docs/images/gui-skills.jpg)

### Your own layout

Open the setup with the **Setup** button at the left edge.

- **Layout:** 4:3 or 16:9. The right one is found by itself. On a wide screen you may also take 4:3, then everything stands closer to the middle.
- **Move the frames:** the game stays in sight. Drag any frame with a finger or push it with the D-pad. Frames of the other two addons move too.
- **Go back any time:** switch between the layout as it was made and your own. **Reset** forgets your places.

The game's own frames (minimap, buffs, pad buttons, the places of the health bars) need one reload after a change. A line at the top of the screen offers it.

## Pocket Helper

![Pocket Helper](docs/images/banner-helper.jpg)

- **Gear:** puts on upgrades from your bags, judged for your class and spec.
- **Vendors, mail, trainers:** sells junk, repairs, buys supplies, empties the mailbox, learns new skills.
- **Quests:** takes them and hands them in. With several rewards, the choice stays yours.
- **Auction house:** posts what your bags hold, and finds pieces on sale that beat yours.
- **Consumables:** what suits your class and level, with prices. Potions come as a dearer and a cheaper one, healing potions with a debuff in a place of their own.
- **Dungeons:** pick them, press Search, and fill your group.
- **Pad buttons:** the Buttons tab puts the spells of your class and spec on the pad: the most important on the cross, then the right trigger, the left one, and both. It works for all nine classes and every spec. What is alike stands together, such as a paladin's seals, a hunter's traps, a warlock's curses or a shaman's totems. Food, both potions, the racial and the mount have the same buttons on every character. Auras, stances and forms stay on the game's own button. You see it before you press Assign. Your own macros and items move to free buttons or to another page of the bar, and Put back undoes it all. With two sets of talents it follows the one that is active.
- **Full bags:** an icon tells you in time.

Every action has its own switch, and one button pauses them all.

| Upgrades at the auction house | Supplies for your class |
|---|---|
| ![Pieces on sale that beat yours](docs/images/helper-upgrades.jpg) | ![Potions, elixirs and food with their price](docs/images/helper-supplies.jpg) |

| What it does by itself | Spells on the pad buttons |
|---|---|
| ![What it does by itself](docs/images/helper-auto.jpg) | ![The four layers of the pad with a spell on each button](docs/images/helper-keys.jpg) |

## Pocket Neats

![Pocket Neats](docs/images/banner-neats.jpg)

- **Combat meter:** damage, healing, damage taken, interrupts and deaths. Pick a player to see their abilities. It hides while the chat is open.
- **Damage numbers with icons:** see which ability hit.
- **Farm counter:** gold per hour, a feed of what you loot, and what each of your places brought.
- **Herbs and ore:** pick a loop for skill or for gold and follow it on the map.
- **Consumables:** a small strip with the whole kit your bags hold for your class: elixirs that stack, flask, food, drink, weapon stone, potions, runes, explosives. What is missing on you comes first. Tap one to use it.

| The meter | One player's abilities |
|---|---|
| ![Damage by player](docs/images/neats-damage.jpg) | ![Damage by ability](docs/images/neats-spells.jpg) |

| What a farm brought | Gathering |
|---|---|
| ![Loot of a session with its worth](docs/images/neats-farm.jpg) | ![Loops of a zone](docs/images/neats-gather.jpg) |

## Pocket Combat

The newest of the four. It puts what you need in a fight in the middle of the screen, around the cast bar, so your eyes stay where the fight is. It knows all nine classes and each talent tree.

- **Fight timer.** How long the fight lasts. It stays a few seconds after the fight.
- **Cooldowns.** A row of small icons with your tree's main spells, six at most. The game itself draws the dark sweep on them, and a gold edge marks one that is worth pressing now. A spell that waits for its moment, such as Hammer of Wrath under a fifth of the target's health, is dim until then.
- **Your own effects.** In the same row: what you keep on the enemy or on yourself, with its seconds. The last three seconds are red, and an effect that is gone is a dim square. A hunter's hawks stand there too, each with the seconds it still flies, and a tank's big defensive (Shield Wall, Last Stand, Barkskin, Templar's Bulwark) while it runs.
- **Power and combo points.** A thin bar for your mana, rage or energy, and one for the combo points of a rogue or a cat.
- **Swing bar.** Fills with each swing of your weapon or each shot, for the trees that fight that way.
- **Procs.** Squares left of the cast bar: a buff that came by chance, or a spell you can only use right now.
- **Next step.** A square right of the cast bar with the spell your tree's order says to press now, with a gold edge; dim while you only wait for it.
- **Something is missing.** A red square right of the cast bar when a buff you should have is not up, such as a paladin's seal.
- **A paladin's seal.** The first icon of the row is the seal that is up, with its 30 seconds as a sweep. With Unsealed Wrath, the last talent of Retribution, the number on it counts the swings under it: each one leaves a copy of the seal. At 3 the number turns green: time for the next seal. Without that talent there is no number.

It shows with an enemy as your target and in a fight, and hides after it. With Pocket GUI you move its plates in **Setup** like every other frame.

So far only the Retribution paladin was looked at in the game; the other classes were checked outside it. There are no pictures of it yet, and nothing to set: sounds, trinket and weapon swaps and a settings page come next.

<details>
<summary>How it knows</summary>

In a fight the game hides your buffs, your cooldown numbers and your power from addons. So Pocket Combat counts an effect's time itself from the moment you cast it, counts swings from the game's own swing signal, lets the game draw the cooldowns and fill the power bar, and leaves chance buffs to the game's own aura frames. Out of a fight it reads the real times again. A spell that was resisted can so show as running until the fight ends.
</details>

## Install

There is no public release yet, so [Releases](https://github.com/Gulliby-development/pocket-addons/releases) is still empty. You can already try the newest state:

1. Press **Code**, then **Download ZIP** on this page and unpack it.
2. Copy `PocketGUI`, `PocketHelper`, `PocketNeats` and `PocketCombat`, or only the ones you want, into `World of Warcraft/_forever_/Interface/AddOns`.
3. Start the game anew. A `/reload` does not see new files.

## Questions

**Where do prices come from?** From the auction house itself. With a price addon such as Auctionator or Gulli Vendor Flip they also know items that nobody sells right now.

**It does not show a part I expect.** A part steps back when another addon already does the same. The setup window says so.

**Can it draw the way on the ground?** Yes, with the free data package [Gulli Gathering Ground](https://www.curseforge.com/wow/addons/gulli-gatheringground) 1.0.1 or newer (about 107 MB). Everything else works without it.

**I had Handheld GUI.** Pocket GUI is the same addon under a new name. Do not run both: while the old one is on, Pocket GUI steps back. To keep your settings, close the game, copy `HandheldGUI.lua` to `PocketGUI.lua` in `WTF/Account/<account>/SavedVariables`, then remove the old folder.

<details>
<summary>For developers</summary>

- One folder is one addon. The rules are in [AGENTS.md](AGENTS.md), notes on each part of Pocket GUI in [docs/gui](docs/gui/README.md).
- Tests: `sh tools/ci/check.sh` (needs Lua 5.1).
- The pictures on this page: `sh tools/pictures/make.sh <a clone of gulli-toolkit>`.
- Releases: the Release workflow, one addon at a time.
- The ground data is not in this repository. The folders `PocketNeats_Ground_*` or those of Gulli Gathering Ground both work.

</details>

## Licence

[GPL-3.0](LICENSE). What comes from other projects is named in the `LICENSES.txt` of each addon, with its own licence.

*A fan project, not affiliated with Blizzard Entertainment.*
