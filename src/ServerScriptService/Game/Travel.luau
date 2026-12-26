-- Takes players from the lobby to a keep of their own, and back.

local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")

local TRIES = 4

local Travel = {}
local lost = {} -- player -> how often the journey failed at the last moment
local onStranded

-- Returns true when Roblox took them over. They leave a few seconds later
local function send(players, options)
	if game.PlaceId == 0 then
		return false, "This copy is not on Roblox"
	end
	local ok, problem
	for try = 1, TRIES do
		local here = {}
		for _, player in players do
			if player.Parent then
				table.insert(here, player)
			end
		end
		if #here == 0 then
			return true
		end
		ok, problem = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, here, options)
		if ok then
			return true
		end
		warn("[Grimwatch] Travel failed: " .. tostring(problem))
		if try < TRIES then
			task.wait(try)
		end
	end
	return false, problem
end

-- size: how many the wagon was meant for
function Travel.toKeep(players, size)
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false)
	options:SetTeleportData({ Keep = true, Size = size, Riders = #players })
	return send(players, options)
end

function Travel.toLobby(player)
	local options = Instance.new("TeleportOptions")
	options:SetTeleportData({ Lobby = true })
	return send({ player }, options)
end

-- callback(player): Roblox gave up on this player, who is still here
function Travel.setup(callback)
	onStranded = callback
	TeleportService.TeleportInitFailed:Connect(function(player, result, message, _, options)
		warn("[Grimwatch] Travel failed for one player: " .. result.Name .. " " .. tostring(message))
		lost[player] = (lost[player] or 0) + 1
		if lost[player] < TRIES and (result == Enum.TeleportResult.Flooded or result == Enum.TeleportResult.Failure) then
			task.wait(result == Enum.TeleportResult.Flooded and 12 or 2)
			if player.Parent and send({ player }, options) then
				return
			end
		end
		lost[player] = nil
		if player.Parent and onStranded then
			onStranded(player)
		end
	end)
end

function Travel.forget(player)
	lost[player] = nil
end

return Travel
