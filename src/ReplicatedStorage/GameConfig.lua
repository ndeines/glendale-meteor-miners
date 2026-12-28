-- GameConfig.lua (ReplicatedStorage/GameConfig)
-- Central configuration for Glendale Meteor Miners (v5.1 — Calibrated 25-Min Session Curve)!
-- 6 Meteor Tiers (with MinDamage), 20 Vehicles (Cargo + YieldMult), 20 Backpacks, 20 Drills,
-- 20 Blasters, 6 Balanced Dog Leashes, HQ Refinery Plot Upgrades, and Cosmic Rebirth!

local GameConfig = {}

GameConfig.StartingCash = 0
GameConfig.MaxActiveMeteors = 58
GameConfig.MaxActiveMonsters = 18
GameConfig.MaxDogsPerPlayerHardCap = 8
GameConfig.DriveInSellBonus = 1.25   -- +25% Cash when driving your vehicle onto HQ Sell Pad!
GameConfig.HappyPupSellBonus = 1.20  -- +20% Cash on HQ Sell when you've walked neighborhood dogs!

-- Glendale neighborhood & Verdugo Mountains zones (X: West=-600 to East=+600, Z: North=-900 to South=+450)
GameConfig.Zones = {
	{
		Id = "Keppel",
		Name = "Mark Keppel Campus",
		MinX = -590, MaxX = -385,
		MinZ = -180, MaxZ = 180,
		Tier = 1,
		Color = Color3.fromRGB(70, 205, 255),
	},
	{
		Id = "HQ",
		Name = "Brand Blvd HQ Plaza",
		MinX = -155, MaxX = 155,
		MinZ = -70, MaxZ = 150,
		Tier = 0,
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
		Id = "Observatory",
		Name = "V.S.A. Observatory Peak",
		MinX = -175, MaxX = 175,
		MinZ = -905, MaxZ = -730,
		Tier = 6,
		Color = Color3.fromRGB(75, 235, 220),
	},
	{
		Id = "Crater",
		Name = "Starfall Crater Sanctuary",
		MinX = -595, MaxX = -245,
		MinZ = -905, MaxZ = -730,
		Tier = 6,
		Color = Color3.fromRGB(245, 95, 240),
	},
	{
		Id = "Lookout",
		Name = "Tongva Radio Peak",
		MinX = 245, MaxX = 595,
		MinZ = -905, MaxZ = -730,
		Tier = 5,
		Color = Color3.fromRGB(255, 165, 55),
	},
	{
		Id = "UpperVerdugo",
		Name = "Verdugo High Ridge",
		MinX = -595, MaxX = 595,
		MinZ = -905, MaxZ = -530,
		Tier = 5,
		Color = Color3.fromRGB(255, 125, 175),
	},
	{
		Id = "Verdugo",
		Name = "Verdugo Foothills",
		MinX = -595, MaxX = 595,
		MinZ = -530, MaxZ = -270,
		Tier = 4,
		Color = Color3.fromRGB(220, 95, 255),
	},
	{
		Id = "Neighborhood",
		Name = "Mountain St & Rossmoyne",
		MinX = -580, MaxX = 580,
		MinZ = -270, MaxZ = 420,
		Tier = 2,
		Color = Color3.fromRGB(175, 120, 255),
	},
}

-- 6 METEOR TIERS (smooth 25-min curve + MinDamage tier gates + fractional piece yield!)
GameConfig.MeteorTiers = {
	[1] = {
		Name = "Stardust Meteor",
		MaxHealth = 60,
		PieceValue = 5,
		BasePieces = 8,
		MinDamage = 0,
		Size = 6.5,
		RockColor = Color3.fromRGB(68, 74, 92),
		GlowColor = Color3.fromRGB(60, 215, 255),
	},
	[2] = {
		Name = "Nebula Crystal Meteor",
		MaxHealth = 240,
		PieceValue = 9,
		BasePieces = 12,
		MinDamage = 0,
		Size = 8.4,
		RockColor = Color3.fromRGB(62, 54, 82),
		GlowColor = Color3.fromRGB(190, 95, 255),
	},
	[3] = {
		Name = "Solar Gold Meteor",
		MaxHealth = 900,
		PieceValue = 16,
		BasePieces = 16,
		MinDamage = 60,
		Size = 10.6,
		RockColor = Color3.fromRGB(85, 65, 50),
		GlowColor = Color3.fromRGB(255, 205, 55),
	},
	[4] = {
		Name = "Verdugo Cosmic Meteor",
		MaxHealth = 3400,
		PieceValue = 26,
		BasePieces = 22,
		MinDamage = 220,
		Size = 12.8,
		RockColor = Color3.fromRGB(48, 36, 68),
		GlowColor = Color3.fromRGB(255, 85, 215),
	},
	[5] = {
		Name = "Magma Monolith",
		MaxHealth = 12500,
		PieceValue = 42,
		BasePieces = 28,
		MinDamage = 1000,
		Size = 15.2,
		RockColor = Color3.fromRGB(46, 26, 26),
		GlowColor = Color3.fromRGB(255, 105, 35),
	},
	[6] = {
		Name = "Verdugo Rift Core",
		MaxHealth = 44000,
		PieceValue = 68,
		BasePieces = 36,
		MinDamage = 4000,
		Size = 17.5,
		RockColor = Color3.fromRGB(22, 18, 38),
		GlowColor = Color3.fromRGB(70, 255, 225),
	},
}

