# Task for Antigravity: fire from the sky, the stone slam and four new things

Use no tools and run no commands. Everything you need is in this message. Reply with exactly TWO ```luau blocks in this order, each starting with a comment line with its name (BeastView, Looks). No other text.

A medieval survival game on Roblox, phone first. Two new creatures: the Cinder Rook flies and drops burning coals; the Ruin Gargoyle slams the ground. Chunky, simple, readable shapes made of Parts; no images, no meshes, no third-party assets. Tabs, short comments, no type annotations, no deprecated APIs.

## 1. BeastView.client.luau (complete LocalScript in StarterPlayerScripts)
Starts with `if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end`.
- `ReplicatedStorage.Remotes.Fx` (UnreliableRemoteEvent) `OnClientEvent(name, position, extra)`, position and extra are Vector3:
  - "emberDrop": a glowing coal (ball 1.3, Neon orange with a dark crust of 3 small blocks, a small trail of sparks) falls from `position` to `extra` (on the ground) in 0.8 s, faster and faster. During these 0.8 s a red-orange ring lies on the ground at `extra`, radius 4.5 (thin flat ring of 16 short Neon parts), pulsing, so that everybody sees where to step away.
  - "emberFire": the ground burns at `position` for 4.5 s, radius 4.5: the ring stays (dim), about 9 small flames (ParticleEmitters or small Neon wedges that flicker, your choice, but cheap), one PointLight (orange, Range 14, Brightness 1.6, no shadows), dark scorched disc 0.05 above the ground. Everything dies out in the last 0.6 s.
  - "stoneWarn": a pale golden ring on the ground at `position` that grows from radius 2 to radius 11 in 1 s (24 thin flat parts), brighter and brighter, then is gone.
  - "stoneSlam": a shock wave from `position`: a ring of 18 small stone blocks (Slate, grey-gold) that jump up and outward to radius 11 in 0.35 s and fall, one flat dust ring, a burst of dust (one Emit), and if the own character is within 24 studs a short soft camera shake (0.25 s) through `Humanoid.CameraOffset` that always returns to zero.
  - "stoneChip": 5 small stone chips and a few sparks at `position`, 0.4 s (a blow that its wings stopped).
- Models in `workspace.Enemies` with attribute `Burning` = true: two small flame ParticleEmitters and a weak orange PointLight (Range 8) on the PrimaryPart (which may arrive later or be nil), removed when the attribute is false or nil.
- Parts are pooled or destroyed, nothing runs per frame while nothing is shown. At most 6 "emberFire" at once, the oldest one goes first.

## 2. Looks: entries for a table `BLOCKS` (how items look on the ground and in the bag, about 1.5 to 2 studs)
Existing helpers: `part(shape, size, cframe, color, material)`, `barrel(length, width, cframe, color, material)` (a cylinder along Z), `post(height, width, cframe, color, material)` (upright cylinder), `at = CFrame.new`, `tilt(x, y, z)` in degrees, `Ball, Block, Tube`, `M = Enum.Material`, colours `WOOD, IRON, BRASS, LINEN, LEAF`. An entry returns a list of parts; the first one is the main one, at the origin. Example:
```luau
-- A disc that faces +X
function BLOCKS.Shield()
	local list = {
		part(Tube, Vector3.new(0.2, 2.3, 2.3), at(), Color3.fromRGB(128, 42, 40), M.Wood),
		part(Tube, Vector3.new(0.16, 2.5, 2.5), at(-0.04, 0, 0), IRON, M.Metal),
		part(Block, Vector3.new(0.08, 2.2, 0.3), at(0.1, 0, 0), LINEN, M.Wood),
		part(Ball, Vector3.new(0.66, 0.66, 0.66), at(0.08, 0, 0), BRASS, M.Metal),
	}
	return list
end
```
Write: `BLOCKS.AshQuill` (a big charcoal feather with a glowing orange shaft), `BLOCKS.StoneShard` (a broken piece of grey stone with a golden vein and a flat worked edge), `BLOCKS.FireBolt` (three short crossbow bolts bound together, tips wrapped and glowing orange), `BLOCKS.GiltShield` (a round shield that faces +X like the example, same size: grey stone rim, golden face, two small bat wings in relief, a horned boss; worn on the arm, so it must look good from the front). At most 14 parts each. Use SmoothPlastic, Slate, Metal or Neon. Each must be clearly different from the others at 48 pixels.
