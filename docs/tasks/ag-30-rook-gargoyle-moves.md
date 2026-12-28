# Task for Antigravity: how the Cinder Rook and the Ruin Gargoyle move (additions to `Creatures.client.luau`)

Use no tools and run no commands. Everything you need is in this message. Reply with ONE ```luau block that holds exactly the four functions below and the constants they need, nothing else.

A medieval survival game on Roblox. A LocalScript animates creatures by writing `joint.C0` of Welds every frame. Bodies: -Z is forward, +Y up, the origin is the HumanoidRootPart (centre of the body). Existing helpers you may use (do not define them): `lerp(a,b,t)`, `smooth(t)`, `easeIn(t)`, `easeOut(t)`, `easeInOut(t)`, all on 0..1 numbers, and `stepCounter(rig, model, attr, valKey, ageKey, dt)`: watches a counter attribute of the model, returns nil until it goes up for the first time, then the seconds since it last went up (0 in the first frame). A joint gets `C0 = body * info.Base * localRot`, where body = `allOff * upperOff` for the body and the wings, and `allOff` for legs; `info.Base` is the joint in the body, localRot is a CFrame around it.
`rig` is a table that lives as long as the creature: `rig.Time` (grows with the walking speed, about 10 per second at full run), `rig.Breath` (grows 2.2 per second), `rig.Attack` = nil or `{ Elapsed, Windup, Recover, Side }` (Elapsed runs 0 -> Windup -> Windup + Recover; the blow lands at Windup). You may keep your own fields in it. `info.Side` is -1 for the left wing, 1 for the right one. `move` 0..1 is how fast it goes.
Wings: `CFrame.Angles(0, 0, info.Side * a)` lifts the tip of either wing by `a` radians. `CFrame.Angles(0, info.Side * b, 0)` sweeps the tip of either wing forward (-Z) by `b`. The wings are modelled spread to the side, hanging a little.

## Cinder Rook: a fat crow of ash with glowing embers in its chest, 5 wide, 4 high. It flies 10 studs up
```luau
local function rookPose(rig, model, dt, move) --> allOff, upperOff
local function rookWing(rig, info) --> localRot
```
- Flying: strong slow wing beats (about 2.2 per second, faster when it moves), the body rises when the wings go down, leans forward up to 14 degrees with `move`, slow lazy sway.
- Attribute `Ember` (a counter) goes up when it is about to drop a burning coal; 0.7 s: it rears up in the air (nose up 30 degrees), wings high and still, trembles, then at 0.7 s jerks forward and down with one hard wing beat, settles in 0.35 s.
- Attribute `Diving` true: nose down 38 degrees, wings swept back and half folded, a little shake.
- Attribute `Grounded` true: it sits on the ground out of breath: wings half open and drooping to the ground, body heaving fast, head low, now and then a weak flap.
- `rig.Attack` (only near the ground): draws back in the wind-up, then a peck: a fast nod of the whole body forward (1.4 studs, nose down 30 degrees), wings flared, and back.

## Ruin Gargoyle: a stone beast on four short legs with golden bat wings, 4.8 wide, 4.8 high, heavy
```luau
local function gargoylePose(rig, model, dt, move, feetY) --> allOff, upperOff
local function gargoyleWing(rig, info) --> localRot
```
`feetY` is the height of the ground (negative). Its legs are part of the body and do not bend, so it walks like a heavy stone statue: short hops from the front feet to the back feet (pitch about 7 degrees round the feet, small lift, a hard landing), with a slight roll.
- Attribute `Guarding` true: both wings swept forward and held in front of the chest like a shield, edges nearly together, body low and leaning forward a little. This is its normal state when it hunts.
- Attribute `Slam` (a counter) goes up when it is about to strike the ground; `model:GetAttribute("SlamFor") or 1` seconds: it rears up slowly on its back feet (pitch up to 38 degrees round the back edge of the feet, z = +1.4), wings opening wide and high, holds and trembles for the last 0.2 s, then crashes down in 0.12 s (a little nose down, 0.3 studs low), and settles in 0.3 s.
- Attribute `Open` true (right after the slam): worn out, body low and tilted, wings lying open and hanging low at the sides, heavy slow breathing.
- `rig.Attack`: a butt with the horns: back and down in the wind-up, then a sharp forward thrust (1.5 studs) with the head up, and back.

All states blend in and out softly in 0.12 to 0.3 s (keep blend values in rig, use dt), and several may follow each other quickly. When nothing happens: identity offsets with slow breathing. No instances, no per-frame tables, no comments longer than one line, tabs, no type annotations, numbers easy to tune at the top, constant names start with ROOK_ or GARG_.
