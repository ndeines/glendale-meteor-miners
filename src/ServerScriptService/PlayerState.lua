-- PlayerState.lua (ServerScriptService/PlayerState)
-- Shared server-side state table for all connected players.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))

local PlayerState = {}
local profiles = {}

function PlayerState.InitProfile(player, saved)
	local profile = {
		Credits = GameConfig.StartingCredits,
		MeteorsMined = 0,
		MonstersDefeated = 0,
		DrillLevel = 1,
		BlasterLevel = 1,
		LeashLevel = 1,
		EquippedVehicle = 0, -- 0 = none owned yet
		OwnedVehicles = {},  -- [id] = true
		ActiveVehicle = nil, -- Model in Workspace
	}

	if type(saved) == "table" then
		if type(saved.Credits) == "number" then profile.Credits = math.max(0, math.floor(saved.Credits)) end
		if type(saved.MeteorsMined) == "number" then profile.MeteorsMined = math.max(0, math.floor(saved.MeteorsMined)) end
		if type(saved.MonstersDefeated) == "number" then profile.MonstersDefeated = math.max(0, math.floor(saved.MonstersDefeated)) end
		if type(saved.DrillLevel) == "number" then
			profile.DrillLevel = math.clamp(math.floor(saved.DrillLevel), 1, #GameConfig.Drills)
		end
		if type(saved.BlasterLevel) == "number" then
			profile.BlasterLevel = math.clamp(math.floor(saved.BlasterLevel), 1, #GameConfig.Blasters)
		end
		if type(saved.LeashLevel) == "number" then
			profile.LeashLevel = math.clamp(math.floor(saved.LeashLevel), 1, #GameConfig.Leashes)
		end
		if type(saved.OwnedVehicles) == "table" then
			for _, id in ipairs(saved.OwnedVehicles) do
				if GameConfig.Vehicles[id] then
					profile.OwnedVehicles[id] = true
				end
			end
		end
		if type(saved.EquippedVehicle) == "number" and profile.OwnedVehicles[saved.EquippedVehicle] then
			profile.EquippedVehicle = saved.EquippedVehicle
		end
	end

	profiles[player] = profile
	player:SetAttribute("WalkingDogs", 0)
	PlayerState.SyncAttributes(player)
	return profile
end

function PlayerState.Get(player)
	return profiles[player]
end

function PlayerState.Remove(player)
	local p = profiles[player]
	if p and p.ActiveVehicle and p.ActiveVehicle.Parent then
		p.ActiveVehicle:Destroy()
	end
	profiles[player] = nil
end

function PlayerState.Serialize(player)
	local p = profiles[player]
	if not p then return nil end
	local ownedList = {}
	for id, isOwned in pairs(p.OwnedVehicles) do
		if isOwned then
			table.insert(ownedList, id)
		end
	end
	return {
		Credits = p.Credits,
		MeteorsMined = p.MeteorsMined,
		MonstersDefeated = p.MonstersDefeated,
		DrillLevel = p.DrillLevel,
		BlasterLevel = p.BlasterLevel,
		LeashLevel = p.LeashLevel,
		EquippedVehicle = p.EquippedVehicle,
		OwnedVehicles = ownedList,
	}
end

function PlayerState.SyncAttributes(player)
	local p = profiles[player]
	if not p then return end

	player:SetAttribute("DrillLevel", p.DrillLevel)
	player:SetAttribute("BlasterLevel", p.BlasterLevel)
	player:SetAttribute("LeashLevel", p.LeashLevel)
	player:SetAttribute("EquippedVehicle", p.EquippedVehicle)

	local ownedStr = ","
	for id = 1, #GameConfig.Vehicles do
		if p.OwnedVehicles[id] then
			ownedStr = ownedStr .. tostring(id) .. ","
		end
	end
	player:SetAttribute("OwnedVehicles", ownedStr)

	local ls = player:FindFirstChild("leaderstats")
	if ls then
		local c = ls:FindFirstChild("Credits")
		if c then c.Value = p.Credits end
		local m = ls:FindFirstChild("Meteors")
		if m then m.Value = p.MeteorsMined end
	end
end

function PlayerState.AddCredits(player, amount, popupPos, reasonText)
	local p = profiles[player]
	if not p or amount <= 0 then return end
	p.Credits += math.floor(amount)
	PlayerState.SyncAttributes(player)

	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local visualFX = remotes and remotes:FindFirstChild("VisualFX")
	if visualFX then
		visualFX:FireClient(player, "CreditPopup", {
			Amount = math.floor(amount),
			Position = popupPos,
			Reason = reasonText or "",
		})
	end
end

function PlayerState.RecordMeteor(player)
	local p = profiles[player]
	if not p then return end
	p.MeteorsMined += 1
	PlayerState.SyncAttributes(player)
end

function PlayerState.RecordSlime(player)
	local p = profiles[player]
	if not p then return end
	p.MonstersDefeated += 1
end

return PlayerState
