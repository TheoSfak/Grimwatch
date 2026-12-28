--!strict
-- Every balance number lives here. Change values here, not inside the systems.

local Config = {}

-- A run has no last night. It goes on until nobody stands
-- After every so many nights everything that hunts gets a little stronger, and the keep gets a reward
Config.Harder = { Every = 50, Health = 0.3, Damage = 0.12, Reward = { Sigil = 2, Powder = 3, Medkit = 1 } }
-- Every 50th night is a special one. The nights before never jump over it.
-- Waves: At = seconds after nightfall, then how many of each kind for one person and for every friend
Config.Special = {
	Every = 50,
	Order = { "Blood", "King", "Long" },
	Sequence = { "RedAlpha", "Sentinel", "Oathbroken", "Bear", "Wraith", "Wolf", "Goblin", "Swarmer" }, -- in this order they come
	Most = 24, -- never more of them at once
	Calm = 7, -- seconds from the fall of the leader to dawn
	Kinds = {
		Blood = {
			Title = "The Blood Moon",
			Line = "Bring down the Red Alpha",
			Boss = "The Red Alpha",
			Morning = "Tonight the moon turns red. Mend your walls and set traps",
			Dusk = "The moon turns red. Beasts no longer fear the fire",
			Sound = "redHowl",
			Seconds = 100,
			Tough = 1.25, -- health of all the others
			PerFriend = 0.45, -- so much more health the Alpha has for every friend
			Hurry = 1.15, -- the pack is this much faster while it lives
			Mod = { "Beast", 1.15 }, -- blows on beasts, for the rest of the run
			Waves = {
				{ At = 5, Wolf = { 5, 2 }, Bear = { 1, 0.5 } },
				{ At = 28, Wolf = { 7, 2 }, Bear = { 2, 0.5 } },
				{ At = 52, RedAlpha = { 1, 0 }, Wolf = { 6, 2 } },
			},
		},
		King = {
			Title = "The King's Night",
			Line = "Stop him with your lantern, then strike",
			Boss = "The Hollow King",
			Morning = "Tonight the Hollow King walks into the light. Fill your lanterns",
			Dusk = "He is near. Only a lantern, a big gun or a keg stops him",
			Sound = "kingDoom",
			Seconds = 130,
			Health = { 3500, 2200 },
			Weak = 5, -- seconds he kneels
			Immune = 6, -- seconds after that in which nothing stops him
			Chip = 0.15, -- share of a blow that counts while he stands
			Rest = 15, -- nights he stays away when he is beaten
			Mod = { "Stagger", 1.4 }, -- how long he is stunned on other nights
			Tough = 1,
			Waves = { { At = 9, Oathbroken = { 1, 1 } } },
			Half = { Oathbroken = { 1, 1 }, Goblin = { 2, 1 } }, -- when half of his health is gone
		},
		Long = {
			Title = "The Long Night",
			Line = "Stay close to the fire until dawn",
			Morning = "Tonight is the Long Night. Build braziers and keep bandages",
			Dusk = "Frost creeps into the light. Only near a fire it stays warm",
			Sound = "longToll",
			Seconds = 155,
			Warm = 34, -- the big fire warms only this far
			Cold = 3.4, -- per second, further out
			Warmth = 15, -- cold that is taken from whoever strikes one of the dead down
			Tough = 1.6,
			Harm = 1.8, -- their blows
			Graves = { 40, 60 }, -- where they climb out
			Mod = { "Cold", 0.7 }, -- how fast people get cold, for the rest of the run
			Waves = {
				{ At = 5, Swarmer = { 5, 2 }, Sentinel = { 1, 0.5 } },
				{ At = 25, Swarmer = { 4, 2 }, Wraith = { 2, 0.5 } },
				{ At = 45, Swarmer = { 5, 2 }, Sentinel = { 2, 0.5 } },
				{ At = 65, Swarmer = { 5, 2 }, Sentinel = { 1, 0.5 }, Wraith = { 2, 0.5 } },
				{ At = 85, Swarmer = { 6, 2 }, Sentinel = { 2, 0.5 }, Wraith = { 1, 0.5 } },
				{ At = 105, Swarmer = { 6, 2 }, Sentinel = { 2, 0.5 }, Wraith = { 3, 0.5 } },
				{ At = 128, Swarmer = { 7, 2 }, Sentinel = { 3, 0.5 }, Wraith = { 3, 0.5 } },
			},
		},
	},
}
-- The broken crown: every ride looks for one shard of it. Shards stay with a player for good. Whoever
-- has all five can go for the King himself, and then the crown breaks again and he comes back harder.
-- Name and Task are shown to the players
Config.Crown = {
	List = {
		{ Id = "Child", Name = "Shard of Mercy", Task = "Bring lost Wren home" },
		{ Id = "Raid", Name = "Shard of War", Task = "Strike down the raid's captain" },
		{ Id = "Forge", Name = "Shard of Embers", Task = "Light the old forge and hold it" },
		{ Id = "Bell", Name = "Shard of Silence", Task = "Beat the Bellwarden" },
		{ Id = "Blood", Name = "Shard of the Moon", Task = "Call the Blood Moon and live" },
		{ Id = "King", Name = "The Hollow Crown", Task = "Take the crown from the King" },
	},
	Endless = { Name = "Endless watch", Task = "Hold out for as many nights as you can" },
	-- What a crown that was won before changes, one after the other, for whoever leads the ride
	Rules = {
		{ From = 2, Info = "The nights are longer", Night = 20 },
		{ From = 3, Info = "Raids come every 8 nights", RaidEvery = 8 },
		{ From = 4, Info = "Everything that hunts you is stronger", Strong = 1.25 },
	},
	Raid = { Night = 8, Again = 3, Seconds = 30, Captain = { 420, 190 } }, -- its health alone, and more for every friend
	Forge = {
		FireLevel = 3,
		Cost = { Coal = 10, Iron = 6 },
		Seconds = 80, -- somebody has to stand this long within Reach
		Reach = 26,
		Cooling = 0.5, -- share of a second lost per second when nobody does
		Cold = 45, -- seconds without anybody, then the fire dies
		Waves = { -- At: heat. How many alone, and for every friend
			{ At = 0.02, Goblin = { 3, 1 } },
			{ At = 0.3, Goblin = { 2, 1 }, Boar = { 1, 0.5 } },
			{ At = 0.62, Goblin = { 2, 1 }, Orc = { 1, 0.34 } },
		},
		Loot = { IronBar = 4, CopperBar = 2, Powder = 3 }, -- when it is not the shard they came for
	},
	Bell = { Guards = 2 }, -- Oathbroken with sigils at the Old Shrine, so that the seal can be paid
	Altar = { FireLevel = 3, Cost = { Pelt = 5, RawMeat = 4 } },
	Blood = { -- instead of the numbers of night 50
		Seconds = 90,
		Tough = 1,
		PerFriend = 0.5,
		Alpha = 0.55, -- share of its health
		AlphaHarm = 0.75, -- and of its bite
		Hurry = 1.1,
		Waves = {
			{ At = 5, Wolf = { 3, 1 } },
			{ At = 24, Wolf = { 4, 1 } },
			{ At = 42, RedAlpha = { 1, 0 }, Wolf = { 2, 1 } },
		},
	},
	Hall = {
		FireLevel = 4,
		DoorSeconds = 20, -- after the first one went in
		Rest = 1, -- nights until the gate opens again after he won
		King = { Health = { 3000, 1700 }, Weak = 5, Immune = 5.5, Chip = 0.15, Speed = 13, Harm = 34 },
		Late = 1.2, -- how much faster he is below a third
		Drop = { Every = { 8, 5.5 }, Warn = 1.3, Radius = 7, Damage = 26 },
		Ring = { Warn = 1.3, Speed = 26, Reach = 40, Damage = 24, Clear = 4.6 },
		Guard = { Sentinel = { 1, 0.5 }, Swarmer = { 2, 1 } }, -- at half of his health
		Hearth = 9, -- so near to a fire bowl the lantern fills up
		Seconds = 11, -- from his fall to the card
	},
}

Config.DaySeconds = 180
Config.NightSeconds = 75
Config.BellWindow = 60 -- the bell can be rung during the last N seconds of the day
Config.DuskSeconds = 40 -- the sky darkens and a horn sounds this long before night
Config.AgainSeconds = 10 -- after the first "Play again", so that friends can press it too

-- The lobby. Seconds until a wagon leaves in each case
Config.Lobby = {
	ChooseSeconds = 40, -- the host has this long to pick a size
	WaitSeconds = 60, -- waiting for others
	FriendsSeconds = 180, -- waiting for friends only
	FullSeconds = 5,
	AloneSeconds = 3,
	RollSeconds = 3.4, -- rolling before Roblox moves the riders
	ArriveSeconds = 25, -- how long the keep waits for riders who load slowly
}

Config.Beacon = {
	-- The fire never goes out. Feeding it only makes it grow.
	-- Each extra player makes every log and coal count this much less, because more hands bring more
	TeamNeed = 0.6,
	TeamNeedMax = 3.4,
	-- Fed = total fuel ever fed that is needed to reach the level.
	-- SafeRadius = how far the light reaches, WorldRadius = how far the map is open
	Levels = {
		{ Fed = 0, SafeRadius = 32, WorldRadius = 200 },
		{ Fed = 72, SafeRadius = 50, WorldRadius = 300 },
		{ Fed = 300, SafeRadius = 72, WorldRadius = 400 },
		{ Fed = 750, SafeRadius = 90, WorldRadius = 500 },
		{ Fed = 1500, SafeRadius = 108, WorldRadius = 590 },
		{ Fed = 2700, SafeRadius = 126, WorldRadius = 680 }, -- all of it, up to the wall (Land)
	},
	GloomDamage = 6, -- per second outside WorldRadius
}

