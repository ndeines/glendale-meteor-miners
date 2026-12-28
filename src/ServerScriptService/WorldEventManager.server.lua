-- WorldEventManager.server.lua (ServerScriptService/WorldEventManager)
-- Coordinates Glendale's Verdugo Space Agency (V.S.A.) high-stakes rotating World Events:
--   1. METEOR SHOWER (26s) — Golden-twilight sky, 2x Star-Ore Value, 20 fresh meteors!
--   2. ALIEN SIGNAL JAMMER INTERCEPT (32s) — Polished-chrome Survey Saucer jams Orbiting Plot Drones;
--      pop 6 Probe-Bots to break the jammer early & trigger 2-min 2x CLEAR-SKY TELEMETRY + Data Capsule Cash!
--   3. SEISMIC CORE-GOLEM AT NIBLEY PARK (180s) — Stabilize in time for 3-min ORBITAL BEACON
--      (+30% Speed & 1.5x Meteor Value town-wide) + permanent HQ Mission Trophy;
--      if timer expires, triggers a hilarious harmless 15s ZERO-G GRAVITY QUAKE (moon-jumps!)!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local PlayerState = require(ServerScriptService:WaitForChild("PlayerState"))
local CombatBridge = require(ServerScriptService:WaitForChild("CombatBridge"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local WorldEvent = Remotes:WaitForChild("WorldEvent")
local BossAlert = Remotes:WaitForChild("BossAlert")

local QUIET_INTERVAL = 42
local currentEventInfo = nil

workspace:SetAttribute("AlienJammerActive", false)
workspace:SetAttribute("ClearSkyTelemetryActive", false)
workspace:SetAttribute("OrbitalBeaconActive", false)
workspace:SetAttribute("ZeroGQuakeActive", false)

local function syncEventStatusTo(player)
	if not player or player.Parent ~= Players then return end
	if currentEventInfo then
		WorldEvent:FireClient(player, "Start", currentEventInfo)
	end
	if CombatBridge.SendBossStatusTo then
		CombatBridge.SendBossStatusTo(player)
	end
end

Players.PlayerAdded:Connect(function(player)
	task.delay(2, function()
		syncEventStatusTo(player)
	end)
end)

-- Client-ready sync handshake so slow-loading tablets/phones NEVER miss active events or Boss bars!
WorldEvent.OnServerEvent:Connect(function(player, kind)
	if kind == "RequestSync" then
		syncEventStatusTo(player)
	end
end)

-- Activate Town-Wide Brand Blvd Orbital Beacon (+30% Move/Vehicle Speed + 1.5x Star-Ore Value!)
local orbitalToken = 0
local function activateOrbitalBeacon(durationSec)
	orbitalToken += 1
	local myToken = orbitalToken
	local dur = durationSec or 180
	CombatBridge.OrbitalBeaconUntil = os.clock() + dur
	workspace:SetAttribute("OrbitalBeaconActive", true)

	-- Boost all players' WalkSpeed immediately via centralized helper!
	for _, p in ipairs(Players:GetPlayers()) do
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = PlayerState.GetWalkSpeed(p)
		end
	end

	WorldEvent:FireAllClients("BuffAlert", {
		Kind = "OrbitalBeacon",
		Message = "🛰️ BRAND BLVD ORBITAL BEACON ACTIVE! +30% Speed & 1.5x Star-Ore Value for 3 minutes!",
	})

	task.delay(dur, function()
		if orbitalToken == myToken then
			CombatBridge.OrbitalBeaconUntil = 0
			workspace:SetAttribute("OrbitalBeaconActive", false)
			for _, p in ipairs(Players:GetPlayers()) do
				local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if hum then
					hum.WalkSpeed = PlayerState.GetWalkSpeed(p)
				end
			end
		end
	end)
end
CombatBridge.ActivateOrbitalBeacon = activateOrbitalBeacon

-- Activate 2-Minute Clear-Sky Telemetry Surge (2x V.S.A. Bay & Sputnik Drone output!)
local telemetryToken = 0
local function activateClearSkyTelemetry(durationSec)
	telemetryToken += 1
	local myToken = telemetryToken
	local dur = durationSec or 120
	CombatBridge.ClearSkyTelemetryUntil = os.clock() + dur
	workspace:SetAttribute("ClearSkyTelemetryActive", true)

	for _, p in ipairs(Players:GetPlayers()) do
		PlayerState.SyncAttributes(p)
		local char = p.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		PlayerState.AddCredits(p, 350, hrp and (hrp.Position + Vector3.new(0, 4, 0)) or Vector3.new(0, 8, 40), "Data Capsule Bonus!")
	end

	WorldEvent:FireAllClients("BuffAlert", {
		Kind = "ClearSkyTelemetry",
		Message = "📡 SIGNAL JAMMER SHATTERED! 2x Bay & Sputnik Drone Surge (2 min) + $350 Data Capsule!",
	})

	task.delay(dur, function()
		if telemetryToken == myToken then
			CombatBridge.ClearSkyTelemetryUntil = 0
			workspace:SetAttribute("ClearSkyTelemetryActive", false)
			for _, p in ipairs(Players:GetPlayers()) do
				PlayerState.SyncAttributes(p)
			end
		end
	end)
end

-- Playful 15-Second Zero-G Gravity Quake when Core-Golem timer expires (fun moon-jumps, zero punishment!)
local zeroGToken = 0
local function triggerZeroGQuake()
	zeroGToken += 1
	local myToken = zeroGToken
	workspace:SetAttribute("ZeroGQuakeActive", true)
	workspace.Gravity = 58
	-- Schedule guaranteed Gravity restore BEFORE firing remotes!
	task.delay(15, function()
		if zeroGToken == myToken then
			workspace.Gravity = 196.2
			workspace:SetAttribute("ZeroGQuakeActive", false)
			WorldEvent:FireAllClients("BuffAlert", {
				Kind = "ZeroGEnded",
				Message = "🛰️ Gravity stabilized across Glendale! Great job, V.S.A. crew!",
			})
		end
	end)
	WorldEvent:FireAllClients("BuffAlert", {
		Kind = "ZeroGQuake",
		Message = "🌍 ZERO-G GRAVITY QUAKE! Enjoy 15 seconds of Glendale Moon-Jumps!",
	})
end

-- Sleek 1960s Polished-Chrome Alien Survey Mothership (only exists during Signal Jammer Intercept!)
local function spawnMothership()
	local ufo = Instance.new("Model")
	ufo.Name = "AlienMothershipUFO"

	local function part(name, size, color, mat, shape, transparency)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = mat or Enum.Material.Metal
		if shape then p.Shape = shape end
		p.Anchored = true
		p.CanCollide = false
		p.Transparency = transparency or 0
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = ufo
		return p
	end

	-- Polished silver-chrome retro saucer hull + turquoise-cyan tractor ray!
	local hull = part("Hull", Vector3.new(10, 76, 76), Color3.fromRGB(205, 214, 226), Enum.Material.Metal, Enum.PartType.Cylinder)
	local dome = part("Dome", Vector3.new(30, 18, 30), Color3.fromRGB(65, 235, 225), Enum.Material.Neon, Enum.PartType.Ball, 0.25)
	local ring = part("GlowRing", Vector3.new(3.5, 84, 84), Color3.fromRGB(80, 255, 175), Enum.Material.Neon, Enum.PartType.Cylinder, 0.15)
	local beam = part("TractorBeam", Vector3.new(145, 22, 22), Color3.fromRGB(75, 235, 215), Enum.Material.Neon, Enum.PartType.Cylinder, 0.72)

	local pods = {}
	for i = 1, 4 do
		pods[i] = part("Pod" .. tostring(i), Vector3.new(8, 8, 8), Color3.fromRGB(115, 255, 225), Enum.Material.Neon, Enum.PartType.Ball)
	end

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(80, 240, 215)
	light.Brightness = 3.5
	light.Range = 60
	light.Parent = hull

	ufo.PrimaryPart = hull
	ufo.Parent = workspace

	return {
		Model = ufo,
		Hull = hull,
		Dome = dome,
		Ring = ring,
		Beam = beam,
		Pods = pods,
	}
end

local function positionMothership(ufoData, pos, spinAngle)
	local baseCF = CFrame.new(pos)
	local parts = { ufoData.Hull, ufoData.Ring, ufoData.Dome, ufoData.Beam }
	local cframes = {
		baseCF * CFrame.Angles(0, 0, math.rad(90)),
		baseCF * CFrame.new(0, -2.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		baseCF * CFrame.new(0, 7, 0),
		baseCF * CFrame.new(0, -76, 0) * CFrame.Angles(0, 0, math.rad(90)),
	}
	for i, pod in ipairs(ufoData.Pods) do
		local a = spinAngle + (i - 1) * (math.pi / 2)
		table.insert(parts, pod)
		table.insert(cframes, baseCF * CFrame.new(math.cos(a) * 39, -1, math.sin(a) * 39))
	end
	workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

local function runMeteorShower()
	local duration = 34
	CombatBridge.MeteorCreditMult = 2.0
	currentEventInfo = {
		Type = "MeteorShower",
		Title = "☄ VERDUGO STAR-ORE SHOWER!",
		Subtitle = "Star-Beacon pulsing • Fresh meteors + 2x STAR-ORE VALUE ($)",
		Duration = duration,
		Remaining = duration,
	}
	WorldEvent:FireAllClients("Start", currentEventInfo)

	if CombatBridge.SpawnShowerWave then
		CombatBridge.SpawnShowerWave(20)
	end

	for sec = duration, 1, -1 do
		currentEventInfo.Remaining = sec
		WorldEvent:FireAllClients("Tick", {
			Type = "MeteorShower",
			Title = currentEventInfo.Title,
			Subtitle = currentEventInfo.Subtitle,
			Remaining = sec,
			Duration = duration,
		})
		task.wait(1)
	end

	CombatBridge.MeteorCreditMult = 1.0
	currentEventInfo = nil
	WorldEvent:FireAllClients("End", { Type = "MeteorShower" })
end

local function runAlienInvasion()
	local duration = 42
	local goal = 6
	CombatBridge.MonsterCreditMult = 2.0
	CombatBridge.AlienJammerActive = true
	CombatBridge.InvasionKills = 0
	CombatBridge.InvasionGoal = goal
	workspace:SetAttribute("AlienJammerActive", true)

	for _, p in ipairs(Players:GetPlayers()) do
		PlayerState.SyncAttributes(p)
	end

	local jammerCleared = false
	CombatBridge.OnInvasionKill = function()
		if jammerCleared or not CombatBridge.AlienJammerActive then return end
		CombatBridge.InvasionKills += 1
		if currentEventInfo then
			currentEventInfo.Subtitle = string.format(
				"DRONES JAMMED! Pop %d/%d Probe-Bots → $350 + 2x Telemetry!",
				math.min(goal, CombatBridge.InvasionKills), goal
			)
		end
		if CombatBridge.InvasionKills >= goal then
			jammerCleared = true
		end
	end

	currentEventInfo = {
		Type = "AlienInvasion",
		Title = "🛸 ALIEN SIGNAL JAMMER INTERCEPT!",
		Subtitle = "DRONES JAMMED! Pop 0/6 Probe-Bots → $350 + 2x Telemetry!",
		Duration = duration,
		Remaining = duration,
	}
	WorldEvent:FireAllClients("Start", currentEventInfo)

	local ufo = spawnMothership()
	local ufoPos = Vector3.new(-350, 260, -40)
	local spin = 0
	local elapsed = 0
	local stepAccum = 0

	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if not ufo.Model or not ufo.Model.Parent then
			if conn then conn:Disconnect() end
			return
		end
		elapsed += dt
		spin += dt * 1.4
		stepAccum += dt
		if stepAccum < 0.05 then return end
		stepAccum = 0

		local hoverY
		if elapsed < 2.2 then
			local a = elapsed / 2.2
			hoverY = 260 - 115 * (1 - (1 - a) * (1 - a))
		elseif jammerCleared or elapsed > duration - 2.2 then
			hoverY = ufoPos.Y + 4.5
		else
			hoverY = 145 + math.sin(elapsed * 2.2) * 5
		end
		local x = math.sin(elapsed * 0.22) * 290
		local z = -30 + math.cos(elapsed * 0.18) * 110
		ufoPos = Vector3.new(x, hoverY, z)
		positionMothership(ufo, ufoPos, spin)
	end)

	local function getLiveUfoPos()
		return ufoPos
	end
	task.delay(1.8, function()
		if CombatBridge.AlienJammerActive and CombatBridge.SpawnInvasionWave then
			CombatBridge.SpawnInvasionWave(8, getLiveUfoPos)
		end
	end)
	task.delay(15, function()
		if CombatBridge.AlienJammerActive and CombatBridge.SpawnInvasionWave then
			CombatBridge.SpawnInvasionWave(6, getLiveUfoPos)
		end
	end)

	for sec = duration, 1, -1 do
		if jammerCleared then break end
		currentEventInfo.Remaining = sec
		WorldEvent:FireAllClients("Tick", {
			Type = "AlienInvasion",
			Title = currentEventInfo.Title,
			Remaining = sec,
			Duration = duration,
			Subtitle = currentEventInfo.Subtitle,
		})
		task.wait(1)
	end

	CombatBridge.AlienJammerActive = false
	CombatBridge.OnInvasionKill = nil
	workspace:SetAttribute("AlienJammerActive", false)
	CombatBridge.MonsterCreditMult = 1.0

	if jammerCleared then
		task.wait(1.0) -- Brief warp-out climb
	end

	if conn then conn:Disconnect() end
	if ufo.Model and ufo.Model.Parent then
		ufo.Model:Destroy()
	end

	currentEventInfo = nil
	WorldEvent:FireAllClients("End", { Type = "AlienInvasion", Cleared = jammerCleared })

	if jammerCleared then
		activateClearSkyTelemetry(120)
	else
		for _, p in ipairs(Players:GetPlayers()) do
			PlayerState.SyncAttributes(p)
		end
	end
end

local function runDreadBossEvent()
	local duration = 180
	CombatBridge.BossRemaining = duration
	if CombatBridge.SpawnDreadBoss then
		CombatBridge.SpawnDreadBoss()
	end
	local waited = 0
	while CombatBridge.IsBossActive and CombatBridge.IsBossActive() and waited < duration do
		CombatBridge.BossRemaining = duration - waited
		BossAlert:FireAllClients("Timer", { Remaining = CombatBridge.BossRemaining })
		task.wait(2)
		waited += 2
	end
	CombatBridge.BossRemaining = 0
	-- If the Seismic Core-Golem wasn't stabilized in time -> playful 15s Zero-G Gravity Quake!
	if CombatBridge.IsBossActive and CombatBridge.IsBossActive() then
		if CombatBridge.DespawnDreadBoss then
			CombatBridge.DespawnDreadBoss()
		end
		triggerZeroGQuake()
	end
end

-- Main Coordinated Glendale V.S.A. World Event Loop!
task.spawn(function()
	task.wait(18)

	local cycleIndex = 1
	while true do
		if cycleIndex == 1 then
			runMeteorShower()
		elseif cycleIndex == 2 then
			runAlienInvasion()
		else
			runDreadBossEvent()
		end

		cycleIndex = (cycleIndex % 3) + 1
		task.wait(QUIET_INTERVAL)
	end
end)
