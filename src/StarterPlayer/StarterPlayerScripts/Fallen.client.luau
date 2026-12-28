-- What happens when someone falls. Everyone sees the body sink to its knees and lie down while
-- golden moths rise from it. The one who fell sees it from outside, and then flies as a spirit
-- that lights the way for friends until one of them brings a bandage or a medkit, or until they
-- pay to rise again (the server side is Rise).

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local ItemLook = require(ReplicatedStorage:WaitForChild("ItemLook"))
local Screen = require(ReplicatedStorage:WaitForChild("Screen"))
local run = ReplicatedStorage:WaitForChild("RunState")
local action = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Action")
local spirits = workspace:WaitForChild("Spirits")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local BLUE = Color3.fromRGB(126, 158, 196)
local SPIRIT = Color3.fromRGB(150, 214, 255)
local GOLD = Color3.fromRGB(255, 214, 120)

-- The body, on every screen ----------------------------------------------------------------

local function dropWeapon(other, root)
	local gun = other:GetAttribute("Equipped") == "Gun" and other:GetAttribute("Gun")
	for i, id in { gun or Config.meleeId(other), "Lantern" } do
		local prop
		if id == "Lantern" then
			prop = ReplicatedStorage.Models.Lantern:Clone()
		else
			prop = ItemLook.make(id)
		end
		for _, piece in prop:GetChildren() do
			if piece:IsA("BasePart") then
				piece.Anchored = false
				piece.Massless = true
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = prop
				weld.Part1 = piece
				weld.Parent = piece
			end
		end
		prop:PivotTo(root.CFrame * CFrame.new(i == 1 and 1.6 or -1.6, 0.5, -0.8))
		prop.Anchored = false
		prop.CanCollide = true
		prop.Parent = workspace
		prop.AssemblyLinearVelocity = root.CFrame:VectorToWorldSpace(Vector3.new(i == 1 and 7 or -6, 9, -5))
		prop.AssemblyAngularVelocity = Vector3.new(5, 3, i == 1 and -6 or 6)
		task.delay(14, function()
			local fade = TweenService:Create(prop, TweenInfo.new(1), { Transparency = 1 })
			fade:Play()
			fade.Completed:Wait()
			prop:Destroy()
		end)
	end
end

local function moths(part, rate, burst)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Moths"
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 240, 190), GOLD)
	emitter.LightEmission = 0.9
	emitter.LightInfluence = 0
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.2, 0.32),
		NumberSequenceKeypoint.new(0.8, 0.22),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Lifetime = NumberRange.new(2.2, 3.8)
	emitter.Speed = NumberRange.new(0.8, 2.4)
	emitter.SpreadAngle = Vector2.new(70, 70)
	emitter.Acceleration = Vector3.new(0, 1.1, 0)
	emitter.RotSpeed = NumberRange.new(-120, 120)
	emitter.Rate = rate
	emitter.Parent = part
	if burst then
		emitter:Emit(burst)
	end
	return emitter
end

local bodies = {} -- player -> what to take away when they stand up

local function mark(other)
	local character = other.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local torso = character and character:FindFirstChild("UpperTorso")
	if not root or not torso or bodies[other] then
		return
	end
	local things = {}
	bodies[other] = things
	local glow = Instance.new("PointLight") -- the scene can be seen at night too
	glow.Color = Color3.fromRGB(255, 226, 170)
	glow.Range = 26
	glow.Brightness = 0
	glow.Parent = root
	table.insert(things, glow)
	TweenService:Create(glow, TweenInfo.new(1), { Brightness = run:GetAttribute("Phase") == "Night" and 2 or 0.5 }):Play()
	local age = workspace:GetServerTimeNow() - (other:GetAttribute("DownedAt") or 0)
	if age < 2 then
		dropWeapon(other, root)
	end
	task.wait(math.max(1.5 - age, 0))
	if bodies[other] ~= things or not torso.Parent then
		return
	end
	table.insert(things, moths(torso, 7, 26))
	-- Slate blue, like moonlight on stone
	local pale = Instance.new("Highlight")
	pale.FillColor = BLUE
	pale.FillTransparency = 1
	pale.OutlineColor = GOLD
	pale.OutlineTransparency = 1
	pale.DepthMode = other == player and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop -- friends see where to go
	pale.Parent = character
	table.insert(things, pale)
	TweenService:Create(pale, TweenInfo.new(1.8), { FillTransparency = 0.45, OutlineTransparency = other == player and 1 or 0.25 }):Play()
