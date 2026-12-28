-- The crown during a run: what to do next, a shard that is won, the end of the King. Rules: Crown.luau. Made by Antigravity.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local CrownLook = require(ReplicatedStorage:WaitForChild("CrownLook"))
local RunState = ReplicatedStorage:WaitForChild("RunState")
local CrownRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Crown")

local DARK_BG = Color3.fromRGB(16, 14, 18)
local PILL_GOLD = Color3.fromRGB(245, 204, 92)
local GOLD_COLOR = Color3.fromRGB(255, 214, 120)
local TEXT_CREAM = Color3.fromRGB(232, 220, 196)
local RULE_CORAL = Color3.fromRGB(255, 176, 166)
local FORGE_LOW = Color3.fromRGB(200, 60, 40)
local FORGE_WARN = Color3.fromRGB(255, 92, 80)

local SHARD_IDS = { "Child", "Raid", "Forge", "Bell", "Blood" }

local aimById = {}
if Config.Crown and Config.Crown.List then
	for _, entry in ipairs(Config.Crown.List) do
		aimById[entry.Id] = entry
	end
end
if Config.Crown and Config.Crown.Endless then
	aimById[""] = Config.Crown.Endless
end

local connections = {}
local ownGuis = {}
local renderConn = nil
local syncRenderLoop

local function track(conn)
	table.insert(connections, conn)
	return conn
end

local function make(className, props, parent)
	local inst = Instance.new(className)
	for k, v in pairs(props) do
		inst[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function playTween(inst, duration, props, style, dir)
	local info = TweenInfo.new(duration, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
	local tw = TweenService:Create(inst, info, props)
	tw:Play()
	return tw
end

local function getAimColor(id)
	local color = CrownLook.Colors and CrownLook.Colors[id]
	return color or PILL_GOLD
end

local function getPlayerPos()
	local char = LocalPlayer.Character
	if not char then
		return nil
	end
	local root = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	if root and root:IsA("BasePart") then
		return root.Position
	end
	return nil
end

local function getChestPos()
	local char = LocalPlayer.Character
	if char then
		local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
		if torso and torso:IsA("BasePart") then
			return torso.Position
		end
	end
	local cam = Workspace.CurrentCamera
	if cam then
		return cam.CFrame.Position - Vector3.new(0, 1.5, 0)
	end
	return Vector3.new(0, 3, 0)
end

local function parseShardsSet(raw)
	local owned = {}
	if type(raw) ~= "string" or raw == "" then
		return owned
	end
	for token in string.gmatch(raw, "[^,]+") do
		local trimmed = string.match(token, "^%s*(.-)%s*$")
		if trimmed ~= "" then
			owned[trimmed] = true
		end
	end
	return owned
end

-- Hud roots
local grimwatchHud = PlayerGui:WaitForChild("GrimwatchHud")
local hudRoot = grimwatchHud:WaitForChild("HudRoot")
local topStack = hudRoot:WaitForChild("TopStack")

-- 1. CrownPill
local crownPill = make("Frame", {
	Name = "CrownPill",
	LayoutOrder = -1,
	Size = UDim2.fromOffset(0, 26),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = DARK_BG,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
}, topStack)

make("UICorner", { CornerRadius = UDim.new(0, 13) }, crownPill)
make("UIPadding", {
	PaddingLeft = UDim.new(0, 12),
	PaddingRight = UDim.new(0, 12),
}, crownPill)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 9),
}, crownPill)

local pillDiamond = make("Frame", {
	Name = "Diamond",
	LayoutOrder = 1,
	Size = UDim2.fromOffset(9, 9),
	Rotation = 45,
	BackgroundColor3 = PILL_GOLD,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, crownPill)

local pillLabel = make("TextLabel", {
	Name = "Line",
	LayoutOrder = 2,
	Size = UDim2.fromOffset(0, 26),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	TextSize = 15,
	TextColor3 = PILL_GOLD,
	TextTransparency = 1,
	TextWrapped = false,
	TextTruncate = Enum.TextTruncate.None,
	Text = "",
}, crownPill)

-- 1b. CrownArrow
local arrowGui = make("ScreenGui", {
	Name = "CrownArrow",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 0,
}, PlayerGui)
ownGuis[arrowGui] = true

local arrowHolder = make("Frame", {
	Name = "Holder",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.fromOffset(24, 24),
	BackgroundTransparency = 1,
	Visible = false,
}, arrowGui)

local chevron = make("Frame", {
	Name = "Chevron",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(24, 24),
	BackgroundTransparency = 1,
}, arrowHolder)

for _, barDef in ipairs({
	{ y = 8.5, rot = 45 },
	{ y = 15.5, rot = -45 },
}) do
	local bar = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(12, barDef.y),
		Size = UDim2.fromOffset(11, 3),
		Rotation = barDef.rot,
		BackgroundColor3 = PILL_GOLD,
		BorderSizePixel = 0,
	}, chevron)
	make("UICorner", { CornerRadius = UDim.new(0, 2) }, bar)
end

local arrowDistLabel = make("TextLabel", {
	Name = "Distance",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromOffset(12, 24),
	Size = UDim2.fromOffset(64, 16),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	TextSize = 13,
	TextColor3 = PILL_GOLD,
	TextStrokeTransparency = 0.5,
	TextWrapped = false,
	TextTruncate = Enum.TextTruncate.None,
	Text = "",
}, arrowHolder)

-- Overlay for Begin and Shard HUD
local overlayGui = make("ScreenGui", {
	Name = "CrownOverlay",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 2,
}, PlayerGui)
ownGuis[overlayGui] = true

-- 2. Forge UI
local forgeFrame = make("Frame", {
	Name = "CrownForge",
	LayoutOrder = 2,
	Size = UDim2.fromOffset(250, 30),
	BackgroundColor3 = DARK_BG,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	Visible = false,
}, topStack)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, forgeFrame)

