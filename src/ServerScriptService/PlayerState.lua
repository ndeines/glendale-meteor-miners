-- PlayerState.lua (ServerScriptService/PlayerState)
-- Shared server-side state table for Cash ($), Meteor Piece Cargo, Backpacks,
-- Vehicles, Drills, Blasters, Leashes, HQ Refinery Plot Upgrades, and Cosmic Rebirths!
-- v5.1: DataStore save-wipe guard, persists Vault & Cargo, optimized diff-sync attributes,
-- auto-expiring Happy Pup badge, and clearer foot vs vehicle full-storage guidance.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local CombatBridge = require(ServerScriptService:WaitForChild("CombatBridge"))

local PlayerState = {}
local profiles = {}
local lastFullToast = {}

local function formatCash(n)
	local s = tostring(math.floor(n or 0))
	while true do
		local k
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then break end
	end
	return "$" .. s
end

PlayerState.FormatCash = formatCash

local function setAttrIfChanged(player, key, val)
	if player:GetAttribute(key) ~= val then
		player:SetAttribute(key, val)
	end
end

function PlayerState.InitProfile(player, saved, saveBlocked)
	local profile = {
		Cash = GameConfig.StartingCash,
		MeteorsMined = 0,
		MonstersDefeated = 0,
		BossTrophies = 0,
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
		SaveBlocked = saveBlocked == true,
	}

	if type(saved) == "table" then
		local savedCash = saved.Cash or saved.Credits
		if type(savedCash) == "number" then profile.Cash = math.max(0, math.floor(savedCash)) end
		if type(saved.MeteorsMined) == "number" then profile.MeteorsMined = math.max(0, math.floor(saved.MeteorsMined)) end
		if type(saved.MonstersDefeated) == "number" then profile.MonstersDefeated = math.max(0, math.floor(saved.MonstersDefeated)) end
		if type(saved.BossTrophies) == "number" then profile.BossTrophies = math.max(0, math.floor(saved.BossTrophies)) end
		if type(saved.Rebirths) == "number" then profile.Rebirths = math.max(0, math.floor(saved.Rebirths)) end
		if type(saved.MeteorPieces) == "number" then profile.MeteorPieces = math.max(0, math.floor(saved.MeteorPieces)) end
		if type(saved.CargoValue) == "number" then profile.CargoValue = math.max(0, math.floor(saved.CargoValue)) end
		if type(saved.PlotVaultCash) == "number" then profile.PlotVaultCash = math.max(0, math.floor(saved.PlotVaultCash)) end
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
	setAttrIfChanged(player, "WalkingDogs", 0)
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

function PlayerState.GetBasePlotCashPerSec(player)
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

function PlayerState.GetPlotCashPerSec(player)
	local p = profiles[player]
	if not p or p.PlotDropperLevel <= 0 then return 0 end
	local dropCfg = GameConfig.PlotDroppers[p.PlotDropperLevel]
	if not dropCfg then return 0 end
	-- During Alien Signal Jammer, Sputnik Drones enter Sleep Mode (1.0x boost) until players pop the Probe-Bots!
	local droneMult = 1.0
	if p.PlotDroneLevel > 0 and not CombatBridge.AlienJammerActive then
		local dCfg = GameConfig.PlotDrones[p.PlotDroneLevel]
		if dCfg then droneMult = dCfg.DropperBoost end
	end
	-- Clear-Sky Telemetry Surge (reward for defeating the Alien Jammer!) doubles passive Bay Vault output!
	local telemetryMult = (os.clock() < (CombatBridge.ClearSkyTelemetryUntil or 0)) and 2.0 or 1.0
	local rebirthMult = GameConfig.GetRebirthCashMult(p.Rebirths)
	return math.floor(dropCfg.CashPerSec * droneMult * telemetryMult * rebirthMult)
end

function PlayerState.GetWalkSpeed(player)
	local p = profiles[player]
	local base = 20 * GameConfig.GetRebirthSpeedBonus(p and p.Rebirths or 0)
	if workspace:GetAttribute("OrbitalBeaconActive") == true then
		base = base * 1.30
	end
	return math.floor(base)
end

