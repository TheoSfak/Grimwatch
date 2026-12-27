-- The name of a region, for a few seconds, when someone walks into it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local Land = require(ReplicatedStorage:WaitForChild("Land"))
local player = Players.LocalPlayer
local run = ReplicatedStorage:WaitForChild("RunState")

local gui = Instance.new("ScreenGui")
gui.Name = "RegionName"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = 2
gui.Parent = player:WaitForChild("PlayerGui")

local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0.5, 0)
card.Position = UDim2.new(0.5, 0, 0.2, 0)
card.Size = UDim2.fromOffset(420, 60)
card.BackgroundTransparency = 1
card.Parent = gui

local function line(y, height, font, size, color)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(0, y)
	label.Size = UDim2.new(1, 0, 0, height)
	label.Font = font
	label.TextSize = size
	label.TextColor3 = color
	label.Text = ""
	label.TextTransparency = 1
	label.TextStrokeTransparency = 1
	label.TextStrokeColor3 = Color3.fromRGB(16, 14, 18)
	label.Parent = card
	return label
end
local title = line(0, 34, Enum.Font.Fondamento, 30, Color3.fromRGB(232, 220, 196))
local info = line(34, 20, Enum.Font.GothamMedium, 14, Color3.fromRGB(206, 196, 176))

local function fade(seconds, transparency)
	for _, label in { title, info } do
		TweenService:Create(label, TweenInfo.new(seconds), { TextTransparency = transparency, TextStrokeTransparency = 0.5 + transparency / 2 }):Play()
	end
end

local shows = 0
local function show(id)
	local region = Land.Regions[id]
	title.Text, title.TextColor3 = region.Name, region.Color:Lerp(Color3.new(1, 1, 1), 0.35)
	info.Text = region.Info or "Home"
	shows += 1
	local mine = shows
	fade(0.7, 0)
	task.wait(3.6)
	if mine == shows then
		fade(1, 1)
	end
end

-- Someone who walks along a border does not see names all the time
local here, seen = "Hearthwood", {}
while task.wait(0.5) do
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local phase = run:GetAttribute("Phase")
	if root and root.Position.Y < 200 and (phase == "Day" or phase == "Night") then
		local id = Land.regionAt(root.Position.X, root.Position.Z)
		if id ~= here then
			here = id
			if os.clock() - (seen[id] or -math.huge) > 90 then
				task.spawn(show, id)
			end
			seen[id] = os.clock()
		end
	end
end
