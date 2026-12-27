-- What the machines of the keep do on the screen: the springboard throws you, the knight swings his
-- hammer, the rooster turns, lightning jumps from the storm rod, and the music box plays.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Sounds = require(ReplicatedStorage:WaitForChild("Sounds"))

local player = Players.LocalPlayer
local run = ReplicatedStorage:WaitForChild("RunState")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local fx = remotes:WaitForChild("Fx")
local action = remotes:WaitForChild("Action")
local built = workspace:WaitForChild("Built")

local SEEN = 170 -- farther away nothing moves
local machines = {} -- model -> what to do in every frame

local function keepOffset(model, child)
	return model:GetPivot():ToObjectSpace(child:GetPivot())
end

-- Turns to an angle by the shortest way
local function turnTo(from, to, blend)
	local left = (to - from + math.pi) % (2 * math.pi) - math.pi
	return from + left * blend
end

local function yawOf(rest, point)
	local seen = rest:PointToObjectSpace(point)
	return math.atan2(-seen.X, -seen.Z)
end

local make = {}

-- The rooster points to the side from which the next raid comes
function make.Rooster(model)
	local bird = model:WaitForChild("Top", 5)
	local offset = keepOffset(model, bird)
	local yaw = 0
	return function(dt, now)
		local rest = model:GetPivot() * offset
		local way = CFrame.Angles(0, (run:GetAttribute("RaidGate") or 0) * math.pi / 2, 0) * Vector3.new(0, 0, 112)
		yaw = turnTo(yaw, yawOf(rest, Vector3.new(way.X, rest.Y, way.Z)), 1 - math.exp(-dt * 1.6))
		bird:PivotTo(rest * CFrame.Angles(0, yaw + math.sin(now * 1.3) * 0.1, 0))
	end
end

function make.IronKnight(model)
	local body = model:WaitForChild("Top", 5)
	local arm = body:WaitForChild("Arm", 5)
	local offset = keepOffset(model, body)
	local armOffset = keepOffset(body, arm)
	local yaw, swungAt, awake = 0, -10, -10
	model:GetAttributeChangedSignal("Shots"):Connect(function()
		swungAt = os.clock()
	end)
	model:GetAttributeChangedSignal("Aim"):Connect(function()
		awake = os.clock()
	end)
	return function(dt, now)
		local rest = model:GetPivot() * offset
		local aim = model:GetAttribute("Aim")
		local ready = aim and now - awake < 5
		yaw = turnTo(yaw, ready and yawOf(rest, aim) or math.sin(now * 0.3) * 0.5, 1 - math.exp(-dt * (ready and 9 or 1.5)))
		-- Up, a short wait, down with weight, and slowly back
		local t = now - swungAt
		local lift, lean = 0.1, 0
		if t < 0.32 then
			local e = 1 - (1 - t / 0.32) ^ 3
			lift, lean = 0.1 + 2.5 * e, 0.14 * e
		elseif t < 0.46 then
			local e = ((t - 0.32) / 0.14) ^ 2
			lift, lean = 2.6 - 3 * e, 0.14 - 0.4 * e
		elseif t < 1.4 then
			local e = (t - 0.46) / 0.94
			e = e * e * (3 - 2 * e)
			lift, lean = -0.4 + 0.5 * e, -0.26 * (1 - e)
		end
		body:PivotTo(rest * CFrame.Angles(0, yaw, 0) * CFrame.Angles(lean, 0, 0))
		arm:PivotTo(body:GetPivot() * armOffset * CFrame.Angles(lift, 0, 0))
	end
end

function make.Springboard(model)
	local plate = model:WaitForChild("Plate", 5)
	local offset = keepOffset(model, plate)
	local board = Config.Springboard
	local thrownAt = -10
	local still = true
	local flight -- the way over the ground while in the air. Without it the legs brake at once
	return function(_, now)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and now - thrownAt > board.Rest and player:GetAttribute("Status") == "Alive" and not humanoid.Sit then
			local at = model:GetPivot():PointToObjectSpace(root.Position)
			-- Only from above, and not while still going up
			if math.abs(at.X) < 1.9 and math.abs(at.Z) < board.Reach and at.Y > 2.6 and at.Y < 5.4 and root.AssemblyLinearVelocity.Y < 4 then
				thrownAt = now
				local way = -model:GetPivot().LookVector * Vector3.new(1, 0, 1)
				humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
				flight = way.Unit * board.Forward
				root.AssemblyLinearVelocity = flight + Vector3.new(0, board.Up, 0)
				action:FireServer("Sprung", model)
			end
		end
		local t = now - thrownAt
		if flight then
			if not root or not humanoid or t > 2 or (t > 0.25 and humanoid.FloorMaterial ~= Enum.Material.Air) then
				flight = nil
			else -- the player can steer a little
				local over = flight + humanoid.MoveDirection * 10
				root.AssemblyLinearVelocity = Vector3.new(over.X, root.AssemblyLinearVelocity.Y, over.Z)
			end
		end
		if t < 1 then
			still = false
			local angle = t < 0.08 and t / 0.08 * 0.75 or 0.75 * math.exp(-(t - 0.08) * 5) * math.cos((t - 0.08) * 16)
			plate:PivotTo(model:GetPivot() * offset * CFrame.Angles(-angle, 0, 0))
		elseif not still then
			still = true
			plate:PivotTo(model:GetPivot() * offset)
		end
	end
