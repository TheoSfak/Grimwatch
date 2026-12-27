-- How the wagons move in the lobby: the horses breathe, the rings show who can still climb on, and
-- a wagon that leaves rolls away. Each client does this for itself, because it is smoother that way.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
if not require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then
	return
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local WHEEL = 2 -- radius
local FASTEST = 11 -- studs per second
local FARTHEST = 34

local RINGS = {
	Empty = Color3.fromRGB(255, 196, 110),
	Open = Color3.fromRGB(120, 210, 120),
	Choosing = Color3.fromRGB(150, 130, 110),
	Leaving = Color3.fromRGB(150, 130, 110),
}

local wagons = {}

local function add(model)
	local wagon = { Model = model, Parts = {}, Wheels = {}, Horse = nil, Rolled = 0, Speed = 0, Sway = math.random() * 6 }
	local function keep(part)
		if not part:IsA("BasePart") or part.Name == "Ring" or part.Name == "Board" then
			return
		end
		if part.Name == "Horse" then
			wagon.Horse = { Part = part, Home = part.CFrame }
		elseif part.Name == "Wheel" then
			table.insert(wagon.Wheels, { Part = part, Home = part.CFrame })
		else
			table.insert(wagon.Parts, { Part = part, Home = part.CFrame })
		end
	end
	for _, part in model:GetDescendants() do
		keep(part)
	end
	model.DescendantAdded:Connect(keep)
	wagon.Forward = model:WaitForChild("Board").CFrame.LookVector
	local ring = model:WaitForChild("Ring")
	local function paint()
		local state = model:GetAttribute("State") or "Empty"
		if state == "Open" and model:GetAttribute("Count") >= model:GetAttribute("Size") then
			state = "Leaving"
		end
		ring.Color = RINGS[state]
		local motes = ring:FindFirstChild("Motes")
		if motes then
			motes.Color = ColorSequence.new(RINGS[state])
			motes.Enabled = state == "Empty" or state == "Open"
		end
		wagon.Calls = state == "Empty" or state == "Open"
	end
	model.AttributeChanged:Connect(paint)
	paint()
	wagon.Ring = ring
	table.insert(wagons, wagon)
end

local folder = workspace:WaitForChild("Lobby"):WaitForChild("Wagons")
for _, model in folder:GetChildren() do
	add(model)
end
folder.ChildAdded:Connect(add)

-- From behind, the canvas hides the riders, so look at them from the front when someone sits down
local player = Players.LocalPlayer
player:GetAttributeChangedSignal("Wagon"):Connect(function()
	local model = folder:FindFirstChild("Wagon" .. (player:GetAttribute("Wagon") or 0))
	if not model then
		return
	end
	task.wait(0.15)
	local seat = model:FindFirstChild("Seat1")
	if seat and (player:GetAttribute("Wagon") or 0) > 0 then
		local from = (seat.CFrame * CFrame.new(-11, 5, -9)).Position
		workspace.CurrentCamera.CFrame = CFrame.lookAt(from, seat.Position)
	end
end)

-- The band on the stage
task.spawn(function()
	local info = require(ReplicatedStorage:WaitForChild("Sounds")).lobbyDance
	local tune = Instance.new("Sound")
	tune.Name = "Dance"
	tune.SoundId = info.Clips[1].Asset
	tune.Volume = info.Loud
	tune.Looped = true
	tune.RollOffMode = Enum.RollOffMode.InverseTapered
	tune.RollOffMinDistance = 16
	tune.RollOffMaxDistance = 120
	tune.Parent = workspace.Lobby:WaitForChild("Scenery"):WaitForChild("Stage")
	tune:Play()
end)

-- The last line of every board is your own number
task.spawn(function()
	local scenery = workspace.Lobby:WaitForChild("Scenery")
	for _, kind in { "Nights", "Gold", "Kills" } do
		local mine = scenery:WaitForChild("Board" .. kind):WaitForChild("Paper"):WaitForChild("Face"):WaitForChild("Mine")
		local function write()
			local amount = player:GetAttribute("Record" .. kind)
			mine.Text = amount and `You: {amount} {mine:GetAttribute("Unit")}` or ""
		end
		player:GetAttributeChangedSignal("Record" .. kind):Connect(write)
		write()
	end
end)

local function put(wagon)
	local shift = wagon.Forward * wagon.Rolled
	for _, entry in wagon.Parts do
		entry.Part.CFrame = entry.Home + shift
	end
	for _, entry in wagon.Wheels do
		entry.Part.CFrame = (entry.Home + shift) * CFrame.Angles(0, 0, wagon.Rolled / WHEEL)
	end
end

RunService.PreSimulation:Connect(function(dt)
	local now = os.clock()
	for _, wagon in wagons do
		local leaving = wagon.Model:GetAttribute("State") == "Leaving"
		if leaving and wagon.Rolled < FARTHEST then
			wagon.Speed = math.min(wagon.Speed + dt * 5, FASTEST)
			wagon.Rolled = math.min(wagon.Rolled + wagon.Speed * dt, FARTHEST)
			put(wagon)
		elseif not leaving and wagon.Rolled > 0 then
			wagon.Rolled, wagon.Speed = 0, 0
			put(wagon)
		end
		if wagon.Horse then
			local walking = leaving and wagon.Rolled < FARTHEST
			local step = now * 8 + wagon.Sway
			local lift = walking and math.abs(math.sin(step)) * 0.3 or 0
			local nod = walking and math.sin(step) * 0.035 or math.sin(now * 0.9 + wagon.Sway) * 0.012
			wagon.Horse.Part.CFrame = (wagon.Horse.Home + wagon.Forward * wagon.Rolled + Vector3.new(0, lift, 0)) * CFrame.Angles(nod, 0, 0)
		end
		wagon.Ring.Transparency = wagon.Calls and 0.72 + math.sin(now * 2.4) * 0.1 or 0.9
	end
end)
