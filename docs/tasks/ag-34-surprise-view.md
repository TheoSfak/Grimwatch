# Task for Antigravity: what players see of the three surprises

Use no tools and run no commands. Everything you need is in this message. Reply with exactly ONE ```luau block: the complete `SurpriseView.client.luau`. No other text.

A medieval survival game on Roblox, phone first, low-poly, dark but never gory, up to 5 players. LocalScript in StarterPlayerScripts. Tabs, short comments, no type annotations, no deprecated APIs, no images or meshes. It starts with `if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end`. The server decides everything, this script only shows it. Models are streamed: they can arrive in one piece at any time, parts can be nil for a moment, attributes can already be set when the model arrives. Everything is cleaned up when a model goes. Nothing runs per frame while nothing is shown. Text on the screen is not your job, sounds and the colour of the sky are not either.

Roblox's own animations you may use (load on the Animator of the rig; create one if it is missing): idle 507766388, walk 507777826, run 507767714, sit 2506281703, wave 507770239, point 507770453, laugh 507770818, toolslash 522635514, toolnone 507768375 (arm held forward, looped). Load each track once per rig. All bodies are R15 with Motor6Ds. Poses that no animation gives you are set through `Motor6D.Transform` in `RunService.PreSimulation` (it runs after the animations, so your value replaces or multiplies theirs).

## 1. The stranger: `workspace.Guests`, child Model "Stranger" (folder exists, WaitForChild)
Attribute `Pose` (string):
- "Walk" / "Stand": a hunched old man. Walk animation when his root moves horizontally faster than 1 (speed scaled), else idle. On top of both: Waist bent forward about 22 degrees, Neck bent back up about 14 so that he looks ahead, RightShoulder held forward with the staff.
- "Sit": the sit animation, waist a little forward, both hands towards the fire, slow breathing.
- "Trade": stands behind his goods, idle, every 6 to 10 s a wave.
Attribute `Eyes`: nil, "kind" or "red". On "red" the parts named "Eye" flash red (255,50,30, Transparency 0) for 0.45 s and then hide again, once each time the attribute turns to "red"; and he jerks his head away from the light for half a second. On "kind" the parts stay hidden and he raises his LeftShoulder for 1 s to shade his eyes. The two must be about equally quick and small: players have to look closely.
A small bubble over his head (BillboardGui, AlwaysOnTop, 30 x 30 px, round dark background, a gold "?" in it, MaxDistance 260) while `Pose` is "Stand" and the attribute `Asks` is true.
Fx "strangerCough" (position): if a Stranger is within 6 studs of it, he bends forward and shakes twice (0.8 s). Fx "strangerClink": two tiny sparks (one Emit of 3 small particles, 0.3 s) under his cloak at `position`, easy to miss.
Fx "hoodOff" (position): cloak pieces fly off: 7 flat cloth pieces (brown, grey-green) whirl up and out and fade in 1.1 s, a dust burst, a red flash of light (PointLight, 0.4 s).

## 2. The echo: a pale copy of a player as they were when they last fell
It is an R15 body with armour and weapon. First `workspace.Guests` child Model "Echo" (kneeling), later perhaps `workspace.Enemies` child Model "Echo" (it fights).
For every "Echo", in either folder: all BaseParts except HumanoidRootPart become ghostly on this client: Color lerped 65% to (170,215,235), Material SmoothPlastic, `LocalTransparencyModifier` kept at 0.35, no shadows; decals on the head stay visible; one ParticleEmitter with thin slow pale smoke around the feet (Rate 6); one PointLight (170,215,255, Range 12, Brightness 1.2, no shadows).
In Guests, attribute `Pose`:
- "Kneel": on one knee, head down, the weapon hand resting on the ground. The root is anchored at standing height; lower the body through the Root Motor6D (LowerTorso) so that the knee touches the ground. Slow breathing. The head slowly turns towards the nearest player within 24 studs.
- Attribute `Calm` (0 to 1, rises while a lantern shines on it): the colour, light and smoke turn from pale blue to warm gold with it, and the head lifts.
- "Rest": it stands up in 0.8 s, bows deeply (0.8 s), then dissolves within 1.4 s from the feet up into golden sparks that rise. The server removes the model 3.4 s after "Rest" was set.
In Enemies: walk animation above speed 1, run above 13, idle else. Attribute `Attack` (number that goes up): a quick slash with toolslash, timed so that the blow lands `Windup` (attribute, seconds, default 0.45) after the change. Attribute `Hurt` (number that goes up): the body flickers more transparent for 0.15 s. Attribute `Dead` = true: it breaks up into pale blue smoke in 1 s (the server removes the model after 1.2 s).
Fx "echoWake" (position): a ring of pale light on the ground that opens to radius 12 in 0.6 s and a cold flash.
A pale beam of light stands over a kneeling Echo so that people find it: one thin Neon cylinder (130 high, 1.2 wide, 185,225,255, Transparency 0.72, no collisions, no shadow), warm gold as `Calm` rises, gone on "Rest".

## 3. The false dawn
`ReplicatedStorage.RunState` attribute `FalseDawn`: "" (nothing), "Glow" (8 s), "Dark" (28 s, until the real dawn). The sky colours are done elsewhere. You show, around the camera, in the east (+X direction, 420 studs away, low):
- "Glow": a big soft golden sun disc rises 40 studs within 6 s (one Neon ball of 60 studs with 2 larger transparent balls around it; keep it cheap), and 9 simple black birds (two small wedges each that flap) fly up from the trees about 60 to 90 studs from the camera and circle. After 5 s the birds stop flapping, all at once, hang in the air for 1 s and fall apart into ash.
- the change to "Dark": the sun shrinks to a red ember in 0.5 s, flares once, and goes out with a wisp of smoke; a slow ring of dark ash flakes falls around the camera for 6 s (one emitter, Rate about 14).
- If the attribute is already "Dark" when the script starts, show nothing.

`ReplicatedStorage.Remotes.Fx` is an UnreliableRemoteEvent: `OnClientEvent(name, position, extra)`, position is a Vector3.
Keep per-frame work small: a phone must hold 60 frames. Use one shared PreSimulation/PreRender connection for each kind of thing and only while there is something to do.
