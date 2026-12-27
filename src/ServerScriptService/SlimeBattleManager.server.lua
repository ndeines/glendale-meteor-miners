-- SlimeBattleManager.lua (ServerScriptService/SlimeBattleManager)
-- Spawns playful, non-violent Space Slimes across Glendale, handles Star-Pop Bubble
-- projectiles (from both on-foot Blasters and Vehicle Cannons), and runs the
-- multiplayer Nibley Park Mega-Slime Boss Event!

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

local slimesFolder = Instance.new("Folder")
slimesFolder.Name = "SpaceSlimes"
slimesFolder.Parent = workspace

local SLIME_ZONES = {
	{ Name = "Keppel Jelly Slime", MinX = -555, MaxX = -415, MinZ = -150, MaxZ = 125, HP = 65,  Reward = 45,  Size = 5.0, Color = Color3.fromRGB(70, 235, 160) },
	{ Name = "Rossmoyne Bouncer",  MinX = -320, MaxX = 320,  MinZ = -225, MaxZ = 300, HP = 125, Reward = 95,  Size = 6.2, Color = Color3.fromRGB(180, 95, 255) },
	{ Name = "Nibley Solar Slime", MinX = 395,  MaxX = 555,  MinZ = -200, MaxZ = 65,  HP = 230, Reward = 175, Size = 7.4, Color = Color3.fromRGB(255, 195, 55) },
	{ Name = "Foothill Cosmic Blob", MinX = -480, MaxX = 480, MinZ = -405, MaxZ = -295, HP = 360, Reward = 290, Size = 8.4, Color = Color3.fromRGB(255, 85, 200) },
}

local activeBoss = nil
local bossContributors = {} -- [player] = damageDealt

local function updateSlimeBar(model)
	local body = model.PrimaryPart
	if not body then return end
	local hp = model:GetAttribute("Health") or 0
	local maxHp = model:GetAttribute("MaxHealth") or 1
	local bb = body:FindFirstChild("SlimeBillboard")
	if not bb then return end
	local fill = bb:FindFirstChild("BarBg") and bb.BarBg:FindFirstChild("Fill")
	if fill then
		fill.Size = UDim2.new(math.clamp(hp / maxHp, 0, 1), 0, 1, 0)
	end
	if model:GetAttribute("IsBoss") then
		BossAlert:FireAllClients("Update", {
			HP = math.max(0, math.ceil(hp)),
			MaxHP = maxHp,
			Name = model:GetAttribute("DisplayName") or "MEGA SLIME KING",
		})
	end
end

