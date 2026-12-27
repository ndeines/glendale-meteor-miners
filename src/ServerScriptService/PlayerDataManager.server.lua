-- PlayerDataManager.server.lua (ServerScriptService/PlayerDataManager)
-- Sets up leaderstats, safe DataStore saving, Shop purchases (Vehicles, Drills,
-- Blasters, Leashes), and HQ Teleport.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PlayerState = require(ServerScriptService:WaitForChild("PlayerState"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ShopAction = Remotes:WaitForChild("ShopAction")

local DATA_STORE_NAME = "GlendaleMeteorMiners_v2"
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

	local creditsVal = Instance.new("IntValue")
	creditsVal.Name = "Credits"
	creditsVal.Value = GameConfig.StartingCredits
	creditsVal.Parent = ls

	local meteorsVal = Instance.new("IntValue")
	meteorsVal.Name = "Meteors"
	meteorsVal.Value = 0
	meteorsVal.Parent = ls

	local saved = loadSavedData(player)
	PlayerState.InitProfile(player, saved)

	player.CharacterAdded:Connect(function(character)
		local hum = character:WaitForChild("Humanoid", 10)
		if hum then
			hum.MaxHealth = 100
			hum.Health = 100
			hum.WalkSpeed = 20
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

ShopAction.OnServerEvent:Connect(function(player, action, itemId)
	local profile = PlayerState.Get(player)
	if not profile then return end

	if action == "BuyDrill" then
		local nextLevel = tonumber(itemId)
		local drill = nextLevel and GameConfig.Drills[nextLevel]
		if not drill then return end
		if profile.DrillLevel >= nextLevel then
			ShopAction:FireClient(player, "Toast", "Already unlocked a better or equal Drill!")
			return
		end
		if profile.Credits < drill.Cost then
			ShopAction:FireClient(player, "Toast", "Need " .. tostring(drill.Cost - profile.Credits) .. " more Credits!")
			return
		end
		profile.Credits -= drill.Cost
		profile.DrillLevel = nextLevel
		PlayerState.SyncAttributes(player)
		ShopAction:FireClient(player, "Toast", "Upgraded to " .. drill.Name .. "!")

	elseif action == "BuyBlaster" then
		local nextLevel = tonumber(itemId)
		local blaster = nextLevel and GameConfig.Blasters[nextLevel]
		if not blaster then return end
		if profile.BlasterLevel >= nextLevel then
			ShopAction:FireClient(player, "Toast", "Already unlocked a better or equal Blaster!")
			return
		end
		if profile.Credits < blaster.Cost then
			ShopAction:FireClient(player, "Toast", "Need " .. tostring(blaster.Cost - profile.Credits) .. " more Credits!")
			return
		end
		profile.Credits -= blaster.Cost
		profile.BlasterLevel = nextLevel
		PlayerState.SyncAttributes(player)
		ShopAction:FireClient(player, "Toast", "Upgraded to " .. blaster.Name .. "!")

	elseif action == "BuyLeash" then
		local nextLevel = tonumber(itemId)
		local leash = nextLevel and GameConfig.Leashes[nextLevel]
		if not leash then return end
		if profile.LeashLevel >= nextLevel then
			ShopAction:FireClient(player, "Toast", "Already unlocked this or a better Leash!")
			return
		end
		if profile.Credits < leash.Cost then
			ShopAction:FireClient(player, "Toast", "Need " .. tostring(leash.Cost - profile.Credits) .. " more Credits!")
			return
		end
		profile.Credits -= leash.Cost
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
			if profile.Credits < vCfg.Cost then
				ShopAction:FireClient(player, "Toast", "Need " .. tostring(vCfg.Cost - profile.Credits) .. " more Credits!")
				return
			end
			profile.Credits -= vCfg.Cost
			profile.OwnedVehicles[vId] = true
			profile.EquippedVehicle = vId
			PlayerState.SyncAttributes(player)
			ShopAction:FireClient(player, "Toast", "Unlocked " .. vCfg.Name .. "! Let's roll!")
			player:SetAttribute("RequestSpawnVehicle", os.clock())
		end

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
			hrp.CFrame = CFrame.new(math.random(-28, 28), 6, 40 + math.random(-15, 15))
			ShopAction:FireClient(player, "Toast", "Teleported to Brand Blvd HQ!")
		end
	end
end)