end

local function unmark(other)
	local things = bodies[other]
	bodies[other] = nil
	for _, thing in things or {} do
		thing:Destroy()
	end
end

-- Spirits, on every screen -------------------------------------------------------------------

local function showSpirit(spirit)
	if not spirit:IsA("BasePart") then
		return
	end
	local owner = Players:GetPlayerByUserId(tonumber(spirit.Name) or 0)
	local wait = Config.SceneSeconds - 1.6 - (workspace:GetServerTimeNow() - (owner and owner:GetAttribute("DownedAt") or 0))
	task.wait(math.max(wait, 0))
	if not spirit.Parent then
		return
	end
	local light = Instance.new("PointLight")
	light.Color = SPIRIT
	light.Range = 0
	light.Brightness = 1.8
	light.Parent = spirit
	local tail = moths(spirit, 14, 20)
	tail.Color = ColorSequence.new(Color3.new(1, 1, 1), SPIRIT)
	tail.Acceleration = Vector3.new(0, -0.6, 0)
	local above, below = Instance.new("Attachment"), Instance.new("Attachment")
	above.Position, below.Position = Vector3.new(0, 0.4, 0), Vector3.new(0, -0.4, 0)
	above.Parent, below.Parent = spirit, spirit
	local trail = Instance.new("Trail")
	trail.Attachment0 = above
	trail.Attachment1 = below
	trail.Color = ColorSequence.new(SPIRIT)
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Lifetime = 0.9
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Parent = spirit
	TweenService:Create(spirit, TweenInfo.new(1.2), { Transparency = 0.1 }):Play()
	TweenService:Create(light, TweenInfo.new(1.2), { Range = 26 }):Play()
end
spirits.ChildAdded:Connect(showSpirit)
for _, spirit in spirits:GetChildren() do
	task.spawn(showSpirit, spirit)
end

-- The scene for the one who fell ----------------------------------------------------------------

local screen = Instance.new("ScreenGui")
screen.Name = "FallenScreen"
screen.IgnoreGuiInset = true
screen.ScreenInsets = Enum.ScreenInsets.None -- to the very edge of a phone
screen.ResetOnSpawn = false
screen.DisplayOrder = 30
screen.Enabled = false
screen.Parent = playerGui

local bars = {}
for i = 0, 1 do
	local bar = Instance.new("Frame")
	bar.BackgroundColor3 = Color3.fromRGB(8, 7, 10)
	bar.BorderSizePixel = 0
	bar.AnchorPoint = Vector2.new(0, i)
	bar.Position = UDim2.fromScale(0, i)
	bar.Size = UDim2.fromScale(1, 0)
	bar.Parent = screen
	table.insert(bars, bar)
end

local function line(y, size, font, color)
	local text = Instance.new("TextLabel")
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, y)
	text.Size = UDim2.new(0.9, 0, 0, size * 2.6)
	text.BackgroundTransparency = 1
	text.Font = font
	text.TextSize = size
	text.TextWrapped = true
	text.TextColor3 = color
	text.TextStrokeColor3 = Color3.fromRGB(8, 7, 10)
	text.TextTransparency = 1
	text.TextStrokeTransparency = 1
	text.Parent = screen
	return text
end
local title = line(0.3, 54, Enum.Font.Fondamento, Color3.fromRGB(236, 226, 204))
local words = line(0.41, 19, Enum.Font.GothamMedium, Color3.fromRGB(196, 206, 222))
local help = line(0.89, 15, Enum.Font.GothamMedium, Color3.fromRGB(196, 206, 222))

