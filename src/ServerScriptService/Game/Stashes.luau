-- Everything that holds items: chests, crates, the stockpile, the larder, the bag of someone who fell.
-- A stash is a Configuration in workspace.Stashes, and its attributes say what is inside. The clients
-- only show it (StashMenu.client.luau) and ask. Every rule is here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)

local Stashes = {}

local folder = Instance.new("Folder")
folder.Name = "Stashes"
folder.Parent = workspace

local bags = Instance.new("Folder") -- what somebody dropped, all in one bag
bags.Name = "Bags"
bags.Parent = workspace

local REACH = 12
local MOST = 5 -- how many things of a stash lie there to be seen

local gear = {} -- everything that is worn or held, not carried
for _, recipe in Config.Recipes do
	if recipe.Kind == "Gear" then
		gear[recipe.Id] = recipe
	end
end
for _, relic in Config.Relics do
	gear[relic.Id] = relic
end
local AMMO = { Bolt = true, Shot = true }

local known = {} -- Configuration -> stash

-- PlayerSystem puts its giveGear here. It needs this module, so this one cannot ask for it
Stashes.giveGear = nil

-- What is inside --------------------------------------------------------------------

function Stashes.count(stash, id)
	if stash.Shared then
		local key = stash.Shared[id]
		return key and State.get(key) or 0
	end
	return stash.Config:GetAttribute("In_" .. id) or 0
end

local function set(stash, id, amount)
	if stash.Shared then
		State.set(stash.Shared[id], amount)
	else
		stash.Config:SetAttribute("In_" .. id, amount > 0 and amount or nil)
	end
end

-- { id, amount }, the rare things first
function Stashes.list(stash)
	local list = {}
	if stash.Shared then
		for _, id in stash.Order do
			if Stashes.count(stash, id) > 0 then
				table.insert(list, { id, Stashes.count(stash, id) })
			end
		end
		return list
	end
	for name, amount in stash.Config:GetAttributes() do
		if name:sub(1, 3) == "In_" and amount > 0 then
			table.insert(list, { name:sub(4), amount })
		end
	end
	local function rank(id)
		return (gear[id] and 0) or (Config.Items[id] and (Config.Items[id].Rare and 1 or 2)) or 3
	end
	table.sort(list, function(a, b)
		local x, y = rank(a[1]), rank(b[1])
		return x < y or x == y and a[1] < b[1]
	end)
	return list
end

function Stashes.isEmpty(stash)
	return #Stashes.list(stash) == 0
end

-- The first few things are seen next to it
local function show(stash)
	if not stash.ShowAt then
		return
	end
	stash.Config:ClearAllChildren()
	local n = 0
	for _, entry in Stashes.list(stash) do
		for _ = 1, entry[2] do
			if n >= MOST then
				return
			end
			n += 1
			local look = ItemLook.make(entry[1])
			local angle = n * 2.4
			look:PivotTo(stash.ShowAt * CFrame.new(math.cos(angle) * 0.5 * n ^ 0.7, 0, math.sin(angle) * 0.5 * n ^ 0.7) * CFrame.Angles(0, angle, 0))
			look.Parent = stash.Config
		end
	end
end

local function changed(stash)
	if stash.HideEmpty then
		local empty = (stash.Seen or not stash.First) and Stashes.isEmpty(stash)
		stash.Config:SetAttribute("Idle", empty) -- a click on it does nothing then
		if stash.Prompt then
			stash.Prompt.Enabled = not empty
			stash.Prompt:SetAttribute("Idle", empty)
		end
	end
	show(stash)
	if stash.Changed then
		stash.Changed(stash)
	end
end

Stashes.refresh = changed

function Stashes.add(stash, id, amount)
	set(stash, id, Stashes.count(stash, id) + amount)
	changed(stash)
end

-- Making one --------------------------------------------------------------------------

--[[ info:
	Title, At (Vector3), Body (what can be clicked), Prompt
	Inside = { id = amount }, or Shared = { { id, name of an attribute in RunState } }
	Takes = { ids that can be put in }
	Whole: one click takes all of a kind
	First(player, stash): before it is opened for the first time. Changed(stash): after every change
	HideEmpty: no prompt while there is nothing inside. ShowAt: where a few of the things can be seen
	Spill: what is left falls on the ground when the body goes ]]
