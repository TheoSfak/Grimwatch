-- The Play button in the lobby: walks to a free wagon. Made by Antigravity.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
if not require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end

local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local lobbyFolder = workspace:WaitForChild("Lobby")
local wagonsFolder = lobbyFolder:WaitForChild("Wagons")

local EMBER_BG = Color3.fromRGB(240, 142, 52)
local DARK_TEXT = Color3.fromRGB(16, 14, 18)
local PANEL_BG = Color3.fromRGB(26, 22, 28)
local LIGHT_TEXT = Color3.fromRGB(232, 220, 196)
local GOLD_STROKE = Color3.fromRGB(245, 204, 92)

local WAYPOINT_REACH_DISTANCE = 3.5
local WAYPOINT_TIMEOUT = 2
local MOVETO_REISSUE_INTERVAL = 0.25
local STUCK_CHECK_INTERVAL = 1.2
local STUCK_MIN_DISTANCE = 1
local MAX_STUCK_RETRIES = 3
local MAX_WALK_DURATION = 25
local SELF_MOVE_THRESHOLD = 0.2

local FIRE_CLEAR_RADIUS = 15
local FIRE_DETOUR_RADIUS = 24

local EMPTY_MESSAGE = "All wagons are taken. One will be free soon"
local EMPTY_MESSAGE_DURATION = 3

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "LobbyPlay"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 4
screenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local playButton = Instance.new("TextButton")
playButton.Name = "Play"
playButton.AnchorPoint = Vector2.new(0.5, 1)
playButton.Position = UDim2.new(0.5, 0, 1, -18)
playButton.Size = UDim2.fromOffset(190, 58)
playButton.BackgroundColor3 = EMBER_BG
playButton.TextColor3 = DARK_TEXT
playButton.Font = Enum.Font.Fondamento
playButton.TextSize = 30
playButton.BorderSizePixel = 0
playButton.Text = "Play"
playButton.Visible = false
playButton.Parent = screenGui

local buttonCorner = Instance.new("UICorner")
buttonCorner.CornerRadius = UDim.new(0, 10)
buttonCorner.Parent = playButton

local buttonStroke = Instance.new("UIStroke")
buttonStroke.Color = GOLD_STROKE
buttonStroke.Thickness = 1
buttonStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
buttonStroke.Parent = playButton

local strokePulseTween = TweenService:Create(
	buttonStroke,
	TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Thickness = 3 }
)
strokePulseTween:Play()

local uiScale = Instance.new("UIScale")
uiScale.Scale = 1
uiScale.Parent = playButton

local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "Status"
statusLabel.AnchorPoint = Vector2.new(0.5, 0)
statusLabel.Position = UDim2.new(0.5, 0, 1, 2)
statusLabel.Size = UDim2.fromOffset(400, 16)
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.Fondamento
statusLabel.TextSize = 14
statusLabel.TextColor3 = LIGHT_TEXT
statusLabel.TextStrokeColor3 = DARK_TEXT
statusLabel.TextStrokeTransparency = 0.35
statusLabel.Text = ""
statusLabel.Visible = false
statusLabel.Parent = playButton

-- The own best, over the button. The boards on the square read it (Boards.luau)
local bestLabel = statusLabel:Clone()
bestLabel.Name = "Best"
bestLabel.AnchorPoint = Vector2.new(0.5, 1)
bestLabel.Position = UDim2.new(0.5, 0, 0, -5)
bestLabel.Size = UDim2.fromOffset(0, 26)
bestLabel.TextSize = 18
bestLabel.TextColor3 = GOLD_STROKE
bestLabel.TextStrokeTransparency = 1
bestLabel.BackgroundColor3 = DARK_TEXT
bestLabel.BackgroundTransparency = 0.25
bestLabel.AutomaticSize = Enum.AutomaticSize.X
local bestPadding = Instance.new("UIPadding")
bestPadding.PaddingLeft = UDim.new(0, 12)
bestPadding.PaddingRight = UDim.new(0, 12)
bestPadding.Parent = bestLabel
local bestCorner = Instance.new("UICorner")
bestCorner.CornerRadius = UDim.new(1, 0)
bestCorner.Parent = bestLabel
bestLabel.Parent = playButton
local function showBest()
	local best = localPlayer:GetAttribute("RecordNights") or 0
	bestLabel.Text = if best == 1 then "Your best: 1 night" else string.format("Your best: %d nights", best)
	bestLabel.Visible = best > 0
end
localPlayer:GetAttributeChangedSignal("RecordNights"):Connect(showBest)
showBest()

local isWalking = false
local walkToken = 0
local statusToken = 0

