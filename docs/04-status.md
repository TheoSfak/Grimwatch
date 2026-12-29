# Status: v0.32.0 (2026-12-29)

v0.32.0 (the way home, help button, English first) is **public on Roblox since 2026-12-29**. v0.31.0 (no deadly fog, a fire that grows) went public the same day. v0.30.0 (the Orders) went public on 2026-12-28, together with v0.29.0 (the Broken Crown). v0.28.0 (three surprises) went public the same day. v0.27.2 (a message for the slower of two at the anvil) went public the same day. v0.27.1 (bars go into the bag) went public the same day. v0.27.0 (cinder rook, ruin gargoyle) and v0.26.0 (a harder game, boars, spiders, silk) went public the same day. v0.25.0 (special nights) was the public version before. v0.24.1 was the version before: the four deeds give badges on Roblox. v0.24.0 is **public since 2026-12-27** (clear at a glance, deeds, Greek). v0.23.0 brought the first night and the action button on phones the same day. v0.22.0 brought free private servers. v0.21.2 brought a global message every 5 s. v0.21.1 had two fixes, see below. v0.21.0 brought more admin commands and a revive button for admins. v0.20.0 went public the same day with v0.18.0, v0.18.1 and v0.19.0. The server size is 50.

Open `Grimwatch.rbxlx` in Roblox Studio and press Play. You arrive in the lobby. To test a run instead, give Workspace the attribute
`StudioMode` = `"Match"` (string), and remove it before saving.

## The Orders (v0.30.0)

Six roles. Each has one gift and one price, there are no levels, and they are opened only by playing, never with Robux. Whoever wants none rides without one. Numbers: `Config.Orders`, `Config.Order`.

| Order | Gift | Price | Opens with |
|---|---|---|---|
| Woodsman | trees fall in half the blows | blows hurt foes 30% less | 1 night lived through |
| Healer | brings friends back in half the time, bandages heal half as much again | no gunpowder weapons (a crossbow is fine) | 10 bandages used or friends brought back |
| Wolf-Friend | an own wolf that walks and fights along | no armour better than leather | 25 wolves struck down |
| Shieldbearer | starts with a shield, who strikes it is stunned | walks 10% slower | 3 raids lived through |
| Lamplighter | the Gloom does no harm while the lantern burns | blows hurt 20% more | 3 lost children brought home |
| Outrider | runs 15% faster and twice as long | 3 slots less in the bag | 2 shards of the crown |

- **In the camp:** six banners and a book between the inn and the throne, and a round button under the "?". Both open the same window. A gold dot shows that something is open and nothing is chosen.
- **In the ride:** everybody sees the order on the shoulders of a player. A short message tells when a new one opens. The end card shows the order you are nearest to.
- **The wolf** wakes nobody up: it goes only for what hunts already, or what its friend has struck. No enemy looks at it. It walks through players, stays near the fallen, and comes along into the catacombs.
- What somebody did before (first night, a raid, a child, shards) counts. Runs that an admin changed count nothing. Admins: `/a order <player> <order>` or `none`, for that run only.

Code: `Orders.luau` (the wolf, what an order brings), `Profile.luau` (counting, choice), `Config.orderBars` (what an order may not carry). Antigravity made `OrderLook.luau`, `OrderKits.luau` and `OrderView.client.luau`, and reviewed the server code. The task sheets are in `docs/tasks/ag-41` to `ag-43`.

**Checked in Studio.** One player: every gift and every price (a wolf that bit 8 times in 12 s against a shield bites 5 times against a Shieldbearer), the wolf on the way out of the keep, in a fight, in the catacombs, in the King's hall and gone at the end card. The Woodsman opened after a night without admin commands, the Healer with the tenth bandage. The window, the book in the camp and the end card on a small phone in Greek. Two players: a Healer brought a friend back in 1.8 s instead of 3.5 s, and saw the friend's wolf and crest. No script errors.

**Found on the way:** the stun of a shield was 0.9 s, but a wolf waits 1.5 s between two bites, so it changed nothing. It is 2.4 s for a Shieldbearer. The Bell-Bronze Buckler still has 0.9 s (its guard of 45% works).

**Not checked:** a real phone, three to five players, the choice and the counts in the saved profile on Roblox and on the way through the teleport (Studio does neither), whether one order is too strong over a long run.

## The Broken Crown (v0.29.0)
Before this there were endless nights and no goal. Now a ride can look for one of the five shards of the Hollow King's crown.

| Shard | What the ride is about |
|---|---|
| Mercy | bring the first lost child home |
| War | strike down the captain of a raid. It comes in night 8 already, and again 3 nights later if he gets away |
| Embers | light the Old Forge in the Crags (10 coal, 6 iron) and hold it for 80 s against three waves |
| Silence | beat the Bellwarden. Two Oathbroken with sigils stand at the Old Shrine for it |
| the Moon | lay 5 pelts and 4 raw meat on the altar of the Old Shrine, and live through a Blood Moon |

- **In the camp:** an empty throne with the crown floating over it. It shows your shards. The host of a wagon picks who rides and for what. The first shard you miss is chosen already. The endless ride is still there.
- **In the ride:** one line says what to do next, and the map marks the place. When it is done everyone who is there gets the shard for good, also if they fall later. A wagon waits by the fire: ride home, or stay for more nights.
- **The King's Hall:** with all five shards the gate in the west opens (fire level 4). The door shuts behind you. He rests only when you raise the lantern at him, stones fall out of the ceiling, a ring runs over the floor, at half of his health his guard comes. Who falls in there is thrown out, and the gate opens again at dawn.
- **It can be won.** The crown comes together, the ride ends, you wear the crown in the camp. Then it breaks again and he comes back with a new rule: longer nights, then raids every 8 nights, then stronger foes.
- Whoever comes along to help and lacks shards gets the first one they miss.
- Runs that an admin changed give no shards on Roblox.

Code: `Crown.luau` (aims, rewards, rules), `OldForge.luau`, `Hall.luau`, `Raids.luau` (when raids come). Antigravity made `CrownKits.luau`, `CrownLook.luau`, `CrownView.client.luau`, `ThroneView.client.luau`, the choice in the wagon and the end card, and reviewed the server code. The task sheets are in `docs/tasks/ag-36` to `ag-40`.

**Checked in Studio:** all five shards from start to end, the final fight won alone and by two, lost alone, one of two down while the other wins, the camp, the choice and the hall on a small phone in Greek.

**Not checked:** a real phone, three to five players, a whole ride without admin commands (the time of 25 to 50 minutes is an estimate), the shards in the saved profile on Roblox (Studio writes nothing).

## Three surprises (v0.28.0)

None of them is announced. Each has a sign that a careful player can read. They never come on the night of a raid or a special night. Numbers: `Config.FalseDawn`, `Config.Stranger`, `Config.Echo`.

