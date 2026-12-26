# Status: v0.9.2 (2026-12-26)

v0.9.2: hits throw off pale dust instead of red bits. Not published yet, the public game is v0.9.1.

Open `Grimwatch.rbxlx` in Roblox Studio and press Play.

## Checked in single-player playtests
Chop, carry, feed, cook, eat, craft, store, chests, palisade, torch, bandage, lantern, Beacon levels and vows,
Gloom, wolves, squire rescue, raid with horn, Hollow King (watch, hunt, stagger, walks around the light),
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

## Phone and tablet (v0.9.1)
Checked in Studio's device simulator with simulated taps: small phones (Galaxy A16, iPhone 7) and an iPad. **Not on a real phone.**
- Buttons and text are larger with touch, and Swing keeps swinging while a finger stays on it.
- Building has one Build button. While building, Turn, Place, Next and Stop take the place of the bottom bar.
- The craft table and the large map fit the screen, and the map has a close button for a finger.
- On a tablet the jump button no longer covers Swing and Bandage.
- Fixed on every device: the large map did not show the open land.
- A server holds 5 players in the file (was 12), the number the game is balanced for. The Roblox page has its own setting, see `docs/05-publish.md`.

Public on Roblox since 2026-12-26 for players of 16 and over. How to publish and update: `docs/05-publish.md`.

## Balance of a full run (v0.9.0)
Played by a bot in the real game (`tools/balance/Bot.client.luau`), and by a simulator that uses the bot's speeds.

**What was wrong** (from the simulator). Alone, a run was over after about 68 minutes, before fire level 6, table level 5 and the last two children.
60% of the night was waiting, now 20%. 44% of lone runs passed without a lost fight, now 69%. Tobin's 3 alpha wolves cost a lone player about 190 health. The Mine Shaft never paid itself back.

| | Before | Now |
|---|---|---|
| Day / night | 150 s / 90 s | 180 s / 75 s |
| Light, levels 2 to 6 | 46, 62, 80, 100, 122 | 50, 72, 90, 108, 126, so from level 3 there are trees inside it |
| Total fuel, levels 2 to 6 | 80, 330, 1000, 2400, 5000 | 80, 300, 750, 1500, 2700 |
| Fuel needed per extra player | 35% more | 60% more |
| Logs per tree, iron per rock | 2, 2 | 3, 3 |
| Table level 5 | 50 logs, 40 iron, 5 sigils | 40 logs, 30 iron, 5 sigils |
| Keepers of Tobin and Corin, alone | 3 alpha wolves, 4 bears | 2 alpha wolves, 3 bears |
| Raiders per player, first raid | 3 | 3.5 |
| Every later raid | 30% more, and more again for teams | 25% more |
| Mine Shaft | 35 iron, gives 2 iron and 2 coal | 20 iron, gives 6 iron and 4 coal |
| Iron Jaws / Spikes | 60 damage / 30 wounds | 120 damage / 20 wounds |
| Great Lantern | 10 iron, 8 coal | 8 iron, 3 coal |
| Deep Roots / Long Light | 25% more fuel / lanterns last 2 times as long | 40% more / 4 times |

Fixed: when many nights passed at once, a raid could come for a night after 100.

**A whole run in the real game, one player:** won after 63 minutes and 16 days, without a fall. All 6 fire levels, table level 5, all 4 children.

| Reached | Bot, minute (night) | Simulator |
|---|---|---|
| Fire 4 | 24 (23) | 24 (24) |
| Tobin home | 26 (29) | 28 (30) |
| Royal Bed | 36 (43) | 40 (51) |
| Table 5 | 48 (68) | 51 (68) |
| Fire 6 | 54 (76) | 56 (86) |
| Corin home | 56 (84) | 60 (95) |
| Night 100 | 63 | 64 |

That run still had raids of 3 per player with 15% more health each time, the old Mine Shaft, lantern, trap, spikes and vows. The raids cost 36 to 94 health each and
did not get harder, so they were raised afterwards.

**Three simulated players, final numbers:** table level 3 after 9.5 minutes. Then set by script to night 85 with late gear: 23 raiders,
beaten in 30 seconds, nobody fell, one player used 3 bandages, server at 60 fps.

**Simulator, 300 runs each, final numbers.** It uses no walls, spikes, traps or stew, so a player who builds does better.
| Players | Minutes | Runs without a lost fight | Raiders in the last raid |
|---|---|---|---|
| 1 | 64 | 69% | 7 |
| 2 | 60 | 99% | 15 |
| 3 | 56 | 100% | 23 |
| 5 | 56 | 100% | 39 |

