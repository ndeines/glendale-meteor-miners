-- PlotManager.server.lua (ServerScriptService/PlotManager)
-- Manages 6 performance-safe Personal HQ Refinery Plots around Brand Blvd HQ!
-- Zero loose physics conveyor parts — uses evolving anchored refinery towers,
-- a glowing Vault Collector Pad, a blue Plot Upgrade Pad, and 1-3 CFrame-orbiting drones.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PlayerState = require(ServerScriptService:WaitForChild("PlayerState"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local VisualFX = Remotes:WaitForChild("VisualFX")

local DEFAULT_PLOT_CENTERS = {
	Vector3.new(-76, 0.5, 94),
	Vector3.new(-30, 0.5, 94),
	Vector3.new(30, 0.5, 94),
	Vector3.new(76, 0.5, 94),
	Vector3.new(-128, 0.5, 36),
	Vector3.new(128, 0.5, 36),
}

local plotsFolder = Instance.new("Folder")
plotsFolder.Name = "ActiveRefineryPlots"
plotsFolder.Parent = workspace

-- Resolve plot centers from the map if built, otherwise use fallback coordinates
local plotSlots = {}
do
	local mapFolder = workspace:WaitForChild("GlendaleMap", 10)
	local hqFolder = mapFolder and mapFolder:FindFirstChild("BrandBlvdHQ")
	local refFolder = hqFolder and hqFolder:FindFirstChild("RefineryPlots")
	for i = 1, 6 do
		local basePart = refFolder and refFolder:FindFirstChild("Plot_" .. tostring(i))
		local center = basePart and Vector3.new(basePart.Position.X, 0.55, basePart.Position.Z) or DEFAULT_PLOT_CENTERS[i]
		plotSlots[i] = {
			Index = i,
			Center = center,
			Owner = nil,
			Model = nil,
			VaultLabel = nil,
			StatsLabel = nil,
			VaultPos = center + Vector3.new(-9, 0.8, 7),
			Drones = {},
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
	bb.MaxDistance = 120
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
	local dropLv = profile.PlotDropperLevel or 0
	local sellLv = profile.PlotSellLevel or 0
	local droneLv = profile.PlotDroneLevel or 0
	local rebirths = profile.Rebirths or 0

	local model = Instance.new("Model")
	model.Name = "RefineryPlot_" .. tostring(slot.Index)
	model.Parent = plotsFolder
	slot.Model = model

	-- Color theme escalates with dropper tier
	local accentColor = Color3.fromRGB(70, 205, 255)
	if dropLv >= 8 then
		accentColor = Color3.fromRGB(255, 215, 65)
	elseif dropLv >= 5 then
		accentColor = Color3.fromRGB(210, 95, 255)
	elseif dropLv >= 3 then
		accentColor = Color3.fromRGB(85, 245, 145)
	end

	-- Owner Signpost at back-center of plot
	local signPost = makeAnchoredPart(
		"SignPost",
		Vector3.new(1.1, 8.5, 1.1),
		CFrame.new(c + Vector3.new(0, 4.25, -11.5)),
		Color3.fromRGB(52, 60, 76),
		Enum.Material.Metal,
		Enum.PartType.Block,
		model,
		true
	)
	local prefix = rebirths > 0 and ("[R" .. tostring(rebirths) .. "] ") or ""
	local rate = PlayerState.GetPlotCashPerSec(player)
	local sellMult = PlayerState.GetPlotSellMult(player)
	local _, statsLbl = makeBillboard(
		signPost,
		Vector3.new(0, 6.2, 0),
		UDim2.new(0, 225, 0, 56),
		prefix .. player.Name .. "'s Refinery",
		accentColor,
		formatMoney(rate) .. "/sec  |  " .. string.format("%.2fx", sellMult) .. " HQ Sell",
		Color3.fromRGB(160, 255, 185)
	)
	slot.StatsLabel = statsLbl

	-- Central Refinery Extractor Tower (scales visibly from Lv 0 pad up to Lv 10 Cosmic Spire!)
	local towerBase = makeAnchoredPart(
		"RefineryPedestal",
		Vector3.new(10, 1.4, 10),
		CFrame.new(c + Vector3.new(0, 0.7, -2)),
		Color3.fromRGB(48, 56, 72),
		Enum.Material.Metal,
		Enum.PartType.Block,
		model,
		true
	)

	if dropLv == 0 then
		-- Starter blueprint hologram ring inviting player to build!
		makeAnchoredPart(
			"BlueprintCore",
			Vector3.new(4.2, 0.6, 4.2),
			CFrame.new(c + Vector3.new(0, 1.7, -2)),
			Color3.fromRGB(65, 195, 255),
			Enum.Material.Neon,
			Enum.PartType.Block,
			model,
			false
		)
	else
		local towerHeight = 4.5 + dropLv * 1.45
		makeAnchoredPart(
			"ExtractorColumn",
			Vector3.new(4.8, towerHeight, 4.8),
			CFrame.new(c + Vector3.new(0, 1.4 + towerHeight * 0.5, -2)),
			Color3.fromRGB(36, 44, 62),
			Enum.Material.Metal,
			Enum.PartType.Block,
			model,
			true
		)
		local coreHeight = towerHeight * 0.78
		local corePart = makeAnchoredPart(
			"EnergyCore",
			Vector3.new(2.6, coreHeight, 5.2),
			CFrame.new(c + Vector3.new(0, 1.6 + coreHeight * 0.5, -2)),
			accentColor,
			Enum.Material.Neon,
			Enum.PartType.Block,
			model,
			false
		)
		local light = Instance.new("PointLight")
		light.Color = accentColor
		light.Range = 18
		light.Brightness = 1.6
		light.Parent = corePart

		-- Add glowing refinery rings based on Sell Multiplier level!
		local ringCount = math.min(4, math.ceil(sellLv / 2.5))
		for r = 1, ringCount do
			local ry = 2.5 + r * (towerHeight / (ringCount + 1))
			makeAnchoredPart(
				"SellRing_" .. tostring(r),
				Vector3.new(6.8, 0.55, 6.8),
				CFrame.new(c + Vector3.new(0, ry, -2)),
				Color3.fromRGB(255, 215, 70),
				Enum.Material.Neon,
				Enum.PartType.Block,
				model,
				false
			)
		end

		-- Crown crystal orb on Lv 6+ spires
		if dropLv >= 6 then
			makeAnchoredPart(
				"SpireCrown",
				Vector3.new(4.2, 4.2, 4.2),
				CFrame.new(c + Vector3.new(0, 3.8 + towerHeight, -2)),
				accentColor,
				Enum.Material.Neon,
				Enum.PartType.Ball,
				model,
				false
			)
		end
	end

	-- Glowing Green VAULT COLLECTOR PAD (step or drive on to collect passive Cash!)
	slot.VaultPos = c + Vector3.new(-8.5, 0.55, 8)
	local vaultPad = makeAnchoredPart(
		"VaultPad",
		Vector3.new(9.5, 0.7, 9.5),
		CFrame.new(slot.VaultPos),
		Color3.fromRGB(45, 225, 110),
		Enum.Material.Neon,
		Enum.PartType.Block,
		model,
		false
	)
	local _, vaultSub = makeBillboard(
		vaultPad,
		Vector3.new(0, 4.2, 0),
		UDim2.new(0, 175, 0, 50),
		"CASH VAULT",
		Color3.fromRGB(95, 255, 145),
		formatMoney(profile.PlotVaultCash or 0),
		Color3.fromRGB(255, 255, 255)
	)
	slot.VaultLabel = vaultSub

	-- Glowing Blue UPGRADE PAD (step on to open Shop directly to Plot tab!)
	local upgradePos = c + Vector3.new(8.5, 0.55, 8)
	local upgPad = makeAnchoredPart(
		"PlotUpgradePad",
		Vector3.new(9.5, 0.7, 9.5),
		CFrame.new(upgradePos),
		Color3.fromRGB(55, 175, 255),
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
		"UPGRADE PLOT",
		Color3.fromRGB(115, 225, 255),
		"Step to Open Menu",
		Color3.fromRGB(235, 248, 255)
	)

	-- Lightweight Anchored Orbiting Drones (2 parts per drone, animated cleanly in Heartbeat!)
	if droneLv > 0 then
		local dCfg = GameConfig.PlotDrones[droneLv]
		local count = dCfg and dCfg.DroneCount or 1
		local droneColor = droneLv >= 4 and Color3.fromRGB(255, 105, 240) or Color3.fromRGB(80, 235, 255)
		local orbitY = 9.5 + math.min(12, dropLv * 1.1)
		for i = 1, count do
			local body = makeAnchoredPart(
				"Drone_" .. tostring(i),
				Vector3.new(2.2, 1.0, 2.2),
				CFrame.new(c + Vector3.new(0, orbitY, -2)),
				Color3.fromRGB(240, 246, 255),
				Enum.Material.SmoothPlastic,
				Enum.PartType.Block,
				model,
				false
			)
			local glow = makeAnchoredPart(
				"DroneCore_" .. tostring(i),
				Vector3.new(1.3, 1.3, 1.3),
				body.CFrame,
				droneColor,
				Enum.Material.Neon,
				Enum.PartType.Ball,
				model,
				false
			)
			table.insert(slot.Drones, {
				Body = body,
				Glow = glow,
				AngleOffset = (i - 1) * (math.pi * 2 / count),
				Radius = 8.5,
				BaseY = orbitY,
			})
		end
	end
end

local function assignPlot(player)
	if playerSlotMap[player] then return end
	-- Wait briefly for PlayerState.InitProfile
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

			-- Rebuild plot visuals whenever Plot upgrades or Rebirths change
			local function onPlotChange()
				if slot.Owner == player then
					rebuildPlotVisuals(slot)
				end
			end
			player:GetAttributeChangedSignal("PlotDropperLevel"):Connect(onPlotChange)
			player:GetAttributeChangedSignal("PlotSellLevel"):Connect(onPlotChange)
			player:GetAttributeChangedSignal("PlotDroneLevel"):Connect(onPlotChange)
			player:GetAttributeChangedSignal("Rebirths"):Connect(onPlotChange)
			return
		end
	end
end

local function releasePlot(player)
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
end

Players.PlayerAdded:Connect(function(p)
	task.spawn(assignPlot, p)
end)
Players.PlayerRemoving:Connect(releasePlot)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(assignPlot, p)
end

-- Smooth single-loop drone orbit animation (zero physics overhead!)
local orbitTime = 0
RunService.Heartbeat:Connect(function(dt)
	orbitTime += dt * 1.4
	for _, slot in ipairs(plotSlots) do
		if slot.Owner and #slot.Drones > 0 then
			local cx = slot.Center.X
			local cz = slot.Center.Z - 2
			for _, d in ipairs(slot.Drones) do
				if d.Body and d.Body.Parent then
					local a = orbitTime + d.AngleOffset
					local bob = math.sin(orbitTime * 2.2 + d.AngleOffset) * 0.7
					local pos = Vector3.new(
						cx + math.cos(a) * d.Radius,
						d.BaseY + bob,
						cz + math.sin(a) * d.Radius
					)
					local cf = CFrame.new(pos) * CFrame.Angles(0, -a, 0)
					d.Body.CFrame = cf
					if d.Glow and d.Glow.Parent then
						d.Glow.CFrame = cf * CFrame.new(0, -0.5, 0)
					end
				end
			end
		end
	end
end)

-- Passive HQ Vault production loop (1s tick)
task.spawn(function()
	local tickCount = 0
	while true do
		task.wait(1.0)
		tickCount += 1
		for _, slot in ipairs(plotSlots) do
			local player = slot.Owner
			if player and player.Parent then
				local profile = PlayerState.Get(player)
				if profile then
					local rate = PlayerState.GetPlotCashPerSec(player)
					if rate > 0 then
						local maxVault = math.max(5000, rate * 600)
						profile.PlotVaultCash = math.min(maxVault, (profile.PlotVaultCash or 0) + rate)
						player:SetAttribute("PlotVaultCash", math.floor(profile.PlotVaultCash))
						if slot.VaultLabel and slot.VaultLabel.Parent then
							slot.VaultLabel.Text = formatMoney(profile.PlotVaultCash)
						end
						-- Subtle periodic sparkle pulse at the extractor every 4s
						if tickCount % 4 == 0 then
							VisualFX:FireClient(player, "MineSparks", {
								Position = slot.Center + Vector3.new(0, 4.5, -2),
								Color = Color3.fromRGB(95, 255, 145),
							})
						end
					elseif slot.VaultLabel and slot.VaultLabel.Parent then
						slot.VaultLabel.Text = "$0 (Buy Dropper!)"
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
							PlayerState.AddCredits(player, amt, slot.VaultPos + Vector3.new(0, 3.5, 0), "HQ Refinery Vault!", true)
							if slot.VaultLabel and slot.VaultLabel.Parent then
								slot.VaultLabel.Text = "$0"
							end
							VisualFX:FireAllClients("MeteorBurst", {
								Position = slot.VaultPos + Vector3.new(0, 2, 0),
								Color = Color3.fromRGB(70, 240, 120),
								Size = 9,
							})
						end
					end
				end
			end
		end
	end
end)
