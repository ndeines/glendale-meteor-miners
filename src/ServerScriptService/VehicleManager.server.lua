-- VehicleManager.server.lua (ServerScriptService/VehicleManager)
-- Spawns 20 progressively bigger & stronger drivable Glendale vehicles across 5 classes!
-- v5.1: Enforces DriveSeat ownership (prevents Tier-20 hijacking!), unequips tools on sit,
-- resets network ownership cleanly on exit, adds non-colliding PlayerVehicles collision group,
-- fixes HoverRig slope catching & Stabilizer hill-climbing, fires BOTH twin cannons on T13-20,
-- safe clear-space HQ spawning + 1.5s spawn debounce, and PlayerRemoving cleanup!

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PlayerState = require(ServerScriptService:WaitForChild("PlayerState"))
local CombatBridge = require(ServerScriptService:WaitForChild("CombatBridge"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local SpawnVehicleRemote = Remotes:WaitForChild("SpawnVehicle")
local VehicleFire = Remotes:WaitForChild("VehicleFire")
local ShopAction = Remotes:WaitForChild("ShopAction")

local vehiclesFolder = Instance.new("Folder")
vehiclesFolder.Name = "PlayerVehicles"
vehiclesFolder.Parent = workspace

-- Collision group so 6 players spawning at HQ Plaza or SellPad never launch each other!
local VEHICLE_GROUP = "PlayerVehiclesGroup"
pcall(function()
	PhysicsService:RegisterCollisionGroup(VEHICLE_GROUP)
	PhysicsService:CollisionGroupSetCollidable(VEHICLE_GROUP, VEHICLE_GROUP, false)
end)

local function setVehicleCollisionGroup(part)
	pcall(function()
		part.CollisionGroup = VEHICLE_GROUP
	end)
end

local function weld(p0, p1)
	local w = Instance.new("WeldConstraint")
	w.Part0 = p0
	w.Part1 = p1
	w.Parent = p1
	return w
end

local function addPart(model, chassis, props)
	local p = Instance.new("Part")
	p.Name = props.Name or "Part"
	p.Size = props.Size
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	if props.Shape then p.Shape = props.Shape end
	p.CanCollide = props.CanCollide == true
	p.Massless = props.Massless ~= false
	p.Transparency = props.Transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = chassis.CFrame * props.Offset
	p.Parent = model
	setVehicleCollisionGroup(p)
	weld(chassis, p)
	return p
end

-- Check if a spawn point avoids HQ Garage, Guide Sign, Sell Pillars, NPCs, Outposts, and Refinery Plot towers
local function isClearSpawnSpot(x, z, halfR)
	-- HQ Garage Back & Roof
	if x >= -48 - halfR and x <= 48 + halfR and z >= -40 - halfR and z <= 4 + halfR then return false end
	-- HQ Guide Sign
	if x >= -88 - halfR and x <= -48 + halfR and z >= -24 - halfR and z <= -8 + halfR then return false end
	-- Director Vance & Launch Bay Sell Pillars
	if math.abs(x - (-28)) < (5 + halfR) and math.abs(z - 18) < (5 + halfR) then return false end
	if math.abs(x - 46) < (4 + halfR) and math.abs(z - 22) < (4 + halfR) then return false end
	if math.abs(x - 82) < (4 + halfR) and math.abs(z - 22) < (4 + halfR) then return false end
	-- Field Outposts (Keppel Science Outpost & Nibley Seismic Station)
	if x >= -424 - halfR and x <= -408 + halfR and z >= 34 - halfR and z <= 50 + halfR then return false end
	if x >= 384 - halfR and x <= 398 + halfR and z >= -58 - halfR and z <= -46 + halfR then return false end
	-- 6 Refinery Plot centers
	local plotCenters = {
		{ -76, 94 }, { -30, 94 }, { 30, 94 }, { 76, 94 }, { -128, 36 }, { 128, 36 },
	}
	for _, pc in ipairs(plotCenters) do
		if math.abs(x - pc[1]) < (17 + halfR) and math.abs(z - pc[2]) < (15 + halfR) then
			return false
		end
	end
	return true
end

local function buildVehicleModel(player, vCfg)
	local s = vCfg.Scale
	local cls = vCfg.Class or "Quad"
	local profile = PlayerState.Get(player)
	local speedBonus = GameConfig.GetRebirthSpeedBonus(profile and profile.Rebirths or 0)

	local model = Instance.new("Model")
	model.Name = player.Name .. "_" .. vCfg.Name:gsub("%s+", "")
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("OwnerName", player.Name)
	model:SetAttribute("VehicleId", vCfg.Id)
	model:SetAttribute("VehicleClass", cls)
	model:SetAttribute("MaxSpeed", math.floor(vCfg.MaxSpeed * speedBonus))
	model:SetAttribute("BoostSpeed", math.floor(vCfg.BoostSpeed * speedBonus))
	model:SetAttribute("TurnSpeed", vCfg.TurnSpeed)
	model:SetAttribute("MineDamage", vCfg.MineDamage)
	model:SetAttribute("MineRadius", vCfg.MineRadius)
	model:SetAttribute("YieldMult", vCfg.YieldMult or 1.5)
	model:SetAttribute("BlasterDamage", vCfg.BlasterDamage)

	-- Pick a clean obstacle-free spawn position!
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local flatLook = hrp and Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z) or Vector3.new(0, 0, 1)
	if flatLook.Magnitude < 0.01 then flatLook = Vector3.new(0, 0, 1) else flatLook = flatLook.Unit end

	local basePos = hrp and hrp.Position or Vector3.new(0, 4, 42)
	local spawnDist = 11 + s * 4.2
	local halfR = 4.5 * s
	local gx, gz = basePos.X + flatLook.X * spawnDist, basePos.Z + flatLook.Z * spawnDist
	local chosenLook = flatLook

	if not isClearSpawnSpot(gx, gz, halfR) then
		-- Try South (+Z), East (+X), West (-X), or open center HQ Plaza driveway!
		local fallbacks = {
			{ basePos.X, basePos.Z + spawnDist, Vector3.new(0, 0, 1) },
			{ basePos.X + spawnDist, basePos.Z, Vector3.new(1, 0, 0) },
			{ basePos.X - spawnDist, basePos.Z, Vector3.new(-1, 0, 0) },
			{ 0, 44, Vector3.new(1, 0, 0) },
		}
		for _, fb in ipairs(fallbacks) do
			if isClearSpawnSpot(fb[1], fb[2], halfR) then
				gx, gz, chosenLook = fb[1], fb[2], fb[3]
				break
			end
		end
	end

	-- Extra clearance on Verdugo hill so front ski/wheels never clip into the 12-deg slope!
	local slopeExtra = gz < -265 and (2.2 * s) or 0
	local gy = GameConfig.GetGroundY(gx, gz) + 3.2 * s + 2.2 + slopeExtra
	local spawnPos = Vector3.new(gx, gy, gz)
	local spawnCF = CFrame.lookAt(spawnPos, spawnPos + chosenLook)

	local chassisW = (cls == "Quad" and 5.4 or (cls == "HoverRig" and 7.2 or 6.2)) * s
	local chassisL = (cls == "Quad" and 9.2 or (cls == "Truck" and 10.6 or 11.4)) * s

	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Size = Vector3.new(chassisW, 1.4 * s, chassisL)
	chassis.Color = vCfg.BodyColor
	chassis.Material = Enum.Material.SmoothPlastic
	chassis.CanCollide = true
	chassis.TopSurface = Enum.SurfaceType.Smooth
	chassis.BottomSurface = Enum.SurfaceType.Smooth
	chassis.CFrame = spawnCF
	chassis.CustomPhysicalProperties = PhysicalProperties.new(1.5, 0.08, 0.0, 1, 1)
	chassis.Parent = model
	setVehicleCollisionGroup(chassis)

	-- Smooth low-friction FrontSki wedge so ALL 5 classes glide smoothly up Verdugo Foothills!
	local frontSki = Instance.new("WedgePart")
	frontSki.Name = "FrontSki"
	frontSki.Size = Vector3.new(chassisW * 0.92, 1.3 * s, 3.0 * s)
	frontSki.Color = vCfg.AccentColor
	frontSki.Material = Enum.Material.Metal
	frontSki.CanCollide = true
	frontSki.Massless = true
	frontSki.CustomPhysicalProperties = PhysicalProperties.new(0.2, 0.02, 0.0, 1, 1)
	frontSki.CFrame = chassis.CFrame * CFrame.new(0, -0.35 * s, -(chassisL * 0.5 + 1.1 * s)) * CFrame.Angles(0, math.rad(180), 0)
	frontSki.Parent = model
	setVehicleCollisionGroup(frontSki)
	weld(chassis, frontSki)

	-- Driver Seat
	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriveSeat"
	seat.Size = Vector3.new(2.2, 0.6, 2.2)
	seat.Color = Color3.fromRGB(36, 40, 48)
	seat.Material = Enum.Material.SmoothPlastic
	seat.HeadsUpDisplay = false
	seat.CanCollide = false
	seat.Massless = true
	seat.CFrame = chassis.CFrame * CFrame.new(vCfg.Seats >= 2 and (-1.35 * s) or 0, 1.1 * s, 0.3 * s)
	seat.Parent = model
	setVehicleCollisionGroup(seat)
	weld(chassis, seat)

	if vCfg.Seats >= 2 then
		local pSeat = Instance.new("Seat")
		pSeat.Name = "PassengerSeat"
		pSeat.Size = Vector3.new(2.2, 0.6, 2.2)
		pSeat.Color = Color3.fromRGB(48, 54, 66)
		pSeat.Material = Enum.Material.SmoothPlastic
		pSeat.CanCollide = false
		pSeat.Massless = true
		pSeat.CFrame = chassis.CFrame * CFrame.new(1.35 * s, 1.1 * s, 0.3 * s)
		pSeat.Parent = model
		setVehicleCollisionGroup(pSeat)
		weld(chassis, pSeat)
	end

	-- Class-distinct body silhouettes with 1960s V.S.A. retro chrome & tailfin styling!
	local chromeColor = Color3.fromRGB(224, 232, 240)
	if cls == "Quad" then
		addPart(model, chassis, { Name = "FrontHood", Size = Vector3.new(3.6 * s, 1.1 * s, 3.0 * s), Color = vCfg.BodyColor, Offset = CFrame.new(0, 1.1 * s, -2.5 * s) })
		addPart(model, chassis, { Name = "ChromeBumper", Size = Vector3.new(4.2 * s, 0.35 * s, 0.55 * s), Color = chromeColor, Material = Enum.Material.Metal, Offset = CFrame.new(0, 0.9 * s, -4.1 * s) })
		addPart(model, chassis, { Name = "Handlebar", Size = Vector3.new(3.4 * s, 0.45 * s, 0.45 * s), Color = chromeColor, Material = Enum.Material.Metal, Offset = CFrame.new(0, 2.0 * s, -1.6 * s) })
		addPart(model, chassis, { Name = "RollBar", Size = Vector3.new(4.0 * s, 2.1 * s, 0.45 * s), Color = vCfg.AccentColor, Material = Enum.Material.Metal, Offset = CFrame.new(0, 2.0 * s, 2.5 * s) })
		addPart(model, chassis, { Name = "BedCrystal", Size = Vector3.new(3.0 * s, 0.85 * s, 2.0 * s), Color = vCfg.BlasterColor, Material = Enum.Material.Neon, Transparency = 0.85, Offset = CFrame.new(0, 1.15 * s, 3.2 * s) })
	elseif cls == "Truck" then
		addPart(model, chassis, { Name = "Cab", Size = Vector3.new(5.4 * s, 2.3 * s, 4.0 * s), Color = vCfg.BodyColor, Offset = CFrame.new(0, 1.85 * s, -0.5 * s) })
		addPart(model, chassis, { Name = "Windshield", Size = Vector3.new(4.9 * s, 1.2 * s, 0.35 * s), Color = Color3.fromRGB(145, 225, 255), Material = Enum.Material.Glass, Transparency = 0.25, Offset = CFrame.new(0, 2.15 * s, -2.55 * s) })
		addPart(model, chassis, { Name = "ChromeGrille", Size = Vector3.new(2.6 * s, 0.55 * s, 0.45 * s), Color = chromeColor, Material = Enum.Material.Metal, Offset = CFrame.new(0, 0.95 * s, -(chassisL * 0.5 + 0.1 * s)) })
		addPart(model, chassis, { Name = "BedLeft", Size = Vector3.new(0.55 * s, 1.5 * s, 4.4 * s), Color = vCfg.AccentColor, Offset = CFrame.new(-2.65 * s, 1.4 * s, 3.2 * s) })
		addPart(model, chassis, { Name = "BedRight", Size = Vector3.new(0.55 * s, 1.5 * s, 4.4 * s), Color = vCfg.AccentColor, Offset = CFrame.new(2.65 * s, 1.4 * s, 3.2 * s) })
		-- 1960s Googie Chrome Tailfins cleanly seated on BedLeft/BedRight!
		addPart(model, chassis, { Name = "TailfinL", Size = Vector3.new(0.32 * s, 1.45 * s, 3.0 * s), Color = chromeColor, Material = Enum.Material.Metal, Offset = CFrame.new(-2.65 * s, 2.35 * s, 4.15 * s) * CFrame.Angles(math.rad(-14), 0, 0) })
		addPart(model, chassis, { Name = "TailfinR", Size = Vector3.new(0.32 * s, 1.45 * s, 3.0 * s), Color = chromeColor, Material = Enum.Material.Metal, Offset = CFrame.new(2.65 * s, 2.35 * s, 4.15 * s) * CFrame.Angles(math.rad(-14), 0, 0) })
		addPart(model, chassis, { Name = "BedCrystal", Size = Vector3.new(4.4 * s, 1.15 * s, 3.8 * s), Color = vCfg.BlasterColor, Material = Enum.Material.Neon, Transparency = 0.85, Offset = CFrame.new(0, 1.25 * s, 3.2 * s) })
	elseif cls == "Excavator" then
		addPart(model, chassis, { Name = "Cab", Size = Vector3.new(5.8 * s, 2.6 * s, 4.8 * s), Color = vCfg.BodyColor, Material = Enum.Material.Metal, Offset = CFrame.new(0, 2.0 * s, 0.2 * s) })
		addPart(model, chassis, { Name = "Visor", Size = Vector3.new(5.2 * s, 1.3 * s, 0.4 * s), Color = Color3.fromRGB(255, 225, 95), Material = Enum.Material.Neon, Transparency = 0.2, Offset = CFrame.new(0, 2.35 * s, -2.25 * s) })
		addPart(model, chassis, { Name = "ChromeRoofTrim", Size = Vector3.new(5.9 * s, 0.28 * s, 4.9 * s), Color = chromeColor, Material = Enum.Material.Metal, Offset = CFrame.new(0, 3.35 * s, 0.2 * s) })
		addPart(model, chassis, { Name = "ExhaustL", Size = Vector3.new(0.65 * s, 3.2 * s, 0.65 * s), Color = chromeColor, Material = Enum.Material.Metal, Offset = CFrame.new(-2.8 * s, 2.6 * s, 2.2 * s) })
		addPart(model, chassis, { Name = "ExhaustR", Size = Vector3.new(0.65 * s, 3.2 * s, 0.65 * s), Color = chromeColor, Material = Enum.Material.Metal, Offset = CFrame.new(2.8 * s, 2.6 * s, 2.2 * s) })
		addPart(model, chassis, { Name = "BedCrystal", Size = Vector3.new(4.6 * s, 1.3 * s, 3.6 * s), Color = vCfg.BlasterColor, Material = Enum.Material.Neon, Transparency = 0.85, Offset = CFrame.new(0, 1.35 * s, 3.8 * s) })
	elseif cls == "Monster" then
		addPart(model, chassis, { Name = "Cab", Size = Vector3.new(5.6 * s, 2.5 * s, 5.0 * s), Color = vCfg.BodyColor, Offset = CFrame.new(0, 2.1 * s, -0.3 * s) })
		addPart(model, chassis, { Name = "Windshield", Size = Vector3.new(5.0 * s, 1.2 * s, 0.4 * s), Color = Color3.fromRGB(130, 225, 255), Material = Enum.Material.Glass, Transparency = 0.2, Offset = CFrame.new(0, 2.4 * s, -2.85 * s) })
		addPart(model, chassis, { Name = "Supercharger", Size = Vector3.new(2.2 * s, 1.3 * s, 2.4 * s), Color = chromeColor, Material = Enum.Material.Metal, Offset = CFrame.new(0, 1.65 * s, -4.0 * s) })
		addPart(model, chassis, { Name = "TailfinL", Size = Vector3.new(0.35 * s, 1.6 * s, 3.2 * s), Color = chromeColor, Material = Enum.Material.Metal, Offset = CFrame.new(-2.9 * s, 1.55 * s, 4.1 * s) * CFrame.Angles(math.rad(-12), 0, 0) })
		addPart(model, chassis, { Name = "TailfinR", Size = Vector3.new(0.35 * s, 1.6 * s, 3.2 * s), Color = chromeColor, Material = Enum.Material.Metal, Offset = CFrame.new(2.9 * s, 1.55 * s, 4.1 * s) * CFrame.Angles(math.rad(-12), 0, 0) })
		addPart(model, chassis, { Name = "BedCrystal", Size = Vector3.new(4.8 * s, 1.4 * s, 3.6 * s), Color = vCfg.BlasterColor, Material = Enum.Material.Neon, Transparency = 0.85, Offset = CFrame.new(0, 1.5 * s, 3.8 * s) })
	else -- HoverRig
		addPart(model, chassis, { Name = "HullCanopy", Size = Vector3.new(6.2 * s, 2.5 * s, 6.2 * s), Color = vCfg.BodyColor, Material = Enum.Material.Metal, Offset = CFrame.new(0, 1.9 * s, 0) })
		addPart(model, chassis, { Name = "CockpitDome", Size = Vector3.new(4.8 * s, 1.5 * s, 3.2 * s), Color = vCfg.AccentColor, Material = Enum.Material.Neon, Transparency = 0.2, Offset = CFrame.new(0, 2.6 * s, -1.2 * s) })
		addPart(model, chassis, { Name = "ChromeSpine", Size = Vector3.new(1.1 * s, 0.9 * s, 3.2 * s), Color = chromeColor, Material = Enum.Material.Metal, Offset = CFrame.new(0, 3.3 * s, 1.9 * s) })
		addPart(model, chassis, { Name = "WingL", Size = Vector3.new(2.6 * s, 0.7 * s, 7.6 * s), Color = vCfg.AccentColor, Material = Enum.Material.Metal, Offset = CFrame.new(-4.5 * s, 0.6 * s, 0.4 * s) })
		addPart(model, chassis, { Name = "WingR", Size = Vector3.new(2.6 * s, 0.7 * s, 7.6 * s), Color = vCfg.AccentColor, Material = Enum.Material.Metal, Offset = CFrame.new(4.5 * s, 0.6 * s, 0.4 * s) })
		addPart(model, chassis, { Name = "BedCrystal", Size = Vector3.new(5.0 * s, 1.5 * s, 3.6 * s), Color = vCfg.BlasterColor, Material = Enum.Material.Neon, Transparency = 0.85, Offset = CFrame.new(0, 1.6 * s, 3.9 * s) })
	end

	-- Front Mining Plow / Crystal Scoop
	local plowZ = -(chassisL * 0.5 + 1.35 * s)
	local plowW = chassisW * 1.24
	addPart(model, chassis, {
		Name = "MiningPlow",
		Size = Vector3.new(plowW, 1.85 * s, 1.6 * s),
		Color = vCfg.AccentColor,
		Material = Enum.Material.Metal,
		Offset = CFrame.new(0, 0.35 * s, plowZ),
	})

	local drillXs = (cls == "Excavator" or cls == "Monster" or cls == "HoverRig")
		and { -2.4 * s, 0, 2.4 * s }
		or { -1.5 * s, 1.5 * s }
	for idx, dx in ipairs(drillXs) do
		addPart(model, chassis, {
			Name = "FrontDrill" .. tostring(idx),
			Size = Vector3.new(0.85 * s, 0.85 * s, (cls == "Excavator" and 2.3 or 1.6) * s),
			Color = vCfg.BlasterColor,
			Material = Enum.Material.Neon,
			Offset = CFrame.new(dx, 0.35 * s, plowZ - 1.0 * s),
		})
	end

	-- Roof-Mounted Bubble/Star Cannon (Twin Cannons on Monster & HoverRig!)
	local cannonY = cls == "Quad" and (2.95 * s) or (3.65 * s)
	if cls == "Monster" or cls == "HoverRig" then
		for idx, cx in ipairs({ -1.3 * s, 1.3 * s }) do
			addPart(model, chassis, {
				Name = idx == 1 and "MountedCannon" or "MountedCannon2",
				Size = Vector3.new(0.95 * s, 0.95 * s, 2.9 * s),
				Color = vCfg.BlasterColor,
				Material = Enum.Material.Neon,
				Offset = CFrame.new(cx, cannonY, -0.5 * s),
			})
		end
	else
		addPart(model, chassis, {
			Name = "MountedCannon",
			Size = Vector3.new(1.05 * s, 1.05 * s, 2.5 * s),
			Color = vCfg.BlasterColor,
			Material = Enum.Material.Neon,
			Offset = CFrame.new(0, cannonY, -0.4 * s),
		})
	end

	-- Headlights
	for _, side in ipairs({ -1.8 * s, 1.8 * s }) do
		addPart(model, chassis, {
			Name = "Headlight",
			Size = Vector3.new(0.8 * s, 0.55 * s, 0.35 * s),
			Color = Color3.fromRGB(255, 250, 200),
			Material = Enum.Material.Neon,
			Offset = CFrame.new(side, 1.0 * s, -(chassisL * 0.5)),
		})
	end

	-- Wheels or Smooth-Gliding Hover Thruster Pods!
	if cls == "HoverRig" then
		-- HoverPods are visual (CanCollide=false) while 4 smooth low-friction hover spheres carry the weight up hills!
		for idx, wp in ipairs({
			{ -3.6 * s, -0.55 * s, -3.2 * s },
			{  3.6 * s, -0.55 * s, -3.2 * s },
			{ -3.6 * s, -0.55 * s,  3.2 * s },
			{  3.6 * s, -0.55 * s,  3.2 * s },
		}) do
			addPart(model, chassis, {
				Name = "HoverPod" .. tostring(idx),
				Size = Vector3.new(1.5 * s, 1.2 * s, 2.6 * s),
				Color = Color3.fromRGB(32, 38, 52),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Offset = CFrame.new(wp[1], wp[2], wp[3]),
			})
			addPart(model, chassis, {
				Name = "ThrusterGlow" .. tostring(idx),
				Size = Vector3.new(1.2 * s, 0.35 * s, 2.2 * s),
				Color = vCfg.BlasterColor,
				Material = Enum.Material.Neon,
				CanCollide = false,
				Offset = CFrame.new(wp[1], wp[2] - 0.65 * s, wp[3]),
			})
			local glideBall = addPart(model, chassis, {
				Name = "HoverGlide" .. tostring(idx),
				Size = Vector3.new(2.0 * s, 2.0 * s, 2.0 * s),
				Color = vCfg.BlasterColor,
				Shape = Enum.PartType.Ball,
				CanCollide = true,
				Transparency = 1,
				Offset = CFrame.new(wp[1], -0.45 * s, wp[3]),
			})
			glideBall.CustomPhysicalProperties = PhysicalProperties.new(0.2, 0.02, 0.0, 1, 1)
		end
	else
		local wheelR = (cls == "Monster" and 2.55 or (cls == "Excavator" and 1.95 or 1.6)) * s
		local wheelW = (cls == "Monster" and 1.75 or 1.15) * s
		local wx = (chassisW * 0.5) + wheelW * 0.45
		local wheelZList = vCfg.Id == 14 and { -3.4 * s, 0, 3.4 * s } or { -3.1 * s, 3.1 * s }
		local idx = 0
		for _, wz in ipairs(wheelZList) do
			for _, side in ipairs({ -wx, wx }) do
				idx += 1
				local wh = addPart(model, chassis, {
					Name = "Wheel" .. tostring(idx),
					Size = Vector3.new(wheelW, wheelR * 2, wheelR * 2),
					Color = Color3.fromRGB(30, 32, 38),
					Material = Enum.Material.SmoothPlastic,
					Shape = Enum.PartType.Cylinder,
					CanCollide = true,
					Offset = CFrame.new(side, -0.55 * s, wz),
				})
				wh.CustomPhysicalProperties = PhysicalProperties.new(0.3, 0.05, 0.0, 1, 1)
				addPart(model, chassis, {
					Name = "Rim" .. tostring(idx),
					Size = Vector3.new(wheelW + 0.14, wheelR * 0.85, wheelR * 0.85),
					Color = vCfg.BlasterColor,
					Material = Enum.Material.Neon,
					Shape = Enum.PartType.Cylinder,
					Offset = CFrame.new(side, -0.55 * s, wz),
				})
			end
		end
	end

	-- Physics Mover Constraints (tuned to climb Verdugo's 12-degree hill smoothly!)
	local rootAtt = Instance.new("Attachment")
	rootAtt.Name = "DriveAttachment"
	rootAtt.Parent = chassis

	local upAtt = Instance.new("Attachment")
	upAtt.Name = "UprightAttachment"
	upAtt.CFrame = CFrame.Angles(0, 0, math.rad(90))
	upAtt.Parent = chassis

	local lv = Instance.new("LinearVelocity")
	lv.Name = "DriveVelocity"
	lv.Attachment0 = rootAtt
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	lv.MaxAxesForce = Vector3.new(600000, 0, 600000)
	lv.VectorVelocity = Vector3.zero
	lv.Parent = chassis

	local av = Instance.new("AngularVelocity")
	av.Name = "TurnVelocity"
	av.Attachment0 = rootAtt
	av.MaxTorque = 450000
	av.AngularVelocity = Vector3.zero
	av.Parent = chassis

	-- Gentle UprightStabilizer prevents flipping without fighting the 12-deg Verdugo ramp!
	local ao = Instance.new("AlignOrientation")
	ao.Name = "UprightStabilizer"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = upAtt
	ao.PrimaryAxisOnly = true
	ao.CFrame = CFrame.Angles(0, 0, math.rad(90))
	ao.MaxTorque = 95000
	ao.Responsiveness = 7
	ao.Parent = chassis

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 200, 0, 32)
	bb.StudsOffset = Vector3.new(0, 4.9 * s, 0)
	bb.MaxDistance = 90
	bb.Parent = chassis

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = player.Name .. "'s " .. vCfg.Name
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.TextStrokeTransparency = 0.2
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.Parent = bb

	-- Crisp 1960s aerospace rim Highlight (1 per player vehicle = <= 6 total, zero GPU overhead!)
	local hl = Instance.new("Highlight")
	hl.Name = "VehicleRimHighlight"
	hl.FillTransparency = 1
	hl.OutlineColor = vCfg.AccentColor or Color3.fromRGB(36, 195, 188)
	hl.OutlineTransparency = 0.28
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model

	model.PrimaryPart = chassis
	model.Parent = vehiclesFolder

	local ownerId = player.UserId
	local ownerName = player.Name
	local activeDriver = nil

	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occ = seat.Occupant
		if occ then
			local driverPlr = Players:GetPlayerFromCharacter(occ.Parent)
			if driverPlr then
				-- Enforce ownership: prevent hijacking another player's Tier-20 rig!
				if driverPlr.UserId ~= ownerId then
					task.defer(function()
						if occ and occ.Parent then
							occ.Sit = false
						end
					end)
					ShopAction:FireClient(driverPlr, "Toast", "That's " .. ownerName .. "'s ride! Hop in the Passenger Seat or spawn your own!")
					return
				end
				-- Unequip held tools cleanly so clicking while driving doesn't double-fire Tools + Cannon!
				pcall(function()
					occ:UnequipTools()
				end)
				activeDriver = driverPlr
				PlayerState.SetSeatedVehicle(driverPlr, vCfg.Id)
				pcall(function()
					chassis:SetNetworkOwner(driverPlr)
				end)
			end
		else
			if activeDriver then
				PlayerState.SetSeatedVehicle(activeDriver, 0)
				activeDriver = nil
			end
			lv.VectorVelocity = Vector3.zero
			av.AngularVelocity = Vector3.zero
			pcall(function()
				chassis:SetNetworkOwner(nil)
			end)
		end
	end)

	model.Destroying:Connect(function()
		if activeDriver then
			PlayerState.SetSeatedVehicle(activeDriver, 0)
			activeDriver = nil
		end
	end)

	return model, seat
