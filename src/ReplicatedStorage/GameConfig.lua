-- GameConfig.lua (ReplicatedStorage/GameConfig)
-- Central configuration for Glendale Meteor Miners!
-- Easy to tweak prices, speeds, colors, and zone payouts in Roblox Studio.

local GameConfig = {}

GameConfig.StartingCredits = 0
GameConfig.BossIntervalSeconds = 95
GameConfig.MaxActiveMeteors = 46
GameConfig.MaxActiveSlimes = 18

-- Glendale neighborhood zones (X: West=-600 to East=+600, Z: North=-450 to South=+450)
GameConfig.Zones = {
	{
		Id = "Keppel",
		Name = "Mark Keppel Campus",
		MinX = -590, MaxX = -385,
		MinZ = -180, MaxZ = 180,
		Tier = 1,
		Color = Color3.fromRGB(70, 200, 255),
	},
	{
		Id = "HQ",
		Name = "Brand Blvd HQ Plaza",
		MinX = -150, MaxX = 150,
		MinZ = -70, MaxZ = 165,
		Tier = 0, -- Safe hub, no meteor spawns right on top of spawn pads
		Color = Color3.fromRGB(255, 215, 70),
	},
	{
		Id = "Nibley",
		Name = "Nibley Park",
		MinX = 370, MaxX = 585,
		MinZ = -230, MaxZ = 110,
		Tier = 3,
		Color = Color3.fromRGB(255, 200, 50),
	},
	{
		Id = "Verdugo",
		Name = "Verdugo Foothills",
		MinX = -570, MaxX = 570,
		MinZ = -435, MaxZ = -275,
		Tier = 4,
		Color = Color3.fromRGB(220, 90, 255),
	},
	{
		Id = "Neighborhood",
		Name = "Mountain St & Rossmoyne",
		MinX = -580, MaxX = 580,
		MinZ = -270, MaxZ = 420,
		Tier = 2,
		Color = Color3.fromRGB(175, 110, 255),
	},
}

-- 4 Tiers of Meteors across Glendale
GameConfig.MeteorTiers = {
	[1] = {
		Name = "Stardust Meteor",
		MaxHealth = 60,
		Reward = 35,
		Size = 6.5,
		RockColor = Color3.fromRGB(68, 74, 92),
		GlowColor = Color3.fromRGB(60, 215, 255),
	},
	[2] = {
		Name = "Nebula Crystal Meteor",
		MaxHealth = 140,
		Reward = 85,
		Size = 8.5,
		RockColor = Color3.fromRGB(62, 54, 82),
		GlowColor = Color3.fromRGB(190, 95, 255),
	},
	[3] = {
		Name = "Solar Gold Meteor",
		MaxHealth = 320,
		Reward = 210,
		Size = 11.0,
		RockColor = Color3.fromRGB(85, 65, 50),
		GlowColor = Color3.fromRGB(255, 205, 55),
	},
	[4] = {
		Name = "Verdugo Cosmic Mega-Meteor",
		MaxHealth = 650,
		Reward = 520,
		Size = 14.0,
		RockColor = Color3.fromRGB(48, 36, 68),
		GlowColor = Color3.fromRGB(255, 85, 215),
	},
}

-- Upgradable Mining Drills (Slot 1)
GameConfig.Drills = {
	{
		Id = 1,
		Name = "Astro Pickaxe",
		Cost = 0,
		Damage = 25,
		Cooldown = 0.35,
		Range = 18,
		Color = Color3.fromRGB(70, 210, 255),
		Desc = "Starter crystal mining tool.",
	},
	{
		Id = 2,
		Name = "Plasma Rotary Drill",
		Cost = 200,
		Damage = 55,
		Cooldown = 0.28,
		Range = 20,
		Color = Color3.fromRGB(95, 255, 130),
		Desc = "Spins faster and cracks Nebula meteors!",
	},
	{
		Id = 3,
		Name = "Hyper Laser Jackhammer",
		Cost = 750,
		Damage = 120,
		Cooldown = 0.24,
		Range = 23,
		Color = Color3.fromRGB(255, 195, 45),
		Desc = "Blasts through Solar meteors at Nibley Park.",
	},
	{
		Id = 4,
		Name = "Cosmic Core Breaker",
		Cost = 2200,
		Damage = 260,
		Cooldown = 0.20,
		Range = 26,
		Color = Color3.fromRGB(255, 75, 220),
		Desc = "Ultimate Verdugo Foothills mega-miner!",
	},
}

