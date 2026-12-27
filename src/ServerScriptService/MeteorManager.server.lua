-- MeteorManager.lua (ServerScriptService/MeteorManager)
-- Spawns falling glowing meteors across Mark Keppel Campus, Mountain St / Rossmoyne,
-- Nibley Park, and Verdugo Foothills, and handles both on-foot & vehicle mining.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PlayerState = require(ServerScriptService:WaitForChild("PlayerState"))
local CombatBridge = require(ServerScriptService:WaitForChild("CombatBridge"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local MineHit = Remotes:WaitForChild("MineHit")
local VisualFX = Remotes:WaitForChild("VisualFX")

local meteorsFolder = Instance.new("Folder")
meteorsFolder.Name = "Meteors"
meteorsFolder.Parent = workspace

-- Curated open spawn spots across Glendale so meteors land in yards, fields, parks, and foothills
-- rather than inside houses!
local SPAWN_RECTS = {
	-- Tier 1: Mark Keppel Campus (school field, blacktop, west lawns)
	{ Tier = 1, MinX = -565, MaxX = -410, MinZ = -165, MaxZ = -95, Weight = 2 },
	{ Tier = 1, MinX = -565, MaxX = -415, MinZ = 25,   MaxZ = 135, Weight = 3 },
	{ Tier = 1, MinX = -355, MaxX = -215, MinZ = -55,  MaxZ = 125, Weight = 2 },

	-- Tier 2: Mountain St, Rossmoyne & Glenoaks Neighborhoods
	{ Tier = 2, MinX = -355, MaxX = -205, MinZ = -235, MaxZ = -110, Weight = 2 },
	{ Tier = 2, MinX = -150, MaxX = -35,  MinZ = -235, MaxZ = -110, Weight = 2 },
	{ Tier = 2, MinX = 35,   MaxX = 190,  MinZ = -235, MaxZ = -110, Weight = 2 },
	{ Tier = 2, MinX = 245,  MaxX = 340,  MinZ = -235, MaxZ = 130,  Weight = 2 },
	{ Tier = 2, MinX = -355, MaxX = 335,  MinZ = 195,  MaxZ = 315,  Weight = 3 },
	{ Tier = 2, MinX = -540, MaxX = -210, MinZ = 200,  MaxZ = 320,  Weight = 2 },

	-- Tier 3: Nibley Park (lawns, courts, playground perimeter!)
	{ Tier = 3, MinX = 390,  MaxX = 565,  MinZ = -210, MaxZ = 75,   Weight = 4 },

	-- Tier 4: Verdugo Foothills lower/mid slope
	{ Tier = 4, MinX = -530, MaxX = 530,  MinZ = -365, MaxZ = -290, Weight = 3 },

	-- Tier 5: Verdugo Foothills upper ridge (Magma Monoliths!)
	{ Tier = 5, MinX = -520, MaxX = 520,  MinZ = -418, MaxZ = -368, Weight = 3 },

	-- Tier 6: Verdugo Summit Plateau (Huge Rift Cores for Tier 15-20 rigs!)
	{ Tier = 6, MinX = -460, MaxX = 460,  MinZ = -445, MaxZ = -424, Weight = 2 },
}

local totalWeight = 0
for _, r in ipairs(SPAWN_RECTS) do
	totalWeight += r.Weight
end

local function pickSpawnRect()
	local roll = math.random() * totalWeight
	local acc = 0
	for _, r in ipairs(SPAWN_RECTS) do
		acc += r.Weight
		if roll <= acc then
			return r
		end
	end
	return SPAWN_RECTS[1]
end

local function isTooCloseToOtherMeteor(pos, minDist)
	for _, m in ipairs(meteorsFolder:GetChildren()) do
		local core = m.PrimaryPart
		if core and (core.Position - pos).Magnitude < minDist then
			return true
		end
	end
	return false
end

local function updateHealthBar(meteorModel)
	local core = meteorModel.PrimaryPart
	if not core then return end
	local hp = meteorModel:GetAttribute("Health") or 0
	local maxHp = meteorModel:GetAttribute("MaxHealth") or 1
	local bb = core:FindFirstChild("MeteorBillboard")
	if not bb then return end
	local bg = bb:FindFirstChild("BarBg")
	local fill = bg and bg:FindFirstChild("Fill")
	local hpLabel = bb:FindFirstChild("HPLabel")
	if fill then
		fill.Size = UDim2.new(math.clamp(hp / maxHp, 0, 1), 0, 1, 0)
	end
	if hpLabel then
		hpLabel.Text = tostring(math.max(0, math.ceil(hp))) .. " / " .. tostring(maxHp)
	end
end

local function spawnMeteor(instant)
	local rect = pickSpawnRect()
	local tier = rect.Tier
	local cfg = GameConfig.MeteorTiers[tier]

	local x, z, y
	local foundSpot = false
	for _ = 1, 10 do
		x = math.random(rect.MinX, rect.MaxX)
		z = math.random(rect.MinZ, rect.MaxZ)
		y = GameConfig.GetGroundY(x, z)
		if not isTooCloseToOtherMeteor(Vector3.new(x, y, z), cfg.Size * 2.2) then
			foundSpot = true
			break
		end
	end
	if not foundSpot then return end

	local model = Instance.new("Model")
	model.Name = "Meteor_T" .. tostring(tier)
	model:SetAttribute("Tier", tier)
	model:SetAttribute("Health", cfg.MaxHealth)
	model:SetAttribute("MaxHealth", cfg.MaxHealth)
	model:SetAttribute("PieceValue", cfg.PieceValue)
	model:SetAttribute("IsMeteor", true)

	local landY = y + cfg.Size * 0.42
	local startY = instant and landY or (landY + 95)
	local startPos = Vector3.new(x, startY, z)
	local landPos = Vector3.new(x, landY, z)

	-- Main rocky meteor core
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Shape = Enum.PartType.Ball
	core.Size = Vector3.new(cfg.Size, cfg.Size * 0.88, cfg.Size)
	core.Color = cfg.RockColor
	core.Material = Enum.Material.Rock
	core.Anchored = true
	core.CanCollide = true
	core.CFrame = CFrame.new(startPos) * CFrame.Angles(math.random(), math.random(), math.random())
	core.Parent = model

	-- Glowing crystal spikes sticking out of the meteor!
	local spikeCount = 3 + tier
	local spikes = {}
	for i = 1, spikeCount do
		local spike = Instance.new("Part")
		spike.Name = "Crystal" .. tostring(i)
		spike.Size = Vector3.new(cfg.Size * 0.28, cfg.Size * 0.72, cfg.Size * 0.28)
		spike.Color = cfg.GlowColor
		spike.Material = Enum.Material.Neon
		spike.Anchored = true
		spike.CanCollide = false
		local angleY = (i / spikeCount) * math.pi * 2
		local tilt = math.rad(28 + (i % 3) * 14)
		local offset = CFrame.Angles(0, angleY, 0) * CFrame.Angles(tilt, 0, 0) * CFrame.new(0, cfg.Size * 0.42, 0)
		spike.CFrame = CFrame.new(startPos) * offset
		spike.Parent = model
		table.insert(spikes, { Part = spike, Offset = offset })
	end

	-- Scorched crater ring underneath once landed
	local crater = Instance.new("Part")
	crater.Name = "CraterRing"
	crater.Shape = Enum.PartType.Cylinder
	crater.Size = Vector3.new(0.45, cfg.Size * 1.55, cfg.Size * 1.55)
	crater.Color = Color3.fromRGB(58, 52, 50)
	crater.Material = Enum.Material.Slate
	crater.Anchored = true
	crater.CanCollide = false
	crater.CFrame = CFrame.new(x, y + 0.15, z) * CFrame.Angles(0, 0, math.rad(90))
	crater.Parent = model

	local light = Instance.new("PointLight")
	light.Color = cfg.GlowColor
	light.Brightness = 2.0
	light.Range = 14 + tier * 5
	light.Parent = core

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(cfg.GlowColor, Color3.fromRGB(255, 255, 255))
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
	emitter.Lifetime = NumberRange.new(0.6, 1.2)
	emitter.Rate = 6 + tier * 2
	emitter.Speed = NumberRange.new(2, 5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Parent = core

	-- Overhead BillboardGui with Name & Health Bar
	local bb = Instance.new("BillboardGui")
	bb.Name = "MeteorBillboard"
	bb.Size = UDim2.new(0, 150, 0, 48)
	bb.StudsOffset = Vector3.new(0, cfg.Size * 0.75 + 2.5, 0)
	bb.MaxDistance = 120
	bb.AlwaysOnTop = false
	bb.Parent = core

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 20)
	title.BackgroundTransparency = 1
	title.Text = cfg.Name
	title.TextColor3 = cfg.GlowColor
	title.TextStrokeTransparency = 0.2
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Parent = bb

	local barBg = Instance.new("Frame")
	barBg.Name = "BarBg"
	barBg.Size = UDim2.new(0.9, 0, 0, 11)
	barBg.Position = UDim2.new(0.05, 0, 0, 22)
	barBg.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
	barBg.BorderSizePixel = 0
	barBg.Parent = bb

	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0, 5)
	barCorner.Parent = barBg

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = cfg.GlowColor
	fill.BorderSizePixel = 0
	fill.Parent = barBg

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 5)
	fillCorner.Parent = fill

	local hpLabel = Instance.new("TextLabel")
	hpLabel.Name = "HPLabel"
	hpLabel.Size = UDim2.new(1, 0, 0, 14)
	hpLabel.Position = UDim2.new(0, 0, 0, 34)
	hpLabel.BackgroundTransparency = 1
	hpLabel.Text = tostring(cfg.MaxHealth) .. " / " .. tostring(cfg.MaxHealth)
	hpLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	hpLabel.TextStrokeTransparency = 0.3
	hpLabel.Font = Enum.Font.GothamBold
	hpLabel.TextScaled = true
	hpLabel.Parent = bb

	model.PrimaryPart = core
	model.Parent = meteorsFolder

	-- Dramatic falling meteor streak!
	if not instant then
		task.spawn(function()
			local fallTime = 0.65
			local steps = 16
			for s = 1, steps do
				if not model.Parent then return end
				local alpha = s / steps
				local curPos = startPos:Lerp(landPos, alpha * alpha)
				core.CFrame = CFrame.new(curPos) * CFrame.Angles(alpha * 2, alpha * 3, 0)
				for _, sp in ipairs(spikes) do
					sp.Part.CFrame = CFrame.new(curPos) * sp.Offset
				end
				task.wait(fallTime / steps)
			end
			if model.Parent then
				VisualFX:FireAllClients("ImpactRing", { Position = landPos, Color = cfg.GlowColor, Size = cfg.Size * 2.2 })
			end
		end)
	end
