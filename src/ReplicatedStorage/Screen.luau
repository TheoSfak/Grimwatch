-- One size rule for every screen of the game. The unit is a pixel on a small phone, so 44 is
-- always enough for a finger.

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Screen = {}

function Screen.touch()
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

function Screen.phone(gui)
	return Screen.touch() and math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) < 500
end

function Screen.scale(gui)
	local size = gui.AbsoluteSize
	if Screen.touch() then
		return math.clamp(math.min(size.X / 680, size.Y / 280), 0.9, 1.5)
	end
	return math.clamp(math.min(size.X / 1000, size.Y / 560), 0.65, 1.3)
end

-- The strip behind Roblox's own buttons. Its middle and its right side are free
function Screen.topbar()
	return GuiService:GetGuiInset().Y
end

-- Keeps a frame that fills the gui at the right scale
function Screen.fit(gui, root)
	local scale = Instance.new("UIScale")
	scale.Parent = root
	local changed = Instance.new("BindableEvent")
	local function update()
		if gui.AbsoluteSize.X > 0 and gui.AbsoluteSize.Y > 0 then
			scale.Scale = Screen.scale(gui)
			root.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
			changed:Fire()
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
	update()
	return scale, changed.Event
end

return Screen