end

local lastSpawnTime = {}
local lastVehicleShot = {}

Players.PlayerRemoving:Connect(function(player)
	lastSpawnTime[player] = nil
	lastVehicleShot[player] = nil
end)

local function spawnForPlayer(player, bypassCooldown)
	local profile = PlayerState.Get(player)
	if not profile then return end

	if profile.EquippedVehicle == 0 then
		ShopAction:FireClient(player, "Toast", "Earn $120 & unlock the Astro Quad (+22 Cargo) in the V.S.A. Hangar!")
		return
	end

	local now = os.clock()
	local minCd = bypassCooldown and 0.5 or 1.5
	if lastSpawnTime[player] and (now - lastSpawnTime[player]) < minCd then
		return
	end
	lastSpawnTime[player] = now

	local vCfg = GameConfig.Vehicles[profile.EquippedVehicle]
	if not vCfg then return end

	-- Cleanly unsit driver & passengers before destroying previous vehicle!
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.SeatPart then
		hum.Sit = false
	end
	if profile.ActiveVehicle and profile.ActiveVehicle.Parent then
		for _, desc in ipairs(profile.ActiveVehicle:GetDescendants()) do
			if (desc:IsA("Seat") or desc:IsA("VehicleSeat")) and desc.Occupant then
				desc.Occupant.Sit = false
			end
		end
		profile.ActiveVehicle:Destroy()
	end

	local vModel, seat = buildVehicleModel(player, vCfg)
	profile.ActiveVehicle = vModel

	task.delay(0.16, function()
		local c = player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h and seat and seat.Parent and not seat.Occupant then
			pcall(function() h:UnequipTools() end)
			seat:Sit(h)
		end
	end)
