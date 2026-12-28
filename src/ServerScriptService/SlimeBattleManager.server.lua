-- SlimeBattleManager.server.lua (ServerScriptService/SlimeBattleManager)
-- Spawns menacing Dark-Armored Crater Monsters across Glendale and the towering
-- Obsidian Dread Titan Boss at Nibley Park!
-- v5.1: Blaster-on-Meteor hint toast, fixed 200% splash double-damage, non-queryable Boss SkyBeacon,
-- clean 180s Boss despawn + late-joiner sync, median-based Boss HP scaling, building exclusion,
-- cached monster parts + 20Hz BulkMoveTo, batched BubbleVolley + distance-culled VFX!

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
local ShopAction = Remotes:WaitForChild("ShopAction")
local VisualFX = Remotes:WaitForChild("VisualFX")

local monstersFolder = Instance.new("Folder")
monstersFolder.Name = "SpaceMonsters"
monstersFolder.Parent = workspace

-- Distance-culled VFX helper so distant combat doesn't lag tablets/Chromebooks!
local function fireNearbyFX(pos, maxDist, kind, payload)
	for _, p in ipairs(Players:GetPlayers()) do
		local char = p.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and (hrp.Position - pos).Magnitude <= maxDist then
			VisualFX:FireClient(p, kind, payload)
		end
	end
end

-- Building exclusion boxes so monsters don't spawn inside houses or Keppel school!
local HOUSE_CENTERS = {
	{ -310, -210 }, { -250, -210 }, { -310, -135 }, { -250, -135 },
	{ -115, -210 }, { -60, -210 },  { 60, -210 },   { 125, -210 },
	{ 170, -135 },  { 105, -135 },  { 285, -210 },  { 285, -140 },
	{ 285, -15 },   { 285, 65 },    { -310, -15 },  { -310, 65 },
	{ -250, 65 },   { -490, 245 },  { -300, 245 },  { -110, 245 },
	{ 95, 245 },    { 295, 245 },   { 465, 245 },   { -260, 395 },
	{ 120, 395 },   { 430, 395 },
}

local function isMonsterSpotClear(x, z)
	-- Keep Brand Blvd HQ Plaza + Plots safe!
	if math.abs(x) < 160 and z > -60 and z < 150 then return false end
	-- Keep Mark Keppel buildings & Science Outpost (Dr. Maya Chen) clear!
	if x >= -570 and x <= -400 and z >= -130 and z <= 12 then return false end
	if x >= -428 and x <= -404 and z >= 30 and z <= 54 then return false end
	-- Keep Nibley Seismic Station (Scoutmaster Gus) clear!
	if x >= 380 and x <= 402 and z >= -62 and z <= -42 then return false end
	-- Keep Verdugo Mountain landmarks (Trailhead Arch, Ranger Camp, Observatory, Starfall Crater, Tongva Lookout) clear!
	if x >= -24 and x <= 24 and z >= -444 and z <= -424 then return false end
	if x >= 136 and x <= 194 and z >= -474 and z <= -432 then return false end
	if x >= -48 and x <= 48 and z >= -890 and z <= -802 then return false end
	if x >= -488 and x <= -392 and z >= -892 and z <= -798 then return false end
	if x >= 380 and x <= 510 and z >= -890 and z <= -798 then return false end
	-- Keep all 26 Glendale residential lots clear!
	for _, hc in ipairs(HOUSE_CENTERS) do
		if math.abs(x - hc[1]) < 24 and math.abs(z - hc[2]) < 24 then
			return false
		end
	end
	return true
end

local MONSTER_ZONES = {
	{
		Name = "Crater Scuttler",
		HP = 95, Reward = 35, Scale = 1.0,
		ArmorColor = Color3.fromRGB(36, 38, 46),
		SpikeColor = Color3.fromRGB(68, 72, 86),
		EyeColor = Color3.fromRGB(165, 255, 45),
		MinX = -560, MaxX = -210, MinZ = 25, MaxZ = 140,
	},
	{
		Name = "Obsidian Stalker",
		HP = 230, Reward = 85, Scale = 1.18,
		ArmorColor = Color3.fromRGB(34, 24, 42),
		SpikeColor = Color3.fromRGB(105, 32, 48),
		EyeColor = Color3.fromRGB(255, 65, 45),
		MinX = -340, MaxX = 330, MinZ = 190, MaxZ = 330,
	},
	{
		Name = "Nibley Magma-Beast",
		HP = 520, Reward = 185, Scale = 1.38,
		ArmorColor = Color3.fromRGB(40, 26, 24),
		SpikeColor = Color3.fromRGB(145, 42, 22),
		EyeColor = Color3.fromRGB(255, 130, 30),
		MinX = 390, MaxX = 560, MinZ = -210, MaxZ = 10,
	},
	{
		Name = "Verdugo Void Reaver",
		HP = 1200, Reward = 420, Scale = 1.55,
		ArmorColor = Color3.fromRGB(20, 18, 28),
		SpikeColor = Color3.fromRGB(85, 24, 115),
		EyeColor = Color3.fromRGB(255, 40, 115),
		MinX = -480, MaxX = 480, MinZ = -690, MaxZ = -295,
	},
	{
		Name = "Summit Rift Stalker",
		HP = 2400, Reward = 850, Scale = 1.72,
		ArmorColor = Color3.fromRGB(18, 24, 36),
		SpikeColor = Color3.fromRGB(48, 175, 185),
		EyeColor = Color3.fromRGB(255, 90, 235),
		MinX = -510, MaxX = 510, MinZ = -875, MaxZ = -745,
	},
}

