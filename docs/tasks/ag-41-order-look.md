# Task for Antigravity: what the six orders wear, their crests and their banners

Use no tools and run no commands. Everything you need is in this message. Reply with exactly TWO ```luau blocks in this order, each starting with a comment line with its name (OrderLook, OrderKits). No other text.

The game: Grimwatch, a medieval co-op survival game on Roblox for 1 to 5 players, phone first, low-poly, dark but never gory. New: the Orders. Six roles, each with ONE ability and ONE price. They are opened only by playing (never with Robux), there are no levels, and nobody is simply stronger. A player may also ride with no order.
Rules for the code: tabs, short comments, no type annotations, no deprecated APIs, no images, no meshes other than the ones named here, no third-party assets, no emojis on the screen.

`Config.Orders` (ReplicatedStorage.Config), an array in this order, each { Id, Name, Ability, Price, Open = { Kind, Count, Text }, Color }:
1 Woodsman "Woodsman" - "Trees fall in half the blows" / "Your blows hurt foes 30% less" - open: Nights 1 "Live through a night" - Color 122,160,84
2 Healer "Healer" - "Friends rise twice as fast. Bandages heal half as much again" / "Carries no guns" - Care 10 "Use bandages, or bring friends back" - 226,222,206
3 WolfFriend "Wolf-Friend" - "A wolf walks and fights at your side" / "Wears no armour better than leather" - Wolves 25 "Strike down wolves" - 150,150,164
4 Shieldbearer "Shieldbearer" - "Rides out with a shield. Who strikes it is stunned" / "Walks 10% slower" - Raids 3 "Live through raids" - 90,132,200
5 Lamplighter "Lamplighter" - "The Gloom cannot hurt you while your lantern burns" / "Blows hurt you 20% more" - Children 3 "Bring lost children home" - 245,190,90
6 Outrider "Outrider" - "Runs faster, and twice as long" / "3 slots less in the bag" - Shards 2 "Win shards of the crown" - 200,96,70

## 1. OrderLook.luau (ModuleScript in ReplicatedStorage, works on server and client)
- `OrderLook.wear(character, id)`: removes a Model "OrderWear" from the character if there is one; with a known id it makes a new one: the ONE piece that shows from far away, also on a small phone, who this is. The game shows armour too (plates over torso, arms, legs, head), a shield on the left arm, a lantern in the left hand, a weapon in the right, so the piece sits on the BACK and SHOULDERS of the UpperTorso (R15; at scale 1 the UpperTorso is about 2 x 1.6 x 1 studs, -Z is the front) and stands at least 0.35 clear of the back, because of the armour. Scale everything by UpperTorso.Size.X / 2. Every part: Massless, CanCollide/CanQuery/CanTouch false, Anchored false, CastShadow false, fixed with a Weld (Part0 = UpperTorso). 4 to 14 parts each, blocks, wedges, cylinders and balls only:
  - Woodsman: a bundle of three birch logs with rope across the back, and green cloth on one shoulder.
  - Healer: a cream hood-collar around the neck and a round herb pouch with a green leaf on the back (no red cross).
  - WolfFriend: a grey wolf pelt over both shoulders, ears and snout over the right shoulder, the tail down the back.
  - Shieldbearer: a blue half cape down the back with a pale tower sign, and one steel shoulder plate.
  - Lamplighter: a long pole across the back with a small burning lamp over the left shoulder (Neon ember and a PointLight, Range 9, Brightness 0.8, no shadows).
  - Outrider: a short rust-red torn cape blown to one side, a quiver with three pale feathers.
- `OrderLook.crest(parent, id, size)`: a square Frame of size x size pixels (transparent background, name "Crest") that draws the crest from 3 to 8 UI pieces (Frames with UICorner, UIStroke, Rotation, UIGradient; all sizes and positions in Scale), light on dark, in the colour of the order, so that the six can be told apart at 28 pixels: axe or tree; leaf; wolf head; shield; lantern; feather or wing. id "" gives a plain empty ring. Returns the Frame.

## 2. OrderKits.luau (ModuleScript, server)
`OrderKits.camp(parent, cframe)`: the place in the lobby (a camp at dusk with a great fire) where the orders hang: `cframe` is on the ground, its -Z looks to the fire. A low half round of old stone (radius 11, 0.3 high, walkable) and on it six tall wooden standards in an arc, all facing the fire: each a pole of about 9 with a crossbar and a hanging cloth of 2.6 x 4.6 in the colour of its order, and on the cloth the crest made of 3 to 7 thin parts (the same signs as above). In front of the middle a waist-high stump with an open book. A small lamp at both ends (PointLight Range 14, Brightness 0.9, warm, no shadows). At most 110 parts. All Anchored, CanTouch false, CanCollide only for the floor, poles and stump, CastShadow only for the cloths. Returns { Model, Prompt = invisible part 3 over the ground at the stump, Standards = { [id] = { Cloth = part, Pole = part } } }.
