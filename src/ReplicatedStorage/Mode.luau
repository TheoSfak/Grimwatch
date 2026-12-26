-- One place, two kinds of server. Everyone arrives in a lobby. A wagon takes its riders to a
-- reserved server of the same place, and there the run is played.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Mode = {}

-- Server only, once. In Studio a server cannot tell what it is, so there the first player's
-- ticket decides. Workspace.StudioMode = "Match" or "Lobby" skips that for tests
function Mode.decide()
	local mode = "Lobby"
	if RunService:IsStudio() then
		mode = workspace:GetAttribute("StudioMode")
		if not mode then
			local first = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
			local ticket = first:GetJoinData().TeleportData
			mode = type(ticket) == "table" and ticket.Keep and "Match" or "Lobby"
		end
	elseif game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0 then
		mode = "Match"
	end
	ReplicatedStorage:SetAttribute("Mode", mode)
	return mode
end

function Mode.isLobby()
	while not ReplicatedStorage:GetAttribute("Mode") do
		ReplicatedStorage:GetAttributeChangedSignal("Mode"):Wait()
	end
	return ReplicatedStorage:GetAttribute("Mode") == "Lobby"
end

return Mode
