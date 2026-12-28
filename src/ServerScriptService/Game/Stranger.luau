-- The stranger at the gate. Before dusk an old man asks for shelter. Whoever is let in sits by the fire:
-- an honest one trades the next day, a false one throws off his hood in the night, inside the walls.
-- What gives him away: an honest man coughs, a false one clinks, and his eyes flash red in the light of a
-- lantern. Numbers and goods: Config.Stranger. Body: StrangerKit. Movements: SurpriseView.client.luau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))
local State = require(script.Parent.State)
local Items = require(script.Parent.Items)
local Enemies = require(script.Parent.Enemies)
local PlayerSystem = require(script.Parent.PlayerSystem)
local StrangerKit = require(script.Parent.StrangerKit)

local Stranger = {}

local S = Config.Stranger
local rng = Random.new()

local folder = workspace:FindFirstChild("Guests") or Instance.new("Folder")
folder.Name = "Guests"
folder.Parent = workspace
Stranger.folder = folder

local nextAt, due, building = 0, false, false
local runs = 0
local forced = nil -- an admin wants an "honest" or a "false" one
local guest = nil -- { Model, Root, Humanoid, False, Step, Since, Goal, Votes... }
local cloth = nil

local function clear()
	if guest then
		guest.Model:Destroy()
		guest = nil
	end
	if cloth then
		cloth:Destroy()
		cloth = nil
	end
end

function Stranger.reset()
	clear()
	due, forced, building = false, nil, false
	runs += 1
	nextAt = rng:NextInteger(S.First[1], S.First[2])
end

-- In the morning. number: the night that comes. quiet: neither a raid nor a special night
function Stranger.plan(number, quiet)
	due = quiet and number >= nextAt and not guest
end

-- The false dawn does not come while he is here
function Stranger.isHere()
	return guest ~= nil
end

local function heightOf(unit)
	return unit.Humanoid.HipHeight + unit.Root.Size.Y / 2
end

local function pose(name)
	guest.Model:SetAttribute("Pose", name)
	for _, part in guest.Model:GetChildren() do
		if part.Name == "Staff" then -- laid aside
			part.Transparency = (name == "Sit" or name == "Trade") and 1 or 0
		end
	end
end

local function step(name, goal)
	guest.Step = name
	guest.Since = os.clock()
	guest.Goal = goal
end

-- Stands still, so that nobody can push him
local function stand(spot, look, lower)
	guest.Root.AssemblyLinearVelocity = Vector3.zero
	guest.Root.Anchored = true
	local at = spot + Vector3.new(0, heightOf(guest) - (lower or 0), 0)
	guest.Model:PivotTo(CFrame.lookAt(at, Vector3.new(look.X, at.Y, look.Z)))
end

local function walk(name, goal)
	guest.Root.Anchored = false
	guest.Root:SetNetworkOwner(nil)
	guest.Model:SetAttribute("Asks", nil)
	pose("Walk")
	step(name, goal)
end

-- True when he is there. A wall in his way holds him up only for so long
local function walked(seconds)
	if State.flatDistance(guest.Root.Position, guest.Goal) < 3 or os.clock() - guest.Since > seconds then
		return true
	end
	Enemies.steer(guest, guest.Goal)
	return false
end

-- He throws off his hood ----------------------------------------------------------------

