-- Free Creator Store sounds from licensed libraries only (Pro Sound Effects, APM,
-- and the official DistroKid account). Do not add clips ripped from other games.
--
-- clip(id, start, level): start skips the silence at the front of the file, level is
-- its loudest measured moment (RMS at volume 1). Volume = Loud / level, so Loud can be
-- compared between sounds: 0.05 is soft, 0.15 is clear, 0.3 is alarming.
--
-- Reach: distance in studs where the sound is gone. Everywhere: same volume for all.
-- Also: another sound played with it. Again: play it once more after this many seconds.

local function clip(id, start, level)
	return { Asset = "rbxassetid://" .. id, Start = start, Level = level }
end

local WOOD_TAP = clip(9120950231, 0.07, 0.082)
local CHOP = clip(9120808574, 0, 0.205)
local WOOD_THUD = clip(9113225986, 0.04, 0.47)
local ROCK = clip(9125869797, 0, 0.16)
local ROCK_SCRAPE = clip(9118617342, 0.07, 0.826)
local ANVIL_LONG = clip(9113445305, 0, 0.216)
local BELL = clip(1835336539, 0.15, 0.206)
local THUMP = clip(9119330371, 0.19, 0.374)
local WHOOSH = clip(9120742716, 0.07, 0.379)
local SEAR = clip(9119165650, 0.18, 0.22)
local SEAR_LONG = clip(9119166424, 0.16, 0.207)
local FIRE_WHOOSH = clip(9114439212, 1.2, 0.365)
local FLAME_LICK = clip(9114463219, 0.38, 0.177)

