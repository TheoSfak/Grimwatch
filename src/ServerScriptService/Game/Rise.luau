-- Rising again for Robux. Every payment is written down first, in the player's own saved data.
-- Then it raises them at once, or it waits there for their next fall: a payment is never lost,
-- and never counted twice. Also runs in the lobby, because Roblox hands over a late receipt
-- wherever the player is.

local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local R = Config.Rise

local Rise = {}

local game_ = nil -- what a match gives us: canRise, raise, notify, setSale. Nothing in the lobby
local forSale = false
local used = {} -- UserId -> how often in this run
local paying = {} -- player -> true while Roblox's window is open or a payment is on its way
local closedAt = {} -- player -> when they closed that window without buying
local givenUp = {}
local busy = {}

-- Saved data ---------------------------------------------------------------------------

-- A place that is only a file has no saved data, so Studio then keeps it in memory
local memory = {}
local memoryStore = {}
function memoryStore:GetAsync(key)
	return memory[key]
end
function memoryStore:UpdateAsync(key, change)
	memory[key] = change(memory[key]) or memory[key]
	return memory[key]
end

local store = nil
local function openStore()
	if not store then
		local ok, result = pcall(DataStoreService.GetDataStore, DataStoreService, "Purchases")
		if ok then
			store = result
		elseif RunService:IsStudio() then
			store = memoryStore
		else
			error(result)
		end
	end
	return store
end

local function keyOf(userId)
	return "User_" .. userId
end

-- change gets { Credits, Receipts } and alters it. Returns what is saved now, or nil
local function save(userId, change)
	for attempt = 1, 4 do
		local ok, result = pcall(function()
			return openStore():UpdateAsync(keyOf(userId), function(old)
				local data = { Credits = old and old.Credits or 0, Receipts = old and table.clone(old.Receipts) or {} }
				change(data)
				return data, { userId }
			end)
		end)
		if ok and result then
			return result
		end
		if attempt == 4 then
			warn("[Grimwatch] Could not save a purchase: " .. tostring(result))
		else
			task.wait(attempt)
		end
	end
	return nil
end

local function show(player, data)
	if data and player.Parent then
		player:SetAttribute("RiseCredits", data.Credits)
	end
end

local function left(player)
	return R.PerRun - (used[player.UserId] or 0)
end

local function raise(player)
	if not game_ or left(player) <= 0 or not game_.raise(player) then
		return false
	end
	used[player.UserId] = (used[player.UserId] or 0) + 1
	player:SetAttribute("RiseLeft", left(player))
	return true
end

-- Receipts ----------------------------------------------------------------------------------