local function fade(text, seconds, shown)
	TweenService:Create(text, TweenInfo.new(seconds, Enum.EasingStyle.Sine), {
		TextTransparency = shown and 0 or 1,
		TextStrokeTransparency = shown and 0.5 or 1,
	}):Play()
end

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "FallenGrade"
grade.Enabled = false
grade.Parent = Lighting

local scene = 0 -- counts up, so that an old scene knows it is over
local controls = nil

-- Nothing on the screen but the scene
local HUD_NAMES = { "GrimwatchHud", "LostChildrenGui", "MapGui", "PickupNotes", "BigWords" }
local hidden = {}
local function showLabels(shown) -- the names over things on the ground
	local ground = workspace:FindFirstChild("GroundItems")
	for _, gui in ground and ground:GetDescendants() or {} do
		if gui:IsA("BillboardGui") then
			gui.Enabled = shown
		end
	end
end
local function showHud(shown)
	showLabels(shown)
	if shown then
		for gui in hidden do
			gui.Enabled = true
		end
		table.clear(hidden)
		return
	end
	for _, name in HUD_NAMES do
		local gui = playerGui:FindFirstChild(name)
		if gui and gui.Enabled then
			gui.Enabled = false
			hidden[gui] = true
		end
	end
end

task.spawn(function()
	local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 20)
	controls = module and require(module):GetControls()
end)

local function friendsLeft()
	for _, other in Players:GetPlayers() do
		if other ~= player and other:GetAttribute("Status") == "Alive" then
			return true
		end
	end
	return false
end

-- Rising again for Robux ---------------------------------------------------------------------------

local offer = Instance.new("ScreenGui")
offer.Name = "RiseOffer"
offer.ResetOnSpawn = false
offer.DisplayOrder = 31
offer.Enabled = false
offer.Parent = playerGui
local offerRoot = Instance.new("Frame")
offerRoot.BackgroundTransparency = 1
offerRoot.Size = UDim2.fromScale(1, 1)
offerRoot.Parent = offer
Screen.fit(offer, offerRoot)

local clock = Instance.new("TextLabel")
clock.AnchorPoint = Vector2.new(0.5, 1)
clock.Position = UDim2.new(0.5, 0, 1, -72)
clock.Size = UDim2.fromOffset(330, 20)
clock.BackgroundTransparency = 1
clock.Font = Enum.Font.GothamMedium
clock.TextSize = 14
clock.TextColor3 = Color3.fromRGB(196, 206, 222)
clock.TextStrokeTransparency = 0.5
clock.Parent = offerRoot

local row = Instance.new("Frame")
row.AnchorPoint = Vector2.new(0.5, 1)
row.Position = UDim2.new(0.5, 0, 1, -16)
row.Size = UDim2.fromOffset(330, 50)
row.BackgroundTransparency = 1
row.Parent = offerRoot
local rowLayout = Instance.new("UIListLayout")
rowLayout.FillDirection = Enum.FillDirection.Horizontal
rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
rowLayout.Padding = UDim.new(0, 10)
rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
rowLayout.Parent = row

local function offerButton(name, width, order, back, ink)
	local button = Instance.new("TextButton")
	button.Name = name
	button.LayoutOrder = order
	button.Size = UDim2.new(0, width, 1, 0)
	button.BackgroundColor3 = back
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBold
	button.TextSize = 17
	button.TextColor3 = ink
	button.Parent = row
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = button
	return button
end
local riseButton = offerButton("Rise", 200, 1, Color3.fromRGB(240, 148, 52), Color3.fromRGB(24, 16, 10))
local endButton = offerButton("EndRun", 116, 2, Color3.fromRGB(26, 22, 28), Color3.fromRGB(196, 206, 222))
endButton.TextSize = 14
endButton.Text = "End the run"