local currentCharacter: Model? = nil
local currentHumanoid: Humanoid? = nil
local currentRootPart: BasePart? = nil
local characterConnections: { RBXScriptConnection } = {}
local cameraViewportConnection: RBXScriptConnection? = nil

local function flatDistance(a: Vector3, b: Vector3): number
	local dx = a.X - b.X
	local dz = a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function getPlayerWagon(): number
	local wagon = localPlayer:GetAttribute("Wagon")
	if typeof(wagon) == "number" then
		return wagon
	end
	return 0
end

local function isCharacterAlive(): boolean
	local character = currentCharacter
	local humanoid = currentHumanoid
	local rootPart = currentRootPart
	if not character or character.Parent == nil or character ~= localPlayer.Character then
		return false
	end
	if not humanoid or humanoid.Parent == nil or humanoid.Health <= 0 then
		return false
	end
	if humanoid:GetState() == Enum.HumanoidStateType.Dead then
		return false
	end
	if not rootPart or rootPart.Parent == nil then
		return false
	end
	return true
end

local function getIdleButtonText(): string
	local preferred = UserInputService.PreferredInput
	if preferred == Enum.PreferredInput.Gamepad then
		return "Play  Y"
	elseif preferred == Enum.PreferredInput.Touch then
		return "Play"
	end
	return "Play  (P)"
end

local function updateButtonAppearance()
	if isWalking then
		playButton.Text = "Stop"
		playButton.BackgroundColor3 = PANEL_BG
		playButton.TextColor3 = LIGHT_TEXT
	else
		playButton.Text = getIdleButtonText()
		playButton.BackgroundColor3 = EMBER_BG
		playButton.TextColor3 = DARK_TEXT
	end
end

local function hideStatusMessage()
	statusToken += 1
	statusLabel.Visible = false
end

local function showStatusMessage(message: string)
	statusToken += 1
	local myToken = statusToken
	statusLabel.Text = message
	statusLabel.Visible = true
	task.delay(EMPTY_MESSAGE_DURATION, function()
		if statusToken == myToken then
			statusLabel.Visible = false
		end
	end)
end

local function stopWalk()
	walkToken += 1
	if not isWalking then
		return
	end
	isWalking = false

	local humanoid = currentHumanoid
	local rootPart = currentRootPart
	if humanoid and humanoid.Parent ~= nil and humanoid.Health > 0 and rootPart and rootPart.Parent ~= nil then
		if humanoid.Sit and getPlayerWagon() == 0 then
			humanoid.Jump = true
		end
		humanoid:MoveTo(rootPart.Position)
	end

	updateButtonAppearance()
end

local function updateVisibility()
	local shouldShow = (getPlayerWagon() == 0) and isCharacterAlive()
	playButton.Visible = shouldShow
	if not shouldShow then
		if isWalking then
			stopWalk()
		end
		hideStatusMessage()
	end
end

local function updateScale()
	local camera = workspace.CurrentCamera
	local height = if camera then camera.ViewportSize.Y else screenGui.AbsoluteSize.Y
	if height <= 0 then
		height = screenGui.AbsoluteSize.Y
	end
	if height > 0 and height < 500 then
		uiScale.Scale = 0.85
	else
		uiScale.Scale = 1
	end
end

local function bindCamera()
	if cameraViewportConnection then
		cameraViewportConnection:Disconnect()
		cameraViewportConnection = nil
	end
	local camera = workspace.CurrentCamera
	if camera then
		cameraViewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end
	updateScale()
end

local function isPlayerMovingSelf(): boolean
	local ok, moving = pcall(function()
		local playerScripts = localPlayer:FindFirstChild("PlayerScripts")
		if not playerScripts then
			return false
		end
		local playerModule = playerScripts:FindFirstChild("PlayerModule")
		if not playerModule then
			return false
		end
		local controls = require(playerModule):GetControls()
		return controls:GetMoveVector().Magnitude > SELF_MOVE_THRESHOLD
	end)
	return ok and moving == true
end

local function findNearestEmptyWagon(fromPos: Vector3): (Model?, BasePart?)
	local nearestWagon: Model? = nil
	local nearestBoard: BasePart? = nil
	local nearestDist = math.huge

	for _, child in ipairs(wagonsFolder:GetChildren()) do
		if child:IsA("Model") and child:GetAttribute("State") == "Empty" then
			local board = child:FindFirstChild("Board")
			if board and board:IsA("BasePart") then
				local dist = flatDistance(fromPos, board.Position)
				if dist < nearestDist then
					nearestDist = dist
					nearestWagon = child
					nearestBoard = board
				end
			end
		end
	end

	return nearestWagon, nearestBoard
end