Config.Fuel = { Log = 12, Coal = 30 }
Config.FuelOrder = { "Log", "Coal" } -- one per press goes into the fire, the plain one first
Config.FeedSeconds = 0.16 -- between two of them while the button is held

Config.Player = {
	MaxHealth = 100,
	MaxHunger = 100,
	StartHunger = 70,
	HungerSigns = { 45, 20 }, -- a warning at each
	HungerDrain = 0.34,
	StarveDamage = 2,
	RegenPerSecond = 0.7, -- only while hunger is above RegenHunger
	RegenHunger = 55,
	LanternMax = 100,
	LanternStart = 45,
	LanternDrain = 3,
	LanternRecharge = 12,
	LanternStaggerCost = 20,
}

-- Nobody comes back on their own. A friend has to reach the body with a bandage or a medkit,
-- and when nobody is left standing the run is over.
Config.SceneSeconds = 4.6 -- how long the death scene lasts before the spirit rises, or the run ends
Config.Spirit = { Leash = 150, Warmth = 14 } -- how far it can fly from the body, and who it keeps warm

-- Nights outside the light, and rain, make people cold. At 100 they freeze
Config.Cold = {
	Night = 2.2, -- per second
	Lantern = 0.4, -- share that is left with a burning lantern in hand
	Cloak = 0.5, -- share that is left with the cloak
	Rain = 1.3, -- added in the rain
	Warm = 14, -- lost per second in the light of a fire
	Day = 4, -- lost per second on a dry day
	Roof = 1.5, -- lost per second under a roof
	Slow = 60, -- from here on they walk slower
	SlowBy = 0.82,
	Damage = 3, -- per second at 100
}
-- Noise gathers where it is made. At 100 a wolf pack comes to that place
Config.Noise = { Merge = 45, Fade = 1.6, Rest = 45, Pack = 2, Chop = 4, Mine = 5, Trap = 45 }
Config.Rain = { First = { 150, 330 }, Every = { 260, 520 }, Seconds = { 55, 85 }, Warning = 12, Misfire = 0.35 }
Config.Sprint = { Speed = 19.5, Drain = 15, Gain = 11, Again = 25 } -- stamina per second, and how much it takes to start again

Config.SatchelTiers = { 8, 14, 22 }

-- Everything that takes a slot in the bag
Config.Items = {
	Log = { Name = "Log", Color = Color3.fromRGB(134, 92, 56), Info = "Feeds the fire, and builds almost everything" },
	Coal = { Name = "Coal", Color = Color3.fromRGB(70, 70, 82), Info = "Burns longer than a log" },
	Iron = { Name = "Iron Ore", Color = Color3.fromRGB(150, 158, 170), Info = "For simple tools. The smithy melts it into bars" },
	Copper = { Name = "Copper Ore", Color = Color3.fromRGB(214, 116, 62), Info = "From the middle woods. Melt it in the smithy" },
	Gold = { Name = "Gold Ore", Color = Color3.fromRGB(250, 196, 56), Info = "Far out and rare. Goblins love it", Rare = true },
	IronBar = { Name = "Iron Bar", Color = Color3.fromRGB(176, 186, 202), Info = "Cast in the smithy. For the best tools" },
	CopperBar = { Name = "Copper Bar", Color = Color3.fromRGB(230, 134, 78), Info = "Cast in the smithy. For clever machines" },
	GoldBar = { Name = "Gold Bar", Color = Color3.fromRGB(255, 208, 72), Info = "Cast in the smithy. Counts on the board in the lobby", Rare = true },
	Pelt = { Name = "Pelt", Color = Color3.fromRGB(150, 118, 92), Info = "For bandages, bags and warm clothes" },
	Powder = { Name = "Black Powder", Color = Color3.fromRGB(110, 96, 120), Info = "For guns. Found in old houses" },
	Sigil = { Name = "Oath Sigil", Color = Color3.fromRGB(214, 60, 60), Info = "Dropped by the Oathbroken. For the best gear", Rare = true },
	Bandage = { Name = "Bandage", Color = Color3.fromRGB(226, 214, 180), Info = "Heals 40 health, or brings back a fallen friend" },
	Medkit = { Name = "Medkit", Color = Color3.fromRGB(110, 190, 110), Info = "Heals everything, or brings a friend back strong", Rare = true },
	Berries = { Name = "Berries", Color = Color3.fromRGB(206, 66, 74), Info = "A small bite. Grows on bushes" },
	RawMeat = { Name = "Raw Meat", Color = Color3.fromRGB(206, 84, 84), Info = "Roast it over a fire first, or it makes you ill" },
	CookedMeat = { Name = "Cooked Meat", Color = Color3.fromRGB(176, 104, 54), Info = "A warm meal" },
	Turnip = { Name = "Turnip", Color = Color3.fromRGB(196, 150, 190), Info = "Good in a stew" },
	Bread = { Name = "Bread", Color = Color3.fromRGB(206, 156, 92), Info = "Old, but it fills you" },
	Stew = { Name = "Stew", Color = Color3.fromRGB(214, 140, 70), Info = "The best food there is. Warms you up" },
	Silk = { Name = "Spider Silk", Color = Color3.fromRGB(226, 232, 244), Info = "Light and very strong. Giant spiders drop it" },
	SilkDressing = { Name = "Silk Dressing", Color = Color3.fromRGB(214, 226, 240), Info = "Heals 70 health and stops venom, or brings back a friend" },
	AshQuill = { Name = "Ash Quill", Color = Color3.fromRGB(70, 60, 62), Info = "Still hot. Cinder rooks drop it. For fire bolts" },
	StoneShard = { Name = "Gilded Stone", Color = Color3.fromRGB(150, 146, 130), Info = "Gargoyles leave it. For the gilt shield and the stone watcher" },
	Candle = { Name = "Sun-Tallow Candle", Color = Color3.fromRGB(255, 206, 110), Info = "Burns 45 seconds. Safe light, also in the Gloom", Rare = true },
}
Config.ItemOrder = { "Log", "Coal", "Iron", "Copper", "Gold", "IronBar", "CopperBar", "GoldBar", "Pelt", "Silk", "AshQuill", "StoneShard", "Powder", "Sigil", "Bandage", "SilkDressing", "Medkit", "Berries", "RawMeat", "CookedMeat", "Turnip", "Bread", "Stew", "Candle" }
Config.StockItems = { "Log", "Coal", "Iron", "Copper", "Gold", "IronBar", "CopperBar", "GoldBar", "Pelt", "Silk", "AshQuill", "StoneShard", "Powder", "Sigil" }

-- The smithy. Ore and coal come from the stockpile, and the bars go back into it
Config.Smithy = {
	Ore = 2, -- for one bar
	Coal = 1,
	Seconds = 9, -- until one bar has melted
	Pump = 0.9, -- seconds that one push of the bellows saves
	PumpRest = 0.35, -- between two pushes of one player
	Hot = 7, -- how long a bar glows on the anvil and can be struck
	Strikes = 4, -- every so many strikes give a free bar
	Most = 12, -- bars that can wait in the furnace
	Reach = 26,
	Bellows = 2, -- how much faster with the Great Bellows
	Melts = { -- in the order of the menu
		{ Ore = "Iron", Bar = "IronBar" },
		{ Ore = "Copper", Bar = "CopperBar" },
		{ Ore = "Gold", Bar = "GoldBar" },
	},
}

Config.Food = {
	Berries = { Hunger = 6, Health = 0 },
	RawMeat = { Hunger = 9, Health = -10 },
	CookedMeat = { Hunger = 28, Health = 5, Warmth = 25 },
	Turnip = { Hunger = 12, Health = 0 },
	Bread = { Hunger = 22, Health = 0 },
	Stew = { Hunger = 60, Health = 25, Warmth = 100 }, -- one meat and one turnip in the Cook Pot
}
Config.EatOrder = { "Stew", "CookedMeat", "Bread", "Turnip", "Berries", "RawMeat" }
-- Health for yourself, health of the friend you bring back, and how long that takes
Config.Candle = { Seconds = 45, Radius = 15 }

Config.Heal = {
	Bandage = { Health = 40, Revive = 35 },
	SilkDressing = { Health = 70, Revive = 60 },
	Medkit = { Health = 100, Revive = 85 },
}
Config.HealOrder = { "Bandage", "SilkDressing", "Medkit" } -- each of them also stops venom
Config.ReviveSeconds = 3.5

-- Rising again alone, for Robux. The price is set on the Creator Dashboard, never here
Config.Rise = {
	ProductId = 3753120162, -- the developer product. 0: nothing is for sale and the button is not there
	Health = 60,
	Hunger = 50, -- at least
	Shield = 6, -- seconds in which nothing hurts
	PerRun = 3, -- for each player
	ChooseSeconds = 15, -- when nobody stands any more, the run waits this long after the scene
	LongestWait = 90, -- and this long at most while someone is paying
}

