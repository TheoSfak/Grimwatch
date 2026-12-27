-- Admin commands, in the lobby and in a run. The owner of the game is always an admin. The owner
-- makes others an admin: that is saved, and every server hears of it at once.
-- A command comes from the panel (AdminPanel.client.luau) or from the chat: "/a give me Log 5".
-- Everything is checked here. What the client shows or sends is never trusted.

local DataStoreService = game:GetService("DataStoreService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local TextChatService = game:GetService("TextChatService")
local TextService = game:GetService("TextService")

local Admin = {}

local TOPIC = "GrimwatchAdmin"
local PAUSE = 0.2 -- seconds between two commands of one admin
-- Seconds between two messages of one writer. Roblox advises 60 for any text that others see. If it takes
-- the messages for a conversation, it limits text in the whole game: docs/en-us/ui/temporary-limits
local SAY_PAUSE = 60
local GLOBAL_PAUSE = 5 -- as the owner of the game asked
local TEXT_MOST = 150
local LOG_MOST = 50

local remote
local run_ = nil -- only in a run: what changes the run (AdminRun.luau)
local commands = {} -- in the order of the panel
local byName = {}
local roles = {} -- player -> "Owner", "Admin" or ""
local lastCommand = {}
local lastSay, lastGlobal = {}, {} -- UserId -> when
local serverLog = {}
local unsaved = {} -- userId -> lines of the log that are not written yet
local silenced = {} -- userId -> until when

-- Saved data ---------------------------------------------------------------------------
-- One key for each admin. In Studio nothing is written: it stays in memory

local memory = { Admins = {}, AdminLog = {} }

local function keyOf(userId)
	return "User_" .. userId
end

local function try(callback, ...)
	local result
	for attempt = 1, 3 do
		result = table.pack(pcall(callback, ...))
		if result[1] then
			break
		end
		task.wait(attempt)
	end
	if not result[1] then
		warn("[Grimwatch] Admin: " .. tostring(result[2]))
	end
	return table.unpack(result, 1, result.n)
end

local function read(name, userId)
	if RunService:IsStudio() then
		return true, memory[name][keyOf(userId)]
	end
	return try(function()
		return (DataStoreService:GetDataStore(name):GetAsync(keyOf(userId)))
	end)
end

-- change gets the old value and returns the new one
local function write(name, userId, change)
	if RunService:IsStudio() then
		memory[name][keyOf(userId)] = change(memory[name][keyOf(userId)])
		return true
	end
	return try(function()
		DataStoreService:GetDataStore(name):UpdateAsync(keyOf(userId), function(old)
			return change(old), { userId }
		end)
	end)
end

local function erase(name, userId)
	if RunService:IsStudio() then
		memory[name][keyOf(userId)] = nil
		return true
	end
	return try(function()
		DataStoreService:GetDataStore(name):RemoveAsync(keyOf(userId))
	end)
end

local function savedAdmins()
	local list = {}
	if RunService:IsStudio() then
		for key in memory.Admins do
			table.insert(list, tonumber(string.sub(key, 6)))
		end
		return true, list
	end
	local ok = try(function()
		table.clear(list)
		local pages = DataStoreService:GetDataStore("Admins"):ListKeysAsync("User_", 50, "", true)
		while true do
			for _, key in pages:GetCurrentPage() do
				table.insert(list, tonumber(string.sub(key.KeyName, 6)))
			end
			if pages.IsFinished then
				return
			end
			pages:AdvanceToNextPageAsync()
		end
	end)
	return ok, list
end

-- Who may do what ------------------------------------------------------------------------

local studioOwner = nil -- a file has no owner, so in Studio the first one to come is it
local function isOwner(userId)
	if game.CreatorType == Enum.CreatorType.User and game.CreatorId > 0 then
		return userId == game.CreatorId
	end
	if RunService:IsStudio() then
		studioOwner = studioOwner or userId
		return userId == studioOwner
	end
	return false
end

local RANK = { Owner = 2, Admin = 1 }
local function rank(player)
	return RANK[roles[player]] or 0
end

local function mayUse(player, command)
	return rank(player) >= (command.Owner and 2 or 1) and (not command.RunOnly or run_ ~= nil)
end

local function sendRole(player)
	local list = {}
	for _, command in commands do
		if mayUse(player, command) then
			table.insert(list, { Name = command.Name, Args = command.Args, Info = command.Info, Tab = command.Tab, Owner = command.Owner == true })
		end
	end
	remote:FireClient(player, "Role", roles[player] or "", list)
end

local function powersOff(player)
	for _, name in { "Flying", "Hidden", "God", "AdminSpeed", "Filming", "Spectating" } do
		player:SetAttribute(name, nil)
	end
	Admin.updateSpeed(player)
end

local function loadRole(player)
	local role = ""
	if isOwner(player.UserId) then
		role = "Owner"
	else
		local ok, saved = read("Admins", player.UserId)
		if ok and saved then
			role = "Admin"
		end
	end
	if not player.Parent then
		return
	end
	local old = roles[player]
	roles[player] = role
	if role == "" and (old or "") ~= "" then
		powersOff(player)
	end
	if role ~= "" or (old or "") ~= "" then
		sendRole(player)
	end
end

local function reload(userId)
	local player = Players:GetPlayerByUserId(userId)
	if player then
		loadRole(player)
	end
end

-- Other servers ---------------------------------------------------------------------------

local function publish(message)
	if RunService:IsStudio() then
		return false, "Studio has no other servers" -- the call would never return there
	end
	message.From = game.JobId
	return pcall(MessagingService.PublishAsync, MessagingService, TOPIC, message)
end

-- "Text" for everyone on the screen. wide: it went to all servers
local function show(text, writer, wide)
	remote:FireAllClients("Text", text, writer, wide)
end

local function hear(packet)
	local message = packet.Data
	if type(message) ~= "table" or message.From == game.JobId and game.JobId ~= "" then
		return -- this server did it already
	end
	if message.Kind == "Text" then
		show(message.Text, message.Writer, true)
	elseif message.Kind == "Role" then
		reload(message.UserId)
	end
end

-- Roblox's filter first. Returns nil and why when it cannot be shown
local function cleanText(player, text, lastText, pause)
	text = string.gsub(text, "%s+", " ")
	if text == "" or text == " " then
		return nil, "Write something first"
	end
	if (utf8.len(text) or math.huge) > TEXT_MOST then
		return nil, "At most " .. TEXT_MOST .. " letters"
	end
	local wait = (lastText[player.UserId] or -math.huge) + pause - os.clock()
	if wait > 0 then
		return nil, "One message every " .. pause .. " s. Wait " .. math.ceil(wait) .. " s"
	end
	lastText[player.UserId] = os.clock()
	local ok, clean = pcall(function()
		return TextService:FilterStringAsync(text, player.UserId):GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		lastText[player.UserId] = nil
		return nil, "Roblox's text filter does not answer. Try again"
	end
	if clean ~= text then
		lastText[player.UserId] = os.clock() - pause + 5
		return nil, "Roblox's text filter does not allow that. Nothing was sent"
	end
	return clean
end

-- Reading a command -----------------------------------------------------------------------

local NUMBERS = { amount = { 1, 999 }, level = { 1, 6 }, night = { 0, 9999 }, minutes = { 0, 600 }, days = { 0, 365 }, speed = { 1, 5 } }

local function findPlayer(word)
	local id = tonumber(string.match(word, "^id:(%-?%d+)$"))
	if id then
		return Players:GetPlayerByUserId(id), "This player has left"
	end
	word = string.lower((string.gsub(word, "^@", "")))
	local found = {}
	for _, player in Players:GetPlayers() do
		if string.lower(player.Name) == word then
			return player
		end
		if string.sub(string.lower(player.Name), 1, #word) == word or string.sub(string.lower(player.DisplayName), 1, #word) == word then
			table.insert(found, player)
		end
	end
	return #found == 1 and found[1] or nil, #found == 0 and "Nobody here is called " .. word or "More than one player is called " .. word
end

-- A list for "player" (you, all or one) and for "others" (all but you, or one), one player for "other"
local function readTarget(kind, word, player)
	local small = string.lower(word)
	if kind == "player" then
		if small == "me" then
			return { player }
		elseif small == "all" then
			return Players:GetPlayers()
		end
	elseif kind == "others" and small == "all" then
		local list = Players:GetPlayers()
		table.remove(list, table.find(list, player))
		return #list > 0 and list or nil, "Nobody else is here"
	elseif small == "all" then
		return nil, "One player at a time for this"
	end
	local found, why = findPlayer(word)
	if not found then
		return nil, why
	end
	if kind ~= "player" and found == player then
		return nil, "Not on yourself"
	end
	return kind == "other" and found or { found }
end

-- Returns the arguments, or nil and what is wrong
local function readArgs(command, player, rest)
	local args = {}
	for i, kind in command.Args do
		if kind == "text" or kind == "reason" then
			args[i] = string.match(rest, "^%s*(.-)%s*$")
			if kind == "text" and args[i] == "" then
				return nil, "Write something first"
			end
			break
		end
		local word, after = string.match(rest, "^%s*(%S+)(.*)$")
		if not word then
			if kind == "player" then
				word, after = "me", "" -- "/a heal" is for yourself
			elseif NUMBERS[kind] and kind ~= "night" and kind ~= "level" then
				word, after = kind == "minutes" and "10" or "1", ""
			else
				return nil, "It goes like this: " .. command.Name .. " " .. table.concat(command.Args, " ")
			end
		end
		rest = after
		if kind == "player" or kind == "others" or kind == "other" then
			local target, why
			if command.Off and string.lower(word) == "off" then
				target = "off"
			else
				target, why = readTarget(kind, word, player)
			end
			if not target then
				return nil, why
			end
			args[i] = target
		elseif NUMBERS[kind] then
			local number, range = tonumber(word), NUMBERS[kind]
			if not number or number ~= number then
				return nil, word .. " is not a number"
			end
			args[i] = math.clamp(math.floor(number), range[1], range[2])
		else
			args[i] = string.sub(word, 1, 40)
		end
	end
	return args
end

-- The log ---------------------------------------------------------------------------------

-- Names of others stay in the log of this server. What is saved says only what was done
local function log(player, command, args)
	local words, saved = { command.Name }, { command.Name }
	for i, kind in command.Args do
		local value = args[i]
		if kind == "player" or kind == "others" or kind == "other" then
			local name = value == "off" and value or kind == "other" and value.Name or #value == 1 and value[1].Name or "everyone"
			table.insert(words, name)
		elseif kind == "name" then
			table.insert(words, value)
		elseif value ~= nil and kind ~= "text" and kind ~= "reason" then
			table.insert(words, tostring(value))
			table.insert(saved, tostring(value))
		end
	end
	table.insert(serverLog, 1, os.date("!%H:%M", os.time()) .. "  " .. player.Name .. ": " .. table.concat(words, " "))
	serverLog[LOG_MOST + 1] = nil
	local mine = unsaved[player.UserId] or {}
	unsaved[player.UserId] = mine
	table.insert(mine, os.date("!%d.%m. %H:%M", os.time()) .. "  " .. table.concat(saved, " "))
end

local function saveLog()
	for userId, lines in unsaved do
		unsaved[userId] = nil
		write("AdminLog", userId, function(old)
			local all = type(old) == "table" and table.clone(old) or {}
			for _, line in lines do
				table.insert(all, 1, line)
			end
			for i = #all, LOG_MOST + 1, -1 do
				all[i] = nil
			end
			return all
		end)
	end
end

-- Doing it --------------------------------------------------------------------------------

local function reply(player, ok, text)
	if player.Parent then
		remote:FireClient(player, "Reply", ok, text)
	end
end

-- The panel says this once when it listens. A role sent before that went to another script and is lost
local READY = "panel ready"
local greeted = setmetatable({}, { __mode = "k" })

local function execute(player, line)
	if rank(player) == 0 or type(line) ~= "string" or #line > 600 or not utf8.len(line) then
		return
	end
	if line == READY then
		if not greeted[player] then
			greeted[player] = true
			sendRole(player)
		end
		return
	end
	if os.clock() - (lastCommand[player] or -1) < PAUSE then
		return reply(player, false, "Not so fast")
	end
	lastCommand[player] = os.clock()
	local name, rest = string.match(line, "^%s*/?(%S+)(.*)$")
	local command = name and byName[string.lower(name)]
	if not command then
		return reply(player, false, run_ and "There is no such command. The panel shows them all" or "No such command here. Some work only in a run")
	end
	if not mayUse(player, command) then
		return reply(player, false, rank(player) < 2 and command.Owner and "Only the owner may do that" or "That works only in a run")
	end
	local args, why = readArgs(command, player, rest)
	if not args then
		return reply(player, false, why)
	end
	-- Nobody can act against the owner or another admin. The owner can
	if command.Against then
		local target = args[1]
		if type(target) == "table" then
			for i = #target, 1, -1 do
				if rank(target[i]) >= rank(player) then
					table.remove(target, i)
				end
			end
			if #target == 0 then
				return reply(player, false, "Not against an admin")
			end
		elseif rank(target) >= rank(player) then
			return reply(player, false, "Not against an admin")
		end
	end
	local worked, ok, text = xpcall(command.Do, debug.traceback, player, table.unpack(args, 1, #command.Args))
	if not worked then
		warn("[Grimwatch] Admin " .. command.Name .. ": " .. tostring(ok))
		return reply(player, false, "Something went wrong")
	end
	if ok then
		log(player, command, args)
		if command.Cheat and run_ then
			run_.spoil()
		end
	end
	reply(player, ok, text or (ok and "Done" or "That did not work"))
end

-- { Name, Args, Info, Tab, Do, Owner, RunOnly, Cheat, Against, Off }. Off: "off" may stand for a player. Do returns whether it worked, and a text
function Admin.add(command)
	table.insert(commands, command)
	byName[command.Name] = command
end

local function rootOf(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

function Admin.updateSpeed(player)
	if run_ then
		run_.updateSpeed(player)
		return
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = StarterPlayer.CharacterWalkSpeed * (player:GetAttribute("AdminSpeed") or 1)
	end
end

local function userIdOf(name)
	name = string.gsub(name, "^@", "")
	if not string.match(name, "^[%w_]+$") or #name > 20 then
		return nil
	end
	for _, player in Players:GetPlayers() do
		if string.lower(player.Name) == string.lower(name) then
			return player.UserId
		end
	end
	local ok, userId = pcall(Players.GetUserIdFromNameAsync, Players, name)
	return ok and userId or nil
end

-- Can this player be moved now? Returns why not
local function busy(player)
	local root = rootOf(player)
	if not root then
		return player.DisplayName .. " is not in the world yet"
	end
	if run_ then
		return run_.busy(player)
	end
	local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid.SeatPart and player.DisplayName .. " sits in a wagon" or nil
end

-- For each in the list. do_ returns whether it worked, and a text. One player: that text, more: how many
local function forEach(list, do_, word)
	local count, text = 0, nil
	for _, other in list do
		local ok, said = do_(other)
		count += ok and 1 or 0
		text = said
	end
	if #list == 1 then
		return count > 0, text
	end
	return count > 0, count > 0 and count .. " " .. word or "That worked with nobody"
end

local function moveTo(player, target)
	rootOf(player).CFrame = rootOf(target).CFrame * CFrame.new(math.random() * 4 - 2, 0.5, -4)
	if run_ then
		run_.placed(player)
	end
end

local function toggle(player, attribute, name)
	local on = not player:GetAttribute(attribute)
	player:SetAttribute(attribute, on or nil)
	return true, name .. (on and " on" or " off")
end

-- The land around the one who is watched must be sent to the one who watches
local function spectate(player, other)
	player:SetAttribute("Filming", nil)
	player:SetAttribute("Spectating", other.UserId)
	while player.Parent and player:GetAttribute("Spectating") == other.UserId do
		if not other.Parent then
			player:SetAttribute("Spectating", nil)
			break
		end
		player.ReplicationFocus = rootOf(other)
		task.wait(0.5)
	end
	if player.Parent and not player:GetAttribute("Spectating") then
		player.ReplicationFocus = nil
	end
end

local function applySilence(source)
	if source:IsA("TextSource") then
		local ends = silenced[source.UserId]
		if ends then
			source.CanSend = os.clock() >= ends
		end
	end
end

local function silence(userId)
	for _, thing in TextChatService:GetDescendants() do
		applySilence(thing)
	end
	if os.clock() >= (silenced[userId] or 0) then
		silenced[userId] = nil
	end
end

local function addCommands()
	-- People
	Admin.add({ Name = "bring", Args = { "others" }, Info = "Fetch them to you", Tab = "People", Cheat = true, Do = function(player, list)
		local why = busy(player)
		if why then
			return false, why
		end
		return forEach(list, function(other)
			local reason = busy(other)
			if reason then
				return false, reason
			end
			moveTo(other, player)
			return true, other.DisplayName .. " is with you"
		end, "are with you")
	end })
	Admin.add({ Name = "goto", Args = { "other" }, Info = "Go to them", Tab = "People", Cheat = true, Do = function(player, other)
		local why = busy(player) or busy(other)
		if why then
			return false, why
		end
		moveTo(player, other)
		return true, "You are with " .. other.DisplayName
	end })
	Admin.add({ Name = "freeze", Args = { "others" }, Info = "Hold them, or let them go", Tab = "People", Against = true, Do = function(_, list)
		-- With everyone: hold all as long as somebody can move, otherwise let all go
		local on = false
		for _, other in list do
			on = on or not other:GetAttribute("Frozen") and not busy(other)
		end
		return forEach(list, function(other)
			local root = rootOf(other)
			local why = on and busy(other)
			if why or not root then
				return false, why
			elseif not on and not other:GetAttribute("Frozen") then
				return false, busy(other)
			end
			other:SetAttribute("Frozen", on or nil)
			if on or not (run_ and run_.busy(other)) then
				root.Anchored = on
			end
			return true, other.DisplayName .. (on and " cannot move" or " can move again")
		end, on and "cannot move" or "can move again")
	end })
	Admin.add({ Name = "spectate", Args = { "other" }, Info = "Watch them. They do not know", Tab = "People", Off = true, Do = function(player, other)
		if other == "off" or player:GetAttribute("Spectating") == other.UserId then
			player:SetAttribute("Spectating", nil)
			return true, "You see yourself again"
		end
		local why = busy(player)
		if why then
			return false, why
		elseif not rootOf(other) then
			return false, other.DisplayName .. " is not in the world yet"
		end
		task.spawn(spectate, player, other)
		return true, "You watch " .. other.DisplayName .. ". Your body stays here"
	end })
	Admin.add({ Name = "unstuck", Args = { "player" }, Info = "To free ground close by", Tab = "People", Do = function(_, list)
		local count, why = 0, nil
		for _, other in list do
			local ok, reason
			if run_ then
				ok, reason = run_.unstuck(other)
			else
				reason = busy(other)
				ok = not reason and pcall(other.LoadCharacterAsync, other)
			end
			count += ok and 1 or 0
			why = why or reason
		end
		return count > 0, count > 0 and "Free: " .. count or why
	end })
	Admin.add({ Name = "silence", Args = { "others", "minutes" }, Info = "No chat here. 0 lifts it", Tab = "People", Against = true, Do = function(_, list, minutes)
		local words = minutes > 0 and "cannot chat for " .. minutes .. " min" or "can chat again"
		return forEach(list, function(other)
			local userId = other.UserId
			silenced[userId] = os.clock() + minutes * 60
			silence(userId)
			if minutes > 0 then
				task.delay(minutes * 60 + 0.1, silence, userId)
			end
			return true, other.DisplayName .. " " .. words
		end, words)
	end })
	Admin.add({ Name = "kick", Args = { "others" }, Info = "Out of this server", Tab = "People", Against = true, Do = function(player, list)
		if #list > 1 and rank(player) < RANK.Owner then
			return false, "Only the owner can send everyone out"
		end
		return forEach(list, function(other)
			other:Kick("An admin removed you from this server. Please play fair and be kind.")
			return true, other.DisplayName .. " is out"
		end, "are out")
	end })
	Admin.add({ Name = "ban", Args = { "other", "days", "reason" }, Info = "Out of the game. 0 days: for good", Tab = "People", Owner = true, Against = true, Do = function(player, other, days, reason)
		local name = other.DisplayName
		local ok, message = pcall(Players.BanAsync, Players, {
			UserIds = { other.UserId },
			ApplyToUniverse = true,
			Duration = days > 0 and days * 86400 or -1,
			DisplayReason = "You are banned from Grimwatch for breaking its rules.",
			PrivateReason = string.sub("By " .. player.UserId .. ": " .. (reason or ""), 1, 900),
		})
		if not ok then
			warn("[Grimwatch] Ban: " .. tostring(message))
			return false, "Roblox did not accept the ban"
		end
		return true, name .. " is banned" .. (days > 0 and " for " .. days .. " days" or " for good")
	end })
	Admin.add({ Name = "unban", Args = { "name" }, Info = "By username", Tab = "People", Owner = true, Do = function(_, name)
		local userId = userIdOf(name)
		if not userId then
			return false, "Roblox knows no " .. name
		end
		local ok = pcall(Players.UnbanAsync, Players, { UserIds = { userId }, ApplyToUniverse = true })
		return ok, ok and name .. " may come back" or "Roblox did not accept that"
	end })

	-- Admins
	Admin.add({ Name = "admin", Args = { "name" }, Info = "Make an account an admin", Tab = "Admins", Owner = true, Do = function(_, name)
		local userId = userIdOf(name)
		if not userId then
			return false, "Roblox knows no " .. name
		end
		if isOwner(userId) then
			return false, "The owner is always an admin"
		end
		if not write("Admins", userId, function(old)
			return old or { Since = os.time() }
		end) then
			return false, "It could not be saved. Try again"
		end
		reload(userId)
		task.spawn(publish, { Kind = "Role", UserId = userId })
		return true, name .. " is an admin now, in every server"
	end })
	Admin.add({ Name = "unadmin", Args = { "name" }, Info = "Take it away again", Tab = "Admins", Owner = true, Do = function(_, name)
		local userId = userIdOf(name)
		if not userId then
			return false, "Roblox knows no " .. name
		end
		local ok, saved = read("Admins", userId)
		if ok and not saved then
			return false, name .. " is no admin"
		end
		if not ok or not erase("Admins", userId) then
			return false, "It could not be saved. Try again"
		end
		reload(userId)
		task.spawn(publish, { Kind = "Role", UserId = userId })
		return true, name .. " is no admin any more"
	end })
	Admin.add({ Name = "admins", Args = {}, Info = "Who is an admin", Tab = "Admins", Owner = true, Do = function(player)
		local ok, list = savedAdmins()
		if not ok then
			return false, "The list could not be read"
		end
		local rows = {}
		for _, userId in list do
			local known, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
			table.insert(rows, known and name or tostring(userId))
		end
		table.sort(rows)
		remote:FireClient(player, "List", "Admins", #rows > 0 and rows or { "Only you" })
		return true, #rows .. " besides you"
	end })
	Admin.add({ Name = "history", Args = { "name" }, Info = "What an admin did lately", Tab = "Admins", Owner = true, Do = function(player, name)
		local userId = userIdOf(name)
		if not userId then
			return false, "Roblox knows no " .. name
		end
		saveLog()
		local ok, lines = read("AdminLog", userId)
		if not ok then
			return false, "It could not be read"
		end
		remote:FireClient(player, "List", name, type(lines) == "table" and #lines > 0 and lines or { "Nothing yet" })
		return true
	end })

	-- Yourself
	Admin.add({ Name = "fly", Args = {}, Info = "On or off", Tab = "Me", Cheat = true, Do = function(player)
		local why = not player:GetAttribute("Flying") and busy(player)
		if why then
			return false, why
		end
		return toggle(player, "Flying", "Flying")
	end })
	Admin.add({ Name = "speed", Args = { "speed" }, Info = "1 is normal, 5 the most", Tab = "Me", Cheat = true, Do = function(player, speed)
		player:SetAttribute("AdminSpeed", speed > 1 and speed or nil)
		Admin.updateSpeed(player)
		return true, "Speed x" .. speed
	end })
	Admin.add({ Name = "hide", Args = {}, Info = "Others cannot see you", Tab = "Me", Do = function(player)
		return toggle(player, "Hidden", "Hiding")
	end })

	Admin.add({ Name = "film", Args = {}, Info = "Free camera, clean screen", Tab = "Me", Do = function(player)
		local on = not player:GetAttribute("Filming")
		local why = on and busy(player)
		if why then
			return false, why
		end
		player:SetAttribute("Spectating", nil)
		player:SetAttribute("Filming", on or nil)
		return true, on and "Your body stays here, and it can be hurt" or "Cut"
	end })

	-- Words
	Admin.add({ Name = "say", Args = { "text" }, Info = "To this server", Tab = "Talk", Do = function(player, text)
		local clean, why = cleanText(player, text, lastSay, SAY_PAUSE)
		if not clean then
			return false, why
		end
		show(clean, player.DisplayName, false)
		return true, "Said"
	end })
	Admin.add({ Name = "global", Args = { "text" }, Info = "To every server", Tab = "Talk", Do = function(player, text)
		local clean, why = cleanText(player, text, lastGlobal, GLOBAL_PAUSE)
		if not clean then
			return false, why
		end
		show(clean, player.DisplayName, true)
		local ok, message = publish({ Kind = "Text", Text = clean, Writer = player.DisplayName })
		if not ok then
			warn("[Grimwatch] Global message: " .. tostring(message))
			return false, "Only this server got it. Roblox did not pass it on"
		end
		return true, "Sent to every server"
	end })
	Admin.add({ Name = "log", Args = {}, Info = "What admins did here", Tab = "Admins", Do = function(player)
		remote:FireClient(player, "List", "This server (UTC)", #serverLog > 0 and serverLog or { "Nothing yet" })
		return true
	end })
end

-- run: AdminRun in a run, nil in the lobby
function Admin.start(run)
	run_ = run
	remote = Instance.new("RemoteEvent")
	remote.Name = "AdminRemote"
	remote.OnServerEvent:Connect(execute)
	addCommands()
	if run then
		run.addCommands(Admin.add)
	end
	remote.Parent = ReplicatedStorage

	local chat = Instance.new("TextChatCommand")
	chat.Name = "GrimwatchAdmin"
	chat.PrimaryAlias = "/a"
	chat.SecondaryAlias = "/admin"
	chat.AutocompleteVisible = false
	chat.Triggered:Connect(function(source, text)
		local player = Players:GetPlayerByUserId(source.UserId)
		if player then
			execute(player, (string.gsub(text, "^%s*/%S+", "", 1)))
		end
	end)
	chat.Parent = TextChatService
	TextChatService.DescendantAdded:Connect(applySilence)

	local function welcome(player)
		player.CharacterAdded:Connect(function(character)
			player:SetAttribute("Frozen", nil)
			if player:GetAttribute("AdminSpeed") then
				character:WaitForChild("Humanoid", 10)
				Admin.updateSpeed(player)
			end
		end)
		-- Whoever falls sees that, and not a friend or a landscape
		player:GetAttributeChangedSignal("Status"):Connect(function()
			if player:GetAttribute("Status") ~= "Alive" then
				player:SetAttribute("Filming", nil)
				player:SetAttribute("Spectating", nil)
			end
		end)
		loadRole(player)
	end
	Players.PlayerAdded:Connect(welcome)
	for _, player in Players:GetPlayers() do
		task.spawn(welcome, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		roles[player] = nil
		lastCommand[player] = nil
	end)

	if not RunService:IsStudio() then
		task.spawn(try, MessagingService.SubscribeAsync, MessagingService, TOPIC, hear)
	end
	task.spawn(function()
		while true do
			task.wait(30)
			saveLog()
		end
	end)
	game:BindToClose(saveLog)
end

return Admin
