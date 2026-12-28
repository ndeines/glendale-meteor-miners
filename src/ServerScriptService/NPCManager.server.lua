-- NPCManager.server.lua (ServerScriptService/NPCManager)
-- Spawns the 3 iconic Verdugo Space Agency (V.S.A.) Glendale NPCs with interactive
-- Comms Dialogue (Director Vance Sterling, Dr. Maya Chen, Scoutmaster Gus)
-- and smoothly spins the Brand Blvd HQ Rooftop JPL Deep-Space Radar Dish!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local PlayerState = require(ServerScriptService:WaitForChild("PlayerState"))
local CombatBridge = require(ServerScriptService:WaitForChild("CombatBridge"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local NPCDialogue = Remotes:WaitForChild("NPCDialogue")

local npcsFolder = Instance.new("Folder")
npcsFolder.Name = "VSACrewNPCs"
npcsFolder.Parent = workspace

local NPC_SPECS = {
	{
		Id = "Vance",
		Name = "Director Vance Sterling",
		Role = "V.S.A. Flight Director",
		Badge = "🛰️",
		Accent = Color3.fromRGB(36, 195, 188),
		Pos = Vector3.new(-28, 0.35, 18),
		Yaw = math.rad(-145),
		Skin = Color3.fromRGB(238, 200, 168),
		Coat = Color3.fromRGB(246, 246, 250), -- Crisp 1960s lab coat!
		Pants = Color3.fromRGB(32, 46, 72),
		Hat = Color3.fromRGB(190, 202, 214),  -- Silver headset!
		HatKind = "Headset",
		Lines = {
			"Telemetry looks golden, Junior Commander! Drive your hauler onto the Launch Bay Sell Pad for a +25% Aerospace Bonus!",
			"Every V.S.A. Mission Control Bay on this plaza generates passive Cash. Upgrade your Auto-Dropper & Sputnik Drones!",
			"Save up $500,000 to launch APOLLO-GLENDALE! You'll earn permanent Flight Wing Ranks, +75% Cash & +15% Speed!",
		},
	},
	{
		Id = "Maya",
		Name = "Dr. Maya Chen",
		Role = "Mark Keppel Astro-Scientist",
		Badge = "🔭",
		Accent = Color3.fromRGB(80, 215, 255),
		Pos = Vector3.new(-412, 0.3, 38),
		Yaw = math.rad(135),
		Skin = Color3.fromRGB(236, 202, 172),
		Coat = Color3.fromRGB(36, 152, 156),  -- Retro teal science cardigan!
		Pants = Color3.fromRGB(40, 46, 62),
		Hat = Color3.fromRGB(28, 30, 38),     -- Hair bun
		HatKind = "Hair",
		Lines = {
			"Fascinating! The ancient Star-Beacon under the Verdugo Foothills is drawing 6 rare star-alloys right into Glendale!",
			"Stardust readings on the Mark Keppel field are perfect for starter drills. Upgrade your drill to crack tougher rocks!",
			"Remember: Bubble Blasters are tuned for Probe-Bots and Golems — use your Drill or Vehicle Plow to mine Star-Ore!",
		},
	},
	{
		Id = "Gus",
		Name = "Scoutmaster Gus",
		Role = "Nibley Park Seismic Guide",
		Badge = "🧭",
		Accent = Color3.fromRGB(245, 190, 65),
		Pos = Vector3.new(394, 0.3, -52),
		Yaw = math.rad(-90),
		Skin = Color3.fromRGB(218, 174, 142),
		Coat = Color3.fromRGB(98, 126, 76),   -- Olive Verdugo trail vest!
		Pants = Color3.fromRGB(156, 134, 102),
		Hat = Color3.fromRGB(122, 86, 52),    -- Classic ranger hat!
		HatKind = "RangerHat",
		Lines = {
			"Hold onto your space helmets, crew! When the Seismic Core-Golem stomps into Nibley Park, team up to cool its core!",
			"Stabilize the Core-Golem in time to unlock a golden Nibley Mission Trophy on your HQ Plot AND the town-wide Orbital Beacon!",
			"Take our 22 V.S.A. Astro-Pups for a stroll through Nibley Park for 1.5x tips plus a +20% Town Sponsorship HQ Sell Bonus!",
		},
	},
}

local function makePart(model, name, size, color, material, shape, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = cf
	p.Parent = model
	return p
end

local npcRecords = {}
local playerLineIndex = {}
local lastTalkTime = {}

Players.PlayerRemoving:Connect(function(player)
	playerLineIndex[player] = nil
	lastTalkTime[player] = nil
end)

for _, spec in ipairs(NPC_SPECS) do
	local model = Instance.new("Model")
	model.Name = "NPC_" .. spec.Id
	local baseCF = CFrame.new(spec.Pos) * CFrame.Angles(0, spec.Yaw, 0)

	-- Blocky Roblox R15-style silhouette (anchored = zero physics cost!)
	local legL = makePart(model, "LegL", Vector3.new(0.9, 2.0, 0.9), spec.Pants, Enum.Material.SmoothPlastic, nil, baseCF * CFrame.new(-0.5, 1.0, 0))
	local legR = makePart(model, "LegR", Vector3.new(0.9, 2.0, 0.9), spec.Pants, Enum.Material.SmoothPlastic, nil, baseCF * CFrame.new(0.5, 1.0, 0))
	local torso = makePart(model, "Torso", Vector3.new(2.0, 2.1, 1.0), spec.Coat, Enum.Material.SmoothPlastic, nil, baseCF * CFrame.new(0, 3.05, 0))
	local badgePin = makePart(model, "VSAPin", Vector3.new(0.45, 0.45, 0.2), Color3.fromRGB(245, 195, 65), Enum.Material.Neon, nil, baseCF * CFrame.new(0.45, 3.45, -0.52))
	local armL = makePart(model, "ArmL", Vector3.new(0.85, 2.0, 0.85), spec.Coat, Enum.Material.SmoothPlastic, nil, baseCF * CFrame.new(-1.45, 3.05, 0))
	local armR = makePart(model, "ArmR", Vector3.new(0.85, 2.0, 0.85), spec.Coat, Enum.Material.SmoothPlastic, nil, baseCF * CFrame.new(1.45, 3.05, 0))
	local head = makePart(model, "Head", Vector3.new(1.35, 1.35, 1.35), spec.Skin, Enum.Material.SmoothPlastic, nil, baseCF * CFrame.new(0, 4.8, 0))
	local eyeL = makePart(model, "EyeL", Vector3.new(0.22, 0.24, 0.12), Color3.fromRGB(24, 28, 38), Enum.Material.SmoothPlastic, nil, baseCF * CFrame.new(-0.3, 4.92, -0.68))
	local eyeR = makePart(model, "EyeR", Vector3.new(0.22, 0.24, 0.12), Color3.fromRGB(24, 28, 38), Enum.Material.SmoothPlastic, nil, baseCF * CFrame.new(0.3, 4.92, -0.68))

	local hatPart
	if spec.HatKind == "Headset" then
		hatPart = makePart(model, "Headset", Vector3.new(1.55, 0.42, 0.38), spec.Hat, Enum.Material.Metal, nil, baseCF * CFrame.new(0, 5.55, 0))
		makePart(model, "HeadsetGlow", Vector3.new(0.32, 0.32, 0.32), spec.Accent, Enum.Material.Neon, Enum.PartType.Ball, baseCF * CFrame.new(0.78, 4.95, -0.25))
	elseif spec.HatKind == "RangerHat" then
		hatPart = makePart(model, "HatBrim", Vector3.new(2.3, 0.25, 2.3), spec.Hat, Enum.Material.SmoothPlastic, nil, baseCF * CFrame.new(0, 5.48, 0))
		makePart(model, "HatCrown", Vector3.new(1.4, 0.65, 1.4), spec.Hat, Enum.Material.SmoothPlastic, nil, baseCF * CFrame.new(0, 5.85, 0))
	else
		hatPart = makePart(model, "Hair", Vector3.new(1.45, 0.55, 1.45), spec.Hat, Enum.Material.SmoothPlastic, nil, baseCF * CFrame.new(0, 5.45, 0.08))
	end

	-- Crisp V.S.A. Nameplate Billboard
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 200, 0, 52)
	bb.StudsOffset = Vector3.new(0, 3.6, 0)
	bb.MaxDistance = 95
	bb.Parent = head

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 1, 0)
	frame.BackgroundColor3 = Color3.fromRGB(18, 28, 46)
	frame.BackgroundTransparency = 0.16
	frame.BorderSizePixel = 0
	frame.Parent = bb
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 8)
	cr.Parent = frame
	local st = Instance.new("UIStroke")
	st.Color = spec.Accent
	st.Thickness = 2
	st.Parent = frame

	local nLbl = Instance.new("TextLabel")
	nLbl.Size = UDim2.new(1, -8, 0.54, 0)
	nLbl.Position = UDim2.new(0, 4, 0, 2)
	nLbl.BackgroundTransparency = 1
	nLbl.Font = Enum.Font.FredokaOne
	nLbl.TextScaled = true
	nLbl.TextColor3 = Color3.fromRGB(255, 245, 220)
	nLbl.Text = spec.Badge .. " " .. spec.Name
	nLbl.Parent = frame

	local rLbl = Instance.new("TextLabel")
	rLbl.Size = UDim2.new(1, -8, 0.42, 0)
	rLbl.Position = UDim2.new(0, 4, 0.54, 0)
	rLbl.BackgroundTransparency = 1
	rLbl.Font = Enum.Font.GothamBold
	rLbl.TextScaled = true
	rLbl.TextColor3 = spec.Accent
	rLbl.Text = spec.Role
	rLbl.Parent = frame

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Talk"
	prompt.ObjectText = spec.Name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 13
	prompt.RequiresLineOfSight = false
	prompt.Parent = torso

	prompt.Triggered:Connect(function(player)
		local now = os.clock()
		if lastTalkTime[player] and (now - lastTalkTime[player]) < 0.8 then return end
		-- Skip accidental triggers while driving fast past HQ Plaza!
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.SeatPart then return end
		lastTalkTime[player] = now

		local profile = PlayerState.Get(player)
		local key = spec.Id
		if not playerLineIndex[player] then playerLineIndex[player] = {} end
		local idx = (playerLineIndex[player][key] or 0) + 1
		playerLineIndex[player][key] = idx

		-- Context-aware V.S.A. mission alerts!
		local msg = spec.Lines[((idx - 1) % #spec.Lines) + 1]
		if CombatBridge.AlienJammerActive then
			msg = "ALERT! The Alien Survey Saucer is jamming our Sputnik Drones! Pop 6 hovering Probe-Bots with your Bubble Blaster for 2x Telemetry!"
		elseif CombatBridge.IsBossActive and CombatBridge.IsBossActive() then
			msg = "SEISMIC ALERT AT NIBLEY PARK (East)! Blast the Seismic Core-Golem with your Bubble Blaster or Rover Cannon to unlock the Orbital Beacon!"
		elseif spec.Id == "Vance" and idx == 1 and profile and profile.MeteorsMined == 0 and profile.Cash < 120 then
			msg = "Welcome aboard, Junior Commander! Head West past the Hangar toward Mark Keppel Campus to drill your first Star-Ore, then sell it at the green Launch Bay!"
		elseif idx == 1 and profile and profile.Rebirths > 0 then
			msg = "Welcome back, Flight-" .. tostring(profile.Rebirths) .. " Commander! Your Apollo-Glendale Wing Rank is boosting every mission!"
		end

		NPCDialogue:FireClient(player, {
			Name = spec.Name,
			Role = spec.Role,
			Badge = spec.Badge,
			Accent = spec.Accent,
			Message = msg,
		})
	end)

	model.PrimaryPart = torso
	model.Parent = npcsFolder

	table.insert(npcRecords, {
		BaseCF = baseCF,
		ArmR = armR,
		Phase = #npcRecords * 1.9,
	})
end

-- Locate HQ Rooftop JPL Deep-Space Radar Dish for smooth 10Hz rotation!
local radarDish, radarFeed, radarPivot
task.spawn(function()
	local gmap = workspace:WaitForChild("GlendaleMap", 15)
	local hq = gmap and gmap:WaitForChild("BrandBlvdHQ", 15)
	local radar = hq and hq:WaitForChild("HQ_Radar", 15)
	if radar then
		radarDish = radar:FindFirstChild("RadarDish")
		radarFeed = radar:FindFirstChild("RadarFeed")
		if radarDish then
			radarPivot = radarDish.Position
		end
	end
end)

local elapsed = 0
local stepAccum = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	stepAccum += dt
	if stepAccum < 0.10 then return end
	stepAccum = 0

	local parts, cframes = {}, {}

	-- Gentle friendly wave on all 3 V.S.A. NPCs (pivoted cleanly from shoulder joint!)
	for _, r in ipairs(npcRecords) do
		local wave = math.sin(elapsed * 2.6 + r.Phase) * math.rad(16)
		table.insert(parts, r.ArmR)
		table.insert(cframes, r.BaseCF * CFrame.new(1.45, 3.95, 0) * CFrame.Angles(math.rad(-25) + wave, 0, math.rad(12)) * CFrame.new(0, -0.9, 0))
	end

	-- Smooth JPL Deep-Space Radar Dish sweep over Verdugo Foothills (Feedhorn seated on dish normal!)
	if radarDish and radarDish.Parent and radarPivot then
		local yaw = elapsed * 0.45
		local pivotCF = CFrame.new(radarPivot) * CFrame.Angles(0, yaw, 0)
		table.insert(parts, radarDish)
		table.insert(cframes, pivotCF * CFrame.Angles(0, 0, math.rad(58)))
		if radarFeed and radarFeed.Parent then
			table.insert(parts, radarFeed)
			table.insert(cframes, pivotCF * CFrame.new(2.38, 3.82, 0) * CFrame.Angles(0, 0, math.rad(-32)))
		end
	end

	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
