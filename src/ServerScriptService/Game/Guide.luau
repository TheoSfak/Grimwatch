-- One goal at a time for newcomers: whoever has never survived a night. GoalLine.client.luau shows the
-- line and the arrow by the attribute "Goal". It ends for good after the first night.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Measure = require(script.Parent.Measure)
local Crown = require(script.Parent.Crown)
local Records = require(script.Parent.Records)

local Guide = {}

local new = {} -- player -> what they have already done: { Wood, Food, Hunger }

-- Looks up the best run of this player. Yields
function Guide.greet(player)
	local best = Records.of(player.UserId, "Nights")
	if not player.Parent then
		return
	end
	player:SetAttribute("Best", best or 0)
	if best == 0 then
		new[player] = {}
		Measure.begin(player, Measure.Steps.Keep)
	end
end

local function carriesFood(player)
	for _, id in Config.EatOrder do
		if Items.count(player, id) > 0 then
			return true
		end
	end
	return false
end

-- A friend's work counts too: nobody has to do again what the team has done
local function goalOf(player, done)
	if not State.isAlive(player) or not State.isRunning() or player:GetAttribute("Below") then
		return ""
	end
	if Items.count(player, "Log") > 0 or State.get("Stock_Log") > 0 or State.get("BeaconFed") > 0 then
		done.Wood = true
		Measure.step(player, Measure.Steps.Log)
	end
	if (player:GetAttribute("FedLogs") or 0) > 0 or State.get("BeaconLevel") >= 2 then
		Measure.step(player, Measure.Steps.Fire)
	end
	local hunger = player:GetAttribute("Hunger") or 0
	if not done.Food and (carriesFood(player) or hunger > (done.Hunger or hunger) + 1) then
		done.Food = true
		Measure.event(player, "FirstFood")
	end
	done.Hunger = hunger

	if State.isNight() then
		Measure.step(player, Measure.Steps.Night)
		return "Stay"
	elseif State.get("PhaseEndsAt") - workspace:GetServerTimeNow() <= Config.DuskSeconds then
		return "Light"
	elseif not done.Wood then
		return "Wood"
	elseif State.get("BeaconLevel") < 2 then
		return "Fire"
	elseif not done.Food then
		return "Food"
	elseif State.get("Built_Map") < 1 then
		return "Map"
	end
	return ""
end

function Guide.step()
	for player, done in new do
		local goal = goalOf(player, done)
		if player:GetAttribute("Goal") ~= goal then
			player:SetAttribute("Goal", goal)
		end
	end
end

function Guide.newRun()
	for player in new do
		new[player] = {}
	end
end

-- After Records has counted the night
function Guide.dawn()
	for player in new do
		-- Whoever joined in the night is not here yet and still has everything to learn
		if player:GetAttribute("Status") ~= "Dead" and Records.played(player, State.get("Night")) > 0 then
			new[player] = nil
			player:SetAttribute("Goal", "")
			Measure.step(player, Measure.Steps.Night)
			Measure.step(player, Measure.Steps.Dawn)
		end
	end
end

-- What the card at the end of a run shows to this player
function Guide.card(player)
	local fell = player:GetAttribute("FellTo") or ""
	local ending = Config.Endings[fell] or Config.Endings.Other
	local nights = Records.played(player, State.get("Night"))
	local best = player:GetAttribute("Best") or 0
	local record = nights > best and not Records.spoiled()
	if record then
		player:SetAttribute("Best", nights)
	end
	Measure.event(player, "RunEnded", nights, fell ~= "" and fell or "Other")
	local crown = Crown.card(player)
	if crown and crown.KingFell then
		ending = Config.Endings.Won
	end
	return {
		Crown = crown,
		Nights = State.get("Night"),
		Cause = ending[1],
		Tip = ending[2],
		Level = State.get("BeaconLevel"),
		Fed = State.get("BeaconFed"),
		NextFed = State.get("BeaconNextFed"),
		Best = math.max(best, record and nights or 0),
		Record = record,
	}
end

Players.PlayerRemoving:Connect(function(player)
	new[player] = nil
end)

return Guide