end

SpawnVehicleRemote.OnServerEvent:Connect(function(player)
	spawnForPlayer(player, false)
end)

local function hookPlayer(player)
	player:GetAttributeChangedSignal("RequestSpawnVehicle"):Connect(function()
		spawnForPlayer(player, true)
	end)
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	hookPlayer(p)
end

-- Mounted Vehicle Cannon Firing (fires BOTH barrels on Twin-Turret Monster & HoverRigs!)
VehicleFire.OnServerEvent:Connect(function(player, aimPos)
	local profile = PlayerState.Get(player)
	if not profile or not profile.ActiveVehicle or not profile.ActiveVehicle.Parent then return end
	local vModel = profile.ActiveVehicle
	local seat = vModel:FindFirstChild("DriveSeat")
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not seat or not hum or seat.Occupant ~= hum then return end

	local vCfg = GameConfig.Vehicles[vModel:GetAttribute("VehicleId") or 1]
	if not vCfg then return end

	local now = os.clock()
	if lastVehicleShot[player] and (now - lastVehicleShot[player]) < 0.28 then return end
	lastVehicleShot[player] = now

	local cannon1 = vModel:FindFirstChild("MountedCannon") or vModel.PrimaryPart
	local cannon2 = vModel:FindFirstChild("MountedCannon2")
	if not cannon1 then return end

	local barrels = cannon2 and { cannon1, cannon2 } or { cannon1 }
	local shots = {}
	for _, b in ipairs(barrels) do
		local origin = b.Position + b.CFrame.LookVector * (2.5 * vCfg.Scale)
		local dir = b.CFrame.LookVector
		if typeof(aimPos) == "Vector3" and (aimPos - origin).Magnitude > 4 then
			dir = (aimPos - origin).Unit
		end
		table.insert(shots, { Origin = origin, Dir = dir })
	end

	-- Twin cannons split damage 60% per barrel (= 1.2x total twin-turret power) in 1 batched remote!
	local perShotDmg = #shots > 1 and math.floor(vCfg.BlasterDamage * 0.6) or vCfg.BlasterDamage

	if CombatBridge.FireVolley then
		CombatBridge.FireVolley(player, shots, {
			Damage = perShotDmg,
			Speed = 200,
			SplashRadius = vCfg.Id >= 9 and 14 or 7,
			Color = vCfg.BlasterColor,
			Radius = math.min(3.2, 1.3 + vCfg.Id * 0.1),
			MaxDist = 230,
		})
	end
end)