-- The Craft Table. Costs are paid from the shared stockpile.
-- What it costs to raise the table to level 2, 3, 4 and 5
Config.TableUpgrades = {
	[2] = { Log = 6, Iron = 2 },
	[3] = { Log = 15, Iron = 8 },
	[4] = { Log = 30, IronBar = 6, Sigil = 2 },
	[5] = { Log = 40, IronBar = 8, CopperBar = 5, Sigil = 5 },
}
-- Kind: "Kit" = used up, make as many as you like. "Gear" = one per player, After = needs that gear first.
-- "Build" = belongs to the keep for everyone, up to Max. "Place" = put it where you want, up to Max for the whole team.
Config.Recipes = {
	{ Id = "Map", Level = 1, Kind = "Build", Max = 1, Name = "Map", Info = "Shows the land and your friends", Cost = { Log = 3 } },
	{ Id = "TorchStake", Level = 1, Kind = "Place", Max = 12, Name = "Torch Stake", Info = "A small safe light in the dark", Cost = { Log = 2, Coal = 1 } },
	{ Id = "Bandage", Level = 1, Kind = "Kit", Name = "Bandage", Info = "Heals 40, or revives a friend", Cost = { Pelt = 1 } },
	{ Id = "BedStraw", Level = 1, Kind = "Place", Max = 1, Name = "Straw Bed", Info = "Every dawn counts 1 more night", Cost = { Log = 20 } },
	{ Id = "Snare", Level = 1, Kind = "Place", Max = 4, Name = "Snare", Info = "Catches 1 raw meat every dawn", Cost = { Log = 5 } },

	{ Id = "AlarmBell", Level = 1, Kind = "Place", Max = 6, Name = "Alarm Bell", Info = "Rings when an enemy comes near", Cost = { Log = 4, Iron = 1 } },

	{ Id = "Sword", Level = 2, Kind = "Gear", Name = "Iron Sword", Info = "Double damage against enemies", Cost = { Log = 4, Iron = 3 } },
	{ Id = "Satchel2", Level = 2, Kind = "Gear", Name = "Large Satchel", Info = "14 slots in your bag", Cost = { Pelt = 3, Iron = 4 } },
	{ Id = "Cloak", Level = 2, Kind = "Gear", Name = "Fur Cloak", Info = "The cold bites half as fast", Cost = { Pelt = 5 } },
	{ Id = "Crossbow", Level = 2, Kind = "Gear", Name = "Crossbow", Info = "Quiet, and it reaches far. Needs bolts", Cost = { Log = 8, Iron = 6 } },
	{ Id = "Bolt", Level = 2, Kind = "Kit", Gives = 6, Name = "6 Bolts", Info = "For the crossbow", Cost = { Log = 1, Iron = 1 } },
	{ Id = "Home", Level = 2, Kind = "Place", Max = 1, Name = "House", Info = "Walk in, sleep, and make it bigger at its door", Cost = { Log = 30, Pelt = 3 } },
	{ Id = "RingLamps", Level = 2, Kind = "Build", Max = 1, Name = "Ring of Lamps", Info = "Lamps on the edge of the light. Archers see farther", Cost = { Log = 8, Iron = 3, Coal = 4 } },
	{ Id = "FarmPlot", Level = 2, Kind = "Place", Max = 4, Name = "Farm Plot", Info = "Grows 2 turnips every dawn", Cost = { Log = 10 } },
	{ Id = "Palisade", Level = 2, Kind = "Place", Max = 60, Name = "Palisade", Info = "A wall that blocks raiders", Cost = { Log = 6 } },
	{ Id = "Trap", Level = 2, Kind = "Place", Max = 16, Name = "Iron Jaws", Info = "Holds and wounds what steps in it", Cost = { Iron = 3 } },
	{ Id = "BedWood", Level = 2, Kind = "Place", Max = 1, Name = "Wooden Bed", Info = "Every dawn counts 1 more night", Cost = { Log = 15, Pelt = 4 } },
	{ Id = "Hammer", Level = 2, Kind = "Gear", Name = "Builder's Hammer", Info = "Move, repair and upgrade what you built", Cost = { Log = 5, Iron = 5 } },
	{ Id = "Gate", Level = 2, Kind = "Place", Max = 8, Name = "Gate", Info = "A wall that you can open", Cost = { Log = 10, Iron = 2 } },
	{ Id = "Spikes", Level = 2, Kind = "Place", Max = 16, Name = "Spikes", Info = "Wounds enemies until it breaks", Cost = { Log = 8 } },
	{ Id = "Shield", Level = 2, Kind = "Gear", Name = "Round Shield", Info = "Blows from the front hurt 30% less", Cost = { Log = 6, Iron = 4, Pelt = 1 } },
	{ Id = "StrawMan", Level = 2, Kind = "Place", Max = 4, Name = "Straw Man", Info = "Enemies go for it before they go for you", Cost = { Log = 4, Pelt = 2 } },
	{ Id = "SmokePot", Level = 2, Kind = "Place", Max = 8, Name = "Smoke Pot", Info = "Nothing finds you in the smoke for 12 seconds", Cost = { Coal = 2, Pelt = 1 } },
	{ Id = "Larder", Level = 2, Kind = "Place", Max = 1, Name = "Larder", Info = "Stores food for everyone", Cost = { Log = 6, Iron = 4 } },
	{ Id = "Sundial", Level = 2, Kind = "Place", Max = 1, Name = "Sun Dial", Info = "Counts the nights to the next raid", Cost = { Iron = 5 } },

	{ Id = "Pickaxe", Level = 2, Kind = "Gear", Name = "Copper Pickaxe", Info = "Breaks rocks twice as fast, and 1 more ore from each", Cost = { Log = 3, CopperBar = 2 } },
	-- Armour. Everybody can see it on you
	{ Id = "Head1", Level = 2, Kind = "Gear", Name = "Leather Cap", Info = "Blows hurt 3% less", Cost = { Pelt = 1 } },
	{ Id = "Chest1", Level = 2, Kind = "Gear", Name = "Leather Jerkin", Info = "Blows hurt 9% less. All 5 leather pieces keep you warm", Cost = { Pelt = 4, Iron = 1 } },
	{ Id = "Legs1", Level = 2, Kind = "Gear", Name = "Leather Trousers", Info = "Blows hurt 4% less", Cost = { Pelt = 2 } },
	{ Id = "Hands1", Level = 2, Kind = "Gear", Name = "Leather Gloves", Info = "Blows hurt 2% less, and you hit 4% harder", Cost = { Pelt = 1 } },
	{ Id = "Feet1", Level = 2, Kind = "Gear", Name = "Leather Boots", Info = "Blows hurt 2% less, and you run longer", Cost = { Pelt = 1 } },
	{ Id = "Head2", Level = 3, Kind = "Gear", After = "Head1", Name = "Iron Helm", Info = "Blows hurt 6% less", Cost = { IronBar = 1, Pelt = 1 } },
	{ Id = "Hands2", Level = 3, Kind = "Gear", After = "Hands1", Name = "Iron Gauntlets", Info = "Blows hurt 3% less, and you hit 8% harder", Cost = { IronBar = 1 } },
	{ Id = "Feet2", Level = 3, Kind = "Gear", After = "Feet1", Name = "Iron Boots", Info = "Blows hurt 4% less, and you run much longer", Cost = { IronBar = 1, Pelt = 1 } },
	{ Id = "Chest2", Level = 4, Kind = "Gear", After = "Chest1", Name = "Iron Breastplate", Info = "Blows hurt 15% less. In full iron nothing throws you back", Cost = { IronBar = 4, Pelt = 1 } },
	{ Id = "Legs2", Level = 4, Kind = "Gear", After = "Legs1", Name = "Iron Leg Plates", Info = "Blows hurt 7% less", Cost = { IronBar = 2, Pelt = 1 } },
	{ Id = "Head3", Level = 5, Kind = "Gear", After = "Head2", Name = "Sunguard Helm", Info = "Blows hurt 8% less", Cost = { IronBar = 1, GoldBar = 1, Sigil = 1 } },
	{ Id = "Chest3", Level = 5, Kind = "Gear", After = "Chest2", Name = "Sunguard Plate", Info = "Blows hurt 22% less. In full sunguard your wounds close", Cost = { IronBar = 3, GoldBar = 2, Sigil = 1 } },
	{ Id = "Legs3", Level = 5, Kind = "Gear", After = "Legs2", Name = "Sunguard Leg Plates", Info = "Blows hurt 10% less", Cost = { IronBar = 2, GoldBar = 1 } },
	{ Id = "Hands3", Level = 5, Kind = "Gear", After = "Hands2", Name = "Sunguard Gauntlets", Info = "Blows hurt 5% less, and you hit 15% harder", Cost = { IronBar = 1, CopperBar = 2 } },
	{ Id = "Feet3", Level = 5, Kind = "Gear", After = "Feet2", Name = "Sunguard Boots", Info = "Blows hurt 5% less, and you run twice as long", Cost = { IronBar = 1, CopperBar = 2 } },
	-- From the silk of giant spiders
	{ Id = "SilkDressing", Level = 2, Kind = "Kit", Name = "Silk Dressing", Info = "Heals 70 and stops venom, or revives a friend", Cost = { Silk = 2 } },
	{ Id = "WebSnare", Level = 2, Kind = "Place", Max = 8, Name = "Web Snare", Info = "What steps in it can only crawl, until it tears", Cost = { Log = 2, Silk = 2 } },
	{ Id = "SilkString", Level = 3, Kind = "Gear", After = "Crossbow", Name = "Silk Bowstring", Info = "Your crossbow loads a third faster and hits harder", Cost = { Log = 1, Silk = 4 } },
	{ Id = "Mantle", Level = 3, Kind = "Gear", Name = "Silk Mantle", Info = "Venom and webs cannot harm you. Blows hurt 5% less", Cost = { Pelt = 2, Silk = 6 } },
	-- From cinder rooks and gargoyles
	{ Id = "FireBolt", Level = 3, Kind = "Kit", Gives = 6, Name = "6 Fire Bolts", Info = "Your crossbow shoots them first. What they hit burns", Cost = { AshQuill = 2, Coal = 1 } },
	{ Id = "GiltShield", Level = 4, Kind = "Gear", After = "Shield", Name = "Gilt Shield", Info = "Blows from the front hurt 40% less", Cost = { GoldBar = 2, StoneShard = 4 } },
	{ Id = "Watcher", Level = 4, Kind = "Place", Max = 3, Name = "Stone Watcher", Info = "Beasts and goblins run from it. Raiders do not", Cost = { Coal = 2, StoneShard = 3 } },
	{ Id = "WarHorn", Level = 3, Kind = "Place", Max = 2, Name = "War Horn", Info = "Blow it: friends run faster, beasts and goblins flee", Cost = { Log = 4, CopperBar = 3, Pelt = 1 } },
	{ Id = "StormRod", Level = 3, Kind = "Place", Max = 4, Name = "Storm Rod", Info = "Lightning strikes what attacks. Twice as fast in the rain", Cost = { Log = 4, CopperBar = 5 } },
	{ Id = "Springboard", Level = 3, Kind = "Place", Max = 4, Name = "Springboard", Info = "Throws you high, over a wall or onto a roof", Cost = { Log = 5, IronBar = 2, Pelt = 1 } },
	{ Id = "Rooster", Level = 3, Kind = "Place", Max = 1, Name = "Weather Rooster", Info = "Points to where the next raid comes from", Cost = { Log = 2, IronBar = 1, CopperBar = 3 } },

	{ Id = "CookPot", Level = 3, Kind = "Build", Max = 1, Name = "Cook Pot", Info = "Cook stew from meat and turnips", Cost = { Log = 15, Iron = 10 } },
	{ Id = "Axe2", Level = 2, Kind = "Gear", Name = "Steel Axe", Info = "Fells trees twice as fast", Cost = { Log = 5, Iron = 7 } },
	{ Id = "Medkit", Level = 3, Kind = "Kit", Name = "Medkit", Info = "Heals all, or revives a friend strong", Cost = { Pelt = 4, Iron = 2, Coal = 1 } },
	{ Id = "Handgonne", Level = 3, Kind = "Gear", Name = "Handgonne", Info = "A loud iron tube that kicks. Needs shot", Cost = { Log = 6, Iron = 12, Powder = 2 } },
	{ Id = "Shot", Level = 3, Kind = "Kit", Gives = 5, Name = "5 Shot", Info = "For every powder gun", Cost = { Iron = 1, Powder = 1 } },
	{ Id = "Satchel3", Level = 3, Kind = "Gear", After = "Satchel2", Name = "Grand Satchel", Info = "22 slots in your bag", Cost = { Pelt = 7, Iron = 9 } },
	{ Id = "BedGood", Level = 3, Kind = "Place", Max = 1, Name = "Good Bed", Info = "Every dawn counts 1 more night", Cost = { Log = 25, Iron = 10 } },
	{ Id = "StrongWall", Level = 3, Kind = "Place", Max = 60, Name = "Stone Wall", Info = "Three times as strong as a palisade", Cost = { Log = 10, Iron = 4 } },
	{ Id = "ArcherTower", Level = 3, Kind = "Place", Max = 4, Name = "Archer Tower", Info = "An archer shoots at what attacks. Can be upgraded", Cost = { Log = 20, Iron = 8, Pelt = 2 } },
	{ Id = "EmberTrench", Level = 3, Kind = "Place", Max = 10, Name = "Ember Trench", Info = "Light it with coal. Burns and scares what crosses it", Cost = { Log = 3, Iron = 3, Coal = 2 } },
	{ Id = "Brazier", Level = 3, Kind = "Place", Max = 6, Name = "Fire Basket", Info = "A safe light that never burns out", Cost = { Log = 6, Iron = 6, Coal = 4 } },
	{ Id = "Kiln", Level = 3, Kind = "Place", Max = 2, Name = "Charcoal Kiln", Info = "Turns 2 logs into 1 coal", Cost = { Log = 12, Iron = 12 } },
	{ Id = "PowderKeg", Level = 3, Kind = "Place", Max = 6, Name = "Powder Keg", Info = "Light it or shoot it, and stay away", Cost = { Log = 4, Coal = 2, Powder = 2 } },
	{ Id = "SwiftStone", Level = 3, Kind = "Place", Max = 8, Name = "Swift Stone", Info = "Step on it to run faster", Cost = { Log = 15, Iron = 10 } },

	{ Id = "Sword2", Level = 4, Kind = "Gear", After = "Sword", Name = "Knight's Blade", Info = "The strongest sword", Cost = { IronBar = 6, Sigil = 1 } },
	{ Id = "Axe3", Level = 4, Kind = "Gear", After = "Axe2", Name = "Black Broadaxe", Info = "Cleaves two enemies, fells trees in two blows", Cost = { Log = 10, IronBar = 7, Sigil = 1 } },
	{ Id = "Blunderbuss", Level = 4, Kind = "Gear", Name = "Blunderbuss", Info = "Five shots at once. Staggers the King", Cost = { Log = 10, IronBar = 5, CopperBar = 2, Powder = 4 } },
	{ Id = "Lantern2", Level = 4, Kind = "Gear", Name = "Great Lantern", Info = "Burns half as fast", Cost = { CopperBar = 4, Coal = 3 } },
	{ Id = "BedRoyal", Level = 4, Kind = "Place", Max = 1, Name = "Royal Bed", Info = "Every dawn counts 1 more night", Cost = { Log = 30, Pelt = 10, Sigil = 2 } },
	{ Id = "Waystone", Level = 4, Kind = "Place", Max = 4, Name = "Waystone", Info = "Travel between two or more of them", Cost = { Log = 15, IronBar = 4, CopperBar = 4, Sigil = 1 } },
	{ Id = "Ballista", Level = 4, Kind = "Place", Max = 3, Name = "Ballista", Info = "Shoots by itself, and far better when you man it", Cost = { Log = 20, IronBar = 6, Pelt = 2 } },
	{ Id = "Rampart", Level = 4, Kind = "Place", Max = 60, Name = "Rampart", Info = "Twice as strong as a stone wall", Cost = { Log = 8, Iron = 10 } },
	{ Id = "IronGate", Level = 4, Kind = "Place", Max = 8, Name = "Iron Gate", Info = "Three times as strong as a gate", Cost = { Log = 8, IronBar = 5 } },
	{ Id = "Mine", Level = 4, Kind = "Place", Max = 2, Name = "Mine Shaft", Info = "Digs 6 iron, 2 copper and 4 coal every dawn", Cost = { Log = 25, IronBar = 7, Sigil = 1 } },
	{ Id = "GreatBellows", Level = 4, Kind = "Build", Max = 1, Name = "Great Bellows", Info = "The smithy melts twice as fast", Cost = { Log = 8, IronBar = 3, CopperBar = 3, Pelt = 4 } },
	{ Id = "Hammer2", Level = 4, Kind = "Gear", After = "Hammer", Name = "Master Hammer", Info = "Mending is free, and mends everything around you", Cost = { Log = 4, IronBar = 5, CopperBar = 2 } },
	{ Id = "FeastTable", Level = 4, Kind = "Place", Max = 1, Name = "Feast Table", Info = "Toast once a day: warm, fed, and harder to hurt until dawn", Cost = { Log = 14, GoldBar = 2, Pelt = 2 } },

	{ Id = "Banner", Level = 4, Kind = "Place", Max = 1, Name = "Oath Banner", Info = "Burn a sigil at it: everyone fights harder for 90 seconds", Cost = { Log = 6, Iron = 6, Pelt = 6, Sigil = 1 } },

	{ Id = "Axe4", Level = 5, Kind = "Gear", After = "Axe3", Name = "Sunfire Axe", Info = "Burning steel. One blow, one tree", Cost = { IronBar = 9, GoldBar = 2, Coal = 15, Sigil = 4 } },
	{ Id = "Sword3", Level = 5, Kind = "Gear", After = "Sword2", Name = "Oathbreaker", Info = "Cuts through two at a time", Cost = { IronBar = 10, GoldBar = 2, Sigil = 5 } },
	{ Id = "Musket", Level = 5, Kind = "Gear", Name = "Long Musket", Info = "One shot from very far. Staggers the King", Cost = { Log = 15, IronBar = 9, CopperBar = 2, Powder = 6, Sigil = 2 } },
	{ Id = "SunCrown", Level = 5, Kind = "Gear", Name = "Sun Crown", Info = "Carries the light with you. Warm and safe wherever you go", Cost = { GoldBar = 5, Sigil = 2 } },
	{ Id = "MusicBox", Level = 5, Kind = "Place", Max = 2, Name = "Golden Music Box", Info = "Wind it up: goblins must dance, and friends get well", Cost = { Log = 6, CopperBar = 3, GoldBar = 3 } },
	{ Id = "IronKnight", Level = 5, Kind = "Place", Max = 2, Name = "Iron Knight", Info = "A clockwork guard with a great hammer", Cost = { IronBar = 14, CopperBar = 5, GoldBar = 2, Sigil = 2 } },
	{ Id = "LifeCandle", Level = 5, Kind = "Kit", Name = "Life Candle", Info = "Brings every fallen friend back at once", Cost = { Log = 20, Coal = 10, Sigil = 1 } },
}
-- The pages of the craft table. What is not named here is on the page "Tools"
Config.CraftPages = { "Tools", "Base", "Defence", "Armour" }
Config.PageOf = {}
for page, ids in
	{
		Base = { "Map", "TorchStake", "BedStraw", "BedWood", "BedGood", "BedRoyal", "Snare", "Home", "RingLamps", "FarmPlot", "Larder", "Sundial", "Springboard", "Rooster", "CookPot", "Brazier", "Kiln", "SwiftStone", "Waystone", "Mine", "GreatBellows", "FeastTable", "MusicBox" },
		Defence = { "AlarmBell", "Palisade", "Trap", "WebSnare", "Gate", "Spikes", "StrawMan", "SmokePot", "WarHorn", "StormRod", "StrongWall", "ArcherTower", "EmberTrench", "PowderKeg", "Ballista", "Watcher", "Rampart", "IronGate", "Banner", "IronKnight" },
		Armour = { "Cloak", "Mantle", "Shield", "GiltShield", "SunCrown", "Head1", "Chest1", "Legs1", "Hands1", "Feet1", "Head2", "Chest2", "Legs2", "Hands2", "Feet2", "Head3", "Chest3", "Legs3", "Hands3", "Feet3" },
	}