local BOSS_DISPLAY_NAME = "SEISMIC CORE-GOLEM"
local activeBoss = nil
local activeBossMaxHP = 1500
local bossContributors = {}
local lastBossBarPush = 0
local activeMobEntries = {} -- Cached part tables for zero FindFirstChild overhead!

local function makeMonsterPart(model, name, size, color, material, shape, canCollide, transparency)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.Slate
	if shape then p.Shape = shape end
	p.Anchored = true
	p.CanCollide = canCollide == true
	p.CastShadow = (material ~= Enum.Material.Neon) and (size.Y >= 2.8)
	p.Transparency = transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local function updateMonsterBar(monsterModel, forceBossAlert)
	local body = monsterModel.PrimaryPart
	if not body then return end
	local hp = monsterModel:GetAttribute("Health") or 0
	local maxHp = monsterModel:GetAttribute("MaxHealth") or 1
	local bb = body:FindFirstChild("MonsterBillboard")
	if bb then
		local bg = bb:FindFirstChild("BarBg")
		local fill = bg and bg:FindFirstChild("Fill")
		if fill then
			fill.Size = UDim2.new(math.clamp(hp / maxHp, 0, 1), 0, 1, 0)
		end
	end
	if monsterModel:GetAttribute("IsBoss") then
		local now = os.clock()
		if forceBossAlert or (now - lastBossBarPush) >= 0.15 or hp <= 0 then
			lastBossBarPush = now
			BossAlert:FireAllClients("Update", {
				Name = monsterModel:GetAttribute("DisplayName") or BOSS_DISPLAY_NAME,
				HP = math.max(0, math.ceil(hp)),
				MaxHP = maxHp,
			})
		end
	end
end