local forgeLabel = make("TextLabel", {
	Name = "Prompt",
	Position = UDim2.fromOffset(12, 3),
	Size = UDim2.new(1, -24, 0, 13),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	TextSize = 12,
	TextColor3 = TEXT_CREAM,
	TextWrapped = false,
	TextTruncate = Enum.TextTruncate.None,
	Text = "Hold the forge",
}, forgeFrame)

local forgeTrack = make("Frame", {
	Name = "Track",
	Position = UDim2.fromOffset(12, 18),
	Size = UDim2.fromOffset(226, 8),
	BackgroundColor3 = Color3.fromRGB(35, 30, 38),
	BackgroundTransparency = 0.3,
	BorderSizePixel = 0,
}, forgeFrame)
make("UICorner", { CornerRadius = UDim.new(0, 4) }, forgeTrack)

local forgeFill = make("Frame", {
	Name = "Fill",
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = FORGE_LOW,
	BorderSizePixel = 0,
}, forgeTrack)
make("UICorner", { CornerRadius = UDim.new(0, 4) }, forgeFill)

-- State tracking
local pillVisible = false
local pillSeq = 0
local pillHideThread = nil
local pillTweens = {}

local beginShowing = false
local beginSeq = 0
local beginContainer = nil
local beginThread = nil

local activeShard = nil
local activeVictory = nil

local displayedHeat = math.clamp(tonumber(RunState:GetAttribute("ForgeHeat")) or 0, 0, 1)

local function cancelTweens(list)
	for _, tw in ipairs(list) do
		tw:Cancel()
	end
	table.clear(list)
end

local function canShowPill()
	if beginShowing or activeVictory then
		return false
	end
	local text = RunState:GetAttribute("CrownText")
	if type(text) ~= "string" or text == "" then
		return false
	end
	local goal = LocalPlayer:GetAttribute("Goal")
	if type(goal) == "string" and goal ~= "" then
		return false
	end
	if LocalPlayer:GetAttribute("Status") ~= "Alive" then
		return false
	end
	local phase = RunState:GetAttribute("Phase")
	if phase ~= "Day" and phase ~= "Night" then
		return false
	end
	local special = RunState:GetAttribute("Special")
	if type(special) == "string" and special ~= "" and phase == "Night" then
		return false
	end
	local hall = RunState:GetAttribute("HallState")
	if hall == "Fight" or hall == "Won" then
		return false
	end
	return true
end

local function fadeOutPill()
	pillVisible = false
	arrowHolder.Visible = false
	syncRenderLoop()
	cancelTweens(pillTweens)
	local seq = pillSeq
	local t1 = playTween(crownPill, 0.25, { BackgroundTransparency = 1 })
	table.insert(pillTweens, t1)
	table.insert(pillTweens, playTween(pillDiamond, 0.25, { BackgroundTransparency = 1 }))
	table.insert(pillTweens, playTween(pillLabel, 0.25, { TextTransparency = 1 }))
	t1.Completed:Connect(function()
		if seq == pillSeq and not pillVisible then
			crownPill.Visible = false
		end
	end)
end

local function hidePill()
	if pillHideThread then
		task.cancel(pillHideThread)
		pillHideThread = nil
	end
	if not pillVisible and not crownPill.Visible then
		return
	end
	pillSeq += 1
	fadeOutPill()
end

local function showPill()
	if not canShowPill() then
		hidePill()
		return
	end
	pillSeq += 1
	local seq = pillSeq
	if pillHideThread then
		task.cancel(pillHideThread)
		pillHideThread = nil
	end
	cancelTweens(pillTweens)

	pillLabel.Text = RunState:GetAttribute("CrownText") or ""
	pillDiamond.BackgroundColor3 = getAimColor(RunState:GetAttribute("CrownAim") or "")

	if not crownPill.Visible then
		crownPill.BackgroundTransparency = 1
		pillDiamond.BackgroundTransparency = 1
		pillLabel.TextTransparency = 1
		crownPill.Visible = true
	end

	table.insert(pillTweens, playTween(crownPill, 0.25, { BackgroundTransparency = 0.35 }))
	table.insert(pillTweens, playTween(pillDiamond, 0.25, { BackgroundTransparency = 0 }))
	table.insert(pillTweens, playTween(pillLabel, 0.25, { TextTransparency = 0 }))

	pillVisible = true
	syncRenderLoop()

	pillHideThread = task.delay(11, function()
		pillHideThread = nil
		if seq == pillSeq and pillVisible then
			fadeOutPill()
		end
	end)
end

local function isArrowNeeded()
	if not pillVisible or activeVictory then
		return false
	end
	if LocalPlayer:GetAttribute("Below") == true then
		return false
	end
	return type(RunState:GetAttribute("CrownX")) == "number" and type(RunState:GetAttribute("CrownZ")) == "number"
end

local function isForgeActive()
	if activeVictory then
		return false
	end
	if RunState:GetAttribute("ForgeState") ~= "Burning" then
		return false
	end
	if (RunState:GetAttribute("HallState") or "") ~= "" then
		return false
	end
	return type(RunState:GetAttribute("ForgeX")) == "number" and type(RunState:GetAttribute("ForgeZ")) == "number"
end

