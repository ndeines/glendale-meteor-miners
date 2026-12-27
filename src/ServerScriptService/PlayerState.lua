-- PlayerState.lua (ServerScriptService/PlayerState)
-- Shared server-side state table for Cash ($), Meteor Piece Cargo, Backpacks,
-- Vehicles, Drills, Blasters, Leashes, HQ Refinery Plot Upgrades, and Cosmic Rebirths!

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
		Rebirths = 0,
		MeteorPieces = 0,
		CargoValue = 0,
		BackpackLevel = 1,
		DrillLevel = 1,
		BlasterLevel = 1,
		LeashLevel = 1,
		PlotDropperLevel = 0,
		PlotSellLevel = 0,
		PlotDroneLevel = 0,
		PlotVaultCash = 0,
		HappyPupUntil = 0,
		EquippedVehicle = 0,
		InVehicleId = 0,
		OwnedVehicles = {},
		ActiveVehicle = nil,
	}

	if type(saved) == "table" then
		local savedCash = saved.Cash or saved.Credits
		if type(savedCash) == "number" then profile.Cash = math.max(0, math.floor(savedCash)) end
		if type(saved.MeteorsMined) == "number" then profile.MeteorsMined = math.max(0, math.floor(saved.MeteorsMined)) end
		if type(saved.MonstersDefeated) == "number" then profile.MonstersDefeated = math.max(0, math.floor(saved.MonstersDefeated)) end
		if type(saved.Rebirths) == "number" then profile.Rebirths = math.max(0, math.floor(saved.Rebirths)) end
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
		if type(saved.PlotDropperLevel) == "number" then
			profile.PlotDropperLevel = math.clamp(math.floor(saved.PlotDropperLevel), 0, #GameConfig.PlotDroppers)
		end
		if type(saved.PlotSellLevel) == "number" then
			profile.PlotSellLevel = math.clamp(math.floor(saved.PlotSellLevel), 0, #GameConfig.PlotSellMults)
		end
		if type(saved.PlotDroneLevel) == "number" then
			profile.PlotDroneLevel = math.clamp(math.floor(saved.PlotDroneLevel), 0, #GameConfig.PlotDrones)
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

function PlayerState.GetPlotSellMult(player)
	local p = profiles[player]
	if not p or p.PlotSellLevel <= 0 then return 1.0 end
	local cfg = GameConfig.PlotSellMults[p.PlotSellLevel]
	return cfg and cfg.Mult or 1.0
end

function PlayerState.GetPlotCashPerSec(player)
	local p = profiles[player]
	if not p or p.PlotDropperLevel <= 0 then return 0 end
	local dropCfg = GameConfig.PlotDroppers[p.PlotDropperLevel]
	if not dropCfg then return 0 end
	local droneMult = 1.0
	if p.PlotDroneLevel > 0 then
		local dCfg = GameConfig.PlotDrones[p.PlotDroneLevel]
		if dCfg then droneMult = dCfg.DropperBoost end
	end
	local rebirthMult = GameConfig.GetRebirthCashMult(p.Rebirths)
	return math.floor(dropCfg.CashPerSec * droneMult * rebirthMult)
end

function PlayerState.GrantHappyPupBuff(player)
	local p = profiles[player]
	if not p then return end
	p.HappyPupUntil = os.clock() + 90
	player:SetAttribute("HappyPupActive", true)
end

function PlayerState.HasHappyPupBuff(player)
	local p = profiles[player]
	if not p then return false end
	local active = os.clock() < (p.HappyPupUntil or 0)
	if not active and player:GetAttribute("HappyPupActive") then
		player:SetAttribute("HappyPupActive", false)
	end
	return active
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
		Rebirths = p.Rebirths,
		BackpackLevel = p.BackpackLevel,
		DrillLevel = p.DrillLevel,
		BlasterLevel = p.BlasterLevel,
		LeashLevel = p.LeashLevel,
		PlotDropperLevel = p.PlotDropperLevel,
		PlotSellLevel = p.PlotSellLevel,
		PlotDroneLevel = p.PlotDroneLevel,
		EquippedVehicle = p.EquippedVehicle,
		OwnedVehicles = ownedList,
	}
end

function PlayerState.SyncAttributes(player)
	local p = profiles[player]
	if not p then return end

	local maxCap = PlayerState.GetMaxStorage(player)
	player:SetAttribute("Rebirths", p.Rebirths)
	player:SetAttribute("BackpackLevel", p.BackpackLevel)
	player:SetAttribute("DrillLevel", p.DrillLevel)
	player:SetAttribute("BlasterLevel", p.BlasterLevel)
	player:SetAttribute("LeashLevel", p.LeashLevel)
	player:SetAttribute("PlotDropperLevel", p.PlotDropperLevel)
	player:SetAttribute("PlotSellLevel", p.PlotSellLevel)
	player:SetAttribute("PlotDroneLevel", p.PlotDroneLevel)
	player:SetAttribute("PlotVaultCash", math.floor(p.PlotVaultCash or 0))
	player:SetAttribute("PlotCashPerSec", PlayerState.GetPlotCashPerSec(player))
	player:SetAttribute("EquippedVehicle", p.EquippedVehicle)
	player:SetAttribute("InVehicleId", p.InVehicleId)
	player:SetAttribute("MeteorPieces", p.MeteorPieces)
	player:SetAttribute("CargoValue", p.CargoValue)
	player:SetAttribute("MaxStorage", maxCap)
	player:SetAttribute("HappyPupActive", os.clock() < (p.HappyPupUntil or 0))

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
		local r = ls:FindFirstChild("Rebirths")
		if r then r.Value = p.Rebirths end
		local m = ls:FindFirstChild("Meteors")
		if m then m.Value = p.MeteorsMined end
	end

	-- Update glowing crystal fill inside active vehicle bed!
	if p.ActiveVehicle and p.ActiveVehicle.Parent then
		local bedCrystal = p.ActiveVehicle:FindFirstChild("BedCrystal")
		if bedCrystal and bedCrystal:IsA("BasePart") then
			local fillRatio = math.clamp(p.MeteorPieces / math.max(1, maxCap), 0, 1)
			bedCrystal.Transparency = p.MeteorPieces == 0 and 0.85 or (0.35 - fillRatio * 0.35)
		end
	end
end

-- Direct cash earnings (Dog Walking, Monsters, Bosses, Vault Collection)
function PlayerState.AddCredits(player, amount, popupPos, reasonText, skipRebirthMult)
	local p = profiles[player]
	if not p or amount <= 0 then return end
	local mult = skipRebirthMult and 1.0 or GameConfig.GetRebirthCashMult(p.Rebirths)
	local finalAmt = math.max(1, math.floor(amount * mult))
	p.Cash += finalAmt
	PlayerState.SyncAttributes(player)

	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local visualFX = remotes and remotes:FindFirstChild("VisualFX")
	if visualFX then
		visualFX:FireClient(player, "CreditPopup", {
			Amount = finalAmt,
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
				shopAction:FireClient(player, "Toast", "Storage FULL (" .. tostring(p.MeteorPieces) .. "/" .. tostring(maxCap) .. ")! Drive to HQ Sell Pad (+25% Hauler Bonus)!")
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
		shopAction:FireClient(player, "Toast", "Storage FULL (" .. tostring(p.MeteorPieces) .. "/" .. tostring(maxCap) .. ")! Drive to HQ Sell Pad for a huge payday!")
	end

	return taken, justFilled
end

-- Sell all collected Meteor Pieces at Brand Blvd HQ Sell Pad!
-- Stacks: Plot Sell Multiplier x Drive-In Bonus (+25%) x Happy Pup Bonus (+20%) x Rebirth Cash Mult!
function PlayerState.SellAllCargo(player, sellPos)
	local p = profiles[player]
	if not p or p.MeteorPieces <= 0 then return 0 end

	local piecesSold = p.MeteorPieces
	local baseVal = math.max(piecesSold, math.floor(p.CargoValue))

	local plotMult = PlayerState.GetPlotSellMult(player)
	local rebirthMult = GameConfig.GetRebirthCashMult(p.Rebirths)
	local r3Perk = (p.Rebirths >= 3) and 1.25 or 1.0
	local isDriving = (p.InVehicleId or 0) > 0
	local driveMult = isDriving and GameConfig.DriveInSellBonus or 1.0
	local pupActive = PlayerState.HasHappyPupBuff(player)
	local pupMult = pupActive and GameConfig.HappyPupSellBonus or 1.0

	local totalCash = math.max(1, math.floor(baseVal * plotMult * rebirthMult * r3Perk * driveMult * pupMult))

	p.MeteorPieces = 0
	p.CargoValue = 0
	p.Cash += totalCash
	PlayerState.SyncAttributes(player)

	local tags = {}
	if isDriving then table.insert(tags, "+25% Drive-In") end
	if pupActive then table.insert(tags, "+20% Pup Buff") end
	if plotMult > 1 then table.insert(tags, string.format("%.2fx Plot", plotMult)) end
	local bonusStr = #tags > 0 and (" (" .. table.concat(tags, ", ") .. ")") or ""

	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local visualFX = remotes and remotes:FindFirstChild("VisualFX")
	if visualFX then
		visualFX:FireAllClients("MeteorBurst", {
			Position = sellPos or Vector3.new(64, 4, 22),
			Color = Color3.fromRGB(70, 235, 115),
			Size = 15,
		})
		visualFX:FireClient(player, "CreditPopup", {
			Amount = totalCash,
			Position = sellPos,
			Reason = "Sold " .. tostring(piecesSold) .. " Pieces" .. bonusStr,
		})
	end
	return totalCash
end

-- Soft Reset ("Cosmic Rebirth") for Permanent Cash, Piece, Speed, and Perk Scaling!
function PlayerState.PerformRebirth(player)
	local p = profiles[player]
	if not p then return false, "No profile" end

	local cost = GameConfig.GetRebirthCost(p.Rebirths)
	if p.Cash < cost then
		return false, "Need $" .. tostring(cost - p.Cash) .. " more to Rebirth!"
	end

	-- Remove active vehicle cleanly
	if p.ActiveVehicle and p.ActiveVehicle.Parent then
		p.ActiveVehicle:Destroy()
	end
	p.ActiveVehicle = nil
	p.InVehicleId = 0

	p.Rebirths += 1
	p.Cash = 0
	p.MeteorPieces = 0
	p.CargoValue = 0
	p.BackpackLevel = 1
	p.DrillLevel = 1
	p.BlasterLevel = 1
	p.EquippedVehicle = 0
	p.OwnedVehicles = {}
	p.PlotDropperLevel = 0
	p.PlotSellLevel = 0
	p.PlotDroneLevel = 0
	p.PlotVaultCash = 0

	-- Rebirth 2+ Perk: Keep Dog Leashes permanently across Rebirths!
	if p.Rebirths < 2 then
		p.LeashLevel = 1
	end

	-- Apply Rebirth 1+ permanent WalkSpeed bonus immediately!
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = math.floor(20 * GameConfig.GetRebirthSpeedBonus(p.Rebirths))
	end

	PlayerState.SyncAttributes(player)
	player:SetAttribute("RebirthCelebration", os.clock())
	return true, string.format(
		"COSMIC REBIRTH %d! Permanent %.2fx Cash & %.2fx Meteor Pieces unlocked!",
		p.Rebirths,
		GameConfig.GetRebirthCashMult(p.Rebirths),
		GameConfig.GetRebirthPieceMult(p.Rebirths)
	)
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
