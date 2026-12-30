-- MeteorManager.server.lua (ServerScriptService/MeteorManager)
-- Spawns falling glowing meteors across Mark Keppel Campus, Mountain St / Rossmoyne,
-- Nibley Park, and Verdugo Foothills, and handles both on-foot & vehicle mining.
-- v5.1: Building exclusion checks, T6 wall/sign clearance, slope-tilted CraterRings,
-- MinDamage tier gates, fractional piece accumulator (zero starter-pickaxe exploit!),
-- fixed concurrent hit shrinkage, distance-culled VisualFX, and PlayerRemoving cleanup.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PlayerState = require(ServerScriptService:WaitForChild("PlayerState"))
local CombatBridge = require(ServerScriptService:WaitForChild("CombatBridge"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local MineHit = Remotes:WaitForChild("MineHit")
local ShopAction = Remotes:WaitForChild("ShopAction")
local VisualFX = Remotes:WaitForChild("VisualFX")

local meteorsFolder = Instance.new("Folder")
meteorsFolder.Name = "Meteors"
meteorsFolder.Parent = workspace

-- Distance-culled VFX helper so distant impacts don't flood tablets/Chromebooks!
local function fireNearbyFX(pos, maxDist, kind, payload)
	for _, p in ipairs(Players:GetPlayers()) do
		local char = p.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and (hrp.Position - pos).Magnitude <= maxDist then
			VisualFX:FireClient(p, kind, payload)
		end
	end
end

-- Exact solid-structure exclusion boxes (Keppel buildings, 26 Glendale homes, HQ, Nibley playgrounds, Verdugo sign/ramps!)
local EXCLUSION_BOXES = {
	-- Brand Blvd HQ + 6 Plots
	{ MinX = -155, MaxX = 155, MinZ = -50, MaxZ = 125 },
	-- Mark Keppel School Buildings & Science Outpost (Dr. Maya Chen)
	{ MinX = -530, MaxX = -400, MinZ = -126, MaxZ = -84 }, -- MainHall
	{ MinX = -570, MaxX = -530, MinZ = -100, MaxZ = 10 },  -- ArtsWing
	{ MinX = -428, MaxX = -404, MinZ = 30, MaxZ = 54 },    -- KeppelScienceOutpost + Maya
	-- Nibley Park Playgrounds, Courts & Seismic Station (Scoutmaster Gus)
	{ MinX = 398, MaxX = 468, MinZ = 12, MaxZ = 72 },      -- Big Playground
	{ MinX = 500, MaxX = 560, MinZ = 15, MaxZ = 70 },      -- Tot Playground
	{ MinX = 380, MaxX = 402, MinZ = -62, MaxZ = -42 },    -- NibleySeismicStation + Gus
	-- Verdugo Trailhead Arch, Stunt Ramps, Mid-Ridge Camp & Summit Landmarks
	{ MinX = -24,  MaxX = 24,   MinZ = -444, MaxZ = -424 }, -- Trailhead Arch
	{ MinX = -258, MaxX = -222, MinZ = -366, MaxZ = -324 }, -- Lower Stunt Ramp W
	{ MinX = 222,  MaxX = 258,  MinZ = -366, MaxZ = -324 }, -- Lower Stunt Ramp E
	{ MinX = 136,  MaxX = 194,  MinZ = -474, MaxZ = -432 }, -- Mid-Ridge Ranger Camp
	{ MinX = 96,   MaxX = 134,  MinZ = -758, MaxZ = -720 }, -- Summit Sky-Jump Ramp
	{ MinX = -46,  MaxX = 46,   MinZ = -888, MaxZ = -804 }, -- V.S.A. Observatory Peak
	{ MinX = -486, MaxX = -394, MinZ = -892, MaxZ = -800 }, -- Starfall Crater Sanctuary
	{ MinX = 382,  MaxX = 508,  MinZ = -888, MaxZ = -800 }, -- Tongva Radio Peak & Lookout
}

-- All 26 Glendale Residential Lots (28x22 footprint + generous 6-stud yard clearance!)
local HOUSE_CENTERS = {
	{ -310, -210 }, { -250, -210 }, { -310, -135 }, { -250, -135 },
	{ -115, -210 }, { -60, -210 },  { 60, -210 },   { 125, -210 },
	{ 170, -135 },  { 105, -135 },  { 285, -210 },  { 285, -140 },
	{ 285, -15 },   { 285, 65 },    { -310, -15 },  { -310, 65 },
	{ -250, 65 },   { -490, 245 },  { -300, 245 },  { -110, 245 },
	{ 95, 245 },    { 295, 245 },   { 465, 245 },   { -260, 395 },
	{ 120, 395 },   { 430, 395 },
}
for _, hc in ipairs(HOUSE_CENTERS) do
	table.insert(EXCLUSION_BOXES, {
		MinX = hc[1] - 20,
		MaxX = hc[1] + 20,
		MinZ = hc[2] - 20,
		MaxZ = hc[2] + 20,
	})
end

local function isSpotClearOfBuildings(x, z, pad)
	local p = pad or 6
	for _, b in ipairs(EXCLUSION_BOXES) do
		if x >= (b.MinX - p) and x <= (b.MaxX + p) and z >= (b.MinZ - p) and z <= (b.MaxZ + p) then
			return false
		end
	end
	return true
end

-- Curated open spawn spots across Glendale & the expanded Verdugo Mountains!
local SPAWN_RECTS = {
	-- Tier 1: Mark Keppel Campus (field & blacktop) + open lawn just West of HQ!
	{ Tier = 1, MinX = -560, MaxX = -415, MinZ = 28,   MaxZ = 132, Weight = 3 },
	{ Tier = 1, MinX = -520, MaxX = -425, MinZ = -70,  MaxZ = 15,  Weight = 2 },
	{ Tier = 1, MinX = -265, MaxX = -195, MinZ = -45,  MaxZ = 120, Weight = 3 },

	-- Tier 2: Mountain St, Rossmoyne & Glenoaks open lots
	{ Tier = 2, MinX = -360, MaxX = -195, MinZ = -240, MaxZ = -95, Weight = 2 },
	{ Tier = 2, MinX = -165, MaxX = -25,  MinZ = -240, MaxZ = -95, Weight = 2 },
	{ Tier = 2, MinX = 25,   MaxX = 200,  MinZ = -240, MaxZ = -95, Weight = 2 },
	{ Tier = 2, MinX = 240,  MaxX = 345,  MinZ = -240, MaxZ = 130, Weight = 2 },
	{ Tier = 2, MinX = -360, MaxX = 345,  MinZ = 190,  MaxZ = 320, Weight = 3 },
	{ Tier = 2, MinX = -545, MaxX = -205, MinZ = 190,  MaxZ = 320, Weight = 2 },

	-- Tier 3: Nibley Park (open grass & courts clear of playgrounds!)
	{ Tier = 3, MinX = 392,  MaxX = 562,  MinZ = -210, MaxZ = 10,  Weight = 4 },

	-- Tier 4: Verdugo Foothills lower slope & Mid-Ridge Terrace
	{ Tier = 4, MinX = -520, MaxX = 520,  MinZ = -422, MaxZ = -288, Weight = 3 },
	{ Tier = 4, MinX = -520, MaxX = 520,  MinZ = -520, MaxZ = -442, Weight = 2 },

	-- Tier 5: Upper Verdugo Switchbacks & Tongva Radio Peak ridge (Magma Monoliths!)
	{ Tier = 5, MinX = -510, MaxX = 510,  MinZ = -715, MaxZ = -545, Weight = 3 },
	{ Tier = 5, MinX = 165,  MaxX = 540,  MinZ = -885, MaxZ = -745, Weight = 2 },

	-- Tier 6: V.S.A. Observatory Peak & Starfall Crater Sanctuary (Verdugo Rift Cores!)
	{ Tier = 6, MinX = -540, MaxX = -165, MinZ = -885, MaxZ = -745, Weight = 2 },
	{ Tier = 6, MinX = -165, MaxX = 165,  MinZ = -885, MaxZ = -745, Weight = 2 },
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
	for _ = 1, 16 do
		x = math.random(rect.MinX, rect.MaxX)
		z = math.random(rect.MinZ, rect.MaxZ)
		y = GameConfig.GetGroundY(x, z)
		if isSpotClearOfBuildings(x, z, cfg.Size * 0.55) and not isTooCloseToOtherMeteor(Vector3.new(x, y, z), cfg.Size * 2.2) then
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

	local origCoreSize = Vector3.new(cfg.Size, cfg.Size * 0.88, cfg.Size)

	-- Main rocky meteor core
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Shape = Enum.PartType.Ball
	core.Size = origCoreSize
	core:SetAttribute("OrigX", origCoreSize.X)
	core:SetAttribute("OrigY", origCoreSize.Y)
	core:SetAttribute("OrigZ", origCoreSize.Z)
	core.Color = cfg.RockColor
	core.Material = Enum.Material.Rock
	core.Anchored = true
	core.CanCollide = true
	core.CFrame = CFrame.new(startPos) * CFrame.Angles(math.random(), math.random(), math.random())
	core.Parent = model

	-- Glowing crystal spikes sticking out of the meteor!
	local spikeCount = 3 + math.min(4, tier)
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

	-- Scorched crater ring tilted cleanly to match Verdugo's 12-degree hillside!
	local crater = Instance.new("Part")
	crater.Name = "CraterRing"
	crater.Shape = Enum.PartType.Cylinder
	crater.Size = Vector3.new(0.45, cfg.Size * 1.45, cfg.Size * 1.45)
	crater.Color = Color3.fromRGB(58, 52, 50)
	crater.Material = Enum.Material.Slate
	crater.Anchored = true
	crater.CanCollide = false
	local slopePitch = GameConfig.GetGroundPitch(z)
	crater.CFrame = CFrame.new(x, y + 0.15, z) * CFrame.Angles(slopePitch, 0, math.rad(90))
	crater.Parent = model

	-- Only add PointLights on Tier 3+ meteors (cuts ~30 mobile fragment-shader lights while keeping big rocks radiant!)
	if tier >= 3 then
		local light = Instance.new("PointLight")
		light.Color = cfg.GlowColor
		light.Brightness = 1.8
		light.Range = 14 + tier * 4
		light.Parent = core
	end

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(cfg.GlowColor, Color3.fromRGB(255, 255, 255))
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
	emitter.Lifetime = NumberRange.new(0.55, 1.05)
	emitter.Rate = 4 + tier
	emitter.Speed = NumberRange.new(2, 5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Parent = core

	-- Overhead BillboardGui with Name, Tier Power Hint & Health Bar
	local bb = Instance.new("BillboardGui")
	bb.Name = "MeteorBillboard"
	bb.Size = UDim2.new(0, 165, 0, 52)
	bb.StudsOffset = Vector3.new(0, cfg.Size * 0.75 + 2.5, 0)
	bb.MaxDistance = 115
	bb.AlwaysOnTop = false
	bb.Parent = core

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 20)
	title.BackgroundTransparency = 1
	title.Text = cfg.Name .. ((cfg.MinDamage or 0) > 0 and (" (" .. tostring(cfg.MinDamage) .. "+ PWR)") or "")
	title.TextColor3 = cfg.GlowColor
	title.TextStrokeTransparency = 0.2
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Parent = bb

	local barBg = Instance.new("Frame")
	barBg.Name = "BarBg"
	barBg.Size = UDim2.new(0.9, 0, 0, 11)
	barBg.Position = UDim2.new(0.05, 0, 0, 23)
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
	hpLabel.Position = UDim2.new(0, 0, 0, 36)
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
			local steps = 14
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
				fireNearbyFX(landPos, 260, "ImpactRing", { Position = landPos, Color = cfg.GlowColor, Size = cfg.Size * 2.2, Sfx = "MeteorLand" })
			end
		end)
	end
end

-- Per-player tables (cleaned up on PlayerRemoving!)
local lastDrillTime = {}
local lastToughToast = {}
local lastCopilotFullToast = {}
local pieceCarry = {} -- Fractional accumulator so multi-hit & one-shot yields are 100% fair!
local copilotCarry = {} -- Fractional Co-Pilot 50% Plow Share accumulator!

Players.PlayerRemoving:Connect(function(player)
	lastDrillTime[player] = nil
	lastToughToast[player] = nil
	lastCopilotFullToast[player] = nil
	pieceCarry[player] = nil
	copilotCarry[player] = nil
end)

-- Helper: award 50% Co-Pilot Plow Share to a valid passenger without affecting driver's 100% haul!
local function awardCopilotShare(passengerPlr, driverExactPieces, pieceValue, fxPos, isShatter)
	if not passengerPlr or passengerPlr.Parent ~= Players then return end
	local pProfile = PlayerState.Get(passengerPlr)
	if not pProfile then return end
	local maxStorage = PlayerState.GetMaxStorage(passengerPlr)
	if (pProfile.MeteorPieces or 0) >= maxStorage then
		local now = os.clock()
		if not lastCopilotFullToast[passengerPlr] or (now - lastCopilotFullToast[passengerPlr]) >= 4.0 then
			lastCopilotFullToast[passengerPlr] = now
			ShopAction:FireClient(passengerPlr, "Toast", "🎒 Co-Pilot Cargo Full! Swing by Brand Blvd Launch Bay to sell!")
		end
		return
	end
	local shareExact = driverExactPieces * 0.5
	local carry = (copilotCarry[passengerPlr] or 0) + shareExact
	local grant = math.floor(carry)
	if isShatter and grant < 1 and carry >= 0.35 then
		grant = 1
		carry = math.max(0, carry - 1)
	else
		carry = carry - grant
	end
	copilotCarry[passengerPlr] = carry
	if grant > 0 then
		PlayerState.AddMeteorPieces(
			passengerPlr,
			grant,
			pieceValue,
			fxPos,
			isShatter and "Co-Pilot Plow Share!" or ""
		)
	end
end

-- Damage a meteor (called ONLY by on-foot Drills or Vehicle Plows — never Blasters!)
local function damageMeteor(meteorModel, player, damage, hitPos, yieldMult, isPlow, passengerPlr)
	if not meteorModel or not meteorModel.Parent or meteorModel.Parent ~= meteorsFolder then return false end
	if meteorModel:GetAttribute("Broken") then return false end

	local core = meteorModel.PrimaryPart
	if not core then return false end

	local tier = meteorModel:GetAttribute("Tier") or 1
	local cfg = GameConfig.MeteorTiers[tier] or GameConfig.MeteorTiers[1]
	local beaconMult = (os.clock() < (CombatBridge.OrbitalBeaconUntil or 0)) and 1.5 or 1.0
	local eventMult = (CombatBridge.MeteorCreditMult or 1.0) * beaconMult
	local pieceValue = math.floor((cfg.PieceValue or 5) * eventMult)

	-- Tier Power Gate: prevents Starter Pickaxe from cheesing T3-T6 rocks!
	local minDmg = cfg.MinDamage or 0
	if minDmg > 0 and damage < minDmg then
		if player then
			local now = os.clock()
			if not lastToughToast[player] or (now - lastToughToast[player]) > 2.2 then
				lastToughToast[player] = now
				ShopAction:FireClient(
					player,
					"Toast",
					"⛏ " .. cfg.Name .. " is too tough! Needs " .. tostring(minDmg) .. "+ Power (upgrade Drill or Vehicle)!"
				)
			end
		end
		return false
	end

	-- If player's backpack + vehicle storage is already full, nudge them to HQ Sell Pad BEFORE firing laser/damage!
	local p = player and PlayerState.Get(player)
	if player and p and p.MeteorPieces >= PlayerState.GetMaxStorage(player) then
		PlayerState.AddMeteorPieces(player, 1, pieceValue, hitPos or core.Position, "")
		return false
	end

	local prevHp = meteorModel:GetAttribute("Health") or cfg.MaxHealth
	local maxHp = math.max(1, meteorModel:GetAttribute("MaxHealth") or cfg.MaxHealth)
	local actualDmg = math.min(prevHp, math.max(1, damage))
	local newHp = prevHp - actualDmg
	meteorModel:SetAttribute("Health", newHp)
	updateHealthBar(meteorModel)

	-- Exact fractional yield accumulation (eliminates both the T6 floor exploit AND rounding drift!)
	local toolYield = yieldMult or 1.0
	local rebirthPieceMult = p and GameConfig.GetRebirthPieceMult(p.Rebirths) or 1.0
	local hpFraction = actualDmg / maxHp
	local exactPieces = (cfg.BasePieces or 8) * hpFraction * toolYield * rebirthPieceMult
	local carry = (player and pieceCarry[player] or 0) + exactPieces
	local earnedPieces = math.floor(carry)
	if player then
		pieceCarry[player] = carry - earnedPieces
	end

	local fxPos = hitPos or core.Position
	fireNearbyFX(fxPos, 220, "MineSparks", {
		Position = fxPos,
		Color = cfg.GlowColor,
		Sfx = isPlow and "PlowHit" or "DrillHit",
		Tier = tier,
	})

	-- Safe visual pulse using immutable OriginalSize (zero permanent shrinkage on concurrent hits!)
	local origSize = Vector3.new(
		core:GetAttribute("OrigX") or cfg.Size,
		core:GetAttribute("OrigY") or (cfg.Size * 0.88),
		core:GetAttribute("OrigZ") or cfg.Size
	)
	core.Size = origSize * 0.92
	task.delay(0.08, function()
		if core and core.Parent and not meteorModel:GetAttribute("Broken") then
			core.Size = origSize
		end
	end)

	if newHp <= 0 then
		meteorModel:SetAttribute("Broken", true)
		local pos = core.Position
		-- +25% shatter completion bonus + flush any remaining fractional carry >= 0.5!
		local shatterExact = (cfg.BasePieces or 8) * 0.25 * toolYield * rebirthPieceMult
		local finalCarry = (player and pieceCarry[player] or 0) + shatterExact
		local bonusPieces = math.max(1, math.floor(finalCarry + 0.5))
		if player then
			pieceCarry[player] = 0
		end
		local totalFinalPieces = earnedPieces + bonusPieces
		local multTag = ""
		if eventMult > 1 then
			local mStr = string.format("%.1f", eventMult):gsub("%.0$", "")
			multTag = " (" .. mStr .. "x Value!)"
		end
		local label = cfg.Name .. " Shattered" .. multTag .. "!"
		if player then
			PlayerState.AddMeteorPieces(player, totalFinalPieces, pieceValue, pos, label)
			PlayerState.RecordMeteor(player)
		end
		if isPlow and passengerPlr and passengerPlr ~= player then
			awardCopilotShare(passengerPlr, exactPieces + shatterExact, pieceValue, pos, true)
		end

		fireNearbyFX(pos, 260, "MeteorBurst", {
			Position = pos,
			Color = cfg.GlowColor,
			Size = cfg.Size,
			Sfx = "MeteorShatter",
			Tier = tier,
		})

		meteorModel:Destroy()
	else
		if player and earnedPieces > 0 then
			PlayerState.AddMeteorPieces(player, earnedPieces, pieceValue, fxPos, "")
		end
		if isPlow and passengerPlr and passengerPlr ~= player then
			awardCopilotShare(passengerPlr, exactPieces, pieceValue, fxPos, false)
		end
	end
	return true
end

CombatBridge.DamageMeteor = damageMeteor

-- Dramatic staggered Meteor Shower wave (strictly respects SHOWER_CAP = 58!)
CombatBridge.SpawnShowerWave = function(count)
	local SHOWER_CAP = 58
	task.spawn(function()
		for _ = 1, (count or 18) do
			local existing = meteorsFolder:GetChildren()
			if #existing >= SHOWER_CAP then
				local removed = false
				for _, m in ipairs(existing) do
					if (m:GetAttribute("Tier") or 1) == 1 then
						m:Destroy()
						removed = true
						break
					end
				end
				if not removed and existing[1] then
					existing[1]:Destroy()
				end
			end
			spawnMeteor(false)
			task.wait(0.65)
		end
	end)
end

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
		local targetPos = chosen.PrimaryPart.Position
		-- Only broadcast the mining laser beam if the hit actually landed (not blocked by full storage / power gate)!
		local hitOk = damageMeteor(chosen, player, drillCfg.Damage, targetPos, drillCfg.YieldMult or 1.0)
		if hitOk then
			fireNearbyFX(hrp.Position, 220, "LaserBeam", {
				From = hrp.Position + Vector3.new(0, 1, 0),
				To = targetPos,
				Color = drillCfg.Color,
			})
		end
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