-- 20 UPGRADABLE BACKPACKS (10 pieces -> 2,000 pieces, smooth 25-min curve)
GameConfig.Backpacks = {
	{ Id = 1,  Name = "Starter Daypack",        Cost = 0,       Capacity = 10,   Scale = 0.85, Color = Color3.fromRGB(70, 155, 235),  Accent = Color3.fromRGB(240, 245, 255), Desc = "Holds 10 meteor pieces. Sell at HQ!" },
	{ Id = 2,  Name = "Schoolbook Satchel",     Cost = 50,      Capacity = 16,   Scale = 0.92, Color = Color3.fromRGB(235, 95, 70),   Accent = Color3.fromRGB(255, 220, 80),  Desc = "Roomy Keppel canvas pack." },
	{ Id = 3,  Name = "Scout Trail Pack",       Cost = 130,     Capacity = 24,   Scale = 0.98, Color = Color3.fromRGB(65, 190, 110),  Accent = Color3.fromRGB(230, 205, 125), Desc = "Reinforced stitching for rocky hauls." },
	{ Id = 4,  Name = "Miner's Canvas Duffel",  Cost = 290,     Capacity = 34,   Scale = 1.04, Color = Color3.fromRGB(235, 165, 45),  Accent = Color3.fromRGB(55, 62, 74),    Desc = "Heavy straps built for Nebula shards." },
	{ Id = 5,  Name = "Steel-Frame Rucksack",   Cost = 620,     Capacity = 48,   Scale = 1.10, Color = Color3.fromRGB(115, 130, 152), Accent = Color3.fromRGB(70, 220, 255),  Desc = "Internal metal frame carries more rock!" },
	{ Id = 6,  Name = "Quarry Cargo Pack",      Cost = 1250,    Capacity = 66,   Scale = 1.15, Color = Color3.fromRGB(240, 195, 40),  Accent = Color3.fromRGB(48, 52, 60),    Desc = "Industrial double-pocket rock sack." },
	{ Id = 7,  Name = "Cobalt Ore-Canister",    Cost = 2400,    Capacity = 90,   Scale = 1.20, Color = Color3.fromRGB(55, 125, 245),  Accent = Color3.fromRGB(125, 235, 255), Desc = "Pressurized crystal storage cylinder." },
	{ Id = 8,  Name = "Emerald Vault-Pack",     Cost = 4500,    Capacity = 120,  Scale = 1.24, Color = Color3.fromRGB(42, 195, 130),  Accent = Color3.fromRGB(160, 255, 185), Desc = "Auto-stacks crystal shards neatly." },
	{ Id = 9,  Name = "Crimson Crater-Tank",    Cost = 8200,    Capacity = 160,  Scale = 1.28, Color = Color3.fromRGB(220, 58, 72),   Accent = Color3.fromRGB(255, 185, 70),  Desc = "Heat-shielded twin-tank backpack." },
	{ Id = 10, Name = "Rossmoyne Mega-Crate",   Cost = 14500,   Capacity = 210,  Scale = 1.32, Color = Color3.fromRGB(160, 82, 235),  Accent = Color3.fromRGB(230, 185, 255), Desc = "Big glowing collector pod for long runs." },
	{ Id = 11, Name = "Titanium Hopper-Pack",   Cost = 25000,   Capacity = 275,  Scale = 1.36, Color = Color3.fromRGB(195, 210, 230), Accent = Color3.fromRGB(65, 215, 255),  Desc = "Lightweight aerospace alloy storage." },
	{ Id = 12, Name = "Solaris Twin-Silo",      Cost = 42000,   Capacity = 355,  Scale = 1.40, Color = Color3.fromRGB(250, 185, 40),  Accent = Color3.fromRGB(255, 245, 175), Desc = "Dual golden silos for Nibley Park hauls!" },
	{ Id = 13, Name = "Plasma Compressor-Bag",  Cost = 70000,   Capacity = 455,  Scale = 1.44, Color = Color3.fromRGB(50, 230, 200),  Accent = Color3.fromRGB(20, 40, 56),    Desc = "Shrinks meteor chunks using plasma fields." },
	{ Id = 14, Name = "Obsidian Deep-Vault",    Cost = 115000,  Capacity = 580,  Scale = 1.48, Color = Color3.fromRGB(36, 32, 48),    Accent = Color3.fromRGB(255, 80, 120),  Desc = "Armored dark-crystal containment unit." },
	{ Id = 15, Name = "Nebula Rift-Pack",       Cost = 185000,  Capacity = 730,  Scale = 1.52, Color = Color3.fromRGB(195, 70, 255),  Accent = Color3.fromRGB(95, 235, 255),  Desc = "Pocket-dimension crystal storage!" },
	{ Id = 16, Name = "Quantum Cube-Carrier",   Cost = 295000,  Capacity = 910,  Scale = 1.56, Color = Color3.fromRGB(70, 225, 255),  Accent = Color3.fromRGB(255, 255, 255), Desc = "Holds 910 meteor pieces on foot!" },
	{ Id = 17, Name = "Starforge Reactor-Pack", Cost = 465000,  Capacity = 1120, Scale = 1.60, Color = Color3.fromRGB(255, 110, 50),  Accent = Color3.fromRGB(255, 230, 80),  Desc = "Superheated gravity-storage core." },
	{ Id = 18, Name = "Hyper-Void Singularity", Cost = 730000,  Capacity = 1370, Scale = 1.64, Color = Color3.fromRGB(115, 45, 235),  Accent = Color3.fromRGB(255, 90, 230),  Desc = "Compresses whole boulders effortlessly." },
	{ Id = 19, Name = "Supernova Star-Vault",   Cost = 1150000, Capacity = 1660, Scale = 1.68, Color = Color3.fromRGB(255, 210, 55),  Accent = Color3.fromRGB(95, 240, 255),  Desc = "Radiant cosmic mega-vault." },
	{ Id = 20, Name = "Infinity Galaxy Pack",   Cost = 1800000, Capacity = 2000, Scale = 1.72, Color = Color3.fromRGB(28, 30, 48),    Accent = Color3.fromRGB(80, 255, 230),  Desc = "Ultimate Tier-20 2,000-piece backpack!" },
}

