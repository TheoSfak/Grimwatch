-- On touch: the button for "Pick up", "Open", "Feed" and all the rest sits at the right, under the
-- thumb, instead of on the thing itself in the middle of the screen. A small gold dot marks the thing.
-- With a keyboard or a gamepad Roblox's own buttons stay.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Screen = require(ReplicatedStorage:WaitForChild("Screen"))

local GOLD = Color3.fromRGB(245, 204, 92)
local EMBER = Color3.fromRGB(240, 142, 52)
local PANEL = Color3.fromRGB(16, 14, 18)
local TEXT = Color3.fromRGB(232, 220, 196)
local DIM = Color3.fromRGB(178, 166, 146)

local gui = Instance.new("ScreenGui")
gui.Name = "UseButton"
gui.ResetOnSpawn = false
gui.ClipToDeviceSafeArea = false
gui.DisplayOrder = 1 -- like the other round buttons: above the touch stick, below every window
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local root = Instance.new("Frame")
root.Name = "Root"
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.fromScale(0.5, 0.5)
root.BackgroundTransparency = 1
root.Parent = gui
local uiScale, scaleChanged = Screen.fit(gui, root)

-- Right above the row with Run. A second action of the same thing goes on top
local column = Instance.new("Frame")
column.Name = "Column"
column.AnchorPoint = Vector2.new(1, 1)
column.Size = UDim2.fromOffset(150, 110)
column.BackgroundTransparency = 1
column.Parent = root
local list = Instance.new("UIListLayout")
list.VerticalAlignment = Enum.VerticalAlignment.Bottom
list.HorizontalAlignment = Enum.HorizontalAlignment.Right
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Padding = UDim.new(0, 6)
list.Parent = column

local function place()
	local tablet = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) > 500
	column.Position = UDim2.new(1, -14, 1, -((tablet and 222 or 104) / uiScale.Scale + 58))
end
scaleChanged:Connect(place)
place()

local function label(parent, order, size, color, font)
	local made = Instance.new("TextLabel")
	made.LayoutOrder = order
	made.AutomaticSize = Enum.AutomaticSize.Y
	made.Size = UDim2.new(1, 0, 0, 0)
	made.BackgroundTransparency = 1
	made.Font = font
	made.TextSize = size
	made.TextColor3 = color
	made.TextWrapped = true
	made.ZIndex = 2
	made.Parent = parent
	return made
end

local shown = {} -- prompt -> its cleanup

local function show(prompt)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom or shown[prompt] then
		return
	end
	local connections = {}

	local button = Instance.new("TextButton")
	button.Name = "Use"
	button.LayoutOrder = prompt.KeyboardKeyCode == Enum.KeyCode.E and 2 or 1
	button.Size = UDim2.new(1, 0, 0, 48)
	button.AutomaticSize = Enum.AutomaticSize.Y
	button.BackgroundColor3 = PANEL
	button.BackgroundTransparency = 0.2
	button.AutoButtonColor = false
	button.Text = ""
	button.ClipsDescendants = true
	button.Parent = column
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Color = EMBER
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	-- Fills up while a finger holds it
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = EMBER
	fill.BackgroundTransparency = 0.35
	fill.BorderSizePixel = 0
	fill.Parent = button
	corner:Clone().Parent = fill

	local words = Instance.new("Frame")
	words.Size = UDim2.new(1, 0, 0, 48)
	words.AutomaticSize = Enum.AutomaticSize.Y
	words.BackgroundTransparency = 1
	words.ZIndex = 2
	words.Parent = button
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 5), UDim.new(0, 5)
	padding.Parent = words
	local rows = Instance.new("UIListLayout")
	rows.VerticalAlignment = Enum.VerticalAlignment.Center
	rows.SortOrder = Enum.SortOrder.LayoutOrder
	rows.Parent = words
	local action = label(words, 1, 15, TEXT, Enum.Font.GothamBold)
	local object = label(words, 2, 12, DIM, Enum.Font.GothamMedium)
	local function write()
		action.Text = prompt.ActionText
		object.Text = prompt.ObjectText
		object.Visible = prompt.ObjectText ~= ""
	end
	write()
	table.insert(connections, prompt:GetPropertyChangedSignal("ActionText"):Connect(write))
	table.insert(connections, prompt:GetPropertyChangedSignal("ObjectText"):Connect(write))

	-- What it is about
	local dot
	local thing = prompt.Parent
	if thing and (thing:IsA("BasePart") or thing:IsA("Attachment") or thing:IsA("Model")) then
		dot = Instance.new("BillboardGui")
		dot.Name = "UseDot"
		dot.Adornee = thing
		dot.Size = UDim2.fromOffset(14, 14)
		dot.AlwaysOnTop = true
		dot.ResetOnSpawn = false
		local point = Instance.new("Frame")
		point.AnchorPoint = Vector2.new(0.5, 0.5)
		point.Position = UDim2.fromScale(0.5, 0.5)
		point.Size = UDim2.fromOffset(9, 9)
		point.BackgroundColor3 = GOLD
		point.Parent = dot
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = point
		local edge = Instance.new("UIStroke")
		edge.Color = PANEL
		edge.Thickness = 2
		edge.Parent = point
		dot.Parent = gui
	end

	local finger -- the touch that holds the button
	local filling
	local function release()
		if finger then
			finger = nil
			prompt:InputHoldEnd()
		end
		button.BackgroundColor3 = PANEL
		if filling then
			filling:Cancel()
			filling = nil
		end
		fill.Size = UDim2.fromScale(0, 1)
	end
	table.insert(connections, button.InputBegan:Connect(function(input)
		local press = input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
		if finger or not press or input.UserInputState ~= Enum.UserInputState.Begin then
			return
		end
		finger = input
		button.BackgroundColor3 = Color3.fromRGB(70, 48, 30)
		if prompt.HoldDuration > 0 then
			filling = TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) })
			filling:Play()
		end
		prompt:InputHoldBegin()
	end))
	-- Anywhere on the screen: a finger that slides off the button lets go as well
	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if input == finger or finger and input.UserInputType == Enum.UserInputType.MouseButton1 then
			release()
		end
	end))

	shown[prompt] = function()
		shown[prompt] = nil
		release()
		for _, connection in connections do
			connection:Disconnect()
		end
		button:Destroy()
		if dot then
			dot:Destroy()
		end
	end
end

ProximityPromptService.PromptShown:Connect(show)
ProximityPromptService.PromptHidden:Connect(function(prompt)
	if shown[prompt] then
		shown[prompt]()
	end
end)

local function dress(thing)
	if thing:IsA("ProximityPrompt") then
		thing.Style = Screen.touch() and Enum.ProximityPromptStyle.Custom or Enum.ProximityPromptStyle.Default
	end
end
local function dressAll()
	for _, hide in table.clone(shown) do
		hide()
	end
	for _, thing in workspace:GetDescendants() do
		dress(thing)
	end
end
workspace.DescendantAdded:Connect(dress)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(dressAll)
dressAll()
