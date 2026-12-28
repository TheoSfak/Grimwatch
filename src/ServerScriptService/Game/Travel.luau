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

-- size: how many the wagon was meant for. aim: what they ride for, crown: which one of the host (Crown.luau)
function Travel.toKeep(players, size, aim, crown)
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false)
	local home = game.PrivateServerOwnerId ~= 0 and game.PrivateServerId or nil -- somebody's private lobby
	local orders = {} -- what each of them chose (Profile.luau)
	for _, player in players do
		orders[tostring(player.UserId)] = player:GetAttribute("Order") or ""
	end
	options:SetTeleportData({ Keep = true, Size = size, Riders = #players, Home = home, Aim = aim, Crown = crown, Orders = orders })
	return send(players, options)
end

local function publicLobby()
	local options = Instance.new("TeleportOptions")
	options:SetTeleportData({ Lobby = true })
	return options
end

-- The private lobby this player came from, if any
function Travel.homeOf(player)
	local ticket = player:GetJoinData().TeleportData
	local home = type(ticket) == "table" and ticket.Home
	return type(home) == "string" and home ~= "" and home or nil
end

-- Back to where the wagon left from. A private lobby may be closed by now, then to a public one
function Travel.toLobby(player)
	local home = Travel.homeOf(player)
	if home then
		local options = publicLobby()
		options.VipServerId = home
		if send({ player }, options) then
			return true
		end
	end
	return send({ player }, publicLobby())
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
		if options and options.VipServerId ~= "" and player.Parent and send({ player }, publicLobby()) then
			return
		end
		if player.Parent and onStranded then
			onStranded(player)
		end
	end)
end

function Travel.forget(player)
	lost[player] = nil
end

return Travel
