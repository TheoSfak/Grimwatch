-- What the special nights look like: moon, snow and embers, frost on the ground, the title, the bar of
-- the boss and his effects. The colours of the sky are in Effects, the rules in Specials.luau (server).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage:WaitForChild("Mode")).isLobby() then return end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local run = ReplicatedStorage:WaitForChild("RunState")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Screen = require(ReplicatedStorage:WaitForChild("Screen"))
local topStack = playerGui:WaitForChild("GrimwatchHud"):WaitForChild("HudRoot"):WaitForChild("TopStack") -- under the pill with the night (Hud)
local fxRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx")

local RENDER_KEY = "SpecialViewRender"
local SPARKLES_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE_TEX = "rbxasset://textures/particles/smoke_main.dds"

local MOON_ELEV = math.rad(24)
local MOON_AZIM = math.rad(35)
local MOON_DIR = Vector3.new(
	math.cos(MOON_ELEV) * math.sin(MOON_AZIM),
	math.sin(MOON_ELEV),
	math.cos(MOON_ELEV) * math.cos(MOON_AZIM)
).Unit
local MOON_DIST = 900
local ECLIPSE_OFFSET = 44

local KIND_COLORS = {
	Blood = Color3.fromRGB(255, 96, 76),
	King = Color3.fromRGB(150, 236, 246),
	Long = Color3.fromRGB(222, 236, 250),
}

-- The clouds that gather. The rest of the year there are none
local CLOUDS = {
	Blood = { Color = Color3.fromRGB(214, 30, 22), Cover = 0.72, Density = 0.5 },
	King = { Color = Color3.fromRGB(64, 200, 222), Cover = 0.62, Density = 0.4 },
	Long = { Color = Color3.fromRGB(104, 114, 130), Cover = 0.95, Density = 0.75 },
}
local clouds = nil

local BOSS_BAR_COLORS = {
	Blood = Color3.fromRGB(200, 48, 40),
	King = Color3.fromRGB(96, 200, 216),
}

local GOLD_COLOR = Color3.fromRGB(255, 206, 96)
local STROKE_COLOR = Color3.fromRGB(12, 10, 14)
local FROST_TARGET_COLOR = Color3.fromRGB(206, 220, 232)

local FROST_MATERIALS = {
	Enum.Material.Grass,
	Enum.Material.LeafyGrass,
	Enum.Material.Ground,
	Enum.Material.Mud,
	Enum.Material.Rock,
	Enum.Material.Cobblestone,
	Enum.Material.Slate,
}

local AIR_PRESETS = {
	Blood = {
		Rate = 14,
		Lifetime = NumberRange.new(3.5, 5.5),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.14), NumberSequenceKeypoint.new(1, 0.04) }),
		Color = ColorSequence.new(Color3.fromRGB(255, 92, 46), Color3.fromRGB(200, 32, 22)),
		LightEmission = 0.8,
		LightInfluence = 0.1,
		Speed = NumberRange.new(1.5, 3.2),
		Acceleration = Vector3.new(0.4, 1.4, 0.2),
		Direction = Enum.NormalId.Top,
		Spread = Vector2.new(28, 28),
	},
	Long = {
		RatePC = 110,
		RateTouch = 50,
		Lifetime = NumberRange.new(3.5, 5),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.22, 0.08),
			NumberSequenceKeypoint.new(1, 0.22, 0.08),
		}),
		Color = ColorSequence.new(Color3.fromRGB(242, 248, 255)),
		LightEmission = 0.1,
		LightInfluence = 0.4,
		Speed = NumberRange.new(3, 5),
		Acceleration = Vector3.new(1.8, -1.6, 0.7),
		Direction = Enum.NormalId.Bottom,
		Spread = Vector2.new(18, 18),
	},
	King = {
		Rate = 8,
		Lifetime = NumberRange.new(4, 6),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(1, 0.05) }),
		Color = ColorSequence.new(Color3.fromRGB(150, 236, 246), Color3.fromRGB(96, 195, 220)),
		LightEmission = 0.75,
		LightInfluence = 0.2,
		Speed = NumberRange.new(0.6, 1.4),
		Acceleration = Vector3.new(0, 0.4, 0),
		Direction = Enum.NormalId.Top,
		Spread = Vector2.new(180, 180),
	},
}

-- Runtime state
local loopActive = false
local duskToken = 0
local titleToken = 0
local prevPhase = run:GetAttribute("Phase")
local showing = false
local activeKind = ""
local below = player:GetAttribute("Below") == true

local alpha = 0
local frostWeight = 0
local lastFrostWeight = 0
local lastFrostUpdate = 0
local origTerrainColors = nil

-- Moon objects (lazy)
local moonCore = nil
local moonHalo = nil
local moonEclipse = nil
local moonKind = ""
local moonSeas = {}

-- Air objects (lazy)
local airPart = nil
local airEmitter = nil
local airKind = ""
local airBaseRate = 0

-- UI objects (lazy)
local gui = nil
local root = nil
local isPhone = false

local titleBox = nil
local titleLabel = nil
local titleLine = nil
local subLabel = nil
local titleTweens = {}

