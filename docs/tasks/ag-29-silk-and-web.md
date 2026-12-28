# Task for Antigravity: web, venom and the silk items

Use no tools and run no commands. Everything you need is in this message. Reply with exactly FOUR ```luau blocks in this order, each starting with a comment line with its name (WebView, Looks, Mantle, Snare). No other text.

A medieval survival game on Roblox, phone first. Giant spiders spit web and poison; their silk is a new material. Chunky, simple, readable shapes made of Parts; no images, no meshes, no third-party assets. Tabs, short comments, no type annotations, no deprecated APIs.

## 1. WebView.client.luau (complete LocalScript in StarterPlayerScripts)
Starts with `if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end`.
- `ReplicatedStorage.Remotes.Fx` (UnreliableRemoteEvent) `OnClientEvent(name, position, extra)`:
  - "webSpit": a ball of web flies from `position` to `extra` (both Vector3, extra is on the ground) in `(distance / 55)` seconds in a low arc (height 2.5), a white ball (1.1) with 5 thin strands trailing, slightly spinning. On landing a splat: 7 thin flat white strands like a star, 6 studs wide, just above the ground, plus one Emit of small white flecks; it fades out in 2.4 s.
  - "webCut": 8 short white strands burst from `position` and fall, 0.5 s.
- For EVERY player character: attribute `Webbed` = true on the Player: 6 white strands (thin Parts, welded with WeldConstraint or Weld to the lower legs and feet, massless, no collision/touch/query) wrap around the legs; removed when it becomes false or the character goes. `Venom` = true on the Player: a ParticleEmitter with few small green bubbles (Rate 7, Color (120, 210, 80)) on the UpperTorso.
- For the own player while `Venom` is true: a soft green frame round the edges of the screen: four Frames with UIGradient at the edges (thickness 12% of the screen), color (70, 150, 40), pulsing between 0.55 and 0.75 transparency once a second, fades in 0.25 s and out in 0.6 s. ScreenGui ResetOnSpawn false, IgnoreGuiInset true, DisplayOrder 0, never takes input.
- For models in `workspace.Enemies` with attribute `Caught` = true: 5 white strands over its PrimaryPart (which may arrive later or be nil), removed when the attribute is false.
- Parts are pooled or destroyed, nothing runs per frame while nothing is flying or shown.

## 2. Looks: entries for a table `BLOCKS` (how items look on the ground and in the bag, about 1.5 to 2 studs)
Existing helpers: `part(shape, size, cframe, color, material)`, `barrel(length, width, cframe, color, material)` (a cylinder along Z), `post(height, width, cframe, color, material)` (upright cylinder), `at = CFrame.new`, `tilt(x, y, z)` in degrees, `Ball, Block, Tube`, `M = Enum.Material`, colours `WOOD, IRON, BRASS, LINEN, LEAF`. An entry returns a list of parts; the first one is the main one, at the origin. Example:
```luau
function BLOCKS.Bandage()
	return {
		barrel(1.05, 1.05, at(), LINEN, M.Fabric),
		barrel(1.07, 0.4, at(), Color3.fromRGB(196, 180, 146), M.Fabric),
	}
end
```
Write: `BLOCKS.Silk` (a skein of shining white silk, twisted, tied in the middle, bluish shadow parts), `BLOCKS.SilkDressing` (a folded white silk dressing with a green leaf and a wax seal), `BLOCKS.SilkString` (a coiled silver-white bowstring with two loops round a small wooden winder), `BLOCKS.WebSnare` (a small round net of web between four short sticks). At most 10 parts each. Each must be clearly different from the others at 48 pixels.

## 3. Mantle: `function DRAW.Mantle(_, _, s, put)`
A light silk mantle worn over the shoulders and armour, seen on the player. `s("UpperTorso")` gives the size of a limb (Vector3), `put(limb, shape, size, offsetCFrame, color, material)` adds a part welded to that limb. Existing here: `V = Vector3.new`, `C = Color3.fromRGB`, `at`, `tilt`, `M`, `Ball, Block, Tube`. The body looks to -Z. Example of the existing fur cloak:
```luau
function DRAW.Cloak(_, _, s, put)
	local t = s("UpperTorso")
	local u = t.X / 2
	put("UpperTorso", Block, V(t.X * 1.2, 0.36 * u, t.Z * 1.36), at(0, t.Y * 0.46, 0.04 * u), C(190, 164, 134), M.Fabric)
	put("UpperTorso", Block, V(t.X * 1.06, 2.9 * u, 0.14 * u), at(0, t.Y * 0.44 - 1.42 * u, t.Z * 0.62 + 0.28 * u) * tilt(-8, 0, 0), C(112, 62, 52), M.Fabric)
end
```
The mantle: short, pearl white (226, 230, 238) with a silver-blue hem, a scarf round the neck, two shoulder flaps on LeftUpperArm and RightUpperArm, a pointed back piece that ends at the belt, a small silver spider brooch in front. It may be worn together with the cloak and with iron armour (chest armour is 1.1 wide and 1.18 deep relative to the torso), so it lies a bit further out. At most 14 parts.

## 4. Snare: `local function webSnare(model)`
A web stretched low over the ground between short stakes, seen by the players who placed it; 7 x 7 studs, 1 stud high. Helper: `block(model, name, size, cframe, color, material, solid)` returns the Part; the origin is the bottom centre, y = 0 is the ground. Six stakes in a ring, 6 spokes and two rings (6 short strands each) of thin white strands (0.08 thick), slightly sagging to the middle. Material Fabric for strands, Wood for stakes, solid = false everywhere. Use loops.