do
	for _, id in ids do
		Config.PageOf[id] = page
	end
end
Config.Beds = { "BedStraw", "BedWood", "BedGood", "BedRoyal" }
-- Armour by place: 1 leather, 2 iron, 3 sunguard
Config.Armour = {
	Slots = { "Head", "Chest", "Legs", "Hands", "Feet" },
	Guard = { Head = { 0.03, 0.06, 0.08 }, Chest = { 0.09, 0.15, 0.22 }, Legs = { 0.04, 0.07, 0.1 }, Hands = { 0.02, 0.03, 0.05 }, Feet = { 0.02, 0.04, 0.05 } }, -- share of a blow that it stops. They add up
	Swing = { 1.04, 1.08, 1.15 }, -- how much harder you hit with gloves
	Run = { 0.8, 0.65, 0.5 }, -- share of the stamina that running costs with boots
	-- All five pieces of one kind, or better
	Warm = 0.7, -- leather: how fast the cold comes
	Firm = 0.25, -- iron: how far a blow throws you
	Mend = 0.5, -- sunguard: health per second
	-- What lies in a chest of a house, by how good the house is: how often, and which kind
	Found = { { 0.25, 1 }, { 0.35, 1 }, { 0.25, 2 }, { 0.3, 2 }, { 0.25, 3 } },
}
Config.TurnipsPerPlot = 2
Config.MeatPerSnare = 1
Config.MineYield = { Iron = 6, Copper = 2, Coal = 4 }
Config.Kiln = { Logs = 2, Seconds = 3 } -- logs for one coal, and how long they burn