local ROBUX = utf8.char(0xE002)
local price = nil -- what Roblox asks from this player. Only Roblox knows it
local testing = RunService:IsStudio() and workspace:GetAttribute("RiseTest") -- a pretend product
local function lookUpPrice()
	if testing then
		price = testing
		return
	end
	while not price and run:GetAttribute("RiseForSale") do
		local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, Config.Rise.ProductId, Enum.InfoType.Product)
		price = ok and info.PriceInRobux or nil
		if not price then
			task.wait(10)
		end
	end
end
run:GetAttributeChangedSignal("RiseForSale"):Connect(lookUpPrice)
task.spawn(lookUpPrice)

local asking = false -- Roblox's window is open, or a payment is on its way
local gaveUp = false

local function canRise()
	return player:GetAttribute("Status") == "Downed"
		and run:GetAttribute("Phase") ~= "Ended"
		and run:GetAttribute("HallState") ~= "Won"
		and (player:GetAttribute("RiseLeft") or 0) > 0
		and ((player:GetAttribute("RiseCredits") or 0) > 0 or (run:GetAttribute("RiseForSale") == true and price ~= nil))
end

local function showOffer()
	local age = workspace:GetServerTimeNow() - (player:GetAttribute("DownedAt") or 0)
	local shown = canRise() and age > 2.6 and not gaveUp
	if shown and not offer.Enabled and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = riseButton
	end
	offer.Enabled = shown
	if not shown then
		return
	end
	local saved = (player:GetAttribute("RiseCredits") or 0) > 0
	riseButton.Text = asking and "One moment..." or saved and "Rise again (paid)" or "Rise again  " .. ROBUX .. " " .. price
	riseButton.BackgroundTransparency = asking and 0.4 or 0
	local endsAt = run:GetAttribute("LostEndsAt") or 0
	endButton.Visible = endsAt > 0 and not asking
	clock.Visible = endsAt > 0
	clock.Text = string.format("The run ends in %d", math.max(math.ceil(endsAt - workspace:GetServerTimeNow()), 0))
end

riseButton.Activated:Connect(function()
	if asking or not canRise() then
		return
	end
	asking = true
	showOffer()
	local saved = (player:GetAttribute("RiseCredits") or 0) > 0
	action:FireServer("Rise")
	if saved or testing then
		task.wait(8) -- the server raises us before that
		asking = false
		return
	end
	if not pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, player, Config.Rise.ProductId) then
		asking = false
		action:FireServer("RiseClosed", false)
	end
end)
MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, bought)
	if userId ~= player.UserId or productId ~= Config.Rise.ProductId then
		return
	end
	action:FireServer("RiseClosed", bought)
	if bought then
		task.wait(12)
	end
	asking = false
end)
endButton.Activated:Connect(function()
	gaveUp = true
	action:FireServer("GiveUp")
	showOffer()
end)

task.spawn(function()
	while true do
		task.wait(0.2)
		if player:GetAttribute("Status") == "Downed" or offer.Enabled then
			showOffer()
		else
			gaveUp = false
			asking = false
		end
	end
end)

-- The scene stays while the run is not over yet
local function stillOpen()
	return not friendsLeft() and canRise() and not gaveUp and (run:GetAttribute("LostEndsAt") or 0) ~= 0
end

-- Chests that nobody opened yet shine through the walls for a spirit
local sights = {}
local function clearSights()
	for _, sight in sights do
		sight:Destroy()
	end
	table.clear(sights)
end
local function openEyes()
	clearSights()
	local houses = workspace:FindFirstChild("Houses")
	for _, model in houses and houses:GetDescendants() or {} do
		if model:IsA("Model") and ((model:GetAttribute("Loot") == "Chest" and not model:GetAttribute("Searched")) or model:GetAttribute("Trap")) then
			local sight = Instance.new("Highlight")
			sight.FillColor = model:GetAttribute("Trap") and Color3.fromRGB(255, 110, 80) or GOLD
			sight.FillTransparency = 0.4
			sight.OutlineTransparency = 1
			sight.Adornee = model
			sight.Parent = screen
			table.insert(sights, sight)
			if #sights >= 24 then
				break
			end
		end
	end
