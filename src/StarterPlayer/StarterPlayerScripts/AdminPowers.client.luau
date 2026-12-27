-- What admins can do, on the screen: flying, hiding, and their words for everyone. Runs for all
-- players, because all see the words and nobody sees who hides. The server decides who may
-- (Admin.luau); the panel is AdminPanel.client.luau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Screen = require(ReplicatedStorage:WaitForChild("Screen"))

local player = Players.LocalPlayer
local FLY_SPEED = 46
local HIGHEST = 170 -- far below the rooms of the house
local WORDS_FOR = 9
local WORDS_LEAST = 4 -- when the next message waits already

-- Flying: walk controls move along the view, jump goes up ------------------------------------

local middle, drive, turn

local function land()
	if drive then
		middle:Destroy()
		turn:Destroy()
		drive = nil
	end
end

local function takeOff(root)
	middle = Instance.new("Attachment")
	middle.Name = "FlyMiddle"
	drive = Instance.new("LinearVelocity")
	drive.Attachment0 = middle
	drive.MaxForce = math.huge
	drive.VectorVelocity = Vector3.zero
	drive.Parent = middle
	turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = middle
	turn.MaxTorque = math.huge
	turn.Responsiveness = 40
	turn.CFrame = root.CFrame.Rotation
	turn.Parent = root
	middle.Parent = root
end

RunService.PreSimulation:Connect(function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not player:GetAttribute("Flying") or not root or not humanoid or root.Anchored or humanoid.SeatPart then
		land()
		return
	end
	if drive and turn.Parent ~= root then
		land() -- a new body
	end
	if not drive then
		takeOff(root)
	end
	local view = workspace.CurrentCamera.CFrame
	local ahead = view.LookVector * Vector3.new(1, 0, 1)
	ahead = ahead.Magnitude > 0.05 and ahead.Unit or root.CFrame.LookVector
	local move = humanoid.MoveDirection
	local way = view.LookVector * move:Dot(ahead) + view.RightVector * move:Dot(view.RightVector)
	if humanoid.Jump then
		way += Vector3.yAxis
	end
	local velocity = way * FLY_SPEED * (player:GetAttribute("AdminSpeed") or 1)
	if root.Position.Y > HIGHEST and velocity.Y > 0 then
		velocity *= Vector3.new(1, 0, 1)
	end
	drive.VectorVelocity = velocity
	turn.CFrame = CFrame.lookAt(Vector3.zero, move.Magnitude > 0.1 and move or ahead)
end)

-- Hiding: others see nothing, and you see yourself like a ghost -------------------------------

local hidden = {} -- player -> true while their body is see-through

local function fade(character, amount)
	for _, thing in character:GetDescendants() do
		if thing:IsA("BasePart") or thing:IsA("Decal") then
			thing.LocalTransparencyModifier = amount
		elseif thing:IsA("Light") or thing:IsA("BillboardGui") or thing:IsA("ParticleEmitter") then
			if amount > 0 and thing.Enabled then
				thing:SetAttribute("WasOn", true)
				thing.Enabled = false
			elseif amount == 0 and thing:GetAttribute("WasOn") then
				thing:SetAttribute("WasOn", nil)
				thing.Enabled = true
			end
		end
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = amount > 0 and Enum.HumanoidDisplayDistanceType.None or Enum.HumanoidDisplayDistanceType.Viewer
	end
end

-- After the camera, which sets the same thing for your own body
RunService:BindToRenderStep("AdminHide", Enum.RenderPriority.Last.Value, function()
	for _, other in Players:GetPlayers() do
		local hides = other:GetAttribute("Hidden") == true
		if hides or hidden[other] then
			hidden[other] = hides or nil
			if other.Character then
				fade(other.Character, hides and (other == player and 0.6 or 1) or 0)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(other)
	hidden[other] = nil
end)

-- Words of an admin ---------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "AdminWords"
gui.ResetOnSpawn = false
gui.DisplayOrder = 55
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("CanvasGroup")
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundColor3 = Color3.fromRGB(16, 14, 18)
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.GroupTransparency = 1
panel.Visible = false
panel.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 6)
corner.Parent = panel
local border = Instance.new("UIStroke")
border.Color = Color3.fromRGB(245, 204, 92)
border.Parent = panel
local padding = Instance.new("UIPadding")
padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 6), UDim.new(0, 9)
padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
padding.Parent = panel
local list = Instance.new("UIListLayout")
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = panel
local scale = Instance.new("UIScale")
scale.Parent = panel

local function line(order, font, size, color)
	local label = Instance.new("TextLabel")
	label.LayoutOrder = order
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Size = UDim2.fromScale(1, 0)
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextWrapped = true
	label.Parent = panel
	return label
end
local head = line(1, Enum.Font.Fondamento, 17, Color3.fromRGB(245, 204, 92))
local body = line(2, Enum.Font.GothamMedium, 15, Color3.fromRGB(232, 220, 196))

local waiting = {}
local showing = false

local function showNext()
	if showing then
		return
	end
	showing = true
	while #waiting > 0 do
		local words = table.remove(waiting, 1)
		head.Text = words.Wide and "Word to all of Grimwatch, from " .. words.Writer or "Word from " .. words.Writer
		body.Text = words.Text
		scale.Scale = Screen.scale(gui)
		panel.Size = UDim2.fromOffset(math.min(400, gui.AbsoluteSize.X / scale.Scale - 40), 0)
		panel.Position = UDim2.new(0.5, 0, 0, 58 * scale.Scale)
		panel.Visible = true
		TweenService:Create(panel, TweenInfo.new(0.35), { GroupTransparency = 0 }):Play()
		local since = os.clock()
		repeat
			task.wait(0.1)
			local shown = os.clock() - since
		until shown >= WORDS_FOR or shown >= WORDS_LEAST and #waiting > 0
		TweenService:Create(panel, TweenInfo.new(0.35), { GroupTransparency = 1 }):Play()
		task.wait(0.4)
		panel.Visible = false
	end
	showing = false
end

ReplicatedStorage:WaitForChild("AdminRemote").OnClientEvent:Connect(function(kind, text, writer, wide)
	if kind == "Text" then
		table.insert(waiting, { Text = tostring(text), Writer = tostring(writer), Wide = wide == true })
		showNext()
	end
end)