local bossBox = nil
local bossNameLabel = nil
local barBack = nil
local ghostFill = nil
local realFill = nil
local weakLabel = nil

-- Boss tracking
local kingModel = nil
local alphaModel = nil
local kingSparks = nil
local kingSparkAttach = nil
local kingLight = nil
local alphaHighlight = nil
local alphaEmitter = nil
local alphaAttach = nil

local currentBossKind = ""
local bossLife = 1
local ghostLife = 1
local ghostWaitUntil = 0
local bossWeak = false
local bossVisible = false
local bossGoneAt = nil

-- Pool for graveRise
local gravePool = nil
local graveIndex = 0

local function makeNoInteract(obj)
	obj.Active = false
	obj.Interactable = false
end

local function makeFxPart(name, shape, size)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local function ensureGui()
	if gui then return end

	gui = Instance.new("ScreenGui")
	gui.Name = "SpecialView"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 1
	gui.Parent = playerGui

	root = Instance.new("Frame")
	root.Name = "Root"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	makeNoInteract(root)
	root.Parent = gui

	Screen.fit(gui, root)
	isPhone = Screen.phone(gui)

	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		isPhone = Screen.phone(gui)
	end)

	-- Title elements
	titleBox = Instance.new("Frame")
	titleBox.Name = "TitleBox"
	titleBox.AnchorPoint = Vector2.new(0.5, 0.5)
	titleBox.Position = UDim2.fromScale(0.5, isPhone and 0.33 or 0.25)
	titleBox.Size = UDim2.new(0.9, 0, 0, 100)
	titleBox.BackgroundTransparency = 1
	titleBox.Visible = false
	makeNoInteract(titleBox)
	titleBox.Parent = root

	titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.Size = UDim2.new(1, 0, 0, 52)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.Fondamento
	titleLabel.TextSize = isPhone and 30 or 44
	titleLabel.TextStrokeColor3 = STROKE_COLOR
	titleLabel.TextStrokeTransparency = 1
	titleLabel.TextTransparency = 1
	makeNoInteract(titleLabel)
	titleLabel.Parent = titleBox

	titleLine = Instance.new("Frame")
	titleLine.Name = "Line"
	titleLine.AnchorPoint = Vector2.new(0.5, 0.5)
	titleLine.Position = UDim2.new(0.5, 0, 0, 58)
	titleLine.Size = UDim2.fromOffset(0, 2)
	titleLine.BorderSizePixel = 0
	titleLine.BackgroundTransparency = 1
	makeNoInteract(titleLine)
	titleLine.Parent = titleBox

	subLabel = Instance.new("TextLabel")
	subLabel.Name = "Subtitle"
	subLabel.Position = UDim2.fromOffset(0, 66)
	subLabel.Size = UDim2.new(1, 0, 0, 26)
	subLabel.BackgroundTransparency = 1
	subLabel.Font = Enum.Font.GothamMedium
	subLabel.TextSize = isPhone and 14 or 16
	subLabel.TextStrokeColor3 = STROKE_COLOR
	subLabel.TextStrokeTransparency = 1
	subLabel.TextTransparency = 1
	makeNoInteract(subLabel)
	subLabel.Parent = titleBox

	-- Boss bar elements
	local barW = isPhone and 220 or 300

	bossBox = Instance.new("Frame")
	bossBox.Name = "BossBar"
	bossBox.LayoutOrder = 0
	bossBox.Size = UDim2.fromOffset(barW, 56)
	bossBox.BackgroundTransparency = 1
	bossBox.Visible = false
	makeNoInteract(bossBox)
	bossBox.Parent = topStack

	bossNameLabel = Instance.new("TextLabel")
	bossNameLabel.Name = "BossName"
	bossNameLabel.Size = UDim2.new(1, 0, 0, 24)
	bossNameLabel.BackgroundTransparency = 1
	bossNameLabel.Font = Enum.Font.Fondamento
	bossNameLabel.TextSize = isPhone and 16 or 20
	bossNameLabel.TextColor3 = Color3.fromRGB(242, 238, 244)
	bossNameLabel.TextStrokeColor3 = STROKE_COLOR
	bossNameLabel.TextStrokeTransparency = 0.3
	bossNameLabel.TextYAlignment = Enum.TextYAlignment.Bottom
	makeNoInteract(bossNameLabel)
	bossNameLabel.Parent = bossBox

	barBack = Instance.new("Frame")
	barBack.Name = "Track"
	barBack.AnchorPoint = Vector2.new(0.5, 0)
	barBack.Position = UDim2.new(0.5, 0, 0, 28)
	barBack.Size = UDim2.fromOffset(barW, 8)
	barBack.BackgroundColor3 = Color3.fromRGB(16, 14, 18)
	barBack.BackgroundTransparency = 0.25
	barBack.BorderSizePixel = 0
	barBack.ClipsDescendants = true
	makeNoInteract(barBack)
	barBack.Parent = bossBox

	local backCorner = Instance.new("UICorner")
	backCorner.CornerRadius = UDim.new(0, 4)
	backCorner.Parent = barBack

	ghostFill = Instance.new("Frame")
	ghostFill.Name = "Ghost"
	ghostFill.Size = UDim2.fromScale(1, 1)
	ghostFill.BackgroundColor3 = Color3.new(1, 1, 1)
	ghostFill.BackgroundTransparency = 0.2
	ghostFill.BorderSizePixel = 0
	ghostFill.ZIndex = 1
	makeNoInteract(ghostFill)
	ghostFill.Parent = barBack

	local ghostCorner = Instance.new("UICorner")
	ghostCorner.CornerRadius = UDim.new(0, 4)
	ghostCorner.Parent = ghostFill

	realFill = Instance.new("Frame")
	realFill.Name = "Fill"
	realFill.Size = UDim2.fromScale(1, 1)
	realFill.BackgroundColor3 = BOSS_BAR_COLORS.Blood
	realFill.BorderSizePixel = 0
	realFill.ZIndex = 2
	makeNoInteract(realFill)
	realFill.Parent = barBack

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 4)
	fillCorner.Parent = realFill

	weakLabel = Instance.new("TextLabel")
	weakLabel.Name = "WeakHint"
	weakLabel.Position = UDim2.fromOffset(0, 39)
	weakLabel.Size = UDim2.new(1, 0, 0, 18)
	weakLabel.BackgroundTransparency = 1
	weakLabel.Font = Enum.Font.GothamMedium
	weakLabel.TextSize = 14
	weakLabel.TextColor3 = GOLD_COLOR
	weakLabel.TextStrokeColor3 = STROKE_COLOR
	weakLabel.TextStrokeTransparency = 0.3
	weakLabel.Text = "Strike now!"
	weakLabel.Visible = false
	makeNoInteract(weakLabel)
	weakLabel.Parent = bossBox
