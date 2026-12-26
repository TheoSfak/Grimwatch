-- Test only: jumps to the last two raids again and again, with players geared as they are by then.
-- One line per raid in ServerStorage.RaidTrial: night, raiders, damage taken, falls, result.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local run = ReplicatedStorage:WaitForChild("RunState")
local mods = require(script.Parent.State).mods
local results = Instance.new("Folder")
results.Name = "RaidTrial"
results.Parent = ServerStorage

local damage, falls, raiders, lowest = 0, 0, 0, 100
local function watch(player)
	local health = 100
	player:GetAttributeChangedSignal("Health"):Connect(function()
		local now = player:GetAttribute("Health")
		if run:GetAttribute("Phase") == "Night" and now < health then
			damage += health - now
		end
		health = now
	end)
	player:GetAttributeChangedSignal("Status"):Connect(function()
		if player:GetAttribute("Status") == "Downed" then
			falls += 1
		end
	end)
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	watch(player)
end
workspace:WaitForChild("Enemies").ChildAdded:Connect(function(model)
	raiders += model.Name == "Oathbroken" and 1 or 0
end)
run:GetAttributeChangedSignal("BeaconFuel"):Connect(function()
	lowest = math.min(lowest, run:GetAttribute("BeaconFuel"))
end)

local level = tonumber(script:GetAttribute("Level")) or 3
local function gear()
	task.wait(1.5)
	-- The table is replaced at every new run, so read it again
	mods = require(script.Parent.State).mods
	mods.DamageTaken = level >= 3 and 0.75 or 1
	run:SetAttribute("BeaconFuel", 100)
	if run:GetAttribute("Night") < 5 then
		run:SetAttribute("Night", 5)
	end
	run:SetAttribute("Squire", "Safe")
	for _, player in Players:GetPlayers() do
		player:SetAttribute("HasSword", true)
		player:SetAttribute("Kit_Bandage", 2)
		player:SetAttribute("Health", 100)
		player:SetAttribute("Hunger", 90)
		player:SetAttribute("SatchelCap", Config.SatchelTiers[3])
	end
end

local last = ""
run:GetAttributeChangedSignal("Phase"):Connect(function()
	local phase = run:GetAttribute("Phase")
	if last == "Night" then
		local line = Instance.new("StringValue")
		local alive = 0
		for _, player in Players:GetPlayers() do
			alive += player:GetAttribute("Status") == "Alive" and 1 or 0
		end
		line.Value = string.format("raiders %d damage %.0f falls %d alive %d fuel %.0f %s", raiders, damage, falls, alive, lowest,
			alive == 0 and "LOST" or "held")
		line.Parent = results
	end
	last = phase
	damage, falls, raiders, lowest = 0, 0, 0, 100
	if phase == "Day" then
		task.spawn(gear)
	end
end)