- **The false dawn** (first between night 5 and 8, then every 18 to 30 nights). 36 s before the end of the night the bell rings, the sky turns gold and birds rise. After 8 s the sun goes out and the Hollow King stands between the fire and whoever ran out. The sign: the clock still says night, and there is no word of the dawn. His blow is weaker that night (40), and the first comes after 2 s. Whoever stops him with light or a shot gets the **Dawnglass**: the lantern burns violet, stops him from a third further away and lasts longer.
- **The stranger at the gate** (first before night 3 to 5, then every 8 to 13 nights). An old man asks for shelter: let him in or send him away. One or two players: the first word counts, more: most of them. Half of the time he is honest: he coughs, shades his eyes from a lantern, and in the morning he trades until dusk (three goods, one of them gear nobody can make). Else he clinks under his cloak, and in the light of a lantern his eyes flash red. Let in, he throws off his hood in the night inside the walls and brings friends. Sent away, he attacks alone outside. If everybody sleeps, he robs the stockpile, unless the house has a vault.
- **The echo** (from the second run on, at most twice in a run). On the day you fell in an earlier run you kneel in the forest, where you fell, with your armour and weapon. A pale light shows the place. Hold a lantern at it for 3 s and it finds peace and gives back the best thing you have not got. Strike it, or leave it until night, and it fights. Friends can do both, the gift goes to its owner.

**To try them:** admin panel, World, a ready-made moment, or `/a test falsedawn`, `stranger`, `traitor`, `echo`. By day.

Antigravity made the old man, his cloth and the look of the Dawnglass ([task](tasks/ag-33-stranger-kit.md)), all movements, the sun, the birds and the ghostly light ([task](tasks/ag-34-surprise-view.md)), and reviewed the rules ([task](tasks/ag-35-surprise-review.md)). The review found nine points. Six were real and are fixed.

![The false dawn, 33 seconds before the end of the night](images/false-dawn-1.jpg)
![Six seconds later](images/false-dawn-2.jpg)

**Checked in Studio, one player:** the false dawn by command and by itself on night 9, the King on the way back to the fire and at the edge of the light when nobody is outside, the Dawnglass, the true dawn after it. The stranger: both signs, let in and sent away, trade (pays from the stockpile), hood off inside, loot, robbery of 40%. The echo: at rest, struck, awake at nightfall, loot. Messages in Greek. **Two players:** both fell on day 6, and in the next run the echo of one knelt where that player had fallen; the friend brought it to rest and the owner got the shield back. The stranger came by himself, two raiders came with the false one. No script errors.
**Not checked:** a real phone, the vote with three or more players, the saved fall in the public game (Studio writes nothing), how the sounds feel, how hard this makes a whole run.

## Bars go into the bag (v0.27.1)

A player melted iron, struck the glowing bar, and it was gone: it lay in the stockpile all the time, and nothing said so. Now:

- A strike on the glowing bar puts it **into the bag** of whoever struck it, with a message. Every 4th strike still gives a free bar, into the stockpile.
- With a full bag, or when nobody takes it within 7 s, the bar lies in the stockpile, and a message says that too (one for the whole batch).
- The smithy menu says where the bars go, and "you have" counts the bag and the stockpile.

**Checked in Studio, one player:** four strikes, the free bar, a full bag, a bar nobody took, the gauntlets made with a bar out of the bag, the texts in Greek. No script errors.

**Two players at one anvil (v0.27.2):** both struck the same bar in the same moment, 8 times, also with a full bag. One of them gets it, none is lost and none is doubled, and the free bar comes. The slower one heard nothing, so now a message says who got to it first. **Not checked:** three to five players.

## The cinder rook and the ruin gargoyle (v0.27.0)

The user chose these two from [four sketches](images/new-creature-ideas.jpg).

- **Cinder rook** (Ashen Crags, from night 5). It hangs 10 studs up, where no blade and no trap reaches it, and drops burning coal: a red ring shows where, and the ground there burns for 4.5 s. After three coals it dives, pecks and sits on the ground for 2.6 s. Strike then. A strong shot brings it down at once. Drops 2 **ash quills**.
- **Ruin gargoyle** (Gilded Ruins, from night 7). Its wings stop 70% of every blow and shot from the front. It rises and slams the ground: whoever stands within 11 studs and does not jump loses 30 health. For 2.4 s after that its wings are down and it takes half as much again. Drops 2 **gilded stones** and some gold.
- **New to make:** fire bolts (the crossbow shoots them first, what they hit burns for 4 s), the gilt shield (40% less from the front, seen on the arm), the stone watcher (a statue that beasts and goblins run from).
- Neither comes in raids. Numbers: `Config.Enemies.Rook`, `Config.Enemies.Gargoyle`, `Config.Rooks`, `Config.Gargoyles`. How many there are depends on the level of the Beacon, so there are none at level 1.

Antigravity made the movements ([task](tasks/ag-30-rook-gargoyle-moves.md)), the fire, the slam and the pictures ([task](tasks/ag-31-rook-gargoyle-looks.md)) and reviewed the rules ([task](tasks/ag-32-rook-gargoyle-review.md)).

![The gargoyle rises, in Greek](images/gargoyle-slam.jpg)

**Checked in Studio:** coal, burning ground (3.4 health every half second, with sound and message), dive, sitting, axe only on the ground, shot down with a fire bolt, fall out of the air, loot. Gargoyle: a sword blow from the front takes 4% of its health, from behind 13%, with the wings down 20%. A jump avoids the slam, a late one does not. Two players: one strikes it from behind, dead in 7 s, 60 frames per second. Statue, shield, pictures, craft table and tip cards in Greek. Both appear by themselves on night 9 with a fire of level 4. No script errors. The review found six small mistakes, all fixed.
**Not checked:** a real phone, three to five players, how often they are met in a whole run.

## Harder, with boars, spiders and silk (v0.26.0)

- **Wild boar** (Hearthwood, from night 1). It scrapes the ground, then charges in a straight line and tramples whoever stands there. Step aside: when it hits a tree or a wall it is stunned for 2.6 s. Meat and a pelt.
- **Giant spider** (Gilded Ruins, from night 3, sometimes in old houses). It spits web, which halves your speed, and its bite is venom: 2 health a second for 6 s. Any dressing stops it. It drops **spider silk**.
- **Silk makes:** silk dressing (heals 70), web snare (what steps in it crawls, until it tears), silk bowstring (the crossbow loads a third faster, 25% more damage), silk mantle (no web, no venom, 5% less damage, seen on the player).
- **Every creature** has about 30 to 40% more health and hits 20 to 25% harder. Each 50 nights add 30% health and 12% damage.
- **Raids every 12 nights** instead of 15. Each has 25% more raiders than the first one, 5% more health and 3% more damage per raid. Boars come from the second raid, spiders from the third.
- **Food fills about 40% less.** Cooked meat 28 instead of 45, stew 60 instead of 100.

All numbers stand in `Config.luau`. The simulator (`tools/balance/simulate.mjs`, 250 runs, no walls, traps or guards): one player holds the first three raids, raid 4 fells him in 1 of 5 runs, raid 5 in about half. Without a base nobody outlives raid 7. That is the point: build.

Antigravity made the plan ([task](tasks/ag-27-new-beasts.md)), the movements ([task](tasks/ag-28-boar-spider-moves.md)), web, mantle and pictures ([task](tasks/ag-29-silk-and-web.md)) and reviewed the server code: five mistakes found and fixed.

**Checked in Studio:** charge, crash into a tree, web, venom and dressing, mantle, snare, silk on the ground, raids on nights 12, 36 and 60, the end card, the craft table in Greek. Two players in the raid of night 36: 60 frames per second, no script errors.
**Not checked:** a real phone, three to five players.