-- 20 UPGRADABLE MINING DRILLS (with YieldMult so stronger drills ALWAYS scoop more pieces!)
GameConfig.Drills = {
	{ Id = 1,  Name = "Astro Pickaxe",          Cost = 0,       Damage = 25,    YieldMult = 1.0,  Cooldown = 0.36, Range = 18, Style = 1, Color = Color3.fromRGB(70, 210, 255),  Desc = "Starter crystal mining pickaxe." },
	{ Id = 2,  Name = "Copper Rock-Chipper",    Cost = 75,      Damage = 40,    YieldMult = 1.15, Cooldown = 0.34, Range = 18, Style = 1, Color = Color3.fromRGB(235, 145, 75),  Desc = "Faster swings + 1.15x piece yield." },
	{ Id = 3,  Name = "Emerald Shard-Pick",     Cost = 190,     Damage = 65,    YieldMult = 1.32, Cooldown = 0.32, Range = 19, Style = 1, Color = Color3.fromRGB(75, 235, 130),  Desc = "Unlocks Tier-3 Solar Gold meteors!" },
	{ Id = 4,  Name = "Cobalt Spike-Hammer",    Cost = 420,     Damage = 100,   YieldMult = 1.50, Cooldown = 0.31, Range = 19, Style = 1, Color = Color3.fromRGB(65, 135, 255),  Desc = "Heavy impact cracks Nebula shells." },
	{ Id = 5,  Name = "Plasma Rotary Drill",    Cost = 880,     Damage = 155,   YieldMult = 1.72, Cooldown = 0.29, Range = 20, Style = 2, Color = Color3.fromRGB(115, 255, 120), Desc = "Spinning plasma bit scoops 1.72x!" },
	{ Id = 6,  Name = "Amber Auger Drill",      Cost = 1750,    Damage = 235,   YieldMult = 1.98, Cooldown = 0.28, Range = 20, Style = 2, Color = Color3.fromRGB(255, 185, 45),  Desc = "Unlocks Tier-4 Verdugo Cosmic rocks!" },
	{ Id = 7,  Name = "Crimson Core-Borer",     Cost = 3300,    Damage = 350,   YieldMult = 2.28, Cooldown = 0.27, Range = 21, Style = 2, Color = Color3.fromRGB(255, 80, 95),   Desc = "Superheated ruby drill tip." },
	{ Id = 8,  Name = "Cryo Frost-Auger",       Cost = 6100,    Damage = 520,   YieldMult = 2.62, Cooldown = 0.26, Range = 21, Style = 2, Color = Color3.fromRGB(130, 240, 255), Desc = "Freezes & shatters Solar rock cleanly." },
	{ Id = 9,  Name = "Volt Jackhammer",        Cost = 11000,   Damage = 760,   YieldMult = 3.00, Cooldown = 0.25, Range = 22, Style = 3, Color = Color3.fromRGB(255, 245, 75),  Desc = "Electric twin-piston rock breaker!" },
	{ Id = 10, Name = "Hyper Laser Hammer",     Cost = 19500,   Damage = 1100,  YieldMult = 3.45, Cooldown = 0.24, Range = 22, Style = 3, Color = Color3.fromRGB(255, 130, 45),  Desc = "Unlocks Tier-5 Magma Monoliths!" },
	{ Id = 11, Name = "Obsidian Quarry-Ripper", Cost = 34000,   Damage = 1600,  YieldMult = 3.95, Cooldown = 0.23, Range = 23, Style = 3, Color = Color3.fromRGB(165, 95, 255),  Desc = "Forged from dark crater shards." },
	{ Id = 12, Name = "Titanium Pulse-Drill",   Cost = 58000,   Damage = 2300,  YieldMult = 4.50, Cooldown = 0.22, Range = 23, Style = 3, Color = Color3.fromRGB(210, 225, 245), Desc = "Industrial Verdugo quarry tech." },
	{ Id = 13, Name = "Magma Thermal-Lance",    Cost = 96000,   Damage = 3300,  YieldMult = 5.15, Cooldown = 0.21, Range = 24, Style = 4, Color = Color3.fromRGB(255, 95, 35),   Desc = "Slices through T5 Magma Monoliths!" },
	{ Id = 14, Name = "Nebula Saw-Blade",       Cost = 155000,  Damage = 4700,  YieldMult = 5.90, Cooldown = 0.20, Range = 24, Style = 4, Color = Color3.fromRGB(220, 75, 255),  Desc = "Unlocks Tier-6 Verdugo Rift Cores!" },
	{ Id = 15, Name = "Quantum Phase-Breaker",  Cost = 250000,  Damage = 6700,  YieldMult = 6.75, Cooldown = 0.19, Range = 25, Style = 4, Color = Color3.fromRGB(60, 255, 210),  Desc = "Vibrates huge monoliths apart." },
	{ Id = 16, Name = "Solaris Beam-Excavator", Cost = 400000,  Damage = 9400,  YieldMult = 7.70, Cooldown = 0.18, Range = 25, Style = 4, Color = Color3.fromRGB(255, 215, 50),  Desc = "Harnessed sun-beam mining wand." },
	{ Id = 17, Name = "Void Rift-Cleaver",      Cost = 630000,  Damage = 13000, YieldMult = 8.80, Cooldown = 0.18, Range = 26, Style = 5, Color = Color3.fromRGB(145, 55, 255),  Desc = "Cracks T6 Verdugo Rift Cores fast!" },
	{ Id = 18, Name = "Starforge Mega-Drill",   Cost = 990000,  Damage = 18000, YieldMult = 10.0, Cooldown = 0.17, Range = 27, Style = 5, Color = Color3.fromRGB(255, 90, 185),  Desc = "Triple-core legendary star miner." },
	{ Id = 19, Name = "Supernova Core-Crusher", Cost = 1550000, Damage = 24500, YieldMult = 11.4, Cooldown = 0.16, Range = 28, Style = 5, Color = Color3.fromRGB(85, 235, 255),  Desc = "Shatters summit cores in a flash!" },
	{ Id = 20, Name = "Galaxy World-Cracker",   Cost = 2400000, Damage = 34000, YieldMult = 13.0, Cooldown = 0.15, Range = 30, Style = 5, Color = Color3.fromRGB(255, 230, 90),  Desc = "Ultimate Tier-20 13x cosmic miner!" },
}