local function receive(receipt)
	if receipt.ProductId ~= R.ProductId then
		warn("[Grimwatch] A receipt for something unknown: " .. tostring(receipt.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local now = player ~= nil and paying[player] and game_ ~= nil and left(player) > 0 and game_.canRise(player)
	local again
	local data = save(receipt.PlayerId, function(data)
		again = table.find(data.Receipts, receipt.PurchaseId) ~= nil
		if again then
			return
		end
		table.insert(data.Receipts, receipt.PurchaseId)
		while #data.Receipts > 100 do
			table.remove(data.Receipts, 1)
		end
		if not now then
			data.Credits += 1
		end
	end)
	if not data then -- Roblox keeps it and brings it again when they join the next time
		if player and game_ then
			paying[player] = nil
			game_.notify("Your payment is safe, but it could not be used now. It will be there when you join again", "danger", player)
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if player and not again then
		if now and not raise(player) then -- a friend was faster, or the run ended meanwhile
			now = false
			data = save(receipt.PlayerId, function(saved)
				saved.Credits += 1
			end)
		end
		if not now and game_ and player.Parent then
			game_.notify("Your rise is kept for the next time you fall", "good", player)
		end
	end
	if player then
		paying[player] = nil
		show(player, data)
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- One that was paid for earlier
local function useCredit(player)
	if busy[player] then
		return
	end
	busy[player] = true
	paying[player] = true -- the run waits
	local had = false
	local data = save(player.UserId, function(saved)
		had = saved.Credits > 0
		saved.Credits -= had and 1 or 0
	end)
	if data and had and not raise(player) then
		data = save(player.UserId, function(saved)
			saved.Credits += 1
		end)
	elseif not data then
		game_.notify("That did not work. Try again", "danger", player)
	end
	show(player, data)
	paying[player] = nil
	closedAt[player] = os.clock()
	busy[player] = nil
end

-- For the run ----------------------------------------------------------------------------------

function Rise.offered(player)
	return player:GetAttribute("Status") == "Downed"
		and left(player) > 0
		and (forSale or (player:GetAttribute("RiseCredits") or 0) > 0)
end

-- Nobody stands any more. lostSince: when the last one fell. Returns when the run is over, and
-- whether that is still open because someone is paying
function Rise.deadline(lostSince)
	local over = lostSince + Config.SceneSeconds
	local open = false
	for _, player in Players:GetPlayers() do
		if Rise.offered(player) and not givenUp[player] then
			over = math.max(over, lostSince + Config.SceneSeconds + R.ChooseSeconds, (closedAt[player] or 0) + 5)
			if paying[player] then
				open = true
			end
		end
	end
	local longest = lostSince + R.LongestWait
	return open and longest or math.min(over, longest), open
end

function Rise.newRun()
	table.clear(used)
	table.clear(givenUp)
	table.clear(closedAt)
	for _, player in Players:GetPlayers() do
		player:SetAttribute("RiseLeft", R.PerRun)
	end
end

-- Someone fell: an earlier "end the run" does not count for this fall
function Rise.fell(player)
	givenUp[player] = nil
	closedAt[player] = nil
end

local function act(player, name, bought)
	if name == "Rise" then
		if not Rise.offered(player) or not game_.canRise(player) then
			return
		end
		givenUp[player] = nil
		if (player:GetAttribute("RiseCredits") or 0) > 0 then
			useCredit(player)
		else
			paying[player] = true
		end
	elseif name == "RiseClosed" and paying[player] and not busy[player] then
		if bought ~= true then -- otherwise the receipt is on its way
			paying[player] = nil
			closedAt[player] = os.clock()
		end
	elseif name == "GiveUp" and not paying[player] then
		givenUp[player] = true
	end
end

local function onPlayer(player)
	player:SetAttribute("RiseLeft", left(player))
	for attempt = 1, 4 do
		local ok, data = pcall(function()
			return openStore():GetAsync(keyOf(player.UserId))
		end)
		if ok then
			if data and player:GetAttribute("RiseCredits") == nil then -- otherwise a receipt was faster
				show(player, data)
			end
			return
		end
		task.wait(attempt * 2)
	end
end

local function lookUpProduct()
	local test = RunService:IsStudio() and workspace:GetAttribute("RiseTest")
	if test then
		return true -- a pretend product, to try the screens in a place that is only a file
	end
	if R.ProductId == 0 then
		return false
	end
	for attempt = 1, 5 do
		local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, R.ProductId, Enum.InfoType.Product)
		if ok then
			return info.IsForSale == true
		end
		task.wait(attempt * 2)
	end
	return false
end

-- match: what the top of this file calls game_, and the Action remote. nil in the lobby
function Rise.start(match)
	game_ = match
	MarketplaceService.ProcessReceipt = receive
	if RunService:IsStudio() then
		local try = Instance.new("BindableFunction")
		try.Name = "RiseReceipt"
		try.OnInvoke = receive
		try.Parent = ServerStorage
	end
	Players.PlayerRemoving:Connect(function(player)
		for _, list in { paying, closedAt, givenUp, busy } do
			list[player] = nil
		end
	end)
	if not match then
		return
	end
	match.action.OnServerEvent:Connect(act)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
	task.spawn(function()
		forSale = lookUpProduct()
		match.setSale(forSale)
	end)
end

return Rise
