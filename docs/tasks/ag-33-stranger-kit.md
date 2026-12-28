# Task for Antigravity: the stranger at the gate, his cloth and the glass of the false sun

Use no tools and run no commands. Everything you need is in this message. Reply with exactly TWO ```luau blocks in this order, each starting with a comment line with its name (StrangerKit, Looks). No other text.

A medieval survival game on Roblox, phone first, low-poly, dark but never gory. At dusk a hooded old man asks for shelter. He is either a poor trader or a traitor in disguise, and both must look EXACTLY the same in the parts list (names, sizes, colours), so that only what he does gives him away. Tabs, short comments, no type annotations, no deprecated APIs, no images, no meshes, no third-party assets.

## 1. StrangerKit.luau (ModuleScript, server)
`StrangerKit.build()` returns an R15 model (not parented) or nil if Roblox fails.
- Body: `Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)` in a pcall, with HeightScale 0.95, WidthScale 0.85, DepthScale 0.9, HeadScale 1. Then remove its BodyColors, paint the limbs (skin: head and hands 188,140,108; clothes: worn brown and grey-green Fabric; feet dark leather), limbs CanCollide false except HumanoidRootPart. Hands are painted like sleeves by Roblox, so cover each hand with a Block of size hand.Size * 1.04 in the skin colour.
- Clothes are Parts welded with WeldConstraints to the limb they belong to (Massless, CanCollide/CanQuery/CanTouch false, CastShadow only on the big ones), at most 26 parts:
  - a long patched cloak (upper body and a skirt of 3 widening pieces on LowerTorso, two patches in other colours, a rope belt),
  - a deep hood: the face stays visible from the front but lies in shadow (hood pieces around the head: top, back, two sides, a brim that hangs a little over the forehead), plus a small cape on the shoulders,
  - a long grey beard (2 to 3 pieces) and bushy brows,
  - a pack with a rolled blanket and a tin cup on his back,
  - a crooked wooden staff in the RightHand (about 5.4 long, named "Staff", 2 to 3 pieces, all named "Staff"),
  - a small lantern that hangs from his belt on the left (parts named "BeltLantern", the glass Neon 255,196,110 with one PointLight Range 12 Brightness 1.1 no shadows),
  - two eyes: small Neon balls named "Eye" (0.13) on the front of the head under the brim, Transparency 1 (a script shows them later).
- `Name = "Stranger"`, PrimaryPart HumanoidRootPart. Humanoid: DisplayDistanceType None, HealthDisplayType AlwaysOff, WalkSpeed 9, BreakJointsOnDeath false. Nothing anchored.
`StrangerKit.cloth(cframe)` returns an anchored Model "TraderCloth" (at most 14 parts): `cframe` stands on the ground and looks to the customers (-Z). A patterned woven cloth about 9 wide and 4 deep, two corner stones, a small open sack, a tin lamp, and three low wooden boxes in a row, each with a flat top. The model has three Attachments in its PrimaryPart (the cloth), "Spot1" to "Spot3", 1.4 above the tops of the boxes (goods float there). CanCollide false for all, CanQuery false.

## 2. Looks: one entry for a table `BLOCKS` (how items look on the ground and in windows, about 1.5 to 2 studs)
Existing helpers: `part(shape, size, cframe, color, material)`, `post(height, width, cframe, color, material)` (upright cylinder), `at = CFrame.new`, `tilt(x, y, z)` in degrees, `Ball, Block, Tube`, `M = Enum.Material`, colours `WOOD, IRON, BRASS, LINEN, LEAF`. An entry returns a list of parts; the first one is the main one, at the origin. Example:
```luau
function BLOCKS.Shield()
	local list = {
		part(Tube, Vector3.new(0.2, 2.3, 2.3), at(), Color3.fromRGB(128, 42, 40), M.Wood),
		part(Ball, Vector3.new(0.66, 0.66, 0.66), at(0.08, 0, 0), BRASS, M.Metal),
	}
	return list
end
```
Write `BLOCKS.Dawnglass`: a shard of a false sun, set in a small brass claw on a short chain: three jagged golden-violet Neon splinters around a bright core. At most 12 parts. It must be clear at 48 pixels.