-- 20 UPGRADABLE PLAYFUL NON-VIOLENT BLASTERS (strictly for Monsters & Dread Titan — cannot mine meteors!)
GameConfig.Blasters = {
	{ Id = 1,  Name = "Bubble Star-Popper",     Cost = 0,       Damage = 30,   Cooldown = 0.35, Speed = 150, Projectiles = 1, SplashRadius = 0,  Style = 1, Color = Color3.fromRGB(65, 225, 255),  Desc = "Playful glowing bubbles for monsters!" },
	{ Id = 2,  Name = "Citrus Fizz-Launcher",   Cost = 85,      Damage = 44,   Cooldown = 0.33, Speed = 155, Projectiles = 1, SplashRadius = 0,  Style = 1, Color = Color3.fromRGB(255, 195, 55),  Desc = "Snappy orange star-bolts." },
	{ Id = 3,  Name = "Twin Spark-Blaster",     Cost = 220,     Damage = 34,   Cooldown = 0.34, Speed = 160, Projectiles = 2, SplashRadius = 0,  Style = 1, Color = Color3.fromRGB(95, 255, 140),  Desc = "Fires 2 bouncy plasma orbs at once!" },
	{ Id = 4,  Name = "Frost Pop-Blaster",      Cost = 480,     Damage = 75,   Cooldown = 0.31, Speed = 165, Projectiles = 1, SplashRadius = 4,  Style = 1, Color = Color3.fromRGB(130, 235, 255), Desc = "Chilly star-orb with mini pop splash." },
	{ Id = 5,  Name = "Triple Slime-Zapper",    Cost = 1000,    Damage = 42,   Cooldown = 0.33, Speed = 168, Projectiles = 3, SplashRadius = 0,  Style = 2, Color = Color3.fromRGB(120, 255, 95),  Desc = "Wide 3-orb scatter for groups!" },
	{ Id = 6,  Name = "Crimson Comet-Slinger",  Cost = 2000,    Damage = 130,  Cooldown = 0.29, Speed = 175, Projectiles = 1, SplashRadius = 6,  Style = 2, Color = Color3.fromRGB(255, 85, 105),  Desc = "Fast fiery comet ball." },
	{ Id = 7,  Name = "Prism Tri-Beam",         Cost = 3800,    Damage = 64,   Cooldown = 0.30, Speed = 178, Projectiles = 3, SplashRadius = 4,  Style = 2, Color = Color3.fromRGB(215, 105, 255), Desc = "3 sparkling crystal bolts!" },
	{ Id = 8,  Name = "Thunder Pulse-Launcher", Cost = 7000,    Damage = 220,  Cooldown = 0.27, Speed = 185, Projectiles = 1, SplashRadius = 8,  Style = 2, Color = Color3.fromRGB(255, 245, 70),  Desc = "High-voltage shockwave sphere." },
	{ Id = 9,  Name = "Solar Burst-Cannon",     Cost = 12500,   Damage = 155,  Cooldown = 0.28, Speed = 188, Projectiles = 2, SplashRadius = 8,  Style = 3, Color = Color3.fromRGB(255, 165, 40),  Desc = "Twin solar orbs that pop wide!" },
	{ Id = 10, Name = "Quad Nebula-Scatter",    Cost = 22000,   Damage = 105,  Cooldown = 0.30, Speed = 185, Projectiles = 4, SplashRadius = 5,  Style = 3, Color = Color3.fromRGB(185, 85, 255),  Desc = "4-way neon wave launcher." },
	{ Id = 11, Name = "Plasma Nova-Mortar",     Cost = 38000,   Damage = 440,  Cooldown = 0.28, Speed = 180, Projectiles = 1, SplashRadius = 13, Style = 3, Color = Color3.fromRGB(60, 255, 220),  Desc = "Big splashing energy ring!" },
	{ Id = 12, Name = "Twin Comet-Blaster",     Cost = 65000,   Damage = 290,  Cooldown = 0.25, Speed = 195, Projectiles = 2, SplashRadius = 9,  Style = 3, Color = Color3.fromRGB(255, 105, 60),  Desc = "Rapid-fire double comet cannon." },
	{ Id = 13, Name = "Hyper Star-Shredder",    Cost = 108000,  Damage = 240,  Cooldown = 0.23, Speed = 200, Projectiles = 3, SplashRadius = 8,  Style = 4, Color = Color3.fromRGB(90, 215, 255),  Desc = "Fast triple-bolt monster stopper!" },
	{ Id = 14, Name = "Void Vortex-Launcher",   Cost = 175000,  Damage = 880,  Cooldown = 0.26, Speed = 190, Projectiles = 1, SplashRadius = 16, Style = 4, Color = Color3.fromRGB(150, 60, 255),  Desc = "Huge dark-violet gravity pop!" },
	{ Id = 15, Name = "Meteor Storm-Slinger",   Cost = 280000,  Damage = 320,  Cooldown = 0.24, Speed = 200, Projectiles = 4, SplashRadius = 9,  Style = 4, Color = Color3.fromRGB(255, 185, 50),  Desc = "Fires 4 mini-meteors every shot." },
	{ Id = 16, Name = "Supernova Twin-Cannon",  Cost = 445000,  Damage = 780,  Cooldown = 0.23, Speed = 205, Projectiles = 2, SplashRadius = 14, Style = 4, Color = Color3.fromRGB(255, 80, 220),  Desc = "Built to stabilize the Seismic Core-Golem!" },
	{ Id = 17, Name = "Penta-Prism Blaster",    Cost = 700000,  Damage = 440,  Cooldown = 0.24, Speed = 210, Projectiles = 5, SplashRadius = 9,  Style = 5, Color = Color3.fromRGB(80, 255, 190),  Desc = "5-orb rainbow fan blast!" },
	{ Id = 18, Name = "Astral Flare-Bazooka",   Cost = 1100000, Damage = 2250, Cooldown = 0.25, Speed = 215, Projectiles = 1, SplashRadius = 20, Style = 5, Color = Color3.fromRGB(255, 215, 65),  Desc = "Massive sun-flare shockwave orb!" },
	{ Id = 19, Name = "Cosmic Overdrive-Tri",   Cost = 1700000, Damage = 1150, Cooldown = 0.21, Speed = 220, Projectiles = 3, SplashRadius = 15, Style = 5, Color = Color3.fromRGB(95, 235, 255),  Desc = "Triple overdrive star-orbs." },
	{ Id = 20, Name = "Singularity Star-Cannon",Cost = 2600000, Damage = 1850, Cooldown = 0.20, Speed = 230, Projectiles = 3, SplashRadius = 20, Style = 5, Color = Color3.fromRGB(255, 95, 240),  Desc = "Ultimate Tier-20 Boss obliterator!" },
}