end

local function cancelTitleTweens()
	for _, tw in ipairs(titleTweens) do
		tw:Cancel()
	end
	table.clear(titleTweens)
end

local function hideTitle()
	titleToken += 1
	cancelTitleTweens()
	if titleBox then
		titleBox.Visible = false
	end
end

local function playTitle(kind)
	local kindCfg = Config.Special and Config.Special.Kinds and Config.Special.Kinds[kind]
	if not kindCfg or below then return end

	ensureGui()
	cancelTitleTweens()
	titleToken += 1
	local myToken = titleToken

	local col = KIND_COLORS[kind] or KIND_COLORS.Long
	local lineW = isPhone and 200 or 320

	titleLabel.Text = kindCfg.Title or ""
	titleLabel.TextSize = isPhone and 30 or 44
	titleLabel.TextColor3 = col
	titleLabel.TextTransparency = 1
	titleLabel.TextStrokeTransparency = 1

	subLabel.Text = kindCfg.Line or ""
	subLabel.TextSize = isPhone and 14 or 16
	subLabel.TextColor3 = col
	subLabel.TextTransparency = 1
	subLabel.TextStrokeTransparency = 1

	titleLine.BackgroundColor3 = col
	titleLine.BackgroundTransparency = 1
	titleLine.Size = UDim2.fromOffset(0, 2)
	titleBox.Visible = true

	local inInfo = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local twTitle = TweenService:Create(titleLabel, inInfo, { TextTransparency = 0, TextStrokeTransparency = 0.3 })
	local twSub = TweenService:Create(subLabel, inInfo, { TextTransparency = 0, TextStrokeTransparency = 0.3 })
	local twLine = TweenService:Create(titleLine, inInfo, { BackgroundTransparency = 0, Size = UDim2.fromOffset(lineW, 2) })
	titleTweens = { twTitle, twSub, twLine }
	twTitle:Play()
	twSub:Play()
	twLine:Play()

	task.delay(0.8 + 3.6, function()
		if titleToken ~= myToken or not titleBox then return end
		local outInfo = TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local twOut1 = TweenService:Create(titleLabel, outInfo, { TextTransparency = 1, TextStrokeTransparency = 1 })
		local twOut2 = TweenService:Create(subLabel, outInfo, { TextTransparency = 1, TextStrokeTransparency = 1 })
		local twOut3 = TweenService:Create(titleLine, outInfo, { BackgroundTransparency = 1 })
		titleTweens = { twOut1, twOut2, twOut3 }
		twOut1:Play()
		twOut2:Play()
		twOut3:Play()
		twOut1.Completed:Once(function()
			if titleToken == myToken and titleBox then
				titleBox.Visible = false
			end
		end)
	end)
end

