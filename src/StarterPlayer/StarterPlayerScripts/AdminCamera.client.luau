-- The cameras of admins: watching a player, and a free camera with a clean screen for films.
-- The server decides who may (Admin.luau) and sets the attributes "Spectating" and "Filming".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TextChatService = game:GetService("TextChatService")

local localPlayer = Players.LocalPlayer
if not localPlayer then
	return
end

local adminRemote = ReplicatedStorage:WaitForChild("AdminRemote")
local Screen = require(ReplicatedStorage:WaitForChild("Screen"))

local RENDER_STEP_NAME = "AdminCamera"
local RENDER_PRIORITY = Enum.RenderPriority.Camera.Value + 2

local PANEL_COLOR = Color3.fromRGB(16, 14, 18)
local PANEL_TRANSPARENCY = 0.2
local BUTTON_COLOR = Color3.fromRGB(26, 22, 28)
local STROKE_COLOR = Color3.fromRGB(92, 74, 50)
local TEXT_COLOR = Color3.fromRGB(232, 220, 196)
local UI_FONT = Font.fromEnum(Enum.Font.Montserrat)

local PC_HELP_TEXT = "WASD move   E Q up, down   right mouse turn   wheel speed   Z C zoom   H help   X stop"
local TOUCH_HELP_TEXT = "Left thumb moves, right thumb turns. Tap twice for this"

local POS_DAMP_RATE = 5
local ROT_DAMP_RATE = 9
local MAX_DT = 0.1
local MAX_PITCH = math.rad(85)
local MAX_DISTANCE = 150

local START_SPEED = 16
local MIN_SPEED = 3
local MAX_SPEED = 80
local SPEED_STEP = 1.2
local SHIFT_MULTIPLIER = 2.5

local MIN_FOV = 20
local MAX_FOV = 90
local FOV_RATE = 25

local MOUSE_SENSITIVITY = 0.003
local GAMEPAD_DEADZONE = 0.12
local GAMEPAD_TURN_SPEED = 2.4
local TOUCH_FULL_PIXELS = 60
local TOUCH_RAD_PER_PIXEL = math.rad(0.35)
local DOUBLE_TAP_WINDOW = 0.35
local TAP_MAX_DURATION = 0.2
local TAP_MAX_MOVE = 12

local HELP_START_TIME = 5
local HELP_SHOW_TIME = 4
local HELP_FADE_TIME = 0.5

local CORE_GUI_TYPES = {
	Enum.CoreGuiType.PlayerList,
	Enum.CoreGuiType.Health,
	Enum.CoreGuiType.Backpack,
	Enum.CoreGuiType.Chat,
	Enum.CoreGuiType.EmotesMenu,
	Enum.CoreGuiType.SelfView,
}

local controls = nil
local activeMode: string? = nil
local spectateUserId: number? = nil
local lastStopSent = 0
local renderBound = false
local stopModeFn: (() -> ())? = nil

-- UI references created once when PlayerGui is ready
local gui: ScreenGui? = nil
local rootFrame: Frame? = nil
local spectateBar: Frame? = nil
local spectateLabel: TextLabel? = nil
local helpBar: Frame? = nil
local helpBarStroke: UIStroke? = nil
local helpLabel: TextLabel? = nil
local helpSizeConstraint: UISizeConstraint? = nil
local helpStopButton: TextButton? = nil
local helpStopStroke: UIStroke? = nil
local helpVisible = false
local helpFadeProgress = 1

-- Load player controls asynchronously so startup never blocks
task.spawn(function()
	local playerScripts = localPlayer:FindFirstChild("PlayerScripts") or localPlayer:WaitForChild("PlayerScripts", 15)
	if not playerScripts then
		return
	end
	local playerModule = playerScripts:FindFirstChild("PlayerModule") or playerScripts:WaitForChild("PlayerModule", 15)
	if not playerModule or not playerModule:IsA("ModuleScript") then
		return
	end
	local ok, mod = pcall(require, playerModule)
	if ok and mod and type(mod.GetControls) == "function" then
		controls = mod:GetControls()
		if activeMode ~= nil and controls then
			controls:Disable()
		end
	end
end)