end

function make.MusicBox(model)
	local crank, dancer = model:WaitForChild("Crank", 5), model:WaitForChild("Dancer", 5)
	local crankOffset, dancerOffset = keepOffset(model, crank), keepOffset(model, dancer)
	local tune = Instance.new("Sound")
	tune.Name = "Tune"
	tune.SoundId = Sounds.musicBox.Clips[1].Asset
	tune.Volume = 0
	tune.PlaybackSpeed = Sounds.musicBox.Speed
	tune.RollOffMaxDistance = 90
	tune.RollOffMinDistance = 14
	tune.Looped = true
	tune.Parent = model:FindFirstChild("Box")
	local notes = Instance.new("ParticleEmitter")
	notes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	notes.Color = ColorSequence.new(Color3.fromRGB(255, 222, 120))
	notes.LightEmission = 1
	notes.Size = NumberSequence.new(0.5, 0)
	notes.Lifetime = NumberRange.new(1.5, 2.5)
	notes.Speed = NumberRange.new(3, 6)
	notes.SpreadAngle = Vector2.new(60, 60)
	notes.Rate = 14
	notes.Enabled = false
	notes.Parent = model:FindFirstChild("Sun")
	local spin = 0
	return function(dt)
		local plays = (model:GetAttribute("PlaysUntil") or 0) > workspace:GetServerTimeNow()
		notes.Enabled = plays
		if plays and not tune.IsPlaying then
			tune:Play()
		end
		tune.Volume = math.clamp(tune.Volume + dt * (plays and 1 or -0.8), 0, Sounds.musicBox.Loud)
		if not plays then
			if tune.IsPlaying and tune.Volume == 0 then
				tune:Stop()
			end
			return
		end
		spin += dt * 3
		crank:PivotTo(model:GetPivot() * crankOffset * CFrame.Angles(spin, 0, 0))
		dancer:PivotTo(model:GetPivot() * dancerOffset * CFrame.new(0, math.abs(math.sin(spin * 2)) * 0.12, 0) * CFrame.Angles(0, spin * 1.3, 0))
	end
end

local function add(model)
	local start = make[model:GetAttribute("Piece")]
	if start and not machines[model] and model.Parent == built then
		local ok, update = pcall(start, model)
		if ok and model.Parent == built then
			machines[model] = update
		end
	end
end
built.ChildAdded:Connect(function(model)
	task.defer(add, model)
end)
built.ChildRemoved:Connect(function(model)
	machines[model] = nil
end)
for _, model in built:GetChildren() do
	task.spawn(add, model)
end

RunService.PreSimulation:Connect(function(dt)
	local now = os.clock()
	local eye = workspace.CurrentCamera.CFrame.Position
	for model, update in machines do
		if (model:GetPivot().Position - eye).Magnitude < SEEN then
			update(dt, now)
		end
	end
end)

-- Lightning ---------------------------------------------------------------------------

local function bolt(from, to)
	local folder = Instance.new("Folder")
	folder.Name = "Lightning"
	local way = to - from
	local steps = math.clamp(math.floor(way.Magnitude / 3), 3, 10)
	local last = from
	for i = 1, steps do
		local point = from + way * (i / steps)
		if i < steps then
			point += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2.4
		end
		local piece = Instance.new("Part")
		piece.Anchored = true
		piece.CanCollide, piece.CanQuery, piece.CanTouch, piece.CastShadow = false, false, false, false
		piece.Material = Enum.Material.Neon
		piece.Color = Color3.fromRGB(190, 236, 255)
		piece.Size = Vector3.new(0.22, 0.22, (point - last).Magnitude + 0.1)
		piece.CFrame = CFrame.lookAt((last + point) / 2, point)
		piece.Parent = folder
		TweenService:Create(piece, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(0.05, 0.05, piece.Size.Z) }):Play()
		last = point
	end
	local flash = Instance.new("PointLight")
	flash.Color = Color3.fromRGB(170, 224, 255)
	flash.Range = 26
	flash.Brightness = 4
	flash.Parent = folder:FindFirstChildOfClass("Part")
	TweenService:Create(flash, TweenInfo.new(0.3), { Brightness = 0 }):Play()
	folder.Parent = workspace
	task.delay(0.35, folder.Destroy, folder)
end

fx.OnClientEvent:Connect(function(name, position, extra)
	if name == "zap" and extra then
		bolt(position, extra)
	end
end)
