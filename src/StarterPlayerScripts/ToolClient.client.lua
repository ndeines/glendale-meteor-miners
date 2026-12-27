-- ToolClient.client.lua (StarterPlayer/StarterPlayerScripts/ToolClient)
-- Handles clicking/tapping with the Astro Drill (mining meteors) and
-- Star-Pop Bubble Blaster (popping Crater Monsters & Bosses)!
-- v5.1: Cleans up destroyed tool references & avoids duplicate container listeners.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local MineHit = Remotes:WaitForChild("MineHit")
local FireBlaster = Remotes:WaitForChild("FireBlaster")

local hookedTools = {}
local watchedContainers = {}

local function hookTool(tool)
	if not tool:IsA("Tool") or hookedTools[tool] then return end
	local kind = tool:GetAttribute("ToolKind")
	if kind ~= "Drill" and kind ~= "Blaster" then return end
	hookedTools[tool] = true

	tool.Destroying:Connect(function()
		hookedTools[tool] = nil
	end)

	tool.Activated:Connect(function()
		if kind == "Drill" then
			local targetMeteor = nil
			local hitPart = mouse.Target
			if hitPart then
				local model = hitPart:FindFirstAncestorOfClass("Model")
				if model and model:GetAttribute("IsMeteor") then
					targetMeteor = model
				end
			end
			MineHit:FireServer(targetMeteor)
		elseif kind == "Blaster" then
			local aimPos = mouse.Hit and mouse.Hit.Position
			if not aimPos then
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				if hrp then
					aimPos = hrp.Position + hrp.CFrame.LookVector * 80
				end
			end
			if aimPos then
				FireBlaster:FireServer(aimPos)
			end
		end
	end)
end

local function watchContainer(container)
	if not container or watchedContainers[container] then return end
	watchedContainers[container] = true
	for _, ch in ipairs(container:GetChildren()) do
		hookTool(ch)
	end
	container.ChildAdded:Connect(hookTool)
	container.Destroying:Connect(function()
		watchedContainers[container] = nil
	end)
end

local function onChar(char)
	watchContainer(char)
	local bp = player:WaitForChild("Backpack", 10)
	if bp then watchContainer(bp) end
end

if player.Character then onChar(player.Character) end
player.CharacterAdded:Connect(onChar)