-- Which kind of armour somebody wears there. 0: none
function Config.armourKind(player, slot)
	for kind = 3, 1, -1 do
		if player:GetAttribute("Own_" .. slot .. kind) then
			return kind
		end
	end
	return 0
end

-- How much of a blow all of it stops, and the kind that all five places reach
function Config.armourOf(player)
	local guard, set = 0, 3
	for _, slot in Config.Armour.Slots do
		local kind = Config.armourKind(player, slot)
		guard += Config.Armour.Guard[slot][kind] or 0
		set = math.min(set, kind)
	end
	return guard, set
end
Config.Swift = { Boost = 1.5, Seconds = 6 }
Config.WaystoneRest = 6 -- seconds between two journeys
Config.Trap = { Damage = 120, HoldSeconds = 4, Reach = 5 }
Config.WebSnare = { Reach = 5, Share = 0.3, Seconds = 30 } -- how fast they still are, and how long it holds for one of them
Config.Web = { Slow = 0.5, Seconds = 2.8 } -- spider web on the legs of a player
Config.Venom = { Damage = 2, Seconds = 6 } -- health per second
Config.Mantle = 0.95 -- share of a blow that gets through
Config.Embers = { Radius = 4.5, Seconds = 4.5, Damage = 7 } -- ground that a rook set on fire, health per second
Config.FireBolt = { Burn = 9, Seconds = 4 } -- health per second
Config.Watcher = { Reach = 18 }
Config.SilkString = { Reload = 0.67, Damage = 1.25 }
Config.TorchStake = { Radius = 14, Seconds = 180 }
Config.BrazierRadius = 18
Config.WallHealth = { Palisade = 120, Gate = 160, StrongWall = 360, Rampart = 720, IronGate = 500, StrawMan = 150, ArcherTower = 260, Ballista = 240, IronKnight = 500, StormRod = 140 }
-- With the hammer: what a wall turns into, and what mending costs. Paid from the stockpile
Config.Improve = {
	Palisade = { To = "StrongWall", Cost = { Log = 5, Iron = 4 } },
	StrongWall = { To = "Rampart", Cost = { Log = 4, Iron = 8 } },
	Gate = { To = "IronGate", Cost = { Log = 4, IronBar = 4 } },
}
Config.Repair = {
	Palisade = { Log = 2 },
	Gate = { Log = 3 },
	StrongWall = { Log = 2, Iron = 1 },
	Rampart = { Log = 2, Iron = 2 },
	IronGate = { Iron = 3 },
	StrawMan = { Log = 1 },
	ArcherTower = { Log = 5 },
	Ballista = { Log = 4, Iron = 2 },
	IronKnight = { IronBar = 1 },
	StormRod = { Log = 2 },
}
-- What the machines from the smithy do
Config.MasterMend = 26 -- how far the Master Hammer mends
Config.WarHorn = { Reach = 60, Seconds = 12, Scare = 6, Rest = 45 }
Config.StormRod = { Damage = 26, Every = 6, Reach = 30, Most = 3, Hold = 0.8 }
Config.Springboard = { Up = 74, Forward = 36, Reach = 2.6, Rest = 1.2 }
Config.FeastTable = { Reach = 18, Hunger = 28, Guard = 0.85 }
Config.SunCrown = { Radius = 13 }
Config.MusicBox = { Reach = 26, Seconds = 14, Heal = 3, Rest = 60 }
Config.IronKnight = { Damage = 60, Every = 2.2, Reach = 11, Most = 3, Sight = 20 }
-- When the light grows, what stands near its edge moves out with it, and is mended by this share
Config.RingMend = 0.25

-- Every = seconds between two arrows, Eyes = how many archers. Cost = to reach that level
Config.ArcherTower = {
	{ Damage = 11, Every = 2, Range = 48, Eyes = 1 },
	{ Damage = 16, Every = 1.7, Range = 56, Eyes = 1, Cost = { Log = 15, Iron = 10 } },
	{ Damage = 20, Every = 1.6, Range = 64, Eyes = 2, Cost = { Log = 20, IronBar = 8, Sigil = 1 } },
}
Config.LampSight = 1.2 -- how much farther archers see with the Ring of Lamps
-- Alone it shoots slowly. Auto = damage of those shots. Manned: Reload and Damage. Crank = seconds a friend saves
Config.Ballista = {
	{ Damage = 95, Reload = 2.8, Auto = 45, Every = 6, Pierce = 3 },
	{ Damage = 135, Reload = 2.4, Auto = 65, Every = 5, Pierce = 4, Cost = { Log = 15, IronBar = 6 } },
	{ Damage = 180, Reload = 2, Auto = 90, Every = 4.2, Pierce = 5, Cost = { Log = 20, IronBar = 9, CopperBar = 3, Powder = 4, Sigil = 2 } },
}
Config.BallistaSight = 70
Config.BallistaCrank = 0.9
Config.EmberTrench = { Seconds = 30, Damage = 10, Every = 0.8, Reach = 5, Scare = 11, Chain = 11 }

-- The house. Cost = to reach that level. Beds = how many can sleep in it
Config.Home = {
	{ Name = "Timber Hut", Health = 600, Beds = 1, Gives = "a bed, a hearth and a table" },
	{ Name = "Cottage", Health = 1000, Beds = 2, Gives = "2 beds and a craft table inside", Cost = { Log = 25, Iron = 8 } },
	{ Name = "Oak Hall", Health = 1600, Beds = 3, Gives = "3 beds and 2 bandages every dawn", Cost = { Log = 40, Iron = 20, Pelt = 5 } },
	{ Name = "Keep Manor", Health = 2500, Beds = 5, Gives = "5 beds, safe from thieves", Cost = { Log = 60, IronBar = 10, GoldBar = 2, Sigil = 3 } },
}
Config.HomeRepair = { Log = 8 }
Config.HomeMeal = { Stew = { Hunger = 40, Health = 18 }, CookedMeat = { Hunger = 20, Health = 5 }, Bread = { Hunger = 14, Health = 0 } } -- for everyone inside
Config.Sleep = { Heal = 3.5, Seconds = 5, Hunger = 12 } -- health per second, how long all must sleep, hunger for a night slept through
Config.HomeBandages = { Dawn = 2, Most = 4 }
Config.StrawMan = { Reach = 32 } -- enemies this near go for it first
Config.AlarmBell = { Reach = 28, Rest = 20 }
Config.SmokePot = { Radius = 13, Seconds = 12 }
Config.PowderKeg = { Fuse = 3, Radius = 15, Damage = 140, Push = 60, Harm = 30, HarmRadius = 11, Noise = 70 }
Config.Banner = { Seconds = 90, Damage = 1.3, Guard = 0.75 } -- while a sigil burns: damage you deal, share of the damage you take
Config.GiltShield = 0.6
Config.Shield = 0.7 -- share of a blow from the front that gets through. Not with a gun in hand
-- Every so many seconds they wound each enemy in reach, until all uses are gone
Config.Spikes = { Damage = 12, Every = 0.8, Uses = 20, Reach = 5.2 }

