# extras: small helpers

Each one is a part with its own switch (`HG.SetPart(key, on)`), and each steps back for the matching Takko module.

| Key | What it does | At first |
|---|---|---|
| `padhints` | Hides the aura tooltip that pops up and the legend of the buttons (`noAuraTip`, `noLegend`, then `HG.Extras.Hints()`) | on |
| `quiet` | In place of the "addon was blocked" window: a chat line and a card with Reload, place `quiet` | on |
| `skillpop` | "+1 Mining" with its icon and rank, weapon skills and defense too (`weapons`, on at first), place `skillpop`; `HG.Extras.SkillWeapons(on)`, `HG.Extras.SkillSample()` | on |
| `craft` | A strip by the profession window: how many you can make, what to buy, what sells better; place `craft` | on |
| `petfood` | A macro "HG Feed" with the best food, hunters only | off, since it makes a macro |
| `bagbar` | The bag bar with the pad interface | on |
| `rangecolor` | A red icon out of range or without mana | on |
| `maphover` | Map marks of other addons answer the pad's cursor | on |
| `tip` | A short tooltip of a creature in the bottom right corner, place `tip`; it grows upward and gets narrower beside the farm counter | on |
| `zoom` | Camera plus and minus above that tooltip, place `zoom`: a tap is a step, holding is smooth. The buttons of the ZoomPad addon hide meanwhile, its settings stay | on |

`craft` adds nothing to the game's profession window: it reads events and draws a strip of its own. The pet food comes from the game's own answer, without a list. Materials the player could craft are not counted.

Look at on a console:

1. The pad's buttons live after the profession window, the map and a quest handed in. If they die, switch off one at a time: `maphover`, `bagbar`, `rangecolor`, `quiet`. Only these touch frames or events of the game.
2. The craft strip does not cover the profession window on 4:3 and changes with the recipe.
3. The bag bar shows, takes a tap and lies over no button.
4. Icons turn red out of range and back, in a fight too.
5. A skill gain pops up once, a weapon skill with its own picture; what a fight hides comes right after it. RestedXP's marks on the map show their tooltip.

Limit: after `petfood` goes off, its macro stays. The player deletes it.
