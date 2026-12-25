-- Keyboard, mouse and gamepad controls. Touch buttons live in the HUD.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local action = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Action")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local SWING_ANIMATION = "rbxassetid://522635514" -- Roblox's default R15 tool slash
local swingTrack, swingOwner

local function playSwing()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	if swingOwner ~= animator then
		local animation = Instance.new("Animation")
		animation.AnimationId = SWING_ANIMATION
		swingTrack = animator:LoadAnimation(animation)
		swingTrack.Priority = Enum.AnimationPriority.Action
		swingOwner = animator
	end
	swingTrack:Play(0.05, 1, 1.3)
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
	if not mouseOverButton() then
		swing()
	end
end)
bind("Axe", { K.One, K.DPadLeft }, send("Equip", "Axe"))
bind("Sword", { K.Two, K.DPadRight }, send("Equip", "Sword"))
bind("Lantern", { K.F, K.ButtonL1 }, send("Lantern"))
bind("Eat", { K.Q, K.DPadUp }, send("Eat"))
bind("Bandage", { K.B, K.DPadDown }, send("Bandage"))
bind("Palisade", { K.Z, K.ButtonR1 }, send("Place", "Palisade"))
bind("Torch", { K.X, K.ButtonL2 }, send("Place", "TorchStake"))

context.Parent = ReplicatedStorage

-- The HUD's touch Swing button fires the remote itself, so only add the animation
task.spawn(function()
	local function watch(object)
		if object:IsA("TextButton") and object.Text == "Swing" then
			object.Activated:Connect(playSwing)
		end
	end
	playerGui.DescendantAdded:Connect(watch)
	for _, object in playerGui:GetDescendants() do
		watch(object)
	end
end)
