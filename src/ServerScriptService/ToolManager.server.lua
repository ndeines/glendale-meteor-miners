-- ToolManager.server.lua (ServerScriptService/ToolManager)
-- Builds evolving lightweight 3D visuals for all 20 Drills & 20 Playful Blasters!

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
	if shape then p.Shape = shape end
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
	local style = cfg.Style or 1
	local tool = Instance.new("Tool")
	tool.Name = cfg.Name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("ToolKind", "Drill")
	tool:SetAttribute("Level", level)

	local handle = makeToolPart(
		"Handle",
		Vector3.new(0.45, 2.5, 0.45),
		style >= 4 and Color3.fromRGB(36, 40, 56) or Color3.fromRGB(72, 78, 92),
		Enum.Material.Metal,
		Enum.PartType.Block,
		tool,
		CFrame.new(0, 0, 0)
	)

	-- 5 evolving visual silhouettes across 20 tiers (stays lightweight at 4-6 parts!)
	local head
	if style == 1 then
		-- Classic glowing crystal pickaxe
		head = makeToolPart("Head", Vector3.new(0.65, 0.65, 2.3), cfg.Color, Enum.Material.Neon, Enum.PartType.Block, tool, handle.CFrame * CFrame.new(0, 1.2, 0))
		weld(handle, head)
	elseif style == 2 then
		-- Rotary Auger Drill
		head = makeToolPart("AugerBody", Vector3.new(1.0, 1.0, 1.6), Color3.fromRGB(52, 58, 70), Enum.Material.Metal, Enum.PartType.Block, tool, handle.CFrame * CFrame.new(0, 1.15, -0.4))
		weld(handle, head)
		local bit = makeToolPart("DrillBit", Vector3.new(1.5, 0.75, 0.75), cfg.Color, Enum.Material.Neon, Enum.PartType.Cylinder, tool, head.CFrame * CFrame.new(0, 0, -1.4) * CFrame.Angles(0, math.rad(90), 0))
		weld(handle, bit)
	elseif style == 3 then
		-- Twin-Piston Jackhammer
		head = makeToolPart("HammerCore", Vector3.new(1.25, 0.9, 2.4), cfg.Color, Enum.Material.Neon, Enum.PartType.Block, tool, handle.CFrame * CFrame.new(0, 1.25, -0.2))
		weld(handle, head)
		for _, side in ipairs({ -0.65, 0.65 }) do
			local pod = makeToolPart("Piston", Vector3.new(0.4, 0.4, 2.8), Color3.fromRGB(235, 240, 250), Enum.Material.Metal, Enum.PartType.Block, tool, head.CFrame * CFrame.new(side, 0, -0.25))
			weld(handle, pod)
		end
	elseif style == 4 then
		-- Thermal Saw-Lance
		head = makeToolPart("SawHub", Vector3.new(0.35, 2.1, 2.1), cfg.Color, Enum.Material.Neon, Enum.PartType.Cylinder, tool, handle.CFrame * CFrame.new(0, 1.5, -0.5))
		weld(handle, head)
		local guard = makeToolPart("SawGuard", Vector3.new(0.6, 0.7, 1.6), Color3.fromRGB(45, 48, 60), Enum.Material.Metal, Enum.PartType.Block, tool, handle.CFrame * CFrame.new(0, 1.1, 0.2))
		weld(handle, guard)
	else
		-- Cosmic Core Spire (Tiers 17-20)
		head = makeToolPart("CosmicOrb", Vector3.new(1.3, 1.3, 1.3), cfg.Color, Enum.Material.Neon, Enum.PartType.Ball, tool, handle.CFrame * CFrame.new(0, 1.5, 0))
		weld(handle, head)
		local blade = makeToolPart("StarBlade", Vector3.new(0.45, 0.45, 3.6), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, Enum.PartType.Block, tool, head.CFrame)
		weld(handle, blade)
		local wing = makeToolPart("StarRing", Vector3.new(2.2, 0.35, 0.45), cfg.Color, Enum.Material.Neon, Enum.PartType.Block, tool, head.CFrame)
		weld(handle, wing)
	end

	local light = Instance.new("PointLight")
	light.Color = cfg.Color
	light.Range = 9
	light.Brightness = 1.5
	light.Parent = head

	tool.GripPos = Vector3.new(0, -0.7, 0)
	return tool
end