-- Moon helpers
local function ensureMoon()
	if moonCore then return end
	moonCore = makeFxPart("SpecialMoon", Enum.PartType.Ball, Vector3.new(90, 90, 90))
	moonCore.Material = Enum.Material.Neon

	moonHalo = makeFxPart("SpecialMoonHalo", Enum.PartType.Ball, Vector3.new(112, 112, 112))
	moonHalo.Material = Enum.Material.Neon
	moonHalo.Transparency = 0.86

	moonEclipse = makeFxPart("SpecialMoonEclipse", Enum.PartType.Ball, Vector3.new(40, 40, 40))
	moonEclipse.Material = Enum.Material.SmoothPlastic
	moonEclipse.Color = Color3.new(0, 0, 0)

	-- Dark seas on its face: small balls that come out of the big one towards the eye
	local face = CFrame.lookAlong(Vector3.zero, -MOON_DIR)
	for _, spot in { { -19, 17, 20 }, { 16, 23, 13 }, { 5, -5, 27 }, { -27, -12, 15 }, { 24, -23, 17 }, { -8, -33, 12 } } do
		local sea = makeFxPart("SpecialMoonSea", Enum.PartType.Ball, Vector3.one * spot[3] * 1.3)
		sea.Material = Enum.Material.Neon
		sea.Color = Color3.fromRGB(176, 34, 22)
		local depth = math.sqrt(60 * 60 - spot[1] * spot[1] - spot[2] * spot[2]) - spot[3] * 0.45
		table.insert(moonSeas, { Part = sea, Offset = face:VectorToWorldSpace(Vector3.new(spot[1], spot[2], -depth)) })
	end
end

-- The moon of every other night
local sky = game:GetService("Lighting"):FindFirstChildOfClass("Sky")
local moonSize = sky and sky.MoonAngularSize or 11
local function shareSky(ours)
	if sky then
		sky.MoonAngularSize = ours and 0 or moonSize
	end
end

local function hideMoon()
	if not moonCore then return end
	moonCore.Parent = nil
	moonHalo.Parent = nil
	moonEclipse.Parent = nil
	for _, sea in moonSeas do
		sea.Part.Parent = nil
	end
	shareSky(false)
end

local function updateMoon(kind, a, camPos)
	if kind ~= "Blood" and kind ~= "King" then
		hideMoon()
		return
	end

	ensureMoon()

	if moonKind ~= kind then
		moonKind = kind
		if kind == "Blood" then
			local col = Color3.fromRGB(255, 74, 42)
			moonCore.Size = Vector3.new(120, 120, 120)
			moonCore.Color = col
			moonHalo.Size = Vector3.new(160, 160, 160)
			moonHalo.Color = col
		else
			local col = Color3.fromRGB(150, 226, 236)
			moonCore.Size = Vector3.new(46, 46, 46)
			moonCore.Color = col
			moonHalo.Size = Vector3.new(58, 58, 58)
			moonHalo.Color = col
		end
	end

	local pos = camPos + MOON_DIR * MOON_DIST
	moonCore.CFrame = CFrame.new(pos)
	moonHalo.CFrame = CFrame.new(pos)
	moonCore.Transparency = 1 - a
	moonHalo.Transparency = 1 - (1 - 0.86) * a

	shareSky(true)
	for _, sea in moonSeas do
		sea.Part.CFrame = CFrame.new(pos + sea.Offset)
		sea.Part.Transparency = 1 - a
		sea.Part.Parent = kind == "Blood" and workspace or nil
	end
	moonCore.Parent = workspace
	moonHalo.Parent = workspace

	if kind == "King" then
		moonEclipse.CFrame = CFrame.new(camPos + MOON_DIR * (MOON_DIST - ECLIPSE_OFFSET))
		moonEclipse.Transparency = 1 - a
		moonEclipse.Parent = workspace
	else
		moonEclipse.Parent = nil
	end
end

local function updateClouds(kind, a)
	local look = CLOUDS[kind]
	if not look or a <= 0 then
		if clouds then
			clouds:Destroy()
			clouds = nil
		end
		return
	end
	if not clouds then
		clouds = Instance.new("Clouds")
		clouds.Name = "SpecialClouds"
		clouds.Parent = workspace.Terrain
	end
	clouds.Color = look.Color
	clouds.Density = look.Density
	clouds.Cover = look.Cover * a
end

-- Air helpers
local function ensureAir()
	if airPart then return end
	airPart = makeFxPart("SpecialAir", Enum.PartType.Block, Vector3.new(70, 1, 70))
	airPart.Transparency = 1

	airEmitter = Instance.new("ParticleEmitter")
	airEmitter.Texture = SPARKLES_TEX
	airEmitter.LockedToPart = false
	airEmitter.Enabled = false
	airEmitter.Parent = airPart
end

local function hideAir()
	if not airPart then return end
	airEmitter.Enabled = false
	airPart.Parent = nil
end

local function configureAir(kind)
	if airKind == kind then return end
	airKind = kind
	local preset = AIR_PRESETS[kind]
	if not preset then
		airBaseRate = 0
		return
	end

	ensureAir()
	airEmitter.Texture = SPARKLES_TEX
	airEmitter.Lifetime = preset.Lifetime
	airEmitter.Size = preset.Size
	airEmitter.Color = preset.Color
	airEmitter.LightEmission = preset.LightEmission
	airEmitter.LightInfluence = preset.LightInfluence
	airEmitter.Speed = preset.Speed
	airEmitter.Acceleration = preset.Acceleration
	airEmitter.EmissionDirection = preset.Direction
	airEmitter.SpreadAngle = preset.Spread

	if kind == "Long" then
		airBaseRate = Screen.touch() and preset.RateTouch or preset.RatePC
	else
		airBaseRate = preset.Rate
	end