-- 20 BIGGER & BETTER DRIVABLE VEHICLES (Calibrated 25-Min Progression Curve!)
GameConfig.Vehicles = {
	-- Class 1: Light Quads & Buggies (1 seat)
	{ Id = 1,  Class = "Quad",      Name = "Astro Quad Rover",       Cost = 120,     StorageCapacity = 22,   YieldMult = 1.2,  MaxSpeed = 54,  BoostSpeed = 72,  TurnSpeed = 2.7, MineDamage = 42,    MineRadius = 11, BlasterDamage = 35,   Scale = 0.95, Seats = 1, BodyColor = Color3.fromRGB(230, 62, 55),  AccentColor = Color3.fromRGB(255, 215, 65),  BlasterColor = Color3.fromRGB(70, 225, 255),  Desc = "Zippy 4-wheeler (+22 Cargo, 1.2x Scoop)!" },
	{ Id = 2,  Class = "Quad",      Name = "Canyon Trail-Trike",     Cost = 310,     StorageCapacity = 34,   YieldMult = 1.4,  MaxSpeed = 58,  BoostSpeed = 78,  TurnSpeed = 2.7, MineDamage = 68,    MineRadius = 12, BlasterDamage = 50,   Scale = 1.02, Seats = 1, BodyColor = Color3.fromRGB(245, 130, 35), AccentColor = Color3.fromRGB(50, 56, 68),    BlasterColor = Color3.fromRGB(255, 200, 50),  Desc = "Unlocks T3 Solar Gold plowing!" },
	{ Id = 3,  Class = "Quad",      Name = "Verdugo Dune-Buggy",     Cost = 680,     StorageCapacity = 50,   YieldMult = 1.65, MaxSpeed = 62,  BoostSpeed = 84,  TurnSpeed = 2.6, MineDamage = 105,   MineRadius = 13, BlasterDamage = 70,   Scale = 1.10, Seats = 1, BodyColor = Color3.fromRGB(55, 195, 110), AccentColor = Color3.fromRGB(240, 245, 250), BlasterColor = Color3.fromRGB(95, 255, 145),  Desc = "Foothill speedster with 50-piece bin." },
	{ Id = 4,  Class = "Quad",      Name = "Turbo Comet-Kart",       Cost = 1400,    StorageCapacity = 72,   YieldMult = 1.95, MaxSpeed = 68,  BoostSpeed = 92,  TurnSpeed = 2.8, MineDamage = 160,   MineRadius = 13, BlasterDamage = 95,   Scale = 1.16, Seats = 1, BodyColor = Color3.fromRGB(60, 155, 250), AccentColor = Color3.fromRGB(255, 220, 60),  BlasterColor = Color3.fromRGB(90, 230, 255),  Desc = "Fast street racer with plasma bumper!" },

	-- Class 2: Scoop Trucks & 4x4 Haulers (2 seats)
	{ Id = 5,  Class = "Truck",     Name = "Glendale Scoop Truck",   Cost = 2750,    StorageCapacity = 100,  YieldMult = 2.3,  MaxSpeed = 66,  BoostSpeed = 88,  TurnSpeed = 2.3, MineDamage = 240,   MineRadius = 15, BlasterDamage = 130,  Scale = 1.30, Seats = 2, BodyColor = Color3.fromRGB(40, 140, 235), AccentColor = Color3.fromRGB(255, 155, 40),  BlasterColor = Color3.fromRGB(90, 255, 135),  Desc = "2-seater pickup! Unlocks T4 Verdugo!" },
	{ Id = 6,  Class = "Truck",     Name = "Rossmoyne 4x4 Hauler",   Cost = 5200,    StorageCapacity = 138,  YieldMult = 2.7,  MaxSpeed = 69,  BoostSpeed = 92,  TurnSpeed = 2.3, MineDamage = 360,   MineRadius = 16, BlasterDamage = 175,  Scale = 1.38, Seats = 2, BodyColor = Color3.fromRGB(215, 55, 65),  AccentColor = Color3.fromRGB(235, 235, 240), BlasterColor = Color3.fromRGB(255, 110, 90),  Desc = "Heavy-duty off-road hauler for hill runs." },
	{ Id = 7,  Class = "Truck",     Name = "Armored Utility Rig",    Cost = 9600,    StorageCapacity = 188,  YieldMult = 3.15, MaxSpeed = 72,  BoostSpeed = 96,  TurnSpeed = 2.2, MineDamage = 530,   MineRadius = 16, BlasterDamage = 230,  Scale = 1.46, Seats = 2, BodyColor = Color3.fromRGB(68, 86, 110),  AccentColor = Color3.fromRGB(255, 200, 50),  BlasterColor = Color3.fromRGB(255, 215, 70),  Desc = "Reinforced steel scoop & deep hopper." },
	{ Id = 8,  Class = "Truck",     Name = "Twin-Turbine Crusher",   Cost = 17200,   StorageCapacity = 250,  YieldMult = 3.65, MaxSpeed = 76,  BoostSpeed = 102, TurnSpeed = 2.2, MineDamage = 780,   MineRadius = 17, BlasterDamage = 300,  Scale = 1.54, Seats = 2, BodyColor = Color3.fromRGB(145, 70, 230), AccentColor = Color3.fromRGB(70, 235, 255),  BlasterColor = Color3.fromRGB(185, 100, 255), Desc = "Turbo-charged crystal collector truck!" },

	-- Class 3: Heavy Excavators & Bulldozers (2 seats)
	{ Id = 9,  Class = "Excavator", Name = "Heavy Mining Excavator", Cost = 30000,   StorageCapacity = 330,  YieldMult = 4.25, MaxSpeed = 74,  BoostSpeed = 98,  TurnSpeed = 2.0, MineDamage = 1150,  MineRadius = 19, BlasterDamage = 390,  Scale = 1.66, Seats = 2, BodyColor = Color3.fromRGB(245, 188, 32), AccentColor = Color3.fromRGB(48, 54, 66),    BlasterColor = Color3.fromRGB(255, 205, 45),  Desc = "Unlocks T5 Magma Monoliths!" },
	{ Id = 10, Class = "Excavator", Name = "Verdugo Bulldozer",      Cost = 52000,   StorageCapacity = 430,  YieldMult = 4.95, MaxSpeed = 76,  BoostSpeed = 102, TurnSpeed = 2.0, MineDamage = 1650,  MineRadius = 20, BlasterDamage = 500,  Scale = 1.74, Seats = 2, BodyColor = Color3.fromRGB(235, 110, 35), AccentColor = Color3.fromRGB(55, 58, 66),    BlasterColor = Color3.fromRGB(255, 120, 45),  Desc = "Massive blade clears entire clusters." },
	{ Id = 11, Class = "Excavator", Name = "Quarry Drill-Dozer",     Cost = 88000,   StorageCapacity = 560,  YieldMult = 5.75, MaxSpeed = 79,  BoostSpeed = 106, TurnSpeed = 2.0, MineDamage = 2400,  MineRadius = 21, BlasterDamage = 640,  Scale = 1.82, Seats = 2, BodyColor = Color3.fromRGB(45, 165, 145), AccentColor = Color3.fromRGB(245, 210, 55),  BlasterColor = Color3.fromRGB(70, 255, 215),  Desc = "Triple neon drills shred Cosmic rocks!" },
	{ Id = 12, Class = "Excavator", Name = "Mega Bore Crawler",      Cost = 145000,  StorageCapacity = 720,  YieldMult = 6.65, MaxSpeed = 82,  BoostSpeed = 110, TurnSpeed = 1.9, MineDamage = 3450,  MineRadius = 22, BlasterDamage = 820,  Scale = 1.90, Seats = 2, BodyColor = Color3.fromRGB(190, 45, 65),  AccentColor = Color3.fromRGB(250, 205, 55),  BlasterColor = Color3.fromRGB(255, 85, 115),  Desc = "Armored quarry fortress on wheels." },

	-- Class 4: Giant Monster Trucks & Siege Rigs (2 seats, Twin Cannons!)
	{ Id = 13, Class = "Monster",   Name = "Cosmic Monster-Truck",   Cost = 235000,  StorageCapacity = 920,  YieldMult = 7.7,  MaxSpeed = 86,  BoostSpeed = 116, TurnSpeed = 2.0, MineDamage = 4950,  MineRadius = 23, BlasterDamage = 1050, Scale = 2.02, Seats = 2, BodyColor = Color3.fromRGB(125, 55, 235), AccentColor = Color3.fromRGB(65, 240, 255),  BlasterColor = Color3.fromRGB(255, 80, 235),  Desc = "Twin cannons! Unlocks T6 Rift Cores!" },
	{ Id = 14, Class = "Monster",   Name = "Titan Crusher 6x6",      Cost = 380000,  StorageCapacity = 1170, YieldMult = 8.9,  MaxSpeed = 89,  BoostSpeed = 120, TurnSpeed = 1.9, MineDamage = 7000,  MineRadius = 24, BlasterDamage = 1350, Scale = 2.12, Seats = 2, BodyColor = Color3.fromRGB(38, 125, 215), AccentColor = Color3.fromRGB(255, 215, 55),  BlasterColor = Color3.fromRGB(85, 215, 255),  Desc = "Six-wheel beast built for Verdugo ramps!" },
	{ Id = 15, Class = "Monster",   Name = "Volcanic Mega-Crawler",  Cost = 600000,  StorageCapacity = 1480, YieldMult = 10.3, MaxSpeed = 92,  BoostSpeed = 124, TurnSpeed = 1.9, MineDamage = 9900,  MineRadius = 25, BlasterDamage = 1750, Scale = 2.20, Seats = 2, BodyColor = Color3.fromRGB(50, 42, 46),   AccentColor = Color3.fromRGB(255, 95, 30),   BlasterColor = Color3.fromRGB(255, 115, 35),  Desc = "Magma-trimmed rig with twin turrets." },
	{ Id = 16, Class = "Monster",   Name = "Hyper-Tread Juggernaut", Cost = 940000,  StorageCapacity = 1860, YieldMult = 11.9, MaxSpeed = 95,  BoostSpeed = 128, TurnSpeed = 1.9, MineDamage = 13800, MineRadius = 26, BlasterDamage = 2250, Scale = 2.28, Seats = 2, BodyColor = Color3.fromRGB(35, 165, 95),  AccentColor = Color3.fromRGB(30, 35, 45),    BlasterColor = Color3.fromRGB(90, 255, 140),  Desc = "Unstoppable armored monster hauler." },

	-- Class 5: Sci-Fi Hover-Tanks & Mega-Rigs (2 seats, Twin Cannons!)
	{ Id = 17, Class = "HoverRig",  Name = "Starlight Hover-Tank",   Cost = 1450000, StorageCapacity = 2320, YieldMult = 13.7, MaxSpeed = 100, BoostSpeed = 135, TurnSpeed = 2.1, MineDamage = 19200, MineRadius = 27, BlasterDamage = 2900, Scale = 2.34, Seats = 2, BodyColor = Color3.fromRGB(230, 238, 250),AccentColor = Color3.fromRGB(55, 185, 255),  BlasterColor = Color3.fromRGB(80, 230, 255),  Desc = "Sci-fi thruster rig (2,320 Cargo)!" },
	{ Id = 18, Class = "HoverRig",  Name = "Nebula Dreadnought",     Cost = 2250000, StorageCapacity = 2880, YieldMult = 15.8, MaxSpeed = 105, BoostSpeed = 142, TurnSpeed = 2.1, MineDamage = 26500, MineRadius = 28, BlasterDamage = 3750, Scale = 2.40, Seats = 2, BodyColor = Color3.fromRGB(68, 35, 120),  AccentColor = Color3.fromRGB(255, 80, 215),  BlasterColor = Color3.fromRGB(240, 95, 255),  Desc = "Massive dual-cannon plasma mothership." },
	{ Id = 19, Class = "HoverRig",  Name = "Solaris Leviathan Rig",  Cost = 3400000, StorageCapacity = 3550, YieldMult = 18.2, MaxSpeed = 110, BoostSpeed = 148, TurnSpeed = 2.1, MineDamage = 36500, MineRadius = 30, BlasterDamage = 4850, Scale = 2.46, Seats = 2, BodyColor = Color3.fromRGB(245, 185, 40), AccentColor = Color3.fromRGB(255, 250, 220), BlasterColor = Color3.fromRGB(255, 225, 70),  Desc = "Golden titan built for T6 Rift Cores!" },
	{ Id = 20, Class = "HoverRig",  Name = "Omega Galaxy Mega-Rig",  Cost = 5200000, StorageCapacity = 4400, YieldMult = 21.0, MaxSpeed = 118, BoostSpeed = 160, TurnSpeed = 2.2, MineDamage = 50000, MineRadius = 32, BlasterDamage = 6500, Scale = 2.55, Seats = 2, BodyColor = Color3.fromRGB(28, 30, 48),   AccentColor = Color3.fromRGB(70, 255, 235),  BlasterColor = Color3.fromRGB(255, 90, 240),  Desc = "Ultimate Tier-20 21x Scoop Fortress!" },
}