-- Arrow step
local function stepArrow()
	if not isArrowNeeded() then
		arrowHolder.Visible = false
		return
	end
	local cx = RunState:GetAttribute("CrownX")
	local cz = RunState:GetAttribute("CrownZ")
	local pos = getPlayerPos()
	local cam = Workspace.CurrentCamera
	if not pos or not cam then
		arrowHolder.Visible = false
		return
	end

	local dxWorld = cx - pos.X
	local dzWorld = cz - pos.Z
	local dist = math.sqrt(dxWorld * dxWorld + dzWorld * dzWorld)
	if dist <= 45 then
		arrowHolder.Visible = false
		return
	end

	local target = Vector3.new(cx, 12, cz)
	local vp, inFront = cam:WorldToViewportPoint(target)
	local view = cam.ViewportSize
	local midX = view.X * 0.5
	local midY = view.Y * 0.5
	local rx = view.X * 0.38
	local ry = view.Y * 0.30

	local topBottom = topStack.AbsolutePosition.Y + topStack.AbsoluteSize.Y
	if not grimwatchHud.IgnoreGuiInset then
		local topInset = GuiService:GetGuiInset()
		topBottom += topInset.Y
	end
	local minY = topBottom + 12
	local maxY = math.max(minY, view.Y * 0.68 - 26)

	local px, py, rotDeg
	local insideEllipse = false
	if inFront and rx > 1 and ry > 1 then
		local nx = (vp.X - midX) / rx
		local ny = (vp.Y - midY) / ry
		if nx * nx + ny * ny <= 1 then
			insideEllipse = true
		end
	end

	if insideEllipse then
		px = math.clamp(vp.X, 24, view.X - 24)
		py = math.clamp(vp.Y, minY, maxY)
		rotDeg = 90
	else
		local rel = cam.CFrame:PointToObjectSpace(target)
		local sx = rel.X
		local sy = -rel.Y
		if math.abs(sx) < 1e-4 and math.abs(sy) < 1e-4 then
			sy = 1
		end
		local denom = math.sqrt((sx / rx) * (sx / rx) + (sy / ry) * (sy / ry))
		local scale = if denom > 1e-5 then 1 / denom else 1
		px = math.clamp(midX + sx * scale, 24, view.X - 24)
		py = math.clamp(midY + sy * scale, minY, maxY)
		rotDeg = math.deg(math.atan2(sy, sx))
	end

	arrowHolder.Position = UDim2.fromOffset(px, py)
	chevron.Rotation = rotDeg
	arrowDistLabel.Text = tostring(math.floor(dist + 0.5))
	arrowHolder.Visible = true
end

-- Forge step
local function stepForge(dt, now)
	if not isForgeActive() then
		forgeFrame.Visible = false
		return
	end
	local pos = getPlayerPos()
	if not pos then
		forgeFrame.Visible = false
		return
	end
	local fx = RunState:GetAttribute("ForgeX")
	local fz = RunState:GetAttribute("ForgeZ")
	local dx = fx - pos.X
	local dz = fz - pos.Z
	if dx * dx + dz * dz > 95 * 95 then
		forgeFrame.Visible = false
		return
	end

	forgeFrame.Visible = true
	local targetHeat = math.clamp(tonumber(RunState:GetAttribute("ForgeHeat")) or 0, 0, 1)
	displayedHeat += (targetHeat - displayedHeat) * math.min(dt * 12, 1)
	forgeFill.Size = UDim2.fromScale(displayedHeat, 1)
	forgeFill.BackgroundColor3 = FORGE_LOW:Lerp(GOLD_COLOR, displayedHeat)

	if RunState:GetAttribute("ForgeHeld") == false then
		forgeLabel.Text = "The fire dies! Go back to the forge"
		forgeLabel.TextColor3 = FORGE_WARN
		forgeLabel.TextTransparency = 0.275 * (1 - math.cos(now * 6))
	else
		forgeLabel.Text = "Hold the forge"
		forgeLabel.TextColor3 = TEXT_CREAM
		forgeLabel.TextTransparency = 0
	end
end

-- 1c. Begin title
local function clearBegin()
	if beginThread then
		if beginThread ~= coroutine.running() then
			task.cancel(beginThread)
		end
		beginThread = nil
	end
	if beginContainer then
		beginContainer:Destroy()
		beginContainer = nil
	end
	beginShowing = false
end