local function createSlimeModel(name, x, z, size, hp, reward, color, isBoss)
	local y = GameConfig.GetGroundY(x, z) + size * 0.52

	local model = Instance.new("Model")
	model.Name = isBoss and "NibleyBossSlime" or "SpaceSlime"
	model:SetAttribute("DisplayName", name)
	model:SetAttribute("Health", hp)
	model:SetAttribute("MaxHealth", hp)
	model:SetAttribute("Reward", reward)
	model:SetAttribute("IsBoss", isBoss or false)
	model:SetAttribute("BaseX", x)
	model:SetAttribute("BaseZ", z)
	model:SetAttribute("Phase", math.random() * 6.28)
	model:SetAttribute("SlimeColor", color)

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.new(size, size * 0.85, size)
	body.Color = color
	body.Material = Enum.Material.Neon
	body.Transparency = 0.15
	body.Anchored = true
	body.CanCollide = true
	body.CFrame = CFrame.new(x, y, z)
	body.Parent = model

	-- Cute cartoon eyes so Slimes look playful and fun for a 9-year-old!
	local function addEye(side)
		local white = Instance.new("Part")
		white.Name = side > 0 and "EyeR" or "EyeL"
		white.Shape = Enum.PartType.Ball
		white.Size = Vector3.new(size * 0.24, size * 0.24, size * 0.24)
		white.Color = Color3.fromRGB(255, 255, 255)
		white.Material = Enum.Material.SmoothPlastic
		white.Anchored = true
		white.CanCollide = false
		white.Parent = model

		local pupil = Instance.new("Part")
		pupil.Name = side > 0 and "PupilR" or "PupilL"
		pupil.Shape = Enum.PartType.Ball
		pupil.Size = Vector3.new(size * 0.12, size * 0.12, size * 0.12)
		pupil.Color = Color3.fromRGB(20, 20, 30)
		pupil.Material = Enum.Material.SmoothPlastic
		pupil.Anchored = true
		pupil.CanCollide = false
		pupil.Parent = model
	end
	addEye(-1)
	addEye(1)

	-- Crown & sky beacon for the Nibley Park Mega Slime Boss!
	if isBoss then
		local crown = Instance.new("Part")
		crown.Name = "Crown"
		crown.Size = Vector3.new(size * 0.55, size * 0.26, size * 0.55)
		crown.Color = Color3.fromRGB(255, 215, 40)
		crown.Material = Enum.Material.Neon
		crown.Anchored = true
		crown.CanCollide = false
		crown.Parent = model

		local beacon = Instance.new("Part")
		beacon.Name = "SkyBeacon"
		beacon.Shape = Enum.PartType.Cylinder
		beacon.Size = Vector3.new(260, 7, 7)
		beacon.Color = Color3.fromRGB(255, 215, 65)
		beacon.Material = Enum.Material.Neon
		beacon.Transparency = 0.65
		beacon.Anchored = true
		beacon.CanCollide = false
		beacon.CFrame = CFrame.new(x, y + 130, z) * CFrame.Angles(0, 0, math.rad(90))
		beacon.Parent = model
	end

	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = isBoss and 3.5 or 1.6
	light.Range = isBoss and 48 or 16
	light.Parent = body

	local bb = Instance.new("BillboardGui")
	bb.Name = "SlimeBillboard"
	bb.Size = UDim2.new(0, isBoss and 220 or 140, 0, isBoss and 56 or 40)
	bb.StudsOffset = Vector3.new(0, size * 0.7 + 2.5, 0)
	bb.MaxDistance = isBoss and 500 or 130
	bb.AlwaysOnTop = isBoss or false
	bb.Parent = body

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 20)
	title.BackgroundTransparency = 1
	title.Text = isBoss and ("👑 " .. name) or name
	title.TextColor3 = isBoss and Color3.fromRGB(255, 230, 80) or Color3.fromRGB(255, 255, 255)
	title.TextStrokeTransparency = 0.2
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Parent = bb

	local barBg = Instance.new("Frame")
	barBg.Name = "BarBg"
	barBg.Size = UDim2.new(0.9, 0, 0, isBoss and 14 or 10)
	barBg.Position = UDim2.new(0.05, 0, 0, 23)
	barBg.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
	barBg.BorderSizePixel = 0
	barBg.Parent = bb
	local c1 = Instance.new("UICorner")
	c1.CornerRadius = UDim.new(0, 5)
	c1.Parent = barBg

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = isBoss and Color3.fromRGB(255, 85, 210) or color
	fill.BorderSizePixel = 0
	fill.Parent = barBg
	local c2 = Instance.new("UICorner")
	c2.CornerRadius = UDim.new(0, 5)
	c2.Parent = fill

	model.PrimaryPart = body
	model.Parent = slimesFolder
	return model
end

