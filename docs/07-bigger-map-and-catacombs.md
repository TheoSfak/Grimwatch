# Proposal: bigger map and catacombs (2026-12-27)

**Decided: A, 3x the land, and the Bellwarden. Built as v0.19.0 and v0.20.0**, see [04-status.md](04-status.md). His health went from 900 and 3,200 to 1,500 and 4,700 after the first test.

From a brainstorm with Antigravity, checked against the code and with measurements.

## Map size
| | Today | A: 3x the land | B: 5x the land | C: 3x the width, 9x the land |
|---|---|---|---|---|
| Radius | 390 | 680 | 850 | 1180 |
| Fire to wall, walking (14 a second) | 28 s | 49 s | 61 s | 84 s |
| There and back, of a 180 s day | 56 s | 97 s | 121 s | 169 s |
| Parts in the world, measured with copies of trees and rocks | 3,700 | 7,700 | not measured | 19,700 |

All ran at 60 frames on the PC. No phone was measured. Proposed: A, with streaming turned on (off today). Streaming needs a check of every client script that looks into the workspace.

Proposed open radius by fire level: 200, 300, 400, 500, 590, 680. Regions: Hearthwood (middle), Sunken Fen (copper, goblins, mud), Ashen Crags (iron, coal, orcs), Gilded Ruins (gold, sigils, knights).

| | Trees | Iron | Coal | Copper | Gold | Houses | Wolves | Goblin packs | Orcs |
|---|---|---|---|---|---|---|---|---|---|
| Today | 430 | 29 | 31 | 18 | 13 | 15 | 5 to 15 | 1 to 2 | 0 to 2 |
| Proposed | 1,100 | 85 | 90 | 50 | 30 | 24 | 8 to 36 | 1 to 5 | 0 to 5 |

Way back: three waystones, one in each outer region, lit with coal and iron, back to the fire once a night.

## Catacombs
- Same server, sealed place of its own, fade to black, as the house. A run is already a private server of the group. A second server would cost loading time, bags that must be carried over, and friends at the base cut off.
- Entrance under the graveyard, from fire level 3, two sigils the first time. Opens again after 10 nights. A part of the group may go. The gate says how many nights until the raid.
- Five rooms, 6 to 9 minutes: stairs, ossuary, flooded fork, choir bridge, boss. Three versions of each fight room.
- Small enemies: Ash Wraith (55 health, 12 damage, jumps behind whoever shoots it), Crypt Sentinel (95, 16, shield against shots from the front), Gloom Swarmer (28, 7, in threes, puts out lights).
- Bosses: Bellwarden (900 health alone, 3,200 for five), Pale Weaver (750, 2,700), Hollow Abbot (850, 3,000). Proposed: Bellwarden.
- Loot, certain: 2 to 4 gold ore, 4 to 8 powder, 1 to 2 sigils, 3 Sun-Tallow Candles (safe light for 45 s, also in the Gloom). By chance: Bell-Bronze Buckler 35%, Crypt Charm 25%, Warden's Lantern 15%.
- After the boss the roof comes down: 45 seconds to run out.
- All inside fall while friends are at the base: they lie at the entrance and can be revived. The run ends only when all have fallen.

## Changed from Antigravity's answer
- Boss gold was 8 to 14 ore, that is 4 to 7 bars. Sunguard needs 4 in all, so one visit would have paid for it.
- Opening again after 10 minutes would fill the gold board. By nights instead.
- One answer put the entrance at the wall (fire level 6), the other at the graveyard (level 3). Level 3, so that most groups see it.
- "The fire may starve" is wrong: it never goes out here.

## Order
Map first (0.19.0), catacombs after (0.20.0). Balance and simulator again after each.