local function createMonsterModel(cfg, x, z, isBoss)
	local s = isBoss and 1.0 or (cfg.Scale or 1.0)
	local y = GameConfig.GetGroundY(x, z)
	local model = Instance.new("Model")
	model.Name = isBoss and "NibleyDreadBoss" or "CraterMonster"
	model:SetAttribute("DisplayName", cfg.Name)
	model:SetAttribute("Health", cfg.HP)
	model:SetAttribute("MaxHealth", cfg.HP)
	model:SetAttribute("Reward", cfg.Reward)
	model:SetAttribute("IsBoss", isBoss == true)
	model:SetAttribute("EyeColor", cfg.EyeColor)

	local bodySize = isBoss and Vector3.new(11.5, 13.0, 8.5) or Vector3.new(4.2 * s, 3.0 * s, 5.4 * s)
	-- Normal monsters are CanCollide=false so Monster Trucks don't brick-wall against small scuttlers!
	local body = makeMonsterPart(model, "Body", bodySize, cfg.ArmorColor, Enum.Material.CorrodedMetal, Enum.PartType.Block, isBoss)
	body.CFrame = CFrame.new(x, y + (isBoss and 12 or 3 * s), z)

	local head = makeMonsterPart(model, "Head", isBoss and Vector3.new(7.4, 6.2, 6.8) or Vector3.new(3.2 * s, 2.5 * s, 3.2 * s), cfg.ArmorColor, Enum.Material.Slate, Enum.PartType.Block)
	local eyeL = makeMonsterPart(model, "EyeL", isBoss and Vector3.new(2.1, 0.9, 0.6) or Vector3.new(0.85 * s, 0.42 * s, 0.35 * s), cfg.EyeColor, Enum.Material.Neon, Enum.PartType.Block)
	local eyeR = makeMonsterPart(model, "EyeR", isBoss and Vector3.new(2.1, 0.9, 0.6) or Vector3.new(0.85 * s, 0.42 * s, 0.35 * s), cfg.EyeColor, Enum.Material.Neon, Enum.PartType.Block)
	local jaw = makeMonsterPart(model, "Jaw", isBoss and Vector3.new(5.4, 1.5, 1.8) or Vector3.new(2.4 * s, 0.65 * s, 1.1 * s), Color3.fromRGB(235, 228, 215), Enum.Material.SmoothPlastic, Enum.PartType.Block)
	local hornL = makeMonsterPart(model, "HornL", isBoss and Vector3.new(1.5, 6.5, 1.5) or Vector3.new(0.55 * s, 2.2 * s, 0.55 * s), cfg.SpikeColor, Enum.Material.Metal, Enum.PartType.Block)
	local hornR = makeMonsterPart(model, "HornR", isBoss and Vector3.new(1.5, 6.5, 1.5) or Vector3.new(0.55 * s, 2.2 * s, 0.55 * s), cfg.SpikeColor, Enum.Material.Metal, Enum.PartType.Block)
	local sp1 = makeMonsterPart(model, "Spine1", isBoss and Vector3.new(2.0, 5.2, 2.0) or Vector3.new(0.8 * s, 2.0 * s, 0.8 * s), cfg.SpikeColor, Enum.Material.Metal, Enum.PartType.Block)
	local sp2 = makeMonsterPart(model, "Spine2", isBoss and Vector3.new(1.8, 4.4, 1.8) or Vector3.new(0.7 * s, 1.6 * s, 0.7 * s), cfg.SpikeColor, Enum.Material.Metal, Enum.PartType.Block)

	local entry = {
		Model = model,
		IsBoss = isBoss == true,
		BaseX = x,
		BaseZ = z,
		Phase = math.random() * 6.28,
		Scale = s,
		Body = body,
		Head = head,
		EyeL = eyeL,
		EyeR = eyeR,
		Jaw = jaw,
		HornL = hornL,
		HornR = hornR,
		Spine1 = sp1,
		Spine2 = sp2,
		Legs = {},
	}

	if isBoss then
		entry.MagmaCore = makeMonsterPart(model, "MagmaCore", Vector3.new(4.8, 5.4, 1.4), Color3.fromRGB(255, 55, 25), Enum.Material.Neon, Enum.PartType.Block)
		entry.ArmL = makeMonsterPart(model, "ArmL", Vector3.new(3.4, 12.0, 3.4), cfg.ArmorColor, Enum.Material.CorrodedMetal, Enum.PartType.Block)
		entry.ArmR = makeMonsterPart(model, "ArmR", Vector3.new(3.4, 12.0, 3.4), cfg.ArmorColor, Enum.Material.CorrodedMetal, Enum.PartType.Block)
		entry.ClawL = makeMonsterPart(model, "ClawL", Vector3.new(3.8, 2.6, 4.4), Color3.fromRGB(255, 65, 30), Enum.Material.Neon, Enum.PartType.Block)
		entry.ClawR = makeMonsterPart(model, "ClawR", Vector3.new(3.8, 2.6, 4.4), Color3.fromRGB(255, 65, 30), Enum.Material.Neon, Enum.PartType.Block)
		entry.LegL = makeMonsterPart(model, "LegL", Vector3.new(3.8, 9.0, 3.8), Color3.fromRGB(20, 20, 24), Enum.Material.Slate, Enum.PartType.Block)
		entry.LegR = makeMonsterPart(model, "LegR", Vector3.new(3.8, 9.0, 3.8), Color3.fromRGB(20, 20, 24), Enum.Material.Slate, Enum.PartType.Block)

		-- Crimson boss beacon (CanQuery=false so players cannot shoot the sky laser!)
		local beacon = makeMonsterPart(model, "SkyBeacon", Vector3.new(270, 7, 7), Color3.fromRGB(255, 40, 35), Enum.Material.Neon, Enum.PartType.Cylinder, false, 0.65)
		beacon.CanQuery = false
		beacon.CanTouch = false
		beacon.CFrame = CFrame.new(x, y + 135, z) * CFrame.Angles(0, 0, math.rad(90))
		entry.SkyBeacon = beacon

		local light = Instance.new("PointLight")
		light.Color = cfg.EyeColor
		light.Brightness = 3.5
		light.Range = 55
		light.Parent = body

		-- Sleek retro-sci-fi molten plasma rim outline on the Boss (1 single Highlight = ultra-fast!)
		local hl = Instance.new("Highlight")
		hl.FillTransparency = 1
		hl.OutlineColor = Color3.fromRGB(255, 115, 45)
		hl.OutlineTransparency = 0.1
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = model
	else
		for i = 1, 4 do
			entry.Legs[i] = makeMonsterPart(
				model,
				"Leg" .. tostring(i),
				Vector3.new(0.75 * s, 3.0 * s, 0.75 * s),
				Color3.fromRGB(22, 22, 28),
				Enum.Material.Metal,
				Enum.PartType.Block
			)
		end
	end

	local bb = Instance.new("BillboardGui")
	bb.Name = "MonsterBillboard"
	bb.Size = UDim2.new(0, isBoss and 250 or 155, 0, isBoss and 58 or 42)
	bb.StudsOffset = Vector3.new(0, isBoss and 15.5 or (3.6 * s + 2.5), 0)
	bb.MaxDistance = isBoss and 520 or 120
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
	activeMobEntries[model] = entry

	model.Destroying:Connect(function()
		activeMobEntries[model] = nil
	end)

	return model
end