local function spawnRandomSlime()
	local zCfg = SLIME_ZONES[math.random(1, #SLIME_ZONES)]
	local x = math.random(zCfg.MinX, zCfg.MaxX)
	local z = math.random(zCfg.MinZ, zCfg.MaxZ)
	-- Keep Brand Blvd HQ Plaza safe and clear
	if math.abs(x) < 145 and z > -65 and z < 165 then
		x = 460
		z = -70
	end
	createSlimeModel(zCfg.Name, x, z, zCfg.Size, zCfg.HP, zCfg.Reward, zCfg.Color, false)
end

local function damageSlime(slimeModel, player, damage, hitPos)
	if not slimeModel or not slimeModel.Parent or slimeModel.Parent ~= slimesFolder then return end
	if slimeModel:GetAttribute("Popped") then return end

	local body = slimeModel.PrimaryPart
	if not body then return end

	local hp = (slimeModel:GetAttribute("Health") or 0) - damage
	slimeModel:SetAttribute("Health", hp)
	updateSlimeBar(slimeModel)

	local isBoss = slimeModel:GetAttribute("IsBoss") == true
	if isBoss and player then
		bossContributors[player] = (bossContributors[player] or 0) + damage
	end

	local color = slimeModel:GetAttribute("SlimeColor") or Color3.fromRGB(100, 255, 180)
	VisualFX:FireAllClients("MineSparks", {
		Position = hitPos or body.Position,
		Color = color,
	})

	if hp <= 0 then
		slimeModel:SetAttribute("Popped", true)
		local pos = body.Position
		local reward = slimeModel:GetAttribute("Reward") or 50

		if isBoss then
			-- Every player who helped pop the Boss shares a big celebration reward!
			for contributor, _ in pairs(bossContributors) do
				if contributor and contributor.Parent == Players then
					PlayerState.AddCredits(contributor, reward, pos, "NIBLEY BOSS POPPED!")
					PlayerState.RecordSlime(contributor)
				end
			end
			if player and not bossContributors[player] then
				PlayerState.AddCredits(player, reward, pos, "NIBLEY BOSS POPPED!")
			end
			bossContributors = {}
			activeBoss = nil
			BossAlert:FireAllClients("Defeated", { Winner = player and player.Name or "Glendale Team" })
			VisualFX:FireAllClients("MeteorBurst", { Position = pos, Color = Color3.fromRGB(255, 220, 60), Size = 24 })
		else
			if player then
				PlayerState.AddCredits(player, reward, pos, "Slime Popped!")
				PlayerState.RecordSlime(player)
			end
			VisualFX:FireAllClients("MeteorBurst", { Position = pos, Color = color, Size = body.Size.X * 1.1 })
		end

		slimeModel:Destroy()
	end
end

CombatBridge.DamageSlime = damageSlime

-- Playful plasma bubble projectile simulation (server-authoritative, smooth visual sent to clients)
local function fireProjectile(player, origin, dir, cfg)
	if dir.Magnitude < 0.001 then return end
	dir = dir.Unit

	local speed = cfg.Speed or 160
	local maxDist = cfg.MaxDist or 180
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
	rayParams.FilterDescendantsInstances = ignore

	local result = workspace:Raycast(origin, dir * maxDist, rayParams)
	local endPos = result and result.Position or (origin + dir * maxDist)
	local travelDist = (endPos - origin).Magnitude
	local travelTime = math.clamp(travelDist / speed, 0.04, 1.1)

	-- Tell all clients to draw the bright bouncy plasma bubble flying across the sky!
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

		-- Direct hit check on Space Slime
		if hitTarget then
			local model = hitTarget:FindFirstAncestorOfClass("Model")
			if model and model.Parent == slimesFolder then
				damageSlime(model, player, damage, endPos)
				hitSomething = true
			elseif model and model.Parent == workspace:FindFirstChild("Meteors") then
				if CombatBridge.DamageMeteor then
					CombatBridge.DamageMeteor(model, player, math.floor(damage * 0.5), endPos)
				end
				hitSomething = true
			elseif model and Players:GetPlayerFromCharacter(model) then
				-- Playful non-violent friend bounce! Zero damage, just a happy hop + sparkles!
				local otherPlr = Players:GetPlayerFromCharacter(model)
				if otherPlr and otherPlr ~= player then
					local hrp = model:FindFirstChild("HumanoidRootPart")
					if hrp then
						hrp.AssemblyLinearVelocity = hrp.AssemblyLinearVelocity + Vector3.new(0, 42, 0)
					end
					VisualFX:FireAllClients("MeteorBurst", { Position = endPos, Color = color, Size = 5 })
					hitSomething = true
				end
			end
		end

		-- Generous aim-assist / splash check for slimes near the bubble impact!
		local checkRadius = math.max(splash, 5.5)
		for _, slime in ipairs(slimesFolder:GetChildren()) do
			local body = slime.PrimaryPart
			if body and (body.Position - endPos).Magnitude <= (checkRadius + body.Size.X * 0.5) then
				if not hitSomething or splash > 0 then
					damageSlime(slime, player, splash > 0 and damage or math.floor(damage * 0.85), body.Position)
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

-- Cooldown for on-foot Blaster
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
	local baseDir = (aimPos - origin)
	if baseDir.Magnitude < 1 then
		baseDir = hrp.CFrame.LookVector
	else
		baseDir = baseDir.Unit
	end

	local count = cfg.Projectiles or 1
	for i = 1, count do
		local spreadAngle = 0
		if count > 1 then
			spreadAngle = math.rad((i - (count + 1) / 2) * 8)
		end
		local shotDir = (CFrame.lookAt(Vector3.zero, baseDir) * CFrame.Angles(0, spreadAngle, 0)).LookVector
		fireProjectile(player, origin + shotDir * 2.5, shotDir, {
			Damage = cfg.Damage,
			Speed = cfg.Speed,
			SplashRadius = cfg.SplashRadius,
			Color = cfg.Color,
			Radius = cfg.Id == 4 and 2.2 or 1.3,
		})
	end
end)

-- Animate slimes hopping cheerfully & looking at nearby players!
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	for _, slime in ipairs(slimesFolder:GetChildren()) do
		local body = slime.PrimaryPart
		if body and not slime:GetAttribute("Popped") then
			local bx = slime:GetAttribute("BaseX") or 0
			local bz = slime:GetAttribute("BaseZ") or 0
			local phase = slime:GetAttribute("Phase") or 0
			local isBoss = slime:GetAttribute("IsBoss") == true
			local size = body.Size.X

			local wanderR = isBoss and 22 or 14
			local spd = isBoss and 0.65 or 1.15
			local x = bx + math.sin(elapsed * spd + phase) * wanderR
			local z = bz + math.cos(elapsed * spd * 0.85 + phase) * wanderR
			local groundY = GameConfig.GetGroundY(x, z)
			local hop = math.abs(math.sin(elapsed * (isBoss and 2.5 or 4.2) + phase)) * (isBoss and 8 or 4.5)
			local y = groundY + size * 0.45 + hop

			-- Face direction of motion
			local dx = math.cos(elapsed * spd + phase)
			local dz = -math.sin(elapsed * spd * 0.85 + phase)
			local lookCF = CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(x + dx, y, z + dz))
			body.CFrame = lookCF

			-- Position eyes & optional boss crown relative to body
			local eyeL = slime:FindFirstChild("EyeL")
			local eyeR = slime:FindFirstChild("EyeR")
			local pupL = slime:FindFirstChild("PupilL")
			local pupR = slime:FindFirstChild("PupilR")
			if eyeL and eyeR and pupL and pupR then
				eyeL.CFrame = lookCF * CFrame.new(-size * 0.19, size * 0.12, -size * 0.41)
				eyeR.CFrame = lookCF * CFrame.new(size * 0.19, size * 0.12, -size * 0.41)
				pupL.CFrame = lookCF * CFrame.new(-size * 0.19, size * 0.12, -size * 0.50)
				pupR.CFrame = lookCF * CFrame.new(size * 0.19, size * 0.12, -size * 0.50)
			end
			local crown = slime:FindFirstChild("Crown")
			if crown then
				crown.CFrame = lookCF * CFrame.new(0, size * 0.54, 0) * CFrame.Angles(0, elapsed * 1.5, 0)
			end
			local beacon = slime:FindFirstChild("SkyBeacon")
			if beacon then
				beacon.CFrame = CFrame.new(x, groundY + 130, z) * CFrame.Angles(0, 0, math.rad(90))
			end
		end
	end
