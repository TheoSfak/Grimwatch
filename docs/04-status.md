# Status: v0.4.0 (2026-12-26)

Open `Grimwatch.rbxlx` in Roblox Studio and press Play.

## Checked in single-player playtests
Chop, carry, feed, cook, eat, craft, store, chests, palisade, torch, bandage, lantern, Beacon levels and vows,
Gloom, wolves, squire rescue, raid with horn, Hollow King (watch, hunt, stagger, walks around the light, enters when the fire is out),
bell, win, loss, automatic restart. Some checks used shortened days or values set by script.

## Checked with 2 to 3 simulated players on one PC
Joining by day and at night, team list, revive, bleeding out, return at dawn, bell and vow votes, King's choice of target,
leaving mid-game (votes, squire, dropped items), full wipe and restart, empty server and a new player after it.

Checked again in v0.3.1 with 3 simulated players, the new models and the new sounds (days and nights shortened):
King hunts only the player outside the light, stagger by a friend, revive, wolves and squire rescue as a team,
guide leaves and the squire follows the next player, bell and vow votes, raid with horn and 5 raiders, win and restart,
leaving with a full satchel, joining at night. The other players' sounds reach everyone in range. 60 fps, no script errors.
Not repeated: full wipe, empty server. Players were kept at full health for most of it, so this says nothing about difficulty.

Fixed in v0.3.1:
- Loot on the ground hid the Revive and Feed prompts. Order is now: fallen friend, then a station you can use, then loot
- Fallen and late players looked into the Beacon's logs. They now watch a living friend until dawn
- Ringing the bell on the last day showed 8 / 7 nights

## Balance (v0.4.0)
Measured with a bot that plays like an average, careful person (`tools/balance`), at real length and without protection.

| | Before | Now |
|---|---|---|
| Solo: Beacon level 3 | day 3 | day 5 |
| Solo: largest satchel | day 2 | day 5 |
| Raids | nights 3 and 6 | nights 2, 4, 6 and always the last night |
| Raiders, solo | 3, 4 | 2, 2, 3, 3 |
| Raiders, team of 3 | 5, 6 | 6, 8, 10, 12, from two gates |
| Night fire | same every night | 12% more each night, 35% more per extra player |

Full runs: solo lost on night 6 with the old numbers and won with the final ones (198 health lost in the last raid).
A team of 3 won a full run with nearly the final numbers (the last two raids were 9 and 10 raiders then).
Last two raids repeated with geared bots: solo held 11 of 11, team of 3 held 10 of 12.
Each full run is a single sample, and bots do not panic, scatter or get lost. Real players will tell more.
Not measured: teams of 2, 4 or more, the King as a threat (the bots stay in the light at night), palisades, torches and the bell.

To repeat: `node tools/balance/make-test-place.mjs <output.rbxlx>` writes a separate test place with the bot and a log in
`ServerStorage.BalanceLog`. Add `raids DaySeconds=8 NightSeconds=65 RestartDelay=3` to repeat only the last raids.

## Visuals (v0.2.0)
Generated 3D models for the keep, landmarks, trees, rocks, creatures, tools and most items.
Templates live in `ReplicatedStorage.Models` inside the place, `src/ServerScriptService/Game/Models.luau` copies them.
The meshes and textures are assets in the Roblox account that generated them. Publish from that account.
Checked again in single-player after the change: chop, mine, pick up, feed, chest, palisade, torch, sword, lantern,
forge, stockpile and cauldron prompts, bell, raid, King watching on night 1, loss. 60 fps on the development PC, about 1 million triangles.
Not checked again: weaker PCs and phones.

## Sound (v0.3.0)
`Audio.client.luau` plays everything, `ReplicatedStorage.Sounds` holds the clips, their loudness and their reach.
All clips are free Creator Store assets from Pro Sound Effects, APM and the official DistroKid account.
The King floats, so he has deep breathing and clinking armour instead of footsteps.
Checked by measuring the level at the player's listener: every effect, delay (0.02 to 0.1 s for nearly all), fire fading with distance
and going quiet when the Beacon is out, wolves, raiders, King hunting and staggering, horn. 60 fps, no script errors.

## Not checked
- Real players over the internet (lag), more than 3 players
- Phone and gamepad
- Sound by ear (levels are measured, nobody has judged how it sounds yet)
- Balance with real players (measured with bots only)

## Known gaps
- Nights without a raid are quiet: 90 seconds with little to do in the keep
- No music except the hunt theme, no footsteps of our own for players, no menu sounds
- The pelt, ore veins, torches, gate posts and bell frame are still simple parts
- Tree undersides show pale patches

## Changing scripts
After changing `WorldBuilder.luau`, run `require(game.ServerScriptService.Game.WorldBuilder).build()` in the Studio command bar and save.
`src/` is the source. Save and close the place in Studio, then run `node tools/sync.mjs`.
`tools/build.mjs` makes a new place WITHOUT the map and settings, so do not use it for normal edits.
