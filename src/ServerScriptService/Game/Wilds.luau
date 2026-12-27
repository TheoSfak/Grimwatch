-- What the land does by itself: rain, and the noise that draws wolves.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Enemies = require(script.Parent.Enemies)

local Wilds = {}

local rng = Random.new()

-- Noise -----------------------------------------------------------------------------

local spots = {} -- { At, Level }
local quietUntil = 0

local function nearestSpot(position)
	local best, bestDistance = nil, Config.Noise.Merge
	for _, spot in spots do
		local distance = State.flatDistance(spot.At, position)
		if distance < bestDistance then
			best, bestDistance = spot, distance
		end
	end
	return best
end

-- most: work alone never gets louder than this, so chopping is safe and only a shot or a trap calls the pack
function Wilds.noise(position, amount, most)
	local spot = nearestSpot(position)
	if not spot then
		spot = { At = position, Level = 0 }
		table.insert(spots, spot)
	end
	spot.At = position
	spot.Level = math.max(spot.Level, math.min(spot.Level + amount, most or 100))
end

local function callPack(spot)
	quietUntil = os.clock() + Config.Noise.Rest
	State.notify("That was loud. Wolves are coming!", "danger")
	State.fx("howl", spot.At + Vector3.new(0, 4, 0))
	local size = Config.Noise.Pack + math.floor(State.get("Night") / 20)
	local around = rng:NextNumber(0, math.pi * 2)
	for i = 1, size do
		local angle = around + i * 0.35
		local at = Items.groundAt(spot.At.X + math.cos(angle) * 62, spot.At.Z + math.sin(angle) * 62)
		Enemies.spawnPack(at, spot.At)
	end
end

local function stepNoise(dt)
	for i = #spots, 1, -1 do
		local spot = spots[i]
		if spot.Level >= 100 and os.clock() >= quietUntil then
			table.remove(spots, i)
			callPack(spot)
		else
			spot.Level -= Config.Noise.Fade * dt
			if spot.Level <= 0 then
				table.remove(spots, i)
			end
		end
	end
	for _, player in State.alivePlayers() do
		local spot = nearestSpot(State.rootOf(player).Position)
		local level = spot and math.floor(spot.Level / 5 + 0.5) * 5 or 0
		if player:GetAttribute("Noise") ~= level then
			player:SetAttribute("Noise", level)
		end
	end
end

-- Rain ------------------------------------------------------------------------------

local nextRain, rainEnds = math.huge, nil

local function stepRain()
	local now = os.clock()
	if rainEnds then
		if now >= rainEnds then
			rainEnds = nil
			nextRain = now + rng:NextNumber(Config.Rain.Every[1], Config.Rain.Every[2])
			State.set("Raining", false)
			State.notify("The rain stops", "info")
		end
	elseif now >= nextRain then
		nextRain = math.huge
		rainEnds = now + rng:NextNumber(Config.Rain.Seconds[1], Config.Rain.Seconds[2])
		State.set("Raining", true)
	elseif now >= nextRain - Config.Rain.Warning and not State.get("RainComing") then
		State.set("RainComing", true)
		State.notify("Dark clouds. Find a roof or stay by the fire", "info")
		State.fx("thunder", Vector3.new(0, 60, 0))
	end
	if rainEnds and State.get("RainComing") then
		State.set("RainComing", false)
	end
end

function Wilds.toggleRain()
	if rainEnds then
		rainEnds = 0
		return false
	end
	nextRain = 0
	return true
end

-- No rain for so many seconds
function Wilds.dry(seconds)
	if rainEnds then
		rainEnds = 0
	end
	nextRain = math.max(nextRain, os.clock() + seconds + Config.Rain.Warning)
	State.set("RainComing", false)
end

function Wilds.step(dt)
	stepNoise(dt)
	stepRain()
end

function Wilds.reset()
	table.clear(spots)
	quietUntil, rainEnds = 0, nil
	nextRain = os.clock() + rng:NextNumber(Config.Rain.First[1], Config.Rain.First[2])
	State.set("Raining", false)
	State.set("RainComing", false)
end

return Wilds