end

local function updateAir(kind, a, cam)
	if not AIR_PRESETS[kind] then
		hideAir()
		return
	end

	ensureAir()
	configureAir(kind)

	local look = cam.CFrame.LookVector
	local horiz = Vector3.new(look.X, 0, look.Z)
	if horiz.Magnitude < 0.01 then
		horiz = Vector3.new(0, 0, -1)
	else
		horiz = horiz.Unit
	end

	airPart.CFrame = CFrame.new(cam.Focus.Position + horiz * 12 + Vector3.new(0, 18, 0))
	airPart.Parent = workspace
	airEmitter.Rate = airBaseRate * a
	airEmitter.Enabled = a > 0.02
end

-- Frost helpers
local function applyFrost(weight)
	local terrain = workspace.Terrain
	if not origTerrainColors then
		origTerrainColors = {}
		for _, mat in ipairs(FROST_MATERIALS) do
			origTerrainColors[mat] = terrain:GetMaterialColor(mat)
		end
	end

	local blend = 0.65 * weight
	for _, mat in ipairs(FROST_MATERIALS) do
		local orig = origTerrainColors[mat]
		terrain:SetMaterialColor(mat, orig:Lerp(FROST_TARGET_COLOR, blend))
	end
	lastFrostWeight = weight
end

local function updateFrost(dt, targetWeight, now)
	if targetWeight > frostWeight then
		frostWeight = math.min(1, frostWeight + dt / 8)
	elseif targetWeight < frostWeight then
		frostWeight = math.max(0, frostWeight - dt / 8)
	end

	if frostWeight == lastFrostWeight then return end
	if frostWeight == 0 or frostWeight == 1 or (now - lastFrostUpdate >= 0.1) then
		lastFrostUpdate = now
		applyFrost(frostWeight)
	end
end

-- Boss visuals & UI
local function syncKingWeakFx()
	if not kingModel then return end
	local isWeak = (kingModel:GetAttribute("Weak") == true) and not below
	local primary = kingModel.PrimaryPart
	local head = kingModel:FindFirstChild("helmet")
	local sparkHost = (head and head:IsA("BasePart")) and head or primary

	if isWeak and sparkHost then
		if not kingSparkAttach then
			kingSparkAttach = Instance.new("Attachment")
			kingSparkAttach.Name = "KingWeakSparks"
			kingSparks = Instance.new("ParticleEmitter")
			kingSparks.Texture = SPARKLES_TEX
			kingSparks.Color = ColorSequence.new(GOLD_COLOR, Color3.fromRGB(255, 240, 170))
			kingSparks.LightEmission = 0.9
			kingSparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.05) })
			kingSparks.Lifetime = NumberRange.new(0.35, 0.65)
			kingSparks.Speed = NumberRange.new(3, 6)
			kingSparks.SpreadAngle = Vector2.new(180, 180)
			kingSparks.Rate = 80
			kingSparks.Parent = kingSparkAttach
		end
		kingSparkAttach.Position = (sparkHost == primary) and Vector3.new(0, 2.5, 0) or Vector3.new(0, 0.4, 0)
		kingSparkAttach.Parent = sparkHost
		kingSparks.Enabled = true
	elseif kingSparks then
		kingSparks.Enabled = false
	end

	if isWeak and primary then
		if not kingLight then
			kingLight = Instance.new("PointLight")
			kingLight.Name = "KingWeakLight"
			kingLight.Color = GOLD_COLOR
			kingLight.Range = 22
			kingLight.Brightness = 2
		end
		kingLight.Parent = primary
		kingLight.Enabled = true
	elseif kingLight then
		kingLight.Enabled = false
	end
end

local function syncAlphaFx()
	if not alphaModel then return end
	local active = not below
	if active then
		if not alphaHighlight then
			alphaHighlight = Instance.new("Highlight")
			alphaHighlight.Name = "RedAlphaHighlight"
			alphaHighlight.FillColor = Color3.fromRGB(180, 20, 12)
			alphaHighlight.FillTransparency = 0.55
			alphaHighlight.OutlineColor = Color3.fromRGB(255, 70, 40)
			alphaHighlight.OutlineTransparency = 0.2
			alphaHighlight.DepthMode = Enum.HighlightDepthMode.Occluded
		end
		alphaHighlight.Adornee = alphaModel
		alphaHighlight.Enabled = true
		alphaHighlight.Parent = alphaModel

		local primary = alphaModel.PrimaryPart
		if primary then
			if not alphaAttach then
				alphaAttach = Instance.new("Attachment")
				alphaAttach.Name = "RedAlphaAura"
				alphaEmitter = Instance.new("ParticleEmitter")
				alphaEmitter.Texture = SPARKLES_TEX
				alphaEmitter.Color = ColorSequence.new(Color3.fromRGB(220, 40, 28), Color3.fromRGB(140, 16, 12))
				alphaEmitter.LightEmission = 0.7
				alphaEmitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.24), NumberSequenceKeypoint.new(1, 0.05) })
				alphaEmitter.Lifetime = NumberRange.new(1.2, 2.0)
				alphaEmitter.Speed = NumberRange.new(0.8, 2.0)
				alphaEmitter.SpreadAngle = Vector2.new(180, 180)
				alphaEmitter.Rate = 12
				alphaEmitter.Parent = alphaAttach
			end
			alphaAttach.Parent = primary
			alphaEmitter.Enabled = true
		elseif alphaEmitter then
			alphaEmitter.Enabled = false
		end
	else
		if alphaHighlight then alphaHighlight.Enabled = false end
		if alphaEmitter then alphaEmitter.Enabled = false end
	end
