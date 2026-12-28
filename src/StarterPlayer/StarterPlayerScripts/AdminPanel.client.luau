-- The panel for admins. It writes one line, like "give id:12 Log 5", and the server checks and
-- does it (Admin.luau). Who is no admin sees nothing of it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local AdminRemote = ReplicatedStorage:WaitForChild("AdminRemote")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Screen = require(ReplicatedStorage:WaitForChild("Screen"))

-- In the strip at the top, right after Roblox's own buttons: nothing else stands there
local BUTTON_SIZE = UDim2.fromOffset(56, 30)
local BUTTON_ANCHOR = Vector2.new(0, 0.5)
local BUTTON_POS = UDim2.new(0, 8, 0.5, 0)

local PANEL_W = 330
local PANEL_H = 280
local TAB_ORDER = { "People", "Me", "World", "Talk", "Admins" }
local CREATURES = { "Wolf", "AlphaWolf", "Boar", "Spider", "Rook", "Gargoyle", "Bear", "Goblin", "Orc", "Oathbroken" }
local CONFIRM_SET = { ban = true, unadmin = true, clear = true, kick = true, test = true }
local PICKER_ARGS = { item = true, creature = true, stock = true, phase = true, crypt = true, scene = true, shard = true, order = true }
local NUMBER_ARGS = { amount = true, level = true, night = true, minutes = true, days = true, speed = true }

local COL_PANEL = Color3.fromRGB(16, 14, 18)
local COL_CARD = Color3.fromRGB(26, 22, 28)
local COL_BORDER = Color3.fromRGB(92, 74, 50)
local COL_TEXT = Color3.fromRGB(232, 220, 196)
local COL_DIM = Color3.fromRGB(148, 138, 122)
local COL_EMBER = Color3.fromRGB(240, 142, 52)
local COL_GOLD = Color3.fromRGB(245, 204, 92)
local COL_RED = Color3.fromRGB(200, 52, 44)
local COL_GREEN = Color3.fromRGB(92, 174, 102)

-- Helpers for text and UI styling
local function capFirst(s)
	if s == "" then
		return s
	end
	return string.upper(string.sub(s, 1, 1)) .. string.sub(s, 2)
end

local function trim(s)
	return (string.gsub(s, "^%s*(.-)%s*$", "%1"))
end

local function addCorner(parent)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = parent
	return c
end

local function addStroke(parent, color)
	local s = Instance.new("UIStroke")
	s.Color = color or COL_BORDER
	s.Thickness = 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function addPad(parent, left, right, top, bottom)
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, left)
	p.PaddingRight = UDim.new(0, right or left)
	p.PaddingTop = UDim.new(0, top or left)
	p.PaddingBottom = UDim.new(0, bottom or top or left)
	p.Parent = parent
	return p
end

local function makeLabel(parent, text, size, color, font, align)
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Text = text or ""
	lbl.TextSize = math.max(11, size or 13)
	lbl.TextColor3 = color or COL_TEXT
	lbl.Font = font or Enum.Font.GothamMedium
	lbl.TextXAlignment = align or Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = parent
	return lbl
end

local function makeButton(parent, text, size)
	local btn = Instance.new("TextButton")
	btn.BackgroundColor3 = COL_CARD
	btn.AutoButtonColor = true
	btn.Text = text or ""
	btn.TextSize = math.max(11, size or 13)
	btn.TextColor3 = COL_TEXT
	btn.Font = Enum.Font.GothamMedium
	btn.TextTruncate = Enum.TextTruncate.AtEnd
	btn.Parent = parent
	addCorner(btn)
	local stroke = addStroke(btn, COL_BORDER)
	return btn, stroke
end

local function makeScroll(parent)
	local sf = Instance.new("ScrollingFrame")
	sf.BackgroundTransparency = 1
	sf.BorderSizePixel = 0
	sf.ScrollBarThickness = 4
	sf.ScrollBarImageColor3 = COL_BORDER
	sf.CanvasSize = UDim2.new()
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.Parent = parent
	return sf
end

