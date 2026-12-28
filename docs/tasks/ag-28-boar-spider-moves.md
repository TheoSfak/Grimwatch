# Task for Antigravity: how the boar and the spider move (additions to `Creatures.client.luau`)

Use no tools and run no commands. Everything you need is in this message. Reply with ONE ```luau block that holds exactly the four functions below and the constants they need, nothing else.

A medieval survival game on Roblox. A LocalScript animates creatures by writing `joint.C0` of Welds every frame. Bodies: -Z is forward, +Y up, the origin is the HumanoidRootPart (centre of the body). Existing helpers you may use (do not define them): `lerp(a,b,t)`, `smooth(t)`, `easeIn(t)`, `easeOut(t)`, `easeInOut(t)`, all on 0..1 numbers. A joint gets `C0 = body * info.Base * localRot`, where body = `allOff` for legs and `allOff * upperOff` for everything else, `info.Base` is the joint in the body (hip), localRot is a CFrame around the hip.
`rig` is a table that lives as long as the creature: `rig.Time` (grows with the walking speed, about 13 per second at full run), `rig.Breath` (grows 2.2 per second), `rig.Attack` = nil or `{ Elapsed, Windup, Recover, Side }` (Elapsed runs 0 -> Windup -> Windup + Recover; the blow lands at Windup), `rig.Kind`. You may keep your own fields in it. `info` for a leg: `info.Front` (true for front legs), `info.Side` (-1 left, 1 right), `info.Swing` (phase sign -1 or 1), `info.Base`.
Rotating a hanging leg by `CFrame.Angles(+a, 0, 0)` moves its foot forward.

## Boar (4 legs that hang down, big head low in front, body about 3 wide, 3 high, 5.5 long)
```luau
local function boarPose(rig, model, dt, move, feetY) --> allOff, upperOff, frontLeg, backLeg, blend, scrapeSide, scrapeLeg
```
`move` 0..1 is how fast it walks. `feetY` is the height of the ground (negative). frontLeg/backLeg: angles in radians that replace the walk swing with weight `blend` 0..1. scrapeSide: 0, or -1/1 for the one front leg that gets the angle scrapeLeg instead.
- Attribute `Scrape` of the model (a counter) goes up when it gets ready to charge; that lasts `model:GetAttribute("ScrapeFor") or 0.9` seconds: it lowers its head (nose down about 16 degrees round the hind feet), leans back a little, shakes its head, and one front hoof scrapes backwards three times.
- Attribute `Charging` true: head low, body stretched, fast bounding gallop (front and back legs together, opposite to each other), body rocks up and down.
- Attribute `Dizzy` true: stands with spread legs, sways in a slow circle (roll and yaw), nose low, twitches.
- `rig.Attack`: a tusk toss: head down and back in the wind-up, then a sharp upward toss with a short step forward (at most 1.4 studs), then back.
- All changes blend in and out softly (keep blend values in rig, use dt). When nothing happens return identity offsets, a tiny head bob with the walk, and blend 0.

## Spider (8 legs in 4 pairs, the hips at the sides of a small front body, a fat abdomen behind)
```luau
local function spiderPose(rig, model, root, dt, move, feetY) --> allOff, upperOff
local function spiderLeg(rig, info, index, move) --> localRot
```
`index` 1..4 is the pair, 1 = front. Legs are modelled standing spread out to their side: rotation around Y (yaw) moves a foot forward or back, rotation around Z lifts it: for a left leg (Side -1) `CFrame.Angles(0, 0, -a)` lifts the foot, for a right leg `CFrame.Angles(0, 0, a)`. Work out the yaw sign for both sides yourself so that feet go forward (-Z) while lifted and backward while on the ground.
- Walk: alternating tetrapod gait (L1 R2 L3 R4 against R1 L2 R3 L4), quick and light, feet lifted in the forward half. Standing: tiny nervous taps of single legs, the body breathes.
- Attribute `Spit` (a counter) goes up when it is about to spit web, 0.55 s: it rears up (front of the body up 28 degrees around the back legs), the two front pairs lifted high and spread, then jerks forward at 0.55 s and settles in 0.35 s.
- `rig.Attack`: crouch and draw back 0.6 studs in the wind-up with the front pair raised, then a fast leap forward (1.6 studs) with the front legs stabbing down, then back.
- Attribute `Caught` true: legs drawn in a little and trembling.

Store the start of a counter in rig when its value changes (the first value seen does not count as a change). No instances, no per-frame tables, no comments longer than one line, tabs, no type annotations, numbers easy to tune at the top.
