--!strict
-- Every balance number lives here. Change values here, not inside the systems.

local Config = {}

Config.TargetNight = 7 -- MVP goal. The full game raises this to 100.
Config.DaySeconds = 150
Config.NightSeconds = 90
Config.BellWindow = 60 -- the bell can be rung during the last N seconds of the day
Config.RestartDelay = 15

Config.Beacon = {
	StartFuel = 70,
	MaxFuel = 100,
	DrainDay = 0.15,
	DrainNight = 0.55,
	-- Fed = total fuel ever fed that is needed to reach the level
	Levels = {
		{ Fed = 0, SafeRadius = 42, WorldRadius = 140 },
		{ Fed = 150, SafeRadius = 50, WorldRadius = 230 },
		{ Fed = 450, SafeRadius = 58, WorldRadius = 330 },
	},
	GloomDamage = 6, -- per second outside WorldRadius
}

Config.Fuel = { Log = 12, Coal = 35 }

Config.Player = {
	MaxHealth = 100,
	MaxHunger = 100,
	HungerDrain = 0.28,
	StarveDamage = 2,
	RegenPerSecond = 1, -- only while hunger is above RegenHunger
	RegenHunger = 50,
	DownedSeconds = 30,
	ReviveHealth = 40,
	LanternMax = 100,
	LanternDrain = 3,
	LanternRecharge = 12,
	LanternStaggerCost = 20,
}

Config.SatchelTiers = { 5, 15, 30 }

-- Items that use satchel space
Config.Items = {
	Log = { Name = "Log", Color = Color3.fromRGB(134, 92, 56) },
	Coal = { Name = "Coal", Color = Color3.fromRGB(45, 45, 52) },
	Iron = { Name = "Iron", Color = Color3.fromRGB(150, 158, 170) },
	Pelt = { Name = "Pelt", Color = Color3.fromRGB(120, 104, 92) },
	RawMeat = { Name = "Raw Meat", Color = Color3.fromRGB(196, 74, 74) },
	CookedMeat = { Name = "Cooked Meat", Color = Color3.fromRGB(150, 84, 44) },
}
Config.ItemOrder = { "Log", "Coal", "Iron", "Pelt", "RawMeat", "CookedMeat" }
Config.StockItems = { "Log", "Coal", "Iron", "Pelt" }

Config.Food = {
	RawMeat = { Hunger = 15, Health = -10 },
	CookedMeat = { Hunger = 45, Health = 5 },
}

-- Costs are paid from the shared stockpile at the Forge
Config.Recipes = {
	{ Id = "Sword", Name = "Iron Sword", Info = "Double damage against enemies", Cost = { Log = 4, Iron = 3 } },
	{ Id = "Satchel2", Name = "Large Satchel", Info = "Carry 15 items", Cost = { Pelt = 2, Iron = 2 } },
	{ Id = "Satchel3", Name = "Grand Satchel", Info = "Carry 30 items", Cost = { Pelt = 5, Iron = 6 } },
	{ Id = "Bandage", Name = "Bandage", Info = "Heals 50 health", Cost = { Pelt = 1 } },
	{ Id = "Palisade", Name = "Palisade", Info = "A wall that blocks raiders", Cost = { Log = 6 } },
	{ Id = "TorchStake", Name = "Torch Stake", Info = "A small safe light in the dark", Cost = { Log = 2, Coal = 1 } },
}
Config.BandageHeal = 50
Config.TorchStake = { Radius = 14, Seconds = 180 }
Config.PalisadeHealth = 120

Config.Weapons = {
	Axe = { Enemy = 12, Tree = 1, Range = 9, Cooldown = 0.55 },
	Sword = { Enemy = 25, Tree = 0, Range = 10, Cooldown = 0.5 },
}
Config.TreeHits = 4
Config.LogsPerTree = 2

Config.Vows = {
	{
		{ Id = "DeepRoots", Name = "Deep Roots", Info = "The Beacon burns 25% slower" },
		{ Id = "HeavyCleave", Name = "Heavy Cleave", Info = "Every tree drops 1 more log" },
	},
	{
		{ Id = "IronBlood", Name = "Iron Blood", Info = "Everyone takes 25% less damage" },
		{ Id = "LongLight", Name = "Long Light", Info = "Lanterns drain half as fast" },
	},
}
Config.VowSeconds = 20

Config.Enemies = {
	Wolf = { Health = 45, Speed = 15, Damage = 9, Range = 6, Cooldown = 1.2, Sight = 45 },
	Oathbroken = { Health = 70, Speed = 12, Damage = 14, Range = 7, Cooldown = 1.5, Sight = 400 },
	King = { Speed = 17, Damage = 45, Range = 8, Cooldown = 2.2, StaggerSeconds = 3.5, StaggerRange = 32 },
}
Config.WolfCount = { 4, 7, 10 } -- by Beacon level
Config.RaidEvery = 3 -- raids on nights 3, 6, 9...
Config.RaidBase = 2
Config.RaidWarning = 15

return Config
