You review Luau code of a Roblox co-op survival game (medieval, keep with a fire, endless nights). Do not write files. Answer in short points only.

New: every 50th night is special. 50 = Blood Moon (waves of beasts, then the boss RedAlpha), 100 = King's Night (the Hollow King walks into the light, can only be hurt well while a lantern stuns him), 150 = Long Night (cold inside the light too, undead climb out), then the three again.

Find REAL defects only: a crash (nil), a state that is never reset, a night that never ends or ends wrongly, an exploit or a way to skip the night, wrong numbers for 1 to 5 players, a player who dies unfairly, a leak. For each: file, function, how it happens, the smallest fix (code). Then at most 5 notes on balance or feel, with numbers. No praise, no style remarks. If you are not sure that a function you do not see behaves badly, say so.

Facts: State.mods is reset to 1 for every new run. Main calls Specials.reset() and King.newRun() at the start of each run. `runPhase` calls the step function every 0.2 s and ends the phase when it returns true or the time is up. Enemies with Raid = true hunt the nearest person, break walls, and are all removed at dawn by endRaid. State.playing() lists everyone in the run, State.alivePlayers() those who stand.