-- Tree = blows taken off a tree or rock. Cleave = how many enemies one swing hits
Config.Weapons = {
	Axe = { Enemy = 11, Tree = 1, Range = 9, Cooldown = 0.6 },
	Axe2 = { Enemy = 19, Tree = 2, Range = 9, Cooldown = 0.58 },
	Axe3 = { Enemy = 34, Tree = 3, Range = 9.5, Cooldown = 0.66, Cleave = 2 },
	Axe4 = { Enemy = 52, Tree = 5, Range = 10, Cooldown = 0.66, Cleave = 3, Stagger = true },
	Sword = { Enemy = 25, Tree = 0, Range = 10, Cooldown = 0.5 },
	Sword2 = { Enemy = 42, Tree = 0, Range = 10.5, Cooldown = 0.5 },
	Sword3 = { Enemy = 66, Tree = 0, Range = 11, Cooldown = 0.5, Cleave = 2 },
}
-- Reload in seconds, Noise as in Config.Noise, Spread in degrees, Push = how hard it throws them back
Config.Guns = {
	Crossbow = { Name = "Crossbow", Damage = 34, Reload = 1.7, Range = 95, Ammo = "Bolt", Noise = 6, Push = 14 },
	Handgonne = { Name = "Handgonne", Damage = 78, Reload = 3, Range = 65, Ammo = "Shot", Noise = 45, Spread = 1.5, Push = 34, Powder = true },
	Blunderbuss = { Name = "Blunderbuss", Damage = 27, Pellets = 5, Reload = 3.4, Range = 38, Ammo = "Shot", Noise = 65, Spread = 8, Push = 42, Powder = true, Stagger = true },
	Musket = { Name = "Long Musket", Damage = 165, Reload = 3.9, Range = 170, Ammo = "Shot", Noise = 55, Push = 30, Powder = true, Stagger = true },
}
-- Only while you stand at it
Config.Guns.Ballista = { Name = "Ballista", Damage = 95, Reload = 2.8, Range = 140, Ammo = "Lance", Noise = 10, Push = 55, Mounted = true }
Config.GunOrder = { "Crossbow", "Handgonne", "Blunderbuss", "Musket" }
Config.AmmoNames = { Bolt = "bolts", Shot = "shot" }

-- The best axe or sword someone owns
function Config.meleeId(player)
	local base = player:GetAttribute("Equipped") == "Sword" and "Sword" or "Axe"
	for tier = 4, 2, -1 do
		if player:GetAttribute("Own_" .. base .. tier) then
			return base .. tier
		end
	end
	return base
end

Config.SwingImpact = 0.17 -- the blow lands this long after the swing starts
Config.TreeHits = 5
Config.LogsPerTree = 3
-- { inner radius, outer radius, amount }: thick around the keep, lighter further out
Config.Trees = {
	{ 62, 230, 185 },
	{ 230, 440, 450 },
	{ 440, 664, 465 },
}
-- { kind, inner radius, outer radius, amount, region }: something useful in every ring, and most of
-- it in the region it is known for (Land)
Config.Rocks = {
	{ "Iron", 65, 150, 9 },
	{ "Coal", 65, 150, 10 },
	{ "Copper", 130, 285, 10 },
	{ "Iron", 160, 285, 14 },
	{ "Coal", 160, 285, 15 },
	{ "Gold", 270, 395, 6, "Ruins" },
	{ "Iron", 290, 480, 22, "Crags" },
	{ "Iron", 290, 480, 6 },
	{ "Coal", 290, 480, 20, "Crags" },
	{ "Coal", 290, 480, 8 },
	{ "Copper", 290, 480, 20, "Fen" },
	{ "Gold", 400, 665, 20, "Ruins" },
	{ "Gold", 480, 665, 4 },
	{ "Iron", 480, 665, 24, "Crags" },
	{ "Iron", 480, 665, 10 },
	{ "Coal", 480, 665, 25, "Crags" },
	{ "Coal", 480, 665, 12 },
	{ "Copper", 480, 665, 20, "Fen" },
}
Config.PerRock = { Iron = 3, Coal = 2, Copper = 2, Gold = 2 }

Config.Vows = {
	{
		{ Id = "DeepRoots", Name = "Deep Roots", Info = "Logs and coal feed the fire 40% more" },
		{ Id = "HeavyCleave", Name = "Heavy Cleave", Info = "Every tree drops 1 more log" },
	},
	{
		{ Id = "IronBlood", Name = "Iron Blood", Info = "Everyone takes 25% less damage" },
		{ Id = "LongLight", Name = "Long Light", Info = "Lanterns last four times as long" },
	},
}
Config.VowSeconds = 45
Config.VowCalm = 8 -- seconds after the fire has grown, so that not everything comes at once

-- Old houses, somewhere else in every run. { inner radius, outer radius, amount, how good the loot is }
Config.Houses = {
	{ 74, 140, 5, 1 },
	{ 170, 280, 5, 2 },
	{ 300, 385, 5, 2 },
	{ 405, 485, 4, 3 },
	{ 500, 650, 5, 4 },
}
Config.HouseRefill = 12 -- searched houses fill again after this many nights
Config.Squatters = 0.4 -- how often something lives in a house further out
Config.Bushes = 70
Config.BerriesPerBush = 2
Config.HomeBushes = { Amount = 2, From = 37, To = 44 } -- just outside the first ring of light
Config.Traps = {
	Wire = { Name = "Tripwire", Damage = 24 },
	Jaws = { Name = "Hidden Jaws", Damage = 18, Hold = 2.4 },
	Floor = { Name = "Rotten Floor", Damage = 16, Hold = 1.2 },
	Bell = { Name = "Loose Bell", Damage = 34, Delay = 0.85 },
	Dust = { Name = "Rigged Chest", Damage = 5, Seconds = 5, Reach = 10 },
}

-- Stand = how far from you they stop to fight. Windup = seconds you see the blow coming
Config.Enemies = {
	Wolf = { Health = 68, Speed = 15.5, Damage = 14, Range = 6.4, Stand = 5.2, Windup = 0.4, Cooldown = 1.4, Sight = 45, Hop = 0.65 },
	AlphaWolf = { Health = 155, Speed = 16, Damage = 18, Range = 7.8, Stand = 6.4, Windup = 0.4, Cooldown = 1.4, Sight = 45, Hop = 0.65 },
	RedAlpha = { Health = 2000, Speed = 15, Damage = 38, Range = 11.5, Stand = 9, Windup = 0.7, Cooldown = 2, Sight = 400, Hop = 0.9, Wall = 60, Push = 30, Bar = 6 },
	Bear = { Health = 300, Speed = 11.5, Damage = 26, Range = 8.4, Stand = 6.8, Windup = 0.6, Cooldown = 2.2, Sight = 42 },
	-- Hop: jumps back after a blow. Flee: how fast it runs away. Bar: height of its health bar
	Goblin = { Health = 42, Speed = 15.5, Damage = 8, Range = 5.4, Stand = 4, Windup = 0.32, Cooldown = 1.3, Sight = 42, Hop = 0.8, Flee = 15, Bar = 3 },
	-- Sweep: the blow hits everyone in front of it. Wall: damage to walls. Push: how far you fly
	Orc = { Health = 270, Speed = 10, Damage = 31, Range = 8.4, Stand = 6.2, Windup = 0.95, Cooldown = 2.8, Sight = 44, Sweep = true, Wall = 70, Push = 46, Rage = 0.4, RageSpeed = 1.35, Bar = 5.6 },
	Oathbroken = { Health = 90, Speed = 10.5, Damage = 14, Range = 5.8, Stand = 4.4, Windup = 0.5, Cooldown = 1.6, Sight = 400 },
	-- Charge: from this far it scrapes the ground, then runs in a straight line. Dizzy: how long a tree or a wall stuns it
	Boar = { Health = 130, Speed = 13, Damage = 16, Range = 6.2, Stand = 4.8, Windup = 0.45, Cooldown = 1.9, Sight = 36, Wall = 45, Bar = 3.4, Charge = { From = 9, To = 36, Rest = 6.5, Scrape = 0.9, Speed = 34, Seconds = 1.25, Reach = 3.4, Damage = 30, Push = 54, Dizzy = 2.6 } },
	-- Spit: web that flies to where you stood. Venom: its bite goes on hurting
	Spider = { Health = 105, Speed = 14.5, Damage = 10, Range = 6.4, Stand = 5, Windup = 0.45, Cooldown = 1.6, Sight = 48, Hop = 0.6, Bar = 3.2, Venom = true, Spit = { From = 9, To = 32, Rest = 6, Windup = 0.55, Speed = 55, Reach = 3.2 } },
	-- Aloft: hangs at the height High, drops coal (Rest between two), dives after so many Drops, then sits.
	-- Fell: a shot that takes this share of its health brings it down
	Rook = { Health = 80, Speed = 17, Damage = 18, Range = 6.4, Stand = 4.6, Windup = 0.35, Cooldown = 1.6, Sight = 54, Bar = 3.6, Aloft = { High = 10, Low = 0.9, To = 34, Rest = 2.9, Windup = 0.7, Fall = 0.8, Drops = 3, Dive = 32, Sit = 2.6, Fell = 0.3 } },
	-- Wings: share of a blow from the front that gets through. Slam: stay out of Radius or jump. Then it is Weak while its wings are down
	Gargoyle = { Health = 190, Speed = 12.5, Damage = 26, Range = 6.8, Stand = 5.2, Windup = 0.6, Cooldown = 2.1, Sight = 40, Wall = 55, Bar = 4.4, Turn = 5, Wings = 0.3, Slam = { From = 9, Rest = 3.6, Windup = 1, Radius = 11, Over = 4.2, Damage = 30, Push = 44, Open = 2.4, Weak = 1.5 } },
	-- Only in the catacombs. Blink: rest before it jumps behind a shooter again. Guard: share of a shot from the front that gets through
	Wraith = { Health = 75, Speed = 12.5, Damage = 15, Range = 6.2, Stand = 4.8, Windup = 0.5, Cooldown = 1.7, Sight = 70, Blink = 4, Bar = 4.4 },
	Sentinel = { Health = 130, Speed = 8.5, Damage = 20, Range = 6.8, Stand = 5.2, Windup = 0.7, Cooldown = 2.1, Sight = 70, Guard = 0.2, Bar = 4.8 },
	Swarmer = { Health = 38, Speed = 16, Damage = 9, Range = 5, Stand = 3.6, Windup = 0.3, Cooldown = 1.3, Sight = 70, Hop = 0.8, Douse = true, Bar = 2.8 },
	Echo = { Health = 140, Speed = 13.5, Damage = 15, Range = 6, Stand = 4.6, Windup = 0.45, Cooldown = 1.5, Sight = 400, Bar = 4.2 },
	Bellwarden = { Health = 900, Speed = 8.5, Damage = 32, Range = 10, Stand = 7.5, Windup = 1.2, Cooldown = 3, Sight = 200, Bar = 9 },
	King = { Speed = 16.5, Damage = 55, Range = 8, Stand = 6, Windup = 0.5, Cooldown = 2.4, StaggerSeconds = 3.5, StaggerRange = 32 },
}

