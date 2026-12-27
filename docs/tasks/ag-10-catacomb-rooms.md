# Task for Antigravity: the rooms of the catacombs (`CatacombKits.luau`)

Write ONE complete Luau ModuleScript. Reply with the code only, in one ```luau block. No explanations.

## What it is
Medieval catacombs deep under a graveyard: five rooms in a row, joined by corridors, a boss at the end. This module only builds
them out of plain Parts and a few ready meshes. Server side, no game logic, no prompts, no waits.

## API
```luau
local CatacombKits = {}
-- pick: { Bones = 1..3, Fork = 1..3, Choir = 1..3 }: which version of the three fight rooms
-- Returns a Model (not parented) and spots, all relative to the origin
function CatacombKits.build(pick, helpers): (Model, Spots)
return CatacombKits
```
`helpers.mesh(parent, name, bottom: CFrame, scale: number | Vector3, solid: boolean): BasePart` puts a ready mesh with its foot on `bottom`, facing -Z.
Names you may use, size at scale 1 (x, y, z): Column (4, 10.1, 3.7), Grave (1.8, 2.3, 1), Barrel (2.9, 3.2, 2.3), Crate (3.5, 2.5, 3.4), FireBasket (2.9, 5.2, 2.9), Rock (5.6, 3.7, 5), Mushrooms (1.6, 1.5, 1.6), Bell (3.4, 4.4, 3.4), Cage is NOT allowed.
`helpers.flame(parent, name, cframe, range, brightness)` puts a small ember with fire and a light. At most 12 in all.

## Layout (looking from above; the way goes along -Z; floor top at y = 0 everywhere; no steps, no holes, nothing to fall into)
| Room | Model name | Inside size x by z | Centre z | Height |
|---|---|---|---|---|
| 1 Stairs | "Stairs" | 26 x 26 | 0 | 16 |
| 2 Hall of Bones | "Bones" | 46 x 42 | -48 | 18 |
| 3 Drowned Fork | "Fork" | 50 x 46 | -106 | 18 |
| 4 Choir | "Choir" | 40 x 58 | -172 | 20 |
| 5 Sanctum | "Sanctum" | 76 x 76 | -253 | 28 |
All rooms are centred on x = 0. Corridors 12 wide and 13 high, along x = 0, fill the gaps between the rooms, in the Model "Corridors".
Each room and corridor has its own closed walls (3 thick), floor (2 thick) and ceiling (2 thick). Leave the 12 x 13 openings where corridors meet the rooms. No gaps anywhere: outside is nothing.
Everything is one Model "Catacombs" with these child Models.

1. Stairs: a stone stair against the +Z wall going up into a dark arch (only for the eyes, solid), two FireBaskets, old crates.
2. Bones: walls with rows of dark niches with stacked round pale stones and simple long pale sticks ("old bones", stylised, clean, never bloody), stone coffins. Version 1: four coffins in two rows. Version 2: six pillars. Version 3: a round stone altar in the middle with candles.
3. Fork: shallow dark teal water (a flat glassy part, CanCollide false, 0.15 above the floor) over most of the floor with a dry way. On the -X side an alcove 14 deep with the treasure chest place. Version 1: way in the middle. Version 2: way along +X. Version 3: stepping plates.
4. Choir: rows of broken stone benches left and right, a red worn carpet in the middle, a big cracked round window shape (teal Neon pieces, dim) high on one side wall. Version 1: benches on both sides. Version 2: three fallen Columns to walk around. Version 3: hanging bells high up under the ceiling.
5. Sanctum: round look inside the square: 8 big Columns in a circle of radius 31, a round inlaid floor ring of brass (thin, flat, CanCollide false), an empty bell frame at the -Z end, 4 brazier places near the corners of the middle square. The middle circle of radius 28 is completely free.

## Spots (CFrames unless said otherwise)
- Entry: (0, 3, 6) looking to -Z. Exit: (0, 4, 10), at the foot of the stair.
- Fights = { Bones = {8 CFrames}, Fork = {8}, Choir = {8} }: y = 3, free places for creatures, at least 5 studs from walls and things, not within 12 studs of the room's +Z opening.
- Gates = { Bones, Fork, Choir }: the middle of the opening in the -Z wall of that room, y = 6.5. The game puts a gate there.
- Door = the same for the opening in the +Z wall of the Sanctum.
- Chest: CFrame on the floor (y = 0) in the alcove, facing +X.
- Boss: (0, 0, -268) looking to +Z. Braziers = { 4 CFrames } on the floor at x = ±21, z = -253 ± 21.
- Middle: Vector3.new(0, 0, -253). Rubble = { 10 CFrames } on the floor along the way from the Sanctum to the Stairs, at least 4 studs beside the middle line, where stones may fall.

## Rules
- At most 480 parts in all. Prefer few big parts. Everything `Anchored = true`, `CanTouch = false`.
- Floor, walls, ceiling, coffins, benches, columns `CanCollide = true`; decoration `CanCollide = false`, `CanQuery = false` and `CastShadow = false`.
- From the entry to the Sanctum there is always a free way at least 8 wide.
- Colours: stone (92,92,100), dark stone (62,62,70), pale stone (190,182,160), cloth red (110,40,40), brass (176,130,62), teal (60,150,150). Materials: Cobblestone, Slate, Basalt, Fabric, Metal, Glass, Neon (little).
- A Cylinder part's round axis is X: flat rings and round altars must be rotated 90 degrees around Z.
- No blood, no text, no religious symbols, no `script`, no `require`, no services, no loops without a limit. Tabs. Short comments in plain English.