## Special nights (v0.25.0)

Every 50th night is a special one: the Blood Moon on 50, the King's Night on 100, the Long Night on 150, then the three again, harder. All numbers stand in `Config.Special`.

- **The Blood Moon (100 s).** Red clouds and a red moon. Beasts come in three waves, walk into the light and break walls. With the third comes the **Red Alpha**; while it lives the pack is 15% faster. When it falls, the others run and dawn comes early. *Reward:* blows on beasts +15%, a red stone wolf by the fire.
- **The King's Night (130 s).** The Hollow King walks into the light. While he stands, only 15% of a blow counts. A lantern, a big gun or a keg brings him to his knees for 5 s, then nothing stops him for 6 s. At half health he calls his guard. Whoever hides in the house is not safe: he strikes the house. *Reward:* he stays away for 15 nights, kneels 40% longer after that, and his broken crown hangs over the fire.
- **The Long Night (155 s).** Frost on the ground, snow. The big fire warms only 34 steps, whatever its light. The dead climb out of the ground in seven waves; each one struck down warms you. *Reward* for whoever outlives it above the ground: the cold is 30% slower, two blue flames by the fire.

Rules: a warning in the morning and one at dusk. No raid, no thieves and no sleep in these nights, and the bell stays silent. Beds, children and the bell make several nights pass at once, but **never past a special one** (`Specials.cap`). The rewards last for the run. More friends mean more enemies and more health, never more than 24 hunters at once.

The rules are in `Specials.luau`, the King's part in `King.luau` (`King.duel`), the look in `SpecialView.client.luau`, the colours of the light in `Effects.client.luau`.

**To try them:** admin panel, World, a ready-made moment: The Blood Moon, The King's Night, The Long Night. Or `/a test blood`, `king`, `long`. Only by day.

Antigravity took part in the design ([task](tasks/ag-24-special-nights.md)), wrote the look ([task](tasks/ag-25-special-view.md)) and reviewed the rules ([task](tasks/ag-26-special-review.md)).

![The Blood Moon falls, in Greek](images/blood-moon.jpg)

**Checked in Studio:** a test fighter that walks up and strikes without stepping back, with the best gear, alone:

| Night | Result | Health lost |
| --- | --- | --- |
| Blood Moon | Alpha down after 70 s | 84 |
| King's Night | King beaten after 58 s, five times on his knees | 326 |
| Long Night | outlived, 155 s | 208 |

Two players at once through a whole day and the Blood Moon, one in Greek: warnings in the morning and at dusk, no jump past night 50, 60 frames per second. The boss bar on an iPhone 7. Musket and ballista against the King. The house holds him off for about half a minute. The three trophies.
**Not checked:** a real phone. Three to five players. Nights 200 and later.

## Clear at a glance, and a reason to come back (v0.24.0)

Packages B and C of the [new player audit](08-new-player-audit.md).

