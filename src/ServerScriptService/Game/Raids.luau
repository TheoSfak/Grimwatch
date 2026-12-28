-- When the raids come. Every 12 nights, but a ride can change that (Crown.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)

local Raids = {}

local every = Config.RaidEvery
local early = nil -- one more raid on this night, for the shard of the captain

function Raids.every()
	return every
end

-- Nights from now until a raid falls, at least 1
function Raids.left()
	local night = State.get("Night")
	local left = every - night % every
	return early and math.max(math.min(left, early - night), 1) or left
end

local function publish()
	State.set("RaidIn", Raids.left())
end

function Raids.set(nights, at)
	every, early = nights or Config.RaidEvery, at
	publish()
end

-- The early raid has passed, or its night was another kind of night
function Raids.earlyIsOver()
	return early ~= nil and State.get("Night") >= early
end

-- number: the night that falls, nights: how many it counts for. Returns 1 for the first raid, 2 for
-- the second... or nil
function Raids.due(number, nights)
	local last = number - 1 + nights
	if early and last >= early then
		return math.max(last // every, 1)
	end
	local raid = last // every
	return raid > (number - 1) // every and raid or nil
end

State.run:GetAttributeChangedSignal("Night"):Connect(publish)
publish()

return Raids