function Stashes.new(info)
	local config = Instance.new("Configuration")
	config.Name = info.Title
	config:SetAttribute("Title", info.Title)
	config:SetAttribute("At", info.At)
	config:SetAttribute("Whole", info.Whole == true)
	config:SetAttribute("Takes", table.concat(info.Takes or {}, ","))
	local stash = table.clone(info)
	stash.Config = config
	stash.Accepts = {}
	for _, id in info.Takes or {} do
		stash.Accepts[id] = true
	end
	if info.Shared then
		stash.Shared, stash.Order = {}, {}
		local words = {}
		for _, pair in info.Shared do
			stash.Shared[pair[1]] = pair[2]
			table.insert(stash.Order, pair[1])
			table.insert(words, pair[1] .. "=" .. pair[2])
		end
		config:SetAttribute("Shared", table.concat(words, ","))
	end
	for id, amount in info.Inside or {} do
		config:SetAttribute("In_" .. id, amount)
	end
	known[config] = stash
	config.Parent = folder
	if info.Body then
		local link = Instance.new("ObjectValue") -- so that a click finds it
		link.Name = "Stash"
		link.Value = config
		link.Parent = info.Body
		info.Body.Destroying:Connect(function()
			Stashes.remove(stash)
		end)
	end
	changed(stash)
	return stash
end

function Stashes.remove(stash)
	if not known[stash.Config] then
		return
	end
	known[stash.Config] = nil
	if stash.Spill and State.isRunning() then
		for _, entry in Stashes.list(stash) do
			if Config.Items[entry[1]] then
				Items.drop(entry[1], stash.At, math.min(entry[2], 12))
			end
		end
	end
	stash.Config:Destroy()
end

-- Hands -------------------------------------------------------------------------------

local function near(player, stash)
	local root = State.isAlive(player) and State.isRunning() and State.rootOf(player)
	return root and State.flatDistance(root.Position, stash.At) <= (stash.Reach or REACH) + 3 and math.abs(root.Position.Y - stash.At.Y) < 24
end

function Stashes.open(player, stash)
	if not near(player, stash) or stash.Prompt and not stash.Prompt.Enabled then
		return
	end
	if stash.First and not stash.Seen then
		stash.Seen = true
		stash.First(player, stash)
		changed(stash)
	end
	State.remotes.Stash:FireClient(player, stash.Config)
end

-- Returns how many the player got, and whether the bag is too small
local function hand(player, id, amount)
	if gear[id] then
		if player:GetAttribute("Own_" .. id) then
			State.notify("You have this already. Leave it for a friend", "info", player)
			return 0, false
		elseif Config.orderBars(player, id) then
			State.notify(Config.orderBars(player, id), "info", player)
			return 0, false
		end
		Stashes.giveGear(player, id)
		State.notify("You took: " .. gear[id].Name, "good", player)
		State.fx("levelUp", State.rootOf(player).Position)
		return 1, false
	elseif AMMO[id] then
		player:SetAttribute("Kit_" .. id, (player:GetAttribute("Kit_" .. id) or 0) + amount)
		return amount, false
	end
	local got = Items.give(player, id, amount)
	return got, got < amount
end

local function take(player, stash, id, amount)
	amount = math.min(amount, Stashes.count(stash, id))
	if amount <= 0 then
		return 0, false
	end
	local got, full = hand(player, id, amount)
	if got > 0 then
		set(stash, id, Stashes.count(stash, id) - got)
	end
	return got, full
end

local function took(player, stash, got, full)
	if got > 0 then
		State.fx("pickup", stash.At)
		player:SetAttribute("Picks", (player:GetAttribute("Picks") or 0) + 1) -- the clients show the reach
		changed(stash)
	end
	if full then
		State.notify("Your bag is full", "danger", player)
	end
end

local function put(player, stash, id, amount)
	if not stash.Accepts[id] then
		return 0
	end
	local moved = Items.take(player, id, amount)
	if moved > 0 then
		set(stash, id, Stashes.count(stash, id) + moved)
	end
	return moved
end

function Stashes.putAll(player, stash)
	local total = 0
	for _, id in Config.ItemOrder do
		total += put(player, stash, id, math.huge)
	end
	if total > 0 then
		State.notify("Stored " .. total .. (total == 1 and " item" or " items"), "good", player)
		State.fx("pickup", stash.At)
		changed(stash)
	else
		State.notify("Nothing to store", "info", player)
	end
end

function Stashes.takeAll(player, stash)
	local total, tight = 0, false
	for _, entry in Stashes.list(stash) do
		local got, full = take(player, stash, entry[1], entry[2])
		total += got
		tight = tight or full
	end
	took(player, stash, total, tight)