end

-- Damage a meteor (called ONLY by on-foot Drills or Vehicle Plows — never Blasters!)
-- Pieces earned scale proportionally with HP removed * yieldMult * RebirthPieceMult,
-- so stronger drills & vehicles ALWAYS earn more pieces and faster!
local function damageMeteor(meteorModel, player, damage, hitPos, yieldMult)
	if not meteorModel or not meteorModel.Parent or meteorModel.Parent ~= meteorsFolder then return end
	if meteorModel:GetAttribute("Broken") then return end

	local core = meteorModel.PrimaryPart
	if not core then return end

	local tier = meteorModel:GetAttribute("Tier") or 1
	local cfg = GameConfig.MeteorTiers[tier] or GameConfig.MeteorTiers[1]
	local eventMult = CombatBridge.MeteorCreditMult or 1.0
	local pieceValue = math.floor((cfg.PieceValue or 8) * eventMult)

	-- If player's backpack + vehicle storage is already full, nudge them to HQ Sell Pad!
	local p = player and PlayerState.Get(player)
	if player and p and p.MeteorPieces >= PlayerState.GetMaxStorage(player) then
		PlayerState.AddMeteorPieces(player, 1, pieceValue, hitPos or core.Position, "")
		return
	end

	local prevHp = meteorModel:GetAttribute("Health") or cfg.MaxHealth
	local maxHp = math.max(1, meteorModel:GetAttribute("MaxHealth") or cfg.MaxHealth)
	local actualDmg = math.min(prevHp, math.max(1, damage))
	local newHp = prevHp - actualDmg
	meteorModel:SetAttribute("Health", newHp)
	updateHealthBar(meteorModel)

	local toolYield = yieldMult or 1.0
	local rebirthPieceMult = p and GameConfig.GetRebirthPieceMult(p.Rebirths) or 1.0
	local hpFraction = actualDmg / maxHp
	local earnedPieces = math.max(1, math.floor((cfg.BasePieces or 10) * hpFraction * toolYield * rebirthPieceMult + 0.5))

	VisualFX:FireAllClients("MineSparks", {
		Position = hitPos or core.Position,
		Color = cfg.GlowColor,
	})

	-- Quick visual pulse on hit
	local origSize = core.Size
	core.Size = origSize * 0.92
	task.delay(0.08, function()
		if core and core.Parent and not meteorModel:GetAttribute("Broken") then
			core.Size = origSize
		end
	end)

	if newHp <= 0 then
		meteorModel:SetAttribute("Broken", true)
		local pos = core.Position
		-- +25% shatter completion bonus on top of the final hit's proportional yield!
		local shatterBonus = math.max(1, math.floor((cfg.BasePieces or 10) * 0.25 * toolYield * rebirthPieceMult))
		local totalFinalPieces = earnedPieces + shatterBonus
		local label = eventMult > 1 and (cfg.Name .. " Shattered (2x Value!)") or (cfg.Name .. " Shattered!")
		if player then
			PlayerState.AddMeteorPieces(player, totalFinalPieces, pieceValue, pos, label)
			PlayerState.RecordMeteor(player)
		end

		VisualFX:FireAllClients("MeteorBurst", {
			Position = pos,
			Color = cfg.GlowColor,
			Size = cfg.Size,
		})

		meteorModel:Destroy()
	else
		if player then
			PlayerState.AddMeteorPieces(player, earnedPieces, pieceValue, hitPos or core.Position, "")
		end
	end
