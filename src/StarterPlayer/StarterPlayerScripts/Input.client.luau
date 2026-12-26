-- Keyboard, mouse and gamepad controls, and which prompt gets the key. Touch buttons live in the HUD.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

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
local function swing()
	local weapon = Config.Weapons[player:GetAttribute("Equipped") or "Axe"]
	if player:GetAttribute("Status") ~= "Alive" or os.clock() - lastSwing < weapon.Cooldown then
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
		if object:IsA("GuiButton") or object:IsA("ScrollingFrame") then
			return true
		end
	end
	return false
end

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
	if not mouseOverButton() and not player:GetAttribute("Building") then
		swing()
	end
end)
bind("Axe", { K.One, K.DPadLeft }, send("Equip", "Axe"))
bind("Sword", { K.Two, K.DPadRight }, send("Equip", "Sword"))
bind("Lantern", { K.F, K.ButtonL1 }, send("Lantern"))
bind("Eat", { K.Q, K.DPadUp }, send("Eat"))
bind("Bandage", { K.B, K.DPadDown }, send("Bandage"))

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
		elseif prompt and near(prompt) then
			friendDown = true
		end
	end

	local full = (player:GetAttribute("SatchelUsed") or 0) >= (player:GetAttribute("SatchelCap") or 0)
	local lootWaits = friendDown
	for _, station in STATIONS do
		local place = world:FindFirstChild(station.Place)
		local part = place and place:FindFirstChild(station.Part)
		local prompt = part and part:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			enable(prompt, not friendDown)
			if near(prompt) and (full or carriesAny(station.Uses)) then
				lootWaits = true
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
		if not object:IsA("TextButton") or object.Text ~= "Swing" then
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
