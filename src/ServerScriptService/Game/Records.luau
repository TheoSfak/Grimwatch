-- What players are remembered for: the most nights in one run, gold bars cast and enemies beaten.
-- Runs write them down, and the boards in the lobby show the best (Boards.luau).
-- In Studio nothing is written: the numbers live only until the game stops.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Records = {}

Records.Kinds = { "Nights", "Gold", "Kills" }
local STORES = { Nights = "TopNights1", Gold = "TopGold1", Kills = "TopKills1" }
local BEST = { Nights = true } -- the highest counts. The others add up

local pending = {} -- userId -> { Kind = amount } not written yet
local saving = {}
local spoiled = false -- an admin helped, so this run does not count
local began = {} -- player -> the night on which they joined this run
local memory = { Nights = {}, Gold = {}, Kills = {} }
Records.memory = memory -- for tests in Studio

local function store(kind)
	return DataStoreService:GetOrderedDataStore(STORES[kind])
end

local function note(userId, kind, amount)
	if spoiled then
		return
	end
	local mine = pending[userId] or {}
	pending[userId] = mine
	mine[kind] = BEST[kind] and math.max(mine[kind] or 0, amount) or (mine[kind] or 0) + amount
end

local function write(userId, kind, amount)
	if RunService:IsStudio() then
		local old = memory[kind][userId] or 0
		memory[kind][userId] = BEST[kind] and math.max(old, amount) or old + amount
		return true
	end
	local ok, message = pcall(function()
		local key = tostring(userId)
		if BEST[kind] then
			store(kind):UpdateAsync(key, function(old)
				return (old or 0) < amount and amount or nil
			end)
		else
			store(kind):IncrementAsync(key, amount)
		end
	end)
	if not ok then
		warn("[Grimwatch] " .. kind .. " not written: " .. tostring(message))
	end
	return ok
end

-- Writes down what is new. What fails is kept for the next time
function Records.save(userId)
	local mine = pending[userId]
	if not mine or saving[userId] then
		return
	end
	pending[userId] = nil
	saving[userId] = true
	for kind, amount in mine do
		if amount > 0 and not write(userId, kind, amount) then
			note(userId, kind, amount)
		end
	end
	saving[userId] = nil
end

function Records.saveAll()
	for userId in pending do
		task.spawn(Records.save, userId)
	end
end

-- Returns true the first time in a run
function Records.spoil()
	local first = not spoiled
	spoiled = true
	return first
end

function Records.fresh()
	spoiled = false
end

function Records.spoiled()
	return spoiled
end

-- How many nights of this run this player was there for
function Records.played(player, night)
	return began[player] and math.max(night - began[player], 0) or 0
end

function Records.kill(player)
	note(player.UserId, "Kills", 1)
	player:SetAttribute("Kills", (player:GetAttribute("Kills") or 0) + 1)
end

-- A gold bar counts for everyone who is in the run
function Records.gold(bars)
	for player in began do
		note(player.UserId, "Gold", bars)
		player:SetAttribute("GoldCast", (player:GetAttribute("GoldCast") or 0) + bars)
	end
end

function Records.begin(player, night)
	began[player] = night
	player:SetAttribute("Kills", 0)
	player:SetAttribute("GoldCast", 0)
end

-- Stays at the card while the friends play: their nights and gold are not this player's
function Records.leave(player)
	began[player] = nil
end

-- After every dawn, so that nothing is lost when someone leaves. Only nights they were there for
function Records.nights(night)
	for _, player in Players:GetPlayers() do
		if began[player] and night > began[player] then
			note(player.UserId, "Nights", night - began[player])
		end
	end
	Records.saveAll()
end

function Records.start()
	Players.PlayerRemoving:Connect(function(player)
		began[player] = nil
		Records.save(player.UserId)
	end)
	game:BindToClose(function()
		Records.saveAll()
		local patience = os.clock() + 20
		while (next(saving) or next(pending)) and os.clock() < patience do
			task.wait(0.2)
		end
	end)
end

-- For the lobby -----------------------------------------------------------------------

-- The best ones: { { UserId, Amount } }, or nil when Roblox does not answer
function Records.top(kind, most)
	local list = {}
	if RunService:IsStudio() then
		for userId, amount in memory[kind] do
			table.insert(list, { UserId = userId, Amount = amount })
		end
		table.sort(list, function(a, b)
			return a.Amount > b.Amount
		end)
		for i = #list, most + 1, -1 do
			list[i] = nil
		end
		return list
	end
	local ok, page = pcall(function()
		return store(kind):GetSortedAsync(false, most):GetCurrentPage()
	end)
	if not ok then
		return nil
	end
	for _, entry in page do
		table.insert(list, { UserId = tonumber(entry.key), Amount = entry.value })
	end
	return list
end

function Records.of(userId, kind)
	if RunService:IsStudio() then
		return memory[kind][userId] or 0
	end
	local ok, amount = pcall(function()
		return store(kind):GetAsync(tostring(userId))
	end)
	return ok and (amount or 0) or nil
end

return Records
