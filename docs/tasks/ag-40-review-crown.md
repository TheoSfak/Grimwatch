# Review: the Broken Crown (v0.29.0)

You are a careful Roblox Luau reviewer. Below is new server code for a co-op survival game. Every run looks for one
shard of a crown ("aim"). A run is a loop of day() and night() phases in Main; every 0.2 s all modules step.
Catacombs and the King's Hall both float at y > 900 ("Below"). Up to 5 players. `State.isAlive(player)` = stands,
not downed. `Enemies.spawnHunter` returns nil when there are too many.

Find REAL bugs only: crashes on nil, states that can never be left, a shard that can be lost or won wrongly, two
events that break each other (raid + blood moon + hall fight + crypt collapse + the run ending + a player who leaves,
is downed, joins late), timers that survive into the next run, players stuck in the hall, exploits.
For each: file and function, what exactly happens, step by step, and the smallest fix as a code snippet.
Then list at most 5 balance worries with numbers. No praise, no style remarks. At most 900 words. Do not use tools.
