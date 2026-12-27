-- WorldEventManager.server.lua (ServerScriptService/WorldEventManager)
-- Coordinates Glendale's rotating multiplayer World Events so they never overlap
-- and stay lightweight & exciting:
--   1. METEOR SHOWER (25s) — Twilight sky, 2x Meteor Credits, 18+ meteors rain from the sky!
--   2. ALIEN UFO INVASION (30s) — Giant spinning UFO Mothership glides over Glendale,
--      beams down fresh Crater Monsters, 2x Monster Credits!
--   3. OBSIDIAN DREAD TITAN — Towering Boss drops into Nibley Park for co-op teamwork!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local CombatBridge = require(ServerScriptService:WaitForChild("CombatBridge"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local WorldEvent = Remotes:WaitForChild("WorldEvent")

local QUIET_INTERVAL = 42 -- Seconds between major world events

-- Track current event so late-joining players see the live banner right away!
local currentEventInfo = nil

Players.PlayerAdded:Connect(function(player)
	task.delay(2, function()
		if currentEventInfo and player.Parent == Players then
			WorldEvent:FireClient(player, "Start", currentEventInfo)
		end
	end)
end)

-- Lightweight 10-part Alien Mothership UFO (only exists during Alien Invasion!)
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

	-- Main dark-metallic saucer hull
	local hull = part("Hull", Vector3.new(10, 74, 74), Color3.fromRGB(28, 32, 42), Enum.Material.CorrodedMetal, Enum.PartType.Cylinder)
	-- Upper command dome
	local dome = part("Dome", Vector3.new(30, 18, 30), Color3.fromRGB(60, 245, 95), Enum.Material.Neon, Enum.PartType.Ball, 0.25)
	-- Glowing acid-green underside ring
	local ring = part("GlowRing", Vector3.new(3.5, 82, 82), Color3.fromRGB(80, 255, 90), Enum.Material.Neon, Enum.PartType.Cylinder, 0.15)
	-- Tractor beam cone/column extending down toward Glendale
	local beam = part("TractorBeam", Vector3.new(145, 22, 22), Color3.fromRGB(85, 255, 100), Enum.Material.Neon, Enum.PartType.Cylinder, 0.72)

	-- 4 rotating rim pods
	local pods = {}
	for i = 1, 4 do
		pods[i] = part("Pod" .. tostring(i), Vector3.new(8, 8, 8), Color3.fromRGB(140, 255, 75), Enum.Material.Neon, Enum.PartType.Ball)
	end

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(95, 255, 90)
	light.Brightness = 4
	light.Range = 160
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
	ufoData.Hull.CFrame = baseCF * CFrame.Angles(0, 0, math.rad(90))
	ufoData.Ring.CFrame = baseCF * CFrame.new(0, -2.5, 0) * CFrame.Angles(0, 0, math.rad(90))
	ufoData.Dome.CFrame = baseCF * CFrame.new(0, 7, 0)
	ufoData.Beam.CFrame = baseCF * CFrame.new(0, -76, 0) * CFrame.Angles(0, 0, math.rad(90))
	for i, pod in ipairs(ufoData.Pods) do
		local a = spinAngle + (i - 1) * (math.pi / 2)
		pod.CFrame = baseCF * CFrame.new(math.cos(a) * 39, -1, math.sin(a) * 39)
	end
end

local function runMeteorShower()
	local duration = 26
	CombatBridge.MeteorCreditMult = 2.0
	currentEventInfo = {
		Type = "MeteorShower",
		Title = "☄ METEOR SHOWER OVER GLENDALE!",
		Subtitle = "Fresh meteors raining down • 2x MINING CREDITS!",
		Duration = duration,
		Remaining = duration,
	}
	WorldEvent:FireAllClients("Start", currentEventInfo)

	if CombatBridge.SpawnShowerWave then
		CombatBridge.SpawnShowerWave(20)
	end

	for sec = duration, 1, -1 do
		currentEventInfo.Remaining = sec
		WorldEvent:FireAllClients("Tick", { Remaining = sec, Duration = duration })
		task.wait(1)
	end

	CombatBridge.MeteorCreditMult = 1.0
	currentEventInfo = nil
	WorldEvent:FireAllClients("End", { Type = "MeteorShower" })
end

local function runAlienInvasion()
	local duration = 30
	CombatBridge.MonsterCreditMult = 2.0
	currentEventInfo = {
		Type = "AlienInvasion",
		Title = "🛸 ALIEN UFO INVASION!",
		Subtitle = "Mothership deploying Crater Monsters • 2x BATTLE CREDITS!",
		Duration = duration,
		Remaining = duration,
	}
	WorldEvent:FireAllClients("Start", currentEventInfo)

	local ufo = spawnMothership()
	local ufoPos = Vector3.new(-350, 260, -40)
	local spin = 0
	local elapsed = 0

	-- Smoothly animate Mothership gliding across Glendale from Mark Keppel to Nibley Park!
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if not ufo.Model or not ufo.Model.Parent then
			if conn then conn:Disconnect() end
			return
		end
		elapsed += dt
		spin += dt * 1.4
		local hoverY
		if elapsed < 2.2 then
			-- Warp-in descent
			local a = elapsed / 2.2
			hoverY = 260 - 115 * (1 - (1 - a) * (1 - a))
		elseif elapsed > duration - 2.2 then
			-- Warp-out ascent
			local a = math.clamp((elapsed - (duration - 2.2)) / 2.2, 0, 1)
			hoverY = 145 + 160 * (a * a)
		else
			hoverY = 145 + math.sin(elapsed * 2.2) * 5
		end
		local x = math.sin(elapsed * 0.22) * 290
		local z = -30 + math.cos(elapsed * 0.18) * 110
		ufoPos = Vector3.new(x, hoverY, z)
		positionMothership(ufo, ufoPos, spin)
	end)

	-- Beam down 2 waves of fresh Crater Monsters from the Mothership!
	task.delay(2.5, function()
		if CombatBridge.SpawnInvasionWave then
			CombatBridge.SpawnInvasionWave(8, ufoPos)
		end
	end)
	task.delay(14, function()
		if CombatBridge.SpawnInvasionWave then
			CombatBridge.SpawnInvasionWave(6, ufoPos)
		end
	end)

	for sec = duration, 1, -1 do
		currentEventInfo.Remaining = sec
		WorldEvent:FireAllClients("Tick", { Remaining = sec, Duration = duration })
		task.wait(1)
	end

	if conn then conn:Disconnect() end
	if ufo.Model and ufo.Model.Parent then
		ufo.Model:Destroy()
	end

	CombatBridge.MonsterCreditMult = 1.0
	currentEventInfo = nil
	WorldEvent:FireAllClients("End", { Type = "AlienInvasion" })
end

local function runDreadBossEvent()
	if CombatBridge.SpawnDreadBoss then
		CombatBridge.SpawnDreadBoss()
	end
	-- Wait until the Dread Titan is defeated (or max 180s failsafe)
	local waited = 0
	while CombatBridge.IsBossActive and CombatBridge.IsBossActive() and waited < 180 do
		task.wait(2)
		waited += 2
	end
end

-- Main Coordinated Glendale World Event Loop!
task.spawn(function()
	-- Wait briefly for MeteorManager & SlimeBattleManager to register hooks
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