function PlayerState.GrantHappyPupBuff(player)
	local p = profiles[player]
	if not p then return end
	local expiresAt = os.clock() + 90
	p.HappyPupUntil = expiresAt
	setAttrIfChanged(player, "HappyPupActive", true)
	-- Auto-clear stale HUD badge cleanly when the 90s buff expires!
	task.delay(90.2, function()
		local cur = profiles[player]
		if cur and player.Parent and os.clock() >= (cur.HappyPupUntil or 0) then
			setAttrIfChanged(player, "HappyPupActive", false)
		end
	end)
end

function PlayerState.HasHappyPupBuff(player)
	local p = profiles[player]
	if not p then return false end
	local active = os.clock() < (p.HappyPupUntil or 0)
	if not active then
		setAttrIfChanged(player, "HappyPupActive", false)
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
		-- Safely unsit any passengers before removing the vehicle!
		for _, desc in ipairs(p.ActiveVehicle:GetDescendants()) do
			if (desc:IsA("Seat") or desc:IsA("VehicleSeat")) and desc.Occupant then
				desc.Occupant.Sit = false
			end
		end
		p.ActiveVehicle:Destroy()
	end
	profiles[player] = nil
	lastFullToast[player] = nil
end

function PlayerState.Serialize(player)
	local p = profiles[player]
	if not p or p.SaveBlocked then return nil end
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
		BossTrophies = p.BossTrophies,
		Rebirths = p.Rebirths,
		MeteorPieces = p.MeteorPieces,
		CargoValue = p.CargoValue,
		PlotVaultCash = math.floor(p.PlotVaultCash or 0),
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
	setAttrIfChanged(player, "Rebirths", p.Rebirths)
	setAttrIfChanged(player, "BossTrophies", p.BossTrophies)
	setAttrIfChanged(player, "BackpackLevel", p.BackpackLevel)
	setAttrIfChanged(player, "DrillLevel", p.DrillLevel)
	setAttrIfChanged(player, "BlasterLevel", p.BlasterLevel)
	setAttrIfChanged(player, "LeashLevel", p.LeashLevel)
	setAttrIfChanged(player, "PlotDropperLevel", p.PlotDropperLevel)
	setAttrIfChanged(player, "PlotSellLevel", p.PlotSellLevel)
	setAttrIfChanged(player, "PlotDroneLevel", p.PlotDroneLevel)
	setAttrIfChanged(player, "PlotVaultCash", math.floor(p.PlotVaultCash or 0))
	setAttrIfChanged(player, "PlotCashPerSec", PlayerState.GetPlotCashPerSec(player))
	setAttrIfChanged(player, "EquippedVehicle", p.EquippedVehicle)
	setAttrIfChanged(player, "InVehicleId", p.InVehicleId)
	setAttrIfChanged(player, "MeteorPieces", p.MeteorPieces)
	setAttrIfChanged(player, "CargoValue", p.CargoValue)
	setAttrIfChanged(player, "MaxStorage", maxCap)
	setAttrIfChanged(player, "HappyPupActive", os.clock() < (p.HappyPupUntil or 0))

	local ownedStr = ","
	for id = 1, #GameConfig.Vehicles do
		if p.OwnedVehicles[id] then
			ownedStr = ownedStr .. tostring(id) .. ","
		end
	end
	setAttrIfChanged(player, "OwnedVehicles", ownedStr)

	local ls = player:FindFirstChild("leaderstats")
	if ls then
		local c = ls:FindFirstChild("Cash")
		if c and c.Value ~= p.Cash then c.Value = p.Cash end
		local r = ls:FindFirstChild("Flights") or ls:FindFirstChild("Rebirths")
		if r and r.Value ~= p.Rebirths then r.Value = p.Rebirths end
		local m = ls:FindFirstChild("StarOre") or ls:FindFirstChild("Meteors")
		if m and m.Value ~= p.MeteorsMined then m.Value = p.MeteorsMined end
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