local function clearChildren(parent, keepClass)
	for _, child in ipairs(parent:GetChildren()) do
		if not keepClass or not child:IsA(keepClass) then
			child:Destroy()
		end
	end
end

-- Build picker option lists from Config
local function buildPickers()
	local items = {}
	local seen = {}
	if type(Config.Items) == "table" then
		for id, info in pairs(Config.Items) do
			local key = tostring(id)
			seen[key] = true
			local label = (type(info) == "table" and info.Name) or key
			table.insert(items, { Id = key, Name = tostring(label) })
		end
	end
	if type(Config.Recipes) == "table" then
		for _, entry in pairs(Config.Recipes) do
			if type(entry) == "table" and entry.Id ~= nil then
				local k = entry.Kind
				if (k == "Gear" or k == "Place" or k == "Kit") and entry.Id ~= "LifeCandle" then
					local key = tostring(entry.Id)
					if not seen[key] then
						seen[key] = true
						table.insert(items, { Id = key, Name = (string.gsub(entry.Name, "^%d+ ", "")) })
					end
				end
			end
		end
	end
	table.sort(items, function(a, b)
		return a.Name < b.Name
	end)

	local creatures = {}
	for _, name in ipairs(CREATURES) do
		table.insert(creatures, { Id = name, Name = name })
	end

	local stock = { { Id = "all", Name = "All" } }
	if type(Config.StockItems) == "table" then
		local extra = {}
		for k, v in pairs(Config.StockItems) do
			local id = if type(k) == "number"
				then (if type(v) == "table" then tostring(v.Id or v.Name) else tostring(v))
				else tostring(k)
			local label = (type(v) == "table" and v.Name)
				or (type(Config.Items) == "table" and type(Config.Items[id]) == "table" and Config.Items[id].Name)
				or id
			table.insert(extra, { Id = id, Name = tostring(label) })
		end
		table.sort(extra, function(a, b)
			return a.Name < b.Name
		end)
		for _, v in ipairs(extra) do
			table.insert(stock, v)
		end
	end

	local phase = {
		{ Id = "day", Name = "Day" },
		{ Id = "night", Name = "Night" },
	}

	local crypt = {
		{ Id = "open", Name = "Open the door" },
		{ Id = "enter", Name = "Go down" },
		{ Id = "boss", Name = "To the Bellwarden" },
		{ Id = "reset", Name = "All new again" },
	}
	local scene = {
		{ Id = "raid", Name = "Raid night" },
		{ Id = "crypt", Name = "Catacombs" },
		{ Id = "boss", Name = "The Bellwarden" },
		{ Id = "late", Name = "Night 51, best gear" },
		{ Id = "blood", Name = "The Blood Moon" },
		{ Id = "king", Name = "The King's Night" },
		{ Id = "long", Name = "The Long Night" },
		{ Id = "falsedawn", Name = "The False Dawn" },
		{ Id = "stranger", Name = "The Stranger (honest)" },
		{ Id = "traitor", Name = "The Stranger (false)" },
		{ Id = "echo", Name = "The Echo" },
		{ Id = "captain", Name = "The captain's night" },
		{ Id = "forge", Name = "The old forge" },
		{ Id = "altar", Name = "The altar" },
		{ Id = "hall", Name = "The King's hall" },
	}
	local shard = {}
	for _, info in Config.Crown.List do
		table.insert(shard, { Id = info.Id, Name = info.Name })
	end
	local order = { { Id = "none", Name = "No order" } }
	for _, info in Config.Orders do
		table.insert(order, { Id = info.Id, Name = info.Name })
	end

	return {
		item = items,
		creature = creatures,
		stock = stock,
		phase = phase,
		crypt = crypt,
		scene = scene,
		shard = shard,
		order = order,
	}
end

local pickerData = buildPickers()

-- Build ScreenGui and main widgets
local gui = Instance.new("ScreenGui")
gui.Name = "AdminGui"
gui.AutoLocalize = false -- commands stay as they are typed
gui.ResetOnSpawn = false
gui.DisplayOrder = 60
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local strip = Instance.new("ScreenGui")
strip.Name = "AdminButton"
strip.AutoLocalize = false
strip.ResetOnSpawn = false
strip.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
strip.DisplayOrder = 60
strip.Parent = playerGui

