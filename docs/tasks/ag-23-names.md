# Task for Antigravity: names in the world (`Names.client.luau`)

Write ONE complete Luau LocalScript (StarterPlayerScripts). Reply with the code only, in one ```luau block. No explanations. Do not use any tools, do not read or write files.
A medieval survival game on Roblox. Two jobs: names over the buildings of the keep, and names over things on the ground that never overlap. Things far away are not loaded (streaming), so use FindFirstChild and be ready for things that come and go.

Start with:
```luau
if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end
```
`Config = require(ReplicatedStorage:WaitForChild("Config"))`. Fonts: Fondamento for names, GothamMedium for the second line. Text colour Color3.fromRGB(240, 230, 208), second line Color3.fromRGB(200, 186, 160), gold for rare things Color3.fromRGB(255, 214, 120), text stroke Color3.fromRGB(12, 10, 14) with transparency 0.25.

## 1. Buildings
In `workspace:WaitForChild("World")`, by child name: name / second line / height of the label above the ground (y = 2) :
- Beacon: "The Fire" / "Feed it to widen the light" / 17
- CraftTable: "Craft Table" / "Make tools and build the keep" / 9
- Forge: "Smithy" / "Melts ore into bars" / 15
- Stockpile: "Stockpile" / "Shared by everyone" / 9
- Bell: "Keep Bell" / "Calls the night early" / 11
And everything in `workspace:WaitForChild("Built")` (Models that come and go) whose name is the Id of a recipe in `Config.Recipes` with `Kind == "Place"`: name = recipe.Name, no second line, height = top of the model's bounding box + 1.5. NOT for these ids: TorchStake, Palisade, StrongWall, Rampart, Gate, IronGate, Spikes, Trap, Snare, Brazier, EmberTrench, Home.
The place = the model's pivot in x and z. One BillboardGui per building (`Adornee` = an invisible anchored holder part 0.2 studs big without collision, query and touch, or an Attachment on workspace.Terrain; AlwaysOnTop true, LightInfluence 0, size 220 x 44 pixels), created when it comes near the first time and destroyed when the building is gone.
Visible by the flat distance d of the own HumanoidRootPart: fades in from 46 to 38 studs, fades out from 15 to 11 studs (closer than that the game shows its own button). Only the 3 nearest at the same time. While a label's second line is there, it shows only below 30 studs. Text sizes 18 and 13. Hide all while the own attribute `Status` is not "Alive".

## 2. Things on the ground
`workspace:WaitForChild("GroundItems")` holds Parts with the attribute `ItemId`. `Config.Items[id]` = `{ Name, Rare }`. The parts bob and turn, so take their position once when grouping.
- Every 0.25 s: take the parts closer than 26 studs to the camera focus (the own HumanoidRootPart), nearest first, at most 40. Join the same ItemId within 5 studs of each other to ONE group. The label says "Log" for one and "Log x3" for more, and floats 1.7 studs above the middle of the group.
- Then keep the labels apart on the screen: project each label (`Camera:WorldToViewportPoint`), its box is about 9 pixels per letter wide and 22 high. From near to far: if a box touches one that is already placed, move it up by 20 pixels, at most 4 times, and if it still touches, hide it. Apply the move with `BillboardGui.StudsOffsetWorldSpace` or a pixel offset of the TextLabel inside (better: the gui is higher than the text, and the label moves inside; ClipsDescendants off).
- At most 8 labels at the same time. Reuse the BillboardGuis from a pool, never create any in the loop once the pool is full. Text size 19, Fondamento, AlwaysOnTop false, LightInfluence 0.
- Keep a group's label on the same gui from one tick to the next (key: ItemId and the position rounded to 4 studs), so that nothing flickers, and move it smoothly to its new place inside the gui.

Everything together must cost little: no work per frame except fading and moving the visible labels. Short comments, small functions, tabs, no deprecated APIs, no image assets.
