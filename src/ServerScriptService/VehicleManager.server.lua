-- VehicleManager.lua (ServerScriptService/VehicleManager)
-- Builds & spawns the 4 bigger-and-better Glendale mining vehicles (with passenger seats on
-- Tiers 2-4!), handles automatic plow/drill meteor mining while driving, and mounted blasters!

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
local VisualFX = Remotes:WaitForChild("VisualFX")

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
	local s = vCfg.Scale
	local model = Instance.new("Model")
	model.Name = player.Name .. "_" .. vCfg.Name
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("VehicleId", vCfg.Id)
	model:SetAttribute("MaxSpeed", vCfg.MaxSpeed)
	model:SetAttribute("BoostSpeed", vCfg.BoostSpeed)
	model:SetAttribute("TurnSpeed", vCfg.TurnSpeed)
	model:SetAttribute("MineDamage", vCfg.MineDamage)
	model:SetAttribute("MineRadius", vCfg.MineRadius)

	-- Determine spawn spot cleanly near the player (or HQ Garage if none)
	local spawnCF = CFrame.new(0, 5, 45)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		local ahead = hrp.Position + hrp.CFrame.LookVector * (10 + s * 4)
		local gx = math.clamp(ahead.X, -560, 560)
		local gz = math.clamp(ahead.Z, -415, 415)
		local gy = GameConfig.GetGroundY(gx, gz) + 2.5 * s + 1.5
		spawnCF = CFrame.new(gx, gy, gz) * CFrame.Angles(0, math.atan2(-hrp.CFrame.LookVector.X, -hrp.CFrame.LookVector.Z), 0)
	end

	-- Main low-friction smooth sled chassis (so it glides effortlessly up Verdugo hills!)
	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Size = Vector3.new(5.5 * s, 1.4 * s, 9.2 * s)
	chassis.Color = vCfg.BodyColor
	chassis.Material = Enum.Material.SmoothPlastic
	chassis.CanCollide = true
	chassis.TopSurface = Enum.SurfaceType.Smooth
	chassis.BottomSurface = Enum.SurfaceType.Smooth
	chassis.CustomPhysicalProperties = PhysicalProperties.new(1.2, 0.04, 0.0, 1, 1)
	chassis.CFrame = spawnCF
	chassis.Parent = model

	-- Front angled ski-wedge underneath so it climbs every ramp and curb smoothly!
	local frontSki = Instance.new("WedgePart")
	frontSki.Name = "FrontSki"
	frontSki.Size = Vector3.new(5.2 * s, 1.3 * s, 2.2 * s)
	frontSki.Color = vCfg.AccentColor
	frontSki.Material = Enum.Material.Metal
	frontSki.CanCollide = true
	frontSki.Massless = true
	frontSki.CustomPhysicalProperties = PhysicalProperties.new(0.5, 0.02, 0.0, 1, 1)
	-- Wedge slope faces forward (-Z) and downward so bumps lift the front smoothly
	frontSki.CFrame = chassis.CFrame * CFrame.new(0, -0.05 * s, -5.6 * s) * CFrame.Angles(0, 0, math.rad(180))
	frontSki.Parent = model
	weld(chassis, frontSki)

	-- Driver VehicleSeat
	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriveSeat"
	seat.Size = Vector3.new(2.2, 0.8, 2.2)
	seat.Color = Color3.fromRGB(40, 44, 52)
	seat.Material = Enum.Material.Fabric
	seat.CanCollide = false
	seat.Massless = true
	seat.HeadsUpDisplay = false
	seat.MaxSpeed = vCfg.MaxSpeed
	seat.Torque = 0 -- Driven cleanly via LinearVelocity/AngularVelocity for zero flip/glitch!
	seat.TurnSpeed = vCfg.TurnSpeed
	local driverX = vCfg.Seats > 1 and (-1.15 * math.min(s, 1.5)) or 0
	seat.CFrame = chassis.CFrame * CFrame.new(driverX, 1.15 * s, -0.3 * s)
	seat.Parent = model
	weld(chassis, seat)

	-- Passenger seat on Tier 2+ so friends or parents can ride shotgun!
	if vCfg.Seats > 1 then
		local passSeat = Instance.new("Seat")
		passSeat.Name = "PassengerSeat"
		passSeat.Size = Vector3.new(2.2, 0.8, 2.2)
		passSeat.Color = Color3.fromRGB(55, 62, 74)
		passSeat.Material = Enum.Material.Fabric
		passSeat.CanCollide = false
		passSeat.Massless = true
		passSeat.CFrame = chassis.CFrame * CFrame.new(1.15 * math.min(s, 1.5), 1.15 * s, -0.3 * s)
		passSeat.Parent = model
		weld(chassis, passSeat)
	end

	-- Cab / Hood / Cargo bed / Rollcage based on vehicle tier!
	addPart(model, chassis, {
		Name = "Hood",
		Size = Vector3.new(4.8 * s, 1.1 * s, 3.0 * s),
		Color = vCfg.BodyColor,
		Offset = CFrame.new(0, 1.0 * s, -3.1 * s),
	})

	-- Rear cargo crystal bed
	addPart(model, chassis, {
		Name = "CargoBed",
		Size = Vector3.new(5.0 * s, 1.4 * s, 3.4 * s),
		Color = vCfg.AccentColor,
		Material = Enum.Material.DiamondPlate,
		Offset = CFrame.new(0, 1.2 * s, 2.8 * s),
	})

	-- Glowing space crystals inside cargo bed for extra style!
	addPart(model, chassis, {
		Name = "BedCrystal",
		Size = Vector3.new(2.4 * s, 1.1 * s, 2.0 * s),
		Color = vCfg.BlasterColor,
		Material = Enum.Material.Neon,
		Offset = CFrame.new(0, 1.7 * s, 2.8 * s),
	})

	-- Windshield & Rollbar
	addPart(model, chassis, {
		Name = "Windshield",
		Size = Vector3.new(4.6 * s, 1.6 * s, 0.35 * s),
		Color = Color3.fromRGB(160, 235, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.45,
		Offset = CFrame.new(0, 2.05 * s, -1.75 * s) * CFrame.Angles(math.rad(-18), 0, 0),
	})

	addPart(model, chassis, {
		Name = "RoofBar",
		Size = Vector3.new(4.8 * s, 0.45 * s, 1.8 * s),
		Color = vCfg.AccentColor,
		Material = Enum.Material.Metal,
		Offset = CFrame.new(0, 3.05 * s, -0.1 * s),
	})

	-- Giant Front Mining Plow / Spinning Drills!
	local plow = addPart(model, chassis, {
		Name = "MiningPlow",
		Size = Vector3.new(6.8 * s, 1.5 * s, 1.1 * s),
		Color = vCfg.AccentColor,
		Material = Enum.Material.DiamondPlate,
		Offset = CFrame.new(0, 0.3 * s, -5.6 * s),
	})

	-- Glowing drill tips on front plow
	local drillOffsets = vCfg.Id >= 3 and { -2.2 * s, 0, 2.2 * s } or { -1.6 * s, 1.6 * s }
	for idx, dx in ipairs(drillOffsets) do
		addPart(model, chassis, {
			Name = "FrontDrill" .. tostring(idx),
			Size = Vector3.new(0.85 * s, 0.85 * s, 1.6 * s),
			Color = vCfg.BlasterColor,
			Material = Enum.Material.Neon,
			Offset = CFrame.new(dx, 0.3 * s, -6.5 * s),
		})
	end

	-- Roof-Mounted Star-Pop Bubble Cannon!
	local cannon = addPart(model, chassis, {
		Name = "MountedCannon",
		Size = Vector3.new(1.1 * s, 1.1 * s, 2.6 * s),
		Color = vCfg.BlasterColor,
		Material = Enum.Material.Neon,
		Offset = CFrame.new(0, 3.65 * s, -0.5 * s),
	})

	-- Bright Headlights
	for _, side in ipairs({ -1.8 * s, 1.8 * s }) do
		local hl = addPart(model, chassis, {
			Name = "Headlight",
			Size = Vector3.new(0.8 * s, 0.55 * s, 0.35 * s),
			Color = Color3.fromRGB(255, 250, 200),
			Material = Enum.Material.Neon,
			Offset = CFrame.new(side, 1.0 * s, -4.65 * s),
		})
		if side > 0 then
			local sl = Instance.new("SpotLight")
			sl.Color = Color3.fromRGB(255, 248, 210)
			sl.Brightness = 2.5
			sl.Range = 55
			sl.Angle = 70
			sl.Face = Enum.NormalId.Front
			sl.Parent = hl
		end
	end

	-- Chunky Oversized Wheels (Tier 4 gets MASSIVE monster-truck tires!)
	local wheelR = (vCfg.Id == 4 and 2.5 or 1.65) * s
	local wheelW = (vCfg.Id == 4 and 1.7 or 1.1) * s
	local wheelPositions = {
		{ -3.1 * s, -0.55 * s, -3.2 * s },
		{  3.1 * s, -0.55 * s, -3.2 * s },
		{ -3.1 * s, -0.55 * s,  3.1 * s },
		{  3.1 * s, -0.55 * s,  3.1 * s },
	}
	for i, wp in ipairs(wheelPositions) do
		addPart(model, chassis, {
			Name = "Wheel" .. tostring(i),
			Size = Vector3.new(wheelW, wheelR * 2, wheelR * 2),
			Color = Color3.fromRGB(32, 34, 40),
			Material = Enum.Material.SmoothPlastic,
			Shape = Enum.PartType.Cylinder,
			CanCollide = true,
			Offset = CFrame.new(wp[1], wp[2], wp[3]),
		})
		-- Glowing hubcap rim!
		addPart(model, chassis, {
			Name = "Rim" .. tostring(i),
			Size = Vector3.new(wheelW + 0.15, wheelR * 0.9, wheelR * 0.9),
			Color = vCfg.BlasterColor,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Cylinder,
			Offset = CFrame.new(wp[1], wp[2], wp[3]),
		})
	end

	-- Physics Mover Constraints (controlled locally by driver for instant responsiveness!)
	local rootAtt = Instance.new("Attachment")
	rootAtt.Name = "DriveAttachment"
	rootAtt.Parent = chassis

	-- Upright attachment whose PrimaryAxis (+X) points straight UP (+Y of chassis)
	local upAtt = Instance.new("Attachment")
	upAtt.Name = "UprightAttachment"
	upAtt.CFrame = CFrame.Angles(0, 0, math.rad(90))
	upAtt.Parent = chassis

	local lv = Instance.new("LinearVelocity")
	lv.Name = "DriveVelocity"
	lv.Attachment0 = rootAtt
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	lv.MaxAxesForce = Vector3.new(450000, 0, 450000) -- Gravity on Y stays 100% natural!
	lv.VectorVelocity = Vector3.zero
	lv.Parent = chassis

	local av = Instance.new("AngularVelocity")
	av.Name = "TurnVelocity"
	av.Attachment0 = rootAtt
	av.MaxTorque = 350000
	av.AngularVelocity = Vector3.zero
	av.Parent = chassis

	local ao = Instance.new("AlignOrientation")
	ao.Name = "UprightStabilizer"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = upAtt
	ao.PrimaryAxisOnly = true -- Keeps vehicle upright on pitch/roll while yaw steering is 100% free!
	ao.CFrame = CFrame.Angles(0, 0, math.rad(90))
	ao.MaxTorque = 220000
	ao.Responsiveness = 14
	ao.Parent = chassis

	-- Vehicle Label above roof
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 180, 0, 32)
	bb.StudsOffset = Vector3.new(0, 4.8 * s, 0)
	bb.MaxDistance = 90
	bb.Parent = chassis

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = player.Name .. "'s " .. vCfg.Name
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.TextStrokeTransparency = 0.25
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.Parent = bb

	model.PrimaryPart = chassis
	model.Parent = vehiclesFolder

	-- Hand network ownership to driver when seated so driving has ZERO lag!
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occ = seat.Occupant
		if occ then
			local driverPlr = Players:GetPlayerFromCharacter(occ.Parent)
			if driverPlr then
				pcall(function()
					chassis:SetNetworkOwner(driverPlr)
				end)
			end
		else
			-- Gently brake vehicle when nobody is driving
			lv.VectorVelocity = Vector3.zero
			av.AngularVelocity = Vector3.zero
		end
	end)

	return model, seat
