# New player audit

27 December 2026, version 0.22.0. No game change was made. This report is for deciding what goes into the next update.

**Afterwards:** package A was chosen and built, see [v0.23.0](04-status.md). Packages B and C followed in v0.24.0. The four badges came with v0.24.1. Automatic translation still needs a yes, since it is switched on in the Creator Hub.

## The answer in short

The game looks good, runs cleanly and has a lot in it. **The problem is the first four minutes: the game never says what to do, and it kills a beginner who did nothing wrong.**

- The first message comes after **2 minutes**. It says "Return to the Beacon", and nothing has explained what the Beacon is.
- A player who finds no food starves in the middle of the first night and falls after **4 min 16 s**.
- With 6 logs in the bag, the craft table says **"The stockpile is empty"** and "Log 0/6". It looks broken.
- The end card gives no reason, no advice and no "Play again" button.

Nights 10 and later need no change for this. The recommendation is **package A** below: it makes the start clear without making the game soft.

## How it was checked

| What | How |
|---|---|
| A lost beginner | A full run on PC pressing nothing, recorded every 10 seconds until the end |
| An eager beginner | Day 1 on PC: chop, carry, craft table, fire, berries, one wolf, dusk. A helper script played it, so real people are slower |
| A small phone | Lobby, start of the run, craft table and fire level 2 on a simulated iPhone 7. For the fire level I handed myself the logs |
| The rules | All balance numbers and every message in the code |
| Antigravity | Four separate jobs: screens, gameplay, design of the first ten minutes, and a hard review of this plan |
| Outside | Roblox's own guides for new players, and guides for 99 Nights |

**What this cannot tell:** no real newcomer was watched. The game has 36 visits so far, too few for statistics, and it does not record where people leave. Two or three friends who never played would be worth more than another audit.

## A beginner's first run, minute by minute

| Time | What happens | What the game says |
|---|---|---|
| 0:00 | Stands in the keep: fire, bell, smithy, table, crates | Nothing |
| 0:44 | Food drops under 55. Health no longer comes back | Nothing |
| 2:00 | One minute to night. The sky is still bright blue | "Dusk is near. Return to the Beacon" |
| 2:15 | Food under 25 | The bar turns red, no words |
| 3:00 | Night. The ring of light on the ground looks great | "Stay in the light." |
| 3:27 | Food is 0. Health drops 2 per second | "You are starving! Eat something" |
| 4:15 | Dawn | "The keep still stands" |
| 4:16 | **Falls, with the sun up** | "The watch has fallen" |

The trap is in the middle: at 3:27 the game says *eat*, but the only advice so far was *stay in the light*, and there is no food in the light. The nearest berries were about 70 studs from the fire, five seconds of walking, in the dark.

![A beginner starving in the first night](images/audit/night-starving.jpg)

Someone who knows what to do has a good first day: fire level 2 after about 95 seconds, fed with berries before 2 minutes. **The first day is not too hard. It is unexplained.**

## What works. Keep it

- The look of the keep, the opening card, and the ring of light at night.
- The clean screen on the phone: few buttons, and all of them big enough for a finger.
- Big logs with names. One press picks up the whole pile.
- Food and bandage buttons appear only when needed.
- The wagon panel ("How many ride with you?") is clear on PC.
- The first wolf: it cost about 30 of 100 health. Scary, but winnable.

## Findings, worst first

**Weight:** 5 = many will leave here, 1 = small. **Work:** S small, M medium, L large.

| # | Problem | Weight | Work |
|---|---|---|---|
| 1 | No goal and no first step anywhere in a run | 5 | M |
| 2 | Starving in the first night with no early warning and no food near the light | 5 | S |
| 3 | The craft table ignores what is in your bag | 5 | S |
| 4 | The end card teaches nothing and has no "Play again" | 4 | M |
| 5 | Fire level 2 shows five things at once, with a choice panel in the middle and a 20 second clock | 4 | S |
| 6 | "Beacon", "Gloom", "Vow", "Oathbroken" are used before they are explained | 4 | S |
| 7 | Nothing measures where newcomers leave | 4 | S |
| 8 | Feeding the fire takes every log and all coal, also the wood saved for the table | 3 | S |
| 9 | Two trees give 72 of the 80 fuel for level 2 | 3 | S |
| 10 | Lobby: log benches grab people who walk into them (3 of my 4 walks to a wagon) | 3 | S |
| 11 | Lobby: from the start point the wagons are hidden behind the fire and the notice board. On the phone I could not see one | 3 | S |
| 12 | The sky darkens only in the last seconds, so the dusk warning looks wrong | 3 | S |
| 13 | On the phone the craft table shows about one and a half recipes at a time, out of about 80 | 3 | M |
| 14 | The lost child is a red circle with a "W" and a number | 3 | S |
| 15 | Keep buildings have no names until you stand beside them | 2 | S |
| 16 | Nothing stays with you after a run, except the lobby boards | 3 | L |
| 17 | English only, with small text (11 to 12) in several places | 3 | M |
| 18 | Loot names overlap ("RPeltMeat"), and berry bushes are blue and green balls without visible red berries | 1 | S |

