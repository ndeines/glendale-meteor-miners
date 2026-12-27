-- SlimeBattleManager.server.lua (ServerScriptService/SlimeBattleManager)
-- Spawns menacing dark-armored Crater Monsters across Glendale (visually distinct from
-- bright crystal meteors!) + the towering OBSIDIAN DREAD TITAN Boss at Nibley Park!
-- All creatures use lightweight anchored CFrame animation for silky multiplayer FPS.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PlayerState = require(ServerScriptService:WaitForChild("PlayerState"))
local CombatBridge = require(ServerScriptService:WaitForChild("CombatBridge"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local FireBlaster = Remotes:WaitForChild("FireBlaster")
local BossAlert = Remotes:WaitForChild("BossAlert")
local VisualFX = Remotes:WaitForChild("VisualFX")

local monstersFolder = Instance.new("Folder")
monstersFolder.Name = "CraterMonsters"
monstersFolder.Parent = workspace

-- Dark, distinctive monster archetypes per Glendale zone (NOT pastel glowing balls!)
local MONSTER_ZONES = {
	{
		Name = "Crater Scuttler",
		MinX = -555, MaxX = -415, MinZ = -150, MaxZ = 125,
		HP = 75, Reward = 55, Scale = 1.0,
		ArmorColor = Color3.fromRGB(34, 38, 44),
		SpikeColor = Color3.fromRGB(58, 66, 56),
		EyeColor = Color3.fromRGB(115, 255, 45), -- Acid venom green eyes!
	},
	{
		Name = "Obsidian Stalker",
		MinX = -320, MaxX = 320, MinZ = -225, MaxZ = 300,
		HP = 185, Reward = 140, Scale = 1.25,
		ArmorColor = Color3.fromRGB(28, 26, 36),
		SpikeColor = Color3.fromRGB(62, 46, 54),
		EyeColor = Color3.fromRGB(255, 115, 20), -- Fierce ember orange eyes!
	},
	{
		Name = "Nibley Iron Ravager",
		MinX = 395, MaxX = 555, MinZ = -200, MaxZ = 65,
		HP = 420, Reward = 340, Scale = 1.48,
		ArmorColor = Color3.fromRGB(24, 24, 28),
		SpikeColor = Color3.fromRGB(88, 28, 32),
		EyeColor = Color3.fromRGB(255, 35, 45), -- Crimson predator eyes!
	},
	{
		Name = "Verdugo Void Reaver",
		MinX = -480, MaxX = 480, MinZ = -405, MaxZ = -295,
		HP = 950, Reward = 820, Scale = 1.72,
		ArmorColor = Color3.fromRGB(16, 14, 24),
		SpikeColor = Color3.fromRGB(72, 20, 48),
		EyeColor = Color3.fromRGB(255, 25, 90), -- Fiery shadow-red eyes!
	},
}

local activeBoss = nil
local bossContributors = {}

local function makeMonsterPart(model, name, size, color, material, shape, canCollide, transparency)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.Slate
	if shape then p.Shape = shape end
	p.Anchored = true
	p.CanCollide = canCollide or false
	p.Transparency = transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local function updateMonsterBar(model)
	local body = model.PrimaryPart
	if not body then return end
	local hp = model:GetAttribute("Health") or 0
	local maxHp = model:GetAttribute("MaxHealth") or 1
	local bb = body:FindFirstChild("MonsterBillboard")
	if not bb then return end
	local fill = bb:FindFirstChild("BarBg") and bb.BarBg:FindFirstChild("Fill")
	if fill then
		fill.Size = UDim2.new(math.clamp(hp / maxHp, 0, 1), 0, 1, 0)
	end
	if model:GetAttribute("IsBoss") then
		BossAlert:FireAllClients("Update", {
			HP = math.max(0, math.ceil(hp)),
			MaxHP = maxHp,
			Name = model:GetAttribute("DisplayName") or "OBSIDIAN DREAD TITAN",
		})
	end
end

-- Builds a menacing dark-armored horned Crater Monster or towering Dread Titan Boss!
local function createMonsterModel(cfg, x, z, isBoss)
	local s = isBoss and 3.6 or cfg.Scale
	local y = GameConfig.GetGroundY(x, z) + (isBoss and 11.5 or (3.2 * s))

	local model = Instance.new("Model")
	model.Name = isBoss and "NibleyDreadBoss" or "CraterMonster"
	model:SetAttribute("DisplayName", cfg.Name)
	model:SetAttribute("Health", cfg.HP)
	model:SetAttribute("MaxHealth", cfg.HP)
	model:SetAttribute("Reward", cfg.Reward)
	model:SetAttribute("IsBoss", isBoss or false)
	model:SetAttribute("BaseX", x)
	model:SetAttribute("BaseZ", z)
	model:SetAttribute("Phase", math.random() * 6.28)
	model:SetAttribute("Scale", s)
	model:SetAttribute("EyeColor", cfg.EyeColor)

	-- Dark armored torso / carapace (matte Slate & CorrodedMetal — looks scary & heavy!)
	local body = makeMonsterPart(
		model,
		"Body",
		isBoss and Vector3.new(11, 13, 8.5) or Vector3.new(4.2 * s, 3.0 * s, 5.2 * s),
		cfg.ArmorColor,
		Enum.Material.Slate,
		Enum.PartType.Block,
		true,
		0
	)
	body.CFrame = CFrame.new(x, y, z)

	-- Head / Armored Skull
	makeMonsterPart(
		model,
		"Head",
		isBoss and Vector3.new(7.5, 6.2, 7.0) or Vector3.new(3.2 * s, 2.4 * s, 3.0 * s),
		Color3.fromRGB(20, 20, 26),
		Enum.Material.CorrodedMetal,
		Enum.PartType.Block,
		false,
		0
	)

	-- Angry slanted glowing slit eyes (menacing neon slits!)
	makeMonsterPart(model, "EyeL", isBoss and Vector3.new(2.2, 0.75, 0.4) or Vector3.new(0.95 * s, 0.35 * s, 0.25 * s), cfg.EyeColor, Enum.Material.Neon, Enum.PartType.Block)
	makeMonsterPart(model, "EyeR", isBoss and Vector3.new(2.2, 0.75, 0.4) or Vector3.new(0.95 * s, 0.35 * s, 0.25 * s), cfg.EyeColor, Enum.Material.Neon, Enum.PartType.Block)

	-- Jagged Fangs / Snarling Jaw
	makeMonsterPart(model, "Jaw", isBoss and Vector3.new(5.2, 1.4, 1.0) or Vector3.new(2.1 * s, 0.55 * s, 0.4 * s), Color3.fromRGB(235, 225, 200), Enum.Material.Slate, Enum.PartType.Block)

	-- Sweeping Dark Horns (2 sharp horns!)
	makeMonsterPart(model, "HornL", isBoss and Vector3.new(1.5, 6.5, 1.5) or Vector3.new(0.55 * s, 2.2 * s, 0.55 * s), cfg.SpikeColor, Enum.Material.Metal, Enum.PartType.Block)
	makeMonsterPart(model, "HornR", isBoss and Vector3.new(1.5, 6.5, 1.5) or Vector3.new(0.55 * s, 2.2 * s, 0.55 * s), cfg.SpikeColor, Enum.Material.Metal, Enum.PartType.Block)

	-- Dorsal Back Spikes
	makeMonsterPart(model, "Spine1", isBoss and Vector3.new(2.0, 5.2, 2.0) or Vector3.new(0.8 * s, 2.0 * s, 0.8 * s), cfg.SpikeColor, Enum.Material.Metal, Enum.PartType.Block)
	makeMonsterPart(model, "Spine2", isBoss and Vector3.new(1.8, 4.4, 1.8) or Vector3.new(0.7 * s, 1.6 * s, 0.7 * s), cfg.SpikeColor, Enum.Material.Metal, Enum.PartType.Block)

	if isBoss then
		-- Towering Boss extras: Molten glowing chest core, giant armored clawed arms & legs, storm pillar!
		makeMonsterPart(model, "MagmaCore", Vector3.new(4.8, 5.4, 1.4), Color3.fromRGB(255, 55, 25), Enum.Material.Neon, Enum.PartType.Block)
		makeMonsterPart(model, "ArmL", Vector3.new(3.4, 12.0, 3.4), cfg.ArmorColor, Enum.Material.CorrodedMetal, Enum.PartType.Block)
		makeMonsterPart(model, "ArmR", Vector3.new(3.4, 12.0, 3.4), cfg.ArmorColor, Enum.Material.CorrodedMetal, Enum.PartType.Block)
		makeMonsterPart(model, "ClawL", Vector3.new(3.8, 2.6, 4.4), Color3.fromRGB(255, 65, 30), Enum.Material.Neon, Enum.PartType.Block)
		makeMonsterPart(model, "ClawR", Vector3.new(3.8, 2.6, 4.4), Color3.fromRGB(255, 65, 30), Enum.Material.Neon, Enum.PartType.Block)
		makeMonsterPart(model, "LegL", Vector3.new(3.8, 9.0, 3.8), Color3.fromRGB(20, 20, 24), Enum.Material.Slate, Enum.PartType.Block)
		makeMonsterPart(model, "LegR", Vector3.new(3.8, 9.0, 3.8), Color3.fromRGB(20, 20, 24), Enum.Material.Slate, Enum.PartType.Block)

		-- Dramatic crimson boss beacon visible across Glendale!
		local beacon = makeMonsterPart(model, "SkyBeacon", Vector3.new(270, 7, 7), Color3.fromRGB(255, 40, 35), Enum.Material.Neon, Enum.PartType.Cylinder, false, 0.65)
		beacon.CFrame = CFrame.new(x, y + 135, z) * CFrame.Angles(0, 0, math.rad(90))
	else
		-- 4 Spider-like Armored Legs for creepy skittering prowl!
		for i = 1, 4 do
			makeMonsterPart(
				model,
				"Leg" .. tostring(i),
				Vector3.new(0.75 * s, 3.0 * s, 0.75 * s),
				Color3.fromRGB(22, 22, 28),
				Enum.Material.Metal,
				Enum.PartType.Block
			)
		end
	end

	local light = Instance.new("PointLight")
	light.Color = cfg.EyeColor
	light.Brightness = isBoss and 3.8 or 1.4
	light.Range = isBoss and 55 or 14
	light.Parent = body

	-- Dark menacing nameplate + crimson health bar
	local bb = Instance.new("BillboardGui")
	bb.Name = "MonsterBillboard"
	bb.Size = UDim2.new(0, isBoss and 250 or 155, 0, isBoss and 58 or 42)
	bb.StudsOffset = Vector3.new(0, isBoss and 15.5 or (3.6 * s + 2.5), 0)
	bb.MaxDistance = isBoss and 520 or 130
	bb.AlwaysOnTop = isBoss or false
	bb.Parent = body

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 22)
	title.BackgroundTransparency = 1
	title.Text = isBoss and ("💀 " .. cfg.Name) or cfg.Name
	title.TextColor3 = isBoss and Color3.fromRGB(255, 95, 75) or Color3.fromRGB(255, 220, 215)
	title.TextStrokeTransparency = 0.1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Parent = bb

	local barBg = Instance.new("Frame")
	barBg.Name = "BarBg"
	barBg.Size = UDim2.new(0.92, 0, 0, isBoss and 14 or 10)
	barBg.Position = UDim2.new(0.04, 0, 0, 24)
	barBg.BackgroundColor3 = Color3.fromRGB(16, 12, 18)
	barBg.BorderSizePixel = 0
	barBg.Parent = bb
	local c1 = Instance.new("UICorner")
	c1.CornerRadius = UDim.new(0, 5)
	c1.Parent = barBg

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = isBoss and Color3.fromRGB(255, 45, 45) or cfg.EyeColor
	fill.BorderSizePixel = 0
	fill.Parent = barBg
	local c2 = Instance.new("UICorner")
	c2.CornerRadius = UDim.new(0, 5)
	c2.Parent = fill

	model.PrimaryPart = body
	model.Parent = monstersFolder
	return model
end

local function spawnRandomMonster()
	local zCfg = MONSTER_ZONES[math.random(1, #MONSTER_ZONES)]
	local x = math.random(zCfg.MinX, zCfg.MaxX)
	local z = math.random(zCfg.MinZ, zCfg.MaxZ)
	-- Keep Brand Blvd HQ Plaza safe!
	if math.abs(x) < 150 and z > -70 and z < 170 then
		x = 460
		z = -70
	end
	createMonsterModel(zCfg, x, z, false)
end

local function damageMonster(monsterModel, player, damage, hitPos)
	if not monsterModel or not monsterModel.Parent or monsterModel.Parent ~= monstersFolder then return end
	if monsterModel:GetAttribute("Defeated") then return end

	local body = monsterModel.PrimaryPart
	if not body then return end

	local hp = (monsterModel:GetAttribute("Health") or 0) - damage
	monsterModel:SetAttribute("Health", hp)
	updateMonsterBar(monsterModel)

	local isBoss = monsterModel:GetAttribute("IsBoss") == true
	if isBoss and player then
		bossContributors[player] = (bossContributors[player] or 0) + damage
	end

	local eyeColor = monsterModel:GetAttribute("EyeColor") or Color3.fromRGB(255, 65, 45)
	VisualFX:FireAllClients("MineSparks", {
		Position = hitPos or body.Position,
		Color = eyeColor,
	})

	if hp <= 0 then
		monsterModel:SetAttribute("Defeated", true)
		local pos = body.Position
		local mult = CombatBridge.MonsterCreditMult or 1.0
		local reward = math.floor((monsterModel:GetAttribute("Reward") or 60) * mult)

		if isBoss then
			for contributor, _ in pairs(bossContributors) do
				if contributor and contributor.Parent == Players then
					PlayerState.AddCredits(contributor, reward, pos, "DREAD TITAN BANISHED!")
					PlayerState.RecordSlime(contributor)
				end
			end
			if player and not bossContributors[player] then
				PlayerState.AddCredits(player, reward, pos, "DREAD TITAN BANISHED!")
			end
			bossContributors = {}
			activeBoss = nil
			BossAlert:FireAllClients("Defeated", { Winner = player and player.Name or "Glendale Team" })
			VisualFX:FireAllClients("MeteorBurst", { Position = pos, Color = Color3.fromRGB(255, 95, 35), Size = 28 })
		else
			local reason = mult > 1 and "Alien Invader Banished (2x!)" or "Monster Banished!"
			if player then
				PlayerState.AddCredits(player, reward, pos, reason)
				PlayerState.RecordSlime(player)
			end
			VisualFX:FireAllClients("MeteorBurst", { Position = pos, Color = eyeColor, Size = 10 })
		end

		monsterModel:Destroy()
	end
end

CombatBridge.DamageSlime = damageMonster

-- Playful plasma bubble/star projectile simulation (server-authoritative)
local function fireProjectile(player, origin, dir, cfg)
	if dir.Magnitude < 0.001 then return end
	dir = dir.Unit

	local speed = cfg.Speed or 165
	local maxDist = cfg.MaxDist or 190
	local damage = cfg.Damage or 30
	local splash = cfg.SplashRadius or 0
	local color = cfg.Color or Color3.fromRGB(70, 225, 255)
	local radius = cfg.Radius or 1.4

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	if player.Character then table.insert(ignore, player.Character) end
	local profile = PlayerState.Get(player)
	if profile and profile.ActiveVehicle then table.insert(ignore, profile.ActiveVehicle) end
	local dogsFolder = workspace:FindFirstChild("NeighborhoodDogs")
	if dogsFolder then table.insert(ignore, dogsFolder) end
	rayParams.FilterDescendantsInstances = ignore

	local result = workspace:Raycast(origin, dir * maxDist, rayParams)
	local endPos = result and result.Position or (origin + dir * maxDist)
	local travelDist = (endPos - origin).Magnitude
	local travelTime = math.clamp(travelDist / speed, 0.04, 1.0)

	VisualFX:FireAllClients("BubbleShot", {
		From = origin,
		To = endPos,
		Duration = travelTime,
		Color = color,
		Radius = radius,
	})

	task.delay(travelTime, function()
		local hitTarget = result and result.Instance
		local hitSomething = false

		if hitTarget then
			local model = hitTarget:FindFirstAncestorOfClass("Model")
			if model and model.Parent == monstersFolder then
				damageMonster(model, player, damage, endPos)
				hitSomething = true
			elseif model and Players:GetPlayerFromCharacter(model) then
				-- Playful non-violent friend bounce (zero damage!)
				local otherPlr = Players:GetPlayerFromCharacter(model)
				if otherPlr and otherPlr ~= player then
					local hrp = model:FindFirstChild("HumanoidRootPart")
					if hrp then
						hrp.AssemblyLinearVelocity = hrp.AssemblyLinearVelocity + Vector3.new(0, 40, 0)
					end
					VisualFX:FireAllClients("MeteorBurst", { Position = endPos, Color = color, Size = 5 })
					hitSomething = true
				end
			end
		end

		local checkRadius = math.max(splash, 6.0)
		for _, mob in ipairs(monstersFolder:GetChildren()) do
			local body = mob.PrimaryPart
			if body and (body.Position - endPos).Magnitude <= (checkRadius + body.Size.X * 0.55) then
				if not hitSomething or splash > 0 then
					damageMonster(mob, player, splash > 0 and damage or math.floor(damage * 0.85), body.Position)
					hitSomething = true
				end
			end
		end

		if splash > 0 then
			VisualFX:FireAllClients("ImpactRing", { Position = endPos, Color = color, Size = splash * 1.4 })
		end
	end)
end

CombatBridge.FireProjectile = fireProjectile

local lastShotTime = {}
FireBlaster.OnServerEvent:Connect(function(player, aimPos)
	if typeof(aimPos) ~= "Vector3" then return end
	local profile = PlayerState.Get(player)
	if not profile then return end
	local cfg = GameConfig.Blasters[profile.BlasterLevel] or GameConfig.Blasters[1]

	local now = os.clock()
	if lastShotTime[player] and (now - lastShotTime[player]) < (cfg.Cooldown * 0.85) then
		return
	end
	lastShotTime[player] = now

	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local origin = hrp.Position + Vector3.new(0, 1.5, 0)
	local baseDir = aimPos - origin
	if baseDir.Magnitude < 1 then
		baseDir = hrp.CFrame.LookVector
	else
		baseDir = baseDir.Unit
	end

	local count = cfg.Projectiles or 1
	for i = 1, count do
		local spreadAngle = 0
		if count > 1 then
			spreadAngle = math.rad((i - (count + 1) / 2) * 7.5)
		end
		local shotDir = (CFrame.lookAt(Vector3.zero, baseDir) * CFrame.Angles(0, spreadAngle, 0)).LookVector
		fireProjectile(player, origin + shotDir * 2.5, shotDir, {
			Damage = cfg.Damage,
			Speed = cfg.Speed,
			SplashRadius = cfg.SplashRadius,
			Color = cfg.Color,
			Radius = cfg.Style >= 4 and 2.1 or 1.35,
		})
	end
end)

-- Creepy skittering & stomping monster animation loop (anchored CFrame = zero physics lag!)
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	for _, mob in ipairs(monstersFolder:GetChildren()) do
		local body = mob.PrimaryPart
		if body and not mob:GetAttribute("Defeated") then
			local bx = mob:GetAttribute("BaseX") or 0
			local bz = mob:GetAttribute("BaseZ") or 0
			local phase = mob:GetAttribute("Phase") or 0
			local s = mob:GetAttribute("Scale") or 1
			local isBoss = mob:GetAttribute("IsBoss") == true

			local wanderR = isBoss and 26 or 18
			local spd = isBoss and 0.55 or 1.15
			local x = bx + math.sin(elapsed * spd + phase) * wanderR
			local z = bz + math.cos(elapsed * spd * 0.82 + phase) * wanderR
			local groundY = GameConfig.GetGroundY(x, z)

			local dx = math.cos(elapsed * spd + phase)
			local dz = -math.sin(elapsed * spd * 0.82 + phase)

			if isBoss then
				-- Heavy menacing stomp!
				local stomp = math.abs(math.sin(elapsed * 2.6)) * 1.6
				local lean = math.sin(elapsed * 2.6) * math.rad(5)
				local pos = Vector3.new(x, groundY + 12.0 + stomp, z)
				local cf = CFrame.lookAt(pos, pos + Vector3.new(dx, 0, dz)) * CFrame.Angles(0, 0, lean)
				body.CFrame = cf

				local head = mob:FindFirstChild("Head")
				if head then head.CFrame = cf * CFrame.new(0, 9.2, -1.0) end
				local eyeL = mob:FindFirstChild("EyeL")
				local eyeR = mob:FindFirstChild("EyeR")
				if eyeL and eyeR then
					eyeL.CFrame = cf * CFrame.new(-1.8, 9.8, -4.5) * CFrame.Angles(0, 0, math.rad(-14))
					eyeR.CFrame = cf * CFrame.new( 1.8, 9.8, -4.5) * CFrame.Angles(0, 0, math.rad( 14))
				end
				local jaw = mob:FindFirstChild("Jaw")
				if jaw then jaw.CFrame = cf * CFrame.new(0, 7.2, -4.3) end
				local hornL = mob:FindFirstChild("HornL")
				local hornR = mob:FindFirstChild("HornR")
				if hornL and hornR then
					hornL.CFrame = cf * CFrame.new(-3.8, 13.5, -1.2) * CFrame.Angles(math.rad(-20), 0, math.rad(28))
					hornR.CFrame = cf * CFrame.new( 3.8, 13.5, -1.2) * CFrame.Angles(math.rad(-20), 0, math.rad(-28))
				end
				local sp1 = mob:FindFirstChild("Spine1")
				local sp2 = mob:FindFirstChild("Spine2")
				if sp1 and sp2 then
					sp1.CFrame = cf * CFrame.new(0, 5.5, 4.6) * CFrame.Angles(math.rad(-35), 0, 0)
					sp2.CFrame = cf * CFrame.new(0, 0.5, 4.8) * CFrame.Angles(math.rad(-45), 0, 0)
				end
				local core = mob:FindFirstChild("MagmaCore")
				if core then core.CFrame = cf * CFrame.new(0, 1.0, -4.2) end

				local swing = math.sin(elapsed * 2.6) * math.rad(26)
				local armL = mob:FindFirstChild("ArmL")
				local armR = mob:FindFirstChild("ArmR")
				local clawL = mob:FindFirstChild("ClawL")
				local clawR = mob:FindFirstChild("ClawR")
				if armL and armR and clawL and clawR then
					local aLCF = cf * CFrame.new(-7.4, 2.0, -0.5) * CFrame.Angles(swing, 0, math.rad(12))
					local aRCF = cf * CFrame.new( 7.4, 2.0, -0.5) * CFrame.Angles(-swing, 0, math.rad(-12))
					armL.CFrame = aLCF
					armR.CFrame = aRCF
					clawL.CFrame = aLCF * CFrame.new(0, -6.4, -0.8)
					clawR.CFrame = aRCF * CFrame.new(0, -6.4, -0.8)
				end
				local legL = mob:FindFirstChild("LegL")
				local legR = mob:FindFirstChild("LegR")
				if legL and legR then
					legL.CFrame = cf * CFrame.new(-3.2, -8.5, 0) * CFrame.Angles(-swing * 0.7, 0, 0)
					legR.CFrame = cf * CFrame.new( 3.2, -8.5, 0) * CFrame.Angles( swing * 0.7, 0, 0)
				end
				local beacon = mob:FindFirstChild("SkyBeacon")
				if beacon then
					beacon.CFrame = CFrame.new(x, groundY + 135, z) * CFrame.Angles(0, 0, math.rad(90))
				end
			else
				-- Skittering dark Crater Monster!
				local skitter = math.sin(elapsed * 8.5 + phase)
				local bob = math.abs(skitter) * (0.45 * s)
				local pos = Vector3.new(x, groundY + 2.6 * s + bob, z)
				local cf = CFrame.lookAt(pos, pos + Vector3.new(dx, 0, dz)) * CFrame.Angles(0, 0, skitter * math.rad(6))
				body.CFrame = cf

				local head = mob:FindFirstChild("Head")
				if head then head.CFrame = cf * CFrame.new(0, 0.55 * s, -3.2 * s) end
				local eyeL = mob:FindFirstChild("EyeL")
				local eyeR = mob:FindFirstChild("EyeR")
				if eyeL and eyeR then
					eyeL.CFrame = cf * CFrame.new(-0.85 * s, 0.9 * s, -4.7 * s) * CFrame.Angles(0, 0, math.rad(-16))
					eyeR.CFrame = cf * CFrame.new( 0.85 * s, 0.9 * s, -4.7 * s) * CFrame.Angles(0, 0, math.rad( 16))
				end
				local jaw = mob:FindFirstChild("Jaw")
				if jaw then jaw.CFrame = cf * CFrame.new(0, -0.2 * s, -4.65 * s) end
				local hornL = mob:FindFirstChild("HornL")
				local hornR = mob:FindFirstChild("HornR")
				if hornL and hornR then
					hornL.CFrame = cf * CFrame.new(-1.4 * s, 2.2 * s, -3.0 * s) * CFrame.Angles(math.rad(-25), 0, math.rad(30))
					hornR.CFrame = cf * CFrame.new( 1.4 * s, 2.2 * s, -3.0 * s) * CFrame.Angles(math.rad(-25), 0, math.rad(-30))
				end
				local sp1 = mob:FindFirstChild("Spine1")
				local sp2 = mob:FindFirstChild("Spine2")
				if sp1 and sp2 then
					sp1.CFrame = cf * CFrame.new(0, 1.9 * s, -0.4 * s) * CFrame.Angles(math.rad(-22), 0, 0)
					sp2.CFrame = cf * CFrame.new(0, 1.7 * s,  1.6 * s) * CFrame.Angles(math.rad(-32), 0, 0)
				end

				-- 4 Spider-like clawed legs skittering!
				local legOffsets = {
					{ -2.4 * s, -1.1 * s, -1.6 * s,  1 },
					{  2.4 * s, -1.1 * s, -1.6 * s, -1 },
					{ -2.4 * s, -1.1 * s,  1.6 * s, -1 },
					{  2.4 * s, -1.1 * s,  1.6 * s,  1 },
				}
				for i, lo in ipairs(legOffsets) do
					local leg = mob:FindFirstChild("Leg" .. tostring(i))
					if leg then
						local sideSign = lo[1] < 0 and 1 or -1
						leg.CFrame = cf * CFrame.new(lo[1], lo[2], lo[3])
							* CFrame.Angles(skitter * lo[4] * math.rad(28), 0, sideSign * math.rad(24))
					end
				end
			end
		end
	end
end)

-- Initial Monster population
for _ = 1, GameConfig.MaxActiveMonsters do
	spawnRandomMonster()
end

task.spawn(function()
	while true do
		task.wait(4.5)
		local count = 0
		for _, m in ipairs(monstersFolder:GetChildren()) do
			if not m:GetAttribute("IsBoss") then count += 1 end
		end
		if count < GameConfig.MaxActiveMonsters then
			spawnRandomMonster()
		end
	end
end)

-- WorldEventManager hook: Alien UFO Invasion wave (beams fresh monsters down safely!)
CombatBridge.SpawnInvasionWave = function(count, ufoPos)
	local INVASION_CAP = 22
	task.spawn(function()
		for _ = 1, (count or 10) do
			local nonBoss = {}
			for _, m in ipairs(monstersFolder:GetChildren()) do
				if not m:GetAttribute("IsBoss") then
					table.insert(nonBoss, m)
				end
			end
			if #nonBoss >= INVASION_CAP then
				nonBoss[1]:Destroy()
			end
			local zCfg = MONSTER_ZONES[math.random(1, #MONSTER_ZONES)]
			local x = math.random(zCfg.MinX, zCfg.MaxX)
			local z = math.random(zCfg.MinZ, zCfg.MaxZ)
			if math.abs(x) < 150 and z > -70 and z < 170 then
				x = 460
				z = -70
			end
			local landPos = Vector3.new(x, GameConfig.GetGroundY(x, z) + 3, z)
			local beamFrom = ufoPos or Vector3.new(x, 145, z)
			VisualFX:FireAllClients("LaserBeam", {
				From = beamFrom,
				To = landPos,
				Color = Color3.fromRGB(95, 255, 80),
			})
			VisualFX:FireAllClients("ImpactRing", {
				Position = landPos,
				Color = Color3.fromRGB(95, 255, 80),
				Size = 16,
			})
			createMonsterModel(zCfg, x, z, false)
			task.wait(0.85)
		end
	end)
end

-- WorldEventManager hook: Spawn the Obsidian Dread Titan Boss at Nibley Park!
-- Dynamically scales HP & Cash payout to the server's strongest gear so it stays exciting at every tier!
CombatBridge.SpawnDreadBoss = function()
	if activeBoss and activeBoss.Parent then
		return activeBoss
	end
	bossContributors = {}
	local players = Players:GetPlayers()
	local playerCount = math.max(1, #players)

	local maxServerDps = 120
	for _, plr in ipairs(players) do
		local prof = PlayerState.Get(plr)
		if prof then
			local bCfg = GameConfig.Blasters[prof.BlasterLevel] or GameConfig.Blasters[1]
			local bDps = (bCfg.Damage * (bCfg.Projectiles or 1)) / math.max(0.15, bCfg.Cooldown)
			if bDps > maxServerDps then maxServerDps = bDps end
			if prof.EquippedVehicle and prof.EquippedVehicle > 0 then
				local vCfg = GameConfig.Vehicles[prof.EquippedVehicle]
				if vCfg then
					local vDps = (vCfg.BlasterDamage or 35) / 0.28
					if vDps > maxServerDps then maxServerDps = vDps end
				end
			end
		end
	end

	local bossHP = math.floor(1800 + maxServerDps * 14 + (playerCount - 1) * 1800)
	local bossReward = math.floor(1200 + maxServerDps * 2.2)

	activeBoss = createMonsterModel({
		Name = "OBSIDIAN DREAD TITAN",
		HP = bossHP,
		Reward = bossReward,
		ArmorColor = Color3.fromRGB(22, 18, 26),
		SpikeColor = Color3.fromRGB(95, 24, 24),
		EyeColor = Color3.fromRGB(255, 40, 30),
	}, 475, -75, true)

	BossAlert:FireAllClients("Spawned", {
		Name = "OBSIDIAN DREAD TITAN",
		HP = bossHP,
		MaxHP = bossHP,
		Location = "Nibley Park (East)",
	})
	return activeBoss
end

CombatBridge.IsBossActive = function()
	return activeBoss ~= nil and activeBoss.Parent ~= nil
end
