# Task for Antigravity: the Play button in the lobby (`LobbyPlay.client.luau`)

Write ONE complete Luau LocalScript (StarterPlayerScripts). Reply with the code only, in one ```luau block. No explanations. Do not use any tools, do not read or write files.
The lobby is a camp with a fire in the middle (x=0 z=0) and five wagons behind it. Walking into the glowing ring behind a wagon seats you. A newcomer does not see the wagons, so a big button "Play" walks the character to a free one.

Start with:
```luau
if not require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end
```

## World
- `workspace.Lobby.Wagons` holds 5 Models. Attributes: `Number` 1..5, `State` "Empty" | "Choosing" | "Open" | "Leaving". Each has a Part `Board` (invisible box over the ring; its Position is the place to walk to; use the ground height of the character).
- Attribute `Wagon` on the local player: 0 = not on a wagon, otherwise its number. The server seats the player when the character is inside Board, nothing to send.
- Obstacles: the fire (radius about 11), a notice board, benches, people. Use PathfindingService with `{ AgentRadius = 3, AgentCanJump = false }`.

## Button
- ScreenGui "LobbyPlay" (ResetOnSpawn false, DisplayOrder 4, ScreenInsets CoreUISafeInsets). A TextButton "Play", bottom middle (AnchorPoint 0.5, 1, 18 pixels above the edge), 190 x 58, corner 10, ember background Color3.fromRGB(240, 142, 52), dark text Color3.fromRGB(16, 14, 18), Enum.Font.Fondamento 30, UIStroke gold Color3.fromRGB(245, 204, 92) 1. A slow soft pulse of the stroke thickness (1 to 3, period 1.6 s). A UIScale: 0.85 when the screen is lower than 500 pixels, else 1.
- Visible only while Wagon is 0 or nil and the character is alive. On a phone it must not lie under the jump button (bottom right) or the stick (bottom left): the middle is free.
- While walking the button reads "Stop" with panel background (26, 22, 28) and light text (232, 220, 196).

## Walking
- Press: choose the nearest wagon with State "Empty" (by flat distance from the character). None empty: show under the button for 3 s "All wagons are taken. One will be free soon" (small, 14) and do nothing. Never choose an "Open" one: that belongs to somebody.
- Compute the path to Board.Position (ground height), walk the waypoints with Humanoid:MoveTo, next waypoint within 3.5 studs, at most 2 s for each. If the path fails: walk straight around the fire by a point at radius 24 on the side of the target, then to the target.
- Stuck (moved less than 1 stud in 1.2 s): jump once and compute the path again, at most 3 times, then stop.
- If the wagon is no longer Empty on the way: choose another one.
- Stops at once when: the player presses the button again; the player moves by themselves (`require(PlayerScripts.PlayerModule):GetControls():GetMoveVector().Magnitude > 0.2`, checked each step, guarded with pcall); Wagon becomes > 0; the character dies or is replaced. Stopping calls MoveTo with the own position. If seated by something else (`humanoid.Sit`), jump first.
- Only one walk at a time (token). Total limit 25 s. Humanoid:MoveTo ends by itself after 8 s, so call it again for the same waypoint every 0.25 s.
- Gamepad: ButtonY presses it when `UserInputService.PreferredInput == Enum.PreferredInput.Gamepad`, and the text is then "Play  Y". On a keyboard the key P presses it and the text is "Play  (P)", not while a TextBox has the focus. On touch just "Play". Update the text when PreferredInput changes.
