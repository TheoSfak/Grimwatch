# MVP status (2026-12-25)

Open `Grimwatch.rbxlx` in Roblox Studio and press Play.

## Checked in single-player playtests
Chop, carry, feed, cook, eat, craft, store, chests, palisade, torch, bandage, lantern, Beacon levels and vows,
Gloom, wolves, squire rescue, raid with horn, Hollow King (watch, hunt, stagger, walks around the light, enters when the fire is out),
bell, win, loss, automatic restart. Some checks used shortened days or values set by script.

## Checked with 2 to 3 simulated players on one PC
Joining by day and at night, team list, revive, bleeding out, return at dawn, bell and vow votes, King's choice of target,
leaving mid-game (votes, squire, dropped items), full wipe and restart, empty server and a new player after it.

## Not checked
- Real players over the internet (lag), more than 3 players, raids with a team
- Phone and gamepad
- Sound by ear
- Balance of a full run at real length (7 nights, about 28 minutes)

## Known gaps
- Stand-in sounds: fire crackle, wolf growl, war horn, King footsteps
- Everything is built from simple blocks, no custom models yet

## Changing scripts
`src/` is the source. Save and close the place in Studio, then run `node tools/sync.mjs`.
`tools/build.mjs` makes a new place WITHOUT the map and settings, so do not use it for normal edits.