-- 6 V.S.A. ASTRO-PUP LEASHES (complementary side-hustle + triggers +20% V.S.A. Sponsorship Launch Bay Bonus!)
GameConfig.Leashes = {
	{ Id = 1, Name = "Starter Rope Leash",      Cost = 0,     MaxDogs = 1, PayMultiplier = 1.0,  Color = Color3.fromRGB(235, 195, 110), Desc = "Walk 1 Astro-Pup (+20% V.S.A. Sell Bonus)!" },
	{ Id = 2, Name = "Twin Nylon Lead",         Cost = 180,   MaxDogs = 2, PayMultiplier = 1.25, Color = Color3.fromRGB(70, 200, 255),  Desc = "Walk 2 Astro-Pups at once (1.25x tips)!" },
	{ Id = 3, Name = "Pro Triple Harness",      Cost = 750,   MaxDogs = 3, PayMultiplier = 1.55, Color = Color3.fromRGB(90, 240, 140),  Desc = "Walk 3 Astro-Pups together (1.55x tips)!" },
	{ Id = 4, Name = "Glendale Pack Rig",       Cost = 2800,  MaxDogs = 4, PayMultiplier = 1.95, Color = Color3.fromRGB(255, 175, 50),  Desc = "Walk 4 Astro-Pups across town (1.95x tips)!" },
	{ Id = 5, Name = "Nibley Master Lead",      Cost = 9500,  MaxDogs = 6, PayMultiplier = 2.45, Color = Color3.fromRGB(205, 100, 255), Desc = "Lead a pack of 6 Astro-Pups (2.45x tips)!" },
	{ Id = 6, Name = "Golden Mega-Pack Leash",  Cost = 32000, MaxDogs = 8, PayMultiplier = 3.10, Color = Color3.fromRGB(255, 225, 65),  Desc = "Max pack of 8 Astro-Pups! Steady side income!" },
}