return {
	-- Work
	chop = { Clips = { CHOP }, Loud = 0.2, Length = 1.3 },
	fell = { Clips = { clip(9120799987, 0.45, 0.201) }, Loud = 0.2, Length = 5, Reach = 150 },
	mine = { Clips = { ROCK, ROCK_SCRAPE }, Loud = 0.2, Length = 1.2 },
	forge = { Clips = { ANVIL_LONG }, Loud = 0.17, Length = 1.6 },
	place = { Clips = { WOOD_THUD }, Loud = 0.18, Length = 1 },
	pickup = { Clips = { WOOD_TAP }, Loud = 0.08, Speed = 1.7, Length = 0.6, Reach = 60 },
	chest = { Clips = { clip(9126263691, 0.12, 0.04) }, Loud = 0.13, Length = 1.9, Reach = 70 },
	cook = { Clips = { SEAR_LONG }, Loud = 0.12, Speed = 0.9, Length = 1.9, Reach = 60 },
	eat = { Clips = { clip(9113138343, 0.58, 0.142) }, Loud = 0.12, Length = 1.1, Reach = 45 },
	swing = { Clips = { WHOOSH }, Loud = 0.08, Speed = 1.15, Length = 0.6, Reach = 45 },

	-- Fighting
	hit = { Clips = { THUMP }, Loud = 0.2, Speed = 1.2, Length = 0.8 },
	hitMetal = {
		Clips = { clip(9119747138, 0.04, 0.406), clip(9119747120, 0, 0.371), clip(9119747163, 0.04, 0.31) },
		Loud = 0.2,
		Length = 1.3,
	},
	hurt = { Clips = { THUMP }, Loud = 0.28, Speed = 0.8, Length = 1 },
	wolfDown = { Clips = { clip(9113952462, 0.58, 0.071) }, Loud = 0.14, Length = 2.1 },
	raiderDown = {
		Clips = { clip(9113157634, 0.64, 0.513), clip(9113157625, 0.27, 0.299) },
		Loud = 0.24,
		Length = 1.6,
	},
	wallBreak = { Clips = { clip(9120828053, 0, 0.284) }, Loud = 0.26, Length = 1.5, Reach = 150 },

	-- The Beacon
	feed = { Clips = { FLAME_LICK }, Loud = 0.18, Length = 1.3 },
	levelUp = { Clips = { FIRE_WHOOSH }, Loud = 0.28, Speed = 0.9, Length = 7, Everywhere = true },
	beaconHit = { Clips = { SEAR }, Loud = 0.2, Speed = 0.85, Length = 1.3, Reach = 170 },
	beaconOut = { Clips = { BELL }, Loud = 0.15, Speed = 0.6, Length = 7, Everywhere = true, Also = "quench" },
	quench = { Clips = { SEAR_LONG }, Loud = 0.22, Speed = 0.6, Length = 2.6, Everywhere = true },

	-- Time and warnings
	bell = { Clips = { BELL }, Loud = 0.2, Length = 6, Everywhere = true },
	dawn = { Clips = { BELL }, Loud = 0.08, Speed = 1.35, Length = 4.4, Everywhere = true },
	nightfall = { Clips = { BELL }, Loud = 0.1, Speed = 0.75, Length = 7.5, Everywhere = true, Also = "pack" },
	pack = { Clips = { clip(9120789309, 0, 0.356) }, Loud = 0.05, Length = 7.8, Everywhere = true },
	-- An old conch shell, pitched down
	horn = {
		Clips = { clip(9113892075, 0.24, 0.413) },
		Loud = 0.26,
		Speed = 0.7,
		Length = 4.4,
		Again = 4.6,
		Everywhere = true,
	},

	-- The King
	kingArrive = { Clips = { clip(9114353535, 0, 0.243) }, Loud = 0.2, Length = 9, Everywhere = true },
	kingLeave = { Clips = { clip(9114573103, 2.95, 0.026) }, Loud = 0.1, Length = 4, Reach = 260 },
	kingSwing = { Clips = { WHOOSH }, Loud = 0.22, Speed = 0.6, Length = 0.8, Reach = 90 },
	kingMail = {
		Clips = { clip(9113759325, 0.7, 0.255), clip(9113759184, 0.3, 0.119) },
		Loud = 0.1,
		Speed = 0.8,
		Length = 1.3,
		Reach = 90,
	},
	stagger = { Clips = { clip(9113985604, 0.06, 0.141) }, Loud = 0.3, Speed = 0.9, Length = 3.6, Reach = 260 },

	-- Creatures
	wolfGrowl = {
		Clips = { clip(9120788137, 0.17, 0.208), clip(9120788662, 0.33, 0.164), clip(9120788992, 0.15, 0.203) },
		Loud = 0.17,
		Length = 2.8,
		Reach = 95,
	},
	wolfSnarl = {
		Clips = { clip(9120790555, 0.14, 0.179), clip(9120790847, 0.72, 0.159), clip(9120791340, 1.42, 0.16) },
		Loud = 0.22,
		Length = 1.3,
		Reach = 95,
	},
	raiderStep = {
		Clips = { clip(9113759326, 0.18, 0.061), clip(9113759010, 0.44, 0.068), clip(9113759193, 0.1, 0.155) },
		Loud = 0.09,
		Length = 0.9,
		Reach = 75,
	},

	-- Far away at night
	owl = { Clips = { clip(9117181540, 0.2, 0.117), clip(9117181035, 0.44, 0.111) }, Loud = 0.1, Length = 6, Reach = 190 },
	howl = { Clips = { clip(9120790529, 0.27, 0.449) }, Loud = 0.14, Length = 3.2, Reach = 260 },

	-- Loops. Level here is the average, because these never stop
	DayLoop = { Clips = { clip(9112749254, 0, 0.002) }, Loud = 0.012 },
	NightLoop = { Clips = { clip(9114057104, 0, 0.005) }, Loud = 0.016, Speed = 0.7 },
	HuntLoop = { Clips = { clip(1843866957, 0, 0.119) }, Loud = 0.06 },
	FireLoop = { Clips = { clip(90958708122471, 0, 0.017) }, Loud = 0.045, Reach = 75 },
	SmallFire = { Share = 0.4, Reach = 26 }, -- torches and hearths, fed by FireLoop
	KingLoop = { Clips = { clip(9112863181, 0, 0.131) }, Loud = 0.09, Speed = 0.8, Reach = 120 },
}
