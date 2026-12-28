-- The lobby: five wagons, and each of them is a room. The first to climb on is the host and picks
-- how many ride, 1 to 5. When the seats are taken, the time is up, or the host says so, the wagon
-- rolls away and its riders wake up in a keep of their own.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local OrderLook = require(ReplicatedStorage:WaitForChild("OrderLook"))
local Boards = require(script.Parent.Boards)
local LobbyBuilder = require(script.Parent.LobbyBuilder)
local Travel = require(script.Parent.Travel)
local Measure = require(script.Parent.Measure)
local Records = require(script.Parent.Records)
local Profile = require(script.Parent.Profile)

local L = Config.Lobby
local Lobby = {}

local rooms = {}
local rides = {} -- player -> room
local mayBoard = {} -- player -> when they can climb on again
local remotes = {}

local function now()
	return workspace:GetServerTimeNow()
end

local function notice(text, kind, player)
	if player then
		remotes.Notice:FireClient(player, text, kind or "info")
	else
		remotes.Notice:FireAllClients(text, kind or "info")
	end
end

local function sound(name, position)
	remotes.Fx:FireAllClients(name, position)
end

local function humanoidOf(player)
	return player.Character and player.Character:FindFirstChildOfClass("Humanoid")
end

local function count(room)
	return #room.Riders
end

local function show(room)
	local model = room.Model
	model:SetAttribute("State", room.State)
	model:SetAttribute("Size", room.Size)
	model:SetAttribute("Count", count(room))
	model:SetAttribute("HostId", room.Host and room.Host.UserId or 0)
	model:SetAttribute("HostName", room.Host and room.Host.DisplayName or "")
	model:SetAttribute("FriendsOnly", room.FriendsOnly)
	model:SetAttribute("LeavesAt", room.LeavesAt)
	model:SetAttribute("Aim", room.Aim)
end

local function empty(room)
	room.State = "Empty"
	room.Size = 0
	room.Host = nil
	room.Aim = "" -- the shard they ride for, "" = only nights
	room.FriendsOnly = false
	room.LeavesAt = 0
	room.ChooseBy = 0
	room.LeftAt = nil
end

-- The clock runs while others can still come, and jumps ahead when every seat is taken
local function setClock(room)
	if count(room) >= room.Size then
		room.LeavesAt = now() + (room.Size == 1 and L.AloneSeconds or L.FullSeconds)
	else
		room.LeavesAt = math.max(room.WaitUntil, now() + 8)
	end
end

local function freeSeat(room)
	for _, seat in room.Seats do
		if not room.Taken[seat] then
			return seat
		end
	end
	return nil
end

local function climbOff(player, stay)
	local room = rides[player]
	if not room then
		return
	end
	rides[player] = nil
	mayBoard[player] = os.clock() + 2
	table.remove(room.Riders, table.find(room.Riders, player))
	for seat, rider in room.Taken do
		if rider == player then
			room.Taken[seat] = nil
			-- Sit = false alone does not always let go
			local weld = seat:FindFirstChild("SeatWeld")
			if weld then
				weld:Destroy()
			end
		end
	end
	if player.Parent then
		player:SetAttribute("Wagon", 0)
		local humanoid = humanoidOf(player)
		if humanoid and not stay then
			humanoid.Sit = false
			humanoid.JumpHeight = StarterPlayer.CharacterJumpHeight
			humanoid.JumpPower = StarterPlayer.CharacterJumpPower
			local character = player.Character
			task.delay(0.1, function()
				if character.Parent and not rides[player] then
					character:PivotTo(room.Exit)
				end
			end)
		end
	end
	if room.State == "Leaving" then
		show(room) -- leave() clears the wagon when everyone is gone
		return
	end
	if count(room) == 0 then
		empty(room)
	else
		if room.Host == player then
			room.Host = room.Riders[1]
			notice("You lead the wagon now", "info", room.Host)
			if room.State == "Choosing" then
				room.ChooseBy = now() + L.ChooseSeconds
			end
		end
		if room.State == "Open" then
			setClock(room)
		end
	end
	show(room)
end