local toggleBtn = makeButton(strip, "Admin", 13)
toggleBtn.Size = BUTTON_SIZE
toggleBtn.AnchorPoint = BUTTON_ANCHOR
toggleBtn.Position = BUTTON_POS
toggleBtn.Visible = false

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(PANEL_W, PANEL_H)
panel.AnchorPoint = Vector2.new(1, 0.5)
panel.Position = UDim2.new(1, -8, 0.5, 0)
panel.BackgroundColor3 = COL_PANEL
panel.Visible = false
panel.Parent = gui
addCorner(panel)
addStroke(panel, COL_BORDER)
addPad(panel, 8)

local uiScale = Instance.new("UIScale")
uiScale.Parent = panel

local function updateScale()
	local s = Screen.scale(gui)
	local h = gui.AbsoluteSize.Y
	if h > 16 then
		local maxScale = (h - 16) / PANEL_H
		if s > maxScale then
			s = maxScale
		end
	end
	uiScale.Scale = math.max(0.1, s)
end

updateScale()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)

-- Row 1: Title, role, close button
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 34)
header.BackgroundTransparency = 1
header.Parent = panel

local titleLbl = makeLabel(header, "Admin", 20, COL_TEXT, Enum.Font.Fondamento)
titleLbl.Size = UDim2.fromOffset(60, 34)

local roleLbl = makeLabel(header, "", 12, COL_DIM)
roleLbl.Position = UDim2.fromOffset(62, 2)
roleLbl.Size = UDim2.new(1, -106, 1, -2)

local closeBtn = makeButton(header, "X", 14)
closeBtn.Size = UDim2.fromOffset(40, 34)
closeBtn.Position = UDim2.new(1, -40, 0, 0)

-- Row 2: Target selector
local targetBtn = makeButton(panel, "Target: Me", 13)
targetBtn.Size = UDim2.new(1, 0, 0, 28)
targetBtn.Position = UDim2.fromOffset(0, 38)
targetBtn.TextXAlignment = Enum.TextXAlignment.Left
addPad(targetBtn, 8, 8, 0, 0)

-- Row 3: Tabs bar
local tabsBar = Instance.new("Frame")
tabsBar.Size = UDim2.new(1, 0, 0, 26)
tabsBar.Position = UDim2.fromOffset(0, 70)
tabsBar.BackgroundTransparency = 1
tabsBar.Parent = panel

local tabsLayout = Instance.new("UIListLayout")
tabsLayout.FillDirection = Enum.FillDirection.Horizontal
tabsLayout.Padding = UDim.new(0, 4)
tabsLayout.Parent = tabsBar

-- Row 4: Body container holding grid, form, picker and list views
local body = Instance.new("Frame")
body.Position = UDim2.fromOffset(0, 100)
body.Size = UDim2.new(1, 0, 1, -134)
body.BackgroundTransparency = 1
body.Parent = panel

local gridView = makeScroll(body)
gridView.Size = UDim2.fromScale(1, 1)
addPad(gridView, 1, 8, 1, 1) -- room for the borders and the scroll bar
local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0.5, -8, 0, 38)
gridLayout.CellPadding = UDim2.fromOffset(6, 6)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = gridView

local formView = Instance.new("Frame")
formView.Size = UDim2.fromScale(1, 1)
formView.BackgroundTransparency = 1
formView.Visible = false
formView.Parent = body

local formTitle = makeLabel(formView, "", 13, COL_EMBER)
formTitle.Size = UDim2.new(1, 0, 0, 16)
local formInfo = makeLabel(formView, "", 11, COL_DIM)
formInfo.Position = UDim2.fromOffset(0, 16)
formInfo.Size = UDim2.new(1, 0, 0, 14)

local formFields = makeScroll(formView)
formFields.Position = UDim2.fromOffset(0, 32)
formFields.Size = UDim2.new(1, 0, 1, -66)
local fieldsLayout = Instance.new("UIListLayout")
fieldsLayout.Padding = UDim.new(0, 4)
fieldsLayout.SortOrder = Enum.SortOrder.LayoutOrder
fieldsLayout.Parent = formFields

