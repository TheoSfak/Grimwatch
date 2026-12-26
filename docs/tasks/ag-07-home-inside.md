# Task for Antigravity: the inside of the house (`HomeKits.luau`)

Write ONE complete Luau ModuleScript. Reply with the code only, in one ```luau block. No explanations.

## What it is
The players build a small house at the keep and upgrade it from level 1 to 4. Going in moves them to a room far away
from the map. This module builds that room out of plain Parts and a few ready meshes. Server side, no game logic, no prompts.

## API
```luau
local HomeKits = {}
-- Returns a Model (not parented) and a table of spots, all relative to the middle of the floor, whose top is at y = 0.
-- The door is in the middle of the front wall, which is at -Z. Everything faces into the room.
function HomeKits.build(level: number, helpers): (Model, Spots)
return HomeKits
```
`helpers.mesh(parent, name, bottom: CFrame, scale: number | Vector3, solid: boolean): BasePart` puts a ready mesh with its foot on `bottom`. It faces -Z.
Names you may use, with their size at scale 1 in studs (x, y, z): Workbench (6, 4.6, 3), Cupboard (3.6, 5.8, 1.8), Barrel (2.5, 3.2, 2.5), Crate (2.8, 2.5, 2.8), Bed (4, 4.9, 6.4: the pillow is at +Z).
Because these sizes are only close, read `part.Size` after placing when something must stand on top.
`helpers.flame(parent, name, cframe, range, brightness)` puts a small burning ember with a light. Use at most 4 per level.

`Spots` = `{ Door: CFrame, Entry: CFrame, Fire: CFrame, Table: CFrame, Beds: {CFrame}, Bench: CFrame?, Shelf: CFrame?, Vault: CFrame?, Size: Vector3 }`
- Door: middle of the door at y = 4. Entry: where a player stands after coming in, y = 3, 5 studs from the door, looking at the room.
- Fire: in front of the fireplace, y = 3. Table: middle of the table top. Beds: middle of each bed, y = 3.
- Bench (level 2 up): middle of the workbench, y = 3. Shelf (level 3 up): healer's shelf, y = 3. Vault (level 4): strongbox corner, y = 3.

## The levels (inside width x depth x height)
1. Timber hut 24 x 18 x 13: plank floor, plaster and dark timber walls, stone fireplace with a chimney breast and a fire, 1 bed, a table with 2 stools, a candle, bread and mugs, a woven rug, one window, a barrel.
2. Cottage 30 x 22 x 14: a bigger fireplace, 2 beds, workbench, cupboard, shelves with pots, 2 windows, a second rug, a hanging lantern.
3. Oak hall 36 x 26 x 16: 3 beds with curtains or screens between them, healer's shelf with small green and white bottles, crossed swords over a round shield on the wall, a table with 4 stools, visible ceiling beams.
4. Keep manor 42 x 30 x 18: stone floor with a long red carpet, stone pillars, a long feast table with 6 stools and plates, 5 beds along one side, strongbox corner behind an iron grille with crates and gold bars, a wheel chandelier, red banners with a yellow sun.

## Rules
- Closed on all sides with solid walls, floor (1.5 thick) and ceiling. No gaps. Everything `Anchored`, `CanTouch = false`.
- Furniture and walls `CanCollide = true`; small things (mugs, bottles, rugs, carpets) `CanCollide = false` and `CastShadow = false`.
- Leave a free way at least 5 studs wide from the door to the fire, the table and every bed. Nothing within 6 studs of Entry. Do not let furniture overlap.
- Windows: a frame with a part named exactly "Pane" (Neon, warm yellow, the game recolours it at night). The door: a part named "DoorLeaf", closed, with planks and iron bands.
- At most 110 parts at level 1, 150, 200 and 260 at the others. No loops without a limit, no wait calls, no services other than none, no `script`, no `require`.
- Colours: timber (92,64,42), dark timber (62,44,32), plaster (196,178,146), stone (120,114,106), cloth red (140,48,44), brass (196,150,74), linen (222,202,156). Materials: WoodPlanks, Wood, Plaster, Cobblestone, Slate, Fabric, Metal.
- No blood, no alcohol labels, no text.
- A Cylinder part's round axis is X. Get rotations right: stool seats, plates, mugs and the chandelier wheel must lie flat (rotate by 90 degrees around Z).
- `--!strict` is not needed. Tabs for indentation. Short comments in plain English.