end

CombatBridge.DamageMeteor = damageMeteor

-- Dramatic staggered Meteor Shower wave (respects performance cap of 58 active meteors!)
CombatBridge.SpawnShowerWave = function(count)
	local SHOWER_CAP = 58
	task.spawn(function()
		for _ = 1, (count or 18) do
			local existing = meteorsFolder:GetChildren()
			if #existing >= SHOWER_CAP then
				for _, m in ipairs(existing) do
					if (m:GetAttribute("Tier") or 1) == 1 then
						m:Destroy()
						break
					end
				end
			end
			spawnMeteor(false)
			task.wait(0.65)
		end
	end)
end

-- Server cooldown tracking per player for on-foot Drill hits
local lastDrillTime = {}

MineHit.OnServerEvent:Connect(function(player, targetMeteor)
	local profile = PlayerState.Get(player)
	if not profile then return end
	local drillCfg = GameConfig.Drills[profile.DrillLevel] or GameConfig.Drills[1]

	local now = os.clock()
	if lastDrillTime[player] and (now - lastDrillTime[player]) < (drillCfg.Cooldown * 0.85) then
		return
	end
	lastDrillTime[player] = now

	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local chosen = nil
	if typeof(targetMeteor) == "Instance" and targetMeteor:IsA("Model") and targetMeteor.Parent == meteorsFolder then
		local core = targetMeteor.PrimaryPart
		if core and (core.Position - hrp.Position).Magnitude <= (drillCfg.Range + core.Size.X) then
			chosen = targetMeteor
		end
	end

	if not chosen then
		local bestDist = drillCfg.Range + 10
		for _, m in ipairs(meteorsFolder:GetChildren()) do
			local core = m.PrimaryPart
			if core then
				local d = (core.Position - hrp.Position).Magnitude
				if d < bestDist then
					bestDist = d
					chosen = m
				end
			end
		end
	end

	if chosen and chosen.PrimaryPart then
		VisualFX:FireAllClients("LaserBeam", {
			From = hrp.Position + Vector3.new(0, 1, 0),
			To = chosen.PrimaryPart.Position,
			Color = drillCfg.Color,
		})
		damageMeteor(chosen, player, drillCfg.Damage, chosen.PrimaryPart.Position, drillCfg.YieldMult or 1.0)
	end
end)

-- Initial meteor population across Glendale!
for _ = 1, GameConfig.MaxActiveMeteors do
	spawnMeteor(true)
end

-- Keep meteors falling from the sky over time!
task.spawn(function()
	while true do
		task.wait(2.2)
		if #meteorsFolder:GetChildren() < GameConfig.MaxActiveMeteors then
			spawnMeteor(false)
		end
	end
end)