local formActions = Instance.new("Frame")
formActions.Position = UDim2.new(0, 0, 1, -30)
formActions.Size = UDim2.new(1, 0, 0, 30)
formActions.BackgroundTransparency = 1
formActions.Parent = formView

local sendBtn, sendStroke = makeButton(formActions, "Send", 13)
sendBtn.Size = UDim2.new(0.5, -3, 1, 0)
sendStroke.Color = COL_EMBER

local formBackBtn = makeButton(formActions, "Back", 13)
formBackBtn.Position = UDim2.new(0.5, 3, 0, 0)
formBackBtn.Size = UDim2.new(0.5, -3, 1, 0)

local pickerView = Instance.new("Frame")
pickerView.Size = UDim2.fromScale(1, 1)
pickerView.BackgroundTransparency = 1
pickerView.Visible = false
pickerView.Parent = body

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, -64, 0, 28)
searchBox.BackgroundColor3 = COL_CARD
searchBox.TextColor3 = COL_TEXT
searchBox.PlaceholderColor3 = COL_DIM
searchBox.PlaceholderText = "Search..."
searchBox.Text = ""
searchBox.TextSize = 12
searchBox.Font = Enum.Font.GothamMedium
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.ClearTextOnFocus = false
searchBox.Parent = pickerView
addCorner(searchBox)
addStroke(searchBox, COL_BORDER)
addPad(searchBox, 8, 8, 0, 0)

local pickerBackBtn = makeButton(pickerView, "Back", 13)
pickerBackBtn.Position = UDim2.new(1, -58, 0, 0)
pickerBackBtn.Size = UDim2.fromOffset(58, 28)

local pickerList = makeScroll(pickerView)
pickerList.Position = UDim2.fromOffset(0, 32)
pickerList.Size = UDim2.new(1, 0, 1, -32)
local pickerLayout = Instance.new("UIListLayout")
pickerLayout.Padding = UDim.new(0, 4)
pickerLayout.SortOrder = Enum.SortOrder.LayoutOrder
pickerLayout.Parent = pickerList

local listView = Instance.new("Frame")
listView.Size = UDim2.fromScale(1, 1)
listView.BackgroundTransparency = 1
listView.Visible = false
listView.Parent = body

local listTitle = makeLabel(listView, "", 13, COL_GOLD)
listTitle.Size = UDim2.new(1, -64, 0, 28)

local listBackBtn = makeButton(listView, "Back", 13)
listBackBtn.Position = UDim2.new(1, -58, 0, 0)
listBackBtn.Size = UDim2.fromOffset(58, 28)

local listScroll = makeScroll(listView)
listScroll.Position = UDim2.fromOffset(0, 32)
listScroll.Size = UDim2.new(1, 0, 1, -32)
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 3)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = listScroll

-- Row 5: Footer reply line
local footerLbl = makeLabel(panel, "", 12, COL_TEXT)
footerLbl.Position = UDim2.new(0, 0, 1, -30)
footerLbl.Size = UDim2.new(1, 0, 0, 30)
footerLbl.TextWrapped = true
footerLbl.TextYAlignment = Enum.TextYAlignment.Center

-- Panel state
local currentRole = ""
local activeTab = nil
local activeView = "grid"
local returnView = "grid"
local groupedCmds = {}
local target = { mode = "me", label = "Me", userId = nil }
local footerToken = 0
local sendTimes = {}
local activeForm = nil
local pickerState = nil
local confirmState = {}

local function setFooter(ok, text)
	footerToken += 1
	local myToken = footerToken
	footerLbl.TextColor3 = if ok then COL_GREEN else COL_RED
	footerLbl.Text = text or ""
	task.delay(6, function()
		if footerToken == myToken then
			footerLbl.Text = ""
		end
	end)
end

local function setView(name)
	activeView = name
	gridView.Visible = (name == "grid")
	formView.Visible = (name == "form")
	pickerView.Visible = (name == "picker")
	listView.Visible = (name == "list")
end