-- Sleek hovering 1960s silver-chrome & glowing cyan Alien Probe-Bot (spawned under UFO during Signal Jammer!)
local function createProbeBotModel(x, z)
	local y = GameConfig.GetGroundY(x, z)
	local model = Instance.new("Model")
	model.Name = "AlienProbeBot"
	model:SetAttribute("DisplayName", "🛸 Alien Probe-Bot")
	model:SetAttribute("Health", 115)
	model:SetAttribute("MaxHealth", 115)
	model:SetAttribute("Reward", 60)
	model:SetAttribute("IsBoss", false)
	model:SetAttribute("IsInvasion", true)
	model:SetAttribute("EyeColor", Color3.fromRGB(65, 245, 225))

	local body = makeMonsterPart(model, "Body", Vector3.new(4.2, 4.2, 4.2), Color3.fromRGB(214, 222, 232), Enum.Material.Metal, Enum.PartType.Ball, false)
	body.CFrame = CFrame.new(x, y + 6.5, z)
	local ring = makeMonsterPart(model, "Ring", Vector3.new(0.65, 6.2, 6.2), Color3.fromRGB(65, 245, 225), Enum.Material.Neon, Enum.PartType.Cylinder, false)
	local eye = makeMonsterPart(model, "ScannerEye", Vector3.new(1.5, 1.5, 1.0), Color3.fromRGB(255, 85, 65), Enum.Material.Neon, Enum.PartType.Ball, false)
	local antenna = makeMonsterPart(model, "Antenna", Vector3.new(0.35, 2.8, 0.35), Color3.fromRGB(190, 200, 212), Enum.Material.Metal, Enum.PartType.Block, false)
	local tip = makeMonsterPart(model, "AntennaTip", Vector3.new(0.9, 0.9, 0.9), Color3.fromRGB(95, 255, 165), Enum.Material.Neon, Enum.PartType.Ball, false)

	local bb = Instance.new("BillboardGui")
	bb.Name = "MonsterBillboard"
	bb.Size = UDim2.new(0, 170, 0, 44)
	bb.StudsOffset = Vector3.new(0, 4.8, 0)
	bb.MaxDistance = 260
	bb.AlwaysOnTop = true
	bb.Parent = body

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 22)
	title.BackgroundTransparency = 1
	title.Text = "🛸 Alien Probe-Bot"
	title.TextColor3 = Color3.fromRGB(115, 255, 235)
	title.TextStrokeTransparency = 0.1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Parent = bb

	local barBg = Instance.new("Frame")
	barBg.Name = "BarBg"
	barBg.Size = UDim2.new(0.92, 0, 0, 10)
	barBg.Position = UDim2.new(0.04, 0, 0, 24)
	barBg.BackgroundColor3 = Color3.fromRGB(14, 24, 32)
	barBg.BorderSizePixel = 0
	barBg.Parent = bb
	local c1 = Instance.new("UICorner")
	c1.CornerRadius = UDim.new(0, 5)
	c1.Parent = barBg

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(65, 245, 225)
	fill.BorderSizePixel = 0
	fill.Parent = barBg
	local c2 = Instance.new("UICorner")
	c2.CornerRadius = UDim.new(0, 5)
	c2.Parent = fill

	model.PrimaryPart = body
	model.Parent = monstersFolder
	activeMobEntries[model] = {
		Model = model,
		IsBoss = false,
		IsProbeBot = true,
		BaseX = x,
		BaseZ = z,
		Phase = math.random() * 6.28,
		Scale = 1.0,
		Body = body,
		Ring = ring,
		Eye = eye,
		Antenna = antenna,
		Tip = tip,
	}

	model.Destroying:Connect(function()
		activeMobEntries[model] = nil
	end)
	return model
end

