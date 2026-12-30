-- DogWalkingManager.server.lua (ServerScriptService/DogWalkingManager)
-- Neighborhood Dog-Walking Side Game!
-- v5.1: 22 friendly front-yard dogs (prevents server scarcity!), closes first-life
-- vehicle & surfing exploits, fixes 1.5x park toast copy, resets LastPos cleanly,
-- and uses 20Hz BulkMoveTo (skipping idle yard dogs for silky tablet FPS!).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PlayerState = require(ServerScriptService:WaitForChild("PlayerState"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ShopAction = Remotes:WaitForChild("ShopAction")
local VisualFX = Remotes:WaitForChild("VisualFX")

local dogsFolder = Instance.new("Folder")
dogsFolder.Name = "NeighborhoodDogs"
dogsFolder.Parent = workspace

-- AP-03: 5 Glendale K-9 Patrol Treat Hydrant Stations (matches build_rbxlx.py K9PatrolHydrants!)
local PATROL_HYDRANTS = {
	{ Id = "HQ",        Name = "Brand Blvd HQ Hydrant",     Pos = Vector3.new(52,   0,   64) },
	{ Id = "Keppel",    Name = "Mark Keppel K-9 Post",      Pos = Vector3.new(-416, 0,   95) },
	{ Id = "Nibley",    Name = "Nibley Park Trail Post",    Pos = Vector3.new(414,  0,  -28) },
	{ Id = "Rossmoyne", Name = "Rossmoyne Corner Hydrant",  Pos = Vector3.new(250,  0,  -58) },
	{ Id = "MidRidge",  Name = "Mid-Ridge Ranger Hydrant",  Pos = Vector3.new(158, 34, -444) },
}

-- AP-02: Per-breed silhouettes (BodyLen, BodyW, BodyH, LegH, HeadScale, PointyEars, TailUp)
local BREED_SHAPES = {
	Husky      = { BL = 3.05, BW = 1.62, BH = 1.42, LH = 1.25, HS = 1.10, Pointy = true,  TailUp = 58 },
	Shepherd   = { BL = 3.15, BW = 1.65, BH = 1.46, LH = 1.32, HS = 1.12, Pointy = true,  TailUp = 28 },
	Golden     = { BL = 2.95, BW = 1.62, BH = 1.40, LH = 1.20, HS = 1.08, Pointy = false, TailUp = 36 },
	Retriever  = { BL = 2.95, BW = 1.60, BH = 1.38, LH = 1.18, HS = 1.06, Pointy = false, TailUp = 36 },
	Lab        = { BL = 2.95, BW = 1.65, BH = 1.42, LH = 1.18, HS = 1.08, Pointy = false, TailUp = 32 },
	Boxer      = { BL = 2.85, BW = 1.68, BH = 1.48, LH = 1.24, HS = 1.06, Pointy = false, TailUp = 44 },
	Dalmatian  = { BL = 3.00, BW = 1.50, BH = 1.38, LH = 1.28, HS = 1.04, Pointy = false, TailUp = 34 },
	Collie     = { BL = 2.90, BW = 1.50, BH = 1.35, LH = 1.18, HS = 1.04, Pointy = true,  TailUp = 38 },
	Aussie     = { BL = 2.80, BW = 1.56, BH = 1.36, LH = 1.14, HS = 1.04, Pointy = false, TailUp = 40 },
	Doodle     = { BL = 2.75, BW = 1.62, BH = 1.42, LH = 1.15, HS = 1.06, Pointy = false, TailUp = 42 },
	Poodle     = { BL = 2.55, BW = 1.46, BH = 1.34, LH = 1.12, HS = 1.00, Pointy = false, TailUp = 52 },
	Shiba      = { BL = 2.45, BW = 1.42, BH = 1.25, LH = 1.02, HS = 0.98, Pointy = true,  TailUp = 68 },
	Beagle     = { BL = 2.45, BW = 1.42, BH = 1.22, LH = 0.95, HS = 0.96, Pointy = false, TailUp = 46 },
	Spaniel    = { BL = 2.45, BW = 1.44, BH = 1.22, LH = 0.92, HS = 0.96, Pointy = false, TailUp = 34 },
	Cavalier   = { BL = 2.30, BW = 1.36, BH = 1.16, LH = 0.85, HS = 0.92, Pointy = false, TailUp = 36 },
	Terrier    = { BL = 2.25, BW = 1.32, BH = 1.14, LH = 0.86, HS = 0.92, Pointy = true,  TailUp = 52 },
	Corgi      = { BL = 2.75, BW = 1.48, BH = 1.16, LH = 0.62, HS = 0.98, Pointy = true,  TailUp = 48 },
	Dachshund  = { BL = 3.25, BW = 1.18, BH = 1.02, LH = 0.56, HS = 0.88, Pointy = false, TailUp = 32 },
	Pug        = { BL = 2.05, BW = 1.48, BH = 1.22, LH = 0.78, HS = 0.96, Pointy = false, TailUp = 66 },
	Frenchie   = { BL = 2.08, BW = 1.46, BH = 1.20, LH = 0.80, HS = 0.96, Pointy = true,  TailUp = 44 },
	Pomeranian = { BL = 1.92, BW = 1.36, BH = 1.18, LH = 0.72, HS = 0.88, Pointy = true,  TailUp = 68 },
	Chihuahua  = { BL = 1.82, BW = 1.12, BH = 0.98, LH = 0.70, HS = 0.84, Pointy = true,  TailUp = 56 },
}

-- 22 cute V.S.A. Astro-Pups! Luna (Husky) is Squad Leader #1 stationed right outside Brand Blvd HQ!
local DOG_SPECS = {
	{ Name = "Luna",    Breed = "Husky",     X = -44,  Z = 56,   Fur = Color3.fromRGB(142, 152, 168), Ear = Color3.fromRGB(48, 54, 66),    Collar = Color3.fromRGB(36, 225, 215), SquadLeader = true },
	{ Name = "Max",     Breed = "Golden",    X = -310, Z = -185, Fur = Color3.fromRGB(230, 178, 86),  Ear = Color3.fromRGB(195, 140, 58),  Collar = Color3.fromRGB(235, 65, 65) },
	{ Name = "Biscuit", Breed = "Corgi",     X = -250, Z = -185, Fur = Color3.fromRGB(238, 152, 68),  Ear = Color3.fromRGB(250, 244, 232), Collar = Color3.fromRGB(65, 195, 255) },
	{ Name = "Koda",    Breed = "Husky",     X = -115, Z = -185, Fur = Color3.fromRGB(165, 174, 188), Ear = Color3.fromRGB(54, 60, 74),    Collar = Color3.fromRGB(180, 95, 255) },
	{ Name = "Mochi",   Breed = "Shiba",     X = -60,  Z = -185, Fur = Color3.fromRGB(228, 146, 74),  Ear = Color3.fromRGB(245, 235, 215), Collar = Color3.fromRGB(95, 235, 130) },
	{ Name = "Patch",   Breed = "Dalmatian", X = 60,   Z = -185, Fur = Color3.fromRGB(245, 245, 248), Ear = Color3.fromRGB(35, 38, 44),    Collar = Color3.fromRGB(255, 180, 40) },
	{ Name = "Daisy",   Breed = "Beagle",    X = 125,  Z = -185, Fur = Color3.fromRGB(190, 128, 72),  Ear = Color3.fromRGB(98, 62, 36),    Collar = Color3.fromRGB(255, 110, 185) },
	{ Name = "Rocky",   Breed = "Pug",       X = 258,  Z = -210, Fur = Color3.fromRGB(218, 196, 158), Ear = Color3.fromRGB(45, 42, 42),    Collar = Color3.fromRGB(70, 225, 210) },
	{ Name = "Shadow",  Breed = "Lab",       X = 258,  Z = -140, Fur = Color3.fromRGB(48, 52, 60),    Ear = Color3.fromRGB(32, 35, 42),    Collar = Color3.fromRGB(255, 215, 55) },
	{ Name = "Cooper",  Breed = "Spaniel",   X = 258,  Z = -15,  Fur = Color3.fromRGB(162, 98, 52),   Ear = Color3.fromRGB(115, 65, 32),   Collar = Color3.fromRGB(90, 165, 255) },
	{ Name = "Bella",   Breed = "Poodle",    X = 258,  Z = 65,   Fur = Color3.fromRGB(248, 242, 232), Ear = Color3.fromRGB(238, 222, 200), Collar = Color3.fromRGB(255, 95, 150) },
	{ Name = "Buddy",   Breed = "Terrier",   X = -282, Z = -15,  Fur = Color3.fromRGB(158, 134, 108), Ear = Color3.fromRGB(110, 88, 66),   Collar = Color3.fromRGB(95, 235, 120) },
	{ Name = "Coco",    Breed = "Dachshund", X = -282, Z = 65,   Fur = Color3.fromRGB(122, 72, 44),   Ear = Color3.fromRGB(85, 46, 26),    Collar = Color3.fromRGB(255, 165, 45) },
	{ Name = "Zeus",    Breed = "Shepherd",  X = -110, Z = 270,  Fur = Color3.fromRGB(178, 128, 70),  Ear = Color3.fromRGB(44, 40, 38),    Collar = Color3.fromRGB(235, 70, 70) },
	{ Name = "Pepper",  Breed = "Aussie",    X = 95,   Z = 270,  Fur = Color3.fromRGB(118, 124, 138), Ear = Color3.fromRGB(48, 50, 56),    Collar = Color3.fromRGB(65, 220, 255) },
	{ Name = "Peanut",  Breed = "Chihuahua", X = -310, Z = -160, Fur = Color3.fromRGB(235, 205, 145), Ear = Color3.fromRGB(195, 155, 100), Collar = Color3.fromRGB(255, 95, 115) },
	{ Name = "Waffles", Breed = "Doodle",    X = -250, Z = -160, Fur = Color3.fromRGB(215, 175, 125), Ear = Color3.fromRGB(185, 140, 92),  Collar = Color3.fromRGB(90, 225, 255) },
	{ Name = "Oreo",    Breed = "Collie",    X = 170,  Z = -160, Fur = Color3.fromRGB(40, 44, 52),    Ear = Color3.fromRGB(245, 245, 250), Collar = Color3.fromRGB(115, 245, 135) },
	{ Name = "Mango",   Breed = "Retriever", X = 105,  Z = -160, Fur = Color3.fromRGB(245, 185, 75),  Ear = Color3.fromRGB(215, 145, 50),  Collar = Color3.fromRGB(255, 130, 50) },
	{ Name = "Sunny",   Breed = "Pomeranian",X = -300, Z = 270,  Fur = Color3.fromRGB(250, 195, 95),  Ear = Color3.fromRGB(230, 165, 65),  Collar = Color3.fromRGB(235, 90, 225) },
	{ Name = "Milo",    Breed = "Boxer",     X = 295,  Z = 270,  Fur = Color3.fromRGB(175, 118, 72),  Ear = Color3.fromRGB(68, 45, 32),    Collar = Color3.fromRGB(70, 175, 255) },
	{ Name = "Nugget",  Breed = "Frenchie",  X = -260, Z = 368,  Fur = Color3.fromRGB(220, 200, 168), Ear = Color3.fromRGB(58, 52, 48),    Collar = Color3.fromRGB(255, 215, 65) },
}

local allDogs = {}
local playerWalkData = {}
local playerHydrantCds = {}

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

local function appendDogPose(parts, cframes, d, elapsed, isMoving, zeroG)
	local trot = isMoving and math.sin(elapsed * 14 + d.Phase) or 0
	local bounce = isMoving and math.abs(trot) * 0.25 or 0
	-- Playful Zero-G Moon-Hop float during Core-Golem Gravity Quakes!
	local floatY = zeroG and (1.1 + math.sin(elapsed * 5.2 + d.Phase) * 0.75) or 0
	local cf = CFrame.new(d.CurPos.X, d.CurPos.Y + bounce + floatY, d.CurPos.Z) * CFrame.Angles(0, d.Yaw, 0)

	local sh = d.Shape
	local hs = sh.HS
	local halfL = sh.BL * 0.5
	local halfW = sh.BW * 0.34
	local legY = -(sh.BH * 0.45 + sh.LH * 0.42)
	local headZ = -(halfL + 0.12 * hs)
	local headY = sh.BH * 0.58 + 0.12 * hs
	local earY = sh.Pointy and (headY + 0.52 * hs) or (headY + 0.12 * hs)
	local earTilt = sh.Pointy and 12 or 26

	local wag = math.sin(elapsed * (isMoving and 18 or 8) + d.Phase) * math.rad(35)
	table.insert(parts, d.Body);       table.insert(cframes, cf)
	table.insert(parts, d.Head);       table.insert(cframes, cf * CFrame.new(0, headY, headZ))
	table.insert(parts, d.Snout);      table.insert(cframes, cf * CFrame.new(0, headY - 0.18 * hs, headZ - 0.76 * hs))
	table.insert(parts, d.Nose);       table.insert(cframes, cf * CFrame.new(0, headY - 0.04 * hs, headZ - 1.12 * hs))
	table.insert(parts, d.EarL);       table.insert(cframes, cf * CFrame.new(-0.62 * hs, earY, headZ + 0.08 * hs) * CFrame.Angles(0, 0, math.rad(earTilt)))
	table.insert(parts, d.EarR);       table.insert(cframes, cf * CFrame.new( 0.62 * hs, earY, headZ + 0.08 * hs) * CFrame.Angles(0, 0, math.rad(-earTilt)))
	table.insert(parts, d.Collar);     table.insert(cframes, cf * CFrame.new(0, sh.BH * 0.28, -(halfL - 0.22)))
	table.insert(parts, d.Helmet);     table.insert(cframes, cf * CFrame.new(0, headY + 0.05 * hs, headZ - 0.22 * hs))
	table.insert(parts, d.HelmetRing); table.insert(cframes, cf * CFrame.new(0, headY - 0.62 * hs, headZ - 0.20 * hs) * CFrame.Angles(0, 0, math.rad(90)))
	table.insert(parts, d.Tail);       table.insert(cframes, cf * CFrame.new(0, sh.BH * 0.42, halfL + 0.22) * CFrame.Angles(math.rad(sh.TailUp), wag, 0))

	local legZFront = -(halfL - 0.48)
	local legZBack = halfL - 0.48
	local legCoords = {
		{ -halfW, legY, legZFront,  1 },
		{  halfW, legY, legZFront, -1 },
		{ -halfW, legY, legZBack,  -1 },
		{  halfW, legY, legZBack,   1 },
	}
	for i, lp in ipairs(legCoords) do
		table.insert(parts, d.Legs[i])
		table.insert(cframes, cf * CFrame.new(lp[1], lp[2], lp[3]) * CFrame.Angles(trot * lp[4] * math.rad(30), 0, 0))
	end
end

local function updateDogTag(dogState)
	local lbl = dogState.TagLabel
	if not lbl then return end
	if dogState.Walker then
		lbl.Text = "🐕 " .. dogState.Name .. " (Walking!)"
		lbl.TextColor3 = Color3.fromRGB(130, 255, 155)
	elseif dogState.SquadLeader then
		lbl.Text = "⭐ SQUAD LEADER • " .. dogState.Name .. " (Husky)"
		lbl.TextColor3 = Color3.fromRGB(110, 245, 255)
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

	dogState.CurPos = dogState.HomePos
	dogState.NeedsSnapHome = true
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
	wd.LastPos = nil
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
	if hum.SeatPart or (profile.InVehicleId or 0) > 0 then
		ShopAction:FireClient(player, "Toast", "Hop out of your vehicle to walk dogs!")
		return
	end

	local wd = playerWalkData[player]
	if not wd then
		wd = { Dogs = {}, LastPos = hrp.Position, DistAccum = 0 }
		playerWalkData[player] = wd
	end
	if #wd.Dogs == 0 then
		wd.LastPos = hrp.Position
		wd.DistAccum = 0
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
		"🚀 Walking Astro-Pup " .. dogState.Name .. "! (" .. tostring(#wd.Dogs) .. "/" .. tostring(maxDogs) .. ") Stroll town or Nibley Park (1.5x + 20% V.S.A. Sponsorship)!"
	)
end

-- Build all 22 lightweight cute V.S.A. Astro-Pups with per-breed silhouettes & pose them once!
local initParts, initCFrames = {}, {}
for _, spec in ipairs(DOG_SPECS) do
	local sh = BREED_SHAPES[spec.Breed] or BREED_SHAPES.Golden
	local hs = sh.HS
	local standY = sh.BH * 0.45 + sh.LH * 0.92
	local gy = GameConfig.GetGroundY(spec.X, spec.Z)
	local homePos = Vector3.new(spec.X, gy + standY, spec.Z)

	local model = Instance.new("Model")
	model.Name = "Dog_" .. spec.Name

	local body = makeDogPart(model, "Body", Vector3.new(sh.BW, sh.BH, sh.BL), spec.Fur)
	body.CFrame = CFrame.new(homePos)
	local head = makeDogPart(model, "Head", Vector3.new(1.35 * hs, 1.25 * hs, 1.35 * hs), spec.Fur)
	local snout = makeDogPart(model, "Snout", Vector3.new(0.75 * hs, 0.55 * hs, 0.70 * hs), Color3.fromRGB(245, 235, 222))
	local nose = makeDogPart(model, "Nose", Vector3.new(0.30 * hs, 0.22 * hs, 0.25 * hs), Color3.fromRGB(30, 30, 34))
	local earH = sh.Pointy and (0.78 * hs) or (0.72 * hs)
	local earL = makeDogPart(model, "EarL", Vector3.new(0.32 * hs, earH, 0.48 * hs), spec.Ear)
	local earR = makeDogPart(model, "EarR", Vector3.new(0.32 * hs, earH, 0.48 * hs), spec.Ear)
	local collar = makeDogPart(model, "Collar", Vector3.new(sh.BW + 0.06, 0.34, 0.42), spec.Collar, Enum.Material.Neon)
	local helmDiam = 2.88 * hs
	local helmet = makeDogPart(model, "Helmet", Vector3.new(helmDiam, helmDiam, helmDiam), Color3.fromRGB(210, 242, 255), Enum.Material.SmoothPlastic)
	helmet.Shape = Enum.PartType.Ball
	helmet.Transparency = 0.72
	helmet.Reflectance = 0.25
	helmet.CastShadow = false
	local ringDiam = 2.38 * hs
	local ringMat = spec.SquadLeader and Enum.Material.Neon or Enum.Material.Metal
	local ringCol = spec.SquadLeader and Color3.fromRGB(255, 212, 72) or Color3.fromRGB(245, 198, 72)
	local helmetRing = makeDogPart(model, "HelmetRing", Vector3.new(0.26 * hs, ringDiam, ringDiam), ringCol, ringMat)
	helmetRing.Shape = Enum.PartType.Cylinder
	helmetRing.CastShadow = false
	local tail = makeDogPart(model, "Tail", Vector3.new(0.34 * hs, 0.34 * hs, 1.08 * hs), spec.Ear)

	local legW = math.clamp(0.42 * hs, 0.30, 0.48)
	local legs = {}
	for i = 1, 4 do
		legs[i] = makeDogPart(model, "Leg" .. tostring(i), Vector3.new(legW, sh.LH, legW), spec.Fur)
	end

	local collarAtt = Instance.new("Attachment")
	collarAtt.Name = "CollarAtt"
	collarAtt.Parent = collar

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = spec.SquadLeader and ("Walk Squad Leader " .. spec.Name) or ("Walk " .. spec.Name)
	prompt.ObjectText = spec.SquadLeader and ("V.S.A. Astro-Pup Squad Leader (" .. spec.Breed .. ")") or ("V.S.A. Astro-Pup (" .. spec.Breed .. ")")
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = body

	local bb = Instance.new("BillboardGui")
	bb.Size = spec.SquadLeader and UDim2.new(0, 198, 0, 32) or UDim2.new(0, 145, 0, 28)
	bb.StudsOffset = Vector3.new(0, sh.BH * 0.6 + 2.0, 0)
	bb.MaxDistance = spec.SquadLeader and 85 or 65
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
		SquadLeader = spec.SquadLeader == true,
		Shape = sh,
		StandY = standY,
		Model = model,
		Body = body,
		Head = head,
		Snout = snout,
		Nose = nose,
		EarL = earL,
		EarR = earR,
		Collar = collar,
		CollarAtt = collarAtt,
		Helmet = helmet,
		HelmetRing = helmetRing,
		Tail = tail,
		Legs = legs,
		Prompt = prompt,
		TagLabel = lbl,
		HomePos = homePos,
		CurPos = homePos,
		Yaw = spec.SquadLeader and math.rad(-35) or (math.random() * 6.28),
		Phase = math.random() * 6.28,
		Walker = nil,
		LeashBeam = nil,
		PlayerAtt = nil,
		NeedsSnapHome = false,
	}
	updateDogTag(state)
	table.insert(allDogs, state)
	appendDogPose(initParts, initCFrames, state, 0, false, false)

	prompt.Triggered:Connect(function(player)
		attachDog(state, player)
	end)
end
if #initParts > 0 then
	workspace:BulkMoveTo(initParts, initCFrames, Enum.BulkMoveMode.FireCFrameChanged)
end

local function bindCharacter(player, char)
	returnAllDogsFor(player, nil)
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then
		hum.Seated:Connect(function(active)
			if active then
				returnAllDogsFor(player, "🐕 Astro-Pups returned home while you drive!")
			end
		end)
	end
end

local function hookPlayer(player)
	playerWalkData[player] = { Dogs = {}, LastPos = nil, DistAccum = 0, PatrolStreak = 0, LastHydrantTime = 0, LastHydrantId = nil }
	playerHydrantCds[player] = {}

	player:GetAttributeChangedSignal("RequestReturnDogs"):Connect(function()
		returnAllDogsFor(player, "All Astro-Pups returned happily to their yards!")
	end)

	player:GetAttributeChangedSignal("LeashLevel"):Connect(function()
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
		bindCharacter(player, char)
	end)
	-- Fix first-life vehicle exploit: hook existing character immediately!
	if player.Character then
		task.spawn(bindCharacter, player, player.Character)
	end
end

-- Attach lightweight floating signs to the 5 K-9 Patrol Treat Hydrants so kids spot them right away!
task.spawn(function()
	local gmap = workspace:WaitForChild("GlendaleMap", 15)
	local hydrantsFolder = gmap and gmap:WaitForChild("K9PatrolHydrants", 15)
	if not hydrantsFolder then return end
	for _, h in ipairs(PATROL_HYDRANTS) do
		local body = hydrantsFolder:FindFirstChild("Hydrant_" .. h.Id .. "_Body")
		if body and body:IsA("BasePart") then
			local bb = Instance.new("BillboardGui")
			bb.Name = "K9HydrantTag"
			bb.Size = UDim2.new(0, 152, 0, 26)
			bb.StudsOffset = Vector3.new(0, 4.2, 0)
			bb.MaxDistance = 75
			bb.Parent = body

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, 0, 1, 0)
			lbl.BackgroundColor3 = Color3.fromRGB(16, 26, 42)
			lbl.BackgroundTransparency = 0.22
			lbl.Text = "🐾 K-9 Treat Post"
			lbl.TextColor3 = Color3.fromRGB(110, 250, 220)
			lbl.TextStrokeTransparency = 0.25
			lbl.Font = Enum.Font.FredokaOne
			lbl.TextScaled = true
			lbl.Parent = bb
			local cr = Instance.new("UICorner")
			cr.CornerRadius = UDim.new(0, 6)
			cr.Parent = lbl
		end
	end
end)