local function requestStop(command: string)
	local now = os.clock()
	if now - lastStopSent < 1 then
		return
	end
	lastStopSent = now
	if adminRemote and adminRemote:IsA("RemoteEvent") then
		adminRemote:FireServer(command)
	end
end

-- While a camera is on, the keys of the game (attack, lantern, map...) do nothing
local keyWall: InputContext? = nil

local function raiseKeyWall()
	local wall = Instance.new("InputContext")
	wall.Name = "AdminCameraKeys"
	wall.Priority = 100000
	wall.Sink = true
	local action = Instance.new("InputAction")
	action.Type = Enum.InputActionType.Bool
	action.Parent = wall
	local seen = {}
	-- The keys of the game hang in ReplicatedStorage or under their scripts
	for _, place in ipairs({ ReplicatedStorage, localPlayer }) do
		for _, binding in ipairs(place:QueryDescendants("InputBinding")) do
			if binding.KeyCode ~= Enum.KeyCode.Unknown and not seen[binding.KeyCode] then
				seen[binding.KeyCode] = true
				local copy = Instance.new("InputBinding")
				copy.KeyCode = binding.KeyCode
				copy.Parent = action
			end
		end
	end
	wall.Parent = ReplicatedStorage
	keyWall = wall
end

local function setControlsActive(enabled: boolean)
	if keyWall then
		keyWall:Destroy()
		keyWall = nil
	end
	if not enabled then
		raiseKeyWall()
	end
	if not controls then
		return
	end
	if enabled then
		if localPlayer:GetAttribute("Status") ~= "Downed" then
			controls:Enable()
		end
	else
		controls:Disable()
	end
end

local function restoreOwnCamera(savedFov: number?)
	local cam = workspace.CurrentCamera
	if not cam or localPlayer:GetAttribute("Status") == "Downed" then
		return -- the scene of the fall has the camera
	end
	cam.CameraType = Enum.CameraType.Custom
	if savedFov then
		cam.FieldOfView = savedFov
	end
	local char = localPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		cam.CameraSubject = hum
	end
end

local function findPlayerByUserId(userId: number): Player?
	local player = Players:GetPlayerByUserId(userId)
	if player then
		return player
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.UserId == userId then
			return p
		end
	end
	return nil
end

local function applyHelpFade(t: number)
	if not helpBar or not helpBarStroke or not helpLabel or not helpStopButton or not helpStopStroke then
		return
	end
	helpBar.BackgroundTransparency = PANEL_TRANSPARENCY + (1 - PANEL_TRANSPARENCY) * t
	helpBarStroke.Transparency = t
	helpLabel.TextTransparency = t
	helpStopButton.BackgroundTransparency = t
	helpStopButton.TextTransparency = t
	helpStopStroke.Transparency = t
end

local function styleBox(parent: Instance, strokeThickness: number): (UICorner, UIStroke)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = parent

	local stroke = Instance.new("UIStroke")
	stroke.Color = STROKE_COLOR
	stroke.Thickness = strokeThickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent

	return corner, stroke
end

