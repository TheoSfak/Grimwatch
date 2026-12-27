# Task for Antigravity: the end card (`EndCard.client.luau`)

Write ONE complete Luau LocalScript (StarterPlayerScripts). Reply with the code only, in one ```luau block. No explanations. Do not use any tools, do not read or write files.
A medieval survival game on Roblox. When nobody is left standing the run ends and this card shows: what ended it, one tip, how far it got, and a big "Play again".

Start with:
```luau
if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end
```

## What it gets and sends
- `Remotes = ReplicatedStorage:WaitForChild("Remotes")`. `Remotes.RunEnded.OnClientEvent(info)` with `info = { Nights = 1, Cause = "You starved", Tip = "Pick berries...", Level = 2, Fed = 60, NextFed = 72, Best = 3, Record = false }`. Any field may be missing. NextFed = 0 or nil means the fire is at its highest level.
- Attribute `AtCard` on the LOCAL player: the card is visible while it is true. The server sets it at the end of a run and clears it when this player plays again. Listen to it; never set it. `info` can arrive a moment before or after the attribute.
- `RunState = ReplicatedStorage:WaitForChild("RunState")`: attributes `Phase` ("Day", "Night", "Ended", "Waiting"), `AgainAt` (server time at which the next run starts, 0 = nobody pressed yet), `AgainCount` (how many pressed).
- `Remotes.Action:FireServer("Again")` = play again. `Remotes.Action:FireServer("ToLobby")` = back to the lobby (can take 10 s; can fail).
- `Screen = require(ReplicatedStorage:WaitForChild("Screen"))`: `Screen.fit(gui, rootFrame)` keeps a full-size root frame (AnchorPoint 0.5, Position 0.5) at the right scale (call once), `Screen.phone(gui)` true on a small phone, `Screen.touch()`.

## Look
Colours: panel (16,14,18), panel light (26,22,28), border (92,74,50), text (232,220,196), dim (148,138,122), ember (240,142,52), danger (255,92,80), gold (245,204,92). Fonts: Fondamento for titles, GothamMedium for the rest. Corners 6 to 8.
ScreenGui "EndCard", ResetOnSpawn false, DisplayOrder 20, IgnoreGuiInset true. A dark cover over the whole screen (10,8,12, transparency 0.3) that also stops clicks to the game (Active true).
The card in the middle, 420 wide, must fit in 640 x 330 (a small phone in landscape). From top to bottom:
1. Title "The watch has fallen" (Fondamento 26, danger).
2. The cause (GothamMedium 16, text), e.g. "You starved". Hidden when missing.
3. The tip in a box with panel light: a small gold label "Tip" (12) and the text (15, wrapped, at most 2 lines).
4. One line with facts, three small columns of equal width: "Nights" 1, "Fire" II (roman, and below it small and dim "60 / 72", nothing at the highest level), "Your best" 3 (gold with the small word "New record!" when Record is true).
5. Buttons, one below the other so that a thumb does not hit the wrong one: "Play again" (full width, height 54, ember background, dark text, Fondamento 24), then 10 pixels of space, then "Back to the wagons" (full width, height 40, panel light, dim text 15).
It fades and slides in within 0.35 s. Numbers count up is NOT wanted.

## Behaviour
- After "Play again": the button turns to "Ready" with a check mark, not clickable; if AgainAt > 0 it shows "Starts in 8" (whole seconds, `workspace:GetServerTimeNow()`), and nothing else changes until the server clears AtCard. If after 12 s nothing happened (AtCard still true, AgainAt = 0), it becomes clickable again.
- Not pressed yet, but AgainAt > 0 (a friend pressed): "Play again (8)".
- Not pressed and Phase is "Day" or "Night" (the friends started without this player): the title changes to "Your friends ride on" (text colour), the button reads "Join them".
- "Back to the wagons": reads "On the way..." and is not clickable for 12 s.
- Guard against double clicks. When AtCard becomes false: hide at once and reset everything.
- Gamepad: when the card opens and `UserInputService.PreferredInput == Enum.PreferredInput.Gamepad`, set `GuiService.SelectedObject` to the big button; clear it when the card closes. Enter on the keyboard is NOT bound.