end

local function spawnForPlayer(player)
	local profile = PlayerState.Get(player)
	if not profile then return end

	if profile.EquippedVehicle == 0 then
		-- Remind them they can buy the starter Astro Quad for 150 credits!
		Remotes.ShopAction:FireClient(player, "Toast", "Earn 150 Credits & unlock the Astro Quad in the Shop!")
		return
	end

	local vCfg = GameConfig.Vehicles[profile.EquippedVehicle]
	if not vCfg then return end

	-- Remove previous vehicle cleanly
	if profile.ActiveVehicle and profile.ActiveVehicle.Parent then
		profile.ActiveVehicle:Destroy()
	end

	local vModel, seat = buildVehicleModel(player, vCfg)
	profile.ActiveVehicle = vModel

	-- Seat the player automatically right away for instant fun!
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

-- Also listen for shop auto-spawn attribute
local function hookPlayer(player)
	player:GetAttributeChangedSignal("RequestSpawnVehicle"):Connect(function()
		spawnForPlayer(player)
	end)
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	hookPlayer(p)
end

-- Mounted Vehicle Blaster firing!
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
	if lastVehicleShot[player] and (now - lastVehicleShot[player]) < 0.30 then return end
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
			Speed = 190,
			SplashRadius = vCfg.Id >= 3 and 12 or 6,
			Color = vCfg.BlasterColor,
			Radius = 1.4 + vCfg.Id * 0.35,
			MaxDist = 220,
		})
	end
end)

-- Automatic Vehicle Front-Plow Mining Loop! (Ramming/driving near meteors crushes them fast!)
local mineAccum = 0
RunService.Heartbeat:Connect(function(dt)
	mineAccum += dt
	if mineAccum < 0.32 then return end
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

				for _, m in ipairs(meteorsFolder:GetChildren()) do
					local core = m.PrimaryPart
					if core and (core.Position - plow.Position).Magnitude <= (mineRadius + core.Size.X * 0.5) then
						CombatBridge.DamageMeteor(m, driverPlr, mineDamage, core.Position)
					end
				end
			end
		end
	end
end)
