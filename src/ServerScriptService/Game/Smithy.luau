-- The smithy in the keep: ore and coal from the stockpile become bars. Pumping the bellows melts them
-- faster, and a bar that is struck while it glows on the anvil goes into the bag of whoever struck it.
-- Every few strikes bring a free one. What nobody takes lies in the stockpile.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))
local State = require(script.Parent.State)
local Records = require(script.Parent.Records)
local Items = require(script.Parent.Items)

local S = Config.Smithy
local Smithy = {}

local WOOD = Color3.fromRGB(104, 70, 46)
local LEATHER = Color3.fromRGB(122, 74, 48)
local BRASS = Color3.fromRGB(206, 160, 84)

local queue = {} -- ores that wait, the first one melts
local left = 0 -- seconds until it has melted
local last = nil
local hot = nil -- { Part, Bar, Until }
local lastTaker = nil -- two may strike the same bar at once
local untaken = 0 -- bars of this batch that went to the stockpile
local nextPump = {}
local forge, base, mouth, strikePrompt, bellows

local melts = {}
for _, melt in S.Melts do
	melts[melt.Ore] = melt.Bar
end

local function speed()
	return State.get("Built_GreatBellows") > 0 and S.Bellows or 1
end

-- For the screen: what melts, when it is done and how many wait behind it
local function show()
	local ore = queue[1]
	State.set("SmeltOre", ore or "")
	State.set("SmeltWaiting", math.max(#queue - 1, 0))
	State.set("SmeltEnds", ore and workspace:GetServerTimeNow() + left / speed() or 0)
	State.set("SmeltFor", S.Seconds / speed())
	mouth.Fire.Size = ore and 5 or 3
	mouth.Fire.Heat = ore and 9 or 6
	mouth.PointLight.Range = ore and 24 or 16
	mouth.PointLight.Brightness = ore and 2.6 or 1.5
	forge.Smoke.Smoke.Enabled = ore ~= nil
end

local function near(player)
	return State.flatDistance(State.rootOf(player).Position, base.Position) <= S.Reach
end

local function store(bar, amount)
	State.set("Stock_" .. bar, State.get("Stock_" .. bar) + amount)
	if bar == "GoldBar" then
		Records.gold(amount)
	end
end

local function cool()
	if hot then
		hot.Part:Destroy()
		hot = nil
		strikePrompt.Enabled = false
	end
end

-- Nobody took it from the anvil in time. After the last one everybody hears where the bars are
local function leave()
	if hot then
		untaken += 1
		cool()
	end
	if untaken > 0 and not queue[1] then
		State.notify("Bars put in the stockpile: " .. untaken, "good")
		untaken = 0
	end
end

-- The bar is in the stockpile at once, so it is never lost. A strike moves it into the bag
local function cast(bar)
	if hot then
		untaken += 1
		cool()
	end
	store(bar, 1)
	lastTaker = nil
	local part = ItemLook.make(bar)
	part.CFrame = forge.ForgeCore.CFrame * CFrame.new(0, 0.35 + part.Size.Y / 2, 0)
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(255, 132, 48)
	part:ClearAllChildren()
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 150, 70)
	glow.Range = 10
	glow.Brightness = 2
	glow.Parent = part
	part.Parent = forge
	hot = { Part = part, Bar = bar, Until = os.clock() + S.Hot }
	strikePrompt.ObjectText = "Hot " .. Config.Items[bar].Name
	strikePrompt.Enabled = true
	State.fx("cast", part.Position)
end

local function strike(player)
	if not State.isAlive(player) or not State.isRunning() then
		return
	end
	if not hot then
		if lastTaker and lastTaker ~= player then
			State.notify(lastTaker.DisplayName .. " got to this bar first", "info", player)
		end
		return
	end
	local bar, at = hot.Bar, hot.Part.Position
	cool()
	lastTaker = player
	local name = Config.Items[bar].Name
	local stocked = State.get("Stock_" .. bar)
	local taken = stocked > 0 and Items.give(player, bar, 1) == 1
	if taken then
		State.set("Stock_" .. bar, stocked - 1)
	end
	local strikes = State.get("Strikes") + 1
	State.fx("strike", at)
	player:SetAttribute("Crafts", (player:GetAttribute("Crafts") or 0) + 1)
	if strikes >= S.Strikes then
		strikes = 0
		store(bar, 1)
		State.fx("levelBar", at)
		State.notify("A perfect strike! One more in the stockpile: " .. name, "good")
	elseif taken then
		State.notify("In your bag: " .. name .. ". Free bar in " .. S.Strikes - strikes, "good", player)
	end
	if not taken and stocked > 0 then
		State.notify("Your bag is full. In the stockpile: " .. name, "info", player)
	end
	State.set("Strikes", strikes)
	if not queue[1] then
		leave()
	end
end

local function pump(player)
	if not State.isAlive(player) or not State.isRunning() or os.clock() < (nextPump[player] or 0) then
		return
	end
	nextPump[player] = os.clock() + S.PumpRest
	player:SetAttribute("Picks", (player:GetAttribute("Picks") or 0) + 1)
	bellows:SetAttribute("Pumps", (bellows:GetAttribute("Pumps") or 0) + 1)
	State.fx("pump", bellows.Position)
	if queue[1] then
		left -= S.Pump
		show()
	else
		State.notify("Nothing is melting. Put ore in the furnace first", "info", player)
	end
end

-- order: { Ore, Count }
function Smithy.melt(player, order)
	if type(order) ~= "table" or not near(player) then
		return
	end
	local ore, count = order.Ore, order.Count
	if not melts[ore] or type(count) ~= "number" or count ~= count then
		return
	end
	local room = S.Most - #queue
	if room <= 0 then
		State.notify("The furnace is full. Pump the bellows!", "info", player)
		return
	end
	local able = math.min(State.get("Stock_" .. ore) // S.Ore, State.get("Stock_Coal") // S.Coal)
	count = math.clamp(math.floor(count), 1, math.max(math.min(room, able), 1))
	if not State.pay(player, { [ore] = S.Ore * count, Coal = S.Coal * count }, true) then
		return
	end
	if #queue == 0 then
		left = S.Seconds
	end
	for _ = 1, count do
		table.insert(queue, ore)
	end
	show()
	State.fx("feed", mouth.Position)
	player:SetAttribute("Picks", (player:GetAttribute("Picks") or 0) + 1)
end

function Smithy.step()
	local now = os.clock()
	local dt = math.min(now - (last or now), 1)
	last = now
	if hot and now > hot.Until then
		leave()
	end
	if not queue[1] then
		return
	end
	left -= dt * speed()
	if left <= 0 then
		local ore = table.remove(queue, 1)
		left = S.Seconds
		cast(melts[ore])
		show()
	end
end

local function prompt(part, name, action, object, callback)
	local made = Instance.new("ProximityPrompt")
	made.Name = name
	made.ActionText = action
	made.ObjectText = object
	made.RequiresLineOfSight = false
	made.MaxActivationDistance = 10
	if callback then
		made.Triggered:Connect(callback)
	end
	made.Parent = part
	return made
end

local function block(name, size, cframe, color, material, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanTouch = false
	part.Parent = forge
	return part
end

-- A big pair of bellows for the Great Bellows. Without them: the small ones
function Smithy.dress()
	for _, child in forge:GetChildren() do
		if child:GetAttribute("Extra") then
			child:Destroy()
		end
	end
	if State.get("Built_GreatBellows") == 0 then
		return
	end
	local at = base * CFrame.new(-6.4, 0, -2.6)
	for i, info in {
		{ Vector3.new(2.6, 0.4, 5), CFrame.new(0, 1, 0), WOOD, Enum.Material.WoodPlanks },
		{ Vector3.new(2.2, 1.5, 4.2), CFrame.new(0, 1.9, 0.2) * CFrame.Angles(-0.12, 0, 0), LEATHER, Enum.Material.Leather },
		{ Vector3.new(2.6, 0.4, 5), CFrame.new(0, 2.9, 0.1) * CFrame.Angles(-0.22, 0, 0), WOOD, Enum.Material.WoodPlanks },
		{ Vector3.new(0.4, 6, 0.4), CFrame.new(1.7, 3, 0), WOOD, Enum.Material.Wood },
		{ Vector3.new(4, 0.35, 0.35), CFrame.new(0.4, 5.7, 0) * CFrame.Angles(0, 0, 0.16), WOOD, Enum.Material.Wood },
		{ Vector3.new(0.3, 2.6, 0.3), CFrame.new(-1.1, 4.2, 0), BRASS, Enum.Material.Metal },
	} do
		block("Great" .. i, info[1], at * info[2], info[3], info[4]):SetAttribute("Extra", true)
	end
	local wheel = block("GreatWheel", Vector3.new(0.4, 3.4, 3.4), at * CFrame.new(2.1, 3.4, 0), BRASS, Enum.Material.Metal, Enum.PartType.Cylinder)
	wheel:SetAttribute("Extra", true)
end

function Smithy.setup()
	forge = workspace.World.Forge
	mouth = forge.Mouth
	base = forge.ForgeCore.CFrame * CFrame.new(0, -2.45, -4) -- the ground in front of the furnace

	local door = block("Door", Vector3.new(4, 4, 1), base * CFrame.new(0, 3, 0.4), WOOD, Enum.Material.Wood)
	door.Transparency = 1
	door.CanCollide, door.CanQuery, door.CastShadow = false, false, false
	prompt(door, "SmithPrompt", "Melt ore", "Smithy") -- the client opens the menu

	-- The bellows at the side: two boards and leather between them
	local side = base * CFrame.new(-4.6, 0, 1.4) * CFrame.Angles(0, 0.5, 0)
	block("BellowsLeg", Vector3.new(0.4, 1.7, 0.4), side * CFrame.new(-0.6, 0.85, 0.8), WOOD, Enum.Material.Wood)
	block("BellowsLeg", Vector3.new(0.4, 1.7, 0.4), side * CFrame.new(0.6, 0.85, 0.8), WOOD, Enum.Material.Wood)
	block("BellowsLeg", Vector3.new(0.4, 1.7, 0.4), side * CFrame.new(0, 0.85, -0.9), WOOD, Enum.Material.Wood)
	block("BellowsBoard", Vector3.new(1.9, 0.22, 2.9), side * CFrame.new(0, 1.75, 0), WOOD, Enum.Material.WoodPlanks)
	block("BellowsNose", Vector3.new(1.2, 0.34, 0.34), side * CFrame.new(0, 2, -1.9) * CFrame.Angles(0, math.pi / 2, 0), BRASS, Enum.Material.Metal, Enum.PartType.Cylinder)
	block("BellowsBag", Vector3.new(1.6, 0.8, 2.4), side * CFrame.new(0, 2.2, 0.1), LEATHER, Enum.Material.Leather)
	bellows = block("Bellows", Vector3.new(1.9, 0.22, 3), side * CFrame.new(0, 2.75, 0.1) * CFrame.Angles(-0.12, 0, 0), WOOD, Enum.Material.WoodPlanks)
	block("BellowsGrip", Vector3.new(0.3, 0.3, 1.2), side * CFrame.new(0, 2.98, 2), WOOD, Enum.Material.Wood)
	prompt(bellows, "PumpPrompt", "Pump", "Bellows", pump)

	strikePrompt = prompt(forge.ForgeCore, "StrikePrompt", "Strike and take", "Hot bar", strike)
	strikePrompt.KeyboardKeyCode = Enum.KeyCode.T
	strikePrompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	strikePrompt.MaxActivationDistance = 13
	strikePrompt.UIOffset = Vector2.new(0, 40)
	strikePrompt.Enabled = false

	local chimney = block("Smoke", Vector3.one, base * CFrame.new(-3.4, 13, -5), WOOD, Enum.Material.Wood)
	chimney.Transparency = 1
	chimney.CanCollide, chimney.CanQuery = false, false
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(110, 104, 104)
	smoke.Opacity = 0.18
	smoke.Size = 2
	smoke.RiseVelocity = 6
	smoke.Enabled = false
	smoke.Parent = chimney
	show()
end

function Smithy.forget(player)
	nextPump[player] = nil
	if lastTaker == player then
		lastTaker = nil
	end
end

function Smithy.reset()
	table.clear(queue)
	left = 0
	untaken = 0
	cool()
	State.set("Strikes", 0)
	Smithy.dress()
	show()
end

return Smithy