A lost fight means that everyone is down. In teams single players do fall, mostly in the last raid.

Not measured: a whole team run in the real game, a real raid of 39, a whole run with the final raid numbers, the cost of walls and defences.
Bots do not panic, get lost or read menus slowly. Real players will be slower and lose more.

**To repeat.** `node tools/balance/simulate.mjs players=3 RaidPerPlayer=4` tries a number in a second (`show=1` prints one run day by day).
`node tools/balance/make-test-place.mjs <output.rbxlx>` writes a test place where the bot plays, with the log in `ServerStorage.BalanceLog`.
Add `fights DaySeconds=100000` to repeat single fights instead (`ServerStorage.Trial`). In test places a fall does not end the run.

## Build your own base (v0.8.0)
Everything big is now placed by the player, wherever they want: 19 kinds of pieces, 11 of them new, plus the Builder's Hammer.
Craft a piece at the table, then press G (R1), aim, R (L2) to turn, click (R2) to place. The preview is green or red and says why not.
Walls join end to end. Limits count for the whole team, with the pieces still in someone's hands.

| Table level | New | What it does | Like in 99 Nights |
|---|---|---|---|
| 1 | Snare | 1 raw meat every dawn | Bunny Trap |
| 2 | Builder's Hammer | pick up any piece and move it (H, R3) | Hammer |
| 2 | Gate | a wall that opens and closes | Log Gate |
| 2 | Spikes | wounds enemies, breaks after 20 wounds | Defence blueprints |
| 2 | Larder | one food store for the team | Shelf, Freezer |
| 2 | Sun Dial | shows the nights to the next raid | Sun Dial |
| 3 | Stone Wall | 360 health, a palisade has 120 | Log Wall |
| 3 | Fire Basket | safe light, 18 studs, never burns out | Torch |
| 3 | Charcoal Kiln | 2 logs become 1 coal | Biofuel Processor |
| 3 | Swift Stone | run 50% faster for 6 seconds | Boost Pad |
| 4 | Waystone | travel between 2 to 4 of them | Teleporter |
| 4 | Mine Shaft | 6 iron and 4 coal every dawn | Oil Drill |

Beds, farm plots, palisades, torches and Iron Jaws are placed the same way. The Map and the Cook Pot still have a fixed place.

**Where it is.** `Building.luau` (shared): looks, sizes and where a piece may stand, used by the preview and by the server.
`Structures.luau` (server): what every piece does. `Builder.client.luau` by Antigravity: preview, build bar, picking up.
Costs and limits are in `Config.Recipes`.

Fixed on the way: raiders climbed over walls. Now they look for a gap, and break a wall when there is none.

Checked alone: crafting and placing all 19 pieces, mouse and keys, the reasons for refusal, joined walls, the gate,
larder, kiln, travelling, running, dawn harvest, spikes and a trap in a raid, a raid against closed gates, raiders breaking in
to a walled-in player, and that the server refuses wrong orders.
Checked with 2 simulated players: shared limits, seeing and moving a friend's pieces.
Not checked: gamepad.

## A fire that never goes out, and better fighting (v0.7.0)
**Fire.** It needs no feeding to stay alive. Feeding only fills the bar to the next level, and that never goes down.
Total fuel for levels 2 to 6: 80, 300, 750, 1500, 2700 (a log is 12, a coal 30). Every extra player makes fuel count for less.
Raiders can no longer smother it, so they come into the light for the people. Tobin adds 5 logs every dawn.
The Deep Roots vow makes fuel count 40% more.

**Fighting.** Creatures stop at fighting distance (`Stand` in `Config.Enemies`) instead of walking into you, and step back if you come closer.
You see every blow coming (`Windup`), and it misses if you get away in time. Wolves jump back after a bite.
Your own blow lands 0.17 s after the click, when the weapon comes down, and you turn to the enemy in front of you.

**Animations**, made in code, so nothing has to be uploaded.
- `Moves.client.luau`: how players carry, run with and swing weapons, flinch when hit, and how the lantern hangs
- `Creatures.client.luau` by Antigravity: gallop, bite, bear slam, sword chop, flinch and falling over

