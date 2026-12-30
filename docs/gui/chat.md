# chat: folding the chat, buttons for a finger

Files: `Chat/Chat.lua`, `Chat/Touch.lua`; test `tests/gui/parts/chat.lua`.

- The chat folds only by alpha and by switching the mouse off: windows, tabs, side buttons, the input line. Nothing is hidden or moved, we keep no fields on the game's windows and never call `FCFTab_UpdateAlpha`. Unfolding brings the old alpha and mouse back.
- While the player types, a folded chat is open. It closes 0.3 s after the line. Our code never opens the input line.
- The column of buttons is the place `touch`: Chat, Layer, Host, Reload (two taps within 3 s). Layer and Host show only with LayerAnarchy.
- A whisper while the chat is folded: a count on the button and a card for 8 s, a tap opens the chat. Text the game hides shows as "Private message".

For other parts:

- `HG.chatFolded()` is true or false, nil while the part does not run; the same as `PocketGUI.ChatFolded()` and the global `ChatFold_IsFolded()`, which Pocket Neats reads. False while the player types.
- `HG.ToggleChat()` can go on a key. `HG.Chat.Note(title, text)` shows a card beside the column.
- Settings in `HG.DB("chat")`: `folded`, `note`, `buttons.chat|swap|host|reload`. After a change: `HG.Chat.Paint()`.
- The part steps back for EllesmereUI and HandheldTakko_TouchBars.

Look at on a console:

1. Fold and unfold, in a fight too. Tabs do not come back by themselves.
2. A folded chat takes no taps at its place.
3. Start typing with the chat folded: it opens, and after Enter or B it hides.
4. The pad's buttons live after ten folds and a quest handed in.
5. Layer and Host with LayerAnarchy, the double tap on Reload, the whisper card.

Limit: unfold the chat before you open the game's Edit Mode, else you do not see it there.