end)

-- Maintain lively Space Slime population
for _ = 1, GameConfig.MaxActiveSlimes do
	spawnRandomSlime()
end

task.spawn(function()
	while true do
		task.wait(4)
		local count = 0
		for _, s in ipairs(slimesFolder:GetChildren()) do
			if not s:GetAttribute("IsBoss") then
				count += 1
			end
		end
		if count < GameConfig.MaxActiveSlimes then
			spawnRandomSlime()
		end
	end
end)

-- Periodic Nibley Park Multiplayer Boss Event!
task.spawn(function()
	task.wait(35) -- First boss arrives quickly so your son gets to see it right away!
	while true do
		if not activeBoss or not activeBoss.Parent then
			bossContributors = {}
			-- Spawn right on Nibley Park's central green lawn (X=475, Z=-75)
			local playerCount = math.max(1, #Players:GetPlayers())
			local bossHP = 1200 + (playerCount - 1) * 500
			activeBoss = createSlimeModel(
				"NIBLEY PARK MEGA SLIME KING",
				475,
				-75,
				17,
				bossHP,
				550,
				Color3.fromRGB(255, 75, 215),
				true
			)
			BossAlert:FireAllClients("Spawned", {
				Name = "NIBLEY PARK MEGA SLIME KING",
				HP = bossHP,
				MaxHP = bossHP,
				Location = "Nibley Park (East)",
			})
		end
		task.wait(GameConfig.BossIntervalSeconds)
	end
end)