-- The catacombs under the graveyard
Config.Catacombs = {
	FireLevel = 3,
	Sigils = 2, -- break the seal, once in a run
	Rest = 10, -- nights until they open again after the Bellwarden fell
	CollapseSeconds = 45,
	DoorSeconds = 6, -- for the last ones to come into the Sanctum
	Forget = 25, -- seconds without anybody, then the rooms are as before
	Rooms = { -- how many for one person, and for every friend with them
		Bones = { Swarmer = { 3, 1 }, Wraith = { 1, 0.5 } },
		Fork = { Sentinel = { 1, 0.5 }, Wraith = { 2, 0.5 }, Swarmer = { 0, 1 } },
		Choir = { Sentinel = { 2, 0.5 }, Wraith = { 1, 0.5 }, Swarmer = { 3, 0.5 } },
	},
	Boss = {
		Health = { 2000, 1050 }, -- alone, and more for every friend. 900 fell in 14 seconds to a Knight's Blade
		Rest = { 2.2, 1.4 }, -- seconds between two blows, and below half of his health
		-- Warn: seconds in which everyone sees it coming. Clear: feet this high over the floor are over the ring
		Ring = { Warn = 1.3, Speed = 26, Reach = 34, Damage = 27, Clear = 4.6 },
		Arc = { Warn = 1.2, Radius = 16, Damage = 32 },
		Drop = { Warn = 1.3, Radius = 7, Damage = 37 },
		BraziersNeeded = 2,
		WeakSeconds = 12,
		WeakDamage = 1.5,
		BrazierRest = 8,
	},
	Stone = { Warn = 1.3, Radius = 4.5, Damage = 14 },
	Loot = {
		Certain = { Gold = { 2, 4 }, Powder = { 4, 8 }, Sigil = { 1, 2 }, Candle = { 3, 3 } },
		Chance = { Buckler = 0.35, Charm = 0.25, WardenLantern = 0.15 },
		Coffer = { Powder = { 1, 3 }, Iron = { 2, 4 }, Bandage = { 1, 2 } },
	},
}
-- Gear that nobody can craft
Config.Relics = {
	{ Id = "Buckler", Kind = "Gear", Name = "Bell-Bronze Buckler", Info = "Blows from the front hurt 45% less, and it stuns who strikes it" },
	{ Id = "Charm", Kind = "Gear", Name = "Crypt Charm", Info = "You hit stunned enemies 25% harder. A kill gives back your breath" },
	{ Id = "WardenLantern", Kind = "Gear", Name = "Warden's Lantern", Info = "Your lantern lasts three times as long" },
	{ Id = "Dawnglass", Kind = "Gear", Name = "Dawnglass", Info = "Your lantern stops the King from further away, and burns longer" },
}
Config.Dawnglass = { Reach = 1.35, Drain = 0.75 } -- how much further a lantern stops the King, and how fast it burns

-- Surprises. First: the nights between which each of them comes for the first time in a run. Again: so many
-- nights later once more. Never together with a raid or a special night
Config.FalseDawn = {
	First = { 5, 8 },
	Again = { 18, 30 },
	Starts = 36, -- seconds before the true dawn
	Glow = 8, -- how long the lie lasts
	Damage = 40, -- his blow in this night
	Grace = 2.2, -- seconds before his first blow
	Near = 24, -- he does not appear closer than this
	Sigils = 2, -- for whoever has the splinter already
}
Config.Stranger = {
	First = { 3, 5 },
	Again = { 8, 13 },
	FalseChance = 0.5,
	Arrives = 80, -- seconds before nightfall
	Acts = { 30, 46 }, -- seconds before dawn at which a false one throws off his hood
	LightReach = 15, -- a lantern this close shows his eyes
	Seat = Vector3.new(-9, 0, -12),
	Shop = Vector3.new(-13, 0, -17),
	SitLower = 1.1,
	Tough = 1.3, -- health of the false one
	Friends = 3, -- at most so many come with him, one for every player
	Spoils = { Inside = { Sigil = 2, GoldBar = 1 }, Outside = { Sigil = 1, IronBar = 2 } },
	Steals = { "Log", "Coal", "Iron", "Copper", "Gold", "Pelt" }, -- when nobody is awake to stop him
	Share = 0.4,
	Thanks = { Candle = 1, Bread = 2 },
	-- Price: the words on the button
	Goods = {
		{ Id = "Medkit", Name = "Medkit", Gives = 1, Cost = { Pelt = 3 }, Price = "3 pelts" },
		{ Id = "Candle", Name = "Sun-Tallow Candle", Gives = 1, Cost = { Coal = 6 }, Price = "6 coal" },
		{ Id = "Powder", Name = "4 Black Powder", Gives = 4, Cost = { Iron = 5 }, Price = "5 iron ore" },
		{ Id = "Silk", Name = "4 Spider Silk", Gives = 4, Cost = { Pelt = 4 }, Price = "4 pelts" },
		{ Id = "GoldBar", Name = "Gold Bar", Gives = 1, Cost = { IronBar = 3 }, Price = "3 iron bars" },
	},
	Rare = {
		{ Id = "Charm", Name = "Crypt Charm", Gear = true, Cost = { IronBar = 4 }, Price = "4 iron bars" },
		{ Id = "Buckler", Name = "Bell-Bronze Buckler", Gear = true, Cost = { IronBar = 6 }, Price = "6 iron bars" },
		{ Id = "WardenLantern", Name = "Warden's Lantern", Gear = true, Cost = { CopperBar = 4 }, Price = "4 copper bars" },
	},
}
Config.Echo = {
	Days = { 3, 9 }, -- it comes on the day its owner fell, but not before the first and not after the last
	Most = 2, -- in one run
	Rest = 3, -- nights between two of them
	Away = { 34, 210 }, -- from the edge of the light
	Near = 28, -- from here on you see whose face it is
	LightReach = 16,
	Seconds = 3, -- of light until it is at rest
	PerFriend = 0.4, -- so much more health for every friend
	Gift = { Medkit = 1, Sigil = 1 }, -- when it has nothing its owner needs
	Scraps = { Iron = 2, Bandage = 1 }, -- when it was fought down
}
Config.Buckler = { Guard = 0.55, Stun = 0.9 }
Config.Charm = { Damage = 1.25, Stamina = 20 }

-- Four lost children, each locked in a cave that is somewhere else in every run.
-- Level = Beacon level that opens the land around the cave. Keepers wear a collar in the
-- child's colour, and the last one to fall drops the key. Each child safe at the keep makes
-- 1 more night pass at dawn and helps in their own way.
Config.Children = {
	{ Name = "Wren", Color = Color3.fromRGB(214, 62, 54), Level = 2, Radius = { 225, 272 }, Keeper = "Wolf", Keepers = 3, Gift = "sounds the horn before a raid" },
	{ Name = "Tobin", Color = Color3.fromRGB(70, 128, 226), Level = 4, Radius = { 425, 472 }, Keeper = "AlphaWolf", Keepers = 2, Gift = "feeds the fire 5 logs every dawn" },
	{ Name = "Elsie", Color = Color3.fromRGB(238, 190, 62), Level = 5, Radius = { 520, 562 }, Keeper = "Bear", Keepers = 2, Gift = "picks 2 turnips every dawn" },
	{ Name = "Corin", Color = Color3.fromRGB(168, 172, 184), Level = 6, Radius = { 610, 648 }, Keeper = "Bear", Keepers = 3, Gift = "stores 2 iron and 2 coal every dawn" },
}
Config.WalkSpeed = 14
Config.CarrySpeed = 12.5 -- with a child on the back
Config.KeepersPerFriend = 1 -- extra keepers in every cave per extra player