local function reveal(inside)
	local at = guest.Root.Position
	local ground = Items.groundAt(at.X, at.Z)
	clear()
	State.fx("hoodOff", at)
	local spoils = inside and S.Spoils.Inside or S.Spoils.Outside
	local traitor = Enemies.spawnHunter("Oathbroken", ground, S.Tough)
	if traitor then
		traitor.HeldUntil = os.clock() + 1.5
		traitor.Cause = "Traitor"
		traitor.Spoils = spoils
	end
	if not inside then
		State.notify("You saw through him! He throws off his hood", "danger")
		return
	end
	State.notify("He was no beggar! The old man lets raiders into the keep!", "danger")
	State.fx("horn", at)
	local angle = rng:NextNumber(0, math.pi * 2)
	local radius = State.get("SafeRadius") + 16
	for i = 1, math.min(#State.playing(), S.Friends) do
		local turn = angle + i * 7 / radius
		local friend = Enemies.spawnHunter("Oathbroken", Items.groundAt(math.cos(turn) * radius, math.sin(turn) * radius))
		if friend then
			friend.Cause = "Traitor"
		end
	end
end

-- He slept beside the fire and nobody was awake to see him go
local function steal()
	if State.get("HomeLevel") >= 4 and State.get("HomeStands") then
		State.notify("The old man is gone. He could not open your vault", "info")
		return
	end
	local taken = 0
	for _, id in S.Steals do
		local amount = math.floor(State.get("Stock_" .. id) * S.Share)
		if amount > 0 then
			State.set("Stock_" .. id, State.get("Stock_" .. id) - amount)
			taken += amount
		end
	end
	State.notify(taken > 0 and "The old man is gone, and he robbed your stockpile!" or "The old man is gone without a word", taken > 0 and "danger" or "info")
end

-- The question ---------------------------------------------------------------------------

local function answer(letIn)
	for _, prompt in guest.Prompts do
		prompt:Destroy()
	end
	guest.Prompts = {}
	if letIn then
		State.notify("The old man sits down by your fire", "info")
		walk("In", Items.groundAt(S.Seat.X, S.Seat.Z))
	else
		State.notify("The old man turns back into the dark", "info")
		local at = guest.Root.Position * Vector3.new(1, 0, 1)
		local out = (at.Magnitude > 1 and at.Unit or Vector3.xAxis) * (State.get("SafeRadius") + 75)
		walk("Go", Items.groundAt(out.X, out.Z))
	end
end

-- Alone or with one friend the first word counts. With more of them it takes most of those who stand
local function vote(player, letIn)
	if not guest or guest.Step ~= "Ask" then
		return
	end
	guest.Votes[player] = letIn and "In" or "Out"
	local alive = State.alivePlayers()
	local count = 0
	for _, friend in alive do
		count += guest.Votes[friend] == guest.Votes[player] and 1 or 0
	end
	local needed = #alive <= 2 and 1 or #alive // 2 + 1
	if count >= needed then
		answer(letIn)
	else
		State.notify(player.DisplayName .. (letIn and " wants to let him in" or " wants to send him away"), "info")
	end
end

local function ask(action, key, button, letIn)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = "Old man"
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 13
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = key
	prompt.GamepadKeyCode = button
	prompt.UIOffset = letIn and Vector2.new(0, 0) or Vector2.new(0, 84)
	prompt.Triggered:Connect(function(player)
		if State.isAlive(player) and State.isRunning() then
			vote(player, letIn)
		end
	end)
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	prompt.Parent = guest.Root
	table.insert(guest.Prompts, prompt)
end

-- He comes to the gate that is nearest to one of the players
local function come()
	building = true
	local tag = runs
	local model = StrangerKit.build()
	local same = tag == runs -- or a new run began in the meantime
	if same then
		building = false
	end
	if not model or not same or guest or State.get("Phase") ~= "Day" then
		if model then
			model:Destroy()
		end
		return
	end
	due = false
	nextAt = State.get("Night") + 1 + rng:NextInteger(S.Again[1], S.Again[2])
	local angle = rng:NextNumber(0, math.pi * 2)
	local people = State.alivePlayers()
	local first = #people > 0 and State.rootOf(people[rng:NextInteger(1, #people)]).Position
	if first and Vector2.new(first.X, first.Z).Magnitude > 4 then
		angle = math.atan2(first.Z, first.X)
	end
	angle = math.round(angle / (math.pi / 2)) * math.pi / 2 -- one of the four roads: nothing grows there
	local edge = State.get("SafeRadius")
	local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
	guest = {
		Model = model,
		Root = model.PrimaryPart,
		Humanoid = model:FindFirstChildOfClass("Humanoid"),
		Votes = {},
		Prompts = {},
		Next = 0,
		NextLook = 0,
	}
	if forced then
		guest.False = forced == "false"
	else
		guest.False = rng:NextNumber() < S.FalseChance
	end
	forced = nil
	guest.Acts = rng:NextNumber(S.Acts[1], S.Acts[2])
	local from = Items.groundAt(way.X * (edge + 44), way.Z * (edge + 44))
	model:PivotTo(CFrame.lookAt(from + Vector3.new(0, heightOf(guest) + 0.2, 0), Vector3.new(0, from.Y + heightOf(guest) + 0.2, 0)))
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model.Parent = folder
	walk("Come", Items.groundAt(way.X * (edge + 9), way.Z * (edge + 9)))
end

-- 1: an "honest" one, 2: a "false" one. For admins
function Stranger.force(kind)
	if guest or building or State.get("Phase") ~= "Day" then
		return false
	end
	forced = kind
	task.spawn(come)
	return true
end

-- Goods ----------------------------------------------------------------------------------

local function sell(ware, spot)
	local look = ItemLook.make(ware.Id)
	look:PivotTo(CFrame.new(spot))
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Buy: " .. ware.Price
	prompt.ObjectText = ware.Name
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	local left = ware.Gear and 1 or math.max(#State.playing(), 1)
	prompt.Triggered:Connect(function(player)
		if left <= 0 or not State.isAlive(player) or not State.isRunning() then
			return
		elseif ware.Gear and player:GetAttribute("Own_" .. ware.Id) then
			State.notify("You have this already. Leave it for a friend", "info", player)
			return
		elseif ware.Gear and Config.orderBars(player, ware.Id) then
			State.notify(Config.orderBars(player, ware.Id), "info", player)
			return
		elseif not State.pay(player, ware.Cost) then
			return
		end
		left -= 1
		if ware.Gear then
			PlayerSystem.giveGear(player, ware.Id)
			State.notify("You bought: " .. ware.Name, "good", player)
		else
			local fitted = Items.give(player, ware.Id, ware.Gives)
			if fitted < ware.Gives then
				Items.drop(ware.Id, State.isAlive(player) and State.rootOf(player).Position or spot, ware.Gives - fitted)
			end
			State.notify("You bought: " .. ware.Name, "good", player)
		end
		State.fx("chest", spot)
		if left <= 0 then
			look:Destroy()
		end
	end)
	prompt.Parent = look
	look.Parent = cloth
end

local function trade()
	local front = CFrame.lookAt(Items.groundAt(S.Shop.X, S.Shop.Z), Items.groundAt(S.Shop.X, S.Shop.Z) + Vector3.new(S.Shop.X, 0, S.Shop.Z))
	cloth = StrangerKit.cloth(front)
	cloth.Parent = folder
	stand(Items.groundAt((front * Vector3.new(0, 0, 3.6)).X, (front * Vector3.new(0, 0, 3.6)).Z), front * Vector3.new(0, 0, -9))
	pose("Trade")
	step("Trade")
	local goods, rare = table.clone(S.Goods), S.Rare[rng:NextInteger(1, #S.Rare)]
	rng:Shuffle(goods)
	for i, ware in { goods[1], rare, goods[2] } do
		local spot = cloth:FindFirstChild("Spot" .. i, true)
		sell(ware, spot and spot.WorldPosition or front * Vector3.new((i - 2) * 3, 2.5, 0))
	end
	for id, amount in S.Thanks do
		Items.drop(id, front * Vector3.new(0, 1, -5), amount)
	end
	State.notify("The old man thanks you. He is a trader, and he stays until dusk", "good")
end

local function goAway()
	if cloth then
		cloth:Destroy()
		cloth = nil
	end
	local at = guest.Root.Position * Vector3.new(1, 0, 1)
	local out = (at.Magnitude > 1 and at.Unit or Vector3.xAxis) * (State.get("SafeRadius") + 75)
	walk("Go", Items.groundAt(out.X, out.Z))
end

-- What a careful player notices -----------------------------------------------------------

local function giveSigns()
	local now = os.clock()
	local at = guest.Root.Position
	if now >= guest.Next then
		guest.Next = now + (guest.Step == "Ask" and rng:NextNumber(3, 4.5) or rng:NextNumber(6, 9))
		State.fx(guest.False and "strangerClink" or "strangerCough", at)
	end
	if now < guest.NextLook then
		return
	end
	for _, player in State.alivePlayers() do
		if player:GetAttribute("LanternOn") then
			local root = State.rootOf(player)
			local way = (at - root.Position) * Vector3.new(1, 0, 1)
			if way.Magnitude < S.LightReach and way.Magnitude > 0.1 and root.CFrame.LookVector:Dot(way.Unit) > 0.6 then
				guest.NextLook = now + 2.4
				local model = guest.Model
				model:SetAttribute("Eyes", guest.False and "red" or "kind")
				task.delay(0.7, model.SetAttribute, model, "Eyes", nil)
				return
			end
		end
	end
end

-- Every step of day and night. left: seconds until it ends
function Stranger.step(phase, left)
	if not guest then
		if due and phase == "Day" and left <= S.Arrives and not building then
			task.spawn(come)
		end
		return
	end
	if not guest.Root:IsDescendantOf(workspace) then -- fell out of the world
		clear()
		return
	end
	local night = phase == "Night"
	if guest.Step == "Come" then
		if walked(16) then
			stand(guest.Goal, Vector3.zero)
			step("Ask")
			pose("Stand")
			guest.Model:SetAttribute("Asks", true)
			ask("Let him in", Enum.KeyCode.E, Enum.KeyCode.ButtonX, true)
			ask("Send him away", Enum.KeyCode.T, Enum.KeyCode.ButtonY, false)
			State.fx("knock", guest.Root.Position)
			State.notify("An old man asks for shelter. Look at him well before you answer", "info")
		end
	elseif guest.Step == "Ask" then
		giveSigns()
		if night then
			answer(false)
		end
	elseif guest.Step == "In" then
		if walked(14) then
			stand(guest.Goal, Vector3.zero, S.SitLower)
			pose("Sit")
			step("Sit")
		end
	elseif guest.Step == "Sit" then
		giveSigns()
		if guest.False and night and left <= guest.Acts then
			reveal(true)
		end
	elseif guest.Step == "Trade" then
		if night or left <= Config.DuskSeconds then
			State.notify("The trader moves on. He wishes you quiet nights", "info")
			goAway()
		end
	elseif guest.Step == "Go" then
		local gone = walked(18)
		local far = State.flatDistance(guest.Root.Position, Vector3.zero) > State.get("SafeRadius") + 40
		if guest.False and (far or gone) then
			reveal(false)
		elseif gone then
			clear()
		end
	end
end

function Stranger.dawn()
	if not guest or guest.Step ~= "Sit" and guest.Step ~= "In" then
		return
	end
	if guest.False then
		clear()
		steal()
	else
		trade()
	end
end

return Stranger