end

local startLoop

local function refreshBossState()
	local model = nil
	local kind = ""

	if kingModel and kingModel:GetAttribute("Boss") == true then
		model = kingModel
		kind = "King"
	elseif alphaModel and alphaModel:GetAttribute("Boss") == true then
		model = alphaModel
		kind = "Blood"
	end

	if model then
		bossVisible = true
		bossGoneAt = nil
		if currentBossKind ~= kind then
			currentBossKind = kind
			ghostLife = 1
			ghostWaitUntil = 0
		end
		bossLife = math.clamp(tonumber(model:GetAttribute("Life")) or 1, 0, 1)
		if bossLife > ghostLife then
			ghostLife = bossLife
		elseif bossLife < ghostLife and ghostWaitUntil == 0 then
			ghostWaitUntil = os.clock() + 0.4
		end
		bossWeak = (kind == "King") and (model:GetAttribute("Weak") == true)
		startLoop()
	elseif bossVisible then
		bossVisible = false
		bossWeak = false
		bossGoneAt = os.clock()
		startLoop()
	end
end

local function updateBossBar(dt, now)
	if not bossVisible and not bossGoneAt then return end
	if below then
		if bossBox then bossBox.Visible = false end
		return
	end

	if bossGoneAt and (now - bossGoneAt) >= 1.5 then
		bossGoneAt = nil
		if bossBox then bossBox.Visible = false end
		return
	end

	ensureGui()

	local barW = isPhone and 220 or 300
	bossBox.Size = UDim2.fromOffset(barW, 56)
	barBack.Size = UDim2.fromOffset(barW, 8)
	bossNameLabel.TextSize = isPhone and 16 or 20

	local kindCfg = Config.Special and Config.Special.Kinds and Config.Special.Kinds[currentBossKind]
	bossNameLabel.Text = (kindCfg and kindCfg.Boss) or ""

	if bossLife < ghostLife then
		if ghostWaitUntil == 0 then
			ghostWaitUntil = now + 0.4
		elseif now >= ghostWaitUntil then
			ghostLife = math.max(bossLife, ghostLife - dt * 0.65)
			if ghostLife <= bossLife then
				ghostWaitUntil = 0
			end
		end
	else
		ghostLife = bossLife
		ghostWaitUntil = 0
	end

	realFill.Size = UDim2.fromScale(bossLife, 1)
	ghostFill.Size = UDim2.fromScale(ghostLife, 1)

	if bossWeak then
		local pulse = 0.5 + 0.5 * math.sin(now * 8)
		realFill.BackgroundColor3 = GOLD_COLOR:Lerp(Color3.fromRGB(255, 240, 180), pulse * 0.45)
		realFill.BackgroundTransparency = 0.12 * (1 - pulse)
		weakLabel.Visible = true
	else
		realFill.BackgroundColor3 = BOSS_BAR_COLORS[currentBossKind] or BOSS_BAR_COLORS.Blood
		realFill.BackgroundTransparency = 0
		weakLabel.Visible = false
	end

	bossBox.Visible = true
end

local function watchKing(model)
	if kingModel == model then return end
	kingModel = model
	if not model then
		kingSparks, kingSparkAttach, kingLight = nil, nil, nil -- they went with his body
		refreshBossState()
		return
	end

	model:GetAttributeChangedSignal("Boss"):Connect(refreshBossState)
	model:GetAttributeChangedSignal("Life"):Connect(refreshBossState)
	model:GetAttributeChangedSignal("Weak"):Connect(function()
		syncKingWeakFx()
		refreshBossState()
	end)
	model:GetPropertyChangedSignal("PrimaryPart"):Connect(syncKingWeakFx)
	model.ChildAdded:Connect(function(child)
		if child.Name == "helmet" then
			syncKingWeakFx()
		end
	end)

	syncKingWeakFx()
	refreshBossState()
end

local function watchAlpha(model)
	if alphaModel == model then return end
	alphaModel = model
	if not model then
		alphaHighlight, alphaEmitter, alphaAttach = nil, nil, nil
		refreshBossState()
		return
	end

	model:GetAttributeChangedSignal("Boss"):Connect(refreshBossState)
	model:GetAttributeChangedSignal("Life"):Connect(refreshBossState)
	model:GetPropertyChangedSignal("PrimaryPart"):Connect(syncAlphaFx)

	syncAlphaFx()
	refreshBossState()
end

