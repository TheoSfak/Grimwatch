-- What stays with a player for good: which things they have met (the "?" book, Tips) and their deeds
-- (Config.Deeds), and the shards of the crown (Config.Crown). A deed gives a badge on Roblox and a charm on the lantern, only for looks.
-- Count: what the orders ask for (Config.Orders), Order: the one they chose. The clients read "Order", "Orders" (open ones) and "OrderCounts".
-- Also the language they chose, and how they last fell (Echo.luau). Clients read it from the attributes "Met", "Deeds" and "Lang". In Studio nothing is written.

local BadgeService = game:GetService("BadgeService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Tips = require(ReplicatedStorage:WaitForChild("Tips"))
local Mode = require(ReplicatedStorage:WaitForChild("Mode"))
local Records = require(script.Parent.Records)

local Profile = {}

local KINDS = { "Met", "Deeds", "Given", "Shards" } -- Given: deeds whose badge has been handed out. Shards: "2Forge" = that shard of the second crown, "1King" = the first crown was won
local EVERY = 90 -- seconds between two savings of what was met

local profiles = {} -- player -> { Met, Deeds, Given = { [id] = true }, New = true when something is not saved }
local memory = {} -- in Studio: userId -> the same
local waiting = {} -- player -> deeds done before the profile was there
local late = {} -- player -> what to do once the profile is there (shards)
local remote -- to the clients: an order is open now
local writing = 0

local order = { Met = {}, Deeds = {} }
local deeds = {}
for _, tip in Tips do
	table.insert(order.Met, tip.Id)
end
for _, deed in Config.Deeds do
	table.insert(order.Deeds, deed.Id)
	deeds[deed.Id] = deed
end

local function store()
	return DataStoreService:GetDataStore("Profile1")
end

local function publish(player, kind)
	local list = {}
	for _, id in order[kind] do
		if profiles[player][kind][id] then
			table.insert(list, id)
		end
	end
	player:SetAttribute(kind, table.concat(list, ","))
end

-- The shards of the crown they are after now, and how many they have won
local function publishShards(player)
	local own, list = Profile.shards(player), {}
	for _, info in Config.Crown.List do
		if own[info.Id] then
			table.insert(list, info.Id)
		end
	end
	player:SetAttribute("Crowns", Profile.crowns(player))
	player:SetAttribute("Shards", table.concat(list, ","))
end

-- How far they are with what the orders ask for
local function countOf(mine, kind)
	local count = mine.Count[kind] or 0
	if kind == "Shards" then
		for id in mine.Shards do
			count += string.find(id, "King") and 0 or 1
		end
	elseif (kind == "Nights" and mine.Deeds.FirstNight) or (kind == "Raids" and mine.Deeds.TheWallHeld) or (kind == "Children" and mine.Deeds.NotAlone) then
		count = math.max(count, 1) -- from before there were orders
	end
	return count
end

-- told: whether the player hears about a new one
local function publishOrders(player, told)
	local mine = profiles[player]
	local open, counts = {}, {}
	for _, info in Config.Orders do
		local count = countOf(mine, info.Open.Kind)
		table.insert(counts, info.Open.Kind .. "=" .. count)
		if count >= info.Open.Count then
			table.insert(open, info.Id)
			if told and not mine.Open[info.Id] then
				remote:FireClient(player, "Open", info.Id)
			end
			mine.Open[info.Id] = true
		end
	end
	player:SetAttribute("Orders", table.concat(open, ","))
	player:SetAttribute("OrderCounts", table.concat(counts, ","))
	if mine.Order and mine.Order ~= "" and not mine.Open[mine.Order] then
		mine.Order = ""
	end
end

-- One more night, bandage, wolf... Not on a run that an admin has changed
function Profile.count(player, kind)
	local mine = profiles[player]
	if not mine or Records.spoiled() then
		return
	end
	mine.Count[kind] = (mine.Count[kind] or 0) + 1
	mine.Fresh[kind] = (mine.Fresh[kind] or 0) + 1
	mine.New = true
	publishOrders(player, true)
end

-- In the lobby. id: "" for none
local function choose(player, id)
	local mine = profiles[player]
	if mine and type(id) == "string" and (id == "" or mine.Open[id]) and mine.Order ~= id then
		mine.Order = id
		mine.New = true
		player:SetAttribute("Order", id)
	end
end

-- Only ever adds to what is written, so two servers can never take something away from each other
local function save(player)
	local mine = profiles[player]
	if not mine or not mine.New then
		return
	end
	mine.New = false
	if RunService:IsStudio() then
		memory[player.UserId] = mine
		return
	end
	writing += 1
	local fresh = mine.Fresh
	mine.Fresh = {}
	local ok, problem = pcall(function()
		store():UpdateAsync(tostring(player.UserId), function(old)
			old = type(old) == "table" and old or {}
			for _, kind in KINDS do
				local all = {}
				for _, id in type(old[kind]) == "table" and old[kind] or {} do
					all[id] = true
				end
				for id in mine[kind] do
					all[id] = true
				end
				local list = {}
				for id in all do
					table.insert(list, id)
				end
				old[kind] = list
			end
			local count = type(old.Count) == "table" and old.Count or {}
			for kind, more in fresh do
				count[kind] = (count[kind] or 0) + more
			end
			old.Count = count
			old.Order = mine.Order or old.Order
			old.Lang = mine.Lang or old.Lang
			old.Last = mine.Last or old.Last
			return old, { player.UserId }
		end)
	end)
	writing -= 1
	if not ok then
		mine.New = true
		for kind, more in fresh do
			mine.Fresh[kind] = (mine.Fresh[kind] or 0) + more
		end
		warn("[Grimwatch] Profile not written: " .. tostring(problem))
	end
end

-- Also for deeds from before the badge was there
local function giveBadges(player)
	local mine = profiles[player]
	for id in table.clone(mine.Deeds) do -- a new deed may come while Roblox answers
		local badge = deeds[id] and deeds[id].Badge or 0
		if badge > 0 and not mine.Given[id] and not RunService:IsStudio() then
			mine.Given[id] = true -- not twice at the same time
			local ok, given = pcall(function()
				return BadgeService:UserHasBadgeAsync(player.UserId, badge) or BadgeService:AwardBadgeAsync(player.UserId, badge)
			end)
			if ok and given then
				mine.New = true
			else
				mine.Given[id] = nil -- the next visit tries again
			end
		end
	end
end

-- How they last fell, for Echo.luau
function Profile.setLast(player, last)
	local mine = profiles[player]
	if mine then
		mine.Last = last
		mine.New = true
	end
end

-- How many crowns this player has won
function Profile.crowns(player)
	local own, count = profiles[player] and profiles[player].Shards or {}, 0
	while own[count + 1 .. "King"] do
		count += 1
	end
	return count
end

-- { [id] = true } for the crown they are after now, or nil when the profile is not there
function Profile.shards(player)
	if not profiles[player] then
		return nil
	end
	local own, crown = {}, Profile.crowns(player) + 1
	for _, info in Config.Crown.List do
		own[info.Id] = profiles[player].Shards[crown .. info.Id]
	end
	return own
end

-- Returns whether it is new, and how many of the five they have now
function Profile.addShard(player, id)
	local mine = profiles[player]
	if not mine then
		late[player] = late[player] or {}
		table.insert(late[player], id)
		return true, 1
	end
	local key = Profile.crowns(player) + 1 .. id
	local new = not mine.Shards[key]
	if new then
		mine.Shards[key] = true
		mine.New = true
		publishShards(player)
		publishOrders(player, true)
		task.spawn(save, player)
	end
	local count = 0
	for _ in Profile.shards(player) do
		count += 1
	end
	return new, count
end

function Profile.winCrown(player)
	Profile.addShard(player, "King") -- and the next crown begins
end

function Profile.last(player)
	return profiles[player] and profiles[player].Last
end

-- Returns true when it is new. The player hears about it from whoever calls this
function Profile.earn(player, id)
	local mine = profiles[player]
	if not mine then
		waiting[player] = waiting[player] or {}
		waiting[player][id] = true
		return false
	end
	if mine.Deeds[id] then
		return false
	end
	mine.Deeds[id] = true
	mine.New = true
	publish(player, "Deeds")
	publishOrders(player, true)
	task.spawn(function()
		giveBadges(player)
		save(player)
	end)
	return true
end

local function load(player)
	local found = { Met = {}, Deeds = {}, Given = {}, Shards = {}, Count = {}, Fresh = {}, Open = {} } -- and Lang: "el" or "en"
	if RunService:IsStudio() then
		found = memory[player.UserId] or found
		for kind, count in string.gmatch(workspace:GetAttribute("StudioOrders") or "", "(%a+)=(%d+)") do -- for tests: "Nights=1,Care=9"
			found.Count[kind] = tonumber(count)
		end
	else
		local ok, old = pcall(function()
			return store():GetAsync(tostring(player.UserId))
		end)
		if not ok then
			warn("[Grimwatch] Profile not read: " .. tostring(old))
			return -- no book on this server, rather than one that shows everything again
		end
		for _, kind in KINDS do
			for _, id in type(old) == "table" and type(old[kind]) == "table" and old[kind] or {} do
				found[kind][id] = true
			end
		end
		found.Count = type(old) == "table" and type(old.Count) == "table" and old.Count or {}
		found.Order = type(old) == "table" and old.Order or nil
		found.Lang = type(old) == "table" and old.Lang or nil
		found.Last = type(old) == "table" and old.Last or nil
	end
	if not player.Parent then
		return
	end
	profiles[player] = found
	for id in waiting[player] or {} do
		found.Deeds[id] = true
		found.New = true
	end
	-- From before there were deeds
	if not found.Deeds.FirstNight and (Records.of(player.UserId, "Nights") or 0) > 0 then
		found.Deeds.FirstNight = true
		found.New = true
	end
	if not player.Parent then
		return
	end
	player:SetAttribute("Lang", player:GetAttribute("Lang") or found.Lang)
	publish(player, "Deeds")
	publish(player, "Met")
	publishShards(player)
	publishOrders(player)
	-- The wagon knows the newest choice, the store may not have it yet
	local ticket = player:GetJoinData().TeleportData
	local chosen = type(ticket) == "table" and type(ticket.Orders) == "table" and ticket.Orders[tostring(player.UserId)]
	if chosen == "" or found.Open[chosen or ""] then
		found.Order = chosen
	end
	player:SetAttribute("Order", found.Order or "")
	for _, id in late[player] or {} do
		Profile.addShard(player, id)
	end
	late[player] = nil
	giveBadges(player)
	save(player)
end

function Profile.start()
	remote = Instance.new("RemoteEvent")
	remote.Name = "Order"
	remote.OnServerEvent:Connect(function(player, name, id)
		if name == "Take" and Mode.isLobby() then
			choose(player, id)
		end
	end)
	remote.Parent = ReplicatedStorage
	local remote = Instance.new("RemoteEvent")
	remote.Name = "Profile"
	remote.OnServerEvent:Connect(function(player, name, id)
		local mine = profiles[player]
		if name == "Met" and mine and type(id) == "string" and table.find(order.Met, id) and not mine.Met[id] then
			mine.Met[id] = true
			mine.New = true
			publish(player, "Met")
		elseif name == "Lang" and (id == "el" or id == "en") and player:GetAttribute("Lang") ~= id then
			player:SetAttribute("Lang", id) -- also when the profile could not be read
			if mine then
				mine.Lang = id
				mine.New = true
			end
		end
	end)
	remote.Parent = ReplicatedStorage

	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		task.spawn(save, player) -- keeps its own hold of the profile
		profiles[player] = nil
		waiting[player] = nil
		late[player] = nil
	end)
	game:BindToClose(function()
		for player in profiles do
			task.spawn(save, player)
		end
		local patience = os.clock() + 20
		while writing > 0 and os.clock() < patience do
			task.wait(0.2)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(EVERY)
			for player in table.clone(profiles) do
				save(player)
			end
		end
	end)
end

return Profile