local function setOpen(open)
	if currentRole == "" then
		panel.Visible = false
		return
	end
	panel.Visible = open
end

local function resetConfirm(btn)
	local st = confirmState[btn]
	if not st then
		return
	end
	confirmState[btn] = nil
	btn.BackgroundColor3 = st.origColor
	if st.sub then
		st.sub.Visible = true
	end
	if st.main then
		st.main.Text = st.origText
	else
		btn.Text = st.origText
	end
end

-- Run command with rate limit and optional second-tap confirmation
local function tryFireLine(line)
	local now = os.clock()
	local kept = {}
	for _, t in ipairs(sendTimes) do
		if now - t < 1 then
			table.insert(kept, t)
		end
	end
	sendTimes = kept
	if #sendTimes >= 3 then
		setFooter(false, "Slow down (max 3 commands/sec)")
		return false
	end
	table.insert(sendTimes, now)
	AdminRemote:FireServer(line)
	return true
end

local function buildLine(cmd, values)
	local parts = { cmd.Name }
	for i, argKind in ipairs(cmd.Args or {}) do
		if argKind == "player" then
			if target.mode == "me" then
				table.insert(parts, "me")
			elseif target.mode == "all" then
				table.insert(parts, "all")
			else
				table.insert(parts, "id:" .. tostring(target.userId))
			end
		elseif argKind == "others" and target.mode == "all" then
			table.insert(parts, "all")
		elseif argKind == "other" and target.mode == "all" then
			return nil, "One player at a time for this"
		elseif argKind == "other" or argKind == "others" then
			if target.mode ~= "player" or not target.userId then
				return nil, "Pick a player first"
			end
			table.insert(parts, "id:" .. tostring(target.userId))
		elseif argKind == "reason" then
			local v = trim(values[i] or "")
			if v ~= "" then
				table.insert(parts, v)
			end
		elseif argKind == "name" or argKind == "text" then
			local v = trim(values[i] or "")
			if v == "" then
				return nil, "Enter " .. argKind
			end
			table.insert(parts, v)
		elseif NUMBER_ARGS[argKind] then
			local v = trim(values[i] or "")
			if not string.match(v, "^%-?%d+$") then
				return nil, "Enter a whole number"
			end
			table.insert(parts, v)
		elseif PICKER_ARGS[argKind] then
			local v = values[i]
			if not v or v == "" then
				return nil, "Pick " .. argKind
			end
			table.insert(parts, v)
		else
			local v = trim(values[i] or "")
			if v ~= "" then
				table.insert(parts, v)
			end
		end
	end
	return table.concat(parts, " "), nil
end

local function handleConfirmAndSend(btn, mainLbl, subLbl, cmd, values)
	local line, err = buildLine(cmd, values)
	if not line then
		resetConfirm(btn)
		setFooter(false, err)
		return
	end
	if CONFIRM_SET[string.lower(cmd.Name)] then
		local existing = confirmState[btn]
		if existing then
			resetConfirm(btn)
			tryFireLine(line)
			return
		end
		local origText = if mainLbl then mainLbl.Text else btn.Text
		local token = os.clock()
		confirmState[btn] = {
			token = token,
			origColor = btn.BackgroundColor3,
			origText = origText,
			main = mainLbl,
			sub = subLbl,
		}
		btn.BackgroundColor3 = COL_RED
		if subLbl then
			subLbl.Visible = false
		end
		if mainLbl then
			mainLbl.Text = "Sure?"
		else
			btn.Text = "Sure?"
		end
		task.delay(3, function()
			local st = confirmState[btn]
			if st and st.token == token then
				resetConfirm(btn)
			end
		end)
		return
	end
	tryFireLine(line)
end