end

-- What a client asks for --------------------------------------------------------------

Stashes.actions = {}

local function asked(player, config)
	local stash = typeof(config) == "Instance" and known[config]
	return stash and near(player, stash) and stash or nil
end

-- One kind of item, and how many: a whole number that makes sense
local function order(player, request)
	if type(request) ~= "table" or type(request.Id) ~= "string" or type(request.Count) ~= "number" then
		return nil
	end
	local count = request.Count
	if count ~= count or count < 1 then
		return nil
	end
	local stash = asked(player, request.Stash)
	if not stash or stash.First and not stash.Seen then
		return nil
	end
	return stash, math.floor(math.min(count, 999))
end

function Stashes.actions.StashOpen(player, config)
	local stash = asked(player, config)
	if stash then
		Stashes.open(player, stash)
	end
end

function Stashes.actions.StashTake(player, request)
	local stash, count = order(player, request)
	if stash then
		took(player, stash, take(player, stash, request.Id, count))
	end
end

function Stashes.actions.StashPut(player, request)
	local stash, count = order(player, request)
	if stash and Config.Items[request.Id] and put(player, stash, request.Id, count) > 0 then
		State.fx("pickup", stash.At)
		changed(stash)
	end
end

function Stashes.actions.StashTakeAll(player, config)
	local stash = asked(player, config)
	if stash and (stash.Seen or not stash.First) then
		Stashes.takeAll(player, stash)
	end
end

function Stashes.actions.StashPutAll(player, config)
	local stash = asked(player, config)
	if stash and (stash.Seen or not stash.First) then
		Stashes.putAll(player, stash)
	end
end

-- The two prompts of a store: open it, and put everything in at once
function Stashes.prompts(stash, parent, reach, storeText)
	local function prompt(action, key, pad, hold, offset, callback)
		local made = Instance.new("ProximityPrompt")
		made.ActionText = action
		made.ObjectText = stash.Title
		made.HoldDuration = hold
		made.MaxActivationDistance = reach
		made.RequiresLineOfSight = false
		made.KeyboardKeyCode = key
		made.GamepadKeyCode = pad
		made.UIOffset = Vector2.new(0, offset)
		made.Triggered:Connect(function(player)
			if near(player, stash) then
				callback(player, stash)
			end
		end)
		made.Parent = parent
		return made
	end
	local open = prompt("Open", Enum.KeyCode.E, Enum.KeyCode.ButtonX, 0, 0, Stashes.open)
	local store = storeText and prompt(storeText, Enum.KeyCode.T, Enum.KeyCode.ButtonY, 0.2, 76, Stashes.putAll)
	return open, store
end

-- Everything somebody carried, in one bag on the ground. player: nobody for a bag that was moved
function Stashes.dropBag(player, position, inside, title)
	local at = Items.floorAt(position + Vector3.new(2.6, 0, 1.6))
	local body = ItemLook.make("Bag")
	body.Name = "Bag"
	body.CanQuery = true
	body:PivotTo(CFrame.new(at + Vector3.new(0, 0.75, 0)) * CFrame.Angles(0, math.random() * 6, 0))
	body.Parent = bags
	local stash
	stash = Stashes.new({ Title = title or player and player.DisplayName .. "'s bag" or "A bag", At = at, Body = body, Inside = inside, Whole = true, Takes = Config.ItemOrder, Changed = function(this)
		if Stashes.isEmpty(this) then
			body:Destroy()
		end
	end })
	local prompt = Stashes.prompts(stash, body, 9)
	CollectionService:AddTag(prompt, "BuiltPrompt") -- a fallen friend comes first
	return stash
end

-- For a new run. What stood in the keep is gone, and nothing of it falls out
-- Bags in a place that is about to go, moved to another. test: is this position in it?
function Stashes.moveBags(test, to)
	for _, stash in table.clone(known) do
		local body = stash.Body
		if body and body.Parent == bags and test(stash.At) then
			local inside = {}
			for _, entry in Stashes.list(stash) do
				inside[entry[1]] = entry[2]
			end
			stash.Spill = nil
			body:Destroy()
			if next(inside) then
				Stashes.dropBag(nil, to, inside, stash.Title)
			end
		end
	end
end

function Stashes.reset()
	for config, stash in known do
		if stash.Spill then
			known[config] = nil
			config:Destroy()
		end
	end
	bags:ClearAllChildren()
end

return Stashes
