-- DogWalkingManager.server.lua (ServerScriptService/DogWalkingManager)
-- Neighborhood Dog-Walking Side Game!
-- Friendly dogs wait in front yards of Glendale houses. Walk up (Press E / Tap) to clip
-- them onto your leash and earn steady Star Credits as you stroll around town
-- (with a 2x PARK BONUS in Nibley Park & Mark Keppel!).
-- Capped at 8 dogs/player with lightweight CFrame animation + Beam leashes for smooth FPS.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PlayerState = require(ServerScriptService:WaitForChild("PlayerState"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ShopAction = Remotes:WaitForChild("ShopAction")

local dogsFolder = Instance.new("Folder")
dogsFolder.Name = "NeighborhoodDogs"
dogsFolder.Parent = workspace

-- 14 cute neighborhood dogs stationed right in front yards of Glendale homes!
local DOG_SPECS = {
	{ Name = "Max",     Breed = "Golden",    X = -310, Z = -185, Fur = Color3.fromRGB(230, 178, 86),  Ear = Color3.fromRGB(195, 140, 58),  Collar = Color3.fromRGB(235, 65, 65) },
	{ Name = "Biscuit", Breed = "Corgi",     X = -250, Z = -185, Fur = Color3.fromRGB(238, 152, 68),  Ear = Color3.fromRGB(250, 244, 232), Collar = Color3.fromRGB(65, 195, 255) },
	{ Name = "Luna",    Breed = "Husky",     X = -115, Z = -185, Fur = Color3.fromRGB(142, 152, 168), Ear = Color3.fromRGB(48, 54, 66),    Collar = Color3.fromRGB(180, 95, 255) },
	{ Name = "Mochi",   Breed = "Shiba",     X = -60,  Z = -185, Fur = Color3.fromRGB(228, 146, 74),  Ear = Color3.fromRGB(245, 235, 215), Collar = Color3.fromRGB(95, 235, 130) },
	{ Name = "Patch",   Breed = "Dalmatian", X = 60,   Z = -185, Fur = Color3.fromRGB(245, 245, 248), Ear = Color3.fromRGB(35, 38, 44),    Collar = Color3.fromRGB(255, 180, 40) },
	{ Name = "Daisy",   Breed = "Beagle",    X = 125,  Z = -185, Fur = Color3.fromRGB(190, 128, 72),  Ear = Color3.fromRGB(98, 62, 36),    Collar = Color3.fromRGB(255, 110, 185) },
	{ Name = "Rocky",   Breed = "Pug",       X = 258,  Z = -210, Fur = Color3.fromRGB(218, 196, 158), Ear = Color3.fromRGB(45, 42, 42),    Collar = Color3.fromRGB(70, 225, 210) },
	{ Name = "Shadow",  Breed = "Lab",       X = 258,  Z = -140, Fur = Color3.fromRGB(48, 52, 60),    Ear = Color3.fromRGB(32, 35, 42),    Collar = Color3.fromRGB(255, 215, 55) },
	{ Name = "Cooper",  Breed = "Spaniel",   X = 258,  Z = -15,  Fur = Color3.fromRGB(162, 98, 52),   Ear = Color3.fromRGB(115, 65, 32),   Collar = Color3.fromRGB(90, 165, 255) },
	{ Name = "Bella",   Breed = "Poodle",    X = 258,  Z = 65,   Fur = Color3.fromRGB(248, 242, 232), Ear = Color3.fromRGB(238, 222, 200), Collar = Color3.fromRGB(255, 95, 150) },
	{ Name = "Buddy",   Breed = "Terrier",   X = -282, Z = -15,  Fur = Color3.fromRGB(158, 134, 108), Ear = Color3.fromRGB(110, 88, 66),   Collar = Color3.fromRGB(95, 235, 120) },
	{ Name = "Coco",    Breed = "Dachshund", X = -282, Z = 65,   Fur = Color3.fromRGB(122, 72, 44),   Ear = Color3.fromRGB(85, 46, 26),    Collar = Color3.fromRGB(255, 165, 45) },
	{ Name = "Zeus",    Breed = "Shepherd",  X = -110, Z = 220,  Fur = Color3.fromRGB(178, 128, 70),  Ear = Color3.fromRGB(44, 40, 38),    Collar = Color3.fromRGB(235, 70, 70) },
	{ Name = "Pepper",  Breed = "Aussie",    X = 95,   Z = 220,  Fur = Color3.fromRGB(118, 124, 138), Ear = Color3.fromRGB(48, 50, 56),    Collar = Color3.fromRGB(65, 220, 255) },
}

-- Runtime dog registry
local allDogs = {} -- list of dog state tables
local playerWalkData = {} -- [player] = { Dogs = {dogState...}, LastPos = Vector3, DistAccum = 0 }

local function makeDogPart(model, name, size, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local function updateDogTag(dogState)
	local lbl = dogState.TagLabel
	if not lbl then return end
	if dogState.Walker then
		lbl.Text = "🐕 " .. dogState.Name .. " (Walking!)"
		lbl.TextColor3 = Color3.fromRGB(130, 255, 155)
	else
		lbl.Text = "🐾 " .. dogState.Name .. " (" .. dogState.Breed .. ")"
		lbl.TextColor3 = Color3.fromRGB(255, 240, 160)
	end
end

local function detachDog(dogState, silent)
	local walker = dogState.Walker
	if not walker then return end
	dogState.Walker = nil

	if dogState.LeashBeam then
		dogState.LeashBeam:Destroy()
		dogState.LeashBeam = nil
	end
	if dogState.PlayerAtt then
		dogState.PlayerAtt:Destroy()
		dogState.PlayerAtt = nil
	end
	if dogState.Prompt then
		dogState.Prompt.Enabled = true
	end

	local wd = playerWalkData[walker]
	if wd then
		for i = #wd.Dogs, 1, -1 do
			if wd.Dogs[i] == dogState then
				table.remove(wd.Dogs, i)
			end
		end
		walker:SetAttribute("WalkingDogs", #wd.Dogs)
	end

	-- Return cleanly to front yard!
	dogState.CurPos = dogState.HomePos
	updateDogTag(dogState)

	if not silent and walker.Parent == Players then
		ShopAction:FireClient(walker, "Toast", dogState.Name .. " trotted safely back home!")
	end
end

local function returnAllDogsFor(player, reasonToast)
	local wd = playerWalkData[player]
	if not wd or #wd.Dogs == 0 then return end
	local copy = table.clone(wd.Dogs)
	for _, d in ipairs(copy) do
		detachDog(d, true)
	end
	wd.DistAccum = 0
	if reasonToast and player.Parent == Players then
		ShopAction:FireClient(player, "Toast", reasonToast)
	end
end

local function attachDog(dogState, player)
	if dogState.Walker then return end
	local profile = PlayerState.Get(player)
	if not profile then return end

	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return end
	if hum.SeatPart then
		ShopAction:FireClient(player, "Toast", "Hop out of your vehicle to walk dogs!")
		return
	end

	local wd = playerWalkData[player]
	if not wd then
		wd = { Dogs = {}, LastPos = hrp.Position, DistAccum = 0 }
		playerWalkData[player] = wd
	end

	local leashCfg = GameConfig.Leashes[profile.LeashLevel] or GameConfig.Leashes[1]
	local maxDogs = math.min(leashCfg.MaxDogs, GameConfig.MaxDogsPerPlayerHardCap)
	if #wd.Dogs >= maxDogs then
		ShopAction:FireClient(
			player,
			"Toast",
			"Leash full (" .. tostring(#wd.Dogs) .. "/" .. tostring(maxDogs) .. ")! Buy a bigger Leash in Shop!"
		)
		return
	end

	dogState.Walker = player
	table.insert(wd.Dogs, dogState)
	player:SetAttribute("WalkingDogs", #wd.Dogs)
	if dogState.Prompt then
		dogState.Prompt.Enabled = false
	end

	-- Create visible glowing Leash Beam from player to dog collar!
	local pAtt = Instance.new("Attachment")
	pAtt.Name = "LeashHand_" .. dogState.Name
	pAtt.Position = Vector3.new(0.8, -0.3, -0.4)
	pAtt.Parent = hrp
	dogState.PlayerAtt = pAtt

	local beam = Instance.new("Beam")
	beam.Name = "DogLeash"
	beam.Attachment0 = pAtt
	beam.Attachment1 = dogState.CollarAtt
	beam.Color = ColorSequence.new(leashCfg.Color)
	beam.Width0 = 0.16
	beam.Width1 = 0.14
	beam.CurveSize0 = -1.2
	beam.CurveSize1 = 0.8
	beam.FaceCamera = true
	beam.LightEmission = 0.25
	beam.Parent = dogState.Collar
	dogState.LeashBeam = beam

	updateDogTag(dogState)
	ShopAction:FireClient(
		player,
		"Toast",
		"🐕 Walking " .. dogState.Name .. "! (" .. tostring(#wd.Dogs) .. "/" .. tostring(maxDogs) .. ") Walk around town or Nibley Park (2x)!"
	)
end

-- Build all 14 lightweight cute neighborhood dogs!
for _, spec in ipairs(DOG_SPECS) do
	local gy = GameConfig.GetGroundY(spec.X, spec.Z)
	local homePos = Vector3.new(spec.X, gy + 1.55, spec.Z)

	local model = Instance.new("Model")
	model.Name = "Dog_" .. spec.Name

	local body = makeDogPart(model, "Body", Vector3.new(1.5, 1.3, 2.7), spec.Fur)
	body.CFrame = CFrame.new(homePos)
	local head = makeDogPart(model, "Head", Vector3.new(1.35, 1.25, 1.35), spec.Fur)
	local snout = makeDogPart(model, "Snout", Vector3.new(0.75, 0.55, 0.7), Color3.fromRGB(245, 235, 222))
	local nose = makeDogPart(model, "Nose", Vector3.new(0.3, 0.22, 0.25), Color3.fromRGB(30, 30, 34))
	local earL = makeDogPart(model, "EarL", Vector3.new(0.32, 0.75, 0.5), spec.Ear)
	local earR = makeDogPart(model, "EarR", Vector3.new(0.32, 0.75, 0.5), spec.Ear)
	local collar = makeDogPart(model, "Collar", Vector3.new(1.52, 0.35, 0.42), spec.Collar, Enum.Material.Neon)
	local tail = makeDogPart(model, "Tail", Vector3.new(0.32, 0.32, 1.1), spec.Ear)

	local legs = {}
	for i = 1, 4 do
		legs[i] = makeDogPart(model, "Leg" .. tostring(i), Vector3.new(0.42, 1.05, 0.42), spec.Fur)
	end

	local collarAtt = Instance.new("Attachment")
	collarAtt.Name = "CollarAtt"
	collarAtt.Parent = collar

	-- Friendly ProximityPrompt ("Walk Max")
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Walk " .. spec.Name
	prompt.ObjectText = spec.Breed .. " Pup"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = body

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 145, 0, 28)
	bb.StudsOffset = Vector3.new(0, 2.5, 0)
	bb.MaxDistance = 65
	bb.Parent = body

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = "🐾 " .. spec.Name .. " (" .. spec.Breed .. ")"
	lbl.TextColor3 = Color3.fromRGB(255, 240, 160)
	lbl.TextStrokeTransparency = 0.2
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.Parent = bb

	model.PrimaryPart = body
	model.Parent = dogsFolder

	local state = {
		Name = spec.Name,
		Breed = spec.Breed,
		Model = model,
		Body = body,
		Head = head,
		Snout = snout,
		Nose = nose,
		EarL = earL,
		EarR = earR,
		Collar = collar,
		CollarAtt = collarAtt,
		Tail = tail,
		Legs = legs,
		Prompt = prompt,
		TagLabel = lbl,
		HomePos = homePos,
		CurPos = homePos,
		Yaw = math.random() * 6.28,
		Phase = math.random() * 6.28,
		Walker = nil,
		LeashBeam = nil,
		PlayerAtt = nil,
	}
	table.insert(allDogs, state)

	prompt.Triggered:Connect(function(player)
		attachDog(state, player)
	end)
end

-- Hook player leave, seat entry, and ReturnDogs requests
local function hookPlayer(player)
	playerWalkData[player] = { Dogs = {}, LastPos = nil, DistAccum = 0 }

	player:GetAttributeChangedSignal("RequestReturnDogs"):Connect(function()
		returnAllDogsFor(player, "All dogs returned happily to their yards!")
	end)

	player:GetAttributeChangedSignal("LeashLevel"):Connect(function()
		-- Update active leash beam colors when upgraded!
		local profile = PlayerState.Get(player)
		local wd = playerWalkData[player]
		if profile and wd then
			local lCfg = GameConfig.Leashes[profile.LeashLevel] or GameConfig.Leashes[1]
			for _, d in ipairs(wd.Dogs) do
				if d.LeashBeam then
					d.LeashBeam.Color = ColorSequence.new(lCfg.Color)
				end
			end
		end
	end)

	player.CharacterAdded:Connect(function(char)
		returnAllDogsFor(player, nil)
		local hum = char:WaitForChild("Humanoid", 10)
		if hum then
			hum.Seated:Connect(function(active)
				if active then
					returnAllDogsFor(player, "🐕 Dogs returned home while you drive!")
				end
			end)
		end
	end)
end

Players.PlayerAdded:Connect(hookPlayer)
Players.PlayerRemoving:Connect(function(player)
	returnAllDogsFor(player, nil)
	playerWalkData[player] = nil
end)
for _, p in ipairs(Players:GetPlayers()) do
	hookPlayer(p)
end

-- Smooth 60fps trotting animation + distance payout loop!
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt

	-- 1. Track walking distance & pay out Dog-Walking Credits!
	for player, wd in pairs(playerWalkData) do
		if #wd.Dogs > 0 and player.Parent == Players then
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp then
				if wd.LastPos then
					local delta = Vector3.new(hrp.Position.X - wd.LastPos.X, 0, hrp.Position.Z - wd.LastPos.Z).Magnitude
					-- Ignore huge teleports (> 45 studs in 1 frame)
					if delta > 0.05 and delta < 45 then
						wd.DistAccum += delta
					end
				end
				wd.LastPos = hrp.Position

				if wd.DistAccum >= 42 then
					wd.DistAccum = 0
					local profile = PlayerState.Get(player)
					local lCfg = profile and GameConfig.Leashes[profile.LeashLevel] or GameConfig.Leashes[1]
					local z = GameConfig.GetZoneAt(hrp.Position)
					local parkMult = (z.Id == "Nibley" or z.Id == "Keppel") and 1.5 or 1.0
					local payout = math.max(6, math.floor(6 * #wd.Dogs * lCfg.PayMultiplier * parkMult))
					PlayerState.GrantHappyPupBuff(player)
					local reason = parkMult > 1 and ("Park Walk (" .. tostring(#wd.Dogs) .. " dogs) + 20% Sell Buff!") or ""
					PlayerState.AddCredits(player, payout, hrp.Position + Vector3.new(0, 3, 0), reason)
				end
			end
		end
	end

	-- 2. Position & animate all 14 dogs cleanly (anchored CFrame = super fast!)
	for _, d in ipairs(allDogs) do
		local isMoving = false
		local targetPos = d.HomePos
		local targetYaw = d.Yaw

		if d.Walker and d.Walker.Parent == Players then
			local char = d.Walker.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp then
				local wd = playerWalkData[d.Walker]
				local slotIdx = 1
				local total = 1
				if wd then
					total = math.max(1, #wd.Dogs)
					for idx, item in ipairs(wd.Dogs) do
						if item == d then slotIdx = idx; break end
					end
				end
				-- Fan dogs out neatly behind/beside the walker!
				local row = math.floor((slotIdx - 1) / 3)
				local col = ((slotIdx - 1) % 3) - math.min(total - 1, 2) * 0.5
				local offset = hrp.CFrame:VectorToWorldSpace(Vector3.new(col * 3.2, 0, 5.2 + row * 3.4))
				local desired = hrp.Position + offset
				local gy = GameConfig.GetGroundY(desired.X, desired.Z)
				targetPos = Vector3.new(desired.X, gy + 1.55, desired.Z)

				local toTarget = Vector3.new(targetPos.X - d.CurPos.X, 0, targetPos.Z - d.CurPos.Z)
				if toTarget.Magnitude > 55 then
					d.CurPos = targetPos
				elseif toTarget.Magnitude > 0.6 then
					isMoving = true
					d.CurPos = d.CurPos:Lerp(targetPos, math.clamp(dt * 6.5, 0, 1))
					targetYaw = math.atan2(-toTarget.X, -toTarget.Z)
					d.Yaw = targetYaw
				end
			end
		else
			-- Idle yard dog gently looks around & wags tail
			d.Yaw = d.Phase + math.sin(elapsed * 0.7 + d.Phase) * 0.5
		end

		local trot = isMoving and math.sin(elapsed * 14 + d.Phase) or 0
		local bounce = isMoving and math.abs(trot) * 0.25 or 0
		local cf = CFrame.new(d.CurPos.X, d.CurPos.Y + bounce, d.CurPos.Z) * CFrame.Angles(0, d.Yaw, 0)

		d.Body.CFrame = cf
		d.Head.CFrame = cf * CFrame.new(0, 0.85, -1.45)
		d.Snout.CFrame = cf * CFrame.new(0, 0.65, -2.25)
		d.Nose.CFrame = cf * CFrame.new(0, 0.8, -2.62)
		d.EarL.CFrame = cf * CFrame.new(-0.72, 1.05, -1.35) * CFrame.Angles(0, 0, math.rad(16))
		d.EarR.CFrame = cf * CFrame.new( 0.72, 1.05, -1.35) * CFrame.Angles(0, 0, math.rad(-16))
		d.Collar.CFrame = cf * CFrame.new(0, 0.35, -1.1)

		local wag = math.sin(elapsed * (isMoving and 18 or 8) + d.Phase) * math.rad(35)
		d.Tail.CFrame = cf * CFrame.new(0, 0.55, 1.55) * CFrame.Angles(math.rad(32), wag, 0)

		local legPos = {
			{ -0.48, -0.9, -0.85,  1 },
			{  0.48, -0.9, -0.85, -1 },
			{ -0.48, -0.9,  0.85, -1 },
			{  0.48, -0.9,  0.85,  1 },
		}
		for i, lp in ipairs(legPos) do
			d.Legs[i].CFrame = cf * CFrame.new(lp[1], lp[2], lp[3]) * CFrame.Angles(trot * lp[4] * math.rad(30), 0, 0)
		end
	end
end)
