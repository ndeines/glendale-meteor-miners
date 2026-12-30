-- SummitLandmarkManager.server.lua (ServerScriptService/SummitLandmarkManager)
-- GMM-05: Interactive V.S.A. Field Terminals at the 4 Verdugo Mountain Landmarks!
-- Rewards exploration up the Verdugo Motorway with discovery grants, Explorer-9 comms,
-- Astro-Pup Pit-Stop buffs, and a 4/4 Verdugo Explorer completion bonus while
-- enforcing server cooldowns so the calibrated 25-min Flight 1 pacing stays intact!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PlayerState = require(ServerScriptService:WaitForChild("PlayerState"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ShopAction = Remotes:WaitForChild("ShopAction")
local VisualFX = Remotes:WaitForChild("VisualFX")
local NPCDialogue = Remotes:WaitForChild("NPCDialogue")

local terminalsFolder = Instance.new("Folder")
terminalsFolder.Name = "VSASummitTerminals"
terminalsFolder.Parent = workspace

local LANDMARKS = {
	{
		Id = "Observatory",
		Name = "V.S.A. Observatory Peak",
		ActionText = "Scan Star-Field",
		ObjectText = "🔭 Observatory Telescope Console",
		Pos = Vector3.new(-16, 72.8, -826),
		Color = Color3.fromRGB(55, 230, 220),
		BaseReward = 450,
		DiscoveryBonus = 300,
		Cooldown = 240,
		Comms = {
			Name = "V.S.A. Observatory Array",
			Role = "Mount Verdugo Deep-Space Dome",
			Badge = "🔭",
			Accent = Color3.fromRGB(55, 230, 220),
			Message = "Deep-space scan complete! High-energy Tier-6 Verdugo Rift Cores detected along the Summit Plateau — try the Sky-Jump Ramp east of here!",
		},
	},
	{
		Id = "Crater",
		Name = "Starfall Crater Sanctuary",
		ActionText = "Download Explorer-9 Data",
		ObjectText = "🛸 Explorer-9 Space Probe (1964)",
		Pos = Vector3.new(-440, 72.6, -824),
		Color = Color3.fromRGB(245, 95, 240),
		BaseReward = 550,
		DiscoveryBonus = 350,
		Cooldown = 240,
		Comms = {
			Name = "EXPLORER-9 PROBE (1964)",
			Role = "Recovered V.S.A. Telemetry Capsule",
			Badge = "📡",
			Accent = Color3.fromRGB(245, 95, 240),
			Message = "BEEP... BEEP... Ancient cosmic telemetry transmitted to Brand Blvd HQ! Research grant deposited to your V.S.A. account!",
		},
	},
	{
		Id = "Tongva",
		Name = "Tongva Radio Peak",
		ActionText = "Calibrate Relay Dish",
		ObjectText = "📻 Verdugo Radio Relay Station",
		Pos = Vector3.new(435, 72.5, -818),
		Color = Color3.fromRGB(255, 165, 55),
		BaseReward = 400,
		DiscoveryBonus = 300,
		Cooldown = 240,
		GrantSprint = true,
		Comms = {
			Name = "Tongva Peak Fire Lookout",
			Role = "Verdugo Mountain Relay Tower",
			Badge = "📻",
			Accent = Color3.fromRGB(255, 165, 55),
			Message = "Relay dish locked onto Nibley Park & Brand Blvd HQ! Signal boost active — enjoy a crisp mountain sprint back down the motorway!",
		},
	},
	{
		Id = "RangerCamp",
		Name = "Mid-Ridge Ranger Camp",
		ActionText = "V.S.A. Trail Pit-Stop",
		ObjectText = "🏕️ Mid-Ridge Astro-Pup Station",
		Pos = Vector3.new(171, 34.3, -453),
		Color = Color3.fromRGB(115, 240, 145),
		BaseReward = 200,
		DiscoveryBonus = 200,
		Cooldown = 180,
		GrantPupBuff = true,
		Comms = {
			Name = "Mid-Ridge Trailhead Camp",
			Role = "Verdugo Motorway Crossroads",
			Badge = "🏕️",
			Accent = Color3.fromRGB(115, 240, 145),
			Message = "Pit-stop complete! Grabbed Astro-Pup treats (+20% Happy Pup HQ Sell Bonus active for 90s!). Head north up the switchbacks to reach all 3 summit peaks!",
		},
	},
}

-- Per-player cooldowns & session discovery sets (cleaned up cleanly on PlayerRemoving!)
local playerCooldowns = {}
local playerDiscovered = {}
local playerExplorerAwarded = {}

Players.PlayerRemoving:Connect(function(player)
	playerCooldowns[player] = nil
	playerDiscovered[player] = nil
	playerExplorerAwarded[player] = nil
end)

local function formatMoney(n)
	local s = tostring(math.floor(n or 0))
	return "$" .. s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end

local function makeTerminalPart(model, name, size, color, material, shape, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = cf
	p.Parent = model
	return p
end

for _, lm in ipairs(LANDMARKS) do
	local model = Instance.new("Model")
	model.Name = "Terminal_" .. lm.Id

	-- Sleek Googie V.S.A. Field Telemetry Pedestal (3 non-colliding, shadow-free parts!)
	local pedestal = makeTerminalPart(
		model,
		"Pedestal",
		Vector3.new(3.2, 4.2, 2.6),
		Color3.fromRGB(232, 236, 242),
		Enum.Material.Metal,
		nil,
		CFrame.new(lm.Pos + Vector3.new(0, 2.1, 0))
	)
	makeTerminalPart(
		model,
		"ScreenGlow",
		Vector3.new(2.4, 1.8, 0.3),
		lm.Color,
		Enum.Material.Neon,
		nil,
		CFrame.new(lm.Pos + Vector3.new(0, 3.3, 1.35))
	)
	makeTerminalPart(
		model,
		"BeaconTop",
		Vector3.new(1.4, 1.4, 1.4),
		lm.Color,
		Enum.Material.Neon,
		Enum.PartType.Ball,
		CFrame.new(lm.Pos + Vector3.new(0, 5.2, 0))
	)

	-- Crisp floating BillboardGui so players spot the interactive terminal immediately
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 195, 0, 36)
	bb.StudsOffset = Vector3.new(0, 4.8, 0)
	bb.MaxDistance = 95
	bb.Parent = pedestal

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = lm.ObjectText
	lbl.TextColor3 = lm.Color
	lbl.TextStrokeTransparency = 0.15
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.Parent = bb

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = lm.ActionText
	prompt.ObjectText = lm.Name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = pedestal

	model.PrimaryPart = pedestal
	model.Parent = terminalsFolder

	prompt.Triggered:Connect(function(player)
		local profile = PlayerState.Get(player)
		if not profile then return end

		-- Range validation (anti-exploit)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp or (hrp.Position - pedestal.Position).Magnitude > 24 then
			return
		end

		local cds = playerCooldowns[player]
		if not cds then
			cds = {}
			playerCooldowns[player] = cds
		end

		local now = os.clock()
		local readyAt = cds[lm.Id] or 0
		if now < readyAt then
			local remain = math.ceil(readyAt - now)
			ShopAction:FireClient(
				player,
				"Toast",
				"📡 " .. lm.Name .. " recharging telemetry (" .. tostring(remain) .. "s remaining)!"
			)
			return
		end
		cds[lm.Id] = now + lm.Cooldown

		local disc = playerDiscovered[player]
		if not disc then
			disc = {}
			playerDiscovered[player] = disc
		end
		local firstDiscovery = not disc[lm.Id]
		disc[lm.Id] = true

		local cashMult = GameConfig.GetRebirthCashMult(profile.Rebirths)
		local reward = math.floor(lm.BaseReward * cashMult)
		if firstDiscovery then
			reward += math.floor(lm.DiscoveryBonus * cashMult)
		end

		PlayerState.AddCredits(
			player,
			reward,
			pedestal.Position + Vector3.new(0, 3, 0),
			firstDiscovery and ("Discovered " .. lm.Name .. "!") or (lm.Name .. " Grant!"),
			true
		)

		VisualFX:FireClient(player, "MeteorBurst", {
			Position = pedestal.Position + Vector3.new(0, 3, 0),
			Color = lm.Color,
			Size = 14,
			Sfx = "SellPad",
			HasBonus = firstDiscovery,
		})

		if lm.GrantPupBuff then
			PlayerState.GrantHappyPupBuff(player)
		end

		if lm.GrantSprint then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				local baseSpeed = PlayerState.GetWalkSpeed(player)
				hum.WalkSpeed = math.max(hum.WalkSpeed, math.floor(baseSpeed * 1.25))
				task.delay(30, function()
					if hum and hum.Parent and player.Parent then
						hum.WalkSpeed = PlayerState.GetWalkSpeed(player)
					end
				end)
			end
		end

		-- Check 4/4 Verdugo Explorer completion bonus!
		local foundCount = 0
		for _ in pairs(disc) do
			foundCount += 1
		end
		if foundCount >= #LANDMARKS and not playerExplorerAwarded[player] then
			playerExplorerAwarded[player] = true
			local bonus = math.floor(1500 * cashMult)
			PlayerState.AddCredits(player, bonus, pedestal.Position + Vector3.new(0, 6, 0), "VERDUGO EXPLORER (4/4)!", true)
			ShopAction:FireClient(
				player,
				"Toast",
				"🏔️ VERDUGO EXPLORER COMPLETE (4/4 Landmarks)! Bonus " .. formatMoney(bonus) .. " awarded!"
			)
		else
			local prefix = firstDiscovery and ("🗺️ DISCOVERED " .. lm.Name .. "! (" .. tostring(foundCount) .. "/" .. tostring(#LANDMARKS) .. ") ") or ("📡 " .. lm.Name .. " ")
			ShopAction:FireClient(player, "Toast", prefix .. "+" .. formatMoney(reward) .. " Research Grant!")
		end

		-- Send V.S.A. Comms transmission on first discovery!
		if firstDiscovery and lm.Comms then
			NPCDialogue:FireClient(player, lm.Comms)
		end
	end)
end