-- Searchable picker view shared by target and command args
local function renderPickerOptions()
	clearChildren(pickerList, "UIListLayout")
	if not pickerState then
		return
	end
	local query = string.lower(trim(searchBox.Text))
	local options = pickerState.getOptions()
	local order = 0
	for _, opt in ipairs(options) do
		local nameLower = string.lower(opt.Name)
		local idLower = string.lower(tostring(opt.Id))
		if query == "" or string.find(nameLower, query, 1, true) or string.find(idLower, query, 1, true) then
			order += 1
			local row = makeButton(pickerList, opt.Name, 12)
			row.Size = UDim2.new(1, -6, 0, 26)
			row.LayoutOrder = order
			row.TextXAlignment = Enum.TextXAlignment.Left
			addPad(row, 8, 8, 0, 0)
			row.MouseButton1Click:Connect(function()
				local chosen = pickerState.onPick
				pickerState = nil
				chosen(opt)
				setView(returnView)
			end)
		end
	end
end

local function openPicker(getOptions, onPick)
	if activeView ~= "picker" then
		returnView = activeView
	end
	pickerState = { getOptions = getOptions, onPick = onPick }
	searchBox.Text = ""
	renderPickerOptions()
	setView("picker")
end

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	if activeView == "picker" then
		renderPickerOptions()
	end
end)

pickerBackBtn.MouseButton1Click:Connect(function()
	pickerState = nil
	setView(returnView)
end)

listBackBtn.MouseButton1Click:Connect(function()
	setView("grid")
end)

-- Form view for commands with extra arguments
local function openForm(cmd)
	resetConfirm(sendBtn)
	clearChildren(formFields, "UIListLayout")
	formTitle.Text = capFirst(cmd.Name)
	formInfo.Text = cmd.Info or ""

	local values = {}
	local order = 0
	for i, argKind in ipairs(cmd.Args or {}) do
		if argKind ~= "player" and argKind ~= "other" and argKind ~= "others" then
			order += 1
			if PICKER_ARGS[argKind] then
				local btn = makeButton(formFields, "Pick " .. argKind, 12)
				btn.Size = UDim2.new(1, -6, 0, 28)
				btn.LayoutOrder = order
				btn.TextXAlignment = Enum.TextXAlignment.Left
				addPad(btn, 8, 8, 0, 0)
				btn.MouseButton1Click:Connect(function()
					openPicker(function()
						return pickerData[argKind] or {}
					end, function(opt)
						values[i] = opt.Id
						btn.Text = capFirst(argKind) .. ": " .. opt.Name
					end)
				end)
			else
				local box = Instance.new("TextBox")
				box.Size = UDim2.new(1, -6, 0, 28)
				box.LayoutOrder = order
				box.BackgroundColor3 = COL_CARD
				box.TextColor3 = COL_TEXT
				box.PlaceholderColor3 = COL_DIM
				box.TextSize = 12
				box.Font = Enum.Font.GothamMedium
				box.TextXAlignment = Enum.TextXAlignment.Left
				box.ClearTextOnFocus = false
				if argKind == "minutes" then
					box.Text = "10"
				elseif argKind == "days" or NUMBER_ARGS[argKind] then
					box.Text = "1"
				else
					box.Text = ""
				end
				if argKind == "name" then
					box.PlaceholderText = "Username"
				elseif argKind == "reason" then
					box.PlaceholderText = "Reason (optional)"
				else
					box.PlaceholderText = capFirst(argKind)
				end
				values[i] = box.Text
				box:GetPropertyChangedSignal("Text"):Connect(function()
					values[i] = box.Text
				end)
				box.Parent = formFields
				addCorner(box)
				addStroke(box, COL_BORDER)
				addPad(box, 8, 8, 0, 0)
			end
		end
	end

	activeForm = { cmd = cmd, values = values }
	setView("form")
end

sendBtn.MouseButton1Click:Connect(function()
	if activeForm then
		handleConfirmAndSend(sendBtn, nil, nil, activeForm.cmd, activeForm.values)
	end
end)

formBackBtn.MouseButton1Click:Connect(function()
	resetConfirm(sendBtn)
	activeForm = nil
	setView("grid")
end)

-- Grid and tabs rebuilding
local function needsForm(cmd)
	for _, argKind in ipairs(cmd.Args or {}) do
		if argKind ~= "player" and argKind ~= "other" and argKind ~= "others" then
			return true
		end
	end
	return false
end

