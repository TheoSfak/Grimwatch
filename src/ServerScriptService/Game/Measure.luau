-- Tells the Roblox dashboard how far newcomers get, without names: Creator Hub, Analytics, Funnel.
-- Roblox takes such notes only from published servers, so in Studio they are just printed.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Measure = {}

-- In this order. A step counts only after the one before it, because Roblox takes a later step as
-- proof of all earlier ones
local STEPS = {
	"Arrived in the lobby",
	"On a wagon",
	"In the keep",
	"First log",
	"Fed the fire",
	"First night begins",
	"First night survived",
}
Measure.Steps = { Lobby = 1, Wagon = 2, Keep = 3, Log = 4, Fire = 5, Night = 6, Dawn = 7 }

local reached = {} -- player -> the last step on this server. Only newcomers are in here

local function send(kind, method, ...)
	if RunService:IsStudio() then
		print("[Grimwatch] Measured " .. kind .. ":", select(2, ...))
		return
	end
	local ok, problem = pcall(AnalyticsService[method], AnalyticsService, ...)
	if not ok then
		warn("[Grimwatch] Not measured: " .. tostring(problem))
	end
end

-- first: the step of this newcomer at the start of this server
function Measure.begin(player, first)
	reached[player] = first
	send("step", "LogOnboardingFunnelStepEvent", player, first, STEPS[first])
end

function Measure.step(player, number)
	if reached[player] == number - 1 then
		reached[player] = number
		send("step", "LogOnboardingFunnelStepEvent", player, number, STEPS[number])
	end
end

-- Anything else worth counting. about: one word that sorts the numbers
function Measure.event(player, name, value, about)
	send("event", "LogCustomEvent", player, name, value or 1, about and { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = about } or nil)
end

Players.PlayerRemoving:Connect(function(player)
	reached[player] = nil
end)

return Measure
