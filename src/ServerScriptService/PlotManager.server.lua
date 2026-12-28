-- PlotManager.server.lua (ServerScriptService/PlotManager)
-- Manages 6 performance-safe Personal HQ Refinery Plots around Brand Blvd HQ!
-- v5.1: All 6 plots face inward toward HQ Plaza, flush pads, debounced rebuilds,
-- 7th+ player fallback passive income + auto-slot reassignment on leave,
-- SellRings visible at Dropper Lv 0, and 20Hz BulkMoveTo drone orbiting!

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PlayerState = require(ServerScriptService:WaitForChild("PlayerState"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local VisualFX = Remotes:WaitForChild("VisualFX")

-- Each plot has an inward facing vector toward Brand Blvd HQ Plaza!
local DEFAULT_PLOT_SPECS = {
	{ Center = Vector3.new(-76, 0.56, 94),  Forward = Vector3.new(0, 0, -1), Right = Vector3.new(1, 0, 0) },  -- Faces North into HQ
	{ Center = Vector3.new(-30, 0.56, 94),  Forward = Vector3.new(0, 0, -1), Right = Vector3.new(1, 0, 0) },  -- Faces North into HQ
	{ Center = Vector3.new(30,  0.56, 94),  Forward = Vector3.new(0, 0, -1), Right = Vector3.new(1, 0, 0) },  -- Faces North into HQ
	{ Center = Vector3.new(76,  0.56, 94),  Forward = Vector3.new(0, 0, -1), Right = Vector3.new(1, 0, 0) },  -- Faces North into HQ
	{ Center = Vector3.new(-128, 0.56, 36), Forward = Vector3.new(1, 0, 0),  Right = Vector3.new(0, 0, 1) },  -- Faces East into HQ
	{ Center = Vector3.new(128,  0.56, 36), Forward = Vector3.new(-1, 0, 0), Right = Vector3.new(0, 0, -1) }, -- Faces West into HQ
}

local plotsFolder = Instance.new("Folder")
plotsFolder.Name = "ActiveRefineryPlots"
plotsFolder.Parent = workspace

local plotSlots = {}
do
	local mapFolder = workspace:WaitForChild("GlendaleMap", 10)
	local hqFolder = mapFolder and mapFolder:FindFirstChild("BrandBlvdHQ")
	local refFolder = hqFolder and hqFolder:FindFirstChild("RefineryPlots")
	for i = 1, 6 do
		local spec = DEFAULT_PLOT_SPECS[i]
		local basePart = refFolder and refFolder:FindFirstChild("Plot_" .. tostring(i))
		local center = basePart and Vector3.new(basePart.Position.X, basePart.Position.Y + basePart.Size.Y * 0.5, basePart.Position.Z) or spec.Center
		plotSlots[i] = {
			Index = i,
			Center = center,
			Forward = spec.Forward,
			Right = spec.Right,
			Owner = nil,
			Model = nil,
			VaultLabel = nil,
			StatsLabel = nil,
			VaultPos = center + spec.Forward * 8.5 - spec.Right * 8.5,
			TowerPos = center - spec.Forward * 1.5,
			Drones = {},
			RebuildQueued = false,
		}
	end
end

local playerSlotMap = {} -- [player] = slot

local function formatMoney(n)
	n = math.floor(n or 0)
	if n >= 1000000 then
		return string.format("$%.2fM", n / 1000000)
	elseif n >= 1000 then
		local s = tostring(n)
		return "$" .. s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	end
	return "$" .. tostring(n)
end

local function makeAnchoredPart(name, size, cf, color, material, shape, parent, canCollide)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.Anchored = true
	p.CanCollide = (canCollide == nil) and true or canCollide
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function makeBillboard(parent, offset, size, titleText, titleColor, subText, subColor)
	local bb = Instance.new("BillboardGui")
	bb.Size = size or UDim2.new(0, 175, 0, 52)
	bb.StudsOffset = offset or Vector3.new(0, 5, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 115
	bb.Parent = parent

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 1, 0)
	frame.BackgroundColor3 = Color3.fromRGB(16, 22, 36)
	frame.BackgroundTransparency = 0.22
	frame.BorderSizePixel = 0
	frame.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = titleColor or Color3.fromRGB(90, 220, 255)
	stroke.Thickness = 2
	stroke.Parent = frame

	local t1 = Instance.new("TextLabel")
	t1.Name = "Title"
	t1.Size = UDim2.new(1, -8, 0.56, 0)
	t1.Position = UDim2.new(0, 4, 0, 2)
	t1.BackgroundTransparency = 1
	t1.Font = Enum.Font.GothamBlack
	t1.TextScaled = true
	t1.TextColor3 = titleColor or Color3.fromRGB(255, 255, 255)
	t1.Text = titleText
	t1.Parent = frame

	local t2 = Instance.new("TextLabel")
	t2.Name = "Sub"
	t2.Size = UDim2.new(1, -8, 0.42, 0)
	t2.Position = UDim2.new(0, 4, 0.55, 0)
	t2.BackgroundTransparency = 1
	t2.Font = Enum.Font.GothamBold
	t2.TextScaled = true
	t2.TextColor3 = subColor or Color3.fromRGB(200, 225, 245)
	t2.Text = subText or ""
	t2.Parent = frame

	return t1, t2
end

local function rebuildPlotVisuals(slot)
	if slot.Model then
		slot.Model:Destroy()
		slot.Model = nil
	end
	slot.Drones = {}
	slot.VaultLabel = nil
	slot.StatsLabel = nil

	local player = slot.Owner
	if not player then return end
	local profile = PlayerState.Get(player)
	if not profile then return end

	local c = slot.Center
	local fwd = slot.Forward
	local rgt = slot.Right
	local dropLv = profile.PlotDropperLevel or 0
	local sellLv = profile.PlotSellLevel or 0
	local droneLv = profile.PlotDroneLevel or 0
	local rebirths = profile.Rebirths or 0
	local trophies = profile.BossTrophies or 0

	local model = Instance.new("Model")
	model.Name = "RefineryPlot_" .. tostring(slot.Index)
	model.Parent = plotsFolder
	slot.Model = model

	local accentColor = Color3.fromRGB(36, 195, 188) -- Signature Googie V.S.A. Teal!
	if dropLv >= 8 then
		accentColor = Color3.fromRGB(250, 200, 65)
	elseif dropLv >= 5 then
		accentColor = Color3.fromRGB(235, 115, 255)
	elseif dropLv >= 3 then
		accentColor = Color3.fromRGB(70, 235, 165)
	end

	-- Owner Signpost at back-center of plot (facing HQ Plaza!)
	local signPos = c - fwd * 11.5 + Vector3.new(0, 4.25, 0)
	local signPost = makeAnchoredPart(
		"SignPost",
		Vector3.new(1.1, 8.5, 1.1),
		CFrame.new(signPos),
		Color3.fromRGB(198, 206, 218),
		Enum.Material.Metal,
		Enum.PartType.Block,
		model,
		true
	)
	local prefix = rebirths > 0 and ("[F" .. tostring(rebirths) .. "] ") or ""
	local rate = PlayerState.GetPlotCashPerSec(player)
	local sellMult = PlayerState.GetPlotSellMult(player)
	local _, statsLbl = makeBillboard(
		signPost,
		Vector3.new(0, 6.2, 0),
		UDim2.new(0, 235, 0, 56),
		prefix .. player.Name .. "'s V.S.A. Bay",
		accentColor,
		formatMoney(rate) .. "/sec  |  " .. string.format("%.2fx", sellMult) .. " Launch Sell",
		Color3.fromRGB(175, 250, 215)
	)
	slot.StatsLabel = statsLbl

	-- Central Mid-Century Brushed-Aluminum Atomic Spire!
	slot.TowerPos = c - fwd * 1.8
	makeAnchoredPart(
		"RefineryPedestal",
		Vector3.new(10.5, 1.4, 10.5),
		CFrame.new(slot.TowerPos + Vector3.new(0, 0.7, 0)),
		Color3.fromRGB(218, 224, 232),
		Enum.Material.Metal,
		Enum.PartType.Block,
		model,
		true
	)

	local towerHeight = dropLv == 0 and 2.5 or (4.8 + dropLv * 1.45)

	if dropLv == 0 then
		makeAnchoredPart(
			"BlueprintCore",
			Vector3.new(4.4, 0.6, 4.4),
			CFrame.new(slot.TowerPos + Vector3.new(0, 1.7, 0)),
			Color3.fromRGB(36, 195, 188),
			Enum.Material.Neon,
			Enum.PartType.Block,
			model,
			false
		)
	else
		makeAnchoredPart(
			"ExtractorColumn",
			Vector3.new(4.6, towerHeight, 4.6),
			CFrame.new(slot.TowerPos + Vector3.new(0, 1.4 + towerHeight * 0.5, 0)),
			Color3.fromRGB(216, 222, 230),
			Enum.Material.Metal,
			Enum.PartType.Block,
			model,
			true
		)
		local coreHeight = towerHeight * 0.78
		local corePart = makeAnchoredPart(
			"EnergyCore",
			Vector3.new(2.5, coreHeight, 5.0),
			CFrame.new(slot.TowerPos + Vector3.new(0, 1.6 + coreHeight * 0.5, 0)),
			accentColor,
			Enum.Material.Neon,
			Enum.PartType.Block,
			model,
			false
		)
		local light = Instance.new("PointLight")
		light.Color = accentColor
		light.Range = 18
		light.Brightness = 1.5
		light.Parent = corePart

		-- Sleek retro atomic needle finial on Lv 4+ spires!
		if dropLv >= 4 then
			makeAnchoredPart(
				"AtomicNeedle",
				Vector3.new(0.8, 5.0, 0.8),
				CFrame.new(slot.TowerPos + Vector3.new(0, 3.6 + towerHeight, 0)),
				Color3.fromRGB(235, 240, 248),
				Enum.Material.Metal,
				Enum.PartType.Block,
				model,
				false
			)
		end
		if dropLv >= 6 then
			makeAnchoredPart(
				"SpireCrown",
				Vector3.new(4.0, 4.0, 4.0),
				CFrame.new(slot.TowerPos + Vector3.new(0, 6.2 + towerHeight, 0)),
				accentColor,
				Enum.Material.Neon,
				Enum.PartType.Ball,
				model,
				false
			)
		end
	end

	-- Glowing starburst-gold Sell Multiplier atomic rings (visible even if Dropper Lv 0!)
	if sellLv > 0 then
		local ringCount = math.min(4, math.ceil(sellLv / 2.5))
		for r = 1, ringCount do
			local ry = dropLv == 0 and (1.6 + r * 0.65) or (2.5 + r * (towerHeight / (ringCount + 1)))
			makeAnchoredPart(
				"SellRing_" .. tostring(r),
				Vector3.new(7.0, 0.48, 7.0),
				CFrame.new(slot.TowerPos + Vector3.new(0, ry, 0)),
				Color3.fromRGB(248, 195, 65),
				Enum.Material.Neon,
				Enum.PartType.Block,
				model,
				false
			)
		end
	end

	-- Permanent Golden Nibley Mission Patch Trophy Pedestal (earned by stabilizing the Seismic Core-Golem!)
	if trophies > 0 then
		local tPos = c - fwd * 8.5 + rgt * 11.5
		makeAnchoredPart("TrophyBase", Vector3.new(3.6, 2.2, 3.6), CFrame.new(tPos + Vector3.new(0, 1.1, 0)), Color3.fromRGB(30, 44, 68), Enum.Material.Metal, Enum.PartType.Block, model, true)
		local orb = makeAnchoredPart("TrophyStar", Vector3.new(2.5, 2.5, 2.5), CFrame.new(tPos + Vector3.new(0, 3.4, 0)), Color3.fromRGB(255, 205, 55), Enum.Material.Neon, Enum.PartType.Ball, model, false)
		makeBillboard(
			orb,
			Vector3.new(0, 2.6, 0),
			UDim2.new(0, 160, 0, 36),
			"🏆 NIBLEY TROPHY x" .. tostring(trophies),
			Color3.fromRGB(255, 215, 75),
			"Core-Golem Stabilizer",
			Color3.fromRGB(235, 245, 255)
		)
	end

	-- Front Pads facing HQ Plaza (flush on concrete base!)
	slot.VaultPos = c + fwd * 8.5 - rgt * 8.5 + Vector3.new(0, 0.2, 0)
	local vaultPad = makeAnchoredPart(
		"VaultPad",
		Vector3.new(9.5, 0.4, 9.5),
		CFrame.new(slot.VaultPos),
		Color3.fromRGB(48, 225, 145),
		Enum.Material.Neon,
		Enum.PartType.Block,
		model,
		false
	)
	local _, vaultSub = makeBillboard(
		vaultPad,
		Vector3.new(0, 4.2, 0),
		UDim2.new(0, 175, 0, 50),
		"V.S.A. VAULT",
		Color3.fromRGB(95, 255, 175),
		formatMoney(profile.PlotVaultCash or 0),
		Color3.fromRGB(255, 255, 255)
	)
	slot.VaultLabel = vaultSub

	local upgradePos = c + fwd * 8.5 + rgt * 8.5 + Vector3.new(0, 0.2, 0)
	local upgPad = makeAnchoredPart(
		"PlotUpgradePad",
		Vector3.new(9.5, 0.4, 9.5),
		CFrame.new(upgradePos),
		Color3.fromRGB(36, 190, 185),
		Enum.Material.Neon,
		Enum.PartType.Block,
		model,
		false
	)
	upgPad:SetAttribute("OwnerUserId", player.UserId)
	makeBillboard(
		upgPad,
		Vector3.new(0, 4.2, 0),
		UDim2.new(0, 175, 0, 50),
		"UPGRADE BAY",
		Color3.fromRGB(115, 240, 235),
		"Step to Open Menu",
		Color3.fromRGB(235, 248, 255)
	)

	-- Sleek Silver Sputnik-Style Orbiting Telemetry Drones!
	if droneLv > 0 then
		local dCfg = GameConfig.PlotDrones[droneLv]
		local count = dCfg and dCfg.DroneCount or 1
		local droneColor = droneLv >= 4 and Color3.fromRGB(248, 195, 65) or Color3.fromRGB(65, 235, 225)
		local orbitY = slot.TowerPos.Y + 12.2 + math.min(12, dropLv * 1.1)
		for i = 1, count do
			local body = makeAnchoredPart(
				"Drone_" .. tostring(i),
				Vector3.new(2.1, 2.1, 2.1),
				CFrame.new(slot.TowerPos.X, orbitY, slot.TowerPos.Z),
				Color3.fromRGB(218, 226, 236),
				Enum.Material.Metal,
				Enum.PartType.Ball,
				model,
				false
			)
			body.CastShadow = false
			local glow = makeAnchoredPart(
				"DroneCore_" .. tostring(i),
				Vector3.new(3.2, 0.35, 3.2),
				body.CFrame,
				droneColor,
				Enum.Material.Neon,
				Enum.PartType.Block,
				model,
				false
			)
			glow.CastShadow = false
			table.insert(slot.Drones, {
				Body = body,
				Glow = glow,
				NormalColor = droneColor,
				AngleOffset = (i - 1) * (math.pi * 2 / count),
				Radius = 7.4,
				BaseY = orbitY,
			})
		end
	end
end

local function queueRebuild(slot)
	if slot.RebuildQueued then return end
	slot.RebuildQueued = true
	task.defer(function()
		slot.RebuildQueued = false
		if slot.Owner then
			rebuildPlotVisuals(slot)
		end
	end)
end

local hookedPlotPlayers = {}

local function assignPlot(player)
	if playerSlotMap[player] then return end
	local tries = 0
	while not PlayerState.Get(player) and tries < 25 and player.Parent do
		task.wait(0.2)
		tries += 1
	end
	if not player.Parent or not PlayerState.Get(player) then return end

	for _, slot in ipairs(plotSlots) do
		if slot.Owner == nil then
			slot.Owner = player
			playerSlotMap[player] = slot
			player:SetAttribute("PlotIndex", slot.Index)
			rebuildPlotVisuals(slot)

			if not hookedPlotPlayers[player] then
				hookedPlotPlayers[player] = true
				local function onPlotChange()
					local s = playerSlotMap[player]
					if s and s.Owner == player then
						queueRebuild(s)
					end
				end
				player:GetAttributeChangedSignal("PlotDropperLevel"):Connect(onPlotChange)
				player:GetAttributeChangedSignal("PlotSellLevel"):Connect(onPlotChange)
				player:GetAttributeChangedSignal("PlotDroneLevel"):Connect(onPlotChange)
				player:GetAttributeChangedSignal("Rebirths"):Connect(onPlotChange)
				player:GetAttributeChangedSignal("BossTrophies"):Connect(onPlotChange)
			end
			return
		end
	end
end

local function releasePlot(player)
	hookedPlotPlayers[player] = nil
	local slot = playerSlotMap[player]
	if not slot then return end
	if slot.Model then
		slot.Model:Destroy()
		slot.Model = nil
	end
	slot.Owner = nil
	slot.Drones = {}
	slot.VaultLabel = nil
	slot.StatsLabel = nil
	playerSlotMap[player] = nil

	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p.Parent and not playerSlotMap[p] and PlayerState.Get(p) then
			task.spawn(assignPlot, p)
			break
		end
	end
end

Players.PlayerAdded:Connect(function(p)
	task.spawn(assignPlot, p)
end)
Players.PlayerRemoving:Connect(releasePlot)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(assignPlot, p)
end

-- Batched 20Hz BulkMoveTo Sputnik Drone orbiting (visibly reacts to Alien Signal Jammer & Clear-Sky Surge!)
local orbitTime = 0
local droneStepAccum = 0
local JAMMED_COLOR = Color3.fromRGB(255, 110, 45)
local SURGE_COLOR = Color3.fromRGB(70, 255, 155)
RunService.Heartbeat:Connect(function(dt)
	local jammed = workspace:GetAttribute("AlienJammerActive") == true
	local surge = workspace:GetAttribute("ClearSkyTelemetryActive") == true
	local speedMult = jammed and 0.25 or (surge and 1.85 or 1.0)
	orbitTime += dt * 1.4 * speedMult
	droneStepAccum += dt
	if droneStepAccum < 0.05 then return end
	droneStepAccum = 0

	local parts = {}
	local cframes = {}
	for _, slot in ipairs(plotSlots) do
		if slot.Owner and #slot.Drones > 0 then
			local cx = slot.TowerPos.X
			local cz = slot.TowerPos.Z
			for _, d in ipairs(slot.Drones) do
				if d.Body and d.Body.Parent then
					local a = orbitTime + d.AngleOffset
					local bob = math.sin(orbitTime * 2.2 + d.AngleOffset) * (jammed and 0.25 or 0.65)
					local pos = Vector3.new(
						cx + math.cos(a) * d.Radius,
						d.BaseY + bob,
						cz + math.sin(a) * d.Radius
					)
					local cf = CFrame.new(pos) * CFrame.Angles(0, -a, 0)
					table.insert(parts, d.Body)
					table.insert(cframes, cf)
					if d.Glow and d.Glow.Parent then
						local targetColor = jammed and JAMMED_COLOR or (surge and SURGE_COLOR or d.NormalColor)
						if d.Glow.Color ~= targetColor then
							d.Glow.Color = targetColor
						end
						table.insert(parts, d.Glow)
						table.insert(cframes, cf * CFrame.Angles(0, orbitTime * 2, 0))
					end
				end
			end
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

-- Passive Bay Vault production loop (runs for ALL players — NEVER shrinks stored cash during events!)
task.spawn(function()
	local tickCount = 0
	while true do
		task.wait(1.0)
		tickCount += 1
		for _, player in ipairs(Players:GetPlayers()) do
			local profile = PlayerState.Get(player)
			if profile then
				local slot = playerSlotMap[player]
				local rate = PlayerState.GetPlotCashPerSec(player)
				local baseRate = PlayerState.GetBasePlotCashPerSec(player)
				if rate > 0 then
					local maxVault = math.max(5000, math.max(rate, baseRate) * 600)
					local curVault = profile.PlotVaultCash or 0
					if curVault < maxVault then
						profile.PlotVaultCash = math.min(maxVault, curVault + rate)
					end
					player:SetAttribute("PlotVaultCash", math.floor(profile.PlotVaultCash))
					if slot and slot.VaultLabel and slot.VaultLabel.Parent then
						slot.VaultLabel.Text = formatMoney(profile.PlotVaultCash)
					end
					if slot and tickCount % 4 == 0 then
						VisualFX:FireClient(player, "MineSparks", {
							Position = slot.TowerPos + Vector3.new(0, 4.5, 0),
							Color = Color3.fromRGB(95, 255, 145),
							Sfx = "BaySparkle",
						})
					end
				elseif slot and slot.VaultLabel and slot.VaultLabel.Parent then
					slot.VaultLabel.Text = "$0 (Buy Dropper!)"
				end

				-- Keep physical Bay SignPost synced live during Alien Jammer & 2x Telemetry Surge!
				if slot and slot.StatsLabel and slot.StatsLabel.Parent then
					local sellMult = PlayerState.GetPlotSellMult(player)
					local newStats = string.format("V.S.A. Bay • %s/s • %.2fx Sell", formatMoney(rate), sellMult)
					if slot.StatsLabel.Text ~= newStats then
						slot.StatsLabel.Text = newStats
					end
				end
			end
		end
	end
end)

-- Step or drive onto your green Vault Pad to collect passive Cash!
task.spawn(function()
	while true do
		task.wait(0.4)
		for _, slot in ipairs(plotSlots) do
			local player = slot.Owner
			if player and player.Parent then
				local profile = PlayerState.Get(player)
				if profile and (profile.PlotVaultCash or 0) >= 1 then
					local char = player.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					if hrp then
						local d = Vector3.new(hrp.Position.X - slot.VaultPos.X, 0, hrp.Position.Z - slot.VaultPos.Z).Magnitude
						if d <= 9.5 then
							local amt = math.floor(profile.PlotVaultCash)
							profile.PlotVaultCash = 0
							PlayerState.AddCredits(player, amt, slot.VaultPos + Vector3.new(0, 3.5, 0), "V.S.A. Bay Vault!", true)
							if slot.VaultLabel and slot.VaultLabel.Parent then
								slot.VaultLabel.Text = "$0"
							end
							VisualFX:FireClient(player, "MeteorBurst", {
								Position = slot.VaultPos + Vector3.new(0, 2, 0),
								Color = Color3.fromRGB(70, 240, 120),
								Size = 9,
								Sfx = "VaultCollect",
							})
						end
					end
				end
			end
		end
	end
end)
