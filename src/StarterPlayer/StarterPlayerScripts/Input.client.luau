-- Keyboard, mouse and gamepad controls, and which prompt gets the key. Touch buttons live in the HUD.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local action = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Action")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Moves.client.luau shows the swing on this
local function playSwing()
	player:SetAttribute("SwingNow", (player:GetAttribute("SwingNow") or 0) + 1)
end

-- The swing plays whenever the server is asked to swing, from any device
local lastSwing = 0

-- Where a shot goes: the point under the mouse, or what stands in front of you on other devices
local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude
local function aimPoint()
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local ray
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	else
		local best, bestScore = nil, 0.9 -- within about 25 degrees of where you look
		local look = (camera.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
		for _, model in workspace.Enemies:GetChildren() do
			local body = model:GetAttribute("Kind") == "Enemy" and model.PrimaryPart
			local way = body and (body.Position - root.Position) * Vector3.new(1, 0, 1)
			if way and way.Magnitude > 1 and way.Magnitude < 120 then
				local score = way.Unit:Dot(look) - way.Magnitude / 1000
				if score > bestScore then
					best, bestScore = body, score
				end
			end
		end
		if best then
			return best.Position
		end
		ray = camera:ViewportPointToRay(camera.ViewportSize.X / 2, camera.ViewportSize.Y * 0.45)
	end
	aimParams.FilterDescendantsInstances = { character, workspace:FindFirstChild("Gloom"), workspace:FindFirstChild("GroundItems") }
	if player:GetAttribute("Mount") then -- not at the ballista itself
		for _, model in workspace.Built:GetChildren() do
			if model.Name == "Ballista" then
				aimParams:AddToFilter(model)
			end
		end
	end
	-- Start past the character, so that nothing behind it is hit
	local skip = (camera.CFrame.Position - root.Position).Magnitude
	local hit = workspace:Raycast(ray.Origin + ray.Direction * skip, ray.Direction * 300, aimParams)
	return hit and hit.Position or ray.Origin + ray.Direction * 300
end

local function shoot()
	local aim = aimPoint()
	if aim and workspace:GetServerTimeNow() >= (player:GetAttribute("ReloadEnds") or 0) and os.clock() - lastSwing > 0.25 then
		lastSwing = os.clock()
		player:SetAttribute("AimAt", aim) -- Moves.client.luau turns the body
		action:FireServer("Shoot", aim)
	end
end

local function swing()
	if player:GetAttribute("Status") ~= "Alive" then
		return
	elseif player:GetAttribute("Equipped") == "Gun" then
		shoot()
		return
	end
	local weapon = Config.Weapons[Config.meleeId(player)]
	if os.clock() - lastSwing < weapon.Cooldown then
		return
	end
	lastSwing = os.clock()
	playSwing()
	action:FireServer("Swing")
end

local function mouseOverButton()
	if UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then
		return false
	end
	local position = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
	for _, object in playerGui:GetGuiObjectsAtPosition(position.X, position.Y) do
		if object:IsA("GuiButton") or object:IsA("ScrollingFrame") or object:FindFirstAncestor("StashGui") then
			return true
		end
	end
	return false
end

-- A click or a tap on a chest opens it. Not in a fight, and not from far away
local function touchStash(ray)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or player:GetAttribute("Status") ~= "Alive" or player:GetAttribute("Building") or player:GetAttribute("Mount") then
		return false
	end
	aimParams.FilterDescendantsInstances = { character, workspace:FindFirstChild("Gloom"), workspace:FindFirstChild("GroundItems") }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 200, aimParams)
	local object = hit and hit.Instance
	while object and object ~= workspace do
		local link = object:FindFirstChild("Stash")
		local stash = link and link:IsA("ObjectValue") and link.Value
		if stash then
			local way = (stash:GetAttribute("At") - root.Position) * Vector3.new(1, 0, 1)
			if way.Magnitude > 12 or stash:GetAttribute("Idle") then
				return false
			end
			for _, model in workspace.Enemies:GetChildren() do
				local body = model:GetAttribute("Kind") == "Enemy" and model.PrimaryPart
				if body and (body.Position - root.Position).Magnitude < 14 then
					return false
				end
			end
			action:FireServer("StashOpen", stash)
			return true
		end
		object = object.Parent
	end
	return false
end

UserInputService.TouchTapInWorld:Connect(function(position, taken)
	if not taken and not player:GetAttribute("Filming") and not player:GetAttribute("Spectating") then
		touchStash(workspace.CurrentCamera:ViewportPointToRay(position.X, position.Y)) -- a tap counts the top bar in
	end
end)

local context = Instance.new("InputContext")
context.Name = "GrimwatchPlay"

local function bind(name, keys, callback)
	local input = Instance.new("InputAction")
	input.Name = name
	input.Type = Enum.InputActionType.Bool
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = input
	end
	input.Pressed:Connect(callback)
	input.Parent = context
end

local function send(name, argument)
	return function()
		action:FireServer(name, argument)
	end
end