end

local function flySpirit(mine)
	local spirit = spirits:WaitForChild(tostring(player.UserId), 5)
	local drive = spirit and spirit:FindFirstChild("Drive")
	if not drive or scene ~= mine then
		return
	end
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.CameraSubject = spirit
	openEyes()
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	help.Text = (touch and "Fly with the stick, look up to rise." or "Fly with the move keys, look up to rise.")
		.. " You keep friends warm and see traps and chests."
		.. (touch and "" or " Press E to point at something.")
	help.Position = UDim2.fromScale(0.5, canRise() and 0.68 or 0.89) -- above the button
	fade(help, 1, true)
	task.delay(9, function() -- long enough to read. It hides the view
		if scene == mine then
			fade(help, 1.5, false)
		end
	end)
	local home = spirit.Position
	local speed = Vector3.zero
	while scene == mine and spirit.Parent do
		local dt = RunService.PreSimulation:Wait()
		local move = controls and controls:GetMoveVector() or Vector3.zero
		local wish = camera.CFrame:VectorToWorldSpace(move) * 26
		-- Not under the ground, not into the sky, not too far from the body
		local at = spirit.Position
		local floor = home.Y - 6
		local ground = workspace:Raycast(at, Vector3.new(0, -60, 0))
		if ground then
			floor = ground.Position.Y
		end
		if at.Y < floor + 2.2 then
			wish = Vector3.new(wish.X, math.max(wish.Y, 6), wish.Z)
		elseif at.Y > floor + 26 then
			wish = Vector3.new(wish.X, math.min(wish.Y, -4), wish.Z)
		end
		local away = (at - home) * Vector3.new(1, 0, 1)
		if away.Magnitude > Config.Spirit.Leash and wish:Dot(away) > 0 then
			wish = -away.Unit * 10
		end
		speed = speed:Lerp(wish + Vector3.new(0, math.sin(os.clock() * 2) * 0.6, 0), 1 - math.exp(-dt * 5))
		drive.VectorVelocity = speed
	end
end

