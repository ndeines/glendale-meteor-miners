-- PlayerDataManager.server.lua (ServerScriptService/PlayerDataManager)
-- Sets up leaderstats (Cash $, Rebirths, Meteors), safe DataStore saving (never wipes on load error!),
-- sequential Plot upgrades, Drone prerequisite guard, comma-formatted toasts, HQ Sell Pad,
-- and smart HQ Teleport (brings your vehicle with you so you keep +25% Drive-In bonus!).

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PlayerState = require(ServerScriptService:WaitForChild("PlayerState"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ShopAction = Remotes:WaitForChild("ShopAction")
local VisualFX = Remotes:WaitForChild("VisualFX")

local DATA_STORE_NAME = "GlendaleMeteorMiners_v3"
local dataStore = nil
pcall(function()
	dataStore = DataStoreService:GetDataStore(DATA_STORE_NAME)
end)

local formatCash = PlayerState.FormatCash

-- Returns (loadSucceeded, savedTableOrNil)
local function loadSavedData(player)
	if not dataStore then
		-- Studio without API Services enabled: treat as local session (allowed cleanly)
		return true, nil
	end
	local ok, result = pcall(function()
		return dataStore:GetAsync("Player_" .. tostring(player.UserId))
	end)
	if not ok then
		warn("[PlayerDataManager] DataStore load failed for " .. player.Name .. ": " .. tostring(result))
		return false, nil
	end
	if type(result) == "table" then
		return true, result
	end
	return true, nil
end

local function savePlayerData(player)
	if not dataStore then return end
	local data = PlayerState.Serialize(player)
	if not data then return end
	pcall(function()
		dataStore:SetAsync("Player_" .. tostring(player.UserId), data)
	end)
end

local lastOwnedEquipTime = {}
local lastTeleportTime = {}

local function applyCharacterStats(player, character)
	local hum = character:WaitForChild("Humanoid", 10)
	if hum then
		hum.MaxHealth = 100
		hum.Health = 100
		hum.WalkSpeed = PlayerState.GetWalkSpeed(player)
		hum.JumpPower = 54
	end
end

local function onPlayerAdded(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	ls.Parent = player

	local cashVal = Instance.new("IntValue")
	cashVal.Name = "Cash"
	cashVal.Value = GameConfig.StartingCash
	cashVal.Parent = ls

	local flightsVal = Instance.new("IntValue")
	flightsVal.Name = "Flights"
	flightsVal.Value = 0
	flightsVal.Parent = ls

	local starOreVal = Instance.new("IntValue")
	starOreVal.Name = "StarOre"
	starOreVal.Value = 0
	starOreVal.Parent = ls

	local loadOk, saved = loadSavedData(player)
	-- Guard against player disconnecting while GetAsync yielded!
	if not player.Parent then return end

	PlayerState.InitProfile(player, saved, not loadOk)
	if not loadOk then
		task.delay(2.5, function()
			if player.Parent then
				ShopAction:FireClient(player, "Toast", "Warning: Could not reach Roblox Saves — your old save is protected and won't be overwritten!")
			end
		end)
	end

	player.CharacterAdded:Connect(function(character)
		applyCharacterStats(player, character)
	end)
	-- Apply immediately if character already spawned while GetAsync yielded!
	if player.Character then
		task.spawn(applyCharacterStats, player, player.Character)
	end
end

local function onPlayerRemoving(player)
	lastOwnedEquipTime[player] = nil
	lastTeleportTime[player] = nil
	savePlayerData(player)
	PlayerState.Remove(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, p)
end

game:BindToClose(function()
	for _, p in ipairs(Players:GetPlayers()) do
		savePlayerData(p)
	end
end)

-- HQ Sell Pad proximity monitor (works cleanly on foot AND driving huge trucks straight over it!)
task.spawn(function()
	local mapFolder = workspace:WaitForChild("GlendaleMap", 15)
	local hqFolder = mapFolder and mapFolder:WaitForChild("BrandBlvdHQ", 15)
	local sellPad = hqFolder and hqFolder:WaitForChild("SellPad", 15)
	local sellCenter = sellPad and sellPad.Position or Vector3.new(64, 1, 22)

	while true do
		task.wait(0.35)
		for _, player in ipairs(Players:GetPlayers()) do
			local profile = PlayerState.Get(player)
			if profile and profile.MeteorPieces > 0 then
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				if hrp then
					local flatDist = Vector3.new(hrp.Position.X - sellCenter.X, 0, hrp.Position.Z - sellCenter.Z).Magnitude
					if flatDist <= 22 then
						PlayerState.SellAllCargo(player, hrp.Position + Vector3.new(0, 3, 0))
					end
				end
			end
		end
	end
end)

ShopAction.OnServerEvent:Connect(function(player, action, itemId)
	local profile = PlayerState.Get(player)
	if not profile then return end

	if action == "BuyBackpack" then
		local nextLevel = tonumber(itemId)
		local bp = nextLevel and GameConfig.Backpacks[nextLevel]
		if not bp then return end
		if profile.BackpackLevel >= nextLevel then
			ShopAction:FireClient(player, "Toast", "Already own a bigger or equal Backpack!")
			return
		end
		if profile.Cash < bp.Cost then
			ShopAction:FireClient(player, "Toast", "Need " .. formatCash(bp.Cost - profile.Cash) .. " more!")
			return
		end
		profile.Cash -= bp.Cost
		profile.BackpackLevel = nextLevel
		PlayerState.SyncAttributes(player)
		ShopAction:FireClient(player, "Toast", "Equipped " .. bp.Name .. " (Holds " .. tostring(bp.Capacity) .. " pieces)!")

	elseif action == "BuyDrill" then
		local nextLevel = tonumber(itemId)
		local drill = nextLevel and GameConfig.Drills[nextLevel]
		if not drill then return end
		if profile.DrillLevel >= nextLevel then
			ShopAction:FireClient(player, "Toast", "Already unlocked a better or equal Drill!")
			return
		end
		if profile.Cash < drill.Cost then
			ShopAction:FireClient(player, "Toast", "Need " .. formatCash(drill.Cost - profile.Cash) .. " more!")
			return
		end
		profile.Cash -= drill.Cost
		profile.DrillLevel = nextLevel
		PlayerState.SyncAttributes(player)
		ShopAction:FireClient(player, "Toast", "Upgraded to " .. drill.Name .. " (" .. tostring(drill.YieldMult) .. "x Yield)!")

	elseif action == "BuyBlaster" then
		local nextLevel = tonumber(itemId)
		local blaster = nextLevel and GameConfig.Blasters[nextLevel]
		if not blaster then return end
		if profile.BlasterLevel >= nextLevel then
			ShopAction:FireClient(player, "Toast", "Already unlocked a better or equal Blaster!")
			return
		end
		if profile.Cash < blaster.Cost then
			ShopAction:FireClient(player, "Toast", "Need " .. formatCash(blaster.Cost - profile.Cash) .. " more!")
			return
		end
		profile.Cash -= blaster.Cost
		profile.BlasterLevel = nextLevel
		PlayerState.SyncAttributes(player)
		ShopAction:FireClient(player, "Toast", "Upgraded to " .. blaster.Name .. " (Monsters & Bosses)!")

	elseif action == "BuyLeash" then
		local nextLevel = tonumber(itemId)
		local leash = nextLevel and GameConfig.Leashes[nextLevel]
		if not leash then return end
		if profile.LeashLevel >= nextLevel then
			ShopAction:FireClient(player, "Toast", "Already unlocked this or a better Leash!")
			return
		end
		if profile.Cash < leash.Cost then
			ShopAction:FireClient(player, "Toast", "Need " .. formatCash(leash.Cost - profile.Cash) .. " more!")
			return
		end
		profile.Cash -= leash.Cost
		profile.LeashLevel = nextLevel
		PlayerState.SyncAttributes(player)
		ShopAction:FireClient(player, "Toast", "Unlocked " .. leash.Name .. " (Up to " .. tostring(leash.MaxDogs) .. " Astro-Pups)!")

	elseif action == "BuyOrEquipVehicle" then
		local vId = tonumber(itemId)
		local vCfg = vId and GameConfig.Vehicles[vId]
		if not vCfg then return end

		if profile.OwnedVehicles[vId] then
			local now = os.clock()
			if lastOwnedEquipTime[player] and (now - lastOwnedEquipTime[player]) < 1.5 then
				return
			end
			lastOwnedEquipTime[player] = now
			profile.EquippedVehicle = vId
			PlayerState.SyncAttributes(player)
			ShopAction:FireClient(player, "Toast", "Spawning " .. vCfg.Name .. "!")
			player:SetAttribute("RequestSpawnVehicle", now)
		else
			if profile.Cash < vCfg.Cost then
				ShopAction:FireClient(player, "Toast", "Need " .. formatCash(vCfg.Cost - profile.Cash) .. " more!")
				return
			end
			profile.Cash -= vCfg.Cost
			profile.OwnedVehicles[vId] = true
			profile.EquippedVehicle = vId
			PlayerState.SyncAttributes(player)
			ShopAction:FireClient(player, "Toast", "Unlocked " .. vCfg.Name .. " (+" .. tostring(vCfg.StorageCapacity) .. " cargo, " .. tostring(vCfg.YieldMult) .. "x scoop)!")
			player:SetAttribute("RequestSpawnVehicle", os.clock())
		end

	elseif action == "BuyPlotDropper" then
		-- Strict sequential upgrade check (prevents remote skip exploit!)
		local expectedNext = profile.PlotDropperLevel + 1
		local cfg = GameConfig.PlotDroppers[expectedNext]
		if not cfg then
			ShopAction:FireClient(player, "Toast", "Auto-Dropper is already maxed out!")
			return
		end
		if profile.Cash < cfg.Cost then
			ShopAction:FireClient(player, "Toast", "Need " .. formatCash(cfg.Cost - profile.Cash) .. " more!")
			return
		end
		profile.Cash -= cfg.Cost
		profile.PlotDropperLevel = expectedNext
		PlayerState.SyncAttributes(player)
		ShopAction:FireClient(player, "Toast", "V.S.A. Bay upgraded to " .. cfg.Name .. " (" .. formatCash(PlayerState.GetPlotCashPerSec(player)) .. "/sec)!")

	elseif action == "BuyPlotSell" then
		local expectedNext = profile.PlotSellLevel + 1
		local cfg = GameConfig.PlotSellMults[expectedNext]
		if not cfg then
			ShopAction:FireClient(player, "Toast", "Launch Bay Sell Multiplier is already maxed out!")
			return
		end
		if profile.Cash < cfg.Cost then
			ShopAction:FireClient(player, "Toast", "Need " .. formatCash(cfg.Cost - profile.Cash) .. " more!")
			return
		end
		profile.Cash -= cfg.Cost
		profile.PlotSellLevel = expectedNext
		PlayerState.SyncAttributes(player)
		ShopAction:FireClient(player, "Toast", "Launch Bay Sell Multiplier upgraded to " .. string.format("%.2fx", cfg.Mult) .. "!")

	elseif action == "BuyPlotDrone" then
		if profile.PlotDropperLevel <= 0 then
			ShopAction:FireClient(player, "Toast", "Build Auto-Dropper LV 1 first so your Sputnik Drones have Vault Cash to boost!")
			return
		end
		local expectedNext = profile.PlotDroneLevel + 1
		local cfg = GameConfig.PlotDrones[expectedNext]
		if not cfg then
			ShopAction:FireClient(player, "Toast", "Sputnik Drones are already maxed out!")
			return
		end
		if profile.Cash < cfg.Cost then
			ShopAction:FireClient(player, "Toast", "Need " .. formatCash(cfg.Cost - profile.Cash) .. " more!")
			return
		end
		profile.Cash -= cfg.Cost
		profile.PlotDroneLevel = expectedNext
		PlayerState.SyncAttributes(player)
		ShopAction:FireClient(player, "Toast", "Launched " .. cfg.Name .. " on your V.S.A. Mission Control Bay!")

	elseif action == "CollectPlotVault" then
		local amt = math.floor(profile.PlotVaultCash or 0)
		if amt <= 0 then
			ShopAction:FireClient(player, "Toast", "Your Bay Vault is empty — upgrade Auto-Dropper to mint passive Cash!")
			return
		end
		profile.PlotVaultCash = 0
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local pos = hrp and (hrp.Position + Vector3.new(0, 3, 0)) or Vector3.new(0, 6, 40)
		PlayerState.AddCredits(player, amt, pos, "V.S.A. Bay Vault!", true)
		ShopAction:FireClient(player, "Toast", "Collected " .. formatCash(amt) .. " from your V.S.A. Bay Vault!")

	elseif action == "PerformRebirth" then
		local prevRebirths = profile.Rebirths
		local ok, msg = PlayerState.PerformRebirth(player)
		if not ok then
			ShopAction:FireClient(player, "Toast", msg)
			return
		end
		if prevRebirths < 1 then
			player:SetAttribute("RequestReturnDogs", os.clock())
		end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			VisualFX:FireClient(player, "MeteorBurst", {
				Position = hrp.Position + Vector3.new(0, 4, 0),
				Color = Color3.fromRGB(255, 220, 75),
				Size = 26,
				Sfx = "Rebirth",
			})
		end
		-- Broadcast the Apollo-Glendale Rocket Blast-Off Spectacle to ALL players on Brand Blvd HQ!
		VisualFX:FireAllClients("RocketLaunch", {
			LauncherName = player.Name,
			FlightRank = profile.Rebirths,
			Position = Vector3.new(0, 0.5, 40),
		})
		task.delay(4.2, function()
			if player and player.Parent == Players then
				ShopAction:FireClient(player, "Toast", msg)
			end
		end)

	elseif action == "ReturnDogs" then
		player:SetAttribute("RequestReturnDogs", os.clock())

	elseif action == "TeleportHQ" then
		local now = os.clock()
		if lastTeleportTime[player] and (now - lastTeleportTime[player]) < 1.5 then
			return
		end
		lastTeleportTime[player] = now

		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		-- Smart Teleport: if driving your own vehicle, bring the vehicle to HQ Plaza so you keep +25% Aerospace Bonus!
		if hum and hum.SeatPart and profile.ActiveVehicle and profile.ActiveVehicle.Parent and hum.SeatPart:IsDescendantOf(profile.ActiveVehicle) then
			local vCfg = GameConfig.Vehicles[profile.EquippedVehicle]
			local s = vCfg and vCfg.Scale or 1.2
			local targetCF = CFrame.new(10 + math.random(-6, 6), 2.8 * s + 2.5, 42 + math.random(-8, 8)) * CFrame.Angles(0, math.rad(-90), 0)
			profile.ActiveVehicle:PivotTo(targetCF)
			local ch = profile.ActiveVehicle.PrimaryPart
			if ch then
				ch.AssemblyLinearVelocity = Vector3.zero
				ch.AssemblyAngularVelocity = Vector3.zero
			end
			ShopAction:FireClient(player, "Toast", "Teleported your Rover to V.S.A. HQ — roll onto the Launch Bay (+25% bonus)!")
		else
			if hum and hum.SeatPart then
				hum.Sit = false
				task.wait(0.08)
			end
			if hrp then
				hrp.CFrame = CFrame.new(math.random(12, 34), 6, 36 + math.random(-10, 10))
				ShopAction:FireClient(player, "Toast", "Teleported to V.S.A. Brand Blvd HQ! Step onto the Launch Bay to sell!")
			end
		end
	end
end)