-- =====================================================================
-- PERSONAL V.S.A. MISSION CONTROL BAY UPGRADES (Performance-Safe Tycoon Layer!)
-- =====================================================================
GameConfig.PlotDroppers = {
	{ Id = 1,  Name = "Mini Stardust Extractor",   Cost = 180,     CashPerSec = 4,     Desc = "Passively refines $4/sec into your Bay Vault!" },
	{ Id = 2,  Name = "Dual Crystal Sifter",       Cost = 650,     CashPerSec = 12,    Desc = "Dual pulsing tubes refine $12/sec." },
	{ Id = 3,  Name = "Nebula Vapor Refinery",     Cost = 2100,    CashPerSec = 32,    Desc = "Upgrades your V.S.A. Spire to $32/sec!" },
	{ Id = 4,  Name = "Solar Core Condenser",      Cost = 6200,    CashPerSec = 82,    Desc = "Golden coils passively mint $82/sec." },
	{ Id = 5,  Name = "Glendale Turbo Smelter",    Cost = 17500,   CashPerSec = 200,   Desc = "Aerospace smelter outputs $200/sec!" },
	{ Id = 6,  Name = "Plasma Crystal Press",      Cost = 46000,   CashPerSec = 470,   Desc = "High-pressure plasma yields $470/sec." },
	{ Id = 7,  Name = "Verdugo Geo-Extractor",     Cost = 115000,  CashPerSec = 1080,  Desc = "Taps deep foothill veins for $1,080/sec!" },
	{ Id = 8,  Name = "Quantum Matter Forge",      Cost = 280000,  CashPerSec = 2400,  Desc = "Synthesizes starlight for $2,400/sec!" },
	{ Id = 9,  Name = "Supernova Reactor Spire",   Cost = 660000,  CashPerSec = 5300,  Desc = "Radiant V.S.A. spire generates $5,300/sec!" },
	{ Id = 10, Name = "Omega Galaxy Mint",         Cost = 1550000, CashPerSec = 11500, Desc = "Max Tier-10 Vault mints $11,500/sec!" },
}

