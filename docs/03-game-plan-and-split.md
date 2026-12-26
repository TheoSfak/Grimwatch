# Grimwatch: game plan and job split

> The MVP plan. Since v0.5.0 the fire, raids and crafting, and since v0.6.0 the children (there is no squire any more), follow `docs/04-status.md`. Since v0.7.0 the fire never goes out, so BeaconFuel is gone.

## Pitch
You and up to four friends hold a ruined keep. One Beacon keeps the dark out. Gather by day, defend by night, and never let the fire die: the Hollow King is waiting just outside the light.

## Loop
1. **Day (150s):** chop trees, collect iron and coal, hunt wolves, look for the lost squire.
2. **Dusk:** return, feed the Beacon, craft. Feeling brave? Ring the Keep Bell.
3. **Night (90s):** the Hollow King hunts outside the light. Every third night, raiders attack.
4. Feeding the Beacon levels it up, which pushes back the Gloom and opens more map.

**Win:** survive night 7 (MVP). **Lose:** nobody is left standing.

## What makes it ours
| Feature | How it works | From |
|---|---|---|
| Keep Bell | Vote to start night early. The King is faster, but surviving counts as 2 nights | Antigravity |
| Beacon Vows | At levels 2 and 3 the team picks 1 of 2 bonuses | Antigravity |
| Torch Stakes | Plantable safe light for expeditions | Antigravity |
| Useful squire | Once rescued, he sounds a horn before raids and tends the fire | Antigravity |
| The Gloom | Deadly fog around the map that the Beacon pushes back | Claude |
| Shared stockpile | Deposit at the Forge, the whole team crafts from it | Claude |

## Satchel
5 slots at the start, then 15, then 30.

## Job split
Rule: each script has one owner. Files in `src/` are the source of truth.

| Owner | Work |
|---|---|
| Claude | Plan, contract, all server systems, world, enemies, client effects and input, integration, playtests |
| Antigravity | `Hud.client.luau` (whole mobile-first HUD, Forge panel, vow choice, end screen), code review of the server scripts |

Antigravity works from text and returns code as text. Claude checks it and puts it in the game.

## After the MVP
1. More squires, caves, a second biome, more raid types
2. Classes and a lobby, saved progress
3. Original music and sound, animations, art pass
4. 100-night balance, then real playtests
5. Monetisation, only after the game is fun

## Contract between scripts

### ReplicatedStorage.RunState (Folder, attributes)
| Attribute | Type | Meaning |
|---|---|---|
| Phase | string | "Waiting", "Day", "Night", "Ended" |
| Night | number | nights survived so far |
| TargetNight | number | nights needed to win (gone since v0.14.0: endless) |
| PhaseEndsAt | number | compare with workspace:GetServerTimeNow() |
| BeaconLevel | number | 1 to 3 |
| BeaconFed / BeaconNextFed | number | progress to next level. BeaconNextFed is 0 at max level |
| SafeRadius / WorldRadius | number | studs from the Beacon at (0, y, 0) |
| BellOpen | boolean | the bell can be rung now |
| BellVotes / BellNeeded | number | bell vote |
| RaidWarning | boolean | raid arrives in seconds |
| Squire | string | "Lost", "Following", "Safe" |
| VowOffer | number | 0 = none, else index into Config.Vows |
| VowEndsAt | number | server time |
| Stock_Log, Stock_Coal, Stock_Iron, Stock_Pelt | number | shared stockpile |

### Player (attributes)
| Attribute | Type | Meaning |
|---|---|---|
| Health, Hunger, Lantern | number | 0 to 100 |
| LanternOn | boolean | |
| Status | string | "Alive", "Downed", "Dead" |
| DownedEndsAt | number | server time |
| Equipped | string | "Axe" or "Sword" |
| HasSword | boolean | |
| SatchelCap / SatchelUsed | number | |
| Inv_<ItemId> | number | for every id in Config.ItemOrder |
| Kit_Bandage, Kit_(piece) | number | crafted items, use no satchel space |
| Hunted | boolean | the King is chasing this player |

### ReplicatedStorage.Remotes
- `Action` (RemoteEvent, client to server): `FireServer(name, arg?)` with
  "Swing", "Equip" ("Axe"/"Sword"), "Lantern", "Eat", "Bandage", "Craft" (recipe id), "Place" ({ Id, Position, Turn }), "TakeDown" (model), "Vow" (1 or 2)
- `Notify` (RemoteEvent, server to client): `(text: string, kind: "info" | "good" | "danger")`
- `RunEnded` (RemoteEvent, server to client): `(won: boolean, nights: number, restartAt: number)`

### World interaction
Built-in ProximityPrompts handle picking up, feeding, cooking, depositing, reviving, the bell and the squire. The Forge's prompt is named `ForgePrompt`; the HUD opens its panel when `ProximityPromptService.PromptTriggered` fires for it.