- **Craft table in pages:** Now (what you can make, the table's own upgrade, what is almost possible), Tools, Base, Defence, Armour. L1 and R1 on a gamepad. The pages stand in `Config.CraftPages`.
- **Tip cards** the first time you meet something: 24 of them, each once for good (`Tips.luau`). They lie behind every window. The bell card waits until the first night is over.
- **The "?" book** (key N): everything met so far, and the deeds. The language button is in it too.
- **Names** over the buildings of the keep when you are near. Loot on the ground is grouped ("Log x4") and the names do not overlap.
- **Bigger small text** and red berries on the bushes.
- **Four deeds:** the first night, fire level 3, the first child home, the first raid. Each hangs a charm on your lantern, only for looks. Not in a run an admin has changed. `Profile.luau` keeps them, together with what was met and the language.
- **Your best** over Play in the lobby. The end card had it already.
- **Greek:** the whole game, also the villagers. It follows the device, and the button in the book changes it. `Greek.luau` holds the words, `Language.client.luau` puts them on the screen and swaps the fonts, because the game's own have no Greek letters. **A new text needs a line in `Greek.luau`**, or it stays English.

![The craft table on a small phone, in Greek](images/craft-pages.jpg)

Antigravity wrote the craft table ([task](tasks/ag-21-craft-pages.md)), the book ([task](tasks/ag-22-book.md)) and the names ([task](tasks/ag-23-names.md)), and reviewed the profile, language, names and most of the book.

**Checked in Studio:** two players at once, one in Greek and one in English, with a raid survived and three deeds earned by both. All 24 tips fit in both languages on a small phone. The craft table on PC, iPhone 7, iPad and with gamepad buttons. Smithy, bag, end card and lobby in Greek.
**Not checked:** a real phone. Saving the book, deeds and language between visits, because Studio writes nothing. That a badge really reaches a player: Studio gives none. The four badges exist since v0.24.1, with their own pictures (`docs/store/badges/`), and their numbers stand in `Config.Deeds`. Other languages need Roblox's automatic translation, a switch in the Creator Hub.

## The first night (v0.23.0)

Package A of the [new player audit](08-new-player-audit.md), and the action button for phones.

- **One goal line** under the clock with a small gold arrow, for newcomers only: chop, pick up, feed the fire, eat, build the map, stay in the light. A friend's work counts too. It ends with the first night survived and never returns.
- **Food:** two berry bushes just outside the first light. A sound and a short message at 45 and at 20.
- **Craft table** counts your own bag as well: bag first, then the stockpile, never a friend's bag.
- **Fire:** one press, one log. Hold to keep feeding. Level 2 needs 72 instead of 80. The lost child is announced after the level message, and the gift comes six seconds after dawn.
- **Words:** "the fire" for the Beacon, "deadly fog" for the Gloom.
- **End card:** what killed you, one tip, how close you were, Play again. Alone it starts at once. With friends it starts after 10 seconds with everybody who pressed. Whoever comes later joins the run, at night with the dawn.
- **Dusk:** the sky darkens over the last 40 seconds and a horn sounds.
- **Lobby:** Play walks you to a free wagon, you start facing the wagons, and benches seat you only on a button.
- **A child's face** marks a lost child instead of a "W".
- **Measuring:** seven steps from the lobby to the first night survived, as a funnel in the Roblox dashboard, without personal data.
- **Action button on touch** (`UseButton.client.luau`): Pick up, Open, Feed and all the others sit at the right above Run, no longer on the thing in the middle of the screen. A gold dot marks the thing. Keyboard and gamepad are unchanged.

![The action button on a small phone](images/use-button.jpg)

Rules in `Guide.luau` and `Measure.luau`. Antigravity wrote the goal line ([task](tasks/ag-17-goal-line.md)), the end card ([task](tasks/ag-18-end-card.md)) and the Play button ([task](tasks/ag-19-lobby-play.md)), and reviewed the whole change: 8 findings, 4 fixed, 4 harmless or intended.

**Checked in Studio:** a first run on PC with all goals, starving, the card and Play again, the first dawn and the gift, all seven steps measured. The lobby, a start and the card on a simulated iPhone 7. Two players: the 10 second clock, one who stays at the card, joining by day and at night, no credit for whoever was away. The action button on an iPhone 7 and an iPad: pick up, open a chest by holding, let go too early, one log, hold to feed, two actions at once.
**Not checked:** a real phone and a real newcomer. The dashboard shows steps only after publishing. "Back to the wagons" does not work in Studio.

## Private servers (v0.22.0)

Free, switched on in the Creator Hub (Audience > Advanced settings) on 2026-12-27. A player's private server opens as a lobby of their own. The wagon carries its id along, so "back to the lobby" leads there again. If it is closed or the player may not enter any more, they go to a public lobby.

Checked in Studio with a stand-in for the teleport service. **Not checked yet:** the real way back, which needs two people in a live private server.

## Two fixes (v0.21.1)

- **Falling through the ground at the start.** On a slow device the body could come before the ground, fall out of the world and lie there "fallen" with nobody to blame. Now the body stands still until the land around it is there, and whoever still gets under the ground is put back without harm. Tested with two players, also with the ground missing on one of them for 8 seconds.
- **The Admin button could be missing.** The role was sent before the panel listened. The panel now asks for it once. Tested with a panel that starts 5 seconds late.

## The catacombs (v0.20.0)
![The Bellwarden](images/bellwarden.jpg)

Under the graveyard, in the same server, so a part of the group can go while friends keep the fire. The rooms float 950 above the graveyard and are built when somebody goes down.

- **Door:** fire level 3 and 2 Oath Sigils (bag or stockpile), once in a run. It says how many nights are left until the raid.
- **Rooms:** Stairs, Hall of Bones, Drowned Fork, Silent Choir, Sanctum. Three versions of each fight room, picked by chance. Every gate opens when the room is clear. An old coffer stands in the fork.
- **Creatures:** Ash Wraith (jumps behind whoever shoots it), Crypt Sentinel (its slab stops shots from the front), Gloom Swarmer (puts out lanterns). Each drops something: coal, powder, iron, sigils, pelts, gold ore.
- **The Bellwarden:** 1,500 health alone, 800 more for every friend. A ring to jump over (22), a half turn with his bell (26), falling bells (30), all announced 1.2 seconds or more before. Two lit braziers break his ward: +50% damage for 12 seconds. Below half he is faster and calls two sentinels.
- **Loot:** 2 to 4 gold ore, 4 to 8 powder, 1 to 2 sigils, 3 Sun-Tallow Candles (45 seconds of safe light, also in the Gloom). By chance Bell-Bronze Buckler 35%, Crypt Charm 25%, Warden's Lantern 15%, only if somebody there lacks it.
- **The way out:** the roof falls after 45 seconds. Stones are marked before they land. Whoever stays inside lies at the entrance afterwards.
- All inside have fallen while friends stand outside: the fallen and everything they carried lie at the entrance, and the rooms start over. It opens again 10 nights after a win.

Rules in `Catacombs.luau`, numbers in `Config.Catacombs`. Antigravity wrote the rooms (`CatacombKits.luau`, [task](tasks/ag-10-catacomb-rooms.md)) and what players see of the fight (`CatacombView.client.luau`, [task](tasks/ag-11-catacomb-view.md)).

![The creatures](images/crypt-creatures.jpg)

**Checked in Studio:** door, seal, every room, all attacks standing and jumping, braziers, second stage, loot, the way out in time. All 3 versions of the rooms: no gaps, no blocked way, no creature inside a wall. With two simulated players: one falls inside and is brought out and revived, a friend in the corridors is pulled in when the door shuts, one leaves and one stays under the roof. Picture on a small phone. The wraith appears behind a shooter, the slab takes 80% of a shot, the Buckler and the Warden's Lantern do what they say. Alone nobody gets behind a sentinel, it turns too fast: strike it by hand, or let a friend draw it.
**First number was too low:** 900 health fell in 14 seconds to a Knight's Blade that never stopped striking.
**Not checked:** a fair fight by a real person, so 1,500 is a guess. What the Crypt Charm does. More than two players. A real phone.

## Three times the land (v0.19.0)
![The land from above](images/land.jpg)

| Fire level | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| Open land, from the fire | 200 | 300 | 400 | 500 | 590 | 680 |
| Wolves | 8 | 12 | 17 | 23 | 29 | 36 |
| Goblin packs / orcs / bears | 1/0/0 | 2/1/1 | 2/2/1 | 3/3/2 | 4/4/3 | 5/5/4 |

- **Regions** (`Land.luau`, shared by server and screen): Hearthwood in the middle, Ashen Crags in the north (iron, coal, orcs), Sunken Fen in the south-east (copper, goblins, bears, mud that slows), Gilded Ruins in the south-west (gold, Oathbroken). The name shows for a few seconds on entering, and the map (M) has their colours.
- **Amounts:** 1,100 trees, 85 iron, 90 coal, 50 copper, 30 gold, 24 houses, 70 bushes. Three new places: Old Quarry, Sunken Chapel, Golden Court.
- **Oathstones:** one in every outer region. 3 coal and 2 iron from the bag wake it. Then it brings each person back to the fire once a night, not with a child and not while something hunts them.
- **Streaming is on** (radius 160 to 512). Creatures, trees and houses come whole. Players and the keep are always there, so friends stay on the map at any distance.
- Beasts further than 190 from everybody stand still, which saves work.

![Golden Court](images/golden-court.jpg)

**Balance:** the simulator (200 runs with 1, 3 and 5 players) reaches most goals at the same minute or up to 4 minutes later than on the old map. Night 100 still comes after about 64 to 76 minutes.
**Checked in Studio:** all amounts exact, 83 creatures at night with 60 steps a second on the server and 60 frames on the PC, mud, oathstone, Gloom, lobby unchanged, no script errors.
**Not checked:** loading and memory on a real phone, and a whole run played by a person.

**Trap for next time:** removing the attribute `StudioMode` alone does not mark the place as changed, so Studio's save does nothing and the file keeps it. Look into the file, or change something else too.

## Wall around the land, and a warning in the Gloom (v0.18.1)
**The Gloom** lies around the open land and takes 6 health a second (17 seconds from full to fallen). Before, only the colours faded and nothing told why.

| Fire level | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| Open land, from the fire | 140 | 195 | 240 | 300 | 335 | 390, all of it (was 370) |

- **28 steps before it:** orange message "The Gloom is near", a soft bell and a voice (at most every 25 seconds).
- **In it:** red message "The Gloom drains your health!" with the steps back, red edges that pulse, a bell every two seconds and a voice every nine. The voice is Roblox's own text to speech, translated by Roblox where it can (not into Greek).
- By day the Gloom is a grey mist now, not black.
- At fire level 6 there is no Gloom any more.
- An empty food bar also took health without a word: now "You are starving! Eat something".

**The wall:** grey, 46 high, with battlements, towers and embers, at 392 from the fire. An unseen one stands on top of it, up to about 300, so nobody flies over. `buildBorder` in `WorldBuilder.luau`; it is saved in the place.

Checked in Studio on PC and a small phone: walking, jumping and flying against the wall, day and night, all messages, bells and that the voice plays, the lobby unchanged. How the voice sounds was not heard.

## Admin commands (v0.18.0)
There were none before. Now 36, from a panel (button "Admin" at the top, or F2) or from the chat: `/a give me Log 5`.
The list was worked out with Antigravity, which also wrote the panel ([task](tasks/ag-09-admin-panel.md)) and the two cameras ([task](tasks/ag-12-admin-camera.md)).

**Owner:** the account that owns the game on Roblox, always. **Admin:** any account the owner adds with `/a admin Username` or in the panel under Admins. It is saved and holds in every server at once. `/a unadmin Username` takes it away, with all powers.

| Tab | Commands (**bold**: owner only) |
|---|---|
| People | bring, goto, freeze, spectate, unstuck, silence (minutes), kick, **ban** (days, 0 for good), **unban**, give (item, gear or thing to build), heal, revive |
| Me | fly, speed (1 to 5), hide, god, film |
| World | spawn (creature, up to 10), clear, king, raid, time (day, night), night (number), fire (level), table (level), stock (item or all), crypt (open, enter, boss, reset), test (raid, crypt, boss, late), rain |
| Talk | say (this server), global (every server) |
| Admins | **admin**, **unadmin**, **admins**, **history** (what an admin did lately), log (this server) |

**Five more (v0.21.0)**
- `unstuck`: to free ground a few steps away, out of the house, or back to the stairs in the catacombs. It never carries anyone far, so the run still counts.
- `spectate Name`: you see through their camera, they are not told. Your body stays where it is and can be hurt. Again, `spectate off` or Stop ends it.
- `film`: free camera within 150 studs of your body, nothing on the screen after 5 seconds. WASD, E and Q, right mouse, wheel for speed, Z and C to zoom, H shows the help, X stops. All keys of the game are off meanwhile. Falling ends it.
- `crypt`: opens the catacombs at any fire level, takes you in or to the last door, or makes them new.
- `test`: sets night, fire, table and gear for everyone and starts the moment. Raid and late night begin at the fire.

**Revive button:** while somebody lies on the ground, admins see "Revive" under the Admin button. One tap raises yourself first ("Revive me"), otherwise everybody. It is the command `revive`, so the run leaves the boards. Players without the role never see it. In the panel Revive is now first under People.

**Everyone:** in the panel pick Everyone as target, in the chat write `all`. Works for give, heal, revive, unstuck and (without yourself) bring, freeze, silence, kick. `freeze all` again lets all go. Only the owner can kick everyone. goto, spectate and ban take one player.

In the lobby only the ones that make sense there: no give, god, heal, revive or World.

**Rules**
- The server checks everything. Who is no admin gets no answer at all, and sees no button.
- Only the owner can make or remove an admin. An admin can send a global message (since v0.21.0).
- An admin cannot kick, ban, silence or freeze the owner or another admin.
- Whoever changes a run (all but freeze, silence, kick, ban, hide, unstuck, spectate, film and words) takes it off the boards of the lobby. Everyone in it is told. A new run counts again, and god, fly and speed end with the old one.
- `say` and `global` go through Roblox's text filter, at most 150 letters. Each admin may send one `say` a minute and one `global` every 5 s (was a minute; since v0.21.2). Roblox advises 60 s for any text others see, and may limit text in the whole game for at least 24 hours if messages look like a conversation outside its chat ([page](https://create.roblox.com/docs/en-us/ui/temporary-limits)). Then put `GLOBAL_PAUSE` in Admin.luau back to 60. Anything the filter changes is not sent.
- Left out on purpose: changing the numbers on the boards, free paid revives, secret messages, closing all servers.

Code: `Game/Admin.luau` (roles, reading, words), `Game/AdminRun.luau` (what changes a run), `AdminPanel.client.luau`, `AdminPowers.client.luau` (flying, hiding, words on the screen), `AdminCamera.client.luau` (spectate and film). Data stores: `Admins` and `AdminLog`, key `User_<id>`.

**Chat setting:** the place was still set to Roblox's old chat (`TextChatService.ChatVersion`). It is now the current one, which the chat commands and `silence` need.

**Checked in Studio:** every command except ban and unban with a real account; wrong input; a player without the role trying everything, also with broken messages; two players with the roles changing; falling, revive, a lost run and the next one; the lobby; flying with real keys; the panel on two small phones and a PC.
**The five new ones and Everyone, checked in Studio:** one to three players in the lobby and in runs; an admin, the owner and a player without the role; stuck in a tree, the house, the catacombs and fallen; every step of `crypt` and every scene of `test`; watching someone in the catacombs; falling while filming; filming with real keys, no blow on a click; rain under a roof; the panel with its new lists. That an admin cannot kick everyone was checked on the code of the command alone. Both cameras on a small phone, with a pretended finger.
**Not checked, only possible in the live game:** a global message and a new admin reaching other servers, ban and unban, the saved list of admins.

## Balance with the armour prices (v0.17.1)
Before, every suit came one raid too late, and sunguard practically never before night 100. So all fifteen pieces became cheaper.

| | Leather | Iron | Sunguard |
|---|---|---|---|
| Head | 1 pelt (was 2) | 1 iron bar, 1 pelt (2, 1) | 1 iron bar, 1 gold bar, 1 sigil (2, 1, 1) |
| Chest | 4 pelts, 1 iron (5, 1) | 4 iron bars, 1 pelt (5, 2) | 3 iron bars, 2 gold bars, 1 sigil (5, 2, 1) |
| Legs | 2 pelts (3) | 2 iron bars, 1 pelt (3, 1) | 2 iron bars, 1 gold bar (3, 1) |
| Hands | 1 pelt (1, and 1 iron) | 1 iron bar (2) | 1 iron bar, 2 copper bars (2 iron, 1 gold) |
| Feet | 1 pelt (2) | 1 iron bar, 1 pelt (2, 1) | 1 iron bar, 2 copper bars (2 iron, 1 gold) |

**Simulator, night at which the whole team wears the full suit** (middle of 200 to 300 runs, a team that buys armour early):

| Players | Leather, old / new | Iron, old / new | Sunguard, old / new | Iron worn by all at raid 4, old / new |
|---|---|---|---|---|
| 1 | 15 / 15 | 57 / 52 | 123 / 106 | 42% / 80% |
| 3 | 18 / 17 | 57 / 51 | 114 / 102 | 61% / 100% |
| 5 | 20 / 15 | 62 / 55 | 126 / 111 | 5% / 76% |

Table level 5 (about night 70 to 90) decides when sunguard starts, not the gold. One gold bar less on the chest, or richer gold rocks, changed almost nothing.
A lone player without walls or defences falls around raid 7 or 8 (night 105 to 120). Teams of 3 and 5 get further.

**A whole run in the real game, one bot, new prices:** night 101 after 84 minutes and 19 days, no fall. It stands still at night while the light is small, so it is slower than a good player.

| Reached | Bot, minute (night) | Simulator |
|---|---|---|
| Full leather | 30 (27) | 27 (15) |
| Table 3 | 34 (32) | 28 (17) |
| Table 4 | 66 (69) | 51 (49) |
| Full iron | 68 (75) | 52 (52) |
| Sunguard | not by night 100 | 76 (106) |

| Raid | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| Health lost by the bot | 43 | 38 | 91 | 230 | 319 | 137, in full iron |

It wore leather up to raid 4, and an iron helm, gauntlets and boots at raid 5. In raids 4 and 5 most of the damage came from two orcs, healed with 3 or 4 bandages each time.
One orc less was tried in single fights and made no clear difference (raid 4: 147 instead of 122, raid 6: 96 instead of 126, 5 fights each), so the raids stay as they are.

**Fixed:** wolves, bears and goblins that live in the old houses attacked without a growl. They call out now, like the ones in the woods.
**Tools:** the bot and the simulator know the smithy, bars, copper, gold, houses, goblins, orcs and armour. Fights were measured again (`Trial`), and the gathering speeds follow the bot. `until=150` plays on after night 100, `cost.Chest2.IronBar=4` tries a price.
**Not checked:** a whole team run in the real game, and walls and defences in the simulator.

## Chests that open, armour you can see (v0.17.0)
**Everything that holds items opens as a window.** Press E on it, or click or tap the thing itself. Left is what is inside, right is your bag. One click takes a stack from a chest, or one piece from a store (hold to go on, Shift for all). "Take all" and "Store all" are below. What you leave stays there.
It works for chests, crates, barrels, cupboards, the stockpile (you can take things out again), larder, healer's shelf, kiln, snare, farm plot and mine. At the stores T still puts everything in at once.
A click next to an enemy swings the weapon and opens nothing. Hidden chests stay shut until the loose wall is pushed. A rigged chest still blows its dust.
Whoever falls or leaves drops one bag with their name on it, and friends can open it.
Things on the ground and berry bushes are still picked up directly.
The kiln now takes logs from the window and burns them two by two, 3 seconds for each coal.
Code: `Stashes` (all the rules, on the server), `StashMenu` (the window, by Antigravity), the click in `Input`.

**Armour: 5 places, 3 kinds.** Everybody sees it on you. It replaces the old armours, the Iron Helm and the Ranger Boots of v0.16.0.

| | Leather (table 2) | Iron (table 3 and 4) | Sunguard (table 5) |
|---|---|---|---|
| Head | 3% | 6% | 8% |
| Chest | 9% | 15% | 22% |
| Legs | 4% | 7% | 10% |
| Hands (you also hit harder) | 2%, +4% | 3%, +8% | 5%, +15% |
| Feet (you also run longer) | 2% | 4% | 5% |
| All five: blows hurt less by | 20% | 35% | 50% |
| All five: extra | the cold comes slower | blows hardly throw you | wounds close |

Each kind needs the one before it. Chests in houses sometimes hold a piece, better houses better ones. The bag shows what you wear in a row at the top. The Fur Cloak can be seen now too, and the Sun Crown sits around a helmet.
Code: `Armour` (how each piece is drawn, on a body and as a picture). Numbers: `Config.Armour`.

**10 villagers instead of 27:** a dancing couple, a lute player, a couple with a flower, a merchant, a cook, two guards and one on a walk.

**Checked in Studio:** 66 containers opened one by one, wrong requests to the server, every store, kiln, farm plot, snare and mine at dawn, healer's shelf, clicks and keys, the damage of all three sets, the order of the upgrades, a lost run and a clean restart, the lobby at 60 frames per second. Two players: the armour on the other one, the bag of the fallen one. On a simulated Galaxy A16: both windows, the bag, the craft table, a tap on the stockpile. No script errors.

**Not checked:** a real phone, gamepad.

## The smithy, the boards and a livelier camp (v0.16.0)
**The smithy works.** Bring ore and coal to the stockpile, open the furnace (E), choose a bar. One bar takes 2 ore, 1 coal and 9 seconds, and up to 12 can wait. Pushing the bellows makes it faster. A new bar glows on the anvil for 7 seconds: strike it (T), and every 4th strike gives a free bar. Everybody can help.
New ores: copper in the middle woods, gold far out and rare. A few pieces also lie in the houses.
Bars are now part of the price of craft table levels 4 and 5 and of what is made there.

| Table level | New item | What it does |
|---|---|---|
| 2 | Copper Pickaxe | rocks break twice as fast and give 1 more ore |
| 3 | War Horn | friends run faster, beasts and goblins flee |
| 3 | Storm Rod | lightning strikes attackers, twice as fast in the rain |
| 3 | Springboard | throws you over a wall |
| 3 | Weather Rooster | points to where the next raid comes from |
| 4 | Great Bellows | the smithy melts twice as fast |
| 4 | Master Hammer | mends everything around you for free |
| 4 | Feast Table | one toast a day: warm, fed and harder to hurt |
| 5 | Sun Crown | carries a safe light with you |
| 5 | Golden Music Box | goblins must dance and drop their loot, friends heal |
| 5 | Iron Knight | a clockwork guard with a great hammer |

Goblin thieves take gold first.
Code: `Smithy`, `Machines`, `SmithyMenu`, `Contraptions`. Numbers: `Config.Smithy` and the block after it.

**Three boards in the lobby:** most nights in one run, most gold bars, most kills. Each shows the best eight and your own number, and the first one stands on a pedestal as a figure. Gold bars count for everybody in the run. A kill counts for the last player who hit the enemy.
Code: `Records` (ordered data stores `TopNights1`, `TopGold1`, `TopKills1`), `Boards`. In Studio the numbers are kept in memory only, so tests never reach the real boards.

**The camp:** 5 wagons instead of 10, and 27 villagers (10 since v0.17.0): dancers and a band on a dance floor, two couples (he offers a flower, she decides), a storyteller with children, a cook, merchants, guards, a lamplighter, people on a walk, children playing tag. They greet players by name.
Code: `Villagers` (the bodies), `LobbyLife` (by Antigravity: how they move and what they say), `LobbyBuilder.buildVillage`.

**Ideas from Antigravity, not built:** ore cart on rails, grappling hook, bolas, spyglass, speaking tube, a prism that throws sunlight, golden fire.

**Checked in Studio:** melting, queue, bellows, strikes and the free bar; every new item; the pictures of all 18 new things; thieves and gold; dancing goblins; the boards with sample numbers; a seat in a wagon. With two players: one melts and the other strikes, gold and the night count for both. On a simulated Galaxy A16: smithy menu, craft table, boards. No script errors, 60 frames per second in the lobby on the development PC.

**Not checked:** the boards with the real data stores (only a published server has them), a full run with the new prices, gamepad, a real phone, the sounds by ear.

## The keep grows (v0.15.0)
**Walls follow the light.** When the fire gains a level, everything on the edge of the light slides out to the new edge in 3 seconds, together with the light. Rows of walls stay closed: they get longer, and new sections rise between them for free. What moves is mended by a quarter. The old ruins of the keep move too, and more of them rise. Trees and rocks in the way fall and leave their logs and stone. A section that would stand inside an old house is left out.
Code: `Structures.grow` (what players built), `Ring.luau` (the ruins), `Base.client.luau` (the slide).

**A house you can enter.** Craft it at table level 2 (30 logs, 3 pelts), place it, walk to the door. The screen goes dark with a small picture, and you stand inside. Upgrade it at the door, from the stockpile:

| Level | Name | Cost | Inside |
|---|---|---|---|
| 1 | Timber Hut | - | 1 bed, hearth, table |
| 2 | Cottage | 25 logs, 8 iron | 2 beds, a craft table |
| 3 | Oak Hall | 40 logs, 20 iron, 5 pelts | 3 beds, 2 free bandages every dawn |
| 4 | Keep Manor | 60 logs, 35 iron, 3 sigils | 5 beds, a vault: goblins cannot steal any more |

Sleeping heals. When everyone alive sleeps and no raid comes, the night passes, for 12 hunger each. The hearth roasts meat, and one dish on the table feeds everyone inside. Nothing finds you in the house, but if everybody hides there in a raid, the raiders break the door down and you are thrown out. Repair costs 8 logs.
The rooms (`HomeKits.luau`, by Antigravity) float 700 studs above the fire, so everything that measures its distance to the fire on the ground stays right.

**Defences**
| Table level | Piece | What it does |
|---|---|---|
| 2 | Ring of Lamps | 12 lamps on the edge of the light, archers see 20% farther |
| 3 | Archer Tower | an archer shoots at raiders, thieves and what hunts you. 3 levels, the last has two archers |
| 3 | Ember Trench | burns for 30 s for one coal and lights the trenches next to it. Beasts and goblins run from it |
| 4 | Ballista | shoots slowly by itself. Stand at it for twice the damage, through 3 to 5 enemies; a friend cranks it to load faster. 3 levels |
| 4 | Rampart, Iron Gate | twice and three times as strong as stone wall and gate |

**The Builder's Hammer** now also repairs what is damaged, and turns a palisade into a stone wall and that into a rampart, or a gate into an iron gate (J, B on a gamepad, a button on a phone).
All numbers: `Config.ArcherTower`, `Config.Ballista`, `Config.EmberTrench`, `Config.Home`, `Config.Improve`, `Config.Repair`.

**Ideas from Antigravity:** built are the golden edge moving with the light, free wall sections, the healing wave, the ballista for two, the ember trench, the vault, raiders at the door, trees that fall. Not built: a map in the house that sends flares outside, a clockwork crow that spots thieves, a gate that blows enemies back with wind, a slag thrower, shield pillars, faster stone paths, banners once all four children are home.

**Checked in Studio:** the fire from level 1 to 6 with walls, gates, towers and spikes (98 pieces at level 6, 60 frames per second on the development PC); all four houses inside and outside; sleeping through a night alone and with two players; a raid that breaks the door; raid night 15 with towers; ballista alone, by mouse, by touch and cranked by a second player; trench; repair and upgrade with the hammer; a clean restart after a loss; the lobby start; a simulated Galaxy A16.

**Not checked:** a full run at real length, gamepad, a real phone, the sounds by ear.

## Endless nights, goblins and orcs (v0.14.0)
**No last night.** A run goes on until nobody stands. The end card shows the nights survived.
Every 50 nights all enemies get 30% more health and 12% more damage (of the first value, so night 100 is +60% and +24%), and a reward drops by the fire. Numbers: `Config.Harder`. Raids still grow, but never above 22 raiders at once; past that they get tougher instead.

**Slower.** Walking 16 → 14, carrying 14 → 12.5, running 23 → 19.5. The enemies' speeds came down with it. Wolves are still faster than a walk and slower than a run.

**Goblins** (30 health) hunt in packs and lose their courage when one falls. At night, when there is no raid, thieves run for the stockpile and carry off what they grab. Kill a thief and it drops everything.
**Orcs** (200 health) lift the axe for 0.95 s before a blow of 26 that throws players back and does 70 to walls. Below 40% health they rage and get faster. Both also come with raids from the second one on.

**Six new things to craft**
| Table level | Item | What it does |
|---|---|---|
| 1 | Alarm Bell | rings by itself when something comes near |
| 2 | Round Shield | blows from the front hurt 30% less |
| 2 | Straw Man | enemies hit it instead of you |
| 2 | Smoke Pot | nothing finds you in the smoke for 12 s |
| 3 | Powder Keg | blows up by its fuse, or when shot |
| 4 | Oath Banner | burns a sigil: 90 s of harder blows and less hurt |

**Craft table pictures.** Every recipe and the upgrade show a small picture of the real model.

**New animations.** Player: picking up, hammering, kneeling by a fallen friend, raising the shield, shivering, cheering. Goblin: hunched scuttle, stab, loot over its head, running in panic. Orc: heavy walk, two-handed slam, beating its chest.

**Ideas from Antigravity:** built are the bell, straw man, smoke pot, keg and banner. Not built: Signal Horn, Bolas, Grease Flask, Strongbox, Timber Cart, Watchtower, and special nights at 50, 100 and 150.

**Checked in Studio:** nights 45 (raid with an orc and goblins), 50, 100 and 101 in a row, with the days and nights shortened; the stronger enemies and the reward; stealing, a thief killed and one that got away; fleeing; the shield from both sides; smoke; the keg by a shot and by its fuse; the banner; an orc's blow on a player and on a wall; the craft table on a PC and on a simulated Galaxy A16 (60 frames per second); two players with a revive.

**Not checked:** a full run at real length, so how hard nights 50 and later feel with real players is a guess; the sounds by ear; a real phone.

## Rise again for Robux (v0.13.0)
The owner asked for a paid way to get up without a friend. There is still no free one.

- Whoever falls gets a **Rise again** button with the price Roblox gives for that player. They stand up where they fell (at the keep, if that place is in the Gloom) with 60 health, at least 50 food, and nothing hurts them for 6 s.
- At most 3 times per player in one run.
- With nobody left standing the run now waits 15 s after the scene, or up to 90 s while someone pays. The time of day stands still meanwhile. **End the run** skips the wait.
- A payment is saved before it is used. If a friend was faster, or the run was over, it is kept and the button says "Rise again (paid)" the next time.
- Numbers: `Config.Rise`. Code: `Rise` (server) and `Fallen` (screen). With `ProductId = 0` nothing is for sale and the game is the same as before.

**The product:** "Rise again", id 3753120162, 99 Robux (49 for the first half hour), for sale since 2026-12-27 (Creator Dashboard > Monetization > Developer products). Managed pricing is off, so Roblox does not change the price. A new price there needs no new version.

**Checked in Studio** with a pretend product (Workspace attribute `RiseTest` = a price, remove it before saving) and pretend receipts: alone on a small phone and with two players. Button, a payment that takes 24 s, the same receipt twice, a payment while standing, a friend who is faster, using a kept one, ending the run, a receipt in the lobby, and no product at all.

**Checked with the real product** and Roblox's test purchase in Studio (it charges nothing): the window shows the price, closing it without buying gives 5 more seconds, buying raises the player with 60 health.

**Not checked:** a purchase with real Robux in the Roblox app, and saving it on Roblox. Studio may not use the saved data of this game, so in the published copy the test purchase could not be saved. The game then keeps the receipt open, as it should, and the run ends.

## A calm screen, phone first (v0.12.0)
The owner found the screen overwhelming, and on a phone it hid the game. The rule now: **show a thing only when it matters, and use a picture instead of words.**

- **Always there:** the day and the time left, health and food, the lantern, the bag, and the hand.
- **Only when needed:** warmth when it is cold, stamina while it is spent, Eat when hungry with food in the bag, Heal when hurt with a bandage, Build with something to place, Map once it is made, the fire's level near the fire, a lost child that can be brought home now.
- **On a phone:** the big round button shows the weapon in hand, and one slot offers the next weapon. One message at a time. No small map (the Map button opens the large one). Friends are listed only when hurt or fallen.
- **On a PC:** pictures with their keys, and K opens the list of controls.
- The bag, craft table, map, building bar, night words, end card and both wagon panels fit a small phone.
- `Screen` (ReplicatedStorage) is the one place that decides what a phone is and how large things are drawn.

**Checked in Studio's device simulator:** Galaxy A16 with simulated taps on every button (two weapons and back, swing, reload, lantern, run, heal, bag, choosing and eating, map open and close, build, wagon size, open the wagon), and pictures of an iPhone 7 (start, end card), an iPad and a PC. Two simulated players on a PC: the friends list and the craft table. 60 frames per second, no script errors.

**Not checked:** a real phone, a real finger on the stick and a button at once, the Eat button outside the bag by tap, gamepad badges, and the friends list on a phone.

## The lobby (v0.11.0)
Players no longer land in a run with strangers. Everyone arrives in a camp on the road to Grimwatch, with a great fire, an inn, a market and the keep on its hill.
Five wagons (ten until v0.15.0) with five seats each stand around the fire, and each wagon is a room.

1. Walk into the ring behind a wagon. The first one on is the host and has 40 s to choose how many play: 1 to 5, and "Friends only" if they like.
2. Others climb on until the seats are taken. A Roblox party of the host counts as friends.
3. The wagon leaves 5 s after it is full, after 60 s (180 s for friends only), or when the host presses "Go now". Alone it leaves after 3 s.
4. The riders go together to a reserved server of the same place. Nobody else can enter it. The first run there waits up to 25 s for riders who load slowly.
5. After a run: stay for the next one, or "Back to the wagons".

If the host gets off, the next rider leads. If Roblox cannot move the riders, they are let off and told so.

**How it works.** One place, two kinds of server. `Mode` decides which one this is: a reserved server is a match, everything else is a lobby.
`Lobby` has the rules, `LobbyBuilder` the camp (it takes the place of the map, only in lobby servers), `Travel` moves players, `LobbyUi` (by Antigravity) is the screen, `LobbyView` moves the wagons.
Numbers are in `Config.Lobby`.

**Checked in Studio** with four simulated players: choosing, wrong sizes refused, a wagon that is full, still choosing or for friends only refuses others, getting off, a new host, only the host can leave or change the size, rolling away, and being let off when the journey fails.
Alone: walking into a ring, falling and coming back, 60 frames per second, and a run in match mode from start to end with the new button.

In Studio with the published place open: a lone rider goes from a wagon to a new server, plays, falls, and comes back to the lobby with the button.

**Not checked:** the journey in the real Roblox app (Studio cannot show that a server is a reserved one, so there the ticket decides), several riders travelling together, phone and gamepad on this screen, more than four players, and a friend getting on a friends-only wagon.

## Real survival (v0.10.0)
The owner found the game boring, too easy at the start, and could not see items, open the bag or eat. Ideas came from Antigravity too, and it wrote the houses and the bag.

**Fixed**
- Items on the ground were small and lay flat in the tall grass. They now float, turn, glow and have a name, and they jump out of whatever dropped them.
- The bag is a real one: slots with pictures, and Eat, Use, Drop and Hold buttons. Tab, I, or the Bag button. The list of players is off, because it uses Tab too.
- Eating was refused above 97 food. Cooked meat can now be eaten from the bag or with Q.
- Days looked grey: the dark ring around the land and the "Retro" tone setting took the light away. Days are bright now, with golden mornings and evenings.
- An opening screen hides the world while it loads.

**Falling.** Nobody comes back on their own, not even at dawn. A friend holds the prompt for 3.5 s and uses a bandage (35 health) or a medkit (85).
When nobody is left standing, the run ends after the 4.6 s scene. Alone, one fall ends the run. The Life Candle (table level 5) still raises everyone, and leaving and coming back does not help.
While they wait, the fallen fly as a spirit up to 150 studs from the body: they keep friends warm, see chests and traps through walls, and point at things.

**Harder**
| | Before | Now |
|---|---|---|
| Food at the start, and lost per second | 100, 0.3 | 70, 0.34 |
| Healing on its own | 1 per second above 50 food | 0.7 above 55 |
| Lantern at the start | full | 45% |
| Blows for a tree with the first axe | 4 | 5 |

- **Cold.** At night away from fire it takes about 45 s to freeze, about 2 minutes with a lantern. A roof, fire, warm food and the Fur Cloak help.
- **Noise.** Chopping, mining, traps and guns gather noise at one place. At 100 a wolf pack comes there.
- **Rain** makes people cold, and powder guns misfire 35% of the time in the open.
- **Running** (Shift) costs stamina.

**The land.** 15 buildings in rings around the keep, in new places every run: cottages, stables, smithies, tollhouses, chapels and barns, with 4 or 5 things to search in each.
Traps: trip wire, iron jaws, rotten floor, falling bell, dust, and rigged chests. All can be seen and disarmed (T). Loose walls hide a better chest. Wolves, bears or raiders live in some of them. A merchant's cart breaks down every fourth morning.

**Weapons.** Steel Axe (level 2), Black Broadaxe (4) and Sunfire Axe (5), Oathbreaker sword (5). Crossbow (2, quiet), Handgonne (3), Blunderbuss (4), Long Musket (5). Powder comes from old houses and raiders.

**Checked in Studio:** bag and eating by mouse, dropping, the four guns against wolves, the wolf pack that noise calls, all five traps, disarming, chests, a barrel, the loose walls, healing with a bandage, 60 frames per second on this PC, crafting ten of the new things, chopping, rain, cold, the scene, a lone fall that ends the run and starts the next.
With two simulated players: a fall, the spirit flying, a friend bringing the other back with a bandage, and both down ending the run.
**Not checked:** a whole run with the new numbers, so difficulty is a guess after the first days; raiders and bears in the houses, shooting the King, using a medkit, the new buttons on a phone, a gamepad, and more than two players.

## Checked in single-player playtests (up to v0.9.2)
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

**Long run.** 100 nights (endless since v0.14.0). Raids on nights 15, 30, 45... Every bed and every rescued child makes one more night pass at each dawn, up to 9 per dawn.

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
Guides describe raids in 99 Nights about every 4 nights. Ours come every 12 since v0.26.0: `Config.RaidEvery`.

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

## No more deadly fog, and a fire that grows (v0.31.0)
- The Gloom is gone: no damage, wall, warnings or tip. The whole map is open up to the grey wall, and the map shows all of it. You can build anywhere inside it.
- `WorldRadius` stays, only for how far out creatures and events appear.
- The Lamplighter's gift is now: the lantern lasts twice as long.
- The fireplace has 6 looks, one for each fire level, and gets bigger (`Beacon.luau`).
- Seen in Studio: no damage far out, fire levels 1, 3 and 6. Not seen: levels 2, 4, 5, a phone, Greek.

## The way home, help button, English first (v0.32.0)
- A column of light stands over the fire (faint by day). At dusk and night, farther than 90 studs, a mark with the distance points to it, at the edge of the screen when it is out of sight. The goal arrow hides meanwhile.
- The "?" button is at the right end of Roblox's top strip, clear of the chat window.
- The game starts in English for everyone. A saved choice of language stays.