local function handleBegin(data)
	clearBegin()
	beginSeq += 1
	local seq = beginSeq
	beginShowing = true
	hidePill()

	local id = (data and data.Id) or ""
	local fallback = aimById[id]
	local nameText = (data and data.Name) or (fallback and fallback.Name) or ""
	local taskText = (data and data.Task) or (fallback and fallback.Task) or ""
	local ruleText = data and data.Rule

	local holder = make("Frame", {
		Name = "BeginTitle",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.16),
		Size = UDim2.new(0.85, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, overlayGui)
	beginContainer = holder

	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, holder)

	local labels = {}
	local titleLabel = make("TextLabel", {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundTransparency = 1,
		Font = Enum.Font.Fondamento,
		TextSize = 34,
		TextColor3 = getAimColor(id),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.None,
		Text = nameText,
	}, holder)
	table.insert(labels, titleLabel)

	local taskLabel = make("TextLabel", {
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 16,
		TextColor3 = TEXT_CREAM,
		TextTransparency = 1,
		TextStrokeTransparency = 1,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.None,
		Text = taskText,
	}, holder)
	table.insert(labels, taskLabel)

	if type(ruleText) == "string" and ruleText ~= "" then
		local ruleLabel = make("TextLabel", {
			LayoutOrder = 3,
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium,
			TextSize = 14,
			TextColor3 = RULE_CORAL,
			TextTransparency = 1,
			TextStrokeTransparency = 1,
			TextWrapped = false,
			TextTruncate = Enum.TextTruncate.None,
			Text = ruleText,
		}, holder)
		table.insert(labels, ruleLabel)
	end

	for _, lbl in ipairs(labels) do
		playTween(lbl, 0.35, { TextTransparency = 0, TextStrokeTransparency = 0.6 })
	end

	beginThread = task.spawn(function()
		task.wait(4.15)
		if seq ~= beginSeq then
			return
		end
		for _, lbl in ipairs(labels) do
			playTween(lbl, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
		end
		task.wait(0.85)
		if seq ~= beginSeq then
			return
		end
		clearBegin()
		if canShowPill() then
			showPill()
		end
	end)
end

-- 3. Shard won
local function cleanupShard()
	if not activeShard then
		return
	end
	local s = activeShard
	activeShard = nil
	if s.shardModel then
		s.shardModel:Destroy()
	end
	for _, inst in ipairs(s.cleanupList) do
		if inst.Parent then
			inst:Destroy()
		end
	end
	if s.uiHolder then
		s.uiHolder:Destroy()
	end
	syncRenderLoop()
end

local function spawnSparks(origin, color, cleanupList)
	local sparks = {}
	for i = 1, 24 do
		local theta = (i / 24) * math.pi * 2 + (math.random() - 0.5) * 0.4
		local phi = (math.random() - 0.25) * math.pi * 0.8
		local speed = 6 + math.random() * 10
		local dir = Vector3.new(
			math.cos(theta) * math.cos(phi),
			math.sin(phi) + 0.35,
			math.sin(theta) * math.cos(phi)
		).Unit
		local p = make("Part", {
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Material = Enum.Material.Neon,
			Color = color,
			Size = Vector3.new(0.22, 0.22, 0.22),
			CFrame = CFrame.new(origin),
		}, Workspace)
		table.insert(cleanupList, p)
		table.insert(sparks, {
			part = p,
			pos = origin,
			vel = dir * speed,
		})
	end
	return sparks
end

local function stepShard(dt)
	local s = activeShard
	if not s then
		return
	end
	s.elapsed += dt
	local t = s.elapsed

	-- 3D shard flight
	if s.shardModel then
		if t < 1.4 then
			local u = t / 1.4
			local rise = 7 * (1 - (1 - u) * (1 - u))
			local pos = s.startPos + Vector3.new(0, rise, 0)
			s.shardModel:PivotTo(CFrame.new(pos) * CFrame.Angles(0, t * 3.5, 0))
		elseif t < 2.5 then
			local u = (t - 1.4) / 1.1
			local ease = u * u
			local p0 = s.startPos + Vector3.new(0, 7, 0)
			local p2 = getChestPos()
			local p1 = (p0 + p2) * 0.5 + Vector3.new(0, 5, 0)
			local inv = 1 - ease
			local pos = p0 * (inv * inv) + p1 * (2 * inv * ease) + p2 * (ease * ease)
			s.shardModel:PivotTo(CFrame.new(pos) * CFrame.Angles(0, t * 5, 0))
		else
			local arrivalPos = getChestPos()
			s.shardModel:Destroy()
			s.shardModel = nil
			s.sparks = spawnSparks(arrivalPos, s.color, s.cleanupList)
			s.sparksElapsed = 0

			-- Fill and bounce the newly earned diamond
			if s.targetSlot and s.isNew then
				s.targetSlot.fill.BackgroundTransparency = 0
				playTween(s.targetSlot.box, 0.14, { Size = UDim2.fromOffset(25, 25) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				task.delay(0.14, function()
					if activeShard == s and s.targetSlot and s.targetSlot.box.Parent then
						playTween(s.targetSlot.box, 0.18, { Size = UDim2.fromOffset(18, 18) })
					end
				end)
			elseif s.targetSlot then
				playTween(s.targetSlot.box, 0.14, { Size = UDim2.fromOffset(22, 22) })
				task.delay(0.14, function()
					if activeShard == s and s.targetSlot and s.targetSlot.box.Parent then
						playTween(s.targetSlot.box, 0.18, { Size = UDim2.fromOffset(18, 18) })
					end
				end)
			end
		end
	end

	-- Spark burst
	if s.sparks then
		s.sparksElapsed += dt
		local su = math.clamp(s.sparksElapsed / 0.65, 0, 1)
		local sz = 0.22 * (1 - su)
		for _, sp in ipairs(s.sparks) do
			if sp.part.Parent then
				if su >= 1 then
					sp.part:Destroy()
				else
					sp.vel += Vector3.new(0, -14 * dt, 0)
					sp.pos += sp.vel * dt
					sp.part.Size = Vector3.new(sz, sz, sz)
					sp.part.Transparency = su
					sp.part.CFrame = CFrame.new(sp.pos)
				end
			end
		end
		if su >= 1 then
			s.sparks = nil
		end
	end

	-- Fade out UI after 5 s
	if t >= 4.5 and not s.fadingOut then
		s.fadingOut = true
		for _, slot in ipairs(s.slots) do
			playTween(slot.fill, 0.5, { BackgroundTransparency = 1 })
			playTween(slot.stroke, 0.5, { Transparency = 1 })
		end
		for _, lbl in ipairs(s.textLabels) do
			playTween(lbl, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
		end
	end

	if t >= 5.0 and not s.sparks then
		cleanupShard()
	end
end

local function handleShard(data)
	cleanupShard()
	if not data or not data.Id then
		return
	end

	local id = data.Id
	local color = getAimColor(id)
	local isNew = data.New == true
	local count = tonumber(data.Count) or 0
	local cleanupList = {}

	local cam = Workspace.CurrentCamera
	local downedOrBelow = LocalPlayer:GetAttribute("Status") == "Downed" or LocalPlayer:GetAttribute("Below") == true
	local startPos
	if downedOrBelow or typeof(data.At) ~= "Vector3" then
		if cam then
			startPos = cam.CFrame.Position + cam.CFrame.LookVector * 6
		else
			startPos = getChestPos() + Vector3.new(0, 2, 0)
		end
	else
		startPos = data.At
	end

	local shardModel = CrownLook.shard(id, 1.4)
	shardModel:PivotTo(CFrame.new(startPos))
	shardModel.Parent = Workspace

	-- 0.4 s flash
	local flashPart = make("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Transparency = 1,
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(startPos),
	}, Workspace)
	table.insert(cleanupList, flashPart)

	local flashLight = make("PointLight", {
		Color = color,
		Range = 26,
		Brightness = 6,
	}, flashPart)
	local flashTw = playTween(flashLight, 0.4, { Brightness = 0 })
	flashTw.Completed:Connect(function()
		if flashPart.Parent then
			flashPart:Destroy()
		end
	end)

	-- 120 high Neon beam fading over 3 s
	local beam = make("Part", {
		Shape = Enum.PartType.Cylinder,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
		Color = color,
		Transparency = 0.2,
		Size = Vector3.new(120, 0.9, 0.9),
		CFrame = CFrame.new(startPos + Vector3.new(0, 60, 0)) * CFrame.Angles(0, 0, math.rad(90)),
	}, Workspace)
	table.insert(cleanupList, beam)
	local beamTw = playTween(beam, 3, { Transparency = 1 })
	beamTw.Completed:Connect(function()
		if beam.Parent then
			beam:Destroy()
		end
	end)

	-- Upper-third UI
	local owned = parseShardsSet(LocalPlayer:GetAttribute("Shards"))
	if not isNew then
		owned[id] = true
	end

	local uiHolder = make("Frame", {
		Name = "ShardWon",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.28), -- under the messages at the top
		Size = UDim2.new(0.85, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, overlayGui)

	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 12),
	}, uiHolder)

	local row = make("Frame", {
		LayoutOrder = 1,
		Size = UDim2.fromOffset(0, 28),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
	}, uiHolder)

	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 14),
	}, row)

	local slots = {}
	local targetSlot = nil
	for idx, shardId in ipairs(SHARD_IDS) do
		local c = getAimColor(shardId)
		local slotWrap = make("Frame", {
			LayoutOrder = idx,
			Size = UDim2.fromOffset(18, 18),
			BackgroundTransparency = 1,
		}, row)
		local box = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(18, 18),
			Rotation = 45,
			BackgroundColor3 = c,
			BackgroundTransparency = if (owned[shardId] and not (isNew and shardId == id)) then 0 else 1,
			BorderSizePixel = 0,
		}, slotWrap)
		local stroke = make("UIStroke", {
			Color = c,
			Thickness = 2,
			Transparency = 1,
		}, box)
		playTween(stroke, 0.3, { Transparency = 0 })

		local slotInfo = { id = shardId, box = box, fill = box, stroke = stroke }
		table.insert(slots, slotInfo)
		if shardId == id then
			targetSlot = slotInfo
		end
	end

	local aimEntry = aimById[id]
	local shardName = (aimEntry and aimEntry.Name) or ""
	local subText
	if count == 5 then
		subText = "All five! The King's Gate waits for you"
	elseif not isNew then
		subText = "You had this one already"
	else
		subText = "It is yours for good"
	end

	local nameLabel = make("TextLabel", {
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundTransparency = 1,
		Font = Enum.Font.Fondamento,
		TextSize = 28,
		TextColor3 = color,
		TextTransparency = 1,
		TextStrokeTransparency = 1,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.None,
		Text = shardName,
	}, uiHolder)

	local subLabel = make("TextLabel", {
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 15,
		TextColor3 = TEXT_CREAM,
		TextTransparency = 1,
		TextStrokeTransparency = 1,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.None,
		Text = subText,
	}, uiHolder)

	playTween(nameLabel, 0.3, { TextTransparency = 0, TextStrokeTransparency = 0.6 })
	playTween(subLabel, 0.3, { TextTransparency = 0, TextStrokeTransparency = 0.6 })

	activeShard = {
		elapsed = 0,
		startPos = startPos,
		color = color,
		isNew = isNew,
		shardModel = shardModel,
		cleanupList = cleanupList,
		uiHolder = uiHolder,
		slots = slots,
		targetSlot = targetSlot,
		textLabels = { nameLabel, subLabel },
		sparks = nil,
		sparksElapsed = 0,
		fadingOut = false,
	}
	syncRenderLoop()