local function spawnRandomMonster()
	local zCfg = MONSTER_ZONES[math.random(1, #MONSTER_ZONES)]
	local x, z = 460, -70
	for _ = 1, 10 do
		local tx = math.random(zCfg.MinX, zCfg.MaxX)
		local tz = math.random(zCfg.MinZ, zCfg.MaxZ)
		if isMonsterSpotClear(tx, tz) then
			x, z = tx, tz
			break
		end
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
	updateMonsterBar(monsterModel, hp <= 0)

	local isBoss = monsterModel:GetAttribute("IsBoss") == true
	if isBoss and player then
		bossContributors[player] = (bossContributors[player] or 0) + damage
	end

	local eyeColor = monsterModel:GetAttribute("EyeColor") or Color3.fromRGB(255, 65, 45)
	local fxPos = hitPos or body.Position
	fireNearbyFX(fxPos, 240, "MineSparks", {
		Position = fxPos,
		Color = eyeColor,
		Sfx = "MonsterHit",
	})

	if hp <= 0 then
		monsterModel:SetAttribute("Defeated", true)
		local pos = body.Position
		local mult = CombatBridge.MonsterCreditMult or 1.0
		local reward = math.floor((monsterModel:GetAttribute("Reward") or 60) * mult)

		if isBoss then
			local rewardedSet = {}
			for contributor, _ in pairs(bossContributors) do
				if contributor and contributor.Parent == Players then
					rewardedSet[contributor] = true
					PlayerState.AddCredits(contributor, reward, pos, "CORE-GOLEM STABILIZED + HQ TROPHY!")
					PlayerState.RecordSlime(contributor)
					PlayerState.RecordBossVictory(contributor)
				end
			end
			if player and not rewardedSet[player] then
				rewardedSet[player] = true
				PlayerState.AddCredits(player, reward, pos, "CORE-GOLEM STABILIZED + HQ TROPHY!")
				PlayerState.RecordBossVictory(player)
			end
			bossContributors = {}
			activeBoss = nil
			for _, p in ipairs(Players:GetPlayers()) do
				BossAlert:FireClient(p, "Defeated", {
					Winner = player and player.Name or "V.S.A. Crew",
					Contributed = rewardedSet[p] == true,
				})
			end
			fireNearbyFX(pos, 450, "MeteorBurst", { Position = pos, Color = Color3.fromRGB(255, 165, 55), Size = 28, Sfx = "BossDefeat" })
			if CombatBridge.ActivateOrbitalBeacon then
				CombatBridge.ActivateOrbitalBeacon(180)
			end
		else
			local isInvasion = monsterModel:GetAttribute("IsInvasion") == true
			local reason = isInvasion and "Probe-Bot Cleared (2x!)" or (mult > 1 and "Monster Cleared (2x!)" or "Monster Cleared!")
			if player then
				PlayerState.AddCredits(player, reward, pos, reason)
				PlayerState.RecordSlime(player)
			end
			if isInvasion and CombatBridge.AlienJammerActive and CombatBridge.OnInvasionKill then
				CombatBridge.OnInvasionKill(player)
			end
			fireNearbyFX(pos, 260, "MeteorBurst", { Position = pos, Color = eyeColor, Size = 10, Sfx = isInvasion and "ProbePop" or "MonsterPop" })
		end

		monsterModel:Destroy()
	end
end

CombatBridge.DamageSlime = damageMonster

local lastMeteorBlasterHint = {}
local lastShotTime = {}
local lastPvpBounce = {}

Players.PlayerRemoving:Connect(function(player)
	lastShotTime[player] = nil
	lastMeteorBlasterHint[player] = nil
	lastPvpBounce[player] = nil
	bossContributors[player] = nil
end)

-- Resolves 1 or more projectiles in a single batched VisualFX remote (kills 6-player boss remote spam!)
local function fireVolley(player, shots, cfg)
	if not shots or #shots == 0 then return end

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
	-- Exclude ALL PlayerVehicles so co-op Passengers shooting from a parent's cab NEVER hit the roof/windshield!
	local vehiclesFolder = workspace:FindFirstChild("PlayerVehicles")
	if vehiclesFolder then table.insert(ignore, vehiclesFolder) end
	local dogsFolder = workspace:FindFirstChild("NeighborhoodDogs")
	if dogsFolder then table.insert(ignore, dogsFolder) end
	rayParams.FilterDescendantsInstances = ignore

	local fxBatch = {}
	local meteorsFolder = workspace:FindFirstChild("Meteors")

	for _, shot in ipairs(shots) do
		local origin = shot.Origin
		local dir = shot.Dir
		if dir.Magnitude >= 0.001 then
			dir = dir.Unit
			local result = workspace:Raycast(origin, dir * maxDist, rayParams)
			local endPos = result and result.Position or (origin + dir * maxDist)
			local travelDist = (endPos - origin).Magnitude
			local travelTime = math.clamp(travelDist / speed, 0.04, 1.0)

			table.insert(fxBatch, {
				From = origin,
				To = endPos,
				Duration = travelTime,
				Color = color,
				Radius = radius,
			})

			task.delay(travelTime, function()
				local hitTarget = result and result.Instance
				local directHitModel = nil
				local hitSomething = false

				if hitTarget then
					local model = hitTarget:FindFirstAncestorOfClass("Model")
					if model and model.Parent == monstersFolder then
						directHitModel = model
						damageMonster(model, player, damage, endPos)
						hitSomething = true
					elseif model and meteorsFolder and model.Parent == meteorsFolder then
						-- Friendly feedback: Blasters cannot mine Star-Ore!
						local now = os.clock()
						if not lastMeteorBlasterHint[player] or (now - lastMeteorBlasterHint[player]) > 3.5 then
							lastMeteorBlasterHint[player] = now
							ShopAction:FireClient(player, "Toast", "🫧 Blasters are for Probe-Bots, Monsters & Bosses! Use your Drill or Rover Plow for Star-Ore!")
						end
					elseif model and Players:GetPlayerFromCharacter(model) then
						local otherPlr = Players:GetPlayerFromCharacter(model)
						local otherHum = model:FindFirstChildOfClass("Humanoid")
						local hrp = model:FindFirstChild("HumanoidRootPart")
						-- Playful friendly-fire hop: NEVER launch seated vehicles or fling over map walls in Zero-G!
						if otherPlr and otherPlr ~= player and hrp and otherHum and not otherHum.SeatPart then
							local now = os.clock()
							if not lastPvpBounce[otherPlr] or (now - lastPvpBounce[otherPlr]) >= 1.5 then
								lastPvpBounce[otherPlr] = now
								local zeroG = workspace:GetAttribute("ZeroGQuakeActive") == true
								local boostY = zeroG and 22 or 36
								local maxY = zeroG and 38 or 65
								local curV = hrp.AssemblyLinearVelocity
								hrp.AssemblyLinearVelocity = Vector3.new(curV.X, math.min(maxY, math.max(0, curV.Y) + boostY), curV.Z)
								fireNearbyFX(endPos, 180, "MeteorBurst", { Position = endPos, Color = color, Size = 5, Sfx = "PvpBounce" })
							end
							hitSomething = true
						end
					end
				end

				-- Splash / proximity damage (strictly skips directHitModel so no 200% double-damage!)
				local checkRadius = math.max(splash, 6.0)
				for _, mob in ipairs(monstersFolder:GetChildren()) do
					if mob ~= directHitModel then
						local body = mob.PrimaryPart
						if body and (body.Position - endPos).Magnitude <= (checkRadius + body.Size.X * 0.55) then
							if not hitSomething or splash > 0 then
								damageMonster(mob, player, splash > 0 and damage or math.floor(damage * 0.85), body.Position)
								hitSomething = true
							end
						end
					end
				end

				if splash > 0 then
					fireNearbyFX(endPos, 240, "ImpactRing", { Position = endPos, Color = color, Size = splash * 1.4 })
				end
			end)
		end
	end

	if #fxBatch > 0 then
		fireNearbyFX(shots[1].Origin, 280, "BubbleVolley", fxBatch)
	end
end

CombatBridge.FireVolley = fireVolley
CombatBridge.FireProjectile = function(player, origin, dir, cfg)
	fireVolley(player, { { Origin = origin, Dir = dir } }, cfg)
end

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
	local shots = {}
	for i = 1, count do
		local spreadAngle = 0
		if count > 1 then
			spreadAngle = math.rad((i - (count + 1) / 2) * 7.5)
		end
		local shotDir = (CFrame.lookAt(Vector3.zero, baseDir) * CFrame.Angles(0, spreadAngle, 0)).LookVector
		table.insert(shots, { Origin = origin + shotDir * 2.5, Dir = shotDir })
	end

	fireVolley(player, shots, {
		Damage = cfg.Damage,
		Speed = cfg.Speed,
		SplashRadius = cfg.SplashRadius,
		Color = cfg.Color,
		Radius = cfg.Style >= 4 and 2.1 or 1.35,
	})
end)

-- Cached 15Hz Distance-Culled BulkMoveTo Animation Loop (Boss + Probe-Bots + nearby Monsters!)
local elapsed = 0
local stepAccum = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	stepAccum += dt
	if stepAccum < 0.066 then return end
	stepAccum = 0

	-- Gather player positions once for 240-stud distance culling on ambient monsters
	local playerPositions = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			table.insert(playerPositions, hrp.Position)
		end
	end

	local parts, cframes = {}, {}
	for mob, e in pairs(activeMobEntries) do
		if mob.Parent and e.Body and not mob:GetAttribute("Defeated") then
			local bx = e.BaseX
			local bz = e.BaseZ
			local isBoss = e.IsBoss
			local isProbe = e.IsProbeBot

			-- Always animate Boss & active Probe-Bots; skip distant ambient mobs (>240 studs from all players)
			local shouldAnimate = isBoss or isProbe
			if not shouldAnimate then
				for _, pPos in ipairs(playerPositions) do
					local ddx = pPos.X - bx
					local ddz = pPos.Z - bz
					if (ddx * ddx + ddz * ddz) <= 57600 then -- 240^2
						shouldAnimate = true
						break
					end
				end
			end

			if shouldAnimate then
				local phase = e.Phase
				local s = e.Scale

				local wanderR = isBoss and 26 or (isProbe and 18 or 14)
				local spd = isBoss and 0.55 or (isProbe and 1.35 or 1.15)
				local x = bx + math.sin(elapsed * spd + phase) * wanderR
				local z = bz + math.cos(elapsed * spd * 0.82 + phase) * wanderR
				local groundY = GameConfig.GetGroundY(x, z)
				local dx = math.cos(elapsed * spd + phase)
				local dz = -math.sin(elapsed * spd * 0.82 + phase)

				if isBoss then
					local stomp = math.abs(math.sin(elapsed * 2.6)) * 1.6
					local lean = math.sin(elapsed * 2.6) * math.rad(5)
					local pos = Vector3.new(x, groundY + 12.0 + stomp, z)
					local cf = CFrame.lookAt(pos, pos + Vector3.new(dx, 0, dz)) * CFrame.Angles(0, 0, lean)

					local swing = math.sin(elapsed * 2.6) * math.rad(26)
					local aLCF = cf * CFrame.new(-7.4, 2.0, -0.5) * CFrame.Angles(swing, 0, math.rad(12))
					local aRCF = cf * CFrame.new( 7.4, 2.0, -0.5) * CFrame.Angles(-swing, 0, math.rad(-12))

					table.insert(parts, e.Body);      table.insert(cframes, cf)
					table.insert(parts, e.Head);      table.insert(cframes, cf * CFrame.new(0, 9.2, -1.0))
					table.insert(parts, e.EyeL);      table.insert(cframes, cf * CFrame.new(-1.8, 9.8, -4.5) * CFrame.Angles(0, 0, math.rad(-14)))
					table.insert(parts, e.EyeR);      table.insert(cframes, cf * CFrame.new( 1.8, 9.8, -4.5) * CFrame.Angles(0, 0, math.rad( 14)))
					table.insert(parts, e.Jaw);       table.insert(cframes, cf * CFrame.new(0, 7.2, -4.3))
					table.insert(parts, e.HornL);     table.insert(cframes, cf * CFrame.new(-3.8, 13.5, -1.2) * CFrame.Angles(math.rad(-20), 0, math.rad(28)))
					table.insert(parts, e.HornR);     table.insert(cframes, cf * CFrame.new( 3.8, 13.5, -1.2) * CFrame.Angles(math.rad(-20), 0, math.rad(-28)))
					table.insert(parts, e.Spine1);    table.insert(cframes, cf * CFrame.new(0, 5.5, 4.6) * CFrame.Angles(math.rad(-35), 0, 0))
					table.insert(parts, e.Spine2);    table.insert(cframes, cf * CFrame.new(0, 0.5, 4.8) * CFrame.Angles(math.rad(-45), 0, 0))
					table.insert(parts, e.MagmaCore); table.insert(cframes, cf * CFrame.new(0, 1.0, -4.2))
					table.insert(parts, e.ArmL);      table.insert(cframes, aLCF)
					table.insert(parts, e.ArmR);      table.insert(cframes, aRCF)
					table.insert(parts, e.ClawL);     table.insert(cframes, aLCF * CFrame.new(0, -6.4, -0.8))
					table.insert(parts, e.ClawR);     table.insert(cframes, aRCF * CFrame.new(0, -6.4, -0.8))
					table.insert(parts, e.LegL);      table.insert(cframes, cf * CFrame.new(-3.2, -8.5, 0) * CFrame.Angles(-swing * 0.7, 0, 0))
					table.insert(parts, e.LegR);      table.insert(cframes, cf * CFrame.new( 3.2, -8.5, 0) * CFrame.Angles( swing * 0.7, 0, 0))
					table.insert(parts, e.SkyBeacon); table.insert(cframes, CFrame.new(x, groundY + 135, z) * CFrame.Angles(0, 0, math.rad(90)))
				elseif isProbe then
					local hover = math.sin(elapsed * 3.8 + phase) * 1.4
					local pos = Vector3.new(x, groundY + 6.5 + hover, z)
					local cf = CFrame.lookAt(pos, pos + Vector3.new(dx, 0, dz))
					table.insert(parts, e.Body);    table.insert(cframes, cf)
					table.insert(parts, e.Ring);    table.insert(cframes, cf * CFrame.Angles(0, elapsed * 2.5, math.rad(90)))
					table.insert(parts, e.Eye);     table.insert(cframes, cf * CFrame.new(0, 0.1, -2.0))
					table.insert(parts, e.Antenna); table.insert(cframes, cf * CFrame.new(0, 3.1, 0))
					table.insert(parts, e.Tip);     table.insert(cframes, cf * CFrame.new(0, 4.6, 0))
				else
					local skitter = math.sin(elapsed * 8.5 + phase)
					local bob = math.abs(skitter) * (0.45 * s)
					local pos = Vector3.new(x, groundY + 2.6 * s + bob, z)
					local cf = CFrame.lookAt(pos, pos + Vector3.new(dx, 0, dz)) * CFrame.Angles(0, 0, skitter * math.rad(6))

					table.insert(parts, e.Body);   table.insert(cframes, cf)
					table.insert(parts, e.Head);   table.insert(cframes, cf * CFrame.new(0, 0.55 * s, -3.2 * s))
					table.insert(parts, e.EyeL);   table.insert(cframes, cf * CFrame.new(-0.85 * s, 0.9 * s, -4.7 * s) * CFrame.Angles(0, 0, math.rad(-16)))
					table.insert(parts, e.EyeR);   table.insert(cframes, cf * CFrame.new( 0.85 * s, 0.9 * s, -4.7 * s) * CFrame.Angles(0, 0, math.rad( 16)))
					table.insert(parts, e.Jaw);    table.insert(cframes, cf * CFrame.new(0, -0.2 * s, -4.65 * s))
					table.insert(parts, e.HornL);  table.insert(cframes, cf * CFrame.new(-1.4 * s, 2.2 * s, -3.0 * s) * CFrame.Angles(math.rad(-25), 0, math.rad(30)))
					table.insert(parts, e.HornR);  table.insert(cframes, cf * CFrame.new( 1.4 * s, 2.2 * s, -3.0 * s) * CFrame.Angles(math.rad(-25), 0, math.rad(-30)))
					table.insert(parts, e.Spine1); table.insert(cframes, cf * CFrame.new(0, 1.9 * s, -0.4 * s) * CFrame.Angles(math.rad(-22), 0, 0))
					table.insert(parts, e.Spine2); table.insert(cframes, cf * CFrame.new(0, 1.7 * s,  1.6 * s) * CFrame.Angles(math.rad(-32), 0, 0))

					local legOffsets = {
						{ -2.4 * s, -1.1 * s, -1.6 * s,  1 },
						{  2.4 * s, -1.1 * s, -1.6 * s, -1 },
						{ -2.4 * s, -1.1 * s,  1.6 * s, -1 },
						{  2.4 * s, -1.1 * s,  1.6 * s,  1 },
					}
					for i, lo in ipairs(legOffsets) do
						local leg = e.Legs[i]
						if leg then
							local sideSign = lo[1] < 0 and 1 or -1
							table.insert(parts, leg)
							table.insert(cframes, cf * CFrame.new(lo[1], lo[2], lo[3]) * CFrame.Angles(skitter * lo[4] * math.rad(28), 0, sideSign * math.rad(24)))
						end
					end
				end
			end
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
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
			if not m:GetAttribute("IsBoss") and not m:GetAttribute("IsInvasion") then count += 1 end
		end
		if count < GameConfig.MaxActiveMonsters then
			spawnRandomMonster()
		end
	end
end)

