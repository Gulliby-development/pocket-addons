# Working on Pocket Add-ons

These rules are for every coding agent and every human contributor. This repository is the master source of the four addons: change them here, not in a copy elsewhere.

## Project

Addons for WoW Forever (Vanilla content on the Retail engine, `## Interface: 16001`) on a handheld with a gamepad. Plain Lua 5.1, no libraries.

| Folder | Release tag | Slash command | Saved variables |
|---|---|---|---|
| `PocketGUI` | `GUI-v<version>` | `/pg` (`/hg` stays) | `PocketGUIDB` |
| `PocketHelper` | `Helper-v<version>` | `/ph` | `PocketHelperDB`, `PocketHelperCharDB` |
| `PocketNeats` | `Neats-v<version>` | `/pn` | `PocketNeatsDB`, `PocketNeatsCharDB` |
| `PocketCombat` | `Combat-v<version>` | none yet | `PocketCombatDB` |

- Our addons are named `Pocket<Name>`: the folder, the TOC, the title ("Pocket Name") and the saved variables. A new one also gets `tests/<name>/`, its tag prefix here and in `release.yml`.
- Each addon works alone. They talk only through public globals (`PocketGUI.XPBar()`, `.ChatFolded()`, `.Place()`, `.Inset()`), each call checked. `HandheldGUI` is the old name of Pocket GUI: `HandheldGUIDB` is read once to carry the settings over, and Pocket GUI steps back while the old folder is loaded.
- A default place is drawn once, on the 1024 by 768 board, and belongs to the middle or to an edge (`at`), so it holds on 4:3 and 16:9: a new `HG.Place` joins the list in the test "the middle stays in the middle". A plate of Helper or Neats with nothing to stand beside goes with the middle of the screen too.
- Pocket GUI is made of parts (`HG.Part{...}`), one folder each with its own `load.xml`. `Core.lua`, `Style.lua` and `Places.lua` are the common ground; a part does not change them in passing.

## Pocket Combat

