-- The menu of the smithy: what the furnace can melt. Also the sign over it with what melts now, and
-- the bellows that go down when someone pumps.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))

local S = Config.Smithy
local player = Players.LocalPlayer
local run = ReplicatedStorage:WaitForChild("RunState")
local action = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Action")

-- The same colours as the Craft Table
local PANEL = Color3.fromRGB(16, 14, 18)
local CARD = Color3.fromRGB(26, 22, 28)
local BORDER = Color3.fromRGB(92, 74, 50)
local TEXT = Color3.fromRGB(232, 220, 196)
local DIM = Color3.fromRGB(148, 138, 122)
local EMBER = Color3.fromRGB(240, 142, 52)
local SHORT = Color3.fromRGB(255, 92, 80)
local GOOD = Color3.fromRGB(92, 174, 102)
local WIDTH, HEIGHT = 420, 292
local FAR = 18

local function make(class, parent, props)
	local made = Instance.new(class)
	for key, value in props do
		made[key] = value
	end
	made.Parent = parent
	return made
end

local function round(parent, stroke)
	make("UICorner", parent, { CornerRadius = UDim.new(0, 6) })
	return make("UIStroke", parent, { Color = stroke or BORDER, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), { Name = "SmithyGui", ResetOnSpawn = false, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
local panel = make("Frame", gui, {
	Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WIDTH, HEIGHT),
	BackgroundColor3 = PANEL, BorderSizePixel = 0, Visible = false, Active = true,
})
round(panel)
local scale = make("UIScale", panel, {})
local title = make("TextLabel", panel, {
	Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(200, 32), BackgroundTransparency = 1, Font = Enum.Font.Fondamento,
	Text = "Smithy", TextSize = 24, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left,
})
local coal = make("TextLabel", panel, {
	Position = UDim2.fromOffset(110, 12), Size = UDim2.new(1, -200, 0, 28), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium,
	Text = "", TextSize = 13, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left,
})
local function placeCoal() -- the title is longer in Greek
	coal.Position = UDim2.fromOffset(28 + title.TextBounds.X / scale.Scale, 12)
end
title:GetPropertyChangedSignal("TextBounds"):Connect(placeCoal)
local close = make("TextButton", panel, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(60, 34), BackgroundColor3 = CARD, BorderSizePixel = 0,
	Font = Enum.Font.GothamMedium, Text = "X", TextSize = 14, TextColor3 = TEXT,
})
round(close)

local rows = {}
for index, melt in S.Melts do
	local card = make("Frame", panel, { Name = melt.Ore, Position = UDim2.fromOffset(12, 48 + (index - 1) * 64), Size = UDim2.new(1, -24, 0, 58), BackgroundColor3 = CARD, BorderSizePixel = 0 })
	round(card)
	local icon = make("Frame", card, { Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = PANEL, BorderSizePixel = 0 })
	make("UICorner", icon, { CornerRadius = UDim.new(0, 6) })
	local title = make("TextLabel", card, {
		Position = UDim2.fromOffset(64, 8), Size = UDim2.new(1, -220, 0, 22), BackgroundTransparency = 1, Font = Enum.Font.Fondamento,
		Text = Config.Items[melt.Bar].Name, TextSize = 18, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left,
	})
	local cost = make("TextLabel", card, {
		Position = UDim2.fromOffset(64, 31), Size = UDim2.new(1, -220, 0, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium,
		RichText = true, Text = "", TextSize = 13, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left,
	})
	local buttons = {}
	for i, count in { 1, 5 } do
		local button = make("TextButton", card, {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, i == 1 and -80 or -8, 0.5, 0), Size = UDim2.fromOffset(66, 38), BorderSizePixel = 0,
			Font = Enum.Font.GothamMedium, Text = i == 1 and "Melt 1" or "Melt 5", TextSize = 13,
		})
		local stroke = round(button)
		button.Activated:Connect(function()
			action:FireServer("Melt", { Ore = melt.Ore, Count = count })
		end)
		buttons[i] = { Button = button, Stroke = stroke }
	end
	rows[index] = { Melt = melt, Icon = icon, Title = title, Cost = cost, Buttons = buttons }
end

local foot = make("TextLabel", panel, {
	Position = UDim2.new(0, 14, 1, -46), Size = UDim2.new(1, -28, 0, 40), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium,
	Text = "", TextSize = 13, TextColor3 = DIM, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
})

local function fit()
	local size = gui.AbsoluteSize
	local best = size.Y < 500 and 0.98 or math.clamp(size.Y / 680, 0.9, 1.4)
	scale.Scale = math.max(math.min(best, (size.X - 24) / WIDTH, (size.Y - 12) / HEIGHT), 0.5)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

local function stock(id)
	return run:GetAttribute("Stock_" .. id) or 0
end

local function amount(id, need)
	local have = stock(id)
	local color = have >= need and GOOD or SHORT
	return `<font color="#{color:ToHex()}">{Config.Items[id].Name} {have}/{need}</font>`
end

local forge = workspace:WaitForChild("World"):WaitForChild("Forge")
local door -- the prompt's part