-- WorldEventManager hook: Alien Probe-Bot Invasion wave (drops actual hovering Probe-Bots right near the UFO!)
CombatBridge.SpawnInvasionWave = function(count, getUfoPos)
	local INVASION_CAP = 24
	task.spawn(function()
		for _ = 1, (count or 8) do
			-- Stop immediately if the Signal Jammer was already shattered or ended!
			if not CombatBridge.AlienJammerActive then break end

			local nonBoss = {}
			for _, m in ipairs(monstersFolder:GetChildren()) do
				if not m:GetAttribute("IsBoss") and not m:GetAttribute("IsInvasion") then
					table.insert(nonBoss, m)
				end
			end
			if #monstersFolder:GetChildren() >= INVASION_CAP and #nonBoss > 0 then
				nonBoss[1]:Destroy()
			end

			local liveUfo = type(getUfoPos) == "function" and getUfoPos() or getUfoPos
			local ufoX = typeof(liveUfo) == "Vector3" and liveUfo.X or 0
			local ufoZ = typeof(liveUfo) == "Vector3" and liveUfo.Z or -30

			-- Drop Probe-Bots close to the UFO's path (accessible on foot & by Rover!)
			local x, z = -220, 40
			local found = false
			for _ = 1, 14 do
				local tx = math.clamp(math.floor(ufoX + math.random(-95, 95)), -480, 480)
				local tz = math.clamp(math.floor(ufoZ + math.random(-95, 95)), -260, 260)
				if isMonsterSpotClear(tx, tz) then
					x, z = tx, tz
					found = true
					break
				end
			end
			if not found then
				local fallbacks = { { -220, 45 }, { 220, 45 }, { -195, -95 }, { 195, -95 }, { 0, 190 }, { -210, 185 } }
				local pick = fallbacks[math.random(1, #fallbacks)]
				x, z = pick[1], pick[2]
			end

			local landPos = Vector3.new(x, GameConfig.GetGroundY(x, z) + 5, z)
			local beamFrom = typeof(liveUfo) == "Vector3" and liveUfo or Vector3.new(x, 145, z)
			fireNearbyFX(landPos, 480, "LaserBeam", {
				From = beamFrom,
				To = landPos,
				Color = Color3.fromRGB(65, 245, 225),
				Sfx = "ProbeBeam",
			})
			fireNearbyFX(landPos, 380, "ImpactRing", {
				Position = landPos,
				Color = Color3.fromRGB(65, 245, 225),
				Size = 16,
			})
			createProbeBotModel(x, z)
			task.wait(0.75)
		end
	end)
end

-- WorldEventManager hook: Spawn the Seismic Core-Golem Boss at Nibley Park!
-- Uses median server DPS (so 1 AFK endgame player doesn't ruin solo fights for new players!).
CombatBridge.SpawnDreadBoss = function()
	if activeBoss and activeBoss.Parent then
		return activeBoss
	end
	bossContributors = {}
	local players = Players:GetPlayers()
	local playerCount = math.max(1, #players)

	local dpsList = {}
	for _, plr in ipairs(players) do
		local prof = PlayerState.Get(plr)
		if prof then
			local bCfg = GameConfig.Blasters[prof.BlasterLevel] or GameConfig.Blasters[1]
			local bestDps = (bCfg.Damage * (bCfg.Projectiles or 1)) / math.max(0.15, bCfg.Cooldown)
			if prof.EquippedVehicle and prof.EquippedVehicle > 0 then
				local vCfg = GameConfig.Vehicles[prof.EquippedVehicle]
				if vCfg then
					local vDps = (vCfg.BlasterDamage or 35) / 0.28
					if vDps > bestDps then bestDps = vDps end
				end
			end
			table.insert(dpsList, bestDps)
		end
	end
	table.sort(dpsList)
	local refDps = #dpsList > 0 and dpsList[math.ceil(#dpsList * 0.5)] or 85

	-- ~18-24 seconds of fun solo combat; scales cleanly for co-op teams!
	local bossHP = math.floor(1100 + refDps * 12 + (playerCount - 1) * 1400)
	local bossReward = math.floor(800 + refDps * 3.0)
	activeBossMaxHP = bossHP

	activeBoss = createMonsterModel({
		Name = BOSS_DISPLAY_NAME,
		HP = bossHP,
		Reward = bossReward,
		ArmorColor = Color3.fromRGB(22, 18, 26),
		SpikeColor = Color3.fromRGB(95, 24, 24),
		EyeColor = Color3.fromRGB(255, 65, 30),
	}, 475, -75, true)

	BossAlert:FireAllClients("Spawned", {
		Name = BOSS_DISPLAY_NAME,
		HP = bossHP,
		MaxHP = bossHP,
		Remaining = CombatBridge.BossRemaining or 180,
		Location = "Nibley Park (East)",
	})
	return activeBoss
end

-- Clean 180s timeout despawn so Boss never overlaps future World Events!
CombatBridge.DespawnDreadBoss = function()
	if activeBoss and activeBoss.Parent then
		activeBoss:Destroy()
	end
	activeBoss = nil
	bossContributors = {}
	BossAlert:FireAllClients("Retreated", {})
end

-- Sync live Boss banner for late-joining players!
CombatBridge.SendBossStatusTo = function(player)
	if activeBoss and activeBoss.Parent and not activeBoss:GetAttribute("Defeated") then
		BossAlert:FireClient(player, "Spawned", {
			Name = activeBoss:GetAttribute("DisplayName") or BOSS_DISPLAY_NAME,
			HP = math.max(0, math.ceil(activeBoss:GetAttribute("Health") or 0)),
			MaxHP = activeBossMaxHP,
			Remaining = CombatBridge.BossRemaining or 180,
			Location = "Nibley Park (East)",
		})
	end
end

CombatBridge.IsBossActive = function()
	return activeBoss ~= nil and activeBoss.Parent ~= nil
end