-- Upgradable Playful Non-Violent Blasters (Slot 2)
GameConfig.Blasters = {
	{
		Id = 1,
		Name = "Bubble Star-Popper",
		Cost = 0,
		Damage = 30,
		Cooldown = 0.35,
		Speed = 145,
		Projectiles = 1,
		SplashRadius = 0,
		Color = Color3.fromRGB(65, 225, 255),
		Desc = "Fires bouncy glowing energy bubbles!",
	},
	{
		Id = 2,
		Name = "Triple Slime-Zapper",
		Cost = 250,
		Damage = 32,
		Cooldown = 0.35,
		Speed = 160,
		Projectiles = 3,
		SplashRadius = 0,
		Color = Color3.fromRGB(115, 255, 110),
		Desc = "Launches 3 neon bubbles in a fun spread!",
	},
	{
		Id = 3,
		Name = "Solar Pulse Cannon",
		Cost = 900,
		Damage = 85,
		Cooldown = 0.26,
		Speed = 185,
		Projectiles = 1,
		SplashRadius = 8,
		Color = Color3.fromRGB(255, 185, 45),
		Desc = "Fast glowing star-orbs with mini shockwave!",
	},
	{
		Id = 4,
		Name = "Supernova Bubble Launcher",
		Cost = 2500,
		Damage = 165,
		Cooldown = 0.28,
		Speed = 195,
		Projectiles = 2,
		SplashRadius = 14,
		Color = Color3.fromRGB(255, 80, 235),
		Desc = "Giant cosmic star-orbs built for Boss Slimes!",
	},
}

-- Bigger & Better Drivable Vehicles!
GameConfig.Vehicles = {
	{
		Id = 1,
		Name = "Astro Quad Rover",
		Cost = 150,
		MaxSpeed = 56,
		BoostSpeed = 76,
		TurnSpeed = 2.6,
		MineDamage = 40,
		MineRadius = 11,
		BlasterDamage = 35,
		BlasterColor = Color3.fromRGB(70, 220, 255),
		BodyColor = Color3.fromRGB(235, 65, 55),
		AccentColor = Color3.fromRGB(255, 220, 75),
		Scale = 1.0,
		Seats = 1,
		Desc = "Fast, nimble 4-wheeler with a crystal scoop & bubble turret!",
	},
	{
		Id = 2,
		Name = "Glendale Scoop Truck",
		Cost = 550,
		MaxSpeed = 66,
		BoostSpeed = 88,
		TurnSpeed = 2.3,
		MineDamage = 95,
		MineRadius = 14,
		BlasterDamage = 60,
		BlasterColor = Color3.fromRGB(90, 255, 135),
		BodyColor = Color3.fromRGB(40, 145, 240),
		AccentColor = Color3.fromRGB(255, 155, 40),
		Scale = 1.35,
		Seats = 2,
		Desc = "2-seater pickup with wide front plow & twin star-poppers!",
	},
	{
		Id = 3,
		Name = "Heavy Mining Excavator",
		Cost = 1600,
		MaxSpeed = 76,
		BoostSpeed = 98,
		TurnSpeed = 2.0,
		MineDamage = 200,
		MineRadius = 18,
		BlasterDamage = 105,
		BlasterColor = Color3.fromRGB(255, 200, 45),
		BodyColor = Color3.fromRGB(245, 190, 35),
		AccentColor = Color3.fromRGB(55, 62, 74),
		Scale = 1.75,
		Seats = 2,
		Desc = "Giant industrial rig with twin spinning neon rock-drills!",
	},
	{
		Id = 4,
		Name = "Cosmic Mega-Rig Monster",
		Cost = 4200,
		MaxSpeed = 90,
		BoostSpeed = 118,
		TurnSpeed = 1.9,
		MineDamage = 420,
		MineRadius = 23,
		BlasterDamage = 185,
		BlasterColor = Color3.fromRGB(255, 80, 235),
		BodyColor = Color3.fromRGB(125, 55, 235),
		AccentColor = Color3.fromRGB(65, 240, 255),
		Scale = 2.25,
		Seats = 2,
		Desc = "Massive monster-truck crystal crusher with Supernova cannons!",
	},
}

-- Helper to determine which Glendale zone a position is in
function GameConfig.GetZoneAt(pos)
	-- Check specific landmark zones first (HQ, Keppel, Nibley, Verdugo), then fallback to Neighborhood
	for _, z in ipairs(GameConfig.Zones) do
		if z.Id ~= "Neighborhood" then
			if pos.X >= z.MinX and pos.X <= z.MaxX and pos.Z >= z.MinZ and pos.Z <= z.MaxZ then
				return z
			end
		end
	end
	return GameConfig.Zones[#GameConfig.Zones]
end

-- Exact ground height helper matching our Verdugo Foothills terrain slope!
function GameConfig.GetGroundY(x, z)
	-- Flat valley floor from South (+450) up to Foothill base (Z = -270)
	if z >= -270 then
		return 0
	end
	-- Gentle driveable ramp rising northward up into Verdugo Foothills (-270 to -430)
	local t = math.clamp((-270 - z) / 160, 0, 1)
	return t * 34
end

return GameConfig