local function ensureGui(): boolean
	if gui and gui.Parent then
		return true
	end
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui") or localPlayer:WaitForChild("PlayerGui", 10)
	if not playerGui then
		return false
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "AdminCamera"
	screenGui.ResetOnSpawn = false
	screenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	screenGui.DisplayOrder = 58
	screenGui.Parent = playerGui

	local root = Instance.new("Frame")
	root.Name = "Root"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Parent = screenGui

	if Screen and type(Screen.fit) == "function" then
		Screen.fit(screenGui, root)
	end

	-- Spectate bar above the slots. At the top stand the clock and the rooms of the catacombs
	local sBar = Instance.new("Frame")
	sBar.Name = "SpectateBar"
	sBar.AnchorPoint = Vector2.new(0.5, 1)
	sBar.Position = UDim2.new(0.5, 0, 1, -84)
	sBar.AutomaticSize = Enum.AutomaticSize.X
	sBar.Size = UDim2.fromOffset(0, 44)
	sBar.BackgroundColor3 = PANEL_COLOR
	sBar.BackgroundTransparency = PANEL_TRANSPARENCY
	sBar.BorderSizePixel = 0
	sBar.Visible = false
	sBar.Parent = root
	styleBox(sBar, 1)

	local sPad = Instance.new("UIPadding")
	sPad.PaddingLeft = UDim.new(0, 12)
	sPad.PaddingRight = UDim.new(0, 6)
	sPad.PaddingTop = UDim.new(0, 6)
	sPad.PaddingBottom = UDim.new(0, 6)
	sPad.Parent = sBar

	local sLayout = Instance.new("UIListLayout")
	sLayout.FillDirection = Enum.FillDirection.Horizontal
	sLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	sLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sLayout.Padding = UDim.new(0, 10)
	sLayout.Parent = sBar

	local sLabel = Instance.new("TextLabel")
	sLabel.Name = "WatchingLabel"
	sLabel.LayoutOrder = 1
	sLabel.AutomaticSize = Enum.AutomaticSize.X
	sLabel.Size = UDim2.fromOffset(0, 32)
	sLabel.BackgroundTransparency = 1
	sLabel.FontFace = UI_FONT
	sLabel.TextSize = 14
	sLabel.TextColor3 = TEXT_COLOR
	sLabel.TextXAlignment = Enum.TextXAlignment.Left
	sLabel.TextYAlignment = Enum.TextYAlignment.Center
	sLabel.Text = "Watching"
	sLabel.Parent = sBar

	local sStop = Instance.new("TextButton")
	sStop.Name = "StopButton"
	sStop.LayoutOrder = 2
	sStop.Size = UDim2.fromOffset(56, 32)
	sStop.BackgroundColor3 = BUTTON_COLOR
	sStop.BorderSizePixel = 0
	sStop.FontFace = UI_FONT
	sStop.TextSize = 14
	sStop.TextColor3 = TEXT_COLOR
	sStop.Text = "Stop"
	sStop.AutoButtonColor = true
	sStop.Parent = sBar
	styleBox(sStop, 1)

	sStop.Activated:Connect(function()
		if activeMode == "Spectate" then
			requestStop("spectate off")
		end
	end)

	-- Film help bar at bottom middle
	local hBar = Instance.new("Frame")
	hBar.Name = "HelpBar"
	hBar.AnchorPoint = Vector2.new(0.5, 1)
	hBar.Position = UDim2.new(0.5, 0, 1, -18)
	hBar.AutomaticSize = Enum.AutomaticSize.XY
	hBar.Size = UDim2.fromOffset(0, 0)
	hBar.BackgroundColor3 = PANEL_COLOR
	hBar.BackgroundTransparency = PANEL_TRANSPARENCY
	hBar.BorderSizePixel = 0
	hBar.Visible = false
	hBar.Parent = root
	local _, hStroke = styleBox(hBar, 1)

	local hConstraint = Instance.new("UISizeConstraint")
	hConstraint.MaxSize = Vector2.new(1000, 160)
	hConstraint.Parent = hBar

	local hPad = Instance.new("UIPadding")
	hPad.PaddingLeft = UDim.new(0, 12)
	hPad.PaddingRight = UDim.new(0, 8)
	hPad.PaddingTop = UDim.new(0, 6)
	hPad.PaddingBottom = UDim.new(0, 6)
	hPad.Parent = hBar

	local hLayout = Instance.new("UIListLayout")
	hLayout.FillDirection = Enum.FillDirection.Horizontal
	hLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	hLayout.SortOrder = Enum.SortOrder.LayoutOrder
	hLayout.Padding = UDim.new(0, 10)
	hLayout.Parent = hBar

	local hLabel = Instance.new("TextLabel")
	hLabel.Name = "HelpLabel"
	hLabel.LayoutOrder = 1
	hLabel.AutomaticSize = Enum.AutomaticSize.XY
	hLabel.Size = UDim2.fromOffset(0, 0)
	hLabel.BackgroundTransparency = 1
	hLabel.FontFace = UI_FONT
	hLabel.TextSize = 14
	hLabel.TextColor3 = TEXT_COLOR
	hLabel.TextWrapped = true
	hLabel.TextXAlignment = Enum.TextXAlignment.Left
	hLabel.TextYAlignment = Enum.TextYAlignment.Center
	hLabel.Text = PC_HELP_TEXT
	hLabel.Parent = hBar

	local hFlex = Instance.new("UIFlexItem")
	hFlex.FlexMode = Enum.UIFlexMode.Shrink
	hFlex.Parent = hLabel

	local hStop = Instance.new("TextButton")
	hStop.Name = "StopButton"
	hStop.LayoutOrder = 2
	hStop.Size = UDim2.fromOffset(64, 40)
	hStop.BackgroundColor3 = BUTTON_COLOR
	hStop.BorderSizePixel = 0
	hStop.FontFace = UI_FONT
	hStop.TextSize = 14
	hStop.TextColor3 = TEXT_COLOR
	hStop.Text = "Stop"
	hStop.AutoButtonColor = true
	hStop.Parent = hBar
	local _, hBtnStroke = styleBox(hStop, 1)

	hStop.Activated:Connect(function()
		if activeMode == "Film" and helpVisible and hBar.Visible and helpFadeProgress < 1 then
			requestStop("film")
		end
	end)

	gui = screenGui
	rootFrame = root
	spectateBar = sBar
	spectateLabel = sLabel
	helpBar = hBar
	helpBarStroke = hStroke
	helpLabel = hLabel
	helpSizeConstraint = hConstraint
	helpStopButton = hStop
	helpStopStroke = hBtnStroke

	return true
