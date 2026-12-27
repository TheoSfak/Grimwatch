# Task for Antigravity: the villagers in the lobby come alive

Write ONE client script, `src/StarterPlayer/StarterPlayerScripts/LobbyLife.client.luau`. Answer with the script only, in one ```lua block. Use no tools. Plain Luau, tabs, short comments in simple English, no `--!strict`.

## What exists
The server builds the villagers before the script runs. They stand in `workspace.Lobby.Villagers` (use WaitForChild). Each is a normal Roblox R15 character model with `Humanoid`, `Humanoid.Animator` and an **anchored, non-colliding `HumanoidRootPart`** (PrimaryPart). Move them only with `model:PivotTo(cframe)`. The server never moves them, so each client plays its own show. Models may still arrive when the script starts: handle `ChildAdded` too, and WaitForChild the root and the Animator.

Attributes on each model:
- `Role` (string), `Group` (number: who belongs together), `Slot` (number, 1, 2, 3... inside the group)
- `Home` (CFrame): where it stands and looks at the start. Feet are right at this height, so keep Y when you move it.
- `Centre` (Vector3): only for Dancer (middle of the dance floor), Runner and Stroller (middle of their round walk)
- `Radius` (number): only Runner and Stroller. Stroller also has `From` and `To` in degrees: it walks to and fro on that part of the circle. Angle a means `Centre + Vector3.new(math.sin(a), 0, -math.cos(a)) * Radius`.
- `Stops` (string of numbers in degrees "80,120,160"), only Lamplighter, on the same kind of circle.

First lines of the script:
```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
if not require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end
```

## Animations that you may use (all owned by Roblox)
idle 507766388, walk 507777826, run 507767714, sit 2506281703, wave 507770239, point 507770453, laugh 507770818, cheer 507770677, dance A 507771019, dance B 507776043, dance C 507777268. Load each only once per model. Looping: idle, walk, run, sit, dances. For other poses (holding hands, strumming, stirring, holding out a flower, a bow) turn the joints yourself: after the animations of a frame, in `RunService.PreSimulation`, set `Motor6D.Transform` of RightShoulder, LeftShoulder, RightElbow, LeftElbow, Neck, Waist, Root. Some rigs may use `AnimationConstraint` in place of Motor6D: it also has `Transform`, so find the joint by name with `:FindFirstChild(name, true)` and use whatever has that property.

## Roles
- **Dancer** (groups of 2, two or three pairs on one floor): each pair turns slowly around its own middle and all pairs circle around `Centre`. Phases that follow each other: both hands joined and turning together (about 8 s), one spins under the raised arm, apart with a dance animation and clapping (about 6 s), a bow. Smooth steps in time with a beat of 112 per minute. Pairs start at different phases.
- **Lute**, **Drum**, **Flute** (one group): hold and play in the same beat, tap a foot, sway, sometimes nod to each other. The instruments are parts already welded to them (lute in front of the belly, drum at the hip, flute at the mouth). Only the arms move.
- **Wooer** and **Maiden** (a young man and a young woman, one group): innocent and funny, suitable for children. He takes a breath, holds out a flower (a part named `Flower` in his right hand), says something clumsy. She laughs, takes it (his Flower turns transparent, hers appears: a part named `HairFlower` in her model), both sway a little. After a while he finds a new flower and it starts again. Sometimes she says no with a smile and he sighs, then tries another line. Never touching beyond hands, no kissing.
- **Storyteller** and **Listener** (children who sit on the ground): he talks with big arms, they lean in, gasp together, laugh.
- **Merchant**: calls out, holds things up, points at the goods.
- **Cook**: stirs a pot in front of her, tastes, waves people over.
- **Guard**: stands still, looks left and right, yawns, salutes a player who comes close.
- **Runner** (two children, one group): run around the circle, one chases the other, now and then they turn round and the other one chases. Laughing.
- **Stroller**: walks to and fro, stops now and then to look around or to greet someone.
- **Lamplighter**: walks from stop to stop, lifts the arm to the lamp for 2 s, walks on.

## Talking
- Speech bubbles: `TextChatService:DisplayBubble(model.Head, text)` from the client, in a pcall.
- Every group has its own lines (6 or more, at most 45 letters each, funny, warm, simple English, nothing that children should not read). Villagers of one group answer each other. Not more than about one line every 5 seconds in the whole village unless it is for the player, and only within 60 studs of the player.
- When the player comes within 9 studs of a villager who is not a Dancer, Runner or musician: it turns to the player (smoothly, also the head), waves or nods, and says a greeting with the player's DisplayName or a tip. Each villager at most once every 25 s. When the player goes away it turns back. Strollers stop walking for it. A villager of a pair that is busy (Wooer, Maiden) may ask the player for help ("Quick, say something nice about me!").
- Tips must be true. Use these and only these facts: feeding the fire makes its light bigger and walls move out with it; every 15 nights the Oathbroken raid; goblins love gold and steal from the stockpile; the smithy melts 2 ore and 1 coal into a bar; pump the bellows together to melt faster; strike the bar while it is hot, every fourth strike gives a free bar; copper lies in the middle woods, gold far out; the house can be entered, sleep in it and the night passes; a friend can lift you with a bandage; the ballista is stronger with two; the first one on a wagon picks how many ride, 1 to 5; the King hates light.

## Speed
About 22 villagers. One `PreSimulation` loop for all, no `while` loop per villager. Beyond 90 studs from the camera do nothing. No allocations per frame where easy to avoid. Never error when a joint is missing. No warnings in the output.