local function areFriends(host, player)
	if host.PartyId ~= "" and host.PartyId == player.PartyId then
		return true
	end
	local ok, friends = pcall(host.IsFriendsWithAsync, host, player.UserId)
	return ok and friends
end

local function climbOn(player, room)
	mayBoard[player] = os.clock() + 2.5
	if room.State == "Leaving" then
		return
	end
	if room.State == "Choosing" then
		notice(room.Host.DisplayName .. " is still choosing", "info", player)
		return
	end
	if room.State == "Open" then
		if count(room) >= room.Size then
			notice("This wagon is full", "danger", player)
			return
		end
		if room.FriendsOnly and not areFriends(room.Host, player) then
			notice("Only friends of " .. room.Host.DisplayName .. " can ride here", "danger", player)
			return
		end
		-- Asking Roblox about friends takes a moment, so look again
		if room.State ~= "Open" or count(room) >= room.Size or rides[player] or not player.Parent then
			return
		end
	end
	local humanoid = humanoidOf(player)
	local seat = freeSeat(room)
	if not humanoid or humanoid.Health <= 0 or not seat then
		return
	end
	rides[player] = room
	room.Taken[seat] = player
	table.insert(room.Riders, player)
	seat:Sit(humanoid)
	player:SetAttribute("Wagon", room.Number)
	player:SetAttribute("SatDownAt", os.clock())
	sound("creak", seat.Position)
	Measure.step(player, Measure.Steps.Wagon)
	if room.State == "Empty" then
		room.State = "Choosing"
		room.Host = player
		room.ChooseBy = now() + L.ChooseSeconds
	elseif count(room) >= room.Size then
		setClock(room)
		sound("ping", seat.Position)
	end
	show(room)
end

local function leave(room)
	if room.State ~= "Open" or count(room) == 0 then
		return
	end
	room.State = "Leaving"
	room.LeavesAt = 0
	show(room)
	sound("reviveBell", room.Exit.Position)
	sound("creak", room.Exit.Position)
	for _, player in room.Riders do
		local humanoid = humanoidOf(player)
		if humanoid then
			humanoid.JumpHeight = 0 -- nobody jumps off a rolling wagon
			humanoid.JumpPower = 0
		end
	end
	task.wait(L.RollSeconds)
	local riders = table.clone(room.Riders)
	if #riders == 0 then
		empty(room)
		show(room)
		return
	end
	local ok, problem = Travel.toKeep(riders, room.Size, room.Aim, Profile.crowns(room.Host or riders[1]) + 1)
	if ok then
		-- They go one after the other. Whoever is still here after a while is let off
		local patience = os.clock() + 25
		while count(room) > 0 and os.clock() < patience do
			task.wait(0.5)
		end
	else
		task.wait(1.5)
	end
	for _, player in table.clone(room.Riders) do
		notice(problem and "The wagon could not leave: " .. tostring(problem) or "The wagon got stuck. Try again", "danger", player)
		climbOff(player)
	end
	empty(room)
	show(room)
end

-- Every shard can be hunted by everyone. The crown itself only by who holds all five
local function mayAim(player, aim)
	local own = Profile.shards(player) or {}
	local all, known = true, aim == ""
	for _, info in Config.Crown.List do
		known = known or info.Id == aim
		all = all and (info.Id == "King" or own[info.Id] == true)
	end
	return known and (aim ~= "King" or all)
end

local actions = {}

function actions.Open(player, room, size, friendsOnly, aim)
	if room.Host ~= player or (room.State ~= "Choosing" and room.State ~= "Open") then
		return
	end
	if type(size) ~= "number" or size % 1 ~= 0 or size < math.max(1, count(room)) or size > #room.Seats then
		return
	end
	room.Size = size
	room.Aim = mayAim(player, aim) and aim or ""
	room.FriendsOnly = friendsOnly == true and size > 1
	room.State = "Open"
	room.WaitUntil = now() + (room.FriendsOnly and L.FriendsSeconds or L.WaitSeconds)
	setClock(room)
	show(room)
	sound("place", room.Exit.Position)
end

function actions.Go(player, room)
	if room.Host == player then
		leave(room)
	end