**Finding 3.** The bag shows 7/8, with 6 logs in it:

![Craft table with logs in the bag](images/audit/craft-table.jpg)

**Finding 5.** The first big success, on PC:

![Fire level 2](images/audit/fire-level-2.jpg)

**Finding 4.** The end card. The only button leads out:

![End card](images/audit/end-card.jpg)

**Finding 10.** Seated by a bench on the way to the wagons:

![Lobby bench](images/audit/lobby-bench.jpg)

## Package A: "The first night" (recommended for the next update)

It solves findings 1 to 12 and 14.

1. **One goal line under the clock, for newcomers only.** One line at a time, with a small gold arrow over the right thing in the world:
   *Chop a tree → Feed the fire → Pick berries → Craft the map → Be in the light by night.*
   It moves on by itself when the step is done, also when a friend does it. It ends after the first night survived and never comes back. Players who know the game do not see it.
2. **Food you can find.** Food still starts at 70. Two berry bushes grow just outside the first ring of light, and a sound with a short message comes at 45 and at 20.
3. **The craft table counts your bag too.** Your own bag first, then the stockpile. Never a friend's bag.
4. **The fire takes one log per press.** Hold to keep feeding.
5. **Fire level 2 needs 72 fuel, not 80:** two trees. All later levels stay as they are.
6. **One thing at a time at level 2.** The message first, then the lost child. The vow is offered at the first dawn, without a hurry.
7. **Plain words.** "The fire" instead of "the Beacon" in every message. "The Gloom" is called "deadly fog" the first time.
8. **An end card that helps.** What ended the run, one matching tip, how close you were ("Fire II, 60 of 72"), a big **Play again** and a small "Back to the wagons". Alone it starts at once. With friends it starts after 10 seconds with everyone who pressed it.
9. **A real dusk.** The sky darkens over the last 40 seconds and a horn sounds.
10. **A faster lobby.** Benches seat you only when you press a button, the start point faces the wagons, and a **Play** button walks you to a free one.
11. **A child's face instead of the "W".**
12. **Measuring.** The game reports anonymous steps to your Roblox dashboard: arrived, boarded, first tree, first feeding, first food, first night, second run. After that we know instead of guessing.

## Package B: "Clear at a glance" (the update after)

- Craft table: what you can make now comes first, then tabs (Tools, Base, Defence, Armour).
- Picture tips the first time you meet something: raw meat, lantern, wolf, deadly fog, a fallen friend.
- Names over the keep buildings when you come near.
- A small "?" book with everything you have already met, on PC and phone.
- Larger small text, loot names that do not overlap, red berries on the bushes.

## Package C: "A reason to come back" (later)

- Badges: first night, fire level 3, first child, first raid.
- Personal best on the end card and in the lobby.
- Marks on the cloak or lantern for what you achieved. Only for looks, no extra strength.
- Greek and other languages.

## What I would not add

- A long tutorial that must be finished. Roblox advises against it, and players who know 99 Nights would leave.
- A free revive, or a first night in which nothing can hurt you. It breaks the feeling you asked for.
- A light trail on the ground. Antigravity first proposed it and then argued against it: it spoils the dark forest and leads people past wolves. An arrow over the target is enough.
- Coins or a shop now. First people must survive the first night.

## Where Antigravity and I disagreed

| Question | Options | My choice |
|---|---|---|
| Food at the start | 100 instead of 70, or stay at 70 with food nearby and earlier warnings | **Stay at 70.** The start stays tense, but fair |
| The first day | 240 seconds instead of 180 | **Stay at 180.** The time is enough once you know what to do |
| Wolves at fire level 1 | Weaker and fewer | **Unchanged.** One wolf was fair in the test |
| Goal line | None, or one line for newcomers | **One line.** The first two minutes are silent today |

## Decisions for you

1. **Package A as it is, or without some points?** Recommended: all of it.
2. **Food at the start:** 70 with berries nearby (recommended), or 100?
3. **Goal line:** only for newcomers (recommended), or for everyone on day 1?
4. **The vow:** at the first dawn (recommended), or remove it?
5. **Test before publishing:** can two or three people who never played try it while you watch, without helping them?

## Sources

- Roblox: [Onboarding](https://create.roblox.com/docs/en-us/production/game-design/onboarding), [Onboarding techniques](https://create.roblox.com/docs/en-us/production/game-design/onboarding-techniques), [Retention](https://create.roblox.com/docs/en-us/production/analytics/retention), [Funnel events](https://create.roblox.com/docs/en-us/production/analytics/funnel-events). They advise teaching the basic loop, reaching the fun within 5 minutes, showing instead of writing, and tips at the moment they are needed.
- 99 Nights: [The Click, beginner's guide](https://www.theclick.gg/99-nights-in-the-forest-beginners-guide/). It tells beginners to bring nearby logs to the campfire first and to carry something to eat, and names ignored hunger as a common mistake. I found no reliable source on whether 99 Nights itself has a tutorial.
