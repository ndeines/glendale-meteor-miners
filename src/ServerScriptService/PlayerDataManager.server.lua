-- PlayerDataManager.server.lua (ServerScriptService/PlayerDataManager)
-- Sets up leaderstats (Cash $ & Meteors), safe DataStore saving, Shop purchases
-- (Vehicles, Backpacks, Drills, Blasters, Leashes), HQ Sell Pad, and HQ Teleport.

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

local function loadSavedData(player)
	if not dataStore then return nil end
	local ok, result = pcall(function()
		return dataStore:GetAsync("Player_" .. tostring(player.UserId))
	end)
	if ok and type(result) == "table" then
		return result
	end
	return nil
end

local function savePlayerData(player)
	if not dataStore then return end
	local data = PlayerState.Serialize(player)
	if not data then return end
	pcall(function()
		dataStore:SetAsync("Player_" .. tostring(player.UserId), data)
	end)
end

local function onPlayerAdded(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	ls.Parent = player

	local cashVal = Instance.new("IntValue")
	cashVal.Name = "Cash"
	cashVal.Value = GameConfig.StartingCash
	cashVal.Parent = ls

	local rebirthsVal = Instance.new("IntValue")
	rebirthsVal.Name = "Rebirths"
	rebirthsVal.Value = 0
	rebirthsVal.Parent = ls

	local meteorsVal = Instance.new("IntValue")
	meteorsVal.Name = "Meteors"
	meteorsVal.Value = 0
	meteorsVal.Parent = ls

	local saved = loadSavedData(player)
	local profile = PlayerState.InitProfile(player, saved)

	player.CharacterAdded:Connect(function(character)
		local hum = character:WaitForChild("Humanoid", 10)
		if hum then
			local p = PlayerState.Get(player) or profile
			hum.MaxHealth = 100
			hum.Health = 100
			hum.WalkSpeed = math.floor(20 * GameConfig.GetRebirthSpeedBonus(p and p.Rebirths or 0))
			hum.JumpPower = 54
		end
	end)
end

local function onPlayerRemoving(player)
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
			ShopAction:FireClient(player, "Toast", "Need $" .. tostring(bp.Cost - profile.Cash) .. " more!")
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
			ShopAction:FireClient(player, "Toast", "Need $" .. tostring(drill.Cost - profile.Cash) .. " more!")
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
			ShopAction:FireClient(player, "Toast", "Need $" .. tostring(blaster.Cost - profile.Cash) .. " more!")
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
			ShopAction:FireClient(player, "Toast", "Need $" .. tostring(leash.Cost - profile.Cash) .. " more!")
			return
		end
		profile.Cash -= leash.Cost
		profile.LeashLevel = nextLevel
		PlayerState.SyncAttributes(player)
		ShopAction:FireClient(player, "Toast", "Unlocked " .. leash.Name .. " (Up to " .. tostring(leash.MaxDogs) .. " dogs)!")

	elseif action == "BuyOrEquipVehicle" then
		local vId = tonumber(itemId)
		local vCfg = vId and GameConfig.Vehicles[vId]
		if not vCfg then return end

		if profile.OwnedVehicles[vId] then
			profile.EquippedVehicle = vId
			PlayerState.SyncAttributes(player)
			ShopAction:FireClient(player, "Toast", "Spawning " .. vCfg.Name .. "!")
			player:SetAttribute("RequestSpawnVehicle", os.clock())
		else
			if profile.Cash < vCfg.Cost then
				ShopAction:FireClient(player, "Toast", "Need $" .. tostring(vCfg.Cost - profile.Cash) .. " more!")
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
		local nextLevel = tonumber(itemId) or (profile.PlotDropperLevel + 1)
		local cfg = GameConfig.PlotDroppers[nextLevel]
		if not cfg then return end
		if profile.PlotDropperLevel >= nextLevel then
			ShopAction:FireClient(player, "Toast", "Already upgraded past this Auto-Dropper!")
			return
		end
		if profile.Cash < cfg.Cost then
			ShopAction:FireClient(player, "Toast", "Need $" .. tostring(cfg.Cost - profile.Cash) .. " more!")
			return
		end
		profile.Cash -= cfg.Cost
		profile.PlotDropperLevel = nextLevel
		PlayerState.SyncAttributes(player)
		ShopAction:FireClient(player, "Toast", "HQ Plot upgraded to " .. cfg.Name .. " ($" .. tostring(PlayerState.GetPlotCashPerSec(player)) .. "/sec)!")

	elseif action == "BuyPlotSell" then
		local nextLevel = tonumber(itemId) or (profile.PlotSellLevel + 1)
		local cfg = GameConfig.PlotSellMults[nextLevel]
		if not cfg then return end
		if profile.PlotSellLevel >= nextLevel then
			ShopAction:FireClient(player, "Toast", "Already upgraded past this Sell Multiplier!")
			return
		end
		if profile.Cash < cfg.Cost then
			ShopAction:FireClient(player, "Toast", "Need $" .. tostring(cfg.Cost - profile.Cash) .. " more!")
			return
		end
		profile.Cash -= cfg.Cost
		profile.PlotSellLevel = nextLevel
		PlayerState.SyncAttributes(player)
		ShopAction:FireClient(player, "Toast", "HQ Sell Multiplier upgraded to " .. string.format("%.2fx", cfg.Mult) .. "!")

	elseif action == "BuyPlotDrone" then
		local nextLevel = tonumber(itemId) or (profile.PlotDroneLevel + 1)
		local cfg = GameConfig.PlotDrones[nextLevel]
		if not cfg then return end
		if profile.PlotDroneLevel >= nextLevel then
			ShopAction:FireClient(player, "Toast", "Already upgraded past this Drone tier!")
			return
		end
		if profile.Cash < cfg.Cost then
			ShopAction:FireClient(player, "Toast", "Need $" .. tostring(cfg.Cost - profile.Cash) .. " more!")
			return
		end
		profile.Cash -= cfg.Cost
		profile.PlotDroneLevel = nextLevel
		PlayerState.SyncAttributes(player)
		ShopAction:FireClient(player, "Toast", "Launched " .. cfg.Name .. " on your HQ Refinery Plot!")

	elseif action == "CollectPlotVault" then
		local amt = math.floor(profile.PlotVaultCash or 0)
		if amt <= 0 then
			ShopAction:FireClient(player, "Toast", "Your HQ Vault is empty — upgrade Auto-Dropper to mint passive Cash!")
			return
		end
		profile.PlotVaultCash = 0
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local pos = hrp and (hrp.Position + Vector3.new(0, 3, 0)) or Vector3.new(0, 6, 40)
		PlayerState.AddCredits(player, amt, pos, "HQ Refinery Vault!", true)
		ShopAction:FireClient(player, "Toast", "Collected $" .. tostring(amt) .. " from your HQ Refinery Vault!")

	elseif action == "PerformRebirth" then
		local prevRebirths = profile.Rebirths
		local ok, msg = PlayerState.PerformRebirth(player)
		if not ok then
			ShopAction:FireClient(player, "Toast", msg)
			return
		end
		-- Return walked dogs if leash level reset (Rebirth 1)
		if prevRebirths < 1 then
			player:SetAttribute("RequestReturnDogs", os.clock())
		end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			VisualFX:FireAllClients("MeteorBurst", {
				Position = hrp.Position + Vector3.new(0, 4, 0),
				Color = Color3.fromRGB(255, 220, 75),
				Size = 26,
			})
		end
		ShopAction:FireClient(player, "Toast", msg)

	elseif action == "ReturnDogs" then
		player:SetAttribute("RequestReturnDogs", os.clock())

	elseif action == "TeleportHQ" then
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.SeatPart then
			hum.Sit = false
			task.wait(0.08)
		end
		if hrp then
			hrp.CFrame = CFrame.new(math.random(12, 34), 6, 36 + math.random(-10, 10))
			ShopAction:FireClient(player, "Toast", "Teleported to Brand Blvd HQ! Visit your Refinery Plot or Sell Pad!")
		end
	end
end)
