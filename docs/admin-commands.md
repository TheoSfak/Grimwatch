# Grimwatch admin commands (v0.31.0)

## How to use them
- **Panel:** the "Admin" button at the top of the screen, or **F2**.
- **Chat:** `/a` or `/admin`, then the command. Example: `/a give me Log 5`

**Who is an admin:** the owner of the game, always, and any account the owner adds with `/a admin Username`. It is saved and holds in every server.

## How to read the tables
| Word | What to write |
|---|---|
| `player` | `me`, `all` or a name (the start of a name is enough). Left out: `me` |
| `others` | a name, or `all` (everyone but you) |
| `other` | one name, not yours |
| `[...]` | can be left out |
| Lobby | ✔ works in the lobby too. ✘ only in a run |
| Run | **off boards**: the run no longer counts for the boards of the lobby |

## People
| Command | What it does | Lobby | Run |
|---|---|---|---|
| `bring others` | Fetch them to you | ✔ | off boards |
| `goto other` | Go to them | ✔ | off boards |
| `freeze others` | Hold them. Again: let them go | ✔ | |
| `spectate other` | Watch through their camera, they are not told. `spectate off` ends it | ✔ | |
| `unstuck [player]` | Move to free ground close by | ✔ | |
| `silence others [minutes]` | No chat in this server. Left out: 10. `0` lifts it | ✔ | |
| `kick others` | Out of this server (only the owner can kick `all`) | ✔ | |
| `ban other [days] [reason]` | **Owner.** Out of the game. Left out: 1 day. `0`: for good | ✔ | |
| `unban Username` | **Owner.** Lift a ban | ✔ | |
| `give player item [amount]` | Items, gear and things to build ([names](#names-for-give)) | ✘ | off boards |
| `heal [player]` | Health, food and warmth | ✘ | off boards |
| `revive [player]` | Get a fallen player up | ✘ | off boards |
| `order player order` | An order for this run, also a closed one. `none` removes it | ✘ | off boards |

## Me
| Command | What it does | Lobby | Run |
|---|---|---|---|
| `fly` | On or off | ✔ | off boards |
| `speed [1-5]` | 1 is normal | ✔ | off boards |
| `hide` | Others cannot see you. Again: they can | ✔ | |
| `film` | Free camera and a clean screen. Your body stays and can be hurt | ✔ | |
| `god` | Nothing hurts you. On or off | ✘ | off boards |

## World (only in a run, all take the run off the boards)
| Command | What it does |
|---|---|
| `spawn creature [amount]` | In front of you, up to 10. Wolf, AlphaWolf, Boar, Spider, Rook, Gargoyle, Bear, Goblin, Orc, Oathbroken |
| `clear` | All creatures fall |
| `king` | Call the King (at night), or send him off |
| `raid` | Raiders attack now |
| `time day` / `time night` | Change the time now |
| `night number` | Set the number of nights |
| `fire level` | Grow the fire, 2 to 6. It never shrinks |
| `table level` | Craft Table level, 1 to 5 |
| `stock item [amount]` | Fill the stockpile. `all`, or Log, Coal, Iron, Copper, Gold, IronBar, CopperBar, GoldBar, Pelt, Silk, AshQuill, StoneShard, Powder, Sigil |
| `crypt open` / `enter` / `boss` / `reset` | The catacombs |
| `test scene` | A ready-made moment ([scenes](#test-scenes)) |
| `aim shard` | What this run looks for: Child, Raid, Forge, Bell, Blood, King |
| `rain` | Begin or stop |

## Talk
| Command | What it does | Lobby |
|---|---|---|
| `say text` | Message to this server, one every 60 s, up to 150 letters | ✔ |
| `global text` | Message to every server, one every 5 s, up to 150 letters | ✔ |

Both go through Roblox's text filter. If the filter would change anything, nothing is sent.

## Admins
| Command | What it does | Lobby |
|---|---|---|
| `admin Username` | **Owner.** Make an account an admin | ✔ |
| `unadmin Username` | **Owner.** Take it away | ✔ |
| `admins` | **Owner.** List of admins | ✔ |
| `history Username` | **Owner.** What an admin did lately | ✔ |
| `log` | What admins did in this server | ✔ |

## Rules
- The server checks every command. Who is not an admin gets no answer and sees no button.
- An admin cannot kick, ban, silence or freeze the owner or another admin.
- Wait a moment between two commands (0.2 s).

## Names for `give`
Capital letters do not matter. Without an amount you get 1. Gear is always given once.

**Items:** Log, Coal, Iron, Copper, Gold, IronBar, CopperBar, GoldBar, Pelt, Powder, Sigil, Bandage, Medkit, Berries, RawMeat, CookedMeat, Turnip, Bread, Stew, Silk, SilkDressing, AshQuill, StoneShard, Candle

**Gear:** Sword, Sword2, Sword3, Axe2, Axe3, Axe4, Hammer, Hammer2, Pickaxe, Shield, GiltShield, Satchel2, Satchel3, Cloak, Mantle, Lantern2, SunCrown, SilkString, Crossbow, Handgonne, Blunderbuss, Musket

**Armour:** Head1-Head3, Chest1-Chest3, Legs1-Legs3, Hands1-Hands3, Feet1-Feet3

**Relics:** Buckler, Charm, WardenLantern, Dawnglass

**Things to build and place:** TorchStake, BedStraw, BedWood, BedGood, BedRoyal, Snare, WebSnare, AlarmBell, Bolt, FireBolt, Shot, Home, FarmPlot, Palisade, StrongWall, Rampart, Gate, IronGate, Trap, Spikes, StrawMan, SmokePot, Larder, Sundial, Watcher, ArcherTower, Ballista, IronKnight, WarHorn, StormRod, Springboard, Rooster, EmberTrench, Brazier, Kiln, PowderKeg, SwiftStone, Waystone, Mine, FeastTable, Banner, MusicBox

**Orders:** Woodsman, Healer, WolfFriend, Shieldbearer, Lamplighter, Outrider

## Test scenes
| Scene | What you get |
|---|---|
| `raid` | The next raid, with iron gear |
| `crypt`, `boss` | Into the catacombs, or to the boss |
| `late` | A late night with the best gear |
| `blood`, `king`, `long` | The Blood Moon, King's Night, Long Night |
| `falsedawn` | A night with a false dawn |
| `stranger`, `traitor` | The stranger at the gate, honest or not |
| `echo` | The echo in the forest |
| `captain`, `forge`, `altar`, `hall` | The steps for the crown |

The special nights, the surprises and the crown scenes must be started by day.

## Examples
```
/a give all Bandage 3
/a heal
/a silence John 5
/a spawn Wolf 4
/a test raid
/a global Server restart in five minutes
```