Players.PlayerAdded:Connect(hookPlayer)
Players.PlayerRemoving:Connect(function(player)
	returnAllDogsFor(player, nil)
	playerWalkData[player] = nil
	playerHydrantCds[player] = nil
end)
for _, p in ipairs(Players:GetPlayers()) do
	hookPlayer(p)
end

-- Batched 20Hz dog animation + anti-vehicle/surfing distance payout + K-9 Patrol Treat Hydrants loop!
local elapsed = 0
local stepAccum = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	stepAccum += dt
	if stepAccum < 0.05 then return end
	local stepDt = stepAccum
	stepAccum = 0

	local now = os.clock()
	local zeroG = workspace:GetAttribute("ZeroGQuakeActive") == true

	-- 1. Track walking distance, pay out Dog-Walking Cash, and check 5 Glendale K-9 Patrol Hydrants (strictly on foot!)
	for player, wd in pairs(playerWalkData) do
		if #wd.Dogs > 0 and player.Parent == Players then
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local profile = PlayerState.Get(player)
			if hrp and hum then
				-- Hard safety check: if seated in any vehicle, return pups cleanly!
				if hum.SeatPart or (profile and (profile.InVehicleId or 0) > 0) then
					returnAllDogsFor(player, "🐕 Astro-Pups returned home while you drive!")
				else
					local lCfg = profile and GameConfig.Leashes[profile.LeashLevel] or GameConfig.Leashes[1]
					if wd.LastPos then
						local delta = Vector3.new(hrp.Position.X - wd.LastPos.X, 0, hrp.Position.Z - wd.LastPos.Z).Magnitude
						local speed = delta / math.max(stepDt, 0.01)
						-- Reject vehicle surfing & teleports while allowing F1+ Orbital Beacon WalkSpeed (~29 studs/s + net jitter)!
						local maxAllowed = workspace:GetAttribute("OrbitalBeaconActive") == true and 48 or 38
						if delta > 0.05 and speed <= maxAllowed then
							wd.DistAccum += delta
						end
					end
					wd.LastPos = hrp.Position

					if wd.DistAccum >= 42 then
						wd.DistAccum = 0
						local z = GameConfig.GetZoneAt(hrp.Position)
						local parkMult = (z.Id == "Nibley" or z.Id == "Keppel") and 1.5 or 1.0
						local payout = math.max(6, math.floor(6 * #wd.Dogs * lCfg.PayMultiplier * parkMult))
						PlayerState.GrantHappyPupBuff(player)
						local reason = parkMult > 1 and ("Park Stroll (" .. tostring(#wd.Dogs) .. " Astro-Pups) + 20% V.S.A. Sell!") or ""
						PlayerState.AddCredits(player, payout, hrp.Position + Vector3.new(0, 3, 0), reason)
					end

					-- AP-03: Check proximity to the 5 Glendale K-9 Patrol Treat Hydrants (60s per-post CD, distinct-post 1x->3x Patrol Streak!)
					local cds = playerHydrantCds[player]
					if not cds then
						cds = {}
						playerHydrantCds[player] = cds
					end
					for _, h in ipairs(PATROL_HYDRANTS) do
						local cdUntil = cds[h.Id] or 0
						if now >= cdUntil then
							local flatDist = Vector3.new(hrp.Position.X - h.Pos.X, 0, hrp.Position.Z - h.Pos.Z).Magnitude
							if flatDist <= 14 then
								local hGroundY = GameConfig.GetGroundY(h.Pos.X, h.Pos.Z)
								if math.abs(hrp.Position.Y - (hGroundY + 3)) <= 14 then
									cds[h.Id] = now + 60
									if (now - (wd.LastHydrantTime or 0)) <= 120 and wd.LastHydrantId ~= h.Id then
										wd.PatrolStreak = math.min(3, (wd.PatrolStreak or 0) + 1)
									else
										wd.PatrolStreak = 1
									end
									wd.LastHydrantId = h.Id
									wd.LastHydrantTime = now
									PlayerState.GrantHappyPupBuff(player)
									local bonus = math.max(12, math.floor(14 * #wd.Dogs * lCfg.PayMultiplier * wd.PatrolStreak))
									local fxPos = Vector3.new(h.Pos.X, hGroundY + 3.5, h.Pos.Z)
									PlayerState.AddCredits(
										player,
										bonus,
										fxPos,
										"🐾 " .. h.Name .. " (" .. tostring(wd.PatrolStreak) .. "x K-9 Streak) + 20% V.S.A. Sell!"
									)
									VisualFX:FireAllClients("MeteorBurst", {
										Position = fxPos,
										Color = Color3.fromRGB(70, 245, 210),
										Sfx = "HydrantTreat",
									})
								end
							end
						end
					end
				end
			end
		end
	end

	-- 2. Only replicate CFrames for actively walked dogs or dogs snapping home (zero idle replication storm!)
	local parts, cframes = {}, {}
	for _, d in ipairs(allDogs) do
		if d.Walker and d.Walker.Parent == Players then
			local isMoving = false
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
				local row = math.floor((slotIdx - 1) / 3)
				local col = ((slotIdx - 1) % 3) - math.min(total - 1, 2) * 0.5
				local offset = hrp.CFrame:VectorToWorldSpace(Vector3.new(col * 3.2, 0, 5.2 + row * 3.4))
				local desired = hrp.Position + offset
				local gy = GameConfig.GetGroundY(desired.X, desired.Z)
				local targetPos = Vector3.new(desired.X, gy + d.StandY, desired.Z)

				local toTarget = Vector3.new(targetPos.X - d.CurPos.X, 0, targetPos.Z - d.CurPos.Z)
				if toTarget.Magnitude > 55 then
					d.CurPos = targetPos
				elseif toTarget.Magnitude > 0.6 then
					isMoving = true
					d.CurPos = d.CurPos:Lerp(targetPos, math.clamp(stepDt * 7.0, 0, 1))
					d.Yaw = math.atan2(-toTarget.X, -toTarget.Z)
				end
			end
			appendDogPose(parts, cframes, d, elapsed, isMoving, zeroG)
		elseif d.NeedsSnapHome then
			d.NeedsSnapHome = false
			appendDogPose(parts, cframes, d, elapsed, false, false)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