local function segmentPassesNearOrigin(a: Vector3, b: Vector3, radius: number): boolean
	local ab = b - a
	local abLenSq = ab:Dot(ab)
	if abLenSq < 1e-6 then
		return a.Magnitude < radius
	end
	local t = math.clamp(-a:Dot(ab) / abLenSq, 0, 1)
	local closest = a + ab * t
	return closest.Magnitude < radius
end

local function computeFireDetourPoint(startPos: Vector3, goalPos: Vector3): Vector3?
	local a = Vector3.new(startPos.X, 0, startPos.Z)
	local b = Vector3.new(goalPos.X, 0, goalPos.Z)
	if not segmentPassesNearOrigin(a, b, FIRE_CLEAR_RADIUS) then
		return nil
	end

	local dirSum = Vector3.zero
	if a.Magnitude > 1e-3 then
		dirSum += a.Unit
	end
	if b.Magnitude > 1e-3 then
		dirSum += b.Unit
	end

	local detourDir: Vector3
	if dirSum.Magnitude > 1e-3 then
		detourDir = dirSum.Unit
	else
		local ab = b - a
		if ab.Magnitude > 1e-3 then
			local perp = Vector3.new(-ab.Z, 0, ab.X).Unit
			if b.Magnitude > 1e-3 and perp:Dot(b) < 0 then
				perp = -perp
			end
			detourDir = perp
		else
			detourDir = Vector3.new(1, 0, 0)
		end
	end

	local p = detourDir * FIRE_DETOUR_RADIUS
	return Vector3.new(p.X, startPos.Y, p.Z)
end