end

function actions.Leave(player, room)
	if room.State ~= "Leaving" then
		climbOff(player)
	end
end

local function step()
	for player, room in rides do
		local humanoid = humanoidOf(player)
		local seated = humanoid and humanoid.SeatPart and room.Taken[humanoid.SeatPart] == player
		-- Jumping off is as good as the button
		if not seated and room.State ~= "Leaving" and os.clock() - (player:GetAttribute("SatDownAt") or 0) > 0.8 then
			climbOff(player)
		end
	end
	for _, room in rooms do
		if room.State == "Choosing" and now() > room.ChooseBy then
			notice("Somebody else wants to ride. Climb on again when you know how many play", "info", room.Host)
			climbOff(room.Host)
		elseif room.State == "Open" and room.LeavesAt > 0 and now() >= room.LeavesAt then
			task.spawn(leave, room)
		end
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character and character.PrimaryPart and not rides[player] and os.clock() > (mayBoard[player] or 0) then
			for _, room in rooms do
				local at = room.Board.CFrame:PointToObjectSpace(character.PrimaryPart.Position)
				local half = room.Board.Size / 2
				if math.abs(at.X) < half.X and math.abs(at.Y) < half.Y and math.abs(at.Z) < half.Z then
					task.spawn(climbOn, player, room)
					break
				end
			end
		end
	end
end

function Lobby.run()
	-- The sound script wants the same things here as in a run
	local run = Instance.new("Folder")
	run.Name = "RunState"
	run:SetAttribute("Phase", "Lobby")
	local shared = Instance.new("Folder")
	shared.Name = "Remotes"
	local own = Instance.new("Folder")
	own.Name = "LobbyRemotes"
	for name, info in { Fx = { "UnreliableRemoteEvent", shared }, Action = { "RemoteEvent", own }, Notice = { "RemoteEvent", own } } do
		local remote = Instance.new(info[1])
		remote.Name = name
		remote.Parent = info[2]
		remotes[name] = remote
	end

	for number, model in LobbyBuilder.build() do
		local room = { Number = number, Model = model, Riders = {}, Taken = {}, Seats = {}, Board = model.Board }
		for index = 1, 5 do
			room.Seats[index] = model["Seat" .. index]
		end
		room.Exit = model.Board.CFrame * CFrame.new(0, 0, model.Board.Size.Z / 2 + 3)
		empty(room)
		model:SetAttribute("Number", number)
		show(room)
		rooms[number] = room
	end
	run.Parent = ReplicatedStorage
	shared.Parent = ReplicatedStorage
	own.Parent = ReplicatedStorage
	Boards.run()

	remotes.Action.OnServerEvent:Connect(function(player, name, ...)
		local room = rides[player]
		local action = type(name) == "string" and actions[name]
		if room and action then
			action(player, room, ...)
		end
	end)
	Travel.setup(function(player)
		notice("The journey failed. Try again", "danger", player)
		climbOff(player)
	end)

	local function arrive(player)
		player:SetAttribute("Wagon", 0)
		player:GetAttributeChangedSignal("Order"):Connect(function()
			OrderLook.wear(player.Character, player:GetAttribute("Order"))
		end)
		task.spawn(function()
			if Records.of(player.UserId, "Nights") == 0 and player.Parent then
				Measure.begin(player, Measure.Steps.Lobby)
			end
		end)
		player.CharacterAdded:Connect(function(character)
			if rides[player] then
				climbOff(player, true)
			end
			character:WaitForChild("UpperTorso", 10)
			OrderLook.wear(character, player:GetAttribute("Order"))
			character:WaitForChild("Humanoid").Died:Once(function()
				task.wait(3)
				if player.Parent then
					pcall(player.LoadCharacterAsync, player)
				end
			end)
		end)
		pcall(player.LoadCharacterAsync, player)
	end
	Players.PlayerAdded:Connect(arrive)
	Players.PlayerRemoving:Connect(function(player)
		climbOff(player)
		mayBoard[player] = nil
		Travel.forget(player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(arrive, player)
	end

	while true do
		task.wait(0.15)
		step()
	end
end

return Lobby
