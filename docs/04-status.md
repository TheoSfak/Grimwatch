# Status: v0.2.0 (2026-12-25)

Open `Grimwatch.rbxlx` in Roblox Studio and press Play.

## Checked in single-player playtests
Chop, carry, feed, cook, eat, craft, store, chests, palisade, torch, bandage, lantern, Beacon levels and vows,
Gloom, wolves, squire rescue, raid with horn, Hollow King (watch, hunt, stagger, walks around the light, enters when the fire is out),
bell, win, loss, automatic restart. Some checks used shortened days or values set by script.

## Checked with 2 to 3 simulated players on one PC
Joining by day and at night, team list, revive, bleeding out, return at dawn, bell and vow votes, King's choice of target,
leaving mid-game (votes, squire, dropped items), full wipe and restart, empty server and a new player after it.

## Visuals (v0.2.0)
Generated 3D models for the keep, landmarks, trees, rocks, creatures, tools and most items.
Templates live in `ReplicatedStorage.Models` inside the place, `src/ServerScriptService/Game/Models.luau` copies them.
The meshes and textures are assets in the Roblox account that generated them. Publish from that account.
Checked again in single-player after the change: chop, mine, pick up, feed, chest, palisade, torch, sword, lantern,
forge, stockpile and cauldron prompts, bell, raid, King watching on night 1, loss. 60 fps on the development PC, about 1 million triangles.
Not checked again: squire rescue, King hunting and staggering, multiplayer, weaker PCs and phones.

## Not checked
- Real players over the internet (lag), more than 3 players, raids with a team
- Phone and gamepad
- Sound by ear
- Balance of a full run at real length (7 nights, about 28 minutes)

## Known gaps
- Stand-in sounds: fire crackle, wolf growl, war horn, King footsteps
- The pelt, ore veins, torches, gate posts and bell frame are still simple parts
- Tree undersides show pale patches

## Changing scripts
After changing `WorldBuilder.luau`, run `require(game.ServerScriptService.Game.WorldBuilder).build()` in the Studio command bar and save.
`src/` is the source. Save and close the place in Studio, then run `node tools/sync.mjs`.
`tools/build.mjs` makes a new place WITHOUT the map and settings, so do not use it for normal edits.