end

-- 4. Victory cutscene
local function cleanupVictory()
	if not activeVictory then
		return
	end
	local v = activeVictory
	activeVictory = nil
	if v.cleaned then
		return
	end
	v.cleaned = true

	if v.failsafeThread and v.failsafeThread ~= coroutine.running() then
		task.cancel(v.failsafeThread)
	end
	if v.charConn then
		v.charConn:Disconnect()
	end
	if v.atCardConn then
		v.atCardConn:Disconnect()
	end

	local cam = Workspace.CurrentCamera
	if cam then
		cam.CameraType = v.origCameraType
		if v.origCameraSubject and v.origCameraSubject.Parent then
			cam.CameraSubject = v.origCameraSubject
		else
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				cam.CameraSubject = hum
			end
		end
	end

	for _, gui in ipairs(v.hiddenGuis) do
		if gui and gui.Parent then
			gui.Enabled = true
		end
	end

	if v.fxFolder and v.fxFolder.Parent then
		v.fxFolder:Destroy()
	end
	if v.gui and v.gui.Parent then
		v.gui:Destroy()
	end
	syncRenderLoop()
end

local function releaseVictoryWorldAndUi(v)
	if v.worldReleased then
		return
	end
	v.worldReleased = true

	local cam = Workspace.CurrentCamera
	if cam then
		cam.CameraType = v.origCameraType
		if v.origCameraSubject and v.origCameraSubject.Parent then
			cam.CameraSubject = v.origCameraSubject
		else
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				cam.CameraSubject = hum
			end
		end
	end

	for _, gui in ipairs(v.hiddenGuis) do
		if gui and gui.Parent then
			gui.Enabled = true
		end
	end
	table.clear(v.hiddenGuis)

	if v.topBar then
		v.topBar.Visible = false
	end
	if v.botBar then
		v.botBar.Visible = false
	end
	if v.textHolder then
		v.textHolder.Visible = false
	end
	if v.fxFolder and v.fxFolder.Parent then
		v.fxFolder:Destroy()
	end
end

