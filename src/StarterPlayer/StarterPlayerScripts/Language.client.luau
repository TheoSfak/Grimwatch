-- The game in Greek (Greek.luau). Roblox itself has no Greek, so most Greek players have an English
-- account: the language of the device counts too. The button in the book changes it, and the server
-- keeps the choice (attribute "Lang", Profile.luau).

local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Greek = require(ReplicatedStorage:WaitForChild("Greek"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local locale = player.LocaleId
local ours = locale:sub(1, 2) == "el" or LocalizationService.SystemLocaleId:sub(1, 2) == "el"

-- The words ------------------------------------------------------------------------------

local entries = {}
local known = {}
local function add(source, greek)
	if not known[source] then
		known[source] = true
		-- The translation goes under the player's own language, whatever that is
		table.insert(entries, { Key = "", Source = source, Context = "", Example = "", Values = { [locale] = greek } })
	end
end

-- Prices are written as "2 Log, 1 Iron Ore". A list inside another text is only found as a whole,
-- so every price in Config gets its own line
local function addPrice(cost, order)
	local english, greek = {}, {}
	for _, id in order do
		if cost[id] then
			table.insert(english, cost[id] .. " " .. Config.Items[id].Name)
			table.insert(greek, cost[id] .. " " .. Greek.Many[id])
		end
	end
	add(table.concat(english, ", "), table.concat(greek, ", "))
end

local function findPrices(value)
	local price = next(value) ~= nil
	for id, amount in value do
		if type(amount) == "table" then
			findPrices(amount)
		end
		price = price and type(amount) == "number" and Greek.Many[id] ~= nil
	end
	if price then
		addPrice(value, Config.StockItems)
	end
end

for source, greek in Greek.Texts do
	add(source, greek)
end
-- Levels are written I, II, III. In the Greek letters that is hard to read, so there they are 1, 2, 3
for level, roman in { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X" } do
	for source, greek in Greek.Levels do
		add((source:gsub("#", roman)), (greek:gsub("#", tostring(level))))
	end
end
for id, item in Config.Items do
	add(item.Name .. " {1}/{2}", (Greek.Texts[item.Name] or item.Name) .. " {1}/{2}") -- what a recipe needs
end
findPrices(Config)
addPrice(Config.Oathstone.Cost, { "Coal", "Iron" })

local localTable = Instance.new("LocalizationTable")
localTable.Name = "Greek"
localTable.SourceLocaleId = "en"

-- The letters ----------------------------------------------------------------------------
-- The fonts of the game have no Greek letters, or only a few of them

local TITLE = Font.new(Font.fromEnum(Enum.Font.Garamond).Family, Enum.FontWeight.Bold)
local FONTS = {
	[Enum.Font.Fondamento] = TITLE,
	[Enum.Font.Gotham] = Font.fromEnum(Enum.Font.SourceSans),
	[Enum.Font.GothamMedium] = Font.fromEnum(Enum.Font.SourceSansSemibold),
	[Enum.Font.GothamBold] = Font.fromEnum(Enum.Font.SourceSansBold),
}
local before = setmetatable({}, { __mode = "k" }) -- text -> its own font

local function translated(thing)
	local gui = thing:FindFirstAncestorWhichIsA("LayerCollector")
	return not gui or gui.AutoLocalize
end

local shown = "en"

local function dress(thing)
	if not (thing:IsA("TextLabel") or thing:IsA("TextButton")) then
		return
	end
	if shown == "el" then
		local font = FONTS[thing.Font]
		if font and translated(thing) then
			before[thing] = thing.FontFace
			thing.FontFace = font
		end
	elseif before[thing] then
		thing.FontFace = before[thing]
		before[thing] = nil
	end
end

-- What is on the screen already only changes when it is asked again
local function askAgain(gui)
	if (gui:IsA("LayerCollector") or gui:IsA("ProximityPrompt")) and gui.AutoLocalize then
		gui.AutoLocalize = false
		gui.AutoLocalize = true
	end
end

local function apply()
	local wanted = player:GetAttribute("Lang") or (ours and "el") or "en"
	if wanted == shown then
		return
	end
	shown = wanted
	ReplicatedStorage:SetAttribute("Language", wanted) -- on this computer only, for the button in the book
	localTable:SetEntries(wanted == "el" and entries or {})
	localTable.Parent = LocalizationService
	for _, place in { playerGui, workspace } do
		for _, thing in place:GetDescendants() do
			dress(thing)
			askAgain(thing)
		end
	end
end

for _, place in { playerGui, workspace } do
	place.DescendantAdded:Connect(function(thing)
		if shown == "el" then
			dress(thing)
		end
	end)
end
player:GetAttributeChangedSignal("Lang"):Connect(apply)
apply()