end

local function unbindRenderStep()
	if renderBound then
		renderBound = false
		pcall(function()
			RunService:UnbindFromRenderStep(RENDER_STEP_NAME)
		end)
	end
end

local function stopCurrentMode()
	if stopModeFn then
		local fn = stopModeFn
		stopModeFn = nil
		fn()
	end
	activeMode = nil
	spectateUserId = nil
end

local function startSpectate(targetUserId: number)
	activeMode = "Spectate"
	spectateUserId = targetUserId
	setControlsActive(false)

	if ensureGui() and spectateBar and spectateLabel then
		local initialPlayer = findPlayerByUserId(targetUserId)
		spectateLabel.Text = "Watching " .. (initialPlayer and initialPlayer.DisplayName or "...")
		spectateBar.Visible = true
	end

	unbindRenderStep()
	renderBound = true
	RunService:BindToRenderStep(RENDER_STEP_NAME, RENDER_PRIORITY, function()
		if activeMode ~= "Spectate" then
			return
		end
		local target = findPlayerByUserId(targetUserId)
		if not target then
			requestStop("spectate off")
			return
		end
		if spectateLabel then
			local expectedText = "Watching " .. target.DisplayName
			if spectateLabel.Text ~= expectedText then
				spectateLabel.Text = expectedText
			end
		end
		local char = target.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local cam = workspace.CurrentCamera
		if cam and hum and (cam.CameraSubject ~= hum or cam.CameraType ~= Enum.CameraType.Custom) then
			cam.CameraType = Enum.CameraType.Custom
			cam.CameraSubject = hum
		end
	end)

	stopModeFn = function()
		unbindRenderStep()
		if spectateBar then
			spectateBar.Visible = false
		end
		setControlsActive(true)
		restoreOwnCamera(nil)
	end
end

local function getFilmStore(): Folder
	local existing = ReplicatedStorage:FindFirstChild("FilmStore")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "FilmStore"
	folder.Parent = ReplicatedStorage
	return folder
end