local function buildVictoryRaycastParams(fxFolder)
	local exclude = { fxFolder }
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(exclude, plr.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	return params
end

local function recolorModelGold(model)
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Color = GOLD_COLOR
		elseif desc:IsA("Light") then
			desc.Color = GOLD_COLOR
		end
	end
end

local function stepVictory(dt)
	local v = activeVictory
	if not v then
		return
	end
	local ok = pcall(function()
		v.elapsed += dt
		local t = v.elapsed

		-- Camera orbit and wall clamp until black curtain holds
		if not v.worldReleased then
			local cam = Workspace.CurrentCamera
			if cam then
				local at = v.at
				local angle = v.startAngle + math.rad(110) * math.clamp(t / v.duration, 0, 1)
				local wantedPos = at + Vector3.new(math.cos(angle) * 17, 5, math.sin(angle) * 17)
				local dir = wantedPos - at
				local hit = Workspace:Raycast(at, dir, v.rayParams)
				local safePos = wantedPos
				if hit then
					local clampedDist = math.max(hit.Distance - 1, 1)
					safePos = at + dir.Unit * clampedDist
				end
				local orbitCF = CFrame.lookAt(safePos, at)

				if t < 1.5 then
					local u = t / 1.5
					local smooth = u * u * (3 - 2 * u)
					local blended = v.startCamCF:Lerp(orbitCF, smooth)
					local bDir = blended.Position - at
					if bDir.Magnitude > 0.1 then
						local bHit = Workspace:Raycast(at, bDir, v.rayParams)
						if bHit then
							local bPos = at + bDir.Unit * math.max(bHit.Distance - 1, 1)
							blended = CFrame.lookAt(bPos, at)
						end
					end
					cam.CFrame = blended
				else
					cam.CFrame = orbitCF
				end
			end

			-- Five shards rising, orbiting, and snapping
			for i, entry in ipairs(v.shards) do
				if not entry.snapped then
					local snapTime = 4.2 + (i - 1) * 0.25
					if t >= snapTime then
						entry.snapped = true
						local targetCF = CFrame.new(v.at) * (v.places[entry.id] or CFrame.new())
						entry.model:PivotTo(targetCF)

						local fPart = make("Part", {
							Anchored = true,
							CanCollide = false,
							CanQuery = false,
							CanTouch = false,
							CastShadow = false,
							Transparency = 1,
							Size = Vector3.new(1, 1, 1),
							CFrame = targetCF,
						}, v.fxFolder)
						local fLight = make("PointLight", {
							Color = getAimColor(entry.id),
							Range = 14,
							Brightness = 4,
						}, fPart)
						local tw = playTween(fLight, 0.35, { Brightness = 0 })
						tw.Completed:Connect(function()
							if fPart.Parent then
								fPart:Destroy()
							end
						end)
					else
						local u = math.clamp(t / snapTime, 0, 1)
						local riseU = math.clamp(t / 1.5, 0, 1)
						local y = v.at.Y - 4 + 4.5 * (1 - (1 - riseU) * (1 - riseU))
						local r = 9 * (1 - u ^ 1.5) + 2.2 * (u ^ 1.5)
						local ang = (i - 1) * (math.pi * 2 / 5) + 1.2 * t + 1.6 * t * u
						local pos = Vector3.new(
							v.at.X + math.cos(ang) * r,
							y,
							v.at.Z + math.sin(ang) * r
						)
						entry.model:PivotTo(CFrame.new(pos) * CFrame.Angles(0, ang + t * 2, 0))
					end
				end
			end

			-- 6.0 s climax
			if t >= 6.0 and not v.climaxDone then
				v.climaxDone = true
				v.flashFrame.BackgroundTransparency = 0.35
				playTween(v.flashFrame, 0.55, { BackgroundTransparency = 1 })

				for _, entry in ipairs(v.shards) do
					recolorModelGold(entry.model)
				end

				-- Warm light filling the hall
				local hallLightPart = make("Part", {
					Anchored = true,
					CanCollide = false,
					CanQuery = false,
					CanTouch = false,
					CastShadow = false,
					Transparency = 1,
					Size = Vector3.new(1, 1, 1),
					CFrame = CFrame.new(v.at),
				}, v.fxFolder)
				local hallLight = make("PointLight", {
					Color = GOLD_COLOR,
					Range = 60,
					Brightness = 0,
				}, hallLightPart)
				playTween(hallLight, 1.0, { Brightness = 4 })

				-- Expanding ring of light over the floor
				v.ringElapsed = 0
				v.ringSegments = {}
				for idx = 1, 24 do
					local seg = make("Part", {
						Anchored = true,
						CanCollide = false,
						CanQuery = false,
						CanTouch = false,
						CastShadow = false,
						Material = Enum.Material.Neon,
						Color = GOLD_COLOR,
						Transparency = 0.1,
						Size = Vector3.new(0.6, 0.18, 0.35),
					}, v.fxFolder)
					v.ringSegments[idx] = seg
				end

				-- Slow golden motes
				v.motes = {}
				for _ = 1, 28 do
					local ang = math.random() * math.pi * 2
					local rad = 1 + math.random() * 14
					local startMote = Vector3.new(
						v.at.X + math.cos(ang) * rad,
						v.floorY + 0.3 + math.random() * 3,
						v.at.Z + math.sin(ang) * rad
					)
					local motePart = make("Part", {
						Anchored = true,
						CanCollide = false,
						CanQuery = false,
						CanTouch = false,
						CastShadow = false,
						Material = Enum.Material.Neon,
						Color = GOLD_COLOR,
						Transparency = 0.15,
						Size = Vector3.new(0.14, 0.14, 0.14),
						CFrame = CFrame.new(startMote),
					}, v.fxFolder)
					table.insert(v.motes, {
						part = motePart,
						baseX = startMote.X,
						baseZ = startMote.Z,
						y = startMote.Y,
						vy = 0.7 + math.random() * 0.9,
						phase = math.random() * math.pi * 2,
					})
				end
			end

			-- Update floor light ring
			if v.ringSegments then
				v.ringElapsed += dt
				local ru = math.clamp(v.ringElapsed / 1.6, 0, 1)
				local radius = 1 + 34 * (1 - (1 - ru) * (1 - ru))
				local segLen = (2 * math.pi * radius) / 24 + 0.15
				for idx, seg in ipairs(v.ringSegments) do
					if seg.Parent then
						if ru >= 1 then
							seg:Destroy()
						else
							local ang = (idx / 24) * math.pi * 2
							local pos = Vector3.new(
								v.at.X + math.cos(ang) * radius,
								v.floorY + 0.1,
								v.at.Z + math.sin(ang) * radius
							)
							seg.Size = Vector3.new(segLen, 0.18, 0.35)
							seg.Transparency = 0.1 + 0.9 * ru
							seg.CFrame = CFrame.lookAt(pos, Vector3.new(v.at.X, v.floorY + 0.1, v.at.Z)) * CFrame.Angles(0, math.pi * 0.5, 0)
						end
					end
				end
				if ru >= 1 then
					v.ringSegments = nil
				end
			end

			-- Update golden motes
			if v.motes then
				for _, m in ipairs(v.motes) do
					if m.part.Parent then
						m.y += m.vy * dt
						local sx = math.sin(t * 1.1 + m.phase) * 0.45
						local sz = math.cos(t * 0.9 + m.phase) * 0.45
						m.part.CFrame = CFrame.new(m.baseX + sx, m.y, m.baseZ + sz)
					end
				end
			end

			-- 6.4 s lower-third text
			if t >= 6.4 and not v.textShown then
				v.textShown = true
				playTween(v.titleLabel, 0.5, { TextTransparency = 0, TextStrokeTransparency = 0.55 })
				playTween(v.subLabel, 0.5, { TextTransparency = 0, TextStrokeTransparency = 0.55 })
			end

			-- Begin fade to black at end of Victory
			if t >= v.fadeToBlackAt and not v.fadingToBlack then
				v.fadingToBlack = true
				local tw = playTween(v.fadeFrame, 0.8, { BackgroundTransparency = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				tw.Completed:Connect(function()
					if activeVictory ~= v or v.cleaned then
						return
					end
					v.blackReachedAt = v.elapsed
					releaseVictoryWorldAndUi(v)
				end)
			end
		elseif not v.fadingBackIn then
			-- Hold black for 1.2 s or until AtCard becomes true
			if LocalPlayer:GetAttribute("AtCard") == true or (v.blackReachedAt and (t - v.blackReachedAt) >= 1.2) then
				v.fadingBackIn = true
				local tw = playTween(v.fadeFrame, 0.6, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
				tw.Completed:Connect(function()
					if activeVictory == v then
						cleanupVictory()
					end
				end)
			end
		end
	end)
	if not ok then
		cleanupVictory()
	end
end

local function handleVictory(data)
	cleanupVictory()
	clearBegin()
	cleanupShard()
	hidePill()
	forgeFrame.Visible = false

	local at = (data and typeof(data.At) == "Vector3" and data.At) or Vector3.new(0, 5, 0)
	local duration = math.max(tonumber(data and data.Seconds) or 11, 1.5)

	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end

	local origCameraType = cam.CameraType
	local origCameraSubject = cam.CameraSubject
	local startCamCF = cam.CFrame
	cam.CameraType = Enum.CameraType.Scriptable

	local offset0 = Vector3.new(startCamCF.Position.X - at.X, 0, startCamCF.Position.Z - at.Z)
	local startAngle = if offset0.Magnitude > 0.1 then math.atan2(offset0.Z, offset0.X) else 0
	if data and typeof(data.Front) == "Vector3" then -- stays in front of the throne
		startAngle = math.atan2(data.Front.Z, data.Front.X) - math.rad(55)
	end

	-- Hide other enabled ScreenGuis
	local hiddenGuis = {}
	for _, child in ipairs(PlayerGui:GetChildren()) do
		if child:IsA("ScreenGui") and not ownGuis[child] and child.Enabled then
			child.Enabled = false
			table.insert(hiddenGuis, child)
		end
	end

	-- Victory ScreenGui
	local vGui = make("ScreenGui", {
		Name = "CrownVictory",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 10,
	}, PlayerGui)
	ownGuis[vGui] = true

	local topBar = make("Frame", {
		Name = "LetterboxTop",
		Position = UDim2.new(0, 0, -0.09, 0),
		Size = UDim2.new(1, 0, 0.09, 0),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		ZIndex = 5,
	}, vGui)

	local botBar = make("Frame", {
		Name = "LetterboxBottom",
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0.09, 0),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		ZIndex = 5,
	}, vGui)

	playTween(topBar, 0.5, { Position = UDim2.new(0, 0, 0, 0) })
	playTween(botBar, 0.5, { Position = UDim2.new(0, 0, 0.91, 0) })

	local textHolder = make("Frame", {
		Name = "VictoryText",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.77),
		Size = UDim2.new(0.9, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, vGui)

	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, textHolder)

	local titleLabel = make("TextLabel", {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
		Font = Enum.Font.Fondamento,
		TextSize = 40,
		TextColor3 = GOLD_COLOR,
		TextTransparency = 1,
		TextStrokeTransparency = 1,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.None,
		Text = "The crown is whole",
		ZIndex = 6,
	}, textHolder)

	local subLabel = make("TextLabel", {
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 17,
		TextColor3 = TEXT_CREAM,
		TextTransparency = 1,
		TextStrokeTransparency = 1,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.None,
		Text = "The Hollow King has fallen",
		ZIndex = 6,
	}, textHolder)

	local flashFrame = make("Frame", {
		Name = "Flash",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(255, 244, 200),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 12,
	}, vGui)

	local fadeFrame = make("Frame", {
		Name = "Fade",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 20,
	}, vGui)

	-- 3D crown ring and five shards
	local fxFolder = make("Folder", { Name = "CrownVictoryFX" }, Workspace)
	local lamp = make("Part", { -- the hall is dark
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = Vector3.one,
		CFrame = CFrame.new(at + Vector3.new(0, 7, 0) + (data and typeof(data.Front) == "Vector3" and data.Front * 7 or Vector3.zero)),
	}, fxFolder)
	make("PointLight", { Color = Color3.fromRGB(255, 226, 180), Range = 34, Brightness = 1.6, Shadows = false }, lamp)
	local rayParams = buildVictoryRaycastParams(fxFolder)

	local floorHit = Workspace:Raycast(at, Vector3.new(0, -30, 0), rayParams)
	local floorY = if floorHit then floorHit.Position.Y else at.Y - 4

	local ringModel = CrownLook.ring(1.5)
	ringModel:PivotTo(CFrame.new(at))
	ringModel.Parent = fxFolder

	local places = CrownLook.places(1.5) or {}
	local shards = {}
	for i, id in ipairs(SHARD_IDS) do
		local sm = CrownLook.shard(id, 1.5)
		local ang = (i - 1) * (math.pi * 2 / 5)
		sm:PivotTo(CFrame.new(at.X + math.cos(ang) * 9, at.Y - 4, at.Z + math.sin(ang) * 9))
		sm.Parent = fxFolder
		table.insert(shards, {
			id = id,
			model = sm,
			snapped = false,
		})
	end

	local vState = {
		elapsed = 0,
		duration = duration,
		fadeToBlackAt = math.max(duration - 0.8, 0.1),
		at = at,
		floorY = floorY,
		startCamCF = startCamCF,
		startAngle = startAngle,
		origCameraType = origCameraType,
		origCameraSubject = origCameraSubject,
		hiddenGuis = hiddenGuis,
		gui = vGui,
		topBar = topBar,
		botBar = botBar,
		textHolder = textHolder,
		titleLabel = titleLabel,
		subLabel = subLabel,
		flashFrame = flashFrame,
		fadeFrame = fadeFrame,
		fxFolder = fxFolder,
		rayParams = rayParams,
		places = places,
		shards = shards,
		cleaned = false,
		worldReleased = false,
		climaxDone = false,
		textShown = false,
		fadingToBlack = false,
		fadingBackIn = false,
	}

	vState.charConn = LocalPlayer.CharacterAdded:Connect(function()
		if activeVictory == vState then
			cleanupVictory()
		end
	end)

	vState.atCardConn = LocalPlayer:GetAttributeChangedSignal("AtCard"):Connect(function()
		if activeVictory == vState and vState.worldReleased and not vState.fadingBackIn and LocalPlayer:GetAttribute("AtCard") == true then
			vState.fadingBackIn = true
			local tw = playTween(vState.fadeFrame, 0.6, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
			tw.Completed:Connect(function()
				if activeVictory == vState then
					cleanupVictory()
				end
			end)
		end
	end)

	vState.failsafeThread = task.delay(duration + 3.5, function()
		if activeVictory == vState then
			cleanupVictory()
		end
	end)

	activeVictory = vState
	syncRenderLoop()
end

-- Single RenderStepped loop
local function onRenderStep(dt)
	local now = Workspace:GetServerTimeNow()
	stepArrow()
	stepForge(dt, now)
	stepShard(dt)
	stepVictory(dt)
end

syncRenderLoop = function()
	local need = isArrowNeeded() or isForgeActive() or activeShard ~= nil or activeVictory ~= nil
	if need and not renderConn then
		renderConn = RunService.RenderStepped:Connect(onRenderStep)
	elseif not need and renderConn then
		renderConn:Disconnect()
		renderConn = nil
	end
end

-- Attribute listeners
local lastCrownText = RunState:GetAttribute("CrownText") or ""
local lastCrownBeat = tonumber(RunState:GetAttribute("CrownBeat")) or 0
local lastGoal = LocalPlayer:GetAttribute("Goal") or ""

track(RunState:GetAttributeChangedSignal("CrownText"):Connect(function()
	local newText = RunState:GetAttribute("CrownText")
	if type(newText) ~= "string" then
		newText = ""
	end
	if newText ~= "" and newText ~= lastCrownText then
		lastCrownText = newText
		showPill()
	else
		lastCrownText = newText
		if newText == "" then
			hidePill()
		end
	end
end))

track(RunState:GetAttributeChangedSignal("CrownBeat"):Connect(function()
	local newBeat = tonumber(RunState:GetAttribute("CrownBeat")) or 0
	if newBeat > lastCrownBeat then
		lastCrownBeat = newBeat
		showPill()
	else
		lastCrownBeat = newBeat
	end
end))

track(RunState:GetAttributeChangedSignal("CrownAim"):Connect(function()
	pillDiamond.BackgroundColor3 = getAimColor(RunState:GetAttribute("CrownAim") or "")
end))

local function onGateAttributeChanged()
	if not canShowPill() then
		hidePill()
	end
end

track(LocalPlayer:GetAttributeChangedSignal("Goal"):Connect(function()
	local newGoal = LocalPlayer:GetAttribute("Goal") or ""
	if newGoal ~= "" then
		hidePill()
	elseif lastGoal ~= "" and newGoal == "" then
		showPill()
	end
	lastGoal = newGoal
end))

track(LocalPlayer:GetAttributeChangedSignal("Status"):Connect(onGateAttributeChanged))
track(RunState:GetAttributeChangedSignal("Phase"):Connect(onGateAttributeChanged))
track(RunState:GetAttributeChangedSignal("Special"):Connect(onGateAttributeChanged))
track(RunState:GetAttributeChangedSignal("HallState"):Connect(function()
	onGateAttributeChanged()
	syncRenderLoop()
end))

track(RunState:GetAttributeChangedSignal("CrownX"):Connect(syncRenderLoop))
track(RunState:GetAttributeChangedSignal("CrownZ"):Connect(syncRenderLoop))
track(LocalPlayer:GetAttributeChangedSignal("Below"):Connect(syncRenderLoop))
track(RunState:GetAttributeChangedSignal("ForgeState"):Connect(syncRenderLoop))
track(RunState:GetAttributeChangedSignal("ForgeX"):Connect(syncRenderLoop))
track(RunState:GetAttributeChangedSignal("ForgeZ"):Connect(syncRenderLoop))

track(CrownRemote.OnClientEvent:Connect(function(name, data)
	if name == "Begin" then
		handleBegin(data)
	elseif name == "Shard" then
		handleShard(data)
	elseif name == "Victory" then
		handleVictory(data)
	end
end))

track(script.Destroying:Connect(function()
	hidePill()
	clearBegin()
	cleanupShard()
	cleanupVictory()
	if renderConn then
		renderConn:Disconnect()
		renderConn = nil
	end
	for _, conn in ipairs(connections) do
		conn:Disconnect()
	end
	table.clear(connections)
	if crownPill.Parent then
		crownPill:Destroy()
	end
	if forgeFrame.Parent then
		forgeFrame:Destroy()
	end
	if arrowGui.Parent then
		arrowGui:Destroy()
	end
	if overlayGui.Parent then
		overlayGui:Destroy()
	end
end))

-- Initial state sync
if canShowPill() then
	showPill()
end
syncRenderLoop()