GameConfig.PlotSellMults = {
	{ Id = 1,  Name = "Polished Refinery (1.2x)",  Cost = 300,     Mult = 1.20, Desc = "Launch Bay Star-Ore Sales pay 1.20x Cash!" },
	{ Id = 2,  Name = "Laser Cutters (1.4x)",      Cost = 1100,    Mult = 1.40, Desc = "Launch Bay Star-Ore Sales pay 1.40x Cash!" },
	{ Id = 3,  Name = "Crystal Purifier (1.65x)",  Cost = 3600,    Mult = 1.65, Desc = "Launch Bay Star-Ore Sales pay 1.65x Cash!" },
	{ Id = 4,  Name = "Gold Smelter (1.9x)",       Cost = 11000,   Mult = 1.90, Desc = "Launch Bay Star-Ore Sales pay 1.90x Cash!" },
	{ Id = 5,  Name = "Nebula Infuser (2.2x)",     Cost = 32000,   Mult = 2.20, Desc = "Launch Bay Star-Ore Sales pay 2.20x Cash!" },
	{ Id = 6,  Name = "Plasma Refinery (2.55x)",   Cost = 88000,   Mult = 2.55, Desc = "Launch Bay Star-Ore Sales pay 2.55x Cash!" },
	{ Id = 7,  Name = "Cosmic Assay Lab (2.95x)",  Cost = 230000,  Mult = 2.95, Desc = "Nearly triples ALL Launch Bay Star-Ore Sales!" },
	{ Id = 8,  Name = "Quantum Polish (3.4x)",     Cost = 580000,  Mult = 3.40, Desc = "Launch Bay Star-Ore Sales pay 3.40x Cash!" },
	{ Id = 9,  Name = "Starforge Mult (3.95x)",    Cost = 1400000, Mult = 3.95, Desc = "Nearly quadruples Launch Bay Star-Ore Sales!" },
	{ Id = 10, Name = "Omega Diamond (4.6x)",      Cost = 3200000, Mult = 4.60, Desc = "Max 4.6x Cash on every Star-Ore piece sold!" },
}

GameConfig.PlotDrones = {
	{ Id = 1, Name = "1x Sputnik Scout",           Cost = 600,    DropperBoost = 1.25, DroneCount = 1, Desc = "Requires Dropper Lv 1+. Adds 1 Sputnik Drone (+25% Bay rate)!" },
	{ Id = 2, Name = "2x Sputnik Harvesters",      Cost = 3200,   DropperBoost = 1.55, DroneCount = 2, Desc = "2 orbiting Sputnik Drones (+55% Bay Vault rate)!" },
	{ Id = 3, Name = "3x Solar Sputniks",          Cost = 14500,  DropperBoost = 1.95, DroneCount = 3, Desc = "3 orbiting Sputnik Drones (+95% Bay Vault rate)!" },
	{ Id = 4, Name = "3x Plasma Sputniks",         Cost = 62000,  DropperBoost = 2.45, DroneCount = 3, Desc = "Supercharged Sputnik Drones (2.45x Bay Vault rate)!" },
	{ Id = 5, Name = "3x Omega Sputniks",          Cost = 250000, DropperBoost = 3.10, DroneCount = 3, Desc = "Max Sputnik Drones (3.10x Bay Vault rate)!" },
}

-- =====================================================================
-- COSMIC REBIRTH (SOFT RESET FOR PERMANENT SCALING — ~25 MIN TO R1!)
-- =====================================================================
function GameConfig.GetRebirthCost(currentRebirths)
	-- R1 = $500,000 (~23-26 min session) | R2 = $2,000,000 | R3 = $8,000,000 ...
	if (currentRebirths or 0) <= 0 then return 500000 end
	return math.floor(500000 * (4.0 ^ currentRebirths))
end

function GameConfig.GetRebirthCashMult(rebirths)
	-- +75% permanent Cash per Rebirth (1.0x -> 1.75x -> 2.5x -> 3.25x ...)
	return 1.0 + (rebirths or 0) * 0.75
end

function GameConfig.GetRebirthPieceMult(rebirths)
	-- +35% permanent Meteor Pieces per Rebirth (1.0x -> 1.35x -> 1.7x ...)
	return 1.0 + (rebirths or 0) * 0.35
end

function GameConfig.GetRebirthSpeedBonus(rebirths)
	-- Rebirth 1+ unlocks permanent +15% Walk & Vehicle Speed!
	return (rebirths or 0) >= 1 and 1.15 or 1.0
end

function GameConfig.GetZoneAt(pos)
	for _, z in ipairs(GameConfig.Zones) do
		if z.Id ~= "Neighborhood" then
			if pos.X >= z.MinX and pos.X <= z.MaxX and pos.Z >= z.MinZ and pos.Z <= z.MaxZ then
				return z
			end
		end
	end
	return GameConfig.Zones[#GameConfig.Zones]
end

function GameConfig.GetGroundY(x, z)
	if z >= -270 then
		return 0
	elseif z >= -430 then
		return ((-270 - z) / 160) * 34
	elseif z >= -530 then
		return 34
	elseif z >= -730 then
		return 34 + ((-530 - z) / 200) * 38
	else
		return 72
	end
end

function GameConfig.GetGroundPitch(z)
	if z < -270 and z > -430 then
		return math.atan2(34, 160)
	elseif z < -530 and z > -730 then
		return math.atan2(38, 200)
	end
	return 0
end

return GameConfig