Config.WolfCount = { 8, 12, 17, 23, 29, 36 } -- by Beacon level
Config.WolvesPerFriend = 2 -- more mouths need more meat
Config.GuardsPerCamp = 2 -- Oathbroken who guard the far camps and drop sigils, plus 1 per extra player
Config.GuardsReturn = 5 -- killed guards are back after this many nights
Config.RaidEvery = 12 -- a raid on nights 12, 24, 36...
Config.RaidPerPlayer = 3
Config.RaidGrowth = 0.25 -- every raid is this much bigger than the first
Config.RaidHealthGrowth = 0.05 -- its raiders are this much tougher
Config.RaidDamageGrowth = 0.03 -- and strike this much harder
Config.RaidMost = 22 -- never more raiders than this at once. After that they only get tougher
Config.RaidGoblins = 4 -- from the second raid on, every fourth raider is a goblin
Config.RaidOrcs = 3 -- and one orc comes for every so many raids
Config.RaidBoars = { From = 2, Every = 7 } -- war boars that charge the walls: from this raid on, every so many raiders
Config.RaidSpiders = { From = 3, Every = 5 }

-- Goblins roam in packs and orcs alone. Both fear the fire. How many packs and orcs, by Beacon level
Config.Goblins = { From = 1, Pack = 3, Packs = { 1, 2, 2, 3, 4, 5 }, Courage = 26, ScaredSeconds = 5 }
Config.Orcs = { From = 6, Count = { 0, 1, 2, 3, 4, 5 }, Inner = 130 }
Config.Boars = { From = 1, Count = { 1, 2, 3, 4, 5, 6 }, Inner = 90 }
Config.Spiders = { From = 3, Count = { 1, 2, 3, 4, 5, 6 }, Inner = 120 }
Config.Rooks = { From = 5, Count = { 0, 1, 2, 2, 3, 4 }, Inner = 130 }
Config.Gargoyles = { From = 7, Count = { 0, 0, 1, 2, 3, 3 }, Inner = 140 }
Config.Bears = { From = 3, Count = { 0, 1, 1, 2, 3, 4 }, Inner = 170 }
-- Most of them live in one region (Land). The others are anywhere
Config.Haunts = { Goblin = "Fen", Bear = "Fen", Orc = "Crags", Spider = "Ruins", Boar = "Hearthwood", Rook = "Crags", Gargoyle = "Ruins" }
Config.HauntShare = 0.7
Config.Asleep = 190 -- beasts further than this from everybody stand still. Nobody sees them, and it saves work
Config.Bog = 0.62 -- how fast people walk in the mud of the fen
-- Coal and iron from the bag wake an oathstone. Danger: it does not work while something hunts you this close
Config.Oathstone = { Cost = { Coal = 3, Iron = 2 }, Danger = 42 }
-- On some nights goblins sneak in, take something from the stockpile and run
Config.Thieves = { From = 2, Chance = 0.45, Amount = 2, Most = 4, Take = 3, Stock = 12, GiveUp = 45 }
Config.RaidTwoGates = 6 -- from this many raiders on, they come from two sides
Config.RaidWarning = 15

-- What is worth remembering for good. Each one gives a badge on Roblox and a charm on the lantern, only
-- for looks. Badge: the id from the Creator Dashboard. 0: there is no badge yet
Config.Deeds = {
	{ Id = "FirstNight", Name = "First Night", Info = "Survive your first night", Charm = "a glowing ember", Color = Color3.fromRGB(255, 150, 60), Badge = 3560888392285605 },
	{ Id = "BrightFire", Name = "Bright Fire", Info = "Grow the fire to level III", Charm = "a golden flame", Color = Color3.fromRGB(255, 208, 72), Badge = 92980931861955 },
	{ Id = "NotAlone", Name = "Not Alone", Info = "Bring a lost child home", Charm = "a red ribbon", Color = Color3.fromRGB(214, 62, 54), Badge = 1992258093950939 },
	{ Id = "TheWallHeld", Name = "The Wall Held", Info = "Survive a raid", Charm = "an iron shield", Color = Color3.fromRGB(176, 186, 202), Badge = 4419944034965174 },
}

-- The orders (Orders.luau, OrderView.client.luau): one gift and one price each, opened only by playing.
-- Open: what is counted (Profile.luau), never on a run that an admin changed
Config.Orders = {
	{ Id = "Woodsman", Name = "Woodsman", Ability = "Trees fall in half the blows", Price = "Your blows hurt foes 30% less", Open = { Kind = "Nights", Count = 1, Text = "Live through a night" }, Color = Color3.fromRGB(122, 160, 84) },
	{ Id = "Healer", Name = "Healer", Ability = "Friends rise twice as fast. Bandages heal half as much again", Price = "Carries no gunpowder weapons", Open = { Kind = "Care", Count = 10, Text = "Use bandages, or bring friends back" }, Color = Color3.fromRGB(226, 222, 206) },
	{ Id = "WolfFriend", Name = "Wolf-Friend", Ability = "A wolf walks and fights at your side", Price = "Wears no armour better than leather", Open = { Kind = "Wolves", Count = 25, Text = "Strike down wolves" }, Color = Color3.fromRGB(150, 150, 164) },
	{ Id = "Shieldbearer", Name = "Shieldbearer", Ability = "Rides out with a shield. Who strikes it is stunned", Price = "Walks 10% slower", Open = { Kind = "Raids", Count = 3, Text = "Live through raids" }, Color = Color3.fromRGB(90, 132, 200) },
	{ Id = "Lamplighter", Name = "Lamplighter", Ability = "The Gloom cannot hurt you while your lantern burns", Price = "Blows hurt you 20% more", Open = { Kind = "Children", Count = 3, Text = "Bring lost children home" }, Color = Color3.fromRGB(245, 190, 90) },
	{ Id = "Outrider", Name = "Outrider", Ability = "Runs faster, and twice as long", Price = "3 slots less in the bag", Open = { Kind = "Shards", Count = 2, Text = "Win shards of the crown" }, Color = Color3.fromRGB(200, 96, 70) },
}
Config.Order = {
	Tree = 2, Blow = 0.7, -- Woodsman
	Hold = 0.5, Heal = 1.5, -- Healer: share of the time it takes to bring somebody back, and what a bandage or a medkit gives
	Walk = 0.9, Stun = 2.4, -- Shieldbearer. Stun: longer than a wolf (1.5) waits between two bites, else it changes nothing
	Hurt = 1.2, LampWarn = 30, -- Lamplighter. LampWarn: a warning in the Gloom when the lantern has less than this
	Run = 1.15, Breath = 0.5, Bag = 3, -- Outrider
	-- Damage by the level of the craft table, Reach from its friend, Lost: from there it jumps back to them
	Wolf = { Damage = { 10, 14, 20, 28, 38 }, Cooldown = 1.6, Windup = 0.35, Bite = 6, Reach = 26, Speed = 25, Lost = 70, Collar = Vector3.new(0, 0.35, -1.05) },
}

-- Why somebody of this order cannot have this piece of gear, or nil
function Config.orderBars(player, id)
	local order = player:GetAttribute("Order")
	if order == "Healer" and Config.Guns[id] and Config.Guns[id].Powder then
		return "A Healer carries no gunpowder weapons"
	elseif order == "WolfFriend" then
		for _, slot in Config.Armour.Slots do
			if id == slot .. 2 or id == slot .. 3 then
				return "A Wolf-Friend wears nothing heavier than leather"
			end
		end
	end
	return nil
end

-- The first goals of a newcomer (Guide.luau), and what the card at the end of a run says
Config.Guide = { MapLogs = 3 }
Config.Endings = {
	Hunger = { "You starved", "Pick berries by day and roast meat over the fire. Eat before the food bar is empty" },
	Fog = { "The deadly fog took you", "Turn back when the air gets thick. A bigger fire pushes the fog away" },
	Cold = { "You froze", "Stay near a fire, or keep your lantern lit in the cold" },
	Trap = { "A trap got you", "Look at the floor before you walk into an old house" },
	Keg = { "A powder keg blew up beside you", "Light a keg and run. Nobody should stand close to it" },
	Wolf = { "A wolf got you", "Hit, step back, hit again. Use a bandage before the next fight" },
	AlphaWolf = { "The pack leader got you", "Fight it beside the fire or with a friend" },
	Bear = { "A bear got you", "Leave bears alone until you have a sword and armour" },
	Boar = { "A boar ran you down", "It scrapes the ground first. Step aside, and strike when it hits a tree" },
	Spider = { "A giant spider got you", "Step away when it rears up. A bandage stops the venom" },
	Rook = { "A cinder rook got you", "Step out of the red ring. It sits on the ground after its dive: strike then" },
	Gargoyle = { "A gargoyle got you", "Run or jump when it rises. Strike while its wings are down" },
	Goblin = { "Goblins got you", "They come in groups. Keep your back to a wall" },
	Orc = { "An orc got you", "It is slow. Step aside when it lifts its club, then hit" },
	Oathbroken = { "Raiders got you", "Build walls and traps before the next raid" },
	Traitor = { "The stranger betrayed you", "Look at him before you let him in: hold up your lantern, and listen" },
	Echo = { "Your own echo got you", "Do not strike it. Hold your lantern at it until it finds peace" },
	King = { "The Hollow King got you", "He fears light. Stay by the fire at night and carry a lit lantern" },
	Catacombs = { "The catacombs took you", "Go down with armour, bandages and friends" },
	RedAlpha = { "The Red Alpha got you", "It rests after every bite. Step aside, hit it then, and fight it beside a friend" },
	KingsNight = { "The Hollow King got you", "Hold your lantern at him until he kneels. Strike then, and step back when he rises" },
	Dead = { "The dead got you", "Keep your back to the fire. A shot makes a wraith jump behind you, so use a blade" },
	Hall = { "The Hollow King threw you out of his hall", "Fill your lantern at the fire bowls. Jump over the ring, step out of the red circles, strike when he kneels" },
	Won = { "The Hollow King has fallen", "Five new shards lie somewhere in the land" },
	Other = { "You fell in the dark", "Stay in the light at night and keep a bandage in your bag" },
}

return Config