What a fight needs on the screen: plates that only read the game and draw, never secure, so they may show and hide in a fight. `Core.lua` (saved variables, who plays, the fight's time, the events handed to the rules), `Rules/` (`ns.Rules`: the class rules of all nine classes, plain Lua), `Places.lua` (the plates' places, guests of Pocket GUI's setup), `Block.lua` (what is drawn).

- `Rules/` is shared with Gulli Combat (gulli-toolkit) and was taken over from one common copy: `Spells`, `Extra`, `Track`, `Rules`, `Swing`, `Seals`, `Tank`, `Interrupt`, `Game` and `Classes/<CLASS>.lua`, each with its header. Keep them close to that copy: a fix there is told to the other addon and made in both by hand. What is ours alone (frames, places, texts, settings) never goes into `Rules/`. `Block.lua` draws only what `R.Game.Show` gives (`cooldowns`, `dots`, `buffs`, `procs`, `lit`, `gates`, `missing`, and the tree's `resource`, `mana`, `points`, `swing`, `seal`); a rule that breaks takes only the class's plates away (`B.Out`).
- An answer of `nil` from the rules or the game means "not told", never a no. Chance buffs (`procs`) and effects of state `game` are drawn only by the game's aura container, never timed by us.
- In a fight the game hides the player's auras, cooldown numbers and power from an addon, also alone (seen on a handheld, 2026-12-31). So a cooldown is drawn by the game itself (`C_Spell.GetSpellCooldownDuration` into `SetCooldownFromDurationObject`, no number of ours), a swing comes from `PLAYER_SWING`, and a buff's time is counted by our own clock from the player's own cast (`UNIT_SPELLCAST_SUCCEEDED`); the aura itself is read only out of a fight, to put the clock right. A new timer does the same, with a test that a hidden answer changes nothing.
- A class's plate shows only for that class, and a tree's only with that tree (`P.There`): a new plate gets its row in `P.list`, its case there, a title in all eight languages and a case in the places and guest tests.
- A class's spells are keys of `R.RANKS`, rank 1 first; the rank the character has is found by the spell's name (`R.Game.Rank`, `ns.KnownSpell`).
- The tree is the one of the talents that are on now (`ns.ActiveTab`: the active set's own points, as the game's talent window counts them; a second set of talents is common). Each plate is drawn in its own `ns.Try`: a fault goes to `PocketCombatDB.errors` (`ns.Fail`, newest first, at most `ns.ERRORS_MAX`) and never hides another plate, and `PocketCombatDB.last` is a note of the last fight (tab, tree, swings told, plates shown, screen). A handheld has no error window: read these two after a report. A new plate gets its own `ns.Try` in `ns.Refresh`.
- The rules' `next` (the spell to press now) is never drawn here: the owner's word of 2027-01-02, not on a handheld. Gulli Combat may show it.
- It has no window and no slash command yet. A setting gets its switch with the first settings page, never a slash command.

## Pad buttons (Pocket Helper)

`PocketHelper/PadKeys.lua` is the Buttons tab, for all nine classes and only with the game's gamepad interface; `PadPlans.lua` holds what goes where, class by class and spec by spec, as plain data. The places follow `ActionBindingUtil.lua` of the client: without a trigger only the cross takes spells. It changes the bars only from the Assign press, out of a fight, and every change can be undone.

- The order is the same for every class: the most important on the cross, what is pressed walking on the right trigger, the rest on the left one, buffs and summons on both.
- What is alike stands side by side (owner's words of 2027-01-02): a paladin's seals, racials, heals with the dispel, what saves your life, traps, curses, shocks, totems, interrupts.
- What the game has a button of its own for (`own`: auras, stances, forms) is on none of ours. A row of spells of the spellbook (a flyout: blessings, aspects, demons, teleports) stands for its single spells (`groups`); any other row is the player's own.
- The plan comes first (owner's word of 2027-01-02: old macros stood in the way of the blessings). What is the player's own (a macro, item, profession) keeps its button when the plan leaves it free, else it goes to a free far button, else to another page of the bar, and with no room anywhere it stays. It is never lost: `settle` lets things change places. The same thing on two buttons stays on one, and a macro that only calls the class's own mount counts as that mount.
- Four buttons are the same for every class and spec (`COMMON`, owner's word of 2027-01-02): on the left trigger's cross food and drink (left), the healing potion (up) and the mana potion (right, a spell for a class without mana), with the racial below; and the mount as the last button (A) of both triggers. There comes the class's own mount, else the player's own button or macro for it, else the place is kept. A new common thing gets its kind in `macroFor`, its place in `COMMON` and in every plan, and its words in `KEPT`. A macro's name says what it is before its item does, since other addons swap the item.
- A stance or form can have a row of its own in place of a layer (the game's `GamepadStanceBarOverride`): then that row is filled for the stance that is on, and the window says so.
- A new spell is a key in `spells` with any rank's id from the client's SkillLineAbility table and its place in a plan or in `rest`. The buttons tests check every plan, fill the bars at random for every spec and check that nothing of the player's is lost.

## The game's limits

- With the game's gamepad interface, a slash command or an addon that closes a game window can taint the pad and kill its buttons until a `/reload`. So: no `/ph` there, windows open from a button, and we never close or drive the game's own windows.
- Secure frames, their parents and anchors change only out of combat; what must wait runs after the fight (`HG.AfterCombat`).
- Health, power, names, auras and chat can be secret values in a fight: check before any arithmetic, comparison, string work or table key.
- A game setting (CVar) changes only through `HG.CVar`, which gives the player's own value back.
- A saved variable may be broken or old: each value is checked at load.
- A part steps back when an addon of its clash list does the same job.
- Files only define things at load. Data, windows and pages are built when first needed.
- Text is at least 11 high, a touch target at least 28.

## Languages

- Each addon speaks English (the base and the fallback), German, Spanish, French, Polish, Portuguese, Russian and Chinese, and follows the language of the game. There is no language picker.
- No text in the code: it is a key in `<addon>/Locales/<language>.lua`, in all eight files in the same pull request, with the same placeholders. Pocket GUI groups the keys by part (`HG.Texts("bars")`; the table form `HG.Texts{ enUS, ruRU }` is only for a part still being made), Pocket Helper reads `ns.L`, Pocket Neats `ns.Words` (`ns.L` belongs to its engine; the engine's visible lines are `ENGINE`, laid in by `Engine/Words.lua`, a file of ours). `tests/locales.lua` checks all of it.
- A sentence is one text with placeholders, never pieces joined in the code. A count is `label: %d`, so no language needs plural forms.
- Our fonts have no Chinese signs: a font helper takes the game's font when `ns.lang` is `zh`. No signs the fonts lack (`…`, `·`, `→`, `×`) outside Chinese.
- Words on a small button must fit whole in every language: `LOCALE=deDE` (or another) before the `shoot.lua` tools draws the windows in that language.
- `Farm/Texts.lua` and `Gather/Texts.lua` come from Gulli Toolkit's own translations through the generators.

## Data

- **Prices**: no price list is committed here. The addons read the optional addon `PocketPrices` (`PocketPrices.Raw`, `PocketPrices.VendorBetter`; see `PocketHelper/Data.lua` and `PocketNeats/Farm/Prices.lua`) and work without it from live auctions. Prices of other addons (Gulli Vendor Flip, Auctionator, Aux Forever, Naowh Forever, TSM, Hammerprice) come only through `ns.AddonPrice` (`PocketHelper/Prices.lua`) and the same list in `PocketNeats/Farm/Rules.lua`: a new price addon goes into both, with its folder in both `OptionalDeps`. Such a price is the lowest lot seen, so it never moves a live price and never sends a thing to a vendor by itself. Tests use the invented ones of `tests/prices.lua`.
- **Ground**: `ground/` has only the TOCs of the height data packages. The data itself (about 107 MB) is never committed. Pocket Neats takes the folders `PocketNeats_Ground_*`, else those of the public package Gulli Gathering Ground (`Gulli-GatheringGround_*`); both fill `GulliGroundData`.
- Generated files say so at the top; change the generator in `tools/<name>/` and run it again: `PocketNeats/Farm`, `Gather`, `Engine`, `SuppliesData.lua`; `PocketHelper/BuffData.lua`, `Builds.lua`, `CleanCore.lua`, `CleanData.lua`, `Dungeons.lua`.
- Code or data from another project goes in only when its licence fits GPL-3.0, with a line in that addon's `LICENSES.txt`. Nothing is taken from an "All Rights Reserved" addon: only its public behaviour is used.

## Privacy

This repository is public. No real names, e-mail addresses, character names, screenshots of a real game or paths of a real computer, in files, commits and pull requests. Commits are made as `Gulliby`.

## Workflow

- Work on a branch, open a pull request to `main`, merge with green CI. Never push to `main` directly.
- A bug fix brings a test that fails without it.
- Raise `## Version` of each addon you changed in the same pull request.
- **The docs move with the code.** A pull request that changes something players or contributors rely on (a window, a frame, a setting, a command, how an addon is installed or released) also brings, in the same pull request: the text of `README.md`, the note in `docs/gui/` and every other `.md` that describes it, this file when a rule or a path changed, and new pictures of what looks different.
- `sh tools/pictures/make.sh <a clone of gulli-toolkit>` draws the pictures of `README.md` again from the addons' own code. A new picture is a row in `tools/pictures/cut.py`; a new Russian sample name in a scene is a row in `tools/pictures/english.py`. Look at each picture before you commit it: English, no cut text, only made-up names. They are drawn outside the game and `README.md` says so; never call one a screenshot of the game.
- Say in the pull request what was not tried in the game. The fake clients of `tests/` cannot show that.
- Code, comments, commits and pull requests are in English.

## Checks

```sh
sh tools/ci/check.sh          # syntax, TOCs and every test
```

## Releases

`.github/workflows/release.yml` releases one addon at a time from `main`: Actions, Release, "Run workflow", with `addon` GUI, Helper, Neats or Combat. It runs the checks, packs `Pocket<Name>-<version>-forever.zip` and `release.json`, and makes the release `<Name>-v<version>`. Without `publish` it stays a draft that only the owner sees. It refuses a version that is already released.

**CurseForge**: each addon has a project of its own (owner's decision). `.github/workflows/curseforge.yml` uploads the newest published release of one addon (`tools/curseforge/upload.py`, ids in `projects.json`): after a release at most one file an hour, by hand at once. A project without an id or with `"hold": true` is never uploaded, and only the owner's word takes a hold away. Nothing is published, there or on GitHub, until the owner says so.