Checked alone: a night without feeding, all 6 levels by real feeding, wolf, bear and raider attacks, raider death, a raid on night 15 (5 raiders),
chopping a tree by mouse, sword and lantern while running. Closest a lone wolf came: 5.1 studs between centres.
Checked with 2 simulated players: a friend's swings and flinches are visible. No script errors.
Also checked with values set by script: the King stops at 6 studs, Tobin's 5 logs arrive at dawn.
Not checked: Deep Roots, a close look at the King's swing, touch, gamepad, and how hard fights are now.

## Four lost children (v0.6.0)
They replace the squire. Each is locked in a cave that is somewhere else in every run.
1. The Beacon reaches the child's level. The panel at the top right shows direction and distance.
2. Keepers with a collar in the child's colour guard the cave. The last one drops the key, which the whole team has.
3. Unlock the cage and carry the child on your back, a little slower than normal. You can still fight.
   If you fall, the child waits there and anyone can take over.
4. Inside the light the child is home, walks around the keep and helps.

| Child | Beacon level | Keepers (alone) | At home |
|---|---|---|---|
| Wren | 2 | 3 wolves | sounds the horn before a raid |
| Tobin | 4 | 2 alpha wolves | feeds the fire 5 logs every dawn |
| Elsie | 5 | 2 bears | 2 turnips every dawn |
| Corin | 6 | 3 bears | 2 iron and 2 coal every dawn |

Every extra player adds 1 keeper to each cave. Numbers are in `Config.Children`.
Panel (`LostChildren.client.luau`) and map markers by Antigravity.

Checked alone: locked cage, fight with wolves and bears, key, unlock, carry, death while carrying, home, new run with new caves.
Checked with 3 simulated players: three rescues at once, a carrier knocked down and a friend taking over, all four home, gifts at dawn, large map.
Fire levels were set by script, players were kept at full health, and in the team test the keepers were removed by script.
How hard the keepers are is measured in v0.9.0. Touch and gamepad are not checked.

## Closer to 99 Nights (v0.5.0)
**Fire.** 6 levels. Feeding it raises the level, and every level makes the light reach further at night: 32, 50, 72, 90, 108, 126 studs.
The edge of the light is drawn on the ground, and beyond it the night is nearly black. The HUD shows "Light 32 → 50" and the fuel still needed.
Since v0.7.0 it never goes out (see above).
The same fire roasts raw meat.

**Long run.** 100 nights. Raids on nights 15, 30, 45... Every bed and every rescued child makes one more night pass at each dawn, up to 9 per dawn.

**Craft Table.** 5 levels, paid from the stockpile. Menu by Antigravity (`CraftTable.client.luau`).
| Level | Upgrade cost | Unlocks |
|---|---|---|
| 1 | - | Map, Torch Stake, Bandage, Straw Bed |
| 2 | 6 logs, 2 iron | Iron Sword, Large Satchel, Farm Plot, Palisade, Iron Jaws (trap), Wooden Bed |
| 3 | 15 logs, 8 iron | Cook Pot (stew from meat and turnips), Steel Axe, Grand Satchel, Leather Armour, Good Bed |
| 4 | 30 logs, 18 iron, 2 sigils | Knight's Blade, Great Lantern, Royal Bed |
| 5 | 40 logs, 30 iron, 5 sigils | Plate Armour, Life Candle (brings the fallen back) |

Oath Sigils drop from raiders and from the guards who now hold the Fallen Fort and the Raider Camp. Both open at Beacon level 4.
**Map** by Antigravity (`Map.client.luau`): small map and a large one on M, once built.

Checked alone: every recipe and level lock, feeding, roasting, stew, turnips at dawn, beds, trap, guards, raid when night 15 is passed, loss and clean restart.
Checked with 3 simulated players: shared table, beds and map, own gear per player, Life Candle, raid size. No script errors.
Days and nights were shortened and materials were given by script (the pace is measured in v0.9.0).
Not checked: touch and gamepad.
Guides describe raids in 99 Nights about every 4 nights. Ours come every 15 by choice: `Config.RaidEvery`.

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
- The first nights are quiet: until fire level 3 there are no trees inside the light
- No music except the hunt theme, no footsteps of our own for players, no menu sounds
- The pelt, ore veins, torches, gate posts and bell frame are still simple parts
- Tree undersides show pale patches

## Changing scripts
After changing `WorldBuilder.luau`, run `require(game.ServerScriptService.Game.WorldBuilder).build()` in the Studio command bar and save.
`src/` is the source. Save and close the place in Studio, then run `node tools/sync.mjs`.
`tools/build.mjs` makes a new place WITHOUT the map and settings, so do not use it for normal edits.