local function computeWaypoints(startPos: Vector3, targetPos: Vector3): { Vector3 }
	local path = PathfindingService:CreatePath({
		AgentRadius = 3,
		AgentCanJump = false,
	})

	local ok = pcall(function()
		path:ComputeAsync(startPos, targetPos)
	end)

	if ok and path.Status == Enum.PathStatus.Success then
		local rawWaypoints = path:GetWaypoints()
		if #rawWaypoints > 0 then
			local points = table.create(#rawWaypoints)
			for _, wp in ipairs(rawWaypoints) do
				table.insert(points, wp.Position)
			end
			return points
		end
	end

	local detour = computeFireDetourPoint(startPos, targetPos)
	if detour then
		return { detour, targetPos }
	end
	return { targetPos }
end

local function startWalk()
	if isWalking or not isCharacterAlive() or getPlayerWagon() > 0 then
		return
	end

	local rootPart = currentRootPart
	if not rootPart then
		return
	end

	local targetWagon, targetBoard = findNearestEmptyWagon(rootPart.Position)
	if not targetWagon or not targetBoard then
		showStatusMessage(EMPTY_MESSAGE)
		return
	end

	hideStatusMessage()

	walkToken += 1
	local myToken = walkToken
	isWalking = true
	updateButtonAppearance()

	task.spawn(function()
		local walkStart = os.clock()
		local stuckCheckTime = walkStart
		local stuckCheckPos = rootPart.Position
		local stuckCount = 0

		local function shouldAbort(): boolean
			if not isWalking or walkToken ~= myToken then
				return true
			end
			if os.clock() - walkStart >= MAX_WALK_DURATION then
				stopWalk()
				return true
			end
			if getPlayerWagon() > 0 or not isCharacterAlive() then
				stopWalk()
				return true
			end
			if isPlayerMovingSelf() then
				stopWalk()
				return true
			end
			return false
		end

		local function ensureValidTarget(): boolean
			if targetWagon
				and targetWagon.Parent ~= nil
				and targetWagon:GetAttribute("State") == "Empty"
				and targetBoard
				and targetBoard.Parent ~= nil
			then
				return true
			end

			local charRoot = currentRootPart
			if not charRoot then
				stopWalk()
				return false
			end

			local nextWagon, nextBoard = findNearestEmptyWagon(charRoot.Position)
			if not nextWagon or not nextBoard then
				stopWalk()
				showStatusMessage(EMPTY_MESSAGE)
				return false
			end

			targetWagon = nextWagon
			targetBoard = nextBoard
			return false
		end

		while isWalking and walkToken == myToken do
			if shouldAbort() then
				return
			end
			if not ensureValidTarget() then
				if not isWalking or walkToken ~= myToken then
					return
				end
				continue
			end

			local humanoid = currentHumanoid :: Humanoid
			local charRoot = currentRootPart :: BasePart
			local board = targetBoard :: BasePart
			local targetPos = Vector3.new(board.Position.X, charRoot.Position.Y, board.Position.Z)

			local waypoints: { Vector3 }
			if flatDistance(charRoot.Position, targetPos) <= WAYPOINT_REACH_DISTANCE then
				waypoints = { targetPos }
			else
				waypoints = computeWaypoints(charRoot.Position, targetPos)
			end

			if shouldAbort() then
				return
			end
			if not ensureValidTarget() then
				if not isWalking or walkToken ~= myToken then
					return
				end
				continue
			end

			local rerouteNeeded = false
			for _, wpPos in ipairs(waypoints) do
				if flatDistance(charRoot.Position, wpPos) <= WAYPOINT_REACH_DISTANCE and #waypoints > 1 then
					continue
				end

				local wpStart = os.clock()
				local lastMoveTo = wpStart
				humanoid:MoveTo(wpPos)

				while isWalking and walkToken == myToken do
					RunService.Heartbeat:Wait()

					if shouldAbort() then
						return
					end
					if not ensureValidTarget() then
						rerouteNeeded = true
						break
					end

					local now = os.clock()

					if now - stuckCheckTime >= STUCK_CHECK_INTERVAL then
						if flatDistance(charRoot.Position, stuckCheckPos) < STUCK_MIN_DISTANCE then
							stuckCount += 1
							if stuckCount > MAX_STUCK_RETRIES then
								stopWalk()
								return
							end
							humanoid.Jump = true
							stuckCheckPos = charRoot.Position
							stuckCheckTime = now
							rerouteNeeded = true
							break
						else
							stuckCheckPos = charRoot.Position
							stuckCheckTime = now
						end
					end

					if flatDistance(charRoot.Position, wpPos) <= WAYPOINT_REACH_DISTANCE then
						if wpPos ~= targetPos or #waypoints > 1 then
							break
						end
					end

					if now - wpStart >= WAYPOINT_TIMEOUT then
						break
					end

					if now - lastMoveTo >= MOVETO_REISSUE_INTERVAL then
						humanoid:MoveTo(wpPos)
						lastMoveTo = now
					end
				end

				if rerouteNeeded or not isWalking or walkToken ~= myToken then
					break
				end
			end
		end
	end)
end

local function onButtonPressed()
	if not playButton.Visible then
		return
	end
	if isWalking then
		stopWalk()
	else
		startWalk()
	end
end

local function disconnectCharacterConnections()
	for _, conn in ipairs(characterConnections) do
		conn:Disconnect()
	end
	table.clear(characterConnections)
end

local function bindCharacter(character: Model?)
	stopWalk()
	disconnectCharacterConnections()

	currentCharacter = character
	currentHumanoid = nil
	currentRootPart = nil
	updateVisibility()

	if not character then
		return
	end

	table.insert(characterConnections, character.AncestryChanged:Connect(function()
		if character.Parent == nil then
			if isWalking then
				stopWalk()
			end
			updateVisibility()
		end
	end))

	task.spawn(function()
		local humanoid = character:WaitForChild("Humanoid", 10)
		if currentCharacter ~= character then
			return
		end
		local rootPart = character:WaitForChild("HumanoidRootPart", 10)
		if currentCharacter ~= character then
			return
		end
		if not humanoid or not humanoid:IsA("Humanoid") or not rootPart or not rootPart:IsA("BasePart") then
			return
		end

		currentHumanoid = humanoid
		currentRootPart = rootPart

		table.insert(characterConnections, humanoid.Died:Connect(function()
			if isWalking then
				stopWalk()
			end
			updateVisibility()
		end))

		table.insert(characterConnections, humanoid.StateChanged:Connect(function(_, newState)
			if newState == Enum.HumanoidStateType.Dead then
				if isWalking then
					stopWalk()
				end
				updateVisibility()
			end
		end))

		updateVisibility()
	end)
end

playButton.Activated:Connect(onButtonPressed)

UserInputService.InputBegan:Connect(function(input, gameProcessedEvent)
	if gameProcessedEvent or UserInputService:GetFocusedTextBox() ~= nil then
		return
	end
	if not playButton.Visible then
		return
	end

	if input.KeyCode == Enum.KeyCode.P then
		onButtonPressed()
	elseif input.KeyCode == Enum.KeyCode.ButtonY and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		onButtonPressed()
	end
end)

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateButtonAppearance)

localPlayer:GetAttributeChangedSignal("Wagon"):Connect(function()
	if getPlayerWagon() > 0 and isWalking then
		stopWalk()
	end
	updateVisibility()
end)

localPlayer.CharacterAdded:Connect(bindCharacter)
localPlayer.CharacterRemoving:Connect(function(character)
	if currentCharacter == character then
		bindCharacter(nil)
	end
end)

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)

bindCamera()
updateButtonAppearance()
bindCharacter(localPlayer.Character)
updateVisibility()