local function refresh()
	if not panel.Visible then
		return
	end
	placeCoal()
	coal.Text = "Coal " .. stock("Coal")
	coal.TextColor3 = stock("Coal") >= S.Coal and DIM or SHORT
	local busy = (run:GetAttribute("SmeltOre") or "") ~= ""
	local inside = busy and 1 + (run:GetAttribute("SmeltWaiting") or 0) or 0
	for _, row in rows do
		local ore = row.Melt.Ore
		row.Cost.Text = amount(ore, S.Ore) .. "   " .. amount("Coal", S.Coal)
		row.Title.Text = Config.Items[row.Melt.Bar].Name .. "  <font face=\"SourceSans\" size=\"13\" color=\"#" .. DIM:ToHex() .. "\">you have " .. stock(row.Melt.Bar) + (player:GetAttribute("Inv_" .. row.Melt.Bar) or 0) .. "</font>"
		row.Title.RichText = true
		local able = stock(ore) >= S.Ore and stock("Coal") >= S.Coal and inside < S.Most
		for _, entry in row.Buttons do
			entry.Button.BackgroundColor3 = able and EMBER or PANEL
			entry.Button.TextColor3 = able and PANEL or DIM
			entry.Stroke.Color = able and EMBER or BORDER
			entry.Button.Active, entry.Button.AutoButtonColor = able, able
		end
	end
	foot.Text = busy and `{inside} of {S.Most} in the furnace. Take the hot bars from the anvil. The rest go to the stockpile`
		or "Ore comes from the rocks: iron near, copper farther, gold far away in the dark."
end

local pictured = false
local function show(on)
	panel.Visible = on
	if on and not pictured then
		pictured = true
		for _, row in rows do
			ItemLook.picture(row.Icon, row.Melt.Bar)
		end
	end
	refresh()
end

local function near()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local phase = run:GetAttribute("Phase")
	return root and door and player:GetAttribute("Status") == "Alive" and (phase == "Day" or phase == "Night") and (root.Position - door.Position).Magnitude < FAR
end

close.Activated:Connect(function()
	show(false)
end)
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who == player and prompt.Name == "SmithPrompt" then
		door = prompt.Parent
		show(not panel.Visible and near())
	end
end)
run.AttributeChanged:Connect(function(name)
	if name:sub(1, 6) == "Stock_" or name:sub(1, 5) == "Smelt" then
		refresh()
	end
end)

player.AttributeChanged:Connect(function(name)
	if name:sub(1, 4) == "Inv_" then
		refresh()
	end
end)

-- The sign over the furnace ------------------------------------------------------------

local mouth = forge:WaitForChild("Mouth")
local sign = make("BillboardGui", player.PlayerGui, {
	Name = "SmithySign", Adornee = mouth, Size = UDim2.fromOffset(150, 44), StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0), MaxDistance = 60,
	ResetOnSpawn = false, Enabled = false, LightInfluence = 0,
})
local label = make("TextLabel", sign, {
	Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = TEXT, TextStrokeTransparency = 0.4, Text = "",
})
local back = make("Frame", sign, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 25), Size = UDim2.fromOffset(110, 8), BackgroundColor3 = PANEL, BackgroundTransparency = 0.2, BorderSizePixel = 0 })
make("UICorner", back, { CornerRadius = UDim.new(1, 0) })
local bar = make("Frame", back, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = EMBER, BorderSizePixel = 0 })
make("UICorner", bar, { CornerRadius = UDim.new(1, 0) })

local barName = {}
for _, melt in S.Melts do
	barName[melt.Ore] = Config.Items[melt.Bar].Name
end

-- The bellows --------------------------------------------------------------------------

local bellows = forge:WaitForChild("Bellows")
local bag, grip = forge:WaitForChild("BellowsBag"), forge:WaitForChild("BellowsGrip")
local home, bagSize, bagHome = bellows.CFrame, bag.Size, bag.CFrame
local gripOffset = home:ToObjectSpace(grip.CFrame)
local pumpedAt = -10
bellows:GetAttributeChangedSignal("Pumps"):Connect(function()
	pumpedAt = os.clock()
end)
local moving = false

RunService.PreRender:Connect(function()
	if panel.Visible and not near() then
		show(false)
	end
	local ore = run:GetAttribute("SmeltOre") or ""
	sign.Enabled = ore ~= ""
	if ore ~= "" then
		local waiting = run:GetAttribute("SmeltWaiting") or 0
		label.Text = barName[ore] .. (waiting > 0 and "  +" .. waiting or "")
		local left = (run:GetAttribute("SmeltEnds") or 0) - workspace:GetServerTimeNow()
		bar.Size = UDim2.fromScale(math.clamp(1 - left / (run:GetAttribute("SmeltFor") or 1), 0, 1), 1)
	end
	local t = os.clock() - pumpedAt
	if t < 0.6 or moving then
		moving = t < 0.6
		local down = moving and math.sin(math.clamp(t / 0.6, 0, 1) * math.pi) or 0
		bellows.CFrame = home * CFrame.new(0, -0.5 * down, 0) * CFrame.Angles(0.24 * down, 0, 0)
		grip.CFrame = bellows.CFrame * gripOffset
		bag.Size = Vector3.new(bagSize.X, bagSize.Y * (1 - 0.6 * down), bagSize.Z)
		bag.CFrame = bagHome * CFrame.new(0, -bagSize.Y * 0.3 * down, 0)
	end
end)
