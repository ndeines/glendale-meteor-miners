-- VehicleManager.server.lua (ServerScriptService/VehicleManager)
-- Builds & spawns all 20 bigger-and-better Glendale mining vehicles across 5 distinct
-- lightweight chassis classes (Quad, Truck, Excavator, Monster, HoverRig), with
-- 2nd passenger seats on Tiers 5-20, automatic plow mining, and mounted blasters!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PlayerState = require(ServerScriptService:WaitForChild("PlayerState"))
local CombatBridge = require(ServerScriptService:WaitForChild("CombatBridge"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local SpawnVehicleRemote = Remotes:WaitForChild("SpawnVehicle")
local VehicleFire = Remotes:WaitForChild("VehicleFire")

local vehiclesFolder = Instance.new("Folder")
vehiclesFolder.Name = "PlayerVehicles"
vehiclesFolder.Parent = workspace

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
	return w
end

local function addPart(parent, chassis, props)
	local p = Instance.new("Part")
	p.Name = props.Name or "Part"
	p.Size = props.Size
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	if props.Shape then p.Shape = props.Shape end
	p.CanCollide = props.CanCollide ~= nil and props.CanCollide or false
	p.Massless = props.Massless ~= nil and props.Massless or true
	p.Transparency = props.Transparency or 0
	if p.CanCollide then
		p.CustomPhysicalProperties = PhysicalProperties.new(0.2, 0.03, 0.0, 1, 1)
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = chassis.CFrame * props.Offset
	p.Parent = parent
	if p ~= chassis then
		weld(chassis, p)
	end
	return p
end

local function buildVehicleModel(player, vCfg)
	local prof = PlayerState.Get(player)
	local speedMult = GameConfig.GetRebirthSpeedBonus(prof and prof.Rebirths or 0)
	local s = vCfg.Scale
	local cls = vCfg.Class or "Truck"
	local model = Instance.new("Model")
	model.Name = player.Name .. "_" .. vCfg.Name
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("VehicleId", vCfg.Id)
	model:SetAttribute("MaxSpeed", math.floor(vCfg.MaxSpeed * speedMult))
	model:SetAttribute("BoostSpeed", math.floor(vCfg.BoostSpeed * speedMult))
	model:SetAttribute("TurnSpeed", vCfg.TurnSpeed)
	model:SetAttribute("MineDamage", vCfg.MineDamage)
	model:SetAttribute("MineRadius", vCfg.MineRadius)
	model:SetAttribute("YieldMult", vCfg.YieldMult or 1.5)

	-- Spawn cleanly near player
	local spawnCF = CFrame.new(0, 6, 45)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		local ahead = hrp.Position + hrp.CFrame.LookVector * (10 + s * 4.5)
		local gx = math.clamp(ahead.X, -560, 560)
		local gz = math.clamp(ahead.Z, -415, 415)
		local gy = GameConfig.GetGroundY(gx, gz) + 2.6 * s + 1.8
		spawnCF = CFrame.new(gx, gy, gz) * CFrame.Angles(0, math.atan2(-hrp.CFrame.LookVector.X, -hrp.CFrame.LookVector.Z), 0)
	end

	-- Main low-friction smooth sled chassis
	local chassisW = cls == "HoverRig" and (6.4 * s) or (5.4 * s)
	local chassisL = cls == "Quad" and (7.8 * s) or (9.4 * s)
	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Size = Vector3.new(chassisW, 1.35 * s, chassisL)
	chassis.Color = vCfg.BodyColor
	chassis.Material = cls == "HoverRig" and Enum.Material.Metal or Enum.Material.SmoothPlastic
	chassis.CanCollide = true
	chassis.TopSurface = Enum.SurfaceType.Smooth
	chassis.BottomSurface = Enum.SurfaceType.Smooth
	chassis.CustomPhysicalProperties = PhysicalProperties.new(1.2, 0.03, 0.0, 1, 1)
	chassis.CFrame = spawnCF
	chassis.Parent = model

	-- Front angled ski-wedge underneath so it glides cleanly up Verdugo hills
	local frontSki = Instance.new("WedgePart")
	frontSki.Name = "FrontSki"
	frontSki.Size = Vector3.new(chassisW * 0.92, 1.3 * s, 2.2 * s)
	frontSki.Color = vCfg.AccentColor
	frontSki.Material = Enum.Material.Metal
	frontSki.CanCollide = true
	frontSki.Massless = true
	frontSki.CustomPhysicalProperties = PhysicalProperties.new(0.5, 0.02, 0.0, 1, 1)
	frontSki.CFrame = chassis.CFrame * CFrame.new(0, -0.05 * s, -(chassisL * 0.5 + 1.05 * s)) * CFrame.Angles(0, 0, math.rad(180))
	frontSki.Parent = model
	weld(chassis, frontSki)

	-- Driver VehicleSeat
	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriveSeat"
	seat.Size = Vector3.new(2.2, 0.8, 2.2)
	seat.Color = Color3.fromRGB(36, 40, 48)
	seat.Material = Enum.Material.Fabric
	seat.CanCollide = false
	seat.Massless = true
	seat.HeadsUpDisplay = false
	seat.MaxSpeed = vCfg.MaxSpeed
	seat.Torque = 0
	seat.TurnSpeed = vCfg.TurnSpeed
	local driverX = vCfg.Seats > 1 and (-1.2 * math.min(s, 1.6)) or 0
	seat.CFrame = chassis.CFrame * CFrame.new(driverX, 1.15 * s, -0.3 * s)
	seat.Parent = model
	weld(chassis, seat)

	-- Passenger seat on Tiers 5-20 so friends/parents can ride shotgun!
	if vCfg.Seats > 1 then
		local passSeat = Instance.new("Seat")
		passSeat.Name = "PassengerSeat"
		passSeat.Size = Vector3.new(2.2, 0.8, 2.2)
		passSeat.Color = Color3.fromRGB(52, 58, 70)
		passSeat.Material = Enum.Material.Fabric
		passSeat.CanCollide = false
		passSeat.Massless = true
		passSeat.CFrame = chassis.CFrame * CFrame.new(1.2 * math.min(s, 1.6), 1.15 * s, -0.3 * s)
		passSeat.Parent = model
		weld(chassis, passSeat)
	end

	-- Bodywork tailored per Vehicle Class (keeps part count ~20 for fast performance!)
	addPart(model, chassis, {
		Name = "Hood",
		Size = Vector3.new(chassisW * 0.88, 1.1 * s, 2.9 * s),
		Color = vCfg.BodyColor,
		Offset = CFrame.new(0, 1.0 * s, -(chassisL * 0.34)),
	})

	if cls ~= "Quad" then
		addPart(model, chassis, {
			Name = "CargoBed",
			Size = Vector3.new(chassisW * 0.92, 1.45 * s, 3.4 * s),
			Color = vCfg.AccentColor,
			Material = Enum.Material.DiamondPlate,
			Offset = CFrame.new(0, 1.25 * s, chassisL * 0.30),
		})
		addPart(model, chassis, {
			Name = "BedCrystal",
			Size = Vector3.new(2.5 * s, 1.15 * s, 2.0 * s),
			Color = vCfg.BlasterColor,
			Material = Enum.Material.Neon,
			Offset = CFrame.new(0, 1.8 * s, chassisL * 0.30),
		})
		addPart(model, chassis, {
			Name = "Windshield",
			Size = Vector3.new(chassisW * 0.84, 1.6 * s, 0.35 * s),
			Color = Color3.fromRGB(160, 235, 255),
			Material = Enum.Material.Glass,
			Transparency = 0.42,
			Offset = CFrame.new(0, 2.05 * s, -1.7 * s) * CFrame.Angles(math.rad(-18), 0, 0),
		})
		addPart(model, chassis, {
			Name = "RoofBar",
			Size = Vector3.new(chassisW * 0.86, 0.45 * s, 2.0 * s),
			Color = vCfg.AccentColor,
			Material = Enum.Material.Metal,
			Offset = CFrame.new(0, 3.05 * s, -0.1 * s),
		})
	else
		-- Sporty Quad rollbar
		addPart(model, chassis, {
			Name = "RollBar",
			Size = Vector3.new(chassisW * 0.78, 0.4 * s, 0.6 * s),
			Color = vCfg.AccentColor,
			Material = Enum.Material.Metal,
			Offset = CFrame.new(0, 2.55 * s, 1.6 * s),
		})
	end

	-- Front Mining Plow & Drills (bigger & meaner per class!)
	local plowW = (cls == "Excavator" or cls == "HoverRig") and (7.8 * s) or (6.4 * s)
	local plowZ = -(chassisL * 0.5 + 1.1 * s)
	addPart(model, chassis, {
		Name = "MiningPlow",
		Size = Vector3.new(plowW, 1.55 * s, 1.15 * s),
		Color = vCfg.AccentColor,
		Material = Enum.Material.DiamondPlate,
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

	-- Wheels or Sci-Fi Hover Thruster Pods!
	if cls == "HoverRig" then
		-- 4 glowing hover-thruster pods + sleek side armor wings!
		for idx, wp in ipairs({
			{ -3.6 * s, -0.75 * s, -3.2 * s },
			{  3.6 * s, -0.75 * s, -3.2 * s },
			{ -3.6 * s, -0.75 * s,  3.2 * s },
			{  3.6 * s, -0.75 * s,  3.2 * s },
		}) do
			addPart(model, chassis, {
				Name = "HoverPod" .. tostring(idx),
				Size = Vector3.new(1.5 * s, 1.4 * s, 2.6 * s),
				Color = Color3.fromRGB(32, 38, 52),
				Material = Enum.Material.Metal,
				CanCollide = true,
				Offset = CFrame.new(wp[1], wp[2], wp[3]),
			})
			addPart(model, chassis, {
				Name = "ThrusterGlow" .. tostring(idx),
				Size = Vector3.new(1.2 * s, 0.35 * s, 2.2 * s),
				Color = vCfg.BlasterColor,
				Material = Enum.Material.Neon,
				Offset = CFrame.new(wp[1], wp[2] - 0.72 * s, wp[3]),
			})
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
				addPart(model, chassis, {
					Name = "Wheel" .. tostring(idx),
					Size = Vector3.new(wheelW, wheelR * 2, wheelR * 2),
					Color = Color3.fromRGB(30, 32, 38),
					Material = Enum.Material.SmoothPlastic,
					Shape = Enum.PartType.Cylinder,
					CanCollide = true,
					Offset = CFrame.new(side, -0.55 * s, wz),
				})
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

	-- Physics Mover Constraints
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

	local ao = Instance.new("AlignOrientation")
	ao.Name = "UprightStabilizer"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = upAtt
	ao.PrimaryAxisOnly = true
	ao.CFrame = CFrame.Angles(0, 0, math.rad(90))
	ao.MaxTorque = 280000
	ao.Responsiveness = 14
	ao.Parent = chassis

	-- Vehicle Label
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

	model.PrimaryPart = chassis
	model.Parent = vehiclesFolder

	local activeDriver = nil
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occ = seat.Occupant
		if occ then
			local driverPlr = Players:GetPlayerFromCharacter(occ.Parent)
			if driverPlr then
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

local function spawnForPlayer(player)
	local profile = PlayerState.Get(player)
	if not profile then return end

	if profile.EquippedVehicle == 0 then
		Remotes.ShopAction:FireClient(player, "Toast", "Earn $120 & unlock the Astro Quad (+30 Cargo) in Shop!")
		return
	end

	local vCfg = GameConfig.Vehicles[profile.EquippedVehicle]
	if not vCfg then return end

	if profile.ActiveVehicle and profile.ActiveVehicle.Parent then
		profile.ActiveVehicle:Destroy()
	end

	local vModel, seat = buildVehicleModel(player, vCfg)
	profile.ActiveVehicle = vModel

	task.delay(0.15, function()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and seat and seat.Parent and not seat.Occupant then
			seat:Sit(hum)
		end
	end)
end

SpawnVehicleRemote.OnServerEvent:Connect(function(player)
	spawnForPlayer(player)
end)

local function hookPlayer(player)
	player:GetAttributeChangedSignal("RequestSpawnVehicle"):Connect(function()
		spawnForPlayer(player)
	end)
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	hookPlayer(p)
end

-- Mounted Vehicle Cannon Firing
local lastVehicleShot = {}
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

	local cannon = vModel:FindFirstChild("MountedCannon") or vModel.PrimaryPart
	if not cannon then return end

	local origin = cannon.Position + cannon.CFrame.LookVector * (2.5 * vCfg.Scale)
	local dir = cannon.CFrame.LookVector
	if typeof(aimPos) == "Vector3" and (aimPos - origin).Magnitude > 4 then
		dir = (aimPos - origin).Unit
	end

	if CombatBridge.FireProjectile then
		CombatBridge.FireProjectile(player, origin, dir, {
			Damage = vCfg.BlasterDamage,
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
			if driverPlr then
				local plow = vModel:FindFirstChild("MiningPlow") or chassis
				local mineRadius = vModel:GetAttribute("MineRadius") or 12
				local mineDamage = vModel:GetAttribute("MineDamage") or 40
				local yieldMult = vModel:GetAttribute("YieldMult") or 1.5

				for _, m in ipairs(meteorsFolder:GetChildren()) do
					local core = m.PrimaryPart
					if core and (core.Position - plow.Position).Magnitude <= (mineRadius + core.Size.X * 0.5) then
						CombatBridge.DamageMeteor(m, driverPlr, mineDamage, core.Position, yieldMult)
					end
				end
			end
		end
	end
end)
