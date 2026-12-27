# Task for Antigravity: the goal line for newcomers (`GoalLine.client.luau`)

Write ONE complete Luau LocalScript (StarterPlayerScripts). Reply with the code only, in one ```luau block. No explanations. Do not use any tools, do not read or write files.
A medieval survival game on Roblox. A newcomer sees ONE short line under the clock and ONE small gold arrow over the thing to go to. The server decides who is a newcomer and which goal is next. It must never break when something is missing: use FindFirstChild and checks. Things far away are not loaded (streaming).

Start with:
```luau
if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end
```

## What it gets
- Attribute `Goal` on the LOCAL player: "" or nil = show nothing. Otherwise "Wood", "Fire", "Food", "Map", "Light", "Stay".
- Attribute `Status` on the local player: show only while it is "Alive".
- `RunState = ReplicatedStorage:WaitForChild("RunState")`, attributes: `BeaconFed`, `BeaconNextFed` (fuel now, fuel for the next level), `SafeRadius` (the light around the fire, whose middle is at x=0 z=0), `Stock_Log` (logs in the stockpile).
- Local player attributes `Inv_Log`, `Inv_Coal` (carried).
- World: `workspace.Resources` (Models named "Tree" and "Bush"; a Tree has the attribute `Felled` true when it is down; a Bush can be picked while a ProximityPrompt inside it has `Enabled` true), `workspace.GroundItems` (Parts with attribute `ItemId`: "Log", "Berries"...), fire = (0, 9, 0), table = `workspace.World.CraftTable` (Model; pivot).

## Texts and targets
"near" = the nearest by flat distance (x, z) from the own HumanoidRootPart.
- Wood: a ground "Log" within 40 studs → "Pick up the logs", arrow on it. Else "Chop a tree", arrow on the nearest standing Tree.
- Fire: carrying Log or Coal → "Feed the fire  36 / 72" (BeaconFed / BeaconNextFed, whole numbers), arrow on the fire. Else "Bring more logs to the fire  36 / 72" with the target of Wood.
- Food: ground "Berries" within 40 → "Pick up the berries". Else "Pick berries", arrow on the nearest Bush that can be picked.
- Map: need = 3; have = Inv_Log + Stock_Log. have >= 3 → "Craft the map at the table", arrow on the table. Else "Get logs for the map  1 / 3" with the target of Wood.
- Light: outside SafeRadius - 4 → "Night is near. Go back to the fire", arrow on the fire. Inside → "Night is near. Stay in the light", no arrow.
- Stay: outside → "Get back into the light!", arrow on the fire, text in Color3.fromRGB(255, 176, 166). Inside → "Stay in the light until dawn", no arrow.
No target found → the text without an arrow.

## Look
- Colours: panel Color3.fromRGB(16, 14, 18), gold Color3.fromRGB(245, 204, 92), text Color3.fromRGB(232, 220, 196). Fonts: Enum.Font.GothamMedium.
- The line: a pill (corner 13, height 26, AutomaticSize X, padding 14 left and right, background transparency 0.35), text size 15 gold, no wrapping. LayoutOrder = -1. Parent it to the Frame `TopStack` that is found by `PlayerGui:WaitForChild("GrimwatchHud"):WaitForChild("HudRoot"):WaitForChild("TopStack")` (it has a vertical UIListLayout and its own scale, so do not scale anything there).
- When the goal CHANGES to another one: a check mark "✓" before the OLD text in green Color3.fromRGB(92, 174, 102) for 0.9 s, then the new line fades in (0.25 s). Not when the new goal is Light or Stay (then switch at once), and not on the first goal.
- The arrow: an own ScreenGui "GuideArrow" (IgnoreGuiInset true, ResetOnSpawn false, DisplayOrder 0). A gold chevron pointing down made of two rotated rounded Frames (each 16 x 5, plus a dark UIStroke 1), and below it the distance as "24" (text size 13, TextStroke) only when farther than 20 studs. It bobs 4 pixels up and down (period 1 s).
  - Position: `Camera:WorldToViewportPoint(target + Vector3.new(0, height, 0))`: height 7 for a tree or bush, 3 for things on the ground, 6 for the table, 14 for the fire.
  - On the screen: it hangs above that point. Off the screen or behind the camera: clamp it to an ellipse around the middle (half width 38% of the screen, half height 30%) and rotate the chevron so that it points outwards to the target; for a point behind the camera flip the direction correctly.
  - Within 9 studs (flat) of the target: hide the arrow, the game shows its own button there.
- Choose the target at most 4 times a second and keep the old one while it is still valid and not more than 12 studs farther than the nearest one (no flicker). Move the arrow every frame (RenderStepped). Do nothing at all per frame while Goal is empty.