-- Automatic Vehicle Plow Mining Loop
local mineAccum = 0
RunService.Heartbeat:Connect(function(dt)
	mineAccum += dt
	if mineAccum < 0.30 then return end
	mineAccum = 0

	local meteorsFolder = workspace:FindFirstChild("Meteors")
	if not meteorsFolder or not CombatBridge.DamageMeteor then return end

	for _, vModel in ipairs(vehiclesFolder:GetChildren()) do
		local chassis = vModel.PrimaryPart
		local seat = vModel:FindFirstChild("DriveSeat")
		if chassis and seat and seat.Occupant then
			local driverPlr = Players:GetPlayerFromCharacter(seat.Occupant.Parent)
			if driverPlr and driverPlr.UserId == vModel:GetAttribute("OwnerUserId") then
				local plow = vModel:FindFirstChild("MiningPlow") or chassis
				local mineRadius = vModel:GetAttribute("MineRadius") or 12
				local mineDamage = vModel:GetAttribute("MineDamage") or 40
				local yieldMult = vModel:GetAttribute("YieldMult") or 1.2

				-- Co-Op Co-Pilot Share: detect valid passenger seated in PassengerSeat within 30 studs!
				local passengerPlr = nil
				local pSeat = vModel:FindFirstChild("PassengerSeat")
				if pSeat and pSeat.Occupant then
					local pCandidate = Players:GetPlayerFromCharacter(pSeat.Occupant.Parent)
					if pCandidate and pCandidate ~= driverPlr and pCandidate.Parent == Players then
						local pHrp = pCandidate.Character and pCandidate.Character:FindFirstChild("HumanoidRootPart")
						if pHrp and (pHrp.Position - chassis.Position).Magnitude <= 30 then
							passengerPlr = pCandidate
						end
					end
				end

				for _, m in ipairs(meteorsFolder:GetChildren()) do
					local core = m.PrimaryPart
					if core and (core.Position - plow.Position).Magnitude <= (mineRadius + core.Size.X * 0.5) then
						CombatBridge.DamageMeteor(m, driverPlr, mineDamage, core.Position, yieldMult, true, passengerPlr)
					end
				end
			end
		end
	end
end)
