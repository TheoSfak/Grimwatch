-- Free Creator Store sounds from licensed libraries only (Pro Sound Effects, APM).
-- Do not add clips ripped from other games. Names match the Fx events.
-- Still wanted: fire crackle loop, wolf growl, war horn, footsteps for the King.

local WOOD = "rbxassetid://9120950231"
local ANVIL = "rbxassetid://9113447467"
local ANVIL_LONG = "rbxassetid://9113445305"
local BELL = "rbxassetid://1835336539"
local THUMP = "rbxassetid://9119330371"
local WHOOSH = "rbxassetid://9119462099"

return {
	chop = { Asset = WOOD, Volume = 0.8, Speed = 1.25, Length = 2 },
	place = { Asset = WOOD, Volume = 0.8, Speed = 0.9, Length = 2 },
	pickup = { Asset = WOOD, Volume = 0.25, Speed = 1.9, Length = 2 },
	chest = { Asset = WOOD, Volume = 0.6, Speed = 0.7, Length = 2 },
	fell = { Asset = "rbxassetid://9120799987", Volume = 0.6, Length = 3 },
	mine = { Asset = ANVIL, Volume = 0.35, Speed = 1.3, Length = 2 },
	forge = { Asset = ANVIL_LONG, Volume = 0.6, Length = 3 },
	hit = { Asset = THUMP, Volume = 0.8, Speed = 1.2, Length = 2 },
	hurt = { Asset = THUMP, Volume = 1, Speed = 0.8, Length = 2 },
	enemyDown = { Asset = THUMP, Volume = 0.8, Speed = 0.6, Length = 2 },
	beaconHit = { Asset = THUMP, Volume = 1, Speed = 0.7, Length = 2 },
	feed = { Asset = WHOOSH, Volume = 0.4, Speed = 1.8, Length = 1.6 },
	levelUp = { Asset = WHOOSH, Volume = 0.6, Speed = 1.1, Length = 4, Everywhere = true },
	stagger = { Asset = WHOOSH, Volume = 0.8, Speed = 2.2, Length = 2 },
	kingArrive = { Asset = WHOOSH, Volume = 0.6, Speed = 0.5, Length = 6, Everywhere = true },
	kingLeave = { Asset = WHOOSH, Volume = 0.4, Speed = 0.7, Length = 4 },
	beaconOut = { Asset = BELL, Volume = 0.6, Speed = 0.6, Length = 6, Everywhere = true },
	bell = { Asset = BELL, Volume = 0.8, Length = 8, Everywhere = true },
	horn = { Asset = BELL, Volume = 0.7, Speed = 1.5, Length = 5, Everywhere = true },
	nightfall = { Asset = BELL, Volume = 0.45, Speed = 0.75, Length = 7, Everywhere = true },

	DayLoop = { Asset = "rbxassetid://9112749254", Volume = 0.25 },
	NightLoop = { Asset = "rbxassetid://9114057104", Volume = 0.35, Speed = 0.7 },
	HuntLoop = { Asset = "rbxassetid://1843866957", Volume = 0.5 },
}