local function setupBossWatchers()
	local function hookEnemies(folder)
		local existingAlpha = folder:FindFirstChild("RedAlpha")
		if existingAlpha and existingAlpha:IsA("Model") then
			watchAlpha(existingAlpha)
		end
		local existingKing = folder:FindFirstChild("HollowKing") -- on other nights he is not in here
		if existingKing and existingKing:IsA("Model") then
			watchKing(existingKing)
		end
		folder.ChildAdded:Connect(function(child)
			if child.Name == "RedAlpha" and child:IsA("Model") then
				watchAlpha(child)
			elseif child.Name == "HollowKing" and child:IsA("Model") then
				watchKing(child)
			end
		end)
		folder.ChildRemoved:Connect(function(child)
			if child == alphaModel then
				watchAlpha(nil)
			elseif child == kingModel then
				watchKing(nil)
			end
		end)
	end

	local enemies = workspace:FindFirstChild("Enemies")
	if enemies then
		hookEnemies(enemies)
	end

	workspace.ChildAdded:Connect(function(child)
		if child.Name == "Enemies" then
			hookEnemies(child)
		end
	end)
end

-- Effects
local function ensureGravePool()
	if gravePool then return end
	gravePool = {}
	for i = 1, 6 do
		local part = makeFxPart("GraveRiseFx" .. i, Enum.PartType.Block, Vector3.new(2, 0.5, 2))
		part.Transparency = 1

		local clods = Instance.new("ParticleEmitter")
		clods.Name = "Clods"
		clods.Texture = SMOKE_TEX
		clods.Color = ColorSequence.new(Color3.fromRGB(92, 68, 46), Color3.fromRGB(58, 42, 28))
		clods.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.14) })
		clods.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.4) })
		clods.Lifetime = NumberRange.new(0.7, 1.2)
		clods.Speed = NumberRange.new(10, 18)
		clods.SpreadAngle = Vector2.new(38, 38)
		clods.EmissionDirection = Enum.NormalId.Top
		clods.Acceleration = Vector3.new(0, -35, 0)
		clods.RotSpeed = NumberRange.new(-180, 180)
		clods.Enabled = false
		clods.Parent = part

		local wisps = Instance.new("ParticleEmitter")
		wisps.Name = "Wisps"
		wisps.Texture = SPARKLES_TEX
		wisps.Color = ColorSequence.new(Color3.fromRGB(165, 220, 255), Color3.fromRGB(95, 165, 235))
		wisps.LightEmission = 0.85
		wisps.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0.05) })
		wisps.Lifetime = NumberRange.new(0.8, 1.4)
		wisps.Speed = NumberRange.new(4, 9)
		wisps.SpreadAngle = Vector2.new(45, 45)
		wisps.EmissionDirection = Enum.NormalId.Top
		wisps.Acceleration = Vector3.new(0, 2, 0)
		wisps.Enabled = false
		wisps.Parent = part

		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(130, 200, 255)
		light.Range = 16
		light.Brightness = 0
		light.Enabled = false
		light.Parent = part

		gravePool[i] = {
			part = part,
			clods = clods,
			wisps = wisps,
			light = light,
			token = 0,
			tween = nil,
		}
	end
end

local function playGraveRise(pos)
	ensureGravePool()
	graveIndex = (graveIndex % 6) + 1
	local slot = gravePool[graveIndex]
	slot.token += 1
	local myToken = slot.token

	if slot.tween then
		slot.tween:Cancel()
	end

	slot.part.CFrame = CFrame.new(pos + Vector3.new(0, 0.5, 0))
	slot.part.Parent = workspace

	slot.light.Brightness = 3
	slot.light.Enabled = true
	slot.tween = TweenService:Create(
		slot.light,
		TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Brightness = 0 }
	)
	slot.tween:Play()

	slot.clods:Emit(24)
	slot.wisps:Emit(14)

	task.delay(1.6, function()
		if slot.token ~= myToken then return end
		slot.light.Enabled = false
		slot.part.Parent = nil
	end)
end

local function playCrownBreak(pos)
	local ring = makeFxPart("CrownFlashRing", Enum.PartType.Cylinder, Vector3.new(0.16, 4, 4))
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(200, 246, 255)
	ring.Transparency = 0.2
	ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace

	local ringTween = TweenService:Create(
		ring,
		TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.16, 36, 36), Transparency = 1 }
	)
	ringTween.Completed:Once(function()
		ring:Destroy()
	end)
	ringTween:Play()

	local target = Vector3.new(0, 30, 0) -- where the trophy hangs (Specials.luau)
	local shards = {}
	for i = 1, 6 do
		local theta = (i / 6) * math.pi * 2
		local shard = makeFxPart("CrownShard", Enum.PartType.Block, Vector3.new(0.24, 1.2, 0.16))
		shard.Material = Enum.Material.Neon
		shard.Color = Color3.fromRGB(150, 236, 246)
		shard.CFrame = CFrame.new(pos)
		shard.Parent = workspace
		shards[i] = {
			part = shard,
			mid = pos + Vector3.new(math.cos(theta) * 9, 12, math.sin(theta) * 9),
			spin = theta,
		}
	end

	local startAt = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local elapsed = os.clock() - startAt
		if elapsed < 2.4 then
			local u = elapsed / 2.4
			local e = u * u * (3 - 2 * u)
			local inv = 1 - e
			for _, item in ipairs(shards) do
				local p = (inv * inv) * pos + (2 * inv * e) * item.mid + (e * e) * target
				local angle = item.spin + elapsed * 3 * (1 - e)
				item.part.CFrame = CFrame.new(p) * CFrame.Angles(0.5 * (1 - e), angle, 0.3 * (1 - e))
			end
		elseif elapsed < 3.2 then
			local fade = (elapsed - 2.4) / 0.8
			for _, item in ipairs(shards) do
				item.part.CFrame = CFrame.new(target)
				item.part.Transparency = fade
			end
		else
			conn:Disconnect()
			for _, item in ipairs(shards) do
				item.part:Destroy()
			end
		end
	end)