local function buildBlasterTool(level)
	local cfg = GameConfig.Blasters[level] or GameConfig.Blasters[1]
	local style = cfg.Style or 1
	local tool = Instance.new("Tool")
	tool.Name = cfg.Name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("ToolKind", "Blaster")
	tool:SetAttribute("Level", level)

	-- Bright playful sci-fi bubble/star blaster silhouette (zero realistic gun parts!)
	local handle = makeToolPart(
		"Handle",
		Vector3.new(0.42, 1.1, 0.5),
		Color3.fromRGB(255, 165, 45),
		Enum.Material.SmoothPlastic,
		Enum.PartType.Block,
		tool,
		CFrame.new(0, 0, 0)
	)

	local bodyLen = 1.8 + style * 0.28
	local body = makeToolPart(
		"BlasterBody",
		Vector3.new(0.85 + style * 0.08, 0.85 + style * 0.06, bodyLen),
		style >= 4 and Color3.fromRGB(45, 52, 78) or Color3.fromRGB(245, 248, 255),
		Enum.Material.SmoothPlastic,
		Enum.PartType.Block,
		tool,
		handle.CFrame * CFrame.new(0, 0.6, -0.55)
	)
	weld(handle, body)

	-- Glowing bubble-orb energy tank on top
	local tank = makeToolPart(
		"BubbleTank",
		Vector3.new(0.95 + style * 0.08, 0.95 + style * 0.08, 0.95 + style * 0.08),
		cfg.Color,
		Enum.Material.Neon,
		Enum.PartType.Ball,
		tool,
		body.CFrame * CFrame.new(0, 0.65, 0.1)
	)
	weld(handle, tank)

	-- Front bubble/star emitter rings (twin barrels on higher styles!)
	if style >= 3 then
		for _, side in ipairs({ -0.45, 0.45 }) do
			local nozzle = makeToolPart(
				"Muzzle",
				Vector3.new(0.65, 0.65, 0.65),
				cfg.Color,
				Enum.Material.Neon,
				Enum.PartType.Cylinder,
				tool,
				body.CFrame * CFrame.new(side, 0, -(bodyLen * 0.55)) * CFrame.Angles(0, math.rad(90), 0)
			)
			weld(handle, nozzle)
		end
	else
		local nozzle = makeToolPart(
			"Muzzle",
			Vector3.new(0.85, 0.85, 0.55),
			cfg.Color,
			Enum.Material.Neon,
			Enum.PartType.Cylinder,
			tool,
			body.CFrame * CFrame.new(0, 0, -(bodyLen * 0.55)) * CFrame.Angles(0, math.rad(90), 0)
		)
		weld(handle, nozzle)
	end

	local light = Instance.new("PointLight")
	light.Color = cfg.Color
	light.Range = 9
	light.Brightness = 1.5
	light.Parent = tank

	tool.GripPos = Vector3.new(0, -0.25, 0.25)
	return tool
end

local function refreshPlayerTools(player, autoEquipDefault)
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
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not backpack then return end

	local prevEquippedKind = nil
	if char then
		for _, child in ipairs(char:GetChildren()) do
			if child:IsA("Tool") then
				local k = child:GetAttribute("ToolKind")
				if k == "Drill" or k == "Blaster" then
					prevEquippedKind = k
				end
			end
		end
	end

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

	local drillTool = buildDrillTool(profile.DrillLevel)
	drillTool.Parent = backpack
	local blasterTool = buildBlasterTool(profile.BlasterLevel)
	blasterTool.Parent = backpack

	-- Auto-equip Drill on fresh spawn (if not driving), or restore whichever tool the kid was holding!
	if hum and not hum.SeatPart then
		local desired = prevEquippedKind or (autoEquipDefault and "Drill" or nil)
		if desired == "Drill" then
			pcall(function() hum:EquipTool(drillTool) end)
		elseif desired == "Blaster" then
			pcall(function() hum:EquipTool(blasterTool) end)
		end
	end
end

-- Lightweight 3-part evolving 3D Backpack worn on the player's back!
local function refreshBackpackVisual(player)
	local char = player.Character
	if not char then return end
	local old = char:FindFirstChild("PlayerMiningBackpack")
	if old then old:Destroy() end

	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	if not torso then return end

	local level = player:GetAttribute("BackpackLevel") or 1
	local bpCfg = GameConfig.Backpacks[level] or GameConfig.Backpacks[1]
	local s = bpCfg.Scale or 1.0

	local model = Instance.new("Model")
	model.Name = "PlayerMiningBackpack"

	local mainPack = makeToolPart(
		"PackBody",
		Vector3.new(1.55 * s, 1.85 * s, 0.9 * s),
		bpCfg.Color,
		level >= 11 and Enum.Material.Metal or Enum.Material.SmoothPlastic,
		Enum.PartType.Block,
		model,
		torso.CFrame * CFrame.new(0, 0.05, 0.72 + 0.35 * s)
	)
	weld(torso, mainPack)

	local lid = makeToolPart(
		"PackTrim",
		Vector3.new(1.62 * s, 0.42 * s, 0.96 * s),
		bpCfg.Accent,
		level >= 7 and Enum.Material.Neon or Enum.Material.SmoothPlastic,
		Enum.PartType.Block,
		model,
		mainPack.CFrame * CFrame.new(0, 0.78 * s, 0)
	)
	weld(mainPack, lid)

	local pocket = makeToolPart(
		"PackPocket",
		Vector3.new(1.1 * s, 0.72 * s, 0.32 * s),
		bpCfg.Accent,
		Enum.Material.SmoothPlastic,
		Enum.PartType.Block,
		model,
		mainPack.CFrame * CFrame.new(0, -0.3 * s, 0.48 * s)
	)
	weld(mainPack, pocket)

	model.Parent = char
end

local function hookPlayer(player)
	player.CharacterAdded:Connect(function()
		task.wait(0.25)
		refreshPlayerTools(player, true)
		refreshBackpackVisual(player)
	end)

	player:GetAttributeChangedSignal("DrillLevel"):Connect(function()
		refreshPlayerTools(player, false)
	end)

	player:GetAttributeChangedSignal("BlasterLevel"):Connect(function()
		refreshPlayerTools(player, false)
	end)

	player:GetAttributeChangedSignal("BackpackLevel"):Connect(function()
		refreshBackpackVisual(player)
	end)

	if player.Character then
		task.spawn(function()
			task.wait(0.3)
			refreshPlayerTools(player, true)
			refreshBackpackVisual(player)
		end)
	end
end

Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	hookPlayer(p)
end
