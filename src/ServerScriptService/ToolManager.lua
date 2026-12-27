-- ToolManager.lua (ServerScriptService/ToolManager)
-- Gives each player their glowing Astro Drill (Slot 1) and playful Star-Pop Blaster (Slot 2),
-- and upgrades their look automatically when purchased in the Shop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PlayerState = require(ServerScriptService:WaitForChild("PlayerState"))

local function weld(partA, partB)
	local w = Instance.new("WeldConstraint")
	w.Part0 = partA
	w.Part1 = partB
	w.Parent = partB
	return w
end

local function makeToolPart(name, size, color, material, shape, parent, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.CanCollide = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = cf
	p.Parent = parent
	return p
end

local function buildDrillTool(level)
	local cfg = GameConfig.Drills[level] or GameConfig.Drills[1]
	local tool = Instance.new("Tool")
	tool.Name = cfg.Name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("ToolKind", "Drill")
	tool:SetAttribute("Level", level)

	local handle = makeToolPart(
		"Handle",
		Vector3.new(0.45, 2.4, 0.45),
		Color3.fromRGB(70, 76, 90),
		Enum.Material.Metal,
		Enum.PartType.Block,
		tool,
		CFrame.new(0, 0, 0)
	)

	-- Glowing drill head / pickaxe crosspiece
	local head = makeToolPart(
		"DrillHead",
		Vector3.new(0.75 + level * 0.12, 0.75 + level * 0.12, 2.2 + level * 0.25),
		cfg.Color,
		Enum.Material.Neon,
		Enum.PartType.Block,
		tool,
		handle.CFrame * CFrame.new(0, 1.15, 0)
	)
	weld(handle, head)

	-- Crystal mining tip cones/blocks
	local tipFront = makeToolPart(
		"TipFront",
		Vector3.new(0.45, 0.45, 0.85),
		Color3.fromRGB(255, 255, 255),
		Enum.Material.Neon,
		Enum.PartType.Block,
		tool,
		head.CFrame * CFrame.new(0, 0, -(1.2 + level * 0.12))
	)
	weld(handle, tipFront)

	local light = Instance.new("PointLight")
	light.Color = cfg.Color
	light.Range = 9
	light.Brightness = 1.6
	light.Parent = head

	tool.GripPos = Vector3.new(0, -0.7, 0)
	return tool
end

local function buildBlasterTool(level)
	local cfg = GameConfig.Blasters[level] or GameConfig.Blasters[1]
	local tool = Instance.new("Tool")
	tool.Name = cfg.Name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("ToolKind", "Blaster")
	tool:SetAttribute("Level", level)

	-- Bright, playful toy/sci-fi bubble blaster silhouette (non-realistic!)
	local handle = makeToolPart(
		"Handle",
		Vector3.new(0.42, 1.1, 0.5),
		Color3.fromRGB(255, 165, 45),
		Enum.Material.SmoothPlastic,
		Enum.PartType.Block,
		tool,
		CFrame.new(0, 0, 0)
	)

	local body = makeToolPart(
		"BlasterBody",
		Vector3.new(0.85, 0.85, 1.9 + level * 0.18),
		Color3.fromRGB(245, 248, 255),
		Enum.Material.SmoothPlastic,
		Enum.PartType.Block,
		tool,
		handle.CFrame * CFrame.new(0, 0.6, -0.55)
	)
	weld(handle, body)

	-- Glowing bubble-orb energy tank on top
	local tank = makeToolPart(
		"BubbleTank",
		Vector3.new(0.95, 0.95, 0.95),
		cfg.Color,
		Enum.Material.Neon,
		Enum.PartType.Ball,
		tool,
		body.CFrame * CFrame.new(0, 0.65, 0.1)
	)
	weld(handle, tank)

	-- Wide glowing bubble ring nozzle at the front
	local nozzle = makeToolPart(
		"Muzzle",
		Vector3.new(0.8, 0.8, 0.55),
		cfg.Color,
		Enum.Material.Neon,
		Enum.PartType.Cylinder,
		tool,
		body.CFrame * CFrame.new(0, 0, -(1.1 + level * 0.09)) * CFrame.Angles(0, math.rad(90), 0)
	)
	weld(handle, nozzle)

	local light = Instance.new("PointLight")
	light.Color = cfg.Color
	light.Range = 9
	light.Brightness = 1.5
	light.Parent = tank

	tool.GripPos = Vector3.new(0, -0.25, 0.25)
	return tool
end

local function refreshPlayerTools(player)
	local profile = PlayerState.Get(player)
	local tries = 0
	while not profile and tries < 25 and player.Parent do
		task.wait(0.2)
		profile = PlayerState.Get(player)
		tries += 1
	end
	if not profile then return end
	local backpack = player:FindFirstChildOfClass("Backpack")
	local char = player.Character
	if not backpack then return end

	local function clearOld(container)
		if not container then return end
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") and (child:GetAttribute("ToolKind") == "Drill" or child:GetAttribute("ToolKind") == "Blaster") then
				child:Destroy()
			end
		end
	end

	clearOld(backpack)
	clearOld(char)

	local drill = buildDrillTool(profile.DrillLevel)
	drill.Parent = backpack

	local blaster = buildBlasterTool(profile.BlasterLevel)
	blaster.Parent = backpack
end

local function hookPlayer(player)
	player.CharacterAdded:Connect(function()
		task.wait(0.25)
		refreshPlayerTools(player)
	end)

	player:GetAttributeChangedSignal("DrillLevel"):Connect(function()
		refreshPlayerTools(player)
	end)

	player:GetAttributeChangedSignal("BlasterLevel"):Connect(function()
		refreshPlayerTools(player)
	end)

	if player.Character then
		task.spawn(function()
			task.wait(0.3)
			refreshPlayerTools(player)
		end)
	end
end

Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	hookPlayer(p)
end