local function startFilm()
	activeMode = "Film"
	setControlsActive(false)

	local filmActive = true
	local connections: { RBXScriptConnection } = {}

	-- Camera state initialized from current camera
	local cam = workspace.CurrentCamera
	local startCFrame = cam and cam.CFrame or CFrame.new(0, 10, 0)
	local startFov = cam and cam.FieldOfView or 70
	local savedFov = startFov

	local rx, ry, _ = startCFrame:ToEulerAnglesYXZ()
	local targetYaw = ry
	local targetPitch = math.clamp(rx, -MAX_PITCH, MAX_PITCH)
	local currentYaw = targetYaw
	local currentPitch = targetPitch
	local targetPos = startCFrame.Position
	local currentPos = targetPos
	local targetFov = math.clamp(startFov, MIN_FOV, MAX_FOV)
	local currentFov = targetFov
	local moveSpeed = START_SPEED

	if cam then
		cam.CameraType = Enum.CameraType.Scriptable
	end

	-- Save and hide PlayerGui ScreenGuis and BillboardGuis
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	local filmStore = getFilmStore()
	local movedGuis: { Instance } = {}
	local movedSet: { [Instance]: boolean } = {}

	local function moveGuiToStore(child: Instance)
		if child == gui or movedSet[child] then
			return
		end
		if child:IsA("ScreenGui") or child:IsA("BillboardGui") then
			movedSet[child] = true
			pcall(function()
				child.Parent = filmStore
			end)
			table.insert(movedGuis, child)
		end
	end

	if playerGui then
		for _, child in ipairs(playerGui:GetChildren()) do
			moveGuiToStore(child)
		end
		table.insert(connections, playerGui.ChildAdded:Connect(function(child)
			task.defer(function()
				if not filmActive or not playerGui then
					return
				end
				if child.Parent == playerGui then
					moveGuiToStore(child)
				end
			end)
		end))
	end

	-- Save and hide workspace BillboardGuis
	local savedBillboards: { { gui: BillboardGui, prev: Player? } } = {}
	local seenBillboards: { [BillboardGui]: boolean } = {}

	local function hideBillboard(inst: Instance)
		if not inst:IsA("BillboardGui") or seenBillboards[inst] then
			return
		end
		seenBillboards[inst] = true
		local prev = inst.PlayerToHideFrom
		table.insert(savedBillboards, { gui = inst, prev = prev })
		pcall(function()
			inst.PlayerToHideFrom = localPlayer
		end)
	end

	for _, desc in ipairs(workspace:GetDescendants()) do
		hideBillboard(desc)
	end
	table.insert(connections, workspace.DescendantAdded:Connect(function(desc)
		if filmActive then
			hideBillboard(desc)
		end
	end))

	-- Save and hide player overhead names and health bars
	local savedHumanoids: { [Humanoid]: { nameDist: number, healthDist: number } } = {}

	local function hideAllPlayerNames()
		for _, player in ipairs(Players:GetPlayers()) do
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and not savedHumanoids[hum] then
				savedHumanoids[hum] = {
					nameDist = hum.NameDisplayDistance,
					healthDist = hum.HealthDisplayDistance,
				}
				pcall(function()
					hum.NameDisplayDistance = 0
					hum.HealthDisplayDistance = 0
				end)
			end
		end
	end
	hideAllPlayerNames()

	-- Save and disable ProximityPromptService
	local savedPromptEnabled = ProximityPromptService.Enabled
	ProximityPromptService.Enabled = false

	-- Save and disable CoreGui elements and Topbar
	local savedCoreGui: { [Enum.CoreGuiType]: boolean } = {}
	for _, coreType in ipairs(CORE_GUI_TYPES) do
		local ok, wasEnabled = pcall(function()
			return StarterGui:GetCoreGuiEnabled(coreType)
		end)
		if ok then
			savedCoreGui[coreType] = wasEnabled
			pcall(function()
				StarterGui:SetCoreGuiEnabled(coreType, false)
			end)
		end
	end
	pcall(function()
		StarterGui:SetCore("TopbarEnabled", false)
	end)

	-- Save and disable BubbleChat
	local bubbleConfig = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	local savedBubbleEnabled: boolean? = nil
	if bubbleConfig then
		savedBubbleEnabled = bubbleConfig.Enabled
		pcall(function()
			bubbleConfig.Enabled = false
		end)
	end

	-- Help bar visibility timer
	local helpHoldTimer = 0
	local function showHelp(duration: number)
		if not ensureGui() or not helpBar or not helpLabel then
			return
		end
		local isTouch = Screen and type(Screen.touch) == "function" and Screen.touch() == true
		helpLabel.Text = isTouch and TOUCH_HELP_TEXT or PC_HELP_TEXT
		if helpSizeConstraint then
			helpSizeConstraint.MaxSize = Vector2.new(isTouch and 640 or 1000, 160)
		end
		helpHoldTimer = duration
		helpFadeProgress = 0
		helpVisible = true
		applyHelpFade(0)
		helpBar.Visible = true
	end
	showHelp(HELP_START_TIME)

	-- Input state
	local rmbHeld = false
	local gamepadLeft = Vector2.zero
	local gamepadRight = Vector2.zero
	local gamepadR2 = 0
	local gamepadL2 = 0

	local moveTouch: { input: InputObject, origin: Vector2, vector: Vector2 }? = nil
	local turnTouch: { input: InputObject, lastPos: Vector2 }? = nil
	local activeTaps: { [InputObject]: { startTime: number, startPos: Vector2, maxDist: number } } = {}
	local lastTapTime: number? = nil

	local function releaseMouseLook()
		if rmbHeld then
			rmbHeld = false
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
	end

	table.insert(connections, UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not filmActive then
			return
		end

		if input.UserInputType == Enum.UserInputType.Keyboard then
			if UserInputService:GetFocusedTextBox() then
				return
			end
			if input.KeyCode == Enum.KeyCode.X then
				requestStop("film")
			elseif input.KeyCode == Enum.KeyCode.H then
				showHelp(HELP_SHOW_TIME)
			end
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			if not gameProcessed and not UserInputService:GetFocusedTextBox() then
				rmbHeld = true
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			end
		elseif input.KeyCode == Enum.KeyCode.ButtonB then
			if not UserInputService:GetFocusedTextBox() then
				requestStop("film")
			end
		elseif input.UserInputType == Enum.UserInputType.Touch then
			if gameProcessed then
				return
			end
			local pos = Vector2.new(input.Position.X, input.Position.Y)
			activeTaps[input] = {
				startTime = os.clock(),
				startPos = pos,
				maxDist = 0,
			}
			local viewportWidth = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.X) or 666
			if pos.X <= viewportWidth * 0.45 and not moveTouch then
				moveTouch = {
					input = input,
					origin = pos,
					vector = Vector2.zero,
				}
			elseif pos.X > viewportWidth * 0.45 and not turnTouch then
				turnTouch = {
					input = input,
					lastPos = pos,
				}
			end
		end
	end))

	table.insert(connections, UserInputService.InputChanged:Connect(function(input, _gameProcessed)
		if not filmActive then
			return
		end

		if input.UserInputType == Enum.UserInputType.MouseMovement then
			if rmbHeld and not UserInputService:GetFocusedTextBox() then
				targetYaw -= input.Delta.X * MOUSE_SENSITIVITY
				targetPitch = math.clamp(targetPitch - input.Delta.Y * MOUSE_SENSITIVITY, -MAX_PITCH, MAX_PITCH)
			end
		elseif input.UserInputType == Enum.UserInputType.MouseWheel then
			if not UserInputService:GetFocusedTextBox() then
				if input.Position.Z > 0 then
					moveSpeed = math.clamp(moveSpeed * SPEED_STEP, MIN_SPEED, MAX_SPEED)
				elseif input.Position.Z < 0 then
					moveSpeed = math.clamp(moveSpeed / SPEED_STEP, MIN_SPEED, MAX_SPEED)
				end
			end
		elseif input.UserInputType == Enum.UserInputType.Touch then
			local pos = Vector2.new(input.Position.X, input.Position.Y)
			local tap = activeTaps[input]
			if tap then
				local dist = (pos - tap.startPos).Magnitude
				if dist > tap.maxDist then
					tap.maxDist = dist
				end
			end
			if moveTouch and moveTouch.input == input then
				local offset = pos - moveTouch.origin
				local vec = Vector2.new(offset.X / TOUCH_FULL_PIXELS, -offset.Y / TOUCH_FULL_PIXELS)
				if vec.Magnitude > 1 then
					vec = vec.Unit
				end
				moveTouch.vector = vec
			elseif turnTouch and turnTouch.input == input then
				local delta = pos - turnTouch.lastPos
				turnTouch.lastPos = pos
				targetYaw -= delta.X * TOUCH_RAD_PER_PIXEL
				targetPitch = math.clamp(targetPitch - delta.Y * TOUCH_RAD_PER_PIXEL, -MAX_PITCH, MAX_PITCH)
			end
		elseif string.sub(input.UserInputType.Name, 1, 7) == "Gamepad" then
			if input.KeyCode == Enum.KeyCode.Thumbstick1 then
				local v = Vector2.new(input.Position.X, input.Position.Y)
				gamepadLeft = v.Magnitude >= GAMEPAD_DEADZONE and v or Vector2.zero
			elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
				local v = Vector2.new(input.Position.X, input.Position.Y)
				gamepadRight = v.Magnitude >= GAMEPAD_DEADZONE and v or Vector2.zero
			elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
				gamepadR2 = math.clamp(input.Position.Z, 0, 1)
			elseif input.KeyCode == Enum.KeyCode.ButtonL2 then
				gamepadL2 = math.clamp(input.Position.Z, 0, 1)
			end
		end
	end))

	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			releaseMouseLook()
		elseif input.UserInputType == Enum.UserInputType.Touch then
			if moveTouch and moveTouch.input == input then
				moveTouch = nil
			end
			if turnTouch and turnTouch.input == input then
				turnTouch = nil
			end
			local tap = activeTaps[input]
			activeTaps[input] = nil
			if filmActive and tap then
				local now = os.clock()
				if (now - tap.startTime) < TAP_MAX_DURATION and tap.maxDist < TAP_MAX_MOVE then
					if lastTapTime and (now - lastTapTime) <= DOUBLE_TAP_WINDOW then
						lastTapTime = nil
						showHelp(HELP_SHOW_TIME)
					else
						lastTapTime = now
					end
				end
			end
		elseif string.sub(input.UserInputType.Name, 1, 7) == "Gamepad" then
			if input.KeyCode == Enum.KeyCode.ButtonR2 then
				gamepadR2 = 0
			elseif input.KeyCode == Enum.KeyCode.ButtonL2 then
				gamepadL2 = 0
			end
		end
	end))

	table.insert(connections, UserInputService.WindowFocusReleased:Connect(function()
		releaseMouseLook()
	end))

	table.insert(connections, UserInputService.GamepadDisconnected:Connect(function()
		gamepadLeft = Vector2.zero
		gamepadRight = Vector2.zero
		gamepadR2 = 0
		gamepadL2 = 0
	end))

	local nameCheckTimer = 0

	unbindRenderStep()
	renderBound = true
	RunService:BindToRenderStep(RENDER_STEP_NAME, RENDER_PRIORITY, function(rawDt: number)
		if activeMode ~= "Film" or not filmActive then
			return
		end

		local dt = math.min(rawDt, MAX_DT)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end

		-- Refresh overhead name hiding once a second for late-spawning characters
		nameCheckTimer += dt
		if nameCheckTimer >= 1 then
			nameCheckTimer = 0
			hideAllPlayerNames()
		end

		-- Update help line timer and fade
		if helpVisible and helpBar then
			if helpHoldTimer > 0 then
				helpHoldTimer -= dt
			elseif helpFadeProgress < 1 then
				helpFadeProgress = math.min(1, helpFadeProgress + dt / HELP_FADE_TIME)
				applyHelpFade(helpFadeProgress)
				if helpFadeProgress >= 1 then
					helpVisible = false
					helpBar.Visible = false
				end
			end
		end

		local textFocused = UserInputService:GetFocusedTextBox() ~= nil
		if rmbHeld then
			if textFocused then
				releaseMouseLook()
			else
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			end
		end

		-- Gamepad turning
		if gamepadRight.Magnitude > 0 then
			targetYaw -= gamepadRight.X * GAMEPAD_TURN_SPEED * dt
			targetPitch = math.clamp(targetPitch + gamepadRight.Y * GAMEPAD_TURN_SPEED * dt, -MAX_PITCH, MAX_PITCH)
		end

		-- Build movement along view plus vertical E/Q/triggers
		local forwardInput = gamepadLeft.Y + (moveTouch and moveTouch.vector.Y or 0)
		local rightInput = gamepadLeft.X + (moveTouch and moveTouch.vector.X or 0)
		local verticalInput = gamepadR2 - gamepadL2
		local zoomInput = 0
		local speedMult = 1

		if not textFocused then
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then
				forwardInput += 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then
				forwardInput -= 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then
				rightInput += 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then
				rightInput -= 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.E) then
				verticalInput += 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.Q) then
				verticalInput -= 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.Z) then
				zoomInput -= 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.C) then
				zoomInput += 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift) then
				speedMult = SHIFT_MULTIPLIER
			end
		end

		if zoomInput ~= 0 then
			targetFov = math.clamp(targetFov + zoomInput * FOV_RATE * dt, MIN_FOV, MAX_FOV)
		end

		local targetRot = CFrame.Angles(0, targetYaw, 0) * CFrame.Angles(targetPitch, 0, 0)
		local moveVec = targetRot.LookVector * forwardInput + targetRot.RightVector * rightInput + Vector3.new(0, verticalInput, 0)
		if moveVec.Magnitude > 1 then
			moveVec = moveVec.Unit
		end

		targetPos += moveVec * (moveSpeed * speedMult * dt)

		-- Clamp target position within 150 studs of own HumanoidRootPart
		local char = localPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			local anchor = hrp.Position
			local offset = targetPos - anchor
			if offset.Magnitude > MAX_DISTANCE then
				targetPos = anchor + offset.Unit * MAX_DISTANCE
			end
		end

		local posAlpha = 1 - math.exp(-POS_DAMP_RATE * dt)
		local rotAlpha = 1 - math.exp(-ROT_DAMP_RATE * dt)

		currentPos = currentPos:Lerp(targetPos, posAlpha)
		currentYaw += (targetYaw - currentYaw) * rotAlpha
		currentPitch += (targetPitch - currentPitch) * rotAlpha
		currentFov += (targetFov - currentFov) * rotAlpha

		camera.CFrame = CFrame.new(currentPos) * CFrame.Angles(0, currentYaw, 0) * CFrame.Angles(currentPitch, 0, 0)
		camera.FieldOfView = currentFov
	end)

	stopModeFn = function()
		filmActive = false
		unbindRenderStep()

		for _, conn in ipairs(connections) do
			conn:Disconnect()
		end
		table.clear(connections)

		UserInputService.MouseBehavior = Enum.MouseBehavior.Default

		helpVisible = false
		helpFadeProgress = 1
		if helpBar then
			helpBar.Visible = false
		end

		-- Restore PlayerGui children
		if playerGui then
			for _, child in ipairs(movedGuis) do
				pcall(function()
					if child.Parent == filmStore then
						child.Parent = playerGui
					end
				end)
			end
		end

		-- Restore workspace BillboardGuis
		for _, entry in ipairs(savedBillboards) do
			pcall(function()
				entry.gui.PlayerToHideFrom = entry.prev
			end)
		end

		-- Restore player overhead distances
		for hum, saved in pairs(savedHumanoids) do
			pcall(function()
				hum.NameDisplayDistance = saved.nameDist
				hum.HealthDisplayDistance = saved.healthDist
			end)
		end

		-- Restore ProximityPromptService, CoreGui, Topbar, and BubbleChat
		ProximityPromptService.Enabled = savedPromptEnabled

		for coreType, wasEnabled in pairs(savedCoreGui) do
			pcall(function()
				StarterGui:SetCoreGuiEnabled(coreType, wasEnabled)
			end)
		end
		pcall(function()
			StarterGui:SetCore("TopbarEnabled", true)
		end)

		if bubbleConfig and savedBubbleEnabled ~= nil then
			pcall(function()
				bubbleConfig.Enabled = savedBubbleEnabled
			end)
		end

		setControlsActive(true)
		restoreOwnCamera(savedFov)
	end
end

local function syncMode(changedAttr: string?)
	local filming = localPlayer:GetAttribute("Filming") == true
	local spectating = localPlayer:GetAttribute("Spectating")
	local spectatingId = typeof(spectating) == "number" and spectating or nil

	local nextMode: string? = nil
	if changedAttr == "Filming" and filming then
		nextMode = "Film"
	elseif changedAttr == "Spectating" and spectatingId ~= nil then
		nextMode = "Spectate"
	elseif filming then
		nextMode = "Film"
	elseif spectatingId ~= nil then
		nextMode = "Spectate"
	end

	if nextMode == "Film" then
		if activeMode == "Film" then
			return
		end
		stopCurrentMode()
		startFilm()
	elseif nextMode == "Spectate" and spectatingId ~= nil then
		if activeMode == "Spectate" and spectateUserId == spectatingId then
			return
		end
		stopCurrentMode()
		startSpectate(spectatingId)
	else
		stopCurrentMode()
	end
end

localPlayer:GetAttributeChangedSignal("Spectating"):Connect(function()
	syncMode("Spectating")
end)

localPlayer:GetAttributeChangedSignal("Filming"):Connect(function()
	syncMode("Filming")
end)

syncMode(nil)