local function playScene()
	scene += 1
	local mine = scene
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local alone = not friendsLeft()
	showHud(false)
	local wallParams = RaycastParams.new()
	wallParams.FilterType = Enum.RaycastFilterType.Include
	wallParams.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Houses"), workspace:FindFirstChild("World"), workspace:FindFirstChild("Catacombs") }
	screen.Enabled = true
	grade.Enabled = true
	grade.Brightness, grade.Saturation, grade.Contrast = 0.25, 0, 0
	grade.TintColor = Color3.new(1, 1, 1)
	TweenService:Create(grade, TweenInfo.new(0.35), { Brightness = 0 }):Play()
	TweenService:Create(grade, TweenInfo.new(2.6), { Saturation = -0.75, Contrast = 0.12, TintColor = Color3.fromRGB(214, 226, 255) }):Play()
	for _, bar in bars do
		TweenService:Create(bar, TweenInfo.new(1, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, 0.12) }):Play()
	end
	title.Text = alone and "The watch has fallen" or "You have fallen"
	words.Text = alone and "Nobody is left to light the way." or "Hold on. A friend can bring you back with a bandage or a medkit."

	-- The camera sinks with the body, then rises and turns around it
	camera.CameraType = Enum.CameraType.Scriptable
	local start = camera.CFrame
	local wide = camera.FieldOfView
	local side = root.CFrame * CFrame.new(5.5, 0.6, -7.5)
	local turnFrom = math.atan2(side.X - root.Position.X, side.Z - root.Position.Z)
	local began = os.clock()
	local said = false
	while scene == mine do
		RunService.PreRender:Wait()
		local t = os.clock() - began
		if t < 1.5 then
			showLabels(false) -- the bag has only just spilled
		end
		if (t > Config.SceneSeconds and not stillOpen()) or not root.Parent then
			break
		end
		if t > 1.7 and not said then
			said = true
			fade(title, 1.1, true)
			task.delay(0.6, fade, words, 1, true)
		end
		local floor = root.Position - Vector3.new(0, 2.4, 0)
		local rise = math.clamp((t - 1.1) / (Config.SceneSeconds - 1.1), 0, 1)
		rise = rise * rise * (3 - 2 * rise)
		local angle = turnFrom + rise * 1.5 + math.max(t - Config.SceneSeconds, 0) * 0.07
		local far = 9 + rise * 6
		local eye = floor + Vector3.new(math.sin(angle) * far, 2.2 + rise * 9, math.cos(angle) * far)
		local wall = workspace:Raycast(floor + Vector3.new(0, 1.5, 0), eye - floor - Vector3.new(0, 1.5, 0), wallParams)
		if wall and wall.Instance.Transparency < 0.5 then
			eye = wall.Position + wall.Normal * 0.6
		end
		local look = CFrame.lookAt(eye, floor + Vector3.new(0, 1.4 - math.min(t, 1) * 0.8, 0))
		local come = math.clamp(t / 0.7, 0, 1)
		camera.CFrame = start:Lerp(look, come * come * (3 - 2 * come))
		camera.FieldOfView = wide + (52 - wide) * math.clamp(t / 1.2, 0, 1) + rise * 14
	end
	camera.FieldOfView = 70
	showHud(true)
	if scene ~= mine then
		return
	end
	fade(title, 1, false)
	fade(words, 1, false)
	if friendsLeft() then
		for _, bar in bars do
			TweenService:Create(bar, TweenInfo.new(1), { Size = UDim2.fromScale(1, 0.05) }):Play()
		end
		TweenService:Create(grade, TweenInfo.new(1.5), { Saturation = -0.4, Contrast = 0.04 }):Play()
		flySpirit(mine)
	else -- the end screen follows
		for _, bar in bars do
			TweenService:Create(bar, TweenInfo.new(0.6), { Size = UDim2.fromScale(1, 0) }):Play()
		end
	end
end

local function wakeUp()
	scene += 1
	showHud(true)
	clearSights()
	for _, text in { title, words, help } do
		fade(text, 0.3, false)
	end
	for _, bar in bars do
		TweenService:Create(bar, TweenInfo.new(0.6), { Size = UDim2.fromScale(1, 0) }):Play()
	end
	local bright = TweenService:Create(grade, TweenInfo.new(0.8), { Saturation = 0, Contrast = 0, Brightness = 0, TintColor = Color3.new(1, 1, 1) })
	bright:Play()
	local mine = scene
	bright.Completed:Once(function()
		if scene == mine then
			grade.Enabled = false
			screen.Enabled = false
		end
	end)
	local camera = workspace.CurrentCamera
	camera.FieldOfView = 70
	camera.CameraType = Enum.CameraType.Custom
	camera.CameraSubject = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
end

-- Watching everyone -------------------------------------------------------------------------------

local function check(other)
	if other:GetAttribute("Status") == "Downed" then
		task.spawn(mark, other)
		if other == player then
			task.spawn(playScene)
		end
	else
		unmark(other)
		if other == player and other:GetAttribute("Status") == "Alive" and scene > 0 then
			wakeUp()
		end
	end
end

local function watch(other)
	other:GetAttributeChangedSignal("Status"):Connect(function()
		check(other)
	end)
	other.CharacterAdded:Connect(function(character)
		unmark(other)
		character:WaitForChild("UpperTorso", 5)
		if other:GetAttribute("Status") == "Downed" then
			task.spawn(mark, other)
		end
	end)
	check(other)
end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(unmark)
for _, other in Players:GetPlayers() do
	watch(other)
end

-- The end of the run: the scene goes, the end card takes over
run:GetAttributeChangedSignal("Phase"):Connect(function()
	if run:GetAttribute("Phase") == "Ended" then
		clearSights()
		for _, text in { title, words, help } do
			fade(text, 0.5, false)
		end
	end
end)