local K = Enum.KeyCode
bind("Swing", { K.MouseLeftButton, K.ButtonR2 }, function()
	if mouseOverButton() or player:GetAttribute("Building") then
		return
	elseif UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		if touchStash(workspace.CurrentCamera:ViewportPointToRay(mouse.X, mouse.Y)) then
			return
		end
	end
	swing()
end)
bind("Axe", { K.One, K.DPadLeft }, send("Equip", "Axe"))
bind("Sword", { K.Two }, send("Equip", "Sword"))
bind("NextWeapon", { K.DPadRight }, function() -- sword, then gun
	local hand = player:GetAttribute("Equipped")
	local gun = (player:GetAttribute("Gun") or "") ~= ""
	action:FireServer("Equip", (hand == "Sword" or not player:GetAttribute("HasSword")) and gun and "Gun" or "Sword")
end)
bind("Gun", { K.Three }, send("Equip", "Gun"))
bind("Lantern", { K.F, K.ButtonL1 }, send("Lantern"))
bind("Eat", { K.Q, K.DPadUp }, send("Eat"))
bind("Heal", { K.B, K.DPadDown }, send("Heal"))
bind("Ping", { K.E, K.ButtonX }, function()
	if player:GetAttribute("Status") == "Downed" then
		action:FireServer("Ping")
	end
end)

-- Hold to run. On a gamepad a click on the stick, until you stop
do
	local run = Instance.new("InputAction")
	run.Name = "Run"
	run.Type = Enum.InputActionType.Bool
	for _, key in { K.LeftShift, K.ButtonL3 } do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = run
	end
	run.Pressed:Connect(function()
		action:FireServer("Sprint", true)
	end)
	run.Released:Connect(function()
		if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			action:FireServer("Sprint", false)
		end
	end)
	run.Parent = context
end

context.Parent = ReplicatedStorage

-- Roblox shows one prompt per key, the nearest. Without this, loot on the ground hides a
-- fallen friend, or the Beacon from someone who brings fuel.
local world = workspace:WaitForChild("World")
local loot = workspace:WaitForChild("GroundItems")
local STATIONS = {
	{ Place = "Beacon", Part = "Bowl", Uses = { "Log", "Coal", "RawMeat" } },
	{ Place = "Cauldron", Part = "CookCore", Uses = { "Turnip" } },
	{ Place = "Stockpile", Part = "StockCore", Uses = Config.StockItems },
	{ Place = "CraftTable", Part = "TableCore", Uses = {} },
	{ Place = "Forge", Part = "Door", Uses = {} },
	{ Place = "Forge", Part = "Bellows", Uses = {} },
}

local function enable(prompt, on)
	if prompt.Enabled ~= on then
		prompt.Enabled = on
	end
end

local function carriesAny(ids)
	for _, id in ids do
		if (player:GetAttribute("Inv_" .. id) or 0) > 0 then
			return true
		end
	end
	return false
end

local function sortPrompts()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local function near(prompt)
		return (prompt.Parent.Position - root.Position).Magnitude <= prompt.MaxActivationDistance
	end

	local friendDown = false
	for _, other in Players:GetPlayers() do
		local body = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		local prompt = body and body:FindFirstChild("RevivePrompt")
		if prompt and other == player then
			enable(prompt, false) -- nobody can revive themselves
		elseif prompt then
			prompt.HoldDuration = Config.ReviveSeconds * (player:GetAttribute("Order") == "Healer" and Config.Order.Hold or 1)
			friendDown = friendDown or near(prompt)
		end
	end

	local full = (player:GetAttribute("SatchelUsed") or 0) >= (player:GetAttribute("SatchelCap") or 0)
	local lootWaits = friendDown
	for _, station in STATIONS do
		local place = world:FindFirstChild(station.Place)
		local part = place and place:FindFirstChild(station.Part)
		for _, prompt in part and part:GetChildren() or {} do
			if prompt:IsA("ProximityPrompt") then
				enable(prompt, not friendDown)
				if near(prompt) and (full or carriesAny(station.Uses)) then
					lootWaits = true
				end
			end
		end
	end
	for _, prompt in CollectionService:GetTagged("BuiltPrompt") do
		enable(prompt, not friendDown and not prompt:GetAttribute("Idle"))
	end
	for _, item in loot:GetChildren() do
		local prompt = item:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			enable(prompt, not lootWaits)
		end
	end
end

task.spawn(function()
	while true do
		sortPrompts()
		task.wait(0.15)
	end
end)

-- The HUD's touch Swing button: a tap swings once, a finger that stays on it keeps swinging
task.spawn(function()
	local function watch(object)
		if not object:IsA("TextButton") or object.Name ~= "Swing" then
			return
		end
		local finger = nil
		object.InputBegan:Connect(function(input)
			local kind = input.UserInputType
			if finger or (kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1) then
				return
			end
			finger = input
			while finger == input and input.UserInputState ~= Enum.UserInputState.End and input.UserInputState ~= Enum.UserInputState.Cancel do
				swing()
				task.wait(0.05)
			end
			if finger == input then
				finger = nil
			end
		end)
		object.InputEnded:Connect(function(input)
			if input == finger then
				finger = nil
			end
		end)
	end
	playerGui.DescendantAdded:Connect(watch)
	for _, object in playerGui:GetDescendants() do
		watch(object)
	end
end)