-- Collect Star-Ore Pieces into Backpack + Rover Storage (must sell at Brand Blvd V.S.A. Launch Bay!)
function PlayerState.AddMeteorPieces(player, pieceCount, valuePerPiece, popupPos, breakLabel)
	local p = profiles[player]
	if not p or pieceCount <= 0 then return 0, false end

	local maxCap = PlayerState.GetMaxStorage(player)
	local remaining = maxCap - p.MeteorPieces

	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local shopAction = remotes and remotes:FindFirstChild("ShopAction")
	local visualFX = remotes and remotes:FindFirstChild("VisualFX")

	local fullMsg
	if (p.InVehicleId or 0) > 0 then
		fullMsg = "Cargo FULL (" .. tostring(p.MeteorPieces) .. "/" .. tostring(maxCap) .. ")! Drive to V.S.A. Launch Bay (+25% Aerospace Bonus)!"
	elseif (p.EquippedVehicle or 0) > 0 then
		fullMsg = "Storage FULL (" .. tostring(p.MeteorPieces) .. "/" .. tostring(maxCap) .. ")! Click GO TO V.S.A. HQ or spawn your Rover to sell!"
	else
		fullMsg = "Backpack FULL (" .. tostring(p.MeteorPieces) .. "/" .. tostring(maxCap) .. ")! Walk or click GO TO V.S.A. HQ to sell at the Launch Bay!"
	end

	if remaining <= 0 then
		local now = os.clock()
		if not lastFullToast[player] or (now - lastFullToast[player]) > 2.4 then
			lastFullToast[player] = now
			if shopAction then
				shopAction:FireClient(player, "Toast", fullMsg)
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
		shopAction:FireClient(player, "Toast", fullMsg)
	end

	return taken, justFilled
end

-- Sell all collected Star-Ore Pieces at Brand Blvd HQ Launch Bay Sell Pad!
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
	if isDriving then table.insert(tags, "+25% Aerospace") end
	if pupActive then table.insert(tags, "+20% Astro-Pup") end
	if plotMult > 1 then table.insert(tags, string.format("%.2fx Bay", plotMult)) end
	if r3Perk > 1 then table.insert(tags, "+25% F3+ Perk") end
	local bonusStr = #tags > 0 and (" (" .. table.concat(tags, ", ") .. ")") or ""

	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local visualFX = remotes and remotes:FindFirstChild("VisualFX")
	if visualFX then
		visualFX:FireClient(player, "MeteorBurst", {
			Position = sellPos or Vector3.new(64, 4, 22),
			Color = Color3.fromRGB(55, 235, 165),
			Size = 15,
			Sfx = "SellPad",
			HasBonus = (#tags > 0),
		})
		visualFX:FireClient(player, "CreditPopup", {
			Amount = totalCash,
			Position = sellPos,
			Reason = "Sold " .. tostring(piecesSold) .. " Star-Ore" .. bonusStr,
		})
	end
	return totalCash
end

-- Soft Reset ("Apollo-Glendale Flight Launch") for Permanent Cash, Ore, Speed, and Wing Perks!
function PlayerState.PerformRebirth(player)
	local p = profiles[player]
	if not p then return false, "No profile" end

	local cost = GameConfig.GetRebirthCost(p.Rebirths)
	if p.Cash < cost then
		return false, "Need " .. formatCash(cost - p.Cash) .. " more to launch Flight " .. tostring(p.Rebirths + 1) .. "!"
	end

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.SeatPart then
		hum.Sit = false
	end
	if p.ActiveVehicle and p.ActiveVehicle.Parent then
		for _, desc in ipairs(p.ActiveVehicle:GetDescendants()) do
			if (desc:IsA("Seat") or desc:IsA("VehicleSeat")) and desc.Occupant then
				desc.Occupant.Sit = false
			end
		end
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
	p.HappyPupUntil = 0

	-- Flight 2+ Perk: Keep Astro-Pup Leashes permanently!
	if p.Rebirths < 2 then
		p.LeashLevel = 1
	end

	if hum then
		hum.WalkSpeed = PlayerState.GetWalkSpeed(player)
	end

	PlayerState.SyncAttributes(player)
	return true, string.format(
		"🚀 APOLLO-GLENDALE FLIGHT %d LAUNCHED! Permanent %.2fx Cash & %.2fx Star-Ore unlocked!",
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

function PlayerState.RecordBossVictory(player)
	local p = profiles[player]
	if not p then return end
	p.BossTrophies = (p.BossTrophies or 0) + 1
	PlayerState.SyncAttributes(player)
end

return PlayerState