end

local function playAlphaFalls(pos)
	local ring = makeFxPart("AlphaShockRing", Enum.PartType.Cylinder, Vector3.new(0.2, 2, 2))
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(220, 44, 34)
	ring.Transparency = 0.4
	ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace

	local tw = TweenService:Create(
		ring,
		TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.2, 60, 60), Transparency = 1 }
	)
	tw.Completed:Once(function()
		ring:Destroy()
	end)
	tw:Play()
end

-- Main loop and state evaluation
local function stopLoop()
	if not loopActive then return end
	loopActive = false
	RunService:UnbindFromRenderStep(RENDER_KEY)
end

local function onRenderStep(dt)
	local now = os.clock()
	local targetAlpha = (showing and not below) and 1 or 0
	if targetAlpha > alpha then
		alpha = math.min(1, alpha + dt / 6)
	elseif targetAlpha < alpha then
		alpha = math.max(0, alpha - dt / 4)
	end

	local frostTarget = (showing and not below and activeKind == "Long") and 1 or 0
	updateFrost(dt, frostTarget, now)

	if below or alpha <= 0 then
		hideMoon()
		hideAir()
		updateClouds("", 0)
	else
		updateClouds(activeKind, alpha)
		local cam = workspace.CurrentCamera
		if cam then
			updateMoon(activeKind, alpha, cam.CFrame.Position)
			updateAir(activeKind, alpha, cam)
		end
	end

	updateBossBar(dt, now)

	local needsLoop = showing
		or alpha > 0
		or frostWeight > 0
		or bossVisible
		or bossGoneAt ~= nil

	if not needsLoop then
		stopLoop()
	end
end

startLoop = function()
	if loopActive then return end
	loopActive = true
	RunService:BindToRenderStep(RENDER_KEY, Enum.RenderPriority.Camera.Value + 1, onRenderStep)
end

local function computeShowing(special, phase, endsAt)
	if special == "" then return false end
	if phase == "Night" then return true end
	if phase == "Day" then
		local remaining = endsAt - workspace:GetServerTimeNow()
		return remaining < (Config.DuskSeconds or 40)
	end
	return false
end

local function evaluateState()
	duskToken += 1
	local myDuskToken = duskToken

	local special = run:GetAttribute("Special") or ""
	local phase = run:GetAttribute("Phase") or "Waiting"
	local endsAt = tonumber(run:GetAttribute("PhaseEndsAt")) or 0
	below = player:GetAttribute("Below") == true

	local prevShowing = showing
	showing = computeShowing(special, phase, endsAt)
	if special ~= "" then
		activeKind = special
	elseif not showing and alpha == 0 then
		activeKind = ""
	end

	if phase == "Night" and prevPhase ~= "Night" and special ~= "" then
		playTitle(special)
	end
	prevPhase = phase

	if below then
		hideTitle()
		hideMoon()
		hideAir()
		if bossBox then bossBox.Visible = false end
	end

	syncKingWeakFx()
	syncAlphaFx()

	if showing or prevShowing or alpha > 0 or frostWeight > 0 or bossVisible or bossGoneAt then
		startLoop()
	end

	-- Schedule exact wakeup for dusk when Special is set during Day
	if not showing and special ~= "" and phase == "Day" then
		local duskSecs = Config.DuskSeconds or 40
		local waitSecs = (endsAt - workspace:GetServerTimeNow()) - duskSecs
		if waitSecs > 0 then
			task.delay(waitSecs + 0.05, function()
				if duskToken == myDuskToken then
					evaluateState()
				end
			end)
		end
	end
end

run:GetAttributeChangedSignal("Special"):Connect(evaluateState)
run:GetAttributeChangedSignal("Phase"):Connect(evaluateState)
run:GetAttributeChangedSignal("PhaseEndsAt"):Connect(evaluateState)
player:GetAttributeChangedSignal("Below"):Connect(evaluateState)

fxRemote.OnClientEvent:Connect(function(name, position)
	if below or typeof(position) ~= "Vector3" then return end
	if name == "graveRise" then
		playGraveRise(position)
	elseif name == "crownBreak" then
		playCrownBreak(position)
	elseif name == "alphaFalls" then
		playAlphaFalls(position)
	end
end)

setupBossWatchers()
evaluateState()