local function renderGrid()
	for btn in pairs(confirmState) do
		if btn ~= sendBtn then
			confirmState[btn] = nil
		end
	end
	clearChildren(gridView, "UIGridLayout")
	local list = groupedCmds[activeTab] or {}
	for i, cmd in ipairs(list) do
		local btn, stroke = makeButton(gridView, "", 13)
		btn.LayoutOrder = i
		if cmd.Owner then
			stroke.Color = COL_GOLD
		end
		addPad(btn, 6, 6, 3, 3)

		local nameLbl = makeLabel(btn, capFirst(cmd.Name), 13, COL_TEXT)
		nameLbl.Size = UDim2.new(1, 0, 0, 16)

		local infoLbl = makeLabel(btn, cmd.Info or "", 11, COL_DIM)
		infoLbl.Position = UDim2.fromOffset(0, 17)
		infoLbl.Size = UDim2.new(1, 0, 0, 14)

		btn.MouseButton1Click:Connect(function()
			if needsForm(cmd) then
				openForm(cmd)
			else
				handleConfirmAndSend(btn, nameLbl, infoLbl, cmd, {})
			end
		end)
	end
end

local function renderTabs()
	clearChildren(tabsBar, "UIListLayout")
	local firstTab = nil
	local tabButtons = {}
	for i, tabName in ipairs(TAB_ORDER) do
		local list = groupedCmds[tabName]
		if list and #list > 0 then
			if not firstTab then
				firstTab = tabName
			end
			local btn, stroke = makeButton(tabsBar, tabName, 12)
			btn.Size = UDim2.new(0.2, -4, 1, 0)
			btn.LayoutOrder = i
			tabButtons[tabName] = { btn = btn, stroke = stroke }
			btn.MouseButton1Click:Connect(function()
				activeTab = tabName
				for name, pair in pairs(tabButtons) do
					local on = (name == activeTab)
					pair.stroke.Color = if on then COL_EMBER else COL_BORDER
					pair.btn.TextColor3 = if on then COL_EMBER else COL_TEXT
				end
				renderGrid()
				setView("grid")
			end)
		end
	end
	if not activeTab or not tabButtons[activeTab] then
		activeTab = firstTab
	end
	for name, pair in pairs(tabButtons) do
		local on = (name == activeTab)
		pair.stroke.Color = if on then COL_EMBER else COL_BORDER
		pair.btn.TextColor3 = if on then COL_EMBER else COL_TEXT
	end
	renderGrid()
end

-- Target list and player tracking
local function getTargetOptions()
	local opts = {
		{ Id = "me", Name = "Me", mode = "me" },
		{ Id = "all", Name = "Everyone", mode = "all" },
	}
	local others = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		table.insert(others, {
			Id = plr.UserId,
			Name = plr.DisplayName .. " (@" .. plr.Name .. ")",
			DisplayName = plr.DisplayName,
			mode = "player",
		})
	end
	table.sort(others, function(a, b)
		return a.Name < b.Name
	end)
	for _, o in ipairs(others) do
		table.insert(opts, o)
	end
	return opts
end

targetBtn.MouseButton1Click:Connect(function()
	openPicker(getTargetOptions, function(opt)
		if opt.mode == "me" then
			target = { mode = "me", label = "Me", userId = nil }
		elseif opt.mode == "all" then
			target = { mode = "all", label = "Everyone", userId = nil }
		else
			target = { mode = "player", label = opt.DisplayName, userId = opt.Id }
		end
		targetBtn.Text = "Target: " .. target.label
	end)
end)

Players.PlayerAdded:Connect(function()
	if activeView == "picker" and pickerState and pickerState.getOptions == getTargetOptions then
		renderPickerOptions()
	end
end)

Players.PlayerRemoving:Connect(function(plr)
	if target.mode == "player" and target.userId == plr.UserId then
		target = { mode = "me", label = "Me", userId = nil }
		targetBtn.Text = "Target: Me"
	end
	if activeView == "picker" and pickerState and pickerState.getOptions == getTargetOptions then
		renderPickerOptions()
	end
end)

-- Button and F2 toggle
toggleBtn.MouseButton1Click:Connect(function()
	setOpen(not panel.Visible)
end)

