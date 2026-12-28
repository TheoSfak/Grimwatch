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
local SEAR_LONG = clip(9119166424, 0.16, 0.207)
local FIRE_WHOOSH = clip(9114439212, 1.2, 0.365)
local FLAME_LICK = clip(9114463219, 0.38, 0.177)

local SNARL = clip(9120790555, 0.14, 0.179)
local GROWL = clip(9120788137, 0.17, 0.208)

return {
	-- Work
	chop = { Clips = { CHOP }, Loud = 0.2, Length = 1.3 },
	fell = { Clips = { clip(9120799987, 0.45, 0.201) }, Loud = 0.2, Length = 5, Reach = 150 },
	mine = { Clips = { ROCK, ROCK_SCRAPE }, Loud = 0.2, Length = 1.2 },
	forge = { Clips = { ANVIL_LONG }, Loud = 0.17, Length = 1.6 },
	-- The smithy
	pump = { Clips = { WHOOSH }, Loud = 0.12, Speed = 0.6, Length = 0.9, Reach = 55 },
	cast = { Clips = { SEAR_LONG }, Loud = 0.16, Speed = 0.8, Length = 2, Reach = 80, Also = "strike" },
	strike = { Clips = { ANVIL_LONG }, Loud = 0.2, Speed = 1.15, Length = 1.8, Reach = 90 },
	levelBar = { Clips = { BELL }, Loud = 0.12, Speed = 2, Length = 2.4, Reach = 90, Also = "strike" },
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

	-- Shots. No licensed library here has an old gun, so the bang is a crack, a boom and a
	-- rolling echo on top of each other
	gunshot = { Clips = { clip(9120828053, 0, 0.284) }, Loud = 0.42, Speed = 1.7, Length = 0.7, Reach = 260, Also = "gunBoom" },
	gunBoom = { Clips = { THUMP }, Loud = 0.5, Speed = 0.55, Length = 1.3, Reach = 260, Also = "gunEcho" },
	gunEcho = { Clips = { clip(9126100301, 0.33, 0.339) }, Loud = 0.16, Speed = 1.3, Length = 2.6, Reach = 320 },
	bowshot = { Clips = { clip(9114001369, 0.03, 0.196) }, Loud = 0.22, Length = 1, Reach = 110 },
	click = { Clips = { WOOD_TAP }, Loud = 0.1, Speed = 2.4, Length = 0.4, Reach = 40 },

	-- Old houses
	search = { Clips = { clip(9125407239, 0.16, 0.203) }, Loud = 0.08, Length = 0.9, Reach = 50 },
	creak = { Clips = { clip(9120839010, 0.2, 0.06), clip(9120839174, 0.1, 0.027) }, Loud = 0.13, Length = 1.4, Reach = 60 },
	dust = { Clips = { FLAME_LICK }, Loud = 0.14, Speed = 0.7, Length = 1.6, Reach = 60 },
	bellFall = { Clips = { BELL }, Loud = 0.34, Speed = 1.2, Length = 4, Reach = 200, Also = "wallBreak" },

	-- Falling and getting up
	bandage = { Clips = { clip(9113138343, 0.58, 0.142) }, Loud = 0.07, Speed = 0.7, Length = 1.2, Reach = 45 },
	fallen = { Clips = { BELL }, Loud = 0.2, Speed = 0.55, Length = 8, Everywhere = true },
	revive = { Clips = { FIRE_WHOOSH }, Loud = 0.2, Speed = 1.3, Length = 4, Reach = 120, Also = "reviveBell" },
	reviveBell = { Clips = { BELL }, Loud = 0.1, Speed = 1.8, Length = 3, Reach = 120 },
	ping = { Clips = { BELL }, Loud = 0.07, Speed = 2.4, Length = 1.6, Everywhere = true },

	thunder = { Clips = { clip(9120018411, 5.7, 0.04) }, Loud = 0.13, Length = 8, Everywhere = true },

	-- The Beacon
	feed = { Clips = { FLAME_LICK }, Loud = 0.18, Length = 1.3 },
	levelUp = { Clips = { FIRE_WHOOSH }, Loud = 0.28, Speed = 0.9, Length = 7, Everywhere = true },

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

	-- The same shell, far away and soft: the sun goes down
	duskHorn = { Clips = { clip(9113892075, 0.24, 0.413) }, Loud = 0.15, Speed = 0.52, Length = 5.5, Everywhere = true },
	stomach = { Clips = { clip(9119641032, 0, 0.5) }, Loud = 0.3, Length = 3.4, Everywhere = true },

	-- The catacombs
	bossToll = { Clips = { BELL }, Loud = 0.42, Speed = 0.55, Length = 5, Reach = 190 },
	bossSwing = { Clips = { WHOOSH }, Loud = 0.34, Speed = 0.42, Length = 1.3, Reach = 120 },
	bossWake = { Clips = { BELL }, Loud = 0.5, Speed = 0.38, Length = 7, Reach = 260, Also = "slam" },
	bossFall = { Clips = { BELL }, Loud = 0.5, Speed = 0.7, Length = 6, Reach = 260, Also = "wallBreak" },
	wraithBlink = { Clips = { WHOOSH }, Loud = 0.24, Speed = 1.5, Length = 0.7, Reach = 90 },
	wraithDown = { Clips = { WHOOSH }, Loud = 0.28, Speed = 0.5, Length = 1.4, Reach = 100 },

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

	-- The special nights
	redHowl = { Clips = { clip(9120790529, 0.27, 0.449) }, Loud = 0.3, Speed = 0.62, Length = 5, Everywhere = true, Also = "pack" },
	kingDoom = { Clips = { BELL }, Loud = 0.3, Speed = 0.4, Length = 8, Everywhere = true, Also = "kingArrive" },
	longToll = { Clips = { BELL }, Loud = 0.26, Speed = 0.5, Length = 7, Everywhere = true, Again = 3.4 },
	graveRise = { Clips = { ROCK_SCRAPE }, Loud = 0.2, Speed = 0.75, Length = 1.5, Reach = 110 },
	alphaFalls = { Clips = { clip(9113952462, 0.58, 0.071) }, Loud = 0.3, Speed = 0.5, Length = 4, Everywhere = true, Also = "milestone" },
	crownBreak = { Clips = { BELL }, Loud = 0.3, Speed = 1.5, Length = 5, Everywhere = true, Also = "milestone" },

	-- The surprises. The false dawn begins like the true one, and then it breaks
	falseDawn = { Clips = { BELL }, Loud = 0.08, Speed = 1.35, Length = 4.4, Everywhere = true },
	sunDies = { Clips = { BELL }, Loud = 0.32, Speed = 0.45, Length = 6, Everywhere = true, Also = "sunCracks" },
	sunCracks = { Clips = { ROCK }, Loud = 0.3, Speed = 0.5, Length = 2, Everywhere = true },
	knock = { Clips = { WOOD_THUD }, Loud = 0.24, Speed = 1.1, Length = 0.7, Reach = 260, Again = 0.45 },
	strangerCough = { Clips = { GROWL }, Loud = 0.13, Speed = 1.75, Length = 0.32, Reach = 45, Again = 0.42 },
	strangerClink = { Clips = { clip(9113759325, 0.7, 0.255), clip(9113759184, 0.3, 0.119) }, Loud = 0.11, Speed = 1.15, Length = 0.7, Reach = 45 },
	hoodOff = { Clips = { WHOOSH }, Loud = 0.3, Speed = 0.7, Length = 1, Reach = 160, Also = "bossWake" },
	echoCall = { Clips = { BELL }, Loud = 0.1, Speed = 1.7, Length = 4, Everywhere = true, Again = 1.6 },
	echoWake = { Clips = { WHOOSH }, Loud = 0.34, Speed = 0.45, Length = 1.6, Reach = 200, Also = "crownBreak" },
	echoRest = { Clips = { BELL }, Loud = 0.16, Speed = 2, Length = 3.4, Reach = 160, Also = "revive" },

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

	-- Goblins are the same throats, squeezed high. Orcs are the same, deep down
	goblinChatter = { Clips = { GROWL, clip(9120788992, 0.15, 0.203) }, Loud = 0.09, Speed = 2.3, Length = 0.9, Reach = 70 },
	goblinSnarl = { Clips = { SNARL, clip(9120790847, 0.72, 0.159) }, Loud = 0.14, Speed = 1.9, Length = 0.6, Reach = 75 },
	goblinLaugh = { Clips = { GROWL }, Loud = 0.17, Speed = 2.6, Length = 1.1, Reach = 190, Again = 0.7 },
	goblinDown = { Clips = { SNARL }, Loud = 0.17, Speed = 2.4, Length = 0.6, Reach = 90 },
	orcGrunt = { Clips = { GROWL, clip(9120788662, 0.33, 0.164) }, Loud = 0.2, Speed = 0.6, Length = 2.2, Reach = 100 },
	orcSwing = { Clips = { SNARL }, Loud = 0.22, Speed = 0.55, Length = 1.4, Reach = 100 },
	orcRage = { Clips = { clip(9120791340, 1.42, 0.16) }, Loud = 0.34, Speed = 0.5, Length = 2, Reach = 170 },
	orcDown = { Clips = { SNARL }, Loud = 0.2, Speed = 0.45, Length = 1.8, Reach = 120, Also = "slam" },
	orcStep = { Clips = { THUMP }, Loud = 0.12, Speed = 0.7, Length = 0.7, Reach = 80 },
	slam = { Clips = { THUMP }, Loud = 0.4, Speed = 0.5, Length = 1.4, Reach = 130 },

	-- A boar grunts short and deep. A spider hisses, which is a drop on hot iron
	boarGrunt = { Clips = { GROWL, clip(9120788992, 0.15, 0.203) }, Loud = 0.17, Speed = 1.35, Length = 0.7, Reach = 90 },
	boarScrape = { Clips = { ROCK_SCRAPE }, Loud = 0.28, Speed = 1.1, Length = 0.8, Reach = 110, Again = 0.42, Also = "boarGrunt" },
	boarCharge = { Clips = { SNARL }, Loud = 0.3, Speed = 0.8, Length = 1.2, Reach = 120 },
	boarCrash = { Clips = { WOOD_THUD }, Loud = 0.36, Speed = 0.7, Length = 1.2, Reach = 120, Also = "chop" },
	boarDown = { Clips = { SNARL }, Loud = 0.2, Speed = 0.7, Length = 1.1, Reach = 100 },
	spiderHiss = { Clips = { SEAR_LONG }, Loud = 0.13, Speed = 1.7, Length = 0.8, Reach = 85 },
	spiderSpit = { Clips = { SEAR_LONG }, Loud = 0.24, Speed = 1.3, Length = 0.7, Reach = 110 },
	spiderDown = { Clips = { SEAR_LONG }, Loud = 0.2, Speed = 0.8, Length = 1.3, Reach = 100 },
	webSpit = { Clips = { WHOOSH }, Loud = 0.2, Speed = 1.7, Length = 0.5, Reach = 100 },
	webHit = { Clips = { WHOOSH }, Loud = 0.2, Speed = 0.8, Length = 0.6, Reach = 70 },
	webCut = { Clips = { WHOOSH }, Loud = 0.16, Speed = 2, Length = 0.4, Reach = 70 },
	-- A rook caws like a very small, angry wolf. A gargoyle grinds
	rookCaw = { Clips = { SNARL, clip(9120790847, 0.72, 0.159) }, Loud = 0.18, Speed = 2.7, Length = 0.35, Reach = 130, Again = 0.32 },
	rookCry = { Clips = { SNARL }, Loud = 0.32, Speed = 2.1, Length = 0.9, Reach = 160, Also = "webSpit" },
	rookFall = { Clips = { SNARL }, Loud = 0.24, Speed = 1.8, Length = 0.8, Reach = 120, Also = "rookLand" },
	rookLand = { Clips = { THUMP }, Loud = 0.24, Speed = 1.1, Length = 0.8, Reach = 90 },
	rookDown = { Clips = { SNARL }, Loud = 0.22, Speed = 1.6, Length = 1, Reach = 110, Also = "rookLand" },
	emberDrop = { Clips = { WHOOSH }, Loud = 0.24, Speed = 0.7, Length = 0.8, Reach = 110 },
	emberFire = { Clips = { FIRE_WHOOSH }, Loud = 0.26, Speed = 1.5, Length = 3, Reach = 100 },
	burnt = { Clips = { SEAR_LONG }, Loud = 0.26, Speed = 1.4, Length = 0.5, Reach = 60 },
	stoneGrowl = { Clips = { ROCK_SCRAPE }, Loud = 0.18, Speed = 0.6, Length = 1.3, Reach = 90, Also = "orcGrunt" },
	stoneWarn = { Clips = { ROCK_SCRAPE }, Loud = 0.32, Speed = 0.8, Length = 1.1, Reach = 120 },
	stoneSlam = { Clips = { ROCK }, Loud = 0.34, Speed = 0.6, Length = 1.6, Reach = 150, Also = "slam" },
	stoneChip = { Clips = { ROCK }, Loud = 0.22, Speed = 1.5, Length = 0.6, Reach = 80 },
	stoneDown = { Clips = { ROCK }, Loud = 0.34, Speed = 0.5, Length = 2, Reach = 130, Also = "slam" },
	venom = { Clips = { SEAR_LONG }, Loud = 0.22, Speed = 0.9, Length = 1.4, Reach = 60 },

	-- Things people build
	-- Walls that grind over the ground to their new place
	ringMove = { Clips = { ROCK_SCRAPE }, Loud = 0.24, Speed = 0.45, Length = 2.6, Everywhere = true, Again = 1.5, Also = "slam" },
	ballista = { Clips = { clip(9114001369, 0.03, 0.196) }, Loud = 0.34, Speed = 0.6, Length = 1.4, Reach = 190, Also = "place" },
	warHorn = { Clips = { clip(9113892075, 0.24, 0.413) }, Loud = 0.3, Speed = 0.95, Length = 3, Reach = 300 },
	zap = { Clips = { clip(9120828053, 0, 0.284) }, Loud = 0.3, Speed = 2.3, Length = 0.6, Reach = 170, Also = "zapTail" },
	zapTail = { Clips = { SEAR_LONG }, Loud = 0.12, Speed = 2, Length = 0.6, Reach = 90 },
	spring = { Clips = { WOOD_THUD }, Loud = 0.2, Speed = 1.7, Length = 0.6, Reach = 80, Also = "pump" },
	toast = { Clips = { BELL }, Loud = 0.12, Speed = 2.6, Length = 1.6, Reach = 70 },
	-- While the Gloom takes your health, every two seconds, and once softly when you come close
	gloomHurt = { Clips = { BELL }, Loud = 0.17, Speed = 0.8, Length = 1.7, Everywhere = true, Also = "gloomHit" },
	gloomHit = { Clips = { THUMP }, Loud = 0.2, Speed = 0.7, Length = 1, Everywhere = true },
	gloomNear = { Clips = { BELL }, Loud = 0.08, Speed = 0.65, Length = 3, Everywhere = true },
	alarm = { Clips = { BELL }, Loud = 0.24, Speed = 1.9, Length = 2.2, Everywhere = true, Again = 0.5 },
	smokePot = { Clips = { FLAME_LICK }, Loud = 0.2, Speed = 0.6, Length = 2, Reach = 80 },
	fuse = { Clips = { SEAR_LONG }, Loud = 0.2, Speed = 1.4, Length = 3, Reach = 90 },
	blast = { Clips = { clip(9120828053, 0, 0.284) }, Loud = 0.5, Speed = 0.8, Length = 1.4, Reach = 320, Also = "gunBoom" },
	banner = { Clips = { FIRE_WHOOSH }, Loud = 0.26, Speed = 1.1, Length = 5, Reach = 200, Also = "reviveBell" },
	milestone = { Clips = { FIRE_WHOOSH }, Loud = 0.28, Speed = 0.8, Length = 7, Everywhere = true, Also = "dawn" },

	-- Far away at night
	owl = { Clips = { clip(9117181540, 0.2, 0.117), clip(9117181035, 0.44, 0.111) }, Loud = 0.1, Length = 6, Reach = 190 },
	howl = { Clips = { clip(9120790529, 0.27, 0.449) }, Loud = 0.14, Length = 3.2, Reach = 260 },

	-- Loops. Level here is the average, because these never stop
	DayLoop = { Clips = { clip(9112749254, 0, 0.002) }, Loud = 0.012 },
	NightLoop = { Clips = { clip(9114057104, 0, 0.005) }, Loud = 0.016, Speed = 0.7 },
	RainLoop = { Clips = { clip(9112856553, 0.3, 0.012) }, Loud = 0.035 },
	-- Played by Sound objects at the stage in the lobby and in the music box
	lobbyDance = { Clips = { clip(1839906422, 0, 0.1) }, Loud = 0.32 },
	musicBox = { Clips = { clip(9043210085, 0, 0.1) }, Loud = 0.5, Speed = 1.12 },
	HuntLoop = { Clips = { clip(1843866957, 0, 0.119) }, Loud = 0.06 },
	FireLoop = { Clips = { clip(90958708122471, 0, 0.017) }, Loud = 0.045, Reach = 75 },
	SmallFire = { Share = 0.4, Reach = 26 }, -- torches and hearths, fed by FireLoop
	KingLoop = { Clips = { clip(9112863181, 0, 0.131) }, Loud = 0.09, Speed = 0.8, Reach = 120 },
}
