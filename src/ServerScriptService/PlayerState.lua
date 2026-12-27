-- PlayerState.lua (ServerScriptService/PlayerState)
-- Shared server-side state table for Cash ($), Meteor Piece Cargo, Backpacks,
-- Vehicles, Drills, Blasters, and Dog-Walking Leashes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))

local PlayerState = {}
local profiles = {}
local lastFullToast = {}

function PlayerState.InitProfile(player, saved)
	local profile = {
		Cash = GameConfig.StartingCash,
		MeteorsMined = 0,
		MonstersDefeated = 0,
		MeteorPieces = 0,
		CargoValue = 0,
		BackpackLevel = 1,
		DrillLevel = 1,
		BlasterLevel = 1,
		LeashLevel = 1,
		EquippedVehicle = 0,
		InVehicleId = 0, -- Active vehicle Id currently being driven (adds StorageCapacity!)
		OwnedVehicles = {},
		ActiveVehicle = nil,
	}

	if type(saved) == "table" then
		local savedCash = saved.Cash or saved.Credits
		if type(savedCash) == "number" then profile.Cash = math.max(0, math.floor(savedCash)) end
		if type(saved.MeteorsMined) == "number" then profile.MeteorsMined = math.max(0, math.floor(saved.MeteorsMined)) end
		if type(saved.MonstersDefeated) == "number" then profile.MonstersDefeated = math.max(0, math.floor(saved.MonstersDefeated)) end
		if type(saved.BackpackLevel) == "number" then
			profile.BackpackLevel = math.clamp(math.floor(saved.BackpackLevel), 1, #GameConfig.Backpacks)
		end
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

function PlayerState.GetMaxStorage(player)
	local p = profiles[player]
	if not p then return 10 end
	local bp = GameConfig.Backpacks[p.BackpackLevel] or GameConfig.Backpacks[1]
	local total = bp.Capacity
	if p.InVehicleId and p.InVehicleId > 0 then
		local vCfg = GameConfig.Vehicles[p.InVehicleId]
		if vCfg and vCfg.StorageCapacity then
			total += vCfg.StorageCapacity
		end
	end
	return total
end

function PlayerState.SetSeatedVehicle(player, vehicleId)
	local p = profiles[player]
	if not p then return end
	p.InVehicleId = vehicleId or 0
	PlayerState.SyncAttributes(player)
end

function PlayerState.Remove(player)
	local p = profiles[player]
	if p and p.ActiveVehicle and p.ActiveVehicle.Parent then
		p.ActiveVehicle:Destroy()
	end
	profiles[player] = nil
	lastFullToast[player] = nil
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
		Cash = p.Cash,
		MeteorsMined = p.MeteorsMined,
		MonstersDefeated = p.MonstersDefeated,
		BackpackLevel = p.BackpackLevel,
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

	local maxCap = PlayerState.GetMaxStorage(player)
	player:SetAttribute("BackpackLevel", p.BackpackLevel)
	player:SetAttribute("DrillLevel", p.DrillLevel)
	player:SetAttribute("BlasterLevel", p.BlasterLevel)
	player:SetAttribute("LeashLevel", p.LeashLevel)
	player:SetAttribute("EquippedVehicle", p.EquippedVehicle)
	player:SetAttribute("InVehicleId", p.InVehicleId)
	player:SetAttribute("MeteorPieces", p.MeteorPieces)
	player:SetAttribute("CargoValue", p.CargoValue)
	player:SetAttribute("MaxStorage", maxCap)

	local ownedStr = ","
	for id = 1, #GameConfig.Vehicles do
		if p.OwnedVehicles[id] then
			ownedStr = ownedStr .. tostring(id) .. ","
		end
	end
	player:SetAttribute("OwnedVehicles", ownedStr)

	local ls = player:FindFirstChild("leaderstats")
	if ls then
		local c = ls:FindFirstChild("Cash")
		if c then c.Value = p.Cash end
		local m = ls:FindFirstChild("Meteors")
		if m then m.Value = p.MeteorsMined end
	end

	-- Update glowing cargo crystal fill inside active vehicle bed!
	if p.ActiveVehicle and p.ActiveVehicle.Parent then
		local bedCrystal = p.ActiveVehicle:FindFirstChild("BedCrystal")
		if bedCrystal and bedCrystal:IsA("BasePart") then
			local fillRatio = math.clamp(p.MeteorPieces / math.max(1, maxCap), 0, 1)
			bedCrystal.Transparency = p.MeteorPieces == 0 and 0.85 or (0.35 - fillRatio * 0.35)
		end
	end
end

-- Direct cash earnings (Dog Walking, Monsters, Bosses, and Selling Cargo at HQ!)
function PlayerState.AddCredits(player, amount, popupPos, reasonText)
	local p = profiles[player]
	if not p or amount <= 0 then return end
	p.Cash += math.floor(amount)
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

-- Collect Meteor Pieces into Backpack + Vehicle Storage (must sell at Brand Blvd HQ!)
function PlayerState.AddMeteorPieces(player, pieceCount, valuePerPiece, popupPos, breakLabel)
	local p = profiles[player]
	if not p or pieceCount <= 0 then return 0, false end

	local maxCap = PlayerState.GetMaxStorage(player)
	local remaining = maxCap - p.MeteorPieces

	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local shopAction = remotes and remotes:FindFirstChild("ShopAction")
	local visualFX = remotes and remotes:FindFirstChild("VisualFX")

	if remaining <= 0 then
		local now = os.clock()
		if not lastFullToast[player] or (now - lastFullToast[player]) > 2.2 then
			lastFullToast[player] = now
			if shopAction then
				shopAction:FireClient(player, "Toast", "Storage FULL (" .. tostring(p.MeteorPieces) .. "/" .. tostring(maxCap) .. ")! Return to HQ Sell Pad to cash in!")
			end
		end
		return 0, true
	end

	local taken = math.min(pieceCount, remaining)
	p.MeteorPieces += taken
	p.CargoValue += math.floor(taken * valuePerPiece)
	PlayerState.SyncAttributes(player)

	local justFilled = p.MeteorPieces >= maxCap
	if visualFX then
		visualFX:FireClient(player, "PiecePopup", {
			Pieces = taken,
			Position = popupPos,
			Reason = breakLabel or "",
		})
	end
	if justFilled and shopAction then
		lastFullToast[player] = os.clock()
		shopAction:FireClient(player, "Toast", "Storage FULL (" .. tostring(p.MeteorPieces) .. "/" .. tostring(maxCap) .. ")! Head to HQ Sell Pad for $" .. tostring(p.CargoValue) .. "!")
	end

	return taken, justFilled
end

-- Sell all collected Meteor Pieces at Brand Blvd HQ Sell Pad!
function PlayerState.SellAllCargo(player, sellPos)
	local p = profiles[player]
	if not p or p.MeteorPieces <= 0 then return 0 end

	local piecesSold = p.MeteorPieces
	local totalCash = math.max(piecesSold, math.floor(p.CargoValue))
	p.MeteorPieces = 0
	p.CargoValue = 0
	p.Cash += totalCash
	PlayerState.SyncAttributes(player)

	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local visualFX = remotes and remotes:FindFirstChild("VisualFX")
	if visualFX then
		visualFX:FireAllClients("MeteorBurst", {
			Position = sellPos or Vector3.new(58, 4, 20),
			Color = Color3.fromRGB(70, 235, 115),
			Size = 14,
		})
		visualFX:FireClient(player, "CreditPopup", {
			Amount = totalCash,
			Position = sellPos,
			Reason = "Sold " .. tostring(piecesSold) .. " Meteor Pieces!",
		})
	end
	return totalCash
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