closeBtn.MouseButton1Click:Connect(function()
	setOpen(false)
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.F2 and currentRole ~= "" then
		setOpen(not panel.Visible)
	end
end)

-- One tap to bring back the fallen. It shows only while somebody lies there
local reviveBtn, reviveStroke = makeButton(strip, "Revive", 13)
reviveBtn.Name = "Revive"
reviveBtn.Size = UDim2.fromOffset(92, BUTTON_SIZE.Y.Offset)
reviveBtn.AnchorPoint = BUTTON_ANCHOR
reviveBtn.Position = BUTTON_POS + UDim2.fromOffset(0, BUTTON_SIZE.Y.Offset + 6)
reviveBtn.Visible = false
reviveBtn.TextColor3 = COL_GREEN
reviveStroke.Color = COL_GREEN

local function mayRevive()
	for _, cmd in ipairs(groupedCmds.People or {}) do
		if cmd.Name == "revive" then
			return true
		end
	end
	return false
end

local function updateRevive()
	local count = 0
	for _, player in ipairs(Players:GetPlayers()) do
		-- At the card after a run there is nobody to revive
		if player:GetAttribute("Status") == "Downed" and not player:GetAttribute("AtCard") then
			count += 1
		end
	end
	local me = Players.LocalPlayer:GetAttribute("Status") == "Downed"
	reviveBtn.Visible = count > 0 and currentRole ~= "" and mayRevive()
	reviveBtn.Text = if me then "Revive me" elseif count > 1 then "Revive " .. count else "Revive"
end

reviveBtn.MouseButton1Click:Connect(function()
	local me = Players.LocalPlayer:GetAttribute("Status") == "Downed"
	tryFireLine(if me then "revive me" else "revive all")
end)

local function watchStatus(player)
	player:GetAttributeChangedSignal("Status"):Connect(updateRevive)
	player:GetAttributeChangedSignal("AtCard"):Connect(updateRevive)
end
for _, player in ipairs(Players:GetPlayers()) do
	watchStatus(player)
end
Players.PlayerAdded:Connect(watchStatus)
Players.PlayerRemoving:Connect(function()
	task.defer(updateRevive)
end)

-- Server events
AdminRemote.OnClientEvent:Connect(function(kind, a, b)
	if kind == "Role" then
		currentRole = if type(a) == "string" then a else ""
		groupedCmds = {}
		activeForm = nil
		pickerState = nil
		resetConfirm(sendBtn)

		if currentRole == "" then
			toggleBtn.Visible = false
			panel.Visible = false
			roleLbl.Text = ""
			renderTabs()
			setView("grid")
			updateRevive()
			return
		end

		if type(b) == "table" then
			for _, cmd in ipairs(b) do
				if type(cmd) == "table" and cmd.Tab then
					if not groupedCmds[cmd.Tab] then
						groupedCmds[cmd.Tab] = {}
					end
					if cmd.Name == "revive" then -- first in its tab, it is the one in a hurry
						table.insert(groupedCmds[cmd.Tab], 1, cmd)
					else
						table.insert(groupedCmds[cmd.Tab], cmd)
					end
				end
			end
		end

		roleLbl.Text = currentRole
		toggleBtn.Visible = true
		renderTabs()
		setView("grid")
		updateRevive()
	elseif kind == "Reply" then
		setFooter(a == true, tostring(b or ""))
	elseif kind == "List" then
		if currentRole == "" then
			return
		end
		listTitle.Text = tostring(a or "")
		clearChildren(listScroll, "UIListLayout")
		if type(b) == "table" then
			for i, rowText in ipairs(b) do
				local row = makeLabel(listScroll, tostring(rowText), 12, COL_TEXT)
				row.Size = UDim2.new(1, -6, 0, 0)
				row.AutomaticSize = Enum.AutomaticSize.Y
				row.TextWrapped = true
				row.TextTruncate = Enum.TextTruncate.None
				row.LayoutOrder = i
			end
		end
		setView("list")
		setOpen(true)
	end
end)

-- The role may have come before this script listened. Admin.luau answers with it, and stays silent to others
AdminRemote:FireServer("panel ready")
